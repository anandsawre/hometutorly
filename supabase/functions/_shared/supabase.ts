// Home Tutorly — Supabase Authentication & Service-Role Repository Abstractions

import { createClient } from 'jsr:@supabase/supabase-js@2';
import type {
  AccountStatus,
  AdminPermissionKey,
  AppRole,
  ContactUnlockPricing,
  MatchRow,
  PaymentOrderRow,
  PaymentStatus,
  PaymentTransactionRow,
  PaymentWebhookRow,
  ProfileRow,
  RefundPolicySetting,
  RefundRow,
  RefundStatus,
  TeacherProfileRow,
  WebhookCaptureOutcome,
} from './types.ts';

export interface AuthPrincipal {
  userId: string;
}

export type SelfProvisionableRole = 'parent' | 'teacher';

export interface AuthUserIdentity {
  userId: string;
  emailConfirmed: boolean;
  phoneConfirmed: boolean;
  authPhone: string | null;
  requestedRoleMeta: unknown;
  phoneMeta: unknown;
  fullNameMeta: unknown;
}

export interface ProvisionableProfileRow {
  id: string;
  status: AccountStatus;
  active_user_role: SelfProvisionableRole | null;
  email: string | null;
  phone: string | null;
  full_name: string;
}

export interface RoleProvisioningRepository {
  getAuthUserIdentity(userId: string): Promise<AuthUserIdentity | null>;
  getProvisionableProfile(userId: string): Promise<ProvisionableProfileRow | null>;
  listActiveRoles(userId: string): Promise<AppRole[]>;
  hasRevokedRole(userId: string, role: SelfProvisionableRole): Promise<boolean>;
  insertActiveRole(
    userId: string,
    role: SelfProvisionableRole,
  ): Promise<'inserted' | 'already_exists'>;
  ensureDomainProfile(userId: string, role: SelfProvisionableRole): Promise<void>;
  setInitialActiveUserRoleIfNull(
    userId: string,
    role: SelfProvisionableRole,
  ): Promise<SelfProvisionableRole | null>;
  syncProfileOptionalDetails(
    userId: string,
    patch: { phone?: string | null; fullName?: string | null },
  ): Promise<void>;
}

export class DbError extends Error {
  readonly pgCode: string | null;

  constructor(message: string, pgCode: string | null = null) {
    super(message);
    this.name = 'DbError';
    this.pgCode = pgCode;
  }
}

export interface ProcessWebhookRpcInput {
  p_gateway: 'razorpay';
  p_event_id: string;
  p_event_type: 'payment.captured' | 'order.paid';
  p_gateway_order_id: string;
  p_gateway_payment_id: string;
  p_amount_minor: number;
  p_currency: 'INR';
  p_payload: Record<string, unknown>;
}

export interface PaymentBackendRepository {
  getProfile(userId: string): Promise<ProfileRow | null>;
  hasActiveRole(userId: string, role: AppRole): Promise<boolean>;
  hasAdminPermission(userId: string, permission: AdminPermissionKey): Promise<boolean>;
  getTeacherProfile(userId: string): Promise<TeacherProfileRow | null>;
  getMatch(matchId: string): Promise<MatchRow | null>;
  hasTeacherUnlockForMatch(matchId: string): Promise<boolean>;
  hasCapturedOrderForMatch(matchId: string): Promise<boolean>;
  getContactUnlockPricing(): Promise<ContactUnlockPricing | null>;
  getRefundPolicySetting(): Promise<RefundPolicySetting | null>;

  findOrderById(orderId: string): Promise<PaymentOrderRow | null>;
  findOrderByGatewayOrderId(gatewayOrderId: string): Promise<PaymentOrderRow | null>;
  findOrderByIdempotencyKey(
    userId: string,
    matchId: string,
    idempotencyKey: string,
  ): Promise<PaymentOrderRow | null>;
  findActiveOrdersForMatch(matchId: string): Promise<PaymentOrderRow[]>;
  findStaleActiveOrders(limit: number): Promise<PaymentOrderRow[]>;
  insertPaymentOrder(input: {
    userId: string;
    matchId: string;
    clientIdempotencyKey: string;
    amountMinor: number;
    expiresAt: string;
  }): Promise<PaymentOrderRow>;
  updatePaymentOrderGatewayId(orderId: string, gatewayOrderId: string): Promise<PaymentOrderRow>;
  markPaymentOrderStatus(orderId: string, status: PaymentStatus): Promise<void>;

