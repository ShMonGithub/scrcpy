# =====================================================================
#  scrcpy-watch.ps1  (v7)  - the single "brain" of the auto-mirror
#  PURPOSE : open the scrcpy mirror when the phone is plugged in,
#            and keep adb.exe from locking the phone when idle.
#  INPUT   : -Visible  (optional) show progress messages in the window
#  OUTPUT  : scrcpy window; log file scrcpy-watch.log in this folder
#  WHY NEW : the old .bat watcher used "adb wait-for-device" and
#            "adb get-state". Both silently RESTART adb.exe, which
#            then holds the USB "ADB Interface" => Windows refuses
#            to eject ("program is still using it"). Here we detect
#            the phone through Windows (PnP) and never start adb
#            unless scrcpy itself needs it.
# =====================================================================
param([switch]$Visible)

$Here    = $PSScriptRoot
$Scrcpy  = Join-Path $Here 'scrcpy.exe'
$Adb     = Join-Path $Here 'adb.exe'
$Flag    = Join-Path $Here 'scrcpy.stop'      # "user stopped" marker
$Log     = Join-Path $Here 'scrcpy-watch.log'
$Finish  = Join-Path $Here 'scrcpy-finish.ps1'

# --- helper: print (if visible) and append to the log file ----------
function Say([string]$Text) {
    $line = '{0:HH:mm:ss}  {1}' -f (Get-Date), $Text
    Add-Content -Path $Log -Value $line
    if ($Visible) { Write-Host $Text }
}

# --- helper: is the phone's "ADB Interface" present in Windows? -----
# Uses Windows device list only: it does NOT start adb.exe.
function Test-PhonePresent {
    $d = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
         Where-Object { $_.FriendlyName -like '*ADB Interface*' -and $_.Status -eq 'OK' }
    return [bool]$d
}

# --- helper: block until the phone is (or is not) present -----------
function Wait-Phone([bool]$WantPresent) {
    while ((Test-PhonePresent) -ne $WantPresent) { Start-Sleep -Seconds 2 }
}

# --- helper: make sure NO adb.exe is left running -------------------
function Stop-Adb {
    if (Test-Path $Adb) { & $Adb kill-server 2>$null }
    for ($i = 0; $i -lt 10; $i++) {
        $p = Get-Process -Name adb -ErrorAction SilentlyContinue
        if (-not $p) { return }
        $p | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 300
    }
}

# --- only ONE watcher at a time (autostart + manual START clash) ----
$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\scrcpy-watch-v7', [ref]$created)
if (-not $created) { Say 'Another watcher is already running - exiting.'; exit }

Remove-Item $Flag -ErrorAction SilentlyContinue   # stale flag from a crash
Say 'Watcher started. Waiting for the phone...'

while ($true) {
    Wait-Phone $true                              # 1. phone plugged in
    if (Test-Path $Flag) {                        # 2. user said STOP earlier
        Say 'Stopped by user: waiting for unplug before re-arming.'
        Wait-Phone $false
        Remove-Item $Flag -ErrorAction SilentlyContinue
        Say 'Phone unplugged: re-armed.'
        continue
    }

    Say 'Phone detected: opening the mirror.'
    $t0 = Get-Date
    & $Scrcpy --no-audio *>> $Log                 # 3. blocks until closed
    $code = $LASTEXITCODE
    $secs = ((Get-Date) - $t0).TotalSeconds
    Say ('scrcpy ended: exit code {0}, after {1:N0}s.' -f $code, $secs)

    Stop-Adb                                      # 4. ALWAYS free the phone

    if (Test-Path $Flag) { continue }             # STOP button already used
    if (-not (Test-PhonePresent)) { continue }    # phone was unplugged

    if ($code -eq 0 -and $secs -ge 3) {           # 5. real manual close
        Say 'Mirror closed by user: STOP + eject.'
        New-Item $Flag -ItemType File -Force | Out-Null
        & powershell -NoProfile -ExecutionPolicy Bypass -File $Finish
    } else {                                      # 6. failure (locked, unauthorized...)
        Say 'scrcpy failed while phone is plugged. Retrying in 5 s (unlock the phone, accept USB debugging).'
        Start-Sleep -Seconds 5
    }
}
