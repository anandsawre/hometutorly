# Supabase Migrations (`0001`–`0007`)

Authoritative schema migrations for Home Tutorly follow [DATABASE_SCHEMA_V1.6.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.3.md), [RLS_SECURITY_MATRIX_V1.6.3.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.3.md), and [RAZORPAY_PAYMENT_FLOW_V1.6.3.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.3.md).

## Reusable Production vs. Development Testing Extension Rule

- `0001_extensions_and_enums.sql` through `0007_storage_buckets_and_policies.sql` contain **no `pgtap` extension installation**, making the migration set cleanly reusable for both Development and a clean Production project.
- For local or Development-project `pgTAP` test runs (`supabase/tests/database/01`–`04`), enable `pgtap` separately via [enable_pgtap.sql](file:///f:/Home%20Tutorly/supabase/dev/enable_pgtap.sql) before executing the test suites.
- Do not edit applied migrations in place once deployed.
