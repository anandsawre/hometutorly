# Home Tutorly — Executable Database Security Test Plan & Traceability Matrix (V1.6.2)

> **Baseline & Tracking Summary:**  
> - **Historical `pgTAP` Baseline:** **76 assertions** (`01`: `29`, `02`: `25`, `03`: `22`) — `Authored = 76`, `Static-reviewed = 76`, `Executed = 0`, `Passed = 0`, `Failed = 0`, `Blocked = 76`. *(Note: `03.11` is flagged as weak combined sum and superseded by `N-01` + `N-02`).*  
> - **New V1.6.1 / V1.6.2 `pgTAP` Assertions (`N-01`–`N-22`):** **22 assertions** — `Authored (Spec Only) = 22`, `Static-reviewed = 22`, `Executed = 0`, `Passed = 0`, `Failed = 0`, `Blocked = 22`.  
> - **Integration & Concurrency Tests (`INT-01`–`INT-09`):** **9 specifications** — `Authored (Spec Only) = 9`, `Static-reviewed = 9`, `Executed = 0`, `Passed = 0`, `Failed = 0`, `Blocked = 9`.  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.2.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.2.md) | [RLS_SECURITY_MATRIX_V1.6.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.2.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.2.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.2.md)

---

## 1. Status Legend & Execution Accounting

| Category | Count | Authored | Static-Reviewed | Executed | Passed | Failed | Blocked | Blocker |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Suite 01 (`01.1`–`01.29`) | 29 | 29 (SQL) | 29 | **0** | **0** | 0 | 29 | Migrations `0001`–`0007` + PG 17 `supabase start` |
| Suite 02 (`02.1`–`02.25`) | 25 | 25 (SQL) | 25 | **0** | **0** | 0 | 25 | Migrations `0001`–`0006` + `supabase start` |
| Suite 03 (`03.1`–`03.22`) | 22 | 22 (SQL) | 22 | **0** | **0** | 0 | 22 | Migrations `0001`–`0005` + `supabase start` |
| V1.6.1/V1.6.2 `pgTAP` (`N-01`–`N-22`) | 22 | 22 (Spec) | 22 | **0** | **0** | 0 | 22 | Migrations `0001`–`0007` + SQL test authoring |
| Integration & Concurrency (`INT-01`–`INT-09`) | 9 | 9 (Spec) | 9 | **0** | **0** | 0 | 9 | Local Supabase stack + Edge Functions + `0001`–`0007` |
| **Grand Total** | **107** | **107** | **107** | **0** | **0** | **0** | **107** | **Zero runtime verification executed** |

---

## 2. Complete Traceability Matrix — Historical 76 `pgTAP` Baseline (`01`–`03`)

*(Note: All 76 assertions below are `Authored: Yes`, `Static-reviewed: Yes`, `Executed: 0`, `Passed: 0`, `Failed: 0`, `Blocked: Yes`.)*

