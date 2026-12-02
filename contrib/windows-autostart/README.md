# scrcpy Windows auto-mirror (add-on scripts)

**Summary.** Add-on scripts for the official scrcpy Windows release. Plug in your Android phone and the mirror opens by itself. Close the window and adb is stopped and the phone is ejected, so Windows says it is safe to remove. No scrcpy code and no binaries are included.

## Synoptic

| File | Role | Called by |
|---|---|---|
| scrcpy-autostart-setup.bat | One-time install (Startup entry) | you |
| scrcpy-watch.bat | Hidden launcher | Startup entry |
| scrcpy-start.bat | Visible launcher (diagnosis) | you |
| scrcpy-watch.ps1 | Detects the phone, runs scrcpy, decides stop | the two launchers |
| scrcpy-finish.ps1 | Kills adb, ejects, dialog and toast | watcher, stop button |
| scrcpy-stop.bat | Manual STOP button | you |

Flow: Startup -> scrcpy-watch.bat -> scrcpy-watch.ps1 -> scrcpy.exe. When you close the window: scrcpy-watch.ps1 -> scrcpy-finish.ps1 -> eject.

## How it works
1. The watcher polls Windows (not adb) for the phone's ADB Interface.
2. It runs scrcpy.exe --no-audio, then always stops adb afterwards.
3. Exit code 0 after 3 s or more means you closed the window: stop flag, eject, wait for unplug.
4. Any other exit (locked phone, unauthorised) is retried every 5 s. Log: scrcpy-watch.log.

## Install
1. Download the official scrcpy Windows zip matching your PC and unzip it. (e.g. https://github.com/Genymobile/scrcpy/releases/download/v5.0.1/scrcpy-win64-v5.0.1.zip)
2. Copy the scripts, i.e.:
2.1. scrcpy-autostart-setup.bat
2.2. scrcpy-start.bat
2.3. scrcpy-stop.bat
2.4. scrcpy-watch.bat
2.5. scrcpy-finish.ps1
2.6. scrcpy-watch.ps1
from this folder into that folder.
3. Double-click scrcpy-autostart-setup.bat, or run scrcpy-start.bat to test visibly.
4. On the phone: enable USB debugging, set USB to file transfer, accept the Allow USB debugging prompt.

## Reporting a problem
Open an issue with your Windows version, phone model, the output of adb.exe devices, and the last 20 lines of scrcpy-watch.log.

scrcpy is Apache-2.0 licensed. These scripts are unofficial and not affiliated with Genymobile.
