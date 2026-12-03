# Starlink_COD.ps1 – odczyt anteny Starlink w trakcie gry (v17, 14.11.2026, claude-opus-5-5).
# Antena 192.168.100.1:9200 (gRPC, tylko odczyt) przez Starlink\grpcurl.exe (GitHub fullstorydev/grpcurl 1.9.4, licencja MIT).
#   get_history – ostatnie 900 s co 1 s: utrata pakietów, opóźnienie do sieci Starlink, przerwy łącza satelitarnego;
#                 czytane co 5 min i na końcu sesji, zapis co sekundę do logi_lacza\starlink_RRRRMMDD_GGMM.csv (para do lacze_*.csv)
#   get_status  – przeszkody na niebie (procent czasu), alarmy anteny, stan aktualizacji anteny
# Dołączany (dot-source) przez Graj_COD.ps1. Brak grpcurl.exe albo anteny = funkcje zwracają $null, tryb gry działa dalej.

$script:slExe      = Join-Path $PSScriptRoot 'Starlink\grpcurl.exe'
$script:slHistPath = Join-Path $PSScriptRoot 'historia_starlink.csv'
$script:sl         = $null
$script:slIC       = [Globalization.CultureInfo]::InvariantCulture
$script:slUtf8     = New-Object System.Text.UTF8Encoding($false)

function Test-Starlink { Test-Path $script:slExe }

# Szybkie sprawdzenie, czy antena odpowiada (TCP 9200, 300 ms) – bez Starlinka nie czekamy na limity grpcurl; wynik pamiętany 60 s
$script:slOsiag = @{ ok = $null; kiedy = [datetime]::MinValue }
function Test-StarlinkAntena {
    if ($null -ne $script:slOsiag.ok -and ((Get-Date) - $script:slOsiag.kiedy).TotalSeconds -lt 60) { return $script:slOsiag.ok }
    $ok = $false; $c = New-Object System.Net.Sockets.TcpClient
    try { $ar = $c.BeginConnect('192.168.100.1', 9200, $null, $null); $ok = $ar.AsyncWaitHandle.WaitOne(300) -and $c.Connected } catch {} finally { try { $c.Close() } catch {} }
    $script:slOsiag.ok = $ok; $script:slOsiag.kiedy = Get-Date
    return $ok
}

function Invoke-StarlinkApi([string]$Metoda, [int]$Sek = 4) {
    if (-not (Test-Starlink) -or -not (Test-StarlinkAntena)) { return $null }
    try {
        $arg = '{\"' + $Metoda + '\":{}}'   # PowerShell 5.1: cudzysłowy dla programu zewnętrznego muszą być poprzedzone \
        $o = & $script:slExe -plaintext -max-time $Sek -d $arg 192.168.100.1:9200 SpaceX.API.Device.Device/Handle 2>$null | Out-String
        if ($LASTEXITCODE -ne 0 -or -not $o) { return $null }
        return ($o | ConvertFrom-Json)
    } catch { return $null }
}

$script:slAlarmy = @{ thermalThrottle = 'przegrzanie anteny (zwolnienie)'; thermalShutdown = 'przegrzanie anteny (wyłączenie)'; motorsStuck = 'silniki anteny zablokowane'
    mastNotNearVertical = 'antena przechylona'; slowEthernetSpeeds = 'wolny kabel anteny'; unexpectedLocation = 'nieoczekiwana lokalizacja'; isHeating = 'grzanie (topienie śniegu)'
    powerSupplyThermalThrottle = 'przegrzanie zasilacza'; lowerSignalThanPredicted = 'słabszy sygnał niż zwykle'; obstructionMapReset = 'mapa przeszkód zresetowana'; roaming = 'roaming' }
$script:slPrzyczyny = @{ OBSTRUCTED = 'przeszkoda'; NO_SCHEDULE = 'brak przydziału'; NO_SATS = 'brak satelity'; NO_DOWNLINK = 'brak sygnału z satelity'; NO_PINGS = 'brak odpowiedzi sieci'
    BOOTING = 'restart anteny'; STOWED = 'antena złożona'; THERMAL_SHUTDOWN = 'przegrzanie'; SLEEPING = 'uśpienie'; MOVING_WHILE_NOT_PERMITTED = 'ruch anteny'; CABLE_TEST = 'test kabla' }

