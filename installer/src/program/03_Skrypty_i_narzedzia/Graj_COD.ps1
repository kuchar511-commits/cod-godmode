# Graj_COD.ps1 – tryb gry: wycisza synchronizację w tle, pilnuje ustawień, uruchamia Call of Duty, po wyjściu przywraca wszystko.
# Bez okna (conhost --headless). Powiadomienia HUD (Hud_COD.ps1). Ikona MW4 przy zegarze: prawy przycisk → „Zakończ tryb gry”.
# v5: dziennik łącza (Starlink + internet co 5 s, przerwy w Graj_COD.log, pomiary w logi_lacza\*.csv),
#     odporność na uśpienie (zdarzenia zasilania, wykrywanie przerwanej sesji, plik stanu Graj_COD.stan.json).
# v6 (6.11.2026): czarna skrzynka GPU (NVML), historia sesji, automatyczny benchmark, raport HTML, strażnik sesji,
#     wykrywanie uśpienia po luce w czasie, porządek w logach – moduły Statystyki_COD.ps1, Raport_COD.ps1, Straznik_COD.ps1.
# v7 (7.11.2026): nakładka „Esport” (Panel_COD.ps1: start / na żywo / koniec), kontrola przed startem, Doradca po sesji,
#     programy w tle (tryb_gry_programy.json), wentylatory MAX na czas gry (szybkie akcje Legion Toolkit).
# Uruchamiaj skrótem „Modern Warfare 4 - tryb gry” lub Graj_COD.bat. Autor: claude-opus-5-5, 24.10.2026 (v5), 6.11.2026 (v6)

param([switch]$TestStatus, [string]$TestOut, [switch]$Dolacz)   # -TestStatus: tylko podgląd menu i panelu statusu (bez gry i bez zmian w systemie); v30: -Dolacz – gra już działa

Add-Type -AssemblyName System.Windows.Forms, System.Drawing

$utf8 = New-Object System.Text.UTF8Encoding($false)
$log = Join-Path $PSScriptRoot 'Graj_COD.log'
if ($TestStatus) { $log = Join-Path $env:TEMP 'Graj_COD_test.log' }   # v33: podgląd nie pisze do dziennika sesji
$global:MaximumErrorCount = 1024   # v33: tryb diagnostyczny (Save-BledyCiche co 5 min i na końcu)
function Log($t) { try { [IO.File]::AppendAllText($log, ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $t) + "`r`n", $utf8) } catch {} }

# --- HUD ---
$script:hudOk = $false
try { . (Join-Path $PSScriptRoot 'Hud_COD.ps1'); $script:hudOk = $true } catch { Log ('HUD: nie załadowano – ' + $_.Exception.Message) }
function Hud($chip, $state, $lines, $footer, $sec = 5, [switch]$closeOnGame) {
    if (-not $script:hudOk) { return }
    if ($script:statOk -and $script:panelOk -and @('JUŻ AKTYWNY', 'PO AWARII', 'GRA SIĘ ZAMYKA', 'PRZERWANY') -contains [string]$chip) {   # v30: krótkie komunikaty jako powiadomienie Windows
        try {
            $mk = Get-PanelKomunikatModel $chip $state
            $tx = (@($mk.podtytul, $mk.prawo1, $mk.prawo2) | Where-Object { $_ }) -join ' · '
            if (Send-PowiadomienieGodmode ([string]$mk.tytul) $tx '' ([string]$state) -Wazne:(@('warn', 'crit') -contains [string]$state)) { Log ('Powiadomienie Windows: ' + $mk.tytul); return }
        } catch {}
    }
    if ($script:panelOk) {   # v12: komunikaty też w nowej nakładce – stary HUD tylko, gdy panel zawiedzie
        try { Show-CodPanel -Model (Get-PanelKomunikatModel $chip $state) -Seconds $sec -CloseOnGameWindow:$closeOnGame; return }
        catch { Log ('Panel (komunikat): ' + $_.Exception.Message) }
    }
    try { Show-CodHud -Chip $chip -State $state -Lines $lines -Footer $footer -Seconds $sec -CloseOnGameWindow:$closeOnGame } catch { Log ('HUD: błąd – ' + $_.Exception.Message) }
}

# --- Statystyki: czarna skrzynka GPU, historia sesji, benchmark, raport (moduł opcjonalny – brak nie psuje trybu gry) ---
$script:statOk = $false
try { . (Join-Path $PSScriptRoot 'Statystyki_COD.ps1'); $script:statOk = $true } catch { Log ('Statystyki: nie załadowano – ' + $_.Exception.Message) }

# --- v7: nowa nakładka (Panel_COD.ps1, styl „Esport”); brak modułu = stara nakładka i menu ---
$script:panelOk = $false
if ($script:hudOk) { try { . (Join-Path $PSScriptRoot 'Panel_COD.ps1'); $script:panelOk = $true } catch { Log ('Panel: nie załadowano – ' + $_.Exception.Message) } }
# v17: odczyt anteny Starlink (Starlink_COD.ps1 + Starlink\grpcurl.exe) – brak modułu albo anteny nie psuje trybu gry
$script:slOk = $false
if (Test-Path (Join-Path $PSScriptRoot 'Starlink_COD.ps1')) { try { . (Join-Path $PSScriptRoot 'Starlink_COD.ps1'); $script:slOk = [bool](Test-Starlink) } catch { Log ('Starlink: nie załadowano – ' + $_.Exception.Message) } }
# v12: komunikaty trybu gry (drugie uruchomienie, błąd, gra nie wystartowała, zakończenie awaryjne) jako panel
function Get-PanelKomunikatModel([string]$Chip, [string]$Stan) {
    $teraz = Get-Date
    $czas = { param($od) $d = $teraz - $od; '{0}:{1:00}:{2:00}' -f [int][Math]::Floor($d.TotalHours), $d.Minutes, $d.Seconds }
    $m = @{ stan = $(if (@('ok', 'warn', 'crit', 'off') -contains $Stan) { $Stan } else { 'off' }); kafle = @(); stopka = ''; prawo1 = ''; prawo2 = ''
            hero = $teraz.ToString('HH:mm'); heroOpis = 'godzina'; podtytul = '' }
    switch -Wildcard ($Chip) {
        'JUŻ AKTYWNY' {
            $m.tytul = 'COD Godmode już działa'; $m.podtytul = 'Drugie uruchomienie pominięte'; $m.stanTekst = 'Aktywny'
            $od = $null; try { $od = [datetime]$prev.start } catch {}
            if ($od) { $m.hero = & $czas $od; $m.heroOpis = 'czas sesji'; $m.prawo1 = 'Od ' + $od.ToString('HH:mm') }
        }
        'BŁĄD*' { $m.tytul = 'Błąd COD Godmode'; $m.podtytul = [string]$script:bladKrytyczny; $m.stanTekst = 'Błąd'; $m.prawo1 = 'Szczegóły w dzienniku' }
        'GRA SIĘ ZAMYKA' { $m.tytul = 'Gra po awarii jeszcze się zamyka'; $m.podtytul = $(if ((Get-PlatformaId) -eq 'steam') { 'Steam nie uruchomi gry, dopóki proces nie zniknie' } else { (Get-NazwaPlatformy -Duza) + ' nie uruchomi gry, dopóki proces nie zniknie' }); $m.stanTekst = 'Uwaga'; $m.prawo1 = 'Zwykle kilka minut – tryb gry poczeka'; $m.prawo2 = 'Gdy nie zniknie: restart komputera' }   # v21
        'ZAMKNIJ GRĘ' { $m.tytul = 'Zamknąć grę?'; $m.podtytul = 'Jak Alt+F4 – bez przechodzenia przez menu gry'; $m.stanTekst = 'Pytanie'; $m.prawo1 = 'Sesja zostanie zapisana'; $m.prawo2 = 'Z meczu wyjdziesz od razu' }   # v26
        'PO AWARII' { $m.tytul = $(if ((Get-MomentAwarii) -eq 'mecz') { 'Gra wywaliła się w trakcie meczu' } else { 'Gra wywaliła się przy wyjściu' }); $m.podtytul = $(if ((Get-PlatformaId) -eq 'steam') { 'Posprzątane – launcher zamknięty, Steam wolny' } else { 'Posprzątane – launcher zamknięty' }); $m.stanTekst = 'Posprzątane'; $m.prawo1 = $(if ((Get-MomentAwarii) -eq 'mecz') { 'Awaria w meczu – zapisana w raporcie' } else { 'Błąd gry przy wyjściu (od 10.11)' }); $m.prawo2 = 'Tryb gry sprząta po nim sam' }   # v26.1: Alt+F4 też potrafi skończyć się awarią (15.11)
        'PRZERWANY' { $m.tytul = 'Gra nie wystartowała'; $m.podtytul = 'Brak okna gry przez 5 minut'; $m.stanTekst = 'Przerwany'; $m.prawo1 = 'Tryb gry zakończony'; $m.prawo2 = 'OneDrive · iCloud przywrócone' }
        'ZAKOŃCZONY*' {
            $m.tytul = 'Sesja zakończona'; $m.podtytul = $(if ($Chip -match 'RĘCZNIE') { 'Zakończona ręcznie' } else { 'Sesja zapisana w dzienniku' }); $m.stanTekst = 'Zakończona'
            if ($sessionStart) { $m.hero = & $czas $sessionStart; $m.heroOpis = 'czas gry' }
            $m.prawo1 = 'OneDrive · iCloud przywrócone'
        }
        default { $m.tytul = (Get-Culture).TextInfo.ToTitleCase($Chip.ToLower()); $m.stanTekst = $m.tytul }
    }
    return $m
}
$script:chlodzenieOn = $false
$programyZamkniete = @()

$codNames = $(if ($codProcNames) { $codProcNames } else { @('cod', 'sp26-cod', 'cod25-cod', 'cod24-cod') })   # v33: jedna lista – $codProcNames w Statystyki_COD.ps1
$script:zombie = @{}   # v20: PID-y procesów gry zawieszonych po awarii (nie znikają mimo zamknięcia) – pomijane przy wykrywaniu gry
function Test-Game { [bool](@(Get-Process -Name $codNames -ErrorAction SilentlyContinue | Where-Object { -not $script:zombie.ContainsKey([int]$_.Id) }).Count) }

