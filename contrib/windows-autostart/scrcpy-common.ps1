# =====================================================================
#  scrcpy-common.ps1 (v8) - shared helpers, loaded by the other scripts
#  PURPOSE : one place for the code used by several scripts:
#            logging, adb helpers, USB detection, safe eject, icons,
#            shortcuts, diagnostic report.
#  INPUT   : none (it only defines functions; nothing runs by itself)
#  OUTPUT  : functions + the variables $script:AdbExe, $script:ScrcpyExe...
#  HOW     : other scripts load it with:  . "$PSScriptRoot\scrcpy-common.ps1"
#            ("dot-sourcing" = run the file as if its text was pasted there)
# =====================================================================

Add-Type -AssemblyName System.Drawing

# ---- fixed paths: everything lives in the scrcpy folder -------------
$script:AppDir     = $PSScriptRoot
$script:AdbExe     = Join-Path $script:AppDir 'adb.exe'
$script:ScrcpyExe  = Join-Path $script:AppDir 'scrcpy.exe'
$script:LogFile    = Join-Path $script:AppDir 'scrcpy-tray.log'
$script:OutLog     = Join-Path $script:AppDir 'scrcpy-last-out.log'
$script:ErrLog     = Join-Path $script:AppDir 'scrcpy-last-err.log'
$script:FlagFile   = Join-Path $script:AppDir 'scrcpy.stop'
$script:MutexName  = 'Local\scrcpy-tray-v8'
$script:ConsoleMode = $false

# ---- logging: one line per event, also on screen in console mode ----
function Write-Log([string]$Text) {
    $line = '{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $Text
    Add-Content -Path $script:LogFile -Value $line -ErrorAction SilentlyContinue
    if ($script:ConsoleMode) { Write-Host $Text }
}

# ---- make sure no adb.exe stays alive (it would lock the phone) -----
function Stop-Adb {
    if (Test-Path $script:AdbExe) { & $script:AdbExe kill-server 2>$null | Out-Null }
    for ($i = 0; $i -lt 10; $i++) {
        $p = Get-Process -Name adb -ErrorAction SilentlyContinue
        if (-not $p) { return }
        $p | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 300
    }
}

# ---- ask adb what it sees: returns State + Serial -------------------
# State is one of: noadb, none, unauthorized, offline, device
function Get-AdbState {
    $result = [pscustomobject]@{ State = 'none'; Serial = '' }
    if (-not (Test-Path $script:AdbExe)) { $result.State = 'noadb'; return $result }
    $text  = (& $script:AdbExe devices 2>&1 | Out-String)
    $found = @()
    foreach ($line in ($text -split "`r?`n")) {
        if ($line -match '^(\S+)\s+(device|unauthorized|offline|authorizing|no permissions)') {
            if ($Matches[1] -notmatch '^emulator-' -and $Matches[1] -notmatch ':') {
                $state = $Matches[2]
                if ($state -eq 'authorizing') { $state = 'unauthorized' }
                if ($state -eq 'no permissions') { $state = 'offline' }
                $found += [pscustomobject]@{ Serial = $Matches[1]; State = $state }
            }
        }
    }
    if ($found.Count -eq 0) { return $result }
    $best = $found | Where-Object { $_.State -eq 'device' } | Select-Object -First 1
    if (-not $best) { $best = $found[0] }
    $result.State = $best.State; $result.Serial = $best.Serial
    return $result
}

# ---- the phone's own name, as in Settings > About phone -------------
# Name + model, unless the name already contains the model.
function Get-PhoneName([string]$Serial) {
    if (-not $Serial) { return '' }
    if (-not (Test-Path $script:AdbExe)) { return $Serial }
    $name = ''; $model = ''; $old = $null
    try {
        $old = [Console]::OutputEncoding
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
        $name = (& $script:AdbExe -s $Serial shell settings get global device_name 2>$null | Out-String).Trim()
        if (-not $name -or $name -match '^(null|error|Exception)') {
            $name = (& $script:AdbExe -s $Serial shell settings get secure bluetooth_name 2>$null | Out-String).Trim()
        }
        if ($name -match '^(null|error|Exception)') { $name = '' }
        $model = (& $script:AdbExe -s $Serial shell getprop ro.product.model 2>$null | Out-String).Trim()
    } catch { } finally {
        if ($old) { try { [Console]::OutputEncoding = $old } catch { } }
    }
    if ($name -and $model -and ($name.IndexOf($model, [StringComparison]::OrdinalIgnoreCase) -lt 0)) { return "$name - $model" }
    if ($name)  { return $name }
    if ($model) { return $model }
    return $Serial
}

