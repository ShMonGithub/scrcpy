@echo off
title scrcpy diagnostic
rem =====================================================
rem  scrcpy-diagnose.bat (v8) - create scrcpy-diagnostic.txt
rem  Purpose : collect Windows, adb and USB information in one
rem            text file to attach to a bug report.
rem  Input   : none.  Output : scrcpy-diagnostic.txt (opens).
rem  Note    : the file contains your phone's serial number.
rem =====================================================
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scrcpy-tray.ps1" -Diagnose
notepad "%~dp0scrcpy-diagnostic.txt"
