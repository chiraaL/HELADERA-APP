param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $FirebaseArgs
)

$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$globalFirebase = Get-Command firebase -ErrorAction SilentlyContinue
if ($globalFirebase) {
    Push-Location $projectRoot
    try {
        & $globalFirebase.Source @FirebaseArgs
    } finally {
        Pop-Location
    }
    exit $LASTEXITCODE
}

$nodeRoot = Join-Path $env:LOCALAPPDATA 'Temp\opencode\node'
$firebaseCmd = Join-Path $nodeRoot 'firebase-tools\node_modules\.bin\firebase.cmd'
$nodeDir = Get-ChildItem -Path $nodeRoot -Directory -Filter 'node-v*-win-x64' -ErrorAction SilentlyContinue |
    Sort-Object Name -Descending |
    Select-Object -First 1

if (-not $nodeDir -or -not (Test-Path $firebaseCmd)) {
    throw "No se encontró Firebase CLI en $nodeRoot. Volvé a instalar Node.js y firebase-tools."
}

$env:Path = "$($nodeDir.FullName);$env:Path"

Push-Location $projectRoot
try {
    & $firebaseCmd @FirebaseArgs
} finally {
    Pop-Location
}