function Get-StarlinkStatus {
    $j = Invoke-StarlinkApi 'get_status'; if (-not $j -or -not $j.dishGetStatus) { return $null }
    $d = $j.dishGetStatus
    $al = @(); if ($d.alerts) { $al = @($d.alerts.PSObject.Properties | Where-Object { $_.Value -eq $true } | ForEach-Object { if ($script:slAlarmy.ContainsKey($_.Name)) { $script:slAlarmy[$_.Name] } else { $_.Name } }) }
    $zasl = 0.0; if ($d.obstructionStats -and $null -ne $d.obstructionStats.fractionObstructed) { $zasl = [double]$d.obstructionStats.fractionObstructed * 100 }
    [pscustomobject]@{ przeszkody = $zasl; terazZasloniety = [bool]($d.obstructionStats -and $d.obstructionStats.currentlyObstructed); alarmy = $al
                       opozn = $(if ($null -ne $d.popPingLatencyMs) { [double]$d.popPingLatencyMs } else { $null }); utrata = $(if ($null -ne $d.popPingDropRate) { [double]$d.popPingDropRate } else { 0.0 })
                       aktualizacja = [string]$d.softwareUpdateState }
}

function Start-StarlinkSesja([datetime]$Start, [string]$CsvPath) {
    $script:sl = $null
    if (-not (Test-Starlink) -or -not $CsvPath) { return $false }
    $script:sl = @{ start = $Start; csv = $CsvPath; ostatni = $null; sek = 0; sumaDrop = 0.0; sekDrop = 0; sekCalk = 0
                    opozn = New-Object System.Collections.Generic.List[double]; przerwy = @{}; czytano = [datetime]::MinValue; udane = 0; bledy = 0 }
    try { [IO.File]::WriteAllText($CsvPath, "czas;utrata;opozn_ms`r`n", $script:slUtf8) } catch {}
    return $true
}

# Dopisuje nowe sekundy z bufora anteny (900 s); bez -Wymus najwyżej raz na 5 min
function Update-StarlinkSesja([switch]$Wymus) {
    $s = $script:sl; if (-not $s) { return }
    $teraz = Get-Date
    if (-not $Wymus -and ($teraz - $s.czytano).TotalSeconds -lt 300) { return }
    $s.czytano = $teraz
    $j = Invoke-StarlinkApi 'get_history' 6
    if (-not $j -or -not $j.dishGetHistory) { $s.bledy++; return }
    $h = $j.dishGetHistory; $cur = [long]$h.current; $drop = @($h.popPingDropRate); $lat = @($h.popPingLatencyMs); $N = $drop.Count
    if ($N -lt 1 -or $cur -lt 1) { $s.bledy++; return }
    $s.udane++
    $odSesji = [long][Math]::Floor(($teraz - $s.start).TotalSeconds)
    $pierwszy = $cur - [Math]::Min([long]$N, [Math]::Max([long]0, $odSesji))
    if ($null -ne $s.ostatni -and $s.ostatni -gt $pierwszy) { $pierwszy = $s.ostatni }
    $sb = New-Object System.Text.StringBuilder
    for ($c = $pierwszy; $c -lt $cur; $c++) {
        $i = [int]($c % $N); $d = 0.0; try { $d = [double]$drop[$i] } catch {}
        $t = $teraz.AddSeconds(-($cur - 1 - $c))
        $s.sek++; $s.sumaDrop += $d; if ($d -gt 0) { $s.sekDrop++ }; if ($d -ge 0.999) { $s.sekCalk++ }
        $lv = $null; try { if ($i -lt $lat.Count -and $null -ne $lat[$i] -and [double]$lat[$i] -gt 0 -and $d -lt 0.999) { $lv = [double]$lat[$i]; $s.opozn.Add($lv) } } catch {}
        [void]$sb.Append($t.ToString('HH:mm:ss')).Append(';').Append($d.ToString('0.###', $script:slIC).Replace('.', ',')).Append(';')
        if ($null -ne $lv) { [void]$sb.Append(([Math]::Round($lv, 1)).ToString($script:slIC).Replace('.', ',')) }
        [void]$sb.Append("`r`n")
    }
    $s.ostatni = $cur
    if ($sb.Length) { try { [IO.File]::AppendAllText($s.csv, $sb.ToString(), $script:slUtf8) } catch {} }
    # przerwy łącza satelitarnego: czas GPS (od 6.01.1980) w ns, minus 18 s sekund przestępnych
    $gps0 = New-Object DateTime 1980, 1, 6, 0, 0, 0, ([DateTimeKind]::Utc)
    foreach ($o in @($h.outages)) {
        if (-not $o -or -not $o.startTimestampNs) { continue }
        $k = [string]$o.startTimestampNs; if ($s.przerwy.ContainsKey($k)) { continue }
        try {
            $czas = $gps0.AddSeconds([double]$o.startTimestampNs / 1e9 - 18).ToLocalTime()
            if ($czas -lt $s.start) { continue }
            $pr = if ($o.cause) { [string]$o.cause } else { '' }
            $s.przerwy[$k] = [pscustomobject]@{ czas = $czas; s = [double]$o.durationNs / 1e9; przyczyna = $pr; zmiana = [bool]$o.didSwitch }
        } catch {}
    }
}

