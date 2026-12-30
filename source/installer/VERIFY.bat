@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Titanfall-Campaign-Installer.ps1" -Action Verify
set "EXIT_CODE=%ERRORLEVEL%"
exit /b %EXIT_CODE%
