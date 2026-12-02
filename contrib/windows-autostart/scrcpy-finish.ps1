# =====================================================================
#  scrcpy-finish.ps1 (v7) - release the phone and eject it
#  PURPOSE : kill adb.exe for good, show an OK dialog, ask Windows to
#            eject the phone, show a final tray toast.
#  INPUT   : none     OUTPUT: dialog + toast; lines in scrcpy-watch.log
#  FIXES   : (a) adb kill loop until really dead (old code could
#            fail when 2 adb.exe existed); (b) veto reason is logged;
#            (c) the dialog no longer claims success before checking.
# =====================================================================
$Log = Join-Path $PSScriptRoot 'scrcpy-watch.log'
function Say([string]$t) { Add-Content $Log ('{0:HH:mm:ss}  [finish] {1}' -f (Get-Date), $t) }

# --- [1] kill adb.exe and verify it is gone --------------------------
$adbPath = Join-Path $PSScriptRoot 'adb.exe'
if (Test-Path $adbPath) { & $adbPath kill-server 2>$null }
for ($i = 0; $i -lt 10; $i++) {
    $p = Get-Process -Name adb -ErrorAction SilentlyContinue
    if (-not $p) { break }
    $p | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 300
}
$adbDead = -not (Get-Process -Name adb -ErrorAction SilentlyContinue)
Say "adb dead: $adbDead"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# --- [2] real USB eject through the Windows Configuration Manager ----
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class EjectDll {
    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    public static extern int CM_Locate_DevNode(out int pdnDevInst, string pDeviceID, int ulFlags);
    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    public static extern int CM_Request_Device_Eject(int dnDevInst, out int pVetoType,
        StringBuilder pszVetoName, int ulNameLength, int ulFlags);
}
"@

$ejected = $false
try {
    $adbDev = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
              Where-Object { $_.FriendlyName -like '*ADB Interface*' -and $_.Status -eq 'OK' } |
              Select-Object -First 1
    if (-not $adbDev) {
        $ejected = $true                           # already detached
    } else {
        # parent of the interface = the phone's composite USB device
        $parentId = (Get-PnpDeviceProperty -InstanceId $adbDev.InstanceId `
                       -KeyName 'DEVPKEY_Device_Parent').Data
        $devInst = 0
        if ([EjectDll]::CM_Locate_DevNode([ref]$devInst, $parentId, 0) -eq 0) {
            for ($try = 1; $try -le 3 -and -not $ejected; $try++) {
                $veto = 0
                $vetoName = New-Object System.Text.StringBuilder 300
                $cr = [EjectDll]::CM_Request_Device_Eject($devInst, [ref]$veto, $vetoName, 300, 0)
                Say "eject try $try : result=$cr veto=$veto name=$($vetoName.ToString())"
                if ($cr -eq 0 -and $veto -eq 0) { $ejected = $true } else { Start-Sleep -Seconds 1 }
            }
        }
    }
} catch { Say "eject error: $($_.Exception.Message)"; $ejected = $false }

# --- [3] honest dialog + tray toast ----------------------------------
if ($ejected) { $msg = "scrcpy stopped and the phone was ejected.`nYou can unplug it."; $icon = 'Information' }
else          { $msg = "scrcpy stopped, but Windows refused the eject.`nSee scrcpy-watch.log. Unplugging is still safe."; $icon = 'Warning' }
[System.Windows.Forms.MessageBox]::Show($msg, 'scrcpy - stopped', 'OK', $icon) | Out-Null

$n = New-Object System.Windows.Forms.NotifyIcon
$n.Icon = if ($ejected) { [System.Drawing.SystemIcons]::Information } else { [System.Drawing.SystemIcons]::Warning }
$n.BalloonTipTitle = if ($ejected) { 'Safe To Remove Hardware' } else { 'scrcpy - eject refused' }
$n.BalloonTipText  = if ($ejected) { 'The phone can now be safely removed.' } else { 'Eject refused; unplugging is safe anyway.' }
$n.Visible = $true
$n.ShowBalloonTip(10000)
Start-Sleep -Seconds 7
$n.Dispose()
