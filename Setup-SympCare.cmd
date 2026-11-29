@echo off
title SympCare setup
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Setup-SympCare.ps1" %*
echo.
pause
