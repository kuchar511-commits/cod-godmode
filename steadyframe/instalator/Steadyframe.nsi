; Steadyframe – instalator (bez uprawnień administratora). Budowa: makensis Steadyframe.nsi -> out\Steadyframe_Setup.exe
; Pliki programu: folder „program” obok (wynik buduj.ps1 -Wydanie). Dane: folder COD Godmode 2.0, gdy jest zainstalowany; inaczej $INSTDIR\dane.
; Parametry: /S cicho · /D=folder · /DANE=folder danych · /DOLACZ=folder z danymi do dołączenia · /BEZSKROTOW (próba: bez skrótów, wpisów i uruchamiania)
Unicode true
ManifestDPIAware true
SetCompressor /SOLID lzma
RequestExecutionLevel user
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "FileFunc.nsh"

!define APP    "Steadyframe"
!ifndef PROBNY   ; -DPROBNY: ten sam instalator pod innymi nazwami – próba na komputerze, na którym Steadyframe już działa
  !define KLUCZ    "Steadyframe"
  !define KLUCZ2   "COD_Godmode"
  !define LOKALNE  "$LOCALAPPDATA\COD_Godmode"
  !define ARG      ""
!else
  !define KLUCZ    "SfProba"
  !define KLUCZ2   "SfProba20"
  !define LOKALNE  "$LOCALAPPDATA\SfProba20"
  !define ARG      "--nazwa SfProba"
!endif
!ifndef VER
  !define VER  "2.7.4"
!endif
!ifndef VERFULL
  !define VERFULL "2.7.4.0"
!endif
!searchparse "${VERFULL}" "" VER1 "." VER2 "." VER3 "."
!define UNKEY  "Software\Microsoft\Windows\CurrentVersion\Uninstall\${KLUCZ}"
!define UNKEY2 "Software\Microsoft\Windows\CurrentVersion\Uninstall\${KLUCZ2}"
!define SKR    "03_Skrypty_i_narzedzia"
!define PS     "$SYSDIR\WindowsPowerShell\v1.0\powershell.exe"
!define ZEGAR  "${KLUCZ} - ikona przy zegarze.lnk"
!define P      "program\"
!ifndef CZEKAJ
  !define CZEKAJ 120   ; tyle sekund nowa wersja ma na poprawny start po cichej aktualizacji
!endif

Var DANE
Var DOLACZ
Var PROBA   ; "1" = /BEZSKROTOW
Var NOWY    ; "1" = pierwsza instalacja Steadyframe na tym koncie
Var Z20
Var POPRZ   ; wersja sprzed cichej aktualizacji; jej pliki czekają w „poprzednia”
Var MIAL20  ; "1" = był COD Godmode 2.0

Name "${APP}"
!ifndef WYJSCIE
  !define WYJSCIE "out\Steadyframe_Setup.exe"
!endif
OutFile "${WYJSCIE}"
BrandingText "${APP} ${VER} · github.com/kuchar511-commits/cod-godmode"
InstallDir "$LOCALAPPDATA\Programs\${KLUCZ}"
InstallDirRegKey HKCU "Software\${KLUCZ}" "InstallDir"
ShowInstDetails show
ShowUninstDetails show
VIProductVersion "${VERFULL}"
VIAddVersionKey /LANG=0 "ProductName" "${APP}"
VIAddVersionKey /LANG=0 "ProductVersion" "${VER}"
VIAddVersionKey /LANG=0 "FileVersion" "${VER}"
VIAddVersionKey /LANG=0 "FileDescription" "${APP} – setup"
VIAddVersionKey /LANG=0 "CompanyName" "Marcin"
VIAddVersionKey /LANG=0 "LegalCopyright" "Marcin · MIT"

