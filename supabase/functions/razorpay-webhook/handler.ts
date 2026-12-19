// Home Tutorly — razorpay-webhook Handler (Raw-Byte HMAC + Independent Failure Logging)

import { errorResponse, handlePreflightOrMethod, isPositiveSafeInt, jsonResponse } from '../_shared/http.ts';
import { logSecurityEvent } from '../_shared/logger.ts';
import { verifyRazorpayWebhookSignature } from '../_shared/razorpay.ts';
import { DbError, type PaymentBackendRepository } from '../_shared/supabase.ts';

export interface RazorpayWebhookDeps {
  repo: PaymentBackendRepository;
  webhookSecret: string;
  now?: () => Date;
}

const PERMANENT_PG_CODES = new Set(['23514', '22023', '23505', '23503']);

interface ParsedCaptureEntities {
  gatewayOrderId: string;
  gatewayPaymentId: string;
  amountMinor: number;
  currency: 'INR';
}

function asObject(val: unknown): Record<string, unknown> | null {
  return val && typeof val === 'object' && !Array.isArray(val)
    ? (val as Record<string, unknown>)
    : null;
}

function extractCaptureEntities(payload: Record<string, unknown>): ParsedCaptureEntities | null {
  const inner = asObject(payload.payload);
  const paymentWrapper = asObject(inner?.payment);
  const paymentEntity = asObject(paymentWrapper?.entity);
  if (!paymentEntity) return null;

  const gatewayPaymentId =
    typeof paymentEntity.id === 'string' ? paymentEntity.id.trim() : '';
  const gatewayOrderId =
    typeof paymentEntity.order_id === 'string' ? paymentEntity.order_id.trim() : '';
  const amountMinor = paymentEntity.amount;
  const currency = paymentEntity.currency;

  if (
    !gatewayPaymentId ||
    !gatewayOrderId ||
    !isPositiveSafeInt(amountMinor) ||
    currency !== 'INR'
  ) {
    return null;
  }

  const orderWrapper = asObject(inner?.order);
  const orderEntity = asObject(orderWrapper?.entity);
  if (orderEntity) {
    if (
      orderEntity.id !== gatewayOrderId ||
      orderEntity.currency !== 'INR' ||
      orderEntity.amount !== amountMinor
    ) {
      return null;
    }
  }

  return {
    gatewayOrderId,
    gatewayPaymentId,
    amountMinor,
    currency: 'INR',
  };
}

function safeTruncateError(message: string): string {
  return message.length > 240 ? message.slice(0, 240) : message;
}

