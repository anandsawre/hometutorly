# Home Tutorly — Final Correction Audit (V1.4)

**Baseline:** V1.3 Audit & Schema Documents (preserved as historical references).  
**Status:** Corrections documented and `pgTAP` test files authored — **No migrations created or executed; no security claims made without executable test runs.**

---

## 1. Corrections Applied in V1.4

| ID | Area | V1.3 Gap | V1.4 Correction |
|---|---|---|---|
| **CORR-01** | Table Count Discrepancy | V1.3 prose stated `27` public tables while the matrix listed `30` tables. | Reconciled to one authoritative inventory of **30 `public` tables** across all 8 domains. |
| **CORR-02** | Payment Idempotency | V1.3 used a server-only nonce in `idempotency_key`, which does not deduplicate client network retries of the same checkout attempt. | Added `client_idempotency_key text NOT NULL` bound to `(user_id, match_id, purpose)` via `UNIQUE (user_id, match_id, purpose, client_idempotency_key)` + `uq_payment_orders_active_match`. |
| **CORR-03** | Refund `UPDATE` Concurrency | V1.3 `trg_refunds_validate_total` locked only `NEW.transaction_id`, leaving `UPDATE` operations that change `transaction_id` vulnerable to deadlocks or missed revalidation. | V1.4 locks `OLD.transaction_id` and `NEW.transaction_id` in **deterministic ascending UUID order** (`LEAST`/`GREATEST` `FOR UPDATE`) and revalidates totals on `NEW.transaction_id`. |
| **CORR-04** | Executable `pgTAP` Tests | V1.3 only had an inline snippet in markdown. | Authored 3 executable `pgTAP` test files in `supabase/tests/database/*.test.sql` (marked **Authored, Not Yet Executed**). |
