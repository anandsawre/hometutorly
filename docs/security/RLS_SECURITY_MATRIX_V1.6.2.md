# Home Tutorly — Authoritative RLS Security Matrix (V1.6.2)

> **Status:** V1.6.2 Final Pre-Migration Security Matrix — **0 Executed / 0 Passed** (pending `0001`–`0007` authoring and local runtime verification)  
> **Authoritative Scope:** **30 `public` tables** + `storage.objects` (4 private buckets) + **26 `SECURITY DEFINER` functions/triggers**  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.2.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.2.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.2.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.2.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.2.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.2.md)

---

## 1. Layered Security & Privilege Specification (4 Separate Layers)

### 1.1 Layer 1A — Schema Privileges & `ALTER DEFAULT PRIVILEGES` (`0002`)

```sql
-- Schema privileges on postgres-owned schema public
REVOKE ALL ON SCHEMA public FROM PUBLIC, anon;
REVOKE CREATE ON SCHEMA public FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA public TO authenticated, service_role;

-- Existing objects in public
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, anon;

GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;

-- Default privileges for CURRENT_USER (migration executor) and postgres role in public
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;
```

*(Specifying both `CURRENT_USER` default privileges and `FOR ROLE postgres` ensures future migrations remain fail-closed even if executed via `supabase_admin` vs `postgres`; resolves `DISC-03`.)*

### 1.2 Layer 1B — Supabase-Managed Schemas (`auth`, `storage`, `extensions`)

- Owned by `supabase_admin` / internal Supabase roles; migrations must **not** issue blind `REVOKE` statements against internal schema owners.
- Instead, migrations + `pgTAP` verify via `has_schema_privilege` (`01.27`, `N-06`) that `PUBLIC`, `anon`, and `authenticated` hold **no `CREATE`** privilege on `public`, `auth`, `storage`, or `extensions`.
- *Note:* Catalog checks verify privilege configuration; runtime security still requires full `supabase test db` execution.

---

## 2. Layer 2 — `SECURITY DEFINER` Functions & `EXECUTE` Grants (**26 Functions/Triggers**)

All 26 `SECURITY DEFINER` functions in `public` are owned by `postgres` (explicitly `ALTER FUNCTION ... OWNER TO postgres`), declare `SET search_path = ''`, schema-qualify all references (`public.*`, `auth.*`, `pg_catalog.*`, `extensions.*`), and revoke `EXECUTE` from `PUBLIC` and `anon`:

