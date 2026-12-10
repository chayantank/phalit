; Inno Setup script for the Windows installer (built by .github/workflows/release.yml).
; Local build:  iscc /DAppVersion=1.0.0 app\windows\installer\phalit.iss   (after `flutter build windows --release`)
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#define SourceDir "..\..\build\windows\x64\runner\Release"

[Setup]
; Never change AppId: Windows uses it to find the installed app on upgrade/uninstall.
AppId={{DFCFE7A0-08A2-4398-85EC-8F5AE3247B6A}
AppName=Phalit
AppVersion={#AppVersion}
AppPublisher=io.github.chayantank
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
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\app.exe
LicenseFile=..\..\..\LICENSE

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Phalit"; Filename: "{app}\app.exe"
Name: "{autodesktop}\Phalit"; Filename: "{app}\app.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Run]
Filename: "{app}\app.exe"; Description: "{cm:LaunchProgram,Phalit}"; Flags: nowait postinstall skipifsilent
