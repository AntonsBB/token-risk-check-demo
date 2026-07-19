param(
    [string]$OutputDir = (Join-Path $PSScriptRoot "dist")
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Speech

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
$slides = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot "slides.json") | ConvertFrom-Json

$ffmpeg = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\Gyan.FFmpeg_*" -Recurse -Filter ffmpeg.exe |
    Select-Object -First 1 -ExpandProperty FullName
$ffprobe = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\Gyan.FFmpeg_*" -Recurse -Filter ffprobe.exe |
    Select-Object -First 1 -ExpandProperty FullName
if (-not $ffmpeg -or -not $ffprobe) {
    throw "FFmpeg installation was not found"
}

function New-Brush([string]$hex) {
    return [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml($hex))
}

function Draw-TextBlock($graphics, [string]$text, $font, $brush, [float]$x, [float]$y, [float]$w, [float]$h) {
    $format = [System.Drawing.StringFormat]::new()
    $format.Trimming = [System.Drawing.StringTrimming]::EllipsisWord
    $format.FormatFlags = [System.Drawing.StringFormatFlags]::LineLimit
    $rect = [System.Drawing.RectangleF]::new($x, $y, $w, $h)
    $graphics.DrawString($text, $font, $brush, $rect, $format)
    $format.Dispose()
}

$background = New-Brush "#07111F"
$panel = New-Brush "#0D1B2D"
$white = New-Brush "#F7FAFC"
$muted = New-Brush "#A7B6C8"
$cyan = New-Brush "#36D7E8"
$yellow = New-Brush "#F7C948"
$green = New-Brush "#45E0A8"
$linePen = [System.Drawing.Pen]::new([System.Drawing.ColorTranslator]::FromHtml("#1D344D"), 2)
$cyanPen = [System.Drawing.Pen]::new([System.Drawing.ColorTranslator]::FromHtml("#36D7E8"), 5)

$fontKicker = [System.Drawing.Font]::new("Segoe UI Semibold", 20)
$fontTitle = [System.Drawing.Font]::new("Segoe UI Semibold", 48)
$fontSubtitle = [System.Drawing.Font]::new("Segoe UI", 25)
$fontBody = [System.Drawing.Font]::new("Segoe UI", 27)
$fontTerminal = [System.Drawing.Font]::new("Consolas", 18)
$fontFooter = [System.Drawing.Font]::new("Segoe UI", 16)

$segmentPaths = @()
$synth = [System.Speech.Synthesis.SpeechSynthesizer]::new()
$synth.Rate = 1
$synth.Volume = 100

for ($index = 0; $index -lt $slides.Count; $index++) {
    $slide = $slides[$index]
    $number = "{0:D2}" -f ($index + 1)
    $png = Join-Path $OutputDir "slide-$number.png"
    $wav = Join-Path $OutputDir "voice-$number.wav"
    $mp4 = Join-Path $OutputDir "segment-$number.mp4"

    $bitmap = [System.Drawing.Bitmap]::new(1600, 900)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $graphics.FillRectangle($background, 0, 0, 1600, 900)
    $graphics.FillRectangle($cyan, 70, 65, 10, 48)
    $graphics.DrawString([string]$slide.kicker, $fontKicker, $cyan, 105, 70)
    Draw-TextBlock $graphics ([string]$slide.title) $fontTitle $white 70 150 1460 120
    Draw-TextBlock $graphics ([string]$slide.subtitle) $fontSubtitle $muted 74 270 1450 90

    if ($slide.terminal) {
        $graphics.FillRectangle($panel, 70, 365, 1460, 435)
        $graphics.DrawRectangle($linePen, 70, 365, 1460, 435)
        $graphics.FillEllipse($cyan, 98, 390, 14, 14)
        $graphics.FillEllipse($yellow, 124, 390, 14, 14)
        $graphics.FillEllipse($green, 150, 390, 14, 14)
        Draw-TextBlock $graphics ([string]$slide.terminal) $fontTerminal $white 105 425 1370 345
    } else {
        $y = 400
        foreach ($bullet in $slide.bullets) {
            $graphics.DrawLine($cyanPen, 80, $y + 21, 108, $y + 21)
            Draw-TextBlock $graphics ([string]$bullet) $fontBody $white 135 $y 1370 75
            $y += 92
        }
    }

    $footer = "token-risk-check   |   pull request #93   |   slide $($index + 1)/$($slides.Count)"
    $graphics.DrawString($footer, $fontFooter, $muted, 72, 845)
    $bitmap.Save($png, [System.Drawing.Imaging.ImageFormat]::Png)
    $graphics.Dispose()
    $bitmap.Dispose()

    $synth.SetOutputToWaveFile($wav)
    $synth.Speak([string]$slide.narration)
    $synth.SetOutputToNull()

    $durationRaw = & $ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 $wav
    $duration = [Math]::Ceiling([double]$durationRaw + 1.0)
    & $ffmpeg -hide_banner -loglevel error -y -loop 1 -framerate 30 -i $png -i $wav -af "apad=pad_dur=1" -t $duration -vf "scale=1600:900,format=yuv420p" -c:v libx264 -preset medium -crf 20 -c:a aac -b:a 160k -movflags +faststart $mp4
    if ($LASTEXITCODE -ne 0) {
        throw "FFmpeg failed for slide $number"
    }
    $segmentPaths += $mp4
}

$synth.Dispose()
$concat = Join-Path $OutputDir "concat.txt"
$segmentPaths | ForEach-Object { "file '$($_.Replace("'", "''"))'" } | Set-Content -LiteralPath $concat -Encoding ascii
$final = Join-Path $OutputDir "token-risk-check-demo.mp4"
& $ffmpeg -hide_banner -loglevel error -y -f concat -safe 0 -i $concat -c copy -movflags +faststart $final
if ($LASTEXITCODE -ne 0) {
    throw "FFmpeg concat failed"
}

$finalDuration = & $ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 $final
$finalItem = Get-Item -LiteralPath $final
[pscustomobject]@{
    Path = $finalItem.FullName
    Seconds = [Math]::Round([double]$finalDuration, 2)
    Bytes = $finalItem.Length
    SHA256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $final).Hash
} | ConvertTo-Json -Compress