# v16 (12.11.2026): awaria gry przy wyjściu (od aktualizacji 10.11: cod.exe, ntdll.dll, kod c000000d). Po awarii zostaje launcher
# i okno zgłaszania błędu, więc „brak procesu gry” nie nadchodzi. Koniec sesji wykrywamy w dzienniku Windows (Application Error 1000),
# bez dotykania procesu gry. Tanie sprawdzenie okna błędu co 5 s, pełne zapytanie dziennika gdy jest okno błędu albo co 30 s.
$script:awaria = $null
function Get-AwariaGry([datetime]$Od) {
    try {
        foreach ($e in @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Application Error'; Id = 1000; StartTime = $Od } -MaxEvents 10 -ErrorAction Stop)) {
            $app = [string]$e.Properties[0].Value
            if ($app -match ('^(' + ($codNames -join '|') + ')\.exe$')) {
                return [pscustomobject]@{ czas = $e.TimeCreated; app = $app; modul = [string]$e.Properties[3].Value; kod = ([string]$e.Properties[6].Value) -replace '^0x', '' }
            }
        }
    } catch {}
    return $null
}
# v24 (14.11.2026): codCrashHandler i bootstrapperCrashHandler działają przez całą grę, więc v16 czytał dziennik Windows co 5 s
# (ok. 12 ms procesora za każdym razem). Teraz dziennik czytamy tylko, gdy pojawi się WerFault albo zmieni się zestaw procesów
# gry / zgłaszania błędu (awaria, wyjście, nowy pomocnik), a poza tym co 30 s – wykrycie awarii nadal w ciągu ok. 5 s.
$script:awStan = $null
# v36: moment awarii – w meczu, gdy odcinek „mecz” z pomiarów łącza trwał do ≤45 s przed awarią (podział jak w raporcie); przy
# wyjściu, gdy okno gry zniknęło przed awarią albo ostatni mecz skończył się wcześniej (lobby, menu, zamykanie gry)
$script:awariaMoment = $null
function Get-MomentAwarii {
    if ($script:awariaMoment) { return $script:awariaMoment }
    if (-not $script:awaria) { return $null }
    $m = 'wyjscie'
    try {
        if (-not $script:koniecPoOknie -and $script:netCsv) {
            $t = [double]([DateTimeOffset]$script:awaria.czas).ToUnixTimeMilliseconds()
            foreach ($x in @(Get-MeczeZPliku $script:netCsv 237)) { if ([double]$x.od -le $t -and [double]$x.do -ge $t - 45000) { $m = 'mecz'; break } }
        }
    } catch {}
    $script:awariaMoment = $m; return $m
}
function Save-AwariaHistoria {
    if (-not $script:awaria -or $script:awariaZapisana -or -not $script:statOk) { return }
    $script:awariaZapisana = $true
    $m = Get-MomentAwarii; $wt = $null; try { $wt = Get-WersjeTeraz $null } catch {}
    Add-HistoriaAwarii @{ data = $script:awaria.czas.ToString('yyyy-MM-dd'); czas = $script:awaria.czas.ToString('HH:mm:ss'); moment = $m; app = [string]$script:awaria.app; modul = [string]$script:awaria.modul
        kod = [string]$script:awaria.kod; sterownik = $(if ($wt -and $wt.sterownik) { [string]$wt.sterownik.w } else { '' }); gra = $(if ($wt -and $wt.gra) { [string]$wt.gra.w } else { '' }); plik_lacza = $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' }) }
    Log ('Awaria gry ' + $(if ($m -eq 'mecz') { 'W MECZU' } else { 'przy wyjściu' }) + ' – zapisana w historia_awarii.csv (raport: STABILNOŚĆ GRY)')
}
function Test-AwariaGry([datetime]$Od, [int]$Krok) {
    $p = @(Get-Process -Name (@('codCrashHandler', 'bootstrapperCrashHandler', 'WerFault') + $codNames) -ErrorAction SilentlyContinue)
    $stan = (@($p | ForEach-Object { [int]$_.Id } | Sort-Object) -join ',')
    $zmiana = ($null -ne $script:awStan) -and ($stan -ne $script:awStan)
    $script:awStan = $stan
    $wer = [bool]@($p | Where-Object { $_.ProcessName -eq 'WerFault' }).Count
    if ($wer -or $zmiana -or ($Krok % 6) -eq 0) { return (Get-AwariaGry $Od) }
    return $null
}
# v18 (14.11.2026): sprzątanie po awarii gry przy wyjściu – okno zgłaszania błędu COD od razu, COD HQ po raporcie.
# Do okien wysyłamy WM_CLOSE (jak kliknięcie X) – bez otwierania procesu gry (anti-cheat). v21: nic siłą – patrz niżej.
$okSrc = @'
public delegate bool EnumProc(System.IntPtr h, System.IntPtr l);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, System.IntPtr l);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(System.IntPtr h, out uint pid);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsWindowVisible(System.IntPtr h);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PostMessage(System.IntPtr h, uint msg, System.IntPtr w, System.IntPtr l);
[System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)] public static extern int GetWindowText(System.IntPtr h, System.Text.StringBuilder s, int n);
'@
# v42.1: kompilacja raz do DLL (Add-TypeCache: ten sam kod co -MemberDefinition), awaryjnie jak dotąd
try { if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'CodGm.Okna' ("using System;`r`nusing System.Runtime.InteropServices;`r`nnamespace CodGm {`r`npublic class Okna {`r`n" + $okSrc + "`r`n}`r`n}")) } } catch {}
if (-not ('CodGm.Okna' -as [type])) { try { Add-Type -Namespace CodGm -Name Okna -MemberDefinition $okSrc -ErrorAction Stop } catch {} }
$script:crashNames = 'codCrashHandler', 'bootstrapperCrashHandler'
$script:tDiag = Get-Date
# v34: ustawienia z okna Ustawień COD Godmode (tryb_gry_ustawienia.json)
$script:progPing = 100; $script:progTemp = 87; $script:panelKoniecSek = 12; $script:raportAuto = $false
try { if ($script:statOk) { $uG = Get-UstawieniaTrybu; $script:progPing = [int]$uG.progPing; $script:progTemp = [int]$uG.progTemp; $script:panelKoniecSek = [Math]::Max(6, [int]$uG.panelKoniecSek); $script:raportAuto = [bool]$uG.raportAuto } } catch {}
# v33: procesy z migawki systemu (PID, nazwa, czas startu, rodzic – bez otwierania procesów): Initialize-Migawka w Statystyki_COD.ps1
try { [void](Initialize-Migawka) } catch {}
function Get-PomocnicyPs($Wszystkie) {   # v33: PowerShelle uruchomione przez ten tryb gry (conhost → powershell), od najstarszego – z migawki, bez WMI
    $con = @{}; foreach ($x in $Wszystkie) { if ($x.Nazwa -eq 'conhost.exe' -and $x.Rodzic -eq [uint32]$PID) { $con[$x.Id] = $true } }
    return @($Wszystkie | Where-Object { $_.Nazwa -eq 'powershell.exe' -and $con.ContainsKey($_.Rodzic) } | Sort-Object Start)
}
function Get-WlasnePidy {   # v57: ten skrypt, Klatki, Strażnik i PresentMon (jak w Get-ObciazenieNarzedzi) – z migawki, bez WMI
    $all = @([CodGm.Procesy]::Wszystkie()); $l = @([int]$PID)
    foreach ($x in $all) { if ($x.Nazwa -like 'PresentMon-*') { $l += [int]$x.Id } }
    foreach ($x in (Get-PomocnicyPs $all)) { $l += [int]$x.Id }
    return $l
}
function Get-ProcesyMigawka([string[]]$Nazwy) {   # v33: [pscustomobject] ProcessId / Name (z .exe) / CreationDate; bez migawki – CreationDate $null
    try { return @([CodGm.Procesy]::Lista($Nazwy) | ForEach-Object { [pscustomobject]@{ ProcessId = $_.Id; Name = $_.Nazwa; CreationDate = $_.Start } }) }
    catch { return @(Get-Process -Name $Nazwy -ErrorAction SilentlyContinue | ForEach-Object { [pscustomobject]@{ ProcessId = [uint32]$_.Id; Name = $_.ProcessName + '.exe'; CreationDate = $null } }) }
}
function Close-OknaProcesow([string[]]$Nazwy) {
    $script:okPidy = @{}; foreach ($p in @(Get-Process -Name $Nazwy -ErrorAction SilentlyContinue)) { $script:okPidy[[uint32]$p.Id] = $true }
    if (-not $script:okPidy.Count) { return 0 }
    $script:okLista = New-Object System.Collections.Generic.List[IntPtr]
    $cb = [CodGm.Okna+EnumProc]{ param($h, $l) $q = [uint32]0; [void][CodGm.Okna]::GetWindowThreadProcessId($h, [ref]$q); if ($script:okPidy.ContainsKey($q) -and [CodGm.Okna]::IsWindowVisible($h)) { $script:okLista.Add($h) }; $true }
    [void][CodGm.Okna]::EnumWindows($cb, [IntPtr]::Zero)
    foreach ($h in $script:okLista) { [void][CodGm.Okna]::PostMessage($h, 0x10, [IntPtr]::Zero, [IntPtr]::Zero) }   # WM_CLOSE
    return $script:okLista.Count
}
# v20/v21 (14.11.2026): wyjście z menu gry („Wyjdź do pulpitu”) = awaria cod.exe (COD HQ); cod.exe bez okien zostaje jeszcze chwilę,
# a Steam do tego czasu pokazuje grę jako uruchomioną i nie uruchomi jej ponownie. Testy 14.11: zamknięcie siłą (v18: pomocnicy
# zgłaszania błędu po 6 s; v20: cod.exe + bootstrapper po 110 s) zawiesza cod.exe w systemie do restartu komputera (80+ min),
# a bez ingerencji też nie znika (test v21: 10+ min). v22 – przyczyna i lekarstwo (test 14.11 16:33): proces gry po awarii trzyma
# sterownik anti-cheat (atvi-randgrid_sr), którym zarządza launcher bootstrapper.exe (ukryte okno „Ricochet Service Manager”).
# WM_CLOSE do tego okna = normalne zamknięcie launchera (to samo robi Windows przy wylogowaniu): launcher wyłącza sterownik, cod.exe
# znika w 2 s, Steam widzi grę jako zamkniętą. Bez zamykania siłą i bez otwierania procesów gry. Proces po awarii (PID + czas startu
# z dziennika Windows) jest do tego czasu pomijany przy wykrywaniu gry; gdyby nie zniknął – tryb gry czeka i uruchamia grę sam.
function Get-PidyAwarii([datetime]$Od) {
    $w = @{}
    try {
        foreach ($e in @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Application Error'; Id = 1000; StartTime = $Od } -MaxEvents 50 -ErrorAction Stop)) {
            if ([string]$e.Properties[0].Value -notmatch ('^(' + ($codNames -join '|') + ')\.exe$')) { continue }
            try {   # [8] = PID (liczba), [9] = czas uruchomienia procesu (FILETIME) – chroni przed ponownym użyciem numeru PID
                $p = [int]$e.Properties[8].Value; $s = $null; try { $s = [datetime]::FromFileTime([long]$e.Properties[9].Value) } catch {}
                if (-not $w.ContainsKey($p)) { $w[$p] = [pscustomobject]@{ czas = $e.TimeCreated; start = $s } }
            } catch {}
        }
    } catch {}
    return $w
}
function Find-PozostalosciAwarii([hashtable]$Pidy) {   # v21: tylko wskazuje procesy gry po awarii (bez zamykania) i dopisuje je do pomijanych
    $wynik = @()
    if (-not $Pidy -or -not $Pidy.Count) { return $wynik }
    foreach ($x in @(Get-ProcesyMigawka $codNames)) {   # v33: bez WMI
        $k = $Pidy[[int]$x.ProcessId]
        if (-not $k -or -not $x.CreationDate) { continue }
        $tenSam = if ($k.start) { [Math]::Abs(($x.CreationDate - $k.start).TotalSeconds) -lt 3 } else { $x.CreationDate -lt $k.czas }
        if ($tenSam) { $script:zombie[[int]$x.ProcessId] = $true; $wynik += ('{0} #{1} (awaria {2:HH:mm})' -f $x.Name, $x.ProcessId, $k.czas) }
    }
    return $wynik
}
function Close-LauncherPoAwarii {   # v22: WM_CLOSE do ukrytego okna „Ricochet Service Manager” launchera COD (bootstrapper.exe)
    $script:rsmPidy = @{}
    foreach ($x in @(Get-Process -Name 'bootstrapper' -ErrorAction SilentlyContinue)) { $script:rsmPidy[[uint32]$x.Id] = $true }   # v33: bez odczytu ścieżki – launcher COD rozpoznaje okno „Ricochet Service Manager” niżej
    if (-not $script:rsmPidy.Count) { return 0 }
    $script:rsmLista = New-Object System.Collections.Generic.List[IntPtr]
    $cb = [CodGm.Okna+EnumProc]{ param($h, $l) $q = [uint32]0; [void][CodGm.Okna]::GetWindowThreadProcessId($h, [ref]$q)
        if ($script:rsmPidy.ContainsKey($q)) { $sb = New-Object System.Text.StringBuilder 128; [void][CodGm.Okna]::GetWindowText($h, $sb, 128); if ($sb.ToString() -eq 'Ricochet Service Manager') { $script:rsmLista.Add($h) } }; $true }
    [void][CodGm.Okna]::EnumWindows($cb, [IntPtr]::Zero)
    foreach ($h in $script:rsmLista) { [void][CodGm.Okna]::PostMessage($h, 0x10, [IntPtr]::Zero, [IntPtr]::Zero) }
    return $script:rsmLista.Count
}
function Wait-ZnikniecieZombie([int]$Sek) {   # v22: czeka, aż procesy gry po awarii znikną; zwraca $true, gdy zniknęły
    for ($i = 0; $i -lt $Sek * 2; $i++) {
        if (-not @(Get-Process -Id @($script:zombie.Keys | ForEach-Object { [int]$_ }) -ErrorAction SilentlyContinue).Count) { $script:zombie = @{}; return $true }
        Start-Sleep -Milliseconds 500
    }
    return $false
}
# v23 (14.11.2026): po „Wyjdź do pulpitu” okno gry znika od razu, ale procesy gry (cod.exe, sp26-cod.exe) kończą się w tle jeszcze
# ok. 1,5 min (wylogowanie z serwerów). Tryb gry kończy sesję, gdy przez 15 s nie ma widocznego okna gry – nie czeka na procesy.
$script:oknoWidziane = $false; $script:koniecPoOknie = $false
function Test-OknoGry {   # v25.1: błąd odczytu okien = „okno jest” (jak przed v23) – pętla gry nigdy nie przerywa się przez wyjątek
    try {
    $script:ogPidy = @{}; foreach ($p in @(Get-Process -Name $codNames -ErrorAction SilentlyContinue)) { if (-not $script:zombie.ContainsKey([int]$p.Id)) { $script:ogPidy[[uint32]$p.Id] = $true } }
    if (-not $script:ogPidy.Count) { return $false }
    $script:ogJest = $false
    $cb = [CodGm.Okna+EnumProc]{ param($h, $l) $q = [uint32]0; [void][CodGm.Okna]::GetWindowThreadProcessId($h, [ref]$q)
        if ($script:ogPidy.ContainsKey($q) -and [CodGm.Okna]::IsWindowVisible($h)) { $sb = New-Object System.Text.StringBuilder 64; if ([CodGm.Okna]::GetWindowText($h, $sb, 64) -gt 0) { $script:ogJest = $true; return $false } }; $true }
    [void][CodGm.Okna]::EnumWindows($cb, [IntPtr]::Zero)
    return $script:ogJest
    } catch { return $true }
}
# v26 (15.11.2026): krótki komunikat po udanym sprzątaniu awarii (wcześniej tylko w dzienniku); nie, gdy trwa już nowa sesja
function Show-KomunikatPoAwarii {
    if (Test-Path $stanPath) { return }
    try { Hud 'PO AWARII' 'ok' @(,@('GRA', $(if ((Get-MomentAwarii) -eq 'mecz') { 'WYWALIŁA SIĘ W MECZU' } else { 'WYWALIŁA SIĘ PRZY WYJŚCIU' }), 'ok')) $(if ((Get-PlatformaId) -eq 'steam') { 'POSPRZĄTANE · STEAM WOLNY' } else { 'POSPRZĄTANE' }) 6 } catch {}
}
# v26: „Zamknij grę” w panelu na żywo – pytanie, potem WM_CLOSE do okna gry (jak Alt+F4, bez otwierania procesu gry). v26.1: test 15.11 18:48 –
# po meczu gra i tak wywaliła się przy zamykaniu (ten sam błąd co przy menu), więc to wygoda, nie sposób na awarię; sprzątanie działa jak zwykle.
$script:zamknijGre = $null
function Show-PytanieZamknijGre {
    $script:zamknijGre = $null
    if (-not ((Test-Game) -and (Test-OknoGry))) { return }
    $me = [System.Diagnostics.Process]::GetCurrentProcess(); $prio = $me.PriorityClass
    try { $me.PriorityClass = 'Normal' } catch {}
    try {
        Show-CodPanel -Model (Get-PanelKomunikatModel 'ZAMKNIJ GRĘ' 'warn') -Seconds 10 -CloseWhenGameForeground `
            -Przyciski @(@{ t = 'Tak, zamknij grę'; styl = 'uwaga'; a = { $script:zamknijGre = 'tak' } }, @{ t = 'Anuluj'; a = { $script:zamknijGre = $null } })
    } catch { Log ('Zamknij grę: ' + $_.Exception.Message) }
    try { $me.PriorityClass = $prio } catch {}
    if ($script:zamknijGre -eq 'tak') {
        $script:zamknijGre = $null
        $n = Close-OknaProcesow $codNames
        Log ("Wyjście z gry z panelu trybu gry (jak Alt+F4; okien: $n)")
    }
}
# v67 (28.12.2026, COD Godmode 2.0.0): Autopilot (wariant przed kontrolą ustawień, wynik po sesji), Diagnoza, trend bez podziału na mecze lekkie i ciężkie.
# v66 (25.12.2026, COD Godmode 1.34.1): kafle i plakietka względem normy z ostatnich sesji, klatki z samej gry, temperatura bez fałszywych alarmów.
# v65 (24.12.2026, COD Godmode 1.34.0): ważne powiadomienia oznaczone (karta zwalnia, awaria nie z winy gry, komunikaty trybu gry).
# v64 (24.12.2026, COD Godmode 1.33.3): sesja domknięta przed czekaniem na pomocnika; po przerwanej sesji pomocnik zaczyna od nowa.
# v63 (23.12.2026, COD Godmode 1.33.1): zmiany instancji w DMZ osobno – nie liczą się jako rajdy.
# v62 (23.12.2026, COD Godmode 1.33.0): awaria z raportu gry w Doradcy, dzienniku i powiadomieniu; awaria naprawiona aktualizacją gry.
# v61 (23.12.2026, COD Godmode 1.32.0): ostrzeżenie, gdy karta zwalnia z gorąca w rajdzie; werdykt „przed i po” dla wentylatorów, pola
#      widzenia, grafiki, sterownika, gry i Windows (dziennik, panel, powiadomienie raz na zmianę); nazwy programów z tła
# v60 (21.12.2026, COD Godmode 1.30.0): przycięcia w walce sesji (panel, dziennik, historia sesji, karta, widżet) = suma meczów
#     z ≥1 min walki – ta sama liczba co w historii meczów i raporcie (wcześniej doliczane krótkie odcinki, np. baza DMZ).
# v59 (20.12.2026, COD Godmode 1.29.2): karta na tle poprzednich sesji – tytuł i rada według przyczyny (temperatura: ostrzeżenie,
#     sam limit mocy przy zwykłej temperaturze: informacja „Karta częściej na limicie mocy”, bez rady o kurzu).
# v58 (19.12.2026, COD Godmode 1.29.0): po sesji – karta na tle poprzednich sesji (temperatura, limit mocy; powiadomienie, gdy rośnie),
#     rekordy i serie (linia w panelu końcowym, powiadomienie), karta sesji PNG w stylu widżetu (Obrazy\COD Godmode; „Udostępnij”
#     w panelu końcowym – do schowka, Discord: Ctrl+V), historia_meczow.csv: p50p (przycięcia przy mapie i menu na godzinę meczu).
# v57 (17.12.2026, COD Godmode 1.28.0): własne procesy trybu gry (ten skrypt, Klatki, Strażnik, PresentMon) na rdzeniach oszczędnych
#     na czas gry (gdy włączone przypięcie programów w tle – optTloE); nowe procesy co 60 s, po grze zwolnione.
# v56 (16.12.2026, COD Godmode 1.27.5): liczą się tylko przycięcia w walce – linia na żywo w panelu trybu gry „Przycięcia w walce: N (x/h)”,
#     historia_meczow.csv: kolumna wmin (minuty walki – waga przycięć w walce w tygodniach, porównaniu zmian i teście A/B).
# v55 (13.12.2026, COD Godmode 1.27.4): przycięcia w walce (Raport v36 – bez lobby, intro, ładowania i pierwszej minuty na mapie) w dzienniku,
#     w $script:przycMecze (p50w, sekW) i w historia_meczow.csv (p50w – na godzinę walki).
# v54 (13.12.2026, COD Godmode 1.27.3): historia_meczow.csv – kolumna p50h (przycięcia ≥50 ms w meczu na godzinę gry z generatorem) dla
#     testu A/B.
# v53 (12.12.2026, COD Godmode 1.27.1): ikona przy zegarze w stylu ikon systemowych (biały obrys pocisku, kropka stanu); przy jasnym
#     pasku zadań wariant z ciemnym obrysem (Get-PlikIkony, godmode_*_jasny.ico).
# v52 (11.12.2026, COD Godmode 1.27.0): plik łącza – kolumny „przyc_rodzaj” (rodzaj przycięć w oknie: silnik gry:karta:wyświetlanie,
#     Klatki v19) i „dpc” (przerwania sterowników: najbardziej obciążony rdzeń, %); w dzienniku rodzaj przycięć w grze i przerwania
#     sterowników w sesji; programy w tle przypięte do rdzeni oszczędnych, gdy włączone (Ustawienia → Tryb gry, optTloE).
# v51 (10.12.2026, COD Godmode 1.26.0): programy w tle w trybie wydajności Windows na czas gry (Start-/Stop-TloOszczedne – rdzenie E
#     dla tła, rdzenie P dla gry; nowe procesy z listy dopisywane co 60 s) i skan startowy gry: proces System z migawki systemu co ~5 s,
#     po końcu skanu (najpewniej antycheat) wpis w dzienniku i dźwięk (Ustawienia → Tryb gry).
# v50 (10.12.2026, COD Godmode 1.25.1): na podsumowanie procesu System czeka do 15 s (w krótkiej sesji 10.12 o 18:48 pomocnik zapisał
#     je sekundę po 8-sekundowym czekaniu).
# v49 (10.12.2026, COD Godmode 1.25.0): na końcu sesji wpis „Proces System w sesji” – podsumowanie diagnostyki pomocnika v3
#     (ile procesora zajmował proces System i w których sterownikach startują jego wątki); tylko gdy pomocnik v3 prowadził sesję.
# v48 (10.12.2026, COD Godmode 1.24.0): plik łącza ma kolumnę „tlo” (skoki procesora i dysku programów w tle z próbki strażnika) –
#     przycięcia w meczach łączone z programem w tle („program w tle 5 (MsMpEng 3, Discord 2)” w dzienniku i raporcie).
# v47 (09.12.2026, COD Godmode 1.23.3): kontrola przed startem nie uznaje już stałego ×3 (ani innego mnożnika) za błąd generatora
#     klatek – liczy się, że generator jest włączony; mnożnik pilnuje wzorzec (Kontrola).
# v46 (09.12.2026, COD Godmode 1.23.2): wpis „Strażnik w tle” w dzienniku czytelny (lista skoków była zagnieżdżona przez @()),
#     koniec sesji pomocnika opisany zgodnie z prawdą (prośba wysłana – wynik w dzienniku ikony).
# v45 (09.12.2026, COD Godmode 1.23.0): optymalizacja na czas gry – nadrzędne zadanie trybu gry: Tryb własny Legion (Legion Toolkit)
#     i tryb zasilania Windows „Najlepsza wydajność” przy starcie (Start-OptymalizacjaGry), po grze powrót do poprzednich
#     (Stop-OptymalizacjaGry; po awarii – Strażnik v9); przerwana sesja przekazuje, do czego wrócić.
# v44 (08.12.2026, COD Godmode 1.22.0): pomocnik systemowy na czas gry (Start-/Stop-PomocnikSesja – Windows Update, indeksowanie, Wi-Fi
#      przy kablu wg Ustawień; cofnięcie w finally, a po awarii przez Strażnika); procesy w tle próbkowane co ok. 20 s (strażnik w trakcie
#      gry: skoki procesora i dysku → historia tlo_skoki, wpis „Strażnik w tle” z radą w dzienniku).
# v43 (05.12.2026, COD Godmode 1.21.0): test A/B ustawień – po kontroli ustawień sprawdza, czy gra ma już wartość B testu
#      (Update-TestABZastosowany, Statystyki v34); od tej chwili mecze liczą się jako wariant B.
# v42.1 (05.12.2026, COD Godmode 1.20.3): szybszy start trybu gry – seria pingów kontroli przed startem w tle od początku (Statystyki v33.3,
#      ok. 1,8 s mniej przed uruchomieniem gry); typy C# (CodGm.Okna, CodDarkColors, Win32.Fg, Win32.Mem) kompilowane raz do DLL
#      (Add-TypeCache) zamiast przy każdym starcie – bez kompilatora C# w tle tuż przed i w trakcie uruchamiania gry.
# v42 (05.12.2026, COD Godmode 1.20.1): jedna ikona przy zegarze – przy starcie trybu gry przez kilka sekund były dwie (ikona
#      programu chowała się dopiero po zapisie pliku stanu), a po grze ikona programu wracała już w trakcie panelu końcowego.
#      Teraz znacznik „ikona trybu gry” (nazwany mutex Local\COD_Godmode_TrybGryIkona – tylko istnienie) od utworzenia ikony do jej
#      schowania; przed pokazaniem ikony tryb gry czeka (maks. 2,5 s), aż ikona programu się schowa (Zasobnik v17).
# v41 (05.12.2026, COD Godmode 1.20.0): karta wyniku do udostępnienia – przycisk „Udostępnij” w panelu końcowym: ten sam panel
#      bez przycisków, tagów i rady, z datą i adresem strony projektu, jako PNG w Obrazy\COD Godmode, kopia w schowku (Ctrl+V na
#      Discordzie / Reddicie), obrazek otwierany od razu. Bez nazwy komputera i danych osobistych.
# v40 (04.12.2026, COD Godmode 1.19.0): karty AMD i Intel – dane karty z Windows (Statystyki v33), brak odczytu (np. moc w W) jako „—”
#      zamiast 0 / -1, sterownik z nazwą producenta, opóźnienie bez Reflexa opisane „od myszy do obrazu”, kontrola grafiki bez
#      wymogu DLSS FG i Reflex na kartach innych niż NVIDIA.
# v39 (03.12.2026, COD Godmode 1.17.0): gra ze Steama, z Battle.net albo z aplikacji Xbox – start przez platformę gry (Start-CodGra),
#      teksty z nazwą platformy, okno Steam po grze i stan Steama po awarii tylko dla gry ze Steama.
# v38 (02.12.2026, COD Godmode 1.16.0): język PL / EN (menu i dymek ikony trybu gry, panele i nakładka – Jezyk_COD.ps1);
#      dla każdego komputera – nazwa komputera z BIOS zamiast „Legion Pro 7i”, kafel i linia
#      „Zasilanie” (zasilacz / bateria, limit mocy karty) bez Legion Toolkit, chłodzenie bez „krzywej Legion”, teksty o Starlinku
#      tylko u jego użytkowników, cel klatek z limitu gry (Get-EtykietaCelu) zamiast stałego „240 Hz”.
# v37 (01.12.2026, COD Godmode 1.13.0): punkt kontrolny sesji co 10 min (Save-PunktSesji), tagi sesji w panelu końcowym.
# v36 (01.12.2026, COD Godmode 1.12.0): awaria gry w meczu czy przy wyjściu (mecz z pomiarów łącza kończy się ≤45 s przed
#      awarią = w meczu); zapis do historia_awarii.csv z wersją sterownika i gry; komunikat po awarii z właściwym momentem.
# v35 (29.11.2026, COD Godmode 1.10.0): plakietka paneli z konkretnym powodem (np. „Karta 87 °C”, reszta w podtytule), progi
#      w przebiegach kafli (ping 45 ms, karta – próg z Ustawień, klatki – limit 240 Hz), pasek meczów w panelu końcowym (klik → raport
#      na tym meczu), jaśniejsze etykiety: „Dziennik sesji”, „Ustaw wzorzec” z potwierdzeniem. 1.10.1: pamięć karty (VRAM) w sesji
#      (dziennik, uwaga w panelu końcowym przy ≥95%), zdarzenia zasilania bez błędu „brak zdarzenia” w każdym obiegu pętli.
# v34 (29.11.2026, COD Godmode 1.9.0): ustawienia z okna Ustawień – progi ikony (ping, temperatura karty), raport od razu po sesji,
#      czas panelu końcowego; drugie kliknięcie ikony zamyka otwarty panel; podgląd na żywo po najechaniu na ikonę (jak Legion Toolkit).
# v33 (29.11.2026, COD Godmode 1.8.1 – audyt): bez zapytań WMI (Win32_Process) o procesy gry i launchera – usługa WMI otwierała
#      wtedy proces gry, żeby odczytać ścieżkę i linię poleceń. Teraz lista z migawki systemu (NtQuerySystemInformation: PID, nazwa,
#      czas startu – bez otwierania procesów): sprzątanie po awarii, wykrycie ponownego startu gry, gra zamykająca się w tle.
#      Launcher COD rozpoznawany po ukrytym oknie „Ricochet Service Manager” (bez odczytu ścieżki). Brak migawki = nic nie ruszamy.
# v32 (29.11.2026): nowa ikona COD Godmode – złoty pocisk (ikona przy zegarze z kropką stanu z folderu ikony; ikona gry tylko jako zapas);
#      tytuły paneli bez powtórzonej nazwy (nagłówek „COD Godmode”), gra w podtytule.
# v31 (29.11.2026): ikona przy zegarze = ikona gry MW4 (z cod.exe) + kropka stanu w rogu (zapas: ikony COD Godmode z folderu ikony).
# v30 (29.11.2026): COD Godmode – nowa nazwa w panelach, ikonie i podpowiedziach; ikona przy zegarze ze stanem (kropka: zielona =
#      sesja, żółta = uwaga, czerwona = brak łącza); -Dolacz: gra uruchomiona bez trybu gry (np. ze Steama) – program przy zegarze
#      (Zasobnik_COD.ps1) włącza tryb gry w trakcie, bez kontroli ustawień i bez Steama; krótkie komunikaty jako powiadomienia Windows
#      (przez program przy zegarze); panel końcowy z werdyktem (240 Hz i opóźnienie względem oczekiwanego); wentylatory MAX z Ustawień.
# v29 (28.11.2026): przyczyny przycięć w meczach (karta 95–100%, limit mocy, rdzeń CPU, ping) w dzienniku i Doradcy; historia wersji
#      (Statystyki v19) – zapis także na końcu sesji, porównanie meczów lekkich / ciężkich przed i po ostatniej zmianie (dziennik, panel końcowy).
# v28 (28.11.2026): przycięcia liczone tylko w meczach – ten sam podział na mecze co w raporcie (bez menu, lobby, rozgrzewki,
#      ekranów ładowania); na żywo co ~3 min (Graj w tle ma priorytet Idle), na końcu sesji dokładnie; kafel „przyc. w meczach”.
# v27 (28.11.2026): sieć bez Starlinka (np. Wi-Fi u znajomych) – przerwy opisane jako Wi-Fi / router tej sieci, bez odczytu anteny;
#      uczciwy trend – mecze lekkie / ciężkie (karta ≥95% przez ≥30% meczu), historia meczów (historia_meczow.csv), trend względem
#      wyniku oczekiwanego przy tym samym miksie meczów; licznik kontroli: audio 3–4 klucze (z mikrofonem Windows).
# v26.4 (27.11.2026): Kontrola v4 pilnuje urządzenia audio gry (sekcja "audio" wzorca, np. Arctis) – w liczniku kontroli jako 3 klucze.
# v26.3 (27.11.2026): w dzienniku zegar pracujących rdzeni P i ograniczenie wydajności CPU przez Windows (Statystyki v16) oraz
#        przycięcia w samej grze (Klatki v16 – okna z działającym generatorem); panel na żywo pokazuje „przyc. w grze”, próg ostrzeżenia 25/h.
# v26: trend – średnia z 5 poprzednich sesji (≥20 min, z pomiarem klatek) oraz najlepszy / najsłabszy mecz tej sesji
function Get-TrendSesji([string]$PominPlik) {
    try {
        $r = @(Read-HistoriaSesji | Where-Object { $_.fps_limit_proc -and ([string]$_.plik_lacza -ne $PominPlik) -and ((ConvertTo-Liczba $_.minuty) -ge 20) -and (([int](ConvertTo-Liczba $_.fps_limit) -eq $script:CelBezFg) -eq ((Get-FpsLimit) -eq $script:CelBezFg)) } | Select-Object -Last 5)
        if ($r.Count -lt 3) { return $null }
        $sr = { param($p) $v = @($r | ForEach-Object { ConvertTo-Liczba $_.$p } | Where-Object { $null -ne $_ }); if ($v.Count) { [Math]::Round(($v | Measure-Object -Average).Average, 1) } else { $null } }
        [pscustomobject]@{ n = $r.Count; lim = (& $sr 'fps_limit_proc'); lat = (& $sr 'opozn_sr') }
    } catch { return $null }
}
function Get-Strzalka($Teraz, $Srednia, [double]$Prog) { if ($null -eq $Teraz -or $null -eq $Srednia) { return '' }; $d = [double]$Teraz - [double]$Srednia; if ($d -ge $Prog) { return '▲' }; if ($d -le -$Prog) { return '▼' }; return '=' }
# v27: mecze (typ „mecz” z wynikiem 240 Hz) z pliku łącza – Get-MeczeZCsv z Raport_COD.ps1 (ta sama segmentacja co w raporcie)
function Get-MeczeZPliku([string]$Plik, [double]$Limit) {
    if (-not $Plik -or -not (Test-Path $Plik)) { return @() }
    if (-not $script:meczeSb) {
        $ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 'Raport_COD.ps1'), [ref]$null, [ref]$null)
        $fn = $ast.Find({ param($a) $a -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $a.Name -eq 'Get-MeczeZCsv' }, $true)
        if (-not $fn) { return @() }
        $script:meczeSb = [scriptblock]::Create($fn.Extent.Text + "`r`nGet-MeczeZCsv `$args[0] `$args[1] `$null")
    }
    $wM = @(& $script:meczeSb $Plik $Limit | Where-Object { $_ -and $_.typ -eq 'mecz' -and $null -ne $_.lim })
    try { $wM = @(Set-ZmianyInstancji $wM (Split-Path $Plik -Leaf)) } catch {}   # v63: DMZ – inst = 1
    return $wM
}
# v27: ciężki mecz = karta ≥95% przez ≥30% gry w meczu (z danych 24–28.11: lekkie 3–28%, ciężkie 32–54%)
# v28: przycięcia ≥50 ms tylko w meczach – suma okien z generatorem w odcinkach „mecz” (Get-MeczeZCsv: p50g, sekG) → $script:przycMecze
function Update-PrzycMeczy([switch]$Koniec) {
    try {
        if (-not $script:netCsv -or -not (Test-Path $script:netCsv)) { return }
        $k0 = $null; try { $k0 = Get-KlatkiSummary } catch {}
        $lim = $(if ($k0 -and $k0.limit) { [double]$k0.limit } else { 237 })
        $mm = @(Get-MeczeZPliku $script:netCsv $lim)
        $p = 0; $sek = 0.0; $pz = @{}; $pt = @{}; $pW = 0; $sekW = 0.0; $jestW = $false
        foreach ($m in $mm) {
            if ($null -ne $m.p50g -and $null -ne $m.sekG) { $p += [int]$m.p50g; $sek += [double]$m.sekG }
            if ($null -ne $m.p50w -and $null -ne $m.sekW -and [double]$m.sekW -ge 60) { $pW += [int]$m.p50w; $sekW += [double]$m.sekW; $jestW = $true }   # v55: przycięcia w walce; v60: tylko mecze z ≥1 min walki (jak historia meczów)
            if ($m.przycz) { foreach ($kz in @($m.przycz.Keys)) { $pz[$kz] = [int]$pz[$kz] + [int]$m.przycz[$kz] } }   # v29: przyczyny przycięć
            if ($m.przTlo) { foreach ($kz in @($m.przTlo.Keys)) { $pt[$kz] = [int]$pt[$kz] + [int]$m.przTlo[$kz] } }   # v48: które programy w tle
        }
        $script:przycMecze = @{ p50 = $p; sek = $sek; n = $mm.Count; t = (Get-Date); lim = $lim; koniec = [bool]$Koniec; mecze = $mm; przycz = $(if ($pz.Count) { $pz } else { $null }); przTlo = $(if ($pt.Count) { $pt } else { $null })
                                p50w = $(if ($jestW) { $pW } else { $null }); sekW = $(if ($jestW) { $sekW } else { $null }) }   # v55
    } catch {}
}
# v29: „karta 95–100% 8, limit mocy karty 3, bez związku 2” – przyczyny przycięć w meczach (jedno przycięcie może mieć kilka)
function Format-PrzyczM($P, $T) {   # v48: $T – programy w tle (nazwa → liczba przycięć)
    if (-not $P) { return '' }
    $nz = [ordered]@{ gpu = 'karta 95–100%'; moc = 'limit mocy karty'; cpu = 'rdzeń CPU 95%+'; ping = 'skok pingu'; sl = 'utrata Starlink'; tlo = 'program w tle'; dpc = 'przerwania sterowników' }   # v52: dpc
    $tN = $(if ($T -and $T.Count) { ' (' + ((@($T.Keys) | Sort-Object { - [int]$T[$_] } | Select-Object -First 4 | ForEach-Object { '{0} {1}' -f $_, [int]$T[$_] }) -join ', ') + ')' } else { '' })
    $cz = @(@($nz.Keys | Where-Object { [int]$P[$_] -gt 0 } | Sort-Object { - [int]$P[$_] }) | ForEach-Object { ('{0} {1}' -f $nz[$_], [int]$P[$_]) + $(if ($_ -eq 'tlo') { $tN } else { '' }) })
    if ([int]$P['bez'] -gt 0) { $cz += ('bez związku {0}' -f [int]$P['bez']) }
    $rk = @(); foreach ($kz in @(@('kp', 'silnik gry'), @('kk', 'karta'), @('kw', 'wyświetlanie'))) { if ([int]$P[$kz[0]] -gt 0) { $rk += ('{0} {1}' -f $kz[1], [int]$P[$kz[0]]) } }   # v52: rodzaj klatki
    if ($rk.Count) { $cz += ('rodzaj klatki: ' + ($rk -join ', ')) }
    return ($cz -join ', ')
}
function Get-RodzajMeczu($m) { if ($null -ne $m.gu95 -and [double]$m.gu95 -ge 30) { return 'ciezki' }; return 'lekki' }
$meczeHistPath = Join-Path $PSScriptRoot 'historia_meczow.csv'
$meczeHistCols = @('plik_lacza', 'data', 'od', 'do', 'min', 'rodzaj', 'lim', 'lat', 'real', 'gu', 'gu95', 'p50h', 'p50w', 'wmin', 'p50p')   # v54: p50h; v55: p50w; v56: wmin; v58: p50p
function Add-MeczeHistoria([string]$Plik, $Mecze) {
    $leaf = Split-Path $Plik -Leaf
    if ((Test-Path $meczeHistPath) -and @(Import-Csv $meczeHistPath -Delimiter ';' -Encoding UTF8 | Where-Object { $_.plik_lacza -eq $leaf }).Count) { return }
    foreach ($m in @($Mecze)) {
        $od = [DateTimeOffset]::FromUnixTimeMilliseconds([long]$m.od).ToLocalTime(); $do = [DateTimeOffset]::FromUnixTimeMilliseconds([long]$m.do).ToLocalTime()
        Write-CsvRow $meczeHistPath $meczeHistCols @{ plik_lacza = $leaf; data = $od.ToString('yyyy-MM-dd'); od = $od.ToString('HH:mm'); do = $do.ToString('HH:mm'); min = (Format-Ms $m.min)
            rodzaj = (Get-RodzajMeczu $m); lim = $m.lim; lat = (Format-Ms $m.lat); real = (Format-Ms $m.real); gu = (Format-Ms $m.gu); gu95 = $m.gu95
            p50h = $(if ($null -ne $m.p50g -and [double]$m.sekG -ge 60) { Format-Ms ([double]$m.p50g * 3600.0 / [double]$m.sekG) } else { '' })   # v54
            p50w = $(if ($null -ne $m.p50w -and [double]$m.sekW -ge 60) { Format-Ms ([double]$m.p50w * 3600.0 / [double]$m.sekW) } else { '' })   # v55
            wmin = $(if ($null -ne $m.p50w -and [double]$m.sekW -ge 60) { Format-Ms ([double]$m.sekW / 60.0) } else { '' })   # v56: minuty walki
            p50p = $(if ($null -ne $m.p50 -and $null -ne $m.p50g -and [double]$m.min -ge 5) { Format-Ms ([Math]::Max(0.0, [double]$m.p50 - [double]$m.p50g) * 60.0 / [double]$m.min) } else { '' }) }   # v58: przy mapie i menu (okna bez generatora) na godzinę meczu
    }
}
# v27: historia meczów z poprzednich sesji (≥20 min) – raz, gdy pliku jeszcze nie ma (najwyżej 8 sesji)
function Initialize-MeczeHistoria([string]$PominPlik, [double]$Limit) {
    if (Test-Path $meczeHistPath) { return }
    $ses = @(Read-HistoriaSesji | Where-Object { $_.plik_lacza -and $_.plik_lacza -ne $PominPlik -and (ConvertTo-Liczba $_.minuty) -ge 20 } | Select-Object -Last 8)
    foreach ($r in $ses) { $p = Join-Path $netDir $r.plik_lacza; if (Test-Path $p) { try { Add-MeczeHistoria $p (Get-MeczeZPliku $p $Limit) } catch {} } }
}
# v27: trend względem wyniku oczekiwanego przy tym samym miksie meczów (średnie lekkich i ciężkich z ostatnich 20 meczów każdego rodzaju)
function Get-TrendMeczy($Mecze, [string]$PominPlik) {   # v67 (2.0.0): ostatnie 20 meczów z tym samym mnożnikiem generatora – bez podziału na lekkie i ciężkie
    if (-not (Test-Path $meczeHistPath) -or -not @($Mecze).Count) { return $null }
    $Mecze = @($Mecze | Where-Object { -not $_.inst }); if (-not $Mecze.Count) { return $null }   # v63: bez zmian instancji
    $fgT = Get-FgTeraz; $fgS = @{}; foreach ($x in @(Read-HistoriaSesji)) { if ($x.plik_lacza) { $fgS[[string]$x.plik_lacza] = Get-FgSesji $x } }
    $h = @(Merge-MeczeWiersze @(Import-Csv $meczeHistPath -Delimiter ';' -Encoding UTF8) | Where-Object { $_.plik_lacza -ne $PominPlik -and ($fgT -eq 0 -or [int]$fgS[[string]$_.plik_lacza] -eq 0 -or [int]$fgS[[string]$_.plik_lacza] -eq $fgT) } | Select-Object -Last 20)
    $vl = @($h | ForEach-Object { ConvertTo-Liczba $_.lim } | Where-Object { $null -ne $_ }); $vo = @($h | ForEach-Object { ConvertTo-Liczba $_.lat } | Where-Object { $null -ne $_ }); if ($vl.Count -lt 3) { return $null }
    $suma = 0.0; $sM = 0.0; foreach ($m in $Mecze) { $suma += [double]$m.min; $sM += [double]$m.min * [double]$m.lim }; if ($suma -le 0) { return $null }
    [pscustomobject]@{ limM = [Math]::Round($sM / $suma, 1); lim = [Math]::Round(($vl | Measure-Object -Average).Average, 1); lat = $(if ($vo.Count) { [Math]::Round(($vo | Measure-Object -Average).Average, 1) } else { $null }); n = $Mecze.Count; nH = $vl.Count }
}
# v29: mecze lekkie / ciężkie przed (ostatnie 20 każdego rodzaju) i po ostatniej zmianie wersji – do 14 dni od zmiany (historia_wersji.csv)
function Get-PorownanieWersji {
    if (-not (Test-Path $histWersjiPath) -or -not (Test-Path $meczeHistPath)) { return $null }
    $hw = @(Import-Csv $histWersjiPath -Delimiter ';' -Encoding UTF8 | Where-Object { $_.od -and $_.poprzednia } | ForEach-Object { $t = $null; try { $t = [datetime]::ParseExact([string]$_.od, 'yyyy-MM-dd HH:mm', $statIc) } catch {}; if ($t) { [pscustomobject]@{ t = $t; sk = [string]$_.skladnik; w = [string]$_.wersja; p = [string]$_.poprzednia; opis = [string]$_.opis } } } | Sort-Object t)
    if (-not $hw.Count) { return $null }
    $v = $hw[-1]; if (((Get-Date) - $v.t).TotalDays -gt 14) { return $null }
    $hm = @(Merge-MeczeWiersze @(Import-Csv $meczeHistPath -Delimiter ';' -Encoding UTF8) | ForEach-Object { $t = $null; try { $t = [datetime]::ParseExact("$($_.data) $($_.od)", 'yyyy-MM-dd HH:mm', $statIc) } catch {}; if ($t) { [pscustomobject]@{ t = $t; pl = [string]$_.plik_lacza; r = [string]$_.rodzaj; min = (ConvertTo-Liczba $_.min); lim = (ConvertTo-Liczba $_.lim); lat = (ConvertTo-Liczba $_.lat) } } })
    $po = @($hm | Where-Object { $_.t -ge $v.t }); if (-not $po.Count) { return $null }
    $sr = { param($l, $p) $s = 0.0; $wg = 0.0; foreach ($m in $l) { if ($null -ne $m.$p) { $q = $(if ($m.min) { [double]$m.min } else { 1.0 }); $s += [double]$m.$p * $q; $wg += $q } }; if ($wg -gt 0) { $s / $wg } else { $null } }
    $cz = @(); $czK = @()
    foreach ($q in @(, @('', 'mecze'))) {   # v67: bez podziału na lekkie i ciężkie
        $fgT = Get-FgTeraz; $fgS = @{}; foreach ($x in @(Read-HistoriaSesji)) { if ($x.plik_lacza) { $fgS[[string]$x.plik_lacza] = Get-FgSesji $x } }; $tenFg = { param($m) $f0 = [int]$fgS[$m.pl]; $fgT -eq 0 -or $f0 -eq 0 -or $f0 -eq $fgT }   # v67.1: bez sesji na innym mnożniku (np. test ×2)
        $a = @($hm | Where-Object { $_.t -lt $v.t -and (& $tenFg $_) } | Select-Object -Last 20); $b = @($po | Where-Object { & $tenFg $_ })
        if ($a.Count -lt 3 -or $b.Count -lt 1) { continue }
        $la = & $sr $a 'lim'; $lb = & $sr $b 'lim'; $oa = & $sr $a 'lat'; $ob = & $sr $b 'lat'
        if ($null -eq $la -or $null -eq $lb) { continue }
        $cz += ('{0}: {8} {1}% vs {2}% przed {3} ({4} vs {5} {6}){7}' -f $q[1], [int][Math]::Round($lb), [int][Math]::Round($la), (Get-Strzalka $lb $la 3), $b.Count, $a.Count, (Get-Odmiana $a.Count 'mecz' 'mecze' 'meczów'), $(if ($null -ne $oa -and $null -ne $ob) { ', opóźn. ' + (Format-Ms $ob) + ' vs ' + (Format-Ms $oa) + ' ms' } else { '' }), (Get-EtykietaCelu))
        $czK += ('{0} {1}% vs {2}% {3}' -f $q[1], [int][Math]::Round($lb), [int][Math]::Round($la), (Get-Strzalka $lb $la 3))
    }
    if (-not $cz.Count) { return $null }
    $naz = @{ sterownik = $(if ($script:statOk) { try { 'Sterownik ' + (Get-ProducentKarty) } catch { 'Sterownik NVIDIA' } } else { 'Sterownik NVIDIA' }); gra = 'Aktualizacja gry'; windows = 'Windows'; grafika = 'Grafika' }[$v.sk]   # v40
    $ver = if ($v.sk -eq 'grafika') { $(if ($v.opis) { $v.opis } else { 'zmienione ustawienia' }) } else { "$($v.p) → $($v.w)" }
    [pscustomobject]@{ sk = $v.sk; tekst = ('{0} {1} (od {2:dd.MM HH:mm}): {3}' -f $naz, $ver, $v.t, ($cz -join ' · ')); krotko = ('{0}{1}: {2}' -f $naz, $(if ($v.sk -eq 'grafika') { '' } else { ' ' + $v.w }), ($czK -join ' · ')) }
}
function Get-MeczeSesji([double]$Limit, $Mecze = $null) {
    try {
        if (-not $script:netCsv -or -not (Test-Path $script:netCsv)) { return $null }
        $m = @(if ($null -ne $Mecze) { $Mecze } else { Get-MeczeZPliku $script:netCsv $Limit })   # v33: jeden mecz = tablica (było „Mecze: 21” – liczba kluczy)
        $nI = @($m | Where-Object { $_.inst }).Count; $m = @($m | Where-Object { -not $_.inst }); $inT = $(if ($nI) { ' · ' + $nI + ' ' + (Get-Odmiana $nI 'zmiana' 'zmiany' 'zmian') + ' instancji' } else { '' })   # v63
        if (-not $m.Count) { return $null }
        $godz = { param($x) [DateTimeOffset]::FromUnixTimeMilliseconds([long]$x.od).ToLocalTime().ToString('HH:mm') }
        $opis = { param($x) "$(Get-EtykietaCelu) $($x.lim)%" + $(if ($null -ne $x.lat) { ", $(([string]$x.lat).Replace('.', ',')) ms" } else { '' }) }
        if ($m.Count -eq 1) { return ('Mecz: 1 · {0}' -f (& $opis $m[0])) + $inT }   # v67
        $best = $m | Sort-Object @{ e = { [double]$_.lim }; Descending = $true }, @{ e = { if ($null -ne $_.lat) { [double]$_.lat } else { 999 } } } | Select-Object -First 1
        $worst = $m | Sort-Object @{ e = { [double]$_.lim } }, @{ e = { if ($null -ne $_.lat) { -[double]$_.lat } else { 0 } } } | Select-Object -First 1
        return ('Mecze: {0} · najlepszy {1} – {2} · najsłabszy {3} – {4}' -f $m.Count, (& $godz $best), (& $opis $best), (& $godz $worst), (& $opis $worst)) + $inT
    } catch { return $null }
}
function Close-PoAwariiGry([string]$Etap) {
    if ($Etap -eq 'okna') {
        if (-not (Get-Process -Name $script:crashNames -ErrorAction SilentlyContinue)) { return }
        $n = Close-OknaProcesow $script:crashNames   # v20: tylko WM_CLOSE (jak kliknięcie X) – bez zamykania siłą
        if ($n) { Log "Po awarii: okno zgłaszania błędu COD zamknięte (okien: $n)" }
    } else {
        $czas = if ($script:awaria) { $script:awaria.czas } else { Get-Date }
        $grajace = { @(Get-Process -Name $codNames -ErrorAction SilentlyContinue | Where-Object { -not $script:zombie.ContainsKey([int]$_.Id) }).Count -gt 0 }
        if (-not (& $grajace)) {   # v22.1: ślad w dzienniku, że pozostałości zniknęły bez pomocy
            $st = $null; try { $st = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).RunningAppID } catch {}
            Log ('Po awarii: proces gry i launcher COD zamknęły się same{0}' -f $(if ((Get-PlatformaId) -ne 'steam') { '' } elseif ([string]$st -eq '1938090') { ' (Steam jeszcze pokazuje grę jako uruchomioną)' } else { ' – Steam widzi grę jako zamkniętą' }))   # v39
            Show-KomunikatPoAwarii   # v26 (v26.2: po wpisie w dzienniku – wynik sprzątania zawsze zapisany)
            return
        }
        $nowe = @(Get-ProcesyMigawka $codNames | Where-Object { $null -eq $_.CreationDate -or $_.CreationDate -gt $czas.AddSeconds(5) })   # v33: bez WMI; czas nieznany = traktuj jak nową grę (nic nie zamykamy)
        if ($nowe.Count) { Log 'Po awarii: gra uruchomiona ponownie – pozostałości po awarii zostawione'; return }
        $n = Close-OknaProcesow $codNames
        for ($i = 0; $i -lt 10 -and (& $grajace); $i++) { Start-Sleep -Seconds 1 }
        if (-not (& $grajace)) { Log 'Po awarii: COD HQ zamknięty po raporcie'; Show-KomunikatPoAwarii; return }
        $zost = @(Find-PozostalosciAwarii (Get-PidyAwarii $czas.AddMinutes(-1)))   # bez zamykania siłą
        if ($zost.Count) {
            $nL = 0; if (-not (& $grajace)) { $nL = Close-LauncherPoAwarii }   # v22: tylko gdy nie działa żadna inna gra
            if ($nL -and (Wait-ZnikniecieZombie 20)) {
                $st = $null; try { $st = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).RunningAppID } catch {}
                Log ('Po awarii: launcher COD zamknięty normalnie – proces gry po awarii ({0}) zniknął{1}' -f ($zost -join ', '), $(if ((Get-PlatformaId) -ne 'steam' -or [string]$st -eq '1938090') { '' } else { ', Steam widzi grę jako zamkniętą' }))   # v39
                Show-KomunikatPoAwarii   # v26 (v26.2: po wpisie w dzienniku – wynik sprzątania zawsze zapisany)
                return
            }
            Log ('Po awarii: proces gry po awarii ({0}) jeszcze jest{1} – nie zamykam go siłą (to zawiesza go do restartu komputera, testy 14.11); do tego czasu platforma gry nie uruchomi gry, a tryb gry przy następnym starcie spróbuje ponownie i poczeka' -f ($zost -join ', '), $(if ($nL) { ' mimo zamknięcia launchera' } else { ' (launcher bez okna do zamknięcia)' }))
            try { Hud 'GRA SIĘ ZAMYKA' 'warn' @(,@('GRA PO AWARII', 'JESZCZE SIĘ ZAMYKA', 'warn')) 'TRYB GRY POCZEKA PRZY NASTĘPNYM STARCIE' 10 } catch {}
        } else {
            Log "Po awarii: COD HQ nie zamknął się (okien: $n), a dziennik Windows nie wskazuje procesu po awarii – zostawiony"
        }
    }
}
# v39: platforma gry (Statystyki_COD.ps1: Get-CodPlatforma); bez modułu Statystyki – Steam jak dotąd
function Get-PlatformaId { try { if (Get-Command Get-CodPlatforma -ErrorAction SilentlyContinue) { return [string](Get-CodPlatforma).id } } catch {}; return 'steam' }
if (-not (Get-Command Get-NazwaPlatformy -ErrorAction SilentlyContinue)) { function Get-NazwaPlatformy([switch]$Duza) { 'Steam' } }
function Start-GraPlatformy {
    if (Get-Command Start-CodGra -ErrorAction SilentlyContinue) { try { Log (Start-CodGra) } catch { Log ('Start gry przez platformę: ' + $_.Exception.Message) }; return }
    Start-Process 'steam://rungameid/1938090'
    Log 'Call of Duty: uruchamianie przez Steam'
}
# v19 (14.11.2026): okno Steam, które pokazało się w trakcie trybu gry (np. biblioteka po wyjściu z gry), wraca do zasobnika.
# Tylko główne okno o tytule „Steam”, którego nie było widać przed startem gry; inne okna Steam (np. konflikt synchronizacji) zostają.
# WM_CLOSE na głównym oknie Steam = chowanie do zasobnika – Steam działa dalej; gdyby jednak się zamknął, uruchamiamy go w tle.
$script:steamStart = $null
function Get-OknaSteam {
    $script:stPidy = @{}; foreach ($p in @(Get-Process -Name 'steam', 'steamwebhelper' -ErrorAction SilentlyContinue)) { $script:stPidy[[uint32]$p.Id] = $true }
    $script:stLista = New-Object System.Collections.Generic.List[object]
    if (-not $script:stPidy.Count) { return @() }
    $cb = [CodGm.Okna+EnumProc]{ param($h, $l) $q = [uint32]0; [void][CodGm.Okna]::GetWindowThreadProcessId($h, [ref]$q)
        if ($script:stPidy.ContainsKey($q) -and [CodGm.Okna]::IsWindowVisible($h)) { $sb = New-Object System.Text.StringBuilder 256; [void][CodGm.Okna]::GetWindowText($h, $sb, 256); if ($sb.Length) { $script:stLista.Add([pscustomobject]@{ h = [string]$h; hw = $h; t = $sb.ToString() }) } }; $true }
    [void][CodGm.Okna]::EnumWindows($cb, [IntPtr]::Zero)
    return $script:stLista.ToArray()
}
function Hide-NoweOknaSteam {
    if ($null -eq $script:steamStart) { return }
    if ((Get-PlatformaId) -ne 'steam') { return }   # v39: gra z Battle.net / aplikacji Xbox – okna Steam nie ruszamy
    $znane = @{}; foreach ($o in @($script:steamStart)) { $znane[$o.h] = $true }
    $nowe = @(Get-OknaSteam | Where-Object { -not $znane.ContainsKey($_.h) })
    if (-not $nowe.Count) { return }
    $glowne = @($nowe | Where-Object { $_.t -eq 'Steam' })
    foreach ($o in $glowne) { [void][CodGm.Okna]::PostMessage($o.hw, 0x10, [IntPtr]::Zero, [IntPtr]::Zero) }
    if ($glowne.Count) {
        Start-Sleep -Seconds 2
        if (-not (Get-Process -Name 'steam' -ErrorAction SilentlyContinue)) {
            try { $se = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamExe; Start-Process $se -ArgumentList '-silent'; Log 'Po grze: Steam uruchomiony ponownie w tle' } catch {}
        }
        Log 'Po grze: okno Steam schowane do zasobnika (Steam działa dalej)'
        foreach ($o in $glowne) { $znane[$o.h] = $true }
    }
    $inne = @($nowe | Where-Object { $_.t -ne 'Steam' })
    if ($inne.Count) { Log ('Po grze: inne okna Steam zostawione: ' + (($inne | ForEach-Object { $_.t }) -join ', ')) }
    $script:steamStart = @($script:steamStart) + @($nowe)   # drugi raz już ich nie ruszamy
    return ($glowne.Count -gt 0)
}
# v16: ile procesora zużyły własne narzędzia trybu gry (ten skrypt, Klatki, Strażnik, PresentMon) – % całego CPU w sesji
function Get-ObciazenieNarzedzi([datetime]$Od) {
    try {
        $sek = ((Get-Date) - $Od).TotalSeconds; if ($sek -lt 60) { return $null }
        $rdz = [Environment]::ProcessorCount; $czesci = @(); $suma = 0.0
        # v33: z migawki systemu (bez WMI, które przy okazji otwierało proces gry). Klatki i Strażnik = nasze PowerShelle (conhost → powershell);
        # Strażnik startuje przed grą, Klatki – gdy gra działa (czas zapisany przy starcie Klatek)
        $all = @([CodGm.Procesy]::Wszystkie()); $kCzas = $(try { $script:klatki.czas } catch { $null })
        $lista = @(); foreach ($x in $all) { if ($x.Id -eq [uint32]$PID) { $lista += , @('tryb gry', $x) } elseif ($x.Nazwa -like 'PresentMon-*') { $lista += , @('PresentMon', $x) } }   # PresentMon-*: nasz pomiar, nie PresentMonService od Intela
        foreach ($x in (Get-PomocnicyPs $all)) { $lista += , @($(if ($kCzas -and $x.Start -ge $kCzas.AddSeconds(-2)) { 'Klatki' } else { 'Strażnik' }), $x) }
        foreach ($el in $lista) {
            $n = $el[0]; $x = $el[1]
            $p = [double]$x.Cpu / 1e7 / $sek / $rdz * 100
            $suma += $p; $czesci += ('{0} {1:0.00}%' -f $n, $p)
        }
        return ('Narzędzia trybu gry w sesji: {0:0.00}% całego CPU ({1})' -f $suma, ($czesci -join ' · ')).Replace('.', ',')
    } catch { return $null }
}