  processRazorpayCaptureWebhook(input: ProcessWebhookRpcInput): Promise<WebhookCaptureOutcome>;
  findWebhookByEventId(gateway: 'razorpay', eventId: string): Promise<PaymentWebhookRow | null>;
  recordWebhookOutcome(input: {
    gateway: 'razorpay';
    eventId: string;
    eventType: string;
    payload: Record<string, unknown>;
    status: 'processed' | 'failed';
    errorMessage: string | null;
    processedAt: string | null;
  }): Promise<void>;
  recordFailedPaymentTransaction(input: {
    orderId: string;
    gatewayPaymentId: string;
    amountMinor: number;
    payload: Record<string, unknown>;
  }): Promise<void>;

  findTransactionById(transactionId: string): Promise<PaymentTransactionRow | null>;
  findTransactionByGatewayPaymentId(gatewayPaymentId: string): Promise<PaymentTransactionRow | null>;
  updateTransactionStatus(transactionId: string, status: PaymentStatus): Promise<void>;
  listRefundsForTransaction(transactionId: string): Promise<RefundRow[]>;
  findRefundByGatewayRefundId(gatewayRefundId: string): Promise<RefundRow | null>;
  insertRefund(input: {
    transactionId: string;
    requestedBy: string;
    approvedBy: string;
    amountMinor: number;
    reason: string;
  }): Promise<RefundRow>;
  updateRefundState(
    refundId: string,
    patch: { status: RefundStatus; gatewayRefundId?: string | null },
  ): Promise<RefundRow>;
  insertAdminAuditLog(input: {
    actorId: string;
    action: string;
    targetTable: string;
    targetId: string;
    metadata: Record<string, unknown>;
  }): Promise<void>;
}

export type TokenVerifier = (bearerToken: string) => Promise<AuthPrincipal | null>;

function extractPgCode(error: { code?: string; message?: string } | null): string | null {
  if (!error) return null;
  return typeof error.code === 'string' && error.code ? error.code : null;
}

export function createSupabaseTokenVerifier(
  supabaseUrl: string,
  supabaseAnonKey: string,
): TokenVerifier {
  return async (bearerToken: string): Promise<AuthPrincipal | null> => {
    const client = createClient(supabaseUrl, supabaseAnonKey, {
      global: {
        headers: { Authorization: `Bearer ${bearerToken}` },
      },
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    });
    const { data, error } = await client.auth.getUser(bearerToken);
    if (error || !data?.user?.id) {
      return null;
    }
    return { userId: data.user.id };
  };
}

