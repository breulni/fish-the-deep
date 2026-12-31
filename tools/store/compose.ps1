# Turns a real Studio capture into a store picture: crops to size, adds contrast, and draws a big outlined title.
# powershell -File tools/store/compose.ps1 -In shot.png -Out assets/store/thumb-1.png -W 1920 -H 1080 -Text "DON'T GET|LEFT BEHIND!"
param(
	[Parameter(Mandatory)][string]$In,
	[Parameter(Mandatory)][string]$Out,
	[int]$W = 1920,
	[int]$H = 1080,
	[string]$Text = '',
	[string]$Color = '#FFD45A',
	[double]$Size = 0.17,      # height of a line against the picture
	[double]$X = 0.04, [double]$Y = 0.05,
	[double]$CropX = 0.5, [double]$CropY = 0.5, [double]$Zoom = 1,
	[double]$Contrast = 1.12, [double]$Light = 0.02
)
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Image]::FromFile((Resolve-Path $In))
$bmp = New-Object System.Drawing.Bitmap $W, $H
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'
$scale = [math]::Min($src.Width / $W, $src.Height / $H) / $Zoom
$cw = $W * $scale; $ch = $H * $scale
$cx = ($src.Width - $cw) * $CropX; $cy = ($src.Height - $ch) * $CropY
$t = [single]((1 - $Contrast) / 2 + $Light); $c = [single]$Contrast
$m = New-Object System.Drawing.Imaging.ColorMatrix
$m.Matrix00 = $c; $m.Matrix11 = $c; $m.Matrix22 = $c; $m.Matrix40 = $t; $m.Matrix41 = $t; $m.Matrix42 = $t
$attr = New-Object System.Drawing.Imaging.ImageAttributes
$attr.SetColorMatrix($m); $attr.SetWrapMode('TileFlipXY')
$g.DrawImage($src, (New-Object System.Drawing.Rectangle 0, 0, $W, $H), [single]$cx, [single]$cy, [single]$cw, [single]$ch, 'Pixel', $attr)
if ($Text) {
	$family = New-Object System.Drawing.FontFamily 'Arial Black'
	$em = [single]($H * $Size); $top = [single]($H * $Y)
	foreach ($line in $Text.Split('|')) {
		$path = New-Object System.Drawing.Drawing2D.GraphicsPath
		$path.AddString($line, $family, 0, $em, (New-Object System.Drawing.PointF ([single]($W * $X)), $top), [System.Drawing.StringFormat]::GenericTypographic)
		$shadow = $path.Clone(); $move = New-Object System.Drawing.Drawing2D.Matrix; $move.Translate($em * 0.05, $em * 0.07); $shadow.Transform($move)
		$dark = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 18, 20, 28)), ([single]($em * 0.2)); $dark.LineJoin = 'Round'
		$g.DrawPath($dark, $shadow); $g.DrawPath($dark, $path)
		$g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml($Color))), $path)
		$top += $em * 1.08
	}
}
$dir = Split-Path -Parent $Out; if ($dir) { New-Item -ItemType Directory -Force $dir | Out-Null }
$bmp.Save([IO.Path]::GetFullPath([IO.Path]::Combine((Get-Location).Path, $Out)), [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose(); $src.Dispose()
"$Out $W x $H"
