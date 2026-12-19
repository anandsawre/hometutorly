# Home Tutorly Monorepo

Fresh production-oriented Flutter + Supabase monorepo for **Home Tutorly**, containing two independent Flutter applications (`user_app` and `admin_app`) backed by seven shared Dart/Flutter packages.

## Project Architecture

- `apps/user_app` — User application supporting **Parent** and **Teacher** roles.
- `apps/admin_app` — Administrative application with responsive header-based navigation.
- `packages/hometutorly_design_system` — Centralized tokens, Plus Jakarta Sans typography, Material 3 theme, and reusable components.
- `packages/hometutorly_core` — Environment config, error types, and structured logging.
- `packages/hometutorly_models` — Freezed + JSON Serializable models and enums.
- `packages/hometutorly_api` — Supabase initializer and Dio HTTP client factory.
- `packages/hometutorly_auth` — Auth repository contract, Supabase implementation, and Riverpod providers.
- `packages/hometutorly_routing` — Shared GoRouter paths and error screen.
- `packages/hometutorly_utils` — Validators and string extensions.
- `supabase/` — Local Supabase config, migrations workflow, Edge Functions, and seed template.

See [docs/architecture/MONOREPO_ARCHITECTURE.md](docs/architecture/MONOREPO_ARCHITECTURE.md) for details.

## Required Software

- Flutter `>= 3.24.0` (verified with `3.44.5`)
- Dart `>= 3.6.0` (verified with `3.12.2`)
- Git
- Supabase CLI (optional, for local backend development)

## Installation & Melos Commands

```powershell
# Install workspace dependencies
dart pub get

# Bootstrap all apps & packages
dart run melos bootstrap

# Run Freezed / JSON code generation
dart run melos run build_runner

# Run static analysis across all packages & apps
dart run melos run analyze

# Run all unit & widget tests
dart run melos run test

# Check formatting
dart run melos run format
```

## Environment Setup

1. Copy `.env.development.json.example` to `.env.development.json` at the repository root (keep `.env.production.json` strictly isolated for Production builds).
2. Populate `SUPABASE_URL` and `SUPABASE_ANON_KEY` (publishable key only — never use `service_role` keys in Flutter apps).
3. All real `.env*` and `.env*.json` files remain ignored in `.gitignore`. Never commit secrets.

## Running User App (Development)

Recommended convenience commands (from repository root; automatically sets working directory to `apps/user_app`, validates keys without printing them, and passes `--dart-define-from-file=../../.env.development.json`):

```powershell
# Default connected device / prompt
powershell -ExecutionPolicy Bypass -File scripts/run_user_app.ps1

# Windows Desktop or Chrome directly
powershell -ExecutionPolicy Bypass -File scripts/run_user_app.ps1 -Device windows
powershell -ExecutionPolicy Bypass -File scripts/run_user_app.ps1 -Device chrome

# Via Melos
dart pub global run melos run dev:user
```

Or select **User App (Dev)** / **User App (Dev · Windows)** / **User App (Dev · Chrome)** in VS Code Run & Debug (`F5`), or manually from `apps/user_app`:

```powershell
cd apps/user_app
flutter run --dart-define-from-file=../../.env.development.json
```

> **Note:** Running bare `flutter run` without `--dart-define-from-file=../../.env.development.json` intentionally fails closed with `Application Configuration Error` because Flutter reads environment defines at compile time.

## Running Admin App (Development)

```powershell
powershell -ExecutionPolicy Bypass -File scripts/run_admin_app.ps1

# Or manually:
cd apps/admin_app
flutter run --dart-define-from-file=../../.env.development.json
```

## Running Tests

```powershell
dart run melos run test
```
