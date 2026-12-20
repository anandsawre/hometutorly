# Home Tutorly — Phase 4B: Messages & Chat Redesign Report

**Date:** 2026-12-20  
**Target Screen:** Messages & Chat (`/parent/messages/:conversationId`, also reused by Teacher `/teacher/messages/:conversationId`)  
**Reference Image:** Ref 22 (`media_1797786828957_11c79277.jpg` — `22_Messages_Chat(1).webp`; original uploaded reference `media_1797770312154_eeddc604.jpg`)  
**Branch / Base Commit:** `main` @ `35b36cf` (uncommitted working-tree changes)

---

## 1. Files Modified / Created

| File | Action | Purpose |
|---|---|---|
| `apps/user_app/lib/features/communication/presentation/conversation_chat_screen.dart` | Modified | Ref 22 native Flutter redesign preserving Supabase Realtime, optimistic sending, read cursors, and RBAC |
| `apps/user_app/test/milestone_3e_communication_test.dart` | Modified | Updated two widget finders to `Key('chat_send_button')` and `Key('chat_composer_input')`; all assertions preserved |
| `apps/user_app/test/phase_4b_messages_chat_qa_test.dart` | Created | Real-data / zero-fake-data test + headless screenshot capture at 360×800, 393×852, 430×932 |
| `docs/visual-qa/phase-4b/22_messages_chat_360x800.png` | Created | Actual rendered screenshot (360×800) |
| `docs/visual-qa/phase-4b/22_messages_chat_393x852.png` | Created | Actual rendered screenshot (393×852, primary comparison viewport) |
| `docs/visual-qa/phase-4b/22_messages_chat_430x932.png` | Created | Actual rendered screenshot (430×932) |

No unrelated screens, Admin App files, Supabase migrations, RLS policies, Edge Functions, or frozen V1.6.3 specifications were modified.

---

## 2. Design Changes Implemented (Ref 22 Alignment)

1. **Branded Top Navigation Bar:** Dedicated `Row` header with Raspberry Pink back button, `Expanded` centered `HomeTutorlyLogoLockup.horizontal` (`FittedBox`), and compact `call`, `videocam`, and overflow (`Refresh`, `All Messages`) actions. Call/video show honest unavailable snackbars (no fake calling or exposed phone numbers).
2. **Participant Profile Header:** Circular soft-pink initials avatar (`46×46`, no fake stock photo or online dot), bold Navy name, blue verified icon only when `matchStatus` is `contact_unlocked` or `active`, `Matched Tutor` / `Matched Parent` / `Platform Thread` pill, real humanized match status, and outlined `View Profile` pill linking to `/parent/matches/:matchId` (or `/teacher/matches` for Teacher).
3. **Tuition Request Context Card:** Rounded white card with `#F3E4EA` border showing graduation-cap icon, `Tuition Request` title + green status badge (`Contact Unlocked` / `Active` / etc.), and full unclipped `requirementLabel` (`Class 10 · Maths, Science`) with chevron.
4. **Chat Timeline:**
   - Centered date separator pills (`Today`, `Yesterday`, `DD MMM YYYY`).
   - Incoming bubbles (`#F6F7FA`) left-aligned with small participant initials avatar and 12-hour timestamp.
   - Outgoing bubbles (`#FFEBF2`) right-aligned with 12-hour timestamp and real delivery indicators (`Sending...`, single-check `Sent`, pink double-check `Read` from `otherParticipantLastReadAt`, `Failed` with `Retry` / `Dismiss`).
   - Auto-scrolls to the latest message on initial load and send.
5. **Quick-Action Pills Row:** `Confirm Meeting`, `Share Location`, and `Share Books List` styled to match Ref 22. Tapping shows an honest unavailable SnackBar explaining these structured actions are not yet enabled in this backend.
6. **Bottom Message Composer & Wave:** Circular outlined `+` attachment button, seamless `#F3F4F6` rounded pill `TextField` (`filled: false`, all borders `InputBorder.none`), emoji icon button, solid Raspberry Pink circular send button (shows spinner while sending), and subtle `EntryBottomCornerWave` at the bottom edge.

