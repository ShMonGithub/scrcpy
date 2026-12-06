# =====================================================================
#  scrcpy-guide.ps1 (v8.3) - the "Phone setup guide" window
#  PURPOSE : explain, step by step, how to switch on USB debugging, for
#            (a) your own phone, or (b) a CHILD's phone managed by a
#            parental-control app. Steps are split into "parent's phone",
#            "child's phone" and "PC". The window and the steps follow the
#            language of the PHONE'S MENUS (English, French, Persian).
#  LANGUAGE: chosen in this order
#            1. the language this phone reported the last time USB
#               debugging worked (remembered by phone serial number)
#            2. your last choice  3. the Windows language  4. English
#            (while USB debugging is off, Android gives the PC no way to
#            read the phone's language: hence the 3 radio buttons)
#  INPUT   : none (defines functions; loaded by scrcpy-tray.ps1)
#  OUTPUT  : Show-Guide, Update-GuideStatus, Show-GuideAuto,
#            scrcpy-settings.json (choices + language per phone)
#  TEXTS   : all sentences are in scrcpy-lang.ps1
#  NOTE    : the window is NOT modal; the tray app keeps watching.
# =====================================================================
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
. "$PSScriptRoot\scrcpy-lang.ps1"

$script:SettingsFile   = Join-Path $PSScriptRoot 'scrcpy-settings.json'
$script:GuideForm      = $null
$script:G              = @{}
$script:GuideLastColor = 'grey'
$script:GuideLang      = 'en'
$script:BrandKeys      = @('samsung', 'pixel', 'xiaomi', 'other')
$script:AppKeys        = @('familylink', 'msfamily', 'builtin', 'qustodio', 'norton', 'other')

function Get-DefaultLang {
    $c = 'en'
    try { $c = (Get-UICulture).TwoLetterISOLanguageName } catch {}
    if ($script:Lang.Contains($c)) { return $c }
    return 'en'
}

# ---- remembered choices ---------------------------------------------
function Get-Settings {
    $s = @{ AutoGuide = $true; Whose = 'own'; ParentApp = 'familylink'; Brand = 'samsung'; DevVisible = $false; Lang = (Get-DefaultLang); PhoneLangs = @{} }
    if (Test-Path $script:SettingsFile) {
        try {
            $j = Get-Content $script:SettingsFile -Raw | ConvertFrom-Json
            foreach ($p in $j.PSObject.Properties) { $s[$p.Name] = $p.Value }
        } catch {}
    }
    $old = @{ 'Samsung Galaxy' = 'samsung'; 'Google Pixel / stock Android' = 'pixel'; 'Xiaomi / Redmi / POCO' = 'xiaomi'; 'Other Android' = 'other' }
    if ($old.ContainsKey([string]$s.Brand)) { $s.Brand = $old[[string]$s.Brand] }
    if ($script:BrandKeys -notcontains [string]$s.Brand) { $s.Brand = 'samsung' }
    if (-not $script:Lang.Contains([string]$s.Lang)) { $s.Lang = 'en' }
    $m = @{}
    if ($s.PhoneLangs) {
        if ($s.PhoneLangs -is [hashtable]) { $m = $s.PhoneLangs }
        else { foreach ($p in $s.PhoneLangs.PSObject.Properties) { $m[$p.Name] = [string]$p.Value } }
    }
    $s.PhoneLangs = $m
    return $s
}
function Save-Settings($s) {
    try { $s | ConvertTo-Json -Depth 4 | Set-Content -Path $script:SettingsFile -Encoding UTF8 } catch {}
}

# ---- language of the phone: ask the phone WHEN adb works --------------
# Called when the mirror starts (the phone is then authorised). The result
# is remembered by serial number and used the next time the guide opens.
function Save-PhoneLanguage([string]$Serial) {
    try {
        if (-not $Serial -or -not (Test-Path $script:AdbExe)) { return }
        $loc = ''
        foreach ($p in @('persist.sys.locale', 'ro.product.locale', 'persist.sys.language')) {
            $v = (& $script:AdbExe -s $Serial shell getprop $p 2>$null | Out-String).Trim()
            if ($v) { $loc = $v; break }
        }
        if ($loc.Length -lt 2) { return }
        $code = $loc.Substring(0, 2).ToLower()
        if (-not $script:Lang.Contains($code)) { $code = 'en' }
        $s = Get-Settings
        $s.PhoneLangs[$Serial] = $code
        Save-Settings $s
        Write-Log "phone language $loc -> guide language $code"
    } catch {}
}

