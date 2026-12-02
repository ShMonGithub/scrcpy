@echo off
title scrcpy STOP button
rem =====================================================
rem  scrcpy-stop.bat (v7) - manual STOP
rem  Purpose : close the mirror, free the phone, eject it.
rem  Input   : none.  Output : messages + eject dialog.
rem  Order matters: the flag goes FIRST so the watcher
rem  does not reopen the mirror when scrcpy is closed.
rem =====================================================
cd /d "%~dp0"
echo [1/3] Raising the STOP flag...
type nul > "%~dp0scrcpy.stop"

echo [2/3] Closing scrcpy and stopping adb...
taskkill /IM scrcpy.exe >nul 2>&1
"%~dp0adb.exe" kill-server >nul 2>&1
taskkill /F /IM adb.exe >nul 2>&1

echo [3/3] Eject...
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0scrcpy-finish.ps1"
echo DONE. The mirror reopens only after unplug + replug.
pause
