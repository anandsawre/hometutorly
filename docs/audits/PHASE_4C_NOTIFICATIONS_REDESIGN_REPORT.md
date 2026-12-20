# Home Tutorly — Phase 4C: Parent Notifications Redesign Report

**Date:** 2026-12-20  
**Target Screen:** Parent Notifications (`/parent/notifications`)  
**Reference Image:** Ref 29 (`media_1797787912034_4d0bab6f.jpg` — `29_Notifications(1).webp`; original uploaded reference `media_1797771382340_fab1b545.jpg`)  
**Branch / Base Commit:** `main` @ `b1cf5df` (uncommitted working-tree changes)

---

## 1. Files Modified / Created

| File | Action | Purpose |
|---|---|---|
| `apps/user_app/lib/features/parent/presentation/parent_notifications_screen.dart` | Modified | Ref 29 native Flutter redesign preserving `parentNotificationsProvider`, `trg_notifications_guard`, and real `Mark Read` / `Dismiss` / `Mark All as Read` actions |
| `apps/user_app/test/phase_4c_notifications_qa_test.dart` | Created | Real category-count filtering test, zero-fake-data checks, and headless screenshot capture at 360×800, 393×852, 430×932 |
| `docs/visual-qa/phase-4c/29_notifications_360x800.png` | Created | Actual rendered screenshot (360×800) |
| `docs/visual-qa/phase-4c/29_notifications_393x852.png` | Created | Actual rendered screenshot (393×852, primary comparison viewport) |
| `docs/visual-qa/phase-4c/29_notifications_430x932.png` | Created | Actual rendered screenshot (430×932) |

No unrelated screens, Admin App files, Supabase migrations, RLS policies, Edge Functions, or frozen V1.6.3 specifications were modified. `milestone_3b_parent_test.dart` required zero edits.

---

## 2. Design Changes Implemented (Ref 29 Alignment)

1. **Branded Top Header:** Flex `Row` with back arrow, `Expanded` centered `HomeTutorlyLogoLockup.horizontal` (`FittedBox`), notification bell icon with real unread dot (shown only when `unreadCount > 0`), and overflow menu (`Refresh`, `Mark All as Read`).
2. **Page Heading & Subtitle:** Outlined pink bell icon + bold Navy `Notifications` heading + `"All your tuition updates, messages and important alerts."`.
3. **5 Horizontally Arranged Category Filter Cards:**
   - Derived strictly from real `items` in memory by `item.type` (never fake counts):
     - `All (N)`
     - `Matches (N)` (`match`, `tutor`, `teacher`, `unlock`)
     - `Classes (N)` (`class`, `schedule`, `session`, `demo`, `attendance`)
     - `Payments (N)` (`payment`, `refund`, `fee`, `invoice`, `razorpay`)
     - `Updates (N)` (all remaining notification types)
   - Active card uses solid Raspberry Pink `#E30B5D` with white icon and label; all 5 fit side-by-side unclipped on 360px, 393px, and 430px using `Expanded` + `FittedBox`.
4. **Pastel Notification Cards:**
   - 5 distinct pastel tint palettes matching Ref 29: **Green** (matches/progress), **Blue** (classes/schedule), **Yellow/Amber** (payments/billing), **Purple** (messages), and **Pink** (updates/requirements/default).
   - Small left circular indicator: bright green (`#22C55E`) when unread, soft slate (`#CBD5E1`) when read.
   - Rounded pastel icon container, bold Navy title, relative timestamp (`4 min ago`, `1 hour ago`, `1 day ago`), readable description, real `Mark Read` pill button (unread only), `Dismiss` button, and right-side pink chevron only for cards with a real destination route.
5. **Bottom CTA & Decorative Wave:** Full-width Raspberry Pink `Notification Settings` pill button routing to `/parent/notification-settings`, backed by subtle `EntryBottomCornerWave`.

---

## 3. Reference vs. Actual Visual Comparison

| Area | Ref 29 Target | Actual (360×800 / 393×852 / 430×932) | Notes |
|---|---|---|---|
| Top Header & Logo | Back, logo, bell, overflow | Matches | Zero overlap at 360px |
| Title & Subtitle | Bell icon, `Notifications`, subtitle | Matches | Crisp hierarchy |
| 5 Category Filter Cards | All, Matches, Classes, Payments, Updates | Matches | Real counts derived from `item.type`; zero clipping |
| Pastel Card Backgrounds | Green, pink, yellow, purple, blue | Matches | Tinted by real notification type |
| Left Unread/Read Dots | Green (unread), grey (read) | Matches | Driven strictly by `item.isUnread` |
| Contextual Card Buttons | `Pay Now`, `View Report`, `Give Rating` | Honestly replaced | Uses real `Mark Read` + `Dismiss` + destination chevrons; no fake buttons |
| Bottom CTA & Wave | Large pink `Notification Settings` + wave | Matches | Navigates to `/parent/notification-settings` |

---

## 4. Screenshots & Environment Limitation

Captured screenshots (headless Flutter widget-test rendering, **not** Android emulator/device):

- `docs/visual-qa/phase-4c/29_notifications_360x800.png` (360×800)
- `docs/visual-qa/phase-4c/29_notifications_393x852.png` (393×852)
- `docs/visual-qa/phase-4c/29_notifications_430x932.png` (430×932)

> **Environment Limitation:** No Android emulator or physical device is connected (`flutter devices --machine` shows Windows, Chrome, Edge only). Screenshots are headless widget-test renders at mobile viewports, not Android device captures.

---

## 5. Preserved Backend & Security Behavior

- Preserves `parentNotificationsProvider` and `parentActionsControllerProvider` (`markNotificationRead`, `deleteNotification`).
- Respects `trg_notifications_guard` (`read_at`-only client updates).
- Zero hardcoded Ref 29 sample names (`Amit Kumar`), fees (`₹2,800`), fake counts, or fake action buttons (`Pay Now`, `View Report`, `Give Rating`).
- Preserves loading (`AppSkeletonList`), error (`AppErrorState` with retry), and empty states (`AppEmptyState`).

---

## 6. Validation Results

| Check | Command | Result |
|---|---|---|
| Format | `dart format lib/features/parent/presentation/parent_notifications_screen.dart test/phase_4c_notifications_qa_test.dart` | Clean |
| Static Analysis | `flutter analyze --fatal-infos` | `No issues found!` (exit 0) |
| Phase 4C QA & Screenshot Test | `flutter test -j 1 test/phase_4c_notifications_qa_test.dart` | `4/4 passed` (exit 0) |
| Milestone 3B Regression Test | `flutter test -j 1 test/milestone_3b_parent_test.dart` | `7/7 passed` (exit 0) |

---

## 7. Status

**Phase 4C complete and ready for review.**  
Working tree has NOT been committed or pushed. Stopped before Phase 4D as requested.
