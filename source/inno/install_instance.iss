{ Installation identity and shortcuts are scoped to the selected host directory. }
const
  UninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\';

var
  ActiveInstallId, InstallShortcutSuffix: String;
  SharedAssociationAvailable: Boolean;

function InstallInstanceId(Param: String): String;
begin
  Result := ActiveInstallId;
  if Result = '' then Result := '{#ProductId}';
end;

function ShortcutSuffix(Param: String): String;
begin
  Result := InstallShortcutSuffix;
end;

function InstallationRegistryRoot: Integer;
begin
  #ifdef TestMode
  Result := HKCU;
  #else
  Result := HKLM64;
  #endif
end;

function RegistrationMatchesTarget(Key: String): Boolean;
var Previous: String;
begin
  Result := RegQueryStringValue(InstallationRegistryRoot, Key, 'InstallLocation', Previous) and
    (CompareText(RemoveBackslashUnlessRoot(Previous), RemoveBackslashUnlessRoot(ExpandConstant('{app}'))) = 0);
end;

procedure RemoveMatchingLegacyRegistration(Key: String);
begin
  if RegistrationMatchesTarget(Key) then
    RegDeleteKeyIncludingSubkeys(InstallationRegistryRoot, Key);
end;

procedure SelectInstallInstance;
var
  Selected, Candidate, Previous, Hash, ProductPrefix: String;
  Keys: TArrayOfString;
  I: Integer;
begin
  Selected := RemoveBackslashUnlessRoot(ExpandConstant('{app}'));
  Hash := Copy(GetSHA256OfString(Lowercase(Selected)), 1, 20);
  ActiveInstallId := '{#ProductId}.' + Hash;
  InstallShortcutSuffix := ' - ' + Copy(ExtractFileName(Selected), 1, 25) + ' [' + Copy(Hash, 1, 12) + ']';
  if not RegKeyExists(InstallationRegistryRoot, UninstallKey + ActiveInstallId + '_is1') and
     RegistrationMatchesTarget(UninstallKey + '{#ProductId}_is1') then begin
    ActiveInstallId := '{#ProductId}';
    InstallShortcutSuffix := '';
  end;
  #ifdef TestMode
  InstallShortcutSuffix := '';
  #endif

  { There is one system association per file type. Preserve a different live
    patch's shared association and use independent shortcuts for this install. }
  SharedAssociationAvailable := RegGetSubkeyNames(InstallationRegistryRoot, UninstallKey, Keys);
  if not SharedAssociationAvailable then begin
    SharedAssociationAvailable := not RegKeyExists(InstallationRegistryRoot, UninstallKey);
    Exit;
  end;
  ProductPrefix := Lowercase('{#ProductId}');
  for I := 0 to GetArrayLength(Keys) - 1 do begin
    Candidate := Lowercase(Keys[I]);
    if (Candidate = ProductPrefix + '_is1') or (Pos(ProductPrefix + '.', Candidate) = 1) then
      if RegQueryStringValue(InstallationRegistryRoot, UninstallKey + Keys[I], 'InstallLocation', Previous) and
         (CompareText(RemoveBackslashUnlessRoot(Previous), Selected) <> 0) and
         FileExists(AddBackslash(Previous) + 'ChineseLauncher\.inno\install-state.ini') then begin
        SharedAssociationAvailable := False;
        Exit;
      end;
  end;
end;
