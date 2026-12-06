# =====================================================================
#  scrcpy-tray.ps1 (v8.4) - the tray application
#  PURPOSE : sit in the system tray, open the phone mirror when the phone
#            is plugged in (or on double-click), and release/eject the
#            phone cleanly.
#  INPUT   : -Console   show messages in the console (scrcpy-start.bat)
#            -Diagnose  write scrcpy-diagnostic.txt and quit
#  OUTPUT  : tray icon + menu, scrcpy window, scrcpy-tray.log
#  NEW IN 8.1 : the setup guide (scrcpy-guide.ps1) now opens BY ITSELF
#            about 10 s after a phone is seen without USB debugging, and
#            it covers a child's phone (parent / child / PC steps).
#  RUN WITH: powershell -STA -File scrcpy-tray.ps1  (scrcpy-tray.vbs does it)
# =====================================================================
param([switch]$Console, [switch]$Diagnose)

. "$PSScriptRoot\scrcpy-common.ps1"
. "$PSScriptRoot\scrcpy-guide.ps1"
$script:ConsoleMode = [bool]$Console
Add-Type -AssemblyName System.Windows.Forms

if ($Diagnose) { $p = Export-Diagnostics; Write-Host "Report written: $p"; exit }

# ---- one instance only; a 2nd launch = "open the mirror now" --------
$openEvent = New-Object System.Threading.EventWaitHandle($false, [System.Threading.EventResetMode]::AutoReset, 'Local\scrcpy-tray-v8-open')
$created = $false
$mutex = New-Object System.Threading.Mutex($true, $script:MutexName, [ref]$created)
if (-not $created) {
    [void]$openEvent.Set()
    Write-Log 'Already running: asked it to open the mirror.'
    exit
}

if ((Test-Path $script:LogFile) -and ((Get-Item $script:LogFile).Length -gt 1MB)) { Remove-Item $script:LogFile -ErrorAction SilentlyContinue }
Remove-Item $script:FlagFile -ErrorAction SilentlyContinue
Write-Log '=== tray app started (v8.4) ==='

# =====================  STATE  =======================================
$script:mode           = 'idle'    # idle | probing | mirroring | retry | parked
$script:known          = @()
$script:probeRequest   = $true
$script:firstScan      = $true
$script:probePhoneish  = $true
$script:probeStart     = Get-Date
$script:probeDeadline  = Get-Date
$script:guideShown     = $false    # guide already opened for this plug-in?
$script:retryAt        = Get-Date
$script:proc           = $null
$script:mirrorStart    = Get-Date
$script:phoneSerial    = ''
$script:fails          = 0
$script:notifiedUnauth = $false
$script:guideOnClick   = $false
$script:busy           = $false

# =====================  TRAY ICON AND MENU  ==========================
$icons = @{}
foreach ($kv in (Get-StateColors).GetEnumerator()) { $icons[$kv.Key] = New-StateIcon $kv.Value }

$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Icon = $icons['grey']; $tray.Text = 'Phone mirror: starting'; $tray.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$miStatus = $menu.Items.Add('Status: starting'); $miStatus.Enabled = $false
[void]$menu.Items.Add('-')
$miOpen   = $menu.Items.Add('Open mirror now')
$miUnplug = $menu.Items.Add('Safely unplug phone')
$miForce  = $menu.Items.Add('Force close (no eject)')
[void]$menu.Items.Add('-')
$miGuide  = $menu.Items.Add('Phone setup guide...')
$miDiag   = $menu.Items.Add('Create diagnostic report')
$miStart  = New-Object System.Windows.Forms.ToolStripMenuItem 'Start with Windows'
$miStart.Checked = (Test-Path (Get-StartupLink))
[void]$menu.Items.Add($miStart)
[void]$menu.Items.Add('-')
$miExit   = $menu.Items.Add('Exit')
$tray.ContextMenuStrip = $menu

# change icon colour + texts (tray, menu AND the guide window's live line)
function Set-Status([string]$Color, [string]$Text, [string]$Tip = '') {
    $tray.Icon = $icons[$Color]
    if ($Tip) { $short = $Tip } else { $short = 'Phone mirror: ' + $Text }
    if ($short.Length -gt 62) { $short = $short.Substring(0, 62) }
    $tray.Text = $short
    $miStatus.Text = 'Status: ' + $Text
    Update-GuideStatus $Text $Color
    Write-Log "status [$Color] $Text"
}

function Show-Toast([string]$Title, [string]$Text, [bool]$Guide = $false) {
    $script:guideOnClick = $Guide
    if ($Text.Length -gt 240) { $Text = $Text.Substring(0, 240) }
    $tray.ShowBalloonTip(9000, $Title, $Text, [System.Windows.Forms.ToolTipIcon]::Info)
}

# =====================  ACTIONS  =====================================
function Begin-Probe([bool]$Phoneish) {
    $script:mode = 'probing'
    $script:probePhoneish = $Phoneish
    $script:probeStart = Get-Date
    $script:probeDeadline = (Get-Date).AddSeconds(45)
    $script:notifiedUnauth = $false
    $script:guideShown = $false
    Set-Status 'grey' 'looking for the phone...'
}

