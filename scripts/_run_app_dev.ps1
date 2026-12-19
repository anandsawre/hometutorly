<#
.SYNOPSIS
Shared helper to launch a Home Tutorly Flutter app with the root Development
environment file while keeping credentials hidden and Production isolated.
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$AppName,

    [Parameter(Mandatory = $true)]
    [string]$AppSubdir,

    [string]$Device = '',

    [switch]$DryRun,

    [string[]]$AdditionalArgs = @()
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$envFileName = '.env.development.json'
$envFilePath = Join-Path $repoRoot $envFileName
$appDir = Join-Path $repoRoot $AppSubdir
$defineFileArg = '../../.env.development.json'

if (-not (Test-Path -LiteralPath $appDir)) {
    throw "Application directory not found: $AppSubdir"
}

if (-not (Test-Path -LiteralPath $envFilePath)) {
    throw "Missing $envFileName at repository root ($repoRoot). Copy .env.development.json.example to .env.development.json and supply your Development SUPABASE_URL and SUPABASE_ANON_KEY."
}

try {
    $envJson = Get-Content -LiteralPath $envFilePath -Raw | ConvertFrom-Json
}
catch {
    throw "Failed to parse $envFileName as valid JSON. Verify formatting against .env.development.json.example."
}

$appEnv = ([string]$envJson.APP_ENV).Trim().ToLowerInvariant()
if (-not [string]::IsNullOrWhiteSpace($appEnv) -and $appEnv -ne 'development') {
    throw "Refusing Development launch: $envFileName specifies APP_ENV='$appEnv'. Expected 'development'. Never run Production configuration through dev scripts."
}

$missingKeys = @()
if ([string]::IsNullOrWhiteSpace([string]$envJson.SUPABASE_URL)) {
    $missingKeys += 'SUPABASE_URL'
}
if ([string]::IsNullOrWhiteSpace([string]$envJson.SUPABASE_ANON_KEY)) {
    $missingKeys += 'SUPABASE_ANON_KEY'
}
if ($missingKeys.Count -gt 0) {
    throw "Missing required key(s) in ${envFileName}: $($missingKeys -join ', '). Populate them locally without committing secrets."
}

$flutterArgs = @('run', "--dart-define-from-file=$defineFileArg")
if (-not [string]::IsNullOrWhiteSpace($Device)) {
    $flutterArgs += @('-d', $Device)
}
if ($AdditionalArgs -and $AdditionalArgs.Count -gt 0) {
    $flutterArgs += $AdditionalArgs
}

Write-Host "Starting $AppName (Development) from $AppSubdir with --dart-define-from-file=$defineFileArg"

if ($DryRun) {
    Write-Host "DryRun verified: cwd=$appDir | command=flutter $($flutterArgs -join ' ')"
    return
}

Push-Location -LiteralPath $appDir
try {
    & flutter @flutterArgs
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}
finally {
    Pop-Location
}
