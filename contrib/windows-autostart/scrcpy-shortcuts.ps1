# =====================================================================
#  scrcpy-shortcuts.ps1 (v8.2) - clean icons, launcher .exe, shortcuts
#  PURPOSE : replaces the v8 icon and shortcut code (loaded at the end of
#            scrcpy-common.ps1, so these functions win).
#            - icons: real multi-size .ico files (16 to 256 px, sharp)
#            - PhoneMirror.exe: a tiny launcher built on THIS PC at setup
#              (no download); gives a real program icon that can be
#              pinned to the taskbar / Start menu
#            - shortcuts: Desktop, Startup folder, Start menu
#  INPUT   : none (defines functions)
# =====================================================================
Add-Type -AssemblyName System.Drawing

function New-PhoneBitmap([System.Drawing.Color]$Color, [int]$Size) {
    $bmp = New-Object System.Drawing.Bitmap $Size, $Size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.ScaleTransform($Size / 32.0, $Size / 32.0)
    $brush = New-Object System.Drawing.SolidBrush $Color
    $path  = New-Object System.Drawing.Drawing2D.GraphicsPath
    $x = 4; $y = 2; $w = 14; $h = 28; $d = 8
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $g.FillPath($brush, $path)
    $g.FillRectangle([System.Drawing.Brushes]::White, 6, 6, 10, 17)
    $pen = New-Object System.Drawing.Pen $Color, 2.5
    $g.DrawArc($pen, 11, 9, 14, 14, -45, 90)
    $g.DrawArc($pen, 6, 4, 24, 24, -45, 90)
    $g.Dispose()
    return $bmp
}

# write a .ico that holds several PNG-compressed sizes
function Save-IcoFile([System.Drawing.Color]$Color, [string]$Path) {
    $sizes = @(16, 24, 32, 48, 64, 256)
    $png = @()
    foreach ($s in $sizes) {
        $bmp = New-PhoneBitmap $Color $s
        $ms = New-Object System.IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $png += ,($ms.ToArray())
        $bmp.Dispose(); $ms.Dispose()
    }
    $fs = [System.IO.File]::Create($Path)
    $bw = New-Object System.IO.BinaryWriter $fs
    $bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    for ($i = 0; $i -lt $sizes.Count; $i++) {
        $dim = $sizes[$i]; if ($dim -ge 256) { $dim = 0 }
        $bw.Write([byte]$dim); $bw.Write([byte]$dim); $bw.Write([byte]0); $bw.Write([byte]0)
        $bw.Write([uint16]1); $bw.Write([uint16]32)
        $bw.Write([uint32]$png[$i].Length); $bw.Write([uint32]$offset)
        $offset += $png[$i].Length
    }
    foreach ($p in $png) { $bw.Write([byte[]]$p) }
    $bw.Close(); $fs.Close()
}

function Save-AppIcons {
    foreach ($kv in (Get-StateColors).GetEnumerator()) {
        $file = Join-Path $script:AppDir ("scrcpy-mirror-{0}.ico" -f $kv.Key)
        try { Save-IcoFile $kv.Value $file }
        catch { Write-Log "icon save failed for $($kv.Key): $($_.Exception.Message)" }
    }
}

# ---- PhoneMirror.exe: a launcher that starts the hidden tray app ----
function New-Launcher {
    $exe = Join-Path $script:AppDir 'PhoneMirror.exe'
    $ico = Join-Path $script:AppDir 'scrcpy-mirror-blue.ico'
    $src = @'
using System;
using System.Diagnostics;
using System.IO;
public static class PhoneMirrorLauncher {
    [STAThread]
    public static void Main() {
        string dir = AppDomain.CurrentDomain.BaseDirectory;
        string vbs = Path.Combine(dir, "scrcpy-tray.vbs");
        string wscript = Path.Combine(Environment.GetEnvironmentVariable("WINDIR"), "System32\\wscript.exe");
        ProcessStartInfo psi = new ProcessStartInfo(wscript, "\"" + vbs + "\"");
        psi.WorkingDirectory = dir;
        psi.UseShellExecute = false;
        psi.CreateNoWindow = true;
        Process.Start(psi);
    }
}
'@
    foreach ($withIcon in @($true, $false)) {
        try {
            $prov = New-Object Microsoft.CSharp.CSharpCodeProvider
            $cp = New-Object System.CodeDom.Compiler.CompilerParameters
            $cp.GenerateExecutable = $true
            $cp.OutputAssembly = $exe
            [void]$cp.ReferencedAssemblies.Add('System.dll')
            $opt = '/target:winexe /optimize+'
            if ($withIcon -and (Test-Path $ico)) { $opt += ' /win32icon:"' + $ico + '"' }
            elseif ($withIcon) { continue }
            $cp.CompilerOptions = $opt
            $cr = $prov.CompileAssemblyFromSource($cp, $src)
            if (-not $cr.Errors.HasErrors) { Write-Log "launcher built (icon embedded: $withIcon)"; return $true }
            foreach ($e in $cr.Errors) { Write-Log ('launcher compile: ' + $e.ErrorText) }
        } catch { Write-Log ('launcher build failed: ' + $_.Exception.Message) }
    }
    return $false
}

