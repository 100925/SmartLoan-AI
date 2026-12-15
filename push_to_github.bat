@echo off
setlocal
cd /d "%~dp0"
where git >nul 2>nul || (echo Install Git for Windows first. & exit /b 1)
where gh >nul 2>nul || (echo Install GitHub CLI: winget install --id GitHub.cli -e & exit /b 1)
gh auth status || gh auth login -h github.com -p https -w || exit /b 1
for /f "delims=" %%U in ('gh api user --jq .login') do set "GHUSER=%%U"
if not defined GHUSER exit /b 1
echo This will create a PRIVATE repository at %GHUSER%/SmartLoan-AI and push the project.
choice /M "Continue"
if errorlevel 2 exit /b 0
if exist .git (echo Existing Git repository detected. Use the README manual commands to avoid changing an existing remote. & exit /b 1)
gh repo view "%GHUSER%/SmartLoan-AI" >nul 2>nul && (echo Repository already exists. No changes made. & exit /b 1)
git init -b main || exit /b 1
git add . || exit /b 1
git -c commit.gpgsign=false commit -m "Build SmartLoan AI educational loan prediction demo" || exit /b 1
gh auth setup-git || exit /b 1
gh repo create "%GHUSER%/SmartLoan-AI" --private --source=. --remote=origin --push || exit /b 1
echo Repository created and project pushed: https://github.com/%GHUSER%/SmartLoan-AI
pause
