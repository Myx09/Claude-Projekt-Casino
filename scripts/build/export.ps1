# Exportiert das Spiel fuer die angegebenen Plattformen (Web, Windows, Linux, Android).
# Beispiel:  powershell -File scripts/build/export.ps1 Web Windows
# Voraussetzungen: Godot 4.8 + Export-Vorlagen (siehe ../tools), fuer Android zusaetzlich JDK 17,
# Android-SDK und die Umgebungsvariablen GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD.
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Platforms)
if (-not $Platforms) { $Platforms = @("Web", "Windows", "Linux", "Android") }
$ErrorActionPreference = "Continue"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$godot = if ($env:GODOT_CONSOLE) { $env:GODOT_CONSOLE } else { "Godot_v4.8-stable_win64_console.exe" }
$targets = @{
    "Web"     = "builds/web/index.html"
    "Windows" = "builds/windows/GoldenLoungeCasino.exe"
    "Linux"   = "builds/linux/GoldenLoungeCasino.x86_64"
    "Android" = "builds/android/GoldenLoungeCasino.apk"
}
Push-Location $root
$imp = & $godot --headless --path . --import 2>&1 | Out-String
$errs = ($imp -split "`n") | Where-Object { $_ -match "Parse Error|Compile Error" }
if ($errs) { $errs; Write-Host "Abbruch: Skriptfehler"; Pop-Location; exit 1 }
foreach ($p in $Platforms) {
    $out = $targets[$p]
    New-Item -ItemType Directory -Force (Split-Path -Parent $out) | Out-Null
    Write-Host "== Export $p -> $out"
    $log = & $godot --headless --path . --export-release $p $out 2>&1 | Out-String
    ($log -split "`n") | Where-Object { $_ -match "ERROR|WARNING|error" -and $_ -notmatch "savepack" } | Select-Object -First 15
    if (Test-Path $out) { Write-Host "   OK ($([math]::Round((Get-Item $out).Length / 1MB, 1)) MB)" } else { Write-Host "   FEHLGESCHLAGEN" }
}
Pop-Location
