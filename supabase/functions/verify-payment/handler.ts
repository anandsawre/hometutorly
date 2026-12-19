// Home Tutorly — verify-payment Handler (Server-Side Payment Verification & Reconciliation)

import { authenticateUser, requireActiveProfile } from '../_shared/auth.ts';
import {
  errorResponse,
  extractBearerToken,
  handlePreflightOrMethod,
  isValidUuid,
  jsonResponse,
  parseJsonObject,
} from '../_shared/http.ts';
import { logSecurityEvent } from '../_shared/logger.ts';
import {
  constantTimeEqualBytes,
  GatewayHttpError,
  verifyRazorpayCheckoutSignature,
  type RazorpayGateway,
} from '../_shared/razorpay.ts';
import { DbError, type PaymentBackendRepository, type TokenVerifier } from '../_shared/supabase.ts';
import type { PaymentOrderRow, RazorpayPaymentEntity, WebhookCaptureOutcome } from '../_shared/types.ts';

export interface VerifyPaymentDeps {
  verifyToken: TokenVerifier;
  repo: PaymentBackendRepository;
  gateway: RazorpayGateway;
  razorpayKeySecret: string;
  serviceRoleKey: string;
  now?: () => Date;
}

interface OrderReconcileResult {
  order_id: string;
  status: string;
  unlocked: boolean;
  reconciliation_outcome: WebhookCaptureOutcome | null;
  gateway_payment_status: string | null;
}

async function isConstantTimeEqualStrings(a: string, b: string): Promise<boolean> {
  const enc = new TextEncoder();
  const [digestA, digestB] = await Promise.all([
    crypto.subtle.digest('SHA-256', enc.encode(a)),
    crypto.subtle.digest('SHA-256', enc.encode(b)),
  ]);
  return constantTimeEqualBytes(new Uint8Array(digestA), new Uint8Array(digestB));
}

async function resolveGatewayOrderId(
  order: PaymentOrderRow,
  repo: PaymentBackendRepository,
  gateway: RazorpayGateway,
): Promise<string | null> {
  if (order.gateway_order_id) {
    return order.gateway_order_id;
  }

  const byReceipt = await gateway.fetchOrdersByReceipt(order.id);
  const matched = byReceipt.find(
    (item) =>
      item.receipt === order.id &&
      item.currency === order.currency &&
      item.amount === order.amount_minor,
  );
  if (!matched) {
    return null;
  }

  const updated = await repo.updatePaymentOrderGatewayId(order.id, matched.id);
  return updated.gateway_order_id;
}

