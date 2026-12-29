# Raport_COD.ps1 – raport sesji trybu gry: lokalna strona w stylu MW4 (łącze, GPU, historia sesji, benchmarki), offline.
# Uruchamiany z menu w zasobniku („Raport sesji”) i automatycznie po każdej sesji.
# Wynik: 07_Call_of_Duty_MW4\Raport_sesji_COD.html. Autor: claude-opus-5-5, 6.11.2026 (v6), 7.11.2026 (v7: Doradca; v8: klatki, procesor w tle)

param([switch]$Otworz, [string]$Kotwica, [switch]$PrzeliczMecze, [string]$Znacznik)   # v26: -Kotwica 'm=<plik łącza>&nr=<mecz>' albo 's-tyg' – raport otwarty od razu w tym miejscu

try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal' } catch {}
$utf8 = New-Object System.Text.UTF8Encoding($false)
$log = Join-Path $PSScriptRoot 'Graj_COD.log'
function Log($t) { try { [IO.File]::AppendAllText($log, ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $t) + "`r`n", $utf8) } catch {} }
. (Join-Path $PSScriptRoot 'Statystyki_COD.ps1')

try { Initialize-HistoriaSesji $log } catch {}
try { Initialize-HistoriaBench } catch {}

# --- JSON (własny, szybki; bez ConvertTo-Json, które w PowerShell 5.1 jest wolne przy dużych tablicach) ---
function Get-JsStr([string]$s) { '"' + $s.Replace('\', '\\').Replace('"', '\"').Replace("`r", '\r').Replace("`n", '\n').Replace("`t", '\t').Replace('<', '<') + '"' }
function Add-Js($sb, $v) {
    if ($null -eq $v) { [void]$sb.Append('null'); return }
    if ($v -is [string]) { [void]$sb.Append((Get-JsStr $v)); return }
    if ($v -is [bool]) { [void]$sb.Append($(if ($v) { 'true' } else { 'false' })); return }
    if ($v -is [ValueType]) { [void]$sb.Append(([double]$v).ToString('R', $statIc)); return }
    if ($v -is [System.Collections.IDictionary]) {
        [void]$sb.Append('{'); $first = $true
        foreach ($k in $v.Keys) { if (-not $first) { [void]$sb.Append(',') }; $first = $false; [void]$sb.Append((Get-JsStr ([string]$k))).Append(':'); Add-Js $sb $v[$k] }
        [void]$sb.Append('}'); return
    }
    if ($v -is [System.Collections.IEnumerable]) {
        [void]$sb.Append('['); $first = $true
        foreach ($x in $v) {
            if (-not $first) { [void]$sb.Append(',') }; $first = $false
            if ($null -eq $x) { [void]$sb.Append('null') }
            elseif ($x -is [ValueType] -and -not ($x -is [bool])) { [void]$sb.Append(([double]$x).ToString('R', $statIc)) }
            else { Add-Js $sb $x }
        }
        [void]$sb.Append(']'); return
    }
    [void]$sb.Append((Get-JsStr ([string]$v)))
}

function ConvertTo-SesjaJs($r) {
    @{ data = [string]$r.data; start = [string]$r.start; koniec = [string]$r.koniec; min = (ConvertTo-Liczba $r.minuty); gra = [string]$r.gra; wynik = [string]$r.wynik
       ping = (ConvertTo-Liczba $r.ping_sr); pingMax = (ConvertTo-Liczba $r.ping_maks); ant = (ConvertTo-Liczba $r.antena_sr)
       przerwy = (ConvertTo-Liczba $r.przerwy); przerwyS = (ConvertTo-Liczba $r.przerwy_s); skoki = (ConvertTo-Liczba $r.skoki)
       gT = (ConvertTo-Liczba $r.gpu_sr_c); gTMax = (ConvertTo-Liczba $r.gpu_maks_c); gW = (ConvertTo-Liczba $r.gpu_sr_w); gWMax = (ConvertTo-Liczba $r.gpu_maks_w)
       gMhz = (ConvertTo-Liczba $r.gpu_sr_mhz); limMoc = (ConvertTo-Liczba $r.limit_mocy_proc); limTemp = (ConvertTo-Liczba $r.limit_temp_proc); gU = (ConvertTo-Liczba $r.gpu_obc_proc); gFull = (ConvertTo-Liczba $r.gpu_pelne_proc)
       cT = (ConvertTo-Liczba $r.cpu_sr_proc); cM = (ConvertTo-Liczba $r.cpu_rdzen_proc); cHot = (ConvertTo-Liczba $r.cpu_rdzen90_proc); cMhz = (ConvertTo-Liczba $r.cpu_p_mhz)
       bench = [string]$r.benchmark; plik = [string]$r.plik_lacza
       fps = (ConvertTo-Liczba $r.fps_sr); fLow = (ConvertTo-Liczba $r.fps_low1); fLow01 = (ConvertTo-Liczba $r.fps_low01); p25 = (ConvertTo-Liczba $r.przyc25); p50 = (ConvertTo-Liczba $r.przyc50)
       p50g = (ConvertTo-Liczba $r.przyc50_gra); graMin = (ConvertTo-Liczba $r.gra_min); cPr = (ConvertTo-Liczba $r.cpu_praca_mhz); cLim = (ConvertTo-Liczba $r.cpu_limit_proc)   # v18: przycięcia w samej grze, zegar pracujących rdzeni P, limit CPU
       p50m = (ConvertTo-Liczba $r.przyc50_mecze); mMin = (ConvertTo-Liczba $r.mecze_min)   # v20: przycięcia w meczach (historia v18)
       p50w = (ConvertTo-Liczba $r.przyc50_walka); wMin = (ConvertTo-Liczba $r.walka_min)   # v36: przycięcia w walce (historia v46)
       fLim = (ConvertTo-Liczba $r.fps_limit); fLimP = (ConvertTo-Liczba $r.fps_limit_proc); tlo = [string]$r.cpu_tlo; tloSk = $(if ($r.PSObject.Properties['tlo_skoki']) { [string]$r.tlo_skoki } else { '' })   # v32
       lat = (ConvertTo-Liczba $r.opozn_sr); lat99 = (ConvertTo-Liczba $r.opozn_99); fReal = (ConvertTo-Liczba $r.fps_prawdz) }   # v11: opóźnienie PC (Reflex) w meczu
}

# Przebieg sesji z pomiarów łącza (co 5 s), zagęszczony do maks. $Max punktów: ping = maksimum w przedziale (skoki zostają widoczne)
function Get-SeriaZCsv([string]$Path, [int]$Max = 1200) {
    $d0 = Get-DataZPliku (Split-Path $Path -Leaf); if (-not $d0) { return $null }
    $lines = [IO.File]::ReadAllLines($Path)
    $lT  = New-Object System.Collections.Generic.List[double]
    $lP  = New-Object System.Collections.Generic.List[object]; $lA  = New-Object System.Collections.Generic.List[object]
    $lGT = New-Object System.Collections.Generic.List[object]; $lGW = New-Object System.Collections.Generic.List[object]
    $lGC = New-Object System.Collections.Generic.List[object]; $lLM = New-Object System.Collections.Generic.List[int]
    $lGU = New-Object System.Collections.Generic.List[object]; $lCT = New-Object System.Collections.Generic.List[object]; $lCM = New-Object System.Collections.Generic.List[object]
    $lFP = New-Object System.Collections.Generic.List[object]; $lFL = New-Object System.Collections.Generic.List[object]; $lFH = New-Object System.Collections.Generic.List[object]
    $lLT = New-Object System.Collections.Generic.List[object]; $lRF = New-Object System.Collections.Generic.List[object]   # v13: opóźnienie, prawdziwe klatki
    $day = $d0.Date; $prevT = $null
    for ($i = 1; $i -lt $lines.Count; $i++) {
        $kol = $lines[$i].Split(';'); if ($kol.Count -lt 3) { continue }
        $czas = [TimeSpan]::Zero; if (-not [TimeSpan]::TryParse($kol[0], [ref]$czas)) { continue }
        if ($null -ne $prevT -and $czas -lt $prevT) { $day = $day.AddDays(1) }
        $prevT = $czas
        $lT.Add([double]([DateTimeOffset]($day + $czas)).ToUnixTimeMilliseconds())
        $lP.Add((ConvertTo-Liczba $kol[2])); $lA.Add((ConvertTo-Liczba $kol[1]))
        $vT = $null; $vW = $null; $vC = $null; $flagi = 0
        if ($kol.Count -ge 8) {
            $vT = ConvertTo-Liczba $kol[3]; $vW = ConvertTo-Liczba $kol[4]; $vC = ConvertTo-Liczba $kol[5]
            if ($null -ne $vT -and $vT -lt 0) { $vT = $null }; if ($null -ne $vW -and $vW -lt 0) { $vW = $null }; if ($null -ne $vC -and $vC -lt 0) { $vC = $null }
            if ($kol[7] -match 'moc') { $flagi = $flagi -bor 1 }; if ($kol[7] -match 'temp') { $flagi = $flagi -bor 2 }
        }
        $lGT.Add($vT); $lGW.Add($vW); $lGC.Add($vC); $lLM.Add($flagi)
        $lGU.Add($(if ($kol.Count -ge 8) { ConvertTo-Liczba $kol[6] } else { $null }))
        $lCT.Add($(if ($kol.Count -ge 11) { ConvertTo-Liczba $kol[8] } else { $null })); $lCM.Add($(if ($kol.Count -ge 11) { ConvertTo-Liczba $kol[9] } else { $null }))
        $lFP.Add($(if ($kol.Count -ge 15) { ConvertTo-Liczba $kol[12] } else { $null })); $lFL.Add($(if ($kol.Count -ge 15) { ConvertTo-Liczba $kol[13] } else { $null })); $lFH.Add($(if ($kol.Count -ge 15) { ConvertTo-Liczba $kol[14] } else { $null }))   # v8: klatki
        $lLT.Add($(if ($kol.Count -ge 16) { ConvertTo-Liczba $kol[15] } else { $null })); $lRF.Add($(if ($kol.Count -ge 17) { ConvertTo-Liczba $kol[16] } else { $null }))   # v13
    }
    $n = $lT.Count; if ($n -eq 0) { return $null }
    $k = [Math]::Max(1, [int][Math]::Ceiling($n / [double]$Max))
    $o = @{ t = New-Object System.Collections.ArrayList; p = New-Object System.Collections.ArrayList; a = New-Object System.Collections.ArrayList
            o = New-Object System.Collections.ArrayList; gt = New-Object System.Collections.ArrayList; gw = New-Object System.Collections.ArrayList
            gc = New-Object System.Collections.ArrayList; lim = New-Object System.Collections.ArrayList
            gu = New-Object System.Collections.ArrayList; ct = New-Object System.Collections.ArrayList; cm = New-Object System.Collections.ArrayList
            fp = New-Object System.Collections.ArrayList; fl = New-Object System.Collections.ArrayList; fh = New-Object System.Collections.ArrayList
            lt = New-Object System.Collections.ArrayList; rf = New-Object System.Collections.ArrayList }
    for ($i = 0; $i -lt $n; $i += $k) {
        $j2 = [Math]::Min($n, $i + $k)
        $mP = $null; $mA = $null; $brak = 0; $sT = 0.0; $nT = 0; $sW = 0.0; $nW = 0; $sC = 0.0; $nC = 0; $fl = 0
        $sGU = 0.0; $nGU = 0; $sCT = 0.0; $nCT = 0; $sCM = 0.0; $nCM = 0; $sFP = 0.0; $nFP = 0; $mFL = $null; $sFH = 0; $nFH = 0; $sLT = 0.0; $nLT = 0; $sRF = 0.0; $nRF = 0
        for ($j = $i; $j -lt $j2; $j++) {
            $v = $lP[$j]; if ($null -eq $v) { $brak = 1 } elseif ($null -eq $mP -or $v -gt $mP) { $mP = $v }
            $v = $lA[$j]; if ($null -ne $v -and ($null -eq $mA -or $v -gt $mA)) { $mA = $v }
            $v = $lGT[$j]; if ($null -ne $v) { $sT += $v; $nT++ }
            $v = $lGW[$j]; if ($null -ne $v) { $sW += $v; $nW++ }
            $v = $lGC[$j]; if ($null -ne $v) { $sC += $v; $nC++ }
            $fl = $fl -bor $lLM[$j]
            $v = $lGU[$j]; if ($null -ne $v) { $sGU += $v; $nGU++ }
            $v = $lCT[$j]; if ($null -ne $v) { $sCT += $v; $nCT++ }
            $v = $lCM[$j]; if ($null -ne $v) { $sCM += $v; $nCM++ }
            $v = $lFP[$j]; if ($null -ne $v -and $v -gt 0) { $sFP += $v; $nFP++ }
            $v = $lFL[$j]; if ($null -ne $v -and $v -gt 0 -and ($null -eq $mFL -or $v -lt $mFL)) { $mFL = $v }
            $v = $lFH[$j]; if ($null -ne $v) { $sFH += $v; $nFH++ }
            $v = $lLT[$j]; if ($null -ne $v -and $v -gt 0) { $sLT += $v; $nLT++ }
            $v = $lRF[$j]; if ($null -ne $v -and $v -gt 0) { $sRF += $v; $nRF++ }
        }
        [void]$o.t.Add($lT[$i]); [void]$o.p.Add($mP); [void]$o.a.Add($mA); [void]$o.o.Add($brak)
        [void]$o.gt.Add($(if ($nT) { [Math]::Round($sT / $nT, 1) } else { $null }))
        [void]$o.gw.Add($(if ($nW) { [Math]::Round($sW / $nW) } else { $null }))
        [void]$o.gc.Add($(if ($nC) { [Math]::Round($sC / $nC) } else { $null }))
        [void]$o.lim.Add($fl)
        [void]$o.gu.Add($(if ($nGU) { [Math]::Round($sGU / $nGU) } else { $null }))
        [void]$o.ct.Add($(if ($nCT) { [Math]::Round($sCT / $nCT) } else { $null }))
        [void]$o.cm.Add($(if ($nCM) { [Math]::Round($sCM / $nCM) } else { $null }))
        [void]$o.fp.Add($(if ($nFP) { [Math]::Round($sFP / $nFP) } else { $null })); [void]$o.fl.Add($mFL); [void]$o.fh.Add($(if ($nFH) { $sFH } else { $null }))
        [void]$o.lt.Add($(if ($nLT) { [Math]::Round($sLT / $nLT, 1) } else { $null })); [void]$o.rf.Add($(if ($nRF) { [Math]::Round($sRF / $nRF) } else { $null }))
    }
    return $o
}

# v51 (29.12.2026, 2.0.3): sesje bez generatora klatek – rajdy rozpoznawane po obciążeniu procesora przez grę, cel 120 FPS zamiast limitu gry;
#      wyniki z generatorem i bez niego nie są mieszane.
# v50 (27.12.2026, 1.34.3): ponowienie zapisu raportu, gdy plik jest chwilowo zajęty.
# v49 (25.12.2026, 1.34.1): plakietka 240 Hz żółta poniżej 70% (jak kafle), karta na limicie przy klatkach w normie = informacja.
# v48 (24.12.2026, 1.33.3): uzupełnianie historii meczów po przerwanych sesjach; awaria w lobby.
# v47 (23.12.2026, 1.33.1): zmiany instancji w DMZ osobno na liście rajdów i poza ich liczbą.
# v46 (23.12.2026, 1.33.0): tabela „Awarie gry · co się powtarza”, słownictwo trybu (DMZ: rajd), rady tłumaczone zdanie po zdaniu,
#      wykres po zwężeniu okna nie rozpycha strony.
# v45 (23.12.2026, 1.32.0): zegar karty na początku i końcu rajdu (z1, z2), „Werdykty zmian”, rajd po restarcie gry = jeden w statystykach,
#      benchmark po zmianie wersji porównywany tylko przy tym samym generatorze
# v44 (22.12.2026, 1.31.3): benchmarki porównywane tylko przy tym samym generatorze klatek
# v43 (22.12.2026, 1.31.0): platynowy akcent z delikatną chromą, większy tekst; sesja: 4 główne liczby i 6 pomiarów, reszta pod
#      „Pokaż wszystkie pomiary”; ping i 240 Hz na osobnych wykresach (jedna skala na wykres), opisy progów nad przebiegami, zmiany wersji
#      jako znaczniki z dymkiem; tabele skrócone do 10 wierszy.
# v42 (22.12.2026, 1.30.1): ekran ładowania krótszy niż 10 s (jedno okno z poborem mocy karty <42% zwykłego) też dzieli odcinki; oczekiwanie
#      przed rajdem (generator działa, ale gra prawie nie używa procesora) to lobby, nie mecz – nie zawyża przycięć w walce ani 240 Hz.
#      -PrzeliczMecze: historia_meczow.csv i przycięcia w historia_sesji.csv policzone od nowa z plików łącza (kopie w _kopie_zapasowe).
# v41 (21.12.2026, 1.30.0): podział rajdów DMZ – odcinek dzielony także w środku, gdy ≥2 min bez generatora (menu między rajdami
#      bez ekranu ładowania; wcześniej np. 90 min liczone jako jeden mecz); przycięcia w walce sesji = suma meczów z ≥1 min walki
#      (jak w historii meczów, panelu i karcie sesji).
# v40 (19.12.2026, 1.29.1): ekrany ultra wide – raport na szerokość okna (do 3400 px), od 2200 px sekcje pod sesją (Dni, Tygodnie,
#      Godziny, Wersje, Benchmarki) w dwóch kolumnach; pasek sekcji podświetla sekcję najbliżej nad paskiem (także przy dwóch kolumnach).
# v39 (19.12.2026, 1.29.0): tablica wyników na początku raportu – ostatnia sesja na tle 7 ostatnich (przycięcia w walce, czas na 240 Hz,
#      opóźnienie, karta °C; przebieg i „zwykle”), rekordy meczów i seria bez przycięć w walce; tygodnie: kolumna KARTA (°C, limit mocy).
# v38 (17.12.2026, 1.28.0): wykres klatek sesji z tłem faz gry – walka (generator działa bez przerwy ≥60 s w meczu, zielone)
#      i mapa / menu (mecz bez generatora – mapa, plecak, śmierć, ładowanie; żółte); poza meczami bez tła. Faza też w podpowiedzi.
# v37 (16.12.2026, 1.27.5): liczą się tylko przycięcia w walce – karta sesji PRZYCIĘCIA W WALCE (poza walką: mapa, menu, ładowanie – szaro,
#      nie liczone), wiersz meczu „w walce N · x/h · cały mecz M”, TYGODNIE i ZMIANY WERSJI: PRZYCIĘCIA W WALCE z historii meczów
#      (p50w ważone minutami walki wmin).
# v36 (13.12.2026, 1.27.4): przycięcia w walce – w meczu tylko okna z działającym generatorem i klatkami ≥0,8 × mediana meczu, od 61. sekundy
#      ciągłej gry (krótkie przerwy do 15 s, np. killcam, nie zerują licznika) – bez lobby, intro, ładowania mapy i pierwszej minuty
#      na mapie (p50w, sekW przy meczu); w Doradcy i przy meczach, gdy są (próg ostrzeżenia 12/h zamiast 25/h w meczach).
# v35 (12.12.2026, 1.27.2): „przerwania sterowników” jako przyczyna tylko przy skoku względem sesji – okno ≥1,6 × zwykły poziom
#      (mediana kolumny „dpc” w pliku łącza) i ≥20% rdzenia; stały próg 10% był poniżej tła (Legion: ok. 14% na rdzeniu 0 stale)
#      i oznaczał prawie każde przycięcie (sesja 12.12 00:30: w oknach z przycięciem 11,9%, bez – 15,2%).
# v34 (11.12.2026, 1.27.0): przycięcia w meczach – przyczyna „przerwania sterowników” (kolumna „dpc” pliku łącza ≥10% rdzenia,
#      Graj v52) i rodzaj klatki z pomiaru klatek (kolumna „przyc_rodzaj”: silnik gry / karta / wyświetlanie – osobno od przyczyn).
# v33 (10.12.2026, 1.24.0): przycięcia w meczach łączone z programem w tle (kolumna „tlo” pliku łącza, Graj v48) – „program w tle 5
#      (MsMpEng 3, Discord 2)” przy meczu i w Doradcy; ZMIANY WERSJI: kolumny PRAWDZIWE KLATKI i PRZYCIĘCIA W MECZACH (przed → po zmianie).
# v32 (08.12.2026, 1.22.0): strażnik w trakcie gry – „PRZESZKODY W TLE” (skoki procesora i dysku procesów w tle, historia tlo_skoki)
#      i rada, co z nimi zrobić (Defender, Windows Update, indeksowanie → Ustawienia → System).
# v31 (05.12.2026, 1.21.0): wygląd paneli Windows 11 (szkło, zaokrąglenia, Segoe UI Variable, jeden akcent; napisy WIELKIMI LITERAMI
#      wyświetlane zwykłymi – skróty GPU, CPU, FPS, ms, Hz zostają); TESTY USTAWIEŃ (A/B) w sekcji ZMIANY WERSJI (Statystyki v34).
# v30 (04.12.2026, 1.19.0): karty AMD / Intel – sterownik z nazwą producenta (D.karta), puste wartości karty (np. moc w W) pomijane.
# v29 (02.12.2026, 1.16.0): dla każdego komputera – podpis „CALL OF DUTY // <komputer>” (+ STARLINK tylko z jego danymi), legenda
#      anteny Starlink tylko z danymi anteny, cel klatek z limitu gry (D.cel) zamiast stałego „240 Hz”.
# v28 (01.12.2026, 1.13.0): tagi sesji (wybór sesji, TAGI SESJI w TYGODNIE – porównanie), PORÓWNANIE STEROWNIKÓW (A/B) w WERSJE –
#      mecze lekkie / ciężkie na wersję: 240 Hz i opóźnienie, różnica względem poprzedniej wersji (test Welcha: pewna / przypadek).
# v27 (01.12.2026, 1.12.0): STABILNOŚĆ GRY (sekcja WERSJE, #s-stab) – awarie gry na wersję sterownika: w meczu / przy wyjściu /
#      nieznane (starsze z dziennika trybu gry), na 10 h gry; dane: historia_awarii.csv + Graj_COD.log.
# v26 (29.11.2026, 1.10.0): skok do meczu i sekcji – #m=<plik łącza>&nr=<mecz> wybiera sesję, podświetla mecz w tabeli MECZE
#      W SESJI i przewija do niego; #s-… przewija do sekcji po narysowaniu wykresów (panel końcowy, powiadomienie tygodnia).
#      Termika karty w czasie (TYGODNIE): temperatura GPU sprowadzona do tej samej mocy (regresja temperatura ~ moc z sesji
#      ≥20 min, 90 dni) – wzrost o 4 °C względem początku = sygnał: kurz, pasta albo podkładka.
# v25 (29.11.2026, 1.9.0): raport interaktywny – pasek sekcji (przewija i podświetla bieżącą), poprzednia / następna sesja, klik w wiersz
#      sesji otwiera ją na górze, zakres 7 / 30 / 90 dni, sortowanie każdej tabeli (klik w nagłówek), eksport tabel do CSV, nowa sekcja
#      GODZINY (mapa dzień tygodnia × godzina: czas gry, ping, 240 Hz w meczach + najlepsze godziny), układ na telefon, ikona bez tła.
# v24 (29.11.2026, 1.8.1): sesja z jednym odcinkiem (np. sam benchmark) psuła raport – PowerShell rozwijał jednoelementową listę odcinków
#      w pojedynczy obiekt, a JS oczekiwał tablicy („filter is not a function”). Teraz zawsze tablica (PS: @(), JS: lista()).
# v23 (29.11.2026): złoty akcent i ikona COD Godmode (pocisk) w nagłówku i na karcie przeglądarki; sekcja TYGODNIE (8 ostatnich tygodni:
#      czas gry, 240 Hz w meczach lekkich / ciężkich, opóźnienie, przycięcia w meczach, ping – zmiana względem poprzedniego tygodnia);
#      w ZMIANACH WERSJI kolumna BENCHMARK (pierwszy po zmianie vs ostatni przed, ta sama mapa, render i limit).
# v22 (29.11.2026): nowa nazwa – COD Godmode (tytuł, nagłówek, stopka).
# v21 (28.11.2026): przyczyny przycięć w meczu (zbieżność z pingiem, utratą Starlink, kartą 95–100%, limitem mocy, rdzeniem CPU 95%);
#      sekcja ZMIANY WERSJI (historia_wersji.csv) – mecze lekkie / ciężkie przed i po zmianie, znaczniki na wykresach i w tabeli sesji.
# v20 (28.11.2026): przycięcia tylko w meczach – suma okien z generatorem w odcinkach „mecz” (p50g, sekG); karta PRZYCIĘCIA W MECZACH,
#      Doradca z progiem 25/h liczonym w meczach, w tabeli meczów przycięcia z samej gry. Starsze sesje (bez podziału) – jak dotąd.
# v19 (28.11.2026): mecze lekkie / ciężkie – karta ≥95% przez ≥30% gry w meczu (gu95) = ciężki; kolumna TYP w tabeli meczów
# v18 (27.11.2026): przycięcia w samej grze (historia przyc50_gra / gra_min, próg 25/h), CPU: zegar pracujących rdzeni P i limit wydajności
# v17 (14.11.2026): Starlink – sekundy z logi_lacza\starlink_*.csv (para do lacze_*.csv): czas (ms) i utrata pakietów (0–1)
function Get-StarlinkSekundy([string]$LaczePath) {
    $sp = $LaczePath -replace 'lacze_(\d{8}_\d{4})\.csv$', 'starlink_$1.csv'
    if ($sp -eq $LaczePath -or -not (Test-Path $sp)) { return $null }
    $d0 = Get-DataZPliku (Split-Path $LaczePath -Leaf); if (-not $d0) { return $null }
    $tL = New-Object System.Collections.Generic.List[double]; $dL = New-Object System.Collections.Generic.List[double]
    $day = $d0.Date; $prevT = $null
    foreach ($ln in [IO.File]::ReadAllLines($sp) | Select-Object -Skip 1) {
        $k = $ln.Split(';'); if ($k.Count -lt 2) { continue }
        $cz = [TimeSpan]::Zero; if (-not [TimeSpan]::TryParse($k[0], [ref]$cz)) { continue }
        if ($null -ne $prevT -and $cz -lt $prevT) { $day = $day.AddDays(1) }; $prevT = $cz
        $v = ConvertTo-Liczba $k[1]; if ($null -eq $v) { continue }
        $tL.Add([double]([DateTimeOffset]($day + $cz)).ToUnixTimeMilliseconds()); $dL.Add([double]$v)
    }
    if (-not $tL.Count) { return $null }
    return @{ t = $tL; d = $dL }
}
# Utrata Starlink w punktach wykresu (maks. w przedziale punktu, %), żeby nałożyć ją na ping i przycięcia
function Add-StarlinkDoSerii($Z, $Sl) {
    if (-not $Z -or -not $Sl) { return }
    $n = $Z.t.Count; $arr = New-Object System.Collections.ArrayList; $j = 0; $m = $Sl.t.Count; $jest = $false
    for ($i = 0; $i -lt $n; $i++) {
        $od = [double]$Z.t[$i]; $do = if ($i + 1 -lt $n) { [double]$Z.t[$i + 1] } else { $od + 5000 }
        while ($j -lt $m -and $Sl.t[$j] -lt $od) { $j++ }
        $mx = $null; $jj = $j
        while ($jj -lt $m -and $Sl.t[$jj] -lt $do) { $v = $Sl.d[$jj]; if ($null -eq $mx -or $v -gt $mx) { $mx = $v }; $jj++ }
        if ($null -ne $mx) { $mx = [Math]::Round(100 * $mx, 1); $jest = $true }
        [void]$arr.Add($mx)
    }
    if ($jest) { $Z.sl = $arr }
}
# v17: mecze w sesji – podział po ekranach ładowania (≥10 s: brak klatek, opóźnienie >80 ms albo karta <20%), odcinki ≥2 min.
# Typ: „mecz” gdy generator działał w większości okien, „lobby / oczekiwanie” gdy przeważały okna bez generatora (lobby, lot, oglądanie drużyny).
function Get-MeczeZCsv([string]$Path, $Limit, $Sl) {
    $d0 = Get-DataZPliku (Split-Path $Path -Leaf); if (-not $d0) { return $null }
    $lim = if ($Limit -and $Limit -ge 30) { [double]$Limit } else { 237.0 }
    $w = New-Object System.Collections.Generic.List[object]
    $day = $d0.Date; $prevT = $null
    foreach ($ln in [IO.File]::ReadAllLines($Path) | Select-Object -Skip 1) {
        $k = $ln.Split(';'); if ($k.Count -lt 17) { continue }
        $cz = [TimeSpan]::Zero; if (-not [TimeSpan]::TryParse($k[0], [ref]$cz)) { continue }
        if ($null -ne $prevT -and $cz -lt $prevT) { $day = $day.AddDays(1) }; $prevT = $cz
        $w.Add([pscustomobject]@{ t = [double]([DateTimeOffset]($day + $cz)).ToUnixTimeMilliseconds(); ping = (ConvertTo-Liczba $k[2]); gt = (ConvertTo-Liczba $k[3]); gu = (ConvertTo-Liczba $k[6])
                                  fps = (ConvertTo-Liczba $k[12]); p50 = (ConvertTo-Liczba $k[14]); lat = (ConvertTo-Liczba $k[15]); real = (ConvertTo-Liczba $k[16])
                                  gc = (ConvertTo-Liczba $k[5]); gl = [string]$k[7]; cm = (ConvertTo-Liczba $k[9]); gw = (ConvertTo-Liczba $k[4]); cg = (ConvertTo-Liczba $k[11]); i = $w.Count; tlo = $(if ($k.Count -ge 18) { [string]$k[17] } else { '' })
                                  rz = $(if ($k.Count -ge 19) { [string]$k[18] } else { '' }); dpc = $(if ($k.Count -ge 20) { ConvertTo-Liczba $k[19] } else { $null }) })   # v21: limit karty (moc / temp), najbardziej obciążony rdzeń CPU; v33: indeks okna i skoki w tle
    }
    $n = $w.Count; if ($n -lt 24) { return $null }
    $dv = @($w | Where-Object { $null -ne $_.dpc } | ForEach-Object { [double]$_.dpc } | Sort-Object)   # v35: zwykły poziom przerwań w tej sesji
    $dpcProg = [Math]::Max(20.0, $(if ($dv.Count) { 1.6 * $dv[[int][Math]::Floor(($dv.Count - 1) / 2)] } else { 0.0 }))
    # v21: progi zbieżności przycięć – skok pingu jak w trybie gry (> maks(100, 2 × średnia sesji) albo brak odpowiedzi), sekundy z utratą Starlink
    $pS = 0.0; $pN = 0; foreach ($x in $w) { if ($null -ne $x.ping) { $pS += $x.ping; $pN++ } }
    $pingProg = [Math]::Max(100, 2 * $(if ($pN) { $pS / $pN } else { 30 }))
    $slSet = $null
    if ($Sl) { $slSet = New-Object 'System.Collections.Generic.HashSet[long]'; for ($q = 0; $q -lt $Sl.t.Count; $q++) { if ($Sl.d[$q] -gt 0) { [void]$slSet.Add([long][Math]::Floor($Sl.t[$q] / 1000)) } } }
    $zly = New-Object bool[] $n
    for ($i = 0; $i -lt $n; $i++) { $x = $w[$i]; $zly[$i] = ($null -eq $x.fps -or $x.fps -le 0 -or ($null -ne $x.lat -and $x.lat -gt 80) -or ($null -ne $x.gu -and $x.gu -lt 20)) }
    # v42: krótki ekran ładowania – pobór mocy karty wyraźnie poniżej zwykłego (mediana okien z klatkami); wystarczy jedno okno
    $lad = New-Object bool[] $n
    $gwS = @($w | Where-Object { $null -ne $_.gw -and $_.gw -gt 0 -and $null -ne $_.fps -and $_.fps -gt 0 } | ForEach-Object { [double]$_.gw } | Sort-Object)
    if ($gwS.Count -ge 24) {
        $gwP = 0.42 * $gwS[[int][Math]::Floor(($gwS.Count - 1) / 2)]
        for ($i = 0; $i -lt $n; $i++) { if ($null -ne $w[$i].gw -and $w[$i].gw -lt $gwP) { $lad[$i] = $true; $zly[$i] = $true } }
    }
    # granica = co najmniej 2 złe okna z rzędu albo ekran ładowania (v42)
    $odc = New-Object System.Collections.Generic.List[object]; $st = -1; $i = 0
    while ($i -lt $n) {
        if (-not $zly[$i]) { if ($st -lt 0) { $st = $i }; $i++; continue }
        $j = $i; while ($j -lt $n -and $zly[$j]) { $j++ }
        $jestLad = $false; for ($q = $i; $q -lt $j; $q++) { if ($lad[$q]) { $jestLad = $true } }
        if (($j - $i) -ge 2 -or $jestLad -or $j -ge $n) { if ($st -ge 0) { $odc.Add(@($st, ($i - 1))); $st = -1 } }
        $i = $j
    }
    if ($st -ge 0) { $odc.Add(@($st, ($n - 1))) }
    # v51: sesja bez generatora klatek – w rajdzie gra zajmuje wyraźnie więcej procesora niż w lobby (np. 28% i 15%)
    $nRz = 0; $nGn = 0; foreach ($x in $w) { if ($null -ne $x.real -and $x.real -gt 0 -and $null -ne $x.fps -and $x.fps -gt 0) { $nRz++; if ($x.fps -ge 1.5 * $x.real) { $nGn++ } } }
    $bezGen = ($nRz -ge 24 -and $nGn -lt 0.05 * $nRz)
    $cgP = 0.0
    if ($bezGen) {
        $cgS = @(for ($i = 0; $i -lt $n; $i++) { if (-not $zly[$i] -and $null -ne $w[$i].cg) { [double]$w[$i].cg } }) | Sort-Object
        if (@($cgS).Count -ge 24) { $cgP = [Math]::Max(17.4 * 24.0 / [Math]::Max(1, [Environment]::ProcessorCount), 0.75 * @($cgS)[[int][Math]::Floor(0.75 * (@($cgS).Count - 1))]) }
    }
    $akt = New-Object bool[] $n; $poza = New-Object bool[] $n   # akt – okno gry (generator działa albo procesor jak w rajdzie), poza – okno poza grą
    for ($i = 0; $i -lt $n; $i++) {
        $x = $w[$i]; $maR = ($null -ne $x.real -and $x.real -gt 0)
        if ($bezGen) { $akt[$i] = ($null -ne $x.fps -and $x.fps -gt 0 -and ($cgP -le 0 -or $null -eq $x.cg -or $x.cg -ge $cgP)); $poza[$i] = (-not $akt[$i]) }
        else { $akt[$i] = ($maR -and $x.fps -ge 1.5 * $x.real); $poza[$i] = ($maR -and $null -ne $x.fps -and $x.fps -lt 1.8 * $x.real) }
    }
    $limP = 0.93 * $lim
    if ($bezGen) { $fpS = @(for ($i = 0; $i -lt $n; $i++) { if ($akt[$i] -and -not $zly[$i]) { [double]$w[$i].fps } }) | Sort-Object; if (@($fpS).Count -and @($fpS)[[int][Math]::Floor(0.9 * (@($fpS).Count - 1))] -gt 1.05 * $lim) { $limP = $lim } }   # cel, nie limit – liczy się od pełnej wartości
    # v17.1: odcinek bez ekranu ładowania między lobby / oglądaniem a grą – odcinamy początek i koniec, gdzie ≥60% okien jest bez generatora (co ~1 min, min. 2 min)
    $bezFg = New-Object bool[] $n
    for ($i = 0; $i -lt $n; $i++) { $x = $w[$i]; $bezFg[$i] = $(if ($bezGen) { -not $zly[$i] -and $poza[$i] } else { -not $zly[$i] -and $null -ne $x.real -and $x.real -gt 0 -and $null -ne $x.fps -and $x.fps -lt 1.5 * $x.real }) }
    $udzial = { param($od, $do) $c = 0; $o = 0; for ($q = $od; $q -le $do; $q++) { if (-not $zly[$q]) { $c++; if ($bezFg[$q]) { $o++ } } }; if ($c -ge 6) { $o / [double]$c } else { 1.0 } }
    $odc2 = New-Object System.Collections.Generic.List[object]
    foreach ($o in $odc) {
        $a = $o[0]; $b = $o[1]; $k = $a; $m = $b
        while (($k + 11) -le $b -and (& $udzial $k ($k + 11)) -ge 0.6) { $k += 12 }
        while (($m - 11) -ge $k -and (& $udzial ($m - 11) $m) -ge 0.6) { $m -= 12 }
        if (($k - $a) -ge 24 -and $k -le $b) { $odc2.Add(@($a, ($k - 1))) } else { $k = $a }
        $koniec = $null; if (($b - $m) -ge 24 -and $m -ge $k) { $koniec = @(($m + 1), $b) } else { $m = $b }
        if ($m -ge $k) { $odc2.Add(@($k, $m)) }
        if ($koniec) { $odc2.Add($koniec) }
    }
    $odc = $odc2
    # v41: podział w środku odcinka – ≥2 min (2 bloki po 1 min) z przewagą okien bez generatora = menu między rajdami bez ekranu ładowania
    $odc3 = New-Object System.Collections.Generic.List[object]
    foreach ($o in $odc) {
        $a = $o[0]; $b = $o[1]
        if (($b - $a + 1) -lt 72) { $odc3.Add($o); continue }   # odcinek krótszy niż 6 min – bez podziału
        $blk = New-Object System.Collections.Generic.List[object]
        for ($q = $a; $q -le $b; $q += 12) { $qd = [Math]::Min($b, $q + 11); $blk.Add(@($q, $qd, (($qd - $q) -ge 11 -and (& $udzial $q $qd) -ge 0.6))) }
        $pocz = $a; $iB = 0
        while ($iB -lt $blk.Count) {
            if (-not $blk[$iB][2]) { $iB++; continue }
            $jB = $iB; while ($jB -lt $blk.Count -and $blk[$jB][2]) { $jB++ }
            if (($jB - $iB) -ge 2 -and $iB -gt 0 -and $jB -lt $blk.Count) {   # bieg w środku (brzegi przycina v17.1)
                $lo = $blk[$iB][0]; $hi = $blk[$jB - 1][1]
                if ($lo - 1 -ge $pocz) { $odc3.Add(@($pocz, ($lo - 1))) }
                $odc3.Add(@($lo, $hi)); $pocz = $hi + 1
            }
            $iB = $jB
        }
        if ($pocz -le $b) { $odc3.Add(@($pocz, $b)) }
    }
    $odc = $odc3
    # v42: oczekiwanie przed rajdem – generator działa, ale gra używa mało procesora (próg 14,5% przy 24 wątkach, przeliczony na liczbę wątków)
    $progC = 14.5 * 24.0 / [Math]::Max(1, [Environment]::ProcessorCount); $medC = @{}; $udzF = @{}; $maksC = 0.0
    foreach ($o in $odc) {
        $cL = New-Object System.Collections.Generic.List[double]; $nF = 0; $nO = 0
        for ($i = $o[0]; $i -le $o[1]; $i++) {
            if ($zly[$i]) { continue }
            $nO++; $x = $w[$i]
            if ($akt[$i]) { $nF++; if ($null -ne $x.cg) { $cL.Add([double]$x.cg) } }
        }
        if ($nO -lt 24 -or $cL.Count -lt 12) { continue }
        $cL.Sort(); $mC = $cL[[int][Math]::Floor(($cL.Count - 1) / 2)]
        $medC["$($o[0])"] = $mC; $udzF["$($o[0])"] = $nF / [double]$nO; if ($mC -gt $maksC) { $maksC = $mC }
    }
    $wyn = New-Object System.Collections.ArrayList; $nr = 0
    foreach ($o in $odc) {
        $a = $o[0]; $b = $o[1]; $ol = New-Object System.Collections.Generic.List[object]; for ($i = $a; $i -le $b; $i++) { if (-not $zly[$i]) { $ol.Add($w[$i]) } }
        if ($ol.Count -lt 24) { continue }
        $okna = $ol.ToArray()
        $fg = @($okna | Where-Object { $akt[$_.i] })
        $typ = if ($fg.Count -ge 0.5 * $okna.Count) { 'mecz' } else { 'lobby' }
        $kC = "$a"; if ($typ -eq 'mecz' -and -not $bezGen -and $medC.ContainsKey($kC)) {   # v42: wyraźnie poniżej progu albo poniżej progu i wyraźnie poniżej gry w tej sesji
            $mC = $medC[$kC]
            if ($mC -lt 0.85 * $progC -or ($mC -lt $progC -and $maksC -ge 1.2 * $mC) -or ($mC -lt 1.1 * $progC -and $udzF[$kC] -lt 0.7 -and $maksC -ge 1.2 * $mC)) { $typ = 'lobby' }
        }
        # v26.1: „240 Hz” liczone jak w Klatki_COD (v15): poza okna, w których generator nie działa (ekran < 1,8 × prawdziwe) – zgodne z wynikiem sesji
        $cel = @($okna | Where-Object { -not $poza[$_.i] })
        if ($typ -eq 'mecz') { $nr++ }
        $sr = { param($l, $p) $v = @($l | ForEach-Object { $_.$p } | Where-Object { $null -ne $_ }); if ($v.Count) { [Math]::Round(($v | Measure-Object -Average).Average, 1) } else { $null } }
        $mx = { param($l, $p) $v = @($l | ForEach-Object { $_.$p } | Where-Object { $null -ne $_ }); if ($v.Count) { ($v | Measure-Object -Maximum).Maximum } else { $null } }
        $latOk = @($okna | Where-Object { $null -ne $_.lat -and $_.lat -gt 0 -and $_.lat -le 80 })
        $p50 = 0; foreach ($x in $okna) { if ($x.p50) { $p50 += $x.p50 } }
        $p50gS = 0; foreach ($x in $cel) { if ($x.p50) { $p50gS += $x.p50 } }   # v20: tylko okna z działającym generatorem (jak „w grze” w Klatki_COD)
        $p50wS = $null; $sekW = $null   # v36: przycięcia w walce – generator działa, klatki ≥0,8 × mediana meczu, od 61. s ciągłej gry (luki do 15 s)
        if ($typ -eq 'mecz' -and $cel.Count) {
            $fC = @($cel | Where-Object { $null -ne $_.fps } | ForEach-Object { [double]$_.fps } | Sort-Object)
            if ($fC.Count) {
                $medF = $fC[[int][Math]::Floor(($fC.Count - 1) / 2)]; $p50wS = 0; $nW = 0; $bieg = 0; $luka = 0
                $kW = $b; if ($bezGen) { while ($kW -gt $a -and ($zly[$kW] -or $poza[$kW])) { $kW-- }; $kW -= 6 }   # v51: bez generatora – ostatnie 30 s rajdu to już ewakuacja i ekran wyniku
                for ($iw = $a; $iw -le $kW; $iw++) {
                    $xw = $w[$iw]
                    $okW = (-not $zly[$iw]) -and $null -ne $xw.fps -and $xw.fps -ge 0.8 * $medF -and -not $poza[$iw]
                    if ($okW) { $bieg++; $luka = 0; if ($bieg -gt 12) { $nW++; if ($xw.p50) { $p50wS += $xw.p50 } } }
                    else { $luka++; if ($luka -gt 3) { $bieg = 0 } }
                }
                $sekW = 5 * $nW
            }
        }
        $prz = [ordered]@{ gpu = 0; moc = 0; cpu = 0; ping = 0; sl = 0; tlo = 0; dpc = 0; bez = 0; kp = 0; kk = 0; kw = 0 }   # v34: dpc – przerwania sterowników; kp / kk / kw – rodzaj klatki   # v21: z czym zbiegały się przycięcia w samej grze (jedno przycięcie może mieć kilka przyczyn); v33: program w tle
        $przT = @{}   # v33: program w tle → liczba przycięć
        foreach ($x in $cel) {
            if (-not $x.p50) { continue }
            $ile = [int]$x.p50; $jest = $false
            # v33: skoki w tle zapisuje próbka strażnika (co ~20 s) w swoim wierszu – obejmuje 20 s przed nim, więc szukamy w tym i 4 kolejnych oknach
            $tl = ''; $qMax = [Math]::Min($n - 1, [int]$x.i + 4); for ($q = [int]$x.i; $q -le $qMax; $q++) { if ($w[$q].tlo) { $tl = [string]$w[$q].tlo; break } }
            if ($tl) { $prz.tlo += $ile; $jest = $true; foreach ($nm in ($tl -split '\|')) { $nn = ($nm -replace '\s+[\d,]+%.*$', '' -replace '\s+\d+ MB/s.*$', '').Trim(); if ($nn) { $przT[$nn] = [int]$przT[$nn] + $ile } } }
            if ($null -ne $x.gu -and $x.gu -ge 95) { $prz.gpu += $ile; $jest = $true }
            if ($x.gl -eq 'moc') { $prz.moc += $ile; $jest = $true }
            if ($null -ne $x.cm -and $x.cm -ge 95) { $prz.cpu += $ile; $jest = $true }
            if ($null -eq $x.ping -or $x.ping -gt $pingProg) { $prz.ping += $ile; $jest = $true }
            if ($slSet) { $s0 = [long][Math]::Floor($x.t / 1000); for ($q = 0; $q -lt 5; $q++) { if ($slSet.Contains($s0 - $q)) { $prz.sl += $ile; $jest = $true; break } } }
            if ($null -ne $x.dpc -and $x.dpc -ge $dpcProg) { $prz.dpc += $ile; $jest = $true }   # v34; v35: skok przerwań względem sesji (≥1,6 × mediana i ≥20%)
            if (-not $jest) { $prz.bez += $ile }
            if ($x.rz -match '^(\d+):(\d+):(\d+)$') { $prz.kp += [int]$matches[1]; $prz.kk += [int]$matches[2]; $prz.kw += [int]$matches[3] }   # v34: rodzaj klatki (Klatki v19)
        }
        $od = $w[$a].t; $do = $w[$b].t + 5000; $minut = ($do - $od) / 60000.0
        # v45: zegar karty pod obciążeniem (≥75%) – pierwsze i ostatnie do 10 min rajdu, bez pierwszej minuty; temperatura na końcu, opóźnienie
        $z1 = $null; $z2 = $null; $zt = $null; $zl1 = $null; $zl2 = $null
        if ($typ -eq 'mecz') {
            $oz = @($fg | Where-Object { $null -ne $_.gc -and $_.gc -gt 0 -and $null -ne $_.gu -and $_.gu -ge 75 })
            if ($oz.Count -ge 72) { $kz = [Math]::Min(120, [int][Math]::Floor(($oz.Count - 12) / 3)); $p1z = @($oz[12..(11 + $kz)]); $p2z = @($oz[($oz.Count - $kz)..($oz.Count - 1)])
                $z1 = [Math]::Round([double](& $sr $p1z 'gc')); $z2 = [Math]::Round([double](& $sr $p2z 'gc')); $zt = & $sr $p2z 'gt'; $zl1 = & $sr $p1z 'lat'; $zl2 = & $sr $p2z 'lat' }
        }
        $slU = $null; $slS = $null
        if ($Sl) { $s1 = 0.0; $c1 = 0; $s2 = 0; for ($q = 0; $q -lt $Sl.t.Count; $q++) { $tq = $Sl.t[$q]; if ($tq -ge $od -and $tq -lt $do) { $s1 += $Sl.d[$q]; $c1++; if ($Sl.d[$q] -gt 0) { $s2++ } } }; if ($c1) { $slU = [Math]::Round(100 * $s1 / $c1, 2); $slS = $s2 } }
        [void]$wyn.Add(@{ nr = $(if ($typ -eq 'mecz') { $nr } else { $null }); typ = $typ; 'od' = $od; 'do' = $do; min = [Math]::Round($minut, 1)
            fps = (& $sr $fg 'fps'); real = (& $sr $okna 'real'); lim = $(if ($cel.Count) { [Math]::Round(100.0 * @($cel | Where-Object { $_.fps -ge $limP }).Count / $cel.Count) } else { $null })
            lat = (& $sr $latOk 'lat'); p50 = $p50; p50h = $(if ($minut -gt 0) { [Math]::Round($p50 * 60 / $minut, 1) } else { $null })
            gtMax = (& $mx $okna 'gt'); gu = (& $sr $okna 'gu'); ping = (& $sr $okna 'ping'); pingMax = (& $mx $okna 'ping'); slU = $slU; slS = $slS
            gu95 = $(if ($cel.Count) { [Math]::Round(100.0 * @($cel | Where-Object { $null -ne $_.gu -and $_.gu -ge 95 }).Count / $cel.Count) } else { $null })   # v19
            z1 = $z1; z2 = $z2; zt = $zt; zl1 = $zl1; zl2 = $zl2   # v45
            p50g = $p50gS; sekG = 5 * $cel.Count; p50w = $p50wS; sekW = $sekW; przycz = $prz; przTlo = $(if ($przT.Count) { $przT } else { $null }) })   # v20, v21; v33: programy w tle
    }
    return $wyn
}
# v17: historia_starlink.csv – podsumowania Starlink po sesjach, klucz: plik_lacza
function Get-StarlinkHistoria {
    $mapa = @{}; $p = Join-Path $PSScriptRoot 'historia_starlink.csv'
    if (Test-Path $p) {
        foreach ($r in @(Import-Csv $p -Delimiter ';' -Encoding UTF8)) {
            if (-not $r.plik_lacza) { continue }
            $mapa[[string]$r.plik_lacza] = @{ sek = (ConvertTo-Liczba $r.sekundy); utr = (ConvertTo-Liczba $r.utrata_proc); sekU = (ConvertTo-Liczba $r.sek_utrata); sekB = (ConvertTo-Liczba $r.sek_bez_lacza)
                prz = (ConvertTo-Liczba $r.przerwy); przS = (ConvertTo-Liczba $r.przerwy_s); przycz = [string]$r.przyczyny; op50 = (ConvertTo-Liczba $r.opozn_p50); op95 = (ConvertTo-Liczba $r.opozn_p95)
                zasl = (ConvertTo-Liczba $r.przeszkody_proc); al = [string]$r.alarmy }
        }
    }
    return $mapa
}

$szablon = @'
<!DOCTYPE html>
<html lang="pl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>COD Godmode · raport sesji</title>
<link rel="icon" type="image/png" href="__IKONA__">
<style>
:root{--bg:#0A0B0D;--panel:#111317;--panel2:#14171B;--line:#23272E;--grid:#1B1F25;--text:#ECEEF1;--dim:#8A9099;--dim2:#5B616A;
--acc:#D9DCE1;--ok:#2EE66B;--warn:#FFC400;--crit:#FF3B30;--ping:#FFC400;--ant:#7E8691;--temp:#FF7A45;--pow:#4FC3F7;--low:#4FC3F7;--gpuu:#4FC3F7;--cpum:#B39DFF;--cput:#7E8691;--fps:#2EE66B;--lat:#FF6FB5;--real:#E6E6E6;--fpsl:#4FC3F7;--sl:#FF8A3D}
*{box-sizing:border-box}
html,body{margin:0;background:var(--bg);color:var(--text);font:14px/1.45 "Segoe UI",system-ui,sans-serif}
body{background-image:repeating-linear-gradient(0deg,rgba(255,255,255,.016) 0 1px,transparent 1px 3px)}
.wrap{max-width:1480px;margin:0 auto;padding:30px 24px 40px}
.bh{font-family:Bahnschrift,"DIN Alternate","Segoe UI",sans-serif}
header{display:flex;align-items:flex-end;justify-content:space-between;gap:16px;flex-wrap:wrap;border-left:4px solid var(--acc);padding:2px 0 2px 16px;margin-bottom:24px}
h1{margin:0;font:700 31px/1.05 Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.07em}
h1 span{color:var(--acc)}
.hl{display:flex;align-items:center;gap:16px}
.logo{width:58px;height:58px;flex:none;filter:drop-shadow(0 6px 14px rgba(0,0,0,.6))}
nav.tabs{position:sticky;top:0;z-index:20;display:flex;gap:4px;overflow-x:auto;margin:0 -24px 18px;padding:10px 24px;background:rgba(10,11,13,.86);backdrop-filter:blur(10px);border-bottom:1px solid var(--line);scrollbar-width:none}
nav.tabs a{flex:none;color:var(--dim);text-decoration:none;font:600 12px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.13em;text-transform:uppercase;padding:7px 12px;border-radius:4px}
nav.tabs a:hover{color:var(--text);background:rgba(255,255,255,.05)}
nav.tabs a.on{color:var(--acc);background:rgba(217,220,225,.1)}
section{scroll-margin-top:64px}
.ctl{display:flex;gap:6px;align-items:center;flex-wrap:wrap}
.btn{background:var(--panel2);color:var(--text);border:1px solid var(--line);border-radius:4px;padding:6px 10px;font:600 12px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.05em;cursor:pointer}
.btn:hover{border-color:var(--acc);color:var(--acc)}
.btn:disabled{opacity:.35;cursor:default;border-color:var(--line);color:var(--text)}
.seg{display:inline-flex;border:1px solid var(--line);border-radius:4px;overflow:hidden}
.seg button{background:var(--panel2);color:var(--dim);border:0;border-right:1px solid var(--line);padding:6px 11px;font:600 12px Bahnschrift,"Segoe UI",sans-serif;cursor:pointer}
.seg button:last-child{border-right:0}
.seg button.on{background:rgba(217,220,225,.14);color:var(--acc)}
th.s{cursor:pointer;user-select:none}
th.s:hover{color:var(--text)}
th.s.asc::after{content:" ▲";color:var(--acc)}th.s.desc::after{content:" ▼";color:var(--acc)}
tr.klik{cursor:pointer}tr.klik:hover td{background:rgba(217,220,225,.06)}
tr.akt td{background:rgba(217,220,225,.09)}
.csv{margin-left:8px}
.hm{display:grid;grid-template-columns:44px repeat(24,minmax(0,1fr));gap:3px;margin-top:12px;font:11px Bahnschrift,"Segoe UI",sans-serif}
.hm .hd{color:var(--dim2);text-align:center}
.hm .dz{color:var(--dim);display:flex;align-items:center;font-weight:600;letter-spacing:.06em}
.hm .c{height:24px;border-radius:3px;background:rgba(255,255,255,.035);position:relative}
.hm .c:hover{outline:1px solid var(--acc)}
.leg{display:flex;align-items:center;gap:8px;color:var(--dim);font-size:12px;margin-top:10px}
.leg i{display:inline-block;width:120px;height:8px;border-radius:2px}
.wnio{margin-top:12px;color:#D7D9DE;font-size:13.5px}
.tag.now{border-color:rgba(79,195,247,.6);color:var(--low)}
.wk{display:inline-block;min-width:16px;font-size:11px;margin-left:5px}
.sub{color:var(--dim);font:600 12.5px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.16em;margin-top:8px}
.chip{display:inline-flex;align-items:center;gap:9px;border:1px solid rgba(217,220,225,.5);background:rgba(217,220,225,.07);color:var(--acc);padding:7px 13px;font:700 12px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.13em;border-radius:4px}
.chip i{width:8px;height:8px;border-radius:50%;background:var(--acc);animation:pulse 1.3s ease-in-out infinite alternate}
@keyframes pulse{from{opacity:1}to{opacity:.3}}
.kpis{display:grid;grid-template-columns:repeat(auto-fit,minmax(215px,1fr));gap:12px;margin-bottom:20px}
.kpi{position:relative;background:var(--panel);border:1px solid var(--line);border-radius:6px;padding:14px 16px 13px;overflow:hidden}
.kpi::before{content:"";position:absolute;left:0;top:0;bottom:0;width:2px;background:var(--kc,var(--acc));opacity:.9}
.kpi::after{content:"";position:absolute;right:7px;top:7px;width:9px;height:9px;border-top:1px solid var(--dim2);border-right:1px solid var(--dim2)}
.kpi .l{color:var(--dim);font:600 11px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.15em;text-transform:uppercase}
.kpi .v{font:700 31px/1 Bahnschrift,"Segoe UI",sans-serif;margin-top:9px;color:var(--vc,var(--text))}
.kpi .v small{font-size:15px;color:var(--dim);font-weight:600;margin-left:5px}
.kpi .s{color:var(--dim);font-size:12.5px;margin-top:8px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
section{background:var(--panel);border:1px solid var(--line);border-radius:6px;padding:16px 18px 18px;margin-bottom:18px}
.sh{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;margin-bottom:12px}
h2{margin:0;font:700 15px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.17em;display:flex;align-items:center;gap:10px}
h2::before{content:"";width:3px;height:16px;background:var(--acc)}
.note{color:var(--dim);font-size:12.5px}
select{background:var(--panel2);color:var(--text);border:1px solid var(--line);border-radius:4px;padding:7px 10px;font:600 13px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.03em;max-width:100%}
select:focus{outline:1px solid var(--acc)}
.stats{display:flex;flex-wrap:wrap;gap:8px;margin:0 0 12px}
.st{background:var(--panel2);border:1px solid var(--line);border-radius:4px;padding:5px 10px;color:var(--dim);font:600 11px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.1em}
.st b{color:var(--text);font-size:13.5px;letter-spacing:.02em;margin-left:6px}
.st b.w{color:var(--warn)}.st b.o{color:var(--ok)}
.rada{display:flex;gap:12px;align-items:baseline;border:1px solid var(--rc,var(--line));background:var(--rb,transparent);border-radius:6px;padding:10px 14px;margin:0 0 12px;font-size:13.5px;line-height:1.55;color:#D7D9DE}
.rada b{color:var(--rc);font:700 11px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.13em;white-space:nowrap}
.rada.ok{--rc:rgba(46,230,107,.75);--rb:rgba(46,230,107,.06)}.rada.info{--rc:rgba(79,195,247,.8);--rb:rgba(79,195,247,.06)}.rada.warn{--rc:rgba(255,196,0,.8);--rb:rgba(255,196,0,.06)}.rada.crit{--rc:rgba(255,59,48,.85);--rb:rgba(255,59,48,.07)}
.rada[hidden]{display:none}
.g2{display:grid;grid-template-columns:1fr 1fr;gap:14px;margin-top:14px}
@media (max-width:920px){.g2{grid-template-columns:1fr}}
.chart{background:var(--panel2);border:1px solid var(--line);border-radius:4px;padding:10px 10px 4px}
.ct{display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap;color:var(--dim);font:600 11px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.14em;margin:0 4px 4px}
.lg{display:flex;gap:14px;flex-wrap:wrap}
.lg i{display:inline-block;width:12px;height:3px;margin-right:6px;vertical-align:middle;border-radius:1px}
.lg i.b{height:9px;width:9px;border-radius:2px}
.cv{position:relative}
svg{display:block}
.gl{stroke:var(--grid);stroke-width:1}
.yl{fill:var(--dim2);font:11px Bahnschrift,"Segoe UI",sans-serif;text-anchor:end}
.xl{fill:var(--dim2);font:11px Bahnschrift,"Segoe UI",sans-serif;text-anchor:middle}
.rl{font:600 10.5px Bahnschrift,"Segoe UI",sans-serif;text-anchor:end;letter-spacing:.06em}
.hx{stroke:rgba(255,255,255,.35);stroke-width:1;stroke-dasharray:3 3}
.tip{position:absolute;pointer-events:none;background:rgba(9,10,12,.95);border:1px solid #2C3139;border-radius:4px;padding:7px 10px;font:12px "Segoe UI",sans-serif;white-space:nowrap;display:none;z-index:3;box-shadow:0 6px 20px rgba(0,0,0,.45)}
.tip .tt{color:var(--acc);font:700 11px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.1em;margin-bottom:4px}
.tip i{display:inline-block;width:8px;height:8px;border-radius:2px;margin-right:6px}
.tip b{font-family:Bahnschrift,"Segoe UI",sans-serif}
.empty{color:var(--dim2);padding:30px 10px;text-align:center;font-size:13px}
.scroll{overflow-x:auto;margin-top:14px}
table{width:100%;border-collapse:collapse;font-size:13px}
th{color:var(--dim);font:600 10.5px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.13em;text-align:right;padding:8px 10px;border-bottom:1px solid var(--line);white-space:nowrap}
td{padding:7px 10px;border-bottom:1px solid var(--grid);text-align:right;font-family:Bahnschrift,"Segoe UI",sans-serif;white-space:nowrap}
th.l,td.l{text-align:left}
tbody tr:hover td{background:rgba(255,255,255,.025)}
tr.ref td{background:rgba(217,220,225,.06)}
.o{color:var(--ok)}.w{color:var(--warn)}.c{color:var(--crit)}.d{color:var(--dim)}
.tag{display:inline-block;border:1px solid rgba(217,220,225,.55);color:var(--acc);font:700 9.5px Bahnschrift,"Segoe UI",sans-serif;letter-spacing:.12em;padding:1px 6px;border-radius:3px;margin-left:7px;vertical-align:1px}
.tag.live{border-color:rgba(46,230,107,.6);color:var(--ok)}
footer{color:var(--dim2);font-size:12px;text-align:center;margin-top:22px;letter-spacing:.03em}
@media (max-width:640px){.wrap{padding:16px 12px 28px}nav.tabs{margin:0 -12px 14px;padding:8px 12px}h1{font-size:22px}.sub{font-size:11px;letter-spacing:.1em}
 .kpis{grid-template-columns:1fr 1fr;gap:8px}.kpi{padding:10px 12px}.kpi .v{font-size:23px}.kpi .s{white-space:normal}section{padding:12px 10px 14px}
 .logo{width:44px;height:44px}.hm{grid-template-columns:30px repeat(24,minmax(0,1fr));gap:2px}.hm .hd{font-size:9px}.hm .c{height:18px}}
/* v31 (1.21.0): wygląd paneli Windows 11 – szkło, zaokrąglenia, Segoe UI Variable, jeden akcent; napisy WIELKIMI LITERAMI → zwykłe (skrypt na końcu strony) */
:root{--ff:"Segoe UI Variable Text","Segoe UI Variable","Segoe UI",system-ui,sans-serif;--ffd:"Segoe UI Variable Display","Segoe UI Variable","Segoe UI",system-ui,sans-serif;
--glass:rgba(28,29,34,.66);--edge:rgba(255,255,255,.085);--edge2:rgba(255,255,255,.055);--line:rgba(255,255,255,.085);--grid:rgba(255,255,255,.06);--dim:#A4A9B1;--dim2:#747981;--panel2:rgba(255,255,255,.05)}
html,body{font-family:var(--ff)}
body{background:radial-gradient(1100px 720px at 6% -8%,rgba(14,58,68,.85),transparent 62%),radial-gradient(1000px 760px at 102% 2%,rgba(110,14,26,.5),transparent 60%),radial-gradient(1300px 820px at 55% 110%,rgba(42,12,20,.8),transparent 62%),#0B0C10;background-attachment:fixed}
.bh,h1,h2,.sub,nav.tabs a,.btn,.seg button,.chip,.kpi .l,.kpi .v,.st,select,.rada b,.ct,.yl,.xl,.rl,.hm,.tip,.tip .tt,.tip b,th,td,.tag{font-family:var(--ff)!important;letter-spacing:normal!important}
td,.kpi .v,.st b,.yl,.xl,.tip b{font-variant-numeric:tabular-nums}
header{border-left:0;padding:0;margin-bottom:22px;align-items:center}
h1{font:600 28px/1.15 var(--ffd)!important}
h1 span{color:var(--dim2)}
.sub{font:400 13px var(--ff)!important;color:var(--dim);margin-top:5px}
.logo{width:50px;height:50px}
.chip{border:1px solid var(--edge);background:var(--glass);color:var(--text);border-radius:999px;padding:7px 14px;font:500 12.5px var(--ff)!important}
.chip i{background:var(--ok)}
nav.tabs{background:rgba(14,15,19,.62);backdrop-filter:blur(26px) saturate(150%);-webkit-backdrop-filter:blur(26px) saturate(150%);border-bottom:1px solid var(--edge2);gap:2px}
nav.tabs a{font:500 13.5px var(--ff)!important;text-transform:none;color:var(--dim);padding:7px 14px;border-radius:8px;position:relative}
nav.tabs a:hover{background:rgba(255,255,255,.06);color:var(--text)}
nav.tabs a.on{color:var(--text);background:rgba(255,255,255,.085)}
nav.tabs a.on::after{content:"";position:absolute;left:50%;bottom:3px;width:16px;height:3px;margin-left:-8px;border-radius:3px;background:var(--acc)}
section{background:var(--glass);border:1px solid var(--edge);border-radius:14px;box-shadow:0 10px 36px rgba(0,0,0,.3),inset 0 1px 0 rgba(255,255,255,.04);padding:18px 20px 20px}
h2{font:600 19px var(--ffd)!important}
h2::before{display:none}
.kpi{background:var(--glass);border:1px solid var(--edge);border-radius:12px;box-shadow:0 6px 24px rgba(0,0,0,.22),inset 0 1px 0 rgba(255,255,255,.04);padding:14px 16px}
.kpi::before{left:16px;top:20px;bottom:auto;width:7px;height:7px;border-radius:50%;opacity:1}
.kpi::after{display:none}
.kpi .l{font:500 12.5px var(--ff)!important;text-transform:none;color:var(--dim);padding-left:15px}
.kpi .v{font:600 32px/1 var(--ffd)!important;margin-top:10px}
.kpi .v small{font:500 14px var(--ff);color:var(--dim)}
.btn,select{background:rgba(255,255,255,.06);border:1px solid var(--edge);border-radius:6px;font:500 12.5px var(--ff)!important;color:var(--text)}
.btn:hover{background:rgba(255,255,255,.1);border-color:var(--edge);color:var(--text)}
select{font-size:13px!important}
select:focus{outline:2px solid var(--acc);outline-offset:-1px}
.seg{border:1px solid var(--edge);border-radius:8px;background:rgba(255,255,255,.04);padding:2px;gap:2px}
.seg button{background:transparent;border:0!important;border-radius:6px;color:var(--dim);font:500 12.5px var(--ff)!important}
.seg button.on{background:rgba(255,255,255,.1);color:var(--text);box-shadow:inset 0 -2px 0 var(--acc)}
.st{background:rgba(255,255,255,.05);border:1px solid var(--edge2);border-radius:8px;color:var(--dim);font:400 12px var(--ff)!important;padding:6px 11px}
.st b{font:600 13.5px var(--ff);margin-left:6px}
.rada{border-radius:10px;border:1px solid transparent;border-left:3px solid var(--rc)}
.rada b{font:600 12px var(--ff)!important}
.chart{background:rgba(0,0,0,.16);border:1px solid var(--edge2);border-radius:10px;padding:12px 12px 6px}
.ct{font:500 12.5px var(--ff)!important;color:var(--dim)}
.lg i{border-radius:2px}
.yl,.xl{font:11px var(--ff)!important;fill:var(--dim2)}
.rl{font:600 10.5px var(--ff)!important}
.tip{background:rgba(28,29,34,.84);backdrop-filter:blur(24px) saturate(140%);-webkit-backdrop-filter:blur(24px) saturate(140%);border:1px solid var(--edge);border-radius:10px;box-shadow:0 12px 32px rgba(0,0,0,.45)}
.tip .tt{color:var(--text);font:600 12px var(--ff)!important}
th{font:500 12px var(--ff)!important;color:var(--dim);border-bottom:1px solid var(--edge)}
td{border-bottom:1px solid var(--edge2)}
tbody tr:hover td{background:rgba(255,255,255,.04)}
.tag{border-radius:999px;font:600 10.5px var(--ff)!important;padding:1px 8px}
.hm .c{border-radius:5px}
.hm .dz{font-weight:500}
.leg i{border-radius:4px}
@media (max-width:640px){h1{font-size:21px!important}section{padding:14px 12px 16px;border-radius:12px}.kpi .v{font-size:24px!important}}
/* v39 (1.29.0): tablica wyników – ostatnia sesja na tle 7 ostatnich, rekordy */
.chart{min-width:0}.chart svg{max-width:100%}/* v46: po zwężeniu okna stary wykres nie rozpycha strony */
.tw{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px}
.tw .k{position:relative;background:rgba(0,0,0,.16);border:1px solid var(--edge2);border-radius:12px;padding:14px 16px 10px;overflow:hidden}
.tw .k::before{content:"";position:absolute;left:16px;top:20px;width:7px;height:7px;border-radius:50%;background:var(--kc,var(--acc))}
.tw .l{color:var(--dim);font:500 12.5px var(--ff);padding-left:15px}
.tw .v{font:600 44px/1.05 var(--ffd);margin-top:8px;font-variant-numeric:tabular-nums;color:var(--text)}
.tw .v small{font:500 16px var(--ff);color:var(--dim);margin-left:6px}
.tw .d{font:400 12.5px var(--ff);color:var(--dim);margin-top:4px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.tw .d b{font-weight:600;color:var(--text)}.tw .d b.o{color:var(--ok)}.tw .d b.w{color:var(--warn)}
.tw svg{display:block;width:100%;height:50px;overflow:visible}
.tw .sp{fill:none;stroke:var(--kc,var(--acc));stroke-width:2;stroke-linejoin:round;stroke-linecap:round;vector-effect:non-scaling-stroke;opacity:.9}
.tw .md{stroke:rgba(255,255,255,.22);stroke-width:1;stroke-dasharray:3 3;vector-effect:non-scaling-stroke}
.tw .xd{display:flex;justify-content:space-between;color:var(--dim2);font:400 10.5px var(--ff);margin-top:2px}
.rek{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px;margin-top:12px}
.rek .r{background:rgba(255,255,255,.035);border:1px solid var(--edge2);border-radius:10px;padding:10px 14px;font-size:12.5px;color:var(--dim)}
.rek .r b{display:block;color:var(--text);font:600 19px var(--ffd);margin:2px 0 1px}
.rek .r.nowy{border-color:rgba(217,220,225,.5);background:rgba(217,220,225,.07)}
.rek .r.nowy b::after{content:" ★ nowy";color:var(--acc);font:600 12px var(--ff);margin-left:4px}
@media (max-width:920px){.tw{grid-template-columns:1fr 1fr}.rek{grid-template-columns:1fr}.tw .v{font-size:34px}}
/* v40 (1.29.1): ekrany ultra wide – raport na szerokość okna, od 2200 px sekcje pod sesją w dwóch kolumnach */
@media (min-width:1800px){.wrap{max-width:min(3400px,calc(100vw - 48px))}}
@media (min-width:2200px){.kol{column-count:2;column-gap:18px}.kol>section{break-inside:avoid;-webkit-column-break-inside:avoid;page-break-inside:avoid}.tw .v{font-size:50px}}
/* v43 (1.31.0): platyna + delikatna chroma, większy tekst, skrócone tabele */
:root{--chroma:conic-gradient(from 210deg,#7fd8ff,#a5a0ff,#f0a0dc,#ffc79a,#d9f2a0,#8fe8cf,#7fd8ff)}
html,body{font-size:15px}
body{background:radial-gradient(1100px 720px at 6% -8%,rgba(60,66,78,.35),transparent 62%),radial-gradient(1000px 760px at 102% 2%,rgba(60,58,72,.28),transparent 60%),#0B0C10;background-attachment:fixed}
#s-wyniki{position:relative;border-color:transparent;background:linear-gradient(#15161b,#15161b) padding-box,linear-gradient(rgba(11,12,16,.5),rgba(11,12,16,.5)) border-box,var(--chroma) border-box;box-shadow:0 0 34px rgba(165,160,255,.07),0 0 60px rgba(127,216,255,.05)}
.sub,.note,.kpi .s,.tw .d,.rek .r,.leg{font-size:14px!important}
nav.tabs a,.kpi .l,.tw .l,.ct,.wnio,.rada,.empty{font-size:14.5px!important}
.btn,.seg button,select,.chip{font-size:14px!important}
table{font-size:14.5px}th{font-size:13.5px!important}.tag{font-size:12px!important}
.yl,.xl{font-size:12.5px!important;fill:#8b9098}.rl{font-size:12.5px!important;paint-order:stroke;stroke:#0E0F13;stroke-width:4px;stroke-linejoin:round}
.tip,.tip .tt{font-size:13.5px!important}.tw .xd{font-size:12.5px}.hm{font-size:12.5px}td .d{font-size:12.5px!important}
.rada b{font-size:13.5px!important}footer{font-size:13px}
.tw .v,.kpi .v{letter-spacing:-.01em}
h1{display:flex;align-items:center;gap:20px;flex-wrap:wrap}h1 .znak{height:27px;width:auto;display:block}h1 .rs{color:var(--dim);font:500 19px var(--ff)}
@media (max-width:640px){h1 .znak{height:19px}h1 .rs{font-size:15px}}
.sg{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:24px;margin:2px 0 16px}
.sg .l{color:var(--dim);font-size:14.5px}.sg .v{font:600 42px/1.1 var(--ffd);font-variant-numeric:tabular-nums;margin-top:4px}.sg .v small{font:500 16px var(--ff);color:var(--dim);margin-left:6px}
.sg .v.w{color:var(--warn)}.sg .s{color:var(--dim);font-size:14px;margin-top:2px}
.pom{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:0 36px;margin-bottom:10px}
.pom .p{display:flex;justify-content:space-between;gap:16px;border-top:1px solid var(--edge2);padding:9px 0;font-size:14.5px;color:var(--dim)}
.pom .p b{color:var(--text);font-weight:500;text-align:right;font-variant-numeric:tabular-nums}.pom .p b.w{color:var(--warn)}
.wiecej{margin:10px 0 14px}
#tWerd{margin-bottom:6px}#tWerd td:first-child{white-space:normal;min-width:260px}h3.wh{margin:18px 0 8px;font:600 14px var(--ff);color:var(--dim)}
#tWer td:nth-child(3){white-space:normal;min-width:260px}
table.krotka tbody tr:nth-child(n+11){display:none}
@media (max-width:920px){.sg{grid-template-columns:1fr 1fr}.pom{grid-template-columns:1fr}.sg .v{font-size:32px}}
</style>
</head>
<body>
<div class="wrap">
  <header>
    <div class="hl"><img class="logo" src="__IKONA__" alt=""><div><h1><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -5.5 920.5 83.0" class="znak" role="img" aria-label="COD GODMODE"><path d="M67,10.5 A36,36 0 1 0 67,61.5 M130,0 A36,36 0 1 1 129.9,0 Z M193,0 H213 A36,36 0 0 1 213,72 H193 M372.4,10.5 A36,36 0 1 0 383,36 H353 M446,0 A36,36 0 1 1 445.9,0 Z M509,0 H529 A36,36 0 0 1 529,72 H509 M592,72 V0 L626,42 L660,0 V72 M723,0 A36,36 0 1 1 722.9,0 Z M786,0 H806 A36,36 0 0 1 806,72 H786 M869,0 H915 M869,36 H915 M869,72 H915" fill="none" stroke="#EDEFF2" stroke-width="11.0" stroke-linecap="round" stroke-linejoin="round"/></svg><span class="rs">RAPORT SESJI</span></h1><div class="sub" id="podpisRap">CALL OF DUTY</div></div></div>
    <div class="chip"><i></i><span id="gen"></span></div>
  </header>
  <nav class="tabs" id="nav"><a href="#s-wyniki" class="on">Wyniki</a><a href="#s-sesja">Sesja</a><a href="#s-dni">Dni</a><a href="#s-tyg">Tygodnie</a><a href="#s-godz">Godziny</a><a href="#s-wer">Wersje</a><a href="#s-bench">Benchmarki</a></nav>
  <section id="s-wyniki">
    <div class="sh"><h2>TABLICA WYNIKÓW</h2><div class="ctl"><span class="note" id="nWyn"></span></div></div>
    <div class="tw" id="tw"></div>
    <div class="rek" id="rek"></div>
  </section>
  <div class="kpis" id="kpis"></div>

  <section id="s-sesja">
    <div class="sh"><h2>SESJA</h2><div class="ctl"><button class="btn" id="prev" title="Starsza sesja">‹ starsza</button><select id="sel" aria-label="Wybór sesji"></select><button class="btn" id="next" title="Nowsza sesja">nowsza ›</button></div></div>
    <div class="sg" id="sgl"></div>
    <div class="pom" id="sst"></div>
    <button class="btn wiecej" id="wiecejPom">Pokaż wszystkie pomiary</button>
    <div class="rada" id="rada" hidden></div>
    <div class="chart"><div class="ct"><span>ŁĄCZE · PING (MS)</span><span class="lg"><span><i style="background:var(--ping)"></i>INTERNET</span><span class="slOnly"><i style="background:var(--ant)"></i>ANTENA STARLINK</span><span><i class="b" style="background:rgba(255,59,48,.55)"></i>PRZERWA</span><span class="slOnly"><i class="b" style="background:var(--sl);height:4px"></i>UTRATA PAKIETÓW STARLINK (PASEK U DOŁU)</span></span></div><div class="cv" id="cPing"></div></div>
    <div class="g2">
      <div class="chart"><div class="ct"><span>GPU · TEMPERATURA (°C)</span><span class="lg"><span><i style="background:var(--temp)"></i>TEMPERATURA</span></span></div><div class="cv" id="cTemp"></div></div>
      <div class="chart"><div class="ct"><span>GPU · MOC (W)</span><span class="lg"><span><i style="background:var(--pow)"></i>POBÓR</span><span><i class="b" style="background:rgba(255,196,0,.85);height:4px"></i>LIMIT MOCY (PASEK U DOŁU)</span></span></div><div class="cv" id="cPow"></div></div>
    </div>
    <div class="chart" style="margin-top:14px"><div class="ct"><span>WĄSKIE GARDŁO · OBCIĄŻENIE GPU I CPU (%)</span><span class="lg"><span><i style="background:var(--gpuu)"></i>GPU</span><span><i style="background:var(--cpum)"></i>CPU · NAJBARDZIEJ OBCIĄŻONY RDZEŃ</span><span><i style="background:var(--cput)"></i>CPU · CAŁOŚĆ</span></span></div><div class="cv" id="cLoad"></div></div>
    <div class="chart" style="margin-top:14px"><div class="ct"><span>KLATKI W MECZU · FPS WYŚWIETLANE (CO 5 S)</span><span class="lg"><span><i style="background:var(--fps)"></i>ŚREDNIO</span><span><i style="background:var(--fpsl)"></i>1% LOW</span><span><i style="background:var(--real)"></i>PRAWDZIWE</span><span><i class="b" style="background:rgba(255,59,48,.85)"></i>PRZYCIĘCIE ≥50 MS</span><span><i class="b" style="background:rgba(46,230,107,.45)"></i>WALKA</span><span><i class="b" style="background:rgba(255,196,0,.5)"></i>MAPA, MENU</span></span></div><div class="cv" id="cFps"></div></div>
    <div class="chart" style="margin-top:14px"><div class="ct"><span>OPÓŹNIENIE PC · OD STEROWANIA DO OBRAZU (MS, CO 5 S)</span><span class="lg"><span><i style="background:var(--lat)"></i>ŚREDNIO W OKNIE 5 S</span></span></div><div class="cv" id="cLat"></div></div>
    <div class="ct" style="margin:18px 4px 0"><span>MECZE W SESJI · PODZIAŁ PO EKRANACH ŁADOWANIA</span><span><span class="note" id="nMecze"></span><button class="btn csv" data-t="tMecze" data-n="mecze_sesji">CSV</button></span></div>
    <div class="scroll" style="margin-top:6px"><table id="tMecze"></table></div>
  </section>

  <div class="kol">   <!-- v40: ultra wide – dwie kolumny -->
  <section id="s-dni">
    <div class="sh"><h2 id="h30">OSTATNIE 30 DNI</h2><div class="ctl"><span class="note" id="n30"></span><div class="seg" id="zakres"><button data-d="7">7 DNI</button><button data-d="30" class="on">30 DNI</button><button data-d="90">90 DNI</button></div><button class="btn csv" data-t="tSes" data-n="sesje">CSV</button></div></div>
    <div class="chart"><div class="ct"><span>CZAS GRY DZIENNIE (H)</span><span class="lg"><span><i class="b" style="background:var(--acc)"></i>GODZINY</span><span><i class="b" style="background:var(--sl);border-radius:50%"></i>ZMIANA WERSJI</span></span></div><div class="cv" id="cDays"></div></div>
    <div class="chart" style="margin-top:14px"><div class="ct"><span>PING ŚREDNI (MS)</span></div><div class="cv" id="cDaysP"></div></div>
    <div class="scroll"><table id="tSes" class="krotka"></table></div><button class="btn wiecej" data-w="tSes">Pokaż więcej</button>
  </section>

  <section id="s-tyg">
    <div class="sh"><h2>TYGODNIE</h2><div class="ctl"><span class="note" id="nTyg"></span><button class="btn csv" data-t="tTyg" data-n="tygodnie">CSV</button></div></div>
    <div class="chart"><div class="ct"><span>CZAS GRY W TYGODNIU (H)</span><span class="lg"><span><i class="b" style="background:var(--acc)"></i>GODZINY</span></span></div><div class="cv" id="cTyg"></div></div>
    <div class="chart" style="margin:14px 0"><div class="ct"><span>CZAS NA 240 HZ W MECZACH (%)</span><span class="lg"><span><i style="background:var(--ok)"></i>LEKKIE</span><span><i style="background:var(--low)"></i>CIĘŻKIE</span></span></div><div class="cv" id="cTygP"></div></div>
    <div class="scroll"><table id="tTyg"></table></div>
    <div class="chart" style="margin-top:18px"><div class="ct"><span id="tTermT">TERMIKA KARTY · TEMPERATURA PRZY TEJ SAMEJ MOCY</span><span class="lg"><span><i style="background:var(--temp)"></i>SESJA (°C)</span></span></div><div class="cv" id="cTerm"></div><div class="note" id="nTerm" style="margin:8px 4px 0"></div></div>
    <div class="ct" style="margin:22px 4px 0"><span>TAGI SESJI · PORÓWNANIE</span><span class="note" id="nTagi"></span></div>
    <div class="scroll" style="margin-top:6px"><table id="tTagi"></table></div>
  </section>

  <section id="s-godz">
    <div class="sh"><h2>GODZINY</h2><div class="ctl"><span class="note" id="nGodz"></span><div class="seg" id="miara"><button data-m="czas" class="on">CZAS GRY</button><button data-m="ping">PING</button><button data-m="lim">240 HZ</button></div></div></div>
    <div id="hm" class="hm"></div>
    <div class="leg" id="hmLeg"></div>
    <div class="wnio" id="hmWn"></div>
  </section>

  <section id="s-wer">
    <div class="sh"><h2>ZMIANY WERSJI</h2><div class="ctl"><span class="note" id="nWer"></span><button class="btn csv" data-t="tWer" data-n="zmiany_wersji">CSV</button></div></div>
    <div class="note" id="nWerd" style="margin:2px 0 8px"></div><div class="scroll"><table id="tWerd"></table></div><h3 class="wh">Wszystkie zmiany</h3>
    <div class="scroll"><table id="tWer" class="krotka"></table></div><button class="btn wiecej" data-w="tWer">Pokaż więcej</button>
    <div id="s-aw" class="ct" style="margin:22px 4px 0;scroll-margin-top:80px"><span>AWARIE GRY · CO SIĘ POWTARZA</span><span class="note" id="nAw"></span></div>
    <div class="scroll"><table id="tAw"></table></div>
    <div id="s-stab" class="ct" style="margin:22px 4px 0;scroll-margin-top:80px"><span>STABILNOŚĆ GRY · AWARIE NA WERSJĘ STEROWNIKA</span><span class="note" id="nStab"></span></div>
    <div class="scroll" style="margin-top:6px"><table id="tStab"></table></div>
    <div id="s-ab" class="ct" style="margin:22px 4px 0;scroll-margin-top:80px"><span>PORÓWNANIE STEROWNIKÓW (A/B) · MECZE LEKKIE I CIĘŻKIE</span><span class="note" id="nAB"></span></div>
    <div class="scroll" style="margin-top:6px"><table id="tAB"></table></div>
    <div id="s-test" class="ct" style="margin:22px 4px 0;scroll-margin-top:80px"><span>TESTY USTAWIEŃ (A/B) · MECZE PRZED I PO JEDNEJ ZMIANIE</span><span class="note" id="nTest"></span></div>
    <div class="scroll" style="margin-top:6px"><table id="tTest"></table></div>
  </section>

  <section id="s-bench">
    <div class="sh"><h2>BENCHMARKI</h2><div class="ctl"><span class="note" id="nRef"></span><button class="btn csv" data-t="tBench" data-n="benchmarki">CSV</button></div></div>
    <div class="chart"><div class="ct"><span>FPS PRAWDZIWE · ŚREDNIO I 1% LOW</span><span class="lg"><span><i style="background:var(--acc)"></i>ŚREDNIO</span><span><i style="background:var(--low)"></i>1% LOW</span><span><i class="b" style="background:var(--ok)"></i>WZORZEC</span></span></div><div class="cv" id="cBench"></div></div>
    <div class="scroll"><table id="tBench"></table></div>
  </section>

  </div>
  <footer>Raport generowany automatycznie przez COD Godmode po każdej sesji · dane: historia_sesji.csv, logi_lacza, historia_benchmarkow.csv, historia_starlink.csv, historia_meczow.csv, historia_wersji.csv · claude-opus-5-6</footer>
</div>
<script>
const D = /*__DANE__*/null;
const CELN = (D && D.celN >= 30) ? D.celN : 240;   // v29: cel klatek z limitu gry (u Marcina 240)
// v51: sesja bez generatora klatek ma cel 120 FPS; opis celu osobno dla każdej sesji (twarda spacja – bez podmiany na bieżący cel)
const bezFg = s => !!(s && s.fLim === 120 && s.fReal && s.fps != null && s.fps / s.fReal < 1.3);
const tenCel = s => s.fLim == null || (s.fLim === 120) === (CELN === 120);
const celS = f => { if (!f || Math.abs(f - CELN) <= 10) return (D && D.cel) || '240 Hz'; if (f === 120) return '120 FPS'; const h = [60, 75, 90, 100, 120, 144, 160, 165, 170, 175, 180, 200, 240, 280, 300, 360, 480, 500, 540].find(x => x >= f && x - f <= 10); return h ? h + '\u00A0Hz' : f + ' FPS'; };
(function () {
  'use strict';
  const $ = id => document.getElementById(id);
  const NS = 'http://www.w3.org/2000/svg';
  const nf = (v, d = 0) => (v == null || isNaN(v)) ? '—' : Number(v).toLocaleString('pl-PL', { minimumFractionDigits: d, maximumFractionDigits: d });
  const esc = s => String(s == null ? '' : s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const pad = n => String(n).padStart(2, '0');
  const hhmm = ms => { const d = new Date(ms); return pad(d.getHours()) + ':' + pad(d.getMinutes()); };
  const plural = (n, a, b, c) => n === 1 ? a : (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14)) ? b : c;
  const dur = m => m == null ? '—' : (m >= 60 ? Math.floor(m / 60) + ' h ' + pad(Math.round(m % 60)) + ' min' : Math.round(m) + ' min');
  // v20: przycięcia ≥50 ms tylko w meczach – z podziału na mecze (okna z generatorem), inaczej z historii; null = brak meczów / podziału
  const lista = x => Array.isArray(x) ? x : (x ? [x] : []);   // v24: pojedynczy odcinek → tablica
  const przycMecze = s => {
    const mm = lista((D.mecze || {})[s.plik]).filter(m => m.typ === 'mecz' && m.p50g != null);
    if (mm.length) { const p = mm.reduce((a, m) => a + m.p50g, 0), sek = mm.reduce((a, m) => a + (m.sekG || 0), 0);
      const mw = mm.filter(m => m.sekW != null && m.sekW >= 60);   // v41: jak w historii meczów – mecze z ≥1 min walki
      const wp = mw.reduce((a, m) => a + (m.p50w || 0), 0), ws = mw.reduce((a, m) => a + (m.sekW || 0), 0);   // v36: przycięcia w walce
      return { n: p, min: sek / 60, h: sek >= 60 ? p * 3600 / sek : null, przycz: przyczSuma(mm), przTlo: przTloSuma(mm), wn: ws >= 60 ? wp : null, wh: ws >= 60 ? wp * 3600 / ws : null, wmin: ws >= 60 ? ws / 60 : null }; }   // v37: wmin
    if (s.p50m != null && s.mMin != null && s.mMin > 0) { const wOk = s.p50w != null && s.wMin != null && s.wMin > 0; return { n: s.p50m, min: s.mMin, h: s.p50m * 60 / s.mMin, wn: wOk ? s.p50w : null, wh: wOk ? s.p50w * 60 / s.wMin : null, wmin: wOk ? s.wMin : null }; }
    return null;
  };
  const przycWiersz = m => { const h = m.p50g != null ? (m.sekG >= 60 ? m.p50g * 3600 / m.sekG : null) : m.p50h; const wh = m.sekW >= 60 ? m.p50w * 3600 / m.sekW : null;   // v36: w walce
    return { t: wh != null ? 'w walce ' + nf(m.p50w) + ' · ' + nf(wh, 1) + '/h · cały mecz ' + nf(m.p50g != null ? m.p50g : m.p50) : nf(m.p50g != null ? m.p50g : m.p50) + (h != null ? ' · ' + nf(h) + '/h' : ''), w: wh != null ? wh >= 12 : (h != null && h >= 60) }; };   // v37: najpierw walka
  // v21: z czym zbiegały się przycięcia w meczu (jedno przycięcie może mieć kilka przyczyn; „bez związku” = żadna z nich)
  const PRZN = { gpu: 'karta 95–100%', moc: 'limit mocy karty', cpu: 'rdzeń CPU 95%+', ping: 'skok pingu', sl: 'utrata Starlink', tlo: 'program w tle', dpc: 'przerwania sterowników', bez: 'bez związku', kp: 'klatka: silnik gry', kk: 'klatka: karta', kw: 'klatka: wyświetlanie' };   // v34
  const PRZR = { gpu: 'z kartą na 95–100% – pomoże DLSS 33% albo niższy limit FPS', moc: 'z limitem mocy karty – pomoże niższy limit FPS albo lżejsze ustawienia', cpu: 'z rdzeniem procesora na 95–100% – zamknij programy w tle',
    ping: 'ze skokami pingu – to łącze lub serwer, nie komputer', sl: 'z utratą pakietów Starlink – to łącze, nie komputer', tlo: 'z programem w tle (skok procesora albo dysku) – nazwy przy meczu w tabeli MECZE',
    dpc: 'z przerwaniami sterowników (DPC) – sterownik zajmuje rdzeń; sprawdź sterowniki sieci, dźwięku i karty' };   // v34
  // v33: przy „program w tle” – które programy (nazwa i liczba przycięć)
  const tloTxt = t => t ? ' (' + Object.keys(t).sort((a, b) => t[b] - t[a]).slice(0, 4).map(k => k + ' ' + t[k]).join(', ') + ')' : '';
  const przRang = k => k === 'bez' ? 1 : (k === 'kp' || k === 'kk' || k === 'kw') ? 2 : 0;   // v34: rodzaj klatki na końcu
  const przyczTxt = (p, t) => p ? Object.keys(PRZN).filter(k => p[k] > 0).sort((a, b) => (przRang(a) - przRang(b)) || (p[b] - p[a])).map(k => PRZN[k] + ' ' + p[k] + (k === 'tlo' ? tloTxt(t) : '')).join(' · ') : '';
  const przyczSuma = mm => { const o = {}; mm.forEach(m => { if (m.przycz) Object.keys(m.przycz).forEach(k => o[k] = (o[k] || 0) + (m.przycz[k] || 0)); }); return Object.keys(o).length ? o : null; };
  const przTloSuma = mm => { const o = {}; mm.forEach(m => { if (m.przTlo) Object.keys(m.przTlo).forEach(k => o[k] = (o[k] || 0) + (m.przTlo[k] || 0)); }); return Object.keys(o).length ? o : null; };
  // v21: zmiany wersji (sterownik, gra, Windows, grafika) – mecze lekkie / ciężkie przed (ostatnie 20 każdego rodzaju) i po zmianie (do następnej zmiany)
  const SKN = { sterownik: 'sterownik ' + (D.karta || 'NVIDIA'), gra: 'aktualizacja gry', windows: 'Windows', grafika: 'grafika (wzorzec)' };   // v30: producent karty
  const SKK = { sterownik: 'STEROWNIK', gra: 'GRA', windows: 'WINDOWS', grafika: 'GRAFIKA' };
  const wersje = (D.wersje || []).filter(v => v.od != null && v.p).sort((a, b) => a.od - b.od);
  const meczeH = (D.meczeH || []).filter(m => m.t != null && m.lim != null), meczeW = (D.meczeH || []).filter(m => m.t != null);   // v51: lim tylko z meczów z tym samym celem klatek
  const strz = (d, thr) => d == null ? '' : d >= thr ? '▲' : d <= -thr ? '▼' : '=';
  const porownaj = (v, doT) => {
    const nast = wersje.find(x => x.od > v.od), kon = Math.min(nast ? nast.od : Infinity, doT != null ? doT : Infinity);
    const sr = (l, p) => { let s = 0, w = 0; l.forEach(m => { if (m[p] != null) { const q = m.min || 1; s += m[p] * q; w += q; } }); return w ? s / w : null; };
    const o = { nPo: 0 };
    ['lekki', 'ciezki'].forEach(r => { const a = meczeH.filter(m => m.r === r && m.t < v.od).slice(-20), b = meczeH.filter(m => m.r === r && m.t >= v.od && m.t < kon);
      o.nPo += b.length; o[r] = { nA: a.length, nB: b.length, a: sr(a, 'lim'), b: sr(b, 'lim'), la: sr(a, 'lat'), lb: sr(b, 'lat'), wB: b.reduce((s, m) => s + (m.min || 1), 0) }; });
    let la = 0, lb = 0, w = 0; ['lekki', 'ciezki'].forEach(r => { const x = o[r]; if (x.nB && x.nA >= 3 && x.la != null && x.lb != null) { la += x.la * x.wB; lb += x.lb * x.wB; w += x.wB; } });
    o.lat = w ? { a: la / w, b: lb / w } : null;   // opóźnienie przy tym samym miksie meczów
    // v33: prawdziwe klatki i przycięcia w meczach (/h) – z sesji: ostatnie 8 przed zmianą vs sesje po niej (do następnej zmiany)
    const sA = (D.sesje || []).filter(s => s.mMin > 0 && sesT(s) < v.od).slice(-8), sB = (D.sesje || []).filter(s => s.mMin > 0 && sesT(s) >= v.od && sesT(s) < kon);
    const przW = l => { let p = 0, m = 0; l.forEach(x => { if (x.p50w != null && x.wmin > 0) { p += x.p50w * x.wmin / 60; m += x.wmin; } }); return m >= 10 ? p * 60 / m : null; };   // v37: przycięcia w walce (/h) z historii meczów
    const wA = meczeH.filter(x => x.t < v.od && x.wmin > 0).slice(-20), wB = meczeH.filter(x => x.t >= v.od && x.t < kon);
    const realS = l => { let s = 0, m = 0; l.forEach(x => { if (x.fReal != null) { s += x.fReal * x.mMin; m += x.mMin; } }); return m >= 15 ? s / m : null; };
    o.prz = { a: przW(wA), b: przW(wB) }; o.real = { a: realS(sA), b: realS(sB) };
    return o;
  };
  const porTxt = (o, r) => { const x = o[r]; return x && x.nA >= 3 && x.nB >= 1 && x.a != null && x.b != null ? { t: nf(x.a) + '% → ' + nf(x.b) + '% ' + strz(x.b - x.a, 3), d: x.b - x.a, n: x.nB } : null; };
  const sesT = s => { const d = pd(s.data), m = /(\d+):(\d+)/.exec(s.start || ''); if (m) d.setHours(+m[1], +m[2]); return d.getTime(); };
  const dmy = ms => { const d = new Date(ms); return pad(d.getDate()) + '.' + pad(d.getMonth() + 1) + ' ' + hhmm(ms); };
  const sgn = v => v == null ? '' : (v > 0 ? '+' : '') + nf(v, 1) + '%';
  const cls = (v, warnAbove) => v != null && v > warnAbove ? 'w' : '';
  if (!D) { document.querySelector('.wrap').innerHTML = '<div class="empty">Brak danych – raport powstanie po pierwszej sesji trybu gry.</div>'; return; }
  $('gen').textContent = 'WYGENEROWANO ' + D.wygenerowano;
  $('podpisRap').textContent = ['Call of Duty', String(D.komputer || ''), D.starlink ? 'Starlink' : ''].filter(x => x).join(' · ');   // v29; v31: zwykłe litery
  if (!D.starlink) document.querySelectorAll('.slOnly').forEach(e => e.style.display = 'none');

  const ses = (D.sesje || []).slice();
  const pd = s => { const p = (s || '').split('-').map(Number); return new Date(p[0], p[1] - 1, p[2]); };
  const today = new Date(); today.setHours(0, 0, 0, 0);
  const since = n => new Date(today.getTime() - (n - 1) * 864e5);
  const inLast = (s, n) => pd(s.data) >= since(n);
  const sum = (a, f) => a.reduce((x, y) => x + (f(y) || 0), 0);
  const wavg = (a, f) => { let w = 0, t = 0; a.forEach(s => { const v = f(s); if (v != null && s.min > 0) { w += v * s.min; t += s.min; } }); return t ? w / t : null; };
  const ref = D.wzorzec;
  // Porównanie: wzorzec, gdy ta sama mapa i ten sam render (DLSS); inny render → poprzedni benchmark z tym samym renderem
  const refB = ref ? ((D.bench || []).find(x => x.plik === ref.plik) || {}) : {};
  const refR = ref ? (ref.render || refB.render || null) : null, refL = ref ? (ref.limit || refB.limit || null) : null;
  const mn = x => x && x.fps && x.fg > x.fps * 1.2 ? Math.round(x.fg / x.fps) : 1;   // v44: mnożnik generatora klatek
  const bench = (D.bench || []).map((b, i, all) => {
    const sameMap = x => !x.mapa || !b.mapa || x.mapa === b.mapa;
    let base = null, poprz = false;
    if (ref && sameMap(ref) && (!refR || !b.render || refR === b.render) && (!refL || !b.limit || refL === b.limit) && mn(ref) === mn(b)) base = ref;
    else if (ref) { for (let j = i - 1; j >= 0; j--) { const x = all[j]; if (x.render === b.render && (!b.limit || !x.limit || x.limit === b.limit) && sameMap(x) && mn(x) === mn(b) && x.fps >= 30 && x.low1 != null) { base = x; poprz = true; break; } } }
    const fg = b.fg && b.fps && b.fg > b.fps * 1.2 ? b.fg : null;
    return Object.assign({}, b, { fg: fg, poprz: poprz,
      dF: base && base.fps && b.fps != null ? (b.fps - base.fps) / base.fps * 100 : null,
      dL: base && base.low1 && b.low1 != null ? (b.low1 - base.low1) / base.low1 * 100 : null,
      inna: !!ref && !base
    });
  });

  // ---------- KPI ----------
  const s7 = ses.filter(s => inLast(s, 7)), s30 = ses.filter(s => inLast(s, 30));
  const min7 = sum(s7, s => s.min), min30 = sum(s30, s => s.min);
  const p7 = wavg(s7, s => s.ping), a7 = wavg(s7, s => s.ant);
  const prz30 = sum(s30, s => s.przerwy);
  const lastG = ses.slice().reverse().find(s => s.gT != null);
  const lb = bench[bench.length - 1];
  const kp = [
    { l: 'Sesje · 7 dni', v: nf(s7.length), s: dur(min7) + ' gry' },
    { l: 'Ping internet · 7 dni', v: nf(p7), u: 'ms', s: a7 != null ? 'antena Starlink ' + nf(a7) + ' ms' : 'ostatnie 7 dni', vc: p7 != null && p7 > 45 ? 'var(--warn)' : null },
    { l: 'Przerwy łącza · 30 dni', v: nf(prz30), s: 'łącznie ' + nf(sum(s30, s => s.przerwyS)) + ' s · skoki >150 ms: ' + nf(sum(s30, s => s.skoki)), kc: prz30 ? 'var(--warn)' : 'var(--ok)', vc: prz30 ? 'var(--warn)' : 'var(--ok)' },
    /* v43: karta z ostatniej sesji jest w Tablicy wyników */ false && { l: 'GPU · ostatnia sesja', v: lastG ? nf(lastG.gT) : '—', u: lastG ? '°C' : '', s: lastG ? ['maks. ' + nf(lastG.gTMax) + ' °C', lastG.gW != null ? nf(lastG.gW) + ' W' : null, lastG.limMoc != null ? 'limit ' + nf(lastG.limMoc) + '%' : null].filter(x => x).join(' · ') : 'zapis danych GPU od 6.11.2026', kc: 'var(--temp)' },
    { l: 'Ostatni benchmark', v: lb ? (lb.fg ? nf(lb.fg) + ' / ' + nf(lb.fps) : nf(lb.fps)) : '—', u: lb ? 'fps' : '', s: lb ? '1% low ' + nf(lb.low1) + (lb.dL != null && !lb.wzorzec ? ' · ' + sgn(lb.dL) + (lb.poprz ? ' vs poprzedni (ten sam render)' : ' vs wzorzec') : (lb.wzorzec ? ' · wzorzec' : '')) : 'brak', kc: 'var(--low)', vc: lb && lb.dL != null && lb.dL < -2 ? 'var(--warn)' : null },
    { l: 'Czas gry · 30 dni', v: nf(min30 / 60, 1), u: 'h', s: s30.length + ' ' + plural(s30.length, 'sesja', 'sesje', 'sesji') }
  ];
  // ---------- v39: tablica wyników – ostatnia sesja na tle 7 ostatnich (≥10 min), rekordy meczów i seria bez przycięć w walce ----------
  try {
    const CEL = D.cel || '240 Hz';
    const sq = ses.filter(s => (s.min || 0) >= 10).sort((a, b) => sesT(a) - sesT(b)).slice(-7);
    const pwS = s => { const p = przycMecze(s); if (p && p.wh != null) return p.wh; return (s.p50w != null && s.wMin >= 5) ? s.p50w * 60 / s.wMin : null; };
    const med = a => { const v = a.filter(x => x != null).sort((x, y) => x - y); return v.length ? (v.length % 2 ? v[(v.length - 1) / 2] : (v[v.length / 2 - 1] + v[v.length / 2]) / 2) : null; };
    const dmy = s => { const d = new Date(sesT(s)); return pad(d.getDate()) + '.' + pad(d.getMonth() + 1); };
    const kaf = [
      { l: 'Przycięcia w walce', u: '/h', f: pwS, d: 1, ml: true, prog: 0.5, kc: v => v == null ? 'var(--dim2)' : v < 3 ? 'var(--ok)' : v < 12 ? 'var(--warn)' : 'var(--crit)' },
      { l: 'Czas na ' + CEL, u: '%', f: s => tenCel(s) ? s.fLimP : null, d: 0, ml: false, prog: 2, kc: v => v == null ? 'var(--dim2)' : v >= 70 ? 'var(--ok)' : v >= 40 ? 'var(--warn)' : 'var(--crit)' },
      { l: 'Opóźnienie PC', u: 'ms', f: s => s.lat, d: 1, ml: true, prog: 0.3, kc: () => 'var(--lat)' },
      { l: 'Karta graficzna', u: '°C', f: s => s.gT, d: 0, ml: true, prog: 1, kc: () => 'var(--temp)', dod: s => s.limMoc != null ? 'limit mocy ' + nf(s.limMoc) + '%' : '' }
    ];
    if (sq.length) {
      const ost = sq[sq.length - 1];
      $('nWyn').textContent = 'ostatnia sesja ' + dmy(ost) + ' ' + (ost.start || '') + ' · ' + dur(ost.min) + ' · na tle ' + sq.length + ' ' + plural(sq.length, 'ostatniej sesji', 'ostatnich sesji', 'ostatnich sesji') + ' (≥10 min)';
      $('tw').innerHTML = kaf.map(k => {
        const vals = sq.map(k.f), v = vals[vals.length - 1], zw = med(vals.slice(0, -1));
        let por = '';
        if (v != null && zw != null) { const dd = v - zw; por = Math.abs(dd) < k.prog ? 'jak zwykle (' + nf(zw, k.d) + ')' : `<b class="${(k.ml ? dd < 0 : dd > 0) ? 'o' : 'w'}">${dd > 0 ? '▲' : '▼'} ${nf(Math.abs(dd), k.d)}</b> vs zwykle ${nf(zw, k.d)}`; }
        else if (v == null) por = 'brak pomiaru w ostatniej sesji';
        const ex = k.dod ? k.dod(ost) : ''; if (ex) por += (por ? ' · ' : '') + ex;
        const ok = vals.map((x, i) => [i, x]).filter(p => p[1] != null);
        let svg = '';
        if (ok.length >= 2) {
          const W = 200, H = 50, mn = Math.min(...ok.map(p => p[1])), mx = Math.max(...ok.map(p => p[1])), rg = mx - mn || 1;
          const X = i => 6 + i * (W - 12) / Math.max(1, vals.length - 1), Y = x => mx === mn ? H / 2 : 6 + (H - 12) * (1 - (x - mn) / rg);
          let dP = '', on = false; vals.forEach((x, i) => { if (x == null) { on = false; return; } dP += (on ? 'L' : 'M') + X(i).toFixed(1) + ' ' + Y(x).toFixed(1); on = true; });
          const zy = zw != null ? Y(Math.min(mx, Math.max(mn, zw))) : null;
          svg = `<svg viewBox="0 0 ${W} ${H}" preserveAspectRatio="none">${zy != null ? `<line class="md" x1="0" x2="${W}" y1="${zy.toFixed(1)}" y2="${zy.toFixed(1)}"/>` : ''}<path class="sp" d="${dP}"/></svg>`;
          svg = `<div style="position:relative;margin-top:8px;height:50px">${svg}${ok.map(p => `<i title="${esc(dmy(sq[p[0]]) + ' · ' + nf(p[1], k.d) + ' ' + k.u)}" style="position:absolute;left:calc(${(X(p[0]) / W * 100).toFixed(2)}% - ${p[0] === vals.length - 1 ? 5 : 3.5}px);top:${(Y(p[1]) - (p[0] === vals.length - 1 ? 5 : 3.5)).toFixed(1)}px;width:${p[0] === vals.length - 1 ? 10 : 7}px;height:${p[0] === vals.length - 1 ? 10 : 7}px;border-radius:50%;background:${p[0] === vals.length - 1 ? 'var(--kc,var(--acc))' : 'rgba(255,255,255,.55)'};box-shadow:0 0 0 2px rgba(11,12,16,.9)"></i>`).join('')}</div>`;
          svg += `<div class="xd"><span>${esc(dmy(sq[0]))}</span><span>${esc(dmy(ost))}</span></div>`;
        } else svg = '<div class="xd" style="margin-top:14px"><span>przebieg po co najmniej 2 sesjach</span></div>';
        return `<div class="k" style="--kc:${k.kc(v)}"><div class="l">${esc(k.l)}</div><div class="v">${v != null ? nf(v, v === 0 ? 0 : k.d) : '—'}<small>${esc(k.u)}</small></div><div class="d" title="${esc(por.replace(/<[^>]+>/g, ''))}">${por}</div>${svg}</div>`;
      }).join('');
      // rekordy meczów (≥10 min) i seria bez przycięć w walce
      const mh = (D.meczeH || []).filter(m => m.t != null && (m.min || 0) >= 10).sort((a, b) => a.t - b.t);
      const t0 = sesT(ost), t1 = t0 + (ost.min || 0) * 60000 + 60000, wOst = m => m.t >= t0 - 60000 && m.t <= t1;
      const dtm = ms => { const d = new Date(ms); return pad(d.getDate()) + '.' + pad(d.getMonth() + 1) + ' ' + hhmm(ms); };
      const rL = mh.filter(m => m.lim != null).sort((a, b) => b.lim - a.lim)[0], rT = mh.filter(m => m.lat != null && m.lat > 0).sort((a, b) => a.lat - b.lat)[0];
      const w5 = mh.filter(m => m.p50w != null && m.wmin >= 5); let bieg = 0, maks = 0; w5.forEach(m => { if (m.p50w === 0) { bieg++; maks = Math.max(maks, bieg); } else bieg = 0; });
      const rek = [
        rL ? { n: wOst(rL), l: 'Rekord ' + CEL + ' (mecz)', v: nf(rL.lim) + '%', s: 'mecz ' + dtm(rL.t) + (rL.r === 'ciezki' ? ' · ciężki' : ' · lekki') } : null,
        rT ? { n: wOst(rT), l: 'Rekord opóźnienia (mecz)', v: nf(rT.lat, 1) + ' ms', s: 'mecz ' + dtm(rT.t) } : null,
        w5.length ? { n: bieg >= 3 && bieg === maks && w5.length && wOst(w5[w5.length - 1]), l: 'Seria bez przycięć w walce', v: bieg + ' ' + plural(bieg, 'mecz', 'mecze', 'meczów'), s: 'teraz · rekord ' + maks + ' ' + plural(maks, 'mecz', 'mecze', 'meczów') + ' (mecze ≥5 min walki)' } : null
      ].filter(x => x);
      $('rek').innerHTML = rek.map(r => `<div class="r${r.n ? ' nowy' : ''}">${esc(r.l)}<b>${esc(r.v)}</b>${esc(r.s)}</div>`).join('');
    } else { $('tw').innerHTML = '<div class="empty">Tablica wyników pojawi się po pierwszej sesji ≥10 min</div>'; $('nWyn').textContent = ''; }
  } catch (e) { $('tw').innerHTML = '<div class="empty">Tablica wyników: ' + esc(e.message) + '</div>'; }

  $('kpis').innerHTML = kp.filter(k => k).map(k => `<div class="kpi" style="${k.kc ? '--kc:' + k.kc + ';' : ''}${k.vc ? '--vc:' + k.vc : ''}"><div class="l">${esc(k.l)}</div><div class="v">${esc(k.v)}${k.u ? '<small>' + esc(k.u) + '</small>' : ''}</div><div class="s" title="${esc(k.s)}">${esc(k.s)}</div></div>`).join('');

  // ---------- wykres liniowy (SVG, szerokość = rzeczywista szerokość kontenera) ----------
  const step = (r, n) => { const raw = r / n, p = Math.pow(10, Math.floor(Math.log10(raw))), m = raw / p; return (m <= 1 ? 1 : m <= 2 ? 2 : m <= 2.5 ? 2.5 : m <= 5 ? 5 : 10) * p; };
  let gid = 0;
  function chart(el, o) {
    const W = Math.max(300, el.clientWidth), H = o.h || 220, L = 46, R = 14, T = 12, B = 26, iw = W - L - R, ih = H - T - B;
    const base = o.series[0].pts;
    let x0 = Infinity, x1 = -Infinity, y0 = o.yMin != null ? o.yMin : Infinity, y1 = -Infinity;
    o.series.forEach(s => s.pts.forEach(p => { if (p[0] < x0) x0 = p[0]; if (p[0] > x1) x1 = p[0]; if (p[1] != null) { if (o.yMin == null && p[1] < y0) y0 = p[1]; if (p[1] > y1) y1 = p[1]; } }));
    if (!base.length || !isFinite(y1)) { el.innerHTML = `<div class="empty">${o.empty || 'Brak danych'}</div>`; return; }
    if (o.pad) { x0 -= o.pad; x1 += o.pad; }
    if (x1 === x0) x1 = x0 + 1;
    (o.refs || []).forEach(r => { if (r.y > y1) y1 = r.y; });
    if (o.yMax != null && y1 < o.yMax) y1 = o.yMax;
    if (y1 <= y0) y1 = y0 + 1;
    const st = step(y1 - y0, o.yTicks || 4); y0 = Math.floor(y0 / st) * st; y1 = Math.ceil((y1 + (y1 - y0) * 0.04) / st) * st; if (o.yCap != null && y1 > o.yCap) y1 = o.yCap;
    const X = x => L + (x - x0) / (x1 - x0) * iw, Y = y => T + ih - (y - y0) / (y1 - y0) * ih;
    let g = '';
    for (let v = y0; v <= y1 + 1e-9; v += st) g += `<line class="gl" x1="${L}" x2="${W - R}" y1="${Y(v).toFixed(1)}" y2="${Y(v).toFixed(1)}"/><text class="yl" x="${L - 8}" y="${(Y(v) + 4).toFixed(1)}">${nf(v, Number.isInteger(st) ? 0 : 1)}</text>`;
    (o.bands || []).forEach(b => { const sp = b[3] === 'strip'; g += `<rect x="${X(b[0]).toFixed(1)}" y="${sp ? T + ih - 7 : T}" width="${Math.max(2, X(b[1]) - X(b[0])).toFixed(1)}" height="${sp ? 7 : ih}" fill="${b[2]}"/>`; });
    (o.xt ? o.xt(x0, x1, iw) : []).forEach(t => { const xx = X(t.x); if (xx < L - 1 || xx > W - R + 1) return; g += `<line class="gl" x1="${xx.toFixed(1)}" x2="${xx.toFixed(1)}" y1="${T}" y2="${T + ih}" stroke-dasharray="2 4"/><text class="xl" x="${xx.toFixed(1)}" y="${H - 8}">${esc(t.l)}</text>`; });
    let gRef = '', yPop = null;   // v43: opisy progów nad przebiegami, bez nachodzenia na siebie
    (o.refs || []).slice().sort((a, b) => b.y - a.y).forEach(r => { let ty = Y(r.y) - 6; if (ty < T + 10) ty = Y(r.y) + 15; if (yPop != null && ty < yPop + 16) ty = Math.max(yPop + 16, Y(r.y) + 15); yPop = ty;
      g += `<line x1="${L}" x2="${W - R}" y1="${Y(r.y).toFixed(1)}" y2="${Y(r.y).toFixed(1)}" stroke="${r.c}" stroke-width="1" stroke-dasharray="6 4" opacity=".85"/>`; gRef += `<text class="rl" x="${W - R - 4}" y="${ty.toFixed(1)}" fill="${r.c.replace(/,\s*\.\d+\)/, ',1)')}">${esc(r.l)}</text>`; });
    (o.marks || []).forEach((m, k) => { const xx = X(m.x); if (xx < L - 1 || xx > W - R + 1) return; g += `<line x1="${xx.toFixed(1)}" x2="${xx.toFixed(1)}" y1="${T}" y2="${T + ih}" stroke="var(--sl)" stroke-width="1.2" stroke-dasharray="3 3" opacity=".35"/><circle cx="${xx.toFixed(1)}" cy="${T + 3}" r="4" fill="var(--sl)"><title>${esc(m.l)}</title></circle>`; });   // v21: zmiany wersji
    let defs = '';
    o.series.forEach(s => {
      const segs = []; let cur = [];
      s.pts.forEach(p => { if (p[1] == null) { if (cur.length) segs.push(cur); cur = []; } else cur.push(p); });
      if (cur.length) segs.push(cur);
      if (s.area) {
        const id = 'ga' + (++gid);
        defs += `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${s.c}" stop-opacity=".28"/><stop offset="1" stop-color="${s.c}" stop-opacity="0"/></linearGradient>`;
        segs.forEach(sg => { let d = 'M' + X(sg[0][0]).toFixed(1) + ' ' + (T + ih); sg.forEach(p => d += 'L' + X(p[0]).toFixed(1) + ' ' + Y(p[1]).toFixed(1)); d += 'L' + X(sg[sg.length - 1][0]).toFixed(1) + ' ' + (T + ih) + 'Z'; g += `<path d="${d}" fill="url(#${id})"/>`; });
      }
      segs.forEach(sg => { let d = ''; sg.forEach((p, i) => d += (i ? 'L' : 'M') + X(p[0]).toFixed(1) + ' ' + Y(p[1]).toFixed(1)); g += `<path d="${d}" fill="none" stroke="${s.c}" stroke-width="${s.w || 1.6}" stroke-linejoin="round" stroke-linecap="round"${s.dash ? ' stroke-dasharray="' + s.dash + '"' : ''}/>`; });
      if (s.dots) s.pts.forEach((p, i) => { if (p[1] != null) { const hi = o.hl && o.hl(i); g += `<circle cx="${X(p[0]).toFixed(1)}" cy="${Y(p[1]).toFixed(1)}" r="${hi ? 6 : 3.6}" fill="${hi ? 'var(--ok)' : s.c}" stroke="#14171B" stroke-width="2"/>`; } });
    });
    el.innerHTML = `<svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" role="img"><defs>${defs}</defs>${g}${gRef}<line class="hx" y1="${T}" y2="${T + ih}" style="display:none"/><rect class="ov" x="${L}" y="${T}" width="${iw}" height="${ih}" fill="transparent"/></svg><div class="tip"></div>`;
    const svg = el.querySelector('svg'), tip = el.querySelector('.tip'), hx = svg.querySelector('.hx'), ov = svg.querySelector('.ov');
    const dots = o.series.map(s => { const c = document.createElementNS(NS, 'circle'); c.setAttribute('r', 4); c.setAttribute('fill', s.c); c.setAttribute('stroke', '#0A0B0D'); c.setAttribute('stroke-width', 2); c.style.display = 'none'; c.style.pointerEvents = 'none'; svg.appendChild(c); return c; });
    ov.addEventListener('mousemove', e => {
      const r = svg.getBoundingClientRect(), xv = x0 + (e.clientX - r.left - L) / iw * (x1 - x0);
      let lo = 0, hi = base.length - 1;
      while (hi - lo > 1) { const m = (lo + hi) >> 1; if (base[m][0] < xv) lo = m; else hi = m; }
      const i = Math.abs(base[lo][0] - xv) <= Math.abs(base[hi][0] - xv) ? lo : hi, xp = base[i][0], px = X(xp);
      hx.setAttribute('x1', px); hx.setAttribute('x2', px); hx.style.display = '';
      let h = `<div class="tt">${o.tipX ? o.tipX(xp, i) : ''}</div>`;
      o.series.forEach((s, k) => {
        const p = s.pts[i], v = p ? p[1] : null;
        if (v == null) dots[k].style.display = 'none'; else { dots[k].style.display = ''; dots[k].setAttribute('cx', px); dots[k].setAttribute('cy', Y(v)); }
        h += `<div><i style="background:${s.c}"></i>${esc(s.n)}: <b>${v == null ? (s.nul || '—') : nf(v, s.dec || 0) + (s.u ? ' ' + s.u : '')}</b></div>`;
      });
      if (o.tipMore) h += o.tipMore(i);
      tip.innerHTML = h; tip.style.display = 'block';
      const tw = tip.offsetWidth; let left = px + 14; if (left + tw > W - 4) left = px - tw - 14;
      tip.style.left = Math.max(4, left) + 'px'; tip.style.top = (T + 4) + 'px';
    });
    ov.addEventListener('mouseleave', () => { tip.style.display = 'none'; hx.style.display = 'none'; dots.forEach(d => d.style.display = 'none'); });
  }
  const timeTicks = (x0, x1, iw) => {
    const span = (x1 - x0) / 6e4, cands = [5, 10, 15, 20, 30, 60, 120, 180, 240, 360];
    const maxT = Math.max(3, Math.floor(iw / 90));
    const stp = (cands.find(c => span / c <= maxT) || 720) * 6e4;
    const off = new Date(x0).getTimezoneOffset() * 6e4;
    const out = [];
    for (let t = Math.ceil((x0 - off) / stp) * stp + off; t <= x1; t += stp) out.push({ x: t, l: hhmm(t) });
    return out;
  };

  // ---------- SESJA ----------
  const serie = D.serie || {};
  const list = ses.filter(s => s.plik && serie[s.plik]).reverse();
  const sel = $('sel');
  let zakresDni = 30;   // v25: 7 / 30 / 90 dni
  const dfmt = s => { const d = pd(s.data); return pad(d.getDate()) + '.' + pad(d.getMonth() + 1) + '.' + d.getFullYear(); };
  sel.innerHTML = list.map((s, i) => `<option value="${i}">${dfmt(s)} · ${esc(s.start)}–${esc(s.koniec)} · ${dur(s.min)}${s.wynik === 'w toku' ? ' · W TOKU' : ''}${(D.tagi || {})[s.plik] ? ' · ' + esc((D.tagi || {})[s.plik]).toUpperCase() : ''}</option>`).join('') || '<option>Brak zapisanych sesji</option>';
  // Doradca po sesji – te same reguły co w trybie gry (Get-Doradca): 1–2 najważniejsze wnioski albo „w normie”
  function doradca(s) {
    const r = [];
    if (s.przerwy > 0) r.push({ w: 100, s: 'crit', t: `łącze: ${s.przerwy} ${plural(s.przerwy, 'przerwa', 'przerwy', 'przerw')} (${nf(s.przerwyS)} s) – szczegóły na wykresie pingu.` });
    else if (s.ping != null && s.ping > 45) r.push({ w: 70, s: 'warn', t: `ping średnio ${s.ping} ms – powyżej 45 ms.` });
    else if (s.skoki >= 3) r.push({ w: 50, s: 'warn', t: `${s.skoki} skoki pingu powyżej 150 ms.` });
    const naLim = s.fLimP != null && s.fLimP >= 50 && !bezFg(s);   // gra stoi na limicie FPS – wtedy ani CPU, ani karta nie ograniczają
    if (s.gFull != null && s.gFull >= 20) r.push({ w: s.fLimP >= 60 ? 28 : 80, s: s.fLimP >= 60 ? 'info' : 'warn', t: `karta na limicie ${s.gFull}% czasu${s.gT != null ? ` (śr. ${s.gT} °C, maks. ${s.gTMax} °C)` : ''}.` });
    else if (bezFg(s) && s.gU != null && s.gU < 90) r.push({ w: 55, s: 'info', t: `bez generatora klatek ogranicza procesor i silnik gry: karta średnio ${s.gU}%, prawdziwe klatki ${s.fReal} – lżejsza grafika dałaby niewiele.` });
    else if (s.gU != null && s.gU < 75 && (s.gFull || 0) < 5 && s.fLim && s.fLimP != null && s.fLimP < 50) r.push({ w: 55, s: 'info', t: `procesor ogranicza klatki: karta średnio ${s.gU}%, a gra tylko ${s.fLimP}% meczu przy limicie ${s.fLim} FPS${s.fReal != null ? ' (prawdziwe klatki ' + s.fReal + ')' : ''} – typowe dla pełnego lobby Warzone; grafika nic tu nie zmieni.` });   // v15
    else if (s.gU != null && s.gU < 75 && (s.gFull || 0) < 5 && !naLim) r.push({ w: 30, s: 'info', t: `karta ma zapas (średnio ${s.gU}%, na limicie ${s.gFull || 0}% czasu) – można podnieść jakość obrazu.` });
    { const mz = lista((D.mecze || {})[s.plik]).filter(m => m.typ === 'mecz' && m.z1 != null && m.z2 != null && m.zt >= 85 && m.z1 - m.z2 >= 80).sort((a, b) => (b.z1 - b.z2) - (a.z1 - a.z2))[0];   // v45
      if (mz) r.push({ w: 90, s: 'warn', t: `w meczu ${hhmm(mz.od)} zegar karty spadł z ${nf(mz.z1)} do ${nf(mz.z2)} MHz przy ${nf(mz.zt)} °C${mz.zl2 - mz.zl1 >= 1 ? `, opóźnienie wzrosło z ${nf(mz.zl1, 1)} do ${nf(mz.zl2, 1)} ms` : ''} – wentylatory na maksimum albo lepsze chłodzenie.` }); }
    if (s.cHot != null && s.gU != null && s.cHot >= 30 && s.gU < 85 && !naLim) r.push({ w: 60, s: 'warn', t: `procesor ogranicza klatki: rdzeń ≥90% przez ${s.cHot}% czasu, karta średnio ${s.gU}%.` });
    const bs = (s.bench || '').split(' ').filter(x => x);
    bench.filter(b => bs.indexOf(b.plik) >= 0 && b.dL != null && b.dL < -2).slice(-1).forEach(b => r.push({ w: 65, s: 'warn', t: `benchmark: 1% low ${sgn(b.dL)} względem ${b.poprz ? 'poprzedniego przy tym samym renderze' : 'wzorca'}.` }));
    // v8: klatki z meczu (przycięcia ≥50 ms, z czym się zbiegały – z serii co 5 s), limit FPS, procesor w tle
    const gH = s.p50g != null && s.graMin > 0 ? s.p50g * 60 / s.graMin : null;   // v18: przycięcia w samej grze – próg 25/h
    const pmD = przycMecze(s);   // v20: najpierw same mecze (bez menu, lobby, ekranów ładowania)
    if (pmD ? (pmD.wh != null ? pmD.wh >= 12 : (pmD.h != null && pmD.h >= 25)) : (gH != null ? gH >= 25 : (s.p50 != null && s.min > 0 && s.p50 * 60 / s.min >= 6))) {   // v36: w walce – próg 12/h
      const z = serie[s.plik]; let ok = 0, zN = 0, zG = 0, zC = 0;
      if (z && z.fh) { const pv = z.p.filter(v => v != null), pS = pv.length ? pv.reduce((a, b) => a + b, 0) / pv.length : 30;
        z.fh.forEach((h, i) => { if (!h) return; ok++; if (z.p[i] == null || z.p[i] > Math.max(100, 2 * pS)) zN++; if (z.gu && z.gu[i] >= 95) zG++; if (z.cm && z.cm[i] >= 95) zC++; }); }
      const zb = [[zN, 'ze skokami pingu – to łącze lub serwer, nie komputer'], [zG, 'z kartą na 95–100% – pomoże DLSS 33% albo niższy limit FPS'], [zC, 'z rdzeniem procesora na 95–100% – zamknij programy w tle']].sort((a, b) => b[0] - a[0])[0];
      let op = ok && zb[0] >= Math.max(1, Math.ceil(ok * 0.4)) ? 'najczęściej razem ' + zb[1] : 'bez związku z pingiem i obciążeniem – zwykle doczytywanie mapy lub shaderów';
      if (pmD && pmD.przycz && pmD.n > 0) { const pk = Object.keys(PRZR).sort((a, b) => (pmD.przycz[b] || 0) - (pmD.przycz[a] || 0))[0];   // v21: przyczyny z samych meczów
        op = (pmD.przycz[pk] || 0) >= Math.max(1, Math.ceil(pmD.n * 0.4)) ? 'najczęściej razem ' + PRZR[pk] + (pk === 'tlo' ? tloTxt(pmD.przTlo) : '') : 'bez związku z pingiem, łączem i obciążeniem – zwykle doczytywanie mapy lub shaderów'; }
      r.push({ w: 75, s: 'warn', t: pmD ? (pmD.wh != null ? `${pmD.wn} ${plural(pmD.wn, 'przycięcie', 'przycięcia', 'przycięć')} ≥50 ms w walce (${nf(pmD.wh, 1)}/h), ${op}.` : `${pmD.n} ${plural(pmD.n, 'przycięcie', 'przycięcia', 'przycięć')} ≥50 ms w meczach (${nf(pmD.h, 1)}/h), ${op}.`) : gH != null ? `${s.p50g} ${plural(s.p50g, 'przycięcie', 'przycięcia', 'przycięć')} ≥50 ms w samej grze (${nf(gH, 1)}/h), ${op}.` : `${s.p50} ${plural(s.p50, 'przycięcie', 'przycięcia', 'przycięć')} ≥50 ms w meczu (${nf(s.p50 * 60 / s.min, 1)}/h), ${op}.` });
    }
    if (s.fLim && s.fLimP != null && !bezFg(s)) {
      if (s.fLimP >= 60 && s.gFull != null && s.gFull < 10) r.push({ w: 25, s: 'info', t: `gra przez ${s.fLimP}% meczu stała na limicie ${s.fLim} FPS, karta ma zapas.` });
      else if (s.fLimP < 20 && s.gFull != null && s.gFull >= 20) r.push({ w: 35, s: 'info', t: `limit ${s.fLim} FPS osiągany tylko przez ${s.fLimP}% meczu – nie odciąża karty; zostaje DLSS 33%.` });
    }
    if (s.tlo) {
      const sys = ['System', 'Registry', 'dwm', 'csrss', 'svchost', 'audiodg', 'MsMpEng', 'explorer', 'lsass', 'services', 'wininit', 'winlogon', 'smss', 'fontdrvhost', 'Memory Compression', 'WmiPrvSE', 'SearchIndexer', 'powershell', 'conhost', 'nvcontainer', 'NVDisplay.Container', 'Lenovo Legion Toolkit', 'SteelSeriesGG', 'SteelSeriesEngine', 'SteelSeriesSonar', 'steam', 'steamwebhelper', 'claude'];
      const tl = s.tlo.split(' · ').map(x => { const m = x.match(/^(.*) ([\d,]+)%$/); return m ? { n: m[1], p: parseFloat(m[2].replace(',', '.')) } : null; }).filter(x => x && sys.indexOf(x.n) < 0 && x.n.indexOf('PresentMon') !== 0)[0];
      const cpuOgr = s.cHot != null && s.gU != null && s.cHot >= 30 && s.gU < 85 && !naLim;
      if (tl && (tl.p >= 3 || (cpuOgr && tl.p >= 1.5))) r.push({ w: cpuOgr ? 55 : 35, s: 'warn', t: `w tle najwięcej procesora brał ${tl.n} (${nf(tl.p, 1)}% całego CPU) – dopisz go do tryb_gry_programy.json.` });
    }
    if (s.tloSk) {   // v32: strażnik w trakcie gry – rada dla znanych przeszkód
      const n0 = s.tloSk.split(' · ')[0].split(' ')[0];
      const rd = { MsMpEng: 'skanowanie Microsoft Defender – Ustawienia → System: wykluczenia Defendera', MpDefenderCoreService: 'skanowanie Microsoft Defender – Ustawienia → System: wykluczenia Defendera', TiWorker: 'Windows Update – Ustawienia → System: sesja bez przeszkód', MoUsoCoreWorker: 'Windows Update – Ustawienia → System: sesja bez przeszkód', SearchIndexer: 'indeksowanie Windows – Ustawienia → System: sesja bez przeszkód', SearchProtocolHost: 'indeksowanie Windows – Ustawienia → System: sesja bez przeszkód' }[n0];
      if (rd) r.push({ w: 30, s: 'warn', t: `w trakcie gry skoki w tle: ${n0} – ${rd}.` });
    }
    // v21: zmiana wersji w ciągu 14 dni przed sesją – mecze przed i po (do końca tej sesji)
    let wInfo = null;
    { const t0 = sesT(s), t1 = t0 + (s.min || 0) * 6e4, v = wersje.filter(x => x.od <= t1 && x.od >= t0 - 14 * 864e5).slice(-1)[0];
      if (v) { const o = porownaj(v, t1), cz = [['ciezki', 'ciężkie'], ['lekki', 'lekkie']].map(q => { const x = porTxt(o, q[0]); return x ? q[1] + ' ' + x.t : null; }).filter(x => x);
        if (cz.length) wInfo = `od zmiany: ${SKN[v.sk] || v.sk} ${v.w} (${dmy(v.od)}) – 240 Hz ${cz.join(', ')}${o.lat ? ', opóźn. ' + nf(o.lat.a, 1) + ' → ' + nf(o.lat.b, 1) + ' ms' : ''}.`; } }
    if (!r.length) {
      const cz = [], pmN = przycMecze(s);
      if (s.fps != null) cz.push(`klatki ${s.fps} fps (1% low ${nf(s.fLow)}, przycięć ≥50 ms${pmN ? (pmN.wn != null ? ' w walce: ' + nf(pmN.wn) : ' w meczach: ' + nf(pmN.n)) : ': ' + nf(s.p50)})`);   // v36
      if (s.lat != null) cz.push(`opóźnienie ${nf(s.lat, 1)} ms`);
      if (s.gU != null) cz.push(`karta ${s.gU}%`);
      if (s.cT != null) cz.push(`procesor ${s.cT}% (rdzeń ${s.cM}%)`);
      if (s.ping != null) cz.push(`ping ${s.ping} ms`);
      return { s: 'ok', t: 'wszystko w normie' + (cz.length ? ': ' + cz.join(', ') : '') + '.' + (wInfo ? ' ' + wInfo.charAt(0).toUpperCase() + wInfo.slice(1) : '') };
    }
    if (wInfo) r.push({ w: 20, s: 'info', t: wInfo });
    const top = r.sort((a, b) => b.w - a.w).slice(0, 2);
    return { s: top[0].s, t: top.map((x, i) => i ? x.t.charAt(0).toUpperCase() + x.t.slice(1) : x.t).join(' ') };
  }
  let pomWszystkie = false;   // v43
  $('wiecejPom').addEventListener('click', () => { pomWszystkie = !pomWszystkie; renderSesja(); sortable($('tMecze')); });
  document.querySelectorAll('button[data-w]').forEach(b => b.addEventListener('click', () => { const kr = $(b.dataset.w).classList.toggle('krotka'); b.textContent = kr ? 'Pokaż więcej' : 'Pokaż mniej'; }));
  function renderSesja() {
    const s = list[+sel.value || 0];
    if (!s) { ['cPing', 'cTemp', 'cPow', 'cLoad', 'cFps', 'cLat'].forEach(id => $(id).innerHTML = '<div class="empty">Brak danych</div>'); $('sst').innerHTML = ''; $('rada').hidden = true; return; }
    const z = serie[s.plik], t = z.t;
    const pts = a => t.map((x, i) => [x, a ? a[i] : null]);
    const bandsFrom = (flag, test, col, kind) => { const b = []; let st = null; for (let i = 0; i < t.length; i++) { const on = flag && test(flag[i]); if (on && st == null) st = t[i]; if (!on && st != null) { b.push([st, t[i], col, kind]); st = null; } } if (st != null) b.push([st, t[t.length - 1] + 5000, col, kind]); return b; };
    const chips = [
      ['CZAS', dur(s.min)], ['GRA', s.gra || '—'], ['PING ŚR.', s.ping != null ? s.ping + ' ms' : '—', cls(s.ping, 45)], ['PING MAKS.', s.pingMax != null ? s.pingMax + ' ms' : '—', cls(s.pingMax, 150)],
      ['ANTENA', s.ant != null ? s.ant + ' ms' : '—'], ['PRZERWY', s.przerwy ? s.przerwy + ' · ' + nf(s.przerwyS) + ' s' : '0', s.przerwy ? 'w' : 'o'],
      ['GPU', s.gT != null ? s.gT + ' °C · maks. ' + s.gTMax + ' °C' : '—'], ['MOC', s.gW != null ? s.gW + ' W · maks. ' + s.gWMax + ' W' : '—'],
      ['ZEGAR', s.gMhz != null ? nf(s.gMhz) + ' MHz' : '—'], ['OBCIĄŻENIE GPU', s.gU != null ? s.gU + '% · na limicie ' + s.gFull + '%' : '—', s.gFull >= 20 ? 'w' : ''], ['LIMIT MOCY', s.limMoc != null ? s.limMoc + '% czasu' : '—']
    ];
    chips.push(['CPU', s.cT != null ? s.cT + '% · rdzeń ' + s.cM + '% · P ' + nf((s.cPr != null ? s.cPr : s.cMhz) / 1000, 1) + ' GHz' + (s.cLim != null ? (s.cLim > 0 ? ' · limit ' + s.cLim + '%' : ' · bez limitu') : '') : '—', s.cLim >= 10 ? 'w' : '']);   // v18
    if (s.fps != null) { chips.push(['KLATKI', s.fps + ' fps · 1% low ' + nf(s.fLow) + ' · 0,1% ' + nf(s.fLow01) + (s.fReal != null ? ' · prawdziwe ' + nf(s.fReal) : '')]); const pmC = przycMecze(s); if (pmC && pmC.wh != null) chips.push(['PRZYCIĘCIA W WALCE', nf(pmC.wn) + ' · ' + nf(pmC.wh, 1) + '/h · ' + dur(pmC.wmin) + ' walki' + (s.p50 != null ? ' · poza walką ' + nf(Math.max(0, s.p50 - pmC.wn)) + ' (nie liczone)' : ''), pmC.wh >= 12 ? 'w' : 'o']); else if (pmC) chips.push(['PRZYCIĘCIA W MECZACH', nf(pmC.n) + (pmC.h != null ? ' · ' + nf(pmC.h, 1) + '/h' : '') + ' · ' + dur(pmC.min) + ' gry · z lobby i killcamami ' + nf(s.p50), pmC.h != null && pmC.h >= 25 ? 'w' : 'o']); else if (s.p50g != null && s.graMin > 0) chips.push(['PRZYCIĘCIA W GRZE', nf(s.p50g) + ' · ' + nf(s.p50g * 60 / s.graMin, 1) + '/h · z lobby i killcamami ' + nf(s.p50), s.p50g * 60 / s.graMin >= 25 ? 'w' : 'o']); else chips.push(['PRZYCIĘCIA ≥50 MS', nf(s.p50) + (s.min > 0 ? ' · ' + nf(s.p50 * 60 / s.min, 1) + '/h' : ''), s.p50 * 60 / Math.max(1, s.min) >= 6 ? 'w' : 'o']); }   // v18
    if (s.lat != null) {   // v11: od odczytu pada do obrazu (Reflex); v13: porównanie z poprzednią sesją – priorytet: jak najniżej
      const ip = ses.indexOf(s), pp = ses.slice(0, ip).reverse().find(x => x.lat != null && x.min >= 10);
      const d = pp ? s.lat - pp.lat : null;
      chips.push(['OPÓŹNIENIE PC', nf(s.lat, 1) + ' ms · najgorszy 1% ' + nf(s.lat99, 1) + ' ms' + (pp ? ' · poprz. ' + nf(pp.lat, 1) : ''), d != null && d > 0.5 ? 'w' : 'o']);
    }
    if (s.fLim) chips.push(s.fLim >= CELN - 10 || bezFg(s) ? [celS(s.fLim).toUpperCase(), 'cel ' + nf(s.fLim) + (s.fLimP != null ? ' · ' + s.fLimP + '% meczu' : ''), s.fLimP != null && s.fLimP < 70 ? 'w' : 'o'] : ['LIMIT FPS', nf(s.fLim) + (s.fLimP != null ? ' · na limicie ' + s.fLimP + '% meczu' : '')]);   // v13: cel 240 Hz
    if (s.tlo) chips.push(['CPU W TLE', s.tlo]);
    if (s.tloSk) chips.push(['PRZESZKODY W TLE', s.tloSk, 'w']);   // v32: strażnik w trakcie gry
    if (s.sl) chips.push(['STARLINK', 'utrata ' + nf(s.sl.utr, 2) + '% · przerwy ' + nf(s.sl.prz) + (s.sl.zasl != null ? ' · przeszkody ' + nf(s.sl.zasl, 2) + '%' : '') + (s.sl.al ? ' · ALARM: ' + s.sl.al : ''), (s.sl.utr >= 0.5 || s.sl.al) ? 'w' : 'o']);   // v17
    if (s.cHot != null) chips.push(['RDZEŃ ≥90%', s.cHot + '% czasu', s.cHot >= 30 ? 'w' : '']);
    { const mz = lista((D.mecze || {})[s.plik]).filter(m => m.typ === 'mecz' && m.z1 != null && m.z2 != null).sort((a, b) => (b.z1 - b.z2) - (a.z1 - a.z2))[0];   // v45: zegar karty w rajdzie
      if (mz) { const zw = mz.z1 - mz.z2 >= 80 && mz.zt >= 85; chips.push(['ZEGAR KARTY W MECZU', nf(mz.z1) + ' → ' + nf(mz.z2) + ' MHz' + (zw ? ' · zwalnia z gorąca' : ' · stabilny'), zw ? 'w' : '']); } }
    if (s.limTemp) chips.push(['LIMIT TEMP.', s.limTemp + '% czasu', 'w']);
    if (s.wynik && s.wynik !== 'ok') chips.push(['WYNIK', s.wynik, s.wynik === 'przerwana' ? 'w' : '']);
    // v43: 4 główne liczby, 6 pomiarów, reszta po kliknięciu (ostrzeżenia, których nie ma wyżej, zawsze widoczne)
    const pmG = przycMecze(s), wh = pmG && pmG.wh != null ? pmG : null, CELT = celS(s.fLim);
    $('sgl').innerHTML = [
      ['Przycięcia w walce', wh ? nf(wh.wn) : '—', '', wh ? 'w ' + dur(wh.wmin) + ' walki' : 'brak pomiaru', wh && wh.wh >= 12],
      [s.fLim && s.fLim < CELN - 10 && !bezFg(s) ? 'Czas na limicie klatek' : 'Czas na ' + CELT, s.fLimP != null ? nf(s.fLimP) : '—', '%', s.fReal != null ? 'prawdziwe klatki ' + nf(s.fReal) + '/s' : '', s.fLimP != null && s.fLimP < 40],
      ['Opóźnienie PC', s.lat != null ? nf(s.lat, 1) : '—', 'ms', s.lat99 != null ? 'najgorszy 1% ' + nf(s.lat99, 1) + ' ms' : '', false],
      ['Karta graficzna', s.gT != null ? nf(s.gT) : '—', '°C', s.gTMax != null ? 'maks. ' + nf(s.gTMax) + ' °C' : '', s.gTMax >= 90]
    ].map(k => `<div><div class="l">${esc(k[0])}</div><div class="v${k[4] ? ' w' : ''}">${esc(k[1])}${k[2] ? '<small>' + k[2] + '</small>' : ''}</div><div class="s">${esc(k[3])}</div></div>`).join('');
    const glowne = ['CZAS', 'PING ŚR.', 'PING MAKS.', 'KLATKI', 'MOC', 'OBCIĄŻENIE GPU'], ukryte = chips.filter(c => glowne.indexOf(c[0]) < 0);
    const widok = pomWszystkie ? chips : glowne.map(g => chips.find(c => c[0] === g)).filter(c => c).concat(ukryte.filter(c => c[2] === 'w' && ['PRZERWY', 'STARLINK', 'LIMIT TEMP.', 'ZEGAR KARTY W MECZU', 'WYNIK'].indexOf(c[0]) >= 0));
    $('sst').innerHTML = widok.map(c => `<div class="p"><span>${c[0]}</span><b class="${c[2] === 'w' ? 'w' : ''}">${esc(c[1])}</b></div>`).join('');
    $('wiecejPom').textContent = pomWszystkie ? 'Pokaż mniej' : 'Pokaż wszystkie pomiary';
    const dr = (s.gT != null || s.ping != null) ? doradca(s) : null, rEl = $('rada');
    if (dr) { rEl.className = 'rada ' + dr.s; rEl.innerHTML = `<b>DORADCA</b><span>${esc(dr.t.charAt(0).toUpperCase() + dr.t.slice(1))}</span>`; rEl.hidden = false; } else rEl.hidden = true;
    const tip = x => hhmm(x);
    chart($('cPing'), { h: 230, yMin: 0, yMax: 60, xt: timeTicks, tipX: tip, bands: bandsFrom(z.o, v => v === 1, 'rgba(255,59,48,.38)').concat(z.sl ? bandsFrom(z.sl, v => v > 0, 'rgba(255,138,61,.9)', 'strip') : []),
      refs: [{ y: 45, c: 'rgba(255,196,0,.55)', l: 'PRÓG 45 MS' }],
      tipMore: i => z.sl && z.sl[i] ? `<div class="d">Starlink – utrata pakietów: <b>${nf(z.sl[i], 1)}%</b></div>` : '',   // v17
      series: [{ n: 'Internet', c: 'var(--ping)', pts: pts(z.p), area: true, u: 'ms', nul: 'BRAK' }, { n: 'Antena', c: 'var(--ant)', pts: pts(z.a), w: 1.2, u: 'ms' }] });
    const noGpu = 'Brak danych GPU dla tej sesji – zapis temperatury i mocy działa od 6.11.2026';
    const hasG = z.gt && z.gt.some(v => v != null);
    chart($('cTemp'), { h: 200, yMin: 30, xt: timeTicks, tipX: tip, empty: noGpu, refs: hasG ? [{ y: 87, c: 'rgba(255,59,48,.75)', l: 'LIMIT 87 °C' }] : [],
      series: [{ n: 'Temperatura', c: 'var(--temp)', pts: hasG ? pts(z.gt) : [], u: '°C', dec: 0 }] });
    chart($('cPow'), { h: 200, yMin: 0, xt: timeTicks, tipX: tip, empty: noGpu, bands: hasG ? bandsFrom(z.lim, v => v & 1, 'rgba(255,196,0,.85)', 'strip') : [],
      refs: hasG ? [{ y: 175, c: 'rgba(79,195,247,.75)', l: 'MAKS. 175 W' }] : [],
      tipMore: i => z.gc && z.gc[i] != null ? `<div class="d">Zegar: <b>${nf(z.gc[i])} MHz</b>${z.lim && z.lim[i] & 1 ? ' · limit mocy' : ''}${z.lim && z.lim[i] & 2 ? ' · limit temp.' : ''}</div>` : '',
      series: [{ n: 'Moc', c: 'var(--pow)', pts: hasG ? pts(z.gw) : [], area: true, u: 'W' }] });
    const hasC = z.cm && z.cm.some(v => v != null);
    chart($('cLoad'), { h: 210, yMin: 0, yMax: 100, yCap: 100, xt: timeTicks, tipX: tip, empty: hasG ? 'Brak danych CPU dla tej sesji – zapis obciążenia procesora działa od 7.11.2026' : noGpu,
      refs: hasG ? [{ y: 95, c: 'rgba(79,195,247,.7)', l: 'GPU NA LIMICIE ≥95%' }] : [],
      series: hasG ? [{ n: 'GPU', c: 'var(--gpuu)', pts: pts(z.gu), u: '%' }].concat(hasC ? [{ n: 'CPU rdzeń maks.', c: 'var(--cpum)', pts: pts(z.cm), u: '%' }, { n: 'CPU całość', c: 'var(--cput)', pts: pts(z.ct), u: '%', w: 1.2 }] : []) : [{ n: 'GPU', c: 'var(--gpuu)', pts: [], u: '%' }] });
    const hasF = z.fp && z.fp.some(v => v != null);
    // v38: faza gry w każdym punkcie – 1 walka (generator bez przerwy ≥60 s w meczu), 2 mapa / menu (mecz bez generatora), 0 poza meczem
    const mmF = lista((D.mecze || {})[s.plik]).filter(m => m.typ === 'mecz');
    const faza = hasF && mmF.length ? t.map((x, i) => { if (!mmF.some(m => x >= m.od && x <= m.do)) return 0; const f = z.fp[i], r = z.rf ? z.rf[i] : null; if (bezFg(s)) return f != null ? 1 : 2; return f != null && r != null && r > 0 && f >= 1.8 * r ? 1 : 2; }) : null;
    if (faza) { let a0 = 0; for (let i = 0; i <= faza.length; i++) { if (i === faza.length || faza[i] !== 1) { if (a0 < i && t[i - 1] - t[a0] < 60000) for (let j = a0; j < i; j++) faza[j] = 2; a0 = i + 1; } } }
    chart($('cFps'), { h: 210, yMin: 0, xt: timeTicks, tipX: tip, empty: 'Brak pomiaru klatek dla tej sesji – działa od 7.11.2026 (PresentMon; konto w grupie „Performance Log Users”)',
      bands: hasF ? (faza ? bandsFrom(faza, v => v === 1, 'rgba(46,230,107,.10)').concat(bandsFrom(faza, v => v === 2, 'rgba(255,196,0,.13)')) : []).concat(bandsFrom(z.fh, v => v > 0, 'rgba(255,59,48,.85)', 'strip')) : [],   // v38: fazy gry
      refs: hasF && s.fLim ? [{ y: s.fLim, c: 'rgba(46,230,107,.55)', l: (s.fLim >= CELN - 10 || bezFg(s) ? 'CEL ' : 'LIMIT ') + s.fLim + ' FPS' }] : [],
      tipMore: i => (faza && faza[i] ? `<div class="d">${faza[i] === 1 ? 'W walce' : 'Mapa, menu (poza walką)'}</div>` : '') + (z.fh && z.fh[i] ? `<div class="d">Przycięcia ≥50 ms: <b>${z.fh[i]}</b></div>` : ''),   // v38: faza
      series: hasF ? [{ n: 'FPS', c: 'var(--fps)', pts: pts(z.fp), area: true, u: 'fps' }, { n: '1% low', c: 'var(--fpsl)', pts: pts(z.fl), u: 'fps', w: 1.2 }].concat(z.rf && z.rf.some(v => v != null) ? [{ n: 'Prawdziwe', c: 'var(--real)', pts: pts(z.rf), u: 'fps', w: 1.2 }] : []) : [{ n: 'FPS', c: 'var(--fps)', pts: [], u: 'fps' }] });
    // v13: opóźnienie PC (Reflex) co 5 s – priorytet: jak najniżej
    const hasL = z.lt && z.lt.some(v => v != null);
    const yL = Math.max(40, Math.ceil(((s.lat99 || 30) * 1.6) / 10) * 10);   // skoki w menu / ładowaniu ucięte – skala pod mecz
    chart($('cLat'), { h: 170, yMin: 0, yMax: yL, yCap: yL, xt: timeTicks, tipX: tip, empty: 'Brak pomiaru opóźnienia dla tej sesji – działa od 7.11.2026 (znaczniki Reflex z gry)',
      refs: hasL && s.lat != null ? [{ y: s.lat, c: 'rgba(255,111,181,.55)', l: 'ŚREDNIO ' + nf(s.lat, 1) + ' MS' }] : [],
      series: [{ n: 'Opóźnienie', c: 'var(--lat)', pts: hasL ? pts(z.lt) : [], area: true, u: 'ms' }] });
    // v17: mecze w sesji
    const mm = lista((D.mecze || {})[s.plik]), nI = mm.filter(m => m.typ === 'mecz' && m.inst).length, nM = mm.filter(m => m.typ === 'mecz').length - nI, nL = mm.length - nM - nI;   // v47: zmiany instancji (DMZ) osobno
    let nrL = 0; const nrW = m => m.typ === 'mecz' && !m.inst ? ++nrL : '<span class="d">–</span>';
    $('nMecze').textContent = mm.length ? nM + ' ' + plural(nM, 'mecz', 'mecze', 'meczów') + (nI ? ' · ' + nI + ' ' + plural(nI, 'zmiana instancji', 'zmiany instancji', 'zmian instancji') : '') + (nL ? ' · ' + nL + ' ' + plural(nL, 'odcinek lobby', 'odcinki lobby', 'odcinków lobby') : '') : '';
    $('tMecze').innerHTML = mm.length ? '<thead><tr><th class="l">#</th><th class="l">GODZINY</th><th>CZAS</th><th class="l">TYP</th><th>FPS</th><th>PRAWDZIWE</th><th>' + celS(s.fLim).toUpperCase() + '</th><th>OPÓŹN.</th><th>PRZYCIĘCIA ≥50 MS · ZBIEŻNE Z</th><th>GPU MAKS.</th><th>OBC. GPU</th><th>PING ŚR. / MAKS.</th><th>STARLINK UTRATA</th></tr></thead><tbody>' +
      mm.map(m => `<tr class="${m.typ === 'mecz' && !m.inst ? '' : 'd'}" data-nr="${m.nr != null ? m.nr : ''}"><td class="l">${nrW(m)}</td><td class="l">${hhmm(m.od)}–${hhmm(m.do)}</td><td>${dur(m.min)}</td><td class="l ${m.typ === 'mecz' ? '' : 'd'}">${m.inst ? 'zmiana instancji' : m.typ === 'mecz' ? (m.gu95 != null ? (m.gu95 >= 30 ? 'mecz · ciężki' : 'mecz · lekki') : 'mecz') : 'lobby / oglądanie'}</td><td>${nf(m.fps)}</td><td>${nf(m.real)}</td><td class="${m.typ === 'mecz' && m.lim != null && m.lim < 40 ? 'w' : ''}">${m.lim != null ? m.lim + '%' : '—'}</td><td>${m.lat != null ? nf(m.lat, 1) + ' ms' : '—'}</td><td class="${przycWiersz(m).w ? 'w' : ''}">${przycWiersz(m).t}${m.przycz && m.p50g ? '<div class="d" style="font-size:11px;margin-top:2px">' + esc(przyczTxt(m.przycz, m.przTlo)) + '</div>' : ''}</td><td class="${m.gtMax >= 87 ? 'w' : ''}">${m.gtMax != null ? nf(m.gtMax) + ' °C' : '—'}</td><td>${m.gu != null ? nf(m.gu) + '%' : '—'}</td><td class="${cls(m.pingMax, 150)}">${m.ping != null ? nf(m.ping) + ' / ' + nf(m.pingMax) + ' ms' : '—'}</td><td class="${m.slU >= 0.5 ? 'w' : ''}">${m.slU != null ? nf(m.slU, 2) + '%' + (m.slS ? ' · ' + m.slS + ' s' : '') : '<span class="d">—</span>'}</td></tr>`).join('') + '</tbody>'
      : '<tbody><tr><td class="l d">Brak podziału na mecze dla tej sesji (za mało pomiarów klatek).</td></tr></tbody>';
  }
  sel.addEventListener('change', renderSesja);

  // ---------- 30 DNI ----------
  function renderDni() {
    const days = [];
    for (let i = zakresDni - 1; i >= 0; i--) { const d = new Date(today.getTime() - i * 864e5); days.push({ d, key: d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate()), h: 0, n: 0, pw: 0, pm: 0 }); }
    const idx = {}; days.forEach(x => idx[x.key] = x);
    ses.forEach(s => { const x = idx[s.data]; if (!x) return; x.h += (s.min || 0) / 60; x.n++; if (s.ping != null && s.min) { x.pw += s.ping * s.min; x.pm += s.min; } });
    const sZ = ses.filter(s => inLast(s, zakresDni)), minZ = sum(sZ, s => s.min), przZ = sum(sZ, s => s.przerwy);   // v25: zakres 7 / 30 / 90 dni
    $('h30').textContent = 'OSTATNIE ' + zakresDni + ' DNI';
    $('n30').textContent = sZ.length + ' ' + plural(sZ.length, 'sesja', 'sesje', 'sesji') + ' · ' + nf(minZ / 60, 1) + ' h gry · przerwy łącza: ' + przZ;
    const el = $('cDays'), W = Math.max(300, el.clientWidth), H = 190, L = 46, R = 14, T = 12, B = 26, iw = W - L - R, ih = H - T - B;
    const hMax = Math.max(1, ...days.map(x => x.h)), hs = step(hMax, 4), hTop = Math.ceil(hMax * 1.08 / hs) * hs;
    const bw = iw / days.length, Y = v => T + ih - v / hTop * ih;
    let g = '';
    for (let v = 0; v <= hTop + 1e-9; v += hs) g += `<line class="gl" x1="${L}" x2="${W - R}" y1="${Y(v).toFixed(1)}" y2="${Y(v).toFixed(1)}"/><text class="yl" x="${L - 8}" y="${(Y(v) + 4).toFixed(1)}">${nf(v, Number.isInteger(hs) ? 0 : 1)}</text>`;
    days.forEach((x, i) => {
      const cx = L + i * bw, h = x.h;
      if (h > 0) g += `<rect x="${(cx + bw * 0.18).toFixed(1)}" y="${Y(h).toFixed(1)}" width="${(bw * 0.64).toFixed(1)}" height="${(T + ih - Y(h)).toFixed(1)}" rx="2" fill="var(--acc)" opacity="${i === days.length - 1 ? 1 : .82}"/>`;
      if (i % Math.ceil(days.length / Math.max(4, Math.floor(iw / 70))) === 0) g += `<text class="xl" x="${(cx + bw / 2).toFixed(1)}" y="${H - 8}">${pad(x.d.getDate())}.${pad(x.d.getMonth() + 1)}</text>`;
    });
    const zmD = {};   // v21: zmiany wersji w tych 30 dniach – znacznik na dniu zmiany
    wersje.forEach(v => { const d = new Date(v.od), key = d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate()); if (idx[key]) (zmD[key] = zmD[key] || []).push(v); });
    days.forEach((x, i) => { const zz = zmD[x.key]; if (!zz) return; const cx = L + i * bw + bw / 2;
      g += `<circle cx="${cx.toFixed(1)}" cy="${T + 3}" r="4" fill="var(--sl)"/>`; });   // v43: opis zmiany w dymku
    el.innerHTML = `<svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${g}<rect class="ov" x="${L}" y="${T}" width="${iw}" height="${ih}" fill="transparent"/></svg><div class="tip"></div>`;
    const svg = el.querySelector('svg'), tip = el.querySelector('.tip');
    svg.querySelector('.ov').addEventListener('mousemove', e => {
      const r = svg.getBoundingClientRect(), i = Math.min(days.length - 1, Math.max(0, Math.floor((e.clientX - r.left - L) / bw))), x = days[i];
      tip.innerHTML = `<div class="tt">${pad(x.d.getDate())}.${pad(x.d.getMonth() + 1)}.${x.d.getFullYear()}</div><div><i style="background:var(--acc)"></i>Czas gry: <b>${dur(x.h * 60)}</b></div><div><i style="background:var(--low)"></i>Ping śr.: <b>${x.pm ? nf(x.pw / x.pm) + ' ms' : '—'}</b></div><div class="d">Sesje: <b>${x.n}</b></div>` + (zmD[x.key] || []).map(v => `<div><i style="background:var(--sl)"></i>${esc(SKN[v.sk] || v.sk)}: <b>${esc(v.w)}</b> <span class="d">(było ${esc(v.p)})</span></div>`).join('');
      tip.style.display = 'block'; const px = L + i * bw + bw / 2, tw = tip.offsetWidth; let left = px + 12; if (left + tw > W - 4) left = px - tw - 12; tip.style.left = Math.max(4, left) + 'px'; tip.style.top = (T + 4) + 'px';
    });
    svg.querySelector('.ov').addEventListener('mouseleave', () => tip.style.display = 'none');
    chart($('cDaysP'), { h: 130, yMin: 0, yMax: 40, yTicks: 2, pad: 432e5, xt: (x0, x1, iw2) => { const kr = Math.ceil(days.length / Math.max(4, Math.floor(iw2 / 70))); return days.filter((x, i) => i % kr === 0).map(x => ({ x: x.d.getTime(), l: pad(x.d.getDate()) + '.' + pad(x.d.getMonth() + 1) })); },   // v43: osobna skala
      tipX: x => { const d = new Date(x); return pad(d.getDate()) + '.' + pad(d.getMonth() + 1); }, series: [{ n: 'Ping śr.', c: 'var(--low)', pts: days.map(x => [x.d.getTime(), x.pm ? x.pw / x.pm : null]), dots: true, u: 'ms' }] });

    const rows = ses.slice().reverse().filter(s => inLast(s, zakresDni)).slice(0, 150);   // v25: wiersze z wybranego zakresu
    const tagS = new Map();   // v21: pierwsza sesja po zmianie wersji
    wersje.forEach(v => { const s = ses.find(x => sesT(x) >= v.od); if (s) { if (!tagS.has(s)) tagS.set(s, []); tagS.get(s).push(v); } });
    $('tSes').innerHTML = '<thead><tr><th class="l">DATA</th><th class="l">GODZINY</th><th>CZAS</th><th class="l">GRA</th><th>PING ŚR.</th><th>PING MAKS.</th><th>PRZERWY</th><th>GPU ŚR. / MAKS.</th><th>MOC ŚR.</th><th>OBC. GPU</th><th>CPU / RDZEŃ</th><th>LIMIT MOCY</th><th class="l">WYNIK</th></tr></thead><tbody>' +
      rows.map(s => `<tr class="${list.indexOf(s) >= 0 ? 'klik' : ''}" data-i="${list.indexOf(s)}" title="${list.indexOf(s) >= 0 ? 'Kliknij – pokaż tę sesję na górze' : 'Brak przebiegu dla tej sesji (tylko 12 ostatnich)'}"><td class="l">${dfmt(s)}${(tagS.get(s) || []).map(v => `<span class="tag" title="${esc((SKN[v.sk] || v.sk) + ': ' + v.p + ' → ' + v.w + (v.opis ? ' · ' + v.opis : ''))}">${esc(SKK[v.sk] || v.sk)} ${esc(v.sk === 'grafika' ? '' : v.w)}</span>`).join('')}</td><td class="l">${esc(s.start)}–${esc(s.koniec)}</td><td>${dur(s.min)}</td><td class="l d">${esc(s.gra || '—')}</td><td class="${cls(s.ping, 45)}">${s.ping != null ? s.ping + ' ms' : '—'}</td><td class="${cls(s.pingMax, 150)}">${s.pingMax != null ? s.pingMax + ' ms' : '—'}</td><td class="${s.przerwy ? 'w' : 'o'}">${s.przerwy != null ? s.przerwy : '—'}</td><td>${s.gT != null ? s.gT + ' / ' + s.gTMax + ' °C' : '<span class="d">—</span>'}</td><td>${s.gW != null ? s.gW + ' W' : '<span class="d">—</span>'}</td><td class="${s.gFull >= 20 ? 'w' : ''}">${s.gU != null ? s.gU + '%' + (s.gFull ? ' · ' + s.gFull + '% na limicie' : '') : '<span class="d">—</span>'}</td><td>${s.cT != null ? s.cT + '% / ' + s.cM + '%' : '<span class="d">—</span>'}</td><td>${s.limMoc != null ? s.limMoc + '%' : '<span class="d">—</span>'}</td><td class="l ${s.wynik === 'przerwana' ? 'w' : 'd'}">${esc(s.wynik === 'ok' ? 'zakończona' : s.wynik === 'reczny' ? 'ręcznie' : s.wynik || '—')}${s.wynik === 'w toku' ? '<span class="tag live">LIVE</span>' : ''}</td></tr>`).join('') + '</tbody>';
  }

  // ---------- BENCHMARKI ----------
  function renderBench() {
    const bfmt = s => { const m = /(\d{4})-(\d{2})-(\d{2}) (\d{2}:\d{2})/.exec(s || ''); return m ? m[3] + '.' + m[2] + ' ' + m[4] : s || ''; };
    $('nRef').innerHTML = ref ? 'WZORZEC: <b class="bh">' + esc(bfmt(ref.data)) + '</b> · ' + (ref.fg ? nf(ref.fg) + ' / ' : '') + nf(ref.fps) + ' FPS · 1% LOW ' + nf(ref.low1) + ' · ' + esc(ref.mapa || '') : 'brak wzorca';
    const last = bench.slice(-14);
    chart($('cBench'), { h: 220, pad: 0.4, xt: (a, b2, iw) => last.map((b, i) => ({ x: i, l: iw / Math.max(1, last.length) > 80 ? bfmt(b.data) : bfmt(b.data).slice(0, 5) })), tipX: (x, i) => esc(bfmt(last[i].data)) + ' · ' + esc(last[i].mapa || ''),
      hl: i => last[i].wzorzec, empty: 'Brak benchmarków',
      marks: wersje.map(v => { const bt = b => { const m = /(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2})/.exec(b.data || ''); return m ? new Date(+m[1], m[2] - 1, +m[3], +m[4], +m[5]).getTime() : null; };
        const i = last.findIndex(b => bt(b) != null && bt(b) >= v.od); return i > 0 ? { x: i - 0.5, l: SKK[v.sk] || v.sk } : null; }).filter(x => x),   // v21
      tipMore: i => { const b = last[i]; return `<div class="d">FG: <b>${b.fg ? nf(b.fg) + ' fps' : '—'}</b> · opóźnienie <b>${b.lat != null ? b.lat + ' ms' : '—'}</b></div><div class="d">Render: <b>${esc(b.render || '—')}</b> · limit <b>${esc(b.limit || '—')}</b></div>` + (b.dL != null && !b.wzorzec ? `<div>${b.poprz ? 'vs poprzedni (ten sam render)' : 'vs wzorzec'}: <b class="${b.dL < -2 ? 'w' : 'o'}">${sgn(b.dL)}</b> (1% low)</div>` : ''); },
      series: [{ n: 'Średnio', c: 'var(--acc)', pts: last.map((b, i) => [i, b.fps]), dots: true, u: 'fps' }, { n: '1% low', c: 'var(--low)', pts: last.map((b, i) => [i, b.low1]), dots: true, u: 'fps' }] });
    const rows = bench.slice().reverse();
    const dc = v => v == null ? '<span class="d">—</span>' : `<span class="${v < -2 ? 'w' : v > 2 ? 'o' : ''}">${sgn(v)}</span>`;
    $('tBench').innerHTML = '<thead><tr><th class="l">DATA</th><th class="l">MAPA</th><th class="l">RENDER</th><th>LIMIT</th><th>FG ŚR.</th><th>ŚREDNIO</th><th>1% LOW</th><th>CPU</th><th>GPU</th><th>OPÓŹN.</th><th>GPU °C</th><th>Δ ŚR.</th><th>Δ 1% LOW</th></tr></thead><tbody>' +
      rows.map(b => `<tr class="${b.wzorzec ? 'ref' : ''}"><td class="l">${esc(bfmt(b.data))}${b.wzorzec ? '<span class="tag">WZORZEC</span>' : ''}</td><td class="l d">${esc(b.mapa || '—')}</td><td class="l d">${esc(b.render || '—')}</td><td class="d">${esc((b.limit || '—').replace(' FPS', ''))}</td><td>${b.fg ? nf(b.fg) : '<span class="d">—</span>'}</td><td>${nf(b.fps)}</td><td>${nf(b.low1)}</td><td class="d">${nf(b.cpu)}</td><td class="d">${nf(b.gpu)}</td><td>${b.lat != null ? b.lat + ' ms' : '—'}</td><td>${b.gT != null ? b.gT + ' / ' + b.gTMax : '—'}</td><td>${b.wzorzec ? '<span class="d">—</span>' : b.inna ? '<span class="d">inna mapa</span>' : dc(b.dF)}</td><td>${b.wzorzec ? '<span class="d">—</span>' : b.inna ? '<span class="d">inna mapa</span>' : dc(b.dL)}</td></tr>`).join('') + '</tbody>';
  }

  // ---------- TYGODNIE (v23) ----------
  const bT = b => { const m = /(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2})/.exec(b.data || ''); return m ? new Date(+m[1], m[2] - 1, +m[3], +m[4], +m[5]).getTime() : null; };
  const tydzien = od => {   // od = poniedziałek 00:00 (ms); jak podsumowanie tygodnia w powiadomieniu
    const doT = od + 7 * 864e5;
    const s = ses.filter(x => { const t = sesT(x); return t >= od && t < doT && (x.min || 0) >= 10; });
    const m = meczeW.filter(x => x.t >= od && x.t < doT);
    const sr = (l, p) => { let a = 0, w = 0; l.forEach(x => { if (x[p] != null) { const q = x.min || 1; a += x[p] * q; w += q; } }); return w ? a / w : null; };
    let wP = 0, wM = 0; m.forEach(x => { if (x.p50w != null && x.wmin > 0) { wP += x.p50w * x.wmin / 60; wM += x.wmin; } });   // v37: przycięcia w walce (bez mapy, menu i ładowania)
    const mL = m.filter(x => x.r === 'lekki'), mC = m.filter(x => x.r === 'ciezki');
    const s20 = s.filter(x => (x.min || 0) >= 20);   // v39: karta – sesje ≥20 min
    return { od, n: s.length, h: sum(s, x => x.min) / 60, lat: sr(s, 'lat'), ping: sr(s, 'ping'), prz: wM >= 10 ? wP * 60 / wM : null,
      lekkie: sr(mL, 'lim'), ciezkie: sr(mC, 'lim'), nM: mL.length + mC.length, gT: sr(s20, 'gT'), lm: sr(s20, 'limMoc') };
  };
  function renderTygodnie() {
    const pon = new Date(today); pon.setDate(pon.getDate() - ((pon.getDay() + 6) % 7));
    const tyg = []; for (let i = 8; i >= 0; i--) { const d = new Date(pon); d.setDate(d.getDate() - i * 7); tyg.push(tydzien(d.getTime())); }   // 9 – pierwszy tylko do porównania
    const pok = tyg.slice(1), dm = ms => { const d = new Date(ms); return pad(d.getDate()) + '.' + pad(d.getMonth() + 1); };
    const zakres = w => dm(w.od) + '–' + dm(w.od + 6 * 864e5);
    const gr = pok.filter(w => w.n);
    $('nTyg').textContent = gr.length ? 'tygodnie od poniedziałku · ' + nf(sum(gr, w => w.h), 1) + ' h gry w ' + gr.length + ' ' + plural(gr.length, 'tygodniu', 'tygodniach', 'tygodniach') + ' · zmiana względem poprzedniego tygodnia' : '';
    // wykres: słupki godzin + linie 240 Hz
    const el = $('cTyg'), W = Math.max(300, el.clientWidth), H = 190, L = 46, R = 14, T = 12, B = 26, iw = W - L - R, ih = H - T - B;
    if (!gr.length) { el.innerHTML = '<div class="empty">Brak sesji w ostatnich 8 tygodniach</div>'; }
    else {
      const hMax = Math.max(1, ...pok.map(w => w.h)), hs = step(hMax, 4), hTop = Math.ceil(hMax * 1.08 / hs) * hs, bw = iw / pok.length;
      const Y = v => T + ih - v / hTop * ih;
      let g = '';
      for (let v = 0; v <= hTop + 1e-9; v += hs) g += `<line class="gl" x1="${L}" x2="${W - R}" y1="${Y(v).toFixed(1)}" y2="${Y(v).toFixed(1)}"/><text class="yl" x="${L - 8}" y="${(Y(v) + 4).toFixed(1)}">${nf(v, Number.isInteger(hs) ? 0 : 1)}</text>`;
      pok.forEach((w, i) => { const cx = L + i * bw;
        if (w.h > 0) g += `<rect x="${(cx + bw * 0.22).toFixed(1)}" y="${Y(w.h).toFixed(1)}" width="${(bw * 0.56).toFixed(1)}" height="${(T + ih - Y(w.h)).toFixed(1)}" rx="2" fill="var(--acc)" opacity="${i === pok.length - 1 ? 1 : .8}"/>`;
        g += `<text class="xl" x="${(cx + bw / 2).toFixed(1)}" y="${H - 8}">${dm(w.od)}</text>`; });
      chart($('cTygP'), { h: 160, yMin: 0, yMax: 100, yCap: 100, pad: 3024e5, xt: () => pok.map(w => ({ x: w.od, l: dm(w.od) })), tipX: (x, i) => zakres(pok[i]),   // v43: osobna skala
        series: [{ n: 'Lekkie', c: 'var(--ok)', pts: pok.map(w => [w.od, w.lekkie]), dots: true, u: '%' }, { n: 'Ciężkie', c: 'var(--low)', pts: pok.map(w => [w.od, w.ciezkie]), dots: true, u: '%' }] });
      el.innerHTML = `<svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${g}<rect class="ov" x="${L}" y="${T}" width="${iw}" height="${ih}" fill="transparent"/></svg><div class="tip"></div>`;
      const svg = el.querySelector('svg'), tip = el.querySelector('.tip');
      svg.querySelector('.ov').addEventListener('mousemove', e => {
        const r = svg.getBoundingClientRect(), i = Math.min(pok.length - 1, Math.max(0, Math.floor((e.clientX - r.left - L) / bw))), w = pok[i];
        tip.innerHTML = `<div class="tt">${zakres(w)}</div><div><i style="background:var(--acc)"></i>Czas gry: <b>${dur(w.h * 60)}</b></div><div><i style="background:var(--ok)"></i>Lekkie · 240 Hz: <b>${w.lekkie != null ? nf(w.lekkie) + '%' : '—'}</b></div><div><i style="background:var(--low)"></i>Ciężkie · 240 Hz: <b>${w.ciezkie != null ? nf(w.ciezkie) + '%' : '—'}</b></div><div class="d">Sesje: <b>${w.n}</b> · mecze: <b>${w.nM}</b></div>`;
        tip.style.display = 'block'; const px = L + i * bw + bw / 2, tw = tip.offsetWidth; let left = px + 12; if (left + tw > W - 4) left = px - tw - 12; tip.style.left = Math.max(4, left) + 'px'; tip.style.top = (T + 4) + 'px';
      });
      svg.querySelector('.ov').addEventListener('mouseleave', () => tip.style.display = 'none');
    }
    // tabela: najnowszy na górze; strzałka = zmiana względem poprzedniego tygodnia (dla opóźnienia, przycięć i pingu mniej = lepiej)
    const zm = (a, b, thr, mniejLepiej) => { if (a == null || b == null) return ''; const d = a - b; if (Math.abs(d) < thr) return '<span class="wk d">=</span>';
      const dobrze = mniejLepiej ? d < 0 : d > 0; return `<span class="wk ${dobrze ? 'o' : 'w'}">${d > 0 ? '▲' : '▼'}</span>`; };
    const rows = []; for (let i = tyg.length - 1; i >= 1; i--) rows.push([tyg[i], tyg[i - 1], i === tyg.length - 1]);
    $('tTyg').innerHTML = '<thead><tr><th class="l">TYDZIEŃ</th><th>SESJE</th><th>CZAS GRY</th><th>MECZE</th><th>LEKKIE · 240 HZ</th><th>CIĘŻKIE · 240 HZ</th><th>OPÓŹNIENIE</th><th>PRZYCIĘCIA W WALCE</th><th>KARTA</th><th>PING ŚR.</th></tr></thead><tbody>' +
      rows.map(([w, p, biez]) => w.n ? `<tr><td class="l">${zakres(w)}${biez ? '<span class="tag now">W TOKU</span>' : ''}</td><td>${w.n}</td><td>${dur(w.h * 60)}${p.n ? zm(w.h, p.h, 0.5, false).replace(/ (o|w)"/, ' d"') : ''}</td><td>${w.nM || '<span class="d">—</span>'}</td>` +
        `<td>${w.lekkie != null ? nf(w.lekkie) + '%' + zm(w.lekkie, p.lekkie, 2, false) : '<span class="d">—</span>'}</td><td>${w.ciezkie != null ? nf(w.ciezkie) + '%' + zm(w.ciezkie, p.ciezkie, 2, false) : '<span class="d">—</span>'}</td>` +
        `<td>${w.lat != null ? nf(w.lat, 1) + ' ms' + zm(w.lat, p.lat, 0.3, true) : '<span class="d">—</span>'}</td><td>${w.prz != null ? nf(w.prz, 1) + '/h' + zm(w.prz, p.prz, 1, true) : '<span class="d">—</span>'}</td>` +
        `<td>${w.gT != null ? nf(w.gT) + ' °C' + (w.lm != null ? ' <span class="d">· ' + nf(w.lm) + '%</span>' : '') + zm(w.gT, p.gT, 1, true) : '<span class="d">—</span>'}</td>` +
        `<td>${w.ping != null ? nf(w.ping) + ' ms' + zm(w.ping, p.ping, 3, true) : '<span class="d">—</span>'}</td></tr>`
        : `<tr><td class="l d">${zakres(w)}${biez ? '<span class="tag now">W TOKU</span>' : ''}</td><td class="d" colspan="9" style="text-align:left">bez gry</td></tr>`).join('') + '</tbody>';
  }

  // ---------- v45: WERDYKTY ZMIAN – ostatnia zmiana każdego składnika, rajdy przed i po (test Welcha) ----------
  function renderWerdykty() {
    const w = lista(D.werdykty), t = $('tWerd'); if (!w.length) { t.innerHTML = '<tbody><tr><td class="l d">Brak zmian z ostatnich 30 dni.</td></tr></tbody>'; $('nWerd').textContent = ''; return; }
    $('nWerd').textContent = 'Ostatnia zmiana każdego rodzaju. Werdykt po 5 porównywalnych meczach (≥10 min) przed i po – z tymi samymi pozostałymi ustawieniami.';
    const par = (a, b, j, d) => a == null || b == null ? '<span class="d">—</span>' : nf(a, d) + ' → ' + nf(b, d) + j;
    const kl = { lepiej: 'o', gorzej: 'w', mieszane: 'w' };
    t.innerHTML = '<thead><tr><th class="l">ZMIANA</th><th>OD</th><th class="l">WERDYKT</th><th>OPÓŹNIENIE</th><th>240 HZ</th><th>PRZYCIĘCIA W WALCE</th><th>MECZE PRZED / PO</th></tr></thead><tbody>' +
      w.map(x => `<tr><td class="l">${esc(x.n)}${x.i ? '<br><span class="d">w tym samym czasie też: ' + esc(x.i) + '</span>' : ''}</td><td>${esc(x.t)}</td><td class="l"><b class="${kl[x.o] || 'd'}">${esc(x.on)}</b></td><td>${par(x.la, x.lb, ' ms', 1)}</td><td>${par(x.ga, x.gb, '%', 0)}</td><td>${par(x.pa, x.pb, '/h', 1)}</td><td>${x.nA} / ${x.nB}</td></tr>`).join('') + '</tbody>';
  }
  // ---------- ZMIANY WERSJI (v21) ----------
  function renderWersje() {
    const akt = {}; (D.wersje || []).forEach(v => akt[v.sk] = v);
    $('nWer').textContent = 'teraz: ' + ['sterownik', 'gra', 'windows'].filter(k => akt[k]).map(k => (SKN[k] || k) + ' ' + akt[k].w).join(' · ') + ' · mecze przed: ostatnie 20 każdego rodzaju · po: do następnej zmiany';
    const wsz = wersje.slice().reverse(), rows = wsz.filter((v, i) => !i || porownaj(v, null).nPo > 0).slice(0, 15), bez = wsz.length - rows.length;   // starsze zmiany bez meczów w historii – tylko liczba
    if (bez > 0) $('nWer').textContent += ' · starsze zmiany bez meczów w historii: ' + bez;
    const kom = x => x ? `<span class="${x.d >= 3 ? 'o' : x.d <= -3 ? 'w' : ''}">${x.t}</span> <span class="d">· ${x.n} m.</span>` : '<span class="d">za mało meczów</span>';
    // v23: benchmark – pierwszy po zmianie (przed następną) vs ostatni przed nią z tą samą mapą, renderem i limitem
    const bTxt = (v, najnowsza) => {
      if (v.sk !== 'sterownik' && v.sk !== 'gra') return '<span class="d">—</span>';
      const nast = wersje.find(x => x.od > v.od), kon = nast ? nast.od : Infinity;
      const po = bench.find(b => { const t = bT(b); return t != null && t >= v.od && t < kon && b.fps != null; });
      if (!po) { const pozn = bench.find(b => { const t = bT(b); return t != null && t >= kon && b.fps != null; });
        return pozn ? '<span class="d">pierwszy po kolejnej zmianie</span>' : najnowsza ? '<span class="w">zrób benchmark</span>' : '<span class="d">brak</span>'; }
      const pr = bench.filter(b => { const t = bT(b); return t != null && t < v.od && b.fps != null && (b.mapa || '') === (po.mapa || '') && (b.render || '') === (po.render || '') && (b.limit || '') === (po.limit || '') && mn(b) === mn(po); }).pop();
      if (!pr) return nf(po.fps) + ' fps · 1% low ' + nf(po.low1) + ' <span class="d">· brak „przed” (inna mapa / render)</span>';
      const dF = (po.fps - pr.fps) / pr.fps * 100, dL = pr.low1 && po.low1 != null ? (po.low1 - pr.low1) / pr.low1 * 100 : null;
      const c = d => d == null ? '' : Math.abs(d) < 0.5 ? '<span class="d">=</span>' : `<span class="${d < -2 ? 'w' : d > 2 ? 'o' : ''}">${sgn(d)}</span>`;
      return `${nf(po.fps)} fps ${c(dF)} · 1% low ${nf(po.low1)} ${c(dL)}`;
    };
    const najS = {}; wsz.forEach(v => { if (!(v.sk in najS)) najS[v.sk] = v; });
    $('tWer').innerHTML = rows.length ? '<thead><tr><th class="l">OD</th><th class="l">ZMIANA</th><th class="l">WERSJA</th><th>MECZE PO</th><th>LEKKIE · 240 HZ</th><th>CIĘŻKIE · 240 HZ</th><th>OPÓŹNIENIE</th><th>PRAWDZIWE KLATKI</th><th>PRZYCIĘCIA W WALCE</th><th>BENCHMARK · PO ZMIANIE</th></tr></thead><tbody>' +
      rows.map(v => { const o = porownaj(v, null), dl = o.lat ? o.lat.b - o.lat.a : null;
        return `<tr><td class="l">${dmy(v.od)}</td><td class="l">${esc(SKN[v.sk] || v.sk)}</td><td class="l">${v.sk === 'grafika' ? '<span class="d">' + esc(v.opis || 'zmienione ustawienia') + '</span>' : esc(v.p) + ' → <b>' + esc(v.w) + '</b>'}</td><td>${o.nPo}</td><td>${kom(porTxt(o, 'lekki'))}</td><td>${kom(porTxt(o, 'ciezki'))}</td>` +
          `<td class="${dl != null && dl > 0.5 ? 'w' : dl != null && dl < -0.5 ? 'o' : ''}">${o.lat ? nf(o.lat.a, 1) + ' → ' + nf(o.lat.b, 1) + ' ms ' + strz(dl, 0.5) : '—'}</td>` +
          (() => { const r = o.real, p = o.prz, dr = r.a != null && r.b != null ? r.b - r.a : null, dp = p.a != null && p.b != null ? p.b - p.a : null;   // v33
            return `<td class="${dr != null && dr <= -2 ? 'w' : dr != null && dr >= 2 ? 'o' : ''}">${dr != null ? nf(r.a) + ' → ' + nf(r.b) + ' ' + strz(dr, 2) : '<span class="d">' + (r.b != null ? nf(r.b) : 'za mało danych') + '</span>'}</td>` +
              `<td class="${dp != null && dp >= 2 ? 'w' : dp != null && dp <= -2 ? 'o' : ''}">${dp != null ? nf(p.a, 1) + ' → ' + nf(p.b, 1) + '/h ' + strz(dp, 2) : '<span class="d">' + (p.b != null ? nf(p.b, 1) + '/h' : 'za mało danych') + '</span>'}</td>`; })() +   // v37: w walce
          `<td>${bTxt(v, najS[v.sk] === v && (Date.now() - v.od) < 14 * 864e5)}</td></tr>`; }).join('') + '</tbody>'
      : '<tbody><tr><td class="l d">Brak zapisanych zmian wersji – tryb gry zapisuje je przy każdym starcie (historia_wersji.csv).</td></tr></tbody>';
  }


  // ---------- v25: interakcje ----------
  const plNum = s => { const t2 = String(s).replace(/ /g, ' ').trim(); let m = /^(\d{2})\.(\d{2})(?:\.(\d{4}))?(?:\s+(\d{2}):(\d{2}))?/.exec(t2);
    if (m) return +((m[3] || '2000') + m[2] + m[1] + (m[4] || '00') + (m[5] || '00'));
    m = /^(\d+):(\d{2})/.exec(t2); if (m) return +m[1] * 60 + +m[2];
    m = /(\d+)\s*h\s*(\d+)\s*min/.exec(t2); if (m) return +m[1] * 60 + +m[2];
    m = /-?[\d\s]*\d(?:,\d+)?/.exec(t2.replace(/[−–]/g, '-')); return m ? parseFloat(m[0].replace(/\s/g, '').replace(',', '.')) : null; };
  function sortable(tb) {
    if (!tb || !tb.tHead) return;
    const ths = [...tb.tHead.rows[0].cells];
    ths.forEach((th, ci) => { th.classList.add('s'); th.title = 'Sortuj'; th.onclick = () => {
      const dir = th.classList.contains('desc') ? 1 : -1; ths.forEach(x => x.classList.remove('asc', 'desc')); th.classList.add(dir > 0 ? 'asc' : 'desc');
      const body = tb.tBodies[0]; if (!body) return;
      const rs = [...body.rows].filter(r => r.cells.length === ths.length);
      rs.sort((a, b) => { const x = a.cells[ci].textContent, y = b.cells[ci].textContent, nx = plNum(x), ny = plNum(y);
        if (nx != null && ny != null && !isNaN(nx) && !isNaN(ny)) return (nx - ny) * dir; if (nx == null && ny != null) return 1; if (ny == null && nx != null) return -1; return x.localeCompare(y, 'pl') * dir; });
      rs.forEach(r => body.appendChild(r)); }; });
  }
  function csv(tb, nazwa) {
    if (!tb) return; const lin = [...tb.rows].map(r => [...r.cells].map(c => '"' + c.textContent.replace(/ /g, ' ').replace(/"/g, '""').trim() + '"').join(';'));
    const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob(['﻿' + lin.join('\r\n')], { type: 'text/csv;charset=utf-8' }));
    a.download = 'cod_godmode_' + nazwa + '_' + new Date().toISOString().slice(0, 10) + '.csv'; document.body.appendChild(a); a.click(); setTimeout(() => { URL.revokeObjectURL(a.href); a.remove(); }, 500);
  }
  document.querySelectorAll('button.csv').forEach(b => b.addEventListener('click', () => csv($(b.dataset.t), b.dataset.n)));
  function updNav() { $('prev').disabled = sel.selectedIndex >= list.length - 1; $('next').disabled = sel.selectedIndex <= 0;
    document.querySelectorAll('#tSes tr.akt').forEach(r => r.classList.remove('akt')); const r = document.querySelector(`#tSes tr[data-i="${sel.value}"]`); if (r) r.classList.add('akt'); }
  function pokazSesje(i) { if (i < 0 || i >= list.length) return; sel.value = String(i); renderSesja(); sortable($('tMecze')); updNav(); }
  $('prev').addEventListener('click', () => pokazSesje(sel.selectedIndex + 1));
  $('next').addEventListener('click', () => pokazSesje(sel.selectedIndex - 1));
  sel.addEventListener('change', () => { sortable($('tMecze')); updNav(); });
  function podepnijSesje() { $('tSes').querySelectorAll('tr.klik').forEach(tr => tr.addEventListener('click', () => { pokazSesje(+tr.dataset.i); $('s-sesja').scrollIntoView({ behavior: 'smooth' }); })); sortable($('tSes')); updNav(); }
  $('zakres').querySelectorAll('button').forEach(b => b.addEventListener('click', () => { zakresDni = +b.dataset.d; $('zakres').querySelectorAll('button').forEach(x => x.classList.toggle('on', x === b)); renderDni(); podepnijSesje(); }));

  // ---------- v25: GODZINY – dzień tygodnia × godzina ----------
  let miara = 'czas';
  const DNI = ['PN', 'WT', 'ŚR', 'CZ', 'PT', 'SO', 'ND'], DNI_P = ['poniedziałek', 'wtorek', 'środa', 'czwartek', 'piątek', 'sobota', 'niedziela'];
  function siatka() {
    const g = []; for (let d = 0; d < 7; d++) { g.push([]); for (let h = 0; h < 24; h++) g[d].push({ min: 0, pw: 0, pm: 0, lw: 0, lm: 0, n: 0 }); }
    ses.forEach(s => { const t0 = sesT(s); if (!t0 || !s.min) return; let t = t0; const kon = t0 + s.min * 60000;
      while (t < kon) { const d = new Date(t), h = d.getHours(), dw = (d.getDay() + 6) % 7, nast = new Date(d.getFullYear(), d.getMonth(), d.getDate(), h + 1).getTime(), m = (Math.min(nast, kon) - t) / 60000;
        const c = g[dw][h]; c.min += m; if (s.ping != null) { c.pw += s.ping * m; c.pm += m; } t = nast; } });
    meczeH.forEach(m => { if (m.lim == null) return; const d = new Date(m.t), c = g[(d.getDay() + 6) % 7][d.getHours()], w = m.min || 1; c.lw += m.lim * w; c.lm += w; c.n++; });
    return g;
  }
  const mieszaj = (a, b, f) => a.map((v, i) => Math.round(v + (b[i] - v) * f));
  const skala = (v, lo, hi, odw) => { let f = Math.max(0, Math.min(1, (v - lo) / (hi - lo))); if (odw) f = 1 - f; const c = f < 0.5 ? mieszaj([255, 59, 48], [255, 196, 0], f * 2) : mieszaj([255, 196, 0], [46, 230, 107], (f - 0.5) * 2); return `rgb(${c.join(',')})`; };
  function renderGodziny() {
    const g = siatka(), el = $('hm'); let html = '<div></div>';
    for (let h = 0; h < 24; h++) html += `<div class="hd">${h % 3 === 0 ? h : ''}</div>`;
    const maxMin = Math.max(1, ...g.flat().map(c => c.min));
    for (let d = 0; d < 7; d++) {
      html += `<div class="dz">${DNI[d]}</div>`;
      for (let h = 0; h < 24; h++) { const c = g[d][h]; let bg = '', wart = '';
        if (miara === 'czas' && c.min > 0) { bg = `rgba(217,220,225,${(0.14 + 0.86 * c.min / maxMin).toFixed(2)})`; wart = dur(c.min) + ' gry'; }
        if (miara === 'ping' && c.pm >= 10) { const p = c.pw / c.pm; bg = skala(p, 22, 60, true); wart = 'ping ' + nf(p) + ' ms · ' + dur(c.pm); }
        if (miara === 'lim' && c.lm >= 5) { const l = c.lw / c.lm; bg = skala(l, 30, 95, false); wart = '240 Hz ' + nf(l) + '% · ' + c.n + ' ' + plural(c.n, 'mecz', 'mecze', 'meczów'); }
        html += `<div class="c" style="${bg ? 'background:' + bg : ''}" title="${DNI_P[d]} ${pad(h)}:00–${pad((h + 1) % 24)}:00${wart ? ' · ' + wart : ' · brak danych'}"></div>`; }
    }
    el.innerHTML = html;
    const leg = { czas: ['mniej', 'rgba(217,220,225,.14)', 'rgba(217,220,225,1)', 'więcej gry'], ping: ['60+ ms', 'rgb(255,59,48)', 'rgb(46,230,107)', '22 ms'], lim: ['30%', 'rgb(255,59,48)', 'rgb(46,230,107)', '95% czasu na 240 Hz'] }[miara];
    $('hmLeg').innerHTML = `<span>${leg[0]}</span><i style="background:linear-gradient(90deg,${leg[1]},${miara === 'czas' ? '' : 'rgb(255,196,0),'}${leg[2]})"></i><span>${leg[3]}</span>`;
    // wnioski: godziny (wszystkie dni razem) z wystarczającą ilością danych
    const poH = []; for (let h = 0; h < 24; h++) { let min = 0, pw = 0, pm = 0, lw = 0, lm = 0; for (let d = 0; d < 7; d++) { const c = g[d][h]; min += c.min; pw += c.pw; pm += c.pm; lw += c.lw; lm += c.lm; } poH.push({ h, min, p: pm >= 30 ? pw / pm : null, l: lm >= 20 ? lw / lm : null }); }
    const poD = DNI_P.map((n, d) => ({ n, min: g[d].reduce((a, c) => a + c.min, 0) }));
    const zak = h => pad(h) + '–' + pad((h + 1) % 24);
    let wn = '';
    if (miara === 'czas') { const top = poD.slice().sort((a, b) => b.min - a.min).slice(0, 2).filter(x => x.min), th = poH.slice().sort((a, b) => b.min - a.min).slice(0, 3).filter(x => x.min).map(x => x.h).sort((a, b) => a - b);
      wn = top.length ? `Najwięcej grasz: ${top.map(x => x.n + ' (' + dur(x.min) + ')').join(', ')} · najczęściej o ${th.map(zak).join(', ')}.` : 'Brak sesji.'; }
    if (miara === 'ping') { const ok = poH.filter(x => x.p != null).sort((a, b) => a.p - b.p);
      wn = ok.length >= 2 ? `Najniższy ping: ${ok.slice(0, 2).map(x => zak(x.h) + ' (' + nf(x.p) + ' ms)').join(', ')} · najwyższy: ${ok.slice(-2).reverse().map(x => zak(x.h) + ' (' + nf(x.p) + ' ms)').join(', ')}.` : 'Za mało danych o pingu (potrzeba ok. 30 min gry w danej godzinie).'; }
    if (miara === 'lim') { const ok = poH.filter(x => x.l != null).sort((a, b) => b.l - a.l);
      wn = ok.length >= 2 ? `Najlepiej (najwięcej czasu na 240 Hz): ${ok.slice(0, 2).map(x => zak(x.h) + ' (' + nf(x.l) + '%)').join(', ')} · najsłabiej: ${ok.slice(-2).reverse().map(x => zak(x.h) + ' (' + nf(x.l) + '%)').join(', ')}. Zależy też od trybu i mapy.` : 'Za mało meczów (potrzeba ok. 20 min meczów w danej godzinie).'; }
    $('hmWn').textContent = wn;
    $('nGodz').textContent = { czas: 'wszystkie sesje z historii', ping: 'ping średni ważony minutami gry', lim: 'mecze z historii (od podziału na mecze)' }[miara];
  }
  $('miara').querySelectorAll('button').forEach(b => b.addEventListener('click', () => { miara = b.dataset.m; $('miara').querySelectorAll('button').forEach(x => x.classList.toggle('on', x === b)); renderGodziny(); }));

  // ---------- v25: pasek sekcji – podświetla bieżącą ----------
  const navA = [...document.querySelectorAll('#nav a')];
  // v25 (poprawka): bieżąca = ostatnia sekcja, której początek minął pasek (wcześniej środek ekranu – przy krótkich sekcjach podświetlała następną)
  const sekcje = [...document.querySelectorAll('section[id]')];
  function spy() {
    let id = sekcje.length ? sekcje[0].id : '';
    const g = ($('nav') ? $('nav').getBoundingClientRect().bottom : 0) + 24;
    if (innerHeight + scrollY >= document.documentElement.scrollHeight - 4 && sekcje.length) id = sekcje[sekcje.length - 1].id;
    else { let best = -Infinity; sekcje.forEach(s => { const t = s.getBoundingClientRect().top; if (t <= g && t > best) { best = t; id = s.id; } }); }   // v40: najbliżej nad paskiem (dwie kolumny)
    navA.forEach(a => a.classList.toggle('on', a.getAttribute('href') === '#' + id));
    const on = navA.find(a => a.classList.contains('on')); if (on) on.parentNode.scrollLeft = on.offsetLeft - 40;
  }
  let spyT = 0; window.addEventListener('scroll', () => { if (!spyT) spyT = requestAnimationFrame(() => { spyT = 0; spy(); }); }, { passive: true }); spy();

  // ---------- v26: termika karty w czasie – temperatura przy tej samej mocy (sesje ≥20 min, 90 dni) ----------
  function renderTermika() {
    const el = $('cTerm'); if (!el) return;
    const od = today.getTime() - 90 * 864e5;
    const pk = ses.filter(s => s.gT != null && s.gW != null && s.gW > 40 && (s.min || 0) >= 20).map(s => ({ t: new Date(s.data + 'T' + (s.start || '12:00') + ':00').getTime(), T: s.gT, W: s.gW, s })).filter(p => p.t >= od).sort((a, b) => a.t - b.t);
    if (pk.length < 6) { el.innerHTML = '<div class="empty">Za mało sesji z pomiarem karty (potrzeba co najmniej 6 sesji ≥20 min z ostatnich 90 dni)</div>'; $('nTerm').textContent = ''; return; }
    const mW = pk.reduce((a, p) => a + p.W, 0) / pk.length, mT = pk.reduce((a, p) => a + p.T, 0) / pk.length;
    let cov = 0, vr = 0; pk.forEach(p => { cov += (p.W - mW) * (p.T - mT); vr += (p.W - mW) ** 2; });
    const b = Math.min(0.3, Math.max(0, vr > 0 ? cov / vr : 0));   // °C na 1 W
    const ws = pk.map(p => p.W).sort((x, y) => x - y), wRef = Math.round(ws[Math.floor(ws.length / 2)] / 5) * 5;
    pk.forEach(p => p.n = p.T + b * (wRef - p.W));
    const med = a => { const s = a.slice().sort((x, y) => x - y); return s.length ? (s.length % 2 ? s[(s.length - 1) / 2] : (s[s.length / 2 - 1] + s[s.length / 2]) / 2) : null; };
    const baza = med(pk.slice(0, Math.max(3, Math.floor(pk.length * 0.4))).map(p => p.n));
    const ost = pk.filter(p => p.t >= today.getTime() - 14 * 864e5), teraz = ost.length >= 2 ? med(ost.map(p => p.n)) : null;
    $('tTermT').textContent = 'TERMIKA KARTY · TEMPERATURA PRZY ' + wRef + ' W (SPROWADZONA DO TEJ SAMEJ MOCY)';
    const dTicks = (x0, x1, iw) => { const out = [], d = new Date(x0); d.setHours(0, 0, 0, 0); d.setDate(d.getDate() - ((d.getDay() + 6) % 7)); const krok = (x1 - x0) / 864e5 > 50 ? 14 : 7;
      for (let t = d.getTime(); t <= x1; t += krok * 864e5) if (t >= x0) { const q = new Date(t); out.push({ x: t, l: pad(q.getDate()) + '.' + pad(q.getMonth() + 1) }); } return out; };
    chart(el, { h: 190, xt: dTicks, pad: 864e5, tipX: (x, i) => { const p = pk[i]; return p.s.data.slice(8, 10) + '.' + p.s.data.slice(5, 7) + ' ' + p.s.start + ' · ' + nf(p.T) + ' °C przy ' + nf(p.W) + ' W'; },
      refs: baza != null ? [{ y: baza, c: 'rgba(160,170,180,.7)', l: 'POCZĄTEK ' + nf(baza, 1) + ' °C' }, { y: baza + 4, c: 'rgba(255,196,0,.8)', l: 'SYGNAŁ +4 °C' }] : [],
      series: [{ n: 'Temp. przy ' + wRef + ' W', c: 'var(--temp)', pts: pk.map(p => [p.t, Math.round(p.n * 10) / 10]), dots: true, w: 1.2, dec: 1, u: '°C' }] });
    const d = teraz != null && baza != null ? teraz - baza : null;
    $('nTerm').innerHTML = d == null ? 'Za mało sesji z ostatnich 14 dni do porównania z początkiem okresu.'
      : (d >= 4 ? '<span class="w">Karta jest o ' + nf(d, 1) + ' °C cieplejsza przy tej samej mocy niż na początku okresu – sprawdź kurz, pastę albo podkładkę.</span>'
        : d >= 2 ? 'Lekki wzrost: ' + (d > 0 ? '+' : '') + nf(d, 1) + ' °C przy tej samej mocy względem początku okresu – obserwuj.'
        : 'Stabilnie: ' + (d > 0 ? '+' : '') + nf(d, 1) + ' °C przy tej samej mocy względem początku okresu (' + pk.length + ' sesji, ok. ' + nf(b * 10, 1) + ' °C na każde 10 W).');
  }

  // ---------- v27: STABILNOŚĆ GRY – awarie na wersję sterownika (okresy z historii wersji), na 10 h gry ----------
  function renderStabilnosc() {
    const tb = $('tStab'); if (!tb) return;
    const aw = lista(D.awarie).slice().sort((a, b) => a.t - b.t);
    // starsze awarie (moment nieznany): ta sama reguła co w trybie gry – mecz z pomiarów łącza trwał do ≤45 s przed awarią = w meczu
    const odc = Object.values(D.mecze || {}).flatMap(x => lista(x));
    aw.forEach(a => { if (a.m !== '?') return; const sesja = odc.filter(o => o.od <= a.t && o.do >= a.t - 15 * 6e4); if (!sesja.length) return;
      a.m = sesja.some(o => o.typ === 'mecz' && o.od <= a.t && o.do >= a.t - 45000) ? 'mecz' : 'wyjscie'; a.wnioskowany = true; });
    const st = (D.wersje || []).filter(v => v.sk === 'sterownik').map(v => ({ w: v.w, od: v.od == null ? -Infinity : v.od })).sort((a, b) => a.od - b.od);
    if (!st.length) { tb.innerHTML = '<tbody><tr><td class="l d">Brak historii wersji sterownika.</td></tr></tbody>'; return; }
    const okr = st.map((v, i) => ({ w: v.w, od: v.od, do: i + 1 < st.length ? st[i + 1].od : Infinity, min: 0, n: 0, mecz: 0, wyj: 0, menu: 0, nz: 0 }));
    const gdzie = t => okr.find(o => t >= o.od && t < o.do);
    ses.forEach(s => { const t = new Date(s.data + 'T' + (s.start || '12:00') + ':00').getTime(), o = gdzie(t); if (o) { o.min += s.min || 0; o.n++; } });
    aw.forEach(a => { const o = gdzie(a.t); if (!o) return; if (a.m === 'mecz') o.mecz++; else if (a.m === 'wyjscie') o.wyj++; else if (a.m === 'menu' || a.m === 'start') o.menu++; else o.nz++; });
    const dt = ms => { if (!isFinite(ms)) return '—'; const d = new Date(ms); return pad(d.getDate()) + '.' + pad(d.getMonth() + 1) + '.' + d.getFullYear(); };
    const na10 = (n, m) => m >= 60 ? nf(n / (m / 600), 1) : '—';
    const rows = okr.filter(o => o.n || o.mecz || o.wyj || o.menu || o.nz).reverse();
    $('nStab').textContent = aw.length ? aw.length + ' ' + plural(aw.length, 'awaria', 'awarie', 'awarii') + ' w historii · przyczyny w tabeli powyżej' : 'brak awarii w historii';
    tb.innerHTML = '<thead><tr><th class="l">STEROWNIK</th><th class="l">OKRES</th><th>SESJE</th><th>CZAS GRY</th><th>AWARIE W MECZU</th><th>PRZY WYJŚCIU</th><th>MENU I START</th><th>MOMENT NIEZNANY</th><th>W MECZU NA 10 H</th><th>WSZYSTKIE NA 10 H</th></tr></thead><tbody>' +
      rows.map(o => `<tr><td class="l">${esc(o.w)}</td><td class="l">${dt(o.od)} – ${isFinite(o.do) ? dt(o.do) : 'teraz'}</td><td>${o.n}</td><td>${dur(o.min)}</td><td class="${o.mecz ? 'w' : ''}">${o.mecz}</td><td>${o.wyj}</td><td>${o.menu}</td><td class="d">${o.nz}</td><td class="${o.mecz ? 'w' : ''}">${na10(o.mecz, o.min)}</td><td>${na10(o.mecz + o.wyj + o.menu + o.nz, o.min)}</td></tr>`).join('') + '</tbody>';
  }

  // ---------- v46: AWARIE Z RAPORTÓW GRY – ta sama sygnatura = ten sam błąd; kto winny i czy wróciła po aktualizacji ----------
  function renderAwarie() {
    const t = $('tAw'); if (!t) return; const g = lista(D.awGrupy);
    $('nAw').textContent = g.length ? 'z raportów gry i dziennika Windows · ta sama awaria = to samo miejsce w kodzie gry' : '';
    if (!g.length) { t.innerHTML = '<tbody><tr><td class="l d">brak awarii w historii</td></tr></tbody>'; return; }
    const gd = { mecz: 'w meczu', start: 'przy starcie', wyjscie: 'przy wyjściu', menu: 'w menu' };
    t.innerHTML = '<thead><tr><th class="l">OSTATNIO</th><th>RAZY</th><th class="l">GDZIE</th><th class="l">PRZYCZYNA</th><th class="l">PO AKTUALIZACJI GRY</th><th class="l">SZCZEGÓŁY</th></tr></thead><tbody>' +
      g.map(a => `<tr><td class="l">${esc(a.ost)}</td><td class="${a.n >= 2 && a.moment === 'mecz' ? 'w' : ''}">${a.n}</td><td class="l">${esc(a.lob ? 'w lobby' : gd[a.moment] || 'moment nieznany')}${lista(a.min).length ? ` <span class="d">· ${lista(a.min).slice(-5).join(', ')} min</span>` : ''}</td><td class="l">${esc(a.przyczyna)}</td><td class="l">${esc(a.stan)}</td><td class="l d">${esc(a.szczeg)}</td></tr>`).join('') + '</tbody>';
  }

  // ---------- v28: TAGI SESJI – porównanie sesji oznaczonych w panelu końcowym ----------
  function renderTagi() {
    const T = D.tagi || {}, g = {};
    ses.forEach(s => { const t = T[s.plik]; if (!t) return; const x = g[t] || (g[t] = { n: 0, min: 0, lw: 0, l: 0, ow: 0, o: 0, pw: 0, p: 0 }); x.n++; x.min += s.min || 0;
      if (s.fLimP != null && s.min && tenCel(s)) { x.l += s.fLimP * s.min; x.lw += s.min; } if (s.lat != null && s.min) { x.o += s.lat * s.min; x.ow += s.min; } if (s.ping != null && s.min) { x.p += s.ping * s.min; x.pw += s.min; } });
    const k = Object.keys(g);
    $('nTagi').textContent = k.length ? 'średnie ważone czasem sesji' : 'oznacz sesję w panelu końcowym (ranked, luźna, ze znajomymi, krótka) – tu pojawi się porównanie';
    $('tTagi').innerHTML = k.length ? '<thead><tr><th class="l">TAG</th><th>SESJE</th><th>CZAS GRY</th><th>240 HZ</th><th>OPÓŹNIENIE</th><th>PING ŚR.</th></tr></thead><tbody>' +
      k.sort((a, b) => g[b].min - g[a].min).map(t => { const x = g[t]; return `<tr><td class="l">${esc(t)}</td><td>${x.n}</td><td>${dur(x.min)}</td><td>${x.lw ? nf(x.l / x.lw) + '%' : '—'}</td><td>${x.ow ? nf(x.o / x.ow, 1) + ' ms' : '—'}</td><td>${x.pw ? nf(x.p / x.pw) + ' ms' : '—'}</td></tr>`; }).join('') + '</tbody>' : '';
  }
  // ---------- v31: TESTY USTAWIEŃ (A/B) – test w toku i zakończone (historia_testow.csv) ----------
  function renderTesty() {
    const T = D.testy || {}, h = lista(T.hist), a = T.akt, rows = [];
    const ab = (x, y, d, u) => (x == null && y == null) ? '—' : nf(x, d) + u + ' → ' + nf(y, d) + u;
    const wiersz = (x, akt) => `<tr${akt ? ' class="akt"' : ''}><td class="l">${esc(x.start)}</td><td class="l">${esc(x.nazwa)}</td><td>${x.nA == null ? '—' : x.nA} / ${x.nB == null ? '—' : x.nB}</td><td>${ab(x.limA, x.limB, 0, '%')}</td><td>${ab(x.latA, x.latB, 1, ' ms')}</td><td>${ab(x.realA, x.realB, 0, '')}</td><td class="l">${esc(x.wynik || '—')}</td><td class="l">${akt ? '<span class="tag live">W TOKU</span>' : esc(x.decyzja || '')}</td></tr>`;
    if (a) rows.push(wiersz(a, true));
    h.slice().reverse().forEach(x => rows.push(wiersz(x, false)));
    $('nTest').textContent = rows.length ? 'przed = 10 meczów sprzed testu (ten sam miks lekkich i ciężkich) · po = mecze z nową wartością' : 'brak testów – menu ikony przy zegarze → Test A/B ustawień…';
    $('tTest').innerHTML = rows.length ? '<thead><tr><th class="l">START</th><th class="l">ZMIANA</th><th>MECZE PRZED / PO</th><th>240 HZ</th><th>OPÓŹNIENIE</th><th>PRAWDZIWE KLATKI</th><th class="l">ZALECENIE</th><th class="l">DECYZJA</th></tr></thead><tbody>' + rows.join('') + '</tbody>' : '';
  }
  // ---------- v28: PORÓWNANIE STEROWNIKÓW (A/B) – mecze z historii meczów na okres każdej wersji, różnica względem poprzedniej (Welch) ----------
  function renderAB() {
    const st = (D.wersje || []).filter(v => v.sk === 'sterownik').map(v => ({ w: v.w, od: v.od == null ? -Infinity : v.od })).sort((a, b) => a.od - b.od);
    const mh = lista(D.meczeH).filter(m => m.lim != null && m.t != null);
    if (!st.length || !mh.length) { $('tAB').innerHTML = '<tbody><tr><td class="l d">Za mało meczów w historii.</td></tr></tbody>'; return; }
    const okr = st.map((v, i) => ({ w: v.w, od: v.od, do: i + 1 < st.length ? st[i + 1].od : Infinity }));
    const sts = a => { const n = a.length; if (!n) return null; const m = a.reduce((x, y) => x + y, 0) / n; const v = n > 1 ? a.reduce((x, y) => x + (y - m) ** 2, 0) / (n - 1) : 0; return { n, m, v }; };
    okr.forEach(o => { const w = mh.filter(m => m.t >= o.od && m.t < o.do); ['lekki', 'ciezki'].forEach(r => { const q = w.filter(m => m.r === r); o[r] = sts(q.map(m => m.lim)); o[r + 'L'] = sts(q.filter(m => m.lat != null).map(m => m.lat)); }); });
    const rows = okr.filter(o => o.lekki || o.ciezki);
    const roz = (a, b) => { if (!a || !b || a.n < 2 || b.n < 2) return '<span class="d">za mało meczów</span>'; const d = a.m - b.m, se = Math.sqrt(a.v / a.n + b.v / b.n), t = se > 0 ? Math.abs(d / se) : 0, pew = t >= 2 && a.n >= 5 && b.n >= 5;
      return `<span class="${pew ? (d < 0 ? 'w' : 'o') : 'd'}">${d > 0 ? '+' : ''}${nf(d)} pp · ${pew ? 'pewna różnica' : 'w granicach przypadku'}</span>`; };
    const kom = (o, r) => o[r] ? `${nf(o[r].m)}% <span class="d">(${o[r].n})</span>` : '—';
    $('nAB').textContent = 'czas na 240 Hz w meczach · różnica względem poprzedniej wersji: pewna, gdy test Welcha |t| ≥ 2 i ≥ 5 meczów po obu stronach';
    $('tAB').innerHTML = '<thead><tr><th class="l">STEROWNIK</th><th>LEKKIE · 240 HZ</th><th>CIĘŻKIE · 240 HZ</th><th>OPÓŹNIENIE (L / C)</th><th class="l">LEKKIE VS POPRZEDNI</th><th class="l">CIĘŻKIE VS POPRZEDNI</th></tr></thead><tbody>' +
      rows.map((o, i) => { const p = i ? rows[i - 1] : null; return `<tr><td class="l">${esc(o.w)}</td><td>${kom(o, 'lekki')}</td><td>${kom(o, 'ciezki')}</td><td>${o.lekkiL ? nf(o.lekkiL.m, 1) : '—'} / ${o.ciezkiL ? nf(o.ciezkiL.m, 1) : '—'} ms</td><td class="l">${p ? roz(o.lekki, p.lekki) : '—'}</td><td class="l">${p ? roz(o.ciezki, p.ciezki) : '—'}</td></tr>`; }).reverse().join('') + '</tbody>';
  }

  function renderAll() { renderSesja(); renderDni(); renderTygodnie(); try { renderTermika(); } catch (e) { } try { renderTagi(); } catch (e) { } try { renderAwarie(); } catch (e) { } try { renderStabilnosc(); } catch (e) { } try { renderAB(); } catch (e) { } try { renderTesty(); } catch (e) { } renderGodziny(); renderBench(); try { renderWerdykty(); } catch (e) { } renderWersje(); ['tMecze', 'tTyg', 'tBench', 'tWer'].forEach(id => sortable($(id))); podepnijSesje(); }
  renderAll();

  // ---------- v26: skok z panelu końcowego / powiadomienia: #m=<plik łącza>&nr=<mecz> albo #<sekcja> ----------
  function skok() {
    const h = (location.hash || '').slice(1); if (!h) return;
    if (h.startsWith('m=')) {
      const q = new URLSearchParams(h), pl = q.get('m'), nr = q.get('nr');
      const i = list.findIndex(s => s.plik === pl); pokazSesje(i >= 0 ? i : 0);
      const tr = nr ? document.querySelector(`#tMecze tr[data-nr="${nr}"]`) : null;
      if (tr) { document.querySelectorAll('#tMecze tr.akt').forEach(r => r.classList.remove('akt')); tr.classList.add('akt'); tr.scrollIntoView({ block: 'center' }); }
      else $('s-sesja').scrollIntoView();
    } else { const el = document.getElementById(decodeURIComponent(h)); if (el) el.scrollIntoView(); }
    spy();
  }
  setTimeout(skok, 80); window.addEventListener('hashchange', skok);
  let rt; window.addEventListener('resize', () => { clearTimeout(rt); rt = setTimeout(renderAll, 120); });
})();
// v29: język EN (ten sam słownik co w programie – D.tr) i cel klatek z limitu gry zamiast stałego „240 Hz” – tłumaczenie gotowej strony
const TR = (() => {
  if (!D || D.jezyk !== 'en' || !D.tr) return null;
  const dok = {}, dokI = {}, ma = (o, k) => Object.prototype.hasOwnProperty.call(o, k);
  for (const p of (D.tr.dok || [])) { dok[p[0]] = p[1]; const l = String(p[0]).toLowerCase(); if (!ma(dokI, l)) dokI[l] = p[1]; }   // pary (klucze różniące się wielkością liter)
  const rx = p => p.startsWith('(?i)') ? new RegExp(p.slice(4), 'i') : new RegExp(p);
  const wz = (D.tr.wz || []).map(p => { try { return [rx(p[0]), p[1]]; } catch (e) { return null; } }).filter(x => x);
  const L = 'A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż', esc = t => t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const fr = (D.tr.fr || []).map(p => { try { return [new RegExp('(?<![' + L + '])' + esc(p[0]) + '(?![' + L + '])', 'g'), p[1]]; } catch (e) { return null; } }).filter(x => x);
  const lit = /[A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż]/, pam = new Map(), wlk = s => s === s.toUpperCase() && s !== s.toLowerCase();
  const frazy = s => { const W = wlk(s); let r = W ? s.toLowerCase() : s; for (const [x, z] of fr) r = r.replace(x, z); if (W) r = r.toUpperCase(); return r !== s ? r : null; };
  const pol = /[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]/g, ilePol = t => (t.match(pol) || []).length;
  const czesc = s => { let r = rdzen(s); if (r == null) r = frazy(s); return r; };
  const ZD = /(?<=[a-ząćęłńóśźż0-9%°C)”][.!?]) (?=[A-ZĄĆĘŁŃÓŚŹŻ])/;
  const podzial = s => {
    if (ZD.test(s)) { let ok = false; const out = s.split(ZD).map(c => { const r = czesc(c); if (r != null) { ok = true; return r; } return c; }); if (ok) return out.join(' '); }   // v46: każde zdanie osobno
    for (const sep of ['\n', ' · ', ' – ', '; ', ': ', ', ']) if (s.includes(sep)) {
      let ok = false; const out = s.split(sep).map(c => { if (c && lit.test(c)) { const r = czesc(c); if (r != null) { ok = true; return r; } } return c; });
      if (ok) return out.join(sep);
    }
    return null;
  };
  const rdzen = s => {
    if (ma(dok, s)) return dok[s];
    const t = s.trim(), W = wlk(s);
    if (t !== s && t && ma(dok, t)) return s.replace(t, dok[t]);
    if (W && ma(dokI, t.toLowerCase())) return s.replace(t, dokI[t.toLowerCase()].toUpperCase());
    if (t.endsWith('.') && t.length > 1 && ma(dok, t.slice(0, -1))) return s.replace(t, dok[t.slice(0, -1)] + '.');
    const pl = s.match(/^(.+?) \+(\d+)$/); if (pl) { const r = rdzen(pl[1]); if (r != null) return r + ' +' + pl[2]; }   // plakietka „powód +2”
    const m1 = !W && /^[A-ZĄĆĘŁŃÓŚŹŻ][^A-ZĄĆĘŁŃÓŚŹŻ]/.test(s) && !ZD.test(s) ? s[0].toLowerCase() + s.slice(1) : null, duza = r => r ? r[0].toUpperCase() + r.slice(1) : r;   // v46: zdanie zaczęte wielką literą = ten sam wzorzec co z małej
    if (m1) { if (ma(dok, m1)) return duza(dok[m1]); if (m1.endsWith('.') && ma(dok, m1.slice(0, -1))) return duza(dok[m1.slice(0, -1)]) + '.'; }
    for (const [x, z] of wz) {
      const m = s.match(x) || (m1 && m1.match(x));
      if (m) {   // $1 = grupa bez zmian, $T1 = grupa przetłumaczona
        let r = z.replace(/\$(T?)(\d)/g, (_, tt, n) => { const g = m[+n] || ''; if (!tt) return g; const q = czesc(g); return q == null ? g : q; });
        if (W) r = r.toUpperCase(); else if (m1) r = duza(r);
        if (ilePol(r)) { const sp = podzial(s); if (sp != null && ilePol(sp) < ilePol(r)) return sp; }
        return r;
      }
    }
    return podzial(s);
  };
  return s => { if (!s) return s; if (!lit.test(s)) return s.replace(/(\d),(\d)/g, '$1.$2'); if (pam.has(s)) return pam.get(s); const n = s.replace(/\u00a0/g, ' '); let v = rdzen(n); if (v == null) v = frazy(n); if (v == null) v = s; if (window.TR_BRAK && /[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]/.test(v)) TR_BRAK.add(s.trim()); v = v.replace(/(\d),(\d)/g, '$1.$2'); pam.set(s, v); return v; };
})();
const CELE = D && D.cel && D.cel !== '240 Hz' ? D.cel : null;
// v46: tryb gry z Ustawień – w DMZ mecz = rajd, nazwa gry i porady wg trybu (te same reguły co Jezyk_COD.ps1)
const TRYB = D && ['dmz', 'wz', 'mp'].includes(D.tryb) ? D.tryb : null;
const termPrzed = s => { if (!TRYB) return s; s = s.replace(/MP \/ WARZONE/g, { dmz: 'DMZ', wz: 'WARZONE', mp: 'MULTIPLAYER' }[TRYB]); const l = { dmz: 'typowe dla dużej mapy DMZ z botami', mp: 'typowe dla dużych map' }[TRYB]; return l ? s.replace('typowe dla pełnego lobby Warzone', l) : s; };
const jakWz = (w, n) => w.length > 1 && w === w.toUpperCase() ? n.toUpperCase() : (w[0] !== w[0].toLowerCase() ? n[0].toUpperCase() + n.slice(1) : n);
const termPo = (v, zr) => { if (TRYB !== 'dmz' || !/mecz/i.test(zr) || /rajd/i.test(zr)) return v;
  if (TR) v = v.replace(/(?<![A-Za-z])match(es)?(?![A-Za-z])/gi, (w, m) => jakWz(w, m ? 'raids' : 'raid'));
  v = v.replace(/((?:(?<![A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż])(?:w|po|o|przy|na)|[yi]m)\s+)(meczu)(?![A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż])/gi, (_, a, w) => a + jakWz(w, 'rajdzie'));
  return v.replace(/(?<![A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż])mecz(ami|ach|ów|om|em|u|e|y)?(?![A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż])/gi, (w, k) => jakWz(w, { ami: 'rajdami', ach: 'rajdach', 'ów': 'rajdów', om: 'rajdom', em: 'rajdem', u: 'rajdu', e: 'rajdy', y: 'rajdów' }[(k || '').toLowerCase()] || 'rajd')); };
