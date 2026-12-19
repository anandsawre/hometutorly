// Home Tutorly — create-payment-order Handler (Pure Dependency-Injected Business Logic)

import { requireApprovedTeacher } from '../_shared/auth.ts';
import {
  errorResponse,
  handlePreflightOrMethod,
  isValidUuid,
  jsonResponse,
  parseJsonObject,
} from '../_shared/http.ts';
import { logSecurityEvent } from '../_shared/logger.ts';
import { GatewayHttpError, type RazorpayGateway } from '../_shared/razorpay.ts';
import { DbError, type PaymentBackendRepository, type TokenVerifier } from '../_shared/supabase.ts';
import type { PaymentOrderRow } from '../_shared/types.ts';
import { authenticateUser } from '../_shared/auth.ts';

export interface CreatePaymentOrderDeps {
  verifyToken: TokenVerifier;
  repo: PaymentBackendRepository;
  gateway: RazorpayGateway;
  razorpayKeyId: string;
  now?: () => Date;
  sleep?: (ms: number) => Promise<void>;
}

const ORDER_TTL_MS = 30 * 60 * 1000;
const ELIGIBLE_MATCH_STATUSES = new Set(['parent_interested', 'teacher_accepted']);
const FORBIDDEN_CLIENT_FIELDS = [
  'amount',
  'amount_minor',
  'currency',
  'user_id',
  'teacher_id',
  'status',
  'gateway',
  'gateway_order_id',
];

function isExpired(order: PaymentOrderRow, nowMs: number): boolean {
  const exp = Date.parse(order.expires_at);
  return Number.isNaN(exp) || exp <= nowMs;
}

function toPublicOrder(order: PaymentOrderRow, razorpayKeyId: string): Record<string, unknown> {
  return {
    order_id: order.id,
    match_id: order.match_id,
    purpose: order.purpose,
    gateway: order.gateway,
    gateway_order_id: order.gateway_order_id,
    receipt: order.id,
    amount_minor: order.amount_minor,
    currency: order.currency,
    status: order.status,
    expires_at: order.expires_at,
    key_id: razorpayKeyId,
  };
}

async function ensureGatewayOrderAttached(
  repo: PaymentBackendRepository,
  gateway: RazorpayGateway,
  order: PaymentOrderRow,
): Promise<PaymentOrderRow> {
  if (order.gateway_order_id) {
    return order;
  }

  // Crash-recovery lookup by receipt = order.id before creating a new Razorpay order.
  const existingGatewayOrders = await gateway.fetchOrdersByReceipt(order.id);
  const matching = existingGatewayOrders.find(
    (item) =>
      item.receipt === order.id &&
      item.currency === order.currency &&
      item.amount === order.amount_minor,
  );

  if (matching) {
    return await repo.updatePaymentOrderGatewayId(order.id, matching.id);
  }

  const created = await gateway.createOrder({
    amountMinor: order.amount_minor,
    currency: order.currency,
    receipt: order.id,
    notes: {
      order_id: order.id,
      match_id: order.match_id,
      user_id: order.user_id,
      purpose: order.purpose,
    },
  });

  return await repo.updatePaymentOrderGatewayId(order.id, created.id);
}

