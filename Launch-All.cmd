@echo off
echo ========================================================
echo   Launching SympCare FYP: Backend API + Web App
echo ========================================================
echo 1. Starting FastAPI Backend on http://127.0.0.1:8000 ...
start "SympCare Backend (API)" cmd /c "%~dp0Start-Backend.cmd"
echo Waiting for backend to initialize...
timeout /t 3 /nobreak >nul
echo 2. Starting Flutter Frontend on http://127.0.0.1:8080 ...
start "SympCare Web Frontend" cmd /c "%~dp0Preview-Web.cmd"
echo ========================================================
echo   Application is now running!
echo   Frontend: http://127.0.0.1:8080
echo   API Docs: http://127.0.0.1:8000/docs
echo ========================================================