| # | Function | Owner | `search_path` | `EXECUTE` Granted To | Migration | Purpose |
|---|---|---|---|---|---|---|
| 1 | `public.current_user_is_active()` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | Checks `public.profiles.status = 'active'` for `auth.uid()`. |
| 2 | `public.has_role(public.app_role)` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | Checks active (`revoked_at IS NULL`) role in `public.user_roles`. |
| 3 | `public.is_admin()` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | `public.has_role('admin') OR public.has_role('super_admin')`. |
| 4 | `public.has_admin_permission(text)` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | `super_admin` or active `admin` with `permission_key` in `public.admin_permissions`. |
| 5 | `public.list_approved_teachers(...)` | `postgres` | `''` | `authenticated`, `service_role` | `0003` | PII-free discovery projection (`42501` if inactive/unauthenticated). |
| 6 | `public.transition_match_status(...)` | `postgres` | `''` | `authenticated`, `service_role` | `0004` | Controlled match transition RPC (fail-closed on `C-02` participant transitions). |
| 7 | `public.is_contact_unlocked(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | `0005` | Boolean predicate (`anon` throws `42501`; `authenticated` returns `true`/`false`). |
| 8 | `public.get_unlocked_parent_contact(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | `0005` | Returns parent contact + service address if unlocked & active (`42501` otherwise). |
| 9 | `public.is_conversation_participant(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | `0006` | Non-recursive lookup in `public.conversation_participants`. |
| 10 | `public.process_razorpay_capture_webhook(...)` | `postgres` | `''` | **`service_role` ONLY** | `0005` | Atomic webhook deduplication, payment identity verification, capture/late-capture handling, unlock, and match transition. |
| 11 | `public.handle_new_user()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0002` | Seeds `public.profiles` from `auth.users`; strips admin claims. |
| 12 | `public.trg_profiles_guard()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0002` | Blocks non-`users.manage` edits to `id`, `status`, `created_at`; checks `active_user_role`. |
| 13 | `public.trg_system_settings_validate_pricing()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0002` | Enforces `INR` and `amount_minor > 0` (`23514`). |
| 14 | `public.trg_teacher_profiles_guard()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0003` | Blocks non-`teachers.verify` edits to verification columns (`42501`). |
| 15 | `public.trg_matches_validate_transition()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0004` | Enforces terminal status lock (`23514`). |
| 16 | `public.trg_matches_log_status_history()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0004` | Appends `INSERT`/`UPDATE OF status` records to `public.match_status_history`. |
| 17 | `public.trg_match_status_history_immutable()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0004` | Blocks `UPDATE`/`DELETE` on `public.match_status_history` (`42501`). |
| 18 | `public.trg_matches_verify_unlock()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0005` | Requires existing `public.teacher_unlocks` row before `matches.status = 'contact_unlocked'` (`23514`; placed in `0005` to avoid forward ref). |
| 19 | `public.trg_teacher_unlocks_verify_captured()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0005` | Enforces captured `payment_orders` + matching `match_id` (`23514`). |
| 20 | `public.trg_teacher_unlocks_immutable()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0005` | Blocks `UPDATE`/`DELETE` on `public.teacher_unlocks` (`42501`). |
| 21 | `public.trg_refunds_validate_total()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0005` | Enforces `transaction_id` immutability, `FOR UPDATE` lock, `captured` tx, and cap excluding `OLD.id` (`23514`). |
| 22 | `public.trg_conversation_participants_guard()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0006` | Rejects edits to `conversation_id`, `user_id`, `joined_at` (`42501`). |
| 23 | `public.trg_notifications_guard()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0006` | Rejects edits to `id`, `user_id`, `type`, `title`, `body`, `data`, `created_at` (`42501`). |
| 24 | `public.trg_audit_sensitive_role_change()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0006` | Audits `user_roles` & `admin_permissions` changes into `public.admin_audit_logs`. |
| 25 | `public.trg_payment_late_capture_audit()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0006` | Audits `late_capture = true` transactions into `public.admin_audit_logs` (`0006` avoids forward ref from `0005`). |
| 26 | `public.trg_admin_audit_logs_immutable()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0006` | Blocks `UPDATE`/`DELETE` on `public.admin_audit_logs` even for `service_role` (`42501`). |

---

## 3. Layer 3 (Table/Column Grants) & Layer 4 (RLS Policies)

- Table grants, column grants (`conversation_participants.last_read_at`, `notifications.read_at`), and all 30-table RLS policies match [RLS_SECURITY_MATRIX_V1.6.1.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.1.md) §3 (`reviews` `INSERT` gated by verified match participant + `is_published DEFAULT false` pending `C-05`).

---

## 4. Storage Security & PG 17 `owner`/`owner_id` Compatibility (`0007`)

### 4.1 Bucket Configuration (`public = false` for all 4)
- `profile-avatars`: `public = false`, `2097152` (`2 MiB`), `{'image/jpeg', 'image/png', 'image/webp'}`
- `teacher-documents`: `public = false`, `5242880` (`5 MiB`), `{'application/pdf', 'image/jpeg', 'image/png'}`
- `qualification-certificates`: `public = false`, `5242880` (`5 MiB`), `{'application/pdf', 'image/jpeg', 'image/png'}`
- `support-attachments`: `public = false`, `5242880` (`5 MiB`), `{'image/jpeg', 'image/png', 'image/webp', 'application/pdf'}`

### 4.2 Resolving `storage.objects.owner` vs `owner_id` Uncertainty (Phase 2B)
Local [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml) enables `[storage]` (`enabled = true`, `file_size_limit = "10MiB"`), without exposing live `storage.objects` DDL offline. Therefore, **neither `owner` nor `owner_id` existence/nullability is assumed**. Before finalizing `0007` and `pgTAP` fixtures, run on local `supabase start`:

```sql
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'storage' AND table_name = 'objects'
  AND column_name IN ('owner', 'owner_id', 'path_tokens', 'name', 'bucket_id', 'metadata')
ORDER BY ordinal_position;

SELECT proname, pg_get_function_identity_arguments(oid)
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'storage' AND proname = 'foldername';
```

- **Policy Adaptation Rule:** Keep `storage.objects` RLS policies decoupled from `owner` / `owner_id` columns by enforcing `(storage.foldername(name))[1] = auth.uid()::text` (or `path_tokens[1] = auth.uid()::text` if `storage.foldername` is absent), preserving owner isolation and approved-document `UPDATE`/`DELETE` locks across all four buckets. Adapt `pgTAP` fixture `INSERT` columns (`owner` vs `owner_id` vs both) strictly to match the `information_schema.columns` output.
