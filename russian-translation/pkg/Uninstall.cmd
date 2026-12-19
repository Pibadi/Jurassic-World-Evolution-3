@echo off
setlocal
set "PSModulePath="
rem Opens the setup window focused on removing the translation.
if not "%~1"=="" goto console
start "JWE3 RU" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0scripts\window.ps1" -Remove
exit /b 0
:console
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\uninstall.ps1" %*
set code=%errorlevel%
echo.
pause
exit /b %code%
