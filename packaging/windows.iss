; Makes the Windows installer. It needs no administrator: Questling is installed for one person.
; ISCC /DVersion=0.1 /DFrom=<build\version> /DTo=<folder> packaging\windows.iss
[Setup]
AppId={{6B0E6E0B-3C5D-4C0B-9B2E-5B6A7E1F4C21}
AppName=Questling
AppVersion={#Version}
AppVerName=Questling {#Version}
AppPublisher=Satal
AppPublisherURL=https://github.com/Satal/questling
VersionInfoVersion={#Version}
DefaultDirName={autopf}\Questling
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\Questling.exe
CloseApplications=yes
RestartApplications=no
WizardStyle=modern
Compression=lzma2
SolidCompression=yes
OutputDir={#To}
OutputBaseFilename=Questling-Windows-Setup

[Files]
Source: "{#From}\windows\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs
Source: "{#From}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#From}\LICENSE-ASSETS.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#From}\LICENSE-GODOT.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#From}\NOTICE"; DestDir: "{app}"; Flags: ignoreversion

[Tasks]
Name: desktopicon; Description: "Put Questling on the desktop"

[Icons]
Name: "{autoprograms}\Questling"; Filename: "{app}\Questling.exe"
Name: "{autodesktop}\Questling"; Filename: "{app}\Questling.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Questling.exe"; Description: "Play Questling"; Flags: nowait postinstall skipifsilent
; After the game has updated itself, open it again.
Filename: "{app}\Questling.exe"; Flags: nowait; Check: WizardSilent
