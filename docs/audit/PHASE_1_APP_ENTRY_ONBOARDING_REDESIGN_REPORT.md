# Home Tutorly — Phase 1: Premium App Entry & Onboarding Redesign Report

**Date:** 2026-12-20  
**Repository:** `F:\Home Tutorly`  
**Scope:** Entry & onboarding screens only (`Splash`, `Onboarding 1`, `Onboarding 2`, `Account Role Selection`)

---

## 1. Executive Summary

Implemented the **Phase 1 visual redesign** of Home Tutorly's 4-screen app entry flow faithfully following the four supplied reference designs, using the existing Flutter + Riverpod + GoRouter + `hometutorly_design_system` architecture, bundled `Plus Jakarta Sans` typography, scalable vector `CustomPainter` brand logo/waves/shield graphics, and three bespoke locally bundled studio photographs.

- **Stopped strictly at Phase 1 boundary:** Login, Registration, Payments, and Dashboard screens were NOT modified.
- **Zero backend/schema changes:** No Supabase migrations, RLS policies, Edge Functions, frozen specifications, or Production settings were touched.
- **Authenticated RBAC preserved:** The authenticated dual-role switcher (`RoleSelectionScreen` at `/select-role`) remains intact and untouched.

---

## 2. Files Created & Modified

### Created
- `apps/user_app/assets/images/parent_child_studying.jpg` (488 KB, 4:3 lifestyle photo)
- `apps/user_app/assets/images/mother_daughter_laptop.jpg` (449 KB, 4:3 lifestyle photo)
- `apps/user_app/assets/images/female_teacher_books.png` (1.38 MB, 1:1 transparent-background cutout)
- `apps/user_app/lib/features/authentication/presentation/widgets/home_tutorly_entry_components.dart` — scalable vector `HomeTutorlyLogoMark`, `HomeTutorlyLogoLockup` (`.stacked` / `.horizontal`), `HomeTutorlySwooshUnderline`, `EntryTopWaveBackdrop`, `EntryBottomCornerWave`, `SplashBottomWaveContainer`, `OrganicBlobShape`, `SafetyShieldBadge`, `OnboardingPageDots`, `EntryPillButton`, `EntryFeatureColumn`, `EntryVerticalDivider`, `PhotoBottomFadeMask`
- `apps/user_app/lib/features/authentication/presentation/onboarding_screen.dart` — swipeable 2-page Onboarding (`Find the Best Home Tutor` & `Safe & Trusted Learning at Home`)
- `apps/user_app/test/phase_1_entry_onboarding_test.dart` — functional navigation + multi-viewport screenshot capture suite (`360×800`, `393×852`, `430×932`)
- `docs/visual-qa/phase-1/` — **12 rendered PNG screenshots** (4 screens × 3 Android viewports)

### Modified
- `packages/hometutorly_design_system/lib/src/colors/app_colors.dart` — added non-breaking tokens: `navy` (`#102747`), `softGrey` (`#F6F7FA`), `teacherAccent` (`#6D28D9`), `teacherSurface` (`#F2ECFE`), `indicatorInactive` (`#D7DCE6`)
- `apps/user_app/pubspec.yaml` — registered `assets/images/`
- `apps/user_app/lib/features/authentication/presentation/splash_screen.dart` — Screen 1 (`Splash / Brand Intro`)
- `apps/user_app/lib/features/authentication/presentation/welcome_screen.dart` — Screen 4 (`Account Role Selection — Parent or Teacher`)
- `apps/user_app/lib/app/router/user_router.dart` — added `UserRoutePaths.onboardingIntro` (`/onboarding-intro`), `onboardingIntroCompletedProvider`, `userInitialRouteProvider` (defaults to `UserRoutePaths.splash`), keeping all auth/RBAC guards unchanged
- `apps/user_app/test/milestone_3a_auth_nav_test.dart`, `apps/user_app/test/role_provisioning_test.dart`, `apps/user_app/test/widget_test.dart` — aligned existing sign-in-centric tests using `userInitialRouteProvider` overrides and updated Splash/Welcome text assertions

---

