@echo off
rem Tryb gry COD (v3): bez zadnego okna (conhost --headless), status = ikona MW4 przy zegarze.
rem Wycisza OneDrive / iCloud / Lacze z telefonem, wymusza pelny ekran ekskluzywny, uruchamia gre, po wyjsciu przywraca.
rem Skrot w menu Start i na pasku zadan uruchamia skrypt bezposrednio (bez tego pliku).
start "" "%SystemRoot%\System32\conhost.exe" --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Graj_COD.ps1"
