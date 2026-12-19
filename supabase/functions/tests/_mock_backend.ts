// Home Tutorly — Deterministic In-Memory Test Harness Mirroring 0002–0006 DB Invariants

import {
  DbError,
  type PaymentBackendRepository,
  type ProcessWebhookRpcInput,
  type TokenVerifier,
} from '../_shared/supabase.ts';
import type {
  CreateGatewayOrderInput,
  CreateGatewayRefundInput,
  RazorpayGateway,
} from '../_shared/razorpay.ts';
import type {
  AdminPermissionKey,
  AppRole,
  ContactUnlockPricing,
  MatchRow,
  PaymentOrderRow,
  PaymentStatus,
  PaymentTransactionRow,
  PaymentWebhookRow,
  ProfileRow,
  RazorpayOrderEntity,
  RazorpayPaymentEntity,
  RazorpayRefundEntity,
  RefundPolicySetting,
  RefundRow,
  RefundStatus,
  TeacherProfileRow,
  WebhookCaptureOutcome,
} from '../_shared/types.ts';

let seqCounter = 0;
function nextUuid(prefix: string): string {
  seqCounter += 1;
  const suffix = seqCounter.toString(16).padStart(12, '0');
  return `${prefix.slice(0, 8)}-0000-4000-8000-${suffix}`;
}

export class InMemoryPaymentRepo implements PaymentBackendRepository {
  profiles = new Map<string, ProfileRow>();
  roles = new Set<string>(); // `${userId}:${role}`
  adminPermissions = new Set<string>(); // `${userId}:${permission}`
  teacherProfiles = new Map<string, TeacherProfileRow>();
  matches = new Map<string, MatchRow>();
  teacherUnlocks = new Set<string>(); // match_id
  pricing: ContactUnlockPricing | null = { currency: 'INR', amount_minor: 19900 };
  refundPolicy: RefundPolicySetting | null = null; // Fail closed by default (C-01 pending)

  orders: PaymentOrderRow[] = [];
  transactions: PaymentTransactionRow[] = [];
  refunds: RefundRow[] = [];
  webhooks: (PaymentWebhookRow & { payload: Record<string, unknown> })[] = [];
  auditLogs: Array<{
    actorId: string;
    action: string;
    targetTable: string;
    targetId: string;
    metadata: Record<string, unknown>;
  }> = [];

  forceTransientRpcError = false;
  forceInsertOrderFailure: DbError | null = null;
  forceInsertRefundFailure: DbError | null = null;
  simulateOrderInsertYieldMs = 0;

  async getProfile(userId: string): Promise<ProfileRow | null> {
    return this.profiles.get(userId) ?? null;
  }

  async hasActiveRole(userId: string, role: AppRole): Promise<boolean> {
    return this.roles.has(`${userId}:${role}`);
  }

  async hasAdminPermission(userId: string, permission: AdminPermissionKey): Promise<boolean> {
    return this.adminPermissions.has(`${userId}:${permission}`);
  }

  async getTeacherProfile(userId: string): Promise<TeacherProfileRow | null> {
    return this.teacherProfiles.get(userId) ?? null;
  }

  async getMatch(matchId: string): Promise<MatchRow | null> {
    return this.matches.get(matchId) ?? null;
  }

  async hasTeacherUnlockForMatch(matchId: string): Promise<boolean> {
    return this.teacherUnlocks.has(matchId);
  }

  async hasCapturedOrderForMatch(matchId: string): Promise<boolean> {
    return this.orders.some(
      (o) => o.match_id === matchId && o.purpose === 'contact_unlock' && o.status === 'captured',
    );
  }

  async getContactUnlockPricing(): Promise<ContactUnlockPricing | null> {
    return this.pricing;
  }

  async getRefundPolicySetting(): Promise<RefundPolicySetting | null> {
    return this.refundPolicy;
  }

  async findOrderById(orderId: string): Promise<PaymentOrderRow | null> {
    return this.orders.find((o) => o.id === orderId) ?? null;
  }

  async findOrderByGatewayOrderId(gatewayOrderId: string): Promise<PaymentOrderRow | null> {
    return this.orders.find((o) => o.gateway_order_id === gatewayOrderId) ?? null;
  }

