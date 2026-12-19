# Home Tutorly — Phase 3 Milestone 3E Progress Report

**Project:** Home Tutorly Monorepo (`f:\Home Tutorly`)  
**Milestone:** Phase 3 — Milestone 3E (Communication, Notifications, Support & Account Settings)  
**Target Environment:** Supabase Development (`dibsufmhzoodhzmrkixu`)  
**Date:** 2026-12-19  
**Status:** COMPLETED — Ready for Review (Stopped cleanly before Phase 3F)

---

## 1. Executive Summary

Milestone 3E completes the live communication, notifications, support, reviews, settings, and legal modules across both **Parent** and **Teacher** roles inside `apps/user_app`, replacing the remaining Parent Messages placeholder (`RoleModulePreviewScreen`) and wiring every surface to the existing PostgreSQL 17.12 schema (`0001`–`0006`) without introducing invented tables, client-side RLS bypasses, or unapproved policy mutations.

All Milestone 3A, 3B, 3C, 3D, Role Provisioning, and Phase 2F workflows remain intact and verified with zero regressions.

---

## 2. Implemented Features & Routes

| Module | Parent Route(s) | Teacher Route(s) | Primary Screen / Behavior |
| :--- | :--- | :--- | :--- |
| **Conversations List** | `/parent/messages` | `/teacher/messages` | `ConversationsListScreen` lists participant threads sorted by `last_message_at`, displays privacy-safe co-participant labels, `Unread`/`Read` status badges, message previews, pull-to-refresh, and empty state (`No Conversations Yet`) without attempting client-side `conversations` inserts. |
| **Chat History & States** | `/parent/messages/:conversationId` | `/teacher/messages/:conversationId` | `ConversationChatScreen` renders chronological `public.messages` history, updates ONLY `conversation_participants.last_read_at`, attaches live Supabase message stream updates (`watchMessages`), rejects blank messages, and surfaces `Sending...`, `Sent`, `Read` (`otherParticipantLastReadAt`), and `Failed` states with **Retry** / **Dismiss**. |
| **Notifications Feed** | `/parent/notifications` | `/teacher/notifications` | Shared `NotificationsFeedContent` + `ParentNotificationsScreen` + `TeacherNotificationsScreen` provide `All` / `Unread` / `Read` filters, unread counter badge, **Mark All Read**, **Mark Read** / **Mark Unread** (`read_at` only per `trg_notifications_guard`), and **Dismiss** (`DELETE`). |
| **Support Tickets & Details** | `/parent/support`, `/parent/support/:ticketId` | `/teacher/support`, `/teacher/support/:ticketId` | `SupportTicketsScreen` & `SupportTicketDetailScreen` support status filtering (`open`, `in_progress`, `waiting_on_user`, `resolved`, `closed`), new ticket submission (`priority`: `low`, `normal`, `high`, `urgent`), assignment visibility, and read-only enforcement for non-admin users (`support.manage`). |
| **Reviews & C-05 Moderation** | `/parent/reviews` | `/teacher/reviews` | `ReviewsScreen` separates **Published** (`is_published = true`), **My Submissions** (`reviewer_id = auth.uid()` displaying `Published` vs `Pending Moderation (C-05)`), and **Write Review** (strictly limited to owned `matches` without an existing `reviews` row, always submitting `is_published: false`). |
| **App Settings** | `/parent/settings` | `/teacher/settings` | `AppSettingsScreen` provides owner account summary, dual-role switcher, live **System / Light / Dark** appearance switcher (`appThemeModeProvider` -> `UserApp`), links to Communication/Legal screens, environment badge, and Sign Out. |
| **Privacy Policy & Terms** | `/parent/privacy`, `/parent/terms` | `/teacher/privacy`, `/teacher/terms` | `LegalDocumentScreen` documents Home Tutorly's enforced PII masking, RLS isolation, private bucket storage, Razorpay verification flow, and `C-01`–`C-08` fail-closed rules. |

---

## 3. Files Created & Modified

