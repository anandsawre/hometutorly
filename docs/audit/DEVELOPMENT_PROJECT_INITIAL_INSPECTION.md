# Home Tutorly — Supabase Development Project Initial Inspection

> **Inspection Mode:** Strictly **READ-ONLY** (Zero remote writes, zero migrations created/pushed, zero Edge Functions deployed, zero secrets printed, zero other projects accessed).  
> **Target Project:** `https://dibsufmhzoodhzmrkixu.supabase.co` (`dibsufmhzoodhzmrkixu`) — **DEVELOPMENT ONLY**.  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.3.md) | [RLS_SECURITY_MATRIX_V1.6.3.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.3.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.3.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.3.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.3.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.3.md) | [BUSINESS_DECISIONS_PENDING_V1.6.3.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.3.md) | [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml)

---

## 1. Project Reference Verification

| Check | Observed Value | Status |
|---|---|---|
| Target Project Ref | `dibsufmhzoodhzmrkixu` | Verified (`supabase projects list`) |
| Project Name & Region | `hometutorly@gmail.com's Project` / `eu-west-1` (`created_at: 2026-12-16T17:25:25.898767Z`) | Verified |
| Project Health | `ACTIVE_HEALTHY` | Verified |
| Database Host | `db.dibsufmhzoodhzmrkixu.supabase.co` | Verified |
| Local [.env.development.json](file:///f:/Home%20Tutorly/.env.development.json) Target Check | `APP_ENV=development`, `SUPABASE_URL` matches `https://dibsufmhzoodhzmrkixu.supabase.co`, `SUPABASE_ANON_KEY` present (`API_BASE_URL` blank; values not printed) | Verified |
| CLI Execution Role | `current_user = postgres`, `session_user = postgres` (`supabase db query --linked` via Management API) | Verified |
| Other Project Detected on Account | A separate unrelated project ref (`eqnktgxxkgdufklpgbth`, `hometutorly Storage`, `ap-south-1`, `PG 17.12.0.002`) appears in `supabase projects list`. **Strictly untouched / zero queries executed against it.** | Verified (Untouched) |
| Local Repo Link State Before/After | Pre-inspection unlinked (`supabase/.temp` absent); temporarily linked strictly to `dibsufmhzoodhzmrkixu` for Management API read-only inspection and unlinked cleanly afterward. | Verified |

---

## 2. PostgreSQL Version

| Target / Runtime Source | Version / Setting | Status |
|---|---|---|
| Remote Development Project Metadata (`supabase projects list`) | `postgres_engine: "17"`, `version: "17.12.0.009"`, `release_channel: "ga"` | Verified |
| Remote Development `SELECT version(), current_setting('server_version')` | `17.12` (`PostgreSQL 17.12 on x86_64-pc-linux-gnu, compiled by gcc (GCC) 15.2.0, 64-bit`) | Verified |
| Remote Custom PG Config (`supabase --experimental postgres-config get`) | Empty overrides (`{"message":""}` — Supabase default configuration active) | Verified |
| Local [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml) | `[db] major_version = 17` (`port = 54322`, `shadow_port = 54320`) | Verified Match |
| Local PG 17 Docker Runtime | **NOT VERIFIED** (`docker` and `deno` are not installed locally; `supabase start` cannot run) | `NOT VERIFIED` Locally |

---

## 3. Existing Database Objects (`dibsufmhzoodhzmrkixu`)

### 3.1 Schemas (`pg_namespace`)
- Present schemas: `auth`, `extensions`, `graphql`, `graphql_public`, `public`, `realtime`, `storage`, `vault`.
- Absent schemas: **`supabase_migrations` does not exist yet.**

### 3.2 Extensions (`pg_extension` & `pg_available_extensions`)
- **Installed Extensions (`5`):**
  - `pg_catalog.plpgsql` (`1.0`)
  - `extensions.pgcrypto` (`1.3`)
  - `extensions.uuid-ossp` (`1.1`)
  - `extensions.pg_stat_statements` (`1.11`)
  - `vault.supabase_vault` (`0.3.2`)
- **Required by V1.6.3 `0001` (Currently NOT Installed, Verified Available):**
  - **`postgis`**: `installed_version = null`, **`default_version = 3.3.7`** (available for installation in `extensions` via `0001`)
  - **`pgtap`**: `installed_version = null`, **`default_version = 1.3.3`** (available for dev testing in `0001`)

### 3.3 `public` Schema Objects & Security Advisors
- `public` tables / partitioned tables / views / materialized views: **`0`**
- `public` enums: **`0`** (only built-in enums in `auth`, `realtime`, `storage`)
- `public` functions / RPCs / triggers: **`0`** (only built-in `storage.*` system triggers exist; zero custom triggers on `auth.users` or `storage.objects`)
- `public` & `storage` RLS policies (`pg_policies`): **`0`**
- `supabase db advisors --linked --type all`: **`No issues found`** (`results: []`)

### 3.4 Schema Privileges & Default ACLs (`has_schema_privilege` & `pg_default_acl`)
- `anon` and `authenticated` currently hold `CREATE = false` and `USAGE = true` on `public`, `auth`, `storage`, and `extensions`.
- **`pg_default_acl` Finding:** In `public`, both `postgres` and `supabase_admin` currently carry Supabase's permissive defaults granting `arwdDxtm` on tables (`r`), `X` on functions (`f`), and `rwU` on sequences (`S`) to `anon` and `authenticated`:
  - `0002_identity_and_roles.sql` (`psql`/Management API runs as `postgres`) cleanly overrides `postgres` and `CURRENT_USER` default ACLs via `ALTER DEFAULT PRIVILEGES ... IN SCHEMA public REVOKE ALL ... FROM PUBLIC, anon, authenticated`.
  - Any object created explicitly as `postgres` obeys those hardened defaults automatically.

---

## 4. Existing Migration History

| Scope | Observed State | Details |
|---|---|---|
| Remote Development Project (`supabase migration list --linked`) | **Empty (`migrations: []`)** | Zero migrations applied; `supabase_migrations` schema not yet created. |
| Local Repository ([supabase/migrations/](file:///f:/Home%20Tutorly/supabase/migrations/)) | **Zero `.sql` migration files** | Contains only [README.md](file:///f:/Home%20Tutorly/supabase/migrations/README.md) (intentionally skipped by CLI). |

---

## 5. Storage, Auth, Edge Functions & Secrets Status

### 5.1 Storage (`dibsufmhzoodhzmrkixu`)
- **Existing Buckets & Policies:** `storage.buckets` = **`0` rows**, `storage.objects` = **`0` rows**, custom `storage.objects` RLS policies = **`0`**.
- **`storage.objects` & Helper Compatibility Verified Live on PG 17.12 (`V1.6.2` Uncertainty Resolved):**
  - `storage.objects.owner` (`uuid`, **`is_nullable = YES`**, default `null`) — **PRESENT**.
  - `storage.objects.owner_id` (`text`, **`is_nullable = YES`**, default `null`) — **PRESENT**.
  - `storage.objects.path_tokens` (`ARRAY`, nullable) & `user_metadata` (`jsonb`, nullable) — **PRESENT**.
  - `storage.foldername(name text)`, `storage.filename(name text)`, and `storage.extension(name text)` — **ALL PRESENT**.
- **Not Verified:** Supabase Dashboard project-level Storage global file-size upload ceiling / MIME plan cap (`config.toml` sets `10MiB` locally; hosted project ceiling is **`NOT VERIFIED`** via SQL/public API alone).

### 5.2 Authentication (`dibsufmhzoodhzmrkixu`)
- **Verified Live via `GET /auth/v1/settings`:**
  - `external.email = true`, `disable_signup = false`, `mailer_autoconfirm = false`
  - `external.phone = false`, `phone_autoconfirm = false`, `sms_provider = "twilio"` *(Phone OTP login is **disabled** on Dev project, aligning with pending `C-07`)*
  - All social/OAuth providers (`google`, `apple`, `github`, etc.), `anonymous_users`, `saml_enabled`, and `passkeys_enabled` = **`false`**.
- **Verified Live via `auth.users` Catalog:**
  - Only `id` (`uuid`) is `NOT NULL` without a default; `confirmed_at` is `GENERATED ALWAYS`; `is_sso_user` and `is_anonymous` are `NOT NULL DEFAULT false`.
  - All `auth.users` columns inserted by `01`–`04` `pgTAP` fixtures match live `auth.users` (`PG 17.12`) compatibility.
- **Data API `/rest/v1/` Key Behavior:** `GET /rest/v1/` with the configured `SUPABASE_ANON_KEY` returned `{"message":"Secret API key required"}` (indicating Supabase's modern publishable/secret key hardening on root OpenAPI introspection).
- **Dashboard-Only Auth Settings Marked `NOT VERIFIED`:** Exact JWT expiry duration, refresh-token reuse interval, custom SMTP settings, email templates, and redirect URL allowlist cannot be read from `/auth/v1/settings` and are **`NOT VERIFIED`**.

### 5.3 Edge Functions & Secrets (`dibsufmhzoodhzmrkixu`)
- **Remote Edge Functions (`supabase functions list --project-ref dibsufmhzoodhzmrkixu`):** **`0` deployed** (`functions: []`).
- **Local Edge Functions ([supabase/functions/](file:///f:/Home%20Tutorly/supabase/functions/)):** Only template [health-check/index.ts](file:///f:/Home%20Tutorly/supabase/functions/health-check/index.ts) exists.
- **Remote Edge Function Secrets (`supabase secrets list` names/count check):** **`0` secrets configured** (`SECRETS_COUNT: 0`) — confirms Razorpay keys (`RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET` under `C-08`) are not provisioned yet.

---

## 6. Existing Data & Potential Conflicts

| Table / Domain | Row Count | Conflict Assessment |
|---|---|---|
| `auth.users` | **`0`** | Clean slate; no orphaned user records or `profiles` trigger backfill required. |
| `storage.buckets` | **`0`** | Clean slate; no pre-existing bucket name/privacy/limit collisions with `0007`. |
| `storage.objects` | **`0`** | Clean slate; zero pre-existing files to migrate. |
| `public.*` tables | **`0` tables** | Completely clean `public` schema; zero conflicting tables, enums, functions, views, triggers, or RLS policies. |
| Remote Region Note | `eu-west-1` | Fine for Development (`dibsufmhzoodhzmrkixu`); note for Production launch planning only (India traffic may prefer `ap-south-1` when provisioning the separate clean Production project). |

---

## 7. V1.6.3 Compatibility Matrix

| V1.6.3 Specification Requirement | Development Project (`dibsufmhzoodhzmrkixu`) Compatibility | Finding / Action Needed in Migration Development |
|---|---|---|
| PostgreSQL 17 Engine & `supabase/config.toml` `major_version = 17` | **Compatible (Exact Match)** — remote runs `PG 17.12` | None (spec & config aligned). |
| `0001`: `postgis` (`extensions`), `pgcrypto` (`extensions`), `pgtap`, 8 enums | **Compatible** — `pgcrypto` already installed in `extensions`; `postgis` (`3.3.7`) & `pgtap` (`1.3.3`) are available (`installed_version = null`) | Use `CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA extensions;` and `pgtap` (dev only / or separate test step before production!). Note: ensure Production does **not** install `pgtap` unless desired or gate cleanly! |
| `0002`–`0006`: 30 `public` tables, 26 `SECURITY DEFINER` fns, `ALTER DEFAULT PRIVILEGES` | **Compatible** — zero conflicting objects; queries run as `postgres`; `anon`/`authenticated` `CREATE` is already `false` | `0002` must explicitly revoke `USAGE` from `PUBLIC`/`anon` on `public`, lock existing/default privileges (`CURRENT_USER` & `FOR ROLE postgres`), and explicitly `REVOKE ALL ON FUNCTION ... FROM PUBLIC, anon`. |
| `0007`: 4 private buckets & `storage.objects` RLS | **Compatible** — `storage.foldername(text)`, `owner` (`uuid`), and `owner_id` (`text`) all verified present (`owner` & `owner_id` nullable!) | Keep `0007` RLS anchored on `(storage.foldername(name))[1] = auth.uid()::text` as designed; `01` & `04` `pgTAP` fixture `INSERT INTO storage.objects` (`owner`) is schema-compatible (still recommended to pass/populate safely in tests). |
| `supabase/tests/database/01`–`04` (`136` SQL assertions) | **Structurally Compatible** — `auth.users` & `storage.objects` schemas match fixture columns cleanly; `pgtap 1.3.3` available | Requires `0001`–`0007` deployed to Dev (or local Docker) to execute `pgTAP` assertions (0 SQL assertions executed yet). |
| Auth Email+Password & Phone OTP (`C-07`) | **Partial** — Email auth enabled (`external.email = true`); Phone OTP disabled (`external.phone = false`) | Keep Phone OTP disabled in hosted Dev until `C-07` SMS provider is selected and credentials provisioned (or test Phone OTP locally / via Auth admin fixture). |
| Razorpay Edge Functions (`create-payment-order`, `razorpay-webhook`, `verify-payment`, `process-refund`) (`C-08`) | **Not Provisioned** — `0` deployed Edge Functions, `0` remote secrets | Write Deno Edge Functions from V1.6.3 freeze; deploy to Dev only with Razorpay **Test Mode** credentials (`C-08`) after migration deployment. |

---

## 8. Exact Next Implementation Steps (Strictly Ordered — Awaiting Approval)

1. **Author SQL Migrations `0001`–`0007`** in `supabase/migrations/` (using standard CLI timestamp prefixes matching V1.6.3 dependency order `0001_extensions_and_enums.sql` .. `0007_storage_buckets_and_policies.sql` — note whether `pgtap` should live in a dev-only seed/helper vs `0001` so future clean Production migrations do not enable `pgtap` unnecessarily!).
2. **Verify Migrations Locally or on Explicit Dev Approval:**
   - Recommended: install Docker Desktop + Deno locally to run `supabase start`, `supabase db reset`, `supabase test db` (`136` assertions across Suites `01`–`04`), and `INT-01`–`INT-09` locally first; **OR** upon explicit user approval, push `0001`–`0007` to the **Development project (`dibsufmhzoodhzmrkixu`)** only and run verification queries + pgTAP suites against Dev.
3. **Inspect/Verify `pg_catalog` Security Post-Migration:** Confirm exact 30 `public` tables, RLS enabled on all 30, `26` `SECURITY DEFINER` fns owned by `postgres` with `SET search_path = ''`, narrowed `has_admin_permission(...)` policies, and zero `anon`/`authenticated` `EXECUTE` leaks.
4. **Author & Test Edge Functions:** Implement `create-payment-order`, `razorpay-webhook` (raw-byte HMAC + separate failure logging), `verify-payment`, `process-refund` (`C-01` gated), and signed avatar URL helper (`INT-02`), running raw-byte HMAC & concurrency tests (`INT-03`–`INT-07`) with **Test Mode** credentials before deploying to Dev.
5. **Resolve Pending Business Approvals (`C-01`–`C-08`):** Capture owner sign-off on unlocked parent PII fields (`C-04`), participant match transitions (`C-02`), refund rules (`C-01`), SMS provider (`C-07`), and Razorpay test/live credentials (`C-08`).

---

## 9. Blockers & Unverified Items Summary

- **No Remote Blockers to `0001`–`0007` Development:** `dibsufmhzoodhzmrkixu` is healthy (`PG 17.12`), completely clean (`0` public tables, `0` buckets, `0` users, `0` migrations), and supports `postgis 3.3.7` and `pgtap 1.3.3`.
- **Local Tooling Blockers:** Docker Desktop and Deno are not installed on this Windows workstation, blocking offline local `supabase start` / `supabase test db` / Deno tests until installed.
- **`NOT VERIFIED` Items (Inaccessible Without Dashboard/Admin Auth Config Endpoint or Credentials):**
  - Exact Supabase Auth Dashboard settings: JWT expiry, refresh token reuse interval, SMTP configuration, email confirmation templates, and Auth redirect URL allowlist (`NOT VERIFIED`).
  - Hosting-plan Storage max upload limit on `dibsufmhzoodhzmrkixu` (`NOT VERIFIED`).
  - Database direct connection password (`SUPABASE_DB_URL` not stored locally; CLI Management API access succeeded via authenticated CLI token, while direct `psql` is absent).
  - Runtime execution of `01`–`04` (`136` `pgTAP` SQL assertions) and `INT-01`–`INT-09` (`0` executed locally or remotely; migrations `0001`–`0007` not yet created).
