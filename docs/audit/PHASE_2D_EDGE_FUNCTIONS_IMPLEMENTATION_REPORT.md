# Home Tutorly — Phase 2D Edge Functions & Payment Backend Implementation Report

> **Status:** **Code Authored & Static-Audited — NOT Deployed Remotely (`0` Deployed Functions) & Deno Runtime Tests Blocked (Deno Not Installed Locally)**  
> **Target Development Project:** `dibsufmhzoodhzmrkixu` (`https://dibsufmhzoodhzmrkixu.supabase.co`, PG `17.12`; **zero** remote deployments run in this phase)  
> **Other Projects:** `eqnktgxxkgdufklpgbth` **untouched / zero access**.  
> **Boundary Integrity:** `0` migrations changed (`MIGRATIONS_TOUCHED: 0`), `0` pgTAP tests changed (`PGTAP_TESTS_TOUCHED: 0`), `0` frozen `*V1.6.3*.md` specs modified (`FROZEN_V163_TOUCHED: 0`), `0` hardcoded secrets (`SECRET_LITERAL_HITS: 0`), `0` placeholder/TODO markers (`TODO_HITS: 0`).

---

## 1. Files Created and Modified

### Modified (`1` File)
- [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml): Configured `[functions.health-check]` (`verify_jwt = false`), `[functions.create-payment-order]` (`verify_jwt = true`), `[functions.razorpay-webhook]` (`verify_jwt = false` — HMAC-authenticated), `[functions.verify-payment]` (`verify_jwt = true`), and `[functions.process-refund]` (`verify_jwt = true`).

### Created (`25` New Files — `23` New `.ts` Files + `deno.json` + Report; `24` `.ts` Files Total Under `supabase/functions/`)

