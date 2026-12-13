param(
    [switch]$CheckOnly,
    [switch]$NoLaunch,
    [string]$LocalZipOverride = ""
)

$ErrorActionPreference = "Stop"

# Resolve project paths
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir
$ConfigPath = Join-Path $ScriptDir "update_config.json"
$ReleaseDir = Join-Path $ProjectRoot "mobile\build\windows\x64\runner\Release"
$ExePath = Join-Path $ReleaseDir "myday_mobile.exe"
$LogPath = Join-Path $ScriptDir "updater.log"

function Write-Log {
    param([string]$Message)
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$ts] $Message"
    Write-Host $line
    Add-Content -Path $LogPath -Value $line -ErrorAction SilentlyContinue
}

function Parse-SemVer {
    param([string]$Ver)
    $clean = ($Ver -replace '^[vV]', '').Trim()
    $parts = $clean.Split('.')
    $major = if ($parts.Length -ge 1 -and ($parts[0] -as [int]) -ne $null) { [int]$parts[0] } else { 0 }
    $minor = if ($parts.Length -ge 2 -and ($parts[1] -as [int]) -ne $null) { [int]$parts[1] } else { 0 }
    $patch = if ($parts.Length -ge 3 -and ($parts[2] -as [int]) -ne $null) { [int]$parts[2] } else { 0 }
    return [Version]::new($major, $minor, $patch)
}

