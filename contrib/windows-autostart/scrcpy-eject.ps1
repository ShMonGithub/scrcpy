# =====================================================================
#  scrcpy-eject.ps1 (v8) - command-line STOP (used by scrcpy-stop.bat)
#  PURPOSE : if the tray app is running, ask it to stop + eject; if not,
#            do it here: close scrcpy, stop adb, eject the phone.
#  INPUT   : none          OUTPUT : messages in the console window
# =====================================================================
. "$PSScriptRoot\scrcpy-common.ps1"
$script:ConsoleMode = $true

# is the tray app running? (it owns a named "mutex" = a lock with a name)
$m = $null
$trayRunning = [System.Threading.Mutex]::TryOpenExisting($script:MutexName, [ref]$m)
if ($trayRunning) {
    New-Item $script:FlagFile -ItemType File -Force | Out-Null   # the tray sees this within 3 s
    Write-Host 'The tray app was asked to stop and eject the phone (watch the tray notification).'
    $m.Dispose(); exit
}

# standalone mode: no tray app, do the work here
$serial = (Get-AdbState).Serial               # read the serial BEFORE stopping adb
Get-Process -Name scrcpy -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Stop-Adb
$r = Invoke-PhoneEject $serial
if ($r.Ok) { Write-Host 'Done: the phone is released and ejected. You can unplug it.' }
else       { Write-Host "adb is stopped (unplugging is safe). Windows eject: $($r.Detail)" }
