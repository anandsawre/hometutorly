# Home Tutorly — Phase 2: Premium Parent Authentication & Payment UI Report

**Date:** 2026-12-20  
**Scope:** Native Flutter redesign of the 4 Phase 2 screens matching Reference Images 05–08 while strictly preserving frozen V1.6.3 auth, RBAC, and payment rules.

---

## 1. Screens Implemented

| # | Screen | Reference | Route | File |
|---|--------|-----------|-------|------|
| 1 | Parent Login (`Welcome Back!`) | Ref 05 | `/sign-in` | `apps/user_app/lib/features/authentication/presentation/sign_in_screen.dart` |
| 2 | Create Parent Account | Ref 06 | `/register` | `apps/user_app/lib/features/authentication/presentation/register_screen.dart` |
| 3 | Secure Checkout | Ref 07 | `/parent/payment` | `apps/user_app/lib/features/parent/presentation/parent_payment_screen.dart` |
| 4 | Payment Successful | Ref 08 | `/parent/payment/success` | `apps/user_app/lib/features/parent/presentation/payment_success_screen.dart` |

### Shared Components Created / Updated
- `apps/user_app/lib/features/authentication/presentation/widgets/phase_2_auth_payment_components.dart`
  - `Phase2BrandAppBar`: Raspberry Pink back arrow + centered `HomeTutorlyLogoLockup.horizontal`
  - `Phase2InputField`: Rounded icon-prefixed `TextFormField` with `#E30B5D` icons, inline `+91 ` prefix support, and password visibility toggle
  - `CheckoutSecurityIllustration`: Vector wallet + cards + padlock shield matching Ref 07
  - `PaymentSuccessSeal`: Vector green scalloped checkmark seal + confetti ticks matching Ref 08
- `apps/user_app/lib/features/authentication/presentation/widgets/home_tutorly_entry_components.dart`
  - Fixed horizontal overflow in `EntryPillButton` on narrow mobile screens using `FittedBox(fit: BoxFit.scaleDown)` and `maxLines: 1`.
- `apps/user_app/lib/app/router/user_router.dart`
  - Added `UserRoutePaths.parentPayment` (`/parent/payment`) and `UserRoutePaths.parentPaymentSuccess` (`/parent/payment/success`), both strictly guarded under Parent RBAC.

---

## 2. Security & Business Rule Preservation

- **No Google Sign-In button:** Omitted on both Login and Create Account screens because Google OAuth is not configured in `hometutorly_auth`.
- **Zero hardcoded ₹49 fee:** `ParentPaymentScreen` never hardcodes ₹49 or invents a Parent registration/posting fee. Parent registration and posting tuition requirements remain **FREE**. When no server-created `PaymentOrderSummary` is provided, it fails closed with a clear `"Registration & Posting are Free — No Payment Required"` notice. When an authoritative server order is provided, it formats the server-supplied `amountMinor` via `formatInrFromMinorUnits`.
- **Strict backend verification gate on Payment Success:** `PaymentSuccessScreen` displays `"Payment Successful!"` and real transaction details (`Purpose`, `Amount Paid`, `Payment ID`, `Date & Time`) **only** when supplied a `VerifiedPaymentRecord` with `status == PaymentOrderStatus.captured`, non-empty `paymentId`, and `amountMinor > 0`. Missing, pending, failed, or cancelled records render truthful non-success states with zero fabricated IDs or timestamps.
- **No backend/frozen spec changes:** Frozen V1.6.3 docs, SQL migrations (`0001`–`0007`), RLS policies, Edge Functions, and Production config (`eqnktgxxkgdufklpgbth`) remain completely untouched.

---

## 3. Verification Results

- **Formatting:** `dart format` run cleanly across all modified/new Phase 2 files.
- **Static Analysis:** `flutter analyze --fatal-infos` on `apps/user_app` — **0 issues found**.
- **Automated Tests:**
  - `test/phase_2_auth_payment_test.dart`, `test/milestone_3a_auth_nav_test.dart`, `test/role_provisioning_test.dart`, `test/widget_test.dart`: **45 / 45 passed**.
  - Re-run after `PaymentSuccessScreen` vertical-spacing polish: `test/phase_2_auth_payment_test.dart` **18 / 18 passed**.
- **Visual QA Screenshots:** Captured and inspected under `docs/visual-qa/phase-2/` across `360×800`, `393×852`, and `430×932` (12 PNGs total):
  - `01_parent_login_{360x800,393x852,430x932}.png`
  - `02_create_parent_account_{360x800,393x852,430x932}.png`
  - `03_parent_payment_free_{360x800,393x852,430x932}.png`
  - `04_payment_success_verified_{360x800,393x852,430x932}.png`

---

## 4. Visual Inspection Notes & Polish Applied

- `SignInScreen`, `RegisterScreen`, `ParentPaymentScreen`, and `PaymentSuccessScreen` rendered crisply at `393×852` with zero clipping or overflow.
- On `360×800`, `SignInScreen` fit cleanly above the fold. On `PaymentSuccessScreen @ 360×800`, the secondary `Explore Tutors` button was slightly clipped by the bottom edge; tightened `PaymentSuccessSeal` (`size: 92`) and vertical spacing so both CTAs fit cleanly.

---

## 5. Status

**Ready for review.** Changes are **not committed** yet per instructions.
