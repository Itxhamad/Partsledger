; PartsLedger installer - asks for a password before installing.
; To change the password, edit the value in PwPageLeave below, then run build-installer.bat again.
; Note: the password is stored inside the installer, so this stops casual installs only.
!ifndef BUILD_UNINSTALLER
  !include nsDialogs.nsh
  !include LogicLib.nsh

  Var PwDialog
  Var PwInput
  Var PwTries

  !macro customWelcomePage
    Page custom PwPageShow PwPageLeave
    !insertmacro MUI_PAGE_WELCOME
  !macroend

  Function PwPageShow
    nsDialogs::Create 1018
    Pop $PwDialog
    ${If} $PwDialog == error
      Abort
    ${EndIf}
    ${NSD_CreateLabel} 0 10u 100% 24u "Please enter the installation password to continue."
    Pop $0
    ${NSD_CreatePassword} 0 42u 100% 14u ""
    Pop $PwInput
    nsDialogs::Show
  FunctionEnd

  Function PwPageLeave
    ${NSD_GetText} $PwInput $0
    ${If} $0 == "046177"
      Return
    ${EndIf}
    IntOp $PwTries $PwTries + 1
    ${If} $PwTries >= 3
      MessageBox MB_ICONSTOP|MB_OK "Wrong password. Setup will now close."
      Quit
    ${EndIf}
    MessageBox MB_ICONEXCLAMATION|MB_OK "Wrong password. Please try again."
    Abort
  FunctionEnd
!endif
