# Run formatting, static analysis, and tests across the Home Tutorly monorepo.
$ErrorActionPreference = 'Stop'

dart format --output=none --set-exit-if-changed .
dart pub global run melos run analyze
dart pub global run melos run test
