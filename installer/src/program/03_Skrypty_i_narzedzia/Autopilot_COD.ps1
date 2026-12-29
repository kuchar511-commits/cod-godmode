# Autopilot_COD.ps1 – Autopilot (jedna zmiana grafiki naraz, sprawdzana na zmianę A/B co sesję), Diagnoza (kto zawinił) i rady po aktualizacjach.
# Dołączany (dot-source) na końcu Statystyki_COD.ps1. Autor: claude-opus-5-6, 28.12.2026 (v1, COD Godmode 2.0.0)
# Autopilot: wyłączony do jednej zgody (główne okno → Autopilot). Zmienia wyłącznie wzorzec ustawień gry, zawsze przed startem gry i z kopią;
#      do gry wpisuje go dotychczasowa kontrola ustawień. Limit klatek, FOV, Reflex, cienie, tryb DLSS i generowanie klatek są nietykalne.
# Diagnoza: z dziennika Discorda czyta tylko wpisy o zerwaniu połączenia głosowego (za zgodą – diagDiscord); nic nie wysyła.

$apPath = Join-Path $PSScriptRoot 'autopilot.json'
$diagHistPath = Join-Path $PSScriptRoot 'historia_diagnoza.csv'   # v1.1: osobna nazwa – $diagPath to dziennik diagnostyki ze Statystyk
$diagCols = @('data', 'czas', 'rodzaj', 'tytul', 'opis', 'plik_lacza')
$script:apRajdy = 8            # rajdy na wariant
$script:apMin = 10             # rajd krótszy niż 10 min nie liczy się do testu
$script:apStale = @('^MaxFps', '^CapFps', '^NvidiaReflex', '^ShadowQuality', '^DLSSPerfMode', '^DLSSFrameGen', 'Fov', '^VSync')
$script:apLista = [ordered]@{
    model = @{ n = 'Model DLSS'; k = 'DLSSModelUI@0' }; czasteczki = @{ n = 'Cząsteczki'; k = 'ParticleQuality@0' }; modele = @{ n = 'Modele'; k = 'ModelQuality@0' }
    teren = @{ n = 'Teren'; k = 'TerrainQuality@0' }; swiatlo = @{ n = 'Oświetlenie otoczenia'; k = 'AmbientLightingQuality@0' }
}

