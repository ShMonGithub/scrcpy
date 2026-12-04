@echo off
title scrcpy setup
rem =====================================================
rem  scrcpy-setup.bat (v8) - double-click ONCE
rem  Purpose : run scrcpy-setup.ps1 (installer).
rem  Input   : none.  Output : messages, shortcuts, tray app.
rem  Undo    : run  scrcpy-setup.bat -Uninstall  in cmd.
rem =====================================================
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scrcpy-setup.ps1" %*
pause
