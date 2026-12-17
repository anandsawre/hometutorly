# Home Tutorly — PostgreSQL Database Schema (V1.2)

> **Status:** V1.2 Specification Incorporating Approved Business Decisions — **Pending Migration Approval**  
> **Target Engine:** Supabase PostgreSQL 17 (`pgcrypto`, `postgis`)  
> **Note:** V1.1 documents remain preserved as historical references.

---

## 1. Key Schema Enhancements in V1.2

- **Composite Ownership Foreign Keys** across `parent_addresses -> tuition_requirements -> matches -> teacher_unlocks`.
- **Order-to-Match Binding** via `matches` created before `payment_orders` (`0004` Requirements & Matching -> `0005` Payments & Unlocks) so `payment_orders.match_id` references `matches(id)` directly, and `teacher_unlocks` binds `(payment_order_id, teacher_id, purpose)` to `payment_orders(id, user_id, purpose)`!
- **Super Admin Configurable Pricing** in `public.system_settings` (`key = 'contact_unlock_pricing'`).

### Corrected Migration Order (Zero Forward References)
1. `0001_extensions_and_enums.sql`
2. `0002_identity_and_roles.sql` (`profiles`, `user_roles`, `admin_permissions`, `system_settings`, RLS helpers)
3. `0003_parent_and_teacher_domains.sql` (`parent_*`, `teacher_*`)
4. `0004_requirements_and_matching.sql` (`tuition_*`, `matches`, `match_status_history`)
5. `0005_payments_and_unlocks.sql` (`payment_orders`, `payment_transactions`, `refunds`, `payment_webhooks`, `teacher_unlocks`)
6. `0006_communication_and_platform.sql` (`conversations`, `conversation_participants`, `messages`, `notifications`, `support_tickets`, `reviews`, `admin_audit_logs`)
7. `0007_storage_buckets_and_policies.sql`

---

## 2. Pricing Configuration (`system_settings`)

- Row key: `'contact_unlock_pricing'`
- Value schema (`jsonb`):
  ```json
  {
    "amount_minor": 0,
    "currency": "INR",
    "updated_at": "2026-12-17T00:00:00Z"
  }
  ```
- **Constraints:** `system_settings` writable only by `super_admin`. `create-payment-order` Edge Function reads `amount_minor` server-side and snapshots it into `payment_orders.amount_minor`. Existing orders are never altered when `contact_unlock_pricing` changes.

---

## 3. Updated Composite Keys & Integrity Constraints

### `public.parent_addresses` (`0003`)
- Retains all V1.1 columns + `location` `extensions.geography(Point, 4326)` + `GIST` index.
- **Additional Unique Constraint:** `uq_parent_addresses_id_parent UNIQUE (id, parent_id)`

### `public.tuition_requirements` (`0004`)
- **Composite FK:** `FOREIGN KEY (address_id, parent_id) REFERENCES public.parent_addresses(id, parent_id)`
- **Additional Unique Constraint:** `uq_tuition_req_id_parent UNIQUE (id, parent_id)`

### `public.matches` (`0004`)
- **Composite FK:** `FOREIGN KEY (requirement_id, parent_id) REFERENCES public.tuition_requirements(id, parent_id)`
- **Checks:** `CHECK (parent_id <> teacher_id)`
- **Unique Constraints:**
  - `uq_matches_req_teacher UNIQUE (requirement_id, teacher_id)`
  - `uq_matches_id_teacher UNIQUE (id, teacher_id)`

