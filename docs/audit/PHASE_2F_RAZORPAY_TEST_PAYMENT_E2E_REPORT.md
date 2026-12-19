# Home Tutorly — Phase 2F Razorpay Test Payment & Flutter Integration Report

> **Implementation Status:** **FLUTTER TEACHER CONTACT UNLOCK FLOW IMPLEMENTED & LOCALLY VERIFIED (`56 / 56` Monorepo Tests Passed, `0` Analyzer Issues) — LIVE RAZORPAY TEST CHECKOUT PENDING PREREQUISITES**  
> **Target Development Project:** `https://dibsufmhzoodhzmrkixu.supabase.co` (`dibsufmhzoodhzmrkixu`, PG `17.12`, `5 / 5` Edge Functions `ACTIVE`)  
> **Other Projects:** `eqnktgxxkgdufklpgbth` **untouched / zero access**.  
> **Scope Boundaries Maintained:** `0` DB migrations modified, `0` frozen `*V1.6.3*.md` specs modified, `0` database resets, `0` synthetic Dev accounts or pricing rows silently injected, `0` secrets committed or placed in Flutter code, `0` automatic refunds (`C-01`–`C-08` preserved fail-closed).

---

## 1. Flutter Files Created & Modified

### Dependencies & Shared API Facade
- **Modified** [apps/user_app/pubspec.yaml](file:///f:/Home%20Tutorly/apps/user_app/pubspec.yaml) & [pubspec.lock](file:///f:/Home%20Tutorly/pubspec.lock): Added `razorpay_flutter: ^1.4.7` (`resolved 1.4.7`, transitive `eventify: 1.0.1`).
- **Modified** [packages/hometutorly_api/lib/hometutorly_api.dart](file:///f:/Home%20Tutorly/packages/hometutorly_api/lib/hometutorly_api.dart): Re-exported `FunctionException`, `FunctionResponse`, and `PostgrestException` from `supabase_flutter` for clean monorepo error handling.

### Teacher Contact Unlock Domain, Data, Orchestration & UI
- **Created** [teacher_unlock_models.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/domain/teacher_unlock_models.dart):
  - `PaymentOrderStatus` (`created`, `pending`, `authorized`, `captured`, `failed`, `refunded`, `partially_refunded`)
  - `PaymentOrderSummary`, `PaymentVerificationResult`, `UnlockedParentContact`, `TeacherMatchSummary`, `TeacherUnlockOverview`, `PaymentApiException`
  - `formatInrFromMinorUnits(int amountMinor)` (formats backend-returned paise only; zero client price math)
- **Created** [idempotency_key_generator.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/data/idempotency_key_generator.dart): Cryptographically random RFC 4122 v4 UUID helper (`Random.secure()`).
- **Created** [razorpay_checkout_service.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/data/razorpay_checkout_service.dart):
  - Sealed `CheckoutOutcome` (`CheckoutSuccess`, `CheckoutCancelled`, `CheckoutFailure`, `CheckoutExternalWallet`)
  - `FlutterRazorpayCheckoutService` wrapping `Razorpay` from `razorpay_flutter: ^1.4.7`, guarded on Android/iOS (`!kIsWeb && (Android || iOS)`), validating non-empty callback payloads, catching `MissingPluginException` / `PlatformException`, preventing re-entrant launches, and clearing listeners cleanly on completion. Uses server-supplied public `key_id` only.
- **Created** [teacher_unlock_repository.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/data/teacher_unlock_repository.dart):
  - `TeacherUnlockRepository`, fail-closed `UninitializedTeacherUnlockRepository`, and `SupabaseTeacherUnlockRepository`:
    - `loadTeacherUnlockOverview()` (`teacher_profiles`, `matches` scoped by `teacher_id`, optional RLS-visible `tuition_requirements` + `tuition_subjects`, `payment_orders` scoped by `user_id`, `teacher_unlocks`)
    - `loadMatchSummary(matchId)`
    - `createPaymentOrder(matchId, clientIdempotencyKey)` invoking `create-payment-order` (`purpose: 'contact_unlock'`, no amount/currency overrides)
    - `verifyPayment(orderId, ...)` invoking `verify-payment` with timeout handling (`NETWORK_TIMEOUT`)
    - `isContactUnlocked(matchId)` & `getUnlockedParentContact(matchId)` RPC wrappers (`public.is_contact_unlocked`, `public.get_unlocked_parent_contact`)
- **Created** [teacher_unlock_controller.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/application/teacher_unlock_controller.dart):
  - `TeacherUnlockController` (`AutoDisposeFamilyNotifier<TeacherUnlockState, String>`) using `ref.keepAlive()` during async network/checkout flights:
    - Enforces active account (`AccountStatus.active`), active Teacher role (`activeUserRole != UserRole.parent`), teacher `verification_status == approved`, and match ownership (`match.teacherId == user.id`)
    - Double-tap concurrency guard (`state.isBusy`)
    - Automatic key rotation & 1-shot retry on `ORDER_EXPIRED_OR_FAILED`
    - Reconciles `ALREADY_UNLOCKED`, `NETWORK_TIMEOUT`, delayed webhooks (`pendingReconciliation`), and `late_capture_manual_review` / `second_charge_manual_review` (`manualReviewRequired`, contact strictly withheld)
- **Created** [teacher_matches_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/presentation/teacher_matches_screen.dart) & [teacher_match_unlock_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/presentation/teacher_match_unlock_screen.dart): Displays verification state, match summaries, authoritative server order fee (`₹...`), Pay/Verify actions, manual-review hold card, and verified unlocked Parent contact card (`parent_full_name`, `parent_phone`, `city`, `state` only).
- **Modified** [teacher_home_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/presentation/teacher_home_screen.dart) & [user_router.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/app/router/user_router.dart): Wired `/teacher/matches` and `/teacher/matches/:matchId` under Teacher-only `GoRouter` protection (Parent active role stays isolated under `/parent`).

### Flutter Tests Created
- **Created** [teacher_unlock_payment_test.dart](file:///f:/Home%20Tutorly/apps/user_app/test/teacher_unlock_payment_test.dart): 15 unit/contract/controller/concurrency/router tests.
- **Created** [teacher_unlock_widget_test.dart](file:///f:/Home%20Tutorly/apps/user_app/test/teacher_unlock_widget_test.dart): 2 multi-step widget tests covering verification warning, pre-unlock privacy, server price display, and verified unlock transition.

---

## 2. Razorpay SDK & Payment Flow Alignment

- **SDK Package & Resolved Version:** `razorpay_flutter: ^1.4.7` (`1.4.7` locked in [pubspec.lock](file:///f:/Home%20Tutorly/pubspec.lock); Android library declares `minSdkVersion 19`, compatible with [apps/user_app/android/app/build.gradle.kts](file:///f:/Home%20Tutorly/apps/user_app/android/app/build.gradle.kts) `flutter.minSdkVersion`).
- **Edge Function Parity (`dibsufmhzoodhzmrkixu`):**
  - `create-payment-order`: receives only `{ match_id, client_idempotency_key, purpose: 'contact_unlock' }`; returns server `amount_minor`, `currency`, `gateway_order_id`, `expires_at`, and public `key_id`.
  - `verify-payment`: receives `{ order_id, gateway_order_id?, gateway_payment_id?, gateway_signature? }`; reconciles strictly against Razorpay API and PostgreSQL capture RPC before returning `{ unlocked: true }`.
  - `get_unlocked_parent_contact(p_match_id)`: invoked **only** after `verify-payment` or `is_contact_unlocked` confirms backend unlock.

---

## 3. Verification Results (Observed Tool Outputs Only)

### A. Code Formatting, Static Analysis & Security Scan (Passed)
- `dart format --output=none --set-exit-if-changed .`: **95 files checked, 0 formatting differences (`EXIT 0`)**.
- `melos run analyze` (`flutter analyze --fatal-infos` across all **9** workspace packages): **No issues found (`SUCCESS`)**.
- Client Secret Scan across `apps/**/*.dart` and `packages/**/*.dart` (`RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`): **0 matches (`CLIENT_SECRET_SCAN=CLEAN`)**.

### B. Automated Simulated / Unit / Widget Tests (Passed)
- `melos run test` (`flutter test` across all **6** tested workspace packages): **All tests passed (`EXIT 0`)**:
  - `apps/user_app`: **+25: All tests passed!** (`15` tests in `teacher_unlock_payment_test.dart`, `2` widget flows in `teacher_unlock_widget_test.dart` [+ framework sub-counts = `+20` combined across the two new files], and `widget_test.dart` bringing total to `+25`)
  - `apps/admin_app`: **+6: All tests passed!**
  - `packages/hometutorly_models`: **+12: All tests passed!**
  - `packages/hometutorly_design_system`: **+8: All tests passed!**
  - `packages/hometutorly_core`: **+3: All tests passed!**
  - `packages/hometutorly_auth`: **+2: All tests passed!**
- Failure & Concurrency Scenarios Covered in Simulated Controller/SDK Tests (`teacher_unlock_payment_test.dart`):
  - Checkout cancellation (`PAYMENT_CANCELLED`) retains order and keeps contact locked.
  - Invalid/incomplete Razorpay callback & tampered signature (`400 INVALID_PAYMENT_SIGNATURE`) fail cleanly without unlock.
  - Network timeout (`504 NETWORK_TIMEOUT`) preserves `client_idempotency_key` / enters `pendingReconciliation`.
  - Delayed webhook + frontend disconnect recover cleanly via `verifyAndRefreshStatus()` + `isContactUnlocked`.
  - Double-tap concurrency suppresses duplicate `create-payment-order` and `openCheckout` launches.
  - Multi-session `409 ALREADY_UNLOCKED` reconciles cleanly via `getUnlockedParentContact`.
  - Expired/failed order rotates UUIDv4 `client_idempotency_key` cleanly on `409 ORDER_EXPIRED_OR_FAILED`.
  - `late_capture_manual_review` transitions to `manualReviewRequired` and withholds Parent contact.
  - Unapproved teacher, wrong match teacher, suspended account, and active-Parent router access fail closed.

### C. Edge Function Type Check, Tests & Live HTTPS Health Check on `dibsufmhzoodhzmrkixu` (Passed)
- Inside `supabase/functions/`:
  - `deno task check`: **EXIT 0 (`0` type errors)**.
  - `RUN_LIVE_DEV_INTEGRATION=true deno test --allow-env --allow-net tests/`: **ok | 30 passed | 0 failed (`2s`)**, including live HTTP Storage boundary check against `dibsufmhzoodhzmrkixu`.
  - `GET https://dibsufmhzoodhzmrkixu.supabase.co/functions/v1/health-check`: **`HTTP 200`** (`{"status":"ok","service":"hometutorly-edge-functions",...}`).

### D. Actual Live Mobile Razorpay Checkout, Webhook Delivery & Live DB Unlock Verification
| Verification Gate | Status | Details |
|---|---|---|
| Actual `razorpay_flutter` Native Test Mode Checkout | **NOT RUN (Blocked by Prerequisites)** | Zero Android SDK/AVD/iOS device available (`windows`, `chrome`, `edge` only in `flutter devices`), zero Dev test users, and `contact_unlock_pricing` unseeded |
| Actual Razorpay Dashboard Webhook Event Delivery (`payment.captured`, `order.paid`, `payment.failed`, `refund.*`) | **NOT RUN (Blocked by Prerequisites)** | Dependent on real Test Mode checkout order execution; unverified live events are **not** fabricated |
| Live DB Post-Payment `payment_orders` / `payment_transactions` / `teacher_unlocks` Check | **NOT RUN (Baseline Verified Empty)** | Read-only SQL check confirms `dibsufmhzoodhzmrkixu` remains clean with `0` payment/unlock/user rows |

---

## 4. Observed Prerequisites Required Before Live Test Mode Checkout on `dibsufmhzoodhzmrkixu`

Direct read-only SQL verification (`supabase db query --linked` against verified ref `dibsufmhzoodhzmrkixu`, immediately unlinked cleanly afterward) established the current live Development state:

- `auth_users = 0`, `profiles = 0`, `parent_profiles = 0`, `teacher_profiles = 0`, `approved_teachers = 0`
- `tuition_requirements = 0`, `matches = 0`, `unlock_eligible_matches = 0`
- `payment_orders = 0`, `teacher_unlocks = 0`
- `system_settings['contact_unlock_pricing'] = null` (`system_settings['refund_policy'] = null`, `C-01` fail-closed)

Meanwhile `flutter doctor` & `flutter emulators` established locally:
- Android toolchain `[X]`: `Unable to locate Android SDK`, `0` Android AVD emulator images, `0` connected Android/iOS physical devices.

### Exact User Actions / Authorizations Needed to Execute Live Test Mode E2E
1. **Authorize & Seed Synthetic Development Fixtures on `dibsufmhzoodhzmrkixu` (Dev Only):**
   - Create synthetic test Parent & approved Teacher accounts (`auth.users` + `profiles` + `user_roles` + `parent_profiles`/`parent_addresses` + `teacher_profiles` with `verification_status = 'approved'`).
   - Create a synthetic `open` `tuition_requirements` row and an unlock-eligible `matches` row (`parent_interested` or `teacher_accepted`).
   - Confirm test pricing JSON to seed into `public.system_settings['contact_unlock_pricing']` (e.g., `{"amount_minor": 19900, "currency": "INR"}`). *(Per prompt boundary rules, existing records/business settings were not silently invented.)*
2. **Connect an Android Emulator or Physical Android/iOS Device (`flutter devices`):**
   - Set up Android SDK + emulator (or plug in an Android phone via USB debugging) so `razorpay_flutter: 1.4.7` runs native Standard Checkout against Test Mode credentials.
3. **Interactive Razorpay Test Mode Checkout & Live Webhook Verification:**
   - Sign in as the synthetic approved Teacher in `apps/user_app` launched with `--dart-define-from-file=.env.development.json`.
   - Complete official Razorpay Test Mode payment (`success`, `failure`, and `refund` test triggers if desired) and verify live Supabase logs + `payment_webhooks` / `payment_orders` / `payment_transactions` / `teacher_unlocks` rows + replay idempotency on `dibsufmhzoodhzmrkixu`.

---

## 5. Production Readiness & Security Summary

- **Security Controls Implemented & Verified in Flutter Code/Tests:**
  - Zero Razorpay `key_secret` or `webhook_secret` in Flutter/Dart codebase.
  - Zero client-supplied `amount`, `currency`, `status`, or `user_id` sent to `create-payment-order`.
  - Contact unlock state never toggled locally on SDK success callback; requires `verify-payment` -> `unlocked == true` -> `public.get_unlocked_parent_contact(p_match_id)`.
  - Fail-closed behavior maintained for unapproved teachers, suspended accounts, non-owning teachers, active `Parent` role sessions, `late_capture_manual_review`, `C-01` refunds, and unsupported desktop/web runtimes.
- **Production Readiness:** **NOT READY FOR PRODUCTION** — live mobile Test Mode checkout & live Razorpay Dashboard webhook delivery remain pending the prerequisites above, and `C-01`–`C-08` remain pending business owner approval.

**Stopped after Flutter implementation, monorepo static/unit/widget verification, live Dev DB/Edge precondition inspection, and report generation. Waiting for your explicit instruction and prerequisite setup to run live Test Mode checkout.**
