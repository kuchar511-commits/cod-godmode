; COD Godmode (do 1.6.7: COD_goodmode) – instalator nakładki i trackera trybu gry Call of Duty
; Autor: claude-opus-5-5 dla Marcina, 8.11.2026 (v1.0), 29.11.2026 (v1.7.0: nowa nazwa, ikona przy zegarze od startu Windows)
; Budowa:  makensis COD_Godmode.nsi            -> out/COD_Godmode_Setup.exe        (czysty, dla znajomych)
;          makensis -DPELNY COD_Godmode.nsi    -> out/COD_Godmode_Setup_pelny.exe  (+ dane Marcina, na nowy PC)
; Aktualizacja z COD_goodmode: stary wpis w Aplikacjach, skróty i deinstalator są usuwane, dane zostają.
; Test bez skrótów:  Setup.exe /S /BEZSKROTOW /D=C:\folder

Unicode true
ManifestDPIAware true
SetCompressor /SOLID lzma
RequestExecutionLevel user

!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "FileFunc.nsh"
!include "x64.nsh"

Var GLOWNA   ; "1" = ta instalacja jest główną (wpis w Aplikacjach + skróty); "0" = druga kopia w innym folderze (np. test)

!define APP      "COD Godmode"
!define APPID    "COD_Godmode"
!define OLDAPP   "COD_goodmode"
!define VER      "2.0.0"
!define VERFULL  "2.0.0.0"
!define SRC      "..\src\program\03_Skrypty_i_narzedzia"
!define DANE     "..\src\dane"
!define UNKEY    "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}"
!define OLDUNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${OLDAPP}"
!define GRAJLNK  "COD Godmode - Graj.lnk"
!define ZEGARLNK "COD Godmode - ikona przy zegarze.lnk"
!define SKR      "03_Skrypty_i_narzedzia"
!define COD      "07_Call_of_Duty_MW4"
!define PS       "$SYSDIR\WindowsPowerShell\v1.0\powershell.exe"

!ifdef PELNY
  !define WARIANT "pełny"
  OutFile "out\COD_Godmode_Setup_pelny.exe"
!else
  !define WARIANT "standard"
  OutFile "out\COD_Godmode_Setup.exe"
!endif

Name "${APP}"
BrandingText "${APP} ${VER} · github.com/kuchar511-commits/cod-godmode"
InstallDir "$LOCALAPPDATA\Programs\${APPID}"
InstallDirRegKey HKCU "Software\${APPID}" "InstallDir"
ShowInstDetails show
ShowUninstDetails show

VIProductVersion "${VERFULL}"
VIAddVersionKey /LANG=0 "ProductName" "${APP}"
VIAddVersionKey /LANG=0 "ProductVersion" "${VER}"
VIAddVersionKey /LANG=0 "FileVersion" "${VER}"
VIAddVersionKey /LANG=0 "FileDescription" "${APP} – tryb gry z optymalizacją, nakładka i raport (${WARIANT})"
VIAddVersionKey /LANG=0 "CompanyName" "Marcin"
VIAddVersionKey /LANG=0 "LegalCopyright" "Marcin · PresentMon © Intel (MIT)"

; ---------- wygląd ----------
; v1.18.0: ścieżki plików z ukośnikiem Windows „\” (NSIS 3.13 w GitHub Actions nie znajduje plików ze „/”), grafika MUI ze ścieżką pliku .nsi
!define MUI_ICON   "${__FILEDIR__}\gfx\godmode.ico"
!define MUI_UNICON "${__FILEDIR__}\gfx\godmode.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP   "${__FILEDIR__}\gfx\wizard.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "${__FILEDIR__}\gfx\wizard.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP   "${__FILEDIR__}\gfx\header.bmp"
!define MUI_HEADERIMAGE_UNBITMAP "${__FILEDIR__}\gfx\header.bmp"
!define MUI_ABORTWARNING
!define MUI_COMPONENTSPAGE_SMALLDESC

; v1.16.0: dwa języki (polski / angielski) – wybór na starcie, zapamiętany; cicha instalacja: język Windows
!define MUI_LANGDLL_REGISTRY_ROOT "HKCU"
!define MUI_LANGDLL_REGISTRY_KEY "Software\${APPID}"
!define MUI_LANGDLL_REGISTRY_VALUENAME "InstallerLanguage"
!define MUI_LANGDLL_WINDOWTITLE "${APP} ${VER}"
!define MUI_LANGDLL_INFO "Wybierz język / Choose language"
!define MUI_WELCOMEPAGE_TITLE "${APP} ${VER}"
!ifdef PELNY
  !define MUI_WELCOMEPAGE_TEXT "Tryb gry, który optymalizuje Call of Duty (Steam, Battle.net, aplikacja Xbox).$\r$\n$\r$\nWersja pełna: program + historia sesji, benchmarki, wzorzec ustawień, PLAYBOOK i kopia ustawień Legion Toolkit / Afterburner – do przeniesienia na nowy komputer.$\r$\n$\r$\nIstniejące pliki danych nie zostaną nadpisane."
!else
  !define MUI_WELCOMEPAGE_TEXT "$(T_Powitanie)"
!endif
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_TITLE "$(T_KoniecTytul)"
!define MUI_FINISHPAGE_TEXT "$(T_KoniecTekst)"
!define MUI_FINISHPAGE_SHOWREADME "$INSTDIR\README.txt"
!define MUI_FINISHPAGE_SHOWREADME_TEXT "$(T_PokazInstrukcje)"
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "$(T_UruchomZegar)"
!define MUI_FINISHPAGE_RUN_FUNCTION UruchomZegar
!define MUI_FINISHPAGE_NOREBOOTSUPPORT
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "Polish"
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_RESERVEFILE_LANGDLL