### `public.payment_orders` (`0005`)
- `id` `uuid` PK DEFAULT `gen_random_uuid()`
- `user_id` `uuid` NOT NULL FK -> `public.profiles(id)` *(must be the paying Teacher for `contact_unlock`)*
- `match_id` `uuid` NOT NULL FK -> `public.matches(id)`
- `purpose` `text` NOT NULL CHECK (`purpose IN ('contact_unlock')`)
- `amount_minor` `bigint` NOT NULL CHECK (`amount_minor > 0`) *(snapshotted from `system_settings` in paise)*
- `currency` `text` NOT NULL DEFAULT `'INR'` CHECK (`currency = 'INR'`)
- `gateway` `text` NOT NULL DEFAULT `'razorpay'` CHECK (`gateway = 'razorpay'`)
- `gateway_order_id` `text` UNIQUE NULL
- `status` `payment_status` NOT NULL DEFAULT `'created'`
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- `updated_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Unique Constraint:** `uq_payment_orders_id_user_purpose UNIQUE (id, user_id, purpose)`
- **Partial Unique Index:** Prevent multiple simultaneous captured unlock orders for the same match: `uq_payment_orders_captured_match UNIQUE (match_id, purpose) WHERE status = 'captured'`

### `public.payment_transactions` (`0005`)
- `id` `uuid` PK, `order_id` `uuid` NOT NULL FK -> `payment_orders(id)`, `gateway_payment_id` `text` UNIQUE NOT NULL, `amount_minor` `bigint` NOT NULL CHECK (`amount_minor > 0`), `status` `payment_status` NOT NULL, `raw_metadata` `jsonb` NOT NULL DEFAULT `'{}'::jsonb`, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.

### `public.refunds` (`0005`)
- `id` `uuid` PK, `transaction_id` `uuid` NOT NULL FK -> `payment_transactions(id)`, `requested_by` `uuid` NOT NULL FK -> `profiles(id)`, `approved_by` `uuid` NULL FK -> `profiles(id)`, `amount_minor` `bigint` NOT NULL CHECK (`amount_minor > 0`), `reason` `text` NOT NULL, `gateway_refund_id` `text` UNIQUE NULL, `status` `refund_status` NOT NULL DEFAULT `'requested'`, `created_at` `timestamptz`, `updated_at` `timestamptz`.
- **Trigger (`trg_refunds_validate_total`):** `BEFORE INSERT OR UPDATE` verifies parent `payment_transactions.status = 'captured'` and `SUM(amount_minor WHERE status IN ('requested','processing','succeeded')) <= payment_transactions.amount_minor`.

### `public.payment_webhooks` (`0005`)
- `id` `uuid` PK, `gateway` `text` NOT NULL DEFAULT `'razorpay'`, `event_id` `text` NOT NULL, `event_type` `text` NOT NULL, `payload` `jsonb` NOT NULL, `processed_at` `timestamptz` NULL, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.
- **Unique Constraint:** `uq_payment_webhook (gateway, event_id)`

### `public.teacher_unlocks` (`0005`)
- `id` `uuid` PK DEFAULT `gen_random_uuid()`
- `match_id` `uuid` NOT NULL UNIQUE
- `teacher_id` `uuid` NOT NULL
- `payment_order_id` `uuid` NOT NULL UNIQUE
- `purpose` `text` NOT NULL DEFAULT `'contact_unlock'` CHECK (`purpose = 'contact_unlock'`)
- `unlocked_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Composite Foreign Keys:**
  - `FOREIGN KEY (match_id, teacher_id) REFERENCES public.matches(id, teacher_id)`
  - `FOREIGN KEY (payment_order_id, teacher_id, purpose) REFERENCES public.payment_orders(id, user_id, purpose)`
- **Triggers:**
  - `trg_teacher_unlocks_verify_captured` (`BEFORE INSERT`): asserts `payment_orders.status = 'captured'` and `payment_orders.match_id = NEW.match_id`.
  - `trg_teacher_unlocks_immutable` (`BEFORE UPDATE OR DELETE`): raises exception so unlock records cannot be tampered with.

---

## 4. Protected Contact Access

- `public.get_unlocked_parent_contact(p_match_id uuid)` (`SECURITY DEFINER`, `SET search_path = public`):
  - Verifies `auth.uid()` is the `teacher_id` of `p_match_id` AND `EXISTS (SELECT 1 FROM teacher_unlocks WHERE match_id = p_match_id AND teacher_id = auth.uid())`.
  - Only then returns Parent `full_name`, `phone`, `email`, and `parent_addresses` for that match's `tuition_requirement`.