!define MUI_ICON   "${__FILEDIR__}\gfx\steadyframe.ico"
!define MUI_UNICON "${__FILEDIR__}\gfx\steadyframe.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP   "${__FILEDIR__}\gfx\wizard.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "${__FILEDIR__}\gfx\wizard.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP   "${__FILEDIR__}\gfx\header.bmp"
!define MUI_HEADERIMAGE_UNBITMAP "${__FILEDIR__}\gfx\header.bmp"
!define MUI_ABORTWARNING
!define MUI_COMPONENTSPAGE_SMALLDESC
!define MUI_LANGDLL_REGISTRY_ROOT "HKCU"
!define MUI_LANGDLL_REGISTRY_KEY "Software\${KLUCZ}"
!define MUI_LANGDLL_REGISTRY_VALUENAME "InstallerLanguage"
!define MUI_LANGDLL_WINDOWTITLE "${APP} ${VER}"
!define MUI_LANGDLL_INFO "Wybierz język / Choose language"
!define MUI_WELCOMEPAGE_TITLE "${APP} ${VER}"
!define MUI_WELCOMEPAGE_TEXT "$(T_Powitanie)"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_TITLE "$(T_KoniecTytul)"
!define MUI_FINISHPAGE_TEXT "$(T_KoniecTekst)"
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "$(T_Uruchom)"
!define MUI_FINISHPAGE_RUN_FUNCTION Uruchom
!define MUI_FINISHPAGE_SHOWREADME "$INSTDIR\README.txt"
!define MUI_FINISHPAGE_SHOWREADME_TEXT "$(T_Instrukcja)"
!define MUI_FINISHPAGE_SHOWREADME_NOTCHECKED
!define MUI_FINISHPAGE_NOREBOOTSUPPORT
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Polish"
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_RESERVEFILE_LANGDLL

