param(
    [string]$Version = ""
)

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir
$ConfigPath = Join-Path $ScriptDir "update_config.json"
$ReleaseDir = Join-Path $ProjectRoot "mobile\build\windows\x64\runner\Release"
$DistDir = Join-Path $ProjectRoot "dist"

if (-not (Test-Path (Join-Path $ReleaseDir "myday_mobile.exe"))) {
    throw "Release build not found at $ReleaseDir. Run 'flutter build windows' first."
}

if ([string]::IsNullOrWhiteSpace($Version)) {
    if (Test-Path $ConfigPath) {
        $cfg = Get-Content -Path $ConfigPath -Raw | ConvertFrom-Json
        $Version = $cfg.current_version
    }
    else {
        $Version = "1.0.0"
    }
}

$cleanVer = ($Version -replace '^[vV]', '').Trim()
if (-not (Test-Path $DistDir)) {
    New-Item -ItemType Directory -Path $DistDir -Force | Out-Null
}

$zipName = "MyDay-Windows-x64-v$cleanVer.zip"
$zipPath = Join-Path $DistDir $zipName
if (Test-Path $zipPath) {
    Remove-Item -Path $zipPath -Force
}

Write-Host "Packaging $ReleaseDir -> $zipPath ..."
Compress-Archive -Path (Join-Path $ReleaseDir "*") -DestinationPath $zipPath -CompressionLevel Optimal

$sizeMb = [math]::Round((Get-Item $zipPath).Length / 1MB, 2)
Write-Host "Created release archive: $zipPath ($sizeMb MB)"
Write-Host "Upload this .zip to GitHub Releases with tag: v$cleanVer"
