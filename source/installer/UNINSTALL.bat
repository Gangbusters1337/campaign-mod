@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Titanfall-Campaign-Installer.ps1" -Action Uninstall
set "EXIT_CODE=%ERRORLEVEL%"
exit /b %EXIT_CODE%