# ---- shortcut (.lnk): the launcher .exe if built, else wscript ------
function New-AppShortcut([string]$LinkPath) {
    $exe = Join-Path $script:AppDir 'PhoneMirror.exe'
    $sh  = New-Object -ComObject WScript.Shell
    $lnk = $sh.CreateShortcut($LinkPath)
    if (Test-Path $exe) {
        $lnk.TargetPath = $exe
        $lnk.Arguments  = ''
    } else {
        $lnk.TargetPath = Join-Path $env:WINDIR 'System32\wscript.exe'
        $lnk.Arguments  = '"' + (Join-Path $script:AppDir 'scrcpy-tray.vbs') + '"'
    }
    $lnk.WorkingDirectory = $script:AppDir
    $icon = Join-Path $script:AppDir 'scrcpy-mirror-blue.ico'
    if (Test-Path $icon) { $lnk.IconLocation = $icon + ',0' }
    $lnk.WindowStyle = 7
    $lnk.Description = 'Phone Mirror (scrcpy) - starts the tray app'
    $lnk.Save()
    try {
        if (-not ('PmWin' -as [type])) { Add-Type -TypeDefinition $script:PmWinSource }
        $hr = [PmWin]::SetLinkAppId($LinkPath, 'PhoneMirror.ScrcpyTray')
        if ($hr -ne 0) { Write-Log ("shortcut AppID failed: hr=$hr for $LinkPath") }
    } catch { Write-Log ('shortcut AppID error: ' + $_.Exception.Message) }
}
function Get-StartupLink   { Join-Path ([Environment]::GetFolderPath('Startup'))  'Phone Mirror (scrcpy).lnk' }
function Get-DesktopLink   { Join-Path ([Environment]::GetFolderPath('Desktop'))  'Phone Mirror (scrcpy).lnk' }
function Get-StartMenuLink { Join-Path ([Environment]::GetFolderPath('Programs')) 'Phone Mirror (scrcpy).lnk' }

function Set-AppIdentity {
    try {
        if (-not ('Win32.PhoneMirrorShell' -as [type])) {
            Add-Type -Namespace Win32 -Name PhoneMirrorShell -MemberDefinition '[DllImport("shell32.dll")] public static extern int SetCurrentProcessExplicitAppUserModelID([MarshalAs(UnmanagedType.LPWStr)] string appId);'
        }
        [void][Win32.PhoneMirrorShell]::SetCurrentProcessExplicitAppUserModelID('PhoneMirror.ScrcpyTray')
    } catch {}
}
Set-AppIdentity

function Test-PhoneLike([string]$Names, $Devices) {
    $byName = ($Names -match 'ADB|Android|SAMSUNG|Galaxy|SM-|Mobile|Pixel|Xiaomi|Redmi|POCO|OnePlus|Huawei|Honor|Motorola|Phone|MTP')
    $vid = 'VID_(04E8|18D1|2717|12D1|2A70|22B8|1004|0FCE|0BB4|22D9|19D2|2E04|2D95|05C6)'
    $byVid = $false
    foreach ($d in @($Devices)) { if ([string]$d.Id -match $vid) { $byVid = $true } }
    $ids = ((@($Devices) | ForEach-Object { $_.Id }) -join ' ; ')
    if ($ids.Length -gt 500) { $ids = $ids.Substring(0, 500) }
    Write-Log "phone-like check: byName=$byName byVid=$byVid ids=$ids"
    return ($byName -or $byVid)
}

function Set-MirrorIcon {
    try {
        $png = Join-Path $script:AppDir 'scrcpy-mirror-blue.png'
        if (-not (Test-Path $png)) {
            $bmp = New-PhoneBitmap ((Get-StateColors)['blue']) 256
            $bmp.Save($png, [System.Drawing.Imaging.ImageFormat]::Png)
            $bmp.Dispose()
        }
        $env:SCRCPY_ICON_PATH = $png
    } catch { Write-Log ('mirror icon: ' + $_.Exception.Message) }
}

. "$PSScriptRoot\scrcpy-identity.ps1"
