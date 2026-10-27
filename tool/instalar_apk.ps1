# Instala el APK en un celular Android conectado por USB con depuración habilitada.
# Uso: powershell -ExecutionPolicy Bypass -File tool/instalar_apk.ps1
param(
    [string]$Apk = (Join-Path $PSScriptRoot '..\dist\HeladeraApp-1.2.3.apk')
)

$apkPath = Resolve-Path $Apk -ErrorAction SilentlyContinue
if (-not $apkPath) {
    Write-Error "No se encontró el APK en $Apk. Compilalo primero con flutter build apk --release."
    exit 1
}

$localAdb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
if (Test-Path $localAdb) {
    $adb = $localAdb
} else {
    $adbCommand = Get-Command adb -ErrorAction SilentlyContinue
    if (-not $adbCommand) {
        Write-Error 'No se encontró adb. Instalá Android SDK Platform Tools o usá la instalación manual por USB.'
        exit 1
    }
    $adb = $adbCommand.Source
}

Write-Output 'Dispositivos conectados:'
& $adb devices

Write-Output ''
Write-Output "Instalando $($apkPath.Path) ..."
& $adb install -r $apkPath.Path
if ($LASTEXITCODE -ne 0) {
    Write-Error 'La instalación falló. Verificá que el celular esté desbloqueado, con Depuración USB activada y el permiso de la PC aceptado.'
    exit $LASTEXITCODE
}

Write-Output 'Instalación completa. Buscá "Heladera App" en el celular.'
