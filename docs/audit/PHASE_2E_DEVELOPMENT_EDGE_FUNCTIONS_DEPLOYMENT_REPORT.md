# Home Tutorly — Phase 2E Development Edge Functions Deployment Report

> **Deployment Status:** **ALL 5 EDGE FUNCTIONS DEPLOYED, SECRETS VERIFIED PRESENT (`10` Secrets by Name) & LIVE HTTPS AUTH/WEBHOOK `401` REJECTIONS PASSED ON `dibsufmhzoodhzmrkixu`**  
> **Target Project:** `https://dibsufmhzoodhzmrkixu.supabase.co` (`dibsufmhzoodhzmrkixu`, `eu-west-1`, PG `17.12`; unlinked cleanly after verification)  
> **Other Projects:** `eqnktgxxkgdufklpgbth` **untouched / zero access**.  
> **Boundary Integrity:** `0` DB resets run, `0` DB migrations changed (`MIGRATIONS_TOUCHED: 0`), `0` `pgTAP` tests changed (`PGTAP_TESTS_TOUCHED: 0`), `0` frozen `*V1.6.3*.md` specs changed (`FROZEN_V163_TOUCHED: 0`), `0` secrets stored/printed.

---

## 1. Pre-Deployment Checks & Bundling Resolution

1. **Initial Pre-Deploy Validation:** Executed `deno task check` (`CHECK_EXIT_CODE: 0`) and `deno task test` (`29 passed | 0 failed | 1 ignored`) inside `supabase/functions/`.
2. **Target & Secrets Verification (`dibsufmhzoodhzmrkixu`):**
   - Verified `.env.development.json` (`APP_ENV = development`, `SUPABASE_URL = https://dibsufmhzoodhzmrkixu.supabase.co`) and `supabase/.temp/project-ref = dibsufmhzoodhzmrkixu`.
   - Initial `supabase secrets list --project-ref dibsufmhzoodhzmrkixu` returned `{"secrets":[]}` (prior to user adding Razorpay Test Mode secrets).
