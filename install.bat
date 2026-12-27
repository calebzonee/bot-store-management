@echo off
chcp 65001 >nul
title Bot Store Management - Setup
REM Work from the bot folder: "Run as administrator" starts in System32, and a \\server\share folder
REM starts in C:\Windows (cmd cannot sit in a UNC path; pushd maps a drive letter for it).
pushd "%~dp0"

REM Safe to run any time: each step checks first and only installs what is missing or outdated.
REM run.bat calls it as "install.bat auto" when setup is missing: no pause at the end then.

REM Python installed when the machine has none. Keep it on a line that still gets Windows installers:
REM security-only lines (3.12, 3.13 since 2026) ship patches as source only, so their last installer stays unpatched.
REM Per-user install: no admin needed. PY_HOME is where that installer puts it (PythonXYY must match PY_VER).
set "PY_VER=3.14.11"
set "PY_URL=https://www.python.org/ftp/python/%PY_VER%/python-%PY_VER%-amd64.exe"
set "PY_HOME=%LOCALAPPDATA%\Programs\Python\Python314"
set "PY_SETUP=%TEMP%\python-%PY_VER%-amd64.exe"

echo ============================================
echo   Bot Store Management - Setup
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
        echo     Installing Python %PY_VER%, a progress window opens: wait 1-2 minutes...
        REM InstallLauncherAllUsers defaults to 1, which needs admin: keep the whole install per-user.
        REM /passive shows the installer's progress bar but asks nothing.
        "%PY_SETUP%" /passive InstallAllUsers=0 InstallLauncherAllUsers=0 PrependPath=1 Include_launcher=1 Include_test=0
    )
    REM Put Python on the user PATH for later windows, in case the installer did not.
    powershell -NoProfile -Command "$p=[Environment]::GetEnvironmentVariable('Path','User'); if (($p -split ';' | ForEach-Object { $_.TrimEnd('\') }) -notcontains '%PY_HOME%') { [Environment]::SetEnvironmentVariable('Path', '%PY_HOME%;%PY_HOME%\Scripts;' + $p, 'User') }"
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
REM The bot keeps its own libraries in .venv: other Python apps, or the other bot, cannot break or change them.
REM The machine's Python is only used to create it; every step below runs the .venv one.
set "PY=.venv\Scripts\python.exe"
"%PY%" --version >nul 2>&1
if errorlevel 1 (
    echo     Creating the bot's own environment in .venv...
    REM --clear: a .venv whose base Python was removed or upgraded is rebuilt from scratch.
    python -m venv --clear .venv
    if errorlevel 1 (
        echo [ERROR] Could not create .venv.
        pause
        exit /b 1
    )
)
echo     [OK] Using .venv

REM [2/4] Git, then pull the latest code. Optional: the bot runs without it, only without updates.
echo.
echo [2/4] Checking Git and updating code...
git --version >nul 2>&1
if errorlevel 1 (
    winget --version >nul 2>&1
    if errorlevel 1 (
        echo     [WARN] Git not found and winget missing: the bot runs, but will not auto-update.
    ) else (
        REM Git installs for all users: winget raises the Windows admin prompt itself.
        echo     Git not found, installing it. Windows will ask for admin permission: click Yes...
        winget install --id Git.Git -e --silent --accept-package-agreements --accept-source-agreements
        if errorlevel 1 echo     [WARN] Git install failed: the bot runs, but will not auto-update.
        REM This window's PATH predates the install.
        set "PATH=%ProgramFiles%\Git\cmd;%PATH%"
    )
)
git --version >nul 2>&1
if not errorlevel 1 (
    git pull
    if errorlevel 1 echo     [WARN] Git pull failed, continuing with current code.
)

echo.
echo [3/4] Installing Python dependencies...
REM Ask pip first: when all is there, a real install only prints a wall of "Requirement already satisfied".
set "NEED_PIP="
"%PY%" -m pip install -r requirements.txt --dry-run --disable-pip-version-check > "%TEMP%\bot-pip-check.txt" 2>&1
if errorlevel 1 set "NEED_PIP=1"
findstr /b /c:"Would install" "%TEMP%\bot-pip-check.txt" >nul && set "NEED_PIP=1"
if defined NEED_PIP (
    REM Not --quiet: pip shows each package and a download bar (percent, speed), so the user sees it is still working.
    "%PY%" -m pip install -r requirements.txt --disable-pip-version-check
    if errorlevel 1 (
        echo [ERROR] Dependency installation failed!
        pause
        exit /b 1
    )
) else (
    echo     All packages already installed
)
REM The same check run.bat makes: setup must leave it passing.
"%PY%" -c "import playwright" >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Playwright still missing after install!
    pause
    exit /b 1
)
echo     Dependencies OK

echo.
echo [4/4] Installing Chromium browser for Playwright...
"%PY%" -m playwright install chromium
if errorlevel 1 (
    echo [ERROR] Chromium installation failed!
    pause
    exit /b 1
)
echo     Chromium OK

echo.
echo ============================================
echo   Setup complete!
echo ============================================
echo.
REM Run on its own: start the bot straight away. From run.bat ("auto"): return, run.bat goes on to the bot.
if /i not "%~1"=="auto" (
    echo Starting the bot...
    echo.
    call "%~dp0run.bat"
)