LangString T_Powitanie ${LANG_POLISH} "Tryb gry, pomiary i raport dla Call of Duty (Steam, Battle.net, aplikacja Xbox).$\r$\n$\r$\n• przed grą sprawdza komputer i ustawienia, na czas gry wycisza tło, po grze wszystko przywraca$\r$\n• mierzy klatki, przycięcia, opóźnienie, łącze i temperatury bez ingerencji w grę$\r$\n• Autopilot sprawdza na Twoich meczach, które ustawienie naprawdę pomaga$\r$\n$\r$\nMasz COD Godmode? Steadyframe go zastąpi. Historia, ustawienia i wzorzec zostają, a przed zmianą powstaje kopia."
LangString T_Powitanie ${LANG_ENGLISH} "Game mode, measurements and reports for Call of Duty (Steam, Battle.net, Xbox app).$\r$\n$\r$\n• checks the PC and settings before the game, quiets the background while you play, restores everything after$\r$\n• measures frames, stutters, latency, network and temperatures without touching the game$\r$\n• Autopilot tests on your own matches which setting really helps$\r$\n$\r$\nUsing COD Godmode? Steadyframe replaces it. Your history, settings and template stay, and a backup is made first."
LangString T_KoniecTytul ${LANG_POLISH} "Steadyframe gotowy"
LangString T_KoniecTytul ${LANG_ENGLISH} "Steadyframe is ready"
LangString T_KoniecTekst ${LANG_POLISH} "Ikona Steadyframe jest przy zegarze: klik – gotowość do gry, dwuklik – główne okno, prawy przycisk – menu.$\r$\n$\r$\nPierwszy raz? Ustaw grafikę w grze, zamknij grę i w Ustawieniach zapisz jej ustawienia jako wzorzec."
LangString T_KoniecTekst ${LANG_ENGLISH} "The Steadyframe icon is next to the clock: click for readiness, double-click for the main window, right-click for the menu.$\r$\n$\r$\nFirst time? Set the graphics in the game, close it and save its settings as the template in Settings."
LangString T_Uruchom ${LANG_POLISH} "Uruchom Steadyframe"
LangString T_Uruchom ${LANG_ENGLISH} "Start Steadyframe"
LangString T_Instrukcja ${LANG_POLISH} "Pokaż instrukcję"
LangString T_Instrukcja ${LANG_ENGLISH} "Show the guide"
LangString S_Program ${LANG_POLISH} "Steadyframe (wymagane)"
LangString S_Program ${LANG_ENGLISH} "Steadyframe (required)"
LangString S_Skroty ${LANG_POLISH} "Skróty: menu Start i pulpit"
LangString S_Skroty ${LANG_ENGLISH} "Shortcuts: Start menu and desktop"
LangString S_Zegar ${LANG_POLISH} "Start razem z Windows"
LangString S_Zegar ${LANG_ENGLISH} "Start with Windows"
LangString S_Upr ${LANG_POLISH} "Uprawnienia do pomiaru klatek"
LangString S_Upr ${LANG_ENGLISH} "Permission for frame measurement"
LangString D_Program ${LANG_POLISH} "Program przy zegarze, raport, PresentMon (Intel, MIT) i grpcurl (MIT)."
LangString D_Program ${LANG_ENGLISH} "Tray program, report, PresentMon (Intel, MIT) and grpcurl (MIT)."
LangString D_Skroty ${LANG_POLISH} "„Steadyframe - Graj” na pulpicie, w menu Start także główne okno i instrukcja."
LangString D_Skroty ${LANG_ENGLISH} "“Steadyframe - Play” on the desktop; the Start menu also has the main window and the guide."
LangString D_Zegar ${LANG_POLISH} "Ikona przy zegarze od startu Windows. Zmienisz to w Ustawieniach."
LangString D_Zegar ${LANG_ENGLISH} "Tray icon from Windows startup. You can change it in Settings."
LangString D_Upr ${LANG_POLISH} "Konto w grupie „Performance Log Users” – bez tego Windows nie pozwoli zmierzyć klatek. Jedna zgoda administratora."
LangString D_Upr ${LANG_ENGLISH} "Adds the account to Performance Log Users – Windows needs it to measure frames. One administrator prompt."
LangString L_Graj ${LANG_POLISH} "${KLUCZ} - Graj"
LangString L_Graj ${LANG_ENGLISH} "${KLUCZ} - Play"
LangString L_Instr ${LANG_POLISH} "Instrukcja"
LangString L_Instr ${LANG_ENGLISH} "Guide"
LangString L_Odinst ${LANG_POLISH} "Odinstaluj Steadyframe"
LangString L_Odinst ${LANG_ENGLISH} "Uninstall Steadyframe"
LangString B_Gra ${LANG_POLISH} "Call of Duty działa. Zamknij grę i uruchom instalator jeszcze raz."
LangString B_Gra ${LANG_ENGLISH} "Call of Duty is running. Close the game and run the installer again."
LangString B_Zamk ${LANG_POLISH} "Steadyframe nie zamknął się. Zamknij go z menu ikony przy zegarze i spróbuj jeszcze raz."
LangString B_Zamk ${LANG_ENGLISH} "Steadyframe did not close. Close it from the tray icon menu and try again."
LangString B_Przen ${LANG_POLISH} "Nie udało się dokończyć przejścia z COD Godmode. Dane są bezpieczne; szczegóły w dzienniku Steadyframe.log."
LangString B_Przen ${LANG_ENGLISH} "The switch from COD Godmode could not be finished. Your data is safe; details are in Steadyframe.log."
LangString I_20 ${LANG_POLISH} "COD Godmode: kopia danych, skrypty 2.0 do kopii zapasowych…"
LangString I_20 ${LANG_ENGLISH} "COD Godmode: data backup, moving 2.0 scripts to backups…"
LangString I_Dane ${LANG_POLISH} "Folder danych: "
LangString I_Dane ${LANG_ENGLISH} "Data folder: "
LangString I_Klatki0 ${LANG_POLISH} "Pomiar klatek: konto ma uprawnienia."
LangString I_Klatki0 ${LANG_ENGLISH} "Frame measurement: the account has the permission."
LangString I_Klatki2 ${LANG_POLISH} "Pomiar klatek: gotowe – wyloguj się i zaloguj ponownie."
LangString I_Klatki2 ${LANG_ENGLISH} "Frame measurement: done – sign out and sign in again."
LangString I_Klatki1 ${LANG_POLISH} "Pomiar klatek: brak zgody administratora – klatki nie będą mierzone, reszta działa."
LangString I_Klatki1 ${LANG_ENGLISH} "Frame measurement: no administrator consent – frames will not be measured, the rest works."
LangString M_UsunDane ${LANG_POLISH} "Usunąć też historię sesji, pomiary, raport i wzorzec ustawień?$\r$\n$\r$\nNie – zostaną w:$\r$\n$INSTDIR\dane"
LangString M_UsunDane ${LANG_ENGLISH} "Also delete session history, measurements, the report and the settings template?$\r$\n$\r$\nNo – they stay in:$\r$\n$INSTDIR\dane"
Caption "${APP} ${VER}"

!macro PlikiProgramu
  File "${P}Steadyframe.exe"
  File "${P}Steadyframe.Core.dll"
  File "${P}Steadyframe.Okna.dll"
