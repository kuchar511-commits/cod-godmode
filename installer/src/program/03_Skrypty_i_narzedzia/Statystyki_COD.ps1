# Statystyki_COD.ps1 – czarna skrzynka GPU (NVML), historia sesji, automatyczny benchmark, porządek w logach, strażnik.
# Dołączany (dot-source) przez Graj_COD.ps1, Raport_COD.ps1 i Straznik_COD.ps1. Każda funkcja łapie własne błędy –
# nic tutaj nie może przerwać trybu gry. Autor: claude-opus-5-5, 6.11.2026 (v6), 7.11.2026 (v7, v8: klatki, procesor w tle, kontrola Windows)
# v16 (27.11.2026): CPU – zegar pracujących rdzeni P (ważony zajętością) i % Performance Limit / flagi; przycięcia w samej grze;
#      historia: przyc50_gra, gra_min, cpu_praca_mhz, cpu_limit_proc (na końcu wiersza).
# v17 (28.11.2026): sieć bez Starlinka (inna sieć / Wi-Fi) – nazwa sieci w kontroli przed startem, przerwy w Doradcy opisane jako Wi-Fi / router tej sieci.
# v18 (28.11.2026): przycięcia liczone tylko w meczach (bez menu, lobby, rozgrzewki, ekranów ładowania) – podział na mecze jak w raporcie
#      (Graj v28 → $script:przycMecze); Get-PrzycOcena = jedna ocena dla panelu, HUD i Doradcy (próg 25/h); historia: przyc50_mecze, mecze_min.
# v19 (28.11.2026): historia wersji (historia_wersji.csv: sterownik NVIDIA, build gry, Windows, grafika z wzorca) – zapis przy starcie
#      i końcu sesji, pierwsze wypełnienie z dziennika i logu Steam; po zmianie grafiki podpowiedź o shaderach na panelu startowym;
#      Doradca: przyczyny przycięć liczone w samych meczach (karta, limit mocy, rdzeń CPU, ping).
# v20 (29.11.2026, COD Godmode): sprawdzenia bez zapisu (program przy zegarze: Invoke-KontrolaPrzedStartem -TylkoOdczyt,
#      Update-HistoriaWersji -BezZapisu), ustawienia trybu (tryb_gry_ustawienia.json: wentylatory MAX), powiadomienia Windows
#      przez program przy zegarze (Send-PowiadomienieGodmode), folder %LOCALAPPDATA%\COD_Godmode.
# v25 (29.11.2026, 1.10.0): Get-RaportSkok – raport otwarty od razu na meczu / sekcji (plik przejściowy z przekierowaniem,
#      bo Windows gubi #kotwicę przy otwieraniu pliku); Start-Raport -Kotwica. 1.10.1: VRAM w statystykach GPU (vMax, vTot, v95Pct),
#      „brak zdarzeń w dzienniku” jako szum diagnostyki.
# v61 (28.12.2026, 2.0.0): norma osobno dla mnożnika generatora i trybu gry, moduł Autopilot_COD.ps1 (Autopilot, Diagnoza, rady po aktualizacjach).
# v60 (25.12.2026, 1.34.2): słabszy sygnał anteny przy dobrym łączu = informacja.
# v59 (25.12.2026, 1.34.1): wskaźniki względem normy z 10 ostatnich sesji – Get-NormaSesji, Get-StanKlatek, Get-StanOpoznienia, Test-KartaHamuje.
# v58 (24.12.2026, 1.34.0): powWazne – tylko najważniejsze powiadomienia (domyślnie), Send-PowiadomienieGodmode -Wazne.
# v57 (24.12.2026, 1.33.3): awaria na mapie „frontend” = lobby; wspólna przyczyna tylko dla tej samej awarii; Reset-PomocnikSesja.
# v56 (23.12.2026, 1.33.1): zmiana instancji w DMZ (odcinek <6 min tuż przed następnym) nie liczy się jako rajd.
# v55 (23.12.2026, 1.33.0): tryb gry (trybGry: dmz | wz | mp) w nazwach i poradach; awarie z raportów gry (crash_reports\*.zip): sygnatura,
#      winny (gra / sterownik / program), powrót po aktualizacji gry; karta sesji przez Tr (język i tryb).
# v54 (23.12.2026, 1.32.0): Get-ZwalnianieKarty, Get-WerdyktyZmian (historia_ustawien.csv: wentylatory, pole widzenia), Get-ProgramTla,
#      Merge-MeczeWiersze (rajd przerwany restartem gry = jeden)
# v53 (22.12.2026, 1.31.3): benchmarki porównywane tylko przy tym samym generatorze klatek (×2 z ×2, ×3 z ×3) – przy limicie FPS mnożnik
#      wprost wyznacza prawdziwe klatki; podpis 1% low w panelu benchmarku mówi, że to najsłabsze klatki
# v52 (22.12.2026, 1.31.0): karta sesji w platynie z obwódką chroma i słupkami rajdów, ustawienia chromaSila / chromaRuch.
# v51 (21.12.2026, 1.30.0): profile grafiki (Get-/Set-ProfilGrafiki: „Opóźnienie” – DLSS Ultra Performance, „Balans” – DLSS Maximum
#      Performance; wzorzec z kopią w _kopie_zapasowe), bez podpowiedzi o Discordzie Phoenix (tylko dla kont Nitro).
# v50 (20.12.2026, 1.29.2): trend karty rozróżnia przyczynę – temperatura wyższa niż zwykle (warn, rada: chłodzenie) albo sam limit mocy
#      przy zwykłej temperaturze (info, „Karta częściej na limicie mocy” – cięższe sceny, nie kurz); pola rodzaj i tytul.
# v49 (19.12.2026, 1.29.0): trend karty (Get-TrendKarty – temperatura i czas na limicie mocy na tle 10 poprzednich sesji; podsumowanie
#      tygodnia: karta °C i limit mocy, ostrzeżenie względem najlepszego z 4 poprzednich tygodni), rekordy i serie (Get-NoweRekordy),
#      karta sesji PNG w stylu widżetu (New-KartaSesji, Copy-KartaDoSchowka – Obrazy\COD Godmode, 30 ostatnich), test A/B: przycięcia przy
#      mapie i menu (historia_meczow.csv: p50p – decydują w testach mapy i menu), podpowiedź o nowym Discordzie (Phoenix) przy starym kliencie.
# v48 (17.12.2026, 1.28.0): własne procesy trybu gry na rdzeniach oszczędnych (Start-/Stop-WlasneOszczedne – CPU sets, bez zmiany
#      priorytetu); wzorzec: Limit klatek w menu (MaxFpsInMenu@0) i V-Sync w menu (VSyncInMenu@0).
# v47 (16.12.2026, 1.27.5): liczą się tylko przycięcia w walce – linia klatek w panelu „PRZYC. W WALCE x/H”, podsumowanie tygodnia
#      „przycięcia w walce x/h” (historia_meczow.csv: p50w ważone minutami walki wmin), test A/B: p50w ważone minutami walki.
# v46 (13.12.2026, 1.27.4): przycięcia w walce (Raport v36: bez lobby, intro, ładowania i pierwszej minuty na mapie) – Get-KlatkiSummary
#      p50w / p50wh / wMin, Get-PrzycOcena wybiera je najpierw (próg 12/h), Doradca „w walce”, historia_sesji: przyc50_walka / walka_min,
#      test A/B: p50w (historia_meczow.csv) przed p50h.
# v45 (13.12.2026, 1.27.3): test A/B liczy też przycięcia ≥50 ms w meczach na godzinę (historia_meczow.csv: p50h; werdykt „mniej
#      przycięć w meczach” / „więcej przycięć w meczach”, historia_testow.csv: p50h_a / p50h_b); rada strażnika dla procesów bez okna
#      (usługi, np. aktualizacja Office) – lista Programów w tle zamyka tylko programy z oknem.
# v44 (12.12.2026, 1.27.2): przerwania sterowników w dzienniku – udział próbek ≥20% rdzenia (było ≥10% – poniżej zwykłego tła).
# v43 (11.12.2026, 1.27.0): przerwania sterowników – czas DPC + przerwań na każdym rdzeniu (liczniki Windows „% DPC Time” i
#      „% Interrupt Time”, bez uprawnień administratora), maksimum z rdzeni w próbce CPU (dpc, dpcR) i w podsumowaniu sesji;
#      Format-RodzajCsv – rodzaj przycięć z Klatki v19 (silnik gry : karta : wyświetlanie) do pliku łącza; Get-KlatkiSummary rp/rk/rw;
#      przypięcie programów w tle do rdzeni oszczędnych (CPU sets – SetProcessDefaultCpuSets, ustawienie optTloE, domyślnie wył.);
#      pomocnik v5 dostaje opcje tlo / tloE (programy uruchomione jako administrator).
# v42 (11.12.2026, 1.26.1): POPRAWKA – Start-TloOszczedne zwracał listę opakowaną w kolejną tablicę (return ,(...) + @() w Graj),
#      więc po grze Stop-TloOszczedne nie trafiał w procesy („0 z 1 proc.”) i programy w tle zostawały w trybie wydajności do
#      ponownego uruchomienia. Teraz płaska lista (Get-TloWpisy spłaszcza też listy zapisane przez 1.26.0).
# v41 (10.12.2026, 1.26.0): programy w tle w trybie wydajności Windows na czas gry (Start-/Stop-TloOszczedne, ustawienie optTlo) i
#      skan startowy gry (Step-SkanStartowy, ustawienie skanDzwiek) – sygnał, gdy proces System przestaje zajmować rdzeń po starcie gry.
# v40 (10.12.2026, 1.25.1): Format-SystemSterowniki – opisy znanych sterowników (jądro Windows, planista DirectX, sterownik NVIDIA,
#      antycheat gry, MSI Afterburner, Microsoft Defender) i kolumna chwil_30proc (pomocnik v4).
# v39 (10.12.2026, 1.25.0): pomocnik v3 – diagnostyka procesu System na czas gry (opcja diag w sesja-start razem z „Sesja bez
#      przeszkód”); Get-SystemSterowniki / Format-SystemSterowniki – podsumowanie sesji z Program Files\COD Godmode\system_sterowniki.csv.
# v38 (10.12.2026, 1.24.0): strażnik w tle zapisuje skoki z każdej próbki ($script:tlo.wiersz → kolumna „tlo” w pliku łącza), żeby każde
#      przycięcie w meczu dało się połączyć z programem, który w tej chwili zajmował procesor lub dysk (Raport v33); Doradca: „program w tle”.
# v37 (09.12.2026, 1.23.2): pomocnik systemowy w wersji 1 (błąd: nie cofał zmian na czas gry) nie dostaje już próśb sesja-start –
#      do aktualizacji pomocnika (Ustawienia → System); Update-HistoriaWersji: $teraz nadpisywał parametr $Teraz (PowerShell nie
#      rozróżnia wielkości liter) – przy dwóch zmianach naraz druga trafiała do historii dopiero przy następnym starcie.
# v36 (09.12.2026, 1.23.0): optymalizacja gry w trybie gry – Tryb własny Legion (Get-/Set-LegionTryb) i tryb zasilania Windows
#      „Najlepsza wydajność” (powrprof, bez uprawnień administratora) na czas gry; ustawienia optLegion / optZasilanie (domyślnie wł.);
#      Get-RejWartosc przez .NET (brak wartości w rejestrze nie jest już cichym błędem w diagnostyce).
# v35 (08.12.2026, 1.22.0): wzorzec jak menu grafiki w grze ($script:WzorzecKategorie, Get-OpisyKluczyGry – dozwolone wartości z komentarzy
#      w plikach gry, Format-WartoscGry); uwaga o shaderach tylko przy zmianach jakości (bez limitu klatek, generowania klatek, Reflex,
#      FOV…); „Windows Update instaluje” tylko, gdy TiWorker naprawdę pracuje (migawka czasu procesora, bez otwierania procesów);
#      strażnik w trakcie gry – skoki procesora i dysku procesów w tle (historia: tlo_skoki, rada co zrobić); pomocnik systemowy
#      (Invoke-Pomocnik, Start-/Stop-PomocnikSesja – Pomocnik_COD.ps1 z uprawnieniami administratora, z cofaniem zmian).
# v34 (05.12.2026, 1.21.0): test A/B ustawień – propozycje z danych (limit klatek, DLSS, cienie), zmiana we wzorcu, porównanie meczów
#      przed / po (historia_meczow.csv), wynik zostaw / cofnij, historia_testow.csv (sekcja na końcu pliku).
# v33.3 (05.12.2026, 1.20.3): szybszy start trybu gry – seria 10 pingów przed grą (ok. 1,8 s) może iść w tle od początku trybu gry
#      (Start-SeriaPingow, równolegle z wstrzymywaniem OneDrive i kontrolą ustawień); Invoke-KontrolaPrzedStartem -SeriaPingow bierze
#      gotowy wynik (te same pingi: 1.1.1.1, 800 ms, co 150 ms), a gdy go nie ma – mierzy jak dotąd.
# v33.2 (05.12.2026, 1.19.2): wersja programu w diagnostyce zgłoszenia – rejestr przez .NET (jak Zasobnik v15), Get-ItemProperty zapasowo.
# v33.1 (04.12.2026, 1.19.1): zegar karty z D3DKMT tylko do maksimum karty (+5%) – Intel zintegrowana w spoczynku podawała 8550 MHz.
# v33 (04.12.2026, 1.19.0): karty AMD i Intel – bez sterownika NVIDIA (brak nvml.dll albo NVML nie startuje) odczyt karty z Windows
#      (CodGpuWin: wybór karty przez DXGI, obciążenie i pamięć z liczników „GPU Engine” / „GPU Adapter Memory”, temperatura i zegar
#      z D3DKMT – jak w Menedżerze zadań); brakujące wartości (moc w W, powody obniżenia zegara) = null, nie 0. Get-KartaGlowna –
#      producent, nazwa i wersja sterownika z rejestru (AMD: wersja Adrenalin); sterownik AMD / Intel w kontroli przed startem i w
#      historii wersji; opóźnienie bez Reflexa: Klatki -Wejscie 1 (od myszy / klawiatury do obrazu). Test: COD_TEST_GPU=windows.
# v32 (03.12.2026, 1.18.0): Get-DiagnostykaZgloszenia – diagnostyka do zgłoszenia problemu na GitHubie (bez danych osobistych).
# v31.1 (03.12.2026, 1.17.1): aplikacja Xbox wykrywana z rejestru pakietów użytkownika (AppModel\Repository\Packages) zamiast
#      Get-AppxPackage, wpisy odinstalowania czytane przez .NET (Microsoft.Win32.Registry) zamiast Get-ItemProperty – wykrywanie
#      ok. 30 ms zamiast 0,45 s i bez kilkudziesięciu MB w programie przy zegarze; Get-AppxPackage tylko bez klucza pakietów.
# v31 (03.12.2026, 1.17.0): platforma gry – Steam, Battle.net albo aplikacja Xbox / PC Game Pass (Get-CodPlatforma, Get-CodWersjaGry,
#      Start-CodGra); ustawienie „platforma” (auto | steam | battlenet | xbox); kontrola aktualizacji w Steam tylko dla gry ze Steama.
# v30 (02.12.2026, 1.16.0): dla innych komputerów – Get-SteamKatalog / Get-CodManifest (gra w dowolnej bibliotece Steam), Get-OneDriveExe,
#      Test-LegionToolkit, Get-NazwaKomputera, Get-EtykietaCelu (cel klatek z limitu gry zamiast stałego „240 Hz”); WhatsApp domyślnie nie
#      zamykany na czas gry (nowe instalacje); uwaga o Wi-Fi bez „Legion Hub”; Test-MaStarlink (teksty o Starlinku tylko u jego
#      użytkowników), Get-Zasilanie (zasilacz / bateria zamiast kafla „Legion” bez Legion Toolkit).
# v29 (01.12.2026, 1.14.0): ustawienie aktualizacjeAuto (sprawdzanie nowych wersji COD Godmode na GitHubie) i rodzaj powiadomień „program”.
# v28.1 (01.12.2026, 1.13.1): odczyt Graj_COD.klatki.json z FileShare.ReadWrite (Klatki zapisuje go co kilka sekund).
# v28 (01.12.2026, 1.13.0): punkt kontrolny sesji co 10 min (punkt_sesji.json – karta, procesor, gra, benchmarki dla sesji
#      przerwanej wyłączeniem komputera), tagi sesji (tagi_sesji.csv: plik łącza → tag), Get-SesjaWiersz.
# v27 (01.12.2026, 1.12.0): historia_awarii.csv – awarie gry z momentem (w meczu / przy wyjściu), wersją sterownika i gry;
#      Get-AwarieOstatnie (Gotowość: awarie w meczu z 7 dni).
# v26 (01.12.2026, 1.11.0): ustawienia panelPrzezr (przezroczystość szkła) i podgladSekcje (sekcje podglądu po najechaniu).
# v24 (29.11.2026, 1.9.1): CodNvml przez Add-TypeCache (DLL) – typ widoczny w każdym wątku programu przy zegarze; wcześniej kompilacja
#      w pamięci w wątku sprawdzenia gotowości blokowała odczyt GPU w głównym wątku („type already exists” przy każdej próbie,
#      kompilacja w obsłudze ruchu myszy → podgląd otwierany kilka razy). Nieudana próba NVML ponawiana najwcześniej po 60 s.
# v23 (29.11.2026, 1.9.0): rozbudowane Ustawienia (UstawieniaDomyslne), Test-PowiadomienieWl (rodzaje, cisza nocna), Add-TypeCache.
# v22 (29.11.2026, 1.8.1): migawka procesów bez WMI i bez otwierania procesów (Initialize-Migawka, Procesy_v1.dll); czas startu Klatek.
# v21 (29.11.2026): podsumowanie tygodnia (Get-PodsumowanieTygodnia, Format-PodsumowanieTygodnia) i benchmark po zmianie wersji
#      (Get-BenchPoZmianie: ostatnia zmiana sterownika / gry, benchmark przed i po – ta sama mapa, render i limit); podpowiedź benchmarku.

$statIc        = [Globalization.CultureInfo]::InvariantCulture
$statUtf8      = New-Object System.Text.UTF8Encoding($false)
$statUtf8Bom   = New-Object System.Text.UTF8Encoding($true)
$histSesjiPath = Join-Path $PSScriptRoot 'historia_sesji.csv'
$histBenchPath = Join-Path $PSScriptRoot 'historia_benchmarkow.csv'
$benchRefPath  = Join-Path $PSScriptRoot 'benchmark_wzorzec.json'
$netLogDir     = Join-Path $PSScriptRoot 'logi_lacza'
$perfDir       = Join-Path $env:LOCALAPPDATA 'Activision\Call of Duty\players\performance_results'
$codDir        = Join-Path (Split-Path $PSScriptRoot -Parent) '07_Call_of_Duty_MW4'
$benchArchDir  = Join-Path $codDir 'benchmarki'
$raportPath    = Join-Path $codDir 'Raport_sesji_COD.html'
$codProcNames  = @('cod', 'sp26-cod', 'cod25-cod', 'cod24-cod')   # v22: JEDYNA lista procesów gry dla Graj, Zasobnik, Hud i Panel (kopie tylko w Klatki – C# – i Kontrola – osobny proces)

# v30 (1.16.0): język interfejsu PL / EN (Jezyk_COD.ps1); bez pliku – wszystko po polsku jak wcześniej
if (Test-Path (Join-Path $PSScriptRoot 'Jezyk_COD.ps1')) { try { . (Join-Path $PSScriptRoot 'Jezyk_COD.ps1') } catch {} }
if (-not (Get-Command Tr -CommandType Function -ErrorAction SilentlyContinue)) {
    function Tr([string]$S) { $S }; function Get-JezykApp { 'pl' }; function Test-JezykEn { $false }; function Reset-JezykApp {}; function Get-TrybGry { '' }
    function Convert-TrDrzewo($El) {}; function Convert-TrMenu($Elementy) {}; function Get-TrDaneJs { $null }; function Save-TrBrak([string]$Plik) {}
}
function Stat-Log([string]$t) { if (Get-Command -Name Log -CommandType Function -ErrorAction SilentlyContinue) { Log $t } }
# v30 (1.16.0): dla każdego komputera – Steam, OneDrive i Legion Toolkit wykrywane (nie stałe ścieżki), nazwa komputera z BIOS,
# etykieta celu klatek z limitu gry (u Marcina „240 Hz”, u innych np. „144 Hz”)
$lltExeV30 = 'C:\Program Files\LenovoLegionToolkit\llt.exe'
function Test-LegionToolkit { return [bool](Test-Path $lltExeV30) }
function Test-MaStarlink {   # v30: użytkownik Starlinka – antena odpowiedziała kiedykolwiek (znacznik w %LOCALAPPDATA%) albo teraz
    if ($null -ne $script:maSl) { return $script:maSl }
    $zn = Join-Path $env:LOCALAPPDATA 'COD_Godmode\starlink.txt'
    $script:maSl = [bool](Test-Path $zn)
    if (-not $script:maSl) {
        try { if (Get-Command Test-StarlinkAntena -ErrorAction SilentlyContinue) { $script:maSl = [bool](Test-StarlinkAntena) } } catch {}
        if ($script:maSl) { try { New-Item -ItemType Directory -Force -Path (Split-Path $zn) | Out-Null; [IO.File]::WriteAllText($zn, (Get-Date).ToString('s')) } catch {} }
    }
    return $script:maSl
}
function Get-Zasilanie {   # v30: zasilacz / bateria (bez Legion Toolkit zamiast kafla „Legion”); komputer stacjonarny = zasilacz
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
        $p = [System.Windows.Forms.SystemInformation]::PowerStatus; $bat = (([int]$p.BatteryChargeStatus) -band 128) -eq 0
        return @{ ac = (-not $bat -or [string]$p.PowerLineStatus -eq 'Online'); bateria = $bat; proc = $(if ($bat) { [int][Math]::Round($p.BatteryLifePercent * 100) } else { $null }) }
    } catch { return @{ ac = $true; bateria = $false; proc = $null } }
}
function Get-NazwaKomputera {
    if ($script:nazwaKomp) { return $script:nazwaKomp }
    $n = ''
    try {
        $b = Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -ErrorAction Stop
        foreach ($k in 'SystemFamily', 'SystemVersion', 'SystemProductName') { $v = ([string]$b.$k).Trim(); if ($v -and $v -notmatch '(?i)to be filled|default string|system product name|not applicable|^none$|^[0-9a-f]{6,}$' -and $v -cnotmatch '^[A-Z0-9_-]{2,12}$') { $n = $v; break } }   # bez samych kodów płyty (np. 83F5, MS-7C91)
        $n = ($n -creplace '\s+\d{2}[A-Z]{2,}[A-Z0-9]*$', '').Trim()   # „Legion Pro 7 16IAX10H” → „Legion Pro 7”
    } catch {}
    if (-not $n) { $n = [string]$env:COMPUTERNAME }
    $script:nazwaKomp = $n; return $n
}
function Get-SteamKatalog { try { $p = ([string](Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath) -replace '/', '\'; if ($p -and (Test-Path $p)) { return $p.TrimEnd('\') } } catch {}; return 'C:\Program Files (x86)\Steam' }
function Get-SteamBiblioteki {
    $st = Get-SteamKatalog; $b = @($st)
    try { $b += @([regex]::Matches([IO.File]::ReadAllText((Join-Path $st 'steamapps\libraryfolders.vdf')), '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' }) } catch {}
    return @($b | ForEach-Object { ([string]$_).TrimEnd('\') } | Where-Object { $_ } | Select-Object -Unique)
}
function Get-CodManifest {   # appmanifest_1938090.acf (Call of Duty) w tej bibliotece Steam, w której jest gra
    if ($script:codManifest -and (Test-Path $script:codManifest)) { return $script:codManifest }
    foreach ($b in (Get-SteamBiblioteki)) { $p = Join-Path $b 'steamapps\appmanifest_1938090.acf'; if (Test-Path $p) { $script:codManifest = $p; return $p } }
    return (Join-Path (Get-SteamKatalog) 'steamapps\appmanifest_1938090.acf')
}
# v31 (1.17.0): platforma gry – Steam, Battle.net albo aplikacja Xbox (PC Game Pass). Tylko rejestr i pliki instalacji (bez otwierania
# procesów gry). Ustawienie „platforma”: auto | steam | battlenet | xbox; auto = jedyna wykryta, przy kilku – ta z najświeższym plikiem
# gry (ostatnio aktualizowana); nic nie wykryte = Steam jak dotąd. COD_TEST_PLATFORMY (plik JSON) – tylko do testów.
function New-CodPlatforma([string]$Id, [string]$Katalog, [string]$Exe, [string]$Start, [string]$Launcher, [string]$Wersja) {
    $n = switch ($Id) { 'battlenet' { 'Battle.net' } 'xbox' { 'aplikacja Xbox' } default { 'Steam' } }
    [pscustomobject]@{ id = $Id; nazwa = $n; katalog = $Katalog; exe = $Exe; start = $Start; launcher = $Launcher; wersja = $Wersja }
}
function Get-CodPlatformyWykryte {
    if ($null -ne $script:codPlatW) { return $script:codPlatW }
    $w = New-Object System.Collections.Generic.List[object]
    if ($env:COD_TEST_PLATFORMY -and (Test-Path $env:COD_TEST_PLATFORMY)) {   # testy: platformy z pliku zamiast z rejestru
        try { $tj = [IO.File]::ReadAllText($env:COD_TEST_PLATFORMY) | ConvertFrom-Json; foreach ($t in $tj) { $w.Add((New-CodPlatforma $t.id $t.katalog $t.exe $t.start $t.launcher $t.wersja)) } } catch {}
        $script:codPlatW = $w.ToArray(); return $script:codPlatW
    }
    try {   # Steam: appmanifest_1938090.acf w dowolnej bibliotece
        foreach ($b in (Get-SteamBiblioteki)) {
            $m = Join-Path $b 'steamapps\appmanifest_1938090.acf'
            if (Test-Path $m) { $k = Join-Path $b 'steamapps\common\Call of Duty HQ'; $w.Add((New-CodPlatforma 'steam' $k (Join-Path $k 'cod.exe') 'steam://rungameid/1938090' '' '')); break }
        }
    } catch {}
    try {   # Battle.net: wpis odinstalowania gry (Blizzard Uninstaller --uid=auks albo „Call of Duty”), klient z wpisu „Battle.net”
        $gk = $null; $bn = $null
        foreach ($kl in 'LM|SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'LM|SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'CU|Software\Microsoft\Windows\CurrentVersion\Uninstall') {
            $rk = $null; try { $rk = $(if ($kl.StartsWith('LM')) { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }).OpenSubKey($kl.Substring(3)) } catch {}
            if (-not $rk) { continue }
            try {
                foreach ($sn in $rk.GetSubKeyNames()) {
                    $sk = $null; try { $sk = $rk.OpenSubKey($sn) } catch {}
                    if (-not $sk) { continue }
                    try {
                        $us = [string]$sk.GetValue('UninstallString'); $dn = [string]$sk.GetValue('DisplayName'); $il = ([string]$sk.GetValue('InstallLocation')).Trim('"').TrimEnd('\')
                        if (-not $bn -and $dn -eq 'Battle.net' -and $il -and (Test-Path (Join-Path $il 'Battle.net.exe'))) { $bn = Join-Path $il 'Battle.net.exe' }
                        if (-not $gk -and $il -and $us -match '(?i)battle\.net|blizzard' -and ($us -match '(?i)uid=auks\b' -or $dn -match '^Call of Duty$') -and (Test-Path $il)) { $gk = $il }
                    } finally { $sk.Close() }
                }
            } finally { $rk.Close() }
        }
        foreach ($p in (Join-Path ${env:ProgramFiles(x86)} 'Battle.net\Battle.net.exe'), (Join-Path $env:ProgramFiles 'Battle.net\Battle.net.exe')) { if (-not $bn -and (Test-Path $p)) { $bn = $p } }
        if (-not $gk) { $p = Join-Path ${env:ProgramFiles(x86)} 'Call of Duty'; if (Test-Path (Join-Path $p '.build.info')) { $gk = $p } }
        if ($gk) {
            $exe = @((Join-Path $gk '_retail_\cod.exe'), (Join-Path $gk 'cod.exe')) | Where-Object { Test-Path $_ } | Select-Object -First 1
            if ($exe -or (Test-Path (Join-Path $gk '.build.info'))) { $w.Add((New-CodPlatforma 'battlenet' $gk ([string]$exe) 'battlenet://AUKS' ([string]$bn) '')) }
        }
    } catch {}
    try {   # aplikacja Xbox / PC Game Pass: pakiet 38985CA0.COREBase (gra „Call of Duty”), start przez shell:AppsFolder
        $px = $null; $pn = $(if ($script:codXboxPakiet) { [string]$script:codXboxPakiet } else { '38985CA0.COREBase' })   # v31.1: @{ il; pfn; ver } z rejestru pakietów użytkownika (bez modułu Appx); inna nazwa pakietu – tylko testy
        $rp = $null; try { $rp = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages') } catch {}
        if ($rp) {
            try {
                foreach ($sn in @($rp.GetSubKeyNames() | Where-Object { $_ -like ($pn + '_*') })) {
                    if ($sn -notmatch ('^' + [regex]::Escape($pn) + '_([\d.]+)_[^_]*_[^_]*_([a-z0-9]+)$')) { continue }
                    $ver = $matches[1]; $pfn = $pn + '_' + $matches[2]
                    $il = ''; $sk = $null; try { $sk = $rp.OpenSubKey($sn); if ($sk) { $il = [string]$sk.GetValue('PackageRootFolder'); $sk.Close() } } catch {}
                    if (-not $il -or -not (Test-Path $il)) { continue }
                    if (-not $px -or [version]$ver -gt [version]$px.ver) { $px = @{ il = $il; pfn = $pfn; ver = $ver } }
                }
            } finally { $rp.Close() }
        } elseif (Get-Command Get-AppxPackage -ErrorAction SilentlyContinue) {
            $pa = @(Get-AppxPackage -Name $pn -ErrorAction Stop | Sort-Object { [version]$_.Version } -Descending)[0]
            if ($pa) { $px = @{ il = [string]$pa.InstallLocation; pfn = [string]$pa.PackageFamilyName; ver = [string]$pa.Version } }
        }
        if ($px) {
            $app = 'codShip'; $il = $px.il
            try { $mf = [xml][IO.File]::ReadAllText((Join-Path $il 'AppxManifest.xml')); $a = [string]@($mf.Package.Applications.Application)[0].Id; if ($a) { $app = $a } } catch {}
            $w.Add((New-CodPlatforma 'xbox' $il (Join-Path $il 'cod.exe') ('shell:AppsFolder\' + $px.pfn + '!' + $app) '' $px.ver))
        }
    } catch {}
    $script:codPlatW = $w.ToArray(); return $script:codPlatW
}
function Get-CodPlatforma {
    if ($script:codPlat) { return $script:codPlat }
    $w = @(Get-CodPlatformyWykryte); $wyb = ''
    try { $wyb = [string](Get-UstawieniaTrybu).platforma } catch {}
    $p = $null
    if ($wyb -and $wyb -ne 'auto') { $p = @($w | Where-Object { $_.id -eq $wyb })[0] }
    if (-not $p -and $w.Count -eq 1) { $p = $w[0] }
    if (-not $p -and $w.Count -gt 1) { $p = @($w | Sort-Object { $d = [datetime]::MinValue; try { if ($_.exe -and (Test-Path $_.exe)) { $d = [IO.File]::GetLastWriteTime($_.exe) } } catch {}; $d } -Descending)[0] }
    if (-not $p) { $k = Join-Path (Get-SteamKatalog) 'steamapps\common\Call of Duty HQ'; $p = New-CodPlatforma 'steam' $k (Join-Path $k 'cod.exe') 'steam://rungameid/1938090' '' '' }
    $script:codPlat = $p; return $p
}
function Reset-CodPlatforma { $script:codPlat = $null; $script:codPlatW = $null }   # po zmianie w Ustawieniach
function Get-NazwaPlatformy([switch]$Duza) { $n = [string](Get-CodPlatforma).nazwa; if ($Duza -and $n) { return $n.Substring(0, 1).ToUpper() + $n.Substring(1) }; return $n }
function Get-CodWersjaGry {   # @{ w; od } – Steam: build z appmanifest (jak dotąd), Battle.net: Version z .build.info, Xbox: wersja pakietu
    $p = Get-CodPlatforma
    try {
        if ($p.id -eq 'steam') {
            $t = [IO.File]::ReadAllText((Get-CodManifest))
            if ($t -match '"buildid"\s+"(\d+)"') { $b = $matches[1]; $od = $null; if ($t -match '"LastUpdated"\s+"(\d+)"') { $od = [DateTimeOffset]::FromUnixTimeSeconds([long]$matches[1]).LocalDateTime }; return @{ w = $b; od = $od } }
            return $null
        }
        if ($p.id -eq 'battlenet') {
            $bi = Join-Path $p.katalog '.build.info'
            if (Test-Path $bi) {
                $l = @([IO.File]::ReadAllLines($bi) | Where-Object { $_ -and $_ -notmatch '^\s*#' })
                if ($l.Count -ge 2) {
                    $h = @($l[0] -split '\|' | ForEach-Object { ($_ -split '!')[0].Trim() }); $iv = [array]::IndexOf($h, 'Version'); $ia = [array]::IndexOf($h, 'Active')
                    foreach ($r in @($l | Select-Object -Skip 1)) {
                        $c = @($r -split '\|'); if ($ia -ge 0 -and $c.Count -gt $ia -and $c[$ia] -ne '1') { continue }   # aktywna gałąź
                        $v = $(if ($iv -ge 0 -and $c.Count -gt $iv) { [string]$c[$iv] } else { '' })
                        if ($v -notmatch '^\d+(\.\d+){2,}$') { $v = [string](@($c | Where-Object { $_ -match '^\d+(\.\d+){2,}$' }) | Select-Object -First 1) }   # inny układ kolumn
                        if ($v) { return @{ w = $v; od = [IO.File]::GetLastWriteTime($bi) } }
                    }
                }
            }
        }
        if ($p.id -eq 'xbox' -and $p.wersja) { return @{ w = [string]$p.wersja; od = $null } }
        if ($p.exe -and (Test-Path $p.exe)) { $v = [Diagnostics.FileVersionInfo]::GetVersionInfo($p.exe).FileVersion; if ($v) { return @{ w = ([string]$v).Trim(); od = [IO.File]::GetLastWriteTime($p.exe) } } }
    } catch {}
    return $null
}
function Start-CodGra {   # uruchomienie gry przez jej platformę; zwraca wpis do dziennika
    $p = Get-CodPlatforma
    if ($p.id -eq 'battlenet') {   # klient Battle.net otwiera grę (u części kont tylko jej kartę – wtedy Graj w Battle.net)
        if ($p.launcher -and (Test-Path $p.launcher)) { Start-Process $p.launcher -ArgumentList '--exec="launch AUKS"' } else { Start-Process 'battlenet://AUKS' }
        return 'Call of Duty: uruchamianie przez Battle.net'
    }
    if ($p.id -eq 'xbox' -and $p.start) { Start-Process $p.start; return 'Call of Duty: uruchamianie przez aplikację Xbox' }
    Start-Process 'steam://rungameid/1938090'
    return 'Call of Duty: uruchamianie przez Steam'
}
# v32 (1.18.0): zgłoszenie problemu na GitHubie – diagnostyka bez danych osobistych: wersje, Windows, model komputera z BIOS,
# karta i procesor, platforma gry, dodatki, ostatnie zdarzenia gry z dziennika (bez nazwy użytkownika, ścieżek profilu, nazw sieci)
function Get-DiagnostykaZgloszenia {
    $l = New-Object System.Collections.Generic.List[string]
    $tak = { param($b) $(if ($b) { 'yes' } else { 'no' }) }
    $wer = ''; try { $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Uninstall\COD_Godmode'); if ($k) { try { $wer = [string]$k.GetValue('DisplayVersion') } finally { $k.Close() } } } catch {}   # v33.2
    if (-not $wer) { try { $wer = [string](Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\COD_Godmode' -ErrorAction Stop).DisplayVersion } catch {} }
    $l.Add('COD Godmode ' + $(if ($wer) { $wer } else { '?' }) + ' · language ' + (Get-JezykApp))
    try { $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop; $l.Add(('Windows {0} {1} (build {2}.{3})' -f $(if ([int]$cv.CurrentBuild -ge 22000) { '11' } else { '10' }), $cv.DisplayVersion, $cv.CurrentBuild, $cv.UBR)) } catch {}
    try { $nk = Get-NazwaKomputera; $l.Add('PC: ' + $(if ($nk -and $nk -ne $env:COMPUTERNAME) { $nk } else { 'model unknown' })) } catch {}
    try { $l.Add('GPU readout: ' + $(if ($script:gpuZrodlo -eq 'nvml') { 'NVIDIA NVML' } elseif ($script:gpuZrodlo -eq 'windows') { 'Windows · ' + [CodGpuWin]::Opis() } else { 'none' })) } catch {}   # v33
    try { foreach ($vc in @(Get-CimInstance Win32_VideoController -ErrorAction Stop)) { $nv = $(if ($vc.Name -match 'NVIDIA') { ConvertTo-WersjaNv ([string]$vc.DriverVersion) } else { $null }); $l.Add('GPU: ' + $vc.Name + ' · driver ' + $(if ($nv) { $nv } else { [string]$vc.DriverVersion })) } } catch {}
    try { $cpu = @(Get-CimInstance Win32_Processor -ErrorAction Stop)[0]; $ram = [Math]::Round((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1GB); $l.Add('CPU: ' + ([string]$cpu.Name).Trim() + ' · RAM ' + $ram + ' GB') } catch {}
    try {
        $p = Get-CodPlatforma; $w = @(Get-CodPlatformyWykryte); $wyb = 'auto'; try { $wyb = [string](Get-UstawieniaTrybu).platforma } catch {}
        $gv = Get-CodWersjaGry
        $l.Add(('Game platform: {0} (setting: {1}; detected: {2}) · game {3} · game file found: {4}' -f $p.id, $wyb, $(if ($w.Count) { (@($w | ForEach-Object { $_.id }) -join ', ') } else { 'none' }), $(if ($gv) { $gv.w } else { '?' }), (& $tak ($p.exe -and (Test-Path $p.exe)))))
        if ($p.id -eq 'battlenet') { $l.Add('Battle.net client found: ' + (& $tak ($p.launcher -and (Test-Path $p.launcher)))) }
        if ($p.id -eq 'xbox') { $l.Add('Xbox launch: ' + ([string]$p.start -replace '^.*\\', '')) }
    } catch {}
    $ex = @()
    try { $ex += 'Legion Toolkit ' + (& $tak (Test-LegionToolkit)) } catch {}
    try { $ex += 'Starlink ' + (& $tak (Test-Path (Join-Path $env:LOCALAPPDATA 'COD_Godmode\starlink.txt'))) } catch {}
    try { $ex += 'PresentMon ' + (& $tak (Get-PresentMonExe)) } catch {}
    try { $ex += 'frame permission ' + (& $tak (Test-UprawnieniaKlatek)) } catch {}
    try { $ex += 'settings template ' + (& $tak (Test-Path (Join-Path $PSScriptRoot 'COD_wzorzec.json'))) } catch {}
    if ($ex.Count) { $l.Add('Extras: ' + ($ex -join ' · ')) }
    try {   # ostatnie zdarzenia gry (start, uruchamianie przez platformę, gra działa / nie wystartowała / zamknięta, awaria)
        $lp = Join-Path $PSScriptRoot 'Graj_COD.log'
        if (Test-Path $lp) {
            $wz = 'START trybu gry|KONIEC trybu gry|Call of Duty: uruchamianie|Start gry przez platformę|Gra działa|Gra nie wystartowała|Gra zamknięta|Po awarii|dołączenie|Tryb gry zakończony'
            $wsz = Read-LinieWspolne $lp   # lista wierszy (zwracana w całości – przed filtrem trzeba ją rozwinąć)
            $zd = @($wsz | Where-Object { $_ -match $wz } | Select-Object -Last 12)
            if ($zd.Count) {
                $l.Add('Last game events (Graj_COD.log):')
                foreach ($z in $zd) { $z = [string]$z; if ($env:USERPROFILE) { $z = $z.Replace($env:USERPROFILE, '%USERPROFILE%') }; if ($env:USERNAME -and $env:USERNAME.Length -ge 3) { $z = $z.Replace($env:USERNAME, '<user>') }; $l.Add('  ' + $z) }
            }
        }
    } catch {}
    return ($l.ToArray() -join "`n")
}
function Get-OneDriveExe {   # OneDrive bywa w Program Files (Marcin) albo w profilu użytkownika (większość komputerów)
    try { $t = [string](Get-ItemProperty 'HKCU:\Software\Microsoft\OneDrive' -ErrorAction Stop).OneDriveTrigger; if ($t -and (Test-Path $t)) { return $t } } catch {}
    foreach ($p in (Join-Path $env:LOCALAPPDATA 'Microsoft\OneDrive\OneDrive.exe'), 'C:\Program Files\Microsoft OneDrive\OneDrive.exe', 'C:\Program Files (x86)\Microsoft OneDrive\OneDrive.exe') { if (Test-Path $p) { return $p } }
    return 'C:\Program Files\Microsoft OneDrive\OneDrive.exe'
}
$script:CelBezFg = 120   # v62 (2.0.3): cel klatek w grze bez generatora (limit gry 200+ jest wtedy poza zasięgiem i nic nie mówi)
function Get-EtykietaCelu($Limit = $null) {   # „240 Hz” – czas na limicie klatek; bez limitu w grze: „na limicie”
    $l = 0; try { if ($null -ne $Limit -and "$Limit" -ne '') { $l = [int][double]::Parse(("$Limit").Replace(',', '.'), [Globalization.CultureInfo]::InvariantCulture) } } catch {}
    if ($l -lt 30) { $l = [int]$script:fpsLimit }
    if ($l -lt 30 -and -not $script:celSpr) { $script:celSpr = $true; try { $script:celZGry = [int](Get-FpsLimit) } catch {} }
    if ($l -lt 30) { $l = [int]$script:celZGry }
    if ($l -eq $script:CelBezFg) { return "$l FPS" }   # v62: cel bez generatora klatek
    if ($l -ge 30) {   # limit tuż pod odświeżaniem monitora (np. 237 przy 240 Hz z G-SYNC) → etykieta odświeżania
        foreach ($hz in 60, 75, 90, 100, 120, 144, 160, 165, 170, 175, 180, 200, 240, 280, 300, 360, 480, 500, 540) { if ($hz -ge $l -and $hz - $l -le 10) { return "$hz Hz" } }
        return "$l FPS"
    }
    return 'na limicie'
}
function Get-Odmiana([int]$n, [string]$jeden, [string]$kilka, [string]$wiele) {
    if ($n -eq 1) { return $jeden }
    if ($n % 10 -ge 2 -and $n % 10 -le 4 -and ($n % 100 -lt 12 -or $n % 100 -gt 14)) { return $kilka }
    return $wiele
}
function Format-Proc($v) {
    if ($v -eq $null) { return '' }
    $t = ([Math]::Round([double]$v, 1)).ToString('0.#', $statIc).Replace('.', ',')
    if ([double]$v -ge 0) { '+' + $t + '%' } else { $t + '%' }
}
function ConvertTo-Liczba($v) {
    $s = ([string]$v).Trim().Replace(',', '.')
    if ($s -match '^-?\d+(\.\d+)?$') { return [double]::Parse($s, $statIc) }
    return $null
}
function Write-CsvRow([string]$Path, [string[]]$Cols, [hashtable]$R) {
    if (-not (Test-Path $Path)) { [IO.File]::WriteAllText($Path, ($Cols -join ';') + "`r`n", $statUtf8Bom) }
    else {
        $naglowek = ($Cols -join ';')
        $wiersze = [IO.File]::ReadAllLines($Path, [Text.Encoding]::UTF8)
        if ($wiersze.Count -and $wiersze[0] -ne $naglowek -and $naglowek.StartsWith($wiersze[0] + ';')) {   # nowe kolumny na końcu → tylko nagłówek
            $wiersze[0] = $naglowek; [IO.File]::WriteAllLines($Path, $wiersze, $statUtf8Bom)
        }
    }
    $line = ($Cols | ForEach-Object { ([string]$R[$_]) -replace '[;\r\n]', ' ' }) -join ';'
    [IO.File]::AppendAllText($Path, $line + "`r`n", $statUtf8)
}

# =====================================================================================================
# 1. Czarna skrzynka GPU – odczyt wprost ze sterownika NVIDII (nvml.dll), bez uruchamiania nvidia-smi
# =====================================================================================================
$script:nvmlOk = $false; $script:nvmlProba = [datetime]::MinValue
$script:gpuZrodlo = $null; $script:gpuWinProba = [datetime]::MinValue   # v33: 'nvml' (NVIDIA) | 'windows' (AMD, Intel) | $null
$gpuS = @{ n = 0; load = 0; tSum = 0.0; tMax = 0.0; wSum = 0.0; wMax = 0.0; cSum = 0.0; uSum = 0.0; full = 0; pwr = 0; therm = 0; last = $null; lastAt = $null; vN = 0; v95 = 0; vMax = 0.0; vTot = 0.0
           tN = 0; wN = 0; cN = 0; lN = 0 }   # v25: v* – pamięć karty (VRAM); v33: liczba próbek z temperaturą / mocą / zegarem / powodami obniżenia zegara

function Start-GpuTelemetry {
    if ($script:nvmlOk) { return $true }
    $nvDll = ($env:COD_TEST_GPU -ne 'windows') -and (Test-Path (Join-Path $env:SystemRoot 'System32\nvml.dll'))   # v33: sterownik NVIDIA zainstalowany (test: COD_TEST_GPU=windows)
    if ($script:gpuZrodlo -eq 'windows' -and (-not $nvDll -or ((Get-Date) - $script:nvmlProba).TotalSeconds -lt 600)) { return $true }   # v33: odczyt z Windows; NVML ponawiany co 10 min
    if (-not $script:gpuZrodlo -and ((Get-Date) - $script:nvmlProba).TotalSeconds -lt 60) { return $false }   # v24: po nieudanej próbie – najwcześniej za 60 s (bez kompilacji co sekundę)
    $script:nvmlProba = Get-Date
    $nvBrak = -not $nvDll
    if ($nvDll) {
    try {
        if (-not ('CodNvml' -as [type])) {
            $nvmlSrc = @'
using System;
using System.Runtime.InteropServices;
public static class CodNvml {
    [StructLayout(LayoutKind.Sequential)] struct Util { public uint gpu; public uint memory; }
    [DllImport("nvml.dll", EntryPoint = "nvmlInit_v2")] static extern int Init();
    [DllImport("nvml.dll", EntryPoint = "nvmlShutdown")] static extern int Shutdown();
    [DllImport("nvml.dll", EntryPoint = "nvmlDeviceGetHandleByIndex_v2")] static extern int Handle(uint i, out IntPtr d);
    [DllImport("nvml.dll", EntryPoint = "nvmlDeviceGetTemperature")] static extern int Temp(IntPtr d, int sensor, out uint t);
    [DllImport("nvml.dll", EntryPoint = "nvmlDeviceGetPowerUsage")] static extern int Power(IntPtr d, out uint mw);
    [DllImport("nvml.dll", EntryPoint = "nvmlDeviceGetClockInfo")] static extern int Clock(IntPtr d, int type, out uint mhz);
    [DllImport("nvml.dll", EntryPoint = "nvmlDeviceGetUtilizationRates")] static extern int Utilization(IntPtr d, out Util u);
    [DllImport("nvml.dll", EntryPoint = "nvmlDeviceGetCurrentClocksEventReasons")] static extern int Reasons(IntPtr d, out ulong r);
    [DllImport("nvml.dll", EntryPoint = "nvmlDeviceGetCurrentClocksThrottleReasons")] static extern int ReasonsOld(IntPtr d, out ulong r);
    static IntPtr dev = IntPtr.Zero;
    public static bool Start() {
        try { if (Init() != 0) return false; IntPtr d; if (Handle(0, out d) != 0) return false; dev = d; return true; }
        catch { return false; }
    }
    public static void Stop() { try { if (dev != IntPtr.Zero) { dev = IntPtr.Zero; Shutdown(); } } catch { } }
    // [temperatura C, moc W, zegar MHz, obciazenie %, powody obnizenia zegara]; -1 = brak odczytu
    public static double[] Read() {
        double[] r = new double[] { -1, -1, -1, -1, -1 };
        if (dev == IntPtr.Zero) return r;
        uint v; ulong q; Util u;
        try { if (Temp(dev, 0, out v) == 0) r[0] = v; } catch { }
        try { if (Power(dev, out v) == 0) r[1] = v / 1000.0; } catch { }
        try { if (Clock(dev, 0, out v) == 0) r[2] = v; } catch { }
        try { if (Utilization(dev, out u) == 0) r[3] = u.gpu; } catch { }
        try { if (Reasons(dev, out q) == 0) r[4] = q; }
        catch (EntryPointNotFoundException) { try { if (ReasonsOld(dev, out q) == 0) r[4] = q; } catch { } }
        catch { }
        return r;
    }
}
'@
            $okT = $false; try { $okT = [bool](Add-TypeCache 'CodNvml' $nvmlSrc) } catch {}   # v24: DLL w %LOCALAPPDATA%\COD_Godmode – ten sam typ w każdym wątku
            if (-not $okT -and -not ('CodNvml' -as [type])) { Add-Type -TypeDefinition $nvmlSrc }
        }
        $script:nvmlOk = [CodNvml]::Start()
        if (-not $script:nvmlOk) { $nvBrak = $true }   # v33: NVML działa, ale nie widzi karty NVIDIA → odczyt z Windows
    } catch { $script:nvmlOk = $false }
    }
    if ($script:nvmlOk) {
        if ($script:gpuZrodlo -eq 'windows') { try { [CodGpuWin]::Stop() } catch {}; Stat-Log 'GPU: odczyt ze sterownika NVIDIA (NVML) przywrócony' }
        $script:gpuZrodlo = 'nvml'; return $true
    }
    if ($script:gpuZrodlo -eq 'windows') { return $true }
    if ($nvBrak -and (Start-GpuWindows)) { $script:gpuZrodlo = 'windows'; Stat-Log ('GPU: odczyt z Windows (bez sterownika NVIDIA) – ' + [CodGpuWin]::Opis()); return $true }   # v33
    Stat-Log 'GPU: odczyt ze sterownika (NVML) niedostępny – statystyki GPU pominięte'
    return $false
}
function Stop-GpuTelemetry {
    try { if ($script:nvmlOk) { [CodNvml]::Stop() } } catch {}; $script:nvmlOk = $false
    try { if ($script:gpuZrodlo -eq 'windows') { [CodGpuWin]::Stop() } } catch {}; $script:gpuZrodlo = $null   # v33
}
# v33: odczyt karty z Windows (AMD, Intel; NVIDIA bez NVML) – DXGI + liczniki wydajności + D3DKMT, bez sterownika producenta i bez gry
$gpuWinSrc = @'
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.InteropServices;
using System.Text;

// Odczyt karty graficznej dowolnego producenta (AMD, Intel, NVIDIA) z Windows – bez sterownika producenta i bez dostępu do gry:
// wybór karty: DXGI (najwięcej pamięci dedykowanej, bez karty programowej); obciążenie i pamięć: liczniki „GPU Engine” i
// „GPU Adapter Memory” (te same co Menedżer zadań); temperatura i zegar: D3DKMT (dane wydajności karty z jądra grafiki Windows).
public static class CodGpuWin
{
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct DXGI_ADAPTER_DESC1
    {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Description;
        public uint VendorId, DeviceId, SubSysId, Revision;
        public UIntPtr DedicatedVideoMemory, DedicatedSystemMemory, SharedSystemMemory;
        public uint LuidLow; public int LuidHigh;
        public uint Flags;
    }
    [ComImport, Guid("29038f61-3839-4626-91fd-086879011a05"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IDXGIAdapter1
    {
        void _SetPrivateData(); void _SetPrivateDataInterface(); void _GetPrivateData(); void _GetParent();
        void _EnumOutputs(); void _GetDesc(); void _CheckInterfaceSupport();
        [PreserveSig] int GetDesc1(out DXGI_ADAPTER_DESC1 d);
    }
    [ComImport, Guid("770aae78-f26f-4dba-a829-253c83d1b387"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IDXGIFactory1
    {
        void _SetPrivateData(); void _SetPrivateDataInterface(); void _GetPrivateData(); void _GetParent();
        void _EnumAdapters(); void _MakeWindowAssociation(); void _GetWindowAssociation(); void _CreateSwapChain(); void _CreateSoftwareAdapter();
        [PreserveSig] int EnumAdapters1(uint i, out IDXGIAdapter1 a);
    }
    [DllImport("dxgi.dll")] static extern int CreateDXGIFactory1([In] ref Guid riid, out IntPtr f);

    [StructLayout(LayoutKind.Sequential)] struct OPENADAPTERFROMLUID { public uint LuidLow; public int LuidHigh; public uint hAdapter; }
    [StructLayout(LayoutKind.Sequential)] struct CLOSEADAPTER { public uint hAdapter; }
    [StructLayout(LayoutKind.Sequential)] struct QUERYADAPTERINFO { public uint hAdapter; public int Type; public IntPtr pData; public uint DataSize; }
    [StructLayout(LayoutKind.Sequential)] struct ADAPTER_PERFDATA
    {
        public uint PhysicalAdapterIndex;
        public ulong MemoryFrequency, MaxMemoryFrequency, MaxMemoryFrequencyOC, MemoryBandwidth, PCIEBandwidth;
        public uint FanRPM, Power, Temperature;   // Power: dziesiąte części procenta; Temperature: dziesiąte części °C
        public byte PowerStateOverride;
    }
    [StructLayout(LayoutKind.Sequential)] struct NODE_PERFDATA
    {
        public uint NodeOrdinal, PhysicalAdapterIndex;
        public ulong Frequency, MaxFrequency, MaxFrequencyOC;   // Hz
        public uint Voltage, VoltageMax, VoltageMaxOC;
        public ulong MaxTransitionLatency;
    }
    [DllImport("gdi32.dll")] static extern int D3DKMTOpenAdapterFromLuid(ref OPENADAPTERFROMLUID p);
    [DllImport("gdi32.dll")] static extern int D3DKMTCloseAdapter(ref CLOSEADAPTER p);
    [DllImport("gdi32.dll")] static extern int D3DKMTQueryAdapterInfo(ref QUERYADAPTERINFO p);
    const int KMTQAITYPE_NODEPERFDATA = 61, KMTQAITYPE_ADAPTERPERFDATA = 62;

    [DllImport("pdh.dll", CharSet = CharSet.Unicode)] static extern uint PdhOpenQuery(string src, IntPtr user, out IntPtr q);
    [DllImport("pdh.dll", CharSet = CharSet.Unicode, EntryPoint = "PdhAddEnglishCounterW")] static extern uint PdhAddEnglishCounter(IntPtr q, string path, IntPtr user, out IntPtr c);
    [DllImport("pdh.dll")] static extern uint PdhCollectQueryData(IntPtr q);
    [DllImport("pdh.dll", CharSet = CharSet.Unicode, EntryPoint = "PdhGetFormattedCounterArrayW")] static extern uint PdhGetFormattedCounterArray(IntPtr c, uint fmt, ref uint size, out uint count, IntPtr buf);
    [DllImport("pdh.dll")] static extern uint PdhCloseQuery(IntPtr q);
    const uint PDH_MORE_DATA = 0x800007D2, PDH_FMT_DOUBLE = 0x200, PDH_FMT_LARGE = 0x400, PDH_FMT_NOCAP100 = 0x8000;

    static readonly object L = new object();
    static bool ok;
    static uint luidLow; static int luidHigh; static string luidTxt = "";
    static uint hAd; static int wezel = -1; static double pamiecGB = -1;
    static IntPtr q = IntPtr.Zero, cEng = IntPtr.Zero, cMem = IntPtr.Zero;
    static DateTime tZbior = DateTime.MinValue;
    public static string Nazwa = "", Producent = "", Blad = "";
    public static uint VendorId;
    public static bool Zintegrowana;

    static string Prod(uint v, string opis)
    {
        if (v == 0x10DE) return "NVIDIA"; if (v == 0x1002 || v == 0x1022) return "AMD"; if (v == 0x8086) return "Intel";
        if (opis.IndexOf("NVIDIA", StringComparison.OrdinalIgnoreCase) >= 0) return "NVIDIA";
        if (opis.IndexOf("AMD", StringComparison.OrdinalIgnoreCase) >= 0 || opis.IndexOf("Radeon", StringComparison.OrdinalIgnoreCase) >= 0) return "AMD";
        if (opis.IndexOf("Intel", StringComparison.OrdinalIgnoreCase) >= 0) return "Intel";
        return "";
    }

    // Wszystkie karty (do diagnostyki): nazwa | producent | pamięć dedykowana GB | luid
    public static string[] Karty()
    {
        List<string> w = new List<string>();
        try
        {
            Guid g = typeof(IDXGIFactory1).GUID; IntPtr pf;
            if (CreateDXGIFactory1(ref g, out pf) != 0 || pf == IntPtr.Zero) return w.ToArray();
            IDXGIFactory1 f = (IDXGIFactory1)Marshal.GetObjectForIUnknown(pf); Marshal.Release(pf);
            try
            {
                for (uint i = 0; i < 16; i++)
                {
                    IDXGIAdapter1 a; if (f.EnumAdapters1(i, out a) != 0 || a == null) break;
                    try
                    {
                        DXGI_ADAPTER_DESC1 d; if (a.GetDesc1(out d) != 0) continue;
                        w.Add(string.Format(CultureInfo.InvariantCulture, "{0} | {1} | {2:0.0} GB | 0x{3:X8}_0x{4:X8} | flagi {5}", (d.Description ?? "").Trim(), Prod(d.VendorId, d.Description ?? ""),
                            d.DedicatedVideoMemory.ToUInt64() / 1073741824.0, (uint)d.LuidHigh, d.LuidLow, d.Flags));
                    }
                    finally { Marshal.ReleaseComObject(a); }
                }
            }
            finally { Marshal.ReleaseComObject(f); }
        }
        catch (Exception ex) { w.Add("błąd: " + ex.Message); }
        return w.ToArray();
    }

    public static bool Start()
    {
        lock (L)
        {
            if (ok) return true;
            Blad = "";
            try
            {
                Guid g = typeof(IDXGIFactory1).GUID; IntPtr pf;
                int hr = CreateDXGIFactory1(ref g, out pf);
                if (hr != 0 || pf == IntPtr.Zero) { Blad = "DXGI " + hr.ToString("X"); return false; }
                IDXGIFactory1 f = (IDXGIFactory1)Marshal.GetObjectForIUnknown(pf); Marshal.Release(pf);
                ulong najw = 0; bool jest = false;
                try
                {
                    for (uint i = 0; i < 16; i++)
                    {
                        IDXGIAdapter1 a; if (f.EnumAdapters1(i, out a) != 0 || a == null) break;
                        try
                        {
                            DXGI_ADAPTER_DESC1 d; if (a.GetDesc1(out d) != 0) continue;
                            if ((d.Flags & 2) != 0 || d.VendorId == 0x1414) continue;   // karta programowa (Microsoft Basic Render)
                            ulong m = d.DedicatedVideoMemory.ToUInt64();
                            if (!jest || m > najw)
                            {
                                jest = true; najw = m; luidLow = d.LuidLow; luidHigh = d.LuidHigh; VendorId = d.VendorId;
                                Nazwa = (d.Description ?? "").Trim(); Producent = Prod(d.VendorId, Nazwa);
                            }
                        }
                        finally { Marshal.ReleaseComObject(a); }
                    }
                }
                finally { Marshal.ReleaseComObject(f); }
                if (!jest) { Blad = "brak karty"; return false; }
                pamiecGB = najw / 1073741824.0;
                Zintegrowana = najw < 1073741824UL;   // < 1 GB pamięci dedykowanej = karta zintegrowana (pamięć współdzielona z RAM)
                luidTxt = string.Format(CultureInfo.InvariantCulture, "luid_0x{0:X8}_0x{1:X8}", (uint)luidHigh, luidLow);

                OPENADAPTERFROMLUID o = new OPENADAPTERFROMLUID(); o.LuidLow = luidLow; o.LuidHigh = luidHigh;
                if (D3DKMTOpenAdapterFromLuid(ref o) == 0) hAd = o.hAdapter;

                if (PdhOpenQuery(null, IntPtr.Zero, out q) != 0) { q = IntPtr.Zero; Blad = "PDH"; }
                else
                {
                    if (PdhAddEnglishCounter(q, "\\GPU Engine(*)\\Utilization Percentage", IntPtr.Zero, out cEng) != 0) cEng = IntPtr.Zero;
                    if (PdhAddEnglishCounter(q, "\\GPU Adapter Memory(*)\\Dedicated Usage", IntPtr.Zero, out cMem) != 0) cMem = IntPtr.Zero;
                    if (PdhCollectQueryData(q) == 0) tZbior = DateTime.UtcNow;
                }
                ok = (hAd != 0 || cEng != IntPtr.Zero);
                if (!ok && Blad == "") Blad = "brak odczytu";
                return ok;
            }
            catch (Exception ex) { Blad = ex.Message; return false; }
        }
    }

    public static void Stop()
    {
        lock (L)
        {
            try { if (q != IntPtr.Zero) PdhCloseQuery(q); } catch { }
            q = IntPtr.Zero; cEng = IntPtr.Zero; cMem = IntPtr.Zero;
            try { if (hAd != 0) { CLOSEADAPTER c = new CLOSEADAPTER(); c.hAdapter = hAd; D3DKMTCloseAdapter(ref c); } } catch { }
            hAd = 0; ok = false; wezel = -1;
        }
    }

    static List<KeyValuePair<string, double>> Tablica(IntPtr c, uint fmt)
    {
        List<KeyValuePair<string, double>> w = new List<KeyValuePair<string, double>>();
        if (c == IntPtr.Zero) return w;
        uint size = 0, n;
        uint r = PdhGetFormattedCounterArray(c, fmt, ref size, out n, IntPtr.Zero);
        if (r != PDH_MORE_DATA || size == 0) return w;
        IntPtr buf = Marshal.AllocHGlobal((int)size);
        try
        {
            if (PdhGetFormattedCounterArray(c, fmt, ref size, out n, buf) != 0) return w;
            int krok = IntPtr.Size == 8 ? 24 : 16, przes = IntPtr.Size == 8 ? 8 : 4, wart = IntPtr.Size == 8 ? 16 : 8;
            for (int i = 0; i < n; i++)
            {
                IntPtr p = new IntPtr(buf.ToInt64() + (long)i * krok);
                string nazwa = Marshal.PtrToStringUni(Marshal.ReadIntPtr(p));
                int st = Marshal.ReadInt32(new IntPtr(p.ToInt64() + przes));
                if (st != 0 && st != 1) continue;
                long raw = Marshal.ReadInt64(new IntPtr(p.ToInt64() + wart));
                double v = (fmt & PDH_FMT_LARGE) != 0 ? (double)raw : BitConverter.Int64BitsToDouble(raw);
                w.Add(new KeyValuePair<string, double>(nazwa ?? "", v));
            }
        }
        finally { Marshal.FreeHGlobal(buf); }
        return w;
    }

    static T Zapytaj<T>(int typ, T wej, out bool udane) where T : struct
    {
        udane = false;
        int sz = Marshal.SizeOf(typeof(T));
        IntPtr p = Marshal.AllocHGlobal(sz);
        try
        {
            Marshal.StructureToPtr(wej, p, false);
            QUERYADAPTERINFO qi = new QUERYADAPTERINFO(); qi.hAdapter = hAd; qi.Type = typ; qi.pData = p; qi.DataSize = (uint)sz;
            if (D3DKMTQueryAdapterInfo(ref qi) != 0) return wej;
            udane = true;
            return (T)Marshal.PtrToStructure(p, typeof(T));
        }
        finally { Marshal.FreeHGlobal(p); }
    }

    // [temperatura °C, moc W (-1: Windows nie podaje watów), zegar MHz, obciążenie %, powody obniżenia zegara (-1)]; -1 = brak odczytu
    // – ten sam układ co CodNvml.Read()
    public static double[] Read()
    {
        double[] r = new double[] { -1, -1, -1, -1, -1 };
        lock (L)
        {
            if (!ok) return r;
            try
            {
                bool zebrane = q != IntPtr.Zero && PdhCollectQueryData(q) == 0;
                if (zebrane) tZbior = DateTime.UtcNow;
                if (zebrane && cEng != IntPtr.Zero)
                {
                    // obciążenie = najbardziej zajęty silnik karty (suma po procesach) – jak w Menedżerze zadań
                    Dictionary<string, double> silniki = new Dictionary<string, double>();
                    int w3d = -1; bool jest = false;
                    foreach (KeyValuePair<string, double> kv in Tablica(cEng, PDH_FMT_DOUBLE | PDH_FMT_NOCAP100))
                    {
                        string n = kv.Key;
                        int il = n.IndexOf(luidTxt, StringComparison.OrdinalIgnoreCase); if (il < 0) continue;
                        jest = true;
                        int ie = n.IndexOf("_eng_", il, StringComparison.OrdinalIgnoreCase); if (ie < 0) continue;
                        string klucz = n.Substring(il);
                        double s; silniki.TryGetValue(klucz, out s); silniki[klucz] = s + Math.Max(0, kv.Value);
                        if (wezel < 0 && n.EndsWith("engtype_3D", StringComparison.OrdinalIgnoreCase))
                        {
                            int a = ie + 5, b = n.IndexOf('_', a); int e;
                            if (b > a && int.TryParse(n.Substring(a, b - a), out e) && (w3d < 0 || e < w3d)) w3d = e;
                        }
                    }
                    if (wezel < 0 && w3d >= 0) wezel = w3d;
                    if (jest) { double mx = 0; foreach (double v in silniki.Values) if (v > mx) mx = v; r[3] = Math.Min(100.0, mx); }
                }
            }
            catch { }
            if (hAd != 0)
            {
                try
                {
                    bool u; ADAPTER_PERFDATA a = new ADAPTER_PERFDATA();
                    a = Zapytaj(KMTQAITYPE_ADAPTERPERFDATA, a, out u);
                    if (u && a.Temperature > 0 && a.Temperature < 1500) r[0] = a.Temperature / 10.0;
                }
                catch { }
                try
                {
                    bool u; NODE_PERFDATA nd = new NODE_PERFDATA(); nd.NodeOrdinal = (uint)Math.Max(0, wezel);
                    nd = Zapytaj(KMTQAITYPE_NODEPERFDATA, nd, out u);
                    ulong mxF = Math.Max(nd.MaxFrequency, nd.MaxFrequencyOC);   // 1.19.1: zegar ponad maksimum karty (Intel zintegrowana w spoczynku: 8550 przy maks. 1900 MHz) – pomijany
                    if (u && nd.Frequency > 0 && nd.Frequency < 6000000000UL && (mxF == 0 || nd.Frequency <= mxF + mxF / 20)) r[2] = Math.Round(nd.Frequency / 1000000.0);
                }
                catch { }
            }
        }
        return r;
    }

    // [zajęta pamięć karty GB, cała pamięć dedykowana GB]; karta zintegrowana albo brak odczytu: -1
    public static double[] Vram()
    {
        double[] r = new double[] { -1, -1 };
        lock (L)
        {
            if (!ok || Zintegrowana || cMem == IntPtr.Zero || pamiecGB <= 0) return r;
            try
            {
                if (q != IntPtr.Zero && (DateTime.UtcNow - tZbior).TotalSeconds > 1.5 && PdhCollectQueryData(q) == 0) tZbior = DateTime.UtcNow;   // zwykle zebrane chwilę wcześniej w Read()
                double suma = 0; bool jest = false;
                foreach (KeyValuePair<string, double> kv in Tablica(cMem, PDH_FMT_LARGE))
                    if (kv.Key.IndexOf(luidTxt, StringComparison.OrdinalIgnoreCase) >= 0) { suma += kv.Value; jest = true; }
                if (jest) { r[0] = suma / 1073741824.0; r[1] = pamiecGB; }
            }
            catch { }
        }
        return r;
    }

    public static string Opis()
    {
        return string.Format(CultureInfo.InvariantCulture, "{0} ({1}) · {2:0.0} GB · {3} · 3D {4} · D3DKMT {5} · PDH {6}{7}",
            Nazwa, Producent == "" ? "?" : Producent, pamiecGB, luidTxt, wezel, hAd != 0 ? "+" : "-", cEng != IntPtr.Zero ? "+" : "-", Blad == "" ? "" : " · " + Blad);
    }
}
'@
function Start-GpuWindows {
    if (((Get-Date) - $script:gpuWinProba).TotalSeconds -lt 60) { return $false }
    $script:gpuWinProba = Get-Date
    try {
        if (-not ('CodGpuWin' -as [type])) {
            $okT = $false; try { $okT = [bool](Add-TypeCache 'CodGpuWin' $gpuWinSrc) } catch {}
            if (-not $okT -and -not ('CodGpuWin' -as [type])) { Add-Type -TypeDefinition $gpuWinSrc }
        }
        if ([CodGpuWin]::Start()) { return $true }
        Stat-Log ('GPU: odczyt z Windows niedostępny – ' + [CodGpuWin]::Blad)
    } catch { Stat-Log ('GPU: odczyt z Windows niedostępny – ' + $_.Exception.Message) }
    return $false
}
# v33: surowy odczyt z aktywnego źródła – [temperatura °C, moc W, zegar MHz, obciążenie %, powody obniżenia zegara]; -1 = brak odczytu
function Read-GpuSurowy {
    if ($script:nvmlOk) { return ,([CodNvml]::Read()) }
    if ($script:gpuZrodlo -eq 'windows') { return ,([CodGpuWin]::Read()) }
    return $null
}
# v33: pamięć karty [zajęte GB, całość GB] – NVIDIA: NVML (CodGm.Podglad), AMD / Intel: Windows; -1 = brak odczytu
function Get-VramKarty {
    $vr = @(-1, -1)
    try {
        if ($script:gpuZrodlo -eq 'windows') { $vr = [CodGpuWin]::Vram() }
        elseif ('CodGm.Podglad' -as [type]) { $vr = [CodGm.Podglad]::Vram() }
    } catch {}
    return ,$vr
}

# Jeden odczyt (bez zapisu do statystyk). lim: 'moc' (limit mocy), 'temp' (limit temperatury), oba albo ''.
function Read-GpuNow {
    if (-not $script:nvmlOk -and $script:gpuZrodlo -ne 'windows') { return $null }   # v33: także odczyt z Windows
    try {
        $r = Read-GpuSurowy; if (-not $r) { return $null }
        if ($r[0] -lt 0 -and $r[1] -lt 0 -and $r[2] -lt 0 -and $r[3] -lt 0) { return $null }
        $q = [uint64]0; if ($r[4] -ge 0) { $q = [uint64]$r[4] }
        $lim = @()
        if (($q -band 0x104) -ne 0) { $lim += 'moc' }    # SW Power Cap | HW Power Brake
        if (($q -band 0xC8) -ne 0)  { $lim += 'temp' }   # HW Slowdown | SW Thermal | HW Thermal
        return [pscustomobject]@{ t = $r[0]; w = $r[1]; c = $r[2]; u = $r[3]; lim = ($lim -join '+'); limOk = ($r[4] -ge 0) }
    } catch { return $null }
}
# Odczyt + statystyki sesji (liczone tylko pod obciążeniem ≥ 50%, czyli w grze, nie w menu / na pulpicie)
function Add-GpuSample {
    $s = Read-GpuNow
    if (-not $s) { return $null }
    $gpuS.n++; $gpuS.last = $s; $gpuS.lastAt = Get-Date
    if ($s.u -ge 50) {
        $gpuS.load++
        if ($s.t -ge 0) { $gpuS.tSum += $s.t; $gpuS.tN++; if ($s.t -gt $gpuS.tMax) { $gpuS.tMax = $s.t } }   # v33: tN / wN / cN – próbki z odczytem
        if ($s.w -ge 0) { $gpuS.wSum += $s.w; $gpuS.wN++; if ($s.w -gt $gpuS.wMax) { $gpuS.wMax = $s.w } }
        if ($s.c -ge 0) { $gpuS.cSum += $s.c; $gpuS.cN++ }
        if ($s.limOk) { $gpuS.lN++ }
        $gpuS.uSum += $s.u; if ($s.u -ge 95) { $gpuS.full++ }   # ≥95% = karta jest wąskim gardłem
        if ($s.lim -match 'moc')  { $gpuS.pwr++ }
        if ($s.lim -match 'temp') { $gpuS.therm++ }
        if (($gpuS.load % 5) -eq 1 -and (('CodGm.Podglad' -as [type]) -or $script:gpuZrodlo -eq 'windows')) {   # v25: VRAM co 5. próbkę pod obciążeniem (NVML, bez dotykania gry); v33: AMD / Intel – Windows
            try { $vr = Get-VramKarty; if ($vr[0] -ge 0 -and $vr[1] -gt 0) { $gpuS.vN++; $gpuS.vTot = $vr[1]; if ($vr[0] -gt $gpuS.vMax) { $gpuS.vMax = $vr[0] }; if ($vr[0] / $vr[1] -ge 0.95) { $gpuS.v95++ } } } catch {}
        }
    }
    return $s
}
function Format-GpuCsv($s) {
    if (-not $s) { return ';;;;;' }
    ';{0};{1};{2};{3};{4}' -f $(if ($s.t -ge 0) { [int]$s.t } else { '' }), $(if ($s.w -ge 0) { [int][Math]::Round($s.w) } else { '' }), $(if ($s.c -ge 0) { [int]$s.c } else { '' }), $(if ($s.u -ge 0) { [int]$s.u } else { '' }), $(if ($s.lim) { $s.lim } else { '-' })   # v33: brak odczytu = puste pole
}
function Get-GpuSummary {
    if ($gpuS.load -lt 1) { return $null }
    $n = [double]$gpuS.load
    [pscustomobject]@{
        avgT = $(if ($gpuS.tN) { [int][Math]::Round($gpuS.tSum / $gpuS.tN) } else { $null }); maxT = $(if ($gpuS.tN) { [int]$gpuS.tMax } else { $null })   # v33: null = karta nie podaje
        avgW = $(if ($gpuS.wN) { [int][Math]::Round($gpuS.wSum / $gpuS.wN) } else { $null }); maxW = $(if ($gpuS.wN) { [int][Math]::Round($gpuS.wMax) } else { $null })
        avgC = $(if ($gpuS.cN) { [int][Math]::Round($gpuS.cSum / $gpuS.cN) } else { $null })
        avgU = [int][Math]::Round($gpuS.uSum / $n); fullPct = [int][Math]::Round(100.0 * $gpuS.full / $n)
        pwrPct = $(if ($gpuS.lN) { [int][Math]::Round(100.0 * $gpuS.pwr / $n) } else { $null }); thermPct = $(if ($gpuS.lN) { [int][Math]::Round(100.0 * $gpuS.therm / $n) } else { $null }); n = $gpuS.load
        vMax = $(if ($gpuS.vN) { [Math]::Round($gpuS.vMax, 1) } else { $null }); vTot = $(if ($gpuS.vN) { [Math]::Round($gpuS.vTot) } else { $null }); v95Pct = $(if ($gpuS.vN) { [int][Math]::Round(100.0 * $gpuS.v95 / $gpuS.vN) } else { $null })   # v25
    }
}
function Get-LiniaGpuSesji {
    $g = Get-GpuSummary; if (-not $g) { return $null }
    if ($null -eq $g.avgT -and $null -eq $g.avgW) { return $null }   # v33: karta bez temperatury i mocy – obciążenie w osobnej linii
    $cz = @(); if ($null -ne $g.avgT) { $cz += ('ŚR. {0}°C · MAKS. {1}°C' -f $g.avgT, $g.maxT) }; if ($null -ne $g.avgW) { $cz += ('{0} W' -f $g.avgW) }
    @('GPU W SESJI', ($cz -join ' · '), $(if ($g.thermPct -ge 10) { 'warn' } else { 'ok' }))
}
# Obciążenie GPU: średnie i % czasu na pełnym obciążeniu (≥95%). ≥20% czasu = karta ogranicza FPS (np. za wysoka rozdzielczość renderu)
function Get-LiniaObcGpu {
    $g = Get-GpuSummary; if (-not $g) { return $null }
    @('OBCIĄŻENIE GPU', ('ŚR. {0}% · NA LIMICIE {1}% CZASU' -f $g.avgU, $g.fullPct), $(if (Test-KartaHamuje $g (Get-KlatkiSummary)) { 'warn' } else { 'ok' }))   # v59
}
function Format-GpuSesjiMenu {
    $g = Get-GpuSummary; if (-not $g) { return '' }
    $cz = @(); if ($null -ne $g.avgT) { $cz += ('{0}°C (MAKS. {1})' -f $g.avgT, $g.maxT) }; if ($null -ne $g.avgW) { $cz += ('{0} W' -f $g.avgW) }   # v33
    $cz += ('OBC. {0}% · NA LIMICIE {1}%' -f $g.avgU, $g.fullPct)
    $cz -join ' · '
}

# =====================================================================================================
# 1b. Czarna skrzynka CPU – liczniki wydajności Windows (bez uprawnień administratora, bez dostępu do procesu gry)
#     Temperatura i moc CPU są dostępne tylko z uprawnieniami administratora (czujniki Lenovo) – nie są mierzone.
# =====================================================================================================
$script:cpuOk = $false
$cpuS = @{ n = 0; totSum = 0.0; maxSum = 0.0; hot = 0; mhzSum = 0.0; graSum = 0.0; graN = 0; last = $null
           prSum = 0.0; prN = 0; limN = 0; limCnt = 0; limLimSum = 0.0; flagi = @{}   # v16: zegar pracujących rdzeni P, ograniczenie wydajności
           dpcN = 0; dpcSum = 0.0; dpcMax = 0.0; dpcMaxR = ''; dpcHot = 0 }   # v43: przerwania sterowników (DPC + ISR, najbardziej obciążony rdzeń)
function Start-CpuTelemetry {
    if ($script:cpuOk) { return $true }
    try {
        $kat = New-Object System.Diagnostics.PerformanceCounterCategory('Processor Information')
        $inst = @($kat.GetInstanceNames() | Where-Object { $_ -match '^\d+,\d+$' })
        $script:cpuTotal = New-Object System.Diagnostics.PerformanceCounter('Processor Information', '% Processor Time', '_Total')
        $script:cpuRdzenie = @()
        foreach ($i in $inst) {
            $baza = (New-Object System.Diagnostics.PerformanceCounter('Processor Information', 'Processor Frequency', $i)).NextValue()
            $script:cpuRdzenie += [pscustomobject]@{ nazwa = $i; czas = (New-Object System.Diagnostics.PerformanceCounter('Processor Information', '% Processor Time', $i)); baza = $baza; wyd = $null }
        }
        $maksBaza = ($script:cpuRdzenie | Measure-Object -Property baza -Maximum).Maximum   # rdzenie P = najwyższy zegar bazowy (275HX: 8 × 2,7 GHz)
        foreach ($r in $script:cpuRdzenie) { if ($r.baza -ge $maksBaza) { $r.wyd = New-Object System.Diagnostics.PerformanceCounter('Processor Information', '% Processor Performance', $r.nazwa) } }
        $script:cpuP = @($script:cpuRdzenie | Where-Object { $_.wyd })
        # v16 (27.11.2026): ograniczenie wydajności procesora widziane przez Windows (% Performance Limit: 100 = bez ograniczenia,
        #      mniej = moc / temperatura / firmware; flagi = powód). Brak licznika nie psuje reszty pomiaru CPU.
        $script:cpuLimOk = $false; $script:cpuLimFlagi = $null
        try {
            foreach ($r in $script:cpuP) { $r | Add-Member -NotePropertyName lim -NotePropertyValue (New-Object System.Diagnostics.PerformanceCounter('Processor Information', '% Performance Limit', $r.nazwa)) -Force }
            $script:cpuLimFlagi = New-Object System.Diagnostics.PerformanceCounter('Processor Information', 'Performance Limit Flags', '_Total')
            foreach ($r in $script:cpuP) { [void]$r.lim.NextValue() }; [void]$script:cpuLimFlagi.NextValue()
            $script:cpuLimOk = $true
        } catch { $script:cpuLimOk = $false }
        # v43 (1.27.0): czas obsługi przerwań i DPC sterowników na każdym rdzeniu – brak licznika nie psuje reszty pomiaru CPU
        $script:cpuDpcOk = $false
        try {
            foreach ($r in $script:cpuRdzenie) {
                $r | Add-Member -NotePropertyName dpc -NotePropertyValue (New-Object System.Diagnostics.PerformanceCounter('Processor Information', '% DPC Time', $r.nazwa)) -Force
                $r | Add-Member -NotePropertyName isr -NotePropertyValue (New-Object System.Diagnostics.PerformanceCounter('Processor Information', '% Interrupt Time', $r.nazwa)) -Force
                [void]$r.dpc.NextValue(); [void]$r.isr.NextValue()
            }
            $script:cpuDpcOk = $true
        } catch { $script:cpuDpcOk = $false }
        $script:cpuLiczba = [Environment]::ProcessorCount
        $script:cpuGraLicznik = $null; $script:cpuGraNazwa = $null
        [void]$script:cpuTotal.NextValue(); foreach ($r in $script:cpuRdzenie) { [void]$r.czas.NextValue(); if ($r.wyd) { [void]$r.wyd.NextValue() } }
        $script:cpuOk = ($script:cpuRdzenie.Count -gt 0)
    } catch { $script:cpuOk = $false; Stat-Log ('CPU: liczniki wydajności niedostępne – ' + $_.Exception.Message) }
    return $script:cpuOk
}
function Stop-CpuTelemetry {
    try { foreach ($r in @($script:cpuP)) { if ($r -and $r.PSObject.Properties['lim'] -and $r.lim) { $r.lim.Dispose() } }; if ($script:cpuLimFlagi) { $script:cpuLimFlagi.Dispose() } } catch {}   # v16
    $script:cpuLimOk = $false; $script:cpuLimFlagi = $null
    try { foreach ($r in @($script:cpuRdzenie)) { if ($r -and $r.PSObject.Properties['dpc'] -and $r.dpc) { $r.dpc.Dispose(); $r.isr.Dispose() } } } catch {}; $script:cpuDpcOk = $false   # v43
    try { if ($script:cpuTotal) { $script:cpuTotal.Dispose() }; foreach ($r in @($script:cpuRdzenie)) { $r.czas.Dispose(); if ($r.wyd) { $r.wyd.Dispose() } }; if ($script:cpuGraLicznik) { $script:cpuGraLicznik.Dispose() } } catch {}
    $script:cpuOk = $false; $script:cpuRdzenie = @(); $script:cpuGraLicznik = $null
}
# Obciążenie przez grę: licznik „Process” (nie otwiera procesu gry – bezpieczne dla anti-cheata)
function Get-CpuGra {
    try {
        $g = Get-Process -Name $codProcNames -ErrorAction SilentlyContinue | Sort-Object { if ($_.ProcessName -eq 'cod') { 1 } else { 0 } } | Select-Object -First 1
        if (-not $g) { return $null }
        if ($script:cpuGraNazwa -ne $g.ProcessName) {
            if ($script:cpuGraLicznik) { $script:cpuGraLicznik.Dispose() }
            $script:cpuGraLicznik = New-Object System.Diagnostics.PerformanceCounter('Process', '% Processor Time', $g.ProcessName)
            $script:cpuGraNazwa = $g.ProcessName; [void]$script:cpuGraLicznik.NextValue(); return $null
        }
        return $script:cpuGraLicznik.NextValue() / $script:cpuLiczba
    } catch { $script:cpuGraNazwa = $null; return $null }
}
# Próbka co 5 s: całe CPU %, najbardziej obciążony rdzeń %, efektywny zegar rdzeni P (MHz), udział gry %
function Add-CpuSample {
    if (-not $script:cpuOk) { return $null }
    try {
        $tot = $script:cpuTotal.NextValue()
        $maks = 0.0; $zaj = @{}; foreach ($r in $script:cpuRdzenie) { $v = $r.czas.NextValue(); $zaj[$r.nazwa] = $v; if ($v -gt $maks) { $maks = $v } }
        $mhz = 0.0; $prW = 0.0; $prZ = 0.0
        foreach ($r in $script:cpuP) { $f = $r.baza * $r.wyd.NextValue() / 100.0; $mhz += $f; $z = [double]$zaj[$r.nazwa]; $prW += $f * $z; $prZ += $z }
        $mhz = $mhz / [Math]::Max(1, $script:cpuP.Count)
        $mhzPr = if ($prZ -ge 5) { $prW / $prZ } else { $null }   # v16: zegar ważony zajętością = zegar rdzeni P, które faktycznie pracują
        $lim = $null; $flagi = $null
        if ($script:cpuLimOk) {
            try { $ls = 0.0; foreach ($r in $script:cpuP) { $ls += $r.lim.NextValue() }; $lim = $ls / [Math]::Max(1, $script:cpuP.Count); $flagi = [int]$script:cpuLimFlagi.NextValue() } catch { $lim = $null; $flagi = $null }
        }
        $dpc = $null; $dpcR = ''   # v43: przerwania sterowników – najbardziej obciążony rdzeń (DPC + ISR, % czasu rdzenia)
        if ($script:cpuDpcOk) { try { $dm = 0.0; foreach ($r in $script:cpuRdzenie) { $v2 = [double]$r.dpc.NextValue() + [double]$r.isr.NextValue(); if ($v2 -gt $dm) { $dm = $v2; $dpcR = [string]$r.nazwa } }; $dpc = [Math]::Min(100.0, $dm) } catch { $dpc = $null } }
        $gra = Get-CpuGra
        $s = [pscustomobject]@{ tot = [Math]::Min(100, $tot); maks = [Math]::Min(100, $maks); mhz = $mhz; gra = $gra; mhzPr = $mhzPr; lim = $lim; flagi = $flagi; dpc = $dpc; dpcR = $dpcR }
        $cpuS.last = $s
        if ($gpuS.last -and $gpuS.last.u -ge 50) {   # statystyki tylko w trakcie gry (karta pod obciążeniem)
            $cpuS.n++; $cpuS.totSum += $s.tot; $cpuS.maxSum += $s.maks; $cpuS.mhzSum += $s.mhz
            if ($s.maks -ge 90) { $cpuS.hot++ }
            if ($gra -ne $null) { $cpuS.graSum += $gra; $cpuS.graN++ }
            if ($mhzPr -ne $null) { $cpuS.prSum += $mhzPr; $cpuS.prN++ }   # v16
            if ($lim -ne $null) { $cpuS.limN++; if ($lim -lt 99.5) { $cpuS.limCnt++; $cpuS.limLimSum += $lim; $fk = [string]$flagi; $cpuS.flagi[$fk] = 1 + [int]$cpuS.flagi[$fk] } }
            if ($dpc -ne $null) { $cpuS.dpcN++; $cpuS.dpcSum += $dpc; if ($dpc -gt $cpuS.dpcMax) { $cpuS.dpcMax = $dpc; $cpuS.dpcMaxR = $dpcR }; if ($dpc -ge 20) { $cpuS.dpcHot++ } }   # v43; v44: próg 20%
        }
        return $s
    } catch { return $null }
}
function Format-CpuCsv($s) {
    if (-not $s) { return ';;;;' }
    ';{0};{1};{2};{3}' -f [int][Math]::Round($s.tot), [int][Math]::Round($s.maks), [int][Math]::Round($s.mhz), $(if ($s.gra -ne $null) { [int][Math]::Round($s.gra) } else { '' })
}
function Get-CpuSummary {
    if ($cpuS.n -lt 1) { return $null }
    $n = [double]$cpuS.n
    [pscustomobject]@{
        avgTot = [int][Math]::Round($cpuS.totSum / $n); avgMax = [int][Math]::Round($cpuS.maxSum / $n)
        hotPct = [int][Math]::Round(100.0 * $cpuS.hot / $n); avgMhz = [int][Math]::Round($cpuS.mhzSum / $n)
        avgGra = $(if ($cpuS.graN) { [int][Math]::Round($cpuS.graSum / $cpuS.graN) } else { $null }); n = $cpuS.n
        avgMhzPr = $(if ($cpuS.prN) { [int][Math]::Round($cpuS.prSum / $cpuS.prN) } else { $null })   # v16
        limPct = $(if ($cpuS.limN) { [int][Math]::Round(100.0 * $cpuS.limCnt / $cpuS.limN) } else { $null })
        limDo = $(if ($cpuS.limCnt) { [int][Math]::Round($cpuS.limLimSum / $cpuS.limCnt) } else { $null })
        limFlagi = $(if ($cpuS.flagi.Count) { (@($cpuS.flagi.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 2 | ForEach-Object { '0x{0:X}' -f [int]$_.Key })) -join ',' } else { '' })
        dpcSr = $(if ($cpuS.dpcN) { [Math]::Round($cpuS.dpcSum / $cpuS.dpcN, 1) } else { $null })   # v43: przerwania sterowników (najbardziej obciążony rdzeń)
        dpcMaks = $(if ($cpuS.dpcN) { [Math]::Round($cpuS.dpcMax, 1) } else { $null }); dpcRdzen = [string]$cpuS.dpcMaxR
        dpcHotPct = $(if ($cpuS.dpcN) { [Math]::Round(100.0 * $cpuS.dpcHot / $cpuS.dpcN, 1) } else { $null })
    }
}
function Format-DpcCsv($s) { if ($s -and $null -ne $s.dpc) { return ';' + [int][Math]::Round([double]$s.dpc) }; return ';' }   # v43: kolumna „dpc” pliku łącza
function Get-TekstDpc {   # v43: do dziennika – przerwania sterowników w sesji
    $c = Get-CpuSummary; if (-not $c -or $null -eq $c.dpcSr) { return $null }
    return ('Przerwania sterowników (DPC + ISR, najbardziej obciążony rdzeń): śr. {0}%, maks. {1}% (rdzeń {2}), ≥20% w {3}% próbek' -f ([string]$c.dpcSr).Replace('.', ','), ([string]$c.dpcMaks).Replace('.', ','), $c.dpcRdzen, ([string]$c.dpcHotPct).Replace('.', ','))
}
function Format-Ghz([double]$mhz) { ([Math]::Round($mhz / 1000.0, 1)).ToString('0.0', $statIc).Replace('.', ',') + ' GHZ' }
function Get-LiniaCpuSesji {
    $c = Get-CpuSummary; if (-not $c) { return $null }
    $limT = if ($c.limPct -eq $null) { '' } elseif ($c.limPct -eq 0) { ' · BEZ LIMITU' } else { ' · LIMIT {0}% CZASU' -f $c.limPct }   # v16
    @('CPU W SESJI', ('ŚR. {0}% · RDZEŃ MAKS. {1}% · P {2}{3}' -f $c.avgTot, $c.avgMax, (Format-Ghz $(if ($c.avgMhzPr) { $c.avgMhzPr } else { $c.avgMhz })), $limT), $(if ($c.limPct -ge 10) { 'warn' } else { 'ok' }))
}
# v16 (27.11.2026): do dziennika – zegar pracujących rdzeni P i ograniczenie wydajności procesora przez Windows
function Get-TekstLimituCpu {
    $c = Get-CpuSummary; if (-not $c) { return $null }
    $t = @()
    if ($c.avgMhzPr -ne $null) { $t += ('zegar pracujących rdzeni P śr. {0} MHz' -f $c.avgMhzPr) }
    if ($c.limPct -ne $null) {
        if ($c.limPct -eq 0) { $t += 'Windows nie ograniczał wydajności procesora' }
        else { $t += ('Windows ograniczał wydajność procesora przez {0}% czasu (średnio do {1}% możliwości{2})' -f $c.limPct, $c.limDo, $(if ($c.limFlagi) { ', flagi ' + $c.limFlagi } else { '' })) }
    } else { $t += 'licznik ograniczenia wydajności procesora niedostępny' }
    'CPU – zegar i ograniczenia: ' + ($t -join '; ')
}
function Format-CpuSesjiMenu {
    $c = Get-CpuSummary; if (-not $c) { return '' }
    '{0}% · RDZEŃ MAKS. {1}% (≥90%: {2}% CZASU) · P {3}' -f $c.avgTot, $c.avgMax, $c.hotPct, (Format-Ghz $c.avgMhz)
}

# =====================================================================================================
# 5. v7: bufory mini-wykresów, Doradca, kontrola przed startem, programy w tle, chłodzenie na czas gry
# =====================================================================================================
$script:histP = @{}
foreach ($k in 'ping', 'gt', 'gu', 'gw', 'cm', 'fps', 'lat', 'real') { $script:histP[$k] = New-Object System.Collections.Generic.List[object] }   # v13: + opóźnienie, prawdziwe klatki
function Add-HistPunkt($Ping, $GS, $CS, $FS = $null) {
    try {
        $script:histP['ping'].Add($Ping)
        $script:histP['gt'].Add($(if ($GS -and $GS.t -ge 0) { [double]$GS.t } else { $null }))
        $script:histP['gu'].Add($(if ($GS -and $GS.u -ge 0) { [double]$GS.u } else { $null }))
        $script:histP['gw'].Add($(if ($GS -and $GS.w -ge 0) { [double]$GS.w } else { $null }))
        $script:histP['cm'].Add($(if ($CS) { [double]$CS.maks } else { $null }))
        $script:histP['fps'].Add($(if ($FS -and $FS.fps -gt 0) { [double]$FS.fps } else { $null }))
        $script:histP['lat'].Add($(if ($FS -and [double]$FS.latN -gt 0) { [double]$FS.lat } else { $null }))
        $script:histP['real'].Add($(if ($FS -and [double]$FS.real -gt 0) { [double]$FS.real } else { $null }))
    } catch {}
}
# Seria do mini-wykresu: ostatnie N próbek (0 = cała sesja) zagęszczone do $Punkty średnich
function Get-HistSpark([string]$Klucz, [int]$Ostatnie = 0, [int]$Punkty = 40) {
    $l = $script:histP[$Klucz]; if (-not $l -or $l.Count -lt 2) { return $null }
    $od = if ($Ostatnie -gt 0) { [Math]::Max(0, $l.Count - $Ostatnie) } else { 0 }
    $n = $l.Count - $od; $krok = [Math]::Max(1, [int][Math]::Ceiling($n / [double]$Punkty))
    $wyn = New-Object System.Collections.Generic.List[object]
    for ($i = $od; $i -lt $l.Count; $i += $krok) {
        $suma = 0.0; $ile = 0
        for ($j = $i; $j -lt [Math]::Min($l.Count, $i + $krok); $j++) { if ($null -ne $l[$j]) { $suma += $l[$j]; $ile++ } }
        $wyn.Add($(if ($ile) { $suma / $ile } else { $null }))
    }
    return ,($wyn.ToArray())
}

# Doradca: 1–2 najważniejsze wnioski z sesji (albo „w normie”). Stan: ok | info | warn | crit
function Get-Doradca {
    param($Gpu, $Cpu, [hashtable]$Net, $Bench, [int]$Roznice = 0, [bool]$Chlodzenie = $false, $Klatki = $null, $Tlo = $null, $Zwalnianie = $null, $Awaria = $null)
    $rady = New-Object System.Collections.Generic.List[object]
    if ($Awaria) { $rady.Add(@{ w = 97; s = 'warn'; t = ((Format-AwariaKrotko $Awaria) + '.') }) }   # v55: awaria z raportu gry
    if ($Net) {
        $prz = [int]$Net.outages + $(if ($Net.downStart) { 1 } else { 0 })
        $pingSr = if ($Net.inOk) { [int]($Net.inSum / $Net.inOk) } else { $null }
        if ($prz -gt 0) {
            $bezSl = (Test-MaStarlink) -and (($Net.siec -and [string]$Net.siec -notmatch '(?i)starlink') -or ([int]$Net.n -ge 12 -and [int]$Net.gwOk -eq 0))   # v17: sieć bez Starlinka; v30: tylko u użytkowników Starlinka
            $rady.Add(@{ w = 100; s = 'crit'; t = ('łącze: {0} {1} ({2:N0} s){3}.' -f $prz, (Get-Odmiana $prz 'przerwa' 'przerwy' 'przerw'), [double]$Net.outSec, $(if ($bezSl) { ' w sieci bez Starlinka' + $(if ($Net.siec) { ' (' + $Net.siec + ')' } else { '' }) + ' – Wi-Fi albo router tej sieci' } elseif ($Net.outGw -gt 0) { ' – antena też nie odpowiadała: kabel, router lub zasilanie anteny' } else { ' po stronie Starlinka (antena odpowiadała)' })) })
        } elseif ($pingSr -ne $null -and $pingSr -gt 45) {
            $rady.Add(@{ w = 70; s = 'warn'; t = "ping średnio $pingSr ms – powyżej 45 ms." })
        } elseif ($Net.spikes -ge 3) {
            $rady.Add(@{ w = 50; s = 'warn'; t = "$($Net.spikes) skoki pingu powyżej 150 ms." })
        }
    }
    if ($Zwalnianie) { $rady.Add(@{ w = 90; s = 'warn'; t = ($Zwalnianie.tekst + ' – ' + $Zwalnianie.rada + '.') }) }   # v54
    if ($Gpu) {
        if ($Gpu.fullPct -ge 20) {
            $dlss33 = $false; try { $dlss33 = [bool]([IO.File]::ReadAllText($cfgGryPath) -match '(?m)^DLSSPerfModeMP@0;[^=]*= Ultra Performance') } catch {}   # v15
            $hamuje = Test-KartaHamuje $Gpu $Klatki   # v59: klatki w normie = tylko informacja
            $rady.Add(@{ w = $(if ($hamuje) { 80 } else { 28 }); s = $(if ($hamuje) { 'warn' } else { 'info' }); t = ('karta na limicie {0}% czasu{1}. {2}' -f $Gpu.fullPct, $(if ($null -ne $Gpu.avgT) { ' (śr. {0} °C, maks. {1} °C)' -f $Gpu.avgT, $Gpu.maxT } else { '' }), $(if ($dlss33) { 'DLSS jest już na 33% – zapas tylko w ustawieniach grafiki albo krzywej karty.' } else { 'Mniej obciąży ją DLSS 33%.' })) })
        } elseif ($Klatki -and $Klatki.bezFg) {   # v62
            if ($Gpu.avgU -lt 90) { $rady.Add(@{ w = 55; s = 'info'; t = ('bez generatora klatek ogranicza procesor i silnik gry: karta średnio {0}%, prawdziwe klatki {1} – lżejsza grafika dałaby niewiele.' -f $Gpu.avgU, $Klatki.real) }) }
        } elseif ($Gpu.avgU -lt 75 -and $Gpu.fullPct -lt 5 -and $Klatki -and $Klatki.limit -gt 0 -and $Klatki.limPct -ne $null -and $Klatki.limPct -lt 50) {
            # v15: karta wolna, a gra nie dochodzi do limitu = ogranicza procesor (np. pełne lobby Warzone, 150 graczy) – grafika nic nie zmieni
            $rady.Add(@{ w = 55; s = 'info'; t = ('procesor ogranicza klatki: karta średnio {0}%, a gra tylko {1}% meczu przy limicie {2} FPS{3} – typowe dla pełnego lobby Warzone; grafika nic tu nie zmieni.' -f $Gpu.avgU, $Klatki.limPct, $Klatki.limit, $(if ($Klatki.real) { " (prawdziwe klatki $($Klatki.real))" } else { '' })) })
        } elseif ($Gpu.avgU -lt 75 -and $Gpu.fullPct -lt 5 -and -not ($Klatki -and $Klatki.limPct -ne $null -and $Klatki.limPct -ge 50)) {
            $rady.Add(@{ w = 30; s = 'info'; t = ('karta ma zapas (średnio {0}%, na limicie {1}% czasu) – można podnieść jakość obrazu.' -f $Gpu.avgU, $Gpu.fullPct) })
        }
    }
    $naLimicieFps = ($Klatki -and -not $Klatki.bezFg -and $Klatki.limPct -ne $null -and $Klatki.limPct -ge 50)   # gra stoi na limicie FPS – wtedy ani CPU, ani karta nie ograniczają
    if ($Cpu -and $Cpu.limPct -ne $null -and $Cpu.limPct -ge 10) {   # v16
        $rady.Add(@{ w = 58; s = 'warn'; t = ('procesor hamowany przez {0}% czasu (Windows: limit wydajności, średnio do {1}%) – zapas jest w chłodzeniu, nie w ustawieniach gry.' -f $Cpu.limPct, $Cpu.limDo) })
    }
    if ($Cpu -and $Gpu -and $Cpu.hotPct -ge 30 -and $Gpu.avgU -lt 85 -and -not $naLimicieFps) {
        $rady.Add(@{ w = 60; s = 'warn'; t = ('procesor ogranicza klatki: rdzeń ≥90% przez {0}% czasu, karta średnio {1}%.' -f $Cpu.hotPct, $Gpu.avgU) })
    }
    if ($Bench -and $Bench.c -and -not $Bench.c.inna -and $Bench.c.dLow -ne $null -and $Bench.c.dLow -lt -2) {
        $rady.Add(@{ w = 65; s = 'warn'; t = ('benchmark: 1% low {0} względem {1}.' -f (Format-Proc $Bench.c.dLow), $(if ($Bench.c.poprz) { 'poprzedniego przy tym samym renderze' } else { 'wzorca' })) })
    }
    if ($Roznice -gt 0) { $rady.Add(@{ w = 40; s = 'info'; t = "gra zmieniła $Roznice $(Get-Odmiana $Roznice 'ustawienie' 'ustawienia' 'ustawień') – poprawię przy następnym starcie." }) }
    # v8: klatki z meczu – przycięcia ≥50 ms i z czym się zbiegały (ping / karta / procesor)
    if ($Klatki) {
        $wGrze = ($Klatki.p50gh -ne $null)   # v16: przycięcia z samej gry (generator aktywny), próg 25/h; bez tego pomiaru – stary próg 6/h
        $oP = Get-PrzycOcena $Klatki   # v18: najpierw same mecze (bez menu, lobby, ekranów ładowania)
        if ($oP.warn) {
            $zb = @(@{ n = [int]$Klatki.zNet; t = 'ze skokami pingu – to łącze lub serwer, nie komputer' }, @{ n = [int]$Klatki.zGpu; t = 'z kartą na 95–100% – pomoże DLSS 33% albo niższy limit FPS' }, @{ n = [int]$Klatki.zCpu; t = 'z rdzeniem procesora na 95–100% – zamknij programy w tle' }) | Sort-Object { - $_.n } | Select-Object -First 1
            $opis = if ($Klatki.okna -gt 0 -and $zb.n -ge [Math]::Max(1, [Math]::Ceiling($Klatki.okna * 0.4))) { 'najczęściej razem ' + $zb.t } else { 'bez związku z pingiem i obciążeniem – zwykle doczytywanie mapy lub shaderów' }
            if (($oP.gdzie -eq 'w meczach' -or $oP.gdzie -eq 'w walce') -and $Klatki.przyczM -and [int]$oP.n -gt 0) {   # v19: przyczyny z samych meczów; v46: też w walce
                $pT = @{ tlo = 'z programem w tle (skok procesora albo dysku) – nazwy w raporcie przy meczu'; gpu = 'z kartą na 95–100% – pomoże DLSS 33% albo niższy limit FPS'; moc = 'z limitem mocy karty – pomoże niższy limit FPS albo lżejsze ustawienia'; cpu = 'z rdzeniem procesora na 95–100% – zamknij programy w tle'; ping = 'ze skokami pingu – to łącze lub serwer, nie komputer' }
                $pT.dpc = 'z przerwaniami sterowników (DPC) – sterownik zajmuje rdzeń; sprawdź sterowniki sieci, dźwięku i karty'   # v43
                $pk = @($pT.Keys | Sort-Object { - [int]$Klatki.przyczM[$_] }) | Select-Object -First 1
                $opis = if ([int]$Klatki.przyczM[$pk] -ge [Math]::Max(1, [Math]::Ceiling([int]$oP.n * 0.4))) { 'najczęściej razem ' + $pT[$pk] } else { 'bez związku z pingiem i obciążeniem – zwykle doczytywanie mapy lub shaderów' }
            }
            if ($oP.gdzie -eq 'w walce') { $rady.Add(@{ w = 75; s = 'warn'; t = ('{0} {1} ≥50 ms w walce ({2}/h), {3}.' -f $oP.n, (Get-Odmiana ([int]$oP.n) 'przycięcie' 'przycięcia' 'przycięć'), ([string]$oP.h).Replace('.', ','), $opis) }) }   # v46
            elseif ($oP.gdzie -eq 'w meczach') { $rady.Add(@{ w = 75; s = 'warn'; t = ('{0} {1} ≥50 ms w meczach ({2}/h), {3}.' -f $oP.n, (Get-Odmiana ([int]$oP.n) 'przycięcie' 'przycięcia' 'przycięć'), ([string]$oP.h).Replace('.', ','), $opis) }) }   # v18
            elseif ($wGrze) { $rady.Add(@{ w = 75; s = 'warn'; t = ('{0} {1} ≥50 ms w samej grze ({2}/h), {3}.' -f $Klatki.p50g, (Get-Odmiana ([int]$Klatki.p50g) 'przycięcie' 'przycięcia' 'przycięć'), ([string]$Klatki.p50gh).Replace('.', ','), $opis) }) }
            else { $rady.Add(@{ w = 75; s = 'warn'; t = ('{0} {1} ≥50 ms w meczu ({2}/h), {3}.' -f $Klatki.p50, (Get-Odmiana ([int]$Klatki.p50) 'przycięcie' 'przycięcia' 'przycięć'), ([string]$Klatki.p50h).Replace('.', ','), $opis) }) }
        }
        if ($Klatki.limit -gt 0 -and $Klatki.limPct -ne $null -and -not $Klatki.bezFg) {
            if ($Klatki.limPct -ge 60 -and $Gpu -and $Gpu.fullPct -lt 10) { $rady.Add(@{ w = 25; s = 'info'; t = ('gra przez {0}% meczu stała na limicie {1} FPS, karta ma zapas.' -f $Klatki.limPct, $Klatki.limit) }) }
            elseif ($Klatki.limPct -lt 20 -and $Gpu -and $Gpu.fullPct -ge 20) { $rady.Add(@{ w = 35; s = 'info'; t = ('limit {0} FPS osiągany tylko przez {1}% meczu – nie odciąża karty; zostaje DLSS 33%.' -f $Klatki.limit, $Klatki.limPct) }) }
        }
    }
    # v8: procesor w tle – program, który najbardziej zabierał CPU w meczu (bez procesów systemowych)
    $tl = @($Tlo | Where-Object { $_ }) | Select-Object -First 1
    if ($tl) {
        $cpuOgr = ($Cpu -and $Gpu -and $Cpu.hotPct -ge 30 -and $Gpu.avgU -lt 85 -and -not $naLimicieFps)
        if ($tl.proc -ge 3 -or ($cpuOgr -and $tl.proc -ge 1.5)) {
            $rady.Add(@{ w = $(if ($cpuOgr) { 55 } else { 35 }); s = 'warn'; t = ('w tle najwięcej procesora brał {0} ({1}% całego CPU) – dodaj go w Ustawieniach COD Godmode (programy zamykane na czas gry).' -f $tl.nazwa, ([string]$tl.proc).Replace('.', ',')) })
        }
    }
    if ($rady.Count -eq 0) {
        $cz = @()
        if ($Klatki) { $cz += "klatki $($Klatki.fps) fps (1% low $($Klatki.low1), przycięć ≥50 ms" + $(if ($Klatki.p50w -ne $null) { " w walce: $($Klatki.p50w)" } elseif ($Klatki.p50m -ne $null) { " w meczach: $($Klatki.p50m)" } elseif ($Klatki.p50g -ne $null) { " w grze: $($Klatki.p50g)" } else { ": $($Klatki.p50)" }) + ')' }   # v18
        if ($Gpu) { $cz += "karta $($Gpu.avgU)%" }
        if ($Cpu) { $cz += "procesor $($Cpu.avgTot)% (rdzeń $($Cpu.avgMax)%)" }
        if ($Net -and $Net.inOk) { $cz += "ping $([int]($Net.inSum / $Net.inOk)) ms" }
        return [pscustomobject]@{ tekst = ('wszystko w normie' + $(if ($cz.Count) { ': ' + ($cz -join ', ') } else { '' }) + '.'); stan = 'ok' }
    }
    $top = @($rady | Sort-Object { - $_.w } | Select-Object -First 2)
    $zd = @($top | ForEach-Object { [string]$_.t })
    for ($i = 1; $i -lt $zd.Count; $i++) { if ($zd[$i]) { $zd[$i] = $zd[$i].Substring(0, 1).ToUpper() + $zd[$i].Substring(1) } }   # kolejne zdania wielką literą
    $tekst = $zd -join ' '
    [pscustomobject]@{ tekst = $tekst; stan = $top[0].s }
}

# =====================================================================================================
# v19: historia wersji – sterownik NVIDIA, gra (build Steam), Windows, grafika (ustawienia z wzorca, bez dźwięku)
# historia_wersji.csv: od (od kiedy działa wersja), skladnik, wersja, poprzednia, opis. Tylko odczyt systemu – niczego nie zmienia.
# =====================================================================================================
$histWersjiPath = Join-Path $PSScriptRoot 'historia_wersji.csv'
$wersjeCols     = @('od', 'skladnik', 'wersja', 'poprzednia', 'opis')
$grafikaPath    = Join-Path $PSScriptRoot 'Graj_COD.grafika.json'
function ConvertTo-WersjaNv([string]$Dv) {   # 32.0.16.2140 → 621.40
    $c = (@($Dv -split '\.') | Select-Object -Last 2) -join ''
    if ($c -notmatch '^\d{5,}$') { return $null }
    $c = $c.Substring($c.Length - 5); return $c.Substring(0, 3) + '.' + $c.Substring(3)
}
# v33: karta do gier z rejestru Windows (klasa kart graficznych) – producent, nazwa, wersja sterownika jak u producenta
# (NVIDIA 621.47, AMD – wersja Adrenalin, Intel 32.0.101.xxxx), data sterownika. Karta z największą pamięcią spośród obecnych
# w systemie (Win32_VideoController – bez kart odłączonych); przy równej pamięci: NVIDIA > AMD > Intel. Pamięć podręczna 10 min.
$script:kartaGl = $null; $script:kartaGlT = [datetime]::MinValue
function Get-KartaGlowna {
    if ($env:COD_TEST_KARTA) { $tk = @($env:COD_TEST_KARTA -split '\|'); return [pscustomobject]@{ nazwa = 'Test ' + $tk[0]; producent = $tk[0]; wersja = [string]$tk[1]; od = (Get-Date).AddDays(-3); pamiec = 16GB; prio = 2 } }   # test: COD_TEST_KARTA=AMD|25.10.1
    if ($script:kartaGlT -gt (Get-Date).AddMinutes(-10)) { return $script:kartaGl }
    $best = $null; $kand = New-Object System.Collections.ArrayList
    $obecne = $null; try { $obecne = @(Get-CimInstance Win32_VideoController -ErrorAction Stop | ForEach-Object { ([string]$_.Name).Trim() } | Where-Object { $_ }) } catch {}
    try {
        $kl = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}')
        if ($kl) {
            try {
                foreach ($n in $kl.GetSubKeyNames()) {
                    if ($n -notmatch '^\d{4}$') { continue }
                    $s = $null; try { $s = $kl.OpenSubKey($n) } catch {}
                    if (-not $s) { continue }
                    try {
                        $opis = ([string]$s.GetValue('DriverDesc')).Trim(); $dv = [string]$s.GetValue('DriverVersion'); $id = [string]$s.GetValue('MatchingDeviceId')
                        if (-not $opis -or -not $dv) { continue }
                        $p = if ($id -match '(?i)ven_10de') { 'NVIDIA' } elseif ($id -match '(?i)ven_(1002|1022)') { 'AMD' } elseif ($id -match '(?i)ven_8086') { 'Intel' } elseif ($opis -match '(?i)nvidia') { 'NVIDIA' } elseif ($opis -match '(?i)\bamd\b|radeon') { 'AMD' } elseif ($opis -match '(?i)intel') { 'Intel' } else { '' }
                        if (-not $p) { continue }   # Microsoft Basic Display, karty wirtualne
                        $mem = [double]0
                        foreach ($nz in 'HardwareInformation.qwMemorySize', 'HardwareInformation.MemorySize') {
                            $m = $s.GetValue($nz)
                            if ($m -is [byte[]]) { if ($m.Length -ge 8) { $mem = [double][BitConverter]::ToUInt64($m, 0) } elseif ($m.Length -ge 4) { $mem = [double][BitConverter]::ToUInt32($m, 0) } }
                            elseif ($null -ne $m) { try { $mem = [double]$m } catch {} }
                            if ($mem -gt 0) { break }
                        }
                        $w = $null
                        if ($p -eq 'NVIDIA') { $w = ConvertTo-WersjaNv $dv } elseif ($p -eq 'AMD') { $w = [string]$s.GetValue('RadeonSoftwareVersion') }
                        if (-not $w) { $w = $dv }
                        $od = $null; $dd = [string]$s.GetValue('DriverDate'); if ($dd) { try { $od = [datetime]::ParseExact($dd, 'M-d-yyyy', $statIc) } catch {} }
                        [void]$kand.Add([pscustomobject]@{ nazwa = $opis; producent = $p; wersja = [string]$w; od = $od; pamiec = $mem; prio = @{ NVIDIA = 3; AMD = 2; Intel = 1 }[$p]
                                                           obecna = [bool](-not $obecne -or $obecne -contains $opis) })   # obecna = widoczna w Windows (nie odłączona)
                    } finally { $s.Close() }
                }
            } finally { $kl.Close() }
        }
        $pula = @($kand | Where-Object { $_.obecna }); if (-not $pula.Count) { $pula = @($kand) }
        foreach ($k in $pula) { if (-not $best -or $k.pamiec -gt $best.pamiec -or ($k.pamiec -eq $best.pamiec -and $k.prio -gt $best.prio)) { $best = $k } }
    } catch {}
    $script:kartaGl = $best; $script:kartaGlT = Get-Date
    return $best
}
function Get-ProducentKarty {   # v33: 'NVIDIA' | 'AMD' | 'Intel' – do tekstów („sterownik AMD 25.10.1”); bez odczytu – NVIDIA jak dotąd
    $k = $null; try { $k = Get-KartaGlowna } catch {}
    if ($k -and $k.producent) { return [string]$k.producent }
    return 'NVIDIA'
}
function Get-GrafikaWzorca {
    $o = [ordered]@{}
    try {
        $wz = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'COD_wzorzec.json')) | ConvertFrom-Json
        foreach ($p in @($wz.ustawienia.PSObject.Properties | Sort-Object Name)) { if ($p.Name -notmatch '(?i)volume|audio|sonic') { $o[$p.Name] = [string]$p.Value } }
        if (Get-Command Get-Autopilot -ErrorAction SilentlyContinue) { $ap = Get-Autopilot; if ($ap.test) { foreach ($zA in @($ap.test.zmiany)) { if ($o.Contains([string]$zA.k)) { $o[[string]$zA.k] = [string]$zA.a } } } }   # v61: warianty Autopilota to nie zmiana grafiki w historii wersji
    } catch {}
    return $o
}
function Get-SkrotGrafiki($G) {
    if (-not $G -or -not $G.Count) { return $null }
    $t = (@($G.Keys | ForEach-Object { "$_=$($G[$_])" }) -join "`n")
    $md5 = [Security.Cryptography.MD5]::Create()
    try { return (-join @($md5.ComputeHash([Text.Encoding]::UTF8.GetBytes($t)) | Select-Object -First 4 | ForEach-Object { $_.ToString('x2') })) } finally { $md5.Dispose() }
}
# v35 (1.22.0): wzorzec ustawień gry jak menu grafiki w grze – kategorie, nazwy, dozwolone wartości z komentarzy w plikach gry
$script:WzorzecKategorie = @(
    @{ n = 'Wyświetlanie'; k = @(
        @{ k = 'DisplayMode@0'; n = 'Tryb wyświetlania' }, @{ k = 'PreferredDisplayMode@0'; n = 'Preferowany tryb wyświetlania' },
        @{ k = 'CapFps@0'; n = 'Własny limit klatek' }, @{ k = 'MaxFpsInGame@0'; n = 'Limit klatek w grze'; p = @('120', '144', '165', '180', '200', '220', '230', '237', '240', '250', '300') },
        @{ k = 'VSync@0'; n = 'Synchronizacja pionowa (V-Sync)' }, @{ k = 'NvidiaReflex@0'; n = 'NVIDIA Reflex Low Latency' }, @{ k = 'HDR@0'; n = 'HDR' },
        @{ k = 'MaxFpsInMenu@0'; n = 'Limit klatek w menu'; p = @('60', '120', '144', '165', '200', '237', '240') }, @{ k = 'VSyncInMenu@0'; n = 'V-Sync w menu' }) },   # v48: mapa i plecak w DMZ to menu
    @{ n = 'Skalowanie i generowanie klatek'; k = @(
        @{ k = 'DynamicSceneResolution@0'; n = 'Dynamiczna rozdzielczość' }, @{ k = 'ResolutionMultiplier@0'; n = 'Rozdzielczość renderowania (%)'; p = @('50', '66', '75', '80', '90', '100', '110', '125', '150') },
        @{ k = 'DLSSPerfModeMP@0'; n = 'DLSS Super Resolution – tryb' }, @{ k = 'DLSSModelUI@0'; n = 'DLSS – model' },
        @{ k = 'DLSSSharpnessMP@0'; n = 'Wyostrzanie DLSS'; p = @('0.000000', '0.100000', '0.200000', '0.300000', '0.400000', '0.500000', '0.600000', '0.700000', '0.800000', '1.000000') },
        @{ k = 'DLSSFrameGeneration@0'; n = 'Generowanie klatek DLSS' }, @{ k = 'DLSSFrameGenerationmultiType@0'; n = 'Generowanie klatek – tryb' },
        @{ k = 'DLSSFrameGenerationmulti@0'; n = 'Generowanie klatek – mnożnik' }, @{ k = 'DLSSFrameGenerationmulti@1'; n = 'Generowanie klatek – mnożnik (2)' },
        @{ k = 'DLSSFrameGenerationDynamicMulti@1'; n = 'Generowanie dynamiczne – cel kl/s'; p = @('120.000000', '144.000000', '165.000000', '180.000000', '200.000000', '220.000000', '237.000000', '240.000000', '300.000000', '360.000000', '480.000000') },
        @{ k = 'VRS@0'; n = 'Cieniowanie o zmiennej szybkości (VRS)' },
        @{ k = 'VideoMemoryScaleMP@0'; n = 'Docelowe użycie pamięci karty (VRAM)'; p = @('0.600000', '0.700000', '0.750000', '0.800000', '0.850000', '0.900000', '0.950000', '1.000000') }) },
    @{ n = 'Szczegóły i tekstury'; k = @(
        @{ k = 'TextureQuality@0'; n = 'Rozdzielczość tekstur (0 = najwyższa)' }, @{ k = 'TextureFilter@0'; n = 'Filtrowanie tekstur' },
        @{ k = 'ModelQuality@0'; n = 'Jakość modeli' }, @{ k = 'ParticleQuality@0'; n = 'Jakość cząsteczek' }, @{ k = 'DeferredPhysics@0'; n = 'Jakość fizyki' },
        @{ k = 'TerrainQuality@0'; n = 'Jakość terenu' }, @{ k = 'Tessellation@0'; n = 'Teselacja' }, @{ k = 'SubdivisionLevel@0'; n = 'Poziom podziału siatki' },
        @{ k = 'STLodSkip@0'; n = 'Pomijanie poziomów szczegółów (STLodSkip)' }, @{ k = 'ShaderQuality@0'; n = 'Jakość shaderów' }, @{ k = 'ShadingQuality@0'; n = 'Jakość cieniowania' },
        @{ k = 'RendererWorkerCount@0'; n = 'Wątki renderowania'; p = @('4', '6', '8', '10', '12', '16') }) },
    @{ n = 'Cienie i oświetlenie'; k = @(
        @{ k = 'ShadowQuality@0'; n = 'Jakość cieni' }, @{ k = 'ShadowFilteringQuality@0'; n = 'Filtrowanie cieni' }, @{ k = 'ScreenSpaceShadowQuality@0'; n = 'Cienie w przestrzeni ekranu' },
        @{ k = 'StaticSunshadowClipmapResolution@0'; n = 'Rozdzielczość statycznych cieni słońca'; p = @('512', '1024', '2048', '4096') },
        @{ k = 'AmbientLightingQuality@0'; n = 'Oświetlenie otoczenia (AO)' }, @{ k = 'VolumetricQuality@0'; n = 'Efekty wolumetryczne' }, @{ k = 'VolumetricQuality@1'; n = 'Efekty wolumetryczne (2)' },
        @{ k = 'WeatherGridVolumesQuality@0'; n = 'Pogoda wolumetryczna' }, @{ k = 'SSRQuality@0'; n = 'Odbicia w przestrzeni ekranu (SSR)' }, @{ k = 'SSRQuality@1'; n = 'Odbicia SSR (2)' },
        @{ k = 'ReflectionProbeHalfResolution@0'; n = 'Sondy odbić w połowie rozdzielczości' }, @{ k = 'WaterCausticsMode@0'; n = 'Kaustyka wody' },
        @{ k = 'DxrMode@0'; n = 'Ray tracing' }, @{ k = 'DxrMode@1'; n = 'Ray tracing (2)' }) },
    @{ n = 'Efekty i widok'; k = @(
        @{ s = 'profil'; k = 'Fov@1'; n = 'Pole widzenia (FOV)'; p = @('80.000000', '90.000000', '95.000000', '100.000000', '105.000000', '110.000000', '115.000000', '120.000000') },
        @{ s = 'profil'; k = 'ADSFovScaling@0'; n = 'Skalowanie FOV przy celowaniu' },
        @{ k = 'DepthOfFieldQuality@0'; n = 'Jakość głębi ostrości' }, @{ k = 'DofEnable@0'; n = 'Głębia ostrości' }, @{ k = 'MotionBlur@0'; n = 'Rozmycie ruchu' },
        @{ k = 'WeaponMotionBlur@0'; n = 'Rozmycie ruchu broni' }, @{ k = 'EnableVelocityBasedBlur@0'; n = 'Rozmycie zależne od prędkości' },
        @{ k = 'ShowBrass@0'; n = 'Łuski' }, @{ k = 'BloodLimit@0'; n = 'Ograniczenie krwi' }, @{ k = 'CorpseLimit@0'; n = 'Limit ciał'; p = @('0', '2', '4', '8', '16') },
        @{ k = 'MarksEntsPlayerOnly@0'; n = 'Ślady tylko od graczy' }) }
)
function Get-NazwaKluczaWzorca([string]$Klucz) {   # „ShadowQuality@0” → „Jakość cieni”
    foreach ($c in $script:WzorzecKategorie) { foreach ($e in $c.k) { if ($e.k -eq $Klucz) { return [string]$e.n } } }
    return ($Klucz -replace '@\d+$', '')
}
function Format-WartoscGry([string]$V) {   # wartości z pliku gry po ludzku (zapis zostaje surowy)
    switch -Regex ($V) {
        '^true$' { return 'Wł.' } '^false$' { return 'Wył.' }
        '^QUALITY_(.+)$' { $x = $matches[1] -replace 'VERYHIGH', 'Very High' -replace 'VERYLOW', 'Very Low'; return ($x.Substring(0, 1) + $x.Substring(1).ToLower()) -replace 'Very high', 'Very High' -replace 'Very low', 'Very Low' }
        '^\d_(.+)$' { return ($matches[1] -replace '_', ' ') }
        '^-?\d+\.\d{6}$' { return ([double]::Parse($V, [Globalization.CultureInfo]::InvariantCulture)).ToString('0.##', [Globalization.CultureInfo]::InvariantCulture) }
    }
    return ($V -replace '_', ' ')
}
function Get-PlikiGry {   # te same pliki co Kontrola_COD.ps1 (tylko odczyt)
    $pl = Join-Path $env:LOCALAPPDATA 'Activision\Call of Duty\players'
    $pd = Get-ChildItem $pl -Directory -ErrorAction SilentlyContinue | Where-Object Name -match '^\d{10,}$' | Select-Object -First 1
    return [ordered]@{ ustawienia = (Join-Path $pl 's.1.0.cod26.txt'); profil = $(if ($pd) { Join-Path $pd.FullName 'g.cod26.1.0.l.txt' } else { $null }); profilWZ = $(if ($pd) { Join-Path $pd.FullName 'g.cod26.pm.1.0.l.txt' } else { $null }) }
}
function Get-OpisyKluczyGry {   # „sekcja|klucz” → wartość w grze i dozwolone wartości (komentarz „// one of …” albo „// od to do”)
    $w = @{}
    $pl = Get-PlikiGry
    foreach ($s in @($pl.Keys)) {
        $p = $pl[$s]; if (-not $p -or -not (Test-Path $p)) { continue }
        $tx = ''; try { $fs = New-Object IO.FileStream($p, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete'); $sr = New-Object IO.StreamReader($fs); $tx = $sr.ReadToEnd(); $sr.Close() } catch { continue }
        foreach ($m in [regex]::Matches($tx, '(?m)^(?<k>[^;=\r\n/]+);[^=\r\n]*=[ \t]*(?<v>[^\r\n]*?)(?:[ \t]*//[ \t]*(?<c>[^\r\n]*?))?[ \t]*\r?$')) {
            $o = @{ v = $m.Groups['v'].Value.Trim(); opcje = $null; min = $null; max = $null }
            $c = $m.Groups['c'].Value
            if ($c -match '^one of (.+)$') { $o.opcje = @($matches[1] -split ',\s*' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
            elseif ($c -match '^(-?[\d.]+) to (-?[\d.]+)$') { $o.min = [double]::Parse($matches[1], [Globalization.CultureInfo]::InvariantCulture); $o.max = [double]::Parse($matches[2], [Globalization.CultureInfo]::InvariantCulture) }
            elseif ($o.v -match '^(true|false)$') { $o.opcje = @('true', 'false') }
            $w[$s + '|' + $m.Groups['k'].Value.Trim()] = $o
        }
    }
    return $w
}
function Get-OpcjeKluczaWzorca($Wpis, $Opis, [string]$Wartosc) {   # lista wartości do wyboru (surowe, jak w pliku gry)
    $l = New-Object System.Collections.Generic.List[string]
    if ($Opis -and $Opis.opcje) { foreach ($x in $Opis.opcje) { $l.Add([string]$x) } }
    elseif ($Opis -and $null -ne $Opis.min) {
        $dz = ([string]$Opis.v -match '\.\d{6}$') -or ($Wartosc -match '\.\d{6}$')
        if (-not $dz -and ($Opis.max - $Opis.min) -le 16) { for ($i = [int]$Opis.min; $i -le [int]$Opis.max; $i++) { $l.Add([string]$i) } }
        elseif ($Wpis.p) { foreach ($x in $Wpis.p) { $d = [double]::Parse($x, [Globalization.CultureInfo]::InvariantCulture); if ($d -ge $Opis.min -and $d -le $Opis.max) { $l.Add($(if ($dz) { $d.ToString('F6', [Globalization.CultureInfo]::InvariantCulture) } else { [string][int]$d })) } } }
    } elseif ($Wpis.p) { foreach ($x in $Wpis.p) { $l.Add([string]$x) } }
    if ($Wartosc -and -not $l.Contains($Wartosc)) { $l.Insert(0, $Wartosc) }
    if ($Opis -and $Opis.v -and -not $l.Contains([string]$Opis.v)) { $l.Add([string]$Opis.v) }
    return ,$l.ToArray()
}
# v35: uwaga o shaderach tylko dla zmian, które mogą przebudować shadery (bez limitu klatek, generowania klatek, Reflex, V-Sync, FOV, wyostrzania, VRAM)
$script:GrafikaBezShaderow = '^(MaxFpsInGame|CapFps|VSync|NvidiaReflex|DLSSFrameGeneration|DLSSSharpness|DisplayMode|PreferredDisplayMode|DynamicSceneResolution|Fov|ADSFovScaling|ShowBrass|BloodLimit|CorpseLimit|MarksEntsPlayerOnly|MotionBlur|WeaponMotionBlur|EnableVelocityBasedBlur|DofEnable|HDR|RendererWorkerCount|VideoMemoryScale)'
function Get-ZmianyShaderowe {   # opis zmian grafiki od ostatniej sesji, które mogą przebudować shadery ('' = brak)
    $st = $null; if (Test-Path $grafikaPath) { try { $st = [IO.File]::ReadAllText($grafikaPath) | ConvertFrom-Json } catch {} }
    $n = Get-GrafikaWzorca; if (-not $st -or -not $n.Count) { return '' }
    $z = @(); foreach ($k in @($n.Keys)) { if ($k -match $script:GrafikaBezShaderow) { continue }; $a = [string]$st.$k; if ($a -ne [string]$n[$k]) { $z += ('{0}: {1} → {2}' -f (Get-NazwaKluczaWzorca $k), $(if ($a) { Format-WartoscGry $a } else { '—' }), (Format-WartoscGry ([string]$n[$k]))) } }
    if ($z.Count -gt 3) { return ((@($z | Select-Object -First 3)) -join ', ') + " i $($z.Count - 3) innych" }
    return ($z -join ', ')
}
function Get-WersjeTeraz([string]$Sterownik) {
    $w = [ordered]@{ sterownik = $null; gra = $null; windows = $null; grafika = $null }
    try {   # sterownik: wersja jak w nvidia-smi (621.40), od = utworzenie pakietu w DriverStore (instalacja)
        $vc = Get-CimInstance Win32_VideoController -ErrorAction Stop | Where-Object { $_.Name -match 'NVIDIA' } | Select-Object -First 1
        $v = if ($Sterownik) { $Sterownik } elseif ($vc) { ConvertTo-WersjaNv ([string]$vc.DriverVersion) } else { $null }
        if ($v) {
            $od = $null
            try { $dll = @([string]$vc.InstalledDisplayDrivers -split ',')[0]; $dir = Split-Path $dll -Parent; if ($dir -and (Test-Path $dir)) { $od = (Get-Item $dir).CreationTime } } catch {}
            if (-not $vc) { try { $kg = Get-KartaGlowna; if ($kg -and $kg.producent -ne 'NVIDIA' -and $kg.od) { $od = $kg.od } } catch {} }   # v33: AMD / Intel – data sterownika z rejestru
            $w.sterownik = @{ w = $v; od = $od }
        }
    } catch {}
    try {   # gra: build Steam (od = LastUpdated); v31: Battle.net – wersja z .build.info, aplikacja Xbox – wersja pakietu
        $gv = Get-CodWersjaGry; if ($gv -and $gv.w) { $w.gra = @{ w = [string]$gv.w; od = $gv.od } }
    } catch {}
    try {   # Windows: kompilacja.UBR, od = ostatnie uruchomienie (aktualizacja wchodzi po restarcie)
        $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop
        $boot = $null; try { $boot = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime } catch {}
        $w.windows = @{ w = ('{0}.{1}' -f $cv.CurrentBuild, $cv.UBR); od = $boot; opis = [string]$cv.DisplayVersion }
    } catch {}
    try { $g = Get-GrafikaWzorca; $h = Get-SkrotGrafiki $g; if ($h) { $w.grafika = @{ w = $h; od = $null; ust = $g } } } catch {}
    return $w
}
function Save-GrafikaStan($G) { try { if ($G -and $G.Count) { [IO.File]::WriteAllText($grafikaPath, ($G | ConvertTo-Json), $statUtf8) } } catch {} }
function Get-OpisZmianyGrafiki($Nowe) {
    $st = $null; if (Test-Path $grafikaPath) { try { $st = [IO.File]::ReadAllText($grafikaPath) | ConvertFrom-Json } catch {} }
    if (-not $st -or -not $Nowe) { return '' }
    $z = @()
    foreach ($k in @($Nowe.Keys)) { $a = [string]$st.$k; if ($a -ne [string]$Nowe[$k]) { $z += ('{0}: {1} → {2}' -f ($k -replace '@\d+$', ''), $(if ($a) { $a } else { '—' }), $Nowe[$k]) } }
    if ($z.Count -gt 4) { return ((@($z | Select-Object -First 4)) -join ', ') + " i $($z.Count - 4) innych" }
    return ($z -join ', ')
}
# Odczyt pliku, który trzyma otwarty inny program (Steam – content_log.txt): bez blokowania i bez zmian w pliku
function Read-LinieWspolne([string]$Path) {
    $l = New-Object System.Collections.Generic.List[string]; $fs = $null; $sr = $null
    try {
        $fs = New-Object IO.FileStream($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
        $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)
        while ($null -ne ($x = $sr.ReadLine())) { $l.Add($x) }
    } catch {} finally { if ($sr) { $sr.Dispose() } elseif ($fs) { $fs.Dispose() } }
    return ,$l
}
# v21: benchmark po ostatniej zmianie sterownika albo gry – pierwszy po zmianie i ostatni przed nią (ta sama mapa, render i limit)
function Get-BenchPoZmianie {
    if (-not (Test-Path $histWersjiPath)) { return $null }
    $zm = @(Import-Csv $histWersjiPath -Delimiter ';' -Encoding UTF8 | Where-Object { $_.od -and $_.poprzednia -and @('sterownik', 'gra') -contains $_.skladnik } | ForEach-Object {
        $t = $null; try { $t = [datetime]::ParseExact([string]$_.od, 'yyyy-MM-dd HH:mm', $statIc) } catch {}
        if ($t) { [pscustomobject]@{ t = $t; sk = [string]$_.skladnik; w = [string]$_.wersja; p = [string]$_.poprzednia } } } | Sort-Object t) | Select-Object -Last 1
    if (-not $zm) { return $null }
    $b = @()
    if (Test-Path $histBenchPath) {
        $b = @(Import-Csv $histBenchPath -Delimiter ';' -Encoding UTF8 | ForEach-Object {
            $t = $null; try { $t = [datetime]::ParseExact([string]$_.data, 'yyyy-MM-dd HH:mm', $statIc) } catch {}
            if ($t) { [pscustomobject]@{ t = $t; mapa = [string]$_.mapa; render = [string]$_.render; limit = [string]$_.limit; fps = (ConvertTo-Liczba $_.fps); low1 = (ConvertTo-Liczba $_.low1); fg = (ConvertTo-Liczba $_.fg) } } })
    }
    $po = @($b | Where-Object { $_.t -ge $zm.t } | Sort-Object t) | Select-Object -First 1
    $w = [pscustomobject]@{ zmiana = $zm; po = $po; przed = $null; dFps = $null; dLow = $null; klucz = "$($zm.sk):$($zm.w)"; dni = ((Get-Date) - $zm.t).TotalDays }
    if ($po) {
        $w.przed = @($b | Where-Object { $_.t -lt $zm.t -and $_.mapa -eq $po.mapa -and $_.render -eq $po.render -and $_.limit -eq $po.limit -and (Get-BenchMnoznik $_.fps $_.fg) -eq (Get-BenchMnoznik $po.fps $po.fg) } | Sort-Object t) | Select-Object -Last 1
        if ($w.przed) {
            if ($w.przed.fps) { $w.dFps = [Math]::Round(100.0 * ($po.fps - $w.przed.fps) / $w.przed.fps, 1) }
            if ($w.przed.low1) { $w.dLow = [Math]::Round(100.0 * ($po.low1 - $w.przed.low1) / $w.przed.low1, 1) }
        }
    }
    return $w
}
function Get-OpisZmiany($Z) { if (-not $Z) { return '' }; if ($Z.sk -eq 'sterownik') { return "sterownik $(Get-ProducentKarty) $($Z.w)" }; return "aktualizacja gry (build $($Z.w))" }   # v33: producent karty

# v21: podsumowanie tygodnia (poniedziałek–niedziela) z historii sesji i meczów, porównane z poprzednim tygodniem
function Get-PodsumowanieTygodnia([datetime]$Pon) {
    $pon = $Pon.Date; $nast = $pon.AddDays(7); $pop = $pon.AddDays(-7)
    $ses = @(Read-HistoriaSesji | ForEach-Object {
        $t = $null; try { $t = [datetime]::ParseExact("$($_.data) $($_.start)", 'yyyy-MM-dd HH:mm', $statIc) } catch {}
        if ($t) { [pscustomobject]@{ t = $t; min = (ConvertTo-Liczba $_.minuty); lat = (ConvertTo-Liczba $_.opozn_sr); ping = (ConvertTo-Liczba $_.ping_sr)
                                     pm = (ConvertTo-Liczba $_.przyc50_mecze); mm = (ConvertTo-Liczba $_.mecze_min); pg = (ConvertTo-Liczba $_.przyc50_gra); gm = (ConvertTo-Liczba $_.gra_min); gC = (ConvertTo-Liczba $_.gpu_sr_c); lM = (ConvertTo-Liczba $_.limit_mocy_proc) } } })   # v49: karta
    $mec = @(); $mp = Join-Path $PSScriptRoot 'historia_meczow.csv'; $celP = Get-CelePlikow; $bezT = ((Get-FpsLimit) -eq $script:CelBezFg)   # v62
    if (Test-Path $mp) { $mec = @(Merge-MeczeWiersze @(Import-Csv $mp -Delimiter ';' -Encoding UTF8) | ForEach-Object { $t = $null; try { $t = [datetime]::ParseExact("$($_.data) $($_.od)", 'yyyy-MM-dd HH:mm', $statIc) } catch {}; if ($t) { [pscustomobject]@{ t = $t; r = [string]$_.rodzaj; min = (ConvertTo-Liczba $_.min); lim = $(if ([bool]$celP[[string]$_.plik_lacza] -eq $bezT) { ConvertTo-Liczba $_.lim } else { $null }); pw = (ConvertTo-Liczba $_.p50w); wm = (ConvertTo-Liczba $_.wmin) } } }) }   # v47: przycięcia w walce
    $sr = { param($l, $p, $wg) $a = 0.0; $b = 0.0; foreach ($x in @($l)) { if ($null -ne $x.$p) { $q = $(if ($wg -and $x.$wg) { [double]$x.$wg } else { 1.0 }); $a += [double]$x.$p * $q; $b += $q } }; if ($b -gt 0) { $a / $b } else { $null } }
    $licz = {
        param($od, $do)
        $s = @($ses | Where-Object { $_.t -ge $od -and $_.t -lt $do -and $_.min -ge 10 })
        $m = @($mec | Where-Object { $_.t -ge $od -and $_.t -lt $do })
        $pS = 0.0; $mS = 0.0
        foreach ($x in $s) { if ($null -ne $x.pm -and $x.mm -gt 0) { $pS += $x.pm; $mS += $x.mm } elseif ($null -ne $x.pg -and $x.gm -gt 0) { $pS += $x.pg; $mS += $x.gm } }
        $mL = @($m | Where-Object { $_.r -eq 'lekki' }); $mC = @($m | Where-Object { $_.r -eq 'ciezki' })
        $wP = 0.0; $wM = 0.0; foreach ($x in $m) { if ($null -ne $x.pw -and $x.wm -gt 0) { $wP += [double]$x.pw * [double]$x.wm / 60.0; $wM += [double]$x.wm } }   # v47: przycięcia w walce – ważone minutami walki
        [pscustomobject]@{ n = $s.Count; h = $(if ($s.Count) { (@($s | ForEach-Object { [double]$_.min }) | Measure-Object -Sum).Sum / 60.0 } else { 0.0 })
            lat = (& $sr $s 'lat' 'min'); ping = (& $sr $s 'ping' 'min'); prz = $(if ($mS -ge 10) { $pS * 60.0 / $mS } else { $null }); przW = $(if ($wM -ge 10) { $wP * 60.0 / $wM } else { $null })
            lekkie = (& $sr $mL 'lim' 'min'); ciezkie = (& $sr $mC 'lim' 'min'); nL = $mL.Count; nC = $mC.Count
            gC = (& $sr @($s | Where-Object { $_.min -ge 20 }) 'gC' 'min'); lM = (& $sr @($s | Where-Object { $_.min -ge 20 }) 'lM' 'min') }   # v49: karta (sesje ≥20 min)
    }
    $wcz = @(1..4 | ForEach-Object { & $licz $pon.AddDays(-7 * $_) $pon.AddDays(-7 * ($_ - 1)) } | Where-Object { $null -ne $_.gC })   # v49: najlepszy z 4 poprzednich tygodni
    $najC = $(if ($wcz.Count) { @($wcz | Sort-Object gC)[0] } else { $null })
    [pscustomobject]@{ od = $pon; do = $nast.AddDays(-1); a = (& $licz $pon $nast); b = (& $licz $pop $pon); najC = $(if ($najC) { $najC.gC } else { $null }); najL = $(if ($najC) { $najC.lM } else { $null }) }
}
function Format-PodsumowanieTygodnia($P) {
    if (-not $P -or -not $P.a.n) { return $null }
    $a = $P.a; $b = $P.b; $f1 = { param($v) ([string][Math]::Round([double]$v, 1)).Replace('.', ',') }
    $roz = { param($x, $y, $prog, [switch]$Proc) if ($null -eq $x -or $null -eq $y) { return '' }; $d = [double]$x - [double]$y; if ([Math]::Abs($d) -lt $prog) { return ' (=)' }; ' (' + $(if ($d -gt 0) { '+' } else { '−' }) + $(if ($prog -ge 1) { [string][int][Math]::Round([Math]::Abs($d)) } else { & $f1 ([Math]::Abs($d)) }) + ')' }
    $cz = @()
    if ($null -ne $a.lekkie -or $null -ne $a.ciezkie) {
        $cz += (Get-EtykietaCelu) + ' – ' + ((@($(if ($null -ne $a.lekkie) { 'lekkie ' + [int][Math]::Round($a.lekkie) + '%' + (& $roz $a.lekkie $b.lekkie 2) }), $(if ($null -ne $a.ciezkie) { 'ciężkie ' + [int][Math]::Round($a.ciezkie) + '%' + (& $roz $a.ciezkie $b.ciezkie 2) })) | Where-Object { $_ }) -join ', ')
    }
    if ($null -ne $a.lat) { $cz += 'opóźnienie ' + (& $f1 $a.lat) + ' ms' + (& $roz $a.lat $b.lat 0.3) }
    if ($null -ne $a.przW) { $cz += 'przycięcia w walce ' + (& $f1 $a.przW) + '/h' + (& $roz $a.przW $b.przW 0.9) }   # v47: bez mapy, menu i ładowania
    elseif ($null -ne $a.prz) { $cz += 'przycięcia w meczach ' + [int][Math]::Round($a.prz) + '/h' + (& $roz $a.prz $b.prz 2) }
    if ($null -ne $a.gC) { $cz += 'karta ' + [int][Math]::Round($a.gC) + ' °C' + (& $roz $a.gC $b.gC 1) + $(if ($null -ne $a.lM) { ', limit mocy ' + [int][Math]::Round($a.lM) + '% czasu' } else { '' }) }   # v49
    $ostK = ''; if ($null -ne $a.gC -and $null -ne $P.najC -and $a.gC - $P.najC -ge 3) { $ostK = ' Karta cieplejsza o ' + [int][Math]::Round($a.gC - $P.najC) + ' °C niż w najlepszym z 4 poprzednich tygodni – sprawdź kurz w wylotach i radiatorze, wolne wloty pod laptopem i temperaturę w pokoju.' }
    $cz += "$($a.n) " + (Get-Odmiana ([int]$a.n) 'sesja' 'sesje' 'sesji') + $(if ($a.nL + $a.nC) { ', ' + ($a.nL + $a.nC) + ' ' + (Get-Odmiana ([int]($a.nL + $a.nC)) 'mecz' 'mecze' 'meczów') } else { '' })
    [pscustomobject]@{ tytul = ('Tydzień {0:dd.MM}–{1:dd.MM}: {2} h gry' -f $P.od, $P.do, (& $f1 $a.h)) + $(if ($b.n) { ' (' + $(if ($a.h -ge $b.h) { '+' } else { '−' }) + (& $f1 ([Math]::Abs($a.h - $b.h))) + ' h)' } else { '' })
                       tekst = ($cz -join ' · ') + $(if ($b.n) { '. W nawiasach: zmiana względem poprzedniego tygodnia.' } else { '' }) + $ostK; karta = $(if ($ostK) { 'warn' } else { 'ok' }) }
}

# Pierwsze wypełnienie: sterowniki z dziennika trybu gry („Przed startem: sterownik NVIDIA …”), buildy gry z logu Steam, reszta – stan obecny
function Initialize-HistoriaWersji($Teraz) {
    $wiersze = New-Object System.Collections.Generic.List[object]
    try {
        $poprz = $null; $logP = Join-Path $PSScriptRoot 'Graj_COD.log'
        if (Test-Path $logP) {
            foreach ($l in (Read-LinieWspolne $logP)) {
                if ($l -match '^(\d{4}-\d\d-\d\d \d\d:\d\d):\d\d  Przed startem: sterownik NVIDIA (\d+\.\d+)') {
                    if ($matches[2] -ne $poprz) { $wiersze.Add(@{ od = $matches[1]; skladnik = 'sterownik'; wersja = $matches[2]; poprzednia = $(if ($poprz) { $poprz } else { '' }); opis = 'z dziennika trybu gry' }); $poprz = $matches[2] }
                }
            }
        }
        $s = $Teraz.sterownik
        if ($s -and $s.w) {
            $ost = @($wiersze | Where-Object { $_.skladnik -eq 'sterownik' }) | Select-Object -Last 1
            if ($ost -and $ost.wersja -eq $s.w) {   # dokładniejsza data instalacji z DriverStore
                $prz = @($wiersze | Where-Object { $_.skladnik -eq 'sterownik' }); $pp = if ($prz.Count -ge 2) { $prz[$prz.Count - 2].od } else { '' }
                if ($s.od -and $s.od.ToString('yyyy-MM-dd HH:mm') -lt $ost.od -and (-not $pp -or $s.od.ToString('yyyy-MM-dd HH:mm') -gt $pp)) { $ost.od = $s.od.ToString('yyyy-MM-dd HH:mm'); $ost.opis = 'instalacja (DriverStore)' }
            } else { $wiersze.Add(@{ od = $(if ($s.od) { $s.od.ToString('yyyy-MM-dd HH:mm') } else { '' }); skladnik = 'sterownik'; wersja = $s.w; poprzednia = $(if ($ost) { $ost.wersja } else { '' }); opis = 'instalacja (DriverStore)' }) }
        }
    } catch {}
    $poprz = $null
    try {
        $cl = Join-Path (Get-SteamKatalog) 'logs\content_log.txt'   # v30: katalog Steam z rejestru; Steam trzyma plik otwarty – odczyt współdzielony
        if (Test-Path $cl) {
            foreach ($l in (Read-LinieWspolne $cl)) {
                if ($l -match '^\[(\d{4}-\d\d-\d\d \d\d:\d\d):\d\d\] AppID 1938090 finished update.*\(BuildID (\d+)\)') {
                    if ($matches[2] -ne $poprz) { $wiersze.Add(@{ od = $matches[1]; skladnik = 'gra'; wersja = $matches[2]; poprzednia = $(if ($poprz) { $poprz } else { '' }); opis = 'z logu Steam' }); $poprz = $matches[2] }
                }
            }
        }
    } catch {}
    try {
        $g = $Teraz.gra
        if ($g -and $g.w -and $g.w -ne $poprz) { $wiersze.Add(@{ od = $(if ($g.od) { $g.od.ToString('yyyy-MM-dd HH:mm') } else { '' }); skladnik = 'gra'; wersja = $g.w; poprzednia = $(if ($poprz) { $poprz } else { '' }); opis = $(if ((Get-CodPlatforma).id -eq 'steam') { 'appmanifest Steam' } else { Get-NazwaPlatformy }) }) }   # v31
    } catch {}
    foreach ($sk in 'windows', 'grafika') { $x = $Teraz[$sk]; if ($x -and $x.w) { $wiersze.Add(@{ od = ''; skladnik = $sk; wersja = $x.w; poprzednia = ''; opis = $(if ($sk -eq 'windows') { [string]$x.opis } else { 'stan wzorca' }) }) } }
    if ($Teraz.grafika) { Save-GrafikaStan $Teraz.grafika.ust }
    foreach ($r in @($wiersze | Sort-Object { [string]$_.od })) { Write-CsvRow $histWersjiPath $wersjeCols $r }
    Stat-Log ("Historia wersji: utworzona – $($wiersze.Count) wpisów")
}
# Zapis zmian względem ostatniego wpisu każdego składnika. Zwraca prawdziwe zmiany (z poprzednią wersją).
function Update-HistoriaWersji($Teraz, [switch]$BezZapisu) {   # v20: -BezZapisu = tylko porównanie (program przy zegarze), bez zmian w plikach
    $zm = New-Object System.Collections.Generic.List[object]
    try {
        if (-not $Teraz) { return @() }
        if (-not (Test-Path $histWersjiPath)) { if ($BezZapisu) { return @() }; Initialize-HistoriaWersji $Teraz }
        $h = @(Import-Csv $histWersjiPath -Delimiter ';' -Encoding UTF8)
        foreach ($sk in @($Teraz.Keys)) {
            $x = $Teraz[$sk]; if (-not $x -or -not $x.w) { continue }
            $ost = @($h | Where-Object { $_.skladnik -eq $sk }) | Select-Object -Last 1
            if ($ost -and [string]$ost.wersja -eq [string]$x.w) { if ($sk -eq 'grafika' -and -not $BezZapisu -and -not (Test-Path $grafikaPath)) { Save-GrafikaStan $x.ust }; continue }
            $czasTeraz = Get-Date; $od = $czasTeraz   # v37: nie $teraz – to ta sama zmienna co parametr $Teraz
            $ostOd = $null; if ($ost -and $ost.od) { try { $ostOd = [datetime]::ParseExact([string]$ost.od, 'yyyy-MM-dd HH:mm', $statIc) } catch {} }
            if ($x.od -and [datetime]$x.od -le $czasTeraz -and (-not $ostOd -or [datetime]$x.od -gt $ostOd)) { $od = [datetime]$x.od }
            $opis = if ($sk -eq 'grafika') { Get-OpisZmianyGrafiki $x.ust } else { [string]$x.opis }
            $r = @{ od = $od.ToString('yyyy-MM-dd HH:mm'); skladnik = $sk; wersja = [string]$x.w; poprzednia = $(if ($ost) { [string]$ost.wersja } else { '' }); opis = $opis }
            if ($BezZapisu) { if ($ost) { $zm.Add([pscustomobject]$r) }; continue }
            Write-CsvRow $histWersjiPath $wersjeCols $r
            if ($sk -eq 'grafika') { Save-GrafikaStan $x.ust }
            Stat-Log ("Historia wersji: $sk " + $(if ($ost) { "$($ost.wersja) → " } else { '' }) + "$($x.w) (od $($r.od))" + $(if ($opis) { " – $opis" } else { '' }))
            if ($ost) { $zm.Add([pscustomobject]$r) }
        }
    } catch { Stat-Log ('Historia wersji: ' + $_.Exception.Message) }
    return $zm.ToArray()
}

# Kontrola przed startem: aktualizacja gry, Windows Update, miejsce na dysku, pamięć, sterownik NVIDIA
# v20: -TylkoOdczyt – to samo sprawdzenie bez zapisu wersji (program przy zegarze; zapis robi dopiero start gry)
# v33.3: seria 10 pingów w tle (osobny wątek PowerShell) – te same pomiary co w kontroli przed startem
function Start-SeriaPingow {
    try {
        $rs = [runspacefactory]::CreateRunspace(); $rs.Open()
        $ps = [powershell]::Create(); $ps.Runspace = $rs
        [void]$ps.AddScript({
            $pp = New-Object System.Collections.Generic.List[int]; $str = 0; $pg = New-Object System.Net.NetworkInformation.Ping
            for ($i9 = 0; $i9 -lt 10; $i9++) { $r9 = $null; try { $x9 = $pg.Send('1.1.1.1', 800); if ($x9.Status -eq 'Success') { $r9 = [int]$x9.RoundtripTime } } catch {}; if ($null -eq $r9) { $str++ } else { $pp.Add($r9) }; Start-Sleep -Milliseconds 150 }
            @{ pp = $pp.ToArray(); str = $str }
        })
        return @{ ps = $ps; rs = $rs; h = $ps.BeginInvoke() }
    } catch { return $null }
}
function Receive-SeriaPingow($S, [int]$MaksSek = 8) {   # wynik serii (czeka do końca, maks. 8 s) albo $null – wtedy kontrola mierzy sama
    if (-not $S -or -not $S.h) { return $null }
    $w = $null
    try {
        if ($S.h.AsyncWaitHandle.WaitOne($MaksSek * 1000)) {
            $o = @($S.ps.EndInvoke($S.h)); if ($o.Count) { $w = $o[0]; if ($w -is [psobject]) { $w = $w.psobject.BaseObject } }
        } else { try { $S.ps.Stop() } catch {} }
    } catch { $w = $null }
    try { $S.ps.Dispose(); $S.rs.Dispose() } catch {}
    if ($w -is [hashtable] -and $null -ne $w.str) { return $w } else { return $null }
}
function Invoke-KontrolaPrzedStartem([switch]$TylkoOdczyt, $SeriaPingow) {   # v33.3: -SeriaPingow = Start-SeriaPingow (tryb gry)
    $uw = New-Object System.Collections.Generic.List[string]
    $wyn = [ordered]@{ uwagi = $null; sterownik = $null; dyskGB = $null; info = $null; windowsOk = $true; ekran = $null; ekranHz = $null; aktualizacja = $null; siec = $null; producent = 'NVIDIA' }
    try {
        $acf = Get-CodManifest   # v30
        if ((Get-CodPlatforma).id -eq 'steam' -and (Test-Path $acf)) {   # v31: tylko gra ze Steama
            $t = [IO.File]::ReadAllText($acf)
            if ($t -match '"StateFlags"\s+"(\d+)"') { $sf = [int]$matches[1]; if (($sf -band 2) -or ($sf -band 1024) -or ($sf -band 512)) { $uw.Add('gra czeka na aktualizację w Steam') } }
        }
    } catch {}
    try { if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $uw.Add('Windows czeka na restart po aktualizacji') } } catch {}
    try {   # v35: TiWorker zostaje kilka minut po instalacji – uwaga tylko, gdy pracuje (migawka czasu procesora, bez otwierania procesów)
        if (Get-Process -Name 'TiWorker' -ErrorAction SilentlyContinue) {
            $wuAkt = $true
            try { if (Initialize-Migawka) { $c0 = 0L; foreach ($x in [CodGm.Procesy]::Lista([string[]]@('TiWorker'))) { $c0 += $x.Cpu }; Start-Sleep -Milliseconds 800; $c1 = 0L; foreach ($x in [CodGm.Procesy]::Lista([string[]]@('TiWorker'))) { $c1 += $x.Cpu }; if (($c1 - $c0) -lt 80000) { $wuAkt = $false } } } catch {}
            if ($wuAkt) { $uw.Add('Windows Update instaluje aktualizacje w tle') }
        }
    } catch {}
    try { $gb = (Get-PSDrive C).Free / 1GB; $wyn.dyskGB = [int]$gb; if ($gb -lt 30) { $uw.Add(('mało miejsca na dysku C: ({0:N0} GB)' -f $gb)) } } catch {}
    try { $wolne = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB; if ($wolne -lt 8) { $uw.Add(('mało wolnej pamięci RAM ({0:N1} GB)' -f $wolne)) } } catch {}
    if (-not $env:COD_TEST_KARTA) { try { $v = (& nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>$null | Select-Object -First 1); if ($v) { $wyn.sterownik = "$v".Trim() } } catch {} }   # test: COD_TEST_KARTA – bez nvidia-smi
    if (-not $wyn.sterownik) { try { $kg = Get-KartaGlowna; if ($kg -and $kg.producent -ne 'NVIDIA' -and $kg.wersja) { $wyn.sterownik = $kg.wersja; $wyn.producent = $kg.producent } } catch {} }   # v33: AMD / Intel – wersja z rejestru
    # v8: Windows pod gry – tylko odczyt, niczego nie zmienia (co i gdzie przestawić – w treści uwagi)
    $inf = New-Object System.Collections.Generic.List[string]
    $nWin = $uw.Count
    try { if ((Get-CimInstance Win32_Battery -ErrorAction Stop | Select-Object -First 1).BatteryStatus -eq 1) { $uw.Add('laptop pracuje na baterii – podłącz zasilacz') } } catch {}
    if ((Get-RejWartosc 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode') -eq 1) { $uw.Add('harmonogram GPU (HAGS) wyłączony – Frame Generation go wymaga: Ustawienia → System → Ekran → Grafika') }
    if ((Get-RejWartosc 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled') -eq 0) { $uw.Add('tryb gry Windows wyłączony: Ustawienia → Granie → Tryb gry') }
    if ((Get-RejWartosc 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'HistoricalCaptureEnabled') -eq 1) { $uw.Add('Xbox Game Bar nagrywa w tle: Ustawienia → Granie → Przechwytywanie → Nagrywaj, co się stało') }
    if ((Get-RejWartosc 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled') -eq 1) { $inf.Add('integralność pamięci (izolacja rdzenia) włączona – kosztuje kilka % FPS; to wybór: bezpieczeństwo czy wydajność') }
    $ov = [string](Get-RejWartosc 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes' 'ActiveOverlayAcPowerScheme')
    $optZas = $true; try { $optZas = [bool](Get-UstawieniaTrybu).optZasilanie } catch {}   # v36: tryb gry sam przełącza zasilanie na czas gry
    if ($ov -and $ov -ne 'ded574b5-45a0-4f42-8737-46345c09c238' -and -not $optZas) { $inf.Add('tryb zasilania Windows (na zasilaczu) inny niż „Najlepsza wydajność”: Ustawienia → System → Zasilanie') }
    # v51: bez podpowiedzi o Discordzie Phoenix – wczesny dostęp tylko dla kont Nitro (Get-DiscordStary zostaje)
    # v8.2: monitor na maksymalnym odświeżaniu (po aktualizacji sterownika lub ponownym podłączeniu HDMI Windows potrafi zejść na 60–144 Hz)
    try {
        $vcs = @(Get-CimInstance Win32_VideoController -ErrorAction Stop | Where-Object { $_.CurrentRefreshRate -gt 0 })
        $vc = @($vcs | Where-Object { $_.Name -match 'NVIDIA' }) + @($vcs | Sort-Object CurrentRefreshRate -Descending) | Select-Object -First 1
        if ($vc) {
            $hzMapa = @{ 59 = 60; 119 = 120; 143 = 144; 164 = 165; 239 = 240; 359 = 360 }   # Windows podaje np. 239,989 Hz jako 239
            $hz = [int]$vc.CurrentRefreshRate; $hzMax = [int]$vc.MaxRefreshRate
            $hzT = if ($hzMapa.ContainsKey($hz)) { $hzMapa[$hz] } else { $hz }
            $hzMaxT = if ($hzMapa.ContainsKey($hzMax)) { $hzMapa[$hzMax] } else { $hzMax }
            $wyn.ekran = '{0}×{1} @ {2} Hz' -f $vc.CurrentHorizontalResolution, $vc.CurrentVerticalResolution, $hzT
            $wyn.ekranHz = $hzT
            if ($hzMax -gt 0 -and $hz -lt ($hzMax - 1)) { $uw.Add(('monitor działa na {0} Hz zamiast {1} Hz: Ustawienia → System → Ekran → Zaawansowane ustawienia wyświetlania → Częstotliwość odświeżania' -f $hzT, $hzMaxT)) }
        }
    } catch {}
    $wyn.windowsOk = ($uw.Count -eq $nWin)
    # v17 (14.11.2026): po zmianie sterownika NVIDIA albo aktualizacji gry pierwsze uruchomienie trwa kilka minut (gra przebudowuje shadery przy logo Ricochet)
    try {
        $wersjePath = Join-Path $PSScriptRoot 'Graj_COD.wersje.json'
        $build = $null; try { $gv = Get-CodWersjaGry; if ($gv -and $gv.w) { $build = [string]$gv.w } } catch {}   # v31: build Steam albo wersja z Battle.net / Xbox
        $poprz = $null; if (Test-Path $wersjePath) { try { $poprz = [IO.File]::ReadAllText($wersjePath) | ConvertFrom-Json } catch {} }
        $zm = @()
        if ($poprz) {
            if ($wyn.sterownik -and $poprz.sterownik -and $wyn.sterownik -ne $poprz.sterownik) { $zm += "nowy sterownik $($wyn.producent) $($wyn.sterownik) (było $($poprz.sterownik))" }   # v33: producent karty
            if ($build -and $poprz.gra -and $build -ne $poprz.gra) { $zm += 'gra zaktualizowana' }
        }
        if ($zm.Count) { $wyn.aktualizacja = ($zm -join ', ') + ' – pierwsze uruchomienie potrwa kilka minut dłużej (gra przebuduje shadery przy logo Ricochet), pierwszy mecz może mieć więcej przycięć; przed pierwszym meczem poczekaj ok. 2 min w menu i zrób benchmark w grze – porównam go z poprzednią wersją'; $inf.Add($wyn.aktualizacja) }   # v19: + rada „poczekaj w menu”; v21: + benchmark
        if (-not $TylkoOdczyt -and ($wyn.sterownik -or $build)) { [IO.File]::WriteAllText($wersjePath, ([ordered]@{ sterownik = $wyn.sterownik; gra = $build; zapisano = (Get-Date).ToString('s') } | ConvertTo-Json), (New-Object System.Text.UTF8Encoding($false))) }
    } catch {}
    # v19: historia wersji (sterownik, gra, Windows, grafika) + podpowiedź po zmianie ustawień grafiki od ostatniej sesji
    try {
        $opSh = $null; try { $opSh = Get-ZmianyShaderowe } catch {}   # v35: przed zapisem stanu grafiki (Graj zapisuje go w Update-HistoriaWersji)
        $zmW = @(Update-HistoriaWersji (Get-WersjeTeraz $wyn.sterownik) -BezZapisu:$TylkoOdczyt)
        $zg = @($zmW | Where-Object { $_.skladnik -eq 'grafika' }) | Select-Object -First 1
        if ($zg -and $null -eq $opSh) { $opSh = [string]$zg.opis }
        if ($zg -and $opSh) {   # v35: tylko zmiany jakości – limit klatek, generowanie klatek, Reflex, FOV itp. nie przebudowują shaderów
            $tg = 'zmienione ustawienia grafiki od ostatniej sesji (' + $opSh + ') – gra może doczytywać shadery w pierwszych minutach: przed pierwszym meczem poczekaj ok. 2 min w menu'
            $wyn.aktualizacja = $(if ($wyn.aktualizacja) { $wyn.aktualizacja + '; ' + $tg } else { $tg }); $inf.Add($tg)
        }
    } catch {}
    # v17: kontrola sieci przed grą – kabel czy Wi-Fi, pobieranie w Steam, seria 10 pingów, antena Starlink (przeszkody, alarmy)
    try {
        $sn = [ordered]@{ lacze = $null; kabel = $null; mediana = $null; wahania = $null; utrata = $null; starlink = $null; siec = $null }
        try {
            $rt = Find-NetRoute -RemoteIPAddress 1.1.1.1 -ErrorAction Stop | Where-Object { $_.InterfaceIndex } | Select-Object -First 1
            $ad = Get-NetAdapter -InterfaceIndex $rt.InterfaceIndex -ErrorAction Stop
            $wifi = ([string]$ad.PhysicalMediaType -match '802\.11|Wireless') -or ([string]$ad.InterfaceDescription -match 'Wi-?Fi|Wireless|802\.11')
            try { $sn.siec = [string](Get-NetConnectionProfile -InterfaceIndex $rt.InterfaceIndex -ErrorAction Stop | Select-Object -First 1).Name } catch {}   # v17: nazwa sieci
            $sn.kabel = -not $wifi; $sn.lacze = ('{0} ({1}, {2}{3})' -f $(if ($wifi) { 'Wi-Fi' } else { 'kabel' }), $ad.Name, $ad.LinkSpeed, $(if ($sn.siec) { ', sieć ' + $sn.siec } else { '' }))
            if ($wifi) { $uw.Add('gra pójdzie przez Wi-Fi – podłącz kabel sieciowy, Wi-Fi daje skoki pingu') }
        } catch {}
        try {   # pobieranie w Steam (inne gry, aktualizacje) zabiera łącze Starlink
            $stD = Get-SteamKatalog   # v30
            $bib = @($stD); try { $bib += @([regex]::Matches([IO.File]::ReadAllText((Join-Path $stD 'steamapps\libraryfolders.vdf')), '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' }) } catch {}
            $pobiera = @()
            foreach ($bb in @($bib | ForEach-Object { $_.ToLower().TrimEnd('\') } | Select-Object -Unique)) {
                foreach ($fA in @(Get-ChildItem (Join-Path $bb 'steamapps') -Filter 'appmanifest_*.acf' -File -ErrorAction SilentlyContinue)) {
                    if ($fA.Name -eq 'appmanifest_1938090.acf') { continue }   # sama gra – osobna uwaga wyżej
                    $tx = [IO.File]::ReadAllText($fA.FullName)
                    if ($tx -match '"StateFlags"\s+"(\d+)"' -and (([int]$matches[1]) -band (512 -bor 1024))) { if ($tx -match '"name"\s+"([^"]+)"') { $pobiera += $matches[1] } }
                }
            }
            if ($pobiera.Count) { $uw.Add('Steam pobiera: ' + (($pobiera | Select-Object -First 2) -join ', ') + ' – wstrzymaj pobieranie na czas gry') }
        } catch {}
        $sp = $null; if ($SeriaPingow) { $sp = Receive-SeriaPingow $SeriaPingow }   # v33.3: seria z tła (tryb gry)
        if ($sp) { $pp = New-Object System.Collections.Generic.List[int]; foreach ($v9 in @($sp.pp)) { $pp.Add([int]$v9) }; $str = [int]$sp.str }
        else {
        $pp = New-Object System.Collections.Generic.List[int]; $str = 0; $pg = New-Object System.Net.NetworkInformation.Ping
        for ($i9 = 0; $i9 -lt 10; $i9++) { $r9 = $null; try { $x9 = $pg.Send('1.1.1.1', 800); if ($x9.Status -eq 'Success') { $r9 = [int]$x9.RoundtripTime } } catch {}; if ($null -eq $r9) { $str++ } else { $pp.Add($r9) }; Start-Sleep -Milliseconds 150 }
        }
        if ($pp.Count) {
            $so = @($pp | Sort-Object); $sn.mediana = $so[[int][Math]::Floor(($so.Count - 1) / 2)]
            $w9 = 0.0; for ($i9 = 1; $i9 -lt $pp.Count; $i9++) { $w9 += [Math]::Abs($pp[$i9] - $pp[$i9 - 1]) }
            $sn.wahania = $(if ($pp.Count -gt 1) { [int][Math]::Round($w9 / ($pp.Count - 1)) } else { 0 })
        }
        $sn.utrata = $str
        if ($str -ge 3) { $uw.Add("utrata pakietów przed grą: $str z 10 pingów – sprawdź $(if (Test-MaStarlink) { 'Starlink' } else { 'router' }) i kabel") }
        elseif ($null -ne $sn.wahania -and $sn.wahania -ge 15) { $uw.Add("duże wahania pingu przed grą ($($sn.wahania) ms) – ktoś w domu mocno używa łącza?") }
        if (Get-Command Get-StarlinkStatus -ErrorAction SilentlyContinue) {
            $slS = $null; try { $slS = Get-StarlinkStatus } catch {}
            if ($slS) {
                $sn.starlink = $slS
                if ($slS.przeszkody -ge 0.5) { $uw.Add(('antena Starlink zasłonięta {0}% czasu – sprawdź przeszkody w aplikacji Starlink' -f $slS.przeszkody.ToString('0.0', [Globalization.CultureInfo]::GetCultureInfo('pl-PL')))) }
                if (@($slS.alarmy).Count) {   # v60: sam „słabszy sygnał” przy dobrym łączu = informacja, nie uwaga
                    $alT = 'alarm anteny Starlink: ' + (@($slS.alarmy) -join ', ')
                    if (-not @(@($slS.alarmy) | Where-Object { $_ -ne 'słabszy sygnał niż zwykle' }).Count -and $str -lt 3 -and [int]$sn.wahania -lt 15) { $inf.Add($alT) } else { $uw.Add($alT) }
                }
                if ($slS.aktualizacja -and $slS.aktualizacja -ne 'IDLE') { $inf.Add("antena Starlink: aktualizacja oprogramowania ($($slS.aktualizacja))") }
            }
        }
        $wyn.siec = [pscustomobject]$sn
    } catch {}
    try { if ((Get-PresentMonExe) -and -not (Test-UprawnieniaKlatek)) { $uw.Add('pomiar klatek czeka na grupę „Performance Log Users” (instrukcja: README)') } } catch {}
    $wyn.uwagi = $uw.ToArray()
    $wyn.info = $inf.ToArray()
    [pscustomobject]$wyn
}
function Get-RejWartosc([string]$Klucz, [string]$Nazwa) {   # v36: przez .NET – brak wartości to $null, bez wpisu w $Error (diagnostyka)
    try { $k = ($Klucz -replace '^HKCU:\\', 'HKEY_CURRENT_USER\' -replace '^HKLM:\\', 'HKEY_LOCAL_MACHINE\'); return [Microsoft.Win32.Registry]::GetValue($k, $Nazwa, $null) } catch { return $null }
}
# v36 (1.23.0): optymalizacja gry w trybie gry – Tryb własny Legion i tryb zasilania Windows „Najlepsza wydajność” na czas gry (po grze wraca)
function Get-LegionTryb { if (-not (Test-LegionToolkit)) { return $null }; try { $t = ([string](& $lltExeV30 feature get power-mode 2>$null | Select-Object -First 1)).Trim(); if ($t -match '^[a-z]+$') { return $t } } catch {}; return $null }
function Set-LegionTryb([string]$Tryb) {   # godmode | performance | balance | quiet | extreme
    if (-not (Test-LegionToolkit) -or $Tryb -notmatch '^[a-z]+$') { return $false }
    try { $o = (& $lltExeV30 feature set power-mode $Tryb 2>&1 | Out-String).Trim(); if ($LASTEXITCODE -ne 0) { Stat-Log ("Legion Toolkit: tryb $Tryb – " + $o); return $false }; return $true } catch { return $false }
}
$zasilanieSrc = @'
using System;
using System.Runtime.InteropServices;
namespace CodGm {
public static class Zasilanie {
    [DllImport("powrprof.dll")] static extern uint PowerGetEffectiveOverlayScheme(out Guid g);
    [DllImport("powrprof.dll")] static extern uint PowerSetActiveOverlayScheme(Guid g);
    public static string Pobierz() { Guid g; return PowerGetEffectiveOverlayScheme(out g) == 0 ? g.ToString() : ""; }
    public static bool Ustaw(string g) { return PowerSetActiveOverlayScheme(new Guid(g)) == 0; }
}
}
'@
$script:ZasilanieNajlepsza = 'ded574b5-45a0-4f42-8737-46345c09c238'   # Ustawienia Windows → Zasilanie → Tryb zasilania: Najlepsza wydajność
function Get-TrybZasilaniaWindows { try { if (Add-TypeCache 'CodGm.Zasilanie' $zasilanieSrc) { $g = [CodGm.Zasilanie]::Pobierz(); if ($g) { return $g } } } catch {}; return $null }
function Set-TrybZasilaniaWindows([string]$Guid) { try { if ($Guid -match '^[0-9a-fA-F-]{36}$' -and (Add-TypeCache 'CodGm.Zasilanie' $zasilanieSrc)) { return [CodGm.Zasilanie]::Ustaw($Guid) } } catch {}; return $false }
function Get-NazwaZasilania([string]$Guid) { switch ($Guid) { 'ded574b5-45a0-4f42-8737-46345c09c238' { 'Najlepsza wydajność' } '00000000-0000-0000-0000-000000000000' { 'Zrównoważony' } '961cc777-2547-4f9d-8174-7d86181b8a7a' { 'Lepsza bateria' } '3af9b8d9-7c97-431d-ad78-34a8bfea439f' { 'Najlepsza efektywność energetyczna' } default { $Guid } } }


# v20: ustawienia COD Godmode (okno Ustawienia w programie przy zegarze) – brak pliku = wartości domyślne
$ustawieniaPath = Join-Path $PSScriptRoot 'tryb_gry_ustawienia.json'
# v23 (1.9.0): rozbudowane Ustawienia – wszystkie klucze z wartościami domyślnymi (brak klucza w pliku = domyślna)
$script:UstawieniaDomyslne = [ordered]@{
    wentylatoryMax = $false                 # 7.11.2026: wentylatory MAX wyłączone (za głośno, decyzja Marcina)
    diagnostyka    = $true                  # v22: dziennik cichych błędów
    podgladIkony   = $true                  # podgląd parametrów po najechaniu na ikonę przy zegarze
    panelTlo       = 'szklo'                # szklo (oszronione) | przejrzysty | akryl
    panelKrycie    = 70                     # ton szkła 0–255 (mniej = więcej tapety)
    raportAuto     = $false                 # raport w przeglądarce od razu po sesji
    panelKoniecSek = 12                     # czas panelu końcowego (s)
    progPing       = 100                    # ikona „uwaga” od tylu ms pingu
    progTemp       = 87                     # ikona „uwaga” od tylu °C karty
    powiadomienia  = [ordered]@{ raport = $true; aktualizacja = $true; bench = $true; tydzien = $true; windows = $true; awaria = $true; tryb = $true; program = $true }   # v29: program = nowa wersja COD Godmode
    powWazne       = $true                  # v58 (1.34.0): tylko najważniejsze powiadomienia – statystyki, rekordy i werdykty czekają w raporcie i panelu
    ciszaNocna     = $false; ciszaOd = 23; ciszaDo = 8
    kopieIle       = 5                      # kopie zapasowe: tyle najnowszych na plik
    startNatychmiast = $false               # start ikony przy zegarze z Harmonogramu zadań (od razu po zalogowaniu)
    panelPrzezr    = 75                     # v26 (1.11.0): przezroczystość tła paneli 0–90% (szkło: rozmyta tapeta, ton = (100 − %) × 1,6)
    chromaSila     = 60                     # v52 (1.31.0): siła chromy na krawędziach paneli 0–100% (0 = wyłączona)
    chromaRuch     = $true                  # v52: powolny ruch chromy przy otwartym panelu (nigdy w trakcie gry)
    podgladSekcje  = [ordered]@{ gpu = $true; cpu = $true; siec = $true; system = $true }   # v26: co pokazuje podgląd po najechaniu (Dodatki)
    jezyk          = 'auto'                 # v30 (1.16.0): auto | pl | en (auto: wybór z instalatora, bez niego język Windows)
    trybGry        = ''                     # v55 (1.33.0): dmz | wz | mp | '' (różne) – nazwy (rajd / mecz) i porady w całym programie
    platforma      = 'auto'                 # v31 (1.17.0): auto | steam | battlenet | xbox (auto: jedyna wykryta albo ostatnio aktualizowana)
    aktualizacjeAuto = $true                # v29 (1.14.0): sprawdzanie nowych wersji na GitHubie przy starcie ikony i co 24 h
    optLegion      = $true                  # v36 (1.23.0): Tryb własny Legion na czas gry (po grze wraca poprzedni)
    optZasilanie   = $true                  # v36: tryb zasilania Windows „Najlepsza wydajność” na czas gry
    optTlo         = $true                  # v41 (1.26.0): programy w tle w trybie wydajności Windows (rdzenie E) na czas gry
    skanDzwiek     = $true                  # v41: dźwięk, gdy skan startowy gry (proces System) się skończy
    optTloE        = $false                 # v43 (1.27.0): programy w tle przypięte do rdzeni oszczędnych (CPU sets) – włączane po 2 sesjach pomiaru
    sysSesja       = $false                 # v35 (1.22.0): na czas gry wstrzymanie Windows Update i indeksowania (pomocnik systemowy)
    sysWifi        = $false                 # v35: Wi-Fi wyłączone na czas gry, gdy działa kabel
    sysSiec        = $false                 # v35: karta sieciowa bez oszczędzania energii (na stałe, z cofaniem)
    sysPriorytet   = $false                 # v35: wysoki priorytet procesora i dysku dla gry (IFEO, na stałe, z cofaniem)
    diagDiscord    = $false                 # v61 (2.0.0): Diagnoza czyta z dziennika Discorda zerwania połączenia głosowego (tylko za zgodą)
    sysDefender    = $false                 # v35: wykluczenia Defendera – folder gry i cache shaderów (na stałe, z cofaniem)
}
function Get-UstawieniaTrybu {
    $u = [ordered]@{}; foreach ($k in $script:UstawieniaDomyslne.Keys) { $u[$k] = $script:UstawieniaDomyslne[$k] }
    if ($u.Contains('podgladSekcje')) { $ps0 = [ordered]@{}; foreach ($k in $script:UstawieniaDomyslne.podgladSekcje.Keys) { $ps0[$k] = $script:UstawieniaDomyslne.podgladSekcje[$k] }; $u.podgladSekcje = $ps0 }   # v26
    if ($u.Contains('powiadomienia')) { $pw = [ordered]@{}; foreach ($k in $script:UstawieniaDomyslne.powiadomienia.Keys) { $pw[$k] = $script:UstawieniaDomyslne.powiadomienia[$k] }; $u.powiadomienia = $pw }
    try {
        if (Test-Path $ustawieniaPath) {
            $j = [IO.File]::ReadAllText($ustawieniaPath) | ConvertFrom-Json
            foreach ($k in @($u.Keys)) {
                if ($null -eq $j.$k) { continue }
                if ($k -eq 'podgladSekcje') { foreach ($pk in @($u.podgladSekcje.Keys)) { if ($null -ne $j.podgladSekcje.$pk) { $u.podgladSekcje[$pk] = [bool]$j.podgladSekcje.$pk } }; continue }   # v26
                if ($k -eq 'powiadomienia') { foreach ($pk in @($u.powiadomienia.Keys)) { if ($null -ne $j.powiadomienia.$pk) { $u.powiadomienia[$pk] = [bool]$j.powiadomienia.$pk } } }   # v23: zagnieżdżone – klucz po kluczu
                else { $u[$k] = $j.$k }
            }
        }
    } catch {}
    return $u
}
function Save-UstawieniaTrybu($U) {
    $o = [ordered]@{ opis = 'Ustawienia COD Godmode – zmieniaj w oknie Ustawienia (ikona COD Godmode przy zegarze).' }
    foreach ($k in $script:UstawieniaDomyslne.Keys) { $o[$k] = $(if ($U.Contains($k)) { $U[$k] } else { $script:UstawieniaDomyslne[$k] }) }
    [IO.File]::WriteAllText($ustawieniaPath, ($o | ConvertTo-Json -Depth 4), $statUtf8Bom)
}
# v22 (1.8.1): migawka procesów systemu (NtQuerySystemInformation – jak Menedżer zadań): PID, rodzic, nazwa, czas startu, czas CPU
# bez otwierania żadnego procesu (anti-cheat: procesu gry nie dotykamy). Kompilacja raz do %LOCALAPPDATA%\COD_Godmode\Procesy_v1.dll.
$migawkaSrc = @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices;
namespace CodGm {
public static class Procesy {
    [DllImport("ntdll.dll")] static extern int NtQuerySystemInformation(int cls, IntPtr buf, int len, out int ret);
    public class P { public uint Id; public uint Rodzic; public string Nazwa; public DateTime Start; public long Cpu; }
    public static List<P> Lista(string[] nazwy) {
        var szukane = new HashSet<string>(StringComparer.OrdinalIgnoreCase); foreach (var n in nazwy) szukane.Add(n + ".exe");
        return Migawka(szukane);
    }
    public static List<P> Wszystkie() { return Migawka(null); }
    static List<P> Migawka(HashSet<string> szukane) {
        int len = 1 << 20; IntPtr buf = IntPtr.Zero; var w = new List<P>();
        try {
            for (int i = 0; ; i++) {
                buf = Marshal.AllocHGlobal(len); int ret;
                int st = NtQuerySystemInformation(5, buf, len, out ret);
                if (st == unchecked((int)0xC0000004) && i < 8) { Marshal.FreeHGlobal(buf); buf = IntPtr.Zero; len = Math.Max(len * 2, ret + 65536); continue; }
                if (st != 0) throw new InvalidOperationException("NtQuerySystemInformation 0x" + st.ToString("X8"));
                break;
            }
            int ps = IntPtr.Size, oBuf = 56 + ps, oPid = ((oBuf + ps + 4) + ps - 1) / ps * ps;
            int off = 0;
            while (true) {
                IntPtr e = IntPtr.Add(buf, off);
                int next = Marshal.ReadInt32(e, 0);
                int nLen = Marshal.ReadInt16(e, 56) & 0xFFFF; IntPtr nPtr = Marshal.ReadIntPtr(e, oBuf);
                if (nPtr != IntPtr.Zero && nLen > 0) {
                    string n = Marshal.PtrToStringUni(nPtr, nLen / 2);
                    if (szukane == null || szukane.Contains(n)) w.Add(new P { Id = (uint)Marshal.ReadIntPtr(e, oPid).ToInt64(), Rodzic = (uint)Marshal.ReadIntPtr(e, oPid + ps).ToInt64(),
                        Nazwa = n, Start = DateTime.FromFileTime(Marshal.ReadInt64(e, 32)), Cpu = Marshal.ReadInt64(e, 40) + Marshal.ReadInt64(e, 48) });
                }
                if (next == 0) break; off += next;
            }
        } finally { if (buf != IntPtr.Zero) Marshal.FreeHGlobal(buf); }
        return w;
    }
}
}
'@
function Initialize-Migawka {
    if ('CodGm.Procesy' -as [type]) { return $true }
    $dll = Join-Path $env:LOCALAPPDATA 'COD_Godmode\Procesy_v1.dll'
    if (Test-Path $dll) { try { Add-Type -Path $dll -ErrorAction Stop } catch {} }
    if (-not ('CodGm.Procesy' -as [type])) {
        try { New-Item -ItemType Directory -Force -Path (Split-Path $dll) | Out-Null; Remove-Item $dll -Force -ErrorAction SilentlyContinue; Add-Type -TypeDefinition $migawkaSrc -OutputAssembly $dll -OutputType Library -ErrorAction Stop } catch {}
        if (-not ('CodGm.Procesy' -as [type]) -and (Test-Path $dll)) { try { Add-Type -Path $dll -ErrorAction Stop } catch {} }
        if (-not ('CodGm.Procesy' -as [type])) { try { Add-Type -TypeDefinition $migawkaSrc -ErrorAction Stop } catch {} }   # awaryjnie: tylko w pamięci
    }
    return [bool]('CodGm.Procesy' -as [type])
}
# v23 (1.9.0): czy pokazać powiadomienie – rodzaj włączony w Ustawieniach i nie trwa cisza nocna (krytyczne zawsze).
# Zwraca 'ok' | 'wylaczone' (nie pokazywać nigdy) | 'cisza' (pokazać później).
function Test-TylkoWazne { try { return [bool](Get-UstawieniaTrybu).powWazne } catch { return $true } }   # v58
function Test-PowiadomienieWl([string]$Typ, [string]$Stan) {
    $u = $null; try { $u = Get-UstawieniaTrybu } catch { return 'ok' }
    if ($Typ -and $u.powiadomienia -and $null -ne $u.powiadomienia[$Typ] -and -not [bool]$u.powiadomienia[$Typ]) { return 'wylaczone' }
    if ([bool]$u.ciszaNocna -and $Stan -ne 'crit') {
        $h = (Get-Date).Hour; $od = [int]$u.ciszaOd; $do = [int]$u.ciszaDo
        $w = if ($od -le $do) { $h -ge $od -and $h -lt $do } else { $h -ge $od -or $h -lt $do }
        if ($w) { return 'cisza' }
    }
    return 'ok'
}
# v23 (1.9.0): Add-Type z pamięcią podręczną – kod C# kompilowany raz do %LOCALAPPDATA%\COD_Godmode\<Typ>_<skrót kodu>.dll,
# kolejne starty tylko wczytują DLL (kompilator csc przy starcie Windows potrafi trwać kilka sekund). Zmiana kodu = nowy plik.
function Add-TypeCache([string]$Typ, [string]$Src, [string[]]$Ref) {
    if ($Typ -as [type]) { return $true }
    $sha = [System.Security.Cryptography.SHA1]::Create(); $hx = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Src))) -replace '-', '').Substring(0, 10)
    $dll = Join-Path $env:LOCALAPPDATA ('COD_Godmode\' + ($Typ -replace '[^\w]', '_') + '_' + $hx + '.dll')
    if (Test-Path $dll) { try { Add-Type -Path $dll -ErrorAction Stop } catch {} }
    if (-not ($Typ -as [type])) {
        $pr = @{ TypeDefinition = $Src; ErrorAction = 'Stop' }; if ($Ref) { $pr.ReferencedAssemblies = $Ref }
        try { New-Item -ItemType Directory -Force -Path (Split-Path $dll) | Out-Null; Add-Type @pr -OutputAssembly $dll -OutputType Library } catch {}
        if (-not ($Typ -as [type]) -and (Test-Path $dll)) { try { Add-Type -Path $dll -ErrorAction Stop } catch {} }
        if (-not ($Typ -as [type])) { try { Add-Type @pr } catch {} }   # awaryjnie: tylko w pamięci
    }
    return [bool]($Typ -as [type])
}
# v25 (1.10.0): raport otwarty od razu na meczu albo sekcji. Windows gubi #kotwicę przy otwieraniu pliku, więc otwieramy mały
# plik przejściowy (%LOCALAPPDATA%\COD_Godmode\<Nazwa>.html), który przekierowuje do raportu z kotwicą. Zwraca ścieżkę tego pliku.
function Get-RaportSkok([string]$Kotwica, [string]$Nazwa = 'raport_skok') {
    if (-not $Kotwica) { return $raportPath }
    try {
        if (-not (Test-Path $godmodeLocal)) { New-Item -ItemType Directory -Force -Path $godmodeLocal | Out-Null }
        $cel = ([Uri]$raportPath).AbsoluteUri + '#' + $Kotwica
        $p = Join-Path $godmodeLocal ($Nazwa + '.html')
        $h = '<!doctype html><html lang="pl"><head><meta charset="utf-8"><title>COD Godmode – raport</title><meta http-equiv="refresh" content="0;url=' + [System.Security.SecurityElement]::Escape($cel) + '"></head><body style="background:#0b0d10"><script>location.replace(' + ($cel | ConvertTo-Json) + ')</script></body></html>'
        [IO.File]::WriteAllText($p, $h, $statUtf8)
        return $p
    } catch { return $raportPath }
}
# v22 (1.8.1): tryb diagnostyczny – błędy złapane w pustych catch zostają w $Error (PowerShell zapisuje je mimo try/catch).
# Save-BledyCiche zbiera je z naszych skryptów, grupuje po pliku i wierszu (liczba + komunikat) i dopisuje do diagnostyka_COD.log.
# Pomijany szum: brak procesu (Get-Process -ErrorAction SilentlyContinue), brak ścieżki, brak polecenia. Dziennik do 512 KB.
$diagPath = Join-Path $PSScriptRoot 'diagnostyka_COD.log'
$script:diagSzum = @('NoProcessFoundForGivenName', 'NoProcessFoundForGivenId', 'PathNotFound', 'CommandNotFoundException', 'NoMatchingEventsFound')   # v25: brak awarii w dzienniku zdarzeń = oczekiwany wynik
function Save-BledyCiche([string]$Zrodlo) {
    try {
        $bledy = @($global:Error); $global:Error.Clear()
        $wl = $true; try { $wl = [bool](Get-UstawieniaTrybu).diagnostyka } catch {}
        if (-not $wl -or -not $bledy.Count) { return }
        $grupy = @{}; $n = 0
        foreach ($e in $bledy) {
            if ($e -isnot [System.Management.Automation.ErrorRecord]) { continue }
            $fq = [string]$e.FullyQualifiedErrorId; $szum = $false; foreach ($s in $script:diagSzum) { if ($fq.StartsWith($s)) { $szum = $true; break } }
            if ($szum) { continue }
            $ii = $e.InvocationInfo; $plik = $(if ($ii -and $ii.ScriptName) { Split-Path $ii.ScriptName -Leaf } else { '' })
            if ($plik -notlike '*_COD.ps1') { continue }   # tylko nasze skrypty
            $k = '{0}:{1}' -f $plik, $ii.ScriptLineNumber
            $msg = ([string]$e.Exception.Message) -replace '\s+', ' '; if ($msg.Length -gt 160) { $msg = $msg.Substring(0, 159) + '…' }
            if (-not $grupy.ContainsKey($k)) { $grupy[$k] = @{ n = 0; m = $msg } }
            $grupy[$k].n++; $n++
        }
        if (-not $grupy.Count) { return }
        $linie = @(('{0:yyyy-MM-dd HH:mm:ss}  {1}: {2} {3} w {4} {5}' -f (Get-Date), $Zrodlo, $n, (Get-Odmiana $n 'cichy błąd' 'ciche błędy' 'cichych błędów'), $grupy.Count, (Get-Odmiana $grupy.Count 'miejscu' 'miejscach' 'miejscach')))
        foreach ($k in @($grupy.Keys | Sort-Object { - $grupy[$_].n })) { $linie += ('    {0,4}×  {1}  {2}' -f $grupy[$k].n, $k, $grupy[$k].m) }
        if ((Test-Path $diagPath) -and (Get-Item $diagPath).Length -gt 512KB) { $st = @([IO.File]::ReadAllLines($diagPath, [Text.Encoding]::UTF8) | Select-Object -Last 2000); [IO.File]::WriteAllLines($diagPath, [string[]]$st, $statUtf8Bom) }
        if (-not (Test-Path $diagPath)) { [IO.File]::WriteAllText($diagPath, '', $statUtf8Bom) }
        [IO.File]::AppendAllText($diagPath, ($linie -join "`r`n") + "`r`n", $statUtf8)
    } catch {}
}
# v20: powiadomienia Windows – wyświetla je program przy zegarze (działa cały czas, więc powiadomienie nie znika z końcem trybu gry)
$godmodeLocal = Join-Path $env:LOCALAPPDATA 'COD_Godmode'
$powiadomieniaPath = Join-Path $godmodeLocal 'powiadomienia.jsonl'
function Test-ZasobnikDziala {
    $m = $null
    try { if ([System.Threading.Mutex]::TryOpenExisting('Local\COD_Godmode_Zasobnik', [ref]$m)) { $m.Dispose(); return $true } } catch {}
    return $false
}
function Send-PowiadomienieGodmode([string]$Tytul, [string]$Tekst, [string]$Akcja = '', [string]$Stan = 'info', [switch]$Wazne) {   # v58: -Wazne = wymaga reakcji użytkownika; reszta znika przy „Tylko najważniejsze”
    if (-not (Test-ZasobnikDziala)) { return $false }
    try {
        if (-not (Test-Path $godmodeLocal)) { New-Item -ItemType Directory -Force -Path $godmodeLocal | Out-Null }
        $l = (@{ t = $Tytul; x = $Tekst; a = $Akcja; s = $Stan; w = [int][bool]$Wazne; czas = (Get-Date).ToString('s') } | ConvertTo-Json -Compress)
        [IO.File]::AppendAllText($powiadomieniaPath, $l + "`r`n", $statUtf8)
        return $true
    } catch { return $false }
}

# Programy w tle (tryb_gry_programy.json): zamykane na czas gry, przywracane po grze
$programyPath = Join-Path $PSScriptRoot 'tryb_gry_programy.json'
function Get-ProgramyKonfig {
    if (-not (Test-Path $programyPath)) {
        $domyslne = [ordered]@{
            opis = 'Programy zamykane na czas gry i przywracane po grze. Zmień "zamykaj" na true albo false (albo w Ustawieniach COD Godmode → Programy w tle). Nie dodawaj tu Steama ani programów potrzebnych w grze (np. sterownika słuchawek).'
            programy = @(
                [ordered]@{ nazwa = 'WhatsApp'; proces = 'WhatsApp.Root'; uruchom = 'shell:AppsFolder\5319275A.WhatsAppDesktop_cv1g1gvanyjgm!App'; zamykaj = $false },   # v30: nowe instalacje – nic nie zamykane bez wyboru w Ustawieniach
                [ordered]@{ nazwa = 'Discord'; proces = 'Discord'; uruchom = 'shell:AppsFolder\com.squirrel.Discord.Discord'; zamykaj = $false },
                [ordered]@{ nazwa = 'Microsoft Teams'; proces = 'ms-teams'; uruchom = 'shell:AppsFolder\MSTeams_8wekyb3d8bbwe!MSTeams'; zamykaj = $false },
                [ordered]@{ nazwa = 'Microsoft Edge'; proces = 'msedge'; uruchom = 'msedge.exe'; zamykaj = $false }
            )
        }
        try { [IO.File]::WriteAllText($programyPath, ($domyslne | ConvertTo-Json -Depth 4), $statUtf8Bom) } catch {}
    }
    try { return @(([IO.File]::ReadAllText($programyPath) | ConvertFrom-Json).programy) } catch { return @() }
}
function Close-ProgramyWTle {
    # v22 (1.8.1): najpierw zwykłe zamknięcie (jak X) wszystkim naraz, potem do 5 s na zakończenie; siłą tylko to, co zostało (wpis w dzienniku)
    $zamkniete = New-Object System.Collections.Generic.List[object]; $cel = @()
    foreach ($p in (Get-ProgramyKonfig)) {
        if (-not $p.zamykaj -or -not $p.proces) { continue }
        $pr = @(Get-Process -Name $p.proces -ErrorAction SilentlyContinue)
        if (-not $pr.Count) { continue }
        # Tylko program z otwartym oknem; proces działający wyłącznie w tle (np. WhatsApp bez okna) zostaje – po grze nic się nie otworzy samo
        if (-not @($pr | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }).Count) { continue }
        try { foreach ($x in $pr) { if ($x.MainWindowHandle -ne [IntPtr]::Zero) { [void]$x.CloseMainWindow() } } } catch {}
        $cel += $p
    }
    if (-not $cel.Count) { return ,($zamkniete.ToArray()) }
    $koniec = (Get-Date).AddSeconds(5)
    while ((Get-Date) -lt $koniec -and @($cel | Where-Object { Get-Process -Name $_.proces -ErrorAction SilentlyContinue }).Count) { Start-Sleep -Milliseconds 250 }
    foreach ($p in $cel) {
        try {
            $zost = @(Get-Process -Name $p.proces -ErrorAction SilentlyContinue)
            if ($zost.Count) { $zost | Stop-Process -Force -ErrorAction SilentlyContinue; Stat-Log "Programy w tle: $($p.nazwa) nie zamknął się sam w 5 s – zamknięty siłą" }
            $zamkniete.Add([pscustomobject]@{ nazwa = [string]$p.nazwa; uruchom = [string]$p.uruchom })
        } catch {}
    }
    return ,($zamkniete.ToArray())
}
function Restore-ProgramyWTle([object[]]$Lista) {
    foreach ($p in @($Lista)) {
        if (-not $p -or -not $p.uruchom) { continue }
        try {
            if ($p.uruchom -like 'shell:*') { Start-Process explorer.exe -ArgumentList $p.uruchom } else { Start-Process $p.uruchom }
            Stat-Log "Programy w tle: $($p.nazwa) przywrócony"
        } catch { Stat-Log "Programy w tle: $($p.nazwa) – nie udało się przywrócić" }
    }
}

# Chłodzenie na czas gry – szybkie akcje Legion Toolkit (wentylatory na maksimum / normalnie)
$lltExe = 'C:\Program Files\LenovoLegionToolkit\llt.exe'
function Set-ChlodzenieGry([bool]$Max) {
    $nazwa = if ($Max) { 'COD-Wentylatory-MAX' } else { 'COD-Wentylatory-Auto' }
    if (-not (Test-Path $lltExe)) { return $false }
    try {
        $o = & $lltExe qa $nazwa 2>&1 | Out-String
        if ($LASTEXITCODE -eq 0) { Stat-Log ("Chłodzenie: wentylatory " + $(if ($Max) { 'na maksimum (czas gry)' } else { 'normalnie (krzywa Legion)' })); return $true }
        Stat-Log ("Chłodzenie: szybka akcja $nazwa niedostępna – " + ($o.Trim() -split "`n")[0])
    } catch {}
    return $false
}

# =====================================================================================================
# 6. v8: klatki z meczu (Klatki_COD.ps1 + PresentMon), procesor w tle, limit FPS
# =====================================================================================================
$klatkiPath  = Join-Path $PSScriptRoot 'Graj_COD.klatki.json'
$klatkiFlaga = Join-Path $PSScriptRoot 'Graj_COD.klatki.gra'
$cfgGryPath  = Join-Path $env:LOCALAPPDATA 'Activision\Call of Duty\players\s.1.0.cod26.txt'
$script:klatki = @{ wl = $false; ost = $null; sesja = $null; stan = ''; blad = ''; gra = $null; okna = 0; zNet = 0; zGpu = 0; zCpu = 0 }
$script:fpsLimit = 0
function Get-PresentMonExe { Get-ChildItem (Join-Path $PSScriptRoot 'PresentMon') -Filter 'PresentMon-*-x64.exe' -File -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1 }
# PresentMon bez administratora wymaga grupy „Performance Log Users” (S-1-5-32-559)
function Test-UprawnieniaKlatek {
    try { if (@([Security.Principal.WindowsIdentity]::GetCurrent().Groups | Where-Object { $_.Value -eq 'S-1-5-32-559' }).Count) { return $true } } catch {}
    try { return (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) } catch { return $false }
}
# Limit klatek w grze (MaxFpsInGame, gdy CapFps = true); 0 = bez limitu
# v13: dynamiczny generator klatek (DLSS 4.5) – zamiast limitu liczy się jego cel: „Dynamic Manual” = DLSSFrameGenerationDynamicMulti@1,
#      „Dynamic Auto” = odświeżanie ekranu
function Get-FpsLimit {   # v62: cel klatek – limit gry, a bez generatora przy limicie 200+ cel 120 FPS (chyba że komputer zwykle dochodzi do limitu)
    $l = [int](Get-FpsLimitGry); if ($l -lt 200 -or (Get-OpisFG) -ne 'bez FG') { return $l }
    if ($null -eq $script:celBezSpr -or $script:celBezSpr.l -ne $l) {
        $m = $null; try { $v = @(Read-HistoriaSesji | Where-Object { (Get-FgSesji $_) -eq 1 -and (ConvertTo-Liczba $_.minuty) -ge 20 } | Select-Object -Last 10 | ForEach-Object { ConvertTo-Liczba $_.fps_sr }); if ($v.Count -ge 3) { $m = Get-Mediana $v } } catch {}
        $script:celBezSpr = @{ l = $l; w = $(if ($null -ne $m -and $m -ge 0.85 * $l) { $l } else { $script:CelBezFg }) }
    }
    return $script:celBezSpr.w
}
function Get-CelePlikow { $h = @{}; foreach ($x in @(Read-HistoriaSesji)) { if ($x.plik_lacza) { $h[[string]$x.plik_lacza] = ([int](ConvertTo-Liczba $x.fps_limit) -eq $script:CelBezFg) } }; return $h }   # v62: plik łącza → sesja z celem „bez generatora”
function Get-FpsLimitGry {
    try {
        $t = [IO.File]::ReadAllText($cfgGryPath)
        if ($t -match '(?m)^DLSSFrameGeneration@0;[^=]*= true' -and $t -match '(?m)^DLSSFrameGenerationmultiType@0;[^=]*= Dynamic Manual') {
            if ($t -match '(?m)^DLSSFrameGenerationDynamicMulti@1;[^=]*= ([\d.]+)') { return [int][Math]::Round([double]::Parse($matches[1], $statIc)) }
        }
        if ($t -match '(?m)^DLSSFrameGeneration@0;[^=]*= true' -and $t -match '(?m)^DLSSFrameGenerationmultiType@0;[^=]*= Dynamic Auto') {
            if ($t -match '(?m)^RefreshRate@0;[^=]*= (?:Auto:)?([\d.]+)') { return [int][Math]::Round([double]::Parse($matches[1], $statIc)) }
        }
        if ($t -match '(?m)^CapFps@0;[^=]*= false') { return 0 }
        if ($t -match '(?m)^MaxFpsInGame@0;[^=]*= (\d+)') { return [int]$matches[1] }
    } catch {}
    return 0
}
# v13: opis generatora klatek z ustawień gry: „FG ×2”, „FG ×3”, „FG dynamiczny”, „bez FG”
function Get-OpisFG {
    try {
        $t = [IO.File]::ReadAllText($cfgGryPath)
        if ($t -notmatch '(?m)^DLSSFrameGeneration@0;[^=]*= true') { return 'bez FG' }
        if ($t -match '(?m)^DLSSFrameGenerationmultiType@0;[^=]*= Dynamic') { return 'FG dynamiczny' }
        if ($t -match '(?m)^DLSSFrameGenerationmulti@0;[^=]*= (\d)') { return ('FG ×' + ([int]$matches[1] + 1)) }
    } catch {}
    return 'FG ×2'
}
# Limit klatek w menu (MaxFpsInMenu) – okna z takim FPS to menu / lobby, nie mecz
function Get-FpsLimitMenu {
    try { $t = [IO.File]::ReadAllText($cfgGryPath); if ($t -match '(?m)^MaxFpsInMenu@0;[^=]*= (\d+)') { return [int]$matches[1] } } catch {}
    return 0
}
$script:fpsMenu = 0
function Start-Klatki([int]$GlownyPid) {
    $script:klatki.wl = $false
    try { $script:fpsLimit = Get-FpsLimit } catch {}
    try { $script:fpsMenu = Get-FpsLimitMenu } catch {}
    $bezG = $false; try { $bezG = ((Get-OpisFG) -eq 'bez FG') } catch {}; $script:klatki.bezG = ($bezG -and $script:cpuOk); $script:klatki.cg = New-Object System.Collections.Generic.List[double]   # v62
    if (-not (Get-PresentMonExe)) { return $false }
    if (-not (Test-UprawnieniaKlatek)) {
        $script:klatki.stan = 'blad'; $script:klatki.blad = 'brak_uprawnien'
        Stat-Log 'Klatki: pomiar pominięty – konto poza grupą Performance Log Users (instrukcja: README)'
        return $false
    }
    try {
        $s = Join-Path $PSScriptRoot 'Klatki_COD.ps1'; if (-not (Test-Path $s)) { return $false }
        Remove-Item $klatkiPath, $klatkiFlaga, ($klatkiPath + '.tmp') -Force -ErrorAction SilentlyContinue
        Start-Process conhost.exe -WindowStyle Hidden -ArgumentList @('--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $s + '"'),
            '-GlownyPid', $GlownyPid, '-Wyjscie', ('"' + $klatkiPath + '"'), '-Limit', $script:fpsLimit, '-LimitMenu', $(if ($script:klatki.bezG) { 0 } else { $script:fpsMenu }),   # v62: bez generatora rajd ma tyle klatek co menu – rozróżnia je procesor
            '-Fg', $(if (-not $bezG) { 1 } elseif ([int]$script:fpsLimit -eq $script:CelBezFg -and [int](Get-FpsLimitGry) -ne $script:CelBezFg) { 2 } else { 0 }),   # v15: generator włączony → okna bez generatora poza „240 Hz”
            '-Wejscie', $(if ($script:gpuZrodlo -eq 'windows') { 1 } else { 0 }))   # v33: karta bez NVIDIA Reflex – opóźnienie od myszy / klawiatury do obrazu
        $script:klatki.wl = $true; $script:klatki.czas = Get-Date   # v22: czas startu Klatek (Graj: rozpoznanie procesów bez WMI)
        return $true
    } catch { Stat-Log ('Klatki: nie uruchomione – ' + $_.Exception.Message); return $false }
}
# v62: bez generatora klatek rajd od lobby odróżnia obciążenie procesora przez grę (ta sama zasada co w Get-MeczeZCsv)
function Test-GraProcesor {
    $g = $(if ($cpuS.last) { $cpuS.last.gra } else { $null }); if ($null -eq $g) { return $true }
    $l = $script:klatki.cg; $l.Add([double]$g); $p = 17.4 * 24.0 / [Math]::Max(1, [Environment]::ProcessorCount)
    if ($l.Count -ge 60) { $s = $l.ToArray(); [Array]::Sort($s); $p = [Math]::Max($p, 0.75 * $s[[int][Math]::Floor(0.75 * ($s.Length - 1))]) }
    return ([double]$g -ge $p)
}
# Co 5 s (Probe-Net): flaga „mecz” dla pomiaru (karta ≥50%) + odczyt ostatniego okna i podsumowania sesji
function Read-Klatki($GS) {
    if (-not $script:klatki.wl) { return $null }
    try {
        $gra = if ($GS) { [bool]($GS.u -ge 60) } else { $true }   # mecz: karta ≥60% (menu COD HQ przy limicie 120 FPS to ok. 40–55%)
        if ($script:klatki.bezG -and $GS) { $gra = ([bool]($GS.u -ge 40) -and (Test-GraProcesor)) }   # v62
        if ($script:klatki.gra -ne $gra) { [IO.File]::WriteAllText($klatkiFlaga, $(if ($gra) { '1' } else { '0' })); $script:klatki.gra = $gra }
    } catch {}
    try {
        if (-not (Test-Path $klatkiPath)) { return $null }
        $fs = $null; for ($pr = 0; $pr -lt 3 -and -not $fs; $pr++) { try { $fs = [IO.File]::Open($klatkiPath, 'Open', 'Read', 'ReadWrite, Delete') } catch { if ($pr -eq 2) { throw }; if ($Error.Count) { $Error.RemoveAt(0) }; Start-Sleep -Milliseconds 30 } }   # v55: podmiana pliku trwa chwilę – próba jeszcze raz (wcześniej ginął pomiar 5 s); v28.1: odczyt także w trakcie zapisu przez Klatki_COD.ps1 (wcześniej czasem „plik używany przez inny proces”)
        try { $tx = (New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)).ReadToEnd() } finally { $fs.Dispose() }
        $j = $tx | ConvertFrom-Json
        $script:klatki.stan = [string]$j.stan; $script:klatki.blad = [string]$j.blad; $script:klatki.sesja = $j.sesja
        $cz = $j.czas; if ($cz -isnot [datetime]) { $cz = [datetime]::ParseExact([string]$cz, 's', $statIc) }
        $script:klatki.ost = if (((Get-Date) - $cz).TotalSeconds -lt 15 -and $j.n -gt 0) { $j } else { $null }
        return $script:klatki.ost
    } catch { return $null }
}
# Przycięcia (≥50 ms) w oknie 5 s – co działo się w tym samym czasie: skok pingu, karta ≥95%, rdzeń CPU ≥95%
function Note-KlatkiZbieg($FS, $Ping, $GS, $CS) {
    if (-not $FS -or [int]$FS.p50 -lt 1) { return }
    if ($script:klatki.bezG) { if (-not $script:klatki.gra) { return } }   # v62
    elseif ($script:fpsMenu -gt 0 -and [double]$FS.fps -le $script:fpsMenu + 5) { return }   # menu / lobby / ładowanie – nie mecz
    $script:klatki.okna++
    $pSr = if ($net -and $net.inOk) { $net.inSum / $net.inOk } else { 30 }
    if ($null -eq $Ping -or $Ping -gt [Math]::Max(100, 2 * $pSr)) { $script:klatki.zNet++ }
    if ($GS -and $GS.u -ge 95) { $script:klatki.zGpu++ }
    if ($CS -and $CS.maks -ge 95) { $script:klatki.zCpu++ }
}
function Format-RodzajCsv($k) {   # v43: rodzaj przycięć w oknie (Klatki v19) – „silnik gry:karta:wyświetlanie”, puste bez przycięć
    if (-not $k -or $null -eq $k.rp) { return ';' }
    $a = [int]$k.rp; $b = [int]$k.rk; $c = [int]$k.rw
    if (($a + $b + $c) -le 0) { return ';' }
    return (';{0}:{1}:{2}' -f $a, $b, $c)
}
function Format-KlatkiCsv($k) {
    if (-not $k) { return ';;;;;' }
    ';{0};{1};{2};{3};{4}' -f [int][Math]::Round([double]$k.fps), [int][Math]::Round([double]$k.low1), [int]$k.p50,
        $(if ([double]$k.latN -gt 0) { [int][Math]::Round([double]$k.lat) } else { '' }),   # v11: opóźnienie PC w oknie 5 s (ms)
        $(if ([double]$k.real -gt 0) { [int][Math]::Round([double]$k.real) } else { '' })   # v13: prawdziwe klatki w oknie 5 s
}
function Get-KlatkiSummary {
    $s = $script:klatki.sesja
    if (-not $s -or [double]$s.klatki -lt 100 -or [double]$s.sek -le 0) { return $null }
    $min = [double]$s.sek / 60.0
    [pscustomobject]@{
        fps = [int][Math]::Round([double]$s.fps); low1 = [int][Math]::Round([double]$s.low1); low01 = [int][Math]::Round([double]$s.low01)
        maksMs = [int][Math]::Round([double]$s.maksMs); p25 = [int]$s.p25; p50 = [int]$s.p50; min = $min
        p50h = [Math]::Round([double]$s.p50 * 60.0 / [Math]::Max(1.0, $min), 1)
        limit = [int]$s.limit; limPct = $(if ([int]$s.okna -gt 0 -and [int]$s.limit -gt 0) { [int][Math]::Round(100.0 * [int]$s.oknaLimit / [int]$s.okna) } else { $null })
        bezFg = ([int]$s.limit -eq $script:CelBezFg -and [double]$s.real -gt 0 -and [double]$s.fps / [double]$s.real -lt 1.3)   # v62: bez generatora, limit = cel
        okna = $script:klatki.okna; zNet = $script:klatki.zNet; zGpu = $script:klatki.zGpu; zCpu = $script:klatki.zCpu
        # v11: opóźnienie PC z Reflexa (ms) – średnio i najgorszy 1% meczu; null = gra nie podała znaczników
        lat = $(if ([double]$s.latN -ge 100) { [Math]::Round([double]$s.lat, 1) } else { $null })
        lat99 = $(if ([double]$s.latN -ge 100) { [Math]::Round([double]$s.lat99, 1) } else { $null })
        latZr = $(if ([double]$s.latN -ge 100 -and [double]$s.latWe -gt [double]$s.latN / 2) { 'wejscie' } else { 'reflex' })   # v33: wejscie = od myszy / klawiatury do obrazu (bez Reflexa)
        real = $(if ([double]$s.realN -ge 100 -and [double]$s.real -gt 0) { [int][Math]::Round([double]$s.real) } else { $null })   # v13: prawdziwe klatki
        # v16: przycięcia w samej grze (okna z działającym generatorem – bez killcamów, odradzania, lobby); null = starszy pomiar
        p50g = $(if ($null -ne $s.p50g -and [double]$s.sekG -gt 0) { [int]$s.p50g } else { $null })
        p50gh = $(if ($null -ne $s.p50g -and [double]$s.sekG -ge 60) { [Math]::Round([double]$s.p50g * 3600.0 / [double]$s.sekG, 1) } else { $null })
        fpsG = $(if ($null -ne $s.fpsG -and [double]$s.fpsG -gt 0 -and [double]$s.sekG -ge 60) { [int][Math]::Round([double]$s.fpsG) } else { $null })   # v59: sama gra
        low1G = $(if ($null -ne $s.low1G -and [double]$s.low1G -gt 0 -and [double]$s.sekG -ge 60) { [int][Math]::Round([double]$s.low1G) } else { $null })
        graMin = $(if ($null -ne $s.sekG -and [double]$s.sekG -gt 0) { [int][Math]::Round([double]$s.sekG / 60.0) } else { $null })
        # v18: przycięcia tylko w meczach (Graj v28: podział na mecze jak w raporcie, okna z generatorem); null = brak podziału
        p50m = $(if ($script:przycMecze) { [int]$script:przycMecze.p50 } else { $null })
        p50mh = $(if ($script:przycMecze -and [double]$script:przycMecze.sek -ge 60) { [Math]::Round([double]$script:przycMecze.p50 * 3600.0 / [double]$script:przycMecze.sek, 1) } else { $null })
        mMin = $(if ($script:przycMecze) { [int][Math]::Round([double]$script:przycMecze.sek / 60.0) } else { $null })
        nMecze = $(if ($script:przycMecze) { [int]$script:przycMecze.n } else { $null })
        przyczM = $(if ($script:przycMecze -and $script:przycMecze.przycz) { $script:przycMecze.przycz } else { $null })   # v19: z czym zbiegały się przycięcia w meczach
        p50w = $(if ($script:przycMecze -and $null -ne $script:przycMecze.p50w -and [double]$script:przycMecze.sekW -ge 60) { [int]$script:przycMecze.p50w } else { $null })   # v46: przycięcia w walce
        p50wh = $(if ($script:przycMecze -and $null -ne $script:przycMecze.p50w -and [double]$script:przycMecze.sekW -ge 60) { [Math]::Round([double]$script:przycMecze.p50w * 3600.0 / [double]$script:przycMecze.sekW, 1) } else { $null })
        wMin = $(if ($script:przycMecze -and $null -ne $script:przycMecze.p50w -and [double]$script:przycMecze.sekW -ge 60) { [int][Math]::Round([double]$script:przycMecze.sekW / 60.0) } else { $null })
        rp = $(if ($null -ne $s.rp) { [int]$s.rp } else { $null }); rk = $(if ($null -ne $s.rk) { [int]$s.rk } else { $null }); rw = $(if ($null -ne $s.rw) { [int]$s.rw } else { $null })   # v43: rodzaj przycięć w grze
    }
}
# v59 (1.34.1): wskaźniki względem normy użytkownika (mediana 10 ostatnich sesji ≥20 min z tym samym limitem) zamiast sztywnych progów
$script:normaSesji = @{ klucz = ''; w = $null }
# v61 (2.0.0): norma osobno dla mnożnika generatora klatek i trybu gry (×2 i ×3 dają inne wyniki – wspólna średnia myliła)
function Get-FgTeraz { $o = Get-OpisFG; if ($o -match '×(\d)') { return [int]$matches[1] }; if ($o -eq 'bez FG') { return 1 }; return 0 }   # 0 = dynamiczny / nie wiadomo
function Get-FgSesji($R) {   # z klatek na ekranie i prawdziwych (starsze sesje nie mają zapisanego mnożnika)
    $f = ConvertTo-Liczba $R.fps_sr; $p = ConvertTo-Liczba $R.fps_prawdz; if (-not $f -or -not $p) { return 0 }
    $q = $f / $p; if ($q -lt 1.3) { return 1 }; if ($q -lt 2.05) { return 2 }; if ($q -lt 3.1) { return 3 }; return 4
}
function Get-SesjePodobne($Sesje, [int]$Fg, [bool]$Dmz) {   # ten sam mnożnik; ten sam tryb, gdy jest go co najmniej 5
    $w = @($Sesje | Where-Object { $x = Get-FgSesji $_; $Fg -eq 0 -or $x -eq 0 -or $x -eq $Fg })
    $t = @($w | Where-Object { ([string]$_.gra -match 'DMZ') -eq $Dmz }); if ($t.Count -ge 5) { return $t }; return $w
}
function Get-NormaSesji([double]$Limit = 0) {
    $fgT = Get-FgTeraz; $dmz = $false; try { $dmz = ((Get-TrybGry) -eq 'dmz') } catch {}
    $pomin = $(if ($script:netCsv) { Split-Path $script:netCsv -Leaf } else { '' }); $kl = "$pomin|$Limit|$fgT|$dmz"
    if ($script:normaSesji.klucz -eq $kl) { return $script:normaSesji.w }
    $w = $null
    try {
        $h = @(Get-SesjePodobne @(Read-HistoriaSesji | Where-Object { [string]$_.plik_lacza -ne $pomin -and (ConvertTo-Liczba $_.minuty) -ge 20 -and $null -ne (ConvertTo-Liczba $_.fps_limit_proc) -and ($Limit -le 0 -or [Math]::Abs([double](ConvertTo-Liczba $_.fps_limit) - $Limit) -le 10) }) $fgT $dmz | Select-Object -Last 10)   # v61
        if ($h.Count -ge 5) {
            $mO = Get-Mediana @($h | ForEach-Object { ConvertTo-Liczba $_.opozn_sr })
            $w = [pscustomobject]@{ n = $h.Count; lim = [Math]::Round([double](Get-Mediana @($h | ForEach-Object { ConvertTo-Liczba $_.fps_limit_proc }))); lat = $(if ($null -ne $mO) { [Math]::Round([double]$mO, 1) } else { $null }) }
        }
    } catch {}
    $script:normaSesji = @{ klucz = $kl; w = $w }
    return $w
}
# Klatki: uwaga dopiero, gdy czas na limicie jest o ponad 15 pkt niższy niż zwykle (i niższy niż przy podobnych meczach); bez historii – poniżej 60%
function Get-StanKlatek($Ks, [switch]$NaZywo) {
    if (-not $Ks -or $null -eq $Ks.limPct -or [double]$Ks.limit -lt 30) { return 'ok' }
    if ($NaZywo -and ($null -eq $Ks.graMin -or [double]$Ks.graMin -lt 5)) { return 'ok' }   # początek sesji – za mało danych
    if ([double]$Ks.limPct -ge 85) { return 'ok' }
    $n = Get-NormaSesji ([double]$Ks.limit)
    if (-not $n) { if ([double]$Ks.limPct -lt 60) { return 'warn' }; return 'ok' }
    if ([double]$Ks.limPct -ge [double]$n.lim - 15) { return 'ok' }
    $tm = $(if ($script:trendPanel) { $script:trendPanel.tm } else { $null })
    if ($tm -and $null -ne $tm.limM -and $null -ne $tm.lim -and [double]$tm.limM -ge [double]$tm.lim - 15) { return 'ok' }
    return 'warn'
}
# Opóźnienie: uwaga od 2 ms powyżej normy, alarm od 8 ms; bez historii – dotychczasowe progi 26 / 35 ms
function Get-StanOpoznienia($Ms, [double]$Limit = 0) {
    if ($null -eq $Ms) { return 'ok' }
    $m = [double]$Ms; $n = Get-NormaSesji $Limit
    if ($n -and $null -ne $n.lat) { if ($m -le [double]$n.lat + 2) { return 'ok' }; if ($m -le [double]$n.lat + 8) { return 'warn' }; return 'crit' }
    if ($m -le 26) { return 'ok' }; if ($m -le 35) { return 'warn' }; return 'crit'
}
# Karta na 95–100% to problem tylko wtedy, gdy zabiera klatki (bez limitu klatek – jak dotąd od 20% czasu)
function Test-KartaHamuje($Gpu, $Ks) {
    if (-not $Gpu -or $Gpu.fullPct -lt 20) { return $false }
    if (-not $Ks -or $null -eq $Ks.limPct -or [double]$Ks.limit -lt 30) { return $true }
    return ([double]$Ks.limPct -lt 60 -or (Get-StanKlatek $Ks) -ne 'ok')
}
# v18: jedna ocena przycięć ≥50 ms – w meczach (gdy jest podział), inaczej w samej grze (generator), inaczej wszystkie okna (stary próg 6/h)
function Get-PrzycOcena($k) {
    if (-not $k) { return $null }
    if ($null -ne $k.p50wh) { return [pscustomobject]@{ n = $k.p50w; h = $k.p50wh; min = $k.wMin; gdzie = 'w walce'; warn = ($k.p50wh -ge 12) } }   # v46: najpierw sama walka
    if ($null -ne $k.p50m) { return [pscustomobject]@{ n = $k.p50m; h = $k.p50mh; min = $k.mMin; gdzie = 'w meczach'; warn = ($null -ne $k.p50mh -and $k.p50mh -ge 25) } }
    [pscustomobject]@{ n = $(if ($null -ne $k.p50g) { $k.p50g } else { $k.p50 }); h = $(if ($null -ne $k.p50gh) { $k.p50gh } else { $k.p50h })
        min = $(if ($null -ne $k.p50gh) { $k.graMin } else { [int][Math]::Round([double]$k.min) }); gdzie = $(if ($null -ne $k.p50g) { 'w grze' } else { '' })
        warn = $(if ($null -ne $k.p50gh) { $k.p50gh -ge 25 } else { $k.p50h -ge 6 }) }
}
# v13: PRIORYTET Marcina – stabilne 240 Hz + najniższe opóźnienie. Werdykt sesji względem poprzedniej sesji z pomiarem opóźnienia.
function Get-PoprzedniaSesja([string]$PominPlik) {
    try {
        $r = @(Read-HistoriaSesji | Where-Object { $_.opozn_sr -and ([string]$_.plik_lacza -ne $PominPlik) -and ((ConvertTo-Liczba $_.minuty) -ge 10) }) | Select-Object -Last 1   # v15: porównanie mecz z meczem (bez krótkich sesji z samym benchmarkiem)
        if (-not $r) { return $null }
        [pscustomobject]@{ lat = (ConvertTo-Liczba $r.opozn_sr); cel = (ConvertTo-Liczba $r.fps_limit_proc); limit = (ConvertTo-Liczba $r.fps_limit); data = "$($r.data) $($r.start)" }
    } catch { return $null }
}
function Get-WerdyktPriorytetow([string]$PlikLacza) {
    $k = Get-KlatkiSummary; if (-not $k) { return $null }
    $p = Get-PoprzedniaSesja $PlikLacza
    $okCel = ($k.limPct -ne $null -and (Get-StanKlatek $k) -eq 'ok')   # v59
    $dLat = if ($k.lat -ne $null -and $p -and $p.lat -ne $null) { [Math]::Round($k.lat - $p.lat, 1) } else { $null }
    $okLat = ((Get-StanOpoznienia $k.lat ([double]$k.limit)) -eq 'ok')   # v59
    [pscustomobject]@{
        cel = $(if ($k.limPct -ne $null) { "$(Get-EtykietaCelu $k.limit): $($k.limPct)% meczu" } else { $null })
        lat = $(if ($k.lat -ne $null) { "opóźn. $(Format-Ms $k.lat) ms" + $(if ($p -and $p.lat -ne $null) { " · poprz. $(Format-Ms $p.lat)" } else { '' }) } else { $null })
        latPoprz = $(if ($p) { $p.lat } else { $null }); dLat = $dLat
        stan = $(if ($okCel -and $okLat) { 'ok' } else { 'warn' })
        log = ('Priorytety: ' + $(if ($k.limPct -ne $null) { "$(Get-EtykietaCelu $k.limit) (cel $($k.limit)) przez $($k.limPct)% meczu" } else { 'cel klatek: brak limitu w grze' }) +
               $(if ($k.lat -ne $null) { " · opóźnienie PC $(Format-Ms $k.lat) ms" + $(if ($p -and $p.lat -ne $null) { " (poprzednio $(Format-Ms $p.lat) ms, $(if ($dLat -le 0) { '' } else { '+' })$(Format-Ms $dLat))" } else { '' }) } else { '' }) +
               $(if ($k.real -ne $null) { " · prawdziwe klatki $($k.real) fps" } else { '' }))
    }
}
# v11: „18,4” – liczba z przecinkiem do dziennika i panelu
function Format-Ms($v) { if ($v -eq $null) { return '' }; return ([string][Math]::Round([double]$v, 1)).Replace('.', ',') }
function Get-LiniaKlatek {
    $k = Get-KlatkiSummary; if (-not $k) { return $null }
    $oP = Get-PrzycOcena $k   # v18
    $przT = if ($oP.gdzie -eq 'w walce') { if ($null -ne $oP.h) { 'PRZYC. W WALCE {0}/H' -f (Format-Ms $oP.h) } else { 'PRZYC. W WALCE {0}' -f $oP.n } } elseif ($oP.gdzie -eq 'w meczach') { if ($null -ne $oP.h) { 'PRZYC. W MECZACH {0}/H' -f ([string][Math]::Round($oP.h)) } else { 'PRZYC. W MECZACH {0}' -f $oP.n } } elseif ($k.p50gh -ne $null) { 'PRZYC. W GRZE {0}/H' -f ([string][Math]::Round($k.p50gh)) } else { 'PRZYCIĘCIA {0}' -f $k.p50 }   # v16/v18
    @('KLATKI W MECZU', (('ŚR. {0} FPS · 1% LOW {1} · {2}' -f $k.fps, $k.low1, $przT) + $(if ($k.lat -ne $null) { ' · OPÓŹN. {0} MS' -f (Format-Ms $k.lat) } else { '' })), $(if ($oP.warn) { 'warn' } else { 'ok' }))
}
function Stop-Klatki {
    if (-not $script:klatki.wl) { return }
    try { [void](Read-Klatki $null) } catch {}
    try { $pm = Get-PresentMonExe; if ($pm) { Start-Process $pm.FullName -ArgumentList '--terminate_existing_session', '--session_name', 'CodTrybGry' -WindowStyle Hidden } } catch {}
    $script:klatki.wl = $false
    try { Remove-Item $klatkiFlaga -Force -ErrorAction SilentlyContinue } catch {}
}

# Procesor w tle: co ~60 s licznik „Process” (dane wydajności Windows – bez otwierania procesów, także gry)
$script:tlo = @{ kat = $null; prev = $null; prevT = [long]0; suma = @{}; n = 0; prevIo = $null; prevCzas = $null; skoki = @{}; wiersz = '' }   # v35: skoki (strażnik w trakcie gry); v38: wiersz do pliku łącza
$tloPomin = @('_Total', 'Idle') + $codProcNames   # v22: jedna lista procesów gry ($codProcNames)
# Procesy systemowe / pomiarowe – liczone, ale Doradca nie każe ich zamykać
$tloSystem = @('System', 'Registry', 'dwm', 'csrss', 'svchost', 'audiodg', 'MsMpEng', 'explorer', 'lsass', 'services', 'wininit', 'winlogon', 'smss', 'fontdrvhost',
               'Memory Compression', 'WmiPrvSE', 'SearchIndexer', 'powershell', 'conhost', 'PresentMon-2.6.0-x64', 'nvcontainer', 'NVDisplay.Container', 'Lenovo Legion Toolkit', 'SteelSeriesGG', 'SteelSeriesEngine', 'SteelSeriesSonar', 'steam', 'steamwebhelper', 'claude')
function Add-TloSample([bool]$WGrze) {
    try {
        if (-not $script:tlo.kat) { $script:tlo.kat = New-Object System.Diagnostics.PerformanceCounterCategory('Process') }
        $kc = $script:tlo.kat.ReadCategory(); $dane = $kc['% Processor Time']
        $teraz = @{}; $t = [long]0
        $ioT = @{}; try { foreach ($i in $kc['IO Data Bytes/sec'].Values) { $nm = $i.InstanceName -replace '#\d+$', ''; if ($tloPomin -contains $nm) { continue }; $ioT[$nm] = [double]$ioT[$nm] + [double]$i.RawValue } } catch {}
        $czasT = Get-Date
        foreach ($i in $dane.Values) {
            $nm = $i.InstanceName -replace '#\d+$', ''
            if ($tloPomin -contains $nm) { continue }
            $teraz[$nm] = [double]$teraz[$nm] + [double]$i.RawValue
            if (-not $t) { $t = [long]$i.Sample.TimeStamp100nSec }
        }
        $wiersz = [ordered]@{}   # v38: skoki z tej próbki – do pliku łącza (kolumna „tlo”)
        if ($WGrze -and $script:tlo.prev -and $t -gt $script:tlo.prevT) {
            $dt = [double]($t - $script:tlo.prevT); $ncpu = [Environment]::ProcessorCount
            foreach ($k in @($teraz.Keys)) {
                if (-not $script:tlo.prev.ContainsKey($k)) { continue }
                $dv = $teraz[$k] - $script:tlo.prev[$k]
                if ($dv -le 0) { continue }
                $pr = 100.0 * $dv / $dt / $ncpu
                if ($pr -le 100) { $script:tlo.suma[$k] = [double]$script:tlo.suma[$k] + $pr }
                if ($pr -ge 3 -and $pr -le 100 -and $k -notlike 'PresentMon*' -and $k -ne 'powershell' -and $k -ne 'conhost') {   # v35: skok procesora w tle
                    if (-not $script:tlo.skoki.ContainsKey($k)) { $script:tlo.skoki[$k] = @{ cpu = 0.0; nCpu = 0; io = 0.0; nIo = 0 } }
                    $s0 = $script:tlo.skoki[$k]; $s0.nCpu++; [void](Get-ProgramTla $k); if ($pr -gt $s0.cpu) { $s0.cpu = $pr }
                    $wiersz[$k] = ([string][Math]::Round($pr, 1)).Replace('.', ',') + '%'
                }
            }
            if ($script:tlo.prevIo -and $script:tlo.prevCzas) {   # v35: skoki dysku (≥ 15 MB/s)
                $dS = ($czasT - $script:tlo.prevCzas).TotalSeconds
                if ($dS -gt 1) { foreach ($k in @($ioT.Keys)) { if (-not $script:tlo.prevIo.ContainsKey($k) -or $k -like 'PresentMon*' -or $k -eq 'powershell') { continue }; $mb = ($ioT[$k] - $script:tlo.prevIo[$k]) / $dS / 1MB
                    if ($mb -ge 15 -and $mb -lt 20000) { if (-not $script:tlo.skoki.ContainsKey($k)) { $script:tlo.skoki[$k] = @{ cpu = 0.0; nCpu = 0; io = 0.0; nIo = 0 } }; $s0 = $script:tlo.skoki[$k]; $s0.nIo++; [void](Get-ProgramTla $k); if ($mb -gt $s0.io) { $s0.io = $mb }
                        $wiersz[$k] = $(if ($wiersz.Contains($k)) { [string]$wiersz[$k] + ' ' } else { '' }) + [string][int][Math]::Round($mb) + ' MB/s' } } }
            }
            $script:tlo.n++
            $script:tlo.wiersz = $(if ($wiersz.Count) { (@($wiersz.Keys) | ForEach-Object { ([string]$_ -replace '[;|\r\n]', ' ') + ' ' + $wiersz[$_] }) -join '|' } else { '' })   # v38
        }
        $script:tlo.prev = $teraz; $script:tlo.prevT = $t; $script:tlo.prevIo = $ioT; $script:tlo.prevCzas = $czasT
    } catch {}
}
# Najwięcej CPU w tle: średni % całego procesora (24 wątki = 100%) w trakcie meczu
function Get-TloTop([int]$Ile = 3, [switch]$BezSystemowych) {
    if ($script:tlo.n -lt 1) { return @() }
    $l = foreach ($k in $script:tlo.suma.Keys) {
        if ($BezSystemowych -and ($tloSystem -contains $k -or $k -like 'PresentMon*')) { continue }
        [pscustomobject]@{ nazwa = [string]$k; proc = [Math]::Round($script:tlo.suma[$k] / $script:tlo.n, 1) }
    }
    return ,@($l | Sort-Object proc -Descending | Select-Object -First $Ile)
}
# v35 (1.22.0): strażnik w trakcie gry – skoki procesora i dysku procesów w tle (próbka co ok. 20 s, licznik „Process” – bez otwierania procesów)
function Get-RadaPrzeszkody([string]$N) {
    switch -Regex ($N) {
        '^(MsMpEng|MpDefenderCoreService|NisSrv|MpCmdRun)$' { return 'skanowanie Microsoft Defender – Ustawienia → System: wykluczenia Defendera' }
        '^(TiWorker|TrustedInstaller|MoUsoCoreWorker|wuauclt|usocoreworker|UsoClient|WaaSMedicAgent|SIHClient)$' { return 'Windows Update – Ustawienia → System: sesja bez przeszkód' }
        '^(SearchIndexer|SearchProtocolHost|SearchFilterHost)$' { return 'indeksowanie Windows – Ustawienia → System: sesja bez przeszkód' }
        '^(CompatTelRunner|DeviceCensus|DiagTrack)$' { return 'telemetria Windows (zadanie zgodności) – zwykle raz na kilka dni' }
        '^(OneDrive|OneDrive\.Sync\.Service|FileCoAuth)$' { return 'OneDrive – tryb gry go zamyka; wrócił w trakcie gry' }
        '^(steam|steamwebhelper|steamservice)$' { return 'Steam – pobieranie lub aktualizacja w tle' }
        '^(svchost|System|Registry|dwm|csrss|audiodg|Memory Compression|explorer|lsass|services)$' { return 'proces systemu Windows' }
        '^(OfficeClickToRun|OfficeC2RClient|integrator)$' { return 'aktualizacja Microsoft Office w tle (usługa Windows bez okna – lista Programów w tle jej nie zamknie)' }   # v45
    }
    if ($N -match '(?i)(updat|setup|install)') { $pT = [string]$script:progTla[$N]; return ('aktualizacja' + $(if ($pT) { ' (' + $pT + ')' } else { ' programu' }) + ' w tle – kończy się sama; gdy wraca w każdej sesji, wyłącz jej autostart w tym programie') }   # v54
    try { $pp = @(Get-Process -Name $N -ErrorAction SilentlyContinue); if ($pp.Count -and -not @($pp | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }).Count) { return 'proces bez okna (usługa lub program w tle) – lista Programów w tle zamyka tylko programy z oknem' } } catch {}   # v45
    return 'można dodać do Programów w tle (zamykane na czas gry)'
}
function Get-TloSkoki([int]$Ile = 4) {   # procesy w tle, które w trakcie gry miały skoki (≥ 3% całego procesora albo ≥ 15 MB/s dysku)
    if (-not $script:tlo.skoki -or -not $script:tlo.skoki.Count) { return @() }
    $l = foreach ($k in $script:tlo.skoki.Keys) { $x = $script:tlo.skoki[$k]; [pscustomobject]@{ nazwa = [string]$k; cpu = [Math]::Round($x.cpu, 1); nCpu = [int]$x.nCpu; io = [Math]::Round($x.io, 0); nIo = [int]$x.nIo; razem = [int]$x.nCpu + [int]$x.nIo } }
    return ,@($l | Sort-Object razem, cpu -Descending | Select-Object -First $Ile)
}
function Format-TloSkoki($Lista) {
    (@($Lista) | ForEach-Object { $c = @(); if ($_.nCpu) { $c += ('{0}% ×{1}' -f ([string]$_.cpu).Replace('.', ','), $_.nCpu) }; if ($_.nIo) { $c += ('{0} MB/s ×{1}' -f $_.io, $_.nIo) }; $pN = [string]$script:progTla[[string]$_.nazwa]; $_.nazwa + $(if ($pN) { ' [' + $pN + ']' } else { '' }) + ' ' + ($c -join ', ') }) -join ' · '   # v54: czyj to program
}

# v35 (1.22.0): pomocnik systemowy – zmiany w Windows na czas gry i na stałe (z cofaniem) z jedną zgodą administratora.
# Pomocnik_COD.ps1 kopiowany do Program Files\COD Godmode (zapis tylko dla administratora) + zadanie w Harmonogramie
# „\COD Godmode\COD Godmode - pomocnik” (najwyższe uprawnienia, tylko na żądanie). Program zostawia prośbę (plik JSON z nazwą akcji
# z zamkniętej listy) w %LOCALAPPDATA%\COD_Godmode\pomocnik i uruchamia zadanie (schtasks /Run) – bez okna zgody przy każdej grze.
$script:PomocnikZadanie = '\COD Godmode\COD Godmode - pomocnik'
$script:PomocnikKatalog = Join-Path $env:ProgramFiles 'COD Godmode'
$script:PomocnikWymiana = Join-Path $env:LOCALAPPDATA 'COD_Godmode\pomocnik'
function Get-PomocnikStan {   # $null = pomocnik nie jest włączony
    $p = Join-Path $script:PomocnikKatalog 'pomocnik_stan.json'
    if (-not (Test-Path $p)) { return $null }
    try { return ([IO.File]::ReadAllText($p) | ConvertFrom-Json) } catch { return $null }
}
function Get-PomocnikWersjaZrodla {   # wersja Pomocnik_COD.ps1 w folderze programu (do porównania z zainstalowaną)
    try { $t = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Pomocnik_COD.ps1')); if ($t -match '(?m)^\$wersjaPomocnika\s*=\s*(\d+)') { return [int]$matches[1] } } catch {}
    return 0
}
function Invoke-Pomocnik([string]$Akcja, [hashtable]$Opcje = @{}) {   # prośba do pomocnika (bez czekania); wynik: pomocnik_wynik_<id>.json
    if (-not (Get-PomocnikStan)) { return $null }
    $id = (Get-Date).ToString('yyyyMMddHHmmssfff') + '_' + [guid]::NewGuid().ToString('N').Substring(0, 6)
    try {
        New-Item -ItemType Directory -Force -Path $script:PomocnikWymiana | Out-Null
        [IO.File]::WriteAllText((Join-Path $script:PomocnikWymiana ('pomocnik_zadanie_' + $id + '.json')), ([ordered]@{ id = $id; akcja = $Akcja; opcje = $Opcje; czas = (Get-Date).ToString('s') } | ConvertTo-Json -Depth 4), $statUtf8)
    } catch { Stat-Log ('Pomocnik: nie mogę zapisać prośby – ' + $_.Exception.Message); return $null }
    $o = ''; try { $o = (& schtasks.exe /Run /TN $script:PomocnikZadanie 2>&1 | Out-String).Trim() } catch { $o = $_.Exception.Message }
    if ($LASTEXITCODE -ne 0) { Stat-Log ('Pomocnik: zadanie się nie uruchomiło (' + $Akcja + ') – ' + $o); return $null }
    return $id
}
function Get-PomocnikWyniki {   # odpowiedzi pomocnika (odczyt i usunięcie plików)
    $w = @()
    try {
        foreach ($f in @(Get-ChildItem $script:PomocnikWymiana -Filter 'pomocnik_wynik_*.json' -ErrorAction SilentlyContinue | Sort-Object Name)) {
            try { $w += ([IO.File]::ReadAllText($f.FullName) | ConvertFrom-Json) } catch {}
            try { Remove-Item $f.FullName -Force } catch {}
        }
    } catch {}
    return $w
}
function Start-PomocnikSesja {   # tryb gry, start: wstrzymanie Windows Update / indeksowania, Wi-Fi przy kablu (wg Ustawień)
    try { $u = Get-UstawieniaTrybu; $o = @{ wu = [bool]$u.sysSesja; indeks = [bool]$u.sysSesja; wifi = [bool]$u.sysWifi; diag = [bool]$u.sysSesja; tlo = [bool]$u.optTlo; tloE = [bool]($u.optTlo -and $u.optTloE) } } catch { return $null }   # v39: diag – pomocnik v3 (starszy pomija); v43: tlo / tloE – pomocnik v5
    if (-not ($o.wu -or $o.wifi)) { return $null }
    $ps = Get-PomocnikStan; if ($ps -and [int]$ps.wersja -lt 2) { Stat-Log 'Pomocnik systemowy: wersja 1 nie cofała zmian po grze – zmiany na czas gry pominięte; zaktualizuj pomocnika: Ustawienia → System'; return $null }   # v37
    return (Invoke-Pomocnik 'sesja-start' $o)
}
function Stop-PomocnikSesja { return (Invoke-Pomocnik 'sesja-koniec' @{}) }
function Reset-PomocnikSesja([int]$Sek = 12) {   # v57: zmiany pomocnika zostały po sesji przerwanej wyłączeniem komputera – najpierw cofnięcie, inaczej nowy start byłby pominięty
    $ps = Get-PomocnikStan; if (-not $ps -or -not $ps.sesja -or -not $ps.sesja.aktywna) { return $false }
    if (-not (Stop-PomocnikSesja)) { return $false }
    for ($i = 0; $i -lt $Sek * 2; $i++) { Start-Sleep -Milliseconds 500; $ps = Get-PomocnikStan; if ($ps -and -not ($ps.sesja -and $ps.sesja.aktywna)) { Start-Sleep -Milliseconds 700; return $true } }
    return $false
}
# v39 (1.25.0): proces System w sesji – podsumowanie diagnostyki pomocnika v3 (sterowniki, w których startują wątki zajmujące procesor)
function Get-SystemSterowniki([datetime]$Od) {   # wiersz sesji, która trwała jeszcze po $Od (start gry); $null = brak
    try {
        $p = Join-Path $script:PomocnikKatalog 'system_sterowniki.csv'; if (-not (Test-Path $p)) { return $null }
        $w = @(Import-Csv $p -Delimiter ';' -Encoding UTF8 | Where-Object { $_.data -and $_.koniec })
        for ($i = $w.Count - 1; $i -ge 0 -and $i -ge $w.Count - 5; $i--) {
            $r = $w[$i]; $k = [datetime]::ParseExact($r.data + ' ' + $r.koniec, 'yyyy-MM-dd HH:mm', $null); if ($k -lt [datetime]::ParseExact($r.data + ' ' + $r.start, 'yyyy-MM-dd HH:mm', $null)) { $k = $k.AddDays(1) }   # po północy
            if ($k -ge $Od.AddMinutes(-1)) { return $r }
        }
    } catch {}
    return $null
}
$script:SterownikiOpisy = @{ 'ntoskrnl.exe' = 'jądro Windows'; 'dxgmms2.sys' = 'planista DirectX'; 'dxgkrnl.sys' = 'jądro grafiki DirectX'; 'nvlddmkm.sys' = 'sterownik NVIDIA'; 'Randgrid.sys' = 'antycheat gry'; 'RTCore64.sys' = 'MSI Afterburner'; 'WdFilter.sys' = 'Microsoft Defender'; 'tcpip.sys' = 'sieć'; 'ndis.sys' = 'sieć' }   # v40
function Format-SystemSterowniki($R) {
    if (-not $R) { return '' }
    $ch = $(if ($R.PSObject.Properties['chwil_30proc']) { $(if ([string]$R.chwil_30proc) { ', chwil ≥30% rdzenia: ' + $R.chwil_30proc } else { '' }) } elseif ($R.PSObject.Properties['chwil_450ms']) { ', chwil ≥450 ms/3 s: ' + $R.chwil_450ms } else { '' })   # v40: kolumna pomocnika v4 (v3: chwil_450ms)
    $mod = ''
    if ([string]$R.adresy -eq 'tak' -and $R.moduly) { $mod = ' · ' + ((([string]$R.moduly) -split '\|' | ForEach-Object { $n = ($_ -split ' ')[0]; $_ + $(if ($script:SterownikiOpisy[$n]) { ' (' + $script:SterownikiOpisy[$n] + ')' } else { '' }) }) -join ', ') }
    elseif ([string]$R.adresy -ne 'tak') { $mod = ' · bez nazw sterowników (brak uprawnień)' }
    return ('śr. ' + $R.rdzen_proc + '% jednego rdzenia' + $ch + $mod)
}
# v36 (1.23.0): optymalizacja na czas gry (bez uprawnień administratora). Zwraca, co przestawiono – do pliku stanu, żeby po grze
# (albo po awarii – Strażnik) wrócić do poprzednich ustawień. Przywraca tylko, jeśli w międzyczasie nikt nie zmienił trybu ręcznie.
function Start-OptymalizacjaGry {
    $st = [ordered]@{}; $u = $null; try { $u = Get-UstawieniaTrybu } catch {}
    if (-not $u) { return $st }
    if ($u.optLegion -and (Test-LegionToolkit)) {   # najpierw Legion (Legion Toolkit potrafi sam zmienić tryb zasilania Windows razem z trybem Legion)
        $pop = Get-LegionTryb
        if ($pop -and $pop -ne 'godmode') { if (Set-LegionTryb 'godmode') { $st.legion = $pop; Stat-Log ('Optymalizacja: Legion ' + $pop + ' -> tryb własny') } }
        elseif ($pop) { $st.legionBylo = $true }
    }
    if ($u.optZasilanie) {
        $pop = Get-TrybZasilaniaWindows
        if ($pop -and $pop -ne $script:ZasilanieNajlepsza) { if (Set-TrybZasilaniaWindows $script:ZasilanieNajlepsza) { $st.zasilanie = $pop; Stat-Log ('Optymalizacja: zasilanie Windows ' + (Get-NazwaZasilania $pop) + ' -> Najlepsza wydajność') } else { Stat-Log 'Optymalizacja: nie udało się przełączyć zasilania Windows' } }
        elseif ($pop) { $st.zasilanieBylo = $true }
    }
    return $st
}
function Stop-OptymalizacjaGry($St) {
    if (-not $St) { return }
    $z = [string]$St.zasilanie; $l = [string]$St.legion
    if ($l) { try { if ((Get-LegionTryb) -eq 'godmode' -and (Set-LegionTryb $l)) { Stat-Log ('Optymalizacja: Legion z powrotem ' + $l) } } catch {} }
    if ($z) { try { if ((Get-TrybZasilaniaWindows) -eq $script:ZasilanieNajlepsza -and (Set-TrybZasilaniaWindows $z)) { Stat-Log ('Optymalizacja: zasilanie Windows z powrotem ' + (Get-NazwaZasilania $z)) } } catch {} }
}
# v41 (1.26.0): programy w tle w trybie wydajności Windows (EcoQoS + priorytet „poniżej normalnego”) na czas gry – procesor Intel
# z rdzeniami P i E wykonuje je na rdzeniach oszczędnych, rdzenie wydajne zostają dla gry. Tylko procesy tego użytkownika z listy
# (nic nie jest zamykane, gry nie otwieramy); po grze (albo po awarii – Strażnik) wraca: system sam decyduje, priorytet sprzed gry.
$script:TloOszczedneNazwy = @('steamwebhelper', 'SteelSeriesGG', 'SteelSeriesGGEZ', 'SteelSeriesGGClient', 'SteelSeriesEngine', 'SteelSeriesPrism', 'MSIAfterburner',
    'Lenovo Legion Toolkit', 'LenovoLegionToolkit', 'iCloudHome', 'iCloudServices', 'iCloudDrive', 'iCloudPhotos', 'iCloudChrome', 'msedgewebview2', 'wallpaper64', 'wallpaper32',
    'now-playing', 'SearchHost', 'Widgets', 'WidgetService', 'PhoneExperienceHost', 'TranslucentTB', 'Rainmeter', 'GoogleDriveFS')
$script:TloOszczedneSciezka = Join-Path $PSScriptRoot 'tlo_oszczedne.json'   # lista na czas gry – dla Strażnika po awarii
$oszczedneSrc = @'
using System; using System.Runtime.InteropServices;
namespace CodGm {
public static class Oszczedne {
    [StructLayout(LayoutKind.Sequential)] struct Stan { public uint Wersja; public uint Maska; public uint Wartosc; }
    [DllImport("kernel32.dll", SetLastError = true)] static extern IntPtr OpenProcess(uint dostep, bool dziedzicz, uint pid);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetProcessInformation(IntPtr h, int klasa, ref Stan s, uint rozmiar);
    [DllImport("kernel32.dll", SetLastError = true)] static extern uint GetPriorityClass(IntPtr h);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetPriorityClass(IntPtr h, uint p);
    const uint Dostep = 0x0200 | 0x1000;   // PROCESS_SET_INFORMATION | PROCESS_QUERY_LIMITED_INFORMATION
    // tryb wydajności: EcoQoS (ProcessPowerThrottling, EXECUTION_SPEED) + BELOW_NORMAL, gdy był NORMAL; zwraca poprzedni priorytet (0 = nie udało się)
    public static uint Wlacz(uint pid) {
        IntPtr h = OpenProcess(Dostep, false, pid); if (h == IntPtr.Zero) return 0;
        try {
            uint pop = GetPriorityClass(h); if (pop == 0) return 0;
            Stan s = new Stan { Wersja = 1, Maska = 1, Wartosc = 1 };
            if (!SetProcessInformation(h, 4, ref s, (uint)Marshal.SizeOf(typeof(Stan)))) return 0;
            if (pop == 0x20) SetPriorityClass(h, 0x4000);
            return pop;
        } finally { CloseHandle(h); }
    }
    // powrót: EcoQoS decyduje system (maska 0), priorytet sprzed gry – tylko gdy nadal jest nasz BELOW_NORMAL
    public static bool Wylacz(uint pid, uint pop) {
        IntPtr h = OpenProcess(Dostep, false, pid); if (h == IntPtr.Zero) return false;
        try {
            Stan s = new Stan { Wersja = 1, Maska = 0, Wartosc = 0 };
            bool ok = SetProcessInformation(h, 4, ref s, (uint)Marshal.SizeOf(typeof(Stan)));
            if (pop != 0 && pop != 0x4000 && GetPriorityClass(h) == 0x4000) SetPriorityClass(h, pop);
            return ok;
        } finally { CloseHandle(h); }
    }
    // v43: zestawy procesorów (CPU sets) – rdzenie oszczędne = najniższa klasa wydajności (EfficiencyClass), tylko procesor hybrydowy
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool GetSystemCpuSetInformation(IntPtr info, uint len, out uint ret, IntPtr proc, uint flags);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetProcessDefaultCpuSets(IntPtr h, uint[] ids, uint n);
    public static uint[] RdzenieE() {
        uint len; GetSystemCpuSetInformation(IntPtr.Zero, 0, out len, IntPtr.Zero, 0); if (len == 0) return new uint[0];
        IntPtr buf = Marshal.AllocHGlobal((int)len);
        try {
            if (!GetSystemCpuSetInformation(buf, len, out len, IntPtr.Zero, 0)) return new uint[0];
            System.Collections.Generic.List<uint> ids = new System.Collections.Generic.List<uint>(); System.Collections.Generic.List<byte> kl = new System.Collections.Generic.List<byte>();
            int off = 0;
            while (off + 20 <= (int)len) {
                int rozm = Marshal.ReadInt32(buf, off); if (rozm <= 0) break;
                if (Marshal.ReadInt32(buf, off + 4) == 0) { ids.Add((uint)Marshal.ReadInt32(buf, off + 8)); kl.Add(Marshal.ReadByte(buf, off + 18)); }
                off += rozm;
            }
            if (kl.Count == 0) return new uint[0];
            byte mn = 255, mx = 0; foreach (byte b in kl) { if (b < mn) mn = b; if (b > mx) mx = b; }
            if (mn == mx) return new uint[0];   // bez rdzeni P i E
            System.Collections.Generic.List<uint> w = new System.Collections.Generic.List<uint>();
            for (int i = 0; i < ids.Count; i++) if (kl[i] == mn) w.Add(ids[i]);
            return w.ToArray();
        } finally { Marshal.FreeHGlobal(buf); }
    }
    public static bool Przypnij(uint pid, uint[] ids) {   // null / pusta tablica = zwolnienie (system decyduje)
        IntPtr h = OpenProcess(0x2000 | 0x1000, false, pid); if (h == IntPtr.Zero) return false;   // PROCESS_SET_LIMITED_INFORMATION | QUERY_LIMITED
        try { return (ids != null && ids.Length > 0) ? SetProcessDefaultCpuSets(h, ids, (uint)ids.Length) : SetProcessDefaultCpuSets(h, null, 0); } finally { CloseHandle(h); }
    }
}
}
'@
function Get-TloWpisy($L) {   # v42: płaska lista wpisów { pid, start, nazwa, pop } – także z list zagnieżdżonych przez 1.26.0
    foreach ($x in @($L)) {
        if ($null -eq $x) { continue }
        if ($x.PSObject.Properties['pid']) { $x }
        elseif ($x -is [System.Collections.IEnumerable] -and $x -isnot [string]) { Get-TloWpisy $x }
    }
}
function Start-TloOszczedne($Jest, [string[]]$Nazwy, [switch]$Przypnij) {   # $Jest – lista z wcześniejszego wywołania (dopisuje tylko nowe procesy); zwraca całą listę (płaską); v43: -Przypnij – rdzenie oszczędne (CPU sets)
    $lista = New-Object System.Collections.Generic.List[object]; foreach ($x in @(Get-TloWpisy $Jest)) { if ($x.pid) { $lista.Add($x) } }
    if (-not (Initialize-Migawka)) { return $lista.ToArray() }
    if (-not ('CodGm.Oszczedne' -as [type])) { if (-not (Add-TypeCache 'CodGm.Oszczedne' $oszczedneSrc)) { return $lista.ToArray() } }
    $znane = @{}; foreach ($x in $lista) { $znane[[string]$x.pid + '|' + [string]$x.start] = $true }
    $rdzE = $null; if ($Przypnij) { try { $rdzE = [CodGm.Oszczedne]::RdzenieE(); if (-not $rdzE -or $rdzE.Length -eq 0) { $rdzE = $null } } catch { $rdzE = $null } }   # v43
    foreach ($p in [CodGm.Procesy]::Lista([string[]]$(if ($Nazwy) { $Nazwy } else { $script:TloOszczedneNazwy }))) {
        $k = [string]$p.Id + '|' + [string]$p.Start.Ticks; if ($znane[$k]) { continue }
        $pop = 0; try { $pop = [CodGm.Oszczedne]::Wlacz([uint32]$p.Id) } catch {}
        $e = $false; if ($pop -and $rdzE) { try { $e = [CodGm.Oszczedne]::Przypnij([uint32]$p.Id, [uint32[]]$rdzE) } catch { $e = $false } }   # v43
        if ($pop) { $lista.Add([pscustomobject]@{ pid = [int]$p.Id; start = [string]$p.Start.Ticks; nazwa = ($p.Nazwa -replace '\.exe$', ''); pop = [int]$pop; e = [bool]$e }) }
        $znane[$k] = $true
    }
    try { [IO.File]::WriteAllText($script:TloOszczedneSciezka, (ConvertTo-Json @($lista.ToArray()) -Depth 3), $statUtf8) } catch {}
    return $lista.ToArray()   # v42: bez dodatkowej tablicy (wywołujący i tak bierze @(...))
}
function Start-WlasneOszczedne([int[]]$Pidy, [int[]]$Pomin) {   # v48: własne procesy trybu gry tylko na rdzeniach oszczędnych (CPU sets); zwraca przypięte PID-y
    $wyn = New-Object System.Collections.Generic.List[int]
    if (-not (('CodGm.Oszczedne' -as [type]) -or (Add-TypeCache 'CodGm.Oszczedne' $oszczedneSrc))) { return $wyn.ToArray() }
    $rdzE = $null; try { $rdzE = [CodGm.Oszczedne]::RdzenieE() } catch {}; if (-not $rdzE -or $rdzE.Length -eq 0) { return $wyn.ToArray() }
    foreach ($p in @($Pidy | Where-Object { $_ -gt 0 } | Select-Object -Unique)) { if (@($Pomin) -contains $p) { continue }; try { if ([CodGm.Oszczedne]::Przypnij([uint32]$p, [uint32[]]$rdzE)) { $wyn.Add([int]$p) } } catch {} }
    return $wyn.ToArray()
}
function Stop-WlasneOszczedne([int[]]$Pidy) {   # v48: zwolnienie (system decyduje); zwraca liczbę zwolnionych
    $n = 0; if (-not ('CodGm.Oszczedne' -as [type])) { return 0 }
    foreach ($p in @($Pidy | Where-Object { $_ -gt 0 } | Select-Object -Unique)) { try { if ([CodGm.Oszczedne]::Przypnij([uint32]$p, $null)) { $n++ } } catch {} }
    return $n
}
function Stop-TloOszczedne($Lista) {   # zwraca liczbę przywróconych (proces o tym samym PID i czasie startu)
    $n = 0; $wp = @(Get-TloWpisy $Lista)   # v42
    if (-not $wp.Count) { try { Remove-Item $script:TloOszczedneSciezka -Force -ErrorAction SilentlyContinue } catch {}; return 0 }
    if ((Initialize-Migawka) -and (('CodGm.Oszczedne' -as [type]) -or (Add-TypeCache 'CodGm.Oszczedne' $oszczedneSrc))) {
        $zyja = @{}; foreach ($p in [CodGm.Procesy]::Wszystkie()) { $zyja[[string]$p.Id + '|' + [string]$p.Start.Ticks] = $true }
        foreach ($x in $wp) { if ($zyja[[string]$x.pid + '|' + [string]$x.start]) { try { if ($x.PSObject.Properties['e'] -and $x.e) { [void][CodGm.Oszczedne]::Przypnij([uint32]$x.pid, $null) }; if ([CodGm.Oszczedne]::Wylacz([uint32]$x.pid, [uint32]$x.pop)) { $n++ } } catch {} } }   # v43: zwolnienie rdzeni
    }
    try { Remove-Item $script:TloOszczedneSciezka -Force -ErrorAction SilentlyContinue } catch {}
    return $n
}
function Format-TloOszczedne($Lista) {   # „SteelSeriesEngine, steamwebhelper ×6, …” (nazwy z liczbą procesów)
    $g = @{}; foreach ($x in @(Get-TloWpisy $Lista)) { if ($x.nazwa) { $g[[string]$x.nazwa] = [int]$g[[string]$x.nazwa] + 1 } }
    return ((@($g.Keys) | Sort-Object | ForEach-Object { $_ + $(if ($g[$_] -gt 1) { ' ×' + $g[$_] } else { '' }) }) -join ', ')
}
# v41 (1.26.0): skan startowy gry – w pierwszych minutach proces System zajmuje cały rdzeń (najpewniej antycheat sprawdzający system;
# sesje 10.12: 4–5 min, przycięcia ok. 3× częstsze). Wykrycie: ≥60% rdzenia łącznie przez 30 s; koniec: <35% przez 10 s.
# Bez skoku w ciągu 10 min od startu gry – koniec szukania. Stan: od (pierwsza wysoka próbka), wys, nis (s), wykryty, wynik.
function Step-SkanStartowy($S, [double]$Proc, [double]$Dt, [datetime]$Teraz) {   # zwraca 'gotowe' (jeden raz), 'brak' (koniec szukania) albo ''
    if ($S.wynik) { return '' }
    if (-not $S.poczatek) { $S.poczatek = $Teraz }
    if ($Proc -ge 60) { if (-not $S.od) { $S.od = $Teraz }; $S.wys += $Dt; $S.nis = 0; if ($S.wys -ge 30) { $S.wykryty = $true } }
    elseif ($S.wykryty -and $Proc -lt 35) { $S.nis += $Dt; if ($S.nis -ge 10) { $S.wynik = 'gotowe'; $S.koniec = $Teraz; return 'gotowe' } }
    else { $S.nis = 0 }
    if (-not $S.wykryty -and ($Teraz - $S.poczatek).TotalMinutes -ge 10) { $S.wynik = 'brak'; return 'brak' }
    return ''
}
function Get-OptymalizacjaOpis {   # do Ustawień / Gotowości: co tryb gry przestawi przy starcie
    $u = $null; try { $u = Get-UstawieniaTrybu } catch {}
    $o = New-Object System.Collections.Generic.List[string]
    if ($u -and $u.optLegion) { if (Test-LegionToolkit) { $t = Get-LegionTryb; $o.Add('Legion: ' + $(if ($t -eq 'godmode') { 'już tryb własny' } elseif ($t) { $t + ' → tryb własny' } else { 'tryb własny (Legion Toolkit nie odpowiada)' })) } else { $o.Add('Legion Toolkit nie jest zainstalowany') } }
    if ($u -and $u.optZasilanie) { $g = Get-TrybZasilaniaWindows; $o.Add('zasilanie Windows: ' + $(if ($g -eq $script:ZasilanieNajlepsza) { 'już Najlepsza wydajność' } elseif ($g) { (Get-NazwaZasilania $g) + ' → Najlepsza wydajność' } else { 'Najlepsza wydajność' })) }
    return ($o -join ' · ')
}
function Format-Tlo($Lista) { (@($Lista) | ForEach-Object { '{0} {1}%' -f $_.nazwa, ([string]$_.proc).Replace('.', ',') }) -join ' · ' }

# Tryby gry widziane w sesji (do historii)
function Get-GraNazwa([string]$p) {
    # v55: wybrany tryb (Ustawienia → Ogólne) zamiast ogólnego „MP / WARZONE”; stare wpisy podmienia warstwa wyświetlania
    $tn = $script:TrTrybNazwa; $tg = Get-TrybGry; if ($p -eq 'sp26-cod' -and $tn -and $tg) { return 'MW4 · ' + $tn[$tg] }
    # sp26-cod = gra MW4 (MP / Warzone – w obu meczach Warzone 6.11 działał ten proces); cod = COD HQ (menu / launcher)
    switch ($p) { 'sp26-cod' { 'MW4 · MP / WARZONE' } 'cod25-cod' { 'BLACK OPS 7' } 'cod24-cod' { 'BLACK OPS 6' } 'cod' { 'COD HQ' } default { '' } }
}
$script:graTryby = New-Object System.Collections.Generic.List[string]
function Note-GraTryb {
    try {
        $g = Get-Process -Name $codProcNames -ErrorAction SilentlyContinue | Sort-Object { if ($_.ProcessName -eq 'cod') { 1 } else { 0 } } | Select-Object -First 1
        if ($g) {
            $n = Get-GraNazwa $g.ProcessName
            if ($n -and -not $script:graTryby.Contains($n)) { $script:graTryby.Add($n) }
            if ($script:graTryby.Count -gt 1) { [void]$script:graTryby.Remove('COD HQ') }   # samo menu HQ liczy się tylko, gdy nic innego nie działało
        }
    } catch {}
}
function Test-GameForeground {
    try {
        $fpid = [uint32]0
        [void][HudNative]::GetWindowThreadProcessId([HudNative]::GetForegroundWindow(), [ref]$fpid)
        $fp = Get-Process -Id $fpid -ErrorAction SilentlyContinue
        return [bool]($fp -and $codProcNames -contains $fp.ProcessName)
    } catch { return $true }
}

# =====================================================================================================
# 2. Historia sesji (historia_sesji.csv – jeden wiersz na sesję, czytelny w Excelu)
# =====================================================================================================
$histCols = @('data','start','koniec','minuty','gra','wynik','ping_sr','ping_maks','antena_sr','przerwy','przerwy_s','skoki',
              'gpu_sr_c','gpu_maks_c','gpu_sr_w','gpu_maks_w','gpu_sr_mhz','limit_mocy_proc','limit_temp_proc','benchmark','plik_lacza',
              'gpu_obc_proc','gpu_pelne_proc','cpu_sr_proc','cpu_rdzen_proc','cpu_rdzen90_proc','cpu_p_mhz',
              'fps_sr','fps_low1','fps_low01','przyc25','przyc50','fps_limit','fps_limit_proc','cpu_tlo','opozn_sr','opozn_99','fps_prawdz',
              'przyc50_gra','gra_min','cpu_praca_mhz','cpu_limit_proc','przyc50_mecze','mecze_min','tlo_skoki','przyc50_walka','walka_min')   # v35: tlo_skoki; v46: przycięcia w walce   # v16/v18: na końcu – stary plik dostaje tylko nowy nagłówek

# v27: historia awarii gry – moment: mecz (w trakcie meczu) | wyjscie (po meczu, menu, wyjście z gry)
$histAwariiPath = Join-Path $PSScriptRoot 'historia_awarii.csv'
$histAwariiCols = @('data', 'czas', 'moment', 'app', 'modul', 'kod', 'sterownik', 'gra', 'plik_lacza', 'sygnatura', 'winny', 'mapa', 'sek', 'kompilacja', 'raport')   # v55: + dane z raportu awarii gry
function Add-HistoriaAwarii([hashtable]$R) {
    try { if (@(Read-Awarie | Where-Object { $_.raport -and [Math]::Abs(($_.t - [datetime]::ParseExact("$($R.data) $($R.czas)", 'yyyy-MM-dd HH:mm:ss', $statIc)).TotalSeconds) -le 180 }).Count) { return } } catch {}   # v55: ta sama awaria już z raportu gry
    try { Write-CsvRow $histAwariiPath $histAwariiCols $R } catch { Stat-Log ('Historia awarii: ' + $_.Exception.Message) } }
function Get-AwarieOstatnie([int]$Dni = 7, [string]$Moment = 'mecz') {
    if (-not (Test-Path $histAwariiPath)) { return 0 }
    $od = (Get-Date).Date.AddDays(-$Dni + 1).ToString('yyyy-MM-dd')
    try { return @(Import-Csv $histAwariiPath -Delimiter ';' -Encoding UTF8 | Where-Object { $_.moment -eq $Moment -and [string]$_.data -ge $od }).Count } catch { return 0 }
}
function Add-HistoriaSesji([hashtable]$R) {
    try { Write-CsvRow $histSesjiPath $histCols $R } catch { Stat-Log ('Historia sesji: ' + $_.Exception.Message) }
}
function Read-HistoriaSesji {
    if (-not (Test-Path $histSesjiPath)) { return @() }
    try { return @(Import-Csv $histSesjiPath -Delimiter ';' -Encoding UTF8) } catch { return @() }
}

# v55 (23.12.2026, 1.33.0): AWARIE Z RAPORTÓW GRY – część awarii gra obsługuje sama (bez wpisu w dzienniku Windows), więc wcześniej ich nie
# było widać. Gra zapisuje je w %LOCALAPPDATA%\Activision\Call of Duty\crash_reports\*.zip; czytamy tylko info.json i tylko pola techniczne
# (bez identyfikatorów konta), nigdy w trakcie gry. Ta sama sygnatura = to samo miejsce w kodzie gry.
$script:raportyGryKat = Join-Path $env:LOCALAPPDATA 'Activision\Call of Duty\crash_reports'
function Read-Awarie {   # wiersze historii awarii z datą jako [datetime] (.t)
    if (-not (Test-Path $histAwariiPath)) { return @() }
    try { return @(Import-Csv $histAwariiPath -Delimiter ';' -Encoding UTF8 | ForEach-Object { try { $_ | Add-Member -NotePropertyName t -NotePropertyValue ([datetime]::ParseExact("$($_.data) $($_.czas)", 'yyyy-MM-dd HH:mm:ss', $statIc)) -PassThru } catch {} }) } catch { return @() }
}
function Get-WinnyAwarii([string]$Modul, [string]$Kod, [string]$Gfx) {   # gra | sterownik | program | '' (nie wiadomo)
    if ($Gfx -match '(?i)DEVICE_(REMOVED|HUNG|RESET)|DRIVER_INTERNAL|TDR') { return 'sterownik' }
    if ($Modul -match '(?i)^(nv|ati|amd|igd|igx|dxgkrnl)') { return 'sterownik' }
    if ($Modul -match '(?i)^((sp|cod)?\d*-?cod|cod\d*|ntdll|kernelbase|ucrtbase)(\.(exe|dll))?$') { return 'gra' }
    if ($Modul -match '(?i)\.dll$' -and $Modul -notmatch '(?i)^(d3d|dxgi|kernel|user32|msvc|vcruntime|win|combase)') { return 'program' }
    return ''
}
function Read-RaportAwarii([string]$Plik) {
    $fs = $null; $zip = $null
    try {
        if (-not ('System.IO.Compression.ZipArchive' -as [type])) { Add-Type -AssemblyName System.IO.Compression }
        $fs = New-Object System.IO.FileStream($Plik, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        $zip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Read)
        $we = $zip.GetEntry('info.json'); if (-not $we -or $we.Length -gt 4MB) { return $null }
        $sr = New-Object IO.StreamReader($we.Open(), [Text.Encoding]::UTF8); try { $j = $sr.ReadToEnd() | ConvertFrom-Json } finally { $sr.Dispose() }
        $t = (Get-Item $Plik).LastWriteTime
        if ([string]$j.crash_time -match '(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)') { $t = [datetime]::SpecifyKind([datetime]::ParseExact($matches[1], 'yyyy-MM-dd HH:mm:ss', $statIc), 'Utc').ToLocalTime() }
        $gfx = ([string]$j.gfx_error_desc + ' ' + [string]$j.gfx_error_removed_desc).Trim(); $mod = [string]$j.crashed_module_file; $kod = ([string]$j.exception_code) -replace '^0x', ''
        $m = $(if ($j.is_bootcrash -eq $true) { 'start' } elseif ([string]$j.map -and [string]$j.map -notlike '<*' -and [string]$j.map -notlike '*frontend*' -and [double]$j.gametime_sec -gt 0) { 'mecz' } else { 'menu' })
        return @{ t = $t; moment = $m; modul = $mod; kod = $kod; sygnatura = [string]$j.crash_signature; mapa = $(if ([string]$j.map -like '<*') { '' } else { [string]$j.map }); sek = $(if ($m -eq 'mecz') { [string][int]$j.gametime_sec } else { '' }); kompilacja = [string]$j.changelist; winny = (Get-WinnyAwarii $mod $kod $gfx); raport = (Split-Path $Plik -Leaf) }
    } catch { return $null } finally { if ($zip) { $zip.Dispose() }; if ($fs) { $fs.Dispose() } }
}
function Get-WersjaWDniu([string]$Skladnik, [datetime]$T, $Hist = $null) {   # wersja działająca w danej chwili (historia_wersji.csv)
    if ($null -eq $Hist) { $Hist = @(); try { if (Test-Path $histWersjiPath) { $Hist = @(Import-Csv $histWersjiPath -Delimiter ';' -Encoding UTF8) } } catch {} }
    $s = $T.ToString('yyyy-MM-dd HH:mm'); $w = ''; foreach ($x in $Hist) { if ($x.skladnik -eq $Skladnik -and (-not $x.od -or [string]$x.od -le $s)) { $w = [string]$x.wersja } }; return $w
}
function Update-AwarieZRaportow {   # nowe raporty gry → historia_awarii.csv (bez duplikatów); zwraca liczbę dopisanych
    if (-not (Test-Path $script:raportyGryKat)) { return 0 }
    $zipy = @(Get-ChildItem $script:raportyGryKat -Filter '*.zip' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 60); if (-not $zipy.Count) { return 0 }
    $mx = New-Object System.Threading.Mutex($false, 'Local\COD_Godmode_awarie'); $mam = $false
    try {
        try { $mam = $mx.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $mam = $true }; if (-not $mam) { return 0 }
        $wsz = New-Object System.Collections.Generic.List[object]; foreach ($x in @(Read-Awarie)) { $wsz.Add($x) }
        $znane = @{}; foreach ($x in $wsz) { if ($x.raport) { $znane[[string]$x.raport] = 1 } }
        $popr = $false; foreach ($x in $wsz) { if ($x.moment -eq 'mecz' -and [string]$x.mapa -like '*frontend*') { $x.moment = 'menu'; $x.sek = ''; $popr = $true } }   # v57: mapa „frontend” = lobby, nie mecz (24.12)
        $nowe = @($zipy | Where-Object { -not $znane.ContainsKey($_.Name) }); if (-not $nowe.Count -and -not $popr) { return 0 }
        $hw = @(); try { if (Test-Path $histWersjiPath) { $hw = @(Import-Csv $histWersjiPath -Delimiter ';' -Encoding UTF8) } } catch {}
        $lacza = @($(if (Test-Path $netLogDir) { Get-ChildItem $netLogDir -Filter 'lacze_*.csv' -File -ErrorAction SilentlyContinue | Sort-Object Name })); $n = 0
        foreach ($f in $nowe) {
            $a = Read-RaportAwarii $f.FullName; if (-not $a) { continue }
            $w = @($wsz | Where-Object { -not $_.raport -and [Math]::Abs(($_.t - $a.t).TotalSeconds) -le 180 })[0]
            if (-not $w) {
                $lp = ''; foreach ($l in $lacza) { $dl = Get-DataZPliku $l.Name; if ($dl -and $dl -le $a.t -and $l.LastWriteTime -ge $a.t.AddMinutes(-3)) { $lp = $l.Name } }
                $w = [pscustomobject]@{ data = $a.t.ToString('yyyy-MM-dd'); czas = $a.t.ToString('HH:mm:ss'); app = 'cod.exe'; sterownik = (Get-WersjaWDniu 'sterownik' $a.t $hw); gra = (Get-WersjaWDniu 'gra' $a.t $hw); plik_lacza = $lp; t = $a.t }
                $wsz.Add($w); $n++
            }
            foreach ($k in 'moment', 'modul', 'kod', 'sygnatura', 'winny', 'mapa', 'sek', 'kompilacja', 'raport') { $w | Add-Member -NotePropertyName $k -NotePropertyValue $a[$k] -Force }
        }
        $lin = New-Object System.Collections.Generic.List[string]; $lin.Add(($histAwariiCols -join ';'))
        foreach ($x in ($wsz | Sort-Object t)) { $lin.Add((@($histAwariiCols | ForEach-Object { ([string]$x.$_) -replace '[;\r\n]', ' ' }) -join ';')) }
        $tmp = $histAwariiPath + '.tmp'; [IO.File]::WriteAllLines($tmp, $lin, $statUtf8Bom); Move-Item $tmp $histAwariiPath -Force
        return $n
    } catch { Stat-Log ('Raporty awarii gry: ' + $_.Exception.Message); return 0 } finally { if ($mam) { try { $mx.ReleaseMutex() } catch {} }; $mx.Dispose() }
}
# Awarie o tej samej sygnaturze: ile razy, kto winny i czy wróciła po aktualizacji gry. stan: czeka (gra bez aktualizacji od awarii) |
# sprawdzam (za mało grania po aktualizacji) | zniknela (nie wróciła przez 2 średnie odstępy, 10–40 h) | wrocila (padła też na nowszej wersji)
function Get-AwarieGrupy($Awarie = $null) {
    if ($null -eq $Awarie) { $Awarie = @(Read-Awarie) }
    $wg = @(); try { if (Test-Path $histWersjiPath) { $wg = @(Import-Csv $histWersjiPath -Delimiter ';' -Encoding UTF8 | Where-Object { $_.skladnik -eq 'gra' } | ForEach-Object { @{ w = [string]$_.wersja; od = $(if ($_.od) { [datetime]::ParseExact([string]$_.od, 'yyyy-MM-dd HH:mm', $statIc) } else { [datetime]::MinValue }) } }) } } catch {}
    $ses = @(Read-HistoriaSesji | ForEach-Object { try { @{ t = [datetime]::ParseExact("$($_.data) $($_.start)", 'yyyy-MM-dd HH:mm', $statIc); h = [double](ConvertTo-Liczba $_.minuty) / 60.0 } } catch {} })
    $godz = { param($od, $do) $s = 0.0; foreach ($x in $ses) { if ($x.t -ge $od -and $x.t -lt $do) { $s += $x.h } }; $s }
    $gr = [ordered]@{}; foreach ($a in @($Awarie | Sort-Object t)) { $k = $(if ($a.sygnatura) { [string]$a.sygnatura } else { "$($a.modul) $($a.kod)" }); if (-not $gr.Contains($k)) { $gr[$k] = New-Object System.Collections.Generic.List[object] }; $gr[$k].Add($a) }
    $wyn = foreach ($k in $gr.Keys) {
        $l = $gr[$k]; $o = $l[$l.Count - 1]; $n = $l.Count
        $wOst = ''; $odNast = $null; foreach ($v in $wg) { if ($v.od -le $o.t) { $wOst = $v.w } elseif (-not $odNast) { $odNast = $v.od } }
        $wPop = ''; if ($n -ge 2) { foreach ($v in $wg) { if ($v.od -le $l[$n - 2].t) { $wPop = $v.w } } }
        $odst = $(if ($n -ge 2) { (& $godz $l[0].t $o.t) / ($n - 1) } else { 5.0 }); $prog = [Math]::Min(40.0, [Math]::Max(10.0, 2 * $odst)); $hPo = 0.0; $stan = 'czeka'
        if ($odNast) { $hPo = & $godz $odNast ([datetime]::MaxValue); $stan = $(if ($hPo -ge $prog) { 'zniknela' } else { 'sprawdzam' }) } elseif ($wPop -and $wOst -and $wPop -ne $wOst) { $stan = 'wrocila' }
        $win = $(if ($o.winny) { [string]$o.winny } else { Get-WinnyAwarii ([string]$o.modul) ([string]$o.kod) '' })
        @{ syg = $k; n = $n; ost = $o.t; pierw = $l[0].t; moment = [string]$o.moment; momenty = @($l | ForEach-Object { [string]$_.moment }); mapa = [string]$o.mapa; sek = @($l | Where-Object { $_.sek } | ForEach-Object { [int]$_.sek }); winny = $win; modul = [string]$o.modul; kod = [string]$o.kod; stan = $stan; hPo = [Math]::Round($hPo, 1); prog = [Math]::Round($prog); wersja = $wOst; odNast = $odNast }
    }
    return @($wyn | Sort-Object { $_.ost } -Descending)
}
function Format-WinnyAwarii($G) {
    switch ($G.winny) {
        'gra' { if ($G.n -ge 2) { return 'ten sam błąd gry, nie sterownik ani karta' }; return 'najpewniej błąd gry' }
        'sterownik' { return 'sterownik albo karta graficzna' }
        'program' { return ('obcy program w grze ({0})' -f $G.modul) }
        default { return 'przyczyna nieznana' }
    }
}
function Format-StanAwarii($G) {
    switch ($G.stan) {
        'wrocila' { return 'wróciła mimo aktualizacji gry' }
        'zniknela' { return ('nie wróciła po aktualizacji gry ({0} h grania)' -f ([string][Math]::Round($G.hPo)).Replace('.', ',')) }
        'sprawdzam' { return ('po aktualizacji gry sprawdzam: {0} z {1} h grania bez niej' -f ([string][Math]::Round($G.hPo)).Replace('.', ','), $G.prog) }
        default { return 'czeka na aktualizację gry' }
    }
}
function Format-AwariaKrotko($G) {   # jedno zdanie do panelu i powiadomienia
    $gdzie = $(if ($G.moment -eq 'mecz') { 'w meczu' + $(if (@($G.sek).Count) { ' (w {0}. minucie)' -f [Math]::Max(1, [int][Math]::Ceiling($G.sek[-1] / 60.0)) } else { '' }) } elseif ($G.moment -eq 'start') { 'przy starcie' } elseif ($G.moment -eq 'wyjscie') { 'przy wyjściu' } elseif ([string]$G.mapa -like '*frontend*') { 'w lobby' } else { 'w menu' })
    return ('gra wywaliła się {0} – {1}{2}{3}' -f $gdzie, (Format-WinnyAwarii $G), $(if ($G.n -ge 2) { ', {0}. raz' -f $G.n } else { '' }), $(if ($G.stan -eq 'wrocila') { ', wróciła mimo aktualizacji gry' } else { '' }))
}
function Get-PrzyczynaAwariiMeczu([int]$Dni = 7) {   # v57: wspólna przyczyna awarii w meczu z ostatnich dni – tylko gdy to naprawdę ta sama awaria
    $od = (Get-Date).Date.AddDays(-$Dni + 1); $a = @(Read-Awarie | Where-Object { $_.moment -eq 'mecz' -and $_.t -ge $od }); if ($a.Count -lt 2) { return '' }
    $k = @($a | ForEach-Object { if ($_.sygnatura) { [string]$_.sygnatura } else { "$($_.modul) $($_.kod)" } } | Select-Object -Unique)
    if ($k.Count -gt 1) { return 'różne przyczyny, szczegóły w raporcie' }
    $g = @(Get-AwarieGrupy | Where-Object { $_.syg -eq $k[0] })[0]; if ($g) { return (Format-WinnyAwarii $g) }; return ''
}
function Get-AwariaSesji([datetime]$Od) {   # ostatnia awaria z raportu gry od podanej chwili (bez awarii przy wyjściu)
    $a = @(Read-Awarie | Where-Object { $_.raport -and $_.t -ge $Od -and $_.moment -ne 'wyjscie' }) | Select-Object -Last 1; if (-not $a) { return $null }
    return @(Get-AwarieGrupy | Where-Object { $_.syg -eq [string]$a.sygnatura -or $_.ost -eq $a.t })[0]
}
$awarieStanPath = Join-Path $env:LOCALAPPDATA 'COD_Godmode\awarie_stan.json'   # o których naprawionych awariach już było powiadomienie
function Get-AwarieNaprawione {   # powtarzalne awarie, które po aktualizacji gry nie wróciły – raz na awarię i wersję
    $z = @{}; try { if (Test-Path $awarieStanPath) { foreach ($p in ([IO.File]::ReadAllText($awarieStanPath) | ConvertFrom-Json).PSObject.Properties) { $z[$p.Name] = [string]$p.Value } } } catch {}
    $n = @(Get-AwarieGrupy | Where-Object { $_.stan -eq 'zniknela' -and $_.n -ge 2 -and $_.winny -eq 'gra' -and $_.odNast -gt (Get-Date).AddDays(-60) -and $z[$_.syg] -ne $_.wersja })
    $pierwszy = -not (Test-Path $awarieStanPath)   # pierwszy raz: stare awarie tylko zapamiętane, bez powiadomień
    if ($n.Count -or $pierwszy) { foreach ($g in $n) { $z[$g.syg] = $g.wersja }; try { $d = Split-Path $awarieStanPath; if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }; [IO.File]::WriteAllText($awarieStanPath, ($z | ConvertTo-Json), $statUtf8) } catch {} }
    if ($pierwszy) { return @() }; return $n
}

# Statystyki sesji z pliku pomiarów łącza (logi_lacza\lacze_RRRRMMDD_GGMM.csv) – do historii, strażnika i raportu
function Get-DataZPliku([string]$leaf) {
    if ($leaf -match 'lacze_(\d{8})_(\d{4})') { return [datetime]::ParseExact($matches[1] + $matches[2], 'yyyyMMddHHmm', $statIc) }
    return $null
}
function Get-StatyZCsv([string]$Path) {
    try {
        $d0 = Get-DataZPliku (Split-Path $Path -Leaf); if (-not $d0) { $d0 = (Get-Item $Path).CreationTime }
        $lines = [IO.File]::ReadAllLines($Path)
        $s = @{ n = 0; inOk = 0; inSum = 0.0; inMax = 0; gwOk = 0; gwSum = 0.0; outages = 0; outSec = 0.0; spikes = 0; first = $null; last = $null
                gN = 0; tSum = 0.0; tMax = 0; wSum = 0.0; wMax = 0; cSum = 0.0; uSum = 0.0; full = 0; pwr = 0; therm = 0; gtN = 0; gwN = 0; gmN = 0   # v33
                cN = 0; cTot = 0.0; cMax = 0.0; cHot = 0; cMhz = 0.0 }
        $day = $d0.Date; $prevT = $null; $down = $null
        for ($i = 1; $i -lt $lines.Count; $i++) {
            $p = $lines[$i].Split(';'); if ($p.Count -lt 3) { continue }
            $ts = [TimeSpan]::Zero; if (-not [TimeSpan]::TryParse($p[0], [ref]$ts)) { continue }
            if ($prevT -ne $null -and $ts -lt $prevT) { $day = $day.AddDays(1) }
            $prevT = $ts; $dt = $day + $ts
            if (-not $s.first) { $s.first = $dt }
            $s.last = $dt; $s.n++
            $gw = ConvertTo-Liczba $p[1]; $in = ConvertTo-Liczba $p[2]
            if ($gw -ne $null) { $s.gwOk++; $s.gwSum += $gw }
            if ($in -ne $null) {
                $s.inOk++; $s.inSum += $in; if ($in -gt $s.inMax) { $s.inMax = $in }; if ($in -gt 150) { $s.spikes++ }
                if ($down) { $s.outages++; $s.outSec += ($dt - $down).TotalSeconds; $down = $null }
            } elseif (-not $down) { $down = $dt }
            if ($p.Count -ge 8) {
                $u = ConvertTo-Liczba $p[6]
                if ($u -ne $null -and $u -ge 50) {
                    $t = ConvertTo-Liczba $p[3]; $w = ConvertTo-Liczba $p[4]; $c = ConvertTo-Liczba $p[5]
                    $s.gN++; $s.uSum += $u; if ($u -ge 95) { $s.full++ }
                    if ($t -ne $null -and $t -ge 0) { $s.tSum += $t; $s.gtN++; if ($t -gt $s.tMax) { $s.tMax = $t } }
                    if ($w -ne $null -and $w -ge 0) { $s.wSum += $w; $s.gwN++; if ($w -gt $s.wMax) { $s.wMax = $w } }
                    if ($c -ne $null -and $c -ge 0) { $s.cSum += $c; $s.gmN++ }
                    if ($p[7] -match 'moc') { $s.pwr++ }
                    if ($p[7] -match 'temp') { $s.therm++ }
                    if ($p.Count -ge 11) {
                        $ct = ConvertTo-Liczba $p[8]; $cm = ConvertTo-Liczba $p[9]; $cz = ConvertTo-Liczba $p[10]
                        if ($ct -ne $null -and $cm -ne $null) { $s.cN++; $s.cTot += $ct; $s.cMax += $cm; if ($cm -ge 90) { $s.cHot++ }; if ($cz -ne $null) { $s.cMhz += $cz } }
                    }
                }
            }
        }
        if ($down -and $s.last) { $s.outages++; $s.outSec += ($s.last - $down).TotalSeconds }
        if (-not $s.first) { return $null }
        return [pscustomobject]$s
    } catch { return $null }
}
function ConvertTo-HistRow($s, [string]$Wynik, [string]$Plik) {
    $r = @{ data = $s.first.ToString('yyyy-MM-dd'); start = $s.first.ToString('HH:mm'); koniec = $s.last.ToString('HH:mm')
             minuty = [int][Math]::Round(($s.last - $s.first).TotalMinutes); gra = ''; wynik = $Wynik; plik_lacza = $Plik
             przerwy = $s.outages; przerwy_s = [int]$s.outSec; skoki = $s.spikes }
    if ($s.inOk) { $r.ping_sr = [int]($s.inSum / $s.inOk); $r.ping_maks = [int]$s.inMax }
    if ($s.gwOk) { $r.antena_sr = [int]($s.gwSum / $s.gwOk) }
    if ($s.gN) {
        $tn = $(if ($null -ne $s.gtN) { $s.gtN } else { $s.gN }); $wn = $(if ($null -ne $s.gwN) { $s.gwN } else { $s.gN }); $mn = $(if ($null -ne $s.gmN) { $s.gmN } else { $s.gN })   # v33: brak odczytu = puste pole
        if ($tn) { $r.gpu_sr_c = [int][Math]::Round($s.tSum / $tn); $r.gpu_maks_c = [int]$s.tMax }
        if ($wn) { $r.gpu_sr_w = [int][Math]::Round($s.wSum / $wn); $r.gpu_maks_w = [int]$s.wMax }
        if ($mn) { $r.gpu_sr_mhz = [int][Math]::Round($s.cSum / $mn) }
        if ($wn) { $r.limit_mocy_proc = [int][Math]::Round(100.0 * $s.pwr / $s.gN); $r.limit_temp_proc = [int][Math]::Round(100.0 * $s.therm / $s.gN) }
        $r.gpu_obc_proc = [int][Math]::Round($s.uSum / $s.gN); $r.gpu_pelne_proc = [int][Math]::Round(100.0 * $s.full / $s.gN)
    }
    if ($s.cN) {
        $r.cpu_sr_proc = [int][Math]::Round($s.cTot / $s.cN); $r.cpu_rdzen_proc = [int][Math]::Round($s.cMax / $s.cN)
        $r.cpu_rdzen90_proc = [int][Math]::Round(100.0 * $s.cHot / $s.cN); $r.cpu_p_mhz = [int][Math]::Round($s.cMhz / $s.cN)
    }
    return $r
}

# Zapis zakończonej sesji (wywołuje Graj_COD.ps1 w bloku finally)
function Get-SesjaWiersz {   # v28: wiersz historii sesji (zapis na końcu sesji i punkt kontrolny co 10 min)
    param([datetime]$Start, [datetime]$Koniec, [string]$Wynik, [hashtable]$Net, [string]$PlikLacza)
    $r = @{ data = $Start.ToString('yyyy-MM-dd'); start = $Start.ToString('HH:mm'); koniec = $Koniec.ToString('HH:mm')
            minuty = [int][Math]::Round(($Koniec - $Start).TotalMinutes); gra = ($script:graTryby -join ' + '); wynik = $Wynik
            przerwy = $Net.outages; przerwy_s = [int]$Net.outSec; skoki = $Net.spikes; plik_lacza = $PlikLacza
            benchmark = (@($script:benchThisSession) -join ' ') }
    if ($Net.inOk) { $r.ping_sr = [int]($Net.inSum / $Net.inOk); $r.ping_maks = $Net.inMax }
    if ($Net.gwOk) { $r.antena_sr = [int]($Net.gwSum / $Net.gwOk) }
    $g = Get-GpuSummary
    if ($g) { $r.gpu_sr_c = $g.avgT; $r.gpu_maks_c = $g.maxT; $r.gpu_sr_w = $g.avgW; $r.gpu_maks_w = $g.maxW; $r.gpu_sr_mhz = $g.avgC; $r.limit_mocy_proc = $g.pwrPct; $r.limit_temp_proc = $g.thermPct; $r.gpu_obc_proc = $g.avgU; $r.gpu_pelne_proc = $g.fullPct }
    $cs = Get-CpuSummary
    if ($cs) { $r.cpu_sr_proc = $cs.avgTot; $r.cpu_rdzen_proc = $cs.avgMax; $r.cpu_rdzen90_proc = $cs.hotPct; $r.cpu_p_mhz = $cs.avgMhz; $r.cpu_praca_mhz = $cs.avgMhzPr; $r.cpu_limit_proc = $cs.limPct }   # v16
    try {   # v8: klatki z meczu, limit FPS, procesor w tle
        $ks = Get-KlatkiSummary
        if ($ks) { $r.fps_sr = $ks.fps; $r.fps_low1 = $ks.low1; $r.fps_low01 = $ks.low01; $r.przyc25 = $ks.p25; $r.przyc50 = $ks.p50; if ($ks.limPct -ne $null) { $r.fps_limit_proc = $ks.limPct } }
        if ($ks -and $ks.lat -ne $null) { $r.opozn_sr = Format-Ms $ks.lat; $r.opozn_99 = Format-Ms $ks.lat99 }   # v11
        if ($ks -and $ks.real -ne $null) { $r.fps_prawdz = $ks.real }   # v13
        if ($ks -and $ks.p50g -ne $null) { $r.przyc50_gra = $ks.p50g; $r.gra_min = $ks.graMin }   # v16
        if ($ks -and $ks.p50m -ne $null) { $r.przyc50_mecze = $ks.p50m; $r.mecze_min = $ks.mMin }   # v18
        if ($ks -and $ks.p50w -ne $null -and $ks.wMin) { $r.przyc50_walka = $ks.p50w; $r.walka_min = $ks.wMin }   # v46
        if ($script:fpsLimit) { $r.fps_limit = $script:fpsLimit }
        $tt = Get-TloTop 3; if (@($tt).Count) { $r.cpu_tlo = Format-Tlo $tt }
        $tsk = Get-TloSkoki 4; if (@($tsk).Count) { $r.tlo_skoki = Format-TloSkoki $tsk }   # v35
    } catch {}
    return $r
}
function Save-SesjaHistoria {
    param([datetime]$Start, [datetime]$Koniec, [string]$Wynik, [hashtable]$Net, [string]$PlikLacza)
    Add-HistoriaSesji (Get-SesjaWiersz -Start $Start -Koniec $Koniec -Wynik $Wynik -Net $Net -PlikLacza $PlikLacza)
    try { if (Test-Path $punktSesjiPath) { Remove-Item $punktSesjiPath -Force } } catch {}   # v28: sesja zapisana – punkt kontrolny niepotrzebny
}
# v28: punkt kontrolny co 10 min – po wyłączeniu komputera w trakcie gry sesja przerwana dostaje z niego kartę, procesor, tryby gry
$punktSesjiPath = Join-Path $PSScriptRoot 'punkt_sesji.json'
function Save-PunktSesji([datetime]$Start, [hashtable]$Net, [string]$PlikLacza) {
    try {
        $r = Get-SesjaWiersz -Start $Start -Koniec (Get-Date) -Wynik 'przerwana' -Net $Net -PlikLacza $PlikLacza
        [IO.File]::WriteAllText($punktSesjiPath, (@{ czas = (Get-Date).ToString('s'); wiersz = $r } | ConvertTo-Json -Depth 4), $statUtf8)
        return $true
    } catch { return $false }
}
# v28: tagi sesji (panel końcowy) – tagi_sesji.csv: plik łącza → tag (ranked, luźna, ze znajomymi, krótka)
$tagiSesjiPath = Join-Path $PSScriptRoot 'tagi_sesji.csv'
function Get-TagiSesji { $t = @{}; try { if (Test-Path $tagiSesjiPath) { foreach ($r in @(Import-Csv $tagiSesjiPath -Delimiter ';' -Encoding UTF8)) { if ($r.plik_lacza) { $t[[string]$r.plik_lacza] = [string]$r.tag } } } } catch {}; return $t }
function Set-TagSesji([string]$Plik, [string]$Tag) {
    if (-not $Plik) { return }
    $t = Get-TagiSesji; if ($Tag) { $t[$Plik] = $Tag } else { [void]$t.Remove($Plik) }
    $l = @('plik_lacza;tag') + @($t.Keys | Sort-Object | ForEach-Object { $_ + ';' + $t[$_] })
    [IO.File]::WriteAllLines($tagiSesjiPath, [string[]]$l, $statUtf8Bom)
}

# Sesja przerwana (hibernacja / awaria) – odtworzenie z pomiarów łącza, bez duplikatów
function Find-CsvSesji([datetime]$Start) {
    $od = $Start.AddMinutes(-1); $do = $Start.AddMinutes(15)
    Get-ChildItem $netLogDir -Filter 'lacze_*.csv' -File -ErrorAction SilentlyContinue |
        Where-Object { $d = Get-DataZPliku $_.Name; $d -and $d -ge $od -and $d -le $do } | Sort-Object Name | Select-Object -First 1
}
function Add-SesjaPrzerwana($Stan) {
    try {
        $start = [datetime]$Stan.start
        $csv = Find-CsvSesji $start
        if (-not $csv) { return }
        if (@(Read-HistoriaSesji | Where-Object { $_.plik_lacza -eq $csv.Name }).Count) { return }
        $s = Get-StatyZCsv $csv.FullName
        if ($s) {
            $r = ConvertTo-HistRow $s 'przerwana' $csv.Name
            try { Add-KlatkiPrzerwanej $r $start $s.last } catch {}   # v12: klatki, opóźnienie, benchmarki
            try {   # v28: brakujące pola (karta, procesor, tryby gry) z punktu kontrolnego tej samej sesji
                if (Test-Path $punktSesjiPath) {
                    $p = [IO.File]::ReadAllText($punktSesjiPath) | ConvertFrom-Json
                    if ($p.wiersz -and [string]$p.wiersz.plik_lacza -eq $csv.Name) { foreach ($q in $p.wiersz.PSObject.Properties) { if (-not $r.ContainsKey($q.Name) -or [string]::IsNullOrEmpty([string]$r[$q.Name])) { $r[$q.Name] = $q.Value } }; $r.wynik = 'przerwana' }
                    Remove-Item $punktSesjiPath -Force
                }
            } catch {}
            Add-HistoriaSesji $r
        }
    } catch {}
}
# v12: sesja przerwana (wyłączenie / uśpienie komputera w trakcie gry) – klatki i opóźnienie z ostatniego zapisu pomiaru,
# benchmarki z historii benchmarków z czasu tej sesji
function Add-KlatkiPrzerwanej([hashtable]$R, [datetime]$Start, $Koniec) {
    if (Test-Path $klatkiPath) {
        $fs = [IO.File]::Open($klatkiPath, 'Open', 'Read', 'ReadWrite, Delete')   # v28.1
        try { $tx = (New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)).ReadToEnd() } finally { $fs.Dispose() }
        $j = $tx | ConvertFrom-Json
        $cz = $j.czas; if ($cz -isnot [datetime]) { $cz = [datetime]::ParseExact([string]$cz, 's', $statIc) }
        if ($cz -ge $Start -and $j.sesja) {
            $script:klatki.sesja = $j.sesja
            $ks = Get-KlatkiSummary
            if ($ks) { $R.fps_sr = $ks.fps; $R.fps_low1 = $ks.low1; $R.fps_low01 = $ks.low01; $R.przyc25 = $ks.p25; $R.przyc50 = $ks.p50; if ($ks.limPct -ne $null) { $R.fps_limit_proc = $ks.limPct } }
            if ($ks -and $ks.lat -ne $null) { $R.opozn_sr = Format-Ms $ks.lat; $R.opozn_99 = Format-Ms $ks.lat99 }
            if ($ks -and $ks.real -ne $null) { $R.fps_prawdz = $ks.real }
            if ($ks -and $ks.p50g -ne $null) { $R.przyc50_gra = $ks.p50g; $R.gra_min = $ks.graMin }   # v16
            if ([int]$j.sesja.limit -gt 0) { $R.fps_limit = [int]$j.sesja.limit }
        }
    }
    if ((Test-Path $histBenchPath) -and $Koniec) {
        $b = @(Import-Csv $histBenchPath -Delimiter ';' -Encoding UTF8 | Where-Object {
            try { $d = [datetime]::ParseExact([string]$_.data, 'yyyy-MM-dd HH:mm', $statIc); $d -ge $Start.AddMinutes(-1) -and $d -le ([datetime]$Koniec).AddMinutes(1) } catch { $false } })
        if ($b.Count) { $R.benchmark = (@($b | ForEach-Object { [string]$_.plik }) -join ' ') }
    }
}

# Jednorazowe uzupełnienie historii wstecz z Graj_COD.log + logi_lacza (gdy historia jeszcze nie istnieje)
function Initialize-HistoriaSesji([string]$LogPath) {
    if ((Test-Path $histSesjiPath) -or -not (Test-Path $LogPath)) { return }
    try {
        $rows = New-Object System.Collections.ArrayList
        $cur = $null
        $dodajPrzerwana = {
            param($c)
            if (-not $c -or -not $c.start) { return }
            $csv = Find-CsvSesji $c.start
            $s = if ($csv) { Get-StatyZCsv $csv.FullName } else { $null }
            if ($s) { [void]$rows.Add((ConvertTo-HistRow $s 'przerwana' $csv.Name)) }
        }
        foreach ($l in [IO.File]::ReadAllLines($LogPath, [Text.Encoding]::UTF8)) {
            if ($l -notmatch '^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})  (.*)$') { continue }
            $t = [datetime]::ParseExact($matches[1], 'yyyy-MM-dd HH:mm:ss', $statIc); $m = $matches[2]
            if ($m -eq 'START trybu gry') {
                if ($cur -and $cur.start -and -not $cur.koniecLog) { & $dodajPrzerwana $cur }
                $cur = @{ start = $null }; continue
            }
            if (-not $cur) { continue }
            if ($m -like 'Gra działa*') { $cur.start = $t }
            elseif ($m -like 'Gra zamknięta*' -or $m -like 'Tryb gry zakończony ręcznie*') {
                $cur.koniec = $t
                $cur.wynik = if ($m -like 'Tryb gry*') { 'reczny' } elseif ($m -like '*uśpieniem*') { 'usypianie' } else { 'ok' }
            }
            elseif ($m -match '^Łącze w sesji: pomiarów (\d+), antena śr\. (\d+) ms \(maks\. (\d+)\), internet śr\. (\d+) ms \(maks\. (\d+)\).*przerwy: (\d+) \(łącznie ([^s]+?) s.*skoki >150 ms: (\d+); plik: (.+)$') {
                $cur.ant = [int]$matches[2]; $cur.ping = [int]$matches[4]; $cur.pingMax = [int]$matches[5]; $cur.przerwy = [int]$matches[6]
                $cur.przerwyS = [int](($matches[7] -replace '[^\d]', '')); $cur.skoki = [int]$matches[8]; $cur.plik = $matches[9].Trim()
            }
            elseif ($m -eq 'KONIEC trybu gry') {
                $cur.koniecLog = $true
                if ($cur.start -and $cur.koniec) {
                    $r = @{ data = $cur.start.ToString('yyyy-MM-dd'); start = $cur.start.ToString('HH:mm'); koniec = $cur.koniec.ToString('HH:mm')
                            minuty = [int][Math]::Round(($cur.koniec - $cur.start).TotalMinutes); gra = ''; wynik = $cur.wynik }
                    if ($cur.ContainsKey('ping')) {
                        $r.ping_sr = $cur.ping; $r.ping_maks = $cur.pingMax; $r.antena_sr = $cur.ant; $r.przerwy = $cur.przerwy
                        $r.przerwy_s = $cur.przerwyS; $r.skoki = $cur.skoki; if ($cur.plik -ne '-') { $r.plik_lacza = $cur.plik }
                    }
                    [void]$rows.Add($r)
                }
            }
        }
        if ($cur -and $cur.start -and -not $cur.koniecLog) {
            $csv = Find-CsvSesji $cur.start   # ostatnia sesja bez końca: przerwana (pomiary dawno stoją) albo właśnie trwa
            if ($csv -and $csv.LastWriteTime -lt (Get-Date).AddMinutes(-10)) { & $dodajPrzerwana $cur }
        }
        [IO.File]::WriteAllText($histSesjiPath, ($histCols -join ';') + "`r`n", $statUtf8Bom)
        foreach ($r in $rows) { Add-HistoriaSesji $r }
        Stat-Log ("Historia sesji: utworzona z dziennika – $($rows.Count) sesji")
    } catch { Stat-Log ('Historia sesji (uzupełnianie): ' + $_.Exception.Message) }
}

# Podsumowanie 7 dni (menu w zasobniku)
function Get-Podsumowanie7([double]$ExtraMin = 0, $ExtraPing = $null) {
    $od = (Get-Date).Date.AddDays(-6)
    $n = 0; $min = 0.0; $pw = 0.0; $pm = 0.0
    foreach ($r in (Read-HistoriaSesji)) {
        try { if ([datetime]::ParseExact($r.data, 'yyyy-MM-dd', $statIc) -lt $od) { continue } } catch { continue }
        $m = ConvertTo-Liczba $r.minuty; if ($m -eq $null) { $m = 0 }
        $n++; $min += $m
        $p = ConvertTo-Liczba $r.ping_sr; if ($p -ne $null -and $m -gt 0) { $pw += $p * $m; $pm += $m }
    }
    if ($ExtraMin -gt 0) { $n++; $min += $ExtraMin; if ($ExtraPing -ne $null) { $pw += [double]$ExtraPing * $ExtraMin; $pm += $ExtraMin } }
    [pscustomobject]@{ sesje = $n; godz = $min / 60.0; ping = $(if ($pm -gt 0) { [int][Math]::Round($pw / $pm) } else { $null }) }
}
function Format-Podsumowanie7($p) {
    if (-not $p -or $p.sesje -eq 0) { return 'BRAK SESJI' }
    $t = '{0} {1} · {2} H' -f $p.sesje, (Get-Odmiana $p.sesje 'SESJA' 'SESJE' 'SESJI'), ([Math]::Round($p.godz, 1)).ToString('0.0', $statIc).Replace('.', ',')
    if ($p.ping -ne $null) { $t += " · PING $($p.ping) MS" }
    return $t
}

# =====================================================================================================
# 3. Automatyczny benchmark – wykrycie raportu gry, kopia do OneDrive, porównanie z wzorcem
# =====================================================================================================
$benchCols = @('data','plik','mapa','limit','render','skalowanie','fps','low1','fg','fg_low1','cpu','cpu_low1','gpu','gpu_low1',
               'opoznienie_ms','cpu_bn','gpu_c','gpu_maks_c','zmiana_fps_proc','zmiana_low1_proc')
$script:benchKnown = $null
$script:lastBench = $null
$script:benchHudPending = $false
$script:benchThisSession = @()

function Read-Benchmark([string]$Path) {
    try {
        $h = @{}; $m = @{}
        $sr = New-Object IO.StreamReader($Path)
        try {
            while (($l = $sr.ReadLine()) -ne $null) {
                if ($l.StartsWith('cpu_fps,')) { break }
                if ($l.StartsWith('#')) { if ($l -match '^#\s*([^,]+?)\s*,\s*(.*?)\s*$') { $h[$matches[1]] = $matches[2] }; continue }
                $p = $l.Split(','); if ($p.Count -ge 2 -and $p[0].Trim()) { $m[$p[0].Trim()] = $p[1].Trim() }
            }
        } finally { $sr.Close() }
        $num = { param($k) $v = ConvertTo-Liczba $m[$k]; if ($v -ne $null) { [int][Math]::Round($v) } else { $null } }
        $dt = $null
        try { $dt = [datetime]::ParseExact($h['DateTime'], 'yyyy/MM/dd HH:mm', $statIc) } catch {}
        if (-not $dt -and (Split-Path $Path -Leaf) -match '_(\d{8})_(\d{6})\.csv$') { try { $dt = [datetime]::ParseExact($matches[1] + $matches[2], 'yyyyMMddHHmmss', $statIc) } catch {} }
        if (-not $dt) { $dt = (Get-Item $Path).LastWriteTime }
        $fps = & $num 'Global Average FPS'; $fg = & $num 'GlobalFrameGen Average FPS'; $fgLow = & $num 'GlobalFrameGen Low 1th FPS'
        if ($null -eq $fg -or $null -eq $fps -or $fg -le $fps * 1.2) { $fg = $null; $fgLow = $null }   # gra zapisuje kolumnę FG także bez Frame Generation
        [pscustomobject]@{
            plik = (Split-Path $Path -Leaf); data = $dt; mapa = [string]$h['Map']; limit = [string]$h['Framerate Limit']
            render = [string]$h['Render Resolution']; skalowanie = [string]$h['Upscaling/Sharpening']
            fps = $fps; low1 = (& $num 'Global Low 1th FPS')
            fg = $fg; fgLow1 = $fgLow
            cpu = (& $num 'Cpu Average FPS'); cpuLow1 = (& $num 'Cpu Low 1th FPS')
            gpu = (& $num 'Gpu Average FPS'); gpuLow1 = (& $num 'Gpu Low 1th FPS')
            lat = (& $num 'Input Latency Average MS'); cpuBn = (& $num 'Cpu Bottleneck (%)')
            gpuT = (& $num 'Gpu Average Temperature (C)'); gpuTMax = (& $num 'Gpu Max Temperature (C)')
        }
    } catch { return $null }
}
# v53: mnożnik generatora klatek z benchmarku (na ekranie / prawdziwe): 1 = bez generatora, 2, 3, 4
function Get-BenchMnoznik($Fps, $Fg) { try { $f = [double]$Fps; $g = [double]$Fg; if ($f -gt 0 -and $g -gt $f * 1.2) { return [int][Math]::Round($g / $f) } } catch {}; return 1 }
function Get-BenchRef { if (Test-Path $benchRefPath) { try { return ([IO.File]::ReadAllText($benchRefPath) | ConvertFrom-Json) } catch {} }; return $null }
function Set-BenchRef($b) {
    try {
        $o = [ordered]@{}
        foreach ($p in $b.PSObject.Properties) { $o[$p.Name] = $p.Value }
        $o['data'] = ([datetime]$b.data).ToString('yyyy-MM-dd HH:mm'); $o['ustawiono'] = (Get-Date).ToString('yyyy-MM-dd HH:mm')
        [IO.File]::WriteAllText($benchRefPath, ($o | ConvertTo-Json), $statUtf8)
        return $true
    } catch { return $false }
}
function Format-RefData($ref) {
    $pr = if ($ref -and [string]$ref.render -match '\((\d+%)\)') { $matches[1] + ' · ' } else { '' }
    $et = if ($ref -and $ref.poprzedni) { 'POPRZEDNI ' } else { 'WZORZEC ' }
    try { $et + $pr + ([datetime]::ParseExact([string]$ref.data, 'yyyy-MM-dd HH:mm', $statIc)).ToString('dd.MM HH:mm') } catch { $et.Trim() }
}
# Wzorzec do porównania: zapisany wzorzec, jeśli ta sama mapa i ten sam render (DLSS);
# inny render lub limit FPS → ostatni wcześniejszy benchmark z tą samą mapą, renderem i limitem (7.11: wzorzec 33% vs test 50% dawał fałszywy „spadek”)
function Get-BenchRefDla($b) {
    $ref = Get-BenchRef
    if (-not $b -or -not $b.render) { return $ref }
    if ($ref -and (-not $ref.render -or [string]$ref.render -eq [string]$b.render) -and (-not $ref.limit -or -not $b.limit -or [string]$ref.limit -eq [string]$b.limit) -and (Get-BenchMnoznik $ref.fps $ref.fg) -eq (Get-BenchMnoznik $b.fps $b.fg)) { return $ref }
    $kand = $null
    try {
        if (Test-Path $histBenchPath) {
            $bd = try { ([datetime]$b.data).AddSeconds(-59) } catch { Get-Date }
            foreach ($r in @(Import-Csv $histBenchPath -Delimiter ';' -Encoding UTF8)) {
                if ([string]$r.plik -eq [string]$b.plik -or [string]$r.render -ne [string]$b.render) { continue }
                if ($b.limit -and $r.limit -and [string]$r.limit -ne [string]$b.limit) { continue }   # v8: ten sam limit FPS
                if ($b.mapa -and $r.mapa -and [string]$r.mapa -ne [string]$b.mapa) { continue }
                $f = ConvertTo-Liczba $r.fps; $l = ConvertTo-Liczba $r.low1
                if ($f -eq $null -or $l -eq $null -or $f -lt 30) { continue }
                if ((Get-BenchMnoznik $f (ConvertTo-Liczba $r.fg)) -ne (Get-BenchMnoznik $b.fps $b.fg)) { continue }   # v53
                try { if ([datetime]::ParseExact([string]$r.data, 'yyyy-MM-dd HH:mm', $statIc) -ge $bd) { continue } } catch { continue }
                $kand = $r
            }
        }
    } catch {}
    if ($kand) {
        return [pscustomobject]@{ plik = [string]$kand.plik; data = [string]$kand.data; mapa = [string]$kand.mapa; render = [string]$kand.render; skalowanie = [string]$kand.skalowanie
            fps = (ConvertTo-Liczba $kand.fps); low1 = (ConvertTo-Liczba $kand.low1); fg = (ConvertTo-Liczba $kand.fg); fgLow1 = (ConvertTo-Liczba $kand.fg_low1)
            cpu = (ConvertTo-Liczba $kand.cpu); gpu = (ConvertTo-Liczba $kand.gpu); lat = (ConvertTo-Liczba $kand.opoznienie_ms); gpuT = (ConvertTo-Liczba $kand.gpu_c); gpuTMax = (ConvertTo-Liczba $kand.gpu_maks_c)
            poprzedni = $true }
    }
    return $ref   # brak benchmarku z tym renderem → Compare-Benchmark zwróci „inny render”
}
function Compare-Benchmark($b, $ref) {
    if (-not $ref -or -not $b) { return $null }
    if ($ref.mapa -and $b.mapa -and $ref.mapa -ne $b.mapa) { return [pscustomobject]@{ inna = $true; powod = 'mapa'; dFps = $null; dLow = $null; poprz = $false } }
    if ($ref.render -and $b.render -and [string]$ref.render -ne [string]$b.render) { return [pscustomobject]@{ inna = $true; powod = 'render'; dFps = $null; dLow = $null; poprz = $false } }
    if ($ref.limit -and $b.limit -and [string]$ref.limit -ne [string]$b.limit) { return [pscustomobject]@{ inna = $true; powod = 'limit'; dFps = $null; dLow = $null; poprz = $false } }
    if ((Get-BenchMnoznik $ref.fps $ref.fg) -ne (Get-BenchMnoznik $b.fps $b.fg)) { return [pscustomobject]@{ inna = $true; powod = 'fg'; dFps = $null; dLow = $null; poprz = $false } }   # v53
    $dF = $null; $dL = $null
    if ($ref.fps -and $b.fps -ne $null)   { $dF = [Math]::Round(100.0 * ($b.fps - $ref.fps) / $ref.fps, 1) }
    if ($ref.low1 -and $b.low1 -ne $null) { $dL = [Math]::Round(100.0 * ($b.low1 - $ref.low1) / $ref.low1, 1) }
    [pscustomobject]@{ inna = $false; powod = ''; dFps = $dF; dLow = $dL; poprz = [bool]$ref.poprzedni }
}
function Get-BenchOpis($b, $c) {
    $fpsTxt = if ($b.fg) { "$($b.fg)/$($b.fps) FPS" } else { "$($b.fps) FPS" }
    $t = $fpsTxt + $(if ($b.low1 -ne $null) { " · 1% $($b.low1)" } else { '' })
    $stan = 'ok'
    if ($c -and $c.inna) { $t += $(switch ($c.powod) { 'render' { ' · INNY RENDER' } 'limit' { ' · INNY LIMIT FPS' } 'fg' { ' · INNY GENERATOR KLATEK' } default { ' · INNA MAPA' } }) }
    elseif ($c -and $c.dLow -ne $null) {
        $t += ' · ' + (Format-Proc $c.dLow)
        if ($c.dLow -lt -2 -or ($c.dFps -ne $null -and $c.dFps -lt -2)) { $stan = 'warn' }
    }
    [pscustomobject]@{ tekst = $t; stan = $stan }
}
function Add-HistoriaBench($b, $c) {
    try {
        $r = @{ data = ([datetime]$b.data).ToString('yyyy-MM-dd HH:mm'); plik = $b.plik; mapa = $b.mapa; limit = $b.limit; render = $b.render; skalowanie = $b.skalowanie
                fps = $b.fps; low1 = $b.low1; fg = $b.fg; fg_low1 = $b.fgLow1; cpu = $b.cpu; cpu_low1 = $b.cpuLow1; gpu = $b.gpu; gpu_low1 = $b.gpuLow1
                opoznienie_ms = $b.lat; cpu_bn = $b.cpuBn; gpu_c = $b.gpuT; gpu_maks_c = $b.gpuTMax
                zmiana_fps_proc  = $(if ($c -and $c.dFps -ne $null) { ([string]$c.dFps).Replace('.', ',') } else { '' })
                zmiana_low1_proc = $(if ($c -and $c.dLow -ne $null) { ([string]$c.dLow).Replace('.', ',') } else { '' }) }
        Write-CsvRow $histBenchPath $benchCols $r
    } catch { Stat-Log ('Historia benchmarków: ' + $_.Exception.Message) }
}
function Initialize-BenchKnown {
    if ($script:benchKnown) { return }
    $set = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    if (Test-Path $histBenchPath) { try { foreach ($r in (Import-Csv $histBenchPath -Delimiter ';' -Encoding UTF8)) { [void]$set.Add([string]$r.plik) } } catch {} }
    $script:benchKnown = $set
}
# Jednorazowo: historia wszystkich dotychczasowych benchmarków + wzorzec = najnowszy (24.10 17:52)
function Initialize-HistoriaBench {
    if (Test-Path $histBenchPath) { return }
    try {
        $all = @{}
        foreach ($d in @($benchArchDir, $perfDir)) { if (Test-Path $d) { Get-ChildItem $d -Filter 'cod*_Benchmark_*.csv' -File | ForEach-Object { $all[$_.Name] = $_.FullName } } }
        $list = @(foreach ($k in $all.Keys) { Read-Benchmark $all[$k] })
        $list = @($list | Where-Object { $_ -and $_.fps -ne $null } | Sort-Object data)
        if (-not (Test-Path $benchRefPath) -and $list.Count) { [void](Set-BenchRef $list[-1]) }
        $ref = Get-BenchRef
        [IO.File]::WriteAllText($histBenchPath, ($benchCols -join ';') + "`r`n", $statUtf8Bom)
        foreach ($b in $list) { Add-HistoriaBench $b (Compare-Benchmark $b $ref) }
        if (-not (Test-Path $benchArchDir)) { New-Item -ItemType Directory -Force -Path $benchArchDir | Out-Null }
        foreach ($k in $all.Keys) { $dst = Join-Path $benchArchDir $k; if (-not (Test-Path $dst)) { try { Copy-Item $all[$k] $dst } catch {} } }
        Stat-Log ("Historia benchmarków: utworzona – $($list.Count) raportów")
    } catch { Stat-Log ('Historia benchmarków (uzupełnianie): ' + $_.Exception.Message) }
}
# Skan folderu raportów gry. -Startowy: przy starcie trybu gry (bez HUD, nie liczy się do tej sesji). -BezHud: na koniec sesji.
function Invoke-BenchmarkScan {
    param([switch]$Startowy, [switch]$BezHud)
    $nowe = @()
    try {
        if (-not (Test-Path $perfDir)) { return $nowe }
        Initialize-BenchKnown
        $granica = (Get-Date).AddSeconds(-5)
        $files = @(Get-ChildItem $perfDir -Filter 'cod*_Benchmark_*.csv' -File -ErrorAction SilentlyContinue |
                   Where-Object { -not $script:benchKnown.Contains($_.Name) -and $_.LastWriteTime -lt $granica } | Sort-Object LastWriteTime)
        foreach ($f in $files) {
            [void]$script:benchKnown.Add($f.Name)
            $b = Read-Benchmark $f.FullName
            if (-not $b -or $b.fps -eq $null) { continue }
            try {
                if (-not (Test-Path $benchArchDir)) { New-Item -ItemType Directory -Force -Path $benchArchDir | Out-Null }
                $dst = Join-Path $benchArchDir $f.Name; if (-not (Test-Path $dst)) { Copy-Item $f.FullName $dst }
            } catch {}
            $rf = Get-BenchRefDla $b
            $c = Compare-Benchmark $b $rf
            Add-HistoriaBench $b $c
            $o = Get-BenchOpis $b $c
            $script:lastBench = [pscustomobject]@{ b = $b; c = $c; opis = $o; plik = $f.Name }
            if (-not $Startowy) { $script:benchThisSession += $f.Name }
            Stat-Log ('Benchmark: ' + $f.Name + ' – ' + $o.tekst + $(if ($c -and $c.dFps -ne $null) { ' (średnio ' + (Format-Proc $c.dFps) + ' vs ' + (Format-RefData $rf).ToLower() + ')' } else { '' }) + '; kopia w 07_Call_of_Duty_MW4\benchmarki')
            $nowe += $script:lastBench
        }
        if ($nowe.Count -and -not $Startowy -and -not $BezHud) { $script:benchHudPending = $true }
    } catch { Stat-Log ('Benchmark: ' + $_.Exception.Message) }
    return $nowe
}
function Get-LiniaBench {
    if (-not $script:lastBench) { return $null }
    @('BENCHMARK', $script:lastBench.opis.tekst, $script:lastBench.opis.stan)
}
function Get-PanelBenchModel($lb, $ref, [string]$chip) {
    $b = $lb.b; $c = $lb.c
    $porown = if ($c -and $c.inna) { $(switch ($c.powod) { 'render' { 'inny render – bez porównania' } 'limit' { 'inny limit FPS – bez porównania' } 'fg' { 'inny generator klatek – bez porównania' } default { 'inna mapa – bez porównania' } }) } elseif ($c -and $c.dLow -ne $null) { ('1% low {0} · śr. {1}' -f (Format-Proc $c.dLow), (Format-Proc $c.dFps)) } else { 'brak wzorca' }
    $renderProc = if ($b.render -match '\((\d+)%\)') { $matches[1] } else { '—' }
    $renderPx = ($b.render -replace '\s*\(.*$', '')
    $stan = if ($lb.opis.stan -eq 'warn') { 'warn' } else { 'ok' }
    @{
        tytul = 'Benchmark · ' + $(if ($b.mapa) { $b.mapa } else { 'MW4' }); podtytul = ((Format-RefData $ref).Replace('WZORZEC', 'wzorzec').Replace('POPRZEDNI', 'poprzedni') + ' · ' + ([datetime]$b.data).ToString('dd.MM HH:mm'))
        stan = $stan; stanTekst = $(switch ($chip) { 'SPADEK' { 'Spadek' } 'POPRAWA' { 'Poprawa' } default { 'Wynik' } })
        hero = $(if ($b.fg) { "$($b.fg) / $($b.fps)" } else { "$($b.fps)" }); heroOpis = $(if ($b.fg) { 'FPS średnio · na ekranie / prawdziwe' } else { 'FPS średnio' })
        prawo1 = $porown; prawo2 = 'zapisano w benchmarkach'   # v12: krótko – mieści się obok wyniku
        kafle = @(
            @{ l = '1% low'; v = "$($b.low1)"; u = 'fps'; s = $(if ($b.fgLow1) { "najsłabsze klatki · na ekranie $($b.fgLow1)" } else { 'najsłabsze klatki' }); st = $stan },
            @{ l = 'CPU'; v = "$($b.cpu)"; u = 'fps'; s = "1% low $($b.cpuLow1)"; st = 'ok' },
            @{ l = 'GPU'; v = "$($b.gpu)"; u = 'fps'; s = "1% low $($b.gpuLow1)"; st = 'ok' },
            @{ l = 'Opóźnienie gry'; v = "$($b.lat)"; u = 'ms'; s = 'bez generatora i ekranu'; st = $(if ($b.lat -gt 15) { 'warn' } else { 'ok' }) },
            @{ l = 'GPU temp.'; v = "$($b.gpuT)"; u = '°C'; s = "maks. $($b.gpuTMax) °C"; st = $(if ($b.gpuTMax -ge 86) { 'warn' } else { 'ok' }) },
            @{ l = 'Render'; v = $renderProc; u = '%'; s = $renderPx; st = 'ok' }
        )
        rada = $(if ($c -and -not $c.inna -and $c.dLow -ne $null) { if ($c.dLow -lt -2) { "1% low spadł o $((Format-Proc $c.dLow).TrimStart('-')) względem $(if ($c.poprz) { 'poprzedniego przy tym samym renderze' } else { 'wzorca' }) – sprawdź temperatury i ustawienia." } elseif ($c.dLow -ge 2) { "1% low lepszy o $(Format-Proc $c.dLow) – możesz ustawić ten wynik jako nowy wzorzec (ikona przy zegarze → Wzorzec)." } else { $null } } else { $null })
        radaStan = $(if ($c -and $c.dLow -ne $null -and $c.dLow -lt -2) { 'warn' } else { 'ok' })
        stopka = 'Raport sesji · historia benchmarków'
    }
}
function Show-BenchHud([string]$RenderTo) {
    $lb = $script:lastBench; if (-not $lb) { return }
    $b = $lb.b; $c = $lb.c; $ref = Get-BenchRefDla $b
    $lines = @()
    $lines += ,@('ŚREDNIO', $(if ($b.fg) { "$($b.fg) FPS · $($b.fps) PRAWDZIWYCH" } else { "$($b.fps) FPS" }), 'ok')
    $lines += ,@('1% LOW', ("$($b.low1) FPS" + $(if ($c -and -not $c.inna -and $c.dLow -ne $null) { ' · ' + (Format-Proc $c.dLow) } else { '' })), $lb.opis.stan)
    $lines += ,@('CPU · GPU', "$($b.cpu) · $($b.gpu) FPS", 'ok')
    if ($b.lat -ne $null)  { $lines += ,@('OPÓŹNIENIE', "$($b.lat) MS", 'ok') }
    if ($b.gpuT -ne $null) { $lines += ,@('GPU', "$($b.gpuT)°C · MAKS. $($b.gpuTMax)°C", 'ok') }
    $lines += ,@('PORÓWNANIE', $(if ($c -and $c.inna) { $(switch ($c.powod) { 'render' { 'INNY RENDER – BEZ PORÓWNANIA' } 'limit' { 'INNY LIMIT FPS – BEZ PORÓWNANIA' } 'fg' { 'INNY GENERATOR KLATEK – BEZ PORÓWNANIA' } default { 'INNA MAPA – BEZ PORÓWNANIA' } }) } elseif ($ref) { Format-RefData $ref } else { 'BRAK WZORCA' }), 'dim')
    $chip = if ($lb.opis.stan -eq 'warn') { 'SPADEK' } elseif ($c -and $c.dLow -ne $null -and $c.dLow -ge 2) { 'POPRAWA' } else { 'BENCHMARK' }
    $footer = 'ZAPISANO · 07_CALL_OF_DUTY_MW4\BENCHMARKI'
    if (Get-Command -Name Show-CodPanel -CommandType Function -ErrorAction SilentlyContinue) {   # v7: nowa nakładka
        try {
            $m = Get-PanelBenchModel $lb $ref $chip
            if ($RenderTo) { Show-CodPanel -Model $m -RenderTo $RenderTo; return }
            $me = [System.Diagnostics.Process]::GetCurrentProcess(); $prio = $me.PriorityClass
            try { $me.PriorityClass = 'Normal' } catch {}
            try { Show-CodPanel -Model $m -Seconds 10 -CloseWhenGameForeground } finally { try { $me.PriorityClass = $prio } catch {} }
            return
        } catch { Stat-Log ('Benchmark – panel: ' + $_.Exception.Message) }
    }
    if ($RenderTo) { Show-CodHud -Chip $chip -State $lb.opis.stan -Lines $lines -Footer $footer -RenderTo $RenderTo; return }
    $me = [System.Diagnostics.Process]::GetCurrentProcess(); $prio = $me.PriorityClass
    try { $me.PriorityClass = 'Normal' } catch {}
    try { Show-CodHud -Chip $chip -State $lb.opis.stan -Lines $lines -Footer $footer -Seconds 10 -CloseWhenGameForeground } catch { Stat-Log ('Benchmark HUD: ' + $_.Exception.Message) }
    try { $me.PriorityClass = $prio } catch {}
}

# =====================================================================================================
# 4. Porządek w logach, strażnik sesji, raport
# =====================================================================================================
# v22 (1.8.1): kopie zapasowe – zostaje $Zostaw najnowszych wersji każdego pliku (nazwa przed „.backup_”); starsze trafiają
# do _kopie_zapasowe\archiwum_kopii.zip i dopiero po zapisaniu w archiwum są usuwane z folderu (nic nie ginie). Zwraca liczbę plików.
function Invoke-PorzadekKopii([int]$Zostaw = 5) {
    try {
        $kd = Join-Path $PSScriptRoot '_kopie_zapasowe'; if (-not (Test-Path $kd)) { return 0 }
        $pliki = @(Get-ChildItem $kd -File | Where-Object { $_.Name -match '^(.+?)\.backup_' -and $_.Extension -ne '.zip' })
        $stare = @()
        foreach ($g in @($pliki | Group-Object { ([regex]::Match($_.Name, '^(.+?)\.backup_')).Groups[1].Value })) {
            $stare += @($g.Group | Sort-Object LastWriteTime -Descending | Select-Object -Skip $Zostaw)
        }
        if (-not $stare.Count) { return 0 }
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $zip = Join-Path $kd 'archiwum_kopii.zip'
        $z = [System.IO.Compression.ZipFile]::Open($zip, [System.IO.Compression.ZipArchiveMode]::Update)   # Update tworzy plik, gdy go nie ma (w trybie Create GetEntry nie działa)
        $ok = New-Object System.Collections.Generic.List[object]
        try {
            foreach ($f in $stare) {
                $nazwa = $f.Name; if ($z.GetEntry($nazwa)) { $nazwa = $f.Name + '_' + $f.LastWriteTime.ToString('yyyyMMddHHmmss') }
                [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, $f.FullName, $nazwa, [System.IO.Compression.CompressionLevel]::Optimal)
                $ok.Add($f)
            }
        } finally { $z.Dispose() }
        $spr = [System.IO.Compression.ZipFile]::OpenRead($zip); $wZip = @{}; try { foreach ($e in $spr.Entries) { $wZip[$e.Name] = $e.Length } } finally { $spr.Dispose() }
        $n = 0
        foreach ($f in $ok) {   # usuwamy tylko pliki, które są w archiwum w pełnym rozmiarze
            $jest = $wZip.ContainsKey($f.Name) -and $wZip[$f.Name] -eq $f.Length
            if (-not $jest) { foreach ($k in $wZip.Keys) { if ($k.StartsWith($f.Name + '_') -and $wZip[$k] -eq $f.Length) { $jest = $true; break } } }
            if ($jest) { try { Remove-Item $f.FullName -Force -ErrorAction Stop; $n++ } catch {} }
        }
        return $n
    } catch { return 0 }
}
function Invoke-PorzadekLogow([string]$LogPath, [int]$Dni = 60) {
    try {
        Add-Type -AssemblyName Microsoft.VisualBasic
        $granica = (Get-Date).AddDays(-$Dni)
        $stare = @(Get-ChildItem $netLogDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'lacze_*.csv' -or $_.Name -like 'starlink_*.csv' } | Where-Object { $_.LastWriteTime -lt $granica })   # v25.1: także sekundowe pliki Starlink
        $ile = 0
        foreach ($f in $stare) { try { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($f.FullName, 'OnlyErrorDialogs', 'SendToRecycleBin'); $ile++ } catch {} }
        if ($ile) { Stat-Log "Porządek: $ile $(Get-Odmiana $ile 'plik' 'pliki' 'plików') pomiarów łącza starszych niż $Dni dni → Kosz (podsumowania zostają w historia_sesji.csv)" }
        if ($LogPath -and (Test-Path $LogPath) -and (Get-Item $LogPath).Length -gt 1MB) {
            $arch = $LogPath -replace '\.log$', ('_do_' + (Get-Date).ToString('yyyyMMdd') + '.log')
            Move-Item $LogPath $arch -Force
            Stat-Log "Porządek: dziennik przekroczył 1 MB – zarchiwizowany jako $(Split-Path $arch -Leaf)"
        }
    } catch {}
}
function Start-Straznik([int]$GlownyPid) {
    try {
        $s = Join-Path $PSScriptRoot 'Straznik_COD.ps1'; if (-not (Test-Path $s)) { return }
        Start-Process conhost.exe -WindowStyle Hidden -ArgumentList @('--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $s + '"'), '-GlownyPid', $GlownyPid)
    } catch { Stat-Log ('Strażnik: nie uruchomiony – ' + $_.Exception.Message) }
}
function Start-Raport([switch]$Otworz, [string]$Kotwica) {
    try {
        $s = Join-Path $PSScriptRoot 'Raport_COD.ps1'; if (-not (Test-Path $s)) { return }
        $a = @('--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $s + '"'))
        if ($Otworz) { $a += '-Otworz'; if ($Kotwica) { $a += @('-Kotwica', ('"' + ($Kotwica -replace '"', '') + '"')) } }   # v25
        Start-Process conhost.exe -WindowStyle Hidden -ArgumentList $a
    } catch { Stat-Log ('Raport: ' + $_.Exception.Message) }
}

# =====================================================================================================
# v34 (1.21.0): test A/B ustawień – jedna zmiana we wzorcu (COD_wzorzec.json); Kontrola wprowadza ją do gry przy następnym starcie
# przez Graj (gra zamknięta), mecze od tej chwili = wariant B, 10 meczów sprzed testu = A (historia_meczow.csv, ważone minutami,
# A przeliczone na miks meczów lekkich / ciężkich z B). Wynik po 5 meczach i 60 min: zostaw / cofnij; cofnięcie = wartości A we wzorcu.
# Propozycje z danych: limit klatek pod prawdziwe klatki, tryb i model DLSS, cienie – kierunek z czasu karty na limicie (≥95%).
# =====================================================================================================
$testAbPath   = Join-Path $PSScriptRoot 'test_ab.json'
$histTestPath = Join-Path $PSScriptRoot 'historia_testow.csv'
$testCols     = @('start', 'koniec', 'nazwa', 'zmiany', 'decyzja', 'wynik', 'mecze_a', 'mecze_b', 'lim_a', 'lim_b', 'lat_a', 'lat_b', 'real_a', 'real_b', 'gu95_a', 'gu95_b', 'p50h_a', 'p50h_b', 'p50w_a', 'p50w_b', 'p50p_a', 'p50p_b')   # v45: p50h; v46: p50w; v49: p50p
$script:testAbMecze = 5; $script:testAbMinuty = 60
function Get-TestAB { if (-not (Test-Path $testAbPath)) { return $null }; try { return ([IO.File]::ReadAllText($testAbPath) | ConvertFrom-Json) } catch { return $null } }
function Save-TestAB($T) { [IO.File]::WriteAllText($testAbPath, ($T | ConvertTo-Json -Depth 5), $statUtf8) }
function ConvertTo-DataTestu($v) { if ($v -is [datetime]) { return $v }; if (-not $v) { return $null }; try { return [datetime]::ParseExact([string]$v, 's', $statIc) } catch { return $null } }
function Get-Mediana($X) { $s = @(@($X) | Where-Object { $null -ne $_ } | ForEach-Object { [double]$_ } | Sort-Object); $n = $s.Count; if (-not $n) { return $null }; if ($n % 2) { return $s[[int](($n - 1) / 2)] }; return ($s[$n / 2 - 1] + $s[$n / 2]) / 2.0 }
function Get-OpcjeKlucza([string]$Txt, [string]$Klucz) {   # wartość i lista „// one of A, B, C” z pliku ustawień gry (tylko odczyt)
    $m = [regex]::Match($Txt, '(?m)^' + [regex]::Escape($Klucz) + ';[^=\r\n]*=[ \t]*([^\r\n]*?)[ \t]*//[ \t]*one of ([^\r\n]+)')
    if (-not $m.Success) { return $null }
    return [pscustomobject]@{ jest = $m.Groups[1].Value.Trim(); opcje = [string[]]@($m.Groups[2].Value.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
}
function Get-WartoscGry([string]$Txt, [string]$Klucz) {
    $m = [regex]::Match($Txt, '(?m)^' + [regex]::Escape($Klucz) + ';[^=\r\n]*=[ \t]*([^\r\n]*?)([ \t]*//[^\r\n]*)?(?=\r?$)')
    if ($m.Success) { return $m.Groups[1].Value.Trim() }; return $null
}
function Read-MeczeHistoria {   # mecze: t, min, r (lekki / ciezki), lim (% czasu na limicie), lat (ms), real (prawdziwe klatki), gu95 (% karty ≥95%)
    $mp = Join-Path $PSScriptRoot 'historia_meczow.csv'; if (-not (Test-Path $mp)) { return @() }
    if (-not $script:meczePam) { return @(Read-MeczeHistoriaPlik $mp) }   # v61: pamięć tylko na czas budowania strony głównego okna
    $kl = [string](Get-Item $mp).LastWriteTimeUtc.Ticks + '|' + $(if (Test-Path $histSesjiPath) { (Get-Item $histSesjiPath).LastWriteTimeUtc.Ticks }); if ($script:meczePam.kl -ne $kl) { $script:meczePam.d = @(Read-MeczeHistoriaPlik $mp); $script:meczePam.kl = $kl }
    return $script:meczePam.d
}
function Read-MeczeHistoriaPlik([string]$mp) {
    $celP = Get-CelePlikow; $bezT = ((Get-FpsLimit) -eq $script:CelBezFg)   # v62: bez – mecz z celem „bez generatora”
    return @(Merge-MeczeWiersze @(Import-Csv $mp -Delimiter ';' -Encoding UTF8) | ForEach-Object {   # v54: rajd po restarcie gry = jeden
        $t = $null; try { $t = [datetime]::ParseExact("$($_.data) $($_.od)", 'yyyy-MM-dd HH:mm', $statIc) } catch {}
        if ($t) { [pscustomobject]@{ t = $t; min = (ConvertTo-Liczba $_.min); r = [string]$_.rodzaj; lim = (ConvertTo-Liczba $_.lim); lat = (ConvertTo-Liczba $_.lat); real = (ConvertTo-Liczba $_.real); gu95 = (ConvertTo-Liczba $_.gu95); p50h = (ConvertTo-Liczba $_.p50h); p50w = (ConvertTo-Liczba $_.p50w); wmin = (ConvertTo-Liczba $_.wmin); p50p = $(if ($_.PSObject.Properties['p50p']) { ConvertTo-Liczba $_.p50p } else { $null }); plik = [string]$_.plik_lacza; bez = $(if ($celP.ContainsKey([string]$_.plik_lacza)) { [bool]$celP[[string]$_.plik_lacza] } else { $bezT }) } } } | Sort-Object t)   # v49: p50p (mapa i menu), plik   # v47: wmin   # v46: p50w   # v45: p50h – przycięcia ≥50 ms w meczu na godzinę
}
function Get-PropozycjeTestuAB {   # maks. 3 propozycje: @{ id; nazwa; kierunek = szybciej | ladniej; zmiany = @(@{ k; a; b }); opis }
    $wyn = New-Object System.Collections.Generic.List[object]
    $txt = ''; try { $txt = [IO.File]::ReadAllText($cfgGryPath) } catch { return @() }
    $wz = $null; try { $wz = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'COD_wzorzec.json')) | ConvertFrom-Json } catch {}
    if (-not $wz -or -not $wz.ustawienia) { return @() }
    $bezT = ((Get-FpsLimit) -eq $script:CelBezFg); $mec = @(Read-MeczeHistoria | Where-Object { $_.t -ge (Get-Date).AddDays(-30) -and $_.bez -eq $bezT } | Select-Object -Last 10)
    if ($mec.Count -lt 3) { return @() }
    $gu95 = Get-Mediana @($mec | ForEach-Object { $_.gu95 }); $real = Get-Mediana @($mec | ForEach-Object { $_.real })
    $karta = ($null -ne $gu95 -and $gu95 -ge 30); $zapas = ($null -ne $gu95 -and $gu95 -le 10)
    $u = $wz.ustawienia
    $jestWz = { param($k) [string]$u.$k }
    $krok = {   # sąsiednia opcja w kolejności gry (od najlżejszej): -1 lżej dla karty, +1 ładniej
        param($k, [int]$Kier)
        $o = Get-OpcjeKlucza $txt $k; $j = & $jestWz $k; if (-not $o -or -not $j) { return $null }
        $i = [array]::IndexOf($o.opcje, $j); $n = $i + $Kier
        if ($i -lt 0 -or $n -lt 0 -or $n -ge $o.opcje.Count) { return $null }
        return @{ k = $k; a = $j; b = $o.opcje[$n] }
    }
    # 1. limit klatek, który gra utrzyma (prawdziwe klatki × mnożnik generatora, 4% zapasu)
    $lim = & $jestWz 'MaxFpsInGame@0'; $fg = Get-OpisFG
    if ((& $jestWz 'CapFps@0') -eq 'true' -and $lim -match '^\d+$' -and $real -and $fg -notmatch 'dynamiczny' -and -not $bezT) {   # v62: bez generatora niższy limit nic nie daje
        $mn = 1; if ($fg -match '×(\d)') { $mn = [int]$matches[1] }
        $cel = [int]([Math]::Floor($mn * $real * 0.96 / 5) * 5)
        if ($cel -ge 60 -and $cel -le [int]$lim - 5) {
            $wyn.Add([pscustomobject]@{ id = 'limit'; kierunek = 'szybciej'; nazwa = "Limit klatek $lim → $cel"; zmiany = @(@{ k = 'MaxFpsInGame@0'; a = $lim; b = [string]$cel })
                opis = ('Prawdziwe klatki ok. {0} na s – limit {1} wymaga {2}. Limit {3} gra utrzyma częściej; opóźnienie nie powinno wzrosnąć.' -f [int][Math]::Round($real), $lim, [int][Math]::Ceiling([double]$lim / $mn), $cel) })
        }
    }
    # 2. tryb DLSS o stopień (karta na limicie → lżej, karta z zapasem → ładniej)
    if ($karta -or $zapas) {
        $z = & $krok 'DLSSPerfModeMP@0' $(if ($karta) { -1 } else { 1 })
        if ($z) { $wyn.Add([pscustomobject]@{ id = 'dlss'; kierunek = $(if ($karta) { 'szybciej' } else { 'ladniej' }); nazwa = "DLSS: $($z.a) → $($z.b)"; zmiany = @($z)
            opis = $(if ($karta) { 'Karta na limicie przez ok. ' + [int]$gu95 + '% meczu – lżejszy tryb DLSS może dać więcej klatek.' } else { 'Karta ma zapas (na limicie ok. ' + [int]$gu95 + '% meczu) – ostrzejszy obraz może nic nie kosztować.' }) }) }
        # 3. model DLSS: Transformer → CNN (lżejszy dla karty)
        $mo = Get-OpcjeKlucza $txt 'DLSSModelUI@0'
        if ($karta -and $mo -and (& $jestWz 'DLSSModelUI@0') -eq 'TRANSFORMER' -and $mo.opcje -contains 'CNN') {
            $wyn.Add([pscustomobject]@{ id = 'model'; kierunek = 'szybciej'; nazwa = 'Model DLSS: Transformer → CNN'; zmiany = @(@{ k = 'DLSSModelUI@0'; a = 'TRANSFORMER'; b = 'CNN' })
                opis = 'Karta na limicie przez ok. ' + [int]$gu95 + '% meczu – model CNN jest lżejszy (obraz trochę mniej ostry).' })
        }
        # 4. cienie o stopień
        $z = & $krok 'ShadowQuality@0' $(if ($karta) { -1 } else { 1 })
        if ($z) { $wyn.Add([pscustomobject]@{ id = 'cienie'; kierunek = $(if ($karta) { 'szybciej' } else { 'ladniej' }); nazwa = "Cienie: $($z.a) → $($z.b)"; zmiany = @($z)
            opis = $(if ($karta) { 'Karta na limicie przez ok. ' + [int]$gu95 + '% meczu – niższe cienie odciążą kartę.' } else { 'Karta ma zapas – wyższe cienie (mniej „kwadratowe”) mogą nic nie kosztować.' }) }) }
    }
    return @($wyn | Select-Object -First 3)
}
function Start-TestAB($P) {   # zmiana we wzorcu (kopia w _kopie_zapasowe); do gry wchodzi przy następnym starcie przez Graj
    if (Get-TestAB) { return 'Trwa inny test' }
    if (-not $P -or -not @($P.zmiany).Count) { return 'Błąd' }
    $wzP = Join-Path $PSScriptRoot 'COD_wzorzec.json'
    $wz = [IO.File]::ReadAllText($wzP) | ConvertFrom-Json
    $kd = Join-Path $PSScriptRoot '_kopie_zapasowe'; $kop = 'COD_wzorzec.json.backup_' + (Get-Date).ToString('yyyyMMdd_HHmm') + '_testab'
    try { if (-not (Test-Path $kd)) { New-Item -ItemType Directory -Force -Path $kd | Out-Null }; Copy-Item $wzP (Join-Path $kd $kop) -Force } catch {}
    foreach ($z in @($P.zmiany)) { if ($wz.ustawienia.PSObject.Properties[$z.k]) { $wz.ustawienia.($z.k) = [string]$z.b } else { $wz.ustawienia | Add-Member -NotePropertyName $z.k -NotePropertyValue ([string]$z.b) } }
    [IO.File]::WriteAllText($wzP, ($wz | ConvertTo-Json -Depth 4), $statUtf8)
    Save-TestAB ([ordered]@{ id = [string]$P.id; nazwa = [string]$P.nazwa; kierunek = [string]$P.kierunek; start = (Get-Date).ToString('s'); zastosowano = $null; kopia = $kop; wynikPokazany = $false
                             zmiany = @(@($P.zmiany) | ForEach-Object { [ordered]@{ k = [string]$_.k; a = [string]$_.a; b = [string]$_.b } }) })
    Stat-Log ('Test A/B: start – ' + $P.nazwa + ' (wzorzec zmieniony; gra dostanie zmianę przy następnym starcie przez Graj)')
    return 'Zmienione'
}
function Update-TestABZastosowany {   # Graj po kontroli ustawień: gra ma już wartości B → od teraz mecze liczą się jako B
    $t = Get-TestAB; if (-not $t -or $t.zastosowano) { return }
    $txt = ''; try { $txt = [IO.File]::ReadAllText($cfgGryPath) } catch { return }
    foreach ($z in @($t.zmiany)) { if ((Get-WartoscGry $txt ([string]$z.k)) -ne [string]$z.b) { return } }
    $t.zastosowano = (Get-Date).ToString('s'); Save-TestAB $t
    Stat-Log ('Test A/B: zmiana jest w grze – ' + $t.nazwa + ' (mecze od teraz = wariant B)')
}
function Get-WynikTestuAB($T) {
    if (-not $T) { $T = Get-TestAB }; if (-not $T) { return $null }
    $start = ConvertTo-DataTestu $T.start; $zast = ConvertTo-DataTestu $T.zastosowano; if (-not $start) { return $null }
    $mec = @(Read-MeczeHistoria)
    $A = @($mec | Where-Object { $_.t -lt $start -and $_.t -ge $start.AddDays(-30) } | Select-Object -Last 10)
    $B = @($(if ($zast) { $mec | Where-Object { $_.t -ge $zast.AddMinutes(-1) } }))
    $sr = { param($l, $p) $a = 0.0; $w = 0.0; foreach ($x in @($l)) { if ($null -ne $x.$p -and $x.min) { $a += [double]$x.$p * [double]$x.min; $w += [double]$x.min } }; if ($w -gt 0) { $a / $w } else { $null } }
    $minB = 0.0; $minBL = 0.0; foreach ($x in $B) { if ($x.min) { $minB += [double]$x.min; if ($x.r -eq 'lekki') { $minBL += [double]$x.min } } }
    $w = [ordered]@{ nA = $A.Count; nB = $B.Count; minB = [Math]::Round($minB); gotowy = ($B.Count -ge $script:testAbMecze -and $minB -ge $script:testAbMinuty); decyzja = ''; powod = '' }
    $srW = { param($l, $p) $a = 0.0; $w = 0.0; foreach ($x in @($l)) { $q = $(if ($x.wmin) { [double]$x.wmin } else { [double]$x.min }); if ($null -ne $x.$p -and $q) { $a += [double]$x.$p * $q; $w += $q } }; if ($w -gt 0) { $a / $w } else { $null } }   # v47: przycięcia w walce ważone minutami walki
    foreach ($p in 'lim', 'lat', 'real', 'gu95', 'p50h', 'p50w', 'p50p') {   # v45: p50h; v46: p50w (przycięcia w walce) – przycięcia w meczach na godzinę (mecze bez tej kolumny pomijane); v49: p50p – przy mapie i menu
        $srP = $(if ($p -eq 'p50w') { $srW } else { $sr })   # v47
        $srA = & $srP $A $p; $srB = & $srP $B $p   # uwaga: $a / $A to w PowerShellu ta sama zmienna – osobne nazwy
        $aL = & $srP @($A | Where-Object { $_.r -eq 'lekki' }) $p; $aC = & $srP @($A | Where-Object { $_.r -eq 'ciezki' }) $p
        if ($null -ne $aL -and $null -ne $aC -and $minB -gt 0) { $q = $minBL / $minB; $srA = $aL * $q + $aC * (1 - $q) }   # ten sam miks meczów co w B
        $w[$p + 'A'] = $srA; $w[$p + 'B'] = $srB
    }
    if ($null -ne $w.latA -and $null -ne $w.latB) {
        $dLat = $w.latB - $w.latA; $dLim = $(if ($null -ne $w.limA -and $null -ne $w.limB) { $w.limB - $w.limA } else { 0 }); $dReal = $(if ($null -ne $w.realA -and $null -ne $w.realB) { $w.realB - $w.realA } else { 0 })
        $pA = $w.p50hA; $pB = $w.p50hB; $okP = ($null -ne $pA -and $null -ne $pB)   # v45: przycięcia w meczach (na godzinę)
        $gdzieP = 'w meczach'; if ($null -ne $w.p50wA -and $null -ne $w.p50wB) { $pA = $w.p50wA; $pB = $w.p50wB; $okP = $true; $gdzieP = 'w walce' }   # v46: najpierw przycięcia w walce
        $menuT = (@($T.zmiany | Where-Object { [string]$_.k -match '^(MaxFpsInMenu|VSyncInMenu)@' }).Count -gt 0)   # v49: test mapy i menu – decydują przycięcia przy mapie i menu
        $qA = $w.p50pA; $qB = $w.p50pB; $okQ = ($menuT -and $null -ne $qA -and $null -ne $qB)
        if ($dLat -gt 0.5) { $w.decyzja = 'cofnij'; $w.powod = 'opóźnienie wzrosło' }
        elseif ($okQ -and $qB - $qA -ge 20 -and $qB -ge 1.5 * $qA) { $w.decyzja = 'cofnij'; $w.powod = 'więcej przycięć przy mapie i menu' }
        elseif ($okP -and $pB - $pA -ge 3 -and $pB -ge 1.5 * $pA) { $w.decyzja = 'cofnij'; $w.powod = 'więcej przycięć ' + $gdzieP }
        elseif ($okQ -and $qA - $qB -ge 20 -and $qB -le 0.67 * $qA) { $w.decyzja = 'zostaw'; $w.powod = 'mniej przycięć przy mapie i menu' }
        elseif ($okP -and $pA - $pB -ge 2 -and $pB -le 0.75 * $pA) { $w.decyzja = 'zostaw'; $w.powod = 'mniej przycięć ' + $gdzieP }
        elseif ($dLat -le -0.5 -or $dLim -ge 5 -or ($T.id -ne 'limit' -and $dReal -ge 2)) { $w.decyzja = 'zostaw'; $w.powod = $(if ($dLat -le -0.5) { 'niższe opóźnienie' } elseif ($dLim -ge 5) { 'więcej czasu na limicie' } else { 'więcej prawdziwych klatek' }) }
        elseif ($T.kierunek -eq 'ladniej') { $w.decyzja = 'zostaw'; $w.powod = 'ładniejszy obraz bez straty' }
        else { $w.decyzja = 'cofnij'; $w.powod = 'bez wyraźnej różnicy' }
    }
    return [pscustomobject]$w
}
function Stop-TestAB([switch]$Cofnij) {   # zostaw (wzorzec zostaje z B) albo cofnij (wartości A wracają do wzorca); wpis w historia_testow.csv
    $t = Get-TestAB; if (-not $t) { return 'Brak testu' }
    $w = $null; try { $w = Get-WynikTestuAB $t } catch {}
    if ($Cofnij) {
        $wzP = Join-Path $PSScriptRoot 'COD_wzorzec.json'; $wz = [IO.File]::ReadAllText($wzP) | ConvertFrom-Json
        foreach ($z in @($t.zmiany)) { if ([string]$wz.ustawienia.($z.k) -eq [string]$z.b) { $wz.ustawienia.($z.k) = [string]$z.a } }   # ręcznie zmienionego od testu nie ruszamy
        [IO.File]::WriteAllText($wzP, ($wz | ConvertTo-Json -Depth 4), $statUtf8)
    }
    $f = { param($v) if ($null -eq $v) { '' } else { ([string][Math]::Round([double]$v, 1)).Replace('.', ',') } }
    $r = @{ start = (([string]$t.start).Replace('T', ' ') -replace ':\d\d$', ''); koniec = (Get-Date).ToString('yyyy-MM-dd HH:mm'); nazwa = [string]$t.nazwa
            zmiany = ((@($t.zmiany) | ForEach-Object { "$($_.k)=$($_.a)→$($_.b)" }) -join ', '); decyzja = $(if ($Cofnij) { 'cofnięty' } else { 'zostawiony' }); wynik = $(if ($w) { [string]$w.decyzja } else { '' }) }
    if ($w) { $r.mecze_a = $w.nA; $r.mecze_b = $w.nB; foreach ($p in 'lim', 'lat', 'real', 'gu95', 'p50h', 'p50w', 'p50p') { $r[$p + '_a'] = & $f $w.($p + 'A'); $r[$p + '_b'] = & $f $w.($p + 'B') } }   # v45: p50h; v46: p50w
    try { Write-CsvRow $histTestPath $testCols $r } catch {}
    Remove-Item $testAbPath -Force -ErrorAction SilentlyContinue
    Stat-Log ('Test A/B: ' + $(if ($Cofnij) { 'cofnięty' } else { 'zostawiony' }) + ' – ' + $t.nazwa + $(if ($w -and $w.nB) { " ($($w.nB) meczów B)" } else { '' }))
    return $(if ($Cofnij) { 'Cofnięte' } else { 'Zostawione' })
}

# =====================================================================================================
# v54 (1.32.0): zwalnianie karty w rajdzie, werdykt „przed i po” dla każdej zmiany, nazwy programów z tła, rajd po restarcie gry
# =====================================================================================================
# Rajd przerwany restartem gry (gra zamknięta w trakcie, nowy start i od razu ten sam rajd) – dwa wiersze historii liczone jako jeden.
# Warunki: pierwszy rajd nowej sesji, start gry do 3 min po końcu poprzedniego, powrót do rajdu do 3 min od startu gry
# v56 (1.33.1): ZMIANA INSTANCJI – tylko DMZ: odcinek <6 min, po którym w ≤3 min zaczyna się następny, to wyjście na inną instancję mapy, nie osobny
# rajd. Zostaje w pliku historii i na liście w raporcie, ale nie liczy się jako rajd (średnie, trend, serie, najlepszy / najsłabszy).
$script:sesjeGraC = $null; $script:sesjeGraT = $null
function Test-SesjaDmz([string]$Plik) {   # tryb zapisany przy sesji; starsze wpisy bez trybu („MP / WARZONE”) i sesja w toku – tryb z Ustawień
    try {
        $tz = $(if (Test-Path $histSesjiPath) { (Get-Item $histSesjiPath).LastWriteTimeUtc } else { [datetime]::MinValue })
        if ($null -eq $script:sesjeGraC -or $script:sesjeGraT -ne $tz) { $h = @{}; foreach ($x in @(Read-HistoriaSesji)) { if ($x.plik_lacza) { $h[[string]$x.plik_lacza] = [string]$x.gra } }; $script:sesjeGraC = $h; $script:sesjeGraT = $tz }
        $g = [string]$script:sesjeGraC[$Plik]
        if ($g -match 'DMZ') { return $true }
        if ($g -and $g -notmatch 'MP / WARZONE' -and $g -match 'MW4|WARZONE|MULTIPLAYER|BLACK OPS') { return $false }
    } catch {}
    return ((Get-TrybGry) -eq 'dmz')
}
function Test-ZmianaInstancji([double]$Min, [double]$Przerwa) { return ($Min -lt 6 -and $Przerwa -ge -1 -and $Przerwa -le 3) }   # minuty
function Set-ZmianyInstancji($Mecze, [string]$Plik) {   # odcinki z Get-MeczeZCsv (od / do w ms): inst = 1; zwraca te same obiekty
    $l = @($Mecze | Where-Object { $_ }); $m = @($l | Where-Object { $_.typ -eq 'mecz' })
    if ($m.Count -ge 2 -and (Test-SesjaDmz $Plik)) { for ($i = 0; $i -lt $m.Count - 1; $i++) { if (Test-ZmianaInstancji (([double]$m[$i].do - [double]$m[$i].od) / 60000.0) (([double]$m[$i + 1].od - [double]$m[$i].do) / 60000.0)) { $m[$i].inst = 1 } } }
    return $l
}
function Merge-MeczeWiersze($Wiersze) {   # wiersze historii gotowe do liczenia: rajd po restarcie gry = jeden, bez zmian instancji (DMZ)
    $w = @(Join-MeczeRestart $Wiersze); if ($w.Count -lt 2) { return $w }
    $czas = @(foreach ($r in $w) { $o = $null; $d = $null; try { $o = [datetime]::ParseExact("$($r.data) $($r.od)", 'yyyy-MM-dd HH:mm', $statIc); $d = [datetime]::ParseExact("$($r.data) $($r.do)", 'yyyy-MM-dd HH:mm', $statIc); if ($d -lt $o) { $d = $d.AddDays(1) } } catch {}; , @($o, $d) })
    for ($i = 0; $i -lt $w.Count; $i++) {
        if ($i + 1 -lt $w.Count -and $czas[$i][1] -and $czas[$i + 1][0] -and (Test-ZmianaInstancji ([double](ConvertTo-Liczba $w[$i].min)) ($czas[$i + 1][0] - $czas[$i][1]).TotalMinutes) -and (Test-SesjaDmz ([string]$w[$i].plik_lacza))) { continue }
        $w[$i]
    }
}
function Join-MeczeRestart($Wiersze) {
    $wyn = New-Object System.Collections.Generic.List[object]; $pop = $null; $popDo = $null; $popPlik = ''
    foreach ($r in @($Wiersze)) {
        if (-not $r) { continue }
        $od = $null; $do = $null
        try { $od = [datetime]::ParseExact("$($r.data) $($r.od)", 'yyyy-MM-dd HH:mm', $statIc); $do = [datetime]::ParseExact("$($r.data) $($r.do)", 'yyyy-MM-dd HH:mm', $statIc); if ($do -lt $od) { $do = $do.AddDays(1) } } catch {}
        $plik = [string]$r.plik_lacza; $laczyc = $false
        if ($pop -and $od -and $popDo -and $plik -ne $popPlik -and $plik -match '_(\d{8})_(\d{4})') {
            try { $st = [datetime]::ParseExact($matches[1] + $matches[2], 'yyyyMMddHHmm', $statIc); $laczyc = (($st - $popDo).TotalMinutes -ge -1 -and ($st - $popDo).TotalMinutes -le 3 -and ($od - $st).TotalMinutes -le 3) } catch {}
        }
        if ($laczyc) {
            $m1 = [double](ConvertTo-Liczba $pop.min); $m2 = [double](ConvertTo-Liczba $r.min); $w1 = [double](ConvertTo-Liczba $pop.wmin); $w2 = [double](ConvertTo-Liczba $r.wmin)
            foreach ($k in 'lim', 'lat', 'real', 'gu', 'gu95', 'p50h', 'p50p', 'p50w') {
                if (-not $pop.PSObject.Properties[$k]) { continue }
                $a = ConvertTo-Liczba $pop.$k; $b = ConvertTo-Liczba $r.$k; $q1 = $(if ($k -eq 'p50w') { $w1 } else { $m1 }); $q2 = $(if ($k -eq 'p50w') { $w2 } else { $m2 })
                $v = $(if ($null -ne $a -and $null -ne $b -and ($q1 + $q2) -gt 0) { [Math]::Round(($a * $q1 + $b * $q2) / ($q1 + $q2), 1) } elseif ($null -ne $a) { $a } else { $b })
                $pop.$k = $(if ($null -ne $v) { ([string]$v).Replace('.', ',') } else { '' })
            }
            $pop.min = ([string][Math]::Round($m1 + $m2, 1)).Replace('.', ','); if ($pop.PSObject.Properties['wmin']) { $pop.wmin = $(if ($w1 + $w2 -gt 0) { ([string][Math]::Round($w1 + $w2, 1)).Replace('.', ',') } else { '' }) }
            $g = ConvertTo-Liczba $pop.gu95; if ($null -ne $g) { $pop.rodzaj = $(if ($g -ge 30) { 'ciezki' } else { 'lekki' }) }
            $pop.do = $r.do; $pop.plik_lacza = $plik; $popDo = $do; $popPlik = $plik; continue
        }
        $pop = $r.PSObject.Copy(); $popDo = $do; $popPlik = $plik; $wyn.Add($pop)
    }
    return $wyn.ToArray()
}
# Zwalnianie karty: zegar pod obciążeniem na końcu rajdu niższy o ≥80 MHz niż na początku przy ≥85 °C (z 164 rajdów: 2 takie),
# albo w całej sesji niższy o ≥80 MHz niż zwykle przy ≥85 °C. $Max = wentylatory MAX w tej sesji
function Get-ZwalnianieKarty($Mecze, $Gpu, [bool]$Max, [string]$PominPlik = '') {
    $naj = $null
    foreach ($m in @($Mecze)) { if ($m -and $null -ne $m.z1 -and $null -ne $m.z2 -and $null -ne $m.zt -and [double]$m.zt -ge 85 -and ([double]$m.z1 - [double]$m.z2) -ge 80) { if (-not $naj -or ([double]$m.z1 - [double]$m.z2) -gt ([double]$naj.z1 - [double]$naj.z2)) { $naj = $m } } }
    $tx = $null; $sp = 0
    if ($naj) {
        $sp = [int][Math]::Round([double]$naj.z1 - [double]$naj.z2); $kiedy = [DateTimeOffset]::FromUnixTimeMilliseconds([long]$naj.od).ToLocalTime().ToString('HH:mm')
        $tx = 'w meczu {0} zegar karty spadł z {1} do {2} MHz przy {3} °C' -f $kiedy, [int][Math]::Round([double]$naj.z1), [int][Math]::Round([double]$naj.z2), [int][Math]::Round([double]$naj.zt)
        if ($null -ne $naj.zl1 -and $null -ne $naj.zl2 -and [double]$naj.zl2 - [double]$naj.zl1 -ge 1) { $tx += ', opóźnienie wzrosło z {0} do {1} ms' -f (Format-Ms $naj.zl1), (Format-Ms $naj.zl2) }
    } elseif ($Gpu -and $null -ne $Gpu.avgC -and $null -ne $Gpu.avgT -and [double]$Gpu.avgT -ge 84.5) {
        $hz = @(Read-HistoriaSesji | Where-Object { [string]$_.plik_lacza -ne $PominPlik -and (ConvertTo-Liczba $_.minuty) -ge 20 -and $null -ne (ConvertTo-Liczba $_.gpu_sr_mhz) } | Select-Object -Last 10)
        if ($hz.Count -ge 5) { $zw = Get-Mediana @($hz | ForEach-Object { ConvertTo-Liczba $_.gpu_sr_mhz }); $sp = [int][Math]::Round($zw - [double]$Gpu.avgC)
            if ($sp -ge 80) { $tx = 'zegar karty średnio {0} MHz, zwykle {1}, przy {2} °C' -f [int][Math]::Round([double]$Gpu.avgC), [int][Math]::Round($zw), [int][Math]::Round([double]$Gpu.avgT) } }
    }
    if (-not $tx) { return $null }
    $rada = $(if (-not $Max -and (Test-LegionToolkit)) { 'włącz wentylatory na maksimum na czas gry (Ustawienia → Tryb gry)' } else { 'sprawdź chłodzenie: kurz w wylotach, wolne wloty pod laptopem, podstawka, temperatura w pokoju' })
    return [pscustomobject]@{ tytul = 'Karta zwalnia z gorąca'; tekst = $tx; rada = $rada; spadek = $sp; mecz = $naj }
}
# Ustawienia spoza wzorca grafiki, które wpływają na wynik: wentylatory (MAX / krzywa Legion) i pole widzenia (MP / Warzone)
$histUstPath = Join-Path $PSScriptRoot 'historia_ustawien.csv'
function Get-FovTeraz {
    $w = @(); $pl = Get-PlikiGry
    foreach ($q in @(@('profil', 'Fov@1'), @('profilWZ', 'Fov@0'))) {
        $p = $pl[$q[0]]; if (-not $p -or -not (Test-Path $p)) { continue }
        try { $fs = New-Object IO.FileStream($p, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete'); $sr = New-Object IO.StreamReader($fs); try { $tx = $sr.ReadToEnd() } finally { $sr.Close() } } catch { continue }
        $v = Get-WartoscGry $tx $q[1]; if ($v) { $w += ([double]::Parse($v, [Globalization.CultureInfo]::InvariantCulture)).ToString('0.#', [Globalization.CultureInfo]::InvariantCulture) }
    }
    $u = @($w | Select-Object -Unique); if (-not $u.Count) { return $null }; return ($u -join ' / ')
}
function Initialize-HistoriaUstawien {   # wentylatory wstecz – z dziennika trybu gry (sesje, w których gra się uruchomiła)
    [IO.File]::WriteAllText($histUstPath, ($wersjeCols -join ';') + "`r`n", $statUtf8Bom)
    if (-not (Test-LegionToolkit)) { return }
    $lp = Join-Path $PSScriptRoot 'Graj_COD.log'; if (-not (Test-Path $lp)) { return }
    $ost = $null; $st = $null; $max = $false; $gra = $false
    $zap = { if ($st -and $gra) { $n = $(if ($max) { 'MAX' } else { 'krzywa Legion' }); if ($n -ne $ost) { Write-CsvRow $histUstPath $wersjeCols @{ od = $st; skladnik = 'wentylatory'; wersja = $n; poprzednia = $(if ($ost) { $ost } else { '' }); opis = 'z dziennika trybu gry' }; $ost = $n } } }
    foreach ($l in [IO.File]::ReadAllLines($lp, [Text.Encoding]::UTF8)) {
        if ($l -notmatch '^(\d{4}-\d\d-\d\d \d\d:\d\d):\d\d\s+(START trybu gry|Chłodzenie: wentylatory na maksimum|Gra działa)') { continue }
        if ($matches[2] -like 'START*') { $t9 = $matches[1]; . $zap; $st = $t9; $max = $false; $gra = $false } elseif ($matches[2] -like 'Chłodz*') { $max = $true } else { $gra = $true }
    }
    . $zap
}
function Update-HistoriaUstawien([bool]$Max, [datetime]$Od) {
    try {
        if (-not (Test-Path $histUstPath)) { Initialize-HistoriaUstawien }
        $h = @(Import-Csv $histUstPath -Delimiter ';' -Encoding UTF8)
        $nowe = [ordered]@{}; if (Test-LegionToolkit) { $nowe.wentylatory = $(if ($Max) { 'MAX' } else { 'krzywa Legion' }) }; $fv = Get-FovTeraz; if ($fv) { $nowe.fov = $fv }
        foreach ($k in @($nowe.Keys)) {
            $o = @($h | Where-Object { $_.skladnik -eq $k }) | Select-Object -Last 1
            if ($o -and [string]$o.wersja -eq [string]$nowe[$k]) { continue }
            Write-CsvRow $histUstPath $wersjeCols @{ od = $Od.ToString('yyyy-MM-dd HH:mm'); skladnik = $k; wersja = [string]$nowe[$k]; poprzednia = $(if ($o) { [string]$o.wersja } else { '' }); opis = '' }
            Stat-Log ('Historia ustawień: ' + $k + ' ' + $(if ($o) { [string]$o.wersja + ' → ' } else { '' }) + [string]$nowe[$k])
        }
    } catch { Stat-Log ('Historia ustawień: ' + $_.Exception.Message) }
}
function Read-Zmiany {   # składnik → lista zmian @{ t; w; p; opis } rosnąco
    $z = @{}
    foreach ($pl in $histWersjiPath, $histUstPath) {
        if (-not (Test-Path $pl)) { continue }
        foreach ($r in @(Import-Csv $pl -Delimiter ';' -Encoding UTF8)) {
            $t = $null; if ([string]$r.od) { try { $t = [datetime]::ParseExact([string]$r.od, 'yyyy-MM-dd HH:mm', $statIc) } catch {} }
            if (-not $z.ContainsKey([string]$r.skladnik)) { $z[[string]$r.skladnik] = New-Object System.Collections.Generic.List[object] }
            $z[[string]$r.skladnik].Add([pscustomobject]@{ t = $(if ($t) { $t } else { [datetime]::MinValue }); w = [string]$r.wersja; p = [string]$r.poprzednia; opis = [string]$r.opis })
        }
    }
    foreach ($k in @($z.Keys)) { $z[$k] = @($z[$k] | Sort-Object t) }
    return $z
}
function Get-WartoscWCzasie($Lista, [datetime]$T) { $v = $null; foreach ($x in @($Lista)) { if ($x.t -le $T) { $v = $x.w } else { if ($null -eq $v) { $v = $x.p }; break } }; return $v }
function Get-Welch($A, $B) {   # różnica średnich B − A i statystyka t (test Welcha)
    $a1 = @(@($A) | Where-Object { $null -ne $_ } | ForEach-Object { [double]$_ }); $b1 = @(@($B) | Where-Object { $null -ne $_ } | ForEach-Object { [double]$_ })
    if ($a1.Count -lt 5 -or $b1.Count -lt 5) { return $null }
    $sa = ($a1 | Measure-Object -Average).Average; $sb = ($b1 | Measure-Object -Average).Average
    $va = 0.0; foreach ($x in $a1) { $va += ($x - $sa) * ($x - $sa) }; $va /= ($a1.Count - 1); $vb = 0.0; foreach ($x in $b1) { $vb += ($x - $sb) * ($x - $sb) }; $vb /= ($b1.Count - 1)
    $s = [Math]::Sqrt($va / $a1.Count + $vb / $b1.Count); $d = $sb - $sa
    return [pscustomobject]@{ a = $sa; b = $sb; d = $d; t = $(if ($s -gt 1e-9) { $d / $s } elseif ([Math]::Abs($d) -lt 1e-9) { 0.0 } else { 99.0 * [Math]::Sign($d) }) }
}
function Get-NazwaZmiany([string]$Sk, $V) {
    switch ($Sk) {
        'wentylatory' { return ('Wentylatory: {0} → {1}' -f $V.p, $V.w) }
        'fov' { return ('Pole widzenia: {0} → {1}' -f $V.p, $V.w) }
        'sterownik' { return ('Sterownik {0}: {1} → {2}' -f (Get-ProducentKarty), $V.p, $V.w) }
        'gra' { return 'Aktualizacja gry' }
        'windows' { return ('Windows: {0} → {1}' -f $V.p, $V.w) }
    }
    if (-not $V.opis) { return 'Grafika: zmienione ustawienia' }
    $cz = @(@($V.opis -split ',\s(?=[A-Za-z]+: )') | ForEach-Object { if ($_ -match '^([A-Za-z0-9]+): (.+?) → (.+?)( i \d+ innych)?$') { $kl = $matches[1]; $v1 = $matches[2]; $v2 = $matches[3]; $rs = [string]$matches[4]; $n = Get-NazwaKluczaWzorca ($kl + '@0'); if ($n -eq $kl) { $n = Get-NazwaKluczaWzorca ($kl + '@1') }; '{0}: {1} → {2}{3}' -f $n, (Format-WartoscGry $v1), (Format-WartoscGry $v2), $rs } else { $_ } } | Select-Object -Unique)
    return ($cz -join ', ')
}
# Werdykt ostatniej zmiany każdego składnika (30 dni): rajdy ≥10 min z poprzednią i nową wartością (do 20, z 45 dni). Pozostałe
# ustawienia (grafika, wentylatory, pole widzenia) muszą być takie same jak w chwili zmiany – inaczej wynik mówiłby o czymś innym. Pewna różnica: |t| ≥ 2 i
# co najmniej 0,5 ms opóźnienia, 3 pkt % czasu na celu albo 1 przycięcie w walce na godzinę
function Get-WerdyktyZmian {
    $z = Read-Zmiany; $mec = @(Read-MeczeHistoria | Where-Object { $_.min -ge 10 -and $_.t -ge (Get-Date).AddDays(-45) }); $wyn = New-Object System.Collections.Generic.List[object]
    $ust = @('grafika', 'wentylatory', 'fov')
    foreach ($sk in 'wentylatory', 'fov', 'grafika', 'sterownik', 'gra', 'windows') {
        $l = @($z[$sk] | Where-Object { $_ }); if (-not $l.Count) { continue }
        $v = $l[-1]; if (-not $v.p -or $v.t -lt (Get-Date).AddDays(-30)) { continue }
        $stale = @{}; foreach ($k in $ust) { if ($k -ne $sk -and $z[$k]) { $stale[$k] = Get-WartoscWCzasie $z[$k] $v.t } }   # ustawienia z chwili zmiany – takie same w obu grupach
        $inne = @('sterownik', 'gra', 'windows' | Where-Object { $_ -ne $sk -and @($z[$_] | Where-Object { $_ -and $_.p -and [Math]::Abs(($_.t - $v.t).TotalHours) -le 48 }).Count } | ForEach-Object { @{ sterownik = 'sterownik'; gra = 'aktualizacja gry'; windows = 'Windows' }[$_] })
        $ga = New-Object System.Collections.Generic.List[object]; $gb = New-Object System.Collections.Generic.List[object]
        foreach ($m in $mec) {
            $x = Get-WartoscWCzasie $l $m.t; if ($x -ne $v.p -and $x -ne $v.w) { continue }
            if ($ust -notcontains $sk) { if ($x -eq $v.w -and $m.t -lt $v.t) { continue } }
            $ok = $true; foreach ($k in $stale.Keys) { $y = Get-WartoscWCzasie $z[$k] $m.t; if ($y -and $stale[$k] -and $y -ne $stale[$k]) { $ok = $false; break } }
            if (-not $ok) { continue }
            if ($x -eq $v.w) { $gb.Add($m) } else { $ga.Add($m) }
        }
        $a = @($ga | Select-Object -Last 20); $b = @($gb | Select-Object -Last 20)
        $r = [pscustomobject]@{ sk = $sk; nazwa = (Get-NazwaZmiany $sk $v); t = $v.t; nA = $a.Count; nB = $b.Count; ocena = 'malo'; lat = $null; lim = $null; prz = $null; real = $null; opis = ''; klucz = ($sk + '|' + $v.p + '|' + $v.w + '|' + $v.t.ToString('yyyyMMddHHmm')); inne = ($inne -join ', ') }
        if ($a.Count -ge 5 -and $b.Count -ge 5) {
            $r.lat = Get-Welch @($a | ForEach-Object { $_.lat }) @($b | ForEach-Object { $_.lat }); $r.lim = Get-Welch @($a | ForEach-Object { $_.lim }) @($b | ForEach-Object { $_.lim })
            $r.prz = Get-Welch @($a | Where-Object { $_.wmin -ge 5 } | ForEach-Object { $_.p50w }) @($b | Where-Object { $_.wmin -ge 5 } | ForEach-Object { $_.p50w })
            $rodzB = @(@($a) + @($b) | ForEach-Object { [bool]$_.bez } | Select-Object -Unique); if ($rodzB.Count -gt 1) { $r.lim = $null }   # v62: różne cele klatek – porównywalne są prawdziwe klatki
            if ($rodzB -contains $true) { $r.real = Get-Welch @($a | ForEach-Object { $_.real }) @($b | ForEach-Object { $_.real }) }
            $plus = 0; $minus = 0; $cz = @()
            foreach ($q in @(@('lat', 0.5, -1, 'opóźnienie {0} ms', '0.0'), @('lim', 3.0, 1, ((Get-EtykietaCelu) + ' {0} pkt %'), '0'), @('real', 3.0, 1, 'prawdziwe klatki {0}', '0'), @('prz', 1.0, -1, 'przycięcia w walce {0}/h', '0.0'))) {
                $w = $r.($q[0]); if (-not $w -or [Math]::Abs($w.t) -lt 2 -or [Math]::Abs($w.d) -lt $q[1]) { continue }
                if ([Math]::Sign($w.d) -eq $q[2]) { $plus++ } else { $minus++ }
                $cz += ($q[3] -f ($(if ($w.d -gt 0) { '+' } else { '−' }) + ([Math]::Abs($w.d)).ToString($q[4], [Globalization.CultureInfo]::InvariantCulture).Replace('.', ',')))
            }
            $r.ocena = $(if ($plus -and $minus) { 'mieszane' } elseif ($plus) { 'lepiej' } elseif ($minus) { 'gorzej' } else { 'bez' })
            $r.opis = $(if ($cz.Count) { $cz -join ', ' } else { '' })
        }
        $wyn.Add($r)
    }
    return $wyn.ToArray()
}
$script:WerdyktNazwy = @{ lepiej = 'lepiej'; gorzej = 'gorzej'; mieszane = 'raz lepiej, raz gorzej'; bez = 'bez różnicy'; malo = 'za mało meczów' }
function Format-Werdykt($W) {
    if ($W.ocena -eq 'malo') { return ('{0} – za mało porównywalnych meczów ({1} przed, {2} po, potrzeba po 5)' -f $W.nazwa, $W.nA, $W.nB) }
    return ('{0} – {1}{2} (mecze: {4} przed, {3} po){5}' -f $W.nazwa, $script:WerdyktNazwy[$W.ocena], $(if ($W.opis) { ': ' + $W.opis } else { '' }), $W.nB, $W.nA, $(if ($W.inne) { ' · w tym samym czasie też: ' + $W.inne } else { '' }))
}
# Werdykty gotowe pierwszy raz (powiadomienie raz na zmianę); przy pierwszym użyciu wcześniejsze zmiany tylko zapamiętane
function Get-NoweWerdykty($Lista) {
    $p = Join-Path $godmodeLocal 'werdykty.json'; $zn = $null
    if (Test-Path $p) { try { $zn = @(([IO.File]::ReadAllText($p) | ConvertFrom-Json) | ForEach-Object { [string]$_ }) } catch {} }
    $got = @(@($Lista) | Where-Object { $_ -and $_.ocena -ne 'malo' }); $nowe = @($(if ($null -ne $zn) { $got | Where-Object { $zn -notcontains $_.klucz } }))
    try { if (-not (Test-Path $godmodeLocal)) { New-Item -ItemType Directory -Force -Path $godmodeLocal | Out-Null }; $wsz = @(@($zn) + @($got | ForEach-Object { $_.klucz }) | Where-Object { $_ } | Select-Object -Unique | Select-Object -Last 60); [IO.File]::WriteAllText($p, (ConvertTo-Json @($wsz) -Compress), $statUtf8) } catch {}
    return $nowe
}
# Czyj to program: nazwa produktu i firma z pliku procesu (raz na proces w sesji, tylko odczyt; nigdy proces gry ani procesy systemowe)
$script:progTla = @{}
function Get-ProgramTla([string]$N) {
    if ($script:progTla.ContainsKey($N)) { return $script:progTla[$N] }
    $wyn = ''
    if ($tloSystem -notcontains $N -and $codProcNames -notcontains $N -and $N -notmatch '^(MsMpEng|MpDefender|TiWorker|TrustedInstaller|Search|PresentMon)') {
        try {
            $sc = ''; foreach ($p in @(Get-Process -Name $N -ErrorAction SilentlyContinue)) { try { $sc = [string]$p.Path } catch {}; if ($sc) { break } }
            if ($sc) {
                $vi = [Diagnostics.FileVersionInfo]::GetVersionInfo($sc); $pr = ([string]$vi.ProductName).Trim(); if (-not $pr) { $pr = ([string]$vi.FileDescription).Trim() }; $fi = (([string]$vi.CompanyName).Trim() -replace ',?\s+(Inc\.?|LLC|Ltd\.?|Corporation|Corp\.?|GmbH|B\.V\.|S\.A\.)$', '')
                if (-not $pr) { $kat = @((Split-Path $sc -Parent) -split '\\' | Where-Object { $_ -and $_ -notmatch '^(bin|current|app-[\d.]+|x64|x86|resources|[\d.]+|Temp|\w:)$' }) | Select-Object -Last 1; $pr = [string]$kat }
                $wyn = $(if ($pr -and $fi -and $pr -notlike "*$fi*") { "$pr, $fi" } elseif ($pr) { $pr } else { $fi }); $wyn = ($wyn -replace '[;|·\[\]\r\n®™]', ' ' -replace '\s{2,}', ' ').Trim(); if ($wyn.Length -gt 48) { $wyn = $wyn.Substring(0, 47).TrimEnd() + '…' }
                if (($wyn -replace '[^A-Za-z0-9]', '') -eq ($N -replace '[^A-Za-z0-9]', '')) { $wyn = '' }
                $script:progTla[$N] = $wyn
            }
        } catch {}
    } else { $script:progTla[$N] = '' }
    return $wyn
}

# =====================================================================================================
# v49 (1.29.0): trend karty, rekordy i serie, karta sesji PNG, stary Discord
# =====================================================================================================
# Karta na tle poprzednich sesji (≥20 min, ostatnie 10): temperatura i czas na limicie mocy rosną z sesji na sesję – kurz, ciepło w pokoju
function Get-TrendKarty($Gpu, [string]$PominPlik = '') {
    if (-not $Gpu -or $null -eq $Gpu.avgT) { return $null }
    $hs = @(Read-HistoriaSesji | Where-Object { [string]$_.plik_lacza -ne $PominPlik -and (ConvertTo-Liczba $_.minuty) -ge 20 -and $null -ne (ConvertTo-Liczba $_.gpu_sr_c) } | Select-Object -Last 10)
    if ($hs.Count -lt 5) { return $null }
    $tZw = Get-Mediana @($hs | ForEach-Object { ConvertTo-Liczba $_.gpu_sr_c })
    $tNaj = @($hs | ForEach-Object { [double](ConvertTo-Liczba $_.gpu_sr_c) } | Sort-Object)[0]
    $lZw = Get-Mediana @($hs | ForEach-Object { ConvertTo-Liczba $_.limit_mocy_proc })
    $tt = [double]$Gpu.avgT; $ll = $(if ($null -ne $Gpu.pwrPct) { [double]$Gpu.pwrPct } else { $null })
    $cieplej = ($tt - $tZw -ge 3); $limWiecej = ($null -ne $ll -and $null -ne $lZw -and $ll - $lZw -ge 5 -and $ll -ge 8)
    $tx = 'karta ' + [int][Math]::Round($tt) + ' °C (zwykle ' + [int][Math]::Round($tZw) + ', najlepiej ' + [int][Math]::Round($tNaj) + ')' + $(if ($null -ne $ll -and $null -ne $lZw) { ' · limit mocy ' + [int][Math]::Round($ll) + '% czasu (zwykle ' + [int][Math]::Round($lZw) + '%)' } else { '' })
    [pscustomobject]@{ st = $(if ($cieplej) { 'warn' } elseif ($limWiecej) { 'info' } else { 'ok' }); tekst = $tx; n = $hs.Count; t = $tt; tZw = $tZw; tNaj = $tNaj; l = $ll; lZw = $lZw
        rodzaj = $(if ($cieplej) { 'temp' } elseif ($limWiecej) { 'moc' } else { '' }); tytul = $(if ($cieplej) { 'Karta cieplejsza niż zwykle' } elseif ($limWiecej) { 'Karta częściej na limicie mocy' } else { '' })   # v50
        rada = $(if ($cieplej) { 'sprawdź chłodzenie: kurz w wylotach i radiatorze, wolne wloty pod laptopem, podstawka, temperatura w pokoju' } elseif ($limWiecej) { 'temperatura w normie, więc to nie kurz ani chłodzenie – karta częściej dochodziła do limitu mocy w cięższych scenach (np. ciężkie mecze)' } else { '' }) }
}
# Rekordy meczów (≥10 min): najwięcej czasu na limicie klatek, najniższe opóźnienie; serie bez przycięć w walce – mecze (≥5 min walki) i sesje
function Get-NoweRekordy([string]$Plik) {
    $wyn = [ordered]@{ lista = @(); najLim = $null; najLat = $null; seriaM = 0; seriaMMax = 0; seriaS = 0; seriaSMax = 0; czysta = $false }
    $lst = New-Object System.Collections.Generic.List[string]
    $mec = @(Read-MeczeHistoria | Where-Object { $_.min -ge 10 })
    $nowe = @($mec | Where-Object { $_.plik -and $_.plik -eq $Plik })
    $t1 = $(if ($nowe.Count) { @($nowe | Sort-Object t)[0].t } else { $null })
    $stare = @($(if ($t1) { $mec | Where-Object { $_.t -lt $t1 } } else { $mec }))
    $bezR = $(if ($nowe.Count) { [bool]$nowe[0].bez } else { (Get-FpsLimit) -eq $script:CelBezFg })   # v62: rekord czasu na celu osobno z generatorem i bez
    $vLim = @($mec | Where-Object { $null -ne $_.lim -and $_.bez -eq $bezR } | Sort-Object lim -Descending); if ($vLim.Count) { $wyn.najLim = $vLim[0] }
    $vLat = @($mec | Where-Object { $null -ne $_.lat -and $_.lat -gt 0 } | Sort-Object lat); if ($vLat.Count) { $wyn.najLat = $vLat[0] }
    if ($nowe.Count -and $stare.Count -ge 5) {
        $sLim = @($stare | Where-Object { $null -ne $_.lim -and $_.bez -eq $bezR } | Sort-Object lim -Descending); $nLim = @($nowe | Where-Object { $null -ne $_.lim -and $_.bez -eq $bezR } | Sort-Object lim -Descending)
        if ($sLim.Count -and $nLim.Count -and [double]$nLim[0].lim -gt [double]$sLim[0].lim) { $lst.Add(('najwięcej czasu na {0}: {1}% (mecz {2:HH:mm}, poprzedni rekord {3}%)' -f (Get-EtykietaCelu), [int][Math]::Round([double]$nLim[0].lim), $nLim[0].t, [int][Math]::Round([double]$sLim[0].lim))) }
        $sLat = @($stare | Where-Object { $null -ne $_.lat -and $_.lat -gt 0 } | Sort-Object lat); $nLat = @($nowe | Where-Object { $null -ne $_.lat -and $_.lat -gt 0 } | Sort-Object lat)
        if ($sLat.Count -and $nLat.Count -and [double]$nLat[0].lat -lt [double]$sLat[0].lat - 0.05) { $lst.Add(('najniższe opóźnienie: {0} ms (mecz {1:HH:mm}, poprzedni rekord {2} ms)' -f (Format-Ms $nLat[0].lat), $nLat[0].t, (Format-Ms $sLat[0].lat))) }
    }
    $w5 = @($mec | Where-Object { $null -ne $_.p50w -and $_.wmin -ge 5 } | Sort-Object t)
    $bieg = 0; $maxPrz = 0; foreach ($x in $w5) { if ([double]$x.p50w -eq 0) { $bieg++ } else { if ($bieg -gt $maxPrz) { $maxPrz = $bieg }; $bieg = 0 } }
    $wyn.seriaM = $bieg; $wyn.seriaMMax = [Math]::Max($bieg, $maxPrz)
    if ($w5.Count -and $w5[-1].plik -eq $Plik -and $bieg -ge 3) { $lst.Add($(if ($bieg -gt $maxPrz) { 'rekordowa seria: ' } else { 'seria: ' }) + $bieg + ' ' + (Get-Odmiana $bieg 'mecz' 'mecze' 'meczów') + ' z rzędu bez przycięć w walce') }
    $hs = @(Read-HistoriaSesji | Where-Object { (ConvertTo-Liczba $_.walka_min) -ge 5 -and $null -ne (ConvertTo-Liczba $_.przyc50_walka) })
    $bS = 0; $maxS = 0; foreach ($x in $hs) { if ((ConvertTo-Liczba $x.przyc50_walka) -eq 0) { $bS++ } else { if ($bS -gt $maxS) { $maxS = $bS }; $bS = 0 } }
    $wyn.seriaS = $bS; $wyn.seriaSMax = [Math]::Max($bS, $maxS)
    if ($hs.Count -and [string]$hs[-1].plik_lacza -eq $Plik -and $bS -ge 1) {
        $wyn.czysta = $true
        $lst.Add('czysta sesja: 0 przycięć w ' + [int][Math]::Round((ConvertTo-Liczba $hs[-1].walka_min)) + ' min walki' + $(if ($bS -ge 2) { ' – ' + $bS + '. z rzędu' + $(if ($bS -gt $maxS) { ' (rekord)' } else { '' }) } else { '' }))
    }
    $wyn.lista = $lst.ToArray()
    return [pscustomobject]$wyn
}
# Stary Discord (Electron: kilka procesów, dużo pamięci) – podpowiedź o nowej, lżejszej wersji Phoenix (Ustawienia Discorda → Phoenix)
function Get-DiscordStary {
    $pp = @(Get-Process -Name Discord -ErrorAction SilentlyContinue); if ($pp.Count -lt 4) { return $null }
    $ws = 0.0; foreach ($p in $pp) { try { $ws += [double]$p.WorkingSet64 } catch {} }
    if ($ws -lt 600MB) { return $null }
    $gb = ([string][Math]::Round($ws / 1GB, 1)).Replace('.', ',')
    [pscustomobject]@{ n = $pp.Count; gb = $gb; tekst = "Discord w starej wersji ($($pp.Count) procesów, $gb GB RAM) – nowa wersja Phoenix jest lżejsza: Ustawienia Discorda → Phoenix (wczesny dostęp)" }
}
# Karta sesji – obraz PNG 1200×630 (×1,5) w stylu paneli: ciemne tło, platyna, obwódka chroma; znak słowny COD GODMODE
$script:kartyDir = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'COD Godmode'
function Get-DaneKartySesji([string]$Plik = '') {
    $hs = @(Read-HistoriaSesji | Where-Object { (ConvertTo-Liczba $_.minuty) -ge 5 })
    $h = $(if ($Plik) { @($hs | Where-Object { [string]$_.plik_lacza -eq $Plik }) | Select-Object -Last 1 } else { $hs | Select-Object -Last 1 })
    if (-not $h) { return $null }
    $t0 = $null; try { $t0 = [datetime]::ParseExact("$($h.data) $($h.start)", 'yyyy-MM-dd HH:mm', $statIc) } catch {}
    if (-not $t0) { return $null }
    $wM = ConvertTo-Liczba $h.walka_min; $wP = ConvertTo-Liczba $h.przyc50_walka
    $mm = @(); $rk = $null
    if ([string]$h.plik_lacza) { $mm = @(Read-MeczeHistoria | Where-Object { $_.plik -eq [string]$h.plik_lacza }); try { $rk = Get-NoweRekordy ([string]$h.plik_lacza) } catch {} }
    $wer = ''; try { $rg = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Uninstall\COD_Godmode'); if ($rg) { try { $wer = [string]$rg.GetValue('DisplayVersion') } finally { $rg.Close() } } } catch {}
    [pscustomobject]@{ t0 = $t0; koniec = [string]$h.koniec; min = (ConvertTo-Liczba $h.minuty); gra = ((@(([string]$h.gra) -split ' \+ ') | Where-Object { $_ -and $_ -ne 'COD HQ' }) -join ' + '); plik = [string]$h.plik_lacza
        cel = (Get-EtykietaCelu $h.fps_limit); lim = (ConvertTo-Liczba $h.fps_limit_proc); lat = (ConvertTo-Liczba $h.opozn_sr); real = (ConvertTo-Liczba $h.fps_prawdz)
        pw = $(if ($null -ne $wP -and $wM -ge 5) { [Math]::Round($wP * 60.0 / $wM, 1) } else { $null }); wMin = $wM; pwN = $wP
        gT = (ConvertTo-Liczba $h.gpu_sr_c); gTMax = (ConvertTo-Liczba $h.gpu_maks_c); limMoc = (ConvertTo-Liczba $h.limit_mocy_proc)
        mecze = $mm; rekordy = $rk; wersja = $wer }
}
function New-KartaSesji([string]$Plik = '', [string]$Wyj = '', $Dane = $null) {
    $D = $(if ($Dane) { $Dane } else { Get-DaneKartySesji $Plik }); if (-not $D) { return $null }
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    $kol = { param([string]$x, [int]$a = 255) $x = $x.TrimStart('#'); [System.Windows.Media.Color]::FromArgb([byte]$a, [Convert]::ToByte($x.Substring(0, 2), 16), [Convert]::ToByte($x.Substring(2, 2), 16), [Convert]::ToByte($x.Substring(4, 2), 16)) }
    $pd = { param([string]$x, [int]$a = 255) $b = New-Object System.Windows.Media.SolidColorBrush((& $kol $x $a)); $b.Freeze(); $b }
    $barwy = @{ ok = '2EE66B'; warn = 'FFC400'; crit = 'FF4D4D'; off = '9D9D9D'; ak = 'D9DCE1'; temp = 'D9DCE1' }
    $famT = New-Object System.Windows.Media.FontFamily('Segoe UI Variable Display'); $famX = New-Object System.Windows.Media.FontFamily('Segoe UI Variable Text'); $famV = $famT
    $W = 1200; $H = 630; $L = 64; $R = 1136
    $cv = New-Object System.Windows.Controls.Canvas; $cv.Width = $W; $cv.Height = $H; $cv.ClipToBounds = $true
    $bg = New-Object System.Windows.Media.LinearGradientBrush((& $kol '15161B'), (& $kol '0B0C10'), 60.0); $cv.Background = $bg
    $glow = New-Object System.Windows.Shapes.Rectangle; $glow.Width = $W; $glow.Height = $H
    $rg2 = New-Object System.Windows.Media.RadialGradientBrush; $rg2.Center = '0.95,0.02'; $rg2.GradientOrigin = '0.95,0.02'; $rg2.RadiusX = 0.62; $rg2.RadiusY = 1.0
    $rg2.GradientStops.Add((New-Object System.Windows.Media.GradientStop((& $kol 'A5A0FF' 22), 0.0))); $rg2.GradientStops.Add((New-Object System.Windows.Media.GradientStop((& $kol 'A5A0FF' 0), 1.0))); $glow.Fill = $rg2; [void]$cv.Children.Add($glow)
    $dodaj = { param($el, [double]$x, [double]$y) [System.Windows.Controls.Canvas]::SetLeft($el, $x); [System.Windows.Controls.Canvas]::SetTop($el, $y); [void]$cv.Children.Add($el) }
    $tekst = { param([string]$t, $fam, [double]$sz, [string]$c, [int]$a = 255, [string]$wg = 'Normal') $tb = New-Object System.Windows.Controls.TextBlock; $tb.Text = (Tr $t); $tb.FontFamily = $fam; $tb.FontSize = $sz; $tb.Foreground = (& $pd $c $a); $tb.FontWeight = $wg; $tb }
    $szer = { param($el) $el.Measure((New-Object System.Windows.Size([double]::PositiveInfinity, [double]::PositiveInfinity))); $el.DesiredSize.Width }
    $f1 = { param($v) if ($null -eq $v) { '—' } else { ([string][Math]::Round([double]$v, 1)).Replace('.', ',') } }
    # v52: obwódka chroma (poświata + linia)
    $chB = New-Object System.Windows.Media.LinearGradientBrush; $chB.StartPoint = '0,1'; $chB.EndPoint = '1,0'; $iC = 0
    foreach ($cC in '7FD8FF', 'A5A0FF', 'F0A0DC', 'FFC79A', 'D9F2A0', '8FE8CF') { $chB.GradientStops.Add((New-Object System.Windows.Media.GradientStop((& $kol $cC 170), ($iC / 5.0)))); $iC++ }
    foreach ($wC in @(@(22, 0.22, 26), @(3, 1.0, 0))) {
        $rC = New-Object System.Windows.Controls.Border; $rC.Width = $W; $rC.Height = $H; $rC.BorderBrush = $chB; $rC.BorderThickness = $wC[0]; $rC.Opacity = $wC[1]
        if ($wC[2]) { $eC = New-Object System.Windows.Media.Effects.BlurEffect; $eC.Radius = $wC[2]; $rC.Effect = $eC }
        & $dodaj $rC 0 0
    }
    # nagłówek: ikona, tytuł, podtytuł
    $ikP = Join-Path $PSScriptRoot 'ikony\godmode_256.png'
    if (Test-Path $ikP) { try { $bi = New-Object System.Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.CacheOption = 'OnLoad'; $bi.UriSource = New-Object Uri($ikP); $bi.EndInit(); $bi.Freeze(); $im = New-Object System.Windows.Controls.Image; $im.Source = $bi; $im.Width = 64; $im.Height = 64; & $dodaj $im $L 54 } catch {} }
    # v52: znak słowny (własny rysunek z linii, bez czcionki)
    $zn = New-Object System.Windows.Shapes.Path; $zn.Data = [System.Windows.Media.Geometry]::Parse('M67,10.5 A36,36 0 1 0 67,61.5 M130,0 A36,36 0 1 1 129.9,0 Z M193,0 H213 A36,36 0 0 1 213,72 H193 M372.4,10.5 A36,36 0 1 0 383,36 H353 M446,0 A36,36 0 1 1 445.9,0 Z M509,0 H529 A36,36 0 0 1 529,72 H509 M592,72 V0 L626,42 L660,0 V72 M723,0 A36,36 0 1 1 722.9,0 Z M786,0 H806 A36,36 0 0 1 806,72 H786 M869,0 H915 M869,36 H915 M869,72 H915'); $zn.Stroke = (& $pd 'F2F3F5'); $zn.StrokeThickness = 11; $zn.StrokeStartLineCap = 'Round'; $zn.StrokeEndLineCap = 'Round'; $zn.StrokeLineJoin = 'Round'
    $zn.LayoutTransform = New-Object System.Windows.Media.ScaleTransform(0.4, 0.4); & $dodaj $zn ($L + 84) 57
    $czas = $(if ($D.min -ge 60) { [string][int][Math]::Floor($D.min / 60) + ' h ' + ([int]($D.min % 60)).ToString('00') + ' min' } else { [string][int]$D.min + ' min' })
    $pod = (@($(if ($D.gra) { $D.gra.ToUpper() }), $D.t0.ToString('dd.MM.yyyy'), ($D.t0.ToString('HH:mm') + $(if ($D.koniec) { '–' + $D.koniec } else { '' })), $czas) | Where-Object { $_ }) -join '  ·  '
    $tb = & $tekst $pod $famX 19 'FFFFFF' 165; & $dodaj $tb ($L + 86) 98
    # plakietka: czysta sesja / nowy rekord
    $rk = $D.rekordy; $nowyRek = ($rk -and @($rk.lista | Where-Object { $_ -match '^(najwięcej|najniższe|rekordowa)' }).Count)
    $pl = $(if ($null -ne $D.pw -and $D.pw -eq 0) { @('CZYSTA SESJA', $barwy.ok) } elseif ($nowyRek) { @('NOWY REKORD', $barwy.ak) } else { $null })
    if ($pl) {
        $bd = New-Object System.Windows.Controls.Border; $bd.CornerRadius = 15; $bd.Padding = '16,5,16,6'; $bd.Background = (& $pd $pl[1] 38); $bd.BorderBrush = (& $pd $pl[1] 200); $bd.BorderThickness = 1.5
        $bd.Child = (& $tekst $pl[0] $famX 16 $pl[1] 255 'SemiBold'); $wb = & $szer $bd; & $dodaj $bd ($R - $wb) 66
    }
    # kafle
    $st = { param($v, [double]$ok, [double]$warn, [switch]$Mniej) if ($null -eq $v) { 'off' } elseif ($Mniej) { if ($v -lt $ok) { 'ok' } elseif ($v -lt $warn) { 'warn' } else { 'crit' } } else { if ($v -ge $ok) { 'ok' } elseif ($v -ge $warn) { 'warn' } else { 'crit' } } }
    $kafle = @(
        @{ l = ('Czas na ' + [string]$D.cel); v = $(if ($null -ne $D.lim) { [string][int][Math]::Round($D.lim) } else { '—' }); u = '%'; c = $barwy[(& $st $D.lim 70 40)]; s = $(if ($null -ne $D.real) { 'prawdziwe klatki ' + [int][Math]::Round($D.real) + '/s' } else { 'limit klatek w meczach' }) },
        @{ l = 'Opóźnienie PC'; v = (& $f1 $D.lat); u = 'ms'; c = $barwy.ak; s = 'średnio w meczach' },
        @{ l = 'Przycięcia w walce'; v = $(if ($null -ne $D.pw) { & $f1 $D.pw } else { '—' }); u = '/h'; c = $barwy[(& $st $D.pw 3 12 -Mniej)]; s = $(if ($null -ne $D.pwN -and $D.wMin) { [string][int]$D.pwN + ' w ' + [int][Math]::Round($D.wMin) + ' min walki' } else { 'brak minut walki' }) },
        @{ l = 'Karta graficzna'; v = $(if ($null -ne $D.gT) { [string][int][Math]::Round($D.gT) } else { '—' }); u = '°C'; c = $barwy.temp; s = (@($(if ($null -ne $D.gTMax) { 'maks. ' + [int]$D.gTMax + ' °C' }), $(if ($null -ne $D.limMoc) { 'limit ' + [int]$D.limMoc + '%' })) | Where-Object { $_ }) -join ' · ' }
    )
    $kw = ($R - $L - 3 * 24) / 4
    for ($i = 0; $i -lt 4; $i++) {
        $k = $kafle[$i]; $x = $L + $i * ($kw + 24)
        $bd = New-Object System.Windows.Controls.Border; $bd.Width = $kw; $bd.Height = 212; $bd.CornerRadius = 14; $bd.Background = (& $pd 'FFFFFF' 11); $bd.BorderBrush = (& $pd 'FFFFFF' 22); $bd.BorderThickness = 1; & $dodaj $bd $x 164
        $pas = New-Object System.Windows.Shapes.Rectangle; $pas.Width = 44; $pas.Height = 4; $pas.RadiusX = 2; $pas.RadiusY = 2; $pas.Fill = (& $pd $k.c); & $dodaj $pas ($x + 24) 186
        $tb = & $tekst $k.l $famX 15.5 'FFFFFF' 160 'SemiBold'; $tb.Width = $kw - 40; $tb.TextTrimming = 'CharacterEllipsis'; & $dodaj $tb ($x + 24) 202
        $tv = New-Object System.Windows.Controls.TextBlock; $tv.FontFamily = $famV; $tv.Foreground = (& $pd 'FFFFFF')
        $r1 = New-Object System.Windows.Documents.Run((Tr ([string]$k.v))); $r1.FontSize = 74; $r1.FontWeight = 'SemiBold'; $tv.Inlines.Add($r1)
        $r2 = New-Object System.Windows.Documents.Run(' ' + $k.u); $r2.FontSize = 24; $r2.Foreground = (& $pd 'FFFFFF' 165); $tv.Inlines.Add($r2); & $dodaj $tv ($x + 21) 226
        $tb = & $tekst $k.s $famX 15.5 'FFFFFF' 145; $tb.Width = $kw - 44; $tb.TextTrimming = 'CharacterEllipsis'; & $dodaj $tb ($x + 24) 334
    }
    # v52: rajdy jako słupki (wysokość = czas na limicie klatek)
    $mm = @($D.mecze | Sort-Object t | Select-Object -Last 9)
    $tb = & $tekst ('Czas na ' + [string]$D.cel + ' w meczach') $famX 15 'FFFFFF' 150 'SemiBold'; & $dodaj $tb $L 414
    if ($mm.Count) {
        for ($i = 0; $i -lt $mm.Count; $i++) {
            $m = $mm[$i]; $x = $L + $i * 60; $lM = $(if ($null -ne $m.lim) { [Math]::Max(0.0, [Math]::Min(100.0, [double]$m.lim)) } else { 0.0 }); $hM = [Math]::Max(3.0, 56.0 * $lM / 100.0)
            $bd = New-Object System.Windows.Controls.Border; $bd.Width = 24; $bd.Height = $hM; $bd.CornerRadius = '3,3,0,0'; $bd.Background = (& $pd 'C9CDD4'); & $dodaj $bd ($x + 15) (494 - $hM)
            $tv = & $tekst $(if ($null -ne $m.lim) { [string][int][Math]::Round($m.lim) + '%' } else { '—' }) $famV 15 'FFFFFF' 235 'SemiBold'; $tv.Width = 54; $tv.TextAlignment = 'Center'; & $dodaj $tv $x 498
            $tg = & $tekst $m.t.ToString('HH:mm') $famX 13 'FFFFFF' 140; $tg.Width = 54; $tg.TextAlignment = 'Center'; & $dodaj $tg $x 519
        }
    } else { $tb = & $tekst 'mecze ≥5 min pojawią się tutaj po sesji z meczami' $famX 16 'FFFFFF' 120; & $dodaj $tb $L 450 }
    # rekordy i serie
    $xr = 660; $tb = & $tekst 'Rekordy i serie' $famX 15 'FFFFFF' 150 'SemiBold'; & $dodaj $tb $xr 414
    $lin = @(); if ($rk) { $lin = @($rk.lista | Select-Object -First 3) }
    if (-not $lin.Count -and $rk) {
        if ($rk.najLim) { $lin += ('rekord ' + $D.cel + ': ' + [int][Math]::Round([double]$rk.najLim.lim) + '% (' + $rk.najLim.t.ToString('dd.MM') + ')') }
        if ($rk.najLat) { $lin += ('rekord opóźnienia: ' + (Format-Ms $rk.najLat.lat) + ' ms (' + $rk.najLat.t.ToString('dd.MM') + ')') }
        if ($rk.seriaMMax -ge 2) { $lin += ('najdłuższa seria bez przycięć w walce: ' + $rk.seriaMMax + ' ' + (Get-Odmiana ([int]$rk.seriaMMax) 'mecz' 'mecze' 'meczów')) }
        $nowe = $false
    } else { $nowe = $true }
    $y = 442
    foreach ($ln in $lin) {
        $tg = & $tekst $(if ($nowe) { '★' } else { '·' }) $famV 18 $(if ($nowe) { $barwy.ak } else { 'FFFFFF' }) $(if ($nowe) { 255 } else { 120 }); & $dodaj $tg $xr ($y - 1)
        if ($y -gt 528) { break }
        $ln = $ln -replace ' \(mecz \d\d:\d\d, poprzedni rekord ([^)]+)\)', ' (było $1)'
        $tb = & $tekst ($ln.Substring(0, 1).ToUpper() + $ln.Substring(1)) $famX 17 'FFFFFF' $(if ($nowe) { 235 } else { 175 }); $tb.Width = $R - $xr - 26; $tb.TextWrapping = 'Wrap'; $tb.MaxHeight = 50; & $dodaj $tb ($xr + 26) $y
        $tb.Measure((New-Object System.Windows.Size(($R - $xr - 26), [double]::PositiveInfinity))); $y += [Math]::Min(50, $tb.DesiredSize.Height) + 10
    }
    if (-not $lin.Count) { $tb = & $tekst 'pierwsze rekordy po kilku meczach' $famX 16 'FFFFFF' 120; & $dodaj $tb $xr 450 }
    # stopka
    $li = New-Object System.Windows.Shapes.Rectangle; $li.Width = $R - $L; $li.Height = 1; $li.Fill = (& $pd 'FFFFFF' 26); & $dodaj $li $L 552
    $tb = & $tekst ('COD GODMODE' + $(if ($D.wersja) { ' ' + $D.wersja } else { '' })) $famX 15 'FFFFFF' 135 'SemiBold'; & $dodaj $tb $L 570
    $tb = & $tekst 'wynik z czarnej skrzynki trybu gry' $famX 15 'FFFFFF' 105; $wt = & $szer $tb; & $dodaj $tb ($R - $wt) 570
    # render 1,5× (1800×945)
    [System.Windows.Media.TextOptions]::SetTextRenderingMode($cv, 'Grayscale')
    $cv.Measure((New-Object System.Windows.Size($W, $H))); $cv.Arrange((New-Object System.Windows.Rect(0, 0, $W, $H))); $cv.UpdateLayout()
    $sk2 = 1.5; $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap([int]($W * $sk2), [int]($H * $sk2), [double](96 * $sk2), [double](96 * $sk2), [System.Windows.Media.PixelFormats]::Pbgra32); $rtb.Render($cv)   # przecinek wiąże mocniej niż mnożenie – nawiasy przy dpi
    if (-not $Wyj) {
        if (-not (Test-Path $script:kartyDir)) { New-Item -ItemType Directory -Force -Path $script:kartyDir | Out-Null }
        $Wyj = Join-Path $script:kartyDir ('Karta_sesji_' + $D.t0.ToString('yyyy-MM-dd_HHmm') + '.png')
    }
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
    $fs = [IO.File]::Create($Wyj); try { $enc.Save($fs) } finally { $fs.Dispose() }
    try { if ((Split-Path $Wyj -Parent) -eq $script:kartyDir) { @(Get-ChildItem $script:kartyDir -Filter 'Karta_sesji_*.png' -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -Skip 30) | ForEach-Object { Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue } } } catch {}   # 30 ostatnich
    return $Wyj
}
# Karta do schowka: obraz i plik (Discord wkleja plik PNG – bez utraty jakości)
function Copy-KartaDoSchowka([string]$Plik) {
    if (-not $Plik -or -not (Test-Path $Plik)) { return $false }
    try {
        Add-Type -AssemblyName PresentationCore, WindowsBase
        $bi = New-Object System.Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.CacheOption = 'OnLoad'; $bi.UriSource = New-Object Uri($Plik); $bi.EndInit(); $bi.Freeze()
        $do = New-Object System.Windows.DataObject; $do.SetImage($bi)
        $fl = New-Object System.Collections.Specialized.StringCollection; [void]$fl.Add($Plik); $do.SetFileDropList($fl)
        [System.Windows.Clipboard]::SetDataObject($do, $true); return $true
    } catch { return $false }
}

# =====================================================================================================
# v51 (1.30.0): profile grafiki jednym kliknięciem – tylko tryb DLSS (generator klatek, Reflex i reszta wzorca bez zmian)
# =====================================================================================================
$script:ProfileGrafiki = @(
    [ordered]@{ id = 'opoznienie'; nazwa = 'Opóźnienie'; opis = 'DLSS Ultra Performance – niższe opóźnienie i więcej prawdziwych klatek'; zmiany = [ordered]@{ 'DLSSPerfModeMP@0' = 'Ultra Performance' } },
    [ordered]@{ id = 'balans'; nazwa = 'Balans'; opis = 'DLSS Maximum Performance – ładniejszy obraz, opóźnienie ok. 2 ms wyższe'; zmiany = [ordered]@{ 'DLSSPerfModeMP@0' = 'Maximum Performance' } }
)
function Get-ProfilGrafiki {   # aktywny profil według wzorca; id '' = własne ustawienie; $null = wzorzec bez trybu DLSS
    $wzP = Join-Path $PSScriptRoot 'COD_wzorzec.json'; if (-not (Test-Path $wzP)) { return $null }
    $wz = $null; try { $wz = [IO.File]::ReadAllText($wzP) | ConvertFrom-Json } catch { return $null }
    if (-not $wz -or -not $wz.ustawienia -or -not $wz.ustawienia.PSObject.Properties['DLSSPerfModeMP@0']) { return $null }
    $dl = [string]$wz.ustawienia.'DLSSPerfModeMP@0'
    foreach ($pr in $script:ProfileGrafiki) {
        $zg = $true; foreach ($kl in @($pr.zmiany.Keys)) { if ([string]$wz.ustawienia.$kl -ne [string]$pr.zmiany[$kl]) { $zg = $false } }
        if ($zg) { return [pscustomobject]@{ id = $pr.id; nazwa = $pr.nazwa; opis = $pr.opis; dlss = $dl } }
    }
    return [pscustomobject]@{ id = ''; nazwa = 'własny'; opis = ''; dlss = $dl }
}
function Set-ProfilGrafiki([string]$Id) {   # zmienia wzorzec (kopia poprzedniego w _kopie_zapasowe); do gry – Kontrola (Graj przy starcie albo „Popraw teraz”)
    $pr = @($script:ProfileGrafiki | Where-Object { $_.id -eq $Id })[0]; if (-not $pr) { return 'nieznany profil' }
    if (Get-TestAB) { return 'trwa test A/B – najpierw go zakończ' }
    $wzP = Join-Path $PSScriptRoot 'COD_wzorzec.json'; if (-not (Test-Path $wzP)) { return 'brak wzorca' }
    try {
        $kd = Join-Path $PSScriptRoot '_kopie_zapasowe'; if (-not (Test-Path $kd)) { New-Item -ItemType Directory -Force -Path $kd | Out-Null }
        Copy-Item $wzP (Join-Path $kd ('COD_wzorzec.json.backup_' + (Get-Date).ToString('yyyyMMdd_HHmmss') + '_profil')) -Force
        $wz = [IO.File]::ReadAllText($wzP) | ConvertFrom-Json
        foreach ($kl in @($pr.zmiany.Keys)) { if ($wz.ustawienia.PSObject.Properties[$kl]) { $wz.ustawienia.$kl = [string]$pr.zmiany[$kl] } else { $wz.ustawienia | Add-Member -NotePropertyName $kl -NotePropertyValue ([string]$pr.zmiany[$kl]) } }
        [IO.File]::WriteAllText($wzP, ($wz | ConvertTo-Json -Depth 4), $statUtf8)
        Stat-Log ('Profil grafiki: ' + $pr.nazwa + ' (' + ((@($pr.zmiany.Keys) | ForEach-Object { $_ + ' = ' + $pr.zmiany[$_] }) -join ', ') + ')')
        return $pr.nazwa
    } catch { return 'Błąd' }
}

# v61 (2.0.0): Autopilot, Diagnoza, Strażnik aktualizacji
try { $apMod = Join-Path $PSScriptRoot 'Autopilot_COD.ps1'; if (Test-Path $apMod) { . $apMod } } catch { Stat-Log ('Autopilot: moduł niedostępny – ' + $_.Exception.Message) }