; v1.16.0: teksty w dwóch językach
!ifdef PELNY
  LangString T_Wariant ${LANG_POLISH} "pełny"
  LangString T_Wariant ${LANG_ENGLISH} "full"
!else
  LangString T_Wariant ${LANG_POLISH} "standard"
  LangString T_Wariant ${LANG_ENGLISH} "standard"
!endif
LangString T_Caption ${LANG_POLISH} "${APP} ${VER} – instalator ($(T_Wariant))"
LangString T_Caption ${LANG_ENGLISH} "${APP} ${VER} – setup ($(T_Wariant))"
LangString T_Powitanie ${LANG_POLISH} "Tryb gry, który optymalizuje Call of Duty (Steam, Battle.net, aplikacja Xbox).$\r$\n$\r$\n• przy starcie gry: Tryb własny Legion, zasilanie „Najlepsza wydajność”, ustawienia gry z wzorca, zamknięte programy w tle – po grze wszystko wraca$\r$\n• opcjonalnie (jedna zgoda administratora): pauza Windows Update i indeksowania, Wi-Fi przy kablu, priorytet gry, wykluczenia Defendera$\r$\n• nakładka, klatki, prawdziwe klatki, opóźnienie PC, karta, procesor, łącze$\r$\n• raport sesji z Doradcą; ikona przy zegarze: gotowość, Graj, ustawienia$\r$\n$\r$\nNic nie jest wstrzykiwane do gry."
LangString T_Powitanie ${LANG_ENGLISH} "A game mode that optimises Call of Duty (Steam, Battle.net, Xbox app).$\r$\n$\r$\n• when the game starts: Legion Custom mode, Best performance power mode, game settings from the template, background apps closed – everything returns after the game$\r$\n• optional (one administrator consent): pause Windows Update and indexing, Wi-Fi off on cable, game priority, Defender exclusions$\r$\n• overlay, FPS, real frames, PC latency, GPU, CPU, connection$\r$\n• session report with advisor; tray icon: readiness, Play, settings$\r$\n$\r$\nNothing is injected into the game."
LangString T_KoniecTytul ${LANG_POLISH} "${APP} gotowy"
LangString T_KoniecTytul ${LANG_ENGLISH} "${APP} is ready"
LangString T_KoniecTekst ${LANG_POLISH} "Graj przyciskiem „Graj” pod ikoną COD Godmode przy zegarze albo skrótem „COD Godmode” (pulpit / menu Start).$\r$\n$\r$\nPierwszy raz? Ustaw grafikę w grze, zamknij grę i w Ustawieniach COD Godmode → Ustawienia gry kliknij „Zapisz obecne ustawienia gry jako wzorzec”.$\r$\n$\r$\nJeśli konto zostało dodane do grupy pomiaru klatek – wyloguj się i zaloguj ponownie."
LangString T_KoniecTekst ${LANG_ENGLISH} "Play with the Play button under the COD Godmode tray icon or with the COD Godmode shortcut (desktop / Start menu).$\r$\n$\r$\nFirst time? Set the graphics in the game, close it and in COD Godmode Settings → Game settings click Save current game settings as template.$\r$\n$\r$\nIf your account was added to the frame measurement group, sign out and sign in again."
LangString T_PokazInstrukcje ${LANG_POLISH} "Pokaż instrukcję"
LangString T_PokazInstrukcje ${LANG_ENGLISH} "Show the guide"
LangString T_UruchomZegar ${LANG_POLISH} "Uruchom COD Godmode przy zegarze"
LangString T_UruchomZegar ${LANG_ENGLISH} "Start the COD Godmode tray icon"
LangString S_Program ${LANG_POLISH} "Tryb gry, nakładka i raport (wymagane)"
LangString S_Program ${LANG_ENGLISH} "Game mode, overlay and report (required)"
LangString S_Skroty ${LANG_POLISH} "Skróty: menu Start i pulpit"
LangString S_Skroty ${LANG_ENGLISH} "Shortcuts: Start menu and desktop"
LangString S_Zegar ${LANG_POLISH} "Ikona przy zegarze od startu Windows"
LangString S_Zegar ${LANG_ENGLISH} "Tray icon from Windows startup"
LangString S_Uprawnienia ${LANG_POLISH} "Uprawnienia do pomiaru klatek"
LangString S_Uprawnienia ${LANG_ENGLISH} "Permission for frame measurement"
LangString D_Program ${LANG_POLISH} "Tryb gry z optymalizacją, nakładka, ikona przy zegarze, raport sesji, PresentMon (Intel, MIT), grpcurl (MIT)."
LangString D_Program ${LANG_ENGLISH} "Optimising game mode, overlay, tray icon, session report, PresentMon (Intel, MIT), grpcurl (MIT)."
LangString D_Skroty ${LANG_POLISH} "„COD Godmode” na pulpicie, w menu Start: Graj, ikona przy zegarze, raport, wzorzec, instrukcja."
LangString D_Skroty ${LANG_ENGLISH} "COD Godmode on the desktop; in the Start menu: Play, tray icon, report, template, guide."
LangString D_Zegar ${LANG_POLISH} "Ikona przy zegarze od startu Windows: gotowość, Graj, ustawienia; tryb gry także, gdy grę uruchomisz sam."
LangString D_Zegar ${LANG_ENGLISH} "Tray icon from Windows startup: readiness, Play, settings; game mode also when you start the game yourself."
LangString D_Uprawnienia ${LANG_POLISH} "Konto w grupie „Performance Log Users” – bez tego PresentMon nie zmierzy klatek. Jedna zgoda administratora."
LangString D_Uprawnienia ${LANG_ENGLISH} "Adds the account to Performance Log Users – PresentMon needs it to measure frames. One administrator prompt."
LangString L_Raport ${LANG_POLISH} "Raport sesji"
LangString L_Raport ${LANG_ENGLISH} "Session report"
LangString L_Wzorzec ${LANG_POLISH} "Zapisz moje ustawienia gry jako wzorzec"
LangString L_Wzorzec ${LANG_ENGLISH} "Save my game settings as template"
LangString L_WzorzecOpis ${LANG_POLISH} "Obecne ustawienia gry jako wzorzec kontroli (gra zamknięta)"
LangString L_WzorzecOpis ${LANG_ENGLISH} "Current game settings as the check template (game closed)"
LangString L_Folder ${LANG_POLISH} "Folder COD Godmode"
LangString L_Folder ${LANG_ENGLISH} "COD Godmode folder"
LangString L_Instrukcja ${LANG_POLISH} "Instrukcja"
LangString L_Instrukcja ${LANG_ENGLISH} "Guide"
LangString L_Odinstaluj ${LANG_POLISH} "Odinstaluj COD Godmode"
LangString L_Odinstaluj ${LANG_ENGLISH} "Uninstall COD Godmode"
LangString P_JestJuz ${LANG_POLISH} "${APP} jest już zainstalowany w: $R5 – ta kopia bez wpisu w Aplikacjach i bez skrótów."
LangString P_JestJuz ${LANG_ENGLISH} "${APP} is already installed in: $R5 – this copy has no Apps entry and no shortcuts."
LangString P_SkrotyPominiete ${LANG_POLISH} "Skróty pominięte – należą do głównej instalacji."
LangString P_SkrotyPominiete ${LANG_ENGLISH} "Shortcuts skipped – they belong to the main installation."
LangString P_Klatki0 ${LANG_POLISH} "Pomiar klatek: konto ma już uprawnienia."
LangString P_Klatki0 ${LANG_ENGLISH} "Frame measurement: the account already has the permission."
LangString P_Klatki2 ${LANG_POLISH} "Pomiar klatek: konto już dodane – wyloguj się i zaloguj ponownie."
LangString P_Klatki2 ${LANG_ENGLISH} "Frame measurement: account already added – sign out and sign in again."
LangString P_KlatkiDodaje ${LANG_POLISH} "Pomiar klatek: dodaję konto do grupy Performance Log Users (zgoda administratora)…"
LangString P_KlatkiDodaje ${LANG_ENGLISH} "Frame measurement: adding the account to Performance Log Users (administrator consent)…"
LangString P_KlatkiBrakZgody ${LANG_POLISH} "Pomiar klatek: pominięto (brak zgody administratora). Klatki nie będą mierzone – reszta działa."
LangString P_KlatkiBrakZgody ${LANG_ENGLISH} "Frame measurement: skipped (no administrator consent). Frames will not be measured – everything else works."
LangString P_KlatkiBlad ${LANG_POLISH} "Pomiar klatek: nie udało się dodać konta – szczegóły w README."
LangString P_KlatkiBlad ${LANG_ENGLISH} "Frame measurement: could not add the account – see the guide."
LangString P_KlatkiGotowe ${LANG_POLISH} "Pomiar klatek: gotowe – wyloguj się i zaloguj ponownie."
LangString P_KlatkiGotowe ${LANG_ENGLISH} "Frame measurement: done – sign out and sign in again."
LangString M_UsunDane ${LANG_POLISH} "Usunąć też historię sesji, logi, benchmarki, raport i wzorzec ustawień?$\r$\n$\r$\nNie – zostaną w:$\r$\n$INSTDIR"
LangString M_UsunDane ${LANG_ENGLISH} "Also delete session history, logs, benchmarks, the report and the settings template?$\r$\n$\r$\nNo – they stay in:$\r$\n$INSTDIR"
Caption "$(T_Caption)"

