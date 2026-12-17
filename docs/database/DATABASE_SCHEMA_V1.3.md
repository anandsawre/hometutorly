# Home Tutorly — PostgreSQL Database Schema (V1.3)

> **Status:** Pre-Migration Audited Specification — **Pending Execution Approval**  
> **Target Engine:** Supabase PostgreSQL 17 (`pgcrypto`, `postgis` in `extensions` schema)

---

## 1. Migration Sequence (`0001`–`0007`)

1. `0001_extensions_and_enums.sql` (`pgcrypto`, `postgis`, `pgtap` in dev/test; enums)
2. `0002_identity_and_roles.sql` (`profiles`, `user_roles`, `admin_permissions`, `system_settings`, RLS helpers, guards)
3. `0003_parent_and_teacher_domains.sql` (`parent_profiles`, `parent_addresses`, `parent_preferences`, `teacher_profiles`, `teacher_qualifications`, `teacher_experience`, `teacher_subjects`, `teacher_availability`, `teacher_documents`)
4. `0004_requirements_and_matching.sql` (`tuition_requirements`, `tuition_subjects`, `tuition_preferences`, `matches`, `match_status_history`)
5. `0005_payments_and_unlocks.sql` (`payment_orders`, `payment_transactions`, `refunds`, `payment_webhooks`, `teacher_unlocks`, `process_razorpay_capture_webhook`, `get_unlocked_parent_contact`)
6. `0006_communication_and_platform.sql` (`conversations`, `conversation_participants`, `messages`, `notifications`, `support_tickets`, `reviews`, `admin_audit_logs`)
7. `0007_storage_buckets_and_policies.sql`

---

## 2. Pricing Safety (`public.system_settings`)

- `system_settings`: `key text PK`, `value jsonb NOT NULL`, `description text`, `updated_by uuid FK -> profiles(id)`, `updated_at timestamptz NOT NULL DEFAULT now()`.
- **Trigger `trg_system_settings_validate_pricing`** (`BEFORE INSERT OR UPDATE` when `NEW.key = 'contact_unlock_pricing'`):
  - Requires `jsonb_typeof(NEW.value) = 'object'`.
  - Requires `(NEW.value->>'currency') = 'INR'`.
  - Requires `(NEW.value->>'amount_minor') ~ '^[0-9]+$'` and `(NEW.value->>'amount_minor')::bigint > 0`.
  - Rejects `0`, negative, non-numeric, or missing amounts with `ERRCODE = 'check_violation'`.
  - No default `amount_minor = 0` row is seeded; Super Admin must explicitly configure a positive INR paise amount before `create-payment-order` accepts requests.

---

## 3. Payment Orders, Transactions, Refunds & Webhooks (`0005`)

### `public.payment_orders`
- `id` `uuid` PK DEFAULT `gen_random_uuid()`
- `user_id` `uuid` NOT NULL FK -> `public.profiles(id)`
- `match_id` `uuid` NOT NULL FK -> `public.matches(id)`
- `purpose` `text` NOT NULL CHECK (`purpose = 'contact_unlock'`)
- `idempotency_key` `text` NOT NULL UNIQUE
- `amount_minor` `bigint` NOT NULL CHECK (`amount_minor > 0`)
- `currency` `text` NOT NULL DEFAULT `'INR'` CHECK (`currency = 'INR'`)
- `gateway` `text` NOT NULL DEFAULT `'razorpay'` CHECK (`gateway = 'razorpay'`)
- `gateway_order_id` `text` UNIQUE NULL
- `status` `payment_status` NOT NULL DEFAULT `'created'`
- `expires_at` `timestamptz` NULL
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- `updated_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Constraints & Indexes:**
  - `uq_payment_orders_id_user_purpose UNIQUE (id, user_id, purpose)`
  - `uq_payment_orders_active_match UNIQUE (match_id, purpose) WHERE status IN ('created', 'pending', 'authorized')`
  - `uq_payment_orders_captured_match UNIQUE (match_id, purpose) WHERE status = 'captured'`

### `public.payment_transactions`
- `id` `uuid` PK DEFAULT `gen_random_uuid()`
- `order_id` `uuid` NOT NULL FK -> `public.payment_orders(id)`
- `gateway_payment_id` `text` UNIQUE NOT NULL
- `amount_minor` `bigint` NOT NULL CHECK (`amount_minor > 0`)
- `status` `payment_status` NOT NULL
- `raw_metadata` `jsonb` NOT NULL DEFAULT `'{}'::jsonb`
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`

