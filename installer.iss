[Setup]
AppId={{AC871C9D-5105-4050-A523-B006E272D706}
AppName=Namuna Kafel
AppVersion=1.0.0
AppPublisher=Namuna Kafel
DefaultDirName={autopf}\Namuna Kafel
DefaultGroupName=Namuna Kafel
AllowNoIcons=yes
OutputDir=C:\Namuna_Kafel_Build
OutputBaseFilename=Namuna_Kafel_Setup
SetupIconFile=C:\Users\USER\OneDrive\Desktop\namuna_kafel_erp\app\windows\runner\resources\app_icon.ico
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "C:\Users\USER\OneDrive\Desktop\NAMUNA_KAFEL\Namuna_Kafel_Windows\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Namuna Kafel"; Filename: "{app}\namuna_kafel.exe"
Name: "{group}\{cm:UninstallProgram,Namuna Kafel}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Namuna Kafel"; Filename: "{app}\namuna_kafel.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\namuna_kafel.exe"; Description: "{cm:LaunchProgram,Namuna Kafel}"; Flags: nowait postinstall