| ID | Suite & Target | Requirement / Guard Verified | Expected Result / SQLSTATE | Static Review Note |
|---|---|---|---|---|
| `01.1` | `01` Catalog | Exactly 30 intended `public` tables (`r`/`p`, non-partition, non-ext) | `is(..., 30)` | Sound |
| `01.2` | `01` Catalog | Zero intended `public` tables with `relrowsecurity = false` | `is(..., 0)` | Sound |
| `01.3` | `01` `tuition_requirements` | Composite `FK (address_id, parent_id)` blocks cross-parent address | `throws_ok('23503')` | Sound |
| `01.4` | `01` `matches` | Composite `FK (requirement_id, parent_id)` matches requirement owner | `throws_ok('23503')` | Sound |
| `01.5` | `01` `matches` | `CHECK (parent_id <> teacher_id)` blocks self-match | `throws_ok('23514')` | Sound |
| `01.6` | `01` `system_settings` | `trg_system_settings_validate_pricing` blocks zero `amount_minor` | `throws_ok('23514')` | Sound |
| `01.7` | `01` `parent_addresses` | Parent B `SELECT` Parent A address denied (`USING`) | `is_empty` | Sound (row seeded) |
| `01.8` | `01` `tuition_requirements` | Parent B `UPDATE` Parent A requirement denied (`USING`) | `is_empty` | Sound (row seeded) |
| `01.9` | `01` `messages` | Non-participant Teacher B `SELECT` messages denied | `is_empty` | Sound (`is_conversation_participant`) |
| `01.10` | `01` `messages` | Non-participant Teacher B `INSERT` message denied | `throws_ok('42501')` | Sound |
| `01.11` | `01` `conversation_participants` | Participant Parent A updates `last_read_at` | `lives_ok` | Sound |
| `01.12` | `01` `conversation_participants` | Participant cannot update `user_id` (col grant + guard) | `throws_ok('42501')` | Sound |
| `01.13` | `01` `notifications` | Owner Parent A updates `read_at` | `lives_ok` | Sound |
| `01.14` | `01` `notifications` | Owner cannot update `title` (col grant + guard) | `throws_ok('42501')` | Sound |
| `01.15` | `01` `storage.objects` | Teacher A uploads into own `teacher-documents` folder | `lives_ok` | Requires PG17 `owner`/`owner_id` parity check |
| `01.16` | `01` `storage.objects` | Teacher B upload to Teacher A folder denied | `throws_ok('42501')` | Sound |
| `01.17` | `01` `storage.objects` | Teacher B `DELETE` Teacher A object denied | `is_empty` | Sound (object from `01.15`) |
| `01.18` | `01` `storage.objects` | Teacher A `DELETE` approved `teacher_documents` object denied | `is_empty` | Sound |
| `01.19` | `01` `storage.objects` | Teacher A `UPDATE` metadata on approved object denied | `is_empty` | Sound |
| `01.20` | `01` `storage.objects` | Teacher A `UPDATE` `name` (path) on approved object denied | `is_empty` | Sound |
| `01.21` | `01` `teacher_documents` | Teacher A `UPDATE storage_path` denied | `is_empty` | Sound |
| `01.22` | `01` `storage.objects` | Teacher B `SELECT` Teacher A private document denied | `is_empty` | Sound |
| `01.23` | `01` `teacher_documents` | Teacher B `SELECT` Teacher A document metadata denied | `is_empty` | Sound |
| `01.24` | `01` `storage.objects` | Limited admin without `teachers.verify` `SELECT` denied | `is_empty` | Sound |
| `01.25` | `01` `storage.objects` | Verification admin with `teachers.verify` `SELECT` allowed | `is(..., 1)` | Sound |
| `01.26` | `01` `teacher_documents` | Verification admin with `teachers.verify` `SELECT` allowed | `is(..., 1)` | Sound |
| `01.27` | `01` Schema | `anon`/`authenticated` lack `CREATE` on `public` | `is(..., true)` | Expand to `auth`/`storage`/`extensions` in `N-06` |
| `01.28` | `01` Catalog | `public` `SECURITY DEFINER` fns owned by `postgres` & `search_path=''` | `is(..., 0)` | Sound |
| `01.29` | `01` Catalog | `anon` denied `EXECUTE` on `SECURITY DEFINER`; `authenticated` denied webhook RPC | `is(..., 0)` | Expand to trigger `EXECUTE` check in `N-07` |
| `02.1` | `02` RPC | `anon` denied `get_unlocked_parent_contact` | `throws_ok('42501')` | Sound |
| `02.2` | `02` RPC | Teacher A denied locked `get_unlocked_parent_contact` | `throws_ok('42501')` | Sound |
| `02.3` | `02` RPC | Teacher A allowed `get_unlocked_parent_contact` after unlock | `is(..., 1)` | Sound |
| `02.4` | `02` RPC | Non-matching Teacher B denied `get_unlocked_parent_contact` | `throws_ok('42501')` | Sound |
| `02.5` | `02` RPC | Suspended user denied even own unlocked match | `throws_ok('42501')` | Sound (`ON CONFLICT DO UPDATE` fixture) |
| `02.6` | `02` `profiles` | Non-admin cannot self-activate `profiles.status` | `throws_ok('42501')` | Sound (`trg_profiles_guard`) |
| `02.7` | `02` `user_roles` | Normal user cannot `INSERT` `'admin'` role | `throws_ok('42501')` | Sound |
| `02.8` | `02` `user_roles` | Normal user cannot `UPDATE` own role to `'super_admin'` | `is_empty` | Sound |
| `02.9` | `02` `teacher_profiles` | Teacher cannot self-approve `verification_status` | `throws_ok('42501')` | Sound (`trg_teacher_profiles_guard`) |
| `02.10` | `02` `user_roles` | Limited admin cannot `INSERT` `'super_admin'` role | `throws_ok('42501')` | Sound |
| `02.11` | `02` `user_roles` | Limited admin cannot `UPDATE` own role to `'super_admin'` | `is_empty` | Sound |
| `02.12` | `02` `admin_permissions` | Limited admin cannot self-grant `'teachers.verify'` | `throws_ok('42501')` | Sound |
| `02.13` | `02` `teacher_documents` | Limited admin without `teachers.verify` cannot approve doc | `is_empty` | Sound |
| `02.14` | `02` `teacher_documents` | Denied `teacher_documents.status` remains `'pending'` | `is(..., 'pending')` | Sound |
| `02.15` | `02` `admin_audit_logs` | Super admin permission grant logged | `is(..., 1)` | Strengthen with `N-05` |
| `02.16` | `02` `admin_audit_logs` | Super admin permission revocation logged | `is(..., 2)` | Strengthen with `N-05` |
| `02.17` | `02` `admin_audit_logs` | Super admin role assignment logged | `is(..., 1)` | Strengthen with `N-05` |
| `02.18` | `02` `admin_audit_logs` | Super admin role revocation (`revoked_at`) logged | `is(..., 2)` | Strengthen with `N-05` |
| `02.19` | `02` `admin_audit_logs` | Limited admin `INSERT` denied | `throws_ok('42501')` | Sound |
| `02.20` | `02` `admin_audit_logs` | Limited admin `UPDATE` denied | `throws_ok('42501')` | Sound |
| `02.21` | `02` `admin_audit_logs` | Limited admin `DELETE` denied | `throws_ok('42501')` | Sound |
| `02.22` | `02` `admin_audit_logs` | Super admin `UPDATE` denied | `throws_ok('42501')` | Sound |
| `02.23` | `02` `admin_audit_logs` | Super admin `DELETE` denied | `throws_ok('42501')` | Sound |
| `02.24` | `02` `admin_audit_logs` | `service_role` `UPDATE` denied (`trg_admin_audit_logs_immutable`) | `throws_ok('42501')` | Sound |
| `02.25` | `02` `admin_audit_logs` | `service_role` `DELETE` denied (`trg_admin_audit_logs_immutable`) | `throws_ok('42501')` | Sound |
| `03.1` | `03` `payment_orders` | `uq_payment_orders_idempotency` blocks duplicate key | `throws_ok('23505')` | Sound |
| `03.2` | `03` `payment_orders` | `uq_payment_orders_active_match` blocks second active order | `throws_ok('23505')` | Sound |
| `03.3` | `03` `teacher_unlocks` | Unpaid order cannot create `teacher_unlocks` | `throws_ok('23514')` | Sound |
| `03.4` | `03` Webhook RPC | `anon` denied `process_razorpay_capture_webhook` | `throws_ok('42501')` | Sound |
| `03.5` | `03` Webhook RPC | `authenticated` denied `process_razorpay_capture_webhook` | `throws_ok('42501')` | Sound |
| `03.6` | `03` Webhook RPC | Mismatched `amount_minor` rejected | `throws_ok('23514')` | Sound |
| `03.7` | `03` Webhook RPC | Non-INR `currency` rejected | `throws_ok('23514')` | Sound |
| `03.8` | `03` Webhook RPC | Valid `payment.captured` returns `'processed'` | `is(..., 'processed')` | Expand post-state check in `N-03` |
| `03.9` | `03` Webhook RPC | Duplicate `event_id` returns `'duplicate_ignored'` | `is(..., 'duplicate_ignored')` | Sound |
| `03.10` | `03` Webhook RPC | Out-of-order `order.paid` returns `'already_captured'` | `is(..., 'already_captured')` | Sound |
| **`03.11`** | `03` Counts *(Weak)* | `count(tx) + count(unlocks) = 2` | `is(..., 2)` | **WEAK COMBINED SUM — Split into `N-01` + `N-02`** |
| `03.12` | `03` Webhook Recovery | Replay failed webhook (`processed_at IS NULL`) -> `'processed'` | `is(..., 'processed')` | Expand post-state check in `N-04` |
| `03.13` | `03` `teacher_unlocks` | `DELETE` rejected (`trg_teacher_unlocks_immutable`) | `throws_ok('42501')` | Add `UPDATE` test in `N-15` |
| `03.14` | `03` `refunds` | Non-captured transaction refund rejected | `throws_ok('23514')` | Sound |
| `03.15` | `03` `refunds` | Over-capture refund `INSERT` rejected | `throws_ok('23514')` | Sound |
| `03.16` | `03` `refunds` | `UPDATE` excludes `OLD.id` at exact cap (`14900`) | `lives_ok` | Sound |
| `03.17` | `03` `refunds` | `UPDATE` exceeding cap (`14901`) rejected | `throws_ok('23514')` | Sound |
| `03.18` | `03` `refunds` | `transaction_id` immutable on `UPDATE` | `throws_ok('23514')` | Sound (target row exists) |
| `03.19` | `03` `payment_orders` | Reuse old key after `'failed'` order rejected | `throws_ok('23505')` | Sound |
| `03.20` | `03` `payment_orders` | Fresh key retry succeeds after `'failed'` order | `lives_ok` | Sound |
| `03.21` | `03` `payment_orders` | Expired `'created'` order blocks second active order | `throws_ok('23505')` | Sound |
| `03.22` | `03` `payment_orders` | Marking expired order `'failed'` allows new checkout intent | `lives_ok` | Sound |

