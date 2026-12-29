; Entry point of the GitHub Actions build (.github/workflows/build.yml): compiles Steadyframe, adds the verified third-party tools and builds the installer.
; The file name stays COD_Godmode_Setup.exe so that COD Godmode 2.0 can offer the update; each release carries the same file as Steadyframe_Setup.exe too.
; Run in installer\build, as the workflow does. After !cd below, WYJSCIE is relative to steadyframe\instalator.
!define KORZEN "..\.."
!define WYJSCIE "..\..\installer\build\out\COD_Godmode_Setup.exe"
!define PS_ "powershell -NoProfile -ExecutionPolicy Bypass"
!define NARZ "${KORZEN}\installer\src\program\03_Skrypty_i_narzedzia"
!system '${PS_} -File "${KORZEN}\steadyframe\buduj.ps1" -Wydanie' = 0
!system 'copy /Y "${NARZ}\PresentMon\PresentMon-2.6.0-x64.exe" "${KORZEN}\steadyframe\instalator\program\"' = 0
!system 'copy /Y "${NARZ}\Starlink\grpcurl.exe" "${KORZEN}\steadyframe\instalator\program\"' = 0
!cd "${KORZEN}\steadyframe\instalator"
!include "Steadyframe.nsi"
