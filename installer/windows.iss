; Instalador de Windows (Inno Setup). Lo compila GitHub Actions.
#ifndef AppVersion
  #define AppVersion "0.1.0"
#endif

[Setup]
AppId={{8C3B1F2A-5D4E-4B7A-9F10-2A6C7E9D1B34}
AppName=Mi biblioteca
AppVersion={#AppVersion}
AppPublisher=Mari
DefaultDirName={localappdata}\Programs\MiBiblioteca
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=..\dist
OutputBaseFilename=MiBiblioteca-instalador
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\gestor_libros.exe
SetupIconFile=..\windows\runner\resources\app_icon.ico

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\Mi biblioteca"; Filename: "{app}\gestor_libros.exe"
Name: "{autodesktop}\Mi biblioteca"; Filename: "{app}\gestor_libros.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\gestor_libros.exe"; Description: "{cm:LaunchProgram,Mi biblioteca}"; Flags: nowait postinstall skipifsilent
