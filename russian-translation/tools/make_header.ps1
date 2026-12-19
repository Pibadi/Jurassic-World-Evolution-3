# Рисует шапку окна установщика (pkg\scripts\header.jpg): тёмные джунгли, силуэты листьев и тёплый свет справа.
# Без логотипов и кадров игры — всё нарисовано кодом.
Add-Type -AssemblyName System.Drawing
$w = 1440; $h = 340
$bmp = New-Object Drawing.Bitmap $w, $h
$g = [Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'
$rect = New-Object Drawing.Rectangle 0, 0, $w, $h
$bg = New-Object Drawing.Drawing2D.LinearGradientBrush $rect, ([Drawing.Color]::FromArgb(10, 26, 18)), ([Drawing.Color]::FromArgb(30, 58, 36)), 0.0
$g.FillRectangle($bg, $rect)
# тёплое пятно света справа
$glow = New-Object Drawing.Drawing2D.GraphicsPath; $glow.AddEllipse(820, -260, 900, 760)
$pb = New-Object Drawing.Drawing2D.PathGradientBrush $glow; $pb.CenterColor = [Drawing.Color]::FromArgb(150, 242, 178, 60); $pb.SurroundColors = @([Drawing.Color]::FromArgb(0, 242, 178, 60))
$g.FillPath($pb, $glow)
$rnd = New-Object Random 7
# лист: изогнутая капля вдоль стебля
function Draw-Leaf([single]$x, [single]$y, [single]$len, [single]$ang, [int]$a, [int]$shade) {
  $p = New-Object Drawing.Drawing2D.GraphicsPath
  $p.AddBezier(0, 0, $len * 0.3, - $len * 0.22, $len * 0.75, - $len * 0.16, $len, 0)
  $p.AddBezier($len, 0, $len * 0.75, $len * 0.16, $len * 0.3, $len * 0.22, 0, 0)
  $mx = New-Object Drawing.Drawing2D.Matrix; $mx.Translate($x, $y); $mx.Rotate($ang); $p.Transform($mx)
  $c = [Drawing.Color]::FromArgb($a, 8 + $shade, 30 + $shade * 2, 16 + $shade)
  $script:g.FillPath((New-Object Drawing.SolidBrush $c), $p)
}
# папоротники по нижнему краю и слева
for ($i = 0; $i -lt 26; $i++) {
  $x = $rnd.Next(-80, 760); $y = $h + $rnd.Next(-30, 40); $base = $rnd.Next(-150, -30)
  for ($k = 0; $k -lt 9; $k++) {
    $len = 60 + $rnd.Next(0, 120); $ang = $base + $rnd.Next(-25, 25)
    Draw-Leaf $x $y $len $ang (90 + $rnd.Next(0, 120)) ($rnd.Next(0, 18))
  }
}
# свисающие сверху листья
for ($i = 0; $i -lt 14; $i++) {
  $x = $rnd.Next(-40, $w); $y = $rnd.Next(-40, 10)
  for ($k = 0; $k -lt 5; $k++) { Draw-Leaf $x $y (70 + $rnd.Next(0, 90)) (40 + $rnd.Next(0, 100)) (70 + $rnd.Next(0, 90)) ($rnd.Next(0, 12)) }
}
# затемнение слева под текст
$sr = New-Object Drawing.Rectangle 0, 0, 1000, $h; $shade = New-Object Drawing.Drawing2D.LinearGradientBrush $sr, ([Drawing.Color]::FromArgb(170, 6, 14, 10)), ([Drawing.Color]::FromArgb(0, 6, 14, 10)), 0.0
$g.FillRectangle($shade, (New-Object Drawing.Rectangle 0, 0, 999, $h))
$g.Dispose()
$out = Join-Path (Split-Path $PSScriptRoot) 'pkg\scripts\header.jpg'
$enc = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$ep = New-Object Drawing.Imaging.EncoderParameters 1; $ep.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 90L
$bmp.Save($out, $enc, $ep); $bmp.Dispose()
"header: $out"
