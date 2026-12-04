# =====================================================================
#  scrcpy-setup.ps1 (v8) - one-time installer (run via scrcpy-setup.bat)
#  PURPOSE : remove old versions, create icons, add a shortcut to the
#            Startup folder (start with Windows) and one on the Desktop,
#            then start the tray app.
#  INPUT   : -Uninstall  removes the shortcuts and stops the app
#  OUTPUT  : messages; shortcuts; .ico files in this folder
# =====================================================================
param([switch]$Uninstall)
. "$PSScriptRoot\scrcpy-common.ps1"
$script:ConsoleMode = $true

# ---- stop every running scrcpy script / process (old or new) --------
Write-Host '[1] Stopping old watchers and adb...'
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object { $_.ProcessId -ne $PID -and $_.Name -match '^(powershell|cmd|wscript|cscript)\.exe$' -and $_.CommandLine -match 'scrcpy-(watch|tray|auto)' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Get-Process -Name scrcpy -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Stop-Adb

# ---- old v4-v7 autostart entry (scrcpy-auto.vbs) --------------------
$oldVbs = Join-Path ([Environment]::GetFolderPath('Startup')) 'scrcpy-auto.vbs'
if (Test-Path $oldVbs) { Remove-Item $oldVbs -Force; Write-Host '    removed the old scrcpy-auto.vbs' }

if ($Uninstall) {
    Remove-Item (Get-StartupLink), (Get-DesktopLink) -ErrorAction SilentlyContinue
    Write-Host 'Uninstalled: shortcuts removed. You can delete this folder.'; exit
}

if (-not (Test-Path $script:ScrcpyExe) -or -not (Test-Path $script:AdbExe)) {
    Write-Host 'ERROR: scrcpy.exe / adb.exe not found in this folder.'
    Write-Host 'Copy these scripts INTO the unzipped official scrcpy folder, then run setup again.'
    Write-Host 'Official download: https://github.com/Genymobile/scrcpy/releases'
    exit 1
}

Write-Host '[2] Unblocking the scripts (so Windows stops asking "Run?")...'
Get-ChildItem -Path $script:AppDir -Include *.bat, *.ps1, *.vbs -Recurse | Unblock-File

Write-Host '[3] Creating the icons...'
Save-AppIcons

Write-Host '[4] Creating shortcuts (Startup folder + Desktop)...'
New-AppShortcut (Get-StartupLink)
New-AppShortcut (Get-DesktopLink)

Write-Host '[5] Starting the tray app now...'
Start-Process -FilePath (Join-Path $env:WINDIR 'System32\wscript.exe') -ArgumentList ('"' + (Join-Path $script:AppDir 'scrcpy-tray.vbs') + '"')

Write-Host ''
Write-Host 'DONE. Look for the phone icon near the clock (click ^ if hidden).'
Write-Host 'First time with a phone? Right-click the icon > "Phone setup guide...".'