# ---- list present USB devices WITHOUT touching adb ------------------
# Works whatever driver is installed (Samsung, Google, generic...).
function Get-UsbDevices {
    $list = @()
    try {
        $list = @(Get-CimInstance -ClassName Win32_PnPEntity -Filter "PNPDeviceID LIKE 'USB\\%'" -ErrorAction Stop |
                  ForEach-Object { [pscustomobject]@{ Id = [string]$_.PNPDeviceID; Name = [string]$_.Name } })
    } catch {
        $list = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
                  Where-Object { $_.InstanceId -like 'USB\*' } |
                  ForEach-Object { [pscustomobject]@{ Id = [string]$_.InstanceId; Name = [string]$_.FriendlyName } })
    }
    return $list
}

# ---- is the phone with this serial still plugged in? ----------------
function Test-PhonePresent([string]$Serial) {
    if (-not $Serial) { return $false }
    $hit = Get-UsbDevices | Where-Object { $_.Id -like "*\$Serial" -and $_.Id -notmatch '&MI_' }
    return [bool]$hit
}

# ---- Windows "eject" API (cfgmgr32), declared once ------------------
function Add-EjectType {
    if ('EjectDll' -as [type]) { return }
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
}

# ---- eject ONLY the phone whose adb serial is given -----------------
# Safety rule: if the phone cannot be identified by its serial, nothing
# is ejected (we never guess, so a webcam or USB stick is never touched).
function Invoke-PhoneEject([string]$Serial) {
    $res = [pscustomobject]@{ Ok = $false; Detail = '' }
    try {
        Add-EjectType
        $dev = $null
        if ($Serial) {
            $dev = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
                   Where-Object { $_.InstanceId -like "USB\VID_*\$Serial" } | Select-Object -First 1
        }
        if (-not $dev) {
            $res.Ok = $true; $res.Detail = 'phone already gone from Windows'
            if ($Serial -and (Test-PhonePresent $Serial)) { $res.Ok = $false; $res.Detail = 'phone not identified' }
            return $res
        }
        $devInst = 0
        if ([EjectDll]::CM_Locate_DevNode([ref]$devInst, $dev.InstanceId, 0) -ne 0) {
            $res.Detail = 'CM_Locate_DevNode failed'; return $res
        }
        for ($try = 1; $try -le 3 -and -not $res.Ok; $try++) {
            $veto = 0
            $vetoName = New-Object System.Text.StringBuilder 300
            $cr = [EjectDll]::CM_Request_Device_Eject($devInst, [ref]$veto, $vetoName, 300, 0)
            Write-Log "eject try $try : result=$cr veto=$veto name=$($vetoName.ToString())"
            if ($cr -eq 0 -and $veto -eq 0) { $res.Ok = $true; $res.Detail = 'ejected' }
            else { $res.Detail = "refused (code $cr, veto $veto $($vetoName.ToString()))"; Start-Sleep -Seconds 1 }
        }
    } catch { $res.Detail = $_.Exception.Message }
    return $res
}

# ---- icons: drawn by code, one colour per state ---------------------
# A phone with two "mirror waves" on its right side.
function New-StateIcon([System.Drawing.Color]$Color) {
    $bmp = New-Object System.Drawing.Bitmap 32, 32
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)
    $brush = New-Object System.Drawing.SolidBrush $Color
    $path  = New-Object System.Drawing.Drawing2D.GraphicsPath
    $x = 4; $y = 2; $w = 14; $h = 28; $d = 8          # phone body, rounded
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $g.FillPath($brush, $path)
    $g.FillRectangle([System.Drawing.Brushes]::White, 6, 6, 10, 17)   # screen
    $pen = New-Object System.Drawing.Pen $Color, 2.5
    $g.DrawArc($pen, 11, 9, 14, 14, -45, 90)                          # wave 1
    $g.DrawArc($pen, 6, 4, 24, 24, -45, 90)                           # wave 2
    $g.Dispose()
    return [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}

