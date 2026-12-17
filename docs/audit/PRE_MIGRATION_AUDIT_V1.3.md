# Home Tutorly — Final Pre-Migration Security Audit (V1.3)

**Scope:** Complete pre-migration security, concurrency, pricing, and relational integrity audit of V1.2 architecture documents against the Home Tutorly monorepo (`apps/user_app`, `apps/admin_app`, `packages/*`, `supabase/config.toml`).  
**Status:** Audit & Design Complete — **No migrations applied; no security claims made without executable pgTAP execution.**

---

## 1. Critical Findings & V1.3 Corrections

| ID | Area | V1.2 Vulnerability / Gap | V1.3 Correction |
|---|---|---|---|
| **SEC-01** | Pricing Safety | `system_settings['contact_unlock_pricing']` example used `amount_minor = 0` while `payment_orders` requires `amount_minor > 0`. | Added `trg_system_settings_validate_pricing` enforcing `amount_minor > 0` and `currency = 'INR'`; `create-payment-order` fails closed (`422/503`) if pricing is missing or invalid. |
| **SEC-02** | Refund Concurrency | `trg_refunds_validate_total` used a plain `SUM` without row locking, vulnerable to race conditions under simultaneous refund requests. | `trg_refunds_validate_total` now executes `SELECT ... FROM payment_transactions WHERE id = NEW.transaction_id FOR UPDATE` to serialize concurrent refunds on the same transaction. |
| **SEC-03** | Active Order Races | Multiple concurrent `create-payment-order` calls for the same match could create duplicate active Razorpay orders. | Added `idempotency_key text UNIQUE` and partial unique index `uq_payment_orders_active_match (match_id, purpose) WHERE status IN ('created', 'pending', 'authorized')`. |
| **SEC-04** | Webhook Atomicity | Webhook steps were described as sequential DB calls without atomic recovery for interrupted runs. | Consolidated capture + transaction + unlock + match transition into one transactional RPC `process_razorpay_capture_webhook(...)` locking both `payment_webhooks` and `payment_orders` `FOR UPDATE`. |
| **SEC-05** | RPC Privileges | `get_unlocked_parent_contact` lacked explicit `REVOKE ALL ... FROM PUBLIC` and `current_user_is_active()` check. | Added explicit `REVOKE ALL FROM PUBLIC`, `GRANT EXECUTE TO authenticated`, `current_user_is_active()`, and `SET search_path = public, auth`. |
| **SEC-06** | RLS Matrix Completeness | V1.2 RLS matrix omitted `GRANT`/`REVOKE` statements, function `EXECUTE` permissions, and several secondary tables. | V1.3 RLS matrix lists **all 27 `public` tables**, explicit `REVOKE/GRANT` rules, column-level triggers, and all `SECURITY DEFINER` function grants. |

---

## 2. Migration Dependency & Structural Review

- **Migration Order (`0001`–`0007`):** Verified zero forward FK references (`matches` in `0004` before `payment_orders` and `teacher_unlocks` in `0005`).
- **Composite FKs:** Verified `parent_addresses(id, parent_id)` -> `tuition_requirements(address_id, parent_id)` -> `matches(requirement_id, parent_id)` -> `teacher_unlocks(match_id, teacher_id)` and `payment_orders(id, user_id, purpose)` -> `teacher_unlocks(payment_order_id, teacher_id, purpose)`.
- **PostGIS:** All spatial types explicitly schema-qualified (`extensions.geography(Point, 4326)` and `extensions.ST_SetSRID` / `extensions.ST_MakePoint`) so `SET search_path = public` functions and generated columns resolve reliably.
- **Rollback Strategy:** Forward-only migrations in production; local rollback tested via `supabase db reset` and additive compensating migrations in staging/prod.
