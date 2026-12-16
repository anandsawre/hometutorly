# Bootstrap all packages and run code generation in the Home Tutorly monorepo.
$ErrorActionPreference = 'Stop'

dart pub global run melos bootstrap
dart pub global run melos run build_runner
