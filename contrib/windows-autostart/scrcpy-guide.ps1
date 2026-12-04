# =====================================================================
#  scrcpy-guide.ps1 (v8.1) - the "Phone setup guide" window
#  PURPOSE : explain, step by step, how to switch on USB debugging, for
#            (a) your own phone, or (b) a CHILD's phone managed by a
#            parental-control app. Steps are split into "parent's phone",
#            "child's phone" and "PC".
#  INPUT   : none (defines functions; loaded by scrcpy-tray.ps1)
#  OUTPUT  : Show-Guide (opens the window), Update-GuideStatus (live line),
#            Show-GuideAuto (opens it by itself if allowed),
#            scrcpy-settings.json (remembers your choices)
#  NOTE    : the window is NOT modal, so the tray app keeps watching the
#            phone while it is open, and the status line updates live.
# =====================================================================
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$script:SettingsFile = Join-Path $PSScriptRoot 'scrcpy-settings.json'
$script:GuideForm = $null
$script:G = @{}

# ---- remembered choices ---------------------------------------------
function Get-Settings {
    $s = @{ AutoGuide = $true; Whose = 'own'; ParentApp = 'familylink'; Brand = 'Samsung Galaxy'; DevVisible = $false }
    if (Test-Path $script:SettingsFile) {
        try {
            $j = Get-Content $script:SettingsFile -Raw | ConvertFrom-Json
            foreach ($p in $j.PSObject.Properties) { $s[$p.Name] = $p.Value }
        } catch {}
    }
    return $s
}
function Save-Settings($s) {
    try { $s | ConvertTo-Json | Set-Content -Path $script:SettingsFile -Encoding UTF8 } catch {}
}

# ---- phone brands: where the menus are --------------------------------
$script:BrandSteps = [ordered]@{
    'Samsung Galaxy' = @{
        Show  = 'Settings > About phone > Software information. Tap "Build number" 7 times, then enter the phone PIN. "Developer mode has been turned on" means success.'
        Dev   = 'Settings > scroll to the very bottom > Developer options. Make sure the switch at the top is ON. Scroll to the "Debugging" section and switch "USB debugging" ON, then tap OK.'
        Extra = 'No box? Pull down the notification bar, tap "Charging this device via USB" and choose "Transferring files". Also switch OFF Settings > Security and privacy > Auto Blocker (it blocks USB debugging).'
    }
    'Google Pixel / stock Android' = @{
        Show  = 'Settings > About phone. Tap "Build number" 7 times, then enter the phone PIN.'
        Dev   = 'Settings > System > Developer options. Make sure the switch at the top is ON. In the "Debugging" section switch "USB debugging" ON and tap OK.'
        Extra = 'No box? Pull down the notification bar, tap "Charging this device via USB" and choose "File transfer".'
    }
    'Xiaomi / Redmi / POCO' = @{
        Show  = 'Settings > About phone. Tap "OS version" (or "MIUI version") 7 times.'
        Dev   = 'Settings > Additional settings > Developer options. Make sure the switch at the top is ON. In the "Debugging" section switch "USB debugging" ON and tap OK. (To control the phone from the PC also switch ON "USB debugging (Security settings)".)'
        Extra = 'No box? Pull down the notification bar > USB > "File transfer".'
    }
    'Other Android' = @{
        Show  = 'Settings > About phone (sometimes under "Software information"). Tap "Build number" 7 times.'
        Dev   = 'Settings > Developer options (or System > Developer options). Make sure the switch at the top is ON, then find "USB debugging" (usually in the "Debugging" section) and switch it ON.'
        Extra = 'No box? Notification bar > USB > "File transfer".'
    }
}

