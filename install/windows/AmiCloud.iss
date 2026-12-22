; SPDX-License-Identifier: GPL-3.0-or-later
; Copyright (C) 2026 Ronny Krueger
;
; Windows-Installer fuer AmiCloud (Inno Setup 7). Nicht direkt aufrufen:
; make_setup.sh stellt die Dateien zusammen und uebergibt
;   AppVer   Version (aus cloudcore/version.h)
;   Stage    Ordner mit gui/, cli/, docs/, licenses/
;
; Jedes Programm ist eine eigene Komponente, keines ist Pflicht. Die
; Kommandozeilenprogramme liegen in {app}\cli, damit der PATH-Eintrag
; nicht die Qt-DLLs aus {app} fuer andere Programme sichtbar macht.

#ifndef AppVer
  #error AppVer fehlt -- bitte make_setup.sh benutzen
#endif
#ifndef Stage
  #error Stage fehlt -- bitte make_setup.sh benutzen
#endif

[Setup]
; Die AppId nie aendern: daran erkennt Setup eine vorhandene Installation
AppId={{B0A6D3B5-6E0C-4C0B-9B52-3C1D7A5E8F21}
AppName=AmiCloud
AppVersion={#AppVer}
AppVerName=AmiCloud {#AppVer}
AppPublisher=Ronny Krueger
AppPublisherURL=https://github.com/dangelrk/AmiCloud
AppSupportURL=https://github.com/dangelrk/AmiCloud/issues
AppCopyright=Copyright (C) 2026 Ronny Krueger
VersionInfoVersion={#AppVer}
DefaultDirName={autopf}\AmiCloud
DefaultGroupName=AmiCloud
DisableProgramGroupPage=yes
DisableDirPage=no
DisableWelcomePage=no
LicenseFile={#Stage}\licenses\LICENSE.txt
; ohne Adminrechte fuer den aktuellen Benutzer, auf Wunsch fuer alle
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog commandline
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
ChangesEnvironment=yes
CloseApplications=yes
RestartApplications=no
UninstallDisplayName=AmiCloud
UninstallDisplayIcon={app}\amicloud.ico
SetupIconFile={#Stage}\amicloud.ico
WizardStyle=modern dynamic
Compression=lzma2/max
SolidCompression=yes
OutputBaseFilename=AmiCloud-Setup-{#AppVer}

[Languages]
Name: "de"; MessagesFile: "compiler:Languages\German.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
de.TypeFull=Alles installieren
en.TypeFull=Install everything
de.TypeDesktop=Nur AmiCloud Desktop (Ordner-Synchronisation)
en.TypeDesktop=AmiCloud Desktop only (folder sync)
de.TypeCli=Nur Kommandozeilenprogramme
en.TypeCli=Command line tools only
de.TypeCustom=Benutzerdefiniert
en.TypeCustom=Custom
de.CompDesktop=AmiCloud Desktop – synchronisiert Ordner im Hintergrund
en.CompDesktop=AmiCloud Desktop – syncs folders in the background
de.CompCommander=AmiCloud Commander – Dateimanager mit zwei Fenstern
en.CompCommander=AmiCloud Commander – two-panel file manager
de.CompCli=Kommandozeilenprogramme
en.CompCli=Command line tools
de.CompCliAmicloud=amicloud – einzelne Befehle, für Skripte
en.CompCliAmicloud=amicloud – single commands, for scripts
de.CompCliShell=amicloud-shell – interaktive Shell
en.CompCliShell=amicloud-shell – interactive shell
de.CompCliSync=amicloud-sync – einmaliger Ordnerabgleich
en.CompCliSync=amicloud-sync – one-shot folder sync
de.CompDocs=Handbuch
en.CompDocs=Manual
de.CompDocsDe=Deutsch
en.CompDocsDe=German
de.CompDocsEn=Englisch
en.CompDocsEn=English
de.GroupStart=Einträge im Startmenü:
en.GroupStart=Start menu entries:
de.GroupDesk=Symbole auf dem Desktop:
en.GroupDesk=Desktop icons:
de.GroupMisc=Weitere Optionen:
en.GroupMisc=More options:
de.NamePrompt=AmiCloud Eingabeaufforderung
en.NamePrompt=AmiCloud Command Prompt
de.NameManualDe=AmiCloud Handbuch
en.NameManualDe=AmiCloud Handbuch (German)
de.NameManualEn=AmiCloud Manual (Englisch)
en.NameManualEn=AmiCloud Manual
de.NameUninstall=AmiCloud deinstallieren
en.NameUninstall=Uninstall AmiCloud
de.TaskManual=Handbuch
en.TaskManual=Manual
de.TaskUninstall=AmiCloud deinstallieren
en.TaskUninstall=Uninstall AmiCloud
de.TaskAutostart=AmiCloud Desktop bei der Anmeldung starten
en.TaskAutostart=Start AmiCloud Desktop at sign-in
de.TaskPath=Kommandozeilenprogramme in den Suchpfad (PATH) aufnehmen
en.TaskPath=Add the command line tools to the search path (PATH)
de.NothingSelected=Bitte mindestens eine Komponente auswählen.
en.NothingSelected=Please select at least one component.
de.StillRunning=%1 läuft noch. Bitte das Programm beenden (AmiCloud Desktop über sein Symbol im Infobereich) und dann auf „Wiederholen“ klicken.
en.StillRunning=%1 is still running. Please quit it (AmiCloud Desktop: use its icon in the notification area), then click "Retry".
de.DeleteSettings=Sollen auch die Einstellungen von AmiCloud Desktop und die gespeicherten Zugangsdaten gelöscht werden?%n%nDie synchronisierten Dateien und die Datei .amicloudrc bleiben in jedem Fall erhalten.
en.DeleteSettings=Also delete the settings of AmiCloud Desktop and the stored login data?%n%nYour synced files and the file .amicloudrc are kept in any case.

[Types]
Name: "full"; Description: "{cm:TypeFull}"
Name: "desktop"; Description: "{cm:TypeDesktop}"
Name: "cli"; Description: "{cm:TypeCli}"
Name: "custom"; Description: "{cm:TypeCustom}"; Flags: iscustom

[Components]
Name: "desktop"; Description: "{cm:CompDesktop}"; Types: full desktop
Name: "commander"; Description: "{cm:CompCommander}"; Types: full
Name: "cli"; Description: "{cm:CompCli}"; Types: full cli
Name: "cli\amicloud"; Description: "{cm:CompCliAmicloud}"; Types: full cli
Name: "cli\shell"; Description: "{cm:CompCliShell}"; Types: full cli
Name: "cli\sync"; Description: "{cm:CompCliSync}"; Types: full cli
Name: "docs"; Description: "{cm:CompDocs}"; Types: full desktop cli
Name: "docs\de"; Description: "{cm:CompDocsDe}"; Types: full desktop cli
Name: "docs\en"; Description: "{cm:CompDocsEn}"; Types: full desktop cli

[Tasks]
Name: "startdesktop"; Description: "AmiCloud Desktop"; GroupDescription: "{cm:GroupStart}"; Components: desktop
Name: "startcommander"; Description: "AmiCloud Commander"; GroupDescription: "{cm:GroupStart}"; Components: commander
Name: "startshell"; Description: "AmiCloud Shell"; GroupDescription: "{cm:GroupStart}"; Components: cli\shell
Name: "startprompt"; Description: "{cm:NamePrompt}"; GroupDescription: "{cm:GroupStart}"; Components: cli
Name: "startmanual"; Description: "{cm:TaskManual}"; GroupDescription: "{cm:GroupStart}"; Components: docs
Name: "startuninstall"; Description: "{cm:TaskUninstall}"; GroupDescription: "{cm:GroupStart}"; Flags: unchecked
Name: "deskdesktop"; Description: "AmiCloud Desktop"; GroupDescription: "{cm:GroupDesk}"; Components: desktop; Flags: unchecked
Name: "deskcommander"; Description: "AmiCloud Commander"; GroupDescription: "{cm:GroupDesk}"; Components: commander; Flags: unchecked
Name: "deskshell"; Description: "AmiCloud Shell"; GroupDescription: "{cm:GroupDesk}"; Components: cli\shell; Flags: unchecked
Name: "autostart"; Description: "{cm:TaskAutostart}"; GroupDescription: "{cm:GroupMisc}"; Components: desktop; Flags: unchecked
Name: "path"; Description: "{cm:TaskPath}"; GroupDescription: "{cm:GroupMisc}"; Components: cli; Flags: unchecked

; Aendern einer Installation: Abgewaehltes wieder entfernen (nur eigene,
; namentlich genannte Dateien -- der Ordner kann vom Benutzer stammen)
[InstallDelete]
Type: files; Name: "{app}\amicloud-desktop.exe"; Components: not desktop
Type: files; Name: "{app}\amicloud-commander.exe"; Components: not commander
Type: files; Name: "{app}\cli\amicloud.exe"; Components: not cli\amicloud
Type: files; Name: "{app}\cli\amicloud-shell.exe"; Components: not cli\shell
Type: files; Name: "{app}\cli\amicloud-sync.exe"; Components: not cli\sync
Type: files; Name: "{app}\cli\amicloud.cfg.example"; Components: not cli
Type: dirifempty; Name: "{app}\cli"; Components: not cli
Type: files; Name: "{app}\docs\AmiCloud-Handbuch.html"; Components: not docs\de
Type: files; Name: "{app}\docs\AmiCloud-Manual.html"; Components: not docs\en
Type: dirifempty; Name: "{app}\docs"; Components: not docs
#define FindHandle
#define FindResult
#define Mask
; Qt- und MinGW-DLLs, wenn kein Fensterprogramm mehr gewaehlt ist
#sub EmitDllDelete
Type: files; Name: "{app}\{#FindGetFileName(FindHandle)}"; Components: not (desktop or commander)
#endsub
#for {FindHandle = FindResult = FindFirst(Stage + "\gui\*.dll", 0); FindResult; FindResult = FindNext(FindHandle)} EmitDllDelete
#sub EmitDirDelete
  #if (FindGetFileName(FindHandle) != ".") && (FindGetFileName(FindHandle) != "..")
Type: files; Name: "{app}\{#FindGetFileName(FindHandle)}\q*.dll"; Components: not (desktop or commander)
Type: dirifempty; Name: "{app}\{#FindGetFileName(FindHandle)}"; Components: not (desktop or commander)
  #endif
#endsub
#for {FindHandle = FindResult = FindFirst(Stage + "\gui\*", faDirectory); FindResult; FindResult = FindNext(FindHandle)} EmitDirDelete
Type: files; Name: "{group}\AmiCloud Desktop.lnk"; Tasks: not startdesktop
Type: files; Name: "{group}\AmiCloud Commander.lnk"; Tasks: not startcommander
Type: files; Name: "{group}\AmiCloud Shell.lnk"; Tasks: not startshell
; Namen haengen von der Sprache ab: immer weg, [Icons] legt sie neu an
Type: files; Name: "{group}\{cm:NamePrompt}.lnk"
Type: files; Name: "{group}\{cm:NameManualDe}.lnk"
Type: files; Name: "{group}\{cm:NameManualEn}.lnk"
Type: files; Name: "{group}\{cm:NameUninstall}.lnk"
Type: files; Name: "{autodesktop}\AmiCloud Desktop.lnk"; Tasks: not deskdesktop
Type: files; Name: "{autodesktop}\AmiCloud Commander.lnk"; Tasks: not deskcommander
Type: files; Name: "{autodesktop}\AmiCloud Shell.lnk"; Tasks: not deskshell

[Files]
Source: "{#Stage}\amicloud.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Stage}\licenses\*"; DestDir: "{app}\licenses"; Flags: ignoreversion recursesubdirs
Source: "{#Stage}\gui\amicloud-desktop.exe"; DestDir: "{app}"; Components: desktop; Flags: ignoreversion
Source: "{#Stage}\gui\amicloud-commander.exe"; DestDir: "{app}"; Components: commander; Flags: ignoreversion
Source: "{#Stage}\gui\*"; Excludes: "*.exe"; DestDir: "{app}"; Components: desktop commander; Flags: ignoreversion recursesubdirs
Source: "{#Stage}\cli\amicloud.exe"; DestDir: "{app}\cli"; Components: cli\amicloud; Flags: ignoreversion
Source: "{#Stage}\cli\amicloud-shell.exe"; DestDir: "{app}\cli"; Components: cli\shell; Flags: ignoreversion
Source: "{#Stage}\cli\amicloud-sync.exe"; DestDir: "{app}\cli"; Components: cli\sync; Flags: ignoreversion
Source: "{#Stage}\cli\amicloud.cfg.example"; DestDir: "{app}\cli"; Components: cli; Flags: ignoreversion
Source: "{#Stage}\docs\AmiCloud-Handbuch.html"; DestDir: "{app}\docs"; Components: docs\de; Flags: ignoreversion
Source: "{#Stage}\docs\AmiCloud-Manual.html"; DestDir: "{app}\docs"; Components: docs\en; Flags: ignoreversion

; Die Shell-Verknuepfung liest dieselbe Datei wie der Commander,
; %USERPROFILE%\.amicloudrc; cmd /k laesst Meldungen stehen.
#define ShellArgs "/k """"{app}\cli\amicloud-shell.exe"" -c ""%USERPROFILE%\.amicloudrc"""""

[Icons]
Name: "{group}\AmiCloud Desktop"; Filename: "{app}\amicloud-desktop.exe"; Tasks: startdesktop
Name: "{group}\AmiCloud Commander"; Filename: "{app}\amicloud-commander.exe"; Tasks: startcommander
Name: "{group}\AmiCloud Shell"; Filename: "{cmd}"; Parameters: "{#StringChange(ShellArgs, '"', '""')}"; WorkingDir: "%USERPROFILE%"; IconFilename: "{app}\amicloud.ico"; Tasks: startshell
Name: "{group}\{cm:NamePrompt}"; Filename: "{cmd}"; Parameters: "/k ""set ""PATH={app}\cli;%PATH%"" & title AmiCloud"""; WorkingDir: "%USERPROFILE%"; IconFilename: "{app}\amicloud.ico"; Tasks: startprompt
Name: "{group}\{cm:NameManualDe}"; Filename: "{app}\docs\AmiCloud-Handbuch.html"; Components: docs\de; Tasks: startmanual
Name: "{group}\{cm:NameManualEn}"; Filename: "{app}\docs\AmiCloud-Manual.html"; Components: docs\en; Tasks: startmanual
Name: "{group}\{cm:NameUninstall}"; Filename: "{uninstallexe}"; Tasks: startuninstall
Name: "{autodesktop}\AmiCloud Desktop"; Filename: "{app}\amicloud-desktop.exe"; Tasks: deskdesktop
Name: "{autodesktop}\AmiCloud Commander"; Filename: "{app}\amicloud-commander.exe"; Tasks: deskcommander
Name: "{autodesktop}\AmiCloud Shell"; Filename: "{cmd}"; Parameters: "{#StringChange(ShellArgs, '"', '""')}"; WorkingDir: "%USERPROFILE%"; IconFilename: "{app}\amicloud.ico"; Tasks: deskshell

; Denselben Eintrag schreibt AmiCloud Desktop (Einstellungen -> Abgleich);
; siehe auch SyncAutostartTask und RemoveUserAutostart
[Registry]
Root: HKA; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: none; ValueName: "AmiCloud Desktop"; Flags: deletevalue; Tasks: not autostart
Root: HKA; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "AmiCloud Desktop"; ValueData: """{app}\amicloud-desktop.exe"" --autostart"; Flags: uninsdeletevalue; Tasks: autostart

[Run]
Filename: "{app}\amicloud-desktop.exe"; Description: "{cm:LaunchProgram,AmiCloud Desktop}"; Components: desktop; Flags: nowait postinstall skipifsilent
Filename: "{app}\amicloud-commander.exe"; Description: "{cm:LaunchProgram,AmiCloud Commander}"; Components: commander; Flags: nowait postinstall skipifsilent unchecked

[Code]
{ ---- PATH: Benutzer oder System, je nach Installationsart ---- }

function EnvRoot: Integer;
begin
  if IsAdminInstallMode then Result := HKEY_LOCAL_MACHINE
  else Result := HKEY_CURRENT_USER;
end;

function EnvKey: String;
begin
  if IsAdminInstallMode then
    Result := 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment'
  else
    Result := 'Environment';
end;

{ entfernt Dir aus der Liste, alle anderen Eintraege bleiben unveraendert }
function WithoutDir(const List, Dir: String): String;
var
  Rest, Item: String;
  P: Integer;
  First: Boolean;
begin
  Result := '';
  First := True;
  Rest := List + ';';
  repeat
    P := Pos(';', Rest);
    if P = 0 then break;
    Item := Copy(Rest, 1, P - 1);
    Delete(Rest, 1, P);
    if CompareText(RemoveBackslash(Item), Dir) <> 0 then begin
      if not First then Result := Result + ';';
      Result := Result + Item;
      First := False;
    end;
  until False;
end;

procedure UpdatePath(Add: Boolean);
var
  Old, New, Dir: String;
begin
  Dir := ExpandConstant('{app}\cli');
  if not RegQueryStringValue(EnvRoot, EnvKey, 'Path', Old) then begin
    { vorhanden, aber nicht lesbar: nicht anfassen }
    if RegValueExists(EnvRoot, EnvKey, 'Path') then exit;
    Old := '';
  end;
  New := WithoutDir(Old, Dir);
  if Add then begin
    if CompareText(New, Old) <> 0 then exit;   { steht schon drin }
    { auch hinter ein ';' am Ende: so stellt das Entfernen den alten Wert
      zeichengenau wieder her }
    if New <> '' then New := New + ';';
    New := New + Dir;
  end;
  if New <> Old then
    if not RegWriteExpandStringValue(EnvRoot, EnvKey, 'Path', New) then
      Log('PATH konnte nicht geschrieben werden');
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    UpdatePath(WizardIsTaskSelected('path'));
end;

{ ---- Autostart: laesst sich auch im Programm schalten ---- }

const
  RunKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
  ApprovedKey = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run';
  RunValue = 'AmiCloud Desktop';

var
  AutostartSynced: Boolean;

{ Setup merkt sich die Auswahl vom letzten Mal; es gilt aber, was jetzt
  eingetragen ist. Ausdruecklich angegebene Aufgaben haben Vorrang. }
procedure SyncAutostartTask;
var
  I: Integer;
  P: String;
begin
  if AutostartSynced then exit;
  AutostartSynced := True;
  for I := 1 to ParamCount do begin
    P := Uppercase(ParamStr(I));
    if (Pos('/TASKS=', P) = 1) or (Pos('/MERGETASKS=', P) = 1) then exit;
  end;
  if RegValueExists(HKA, RunKey, RunValue) then WizardSelectTasks('autostart')
  else WizardSelectTasks('!autostart');
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = wpSelectTasks then SyncAutostartTask;
end;

{ im Programm eingeschaltet: kennt der Uninstaller sonst nicht }
procedure RemoveUserAutostart;
var
  Cmd: String;
begin
  if RegQueryStringValue(HKCU, RunKey, RunValue, Cmd) and
     (Pos(Uppercase(ExpandConstant('"{app}\amicloud-desktop.exe"')), Uppercase(Cmd)) = 1) then begin
    RegDeleteValue(HKCU, RunKey, RunValue);
    RegDeleteValue(HKCU, ApprovedKey, RunValue);
  end;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if (CurPageID = wpSelectComponents) and (WizardSelectedComponents(False) = '') then begin
    SuppressibleMsgBox(CustomMessage('NothingSelected'), mbError, MB_OK, IDOK);
    Result := False;
  end;
end;

{ ---- Deinstallation ---- }

{ eine laufende .exe laesst sich nicht zum Schreiben oeffnen }
function InUse(const FileName: String): Boolean;
var
  F: TFileStream;
begin
  Result := False;
  if not FileExists(FileName) then exit;
  try
    F := TFileStream.Create(FileName, fmOpenReadWrite);
    F.Free;
  except
    Result := True;
  end;
end;

function WaitClosed(const Exe, Name: String): Boolean;
begin
  Result := True;
  while InUse(ExpandConstant('{app}\') + Exe) do
    if SuppressibleMsgBox(FmtMessage(CustomMessage('StillRunning'), [Name]),
                          mbError, MB_RETRYCANCEL, IDCANCEL) <> IDRETRY then begin
      Result := False;
      exit;
    end;
end;

function InitializeUninstall: Boolean;
begin
  Result := WaitClosed('amicloud-desktop.exe', 'AmiCloud Desktop') and
            WaitClosed('amicloud-commander.exe', 'AmiCloud Commander') and
            WaitClosed('cli\amicloud-shell.exe', 'AmiCloud Shell') and
            WaitClosed('cli\amicloud-sync.exe', 'amicloud-sync') and
            WaitClosed('cli\amicloud.exe', 'amicloud');
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Dir: String;
begin
  if CurUninstallStep = usUninstall then begin
    UpdatePath(False);
    RemoveUserAutostart;
  end;
  { Einstellungen: nur auf Nachfrage, still nie. Bei einer Installation
    fuer alle ist der Benutzer hier evtl. ein anderer: dann gar nicht. }
  if (CurUninstallStep = usPostUninstall) and not IsAdminInstallMode then begin
    Dir := ExpandConstant('{localappdata}\AmiCloud\AmiCloud Desktop');
    if DirExists(Dir) and
       (SuppressibleMsgBox(CustomMessage('DeleteSettings'), mbConfirmation,
                           MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES) then begin
      DelTree(Dir, True, True, True);
      RemoveDir(ExpandConstant('{localappdata}\AmiCloud'));
    end;
  end;
end;
