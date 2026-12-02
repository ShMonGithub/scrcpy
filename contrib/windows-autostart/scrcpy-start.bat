@echo off
title scrcpy START button
rem =====================================================
rem  scrcpy-start.bat (v7) - VISIBLE launcher
rem  Purpose : same watcher as scrcpy-watch.bat, but you
rem            see what it does. Good for diagnosing.
rem  Input   : none.  Output : messages in this window.
rem =====================================================
cd /d "%~dp0"
echo scrcpy START - I am watching for your phone.
echo Plug it in with USB and unlock its screen.
echo (Keep this window open; Ctrl+C or close it to quit.)
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scrcpy-watch.ps1" -Visible
pause
