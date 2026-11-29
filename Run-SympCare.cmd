@echo off
title SympCare
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Run-SympCare.ps1"
echo.
pause
