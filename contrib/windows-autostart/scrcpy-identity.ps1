# =====================================================================
#  scrcpy-identity.ps1 (v8.4) - blue phone icon + taskbar identity for
#                               the scrcpy mirror window
#  PURPOSE : scrcpy.exe draws its own green "Android head" icon and gets
#            its own taskbar button. After the mirror window appears, this
#            file (1) sets the blue phone icon on that window and (2) gives
#            it the same taskbar identity (AppUserModelID) as the tray app,
#            plus "relaunch" properties, so that "Pin to taskbar" on the
#            mirror button creates a button that starts PhoneMirror.exe and
#            merges with the mirror window.
#  INPUT   : none (defines functions; loaded by scrcpy-shortcuts.ps1)
#  CALLED  : Start-MirrorIdentity, from Update-GuideStatus (scrcpy-guide.ps1)
#            when the status says "mirroring <serial>"
#  OUTPUT  : log line "mirror window identity: ..." in scrcpy-tray.log
# =====================================================================

$script:PmWinSource = @'
using System;
using System.Runtime.InteropServices;

public static class PmWin {
    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    public struct PROPERTYKEY { public Guid fmtid; public uint pid; }

    [StructLayout(LayoutKind.Explicit)]
    public struct PROPVARIANT {
        [FieldOffset(0)] public ushort vt;
        [FieldOffset(8)] public IntPtr ptr;
        [FieldOffset(8)] public long pad;
    }

    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IPropertyStore {
        [PreserveSig] int GetCount(out uint cProps);
        [PreserveSig] int GetAt(uint iProp, out PROPERTYKEY pkey);
        [PreserveSig] int GetValue(ref PROPERTYKEY key, out PROPVARIANT pv);
        [PreserveSig] int SetValue(ref PROPERTYKEY key, ref PROPVARIANT pv);
        [PreserveSig] int Commit();
    }

    [DllImport("shell32.dll", PreserveSig = true)]
    static extern int SHGetPropertyStoreForWindow(IntPtr hwnd, ref Guid riid,
        [MarshalAs(UnmanagedType.Interface)] out IPropertyStore propertyStore);
    [DllImport("ole32.dll")]
    static extern int PropVariantClear(ref PROPVARIANT pv);
    [DllImport("user32.dll")]
    static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);

    static readonly Guid AppUserModel = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");

    static void SetString(IPropertyStore ps, uint pid, string value) {
        PROPERTYKEY key = new PROPERTYKEY();
        key.fmtid = AppUserModel; key.pid = pid;
        PROPVARIANT pv = new PROPVARIANT();
        pv.vt = 31;                                   // VT_LPWSTR
        pv.ptr = Marshal.StringToCoTaskMemUni(value);
        ps.SetValue(ref key, ref pv);
        PropVariantClear(ref pv);
    }

    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = true)]
    static extern int SHGetPropertyStoreFromParsingName(string pszPath, IntPtr pbc, int flags, ref Guid riid,
        [MarshalAs(UnmanagedType.Interface)] out IPropertyStore propertyStore);

    public static int SetLinkAppId(string path, string id) {
        Guid iid = new Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99");
        IPropertyStore ps;
        int hr = SHGetPropertyStoreFromParsingName(path, IntPtr.Zero, 2, ref iid, out ps);
        if (hr != 0 || ps == null) return hr;
        SetString(ps, 5, id);
        ps.Commit();
        Marshal.ReleaseComObject(ps);
        return 0;
    }

    public static int Identify(IntPtr hwnd, string id, string relaunchCmd, string name,
                               string iconRes, IntPtr bigIcon, IntPtr smallIcon) {
        if (bigIcon != IntPtr.Zero)   SendMessage(hwnd, 0x80, (IntPtr)1, bigIcon);    // WM_SETICON, ICON_BIG
        if (smallIcon != IntPtr.Zero) SendMessage(hwnd, 0x80, IntPtr.Zero, smallIcon); // ICON_SMALL
        Guid iid = new Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99");
        IPropertyStore ps;
        int hr = SHGetPropertyStoreForWindow(hwnd, ref iid, out ps);
        if (hr != 0 || ps == null) return hr;
        SetString(ps, 5, id);           // AppUserModel.ID
        SetString(ps, 2, relaunchCmd);  // RelaunchCommand
        SetString(ps, 4, name);         // RelaunchDisplayNameResource
        SetString(ps, 3, iconRes);      // RelaunchIconResource
        ps.Commit();
        Marshal.ReleaseComObject(ps);
        return 0;
    }
}
'@

function Set-MirrorWindowIdentity($Proc) {
    $hr = -1; $h = [IntPtr]::Zero
    try {
        if (-not ('PmWin' -as [type])) { Add-Type -TypeDefinition $script:PmWinSource }
        $h = $Proc.MainWindowHandle
        if (-not $script:MirrorBig) {
            $blue = (Get-StateColors)['blue']
            $b1 = New-PhoneBitmap $blue 32; $script:MirrorBig   = $b1.GetHicon()
            $b2 = New-PhoneBitmap $blue 16; $script:MirrorSmall = $b2.GetHicon()
        }
        $exe = Join-Path $script:AppDir 'PhoneMirror.exe'
        if (Test-Path $exe) { $cmd = '"' + $exe + '"' }
        else { $cmd = '"' + (Join-Path $env:WINDIR 'System32\wscript.exe') + '" "' + (Join-Path $script:AppDir 'scrcpy-tray.vbs') + '"' }
        $icon = (Join-Path $script:AppDir 'scrcpy-mirror-blue.ico') + ',0'
        $hr = [PmWin]::Identify($h, 'PhoneMirror.ScrcpyTray', $cmd, 'Phone Mirror (scrcpy)', $icon, $script:MirrorBig, $script:MirrorSmall)
    } catch { Write-Log ('mirror window identity error: ' + $_.Exception.Message) }
    Write-Log ("mirror window identity: hwnd=$h hr=$hr")
    return $hr
}

# wait (max ~30 s) until scrcpy has created its window, then identify it
function Start-MirrorIdentity {
    try {
        $script:idProc = $script:proc
        $script:idTries = 0
        if ($script:idTimer) { try { $script:idTimer.Stop(); $script:idTimer.Dispose() } catch {} }
        $t = New-Object System.Windows.Forms.Timer
        $t.Interval = 700
        $t.Add_Tick({
            $script:idTries++
            try {
                if (-not $script:idProc -or $script:idProc.HasExited -or $script:idTries -gt 45) { $script:idTimer.Stop(); return }
                $script:idProc.Refresh()
                if ($script:idProc.MainWindowHandle -ne [IntPtr]::Zero) {
                    $script:idTimer.Stop()
                    [void](Set-MirrorWindowIdentity $script:idProc)
                }
            } catch { Write-Log ('mirror identity tick: ' + $_.Exception.Message) }
        })
        $script:idTimer = $t
        $t.Start()
    } catch { Write-Log ('mirror identity start: ' + $_.Exception.Message) }
}
