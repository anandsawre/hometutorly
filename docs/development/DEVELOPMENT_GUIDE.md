# Development Guide

## Prerequisites

- Flutter SDK `>= 3.24.0` (tested on `3.44.5`)
- Dart SDK `>= 3.6.0` (tested on `3.12.2`)
- Melos `^8.11.0` (included as a workspace `dev_dependency`)
- Supabase CLI (for local DB/migrations/Edge Functions)

## Workspace Bootstrap

```powershell
dart pub get
dart run melos bootstrap
dart run melos run build_runner
```

## Code Quality Checks

```powershell
dart format --output=none --set-exit-if-changed .
dart run melos run analyze
dart run melos run test
```

Or run the helper script:

```powershell
.\scripts\check.ps1
```
