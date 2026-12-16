# Monorepo Architecture

Home Tutorly uses a Dart Pub Workspace + Melos monorepo containing two independent Flutter applications and seven shared packages.

## Directory Layout

- `apps/user_app`: Parent and Teacher Flutter application.
- `apps/admin_app`: Administrative Flutter application with header-based navigation.
- `packages/hometutorly_design_system`: Centralized design tokens, Material 3 theme, Plus Jakarta Sans typography, and reusable UI components.
- `packages/hometutorly_core`: Environment configuration (`EnvConfig`), typed exceptions (`AppException`), and structured logging (`AppLogger`).
- `packages/hometutorly_models`: Immutable Freezed + JSON Serializable domain models and enums.
- `packages/hometutorly_api`: Supabase initialization (`SupabaseInitializer`) and configured Dio HTTP client (`DioClientFactory`).
- `packages/hometutorly_auth`: `AuthRepository` contract, `SupabaseAuthRepository`, and Riverpod auth providers.
- `packages/hometutorly_routing`: Shared route path constants and `RouterErrorScreen`.
- `packages/hometutorly_utils`: Pure validators and string/formatting utilities.

## Dependency Graph

Dependencies flow strictly downward without cycles:

- `user_app`, `admin_app` -> all `hometutorly_*` packages
- `hometutorly_routing` -> `hometutorly_auth`, `hometutorly_design_system`
- `hometutorly_auth` -> `hometutorly_api`, `hometutorly_core`, `hometutorly_models`
- `hometutorly_api` -> `hometutorly_core`, `hometutorly_utils`
- `hometutorly_core` -> `hometutorly_utils`
- `hometutorly_models`, `hometutorly_design_system`, `hometutorly_utils` -> leaf packages
