[CmdletBinding()]
param(
    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$projectFile = Join-Path $projectRoot 'default.project.json'
if (-not $OutputPath) {
    $OutputPath = Join-Path $projectRoot 'GreenGuardian.rbxlx'
}

if (-not (Get-Command rojo -ErrorAction SilentlyContinue)) {
    throw 'Rojo is not on PATH. Install it with: rokit add rojo-rbx/rojo; rokit install'
}

& rojo build $projectFile --output $OutputPath
Write-Host "Built: $OutputPath"

