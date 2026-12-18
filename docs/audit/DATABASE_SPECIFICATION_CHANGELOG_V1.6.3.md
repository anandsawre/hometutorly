# Home Tutorly — V1.6.3 Specification Freeze Changelog

> **Scope:** Tracks all defects resolved between V1.6.2 and the **V1.6.3 Final One-Pass Specification Freeze**, preserving all prior V1.5.x–V1.6.2 baselines as historical documents.

---

## Defect-to-Resolution Changelog (`V1.6.2` -> `V1.6.3`)

1. **`A1` — Second Distinct `gateway_payment_id` Against Already-Captured Order:**
   - *V1.6.2 Gap:* `process_razorpay_capture_webhook` returned `'already_captured'` even when a brand-new `gateway_payment_id` (`v_tx_id IS NOT NULL`) landed on an already `'captured'`/`'refunded'`/`'partially_refunded'` order.
   - *V1.6.3 Fix:* Added `reconciliation_flag` (`'late_capture' | 'second_charge' | 'duplicate_match_charge'`) & `reconciliation_reason` to `public.payment_transactions`; distinguished same-ID replay (`'already_captured'`) from second-distinct-ID charge (`'second_charge_manual_review'`), preserving transaction evidence, logging `admin_audit_logs` via `0006.trg_payment_exception_audit`, creating `0` unlocks, and avoiding unapproved auto-refunds (`C-01`). Verified in `N-23`, `N-24a`–`N-24d`.
2. **`A2`/`A3` — Duplicate Match Capture Across Separate Orders & Replay Amount Tampering:**
   - *V1.6.2 Gap:* Second active/late order for a match already unlocked by another order would hit `23505` on `uq_payment_orders_captured_match` and roll back payment evidence.
   - *V1.6.3 Fix:* Branch `B1` explicitly checks whether another `'captured'` order or `teacher_unlocks` exists for `(match_id, purpose)`, transitions extra active order to `'failed'`, tags `payment_transactions.reconciliation_flag = 'duplicate_match_charge'`, logs audit alert, creates `0` unlocks, and returns `'duplicate_match_charge_manual_review'` (`N-25a/b/c`). Amount/currency validation runs before `'already_captured'` (`N-31`).
3. **`A4`/`A5` — Failure Rollback Logging & Duplicate Gateway Refund Idempotency:**
   - *V1.6.3 Fix:* Documented separate top-level Edge Function `payment_webhooks` failure write (`status = 'failed'`, `processed_at = NULL`, `attempts + 1`) after any RPC rollback; added `N-32` for `gateway_refund_id` uniqueness (`23505`).
4. **`C` — Broad `is_admin()` Read Exposure:**
   - *V1.6.2 Gap:* Table policies for `profiles`, `user_roles`, `parent_*`, `teacher_*`, `tuition_*`, `matches`, `conversations`, `messages`, `admin_audit_logs`, `system_settings` used bare `is_admin()`, allowing any limited admin (even with zero permissions) to read private addresses, chats, and security logs.
   - *V1.6.3 Fix:* Scoped `SELECT` policies to specific `has_admin_permission(...)` keys and restricted `admin_audit_logs` `SELECT` to `has_role('super_admin')` (`N-28`, `N-29a/b`, `N-30`).
5. **`E` — `get_unlocked_parent_contact` Verification & Privacy Minimization:**
   - *V1.6.2 Gap:* RPC did not check `teacher_profiles.verification_status = 'approved'` and exposed full `address_line_1`, `address_line_2`, `postal_code`, `parent_email`, and GPS `latitude`/`longitude` without an approved privacy policy.
   - *V1.6.3 Fix:* Added `has_role('teacher')` and `verification_status = 'approved'` (`N-26`, plus aligned `02.3`/`02.4` Teacher C `'approved'` fixture while preserving `02.9` `'pending'` self-escalation test); minimized RPC projection to `match_id`, `parent_id`, `parent_full_name`, `parent_phone`, `city`, `state` and flagged granular address/email/GPS exposure under `C-04` (`PENDING APPROVAL`).
6. **`pgTAP` Test Reconciliation (`02`, `03`, `04`):**
   - Permanently split `03.11` weak combined sum into `03.11a (N-01)` & `03.11b (N-02)` (`03` now `plan(23)`).
   - Fixed `02.3`–`02.4` to use approved Teacher C (`9999...`) so `02.9` keeps `'pending'` Teacher A (`3333...`).
   - Authored full executable SQL suite [04_v163_payments_rpcs_and_hardening.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/04_v163_payments_rpcs_and_hardening.test.sql) (`plan(59)`), including canonical 30-table array check (`N-27`, fixing wrong table names before freeze). Total SQL assertions authored = `136` (`0` executed locally).
7. **`PG17` Config & Stale Docs:**
   - Updated [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml) `major_version = 15` -> `major_version = 17`.
   - Updated [supabase/migrations/README.md](file:///f:/Home%20Tutorly/supabase/migrations/README.md) from stale `SUPABASE_SETUP.md` to V1.6.3 specs.
8. **Flutter Implementation (`G`):**
   - Implemented deterministic role models (`hometutorly_models`), OTP/profile/role-switch methods (`hometutorly_api`, `hometutorly_auth`), guarded `GoRouter` routing + Auth UI (`user_app`, `admin_app`), and executed Dart workspace formatting, static analysis, and unit/widget tests locally.
