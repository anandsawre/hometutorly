# Home Tutorly — Phase 4A: Requirement Details Screen Redesign Report

**Date:** 2026-12-20  
**Target Screen:** Parent Requirement Details (`/parent/requirements/:reqId`)  
**Reference Image:** Ref 19 (`media_1797785516226_931eea40.jpg` — `19_Requirement_Details.webp`)  
**Branch / Base Commit:** `main` @ `02ea5a2` (uncommitted working-tree changes)

---

## 1. Files Modified / Created

| File | Action | Purpose |
|---|---|---|
| `apps/user_app/lib/features/parent/presentation/parent_requirement_detail_screen.dart` | Modified | Reference-based Ref 19 redesign using native Flutter widgets and existing providers |
| `apps/user_app/test/milestone_3b_parent_test.dart` | Modified | Updated assertions to match Ref 19 copy (`Pause Request`, overflow menu `All Requirements`) |
| `apps/user_app/test/phase_4a_requirement_details_qa_test.dart` | Created | Functional 4-tab & real-stats test + headless screenshot capture at 360×800, 393×852, 430×932 |
| `docs/visual-qa/phase-4a/19_requirement_details_360x800.png` | Created | Actual rendered screenshot (360×800) |
| `docs/visual-qa/phase-4a/19_requirement_details_393x852.png` | Created | Actual rendered screenshot (393×852, primary comparison viewport) |
| `docs/visual-qa/phase-4a/19_requirement_details_430x932.png` | Created | Actual rendered screenshot (430×932) |

No unrelated Parent screens, Admin App files, Supabase migrations, RLS policies, Edge Functions, or frozen V1.6.3 specifications were modified.

---

## 2. Design Changes Implemented (Ref 19 Alignment)

1. **Top Branded Navigation Header:** Reused `Phase2BrandAppBar` with back arrow, Home Tutorly logo, heart shortcut icon, and overflow menu (`All Requirements`).
2. **Screen Title & Subtitle:** Navy `Requirement Details` heading with `"Complete details and tutor activity for this request."` subtitle.
3. **Summary Card + 4-Column Statistics Strip:**
   - Pink-tinted books tile, requirement title (`Class 10 – Mathematics, Science` dynamically built from DB record), green/status dot pill (`Active`, `Matched`, `Paused`, `Closed`, `Draft`), location, schedule days, and preferred time slot.
   - Soft-pink 4-column stat strip with vertical dividers:
     - **Matched Tutors:** real count from `parentMatchesProvider` filtered by `m.requirementId == req.id`.
     - **New Messages:** honestly displayed as `'—'` (no per-requirement unread message count column/RPC in frozen V1.6.3 schema).
     - **Saved Tutors:** real session count from `savedTutorIdsProvider.length`.
     - **Total Views:** honestly displayed as `'—'` (no per-requirement `view_count` column/RPC in frozen V1.6.3 schema).
4. **4-Tab Pill Navigation:** `Details`, `Matched Tutors (N)`, `Messages`, `Activity` inside a rounded light-slate pill bar with Raspberry Pink `#E30B5D` active pill. Uses responsive `Flexible` + `FittedBox(fit: BoxFit.scaleDown)` so all four tabs remain unclipped on 360px, 393px, and 430px viewports.
5. **Requirement Information Card:**
   - Header with receipt icon, `Requirement Information` title, and outlined `Edit` pill button (hidden when `closed`).
   - 9 rows matching Ref 19: `Class & Subjects`, `Location & Area`, `Schedule`, `Preferred Time`, `Frequency`, `Expected Fee`, `Tuition Type`, `Preferred Tutor`, `Additional Note`.
   - Soft-pink side-by-side footer strip displaying `Posted On` and `Last Updated` separated by a vertical divider.
6. **Bottom Action Buttons & Decorative Wave:**
   - Two full-width pill CTAs (`Pause Request` outlined / `Mark as Closed` filled Raspberry Pink for open/matched; existing authorized states preserved for draft/paused/closed).
   - Decorative bottom pink wave reusing `EntryBottomCornerWave`.