const przeloz = s0 => { const s = s0 ? termPrzed(s0) : s0; let v = TR ? TR(s) : s; if (v) v = termPo(v, s0); if (CELE && v) v = v.replace(/240 HZ/g, CELE.toUpperCase()).replace(/240 Hz/g, CELE); return v; };
// v31: napisy WIELKIMI LITERAMI (nagłówki, etykiety, legendy, tabele) wyświetlane zwykłymi – skróty i jednostki zostają
const TYT = 'h1,h1 .rs,h2,.sub,nav.tabs a,.kpi .l,.ct>span:first-child,.ct span[id],.lg>span,.st,.pom .p>span,.seg button,th,.rada>b,.chip,.tag,text.rl';
const AKR = new Set(['GPU', 'CPU', 'FPS', 'PC', 'CSV', 'DLSS', 'FG', 'NVIDIA', 'AMD', 'RAM', 'VRAM', 'SSD', 'HDR', 'MP', 'WZ', 'MW4', 'A/B', 'COD', 'OK', 'USB', 'IP', 'UDP', 'TCP', 'RTX', 'FSR', 'CNN', 'THX', 'BR', 'DMZ', 'P', 'AC', 'UTC', 'ID', 'II', 'III']);
const ZAM = { HZ: 'Hz', MHZ: 'MHz', GHZ: 'GHz', MS: 'ms', GB: 'GB', MB: 'MB', KB: 'KB', STARLINK: 'Starlink', WARZONE: 'Warzone', GODMODE: 'Godmode', INTEL: 'Intel', WINDOWS: 'Windows', STEAM: 'Steam',
  XBOX: 'Xbox', LEGION: 'Legion', REFLEX: 'Reflex', TRANSFORMER: 'Transformer', BENCHMARK: 'benchmark', DISCORD: 'Discord', ONEDRIVE: 'OneDrive', 'BATTLE.NET': 'Battle.net', WELCH: 'Welch', DOS: 'DOS' };