export function createServiceRoleRepository(
  supabaseUrl: string,
  supabaseServiceRoleKey: string,
): PaymentBackendRepository {
  const db = createClient(supabaseUrl, supabaseServiceRoleKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  });

  return {
    async getProfile(userId: string): Promise<ProfileRow | null> {
      const { data, error } = await db
        .from('profiles')
        .select('id, status')
        .eq('id', userId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as { id: string; status: AccountStatus } | null;
    },

    async hasActiveRole(userId: string, role: AppRole): Promise<boolean> {
      const { data, error } = await db
        .from('user_roles')
        .select('id')
        .eq('user_id', userId)
        .eq('role', role)
        .is('revoked_at', null)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data !== null;
    },

    async hasAdminPermission(userId: string, permission: AdminPermissionKey): Promise<boolean> {
      const { data, error } = await db
        .from('admin_permissions')
        .select('id')
        .eq('user_id', userId)
        .eq('permission_key', permission)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data !== null;
    },

    async getTeacherProfile(userId: string): Promise<TeacherProfileRow | null> {
      const { data, error } = await db
        .from('teacher_profiles')
        .select('user_id, verification_status')
        .eq('user_id', userId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as TeacherProfileRow | null;
    },

    async getMatch(matchId: string): Promise<MatchRow | null> {
      const { data, error } = await db
        .from('matches')
        .select('id, parent_id, teacher_id, status')
        .eq('id', matchId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as MatchRow | null;
    },

    async hasTeacherUnlockForMatch(matchId: string): Promise<boolean> {
      const { data, error } = await db
        .from('teacher_unlocks')
        .select('id')
        .eq('match_id', matchId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data !== null;
    },

    async hasCapturedOrderForMatch(matchId: string): Promise<boolean> {
      const { data, error } = await db
        .from('payment_orders')
        .select('id')
        .eq('match_id', matchId)
        .eq('purpose', 'contact_unlock')
        .eq('status', 'captured')
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data !== null;
    },

    async getContactUnlockPricing(): Promise<ContactUnlockPricing | null> {
      const { data, error } = await db
        .from('system_settings')
        .select('value')
        .eq('key', 'contact_unlock_pricing')
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      if (!data || !data.value || typeof data.value !== 'object') {
        return null;
      }
      const val = data.value as Record<string, unknown>;
      if (val.currency !== 'INR' || typeof val.amount_minor !== 'number') {
        return null;
      }
      if (!Number.isSafeInteger(val.amount_minor) || val.amount_minor <= 0) {
        return null;
      }
      return { currency: 'INR', amount_minor: val.amount_minor };
    },

    async getRefundPolicySetting(): Promise<RefundPolicySetting | null> {
      const { data, error } = await db
        .from('system_settings')
        .select('value')
        .eq('key', 'refund_policy')
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      if (!data || !data.value || typeof data.value !== 'object') {
        return null;
      }
      return data.value as RefundPolicySetting;
    },

    async findOrderById(orderId: string): Promise<PaymentOrderRow | null> {
      const { data, error } = await db
        .from('payment_orders')
        .select('*')
        .eq('id', orderId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as PaymentOrderRow | null;
    },

    async findOrderByGatewayOrderId(gatewayOrderId: string): Promise<PaymentOrderRow | null> {
      const { data, error } = await db
        .from('payment_orders')
        .select('*')
        .eq('gateway_order_id', gatewayOrderId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as PaymentOrderRow | null;
    },

    async findOrderByIdempotencyKey(
      userId: string,
      matchId: string,
      idempotencyKey: string,
    ): Promise<PaymentOrderRow | null> {
      const { data, error } = await db
        .from('payment_orders')
        .select('*')
        .eq('user_id', userId)
        .eq('match_id', matchId)
        .eq('purpose', 'contact_unlock')
        .eq('client_idempotency_key', idempotencyKey)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as PaymentOrderRow | null;
    },

    async findActiveOrdersForMatch(matchId: string): Promise<PaymentOrderRow[]> {
      const { data, error } = await db
        .from('payment_orders')
        .select('*')
        .eq('match_id', matchId)
        .eq('purpose', 'contact_unlock')
        .in('status', ['created', 'pending', 'authorized'])
        .order('created_at', { ascending: false });
      if (error) throw new DbError(error.message, extractPgCode(error));
      return (data ?? []) as PaymentOrderRow[];
    },

    async findStaleActiveOrders(limit: number): Promise<PaymentOrderRow[]> {
      const { data, error } = await db
        .from('payment_orders')
        .select('*')
        .in('status', ['created', 'pending', 'authorized'])
        .order('created_at', { ascending: true })
        .limit(limit);
      if (error) throw new DbError(error.message, extractPgCode(error));
      return (data ?? []) as PaymentOrderRow[];
    },

    async insertPaymentOrder(input: {
      userId: string;
      matchId: string;
      clientIdempotencyKey: string;
      amountMinor: number;
      expiresAt: string;
    }): Promise<PaymentOrderRow> {
      const { data, error } = await db
        .from('payment_orders')
        .insert({
          user_id: input.userId,
          match_id: input.matchId,
          purpose: 'contact_unlock',
          client_idempotency_key: input.clientIdempotencyKey,
          amount_minor: input.amountMinor,
          currency: 'INR',
          gateway: 'razorpay',
          status: 'created',
          expires_at: input.expiresAt,
        })
        .select('*')
        .single();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as PaymentOrderRow;
    },

    async updatePaymentOrderGatewayId(
      orderId: string,
      gatewayOrderId: string,
    ): Promise<PaymentOrderRow> {
      const { data, error } = await db
        .from('payment_orders')
        .update({ gateway_order_id: gatewayOrderId })
        .eq('id', orderId)
        .select('*')
        .single();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as PaymentOrderRow;
    },

    async markPaymentOrderStatus(orderId: string, status: PaymentStatus): Promise<void> {
      const { error } = await db
        .from('payment_orders')
        .update({ status })
        .eq('id', orderId);
      if (error) throw new DbError(error.message, extractPgCode(error));
    },

    async processRazorpayCaptureWebhook(
      input: ProcessWebhookRpcInput,
    ): Promise<WebhookCaptureOutcome> {
      const { data, error } = await db.rpc('process_razorpay_capture_webhook', input);
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as WebhookCaptureOutcome;
    },

    async findWebhookByEventId(
      gateway: 'razorpay',
      eventId: string,
    ): Promise<PaymentWebhookRow | null> {
      const { data, error } = await db
        .from('payment_webhooks')
        .select('id, gateway, event_id, event_type, status, error_message, attempts, processed_at')
        .eq('gateway', gateway)
        .eq('event_id', eventId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as PaymentWebhookRow | null;
    },

    async recordWebhookOutcome(input: {
      gateway: 'razorpay';
      eventId: string;
      eventType: string;
      payload: Record<string, unknown>;
      status: 'processed' | 'failed';
      errorMessage: string | null;
      processedAt: string | null;
    }): Promise<void> {
      const existing = await this.findWebhookByEventId(input.gateway, input.eventId);
      if (existing) {
        if (existing.processed_at !== null && input.status === 'failed') {
          return;
        }
        const { error } = await db
          .from('payment_webhooks')
          .update({
            status: input.status,
            error_message: input.errorMessage,
            processed_at: input.processedAt,
            attempts: existing.attempts + 1,
          })
          .eq('id', existing.id);
        if (error) throw new DbError(error.message, extractPgCode(error));
        return;
      }

      const { error } = await db.from('payment_webhooks').insert({
        gateway: input.gateway,
        event_id: input.eventId,
        event_type: input.eventType,
        payload: input.payload,
        status: input.status,
        error_message: input.errorMessage,
        attempts: 1,
        processed_at: input.processedAt,
      });
      if (error) throw new DbError(error.message, extractPgCode(error));
    },

    async recordFailedPaymentTransaction(input: {
      orderId: string;
      gatewayPaymentId: string;
      amountMinor: number;
      payload: Record<string, unknown>;
    }): Promise<void> {
      const { error } = await db.from('payment_transactions').upsert(
        {
          order_id: input.orderId,
          gateway_payment_id: input.gatewayPaymentId,
          amount_minor: input.amountMinor,
          status: 'failed',
          raw_metadata: input.payload,
        },
        { onConflict: 'gateway_payment_id', ignoreDuplicates: true },
      );
      if (error) throw new DbError(error.message, extractPgCode(error));
    },

    async findTransactionById(transactionId: string): Promise<PaymentTransactionRow | null> {
      const { data, error } = await db
        .from('payment_transactions')
        .select('*')
        .eq('id', transactionId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as PaymentTransactionRow | null;
    },

    async findTransactionByGatewayPaymentId(
      gatewayPaymentId: string,
    ): Promise<PaymentTransactionRow | null> {
      const { data, error } = await db
        .from('payment_transactions')
        .select('*')
        .eq('gateway_payment_id', gatewayPaymentId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as PaymentTransactionRow | null;
    },

    async updateTransactionStatus(transactionId: string, status: PaymentStatus): Promise<void> {
      const { error } = await db
        .from('payment_transactions')
        .update({ status })
        .eq('id', transactionId);
      if (error) throw new DbError(error.message, extractPgCode(error));
    },

    async listRefundsForTransaction(transactionId: string): Promise<RefundRow[]> {
      const { data, error } = await db
        .from('refunds')
        .select('*')
        .eq('transaction_id', transactionId)
        .order('created_at', { ascending: true });
      if (error) throw new DbError(error.message, extractPgCode(error));
      return (data ?? []) as RefundRow[];
    },

    async findRefundByGatewayRefundId(gatewayRefundId: string): Promise<RefundRow | null> {
      const { data, error } = await db
        .from('refunds')
        .select('*')
        .eq('gateway_refund_id', gatewayRefundId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as RefundRow | null;
    },

    async insertRefund(input: {
      transactionId: string;
      requestedBy: string;
      approvedBy: string;
      amountMinor: number;
      reason: string;
    }): Promise<RefundRow> {
      const { data, error } = await db
        .from('refunds')
        .insert({
          transaction_id: input.transactionId,
          requested_by: input.requestedBy,
          approved_by: input.approvedBy,
          amount_minor: input.amountMinor,
          reason: input.reason,
          status: 'requested',
        })
        .select('*')
        .single();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as RefundRow;
    },

    async updateRefundState(
      refundId: string,
      patch: { status: RefundStatus; gatewayRefundId?: string | null },
    ): Promise<RefundRow> {
      const payload: Record<string, unknown> = { status: patch.status };
      if (patch.gatewayRefundId !== undefined) {
        payload.gateway_refund_id = patch.gatewayRefundId;
      }
      const { data, error } = await db
        .from('refunds')
        .update(payload)
        .eq('id', refundId)
        .select('*')
        .single();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as RefundRow;
    },

    async insertAdminAuditLog(input: {
      actorId: string;
      action: string;
      targetTable: string;
      targetId: string;
      metadata: Record<string, unknown>;
    }): Promise<void> {
      const { error } = await db.from('admin_audit_logs').insert({
        actor_id: input.actorId,
        action: input.action,
        target_table: input.targetTable,
        target_id: input.targetId,
        metadata: input.metadata,
      });
      if (error) throw new DbError(error.message, extractPgCode(error));
    },
  };
}

export function createRoleProvisioningRepository(
  supabaseUrl: string,
  supabaseServiceRoleKey: string,
): RoleProvisioningRepository {
  const db = createClient(supabaseUrl, supabaseServiceRoleKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  });

  return {
    async getAuthUserIdentity(userId: string): Promise<AuthUserIdentity | null> {
      const { data, error } = await db.auth.admin.getUserById(userId);
      if (error || !data?.user) {
        return null;
      }
      const user = data.user;
      const meta = (user.user_metadata ?? {}) as Record<string, unknown>;
      return {
        userId: user.id,
        emailConfirmed: Boolean(user.email_confirmed_at),
        phoneConfirmed: Boolean(user.phone_confirmed_at),
        authPhone: typeof user.phone === 'string' && user.phone.trim() ? user.phone.trim() : null,
        requestedRoleMeta: meta.requested_role,
        phoneMeta: meta.phone,
        fullNameMeta: meta.full_name,
      };
    },

    async getProvisionableProfile(userId: string): Promise<ProvisionableProfileRow | null> {
      const { data, error } = await db
        .from('profiles')
        .select('id, status, active_user_role, email, phone, full_name')
        .eq('id', userId)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data as ProvisionableProfileRow | null;
    },

    async listActiveRoles(userId: string): Promise<AppRole[]> {
      const { data, error } = await db
        .from('user_roles')
        .select('role')
        .eq('user_id', userId)
        .is('revoked_at', null);
      if (error) throw new DbError(error.message, extractPgCode(error));
      return (data ?? []).map((row) => (row as { role: AppRole }).role);
    },

    async hasRevokedRole(userId: string, role: SelfProvisionableRole): Promise<boolean> {
      const { data, error } = await db
        .from('user_roles')
        .select('id')
        .eq('user_id', userId)
        .eq('role', role)
        .not('revoked_at', 'is', null)
        .limit(1)
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      return data !== null;
    },

    async insertActiveRole(
      userId: string,
      role: SelfProvisionableRole,
    ): Promise<'inserted' | 'already_exists'> {
      const { error } = await db.from('user_roles').insert({
        user_id: userId,
        role,
        granted_by: userId,
      });
      if (!error) {
        return 'inserted';
      }
      if (extractPgCode(error) === '23505') {
        return 'already_exists';
      }
      throw new DbError(error.message, extractPgCode(error));
    },

    async ensureDomainProfile(userId: string, role: SelfProvisionableRole): Promise<void> {
      const table = role === 'teacher' ? 'teacher_profiles' : 'parent_profiles';
      const { error } = await db
        .from(table)
        .upsert({ user_id: userId }, { onConflict: 'user_id', ignoreDuplicates: true });
      if (error) throw new DbError(error.message, extractPgCode(error));
    },

    async setInitialActiveUserRoleIfNull(
      userId: string,
      role: SelfProvisionableRole,
    ): Promise<SelfProvisionableRole | null> {
      const { data, error } = await db
        .from('profiles')
        .update({ active_user_role: role })
        .eq('id', userId)
        .is('active_user_role', null)
        .select('active_user_role')
        .maybeSingle();
      if (error) throw new DbError(error.message, extractPgCode(error));
      if (data && typeof (data as { active_user_role?: unknown }).active_user_role === 'string') {
        return (data as { active_user_role: SelfProvisionableRole }).active_user_role;
      }
      const latest = await db
        .from('profiles')
        .select('active_user_role')
        .eq('id', userId)
        .maybeSingle();
      if (latest.error) throw new DbError(latest.error.message, extractPgCode(latest.error));
      return (latest.data as { active_user_role: SelfProvisionableRole | null } | null)
        ?.active_user_role ?? null;
    },

    async syncProfileOptionalDetails(
      userId: string,
      patch: { phone?: string | null; fullName?: string | null },
    ): Promise<void> {
      if (patch.phone) {
        const { error } = await db
          .from('profiles')
          .update({ phone: patch.phone })
          .eq('id', userId)
          .is('phone', null);
        if (error && extractPgCode(error) !== '23505') {
          throw new DbError(error.message, extractPgCode(error));
        }
      }
      if (patch.fullName) {
        const { error } = await db
          .from('profiles')
          .update({ full_name: patch.fullName })
          .eq('id', userId)
          .eq('full_name', '');
        if (error) throw new DbError(error.message, extractPgCode(error));
      }
    },
  };
}
