@echo off
rem =====================================================
rem  scrcpy-watch.bat (v7) - HIDDEN launcher
rem  Purpose : start scrcpy-watch.ps1 with no visible window.
rem  Input   : none.  Output : the background watcher.
rem  Used by : the Startup-folder script made by
rem            scrcpy-autostart-setup.bat
rem =====================================================
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0scrcpy-watch.ps1"
