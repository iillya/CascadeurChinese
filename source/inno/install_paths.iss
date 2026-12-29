{ Validate concrete package paths. Process inspection is only a way to resolve a lock. }
const
  PathInspectOnly = False;
  PathInspectWrite = True;

function InspectManagedInstallPath(Path: String; IsDirectory, ProbeWrite: Boolean): Cardinal;
external 'InspectManagedInstallPath@files:{#ManagedPathLibrary} stdcall setuponly delayload';

function CheckManagedPath(Path: String; IsDirectory, ProbeWrite: Boolean;
  var Locked: String): String;
var Error: Cardinal;
begin
  Result := '';
  Error := InspectManagedInstallPath(Path, IsDirectory, ProbeWrite);
  if Error = 0 then Exit;
  Log('Managed path check failed: ' + Path + ' (Win32 ' + IntToStr(Error) + ')');
  if (Error = 32) or (Error = 33) or (Error = 1224) then begin
    if Locked = '' then Locked := Path;
  end else
    Result := '无法安全写入安装路径：' + Path + #13#10 + SysErrorMessage(Error);
end;

function CheckManagedList(Directory: String; const Names: TArrayOfString;
  var Locked: String): String;
var Root: String; I: Integer;
begin
  Root := AddBackslash(Directory) + 'ChineseLauncher\';
  Result := CheckManagedPath(Root + '.inno\install-state.ini', False, PathInspectWrite, Locked);
  if Result <> '' then Exit;
  Result := CheckManagedPath(Root + '.inno\support.dll', False, PathInspectWrite, Locked);
  if Result <> '' then Exit;
  for I := 0 to GetArrayLength(Names) - 1 do begin
    Result := CheckManagedPath(Root + Names[I], False, PathInspectWrite, Locked);
    if Result <> '' then Exit;
  end;
end;

procedure RequireInstallDirectory(Path: String);
var Detail, Locked: String;
begin
  Locked := '';
  Detail := CheckManagedPath(Path, True, PathInspectOnly, Locked);
  if Detail <> '' then RaiseException(Detail);
  if Locked <> '' then RaiseException('安装备份路径被占用：' + Locked);
end;

function CheckInstallCleanupTree(Path: String): Boolean;
external 'CheckInstallCleanupTree@files:{#ManagedPathLibrary} stdcall setuponly delayload';

function BackupCleanupAllowed(Root: String): Boolean;
begin
  Result := CheckInstallCleanupTree(Root + '\.inno\backups') and
    CheckInstallCleanupTree(Root + '\.inno\defaults');
end;
