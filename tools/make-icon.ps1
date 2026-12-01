# Maakt het 1024x1024 app-icoon voor Tien.
# Gebruik: powershell -ExecutionPolicy Bypass -File tools/make-icon.ps1

Add-Type -AssemblyName System.Drawing

$size = 1024
$bitmap = New-Object System.Drawing.Bitmap -ArgumentList $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

$rect = New-Object System.Drawing.Rectangle -ArgumentList 0, 0, $size, $size
$start = [System.Drawing.Color]::FromArgb(255, 250, 190, 145)
$end = [System.Drawing.Color]::FromArgb(255, 226, 82, 48)
$brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush -ArgumentList $rect, $start, $end, 45
$graphics.FillRectangle($brush, $rect)

$font = New-Object System.Drawing.Font -ArgumentList "Segoe UI", 430, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
$format = New-Object System.Drawing.StringFormat
$format.Alignment = [System.Drawing.StringAlignment]::Center
$format.LineAlignment = [System.Drawing.StringAlignment]::Center

$textRect = New-Object System.Drawing.RectangleF -ArgumentList 0, 0, $size, $size
$graphics.DrawString("10", $font, [System.Drawing.Brushes]::White, $textRect, $format)

$output = Join-Path $PSScriptRoot "..\Tien\Assets.xcassets\AppIcon.appiconset\AppIcon.png"
$bitmap.Save($output, [System.Drawing.Imaging.ImageFormat]::Png)

$graphics.Dispose()
$bitmap.Dispose()
$brush.Dispose()
$font.Dispose()

Write-Host "Icoon geschreven naar $output"