# serial numbers of the USB devices Windows sees (same as the adb serial)
function Get-ConnectedSerials {
    $out = @()
    try {
        foreach ($d in (Get-UsbDevices)) {
            if ([string]$d.Id -notmatch '&MI_') { $out += ([string]$d.Id -split '\\')[-1] }
        }
    } catch {}
    return $out
}
function Get-PhoneLangGuess($Map) {
    foreach ($sn in (Get-ConnectedSerials)) {
        if ($Map.ContainsKey($sn)) { return @{ Serial = $sn; Lang = [string]$Map[$sn] } }
    }
    return $null
}

# ---- build the text shown in the big box ------------------------------
function Add-NumberedSteps($List, $T, $Steps) {
    $i = 1
    foreach ($t in $Steps) {
        if (@($Steps).Count -gt 1) { $List.Add(($T.Num -f $i) + $t) } else { $List.Add([string]$t) }
        $i++
    }
}

function Get-GuideText([string]$Whose, [string]$App, [string]$Brand, [bool]$DevVisible, [string]$LangCode) {
    $T = $script:Lang[$LangCode]
    if (-not $T) { $T = $script:Lang['en'] }
    $b = $T.Brands[$Brand]
    if (-not $b) { $b = $T.Brands['other'] }
    $L = New-Object System.Collections.Generic.List[string]
    if ($Whose -eq 'child') {
        $L.Add($T.HParent)
        $steps = $T.Parent[$App]
        if (-not $steps) { $steps = $T.Parent['other'] }
        Add-NumberedSteps $L $T $steps
        $L.Add('')
        $L.Add($T.HChild)
        $L.Add(($T.Num -f 1) + $T.ChildKeep)
        $n = 2
        if (-not $DevVisible) { $L.Add(($T.Num -f $n) + ($T.ShowDev -f $b.Show)); $n++ }
        $L.Add(($T.Num -f $n) + ($T.UsbDbg -f $b.Dev))
        $L.Add('   ' + $T.NotAllowed)
        $L.Add('   ' + $T.Pin)
        $L.Add('')
        $L.Add($T.HPc)
        Add-NumberedSteps $L $T $T.Pc
        $L.Add('   ' + $b.Extra)
        $L.Add('')
        $L.Add($T.HAfter)
        $L.Add($T.After)
    } else {
        $L.Add($T.HOwnPhone)
        $n = 1
        if (-not $DevVisible) { $L.Add(($T.Num -f $n) + ($T.ShowDev -f $b.Show)); $n++ }
        $L.Add(($T.Num -f $n) + ($T.UsbDbg -f $b.Dev))
        $L.Add('')
        $L.Add($T.HOwnPc)
        Add-NumberedSteps $L $T $T.Pc
        $L.Add('   ' + $b.Extra)
    }
    $L.Add('')
    $L.Add($T.Tip)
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

function Get-SelectedLang {
    $code = 'en'
    foreach ($r in $script:G.langRadios) { if ($r.Checked) { $code = [string]$r.Tag } }
    return $code
}

# put every sentence of the chosen language on the controls
function Apply-GuideLanguage {
    $G = $script:G
    $code = Get-SelectedLang
    $T = $script:Lang[$code]
    $script:GuideLang = $code
    $was = $G.Ready; $G.Ready = $false
    $f = $G.form
    if ($T.Rtl) { $f.RightToLeft = [System.Windows.Forms.RightToLeft]::Yes; $f.RightToLeftLayout = $true }
    else        { $f.RightToLeft = [System.Windows.Forms.RightToLeft]::No;  $f.RightToLeftLayout = $false }
    $f.Text = 'Phone Mirror (scrcpy) - ' + $T.Title
    $G.gbLang.Text = $T.LangLabel
    $G.info.Text = $T.Info
    $G.gbWhose.Text = $T.Q1; $G.rbOwn.Text = $T.Own; $G.rbChild.Text = $T.Child
    $G.gbApp.Text = $T.Q2
    foreach ($r in $G.appRadios) { $r.Text = [string]$T.Apps[[string]$r.Tag] }
    $G.lbl.Text = $T.Q3
    $sel = $G.combo.SelectedIndex
    if ($sel -lt 0) { $sel = $G.brandIdx }
    $G.combo.Items.Clear()
    foreach ($k in $script:BrandKeys) { [void]$G.combo.Items.Add([string]$T.Brands[$k].Name) }
    $G.combo.SelectedIndex = $sel
    $G.chkDev.Text = $T.DevVisible
    $G.chk.Text = $T.Auto
    $G.btn.Text = $T.Close
    $G.box.Font = New-Object System.Drawing.Font([string]$T.Font, 10)
    $G.Ready = $was
    Set-GuideStatusText
}

# recompute the text + remember the choices
function Update-GuideText {
    $G = $script:G
    if (-not $G.Ready) { return }
    $whose = 'own'; if ($G.rbChild.Checked) { $whose = 'child' }
    $app = 'other'
    foreach ($r in $G.appRadios) { if ($r.Checked) { $app = [string]$r.Tag } }
    $bi = $G.combo.SelectedIndex; if ($bi -lt 0) { $bi = 0 }
    $brand = $script:BrandKeys[$bi]
    $lang = Get-SelectedLang
    $dev = [bool]$G.chkDev.Checked
    $G.gbApp.Enabled = ($whose -eq 'child')
    $G.box.Text = Get-GuideText $whose $app $brand $dev $lang
    $cur = Get-Settings
    $cur.AutoGuide = [bool]$G.chk.Checked; $cur.Whose = $whose; $cur.ParentApp = $app
    $cur.Brand = $brand; $cur.DevVisible = $dev; $cur.Lang = $lang
    if ($G.serial) { $cur.PhoneLangs[[string]$G.serial] = $lang }
    Save-Settings $cur
}

function Show-Guide {
    if ($script:GuideForm -and -not $script:GuideForm.IsDisposed) {
        $script:GuideForm.WindowState = [System.Windows.Forms.FormWindowState]::Normal
        $script:GuideForm.Show(); $script:GuideForm.BringToFront(); $script:GuideForm.Activate(); return
    }
    $s = Get-Settings
    $G = @{ Ready = $false; serial = '' }
    $script:G = $G

    $f = New-Object System.Windows.Forms.Form
    $f.Size = New-Object System.Drawing.Size(640, 760)
    $f.StartPosition = 'CenterScreen'
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9)
    $f.Icon = New-StateIcon ((Get-StateColors)['blue'])
    $f.TopMost = $true            # appears over the other windows (reset below)
    $G.form = $f

    # language: 3 radio buttons (native names, never translated)
    $gbLang = New-Object System.Windows.Forms.GroupBox
    $gbLang.SetBounds(12, 4, 600, 48)
    $G.gbLang = $gbLang
    $G.langRadios = @()
    $x = 14
    foreach ($k in $script:Lang.Keys) {
        $G.langRadios += (New-GuideRadio $gbLang ([string]$script:Lang[$k].Name) $x 20 ([string]$k))
        $x += 150
    }

    $info = New-Object System.Windows.Forms.Label
    $info.SetBounds(12, 56, 600, 44)
    $G.info = $info

    $gbWhose = New-Object System.Windows.Forms.GroupBox
    $gbWhose.SetBounds(12, 102, 600, 52)
    $G.gbWhose = $gbWhose
    $G.rbOwn   = New-GuideRadio $gbWhose '-' 14 22 'own'
    $G.rbChild = New-GuideRadio $gbWhose '-' 200 22 'child'

    $gbApp = New-Object System.Windows.Forms.GroupBox
    $gbApp.SetBounds(12, 158, 600, 100)
    $G.gbApp = $gbApp
    $G.appRadios = @()
    $i = 0
    foreach ($k in $script:AppKeys) {
        $ax = 14 + 292 * ($i % 2); $ay = 22 + 26 * [math]::Floor($i / 2)
        $G.appRadios += (New-GuideRadio $gbApp '-' $ax $ay $k)
        $i++
    }

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.SetBounds(12, 272, 150, 22)
    $combo = New-Object System.Windows.Forms.ComboBox
    $combo.DropDownStyle = 'DropDownList'; $combo.SetBounds(165, 268, 205, 24)
    $G.lbl = $lbl; $G.combo = $combo
    $G.brandIdx = [array]::IndexOf($script:BrandKeys, [string]$s.Brand); if ($G.brandIdx -lt 0) { $G.brandIdx = 0 }

    $chkDev = New-Object System.Windows.Forms.CheckBox
    $chkDev.SetBounds(376, 269, 236, 24); $chkDev.Checked = [bool]$s.DevVisible
    $G.chkDev = $chkDev

    $box = New-Object System.Windows.Forms.TextBox
    $box.Multiline = $true; $box.ReadOnly = $true; $box.ScrollBars = 'Vertical'
    $box.SetBounds(12, 300, 600, 322)
    $G.box = $box

    $status = New-Object System.Windows.Forms.Label
    $status.SetBounds(12, 630, 600, 22)
    $G.status = $status

    $chk = New-Object System.Windows.Forms.CheckBox
    $chk.SetBounds(12, 660, 490, 24); $chk.Checked = [bool]$s.AutoGuide
    $G.chk = $chk

    $btn = New-Object System.Windows.Forms.Button
    $btn.SetBounds(512, 656, 100, 30)
    $G.btn = $btn

    $f.Controls.AddRange(@($gbLang, $info, $gbWhose, $gbApp, $lbl, $combo, $chkDev, $box, $status, $chk, $btn))

    # restore the remembered choices BEFORE connecting the events
    if ($s.Whose -eq 'child') { $G.rbChild.Checked = $true } else { $G.rbOwn.Checked = $true }
    foreach ($r in $G.appRadios) { if ([string]$r.Tag -eq [string]$s.ParentApp) { $r.Checked = $true } }
    if (-not ($G.appRadios | Where-Object { $_.Checked })) { $G.appRadios[0].Checked = $true }

    # language: the phone's own language if we learned it, else last choice
    $startLang = [string]$s.Lang
    $guess = Get-PhoneLangGuess $s.PhoneLangs
    if ($guess) { $startLang = $guess.Lang; $G.serial = $guess.Serial }
    foreach ($r in $G.langRadios) { if ([string]$r.Tag -eq $startLang) { $r.Checked = $true } }
    if (-not ($G.langRadios | Where-Object { $_.Checked })) { $G.langRadios[0].Checked = $true }
    Apply-GuideLanguage

    $G.Ready = $true
    $G.rbOwn.Add_CheckedChanged({ Update-GuideText })
    $G.rbChild.Add_CheckedChanged({ Update-GuideText })
    foreach ($r in $G.appRadios) { $r.Add_CheckedChanged({ Update-GuideText }) }
    foreach ($r in $G.langRadios) { $r.Add_CheckedChanged({ param($sender, $e) if ($sender.Checked) { Apply-GuideLanguage; Update-GuideText } }) }
    $combo.Add_SelectedIndexChanged({ Update-GuideText })
    $chkDev.Add_CheckedChanged({ Update-GuideText })
    $chk.Add_CheckedChanged({ Update-GuideText })
    $btn.Add_Click({ $script:GuideForm.Close() })
    $f.Add_FormClosed({ $script:GuideForm = $null })

    Update-GuideText
    $script:GuideForm = $f
    $f.Show()          # NOT ShowDialog: the tray app keeps working
    $f.BringToFront(); $f.Activate()

    # stay on top for 3 seconds (Windows may refuse to give focus to a
    # background program), then behave like a normal window
    $t = New-Object System.Windows.Forms.Timer
    $t.Interval = 3000
    $t.Add_Tick({ param($sender, $e)
        $sender.Stop(); $sender.Dispose()
        if ($script:GuideForm -and -not $script:GuideForm.IsDisposed) { $script:GuideForm.TopMost = $false }
    })
    $t.Start()
}