export async function handleCreatePaymentOrder(
  req: Request,
  deps: CreatePaymentOrderDeps,
): Promise<Response> {
  const preflight = handlePreflightOrMethod(req, 'POST');
  if (preflight) return preflight;

  const authResult = await authenticateUser(req, deps.verifyToken);
  if (!authResult.ok) return authResult.response;
  const userId = authResult.principal.userId;

  const bodyResult = await parseJsonObject(req);
  if (!bodyResult.ok) return bodyResult.response;
  const body = bodyResult.data;

  for (const field of FORBIDDEN_CLIENT_FIELDS) {
    if (field in body && body[field] !== undefined) {
      logSecurityEvent('create_order_client_override_rejected', 'warn', {
        user_id: userId,
        field,
      });
      return errorResponse(
        400,
        'CLIENT_FIELD_FORBIDDEN',
        `Client cannot supply server-authoritative field '${field}'`,
      );
    }
  }

  const rawMatchId = body.match_id;
  if (!isValidUuid(rawMatchId)) {
    return errorResponse(400, 'INVALID_MATCH_ID', 'Valid match_id UUID is required');
  }
  const matchId = rawMatchId.trim().toLowerCase();

  const purpose = body.purpose === undefined ? 'contact_unlock' : body.purpose;
  if (purpose !== 'contact_unlock') {
    return errorResponse(400, 'INVALID_PURPOSE', "Only purpose 'contact_unlock' is supported");
  }

  const rawKey = body.client_idempotency_key;
  if (
    typeof rawKey !== 'string' ||
    rawKey.trim().length < 1 ||
    rawKey.trim().length > 128
  ) {
    return errorResponse(
      400,
      'INVALID_IDEMPOTENCY_KEY',
      'client_idempotency_key must be a non-empty string (max 128 chars)',
    );
  }
  const idempotencyKey = rawKey.trim();

  try {
    const teacherErr = await requireApprovedTeacher(deps.repo, userId);
    if (teacherErr) return teacherErr;

    const match = await deps.repo.getMatch(matchId);
    if (!match) {
      return errorResponse(404, 'MATCH_NOT_FOUND', 'Match not found');
    }
    if (match.teacher_id !== userId) {
      logSecurityEvent('create_order_wrong_teacher', 'warn', { user_id: userId, match_id: matchId });
      return errorResponse(403, 'NOT_MATCH_TEACHER', 'Only the matched teacher may create an unlock order');
    }
    if (!ELIGIBLE_MATCH_STATUSES.has(match.status)) {
      return errorResponse(
        409,
        'INVALID_MATCH_STATUS',
        `Match status '${match.status}' is not eligible for contact unlock`,
      );
    }

    const [alreadyUnlocked, alreadyCaptured] = await Promise.all([
      deps.repo.hasTeacherUnlockForMatch(matchId),
      deps.repo.hasCapturedOrderForMatch(matchId),
    ]);
    if (alreadyUnlocked || alreadyCaptured) {
      return errorResponse(409, 'ALREADY_UNLOCKED', 'Contact for this match is already unlocked');
    }

    const pricing = await deps.repo.getContactUnlockPricing();
    if (!pricing || pricing.currency !== 'INR' || pricing.amount_minor <= 0) {
      return errorResponse(
        422,
        'PRICING_UNCONFIGURED',
        'Valid INR contact unlock pricing is not configured',
      );
    }

    const nowMs = (deps.now ? deps.now() : new Date()).getTime();

    // 1. Deduplicate by exact (user_id, match_id, purpose, client_idempotency_key)
    const keyOrder = await deps.repo.findOrderByIdempotencyKey(userId, matchId, idempotencyKey);
    if (keyOrder) {
      if (
        keyOrder.status === 'captured' ||
        keyOrder.status === 'refunded' ||
        keyOrder.status === 'partially_refunded'
      ) {
        return errorResponse(409, 'ALREADY_UNLOCKED', 'Contact for this match is already unlocked');
      }
      if (keyOrder.status === 'failed' || isExpired(keyOrder, nowMs)) {
        if (keyOrder.status !== 'failed') {
          await deps.repo.markPaymentOrderStatus(keyOrder.id, 'failed');
        }
        return errorResponse(
          409,
          'ORDER_EXPIRED_OR_FAILED',
          'Prior checkout intent expired or failed; generate a fresh client_idempotency_key',
        );
      }

      const hydrated = await ensureGatewayOrderAttached(deps.repo, deps.gateway, keyOrder);
      return jsonResponse(200, {
        ok: true,
        reused: true,
        order: toPublicOrder(hydrated, deps.razorpayKeyId),
      });
    }

    // 2. Deduplicate active match-level orders (multi-session protection)
    const activeOrders = await deps.repo.findActiveOrdersForMatch(matchId);
    for (const active of activeOrders) {
      if (isExpired(active, nowMs)) {
        await deps.repo.markPaymentOrderStatus(active.id, 'failed');
        continue;
      }
      const hydrated = await ensureGatewayOrderAttached(deps.repo, deps.gateway, active);
      return jsonResponse(200, {
        ok: true,
        reused: true,
        order: toPublicOrder(hydrated, deps.razorpayKeyId),
      });
    }

    // 3. Insert authoritative order row first to acquire unique match lock & deterministic receipt=order.id
    const expiresAt = new Date(nowMs + ORDER_TTL_MS).toISOString();
    let inserted: PaymentOrderRow;
    try {
      inserted = await deps.repo.insertPaymentOrder({
        userId,
        matchId,
        clientIdempotencyKey: idempotencyKey,
        amountMinor: pricing.amount_minor,
        expiresAt,
      });
    } catch (err) {
      if (err instanceof DbError && err.pgCode === '23505') {
        const capturedNow = await deps.repo.hasCapturedOrderForMatch(matchId);
        if (capturedNow) {
          return errorResponse(409, 'ALREADY_UNLOCKED', 'Contact for this match is already unlocked');
        }
        let winningActive = (await deps.repo.findActiveOrdersForMatch(matchId)).find(
          (o) => !isExpired(o, nowMs),
        );
        if (winningActive && !winningActive.gateway_order_id) {
          const wait = deps.sleep ?? ((ms: number) => new Promise((r) => setTimeout(r, ms)));
          await wait(150);
          winningActive = (await deps.repo.findActiveOrdersForMatch(matchId)).find(
            (o) => !isExpired(o, nowMs),
          );
        }
        if (winningActive) {
          const hydrated = await ensureGatewayOrderAttached(deps.repo, deps.gateway, winningActive);
          return jsonResponse(200, {
            ok: true,
            reused: true,
            order: toPublicOrder(hydrated, deps.razorpayKeyId),
          });
        }
        return errorResponse(
          409,
          'ORDER_CONFLICT',
          'Concurrent order conflict occurred; please retry with current intent',
        );
      }
      throw err;
    }

    // 4. Create Razorpay gateway order (mark local row failed on gateway error to free active index)
    let attached: PaymentOrderRow;
    try {
      attached = await ensureGatewayOrderAttached(deps.repo, deps.gateway, inserted);
    } catch (err) {
      await deps.repo.markPaymentOrderStatus(inserted.id, 'failed').catch(() => undefined);
      if (err instanceof GatewayHttpError) {
        logSecurityEvent('create_order_gateway_error', 'error', {
          order_id: inserted.id,
          status: err.status,
          code: err.code,
        });
        return errorResponse(
          err.status === 504 ? 504 : 502,
          'GATEWAY_ORDER_CREATE_FAILED',
          'Failed to create payment order with gateway',
        );
      }
      throw err;
    }

    logSecurityEvent('payment_order_created', 'info', {
      order_id: attached.id,
      match_id: matchId,
      amount_minor: attached.amount_minor,
    });

    return jsonResponse(201, {
      ok: true,
      reused: false,
      order: toPublicOrder(attached, deps.razorpayKeyId),
    });
  } catch (err) {
    if (err instanceof GatewayHttpError) {
      return errorResponse(
        err.status === 504 ? 504 : 502,
        'GATEWAY_COMMUNICATION_ERROR',
        'Gateway communication error while resolving order',
      );
    }
    logSecurityEvent('create_order_unexpected_error', 'error', {
      message: err instanceof Error ? err.message : 'Unknown error',
    });
    return errorResponse(500, 'INTERNAL_ERROR', 'Unable to create payment order');
  }
}