# ---------------------------------------------------------------- stan
function Get-Autopilot {
    $o = [ordered]@{ wl = $false; zgoda = ''; lista = @($script:apLista.Keys); test = $null; info = ''; wgrze = @() }   # wgrze: wartości wpisane do gry w ostatniej sesji (kontrola nie liczy ich jako zmian gracza)
    try {
        if (Test-Path $apPath) {
            $j = [IO.File]::ReadAllText($apPath) | ConvertFrom-Json
            $o.wl = [bool]$j.wl; $o.zgoda = [string]$j.zgoda; $o.info = [string]$j.info; $o.test = $j.test; $o.wgrze = @(@($j.wgrze) | Where-Object { $_ -and $_.k })
            if ($null -ne $j.lista) { $o.lista = @(@($j.lista) | ForEach-Object { [string]$_ } | Where-Object { $_ }) }
        }
    } catch {}
    return [pscustomobject]$o
}
function Save-Autopilot($S) { [IO.File]::WriteAllText($apPath, ($S | ConvertTo-Json -Depth 6), $statUtf8) }
function Get-ApWersje {   # gra, sterownik i Windows z historii wersji – zmiana w trakcie testu zaczyna go od nowa
    $w = @(); try { $h = @(Import-Csv $histWersjiPath -Delimiter ';' -Encoding UTF8); foreach ($sk in 'gra', 'sterownik', 'windows') { $x = @($h | Where-Object { $_.skladnik -eq $sk }) | Select-Object -Last 1; if ($x) { $w += ($sk + '=' + [string]$x.wersja) } } } catch {}
    try { $w += ('fg=' + (Get-FgTeraz)) } catch {}   # v1.1: zmiana generatora klatek też zaczyna test od nowa
    return ($w -join '|')
}
# ---------------------------------------------------------------- wzorzec (podmiana samej wartości – reszta pliku zostaje co do znaku)
function Get-ApWzorzec { try { $b = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'COD_wzorzec.json')); return $b } catch { return '' } }
function Get-ApWartosc([string]$Tekst, [string]$Klucz) { $m = [regex]::Match($Tekst, '"' + [regex]::Escape($Klucz) + '"\s*:\s*"([^"]*)"'); if ($m.Success) { return $m.Groups[1].Value }; return $null }
function Set-ApWariant($Zmiany, [string]$War) {   # '' = bez zmian · 'zmienione' · 'reczna' (wartość spoza testu – nie ruszam)
    $p = Join-Path $PSScriptRoot 'COD_wzorzec.json'; $by = [IO.File]::ReadAllBytes($p); $bom = ($by.Length -ge 3 -and $by[0] -eq 239 -and $by[1] -eq 187 -and $by[2] -eq 191)
    $t = $statUtf8.GetString($by); if ($bom) { $t = $t.Substring(1) }; $t0 = $t
    foreach ($z in @($Zmiany)) {
        $j = Get-ApWartosc $t ([string]$z.k); if ($j -cne [string]$z.a -and $j -cne [string]$z.b) { return 'reczna' }
        $cel = $(if ($War -eq 'B') { [string]$z.b } else { [string]$z.a }); if ($j -ceq $cel) { continue }
        $m = [regex]::Match($t, '"' + [regex]::Escape([string]$z.k) + '"\s*:\s*"([^"]*)"'); $t = $t.Substring(0, $m.Groups[1].Index) + $cel + $t.Substring($m.Groups[1].Index + $m.Groups[1].Length)
    }
    if ($t -ceq $t0) { return '' }
    $null = $t | ConvertFrom-Json   # tylko poprawny plik
    [IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($bom))); return 'zmienione'
}
# ---------------------------------------------------------------- kolejka
function Get-ApKolejka([int]$Ile = 3) {   # karta ma zapas → ładniejszy obraz, karta na limicie → lżejsze ustawienia; to samo nie częściej niż co 60 dni
    $S = Get-Autopilot; $wyn = New-Object System.Collections.Generic.List[object]
    $txt = ''; try { $txt = [IO.File]::ReadAllText($cfgGryPath) } catch { return @() }
    $wz = Get-ApWzorzec; if (-not $wz) { return @() }
    $bezT = ((Get-FpsLimit) -eq $script:CelBezFg)   # v1.1: bez generatora klatek celem jest więcej prawdziwych klatek
    $mec = @(Read-MeczeHistoria | Where-Object { $_.bez -eq $bezT -and $_.t -ge (Get-Date).AddDays(-30) -and $_.min -ge $script:apMin } | Select-Object -Last 10); if ($mec.Count -lt 3) { return @() }
    $gu = Get-Mediana @($mec | ForEach-Object { $_.gu95 }); $li = Get-Mediana @($mec | ForEach-Object { $_.lim })
    $szybciej = ($bezT -or ($null -ne $gu -and $gu -ge 30) -or ($null -ne $li -and $li -lt 50))
    $byly = @{}; try { if (Test-Path $histTestPath) { foreach ($h in @(Import-Csv $histTestPath -Delimiter ';' -Encoding UTF8)) { $tk = $null; try { $tk = [datetime]::ParseExact([string]$h.koniec, 'yyyy-MM-dd HH:mm', $statIc) } catch {}; if ($tk -and $tk -ge (Get-Date).AddDays(-60)) { foreach ($z in ([string]$h.zmiany -split ', ')) { if ($z -match '^(.+?)=.*→(.+)$') { $byly[$matches[1] + '=' + $matches[2]] = $true } } } } } } catch {}
    $kol = $(if ($bezT -and ($null -eq $gu -or $gu -lt 30)) { @('modele', 'teren', 'czasteczki', 'swiatlo', 'model') } elseif ($szybciej) { @('model', 'swiatlo', 'teren', 'modele', 'czasteczki') } else { @('czasteczki', 'modele', 'teren', 'swiatlo') })
    foreach ($id in $kol) {
        if (@($S.lista) -notcontains $id) { continue }
        $d = $script:apLista[$id]; $jest = Get-ApWartosc $wz $d.k; $o = Get-OpcjeKlucza $txt $d.k; if (-not $jest -or -not $o) { continue }
        if (@($script:apStale | Where-Object { $d.k -match $_ }).Count) { continue }
        $i = [array]::IndexOf($o.opcje, $jest); if ($i -lt 0) { continue }
        if ($id -eq 'model') { if ($jest -ne 'TRANSFORMER' -or $o.opcje -notcontains 'CNN') { continue }; $cel = 'CNN' }
        else { $n = $i + $(if ($szybciej) { -1 } else { 1 }); if ($n -lt 0 -or $n -ge $o.opcje.Count) { continue }; $cel = $o.opcje[$n] }
        if ($byly[$d.k + '=' + $cel]) { continue }
        $wyn.Add([pscustomobject]@{ id = $id; nazwa = ($d.n + ': ' + $jest + ' → ' + $cel); kierunek = $(if ($szybciej) { 'szybciej' } else { 'ladniej' }); zmiany = @([pscustomobject]@{ k = $d.k; a = $jest; b = $cel })
            opis = $(if ($szybciej) { 'lżej dla karty – więcej klatek albo niższe opóźnienie' } else { 'ładniejszy obraz, jeśli nic nie kosztuje' }) })
        if ($wyn.Count -ge $Ile) { break }
    }
    return $wyn.ToArray()
}
# ---------------------------------------------------------------- wynik
function Get-ApGrupy($T) {
    $pl = @{}; foreach ($x in @($T.sesje)) { if ($x -and $x.plik) { $pl[[string]$x.plik] = [string]$x.war } }
    $A = New-Object System.Collections.Generic.List[object]; $B = New-Object System.Collections.Generic.List[object]
    foreach ($m in @(Read-MeczeHistoria)) { if ($m.min -ge $script:apMin -and $pl.ContainsKey($m.plik)) { if ($pl[$m.plik] -eq 'B') { $B.Add($m) } else { $A.Add($m) } } }
    return @{ a = $A.ToArray(); b = $B.ToArray() }
}
function Get-ApSrednia($L, [string]$P) { $v = @(@($L) | Where-Object { $_ -and $null -ne $_.$P } | ForEach-Object { [double]$_.$P }); if (-not $v.Count) { return $null }; return ($v | Measure-Object -Average).Average }
function Get-ApWynik($T, $Grupy = $null) {   # decyzja: '' (za wcześnie) | zostaw | cofnij
    if (-not $T) { return $null }
    $g = $(if ($Grupy) { $Grupy } else { Get-ApGrupy $T }); $nA = @($g.a).Count; $nB = @($g.b).Count
    $w = [ordered]@{ nA = $nA; nB = $nB; cel = 2 * $script:apRajdy; decyzja = ''; powod = '' }
    foreach ($p in 'lat', 'lim', 'real', 'gu95') { $w[$p + 'A'] = Get-ApSrednia $g.a $p; $w[$p + 'B'] = Get-ApSrednia $g.b $p }
    $w.p50wA = Get-ApSrednia @($g.a | Where-Object { $_.wmin -ge 5 }) 'p50w'; $w.p50wB = Get-ApSrednia @($g.b | Where-Object { $_.wmin -ge 5 }) 'p50w'
    $rz = { param($p) if ($null -ne $w[$p + 'A'] -and $null -ne $w[$p + 'B']) { $w[$p + 'B'] - $w[$p + 'A'] } else { 0.0 } }
    $bezG = [bool](@(@($g.a) + @($g.b) | Where-Object { $_ -and $_.bez }).Count); $dReal = $(if ($bezG) { & $rz 'real' } else { 0.0 })   # v1.1
    $dLim = & $rz 'lim'; $dLat = & $rz 'lat'; $dP = & $rz 'p50w'
    # wyraźnie gorzej – koniec przed czasem
    if ($nA -ge 1 -and $nB -ge 1 -and $dLim -le -40) { $w.decyzja = 'cofnij'; $w.powod = 'wyraźnie mniej czasu na limicie klatek' }
    elseif ($nA -ge 3 -and $nB -ge 3 -and $dLim -le -20) { $w.decyzja = 'cofnij'; $w.powod = 'mniej czasu na limicie klatek' }
    elseif ($nA -ge 3 -and $nB -ge 3 -and $dLat -ge 3) { $w.decyzja = 'cofnij'; $w.powod = 'wyraźnie wyższe opóźnienie' }
    elseif ($nA -ge $script:apRajdy -and $nB -ge $script:apRajdy) {
        $tLat = Get-Welch @($g.a | ForEach-Object { $_.lat }) @($g.b | ForEach-Object { $_.lat }); $tLim = Get-Welch @($g.a | ForEach-Object { $_.lim }) @($g.b | ForEach-Object { $_.lim }); $tReal = $(if ($bezG) { Get-Welch @($g.a | ForEach-Object { $_.real }) @($g.b | ForEach-Object { $_.real }) } else { $null })
        $pew = { param($x) [bool]($x -and [Math]::Abs($x.t) -ge 2) }
        if ($dP -ge 3) { $w.decyzja = 'cofnij'; $w.powod = 'więcej przycięć w walce' }
        elseif ($dLat -ge 0.5 -and (& $pew $tLat)) { $w.decyzja = 'cofnij'; $w.powod = 'wyższe opóźnienie' }
        elseif ($dLim -le -4 -and (& $pew $tLim)) { $w.decyzja = 'cofnij'; $w.powod = 'mniej czasu na limicie klatek' }
        elseif ($dReal -le -3 -and (& $pew $tReal)) { $w.decyzja = 'cofnij'; $w.powod = 'mniej prawdziwych klatek' }
        elseif ([string]$T.kierunek -eq 'ladniej') {
            if ($dLat -lt 1 -and $dLim -gt -6) { $w.decyzja = 'zostaw'; $w.powod = 'ładniejszy obraz bez straty' } else { $w.decyzja = 'cofnij'; $w.powod = 'możliwa strata – zostaje stare' }
        }
        elseif ($dLat -le -0.5 -and (& $pew $tLat)) { $w.decyzja = 'zostaw'; $w.powod = 'niższe opóźnienie' }
        elseif ($dReal -ge 3 -and (& $pew $tReal)) { $w.decyzja = 'zostaw'; $w.powod = 'więcej prawdziwych klatek' }
        elseif ($dLim -ge 4 -and (& $pew $tLim)) { $w.decyzja = 'zostaw'; $w.powod = 'więcej czasu na limicie klatek' }
        else { $w.decyzja = 'cofnij'; $w.powod = 'bez wyraźnej różnicy – zostaje stare' }
    }
    return [pscustomobject]$w
}
# ---------------------------------------------------------------- przebieg
function Stop-ApTest([string]$Decyzja, [string]$Powod, $W = $null) {   # zostaw / cofnij / przerwany – wzorzec, historia, porządek
    $S = Get-Autopilot; $T = $S.test; if (-not $T) { return }
    $rz = Set-ApWariant $T.zmiany $(if ($Decyzja -eq 'zostaw') { 'B' } else { 'A' })
    if ($rz -eq 'reczna') { $Powod = 'ustawienie zmienione ręcznie – zostaje Twoje' }
    if (-not $W) { try { $W = Get-ApWynik $T } catch {} }
    $f = { param($v) if ($null -eq $v) { '' } else { ([string][Math]::Round([double]$v, 1)).Replace('.', ',') } }
    $r = @{ start = (([string]$T.start).Replace('T', ' ') -replace ':\d\d$', ''); koniec = (Get-Date).ToString('yyyy-MM-dd HH:mm'); nazwa = ('Autopilot: ' + [string]$T.nazwa); zmiany = ((@($T.zmiany) | ForEach-Object { "$($_.k)=$($_.a)→$($_.b)" }) -join ', ')
            decyzja = $(switch ($Decyzja) { 'zostaw' { 'zostawiony' } 'cofnij' { 'cofnięty' } default { 'przerwany' } }); wynik = $Powod }
    if ($W) { $r.mecze_a = $W.nA; $r.mecze_b = $W.nB; foreach ($p in 'lim', 'lat', 'real', 'gu95', 'p50w') { $r[$p + '_a'] = & $f $W.($p + 'A'); $r[$p + '_b'] = & $f $W.($p + 'B') } }
    try { Write-CsvRow $histTestPath $testCols $r } catch {}
    $S.test = $null; $S.info = ([string]$T.nazwa + ' – ' + $r.decyzja + ': ' + $Powod); Save-Autopilot $S
    Stat-Log ('Autopilot: ' + $S.info + $(if ($W) { " (rajdy: $($W.nA) A, $($W.nB) B)" } else { '' }))
}
function Set-ApWlacz([bool]$Wl) {   # zgoda albo wstrzymanie; wstrzymany = w grze zostają stare ustawienia
    $S = Get-Autopilot; $S.wl = $Wl; if ($Wl -and -not $S.zgoda) { $S.zgoda = (Get-Date).ToString('s') }
    if (-not $Wl -and $S.test) { try { [void](Set-ApWariant $S.test.zmiany 'A') } catch {}; $S.test.sesje = @(@($S.test.sesje) | Where-Object { $_ -and $_.plik }) }
    Save-Autopilot $S; Stat-Log ('Autopilot: ' + $(if ($Wl) { 'włączony' } else { 'wstrzymany' + $(if ($S.test) { ' – w grze zostają stare ustawienia' } else { '' }) }))
}
function Set-ApDozwolone([string]$Id, [bool]$Wl) {
    $S = Get-Autopilot; $l = @(@($S.lista) | Where-Object { $_ -and $_ -ne $Id }); if ($Wl) { $l += $Id }; $S.lista = $l
    if (-not $Wl -and $S.test -and [string]$S.test.id -eq $Id) { Save-Autopilot $S; Stop-ApTest 'przerwany' 'ustawienie wyjęte z listy'; return }
    Save-Autopilot $S
}
function Invoke-ApPrzedGra {   # tryb gry, przed kontrolą ustawień (gra zamknięta): wariant na tę sesję
    try {
        $S = Get-Autopilot; if (@($S.wgrze).Count) { $S.wgrze = @(); Save-Autopilot $S }; if (-not $S.wl -or (Get-TestAB)) { return '' }
        if (-not $S.test) {
            $k = @(Get-ApKolejka 1); if (-not $k.Count) { return '' }
            $kd = Join-Path $PSScriptRoot '_kopie_zapasowe'; if (-not (Test-Path $kd)) { New-Item -ItemType Directory -Force -Path $kd | Out-Null }
            $kop = 'COD_wzorzec.json.backup_' + (Get-Date).ToString('yyyyMMdd_HHmmss') + '_autopilot'; Copy-Item (Join-Path $PSScriptRoot 'COD_wzorzec.json') (Join-Path $kd $kop) -Force
            $S.test = [pscustomobject]@{ id = $k[0].id; nazwa = $k[0].nazwa; kierunek = $k[0].kierunek; zmiany = @($k[0].zmiany); start = (Get-Date).ToString('s'); kopia = $kop; wersje = (Get-ApWersje); sesje = @() }
            Stat-Log ('Autopilot: nowy test – ' + $S.test.nazwa)
        }
        $T = $S.test; $wer = Get-ApWersje
        if ($wer -and [string]$T.wersje -ne $wer) { $T.wersje = $wer; if (@($T.sesje).Count) { $T.sesje = @(); Stat-Log 'Autopilot: aktualizacja gry, sterownika lub Windows – test liczony od nowa' } }
        $T.sesje = @(@($T.sesje) | Where-Object { $_ -and $_.plik }); $g = Get-ApGrupy $T; $nA = @($g.a).Count; $nB = @($g.b).Count
        $ost = $(if (@($T.sesje).Count) { [string]@($T.sesje)[-1].war } else { 'B' })
        $war = $(if ($nB -lt $nA) { 'B' } elseif ($nA -lt $nB) { 'A' } elseif ($ost -eq 'A') { 'B' } else { 'A' })
        $rz = Set-ApWariant $T.zmiany $war
        if ($rz -eq 'reczna') { Save-Autopilot $S; Stop-ApTest 'przerwany' 'ustawienie zmienione ręcznie'; return '' }
        $T.sesje = @($T.sesje) + @([pscustomobject]@{ plik = ''; war = $war; czas = (Get-Date).ToString('s') }); $S.wgrze = @($T.zmiany | ForEach-Object { [pscustomobject]@{ k = [string]$_.k; w = $(if ($war -eq 'B') { [string]$_.b } else { [string]$_.a }) } }); Save-Autopilot $S
        Stat-Log ("Autopilot: ta sesja = wariant $war (" + (@($T.zmiany | ForEach-Object { [string]$_.k + ' = ' + $(if ($war -eq 'B') { $_.b } else { $_.a }) }) -join ', ') + ") · rajdy dotąd: $nA A, $nB B")
        return $war
    } catch { Stat-Log ('Autopilot: ' + $_.Exception.Message); return '' }
}
function Complete-ApSesja([string]$Plik) {   # po sesji: rajdy przypisane do wariantu, decyzja bez klikania
    try {
        $S = Get-Autopilot; if (-not $S.test -or -not $Plik) { return }
        $l = @($S.test.sesje); if (-not $l.Count -or $l[-1].plik) { return }
        $l[-1].plik = $Plik; Save-Autopilot $S
        $w = Get-ApWynik $S.test
        Stat-Log ("Autopilot: $($S.test.nazwa) – rajdy $([Math]::Min($w.nA + $w.nB, $w.cel)) z $($w.cel)" + $(if ($w.nA -and $w.nB) { ' · opóźnienie A ' + (Format-Ms $w.latA) + ' / B ' + (Format-Ms $w.latB) + ' ms' } else { '' }))
        if ($w.decyzja) { Stop-ApTest $w.decyzja $w.powod $w }
    } catch { Stat-Log ('Autopilot: ' + $_.Exception.Message) }
}
function Get-ApPostep {   # karta w panelu przy zegarze i na stronie Start; $null = nic nie trwa
    $S = Get-Autopilot; if (-not $S.wl -or -not $S.test) { return $null }
    $w = Get-ApWynik $S.test; $n = [Math]::Min($w.nA, $script:apRajdy) + [Math]::Min($w.nB, $script:apRajdy)
    return [pscustomobject]@{ nazwa = [string]$S.test.nazwa; n = $n; cel = $w.cel; f = [Math]::Min(1.0, $n / [double]$w.cel); wynik = $w; test = $S.test }
}