# ---- parent apps: what the PARENT does on the parent's phone ----------
# 'Verified' = steps checked against public sources. Others are generic.
$script:ParentApps = @(
    @{ Key = 'familylink'; Text = 'Google Family Link' },
    @{ Key = 'msfamily';   Text = 'Microsoft Family Safety' },
    @{ Key = 'builtin';    Text = 'Android Parental Controls (Settings, PIN)' },
    @{ Key = 'qustodio';   Text = 'Qustodio' },
    @{ Key = 'norton';     Text = 'Norton Family' },
    @{ Key = 'other';      Text = 'Other / not sure' }
)
$script:ParentSteps = @{
    'familylink' = @(
        '1. Open the Family Link app and tap your child (or open familylink.google.com in any browser and select your child).',
        '2. Open "Controls", then scroll down to the child''s device (listed under the signed-in devices).',
        '3. Open that device''s settings and switch "Developer options" ON.',
        '4. Menu names change with app versions: look for the words "Developer options" or "developer".',
        '5. The child''s phone must be on, online and recently used, so that the change reaches it.'
    )
    'builtin' = @(
        'Nothing to do on the parent''s phone: with Android''s built-in Parental Controls (Settings > Parental Controls, Android 16 and later) the parent types the PIN on the CHILD''s phone when asked.'
    )
    'msfamily' = @(
        '1. Open the Microsoft Family Safety app (or account.microsoft.com/family), select the child, then the child''s device or app and permission settings.',
        '2. Look for a setting that allows changing device settings, "Developer options" or USB debugging.',
        '3. Not verified: I found no public documentation of such a switch. If you find none, pause the protection on the child''s phone for this one-time setup and turn it back on afterwards.'
    )
    'qustodio' = @(
        '1. Open the Qustodio parent app or the family portal, select the child and the device.',
        '2. Look for a rule about device settings, "Developer options" or USB debugging.',
        '3. Not verified for this app. If there is none, temporarily disable the protection on that device, then re-enable it afterwards.'
    )
    'norton' = @(
        '1. Open the Norton Family parent app or portal, select the child and the device.',
        '2. Look for a rule about device settings, "Developer options" or USB debugging.',
        '3. Not verified for this app. If there is none, temporarily disable the protection on that device, then re-enable it afterwards.'
    )
    'other' = @(
        '1. Open the parental-control app you use on the parent''s phone and select your child''s device.',
        '2. Look for a setting named "Developer options", "USB debugging" or "allow changes to settings", and allow it.',
        '3. If the app has no such setting, check its help page, or pause the protection for this one-time setup.'
    )
}

# ---- build the text shown in the big box ------------------------------
function Get-PcLines([string]$Extra) {
    $x = @(
        '1. Keep the tray app running (phone icon near the clock).',
        '2. Plug the phone in with a DATA cable (a charge-only cable will not work) and unlock the phone.',
        '3. Wait up to a minute. The icon turns orange while it waits for you.',
        '4. On the phone, tap "Allow" on the box "Allow USB debugging?" (tick "Always allow from this computer").',
        '5. The mirror opens by itself and the icon turns green. If not, right-click the icon > "Open mirror now".',
        '6. Still stuck? Right-click the icon > "Create diagnostic report".'
    )
    if ($Extra) { $x += ('   ' + $Extra) }
    return $x
}

function Get-GuideText([string]$Whose, [string]$App, [string]$Brand, [bool]$DevVisible) {
    $b = $script:BrandSteps[$Brand]
    if (-not $b) { $b = $script:BrandSteps['Other Android'] }
    $L = New-Object System.Collections.Generic.List[string]
    if ($Whose -eq 'child') {
        $L.Add("=== 1. ON THE PARENT'S PHONE (or any web browser) ===")
        foreach ($t in $script:ParentSteps[$App]) { $L.Add($t) }
        $L.Add('')
        $L.Add("=== 2. ON THE CHILD'S PHONE ===")
        $L.Add('1. Keep the phone connected to the internet for a minute so the parent''s change arrives.')
        $n = 2
        if (-not $DevVisible) { $L.Add("${n}. Show Developer options (hidden until you do this once): " + $b.Show); $n++ }
        $L.Add("${n}. Turn on USB debugging: " + $b.Dev)
        $L.Add('   If it says the action is not allowed, or the switch is greyed out, step 1 has not reached the phone yet: wait and retry.')
        $L.Add('   On recent Android versions the phone may ask for the Parental Controls PIN.')
        $L.Add('')
        $L.Add('=== 3. ON THE PC ===')
        foreach ($t in (Get-PcLines $b.Extra)) { $L.Add($t) }
        $L.Add('')
        $L.Add('=== AFTERWARDS (optional) ===')
        $L.Add('Developer options also lets a child bypass screen-time limits from a PC. Many parents switch the Developer options setting OFF again in the parent app when they are done.')
    } else {
        $L.Add('=== ON THE PHONE ===')
        $n = 1
        if (-not $DevVisible) { $L.Add("${n}. Show Developer options (hidden until you do this once): " + $b.Show); $n++ }
        $L.Add("${n}. Turn on USB debugging: " + $b.Dev)
        $L.Add('')
        $L.Add('=== ON THE PC ===')
        foreach ($t in (Get-PcLines $b.Extra)) { $L.Add($t) }
    }
    return ($L -join "`r`n")
}