; ---------- sekcje ----------
Section "$(S_Program)" SecProgram
  SectionIn RO
  SetOverwrite on
  Call ZatrzymajZegar                    ; v1.7: działająca ikona przy zegarze (stara wersja skryptu) – zamknięta przed podmianą plików
  Call MigracjaStarej                    ; v1.7: COD_goodmode → COD Godmode (wpis w Aplikacjach, skróty, deinstalator)
  SetOutPath "$INSTDIR"
  File "gfx\godmode.ico"
  !ifdef PELNY
    File "/oname=README.txt" "docs\README_pelny.txt"
  !else
    ${If} $LANGUAGE == ${LANG_ENGLISH}
      File "/oname=README.txt" "docs\README_en.txt"   ; v1.16.0: instrukcja po angielsku
    ${Else}
      File "docs\README.txt"
    ${EndIf}
  !endif
  ${If} $LANGUAGE == ${LANG_ENGLISH}   ; v1.16.0: język programu „auto” = język instalatora
    WriteRegStr HKCU "Software\${APPID}" "Jezyk" "en"
  ${Else}
    WriteRegStr HKCU "Software\${APPID}" "Jezyk" "pl"
  ${EndIf}
  File "docs\PresentMon_LICENSE.txt"
  File "docs\LICENSE.txt"   ; v1.15.0: licencja MIT (wydania publiczne)

  SetOutPath "$INSTDIR\${SKR}"
  File "${SRC}\Graj_COD.ps1"
  File "${SRC}\Graj_COD.bat"
  File "${SRC}\Hud_COD.ps1"
  File "${SRC}\Panel_COD.ps1"
  File "${SRC}\Klatki_COD.ps1"
  File "${SRC}\Statystyki_COD.ps1"
  File "${SRC}\Raport_COD.ps1"
  File "${SRC}\Kontrola_COD.ps1"
  File "${SRC}\Straznik_COD.ps1"
  File "${SRC}\Zapisz_wzorzec_COD.bat"
  File "${SRC}\Okno_COD.ps1"
  File "${SRC}\Autopilot_COD.ps1"
  File "${SRC}\Starlink_COD.ps1"
  File "${SRC}\Zasobnik_COD.ps1"
  File "${SRC}\Jezyk_COD.ps1"   ; v1.16.0: język PL / EN
  File "${SRC}\Pomocnik_COD.ps1"   ; v1.22.0: pomocnik systemowy (instalowany dopiero z Ustawienia → System, za zgodą administratora)
  SetOutPath "$INSTDIR\${SKR}\ikony"
  File "${SRC}\ikony\godmode_spoczynek.ico"
  File "${SRC}\ikony\godmode_sesja.ico"
  File "${SRC}\ikony\godmode_uwaga.ico"
  File "${SRC}\ikony\godmode_brak.ico"
  File "${SRC}\ikony\godmode_spoczynek_jasny.ico"   ; v1.27.1: ikona przy zegarze dla jasnego paska zadań (ciemny obrys)
  File "${SRC}\ikony\godmode_sesja_jasny.ico"
  File "${SRC}\ikony\godmode_uwaga_jasny.ico"
  File "${SRC}\ikony\godmode_brak_jasny.ico"
  File "${SRC}\ikony\godmode_256.png"    ; v1.8: ikona powiadomień Windows i raportu
  File "${SRC}\ikony\godmode_64.png"
  File "${SRC}\ikony\godmode_32.png"
  File "${SRC}\ikony\godmode_nazwa.png"   ; v1.31.0: znak slowny (widzet)
  SetOutPath "$INSTDIR\${SKR}\widzet"   ; v1.21.0: widżet na pulpit (Rainmeter) – skórka kopiowana do Rainmeter z menu ikony
  File "${SRC}\widzet\Status.ini"
  SetOutPath "$INSTDIR\${SKR}\Starlink"