3. **Server-Side Bundler Fix (`--use-api` compatibility):**
   - Initial `--use-api` deploy of the four payment functions failed remote bundling because Supabase's server-side bundler does not load `supabase/functions/deno.json` (`import_map: false`) when resolving `@supabase/supabase-js`.
   - Updated [_shared/supabase.ts#L3](file:///f:/Home%20Tutorly/supabase/functions/_shared/supabase.ts#L3) to import `'jsr:@supabase/supabase-js@2'` directly.
   - Re-ran `deno task check` (`0` errors) and `deno task test` (`ok | 29 passed | 0 failed | 1 ignored`) before redeploying cleanly.

---

## 2. Deployed Functions Inventory (`supabase functions list --project-ref dibsufmhzoodhzmrkixu`)

Deployed explicitly with `supabase functions deploy <name> --project-ref dibsufmhzoodhzmrkixu --use-api --yes`:

| # | Function Name | Version | Status | `verify_jwt` | Endpoint URL |
|---:|---|---:|---|---|---|
| 1 | `health-check` | `1` | `ACTIVE` | `false` | `https://dibsufmhzoodhzmrkixu.supabase.co/functions/v1/health-check` |
| 2 | `create-payment-order` | `1` | `ACTIVE` | `true` | `https://dibsufmhzoodhzmrkixu.supabase.co/functions/v1/create-payment-order` |
| 3 | `razorpay-webhook` | `1` | `ACTIVE` | `false` | `https://dibsufmhzoodhzmrkixu.supabase.co/functions/v1/razorpay-webhook` |
| 4 | `verify-payment` | `1` | `ACTIVE` | `true` | `https://dibsufmhzoodhzmrkixu.supabase.co/functions/v1/verify-payment` |
| 5 | `process-refund` | `1` | `ACTIVE` | `true` | `https://dibsufmhzoodhzmrkixu.supabase.co/functions/v1/process-refund` |

---

## 3. Live HTTPS Security & Health Verification Results (`dibsufmhzoodhzmrkixu`)

### Phase 3A — Pre-Secret Fail-Closed Probes (`RAZORPAY_*` Unset)
- `GET /health-check` -> **`200`** (`{"status":"ok","service":"hometutorly-edge-functions",...}`)
- `create-payment-order` / `verify-payment` / `process-refund` (no-auth / bad-JWT) -> **`401`** (`UNAUTHORIZED_NO_AUTH_HEADER` / `UNAUTHORIZED_INVALID_JWT_FORMAT`)
- `create-payment-order` / `verify-payment` / `process-refund` (anon JWT without Razorpay secrets) -> **`500 CONFIGURATION_ERROR`**
- `razorpay-webhook` (missing or invalid signature without `RAZORPAY_WEBHOOK_SECRET`) -> **`500 CONFIGURATION_ERROR`** (`0` DB writes)

### Phase 3B — Post-Secret Probes (`RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET` Present)

| Endpoint Probe | Method | Expected Security Behavior | Observed HTTP Status & Response (Sanitized) |
|---|---|---|---|
| `GET /health-check` | `GET` | Healthy `200` | **`200`** — `{"status":"ok","service":"hometutorly-edge-functions",...}` |
| `razorpay-webhook` (missing signature) | `POST` | Reject before JSON parse / DB write | **`401`** — `{"ok":false,"error":{"code":"INVALID_WEBHOOK_SIGNATURE","message":"Invalid webhook HMAC signature"}}` |
| `razorpay-webhook` (invalid 64-hex signature) | `POST` | Reject HMAC mismatch | **`401`** — `{"ok":false,"error":{"code":"INVALID_WEBHOOK_SIGNATURE","message":"Invalid webhook HMAC signature"}}` |
| `razorpay-webhook` (short malformed signature) | `POST` | Reject non-64-hex signature | **`401`** — `{"ok":false,"error":{"code":"INVALID_WEBHOOK_SIGNATURE","message":"Invalid webhook HMAC signature"}}` |
| `create-payment-order` (no `Authorization`) | `POST` | Gateway JWT check rejects | **`401`** — `{"code":"UNAUTHORIZED_NO_AUTH_HEADER","message":"Missing authorization header"}` |
| `create-payment-order` (anon JWT) | `POST` | `auth.getUser` rejects non-user JWT | **`401`** — `{"ok":false,"error":{"code":"UNAUTHORIZED","message":"Invalid or expired authentication token"}}` |
| `verify-payment` (anon JWT) | `POST` | `auth.getUser` rejects non-user JWT | **`401`** — `{"ok":false,"error":{"code":"UNAUTHORIZED","message":"Invalid or expired authentication token"}}` |
| `process-refund` (anon JWT) | `POST` | `auth.getUser` rejects non-user JWT (+ `C-01` DB `refund_policy` absent) | **`401`** — `{"ok":false,"error":{"code":"UNAUTHORIZED","message":"Invalid or expired authentication token"}}` |

### Post-Probe Database Integrity & Live Storage Integration Check (`dibsufmhzoodhzmrkixu`)
- `payment_webhooks`: **`0` rows**
- `payment_orders`: **`0` rows**
- `payment_transactions`: **`0` rows**
- `refunds`: **`0` rows**
- `teacher_unlocks`: **`0` rows**
- `system_settings` (`key = 'refund_policy'`): **`0` rows** (`C-01` remains strictly fail-closed)
- **`RUN_LIVE_DEV_INTEGRATION=true deno test --allow-env --allow-net tests/`:** **`ok | 30 passed | 0 failed (2s)`** (`LIVE_DENO_TEST_EXIT: 0`, including live `INT-01/INT-02/INT-09` Dev Storage HTTP boundary check passing in `1s`).
- Zero secret values appeared in HTTP responses or command outputs.

---

## 4. Environment Variables Status (Names Only — Verified via `supabase secrets list`)

Verified present (`SECRET_COUNT: 10`, SHA-256 digests only, values never inspected/printed):
- `RAZORPAY_KEY_ID`
- `RAZORPAY_KEY_SECRET`
- `RAZORPAY_WEBHOOK_SECRET`
- `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_DB_URL`, `SUPABASE_JWKS`, `SUPABASE_PUBLISHABLE_KEYS`, `SUPABASE_SECRET_KEYS`

- **Missing Custom Secrets:** **None (`0` missing).**
- **Security Reminder:** Ensure the Razorpay **Test Mode** credentials stored in `dibsufmhzoodhzmrkixu` use regenerated/fresh Test Mode secrets rather than any credentials previously shown in chat screenshots.

---

## 5. Razorpay Dashboard Webhook URL (Manual Configuration)

Configure this URL manually in your Razorpay **Test Mode** Dashboard:

```text
https://dibsufmhzoodhzmrkixu.supabase.co/functions/v1/razorpay-webhook
```

Recommended events to subscribe (`0005` + `razorpay-webhook/handler.ts` supported): `payment.captured`, `order.paid`, `payment.failed`, `refund.processed`, `refund.failed`, `refund.created`.

---

## 6. Remaining Blockers & Production Readiness Status

- **Remaining Blockers:**
  1. Complete Razorpay Test Mode webhook creation in Razorpay Dashboard (if not already finalized with the URL above) and run an authenticated teacher Dev checkout/webhook test when ready.
  2. Ensure credentials used on `dibsufmhzoodhzmrkixu` are rotated from any earlier chat-shared screenshots before wider team testing.
  3. Pending Business Approvals `C-01`–`C-08` (`C-01` keeps `process-refund` fail-closed; `C-02` keeps participant match transitions fail-closed).
- **Production Readiness Status:** **NOT READY FOR PRODUCTION** — Development Edge Functions are live, secrets verified present, and `401`/fail-closed checks + all `30 / 30` Deno tests passed (`0` deployed on any Production project; Production requires a separate clean Supabase project, live Razorpay merchant credentials `C-08`, and resolved `C-01`–`C-07` business approvals).

**Stopped after Development Edge Functions deployment, secret verification, and live HTTPS security validation. Waiting for your next instruction.**
