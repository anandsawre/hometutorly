# Home Tutorly — Architecture Audit Report (V1.1)

**Audit Scope:** Cross-check of all 9 V1.0 architecture/database documents against the actual Home Tutorly monorepo (`apps/user_app`, `apps/admin_app`, `packages/*`, `supabase/config.toml`).  
**Outcome:** **11 concrete architectural, schema, and security issues** identified and resolved in V1.1 documentation. No migrations were applied.

---

## 1. Summary of Findings

| Area | V1.0 Status | V1.1 Resolution |
|---|---|---|
| **Phone OTP & Nullable Email** | `profiles.email` was `NOT NULL`, breaking Phone OTP signups. | `email` and `phone` both nullable `UNIQUE` with `CHECK (email IS NOT NULL OR phone IS NOT NULL)`. |
| **Dart Model Alignment** | `UserRole` lacked `super_admin`; `AppUser` had non-null `email` and single `role`. | Documented required `UserRole.superAdmin`, nullable `email`/`phone`, and multi-role `List<UserRole> roles`. |
| **Migration FK Ordering** | `teacher_unlocks` referenced `payment_orders` before `payment_orders` was created. | Reordered migrations so `payment_orders` is created before `matches`/`teacher_unlocks`. |
| **Spatial Indexing** | Mixed `ll_to_earth` and PostGIS references without extension setup. | Standardized on `postgis` (`geography(Point, 4326)` + GIST index). |
| **RLS Column-Level Escalation** | `profiles.status` and `teacher_profiles.verification_status` relied on prose instead of DB enforcement. | Added `BEFORE UPDATE` guard triggers preventing non-admins from mutating privileged columns. |
| **RLS Self-Recursion** | `conversation_participants` policy risked infinite recursion. | Added `SECURITY DEFINER` `is_conversation_participant(uuid)` helper. |
| **Self-Matching & Data Integrity** | Missing `CHECK` constraints (`parent_id <> teacher_id`, `amount_minor > 0`, `budget_max >= budget_min`). | Added explicit `CHECK` constraints across all domain tables. |
| **Postgres Version Drift** | `supabase/config.toml` set `major_version = 15`, remote runs `17.12.0.009`. | Documented aligning `major_version = 17`. |
| **Duplicate Setup Docs** | `docs/database/SUPABASE_SETUP.md` and `docs/development/SUPABASE_SETUP.md` overlapped. | Consolidated into `docs/development/SUPABASE_SETUP_V1.1.md`. |

---

## 2. Codebase Alignment Verified

- `apps/user_app` and `apps/admin_app` both consume `hometutorly_design_system`, `hometutorly_core`, `hometutorly_api`, `hometutorly_auth`, `hometutorly_models`, `hometutorly_routing`, and `hometutorly_utils`.
- Neither app contains hardcoded secrets or `service_role` keys.
- `SupabaseInitializer` uses `publishableKey` safely.
