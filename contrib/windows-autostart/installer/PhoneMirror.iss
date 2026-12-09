#ifndef ScrcpyDir
  #error Pass the official scrcpy folder with --define=ScrcpyDir=...
#endif

[Setup]
AppId={{CCD30F0C-DFD8-43E1-BFB6-9E337A7A9684}
AppName=Phone Mirror (scrcpy)
AppVersion=8.5-test
OutputBaseFilename=PhoneMirror-Setup-8.5-test
AppPublisher=ShMonGithub
AppPublisherURL=https://github.com/ShMonGithub/scrcpy
AppSupportURL=https://github.com/ShMonGithub/scrcpy/issues
DefaultDirName={autopf}\PhoneMirror
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\scrcpy.exe
UninstallLogMode=new

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "{#ScrcpyDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\*.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\*.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\*.vbs"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion

[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\scrcpy-setup.ps1"" -NoStart -Quiet"; WorkingDir: "{app}"; Flags: runhidden waituntilterminated; StatusMsg: "Creating icons and shortcuts..."
Filename: "{sys}\wscript.exe"; Parameters: """{app}\scrcpy-tray.vbs"""; WorkingDir: "{app}"; Description: "Start Phone Mirror now"; Flags: nowait postinstall skipifsilent
Filename: "{sys}\wscript.exe"; Parameters: """{app}\scrcpy-tray.vbs"""; WorkingDir: "{app}"; Flags: nowait; Check: IsSilentInstall

[Messages]
FinishedLabelNoIcons=Phone Mirror (scrcpy) is installed.%n%nClick Finish: the app then starts, with a phone icon near the clock (click the ^ arrow if it is hidden).

[UninstallRun]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\scrcpy-setup.ps1"" -Uninstall -Quiet"; WorkingDir: "{app}"; RunOnceId: "PhoneMirrorUninstallQuiet"; Flags: runhidden waituntilterminated; Check: IsQuietUninstall
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\scrcpy-setup.ps1"" -Uninstall"; WorkingDir: "{app}"; RunOnceId: "PhoneMirrorUninstall"; Flags: runhidden waituntilterminated; Check: IsNotQuietUninstall
Filename: "{app}\adb.exe"; Parameters: "kill-server"; RunOnceId: "PhoneMirrorAdbKill"; Flags: runhidden waituntilterminated

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
function HasParam(const P: String): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
    if CompareText(ParamStr(I), P) = 0 then
    begin
      Result := True;
      Exit;
    end;
end;

function IsQuietUninstall(): Boolean;
begin
  Result := HasParam('/VERYSILENT') or HasParam('/SILENT');
end;

function IsNotQuietUninstall(): Boolean;
begin
  Result := not IsQuietUninstall();
end;

function IsSilentInstall(): Boolean;
begin
  Result := HasParam('/VERYSILENT') or HasParam('/SILENT');
end;

function UninstKey(): String;
begin
  Result := ExpandConstant('Software\Microsoft\Windows\CurrentVersion\Uninstall\{#emit SetupSetting("AppId")}_is1');
end;

function GetPrevInstall(var UninstPath, PrevDir: String): Boolean;
var
  S: String;
begin
  Result := False;
  UninstPath := '';
  PrevDir := '';
  if RegQueryStringValue(HKCU, UninstKey(), 'UninstallString', S) then
  begin
    UninstPath := RemoveQuotes(S);
    PrevDir := ExtractFileDir(UninstPath);
    Result := FileExists(UninstPath);
  end;
end;

function PsExe(): String;
begin
  Result := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
end;

function ProcFilter(const Dir: String): String;
var
  D: String;
begin
  D := Dir;
  StringChangeEx(D, '''', '''''', True);
  Result := '$d=''' + D + '''; $p=@(Get-CimInstance Win32_Process | Where-Object { $_.ProcessId -ne $PID -and (($_.ExecutablePath+''|''+$_.CommandLine).IndexOf($d,[StringComparison]::OrdinalIgnoreCase) -ge 0) }); ';
end;

function IsAppRunning(const Dir: String): Boolean;
var
  Code: Integer;
begin
  Result := False;
  if Exec(PsExe(), '-NoProfile -ExecutionPolicy Bypass -Command "' + ProcFilter(Dir) + 'if ($p.Count -gt 0) { exit 1 } else { exit 0 }"', '', SW_HIDE, ewWaitUntilTerminated, Code) then
    Result := (Code = 1);
end;

procedure StopApp(const Dir: String);
var
  Code: Integer;
begin
  Exec(PsExe(), '-NoProfile -ExecutionPolicy Bypass -Command "' + ProcFilter(Dir) + '$p | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; Start-Sleep -Seconds 2"', '', SW_HIDE, ewWaitUntilTerminated, Code);
end;

function IsSilentInstall(): Boolean;
begin
  Result := WizardSilent;
end;

function PhoneConnected(const Dir: String): Boolean;
var
  Code: Integer;
  D: String;
begin
  Result := False;
  D := Dir;
  StringChangeEx(D, '''', '''''', True);
  if Exec(PsExe(), '-NoProfile -ExecutionPolicy Bypass -Command "try { . ''' + D + '\scrcpy-common.ps1''; $u=@(Get-UsbDevices); $n=($u | ForEach-Object { $_.Name }) -join '' ''; if (Test-PhoneLike $n $u) { exit 1 } else { exit 0 } } catch { exit 0 }"', '', SW_HIDE, ewWaitUntilTerminated, Code) then
    Result := (Code = 1);
end;

procedure ReleasePhone(const Dir: String);
begin
  SaveStringToFile(Dir + '\scrcpy.stop', '', False);
  Sleep(7000);
end;

procedure ShowStep(const Title, Desc: String);
begin
  WizardForm.PageNameLabel.Caption := Title;
  WizardForm.PageDescriptionLabel.Caption := Desc;
  WizardForm.Update;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  UninstPath, PrevDir, Msg: String;
  Code, I, R: Integer;
  Running: Boolean;
begin
  Result := '';
  if not GetPrevInstall(UninstPath, PrevDir) then Exit;
  Running := IsAppRunning(PrevDir);
  if not WizardSilent then
  begin
    if Running then
      Msg := 'Phone Mirror is running and a previous version is installed.' + #13#10 + #13#10 +
             'Setup will now:' + #13#10 +
             '  1. Check that no phone is connected (if one is, you will be asked to unplug it safely)' + #13#10 +
             '  2. Close Phone Mirror automatically' + #13#10 +
             '  3. Uninstall the previous version' + #13#10 +
             '  4. Install the new version' + #13#10 + #13#10 +
             'Your settings are not affected. Click OK to continue.'
    else
      Msg := 'A previous version of Phone Mirror is installed.' + #13#10 + #13#10 +
             'Setup will now:' + #13#10 +
             '  1. Uninstall the previous version' + #13#10 +
             '  2. Install the new version' + #13#10 + #13#10 +
             'Click OK to continue.';
    if MsgBox(Msg, mbInformation, MB_OKCANCEL) = IDCANCEL then
    begin
      Result := 'Installation cancelled. Nothing was changed.';
      Exit;
    end;
  end;
  if Running and (not WizardSilent) then
  begin
    ShowStep('Checking for a connected phone', 'Please wait...');
    if PhoneConnected(PrevDir) then
    begin
      ShowStep('Releasing the phone', 'The phone is being released safely. Please wait...');
      ReleasePhone(PrevDir);
      while PhoneConnected(PrevDir) do
      begin
        R := MsgBox('A phone is still connected.' + #13#10 + #13#10 +
               'Please unplug the USB cable now. Wait for the "Safe To Remove Hardware" message first. If it did not appear, right-click the Phone Mirror icon near the clock and choose "Safely unplug phone".' + #13#10 + #13#10 +
               'Retry: check again' + #13#10 +
               'Ignore: continue anyway (no phone is connected)' + #13#10 +
               'Abort: cancel the installation', mbInformation, MB_ABORTRETRYIGNORE);
        if R = IDABORT then
        begin
          Result := 'Installation cancelled. Nothing was uninstalled.';
          Exit;
        end;
        if R = IDIGNORE then Break;
      end;
    end;
  end;
  if Running then
  begin
    ShowStep('Closing Phone Mirror', 'Phone Mirror is being closed. Please wait...');
    StopApp(PrevDir);
  end;
  ShowStep('Removing the previous version', 'The previous version is being uninstalled. Please wait...');
  if not Exec(UninstPath, '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART', '', SW_HIDE, ewWaitUntilTerminated, Code) then
  begin
    Result := 'The previous version could not be removed (error ' + IntToStr(Code) + '). Close Phone Mirror and run this installer again.';
    Exit;
  end;
  for I := 1 to 120 do
  begin
    if (not RegKeyExists(HKCU, UninstKey())) and (not FileExists(UninstPath)) then Break;
    Sleep(500);
  end;
  if RegKeyExists(HKCU, UninstKey()) then
  begin
    Result := 'The previous version is still installed. Close Phone Mirror and run this installer again.';
    Exit;
  end;
  StopApp(PrevDir);
  ShowStep('Previous version removed', 'The previous version was uninstalled. The new version is being installed...');
end;