  async findOrderByIdempotencyKey(
    userId: string,
    matchId: string,
    idempotencyKey: string,
  ): Promise<PaymentOrderRow | null> {
    return (
      this.orders.find(
        (o) =>
          o.user_id === userId &&
          o.match_id === matchId &&
          o.purpose === 'contact_unlock' &&
          o.client_idempotency_key === idempotencyKey,
      ) ?? null
    );
  }

  async findActiveOrdersForMatch(matchId: string): Promise<PaymentOrderRow[]> {
    return this.orders.filter(
      (o) =>
        o.match_id === matchId &&
        o.purpose === 'contact_unlock' &&
        (o.status === 'created' || o.status === 'pending' || o.status === 'authorized'),
    );
  }

  async findStaleActiveOrders(limit: number): Promise<PaymentOrderRow[]> {
    return this.orders
      .filter((o) => o.status === 'created' || o.status === 'pending' || o.status === 'authorized')
      .slice(0, limit);
  }

  async insertPaymentOrder(input: {
    userId: string;
    matchId: string;
    clientIdempotencyKey: string;
    amountMinor: number;
    expiresAt: string;
  }): Promise<PaymentOrderRow> {
    if (this.simulateOrderInsertYieldMs > 0) {
      await new Promise((resolve) => setTimeout(resolve, this.simulateOrderInsertYieldMs));
    }
    if (this.forceInsertOrderFailure) {
      throw this.forceInsertOrderFailure;
    }
    if (
      this.orders.some(
        (o) =>
          o.user_id === input.userId &&
          o.match_id === input.matchId &&
          o.purpose === 'contact_unlock' &&
          o.client_idempotency_key === input.clientIdempotencyKey,
      )
    ) {
      throw new DbError('duplicate uq_payment_orders_idempotency', '23505');
    }
    if (
      this.orders.some(
        (o) =>
          o.match_id === input.matchId &&
          o.purpose === 'contact_unlock' &&
          (o.status === 'created' || o.status === 'pending' || o.status === 'authorized'),
      )
    ) {
      throw new DbError('duplicate uq_payment_orders_active_match', '23505');
    }

    const now = new Date().toISOString();
    const row: PaymentOrderRow = {
      id: nextUuid('0000order'),
      user_id: input.userId,
      match_id: input.matchId,
      purpose: 'contact_unlock',
      client_idempotency_key: input.clientIdempotencyKey,
      amount_minor: input.amountMinor,
      currency: 'INR',
      gateway: 'razorpay',
      gateway_order_id: null,
      status: 'created',
      expires_at: input.expiresAt,
      created_at: now,
      updated_at: now,
    };
    this.orders.push(row);
    return { ...row };
  }

  async updatePaymentOrderGatewayId(
    orderId: string,
    gatewayOrderId: string,
  ): Promise<PaymentOrderRow> {
    const order = this.orders.find((o) => o.id === orderId);
    if (!order) throw new DbError('order not found', '23503');
    order.gateway_order_id = gatewayOrderId;
    order.updated_at = new Date().toISOString();
    return { ...order };
  }

  async markPaymentOrderStatus(orderId: string, status: PaymentStatus): Promise<void> {
    const order = this.orders.find((o) => o.id === orderId);
    if (!order) throw new DbError('order not found', '23503');
    order.status = status;
    order.updated_at = new Date().toISOString();
  }