---

## 3. Reference vs. Actual Visual Comparison

| Area | Ref 19 Target | Actual (393×852 / 360×800 / 430×932) | Notes |
|---|---|---|---|
| Header & Logo | Back, logo, heart, overflow | Matches | Reused `Phase2BrandAppBar` |
| Summary Card & 4-Stat Strip | Icon tile, title, status pill, 4 stats | Matches | Uses real data / `'—'` instead of fake `12 / 3 / 4 / 86` |
| 4-Tab Pill Bar | Details / Matched Tutors / Messages / Activity | Matches | All 4 tabs fit unclipped at 360px, 393px, and 430px after fix |
| Requirement Info Card | 9 rows + Edit pill + footer dates | Matches | Side-by-side `Posted On` / `Last Updated` footer fixed |
| Bottom Action CTAs | Pause Request / Mark as Closed | Matches | Fully visible at 430×932; partially peeking above fold at 393×852 (scrolls cleanly) |
| Pink Bottom Wave | Subtle bottom corner wave | Matches | Reused `EntryBottomCornerWave` |

### Visual Defects Found & Fixed During QA Pass
1. **Tab bar clipping (360×800 & 393×852):** Initial horizontal scroll row clipped `Activity` to `A` (360px) and `Activit` (393px). **Fixed** by switching `_FourTabBar` to a proportional `Row` with `Flexible` + `FittedBox(fit: BoxFit.scaleDown)`.
2. **Wrapped date footer strip:** `Posted On` and `Last Updated` stacked vertically on 360px/393px/430px. **Fixed** with a single `Row`, subtle vertical divider (`#F3CEDD`), and `FittedBox(fit: BoxFit.scaleDown)`.
3. **Vertical rhythm:** Tightened `_InfoRow` vertical padding (`9 → 7`) and stat strip padding so more of the card and bottom buttons sit in view on compact mobile heights.

---

## 4. Screenshots & Environment Limitation

Captured screenshots (headless Flutter widget-test rendering, **not** Android emulator/device):

- `docs/visual-qa/phase-4a/19_requirement_details_360x800.png` (360×800)
- `docs/visual-qa/phase-4a/19_requirement_details_393x852.png` (393×852)
- `docs/visual-qa/phase-4a/19_requirement_details_430x932.png` (430×932)

> **Environment Limitation:** `flutter devices --machine` reports only Windows, Chrome, and Edge — no Android emulator or physical Android device is connected in this environment. These PNGs verify exact Flutter layout rendering at mobile viewports, not native Android status-bar/font-fallback behavior.

---

## 5. Preserved Behavior & Honest Backend Boundaries

- Route `/parent/requirements/:reqId`, Parent RBAC, and existing `parentRequirementDetailProvider` / `parentMatchesProvider` / `savedTutorIdsProvider` preserved.
- Authorized status transitions preserved: `draft → open`, `open/matched → paused`, `paused → open`, `→ closed`, and draft deletion dialog.
- No fake tutors, messages, views, counts, or dates introduced.
- Unavailable backend metrics (`New Messages` per requirement, `Total Views` per requirement) honestly display `'—'`.
- C-02 pending decisions respected; no contact information exposed without authorized unlock.

---

## 6. Validation Results

| Check | Command | Result |
|---|---|---|
| Format | `dart format lib/features/parent/presentation/parent_requirement_detail_screen.dart` | `0 changed` |
| Static Analysis | `flutter analyze --fatal-infos` | `No issues found!` (exit 0) |
| Phase 4A QA & Screenshot Test | `flutter test -j 1 test/phase_4a_requirement_details_qa_test.dart` | `4/4 passed` (exit 0) |
| Milestone 3B Regression Test | `flutter test -j 1 test/milestone_3b_parent_test.dart` | `7/7 passed` (exit 0) |

---

## 7. Status

**Phase 4A complete and ready for review.**  
Working tree has NOT been committed or pushed. Stopped before Phase 4B as requested.
