# Home Tutorly — Phase 2B Pre-Deployment SQL Deep Review

> **Status:** Pre-Deployment Implementation Review & Defect-Fix Pass Complete — **Migrations NOT Applied to Cloud or Local DB**  
> **Target Development Project:** `https://dibsufmhzoodhzmrkixu.supabase.co` (`dibsufmhzoodhzmrkixu`, verified **PostgreSQL `17.12`**; currently unlinked)  
> **Reviewed Artifacts:** [0001_extensions_and_enums.sql](file:///f:/Home%20Tutorly/supabase/migrations/0001_extensions_and_enums.sql) – [0007_storage_buckets_and_policies.sql](file:///f:/Home%20Tutorly/supabase/migrations/0007_storage_buckets_and_policies.sql), all 4 `pgTAP` test suites (`01`–`04`, `136` authored assertions), [enable_pgtap.sql](file:///f:/Home%20Tutorly/supabase/dev/enable_pgtap.sql), [config.toml](file:///f:/Home%20Tutorly/supabase/config.toml), and frozen V1.6.3 specifications.  
> **Safety Confirmation:** `0` remote pushes (`supabase db push`), `0` database resets, `0` Edge Function deployments, `0` frozen `*V1.6.3*.md` modifications (`FROZEN_V163_TOUCHED: 0`), `0` credentials printed or changed.

---

## 1. Executive Verdict

- **Static / Pre-Deployment Verdict:** **5 confirmed SQL/security defects (`P2B-01` through `P2B-05`) were identified and fixed** in the local migration files (`0002`, `0003`, `0004`, `0006`, `0007`). Two of those (`P2B-01` and `P2B-02`) were **hard PostgreSQL 17.12 deployment blockers** verified directly against the live read-only `pg_catalog.pg_proc` catalog on `dibsufmhzoodhzmrkixu` prior to fixing.
- **Runtime Execution Status:** **NOT EXECUTED AT RUNTIME (`0 / 136` pgTAP assertions run).** Docker Desktop and Deno are absent in this workstation environment, and applying migrations to `dibsufmhzoodhzmrkixu` remains paused pending your explicit approval. Static inspection does **not** replace PostgreSQL execution + `pgTAP` runtime verification.
- **Recommendation:** Ready for **explicit approval** to deploy `0001`–`0007` to the isolated Development project (`dibsufmhzoodhzmrkixu`) and run live PostgreSQL / `pgTAP` runtime validation (using dev-only [enable_pgtap.sql](file:///f:/Home%20Tutorly/supabase/dev/enable_pgtap.sql)).

---

## 2. Confirmed Defects Found & Fixed (`P2B-01` – `P2B-05`)

| Issue ID | Severity | File & Exact Line(s) | Fixed? | Summary |
|---|---|---|---|---|
| `P2B-01` | **Critical (Blocker)** | [0002](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql#L210) (`L210`, `L244`), [0003](file:///f:/Home%20Tutorly/supabase/migrations/0003_parent_and_teacher_domains.sql#L129) (`L129`, `L179`), [0006](file:///f:/Home%20Tutorly/supabase/migrations/0006_communication_and_platform.sql#L129) (`L129`, `L165`) | **Yes** | Invalid `pg_catalog.coalesce(...)` qualification fails on PostgreSQL 17.12; replaced with `COALESCE(...)`. |
| `P2B-02` | **Critical (Blocker)** | [0007](file:///f:/Home%20Tutorly/supabase/migrations/0007_storage_buckets_and_policies.sql#L56) (`L56`, `L78`, `L99`, `L133`, `L169`, `L203`, `L238`, `L282`) | **Yes** | Invalid `pg_catalog.position('..' in name)` triggers `42601` syntax error; replaced with `pg_catalog.strpos(name, '..') = 0`. |
| `P2B-03` | **High (Security)** | [0006](file:///f:/Home%20Tutorly/supabase/migrations/0006_communication_and_platform.sql#L464-L471) (`L464–471`, edit at `L470`) | **Yes** | `reviews_insert_policy` lacked `AND is_published = false` in `WITH CHECK`, allowing client self-publishing bypass of `C-05`. |
| `P2B-04` | **Medium (Security)** | [0004](file:///f:/Home%20Tutorly/supabase/migrations/0004_requirements_and_matching.sql#L195-L227) (`L195–227`) | **Yes** | `transition_match_status()` locked `public.matches` (`FOR UPDATE`) before checking `matching.manage` / `service_role`, enabling existence probing & lock contention; reordered & hardened GUC check. |
| `P2B-05` | **Low (Correctness)** | [0007](file:///f:/Home%20Tutorly/supabase/migrations/0007_storage_buckets_and_policies.sql#L162-L165) (`L162–165`) | **Yes** | `qualification_certs_insert_policy` contained an unnecessary duplicate `NOT EXISTS (... teacher_documents ... 'approved')` clause on `INSERT`; removed duplicate check while keeping it on `UPDATE`/`DELETE`. |

### `P2B-01` — Invalid `pg_catalog.coalesce(...)` Schema Qualification (PostgreSQL 17.12 Blocker)
- **Severity:** Critical (Deployment / Runtime Blocker)
- **Exact File and Line:**
  - [0002_identity_and_roles.sql](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql#L210) (`L210` in `public.handle_new_user()`, `L244` in `public.trg_profiles_guard()`)
  - [0003_parent_and_teacher_domains.sql](file:///f:/Home%20Tutorly/supabase/migrations/0003_parent_and_teacher_domains.sql#L129) (`L129` in `uq_teacher_subject` expression index, `L179` in `public.trg_teacher_profiles_guard()`)
  - [0006_communication_and_platform.sql](file:///f:/Home%20Tutorly/supabase/migrations/0006_communication_and_platform.sql#L129) (`L129` in `public.trg_conversation_participants_guard()`, `L165` in `public.trg_notifications_guard()`)
- **Problem:** In PostgreSQL (`pg_catalog.pg_proc` inspected live on `dibsufmhzoodhzmrkixu`), `COALESCE` is a built-in SQL grammar expression (`CoalesceExpr`), not a callable function inside `pg_catalog`. Schema-qualifying it as `pg_catalog.coalesce(...)` causes `ERROR: function pg_catalog.coalesce(...) does not exist`.
- **Why it matters:** `0003` would fail immediately when creating `uq_teacher_subject`, and `0002` (`handle_new_user`, `trg_profiles_guard`), `0003` (`trg_teacher_profiles_guard`), and `0006` (`trg_conversation_participants_guard`, `trg_notifications_guard`) would fail whenever a user signs up or updates guarded tables — even though `SET search_path = ''` was intended for safety.
- **Required Correction:** Replace all `pg_catalog.coalesce(...)` occurrences with standard SQL keyword `COALESCE(...)` (`COALESCE` requires no `search_path` lookup).
- **Fixed?:** **Yes** — all 6 occurrences updated; static check confirms `BAD_COALESCE_HITS: 0`.
- **Test Coverage:** Static scan (`0` remaining matches). Runtime execution will be exercised by [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) (conversation/notification guards), [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) (`profiles` guard), and [04_v163_payments_rpcs_and_hardening.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/04_v163_payments_rpcs_and_hardening.test.sql) (`INT-08` `handle_new_user` trigger). Not yet executed at runtime.

### `P2B-02` — Invalid `pg_catalog.position('..' in name)` Syntax in Storage Policies (PG 17.12 Blocker)
- **Severity:** Critical (Deployment / Syntax Blocker)
- **Exact File and Line:**
  - [0007_storage_buckets_and_policies.sql](file:///f:/Home%20Tutorly/supabase/migrations/0007_storage_buckets_and_policies.sql#L56) at lines `L56` (`profile_avatars_insert_policy`), `L78` (`profile_avatars_update_policy`), `L99` (`teacher_documents_storage_insert_policy`), `L133` (`teacher_documents_storage_update_policy`), `L169` (`qualification_certs_insert_policy`), `L203` (`qualification_certs_update_policy`), `L238` (`support_attachments_insert_policy`), and `L282` (`support_attachments_update_policy`).
- **Problem:** Live `pg_proc` inspection on `dibsufmhzoodhzmrkixu` confirmed `pg_catalog.position(text, text)` only exists in two-argument functional form; PostgreSQL rejects schema-qualified keyword syntax `pg_catalog.position('..' in name)` with `ERROR: syntax error at or near "in" (SQLSTATE 42601)`.
- **Why it matters:** All 8 `INSERT`/`UPDATE` path-traversal policies in `0007` would fail to parse on deployment, blocking the entire Storage migration (`0007`).
- **Required Correction:** Replace all 8 occurrences with `pg_catalog.strpos(name, '..') = 0` (`pg_catalog.strpos(text, text)` verified present in `pg_catalog` on PG `17.12`).
- **Fixed?:** **Yes** — all 8 policies updated; static scan confirms `BAD_POSITION_HITS: 0`.
- **Test Coverage:** Static scan (`0` remaining matches). Runtime evaluation covered by Storage RLS tests in [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql#L230-L246) and [04_v163_payments_rpcs_and_hardening.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/04_v163_payments_rpcs_and_hardening.test.sql#L226-L248), plus `INT-09` Storage HTTP authorization tests. Not yet executed at runtime.

### `P2B-03` — Client `INSERT` on `public.reviews` Could Self-Set `is_published = true` (`C-05` Bypass)
- **Severity:** High (Authorization / Moderation Policy Bypass)
- **Exact File and Line:** [0006_communication_and_platform.sql](file:///f:/Home%20Tutorly/supabase/migrations/0006_communication_and_platform.sql#L464-L471) (`reviews_insert_policy`, fix added at `L470`).
- **Problem:** `reviews.is_published` defaults to `false` (`L77`), and `reviews_update_policy` (`L481`) correctly restricts `UPDATE` to `has_admin_permission('reviews.moderate')`. However, `reviews_insert_policy` checked `reviewer_id`, `current_user_is_active()`, `reviewer_id <> reviewee_id`, and match participation without enforcing `AND is_published = false` in `WITH CHECK`.
- **Why it matters:** Under pending decision `C-05` (fail-closed moderation), a matched parent or teacher inserting directly via PostgREST with `is_published: true` in the payload would bypass default `false` and expose unmoderated review text immediately to all `authenticated` users via `reviews_select_policy` (`L460`: `is_published = true`).
- **Required Correction:** Add `AND is_published = false` inside `reviews_insert_policy` `WITH CHECK`.
- **Fixed?:** **Yes** — added `AND is_published = false` at `0006:L470`.
- **Test Coverage:** Covered structurally in `0006` policy inspection. **Coverage gap noted:** None of the 136 frozen V1.6.3 assertions specifically tests `INSERT INTO public.reviews (..., is_published = true)` by a matched user; left at exact `136` frozen assertions so as not to diverge from frozen [DATABASE_SECURITY_TEST_PLAN_V1.6.3.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.3.md) (recommended post-freeze candidate assertion `N-33`).

### `P2B-04` — `transition_match_status()` Locked Rows Before Authorization & Lacked Normalized Role GUC Check
- **Severity:** Medium (Existence Oracle & Premature Row Locking)
- **Exact File and Line:** [0004_requirements_and_matching.sql](file:///f:/Home%20Tutorly/supabase/migrations/0004_requirements_and_matching.sql#L195-L227) (`transition_match_status()`).
- **Problem:**
  1. Previously, `SELECT * INTO v_match FROM public.matches WHERE id = p_match_id FOR UPDATE` executed *before* checking `v_is_service_or_matching_admin`. An unauthorized authenticated caller supplying guessed `p_match_id` values received SQLSTATE `'23514'` (`Match ... not found`) for invalid UUIDs vs `'42501'` for existing UUIDs, creating a match-ID existence oracle and taking `FOR UPDATE` row locks prior to denial.
  2. Role check used bare `pg_catalog.current_setting('role', true) = 'service_role'` without `COALESCE(..., 'none')` normalization or `auth.role() = 'service_role'`.
- **Why it matters:** Keeps `C-02` participant transitions cleanly fail-closed at the function entry boundary without leaking row existence or contending on row locks, and ensures consistent null-safe role-GUC evaluation across Edge Functions and pgTAP sessions.
- **Required Correction:** Evaluate `v_exec_role := COALESCE(NULLIF(pg_catalog.current_setting('role', true), ''), 'none')` and enforce `v_is_service_or_matching_admin` authorization *before* querying/locking `public.matches`.
- **Fixed?:** **Yes** — updated `0004:L188–228` (and reordered `p_to_status = 'contact_unlocked'` + `v_is_service_or_matching_admin` before `SELECT ... FOR UPDATE`).
- **Test Coverage:** Covered by `N-21a` (`contact_unlocked` denied with `42501`) and `N-21b` (`teacher_accepted` denied fail-closed with `42501`) in [04_v163_payments_rpcs_and_hardening.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/04_v163_payments_rpcs_and_hardening.test.sql#L452-L462). Not yet executed at runtime.

### `P2B-05` — Duplicate Approved-Document Subquery Inside `qualification_certs_insert_policy`
- **Severity:** Low (Policy Hygiene / Redundancy)
- **Exact File and Line:** [0007_storage_buckets_and_policies.sql](file:///f:/Home%20Tutorly/supabase/migrations/0007_storage_buckets_and_policies.sql#L162-L165) (`qualification_certs_insert_policy`).
- **Problem:** `qualification_certs_insert_policy` (`FOR INSERT`) included an extra `AND NOT EXISTS (SELECT 1 FROM public.teacher_documents td WHERE td.storage_bucket = storage.objects.bucket_id AND td.storage_path = storage.objects.name AND td.status = 'approved')` block copied from `UPDATE`/`DELETE` policies. On initial `INSERT`, unique object path creation is already enforced by `storage.objects` bucket/name constraints and folder ownership, and `qualification-certificates` is a distinct bucket from `teacher-documents`.
- **Why it matters:** Simplifies `INSERT` policy evaluation while keeping approved-document `UPDATE`/`DELETE` immutability strictly intact on both `teacher-documents` (`L120–127`, `L150–157`) and `qualification-certificates` (`L190–197`, `L220–227`).
- **Required Correction:** Remove the redundant `NOT EXISTS` subquery from `qualification_certs_insert_policy` (`FOR INSERT`), leaving all path-traversal (`pg_catalog.strpos(name, '..') = 0`), active-user, teacher-role, and folder-ownership checks intact.
- **Fixed?:** **Yes** — cleaned at `0007:L162–165`.
- **Test Coverage:** Covered structurally and via `N-08` / `N-09a` / `N-09b` / `N-10b` in [04_v163_payments_rpcs_and_hardening.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/04_v163_payments_rpcs_and_hardening.test.sql#L226-L265). Not yet executed at runtime.

---

## 3. Informational Observations (Preserved per V1.6.3 Spec)

1. **`INFO-01` (`profiles.email` & `profiles.phone` Self-Updates):** [0002_identity_and_roles.sql](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql#L226-L276) (`trg_profiles_guard`) locks `id`, `status`, and `created_at` for non-admin callers and restricts `active_user_role` to held `'parent'`/`'teacher'` roles, leaving `full_name`, `email`, and `phone` self-editable under `profiles_update_policy` per V1.6.3. Application services must still treat Supabase Auth (`auth.users`) as authoritative for login identity unless email/phone changes are routed through Supabase Auth verification flows.
2. **`INFO-02` (`supabase_admin` Default ACLs & Runtime Boundary):** Live inspection of `dibsufmhzoodhzmrkixu` previously noted permissive `pg_default_acl` entries under role `supabase_admin` in `public`. `0002` revokes default privileges for both `CURRENT_USER` (`postgres`) and `FOR ROLE postgres` (`L19–31`), which covers all migrations pushed via `supabase db push` / Management API (`current_user = postgres`). Any manual dashboard/superuser object created as `supabase_admin` in the future should still explicitly check table/function ACLs.
3. **`INFO-03` (`reviews` Pre-Moderation Test Assertion):** While `P2B-03` was fixed in `0006:L470`, the 4 existing `pgTAP` files were kept at exact `136` assertions to remain 100% synchronized with frozen [DATABASE_SECURITY_TEST_PLAN_V1.6.3.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.3.md). Adding `N-33` (confirming a matched user attempting `INSERT INTO public.reviews (..., is_published) VALUES (..., true)` fails with `42501`) is recommended alongside any future test-plan expansion.

---

## 4. Verification Matrix Across All 14 Required Phase 2B Checks

| # | Phase 2B Check | Static Verification Result | Key Evidence |
|---:|---|---|---|
| 1 | Referenced tables, columns, enums & functions exist before use | **Pass (Static)** | Strictly ordered DAG `0001 -> 0007`; `trg_matches_verify_unlock` in `0005`, `trg_audit_*` & `trg_payment_exception_audit` in `0006`; zero forward references. |
| 2 | Migration execution order & SQL syntax | **Pass After Fixes (`P2B-01`, `P2B-02`)** | `BAD_COALESCE_HITS: 0`, `BAD_POSITION_HITS: 0`, zero bare unqualified function calls across all 27 functions. |
| 3 | Every FK & composite FK | **Pass (Static)** | `parent_addresses(id, parent_id)` (`uq_parent_addresses_id_parent`), `tuition_requirements(id, parent_id)` (`uq_tuition_req_id_parent`), `matches(id, teacher_id)` (`uq_matches_id_teacher`), `payment_orders(id, user_id, purpose)` (`uq_payment_orders_id_user_purpose`), `payment_orders(id, user_id, match_id, purpose)` (`uq_payment_orders_id_user_match_purpose`) all match exact column order and unique constraints. |
| 4 | `SECURITY DEFINER` functions & ownership | **Pass (Static)** | `26 / 26` `SECURITY DEFINER` + `1 / 1` `SECURITY INVOKER` (`trg_touch_updated_at`) all have `OWNER TO postgres` and `SET search_path = ''`. |
| 5 | All grants & revokes | **Pass (Static)** | Schema/default ACLs locked in `0002`; all `17` trigger functions (`16` `SECURITY DEFINER` + `1` `SECURITY INVOKER`) revoke `EXECUTE` from `PUBLIC, anon, authenticated`; `process_razorpay_capture_webhook` granted strictly to `service_role`; column-level `UPDATE (last_read_at)` & `UPDATE (read_at)` in `0006`. |
| 6 | RLS policies against unauthorized reads & writes | **Pass After Fix (`P2B-03`, `P2B-04`)** | RLS enabled on `30 / 30` `public` tables; `83` `public` policies + `16` `storage.objects` policies = `99`; `payment_webhooks` default-deny + `REVOKE ALL` from clients; `reviews_insert_policy` enforces `is_published = false`; suspended users gated via `current_user_is_active()`. |
| 7 | Triggers: recursion, order & privilege bypass | **Pass (Static)** | `22` triggers (`17` functions). Zero self-updating trigger recursion (`BEFORE` row guards mutate `NEW.*`; `AFTER` audit/history triggers write only to append-only child/log tables). `matches` `BEFORE UPDATE OF status` triggers fire alphabetically: `trg_matches_validate_transition` -> `trg_matches_verify_unlock`. Zero `current_user` traps. |
| 8 | Payment capture, late capture, duplicate charge & refund integrity | **Pass (Static)** | Verified in `0005`: Branch `A1` checks `amount_minor` & `currency` on replay (`23514` if tampered); `A2` logs `second_charge_manual_review` (`reconciliation_flag = 'second_charge'`); `B1` locks match `FOR UPDATE`, fails duplicate active order & logs `duplicate_match_charge_manual_review`; `B2` logs `late_capture_manual_review`; cross-order `gateway_payment_id` reuse raises `23514`; `trg_refunds_validate_total` locks `payment_transactions` `FOR UPDATE`, enforces immutable `transaction_id`, excludes `OLD.id` on `UPDATE`. |
| 9 | Webhook failure persistence | **Verified Architecture Boundary** | Inside `0005`, duplicate/manual-review branches persist `payment_webhooks` + `payment_transactions` + `admin_audit_logs` cleanly in-transaction without `23505` abort rollback; fatal `RAISE EXCEPTION` validation errors (`23514`/`22023`) roll back DB writes as designed, meaning the future Edge Function (`razorpay-webhook`) must persist signature/RPC failure rows in an outer request-level write/log step (covered by `INT-04`/`INT-05`). |
| 10 | Storage policies & ownership | **Pass After Fixes (`P2B-02`, `P2B-05`)** | 4 private buckets (`public = false`); `16` separated `INSERT`/`SELECT`/`UPDATE`/`DELETE` policies on `storage.objects`; folder prefix `(storage.foldername(name))[1] = auth.uid()::text`, `pg_catalog.strpos(name, '..') = 0`, approved-document overwrite/delete locks intact. PG `17.12` `owner` (uuid) & `owner_id` (text) columns previously verified live on `dibsufmhzoodhzmrkixu`. HTTP signed-URL / upload path remains runtime-untested (`INT-09`). |
| 11 | All `136` `pgTAP` assertions vs SQL implementation | **Static Verified (`0` Runtime Run)** | Suites `01` (`29`), `02` (`25`), `03` (`23`), `04` (`59`) match `plan(N)` = `136` 1:1. SQLSTATEs (`23503`, `23505`, `23514`, `22023`, `42501`), `auth.users` fixture columns, `storage.objects` inserts, 30-table `N-27` array, and V1.6.3 webhook return statuses all match `0001`–`0007`. |
| 12 | PostgreSQL `17.12` compatibility | **Pass After Fixes (`P2B-01`, `P2B-02`)** | `pgtap` isolated in [enable_pgtap.sql](file:///f:/Home%20Tutorly/supabase/dev/enable_pgtap.sql); `pgcrypto` + `postgis` targeted in `extensions`; `pg_catalog.coalesce` and `pg_catalog.position(... in ...)` blockers removed. |
| 13 | Role GUC & JWT assumptions | **Pass After Fix (`P2B-04`)** | Every guard trigger (`0002`, `0003`, `0006`) and `transition_match_status` (`0004`) uses normalized session/PostgREST role GUC (`COALESCE(NULLIF(pg_catalog.current_setting('role', true), ''), 'none')`) alongside `auth.uid()` / `auth.role()`, avoiding `SECURITY DEFINER` `current_user = 'postgres'` bypass traps. No raw client JWT claims are trusted for role/admin privileges (`user_roles` & `admin_permissions` tables are authoritative). |
| 14 | 30 tables & 8 enums vs V1.6.3 | **Pass (Static)** | `8` enums (`0001`), `30` `public` tables (`0002`: 4, `0003`: 9, `0004`: 5, `0005`: 5, `0006`: 7), `0` unexpected tables/views, `27` functions (`26` `SECURITY DEFINER` + `1` `SECURITY INVOKER`), `22` triggers (`17` trigger functions), `83` `public` policies + `16` `storage.objects` policies. |

---

## 5. Exact Post-Fix Static Verification Counts

Verified after the final edit across `supabase/migrations/*.sql` and `supabase/tests/database/*.sql`:

- `BAD_COALESCE_HITS`: **`0`**
- `BAD_POSITION_HITS`: **`0`**
- `CREATE_PGTAP_HITS` inside `0001`–`0007`: **`0`**
- Bare unqualified SQL function calls inside `CREATE FUNCTION` bodies: **`0`**
- Executable `current_user` / `session_user` / `current_role` inside `SECURITY DEFINER` functions: **`0`** (2 comment-only mentions in `0002:L242`, `0003:L178`)
- SQL function overloads: **`0`** (`27` unique function names across `0002`–`0006`)
- `public` enums: **`8`**
- `public` tables / RLS-enabled tables: **`30` / `30`** (`MISSING_RLS_TABLES: 0`)
- Triggers (`CREATE TRIGGER`): **`22`** across **`17`** trigger functions (all `17` revoke `EXECUTE` from `PUBLIC, anon, authenticated`)
- `SECURITY DEFINER` functions: **`26`** (`26 / 26` `SET search_path = ''`, `OWNER TO postgres`) + **`1`** `SECURITY INVOKER` (`trg_touch_updated_at`)
- RLS policies: **`99`** (`83` `public` + `16` `storage.objects`)
- `pgTAP` assertion counts: `01` = **`29`**, `02` = **`25`**, `03` = **`23`**, `04` = **`59`** -> **`136` authored / static-verified, `0` executed at runtime**
- Modified files in working tree:
  - [0002_identity_and_roles.sql](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql)
  - [0003_parent_and_teacher_domains.sql](file:///f:/Home%20Tutorly/supabase/migrations/0003_parent_and_teacher_domains.sql)
  - [0004_requirements_and_matching.sql](file:///f:/Home%20Tutorly/supabase/migrations/0004_requirements_and_matching.sql)
  - [0006_communication_and_platform.sql](file:///f:/Home%20Tutorly/supabase/migrations/0006_communication_and_platform.sql)
  - [0007_storage_buckets_and_policies.sql](file:///f:/Home%20Tutorly/supabase/migrations/0007_storage_buckets_and_policies.sql)
  - [PHASE_2B_PRE_DEPLOYMENT_DEEP_REVIEW.md](file:///f:/Home%20Tutorly/docs/audit/PHASE_2B_PRE_DEPLOYMENT_DEEP_REVIEW.md) (this report)
- Frozen `*V1.6.3*.md` files touched: **`0`**

---

## 6. Next Step (Paused for Approval)

Phase 2B static deep review and defect corrections are complete. **No migrations have been applied** and **runtime `pgTAP` tests have not executed yet**.

**Awaiting your explicit approval to proceed with either:**
1. Applying `0001`–`0007` to the isolated Development project (`dibsufmhzoodhzmrkixu`) and running runtime verification (starting with dev-only `pgTAP` if approved), OR
2. Reviewing/committing the Phase 2B migration fixes before deployment.