function Request-Open {
    if ($script:mode -eq 'mirroring') { Show-Toast 'Phone mirror' 'The mirror is already open.'; return }
    $script:fails = 0
    $nm = (Get-UsbDevices | ForEach-Object { $_.Name }) -join ' '
    Begin-Probe (Test-PhoneLike $nm @())
}

function Start-Mirror($state) {
    $script:phoneSerial = $state.Serial
    Write-Log "starting scrcpy for $($state.Serial)"
    $script:phoneName = Get-PhoneName $state.Serial
    Write-Log "phone name: $($script:phoneName)"
    $title = ($script:phoneName -replace '"', '')
    try {
        Set-MirrorIcon
        $script:proc = Start-Process -FilePath $script:ScrcpyExe `
            -ArgumentList ('--no-audio --window-title="' + $title + '"') `
            -WorkingDirectory $script:AppDir -NoNewWindow -PassThru `
            -RedirectStandardOutput $script:OutLog -RedirectStandardError $script:ErrLog
        $null = $script:proc.Handle
    } catch {
        Set-Status 'red' 'cannot start scrcpy.exe'
        Show-Toast 'Phone mirror' ("Cannot start scrcpy.exe: " + $_.Exception.Message) $false
        $script:mode = 'idle'; return
    }
    $script:mirrorStart = Get-Date
    $script:mode = 'mirroring'
    Set-Status 'green' ('mirrored: ' + $script:phoneName) ('Phone mirrored: ' + $script:phoneName)
}

function Stop-AndEject([string]$Why) {
    Write-Log "stop and eject ($Why)"
    if ($script:proc -and -not $script:proc.HasExited) { try { $script:proc.Kill() } catch {} ; Start-Sleep -Milliseconds 500 }
    Get-Process -Name scrcpy -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Stop-Adb
    Remove-Item $script:FlagFile -ErrorAction SilentlyContinue
    $r = Invoke-PhoneEject $script:phoneSerial
    Write-Log "eject result: ok=$($r.Ok) $($r.Detail)"
    if ($r.Ok) { Show-Toast 'Safe To Remove Hardware' 'The phone has been released. You can unplug it.' }
    else       { Show-Toast 'Phone released' ("adb is stopped, so unplugging is safe. (Windows eject: " + $r.Detail + ")") }
    $script:mode = 'parked'
    Set-Status 'grey' 'stopped - unplug to re-arm'
}

function Force-Close {
    Write-Log 'force close'
    if ($script:proc -and -not $script:proc.HasExited) { try { $script:proc.Kill() } catch {} }
    Get-Process -Name scrcpy -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Stop-Adb
    $script:mode = 'parked'
    Set-Status 'grey' 'force closed - unplug or Open mirror now'
}

function Exit-App {
    Write-Log 'exit requested'
    if ($script:proc -and -not $script:proc.HasExited) { try { $script:proc.Kill() } catch {} }
    Stop-Adb
    $tray.Visible = $false; $tray.Dispose()
    $timer.Stop()
    try { $mutex.ReleaseMutex() } catch {}
    $context.ExitThread()
}

# =====================  THE CLOCK: every 3 seconds  ==================
function Invoke-Tick {
    if ($script:busy) { return }
    $script:busy = $true
    try {
        if ($openEvent.WaitOne(0)) { Request-Open }

        if ((Test-Path $script:FlagFile) -and $script:mode -ne 'parked') { Stop-AndEject 'stop flag'; return }
        if ((Test-Path $script:FlagFile) -and $script:mode -eq 'parked') { Remove-Item $script:FlagFile -ErrorAction SilentlyContinue }

        $usb = Get-UsbDevices
        $ids = @($usb | ForEach-Object { $_.Id })
        $newIds = @($ids | Where-Object { $script:known -notcontains $_ })
        $script:known = $ids

        switch ($script:mode) {
            'idle' {
                if ($newIds.Count -gt 0 -or $script:probeRequest) {
                    $script:probeRequest = $false
                    $names = ($usb | Where-Object { $newIds -contains $_.Id } | ForEach-Object { $_.Name }) -join ' '
                                    $newDevs = @($usb | Where-Object { $newIds -contains $_.Id })
                    if ($script:firstScan) { $newDevs = @() }
                    $script:firstScan = $false
                    $phoneish = Test-PhoneLike $names $newDevs
                    Write-Log "new USB device(s): $($newIds.Count)  phone-like: $phoneish"
                    if ($newIds.Count -gt 0 -or $phoneish) { Begin-Probe $phoneish }
                }
            }
            'probing' {
                $st = Get-AdbState
                $elapsed = ((Get-Date) - $script:probeStart).TotalSeconds
                if ($st.State -eq 'noadb') { Set-Status 'red' 'adb.exe not found'; Show-Toast 'Phone mirror' 'adb.exe is missing from this folder. Copy these scripts into the official scrcpy folder.'; $script:mode = 'idle'; break }
                if ($st.State -eq 'device') { Start-Mirror $st; break }
                if ($st.State -eq 'offline') { Stop-Adb }
                if ($st.State -eq 'unauthorized') {
                    Set-Status 'orange' 'unlock the phone and tap Allow'
                    if (-not $script:notifiedUnauth) {
                        $script:notifiedUnauth = $true
                        Show-Toast 'Phone mirror - action needed' 'Unlock the phone, then tap "Allow" (tick "Always allow") on the "Allow USB debugging?" box. Click here for help.' $true
                    }
                }
                # phone seen, but adb sees nothing after ~10 s: open the guide by itself
                if (($st.State -eq 'none' -or $st.State -eq 'offline') -and $script:probePhoneish -and $elapsed -ge 10 -and -not $script:guideShown) {
                    $script:guideShown = $true
                    Set-Status 'orange' 'phone seen, USB debugging not available'
                    if (-not (Show-GuideAuto)) {
                        Show-Toast 'Phone mirror - setup needed' 'The phone is connected but USB debugging is not available. Click here for a step-by-step guide.' $true
                    }
                }
                if ((Get-Date) -gt $script:probeDeadline) {
                    $script:mode = 'idle'
                    if ($st.State -eq 'unauthorized') {
                        Set-Status 'orange' 'waiting for your approval (replug or double-click)'
                    } else {
                        Stop-Adb
                        if ($script:probePhoneish) { Set-Status 'orange' 'phone seen, USB debugging not available' }
                        else { Set-Status 'grey' 'watching for your phone' }
                    }
                }
            }
            'mirroring' {
                if ($script:proc.HasExited) {
                    $code = $script:proc.ExitCode; if ($null -eq $code) { $code = -1 }
                    $secs = ((Get-Date) - $script:mirrorStart).TotalSeconds
                    Write-Log ('scrcpy ended: exit code {0} after {1:N0}s' -f $code, $secs)
                    foreach ($f in @($script:OutLog, $script:ErrLog)) { if (Test-Path $f) { Get-Content $f -Tail 15 | ForEach-Object { Write-Log ('  scrcpy> ' + $_) } } }
                    Stop-Adb
                    if (-not (Test-PhonePresent $script:phoneSerial)) {
                        $script:mode = 'idle'; Set-Status 'grey' 'phone unplugged - watching'
                    } elseif ($code -eq 0 -and $secs -ge 3) {
                        Stop-AndEject 'mirror closed by user'
                    } else {
                        $script:fails++
                        $tail = ''
                        if (Test-Path $script:ErrLog) { $tail = (Get-Content $script:ErrLog -Tail 3 | Out-String).Trim() }
                        if ($script:fails -ge 3) {
                            $script:mode = 'idle'
                            Set-Status 'red' 'scrcpy keeps failing - see log'
                            Show-Toast 'Phone mirror - error' ("scrcpy failed 3 times. " + $tail + " Right-click the icon > Create diagnostic report.") $false
                        } else {
                            $script:mode = 'retry'; $script:retryAt = (Get-Date).AddSeconds(10)
                            Set-Status 'orange' ('scrcpy failed, retrying (' + $script:fails + '/3)')
                        }
                    }
                }
            }
            'retry'   { if ((Get-Date) -gt $script:retryAt) { Begin-Probe $true } }
            'parked'  {
                if (-not (Test-PhonePresent $script:phoneSerial)) {
                    $script:mode = 'idle'; $script:fails = 0
                    Set-Status 'grey' 'phone unplugged - watching'
                }
            }
        }
    } catch {
        Write-Log ('tick error: ' + $_.Exception.Message)
    } finally { $script:busy = $false }
}

# =====================  WIRING  ======================================
$tray.Add_MouseDoubleClick({ param($s, $e) if ($e.Button -eq 'Left') { Request-Open } })
$tray.Add_BalloonTipClicked({ if ($script:guideOnClick) { Show-Guide } })
$miOpen.Add_Click({ Request-Open })
$miUnplug.Add_Click({ Stop-AndEject 'menu' })
$miForce.Add_Click({ Force-Close })
$miGuide.Add_Click({ Show-Guide })
$miDiag.Add_Click({ $p = Export-Diagnostics; Start-Process notepad.exe $p })
$miStart.Add_Click({
    if ($miStart.Checked) { Remove-Item (Get-StartupLink) -ErrorAction SilentlyContinue; $miStart.Checked = $false }
    else { New-AppShortcut (Get-StartupLink); $miStart.Checked = $true }
})
$miExit.Add_Click({ Exit-App })

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$timer.Add_Tick({ Invoke-Tick })
$timer.Start()
Set-Status 'grey' 'watching for your phone'
Show-Toast 'Phone mirror' 'Running in the tray. Plug in your phone, or double-click this icon.'

$context = New-Object System.Windows.Forms.ApplicationContext
[System.Windows.Forms.Application]::Run($context)
Write-Log '=== tray app stopped ==='
