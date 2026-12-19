# Home Tutorly — Phase 2C Development Cloud Migration Deployment Report

> **Deployment Status:** **DEPLOYED TO ISOLATED DEVELOPMENT PROJECT ONLY (`dibsufmhzoodhzmrkixu`) & VERIFIED (`136 / 136` pgTAP Assertions Passed)**  
> **Target Project:** `https://dibsufmhzoodhzmrkixu.supabase.co` (`dibsufmhzoodhzmrkixu`, `eu-west-1`, **PostgreSQL `17.12`**)  
> **Other Projects:** `eqnktgxxkgdufklpgbth` (`hometutorly Storage`) **untouched / zero access**.  
> **Scope Boundaries Maintained:** Zero Edge Functions deployed (`0`), zero live Razorpay/SMS configuration, zero real user accounts created, zero automatic refunds enabled, `0` modifications to frozen `*V1.6.3*.md` specs, zero remote database resets (`supabase db reset` never run).

---

## 1. Pre-Deployment Safety Verification (`dibsufmhzoodhzmrkixu`)

Verified strictly prior to pushing migrations:

| Safety Check | Verified Result |
|---|---|
| Linked Project Reference (`supabase/.temp/project-ref`) | `dibsufmhzoodhzmrkixu` |
| Local `.env.development.json` | `APP_ENV = development`, `SUPABASE_URL = https://dibsufmhzoodhzmrkixu.supabase.co` (secrets not printed) |
| Remote PostgreSQL Version | `17.12` (`exec_user = postgres`) |
| Pre-Deploy Remote Application State | `public_tables = 0`, `public_views = 0`, `public_enums = 0`, `policy_count = 0`, `bucket_count = 0`, `auth_user_count = 0`, `has_migrations_table = false` |
| Pre-Deploy Migration History (`supabase migration list --linked`) | Empty remotely; `0001`–`0007` queued locally (`README.md` skipped) |
| Dry-Run Push (`supabase db push --linked --dry-run --yes`) | Passed; confirmed exact sequence `0001` -> `0007` |

### Local Migration Checksums (SHA-256)

