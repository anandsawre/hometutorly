# Home Tutorly — Executable Database & Security Test Plan (V1.3)

> **Execution Status:** **Pending** (not yet executed; migrations are not authored/applied yet).  
> **Framework:** `pgTAP` via `supabase test db` (`supabase/tests/database/*.test.sql`) + concurrent worker test for refund locking.

---

## 1. Required `pgTAP` Test Cases

| Test ID | Scenario | Expected Assertion |
|---|---|---|
| **T-01** | Parent A attempts `INSERT` into `tuition_requirements` referencing Parent B's `address_id` | Fails with FK violation (`23503`) via `FK (address_id, parent_id)`. |
| **T-02** | `INSERT` into `matches` where `matches.parent_id <> tuition_requirements.parent_id` | Fails with FK violation (`23503`) via `FK (requirement_id, parent_id)`. |
| **T-03** | Multi-role user attempts `matches` where `parent_id = teacher_id` | Fails with `CHECK` violation (`23514`). |
| **T-04** | Teacher B attempts to unlock or call `get_unlocked_parent_contact` for Teacher A's match | `teacher_unlocks` insert fails FK `(match_id, teacher_id)`; RPC raises unauthorized exception. |
| **T-05** | `INSERT` into `teacher_unlocks` referencing a `payment_orders` row with `status = 'created'` (unpaid) | Fails in `trg_teacher_unlocks_verify_captured`. |
| **T-06** | Webhook capture with `amount_minor` != `payment_orders.amount_minor` | `process_razorpay_capture_webhook` raises exception; no `payment_transactions` or `teacher_unlocks` created. |
| **T-07** | Duplicate webhook call with identical `(gateway, event_id)` | Returns `'duplicate_ignored'`; `COUNT(payment_transactions) = 1`, `COUNT(teacher_unlocks) = 1`. |
| **T-08** | Zero/negative/non-INR `contact_unlock_pricing` in `system_settings` | Fails `trg_system_settings_validate_pricing` (`23514`). |
| **T-09** | Concurrent refund requests totaling > captured `amount_minor` | Two parallel sessions call `INSERT INTO refunds`; `FOR UPDATE` serializes them so first succeeds and second fails with `check_violation`. |
| **T-10** | Suspended user (`profiles.status = 'suspended'`) attempts `get_unlocked_parent_contact` or `messages` insert | Rejected by `current_user_is_active()` check and RLS policy. |
| **T-11** | Unauthenticated (`anon`) or non-matching `authenticated` user calls `get_unlocked_parent_contact` | `anon` lacks `EXECUTE` grant (`42501`); non-owner fails authorization check. |
| **T-12** | `admin` without `'payments.refund'` or `'teachers.verify'` attempts protected update | Rejected by `has_admin_permission(...)` RLS policy. |
| **T-13** | Non-admin user attempts `UPDATE profiles SET status = 'active'` or `UPDATE teacher_profiles SET verification_status = 'approved'` | Rejected by `trg_profiles_guard` / `trg_teacher_profiles_guard`. |

---

## 2. Example `pgTAP` Test Snippet (To Be Placed in `supabase/tests/database/`)

```sql
BEGIN;
SELECT plan(4);

-- T-01: Parent cannot attach another Parent's address
SELECT throws_ok(
  $$ INSERT INTO public.tuition_requirements (parent_id, address_id, student_grade)
     VALUES ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222', 'Grade 10') $$,
  '23503',
  NULL,
  'Parent cannot reference another Parent address_id'
);

-- T-08: Zero pricing is rejected
SELECT throws_ok(
  $$ INSERT INTO public.system_settings (key, value)
     VALUES ('contact_unlock_pricing', '{"amount_minor": 0, "currency": "INR"}'::jsonb) $$,
  '23514',
  NULL,
  'Zero contact unlock pricing must be rejected'
);

-- T-11: anon cannot execute get_unlocked_parent_contact
SET LOCAL ROLE anon;
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('33333333-3333-3333-3333-333333333333') $$,
  '42501',
  NULL,
  'anon role must not have EXECUTE on get_unlocked_parent_contact'
);
RESET ROLE;

-- T-10: Suspended user cannot read unlocked contact
-- (Assumes fixture user '4444...' has status = 'suspended')
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('33333333-3333-3333-3333-333333333333') $$,
  NULL,
  NULL,
  'Suspended user must be denied contact RPC'
);
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
```
