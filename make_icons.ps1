$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$outDir = Join-Path $PSScriptRoot "icons"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Draw-Backdrop($g, [int]$size) {
    $g.Clear([System.Drawing.Color]::FromArgb(255, 22, 10, 14))
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddEllipse(-$size * 0.2, -$size * 0.2, $size * 1.4, $size * 1.4)
    $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush($path)
    $pgb.CenterColor = [System.Drawing.Color]::FromArgb(255, 78, 28, 38)
    $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(255, 20, 8, 12))
    $g.FillRectangle($pgb, 0, 0, $size, $size)
    $pgb.Dispose()
    $path.Dispose()

    # Crisp double antique-gold frame
    $pOuter = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(175, 240, 198, 92), [float]($size * 0.016))
    $m = $size * 0.08
    $g.DrawRectangle($pOuter, $m, $m, $size - $m * 2, $size - $m * 2)
    $pOuter.Dispose()

    # Subtle 2x2 geometric checker watermark
    $tile = $size * 0.16
    $cx = $size * 0.5
    $cy = $size * 0.5
    $bLight = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(24, 248, 228, 180))
    $g.FillRectangle($bLight, $cx - $tile, $cy - $tile, $tile, $tile)
    $g.FillRectangle($bLight, $cx, $cy, $tile, $tile)
    $bLight.Dispose()
}

function Draw-GambitoIcon([int]$size, [bool]$withBg, [bool]$mono) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

    if ($withBg) {
        Draw-Backdrop $g $size
    } else {
        $g.Clear([System.Drawing.Color]::Transparent)
    }

    $cx = $size * 0.5
    $cy = $size * 0.5
    $r = $size * 0.34

    $goldColor = if ($mono) { [System.Drawing.Color]::White } else { [System.Drawing.Color]::FromArgb(255, 240, 198, 92) }
    $ivoryColor = if ($mono) { [System.Drawing.Color]::White } else { [System.Drawing.Color]::FromArgb(255, 245, 241, 232) }
    $darkColor = if ($mono) { [System.Drawing.Color]::FromArgb(255, 0, 0, 0) } else { [System.Drawing.Color]::FromArgb(255, 26, 32, 48) }

    # Outer abstract orbital ring
    $pRing = New-Object System.Drawing.Pen($goldColor, [float]($size * 0.022))
    $g.DrawEllipse($pRing, $cx - $r * 1.12, $cy - $r * 1.12, $r * 2.24, $r * 2.24)
    $pRing.Dispose()

    # Rotated diamond sigil behind crown
    $diamond = @(
        (New-Object System.Drawing.PointF($cx, ($cy - $r * 1.02))),
        (New-Object System.Drawing.PointF(($cx + $r * 1.02), $cy)),
        (New-Object System.Drawing.PointF($cx, ($cy + $r * 1.02))),
        (New-Object System.Drawing.PointF(($cx - $r * 1.02), $cy))
    )
    $pDia = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb($(if ($mono) { 200 } else { 150 }), $goldColor.R, $goldColor.G, $goldColor.B), [float]($size * 0.014))
    $g.DrawPolygon($pDia, $diamond)
    $pDia.Dispose()

    # Stylized minimalist geometric chess crown silhouette
    $crown = @(
        (New-Object System.Drawing.PointF(($cx - $r * 0.56), ($cy + $r * 0.42))),
        (New-Object System.Drawing.PointF(($cx - $r * 0.66), ($cy - $r * 0.16))),
        (New-Object System.Drawing.PointF(($cx - $r * 0.28), ($cy + $r * 0.08))),
        (New-Object System.Drawing.PointF($cx, ($cy - $r * 0.50))),
        (New-Object System.Drawing.PointF(($cx + $r * 0.28), ($cy + $r * 0.08))),
        (New-Object System.Drawing.PointF(($cx + $r * 0.66), ($cy - $r * 0.16))),
        (New-Object System.Drawing.PointF(($cx + $r * 0.56), ($cy + $r * 0.42)))
    )
    $bCrown = New-Object System.Drawing.SolidBrush($ivoryColor)
    $pCrown = New-Object System.Drawing.Pen($darkColor, [float]($size * 0.02))
    $g.FillPolygon($bCrown, $crown)
    $g.DrawPolygon($pCrown, $crown)

    # Crown base bar
    $bBase = New-Object System.Drawing.SolidBrush($goldColor)
    $g.FillRectangle($bBase, $cx - $r * 0.60, $cy + $r * 0.46, $r * 1.20, $r * 0.16)
    $g.DrawRectangle($pCrown, $cx - $r * 0.60, $cy + $r * 0.46, $r * 1.20, $r * 0.16)

    # Crown jewel dot at apex
    $dotR = $r * 0.10
    $g.FillEllipse($bBase, $cx - $dotR, $cy - $r * 0.62 - $dotR, $dotR * 2, $dotR * 2)

    $bBase.Dispose()
    $bCrown.Dispose()
    $pCrown.Dispose()
    $g.Dispose()
    return $bmp
}

function Save-Icon([string]$name, [int]$size, [bool]$withBg, [bool]$mono) {
    $bmp = Draw-GambitoIcon $size $withBg $mono
    $bmp.Save((Join-Path $outDir $name), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

foreach ($s in @(48, 72, 96, 144, 192)) {
    Save-Icon "icon_$s.png" $s $true $false
}
foreach ($s in @(108, 162, 216, 324, 432)) {
    Save-Icon "fg_$s.png" $s $false $false
    Save-Icon "mono_$s.png" $s $false $true
    $bmp = New-Object System.Drawing.Bitmap($s, $s, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    Draw-Backdrop $g $s
    $g.Dispose()
    $bmp.Save((Join-Path $outDir "bg_$s.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}
Save-Icon "splash_432.png" 432 $false $false
Write-Output "Generated Gambito icons in $outDir"
