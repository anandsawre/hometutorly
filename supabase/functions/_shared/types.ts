// Home Tutorly — Shared Payment & Auth Domain Types (Strict TypeScript)
// Aligned 1:1 with migrations 0001–0006.

export type AppRole = 'parent' | 'teacher' | 'admin' | 'super_admin';

export type AccountStatus =
  | 'active'
  | 'suspended'
  | 'pending_verification'
  | 'deactivated';

export type VerificationStatus =
  | 'unsubmitted'
  | 'pending'
  | 'approved'
  | 'rejected'
  | 'resubmission_required';

export type MatchStatus =
  | 'proposed'
  | 'parent_interested'
  | 'teacher_accepted'
  | 'contact_unlocked'
  | 'active'
  | 'rejected'
  | 'cancelled'
  | 'completed';

export type PaymentStatus =
  | 'created'
  | 'pending'
  | 'authorized'
  | 'captured'
  | 'failed'
  | 'refunded'
  | 'partially_refunded';

export type RefundStatus = 'requested' | 'processing' | 'succeeded' | 'failed';

export type AdminPermissionKey =
  | 'users.manage'
  | 'teachers.verify'
  | 'matching.manage'
  | 'payments.read'
  | 'payments.refund'
  | 'support.manage'
  | 'reviews.moderate';

export type PaymentPurpose = 'contact_unlock';

export type WebhookCaptureOutcome =
  | 'processed'
  | 'duplicate_ignored'
  | 'already_captured'
  | 'second_charge_manual_review'
  | 'duplicate_match_charge_manual_review'
  | 'late_capture_manual_review';

export interface ProfileRow {
  id: string;
  status: AccountStatus;
}

export interface TeacherProfileRow {
  user_id: string;
  verification_status: VerificationStatus;
}

export interface MatchRow {
  id: string;
  parent_id: string;
  teacher_id: string;
  status: MatchStatus;
}

export interface ContactUnlockPricing {
  currency: 'INR';
  amount_minor: number;
}

export interface RefundPolicySetting {
  c01_approved?: boolean;
  max_refund_window_days?: number;
}

export interface PaymentOrderRow {
  id: string;
  user_id: string;
  match_id: string;
  purpose: PaymentPurpose;
  client_idempotency_key: string;
  amount_minor: number;
  currency: 'INR';
  gateway: 'razorpay';
  gateway_order_id: string | null;
  status: PaymentStatus;
  expires_at: string;
  created_at: string;
  updated_at: string;
}

export interface PaymentTransactionRow {
  id: string;
  order_id: string;
  gateway_payment_id: string;
  amount_minor: number;
  status: PaymentStatus;
  reconciliation_flag: string | null;
  reconciliation_reason: string | null;
  created_at: string;
}

export interface RefundRow {
  id: string;
  transaction_id: string;
  requested_by: string;
  approved_by: string | null;
  amount_minor: number;
  reason: string;
  gateway_refund_id: string | null;
  status: RefundStatus;
  created_at: string;
  updated_at: string;
}

export interface PaymentWebhookRow {
  id: string;
  gateway: string;
  event_id: string;
  event_type: string;
  status: 'received' | 'processed' | 'failed';
  error_message: string | null;
  attempts: number;
  processed_at: string | null;
}

export interface RazorpayOrderEntity {
  id: string;
  amount: number;
  currency: string;
  receipt?: string | null;
  status: string;
}

export interface RazorpayPaymentEntity {
  id: string;
  order_id: string;
  amount: number;
  currency: string;
  status: string;
  method?: string;
}

export interface RazorpayRefundEntity {
  id: string;
  payment_id: string;
  amount: number;
  currency: string;
  status: string;
}
