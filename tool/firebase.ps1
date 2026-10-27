param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $FirebaseArgs
)

$ErrorActionPreference = 'Stop'

$nodeRoot = Join-Path $env:LOCALAPPDATA 'Temp\opencode\node'
$firebaseCmd = Join-Path $nodeRoot 'firebase-tools\node_modules\.bin\firebase.cmd'
$nodeDir = Get-ChildItem -Path $nodeRoot -Directory -Filter 'node-v*-win-x64' -ErrorAction SilentlyContinue |
    Sort-Object Name -Descending |
    Select-Object -First 1

if (-not $nodeDir -or -not (Test-Path $firebaseCmd)) {
    throw "No se encontró Firebase CLI en $nodeRoot. Volvé a instalar Node.js y firebase-tools."
}

$projectRoot = Split-Path -Parent $PSScriptRoot
$env:Path = "$($nodeDir.FullName);$env:Path"

Push-Location $projectRoot
try {
    & $firebaseCmd @FirebaseArgs
} finally {
    Pop-Location
}
