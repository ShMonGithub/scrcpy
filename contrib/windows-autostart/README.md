# Phone Mirror for scrcpy (Windows) - v8.5-test

> **Unofficial add-on.** This is not the scrcpy project and is not affiliated with or endorsed by Genymobile.
> - Official scrcpy, the only official source: https://github.com/Genymobile/scrcpy
> - This add-on (Windows tray app, installer and setup guide, by ShMonGithub): https://github.com/ShMonGithub/scrcpy/tree/windows-autostart/contrib/windows-autostart
> - Download: https://github.com/ShMonGithub/scrcpy/releases/tag/v8.5-test
> - Feedback: https://github.com/ShMonGithub/scrcpy/issues/2
> The installer bundles the official scrcpy v5.0.1 release, unmodified (Apache-2.0). scrcpy itself is developed by Genymobile and its contributors.

**Summary.** Add-on scripts for the official [scrcpy](https://github.com/Genymobile/scrcpy) Windows release.
A phone icon sits in the system tray. Plug in your Android phone (or double-click the icon) and the screen mirror opens.
Close the mirror and the phone is released and ejected, so Windows says it is safe to unplug.
The app starts with Windows. If USB debugging is not on yet, a guide opens by itself, in English, French or Persian, for your own phone or for a child's phone managed by a parent app. The tray text and the mirror window title show the phone's own name, plus its model when the name does not already contain it.
The Windows installer bundles the official scrcpy v5.0.1, unmodified. You can also install manually by adding these scripts to an official scrcpy folder.

## At a glance

| You want to... | Do this |
|---|---|
| Install | Run the Windows installer from the release page, or copy these files next to `scrcpy.exe` and double-click `scrcpy-setup.bat` |
| Mirror the phone | Plug it in (or double-click the tray icon) |
| Unplug safely | Close the mirror window, or tray menu > Safely unplug phone |
| Set up USB debugging | Follows by itself, or tray menu > Phone setup guide |
| Uninstall | In `cmd`: `scrcpy-setup.bat -Uninstall` (removes the shortcuts and `PhoneMirror.exe`). Then unpin the taskbar button by hand: right-click it > Unpin from taskbar |

```
Windows start / Desktop / Start menu / taskbar -> PhoneMirror.exe -> scrcpy-tray.vbs -> scrcpy-tray.ps1 (tray icon)
        |- new USB device? -> adb says "device"  -> scrcpy.exe (mirror, blue phone icon)
        |- adb says "unauthorized"               -> orange icon + notification
        |- phone seen, adb sees nothing (10 s)   -> orange icon + scrcpy-guide.ps1 opens
        |- you close the mirror / "Safely unplug" -> stop adb -> eject
scrcpy-stop.bat -> scrcpy-eject.ps1 -> asks the tray app (or does it itself)
```

## Files

| File | Role |
|---|---|
| `scrcpy-setup.bat` / `scrcpy-setup.ps1` | One-time install (small progress box, then a message box) |
| `PhoneMirror.exe` | Tiny launcher, built on your PC by the setup (not in this repository) |
| `scrcpy-tray.vbs` | Hidden launcher for the tray app |
| `scrcpy-tray.ps1` | The tray app: detects the phone, runs scrcpy, ejects |
| `scrcpy-guide.ps1` | The phone setup guide window |
| `scrcpy-lang.ps1` | All guide texts: English, French, Persian |
| `scrcpy-common.ps1` | Shared functions: adb, USB, eject, icons, report |
| `scrcpy-shortcuts.ps1` | Icons, launcher build, shortcuts |
| `scrcpy-identity.ps1` | Blue icon and taskbar identity of the mirror window |
| `scrcpy-eject.ps1`, `scrcpy-stop.bat` | Command-line stop and eject |
| `scrcpy-start.bat` | Same app with a visible console, for diagnosis |
| `scrcpy-diagnose.bat` | Writes `scrcpy-diagnostic.txt` |

## Tray icon colours

| Colour | Meaning |
|---|---|
| Grey | Watching for your phone |
| Green | Mirroring |
| Orange | Needs you: unlock the phone, tap Allow, or turn on USB debugging |
| Red | Error: see `scrcpy-tray.log` or create a diagnostic report |

## Install

### Option A: Windows installer (recommended)

1. Open the [v8.5-test release](https://github.com/ShMonGithub/scrcpy/releases/tag/v8.5-test) and download the installer from the **Assets** list.
2. Run it. The installer is unsigned, so Windows SmartScreen may warn you. If it does, click **More info**, then **Run anyway**.
3. The installer bundles the official scrcpy v5.0.1, unmodified (Apache-2.0). It is not made by Genymobile.

### Option B: manual install

1. Download the official scrcpy Windows zip that matches your PC from the [releases page](https://github.com/Genymobile/scrcpy/releases) and unzip it. For a 64-bit Intel/AMD PC: [scrcpy-win64-v5.0.1.zip](https://github.com/Genymobile/scrcpy/releases/download/v5.0.1/scrcpy-win64-v5.0.1.zip). (Windows on ARM needs the ARM64 build.)
2. Copy all the files of this folder into the unzipped scrcpy folder, next to `scrcpy.exe`.
3. Double-click `scrcpy-setup.bat`. It removes older versions of these scripts, creates the icons and shortcuts (Desktop, Start menu, Windows startup) and starts the app.
4. Optional, for the taskbar: plug in the phone, and when the mirror opens, right-click its taskbar button > **Pin to taskbar**. You can pin either the running mirror's own taskbar button or the "Phone Mirror (scrcpy)" entry of the Start menu or Desktop: both carry the same identity, so they merge into one button. A pin made with an older version has no identity: unpin it, run `scrcpy-setup.bat` again, and pin again.

## One-time phone setup

Android requires USB debugging to be switched on and approved on the phone itself. No software can skip this security rule.
When a phone is seen but adb cannot reach it, the guide opens by itself (right-click the tray icon > *Phone setup guide* to open it yourself). You choose:
- the language of the **phone's menus** (English, Français, فارسی): the steps then use the menu names you see on the phone;
- whose phone it is, and for a child's phone the parent app;
- the phone brand, and whether Developer options is already visible (then the guide skips that step).

The language is remembered per phone: once USB debugging works, the app reads the phone's language and uses it the next time. Before that, Android gives the PC no way to read it, so choose it yourself.

**Your own phone.** On the phone: show Developer options (tap *Build number* 7 times in *About phone*), then in Developer options switch on *USB debugging*. On the PC: plug in with a data cable, unlock, tap *Allow* on *Allow USB debugging?* (tick *Always allow*).

**A child's phone (supervised).** Parental-control apps can block Developer options, so a parent must allow it first.
1. *Parent's phone:* in the parent app, select the child's device and allow *Developer options*. In Google Family Link this is under *Controls*, in the child's device settings.
2. *Child's phone:* show Developer options, then switch on *USB debugging* (a parental PIN may be requested).
3. *PC:* plug in, unlock the child's phone, tap *Allow*.
4. Optional: switch Developer options off again in the parent app afterwards.

## Tested and not tested

- Tested: Windows 11 x64, Samsung Galaxy Note20 (SM-N986B, Android 13) and a Samsung SM-A175F; the tray app, the mirror, the safe eject, the English and French guide, the setup dialog and the taskbar behaviour.
- Not verified: the Persian texts (menu names may differ on a real Persian phone; English names are shown in parentheses), the Microsoft Family Safety, Qustodio and Norton Family steps (generic), Google Pixel and Xiaomi menu names, other Windows versions.
- Only Google Family Link steps were checked against public reports. Menu names change between versions.

## Troubleshooting

| Symptom | Do this |
|---|---|
| No icon after setup | Run `scrcpy-start.bat` and read the messages |
| Orange icon | Unlock the phone and tap Allow, or follow the guide |
| The guide does not open by itself | Tick *Open this guide automatically...* at the bottom of the guide |
| Two taskbar icons | Unpin the old button, run `scrcpy-setup.bat` again, then pin again (from the mirror's button or the Start menu entry) |
| Mirror never opens on one PC | Run `scrcpy-diagnose.bat` and attach `scrcpy-diagnostic.txt` (it contains your phone's serial number) |
| Windows refuses to eject | Use *Safely unplug phone* from the tray menu |

## How it works

1. Every 3 seconds the app lists USB devices through Windows. It does not call adb, so adb never holds the phone while idle.
2. A new USB device triggers a 45-second check with `adb devices`. State `device` starts `scrcpy.exe --no-audio`.
3. A USB device counts as a phone when its name or its USB vendor ID (Samsung, Google, Xiaomi and others) looks like one. If a phone is present but adb sees nothing for 10 seconds, the guide opens. The guide window is not modal: watching continues, and its status line follows the phone's state. The guide opens only for a phone that is really connected, and it closes by itself when the mirror starts. At start-up only device names count, so USB parts built into the PC are never taken for a phone.
4. When scrcpy ends, adb is always stopped. Exit code 0 after 3 seconds or more means you closed the window, so the phone is ejected.
5. Only the phone whose adb serial matches is ejected. Everything is written to `scrcpy-tray.log`. Your guide choices are kept in `scrcpy-settings.json`.

Licence: scrcpy is Apache-2.0, see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). These scripts are unofficial and not affiliated with Genymobile.
