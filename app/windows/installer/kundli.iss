; Inno Setup script for the Windows installer (built by .github/workflows/release.yml).
; Local build:  iscc /DAppVersion=1.0.0 app\windows\installer\kundli.iss   (after `flutter build windows --release`)
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#define SourceDir "..\..\build\windows\x64\runner\Release"

[Setup]
; Never change AppId: Windows uses it to find the installed app on upgrade/uninstall.
AppId={{6C2E7B0A-3F4D-4E8B-9A51-2D7F0C1B8E43}
AppName=Phalit
AppVersion={#AppVersion}
AppPublisher=org.kundli
DefaultDirName={autopf}\Phalit
DefaultGroupName=Phalit
DisableProgramGroupPage=yes
; Per-user install by default (no UAC prompt); the user may choose all users.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\..\build\installer
OutputBaseFilename=phalit-{#AppVersion}-windows-x64-setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\app.exe

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; Shortcuts made before the app was renamed to Phalit (an upgrade keeps its install folder, AppId and app.exe).
Type: files; Name: "{autoprograms}\Kundli.lnk"
Type: files; Name: "{autodesktop}\Kundli.lnk"

[Icons]
Name: "{autoprograms}\Phalit"; Filename: "{app}\app.exe"
Name: "{autodesktop}\Phalit"; Filename: "{app}\app.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Run]
Filename: "{app}\app.exe"; Description: "{cm:LaunchProgram,Phalit}"; Flags: nowait postinstall skipifsilent