!macroend
!macro Przerwij TEKST KOD
  IfSilent +2
    MessageBox MB_OK|MB_ICONEXCLAMATION "${TEKST}"
  DetailPrint "${TEKST}"
  SetErrorLevel ${KOD}
  Abort
!macroend
; nowa wersja po starcie zapisuje „uruchomiona.txt”; gdy jej nie ma, wracają pliki poprzedniej
!macro PilnujStartu
  ${If} $POPRZ != ""
    StrCpy $0 0
    ${DoWhile} $0 < ${CZEKAJ}
      ${If} ${FileExists} "${LOKALNE}\uruchomiona.txt"
        ${Break}
      ${EndIf}
      Sleep 1000
      IntOp $0 $0 + 1
    ${Loop}
    ${IfNot} ${FileExists} "${LOKALNE}\uruchomiona.txt"
      ExecWait '"$INSTDIR\poprzednia\Steadyframe.exe" --zamknij ${ARG} --lokalne "${LOKALNE}"' $1
      ${If} $1 == 1   ; zawieszona nowa wersja: tylko proces z folderu programu
        nsExec::Exec `"${PS}" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "Get-Process Steadyframe -ErrorAction SilentlyContinue | Where-Object { $$_.Path -eq '$INSTDIR\Steadyframe.exe' } | Stop-Process -Force"`
        Pop $2
        Sleep 1000
      ${EndIf}
      ${If} $1 != 2   ; przy działającej grze nic nie jest ruszane
        CopyFiles /SILENT "$INSTDIR\poprzednia\*.*" "$INSTDIR"
        WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "$POPRZ"
        CreateDirectory "${LOKALNE}"
        FileOpen $2 "${LOKALNE}\wycofana.txt" w
        FileWrite $2 "${VER1}.${VER2}.${VER3}"
        FileClose $2
        Call Uruchom
      ${EndIf}
    ${EndIf}
    RMDir /r "$INSTDIR\poprzednia"
  ${EndIf}
!macroend
; ikona przy zegarze 2.0 to PowerShell ze skryptem Zasobnik_COD – zamykany jest tylko on
!macro Zamknij20
  nsExec::Exec `"${PS}" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "Get-CimInstance Win32_Process -Filter 'Name=''powershell.exe''' | Where-Object { $$_.CommandLine -match 'Zasobnik_COD' } | ForEach-Object { Stop-Process -Id $$_.ProcessId -Force }"`
  Pop $0
!macroend

