@echo off
title Publish MyDay Desktop to GitHub Releases
cd /d "E:\NUM\Myday-project"

echo ==============================================================
echo  Step 1: Sign in to GitHub (opens browser once if not logged in)
echo ==============================================================
gh auth status >nul 2>&1
if errorlevel 1 (
    gh auth login --web --git-protocol https
    if errorlevel 1 (
        echo [!] GitHub login cancelled or failed.
        pause
        exit /b 1
    )
)

echo.
echo ==============================================================
echo  Step 2: Create repo mengtheth53-code/myday-desktop and push
echo ==============================================================
gh repo view mengtheth53-code/myday-desktop >nul 2>&1
if errorlevel 1 (
    gh repo create mengtheth53-code/myday-desktop --public --source=. --remote=origin --push
) else (
    git push -u origin main
)

echo.
echo ==============================================================
echo  Step 3: Push tag v1.0.0 and publish Release v1.0.0 (.zip)
echo ==============================================================
git push origin v1.0.0
gh release view v1.0.0 --repo mengtheth53-code/myday-desktop >nul 2>&1
if errorlevel 1 (
    gh release create v1.0.0 "dist\MyDay-Windows-x64-v1.0.0.zip" --repo mengtheth53-code/myday-desktop --title "MyDay Desktop v1.0.0" --notes "Initial offline SQLite Windows Desktop release with My Job (ABA Small Business Loan Pipeline) and Auto-Updater."
)

echo.
echo [OK] Done! Auto-Updater is now live on https://github.com/mengtheth53-code/myday-desktop/releases
pause
