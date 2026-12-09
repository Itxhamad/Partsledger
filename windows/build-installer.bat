@echo off
title Build PartsLedger installer
cd /d "%~dp0"
where node >nul 2>nul
if errorlevel 1 (
  echo Node.js is not installed. Install the LTS version from https://nodejs.org then run this file again.
  pause & exit /b 1
)
echo Installing build tools (needs internet, first time only)...
call npm install
if errorlevel 1 ( echo npm install failed. & pause & exit /b 1 )
echo Building the Windows installer and portable app...
call npm run dist
if errorlevel 1 ( echo Build failed. & pause & exit /b 1 )
echo.
echo Done. Your .exe files are in the "dist" folder.
start "" "%~dp0dist"
pause