## 3. Navigation Flow

1. **App Launch (`/splash`):** Hydrates active Supabase session (`currentAppUserProvider.notifier.refresh()`).
   - **Authenticated user** -> automatically redirected by `resolveUserAppRedirect` to `/parent`, `/teacher`, `/select-role`, `/onboarding`, or `/account-blocked`.
   - **Unauthenticated user (first launch)** -> transitions smoothly (`1600ms`, or immediately on tap) to `/onboarding-intro`.
   - **Unauthenticated user (returning after onboarding completion/skip)** -> transitions directly to `/sign-in`.
2. **Onboarding 1 (`/onboarding-intro`, page 0):** Swipe left or tap **`Next →`** -> Onboarding 2; tap **`Skip`** -> `/welcome` (sets `onboardingIntroCompletedProvider = true`).
3. **Onboarding 2 (`/onboarding-intro`, page 1):** Tap **`Back`** -> Onboarding 1; tap **`Next →`** or **`Skip`** -> `/welcome`.
4. **Account Role Selection (`/welcome`):** Parent selected by default; tapping Parent or Teacher toggles Raspberry Pink border + checkmark indicator. Tapping **`Continue →`** passes the selected role directly into existing registration (`/register?role=parent|teacher`). Subtle **`Already have an account? Sign In`** link routes to `/sign-in`.

---

## 4. Visual QA & Screenshot Paths (`docs/visual-qa/phase-1/`)

All 12 screenshots were rendered with bundled `Plus Jakarta Sans`, Flutter SDK `MaterialIcons-Regular.otf`, and the three real bundled image assets, with zero overflows or exceptions:

- `01_splash_360x800.png`, `01_splash_393x852.png`, `01_splash_430x932.png`
- `02_onboarding_1_360x800.png`, `02_onboarding_1_393x852.png`, `02_onboarding_1_430x932.png`
- `03_onboarding_2_360x800.png`, `03_onboarding_2_393x852.png`, `03_onboarding_2_430x932.png`
- `04_role_selection_360x800.png`, `04_role_selection_393x852.png`, `04_role_selection_430x932.png`

**Refinements applied after direct screenshot inspection:**
- Smoothed top and bottom decorative wave paths (removed subtle sharp top apex and bottom-center vertical step).
- Increased photo-to-screen vertical ratio on Splash and Onboarding 1–2 to remove excessive middle whitespace and match Reference Images 1–3.
- Repositioned `SafetyShieldBadge` to float naturally beside the daughter's laptop.
- Zoomed/re-anchored Parent card photo (`scale: 1.24`, `Alignment(-0.08, 0.58)`) for warm tight framing matching Reference Image 4.

---

## 5. Verification Results

| Check | Command | Result |
| --- | --- | --- |
| **Formatting** | `dart format --output=none --set-exit-if-changed .` | **170 files (0 changed)** |
| **Design System Analysis** | `flutter analyze --fatal-infos` (`packages/hometutorly_design_system`) | **0 issues** |
| **Design System Tests** | `flutter test --no-pub` (`packages/hometutorly_design_system`) | **10 / 10 passed** |
| **User App Analysis** | `flutter analyze --fatal-infos` (`apps/user_app`) | **0 issues** |
| **Phase 1 + Auth Tests** | `flutter test --no-pub test/phase_1_entry_onboarding_test.dart test/milestone_3a_auth_nav_test.dart test/role_provisioning_test.dart test/widget_test.dart` | **43 / 43 passed** |

---

## 6. Remaining Limitations

- **Session-scoped onboarding flag:** `onboardingIntroCompletedProvider` tracks first-launch completion in memory for the current session; persisting across cold app restarts (`SharedPreferences` / local storage) can be added cleanly in a follow-up without changing UI or backend auth rules.
- **Native device verification:** Tested via headless Flutter rendering at `360×800`, `393×852`, and `430×932`; live Android emulator/device testing is recommended to confirm system status/gesture bar insets and swipe feel.
- **Next milestone paused:** Login, Registration, Payment, and Dashboard redesigns have NOT been started and await your review and approval of Phase 1.
