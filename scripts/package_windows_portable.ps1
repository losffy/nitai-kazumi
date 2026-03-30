param(
    [string]$BuildDir = "build/windows/x64/runner/Release",
    [string]$OutputDir = "..\\Kazumi_Portable_True"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $BuildDir)) {
    throw "Build output not found: $BuildDir"
}

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

robocopy $BuildDir $OutputDir /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -gt 7) {
    throw "robocopy failed with exit code $LASTEXITCODE"
}

$markerPath = Join-Path $OutputDir "portable_mode.flag"
Set-Content -Path $markerPath -Value "nitai-kazumi portable mode enabled." -Encoding ASCII

Write-Host "Portable package prepared at: $OutputDir"
