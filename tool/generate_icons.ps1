# Genera el icono de Heladera App y lo instala en los recursos Android.
# Uso: powershell -ExecutionPolicy Bypass -File tool/generate_icons.ps1
param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

Add-Type -AssemblyName System.Drawing

$resDir = Join-Path $ProjectRoot 'android\app\src\main\res'
$assetDir = Join-Path $ProjectRoot 'assets\icon'
New-Item -ItemType Directory -Force -Path $assetDir | Out-Null

function New-RoundedPath {
    param([float]$X, [float]$Y, [float]$W, [float]$H, [float]$R)

    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $diameter = $R * 2
    $path.AddArc($X, $Y, $diameter, $diameter, 180, 90)
    $path.AddArc($X + $W - $diameter, $Y, $diameter, $diameter, 270, 90)
    $path.AddArc($X + $W - $diameter, $Y + $H - $diameter, $diameter, $diameter, 0, 90)
    $path.AddArc($X, $Y + $H - $diameter, $diameter, $diameter, 90, 90)
    $path.CloseFigure()
    return $path
}

function New-HeladeraBitmap {
    param(
        [int]$Size,
        [bool]$ForegroundOnly
    )

    $bitmap = New-Object System.Drawing.Bitmap($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $graphics.Clear([System.Drawing.Color]::Transparent)

    $scale = $Size / 1024.0
    $graphics.ScaleTransform([float]$scale, [float]$scale)

    if (-not $ForegroundOnly) {
        $backgroundRect = New-Object System.Drawing.RectangleF(16, 16, 992, 992)
        $backgroundPath = New-RoundedPath 16 16 992 992 220
        $backgroundBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
            $backgroundRect,
            [System.Drawing.Color]::FromArgb(255, 14, 116, 144),
            [System.Drawing.Color]::FromArgb(255, 15, 118, 110),
            45.0
        )
        $graphics.FillPath($backgroundBrush, $backgroundPath)

        # Halo suave para dar profundidad.
        $haloBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(18, 255, 255, 255))
        $graphics.FillEllipse($haloBrush, 400, 60, 620, 620)

        $backgroundBrush.Dispose()
        $haloBrush.Dispose()
        $backgroundPath.Dispose()
    }

    # Cuerpo de la heladera.
    if ($ForegroundOnly) {
        $bodyX = 342.0
        $bodyY = 287.0
        $bodyWidth = 340.0
        $bodyHeight = 450.0
        $bodyRadius = 58.0
        $dividerY = 452.0
        $handleX = 638.0
        $handleWidth = 16.0
        $upperHandleY = 347.0
        $upperHandleHeight = 80.0
        $lowerHandleY = 507.0
        $lowerHandleHeight = 120.0
    } else {
        $bodyX = 300.0
        $bodyY = 222.0
        $bodyWidth = 424.0
        $bodyHeight = 580.0
        $bodyRadius = 72.0
        $dividerY = 432.0
        $handleX = 632.0
        $handleWidth = 20.0
        $upperHandleY = 286.0
        $upperHandleHeight = 96.0
        $lowerHandleY = 482.0
        $lowerHandleHeight = 140.0
    }

    $shadowPath = New-RoundedPath ($bodyX - 8) ($bodyY + 14) ($bodyWidth + 16) ($bodyHeight + 16) ($bodyRadius + 8)
    $shadowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(40, 4, 40, 48))
    $graphics.FillPath($shadowBrush, $shadowPath)

    $bodyPath = New-RoundedPath $bodyX $bodyY $bodyWidth $bodyHeight $bodyRadius
    $bodyBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(250, 255, 255, 255))
    $graphics.FillPath($bodyBrush, $bodyPath)

    $detailBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 14, 116, 144))
    $dividerPath = New-RoundedPath ($bodyX + 34) $dividerY ($bodyWidth - 68) 10 5
    $graphics.FillPath($detailBrush, $dividerPath)

    $upperHandle = New-RoundedPath $handleX $upperHandleY $handleWidth $upperHandleHeight ($handleWidth / 2)
    $lowerHandle = New-RoundedPath $handleX $lowerHandleY $handleWidth $lowerHandleHeight ($handleWidth / 2)
    $graphics.FillPath($detailBrush, $upperHandle)
    $graphics.FillPath($detailBrush, $lowerHandle)

    $shadowPath.Dispose()
    $shadowBrush.Dispose()
    $bodyPath.Dispose()
    $bodyBrush.Dispose()
    $detailBrush.Dispose()
    $dividerPath.Dispose()
    $upperHandle.Dispose()
    $lowerHandle.Dispose()

    $graphics.Dispose()
    return $bitmap
}

function Save-Icon {
    param(
        [string]$Path,
        [int]$Size,
        [bool]$ForegroundOnly
    )

    $folder = Split-Path -Parent $Path
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    $bitmap = New-HeladeraBitmap -Size $Size -ForegroundOnly $ForegroundOnly
    $bitmap.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()
    Write-Output "Generado: $Path"
}

# Iconos para la Play Store / documentación.
Save-Icon -Path (Join-Path $assetDir 'app_icon_1024.png') -Size 1024 -ForegroundOnly $false
Save-Icon -Path (Join-Path $assetDir 'app_icon_512.png') -Size 512 -ForegroundOnly $false

# Iconos legacy (Android 7 y anteriores) y de respaldo.
$legacySizes = @{
    'mipmap-mdpi'    = 48
    'mipmap-hdpi'    = 72
    'mipmap-xhdpi'   = 96
    'mipmap-xxhdpi'  = 144
    'mipmap-xxxhdpi' = 192
}
foreach ($entry in $legacySizes.GetEnumerator()) {
    Save-Icon -Path (Join-Path $resDir "$($entry.Key)\ic_launcher.png") -Size $entry.Value -ForegroundOnly $false
}

# Capa frontal del icono adaptativo (Android 8+). El fondo es color sólido.
$foregroundSizes = @{
    'mipmap-mdpi'    = 108
    'mipmap-hdpi'    = 162
    'mipmap-xhdpi'   = 216
    'mipmap-xxhdpi'  = 324
    'mipmap-xxxhdpi' = 432
}
foreach ($entry in $foregroundSizes.GetEnumerator()) {
    Save-Icon -Path (Join-Path $resDir "$($entry.Key)\ic_launcher_foreground.png") -Size $entry.Value -ForegroundOnly $true
}

# Icono adaptativo.
$adaptiveDir = Join-Path $resDir 'mipmap-anydpi-v26'
New-Item -ItemType Directory -Force -Path $adaptiveDir | Out-Null
$adaptiveXml = @'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
'@
$adaptiveXmlPath = Join-Path $adaptiveDir 'ic_launcher.xml'
[System.IO.File]::WriteAllText($adaptiveXmlPath, $adaptiveXml, (New-Object System.Text.UTF8Encoding($false)))

# Color de fondo del icono adaptativo.
$valuesDir = Join-Path $resDir 'values'
$colorsFile = Join-Path $valuesDir 'colors.xml'
if (-not (Test-Path $colorsFile)) {
    $colorsXml = @'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#0E7490</color>
</resources>
'@
    [System.IO.File]::WriteAllText($colorsFile, $colorsXml, (New-Object System.Text.UTF8Encoding($false)))
}

Write-Output 'Iconos generados correctamente.'