# ---- live line at the bottom of the window ----------------------------
function Set-GuideStatusText {
    $G = $script:G
    if (-not $G.form -or $G.form.IsDisposed) { return }
    $T = $script:Lang[$script:GuideLang]
    switch ($script:GuideLastColor) {
        'green'  { $msg = $T.StGreen;  $c = [System.Drawing.Color]::DarkGreen }
        'orange' { $msg = $T.StOrange; $c = [System.Drawing.Color]::DarkOrange }
        'red'    { $msg = $T.StRed;    $c = [System.Drawing.Color]::Firebrick }
        default  { $msg = $T.StGrey;   $c = [System.Drawing.Color]::DimGray }
    }
    $G.status.Text = $msg
    $G.status.ForeColor = $c
}
# The tray calls this on every status change. When it says
# "mirroring <serial>", the phone is authorised: learn its language now.
function Update-GuideStatus([string]$Text, [string]$Color) {
    $script:GuideLastColor = $Color
    if ($Color -eq 'green' -and $script:phoneSerial) {
        Save-PhoneLanguage $script:phoneSerial
        Start-MirrorIdentity
        if ($script:GuideForm -and -not $script:GuideForm.IsDisposed) { try { $script:GuideForm.Close() } catch {} }
    }
    Set-GuideStatusText
}

# ---- open by itself, unless the user switched that off -----------------
function Show-GuideAuto {
    $s = Get-Settings
    if ($s.AutoGuide) { Show-Guide; return $true }
    return $false
}
