# Home Tutorly — Authentication & Multi-Role Architecture (V1.0)

---

## 1. Authentication Methods (Supabase Auth)

- **Email & Password**: `signInWithPassword`, `signUp` with email confirmation enabled.
- **Phone OTP**: `signInWithOtp(phone: ...)` + `verifyOTP` (requires SMS provider configuration such as Twilio/MSG91 in Supabase Auth before enabling).
- **Password Recovery**: `resetPasswordForEmail` -> deep-link/universal-link callback -> `updateUser(UserAttributes(password: newPassword))`.
- **Session Handling**:
  - JWT access tokens (`jwt_expiry = 3600`) with refresh token rotation (`enable_refresh_token_rotation = true`).
  - Flutter `supabase_flutter` persists sessions securely and emits `onAuthStateChange`.
- **Account Verification**:
  - Auth-level verification (`email_confirmed_at` / `phone_confirmed_at`) handled by Supabase Auth.
  - Teacher domain verification (`teacher_profiles.verification_status`) handled independently by Admins in the Admin App.

---

## 2. Single-Account Multi-Role Support (Parent + Teacher)

A single person can act as both a **Parent** and a **Teacher** in `user_app` without creating duplicate accounts:

1. `auth.users` stores **one** identity (`id`, `email`, `phone`).
2. `public.profiles` stores the shared identity record (`1:1` with `auth.users`) plus `active_user_role` (UI convenience only).
3. `public.user_roles` stores all granted roles (`parent`, `teacher`).
4. **Role Onboarding:**
   - On signup, a database trigger or onboarding Edge Function assigns the initial chosen role (`parent` or `teacher`) in `user_roles` and creates the corresponding `parent_profiles` or `teacher_profiles` row.
   - To add the second role later, the user invokes an authenticated onboarding Edge Function (`enable-role`), which inserts the new `user_roles` row and profile extension.
5. **Security Rule:** Switching between Parent and Teacher modes in `user_app` updates `active_user_role` for UI state, while **every** database query is still gated by `public.has_role('parent')` or `public.has_role('teacher')` in PostgreSQL RLS.

---

## 3. Admin App Authorization & Account Suspension

- **Independent Admin Authorization:**
  - Admin App sign-in checks `public.is_admin()` (`admin` or `super_admin` in `user_roles`).
  - Client-side `user_app` users cannot self-assign `admin` or `super_admin` (`user_roles` INSERT/UPDATE is restricted to `super_admin` / Service Role).
  - Granular actions (e.g., `teachers.verify`, `payments.refund`, `users.suspend`) are checked via `public.has_admin_permission(...)`.
- **Account Suspension:**
  - Admins set `profiles.status = 'suspended'` via an audited Edge Function (`admin-suspend-user`).
  - RLS helper `current_user_is_active()` blocks suspended users from mutating or reading protected domain tables, and the Edge Function can revoke active `auth.sessions` via the Supabase Admin API.
