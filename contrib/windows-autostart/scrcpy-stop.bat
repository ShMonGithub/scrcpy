@echo off
title scrcpy STOP
rem =====================================================
rem  scrcpy-stop.bat (v8) - manual STOP + safe eject
rem  Purpose : close the mirror, free the phone, eject it.
rem  Input   : none.  Output : messages in this window.
rem  Same as tray menu > "Safely unplug phone".
rem =====================================================
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scrcpy-eject.ps1"
pause
