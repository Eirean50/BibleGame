param([string]$FfmpegPath = 'ffmpeg')
$projectRoot = Split-Path -Parent $PSScriptRoot
$sourceVideo = Join-Path $projectRoot 'assets/images/prepared/boardark.mp4'
$outputVideo = Join-Path $projectRoot 'assets/images/prepared/boardark-enhanced.mp4'
# Two-pass loudness normalization, preserving the supplied picture bit-for-bit.
$measurement = (& $FfmpegPath -hide_banner -nostdin -i $sourceVideo -vn -af 'loudnorm=I=-16:TP=-1.5:LRA=11:print_format=json' -f null NUL 2>&1 | Out-String)
if ($LASTEXITCODE -ne 0) { throw 'Could not measure boarding audio.' }
$start = $measurement.LastIndexOf('{')
$end = $measurement.IndexOf('}', $start)
$stats = $measurement.Substring($start, $end - $start + 1) | ConvertFrom-Json
$filter = "loudnorm=I=-16:TP=-1.5:LRA=11:measured_I=$($stats.input_i):measured_TP=$($stats.input_tp):measured_LRA=$($stats.input_lra):measured_thresh=$($stats.input_thresh):offset=$($stats.target_offset):linear=true:print_format=json"
& $FfmpegPath -hide_banner -nostdin -y -i $sourceVideo -map 0:v:0 -map 0:a:0 -c:v copy -af $filter -c:a aac -b:a 192k -ar 48000 -movflags +faststart $outputVideo
if ($LASTEXITCODE -ne 0) { throw 'Could not write enhanced boarding video.' }
