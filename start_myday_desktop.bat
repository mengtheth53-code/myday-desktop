@echo off
title MyDay Desktop (Auto-Update & Launch)

set "PROJECT_ROOT=%~dp0"
if not exist "%PROJECT_ROOT%updater\auto_updater.ps1" (
    set "PROJECT_ROOT=E:\NUM\Myday-project\"
)

set "UPDATER_SCRIPT=%PROJECT_ROOT%updater\auto_updater.ps1"
if exist "%UPDATER_SCRIPT%" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%UPDATER_SCRIPT%"
    exit /b %ERRORLEVEL%
)

:: Fallback direct launch if updater script is missing
set "RELEASE_DIR=%PROJECT_ROOT%mobile\build\windows\x64\runner\Release"
if exist "%RELEASE_DIR%\myday_mobile.exe" (
    cd /d "%RELEASE_DIR%"
    start "" "%RELEASE_DIR%\myday_mobile.exe"
) else (
    echo [!] Could not find myday_mobile.exe in %RELEASE_DIR%
    pause
    exit /b 1
)
