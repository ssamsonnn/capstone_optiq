@echo off
setlocal
title EvalSmart Wi-Fi Backend
set "BACKEND_DIR=C:\Users\Jay Dequina\Documents\GitHub\EvalSmartWebApp\backend"
if exist "%~dp0manage.py" set "BACKEND_DIR=%~dp0"
if not exist "%BACKEND_DIR%\manage.py" (
  echo Cannot find the EvalSmart backend.
  echo Copy this file beside manage.py and run it again.
  pause
  exit /b 1
)
if not exist "%BACKEND_DIR%\venv\Scripts\python.exe" (
  echo Cannot find backend\venv\Scripts\python.exe.
  echo Update BACKEND_DIR or use the existing backend environment.
  pause
  exit /b 1
)
echo Connect the laptop and phone to the same Wi-Fi.
echo This APK uses laptop address 192.168.1.11.
echo Keep this window and the laptop open while using the app.
echo Press Ctrl+C to stop the backend.
echo.
pushd "%BACKEND_DIR%"
"%BACKEND_DIR%\venv\Scripts\python.exe" manage.py runserver 0.0.0.0:8000
popd
echo.
echo Backend stopped. If port 8000 is in use, check whether it is already running.
pause