| Category | File | Purpose |
|---|---|---|
| Deno Config | [deno.json](file:///f:/Home%20Tutorly/supabase/functions/deno.json) | Strict TypeScript flags (`strict`, `noImplicitAny`, `strictNullChecks`, `noUnusedLocals`), JSR imports (`@supabase/supabase-js`, `@std/assert`), and `check`/`test` tasks. |
| Shared | [_shared/types.ts](file:///f:/Home%20Tutorly/supabase/functions/_shared/types.ts) | Strict TypeScript domain & row types aligned 1:1 with `0001`–`0006` PostgreSQL enums & tables. |
| Shared | [_shared/env.ts](file:///f:/Home%20Tutorly/supabase/functions/_shared/env.ts) | Explicit runtime env var validation (`loadSupabaseEnv`, `loadRazorpayApiEnv`, `loadRazorpayWebhookEnv`). |
| Shared | [_shared/logger.ts](file:///f:/Home%20Tutorly/supabase/functions/_shared/logger.ts) | Structured JSON logger auto-redacting `secret`, `token`, `signature`, `password`, `phone`, `email`, `address` fields. |
| Shared | [_shared/http.ts](file:///f:/Home%20Tutorly/supabase/functions/_shared/http.ts) | CORS headers, `no-store` JSON error/success responses, UUID validation, positive safe-int check, Bearer extraction. |
| Shared | [_shared/razorpay.ts](file:///f:/Home%20Tutorly/supabase/functions/_shared/razorpay.ts) | Constant-time raw-byte webhook HMAC-SHA256 verification, checkout signature verification, `HttpRazorpayClient` (`AbortController` timeouts + idempotent `GET` retries, non-retried mutating `POST`s). |
| Shared | [_shared/supabase.ts](file:///f:/Home%20Tutorly/supabase/functions/_shared/supabase.ts) | `PaymentBackendRepository` interface + `service_role` Supabase client implementation & user JWT verifier (`auth.getUser`). |
| Shared | [_shared/auth.ts](file:///f:/Home%20Tutorly/supabase/functions/_shared/auth.ts) | `authenticateUser`, `requireActiveProfile`, `requireApprovedTeacher`, `requireAdminPermission`. |
| Edge Fn #1 | [create-payment-order/handler.ts](file:///f:/Home%20Tutorly/supabase/functions/create-payment-order/handler.ts), [index.ts](file:///f:/Home%20Tutorly/supabase/functions/create-payment-order/index.ts) | Authenticated approved-teacher idempotent payment order creation. |
| Edge Fn #2 | [razorpay-webhook/handler.ts](file:///f:/Home%20Tutorly/supabase/functions/razorpay-webhook/handler.ts), [index.ts](file:///f:/Home%20Tutorly/supabase/functions/razorpay-webhook/index.ts) | Raw-byte HMAC verification + capture/failed/refund webhook processing + outer failure persistence. |
| Edge Fn #3 | [verify-payment/handler.ts](file:///f:/Home%20Tutorly/supabase/functions/verify-payment/handler.ts), [index.ts](file:///f:/Home%20Tutorly/supabase/functions/verify-payment/index.ts) | Authenticated owner payment verification & `service_role` reconciliation (`reconcile:<pay_id>`). |
| Edge Fn #4 | [process-refund/handler.ts](file:///f:/Home%20Tutorly/supabase/functions/process-refund/handler.ts), [index.ts](file:///f:/Home%20Tutorly/supabase/functions/process-refund/index.ts) | `C-01` fail-closed refund orchestrator gated by `payments.refund` & `system_settings['refund_policy']`. |
| Tests | [_mock_backend.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/_mock_backend.ts), [razorpay_crypto_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/razorpay_crypto_test.ts), [razorpay_client_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/razorpay_client_test.ts), [create_payment_order_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/create_payment_order_test.ts), [razorpay_webhook_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/razorpay_webhook_test.ts), [verify_payment_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/verify_payment_test.ts), [process_refund_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/process_refund_test.ts), [integration_env_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/integration_env_test.ts) | `30` authored `Deno.test` cases (`29` mocked/concurrency unit tests + `1` opt-in live Dev HTTP storage check). |
| Report | [PHASE_2D_EDGE_FUNCTIONS_IMPLEMENTATION_REPORT.md](file:///f:/Home%20Tutorly/docs/audit/PHASE_2D_EDGE_FUNCTIONS_IMPLEMENTATION_REPORT.md) | This implementation report. |

---

## 2. Function-by-Function Implementation & Payment Flow Architecture

### A. `create-payment-order`
1. Rejects non-POST (`405`), verifies user JWT via `auth.getUser()` (`401`), and rejects any client-supplied server-authoritative fields (`amount`, `amount_minor`, `currency`, `user_id`, `teacher_id`, `status`, `gateway`, `gateway_order_id`) with HTTP `400 CLIENT_FIELD_FORBIDDEN`.
2. Checks `profiles.status = 'active'`, active `teacher` role (`revoked_at IS NULL`), `teacher_profiles.verification_status = 'approved'`, match existence (`404`), `match.teacher_id === user.id` (`403`), eligible match statuses `('parent_interested', 'teacher_accepted')` (`409`), and absence of `teacher_unlocks` or `'captured'` orders (`409 ALREADY_UNLOCKED`).
3. Reads authoritative pricing solely from `public.system_settings['contact_unlock_pricing']` (`currency = 'INR'`, integer `amount_minor > 0`; fails closed with `422 PRICING_UNCONFIGURED` otherwise).
4. Enforces V1.6.3 deduplication:
   - Exact `(user_id, match_id, purpose, client_idempotency_key)` match: returns active unexpired order (`200`, running `fetchOrdersByReceipt(order.id)` crash recovery if `gateway_order_id` was `null`); marks expired rows `'failed'` and rejects `'failed'`/expired keys with `409 ORDER_EXPIRED_OR_FAILED`.
   - Active match-level deduplication (`findActiveOrdersForMatch`) prevents duplicate Razorpay orders across tabs/sessions; inserts local `payment_orders` row first with `receipt = order.id`, catches PG `23505` races (`uq_payment_orders_active_match`), waits briefly if winner is attaching `gateway_order_id`, and returns winning order (`200`).
   - Marks newly inserted order `'failed'` if Razorpay `POST /orders` fails (`502`/`504`) so retry is never permanently blocked.
5. Returns only public safe fields (`order_id`, `gateway_order_id`, `receipt`, `amount_minor`, `currency`, `status`, `expires_at`, public `key_id`), never returning secrets.

### B. `razorpay-webhook`
1. Reads raw request bytes via `req.arrayBuffer()` **before** JSON parsing (`400` on empty body).
2. Validates `X-Razorpay-Signature` against `HMAC-SHA256(rawBytes, RAZORPAY_WEBHOOK_SECRET)` with constant-time byte XOR comparison (`constantTimeEqualBytes`), rejecting missing/invalid/tampered requests with HTTP `401` before any database access (`INT-03`).
3. Validates `event` and `event_id` (`X-Razorpay-Event-Id`), then routes strictly:
   - **`payment.captured` & `order.paid`:** Validates positive INR integer `amount`, `order_id`, `payment.id` (and cross-checks `order.entity` when included in `order.paid`), then calls `public.process_razorpay_capture_webhook(...)` via `service_role` returning `'processed'`, `'duplicate_ignored'`, `'already_captured'`, `'second_charge_manual_review'`, `'duplicate_match_charge_manual_review'`, or `'late_capture_manual_review'` (`200`).
   - **Independent Failure Persistence:** If RPC throws `DbError`, writes failure telemetry in an outer `service_role` request (`public.payment_webhooks` `status = 'failed'`, `processed_at = null`, incrementing `attempts`), returning `422` for permanent PG errors (`23514`, `22023`, `23505`, `23503`) or `500` for transient DB errors to trigger Razorpay retry.
   - **`payment.failed`:** Deduplicates on `(gateway, event_id)`, records failed `payment_transactions` evidence (`ON CONFLICT (gateway_payment_id) DO NOTHING`) when order exists without cancelling unexpired active `payment_orders`.
   - **`refund.processed`, `refund.failed`, `refund.created`:** Deduplicates on `(gateway, event_id)`, verifies matching INR amount, updates local `refunds.status` + parent `payment_orders` (`'refunded'` / `'partially_refunded'`, skipping order downgrade when `tx.reconciliation_flag === 'second_charge'`) and keeps partially refunded transactions in `'captured'` so `0005` `trg_refunds_validate_total` permits follow-up partial refunds.

### C. `verify-payment`
1. Supports **Authenticated Owner Mode** (user JWT + `profiles.status = 'active'` + `order.user_id === callerUserId`, rejecting other users with `403 ORDER_OWNERSHIP_DENIED`) and **Service-Role Reconciliation Mode** (constant-time `SUPABASE_SERVICE_ROLE_KEY` bearer check for single-order or batch stale-order reconciliation).
2. Validates optional checkout callback signature (`HMAC-SHA256("${gateway_order_id}|${gateway_payment_id}", RAZORPAY_KEY_SECRET)`), **never unlocking on frontend success alone**.
3. Queries Razorpay API (`fetchOrdersByReceipt` when `gateway_order_id IS NULL`, then `fetchOrderPayments` / `fetchPaymentById`), validates captured payment `order_id`, `currency === 'INR'`, and `amount === order.amount_minor`, and replays deterministically through `process_razorpay_capture_webhook('reconcile:' + pay_id, ...)`. Expired orders with zero gateway captures transition safely to `'failed'`.

### D. `process-refund`
1. Enforces active user JWT + `requireAdminPermission(repo, userId, 'payments.refund')` (`403` for non-admins or admins without `'payments.refund'`).
2. **Fail-Closed `C-01` Gate:** Reads `system_settings['refund_policy']`. When absent or `c01_approved !== true` (current state), rejects immediately with HTTP `403 REFUND_POLICY_PENDING_APPROVAL` and performs **0** DB writes and **0** gateway calls (zero invented refund policies, zero auto-refunds).
3. Once explicitly enabled by `super_admin` (`c01_approved: true`), validates `tx.status === 'captured'`, approved `max_refund_window_days` if set, no in-flight refund (`409`), and remaining balance `<= tx.amount_minor` (`422`), inserts `public.refunds` (`requested` -> `processing`) **before** calling Razorpay `POST /payments/:id/refund` to serialize concurrent admins (`uq_refunds_active_tx` `23505` / `trg_refunds_validate_total` `23514`), marks `'failed'` + logs `admin_audit_logs` on gateway failure (`502`/`504`), or updates refund/order/transaction states + writes `admin_audit_logs` on gateway success.

---

## 3. Environment Variables Required (Names Only — Zero Values Stored)

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `RAZORPAY_KEY_ID` *(public checkout identifier)*
- `RAZORPAY_KEY_SECRET` *(server-side Basic Auth + checkout signature secret — pending `C-08`)*
- `RAZORPAY_WEBHOOK_SECRET` *(webhook HMAC-SHA256 secret — pending `C-08`)*
- `RUN_LIVE_DEV_INTEGRATION` *(optional test flag `'true'` for live Dev Storage HTTP boundary check)*

---

## 4. Tests Created & Honest Execution Status

### Deno Test Suite (`30` Authored Cases — **NOT EXECUTED LOCALLY**)
- **Workstation Tooling Finding:** `deno` CLI is **not installed** on this workstation (`Get-Command deno` returned `DENO_AVAILABLE: False`). Neither `deno task check` nor `deno task test` executed.
- **Counts:** `Authored = 30`, `Executed = 0`, `Passed = 0`, `Failed = 0`, `Blocked = 30` (blocked solely on installing Deno CLI).

| Test File | Authored `Deno.test` Count | Coverage Scope | Runtime Status |
|---|---:|---|---|
| [razorpay_crypto_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/razorpay_crypto_test.ts) | 5 | Raw-byte valid/uppercase/mutated/missing/malformed webhook HMAC, checkout sig, constant-time compare | Authored; **Blocked (`deno` absent)** |
| [razorpay_client_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/razorpay_client_test.ts) | 3 | `HttpRazorpayClient` GET 503 retry, non-retry on POST `createRefund`, `AbortController` 504 timeout | Authored; **Blocked (`deno` absent)** |
| [create_payment_order_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/create_payment_order_test.ts) | 5 | Client amount manipulation (`400`), ownership/approval (`403`), idempotent replay & expiry rotation (`409`), `INT-05` concurrent race (`23505`), gateway `502` failure cleanup | Authored; **Blocked (`deno` absent)** |
| [razorpay_webhook_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/razorpay_webhook_test.ts) | 7 | `INT-03` 401 before DB write + mutated body, unknown order (`422`), `INT-04`/`INT-07` concurrent capture + `order.paid` replay, `second_charge_manual_review`, `late_capture_manual_review`, cross-order reuse (`422`) + transient `500` outer webhook persistence, `payment.failed` & `refund.processed` | Authored; **Blocked (`deno` absent)** |
| [verify_payment_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/verify_payment_test.ts) | 5 | Ownership (`403`), bad checkout sig (`400`), invalid/missing UUID (`400`/`404`), never trusting client success when gateway is `'authorized'`, gateway timeout (`500+`), deterministic `reconcile:<pay_id>`, `service_role` batch receipt recovery | Authored; **Blocked (`deno` absent)** |
| [process_refund_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/process_refund_test.ts) | 4 | `C-01` fail-closed `403`, missing `payments.refund` `403`, concurrent partial cap race (`Promise.all` `201`/`409`) + over-balance `422`, gateway failure `502` safe rollback | Authored; **Blocked (`deno` absent)** |
| [integration_env_test.ts](file:///f:/Home%20Tutorly/supabase/functions/tests/integration_env_test.ts) | 1 | `INT-01`/`INT-02`/`INT-09` env-gated live Storage HTTP access denial probe | Authored; **Blocked (`deno` absent & opt-in gated)** |
| **Database `pgTAP` Suites (`01`–`04`)** | **136** | Verified live on `dibsufmhzoodhzmrkixu` in Phase 2C; **untouched in Phase 2D (`0` diffs)** | **136 / 136 Passed (Phase 2C)** |

### To Install Deno & Execute Tests Locally
```powershell
winget install DenoLand.Deno
cd "F:\Home Tutorly\supabase\functions"
deno task check
deno task test
```

---

## 5. Pending Business Decisions (`C-01`–`C-08`) Preserved

- **`C-01` (Refund Eligibility & Window):** `process-refund` fails closed (`403 REFUND_POLICY_PENDING_APPROVAL`) until business approves `C-01` and `super_admin` configures `system_settings['refund_policy']`; zero automated refunds exist.
- **`C-02`–`C-07`:** Unchanged (`create-payment-order` only accepts matches in `'parent_interested'` or `'teacher_accepted'`; participant transition rules remain fail-closed in `0004`; zero SMS/ranking/moderation/permission rules altered).
- **`C-08` (Razorpay Credentials):** Zero test or production Razorpay keys/secrets were added or printed; Edge Functions require `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, and `RAZORPAY_WEBHOOK_SECRET` secrets at deployment runtime.

---

## 6. Known Limitations & Deployment Readiness Assessment

- **Known Limitations:**
  1. Deno runtime is missing on this machine, so TypeScript type-checking (`deno check`) and all 30 Deno tests (`deno test`) have not executed yet.
  2. Live Razorpay Test Mode order creation, HTTP checkout, and webhook delivery against `dibsufmhzoodhzmrkixu` remain pending `C-08` Test Mode secrets and Edge Function deployment approval.
  3. Full live `INT-01`–`INT-07` & `INT-09` cloud integration tests against deployed HTTP endpoints require Deno + deployed Dev Edge Functions + Test Mode Razorpay keys.
- **Deployment Readiness Verdict:** **READY FOR DENO TYPECHECK/TEST EXECUTION & DEV DEPLOYMENT REVIEW — NOT YET DEPLOYED (`0` remote functions on `dibsufmhzoodhzmrkixu`).**

**Stopped after implementation, static security audit, and report generation. Waiting for your explicit approval before running `deno check`/`deno test` (after installing Deno) or deploying any Edge Function to Development (`dibsufmhzoodhzmrkixu`).**
