# Home Tutorly — Phase 3H: Parent App 12-Screen Existence Audit

**Date:** 2026-12-20  
**Scope:** Read-only inspection of `apps/user_app` (Parent role only) and frozen V1.6.3 SQL schema (`supabase/migrations/`). No source code, routes, or database objects were modified.

---

## Summary Counts

- **Total screens audited:** 12
- **EXISTS:** 2 (Terms & Conditions, Privacy Policy)
- **PARTIAL:** 2 (Contact Us, Theme Settings)
- **MISSING:** 8 (Refer & Earn, Referral History, About Home Tutorly, App Feedback, App Update, Notification Settings, Language Settings, Security Settings)
- **ROUTE ONLY:** 0

---

## 12-Screen Existence Matrix

| # | Screen | Screen File | Route | Navigation Accessible | UI Status | Backend Status | Verdict |
|---|--------|-------------|-------|----------------------|-----------|----------------|---------|
| 1 | Refer & Earn | None | None | No | Missing | No `referrals` / reward table in V1.6.3 schema | **MISSING** |
| 2 | Referral History | None | None | No | Missing | No `referrals` / reward history table in V1.6.3 schema | **MISSING** |
| 3 | About Home Tutorly | None | None | No | Missing | Static/informational (no backend table needed) | **MISSING** |
| 4 | Terms & Conditions | `apps/user_app/lib/features/settings/presentation/legal_document_screen.dart` (`LegalDocumentType.termsOfService`) | `/parent/terms` | Yes (`AppSettingsScreen` → `Terms of Service`) | Complete structured V1.6.3-aligned screen | Static client content (no table required) | **EXISTS** |
| 5 | Privacy Policy | `apps/user_app/lib/features/settings/presentation/legal_document_screen.dart` (`LegalDocumentType.privacyPolicy`) | `/parent/privacy` | Yes (`AppSettingsScreen` → `Privacy Policy`) | Complete structured V1.6.3-aligned screen | Static client content (no table required) | **EXISTS** |
| 6 | Contact Us | `apps/user_app/lib/features/parent/presentation/parent_help_support_screen.dart` & `apps/user_app/lib/features/communication/presentation/support_tickets_screen.dart` | `/parent/help-support`, `/parent/support` | Yes (`ParentProfileScreen` → `Help Centre & FAQ` / `Help & Support`) | Partial — no dedicated Contact Us screen; phone/email/hours honestly noted as unconfigured | `public.support_tickets` live with RLS; no verified support phone/email/hours config | **PARTIAL** |
| 7 | App Feedback | None | None | No | Missing | No `app_feedback` table in V1.6.3 (`public.reviews` is match-bound tutor review only) | **MISSING** |
| 8 | App Update | None | None | No | Missing | No app-version / update-check config or table | **MISSING** |
| 9 | Notification Settings | None (`parent_notifications_screen.dart` is a feed, not settings) | None | No | Missing | No `notification_preferences` table in V1.6.3 | **MISSING** |
| 10 | Language Settings | None | None | No | Missing | No app-UI localization store; `parent_preferences.preferred_language` is tutor language only | **MISSING** |
| 11 | Theme Settings | Inline card inside `apps/user_app/lib/features/settings/presentation/app_settings_screen.dart` | `/parent/settings` (no dedicated sub-route) | Yes (`Appearance` `ChoiceChip` for System / Light / Dark) | Partial — inline controls only, no standalone screen | Session-only `appThemeModeProvider` (`StateProvider<ThemeMode>`); not persisted across restarts | **PARTIAL** |
| 12 | Security Settings | None (`forgot_password_screen.dart` is unauthenticated reset only) | None | No | Missing | No password-change, phone/email update, or MFA/2FA UI flow wired in Settings | **MISSING** |

---

## Existing Functionality That Can Be Reused

1. **`LegalDocumentScreen`** (`apps/user_app/lib/features/settings/presentation/legal_document_screen.dart`) — already serves both `/parent/privacy` and `/parent/terms`.
2. **`AppSettingsScreen`** (`apps/user_app/lib/features/settings/presentation/app_settings_screen.dart`) — already serves `/parent/settings` with inline theme selection (`appThemeModeProvider`), role switch (for dual-role accounts), links to Notifications, Support Tickets, Reviews, Privacy Policy, Terms of Service, and Sign Out.
3. **`ParentHelpSupportScreen` & `SupportTicketsScreen`** (`apps/user_app/lib/features/parent/presentation/parent_help_support_screen.dart`, `apps/user_app/lib/features/communication/presentation/support_tickets_screen.dart`) — reusable backbone for Contact Us / Support escalation without inventing contact numbers or SLAs.
4. **`appThemeModeProvider`** (`apps/user_app/lib/features/settings/application/app_preferences_provider.dart`) — reusable session-scoped `ThemeMode` provider (currently in-memory only).
5. **Existing Auth reset flow** (`apps/user_app/lib/features/authentication/presentation/forgot_password_screen.dart`) — reusable for password recovery until an authenticated Change Password / MFA flow is approved.

---

## Missing Backend Dependencies & Unresolved Business Rules

- **Referral program (`Refer & Earn`, `Referral History`):** No `referrals` / reward ledger table exists in the frozen 30-table schema, and no reward amount, eligibility, or payout business rule is approved.
- **App Feedback:** No `app_feedback` table exists (`support_tickets` handles user support requests; `reviews` handles match-bound tutor reviews under C-05).
- **App Update:** No version/force-update configuration or release metadata endpoint exists.
- **Notification Preferences:** No `notification_preferences` table or push-token table (`user_devices` deferred) exists in V1.6.3.
- **App Language Settings:** No localization/i18n framework or persisted locale preference exists.
- **Theme Persistence:** `appThemeModeProvider` is session-only; no local/server persistence is wired.
- **Security Settings:** No authenticated Change Password, Change Email/Phone OTP re-verification, or MFA/2FA flow is wired in `AppSettingsScreen`.
- **Contact Us:** No verified support phone number, support email, working hours, or SLA is configured in project settings.

---

## Audit Verification

- Source files modified: **None** (strict read-only audit).
- Database / RLS / Edge Functions modified: **None**.
- Git commit performed: **None**.
