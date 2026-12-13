@echo off
title MyDay - Launch on iPhone
cd /d "%~dp0"

echo =====================================================================
echo                 MyDay iPhone Runner (via xcross)
echo =====================================================================
echo.

:: 1. Launch Laravel API Backend in separate window
echo [1/3] Starting Laravel API Backend (Port 8080)...
start "MyDay Backend API (Port 8080)" cmd /k "cd /d %~dp0backend && php artisan serve --host=0.0.0.0 --port=8080"

:: 2. Launch xcross tunnel with Administrator prompt
echo [2/3] Launching xcross tunnel as Administrator...
start "" "%~dp0start_xcross_tunnel.bat"

echo.
echo =====================================================================
echo Please make sure:
echo   - iPhone is UNLOCKED and screen stays ON.
echo   - You tapped "Trust This Computer" and entered your passcode.
echo   - You clicked "Yes" on the Windows Administrator prompt.
echo =====================================================================
echo.
echo [3/3] Ready to build and launch Flutter app on your iPhone.
pause

echo.
echo Launching xcross flutter run...
cd /d "%~dp0mobile"
xcross flutter run
pause
