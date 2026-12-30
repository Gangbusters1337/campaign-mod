@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Files\Titanfall-Campaign-Installer.ps1" -Action Install
set "EXIT_CODE=%ERRORLEVEL%"
exit /b %EXIT_CODE%
