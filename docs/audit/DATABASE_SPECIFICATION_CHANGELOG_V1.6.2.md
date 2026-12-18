# Home Tutorly — Database Specification Changelog (V1.6.2)

> **Purpose:** Documents all technical resolutions, dependency fixes, and test-audit enhancements introduced between V1.6.1 and V1.6.2.  
> **Historical References Preserved:** All V1.5.2, V1.6, and V1.6.1 files remain untouched.

---

## Summary of V1.6.1 -> V1.6.2 Changes

1. **Zero Forward References Across `0001`–`0007` (`DISC-05`):**
   - Split `teacher_unlocks` verification on `matches.status = 'contact_unlocked'` into `trg_matches_verify_unlock` in **`0005`** (after `teacher_unlocks` exists) rather than `0004`.
   - Moved late-capture audit logging out of `process_razorpay_capture_webhook` (`0005`) into `trg_payment_late_capture_audit` in **`0006`** (after `admin_audit_logs` exists), eliminating forward table references from `0005` -> `0006`.
   - Updated `SECURITY DEFINER` function/trigger count consistently to **26** across `DATABASE_SCHEMA_V1.6.2.md`, `RLS_SECURITY_MATRIX_V1.6.2.md`, and `V1.6.2_FINAL_REVIEW_REPORT.md`.
2. **4-Column Relational Match Binding on `teacher_unlocks` (`DISC-04`):**
   - Added `uq_payment_orders_id_user_match_purpose UNIQUE (id, user_id, match_id, purpose)` on `payment_orders` and matching composite FK on `teacher_unlocks` alongside `uq_payment_orders_id_user_purpose`, enforcing `match_id` alignment structurally as well as via trigger.
3. **Default Privileges & Owner Coverage (`DISC-03`):**
   - Added `ALTER DEFAULT PRIVILEGES IN SCHEMA public ...` for `CURRENT_USER` in addition to `FOR ROLE postgres`, plus explicit `ALTER FUNCTION ... OWNER TO postgres` across `0002`–`0006`.
4. **PostgreSQL 17 vs `config.toml` & Storage Parity (`DISC-01`, `DISC-02`):**
   - Explicitly separated configured version (`15` in `supabase/config.toml`), target version (`17`), and runtime verified state (`Unverified`).
   - Added exact `information_schema.columns` and `pg_proc` runtime inspection queries for `storage.objects` (`owner` vs `owner_id`, `path_tokens`, `storage.foldername`).
5. **Webhook Failure Logging & Reconciliation (`DISC-06`, `DISC-07`):**
   - Defined the `verify-payment` reconciliation path (`GET /orders/:id/payments` / `receipt = order_id` -> `event_id = 'reconcile:' || pay_id`) for cases where Razorpay captures after a local DB failure.
   - Clarified Edge Function separate `service_role` error-logging step (`attempts + 1`, `processed_at = NULL`, `status = 'failed'`) vs atomic RPC rollback.
6. **Self-Contained Schema & Storage Bucket Check (`DISC-08`, `DISC-11`):**
   - Made all 30 tables self-contained inside `DATABASE_SCHEMA_V1.6.2.md` §3, added `CHECK (storage_bucket IN ('teacher-documents','qualification-certificates'))` on `teacher_documents`, and set safe fail-closed `reviews.is_published DEFAULT false` pending `C-05`.
7. **Full Test Traceability & Flutter Router Audit (`DISC-09`, `DISC-10`):**
   - Added complete 107-item test traceability matrix (`76` historical + `22` V1.6.1 `N-01`–`N-22` + `9` integration `INT-01`–`INT-09`) with explicit execution-status counters (`Executed: 0 / Passed: 0`).
   - Documented missing auth/role route guards in `user_router.dart`, `admin_router.dart`, and `AuthRepository` (`UT-01`–`UT-08`).
