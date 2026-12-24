# Straznik_COD.ps1 – strażnik trybu gry. Czeka (bez obciążenia procesora) na zakończenie Graj_COD.ps1.
# Jeśli tryb gry zginął bez sprzątania (np. hibernacja w trakcie gry – tak było 25.10 i 30.10), strażnik:
# przywraca OneDrive i iCloud, zapisuje sesję w historii (z pomiarów łącza) i odnotowuje to w Graj_COD.log.
# Uruchamiany automatycznie przez Graj_COD.ps1. Autor: claude-opus-5-5, 6.11.2026 (v6)
# v7 (02.12.2026, 1.16.0): OneDrive przywracany z jego prawdziwej lokalizacji (profil użytkownika albo Program Files).
# v10 (24.12.2026, 1.33.3): -PoStarcie – domyka sesję przerwaną wyłączeniem komputera (uruchamia go ikona przy zegarze po starcie Windows).
# v9 (09.12.2026, 1.23.0): powrót trybu Legion i trybu zasilania Windows sprzed gry (optymalizacja na czas gry), gdy tryb gry zginął.
# v10 (10.12.2026, 1.26.0): programy w tle z trybu wydajności (rdzenie E) z powrotem, gdy tryb gry zginął (tlo_oszczedne.json).
# v8 (08.12.2026, 1.22.0): cofnięcie zmian pomocnika systemowego na czas gry (Windows Update, indeksowanie, Wi-Fi), gdy tryb gry zginął.

param([int]$GlownyPid, [switch]$PoStarcie)

try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'Idle' } catch {}
$utf8 = New-Object System.Text.UTF8Encoding($false)
$log = Join-Path $PSScriptRoot 'Graj_COD.log'
function Log($t) { try { [IO.File]::AppendAllText($log, ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $t) + "`r`n", $utf8) } catch {} }
$stanPath = Join-Path $PSScriptRoot 'Graj_COD.stan.json'

if (-not $GlownyPid) { exit }
if (-not $PoStarcie) {   # v10: -PoStarcie – ikona przy zegarze znalazła sesję przerwaną wyłączeniem komputera (tego procesu już nie ma)
    try { $glowny = [System.Diagnostics.Process]::GetProcessById($GlownyPid) } catch { exit }
    try { $glowny.WaitForExit() } catch {}
    Start-Sleep -Seconds 3
}

# Tryb gry posprzątał sam (usunął plik stanu) albo działa już nowa sesja → nic do zrobienia
if (-not (Test-Path $stanPath)) { exit }
try { $stan = [IO.File]::ReadAllText($stanPath) | ConvertFrom-Json } catch { exit }
if ([int]$stan.pid -ne $GlownyPid) { exit }

Log 'Strażnik: tryb gry zakończył się bez sprzątania (np. hibernacja lub awaria) – przywracam'
try {
    if ($stan.oneDrive -and -not (Get-Process OneDrive -ErrorAction SilentlyContinue)) {
        $od = $null; try { $t = [string](Get-ItemProperty 'HKCU:\Software\Microsoft\OneDrive' -ErrorAction Stop).OneDriveTrigger; if ($t -and (Test-Path $t)) { $od = $t } } catch {}   # v7 (1.16.0): OneDrive w profilu albo w Program Files
        if (-not $od) { foreach ($p in (Join-Path $env:LOCALAPPDATA 'Microsoft\OneDrive\OneDrive.exe'), 'C:\Program Files\Microsoft OneDrive\OneDrive.exe') { if (Test-Path $p) { $od = $p; break } } }
        if ($od) { Start-Process $od -ArgumentList '/background'; Log 'Strażnik: OneDrive przywrócony' }
    }
} catch {}
try {
    if ($stan.iCloud -and -not (Get-Process -Name 'iCloudDrive', 'iCloudPhotos' -ErrorAction SilentlyContinue)) {
        Start-Process 'explorer.exe' -ArgumentList 'shell:AppsFolder\AppleInc.iCloud_nzyj5cx40ttqa!iCloud'; Log 'Strażnik: iCloud przywrócony'
    }
} catch {}
try {
    . (Join-Path $PSScriptRoot 'Statystyki_COD.ps1')
    # v7: programy w tle zamknięte na czas gry + wentylatory MAX na czas gry
    if ($stan.programy) { try { Restore-ProgramyWTle @($stan.programy) } catch {} }
    if ($stan.pomocnik) { try { if (Stop-PomocnikSesja) { Log 'Strażnik: pomocnik systemowy – zmiany na czas gry cofnięte' } } catch {} }   # v8
    if ($stan.opt) { try { Stop-OptymalizacjaGry $stan.opt } catch {} }   # v9
    if (Test-Path $script:TloOszczedneSciezka) { try { $lo = @([IO.File]::ReadAllText($script:TloOszczedneSciezka) | ConvertFrom-Json); $nO = Stop-TloOszczedne $lo; Log ('Strażnik: programy w tle – tryb wydajności wyłączony (' + $nO + ' proc.)') } catch {} }   # v10
    if ($stan.chlodzenie) { try { if (Set-ChlodzenieGry $false) { Log 'Strażnik: wentylatory z powrotem na krzywej Legion' } else { Log 'Strażnik: UWAGA – wentylatory MAX nie zostały wyłączone (wyłącz w Legion Toolkit)' } } catch {} }
    Add-SesjaPrzerwana $stan
    Start-Raport
} catch {}
try { if ([int]([IO.File]::ReadAllText($stanPath) | ConvertFrom-Json).pid -eq $GlownyPid) { Remove-Item $stanPath -Force -ErrorAction SilentlyContinue } } catch {}   # v10: nie usuwa stanu nowej sesji, która ruszyła w trakcie sprzątania
Log 'KONIEC trybu gry (posprzątał strażnik)'
