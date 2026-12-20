# Home Tutorly — Phase 3H: Visual QA Report (8 New Parent Screens)

**Date:** 2026-12-20  
**Scope:** Actual rendered UI screenshot capture and direct visual inspection for all 8 newly implemented Parent screens across **`360×800`**, **`393×852`**, and **`430×932`** (24 PNGs total under `docs/visual-qa/phase-3h-8-screens/`).

---

## 1. Visual QA Matrix

| # | Screen | Screenshots (`docs/visual-qa/phase-3h-8-screens/`) | Result |
|---|--------|---------------------------------------------------|--------|
| 1 | Refer & Earn | `01_refer_and_earn_{360x800,393x852,430x932}.png` | **PASS** — clean cards, zero fake ₹100 rewards or codes |
| 2 | Referral History | `02_referral_history_{360x800,393x852,430x932}.png` | **PASS (after fix)** — white checkmark on selected `All` chip |
| 3 | About Home Tutorly | `03_about_home_tutorly_{360x800,393x852,430x932}.png` | **PASS (after fix)** — improved spacing around benefit rows |
| 4 | App Feedback | `04_app_feedback_{360x800,393x852,430x932}.png` | **PASS (after fix)** — white checkmark on selected chip, backticks removed |
| 5 | App Update | `05_app_update_{360x800,393x852,430x932}.png` | **PASS** — shows real `0.1.0 (Build 1)` and honest unavailable endpoint |
| 6 | Notification Settings | `06_notification_settings_{360x800,393x852,430x932}.png` | **PASS (after fix)** — crisp green `Always On` badge replaces muted disabled switch, backticks removed |
| 7 | Language Settings | `07_language_settings_{360x800,393x852,430x932}.png` | **PASS (with test-font note)** — English active, Hindi honestly marked unavailable |
| 8 | Security Settings | `08_security_settings_{360x800,393x852,430x932}.png` | **PASS (after fix)** — backticks & raw table name removed; zero fake 2FA/biometric toggles |

---

## 2. Defects Discovered & Fixed

1. **Selected `ChoiceChip` dark checkmark contrast** (`parent_referral_screens.dart`, `parent_info_feedback_screens.dart`): Dark navy checkmark appeared on Raspberry Pink selected chips (`All`, `Rate the App`). Added `checkmarkColor: Colors.white`.
2. **Literal markdown backticks in user-facing copy** (`parent_info_feedback_screens.dart`, `parent_preference_security_screens.dart`): Removed `` `app_feedback` ``, `` `notification_preferences` ``, and `` (`user_devices`) `` raw table names/backticks and replaced with plain user-facing descriptions.
3. **Misleading disabled toggle appearance for `Security-Critical Alerts`** (`parent_preference_security_screens.dart`): Disabled `SwitchListTile(value: true, onChanged: null)` rendered as a muted grey pill that visually resembled "OFF". Replaced with a clear green **`Always On`** `AppBadge`.
4. **Tight benefit-row divider spacing** (`parent_info_feedback_screens.dart`): Added vertical padding inside `_BenefitRow` on `About Home Tutorly`.

---

## 3. Remaining Visual Note

- **`Language Settings` Devanagari glyph rendering in headless tests:** The bundled `Plus Jakarta Sans` font lacks Devanagari glyphs, so `हिन्दी` renders as fallback bars inside the headless Flutter test renderer. Real Android, iOS, and browser runtimes fall back automatically to system Devanagari fonts (e.g. Noto Sans Devanagari).

---

## 4. Verification Results

- **Formatting:** `dart format` — 0 changes needed.
- **Static Analysis:** `flutter analyze --fatal-infos` on `apps/user_app` — **0 issues found**.
- **Automated Tests:** `test/phase_3h_8_missing_screens_test.dart` + `test/phase_3h_8_screens_visual_qa_test.dart` — **33 / 33 passed** (9 unit/RBAC/boundary tests + 24 screenshot captures with zero overflows/exceptions).
- **Re-inspected after fixes:** `02_referral_history_393x852.png`, `04_app_feedback_393x852.png`, `06_notification_settings_393x852.png`, `08_security_settings_393x852.png` — all confirmed fixed.
- **Untouched:** Frozen V1.6.3 specs, SQL migrations, RLS policies, Edge Functions, Admin App, and Production.

---

## 5. Status

**Visual QA complete and ready for review.** Changes are **not committed** yet per instructions.
