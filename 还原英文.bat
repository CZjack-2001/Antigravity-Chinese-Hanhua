@echo off
setlocal DisableDelayedExpansion
chcp 65001 >nul
if not "%~1"=="" set "ANTIGRAVITY_TARGET_DIR=%~f1"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Antigravity.ps1" -Restore
set "rc=%errorlevel%"
pause
exit /b %rc%
