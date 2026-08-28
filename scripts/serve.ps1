[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$projectFile = Join-Path $projectRoot 'default.project.json'

if (-not (Get-Command rojo -ErrorAction SilentlyContinue)) {
    throw 'Rojo is not on PATH. Install it with: rokit add rojo-rbx/rojo; rokit install'
}

& rojo serve $projectFile

