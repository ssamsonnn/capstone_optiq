@echo off
setlocal
title Build EvalSmart Wi-Fi APK
set "APP_DIR=C:\Users\Jay Dequina\Documents\GitHub\EvalSmartWebApp\mobile\evalsmart_app"
set "FLUTTER_CMD=C:\flutter\bin\flutter.bat"
set "OUTPUT_DIR=%~dp0"
if exist "%~dp0pubspec.yaml" set "APP_DIR=%~dp0"
if not exist "%APP_DIR%\pubspec.yaml" (
  echo Cannot find the EvalSmart mobile project.
  echo Copy this file beside the app's pubspec.yaml and run it again.
  pause
  exit /b 1
)
if not exist "%FLUTTER_CMD%" (
  echo Cannot find Flutter at C:\flutter. Update FLUTTER_CMD in this file.
  pause
  exit /b 1
)
findstr /L /C:"android.permission.INTERNET" "%APP_DIR%\android\app\src\main\AndroidManifest.xml" >nul
if errorlevel 1 (
  echo First copy the supplied AndroidManifest.xml into:
  echo %APP_DIR%\android\app\src\main\AndroidManifest.xml
  echo This permission is required for login in the installed APK.
  pause
  exit /b 1
)
echo Building the current app for Wi-Fi server 192.168.1.11:8000.
echo Keep this window open until the build finishes.
pushd "%APP_DIR%"
call "%FLUTTER_CMD%" build apk --release --dart-define=API_BASE_URL=http://192.168.1.11:8000/api/accounts
if errorlevel 1 (
  popd
  echo.
  echo Build failed. Keep this window open and send the error message.
  pause
  exit /b 1
)
if not exist "build\app\outputs\flutter-apk\app-release.apk" (
  popd
  echo Build ended without the expected APK. Send the output above.
  pause
  exit /b 1
)
copy /Y "build\app\outputs\flutter-apk\app-release.apk" "%OUTPUT_DIR%EvalSmart-WiFi.apk" >nul
if errorlevel 1 (
  popd
  echo Could not copy the APK beside this script.
  echo The original is inside the app's build\app\outputs\flutter-apk folder.
  pause
  exit /b 1
)
popd
echo.
echo READY: %OUTPUT_DIR%EvalSmart-WiFi.apk
echo Transfer that APK to your Android phone and install it.
echo For daily use, start the backend and open the phone app icon.
pause
