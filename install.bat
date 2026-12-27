@echo off
chcp 65001 >nul
title Bot Store Management - Setup

REM Python installed when the machine has none. Keep it on a line that still gets Windows installers:
REM security-only lines (3.12, 3.13 since 2026) ship patches as source only, so their last installer stays unpatched.
REM Per-user install: no admin needed. PY_HOME is where that installer puts it (PythonXYY must match PY_VER).
set "PY_VER=3.14.11"
set "PY_URL=https://www.python.org/ftp/python/%PY_VER%/python-%PY_VER%-amd64.exe"
set "PY_HOME=%LOCALAPPDATA%\Programs\Python\Python314"
set "PY_SETUP=%TEMP%\python-%PY_VER%-amd64.exe"

echo ============================================
echo   Bot Store Management - First-time Setup
echo ============================================
echo.

REM [1/4] Python. The Microsoft Store alias also answers "python" and fails, so test it by running it.
echo [1/4] Checking Python...
python --version >nul 2>&1
if errorlevel 1 (
    if not exist "%PY_HOME%\python.exe" (
        echo     Python not found, downloading Python %PY_VER%...
        curl.exe -L --fail -o "%PY_SETUP%" "%PY_URL%"
        if errorlevel 1 (
            echo [ERROR] Download failed. Check the internet connection and run install.bat again.
            pause
            exit /b 1
        )
        echo     Installing Python %PY_VER%, please wait 1-2 minutes...
        "%PY_SETUP%" /quiet InstallAllUsers=0 PrependPath=1 Include_launcher=1 Include_test=0
    )
    REM Put Python on the user PATH for later windows, in case the installer did not.
    powershell -NoProfile -Command "$p=[Environment]::GetEnvironmentVariable('Path','User'); if (($p -split ';') -notcontains '%PY_HOME%') { [Environment]::SetEnvironmentVariable('Path', '%PY_HOME%;%PY_HOME%\Scripts;' + $p, 'User') }"
    REM And on this window's PATH, which does not see the change above.
    set "PATH=%PY_HOME%;%PY_HOME%\Scripts;%PATH%"
)
python --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Python setup failed.
    echo Install it by hand from https://www.python.org/downloads/windows/
    echo and check "Add python.exe to PATH", then run install.bat again.
    pause
    exit /b 1
)
for /f "tokens=*" %%v in ('python --version') do echo     [OK] Found %%v

REM [2/4] Git, used by run.bat to update the code. Optional: the bot runs without it.
echo.
echo [2/4] Checking Git...
git --version >nul 2>&1
if errorlevel 1 (
    winget --version >nul 2>&1
    if errorlevel 1 (
        echo     [WARN] Git not found and winget missing: the bot runs, but will not auto-update.
    ) else (
        echo     Git not found, installing it. Click Yes if Windows asks for permission...
        winget install --id Git.Git -e --silent --accept-package-agreements --accept-source-agreements
        if errorlevel 1 echo     [WARN] Git install failed: the bot runs, but will not auto-update.
    )
) else (
    echo     [OK] Git found
)

echo.
echo [3/4] Installing Python dependencies...
python -m pip install -r requirements.txt --quiet
if errorlevel 1 (
    echo [ERROR] Dependency installation failed!
    pause
    exit /b 1
)
echo     Dependencies OK

echo.
echo [4/4] Installing Chromium browser for Playwright...
python -m playwright install chromium
if errorlevel 1 (
    echo [ERROR] Chromium installation failed!
    pause
    exit /b 1
)
echo     Chromium OK

echo.
echo ============================================
echo   Setup complete!
echo   You can now run the bot using: run.bat
echo   (open run.bat from Explorer or a NEW cmd window)
echo ============================================
echo.
pause