Section "$(S_Program)" SecProgram
  SectionIn RO
  SetOverwrite on
  InitPluginsDir
  SetOutPath "$PLUGINSDIR\sf"
  !insertmacro PlikiProgramu
  ${If} $PROBA != "1"
    ExecWait '"$PLUGINSDIR\sf\Steadyframe.exe" --zamknij ${ARG} --lokalne "${LOKALNE}"' $0
    ${If} $0 == 2
      !insertmacro Przerwij "$(B_Gra)" 2
    ${ElseIf} $0 != 0
      !insertmacro Przerwij "$(B_Zamk)" 3
    ${EndIf}
    ${If} $MIAL20 == "1"
      !insertmacro Zamknij20
    ${EndIf}
  ${EndIf}

  ${If} $DANE == ""
    StrCpy $DANE "$INSTDIR\dane"
  ${EndIf}
  StrCpy $POPRZ ""
  ${If} ${Silent}
  ${AndIf} $PROBA != "1"
  ${AndIf} $NOWY == "0"
  ${AndIf} ${FileExists} "$INSTDIR\Steadyframe.exe"
    ReadRegStr $POPRZ HKCU "${UNKEY}" "DisplayVersion"
    RMDir /r "$INSTDIR\poprzednia"
    CreateDirectory "$INSTDIR\poprzednia"
    ClearErrors
    CopyFiles /SILENT "$INSTDIR\Steadyframe.exe" "$INSTDIR\poprzednia"
    CopyFiles /SILENT "$INSTDIR\Steadyframe.Core.dll" "$INSTDIR\poprzednia"
    CopyFiles /SILENT "$INSTDIR\Steadyframe.Okna.dll" "$INSTDIR\poprzednia"
    ${If} ${Errors}
      StrCpy $POPRZ ""
    ${EndIf}
  ${EndIf}
  SetOutPath "$INSTDIR"
  !insertmacro PlikiProgramu
  File "Pomocnik_COD.ps1"
  File "gfx\steadyframe.ico"
  ${If} $LANGUAGE == ${LANG_ENGLISH}
    File "/oname=README.txt" "docs\README_en.txt"
  ${Else}
    File "docs\README.txt"
  ${EndIf}
  File "docs\LICENSE.txt"
  File "docs\THIRD_PARTY.txt"
  SetOutPath "$INSTDIR\PresentMon"
  File "${P}PresentMon-2.6.0-x64.exe"
  SetOutPath "$INSTDIR\Starlink"
  File "${P}grpcurl.exe"
  SetOutPath "$INSTDIR"
  WriteUninstaller "$INSTDIR\Odinstaluj_Steadyframe.exe"
  CreateDirectory "$DANE"
  DetailPrint "$(I_Dane)$DANE"

  ${If} $PROBA != "1"
    WriteRegStr HKCU "Software\${KLUCZ}" "InstallDir" "$INSTDIR"
    WriteRegStr HKCU "Software\${KLUCZ}" "Dane" "$DANE"
    ${If} $LANGUAGE == ${LANG_ENGLISH}
      WriteRegStr HKCU "Software\${KLUCZ}" "Jezyk" "en"
    ${Else}
      WriteRegStr HKCU "Software\${KLUCZ}" "Jezyk" "pl"
    ${EndIf}
    WriteRegStr HKCU "${UNKEY}" "DisplayName" "${APP}"
    WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "${VER}"
    WriteRegStr HKCU "${UNKEY}" "Publisher" "Marcin"
    WriteRegStr HKCU "${UNKEY}" "DisplayIcon" "$INSTDIR\Steadyframe.exe"
    WriteRegStr HKCU "${UNKEY}" "InstallLocation" "$INSTDIR"
    WriteRegStr HKCU "${UNKEY}" "URLInfoAbout" "https://github.com/kuchar511-commits/cod-godmode"
    WriteRegStr HKCU "${UNKEY}" "UninstallString" '"$INSTDIR\Odinstaluj_Steadyframe.exe"'
    WriteRegStr HKCU "${UNKEY}" "QuietUninstallString" '"$INSTDIR\Odinstaluj_Steadyframe.exe" /S'
    WriteRegDWORD HKCU "${UNKEY}" "NoModify" 1
    WriteRegDWORD HKCU "${UNKEY}" "NoRepair" 1
    ${GetSize} "$INSTDIR" "/S=0K /M=*.exe" $0 $1 $2
    WriteRegDWORD HKCU "${UNKEY}" "EstimatedSize" $0
    ${If} $MIAL20 == "1"
    ${OrIf} $DOLACZ != ""
      DetailPrint "$(I_20)"
      ExecWait '"$INSTDIR\Steadyframe.exe" --przenies --katalog "$DANE" ${ARG} --lokalne "${LOKALNE}" --dolacz "$DOLACZ" $Z20' $0
      ${If} $0 != 0
        IfSilent +2
          MessageBox MB_OK|MB_ICONEXCLAMATION "$(B_Przen)"
        DetailPrint "$(B_Przen)"
      ${EndIf}
    ${EndIf}
  ${EndIf}
SectionEnd

Section "$(S_Skroty)" SecSkroty
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  CreateDirectory "$SMPROGRAMS\${KLUCZ}"
  CreateShortCut "$SMPROGRAMS\${KLUCZ}\${APP}.lnk" "$INSTDIR\Steadyframe.exe" "" "$INSTDIR\Steadyframe.exe" 0
  CreateShortCut "$SMPROGRAMS\${KLUCZ}\$(L_Graj).lnk" "$INSTDIR\Steadyframe.exe" "--akcja graj" "$INSTDIR\Steadyframe.exe" 0
  CreateShortCut "$SMPROGRAMS\${KLUCZ}\$(L_Instr).lnk" "$INSTDIR\README.txt"
  CreateShortCut "$SMPROGRAMS\${KLUCZ}\$(L_Odinst).lnk" "$INSTDIR\Odinstaluj_Steadyframe.exe"
  ${If} $NOWY == "1"   ; skrót usunięty z pulpitu nie wraca przy aktualizacji
    CreateShortCut "$DESKTOP\$(L_Graj).lnk" "$INSTDIR\Steadyframe.exe" "--akcja graj" "$INSTDIR\Steadyframe.exe" 0
  ${EndIf}
