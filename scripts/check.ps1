[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

Get-Content -LiteralPath (Join-Path $projectRoot 'default.project.json') -Raw | ConvertFrom-Json | Out-Null
Get-Content -LiteralPath (Join-Path $projectRoot 'config\dev.project.json') -Raw | ConvertFrom-Json | Out-Null
Write-Host 'JSON project files: OK'

$luauFiles = Get-ChildItem -LiteralPath (Join-Path $projectRoot 'src') -Recurse -File -Filter '*.lua'
Write-Host ("Luau source files: {0}" -f $luauFiles.Count)

$rojo = Get-Command rojo -ErrorAction SilentlyContinue
if ($rojo) {
    & rojo --version
    & rojo sourcemap (Join-Path $projectRoot 'default.project.json') --output (Join-Path $projectRoot 'sourcemap.json')
    Write-Host 'Rojo project graph: OK'
} else {
    Write-Warning 'Rojo is not installed/on PATH; run: rokit install'
}

$selene = Get-Command selene -ErrorAction SilentlyContinue
if ($selene) {
    & selene (Join-Path $projectRoot 'src')
    if ($LASTEXITCODE -eq 0) {
        Write-Host 'Luau lint: OK'
    } else {
        Write-Warning 'Luau lint reported findings (see above).'
    }
} else {
    Write-Warning 'selene is not installed/on PATH; run: rokit install'
}

