// Home Tutorly — process-refund Handler (C-01 Fail-Closed + Atomic Refund Cap Guard)

import { authenticateUser, requireAdminPermission } from '../_shared/auth.ts';
import {
  errorResponse,
  handlePreflightOrMethod,
  isPositiveSafeInt,
  isValidUuid,
  jsonResponse,
  parseJsonObject,
} from '../_shared/http.ts';
import { logSecurityEvent } from '../_shared/logger.ts';
import { GatewayHttpError, type RazorpayGateway } from '../_shared/razorpay.ts';
import { DbError, type PaymentBackendRepository, type TokenVerifier } from '../_shared/supabase.ts';

export interface ProcessRefundDeps {
  verifyToken: TokenVerifier;
  repo: PaymentBackendRepository;
  gateway: RazorpayGateway;
  now?: () => Date;
}

const ACTIVE_OR_COMMITTED_STATUSES = new Set(['requested', 'processing', 'succeeded']);
const INFLIGHT_STATUSES = new Set(['requested', 'processing']);
const MS_PER_DAY = 24 * 60 * 60 * 1000;

export async function handleProcessRefund(
  req: Request,
  deps: ProcessRefundDeps,
): Promise<Response> {
  const preflight = handlePreflightOrMethod(req, 'POST');
  if (preflight) return preflight;

  const authResult = await authenticateUser(req, deps.verifyToken);
  if (!authResult.ok) return authResult.response;
  const adminUserId = authResult.principal.userId;

  const bodyResult = await parseJsonObject(req);
  if (!bodyResult.ok) return bodyResult.response;
  const body = bodyResult.data;

  const rawTransactionId = body.transaction_id;
  if (!isValidUuid(rawTransactionId)) {
    return errorResponse(400, 'INVALID_TRANSACTION_ID', 'Valid transaction_id UUID is required');
  }
  const transactionId = rawTransactionId.trim().toLowerCase();

  const amountMinor = body.amount_minor;
  if (!isPositiveSafeInt(amountMinor)) {
    return errorResponse(
      400,
      'INVALID_AMOUNT_MINOR',
      'amount_minor must be a positive integer in paise',
    );
  }

  const rawReason = typeof body.reason === 'string' ? body.reason.trim() : '';
  if (rawReason.length < 3 || rawReason.length > 500) {
    return errorResponse(
      400,
      'INVALID_REASON',
      'reason must be a non-empty string between 3 and 500 characters',
    );
  }

  try {
    const adminErr = await requireAdminPermission(deps.repo, adminUserId, 'payments.refund');
    if (adminErr) return adminErr;

    // C-01 FAIL-CLOSED GUARD: Do not invent refund eligibility rules or allow refunds until
    // super_admin configures an explicit approved refund_policy in system_settings.
    const refundPolicy = await deps.repo.getRefundPolicySetting();
    if (!refundPolicy || refundPolicy.c01_approved !== true) {
      logSecurityEvent('process_refund_blocked_c01_pending', 'warn', {
        actor_id: adminUserId,
        transaction_id: transactionId,
      });
      return errorResponse(
        403,
        'REFUND_POLICY_PENDING_APPROVAL',
        'Refund processing is disabled pending business owner approval of C-01 refund policy',
      );
    }

    const tx = await deps.repo.findTransactionById(transactionId);
    if (!tx) {
      return errorResponse(404, 'TRANSACTION_NOT_FOUND', 'Payment transaction not found');
    }

    if (tx.status !== 'captured') {
      return errorResponse(
        422,
        'TX_NOT_CAPTURED',
        `Only captured transactions may be refunded (current status: ${tx.status})`,
      );
    }

    if (
      typeof refundPolicy.max_refund_window_days === 'number' &&
      Number.isFinite(refundPolicy.max_refund_window_days) &&
      refundPolicy.max_refund_window_days > 0
    ) {
      const nowMs = (deps.now ? deps.now() : new Date()).getTime();
      const txAgeDays = (nowMs - Date.parse(tx.created_at)) / MS_PER_DAY;
      if (txAgeDays > refundPolicy.max_refund_window_days) {
        return errorResponse(
          422,
          'REFUND_WINDOW_EXPIRED',
          'Transaction exceeds approved refund request window',
        );
      }
    }

    const existingRefunds = await deps.repo.listRefundsForTransaction(tx.id);
    if (existingRefunds.some((r) => INFLIGHT_STATUSES.has(r.status))) {
      return errorResponse(
        409,
        'ACTIVE_REFUND_IN_PROGRESS',
        'An active refund request is already in progress for this transaction',
      );
    }

    const reservedMinor = existingRefunds
      .filter((r) => ACTIVE_OR_COMMITTED_STATUSES.has(r.status))
      .reduce((sum, r) => sum + r.amount_minor, 0);

    if (reservedMinor + amountMinor > tx.amount_minor) {
      return errorResponse(
        422,
        'REFUND_EXCEEDS_CAPTURED_AMOUNT',
        'Requested refund exceeds remaining captured balance',
      );
    }

    // Reserve DB row first to serialize concurrent requests via uq_refunds_active_tx & trg_refunds_validate_total
    let createdRefund;
    try {
      createdRefund = await deps.repo.insertRefund({
        transactionId: tx.id,
        requestedBy: adminUserId,
        approvedBy: adminUserId,
        amountMinor,
        reason: rawReason,
      });
    } catch (err) {
      if (err instanceof DbError) {
        if (err.pgCode === '23505') {
          return errorResponse(
            409,
            'ACTIVE_REFUND_IN_PROGRESS',
            'Concurrent refund request blocked for this transaction',
          );
        }
        if (err.pgCode === '23514') {
          return errorResponse(
            422,
            'REFUND_VALIDATION_FAILED',
            'Refund violates transaction status or remaining captured cap',
          );
        }
      }
      throw err;
    }

    await deps.repo.updateRefundState(createdRefund.id, { status: 'processing' });

    let gatewayRefund;
    try {
      gatewayRefund = await deps.gateway.createRefund({
        gatewayPaymentId: tx.gateway_payment_id,
        amountMinor,
        notes: {
          refund_id: createdRefund.id,
          transaction_id: tx.id,
          order_id: tx.order_id,
          reason: rawReason,
        },
      });
    } catch (err) {
      await deps.repo
        .updateRefundState(createdRefund.id, { status: 'failed' })
        .catch(() => undefined);
      await deps.repo
        .insertAdminAuditLog({
          actorId: adminUserId,
          action: 'refund_gateway_failed',
          targetTable: 'refunds',
          targetId: createdRefund.id,
          metadata: {
            transaction_id: tx.id,
            amount_minor: amountMinor,
            error_code: err instanceof GatewayHttpError ? err.code : 'GATEWAY_ERROR',
          },
        })
        .catch(() => undefined);

      return errorResponse(
        err instanceof GatewayHttpError && err.status === 504 ? 504 : 502,
        'GATEWAY_REFUND_FAILED',
        'Gateway refund creation failed; refund marked failed for reconciliation',
      );
    }

    const finalRefundStatus = gatewayRefund.status === 'processed' ? 'succeeded' : 'processing';
    const updatedRefund = await deps.repo.updateRefundState(createdRefund.id, {
      status: finalRefundStatus,
      gatewayRefundId: gatewayRefund.id,
    });

    if (finalRefundStatus === 'succeeded') {
      const refreshedRefunds = await deps.repo.listRefundsForTransaction(tx.id);
      const totalSucceeded = refreshedRefunds
        .filter((r) => r.status === 'succeeded')
        .reduce((sum, r) => sum + r.amount_minor, 0);
      const isFull = totalSucceeded >= tx.amount_minor;

      if (tx.reconciliation_flag !== 'second_charge') {
        await deps.repo.markPaymentOrderStatus(
          tx.order_id,
          isFull ? 'refunded' : 'partially_refunded',
        );
      }
      if (isFull) {
        // Keep partial transactions in 'captured' so subsequent partial refunds satisfy trg_refunds_validate_total.
        await deps.repo.updateTransactionStatus(tx.id, 'refunded');
      }
    }

    await deps.repo.insertAdminAuditLog({
      actorId: adminUserId,
      action: 'process_refund',
      targetTable: 'refunds',
      targetId: updatedRefund.id,
      metadata: {
        transaction_id: tx.id,
        order_id: tx.order_id,
        amount_minor: amountMinor,
        gateway_refund_id: gatewayRefund.id,
        status: updatedRefund.status,
      },
    });

    return jsonResponse(201, {
      ok: true,
      refund: {
        id: updatedRefund.id,
        transaction_id: updatedRefund.transaction_id,
        amount_minor: updatedRefund.amount_minor,
        status: updatedRefund.status,
        gateway_refund_id: updatedRefund.gateway_refund_id,
      },
    });
  } catch (err) {
    logSecurityEvent('process_refund_unexpected_error', 'error', {
      message: err instanceof Error ? err.message : 'Unknown error',
    });
    return errorResponse(500, 'INTERNAL_ERROR', 'Unable to process refund request');
  }
}
