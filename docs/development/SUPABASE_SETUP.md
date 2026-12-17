# Supabase CLI & Local Development Setup

> **Note:** This guide covers the local development workflow and environment setup for Home Tutorly. Do not push migrations to production without explicit approval.

---

## 1. Prerequisites

- Supabase CLI (`2.109.1` verified)
- Docker Desktop (required for `supabase start` local stack)

## 2. Project Alignment

- **Remote Dev Project**: `dibsufmhzoodhzmrkixu` (`eu-west-1`, Postgres `17.12.0.009`)
- **Local Config**: [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml) *(Note: update `major_version = 17` before running `supabase start` so local Postgres matches remote Postgres 17).*

## 3. CLI Commands

```powershell
# Log in to Supabase CLI
supabase login

# Link workspace to development project (do not run against production)
supabase link --project-ref dibsufmhzoodhzmrkixu

# Start local Supabase stack (requires Docker)
supabase start

# Create a new timestamped migration
supabase migration new <migration_name>

# Reset local DB (re-runs all migrations + seed.sql)
supabase db reset
```

## 4. Seed Data Strategy

- [supabase/seed.sql](file:///f:/Home%20Tutorly/supabase/seed.sql) is for **local development only** (idempotent `INSERT ... ON CONFLICT DO NOTHING` test fixtures).
- Never store real user PII or production credentials in `seed.sql`.

## 5. Flutter Client Environment

- Both `apps/user_app` and `apps/admin_app` read `SUPABASE_URL` and `SUPABASE_ANON_KEY` (publishable key) via `--dart-define-from-file=../../.env.development.json`.
- `SUPABASE_SERVICE_ROLE_KEY` is **never** added to Flutter `.env*` files.