SectionEnd

Section "$(S_Zegar)" SecZegar
  ${If} $NOWY == "1"   ; przy aktualizacji zostaje to, co wybrane w Ustawieniach
    SetShellVarContext current
    SetOutPath "$INSTDIR"
    CreateShortCut "$SMSTARTUP\${ZEGAR}" "$INSTDIR\Steadyframe.exe" "--cicho" "$INSTDIR\Steadyframe.exe" 0
  ${EndIf}
SectionEnd

Section "$(S_Upr)" SecUpr
  SetOutPath "$PLUGINSDIR"
  File "docs\uprawnienia.ps1"
  nsExec::Exec '"${PS}" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\uprawnienia.ps1" -Sprawdz'
  Pop $0
  ${If} $0 == 1
  ${AndIfNot} ${Silent}
    ReadEnvStr $1 USERDOMAIN
    ReadEnvStr $2 USERNAME
    ClearErrors
    ExecShellWait "runas" "${PS}" '-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File "$PLUGINSDIR\uprawnienia.ps1" -Dodaj -Konto "$1\$2"' SW_HIDE
    nsExec::Exec '"${PS}" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\uprawnienia.ps1" -Sprawdz'
    Pop $0
  ${EndIf}
  ${If} $0 == 0
    DetailPrint "$(I_Klatki0)"
  ${ElseIf} $0 == 2
    DetailPrint "$(I_Klatki2)"
  ${Else}
    DetailPrint "$(I_Klatki1)"
  ${EndIf}
  SetOutPath "$INSTDIR"
SectionEnd

Section "-Koniec"
  ${If} ${Silent}
  ${AndIf} $PROBA != "1"
    Delete "${LOKALNE}\uruchomiona.txt"
    Delete "${LOKALNE}\wycofana.txt"
    Call Uruchom   ; cicha aktualizacja: program wraca sam
    !insertmacro PilnujStartu
  ${EndIf}
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecProgram} "$(D_Program)"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecSkroty}  "$(D_Skroty)"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecZegar}   "$(D_Zegar)"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecUpr}     "$(D_Upr)"
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Function Uruchom
  SetOutPath "$INSTDIR"
!ifndef PROBNY
  Exec '"$WINDIR\explorer.exe" "$INSTDIR\Steadyframe.exe"'   ; przez Eksploratora: program nie jest potomkiem instalatora (aktualizator 2.0 czekałby na jego koniec)
!endif
FunctionEnd

Function .onInit
  ReadRegStr $0 HKCU "Software\${KLUCZ2}" "Jezyk"   ; język z poprzednika (cicha aktualizacja z 2.0)
  ReadRegStr $1 HKCU "Software\${KLUCZ}" "InstallerLanguage"
  ${If} $1 == ""
    ${If} $0 == "en"
      WriteRegStr HKCU "Software\${KLUCZ}" "InstallerLanguage" "${LANG_ENGLISH}"
    ${ElseIf} $0 == "pl"
      WriteRegStr HKCU "Software\${KLUCZ}" "InstallerLanguage" "${LANG_POLISH}"
    ${EndIf}
  ${EndIf}
  !insertmacro MUI_LANGDLL_DISPLAY
  ${GetParameters} $R0
  StrCpy $PROBA "0"
  ClearErrors
  ${GetOptions} $R0 "/BEZSKROTOW" $R1
  ${IfNot} ${Errors}
    StrCpy $PROBA "1"
    !insertmacro UnselectSection ${SecSkroty}
    !insertmacro UnselectSection ${SecZegar}
    !insertmacro UnselectSection ${SecUpr}
  ${EndIf}
  ReadRegStr $R2 HKCU "Software\${KLUCZ}" "InstallDir"
  StrCpy $NOWY "1"
  ${If} $R2 != ""
  ${AndIf} ${FileExists} "$R2\Steadyframe.exe"
    StrCpy $NOWY "0"
  ${EndIf}
  ; 2.0 podaje przy aktualizacji swój folder (/D=…) – Steadyframe ma własny, a stamtąd bierze tylko dane
  ReadRegStr $R5 HKCU "${UNKEY2}" "InstallLocation"
  ${If} ${FileExists} "$INSTDIR\${SKR}\*.*"
    StrCpy $R5 $INSTDIR
    StrCpy $INSTDIR "$LOCALAPPDATA\Programs\${KLUCZ}"
  ${EndIf}
  StrCpy $MIAL20 "0"
  ${If} $R5 != ""
  ${AndIf} ${FileExists} "$R5\${SKR}\*.*"   ; także po przerwanym przejściu, gdy skryptów już nie ma
    StrCpy $MIAL20 "1"
    StrCpy $Z20 "--z20"
  ${EndIf}
  ReadRegStr $DANE HKCU "Software\${KLUCZ}" "Dane"
  ${IfNot} ${FileExists} "$DANE\*.*"
    StrCpy $DANE ""
  ${EndIf}
  StrCpy $R7 ""
  ${If} $MIAL20 == "1"
    ${If} $DANE != "$R5\${SKR}"   ; dane zebrane w folderze programu wracają do właściwego
      StrCpy $R7 $DANE
    ${EndIf}
    StrCpy $DANE "$R5\${SKR}"
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/DANE=" $R1
  ${IfNot} ${Errors}
    StrCpy $DANE $R1
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/DOLACZ=" $DOLACZ
  ${If} ${Errors}
    StrCpy $DOLACZ $R7
  ${EndIf}