async function reconcileSingleOrder(
  order: PaymentOrderRow,
  deps: VerifyPaymentDeps,
  hintedPaymentId?: string,
  hintedGatewayOrderId?: string,
): Promise<OrderReconcileResult | Response> {
  const resolvedGatewayOrderId = await resolveGatewayOrderId(order, deps.repo, deps.gateway);
  if (resolvedGatewayOrderId && hintedGatewayOrderId && resolvedGatewayOrderId !== hintedGatewayOrderId) {
    return errorResponse(
      422,
      'ORDER_ID_MISMATCH',
      'Provided gateway_order_id does not match the resolved payment order',
    );
  }

  if (!resolvedGatewayOrderId) {
    const nowMs = (deps.now ? deps.now() : new Date()).getTime();
    const expired = Date.parse(order.expires_at) <= nowMs;
    if (
      expired &&
      (order.status === 'created' || order.status === 'pending' || order.status === 'authorized')
    ) {
      await deps.repo.markPaymentOrderStatus(order.id, 'failed');
      return {
        order_id: order.id,
        status: 'failed',
        unlocked: await deps.repo.hasTeacherUnlockForMatch(order.match_id),
        reconciliation_outcome: null,
        gateway_payment_status: null,
      };
    }

    return {
      order_id: order.id,
      status: order.status,
      unlocked: await deps.repo.hasTeacherUnlockForMatch(order.match_id),
      reconciliation_outcome: null,
      gateway_payment_status: null,
    };
  }

  const payments: RazorpayPaymentEntity[] = await deps.gateway.fetchOrderPayments(
    resolvedGatewayOrderId,
  );

  let hintedEntity: RazorpayPaymentEntity | undefined;
  if (hintedPaymentId) {
    hintedEntity = payments.find((p) => p.id === hintedPaymentId);
    if (!hintedEntity) {
      hintedEntity = await deps.gateway.fetchPaymentById(hintedPaymentId);
      if (hintedEntity.order_id !== resolvedGatewayOrderId) {
        return errorResponse(
          422,
          'GATEWAY_PAYMENT_ORDER_MISMATCH',
          'Payment does not belong to target order',
        );
      }
      payments.push(hintedEntity);
    }
  }

  const capturedPayments = payments.filter((p) => p.status === 'captured');
  if (capturedPayments.length === 0) {
    const latestStatus = hintedEntity?.status ?? payments[0]?.status ?? null;
    const nowMs = (deps.now ? deps.now() : new Date()).getTime();
    const expired = Date.parse(order.expires_at) <= nowMs;
    let currentStatus = order.status;

    if (
      expired &&
      (order.status === 'created' || order.status === 'pending' || order.status === 'authorized')
    ) {
      await deps.repo.markPaymentOrderStatus(order.id, 'failed');
      currentStatus = 'failed';
    }

    return {
      order_id: order.id,
      status: currentStatus,
      unlocked: await deps.repo.hasTeacherUnlockForMatch(order.match_id),
      reconciliation_outcome: null,
      gateway_payment_status: latestStatus,
    };
  }

  let lastOutcome: WebhookCaptureOutcome | null = null;
  for (const captured of capturedPayments) {
    if (
      captured.order_id !== resolvedGatewayOrderId ||
      captured.currency !== 'INR' ||
      captured.amount !== order.amount_minor
    ) {
      logSecurityEvent('verify_payment_gateway_mismatch', 'warn', {
        order_id: order.id,
        gateway_payment_id: captured.id,
      });
      return errorResponse(
        422,
        'GATEWAY_AMOUNT_OR_ORDER_MISMATCH',
        'Gateway captured payment does not match expected order amount or currency',
      );
    }

    try {
      lastOutcome = await deps.repo.processRazorpayCaptureWebhook({
        p_gateway: 'razorpay',
        p_event_id: `reconcile:${captured.id}`,
        p_event_type: 'payment.captured',
        p_gateway_order_id: resolvedGatewayOrderId,
        p_gateway_payment_id: captured.id,
        p_amount_minor: captured.amount,
        p_currency: 'INR',
        p_payload: {
          source: 'verify-payment',
          reconciled_at: (deps.now ? deps.now() : new Date()).toISOString(),
          payment: captured,
        },
      });
    } catch (err) {
      if (err instanceof DbError && err.pgCode === '23514') {
        return errorResponse(
          422,
          'RECONCILIATION_INTEGRITY_ERROR',
          'Payment failed database identity or validation checks',
        );
      }
      throw err;
    }
  }

  const refreshed = await deps.repo.findOrderById(order.id);
  const unlocked = await deps.repo.hasTeacherUnlockForMatch(order.match_id);

  return {
    order_id: order.id,
    status: refreshed?.status ?? order.status,
    unlocked,
    reconciliation_outcome: lastOutcome,
    gateway_payment_status: 'captured',
  };
}

