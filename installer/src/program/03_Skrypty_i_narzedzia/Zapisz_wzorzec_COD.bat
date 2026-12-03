@echo off
rem Zapisuje OBECNE ustawienia MW4 jako nowy wzorzec dla kontroli w trybie gry.
rem Uzyj po swiadomej zmianie ustawien w grze (gra musi byc zamknieta), inaczej kontrola cofnie te zmiane przy nastepnym starcie.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Kontrola_COD.ps1" -ZapiszWzorzec
pause
