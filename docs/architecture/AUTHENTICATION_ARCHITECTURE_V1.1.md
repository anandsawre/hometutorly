# Home Tutorly — Authentication & Multi-Role Architecture (V1.1)

> **V1.1 Corrections:** Supports nullable `email` for Phone OTP accounts, defines exact Dart `UserRole`/`AppUser` alignment needed in `hometutorly_models`, and enforces `active_user_role` + suspension via database triggers.

---

## 1. Identity Creation Flow (`auth.users` -> `public.profiles`)

1. User authenticates via **Email + Password** (`email` present, `phone` optional) or **Phone OTP** (`phone` present, `email` nullable).
2. `AFTER INSERT ON auth.users` trigger creates `public.profiles`:
   - Copies `id`, `email` (nullable), `phone` (nullable), `full_name` from `raw_user_meta_data`.
   - Sets `status = 'active'` and `active_user_role = NULL`.
   - **Never** grants `admin` or `super_admin` from client-supplied metadata!
3. Initial role (`parent` or `teacher`) is granted via an Edge Function (`enable-user-role`) or verified onboarding RPC.

---

## 2. Single-Account Multi-Role Support (Parent + Teacher)

- `public.user_roles` holds all active roles (`revoked_at IS NULL`) for a user.
- A user with both `parent` and `teacher` roles switches modes in `user_app` by updating `profiles.active_user_role` (`'parent'` or `'teacher'`).
- `trg_profiles_guard` validates:
  - Non-admins cannot change `profiles.status`.
  - `active_user_role` can only be `'parent'` or `'teacher'`, and only if that role exists in `user_roles` for `auth.uid()`.
- **Important:** `matches` enforces `CHECK (parent_id <> teacher_id)` so a multi-role user can never match with themselves.

---

## 3. Required Future Dart Model Alignment (`hometutorly_models`)

Currently in `packages/hometutorly_models`:
- `UserRole` has `parent`, `teacher`, `admin`.
- `AppUser` has `required String email` and single `required UserRole role`.

When database implementation begins, update `hometutorly_models` to:
- Add `superAdmin` (`@JsonValue('super_admin')`) to `UserRole`.
- Make `AppUser.email` nullable (`String? email`), add `String? phone`, and support `List<UserRole> roles` + `UserRole? activeUserRole`.
