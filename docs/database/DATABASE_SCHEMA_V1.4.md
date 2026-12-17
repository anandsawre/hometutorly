# Home Tutorly — Authoritative PostgreSQL Database Schema (V1.4)

> **Status:** V1.4 Audited Specification — **Pending Migration Approval**  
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

## 2. V1.4 Schema Updates

### `public.payment_orders` (Client-Bound Idempotency)
- Replaces `idempotency_key` with:
  - `client_idempotency_key` `text` NOT NULL (sent by Flutter per checkout intent, e.g. UUIDv4)
  - `expires_at` `timestamptz` NOT NULL DEFAULT `(now() + interval '30 minutes')`
- **Unique Constraints & Partial Indexes:**
  - `uq_payment_orders_idempotency UNIQUE (user_id, match_id, purpose, client_idempotency_key)`
  - `uq_payment_orders_active_match UNIQUE (match_id, purpose) WHERE status IN ('created', 'pending', 'authorized')`
  - `uq_payment_orders_captured_match UNIQUE (match_id, purpose) WHERE status = 'captured'`
  - `uq_payment_orders_id_user_purpose UNIQUE (id, user_id, purpose)`

### `public.refunds` (Deadlock-Free Dual-Lock Trigger `trg_refunds_validate_total`)
```sql
-- Conceptual trigger logic for V1.4 (authored for migration 0005):
-- 1. Determine deterministic lock order if TG_OP = 'UPDATE' AND NEW.transaction_id IS DISTINCT FROM OLD.transaction_id:
--    v_first_tx  := LEAST(OLD.transaction_id, NEW.transaction_id);
--    v_second_tx := GREATEST(OLD.transaction_id, NEW.transaction_id);
--    PERFORM 1 FROM public.payment_transactions WHERE id = v_first_tx FOR UPDATE;
--    PERFORM 1 FROM public.payment_transactions WHERE id = v_second_tx FOR UPDATE;
--    ELSE:
--    PERFORM 1 FROM public.payment_transactions WHERE id = NEW.transaction_id FOR UPDATE;
-- 2. Validate NEW.transaction_id has status = 'captured'.
-- 3. Sum existing refunds on NEW.transaction_id (status IN ('requested','processing','succeeded') AND id <> NEW.id).
-- 4. Assert v_reserved + NEW.amount_minor <= v_captured_amount; else RAISE EXCEPTION ... USING ERRCODE = 'check_violation'.
```
*(All other tables, enums, composite FKs, PostGIS columns, `system_settings` pricing trigger, and `get_unlocked_parent_contact` match V1.3.)*