!ifdef NSIS_WIN32_MAKENSIS   ; makensis na Windows (GitHub Actions) – ścieżka z „\”; Linux (kontrola w repo) – z „/”
  File "${SRC}\Starlink\grpcurl.exe"
!else
  File "${SRC}/Starlink/grpcurl.exe"
!endif
  File "${SRC}\Starlink\grpcurl_LICENSE.txt"
  SetOutPath "$INSTDIR\${SKR}"
  SetOutPath "$INSTDIR\${SKR}\PresentMon"
!ifdef NSIS_WIN32_MAKENSIS   ; makensis na Windows (GitHub Actions) – ścieżka z „\”; Linux (kontrola w repo) – z „/”
  File "${SRC}\PresentMon\PresentMon-2.6.0-x64.exe"
!else
  File "${SRC}/PresentMon/PresentMon-2.6.0-x64.exe"
!endif

  CreateDirectory "$INSTDIR\${SKR}\logi_lacza"
  CreateDirectory "$INSTDIR\${COD}\benchmarki"

  WriteUninstaller "$INSTDIR\Odinstaluj_${APPID}.exe"
  ; v1.2: istniejąca, działająca instalacja w innym folderze zostaje główna – druga kopia nie przejmuje wpisu w Aplikacjach ani skrótów
  StrCpy $GLOWNA "1"
  ReadRegStr $R5 HKCU "${UNKEY}" "InstallLocation"
  ${If} $R5 != ""
  ${AndIf} $R5 != $INSTDIR
  ${AndIf} ${FileExists} "$R5\Odinstaluj_${APPID}.exe"
    StrCpy $GLOWNA "0"
  ${EndIf}
  ${If} $GLOWNA == "1"
    WriteRegStr   HKCU "Software\${APPID}" "InstallDir" "$INSTDIR"
    WriteRegStr   HKCU "${UNKEY}" "DisplayName" "${APP}"
    WriteRegStr   HKCU "${UNKEY}" "DisplayVersion" "${VER}"
    WriteRegStr   HKCU "${UNKEY}" "Publisher" "Marcin"
    Call IkonaSkrotow
    WriteRegStr   HKCU "${UNKEY}" "DisplayIcon" "$R7"
    WriteRegStr   HKCU "${UNKEY}" "InstallLocation" "$INSTDIR"
    WriteRegStr   HKCU "${UNKEY}" "UninstallString" '"$INSTDIR\Odinstaluj_${APPID}.exe"'
    WriteRegStr   HKCU "${UNKEY}" "QuietUninstallString" '"$INSTDIR\Odinstaluj_${APPID}.exe" /S'
    ; v1.8: powiadomienia Windows z nazwą i ikoną COD Godmode (AppUserModelId – tylko HKCU, bez uprawnień administratora)
    WriteRegStr   HKCU "Software\Classes\AppUserModelId\COD.Godmode" "DisplayName" "${APP}"
    WriteRegStr   HKCU "Software\Classes\AppUserModelId\COD.Godmode" "IconUri" "$INSTDIR\${SKR}\ikony\godmode_256.png"
    WriteRegDWORD HKCU "Software\Classes\AppUserModelId\COD.Godmode" "ShowInSettings" 1
    WriteRegDWORD HKCU "${UNKEY}" "NoModify" 1
    WriteRegDWORD HKCU "${UNKEY}" "NoRepair" 1
    ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
    WriteRegDWORD HKCU "${UNKEY}" "EstimatedSize" $0
  ${Else}
    DetailPrint "$(P_JestJuz)"
  ${EndIf}
SectionEnd

