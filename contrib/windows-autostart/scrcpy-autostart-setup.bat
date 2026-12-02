@echo off
title scrcpy auto-start setup
rem =====================================================
rem  scrcpy-autostart-setup.bat (v7) - run ONCE
rem  Purpose : unblock the scripts, install a hidden launcher
rem            in the Startup folder, start the watcher now.
rem  Input   : none.  Output : scrcpy-auto.vbs in Startup.
rem  Undo    : Win+R, shell:startup, delete scrcpy-auto.vbs.
rem  FIX     : the old .vbs had no quotes around the path, so
rem            a folder name with a space broke autostart.
rem =====================================================
echo [1/3] Unblocking files...
powershell -NoProfile -Command "Get-ChildItem '%~dp0*.bat','%~dp0*.ps1' | Unblock-File"

set "VBS=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\scrcpy-auto.vbs"
echo Set sh = CreateObject("WScript.Shell") > "%VBS%"
echo sh.Run "cmd /c ""%~dp0scrcpy-watch.bat""", 0, False >> "%VBS%"
echo [2/3] Installed: %VBS%

echo [3/3] Starting the watcher now (hidden)...
cscript //nologo "%VBS%"
echo DONE.
pause
