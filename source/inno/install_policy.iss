{ Vendored common installer policy; see INSTALLER_POLICY.md. }
var
  InstallWarnings: String;
  AssociationReady: Boolean;
  LegacyReady: Boolean;

procedure AddInstallWarning(Detail: String);
begin
  if Detail = '' then Exit;
  Log('Optional operation warning: ' + Detail);
  if Pos(Detail, InstallWarnings) = 0 then begin
    if InstallWarnings <> '' then InstallWarnings := InstallWarnings + #13#10;
    InstallWarnings := InstallWarnings + Detail;
  end;
end;

procedure FinishInstallPolicy;
var Summary: String;
begin
  { Persist for suite aggregation and support, without changing core success. }
  Summary := InstallWarnings;
  StringChangeEx(Summary, #13#10, ' | ', True);
  if not SetIniString('Install', 'Warnings', Summary, StateFile) then
    AddInstallWarning('无法保存附加功能警告，请保留安装日志。');
end;

<event('CurPageChanged')>
procedure InstallPolicyPageChanged(CurPageID: Integer);
begin
  if CurPageID <> wpFinished then Exit;
  if InstallWarnings <> '' then begin
    WizardForm.FinishedHeadingLabel.Caption := '安装成功，部分附加功能未完成';
    WizardForm.FinishedLabel.Caption := WizardForm.FinishedLabel.Caption + #13#10#13#10 +
      InstallWarnings + #13#10 + '可使用中文快捷方式启动；详情请查看安装日志。';
  end;
end;

function ForceInstallRequested: Boolean;
var I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
    if CompareText(ParamStr(I), '/FORCEINSTALL') = 0 then Result := True;
end;

function EnsureInstallReady(Directory: String): String;
var ForceAttempted: Boolean; State, Answer: Integer; Message, Locked: String; Stopped: Cardinal;
begin
  ForceAttempted := False;
  Result := '';
  repeat
    Result := '';
    SetLength(Message, 1024);
    if not CheckTargetEx(Directory, True, False, Message, 1024) then begin
      Result := BufferText(Message);
      Exit;
    end;
    Locked := '';
    Result := CheckManagedList(Directory, PayloadNames, Locked);
    if Result <> '' then Exit;
    if Locked = '' then Exit;
    Result := '有待替换的汉化文件正在使用：' + Locked + #13#10 +
      '请保存工程并关闭占用程序，然后重试。';
    State := QueryInstallProcesses(Directory);
    Log('Process detection after confirmed file conflict: ' + IntToStr(State));
    if State <> 1 then begin
      if WizardSilent then Exit;
      if SuppressibleMsgBox(Result, mbError, MB_RETRYCANCEL, IDCANCEL) = IDRETRY then Continue;
      Exit;
    end;
    Answer := IDCANCEL;
    if ForceInstallRequested and not ForceAttempted then Answer := IDYES
    else if not WizardSilent then
      Answer := SuppressibleMsgBox('待替换文件正在使用：' + Locked + #13#10#13#10 +
        '强制关闭会丢失未保存的工程，请先保存。' + #13#10 +
        '是：强制关闭并继续；否：重新检测；取消：返回安装向导。',
        mbConfirmation, MB_YESNOCANCEL or MB_DEFBUTTON2, IDCANCEL);
    if Answer = IDNO then Continue;
    if Answer <> IDYES then begin
      Exit;
    end;
    ForceAttempted := True;
    Stopped := 0;
    SetLength(Message, 1024);
    if not StopInstallProcesses(Directory, Stopped, Message, 1024) then begin
      Result := BufferText(Message);
      if WizardSilent then Exit;
      if SuppressibleMsgBox(Result, mbError, MB_RETRYCANCEL, IDCANCEL) = IDRETRY then Continue;
      Exit;
    end;
    Log('Explicit force-close consent; target processes stopped: ' + IntToStr(Stopped));
    { Recheck actual file access after explicit process closure. }
  until False;
end;

procedure RequireInstallReady(Directory: String);
var Detail: String;
begin
  Detail := EnsureInstallReady(Directory);
  if Detail <> '' then RaiseException(Detail);
end;