Section "$(S_Skroty)" SecSkroty
  ${If} $GLOWNA != "1"
    DetailPrint "$(P_SkrotyPominiete)"
    Return
  ${EndIf}
  SetShellVarContext current
  WriteRegStr HKCU "Software\${APPID}" "SkrotyDir" "$INSTDIR"   ; deinstalator usuwa skróty tylko tej instalacji
  Call IkonaSkrotow   ; v1.8: ikona COD Godmode (pocisk)
  SetOutPath "$INSTDIR\${SKR}"          ; folder roboczy skrótów
  ${DisableX64FSRedirection}            ; skróty mają wskazywać 64-bitowy System32 (conhost --headless)
  CreateDirectory "$SMPROGRAMS\${APP}"
  CreateShortCut "$SMPROGRAMS\${APP}\${GRAJLNK}" "$SYSDIR\conhost.exe" '--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$INSTDIR\${SKR}\Graj_COD.ps1"' "$R7" 0 SW_SHOWNORMAL "" "COD Godmode: tryb gry Call of Duty – nakładka, tracker, raport"
  CreateShortCut "$DESKTOP\COD Godmode.lnk" "$SYSDIR\conhost.exe" '--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$INSTDIR\${SKR}\Graj_COD.ps1"' "$R7" 0 SW_SHOWNORMAL "" "COD Godmode: tryb gry Call of Duty – nakładka, tracker, raport"
  CreateShortCut "$SMPROGRAMS\${APP}\${ZEGARLNK}" "$SYSDIR\conhost.exe" '--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$INSTDIR\${SKR}\Zasobnik_COD.ps1"' "$R7" 0 SW_SHOWNORMAL "" "COD Godmode przy zegarze: gotowość do gry, Graj, ustawienia"
  CreateShortCut "$SMPROGRAMS\${APP}\$(L_Raport).lnk" "$SYSDIR\conhost.exe" '--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$INSTDIR\${SKR}\Raport_COD.ps1" -Otworz' "$R7" 0 SW_SHOWNORMAL "" "Raport sesji w przeglądarce"
  CreateShortCut "$SMPROGRAMS\${APP}\$(L_Wzorzec).lnk" "$INSTDIR\${SKR}\Zapisz_wzorzec_COD.bat" "" "$R7" 0 SW_SHOWNORMAL "" "$(L_WzorzecOpis)"
  System::Call 'shell32::SHChangeNotify(i 0x08000000, i 0x1000, p 0, p 0)'   ; v1.31.0: nowa ikona programu od razu w skrotach
  CreateShortCut "$SMPROGRAMS\${APP}\$(L_Folder).lnk" "$INSTDIR"
  CreateShortCut "$SMPROGRAMS\${APP}\$(L_Instrukcja).lnk" "$INSTDIR\README.txt"
  CreateShortCut "$SMPROGRAMS\${APP}\$(L_Odinstaluj).lnk" "$INSTDIR\Odinstaluj_${APPID}.exe" "" "$R7" 0
  ${EnableX64FSRedirection}
SectionEnd

Section "$(S_Zegar)" SecZegar
  ${If} $GLOWNA != "1"
    Return
  ${EndIf}
  SetShellVarContext current
  SetOutPath "$INSTDIR\${SKR}"
  ${DisableX64FSRedirection}
  Call IkonaSkrotow
  CreateShortCut "$SMSTARTUP\${ZEGARLNK}" "$SYSDIR\conhost.exe" '--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$INSTDIR\${SKR}\Zasobnik_COD.ps1" -Autostart' "$R7" 0 SW_SHOWNORMAL "" "COD Godmode przy zegarze: gotowość do gry, Graj, ustawienia"
  ${EnableX64FSRedirection}
SectionEnd

Section "$(S_Uprawnienia)" SecUprawnienia
  InitPluginsDir
  SetOutPath "$PLUGINSDIR"
  File "docs\uprawnienia.ps1"
  nsExec::ExecToLog '"${PS}" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\uprawnienia.ps1" -Sprawdz'
  Pop $0
  ${If} $0 == 0
    DetailPrint "$(P_Klatki0)"
  ${ElseIf} $0 == 2
    DetailPrint "$(P_Klatki2)"
  ${Else}
    ReadEnvStr $1 USERDOMAIN
    ReadEnvStr $2 USERNAME
    DetailPrint "$(P_KlatkiDodaje)"
    ClearErrors
    ExecShellWait "runas" "${PS}" '-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File "$PLUGINSDIR\uprawnienia.ps1" -Dodaj -Konto "$1\$2"' SW_HIDE
    ${If} ${Errors}
      DetailPrint "$(P_KlatkiBrakZgody)"
    ${Else}
      nsExec::ExecToLog '"${PS}" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\uprawnienia.ps1" -Sprawdz'
      Pop $0
      ${If} $0 == 1
        DetailPrint "$(P_KlatkiBlad)"
      ${Else}
        DetailPrint "$(P_KlatkiGotowe)"
      ${EndIf}
    ${EndIf}
  ${EndIf}
  SetOutPath "$INSTDIR"
SectionEnd

