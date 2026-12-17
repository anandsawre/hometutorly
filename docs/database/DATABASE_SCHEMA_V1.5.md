# Home Tutorly — PostgreSQL Database Schema (V1.5)

> **Status:** V1.5 Audited Specification — **Pending Migration Approval**  
> **Authoritative Public Table Count:** **30 tables**

---

## 1. Authoritative Public Table Inventory (30 Tables)

- **A. Identity & Access (3):** `profiles`, `user_roles`, `admin_permissions`
- **B. Parent Management (3):** `parent_profiles`, `parent_addresses`, `parent_preferences`
- **C. Teacher Management (6):** `teacher_profiles`, `teacher_qualifications`, `teacher_experience`, `teacher_subjects`, `teacher_availability`, `teacher_documents`
- **D. Tuition Requirements (3):** `tuition_requirements`, `tuition_subjects`, `tuition_preferences`
- **E. Matching (3):** `matches`, `match_status_history`, `teacher_unlocks`
- **F. Payments (4):** `payment_orders`, `payment_transactions`, `refunds`, `payment_webhooks`
- **G. Communication (4):** `conversations`, `conversation_participants`, `messages`, `notifications`
- **H. Platform Management (4):** `support_tickets`, `reviews`, `admin_audit_logs`, `system_settings`

---

## 2. V1.5 Schema & Trigger Updates

### `public.refunds` (Immutable `transaction_id` + Concurrency-Safe Validation)
- **Trigger `trg_refunds_validate_total` (`BEFORE INSERT OR UPDATE`):**
  1. If `TG_OP = 'UPDATE'` and `NEW.transaction_id IS DISTINCT FROM OLD.transaction_id`:
     `RAISE EXCEPTION 'refunds.transaction_id is immutable' USING ERRCODE = 'check_violation';`
  2. Lock parent `payment_transactions` row exclusively:
     `SELECT amount_minor, status INTO v_tx FROM public.payment_transactions WHERE id = NEW.transaction_id FOR UPDATE;`
  3. Assert `v_tx.status = 'captured'`.
  4. Sum reserved refunds (`status IN ('requested', 'processing', 'succeeded') AND id <> NEW.id`) and assert `v_reserved + NEW.amount_minor <= v_tx.amount_minor`.
  5. Prevent duplicate open refund requests on the same transaction if desired, or bound total via `v_reserved + NEW.amount_minor <= v_tx.amount_minor` + partial unique index `uq_refunds_active_tx UNIQUE (transaction_id) WHERE status IN ('requested', 'processing')`.

### `public.payment_orders` (Idempotency & Active-Order Uniqueness)
- `client_idempotency_key text NOT NULL`
- `expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 minutes')`
- `uq_payment_orders_idempotency UNIQUE (user_id, match_id, purpose, client_idempotency_key)`
- `uq_payment_orders_active_match UNIQUE (match_id, purpose) WHERE status IN ('created', 'pending', 'authorized')`
- `uq_payment_orders_captured_match UNIQUE (match_id, purpose) WHERE status = 'captured'`
- `uq_payment_orders_id_user_purpose UNIQUE (id, user_id, purpose)`

### Column-Level Guard Triggers (`0006`)
- `trg_conversation_participants_guard` (`BEFORE UPDATE` when not `service_role`): rejects changes to `conversation_id`, `user_id`, `joined_at`; allows only `last_read_at`.
- `trg_notifications_guard` (`BEFORE UPDATE` when not `service_role`): rejects changes to `id`, `user_id`, `type`, `title`, `body`, `data`, `created_at`; allows only `read_at`.
