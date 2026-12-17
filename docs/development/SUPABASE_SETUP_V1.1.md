# Supabase CLI & Local Development Setup (V1.1)

> **Status:** Corrected Setup Specification — **Do not apply migrations or push to production without approval.**

---

## 1. Environment & Version Alignment

- **Remote Dev Project:** `dibsufmhzoodhzmrkixu` (`eu-west-1`, Postgres `17.12.0.009`)
- **Local `supabase/config.toml`:** Update `major_version = 17` (currently `15`) before running `supabase start` so local Postgres matches remote Postgres 17.
- **Flutter Clients:** Both `apps/user_app` and `apps/admin_app` use `--dart-define-from-file=../../.env.development.json` with `SUPABASE_URL` and `SUPABASE_ANON_KEY` (publishable key only; never `service_role`).

---

## 2. Corrected Migration Plan (7 Staged Files)

1. `0001_extensions_and_enums.sql` (`pgcrypto`, `postgis`, all 8 enums)
2. `0002_identity_and_roles.sql` (`profiles`, `user_roles`, `admin_permissions`, `SECURITY DEFINER` RLS helpers, `trg_profiles_guard`)
3. `0003_parent_and_teacher_domains.sql` (`parent_profiles`, `parent_addresses`, `parent_preferences`, `teacher_profiles`, `teacher_qualifications`, `teacher_experience`, `teacher_subjects`, `teacher_availability`, `teacher_documents`, `trg_teacher_profiles_guard`)
4. `0004_requirements_and_payments.sql` (`tuition_requirements`, `tuition_subjects`, `tuition_preferences`, `payment_orders`, `payment_transactions`, `refunds`, `payment_webhooks`)
5. `0005_matching_and_unlocks.sql` (`matches`, `match_status_history`, `teacher_unlocks`)
6. `0006_communication_and_platform.sql` (`conversations`, `conversation_participants`, `messages`, `notifications`, `support_tickets`, `reviews`, `admin_audit_logs`, `system_settings`)
7. `0007_storage_buckets_and_policies.sql` (4 private buckets + `storage.objects` RLS policies)

---

## 3. Local Verification Workflow (Post-Approval)

```powershell
# Start local Supabase stack (requires Docker)
supabase start

# Reset and apply all migrations + local seed fixtures
supabase db reset

# Verify RLS and constraints
supabase test db
```
