@echo off
chcp 65001 >nul
title Bot Store Management
REM Work from the bot folder: "Run as administrator" starts in System32, and a \\server\share folder
REM starts in C:\Windows (cmd cannot sit in a UNC path; pushd maps a drive letter for it).
pushd "%~dp0"

REM Python or Playwright missing: run the setup here instead of sending the user to it.
REM "call" keeps this window, so the PATH install.bat sets is seen below.
set "NEED_SETUP="
python --version >nul 2>&1 || set "NEED_SETUP=1"
if not defined NEED_SETUP python -c "import playwright" >nul 2>&1 || set "NEED_SETUP=1"
if defined NEED_SETUP (
    echo Python or Playwright not found in this window, running install.bat...
    call "%~dp0install.bat" auto
    if errorlevel 1 exit /b 1
)

REM Pull latest code
git --version >nul 2>&1
if %errorlevel% neq 0 (
    echo [WARN] Git not found, skipping update.
) else (
    echo Updating code...
    git pull
    if %errorlevel% neq 0 (
        echo [WARN] Git pull failed, continuing with current code.
    )
)

REM Install/update dependencies after pull
echo Installing dependencies...
python -m pip install -r requirements.txt --quiet
if %errorlevel% neq 0 (
    echo [WARN] pip install failed, continuing with existing packages.
)

REM Show version (last commit)
git log -1 --format="Version: %%h - %%s (%%ci)" 2>nul
echo.

REM Create data directories if they do not exist
if not exist "data" mkdir data
if not exist "data\error" mkdir data\error

python main.py
echo.
pause
