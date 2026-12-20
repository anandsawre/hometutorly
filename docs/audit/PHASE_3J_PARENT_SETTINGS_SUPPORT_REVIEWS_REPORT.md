# Home Tutorly — Phase 3J: Parent Settings, Support & Reviews Report

**Date:** 2026-12-20  
**Scope:** Completion and integration of the 8 Phase 3J reference screens (Refs 33–40) reusing existing Phase 3E implementations without duplicating models, repositories, or routes.

---

## 1. Screens Inspected, Reused & Implemented

| # | Screen | Reference | Route | File | Status |
|---|--------|-----------|-------|------|--------|
| 1 | Edit Child | Ref 33 | `/parent/children/edit` | `apps/user_app/lib/features/parent/presentation/parent_edit_child_screen.dart` | Newly Implemented (fail-closed pending `children` schema; zero fake child data) |
| 2 | Settings | Ref 34 | `/parent/settings` | `apps/user_app/lib/features/settings/presentation/app_settings_screen.dart` | Existing Phase 3E reused untouched |
| 3 | Help & Support | Ref 35 | `/parent/help-support` | `apps/user_app/lib/features/parent/presentation/parent_help_support_screen.dart` | Newly Implemented (accurate FAQs, zero fake phone/email/hours/SLAs, links to live tickets) |
| 4 | Raise Support Ticket | Ref 36 | `/parent/support` | `apps/user_app/lib/features/communication/presentation/support_tickets_screen.dart` | Existing Phase 3E reused untouched (RLS protected, attachments deferred) |
| 5 | Support Ticket Details | Ref 37 | `/parent/support/:ticketId` | `apps/user_app/lib/features/communication/presentation/support_ticket_detail_screen.dart` | Existing Phase 3E reused untouched |
| 6 | Reviews & Ratings | Ref 38 | `/parent/reviews` | `apps/user_app/lib/features/communication/presentation/reviews_screen.dart` | Existing Phase 3E reused untouched (`Write Review` tab, match-bound eligibility, C-05) |
| 7 | My Reviews | Ref 39 | `/parent/reviews` | `apps/user_app/lib/features/communication/presentation/reviews_screen.dart` | Existing Phase 3E reused untouched (`My Submissions` tab) |
| 8 | All Tutor Reviews | Ref 40 | `/parent/reviews` | `apps/user_app/lib/features/communication/presentation/reviews_screen.dart` | Existing Phase 3E reused untouched (`Published` tab only) |

### Router & Profile Updates
- `apps/user_app/lib/app/router/user_router.dart`: wired `/parent/children/edit` and `/parent/help-support` under Parent RBAC.
- `apps/user_app/lib/features/parent/presentation/parent_profile_screen.dart`: added `Help Centre & FAQ` menu link.

---

## 2. Unsupported Features & Honest Boundaries

1. **Standalone Edit Child (Ref 33):** No `children` table exists in the frozen V1.6.3 30-table schema. `Update Changes` remains disabled; sensitive DOB/gender/photo fields are omitted pending child-privacy policy approval.
2. **Support Phone / Email / Hours / SLA (Ref 35):** Not configured in this Development build; no fabricated numbers, addresses, or `"1–2 hours"` guarantees are displayed.
3. **Support Ticket Attachments (Ref 36):** Remains deferred per Phase 3E pending Storage bucket verification.
4. **Two-Step Verification / Account Deletion / Persistent Theme Storage (Ref 34):** Preserved Phase 3E `AppSettingsScreen` honestly without fake OTP or unapproved destructive flows.
5. **Review Moderation & Eligibility (Refs 38–40):** Preserved Phase 3E `ReviewsScreen` strictly enforcing **C-05** (`is_published = false` pending moderation) and match-bound eligibility.

---

## 3. Validation Results

- **Formatting:** `dart format` clean across all modified/new Phase 3J files.
- **Static Analysis:** `flutter analyze --fatal-infos` on `apps/user_app` — **0 issues found**.
- **Automated Tests:** `test/phase_3j_settings_support_reviews_test.dart` — **3 / 3 passed** (Parent RBAC on both new routes, fail-closed Edit Child without fake `Rohan Sharma`, Help & Support FAQs without fake SLAs/hours).
- **Frozen V1.6.3 specs, SQL migrations (`0001`–`0007`), RLS policies, Edge Functions, and Production config:** Untouched.

---

## 4. Status

**Complete and ready for review.** Changes are **not committed** yet per instructions.