### Created Files
1. `apps/user_app/lib/features/communication/domain/communication_models.dart` — `MessageDeliveryState`, `NotificationFeedFilter`, `SupportTicketStatus`, `SupportTicketPriority`, `ConversationSummary`, `ChatMessage`, `ConversationDetail`, `PlatformNotificationItem`, `SupportTicket`, `ReviewRecord`, `EligibleReviewMatch`, `ReviewsOverview`, `CommunicationApiException`, and `formatCommunicationTimestamp`.
2. `apps/user_app/lib/features/communication/data/communication_repository.dart` — `CommunicationRepository`, `UninitializedCommunicationRepository`, `SupabaseCommunicationRepository`, and `communicationRepositoryProvider`.
3. `apps/user_app/lib/features/communication/application/communication_providers.dart` — `conversationsProvider`, `ConversationChatController` / `conversationChatControllerProvider`, `NotificationsFeedController` / `notificationsFeedProvider`, `supportTicketsProvider`, `supportTicketDetailProvider`, `SupportTicketActionsController`, `reviewsOverviewProvider`, and `ReviewSubmitController`.
4. `apps/user_app/lib/features/communication/presentation/conversations_list_screen.dart` — Shared Parent/Teacher conversations inbox.
5. `apps/user_app/lib/features/communication/presentation/conversation_chat_screen.dart` — Chronological chat screen with `Sending...`, `Sent`, `Read`, `Failed` + Retry/Dismiss.
6. `apps/user_app/lib/features/communication/presentation/notifications_feed_screen.dart` — Shared `NotificationsFeedContent` and `TeacherNotificationsScreen`.
7. `apps/user_app/lib/features/communication/presentation/support_tickets_screen.dart` — Support tickets listing, status filter, and ticket creation.
8. `apps/user_app/lib/features/communication/presentation/support_ticket_detail_screen.dart` — Read-only detail view for user-owned support tickets.
9. `apps/user_app/lib/features/communication/presentation/reviews_screen.dart` — Published reviews, author submissions with `C-05` moderation status, and match-bound submission.
10. `apps/user_app/lib/features/settings/application/app_preferences_provider.dart` — `appThemeModeProvider`.
11. `apps/user_app/lib/features/settings/presentation/app_settings_screen.dart` — Shared Parent/Teacher App Settings.
12. `apps/user_app/lib/features/settings/presentation/legal_document_screen.dart` — Privacy Policy & Terms of Service views.
13. `apps/user_app/test/milestone_3e_communication_test.dart` — Comprehensive Milestone 3E RBAC, chat state, notifications, support, reviews, settings, legal, and multi-viewport responsive tests.
14. `docs/audit/PHASE_3_MILESTONE_3E_PROGRESS_REPORT.md` — This progress report.

### Modified Files
1. `apps/user_app/lib/app/app.dart` — Wired `appThemeModeProvider` into `MaterialApp.router.themeMode`.
2. `apps/user_app/lib/app/router/user_router.dart` — Replaced the Milestone 3E `parentMessages` placeholder with live `ConversationsListScreen` and registered all Parent and Teacher Communication, Support, Reviews, Settings, Privacy, and Terms routes under `resolveUserAppRedirect` RBAC isolation.
3. `apps/user_app/lib/features/parent/presentation/parent_notifications_screen.dart` — Reused `NotificationsFeedContent` (adding filter chips, `Mark All Read`, and pull-to-refresh) while keeping `parentNotificationsProvider` & Milestone 3B tests intact.
4. `apps/user_app/lib/features/parent/presentation/parent_profile_screen.dart` — Added `Communication, Support & Account` navigation links.
5. `apps/user_app/lib/features/teacher/presentation/teacher_home_screen.dart` — Added `Messages` quick action button and wired `Unread Alerts` tile to `/teacher/notifications`.
6. `apps/user_app/lib/features/teacher/presentation/teacher_profile_screen.dart` — Added `Communication, Support & Account` navigation links.

---

## 4. Security, Privacy & Schema Compliance

- **Zero Unauthorized PII Exposure:**
  - `SupabaseCommunicationRepository` never queries another user's `public.profiles` row (blocked by `0002` `profiles_select_policy`).
  - Parent views resolve Tutor display names strictly from `list_approved_teachers` RPC (`Matched Tutor` fallback).
  - Teacher views resolve Parent display names ONLY when `teacher_unlocks` + `get_unlocked_parent_contact(match_id)` authorize it (`Matched Parent` fallback) and do not expose phone/location inside chat headers.