!ifdef PELNY
Section "Dane Marcina: historia, benchmarki, wzorzec, PLAYBOOK" SecDane
  SetOverwrite off                      ; nigdy nie nadpisuj istniejących danych
  SetOutPath "$INSTDIR\${SKR}"
  File "${DANE}\${SKR}\COD_wzorzec.json"
  File "${DANE}\${SKR}\benchmark_wzorzec.json"
  File "${DANE}\${SKR}\tryb_gry_programy.json"
  File "${DANE}\${SKR}\historia_sesji.csv"
  File "${DANE}\${SKR}\historia_benchmarkow.csv"
  File "${DANE}\${SKR}\historia_starlink.csv"
  File "${DANE}\${SKR}\historia_meczow.csv"
  File "${DANE}\${SKR}\historia_wersji.csv"
  File "${DANE}\${SKR}\Graj_COD.log"
  SetOutPath "$INSTDIR\${SKR}\logi_lacza"
  File "${DANE}\${SKR}\logi_lacza\*.csv"
  SetOutPath "$INSTDIR\${COD}"
  File "${DANE}\${COD}\Raport_sesji_COD.html"
  File "${DANE}\${COD}\MW4_konfiguracja_2026-10-23.md"
  SetOutPath "$INSTDIR\${COD}\benchmarki"
  File "${DANE}\${COD}\benchmarki\*.csv"
  SetOutPath "$INSTDIR\${COD}\config_gry"
  File "${DANE}\${COD}\config_gry\*.*"
  SetOutPath "$INSTDIR\05_Dokumenty"
  File "${DANE}\05_Dokumenty\PLAYBOOK_Legion_Pro_7i_Call_of_Duty.md"
  SetOverwrite on
  SetOutPath "$INSTDIR"
SectionEnd

Section "Kopia ustawień: Legion Toolkit, Afterburner, gra" SecKopia
  SetOverwrite off
  SetOutPath "$INSTDIR\Kopia_ustawien"
  File "docs\JAK_PRZYWROCIC.txt"
  SetOutPath "$INSTDIR\Kopia_ustawien\Call of Duty"
  File "${DANE}\Kopia_ustawien\Call of Duty\*.txt"
  SetOutPath "$INSTDIR\Kopia_ustawien\Legion Toolkit"
  File "${DANE}\Kopia_ustawien\Legion Toolkit\*.json"
  SetOutPath "$INSTDIR\Kopia_ustawien\MSI Afterburner"
  File "${DANE}\Kopia_ustawien\MSI Afterburner\*.cfg"
  SetOverwrite on
  SetOutPath "$INSTDIR"
SectionEnd
!endif

; ---------- opisy składników ----------
!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecProgram}     "$(D_Program)"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecSkroty}      "$(D_Skroty)"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecZegar}       "$(D_Zegar)"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecUprawnienia} "$(D_Uprawnienia)"
  !ifdef PELNY
  !insertmacro MUI_DESCRIPTION_TEXT ${SecDane}        "Historia sesji i benchmarków, logi łącza, raport, wzorzec pod RTX 5090 Laptop, PLAYBOOK. Nie nadpisuje istniejących plików."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecKopia}       "Pliki Legion Toolkit, MSI Afterburner i ustawień gry do ręcznego przywrócenia (JAK_PRZYWROCIC.txt)."
  !endif
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Function .onInit
  !insertmacro MUI_LANGDLL_DISPLAY   ; v1.16.0: polski / angielski (cicha instalacja: zapamiętany albo język Windows)
  ; v1.7: aktualizacja z COD_goodmode – domyślnie ten sam folder co stara instalacja (gdy /D nie podano)
  ReadRegStr $R2 HKCU "Software\${APPID}" "InstallDir"
  ${If} $R2 == ""
  ${AndIf} $INSTDIR == "$LOCALAPPDATA\Programs\${APPID}"
    ReadRegStr $R2 HKCU "${OLDUNKEY}" "InstallLocation"
    ${If} $R2 != ""
      StrCpy $INSTDIR $R2
    ${EndIf}
  ${EndIf}
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "/BEZSKROTOW" $R1
  ${IfNot} ${Errors}
    !insertmacro UnselectSection ${SecSkroty}
    !insertmacro UnselectSection ${SecZegar}
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/BEZUPRAWNIEN" $R1
  ${IfNot} ${Errors}
    !insertmacro UnselectSection ${SecUprawnienia}
  ${EndIf}
FunctionEnd

; v1.7: zamknięcie ikony przy zegarze (nasz proces PowerShell z Zasobnik_COD.ps1 – nic innego)
!macro ZatrzymajZegarM
  nsExec::Exec `"${PS}" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "Get-CimInstance Win32_Process -Filter 'Name=''powershell.exe''' | Where-Object { $$_.CommandLine -match 'Zasobnik_COD' } | ForEach-Object { Stop-Process -Id $$_.ProcessId -Force }"`
  Pop $0
!macroend
Function ZatrzymajZegar
  !insertmacro ZatrzymajZegarM
FunctionEnd
Function un.ZatrzymajZegar
  !insertmacro ZatrzymajZegarM
FunctionEnd
; v1.7: COD_goodmode → COD Godmode – stare skróty, wpis w Aplikacjach, deinstalator i ikona (dane i ustawienia zostają)
Function MigracjaStarej
  ReadRegStr $R1 HKCU "${OLDUNKEY}" "InstallLocation"
  ${If} $R1 == ""
    Return
  ${EndIf}
  DetailPrint "COD_goodmode → COD Godmode: porządkuję stare skróty i wpis w Aplikacjach (dane zostają)"
  SetShellVarContext current
  Delete "$DESKTOP\COD goodmode.lnk"
  Delete "$SMPROGRAMS\${OLDAPP}\*.lnk"
  RMDir  "$SMPROGRAMS\${OLDAPP}"
  Delete "$R1\Odinstaluj_${OLDAPP}.exe"
  Delete "$R1\goodmode.ico"
  Delete "$LOCALAPPDATA\${OLDAPP}\KontrolaNat_v1.dll"
  RMDir  "$LOCALAPPDATA\${OLDAPP}"
  DeleteRegKey HKCU "${OLDUNKEY}"
  DeleteRegKey HKCU "Software\${OLDAPP}"
FunctionEnd
Function IkonaSkrotow
  StrCpy $R7 "$INSTDIR\godmode.ico"   ; v1.8: zawsze ikona COD Godmode (pocisk) – skróty, Aplikacje, autostart