---

## 3. Reference vs. Actual Visual Comparison

| Area | Ref 22 Target | Actual (360×800 / 393×852 / 430×932) | Notes |
|---|---|---|---|
| Top Header & Icons | Back, logo, call, video, overflow | Matches | Dedicated `Row` prevents logo overlap at 360px |
| Participant Profile Row | Avatar, name, verified badge, tag, View Profile | Matches | No fake rating (`4.8`), review count (`126`), or online dot |
| Tuition Request Card | Class/subjects, status pill, chevron | Matches | No fake days/time/fee (`₹2,500–₹3,000`); full subtitle unclipped |
| Bubbles & Date Pill | Grey incoming + pink outgoing, `Today`, checkmarks | Matches | Real `Sending...`, `Sent`, `Read`, `Failed`/`Retry` states |
| Green Request Accepted Card | Shown inside Ref 22 thread | Omitted | `public.messages` is plain text; no structured acceptance event exists |
| Quick Action Pills | 3 outlined pills above composer | Matches | Honest unavailable snackbar on tap (zero fake payloads) |
| Composer & Wave | `+`, pill input, emoji, pink send, bottom wave | Matches | Seamless `#F3F4F6` pill after removing global `InputDecorationTheme` border |

### Visual Defects Found & Fixed During QA Pass
1. **Ahem fallback rectangles in initial captures:** Updated `phase_4b_messages_chat_qa_test.dart` to load `Plus Jakarta Sans` TTFs and `MaterialIcons-Regular.otf`.
2. **Inner white box inside composer pill:** Global `InputDecorationTheme` applied a white fill and outline border inside the pill. **Fixed** with `filled: false` and explicit `InputBorder.none` for all border states.
3. **Header phone icon overlapping logo at 360×800:** `Phase2BrandAppBar` used a `Stack` that overlapped trailing icons with the logo. **Fixed** by switching to a flex `Row` with `Expanded` + `FittedBox`.
4. **Truncated Tuition Request title (`Tuition Request — ...`):** Moved `summary.requirementLabel` to its own full-width subtitle line below the title + status badge.

---

## 4. Screenshots & Environment Limitation

Captured screenshots (headless Flutter widget-test rendering, **not** Android emulator/device):

- `docs/visual-qa/phase-4b/22_messages_chat_360x800.png` (360×800)
- `docs/visual-qa/phase-4b/22_messages_chat_393x852.png` (393×852)
- `docs/visual-qa/phase-4b/22_messages_chat_430x932.png` (430×932)

> **Environment Limitation:** No Android emulator or physical device is connected (`flutter devices --machine` shows Windows, Chrome, Edge only). Screenshots are headless widget-test renders at mobile viewports, not Android device captures.

---

## 5. Preserved Backend, Realtime & Security Behavior

- `conversationChatControllerProvider` untouched: Supabase Realtime `watchMessages` subscription, `loadConversationDetail`, `markConversationRead`, `sendMessage`, optimistic `sending` → `sent` / `failed`, `retryFailedMessage`, and `dismissFailedMessage` all preserved.
- No fake chat messages, fake online presence, fake ratings, fake fees, or fake read receipts.
- Unsupported actions (`Voice call`, `Video call`, `Attachments`, `Emoji`, `Confirm Meeting`, `Share Location`, `Share Books List`) show honest unavailable notices.

---

## 6. Validation Results

| Check | Command | Result |
|---|---|---|
| Format | `dart format lib/features/communication/presentation/conversation_chat_screen.dart test/phase_4b_messages_chat_qa_test.dart` | Clean |
| Static Analysis | `flutter analyze --fatal-infos` | `No issues found!` (exit 0) |
| Phase 4B QA & Screenshot Test | `flutter test -j 1 test/phase_4b_messages_chat_qa_test.dart` | `4/4 passed` (exit 0) |
| Milestone 3E Regression Test | `flutter test -j 1 test/milestone_3e_communication_test.dart` | `11/11 passed` (exit 0) |

---

## 7. Status

**Phase 4B complete and ready for review.**  
Working tree has NOT been committed or pushed. Stopped before Phase 4C as requested.
