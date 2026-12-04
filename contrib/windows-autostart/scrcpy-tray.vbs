Rem =====================================================
Rem  scrcpy-tray.vbs (v8) - hidden launcher
Rem  Purpose : start scrcpy-tray.ps1 without any console window.
Rem  Input   : none.  Output : the tray app.
Rem  Used by : the Startup and Desktop shortcuts, setup.
Rem =====================================================
Set sh = CreateObject("WScript.Shell")
here = Left(WScript.ScriptFullName, InStrRev(WScript.ScriptFullName, "\"))
sh.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File """ & here & "scrcpy-tray.ps1""", 0, False
