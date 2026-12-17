# Home Tutorly — Pre-Migration Security Audit (V1.5)

**Baseline:** V1.4 Audit & Schema Documents (preserved as historical references).  
**Status:** **V1.5 Corrections Applied** — **No migrations run; no remote database touched; no tests executed yet.**

---

## 1. V1.4 Findings Resolved in V1.5

| ID | V1.4 Finding | V1.5 Resolution |
|---|---|---|
| **V15-01** | `refunds.transaction_id` could be updated to another transaction | Made `refunds.transaction_id` **immutable** via `trg_refunds_validate_total` (`BEFORE UPDATE`: rejects `NEW.transaction_id IS DISTINCT FROM OLD.transaction_id`), while preserving `FOR UPDATE` row-locking on `NEW.transaction_id` for concurrency-safe amount validation. |
| **V15-02** | `conversation_participants` & `notifications` column-level `UPDATE` relied on RLS alone | Restricted `authenticated` grants to `GRANT UPDATE (last_read_at) ON public.conversation_participants` and `GRANT UPDATE (read_at) ON public.notifications`, backed by `BEFORE UPDATE` column-guard triggers. |
| **V15-03** | Storage policies were not cross-referenced in V1.4 RLS matrix | Added full `storage.objects` bucket matrix & ownership cross-reference in `RLS_SECURITY_MATRIX_V1.5.md`. |
| **V15-04** | `pgTAP` tests lacked in-transaction fixture seeding | Rewrote `01`, `02`, and `03` `.test.sql` files to seed full FK-ordered fixtures inside `BEGIN; ... ROLLBACK;` with exact `plan(N)` counts. |
| **V15-05** | Missing boundary tests (non-owner contact RPC, admin->super_admin escalation, unlock immutability, chat isolation) | Added explicit `pgTAP` assertions for all boundaries; documented multi-session concurrency & Edge Function HMAC tests separately. |
