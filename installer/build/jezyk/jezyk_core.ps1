# Jezyk_COD.ps1 – język interfejsu COD Godmode: polski albo angielski (Ustawienia → Ogólne → Język; „auto” = wybór z instalatora,
# a bez niego język Windows). Tłumaczenie w warstwie wyświetlania: logika, pliki danych i dzienniki zostają po polsku, a teksty
# pokazywane użytkownikowi (panele, nakładka, ikona, menu, powiadomienia, Ustawienia, raport) przechodzą przez Tr.
# Słownik: dokładne teksty + wzorce (wyrażenia regularne, wspólne z raportem w JavaScript) + teksty złożone z części „ · ”.
# Autor: claude-opus-5-5, 02.12.2026 (v1, COD Godmode 1.16.0)

$script:jezykApp = $null; $script:TrDok = $null; $script:TrDokI = $null; $script:TrWz = $null; $script:TrFr = $null; $script:TrPam = $null
if ($null -eq $script:TrZbieraj) { $script:TrZbieraj = $false }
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
function Reset-JezykApp { $script:jezykApp = $null; $script:TrPam = $null }   # po zmianie w Ustawieniach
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
function Get-TrPodzial([string]$S) {   # tekst złożony z części („a · b”, „a – b”, wiersze)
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
    foreach ($w in $script:TrWz) {
        $m = $w[0].Match($S)
        if ($m.Success) {   # $1 = grupa bez zmian, $T1 = grupa przetłumaczona
            $r = [regex]::Replace($w[1], '\$(T?)(\d)', { param($x) $g = $m.Groups[[int]$x.Groups[2].Value].Value; if ($x.Groups[1].Value) { $q = Get-TrCzesc $g; if ($null -eq $q) { $g } else { $q } } else { $g } })
            if ($wielkie) { $r = $r.ToUpper() }
            if ($script:TrPolskie.IsMatch($r)) { $sp = Get-TrPodzial $S; if ($null -ne $sp -and $script:TrPolskie.Matches($sp).Count -lt $script:TrPolskie.Matches($r).Count) { return $sp } }
            return $r
        }
    }
    return (Get-TrPodzial $S)
}
function Tr([string]$S) {   # tekst do wyświetlenia w wybranym języku
    if (-not $S) { return $S }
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
    if ($null -eq $El -or (Get-JezykApp) -ne 'en') { return }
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
            if ((Get-JezykApp) -eq 'en') { if (-not $i.AccessibleName) { $i.AccessibleName = $i.Text }; $n = Tr $o; if ($n -cne $i.Text) { $i.Text = $n } }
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