FunctionEnd
Function UruchomZegar
  SetShellVarContext current
  ${If} ${FileExists} "$SMPROGRAMS\${APP}\${ZEGARLNK}"
    ExecShell "" "$SMPROGRAMS\${APP}\${ZEGARLNK}"
  ${EndIf}
FunctionEnd

; ---------- deinstalacja (usuwa tylko własne pliki – nigdy całego folderu) ----------
Section "Uninstall"
  nsExec::Exec '"$SYSDIR\schtasks.exe" /Delete /TN "COD Godmode - ikona przy zegarze" /F'   ; v1.9.0: opcjonalny start z Harmonogramu zadań
  Pop $0
  SetShellVarContext current
  ; v1.22.0: pomocnik systemowy (gdy był włączony) – sam cofa swoje zmiany w Windows, usuwa zadanie i folder w Program Files
  nsExec::Exec '"$SYSDIR\schtasks.exe" /Query /TN "\COD Godmode\COD Godmode - pomocnik"'
  Pop $0
  ${If} $0 == "0"
    CreateDirectory "$LOCALAPPDATA\COD_Godmode\pomocnik"
    FileOpen $1 "$LOCALAPPDATA\COD_Godmode\pomocnik\pomocnik_zadanie_99999999999999999_odinstalowanie.json" w
    FileWrite $1 '{"id":"odinstalowanie","akcja":"usun","opcje":{}}'
    FileClose $1
    nsExec::Exec '"$SYSDIR\schtasks.exe" /Run /TN "\COD Godmode\COD Godmode - pomocnik"'
    Pop $0
  ${EndIf}
  Call un.ZatrzymajZegar
  ReadRegStr $R5 HKCU "Software\${APPID}" "SkrotyDir"
  ${If} $R5 == $INSTDIR
  DeleteRegValue HKCU "Software\${APPID}" "SkrotyDir"
  Delete "$DESKTOP\COD Godmode.lnk"
  Delete "$SMSTARTUP\${ZEGARLNK}"
  Delete "$SMPROGRAMS\${APP}\${GRAJLNK}"
  Delete "$SMPROGRAMS\${APP}\${ZEGARLNK}"
  Delete "$SMPROGRAMS\${APP}\Raport sesji.lnk"
  Delete "$SMPROGRAMS\${APP}\Zapisz moje ustawienia gry jako wzorzec.lnk"
  Delete "$SMPROGRAMS\${APP}\Folder COD Godmode.lnk"
  Delete "$SMPROGRAMS\${APP}\Instrukcja.lnk"
  Delete "$SMPROGRAMS\${APP}\Odinstaluj COD Godmode.lnk"
  Delete "$SMPROGRAMS\${APP}\Session report.lnk"   ; v1.16.0: skróty po angielsku
  Delete "$SMPROGRAMS\${APP}\Save my game settings as template.lnk"
  Delete "$SMPROGRAMS\${APP}\COD Godmode folder.lnk"
  Delete "$SMPROGRAMS\${APP}\Guide.lnk"
  Delete "$SMPROGRAMS\${APP}\Uninstall COD Godmode.lnk"
  RMDir  "$SMPROGRAMS\${APP}"
  ${EndIf}

  Delete "$INSTDIR\${SKR}\Graj_COD.ps1"
  Delete "$INSTDIR\${SKR}\Graj_COD.bat"
  Delete "$INSTDIR\${SKR}\Hud_COD.ps1"
  Delete "$INSTDIR\${SKR}\Panel_COD.ps1"
  Delete "$INSTDIR\${SKR}\Klatki_COD.ps1"
  Delete "$INSTDIR\${SKR}\Statystyki_COD.ps1"
  Delete "$INSTDIR\${SKR}\Raport_COD.ps1"
  Delete "$INSTDIR\${SKR}\Kontrola_COD.ps1"
  Delete "$INSTDIR\${SKR}\Straznik_COD.ps1"
  Delete "$INSTDIR\${SKR}\Pomocnik_COD.ps1"
  Delete "$INSTDIR\${SKR}\Zapisz_wzorzec_COD.bat"
  Delete "$INSTDIR\${SKR}\Okno_COD.ps1"
  Delete "$INSTDIR\${SKR}\Autopilot_COD.ps1"
  Delete "$INSTDIR\${SKR}\Starlink_COD.ps1"
  Delete "$INSTDIR\${SKR}\Zasobnik_COD.ps1"
  Delete "$INSTDIR\${SKR}\Jezyk_COD.ps1"
  Delete "$INSTDIR\${SKR}\Zasobnik_COD.log"
  Delete "$INSTDIR\${SKR}\diagnostyka_COD.log"   ; v1.8.1: dziennik cichych błędów
  Delete "$INSTDIR\${SKR}\ikony\godmode_*.ico"
  Delete "$INSTDIR\${SKR}\ikony\godmode_*.png"
  RMDir  "$INSTDIR\${SKR}\ikony"
  Delete "$INSTDIR\${SKR}\widzet\Status.ini"   ; v1.21.0
  RMDir  "$INSTDIR\${SKR}\widzet"
  Delete "$INSTDIR\${SKR}\Starlink\grpcurl.exe"
  Delete "$INSTDIR\${SKR}\Starlink\grpcurl_LICENSE.txt"
  RMDir  "$INSTDIR\${SKR}\Starlink"
  Delete "$INSTDIR\${SKR}\Graj_COD.wersje.json"
  Delete "$INSTDIR\${SKR}\Graj_COD.grafika.json"   ; v1.6.7: ostatni stan grafiki (historia wersji)
  Delete "$INSTDIR\${SKR}\PresentMon\PresentMon-2.6.0-x64.exe"
  RMDir  "$INSTDIR\${SKR}\PresentMon"
  Delete "$INSTDIR\${SKR}\Graj_COD.stan.json"
  Delete "$INSTDIR\${SKR}\Graj_COD.klatki.json"
  Delete "$INSTDIR\${SKR}\Graj_COD.klatki.gra"
  Delete "$LOCALAPPDATA\${APPID}\KontrolaNat_v1.dll"   ; Kontrola v5/v6: skompilowany kod natywny
  Delete "$LOCALAPPDATA\${APPID}\powiadomienia.jsonl"   ; v1.7: kolejka powiadomień dla ikony przy zegarze
  Delete "$LOCALAPPDATA\${APPID}\zasobnik.json"
  Delete "$LOCALAPPDATA\${APPID}\aktualizacja.json"   ; v1.14.0: aktualizacje z GitHub Releases
  Delete "$LOCALAPPDATA\${APPID}\aktualizacja_wynik.json"
  Delete "$LOCALAPPDATA\${APPID}\aktualizuj.flag"
  Delete "$LOCALAPPDATA\${APPID}\Zainstaluj aktualizacje COD Godmode.lnk"
  RMDir /r "$LOCALAPPDATA\${APPID}\aktualizacja"
  Delete "$LOCALAPPDATA\${APPID}\Procesy_v1.dll"   ; v1.8.1: migawka procesów (bez WMI)
  Delete "$LOCALAPPDATA\${APPID}\*.dll"   ; v1.9.0: skompilowany kod C# (pamięć podręczna Add-TypeCache)
  RMDir  "$LOCALAPPDATA\${APPID}"
  Delete "$LOCALAPPDATA\${OLDAPP}\KontrolaNat_v1.dll"
  RMDir  "$LOCALAPPDATA\${OLDAPP}"
  Delete "$INSTDIR\godmode.ico"
  Delete "$INSTDIR\goodmode.ico"
  Delete "$INSTDIR\README.txt"
  Delete "$INSTDIR\PresentMon_LICENSE.txt"
  Delete "$INSTDIR\LICENSE.txt"

  MessageBox MB_YESNO|MB_ICONQUESTION "$(M_UsunDane)" /SD IDNO IDNO zostaw
    Delete "$INSTDIR\${SKR}\historia_sesji.csv"
    Delete "$INSTDIR\${SKR}\historia_benchmarkow.csv"
    Delete "$INSTDIR\${SKR}\Graj_COD.log"
    Delete "$INSTDIR\${SKR}\COD_wzorzec.json"
    Delete "$INSTDIR\${SKR}\benchmark_wzorzec.json"
    Delete "$INSTDIR\${SKR}\tryb_gry_programy.json"
    Delete "$INSTDIR\${SKR}\historia_starlink.csv"
    Delete "$INSTDIR\${SKR}\historia_meczow.csv"
    Delete "$INSTDIR\${SKR}\historia_wersji.csv"
    Delete "$INSTDIR\${SKR}\tryb_gry_ustawienia.json"
    Delete "$INSTDIR\${SKR}\logi_lacza\starlink_*.csv"
    Delete "$INSTDIR\${SKR}\logi_lacza\lacze_*.csv"
    Delete "$INSTDIR\${COD}\Raport_sesji_COD.html"
    Delete "$INSTDIR\${COD}\benchmarki\cod26_Benchmark_*.csv"
    !ifdef PELNY   ; dokumenty i kopie usuwa tylko wersja pełna (to ona je instaluje) – wersja standard nigdy ich nie rusza
    Delete "$INSTDIR\${COD}\MW4_konfiguracja_2026-10-23.md"
    Delete "$INSTDIR\${COD}\config_gry\g.cod26.1.0.l.txt"
    Delete "$INSTDIR\${COD}\config_gry\s.1.0.cod26.txt"
    Delete "$INSTDIR\${COD}\config_gry\s.1.0.cod26.txt.przed_optymalizacja_20261023"
    RMDir  "$INSTDIR\${COD}\config_gry"
    Delete "$INSTDIR\05_Dokumenty\PLAYBOOK_Legion_Pro_7i_Call_of_Duty.md"
    RMDir  "$INSTDIR\05_Dokumenty"
    Delete "$INSTDIR\Kopia_ustawien\JAK_PRZYWROCIC.txt"
    Delete "$INSTDIR\Kopia_ustawien\Call of Duty\*.txt"
    Delete "$INSTDIR\Kopia_ustawien\Legion Toolkit\*.json"
    Delete "$INSTDIR\Kopia_ustawien\MSI Afterburner\*.cfg"
    RMDir  "$INSTDIR\Kopia_ustawien\Call of Duty"
    RMDir  "$INSTDIR\Kopia_ustawien\Legion Toolkit"
    RMDir  "$INSTDIR\Kopia_ustawien\MSI Afterburner"
    RMDir  "$INSTDIR\Kopia_ustawien"
    !endif
  zostaw:
  RMDir "$INSTDIR\${SKR}\logi_lacza"
  RMDir "$INSTDIR\${COD}\benchmarki"
  RMDir "$INSTDIR\${SKR}"
  RMDir "$INSTDIR\${COD}"
  Delete "$INSTDIR\Odinstaluj_${APPID}.exe"
  RMDir "$INSTDIR"
  ReadRegStr $R6 HKCU "${UNKEY}" "InstallLocation"
  ${If} $R6 == $INSTDIR
    DeleteRegKey HKCU "${UNKEY}"
    DeleteRegKey HKCU "Software\${APPID}"
    DeleteRegKey HKCU "Software\Classes\AppUserModelId\COD.Godmode"   ; v1.8
  ${EndIf}
SectionEnd
Function un.onInit
  !insertmacro MUI_UNGETLANGUAGE   ; v1.16.0: deinstalator w języku instalacji
FunctionEnd
