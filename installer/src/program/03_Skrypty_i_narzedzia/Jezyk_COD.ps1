# Jezyk_COD.ps1 – język interfejsu COD Godmode: polski albo angielski (Ustawienia → Ogólne → Język; „auto” = wybór z instalatora,
# a bez niego język Windows). Tłumaczenie w warstwie wyświetlania: logika, pliki danych i dzienniki zostają po polsku, a teksty
# pokazywane użytkownikowi (panele, nakładka, ikona, menu, powiadomienia, Ustawienia, raport) przechodzą przez Tr.
# Słownik: dokładne teksty + wzorce (wyrażenia regularne, wspólne z raportem w JavaScript) + teksty złożone z części „ · ”.
# Autor: claude-opus-5-5, 02.12.2026 (v1, COD Godmode 1.16.0)

$script:jezykApp = $null; $script:TrDok = $null; $script:TrDokI = $null; $script:TrWz = $null; $script:TrFr = $null; $script:TrPam = $null
if ($null -eq $script:TrZbieraj) { $script:TrZbieraj = ($env:COD_TR_ZBIERAJ -eq '1') }   # testy: zbieranie tekstów bez tłumaczenia
$script:TrBrak = New-Object 'System.Collections.Generic.HashSet[string]'

function Get-JezykApp {   # 'pl' | 'en'
    if ($script:jezykApp) { return $script:jezykApp }
    $j = 'auto'
    try {
        if (Get-Command Get-UstawieniaTrybu -ErrorAction SilentlyContinue) { $j = [string](Get-UstawieniaTrybu).jezyk }
        else { $p = Join-Path $PSScriptRoot 'tryb_gry_ustawienia.json'; if (Test-Path $p) { $x = ([IO.File]::ReadAllText($p) | ConvertFrom-Json).jezyk; if ($x) { $j = [string]$x } } }
    } catch {}
    if ($j -ne 'pl' -and $j -ne 'en') {   # wybór w instalatorze; 1.19.2: rejestr przez .NET, Get-ItemProperty zapasowo
        $r = ''; try { $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\COD_Godmode'); if ($k) { try { $r = [string]$k.GetValue('Jezyk') } finally { $k.Close() } } } catch {}
        if (-not $r) { try { $r = [string](Get-ItemProperty 'HKCU:\Software\COD_Godmode' -ErrorAction Stop).Jezyk } catch {} }
        if ($r -eq 'pl' -or $r -eq 'en') { $j = $r }
    }
    if ($j -ne 'pl' -and $j -ne 'en') { $j = $(if ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -eq 'pl') { 'pl' } else { 'en' }) }
    $script:jezykApp = $j; return $j
}
function Reset-JezykApp { $script:jezykApp = $null; $script:trybGryApp = $null; $script:TrPam = $null; $script:TrDok = $null }   # po zmianie w Ustawieniach
# v2 (1.33.0): tryb, w który gra użytkownik (Ustawienia → Ogólne): dmz | wz | mp | '' (różne). W DMZ mecz = rajd – odmiana tylko przy
# wyświetlaniu, dzienniki i pliki danych zostają bez zmian. Nazwa gry „MP / WARZONE” → wybrany tryb. Ta sama reguła w raporcie (JS).
$script:trybGryApp = $null
function Get-TrybGry {
    if ($null -ne $script:trybGryApp) { return $script:trybGryApp }
    $x = ''
    try {
        if (Get-Command Get-UstawieniaTrybu -ErrorAction SilentlyContinue) { $x = [string](Get-UstawieniaTrybu).trybGry }
        else { $p = Join-Path $PSScriptRoot 'tryb_gry_ustawienia.json'; if (Test-Path $p) { $x = [string]([IO.File]::ReadAllText($p) | ConvertFrom-Json).trybGry } }
    } catch {}
    if (@('dmz', 'wz', 'mp') -notcontains $x) { $x = '' }
    $script:trybGryApp = $x; return $x
}
$script:TrTrybNazwa = @{ dmz = 'DMZ'; wz = 'WARZONE'; mp = 'MULTIPLAYER' }
$script:TrTrybLobby = @{ dmz = 'typowe dla dużej mapy DMZ z botami'; mp = 'typowe dla dużych map' }
$script:TrMiejscownik = New-Object System.Text.RegularExpressions.Regex '((?:(?<![A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż])(?:w|po|o|przy|na)|[yi]m)\s+)meczu(?![A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż])', 'IgnoreCase'
$script:TrMecz = New-Object System.Text.RegularExpressions.Regex '(?<![A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż])mecz(ami|ach|ów|om|em|u|e|y)?(?![A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż])', 'IgnoreCase'
$script:TrMatch = New-Object System.Text.RegularExpressions.Regex '(?<![A-Za-z])match(es)?(?![A-Za-z])', 'IgnoreCase'
function Set-WielkoscJak([string]$Wzor, [string]$N) { if ($Wzor.Length -gt 1 -and $Wzor -ceq $Wzor.ToUpper()) { return $N.ToUpper() }; if ([char]::IsUpper($Wzor[0])) { return $N.Substring(0, 1).ToUpper() + $N.Substring(1) }; return $N }
function Convert-TerminyPrzed([string]$S, [string]$T) {   # przed tłumaczeniem: nazwa trybu gry i porady zależne od trybu
    if ($S.Contains('MP / WARZONE')) { $S = $S.Replace('MP / WARZONE', $script:TrTrybNazwa[$T]) }
    if ($script:TrTrybLobby[$T] -and $S.Contains('typowe dla pełnego lobby Warzone')) { $S = $S.Replace('typowe dla pełnego lobby Warzone', $script:TrTrybLobby[$T]) }
    return $S
}
function Convert-TerminyPo([string]$S, [string]$Zrodlo) {   # DMZ: mecz → rajd (polski), match → raid (angielski; tylko gdy w źródle był mecz)
    if ($Zrodlo.IndexOf('mecz', [StringComparison]::OrdinalIgnoreCase) -lt 0) { return $S }
    if ($Zrodlo.IndexOf('rajd', [StringComparison]::OrdinalIgnoreCase) -ge 0) { return $S }   # v2.1: tekst, który sam mówi o rajdach (np. opis wersji)
    if ((Get-JezykApp) -eq 'en') { $S = $script:TrMatch.Replace($S, [System.Text.RegularExpressions.MatchEvaluator] { param($m) Set-WielkoscJak $m.Value $(if ($m.Groups[1].Success) { 'raids' } else { 'raid' }) }) }
    if ($S.IndexOf('mecz', [StringComparison]::OrdinalIgnoreCase) -lt 0) { return $S }
    $S = $script:TrMiejscownik.Replace($S, [System.Text.RegularExpressions.MatchEvaluator] { param($m) $g = $m.Groups[1].Value; $g + (Set-WielkoscJak $m.Value.Substring($g.Length) 'rajdzie') })
    return $script:TrMecz.Replace($S, [System.Text.RegularExpressions.MatchEvaluator] { param($m)
        Set-WielkoscJak $m.Value $(switch ($m.Groups[1].Value.ToLower()) { 'ami' { 'rajdami' } 'ach' { 'rajdach' } 'ów' { 'rajdów' } 'om' { 'rajdom' } 'em' { 'rajdem' } 'u' { 'rajdu' } 'e' { 'rajdy' } 'y' { 'rajdów' } default { 'rajd' } }) })
}
function Test-JezykEn { return ((Get-JezykApp) -eq 'en') }

function Initialize-Tr {
    $script:TrDok = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    $script:TrDokI = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::OrdinalIgnoreCase)
    $script:TrWz = New-Object System.Collections.Generic.List[object]; $script:TrFr = New-Object System.Collections.Generic.List[object]
    $script:TrPam = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    try {
        $d = $script:TrDaneEN | ConvertFrom-Json
        foreach ($p in @($d.dok)) { $k = [string]$p[0]; $script:TrDok[$k] = [string]$p[1]; if (-not $script:TrDokI.ContainsKey($k)) { $script:TrDokI[$k] = [string]$p[1] } }   # pary (klucze różniące się wielkością liter)
        foreach ($w in @($d.wz)) { try { $script:TrWz.Add(@((New-Object System.Text.RegularExpressions.Regex ([string]$w[0])), [string]$w[1])) } catch {} }
        $lit = 'A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż'
        foreach ($f in @($d.fr)) { try { $script:TrFr.Add(@((New-Object System.Text.RegularExpressions.Regex ('(?<![' + $lit + '])' + [regex]::Escape([string]$f[0]) + '(?![' + $lit + '])')), [string]$f[1])) } catch {} }
    } catch {}
}
$script:TrLitery = New-Object System.Text.RegularExpressions.Regex '[A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż]'
$script:TrPrzecinek = New-Object System.Text.RegularExpressions.Regex '(\d),(\d)'
$script:TrPolskie = New-Object System.Text.RegularExpressions.Regex '[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]'
function Get-TrFrazy([string]$S) {   # ostatnia deska: znane słowa i zwroty w tekście z liczbami (np. „lekkie 2 · ciężkie 3”)
    $wielkie = ($S -ceq $S.ToUpper() -and $S -cne $S.ToLower()); $r = $(if ($wielkie) { $S.ToLower() } else { $S })
    foreach ($f in $script:TrFr) { $r = $f[0].Replace($r, $f[1]) }
    if ($wielkie) { $r = $r.ToUpper() }
    if ($r -cne $S) { return $r }; return $null
}
function Get-TrCzesc([string]$S) { $r = Get-TrRdzen $S; if ($null -eq $r) { $r = Get-TrFrazy $S }; return $r }
$script:TrZdania = New-Object System.Text.RegularExpressions.Regex '(?<=[a-ząćęłńóśźż0-9%°C)”][.!?]) (?=[A-ZĄĆĘŁŃÓŚŹŻ])'
function Get-TrPodzial([string]$S) {   # tekst złożony z części (zdania, „a · b”, „a – b”, wiersze)
    if ($script:TrZdania.IsMatch($S)) {   # v2: każde zdanie osobno (Doradca, powiadomienia)
        $ok = $false; $out = foreach ($c in $script:TrZdania.Split($S)) { $r = Get-TrCzesc $c; if ($null -ne $r) { $ok = $true; $r } else { $c } }
        if ($ok) { return (@($out) -join ' ') }
    }
    foreach ($sep in "`n", ' · ', ' – ', '; ', ': ', ', ') {
        if ($S.Contains($sep)) {
            $cz = $S -split [regex]::Escape($sep); $ok = $false
            $out = foreach ($c in $cz) { $r = $null; if ($c -and $script:TrLitery.IsMatch($c)) { $r = Get-TrCzesc $c }; if ($null -ne $r) { $ok = $true; $r } else { $c } }
            if ($ok) { return (@($out) -join $sep) }
        }
    }
    return $null
}
function Get-TrRdzen([string]$S) {   # bez pamięci podręcznej; $null = brak tłumaczenia
    $v = $null
    if ($script:TrDok.TryGetValue($S, [ref]$v)) { return $v }
    $t = $S.Trim(); if ($t.Length -ne $S.Length -and $t -and $script:TrDok.TryGetValue($t, [ref]$v)) { return $S.Replace($t, $v) }
    $wielkie = ($S -ceq $S.ToUpper() -and $S -cne $S.ToLower())
    if ($wielkie -and $script:TrDokI.TryGetValue($t, [ref]$v)) { return $S.Replace($t, $v.ToUpper()) }   # nagłówki WIELKIMI LITERAMI
    if ($t.EndsWith('.') -and $t.Length -gt 1 -and $script:TrDok.TryGetValue($t.Substring(0, $t.Length - 1), [ref]$v)) { return $S.Replace($t, $v + '.') }
    if ($S -match '^(.+?) \+(\d+)$') { $p = $Matches[1]; $n = $Matches[2]; $r = Get-TrRdzen $p; if ($null -ne $r) { return ($r + ' +' + $n) } }   # plakietka „powód +2”
    $m1 = $null; if ($S.Length -gt 1 -and -not $wielkie -and [char]::IsUpper($S[0]) -and -not [char]::IsUpper($S[1]) -and -not $script:TrZdania.IsMatch($S)) {   # v2: zdanie zaczęte wielką literą = ten sam wzorzec co z małej
        $m1 = $S.Substring(0, 1).ToLower() + $S.Substring(1); $r = $null
        if ($script:TrDok.TryGetValue($m1, [ref]$v)) { $r = $v } elseif ($m1.EndsWith('.') -and $script:TrDok.TryGetValue($m1.Substring(0, $m1.Length - 1), [ref]$v)) { $r = $v + '.' }
        if ($r) { return $r.Substring(0, 1).ToUpper() + $r.Substring(1) }
    }
    foreach ($w in $script:TrWz) {
        $m = $w[0].Match($S); if ($m1 -and -not $m.Success) { $m = $w[0].Match($m1) }
        if ($m.Success) {   # $1 = grupa bez zmian, $T1 = grupa przetłumaczona
            $r = [regex]::Replace($w[1], '\$(T?)(\d)', { param($x) $g = $m.Groups[[int]$x.Groups[2].Value].Value; if ($x.Groups[1].Value) { $q = Get-TrCzesc $g; if ($null -eq $q) { $g } else { $q } } else { $g } })
            if ($wielkie) { $r = $r.ToUpper() } elseif ($m1 -and $r) { $r = $r.Substring(0, 1).ToUpper() + $r.Substring(1) }
            if ($script:TrPolskie.IsMatch($r)) { $sp = Get-TrPodzial $S; if ($null -ne $sp -and $script:TrPolskie.Matches($sp).Count -lt $script:TrPolskie.Matches($r).Count) { return $sp } }
            return $r
        }
    }
    return (Get-TrPodzial $S)
}
function Tr([string]$S) {   # tekst do wyświetlenia w wybranym języku
    if (-not $S) { return $S }
    $tg = Get-TrybGry
    if (-not $tg) { return (Get-TrTekst $S) }
    $v = Get-TrTekst (Convert-TerminyPrzed $S $tg)
    if ($tg -eq 'dmz') { $v = Convert-TerminyPo $v $S }
    return $v
}
function Get-TrTekst([string]$S) {   # samo tłumaczenie (bez słownictwa trybu)
    if ((Get-JezykApp) -ne 'en') { return $S }
    if (-not $script:TrDok) { Initialize-Tr }
    $v = $null; if ($script:TrPam.TryGetValue($S, [ref]$v)) { return $v }
    if (-not $script:TrLitery.IsMatch($S)) { $v = $script:TrPrzecinek.Replace($S, '$1.$2') }
    else {
        $n = $S.Replace([string][char]0x00A0, ' ')   # twarde spacje z paneli
        $v = Get-TrRdzen $n
        if ($null -eq $v) { $v = Get-TrFrazy $n }
        if ($null -eq $v) { $v = $S }
        if ($script:TrZbieraj -and $script:TrPolskie.IsMatch($v)) { [void]$script:TrBrak.Add($S) }
        $v = $script:TrPrzecinek.Replace($v, '$1.$2')
    }
    if ($script:TrPam.Count -lt 5000) { $script:TrPam[$S] = $v }
    return $v
}
function Convert-TrDrzewo($El) {   # WPF: teksty w całym drzewie (TextBlock, przyciski, pola wyboru, dymki)
    if ($null -eq $El -or ((Get-JezykApp) -ne 'en' -and -not (Get-TrybGry))) { return }
    try {
        if ($El -is [System.Windows.Controls.TextBlock]) {
            if ($El.Inlines.Count -ge 1) { foreach ($in in @($El.Inlines)) { if ($in -is [System.Windows.Documents.Run]) { $n = Tr $in.Text; if ($n -cne $in.Text) { $in.Text = $n } } } }
            else { $n = Tr $El.Text; if ($n -cne $El.Text) { $El.Text = $n } }
        } elseif ($El -is [System.Windows.Controls.ContentControl] -and $El.Content -is [string]) { $n = Tr $El.Content; if ($n -cne $El.Content) { $El.Content = $n } }
        if ($El -is [System.Windows.FrameworkElement] -and $El.ToolTip -is [string]) { $n = Tr $El.ToolTip; if ($n -cne $El.ToolTip) { $El.ToolTip = $n } }
        elseif ($El -is [System.Windows.FrameworkElement] -and $El.ToolTip -is [System.Windows.DependencyObject]) { Convert-TrDrzewo $El.ToolTip }
        if ($El -is [System.Windows.DependencyObject]) { foreach ($c in @([System.Windows.LogicalTreeHelper]::GetChildren($El))) { if ($c -is [System.Windows.DependencyObject]) { Convert-TrDrzewo $c } } }
    } catch {}
}
function Convert-TrMenu($Elementy) {   # WinForms: pozycje menu (oryginał po polsku pamiętany w AccessibleName)
    if ($null -eq $Elementy) { return }
    foreach ($i in @($Elementy)) {
        try {
            if ($i -is [System.Windows.Forms.ToolStripSeparator]) { continue }
            $o = $(if ($i.AccessibleName) { $i.AccessibleName } else { $i.Text })
            if ((Get-JezykApp) -eq 'en' -or (Get-TrybGry)) { if (-not $i.AccessibleName) { $i.AccessibleName = $i.Text }; $n = Tr $o; if ($n -cne $i.Text) { $i.Text = $n } }
            elseif ($i.AccessibleName -and $i.Text -cne $i.AccessibleName) { $i.Text = $i.AccessibleName }
            if ($i -is [System.Windows.Forms.ToolStripMenuItem] -and $i.DropDownItems.Count) { Convert-TrMenu $i.DropDownItems }
        } catch {}
    }
}
function Get-TrDaneJs {   # słownik dla raportu HTML (ten sam co w programie)
    if ((Get-JezykApp) -ne 'en') { return $null }
    try { $d = $script:TrDaneEN | ConvertFrom-Json; $dok = @($d.dok | ForEach-Object { , @([string]$_[0], [string]$_[1]) }); return @{ dok = $dok; wz = @($d.wz | ForEach-Object { , @([string]$_[0], [string]$_[1]) }); fr = @($d.fr | ForEach-Object { , @([string]$_[0], [string]$_[1]) }) } } catch { return $null }
}
function Save-TrBrak([string]$Plik) {   # testy: teksty bez tłumaczenia
    try { if ($script:TrBrak.Count) { [IO.File]::AppendAllLines($Plik, [string[]]@($script:TrBrak), (New-Object System.Text.UTF8Encoding($false))) } } catch {}
}

