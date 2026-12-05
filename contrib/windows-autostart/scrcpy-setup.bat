@echo off
rem =====================================================
rem  scrcpy-setup.bat (v8.3) - double-click ONCE
rem  Purpose : run scrcpy-setup.ps1 (installer) with no console:
rem            you only see a small progress box and a message box.
rem  Input   : none.  Output : shortcuts, tray app.
rem  Undo    : scrcpy-setup.bat -Uninstall   (run in cmd)
rem =====================================================
cd /d "%~dp0"
start "" /b powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0scrcpy-setup.ps1" %*
