; Namuna Kafel — Windows o'rnatuvchisi (bitta setup .exe).
; Qo'lda emas, Tarqatish_tayyorla.ps1 orqali yig'iladi: u avval ilovani Render
; serveriga ulab build qiladi, keyin shu skriptni ISCC bilan kompilyatsiya qiladi.
;   ISCC /DAppVer=0.1.0 /DOutDir=... installer.iss

#ifndef AppVer
  #define AppVer "1.0.0"
#endif
#ifndef OutDir
  #define OutDir SourcePath + "dist"
#endif
#define BuildDir SourcePath + "app\build\windows\x64\runner\Release"

[Setup]
AppId={{AC871C9D-5105-4050-A523-B006E272D706}
AppName=Namuna Kafel
AppVersion={#AppVer}
AppPublisher=Namuna Kafel
DefaultDirName={autopf}\Namuna Kafel
DefaultGroupName=Namuna Kafel
DisableProgramGroupPage=yes
AllowNoIcons=yes
OutputDir={#OutDir}
OutputBaseFilename=Namuna_Kafel_Setup
SetupIconFile={#SourcePath}app\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\namuna_kafel.exe
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
; Yangi versiya o'rnatilganda ochiq ilova yopiladi
CloseApplications=yes

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
; BuildDir ichida Visual C++ kutubxonalari ham bor (msvcp140.dll, vcruntime140*.dll):
; Tarqatish_tayyorla.ps1 ularni 64-bitli System32 dan ko'chiradi. Ularsiz Flutter
; ilovasi toza kompyuterda ishga tushmaydi.
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Namuna Kafel"; Filename: "{app}\namuna_kafel.exe"
Name: "{group}\{cm:UninstallProgram,Namuna Kafel}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Namuna Kafel"; Filename: "{app}\namuna_kafel.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\namuna_kafel.exe"; Description: "{cm:LaunchProgram,Namuna Kafel}"; Flags: nowait postinstall skipifsilent