# ---------------------------------------------------------------- Diagnoza
function Read-GlosDiscord([datetime]$Od, [datetime]$Do, [string]$Kat = '') {   # tylko chwile zerwania połączenia głosowego; żadnych treści, nazw ani kont
    $wyn = New-Object System.Collections.Generic.List[datetime]
    if (-not $Kat) { $Kat = Join-Path $env:LOCALAPPDATA 'Discord\phoenix\logs' }
    if (-not (Test-Path $Kat)) { return @() }
    foreach ($f in @(Get-ChildItem $Kat -Filter 'discord-desktop.log*' -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $Od -and $_.Length -gt 0 })) {
        $fs = $null; $sr = $null
        try {
            $fs = New-Object IO.FileStream($f.FullName, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete'); $sr = New-Object IO.StreamReader($fs)
            while ($null -ne ($ln = $sr.ReadLine())) {
                if (-not $ln.Contains('gateway closed') -or $ln.IndexOf('voice', [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
                $m = [regex]::Match($ln, '"timestamp":"([^"]+)"'); if (-not $m.Success) { continue }
                $t = [datetime]::MinValue; if ([datetime]::TryParse($m.Groups[1].Value, $statIc, [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$t) -and $t -ge $Od -and $t -le $Do) { $wyn.Add($t) }
            }
        } catch {} finally { if ($sr) { $sr.Dispose() } elseif ($fs) { $fs.Dispose() } }
    }
    return @($wyn.ToArray() | Sort-Object)
}
function Read-Diagnoza { if (-not (Test-Path $diagHistPath)) { return @() }; try { return @(Import-Csv $diagHistPath -Delimiter ';' -Encoding UTF8 | Where-Object { [string]$_.data -match '^\d{4}-\d\d-\d\d$' } | ForEach-Object { try { $_ | Add-Member -NotePropertyName t -NotePropertyValue ([datetime]::ParseExact("$($_.data) $($_.czas)", 'yyyy-MM-dd HH:mm', $statIc)) -PassThru } catch {} }) } catch { return @() } }
function Add-Diagnoza([datetime]$T, [string]$Rodzaj, [string]$Tytul, [string]$Opis, [string]$Plik) {
    if (@(Read-Diagnoza | Where-Object { $_.rodzaj -eq $Rodzaj -and $_.plik_lacza -eq $Plik -and $_.plik_lacza }).Count) { return }
    Write-CsvRow $diagHistPath $diagCols @{ data = $T.ToString('yyyy-MM-dd'); czas = $T.ToString('HH:mm'); rodzaj = $Rodzaj; tytul = $Tytul; opis = $Opis; plik_lacza = $Plik }
    Stat-Log ('Diagnoza: ' + $Tytul + ' – ' + $Opis)
}
function Get-DiagGlos($Czasy) {   # co najmniej 2 zerwania w 5 minut = rwał dźwięk; pojedyncze (np. wyjście z kanału) pomijane
    $c = @(@($Czasy) | Where-Object { $_ }); $naj = $null   # v1.1: sesja bez żadnego zerwania (pusty wynik)
    for ($i = 0; $i -lt $c.Count; $i++) { $q = @($c | Where-Object { $_ -ge $c[$i] -and $_ -le $c[$i].AddMinutes(5) }); if ($q.Count -ge 2 -and (-not $naj -or $q.Count -gt $naj.n)) { $naj = @{ n = $q.Count; od = $q[0]; do = $q[-1] } } }
    return $naj
}
function Update-DiagnozaSesji([datetime]$Start, [datetime]$Koniec, [string]$Plik, $Net, $Klatki, $Zwalnia) {
    try {
        if ([bool](Get-UstawieniaTrybu).diagDiscord) {
            $g = Get-DiagGlos (Read-GlosDiscord $Start $Koniec)
            if ($g) { Add-Diagnoza $g.od 'discord' 'Dźwięk na Discordzie rwał – serwer głosowy Discorda' ("$($g.n) zerwania połączenia od $($g.od.ToString('HH:mm')) do $($g.do.ToString('HH:mm')). " + $(if ($Net -and [int]$Net.outages -eq 0) { 'Twoje łącze było w normie. ' } else { '' }) + 'Pomaga zmiana regionu kanału.') $Plik }
        }
    } catch { Stat-Log ('Diagnoza (Discord): ' + $_.Exception.Message) }
    try {
        if ($Net -and [int]$Net.outages -gt 0 -and [double]$Net.outSec -ge 3) {
            $lok = ([double]$Net.outGw -gt 0)
            Add-Diagnoza $Start 'lacze' $(if ($lok) { 'Przerwa w łączu – kabel, router lub zasilanie anteny' } else { 'Przerwa w łączu – po stronie dostawcy' }) ("$([int]$Net.outages) " + (Get-Odmiana ([int]$Net.outages) 'przerwa' 'przerwy' 'przerw') + ", razem $([int][Math]::Round([double]$Net.outSec)) s. " + $(if ($lok) { 'Lokalna sieć też nie odpowiadała.' } else { 'Lokalna sieć odpowiadała.' })) $Plik
        }
        if ($Zwalnia) { $zt = [string]$Zwalnia.tekst; Add-Diagnoza $Start 'karta' 'Karta zwalniała z gorąca' ($zt.Substring(0, 1).ToUpper() + $zt.Substring(1) + '. ' + ([string]$Zwalnia.rada).Substring(0, 1).ToUpper() + ([string]$Zwalnia.rada).Substring(1) + '.') $Plik }
        if ($Klatki) {
            $oP = Get-PrzycOcena $Klatki
            if ($oP -and $oP.gdzie -eq 'w walce' -and $oP.warn) {
                $nz = [ordered]@{ tlo = 'program w tle'; gpu = 'karta na 95–100%'; moc = 'limit mocy karty'; cpu = 'procesor na 95–100%'; ping = 'skoki pingu'; dpc = 'sterowniki (przerwania)' }; $kto = 'silnik gry albo doczytywanie mapy'
                if ($Klatki.przyczM) { $pk = @($nz.Keys | Sort-Object { - [int]$Klatki.przyczM[$_] })[0]; if ([int]$Klatki.przyczM[$pk] -ge [Math]::Max(1, [Math]::Ceiling([int]$oP.n * 0.4))) { $kto = $nz[$pk] } }
                Add-Diagnoza $Start 'przyciecia' ('Przycięcia w walce – ' + $kto) ("$($oP.n) " + (Get-Odmiana ([int]$oP.n) 'przycięcie' 'przycięcia' 'przycięć') + ' w ' + [int]$oP.min + ' min walki.') $Plik
            }
        }
    } catch { Stat-Log ('Diagnoza: ' + $_.Exception.Message) }
}
function Get-DiagnozaLista([int]$Dni = 14, [int]$Ile = 20) {   # zdarzenia z przyczyną, najnowsze pierwsze: @{ t; tytul; opis; st }
    $od = (Get-Date).Date.AddDays(-$Dni + 1); $wyn = New-Object System.Collections.Generic.List[object]
    foreach ($x in @(Read-Diagnoza | Where-Object { $_.t -ge $od })) { $wyn.Add([pscustomobject]@{ t = $x.t; tytul = [string]$x.tytul; opis = [string]$x.opis; st = $(if ($x.rodzaj -eq 'discord') { 'info' } else { 'warn' }) }) }
    try {
        $aw = @(Read-Awarie); $gr = @{}; foreach ($g in @(Get-AwarieGrupy $aw)) { $gr[[string]$g.syg] = $g }; $lp = @{}
        foreach ($a in @($aw | Sort-Object t)) {
            $s = $(if ($a.sygnatura) { [string]$a.sygnatura } else { "$($a.modul) $($a.kod)" }); $lp[$s] = [int]$lp[$s] + 1; if ($a.t -lt $od) { continue }
            $g = $gr[$s]; $win = $(if ($g) { [string]$g.winny } else { [string]$a.winny })
            $kto = switch ($win) { 'gra' { 'błąd gry' } 'sterownik' { 'sterownik albo karta' } 'program' { 'obcy program: ' + [string]$a.modul } default { 'przyczyna nieznana' } }
            $gdz = switch ([string]$a.moment) { 'mecz' { 'w meczu' } 'start' { 'przy starcie' } 'wyjscie' { 'przy wyjściu' } default { 'w lobby' } }
            $wyn.Add([pscustomobject]@{ t = $a.t; tytul = ("Gra wywaliła się $gdz – $kto" + $(if ($lp[$s] -ge 2) { ", $($lp[$s]). raz ten sam" } else { '' })); st = $(if ($win -eq 'gra') { 'info' } else { 'warn' })
                opis = $(if ($win -eq 'gra') { 'Nie sterownik ani karta. ' } else { '' }) + $(if ($g) { $q = Format-StanAwarii $g; $q.Substring(0, 1).ToUpper() + $q.Substring(1) + '.' } else { '' }) })
        }
    } catch {}
    return @($wyn.ToArray() | Sort-Object t -Descending | Select-Object -First $Ile)
}
# Strażnik aktualizacji: werdykt „przed i po” z radą
function Get-RadyAktualizacji {
    $wyn = @()
    foreach ($w in @(Get-WerdyktyZmian | Where-Object { @('sterownik', 'gra', 'windows') -contains $_.sk } | Sort-Object t -Descending)) {
        $rada = switch ($w.ocena) {
            'gorzej' { switch ($w.sk) { 'sterownik' { 'Wróć do poprzedniego sterownika' } 'windows' { 'Rozważ odinstalowanie aktualizacji w Windows Update' } default { 'Poczekaj na kolejną aktualizację gry' } } }
            'mieszane' { 'Zostaw, sprawdzam dalej' } 'malo' { 'Sprawdzam: ' + [Math]::Min(5, $w.nB) + ' z 5 meczów' } default { 'Zostaw' } }
        $wyn += [pscustomobject]@{ t = $w.t; nazwa = [string]$w.nazwa; ocena = $(if ($w.ocena -eq 'malo') { 'za wcześnie' } else { $script:WerdyktNazwy[$w.ocena] }); opis = [string]$w.opis; rada = $rada; st = $(switch ($w.ocena) { 'gorzej' { 'warn' } 'lepiej' { 'ok' } 'bez' { 'ok' } default { 'info' } }) }
    }
    return $wyn
}
