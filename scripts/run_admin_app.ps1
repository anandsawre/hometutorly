<#
.SYNOPSIS
Launches apps/admin_app in Development mode with root .env.development.json.
#>
param(
    [string]$Device = '',

    [switch]$DryRun,

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$AdditionalArgs = @()
)

$ErrorActionPreference = 'Stop'

$helper = Join-Path $PSScriptRoot '_run_app_dev.ps1'
& $helper -AppName 'Home Tutorly Admin App' -AppSubdir 'apps\admin_app' -Device $Device -DryRun:$DryRun -AdditionalArgs $AdditionalArgs
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}
