# Home Tutorly — Phase 3H: Parent Requirement Lifecycle & Tuition Management Report

**Date:** 2026-12-20  
**Scope:** Integration and refinement of the 8 Phase 3H reference screens (Refs 17–24) strictly preserving frozen V1.6.3 database schema (30 public tables), C-01–C-08 pending boundaries, FREE Parent/Teacher registration, and contact-unlock privacy.

---

## 1. Screens Inspected, Refined & Implemented

| # | Screen | Reference | Route | File | Status |
|---|--------|-----------|-------|------|--------|
| 1 | Review & Submit Requirement | Ref 17 | `/parent/requirements/new` (Step 6) | `apps/user_app/lib/features/parent/presentation/parent_requirement_wizard_screen.dart` | Refined (`Free to Post — ₹0 Registration Fee` notice; **no ₹49 fee!**) |
| 2 | My Requirements | Ref 18 | `/parent/requirements` | `apps/user_app/lib/features/parent/presentation/parent_requirements_screen.dart` | Redesigned (full-card tap, enum-backed status pills with counts, real metadata, `View Matches`) |
| 3 | Requirement Details | Ref 19 | `/parent/requirements/:reqId` | `apps/user_app/lib/features/parent/presentation/parent_requirement_detail_screen.dart` | Inspected & preserved (existing status transitions & draft delete intact) |
| 4 | Request to Connect | Ref 20 | `/parent/connect/:teacherId` | `apps/user_app/lib/features/parent/presentation/parent_request_connect_screen.dart` | Newly Implemented (**fail-closed** under C-02; working `Chat First`) |
| 5 | Request Sent Confirmation | Ref 21 | `/parent/request-sent` | `apps/user_app/lib/features/parent/presentation/parent_request_sent_screen.dart` | Newly Implemented (**strictly gated** on real `ConfirmedConnectRequest`) |
| 6 | Messages & Chat | Ref 22 | `/parent/messages/:conversationId` | `apps/user_app/lib/features/communication/presentation/conversation_chat_screen.dart` | Existing Phase 3E preserved untouched (real Supabase Realtime, append-only) |
| 7 | My Matches | Ref 23 | `/parent/matches` | `apps/user_app/lib/features/parent/presentation/parent_matches_screen.dart` | Reused from Phase 3 (C-02 notice, neutral compare/filter) |
| 8 | Active Tuition Dashboard | Ref 24 | `/parent/active-tuition` | `apps/user_app/lib/features/parent/presentation/parent_active_tuition_screen.dart` | Newly Implemented (real active matches + honest unavailable rows for unsupported tables) |

### Router & Integration Updates
- `apps/user_app/lib/app/router/user_router.dart`: added `/parent/connect/:teacherId`, `/parent/request-sent`, and `/parent/active-tuition`, all strictly guarded under Parent RBAC.
- `apps/user_app/lib/features/parent/presentation/parent_teacher_detail_screen.dart`: wired `Request to Connect` button to `/parent/connect/:teacherId`.

---

## 2. Unsupported Features (Kept Fail-Closed / Honest)

1. **₹49 Parent Registration / Posting Fee (Ref 17):** Explicitly **rejected** — Parent and Teacher registration remain FREE.
2. **Direct Parent→Teacher Connection Request Initiation (Ref 20):** `Send Request` remains **disabled** pending **C-02** approval; no fake request or ID is ever generated.
3. **Request Sent Confirmation (Ref 21):** Renders confirmation **only** when passed a non-empty backend-confirmed `ConfirmedConnectRequest`.
4. **Attendance, Learning Progress, Recurring Tuition Fee Ledger & Study Material Sharing (Ref 24):** Displayed as honest unavailable rows because those tables do not exist in the frozen V1.6.3 30-table schema. Zero fake charts or percentages.
5. **Realtime Online Presence (Ref 22):** Preserved Phase 3E chat implementation without fabricating presence indicators.

---

## 3. Verification Results

- **Formatting:** `dart format` clean across all modified/new Phase 3H files.
- **Static Analysis:** `flutter analyze --fatal-infos` on `apps/user_app` — **0 issues found**.
- **Automated Tests:**
  - `test/phase_3h_lifecycle_test.dart`: **5 / 5 passed** (RBAC, real status filters, C-02 fail-closed Send Request, strict Request Sent gate, honest Active Tuition without fake `85%`).
  - `test/phase_3_parent_redesign_test.dart`: **8 / 8 passed**.
  - `test/milestone_3b_parent_test.dart`: **7 / 7 passed** (including full 6-step requirement wizard, publish, status transitions, draft deletion).
  - **Total: 20 / 20 passed.**
- **Deno Edge Functions / SQL Migrations / Frozen V1.6.3 Specs:** Untouched.

---

## 4. Status

**Complete and ready for review.** Changes are **not committed** yet per instructions.