export async function handleRazorpayWebhook(
  req: Request,
  deps: RazorpayWebhookDeps,
): Promise<Response> {
  const preflight = handlePreflightOrMethod(req, 'POST');
  if (preflight) return preflight;

  let rawBytes: Uint8Array;
  try {
    rawBytes = new Uint8Array(await req.arrayBuffer());
  } catch {
    return errorResponse(400, 'INVALID_BODY', 'Unable to read webhook request bytes');
  }

  if (rawBytes.byteLength === 0) {
    return errorResponse(400, 'EMPTY_BODY', 'Empty webhook body');
  }

  // 1. Verify raw-byte HMAC-SHA256 BEFORE JSON.parse or any DB write (INT-03)
  const signatureHeader = req.headers.get('x-razorpay-signature');
  const signatureValid = await verifyRazorpayWebhookSignature(
    rawBytes,
    signatureHeader,
    deps.webhookSecret,
  );
  if (!signatureValid) {
    logSecurityEvent('webhook_signature_rejected', 'warn', {
      has_signature: Boolean(signatureHeader),
      body_bytes: rawBytes.byteLength,
    });
    return errorResponse(401, 'INVALID_WEBHOOK_SIGNATURE', 'Invalid webhook HMAC signature');
  }

  let payload: Record<string, unknown>;
  try {
    const decoded = new TextDecoder().decode(rawBytes);
    const parsed: unknown = JSON.parse(decoded);
    const obj = asObject(parsed);
    if (!obj) {
      return errorResponse(400, 'INVALID_JSON_OBJECT', 'Webhook body must be a JSON object');
    }
    payload = obj;
  } catch {
    return errorResponse(400, 'INVALID_JSON', 'Malformed JSON in signed webhook body');
  }

  const eventType = typeof payload.event === 'string' ? payload.event.trim() : '';
  if (!eventType) {
    return errorResponse(400, 'MISSING_EVENT_TYPE', 'Webhook payload event is required');
  }

  const headerEventId = req.headers.get('x-razorpay-event-id')?.trim() ?? '';
  const bodyEventId = typeof payload.event_id === 'string' ? payload.event_id.trim() : '';
  const eventId = headerEventId || bodyEventId;
  if (!eventId) {
    return errorResponse(400, 'MISSING_EVENT_ID', 'Webhook event_id header is required');
  }

  const nowIso = () => (deps.now ? deps.now() : new Date()).toISOString();

  // 2. Capture webhooks -> atomic DB RPC (Branch A1/A2/B1/B2/C)
  if (eventType === 'payment.captured' || eventType === 'order.paid') {
    const entities = extractCaptureEntities(payload);
    if (!entities) {
      await deps.repo
        .recordWebhookOutcome({
          gateway: 'razorpay',
          eventId,
          eventType,
          payload,
          status: 'failed',
          errorMessage: 'INVALID_CAPTURE_PAYLOAD',
          processedAt: null,
        })
        .catch(() => undefined);
      return errorResponse(422, 'INVALID_CAPTURE_PAYLOAD', 'Invalid or inconsistent capture payload');
    }

    try {
      const outcome = await deps.repo.processRazorpayCaptureWebhook({
        p_gateway: 'razorpay',
        p_event_id: eventId,
        p_event_type: eventType,
        p_gateway_order_id: entities.gatewayOrderId,
        p_gateway_payment_id: entities.gatewayPaymentId,
        p_amount_minor: entities.amountMinor,
        p_currency: entities.currency,
        p_payload: payload,
      });

      logSecurityEvent('webhook_capture_processed', 'info', {
        event_id: eventId,
        event_type: eventType,
        outcome,
        gateway_order_id: entities.gatewayOrderId,
      });

      return jsonResponse(200, { ok: true, outcome, event_id: eventId });
    } catch (err) {
      const pgCode = err instanceof DbError ? err.pgCode : null;
      const errMsg = safeTruncateError(err instanceof Error ? err.message : 'RPC error');

      // Separate top-level failure log so transaction rollback never erases failure evidence.
      await deps.repo
        .recordWebhookOutcome({
          gateway: 'razorpay',
          eventId,
          eventType,
          payload,
          status: 'failed',
          errorMessage: errMsg,
          processedAt: null,
        })
        .catch(() => undefined);

      const isPermanent = pgCode !== null && PERMANENT_PG_CODES.has(pgCode);
      logSecurityEvent('webhook_capture_failed', isPermanent ? 'warn' : 'error', {
        event_id: eventId,
        pg_code: pgCode,
        permanent: isPermanent,
      });

      return errorResponse(
        isPermanent ? 422 : 500,
        isPermanent ? 'WEBHOOK_VALIDATION_FAILED' : 'WEBHOOK_PROCESSING_ERROR',
        isPermanent
          ? 'Webhook capture failed database integrity checks'
          : 'Temporary error processing webhook',
      );
    }
  }

  // 3. Deduplicate non-capture events before mutating state
  const existingWh = await deps.repo.findWebhookByEventId('razorpay', eventId);
  if (existingWh && existingWh.processed_at !== null) {
    return jsonResponse(200, { ok: true, outcome: 'duplicate_ignored', event_id: eventId });
  }

  // 4. Failed payment attempt -> record payment failure evidence without prematurely cancelling active order
  if (eventType === 'payment.failed') {
    const inner = asObject(payload.payload);
    const paymentEntity = asObject(asObject(inner?.payment)?.entity);
    const payId = typeof paymentEntity?.id === 'string' ? paymentEntity.id.trim() : '';
    const gwOrderId =
      typeof paymentEntity?.order_id === 'string' ? paymentEntity.order_id.trim() : '';
    const amountMinor = paymentEntity?.amount;
    const currency = paymentEntity?.currency;

    if (!payId || !gwOrderId || !isPositiveSafeInt(amountMinor) || currency !== 'INR') {
      await deps.repo
        .recordWebhookOutcome({
          gateway: 'razorpay',
          eventId,
          eventType,
          payload,
          status: 'failed',
          errorMessage: 'INVALID_FAILED_PAYMENT_PAYLOAD',
          processedAt: null,
        })
        .catch(() => undefined);
      return errorResponse(422, 'INVALID_FAILED_PAYMENT_PAYLOAD', 'Invalid payment.failed payload');
    }

    const order = await deps.repo.findOrderByGatewayOrderId(gwOrderId);
    if (order) {
      await deps.repo.recordFailedPaymentTransaction({
        orderId: order.id,
        gatewayPaymentId: payId,
        amountMinor,
        payload,
      });
    }

    await deps.repo.recordWebhookOutcome({
      gateway: 'razorpay',
      eventId,
      eventType,
      payload,
      status: 'processed',
      errorMessage: order ? null : 'ORDER_NOT_FOUND_FOR_PAYMENT_FAILED',
      processedAt: nowIso(),
    });

    return jsonResponse(200, {
      ok: true,
      outcome: 'payment_failed_recorded',
      event_id: eventId,
    });
  }

  // 5. Refund webhooks -> update local refund & order status safely when tracked
  if (
    eventType === 'refund.processed' ||
    eventType === 'refund.failed' ||
    eventType === 'refund.created'
  ) {
    const inner = asObject(payload.payload);
    const refundEntity = asObject(asObject(inner?.refund)?.entity);
    const gwRefundId = typeof refundEntity?.id === 'string' ? refundEntity.id.trim() : '';
    const amountMinor = refundEntity?.amount;
    const currency = refundEntity?.currency;

    if (!gwRefundId || !isPositiveSafeInt(amountMinor) || currency !== 'INR') {
      await deps.repo
        .recordWebhookOutcome({
          gateway: 'razorpay',
          eventId,
          eventType,
          payload,
          status: 'failed',
          errorMessage: 'INVALID_REFUND_PAYLOAD',
          processedAt: null,
        })
        .catch(() => undefined);
      return errorResponse(422, 'INVALID_REFUND_PAYLOAD', 'Invalid refund webhook payload');
    }

    const refundRow = await deps.repo.findRefundByGatewayRefundId(gwRefundId);
    if (!refundRow) {
      await deps.repo.recordWebhookOutcome({
        gateway: 'razorpay',
        eventId,
        eventType,
        payload,
        status: 'processed',
        errorMessage: 'UNTRACKED_GATEWAY_REFUND_MANUAL_REVIEW',
        processedAt: nowIso(),
      });
      return jsonResponse(200, {
        ok: true,
        outcome: 'untracked_refund_logged',
        event_id: eventId,
      });
    }

    if (refundRow.amount_minor !== amountMinor) {
      await deps.repo.recordWebhookOutcome({
        gateway: 'razorpay',
        eventId,
        eventType,
        payload,
        status: 'failed',
        errorMessage: 'REFUND_AMOUNT_MISMATCH',
        processedAt: null,
      });
      return errorResponse(422, 'REFUND_AMOUNT_MISMATCH', 'Refund webhook amount mismatch');
    }

    if (eventType === 'refund.processed' && refundRow.status !== 'succeeded') {
      await deps.repo.updateRefundState(refundRow.id, { status: 'succeeded' });
      const tx = await deps.repo.findTransactionById(refundRow.transaction_id);
      if (tx) {
        const allRefunds = await deps.repo.listRefundsForTransaction(tx.id);
        const totalSucceeded = allRefunds
          .filter((r) => r.status === 'succeeded')
          .reduce((acc, r) => acc + r.amount_minor, 0);
        const isFull = totalSucceeded >= tx.amount_minor;
        if (tx.reconciliation_flag !== 'second_charge') {
          await deps.repo.markPaymentOrderStatus(
            tx.order_id,
            isFull ? 'refunded' : 'partially_refunded',
          );
        }
        if (isFull) {
          // Keep partial transactions in 'captured' so trg_refunds_validate_total allows follow-up partial refunds.
          await deps.repo.updateTransactionStatus(tx.id, 'refunded');
        }
      }
    } else if (eventType === 'refund.failed' && refundRow.status !== 'failed') {
      await deps.repo.updateRefundState(refundRow.id, { status: 'failed' });
    }

    await deps.repo.recordWebhookOutcome({
      gateway: 'razorpay',
      eventId,
      eventType,
      payload,
      status: 'processed',
      errorMessage: null,
      processedAt: nowIso(),
    });

    return jsonResponse(200, { ok: true, outcome: 'refund_webhook_processed', event_id: eventId });
  }

  // 6. Any other unsupported event type -> record cleanly and return 200 to stop retries
  await deps.repo.recordWebhookOutcome({
    gateway: 'razorpay',
    eventId,
    eventType,
    payload,
    status: 'processed',
    errorMessage: 'UNSUPPORTED_EVENT_IGNORED',
    processedAt: nowIso(),
  });

  return jsonResponse(200, { ok: true, outcome: 'ignored_event', event_id: eventId });
}
