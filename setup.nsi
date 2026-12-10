Unicode true
!include "MUI2.nsh"
!include "x64.nsh"

Name "Helix 0.11.0"
OutFile "dist/Helix-Setup-0.11.0-x64.exe"
InstallDir "$PROGRAMFILES64\Helix"
InstallDirRegKey HKLM "Software\Helix" "InstallDir"
RequestExecutionLevel admin
SetCompressor /SOLID lzma

!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\helix.exe"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "Helix runtime" SEC_MAIN
  SetRegView 64
  SetShellVarContext all
  SetOutPath "$INSTDIR"
  File "dist\helix.exe"
  File "dist\helix-core.exe"
  File "README.md"
  File "GUIDE.md"
  File "AI_INSTRUCTIONS.md"
  File "CHANGELOG.md"
  File "LICENSE"
  SetOutPath "$INSTDIR\docs"
  File "docs\GGUF.md"
  File "docs\BUILDING.md"
  SetOutPath "$INSTDIR\examples"
  File /r "examples\*.hlx"
  File "examples\*.py"

  WriteRegStr HKLM "Software\Helix" "InstallDir" "$INSTDIR"
  WriteRegStr HKCR ".hlx" "" "HelixSourceFile"
  WriteRegStr HKCR "HelixSourceFile" "" "Helix source file"
  WriteRegStr HKCR "HelixSourceFile\DefaultIcon" "" "$INSTDIR\helix.exe,0"
  WriteRegStr HKCR "HelixSourceFile\shell\open\command" "" '"$INSTDIR\helix.exe" "%1"'

  CreateDirectory "$SMPROGRAMS\Helix"
  CreateShortcut "$SMPROGRAMS\Helix\Helix.lnk" "$INSTDIR\helix.exe"
  CreateShortcut "$SMPROGRAMS\Helix\Uninstall Helix.lnk" "$INSTDIR\Uninstall.exe"

  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Helix" "DisplayName" "Helix 0.11.0"
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Helix" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Helix" "InstallLocation" "$INSTDIR"
  WriteRegDWORD HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Helix" "NoModify" 1
  WriteRegDWORD HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Helix" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetRegView 64
  SetShellVarContext all
  DeleteRegKey HKCR ".hlx"
  DeleteRegKey HKCR "HelixSourceFile"
  DeleteRegKey HKLM "Software\Helix"
  DeleteRegKey HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Helix"
  Delete "$SMPROGRAMS\Helix\Helix.lnk"
  Delete "$SMPROGRAMS\Helix\Uninstall Helix.lnk"
  RMDir "$SMPROGRAMS\Helix"
  RMDir /r "$INSTDIR"
SectionEnd