  async processRazorpayCaptureWebhook(
    input: ProcessWebhookRpcInput,
  ): Promise<WebhookCaptureOutcome> {
    if (this.forceTransientRpcError) {
      throw new DbError('connection reset during RPC', '08006');
    }

    // Snapshot for atomic rollback semantics on validation failure
    const snapshotOrders = structuredClone(this.orders);
    const snapshotTxs = structuredClone(this.transactions);
    const snapshotUnlocks = new Set(this.teacherUnlocks);
    const snapshotMatches = structuredClone(this.matches);
    const snapshotAudit = structuredClone(this.auditLogs);
    const snapshotWebhooks = structuredClone(this.webhooks);

    try {
      if (
        !input.p_gateway_order_id ||
        !input.p_gateway_payment_id ||
        !input.p_event_id ||
        input.p_currency !== 'INR' ||
        input.p_amount_minor <= 0
      ) {
        throw new DbError('Invalid capture arguments', '23514');
      }

      let wh = this.webhooks.find(
        (w) => w.gateway === input.p_gateway && w.event_id === input.p_event_id,
      );
      if (!wh) {
        wh = {
          id: nextUuid('0000whhk'),
          gateway: input.p_gateway,
          event_id: input.p_event_id,
          event_type: input.p_event_type,
          payload: input.p_payload,
          status: 'received',
          error_message: null,
          attempts: 1,
          processed_at: null,
        };
        this.webhooks.push(wh);
      }
      if (wh.processed_at !== null) {
        return 'duplicate_ignored';
      }

      const order = this.orders.find(
        (o) => o.gateway_order_id === input.p_gateway_order_id && o.gateway === input.p_gateway,
      );
      if (!order) {
        throw new DbError(`Unknown gateway_order_id ${input.p_gateway_order_id}`, '23514');
      }
      if (order.amount_minor !== input.p_amount_minor || order.currency !== input.p_currency) {
        throw new DbError('Payment amount/currency mismatch', '23514');
      }

      let tx = this.transactions.find((t) => t.gateway_payment_id === input.p_gateway_payment_id);
      const isNewPayment = !tx;
      if (!tx) {
        tx = {
          id: nextUuid('0000txnx'),
          order_id: order.id,
          gateway_payment_id: input.p_gateway_payment_id,
          amount_minor: input.p_amount_minor,
          status: 'captured',
          reconciliation_flag: null,
          reconciliation_reason: null,
          created_at: new Date().toISOString(),
        };
        this.transactions.push(tx);
      } else {
        if (tx.order_id !== order.id) {
          throw new DbError('Cross-order gateway_payment_id reuse rejected', '23514');
        }
        if (tx.amount_minor !== input.p_amount_minor) {
          throw new DbError('Existing payment amount mismatch', '23514');
        }
      }

      if (
        order.status === 'captured' ||
        order.status === 'refunded' ||
        order.status === 'partially_refunded'
      ) {
        if (!isNewPayment) {
          wh.status = 'processed';
          wh.processed_at = new Date().toISOString();
          wh.error_message = null;
          return 'already_captured';
        }
        tx.reconciliation_flag = 'second_charge';
        tx.reconciliation_reason = 'Second distinct gateway_payment_id captured on already-captured order';
        this.auditLogs.push({
          actorId: order.user_id,
          action: 'payment_exception_second_charge',
          targetTable: 'payment_transactions',
          targetId: tx.id,
          metadata: { reconciliation_flag: 'second_charge', gateway_payment_id: tx.gateway_payment_id },
        });
        wh.status = 'processed';
        wh.processed_at = new Date().toISOString();
        wh.error_message = 'SECOND_CHARGE_ON_CAPTURED_ORDER_MANUAL_REVIEW';
        return 'second_charge_manual_review';
      }

      const matchAlreadyUnlocked =
        this.teacherUnlocks.has(order.match_id) ||
        this.orders.some(
          (o2) =>
            o2.match_id === order.match_id &&
            o2.purpose === order.purpose &&
            o2.status === 'captured' &&
            o2.id !== order.id,
        );

      if (matchAlreadyUnlocked) {
        if (order.status === 'created' || order.status === 'pending' || order.status === 'authorized') {
          order.status = 'failed';
        }
        tx.reconciliation_flag = 'duplicate_match_charge';
        tx.reconciliation_reason = 'Another payment order already unlocked this match';
        this.auditLogs.push({
          actorId: order.user_id,
          action: 'payment_exception_duplicate_match_charge',
          targetTable: 'payment_transactions',
          targetId: tx.id,
          metadata: {
            reconciliation_flag: 'duplicate_match_charge',
            gateway_payment_id: tx.gateway_payment_id,
          },
        });
        wh.status = 'processed';
        wh.processed_at = new Date().toISOString();
        wh.error_message = 'DUPLICATE_MATCH_CHARGE_MANUAL_REVIEW';
        return 'duplicate_match_charge_manual_review';
      }

      if (order.status === 'failed') {
        tx.reconciliation_flag = 'late_capture';
        tx.reconciliation_reason = 'Valid capture received after order failed/expired';
        this.auditLogs.push({
          actorId: order.user_id,
          action: 'payment_exception_late_capture',
          targetTable: 'payment_transactions',
          targetId: tx.id,
          metadata: { reconciliation_flag: 'late_capture', gateway_payment_id: tx.gateway_payment_id },
        });
        wh.status = 'processed';
        wh.processed_at = new Date().toISOString();
        wh.error_message = 'LATE_CAPTURE_ON_FAILED_ORDER_MANUAL_REVIEW';
        return 'late_capture_manual_review';
      }

      order.status = 'captured';
      this.teacherUnlocks.add(order.match_id);
      const match = this.matches.get(order.match_id);
      if (match) match.status = 'contact_unlocked';
      wh.status = 'processed';
      wh.processed_at = new Date().toISOString();
      wh.error_message = null;
      return 'processed';
    } catch (err) {
      // Simulate PostgreSQL full transaction rollback on exception
      this.orders = snapshotOrders;
      this.transactions = snapshotTxs;
      this.teacherUnlocks = snapshotUnlocks;
      this.matches = snapshotMatches;
      this.auditLogs = snapshotAudit;
      this.webhooks = snapshotWebhooks;
      throw err;
    }
  }