function Get-StateColors {
    return [ordered]@{
        blue   = [System.Drawing.Color]::FromArgb(0, 120, 215)    # app / shortcut icon
        grey   = [System.Drawing.Color]::FromArgb(128, 128, 128)  # watching
        green  = [System.Drawing.Color]::FromArgb(46, 160, 67)    # mirroring
        orange = [System.Drawing.Color]::FromArgb(240, 140, 0)    # needs attention
        red    = [System.Drawing.Color]::FromArgb(215, 50, 50)    # error
    }
}

# ---- save the .ico files used by the shortcuts ----------------------
function Save-AppIcons {
    foreach ($kv in (Get-StateColors).GetEnumerator()) {
        $file = Join-Path $script:AppDir ("scrcpy-mirror-{0}.ico" -f $kv.Key)
        try {
            $ico = New-StateIcon $kv.Value
            $fs = [System.IO.File]::Create($file); $ico.Save($fs); $fs.Close()
        } catch { Write-Log "icon save failed for $($kv.Key): $($_.Exception.Message)" }
    }
}

# ---- shortcut (.lnk) that starts the hidden tray app ----------------
function New-AppShortcut([string]$LinkPath) {
    $sh  = New-Object -ComObject WScript.Shell
    $lnk = $sh.CreateShortcut($LinkPath)
    $lnk.TargetPath       = Join-Path $env:WINDIR 'System32\wscript.exe'
    $lnk.Arguments        = '"' + (Join-Path $script:AppDir 'scrcpy-tray.vbs') + '"'
    $lnk.WorkingDirectory = $script:AppDir
    $icon = Join-Path $script:AppDir 'scrcpy-mirror-blue.ico'
    if (Test-Path $icon) { $lnk.IconLocation = $icon }
    $lnk.Description = 'scrcpy phone mirror (tray app)'
    $lnk.Save()
}
function Get-StartupLink { Join-Path ([Environment]::GetFolderPath('Startup')) 'scrcpy-mirror.lnk' }
function Get-DesktopLink { Join-Path ([Environment]::GetFolderPath('Desktop')) 'Phone Mirror (scrcpy).lnk' }

# ---- diagnostic report: one text file to send when something fails --
function Export-Diagnostics {
    $out = Join-Path $script:AppDir 'scrcpy-diagnostic.txt'
    $L = New-Object System.Collections.Generic.List[string]
    $L.Add("scrcpy tray diagnostic - $(Get-Date)")
    $L.Add("Windows : $([Environment]::OSVersion.VersionString)  64-bit OS: $([Environment]::Is64BitOperatingSystem)")
    $L.Add("PowerShell: $($PSVersionTable.PSVersion)")
    $L.Add("Folder  : $script:AppDir")
    $L.Add("scrcpy.exe present: $(Test-Path $script:ScrcpyExe)   adb.exe present: $(Test-Path $script:AdbExe)")
    if (Test-Path $script:ScrcpyExe) { $L.Add('--- scrcpy --version'); $L.Add((& $script:ScrcpyExe --version 2>&1 | Out-String)) }
    if (Test-Path $script:AdbExe)    { $L.Add('--- adb version');      $L.Add((& $script:AdbExe version 2>&1 | Out-String))
                                       $L.Add('--- adb devices -l');   $L.Add((& $script:AdbExe devices -l 2>&1 | Out-String)) }
    $L.Add('--- USB devices seen by Windows (Id | Name)')
    foreach ($d in (Get-UsbDevices)) { $L.Add("$($d.Id) | $($d.Name)") }
    $L.Add('--- last log lines')
    if (Test-Path $script:LogFile) { $L.Add((Get-Content $script:LogFile -Tail 40 | Out-String)) }
    foreach ($f in @($script:ErrLog, $script:OutLog)) {
        if (Test-Path $f) { $L.Add("--- $(Split-Path $f -Leaf)"); $L.Add((Get-Content $f -Tail 20 | Out-String)) }
    }
    $L | Set-Content -Path $out -Encoding UTF8
    return $out
}

. "$PSScriptRoot\scrcpy-shortcuts.ps1"
