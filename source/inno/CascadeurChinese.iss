; Inno Setup is the sole supported installer. Runtime payload is allowlisted.
#ifndef PayloadInclude
  #error Build using source\build_inno.bat
#endif
#define ProductId "CascadeurChinese.Inno.Release"
#define ProductName "Cascadeur 中文补丁"
#define AssocId "CascadeurChinese.Inno.casc"
#ifdef TestMode
  #define ProductId "CascadeurChinese.Inno.IsolatedTests"
  #define ProductName "Cascadeur Inno Isolated Tests"
  #define AssocId "CascadeurChinese.Inno.IsolatedTests.casc"
#endif

[Setup]
AppId={code:InstallInstanceId}
UsePreviousLanguage=no
AppName={#ProductName}
UninstallDisplayName={#ProductName}{code:ShortcutSuffix}
AppVersion={#PackageVersion}
VersionInfoVersion={#PackageVersion}
VersionInfoProductVersion={#PackageVersion}
AppPublisher=神说要凑数
AppPublisherURL=https://space.bilibili.com/281243426
AppSupportURL=https://github.com/iillya/CascadeurChinese
DefaultDirName={autopf}\Cascadeur
AppendDefaultDirName=no
DisableDirPage=no
DirExistsWarning=no
DisableProgramGroupPage=yes
UsePreviousTasks=no
UninstallFilesDir={app}\ChineseLauncher\.inno
UninstallDisplayIcon={app}\ChineseLauncher\CascadeurChineseLauncher.exe
OutputDir={#PackageOutput}
OutputBaseFilename=CascadeurChineseInstaller
SetupIconFile=..\..\icon\cascadeur.ico
SetupArchitecture=x64
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0
WizardStyle=modern light windows11
WizardSizePercent=110
WizardImageFile=
WizardSmallImageFile=
Compression=lzma2
SolidCompression=yes
CloseApplications=no
RestartApplications=no
RestartIfNeededByRun=no
ChangesAssociations=yes
SetupLogging=yes
UninstallLogging=no
#ifdef TestMode
PrivilegesRequired=lowest
#else
PrivilegesRequired=admin
#endif

[Languages]
Name: "chinesesimp"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"

[LangOptions]
DialogFontName=Microsoft YaHei UI
DialogFontSize=10

[Messages]
SelectDirLabel3=请选择包含 cascadeur.exe 的软件目录。补丁只写入其下的 ChineseLauncher 文件夹。
FinishedLabel=中文补丁已安装。请通过“Cascadeur 中文版”快捷方式启动软件。%n%n卸载请使用 Windows“已安装的应用”。卸载会完整删除 ChineseLauncher 文件夹及其中的全部文件，不保留词典、设置或备份。

[Tasks]
Name: "desktopicon"; Description: "创建公共桌面快捷方式"
Name: "startmenuicon"; Description: "创建开始菜单快捷方式（所有用户）"
Name: "fileassoc"; Description: "通过中文启动器打开工程（不更改默认应用选择）"

[Files]
Source: "{#SupportDll}"; DestDir: "{app}\ChineseLauncher\.inno"; DestName: "support.dll"; Flags: ignoreversion
#include PayloadInclude

[Icons]
#ifndef TestMode
Name: "{autodesktop}\Cascadeur 中文版{code:ShortcutSuffix}"; Filename: "{app}\ChineseLauncher\CascadeurChineseLauncher.exe"; WorkingDir: "{app}"; IconFilename: "{app}\ChineseLauncher\CascadeurChineseLauncher.exe"; IconIndex: 0; Tasks: desktopicon
Name: "{autoprograms}\Cascadeur 中文版{code:ShortcutSuffix}"; Filename: "{app}\ChineseLauncher\CascadeurChineseLauncher.exe"; WorkingDir: "{app}"; IconFilename: "{app}\ChineseLauncher\CascadeurChineseLauncher.exe"; IconIndex: 0; Tasks: startmenuicon
#endif

[UninstallDelete]
; 用户明确要求完整卸载。范围固定为 Cascadeur 下的 ChineseLauncher，
; 不允许使用通配目录，也不触碰 Cascadeur 的其他文件。
Type: filesandordirs; Name: "{app}\ChineseLauncher"

; Associations are handled by the native, ownership-checked proxy journal.
; Do not create a new default ProgID or write UserChoice.

[Code]
var
  LegacySid: String;
  ProxySid: String;
  SettingsPath: String;
  PayloadNames: TArrayOfString;

function CheckTargetEx(Directory: String; CheckVersion, CheckRunning: Boolean; Message: String; Capacity: Cardinal): Boolean;
external 'CheckTargetEx@files:support.dll stdcall setuponly';
function QueryInstallProcesses(Directory: String): Integer;
external 'QueryInstallProcesses@files:support.dll stdcall setuponly';
function StopInstallProcesses(Directory: String; var Stopped: Cardinal; Message: String; Capacity: Cardinal): Boolean;
external 'StopInstallProcesses@files:support.dll stdcall setuponly';

function CheckTarget(Directory: String; CheckVersion: Boolean; Message: String; Capacity: Cardinal): Boolean;
external 'CheckTarget@files:support.dll stdcall setuponly';
function LegacyOwnerEx(Launcher, Owner: String; OwnerCapacity: Cardinal; Message: String; Capacity: Cardinal): Boolean;
external 'LegacyOwnerEx@files:support.dll stdcall setuponly';
function CheckTargetUninstall(Directory: String; CheckVersion: Boolean; Message: String; Capacity: Cardinal): Boolean;
external 'CheckTarget@{app}\ChineseLauncher\.inno\support.dll stdcall uninstallonly delayload';
function RestoreLegacySetup(Sid, Launcher: String): Boolean;
external 'RestoreLegacy@files:support.dll stdcall setuponly';
function RestoreLegacy(Sid, Launcher: String): Boolean;
external 'RestoreLegacy@{app}\ChineseLauncher\.inno\support.dll stdcall uninstallonly delayload';
function PlanProxy(Directory, Owner: String; OwnerCapacity: Cardinal; Message: String; Capacity: Cardinal): Boolean;
external 'PlanProxy@files:support.dll stdcall setuponly';
function ApplyProxy(Directory, Owner, Message: String; Capacity: Cardinal): Boolean;
external 'ApplyProxy@files:support.dll stdcall setuponly';
function RemoveProxy(Directory, Owner, Message: String; Capacity: Cardinal): Boolean;
external 'RemoveProxy@{app}\ChineseLauncher\.inno\support.dll stdcall uninstallonly delayload';

function SettingsDirectory(Directory: String; Capacity: Cardinal): Boolean;
external 'SettingsDirectory@files:support.dll stdcall setuponly';
function CleanupSettings(Directory: String): Boolean;
external 'CleanupSettings@{app}\ChineseLauncher\.inno\support.dll stdcall uninstallonly delayload';

procedure InitPayload;
begin
  { Generated from the same explicit payload allowlist as the native packer. }
  #include PayloadCode
end;

function InstallRoot: String;
begin
  Result := AddBackslash(ExpandConstant('{app}')) + 'ChineseLauncher';
end;

function StateFile: String;
begin
  Result := InstallRoot + '\.inno\install-state.ini';
end;

function LauncherCommand: String;
begin
  Result := '"' + InstallRoot + '\CascadeurChineseLauncher.exe" "%1"';
end;

function BufferText(Buffer: String): String;
var
  Terminator: Integer;
begin
  Terminator := Pos(#0, Buffer);
  if Terminator > 0 then Result := Copy(Buffer, 1, Terminator - 1)
  else Result := Buffer;
end;

#include "install_instance.iss"
#define ManagedPathLibrary "support.dll"
#include "install_paths.iss"
#include "install_policy.iss"

function ValidateDirectory(Directory: String): String;
var
  Message: String;
begin
  SetLength(Message, 1024);
  if CheckTargetEx(Directory, True, False, Message, 1024) then Result := ''
  else Result := BufferText(Message);
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Error: String;
begin
  Result := True;
  if CurPageID <> wpSelectDir then Exit;
  Error := ValidateDirectory(WizardDirValue);
  Result := Error = '';
  if not Result then SuppressibleMsgBox(Error, mbError, MB_OK, IDOK);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Command, ExistingOwner: String;
  #ifndef TestMode
  Owner, Message: String;
  #endif
begin
  InstallWarnings := '';
  AssociationReady := True;
  LegacyReady := True;
  Result := ValidateDirectory(ExpandConstant('{app}'));
  if Result <> '' then Exit;
  #ifndef TestMode
  SetLength(SettingsPath, 32768);
  if not SettingsDirectory(SettingsPath, 32768) then begin
    AddInstallWarning('无法定位快捷键配置目录，将保留原配置；不影响中文启动。');
    SettingsPath := GetIniString('Install', 'SettingsPath', '', StateFile);
  end;
  SettingsPath := BufferText(SettingsPath);
  #endif
  ExistingOwner := GetIniString('Install', 'Owner', '', StateFile);
  if (ExistingOwner <> '') and (ExistingOwner <> '{#ProductId}')
       and (ExistingOwner <> 'CascadeurChinese.Inno.Experimental') then begin
    Result := 'ChineseLauncher 的安装记录属于另一安装器，已停止覆盖。';
    Exit;
  end;
  SelectInstallInstance;
  if RegQueryStringValue(HKLM64, 'Software\Classes\{#AssocId}\shell\open\command', '', Command) and
    (Command <> LauncherCommand) then begin
    AddInstallWarning('旧版打开方式已指向其他位置，保留已有注册。');
    LegacyReady := False;
  end;
  LegacySid := GetIniString('Install', 'LegacyOwnerSid', '', StateFile);
  ProxySid := GetIniString('Install', 'ProxyOwnerSid', '', StateFile);
  #ifndef TestMode
  if SharedAssociationAvailable and WizardIsTaskSelected('fileassoc') then begin
    SetLength(Owner, 185);
    SetLength(Message, 1024);
    if not PlanProxy(ExpandConstant('{app}'), Owner, 185, Message, 1024) then begin
      AddInstallWarning(BufferText(Message));
      AssociationReady := False;
    end;
    if AssociationReady and (ProxySid <> '') and (ProxySid <> BufferText(Owner)) then begin
      AddInstallWarning('工程关联属于另一用户，已保留原关联并跳过此次关联设置。');
      AssociationReady := False;
    end;
    if AssociationReady then ProxySid := BufferText(Owner);
  end;
  if LegacySid = '' then begin
    SetLength(Owner, 185);
    SetLength(Message, 1024);
    if not LegacyOwnerEx(InstallRoot + '\CascadeurChineseLauncher.exe', Owner, 185, Message, 1024) then begin
      AddInstallWarning(BufferText(Message));
      LegacyReady := False;
    end;
    if LegacyReady then LegacySid := BufferText(Owner);
  end;
  #endif
  Result := EnsureInstallReady(ExpandConstant('{app}'));
end;

procedure BackupExistingPayload;
var
  I, Suffix: Integer;
  Source, Target, Base, Backup: String;
begin
  Backup := '';
  for I := 0 to GetArrayLength(PayloadNames) - 1 do begin
    Source := InstallRoot + '\' + PayloadNames[I];
    if FileExists(Source) then begin
      if Backup = '' then begin
        Base := InstallRoot + '\.inno\backups\' + GetDateTimeString('yyyymmdd-hhnnss', '-', ':');
        Backup := Base;
        Suffix := 0;
        while DirExists(Backup) do begin
          Suffix := Suffix + 1;
          Backup := Base + '-' + IntToStr(Suffix);
        end;
      end;
      RequireInstallDirectory(Backup);
      Target := Backup + '\' + PayloadNames[I];
      if not ForceDirectories(ExtractFileDir(Target)) or not CopyFile(Source, Target, True) or
        (GetSHA256OfFile(Source) <> GetSHA256OfFile(Target)) then
        RaiseException('无法完成升级前备份，未开始替换汉化文件：' + Source);
    end;
  end;
  if (Backup <> '') and FileExists(StateFile) then
    if not CopyFile(StateFile, Backup + '\install-state.ini', True) then
      RaiseException('无法备份旧安装记录，未开始替换汉化文件。');
  if Backup <> '' then Log('Pre-install recovery snapshot: ' + Backup);
end;

#include "cleanup.iss"

procedure CurStepChanged(CurStep: TSetupStep);
var
  Message: String;
begin
  if CurStep = ssInstall then begin
    RequireInstallReady(ExpandConstant('{app}'));
    #ifndef TestMode
    if (InstallShortcutSuffix = '') and FileExists(ExpandConstant('{userdesktop}\Cascadeur 中文版.lnk')) and
      not DeleteFile(ExpandConstant('{userdesktop}\Cascadeur 中文版.lnk')) then
      AddInstallWarning('无法清理旧版当前用户桌面快捷方式，请关闭占用程序后重试。');
    if (InstallShortcutSuffix = '') and FileExists(ExpandConstant('{userprograms}\Cascadeur 中文版.lnk')) and
      not DeleteFile(ExpandConstant('{userprograms}\Cascadeur 中文版.lnk')) then
      AddInstallWarning('无法清理旧版当前用户开始菜单快捷方式，请关闭占用程序后重试。');
    #endif
    BackupExistingPayload;
  end;
  if CurStep = ssPostInstall then begin
    DeleteIniSection('Hashes', StateFile);
    if not SetIniString('Install', 'Owner', '{#ProductId}', StateFile) or
      not SetIniString('Install', 'LegacyOwnerSid', LegacySid, StateFile) or
      not SetIniString('Install', 'SettingsPath', SettingsPath, StateFile) then
      RaiseException('文件已安装，但安装记录无法保存；请保留日志并重新运行安装器。');
      { Remove the old Experimental uninstall record so two installers cannot
        later try to uninstall the same shared ChineseLauncher folder. }
      RemoveMatchingLegacyRegistration('Software\Microsoft\Windows\CurrentVersion\Uninstall\CascadeurChinese.Inno.Experimental_is1');
    #ifndef TestMode
    if SharedAssociationAvailable and LegacyReady and (LegacySid <> '') and not RestoreLegacySetup(LegacySid, InstallRoot + '\CascadeurChineseLauncher.exe') then
      AddInstallWarning('旧版工程关联恢复失败，已保留恢复记录。');
    if SharedAssociationAvailable and WizardIsTaskSelected('fileassoc') and AssociationReady then
      if not SetIniString('Install', 'ProxyOwnerSid', ProxySid, StateFile) then begin
        AssociationReady := False;
        AddInstallWarning('无法保存工程关联恢复记录，已保留原关联。');
      end;
    if SharedAssociationAvailable and WizardIsTaskSelected('fileassoc') and AssociationReady then begin
      SetLength(Message, 1024);
      if not ApplyProxy(ExpandConstant('{app}'), ProxySid, Message, 1024) then
        AddInstallWarning(BufferText(Message) + #13#10 + '汉化文件已安装；请保留安装目录和日志，请勿删除安装目录。')
      else Log('Verified official command proxy installed for user: ' + ProxySid);
    end;
    #endif
    { Upgrade snapshots are transactional only. A successful installation
      keeps exactly the new package payload and removes all prior snapshots. }
    try
      if BackupCleanupAllowed(InstallRoot) then CleanupInstallerBackups
      else AddInstallWarning('旧备份目录结构异常，已保留备份。');
    except
      AddInstallWarning(GetExceptionMessage);
    end;
    if not SharedAssociationAvailable and WizardIsTaskSelected('fileassoc') then
      AddInstallWarning('已保留其他安装目录的工程关联，可用此目录的中文快捷方式启动。');
    FinishInstallPolicy;
  end;
end;

procedure InitializeWizard;
begin
  WizardForm.WelcomeLabel1.Alignment := taLeftJustify;
  WizardForm.WelcomeLabel2.Alignment := taLeftJustify;
  WizardForm.FinishedHeadingLabel.Alignment := taLeftJustify;
  WizardForm.FinishedLabel.Alignment := taLeftJustify;
  WizardForm.WelcomeLabel1.Left := ScaleX(24);
  WizardForm.WelcomeLabel1.Width := WizardForm.WelcomePage.ClientWidth - ScaleX(48);
  WizardForm.WelcomeLabel2.Left := ScaleX(24);
  WizardForm.WelcomeLabel2.Width := WizardForm.WelcomePage.ClientWidth - ScaleX(48);
  WizardForm.FinishedHeadingLabel.Left := ScaleX(24);
  WizardForm.FinishedHeadingLabel.Width := WizardForm.FinishedPage.ClientWidth - ScaleX(48);
  WizardForm.FinishedLabel.Left := ScaleX(24);
  WizardForm.FinishedLabel.Width := WizardForm.FinishedPage.ClientWidth - ScaleX(48);
  InitPayload;
end;

function CheckUninstallTarget: Boolean;
var
  Message: String;
begin
  SetLength(Message, 1024);
  Result := CheckTargetUninstall(ExpandConstant('{app}'), False, Message, 1024);
  if not Result then SuppressibleMsgBox(BufferText(Message), mbError, MB_OK, IDOK);
end;

function InitializeUninstall: Boolean;
begin
  InitPayload;
  try
    Result := CheckUninstallTarget;
  finally
    UnloadDLL(InstallRoot + '\.inno\support.dll');
  end;
end;

procedure RemoveOwnedAssociation;
var
  Command: String;
begin
  { Keep the old experimental ProgID usable if Windows still references it. }
  if RegQueryStringValue(HKLM64, 'Software\Classes\{#AssocId}\shell\open\command', '', Command) and
    (Command = LauncherCommand) then
    if not RegWriteStringValue(HKLM64, 'Software\Classes\{#AssocId}\shell\open\command', '',
      '"' + ExpandConstant('{app}\cascadeur.exe') + '" "%1"') then
      RaiseException('无法恢复旧版打开方式，已停止卸载。');
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Sid, Message: String;
begin
  if CurUninstallStep = usUninstall then begin
    try
      if not CheckUninstallTarget then RaiseException('请先正常关闭 Cascadeur 后重试。');
      SetLength(Message, 1024);
      Sid := GetIniString('Install', 'ProxyOwnerSid', '', StateFile);
      if not RemoveProxy(ExpandConstant('{app}'), Sid, Message, 1024) then
        RaiseException(BufferText(Message));
      Sid := GetIniString('Install', 'LegacyOwnerSid', '', StateFile);
      if not RestoreLegacy(Sid, InstallRoot + '\CascadeurChineseLauncher.exe') then
        RaiseException('无法恢复旧版工程关联。请登录原安装用户后重试；汉化文件尚未删除。');
      #ifndef TestMode
      if not CleanupSettings(GetIniString('Install', 'SettingsPath', '', StateFile)) then
        RaiseException('无法清理快捷键配置。请由原安装用户关闭占用程序后重试。');
      #endif
    finally
      UnloadDLL(InstallRoot + '\.inno\support.dll');
    end;
    RemoveOwnedAssociation;
    CleanupInstallerBackups;
  end;
end;