  async findWebhookByEventId(
    gateway: 'razorpay',
    eventId: string,
  ): Promise<PaymentWebhookRow | null> {
    const found = this.webhooks.find((w) => w.gateway === gateway && w.event_id === eventId);
    return found ? { ...found } : null;
  }

  async recordWebhookOutcome(input: {
    gateway: 'razorpay';
    eventId: string;
    eventType: string;
    payload: Record<string, unknown>;
    status: 'processed' | 'failed';
    errorMessage: string | null;
    processedAt: string | null;
  }): Promise<void> {
    const existing = this.webhooks.find(
      (w) => w.gateway === input.gateway && w.event_id === input.eventId,
    );
    if (existing) {
      if (existing.processed_at !== null && input.status === 'failed') return;
      existing.status = input.status;
      existing.error_message = input.errorMessage;
      existing.processed_at = input.processedAt;
      existing.attempts += 1;
      return;
    }
    this.webhooks.push({
      id: nextUuid('0000whhk'),
      gateway: input.gateway,
      event_id: input.eventId,
      event_type: input.eventType,
      payload: input.payload,
      status: input.status,
      error_message: input.errorMessage,
      attempts: 1,
      processed_at: input.processedAt,
    });
  }

  async recordFailedPaymentTransaction(input: {
    orderId: string;
    gatewayPaymentId: string;
    amountMinor: number;
    payload: Record<string, unknown>;
  }): Promise<void> {
    if (this.transactions.some((t) => t.gateway_payment_id === input.gatewayPaymentId)) {
      return;
    }
    this.transactions.push({
      id: nextUuid('0000txnx'),
      order_id: input.orderId,
      gateway_payment_id: input.gatewayPaymentId,
      amount_minor: input.amountMinor,
      status: 'failed',
      reconciliation_flag: null,
      reconciliation_reason: null,
      created_at: new Date().toISOString(),
    });
  }

  async findTransactionById(transactionId: string): Promise<PaymentTransactionRow | null> {
    return this.transactions.find((t) => t.id === transactionId) ?? null;
  }

  async findTransactionByGatewayPaymentId(
    gatewayPaymentId: string,
  ): Promise<PaymentTransactionRow | null> {
    return this.transactions.find((t) => t.gateway_payment_id === gatewayPaymentId) ?? null;
  }

  async updateTransactionStatus(transactionId: string, status: PaymentStatus): Promise<void> {
    const tx = this.transactions.find((t) => t.id === transactionId);
    if (!tx) throw new DbError('tx not found', '23503');
    tx.status = status;
  }

  async listRefundsForTransaction(transactionId: string): Promise<RefundRow[]> {
    return this.refunds.filter((r) => r.transaction_id === transactionId).map((r) => ({ ...r }));
  }

  async findRefundByGatewayRefundId(gatewayRefundId: string): Promise<RefundRow | null> {
    return this.refunds.find((r) => r.gateway_refund_id === gatewayRefundId) ?? null;
  }

