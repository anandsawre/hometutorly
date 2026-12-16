# Supabase Setup & Backend Foundation

## Client Initialization

Flutter apps initialize Supabase via `SupabaseInitializer.initialize(config)` in `packages/hometutorly_api`.
Only `SUPABASE_URL` and `SUPABASE_ANON_KEY` (publishable/anon key) are ever passed to Flutter clients.
**Never** embed `service_role` keys in Flutter applications.

## Environments

- Development and production configurations are supplied via `--dart-define` or `--dart-define-from-file` using `.env.development.json.example` and `.env.production.json.example` as templates.
- Missing or malformed `SUPABASE_URL` / `SUPABASE_ANON_KEY` raises `ConfigurationException` during bootstrap and displays a clear configuration error UI.

## Migration Workflow

1. Create a migration: `supabase migration new <name>`
2. Apply locally: `supabase db reset`
3. Never modify already-applied migrations.

## Proposed Schema (Pending Business Approval)

> Speculative production tables are intentionally NOT created in migrations yet.

Proposed core entities to review before writing migrations:
- `profiles`: Linked to `auth.users(id)`, storing `role` (`parent` | `teacher` | `admin`), `full_name`, `avatar_url`, `created_at`.
- `teacher_profiles` / `teacher_verifications`: Qualifications, subjects, verification status.
- `parent_profiles`: Guardian metadata and student grade preferences.
- `tutor_requests` & `matches`: Parent requests and admin/system-approved matches.

### Key Assumptions
- `auth.users` is the single source of truth for authentication.
- Role assignment (`parent`, `teacher`, `admin`) is enforced via RLS and server-side claims/tables, never trusted from client-only flags.

## Row Level Security (RLS) Policy Guidelines

- Enable RLS (`ALTER TABLE ... ENABLE ROW LEVEL SECURITY`) on **every** public table.
- Default deny: no policy = no access.
- Parents and Teachers may only read/update their own `profiles` row (`auth.uid() = id`).
- Admin operations must be gated by a verified `admin` role check or Edge Function using `service_role` on the server.

## Storage Policies Guidelines

- Separate buckets for public avatars (`avatars`) and private verification documents (`teacher-documents`).
- `teacher-documents` must be private: only the owning teacher (`auth.uid() = owner`) and verified admins may read/list objects.

## Edge Functions

- Located in `supabase/functions/<function-name>/index.ts` (Deno).
- Includes `supabase/functions/health-check/index.ts` as the baseline template.