function Install-ZipRelease {
    param(
        [string]$ZipPath,
        [string]$NewVersion
    )

    $tempRoot = Join-Path $env:TEMP ("myday_update_" + [Guid]::NewGuid().ToString("N"))
    $extractDir = Join-Path $tempRoot "extracted"
    New-Item -ItemType Directory -Path $extractDir -Force | Out-Null

    try {
        Write-Log "Extracting update package: $ZipPath"
        Expand-Archive -Path $ZipPath -DestinationPath $extractDir -Force

        # Locate folder containing myday_mobile.exe (supports root zip or single nested folder)
        $exeMatch = Get-ChildItem -Path $extractDir -Filter "myday_mobile.exe" -Recurse | Select-Object -First 1
        if (-not $exeMatch) {
            throw "Invalid update package: myday_mobile.exe not found inside zip."
        }
        $payloadDir = $exeMatch.DirectoryName
        if (-not (Test-Path (Join-Path $payloadDir "flutter_windows.dll"))) {
            throw "Invalid update package: flutter_windows.dll missing alongside myday_mobile.exe."
        }

        # Close running app cleanly before swapping files
        $running = Get-Process -Name "myday_mobile" -ErrorAction SilentlyContinue
        if ($running) {
            Write-Log "Closing running myday_mobile.exe before applying update..."
            $running | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 1
        }

        # Atomic swap with rollback backup (.prev) — SQLite DB in AppData is never touched!
        $backupDir = "$ReleaseDir.prev"
        if (Test-Path $backupDir) {
            Remove-Item -Path $backupDir -Recurse -Force
        }

        $parentDir = Split-Path -Parent $ReleaseDir
        if (-not (Test-Path $parentDir)) {
            New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
        }

        if (Test-Path $ReleaseDir) {
            Move-Item -Path $ReleaseDir -Destination $backupDir -Force
        }

        try {
            New-Item -ItemType Directory -Path $ReleaseDir -Force | Out-Null
            Copy-Item -Path (Join-Path $payloadDir "*") -Destination $ReleaseDir -Recurse -Force
            Write-Log "Successfully installed version $NewVersion to $ReleaseDir"
        }
        catch {
            Write-Log "Install failed ($($_.Exception.Message)). Rolling back to previous version..."
            if (Test-Path $ReleaseDir) { Remove-Item -Path $ReleaseDir -Recurse -Force }
            if (Test-Path $backupDir) { Move-Item -Path $backupDir -Destination $ReleaseDir -Force }
            throw
        }

        # Persist updated version in update_config.json
        if (Test-Path $ConfigPath) {
            $cfg = Get-Content -Path $ConfigPath -Raw | ConvertFrom-Json
            $cfg.current_version = ($NewVersion -replace '^[vV]', '')
            $cfg | ConvertTo-Json -Depth 4 | Set-Content -Path $ConfigPath -Encoding UTF8
        }

        if (Test-Path $backupDir) {
            Remove-Item -Path $backupDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    finally {
        if (Test-Path $tempRoot) {
            Remove-Item -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

# --- Main Auto-Update Flow ---
if (-not (Test-Path $ConfigPath)) {
    Write-Log "Config not found at $ConfigPath. Skipping update check."
}
else {
    $config = Get-Content -Path $ConfigPath -Raw | ConvertFrom-Json
    $currentVerStr = if ($config.current_version) { $config.current_version } else { "1.0.0" }
    $currentVer = Parse-SemVer $currentVerStr
    $timeoutSec = if ($config.check_timeout_seconds) { [int]$config.check_timeout_seconds } else { 6 }

    if ($LocalZipOverride -and (Test-Path $LocalZipOverride)) {
        Write-Log "Applying local update package override: $LocalZipOverride"
        Install-ZipRelease -ZipPath $LocalZipOverride -NewVersion $currentVerStr
    }
    elseif ([string]::IsNullOrWhiteSpace($config.github_repo) -or $config.github_repo -like "YOUR_GITHUB_USERNAME/*") {
        Write-Log "GitHub repo not configured yet in updater\update_config.json (current v$currentVerStr). Launching offline..."
    }
    else {
        $apiUrl = "https://api.github.com/repos/$($config.github_repo)/releases/latest"
        Write-Log "Checking GitHub Releases ($($config.github_repo)) | Current: v$currentVerStr ..."
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $headers = @{ "User-Agent" = "MyDay-Desktop-AutoUpdater/1.0"; "Accept" = "application/vnd.github+json" }
            $release = Invoke-RestMethod -Uri $apiUrl -Headers $headers -TimeoutSec $timeoutSec -Method Get

            $latestTag = $release.tag_name
            $latestVer = Parse-SemVer $latestTag
            Write-Log "Latest GitHub Release: $latestTag (local: v$currentVerStr)"

            if ($latestVer -gt $currentVer) {
                $pattern = if ($config.asset_name_pattern) { $config.asset_name_pattern } else { "*.zip" }
                $asset = $release.assets | Where-Object { $_.name -like $pattern } | Select-Object -First 1

                if (-not $asset) {
                    Write-Log "Update $latestTag found, but no asset matched '$pattern'."
                }
                elseif ($CheckOnly) {
                    Write-Log "UPDATE_AVAILABLE: $latestTag -> $($asset.browser_download_url)"
                }
                elseif ($config.auto_install -ne $false) {
                    $dlPath = Join-Path $env:TEMP $asset.name
                    Write-Log "Downloading $($asset.name) ($([math]::Round($asset.size / 1MB, 2)) MB)..."
                    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $dlPath -Headers $headers -UseBasicParsing
                    Install-ZipRelease -ZipPath $dlPath -NewVersion $latestTag
                    Remove-Item -Path $dlPath -Force -ErrorAction SilentlyContinue
                }
            }
            else {
                Write-Log "MyDay Desktop is already up to date (v$currentVerStr)."
            }
        }
        catch {
            Write-Log "Offline or GitHub check skipped ($($_.Exception.Message)). Launching current version..."
        }
    }
}

if (-not $NoLaunch -and -not $CheckOnly) {
    if (Test-Path $ExePath) {
        Write-Log "Launching $ExePath"
        Start-Process -FilePath $ExePath -WorkingDirectory $ReleaseDir
    }
    else {
        Write-Log "ERROR: myday_mobile.exe not found at $ExePath"
        exit 1
    }
}
