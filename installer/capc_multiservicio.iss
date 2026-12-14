#ifndef MyAppVersion
  #error MyAppVersion must be provided by build-windows-installer.ps1
#endif
#ifndef MyAppBuildVersion
  #error MyAppBuildVersion must be provided by build-windows-installer.ps1
#endif
#ifndef ReleaseDir
  #error ReleaseDir must be provided by build-windows-installer.ps1
#endif
#ifndef ProjectDir
  #error ProjectDir must be provided by build-windows-installer.ps1
#endif

#define MyAppName "CAPC MULTISERVICIO"
#define MyAppExeName "capc_multi.exe"

[Setup]
AppId={{9A6B92F7-CB1F-49B3-9D91-7358AE30A3A8}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher=CAPC MULTISERVICIO
VersionInfoVersion={#MyAppBuildVersion}
VersionInfoCompany=CAPC MULTISERVICIO
VersionInfoDescription=Instalador de CAPC MULTISERVICIO
VersionInfoProductName={#MyAppName}
VersionInfoProductVersion={#MyAppBuildVersion}
DefaultDirName={localappdata}\Programs\CAPC MULTISERVICIO
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#ProjectDir}\dist
OutputBaseFilename=CAPC-MULTISERVICIO-Setup-{#MyAppVersion}
SetupIconFile={#ProjectDir}\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no
SetupLogging=yes
UsePreviousAppDir=yes
UsePreviousTasks=yes

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "Crear un acceso directo en el escritorio"; GroupDescription: "Accesos directos:"; Flags: checkedonce

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#ProjectDir}\docs\ABRIR-Y-RESPALDAR.md"; DestDir: "{app}"; DestName: "LEEME.md"; Flags: ignoreversion
Source: "{#ProjectDir}\docs\GUIA-OPERACION.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ProjectDir}\docs\RECUPERAR-ACCESO.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ProjectDir}\docs\EXCEL.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ProjectDir}\docs\UPDATES.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Abrir {#MyAppName}"; Flags: nowait postinstall skipifsilent

[Code]
// Los datos del negocio (usuarios, ventas, inventario) viven fuera de {app}:
// %APPDATA%\CAPC MULTISERVICIO\CAPC MULTISERVICIO\CAPC (o CAPC_DATA_DIR\CAPC).
// Por seguridad, desinstalar los conserva salvo que la persona lo pida.
function CapcDataDir(): String;
var
  Override: String;
begin
  Override := Trim(GetEnv('CAPC_DATA_DIR'));
  if Override <> '' then
    Result := AddBackslash(Override) + 'CAPC'
  else
    Result := AddBackslash(ExpandConstant('{userappdata}')) +
      'CAPC MULTISERVICIO\CAPC MULTISERVICIO\CAPC';
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  DataDir, ParentDir: String;
begin
  if CurUninstallStep <> usPostUninstall then Exit;
  if UninstallSilent then Exit; // un desinstalado silencioso nunca borra datos
  DataDir := CapcDataDir();
  if not DirExists(DataDir) then Exit;
  if MsgBox(
      '¿Deseas borrar también los datos de CAPC (usuarios, ventas, inventario y respaldos) de este equipo?' + #13#10 + #13#10 +
      'Carpeta: ' + DataDir + #13#10 + #13#10 +
      'Si eliges Sí, al reinstalar deberás crear un usuario propietario desde cero. Esta acción no se puede deshacer.',
      mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES then
  begin
    if not DelTree(DataDir, True, True, True) then
      MsgBox('No se pudo borrar todo. Cierra CAPC y borra manualmente: ' + DataDir, mbError, MB_OK)
    else
    begin
      // Limpia la carpeta contenedora si quedó vacía (solo en la ruta por defecto).
      ParentDir := ExtractFileDir(DataDir);
      RemoveDir(ParentDir);
      RemoveDir(ExtractFileDir(ParentDir));
    end;
  end;
end;