export async function handleVerifyPayment(
  req: Request,
  deps: VerifyPaymentDeps,
): Promise<Response> {
  const preflight = handlePreflightOrMethod(req, 'POST');
  if (preflight) return preflight;

  const bearer = extractBearerToken(req);
  if (!bearer) {
    return errorResponse(401, 'UNAUTHORIZED', 'Missing Authorization Bearer token');
  }

  const isServiceCaller =
    deps.serviceRoleKey.length > 0 &&
    (await isConstantTimeEqualStrings(bearer, deps.serviceRoleKey));

  let callerUserId: string | null = null;
  if (!isServiceCaller) {
    const authResult = await authenticateUser(req, deps.verifyToken);
    if (!authResult.ok) return authResult.response;
    callerUserId = authResult.principal.userId;

    const activeErr = await requireActiveProfile(deps.repo, callerUserId);
    if (activeErr) return activeErr;
  }

  const bodyResult = await parseJsonObject(req);
  if (!bodyResult.ok) return bodyResult.response;
  const body = bodyResult.data;

  try {
    // Mode A: Service-role batch reconciliation when order_id is omitted
    if (isServiceCaller && body.order_id === undefined) {
      const requestedLimit = typeof body.limit === 'number' ? body.limit : 25;
      const limit =
        Number.isSafeInteger(requestedLimit) && requestedLimit >= 1 && requestedLimit <= 100
          ? requestedLimit
          : 25;

      const staleOrders = await deps.repo.findStaleActiveOrders(limit);
      const results: OrderReconcileResult[] = [];
      for (const order of staleOrders) {
        const res = await reconcileSingleOrder(order, deps);
        if (res instanceof Response) {
          results.push({
            order_id: order.id,
            status: order.status,
            unlocked: false,
            reconciliation_outcome: null,
            gateway_payment_status: 'mismatch_rejected',
          });
        } else {
          results.push(res);
        }
      }

      return jsonResponse(200, {
        ok: true,
        mode: 'batch_reconciliation',
        processed_count: results.length,
        results,
      });
    }

    // Mode B: Single-order verification (authenticated owner OR service_role)
    if (!isValidUuid(body.order_id)) {
      return errorResponse(400, 'INVALID_ORDER_ID', 'Valid order_id UUID is required');
    }
    const orderId = body.order_id.trim().toLowerCase();

    const order = await deps.repo.findOrderById(orderId);
    if (!order) {
      return errorResponse(404, 'ORDER_NOT_FOUND', 'Payment order not found');
    }

    if (!isServiceCaller && order.user_id !== callerUserId) {
      logSecurityEvent('verify_payment_ownership_denied', 'warn', {
        caller_user_id: callerUserId,
        order_id: order.id,
      });
      return errorResponse(
        403,
        'ORDER_OWNERSHIP_DENIED',
        'You do not have permission to verify this payment order',
      );
    }

    const hasGwOrder = body.gateway_order_id !== undefined;
    const hasGwPay = body.gateway_payment_id !== undefined;
    const hasGwSig = body.gateway_signature !== undefined;

    let hintedPaymentId: string | undefined;
    let hintedGatewayOrderId: string | undefined;
    if (hasGwOrder || hasGwPay || hasGwSig) {
      if (
        typeof body.gateway_order_id !== 'string' ||
        typeof body.gateway_payment_id !== 'string' ||
        typeof body.gateway_signature !== 'string' ||
        !body.gateway_order_id.trim() ||
        !body.gateway_payment_id.trim() ||
        !body.gateway_signature.trim()
      ) {
        return errorResponse(
          400,
          'INCOMPLETE_CALLBACK_FIELDS',
          'gateway_order_id, gateway_payment_id, and gateway_signature must all be non-empty strings',
        );
      }

      const gwOrderId = body.gateway_order_id.trim();
      const gwPayId = body.gateway_payment_id.trim();
      const gwSig = body.gateway_signature.trim();

      if (order.gateway_order_id && order.gateway_order_id !== gwOrderId) {
        return errorResponse(
          422,
          'ORDER_ID_MISMATCH',
          'Provided gateway_order_id does not match the stored payment order',
        );
      }

      const sigValid = await verifyRazorpayCheckoutSignature(
        gwOrderId,
        gwPayId,
        gwSig,
        deps.razorpayKeySecret,
      );
      if (!sigValid) {
        logSecurityEvent('verify_payment_signature_invalid', 'warn', {
          order_id: order.id,
          user_id: callerUserId,
        });
        return errorResponse(400, 'INVALID_PAYMENT_SIGNATURE', 'Invalid Razorpay payment signature');
      }

      hintedPaymentId = gwPayId;
      hintedGatewayOrderId = gwOrderId;
    }

    // Never trust checkout callback alone: always reconcile against authoritative Razorpay API state.
    const outcome = await reconcileSingleOrder(order, deps, hintedPaymentId, hintedGatewayOrderId);
    if (outcome instanceof Response) {
      return outcome;
    }

    return jsonResponse(200, {
      ok: true,
      ...outcome,
    });
  } catch (err) {
    if (err instanceof GatewayHttpError) {
      return errorResponse(
        err.status === 504 ? 504 : 502,
        'GATEWAY_VERIFICATION_FAILED',
        'Unable to fetch authoritative payment state from gateway',
      );
    }
    logSecurityEvent('verify_payment_unexpected_error', 'error', {
      message: err instanceof Error ? err.message : 'Unknown error',
    });
    return errorResponse(500, 'INTERNAL_ERROR', 'Unable to verify payment status');
  }
}