### `public.refunds` (Concurrency-Safe)
- `id` `uuid` PK DEFAULT `gen_random_uuid()`
- `transaction_id` `uuid` NOT NULL FK -> `public.payment_transactions(id)`
- `requested_by` `uuid` NOT NULL FK -> `public.profiles(id)`
- `approved_by` `uuid` NULL FK -> `public.profiles(id)`
- `amount_minor` `bigint` NOT NULL CHECK (`amount_minor > 0`)
- `reason` `text` NOT NULL
- `gateway_refund_id` `text` UNIQUE NULL
- `status` `refund_status` NOT NULL DEFAULT `'requested'`
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- `updated_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Concurrency-Safe Trigger `trg_refunds_validate_total`** (`BEFORE INSERT OR UPDATE`):
  1. Locks parent transaction row:
     `SELECT amount_minor, status INTO v_tx FROM public.payment_transactions WHERE id = NEW.transaction_id FOR UPDATE;`
  2. Asserts `v_tx.status = 'captured'`.
  3. Sums reserved refunds:
     `SELECT COALESCE(SUM(amount_minor), 0) INTO v_reserved FROM public.refunds WHERE transaction_id = NEW.transaction_id AND id <> NEW.id AND status IN ('requested', 'processing', 'succeeded');`
  4. Asserts `v_reserved + NEW.amount_minor <= v_tx.amount_minor`; otherwise raises exception.

### `public.payment_webhooks`
- `id` `uuid` PK DEFAULT `gen_random_uuid()`
- `gateway` `text` NOT NULL DEFAULT `'razorpay'`
- `event_id` `text` NOT NULL
- `event_type` `text` NOT NULL
- `payload` `jsonb` NOT NULL
- `status` `text` NOT NULL DEFAULT `'received'` CHECK (`status IN ('received', 'processed', 'failed')`)
- `error_message` `text` NULL
- `attempts` `integer` NOT NULL DEFAULT `1`
- `processed_at` `timestamptz` NULL
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Unique Constraint:** `uq_payment_webhook (gateway, event_id)`

---

## 4. Protected Contact Access RPC (`get_unlocked_parent_contact`)

- **Signature:** `public.get_unlocked_parent_contact(p_match_id uuid)`
- **Security:** `SECURITY DEFINER`, `SET search_path = public, auth`
- **Privileges:** `REVOKE ALL ON FUNCTION public.get_unlocked_parent_contact(uuid) FROM PUBLIC; GRANT EXECUTE ON FUNCTION public.get_unlocked_parent_contact(uuid) TO authenticated;`
- **Authorization Checks:**
  1. `auth.uid() IS NOT NULL`
  2. `public.current_user_is_active()` (rejects suspended/deactivated accounts)
  3. `matches.teacher_id = auth.uid()`
  4. `EXISTS (SELECT 1 FROM public.teacher_unlocks WHERE match_id = p_match_id AND teacher_id = auth.uid())`
- **Returned Fields (Explicit Allowlist):**
  - `parent_full_name` (`profiles.full_name`)
  - `parent_phone` (`profiles.phone`)
  - `parent_email` (`profiles.email`)
  - **Parent's Full Service Address** (`address_line_1`, `address_line_2`, `city`, `state`, `postal_code`, `latitude`, `longitude`) from the `tuition_requirements.address_id` linked to that match — **included** because home tutoring requires the Teacher to visit the Parent's service address after unlocking.
