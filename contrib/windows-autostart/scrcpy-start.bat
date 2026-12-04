@echo off
title scrcpy START (visible mode)
rem =====================================================
rem  scrcpy-start.bat (v8) - run the tray app WITH a console
rem  Purpose : see every message (diagnosis). The tray icon
rem            still appears. Close this window to quit.
rem  Input   : none.  Output : messages in this window.
rem =====================================================
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0scrcpy-tray.ps1" -Console
pause