---

## 3. Newly Required V1.6.1 / V1.6.2 `pgTAP` Assertions (`N-01`–`N-22`)

*(Status: `Authored (Spec Only) = 22`, `Static-reviewed = 22`, `Executed = 0`, `Passed = 0`, `Failed = 0`, `Blocked = 22`.)*

- **`N-01` & `N-02` *(Replaces combined `03.11`)*:** Separate `is((SELECT count(*)::int FROM public.payment_transactions WHERE order_id = 'dddd1111...'), 1)` and `is((SELECT count(*)::int FROM public.teacher_unlocks WHERE match_id = 'bbbb1111...'), 1)`.
- **`N-03`:** After `03.8`, verify `payment_orders.status = 'captured'`, `matches.status = 'contact_unlocked'`, and `match_status_history` row inserted.
- **`N-04`:** After `03.12`, verify `payment_webhooks.status = 'processed'` and `processed_at IS NOT NULL`.
- **`N-05`:** After `02.15`–`02.18`, verify `admin_audit_logs.action` and `metadata` fields.
- **`N-06`:** Verify `anon` & `authenticated` lack `CREATE` on `public`, `auth`, `storage`, and `extensions` (`has_schema_privilege`).
- **`N-07`:** Verify `authenticated` holds zero `EXECUTE` grants on trigger functions (`trg_*`, `handle_new_user`) in `public`.
- **`N-08`:** `parent`-only user denied `INSERT` into `teacher-documents` (`42501`).
- **`N-09`:** `Teacher A` CAN `UPDATE`/`DELETE` own `'pending'` document object in `storage.objects` (`lives_ok`).
- **`N-10`:** Cross-user isolation on `profile-avatars`, `qualification-certificates`, and `support-attachments` (`resolved` ticket lock).
- **`N-11` & `N-12`:** Limited admin denied `DELETE` on `user_roles` (`is_empty`) and `UPDATE`/`DELETE` on `admin_permissions` (`is_empty`).
- **`N-13`:** Cross-order `gateway_payment_id` reuse in `process_razorpay_capture_webhook` throws `23514`, leaving second order uncaptured and `0` unlocks created.
- **`N-14`:** Late `payment.captured` on `'failed'` order returns `'late_capture_manual_review'`, leaves `payment_orders.status = 'failed'`, creates `0` `teacher_unlocks`, records `payment_transactions` (`late_capture = true`), and writes `admin_audit_logs` via `trg_payment_late_capture_audit`.
- **`N-15`:** `UPDATE` on `teacher_unlocks` throws `42501` (`trg_teacher_unlocks_immutable`).
- **`N-16`:** Second active `'requested'` refund on same transaction throws `23505` (`uq_refunds_active_tx`).
- **`N-17`:** Unknown `gateway_order_id` or unsupported `event_type` throws `23514`.
- **`N-18`:** `authenticated` denied `UPDATE`/`DELETE` on `payment_orders`, `payment_transactions`, `refunds`, `payment_webhooks` (`42501`).
- **`N-19`:** `is_contact_unlocked(p_match_id)`: `anon` throws `42501`; suspended/non-participant/locked `authenticated` returns `false`; unlocked participant returns `true`.
- **`N-20`:** `list_approved_teachers(...)`: `anon`/suspended throws `42501`; `p_limit = 51` throws `22023`; returns approved active teachers with zero PII columns.
- **`N-21`:** `transition_match_status(...)` & `trg_matches_verify_unlock`: rejects client `'contact_unlocked'` (`42501`), rejects direct `'contact_unlocked'` without `teacher_unlocks` (`23514`), fails closed on unapproved `C-02` participant transitions (`42501`), rejects terminal exits (`23514`).
- **`N-22`:** `trg_matches_log_status_history` appends history on `INSERT`/`UPDATE OF status`; `trg_match_status_history_immutable` rejects `UPDATE`/`DELETE` (`42501`); `profiles.active_user_role` rejects `'admin'` (`23514`) and unheld roles (`42501`).