const LIT = 'A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż';
const zdanie = s => {
  if (!s || s !== s.toUpperCase() || s === s.toLowerCase()) return s;
  let r = s.replace(/CALL OF DUTY/g, 'Call\u0001of\u0001Duty').replace(/COD GODMODE/g, 'COD Godmode');
  r = r.replace(new RegExp('[' + LIT + '][' + LIT + '0-9/.]*', 'g'), (w, o, str) => {
    if (/[a-ząćęłńóśźż]/.test(w)) return w;
    const k = w.replace(/\.+$/, ''), kr = w.slice(k.length), przed = str.slice(0, o);
    if (AKR.has(k)) return w;
    if (k === 'W' && /(\(|\d\s?)$/.test(przed)) return w;   // wat (W), nie „w”
    if (k === 'C' && /°$/.test(przed)) return w;
    if (ZAM[k]) return ZAM[k] + kr;
    return w.toLowerCase();
  }).replace(/\u0001/g, ' ');
  return r.replace(new RegExp('^(\\s*[‹›]?\\s*)([a-ząćęłńóśźż])'), (_, a, b) => a + b.toUpperCase());
};
const tytEl = e => !!(e && e.nodeType === 1 && e.matches && e.matches(TYT));
function trWezel(n) {
  if (n.nodeType === 3) { const v = n.nodeValue; if (v && v.trim()) { let t = przeloz(v); if (tytEl(n.parentNode)) t = zdanie(t); if (t !== v) n.nodeValue = t; } return; }
  if (n.nodeType !== 1 || n.tagName === 'SCRIPT' || n.tagName === 'STYLE') return;
  for (const a of ['title', 'placeholder', 'aria-label']) { const v = n.getAttribute(a); if (v) { const t = przeloz(v); if (t !== v) n.setAttribute(a, t); } }
  for (const c of Array.from(n.childNodes)) trWezel(c);
}
{   // v31: zawsze (napisy zwykłymi literami); tłumaczenie i cel klatek – jak dotąd
  if (TR) { document.documentElement.lang = 'en'; document.title = 'COD Godmode · session report'; }
  trWezel(document.body);
  new MutationObserver(ms => { for (const m of ms) { if (m.type === 'characterData') trWezel(m.target); else m.addedNodes.forEach(trWezel); } }).observe(document.body, { childList: true, subtree: true, characterData: true });
}
</script>
</body>
</html>
'@

# v48 (1.33.3): sesje ≥20 min z ostatnich 14 dni bez wierszy w historii meczów (komputer wyłączony, zanim tryb gry je zapisał) – uzupełnienie
# z pomiarów łącza policzonych już do raportu; wiersze w kolejności czasu, kopia poprzedniego pliku w _kopie_zapasowe
function Add-BrakujaceMecze($Sesje, $Mecze) {
    $hm = Join-Path $PSScriptRoot 'historia_meczow.csv'; if (-not (Test-Path $hm)) { return 0 }
    if (@(Get-Process -Name $codProcNames -ErrorAction SilentlyContinue).Count) { return 0 }
    $lin = @([IO.File]::ReadAllLines($hm, [Text.Encoding]::UTF8) | Where-Object { $_ }); if ($lin.Count -lt 2) { return 0 }
    $sa = @{}; foreach ($l in ($lin | Select-Object -Skip 1)) { $sa[$l.Split(';')[0]] = 1 }
    $od = (Get-Date).Date.AddDays(-14).ToString('yyyy-MM-dd'); $brak = @(Read-HistoriaSesji | Where-Object { $_.plik_lacza -and -not $sa.ContainsKey([string]$_.plik_lacza) -and [string]$_.data -ge $od -and (ConvertTo-Liczba $_.minuty) -ge 20 -and $Mecze[[string]$_.plik_lacza] })
    if (-not $brak.Count) { return 0 }
    $ag = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 'Graj_COD.ps1'), [ref]$null, [ref]$null)
    foreach ($nf in 'Get-RodzajMeczu', 'Add-MeczeHistoria') { $fn = $ag.Find({ param($a) $a -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $a.Name -eq $nf }, $true); if (-not $fn) { return 0 }; . ([scriptblock]::Create($fn.Extent.Text)) }
    $meczeHistCols = @($lin[0].TrimStart([char]0xFEFF) -split ';'); $meczeHistPath = Join-Path $env:TEMP ('cod_brak_' + $PID + '.csv'); $nowe = New-Object System.Collections.Generic.List[string]
    try {
        foreach ($s in $brak) {
            $mm = @($Mecze[[string]$s.plik_lacza] | Where-Object { $_ -and $_.typ -eq 'mecz' -and $null -ne $_.lim }); if (-not $mm.Count) { continue }
            if (Test-Path $meczeHistPath) { Remove-Item $meczeHistPath -Force }
            Add-MeczeHistoria ([string]$s.plik_lacza) $mm; foreach ($l in @([IO.File]::ReadAllLines($meczeHistPath, [Text.Encoding]::UTF8) | Select-Object -Skip 1)) { if ($l) { $nowe.Add($l) } }
        }
    } finally { if (Test-Path $meczeHistPath) { Remove-Item $meczeHistPath -Force } }
    if (-not $nowe.Count) { return 0 }
    $kd = Join-Path $PSScriptRoot '_kopie_zapasowe'; if (-not (Test-Path $kd)) { New-Item -ItemType Directory -Force -Path $kd | Out-Null }; Copy-Item $hm (Join-Path $kd ('historia_meczow.csv.backup_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))) -Force
    $wsz = New-Object System.Collections.Generic.List[string]; $wst = @{}; foreach ($l in $nowe) { $p = $l.Split(';')[0]; if (-not $wst[$p]) { $wst[$p] = New-Object System.Collections.Generic.List[string] }; $wst[$p].Add($l) }
    $wsz.Add($lin[0]); foreach ($l in ($lin | Select-Object -Skip 1)) { $p = $l.Split(';')[0]; foreach ($q in @($wst.Keys | Where-Object { [string]::CompareOrdinal($_, $p) -lt 0 } | Sort-Object)) { $wsz.AddRange($wst[$q]); $wst.Remove($q) }; $wsz.Add($l) }   # nazwa pliku łącza = czas startu sesji
    foreach ($q in @($wst.Keys | Sort-Object)) { $wsz.AddRange($wst[$q]) }
    $wsz[0] = $wsz[0].TrimStart([char]0xFEFF); [IO.File]::WriteAllLines($hm, $wsz, (New-Object System.Text.UTF8Encoding($true))); return $nowe.Count
}
# v42: historia meczów i przycięcia sesji policzone od nowa z zapisanych plików łącza (po zmianie podziału na mecze)
function Update-HistoriaPrzeliczona([string]$Znacznik) {
    $hm = Join-Path $PSScriptRoot 'historia_meczow.csv'; if (-not (Test-Path $hm)) { return 'brak historii meczów' }
    if (@(Get-Process -Name $codProcNames -ErrorAction SilentlyContinue).Count) { return 'gra działa' }
    $ag = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 'Graj_COD.ps1'), [ref]$null, [ref]$null)
    foreach ($nf in 'Get-RodzajMeczu', 'Add-MeczeHistoria') {
        $fn = $ag.Find({ param($a) $a -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $a.Name -eq $nf }, $true)
        if (-not $fn) { return "brak $nf" }; . ([scriptblock]::Create($fn.Extent.Text))
    }
    $hmBylo = (Get-Item $hm).LastWriteTimeUtc; $hsBylo = $(if (Test-Path $histSesjiPath) { (Get-Item $histSesjiPath).LastWriteTimeUtc } else { $null })
    $lin = @([IO.File]::ReadAllLines($hm, [Text.Encoding]::UTF8) | Where-Object { $_ }); if ($lin.Count -lt 2) { return 'pusta historia' }
    $meczeHistCols = @($lin[0].TrimStart([char]0xFEFF) -split ';'); $meczeHistPath = Join-Path $env:TEMP ('cod_mecze_' + $PID + '.csv')
    if (Test-Path $meczeHistPath) { Remove-Item $meczeHistPath -Force }
    $limS = @{}; foreach ($r in (Read-HistoriaSesji)) { if ($r.plik_lacza) { $limS[[string]$r.plik_lacza] = (ConvertTo-Liczba $r.fps_limit) } }
    $kol = New-Object System.Collections.Generic.List[string]; $stare = @{}
    foreach ($l in ($lin | Select-Object -Skip 1)) { $pl = $l.Split(';')[0]; if (-not $stare.ContainsKey($pl)) { $stare[$pl] = New-Object System.Collections.Generic.List[string]; $kol.Add($pl) }; $stare[$pl].Add($l) }
    $sumy = @{}; $nowe = New-Object System.Collections.Generic.List[string]; $nowe.Add(($meczeHistCols -join ';')); $nPl = 0
    foreach ($pl in @(@($limS.Keys) | Where-Object { -not $stare.ContainsKey($_) })) { $stare[$pl] = $null; $kol.Add($pl) }   # sesje bez meczów w historii – tylko sumy sesji
    foreach ($pl in $kol) {
        $lp = Join-Path $netLogDir $pl; $mm = $null; if (-not $pl) { continue }
        if (Test-Path $lp) { try { $mm = @(Get-MeczeZCsv $lp $(if ($limS[$pl]) { $limS[$pl] } else { 237 }) $null | Where-Object { $_ -and $_.typ -eq 'mecz' -and $null -ne $_.lim }) } catch { $mm = $null } }
        if ($null -eq $mm) { if ($stare[$pl]) { foreach ($l in $stare[$pl]) { $nowe.Add($l) } }; continue }   # bez pliku łącza – wiersze jak były
        $nPl++; if ($mm.Count -and $stare[$pl]) {
            if (Test-Path $meczeHistPath) { Remove-Item $meczeHistPath -Force }
            Add-MeczeHistoria $lp $mm
            foreach ($l in @([IO.File]::ReadAllLines($meczeHistPath, [Text.Encoding]::UTF8) | Select-Object -Skip 1)) { if ($l) { $nowe.Add($l) } }
        }
        $su = @{ p = 0; s = 0.0; pw = 0; sw = 0.0 }
        foreach ($m in $mm) { $su.p += [int]$m.p50g; $su.s += [double]$m.sekG; if ($null -ne $m.p50w -and [double]$m.sekW -ge 60) { $su.pw += [int]$m.p50w; $su.sw += [double]$m.sekW } }
        $sumy[$pl] = $su
    }
    if (Test-Path $meczeHistPath) { Remove-Item $meczeHistPath -Force }
    $hsNowe = $null; $nS = 0
    if ($hsBylo) {   # tylko wiersze, które miały już przycięcia w meczach / w walce
        $hl = @([IO.File]::ReadAllLines($histSesjiPath, [Text.Encoding]::UTF8)); $hk = @($hl[0].TrimStart([char]0xFEFF) -split ';')
        $iP = [array]::IndexOf($hk, 'plik_lacza'); $iM = [array]::IndexOf($hk, 'przyc50_mecze'); $iMm = [array]::IndexOf($hk, 'mecze_min'); $iW = [array]::IndexOf($hk, 'przyc50_walka'); $iWm = [array]::IndexOf($hk, 'walka_min')
        if ($iP -ge 0 -and $iM -ge 0 -and $iMm -ge 0 -and $iW -ge 0 -and $iWm -ge 0) {
            for ($q = 1; $q -lt $hl.Count; $q++) {
                $c = $hl[$q].Split(';'); if ($c.Count -ne $hk.Count -or -not $sumy.ContainsKey($c[$iP])) { continue }
                $su = $sumy[$c[$iP]]; $przed = $hl[$q]
                if ($c[$iM] -ne '') { $c[$iM] = [string]$su.p; $c[$iMm] = [string][int][Math]::Round($su.s / 60.0) }
                if ($c[$iW] -ne '') { if ($su.sw -ge 60) { $c[$iW] = [string]$su.pw; $c[$iWm] = [string][int][Math]::Round($su.sw / 60.0) } else { $c[$iW] = ''; $c[$iWm] = '' } }
                $hl[$q] = $c -join ';'; if ($hl[$q] -ne $przed) { $nS++ }
            }
            $hsNowe = $hl
        }
    }
    # bezpiecznie: gra nie wystartowała, a pliki nie zmieniły się w trakcie
    if (@(Get-Process -Name $codProcNames -ErrorAction SilentlyContinue).Count) { return 'gra działa' }
    if ((Get-Item $hm).LastWriteTimeUtc -ne $hmBylo -or ($hsBylo -and (Get-Item $histSesjiPath).LastWriteTimeUtc -ne $hsBylo)) { return 'historia zmieniona w trakcie' }
    $kd = Join-Path $PSScriptRoot '_kopie_zapasowe'; if (-not (Test-Path $kd)) { New-Item -ItemType Directory -Force -Path $kd | Out-Null }
    $zn = (Get-Date).ToString('yyyyMMdd_HHmmss') + '_przeliczenie'; $bom = New-Object System.Text.UTF8Encoding($true)
    Copy-Item $hm (Join-Path $kd ('historia_meczow.csv.backup_' + $zn)) -Force; if ($hsNowe) { Copy-Item $histSesjiPath (Join-Path $kd ('historia_sesji.csv.backup_' + $zn)) -Force }
    [IO.File]::WriteAllLines($hm, $nowe.ToArray(), $bom); if ($hsNowe) { [IO.File]::WriteAllLines($histSesjiPath, [string[]]$hsNowe, $bom) }
    if ($Znacznik) { try { [IO.File]::WriteAllText($Znacznik, (Get-Date).ToString('s'), $utf8) } catch {} }
    return ('mecze ' + ($lin.Count - 1) + ' → ' + ($nowe.Count - 1) + ' · plików ' + $nPl + '/' + $kol.Count + ' · sesje poprawione ' + $nS)
}
if ($PrzeliczMecze) {
    $wp = $(try { Update-HistoriaPrzeliczona $Znacznik } catch { 'Błąd: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber })
    Log ('Historia meczów przeliczona od nowa: ' + $wp); $wp; exit
}

try {
    # Sesje z historii + sesja w toku (raport otwarty z menu w trakcie gry)
    $sesje = New-Object System.Collections.ArrayList
    $znane = @{}
    foreach ($r in (Read-HistoriaSesji)) { [void]$sesje.Add((ConvertTo-SesjaJs $r)); if ($r.plik_lacza) { $znane[[string]$r.plik_lacza] = $true } }
    $biez = Get-ChildItem $netLogDir -Filter 'lacze_*.csv' -File -ErrorAction SilentlyContinue |
            Where-Object { -not $znane.ContainsKey($_.Name) -and $_.LastWriteTime -gt (Get-Date).AddMinutes(-10) } | Sort-Object Name | Select-Object -Last 1
    if ($biez) {
        $s = Get-StatyZCsv $biez.FullName
        if ($s) { $h = ConvertTo-HistRow $s 'w toku' $biez.Name; [void]$sesje.Add((ConvertTo-SesjaJs ([pscustomobject]$h))) }
    }

    # Przebiegi 12 ostatnich sesji
    $serie = @{}
    $zPlikiem = @($sesje | Where-Object { $_.plik -and (Test-Path (Join-Path $netLogDir $_.plik)) })
    $mecze = @{}   # v17
    foreach ($s in ($zPlikiem | Select-Object -Last 12)) {
        $lp = Join-Path $netLogDir $s.plik; $sl = $null
        try { $sl = Get-StarlinkSekundy $lp } catch {}
        try { $z = Get-SeriaZCsv $lp 1200; if ($z) { try { Add-StarlinkDoSerii $z $sl } catch {}; $serie[$s.plik] = $z } } catch {}
        try { $mm = @(Get-MeczeZCsv $lp $s.fLim $sl | Where-Object { $_ }); if ($mm.Count) { try { $mm = @(Set-ZmianyInstancji $mm ([string]$s.plik)) } catch {}; $mecze[$s.plik] = $mm } } catch {}   # v24: zawsze tablica
    }
    try { $slH = Get-StarlinkHistoria; foreach ($s in $sesje) { if ($s.plik -and $slH.ContainsKey([string]$s.plik)) { $s.sl = $slH[[string]$s.plik] } } } catch {}

    # Benchmarki + wzorzec
    $ref = Get-BenchRef
    $bench = New-Object System.Collections.ArrayList
    if (Test-Path $histBenchPath) {
        foreach ($r in @(Import-Csv $histBenchPath -Delimiter ';' -Encoding UTF8)) {
            [void]$bench.Add(@{ data = [string]$r.data; plik = [string]$r.plik; mapa = [string]$r.mapa; limit = [string]$r.limit; render = [string]$r.render; skal = [string]$r.skalowanie
                fps = (ConvertTo-Liczba $r.fps); low1 = (ConvertTo-Liczba $r.low1); fg = (ConvertTo-Liczba $r.fg); fgLow1 = (ConvertTo-Liczba $r.fg_low1)
                cpu = (ConvertTo-Liczba $r.cpu); cpuLow1 = (ConvertTo-Liczba $r.cpu_low1); gpu = (ConvertTo-Liczba $r.gpu); gpuLow1 = (ConvertTo-Liczba $r.gpu_low1)
                lat = (ConvertTo-Liczba $r.opoznienie_ms); cpuBn = (ConvertTo-Liczba $r.cpu_bn); gT = (ConvertTo-Liczba $r.gpu_c); gTMax = (ConvertTo-Liczba $r.gpu_maks_c)
                wzorzec = [bool]($ref -and [string]$r.plik -eq [string]$ref.plik) })
        }
    }
    $wz = $null
    if ($ref) { $wz = @{ plik = [string]$ref.plik; data = [string]$ref.data; mapa = [string]$ref.mapa; fps = (ConvertTo-Liczba $ref.fps); low1 = (ConvertTo-Liczba $ref.low1)
                         fg = (ConvertTo-Liczba $ref.fg); fgLow1 = (ConvertTo-Liczba $ref.fgLow1); cpu = (ConvertTo-Liczba $ref.cpu); gpu = (ConvertTo-Liczba $ref.gpu); lat = (ConvertTo-Liczba $ref.lat) } }

    # v21: historia wersji (sterownik, gra, Windows, grafika) i mecze z historii (lekkie / ciężkie) – porównanie przed i po zmianie
    $msZ = { param($s) try { [double]([DateTimeOffset][datetime]::ParseExact([string]$s, 'yyyy-MM-dd HH:mm', $statIc)).ToUnixTimeMilliseconds() } catch { $null } }
    $wersje = New-Object System.Collections.ArrayList; $meczeH = New-Object System.Collections.ArrayList
    try { $pW = Join-Path $PSScriptRoot 'historia_wersji.csv'; if (Test-Path $pW) { foreach ($r in @(Import-Csv $pW -Delimiter ';' -Encoding UTF8)) { [void]$wersje.Add(@{ od = $(if ($r.od) { & $msZ $r.od } else { $null }); sk = [string]$r.skladnik; w = [string]$r.wersja; p = [string]$r.poprzednia; opis = [string]$r.opis }) } } } catch {}
    try { $nUz = Add-BrakujaceMecze $sesje $mecze; if ($nUz) { Log ('Historia meczów: uzupełniona o ' + $nUz + ' odcinków z przerwanych sesji') } } catch { Log ('Historia meczów – uzupełnienie: ' + $_.Exception.Message) }   # v48
    $celP = @{}; $bezT = $false; try { $celP = Get-CelePlikow; $bezT = ((Get-FpsLimit) -eq $script:CelBezFg) } catch {}   # v51: czas na celu tylko z meczów z tym samym celem
    try { $pM = Join-Path $PSScriptRoot 'historia_meczow.csv'; if (Test-Path $pM) { foreach ($r in @(Merge-MeczeWiersze @(Import-Csv $pM -Delimiter ';' -Encoding UTF8))) { [void]$meczeH.Add(@{ t = (& $msZ ("$($r.data) $($r.od)")); r = [string]$r.rodzaj; min = (ConvertTo-Liczba $r.min); lim = $(if ([bool]$celP[[string]$r.plik_lacza] -eq $bezT) { ConvertTo-Liczba $r.lim } else { $null }); lat = (ConvertTo-Liczba $r.lat); p50w = (ConvertTo-Liczba $r.p50w); wmin = (ConvertTo-Liczba $r.wmin) }) } } } catch {}   # v37: przycięcia w walce
    # v27: awarie gry – historia_awarii.csv (moment w meczu / przy wyjściu) + starsze z dziennika trybu gry (moment nieznany albo „przy zamykaniu”)
    try { [void](Update-AwarieZRaportow) } catch {}   # v46: raporty awarii gry
    $awarie = New-Object System.Collections.ArrayList; $msS = { param($s) try { [double]([DateTimeOffset][datetime]::ParseExact([string]$s, 'yyyy-MM-dd HH:mm:ss', $statIc)).ToUnixTimeMilliseconds() } catch { $null } }
    try { $pA = Join-Path $PSScriptRoot 'historia_awarii.csv'; if (Test-Path $pA) { foreach ($r in @(Import-Csv $pA -Delimiter ';' -Encoding UTF8)) { $t = & $msS ("$($r.data) $($r.czas)"); if ($t) { [void]$awarie.Add(@{ t = $t; m = [string]$r.moment; mod = [string]$r.modul; kod = [string]$r.kod; st = [string]$r.sterownik }) } } } } catch {}
    try {
        if (Test-Path $log) {
            foreach ($l in [IO.File]::ReadAllLines($log, [Text.Encoding]::UTF8)) {
                $mA = [regex]::Match($l, '^(\d{4}-\d\d-\d\d) \d\d:\d\d:\d\d\s+(?:Gra zamknięta . awaria gry \((?:[^,]+), moduł (?<mod>[^,]+), kod 0x(?<kod>\w+), (?<cz>\d\d:\d\d:\d\d)\)|Po wyjściu: awaria gry przy zamykaniu \((?:[^,]+), (?<cz2>\d\d:\d\d:\d\d)\))')
                if (-not $mA.Success) { continue }
                $cz = $(if ($mA.Groups['cz'].Success) { $mA.Groups['cz'].Value } else { $mA.Groups['cz2'].Value }); $t = & $msS ($mA.Groups[1].Value + ' ' + $cz); if (-not $t) { continue }
                if (@($awarie | Where-Object { [Math]::Abs([double]$_.t - $t) -lt 180000 }).Count) { continue }   # już w historii (±3 min)
                [void]$awarie.Add(@{ t = $t; m = $(if ($mA.Groups['cz2'].Success) { 'wyjscie' } else { '?' }); mod = $mA.Groups['mod'].Value; kod = $mA.Groups['kod'].Value; st = '' })
            }
        }
    } catch {}
    $awGrupy = @(); try {   # v46: awarie wg sygnatury (historia + starsze z dziennika trybu gry)
        $awW = @(Read-Awarie); $awDz = @($awarie | ForEach-Object { $tA = [DateTimeOffset]::FromUnixTimeMilliseconds([long]$_.t).LocalDateTime; if ($_.mod -and -not @($awW | Where-Object { [Math]::Abs(($_.t - $tA).TotalSeconds) -le 180 }).Count) { [pscustomobject]@{ t = $tA; moment = $(if ($_.m -eq '?') { '' } else { $_.m }); modul = $_.mod; kod = $_.kod; sygnatura = ''; winny = ''; mapa = ''; sek = '' } } })
        $awGrupy = @(Get-AwarieGrupy @($awW + $awDz) | Select-Object -First 12 | ForEach-Object { @{ ost = $_.ost.ToString('dd.MM.yyyy HH:mm'); n = $_.n; moment = $_.moment; lob = $(if ([string]$_.mapa -like '*frontend*') { 1 } else { $null }); min = @($_.sek | ForEach-Object { [Math]::Max(1, [int][Math]::Ceiling($_ / 60.0)) }); przyczyna = (Format-WinnyAwarii $_); stan = (Format-StanAwarii $_); szczeg = ((@($_.modul, $(if ($_.kod) { '0x' + $_.kod }), $(if ($_.syg -match '^([0-9A-F]{8})-') { $matches[1] })) | Where-Object { $_ }) -join ' · ') } })
    } catch {}
    $trybR = ''; try { $trybR = [string](Get-TrybGry) } catch {}
    $tagi = @{}; try { $tagi = Get-TagiSesji } catch {}   # v28
    $kompN = ''; try { $kompN = [string](Get-NazwaKomputera) } catch {}
    $maSl = $false; try { $maSl = [bool](Test-MaStarlink) -or [bool]@($sesje | Where-Object { $_.sl }).Count } catch {}   # v29
    $celE = '240 Hz'; try { $celE = [string](Get-EtykietaCelu) } catch {}
    $celN = 0; try { $celN = [int](Get-FpsLimit) } catch {}
    $jzR = 'pl'; $trR = $null; try { $jzR = [string](Get-JezykApp); $trR = Get-TrDaneJs } catch {}   # v29: język
    $kartaR = 'NVIDIA'; try { $kartaR = [string](Get-ProducentKarty) } catch {}   # v30
    $testy = @{ akt = $null; hist = @() }   # v31: testy A/B ustawień (Statystyki v34)
    try {
        $tA = Get-TestAB
        if ($tA) {
            $wA = $null; try { $wA = Get-WynikTestuAB $tA } catch {}
            $testy.akt = @{ start = ([string]$tA.start).Replace('T', ' ') -replace ':\d\d$', ''; nazwa = [string]$tA.nazwa; wynik = $(if ($wA -and $wA.gotowy) { [string]$wA.decyzja } else { '' }) }
            if ($wA) { foreach ($p in 'nA', 'nB', 'limA', 'limB', 'latA', 'latB', 'realA', 'realB') { $testy.akt[$p] = $wA.$p } }
        }
        if (Test-Path $histTestPath) {
            $testy.hist = @(Import-Csv $histTestPath -Delimiter ';' -Encoding UTF8 | ForEach-Object { @{ start = [string]$_.start; nazwa = [string]$_.nazwa; wynik = [string]$_.wynik; decyzja = [string]$_.decyzja
                nA = (ConvertTo-Liczba $_.mecze_a); nB = (ConvertTo-Liczba $_.mecze_b); limA = (ConvertTo-Liczba $_.lim_a); limB = (ConvertTo-Liczba $_.lim_b); latA = (ConvertTo-Liczba $_.lat_a); latB = (ConvertTo-Liczba $_.lat_b); realA = (ConvertTo-Liczba $_.real_a); realB = (ConvertTo-Liczba $_.real_b) } })
        }
    } catch {}
    $werd = @(); try { $werd = @(Get-WerdyktyZmian | ForEach-Object { @{ sk = $_.sk; n = $_.nazwa; t = $_.t.ToString('dd.MM HH:mm'); nA = $_.nA; nB = $_.nB; o = $_.ocena; on = $script:WerdyktNazwy[$_.ocena]; i = $_.inne; la = $(if ($_.lat) { [Math]::Round($_.lat.a, 1) }); lb = $(if ($_.lat) { [Math]::Round($_.lat.b, 1) }); ga = $(if ($_.lim) { [Math]::Round($_.lim.a) }); gb = $(if ($_.lim) { [Math]::Round($_.lim.b) }); pa = $(if ($_.prz) { [Math]::Round($_.prz.a, 1) }); pb = $(if ($_.prz) { [Math]::Round($_.prz.b, 1) }) } }) } catch {}   # v45
    $dane = @{ tryb = $trybR; awGrupy = @($awGrupy); werdykty = $werd; testy = $testy; karta = $kartaR; jezyk = $jzR; tr = $trR; komputer = $kompN; starlink = $maSl; cel = $celE; celN = $celN; wygenerowano = (Get-Date).ToString('dd.MM.yyyy HH:mm'); sesje = $sesje; serie = $serie; bench = $bench; wzorzec = $wz; mecze = $mecze; wersje = $wersje; meczeH = $meczeH; awarie = $awarie; tagi = $tagi }
    $sb = New-Object System.Text.StringBuilder 262144
    Add-Js $sb $dane

    $html = $szablon.Replace('/*__DANE__*/null', $sb.ToString())
    $ikU = 'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7'   # v23: ikona COD Godmode (pocisk) w nagłówku i na karcie
    try { $ikP = Join-Path $PSScriptRoot 'ikony\godmode_64.png'; if (Test-Path $ikP) { $ikU = 'data:image/png;base64,' + [Convert]::ToBase64String([IO.File]::ReadAllBytes($ikP)) } } catch {}
    $html = $html.Replace('__IKONA__', $ikU)
    if (-not (Test-Path $codDir)) { New-Item -ItemType Directory -Force -Path $codDir | Out-Null }
    for ($prZ = 0; ; $prZ++) { try { [IO.File]::WriteAllText($raportPath, $html, $utf8); break } catch [System.IO.IOException] { if ($prZ -ge 9) { throw }; Start-Sleep -Milliseconds 400 } catch { if ($prZ -ge 9 -or $_.Exception.InnerException -isnot [System.IO.IOException]) { throw }; Start-Sleep -Milliseconds 400 } }   # v50: plik chwilowo zajęty (drugi raport, antywirus)
    if ($Otworz) { if ($Kotwica) { Start-Process (Get-RaportSkok $Kotwica) } else { Start-Process $raportPath } }   # v26
} catch {
    Log ('Raport: błąd – ' + $_.Exception.Message)
}
