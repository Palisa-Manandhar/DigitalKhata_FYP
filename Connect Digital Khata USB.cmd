@echo off
setlocal
cd /d "%~dp0backend" || exit /b 1
set "ADB=%ANDROID_HOME%\platform-tools\adb.exe"
if not exist "%ADB%" set "ADB=adb.exe"

rem -d selects a single physical device even when an emulator is running.
"%ADB%" -d reverse tcp:4000 tcp:4000
if errorlevel 1 (
  echo Connect one Android phone, unlock it and allow USB debugging. Then try again.
  pause
  exit /b 1
)

curl.exe --silent --fail --max-time 3 http://127.0.0.1:4000/api/health | findstr /C:"status" | findstr /C:"ok" >nul
if not errorlevel 1 (
  echo Digital Khata is connected. Open the app on your phone.
  powershell.exe -NoProfile -Command "Start-Sleep -Seconds 3"
  exit /b 0
)

rem Keep the USB development server accessible only from this computer and the tunnel.
node --import tsx --input-type=module -e "import {app} from './src/app.ts'; app.listen(4000,'127.0.0.1',()=>console.log('Digital Khata is ready. Keep this window open while using the app.'))"
if errorlevel 1 (
  echo Could not start Digital Khata. Check the error above and whether port 4000 is in use.
  pause
  exit /b 1
)