- **Trigger & Column-Level Grants Honored:**
  - `conversation_participants` updates strictly pass only `last_read_at` (`trg_conversation_participants_guard`).
  - `notifications` updates strictly pass only `read_at` (`trg_notifications_guard`).
  - `messages` are strictly append-only (`SELECT, INSERT`, trimmed non-empty body).
  - `conversations` exposes no client `INSERT` / `UPDATE` / `DELETE` controls (`SELECT` only under RLS).
  - `support_tickets` restricts non-admins to `SELECT` and `INSERT` (`open` default); no client-side status closing or admin assignment actions exist.
- **Fail-Closed Pending Decisions (`C-01` – `C-08`):**
  - `C-05` Reviews always submit with `is_published: false` and cannot be self-published or modified by authors; admin moderation views inside `admin_app` remain deferred until Admin feature modules / `adminPermissions` auth projection are built.
  - `C-02` Match status mutations and `C-01` refund rules remain untouched and fail-closed.
- **Mobile Layout Fix Verified:** Caught and fixed a 34 px horizontal `RenderFlex` overflow in `_ChatMessageBubble` header metadata (`Row` -> `Wrap`) during `390x844` widget verification.

---

## 5. Verification Results (Executed Post-Edit)

All checks ran cleanly after the final edit:

1. **Formatting (`dart format .` & `dart format --output=none --set-exit-if-changed .`):**
   - **Passed:** 164 files checked, 0 formatting diff (`exit code 0`).
2. **Full Monorepo Static Analysis (`dart pub global run melos exec --concurrency=1 -- flutter analyze --fatal-infos`):**
   - **9 / 9 packages passed** (`admin_app`, `hometutorly_api`, `hometutorly_auth`, `hometutorly_core`, `hometutorly_design_system`, `hometutorly_models`, `hometutorly_routing`, `hometutorly_utils`, `user_app`) with 0 issues (`exit code 0`).
3. **Full Monorepo Flutter Tests (`dart pub global run melos exec --concurrency=1 --dir-exists="test" -- flutter test`):**
   - `admin_app`: **6 passed**
   - `hometutorly_auth`: **7 passed**
   - `hometutorly_core`: **3 passed**
   - `hometutorly_design_system`: **10 passed**
   - `hometutorly_models`: **12 passed**
   - `user_app`: **85 passed** (includes `11` Milestone 3E tests covering RBAC, dual-role mismatch, messaging/optimistic delivery states, notifications, support, reviews `C-05`, settings/theme, legal docs, and responsive `390x844`, `800x1024`, `1280x800` viewports, plus all Milestone 3A/3B/3C/3D, Role Provisioning, and Phase 2F tests)
   - Total: **123 / 123 Flutter tests passed**, 0 failed (`exit code 0`).
4. **Edge Functions (Deno):**
   - `deno task check`: **Passed** (`exit code 0`).
   - `deno task test`: **35 passed | 0 failed | 1 ignored** (environment-gated live integration test ignored).

---

## 6. Deferred / Environment-Dependent Items

1. **Admin Moderation & Support Queue Console (`apps/admin_app`):** Moderation updates on `public.reviews` (`reviews.moderate`) and `public.support_tickets` (`support.manage`) belong in `apps/admin_app` (separate feature scope; `AppUser` currently has no `adminPermissions` claims populated in `hometutorly_models`).
2. **Database-Backed Support File Attachments (`support-attachments` bucket):** Storage bucket exists in `0007`; attachment upload UI for support tickets can be layered cleanly onto `SupportTicketsScreen` when required without schema changes.
3. **Persistent Settings Across Cold Starts & Live Supabase Conversations:** Theme selection uses in-memory session state (`appThemeModeProvider`) because `0002` has no `user_settings` table; live Realtime chat & unread notification flows against `dibsufmhzoodhzmrkixu` depend on seeded Development match/conversation rows.
4. **Phase 3F Visual Transformation:** Layout polish, custom visual hierarchy enhancements, and full-surface refinement remain scoped exclusively to **Phase 3F**.

---

## 7. Next Step

Milestone 3E is complete, analyzed, and verified. Work has stopped cleanly here before Phase 3F.  
**Awaiting explicit user review and approval before committing or starting Phase 3F.**