FunctionEnd
Function un.onInit
  !insertmacro MUI_UNGETLANGUAGE
FunctionEnd

; ---------- odinstalowanie: tylko własne pliki ----------
Section "Uninstall"
  SetShellVarContext current
  ReadRegStr $R6 HKCU "Software\${KLUCZ}" "InstallDir"
  ${If} $R6 == $INSTDIR
    ExecWait '"$INSTDIR\Steadyframe.exe" --zamknij ${ARG} --lokalne "${LOKALNE}"' $0
    ${If} $0 != 0
      !insertmacro Przerwij "$(B_Zamk)" 3
    ${EndIf}
    ExecWait '"$INSTDIR\Steadyframe.exe" --odinstaluj ${ARG} --lokalne "${LOKALNE}"' $0
    Delete "$DESKTOP\${KLUCZ} - Graj.lnk"
    Delete "$DESKTOP\${KLUCZ} - Play.lnk"
    Delete "$SMSTARTUP\${ZEGAR}"
    Delete "$SMPROGRAMS\${KLUCZ}\*.lnk"
    RMDir  "$SMPROGRAMS\${KLUCZ}"
    DeleteRegKey HKCU "${UNKEY}"
    ReadRegStr $R7 HKCU "Software\${KLUCZ}" "Dane"
    DeleteRegKey HKCU "Software\${KLUCZ}"
    ${If} $R7 != ""
    ${AndIf} $R7 != "$INSTDIR\dane"   ; ponowna instalacja ma znaleźć tę samą historię
      WriteRegStr HKCU "Software\${KLUCZ}" "Dane" $R7
    ${EndIf}
  ${EndIf}
  RMDir /r "$INSTDIR\poprzednia"
  Delete "$INSTDIR\Steadyframe.exe"
  Delete "$INSTDIR\Steadyframe.Core.dll"
  Delete "$INSTDIR\Steadyframe.Okna.dll"
  Delete "$INSTDIR\Pomocnik_COD.ps1"
  Delete "$INSTDIR\steadyframe.ico"
  Delete "$INSTDIR\README.txt"
  Delete "$INSTDIR\LICENSE.txt"
  Delete "$INSTDIR\THIRD_PARTY.txt"
  Delete "$INSTDIR\PresentMon\PresentMon-2.6.0-x64.exe"
  RMDir  "$INSTDIR\PresentMon"
  Delete "$INSTDIR\Starlink\grpcurl.exe"
  RMDir  "$INSTDIR\Starlink"
  ${If} ${FileExists} "$INSTDIR\dane\historia_sesji.csv"
    MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 "$(M_UsunDane)" /SD IDNO IDNO zostaw
      RMDir /r "$INSTDIR\dane"
      RMDir /r "$INSTDIR\07_Call_of_Duty_MW4"
    zostaw:
  ${EndIf}
  RMDir "$INSTDIR\dane"
  Delete "$INSTDIR\Odinstaluj_Steadyframe.exe"
  RMDir "$INSTDIR"
SectionEnd
