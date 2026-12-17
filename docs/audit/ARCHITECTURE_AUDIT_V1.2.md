# Home Tutorly — Architecture Audit & Corrections (V1.2)

**Baseline:** V1.1 Architecture & Audit Documents (preserved as historical references).  
**Trigger:** Approval of free Parent/Teacher registration, Teacher-pays Contact Unlock model, Super Admin configurable pricing in INR paise, and Razorpay as the proposed payment gateway.

---

## 1. Key V1.2 Architectural Corrections

1. **Composite Foreign Keys for Ownership Integrity:**
   - `parent_addresses` exposes `UNIQUE (id, parent_id)`; `tuition_requirements` enforces `FK (address_id, parent_id)` so a Parent can never attach another Parent's address.
   - `tuition_requirements` exposes `UNIQUE (id, parent_id)`; `matches` enforces `FK (requirement_id, parent_id)` so `matches.parent_id` always equals the requirement owner.
   - `matches` exposes `UNIQUE (id, teacher_id)`; `teacher_unlocks` enforces `FK (match_id, teacher_id)` so only the matched Teacher can be recorded as the unlocking Teacher.
2. **Payment-to-Unlock Cryptographic & Relational Binding:**
   - `payment_orders` exposes `UNIQUE (id, user_id, purpose)` and includes `match_id` + `purpose`.
   - `teacher_unlocks` enforces `payment_order_id UNIQUE NOT NULL`, `purpose = 'contact_unlock'`, and composite `FK (payment_order_id, teacher_id, purpose) -> payment_orders(id, user_id, purpose)`.
   - `trg_teacher_unlocks_verify_captured` verifies `payment_orders.status = 'captured'` and `payment_orders.match_id = NEW.match_id` inside the database transaction.
3. **Refund Total Integrity:**
   - `trg_refunds_validate_total` (`BEFORE INSERT OR UPDATE` on `refunds`) enforces `SUM(requested + processing + succeeded refunds) <= captured transaction amount_minor`.
4. **Super Admin Configurable Pricing:**
   - Stored in `system_settings` (`key = 'contact_unlock_pricing'`), writable only by `super_admin`, read server-side by `create-payment-order`, and snapshotted into `payment_orders.amount_minor`.
5. **Security Verification Note:**
   - RLS policies and triggers are **not** marked verified until executable `supabase test db` / pgTAP tests are written and run in the migration phase.