# --- Plik stanu: wykrycie przerwanej sesji i drugiego uruchomienia ---
$stanPath = Join-Path $PSScriptRoot 'Graj_COD.stan.json'
$prev = $null; $prevAlive = $false; $linPoprzednia = $null
if (-not $TestStatus -and (Test-Path $stanPath)) {
    try { $prev = [IO.File]::ReadAllText($stanPath) | ConvertFrom-Json } catch { $prev = $null }
    if ($prev) {
        try { $pp = Get-CimInstance Win32_Process -Filter "ProcessId=$([int]$prev.pid)" -ErrorAction SilentlyContinue; if ($pp -and $pp.CommandLine -match 'Graj_COD\.ps1') { $prevAlive = $true } } catch {}
        if ($prevAlive) {
            Log 'Tryb gry już działa – drugie uruchomienie pominięte'
            Hud 'JUŻ AKTYWNY' 'warn' @(,@('TRYB GRY', ('DZIAŁA OD ' + ([datetime]$prev.start).ToString('HH:mm')), 'warn')) 'DRUGIE URUCHOMIENIE POMINIĘTE' 4
            exit
        }
        Log ('UWAGA: poprzednia sesja (start ' + ([datetime]$prev.start).ToString('yyyy-MM-dd HH:mm') + ') została przerwana – nie zakończyła się poprawnie')
        $linPoprzednia = @('POPRZEDNIA SESJA', ('PRZERWANA · ' + ([datetime]$prev.start).ToString('dd.MM HH:mm')), 'warn')
    }
}

# --- Ikona w zasobniku (status + ręczne zakończenie) ---
$codExe = 'C:\Program Files (x86)\Steam\steamapps\common\Call of Duty HQ\cod.exe'
try { if ($script:statOk) { $peX = [string](Get-CodPlatforma).exe; if ($peX -and (Test-Path $peX)) { $codExe = $peX } } } catch {}   # v39: Steam, Battle.net albo aplikacja Xbox
if (-not (Test-Path $codExe)) {   # COD_goodmode: gra w innej bibliotece Steam (np. D:\SteamLibrary)
    try {
        $gmSteam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath -replace '/', '\'
        $gmBib = @($gmSteam) + @([regex]::Matches([IO.File]::ReadAllText((Join-Path $gmSteam 'steamapps\libraryfolders.vdf')), '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' })
        foreach ($gmB in $gmBib) { $gmK = Join-Path $gmB 'steamapps\common\Call of Duty HQ\cod.exe'; if (Test-Path $gmK) { $codExe = $gmK; break } }
    } catch {}
}
# v42: jedna ikona przy zegarze – znacznik „ikona trybu gry” (nazwany mutex, tylko istnienie, bez blokowania); ikona programu przy
#      zegarze (Zasobnik v17) chowa się, gdy go widzi, i wraca, gdy zniknie (schowanie ikony trybu gry albo koniec procesu)
$script:znacznikIkony = $null
if (-not $TestStatus) { try { $script:znacznikIkony = New-Object System.Threading.Mutex($false, 'Local\COD_Godmode_TrybGryIkona') } catch {} }
function Remove-ZnacznikIkony { if ($script:znacznikIkony) { try { $script:znacznikIkony.Dispose() } catch {}; $script:znacznikIkony = $null } }
function Wait-IkonaProgramuSchowana {   # v42: maks. 2,5 s – aż ikona programu przy zegarze się schowa (bez dwóch ikon naraz)
    if (-not $script:znacznikIkony) { return }
    $m = $null; try { if (-not [System.Threading.Mutex]::TryOpenExisting('Local\COD_Godmode_Zasobnik', [ref]$m)) { return }; $m.Dispose() } catch { return }
    for ($i = 0; $i -lt 25; $i++) {
        $e = $null; try { if ([System.Threading.EventWaitHandle]::TryOpenExisting('Local\COD_Godmode_ZasobnikSchowany', [ref]$e)) { $e.Dispose(); return } } catch { return }
        Start-Sleep -Milliseconds 100
    }
    Log 'Ikona przy zegarze: ikona programu nie schowała się w 2,5 s – pokazuję ikonę trybu gry'
}
$tray = New-Object System.Windows.Forms.NotifyIcon
try { $tray.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($codExe) } catch { $tray.Icon = [System.Drawing.SystemIcons]::Application }
# v30: ikona COD Godmode ze stanem (kropka w środku celownika): sesja / uwaga / brak łącza; brak plików = ikona gry jak dotąd
function Get-PlikIkony([string]$Stan) {   # v53: ikona przy zegarze w stylu systemowym – przy jasnym pasku zadań wariant z ciemnym obrysem (zapas: zwykła)
    if ($null -eq $script:ikonySuf) { $script:ikonySuf = ''; try { if ((Get-ItemPropertyValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'SystemUsesLightTheme' -ErrorAction Stop) -eq 1) { $script:ikonySuf = '_jasny' } } catch {} }
    $p = Join-Path $PSScriptRoot ('ikony\godmode_' + $Stan + $script:ikonySuf + '.ico')
    if ($script:ikonySuf -and -not (Test-Path $p)) { $p = Join-Path $PSScriptRoot ('ikony\godmode_' + $Stan + '.ico') }
    return $p
}
$script:ikony = @{}
foreach ($ikN in 'sesja', 'uwaga', 'brak') { $ikP = Get-PlikIkony $ikN; if (Test-Path $ikP) { try { $script:ikony[$ikN] = New-Object System.Drawing.Icon($ikP, [System.Windows.Forms.SystemInformation]::SmallIconSize) } catch {} } }   # v32: złoty pocisk
if (-not $script:ikony.Count -and (Get-Command New-IkonaStanuGry -ErrorAction SilentlyContinue)) {   # v31 jako zapas: ikona gry + kropka stanu
    foreach ($ikS in @(@('sesja', '#2EE66B'), @('uwaga', '#FFC400'), @('brak', '#FF3B30'))) { $ikI = New-IkonaStanuGry $codExe $ikS[1]; if ($ikI) { $script:ikony[$ikS[0]] = $ikI } }
}
if (-not $script:ikony.Count) { foreach ($ikN in 'sesja', 'uwaga', 'brak') { $ikP = Get-PlikIkony $ikN; if (Test-Path $ikP) { try { $script:ikony[$ikN] = New-Object System.Drawing.Icon($ikP, [System.Windows.Forms.SystemInformation]::SmallIconSize) } catch {} } } }
if ($script:ikony.sesja) { try { $tray.Icon = $script:ikony.sesja } catch {} }   # v32: od razu złoty pocisk
$script:ikonaStan = $null; $script:ikonaKand = $null; $script:ikonaIle = 0
function Set-IkonaStanu([string]$Stan, [switch]$Od) {
    if (-not $script:ikony.ContainsKey($Stan)) { return }
    if (-not $Od -and $Stan -ne 'brak') {   # zmiana dopiero po 2 pomiarach z rzędu (bez migania); brak łącza – od razu
        if ($script:ikonaKand -ne $Stan) { $script:ikonaKand = $Stan; $script:ikonaIle = 1 } else { $script:ikonaIle++ }
        if ($script:ikonaIle -lt 2) { return }
    }
    if ($script:ikonaStan -eq $Stan) { return }
    try { $tray.Icon = $script:ikony[$Stan]; $script:ikonaStan = $Stan } catch {}
}
Set-IkonaStanu 'sesja' -Od
$tray.Text = (Tr 'COD Godmode – aktywny')
$script:stopRequested = $false
$script:suspendEnd = $false
$script:sessionLive = $false
$script:showHud = $false
$script:hudAnchor = $null

# Ciemne menu w stylu HUD
if (-not ('CodDarkColors' -as [type])) {
    try {
$kolSrc = @'
using System.Drawing;
using System.Windows.Forms;
public class CodDarkColors : ProfessionalColorTable {
    static readonly Color Bg = Color.FromArgb(14, 15, 17);
    static readonly Color Sel = Color.FromArgb(30, 44, 34);
    static readonly Color Acc = Color.FromArgb(46, 230, 107);
    public override Color ToolStripDropDownBackground { get { return Bg; } }
    public override Color ImageMarginGradientBegin { get { return Bg; } }
    public override Color ImageMarginGradientMiddle { get { return Bg; } }
    public override Color ImageMarginGradientEnd { get { return Bg; } }
    public override Color MenuBorder { get { return Acc; } }
    public override Color MenuItemBorder { get { return Acc; } }
    public override Color MenuItemSelected { get { return Sel; } }
    public override Color MenuItemSelectedGradientBegin { get { return Sel; } }
    public override Color MenuItemSelectedGradientEnd { get { return Sel; } }
    public override Color MenuItemPressedGradientBegin { get { return Sel; } }
    public override Color MenuItemPressedGradientEnd { get { return Sel; } }
    public override Color SeparatorDark { get { return Color.FromArgb(52, 56, 62); } }
    public override Color SeparatorLight { get { return Bg; } }
}
'@
        if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'CodDarkColors' $kolSrc @('System.Windows.Forms', 'System.Drawing')) }   # v42.1: raz do DLL
        if (-not ('CodDarkColors' -as [type])) { Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition $kolSrc }
    } catch {}
}
$cWhite = [System.Drawing.Color]::FromArgb(240, 240, 240); $cDim = [System.Drawing.Color]::FromArgb(185, 190, 198)
$cOk = [System.Drawing.Color]::FromArgb(46, 230, 107); $cWarn = [System.Drawing.Color]::FromArgb(255, 196, 0)
$monoName = if ([System.Drawing.FontFamily]::Families | Where-Object Name -eq 'Cascadia Mono') { 'Cascadia Mono' } else { 'Consolas' }
$fontHdr  = New-Object System.Drawing.Font('Bahnschrift', 11, [System.Drawing.FontStyle]::Bold)
$fontMono = New-Object System.Drawing.Font($monoName, 9)
$fontItem = New-Object System.Drawing.Font('Bahnschrift', 10)

$menu = New-Object System.Windows.Forms.ContextMenuStrip
try { $menu.Renderer = New-Object System.Windows.Forms.ToolStripProfessionalRenderer((New-Object CodDarkColors)) } catch {}
$menu.ShowImageMargin = $false
$menu.BackColor = [System.Drawing.Color]::FromArgb(14, 15, 17); $menu.ForeColor = $cWhite
function New-MenuLabel($text, $font, $color) {
    $l = New-Object System.Windows.Forms.ToolStripLabel($text)
    $l.Font = $font; $l.ForeColor = $color; $l.Margin = New-Object System.Windows.Forms.Padding(8, 2, 10, 2)
    [void]$menu.Items.Add($l); return $l
}
$miHdr = New-MenuLabel 'COD GODMODE  ·  AKTYWNY' $fontHdr $cOk
$miStat = [ordered]@{}
foreach ($k in 'czas','gra','ping','przerwy','gpu','gsesja','csesja','sync','tydz','bench') { $miStat[$k] = New-MenuLabel '' $fontMono $cDim }
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
$miHud = $menu.Items.Add('Pokaż panel statusu (HUD)'); $miHud.Font = $fontItem; $miHud.ForeColor = $cWhite
$miHud.add_Click({ $script:hudAnchor = $null; $script:showHud = $true })
$miLog = $menu.Items.Add('Otwórz dziennik trybu gry'); $miLog.Font = $fontItem; $miLog.ForeColor = $cWhite
$miLog.add_Click({ try { Start-Process notepad.exe -ArgumentList ('"' + $log + '"') } catch {} })
$miRap = $menu.Items.Add('Raport sesji (przeglądarka)'); $miRap.Font = $fontItem; $miRap.ForeColor = $cWhite
$miRap.add_Click({ try { [void][Win32.Fg]::AllowSetForegroundWindow([uint32]::MaxValue) } catch {}; if ($script:statOk) { Start-Raport -Otworz } })
$miRef = $menu.Items.Add('Ustaw ostatni benchmark jako wzorzec'); $miRef.Font = $fontItem; $miRef.ForeColor = $cWhite; $miRef.Visible = $false
$miRef.add_Click({
    try {
        if ($script:lastBench -and (Set-BenchRef $script:lastBench.b)) {
            Log ('Benchmark: nowy wzorzec – ' + $script:lastBench.plik)
            $script:lastBench.c = Compare-Benchmark $script:lastBench.b (Get-BenchRef); $script:lastBench.opis = Get-BenchOpis $script:lastBench.b $script:lastBench.c
        }
    } catch {}
})
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
$item = $menu.Items.Add('Zakończ tryb gry (przywróć OneDrive i iCloud)'); $item.Font = $fontItem; $item.ForeColor = $cWarn
$item.add_Click({ $script:stopRequested = $true })
$menu.add_Opening({ try { Update-TrayStatus } catch {} })
$menu.add_Opened({ $script:hudAnchor = $menu.Bounds; $script:showHud = $true })
$tray.add_MouseClick({ param($s, $e) if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { try { Hide-CodPodglad } catch {}; $zam = $false; try { $zam = Close-CodPanel } catch {}; if (-not $zam) { $script:hudAnchor = $null; $script:showHud = $true } } })   # v34: drugie kliknięcie zamyka panel
if ($script:panelOk) {
    # v7: prawy klik = nowy panel (status na żywo + przyciski) zamiast starego menu
    $tray.add_MouseUp({ param($s, $e) if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Right) { try { Hide-CodPodglad } catch {}; $zam = $false; try { $zam = Close-CodPanel } catch {}; if (-not $zam) { $script:hudAnchor = $null; $script:showHud = $true } } })
} else {
    $tray.ContextMenuStrip = $menu
    $menu.add_Opening({ try { Convert-TrMenu $menu.Items } catch {} })   # v38: język
}
# v34: podgląd na żywo po najechaniu na ikonę – wartości z kafli panelu na żywo + sprzęt (bez ponownego liczenia meczów)
function Get-PodgladSesji {
    $m = $null; try { $m = Get-PanelStatusModel } catch {}
    $w = @()
    if ($sessionStart) { $w += @{ l = 'Czas sesji'; v = ('{0:h\:mm\:ss}' -f ((Get-Date) - $sessionStart)); u = ''; st = 'ok' } }
    foreach ($k in @($m.kafle)) { if ($k -and $k.l) { $w += @{ l = [string]$k.l; v = [string]$k.v; u = [string]$k.u; st = $(if ($k.st) { [string]$k.st } else { 'ok' }) } } }
    $sek = @(@{ n = 'Sesja'; w = $w })
    try { foreach ($x in @(Get-CodPodgladSprzet)) { if ($x.n -ne 'Sieć') { $sek += $x } } } catch {}
    return @{ tytul = 'COD Godmode · na żywo'; stan = $(if ($m -and $m.stan) { [string]$m.stan } else { 'ok' }); stanTekst = $(if ($m -and $m.stanTekst) { [string]$m.stanTekst } else { 'Aktywny' }); sekcje = $sek; stopka = 'Klik: panel na żywo · Zakończ w panelu' }
}
if ($script:panelOk -and -not $TestStatus) { try { Register-CodPodglad $tray { Get-PodgladSesji } } catch { Log ('Podgląd ikony: ' + $_.Exception.Message) } }
if ($script:panelOk) { try { [void](Initialize-PodgladNat) } catch {} }   # v35: odczyt pamięci karty (VRAM) w statystykach GPU
Wait-IkonaProgramuSchowana   # v42
$tray.Visible = $true

# --- Zdarzenia zasilania (uśpienie / wybudzenie) ---
$script:powerEvt = $false
try { Register-ObjectEvent -InputObject ([Microsoft.Win32.SystemEvents]) -EventName PowerModeChanged -SourceIdentifier 'CodPower' -ErrorAction Stop | Out-Null; $script:powerEvt = $true }
catch { Log ('Zdarzenia zasilania niedostępne – ' + $_.Exception.Message) }

function Handle-PowerEvents {
    if (-not $script:powerEvt) { return }
    foreach ($ev in @(Get-Event -ErrorAction SilentlyContinue | Where-Object { $_.SourceIdentifier -eq 'CodPower' })) {   # v35: bez błędu „brak zdarzenia” co obieg pętli (616× na sesję w diagnostyce)
        $mode = [string]$ev.SourceEventArgs.Mode
        Remove-Event -EventIdentifier $ev.EventIdentifier -ErrorAction SilentlyContinue
        if ($mode -eq 'Suspend') {
            if (Test-Game) { Log 'System: USYPIANIE w trakcie gry – po wybudzeniu gra straci połączenie z serwerem (tryb offline)' }
            else {
                Log 'System: usypianie – gra zamknięta, kończę tryb gry przed uśpieniem'
                $script:suspendEnd = $true
            }
        } elseif ($mode -eq 'Resume') { Log 'System: wybudzenie' }
    }
}