| File | Pre-Deploy SHA-256 | Final SHA-256 (Post-Test-Fix) |
|---|---|---|
| [0001_extensions_and_enums.sql](file:///f:/Home%20Tutorly/supabase/migrations/0001_extensions_and_enums.sql) | `105c914f2f108011ab6034b2da1edd53c44c66a721760e4fe7df26aa5bb0ff17` | Identical |
| [0002_identity_and_roles.sql](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql) | `d4c79d25fb3d69005c889e955ca1cec38295b40a74577ea6a68ed844b605cf91` | `887fe80469603cc2de6bd8b241b707411ce4c7e4fbd12873fb1f3bbb47cbbe67` *(updated `trg_profiles_guard()` + synced live)* |
| [0003_parent_and_teacher_domains.sql](file:///f:/Home%20Tutorly/supabase/migrations/0003_parent_and_teacher_domains.sql) | `98641c4d0c6e7c2130ecfcd638d375b25dbc75daf3fc3aa07cf320c59a709136` | Identical |
| [0004_requirements_and_matching.sql](file:///f:/Home%20Tutorly/supabase/migrations/0004_requirements_and_matching.sql) | `2f13b42bc3e600783416b3c7e45e1874dc03edb76d99253dd6df5bf444102fc6` | Identical |
| [0005_payments_and_unlocks.sql](file:///f:/Home%20Tutorly/supabase/migrations/0005_payments_and_unlocks.sql) | `79846797ddc47e489b8b09522056e61777df71ef562a85b75171d794a195eba9` | Identical |
| [0006_communication_and_platform.sql](file:///f:/Home%20Tutorly/supabase/migrations/0006_communication_and_platform.sql) | `5f1746cdef90fedd731760e94e2ab235ee6e2db9059d6533185a780ab11acbf9` | Identical |
| [0007_storage_buckets_and_policies.sql](file:///f:/Home%20Tutorly/supabase/migrations/0007_storage_buckets_and_policies.sql) | `e1f7d01f7bb0bcca30a250e3f49ebb00955538731d0a06e1b5430f9467344a22` | Identical |

---

## 2. Migration & Dev Extension Execution Log

1. **Migration Push (`supabase db push --linked --yes` after asserting `project-ref == dibsufmhzoodhzmrkixu`):**
   - `0001_extensions_and_enums.sql` -> **Applied** (`pgcrypto` & `extensions` already present -> skipped safely, `postgis 3.3.7` + `8` enums installed)
   - `0002_identity_and_roles.sql` -> **Applied** (`0` errors; later synced `CREATE OR REPLACE FUNCTION public.trg_profiles_guard()` for `N-22b` fix without reset)
   - `0003_parent_and_teacher_domains.sql` -> **Applied**
   - `0004_requirements_and_matching.sql` -> **Applied**
   - `0005_payments_and_unlocks.sql` -> **Applied**
   - `0006_communication_and_platform.sql` -> **Applied**
   - `0007_storage_buckets_and_policies.sql` -> **Applied**
   - **Exit Code:** `0` (`Finished supabase db push.`; `supabase migration list --linked` confirms `0001`–`0007` local = remote).
2. **Dev-Only `pgTAP` Installation ([enable_pgtap.sql](file:///f:/Home%20Tutorly/supabase/dev/enable_pgtap.sql)):**
   - Executed via `supabase db query --linked -f supabase/dev/enable_pgtap.sql` (**Development DB only**; `pgtap` remains excluded from `0001`–`0007`).
   - Verified installed in `pg_extension`: `pgtap 1.3.3` (`extensions`), `postgis 3.3.7` (`extensions`), `pgcrypto 1.3` (`extensions`), `plpgsql 1.0` (`pg_catalog`).

---

## 3. Runtime `pgTAP` Test Execution, Failures & Fixes

### Execution Method Note
`supabase test db --linked` invokes a local Docker `pg_prove` image (`LegacyDockerRunError: failed to run docker` because Docker Desktop is not installed locally). Therefore, all 4 test files (`01`–`04`) were executed **directly inside live PostgreSQL `17.12` on `dibsufmhzoodhzmrkixu`** via `supabase db query --linked` in single-transaction `BEGIN; ... ROLLBACK;` runs, capturing both:
- `extensions._get('plan')`, `extensions._get('curr_test')`, `extensions.num_failed()`, and `extensions.finish(false)` diagnostics (`SUMMARY_EXIT: 0`), and
- Per-assertion TAP result logging (`_tap_log`: `ok_rows`, `not_ok_rows`, `diagnostics`) (`TAP_LOG_EXIT: 0`).

### Initial Execution Findings & Fixes Applied (No Tests Weakened or Deleted)

1. **`0002_identity_and_roles.sql` Bug Caught by `N-22b` (`04` Test #42 — Failed Initially with `42501`, Expected `23514`):**
   - **Root Cause:** PostgreSQL fires `BEFORE UPDATE` triggers before table `CHECK` constraints (`chk_profiles_active_user_role`). `trg_profiles_guard()` checked `public.has_role(NEW.active_user_role)` (`42501`) before checking `NEW.active_user_role IN ('parent', 'teacher')` (`23514`), so setting `active_user_role = 'admin'` raised `42501` instead of `23514`.
   - **Fix:** Added explicit domain validation at [0002_identity_and_roles.sql#L264-L268](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql#L264-L268) (`RAISE EXCEPTION ... USING ERRCODE = '23514'` for roles outside `('parent', 'teacher')`) ahead of the `has_role(...)` membership check (`42501`), and applied `CREATE OR REPLACE FUNCTION public.trg_profiles_guard()` directly onto `dibsufmhzoodhzmrkixu` (no remote reset).
2. **`01` Test #28 (`not ok 28`: `have: 26, want: 0`) — PostgreSQL 17 `pg_proc.proconfig` Quoting:**
   - **Root Cause:** Live PG `17.12` stores `SET search_path = ''` in `pg_proc.proconfig` as `ARRAY['search_path=""']` (double quotes), whereas [01_rls_coverage_and_ownership.test.sql#L361](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql#L361) only checked `'search_path=' = ANY(p.proconfig)`.
   - **Fix:** Updated line 361 to accept `'search_path=""' = ANY(p.proconfig) OR 'search_path=' = ANY(p.proconfig)` (still rejecting `NULL` or any non-empty `search_path` and still checking `proowner = 'postgres'`).
3. **`02` Tests #17 & #18 (`not ok 17: have 2 want 1`; `not ok 18: have 3 want 2`) — Bootstrap Audit Row Counting:**
   - **Root Cause:** Setup fixture insertion of `'super_admin'` (`8888...`) into `public.user_roles` (`L42`) legitimately fires `trg_audit_user_roles_change` (`actor_id = '8888...'`), adding 1 bootstrap audit record before Test #17 runs. Tests #17 & #18 filtered only by `actor_id = '8888...' AND target_table = 'user_roles'`.
   - **Fix:** Strengthened assertions #17 & #18 in [02_auth_rpc_and_admin_escalation.test.sql#L225-L250](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql#L225-L250) to assert exact `action` (`'grant_role'` / `'revoke_role'`), `metadata->>'user_id' = '44444444-4444-4444-4444-444444444444'`, and `metadata->>'role' = 'admin'`.
4. **`01` (#17–#18) & `04` (`N-09b`, `N-10c`) — Hosted Supabase `storage.protect_delete()` Trigger:**
   - **Root Cause:** Supabase Cloud (`storage` schema) attaches system statement trigger `protect_objects_delete` (`storage.protect_delete()` `BEFORE DELETE`) raising `42501: Direct deletion from storage tables is not allowed. Use the Storage API instead.` whenever `storage.allow_delete_query` is not `'true'`. This statement-level guard fired before `0007` row-level `DELETE` policies could execute.
   - **Fix:** Added `SET LOCAL storage.allow_delete_query = 'true';` inside the `BEGIN; ... ROLLBACK;` test transactions of [01_rls_coverage_and_ownership.test.sql#L6-L9](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql#L6-L9) and [04_v163_payments_rpcs_and_hardening.test.sql#L16-L19](file:///f:/Home%20Tutorly/supabase/tests/database/04_v163_payments_rpcs_and_hardening.test.sql#L16-L19) (emulating the Storage API GUC inside the rolled-back test transaction so `0007` RLS `DELETE` policies execute in full).

### Final Runtime `pgTAP` Test Results (`dibsufmhzoodhzmrkixu` — PG `17.12`)

| Suite | Planned | Executed | `ok` Passed | Failed | Diagnostics | Exit Code (`sum` / `tap`) |
|---|---:|---:|---:|---:|---|---|
| [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) | **29** | **29** | **29** | **0** | `null` | `0` / `0` |
| [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) | **25** | **25** | **25** | **0** | `null` | `0` / `0` |
| [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) | **23** | **23** | **23** | **0** | `null` | `0` / `0` |
| [04_v163_payments_rpcs_and_hardening.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/04_v163_payments_rpcs_and_hardening.test.sql) | **59** | **59** | **59** | **0** | `null` | `0` / `0` |
| **Total** | **136** | **136** | **136** | **0** | **All Clean** | **`0` Across All Runs** |

---

## 4. Post-Deployment Live Database Inventory & Security Checks (`dibsufmhzoodhzmrkixu`)

Queried directly on live `dibsufmhzoodhzmrkixu` after final test execution:

- **Application Tables (`public`):** **`30`** (excluding `spatial_ref_sys`; `N-27` exact 30-table name array verified)
- **RLS-Enabled Tables:** **`30 / 30`**
- **Enums (`public`):** **`8`**
- **Functions (`public`, non-extension):** **`27`** = **`26` `SECURITY DEFINER`** + **`1` `SECURITY INVOKER`** (`trg_touch_updated_at`); **`bad_fn_security_count = 0`** (all `27` owned by `postgres`; all `26` `SECURITY DEFINER` have `search_path=""`)
- **Custom Triggers (`public` + `auth.users.on_auth_user_created`):** **`22`**
- **RLS Policies:** **`99`** = **`83` `public`** + **`16` `storage.objects`**
- **Storage Buckets (`storage.buckets`):** **`4` private buckets** (`public = false`):
  - `profile-avatars`: `2097152` bytes (2 MiB), `['image/jpeg', 'image/png', 'image/webp']`
  - `teacher-documents`: `5242880` bytes (5 MiB), `['application/pdf', 'image/jpeg', 'image/png']`
  - `qualification-certificates`: `5242880` bytes (5 MiB), `['application/pdf', 'image/jpeg', 'image/png']`
  - `support-attachments`: `5242880` bytes (5 MiB), `['image/jpeg', 'image/png', 'image/webp', 'application/pdf']`
- **Privilege & Rollback Hygiene Verification:**
  - `anon` schema `CREATE` (`public` & `storage`): `false`; `authenticated` schema `CREATE` (`public` & `storage`): `false`
  - `anon` `public` table grants (`SELECT`/write): **`0`**; `anon` function `EXECUTE` grants: **`0`**
  - `payment_webhooks` client grants (`PUBLIC`, `anon`, `authenticated`): **`0`**
  - `authenticated` `EXECUTE` functions: **9 intentionally approved helpers/RPCs only** (`current_user_is_active`, `get_unlocked_parent_contact`, `has_admin_permission`, `has_role`, `is_admin`, `is_contact_unlocked`, `is_conversation_participant`, `list_approved_teachers`, `transition_match_status`) — zero triggers and zero `process_razorpay_capture_webhook`
  - Leftover test fixtures (`auth.users`, `payment_orders`, `admin_audit_logs`): **`0` / `0` / `0`**
- **Supabase Cloud Advisors (`supabase db advisors --linked --type all`):**
  - `ERROR`: **`0`**
  - `WARN` (`SECURITY`): `9` (`authenticated_security_definer_function_executable` — expected for the 9 approved client/RLS helper RPCs listed above)
  - `WARN` (`PERFORMANCE`): `64` (`auth_rls_initplan` — advisory suggestion to wrap `auth.uid()` in `(select auth.uid())` if optimizing query plans in a later tuning pass)
- **Edge Functions (`supabase functions list`):** **`0`** deployed (`[]`)

---

## 5. Remaining Blockers / Next Phase Items (Not Executed Here)

1. **Edge Functions Not Yet Authored / Deployed (`INT-01`–`INT-07`):** `create-payment-order`, `razorpay-webhook`, `verify-payment`, `process-refund`, webhook signature HMAC tests (`INT-04`), and concurrency tests (`INT-05`–`INT-07`) remain pending Edge Function development (Deno absent locally).
2. **Storage HTTP Signed-URL & Upload Tests (`INT-09`):** SQL-level RLS + trigger compatibility passed on `dibsufmhzoodhzmrkixu`; real HTTP `/storage/v1/object/*` signed-URL generation/expiry integration tests await Edge/client runtime testing.
3. **Pending Business Approvals (`C-01`–`C-08`):** Unchanged and fail-closed on `dibsufmhzoodhzmrkixu`.
4. **Files Modified/Created in Repo Working Tree:**
   - [0002_identity_and_roles.sql](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql)
   - [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql)
   - [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql)
   - [04_v163_payments_rpcs_and_hardening.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/04_v163_payments_rpcs_and_hardening.test.sql)
   - [PHASE_2C_DEVELOPMENT_DEPLOYMENT_REPORT.md](file:///f:/Home%20Tutorly/docs/audit/PHASE_2C_DEVELOPMENT_DEPLOYMENT_REPORT.md)

**Deployment & `pgTAP` database verification on `dibsufmhzoodhzmrkixu` complete. Stopped here as requested.**