# ---- window ---------------------------------------------------------
function New-GuideRadio($Parent, [string]$Text, [int]$X, [int]$Y, [string]$Tag) {
    $r = New-Object System.Windows.Forms.RadioButton
    $r.Text = $Text; $r.Tag = $Tag; $r.AutoSize = $true
    $r.Location = New-Object System.Drawing.Point($X, $Y)
    $Parent.Controls.Add($r)
    return $r
}

# recompute the text + remember the choices
function Update-GuideText {
    $G = $script:G
    if (-not $G.Ready) { return }
    $whose = 'own'; if ($G.rbChild.Checked) { $whose = 'child' }
    $app = 'other'
    foreach ($r in $G.appRadios) { if ($r.Checked) { $app = [string]$r.Tag } }
    $brand = [string]$G.combo.SelectedItem
    $G.gbApp.Enabled = ($whose -eq 'child')
    $dev = [bool]$G.chkDev.Checked
    $dev = [bool]$G.chkDev.Checked
    $G.box.Text = Get-GuideText $whose $app $brand $dev
    Save-Settings @{ AutoGuide = $G.chk.Checked; Whose = $whose; ParentApp = $app; Brand = $brand; DevVisible = $dev }
}

function Show-Guide {
    if ($script:GuideForm -and -not $script:GuideForm.IsDisposed) {
        $script:GuideForm.Show(); $script:GuideForm.Activate(); return
    }
    $s = Get-Settings
    $G = @{ Ready = $false }
    $script:G = $G

    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Phone setup guide - about one minute, only once'
    $f.Size = New-Object System.Drawing.Size(640, 760)
    $f.StartPosition = 'CenterScreen'

    $info = New-Object System.Windows.Forms.Label
    $info.Text = 'Android asks you to switch on USB debugging and approve this PC yourself (a security rule that no software can skip). Answer the two questions below.'
    $info.SetBounds(12, 8, 600, 38)

    $gbWhose = New-Object System.Windows.Forms.GroupBox
    $gbWhose.Text = '1. Whose phone is it?'; $gbWhose.SetBounds(12, 48, 600, 52)
    $G.rbOwn   = New-GuideRadio $gbWhose 'My own phone' 14 22 'own'
    $G.rbChild = New-GuideRadio $gbWhose 'A child''s phone (managed by a parent app)' 200 22 'child'

    $gbApp = New-Object System.Windows.Forms.GroupBox
    $gbApp.Text = '2. Parental-control app used by the parent (child''s phone only)'
    $gbApp.SetBounds(12, 106, 600, 86)
    $G.gbApp = $gbApp
    $G.appRadios = @()
    $i = 0
    foreach ($a in $script:ParentApps) {
        $x = 14 + 196 * ($i % 3); $y = 24 + 28 * [math]::Floor($i / 3)
        $G.appRadios += (New-GuideRadio $gbApp $a.Text $x $y $a.Key)
        $i++
    }

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = '3. Phone brand:'; $lbl.SetBounds(12, 206, 100, 22)
    $combo = New-Object System.Windows.Forms.ComboBox
    $combo.DropDownStyle = 'DropDownList'; $combo.SetBounds(115, 202, 300, 24)
    foreach ($k in $script:BrandSteps.Keys) { [void]$combo.Items.Add($k) }
    $G.combo = $combo

    $chkDev = New-Object System.Windows.Forms.CheckBox
    $chkDev.Text = 'Developer options already visible'
    $chkDev.SetBounds(425, 203, 190, 24); $chkDev.Checked = [bool]$s.DevVisible
    $G.chkDev = $chkDev

    $box = New-Object System.Windows.Forms.TextBox
    $box.Multiline = $true; $box.ReadOnly = $true; $box.ScrollBars = 'Vertical'
    $box.Font = New-Object System.Drawing.Font('Consolas', 10)
    $box.SetBounds(12, 238, 600, 380)
    $G.box = $box

    $status = New-Object System.Windows.Forms.Label
    $status.Text = 'Waiting for the phone...'; $status.SetBounds(12, 628, 600, 22)
    $status.ForeColor = [System.Drawing.Color]::DimGray
    $G.status = $status

    $chk = New-Object System.Windows.Forms.CheckBox
    $chk.Text = 'Open this guide automatically when USB debugging is not available'
    $chk.SetBounds(12, 660, 440, 24); $chk.Checked = [bool]$s.AutoGuide
    $G.chk = $chk

    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = 'Close'; $btn.SetBounds(512, 656, 100, 30)

    $f.Controls.AddRange(@($info, $gbWhose, $gbApp, $lbl, $combo, $chkDev, $box, $status, $chk, $btn))

    # restore the remembered choices BEFORE connecting the events
    if ($s.Whose -eq 'child') { $G.rbChild.Checked = $true } else { $G.rbOwn.Checked = $true }
    foreach ($r in $G.appRadios) { if ([string]$r.Tag -eq [string]$s.ParentApp) { $r.Checked = $true } }
    if (-not ($G.appRadios | Where-Object { $_.Checked })) { $G.appRadios[0].Checked = $true }
    $idx = $combo.Items.IndexOf([string]$s.Brand); if ($idx -lt 0) { $idx = 0 }
    $combo.SelectedIndex = $idx

    $G.Ready = $true
    $G.rbOwn.Add_CheckedChanged({ Update-GuideText })
    $G.rbChild.Add_CheckedChanged({ Update-GuideText })
    foreach ($r in $G.appRadios) { $r.Add_CheckedChanged({ Update-GuideText }) }
    $combo.Add_SelectedIndexChanged({ Update-GuideText })
    $chkDev.Add_CheckedChanged({ Update-GuideText })
    $chk.Add_CheckedChanged({ Update-GuideText })
    $btn.Add_Click({ $script:GuideForm.Close() })
    $f.Add_FormClosed({ $script:GuideForm = $null })

    Update-GuideText
    $script:GuideForm = $f
    $f.Show()          # NOT ShowDialog: the tray app keeps working
    $f.Activate()
}

# ---- live line at the bottom of the window ----------------------------
function Update-GuideStatus([string]$Text, [string]$Color) {
    if (-not $script:GuideForm -or $script:GuideForm.IsDisposed) { return }
    $c = [System.Drawing.Color]::DimGray
    if ($Color -eq 'green')  { $c = [System.Drawing.Color]::DarkGreen }
    if ($Color -eq 'orange') { $c = [System.Drawing.Color]::DarkOrange }
    if ($Color -eq 'red')    { $c = [System.Drawing.Color]::Firebrick }
    $msg = 'Status: ' + $Text
    if ($Color -eq 'green') { $msg = 'Phone connected and working. You can close this window.' }
    $script:G.status.Text = $msg
    $script:G.status.ForeColor = $c
}

# ---- open by itself, unless the user switched that off -----------------
function Show-GuideAuto {
    $s = Get-Settings
    if ($s.AutoGuide) { Show-Guide; return $true }
    return $false
}
