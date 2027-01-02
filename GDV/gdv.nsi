Unicode true
!include "MUI2.nsh"
Name "GDV"
OutFile "GDV-Instalador.exe"
InstallDir "$LOCALAPPDATA\Programs\GDV"
RequestExecutionLevel user
!define MUI_ICON "gdv.ico"
!define MUI_UNICON "gdv.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\GDV.exe"
!define UN "Software\Microsoft\Windows\CurrentVersion\Uninstall\GDV"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "PortugueseBR"
Section
  SetOutPath "$INSTDIR"
  ; fecha o GDV aberto antes de substituir os arquivos
  ; na atualizacao automatica, da tempo do GDV fechar sozinho
  IfSilent 0 +2
  Sleep 2000
  nsExec::Exec 'taskkill /F /IM GDV.exe'
  Sleep 800
  Delete "$INSTDIR\ffmpeg.exe"
  Delete "$INSTDIR\FFmpeg-LICENCA.txt"
  File "GDV.exe"
  File "WebView2Loader.dll"
  File "Microsoft.Web.WebView2.WinForms.dll"
  File "Microsoft.Web.WebView2.Core.dll"
  File "Rajdhani-Bold.ttf"
  File "Orbitron.ttf"
  File "OFL.txt"
  File "guitar.wav"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateShortcut "$DESKTOP\GDV.lnk" "$INSTDIR\GDV.exe"
  CreateShortcut "$SMPROGRAMS\GDV.lnk" "$INSTDIR\GDV.exe"
  WriteRegStr HKCU "${UN}" "DisplayName" "GDV"
  WriteRegStr HKCU "${UN}" "DisplayVersion" "6.9.3"
  WriteRegStr HKCU "${UN}" "Publisher" "Taisonpk"
  WriteRegStr HKCU "${UN}" "DisplayIcon" "$INSTDIR\GDV.exe"
  WriteRegStr HKCU "${UN}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
SectionEnd
Function .onInstSuccess
  ; atualizacao silenciosa: abre o GDV de novo
  IfSilent 0 +2
  Exec '"$INSTDIR\GDV.exe"'
FunctionEnd
Section "Uninstall"
  Delete "$INSTDIR\GDV.exe"
  Delete "$INSTDIR\WebView2Loader.dll"
  Delete "$INSTDIR\Microsoft.Web.WebView2.WinForms.dll"
  Delete "$INSTDIR\Microsoft.Web.WebView2.Core.dll"
  Delete "$INSTDIR\ffmpeg.exe"
  Delete "$INSTDIR\FFmpeg-LICENCA.txt"
  Delete "$INSTDIR\Rajdhani-Bold.ttf"
  Delete "$INSTDIR\Orbitron.ttf"
  Delete "$INSTDIR\OFL.txt"
  Delete "$INSTDIR\guitar.wav"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\GDV.lnk"
  Delete "$SMPROGRAMS\GDV.lnk"
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "GDV"
  DeleteRegKey HKCU "${UN}"
SectionEnd
