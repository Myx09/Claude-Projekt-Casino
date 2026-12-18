# Erzeugt alle Sounds (WAV) und konvertiert sie nach OGG Vorbis in assets/audio.
# Voraussetzung: python und ffmpeg im PATH (siehe ../tools/env.ps1)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$tmp = Join-Path $env:TEMP "casino_audio_wav"
python -I (Join-Path $PSScriptRoot "gen_audio.py") $tmp
Get-ChildItem $tmp -Filter *.wav | ForEach-Object {
    $isMusic = $_.BaseName.StartsWith("music_")
    $sub = if ($isMusic) { "music" } else { "sfx" }
    $q = if ($isMusic) { "4" } else { "5" }
    $out = Join-Path $root "assets/audio/$sub/$($_.BaseName).ogg"
    ffmpeg -loglevel error -y -i $_.FullName -c:a libvorbis -q:a $q $out
}
Write-Host "Audio fertig."