function Get-StarlinkPodsumowanie {
    $s = $script:sl; if (-not $s -or $s.sek -lt 30) { return $null }
    $st = $null; try { $st = Get-StarlinkStatus } catch {}
    $prz = @($s.przerwy.Values | Sort-Object czas)
    $przS = 0.0; foreach ($p in $prz) { $przS += $p.s }
    $grupy = @{}; foreach ($p in $prz) { $n = if ($p.przyczyna -and $script:slPrzyczyny.ContainsKey($p.przyczyna)) { $script:slPrzyczyny[$p.przyczyna] } elseif ($p.przyczyna) { $p.przyczyna.ToLower() } else { 'przełączenie satelity' }; $grupy[$n] = 1 + [int]$grupy[$n] }
    $przycz = (@($grupy.Keys | Sort-Object { -$grupy[$_] }) | ForEach-Object { "$_ $($grupy[$_])" }) -join ', '
    $op = @($s.opozn | Sort-Object); $op50 = $null; $op95 = $null
    if ($op.Count) { $op50 = $op[[int][Math]::Floor(($op.Count - 1) * 0.5)]; $op95 = $op[[int][Math]::Floor(($op.Count - 1) * 0.95)] }
    $utr = 100.0 * $s.sumaDrop / $s.sek
    $o = [pscustomobject]@{ sek = $s.sek; utrata = $utr; sekUtrata = $s.sekDrop; sekBezLacza = $s.sekCalk; przerwy = $prz.Count; przerwyS = $przS; przyczyny = $przycz
                            op50 = $op50; op95 = $op95; przeszkody = $(if ($st) { $st.przeszkody } else { $null }); alarmy = $(if ($st) { @($st.alarmy) -join ', ' } else { '' }); tekst = '' }
    $pl = [Globalization.CultureInfo]::GetCultureInfo('pl-PL')
    $o.tekst = ('Starlink w sesji: utrata pakietów {0}% ({1} s z utratą, {2} s bez łącza), przerwy łącza satelitarnego: {3}{4}, opóźnienie do sieci Starlink {5} ms (95%: {6} ms), przeszkody na niebie {7}{8}' -f `
        $utr.ToString('0.00', $pl), $s.sekDrop, $s.sekCalk, $prz.Count, $(if ($prz.Count) { ' (łącznie ' + $przS.ToString('0.0', $pl) + ' s; ' + $przycz + ')' } else { '' }),
        $(if ($null -ne $op50) { ([Math]::Round($op50)).ToString() } else { '?' }), $(if ($null -ne $op95) { ([Math]::Round($op95)).ToString() } else { '?' }),
        $(if ($null -ne $o.przeszkody) { $o.przeszkody.ToString('0.00', $pl) + '%' } else { '?' }), $(if ($o.alarmy) { '; ALARM: ' + $o.alarmy } else { '' }))
    return $o
}

function Save-StarlinkHistoria($P, [datetime]$Start, [datetime]$Koniec, [string]$PlikLacza) {
    if (-not $P) { return }
    $kol = 'data;start;koniec;plik_lacza;sekundy;utrata_proc;sek_utrata;sek_bez_lacza;przerwy;przerwy_s;przyczyny;opozn_p50;opozn_p95;przeszkody_proc;alarmy'
    try {
        if (-not (Test-Path $script:slHistPath)) { [IO.File]::WriteAllText($script:slHistPath, $kol + "`r`n", (New-Object System.Text.UTF8Encoding($true))) }
        $f = { param($v, $fmt) if ($null -eq $v) { '' } else { ([double]$v).ToString($fmt, $script:slIC).Replace('.', ',') } }
        $w = @($Start.ToString('yyyy-MM-dd'), $Start.ToString('HH:mm'), $Koniec.ToString('HH:mm'), $PlikLacza, $P.sek, (& $f $P.utrata '0.000'), $P.sekUtrata, $P.sekBezLacza,
               $P.przerwy, (& $f $P.przerwyS '0.0'), ([string]$P.przyczyny -replace ';', ','), (& $f $P.op50 '0'), (& $f $P.op95 '0'), (& $f $P.przeszkody '0.000'), ([string]$P.alarmy -replace ';', ','))
        [IO.File]::AppendAllText($script:slHistPath, ($w -join ';') + "`r`n", $script:slUtf8)
    } catch {}
}
