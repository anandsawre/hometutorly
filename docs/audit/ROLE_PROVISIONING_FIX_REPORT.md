# Home Tutorly — Role Provisioning Root Cause & Fix Report

> **Target Environment:** Development Only (`dibsufmhzoodhzmrkixu` — `https://dibsufmhzoodhzmrkixu.supabase.co`)  
> **Production Status:** **UNTOUCHED / NOT DEPLOYED** (`eqnktgxxkgdufklpgbth` had zero access)  
> **Spec & Migration Preservation:** Zero modifications to frozen `*V1.6.3*.md` specifications or applied SQL migrations `0001`–`0007`; zero synthetic users or roles seeded in Development (`auth_users_count = 2`, `user_roles_count = 0`).

---

## 1. Executive Summary

Newly registered Teachers (and Parents) encountered **`"No Parent or Teacher Role Assigned — Role Setup Required"`** (`OnboardingRequiredScreen`) immediately after registering, confirming email, and logging in because:

1. `public.handle_new_user()` in [0002_identity_and_roles.sql](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql#L197-L224) intentionally seeds only `public.profiles` (`status = 'active'`, `active_user_role = NULL`) and ignores all role claims during `auth.users` insertion.
2. `public.user_roles` enforces strict RLS (`user_roles_insert_policy`: `has_role('super_admin')`), intentionally blocking client-side role self-insertion (`42501`).
3. The server-side **`enable-user-role`** Edge Function documented in [AUTHENTICATION_ARCHITECTURE_V1.1.md](file:///f:/Home%20Tutorly/docs/architecture/AUTHENTICATION_ARCHITECTURE_V1.1.md#L14) and [BACKEND_ARCHITECTURE.md](file:///f:/Home%20Tutorly/docs/architecture/BACKEND_ARCHITECTURE.md#L10) had not yet been implemented or deployed, and Flutter (`hometutorly_auth` / `user_app`) never invoked server-side provisioning after authentication.
4. Once provisioned, [user_router.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/app/router/user_router.dart#L226-L270) previously always sent authenticated single-role users to `/teacher` or `/parent` home dashboards rather than first-time onboarding (`/teacher/onboarding` or `/parent/profile-setup` -> `/parent/address-setup`).

The complete server-side provisioning, Flutter session hydration recovery, onboarding routing, and automated test suite have now been implemented and verified locally and in Development (`dibsufmhzoodhzmrkixu`).

---

## 2. Investigation & Root Cause Trace

### 2.1 Database & RLS Inspection (`0002`, `0003`, `0006`)
- **`public.handle_new_user()` ([0002_identity_and_roles.sql](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql#L197-L224)):**
  - Trigger `on_auth_user_created` (`AFTER INSERT ON auth.users`, `SECURITY DEFINER`, `SET search_path = ''`, owned by `postgres`, trigger-only execution) inserts one row into `public.profiles` (`id, email, phone, full_name, status='active'`).
  - Does **not** insert into `public.user_roles`, `public.teacher_profiles`, or `public.parent_profiles`, and leaves `profiles.active_user_role = NULL`.
- **`public.user_roles` RLS Policies ([0002_identity_and_roles.sql](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql#L358-L372)):**
  - Verified directly on live `dibsufmhzoodhzmrkixu` (`pg_policies`):
    - `SELECT`: `user_id = auth.uid() OR has_admin_permission('users.manage')`
    - `INSERT` / `UPDATE` / `DELETE`: `has_role('super_admin'::public.app_role)`
  - Consequently, normal users cannot write to `user_roles` directly from Flutter.
- **Domain Profile Prerequisite Policies ([0003_parent_and_teacher_domains.sql](file:///f:/Home%20Tutorly/supabase/migrations/0003_parent_and_teacher_domains.sql#L324-L386)):**
  - `parent_profiles_insert_policy` requires `has_role('parent')`; `teacher_profiles_insert_policy` requires `has_role('teacher')`.
- **Audit Logging ([0006_communication_and_platform.sql](file:///f:/Home%20Tutorly/supabase/migrations/0006_communication_and_platform.sql#L237-L286)):**
  - `trg_audit_user_roles_change` logs every `INSERT` into `public.user_roles` into immutable `public.admin_audit_logs` (`action = 'grant_role'`, `actor_id = COALESCE(auth.uid(), NEW.granted_by, NEW.user_id)`).

### 2.2 Live Development Evidence (`dibsufmhzoodhzmrkixu`)
Read-only queries executed against `dibsufmhzoodhzmrkixu` confirmed the exact symptom:
- **2** registered test accounts existed in `auth.users`:
  - Both had `provider = 'email'`, `email_confirmed = true`, and `raw_user_meta_data->>'requested_role' = 'teacher'`.
  - Both had `public.profiles` rows (`status = 'active'`, `active_user_role = NULL`).
  - Both had **`0` rows in `public.user_roles`** (`active_roles = null`), **`0` `teacher_profiles` rows**, and **`0` `admin_audit_logs` rows**.
  - Notice also that optional `phone` submitted during email signup is stored inside `raw_user_meta_data->>'phone'` (`has_auth_phone = false`, `has_meta_phone = true`) because `auth.users.phone` remains `NULL` for email+password signups.

### 2.3 Role Preservation Trace (Registration -> Login -> UI)
1. **Registration UI ([welcome_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/welcome_screen.dart), [register_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/register_screen.dart)):** Preserved the selected role (`parent` or `teacher`) and passed `requestedRole` into `signUpWithEmailPassword`.
2. **Auth Client ([auth_repository.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/repositories/auth_repository.dart)):** Rejected `admin` / `superAdmin` client-side and stored `'requested_role': requestedRole.name` inside GoTrue `auth.users.raw_user_meta_data`.
3. **Email Verification Gap ([verification_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/verification_screen.dart)):** With email confirmation enabled, `SignUpResult.needsVerification == true` navigated to `/verify-contact?email=...&role=teacher`, then onto `/sign-in`.
4. **Provisioning Break on Sign-In ([auth_providers.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/providers/auth_providers.dart)):** After email confirmation and login, `fetchCurrentAppUser()` loaded `profiles` + empty `user_roles`, returned `roles = []`, resolved to `UserAppOnboardingRequired()`, and trapped the user on [onboarding_required_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/onboarding_required_screen.dart) (`No Parent or Teacher Role Assigned`).

---

## 3. Why `enable-user-role` Edge Function Was Chosen Over Modifying `0002`

- Frozen `V1.6.3` specifications and applied migrations `0001`–`0007` strictly lock `handle_new_user()`, the 30-table count (`N-27`), the 26 `SECURITY DEFINER` catalog count (`01.28`), and `user_roles` RLS (`02.7`–`02.18`). [supabase/migrations/README.md](file:///f:/Home%20Tutorly/supabase/migrations/README.md#L9) also forbids editing applied migrations in place.
- [AUTHENTICATION_ARCHITECTURE_V1.1.md](file:///f:/Home%20Tutorly/docs/architecture/AUTHENTICATION_ARCHITECTURE_V1.1.md#L14) and [BACKEND_ARCHITECTURE.md](file:///f:/Home%20Tutorly/docs/architecture/BACKEND_ARCHITECTURE.md#L10) explicitly specify **`enable-user-role`** (authenticated `POST` Edge Function using `SUPABASE_SERVICE_ROLE_KEY`) as the server-side provisioning component.
- Implementing `enable-user-role` provides security and operational benefits that an insert-only trigger cannot:
  - Provisioning executes **only after email or phone verification and authenticated JWT verification**.
  - Retroactively repairs already-registered Dev test accounts holding `raw_user_meta_data.requested_role = 'teacher'` upon their next sign-in or refresh without touching historical DB records manually.
  - Supports Phone OTP registrations (`auth.users` has no initial `requested_role` metadata) cleanly from `OnboardingRequiredScreen`.
  - Requires **zero edits** to migrations `0001`–`0007` or frozen `V1.6.3` docs (136/136 `pgTAP` assertions remain valid).

*(Future Optional Note: No migration change is required now. Only if product later decides unverified email signups should pre-allocate roles at `auth.users` insert time would a new additive `0008_*` migration replacing `handle_new_user()` be needed — not recommended because post-confirmation provisioning avoids orphaned roles on unconfirmed accounts.)*

---

## 4. Security Architecture & Implemented Changes

### 4.1 Server-Side Role Provisioning Edge Function (`enable-user-role`)
- **Files:** [enable-user-role/index.ts](file:///f:/Home%20Tutorly/supabase/functions/enable-user-role/index.ts), [enable-user-role/handler.ts](file:///f:/Home%20Tutorly/supabase/functions/enable-user-role/handler.ts), [_shared/supabase.ts](file:///f:/Home%20Tutorly/supabase/functions/_shared/supabase.ts), [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml#L38-L39).
- **Enforced Security Controls:**
  1. Gateway `verify_jwt = true` + handler `authenticateUser(...)` (`auth.getUser(token)`); unauthenticated / `anon` / bad JWT rejected with **`401`**.
  2. Rejects client-supplied server-authoritative fields (`user_id`, `granted_by`, `granted_at`, `revoked_at`, `status`, `verification_status`, `verified_at`, `verified_by`, `roles`, `admin_permissions`, `active_user_role`) with **`400 CLIENT_FIELD_FORBIDDEN`**.
  3. Verifies confirmed contact (`email_confirmed_at` or `phone_confirmed_at`) via GoTrue Admin (`403 CONTACT_NOT_VERIFIED` for unverified/anonymous sessions).
  4. Verifies `public.profiles.status = 'active'` (`403 ACCOUNT_INACTIVE` for `suspended`, `deactivated`, or `pending_verification`).
  5. Enforces a strict non-privileged allowlist: resolves role from validated body `{ role }` or fallback `auth.users.user_metadata.requested_role`, allowing **strictly `'parent'` or `'teacher'`** (`'admin'` and `'super_admin'` fail closed with **`403 FORBIDDEN_ROLE`** and security event logging).
  6. Blocks self-provisioning for accounts holding `'admin'` or `'super_admin'` (`403 ADMIN_ACCOUNT_RESTRICTED`).
  7. Blocks self-reinstate of any role previously revoked by an admin (`revoked_at IS NOT NULL` -> **`403 ROLE_REVOKED`**).
  8. Idempotently inserts `{ user_id, role, granted_by: user_id }` into `public.user_roles` via `service_role` (handling `23505` concurrency races safely, firing `trg_audit_user_roles_change` into `admin_audit_logs`), initializes `public.teacher_profiles` (`verification_status = 'unsubmitted'`) or `public.parent_profiles`, syncs optional valid E.164 phone from auth metadata if `profiles.phone IS NULL` (safely ignoring `23505` phone collisions), and sets `profiles.active_user_role` **only** when transitioning from zero user-app roles and `active_user_role IS NULL` (preserving existing & dual-role accounts).

### 4.2 Flutter Auth Provisioning & Coalesced Refresh (`hometutorly_auth`)
- **[auth_repository.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/repositories/auth_repository.dart):**
  - Added `RoleProvisionResult`, `parseOnboardingUserRole`, `pendingRegistrationRole` (`auth.currentUser?.userMetadata?['requested_role']`), and `provisionUserRole({UserRole? role})` invoking `enable-user-role`. Client-side guard blocks `admin`/`superAdmin` before any network call.
- **[auth_providers.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/providers/auth_providers.dart):**
  - Added `pendingOnboardingRoleProvider` to track first-time post-provisioning onboarding routing without breaking existing users or unit tests.
  - Coalesced concurrent `CurrentAppUserNotifier.refresh()` calls (eliminating double-invocation races between `onAuthStateChange` and `signInWithEmailPassword` / `verifyPhoneOtp`).
  - Automatically triggers `enable-user-role` once per session/sign-in when an `active`, non-admin authenticated account holds zero user-app roles and carries valid non-privileged `requested_role` metadata, then re-hydrates `AppUser`.
  - Exposed explicit `provisionRole(UserRole)` (for `OnboardingRequiredScreen` recovery) and `clearPendingOnboarding()` (cleared on completion, tab switch, role switch, and `signOut()`).

### 4.3 Onboarding Routing & Recovery UI (`apps/user_app`)
- **[user_router.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/app/router/user_router.dart):**
  - `resolveUserAppRedirect(..., pendingOnboardingRole: ...)` now routes newly provisioned Teachers directly to `/teacher/onboarding` (`TeacherOnboardingWizardScreen`) and newly provisioned Parents directly to `/parent/profile-setup` (`ProfileSetupScreen`), while preserving existing single-role home routing (`/teacher` / `/parent`), dual-role selection (`/select-role`), suspended blocking (`/account-blocked`), and cross-role RBAC isolation.
- **[verification_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/verification_screen.dart):** Explains that the selected Teacher/Parent track will activate automatically after verification and sign-in.
- **[onboarding_required_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/onboarding_required_screen.dart):** Kept strictly fail-closed for privileged admin accounts; for non-admin roleless accounts (e.g., transient error retry or Phone OTP), displays server-backed Teacher/Parent setup CTAs (`provisionRole(...)`), retries auto-provisioning on `Refresh Account Status`, and surfaces safe server error messages.
- **[profile_setup_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/profile_setup_screen.dart), [parent_address_setup_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/parent/presentation/parent_address_setup_screen.dart), [teacher_onboarding_wizard_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/presentation/teacher_onboarding_wizard_screen.dart), [user_shell_scaffold.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/shared/widgets/user_shell_scaffold.dart):** Added seamless onboarding transitions (`Profile Setup -> Address Setup -> Parent Dashboard` and `Teacher Onboarding Wizard -> Teacher Dashboard`) clearing `pendingOnboardingRoleProvider` upon completion.

---

## 5. Verification & Actual Observed Results

### 5.1 Development Edge Function Deployment & Live HTTPS Checks (`dibsufmhzoodhzmrkixu`)
- Deployed `enable-user-role` (`version 1`, `status = ACTIVE`, `verify_jwt = true`) via `supabase functions deploy enable-user-role --project-ref dibsufmhzoodhzmrkixu --use-api --yes`.
- Live HTTPS unauthenticated `POST /functions/v1/enable-user-role` returned **`401`** (`NO_AUTH_STATUS=401`).
- Live Dev integration run (`RUN_LIVE_DEV_INTEGRATION=true deno test --allow-env --allow-net tests/`): **`ok | 36 passed | 0 failed (3s)`**, verifying live `anon` JWT escalation attempt (`{"role": "super_admin"}`) fails with **`401`** alongside live Dev Storage `401`/`403` boundary enforcement.
- Verified read-only Dev DB counts after deployment & probes: `auth_users_count = 2`, `profiles_count = 2`, `user_roles_count = 0`, `teacher_profiles_count = 0`, `parent_profiles_count = 0`, `audit_logs_count = 0` (**zero synthetic users/roles seeded**).

### 5.2 Local Deno Type Checking & Unit Tests (`supabase/functions`)
- `deno task check` (`_shared/*.ts */*.ts tests/*.ts` with strict settings): **exit code `0` (`0` errors)**.
- `deno task test` ([enable_user_role_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/enable_user_role_test.ts) + existing suites): **`ok | 35 passed | 0 failed | 1 ignored (1s)`** (1 live integration test ignored when `RUN_LIVE_DEV_INTEGRATION` is unset).

### 5.3 Workspace Formatting, Analysis & Flutter Tests
Executed after all final edits (`EXIT 0`):
- **Formatting (`dart format --output=none --set-exit-if-changed .`):** **140 files checked, 0 changes (`exit code 0`)**.
- **Static Analysis (`melos exec --concurrency=1 -- flutter analyze --fatal-infos`):** **`SUCCESS` across all 9 packages (`0` issues)**.
- **Workspace Test Suites (`melos exec --concurrency=1 --dir-exists="test" -- flutter test`):** **`95 passed, 0 failed` (`SUCCESS`)**:
  - `admin_app`: **`6` passed**
  - `hometutorly_auth`: **`7` passed** (includes new concurrency coalescing, Teacher/Parent auto-provisioning, escalation block, suspended block, dual-role preservation, and signOut reset tests in [auth_repository_test.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/test/auth_repository_test.dart))
  - `hometutorly_core`: **`3` passed**
  - `hometutorly_design_system`: **`10` passed**
  - `hometutorly_models`: **`12` passed**
  - `user_app`: **`57` passed** (includes 7 new tests in [role_provisioning_test.dart](file:///f:/Home%20Tutorly/apps/user_app/test/role_provisioning_test.dart) covering post-provisioning redirects, RBAC isolation, full Teacher registration->verification->sign-in->onboarding wizard flow, Parent onboarding profile->address->dashboard flow, and `OnboardingRequiredScreen` recovery + admin isolation)

---

## 6. Files Created & Modified

### Created
- [supabase/functions/enable-user-role/index.ts](file:///f:/Home%20Tutorly/supabase/functions/enable-user-role/index.ts)
- [supabase/functions/enable-user-role/handler.ts](file:///f:/Home%20Tutorly/supabase/functions/enable-user-role/handler.ts)
- [supabase/functions/tests/enable_user_role_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/enable_user_role_test.ts)
- [apps/user_app/test/role_provisioning_test.dart](file:///f:/Home%20Tutorly/apps/user_app/test/role_provisioning_test.dart)
- [docs/audit/ROLE_PROVISIONING_FIX_REPORT.md](file:///f:/Home%20Tutorly/docs/audit/ROLE_PROVISIONING_FIX_REPORT.md) (this report)

### Modified
- [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml)
- [supabase/functions/_shared/supabase.ts](file:///f:/Home%20Tutorly/supabase/functions/_shared/supabase.ts)
- [supabase/functions/tests/integration_env_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/integration_env_test.ts)
- [packages/hometutorly_auth/lib/src/repositories/auth_repository.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/repositories/auth_repository.dart)
- [packages/hometutorly_auth/lib/src/providers/auth_providers.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/providers/auth_providers.dart)
- [packages/hometutorly_auth/test/auth_repository_test.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/test/auth_repository_test.dart)
- [apps/user_app/lib/app/router/user_router.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/app/router/user_router.dart)
- [apps/user_app/lib/features/authentication/presentation/verification_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/verification_screen.dart)
- [apps/user_app/lib/features/authentication/presentation/onboarding_required_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/onboarding_required_screen.dart)
- [apps/user_app/lib/features/authentication/presentation/profile_setup_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/profile_setup_screen.dart)
- [apps/user_app/lib/features/parent/presentation/parent_address_setup_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/parent/presentation/parent_address_setup_screen.dart)
- [apps/user_app/lib/features/teacher/presentation/teacher_onboarding_wizard_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/presentation/teacher_onboarding_wizard_screen.dart)
- [apps/user_app/lib/shared/widgets/user_shell_scaffold.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/shared/widgets/user_shell_scaffold.dart)

---

## 7. Remaining Honest Dependencies & Operational Notes

1. **Interactive Live Sign-In Verification in `user_app`:** End-to-end Flutter flows ran against deterministic in-memory repository tests (`95/95`), while `enable-user-role` is live on `dibsufmhzoodhzmrkixu` (`401` unauthenticated/anon verified). Signing into `user_app` on your device/emulator with the already-registered Development Teacher account (or registering a new Parent/Teacher) will now trigger live server-side provisioning on `dibsufmhzoodhzmrkixu` and advance straight to onboarding; live authenticated UI sign-in should be verified interactively when running the app.
2. **Phone OTP SMS Provider (`C-07`):** Live SMS OTP signup/login remains blocked until an SMS vendor is configured in `[auth.sms]` on Supabase; once enabled, Phone OTP users without initial metadata can complete role selection directly via the updated `OnboardingRequiredScreen` backed by `enable-user-role`.
3. **Production Deployment Prerequisite:** Nothing was deployed to Production. Before any Production launch on a separate clean Supabase project, deploy `enable-user-role` alongside `0001`–`0007` and configure approved `C-01`–`C-08` settings.
