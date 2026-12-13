@echo off
title MyDay - Start xcross tunnel for iPhone
cd /d "%~dp0"

:: Check for Administrator privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [INFO] Administrator rights required for iOS RSD Tunnel. Requesting elevation...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo =====================================================================
echo           MyDay - xcross iOS RSD Tunnel [ADMINISTRATOR]
echo =====================================================================
echo.
echo Make sure:
echo  1. Your iPhone is plugged in via USB cable.
echo  2. Your iPhone is UNLOCKED.
echo  3. You have tapped "Trust This Computer" on your iPhone screen.
echo  4. Developer Mode is ON in Settings - Privacy ^& Security.
echo.
echo Starting xcross tunnel now...
echo =====================================================================
echo.

xcross tunnel
pause
