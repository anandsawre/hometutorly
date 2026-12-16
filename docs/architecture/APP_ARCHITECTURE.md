# Application Architecture

Both `user_app` and `admin_app` follow a clean feature-based architecture with independent entrypoints and `ProviderScope` roots.

## Common Entrypoint Pattern

1. `lib/main.dart` delegates to `bootstrap()`.
2. `lib/bootstrap.dart`:
   - Calls `WidgetsFlutterBinding.ensureInitialized()`.
   - Loads and validates `EnvConfig.fromDartDefine()`.
   - Renders a clear configuration error screen if required environment variables are missing.
   - Installs global Flutter/platform error handlers (`AppErrorHandler`).
   - Initializes Supabase (`SupabaseInitializer.initialize`).
   - Launches `ProviderScope` with `envConfigProvider` overridden.
3. `lib/app/app.dart` wires `MaterialApp.router` with `AppTheme.light` and the app's `GoRouter` provider.

## User App (`apps/user_app`)

- Supports **Parent** and **Teacher** roles inside `features/authentication/`, `features/parent/`, and `features/teacher/`.

## Admin App (`apps/admin_app`)

- Uses a **header-based navigation system** (`AdminHeaderShell`) that adapts between desktop horizontal navigation links and a mobile on-demand bottom sheet menu.
- Never uses a permanent left sidebar.
- Organizes future operational modules under `features/`: `dashboard`, `users`, `teachers`, `parents`, `verification`, `matching`, `payments`, `support`, and `settings`.