  async insertRefund(input: {
    transactionId: string;
    requestedBy: string;
    approvedBy: string;
    amountMinor: number;
    reason: string;
  }): Promise<RefundRow> {
    if (this.forceInsertRefundFailure) {
      throw this.forceInsertRefundFailure;
    }
    const tx = this.transactions.find((t) => t.id === input.transactionId);
    if (!tx || tx.status !== 'captured') {
      throw new DbError('Non-captured transaction', '23514');
    }
    if (
      this.refunds.some(
        (r) =>
          r.transaction_id === input.transactionId &&
          (r.status === 'requested' || r.status === 'processing'),
      )
    ) {
      throw new DbError('uq_refunds_active_tx violated', '23505');
    }
    const reserved = this.refunds
      .filter(
        (r) =>
          r.transaction_id === input.transactionId &&
          (r.status === 'requested' || r.status === 'processing' || r.status === 'succeeded'),
      )
      .reduce((acc, r) => acc + r.amount_minor, 0);
    if (reserved + input.amountMinor > tx.amount_minor) {
      throw new DbError('trg_refunds_validate_total exceeded', '23514');
    }

    const now = new Date().toISOString();
    const row: RefundRow = {
      id: nextUuid('0000rfnd'),
      transaction_id: input.transactionId,
      requested_by: input.requestedBy,
      approved_by: input.approvedBy,
      amount_minor: input.amountMinor,
      reason: input.reason,
      gateway_refund_id: null,
      status: 'requested',
      created_at: now,
      updated_at: now,
    };
    this.refunds.push(row);
    return { ...row };
  }

  async updateRefundState(
    refundId: string,
    patch: { status: RefundStatus; gatewayRefundId?: string | null },
  ): Promise<RefundRow> {
    const row = this.refunds.find((r) => r.id === refundId);
    if (!row) throw new DbError('refund not found', '23503');
    row.status = patch.status;
    if (patch.gatewayRefundId !== undefined) {
      row.gateway_refund_id = patch.gatewayRefundId;
    }
    row.updated_at = new Date().toISOString();
    return { ...row };
  }

  async insertAdminAuditLog(input: {
    actorId: string;
    action: string;
    targetTable: string;
    targetId: string;
    metadata: Record<string, unknown>;
  }): Promise<void> {
    this.auditLogs.push(input);
  }
}

export class MockRazorpayGateway implements RazorpayGateway {
  createOrderCalls = 0;
  createRefundCalls = 0;
  ordersByReceipt = new Map<string, RazorpayOrderEntity[]>();
  paymentsByOrder = new Map<string, RazorpayPaymentEntity[]>();
  paymentsById = new Map<string, RazorpayPaymentEntity>();
  failCreateOrderError: Error | null = null;
  failFetchOrderPaymentsError: Error | null = null;
  failCreateRefundError: Error | null = null;
  refundResultStatus: 'processed' | 'pending' = 'processed';

  async createOrder(input: CreateGatewayOrderInput): Promise<RazorpayOrderEntity> {
    this.createOrderCalls += 1;
    if (this.failCreateOrderError) throw this.failCreateOrderError;
    const entity: RazorpayOrderEntity = {
      id: `order_rzp_${this.createOrderCalls}`,
      amount: input.amountMinor,
      currency: input.currency,
      receipt: input.receipt,
      status: 'created',
    };
    const arr = this.ordersByReceipt.get(input.receipt) ?? [];
    arr.push(entity);
    this.ordersByReceipt.set(input.receipt, arr);
    return entity;
  }

  async fetchOrdersByReceipt(receipt: string): Promise<RazorpayOrderEntity[]> {
    return this.ordersByReceipt.get(receipt) ?? [];
  }

  async fetchOrderPayments(gatewayOrderId: string): Promise<RazorpayPaymentEntity[]> {
    if (this.failFetchOrderPaymentsError) throw this.failFetchOrderPaymentsError;
    return this.paymentsByOrder.get(gatewayOrderId) ?? [];
  }

  async fetchPaymentById(gatewayPaymentId: string): Promise<RazorpayPaymentEntity> {
    const p = this.paymentsById.get(gatewayPaymentId);
    if (!p) throw new Error('Payment not found');
    return p;
  }

  async createRefund(_input: CreateGatewayRefundInput): Promise<RazorpayRefundEntity> {
    this.createRefundCalls += 1;
    if (this.failCreateRefundError) throw this.failCreateRefundError;
    return {
      id: `rfnd_rzp_${this.createRefundCalls}`,
      payment_id: _input.gatewayPaymentId,
      amount: _input.amountMinor,
      currency: 'INR',
      status: this.refundResultStatus,
    };
  }
}

export function createStaticTokenVerifier(tokens: Record<string, string>): TokenVerifier {
  return async (token: string) => {
    const userId = tokens[token];
    return userId ? { userId } : null;
  };
}
