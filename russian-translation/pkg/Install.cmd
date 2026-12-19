@echo off
setlocal
set "PSModulePath="
rem Opens the setup window of the Russian translation for Jurassic World Evolution 3.
rem Without the window: Install.cmd -GamePath "D:\SteamLibrary\steamapps\common\Jurassic World Evolution 3"
if not exist "%~dp0scripts\window.ps1" goto unpack
if not exist "%~dp0files\manifest.json" goto unpack
if not "%~1"=="" goto console
start "JWE3 RU" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0scripts\window.ps1"
exit /b 0
:console
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install.ps1" %*
set code=%errorlevel%
echo.
pause
exit /b %code%
:unpack
chcp 65001 >nul
echo.
echo   Сначала распакуйте архив целиком, потом запустите Install.cmd из распакованной папки.
echo   Щёлкните по архиву правой кнопкой и выберите «Извлечь все».
echo.
pause
exit /b 1