---

## 4. Additional Integration & Concurrency Test Specifications (`INT-01`–`INT-09`)

*(Status: `Authored (Spec Only) = 9`, `Static-reviewed = 9`, `Executed = 0`, `Passed = 0`, `Failed = 0`, `Blocked = 9`.)*

| ID | Integration Area | Test Scenario & Expected Assertion | Blocker |
|---|---|---|---|
| `INT-01` | Storage Upload/Download Auth | Real HTTP upload/download via Storage API: owner succeeds (`200`), non-owner fails (`403`), oversized (`>2MiB`/`>5MiB`) returns `413`, bad MIME returns `415`. | `supabase start` + `0007` |
| `INT-02` | Signed URL Access & Expiry | `createSignedUrl` via `authenticated` obeys `SELECT` RLS; expired token returns `400`/`403`; cross-user `profile-avatars` signed URL minted only via `service_role` Edge Function. | `supabase start` + `0007` + Edge Function |
| `INT-03` | Razorpay HMAC Signature | `POST /razorpay-webhook`: valid raw-byte HMAC returns `200`; tampered body / altered whitespace / bad hex returns `401` with `0` DB writes. | `razorpay-webhook` Edge Function |
| `INT-04` | Duplicate Webhook Concurrency | Two parallel `POST /razorpay-webhook` calls with identical `(gateway, event_id)` -> `1` returns `'processed'`, `1` returns `'duplicate_ignored'`; `1` tx + `1` unlock. | `supabase start` + `0005` + Edge Function |
| `INT-05` | Multi-Session Payment-Order Race | Two parallel `POST /create-payment-order` calls for same `(match_id, purpose)` with different `client_idempotency_key`s -> `1` inserts, `1` catches `23505`, both return same order ID. | `supabase start` + `0005` + `create-payment-order` |
| `INT-06` | Concurrent Refunds (`FOR UPDATE`) | Two parallel `psql` sessions `INSERT` `12000` + `12000` on `19900` captured tx -> `1` commits, `1` fails `23514`. | `supabase start` + `0005` |
| `INT-07` | Concurrent Capture Events | Parallel `payment.captured` + `order.paid` with distinct `event_id`s for same `order_rzp_1` -> `1` returns `'processed'`, `1` returns `'already_captured'`; `1` tx + `1` unlock. | `supabase start` + `0005` |
| `INT-08` | Supabase Auth Profile Trigger | Real GoTrue Email+Password and Phone OTP (nullable email) signups trigger `handle_new_user()` creating `profiles` with `status='active'`, stripping `admin`/`super_admin` metadata. | `supabase start` + `0002` + GoTrue |
| `INT-09` | PG 17 Catalog Compatibility | Inspect `storage.objects` columns (`owner` vs `owner_id`), `storage.foldername(text)`, `postgis` in `extensions`, and `major_version = 17` after `supabase db reset`. | `config.toml` `17` + `supabase start` |
