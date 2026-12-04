# scrcpy tray mirror for Windows (v8.1)

**Summary.** Add-on scripts for the official [scrcpy](https://github.com/Genymobile/scrcpy) Windows release.
A phone icon sits in the system tray. Plug in your Android phone (or double-click the icon) and the screen mirror opens.
Close the mirror and the phone is released and ejected, so Windows says it is safe to unplug.
The app starts with Windows. If USB debugging is not available yet, a guide opens by itself, for your own phone or for a child's phone managed by a parent app.
It contains no scrcpy code and no binaries.

## Synoptic

| File | Role | Started by |
|---|---|---|
| `scrcpy-setup.bat` / `scrcpy-setup.ps1` | One-time install: icons, shortcuts, start with Windows | you |
| `scrcpy-tray.vbs` | Hidden launcher | shortcuts |
| `scrcpy-tray.ps1` | The tray app: detects the phone, runs scrcpy, ejects | `scrcpy-tray.vbs` |
| `scrcpy-guide.ps1` | The setup guide window (own phone or child's phone) | `scrcpy-tray.ps1` |
| `scrcpy-common.ps1` | Shared functions (adb, USB, eject, icons, report) | the other scripts |
| `scrcpy-eject.ps1` / `scrcpy-stop.bat` | Command-line stop and eject | you |
| `scrcpy-start.bat` | Same app with a visible console, for diagnosis | you |
| `scrcpy-diagnose.bat` | Writes `scrcpy-diagnostic.txt` | you |

```
Windows start / Desktop shortcut -> scrcpy-tray.vbs -> scrcpy-tray.ps1 (tray icon)
        |- new USB device? -> adb says "device"  -> scrcpy.exe (mirror)
        |- adb says "unauthorized"               -> orange icon + notification
        |- adb sees nothing for 10 s             -> orange icon + scrcpy-guide.ps1 opens
        |- you close the mirror / "Safely unplug" -> stop adb -> eject (scrcpy-common.ps1)
scrcpy-stop.bat -> scrcpy-eject.ps1 -> asks the tray app (or does it itself)
```

## Tray icon colours

| Colour | Meaning |
|---|---|
| Grey | Watching for your phone |
| Green | Mirroring |
| Orange | Needs you: unlock the phone, tap Allow, or enable USB debugging |
| Red | Error: see the log or create a diagnostic report |

## Install

1. Download the official scrcpy Windows zip matching your PC from the [releases page](https://github.com/Genymobile/scrcpy/releases) and unzip it. For example: [scrcpy-win64-v5.0.1.zip](https://github.com/Genymobile/scrcpy/releases/download/v5.0.1/scrcpy-win64-v5.0.1.zip).
2. Copy all the files of this folder into the unzipped scrcpy folder, next to `scrcpy.exe`.
3. Double-click `scrcpy-setup.bat`. Setup removes any older version of these scripts.
4. Do the one-time phone setup below. The tray app opens the guide for you when it is needed.

## One-time phone setup

Android requires USB debugging to be switched on and approved on the phone itself. No software can skip this security rule.
The guide (right-click the icon, *Phone setup guide*) asks two questions and then lists the steps for the **parent's phone**, the **child's phone** and the **PC**.

**Your own phone.** On the phone: show Developer options (tap *Build number* 7 times in *About phone*), switch on *USB debugging*. On the PC: plug in with a data cable, unlock, tap *Allow* on *Allow USB debugging?* (tick *Always allow*). Menu names per brand are in the guide.

**A child's phone (supervised).** Parental-control apps can block Developer options, so a parent must allow it first.
1. *Parent's phone:* in the parent app, select the child's device and allow *Developer options*. In Google Family Link this is under *Controls*, in the child's device settings.
2. *Child's phone:* tap *Build number* 7 times (a parental PIN may be requested), then switch on *USB debugging*.
3. *PC:* plug in, unlock the child's phone, tap *Allow*.
4. Optional: switch Developer options off again in the parent app afterwards.

Only Google Family Link steps were checked against public reports. For Microsoft Family Safety, Qustodio, Norton Family and others the guide gives generic steps, marked as not verified. Menu names change between versions.

## Troubleshooting

| Symptom | Do this |
|---|---|
| No icon after setup | Run `scrcpy-start.bat` and read the messages. |
| Orange icon | Unlock the phone and tap Allow, or follow the guide. |
| Guide does not open by itself | Tick *Open this guide automatically...* at the bottom of the guide. |
| Mirror never opens on one PC | Run `scrcpy-diagnose.bat` and attach `scrcpy-diagnostic.txt` (it contains your phone serial). |
| Windows still refuses to eject | Use *Safely unplug phone* from the tray menu. |

## How it works

1. Every 3 seconds the app lists USB devices through Windows. It does not call adb, so adb never holds the phone while idle.
2. A new USB device triggers a 45-second check with `adb devices`. State `device` starts `scrcpy.exe --no-audio`.
3. If a phone-like device is present but adb sees nothing for 10 seconds, the guide opens (not modal: watching continues, and the guide's status line turns green when the phone works).
4. When scrcpy ends, adb is always stopped. Exit code 0 after 3 seconds or more means you closed the window, so the phone is ejected.
5. Only the phone whose adb serial matches is ejected. Everything is written to `scrcpy-tray.log`. Your guide choices are kept in `scrcpy-settings.json`.

Licence: scrcpy is Apache-2.0. These scripts are unofficial and not affiliated with Genymobile.