# --- słownik EN (generowany z i18n/slownik.py; wzorce: składnia wspólna dla .NET i JavaScript) ---
$script:TrDaneEN = @'
{
"dok": [
[
"Gotowość do gry",
"Ready to play"
],
[
"Graj",
"Play"
],
[
"Raport",
"Report"
],
[
"Raport sesji",
"Session report"
],
[
"Dziennik",
"Log"
],
[
"Dziennik sesji",
"Session log"
],
[
"Dziennik trybu gry",
"Game mode log"
],
[
"Dziennik ikony",
"Tray icon log"
],
[
"Ustawienia",
"Settings"
],
[
"Ustawienia…",
"Settings…"
],
[
"Sprawdź aktualizacje",
"Check for updates"
],
[
"Zamknij (do następnego startu Windows)",
"Close (until next Windows start)"
],
[
"Ogólne",
"General"
],
[
"Tryb gry",
"Game mode"
],
[
"Powiadomienia",
"Notifications"
],
[
"Programy w tle",
"Background apps"
],
[
"Dźwięk",
"Audio"
],
[
"Diagnostyka i kopie",
"Logs & backups"
],
[
"Dodatki",
"Extras"
],
[
"O programie",
"About"
],
[
"Anuluj",
"Cancel"
],
[
"Zapisz",
"Save"
],
[
"Usuń",
"Remove"
],
[
"Zainstaluj",
"Install"
],
[
"Sprawdź teraz",
"Check now"
],
[
"Co nowego",
"What's new"
],
[
"Przypomnij później",
"Remind me later"
],
[
"Za 3 godziny",
"In 3 hours"
],
[
"Jutro",
"Tomorrow"
],
[
"Polski",
"Polski"
],
[
"English",
"English"
],
[
"Błąd",
"Error"
],
[
"Uwaga",
"Attention"
],
[
"Aktywny",
"Active"
],
[
"Gotowy",
"Ready"
],
[
"Sprawdzam",
"Checking"
],
[
"Sprawdzam…",
"Checking…"
],
[
"Brak łącza",
"No connection"
],
[
"brak danych",
"no data"
],
[
"brak odczytu",
"no reading"
],
[
"Na pewno?",
"Are you sure?"
],
[
"Zakończ",
"End"
],
[
"Zamknij grę",
"Close game"
],
[
"Otwórz raport",
"Open report"
],
[
"Otwórz Steam",
"Open Steam"
],
[
"Graj i zrób benchmark",
"Play and run a benchmark"
],
[
"Tygodnie w raporcie",
"Weeks in report"
],
[
"Windows Update",
"Windows Update"
],
[
"Panel NVIDIA",
"NVIDIA panel"
],
[
"Steam",
"Steam"
],
[
"Popraw teraz",
"Fix now"
],
[
"Tryb własny",
"Custom mode"
],
[
"Sprawdź ponownie",
"Check again"
],
[
"Nowa wersja",
"New version"
],
[
"Ustaw wzorzec",
"Set as reference"
],
[
"Zamknięte",
"Closed"
],
[
"Zasilanie",
"Power"
],
[
"Zasilacz",
"Charger"
],
[
"Chłodzenie",
"Cooling"
],
[
"Gra",
"Game"
],
[
"Grafika",
"Graphics"
],
[
"Grafika · DLSS",
"Graphics · DLSS"
],
[
"Ping",
"Ping"
],
[
"Przed startem",
"Before start"
],
[
"Sterownik",
"Driver"
],
[
"System",
"System"
],
[
"Windows",
"Windows"
],
[
"Windows OK",
"Windows OK"
],
[
"Karta graficzna",
"Graphics card"
],
[
"Procesor",
"CPU"
],
[
"Sieć",
"Network"
],
[
"Pamięć",
"Memory"
],
[
"Pamięć RAM",
"RAM"
],
[
"Obciążenie",
"Load"
],
[
"Temperatura",
"Temperature"
],
[
"Moc",
"Power"
],
[
"Zegar",
"Clock"
],
[
"Opóźnienie",
"Latency"
],
[
"Opóźnienie PC",
"PC latency"
],
[
"Opóźnienie gry",
"Game latency"
],
[
"Ostatnia sesja",
"Last session"
],
[
"ostatnia sesja",
"last session"
],
[
"Ostatni benchmark",
"Last benchmark"
],
[
"Benchmarki",
"Benchmarks"
],
[
"Sesja",
"Session"
],
[
"Sesje",
"Sessions"
],
[
"Mecze",
"Matches"
],
[
"Czas gry",
"Play time"
],
[
"Godziny",
"Hours"
],
[
"Tygodnie",
"Weeks"
],
[
"Wersje",
"Versions"
],
[
"Dni",
"Days"
],
[
"Łącze",
"Connection"
],
[
"Ping internet",
"Internet ping"
],
[
"Przerwy łącza",
"Connection drops"
],
[
"Klatki",
"Frames"
],
[
"FPS średnio",
"Average FPS"
],
[
"Na żywo",
"Live"
],
[
"Start sesji",
"Session start"
],
[
"Sesja zakończona",
"Session ended"
],
[
"Uruchamianie gry",
"Starting game"
],
[
"Steam uruchamia grę…",
"Steam is starting the game…"
],
[
"czas sesji",
"session time"
],
[
"Synchronizacja wstrzymana",
"Sync paused"
],
[
"Brak synchronizacji w tle",
"No background sync"
],
[
"Synchronizacja bez zmian",
"Sync unchanged"
],
[
"Chłodzenie: wentylatory MAX",
"Cooling: fans MAX"
],
[
"Chłodzenie: krzywa Legion",
"Cooling: Legion curve"
],
[
"krzywa Legion",
"Legion curve"
],
[
"wentylatory na czas gry",
"fans for the game"
],
[
"sterowane przez system",
"controlled by the system"
],
[
"komputer stacjonarny",
"desktop PC"
],
[
"bateria – podłącz zasilacz",
"battery – plug in the charger"
],
[
"nic nie działało",
"nothing was running"
],
[
"przed grą",
"before the game"
],
[
"Starlink · przed grą",
"Starlink · before the game"
],
[
"gra zamknięta",
"game closed"
],
[
"w trakcie gry",
"during the game"
],
[
"Posprzątane",
"Cleaned up"
],
[
"Zakończona",
"Ended"
],
[
"Zakończona ręcznie",
"Ended manually"
],
[
"Sesja zapisana w dzienniku",
"Session saved in the log"
],
[
"sesja zapisana w historii",
"session saved in history"
],
[
"GG · sesja zapisana w historii",
"GG · session saved in history"
],
[
"Gra wywaliła się przy wyjściu",
"Game crashed on exit"
],
[
"Gra wywaliła się w trakcie meczu",
"Game crashed during a match"
],
[
"Awaria w meczu – zapisana w raporcie",
"Crash in a match – saved in the report"
],
[
"Błąd gry przy wyjściu (od 10.11)",
"Game error on exit (since 10.11)"
],
[
"Tryb gry sprząta po nim sam",
"Game mode cleans up after it"
],
[
"Posprzątane – launcher zamknięty, Steam wolny",
"Cleaned up – launcher closed, Steam free"
],
[
"OneDrive · iCloud przywrócone",
"OneDrive · iCloud restored"
],
[
"COD Godmode już działa",
"COD Godmode is already running"
],
[
"Drugie uruchomienie pominięte",
"Second launch skipped"
],
[
"Sesja trwa – panel na żywo pod ikoną trybu gry.",
"Session in progress – live panel under the game mode icon."
],
[
"Klik: gotowość do gry",
"Click: ready to play"
],
[
"prawy przycisk: menu",
"right click: menu"
],
[
"Klik: gotowość do gry · prawy przycisk: menu",
"Click: ready to play · right click: menu"
],
[
"napraw jednym kliknięciem",
"fix with one click"
],
[
"sprawdzanie trwa kilka sekund",
"the check takes a few seconds"
],
[
"gotowy do gry",
"ready to play"
],
[
"zgodne z wzorcem",
"matches the template"
],
[
"ustawień zgodnych",
"settings match"
],
[
"ustawień zgodnych z wzorcem",
"settings match the template"
],
[
"Ustawienia gry",
"Game settings"
],
[
"Karta na limicie",
"GPU at limit"
],
[
"GPU obciąż.",
"GPU load"
],
[
"Łącze z telefonem",
"Phone Link"
],
[
"tryb własny",
"custom mode"
],
[
"tryb wydajność",
"performance mode"
],
[
"tryb zrównoważony",
"balanced mode"
],
[
"tryb cichy",
"quiet mode"
],
[
"wydajność",
"performance"
],
[
"zrównoważony",
"balanced"
],
[
"cichy",
"quiet"
],
[
"zasilacz",
"charger"
],
[
"kabel",
"cable"
],
[
"aktualna",
"up to date"
],
[
"Czeka",
"Waiting"
],
[
"aktualizacja w Steam",
"update in Steam"
],
[
"Tryb Legion",
"Legion mode"
],
[
"Ping niestabilny",
"Unstable ping"
],
[
"Oznacz sesję:",
"Tag session:"
],
[
"ranked",
"ranked"
],
[
"luźna",
"casual"
],
[
"ze znajomymi",
"with friends"
],
[
"krótka",
"short"
],
[
"Raport sesji gotowy",
"Session report ready"
],
[
"Kliknij, aby otworzyć raport ostatniej sesji.",
"Click to open the report of the last session."
],
[
"Ustawienia zapisane",
"Settings saved"
],
[
"Aktualizacja nie powiodła się",
"Update failed"
],
[
"Aktualizacje COD Godmode",
"COD Godmode updates"
],
[
"COD Godmode jest aktualny",
"COD Godmode is up to date"
],
[
"Pobrany instalator zniknął – spróbuj jeszcze raz.",
"The downloaded installer is gone – try again."
],
[
"COD Godmode – test",
"COD Godmode – test"
],
[
"Tak wyglądają powiadomienia COD Godmode – z przyciskami i przypomnieniem.",
"This is how COD Godmode notifications look – with buttons and a reminder."
],
[
"Panel niedostępny – szczegóły w Zasobnik_COD.log",
"Panel unavailable – details in Zasobnik_COD.log"
],
[
"Nowa wersja przed grą",
"New version before playing"
],
[
"Call of Duty czeka na aktualizację",
"Call of Duty is waiting for an update"
],
[
"Zaktualizuj grę w Steam przed meczem – inaczej Steam zrobi to przy starcie.",
"Update the game in Steam before a match – otherwise Steam will do it at launch."
],
[
"Windows czeka na restart",
"Windows is waiting for a restart"
],
[
"Zrób restart przed grą – aktualizacja Windows nie wejdzie w trakcie meczu.",
"Restart before playing – the Windows update will not install during a match."
],
[
"Zrób benchmark po zmianie",
"Run a benchmark after the change"
],
[
"Sterownik NVIDIA zmienił ustawienie",
"NVIDIA driver changed a setting"
],
[
"Brak innych otwartych programów z oknem.",
"No other open apps with a window."
],
[
"Wyślij powiadomienie testowe",
"Send a test notification"
],
[
"Legion Toolkit nie jest w trybie własnym – ustaw Tryb własny",
"Legion Toolkit is not in Custom mode – set Custom mode"
],
[
"Windows Update instaluje aktualizacje w tle",
"Windows Update is installing updates in the background"
],
[
"Windows czeka na restart po aktualizacji",
"Windows is waiting for a restart after an update"
],
[
"Xbox Game Bar nagrywa w tle: Ustawienia → Granie → Przechwytywanie → Nagrywaj, co się stało",
"Xbox Game Bar is recording in the background: Settings → Gaming → Captures → Record what happened"
],
[
"brak wzorca ustawień gry – menu Start → „Zapisz moje ustawienia gry jako wzorzec”",
"no game settings template – Start menu → \"Save my game settings as template\""
],
[
"brak wzorca ustawień gry – Ustawienia → Ustawienia gry → „Zapisz obecne ustawienia gry jako wzorzec”",
"no game settings template – Settings → Game settings → \"Save current game settings as template\""
],
[
"gra czeka na aktualizację w Steam",
"the game is waiting for an update in Steam"
],
[
"gra pójdzie przez Wi-Fi – podłącz kabel sieciowy, Wi-Fi daje skoki pingu",
"the game will use Wi-Fi – plug in a network cable, Wi-Fi causes ping spikes"
],
[
"harmonogram GPU (HAGS) wyłączony – Frame Generation go wymaga: Ustawienia → System → Ekran → Grafika",
"GPU scheduling (HAGS) is off – Frame Generation needs it: Settings → System → Display → Graphics"
],
[
"integralność pamięci (izolacja rdzenia) włączona – kosztuje kilka % FPS; to wybór: bezpieczeństwo czy wydajność",
"memory integrity (core isolation) is on – costs a few % FPS; your choice: security or performance"
],
[
"laptop na baterii – podłącz zasilacz (pełna moc karty i procesora).",
"laptop on battery – plug in the charger (full GPU and CPU power)."
],
[
"laptop pracuje na baterii – podłącz zasilacz",
"the laptop is on battery – plug in the charger"
],
[
"słuchawki niepodłączone – dźwięk w grze bez zmian",
"headset not connected – game audio unchanged"
],
[
"pomiar klatek czeka na grupę „Performance Log Users” (instrukcja: README)",
"frame measurement is waiting for the \"Performance Log Users\" group (see README)"
],
[
"tryb gry Windows wyłączony: Ustawienia → Granie → Tryb gry",
"Windows Game Mode is off: Settings → Gaming → Game Mode"
],
[
"tryb zasilania Windows (na zasilaczu) inny niż „Najlepsza wydajność”: Ustawienia → System → Zasilanie",
"Windows power mode (on charger) is not \"Best performance\": Settings → System → Power"
],
[
"brak odpowiedzi na ping – sprawdź łącze.",
"no ping response – check your connection."
],
[
"Gra zaktualizowana – przed pierwszym meczem poczekaj ok. 2 min w menu",
"Game updated – wait about 2 min in the menu before the first match"
],
[
"gra zaktualizowana – przed pierwszym meczem poczekaj ok. 2 min w menu",
"game updated – wait about 2 min in the menu before the first match"
],
[
"Windows czeka na restart po aktualizacji.",
"Windows is waiting for a restart after an update."
],
[
"Przełącza Legion Toolkit na Tryb własny",
"Switches Legion Toolkit to Custom mode"
],
[
"Otwiera Windows Update – restart zrobisz tam",
"Opens Windows Update – restart there"
],
[
"Uruchamia grę w trybie gry – benchmark w ustawieniach grafiki gry",
"Starts the game in game mode – benchmark in the game graphics settings"
],
[
"Nowe sprawdzenie łącza i gotowości",
"New connection and readiness check"
],
[
"Benchmark z tej sesji stanie się wzorcem porównań benchmarków",
"The benchmark from this session becomes the reference for comparisons"
],
[
"panel zniknie, gdy pojawi się okno gry",
"the panel disappears when the game window appears"
],
[
"Uruchamianie gry · panel zniknie, gdy pojawi się okno gry",
"Starting game · closes when the game opens"
],
[
"START Z WINDOWS",
"START WITH WINDOWS"
],
[
"Ikona COD Godmode przy zegarze od startu Windows",
"COD Godmode tray icon from Windows startup"
],
[
"Gotowość do gry, przycisk Graj i tryb gry także wtedy, gdy uruchomisz grę ze Steama.",
"Ready-to-play check, Play button and game mode – also when you start the game from Steam."
],
[
"Start od razu po zalogowaniu (Harmonogram zadań Windows)",
"Start right after sign-in (Windows Task Scheduler)"
],
[
"Bez czekania na programy z Autostartu – ikona pojawia się kilka sekund po zalogowaniu. Zadanie tylko dla Twojego konta, bez uprawnień administratora.",
"No waiting for startup apps – the icon appears a few seconds after sign-in. A task for your account only, no administrator rights."
],
[
"TŁO PANELI",
"PANEL BACKGROUND"
],
[
"Mrożona szyba – rozmyta tapeta (zalecane)",
"Frosted glass – blurred wallpaper (recommended)"
],
[
"Mocniej oszronione",
"More frosted"
],
[
"Przejrzyste – bez rozmycia",
"Transparent – no blur"
],
[
"Akryl systemowy – jak menu Windows",
"System acrylic – like Windows menus"
],
[
"Przezroczystość szyby (więcej = więcej tapety, zawsze rozmytej)",
"Glass transparency (more = more wallpaper, always blurred)"
],
[
"Dotyczy paneli, podglądu po najechaniu i tego okna. Przy bardzo jasnej tapecie zmniejsz przezroczystość.",
"Applies to panels, the hover preview and this window. With a very bright wallpaper lower the transparency."
],
[
"JĘZYK · LANGUAGE",
"LANGUAGE · JĘZYK"
],
[
"Automatycznie – jak w instalatorze albo w Windows",
"Automatic – as in the installer or Windows"
],
[
"Panele, nakładka, powiadomienia, menu i raport. Dziennik sesji zostaje po polsku. Okno Ustawień zmieni język przy następnym otwarciu.",
"Panels, overlay, notifications, menu and report. The session log stays in Polish. This window changes language the next time it opens."
],
[
"NA CZAS GRY",
"FOR THE GAME"
],
[
"Wentylatory na maksimum",
"Fans at maximum"
],
[
"Szybkie akcje Legion Toolkit COD-Wentylatory-MAX / -Auto. Głośno – domyślnie wyłączone.",
"Legion Toolkit quick actions COD-Wentylatory-MAX / -Auto. Loud – off by default."
],
[
"Wentylatory sterowane przez system (opcja „na maksimum” wymaga Lenovo Legion Toolkit).",
"Fans controlled by the system (\"maximum\" needs Lenovo Legion Toolkit)."
],
[
"PO SESJI",
"AFTER THE SESSION"
],
[
"Otwieraj raport sesji w przeglądarce od razu po grze",
"Open the session report in the browser right after the game"
],
[
"Panel końcowy widoczny przez",
"End panel visible for"
],
[
"PROGI UWAG (IKONA I PODGLĄD)",
"WARNING THRESHOLDS (ICON AND PREVIEW)"
],
[
"Ping – żółta ikona od",
"Ping – yellow icon from"
],
[
"Temperatura karty – żółta ikona od",
"GPU temperature – yellow icon from"
],
[
"RODZAJE",
"TYPES"
],
[
"Raport sesji gotowy ",
"Session report ready "
],
[
"Nowy sterownik NVIDIA, aktualizacja gry, zmienione ustawienie sterownika",
"New NVIDIA driver, game update, changed driver setting"
],
[
"Benchmark po zmianie wersji – przypomnienie i wynik",
"Benchmark after a version change – reminder and result"
],
[
"Podsumowanie tygodnia (niedziela 21:00)",
"Weekly summary (Sunday 21:00)"
],
[
"Sprzątanie po awarii gry",
"Cleanup after a game crash"
],
[
"Komunikaty trybu gry (już działa, gra się zamyka, przerwana sesja)",
"Game mode messages (already running, game closing, interrupted session)"
],
[
"Nowa wersja COD Godmode (raz na dobę, z przyciskiem Zainstaluj)",
"New COD Godmode version (once a day, with an Install button)"
],
[
"CISZA NOCNA",
"QUIET HOURS"
],
[
"Nie pokazuj powiadomień w nocy (krytyczne zawsze)",
"Don't show notifications at night (critical always)"
],
[
"od",
"from"
],
[
"do",
"to"
],
[
"Pominięte w nocy powiadomienia z ikony przy zegarze pojawią się po ciszy nocnej.",
"Notifications skipped at night will appear after quiet hours."
],
[
"ZAMYKANE NA CZAS GRY I PRZYWRACANE PO GRZE",
"CLOSED FOR THE GAME AND RESTORED AFTER IT"
],
[
"+ Dodaj otwarty program",
"+ Add an open app"
],
[
"Nie dodawaj tu SteelSeries (słuchawki), Steam ani Claude – nie ma ich na liście. Program dostaje 5 s na zwykłe zamknięcie, dopiero potem zamykany jest siłą.",
"Don't add Steam or apps needed in game (e.g. headset software). An app gets 5 s to close normally, only then is it closed forcibly."
],
[
"DŹWIĘK W GRZE",
"GAME AUDIO"
],
[
"Bez zmian (dźwięk ustawiony w grze)",
"No change (audio set in the game)"
],
[
"Ustaw też domyślny mikrofon Windows (np. dla Discorda)",
"Also set the default Windows microphone (e.g. for Discord)"
],
[
"(teraz niepodłączone)",
"(not connected now)"
],
[
"DIAGNOSTYKA",
"DIAGNOSTICS"
],
[
"Zapisuj ciche błędy skryptów (diagnostyka__COD.log)",
"Log silent script errors (diagnostyka__COD.log)"
],
[
"Plik, wiersz, liczba wystąpień i komunikat – co 5 minut i na końcu sesji. Pomaga znaleźć błędy, których nie widać.",
"File, line, count and message – every 5 minutes and at the end of a session. Helps find hidden errors."
],
[
"KOPIE ZAPASOWE",
"BACKUPS"
],
[
"Najnowszych kopii każdego pliku",
"Newest copies of each file"
],
[
"Starsze kopie trafiają do _kopie_zapasowe\\archiwum_kopii.zip – nic nie ginie.",
"Older copies go to _kopie_zapasowe\\archiwum_kopii.zip – nothing is lost."
],
[
"Otwórz folder kopii",
"Open backup folder"
],
[
"Otwórz diagnostykę",
"Open diagnostics"
],
[
"Otwórz dziennik",
"Open log"
],
[
"PODGLĄD PO NAJECHANIU NA IKONĘ (FUNKCJA DODATKOWA)",
"HOVER PREVIEW ON THE ICON (EXTRA FEATURE)"
],
[
"Pokazuj podgląd parametrów po najechaniu na ikonę przy zegarze",
"Show a live preview when hovering the tray icon"
],
[
"Jak w programach producenta laptopa. Działa tylko, gdy kursor jest na ikonie (ok. 3% jednego rdzenia), znika od razu po zjechaniu i nie pokazuje się, gdy gra jest na pierwszym planie. Wyłączony: zwykły dymek z powodem i pingiem.",
"Like laptop maker apps. Works only while the cursor is on the icon (about 3% of one core), disappears right away and doesn't show when the game is in the foreground. Off: a normal tooltip with the reason and ping."
],
[
"Pokazuj w podglądzie",
"Show in the preview"
],
[
"Karta graficzna – obciążenie, temperatura, moc, zegar, pamięć",
"Graphics card – load, temperature, power, clock, memory"
],
[
"Procesor – obciążenie i pamięć RAM",
"CPU – load and RAM"
],
[
"Sieć – ping (zapytanie co 2 s tylko przy otwartym podglądzie)",
"Network – ping (every 2 s only while the preview is open)"
],
[
"System – zasilanie, sterownik, ostatnia sesja (z Legion Toolkit także tryb Legion)",
"System – power, driver, last session (with Legion Toolkit also Legion mode)"
],
[
"AKTUALIZACJE",
"UPDATES"
],
[
"Sprawdzaj nowe wersje przy starcie i raz dziennie",
"Check for new versions at startup and once a day"
],
[
"Z publicznych wydań na GitHubie (github.com/kuchar511-commits/cod-godmode). Instalacja tylko po kliknięciu Zainstaluj i nigdy w trakcie gry; plik sprawdzany sumą SHA-256 z GitHuba, ikona przy zegarze wraca sama.",
"From public releases on GitHub (github.com/kuchar511-commits/cod-godmode). Installs only after you click Install and never during a game; the file is verified with the SHA-256 from GitHub, the tray icon comes back by itself."
],
[
"Folder programu",
"Program folder"
],
[
"Repozytorium na GitHubie",
"GitHub repository"
],
[
"Autor: Marcin",
"Author: Marcin"
],
[
"skrypty: claude-opus-5-5",
"scripts: claude-opus-5-5"
],
[
"Kopie zmienianych plików trafiają do _kopie_zapasowe. Zmiany trybu gry działają od następnej sesji.",
"Copies of changed files go to _kopie_zapasowe. Game mode changes apply from the next session."
],
[
"zmiany trybu gry działają od następnej sesji",
"game mode changes apply from the next session"
],
[
"Dane: historia sesji, meczów, benchmarków i wersji w 03_Skrypty_i_narzedzia; raport w 07_Call_of_Duty_MW4.",
"Data: session, match, benchmark and version history in 03_Skrypty_i_narzedzia; report in 07_Call_of_Duty_MW4."
],
[
"Sprawdzam GitHub…",
"Checking GitHub…"
],
[
"Masz najnowszą wersję",
"You have the latest version"
],
[
"jeszcze nie sprawdzano",
"not checked yet"
],
[
"nie udało się sprawdzić",
"could not check"
],
[
"wersja nieznana",
"version unknown"
],
[
"GitHub: brak opublikowanego wydania",
"GitHub: no published release"
],
[
"GitHub: chwilowy limit zapytań – spróbuję później",
"GitHub: rate limit – will retry later"
],
[
"Harmonogram zadań odmówił – zostaje skrót w Autostarcie.",
"Task Scheduler refused – the Startup shortcut stays."
],
[
"Mecze · kolor = czas na 240 Hz · okrągły lekki, kwadratowy ciężki",
"Matches · color = time at 240 Hz · round light, square heavy"
],
[
"okrągły lekki, kwadratowy ciężki",
"round light, square heavy"
],
[
"klik: raport na tym meczu",
"click: report on this match"
],
[
"najlepszy",
"best"
],
[
"najsłabszy",
"worst"
],
[
"lekki",
"light"
],
[
"ciężki",
"heavy"
],
[
"lekkie",
"light"
],
[
"ciężkie",
"heavy"
],
[
"mecz",
"match"
],
[
"w meczach",
"in matches"
],
[
"bez przerw",
"no drops"
],
[
"Przycięcia",
"Stutters"
],
[
"Prawdziwe",
"Real"
],
[
"Zamknięte programy",
"Closed apps"
],
[
"usunięty",
"removed"
],
[
"RAPORT SESJI",
"SESSION REPORT"
],
[
"COD Godmode · raport sesji",
"COD Godmode · session report"
],
[
"Wybór sesji",
"Session selection"
],
[
"Starsza sesja",
"Older session"
],
[
"Nowsza sesja",
"Newer session"
],
[
"‹ starsza",
"‹ older"
],
[
"nowsza ›",
"newer ›"
],
[
"Sortuj",
"Sort"
],
[
"Kliknij – pokaż tę sesję na górze",
"Click – show this session at the top"
],
[
"DORADCA",
"ADVISOR"
],
[
"SESJA",
"SESSION"
],
[
"SESJE",
"SESSIONS"
],
[
"MECZE",
"MATCHES"
],
[
"MECZE W SESJI",
"MATCHES IN SESSION"
],
[
"MECZE LEKKIE I CIĘŻKIE",
"LIGHT AND HEAVY MATCHES"
],
[
"MECZE PO",
"MATCHES AFTER"
],
[
"CZAS",
"TIME"
],
[
"CZAS GRY",
"PLAY TIME"
],
[
"CZAS GRY DZIENNIE (H)",
"PLAY TIME PER DAY (H)"
],
[
"CZAS GRY W TYGODNIU (H)",
"PLAY TIME PER WEEK (H)"
],
[
"DATA",
"DATE"
],
[
"TYP",
"TYPE"
],
[
"GODZINY",
"HOURS"
],
[
"TYDZIEŃ",
"WEEK"
],
[
"TYGODNIE",
"WEEKS"
],
[
"OKRES",
"PERIOD"
],
[
"ZMIANA",
"CHANGE"
],
[
"ZMIANY WERSJI",
"VERSION CHANGES"
],
[
"WERSJA",
"VERSION"
],
[
"STEROWNIK",
"DRIVER"
],
[
"PORÓWNANIE",
"COMPARISON"
],
[
"PORÓWNANIE STEROWNIKÓW (A/B)",
"DRIVER COMPARISON (A/B)"
],
[
"LEKKIE",
"LIGHT"
],
[
"CIĘŻKIE",
"HEAVY"
],
[
"LEKKIE VS POPRZEDNI",
"LIGHT VS PREVIOUS"
],
[
"CIĘŻKIE VS POPRZEDNI",
"HEAVY VS PREVIOUS"
],
[
"OPÓŹNIENIE",
"LATENCY"
],
[
"OPÓŹNIENIE PC",
"PC LATENCY"
],
[
"OPÓŹN.",
"LATENCY"
],
[
"OPÓŹNIENIE (L / C)",
"LATENCY (L / H)"
],
[
"PRZYCIĘCIA W MECZACH",
"STUTTERS IN MATCHES"
],
[
"KLATKI",
"FRAMES"
],
[
"KLATKI W MECZU",
"FRAMES IN MATCH"
],
[
"FPS PRAWDZIWE",
"REAL FPS"
],
[
"PRAWDZIWE",
"REAL"
],
[
"ŚREDNIO",
"AVERAGE"
],
[
"ŚREDNIO I 1% LOW",
"AVERAGE AND 1% LOW"
],
[
"WĄSKIE GARDŁO",
"BOTTLENECK"
],
[
"KARTA GRAFICZNA",
"GRAPHICS CARD"
],
[
"OBCIĄŻENIE GPU",
"GPU LOAD"
],
[
"OBCIĄŻENIE GPU vs CPU (%)",
"GPU vs CPU LOAD (%)"
],
[
"OBC. GPU",
"GPU LOAD"
],
[
"GPU MAKS.",
"GPU MAX"
],
[
"GPU ŚR. / MAKS.",
"GPU AVG / MAX"
],
[
"TEMPERATURA",
"TEMPERATURE"
],
[
"TEMPERATURA (°C)",
"TEMPERATURE (°C)"
],
[
"MOC",
"POWER"
],
[
"MOC (W)",
"POWER (W)"
],
[
"MOC ŚR.",
"AVG POWER"
],
[
"POBÓR",
"DRAW"
],
[
"ZEGAR",
"CLOCK"
],
[
"LIMIT MOCY",
"POWER LIMIT"
],
[
"LIMIT MOCY (PASEK U DOŁU)",
"POWER LIMIT (BAR AT THE BOTTOM)"
],
[
"TERMIKA KARTY",
"GPU THERMALS"
],
[
"SESJA (°C)",
"SESSION (°C)"
],
[
"CPU / RDZEŃ",
"CPU / CORE"
],
[
"CPU W TLE",
"CPU IN BACKGROUND"
],
[
"NAJBARDZIEJ OBCIĄŻONY RDZEŃ",
"BUSIEST CORE"
],
[
"ŁĄCZE",
"CONNECTION"
],
[
"SIEĆ",
"NETWORK"
],
[
"INTERNET",
"INTERNET"
],
[
"ANTENA",
"DISH"
],
[
"ANTENA STARLINK",
"STARLINK DISH"
],
[
"PRZERWA",
"DROP"
],
[
"PRZERWY",
"DROPS"
],
[
"UTRATA PAKIETÓW STARLINK (PASEK U DOŁU)",
"STARLINK PACKET LOSS (BAR AT THE BOTTOM)"
],
[
"STARLINK UTRATA",
"STARLINK LOSS"
],
[
"PING MAKS.",
"MAX PING"
],
[
"PING ŚR.",
"AVG PING"
],
[
"PING ŚR. / MAKS.",
"AVG / MAX PING"
],
[
"PING (MS)",
"PING (MS)"
],
[
"PING ŚREDNI (MS)",
"AVERAGE PING (MS)"
],
[
"STABILNOŚĆ GRY",
"GAME STABILITY"
],
[
"AWARIE NA WERSJĘ STEROWNIKA",
"CRASHES PER DRIVER VERSION"
],
[
"AWARIE W MECZU",
"CRASHES IN MATCHES"
],
[
"PRZY WYJŚCIU",
"ON EXIT"
],
[
"MOMENT NIEZNANY",
"UNKNOWN MOMENT"
],
[
"TAGI SESJI",
"SESSION TAGS"
],
[
"TAG",
"TAG"
],
[
"BENCHMARK",
"BENCHMARK"
],
[
"BENCHMARKI",
"BENCHMARKS"
],
[
"WZORZEC",
"TEMPLATE"
],
[
"WZORZEC:",
"REFERENCE:"
],
[
"WYNIK",
"RESULT"
],
[
"RENDER",
"RENDER"
],
[
"MAPA",
"MAP"
],
[
"W TOKU",
"IN PROGRESS"
],
[
"CAŁOŚĆ",
"TOTAL"
],
[
"PO ZMIANIE",
"AFTER THE CHANGE"
],
[
"ZBIEŻNE Z",
"COINCIDES WITH"
],
[
"PODZIAŁ PO EKRANACH ŁADOWANIA",
"SPLIT BY LOADING SCREENS"
],
[
"FG ŚR.",
"FG AVG"
],
[
"Δ ŚR.",
"Δ AVG"
],
[
"Δ 1% LOW",
"Δ 1% LOW"
],
[
"LIMIT",
"LIMIT"
],
[
"GRA",
"GAME"
],
[
"ŚR",
"WED"
],
[
"PN",
"MON"
],
[
"WT",
"TUE"
],
[
"CZ",
"THU"
],
[
"PT",
"FRI"
],
[
"SO",
"SAT"
],
[
"ND",
"SUN"
],
[
"Raport generowany automatycznie przez COD Godmode po każdej sesji",
"Report generated automatically by COD Godmode after each session"
],
[
"dane: historia_sesji.csv, logi_lacza, historia_benchmarkow.csv, historia_starlink.csv, historia_meczow.csv, historia_wersji.csv",
"data: historia_sesji.csv, logi_lacza, historia_benchmarkow.csv, historia_starlink.csv, historia_meczow.csv, historia_wersji.csv"
],
[
"w granicach przypadku",
"within chance"
],
[
"pewna różnica",
"real difference"
],
[
"za mało meczów",
"too few matches"
],
[
"szczegóły niżej",
"details below"
],
[
"wszystkie sesje z historii",
"all sessions in history"
],
[
"tygodnie od poniedziałku",
"weeks start on Monday"
],
[
"średnie ważone czasem sesji",
"averages weighted by session time"
],
[
"ping średni ważony minutami gry",
"average ping weighted by minutes played"
],
[
"zmiana względem poprzedniego tygodnia",
"change vs previous week"
],
[
"mecze z historii (od podziału na mecze)",
"matches in history (since the split into matches)"
],
[
"mecze przed: ostatnie 15 każdego rodzaju",
"matches before: last 15 of each type"
],
[
"po: do następnej zmiany",
"after: until the next change"
],
[
"pierwszy po kolejnej zmianie",
"first after the next change"
],
[
"z dziennika trybu gry",
"from the game mode log"
],
[
"z logu Steam",
"from the Steam log"
],
[
"historia benchmarków",
"benchmark history"
],
[
"zapisano w benchmarkach",
"saved in benchmarks"
],
[
"inna mapa",
"different map"
],
[
"bez limitu",
"no limit"
],
[
"bez gry",
"no game"
],
[
"lobby / oglądanie",
"lobby / spectating"
],
[
"bez generatora i ekranu",
"without frame generation and screen"
],
[
"na ekranie / prawdziwe",
"on screen / real"
],
[
"FPS średnio · na ekranie / prawdziwe",
"Average FPS · on screen / real"
],
[
"aktualizacja gry",
"game update"
],
[
"sterownik NVIDIA",
"NVIDIA driver"
],
[
"instalacja (DriverStore)",
"installation (DriverStore)"
],
[
"ręcznie",
"manually"
],
[
"przerwana",
"interrupted"
],
[
"zakończona",
"ended"
],
[
"mniej",
"less"
],
[
"więcej gry",
"more play"
],
[
"w meczu: ważne – porównaj sterowniki",
"in a match: important – compare drivers"
],
[
"Unlimited",
"Unlimited"
],
[
"Poprawa",
"Improvement"
],
[
"NVIDIA",
"NVIDIA"
],
[
"MP / WARZONE",
"MP / WARZONE"
],
[
"bez związku",
"unrelated"
],
[
"karta 95–100%",
"GPU 95–100%"
],
[
"limit mocy karty",
"GPU power limit"
],
[
"rdzeń CPU 95%+",
"CPU core 95%+"
],
[
"skok pingu",
"ping spike"
],
[
"utrata Starlink",
"Starlink loss"
],
[
"bez związku z pingiem, łączem i obciążeniem – zwykle doczytywanie mapy lub shaderów",
"unrelated to ping, connection and load – usually map or shader streaming"
],
[
"ze skokami pingu – to łącze lub serwer, nie komputer",
"with ping spikes – the connection or server, not the PC"
],
[
"z utratą pakietów Starlink – to łącze, nie komputer",
"with Starlink packet loss – that is the connection, not the PC"
],
[
"ostatnie 7 dni",
"last 7 days"
],
[
"Od zmiany",
"Since the change"
],
[
"porównam go z poprzednią wersją",
"I will compare it with the previous version"
],
[
"od zmiany",
"since the change"
],
[
"brak przebiegu",
"no trace"
],
[
"Czas gry dziennie",
"Play time per day"
],
[
"Zależy też od trybu i mapy.",
"Also depends on mode and map."
],
[
"czas na 240 Hz w meczach · różnica względem poprzedniej wersji: pewna, gdy test Welcha |t| ≥ 2 i ≥ 5 meczów po obu stronach",
"time at 240 Hz in matches · difference vs previous version: real when Welch test |t| ≥ 2 and ≥ 5 matches on both sides"
],
[
"różnica względem poprzedniej wersji: pewna, gdy test Welcha |t| ≥ 2 i ≥ 5 meczów po obu stronach",
"difference vs previous version: real when Welch test |t| ≥ 2 and ≥ 5 matches on both sides"
],
[
"Battle.net",
"Battle.net"
],
[
"Aplikacja Xbox",
"Xbox app"
],
[
"aplikacja Xbox",
"Xbox app"
],
[
"Platforma gry",
"Game platform"
],
[
"Automatycznie – tam, gdzie gra jest zainstalowana",
"Automatic – where the game is installed"
],
[
"Aplikacja Xbox (PC Game Pass)",
"Xbox app (PC Game Pass)"
],
[
"Nie wykryto zainstalowanej gry – Graj uruchomi ją przez Steam.",
"No installed game found – Play will start it via Steam."
],
[
"Gotowość do gry, przycisk Graj i tryb gry także wtedy, gdy uruchomisz grę sam – ze Steama, z Battle.net albo z aplikacji Xbox.",
"Ready-to-play check, Play button and game mode – also when you start the game yourself from Steam, Battle.net or the Xbox app."
],
[
"Battle.net uruchamia grę…",
"Battle.net is starting the game…"
],
[
"Aplikacja Xbox uruchamia grę…",
"Xbox app is starting the game…"
],
[
"Steam nie uruchomi gry, dopóki proces nie zniknie",
"Steam won't start the game until the process is gone"
],
[
"Battle.net nie uruchomi gry, dopóki proces nie zniknie",
"Battle.net won't start the game until the process is gone"
],
[
"Aplikacja Xbox nie uruchomi gry, dopóki proces nie zniknie",
"The Xbox app won't start the game until the process is gone"
],
[
"Posprzątane – launcher zamknięty",
"Cleaned up – launcher closed"
],
[
"Steam wolny",
"Steam free"
],
[
"Gdy gra nie ruszy – kliknij Graj w Battle.net",
"If the game doesn't start – click Play in Battle.net"
],
[
"W tle",
"Busy"
],
[
"brak",
"none"
],
[
"Windows Update instaluje",
"Windows Update installing"
],
[
"po aktualizacji",
"after an update"
],
[
"Restart",
"Restart"
],
[
"Brak okna gry przez 5 minut",
"No game window for 5 minutes"
],
[
"Gdy nie zniknie: restart komputera",
"If it doesn't go away: restart the PC"
],
[
"Gra nie wystartowała",
"The game didn't start"
],
[
"Gra po awarii jeszcze się zamyka",
"The game is still closing after a crash"
],
[
"Gra się zamyka",
"Game closing"
],
[
"Po awarii",
"After crash"
],
[
"Zwykle kilka minut – tryb gry poczeka",
"Usually a few minutes – game mode will wait"
],
[
"Zamknąć grę?",
"Close the game?"
],
[
"Z meczu wyjdziesz od razu",
"You'll leave the match immediately"
],
[
"Sesja zostanie zapisana",
"The session will be saved"
],
[
"Szczegóły w dzienniku",
"Details in the log"
],
[
"Tryb gry zakończony",
"Game mode ended"
],
[
"Pytanie",
"Question"
],
[
"Przerwany",
"Interrupted"
],
[
"Klik: panel na żywo · Zakończ w panelu",
"Click: live panel · End in the panel"
],
[
"COD Godmode · na żywo",
"COD Godmode · live"
],
[
"Błąd COD Godmode",
"COD Godmode error"
],
[
"Moc GPU",
"GPU power"
],
[
"Karta",
"GPU"
],
[
"Zgłoś problem…",
"Report a problem…"
],
[
"Zgłoś problem",
"Report a problem"
],
[
"Zgłoś problem otwiera formularz na GitHubie z diagnostyką: wersje, Windows, karta, platforma gry i ostatnie zdarzenia gry – bez nazwy użytkownika, ścieżek i nazw sieci. Sprawdzasz i wysyłasz go sam (potrzebne konto GitHub); diagnostyka trafia też do schowka.",
"Report a problem opens a GitHub form with diagnostics: versions, Windows, GPU, game platform and recent game events – no user name, paths or network names. You review and send it yourself (GitHub account needed); the diagnostics are also copied to the clipboard."
],
[
"Formularz na GitHubie ma już diagnostykę (bez danych osobistych) – opisz, co się stało, i wyślij. Diagnostyka jest też w schowku.",
"The GitHub form already contains the diagnostics (no personal data) – describe what happened and send it. The diagnostics are also in your clipboard."
],
[
"wszystko sprawdzone",
"all checked"
],
[
"Ustawienia zgodne",
"Settings match"
],
[
"inny tryb",
"another mode"
],
[
"brak odpowiedzi",
"no response"
],
[
"nie uruchomiona",
"not started"
],
[
"Ustawienia po sesji",
"Settings after session"
],
[
"Gra po awarii",
"Game after crash"
],
[
"Poprzednia sesja",
"Previous session"
],
[
"Ustaw ostatni benchmark jako wzorzec",
"Set last benchmark as reference"
],
[
"Jak Alt+F4 – bez przechodzenia przez menu gry",
"Like Alt+F4 – without going through the game menu"
],
[
"Uruchamianie",
"Starting"
],
[
"Pomiar po starcie gry",
"Measuring after the game starts"
],
[
"Brak aktywnej",
"None active"
],
[
"Zamknij",
"Close"
],
[
"Brak sesji",
"No session"
],
[
"brak wzorca",
"no template"
],
[
"Brak wzorca",
"No template"
],
[
"wszystko w normie",
"all normal"
],
[
"gra zaktualizowana",
"game updated"
],
[
"zmienione ustawienia",
"changed settings"
],
[
"zmienione ustawienie",
"changed setting"
],
[
"Awarie gry",
"Game crashes"
],
[
"Ustawienie NVIDIA",
"NVIDIA setting"
],
[
"Bateria",
"Battery"
],
[
"bateria",
"battery"
],
[
"Tryb gry Windows",
"Windows Game Mode"
],
[
"tryb gry Windows",
"Windows Game Mode"
],
[
"Pomiar klatek",
"Frame measurement"
],
[
"Nowa wersja na GitHubie.",
"New version on GitHub."
],
[
"brak odpowiedzi GitHuba",
"no response from GitHub"
],
[
"brak wyniku",
"no result"
],
[
"pobrany plik nie istnieje",
"the downloaded file does not exist"
],
[
"brak adresu pliku w wydaniu",
"no file address in the release"
],
[
"Otwiera pobieranie w Steam",
"Opens downloads in Steam"
],
[
"Otwiera Panel sterowania NVIDIA",
"Opens the NVIDIA Control Panel"
],
[
"otwarte",
"opened"
],
[
"Otwarte",
"Opened"
],
[
"ustawione",
"set"
],
[
"COD Godmode – uruchamiam…",
"COD Godmode – starting…"
],
[
"sprawdzam…",
"checking…"
],
[
"Czas sesji",
"Session time"
],
[
"GPU w sesji",
"GPU in session"
],
[
"CPU w sesji",
"CPU in session"
],
[
"inny limit FPS",
"different FPS cap"
],
[
"inny limit FPS – bez porównania",
"different FPS cap – not compared"
],
[
"inny generator klatek – bez porównania",
"different frame generation – not compared"
],
[
"inny render – bez porównania",
"different render – not compared"
],
[
"najsłabsze klatki",
"slowest frames"
],
[
"trwa przerwa",
"drop in progress"
],
[
"zapisano",
"saved"
],
[
"stan wzorca",
"template state"
],
[
"z rdzeniem procesora na 95–100% – zamknij programy w tle",
"with a CPU core at 95–100% – close background programs"
],
[
"brak internetu",
"no internet"
],
[
"Programy",
"Apps"
],
[
"od myszy do obrazu",
"mouse to display"
],
[
"od pada do obrazu",
"controller to display"
],
[
"sterownik AMD",
"AMD driver"
],
[
"sterownik Intel",
"Intel driver"
],
[
"Sterownik AMD",
"AMD driver"
],
[
"Sterownik Intel",
"Intel driver"
],
[
"AMD",
"AMD"
],
[
"Intel",
"Intel"
],
[
"PEŁNY EKRAN",
"FULL SCREEN"
],
[
"Udostępnij",
"Share"
],
[
"Obrazek z wynikiem sesji – do schowka i do folderu Obrazy\\COD Godmode",
"Session result image – to the clipboard and the Pictures\\COD Godmode folder"
],
[
"Test A/B ustawień…",
"A/B settings test…"
],
[
"Test A/B ustawień",
"A/B settings test"
],
[
"jedna zmiana · mecze przed i po",
"one change · matches before and after"
],
[
"Bez testu",
"No test"
],
[
"Brak propozycji",
"No suggestions"
],
[
"z ostatnich meczów – wybierz jedną",
"from recent matches – pick one"
],
[
"potrzebne co najmniej 3 mecze z ostatnich 30 dni",
"needs at least 3 matches from the last 30 days"
],
[
"ustawienia pasują do ostatnich meczów",
"settings fit your recent matches"
],
[
"Prawdziwe klatki",
"Real frames"
],
[
"czas na limicie klatek",
"time at the frame cap"
],
[
"Karta ≥95%",
"GPU ≥95%"
],
[
"czas karty na limicie",
"GPU time at its limit"
],
[
"Testuj",
"Test"
],
[
"Czeka na Graj",
"Waiting for Play"
],
[
"Wynik gotowy",
"Result ready"
],
[
"Trwa",
"Running"
],
[
"meczów z nową wartością",
"matches with the new value"
],
[
"Zostaw zmianę – nowa wartość zostaje we wzorcu",
"Keep the change – the new value stays in the template"
],
[
"Zostaw",
"Keep it"
],
[
"Cofnij",
"Revert"
],
[
"Przerwij",
"Stop"
],
[
"Szczegóły",
"Details"
],
[
"Otwieram",
"Opening"
],
[
"Zmienione",
"Changed"
],
[
"Zostawione",
"Kept"
],
[
"Cofnięte",
"Reverted"
],
[
"Trwa inny test",
"Another test running"
],
[
"Brak testu",
"No test"
],
[
"Zmiana jest we wzorcu – wejdzie do gry przy następnym starcie przez Graj (przy zamkniętej grze).",
"The change is in the template – the game gets it at the next start via Play (with the game closed)."
],
[
"zostaw",
"keep"
],
[
"cofnij",
"revert"
],
[
"niższe opóźnienie",
"lower latency"
],
[
"opóźnienie wzrosło",
"latency went up"
],
[
"więcej czasu na limicie",
"more time at the cap"
],
[
"więcej prawdziwych klatek",
"more real frames"
],
[
"ładniejszy obraz bez straty",
"prettier image at no cost"
],
[
"bez wyraźnej różnicy",
"no clear difference"
],
[
"kliknij, żeby zostawić albo cofnąć",
"click to keep or revert"
],
[
"Model DLSS: Transformer → CNN",
"DLSS model: Transformer → CNN"
],
[
"Karta ma zapas – wyższe cienie (mniej „kwadratowe”) mogą nic nie kosztować.",
"GPU has headroom – higher shadows (less blocky) may cost nothing."
],
[
"Widżet na pulpit (Rainmeter)",
"Desktop widget (Rainmeter)"
],
[
"Widżet na pulpit",
"Desktop widget"
],
[
"Sprawdzam gotowość…",
"Checking readiness…"
],
[
"Brak internetu",
"No internet"
],
[
"Gotowy do gry",
"Ready to play"
],
[
"opóźnienie ms",
"latency ms"
],
[
"prawdziwe kl/s",
"real fps"
],
[
"COD Godmode nie działa",
"COD Godmode is not running"
],
[
"na limicie",
"at cap"
],
[
"Gotowość",
"Readiness"
],
[
"kl/s",
"fps"
],
[
"Skórka jest gotowa – włącz ją w Rainmeterze: ikona Rainmetera → Skórki → COD Godmode → Status → Status.ini.",
"The skin is ready – load it in Rainmeter: Rainmeter icon → Skins → COD Godmode → Status → Status.ini."
],
[
"Widżet działa w programie Rainmeter (rainmeter.net) – po jego instalacji wybierz tę opcję jeszcze raz.",
"The widget runs in Rainmeter (rainmeter.net) – install it, then choose this option again."
],
[
"Widżet COD Godmode jest na pulpicie – przeciągnij go myszą, kółkiem zmienisz rozmiar.",
"The COD Godmode widget is on your desktop – drag it with the mouse, scroll to resize."
],
[
"USTAWIENIA GRY – WZORZEC",
"GAME SETTINGS – TEMPLATE"
],
[
"Graj przy każdym starcie przywraca ustawienia gry z wzorca. Zmieniłeś je w grze celowo? Zapisz je jako nowy wzorzec – poprzedni trafia do kopii zapasowych.",
"Play restores the game settings from the template at every start. Changed them in the game on purpose? Save them as the new template – the previous one goes to backups."
],
[
"Zapisz obecne ustawienia gry jako wzorzec",
"Save current game settings as template"
],
[
"Przywróć ustawienia z wzorca",
"Restore settings from template"
],
[
"Na pewno? Kliknij jeszcze raz",
"Sure? Click again"
],
[
"Zapisz jako wzorzec",
"Save as template"
],
[
"Zmieniłeś je celowo? Obecne ustawienia gry mogą zostać nowym wzorcem",
"Changed them on purpose? Your current game settings can become the new template"
],
[
"Obecne ustawienia gry (i sterownika NVIDIA) stają się wzorcem – Graj przestanie je cofać. Poprzedni wzorzec trafia do kopii zapasowych.",
"Your current game (and NVIDIA driver) settings become the template – Play stops reverting them. The previous template goes to backups."
],
[
"zapisuję…",
"saving…"
],
[
"poprawiam…",
"fixing…"
],
[
"trwa…",
"in progress…"
],
[
"gra działa",
"game running"
],
[
"Brak wzorca – Graj nie pilnuje ustawień gry",
"No template – Play does not guard the game settings"
],
[
"Zapisano – wzorzec był już zgodny z grą",
"Saved – the template already matched the game"
],
[
"Nie zapisano – gra działa",
"Not saved – the game is running"
],
[
"Nie zapisano – szczegóły w dzienniku ikony",
"Not saved – details in the tray icon log"
],
[
"Nie udało się uruchomić Kontroli ustawień",
"Could not start the settings check"
],
[
"Gra działa – zapis i przywracanie po zamknięciu gry",
"Game running – save and restore after the game closes"
],
[
"Przywracam ustawienia gry z wzorca – lista zmian w dzienniku ikony",
"Restoring game settings from the template – list of changes in the tray icon log"
],
[
"Wyświetlanie",
"Display"
],
[
"Skalowanie i generowanie klatek",
"Upscaling and frame generation"
],
[
"Szczegóły i tekstury",
"Details and textures"
],
[
"Cienie i oświetlenie",
"Shadows and lighting"
],
[
"Efekty i widok",
"Effects and view"
],
[
"Tryb wyświetlania",
"Display mode"
],
[
"Preferowany tryb wyświetlania",
"Preferred display mode"
],
[
"Własny limit klatek",
"Custom frame rate limit"
],
[
"Limit klatek w grze",
"Gameplay frame rate limit"
],
[
"Synchronizacja pionowa (V-Sync)",
"V-Sync"
],
[
"Dynamiczna rozdzielczość",
"Dynamic resolution"
],
[
"Rozdzielczość renderowania (%)",
"Render resolution (%)"
],
[
"DLSS Super Resolution – tryb",
"DLSS Super Resolution – mode"
],
[
"Wyostrzanie DLSS",
"DLSS sharpness"
],
[
"Generowanie klatek DLSS",
"DLSS Frame Generation"
],
[
"Generowanie klatek – tryb",
"Frame generation – mode"
],
[
"Generowanie klatek – mnożnik",
"Frame generation – multiplier"
],
[
"Generowanie klatek – mnożnik (2)",
"Frame generation – multiplier (2)"
],
[
"Generowanie dynamiczne – cel kl/s",
"Dynamic frame generation – target fps"
],
[
"Cieniowanie o zmiennej szybkości (VRS)",
"Variable rate shading (VRS)"
],
[
"Docelowe użycie pamięci karty (VRAM)",
"VRAM scale target"
],
[
"Rozdzielczość tekstur (0 = najwyższa)",
"Texture resolution (0 = highest)"
],
[
"Filtrowanie tekstur",
"Texture filtering"
],
[
"Jakość modeli",
"Model quality"
],
[
"Jakość cząsteczek",
"Particle quality"
],
[
"Jakość fizyki",
"Physics quality"
],
[
"Jakość terenu",
"Terrain quality"
],
[
"Teselacja",
"Tessellation"
],
[
"Poziom podziału siatki",
"Subdivision level"
],
[
"Pomijanie poziomów szczegółów (STLodSkip)",
"LOD skip (STLodSkip)"
],
[
"Jakość shaderów",
"Shader quality"
],
[
"Jakość cieniowania",
"Shading quality"
],
[
"Wątki renderowania",
"Renderer worker threads"
],
[
"Jakość cieni",
"Shadow quality"
],
[
"Filtrowanie cieni",
"Shadow filtering"
],
[
"Cienie w przestrzeni ekranu",
"Screen space shadows"
],
[
"Rozdzielczość statycznych cieni słońca",
"Static sun shadow resolution"
],
[
"Oświetlenie otoczenia (AO)",
"Ambient lighting (AO)"
],
[
"Efekty wolumetryczne",
"Volumetric quality"
],
[
"Efekty wolumetryczne (2)",
"Volumetric quality (2)"
],
[
"Pogoda wolumetryczna",
"Weather grid volumes"
],
[
"Odbicia w przestrzeni ekranu (SSR)",
"Screen space reflections (SSR)"
],
[
"Odbicia SSR (2)",
"Screen space reflections (2)"
],
[
"Sondy odbić w połowie rozdzielczości",
"Half-resolution reflection probes"
],
[
"Kaustyka wody",
"Water caustics"
],
[
"Pole widzenia (FOV)",
"Field of view (FOV)"
],
[
"Skalowanie FOV przy celowaniu",
"ADS field of view scaling"
],
[
"Jakość głębi ostrości",
"Depth of field quality"
],
[
"Głębia ostrości",
"Depth of field"
],
[
"Rozmycie ruchu",
"Motion blur"
],
[
"Rozmycie ruchu broni",
"Weapon motion blur"
],
[
"Rozmycie zależne od prędkości",
"Velocity-based blur"
],
[
"Łuski",
"Shell casings"
],
[
"Ograniczenie krwi",
"Blood limit"
],
[
"Limit ciał",
"Corpse limit"
],
[
"Ślady tylko od graczy",
"Marks from players only"
],
[
"Wł.",
"On"
],
[
"Wył.",
"Off"
],
[
"w grze teraz",
"in game now"
],
[
"Graj przy każdym starcie przywraca ustawienia gry z wzorca. Zmieniłeś je w grze celowo? Zapisz je jako nowy wzorzec – poprzedni trafia do kopii zapasowych. Po grze, gdy coś zmienisz, COD Godmode sam zapyta: zapisać czy przywrócić.",
"Play restores the game settings from the template at every start. Changed them in the game on purpose? Save them as the new template – the previous one goes to backups. After a game in which you changed something, COD Godmode asks: save or restore."
],
[
"Wartości wzorca ułożone jak w menu grafiki gry. Zmiana na liście trafia do wzorca po kliknięciu Zapisz u dołu okna – gra dostanie ją przy następnym Graj (albo od razu: Przywróć ustawienia z wzorca, przy zamkniętej grze). Na żółto: inna wartość w grze teraz.",
"Template values laid out like the game graphics menu. A change in the list goes into the template when you click Save at the bottom – the game gets it at the next Play (or right away: Restore settings from template, with the game closed). In yellow: a different value in the game now."
],
[
"POMOCNIK SYSTEMOWY",
"SYSTEM HELPER"
],
[
"Zmiany w Windows wymagają uprawnień administratora. Pomocnik to zadanie w Harmonogramie zadań, które uruchamia tylko COD Godmode (na starcie i końcu gry albo po kliknięciu Zapisz). Jedna zgoda teraz – potem bez okien zgody. Każdą zmianę da się cofnąć.",
"Changes in Windows need administrator rights. The helper is a Task Scheduler task that only COD Godmode runs (at the start and end of a game, or when you click Save). One consent now – no consent windows afterwards. Every change can be undone."
],
[
"Włącz pomocnika (zgoda administratora)",
"Enable helper (administrator consent)"
],
[
"Zaktualizuj pomocnika (zgoda administratora)",
"Update helper (administrator consent)"
],
[
"Usuń pomocnika i cofnij zmiany",
"Remove helper and undo changes"
],
[
"Dziennik pomocnika",
"Helper log"
],
[
"NA CZAS GRY – PO GRZE WRACA",
"DURING THE GAME – RESTORED AFTERWARDS"
],
[
"Sesja bez przeszkód: wstrzymaj Windows Update i indeksowanie",
"Uninterrupted session: pause Windows Update and indexing"
],
[
"Pauza aktualizacji (sama wygasa po 12 h), zatrzymane pobieranie w tle i indeksowanie plików. Trwającej instalacji nie przerywa. OneDrive, iCloud i Łącze z telefonem tryb gry zamyka już teraz.",
"Update pause (expires by itself after 12 h), background downloads and file indexing stopped. A running installation is not interrupted. Game mode already closes OneDrive, iCloud and Phone Link."
],
[
"Wyłącz Wi-Fi, gdy gra idzie po kablu",
"Turn Wi-Fi off when the game runs over cable"
],
[
"Karta Wi-Fi w tle co chwilę szuka sieci – to potrafi dawać skoki pingu. Gdy internet idzie po kablu, Wi-Fi jest wyłączone na czas gry.",
"A Wi-Fi adapter keeps scanning for networks in the background – that can cause ping spikes. When the internet runs over cable, Wi-Fi is off for the game."
],
[
"NA STAŁE – Z COFANIEM",
"PERMANENT – WITH UNDO"
],
[
"Karta sieciowa bez oszczędzania energii",
"Network adapter without power saving"
],
[
"Energy-Efficient Ethernet, Green Ethernet i podobne – usypianie łącza między pakietami. Przy zmianie karta rozłączy się na kilka sekund.",
"Energy-Efficient Ethernet, Green Ethernet and similar – the link dozes between packets. When changed, the adapter disconnects for a few seconds."
],
[
"Wysoki priorytet procesora i dysku dla gry",
"High CPU and disk priority for the game"
],
[
"Ustawienie Windows dla cod.exe (Image File Execution Options) – bez dotykania procesu gry, bezpieczne dla anti-cheata. Działa od następnego uruchomienia gry.",
"A Windows setting for cod.exe (Image File Execution Options) – without touching the game process, safe for anti-cheat. Works from the next game start."
],
[
"Wyklucz folder gry i cache shaderów ze skanowania Defendera",
"Exclude the game folder and shader caches from Defender scanning"
],
[
"Mniej przycięć przy wczytywaniu map i kompilacji shaderów. Te foldery nie będą skanowane w czasie rzeczywistym – reszta komputera bez zmian.",
"Fewer stutters when loading maps and compiling shaders. These folders are not scanned in real time – the rest of the computer is unchanged."
],
[
"STRAŻNIK W TRAKCIE GRY",
"IN-GAME WATCHDOG"
],
[
"Zawsze włączony: co ok. 20 s zapisuje programy, które w trakcie gry zajmowały procesor lub dysk – w raporcie sesji (PRZESZKODY W TLE) z podpowiedzią, co z nimi zrobić.",
"Always on: about every 20 s it records programs that used the CPU or disk during the game – in the session report (BACKGROUND INTERFERENCE) with a hint on what to do."
],
[
"Pomocnik nie jest włączony – funkcje poniżej wymagają jednej zgody administratora",
"The helper is not enabled – the features below need one administrator consent"
],
[
"Pomocnik włączony – jest nowsza wersja: kliknij Zaktualizuj pomocnika",
"Helper enabled – a newer version is available: click Update helper"
],
[
"Pomocnik włączony · bez okien zgody przy grze",
"Helper enabled · no consent windows during games"
],
[
"Pomocnik włączony · bez okien zgody przy grze · teraz aktywne zmiany na czas gry",
"Helper enabled · no consent windows during games · game-time changes active now"
],
[
"czekam na zgodę administratora…",
"waiting for administrator consent…"
],
[
"zgoda administratora nie została udzielona",
"administrator consent was not given"
],
[
"usuwam i cofam zmiany…",
"removing and undoing changes…"
],
[
"pomocnik nie odpowiada",
"the helper does not respond"
],
[
"brak pliku Pomocnik_COD.ps1 – zainstaluj COD Godmode ponownie",
"Pomocnik_COD.ps1 missing – reinstall COD Godmode"
],
[
"Dane pojawią się po najbliższej sesji.",
"Data appears after the next session."
],
[
"Zmienione ustawienia gry",
"Changed game settings"
],
[
"w grze inaczej niż we wzorcu",
"different in the game than in the template"
],
[
"Po grze",
"After the game"
],
[
"wzorzec → teraz w grze",
"template → now in the game"
],
[
"Zgodne",
"Matching"
],
[
"gra ma ustawienia z wzorca",
"the game has the template settings"
],
[
"Zapisz – te ustawienia zostają jako nowy wzorzec, Graj przestanie je cofać. Przywróć – gra wraca do wzorca (przy następnym Graj i tak by wróciła).",
"Save – these settings become the new template, Play stops reverting them. Restore – the game goes back to the template (it would at the next Play anyway)."
],
[
"Przywróć wzorzec",
"Restore template"
],
[
"Przywróć",
"Restore"
],
[
"Później",
"Later"
],
[
"Obecne ustawienia gry stają się wzorcem – poprzedni trafia do kopii zapasowych",
"Current game settings become the template – the previous one goes to backups"
],
[
"Gra wraca do ustawień z wzorca (tylko przy zamkniętej grze)",
"The game goes back to the template settings (only with the game closed)"
],
[
"Wzorzec ustawień gry",
"Game settings template"
],
[
"Ustawienia gry przywrócone",
"Game settings restored"
],
[
"Gra działa – przywrócę wzorzec przy zamkniętej grze (Graj robi to przy starcie)",
"The game is running – I will restore the template with the game closed (Play does it at start)"
],
[
"Funkcje systemowe",
"System features"
],
[
"Pomocnik systemowy usunięty",
"System helper removed"
],
[
"PRZESZKODY W TLE",
"BACKGROUND INTERFERENCE"
],
[
"skanowanie Microsoft Defender – Ustawienia → System: wykluczenia Defendera",
"Microsoft Defender scan – Settings → System: Defender exclusions"
],
[
"Windows Update – Ustawienia → System: sesja bez przeszkód",
"Windows Update – Settings → System: uninterrupted session"
],
[
"indeksowanie Windows – Ustawienia → System: sesja bez przeszkód",
"Windows indexing – Settings → System: uninterrupted session"
],
[
"Start",
"Startup"
],
[
"Wygląd",
"Appearance"
],
[
"Tło paneli",
"Panel background"
],
[
"Dotyczy paneli, podglądu po najechaniu i tego okna.",
"Applies to panels, the hover preview and this window."
],
[
"Przezroczystość szyby",
"Glass transparency"
],
[
"Więcej = więcej tapety (zawsze rozmytej). Przy bardzo jasnej tapecie zmniejsz.",
"More = more wallpaper (always blurred). Lower it with a very bright wallpaper."
],
[
"Język · Language",
"Language · Język"
],
[
"Na czas gry",
"During the game"
],
[
"Po sesji",
"After the session"
],
[
"Progi uwag (ikona i podgląd)",
"Alert thresholds (icon and preview)"
],
[
"Wzorzec",
"Template"
],
[
"Pomocnik systemowy",
"System helper"
],
[
"Na czas gry – po grze wraca",
"During the game – restored afterwards"
],
[
"Na stałe – z cofaniem",
"Permanent – with undo"
],
[
"Strażnik w trakcie gry",
"In-game watchdog"
],
[
"Rodzaje",
"Types"
],
[
"Cisza nocna",
"Quiet hours"
],
[
"Godziny ciszy",
"Quiet hours"
],
[
"Tak wyglądają powiadomienia COD Godmode",
"This is what COD Godmode notifications look like"
],
[
"Zamykane na czas gry i przywracane po grze",
"Closed for the game and restored afterwards"
],
[
"Dodaj program",
"Add a program"
],
[
"Dźwięk w grze",
"In-game audio"
],
[
"Wyjście dźwięku, czat głosowy i mikrofon w grze",
"Sound output, voice chat and microphone in the game"
],
[
"Graj ustawia w grze wybrane urządzenie przy każdym starcie.",
"Play sets the chosen device in the game at every start."
],
[
"Diagnostyka",
"Diagnostics"
],
[
"Dzienniki",
"Logs"
],
[
"Kopie zapasowe",
"Backups"
],
[
"Folder kopii zapasowych",
"Backup folder"
],
[
"Podgląd po najechaniu na ikonę",
"Hover preview on the icon"
],
[
"Linki",
"Links"
],
[
"Aktualizacje",
"Updates"
],
[
"Wyniki wyszukiwania",
"Search results"
],
[
"Znajdź ustawienie",
"Find a setting"
],
[
"Brak wyników – spróbuj innego słowa",
"No results – try another word"
],
[
"Zapisano",
"Saved"
],
[
"tryb gry: od następnej sesji",
"game mode: from the next session"
],
[
"Bez zmian – wszystko zapisane",
"No changes – everything is saved"
],
[
"Zamykaj na czas gry",
"Close for the game"
],
[
"Włączone",
"On"
],
[
"Wyłączone",
"Off"
],
[
"Zamknij (Esc)",
"Close (Esc)"
],
[
"COD Godmode · Ustawienia",
"COD Godmode · Settings"
],
[
"Optymalizacja gry przy starcie",
"Game optimisation at start"
],
[
"Tryb gry przygotowuje komputer i grę przy każdym starcie – po grze wszystko wraca",
"Game mode prepares the PC and the game on every start – everything returns after the game"
],
[
"Zawsze: ustawienia gry z wzorca, limit klatek, dźwięk, zamknięte programy w tle (OneDrive, iCloud, Łącze z telefonem) i strażnik przeszkód w tle. Do tego przełączniki poniżej i funkcje na stronie System.",
"Always: game settings from the template, frame limit, audio, background apps closed (OneDrive, iCloud, Phone Link) and the background watchdog. Plus the switches below and the features on the System page."
],
[
"Tryb własny Legion na czas gry",
"Legion Custom mode while playing"
],
[
"Legion Toolkit przełącza laptop w Tryb własny (pełna moc procesora i karty graficznej) przy starcie trybu gry; po grze wraca poprzedni tryb.",
"Legion Toolkit switches the laptop to Custom mode (full CPU and GPU power) when game mode starts; the previous mode returns after the game."
],
[
"Zasilanie Windows: Najlepsza wydajność na czas gry",
"Windows power mode: Best performance while playing"
],
[
"Tryb zasilania z Ustawień Windows (System → Zasilanie) przełączany przy starcie trybu gry, po grze wraca poprzedni. Bez uprawnień administratora.",
"The power mode from Windows Settings (System → Power) is switched when game mode starts; the previous one returns after the game. No administrator rights needed."
],
[
"Więcej optymalizacji Windows",
"More Windows optimisations"
],
[
"Wstrzymanie Windows Update i indeksowania, Wi-Fi wyłączone przy kablu, karta sieciowa bez oszczędzania energii, wyższy priorytet gry, wykluczenia Defendera.",
"Pausing Windows Update and indexing, Wi-Fi off on cable, network adapter without power saving, higher game priority, Defender exclusions."
],
[
"Otwórz stronę System",
"Open the System page"
],
[
"Wymaga Lenovo Legion Toolkit (laptopy Lenovo Legion) – na tym komputerze go nie ma.",
"Requires Lenovo Legion Toolkit (Lenovo Legion laptops) – not found on this PC."
],
[
"w grze",
"in game"
],
[
"zasilanie",
"power"
],
[
"Najlepsza wydajność",
"Best performance"
],
[
"Zrównoważony",
"Balanced"
],
[
"Lepsza bateria",
"Better battery"
],
[
"Najlepsza efektywność energetyczna",
"Best power efficiency"
],
[
"Wydajność",
"Performance"
],
[
"Cichy",
"Quiet"
],
[
"Ekstremalny",
"Extreme"
],
[
"Teraz",
"Now"
],
[
"Teraz: bez przełączania trybów zasilania",
"Now: no power mode switching"
],
[
"Pomocnik nie jest włączony – zaznacz funkcje poniżej i kliknij Zapisz (Windows poprosi raz o zgodę administratora)",
"Helper is not enabled – tick the features below and click Save (Windows asks once for administrator consent)"
],
[
"pomocnik systemowy (zgoda administratora)",
"system helper (administrator consent)"
],
[
"optymalizacja gry",
"game optimisation"
],
[
"Funkcje systemowe zapisane, ale bez zgody administratora nie zadziałają – System → Włącz pomocnika.",
"System features saved, but they will not work without administrator consent – System → Enable helper."
],
[
"pomocnik systemowy do aktualizacji – Ustawienia → System → Zaktualizuj pomocnika (naprawi Wi-Fi wyłączone po grze)",
"system helper needs an update – Settings → System → Update helper (fixes Wi-Fi left off after the game)"
],
[
"program w tle",
"background program"
],
[
"PRAWDZIWE KLATKI",
"REAL FRAMES"
],
[
"za mało danych",
"not enough data"
],
[
"z programem w tle (skok procesora albo dysku) – nazwy przy meczu w tabeli MECZE",
"with a background program (CPU or disk spike) – names next to the match in the MATCHES table"
],
[
"z programem w tle (skok procesora albo dysku) – nazwy w raporcie przy meczu",
"with a background program (CPU or disk spike) – names in the report next to the match"
],
[
"pomocnik systemowy do aktualizacji – Ustawienia → System → Zaktualizuj pomocnika (pomiar procesu System w czasie gry)",
"system helper needs an update – Settings → System → Update helper (measuring the System process during the game)"
],
[
"Pauza aktualizacji (sama wygasa po 12 h), zatrzymane pobieranie w tle i indeksowanie plików. Trwającej instalacji nie przerywa. Do tego pomiar, które sterowniki obciążają proces System (tylko odczyt). OneDrive, iCloud i Łącze z telefonem tryb gry zamyka już teraz.",
"Update pause (expires by itself after 12 h), background downloads and file indexing stopped. A running installation is not interrupted. Plus a measurement of which drivers load the System process (read-only). Game mode already closes OneDrive, iCloud and Phone Link."
],
[
"Programy w tle na rdzenie oszczędne na czas gry",
"Background programs on efficiency cores while playing"
],
[
"Tryb wydajności Windows dla programów w tle (Steam, SteelSeries, Afterburner, Legion Toolkit, iCloud, WebView): procesor wykonuje je na rdzeniach oszczędnych, rdzenie wydajne zostają dla gry. Nic nie jest zamykane, po grze wraca normalnie.",
"Windows efficiency mode for background programs (Steam, SteelSeries, Afterburner, Legion Toolkit, iCloud, WebView): the CPU runs them on efficiency cores and leaves the performance cores to the game. Nothing is closed; everything returns to normal after the game."
],
[
"Dźwięk po skanie startowym gry",
"Sound after the game start-up scan"
],
[
"programy w tle",
"background programs"
],
[
"Przez pierwsze minuty po starcie gry proces System zajmuje cały rdzeń (najpewniej antycheat) i przycięć jest więcej. Krótki dźwięk, gdy to minie – wtedy najlepiej zaczynać mecz.",
"For the first minutes after the game starts the System process keeps a whole core busy (most likely the anti-cheat) and stutters are more frequent. A short sound when it is over – the best moment to start a match."
],
[
"Programy w tle tylko na rdzeniach oszczędnych (przypięcie)",
"Background programs only on efficiency cores (pinning)"
],
[
"Mocniejsza wersja opcji powyżej (działa razem z nią): programy w tle mogą działać wyłącznie na rdzeniach oszczędnych, więc nawet na chwilę nie zabierają rdzeni wydajnych grze. Programy uruchomione jako administrator obsługuje pomocnik systemowy. Po grze wraca normalnie.",
"A stronger version of the option above (works together with it): background programs may run only on efficiency cores, so they never take the performance cores from the game, not even for a moment. Programs running as administrator are handled by the system helper. Everything returns to normal after the game."
],
[
"pomocnik systemowy do aktualizacji – Ustawienia → System → Zaktualizuj pomocnika (programy administratora w tle na rdzenie oszczędne)",
"system helper needs an update – Settings → System → Update helper (administrator background programs on efficiency cores)"
],
[
"przerwania sterowników",
"driver interrupts"
],
[
"klatka: silnik gry",
"frame: game engine"
],
[
"klatka: karta",
"frame: GPU"
],
[
"klatka: wyświetlanie",
"frame: display"
],
[
"z przerwaniami sterowników (DPC) – sterownik zajmuje rdzeń; sprawdź sterowniki sieci, dźwięku i karty",
"with driver interrupts (DPC) – a driver keeps a core busy; check network, sound and GPU drivers"
],
[
"w walce",
"in combat"
],
[
"PRZYCIĘCIA W WALCE",
"STUTTERS IN COMBAT"
],
[
"WALKA",
"COMBAT"
],
[
"MAPA, MENU",
"MAP, MENU"
],
[
"W walce",
"In combat"
],
[
"Mapa, menu (poza walką)",
"Map, menu (outside combat)"
],
[
"przycięcia w walce na godz.",
"stutters in combat per hour"
],
[
"Przycięcia w walce",
"Stutters in combat"
],
[
"Limit klatek w menu",
"Frame limit in menus"
],
[
"V-Sync w menu",
"V-Sync in menus"
],
[
"Karta ostatniej sesji (do schowka)",
"Last session card (to clipboard)"
],
[
"ostatnie sesje",
"recent sessions"
],
[
"Karta sesji",
"Session card"
],
[
"Brak zapisanej sesji (co najmniej 5 minut gry).",
"No saved session (at least 5 minutes of play)."
],
[
"Nowy rekord!",
"New record!"
],
[
"Czysta gra",
"Clean play"
],
[
"Karta cieplejsza niż zwykle",
"GPU hotter than usual"
],
[
"Karta sesji (obrazek) – do schowka (Discord: Ctrl+V) i do folderu Obrazy\\COD Godmode",
"Session card (image) – to the clipboard (Discord: Ctrl+V) and to the Pictures\\COD Godmode folder"
],
[
"TABLICA WYNIKÓW",
"SCOREBOARD"
],
[
"Wyniki",
"Scores"
],
[
"KARTA",
"GPU"
],
[
"Rekord opóźnienia (mecz)",
"Latency record (match)"
],
[
"Seria bez przycięć w walce",
"Streak without stutters in combat"
],
[
"brak pomiaru w ostatniej sesji",
"not measured in the last session"
],
[
"przebieg po co najmniej 2 sesjach",
"trend after at least 2 sessions"
],
[
"Tablica wyników pojawi się po pierwszej sesji ≥10 min",
"The scoreboard appears after the first session of 10+ min"
],
[
"Karta częściej na limicie mocy",
"GPU at the power limit more often"
],
[
"Balans",
"Balanced"
],
[
"seria",
"streak"
],
[
"bez przycięć",
"without stutters"
],
[
"przy starcie gry",
"at game start"
],
[
"trwa test A/B – najpierw go zakończ",
"an A/B test is running – finish it first"
],
[
"nieznany profil",
"unknown profile"
],
[
"Profil grafiki",
"Graphics profile"
],
[
"Ten profil jest już ustawiony",
"This profile is already set"
],
[
"Zapisane i ustawione w grze",
"Saved and applied to the game"
],
[
"Zapisane – gra dostanie profil przy następnym Graj",
"Saved – the game gets the profile at the next Play"
],
[
"Brak trybu DLSS we wzorcu – najpierw zapisz ustawienia gry jako wzorzec",
"No DLSS mode in the template – save the game settings as the template first"
],
[
"Trwa test A/B – najpierw go zakończ",
"An A/B test is running – finish it first"
],
[
"Opóźnienie: DLSS Ultra Performance – niższe opóźnienie i więcej prawdziwych klatek. Balans: DLSS Maximum Performance – ładniejszy obraz, opóźnienie ok. 2 ms wyższe. Działa od razu, bez Zapisz. Generator klatek, Reflex i reszta ustawień bez zmian.",
"Latency: DLSS Ultra Performance – lower latency and more real frames. Balanced: DLSS Maximum Performance – nicer image, latency about 2 ms higher. Applies at once, without Save. Frame generation, Reflex and the other settings stay the same."
],
[
"Gotowość i tryb gry działają także, gdy uruchomisz grę ze Steama, Battle.net albo Xbox.",
"Readiness and game mode also work when you start the game from Steam, Battle.net or Xbox."
],
[
"Ikona pojawia się kilka sekund po zalogowaniu. Bez uprawnień administratora.",
"The icon appears a few seconds after you sign in. No administrator rights."
],
[
"Panele, powiadomienia, menu i raport. To okno zmieni język przy następnym otwarciu.",
"Panels, notifications, menu and report. This window changes language the next time it opens."
],
[
"Zawsze: ustawienia z wzorca, limit klatek, dźwięk i zamykanie programów w tle. Resztę włączasz poniżej i na stronie System.",
"Always: template settings, frame limit, sound and closing background programs. The rest is below and on the System page."
],
[
"Przełączany przy starcie, po grze wraca poprzedni.",
"Switched at the start; the previous one returns after the game."
],
[
"Rdzenie wydajne zostają dla gry. Nic nie jest zamykane.",
"Performance cores stay free for the game. Nothing is closed."
],
[
"Mocniejsza wersja opcji powyżej: programy w tle ani na chwilę nie zabierają rdzeni wydajnych.",
"A stronger version of the option above: background programs never take performance cores, even for a moment."
],
[
"Po starcie gry przez kilka minut jest więcej przycięć. Dźwięk oznacza, że można zaczynać mecz.",
"For a few minutes after the game starts there are more stutters. The sound means you can start a match."
],
[
"Windows Update, Wi-Fi, karta sieciowa, priorytet gry i Defender.",
"Windows Update, Wi-Fi, network card, game priority and Defender."
],
[
"Opóźnienie: DLSS Ultra Performance. Balans: ładniejszy obraz, opóźnienie ok. 2 ms wyższe. Działa od razu, bez Zapisz.",
"Latency: DLSS Ultra Performance. Balanced: nicer image, latency about 2 ms higher. Applies at once, without Save."
],
[
"Graj przy każdym starcie przywraca ustawienia z wzorca. Po celowej zmianie w grze zapisz je jako nowy wzorzec.",
"Play restores the template settings at every start. After a deliberate change in the game, save them as the new template."
],
[
"Wi-Fi szukające sieci w tle potrafi dawać skoki pingu.",
"Wi-Fi searching for networks in the background can cause ping spikes."
],
[
"Łącze nie zasypia między pakietami. Przy zmianie karta rozłączy się na kilka sekund.",
"The link does not sleep between packets. When this changes, the card disconnects for a few seconds."
],
[
"Ustawienie Windows, bez dotykania procesu gry. Działa od następnego uruchomienia gry.",
"A Windows setting that does not touch the game process. Works from the next game start."
],
[
"Mniej przycięć przy wczytywaniu map. Te foldery nie będą skanowane w czasie rzeczywistym.",
"Fewer stutters when maps load. These folders will not be scanned in real time."
],
[
"Zapisuje programy, które w trakcie gry zajmowały procesor lub dysk. Wynik jest w raporcie sesji.",
"Records programs that used the CPU or disk during the game. The result is in the session report."
],
[
"Pomaga znaleźć błędy, których nie widać.",
"Helps find errors that are not visible."
],
[
"Znika od razu po zjechaniu z ikony i nie pokazuje się w trakcie gry.",
"Disappears as soon as you leave the icon and does not show during the game."
],
[
"Instalacja tylko po kliknięciu Zainstaluj, nigdy w trakcie gry. Plik sprawdzany sumą SHA-256 z GitHuba.",
"Installs only after you click Install, never during the game. The file is checked with the SHA-256 sum from GitHub."
],
[
"Siła chromy",
"Chroma strength"
],
[
"Świecąca obwódka paneli i przycisku Graj. 0% wyłącza ją, kolory uwagi i błędu zostają.",
"The glowing edge of panels and the Play button. 0% turns it off; warning and error colours stay."
],
[
"Powolny ruch chromy",
"Slow chroma movement"
],
[
"Jeden obrót na 20 s, tylko przy otwartym panelu. W trakcie gry zawsze stoi.",
"One turn every 20 s, only while a panel is open. It always stands still during the game."
],
[
"Pokaż wszystkie pomiary",
"Show all measurements"
],
[
"Pokaż mniej",
"Show less"
],
[
"Pokaż więcej",
"Show more"
],
[
"ZMIANA WERSJI",
"VERSION CHANGE"
],
[
"CZAS NA 240 HZ W MECZACH (%)",
"TIME AT 240 HZ IN MATCHES (%)"
],
[
"OBCIĄŻENIE GPU I CPU (%)",
"GPU AND CPU LOAD (%)"
],
[
"Czas na 240 Hz w meczach",
"Time at 240 Hz in matches"
],
[
"Rekordy i serie",
"Records and streaks"
],
[
"brak pomiaru",
"no measurement"
],
[
"Czas na limicie klatek",
"Time at the frame limit"
],
[
"Karta zwalnia z gorąca",
"GPU slows down from heat"
],
[
"Wszystkie zmiany",
"All changes"
],
[
"WERDYKT",
"VERDICT"
],
[
"lepiej",
"better"
],
[
"gorzej",
"worse"
],
[
"raz lepiej, raz gorzej",
"mixed"
],
[
"bez różnicy",
"no difference"
],
[
"ZEGAR KARTY W MECZU",
"GPU CLOCK IN MATCH"
],
[
"Brak zmian z ostatnich 30 dni.",
"No changes in the last 30 days."
],
[
"Ostatnia zmiana każdego rodzaju. Werdykt po 5 porównywalnych meczach (≥10 min) przed i po – z tymi samymi pozostałymi ustawieniami.",
"Latest change of each kind. Verdict after 5 comparable matches (≥10 min) before and after, with the other settings unchanged."
],
[
"Wynik zmiany: lepiej",
"Change result: better"
],
[
"Wynik zmiany: gorzej",
"Change result: worse"
],
[
"Wynik zmiany: bez różnicy",
"Change result: no difference"
],
[
"Wynik zmiany: raz lepiej, raz gorzej",
"Change result: mixed"
],
[
"W co grasz",
"What you play"
],
[
"Od tego zależą nazwy i porady w panelach, powiadomieniach i raporcie.",
"Sets the names and tips in panels, notifications and the report."
],
[
"Różne tryby",
"Different modes"
],
[
"MECZE PRZED / PO",
"MATCHES BEFORE / AFTER"
],
[
"typowe dla dużej mapy DMZ z botami",
"typical for the large DMZ map with bots"
],
[
"typowe dla dużych map",
"typical for large maps"
],
[
"typowe dla pełnego lobby Warzone",
"typical for a full Warzone lobby"
],
[
"AWARIE GRY · CO SIĘ POWTARZA",
"GAME CRASHES · WHAT REPEATS"
],
[
"z raportów gry i dziennika Windows · ta sama awaria = to samo miejsce w kodzie gry",
"from game crash reports and the Windows log · same crash = same place in the game code"
],
[
"OSTATNIO",
"LAST"
],
[
"RAZY",
"TIMES"
],
[
"GDZIE",
"WHERE"
],
[
"PRZYCZYNA",
"CAUSE"
],
[
"PO AKTUALIZACJI GRY",
"AFTER A GAME UPDATE"
],
[
"SZCZEGÓŁY",
"DETAILS"
],
[
"MENU I START",
"MENU AND START"
],
[
"w meczu",
"in a match"
],
[
"przy starcie",
"at start"
],
[
"przy wyjściu",
"on exit"
],
[
"w menu",
"in menu"
],
[
"moment nieznany",
"moment unknown"
],
[
"przyczyny w tabeli powyżej",
"causes in the table above"
],
[
"ten sam błąd gry, nie sterownik ani karta",
"the same game bug, not the driver or GPU"
],
[
"najpewniej błąd gry",
"most likely a game bug"
],
[
"sterownik albo karta graficzna",
"graphics driver or GPU"
],
[
"przyczyna nieznana",
"cause unknown"
],
[
"wróciła mimo aktualizacji gry",
"came back despite a game update"
],
[
"czeka na aktualizację gry",
"waiting for a game update"
],
[
"Awaria gry – przyczyna i sprzątanie",
"Game crash – cause and cleanup"
],
[
"Awaria gry",
"Game crash"
],
[
"Awaria gry naprawiona",
"Game crash fixed"
],
[
"wentylatory na maksimum albo lepsze chłodzenie",
"fans at maximum or better cooling"
],
[
"wentylatory na maksimum albo lepsze chłodzenie.",
"fans at maximum or better cooling."
],
[
"bez związku z pingiem i obciążeniem – zwykle doczytywanie mapy lub shaderów",
"unrelated to ping and load – usually map or shader streaming"
],
[
"typowe dla dużej mapy DMZ z botami; grafika nic tu nie zmieni",
"typical for the large DMZ map with bots; graphics settings will not change it"
],
[
"typowe dla pełnego lobby Warzone; grafika nic tu nie zmieni",
"typical for a full Warzone lobby; graphics settings will not change it"
],
[
"typowe dla dużych map; grafika nic tu nie zmieni",
"typical for large maps; graphics settings will not change it"
],
[
"mniej obciąży ją DLSS 33%",
"DLSS 33% puts less load on it"
],
[
"DLSS jest już na 33% – zapas tylko w ustawieniach grafiki albo krzywej karty",
"DLSS is already at 33% – headroom only in graphics settings or the GPU curve"
],
[
"cofnięty",
"reverted"
],
[
"Reflex bez boost (Włączony)",
"Reflex without boost (Enabled)"
],
[
"Testy ustawień (A/B) · mecze przed i po jednej zmianie",
"Settings tests (A/B) · matches before and after one change"
],
[
"przed = 10 meczów sprzed testu (ten sam miks lekkich i ciężkich) · po = mecze z nową wartością",
"before = 10 matches from before the test (same mix of light and heavy) · after = matches with the new value"
],
[
"szczegóły na wykresie pingu",
"details on the ping chart"
],
[
"można dodać do Programów w tle (zamykane na czas gry)",
"can be added to Background programs (closed while you play)"
],
[
"proces systemu Windows",
"Windows system process"
],
[
"OneDrive – tryb gry go zamyka; wrócił w trakcie gry",
"OneDrive – game mode closes it; it came back during the game"
],
[
"Steam – pobieranie lub aktualizacja w tle",
"Steam – download or update in the background"
],
[
"telemetria Windows (zadanie zgodności) – zwykle raz na kilka dni",
"Windows telemetry (compatibility task) – usually once every few days"
],
[
"z kartą na 95–100% – pomoże DLSS 33% albo niższy limit FPS",
"with the GPU at 95–100% – DLSS 33% or a lower FPS cap helps"
],
[
"z limitem mocy karty – pomoże niższy limit FPS albo lżejsze ustawienia",
"with the GPU power limit – a lower FPS cap or lighter settings help"
],
[
"silnik gry",
"game engine"
],
[
"wyświetlanie",
"display"
],
[
"grafika (wzorzec)",
"graphics (template)"
],
[
"sterownik",
"driver"
],
[
"CZYSTA SESJA",
"CLEAN SESSION"
],
[
"NOWY REKORD",
"NEW RECORD"
],
[
"średnio w meczach",
"average in matches"
],
[
"limit klatek w meczach",
"frame cap in matches"
],
[
"brak minut walki",
"no combat minutes"
],
[
"mecze ≥5 min pojawią się tutaj po sesji z meczami",
"matches ≥5 min appear here after a session with matches"
],
[
"pierwsze rekordy po kilku meczach",
"first records after a few matches"
],
[
"wynik z czarnej skrzynki trybu gry",
"result from the game mode black box"
],
[
"Przywraca ustawienia gry z wzorca (tylko przy zamkniętej grze)",
"Restores the game settings from the template (only when the game is closed)"
],
[
"własny",
"custom"
],
[
"zmiana instancji",
"instance change"
],
[
"przygaszony = zmiana instancji",
"dimmed = instance change"
],
[
"w lobby",
"in the lobby"
],
[
"różne przyczyny, szczegóły w raporcie",
"different causes, details in the report"
],
[
"Tylko najważniejsze",
"Important only"
],
[
"Karta zwalnia z gorąca, awaria przez sterownik lub obcy program, gra czeka na aktualizację, sterownik zmienił ustawienie, nowa wersja programu albo jej nieudana instalacja. Reszta czeka w raporcie i panelu.",
"GPU slows down from heat, a crash caused by the driver or another program, the game waits for an update, the driver changed a setting, a new version of this program or its failed installation. The rest waits in the report and panel."
],
[
"Cząsteczki",
"Particles"
],
[
"Modele",
"Models"
],
[
"Teren",
"Terrain"
],
[
"Oświetlenie otoczenia",
"Ambient lighting"
],
[
"Model DLSS",
"DLSS model"
],
[
"Diagnoza",
"Diagnosis"
],
[
"Otwórz COD Godmode",
"Open COD Godmode"
],
[
"Wszystko w normie",
"All good"
],
[
"Zobacz",
"View"
],
[
"Pusto.",
"Empty."
],
[
"Zminimalizuj",
"Minimize"
],
[
"ustawienia zgodne z wzorcem",
"settings match the reference"
],
[
"Tu pojawi się podsumowanie po pierwszej sesji zagranej przez COD Godmode.",
"A summary appears here after the first session played through COD Godmode."
],
[
"Raport pojawi się po pierwszej sesji zagranej przez COD Godmode.",
"The report appears after the first session played through COD Godmode."
],
[
"W tej sesji nie było meczu dłuższego niż 5 minut.",
"No match longer than 5 minutes in this session."
],
[
"Sam sprawdza jedną zmianę grafiki naraz i zostawia lepszą. Czeka na Twoją zgodę.",
"Tests one graphics change at a time and keeps the better one. Waiting for your consent."
],
[
"Nie ma teraz nic wartego sprawdzenia – ustawienia są dopasowane.",
"Nothing worth testing right now – the settings fit."
],
[
"Nie ma teraz nic wartego sprawdzenia – ustawienia są dopasowane albo były sprawdzane w ostatnich 60 dniach.",
"Nothing worth testing right now – the settings fit or were tested in the last 60 days."
],
[
"Test zacznie się przy następnym starcie gry.",
"The test starts with the next game launch."
],
[
"Autopilot jest wstrzymany. W grze są Twoje dotychczasowe ustawienia.",
"Autopilot is paused. The game uses your existing settings."
],
[
"ostatnie 14 dni",
"last 14 days"
],
[
"ostatnie 30 dni",
"last 30 days"
],
[
"Brak problemów z ustaloną przyczyną.",
"No problems with a known cause."
],
[
"Jedna zmiana naraz · zawsze z kopią · tylko przy zamkniętej grze",
"One change at a time · always with a backup · only while the game is closed"
],
[
"Wstrzymaj",
"Pause"
],
[
"Wznów",
"Resume"
],
[
"Jak to działa",
"How it works"
],
[
"Przed każdą sesją Autopilot wybiera wariant A (obecny) albo B (z jedną zmianą grafiki). Po 8 meczach na każdym sam decyduje: zostawia nowe ustawienie, jeśli jest lepsze albo ładniejsze bez straty, w innym razie wraca stare. Wyraźnie gorszy wariant kończy przed czasem.",
"Before each session Autopilot picks variant A (current) or B (one graphics change). After 8 matches on each it decides by itself: the new setting stays if it is better, or prettier at no cost; otherwise the old one returns. A clearly worse variant ends early."
],
[
"Zgodę dajesz raz. Możesz ją cofnąć w każdej chwili – wtedy w grze zostają stare ustawienia.",
"You consent once. You can withdraw at any time – the game then keeps the old settings."
],
[
"Włącz Autopilota",
"Turn on Autopilot"
],
[
"Teraz sprawdzam",
"Testing now"
],
[
"wstrzymane",
"paused"
],
[
"Cel: ładniejszy obraz bez straty klatek i opóźnienia.",
"Goal: a prettier image with no loss of frames or latency."
],
[
"Cel: więcej klatek albo niższe opóźnienie.",
"Goal: more frames or lower latency."
],
[
"Jeden kwadrat = jeden mecz. Wariant zmienia się tylko między sesjami.",
"One square = one match. The variant changes only between sessions."
],
[
"stare",
"old"
],
[
"nowe",
"new"
],
[
"A · obecne",
"A · current"
],
[
"B · nowe",
"B · new"
],
[
"Różnica",
"Difference"
],
[
"Wolno mi zmieniać",
"I may change"
],
[
"Nietykalne",
"Never touched"
],
[
"W kolejce",
"Up next"
],
[
"Historia",
"History"
],
[
"Tu pojawią się zakończone testy.",
"Finished tests appear here."
],
[
"Zmiana",
"Change"
],
[
"Decyzja",
"Decision"
],
[
"Wynik",
"Result"
],
[
"Rada",
"Advice"
],
[
"ładniejszy obraz, jeśli nic nie kosztuje",
"a prettier image if it costs nothing"
],
[
"lżej dla karty – więcej klatek albo niższe opóźnienie",
"lighter for the GPU – more frames or lower latency"
],
[
"zostawiony",
"kept"
],
[
"przerwany",
"stopped"
],
[
"Szczegóły w głównym oknie",
"Details in the main window"
],
[
"Pełny raport w przeglądarce",
"Full report in browser"
],
[
"przebieg sesji i meczów",
"sessions and matches"
],
[
"na ekranie",
"on screen"
],
[
"prawdziwe",
"real"
],
[
"Opóźnienie (ms)",
"Latency (ms)"
],
[
"Ping (ms)",
"Ping (ms)"
],
[
"Karta (°C)",
"GPU (°C)"
],
[
"Czas",
"Time"
],
[
"Początek",
"Start"
],
[
"brak meczów ≥5 min",
"no matches ≥5 min"
],
[
"Kto zawinił – tylko zdarzenia z ustaloną przyczyną",
"What went wrong – only events with a known cause"
],
[
"Zdarzenia",
"Events"
],
[
"Po aktualizacjach",
"After updates"
],
[
"mecze przed i po",
"matches before and after"
],
[
"W ostatnich 30 dniach nie było aktualizacji gry, sterownika ani Windows.",
"No game, driver or Windows updates in the last 30 days."
],
[
"za wcześnie",
"too early"
],
[
"Zostaw, sprawdzam dalej",
"Keep it, still checking"
],
[
"Wróć do poprzedniego sterownika",
"Go back to the previous driver"
],
[
"Rozważ odinstalowanie aktualizacji w Windows Update",
"Consider removing the update in Windows Update"
],
[
"Poczekaj na kolejną aktualizację gry",
"Wait for the next game update"
],
[
"Zerwania głosu na Discordzie",
"Discord voice drops"
],
[
"Sprawdzaj",
"Check"
],
[
"Mapa i menu bez V-Sync (237)",
"Map and menu without V-Sync (237)"
],
[
"Po sesji czytam z dziennika Discorda na tym komputerze tylko wpisy o zerwaniu połączenia głosowego. Bez wiadomości, nazw kanałów i kont, nic nie jest wysyłane.",
"After a session, only voice disconnect entries are read from Discord's log on this PC. No messages, channel names or accounts, and nothing is sent."
],
[
"Nie sterownik ani karta.",
"Not the driver or the GPU."
],
[
"Czeka na aktualizację gry.",
"Waiting for a game update."
],
[
"Wróciła mimo aktualizacji gry.",
"Came back despite a game update."
],
[
"Dźwięk na Discordzie rwał – serwer głosowy Discorda",
"Discord audio kept cutting out – Discord voice server"
],
[
"Twoje łącze było w normie.",
"Your connection was fine."
],
[
"Pomaga zmiana regionu kanału.",
"Changing the channel region helps."
],
[
"Przerwa w łączu – kabel, router lub zasilanie anteny",
"Connection outage – cable, router or dish power"
],
[
"Przerwa w łączu – po stronie dostawcy",
"Connection outage – on the provider side"
],
[
"Lokalna sieć też nie odpowiadała.",
"The local network did not respond either."
],
[
"Lokalna sieć odpowiadała.",
"The local network was responding."
],
[
"Karta zwalniała z gorąca",
"The GPU was throttling from heat"
],
[
"Nie udało się wczytać tej strony – szczegóły w dzienniku Zasobnik_COD.log.",
"This page could not be loaded – details in Zasobnik_COD.log."
],
[
"Nie udało się otworzyć okna – szczegóły w Zasobnik_COD.log",
"The window could not be opened – details in Zasobnik_COD.log"
],
[
"wyraźnie mniej czasu na limicie klatek",
"clearly less time at the frame cap"
],
[
"mniej czasu na limicie klatek",
"less time at the frame cap"
],
[
"mniej prawdziwych klatek",
"fewer real frames"
],
[
"więcej czasu na limicie klatek",
"more time at the frame cap"
],
[
"wyraźnie wyższe opóźnienie",
"clearly higher latency"
],
[
"wyższe opóźnienie",
"higher latency"
],
[
"możliwa strata – zostaje stare",
"possible loss – the old one stays"
],
[
"bez wyraźnej różnicy – zostaje stare",
"no clear difference – the old one stays"
],
[
"ustawienie zmienione ręcznie",
"setting changed by hand"
],
[
"ustawienie zmienione ręcznie – zostaje Twoje",
"setting changed by hand – yours stays"
],
[
"ustawienie wyjęte z listy",
"setting removed from the list"
],
[
"więcej przycięć w walce",
"more stutters in combat"
],
[
"mikrofon słuchawek niewidoczny – mikrofon w grze bez zmian",
"headset microphone not found – in-game microphone unchanged"
],
[
"nie udało się ustawić domyślnego mikrofonu Windows",
"could not set the default Windows microphone"
]
],
"wz": [
[
"^Cząsteczki: (.+ → .+)$",
"Particles: $1"
],
[
"^Modele: (.+ → .+)$",
"Models: $1"
],
[
"^Teren: (.+ → .+)$",
"Terrain: $1"
],
[
"^Oświetlenie otoczenia: (.+ → .+)$",
"Ambient lighting: $1"
],
[
"^Model DLSS: (.+ → .+)$",
"DLSS model: $1"
],
[
"^Autopilot: Cząsteczki: (.+ → .+)$",
"Autopilot: Particles: $1"
],
[
"^Autopilot: Modele: (.+ → .+)$",
"Autopilot: Models: $1"
],
[
"^Autopilot: Teren: (.+ → .+)$",
"Autopilot: Terrain: $1"
],
[
"^Autopilot: Oświetlenie otoczenia: (.+ → .+)$",
"Autopilot: Ambient lighting: $1"
],
[
"^Autopilot: Model DLSS: (.+ → .+)$",
"Autopilot: DLSS model: $1"
],
[
"^Przy następnym starcie gry: (.+)$",
"With the next game launch: $T1"
],
[
"^Ostatnio: (.+ → .+?) – (zostawiony|cofnięty|przerwany): (.+)$",
"Last: $T1 – $T2: $T3"
],
[
"^([\\d.,]+) min walki · ([\\d ]+) (?:mecz|mecze|meczów|rajd|rajdy|rajdów) bez przycięć$",
"$1 min of combat · $2 clean matches"
],
[
"^([\\d.,]+) min walki$",
"$1 min of combat"
],
[
"^zwykle ([\\d.,]+%) · prawdziwe ([\\d.,]+)/s$",
"usually $1 · real $2/s"
],
[
"^zwykle ([\\d.,]+) ms$",
"usually $1 ms"
],
[
"^prawdziwe ([\\d.,]+)/s$",
"real $1/s"
],
[
"^% na (.+)$",
"% at $1"
],
[
"^maks\\. (\\d+) °C · zwalnia z gorąca$",
"max $1 °C · throttling from heat"
],
[
"^maks\\. (\\d+) °C$",
"max $1 °C"
],
[
"^Czas na (.+) w każdym (?:meczu|match|rajdzie)$",
"Time at $1 in each match"
],
[
"^Czas na (.+)$",
"Time at $1"
],
[
"^Na (\\d+ .+)$",
"At $1"
],
[
"^(\\d+) z (\\d+) (?:mecz|mecze|meczów|rajd|rajdy|rajdów)$",
"$1 of $2 matches"
],
[
"^(\\d+) z (\\d+) (?:mecz|mecze|meczów|rajd|rajdy|rajdów) · decyzja sama po ostatnim$",
"$1 of $2 matches · decides after the last one"
],
[
"^cienie (.+) · pole widzenia · limit klatek (.+) · Reflex · tryb DLSS · generowanie klatek · podkręcanie karty$",
"shadows $1 · field of view · frame cap $2 · Reflex · DLSS mode · frame generation · GPU overclocking"
],
[
"^Gra wywaliła się (w meczu|w rajdzie|przy starcie|przy wyjściu|w lobby) – błąd gry, (\\d+)\\. raz ten sam$",
"Game crashed $T1 – game bug, same one, time no. $2"
],
[
"^Gra wywaliła się (w meczu|w rajdzie|przy starcie|przy wyjściu|w lobby) – błąd gry$",
"Game crashed $T1 – game bug"
],
[
"^Gra wywaliła się (w meczu|w rajdzie|przy starcie|przy wyjściu|w lobby) – sterownik albo karta(?:, (\\d+)\\. raz ten sam)?$",
"Game crashed $T1 – driver or GPU"
],
[
"^Gra wywaliła się (w meczu|w rajdzie|przy starcie|przy wyjściu|w lobby) – obcy program: ([^,]+)(?:, (\\d+)\\. raz ten sam)?$",
"Game crashed $T1 – third-party program: $2"
],
[
"^Gra wywaliła się (w meczu|w rajdzie|przy starcie|przy wyjściu|w lobby) – przyczyna nieznana(?:, (\\d+)\\. raz ten sam)?$",
"Game crashed $T1 – cause unknown"
],
[
"^(?:Nie sterownik ani karta\\. )?Nie wróciła po aktualizacji gry \\(([\\d.,]+) h grania\\)\\.$",
"Not back since a game update ($1 h of play)."
],
[
"^Po aktualizacji gry sprawdzam: ([\\d.,]+) z ([\\d.,]+) h grania bez niej\\.$",
"Checking after a game update: $1 of $2 h of play without it."
],
[
"^Sprawdzam: (\\d) z 5 (?:meczów|rajdów)$",
"Checking: $1 of 5 matches"
],
[
"^(\\d\\d\\.\\d\\d) · Aktualizacja gry$",
"$1 · Game update"
],
[
"^(\\d\\d\\.\\d\\d) · Sterownik (.+)$",
"$1 · Driver $2"
],
[
"^(\\d+) zerwania połączenia od ([\\d:]+) do ([\\d:]+)\\.$",
"$1 voice drops from $2 to $3."
],
[
"^(\\d+) (?:przerwa|przerwy|przerw), razem (\\d+) s\\.$",
"$1 outages, $2 s in total."
],
[
"^(\\d+) (?:przycięcie|przycięcia|przycięć) w (\\d+) min walki\\.$",
"$1 stutters in $2 min of combat."
],
[
"^Przycięcia w walce – program w tle$",
"Stutters in combat – background program"
],
[
"^Przycięcia w walce – silnik gry albo doczytywanie mapy$",
"Stutters in combat – game engine or map streaming"
],
[
"^Przycięcia w walce – karta na 95–100%$",
"Stutters in combat – GPU at 95–100%"
],
[
"^Przycięcia w walce – procesor na 95–100%$",
"Stutters in combat – CPU at 95–100%"
],
[
"^Przycięcia w walce – limit mocy karty$",
"Stutters in combat – GPU power limit"
],
[
"^Przycięcia w walce – skoki pingu$",
"Stutters in combat – ping spikes"
],
[
"^Przycięcia w walce – sterowniki \\(przerwania\\)$",
"Stutters in combat – drivers (interrupts)"
],
[
"^Mecze · kolor = czas na (.+?) · okrągły lekki, kwadratowy ciężki · przygaszony = zmiana instancji$",
"Matches · color = time at $1 · round light, square heavy · dimmed = instance change"
],
[
"^(\\d+) zmian\\S* instancji$",
"instance changes: $1"
],
[
"^prawdziwe klatki (\\d+)/s$",
"real frames $1/s"
],
[
"^(\\d+) w (\\d+) min walki$",
"$1 in $2 min of combat"
],
[
"^czas na (.+) w meczach$",
"time at $1 in matches"
],
[
"^maks\\. (\\d+) °C · limit (\\d+)%$",
"max $1 °C · limit $2%"
],
[
"^najwięcej czasu na (.+): (\\d+)% \\(było (\\d+)%\\)$",
"most time at $1: $2% (was $3%)"
],
[
"^najniższe opóźnienie: ([\\d.,]+) ms \\(było ([\\d.,]+) ms\\)$",
"lowest latency: $1 ms (was $2 ms)"
],
[
"^czysta sesja: 0 przycięć w (\\d+) min walki$",
"clean session: 0 stutters in $1 min of combat"
],
[
"^czysta sesja: 0 przycięć w (\\d+) min walki – (\\d+)\\. z rzędu$",
"clean session: 0 stutters in $1 min of combat – no. $2 in a row"
],
[
"^czysta sesja: 0 przycięć w (\\d+) min walki – (\\d+)\\. z rzędu \\(rekord\\)$",
"clean session: 0 stutters in $1 min of combat – no. $2 in a row (record)"
],
[
"^seria: (\\d+) mecz\\S* z rzędu bez przycięć w walce$",
"streak: $1 matches in a row without stutters in combat"
],
[
"^rekordowa seria: (\\d+) mecz\\S* z rzędu bez przycięć w walce$",
"record streak: $1 matches in a row without stutters in combat"
],
[
"^rekord opóźnienia: (.+)$",
"latency record: $1"
],
[
"^rekord (\\d+ (?:Hz|FPS): .+)$",
"record $1"
],
[
"^najdłuższa seria bez przycięć w walce: (\\d+) mecz\\S*$",
"longest streak without stutters in combat: $1 matches"
],
[
"^Profil grafiki: (Opóźnienie|Balans|własny) \\((.+)\\)$",
"Graphics profile: $T1 ($2)"
],
[
"^przerwania sterowników (\\d+)$",
"driver interrupts $1"
],
[
"^najsłabiej: (.+)\\. Zależy też od trybu i mapy\\.?$",
"weakest: $1. Also depends on mode and map."
],
[
"^najsłabiej: (.+)$",
"worst: $1"
],
[
"^prawdziwe klatki ([+−]\\d+)$",
"real frames $1"
],
[
"^bez generatora klatek ogranicza procesor i silnik gry: karta średnio (\\d+)%, prawdziwe klatki (\\d+) – lżejsza grafika dałaby niewiele\\.?$",
"without frame generation the CPU and the game engine are the limit: GPU $1% on average, real frames $2 – lighter graphics would gain little."
],
[
"^gra przez (\\d+)% meczu stała na limicie (\\d+) FPS, karta ma zapas\\.?$",
"the game was at the $2 FPS cap for $1% of the match, the GPU has headroom."
],
[
"^limit (\\d+) FPS osiągany tylko przez (\\d+)% meczu – nie odciąża karty; zostaje DLSS 33%\\.?$",
"the $1 FPS cap is reached for only $2% of the match – it does not relieve the GPU; DLSS 33% remains."
],
[
"^procesor ogranicza klatki: karta średnio (\\d+)%, a gra tylko (\\d+)% meczu przy limicie (\\d+) FPS( \\(prawdziwe klatki \\d+\\))? – (.+?)\\.?$",
"the CPU limits frames: GPU $1% on average and only $2% of the match at the $3 FPS cap – $T5."
],
[
"^procesor ogranicza klatki: rdzeń ≥90% przez (\\d+)% czasu, karta średnio (\\d+)%\\.?$",
"the CPU limits frames: a core at ≥90% for $1% of the time, GPU $2% on average."
],
[
"^procesor hamowany przez (\\d+)% czasu \\(Windows: limit wydajności, średnio do (\\d+)%\\) – zapas jest w chłodzeniu, nie w ustawieniach gry\\.?$",
"the CPU was throttled for $1% of the time (Windows performance limit, down to $2% on average) – the headroom is in cooling, not in game settings."
],
[
"^karta ma zapas \\(średnio (\\d+)%, na limicie (\\d+)% czasu\\) – można podnieść jakość obrazu\\.?$",
"the GPU has headroom ($1% on average, at the limit $2% of the time) – you can raise image quality."
],
[
"^karta na limicie (\\d+)% czasu(?: \\(śr\\. (\\d+) °C, maks\\. (\\d+) °C\\))\\.?$",
"the GPU was at its limit $1% of the time (avg $2 °C, max $3 °C)."
],
[
"^karta na limicie (\\d+)% czasu\\.?$",
"the GPU was at its limit $1% of the time."
],
[
"^łącze: (\\d+) przerw\\S* \\(([\\d.,\\s]+) s\\) – szczegóły na wykresie pingu\\.?$",
"connection drops: $1 ($2 s) – details on the ping chart."
],
[
"^łącze: (\\d+) przerw\\S* \\(([\\d.,\\s]+) s\\) po stronie Starlinka \\(antena odpowiadała\\)\\.?$",
"connection drops: $1 ($2 s) on the Starlink side (the dish responded)."
],
[
"^łącze: (\\d+) przerw\\S* \\(([\\d.,\\s]+) s\\) – antena też nie odpowiadała: kabel, router lub zasilanie anteny\\.?$",
"connection drops: $1 ($2 s) – the dish did not respond either: cable, router or dish power."
],
[
"^łącze: (\\d+) przerw\\S* \\(([\\d.,\\s]+) s\\) w sieci bez Starlinka(?: \\((.+)\\))? – Wi-Fi albo router tej sieci\\.?$",
"connection drops: $1 ($2 s) on a network without Starlink – its Wi-Fi or router."
],
[
"^łącze: (\\d+) przerw\\S* \\(([\\d.,\\s]+) s\\)\\.?$",
"connection drops: $1 ($2 s)."
],
[
"^ping średnio (\\d+) ms – powyżej 45 ms\\.?$",
"ping $1 ms on average – above 45 ms."
],
[
"^(\\d+) skoki pingu powyżej 150 ms\\.?$",
"$1 ping spikes above 150 ms."
],
[
"^gra zmieniła (\\d+) ustawie\\S+ – poprawię przy następnym starcie\\.?$",
"the game changed $1 settings – I will fix them at the next start."
],
[
"^benchmark: 1% low (.+) względem poprzedniego przy tym samym renderze\\.?$",
"benchmark: 1% low $1 vs the previous one at the same render."
],
[
"^benchmark: 1% low (.+) względem wzorca\\.?$",
"benchmark: 1% low $1 vs the template."
],
[
"^(\\d+) przyci\\S+ ≥50 ms w walce \\(([\\d.,]+)/h\\), najczęściej razem (.+?)\\.?$",
"$1 stutters ≥50 ms in combat ($2/h), mostly together $T3."
],
[
"^(\\d+) przyci\\S+ ≥50 ms w walce \\(([\\d.,]+)/h\\), (.+?)\\.?$",
"$1 stutters ≥50 ms in combat ($2/h), $T3."
],
[
"^(\\d+) przyci\\S+ ≥50 ms w mecz(?:ach|u) \\(([\\d.,]+)/h\\), najczęściej razem (.+?)\\.?$",
"$1 stutters ≥50 ms in matches ($2/h), mostly together $T3."
],
[
"^(\\d+) przyci\\S+ ≥50 ms w mecz(?:ach|u) \\(([\\d.,]+)/h\\), (.+?)\\.?$",
"$1 stutters ≥50 ms in matches ($2/h), $T3."
],
[
"^(\\d+) przyci\\S+ ≥50 ms w samej grze \\(([\\d.,]+)/h\\), najczęściej razem (.+?)\\.?$",
"$1 stutters ≥50 ms in the game ($2/h), mostly together $T3."
],
[
"^(\\d+) przyci\\S+ ≥50 ms w samej grze \\(([\\d.,]+)/h\\), (.+?)\\.?$",
"$1 stutters ≥50 ms in the game ($2/h), $T3."
],
[
"^w tle najwięcej procesora brał (.+) \\(([\\d.,]+)% całego CPU\\) – .+$",
"$1 used the most CPU in the background ($2% of the whole CPU) – add it in Settings (programs closed while you play)."
],
[
"^w trakcie gry skoki w tle: (.+?) – (.+?)\\.?$",
"background spikes during the game: $1 – $T2."
],
[
"^od zmiany: (.+?) – (.+)$",
"since the change: $T1 – $T2"
],
[
"^(grafika \\(wzorzec\\)|sterownik|gra|Windows) (\\S+ \\(.+\\))$",
"$T1 $2"
],
[
"^w meczu (\\S+) zegar karty spadł z ([\\d ]+) do ([\\d ]+) MHz przy (\\d+) °C, opóźnienie wzrosło z ([\\d.,]+) do ([\\d.,]+) ms – (.+?)\\.?$",
"in the match $1 the GPU clock dropped from $2 to $3 MHz at $4 °C, latency rose from $5 to $6 ms – $T7."
],
[
"^w meczu (\\S+) zegar karty spadł z ([\\d ]+) do ([\\d ]+) MHz przy (\\d+) °C – (.+?)\\.?$",
"in the match $1 the GPU clock dropped from $2 to $3 MHz at $4 °C – $T5."
],
[
"^klatka: (silnik gry|karta|wyświetlanie) (\\d+)$",
"frame: $T1 $2"
],
[
"^program w tle (\\d+) \\((.+)\\)$",
"background program $1 ($2)"
],
[
"^(\\d+) (?:odcinek|odcinki|odcinków) lobby$",
"$1 lobby segments"
],
[
"^Strumieniowanie świata: (.+)$",
"World streaming: $1"
],
[
"^aktualizacja \\((.+)\\) w tle – kończy się sama; gdy wraca w każdej sesji, wyłącz jej.*$",
"update ($1) in the background – ends by itself; if it returns every session, turn off its autostart"
],
[
"^[Gg]ra wywaliła się (w meczu|przy starcie|przy wyjściu|w menu|w lobby)(?: \\(w (\\d+)\\. minucie\\))? – (ten sam błąd gry, nie sterownik ani karta|najpewniej błąd gry|sterownik albo karta graficzna|przyczyna nieznana), (\\d+)\\. raz\\.?(?: Szczegóły w raporcie\\.)?$",
"Game crashed $T1 (minute $2) – $T3, time no. $4."
],
[
"^[Gg]ra wywaliła się (w meczu|przy starcie|przy wyjściu|w menu|w lobby)(?: \\(w (\\d+)\\. minucie\\)) – (.+?)\\.?(?: Szczegóły w raporcie\\.)?$",
"Game crashed $T1 (minute $2) – $T3."
],
[
"^[Gg]ra wywaliła się (przy starcie|przy wyjściu|w menu|w meczu|w lobby) – (.+?)\\.?(?: Szczegóły w raporcie\\.)?$",
"Game crashed $T1 – $T2."
],
[
"^gra wywaliła się w meczu (\\d+) razy w 7 dni – (ten sam błąd gry.*|najpewniej.*|sterownik albo.*|obcy program.*|przyczyna.*|różne.*)$",
"the game crashed in a match $1 times in 7 days – $T2"
],
[
"^obcy program w grze \\((.+)\\)$",
"another program inside the game ($1)"
],
[
"^nie wróciła po aktualizacji gry \\((.+) h grania\\)$",
"did not come back after a game update ($1 h played)"
],
[
"^po aktualizacji gry sprawdzam: (.+) z (.+) h grania bez niej$",
"checking after a game update: $1 of $2 h played without it"
],
[
"^Awaria, która wywaliła grę (\\d+) razy, nie wróciła po aktualizacji gry \\((.+) h grania\\)\\.$",
"The crash that closed the game $1 times did not come back after the game update ($2 h played)."
],
[
"^(\\d+) (?:awaria|awarie|awarii) w historii$",
"$1 crashes in history"
],
[
"^Zmienione ustawienia grafiki od ostatniej sesji \\((.+)\\) – gra może doczytywać shadery w pierwszych minutach: przed pierwszym meczem poczekaj ok\\. 2 min w menu$",
"Graphics settings changed since the last session ($1) – the game may load shaders in the first minutes: wait about 2 min in the menu before the first match"
],
[
"^Ostatnia sesja \\(([^)]+)\\): bez skoków w tle\\.$",
"Last session ($1): no background spikes."
],
[
"^Ostatnia sesja \\(([^)]+)\\): (.+)$",
"Last session ($1): $2"
],
[
"^(\\d+) (ustawienie wróciło|ustawienia wróciły|ustawień wróciło) do wartości z wzorca$",
"$1 setting(s) back to the template values"
],
[
"^1 zmiana$",
"1 change"
],
[
"^(\\d+) (zmiany|zmian)$",
"$1 changes"
],
[
"^i (\\d+) innych$",
"and $1 more"
],
[
"^w trakcie gry skoki w tle: (\\S+) – (.+)\\.$",
"background spikes during the game: $1 – $T2."
],
[
"^Wzorzec z ([\\d.]+ [\\d:]+)$",
"Template from $1"
],
[
"^Wzorzec z ([\\d.]+ [\\d:]+) · zgodny z grą$",
"Template from $1 · matches the game"
],
[
"^Wzorzec z ([\\d.]+ [\\d:]+) · 1 różnica z grą – Graj przywróci wzorzec przy starcie$",
"Template from $1 · 1 difference from the game – Play restores the template at start"
],
[
"^Wzorzec z ([\\d.]+ [\\d:]+) · (\\d+) (różnice|różnic) z grą – Graj przywróci wzorzec przy starcie$",
"Template from $1 · $2 differences from the game – Play restores the template at start"
],
[
"^Wzorzec z ([\\d.]+ [\\d:]+) · sprawdzam zgodność z grą…$",
"Template from $1 · checking against the game…"
],
[
"^Wzorzec z ([\\d.]+ [\\d:]+) · zapisuję…$",
"Template from $1 · saving…"
],
[
"^Wzorzec z ([\\d.]+ [\\d:]+) · przywracam ustawienia gry…$",
"Template from $1 · restoring game settings…"
],
[
"^Wzorzec z ([\\d.]+ [\\d:]+) · gra działa – zapis i przywracanie po zamknięciu gry$",
"Template from $1 · game running – save and restore after the game closes"
],
[
"^Zapisano nowy wzorzec · 1 zmiana · poprzedni w kopiach zapasowych$",
"New template saved · 1 change · previous one in backups"
],
[
"^Zapisano nowy wzorzec · (\\d+) (zmiany|zmian) · poprzedni w kopiach zapasowych$",
"New template saved · $1 changes · previous one in backups"
],
[
"^poniedziałek (.+)$",
"Monday $1"
],
[
"^wtorek (.+)$",
"Tuesday $1"
],
[
"^środa (.+)$",
"Wednesday $1"
],
[
"^czwartek (.+)$",
"Thursday $1"
],
[
"^piątek (.+)$",
"Friday $1"
],
[
"^sobota (.+)$",
"Saturday $1"
],
[
"^niedziela (.+)$",
"Sunday $1"
],
[
"^(\\d+) h (\\d+) min gry$",
"$1 h $2 min played"
],
[
"^([\\d.,]+) min gry$",
"$1 min played"
],
[
"^([\\d.,]+) h gry$",
"$1 h played"
],
[
"^([\\d.,]+) h gry w (\\d+) tygodniach$",
"$1 h played in $2 weeks"
],
[
"^([\\d.,]+)% na limicie$",
"$1% at cap"
],
[
"^na limicie ([\\d.,]+)%$",
"at cap $1%"
],
[
"^na limicie ([\\d.,]+)% sesji$",
"at cap $1% of session"
],
[
"^1 mecz$",
"1 match"
],
[
"^(\\d+) (mecze|meczów)$",
"$1 matches"
],
[
"^Mecz (\\d+)$",
"Match $1"
],
[
"^GRA (\\d+)$",
"GAME $1"
],
[
"^(\\d+) (sesji|sesje)$",
"$1 sessions"
],
[
"^1 sesja$",
"1 session"
],
[
"^(\\d+) dni$",
"$1 days"
],
[
"(?i)^ostatnie (\\d+) dni$",
"last $1 days"
],
[
"^aktualizacja gry: (.+)$",
"game update: $1"
],
[
"^aktualizacja gry (.+)$",
"game update $1"
],
[
"^sterownik NVIDIA: (.+)$",
"NVIDIA driver: $1"
],
[
"^teraz: (.+)$",
"now: $T1"
],
[
"(?i)^sterownik NVIDIA (.+)$",
"NVIDIA driver $T1"
],
[
"^sterownik (AMD|Intel): (.+)$",
"$1 driver: $2"
],
[
"(?i)^sterownik (AMD|Intel) (.+)$",
"$1 driver $T2"
],
[
"(?i)^sterownik (.+)$",
"driver $T1"
],
[
"^opóźn\\. ([\\d.,]+) ms$",
"latency $1 ms"
],
[
"^opóźn\\. (.+)$",
"latency $1"
],
[
"^przerwy łącza: (\\d+)$",
"connection drops: $1"
],
[
"^Przerwy łącza: (.+)$",
"Connection drops: $1"
],
[
"^(\\d+) przerwa$",
"$1 drop"
],
[
"^(\\d+) (przerwy|przerw)$",
"$1 drops"
],
[
"^przerwy (\\d+)$",
"drops $1"
],
[
"^łącznie ([\\d.,]+) s$",
"total $1 s"
],
[
"^maks\\. (.+)$",
"max. $1"
],
[
"^śr\\. (.+)$",
"avg. $1"
],
[
"^min ([\\d.,]+)$",
"min $1"
],
[
"^poprz\\. (.+)$",
"prev. $1"
],
[
"^próg (.+)$",
"threshold $1"
],
[
"^rdzeń ([\\d.,]+)%$",
"core $1%"
],
[
"^rdzeń (.+)$",
"core $1"
],
[
"^najgorszy ([\\d.,]+)% (.+)$",
"worst $1% $2"
],
[
"^poza progiem ([\\d.,]+)% czasu$",
"outside threshold $1% of time"
],
[
"^([\\d.,]+)% czasu$",
"$1% of time"
],
[
"^([\\d.,]+)% czasu na (.+)$",
"$1% of time at $2"
],
[
"^czas na (.+) w meczach$",
"time at $1 in matches"
],
[
"^czas na (.+)$",
"time at $1"
],
[
"^na (\\d+ (?:Hz|FPS))$",
"at $1"
],
[
"^kolor = czas na (.+)$",
"color = time at $1"
],
[
"^ostatnio (.+)$",
"last $1"
],
[
"^Mecze · kolor = czas na (.+) · okrągły lekki, kwadratowy ciężki$",
"Matches · color = time at $1 · round light, square heavy"
],
[
"^bez związku (.+)$",
"unrelated $1"
],
[
"^cel (.+)$",
"target $T1"
],
[
"^([\\d.,]+)% meczu$",
"$1% of match"
],
[
"^limit (\\d+)$",
"limit $1"
],
[
"^limit karty (.+)$",
"GPU limit $1"
],
[
"^od (\\d.*)$",
"from $1"
],
[
"^Od (\\d.*)$",
"Since $1"
],
[
"^od zmiany: (.+)$",
"since change: $1"
],
[
"(?i)^CEL (\\d+) FPS$",
"TARGET $1 FPS"
],
[
"^prawdziwe (.+)$",
"real $1"
],
[
"^na ekranie (.+)$",
"on screen $1"
],
[
"^najsłabsze klatki · na ekranie (.+)$",
"slowest frames · on screen $1"
],
[
"^przywrócono (.+)$",
"restored $1"
],
[
"^przeszkody (.+)$",
"obstructions $1"
],
[
"^utrata ([\\d.,]+)%$",
"loss $1%"
],
[
"^utrata (\\d+)/(\\d+)$",
"loss $1/$2"
],
[
"^skoki >(\\d+) ms: (\\d+)$",
"spikes >$1 ms: $2"
],
[
"^(\\d+) awarie w historii$",
"$1 crashes in history"
],
[
"^1 awaria$",
"1 crash"
],
[
"^(\\d+) (awaria|awarie|awarii)$",
"$1 crashes"
],
[
"^(\\d+) odcinek lobby$",
"$1 lobby segment"
],
[
"^z lobby i killcamami (.+)$",
"with lobby and killcams $1"
],
[
"^starsze zmiany bez meczów w historii: (\\d+)$",
"older changes without matches in history: $1"
],
[
"^wzorzec ([\\d.,]+)%$",
"reference $1%"
],
[
"^([\\d.,+−-]+)% vs poprzedni \\(ten sam render\\)$",
"$1% vs previous (same render)"
],
[
"(?i)^WYGENEROWANO (.+)$",
"GENERATED $1"
],
[
"(?i)^PRÓG (.+)$",
"THRESHOLD $1"
],
[
"(?i)^POCZĄTEK (.+)$",
"START $1"
],
[
"(?i)^SYGNAŁ (.+)$",
"SIGNAL $1"
],
[
"(?i)^MAKS\\. (.+)$",
"MAX. $1"
],
[
"(?i)^ŚREDNIO (.+)$",
"AVERAGE $1"
],
[
"(?i)^ŚREDNIO W OKNIE (\\d+) S$",
"AVERAGE OVER $1 S"
],
[
"(?i)^PRZYCIĘCI[AE] ≥(\\d+) MS$",
"STUTTERS ≥$1 MS"
],
[
"(?i)^FPS WYŚWIETLANE \\(CO (\\d+) S\\)$",
"DISPLAYED FPS (EVERY $1 S)"
],
[
"(?i)^OD STEROWANIA DO OBRAZU \\(MS, CO (\\d+) S\\)$",
"INPUT TO PHOTON (MS, EVERY $1 S)"
],
[
"(?i)^GPU NA LIMICIE ≥(\\d+)%$",
"GPU AT LIMIT ≥$1%"
],
[
"(?i)^RDZEŃ ≥(\\d+)%$",
"CORE ≥$1%"
],
[
"(?i)^W MECZU NA (\\d+) H$",
"IN MATCH PER $1 H"
],
[
"(?i)^WSZYSTKIE NA (\\d+) H$",
"ALL PER $1 H"
],
[
"(?i)^TEMPERATURA PRZY (\\d+) W \\(SPROWADZONA DO TEJ SAMEJ MOCY\\)$",
"TEMPERATURE AT $1 W (NORMALIZED TO THE SAME POWER)"
],
[
"(?i)^LIMIT (\\d+) °C$",
"LIMIT $1 °C"
],
[
"^(.+) HZ W MECZACH \\(%\\)$",
"$1 HZ IN MATCHES (%)"
],
[
"^Najlepiej \\(najwięcej czasu na (.+)\\): (.+)$",
"Best (most time at $1): $2"
],
[
"^najsłabiej: (.+)\\. Zależy też od trybu i mapy\\.$",
"weakest: $1. Also depends on mode and map."
],
[
"^Najniższy ping: (.+)$",
"Lowest ping: $1"
],
[
"^najwyższy: (.+)$",
"highest: $1"
],
[
"^najczęściej o (.+)$",
"most often at $1"
],
[
"^Najwięcej grasz: (.+)$",
"You play most: $T1"
],
[
"^mecze przed: ostatnie (\\d+) każdego rodzaju$",
"matches before: last $1 of each type"
],
[
"^Procesor ([\\d.,]+%\\+?)$",
"CPU $1"
],
[
"^Karta ([\\d.,]+ ?°C)$",
"GPU $1"
],
[
"^Brak przebiegu dla tej sesji \\(tylko (\\d+) ostatnich\\)$",
"No trace for this session (only the last $1)"
],
[
"^Ustawienia gry: (\\d+) (różnica|różnice|różnic) z wzorcem – Graj poprawi przy starcie$",
"Game settings: $1 differences from the template – Play will fix them at start"
],
[
"^Po zmianie \\((.+)\\) zrób benchmark w grze przed pierwszym meczem – porównam go z poprzednią wersją$",
"After the change ($T1) run an in-game benchmark before the first match – I will compare it with the previous version"
],
[
"^po zmianie \\((.+)\\) zrób benchmark w grze przed pierwszym meczem – porównam go z poprzednią wersją$",
"after the change ($T1) run an in-game benchmark before the first match – I will compare it with the previous version"
],
[
"^Po zmianie \\((.+)\\) zrób benchmark w grze przed pierwszym meczem$",
"After the change ($T1) run an in-game benchmark before the first match"
],
[
"^po zmianie \\((.+)\\) zrób benchmark w grze przed pierwszym meczem$",
"after the change ($T1) run an in-game benchmark before the first match"
],
[
"^Dostępna wersja (.+) \\(zainstalowana (.+)\\)$",
"Version $1 available (installed $2)"
],
[
"^Masz najnowszą wersję (.+)$",
"You have the latest version $1"
],
[
"^Wersja (.+) · jeszcze nie sprawdzano$",
"Version $1 · not checked yet"
],
[
"^Wersja (.+) · nie udało się sprawdzić$",
"Version $1 · could not check"
],
[
"^Zainstaluj (\\d.*)$",
"Install $1"
],
[
"^Zainstaluj COD Godmode (.+)$",
"Install COD Godmode $1"
],
[
"^wersja (\\d.*)$",
"version $1"
],
[
"^COD Godmode (.+) jest dostępny$",
"COD Godmode $1 is available"
],
[
"^Pobieram COD Godmode (.+)$",
"Downloading COD Godmode $1"
],
[
"^Zaktualizowano do (.+)$",
"Updated to $1"
],
[
"^COD Godmode (.+) pobrany$",
"COD Godmode $1 downloaded"
],
[
"^Zainstalowana: (.+)$",
"Installed: $1"
],
[
"^Masz najnowszą wersję (.+)\\.$",
"You have the latest version $1."
],
[
"^Nie udało się sprawdzić: (.+)$",
"Could not check: $1"
],
[
"^Nie mogę sprawdzić: (.+)$",
"Can't check: $1"
],
[
"^Zmienione: (.+)\\. Tryb gry: od następnej sesji\\.$",
"Changed: $1. Game mode: from the next session."
],
[
"^1 (uwaga|uwagi|uwag)$",
"1 note"
],
[
"^(\\d+) (uwaga|uwagi|uwag)$",
"$1 notes"
],
[
"^ping (\\d+) ms – powyżej 45 ms\\.$",
"ping $1 ms – above 45 ms."
],
[
"^ping średnio (\\d+) ms – powyżej 45 ms\\.$",
"average ping $1 ms – above 45 ms."
],
[
"^utrata pakietów przed grą: (\\d+) z 10 pingów – sprawdź (\\S+) i kabel$",
"packet loss before the game: $1 of 10 pings – check $2 and the cable"
],
[
"^duże wahania pingu przed grą \\((\\d+) ms\\) – ktoś w domu mocno używa łącza\\?$",
"large ping fluctuation before the game ($1 ms) – is someone at home using the connection heavily?"
],
[
"^gra wywaliła się w meczu (\\d+) razy w 7 dni – w raporcie stabilność gry na wersję sterownika$",
"the game crashed in a match $1 times in 7 days – the report shows game stability per driver version"
],
[
"^zaległy benchmark: (.+)$",
"pending benchmark: $1"
],
[
"^grafika: (.+)$",
"graphics: $1"
],
[
"^Legion Toolkit: (.+) – ustaw Tryb własny\\.$",
"Legion Toolkit: $1 – set Custom mode."
],
[
"^poprzednia sesja \\((.+)\\) została przerwana – aplikacje przywrócę po grze\\.$",
"previous session ($1) was interrupted – apps will be restored after the game."
],
[
"^bateria (\\d+)%$",
"battery $1%"
],
[
"^(\\d+) Hz$",
"$1 Hz"
],
[
"^COD Godmode (\\d[\\d.]*) · zmiany trybu gry działają od następnej sesji$",
"COD Godmode $1 · game mode changes apply from the next session"
],
[
"^sprawdzono (.+)$",
"checked $1"
],
[
"^sprawdzam…$",
"checking…"
],
[
"^Call of Duty · (.+) · sprawdzono (.+)$",
"Call of Duty · $1 · checked $2"
],
[
"^Folder: (.+)$",
"Folder: $1"
],
[
"^czas gry (.+)$",
"play time $1"
],
[
"^1 różnica – poprawię$",
"1 difference – will fix"
],
[
"^(\\d+) (różnica|różnice|różnic) – poprawię$",
"$1 differences – will fix"
],
[
"^Karta na limicie ([\\d.,]+)% czasu\\. (.+)$",
"GPU at limit $1% of the time. $T2"
],
[
"^Karta na limicie ([\\d.,]+)% czasu \\(śr\\. (.+), maks\\. (.+)\\)\\. (.+)$",
"GPU at limit $1% of the time (avg. $2, max. $3). $T4"
],
[
"^Stabilnie: (.+) przy tej samej mocy względem początku okresu \\((\\d+) sesji, ok\\. (.+) na każde (.+)\\)\\.$",
"Stable: $1 at the same power vs the start of the period ($2 sessions, about $3 per $4)."
],
[
"^Pamięć karty \\(VRAM\\) ≥95% przez (\\d+)% gry \\(maks\\. (.+)\\) – obniż jakość tekstur$",
"GPU memory (VRAM) ≥95% for $1% of play (max. $2) – lower texture quality"
],
[
"^Przycięcia w meczach: (.+)$",
"Stutters in matches: $1"
],
[
"^Od zmiany wersji \\(mecze tej samej wagi przed i po\\): (.+)$",
"Since the version change (matches of the same weight before and after): $1"
],
[
"^przy wyjściu: znany błąd gry \\((.+)\\)$",
"on exit: known game error ($1)"
],
[
"^aktualna · build (.+)$",
"up to date · build $1"
],
[
"^łącze: (\\d+) (przerwa|przerwy|przerw) \\((.+)\\)(.*)\\.$",
"connection: $1 drops ($3)$4."
],
[
"^Wykryto: (.+)\\. Graj uruchamia grę przez: (.+)\\.$",
"Detected: $T1. Play starts the game via: $T2."
],
[
"^poprzednia gra jeszcze się zamyka w tle, (.+?) na razie jej nie uruchomi – poczekam \\(do 15 min\\) i uruchomię ją sam; gdyby proces po awarii nie zniknął – restart komputera$",
"the previous game is still closing in the background, $T1 won't start it yet – I'll wait (up to 15 min) and start it myself; if the crashed process doesn't go away – restart the PC"
],
[
"^(\\s*)na (\\d+ (?:Hz|FPS))$",
"$1at $2"
],
[
"^LIMIT (\\d+)% CZASU$",
"LIMIT $1% OF TIME"
],
[
"^limit (\\d+)% czasu$",
"limit $1% of time"
],
[
"^1 propozycja$",
"1 suggestion"
],
[
"^(\\d+) propozycj[aei]$",
"$1 suggestions"
],
[
"^mediana (\\d+) (meczu|meczów)$",
"median of $1 matches"
],
[
"^Jedna zmiana we wzorcu – gra dostanie ją przy następnym starcie przez Graj\\. Po (\\d+) meczach \\(min\\. (\\d+) min\\) porównanie z 10 meczami sprzed testu\\.$",
"One change in the template – the game gets it at the next start via Play. After $1 matches (at least $2 min) it is compared with the 10 matches before the test."
],
[
"^meczów z nową wartością · (\\d+) min$",
"matches with the new value · $1 min"
],
[
"^przed: (.+)$",
"before: $1"
],
[
"^Wynik po (\\d+) meczach i (\\d+) min gry\\. Przed = (\\d+) meczów sprzed testu \\(ten sam miks lekkich i ciężkich\\)\\.$",
"Result after $1 matches and $2 min of play. Before = $3 matches before the test (same mix of light and heavy)."
],
[
"^Nie udało się: (.+)$",
"Failed: $1"
],
[
"^Cofnij zmianę – wraca (.+)$",
"Revert the change – back to $1"
],
[
"^Przerwij test – wraca (.+)$",
"Stop the test – back to $1"
],
[
"^Limit klatek (\\d+) → (\\d+)$",
"Frame cap $1 → $2"
],
[
"^Cienie: (.+) → (.+)$",
"Shadows: $1 → $2"
],
[
"^Test A/B: (.+) – czeka na Graj$",
"A/B test: $T1 – waiting for Play"
],
[
"^Test A/B: (.+) – wynik gotowy$",
"A/B test: $T1 – result ready"
],
[
"^Test A/B: (.+) – (\\d+)/(\\d+) meczów$",
"A/B test: $T1 – $2/$3 matches"
],
[
"^Test A/B: (.+)$",
"A/B test: $T1"
],
[
"^Zalecenie: (.+) \\((.+)\\)$",
"Recommendation: $T1 ($T2)"
],
[
"^Prawdziwe klatki ok\\. (\\d+) na s – limit (\\d+) wymaga (\\d+)\\. Limit (\\d+) gra utrzyma częściej; opóźnienie nie powinno wzrosnąć\\.$",
"Real frames about $1 per s – cap $2 needs $3. The game will hold cap $4 more often; latency should not go up."
],
[
"^Karta na limicie przez ok\\. (\\d+)% meczu – lżejszy tryb DLSS może dać więcej klatek\\.$",
"GPU at its limit for about $1% of the match – a lighter DLSS mode may give more frames."
],
[
"^Karta ma zapas \\(na limicie ok\\. (\\d+)% meczu\\) – ostrzejszy obraz może nic nie kosztować\\.$",
"GPU has headroom (at its limit about $1% of the match) – a sharper image may cost nothing."
],
[
"^Karta na limicie przez ok\\. (\\d+)% meczu – model CNN jest lżejszy \\(obraz trochę mniej ostry\\)\\.$",
"GPU at its limit for about $1% of the match – the CNN model is lighter (slightly softer image)."
],
[
"^Karta na limicie przez ok\\. (\\d+)% meczu – niższe cienie odciążą kartę\\.$",
"GPU at its limit for about $1% of the match – lower shadows take load off the GPU."
],
[
"^([^:→]{3,60}): ([^→]+) → ([^→]+)$",
"$T1: $2 → $3"
],
[
"^Przycięcia w walce: (.+)$",
"Stutters in combat: $1"
],
[
"^przycięcia w walce (.+)$",
"stutters in combat $1"
],
[
"^PRZYC\\. W WALCE (.+)$",
"STUTTERS IN COMBAT $1"
],
[
"^poza walką (.+) \\(nie liczone\\)$",
"outside combat $1 (not counted)"
],
[
"^cały mecz (.+)$",
"whole match $1"
],
[
"^(.+) walki$",
"$1 of combat"
],
[
"^Discord w starej wersji \\((\\d+) procesów, ([\\d,]+) GB RAM\\) – nowa wersja Phoenix jest lżejsza: Ustawienia Discorda → Phoenix \\(wczesny dostęp\\)$",
"Discord is the old version ($1 processes, $2 GB RAM) – the new Phoenix version is lighter: Discord Settings → Phoenix (early access)"
],
[
"^Karta cieplejsza niż zwykle: (.+)$",
"GPU hotter than usual: $1"
],
[
"^Czas na (.+)$",
"Time at $1"
],
[
"^Rekord (.+) \\(mecz\\)$",
"$1 record (match)"
],
[
"^Karta częściej na limicie mocy: (.+)$",
"GPU at the power limit more often: $1"
],
[
"^Profil grafiki: (.+) \\(DLSS (.+)\\)$",
"Graphics profile: $1 (DLSS $2)"
],
[
"^w (.+) walki$",
"in $1 of combat"
],
[
"^prawdziwe klatki (\\d+)/s$",
"real frames $1/s"
],
[
"^najgorszy 1% ([\\d.,]+) ms$",
"worst 1% $1 ms"
],
[
"^([\\d ]+) → ([\\d ]+) MHz · zwalnia z gorąca$",
"$1 → $2 MHz · slows down from heat"
],
[
"^([\\d ]+) → ([\\d ]+) MHz · stabilny$",
"$1 → $2 MHz · stable"
],
[
"^w tym samym czasie też: (.+)$",
"at the same time also: $1"
],
[
"^Wentylatory: krzywa Legion → MAX$",
"Fans: Legion curve → MAX"
],
[
"^Wentylatory: MAX → krzywa Legion$",
"Fans: MAX → Legion curve"
],
[
"^Pole widzenia: (.+)$",
"Field of view: $1"
]
],
"fr": [
[
"DLSS Maximum Performance – ładniejszy obraz, opóźnienie ok. 2 ms wyższe",
"DLSS Maximum Performance – nicer image, latency about 2 ms higher"
],
[
"DLSS Ultra Performance – niższe opóźnienie i więcej prawdziwych klatek",
"DLSS Ultra Performance – lower latency and more real frames"
],
[
"karta częściej dochodziła do limitu mocy w cięższych scenach",
"the GPU hit the power limit more often in heavier scenes"
],
[
"temperatura w normie, więc to nie kurz ani chłodzenie",
"temperature is normal, so it is not dust or cooling"
],
[
"Generator klatek, Reflex i reszta ustawień bez zmian.",
"Frame generation, Reflex and the other settings stay the same."
],
[
"Kliknij – karta sesji trafi do schowka.",
"Click – the session card goes to the clipboard."
],
[
"więcej przycięć przy mapie i menu",
"more stutters at map and menu"
],
[
"mniej przycięć przy mapie i menu",
"fewer stutters at map and menu"
],
[
"z rzędu bez przycięć w walce",
"in a row without stutters in combat"
],
[
"Wi-Fi albo router tej sieci",
"Wi-Fi or this network's router"
],
[
"Procesor ogranicza klatki",
"CPU limits frames"
],
[
"w sieci bez Starlinka",
"on a network without Starlink"
],
[
"najniższe opóźnienie",
"lowest latency"
],
[
"Przełącza na profil",
"Switches to the profile"
],
[
"sieć bez Starlinka",
"network without Starlink"
],
[
"najwięcej czasu na",
"most time at"
],
[
"przy mapie i menu",
"at map and menu"
],
[
"np. ciężkie mecze",
"e.g. heavy matches"
],
[
"poprzedni rekord",
"previous record"
],
[
"antena Starlink",
"Starlink dish"
],
[
"rekordowa seria",
"record streak"
],
[
"karta średnio",
"GPU average"
],
[
"brak odczytu",
"no reading"
],
[
"ze znajomymi",
"with friends"
],
[
"vs poprzedni",
"vs previous"
],
[
"czysta sesja",
"clean session"
],
[
"brak danych",
"no data"
],
[
"na limicie",
"at cap"
],
[
"kompilacja",
"build"
],
[
"najsłabszy",
"worst"
],
[
"opóźnienie",
"latency"
],
[
"tygodniach",
"weeks"
],
[
"przeszkody",
"obstructions"
],
[
"najlepszy",
"best"
],
[
"prawdziwe",
"real"
],
[
"w meczach",
"in matches"
],
[
"poprzedni",
"previous"
],
[
"sterownik",
"driver"
],
[
"ostatnio",
"last"
],
[
"na każde",
"per"
],
[
"zasilacz",
"charger"
],
[
"czas na",
"time at"
],
[
"ciężkie",
"heavy"
],
[
"przerwy",
"drops"
],
[
"przerwa",
"drop"
],
[
"wahania",
"jitter"
],
[
"min gry",
"min played"
],
[
"bateria",
"battery"
],
[
"w walce",
"in combat"
],
[
"lekkie",
"light"
],
[
"ciężki",
"heavy"
],
[
"meczów",
"matches"
],
[
"poprz.",
"prev."
],
[
"opóźn.",
"latency"
],
[
"oczek.",
"exp."
],
[
"przyc.",
"stutters"
],
[
"utrata",
"loss"
],
[
"krótka",
"short"
],
[
"zwykle",
"usual"
],
[
"lekki",
"light"
],
[
"mecze",
"matches"
],
[
"meczu",
"match"
],
[
"maks.",
"max."
],
[
"sesji",
"sessions"
],
[
"sesje",
"sessions"
],
[
"sesja",
"session"
],
[
"rdzeń",
"core"
],
[
"karta",
"GPU"
],
[
"luźna",
"casual"
],
[
"h gry",
"h played"
],
[
"mecz",
"match"
],
[
"śr.",
"avg."
],
[
"dni",
"days"
]
]
}
'@
