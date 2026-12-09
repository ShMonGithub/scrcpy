# =====================================================================
#  scrcpy-setup.ps1 (v8.3) - one-time installer, with a clean dialog
#  PURPOSE : remove old versions, create icons and the launcher .exe,
#            add shortcuts (Startup folder = start with Windows, Desktop,
#            Start menu), then start the tray app.
#            No console window: a small progress box, then a message box.
#  INPUT   : -Uninstall  removes the shortcuts and stops the app
#  OUTPUT  : message boxes; shortcuts; .ico files and PhoneMirror.exe here;
#            details in scrcpy-tray.log
# =====================================================================
    if ($Uninstall) {
        Remove-Item (Get-StartupLink), (Get-DesktopLink), (Get-StartMenuLink) -ErrorAction SilentlyContinue
        $launcher = Join-Path $script:AppDir 'PhoneMirror.exe'
        Remove-Item $launcher -Force -ErrorAction SilentlyContinue
        $form.Close()
        if (-not $Quiet) {
            if (Test-Path $launcher) {
                Show-Box "The shortcuts are removed and the app is stopped, but PhoneMirror.exe could not be deleted (it is still in use).`nClose it, then delete it by hand.`nIf the taskbar still shows a Phone Mirror button, right-click it and choose Unpin from taskbar." 'Warning'
            } else {
                Show-Box "Phone Mirror is uninstalled: the shortcuts and PhoneMirror.exe are removed and the app is stopped.`nIf the taskbar still shows a Phone Mirror button, right-click it and choose Unpin from taskbar.`nYou can then delete this folder." 'Information'
            }
        }
        exit
    }
. "$PSScriptRoot\scrcpy-common.ps1"
$script:ConsoleMode = $false
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$Title = 'Phone Mirror (scrcpy) - setup'

function Show-Box([string]$Text, [string]$Icon) {
    [void][System.Windows.Forms.MessageBox]::Show($Text, $Title, 'OK', $Icon)
}

# ---- small progress box -----------------------------------------------
$form = New-Object System.Windows.Forms.Form
$form.Text = $Title
$form.Size = New-Object System.Drawing.Size(460, 150)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false; $form.MinimizeBox = $false; $form.ControlBox = $false
$form.TopMost = $true
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)
try { $form.Icon = New-StateIcon ((Get-StateColors)['blue']) } catch {}
$lbl = New-Object System.Windows.Forms.Label
$lbl.SetBounds(16, 16, 410, 40)
$bar = New-Object System.Windows.Forms.ProgressBar
$bar.Style = 'Marquee'; $bar.SetBounds(16, 64, 410, 20)
$form.Controls.AddRange(@($lbl, $bar))

function Say([string]$Text) {
    $lbl.Text = $Text
    Write-Log "setup: $Text"
    [System.Windows.Forms.Application]::DoEvents()
}

$form.Show()
[System.Windows.Forms.Application]::DoEvents()

try {
    Say 'Stopping old copies of the app...'
    Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessId -ne $PID -and $_.Name -match '^(powershell|cmd|wscript|cscript)\.exe$' -and $_.CommandLine -match 'scrcpy-(watch|tray|auto)' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Get-Process -Name scrcpy -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Stop-Adb

    $oldVbs = Join-Path ([Environment]::GetFolderPath('Startup')) 'scrcpy-auto.vbs'
    if (Test-Path $oldVbs) { Remove-Item $oldVbs -Force }
    $oldLnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'scrcpy-mirror.lnk'
    if (Test-Path $oldLnk) { Remove-Item $oldLnk -Force }

    if ($Uninstall) {
        Remove-Item (Get-StartupLink), (Get-DesktopLink), (Get-StartMenuLink) -ErrorAction SilentlyContinue
        $launcher = Join-Path $script:AppDir 'PhoneMirror.exe'
        Remove-Item $launcher -Force -ErrorAction SilentlyContinue
        $form.Close()
        if (Test-Path $launcher) {
            Show-Box "The shortcuts are removed and the app is stopped, but PhoneMirror.exe could not be deleted (it is still in use).`nClose it, then delete it by hand.`nIf the taskbar still shows a Phone Mirror button, right-click it and choose Unpin from taskbar." 'Warning'
        } else {
            Show-Box "Phone Mirror is uninstalled: the shortcuts and PhoneMirror.exe are removed and the app is stopped.`nIf the taskbar still shows a Phone Mirror button, right-click it and choose Unpin from taskbar.`nYou can then delete this folder." 'Information'
        }
        exit
    }

    if (-not (Test-Path $script:ScrcpyExe) -or -not (Test-Path $script:AdbExe)) {
        $form.Close()
        Show-Box ("scrcpy.exe or adb.exe was not found in this folder:`n" + $script:AppDir + "`n`nCopy these scripts INTO the unzipped official scrcpy folder, then run the setup again.`nOfficial download: https://github.com/Genymobile/scrcpy/releases") 'Error'
        exit 1
    }

    Say 'Preparing the scripts...'
    Get-ChildItem -Path $script:AppDir -Include *.bat, *.ps1, *.vbs -Recurse | Unblock-File

    Say 'Creating the icons...'
    Save-AppIcons

    Say 'Building the launcher (a few seconds)...'
    $launcherOk = New-Launcher

    Say 'Creating the shortcuts...'
    New-AppShortcut (Get-StartupLink)
    New-AppShortcut (Get-DesktopLink)
    New-AppShortcut (Get-StartMenuLink)

    Say 'Starting the app...'
    Start-Process -FilePath (Join-Path $env:WINDIR 'System32\wscript.exe') -ArgumentList ('"' + (Join-Path $script:AppDir 'scrcpy-tray.vbs') + '"')
    Start-Sleep -Milliseconds 1200
    $form.Close()

    $msg = "Phone Mirror is installed and running.`n`n" +
           "- Look for the phone icon near the clock (click the ^ arrow if it is hidden).`n" +
           "- It starts with Windows. Shortcuts are on the Desktop and in the Start menu.`n" +
           "- To pin it to the taskbar: Start menu > Phone Mirror (scrcpy) > right-click > Pin to taskbar.`n`n" +
           "First time with a phone? Right-click the tray icon > Phone setup guide."
    if (-not $launcherOk) { $msg += "`n`nNote: the launcher could not be built, so the shortcuts use the script launcher (see scrcpy-tray.log)." }
    Show-Box $msg 'Information'
}
catch {
    try { $form.Close() } catch {}
    Show-Box ("Setup failed:`n`n" + $_.Exception.Message + "`n`nDetails: scrcpy-tray.log in " + $script:AppDir) 'Error'
    exit 1
}