# Uśpienie / hibernacja: ten laptop (nowoczesne wstrzymywanie) nie zgłasza tego aplikacjom, więc wykrywamy lukę w czasie pętli
$script:lastTick = $null; $script:poWybudzeniu = $false
function Handle-Wybudzenie([double]$sek, [datetime]$od) {
    try { $net.last = Get-Date } catch {}
    # Potwierdzenie w dzienniku systemu (luka bez uśpienia = chwilowe przyduszenie skryptu przy pełnym obciążeniu CPU – nic nie kończymy)
    $uspienie = $false
    try { $uspienie = [bool](Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power', 'Microsoft-Windows-Power-Troubleshooter'; Id = 42, 107, 1; StartTime = $od.AddSeconds(-5) } -MaxEvents 1 -ErrorAction SilentlyContinue) } catch {}
    if (-not $uspienie) { Log ('Tryb gry: pętla wstrzymana {0:N0} s bez uśpienia systemu (chwilowe pełne obciążenie CPU) – działam dalej' -f $sek); return }
    if (Test-Game) { Log ('System: wybudzenie po {0:N0} s przerwy (uśpienie / hibernacja) – gra działa, ale mogła stracić połączenie z serwerem' -f $sek) }
    else {
        Log ('System: wybudzenie po {0:N0} s przerwy (uśpienie / hibernacja) – gra zamknięta, kończę tryb gry' -f $sek)
        $script:poWybudzeniu = $true; $script:suspendEnd = $true
    }
}

function Wait-Seconds([int]$s) {
    $end = [DateTime]::UtcNow.AddSeconds($s)
    do {
        $nowU = [DateTime]::UtcNow
        if ($script:lastTick -and ($nowU - $script:lastTick).TotalSeconds -gt 30) { try { Handle-Wybudzenie ($nowU - $script:lastTick).TotalSeconds $script:lastTick.ToLocalTime() } catch {} }
        $script:lastTick = $nowU
        try { [System.Windows.Forms.Application]::DoEvents() } catch { Log ('Zdarzenie w tle: ' + $_.Exception.Message) }
        Handle-PowerEvents
        if ($script:showHud) { $script:showHud = $false; try { Show-StatusHud } catch { Log ('Status HUD: ' + $_.Exception.Message) } }
        if ($script:zamknijGre -eq 'pytaj') { try { Show-PytanieZamknijGre } catch { $script:zamknijGre = $null; Log ('Zamknij grę: ' + $_.Exception.Message) } }   # v26
        if ($script:benchHudPending -and $script:statOk -and -not (Test-GameForeground)) {   # wynik benchmarku: gdy gra zejdzie z pierwszego planu
            $script:benchHudPending = $false; try { Show-BenchHud } catch { Log ('Benchmark HUD: ' + $_.Exception.Message) }
        }
        if ($script:stopRequested -or $script:suspendEnd) { return }
        $ms = 250; try { if ($menu.Visible) { $ms = 30 } } catch {}   # menu w zasobniku otwarte → płynna obsługa myszy
        Start-Sleep -Milliseconds $ms
    } while ([DateTime]::UtcNow -lt $end)
}

# --- Ping ---
$script:pinger = New-Object System.Net.NetworkInformation.Ping
function Ping-Once([string]$h, [int]$t = 1000) {
    try { $r = $script:pinger.Send($h, $t); if ($r.Status -eq 'Success') { return [int]$r.RoundtripTime } } catch {}
    return $null
}
function Get-Ping {
    foreach ($h in '1.1.1.1', '8.8.8.8') {
        $t = @(); for ($i = 0; $i -lt 3; $i++) { $r = Ping-Once $h 800; if ($r -ne $null) { $t += $r } }
        if ($t.Count -gt 0) { return [int][Math]::Round(($t | Measure-Object -Average).Average) }
    }
    return $null
}

# --- Dziennik łącza (w trakcie gry, co ~5 s) ---
$netDir = Join-Path $PSScriptRoot 'logi_lacza'
$netCsv = $null
$net = @{ n = 0; gwOk = 0; gwSum = 0; gwMax = 0; inOk = 0; inSum = 0; inMax = 0; spikes = 0; outages = 0; outSec = 0.0; outGw = 0; downStart = $null; downGw = $false; last = $null; siec = $null }
# v27: sieć bez Starlinka = nazwa sieci bez „Starlink” albo antena nie odpowiedziała ani razu przez pierwszą minutę
function Test-BezStarlinka { if (-not (Test-MaStarlink)) { return $false }; return ((($net.siec) -and ([string]$net.siec -notmatch '(?i)starlink')) -or ([int]$net.n -ge 12 -and [int]$net.gwOk -eq 0)) }
function Start-NetLog {
    try {
        New-Item -ItemType Directory -Force -Path $netDir | Out-Null
        $script:netCsv = Join-Path $netDir ('lacze_{0:yyyyMMdd_HHmm}.csv' -f (Get-Date)); $script:przycMecze = $null   # v28
        [IO.File]::WriteAllText($script:netCsv, "czas;antena_ms;internet_ms;gpu_c;gpu_w;gpu_mhz;gpu_proc;gpu_limit;cpu_proc;cpu_rdzen_maks;cpu_p_mhz;cpu_gra_proc;fps;fps_low1;przyc50;opozn_ms;prawdz_fps;tlo;przyc_rodzaj;dpc`r`n", $utf8)   # v48: tlo; v52: przyc_rodzaj, dpc
    } catch { $script:netCsv = $null }
    $net.last = Get-Date
    try { $net.siec = [string](Get-NetConnectionProfile -ErrorAction Stop | Where-Object { [string]$_.IPv4Connectivity -eq 'Internet' } | Select-Object -First 1).Name } catch {}   # v27
    if ($script:statOk) { try { [void](Start-GpuTelemetry) } catch {}; try { [void](Start-CpuTelemetry) } catch {} }   # czarna skrzynka GPU (NVML) + CPU (liczniki Windows) – od startu gry
    if ($script:statOk) { try { [void](Start-Klatki $PID) } catch {} }   # v8: klatki z meczu (PresentMon, osobny proces o niskim priorytecie)
}
function Probe-Net {
    $now = Get-Date
    if ($net.last) {
        $gap = ($now - $net.last).TotalSeconds
        if ($gap -gt 40) { Log ('Wykryto przerwę w pracy systemu (uśpienie/wstrzymanie) – {0:N0} s; gra mogła stracić połączenie' -f $gap) }
    }
    $net.last = $now
    $gw = Ping-Once '192.168.100.1' 500                   # antena Starlink (sieć lokalna)
    $in = Ping-Once '1.1.1.1'
    if ($in -eq $null) { $in = Ping-Once '8.8.8.8' }          # drugi cel, żeby pojedynczy zgubiony pakiet nie liczył się jako przerwa
    $net.n++
    $net.lastIn = $in; $net.lastGw = $gw
    $gS = $null; $cS = $null; $fS = $null
    if ($script:statOk) {
        try { $gS = Add-GpuSample; Note-GraTryb } catch {}; try { $cS = Add-CpuSample } catch {}
        try { $fS = Read-Klatki $gS; Note-KlatkiZbieg $fS $in $gS $cS } catch {}   # v8: klatki z ostatnich 5 s
        try { Add-HistPunkt $in $gS $cS $fS } catch {}
        $script:tloLicz++; if (($script:tloLicz % 4) -eq 1) { try { Add-TloSample ([bool]($gS -and $gS.u -ge 50)) } catch {} }   # v8: procesor w tle; v44: co ~20 s (skoki)
    }
    $przycTeraz = ($script:statOk -and $script:klatki.wl -and (-not $script:przycMecze -or ((Get-Date) - $script:przycMecze.t).TotalSeconds -ge 180))   # v28: po zapisie wiersza
    $script:goraco = $(if ($gS -and $gS.t -ge $script:progTemp) { [int]$script:goraco + 1 } else { 0 })   # v66: uwaga dopiero po 3 odczytach z rzędu (15 s)
    try { Set-IkonaStanu $(if ($net.downStart -or $null -eq $in) { 'brak' } elseif (($in -gt $script:progPing) -or $script:goraco -ge 3) { 'uwaga' } else { 'sesja' }) } catch {}   # v30; v34: progi z Ustawień
    if (-not $script:CodPodgladWl) { try { $tray.Text = ('COD Godmode · {0} · ping {1}' -f $(if ($sessionStart) { '{0:hh\:mm}' -f ((Get-Date) - $sessionStart) } else { '--' }), $(if ($in -ne $null) { "$in ms" } else { 'BRAK' })) } catch {} }   # v34: przy podglądzie bez natywnego dymka
    if ($gw -ne $null) { $net.gwOk++; $net.gwSum += $gw; if ($gw -gt $net.gwMax) { $net.gwMax = $gw } }
    if ($in -ne $null) { $net.inOk++; $net.inSum += $in; if ($in -gt $net.inMax) { $net.inMax = $in }; if ($in -gt 150) { $net.spikes++ } }
    if ($script:netCsv) {
        try { [IO.File]::AppendAllText($script:netCsv, ('{0:HH:mm:ss};{1};{2}' -f $now, $(if ($gw -ne $null) { $gw } else { 'brak' }), $(if ($in -ne $null) { $in } else { 'brak' })) + $(if ($script:statOk) { (Format-GpuCsv $gS) + (Format-CpuCsv $cS) + (Format-KlatkiCsv $fS) } else { ';;;;;;;;;;;;;;' }) + ';' + $(if ($script:statOk -and $script:tlo.wiersz) { $tw = [string]$script:tlo.wiersz; $script:tlo.wiersz = ''; $tw -replace '[;\r\n]', ' ' } else { '' }) + $(if ($script:statOk) { (Format-RodzajCsv $fS) + (Format-DpcCsv $cS) } else { ';;' }) + "`r`n", $utf8) } catch {}   # v48: kolumna tlo; v52: przyc_rodzaj, dpc
    }
    if ($przycTeraz) { Update-PrzycMeczy }   # v28: przycięcia w meczach na żywo (co ~3 min)
    if ($script:statOk -and ((Get-Date) - [datetime]$script:tDiag).TotalMinutes -ge 5) { $script:tDiag = Get-Date; try { Save-BledyCiche 'tryb gry' } catch {} }   # v33
    if ($in -eq $null) {
        if (-not $net.downStart) {
            $net.downStart = $now; $net.downGw = ($gw -eq $null)
            Log ('Łącze: PRZERWA – brak internetu' + $(if (Test-BezStarlinka) { " (sieć bez Starlinka: $($net.siec) – Wi-Fi albo router tej sieci)" } elseif ($gw -eq $null) { ' (antena Starlink też nie odpowiada → problem lokalny: kabel / router / hub / zasilanie anteny)' } else { ' (antena odpowiada → przerwa po stronie Starlinka: satelity / przeszkody / sieć Starlink)' }))
        }
    } elseif ($net.downStart) {
        $dur = ($now - $net.downStart).TotalSeconds
        $net.outages++; $net.outSec += $dur; if ($net.downGw) { $net.outGw++ }
        Log ('Łącze: przywrócone po {0:N0} s' -f $dur)
        $net.downStart = $null
    } elseif ($in -gt 150) {
        Log ("Łącze: skok opóźnienia – internet $in ms (antena $(if ($gw -ne $null) { "$gw ms" } else { 'brak' }))")
    }
}
# v51 (1.26.0): skan startowy gry – proces System (PID 4) z migawki systemu, bez otwierania procesów; logika w Step-SkanStartowy (Statystyki)
$script:skanStart = $null; $script:skanStartDzw = $null
function Update-SkanStartowy {
    $s = $script:skanStart; if (-not $s -or $s.wynik) { return }
    if (-not (Initialize-Migawka)) { $s.wynik = 'blad'; return }
    $p = $null; foreach ($x in [CodGm.Procesy]::Wszystkie()) { if ($x.Id -eq 4) { $p = $x; break } }
    if (-not $p) { return }
    $t = Get-Date
    if ($null -ne $s.cpu -and $s.t) {
        $dt = ($t - $s.t).TotalSeconds
        if ($dt -gt 0.5) {
            $proc = ([double]($p.Cpu - $s.cpu) / 10000.0) / ($dt * 1000.0) * 100.0
            $r = Step-SkanStartowy $s $proc $dt $t
            if ($r -eq 'gotowe') {
                Log ('Skan startowy gry zakończony – proces System zajmował rdzeń przez ' + ([string][Math]::Round(($t - $s.od).TotalMinutes, 1)).Replace('.', ',') + ' min (najpewniej antycheat); można zaczynać mecz')
                if ($s.dzwiek) { try { $wav = Join-Path $env:WINDIR 'Media\Windows Notify System Generic.wav'; if (Test-Path $wav) { $script:skanStartDzw = New-Object System.Media.SoundPlayer $wav; $script:skanStartDzw.Play() } else { [System.Media.SystemSounds]::Asterisk.Play() } } catch {} }
                try { if (-not $script:CodPodgladWl) { $tray.Text = 'COD Godmode · skan startowy zakończony – można grać' } } catch {}
            } elseif ($r -eq 'brak') { Log 'Skan startowy gry: bez długiego obciążenia procesu System w pierwszych 10 min' }
        }
    }
    $s.cpu = $p.Cpu; $s.t = $t
}
# --- Status na żywo (menu w zasobniku + panel HUD) ---
function Get-Status {
    $g = Get-Process -Name $codNames -ErrorAction SilentlyContinue | Sort-Object { if ($_.ProcessName -eq 'cod') { 1 } else { 0 } } | Select-Object -First 1
    $gra = if (-not $g) { if ($sessionStart) { 'ZAMKNIĘTA' } else { 'URUCHAMIANIE' } } else {
        switch ($g.ProcessName) { 'sp26-cod' { Get-GraNazwa 'sp26-cod' } 'cod25-cod' { 'BLACK OPS 7' } 'cod24-cod' { 'BLACK OPS 6' } default { 'COD HQ' } } }
    $czas = if ($sessionStart) { $d = (Get-Date) - $sessionStart; '{0:00}:{1:00}:{2:00}' -f [int][Math]::Floor($d.TotalHours), $d.Minutes, $d.Seconds } else { '--:--:--' }
    $inAvg = if ($net.inOk) { [int]($net.inSum / $net.inOk) } else { $null }
    $ping = if ($net.n -eq 0) { 'POMIAR PO STARCIE GRY' } elseif ($net.lastIn -ne $null) { "$($net.lastIn) MS · ŚR. $inAvg MS" } else { "BRAK ODPOWIEDZI · ŚR. $inAvg MS" }
    $przerwyN = $net.outages + $(if ($net.downStart) { 1 } else { 0 })
    $przerwySec = $net.outSec + $(if ($net.downStart) { ((Get-Date) - $net.downStart).TotalSeconds } else { 0 })
    $przerwy = if ($net.downStart) { 'TRWA PRZERWA · ' + ('{0:N0} S' -f ((Get-Date) - $net.downStart).TotalSeconds) } elseif ($przerwyN -gt 0) { '{0} · {1:N0} S' -f (Get-Przerwy $przerwyN), $przerwySec } else { 'BRAK' }
    $gpu = 'BRAK ODCZYTU'
    $gNow = $null; if ($script:statOk) { try { $gNow = Read-GpuNow } catch {} }   # w trakcie gry: wprost ze sterownika (NVML)
    if ($gNow -and $gNow.t -ge 0 -and $gNow.w -ge 0 -and $gNow.c -ge 0) { $gpu = '{0:0}°C · {1:0} W · {2:0} MHZ' -f $gNow.t, $gNow.w, $gNow.c }
    elseif ($gNow) { $czG = @(); if ($gNow.t -ge 0) { $czG += ('{0:0}°C' -f $gNow.t) }; if ($gNow.w -ge 0) { $czG += ('{0:0} W' -f $gNow.w) }; if ($gNow.c -ge 0) { $czG += ('{0:0} MHZ' -f $gNow.c) }; if ($gNow.u -ge 0) { $czG += ('{0:0}%' -f $gNow.u) }; if ($czG.Count) { $gpu = $czG -join ' · ' } }   # v40: AMD / Intel – bez mocy w W
    else {
    try {
        $q = (& nvidia-smi --query-gpu=temperature.gpu,power.draw,clocks.gr --format=csv,noheader,nounits 2>$null | Select-Object -First 1)
        if ($q) { $v = $q -split ',\s*'; $ic = [Globalization.CultureInfo]::InvariantCulture; $gpu = '{0:0}°C · {1:0} W · {2:0} MHZ' -f [double]::Parse($v[0].Trim(), $ic), [double]::Parse($v[1].Trim(), $ic), [double]::Parse($v[2].Trim(), $ic) }
    } catch {}
    }
    $gsesja = ''; $csesja = ''; $tydz = ''; $bench = ''; $benchStan = 'ok'; $linGs = $null; $linOb = $null; $linCs = $null; $linB = $null
    if ($script:statOk) {
        try { $gsesja = Format-GpuSesjiMenu; $linGs = Get-LiniaGpuSesji; $linOb = Get-LiniaObcGpu } catch {}
        try { $csesja = Format-CpuSesjiMenu; $linCs = Get-LiniaCpuSesji } catch {}
        try {
            $curMin = if ($sessionStart) { ((Get-Date) - $sessionStart).TotalMinutes } else { 0 }
            $curPing = if ($net.inOk) { [int]($net.inSum / $net.inOk) } else { $null }
            $tydz = Format-Podsumowanie7 (Get-Podsumowanie7 $curMin $curPing)
        } catch {}
        try { if ($script:lastBench) { $bench = $script:lastBench.opis.tekst; $benchStan = $script:lastBench.opis.stan; $linB = Get-LiniaBench } } catch {}
    }
    $sync = if ($oneDriveWasRunning -or $iCloudWasRunning -or $phoneWasRunning) { 'WSTRZYMANA' } else { 'BRAK AKTYWNEJ' }
    $state = if ($net.downStart) { 'warn' } elseif ($przerwyN -gt 0) { 'warn' } else { 'ok' }
    $chip  = if ($net.downStart) { 'BRAK ŁĄCZA' } elseif ($przerwyN -gt 0) { 'UWAGA' } else { 'AKTYWNY' }
    $linie = @(
        @('CZAS SESJI', $czas, 'ok'),
        @('GRA', $gra, $(if ($g) { 'ok' } else { 'dim' })),
        @('PING (TERAZ · ŚREDNI)', $ping, $(if ($net.n -gt 0 -and $net.lastIn -eq $null) { 'warn' } else { 'ok' })),
        @('PRZERWY ŁĄCZA', $przerwy, $(if ($przerwyN -gt 0) { 'warn' } else { 'ok' })),
        @('GPU', $gpu, 'ok')
    )
    if ($linGs) { $linie += ,$linGs }
    if ($linOb) { $linie += ,$linOb }
    if ($linCs) { $linie += ,$linCs }
    if ($linB)  { $linie += ,$linB }
    $linie += ,@('SYNCHRONIZACJA W TLE', $sync, 'dim')
    [pscustomobject]@{
        czas = $czas; gra = $gra; ping = $ping; przerwy = $przerwy; gpu = $gpu; sync = $sync; state = $state; chip = $chip
        gsesja = $gsesja; csesja = $csesja; tydz = $tydz; bench = $bench; benchStan = $benchStan
        lines = $linie
    }
}
function Update-TrayStatus {
    $st = Get-Status
    $miHdr.Text = 'COD GODMODE  ·  ' + $st.chip
    $miHdr.ForeColor = if ($st.state -eq 'ok') { $cOk } else { $cWarn }
    $miStat['czas'].Text    = 'Czas sesji   ' + $st.czas
    $miStat['gra'].Text     = 'Gra          ' + $st.gra
    $miStat['ping'].Text    = 'Ping         ' + $st.ping
    $miStat['przerwy'].Text = 'Przerwy      ' + $st.przerwy
    $miStat['gpu'].Text     = 'GPU          ' + $st.gpu
    $miStat['sync'].Text    = 'Synchroniz.  ' + $st.sync
    $miStat['przerwy'].ForeColor = if ($st.przerwy -eq 'BRAK') { $cDim } else { $cWarn }
    $miStat['gsesja'].Text  = 'GPU w sesji  ' + $st.gsesja; $miStat['gsesja'].Visible = [bool]$st.gsesja
    $miStat['csesja'].Text  = 'CPU w sesji  ' + $st.csesja; $miStat['csesja'].Visible = [bool]$st.csesja
    $miStat['tydz'].Text    = '7 dni        ' + $st.tydz;   $miStat['tydz'].Visible = [bool]$st.tydz
    $miStat['bench'].Text   = 'Benchmark    ' + $st.bench;  $miStat['bench'].Visible = [bool]$st.bench
    $miStat['bench'].ForeColor = if ($st.benchStan -eq 'warn') { $cWarn } else { $cDim }
    try { $miRef.Visible = [bool]$script:lastBench } catch {}
    $script:lastStatus = $st
}
function Show-StatusHud {
    if ($script:panelOk) {
        # v7: interaktywny panel na żywo (prawy / lewy klik na ikonę przy zegarze)
        $me = [System.Diagnostics.Process]::GetCurrentProcess(); $prio = $me.PriorityClass
        try { $me.PriorityClass = 'Normal' } catch {}
        $ok = $true
        try { Show-CodPanel -Model (Get-PanelStatusModel) -Seconds 15 -CloseWhenGameForeground -Przyciski (Get-PanelPrzyciski) -Odswiez { Get-PanelStatusModel } }
        catch { $ok = $false; Log ('Panel na żywo: ' + $_.Exception.Message) }
        try { $me.PriorityClass = $prio } catch {}
        try { [System.GC]::Collect(); [void][Win32.Mem]::EmptyWorkingSet($me.Handle) } catch {}
        if ($ok) { return }
    }
    $st = if ($script:lastStatus -and $script:hudAnchor) { $script:lastStatus } else { Get-Status }
    $script:lastStatus = $null
    $me = [System.Diagnostics.Process]::GetCurrentProcess(); $prio = $me.PriorityClass
    try { $me.PriorityClass = 'Normal' } catch {}
    $anchor = if ($script:hudAnchor) { [double]$script:hudAnchor.Left } else { $null }
    if ($script:hudOk) {
        Show-CodHud -Chip $st.chip -State $st.state -Lines $st.lines -Footer ('STATUS NA ŻYWO  ·  ' + (Get-Date).ToString('HH:mm:ss')) -Seconds 6 -CloseWhenGameForeground -AnchorRightPx $anchor
    }
    try { $me.PriorityClass = $prio } catch {}
    try { [System.GC]::Collect(); [void][Win32.Mem]::EmptyWorkingSet($me.Handle) } catch {}
}

function Get-Przerwy([int]$n) { if ($n -eq 1) { '1 PRZERWA' } elseif ($n % 10 -ge 2 -and $n % 10 -le 4 -and ($n % 100 -lt 12 -or $n % 100 -gt 14)) { "$n PRZERWY" } else { "$n PRZERW" } }

# --- v7: modele nowej nakładki (panel na żywo, panel końcowy) ---
function Format-CzasSesji { if (-not $sessionStart) { return '0:00:00' }; $d = (Get-Date) - $sessionStart; '{0}:{1:00}:{2:00}' -f [int][Math]::Floor($d.TotalHours), $d.Minutes, $d.Seconds }
function Get-Wart($v) { if ($null -eq $v) { return '—' }; try { $x = [double]$v; if ($x -lt 0 -or [double]::IsNaN($x)) { return '—' }; return [string][int][Math]::Round($x) } catch { return [string]$v } }
function Format-GhzMale($mhz) { if (-not $mhz) { return '' }; ([Math]::Round([double]$mhz / 1000.0, 1)).ToString('0.0', [Globalization.CultureInfo]::InvariantCulture).Replace('.', ',') + ' GHz' }
function Get-NazwaGry {
    $g = @(); if ($script:statOk) { $g = @($script:graTryby | Where-Object { $_ -ne 'COD HQ' }) }
    if ($g.Count) { return ($g -join ' + ') }
    $p = Get-Process -Name $codNames -ErrorAction SilentlyContinue | Sort-Object { if ($_.ProcessName -eq 'cod') { 1 } else { 0 } } | Select-Object -First 1
    if ($p -and $script:statOk) { $n = Get-GraNazwa $p.ProcessName; if ($n) { return $n } }
    return 'Call of Duty'
}
function Get-Spark([string]$k, [int]$ile) { if ($script:statOk) { try { return (Get-HistSpark $k $ile 40) } catch {} }; return $null }
function Get-KafelSzosty {
    if ($script:lastBench) {
        $b = $script:lastBench.b
        return @{ l = 'Benchmark'; v = $(if ($b.fg) { "$($b.fg)" } else { "$($b.fps)" }); u = 'fps'; st = $script:lastBench.opis.stan
                  s = ("1% low $($b.low1)" + $(if ($script:lastBench.c -and $script:lastBench.c.dLow -ne $null) { ' · ' + (Format-Proc $script:lastBench.c.dLow) } else { '' })) }
    }
    $p7 = $null
    try { $p7 = Get-Podsumowanie7 $(if ($sessionStart) { ((Get-Date) - $sessionStart).TotalMinutes } else { 0 }) $(if ($net.inOk) { [int]($net.inSum / $net.inOk) } else { $null }) } catch {}
    if (-not $p7) { return $null }
    return @{ l = '7 dni'; v = ([Math]::Round($p7.godz, 1)).ToString('0.0', [Globalization.CultureInfo]::InvariantCulture).Replace('.', ','); u = 'h'; st = 'ok'
              s = ("$($p7.sesje) $(Get-Odmiana $p7.sesje 'sesja' 'sesje' 'sesji')" + $(if ($p7.ping) { " · ping $($p7.ping) ms" } else { '' })) }
}
# v35: próg w przebiegu klatek = limit 240 Hz (poza progiem = poniżej limitu) i krótki powód do plakietki
function Get-ProgKlatek($Ks) { if ($Ks -and $Ks.limit -ge 30) { return @{ v = $(if ($Ks.bezFg) { [double]$Ks.limit } else { [Math]::Floor([double]$Ks.limit * 0.93) }); kier = 'dol' } }; return $null }
function Get-PowodKlatek($Ks) { if ($Ks -and (Get-StanKlatek $Ks) -ne 'ok') { return "$(Get-EtykietaCelu $Ks.limit) $($Ks.limPct)%" }; return 'Przycięcia' }
# v35: powody z kafli w stanie uwagi (pole p) – plakietka pokazuje pierwszy, podtytuł pozostałe
function Get-PowodyKafli($Kafle) { return @(@($Kafle) | Where-Object { $_ -and @('warn', 'crit') -contains [string]$_.st -and $_.p } | ForEach-Object { [string]$_.p }) }
# v8: kafel „Klatki” (PresentMon) – na żywo: ostatnie 5 s; po sesji: cały mecz
function Get-KafelKlatki([switch]$NaZywo) {
    $ks = Get-KlatkiSummary
    if ($NaZywo) {
        $fo = $script:klatki.ost
        return @{ l = 'Klatki'; v = (Get-Wart $fo.fps); u = 'fps'; c = '#2EE66B'; spark = (Get-Spark 'fps' 120); prog = (Get-ProgKlatek $ks); p = (Get-PowodKlatek $ks)
                  s = ($(if ([double]$fo.real -gt 0) { "prawdziwe $([int][Math]::Round([double]$fo.real)) · " } else { '' }) + "1% low $([int][Math]::Round([double]$fo.low1))" + $(if ($ks) { $oP = Get-PrzycOcena $ks; " · przyc. $(if ($oP.gdzie) { $oP.gdzie + ' ' } else { '' })$($oP.n)" } else { '' }) + $(if ($ks -and $ks.limPct -ne $null -and $ks.limit -ge 30) { " · $(Get-EtykietaCelu $ks.limit) $($ks.limPct)%" } else { '' }))
                  st = $(if ($ks -and ((Get-PrzycOcena $ks).warn -or (Get-StanKlatek $ks -NaZywo) -ne 'ok')) { 'warn' } else { 'ok' }) }   # v66
    }
    if (-not $ks) { return $null }
    @{ l = 'Klatki'; v = "$(if ($null -ne $ks.fpsG) { $ks.fpsG } else { $ks.fps })"; u = 'fps'; c = '#2EE66B'; spark = (Get-Spark 'fps' 0); prog = (Get-ProgKlatek $ks); p = (Get-PowodKlatek $ks)
       s = ($(if ($ks.real -ne $null) { "prawdziwe $($ks.real) · " } else { '' }) + "1% low $(if ($null -ne $ks.low1G) { $ks.low1G } else { $ks.low1 }) · " + $($oP = Get-PrzycOcena $ks; "przyc. $(if ($oP.gdzie) { $oP.gdzie + ' ' } else { '' })$($oP.n)") + $(if ($ks.limPct -ne $null -and $ks.limit -ge 30) { " · $(Get-EtykietaCelu $ks.limit) $($ks.limPct)%" } elseif ($ks.lat -ne $null) { " · opóźn. $(Format-Ms $ks.lat) ms" } else { '' }))
       st = $(if ((Get-PrzycOcena $ks).warn -or (Get-StanKlatek $ks) -ne 'ok') { 'warn' } else { 'ok' }) }   # v66: norma z ostatnich sesji
}
# v13: kafel „Opóźnienie” (Reflex przez PresentMon) – PRIORYTET: jak najniżej. Na żywo: ostatnie 5 s; po sesji: cały mecz vs poprzednia sesja
function Get-StanOpozn($ms, $Ks) { return (Get-StanOpoznienia $ms $(if ($Ks) { [double]$Ks.limit } else { 0 })) }   # v66
function Get-KafelOpoznienie([switch]$NaZywo) {
    $ks = Get-KlatkiSummary
    if ($NaZywo) {
        $fo = $script:klatki.ost
        if (-not $fo -or [double]$fo.latN -le 0) { return $null }
        return @{ l = 'Opóźnienie'; v = "$([int][Math]::Round([double]$fo.lat))"; u = 'ms'; c = '#FF6FB5'; spark = (Get-Spark 'lat' 120); p = "Opóźnienie $([int][Math]::Round([double]$fo.lat)) ms"
                  s = $(if ($ks -and $ks.lat -ne $null) { "śr. $(Format-Ms $ks.lat) · najgorszy 1% $([int][Math]::Round([double]$ks.lat99))" } elseif ([double]$fo.latWe -gt [double]$fo.latN / 2) { 'od myszy do obrazu' } else { 'od pada do obrazu' })   # v40: bez Reflexa – mysz / klawiatura
                  st = (Get-StanOpozn $(if ($ks -and $ks.lat -ne $null) { $ks.lat } else { [double]$fo.lat }) $ks) }
    }
    if (-not $ks -or $null -eq $ks.lat) { return $null }
    $p = $null; try { $p = Get-PoprzedniaSesja $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' }) } catch {}
    @{ l = 'Opóźnienie'; v = (Format-Ms $ks.lat); u = 'ms'; c = '#FF6FB5'; spark = (Get-Spark 'lat' 0); p = "Opóźnienie $(Format-Ms $ks.lat) ms"
       s = ("najgorszy 1% $([int][Math]::Round([double]$ks.lat99))" + $(if ($p -and $null -ne $p.lat) { " · poprz. $(Format-Ms $p.lat)" } else { '' }))
       st = (Get-StanOpozn $ks.lat $ks) }   # v66: względem normy, nie jednej poprzedniej sesji
}
function Get-PanelStatusModel {
    $gs = $null; $cs = $null; $gNow = $null; $cNow = $null
    if ($script:statOk) { try { $gs = Get-GpuSummary; $cs = Get-CpuSummary; $gNow = Read-GpuNow; $cNow = $cpuS.last; if (-not $gNow) { $gNow = $gpuS.last } } catch {} }
    $inAvg = if ($net.inOk) { [int]($net.inSum / $net.inOk) } else { $null }
    $przerwyN = $net.outages + $(if ($net.downStart) { 1 } else { 0 })
    $rada = $null
    if ($script:statOk -and $sessionStart) { try { $rada = Get-Doradca -Gpu $gs -Cpu $cs -Net $net -Chlodzenie $script:chlodzenieOn -Klatki (Get-KlatkiSummary) -Tlo (Get-TloTop 3 -BezSystemowych) } catch {} }
    $stan = if ($net.downStart) { 'crit' } elseif ($rada -and @('warn', 'crit') -contains $rada.stan) { 'warn' } else { 'ok' }
    $gra = if (Test-Game) { Get-NazwaGry } elseif ($sessionStart) { 'gra zamknięta' } else { 'uruchamianie gry' }
    $k = @(
        @{ l = 'Ping'; v = (Get-Wart $net.lastIn); u = 'ms'; c = '#FFC400'; spark = (Get-Spark 'ping' 120); prog = @{ v = 45 }; p = $(if ($net.downStart) { 'Brak łącza' } else { 'Przerwy łącza: ' + $przerwyN })
           s = ($(if ($inAvg -ne $null) { "śr. $inAvg · " } else { '' }) + $(if ($przerwyN) { (Get-Przerwy $przerwyN).ToLower() } else { 'bez przerw' }))
           st = $(if ($net.downStart) { 'crit' } elseif ($przerwyN) { 'warn' } else { 'ok' }) },
        @{ l = 'GPU temp.'; v = (Get-Wart $gNow.t); u = '°C'; c = '#FF7A45'; spark = (Get-Spark 'gt' 120); prog = @{ v = $script:progTemp }; p = "Karta $(Get-Wart $gNow.t) °C"
           s = $(if ($gs -and $null -ne $gs.avgT) { "śr. $($gs.avgT) · maks. $($gs.maxT)" } elseif ($gs) { 'brak odczytu' } else { 'w trakcie gry' }); st = $(if ([int]$script:goraco -ge 3) { 'warn' } else { 'ok' }) },
        @{ l = 'GPU obciąż.'; v = (Get-Wart $gNow.u); u = '%'; c = '#4FC3F7'; spark = (Get-Spark 'gu' 120); p = 'Karta na limicie'
           s = $(if ($gs) { "na limicie $($gs.fullPct)% sesji" } else { 'w trakcie gry' }); st = $(if ($gs -and (Test-KartaHamuje $gs (Get-KlatkiSummary))) { 'warn' } else { 'ok' }) },
        @{ l = 'CPU'; v = (Get-Wart $cNow.tot); u = '%'; c = '#B39DFF'; spark = (Get-Spark 'cm' 120); p = 'Procesor 90%+'
           s = $(if ($cNow) { "rdzeń $([int]$cNow.maks)% · $(Format-GhzMale $cNow.mhz)" } else { 'w trakcie gry' }); st = $(if ($cs -and $cs.hotPct -ge 30) { 'warn' } else { 'ok' }) },
        $(if ($script:statOk -and $script:klatki.ost) { Get-KafelKlatki -NaZywo } else {
        @{ l = 'Moc GPU'; v = (Get-Wart $gNow.w); u = 'W'; c = '#4FC3F7'; spark = (Get-Spark 'gw' 120)
           s = $(if ($gs -and $null -ne $gs.avgW) { "śr. $($gs.avgW) · maks. $($gs.maxW)" } elseif ($gs) { 'brak odczytu' } else { 'limit 175 W' }); st = 'ok' } }),
        $(if ($script:statOk -and $script:klatki.ost -and [double]$script:klatki.ost.latN -gt 0) { $tO = Get-KafelOpoznienie -NaZywo; if ($tO) { $tO } else { Get-KafelSzosty } } else { Get-KafelSzosty })   # v13
    )
    $pw = @(Get-PowodyKafli $k)   # v35: plakietka z powodem, pozostałe powody w podtytule
    @{ tytul = 'Na żywo'; podtytul = ($gra + $(if ($sessionStart) { ' · od ' + $sessionStart.ToString('HH:mm') } else { '' }) + $(if ($stan -eq 'warn' -and $pw.Count -gt 1) { ' · ' + (@($pw | Select-Object -Skip 1) -join ' · ') } else { '' }))   # v32: nagłówek „COD Godmode”, gra w podtytule
       stan = $stan; stanTekst = $(switch ($stan) { 'crit' { 'Brak łącza' } 'warn' { $(if ($pw.Count) { $pw[0] + $(if ($pw.Count -gt 1) { ' +' + ($pw.Count - 1) } else { '' }) } else { 'Uwaga' }) } default { 'Aktywny' } })
       hero = (Format-CzasSesji); heroOpis = 'czas sesji'
       prawo1 = $(if ($oneDriveWasRunning -or $iCloudWasRunning -or $phoneWasRunning) { 'Synchronizacja wstrzymana' } else { 'Brak synchronizacji w tle' })
       prawo2 = $(if ($script:chlodzenieOn) { 'Chłodzenie: wentylatory MAX' } elseif (Test-LegionToolkit) { 'Chłodzenie: krzywa Legion' } else { '' })
       kafle = $k; rada = $(if ($rada -and $rada.stan -ne 'ok') { $rada.tekst } else { $null }); radaStan = $(if ($rada) { $rada.stan } else { 'ok' }); stopka = '' }
}
function Get-PanelPrzyciski {
    $p = @(@{ t = 'Raport sesji'; styl = 'glowny'; a = { try { [void][Win32.Fg]::AllowSetForegroundWindow([uint32]::MaxValue) } catch {}; if ($script:statOk) { Start-Raport -Otworz } } },
           @{ t = 'Dziennik sesji'; a = { try { Start-Process notepad.exe -ArgumentList ('"' + $log + '"') } catch {} } })   # v35: jaśniejsze etykiety
    if ($script:lastBench) {
        $p += @{ t = 'Ustaw wzorzec'; potw = 'Na pewno?'; opis = 'Benchmark z tej sesji stanie się wzorcem porównań benchmarków'; a = { try { if ($script:lastBench -and (Set-BenchRef $script:lastBench.b)) { Log ('Benchmark: nowy wzorzec – ' + $script:lastBench.plik); $script:lastBench.c = Compare-Benchmark $script:lastBench.b (Get-BenchRef); $script:lastBench.opis = Get-BenchOpis $script:lastBench.b $script:lastBench.c } } catch {} } }
    }
    if ($sessionStart -and (Test-Game) -and (Test-OknoGry)) { $p += @{ t = 'Zamknij grę'; styl = 'uwaga'; a = { $script:zamknijGre = 'pytaj' } } }   # v26
    $p += @{ t = 'Zakończ'; styl = 'uwaga'; a = { $script:stopRequested = $true } }
    return ,$p
}
function Get-PanelKoniecModel([string]$Stan, [string]$StanTekst, $Rada, [int]$Roznice, [string]$Stopka) {
    $gs = $null; $cs = $null
    if ($script:statOk) { try { $gs = Get-GpuSummary; $cs = Get-CpuSummary } catch {} }
    $kafelOpozn = $null; $werdykt = $null   # v13: priorytet 240 Hz + opóźnienie
    if ($script:statOk) { try { $kafelOpozn = Get-KafelOpoznienie } catch {}; try { $werdykt = Get-WerdyktPriorytetow $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' }) } catch {} }
    $inAvg = if ($net.inOk) { [int]($net.inSum / $net.inOk) } else { $null }
    # v26: trend vs 5 poprzednich sesji + najlepszy / najsłabszy mecz (liczone raz, zapis w dzienniku)
    $p1 = $null; $p2 = $null; $mecze = $null
    if ($script:statOk) {
        $ksT = $null; try { $ksT = Get-KlatkiSummary } catch {}
        if (-not $script:trendPanel) {
            $script:trendPanel = @{ t = $null; m = $null; tm = $null }
            $minSesji = if ($sessionStart) { ((Get-Date) - $sessionStart).TotalMinutes } else { 0 }
            $plikL = $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' }); $limT = $(if ($ksT -and $ksT.limit) { [double]$ksT.limit } else { 237 })
            $mmT = $null; if ($ksT) { if ($script:przycMecze -and $script:przycMecze.koniec -and [double]$script:przycMecze.lim -eq $limT) { $mmT = @($script:przycMecze.mecze) } else { try { $mmT = @(Get-MeczeZPliku $script:netCsv $limT) } catch {} } }   # v28: mecze policzone przy Update-PrzycMeczy -Koniec
            if ($minSesji -ge 20) {
                try { Initialize-MeczeHistoria $plikL $limT } catch {}   # v27: jednorazowo z poprzednich sesji
                if ($mmT -and @($mmT).Count) { try { $script:trendPanel.tm = Get-TrendMeczy $mmT $plikL } catch {} }
                if (-not $script:trendPanel.tm) { try { $script:trendPanel.t = Get-TrendSesji $plikL } catch {} }   # v26.2: krótkie sesje (benchmark, test) bez trendu
                if ($mmT -and @($mmT).Count -and $script:netCsv) { try { Add-MeczeHistoria $script:netCsv $mmT } catch {} }   # v27: po wyliczeniu trendu (bez tej sesji)
                try { $script:trendPanel.w = Get-PorownanieWersji; if ($script:trendPanel.w) { Log ('Od zmiany wersji (mecze przed i po, ten sam generator klatek): ' + $script:trendPanel.w.tekst) } } catch {}   # v29
                try {   # v61: werdykty zmian – wszystkie do dziennika, w panelu ostatnia rozstrzygnięta z ostatnich 14 dni
                    $script:werdykty = @(Get-WerdyktyZmian); foreach ($wz in $script:werdykty) { Log ('Zmiana: ' + (Format-Werdykt $wz)) }
                    $script:werdyktyNowe = @(Get-NoweWerdykty $script:werdykty)
                    $wP = @($script:werdykty | Where-Object { $_.ocena -ne 'malo' -and $_.t -ge (Get-Date).AddDays(-14) } | Sort-Object t | Select-Object -Last 1)
                    if ($wP.Count) { $script:trendPanel.w = [pscustomobject]@{ sk = $wP[0].sk; tekst = (Format-Werdykt $wP[0]); krotko = (Format-Werdykt $wP[0]) } }
                } catch { Log ('Werdykty zmian: ' + $_.Exception.Message) }
            }
            if ($ksT) { try { $script:trendPanel.m = Get-MeczeSesji $limT $(if ($null -ne $mmT) { $mmT } else { $null }) } catch {} }
            $script:trendPanel.mm = $mmT   # v35: pasek meczów
            $tm = $script:trendPanel.tm
            if ($tm -and $ksT) { Log ('Trend (mecze: {0}; zwykle = {1} ostatnich z tym samym generatorem klatek): na celu klatek {2}% vs {3}% {4} · opóźnienie {5} ms vs {6} ms {7}' -f $tm.n, $tm.nH, $ksT.limPct, ([string]$tm.lim).Replace('.', ','), (Get-Strzalka $ksT.limPct $tm.lim 3), (Format-Ms $ksT.lat), (Format-Ms $tm.lat), (Get-Strzalka $ksT.lat $tm.lat 0.3)) }   # v67
            $tr = $script:trendPanel.t
            if ($tr -and $ksT) { Log ('Trend (śr. {0} poprzednich sesji): na celu klatek {1}% vs {2}% {3} · opóźnienie {4} ms vs {5} ms {6}' -f $tr.n, $ksT.limPct, ([string]$tr.lim).Replace('.', ','), (Get-Strzalka $ksT.limPct $tr.lim 3), (Format-Ms $ksT.lat), (Format-Ms $tr.lat), (Get-Strzalka $ksT.lat $tr.lat 0.3)) }
            if ($script:trendPanel.m) { Log $script:trendPanel.m }
        }
        $tr = $script:trendPanel.t; $mecze = $script:trendPanel.m; $tm = $script:trendPanel.tm
        if ($script:trendPanel.w) { $mecze = (@($mecze, $script:trendPanel.w.krotko) | Where-Object { $_ }) -join "`n" }   # v29
        if ($tm -and $ksT -and $null -ne $ksT.limPct -and $null -ne $tm.lim) { $p1 = '{3} {0}% {1} oczek. {2}%' -f $ksT.limPct, (Get-Strzalka $ksT.limPct $tm.lim 3), [int][Math]::Round([double]$tm.lim), (Get-EtykietaCelu) }   # v27
        if ($tm -and $ksT -and $null -ne $ksT.lat -and $null -ne $tm.lat) { $p2 = 'opóźn. {0} ms {1} oczek. {2}' -f (Format-Ms $ksT.lat), (Get-Strzalka $ksT.lat $tm.lat 0.3), (Format-Ms $tm.lat) }
        if (-not $p1 -and $tr -and $ksT -and $null -ne $ksT.limPct -and $null -ne $tr.lim) { $p1 = '{3} {0}% {1} śr. {2}%' -f $ksT.limPct, (Get-Strzalka $ksT.limPct $tr.lim 3), [int][Math]::Round([double]$tr.lim), (Get-EtykietaCelu) }
        if (-not $p2 -and $tr -and $ksT -and $null -ne $ksT.lat -and $null -ne $tr.lat) { $p2 = 'opóźn. {0} ms {1} śr. {2}' -f (Format-Ms $ksT.lat), (Get-Strzalka $ksT.lat $tr.lat 0.3), (Format-Ms $tr.lat) }
    }
    $k = @(
        @{ l = 'Ping'; v = (Get-Wart $inAvg); u = 'ms'; c = '#FFC400'; spark = (Get-Spark 'ping' 0); prog = @{ v = 45 }; p = ('Przerwy łącza: ' + $net.outages)
           s = ("maks. $($net.inMax) · " + $(if ($net.outages) { (Get-Przerwy $net.outages).ToLower() } else { 'bez przerw' })); st = $(if ($net.outages) { 'warn' } else { 'ok' }) },
        @{ l = 'GPU temp.'; v = $(if ($gs -and $null -ne $gs.avgT) { "$($gs.avgT)" } else { '—' }); u = '°C'; c = '#FF7A45'; spark = (Get-Spark 'gt' 0); prog = @{ v = $script:progTemp }; p = $(if ($gs -and $null -ne $gs.maxT) { "Karta $($gs.maxT) °C" } else { 'Karta' })   # v40: null = karta nie podaje
           s = $(if ($gs -and $null -ne $gs.maxT) { "maks. $($gs.maxT)" + ' °C' } else { 'brak odczytu' }); st = $(if ($gs -and (($null -ne $gs.thermPct -and $gs.thermPct -ge 5) -or ($script:trendKarty -and $script:trendKarty.rodzaj -eq 'temp'))) { 'warn' } else { 'ok' }) },
        @{ l = 'GPU obciąż.'; v = $(if ($gs) { "$($gs.avgU)" } else { '—' }); u = '%'; c = '#4FC3F7'; spark = (Get-Spark 'gu' 0); p = 'Karta na limicie'
           s = $(if ($gs) { "$($gs.fullPct)% na limicie" } else { '' }); st = $(if ($gs -and (Test-KartaHamuje $gs (Get-KlatkiSummary))) { 'warn' } else { 'ok' }) },
        @{ l = 'CPU'; v = $(if ($cs) { "$($cs.avgTot)" } else { '—' }); u = '%'; c = '#B39DFF'; spark = (Get-Spark 'cm' 0); p = 'Procesor 90%+'
           s = $(if ($cs) { "rdzeń $($cs.avgMax)% · $(Format-GhzMale $cs.avgMhz)" } else { 'brak odczytu' }); st = $(if ($cs -and $cs.hotPct -ge 30) { 'warn' } else { 'ok' }) },
        $(if ($script:statOk -and (Get-KlatkiSummary)) { Get-KafelKlatki } else {
        @{ l = 'Moc GPU'; v = $(if ($gs -and $null -ne $gs.avgW) { "$($gs.avgW)" } else { '—' }); u = 'W'; c = '#4FC3F7'; spark = (Get-Spark 'gw' 0)
           s = $(if ($gs -and $null -ne $gs.maxW) { "maks. $($gs.maxW) W" } else { '' }); st = 'ok' } }),
        $(if ($kafelOpozn) { $kafelOpozn } elseif (@($script:benchThisSession).Count -and $script:lastBench) { Get-KafelSzosty } else { @{ l = 'Łącze'; v = "$($net.outages)"; u = $(Get-Odmiana ([int]$net.outages) 'przerwa' 'przerwy' 'przerw'); p = ('Przerwy łącza: ' + $net.outages); s = ("antena $([int]$(if ($net.gwOk) { $net.gwSum / $net.gwOk } else { 0 })) ms · skoki $($net.spikes)"); st = $(if ($net.outages) { 'warn' } else { 'ok' }) } })
    )
    $gN = Get-NazwaGry; $podt = ($gN + " · $($sessionStart.ToString('HH:mm')) – $((Get-Date).ToString('HH:mm'))")   # v32: gra w podtytule (nagłówek: COD Godmode)
    $m = @{ tytul = 'Sesja zakończona'; podtytul = $podt
       stan = $Stan; stanTekst = $StanTekst; hero = (Format-CzasSesji); heroOpis = 'czas gry'
       prawo1 = $(if ($Roznice -gt 0) { "$Roznice $(Get-Odmiana $Roznice 'zmiana' 'zmiany' 'zmian') – poprawię" } elseif ($p1) { $p1 } elseif ($werdykt -and $werdykt.cel) { $werdykt.cel } else { 'Ustawienia zgodne' })
       prawo2 = $(if ($p2) { $p2 } elseif ($werdykt -and $werdykt.lat) { $werdykt.lat } elseif ($oneDriveWasRunning -or $iCloudWasRunning) { 'OneDrive · iCloud przywrócone' } else { 'Synchronizacja bez zmian' })
       mecze = $mecze
       kafle = $k; rada = $(if ($Rada) { $Rada.tekst } else { $null }); radaStan = $(if ($Rada) { $Rada.stan } else { 'ok' }); stopka = $Stopka }
    if ($StanTekst -eq 'Uwaga') {   # v35: plakietka z powodem (pierwszy kafel w stanie uwagi), pozostałe w podtytule
        $pw = @(Get-PowodyKafli $k)
        if ($pw.Count) { $m.stanTekst = $pw[0] + $(if ($pw.Count -gt 1) { ' +' + ($pw.Count - 1) } else { '' }); if ($pw.Count -gt 1) { $m.podtytul += ' · ' + (@($pw | Select-Object -Skip 1) -join ' · ') } }
    }
    try { $m.meczePasek = Get-MeczePasek } catch {}   # v35
    try {   # v37: tagi sesji – jedno kliknięcie w panelu końcowym (filtr i porównania w raporcie)
        if ($script:statOk -and $script:netCsv -and $sessionStart -and ((Get-Date) - $sessionStart).TotalMinutes -ge 5) {
            $pl = Split-Path $script:netCsv -Leaf; $tg = Get-TagiSesji
            $m.tagi = @{ lista = @('ranked', 'luźna', 'ze znajomymi', 'krótka'); wybrany = [string]$tg[$pl]; plik = $pl; a = { param($t, $q) Set-TagSesji $q.plik $t; Log ('Tag sesji: ' + $(if ($t) { $t } else { 'usunięty' })) } }
        }
    } catch {}
    try { if ($script:zwalnia) { $zP = [string]$script:zwalnia.tekst; $m.mecze = (@(($zP.Substring(0, 1).ToUpper() + $zP.Substring(1) + ' – ' + $script:zwalnia.rada), $m.mecze) | Where-Object { $_ }) -join "`n" } } catch {}   # v61
    try {   # v35: pamięć karty prawie pełna – tekstury za wysokie (przycięcia przy doczytywaniu)
        if ($gs -and $null -ne $gs.v95Pct -and $gs.v95Pct -ge 5) { $m.mecze = (@($m.mecze, ('Pamięć karty (VRAM) ≥95% przez {0}% gry (maks. {1} / {2} GB) – obniż jakość tekstur' -f $gs.v95Pct, ([string]$gs.vMax).Replace('.', ','), $gs.vTot)) | Where-Object { $_ }) -join "`n" }
    } catch {}
    # v30: werdykt na górze – Twój priorytet: czas na 240 Hz (vs oczekiwane przy tym miksie meczów) i opóźnienie; czas gry jako opis
    try {
        if ($script:statOk -and $ksT -and $null -ne $ksT.limPct) {
            $tmW = $script:trendPanel.tm; $trW = $script:trendPanel.t
            $ref = if ($tmW -and $null -ne $tmW.lim) { @{ v = [double]$tmW.lim; n = 'oczek.' } } elseif ($trW -and $null -ne $trW.lim) { @{ v = [double]$trW.lim; n = 'śr.' } } else { $null }
            $nS = Get-NormaSesji ([double]$ksT.limit); if ($nS) { $ref = @{ v = [double]$nS.lim; n = 'zwykle' } }   # v66: sesja do sesji
            $strz = if ($ref) { Get-Strzalka $ksT.limPct $ref.v 5 } else { '' }
            $m.hero = "$($ksT.limPct)%"
            $m.heroOpis = 'czas na ' + (Get-EtykietaCelu) + $(if ($ref) { ' · {0} {1}% {2}' -f $ref.n, [int][Math]::Round($ref.v), $strz } else { '' })
            $m.heroOpisStan = switch ($strz) { '▲' { 'ok' } '▼' { $(if ((Get-StanKlatek $ksT) -ne 'ok') { 'warn' } else { $null }) } default { $null } }
            if ($nS -and $null -ne $nS.lat -and $null -ne $ksT.lat) { $p2 = 'opóźn. {0} ms {1} zwykle {2}' -f (Format-Ms $ksT.lat), (Get-Strzalka $ksT.lat $nS.lat 0.5), (Format-Ms $nS.lat) }
            $m.prawo1 = $(if ($Roznice -gt 0) { "$Roznice $(Get-Odmiana $Roznice 'zmiana' 'zmiany' 'zmian') – poprawię" } elseif ($p2) { $p2 } elseif ($werdykt -and $werdykt.lat) { $werdykt.lat } else { 'Ustawienia zgodne' })
            $m.prawo2 = 'czas gry ' + (Format-CzasSesji)
            $oP = Get-PrzycOcena $ksT
            if ($oP -and ($oP.gdzie -eq 'w walce' -or $oP.gdzie -eq 'w meczach')) {   # v56: najpierw walka (mapa, menu i ładowanie nie liczą się)
                $lp = ('Przycięcia ' + $oP.gdzie + ': {0}{1}') -f $oP.n, $(if ($null -ne $oP.h) { ' (' + ([string]$oP.h).Replace('.', ',') + '/h)' } else { '' })
                $m.mecze = (@($m.mecze, $lp) | Where-Object { $_ }) -join "`n"
            }
        }
    } catch {}
    return $m
}

function Get-DlssProc([string]$c) {
    if ($c -and $c -match '(?m)^DLSSPerfModeMP@0;[^=]*= ([^/\r\n]+?)\s*//') {
        $m = $matches[1].Trim()
        $p = switch ($m) { 'Ultra Performance' { 33 } 'Maximum Performance' { 50 } 'Balanced' { 58 } 'Maximum Quality' { 67 } 'Native Resolution' { 100 } default { $null } }
        return [pscustomobject]@{ tryb = $m; proc = $p }
    }
    return $null
}
function Get-Male($l) { if ($l -and $l.Count -ge 2) { return ([string]$l[1]).ToLower() }; return '' }
# Panel startowy: wynik kontroli ustawień, grafika, Legion, ping, kontrola przed startem, programy w tle, chłodzenie
# v17: kontrola sieci przed startem – krótki opis do kafla „Ping” i do dziennika
function Get-OpisSieci($Sn, [switch]$Pelny) {
    $cz = @()
    if ($Pelny -and $Sn.lacze) { $cz += [string]$Sn.lacze } elseif ($null -ne $Sn.kabel) { $cz += $(if ($Sn.kabel) { 'kabel' } else { 'Wi-Fi!' }) }
    if ($Pelny -and $null -ne $Sn.mediana) { $cz += "ping $($Sn.mediana) ms" }
    if ($null -ne $Sn.wahania) { $cz += "wahania $($Sn.wahania) ms" }
    if ($null -ne $Sn.utrata -and ($Pelny -or $Sn.utrata -gt 0)) { $cz += "utrata $($Sn.utrata)/10" }
    if ($Sn.starlink) {
        if ($Pelny -or [double]$Sn.starlink.przeszkody -ge 0.5) { $cz += ('przeszkody ' + ([double]$Sn.starlink.przeszkody).ToString('0.00', [Globalization.CultureInfo]::GetCultureInfo('pl-PL')) + '%') }   # v33: w kaflu tylko, gdy ≥0,5% (kafel ma 3 linie)
        if ($Pelny) { $cz += $(if (@($Sn.starlink.alarmy).Count) { 'alarm anteny: ' + (@($Sn.starlink.alarmy) -join ', ') } else { 'antena bez alarmów' }) }
    } elseif ($Sn.siec -and [string]$Sn.siec -notmatch '(?i)starlink' -and (Test-MaStarlink)) { $cz += "sieć bez Starlinka ($($Sn.siec))" }   # v27; v38: tylko u użytkowników Starlinka
    elseif ($Pelny -and (Test-MaStarlink)) { $cz += 'antena Starlink: brak odczytu' }
    if ($cz.Count) { $cz -join ' · ' } else { $(if (Test-MaStarlink) { 'Starlink · przed grą' } else { 'przed grą' }) }
}
function Get-PanelStartModel($Kps) {
    $hero = '—'; $heroOpis = 'kontrola ustawień'
    if ($null -ne $razem -and $razem -gt 0) {
        if ($uwagi -gt 0) { $hero = "$uwagi"; $heroOpis = (Get-Odmiana $uwagi 'uwaga' 'uwagi' 'uwag') + ' w ustawieniach – szczegóły w dzienniku' }
        else { $hero = "$razem/$razem"; $heroOpis = $(if ($korekty -gt 0) { "ustawień zgodnych · przywrócono $korekty" } else { 'ustawień zgodnych z wzorcem' }) }
    } elseif ($linKontrola) { $heroOpis = Get-Male $linKontrola }
    $dl = Get-DlssProc $cfg
    $w = $null; try { if ($moc) { $w = [int][double]::Parse("$moc".Trim(), [Globalization.CultureInfo]::InvariantCulture) } } catch {}
    $nUw = if ($Kps) { @($Kps.uwagi).Count } else { 0 }
    $zam = @(); if ($oneDriveWasRunning) { $zam += 'OneDrive' }; if ($iCloudWasRunning) { $zam += 'iCloud' }; if ($phoneWasRunning) { $zam += 'Łącze z telefonem' }
    foreach ($p in @($programyZamkniete)) { if ($p -and $p.nazwa) { $zam += [string]$p.nazwa } }
    $stGraf = if ($linGrafika) { [string]$linGrafika[2] } else { 'ok' }
    $stLeg = if ($linLegion -and $linLegion[2] -ne 'dim') { [string]$linLegion[2] } else { 'off' }
    $k = @(
        @{ l = 'Grafika · DLSS'; v = $(if ($dl -and $dl.proc) { "$($dl.proc)" } else { '—' }); u = '%'; st = $stGraf
           s = $(if ($stGraf -eq 'ok') { $(try { Get-OpisFG } catch { 'FG' }) + $(if ($script:statOk -and (Get-ProducentKarty) -ne 'NVIDIA') { '' } else { ' · Reflex' }) + $(try { $lim = Get-FpsLimitGry; if ($lim) { $(if ((Get-OpisFG) -eq 'FG dynamiczny') { " · cel $lim" } else { " · limit $lim" }) } else { '' } } catch { '' }) } else { Get-Male $linGrafika }) },
        $(if (Test-LegionToolkit) { @{ l = 'Legion'; v = $(if ($w) { "$w" } else { '—' }); u = 'W'; st = $stLeg; s = $(if ($nazwa) { ([string]$nazwa).ToLower() } else { 'brak odczytu' }) } }
          else { $zs = Get-Zasilanie; @{ l = 'Zasilanie'; v = $(if ($zs.ac) { 'Zasilacz' } else { "$($zs.proc)%" }); u = ''; st = $(if ($zs.ac) { 'ok' } else { 'warn' })   # v38: bez Legion Toolkit
                 s = (@($(if ($zs.ac) { $(if ($zs.bateria) { "bateria $($zs.proc)%" } else { 'komputer stacjonarny' }) } else { 'bateria – podłącz zasilacz' }), $(if ($w) { "limit karty $w W" })) | Where-Object { $_ }) -join ' · ' } }),
        @{ l = 'Ping'; v = (Get-Wart $ping); u = 'ms'; s = $(if ($Kps -and $Kps.siec) { Get-OpisSieci $Kps.siec } elseif (Test-MaStarlink) { 'Starlink · przed grą' } else { 'przed grą' }); st = $(if ($linPing) { [string]$linPing[2] } else { 'ok' }) },
        @{ l = 'Przed startem'; v = $(if (-not $Kps) { '—' } elseif ($nUw) { "$nUw" } else { 'OK' }); u = $(if ($nUw) { Get-Odmiana $nUw 'uwaga' 'uwagi' 'uwag' } else { '' }); st = $(if ($nUw) { 'warn' } else { 'ok' })
           s = $(if ($Kps) { (@($(if ($Kps.sterownik) { "sterownik $($Kps.sterownik)" }), $(if ($Kps.ekranHz) { "$($Kps.ekranHz) Hz" }), $(if ($Kps.windowsOk) { 'Windows OK' } elseif ($Kps.dyskGB -ne $null) { "C: $($Kps.dyskGB) GB" })) | Where-Object { $_ }) -join ' · ' } else { 'brak modułu' }) },
        @{ l = 'Zamknięte'; v = "$($zam.Count)"; u = ''; st = 'ok'; s = $(if ($zam.Count) { $zam -join ' · ' } else { 'nic nie działało' }) },
        @{ l = 'Chłodzenie'; v = $(if ($script:chlodzenieOn) { 'MAX' } else { 'Auto' }); u = ''; st = $(if ($script:chlodzenieOn) { 'ok' } else { 'off' })
           s = $(if ($script:chlodzenieOn) { 'wentylatory na czas gry' } elseif (Test-LegionToolkit) { 'krzywa Legion' } else { 'sterowane przez system' }) }
    )
    $rady = @()
    if ($linPoprzednia) { $rady += ('poprzednia sesja (' + ([string]$linPoprzednia[1] -replace '^.*?(\d\d\.\d\d \d\d:\d\d).*$', '$1') + ') została przerwana – aplikacje przywrócę po grze.') }
    if ($Kps) { foreach ($x in @($Kps.uwagi)) { $rady += "$x." } }
    if ($stGraf -eq 'warn') { $rady += ('grafika: ' + (Get-Male $linGrafika) + '.') }
    if ($stLeg -eq 'warn' -and (Test-LegionToolkit)) { $rady += ('Legion Toolkit: ' + $(if ($nazwa) { ([string]$nazwa).ToLower() } else { 'inny tryb' }) + ' – ustaw Tryb własny.') }
    if (-not (Test-LegionToolkit)) { $zs = Get-Zasilanie; if (-not $zs.ac) { $rady += 'laptop na baterii – podłącz zasilacz (pełna moc karty i procesora).' } }   # v38
    if ($linPing -and $linPing[2] -eq 'warn') { $rady += $(if ($ping) { "ping $ping ms – powyżej 45 ms." } else { 'brak odpowiedzi na ping – sprawdź łącze.' }) }
    $radaStan = if ($stanStart -eq 'crit') { 'crit' } elseif ($rady.Count) { 'warn' } else { 'info' }
    if (-not $rady.Count -and @($benchStart).Count -and $script:lastBench) { $rady += ('zaległy benchmark: ' + ([string]$script:lastBench.opis.tekst).ToLower() + '.') }
    if ($Kps -and $Kps.aktualizacja) { $rady = @("$($Kps.aktualizacja).") + @($rady) }   # v17: po aktualizacji sterownika / gry
    @{ tytul = 'Start sesji'; podtytul = ('Call of Duty · ' + (Get-Date).ToString('HH:mm') + ' · ' + (Get-NazwaKomputera))   # v32: nagłówek „COD Godmode”, gra w podtytule
       stan = $(if ($stanStart) { $stanStart } else { 'ok' }); stanTekst = $(switch ($stanStart) { 'crit' { 'Błąd' } 'warn' { 'Uwaga' } default { 'Aktywny' } })
       hero = $hero; heroOpis = $heroOpis
       prawo1 = $(if ($zam.Count) { 'Synchronizacja wstrzymana' } else { 'Brak synchronizacji w tle' })
       prawo2 = $(if ((Get-PlatformaId) -eq 'steam') { 'Steam uruchamia grę…' } else { (Get-NazwaPlatformy -Duza) + ' uruchamia grę…' })   # v39
       kafle = $k; rada = $(if ($rady.Count) { $zd = @($rady | Select-Object -First 3); for ($i = 1; $i -lt $zd.Count; $i++) { $zd[$i] = $zd[$i].Substring(0, 1).ToUpper() + $zd[$i].Substring(1) }; $zd -join ' ' } else { $null }); radaStan = $radaStan
       stopka = $(if ((Get-PlatformaId) -eq 'battlenet') { 'Gdy gra nie ruszy – kliknij Graj w Battle.net' } else { 'Uruchamianie gry · panel zniknie, gdy pojawi się okno gry' }) }   # v39
}
# v35: pasek meczów do panelu końcowego (mecze policzone raz w Get-PanelKoniecModel); klik → raport otwarty na tym meczu
function Get-MeczePasek {
    if (-not $script:trendPanel) { return $null }
    $mm = @($script:trendPanel.mm | Where-Object { $_ -and $null -ne $_.lim })
    if (-not $mm.Count) { return $null }
    $best = $null; $worst = $null
    $mmR = @($mm | Where-Object { -not $_.inst })   # v63: najlepszy / najsłabszy bez zmian instancji
    if ($mmR.Count -ge 2) {
        $best = $mmR | Sort-Object @{ e = { [double]$_.lim }; Descending = $true }, @{ e = { if ($null -ne $_.lat) { [double]$_.lat } else { 999 } } } | Select-Object -First 1
        $worst = $mmR | Sort-Object @{ e = { [double]$_.lim } }, @{ e = { if ($null -ne $_.lat) { -[double]$_.lat } else { 0 } } } | Select-Object -First 1
    }
    $plik = $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' })
    $g = { param($t) [DateTimeOffset]::FromUnixTimeMilliseconds([long]$t).ToLocalTime().ToString('HH:mm') }
    return @(foreach ($x in $mm) {
        @{ lim = $x.lim; ciezki = $false; od = (& $g $x.od); do = (& $g $x.do); lat = $x.lat; nr = $x.nr; plik = $plik; inst = [bool]$x.inst
           naj = $(if ($best -and [object]::ReferenceEquals($x, $best)) { 'best' } elseif ($worst -and [object]::ReferenceEquals($x, $worst)) { 'worst' } else { '' })
           a = { param($q) Open-RaportMecz $q } }
    })
}
function Open-RaportMecz($Q) {
    if (-not $Q) { return }
    $script:raportKotwica = 'm=' + [Uri]::EscapeDataString([string]$Q.plik) + '&nr=' + [string]$Q.nr
    $script:otworzRaport = $true
    try { [void][Win32.Fg]::AllowSetForegroundWindow([uint32]::MaxValue) } catch {}
    Log ('Panel końcowy: raport na meczu ' + $Q.nr + ' (' + $Q.od + ')')
}
$script:raportKotwica = ''
$script:tPunkt = Get-Date   # v37: pierwszy punkt kontrolny po 10 min
# Panel końcowy z Doradcą; $true = pokazany (inaczej stara nakładka)
# v41: karta wyniku – PNG (Obrazy\COD Godmode), schowek, podgląd; -Test: tylko plik (bez schowka i otwierania)
$script:kartaModel = $null
function Save-KartaWyniku($M, [string]$Plik, [switch]$Test) {
    try {
        if (-not $M) { return $null }
        $k = @{}; foreach ($kl in @($M.Keys)) { $k[$kl] = $M[$kl] }
        $k.tagi = $null; $k.rada = $null; $k.karta = $true
        $k.stopka = 'COD Godmode · kuchar511-commits.github.io/cod-godmode'
        $k.podtytul = (Get-Date).ToString('dd.MM.yyyy') + ' · ' + [string]$M.podtytul
        if (-not $Plik) {
            $dir = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'COD Godmode'
            if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
            $Plik = Join-Path $dir ('COD_Godmode_' + (Get-Date).ToString('yyyy-MM-dd_HHmm') + '.png')
        }
        Show-CodPanel -Model $k -RenderTo $Plik
        if ($Test) { return $Plik }
        $sk = $false
        try {
            $bi = New-Object System.Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad; $bi.UriSource = New-Object Uri($Plik); $bi.EndInit()
            [System.Windows.Clipboard]::SetImage($bi); $sk = $true
        } catch {}
        Log ('Karta wyniku: ' + (Split-Path $Plik -Leaf) + $(if ($sk) { ' – w schowku (Ctrl+V) i w folderze Obrazy\COD Godmode' } else { ' – w folderze Obrazy\COD Godmode' }))
        try { Start-Process $Plik } catch {}
        return $Plik
    } catch { Log ('Karta wyniku: ' + $_.Exception.Message); return $null }
}
function Save-KartaSesjiGraj {   # v58: karta sesji w stylu widżetu (Statystyki v49) – do schowka i otwarta; gdy się nie uda – dawna karta z panelu (v41)
    $p = $null
    try { if ($script:statOk -and $script:netCsv) { $p = $script:kartaSesji; if (-not $p -or -not (Test-Path $p)) { $p = New-KartaSesji (Split-Path $script:netCsv -Leaf); $script:kartaSesji = $p } } } catch { Log ('Karta sesji: ' + $_.Exception.Message); $p = $null }
    if (-not $p) { return (Save-KartaWyniku $script:kartaModel) }
    $sk = $false; try { $sk = Copy-KartaDoSchowka $p } catch {}
    Log ('Karta sesji: ' + (Split-Path $p -Leaf) + $(if ($sk) { ' – w schowku (Discord: Ctrl+V) i w folderze Obrazy\COD Godmode' } else { ' – w folderze Obrazy\COD Godmode' }))
    try { Start-Process $p } catch {}
    return $p
}
function Show-PanelKoniec($Rada, [int]$Roznice) {
    try {
        $stan = if ($Rada -and @('warn', 'crit') -contains $Rada.stan) { [string]$Rada.stan } else { 'ok' }
        $txt = switch ($stan) { 'crit' { 'Przerwy łącza' } 'warn' { 'Uwaga' } default { $(if ($wynikStartu -eq 'reczny') { 'Zakończona ręcznie' } else { 'Zakończona' }) } }
        $m = Get-PanelKoniecModel $stan $txt $Rada $Roznice 'GG · sesja zapisana w historii'
        try {   # v58: rekordy i serie, karta cieplejsza niż zwykle – linie pod meczami
            $dod = @()
            if ($script:statOk -and $script:netCsv) { $script:rekordy = Get-NoweRekordy (Split-Path $script:netCsv -Leaf); if ($script:rekordy -and @($script:rekordy.lista).Count) { $dod += ('★ ' + ((@($script:rekordy.lista) | ForEach-Object { $_.Substring(0, 1).ToUpper() + $_.Substring(1) }) -join ' · ')) } }
            if ($script:trendKarty -and $script:trendKarty.st -ne 'ok') { $dod += ([string]$script:trendKarty.tytul + ': ' + $script:trendKarty.tekst) }   # v59: temperatura albo limit mocy
            if ($dod.Count) { $m.mecze = (@(@($m.mecze) + $dod) | Where-Object { $_ }) -join "`n" }
        } catch {}
        $script:kartaModel = $m   # v41
        $p = @(@{ t = 'Raport sesji'; styl = 'glowny'; a = { $script:otworzRaport = $true; try { [void][Win32.Fg]::AllowSetForegroundWindow([uint32]::MaxValue) } catch {} } },
               @{ t = 'Udostępnij'; opis = 'Karta sesji (obrazek) – do schowka (Discord: Ctrl+V) i do folderu Obrazy\COD Godmode'; a = { [void](Save-KartaSesjiGraj) } },   # v41; v58: karta sesji w stylu widżetu
               @{ t = 'Dziennik sesji'; a = { try { Start-Process notepad.exe -ArgumentList ('"' + $log + '"') } catch {} } })   # v35
        Show-CodPanel -Model $m -Seconds $script:panelKoniecSek -CloseWhenGameForeground -Przyciski $p   # v34: czas z Ustawień
        return $true
    } catch { Log ('Panel końcowy: ' + $_.Exception.Message); return $false }
}
$script:otworzRaport = $script:raportAuto   # v34: Ustawienia → Tryb gry → raport od razu po sesji

if ($TestStatus) {
    # Podgląd: przykładowa sesja (42 min, 1 przerwa) → menu i panel do plików PNG; nic nie jest zamykane ani uruchamiane
    $sessionStart = (Get-Date).AddMinutes(-42).AddSeconds(-13); $oneDriveWasRunning = $true
    $net.n = 506; $net.inOk = 505; $net.inSum = 505 * 21; $net.lastIn = 19; $net.outages = 1; $net.outSec = 14
    $testNvml = 'NVML: brak modułu'
    if ($script:statOk) {
        # v6: przykładowe statystyki GPU + benchmark (wzorzec 24.10 z 1% low 105 → +2,9%), odczyt NVML na żywo
        $gpuS.load = 500; $gpuS.tSum = 500 * 74; $gpuS.tMax = 79; $gpuS.wSum = 500 * 158; $gpuS.wMax = 175; $gpuS.cSum = 500 * 2610; $gpuS.pwr = 310; $gpuS.uSum = 500 * 82; $gpuS.full = 60
        $gpuS.tN = 500; $gpuS.wN = 500; $gpuS.cN = 500; $gpuS.lN = 500   # v40: próbki z odczytem (Statystyki v33)
        $cpuS.n = 500; $cpuS.totSum = 500 * 34; $cpuS.maxSum = 500 * 88; $cpuS.hot = 210; $cpuS.mhzSum = 500 * 4850; $cpuS.graSum = 500 * 27; $cpuS.graN = 500
        try {
            $rb = Get-BenchRef; $bf = Join-Path $perfDir $rb.plik; if (-not (Test-Path $bf)) { $bf = Join-Path $benchArchDir $rb.plik }
            $b = Read-Benchmark $bf; $b.low1 = 105; $c = Compare-Benchmark $b $rb
            $script:lastBench = [pscustomobject]@{ b = $b; c = $c; opis = (Get-BenchOpis $b $c); plik = $b.plik }; $script:benchThisSession = @($b.plik)
        } catch {}
        $nv = Start-GpuTelemetry; $gn = Read-GpuNow
        $testNvml = if ($nv -and $gn) { '{4}: {0}°C {1:0} W {2} MHz obciążenie {3}%' -f $gn.t, $gn.w, $gn.c, $gn.u, $(if ($script:gpuZrodlo -eq 'windows') { 'Windows' } else { 'NVML' }) } else { 'NVML: niedostępny' }   # v40: źródło odczytu
    }
    Update-TrayStatus
    if (-not $TestOut) { $TestOut = Join-Path $env:TEMP 'cod_status_test' }
    New-Item -ItemType Directory -Force -Path $TestOut | Out-Null
    $wynikTestu = 'OK'
    if (-not $script:panelOk) {   # v12: stare menu i stary HUD to już tylko tryb awaryjny – z nową nakładką podgląd nie pokazuje ich wcale
    $menu.Show(-4000, -4000); [System.Windows.Forms.Application]::DoEvents()
    $bmp = New-Object System.Drawing.Bitmap($menu.Width, $menu.Height)
    $menu.DrawToBitmap($bmp, (New-Object System.Drawing.Rectangle(0, 0, $menu.Width, $menu.Height))); $bmp.Save((Join-Path $TestOut 'menu.png')); $menu.Close()
    $st = $script:lastStatus
    Show-CodHud -Chip $st.chip -State $st.state -Lines $st.lines -Footer ('STATUS NA ŻYWO  ·  ' + (Get-Date).ToString('HH:mm:ss')) -RenderTo (Join-Path $TestOut 'hud.png')
    # Test na żywo: ta sama ścieżka co prawy klik w zasobniku (menu otwarte → panel obok menu)
    try {
        $wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
        $script:hudAnchor = $null
        $menu.Show((New-Object System.Drawing.Point(($wa.Right - 12), ($wa.Bottom - 4))), [System.Windows.Forms.ToolStripDropDownDirection]::AboveLeft)
        Wait-Seconds 8
        if (-not $script:hudAnchor) { throw 'otwarcie menu nie wywołało panelu HUD' }
        $menu.Close()
    } catch { $wynikTestu = 'BLAD: ' + $_.Exception.Message }
    }
    if ($script:statOk) {
        try {
            Show-BenchHud -RenderTo (Join-Path $TestOut 'bench.png')
            $lk = @(@('CZAS SESJI', '02:22:39', 'ok'), @('ŁĄCZE W SESJI', 'BEZ PRZERW · ŚR. 26 MS', 'ok'), (Get-LiniaGpuSesji), (Get-LiniaObcGpu), (Get-LiniaCpuSesji), (Get-LiniaBench), @('ONEDRIVE · ICLOUD', 'PRZYWRÓCONE', 'ok'), @('USTAWIENIA PO SESJI', 'ZGODNE Z WZORCEM', 'ok'))
            if (-not $script:panelOk) { Show-CodHud -Chip 'ZAKOŃCZONY' -State 'off' -Lines $lk -Footer 'GG  ·  SESJA ZAPISANA W DZIENNIKU' -RenderTo (Join-Path $TestOut 'koniec.png') }
            else { $prev = [pscustomobject]@{ start = (Get-Date).AddMinutes(-37).ToString('o') }; Show-CodPanel -Model (Get-PanelKomunikatModel 'JUŻ AKTYWNY' 'warn') -RenderTo (Join-Path $TestOut 'panel_komunikat.png') }   # v12
        } catch { $wynikTestu += ' | HUD v6: ' + $_.Exception.Message }
        if ($script:panelOk) {
            # v7: panele start / na żywo / koniec (przykładowe serie do mini-wykresów)
            try {
                for ($i = 0; $i -lt 160; $i++) {
                    Add-HistPunkt (19 + 4 * [Math]::Sin($i / 5.0) + ($i % 7)) ([pscustomobject]@{ t = 72 + 6 * [Math]::Sin($i / 9.0); u = 80 + 12 * [Math]::Sin($i / 4.0); w = 150 + 15 * [Math]::Sin($i / 6.0) }) ([pscustomobject]@{ maks = 82 + 10 * [Math]::Sin($i / 3.0) }) ([pscustomobject]@{ fps = 172 + 14 * [Math]::Sin($i / 7.0); lat = 18 + 3 * [Math]::Sin($i / 6.0); latN = 400; real = 95 + 6 * [Math]::Sin($i / 7.0) })
                }
                # v8: przykładowe klatki z meczu (PresentMon)
                $script:klatki.ost = [pscustomobject]@{ fps = 176.4; low1 = 124.2; p50 = 0; n = 880; lat = 17.6; latN = 440; real = 96.4 }
                $script:klatki.sesja = [pscustomobject]@{ klatki = 420000; sek = 2520; fps = 167.3; low1 = 121.4; low01 = 90.2; maksMs = 96; p25 = 31; p50 = 4; okna = 500; oknaLimit = 110; limit = 237; lat = 18.2; lat99 = 27.5; latN = 210000; real = 95.2; realN = 200000 }
                $cpuS.last = [pscustomobject]@{ tot = 33; maks = 91; mhz = 4870; gra = 27 }
                Show-CodPanel -Model (Get-PanelStatusModel) -Przyciski (Get-PanelPrzyciski) -RenderTo (Join-Path $TestOut 'panel_status.png')
                $wynikStartu = 'ok'
                $rd = Get-Doradca -Gpu (Get-GpuSummary) -Cpu (Get-CpuSummary) -Net $net -Bench $script:lastBench -Roznice 0 -Klatki (Get-KlatkiSummary)
                # v35: przykładowe mecze do paska meczów (lekkie / ciężkie, najlepszy i najsłabszy)
                $net.inMax = 38; $t0 = [DateTimeOffset]::Now.AddMinutes(-42).ToUnixTimeMilliseconds()
                $mmT = @(@(@(1, 0, 8, 86, 17.9, 12), @(2, 9, 18, 41, 22.4, 44), @(3, 19, 27, 74, 18.6, 15), @(4, 28, 39, 29, 23.1, 51)) | ForEach-Object { [pscustomobject]@{ typ = 'mecz'; nr = $_[0]; od = $t0 + $_[1] * 60000; do = $t0 + $_[2] * 60000; min = $_[2] - $_[1]; lim = $_[3]; lat = $_[4]; gu95 = $_[5] } })
                $script:netCsv = Join-Path $env:TEMP 'lacze_20261201_2000.csv'   # v37: podgląd tagów sesji (plik nie musi istnieć)
                $script:trendPanel = @{ t = $null; tm = $null; mm = $mmT; m = 'Mecze: 4 · najlepszy – 240 Hz 86%, 17,9 ms · najsłabszy – 240 Hz 29%, 23,1 ms' }
                Show-CodPanel -Model (Get-PanelKoniecModel $(if (@('warn', 'crit') -contains $rd.stan) { $rd.stan } else { 'ok' }) $(if (@('warn', 'crit') -contains $rd.stan) { 'Uwaga' } else { 'Zakończona' }) $rd 0 'GG · sesja zapisana w historii') -Przyciski @(@{ t = 'Raport sesji'; styl = 'glowny'; a = {} }, @{ t = 'Udostępnij'; a = {} }, @{ t = 'Dziennik sesji'; a = {} }) -RenderTo (Join-Path $TestOut 'panel_koniec.png')
                try { [void](Save-KartaWyniku (Get-PanelKoniecModel 'ok' 'Zakończona' $rd 0 'GG · sesja zapisana w historii') -Plik (Join-Path $TestOut 'karta_wyniku.png') -Test) } catch { $wynikTestu += ' | karta: ' + $_.Exception.Message }   # v41
                try {   # v58: karta sesji w stylu widżetu na przykładowych danych
                    $tk0 = (Get-Date).Date.AddHours(20)
                    $mmK = @(@(86, 'lekki'), @(41, 'ciezki'), @(74, 'lekki'), @(29, 'ciezki'), @(91, 'lekki')) | ForEach-Object -Begin { $iK = 0 } -Process { [pscustomobject]@{ t = $tk0.AddMinutes(12 * $iK); lim = $_[0]; r = $_[1] }; $iK++ }
                    $rkK = [pscustomobject]@{ lista = @('najwięcej czasu na 240 Hz: 91% (mecz 20:48, poprzedni rekord 90%)', 'czysta sesja: 0 przycięć w 38 min walki – 2. z rzędu'); najLim = $null; najLat = $null; seriaM = 4; seriaMMax = 6; seriaS = 2; seriaSMax = 2; czysta = $true }
                    $dK = [pscustomobject]@{ t0 = $tk0; koniec = $tk0.AddMinutes(87).ToString('HH:mm'); min = 87; gra = 'DMZ'; plik = ''; cel = '240 Hz'; lim = 78; lat = 26.4; real = 94; pw = 0; wMin = 38; pwN = 0; gT = 85; gTMax = 87; limMoc = 10; mecze = $mmK; rekordy = $rkK; wersja = '1.29.0' }
                    $kpT = New-KartaSesji -Wyj (Join-Path $TestOut 'karta_sesji.png') -Dane $dK
                    $wynikTestu += ' | karta sesji: ' + $(if ($kpT -and (Test-Path $kpT)) { 'OK ' + (Get-Item $kpT).Length + ' B' } else { 'BRAK' })
                } catch { $wynikTestu += ' | karta sesji: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber }
                $linKontrola = @('KONTROLA USTAWIEŃ', '69/69 ZGODNE', 'ok'); $razem = 69; $uwagi = 0; $korekty = 2
                $linGrafika = @('PEŁNY EKRAN · FG ×2 · REFLEX', 'GOTOWE', 'ok'); $linLegion = @('LEGION TOOLKIT', 'TRYB WŁASNY · 175 W', 'ok'); $nazwa = 'TRYB WŁASNY'; $moc = '175.00'
                $ping = 21; $linPing = @('PING STARLINK', '21 MS', 'ok'); $stanStart = 'ok'; $script:chlodzenieOn = $false
                try { $cfg = [IO.File]::ReadAllText((Join-Path $env:LOCALAPPDATA 'Activision\Call of Duty\players\s.1.0.cod26.txt')) } catch {}
                $programyZamkniete = @([pscustomobject]@{ nazwa = 'WhatsApp'; uruchom = '' })
                Show-CodPanel -Model (Get-PanelStartModel (Invoke-KontrolaPrzedStartem -TylkoOdczyt)) -RenderTo (Join-Path $TestOut 'panel_start.png')   # v30: podgląd bez zapisu wersji
                $script:chlodzenieOn = $false
                $wynikTestu += ' | Panel v7: OK (' + $rd.stan + ': ' + $rd.tekst + ')'
            } catch { $wynikTestu += ' | Panel v7: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber }
        }
        Stop-GpuTelemetry
    }
    $wynikTestu += ' | ' + $testNvml
    [IO.File]::WriteAllText((Join-Path $TestOut 'test.txt'), $wynikTestu, $utf8)
    try { Save-TrBrak (Join-Path $TestOut 'brak_tlumaczenia.txt') } catch {}   # v38: teksty bez tłumaczenia (test języka)
    $tray.Visible = $false; $tray.Dispose()
    if ($script:powerEvt) { Unregister-Event -SourceIdentifier 'CodPower' -ErrorAction SilentlyContinue }
    exit
}

Log 'START trybu gry'
$script:seriaPingow = $null; if ($script:statOk -and (Get-Command Start-SeriaPingow -ErrorAction SilentlyContinue)) { $script:seriaPingow = Start-SeriaPingow }   # v42.1: seria pingów kontroli przed startem już teraz, w tle
if ($Dolacz) { Log 'COD Godmode: dołączenie – gra uruchomiona bez trybu gry (np. ze Steama); kontrola ustawień gry przy następnym starcie przez COD Godmode' }   # v30
$cfgPath = Join-Path $env:LOCALAPPDATA 'Activision\Call of Duty\players\s.1.0.cod26.txt'   # COD_goodmode: bez nazwy uzytkownika

# 1. Zamknięcie synchronizacji w tle
$oneDrive = 'C:\Program Files\Microsoft OneDrive\OneDrive.exe'; try { $oneDrive = Get-OneDriveExe } catch {}   # v38: OneDrive w profilu albo w Program Files
$oneDriveWasRunning = [bool](Get-Process OneDrive -ErrorAction SilentlyContinue)
if ($oneDriveWasRunning) { Start-Process $oneDrive -ArgumentList '/shutdown'; Log 'OneDrive: zamknięty' }
# v16: silnik synchronizacji OneDrive.Sync.Service zostawał w tle po /shutdown (do 0,3% CPU w meczu) – zamykany razem z OneDrive
if ($oneDriveWasRunning) {
    for ($odI = 0; $odI -lt 6 -and (Get-Process OneDrive -ErrorAction SilentlyContinue); $odI++) { Start-Sleep -Milliseconds 500 }
    if (Get-Process 'OneDrive.Sync.Service' -ErrorAction SilentlyContinue) { Stop-Process -Name 'OneDrive.Sync.Service' -Force -ErrorAction SilentlyContinue; Log 'OneDrive: silnik synchronizacji (OneDrive.Sync.Service) zamknięty' }
    # v25 (15.11.2026): pomocnik FileCoAuth (współedycja plików Office) uruchomił OneDrive ponownie 2,5 min po starcie gry (14.11 22:35:50)
    if (Get-Process 'FileCoAuth' -ErrorAction SilentlyContinue) { Stop-Process -Name 'FileCoAuth' -Force -ErrorAction SilentlyContinue; Log 'OneDrive: pomocnik FileCoAuth zamknięty (potrafi w trakcie gry uruchomić OneDrive ponownie)' }
}
# v25: strażnik w trakcie gry – gdy OneDrive mimo to wróci, zamykany ponownie (sprawdzenie co ok. 30 s, zapis w dzienniku maks. 3 razy)
$script:odPowrotow = 0
function Stop-OneDrivePonownie {
    if (-not (Get-Process -Name 'OneDrive', 'OneDrive.Sync.Service' -ErrorAction SilentlyContinue)) { return }
    $script:odPowrotow++
    try { if (Get-Process -Name 'OneDrive' -ErrorAction SilentlyContinue) { Start-Process $oneDrive -ArgumentList '/shutdown' } } catch {}
    for ($i = 0; $i -lt 6 -and (Get-Process -Name 'OneDrive' -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 500 }
    Stop-Process -Name 'OneDrive.Sync.Service', 'FileCoAuth' -Force -ErrorAction SilentlyContinue
    if ($script:odPowrotow -le 3) { Log ('OneDrive: uruchomił się ponownie w trakcie gry – zamknięty' + $(if ($script:odPowrotow -eq 3) { ' (kolejne powroty już bez wpisu)' } else { '' })) }
}

$iCloudWasRunning = [bool](Get-Process -Name 'iCloudDrive','iCloudPhotos' -ErrorAction SilentlyContinue)
if ($iCloudWasRunning) {
    Get-Process | Where-Object { $_.ProcessName -like 'iCloud*' } | Stop-Process -Force -ErrorAction SilentlyContinue
    Log 'iCloud: zamknięty'
}

$phoneWasRunning = [bool](Get-Process PhoneExperienceHost -ErrorAction SilentlyContinue)
if ($phoneWasRunning) { Stop-Process -Name PhoneExperienceHost -Force -ErrorAction SilentlyContinue; Log 'Łącze z telefonem: zamknięte' }

# Przerwana sesja zostawiła aplikacje wyłączone → przywróć je po tej sesji
if ($prev -and -not $prevAlive) {
    if ($prev.oneDrive -and -not $oneDriveWasRunning) { $oneDriveWasRunning = $true; Log 'OneDrive: wyłączony przez przerwaną sesję – przywrócę po grze' }
    if ($prev.iCloud -and -not $iCloudWasRunning)     { $iCloudWasRunning = $true;   Log 'iCloud: wyłączony przez przerwaną sesję – przywrócę po grze' }
}

# 1b. v7: programy w tle (tryb_gry_programy.json) zamknięte na czas gry + chłodzenie na czas gry (Legion Toolkit)
if ($script:statOk) {
    try { $pzW = Close-ProgramyWTle; $programyZamkniete = @($pzW | Where-Object { $_ -and $_.nazwa }); foreach ($pz in $programyZamkniete) { Log "Programy w tle: $($pz.nazwa) zamknięty na czas gry" } } catch { Log ('Programy w tle: ' + $_.Exception.Message) }
    if ($prev -and -not $prevAlive -and $prev.programy) {
        foreach ($pz in @($prev.programy)) {
            if ($pz -and $pz.nazwa -and -not @($programyZamkniete | Where-Object { $_.nazwa -eq $pz.nazwa }).Count) {
                $programyZamkniete += [pscustomobject]@{ nazwa = [string]$pz.nazwa; uruchom = [string]$pz.uruchom }
                Log "Programy w tle: $($pz.nazwa) wyłączony przez przerwaną sesję – przywrócę po grze"
            }
        }
    }
    # Wentylatory MAX na czas gry – WYŁĄCZONE 7.11.2026 (za głośno, decyzja Marcina): wentylatory pracują jak wcześniej, na krzywej Legion.
    # Ponowne włączenie: $chlodzenieMaxWGrze = $true (szybkie akcje COD-Wentylatory-MAX / -Auto w Legion Toolkit).
    $chlodzenieMaxWGrze = $false
    try { $chlodzenieMaxWGrze = [bool](Get-UstawieniaTrybu).wentylatoryMax } catch {}   # v30: przełącznik w Ustawieniach COD Godmode (domyślnie wyłączone)
    if ($chlodzenieMaxWGrze) { try { $script:chlodzenieOn = [bool](Set-ChlodzenieGry $true) } catch {} }
}
# 1c. v44: pomocnik systemowy – zmiany na czas gry (gdy włączony w Ustawienia → System)
$script:pomSesja = $false
if ($script:statOk -and $prev -and -not $prevAlive) { try { if (Reset-PomocnikSesja) { Log 'Pomocnik systemowy: cofnięte zmiany, które zostały po przerwanej sesji' } } catch {} }   # v64
if ($script:statOk) { try { if (Start-PomocnikSesja) { $script:pomSesja = $true; Log 'Pomocnik systemowy: zmiany na czas gry (wg Ustawienia → System) – szczegóły w dzienniku ikony' } } catch {} }
# 1d. v45: optymalizacja na czas gry – Tryb własny Legion + zasilanie Windows „Najlepsza wydajność” (wg Ustawienia → Tryb gry)
$script:optSesja = [ordered]@{}
if ($script:statOk -and -not $TestStatus) {
    try { $optWyn = Start-OptymalizacjaGry; if ($optWyn) { $script:optSesja = $optWyn } } catch { Log ('Optymalizacja: ' + $_.Exception.Message) }
    if ($prev -and $prev.opt) {   # przerwana sesja: wróć po grze do ustawień sprzed niej
        foreach ($k in 'zasilanie', 'legion') { try { if ($prev.opt.$k -and -not $script:optSesja[$k]) { $script:optSesja[$k] = [string]$prev.opt.$k } } catch {} }
    }
}
# 1e. v51 (1.26.0): programy w tle w trybie wydajności Windows (rdzenie E) i skan startowy gry (wg Ustawienia → Tryb gry)
$script:tloOsz = @(); $script:tloOszWl = $false; $script:tloOszT = Get-Date; $script:wlasneE = @()   # v57
if ($script:statOk -and -not $TestStatus) {
    $uT = $null; try { $uT = Get-UstawieniaTrybu } catch {}
    if ($uT -and $uT.optTlo) {
        try { $script:tloOszE = [bool]$uT.optTloE; $script:tloOsz = @(Start-TloOszczedne $null -Przypnij:$script:tloOszE); $script:tloOszWl = $true; Log ('Programy w tle: tryb wydajności Windows (rdzenie E' + $(if ($script:tloOszE) { ', przypięte: ' + @($script:tloOsz | Where-Object { $_.e }).Count } else { '' }) + ') na czas gry – ' + @($script:tloOsz).Count + ' proc.: ' + (Format-TloOszczedne $script:tloOsz)) } catch { Log ('Programy w tle (tryb wydajności): ' + $_.Exception.Message) }   # v52: -Przypnij
    }
    if ($script:tloOszE) { try { $script:wlasneE = @(Start-WlasneOszczedne (Get-WlasnePidy)); Log ('Własne procesy trybu gry na rdzeniach oszczędnych: ' + @($script:wlasneE).Count) } catch {} }   # v57
    $script:skanStart = @{ wys = 0.0; nis = 0.0; wykryty = $false; wynik = $null; od = $null; poczatek = $null; koniec = $null; cpu = $null; t = $null; dzwiek = [bool]($uT -and $uT.skanDzwiek) }
}
try {
    @{ start = (Get-Date).ToString('s'); pid = $PID; oneDrive = $oneDriveWasRunning; iCloud = $iCloudWasRunning; phone = $phoneWasRunning
       programy = @($programyZamkniete); chlodzenie = $script:chlodzenieOn; pomocnik = $script:pomSesja; opt = $script:optSesja } | ConvertTo-Json -Depth 4 |
        ForEach-Object { [IO.File]::WriteAllText($stanPath, $_, $utf8) }
} catch {}

# Strażnik (posprząta, jeśli ten proces zginie np. przy hibernacji), historia, porządek w logach, zaległe benchmarki
$benchStart = @()
if ($script:statOk) {
    try { Start-Straznik $PID } catch {}
    try { Initialize-HistoriaSesji $log; Initialize-HistoriaBench } catch {}
    if ($prev -and -not $prevAlive) { try { Add-SesjaPrzerwana $prev } catch {} }
    try { Invoke-PorzadekLogow $log } catch {}
    try { $benchStart = @(Invoke-BenchmarkScan -Startowy) } catch {}
}

# v21/v22: proces gry po awarii poprzedniej sesji (cod.exe bez okien) – launcher zamykany normalnie (WM_CLOSE), a gdy proces zostaje:
# pomijany przy wykrywaniu gry i w kontroli ustawień (bez zamykania siłą)
if (-not $Dolacz -and (Get-Process -Name $codNames -ErrorAction SilentlyContinue)) {   # v30: przy dołączeniu działająca gra to bieżąca sesja
    try {
        $rP = @(Find-PozostalosciAwarii (Get-PidyAwarii (Get-Date).AddHours(-24)))
        if ($rP.Count) {
            $nL = 0; if (-not (Test-Game)) { $nL = Close-LauncherPoAwarii }
            if ($nL -and (Wait-ZnikniecieZombie 20)) { Log ('Przed startem: pozostałości po awarii poprzedniej sesji zniknęły po normalnym zamknięciu launchera COD (' + ($rP -join ', ') + ')'); Start-Sleep -Seconds 2 }
            else { Log ('Przed startem: proces gry po awarii poprzedniej sesji jeszcze jest – pomijany: ' + ($rP -join ', ')) }
        }
        if (-not (Test-OknoGry)) {   # v23: gra z poprzedniej sesji jeszcze kończy się w tle (bez okna, starsza niż 60 s) – czekamy na nią
            $zamyk = @(Get-ProcesyMigawka $codNames | Where-Object { -not $script:zombie.ContainsKey([int]$_.ProcessId) -and $_.CreationDate -and $_.CreationDate -lt (Get-Date).AddSeconds(-60) })   # v33: bez WMI
            if ($zamyk.Count) {
                foreach ($x in $zamyk) { $script:zombie[[int]$x.ProcessId] = $true }
                Log ('Przed startem: gra z poprzedniej sesji jeszcze się zamyka w tle (' + (($zamyk | ForEach-Object { '{0} #{1}' -f $_.Name, $_.ProcessId }) -join ', ') + ') – poczekam i uruchomię grę')
            }
        }
    } catch {}
}

$sessionStart = $null
$wynikStartu = 'brak'

try {
    # 2a. Kontrola ustawień (Kontrola_COD.ps1 + COD_wzorzec.json)
    $kontrola = Join-Path $PSScriptRoot 'Kontrola_COD.ps1'
    $linKontrola = @('KONTROLA USTAWIEŃ', 'BRAK SKRYPTU', 'warn')
    if ($Dolacz) { $linKontrola = @('KONTROLA USTAWIEŃ', 'POMINIĘTA – GRA JUŻ DZIAŁAŁA', 'dim'); Log 'Kontrola: pominięta – gra już działała (plik ustawień zmieniam tylko przy zamkniętej grze)' }   # v30
    elseif (Test-Path $kontrola) {
        if ($script:statOk) { try { [void](Invoke-ApPrzedGra) } catch {} }   # v67: Autopilot – wariant tej sesji we wzorcu, zanim kontrola wpisze go do gry
        $wyniki = @(& $kontrola -PomijajPid @($script:zombie.Keys | ForEach-Object { [int]$_ }))   # v20: zawieszony cod.exe po awarii nie blokuje kontroli
        foreach ($w in $wyniki) { Log ('Kontrola: ' + $w) }
        if ($script:statOk) { try { Update-TestABZastosowany } catch {} }   # v43: test A/B – wartość B już w grze
        $apK = @(); if ($script:statOk) { try { $apK = @((Get-Autopilot).wgrze | Where-Object { $_ } | ForEach-Object { [string]$_.k }) } catch {} }   # v67.1: wariant Autopilota to nie „przywrócone” ustawienie
        $korekty = @($wyniki | Where-Object { $kw = [string]$_; $kw -like 'Korekta*' -and -not @($apK | Where-Object { $kw.Contains($_) }).Count }).Count
        $uwagi   = @($wyniki | Where-Object { $_ -like 'UWAGA*' -and $_ -notlike '*nie widze mikrofonu*' }).Count + $(if (@($wyniki | Where-Object { $_ -like '*nie widze mikrofonu*' }).Count -and -not @($wyniki | Where-Object { $_ -like '*nie widze urzadzenia*' }).Count) { 1 } else { 0 })
        $razem = 0
        try { $wz = Get-Content (Join-Path $PSScriptRoot 'COD_wzorzec.json') -Raw | ConvertFrom-Json; foreach ($s in $wz.PSObject.Properties) { if ($s.Name -eq 'audio') { $razem += 3 + $(if ($s.Value.domyslnyMikrofonWindows) { 1 } else { 0 }); continue }; $razem += @($s.Value.PSObject.Properties).Count } } catch {}   # v26.4: audio = 3 klucze w grze
        if ($uwagi -gt 0)       { $linKontrola = @('KONTROLA USTAWIEŃ', "UWAGI: $uwagi · SPRAWDŹ DZIENNIK", 'warn') }
        elseif ($korekty -gt 0) { $linKontrola = @('KONTROLA USTAWIEŃ', "PRZYWRÓCONO $korekty Z $razem", 'ok') }
        else                    { $linKontrola = @('KONTROLA USTAWIEŃ', "$razem/$razem ZGODNE", 'ok') }
    }

    # 2b. Stan grafiki po kontroli
    $opisFG = 'FG'; if ($script:statOk) { try { $opisFG = (Get-OpisFG).ToUpper() } catch {} }   # v13: FG ×2 / FG DYNAMICZNY
    $prodK = 'NVIDIA'; if ($script:statOk) { try { $prodK = Get-ProducentKarty } catch {} }   # v40: DLSS FG i Reflex – tylko karty NVIDIA
    $linGrafika = $(if ($prodK -eq 'NVIDIA') { @("PEŁNY EKRAN · $opisFG · REFLEX", 'GOTOWE', 'ok') } else { @('PEŁNY EKRAN', 'GOTOWE', 'ok') })
    try {
        $cfg = [IO.File]::ReadAllText($cfgPath)
        $fs  = $cfg -match '(?m)^DisplayMode@0;[^=]*= Fullscreen[ \t]*//'
        $fg  = ($cfg -match '(?m)^DLSSFrameGeneration@0;[^=]*= true')   # v47: dowolny mnożnik (×2, ×3 …) – mnożnik pilnuje wzorzec
        if (-not $fg) { try { $fg = ([string]([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'COD_wzorzec.json')) | ConvertFrom-Json).ustawienia.'DLSSFrameGeneration@0' -eq 'false') } catch {} }   # v67.2: generator wyłączony świadomie (tak jest we wzorcu)
        $rfx = $cfg -match '(?m)^NvidiaReflex@0;[^=]*= Enabled \+ boost'
        if ($prodK -ne 'NVIDIA') { $fg = $true; $rfx = $true }
        if (-not ($fs -and $fg -and $rfx)) {
            $brak = @(); if (-not $fs) { $brak += 'EKRAN' }; if (-not $fg) { $brak += 'FG' }; if (-not $rfx) { $brak += 'REFLEX' }
            $linGrafika = @($linGrafika[0], ('SPRAWDŹ: ' + ($brak -join ' · ')), 'warn')
        }
    } catch {}

    # 2c. Legion Toolkit + moc GPU
    $linLegion = @('LEGION TOOLKIT', 'BRAK ODCZYTU', 'dim'); $tryb = $null; $moc = $null; $mocTxt = ''
    try { $moc = (& nvidia-smi --query-gpu=enforced.power.limit --format=csv,noheader,nounits 2>$null | Select-Object -First 1); if ($moc) { $mocTxt = ' · ' + [int][double]::Parse($moc.Trim(), [Globalization.CultureInfo]::InvariantCulture) + ' W' } } catch { $moc = $null }   # karta NVIDIA (inne: bez odczytu mocy)
    if (Test-LegionToolkit) {
        try {
            $tryb = (& $lltExeV30 feature get power-mode 2>$null | Select-Object -First 1)
            $nazwa = switch ("$tryb".Trim()) { 'godmode' { 'TRYB WŁASNY' } 'extreme' { 'EKSTREMALNY' } 'performance' { 'WYDAJNOŚĆ' } 'balance' { 'ZRÓWNOWAŻONY' } 'quiet' { 'CICHY' } default { "$tryb".ToUpper() } }
            $linLegion = @('LEGION TOOLKIT', ($nazwa + $mocTxt), $(if ("$tryb".Trim() -eq 'godmode') { 'ok' } else { 'warn' }))
        } catch {}
    } else {   # v38: bez Legion Toolkit – zasilanie (laptop na baterii = mniejsza moc)
        $zs = Get-Zasilanie
        $linLegion = @('ZASILANIE', $(if ($zs.ac) { $(if ($zs.bateria) { 'ZASILACZ' } else { 'SIEĆ' }) + $mocTxt } else { "BATERIA $($zs.proc)%" + $mocTxt }), $(if ($zs.ac) { 'ok' } else { 'warn' }))
    }

    # 2d. Ping Starlink
    $ping = Get-Ping
    $pingEt = $(if (Test-MaStarlink) { 'PING STARLINK' } else { 'PING' })   # v38
    $linPing = if ($ping) { @($pingEt, "$ping MS", $(if ($ping -le 45) { 'ok' } else { 'warn' })) } else { @($pingEt, 'BRAK ODPOWIEDZI', 'warn') }
    Log ("Start: Legion=$tryb, ping=$ping ms")

    # 2d'. v7: kontrola przed startem (aktualizacja gry, Windows Update, dysk, RAM, sterownik NVIDIA)
    $kps = $null
    if ($script:statOk) {
        try {
            $kps = Invoke-KontrolaPrzedStartem -SeriaPingow $script:seriaPingow; $script:seriaPingow = $null   # v42.1
            foreach ($kpU in @($kps.uwagi)) { Log ('Przed startem: ' + $kpU) }
            foreach ($kpI in @($kps.info)) { if ($kpI) { Log ('Przed startem (informacja): ' + $kpI) } }
            Log ('Przed startem: sterownik ' + $(if ($kps.producent) { $kps.producent } else { 'NVIDIA' }) + ' ' + $(if ($kps.sterownik) { $kps.sterownik } else { '?' }) + $(if ($kps.ekran) { ', ekran ' + $kps.ekran } else { '' }) + ', wolne na C: ' + $kps.dyskGB + ' GB' + $(if (-not @($kps.uwagi).Count) { ', bez uwag' } else { '' }))
            if ($kps.siec) { Log ('Przed startem: sieć – ' + (Get-OpisSieci $kps.siec -Pelny)) }   # v17
        } catch {}
    }
    if ($script:zombie.Count) {   # v20: Steam nie uruchomi gry, dopóki proces po awarii wisi – rada na panelu startowym
        $uwZ = 'poprzednia gra jeszcze się zamyka w tle, ' + $(if ((Get-PlatformaId) -eq 'steam') { 'Steam' } else { Get-NazwaPlatformy }) + ' na razie jej nie uruchomi – poczekam (do 15 min) i uruchomię ją sam; gdyby proces po awarii nie zniknął – restart komputera'   # v39   # v22: tylko gdy zamknięcie launchera nie pomogło
        Log ('Przed startem: ' + $uwZ)
        if ($kps) { try { $kps.uwagi = @($uwZ) + @($kps.uwagi) } catch {} }
    }

    $linSync = if ($oneDriveWasRunning -or $iCloudWasRunning -or $phoneWasRunning) { @('SYNCHRONIZACJA W TLE', 'WSTRZYMANA', 'ok') } else { @('SYNCHRONIZACJA W TLE', 'BRAK AKTYWNEJ', 'dim') }

    # 2e. Pozwolenie Steamowi i grze na przejęcie fokusu (bez fokusu gra przechodzi na okno bez ramki)
    if (-not ('Win32.Fg' -as [type])) {   # v42.1: raz do DLL (Add-TypeCache), awaryjnie jak dotąd
        try { if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'Win32.Fg' "using System;`r`nusing System.Runtime.InteropServices;`r`nnamespace Win32 {`r`npublic class Fg {`r`n[DllImport(`"user32.dll`")] public static extern bool AllowSetForegroundWindow(uint dwProcessId);`r`n}`r`n}") } } catch {}
        if (-not ('Win32.Fg' -as [type])) { Add-Type -Namespace Win32 -Name Fg -MemberDefinition '[DllImport("user32.dll")] public static extern bool AllowSetForegroundWindow(uint dwProcessId);' -ErrorAction SilentlyContinue }
    }
    [void][Win32.Fg]::AllowSetForegroundWindow([uint32]::MaxValue)

    # 2f. Uruchomienie Call of Duty HQ przez Steam (v39: albo Battle.net / aplikację Xbox – Start-CodGra)
    try { $script:steamStart = @(Get-OknaSteam) } catch {}   # v19
    if (-not $Dolacz) {   # v30: przy dołączeniu gra już działa
        Start-GraPlatformy
    }

    # 2g. Powiadomienie startowe (≈5 s, w trakcie ładowania; znika od razu, gdy pojawi się okno gry – nic nie nachodzi na grę)
    $linieStart = @($linSync, $linKontrola, $linGrafika, $linLegion, $linPing)
    if ($linPoprzednia) { $linieStart = @(,$linPoprzednia) + $linieStart }
    if ($benchStart.Count -and $script:statOk) { try { $lb = Get-LiniaBench; if ($lb) { $linieStart += ,$lb } } catch {} }
    $stanStart = if (@($linieStart | Where-Object { $_[2] -eq 'crit' }).Count) { 'crit' } elseif (@($linieStart | Where-Object { $_[2] -eq 'warn' }).Count) { 'warn' } else { 'ok' }
    $chipStart = switch ($stanStart) { 'crit' { 'BŁĄD' } 'warn' { 'UWAGA' } default { 'AKTYWNY' } }
    if ($kps -and @($kps.uwagi).Count) {
        $linieStart += ,@('PRZED STARTEM', ([string]@($kps.uwagi)[0]).ToUpper(), 'warn')
        if ($stanStart -eq 'ok') { $stanStart = 'warn'; $chipStart = 'UWAGA' }
    }
    $panelStartOk = $false
    if ($Dolacz) { $panelStartOk = $true }   # v30: gra już na ekranie – bez panelu startowego (nic nie może nachodzić na grę)
    elseif ($script:panelOk) {
        try { Show-CodPanel -Model (Get-PanelStartModel $kps) -Seconds 6 -CloseOnGameWindow; $panelStartOk = $true } catch { Log ('Panel startowy: ' + $_.Exception.Message) }
    }
    if (-not $panelStartOk) { Hud $chipStart $stanStart $linieStart 'URUCHAMIANIE GRY' 5 -closeOnGame }

    # Na czas gry skrypt schodzi do najniższego priorytetu i oddaje pamięć (zero wpływu na grę)
    try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'Idle' } catch {}
    try {
        [System.GC]::Collect(); [System.GC]::WaitForPendingFinalizers(); [System.GC]::Collect()
        if (-not ('Win32.Mem' -as [type])) {   # v42.1: raz do DLL (Add-TypeCache), awaryjnie jak dotąd
            try { if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'Win32.Mem' "using System;`r`nusing System.Runtime.InteropServices;`r`nnamespace Win32 {`r`npublic class Mem {`r`n[DllImport(`"psapi.dll`")] public static extern bool EmptyWorkingSet(IntPtr hProcess);`r`n}`r`n}") } } catch {}
            if (-not ('Win32.Mem' -as [type])) { Add-Type -Namespace Win32 -Name Mem -MemberDefinition '[DllImport("psapi.dll")] public static extern bool EmptyWorkingSet(IntPtr hProcess);' -ErrorAction SilentlyContinue }
        }
        [void][Win32.Mem]::EmptyWorkingSet([System.Diagnostics.Process]::GetCurrentProcess().Handle)
    } catch {}

    # 3. Czekanie na start gry (maks. 5 min)
    $waited = 0
    $limitCzekania = if ($script:zombie.Count) { 900 } else { 300 }   # v21: proces po awarii jeszcze się zamyka – czekamy do 15 min
    if ($Dolacz) { $limitCzekania = 20 }   # v30: gra już działała – gdy w międzyczasie zniknęła, nie czekamy 5 min
    while (-not (Test-Game) -and $waited -lt $limitCzekania -and -not $script:stopRequested -and -not $script:suspendEnd) {
        Wait-Seconds 5; $waited += 5
        if ($script:zombie.Count -and -not @(Get-Process -Id @($script:zombie.Keys | ForEach-Object { [int]$_ }) -ErrorAction SilentlyContinue).Count) {   # v20
            $script:zombie = @{}; Log ('Proces gry po awarii zniknął (po {0} s czekania) – uruchamiam grę ponownie' -f $waited)
            Start-Sleep -Seconds 3; Start-GraPlatformy; $waited = 0; $limitCzekania = 300   # v39
        }
    }

    if (Test-Game) {
        $sessionStart = Get-Date
        $script:sessionLive = $true
        Log 'Gra działa – czekam na wyjście; dziennik łącza włączony'
        Start-NetLog
        if ($script:slOk -and $script:netCsv -and (Test-BezStarlinka)) { Log "Starlink: sieć bez Starlinka ($($net.siec)) – odczyt anteny pominięty"; $script:slOk = $false }   # v27
        if ($script:slOk -and $script:netCsv) {   # v17: Starlink co sekundę (bufor anteny czytany co 5 min)
            try { if (Start-StarlinkSesja $sessionStart ($script:netCsv -replace 'lacze_(\d{8}_\d{4})\.csv$', 'starlink_$1.csv')) { Log 'Starlink: odczyt anteny włączony (utrata pakietów, przerwy łącza satelitarnego, przeszkody)' } } catch {}
        }
        # 4. Koniec = brak procesu gry przez 10 s (przeżywa przełączanie MP/kampania), „Zakończ tryb gry” albo usypianie po zamknięciu gry
        $gone = 0; $skan = 0; $bezOkna = 0
        while ($gone -lt 10 -and -not $script:stopRequested -and -not $script:suspendEnd) {
            Wait-Seconds 5
            if ($script:stopRequested -or $script:suspendEnd) { break }
            $krokAw = 1 + [int]$krokAw; if ($oneDriveWasRunning -and ($krokAw % 6) -eq 3) { try { Stop-OneDrivePonownie } catch {} }   # v25
            if (-not $script:awaria) { $script:awaria = Test-AwariaGry $sessionStart $krokAw }   # v16
            if ($script:awaria) { break }
            if ($script:slOk -and $script:sl) { try { Update-StarlinkSesja } catch {} }   # v17
            if ($script:statOk -and $sessionStart -and ((Get-Date) - $script:tPunkt).TotalMinutes -ge 10) { $script:tPunkt = Get-Date; try { [void](Save-PunktSesji $sessionStart $net $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' })) } catch {} }   # v37: punkt kontrolny
            if (Test-Game) {
                $gone = 0; Probe-Net
                if ($script:skanStart) { try { Update-SkanStartowy } catch {} }   # v51
                if ($script:tloOszWl -and ((Get-Date) - $script:tloOszT).TotalSeconds -ge 60) { $script:tloOszT = Get-Date; try { $script:tloOsz = @(Start-TloOszczedne $script:tloOsz -Przypnij:$script:tloOszE) } catch {}; if ($script:tloOszE) { try { $script:wlasneE = @(@($script:wlasneE) + @(Start-WlasneOszczedne (Get-WlasnePidy) $script:wlasneE)) } catch {} } }   # v51: nowe procesy z listy; v52: przypięcie; v57: własne procesy
                $skan++; if ($script:statOk -and ($skan % 3) -eq 0) { try { [void](Invoke-BenchmarkScan) } catch {} }   # nowy raport benchmarku (co ~15 s)
                if (Test-OknoGry) { $script:oknoWidziane = $true; $bezOkna = 0 } elseif ($script:oknoWidziane) { $bezOkna += 5 }   # v23
                if ($bezOkna -ge 15) { $script:koniecPoOknie = $true; break }
            } else { $gone += 5 }
        }
        if ($script:stopRequested) { Log 'Tryb gry zakończony ręcznie'; $wynikStartu = 'reczny' }
        elseif ($script:suspendEnd -and $script:poWybudzeniu) { Log 'Gra zamknięta – sesja zakończona po wybudzeniu systemu'; $wynikStartu = 'wybudzenie' }
        elseif ($script:suspendEnd) { Log 'Gra zamknięta – zakończenie przed uśpieniem systemu'; $wynikStartu = 'usypianie' }
        elseif ($script:awaria) { Log ('Gra zamknięta – awaria gry ({0}, moduł {1}, kod 0x{2}, {3:HH:mm:ss}); launcher i okno błędu mogą zostać – kończę tryb gry' -f $script:awaria.app, $script:awaria.modul, $script:awaria.kod, $script:awaria.czas); $wynikStartu = 'ok' }   # v16
        elseif ($script:koniecPoOknie) { Log 'Gra zamknięta – okno gry zniknęło 15 s temu (procesy gry kończą się jeszcze w tle)'; $wynikStartu = 'ok' }   # v23
        else { Log 'Gra zamknięta'; $wynikStartu = 'ok' }
        $obcN = Get-ObciazenieNarzedzi $sessionStart; if ($obcN) { Log $obcN }   # v16
        if ($script:awaria) { try { Close-PoAwariiGry 'okna' } catch {} }   # v18
        try { Hide-NoweOknaSteam } catch {}   # v19
        if ($script:slOk -and $script:sl) {   # v17: Starlink – ostatnie sekundy, podsumowanie, historia
            try {
                Update-StarlinkSesja -Wymus
                $slP = Get-StarlinkPodsumowanie
                if ($slP) { Log $slP.tekst; Save-StarlinkHistoria $slP $sessionStart (Get-Date) $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' }) }
                elseif ($script:sl.bledy) { Log "Starlink: brak odczytu z anteny ($($script:sl.bledy) prób)" }
            } catch { Log ('Starlink: ' + $_.Exception.Message) }
        }
    } elseif ($script:stopRequested) {
        Log 'Tryb gry zakończony ręcznie przed startem gry'; $wynikStartu = 'reczny'
    } elseif ($script:suspendEnd -and $script:poWybudzeniu) {
        Log 'Wybudzenie przed startem gry – kończę tryb gry'; $wynikStartu = 'wybudzenie'
    } elseif ($script:suspendEnd) {
        Log 'Usypianie przed startem gry – kończę tryb gry'; $wynikStartu = 'usypianie'
    } else {
        Log 'Gra nie wystartowała w ciągu 5 minut'; $wynikStartu = 'timeout'
    }
}
catch {
    $script:bladKrytyczny = $_.Exception.Message
    Log ('BŁĄD KRYTYCZNY: ' + $script:bladKrytyczny)
}
finally {
    try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'Normal' } catch {}
    # 5. Przywrócenie aplikacji (wykona się zawsze, także po błędzie)
    if ($oneDriveWasRunning) { Start-Process $oneDrive -ArgumentList '/background'; Log 'OneDrive: przywrócony' }
    if ($iCloudWasRunning)   { Start-Process 'explorer.exe' -ArgumentList 'shell:AppsFolder\AppleInc.iCloud_nzyj5cx40ttqa!iCloud'; Log 'iCloud: przywrócony' }
    if ($phoneWasRunning)    { Log 'Łącze z telefonem: wznowi się samo' }
    if ($script:pomSesja) { try { if (Stop-PomocnikSesja) { Log 'Pomocnik systemowy: prośba o cofnięcie zmian na czas gry wysłana – wynik w dzienniku ikony i pomocnika' } } catch {} }   # v44; v46: opis zgodny z prawdą
    if ($script:statOk -and $script:optSesja -and $script:optSesja.Count) { try { Stop-OptymalizacjaGry $script:optSesja } catch {} }   # v45
    if ($script:statOk -and @($script:wlasneE).Count) { try { $nWl = Stop-WlasneOszczedne $script:wlasneE; Log ('Własne procesy trybu gry: rdzenie oszczędne zwolnione – ' + $nWl + ' z ' + @($script:wlasneE).Count) } catch {} }   # v57
    if ($script:statOk -and $script:tloOszWl) { try { $nO = Stop-TloOszczedne $script:tloOsz; Log ('Programy w tle: tryb wydajności wyłączony – ' + $nO + ' z ' + @($script:tloOsz).Count + ' proc. (reszta zakończyła się w trakcie)') } catch {} }   # v51
    # 5b. v7: programy w tle z powrotem, wentylatory z powrotem na krzywą Legion
    $chlodzenieSesji = $script:chlodzenieOn
    if ($script:statOk) {
        try { if (@($programyZamkniete).Count) { Restore-ProgramyWTle $programyZamkniete } } catch {}
        if ($script:chlodzenieOn) {
            try { if (Set-ChlodzenieGry $false) { $script:chlodzenieOn = $false } else { Log 'Chłodzenie: UWAGA – nie udało się wyłączyć wentylatorów MAX (wyłącz w Legion Toolkit)' } } catch {}
        }
    }

    # 6. Podsumowanie łącza
    $linLacze = $null
    if ($net.n -gt 0) {
        if ($net.downStart) { $dur = ((Get-Date) - $net.downStart).TotalSeconds; $net.outages++; $net.outSec += $dur; if ($net.downGw) { $net.outGw++ }; $net.downStart = $null }
        $gwAvg = if ($net.gwOk) { [int]($net.gwSum / $net.gwOk) } else { 0 }
        $inAvg = if ($net.inOk) { [int]($net.inSum / $net.inOk) } else { 0 }
        $loss  = [Math]::Round(100 * ($net.n - $net.inOk) / $net.n, 1)
        Log ('Łącze w sesji: pomiarów {0}, antena śr. {1} ms (maks. {2}), internet śr. {3} ms (maks. {4}), brak internetu w {5}% pomiarów, przerwy: {6} (łącznie {7:N0} s, {8}), skoki >150 ms: {9}; plik: {10}' -f $net.n, $gwAvg, $net.gwMax, $inAvg, $net.inMax, $loss, $net.outages, $net.outSec, $(if (Test-BezStarlinka) { "sieć bez Starlinka: $($net.siec)" } else { "w tym lokalnych – antena niedostępna: $($net.outGw)" }), $net.spikes, $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '-' }))
        $linLacze = if ($net.outages -gt 0) { @('ŁĄCZE W SESJI', ('{0} · {1:N0} S' -f (Get-Przerwy $net.outages), $net.outSec), 'warn') }
                    elseif ($net.spikes -gt 0) { @('ŁĄCZE W SESJI', "BEZ PRZERW · SKOKI: $($net.spikes)", 'ok') }
                    else { @('ŁĄCZE W SESJI', "BEZ PRZERW · ŚR. $inAvg MS", 'ok') }
    }

    # 6b. GPU, benchmark, historia sesji
    $linGpu = $null; $linObc = $null; $linCpu = $null; $linBench = $null
    if ($script:statOk) {
        try { if ($sessionStart) { [void](Invoke-BenchmarkScan -BezHud) } } catch {}
        try {
            $gs = Get-GpuSummary
            if ($gs) {   # v40: tylko wartości, które karta podaje (AMD / Intel – bez mocy w W i powodów obniżenia zegara)
                $czG = @(); if ($null -ne $gs.avgT) { $czG += ('śr. {0} °C (maks. {1})' -f $gs.avgT, $gs.maxT) }; if ($null -ne $gs.avgW) { $czG += ('moc śr. {0} W (maks. {1})' -f $gs.avgW, $gs.maxW) }; if ($null -ne $gs.avgC) { $czG += ('zegar śr. {0} MHz' -f $gs.avgC) }
                $czG += ('obciążenie śr. {0}% (na limicie ≥95%: {1}% czasu)' -f $gs.avgU, $gs.fullPct); if ($null -ne $gs.pwrPct) { $czG += ('limit mocy {0}% czasu, limit temperatury {1}%' -f $gs.pwrPct, $gs.thermPct) }
                Log ('GPU w sesji: ' + ($czG -join ', ') + (' (próbek pod obciążeniem: {0})' -f $gs.n) + $(if ($script:gpuZrodlo -eq 'windows') { ' – odczyt z Windows' } else { '' }))
            }
            if ($gs -and $null -ne $gs.vMax) { Log ('VRAM w sesji: maks. {0} / {1} GB · ≥95%: {2}% czasu gry' -f ([string]$gs.vMax).Replace('.', ','), $gs.vTot, $gs.v95Pct) }   # v35
            $linGpu = Get-LiniaGpuSesji; $linObc = Get-LiniaObcGpu
        } catch {}
        try {
            $cs = Get-CpuSummary
            if ($cs) { Log ('CPU w sesji: obciążenie całości śr. {0}%, najbardziej obciążony rdzeń śr. {1}% (≥90%: {2}% czasu), zegar rdzeni P śr. {3} MHz, gra śr. {4}% CPU (próbek w grze: {5})' -f $cs.avgTot, $cs.avgMax, $cs.hotPct, $cs.avgMhz, $(if ($cs.avgGra -ne $null) { $cs.avgGra } else { '-' }), $cs.n) }
            try { $tlc = Get-TekstLimituCpu; if ($tlc) { Log $tlc } } catch {}   # v26.3: zegar pracujących rdzeni P + ograniczenie wydajności CPU
            $linCpu = Get-LiniaCpuSesji
        } catch {}
        try { if (@($script:benchThisSession).Count) { $linBench = Get-LiniaBench } } catch {}
        # v8: klatki z meczu (PresentMon) i procesor w tle
        $linKl = $null
        try {
            Stop-Klatki
            Update-PrzycMeczy -Koniec   # v28: przycięcia w meczach – dokładnie, z całego pliku łącza
            $ks = Get-KlatkiSummary
            if ($ks) {
                Log ('Klatki w meczu: śr. {0} fps, 1% low {1}, 0,1% low {2}, najdłuższa klatka {3} ms, przycięcia ≥25 ms: {4}, ≥50 ms: {5} ({6}/h; razem ze skokiem pingu: {7}, z kartą ≥95%: {8}, z rdzeniem CPU ≥95%: {9}){10}{11}' -f $ks.fps, $ks.low1, $ks.low01, $ks.maksMs, $ks.p25, $ks.p50, ([string]$ks.p50h).Replace('.', ','), $ks.zNet, $ks.zGpu, $ks.zCpu, $(if ($ks.limPct -ne $null) { ", na limicie $($ks.limit) FPS $($ks.limPct)% meczu" } else { '' }),
                    $(if ($ks.lat -ne $null) { ", opóźnienie $(if ($ks.latZr -eq 'wejscie') { 'od myszy do obrazu' } else { 'PC' }) śr. $(Format-Ms $ks.lat) ms (najgorszy 1%: $(Format-Ms $ks.lat99) ms)" } else { ', opóźnienie PC: brak znaczników Reflex z gry' }))   # v40
                if ($ks.p50g -ne $null) { Log ('Przycięcia w samej grze (' + $(if ($ks.bezFg) { 'bez generatora' } else { 'generator aktywny' }) + ' – bez killcamów, odradzania, lobby; {0} min): ≥50 ms: {1}{2}' -f $ks.graMin, $ks.p50g, $(if ($ks.p50gh -ne $null) { ' (' + ([string]$ks.p50gh).Replace('.', ',') + '/h)' } else { '' })) }   # v26.3
                if ($ks.p50m -ne $null) { Log ('Przycięcia w meczach (podział jak w raporcie – bez menu, lobby, rozgrzewki i ekranów ładowania; mecze: {0}, {1} min gry): ≥50 ms: {2}{3}' -f $ks.nMecze, $ks.mMin, $ks.p50m, $(if ($ks.p50mh -ne $null) { ' (' + ([string]$ks.p50mh).Replace('.', ',') + '/h)' } else { '' })) }   # v28
                if ($ks.p50w -ne $null) { Log ('Przycięcia w walce (bez lobby, intro, ładowania mapy i pierwszej minuty na mapie; {0} min): ≥50 ms: {1} ({2}/h)' -f $ks.wMin, $ks.p50w, ([string]$ks.p50wh).Replace('.', ',')) }   # v55
                if ($ks.p50m -gt 0 -and $ks.przyczM) { Log ('Przycięcia w meczach – zbieżne z: ' + (Format-PrzyczM $ks.przyczM $(if ($script:przycMecze) { $script:przycMecze.przTlo } else { $null }))) }   # v29; v48: programy w tle
                $linKl = Get-LiniaKlatek
                try { $wP = Get-WerdyktPriorytetow $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' }); if ($wP) { Log $wP.log } } catch {}   # v13
            } elseif ($script:klatki.blad) { Log ('Klatki: brak pomiaru – ' + $(if ($script:klatki.blad -eq 'brak_uprawnien') { 'konto poza grupą Performance Log Users (playbook, sekcja 18)' } else { $script:klatki.blad })) }
        } catch {}
        try { $tt = Get-TloTop 3; if (@($tt).Count) { Log ('Procesor w tle w meczu (średnio % całego CPU): ' + (Format-Tlo $tt)) } } catch {}
        try {   # v52: rodzaj przycięć w samej grze (Klatki v19) i przerwania sterowników w sesji
            $ksR = Get-KlatkiSummary
            if ($ksR -and $null -ne $ksR.rp -and ($ksR.rp + $ksR.rk + $ksR.rw) -gt 0) { Log ('Przycięcia w grze – rodzaj klatki: silnik gry {0}, karta {1}, wyświetlanie (sterownik / system) {2}' -f $ksR.rp, $ksR.rk, $ksR.rw) }
            $tDpc = Get-TekstDpc; if ($tDpc) { Log $tDpc }
        } catch {}
        try {   # v16: całe tło (wszystko poza grą) i 8 największych – czy jest jeszcze co zamykać
            if ($script:tlo.n -ge 1) {
                $sumaT = 0.0; foreach ($k in @($script:tlo.suma.Keys)) { $sumaT += $script:tlo.suma[$k] / $script:tlo.n }
                Log (('Tło w meczu razem: {0:0.0}% całego CPU (wszystko poza grą); największe: ' -f $sumaT) + (Format-Tlo (Get-TloTop 8)))
            }
        } catch {}
        try { if ($sessionStart) { [void](Update-HistoriaWersji (Get-WersjeTeraz)) } } catch {}   # v29: zmiana w trakcie (np. aktualizacja gry przy starcie przez Steam)
        try { if ($sessionStart) { Update-HistoriaUstawien ([bool]$chlodzenieSesji) $sessionStart } } catch {}   # v61: wentylatory i pole widzenia – do werdyktów „przed i po”
        try { if ($sessionStart) { Save-SesjaHistoria -Start $sessionStart -Koniec (Get-Date) -Wynik $wynikStartu -Net $net -PlikLacza $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' }) } } catch {}
        try { Stop-GpuTelemetry } catch {}
        try { Stop-CpuTelemetry } catch {}
        $script:benchHudPending = $false
    }

    # 7. HUD końcowy
    $linie = @()
    if ($sessionStart) { $d = (Get-Date) - $sessionStart; $linie += ,@('CZAS SESJI', ('{0:00}:{1:00}:{2:00}' -f [int][Math]::Floor($d.TotalHours), $d.Minutes, $d.Seconds), 'ok') }
    else { $linie += ,@('GRA', $(if ($wynikStartu -eq 'timeout') { 'NIE WYSTARTOWAŁA' } else { 'NIE URUCHOMIONA' }), 'warn') }
    if ($linLacze) { $linie += ,$linLacze }
    if ($linGpu)   { $linie += ,$linGpu }
    if ($linObc)   { $linie += ,$linObc }
    if ($linCpu)   { $linie += ,$linCpu }
    if ($linBench) { $linie += ,$linBench }
    if ($linKl)    { $linie += ,$linKl }
    $linie += ,$(if ($oneDriveWasRunning -or $iCloudWasRunning) { @('ONEDRIVE · ICLOUD', 'PRZYWRÓCONE', 'ok') } else { @('ONEDRIVE · ICLOUD', 'NIE BYŁY AKTYWNE', 'dim') })
    $roznice = @()
    try {
        if ($wynikStartu -ne 'usypianie' -and (Test-Path $kontrola)) {
            $pomin = @($script:zombie.Keys | ForEach-Object { [int]$_ }); if ($script:koniecPoOknie) { $pomin += @(Get-Process -Name $codNames -ErrorAction SilentlyContinue | ForEach-Object { [int]$_.Id }) }   # v23: tylko odczyt – gra kończy się w tle
            $roznice = @(& $kontrola -TylkoSprawdz -PomijajPid $pomin | Where-Object { $_ -like 'Roznica*' })
            foreach ($r in $roznice) { Log ('Po sesji: ' + $r) }
            $linie += ,$(if ($roznice.Count -eq 0) { @('USTAWIENIA PO SESJI', 'ZGODNE Z WZORCEM', 'ok') } else { @('USTAWIENIA PO SESJI', "$($roznice.Count) ZMIAN · POPRAWIĘ PRZY STARCIE", 'warn') })
        }
    } catch {}

    # 7a. v7: Doradca po sesji (1–2 najważniejsze wnioski)
    $doradca = $null
    if ($script:statOk -and $sessionStart) {
        try {   # v62: awaria z raportu gry (gra obsłużyła ją sama – bez wpisu w dzienniku Windows)
            [void](Update-AwarieZRaportow); $script:awRaport = Get-AwariaSesji $sessionStart; if ($script:awRaport) { Log ('Raport awarii gry: ' + (Format-AwariaKrotko $script:awRaport) + ' · ' + (Format-StanAwarii $script:awRaport)) }
        } catch { Log ('Raport awarii gry: ' + $_.Exception.Message) }
        try {   # v61: zegar karty spada w meczu
            $script:zwalnia = $null; if (((Get-Date) - $sessionStart).TotalMinutes -ge 20) { $script:zwalnia = Get-ZwalnianieKarty $(if ($script:przycMecze) { $script:przycMecze.mecze } else { @() }) (Get-GpuSummary) ([bool]$chlodzenieSesji) $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' }) }
            Log ('Zegar karty w meczach: ' + $(if ($script:zwalnia) { 'UWAGA – ' + $script:zwalnia.tekst + ' – ' + $script:zwalnia.rada } else { 'stabilny' }))
        } catch {}
        try {
            $doradca = Get-Doradca -Gpu (Get-GpuSummary) -Cpu (Get-CpuSummary) -Net $net -Bench $(if (@($script:benchThisSession).Count) { $script:lastBench } else { $null }) -Roznice @($roznice).Count -Chlodzenie ([bool]$chlodzenieSesji) -Klatki (Get-KlatkiSummary) -Tlo (Get-TloTop 3 -BezSystemowych) -Zwalnianie $script:zwalnia -Awaria $script:awRaport
            Log ('Doradca: ' + $doradca.tekst)
        } catch {}
        try {   # v58: karta na tle poprzednich sesji – temperatura i czas na limicie mocy (kurz, ciepło w pokoju)
            if (((Get-Date) - $sessionStart).TotalMinutes -ge 20) {
                $script:trendKarty = Get-TrendKarty (Get-GpuSummary) $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' })
                if ($script:trendKarty) { Log ('Karta na tle ' + $script:trendKarty.n + ' poprzednich sesji: ' + $script:trendKarty.tekst + $(if ($script:trendKarty.st -eq 'warn') { ' – UWAGA: ' + $script:trendKarty.rada } elseif ($script:trendKarty.st -eq 'info') { ' – informacja: ' + $script:trendKarty.rada } else { ' – w normie' })) }
            }
        } catch {}
        try { $tsk = Get-TloSkoki 3; if (@($tsk).Count) { Log ('Strażnik w tle: ' + (Format-TloSkoki $tsk) + ' – ' + ((@($tsk) | ForEach-Object { $_.nazwa + ': ' + (Get-RadaPrzeszkody $_.nazwa) }) -join '; ')) } else { Log 'Strażnik w tle: bez skoków procesora i dysku w tle' } } catch {}   # v44
    }

    # v64: wszystko przywrócone i sesja zapisana – plik stanu usuwany od razu (wcześniej dopiero po czekaniu do 15 s na pomocnika; wyłączenie komputera w tym czasie = „sesja przerwana”)
    try { Remove-Item $stanPath -Force -ErrorAction SilentlyContinue } catch {}

    if ($script:statOk -and $sessionStart -and $script:pomSesja) {   # v49: proces System (pomocnik v3 kończy próbkowanie kilka sekund po prośbie sesja-koniec)
        try { $pst = Get-PomocnikStan; if ($pst -and [int]$pst.wersja -ge 3) { $sS = $null; for ($i = 0; $i -lt 15 -and -not $sS; $i++) { $sS = Get-SystemSterowniki $sessionStart; if (-not $sS) { Start-Sleep -Seconds 1 } }; if ($sS) { Log ('Proces System w sesji: ' + (Format-SystemSterowniki $sS)) } else { Log 'Proces System w sesji: brak podsumowania od pomocnika (dziennik pomocnika)' } } } catch {}
    }

    if ($script:powerEvt) { try { Unregister-Event -SourceIdentifier 'CodPower' -ErrorAction SilentlyContinue } catch {} }
    Log 'KONIEC trybu gry'
    if ($script:statOk) { try { Save-BledyCiche 'tryb gry (koniec)' } catch {} }   # v33: dziennik cichych błędów

    if ($wynikStartu -eq 'usypianie') {
        Log 'HUD końcowy pominięty – system przechodzi w uśpienie'
    } elseif ((Test-Game) -and -not $script:awaria -and -not $script:koniecPoOknie) {
        Log 'HUD końcowy pominięty – gra nadal działa (nic nie może nachodzić na grę)'
    } elseif ($script:bladKrytyczny) {
        $linie += ,@('BŁĄD', ($script:bladKrytyczny.ToUpper() -replace '^(.{34}).+$', '$1…'), 'crit')
        Hud 'BŁĄD KRYTYCZNY' 'crit' $linie 'SZCZEGÓŁY W GRAJ_COD.LOG' 5
    } elseif ($wynikStartu -eq 'timeout') {
        Hud 'PRZERWANY' 'crit' $linie 'GRA NIE WYSTARTOWAŁA W 5 MIN' 5
    } elseif ($script:panelOk -and $sessionStart -and (Show-PanelKoniec $doradca @($roznice).Count)) {
        # v7: panel końcowy z Doradcą (stara nakładka poniżej – tylko gdy panel się nie pokaże)
    } elseif (@($linie | Where-Object { $_[2] -eq 'warn' }).Count) {
        Hud 'ZAKOŃCZONY' 'warn' $linie 'GG  ·  SESJA ZAPISANA W DZIENNIKU' 5
    } else {
        Hud $(if ($wynikStartu -eq 'reczny') { 'ZAKOŃCZONY RĘCZNIE' } else { 'ZAKOŃCZONY' }) 'off' $linie 'GG  ·  SESJA ZAPISANA W DZIENNIKU' 5
    }

    # 7a-2. v67 (2.0.0): Diagnoza i Autopilot – po zapisaniu meczów tej sesji (panel końcowy)
    if ($script:statOk -and $sessionStart -and $script:netCsv) {
        $plD = Split-Path $script:netCsv -Leaf
        try { Update-DiagnozaSesji $sessionStart (Get-Date) $plD $net (Get-KlatkiSummary) $script:zwalnia } catch {}
        try { if ($script:przycMecze -and $script:przycMecze.koniec -and ((Get-Date) - $sessionStart).TotalMinutes -ge 20) { Add-MeczeHistoria $script:netCsv $script:przycMecze.mecze } } catch {}   # bez panelu końcowego też
        try { Complete-ApSesja $plD } catch {}
    }

    # 7b. v58: karta sesji (PNG w stylu widżetu, Obrazy\COD Godmode) i powiadomienia: rekordy / czysta gra, karta cieplejsza niż zwykle
    if ($script:statOk -and $sessionStart -and $script:netCsv -and $wynikStartu -ne 'usypianie' -and ((Get-Date) - $sessionStart).TotalMinutes -ge 20) {
        try { if (-not $script:kartaSesji) { $script:kartaSesji = New-KartaSesji (Split-Path $script:netCsv -Leaf); if ($script:kartaSesji) { Log ('Karta sesji: ' + (Split-Path $script:kartaSesji -Leaf) + ' (Obrazy\COD Godmode · przy zegarze: Karta ostatniej sesji)') } } } catch { Log ('Karta sesji: ' + $_.Exception.Message) }
        try {
            if (-not $script:rekordy) { $script:rekordy = Get-NoweRekordy (Split-Path $script:netCsv -Leaf) }
            $rekL = @($(if ($script:rekordy) { $script:rekordy.lista }) | Where-Object { $_ })
            if ($rekL.Count) {
                Log ('Rekordy: ' + ($rekL -join ' · '))
                $rekT = $(if (@($rekL | Where-Object { $_ -match '^(najwięcej|najniższe|rekordowa)' }).Count) { 'Nowy rekord!' } else { 'Czysta gra' })
                [void](Send-PowiadomienieGodmode $rekT ((@($rekL | ForEach-Object { $_.Substring(0, 1).ToUpper() + $_.Substring(1) }) -join ' · ') + '. Kliknij – karta sesji trafi do schowka.') 'karta' 'ok')
            }
        } catch {}
        try {   # v61: karta zwalnia (zamiast ogólnego „cieplejsza niż zwykle”) i nowe werdykty zmian
            if ($script:zwalnia) { $zT = [string]$script:zwalnia.tekst; $zR = [string]$script:zwalnia.rada; [void](Send-PowiadomienieGodmode ([string]$script:zwalnia.tytul) ($zT.Substring(0, 1).ToUpper() + $zT.Substring(1) + '. ' + $zR.Substring(0, 1).ToUpper() + $zR.Substring(1) + '.') 'raport' 'warn' -Wazne) }
            foreach ($wz in @($script:werdyktyNowe | Where-Object { $_ } | Select-Object -Last 2)) { [void](Send-PowiadomienieGodmode ('Wynik zmiany: ' + $script:WerdyktNazwy[$wz.ocena]) ((Format-Werdykt $wz) + '.') 'raport' $(if ($wz.ocena -eq 'gorzej') { 'warn' } else { 'info' })) }
        } catch {}
        try { if ($script:trendKarty -and $script:trendKarty.st -ne 'ok' -and -not ($script:zwalnia -and $script:trendKarty.rodzaj -eq 'temp')) { $tkTx = [string]$script:trendKarty.tekst; $tr2 = [string]$script:trendKarty.rada; [void](Send-PowiadomienieGodmode ([string]$script:trendKarty.tytul) ($tkTx.Substring(0, 1).ToUpper() + $tkTx.Substring(1) + '. ' + $tr2.Substring(0, 1).ToUpper() + $tr2.Substring(1) + '.') 'raport' ([string]$script:trendKarty.st)) } } catch {}   # v59: tytuł i stan według przyczyny
    }

    # v23: po panelu końcowym tryb gry znika z zasobnika – raport, sprzątanie po awarii i pilnowanie okna Steam idą już niewidocznie w tle
    if ($sessionStart) { try { $tray.Visible = $false } catch {}; Remove-ZnacznikIkony }   # v42: ikona programu przy zegarze może wrócić

    # 8. Raport sesji (HTML) – w tle, niski priorytet
    if ($script:statOk -and $sessionStart) { try { $script:tRaport = Get-Date; Start-Raport -Otworz:$script:otworzRaport -Kotwica $script:raportKotwica } catch {} }   # v35: kotwica = mecz z paska
    if (-not $script:awaria -and $script:koniecPoOknie -and $sessionStart) {   # v23: awaria mogła przyjść już po zniknięciu okna
        try { $script:awaria = Get-AwariaGry $sessionStart; if ($script:awaria) { Log ('Po wyjściu: awaria gry przy zamykaniu ({0}, {1:HH:mm:ss}) – sprzątam po raporcie' -f $script:awaria.app, $script:awaria.czas) } } catch {}
    }
    if ($script:awaria) {   # v18: po awarii gry – COD HQ zamykany dopiero po zapisaniu raportu
        try {
            Start-Sleep -Seconds 2
            for ($i = 0; $i -lt 45; $i++) {   # v33: raport = nasz PowerShell uruchomiony po $script:tRaport (migawka, bez WMI); bez migawki – czekamy na zapis raportu
                $rap = 0
                try { $rap = @(Get-PomocnicyPs @([CodGm.Procesy]::Wszystkie()) | Where-Object { $script:tRaport -and $_.Start -ge $script:tRaport.AddSeconds(-2) }).Count }
                catch { $rap = $(if ($script:tRaport -and (Test-Path $raportPath) -and (Get-Item $raportPath).LastWriteTime -gt $script:tRaport) { 0 } else { 1 }) }
                if (-not $rap) { break }; Start-Sleep -Seconds 2
            }
            Close-PoAwariiGry 'hq'
        } catch {}
    }
    if ($sessionStart -and $script:koniecPoOknie) {   # v23: gra kończy się jeszcze w tle – tryb gry (już bez ikony) pilnuje okna Steam do jej końca (maks. 3 min)
        try { for ($i = 0; $i -lt 180 -and (Test-Game) -and -not (Test-Path $stanPath); $i++) { Start-Sleep -Seconds 1; [void](Hide-NoweOknaSteam) } } catch {}   # v24.1: nowa sesja (plik stanu) = koniec pilnowania
        if (-not (Test-Game)) { Log ('Po wyjściu: procesy gry zakończyły się w tle ({0:HH:mm:ss})' -f (Get-Date)) }
    }
    if ($sessionStart) { try { for ($i = 0; $i -lt 20 -and -not (Test-Path $stanPath); $i++) { Start-Sleep -Seconds 1; if (Hide-NoweOknaSteam) { break } } } catch {} }   # v19.1: Steam potrafi pokazać okno kilka–kilkanaście sekund po wyjściu z gry – czekamy do 20 s

    try { Save-AwariaHistoria } catch {}   # v36: historia awarii (moment, sterownik, gra)
    if ($script:statOk -and $sessionStart) {   # v62: raport gry bywa gotowy dopiero kilkadziesiąt sekund po awarii; do tego: awaria, która zniknęła po aktualizacji
        try { if (-not $script:awRaport) { [void](Update-AwarieZRaportow); $script:awRaport = Get-AwariaSesji $sessionStart }
            if ($script:awRaport) { $aT = Format-AwariaKrotko $script:awRaport; [void](Send-PowiadomienieGodmode 'Awaria gry' ($aT.Substring(0, 1).ToUpper() + $aT.Substring(1) + '. ' + $(if ($script:awRaport.winny -eq 'sterownik') { 'Sprawdź w raporcie, czy powtarza się na tym sterowniku.' } else { 'Szczegóły w raporcie.' })) 'stabilnosc' 'warn' -Wazne:(@('sterownik', 'program') -contains [string]$script:awRaport.winny)) }
            foreach ($aN in @(Get-AwarieNaprawione)) { [void](Send-PowiadomienieGodmode 'Awaria gry naprawiona' ('Awaria, która wywaliła grę {0} razy, nie wróciła po aktualizacji gry ({1} h grania).' -f $aN.n, ([string][Math]::Round($aN.hPo))) 'stabilnosc' 'ok') } } catch {}
    }
    $tray.Visible = $false
    Remove-ZnacznikIkony   # v42
    $tray.Dispose()
}
