# Okno_COD.ps1 – główne okno COD Godmode: Start, Autopilot, Raport, Diagnoza, Ustawienia (w procesie programu przy zegarze).
# Dołączany (dot-source) przez Zasobnik_COD.ps1. Okno niemodalne: ikona i wykrywanie gry działają dalej, a start gry je zamyka.
# Strony Start / Autopilot / Raport / Diagnoza budowane przy wejściu (tylko odczyt plików programu); Ustawienia = dotychczasowe okno osadzone w środku.
# Autor: claude-opus-5-6, 28.12.2026 (v1, COD Godmode 2.0.0; v1.2, 2.0.2: ochrona przed błędami; v1.1, 2.0.1: okno mieści się na małym ekranie, Ustawienia gotowe zawczasu)

$script:okno = $null          # @{ win; rama; strona; ui; plik }
$script:okXmlns = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"'
$script:okStrony = @(@('Start', '&#xE80F;'), @('Autopilot', '&#xE945;'), @('Raport', '&#xE9D9;'), @('Diagnoza', '&#xE9D5;'), @('Ustawienia', '&#xE713;'))

# ---------------------------------------------------------------- klocki (tekst XAML)
function Ok-E([string]$T) { return [Security.SecurityElement]::Escape((Tr $T)) }
function Ok-Surowy([string]$T) { return [Security.SecurityElement]::Escape($T) }
function Ok-T([string]$T, [double]$Sz = 13, [string]$Kol = '#FFFFFFFF', [string]$Waga = 'Normal', [string]$Dod = '') { return ('<TextBlock Text="{0}" FontSize="{1}" Foreground="{2}" FontWeight="{3}" TextWrapping="Wrap" {4}/>' -f (Ok-E $T), $Sz.ToString([Globalization.CultureInfo]::InvariantCulture), $Kol, $Waga, $Dod) }
function Ok-Karta([string]$W, [string]$Dod = '') { return "<Border Background=`"#0DFFFFFF`" BorderBrush=`"#18FFFFFF`" BorderThickness=`"1`" CornerRadius=`"8`" Padding=`"18,15`" $Dod>$W</Border>" }
function Ok-Kol([string]$St) { switch ($St) { 'warn' { '#FCE100' } 'crit' { '#FF99A4' } 'info' { '#60CDFF' } 'off' { '#9D9D9D' } default { '#6CCB5F' } } }
function Ok-Nagl([string]$T, [string]$Prawo = '') { return ('<DockPanel Margin="0,0,0,10">' + $(if ($Prawo) { Ok-T $Prawo 12.5 '#87FFFFFF' 'Normal' 'DockPanel.Dock="Right" VerticalAlignment="Center"' } else { '' }) + (Ok-T $T 15 '#FFFFFFFF' 'SemiBold') + '</DockPanel>') }
function Ok-Tytul([string]$T, [string]$Pod, [string]$Prawo = '') { return ('<DockPanel Margin="2,0,2,18">' + $(if ($Prawo) { '<StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Top">' + $Prawo + '</StackPanel>' } else { '' }) + '<StackPanel>' + (Ok-T $T 26 '#FFFFFFFF' 'SemiBold') + (Ok-T $Pod 13.5 '#90FFFFFF' 'Normal' 'Margin="0,2,0,0"') + '</StackPanel></DockPanel>') }
function Ok-Btn([string]$N, [string]$T, [switch]$Glowny, [string]$Dod = '') { return ('<Button x:Name="{0}" Content="{1}" Style="{{DynamicResource {2}}}" {3}/>' -f $N, (Ok-E $T), $(if ($Glowny) { 'OkGlowny' } else { 'OkBtn' }), $Dod) }
function Ok-Kafel([string]$L, [string]$V, [string]$U, [string]$S, [string]$St = 'ok') {
    $kv = $(if (@('warn', 'crit') -contains $St) { Ok-Kol $St } else { '#FFFFFFFF' })
    return (Ok-Karta ('<StackPanel><StackPanel Orientation="Horizontal"><Ellipse Width="7" Height="7" Fill="' + (Ok-Kol $St) + '" Margin="0,1,8,0" VerticalAlignment="Center"/>' + (Ok-T $L 13 '#B8FFFFFF') + '</StackPanel><TextBlock Margin="0,5,0,0"><Run Text="' + (Ok-E $V) + '" FontSize="29" FontWeight="SemiBold" Foreground="' + $kv + '"/><Run Text=" ' + (Ok-E $U) + '" FontSize="13" Foreground="#87FFFFFF"/></TextBlock>' + (Ok-T $S 12.5 '#87FFFFFF' 'Normal' 'Margin="0,2,0,0"') + '</StackPanel>') 'Margin="0,0,12,0"')
}
function Ok-Tabela($Naglowki, $Wiersze, [string]$Szer) {   # $Szer: kolumny Grid, np. '*,90,90'; komórka = tekst albo @{ t; k = kolor; w = waga }
    $kl = @($Szer -split ','); $x = '<Grid><Grid.ColumnDefinitions>' + ((@($kl) | ForEach-Object { '<ColumnDefinition Width="' + $_ + '"/>' }) -join '') + '</Grid.ColumnDefinitions><Grid.RowDefinitions>' + ('<RowDefinition Height="Auto"/>' * (1 + @($Wiersze).Count)) + '</Grid.RowDefinitions>'
    for ($c = 0; $c -lt $kl.Count; $c++) { $x += Ok-T ([string]@($Naglowki)[$c]) 12.5 '#87FFFFFF' 'Normal' ("Grid.Column=`"$c`" Margin=`"0,0,8,7`" TextAlignment=`"" + $(if ($c) { 'Right' } else { 'Left' }) + '"') }
    $r = 0
    foreach ($w in @($Wiersze)) {
        $r++; $x += "<Border Grid.Row=`"$r`" Grid.ColumnSpan=`"$($kl.Count)`" BorderBrush=`"#12FFFFFF`" BorderThickness=`"0,1,0,0`"/>"
        for ($c = 0; $c -lt $kl.Count; $c++) { $q = @($w)[$c]; $t = $(if ($q -is [hashtable]) { [string]$q.t } else { [string]$q }); $k = $(if ($q -is [hashtable] -and $q.k) { [string]$q.k } else { '#E8FFFFFF' }); $x += Ok-T $t 13.5 $k $(if ($q -is [hashtable] -and $q.w) { [string]$q.w } else { 'Normal' }) ("Grid.Row=`"$r`" Grid.Column=`"$c`" Margin=`"0,7,8,7`" TextAlignment=`"" + $(if ($c) { 'Right' } else { 'Left' }) + '"') }
    }
    return $x + '</Grid>'
}
function Ok-Wykres($Serie, [double]$W, [double]$H, [double]$Min, [double]$Max, $Prog = $null, [string[]]$Czasy = @()) {   # $Serie: @(@{ d = liczby; k = kolor; g = grubość })
    $ic = [Globalization.CultureInfo]::InvariantCulture; $lw = 34.0; $wh = $H - 18; $ww = $W - $lw; if ($Max -le $Min) { $Max = $Min + 1 }
    $Y = { param($v) $wh - ($wh - 4) * ([Math]::Max($Min, [Math]::Min($Max, $v)) - $Min) / ($Max - $Min) }
    $x = '<Canvas Width="' + $W.ToString($ic) + '" Height="' + $H.ToString($ic) + '" ClipToBounds="True">'
    foreach ($f in 0.0, 0.5, 1.0) { $v = $Min + ($Max - $Min) * $f; $yy = & $Y $v; $x += ('<Line X1="{0}" X2="{1}" Y1="{2}" Y2="{2}" Stroke="#14FFFFFF" StrokeThickness="1"/><TextBlock Canvas.Left="0" Canvas.Top="{3}" Width="28" TextAlignment="Right" FontSize="11" Foreground="#6FFFFFFF" Text="{4}"/>' -f $lw.ToString($ic), $W.ToString($ic), $yy.ToString('0.0', $ic), ([Math]::Max(0.0, $yy - 8)).ToString('0.0', $ic), [int][Math]::Round($v)) }
    if ($null -ne $Prog) { $yy = & $Y ([double]$Prog); $x += ('<Line X1="{0}" X2="{1}" Y1="{2}" Y2="{2}" Stroke="#5AFFFFFF" StrokeThickness="1" StrokeDashArray="3 3"/>' -f $lw.ToString($ic), $W.ToString($ic), $yy.ToString('0.0', $ic)) }
    foreach ($s in @($Serie)) {
        $d = @($s.d); if ($d.Count -lt 2) { continue }
        $np = [int][Math]::Min($d.Count, [Math]::Max(40, $ww / 2)); $krok = $d.Count / [double]$np; $sb = New-Object System.Text.StringBuilder; $pisz = $false
        for ($i = 0; $i -lt $np; $i++) {
            $su = 0.0; $n = 0; for ($j = [int][Math]::Floor($i * $krok); $j -lt [Math]::Min($d.Count, [int][Math]::Floor(($i + 1) * $krok)); $j++) { if ($null -ne $d[$j]) { $su += [double]$d[$j]; $n++ } }
            if (-not $n) { $pisz = $false; continue }
            [void]$sb.Append($(if ($pisz) { 'L' } else { 'M' })).Append(($lw + $ww * $i / [Math]::Max(1, $np - 1)).ToString('0.0', $ic)).Append(',').Append((& $Y ($su / $n)).ToString('0.0', $ic)).Append(' '); $pisz = $true
        }
        if ($sb.Length) { $x += '<Path Data="' + $sb.ToString().Trim() + '" Stroke="' + [string]$s.k + '" StrokeThickness="' + $(if ($s.g) { [string]$s.g } else { '1.5' }) + '" StrokeLineJoin="Round"/>' }
    }
    $nc = @($Czasy).Count; for ($i = 0; $i -lt $nc; $i++) { $x += ('<TextBlock Canvas.Left="{0}" Canvas.Top="{1}" FontSize="11" Foreground="#6FFFFFFF" Text="{2}"/>' -f ($lw + ($ww - 32) * $i / [Math]::Max(1, $nc - 1)).ToString('0.0', $ic), ($H - 15).ToString($ic), (Ok-Surowy $Czasy[$i])) }
    return $x + '</Canvas>'
}
function Ok-Slupki($Mecze, [double]$W, [double]$H) {   # czas na limicie klatek w każdym meczu
    $ic = [Globalization.CultureInfo]::InvariantCulture; $m = @($Mecze | Select-Object -Last 9); $x = '<StackPanel Orientation="Horizontal" Height="' + $H.ToString($ic) + '">'; $sz = [Math]::Min(66.0, $W / [Math]::Max(1, $m.Count))
    for ($i = 0; $i -lt $m.Count; $i++) {
        $l = $(if ($null -ne $m[$i].lim) { [Math]::Max(0.0, [Math]::Min(100.0, [double]$m[$i].lim)) } else { 0.0 }); $hb = [Math]::Max(3.0, ($H - 44) * $l / 100.0)
        $x += '<StackPanel Width="' + $sz.ToString('0.0', $ic) + '" VerticalAlignment="Bottom">' + '<TextBlock Text="' + [int][Math]::Round($l) + '%" FontSize="12.5" FontWeight="SemiBold" Foreground="#FFFFFFFF" HorizontalAlignment="Center" Margin="0,0,0,4"/><Border Width="32" Height="' + $hb.ToString('0.0', $ic) + '" CornerRadius="4" Background="' + $(if ($i -eq $m.Count - 1) { '#D9DCE1' } else { '#99D9DCE1' }) + '"/><TextBlock Text="' + $m[$i].t.ToString('HH:mm') + '" FontSize="11.5" Foreground="#87FFFFFF" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel>'
    }
    return $x + '</StackPanel>'
}
function Ok-Parsuj([string]$X) { return [System.Windows.Markup.XamlReader]::Parse($X) }
function Ok-Ms($V) { if ($null -eq $V) { return '—' }; return ([double]$V).ToString('0.0', [Globalization.CultureInfo]::InvariantCulture).Replace('.', ',') }
function Ok-Proc($V) { if ($null -eq $V) { return '—' }; return [string][int][Math]::Round([double]$V) + '%' }

# ---------------------------------------------------------------- dane
function Get-OkSesje([int]$Ile = 14) { return @(Read-HistoriaSesji | Where-Object { $_.plik_lacza -and $_.fps_limit_proc -and (ConvertTo-Liczba $_.minuty) -ge 10 } | Select-Object -Last $Ile) }
function Get-OkSesjaTekst($S) { $d = [string]$S.data; return ($d.Substring(8, 2) + '.' + $d.Substring(5, 2) + ' · ' + $S.start + '–' + $S.koniec) }

# ---------------------------------------------------------------- strona Start
function New-OkStart {
    $ses = @(Get-OkSesje 14); $s = $(if ($ses.Count) { $ses[-1] } else { $null }); $uw = @(Get-UwagiGotowosci); $st = Get-StanGotowosci; $n = $null; try { $n = Get-NormaSesji $(if ($s) { [double](ConvertTo-Liczba $s.fps_limit) } else { 0 }) } catch {}
    $sk = switch ($st) { 'brak' { 'crit' } 'uwaga' { 'warn' } default { 'ok' } }
    $pil = '<Border CornerRadius="14" Padding="13,6" Background="' + (Ok-Kol $sk).Replace('#', '#26') + '"><StackPanel Orientation="Horizontal"><Ellipse Width="8" Height="8" Fill="' + (Ok-Kol $sk) + '" Margin="0,1,8,0" VerticalAlignment="Center"/>' + (Ok-T $(if ($uw.Count) { Get-PowodTekst } elseif ($st -eq 'brak') { 'Brak łącza' } else { 'Wszystko w normie' }) 13 (Ok-Kol $sk) 'SemiBold') + '</StackPanel></Border>'
    $pod = @($(switch ([string](Get-TrybGry)) { 'dmz' { 'DMZ' } 'wz' { 'Warzone' } 'mp' { 'Multiplayer' } default { 'Call of Duty' } }), $(if ($script:got -and $script:got.kps -and $script:got.kps.sterownik) { (Tr 'sterownik') + ' ' + [string]$script:got.kps.sterownik }), $(if ($script:got -and $script:got.kontrola -and -not @($script:got.kontrola.roznice).Count) { Tr 'ustawienia zgodne z wzorcem' })) | Where-Object { $_ }
    $x = "<StackPanel $script:okXmlns>" + (Ok-Tytul $(if ($uw.Count) { "$($uw.Count) " + (Get-Odmiana $uw.Count 'uwaga' 'uwagi' 'uwag') } else { 'Gotowy do gry' }) (@($pod) -join ' · ') $pil)
    foreach ($u in $uw) { $x += (Ok-Karta (Ok-T ($u.Substring(0, 1).ToUpper() + $u.Substring(1)) 13.5) 'Margin="0,0,0,10"') }
    if (-not $s) { return (Ok-Parsuj ($x + (Ok-Karta (Ok-T 'Tu pojawi się podsumowanie po pierwszej sesji zagranej przez COD Godmode.' 14)) + '</StackPanel>')) }
    $lim = ConvertTo-Liczba $s.fps_limit_proc; $lat = ConvertTo-Liczba $s.opozn_sr; $wm = ConvertTo-Liczba $s.walka_min; $pw = ConvertTo-Liczba $s.przyc50_walka; $ks = [pscustomobject]@{ limPct = $lim; limit = (ConvertTo-Liczba $s.fps_limit); graMin = 60 }
    $rek = $null; try { $rek = Get-NoweRekordy ([string]$s.plik_lacza) } catch {}
    $stP = $(if ($null -ne $pw -and $wm -ge 5 -and ($pw * 60.0 / $wm) -ge 12) { 'warn' } else { 'ok' })
    $x += '<UniformGrid Rows="1" Margin="0,0,-12,14">' + (Ok-Kafel 'Klatki' ([string][int]$lim) ('% na ' + (Get-EtykietaCelu $ks.limit)) ($(if ($n) { "zwykle $([int]$n.lim)% · " } else { '' }) + 'prawdziwe ' + [string]$s.fps_prawdz + '/s') $(try { Get-StanKlatek $ks } catch { 'ok' }))
    $x += (Ok-Kafel 'Opóźnienie' (Ok-Ms $lat) 'ms' $(if ($n -and $null -ne $n.lat) { 'zwykle ' + (Ok-Ms $n.lat) + ' ms' } else { 'średnio w meczach' }) $(try { Get-StanOpoznienia $lat $ks.limit } catch { 'ok' }))
    $x += (Ok-Kafel 'Przycięcia w walce' $(if ($null -ne $pw) { [string][int]$pw } else { '—' }) '' $(if ($wm) { "$([int]$wm) min walki" + $(if ($rek -and [int]$rek.seriaM -ge 2) { ' · ' + [int]$rek.seriaM + ' ' + (Get-Odmiana ([int]$rek.seriaM) 'mecz' 'mecze' 'meczów') + ' bez przycięć' } else { '' }) } else { 'brak minut walki' }) $stP)
    $x += (Ok-Kafel 'Karta' ([string]$s.gpu_sr_c) '°C' ('maks. ' + [string]$s.gpu_maks_c + ' °C' + $(if ((ConvertTo-Liczba $s.limit_temp_proc) -ge 5) { ' · zwalnia z gorąca' } else { '' })) $(if ((ConvertTo-Liczba $s.limit_temp_proc) -ge 5) { 'warn' } else { 'ok' })) + '</UniformGrid>'
    $mm = @(Read-MeczeHistoria | Where-Object { $_.plik -eq [string]$s.plik_lacza }); $ap = $null; try { $ap = Get-ApPostep } catch {}; $S9 = Get-Autopilot
    $l = (Ok-Nagl 'Ostatnia sesja' ((Get-OkSesjaTekst $s) + $(if ($mm.Count) { ' · ' + $mm.Count + ' ' + (Get-Odmiana $mm.Count 'mecz' 'mecze' 'meczów') } else { '' }))) + $(if ($mm.Count) { (Ok-Slupki $mm 520 176) + (Ok-T ('Czas na ' + (Get-EtykietaCelu $ks.limit) + ' w każdym meczu') 12.5 '#87FFFFFF' 'Normal' 'Margin="0,10,0,0"') } else { Ok-T 'W tej sesji nie było meczu dłuższego niż 5 minut.' 13.5 '#B8FFFFFF' })
    $p = (Ok-Nagl 'Autopilot')
    if ($ap) { $w = $ap.wynik; $p += (Ok-T $ap.nazwa 14.5 '#FFFFFFFF' 'SemiBold') + (Ok-Pasek $ap.f) + (Ok-T "$($ap.n) z $($ap.cel) meczów · decyzja sama po ostatnim" 12.5 '#87FFFFFF' 'Normal' 'Margin="0,0,0,12"') + (Ok-Tabela @('', 'stare', 'nowe') @(@('Opóźnienie', ((Ok-Ms $w.latA) + ' ms'), ((Ok-Ms $w.latB) + ' ms')), @(('Czas na ' + (Get-EtykietaCelu $ks.limit)), (Ok-Proc $w.limA), (Ok-Proc $w.limB))) '*,80,80') }
    elseif ($S9.wl) { $k = @(Get-ApKolejka 1); $p += (Ok-T $(if ($k.Count) { 'Przy następnym starcie gry: ' + $k[0].nazwa } else { 'Nie ma teraz nic wartego sprawdzenia – ustawienia są dopasowane.' }) 13.5 '#D8FFFFFF') + $(if ($S9.info) { Ok-T ('Ostatnio: ' + $S9.info) 12.5 '#87FFFFFF' 'Normal' 'Margin="0,8,0,0"' } else { '' }) }
    else { $p += (Ok-T 'Sam sprawdza jedną zmianę grafiki naraz i zostawia lepszą. Czeka na Twoją zgodę.' 13.5 '#D8FFFFFF' 'Normal' 'Margin="0,0,0,14"') + (Ok-Btn 'DoAutopilota' 'Zobacz' -Dod 'HorizontalAlignment="Left"') }
    $x += '<Grid Margin="0,0,0,14"><Grid.ColumnDefinitions><ColumnDefinition Width="1.35*"/><ColumnDefinition Width="14"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>' + (Ok-Karta ('<StackPanel>' + $l + '</StackPanel>')) + (Ok-Karta ('<StackPanel>' + $p + '</StackPanel>') 'Grid.Column="2"') + '</Grid>'
    $dg = @(Get-DiagnozaLista 14 2); $x += Ok-Karta ('<StackPanel>' + (Ok-Nagl 'Diagnoza' 'ostatnie 14 dni') + (Ok-Zdarzenia $dg) + '</StackPanel>')
    $e = Ok-Parsuj ($x + '</StackPanel>'); $ba = $e.FindName('DoAutopilota'); if ($ba) { $ba.add_Click({ Show-OkStrona 'Autopilot' }) }; return $e
}
function Ok-Pasek([double]$F) { $a = [Math]::Max(0.0001, [Math]::Min(1.0, $F)); $ic = [Globalization.CultureInfo]::InvariantCulture; return ('<Grid Height="7" Margin="0,12,0,8"><Grid.ColumnDefinitions><ColumnDefinition Width="{0}*"/><ColumnDefinition Width="{1}*"/></Grid.ColumnDefinitions><Border Grid.ColumnSpan="2" CornerRadius="3.5" Background="#1CFFFFFF"/><Border CornerRadius="3.5" Background="#D9DCE1"/></Grid>' -f $a.ToString('0.0000', $ic), (1.0001 - $a).ToString('0.0000', $ic)) }
function Ok-Zdarzenia($L) {
    if (-not @($L).Count) { return (Ok-T 'Brak problemów z ustaloną przyczyną.' 13.5 '#B8FFFFFF') }
    $x = ''; $i = 0
    foreach ($z in @($L)) { $x += '<Grid Margin="0,' + $(if ($i) { '10' } else { '0' }) + ',0,0"><Grid.ColumnDefinitions><ColumnDefinition Width="104"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><StackPanel Orientation="Horizontal" VerticalAlignment="Top"><Ellipse Width="7" Height="7" Fill="' + (Ok-Kol $z.st) + '" Margin="0,2,9,0" VerticalAlignment="Center"/>' + (Ok-T $z.t.ToString('dd.MM HH:mm') 12.5 '#87FFFFFF') + '</StackPanel><StackPanel Grid.Column="1">' + (Ok-T $z.tytul 14 '#FFFFFFFF' 'SemiBold') + $(if ($z.opis) { Ok-T $z.opis 12.5 '#A0FFFFFF' 'Normal' 'Margin="0,2,0,0"' } else { '' }) + '</StackPanel></Grid>'; $i++ }
    return $x
}

# ---------------------------------------------------------------- strona Autopilot
function New-OkAutopilot {
    $S = Get-Autopilot; $ap = $null; try { $ap = Get-ApPostep } catch {}; $T = $S.test; $gra = [bool]($script:sesja -or $script:graDziala)
    $x = "<StackPanel $script:okXmlns>" + (Ok-Tytul 'Autopilot' 'Jedna zmiana naraz · zawsze z kopią · tylko przy zamkniętej grze' $(if ($S.zgoda) { Ok-Btn 'ApWl' $(if ($S.wl) { 'Wstrzymaj' } else { 'Wznów' }) } else { '' }))
    if (-not $S.zgoda) {
        $l = (Ok-Nagl 'Jak to działa') + (Ok-T 'Przed każdą sesją Autopilot wybiera wariant A (obecny) albo B (z jedną zmianą grafiki). Po 8 meczach na każdym sam decyduje: zostawia nowe ustawienie, jeśli jest lepsze albo ładniejsze bez straty, w innym razie wraca stare. Wyraźnie gorszy wariant kończy przed czasem.' 13.5 '#D8FFFFFF' 'Normal' 'LineHeight="21"') + (Ok-T 'Zgodę dajesz raz. Możesz ją cofnąć w każdej chwili – wtedy w grze zostają stare ustawienia.' 13.5 '#D8FFFFFF' 'Normal' 'Margin="0,10,0,16" LineHeight="21"') + (Ok-Btn 'ApZgoda' 'Włącz Autopilota' -Glowny -Dod 'HorizontalAlignment="Left"')
    } elseif ($ap) {
        $w = $ap.wynik; $r = { param($a, $b, $u, $mn) if ($null -eq $a -or $null -eq $b) { return @{ t = '—'; k = '#87FFFFFF' } }; $d = [Math]::Round([double]$b - [double]$a, 1); $z = $(if ($d -gt 0) { '+' } elseif ($d -lt 0) { '−' } else { '' }); @{ t = $z + (Ok-Ms ([Math]::Abs($d))) + $u; k = $(if ([Math]::Abs($d) -lt $mn[1]) { '#A0FFFFFF' } elseif (($d -lt 0) -eq [bool]$mn[0]) { '#8EDC83' } else { '#FCE100' }) } }
        $kw = '<UniformGrid Rows="1" Margin="-3,14,-3,8">'; $g = Get-ApGrupy $T; $sek = @(@($g.a | ForEach-Object { @{ t = $_.t; w = 'A' } }) + @($g.b | ForEach-Object { @{ t = $_.t; w = 'B' } }) | Where-Object { $_ } | Sort-Object { $_.t }); if ($sek.Count -gt 16) { $sek = @($sek | Select-Object -Last 16) }
        for ($i = 0; $i -lt 16; $i++) { $jest = ($i -lt $sek.Count); $war = $(if ($jest) { $sek[$i].w } else { '' }); $kw += '<Border Height="30" Margin="3,0" CornerRadius="5" Background="' + $(if (-not $jest) { '#0FFFFFFF' } elseif ($war -eq 'B') { '#A5A0FF' } else { '#D9DCE1' }) + '"><TextBlock Text="' + $war + '" FontSize="12.5" FontWeight="SemiBold" Foreground="#FF14161A" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>' }
        $l = (Ok-Nagl 'Teraz sprawdzam' $(if ($S.wl) { "$($ap.n) z $($ap.cel) meczów" } else { 'wstrzymane' })) + (Ok-T $ap.nazwa 19 '#FFFFFFFF' 'SemiBold') + (Ok-T $(if ([string]$T.kierunek -eq 'ladniej') { 'Cel: ładniejszy obraz bez straty klatek i opóźnienia.' } else { 'Cel: więcej klatek albo niższe opóźnienie.' }) 13 '#87FFFFFF' 'Normal' 'Margin="0,2,0,0"') + $kw + '</UniformGrid>' + (Ok-T 'Jeden kwadrat = jeden mecz. Wariant zmienia się tylko między sesjami.' 12.5 '#87FFFFFF' 'Normal' 'Margin="0,0,0,14"')
        $l += Ok-Tabela @('', 'A · obecne', 'B · nowe', 'Różnica') @(@('Opóźnienie', ((Ok-Ms $w.latA) + ' ms'), ((Ok-Ms $w.latB) + ' ms'), (& $r $w.latA $w.latB ' ms' @($true, 0.3))), @(('Czas na ' + (Get-EtykietaCelu)), (Ok-Proc $w.limA), (Ok-Proc $w.limB), (& $r $w.limA $w.limB $(if (Test-JezykEn) { ' pts' } else { ' pkt' }) @($false, 2))), @('Przycięcia w walce', ((Ok-Ms $w.p50wA) + '/h'), ((Ok-Ms $w.p50wB) + '/h'), (& $r $w.p50wA $w.p50wB '/h' @($true, 0.5))), @('Prawdziwe klatki', (Ok-Ms $w.realA), (Ok-Ms $w.realB), (& $r $w.realA $w.realB '' @($false, 1)))) '*,96,96,92'
    } else {
        $k0 = @(Get-ApKolejka 1); $l = (Ok-Nagl 'Teraz sprawdzam' $(if ($S.wl) { '' } else { 'wstrzymane' })) + (Ok-T $(if (-not $S.wl) { 'Autopilot jest wstrzymany. W grze są Twoje dotychczasowe ustawienia.' } elseif ($k0.Count) { 'Test zacznie się przy następnym starcie gry.' } else { 'Nie ma teraz nic wartego sprawdzenia – ustawienia są dopasowane albo były sprawdzane w ostatnich 60 dniach.' }) 13.5 '#D8FFFFFF' 'Normal' 'LineHeight="21"') + $(if ($S.info) { Ok-T ('Ostatnio: ' + $S.info) 13 '#A0FFFFFF' 'Normal' 'Margin="0,12,0,0"' } else { '' })
    }
    $u = $null; try { $u = (Get-ApWzorzec | ConvertFrom-Json).ustawienia } catch {}; $v = { param($k) if ($u) { [string]$u.$k } else { '' } }
    $p = (Ok-Nagl 'Wolno mi zmieniać') + '<StackPanel x:Name="ApLista"/>' + (Ok-T 'Nietykalne' 15 '#FFFFFFFF' 'SemiBold' 'Margin="0,16,0,8"')
    $p += Ok-T (@(('cienie ' + (& $v 'ShadowQuality@0')), 'pole widzenia', ('limit klatek ' + (& $v 'MaxFpsInGame@0')), 'Reflex', 'tryb DLSS', 'generowanie klatek', 'podkręcanie karty') -join ' · ') 13 '#A0FFFFFF' 'Normal' 'LineHeight="20"'
    $x += '<Grid Margin="0,0,0,14"><Grid.ColumnDefinitions><ColumnDefinition Width="1.5*"/><ColumnDefinition Width="14"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>' + (Ok-Karta ('<StackPanel>' + $l + '</StackPanel>')) + (Ok-Karta ('<StackPanel>' + $p + '</StackPanel>') 'Grid.Column="2"') + '</Grid>'
    $kol = @(Get-ApKolejka 4 | Where-Object { -not $T -or $_.id -ne $T.id } | Select-Object -First 3); $q = Ok-Nagl 'W kolejce'
    if ($kol.Count) { $i = 0; foreach ($z in $kol) { $i++; $q += '<Grid Margin="0,0,0,9"><Grid.ColumnDefinitions><ColumnDefinition Width="22"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>' + (Ok-T "$i" 13 '#87FFFFFF') + '<StackPanel Grid.Column="1">' + (Ok-T $z.nazwa 13.5 '#FFFFFFFF' 'SemiBold') + (Ok-T $z.opis 12.5 '#87FFFFFF') + '</StackPanel></Grid>' } } else { $q += Ok-T 'Pusto.' 13.5 '#A0FFFFFF' }
    $his = @(); try { if (Test-Path $histTestPath) { $his = @(Import-Csv $histTestPath -Delimiter ';' -Encoding UTF8 | Select-Object -Last 4); [array]::Reverse($his) } } catch {}
    $hx = (Ok-Nagl 'Historia') + $(if ($his.Count) { Ok-Tabela @('Zmiana', 'Opóźnienie', 'Decyzja') @($his | ForEach-Object { , @(([string]$_.nazwa -replace '^Autopilot: ', ''), $(if ($_.lat_a -and $_.lat_b) { [string]$_.lat_a + ' → ' + [string]$_.lat_b } else { '—' }), [string]$_.decyzja) }) '*,110,96' } else { Ok-T 'Tu pojawią się zakończone testy.' 13.5 '#A0FFFFFF' })
    $x += '<Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="14"/><ColumnDefinition Width="1.35*"/></Grid.ColumnDefinitions>' + (Ok-Karta ('<StackPanel>' + $q + '</StackPanel>')) + (Ok-Karta ('<StackPanel>' + $hx + '</StackPanel>') 'Grid.Column="2"') + '</Grid></StackPanel>'
    $e = Ok-Parsuj $x; $li = $e.FindName('ApLista')
    foreach ($id in $script:apLista.Keys) {
        $c = New-Object System.Windows.Controls.CheckBox; $c.Style = $script:okno.rama.FindResource('OkPole'); $c.Content = (Tr $script:apLista[$id].n); $c.Tag = $id; $c.IsChecked = (@($S.lista) -contains $id); $c.IsEnabled = -not $gra
        $c.add_Click({ param($s1, $e1) try { Set-ApDozwolone ([string]$s1.Tag) ([bool]$s1.IsChecked) } catch { LogZ ('Autopilot: ' + $_.Exception.Message) }; Show-OkStrona 'Autopilot' }); [void]$li.Children.Add($c)
    }
    $bz = $e.FindName('ApZgoda'); if ($bz) { $bz.IsEnabled = -not $gra; $bz.add_Click({ try { Set-ApWlacz $true } catch { LogZ ('Autopilot: ' + $_.Exception.Message) }; Show-OkStrona 'Autopilot' }) }
    $bw = $e.FindName('ApWl'); if ($bw) { $bw.IsEnabled = -not $gra; $bw.add_Click({ try { Set-ApWlacz (-not (Get-Autopilot).wl) } catch { LogZ ('Autopilot: ' + $_.Exception.Message) }; Show-OkStrona 'Autopilot' }) }
    return $e
}

# ---------------------------------------------------------------- strona Raport
function New-OkRaport {
    $ses = @(Get-OkSesje 14); [array]::Reverse($ses)
    if (-not $ses.Count) { return (Ok-Parsuj ("<StackPanel $script:okXmlns>" + (Ok-Tytul 'Raport' 'przebieg sesji i meczów') + (Ok-Karta (Ok-T 'Raport pojawi się po pierwszej sesji zagranej przez COD Godmode.' 14)) + '</StackPanel>')) }
    if (-not $script:okno.plik -or -not @($ses | Where-Object { $_.plik_lacza -eq $script:okno.plik }).Count) { $script:okno.plik = [string]$ses[0].plik_lacza }
    $s = @($ses | Where-Object { $_.plik_lacza -eq $script:okno.plik })[0]
    $x = "<Grid $script:okXmlns><Grid.RowDefinitions><RowDefinition Height=`"Auto`"/><RowDefinition Height=`"*`"/></Grid.RowDefinitions><Grid.ColumnDefinitions><ColumnDefinition Width=`"212`"/><ColumnDefinition Width=`"14`"/><ColumnDefinition Width=`"*`"/></Grid.ColumnDefinitions><StackPanel Grid.ColumnSpan=`"3`">" + (Ok-Tytul 'Raport' ((Get-OkSesjaTekst $s) + ' · ' + (Convert-TerminyPrzed ([string]$s.gra))) (Ok-Btn 'Pelny' 'Pełny raport w przeglądarce')) + '</StackPanel><StackPanel x:Name="Sesje" Grid.Row="1"/><StackPanel Grid.Row="1" Grid.Column="2">'
    $lc = Join-Path $PSScriptRoot ('logi_lacza\' + [string]$s.plik_lacza); $fps = @(); $real = @(); $lat = @(); $png = @(); $tmp = @(); $cz = @()
    if (Test-Path $lc) {
        try { $wl = @(Import-Csv $lc -Delimiter ';'); $kr = [Math]::Max(1, [int][Math]::Floor($wl.Count / 700)); for ($iw = 0; $iw -lt $wl.Count; $iw += $kr) { $r = $wl[$iw]; $cz += ([string]$r.czas).Substring(0, 5); $fps += , (ConvertTo-Liczba $r.fps); $real += , (ConvertTo-Liczba $r.prawdz_fps); $lat += , (ConvertTo-Liczba $r.opozn_ms); $png += , $(if ([string]$r.internet_ms -match '^\d') { ConvertTo-Liczba $r.internet_ms } else { $null }); $tmp += , (ConvertTo-Liczba $r.gpu_c) } } catch {}
    }
    $os = @(); if ($cz.Count -ge 5) { for ($i = 0; $i -lt 5; $i++) { $os += $cz[[int][Math]::Floor(($cz.Count - 1) * $i / 4.0)] } }
    $lg = { param($n1, $k1) '<Border Width="12" Height="3" CornerRadius="1.5" Background="' + $k1 + '" VerticalAlignment="Center" Margin="14,1,6,0"/>' + (Ok-T $n1 12.5 '#A0FFFFFF') }
    $na = { param($t1, $l1) '<DockPanel Margin="0,0,0,8"><StackPanel DockPanel.Dock="Right" Orientation="Horizontal">' + $l1 + '</StackPanel>' + (Ok-T $t1 14 '#FFFFFFFF' 'SemiBold') + '</DockPanel>' }
    $limF = ConvertTo-Liczba $s.fps_limit; $mxF = [Math]::Max(120.0, [Math]::Ceiling(1.05 * $(if ($limF) { [double]$limF } else { 240 }) / 20.0) * 20.0)
    $x += Ok-Karta ('<StackPanel>' + (& $na 'Klatki' ((& $lg 'na ekranie' '#6CCB5F') + (& $lg 'prawdziwe' '#D9DCE1'))) + (Ok-Wykres @(@{ d = $fps; k = '#6CCB5F' }, @{ d = $real; k = '#D9DCE1'; g = 1.2 }) 716 128 0 $mxF $limF $os) + '</StackPanel>') 'Margin="0,0,0,12"'
    $maxP = 60.0; foreach ($q in $png) { if ($null -ne $q -and $q -gt $maxP) { $maxP = $q } }; $maxP = [Math]::Min(200.0, [Math]::Ceiling($maxP / 20.0) * 20.0)
    $x += '<UniformGrid Rows="1" Margin="0,0,-12,12">' + (Ok-Karta ('<StackPanel>' + (& $na 'Opóźnienie (ms)' '') + (Ok-Wykres @(, @{ d = $lat; k = '#FF8FC4' }) 200 92 10 50) + '</StackPanel>') 'Margin="0,0,12,0"') + (Ok-Karta ('<StackPanel>' + (& $na 'Ping (ms)' '') + (Ok-Wykres @(, @{ d = $png; k = '#2DD4BF' }) 200 92 0 $maxP 45) + '</StackPanel>') 'Margin="0,0,12,0"') + (Ok-Karta ('<StackPanel>' + (& $na 'Karta (°C)' '') + (Ok-Wykres @(, @{ d = $tmp; k = '#FF9A6B' }) 200 92 40 95 $(try { [double](Get-UstawieniaTrybu).progTemp } catch { 87 })) + '</StackPanel>') 'Margin="0,0,12,0"') + '</UniformGrid>'
    $mm = @(Read-MeczeHistoria | Where-Object { $_.plik -eq [string]$s.plik_lacza } | Select-Object -Last 8)
    $x += Ok-Karta ('<StackPanel>' + (Ok-Nagl 'Mecze' $(if ($mm.Count) { '' } else { 'brak meczów ≥5 min' })) + $(if ($mm.Count) { Ok-Tabela @('Początek', 'Czas', ('Na ' + (Get-EtykietaCelu $limF)), 'Opóźnienie', 'Prawdziwe klatki', 'Przycięcia w walce') @($mm | ForEach-Object { , @($_.t.ToString('HH:mm'), ([string][int][Math]::Round([double]$_.min) + ' min'), @{ t = (Ok-Proc $_.lim); w = 'SemiBold' }, ((Ok-Ms $_.lat) + ' ms'), (Ok-Ms $_.real), $(if ($null -ne $_.p50w) { (Ok-Ms $_.p50w) + '/h' } else { '—' })) }) '*,80,86,100,124,136' } else { '' }) + '</StackPanel>')
    $e = Ok-Parsuj ($x + '</StackPanel></Grid>'); $li = $e.FindName('Sesje')
    foreach ($q in $ses) {
        $b = New-Object System.Windows.Controls.Button; $b.Style = $script:okno.rama.FindResource('OkPozycja'); $b.Tag = [string]$q.plik_lacza; if ($q.plik_lacza -eq $script:okno.plik) { $b.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFrom('#1AFFFFFF') }
        $b.Content = Ok-Parsuj ("<DockPanel $script:okXmlns>" + (Ok-T (Ok-Proc (ConvertTo-Liczba $q.fps_limit_proc)) 13 '#FFFFFFFF' 'SemiBold' 'DockPanel.Dock="Right"') + (Ok-T (Get-OkSesjaTekst $q) 13 '#D0FFFFFF') + '</DockPanel>')
        $b.add_Click({ param($s1, $e1) $script:okno.plik = [string]$s1.Tag; Show-OkStrona 'Raport' }); [void]$li.Children.Add($b)
    }
    $e.FindName('Pelny').add_Click({ try { [void][ZasobnikNat]::AllowSetForegroundWindow(-1) } catch {}; try { if (Test-Path $raportPath) { Start-Process $raportPath } else { Start-Raport -Otworz } } catch { LogZ ('Raport: ' + $_.Exception.Message) } })
    return $e
}

# ---------------------------------------------------------------- strona Diagnoza
function New-OkDiagnoza {
    $x = "<StackPanel $script:okXmlns>" + (Ok-Tytul 'Diagnoza' 'Kto zawinił – tylko zdarzenia z ustaloną przyczyną' (Ok-Btn 'Dziennik' 'Otwórz dziennik'))
    $x += Ok-Karta ('<StackPanel>' + (Ok-Nagl 'Zdarzenia' 'ostatnie 30 dni') + (Ok-Zdarzenia @(Get-DiagnozaLista 30 6)) + '</StackPanel>') 'Margin="0,0,0,14"'
    $r = @(); try { $r = @(Get-RadyAktualizacji) } catch {}
    $x += Ok-Karta ('<StackPanel>' + (Ok-Nagl 'Po aktualizacjach' 'mecze przed i po') + $(if ($r.Count) { Ok-Tabela @('Zmiana', 'Wynik', 'Rada') @($r | ForEach-Object { , @(($_.t.ToString('dd.MM') + ' · ' + $_.nazwa), @{ t = $_.ocena; k = (Ok-Kol $_.st) }, $_.rada) }) '*,170,250' } else { Ok-T 'W ostatnich 30 dniach nie było aktualizacji gry, sterownika ani Windows.' 13.5 '#A0FFFFFF' }) + '</StackPanel>') 'Margin="0,0,0,14"'
    $x += Ok-Karta ('<DockPanel><Grid x:Name="DiscMiejsce" DockPanel.Dock="Right" VerticalAlignment="Center" Margin="20,0,0,0"/><StackPanel>' + (Ok-T 'Zerwania głosu na Discordzie' 14 '#FFFFFFFF' 'SemiBold') + (Ok-T 'Po sesji czytam z dziennika Discorda na tym komputerze tylko wpisy o zerwaniu połączenia głosowego. Bez wiadomości, nazw kanałów i kont, nic nie jest wysyłane.' 12.5 '#A0FFFFFF' 'Normal' 'Margin="0,3,0,0"') + '</StackPanel></DockPanel>')
    $e = Ok-Parsuj ($x + '</StackPanel>')
    $c = New-Object System.Windows.Controls.CheckBox; $c.Style = $script:okno.rama.FindResource('OkPole'); $c.Content = (Tr 'Sprawdzaj'); $c.IsChecked = [bool](Get-UstawieniaTrybu).diagDiscord
    $c.add_Click({ param($s1, $e1) try { $u1 = Get-UstawieniaTrybu; $u1.diagDiscord = [bool]$s1.IsChecked; Save-UstawieniaTrybu $u1; LogZ ('Diagnoza Discorda: ' + $(if ($s1.IsChecked) { 'włączona' } else { 'wyłączona' })) } catch { LogZ ('Diagnoza: ' + $_.Exception.Message) } })
    [void]$e.FindName('DiscMiejsce').Children.Add($c)
    $e.FindName('Dziennik').add_Click({ try { Start-Process notepad.exe -ArgumentList ('"' + (Join-Path $PSScriptRoot 'Graj_COD.log') + '"') } catch {} })
    return $e
}

# ---------------------------------------------------------------- strona Ustawienia (dotychczasowe okno, osadzone)
function New-OkUstawienia {
    $nowe = (-not $script:ui); if ($nowe) { $script:ui = New-UstawieniaUI }; $ui0 = $script:ui   # raz na otwarcie okna – powrót na stronę od razu
    if ($script:ustStrona) { try { foreach ($it in $ui0.FindName('Nav').Items) { if ([string]$it.Tag -eq $script:ustStrona) { $it.IsSelected = $true } } } catch {}; $script:ustStrona = $null }
    if (-not $nowe) { return $ui0 }
    foreach ($e in @($ui0.Child.Children | Where-Object { [string]$_.Tag -eq 'chroma' })) { $ui0.Child.Children.Remove($e) }   # obwódkę ma całe okno
    $ui0.FindName('Naglowek').Visibility = 'Collapsed'; $ui0.Background = [System.Windows.Media.Brushes]::Transparent; $ui0.HorizontalAlignment = 'Left'
    $ui0.FindName('Anuluj').Visibility = 'Collapsed'
    $script:akcjaPoUst = $null; $script:uiBlad = $null; $script:wzWynik = $null
    $ui0.FindName('Zapisz').add_Click({
        $script:uiBlad = $null; $zm = @(Save-UstawieniaZOkna $script:ui); $inf = $script:ui.FindName('Info'); $bc = New-Object System.Windows.Media.BrushConverter
        if ($script:uiBlad) { $inf.Text = (Tr $script:uiBlad); $inf.Foreground = $bc.ConvertFrom('#FFFCE100') }
        else { $inf.Text = '✓ ' + $(if ($zm.Count) { (Tr 'Zapisano') + ' – ' + ((@($zm) | ForEach-Object { Tr ([string]$_) }) -join ', ') + ' · ' + (Tr 'tryb gry: od następnej sesji') } else { Tr 'Bez zmian – wszystko zapisane' }); $inf.Foreground = $bc.ConvertFrom('#FF6CCB5F') }
        $script:wzListaOdswiez = $true
    })
    $script:tWzUi = New-Object System.Windows.Threading.DispatcherTimer; $script:tWzUi.Interval = [TimeSpan]::FromMilliseconds(700)
    $script:tWzUi.add_Tick({ if ($script:okno -and $script:okno.strona -ne 'Ustawienia') { return }; try { if ($script:naprawProc -or $script:naprawSpr) { Receive-Naprawa }; [void](Receive-Sprawdzenie); Update-UstWzorzec $script:uiUst; Update-UstProfil $script:uiUst; Update-UstSystem $script:uiUst } catch {} }); $script:tWzUi.Start()
    return $ui0
}
function Close-OkUstawienia {   # sprzątanie po stronie Ustawienia (zegary, drzewo kontrolek, podgląd chromy bez Zapisz)
    if (-not $script:ui) { return }
    try { if ($script:tWzUi) { $script:tWzUi.Stop(); $script:tWzUi = $null } } catch {}
    try { if ($script:tAktUi) { $script:tAktUi.Stop(); $script:tAktUi = $null } } catch {}
    try { $uz = Get-UstawieniaTrybu; $script:PanelChroma.sila = [int]$uz.chromaSila; $script:PanelChroma.ruch = [bool]$uz.chromaRuch } catch {}
    $script:uiUst = $null; $script:uiKroki = @{}; $script:uiProg = $null; $script:ui = $null
}

# ---------------------------------------------------------------- rama okna
function New-OkRama {
    $ft = 'Segoe UI Variable Text, Segoe UI'; $fi = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $nav = ''; foreach ($q in $script:okStrony) { $nav += '<RadioButton x:Name="N' + $q[0] + '" Tag="' + $q[0] + '" GroupName="okNav" Style="{StaticResource OkNav}"><StackPanel Orientation="Horizontal"><TextBlock Text="' + $q[1] + '" FontFamily="' + $fi + '" FontSize="15" Margin="0,1,13,0" VerticalAlignment="Center"/><TextBlock Text="' + $(if ($q[0] -eq 'Start' -and (Test-JezykEn)) { 'Home' } else { Ok-E $q[0] }) + '"/></StackPanel></RadioButton>' }
    $x = @"
<Border $script:okXmlns Background="#1B1C21" CornerRadius="8" Width="1252" Height="806" TextElement.FontFamily="$ft">
  <Border.Resources>
    <Style TargetType="TextBlock"><Setter Property="FontFamily" Value="$ft"/></Style>
    <Style x:Key="OkBtn" TargetType="Button"><Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="13.5"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Focusable" Value="False"/><Setter Property="Background" Value="#12FFFFFF"/><Setter Property="BorderBrush" Value="#24FFFFFF"/><Setter Property="Padding" Value="16,8"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" CornerRadius="6" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.86"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.7"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.4"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="OkGlowny" TargetType="Button" BasedOn="{StaticResource OkBtn}"><Setter Property="Foreground" Value="#FF14161A"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="BorderBrush" Value="#60A5A0FF"/><Setter Property="Background"><Setter.Value><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#F4F5F7" Offset="0"/><GradientStop Color="#C9CCD2" Offset="1"/></LinearGradientBrush></Setter.Value></Setter></Style>
    <Style x:Key="OkPozycja" TargetType="Button" BasedOn="{StaticResource OkBtn}"><Setter Property="Background" Value="#00FFFFFF"/><Setter Property="BorderBrush" Value="#00FFFFFF"/><Setter Property="Padding" Value="11,8"/><Setter Property="Margin" Value="0,0,0,2"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" CornerRadius="6" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Stretch" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#14FFFFFF"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="OkNav" TargetType="RadioButton"><Setter Property="Foreground" Value="#D0FFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="14.5"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Focusable" Value="False"/><Setter Property="Margin" Value="0,0,0,4"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton"><Grid><Border x:Name="B" CornerRadius="6" Background="#00FFFFFF" Padding="14,10"><ContentPresenter/></Border><Border x:Name="P" Width="3" Height="17" CornerRadius="1.5" HorizontalAlignment="Left" Background="#D9DCE1" Visibility="Collapsed"/></Grid>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#0FFFFFFF"/></Trigger><Trigger Property="IsChecked" Value="True"><Setter TargetName="B" Property="Background" Value="#16FFFFFF"/><Setter TargetName="P" Property="Visibility" Value="Visible"/><Setter Property="Foreground" Value="#FFFFFFFF"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="OkPole" TargetType="CheckBox"><Setter Property="Foreground" Value="#E8FFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="13.5"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox"><Grid Background="Transparent" Height="32"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><ContentPresenter VerticalAlignment="Center" Margin="0,0,14,0"/><Border x:Name="T" Grid.Column="1" Width="40" Height="20" CornerRadius="10" BorderThickness="1" BorderBrush="#8BFFFFFF" Background="#19000000" VerticalAlignment="Center"><Ellipse x:Name="K" Width="12" Height="12" Fill="#C5FFFFFF" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="3,0,0,0"/></Border></Grid>
        <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="T" Property="Background" Value="#D9DCE1"/><Setter TargetName="T" Property="BorderBrush" Value="#D9DCE1"/><Setter TargetName="K" Property="Fill" Value="#FF14161A"/><Setter TargetName="K" Property="HorizontalAlignment" Value="Right"/><Setter TargetName="K" Property="Margin" Value="0,0,3,0"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="ScrollBar"><Setter Property="Width" Value="10"/><Setter Property="MinWidth" Value="10"/><Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Track x:Name="PART_Track" IsDirectionReversed="True"><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="Transparent"><Border Width="3" CornerRadius="1.5" Background="#60FFFFFF"/></Border></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></ControlTemplate></Setter.Value></Setter></Style>
  </Border.Resources>
  <Grid x:Name="Siatka">
    <Grid.ColumnDefinitions><ColumnDefinition Width="214"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Border Background="#08FFFFFF" BorderBrush="#12FFFFFF" BorderThickness="0,0,1,0" CornerRadius="8,0,0,8"/>
    <DockPanel Margin="14,18,14,16">
      <StackPanel x:Name="Marka" DockPanel.Dock="Top" Orientation="Horizontal" Background="Transparent" Margin="6,2,0,24"><Image x:Name="Logo" Width="24" Height="24" RenderOptions.BitmapScalingMode="HighQuality"/><ContentControl x:Name="Znak" Margin="11,0,0,0" VerticalAlignment="Center" Focusable="False"/></StackPanel>
      <StackPanel DockPanel.Dock="Bottom"><Button x:Name="Graj" Content="$(Ok-E 'Graj')" Style="{StaticResource OkGlowny}" FontSize="15.5" Height="46"/><TextBlock x:Name="Wersja" FontSize="12" Foreground="#6FFFFFFF" HorizontalAlignment="Center" Margin="0,10,0,0"/></StackPanel>
      <StackPanel>$nav</StackPanel>
    </DockPanel>
    <Grid Grid.Column="1">
      <Border x:Name="Uchwyt" Height="34" VerticalAlignment="Top" Background="#01FFFFFF"/>
      <ScrollViewer x:Name="Przewijak" VerticalScrollBarVisibility="Auto" Margin="0,34,0,0"><ContentControl x:Name="Tresc" Margin="28,0,28,22" Focusable="False"/></ScrollViewer>
      <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,8,10,0"><Button x:Name="Min" Style="{StaticResource OkPozycja}" Width="38" Height="28" Padding="0" ToolTip="$(Ok-E 'Zminimalizuj')"><TextBlock Text="&#xE921;" FontFamily="$fi" FontSize="10" HorizontalAlignment="Center"/></Button><Button x:Name="X" Style="{StaticResource OkPozycja}" Width="38" Height="28" Padding="0" ToolTip="$(Ok-E 'Zamknij (Esc)')"><TextBlock Text="&#xE8BB;" FontFamily="$fi" FontSize="10" HorizontalAlignment="Center"/></Button></StackPanel>
    </Grid>
  </Grid>
</Border>
"@
    $r = Ok-Parsuj $x
    try { $r.FindName('Logo').Source = Get-PanelIkona 48 } catch {}; try { $r.FindName('Znak').Content = New-PanelZnak 10 } catch {}
    try { $r.FindName('Wersja').Text = 'COD Godmode ' + (Get-WersjaZainstalowana) } catch {}
    try { [void](Set-PanelChroma $r.FindName('Siatka') 'ok' 8 -Ruch:(Test-ChromaRuch)) } catch {}
    return $r
}
function Get-OkSygnatura {   # od czego zależą strony – bez zmian w plikach strona wraca od razu, bez liczenia od nowa
    $s = @($histSesjiPath, $meczeHistPath, $histTestPath, $histWersjiPath, $diagHistPath, $apPath, (Join-Path $PSScriptRoot 'COD_wzorzec.json'), (Join-Path $PSScriptRoot 'tryb_gry_ustawienia.json'), $cfgGryPath) | ForEach-Object { if ($_ -and [IO.File]::Exists($_)) { [IO.File]::GetLastWriteTimeUtc($_).Ticks } else { 0 } }
    return (($s -join '|') + '|' + $(if ($script:got) { $script:got.czas }) + '|' + [bool]($script:sesja -or $script:graDziala) + '|' + $script:okno.plik)
}
function Get-OkStrona([string]$N) {
    if ($N -eq 'Ustawienia') { return (New-OkUstawienia) }
    if (-not $script:okno.pam) { $script:okno.pam = @{} }
    $p = $script:okno.pam[$N]; if ($p -and $p.syg -eq (Get-OkSygnatura)) { return $p.el }
    if (-not $script:meczePam) { $script:meczePam = @{ kl = ''; d = $null } }
    $el = switch ($N) { 'Autopilot' { New-OkAutopilot } 'Raport' { New-OkRaport } 'Diagnoza' { New-OkDiagnoza } default { New-OkStart } }
    $script:okno.pam[$N] = @{ syg = (Get-OkSygnatura); el = $el }; return $el
}
function Show-OkStrona([string]$N) {
    if (-not $script:okno) { return }
    $script:okno.strona = $N; $tr = $script:okno.rama.FindName('Tresc'); $el = $null
    try { $el = Get-OkStrona $N }
    catch { LogZ ("Okno ($N): " + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber); $el = Ok-Parsuj ("<StackPanel $script:okXmlns>" + (Ok-Tytul $N '') + (Ok-Karta (Ok-T 'Nie udało się wczytać tej strony – szczegóły w dzienniku Zasobnik_COD.log.' 14)) + '</StackPanel>') }
    $ust = ($N -eq 'Ustawienia'); $tr.Margin = $(if ($ust) { '6,0,6,10' } else { '28,0,28,22' }); $tr.Content = $el
    $pr = $script:okno.rama.FindName('Przewijak'); $pr.VerticalScrollBarVisibility = $(if ($ust) { 'Disabled' } else { 'Auto' }); $pr.ScrollToTop()
    $rb = $script:okno.rama.FindName('N' + $N); if ($rb -and -not $rb.IsChecked) { $script:okno.cicho = $true; $rb.IsChecked = $true; $script:okno.cicho = $false }
}
function Hide-Okno { if ($script:okno -and $script:okno.win) { try { $script:okno.win.Close() } catch {} } }
function Show-Okno([string]$Strona = 'Start') {
    Initialize-OchronaOkien
    if ($script:okno) {
        $w = $script:okno.win; if ($w.WindowState -eq 'Minimized') { $w.WindowState = 'Normal' }
        Show-OkStrona $Strona; if (-not $script:okTest) { [void]$w.Activate() }; return
    }
    $win0 = New-Object System.Windows.Window; $win0.Title = 'COD Godmode'; $win0.SizeToContent = 'WidthAndHeight'; $win0.ResizeMode = 'CanMinimize'; $win0.WindowStyle = 'None'; $win0.AllowsTransparency = $false
    $win0.WindowStartupLocation = 'CenterScreen'; $win0.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFrom('#1B1C21')
    $script:okno = @{ win = $win0; rama = $null; strona = ''; plik = ''; cicho = $false; ruch = @{ w = $null; start = $false } }
    try {
        $r = New-OkRama; $script:okno.rama = $r; $win0.Content = $r
        $wa = [System.Windows.SystemParameters]::WorkArea; $skO = [Math]::Min(1.0, [Math]::Min(($wa.Width - 24) / 1252.0, ($wa.Height - 24) / 806.0)); if ($skO -lt 1 -and $skO -gt 0.3) { $r.LayoutTransform = New-Object System.Windows.Media.ScaleTransform($skO, $skO) }   # v1.1: mały ekran – całe okno pomniejszone zamiast ucięte
        try { $wi = Get-PanelIkona 64; if ($wi) { $win0.Icon = $wi } } catch {}
        foreach ($q in $script:okStrony) { $r.FindName('N' + $q[0]).add_Checked({ param($s1, $e1) if ($script:okno -and -not $script:okno.cicho) { Show-OkStrona ([string]$s1.Tag) } }) }
        foreach ($n in 'Marka', 'Uchwyt') { $r.FindName($n).add_MouseLeftButtonDown({ param($s1, $e1) try { if ($e1.ClickCount -eq 1) { $script:okno.win.DragMove() } } catch {} }) }
        $r.FindName('X').add_Click({ Hide-Okno }); $r.FindName('Min').add_Click({ $script:okno.win.WindowState = 'Minimized' })
        $r.FindName('Graj').add_Click({ Hide-Okno; Set-Akcja 'graj' })
        $win0.add_KeyDown({ param($s1, $e1) if ($e1.Key -eq 'Escape') { if ($script:okno.strona -eq 'Ustawienia' -and $script:ui -and $script:ui.FindName('Szukaj').Text) { $script:ui.FindName('Szukaj').Text = '' } else { Hide-Okno }; $e1.Handled = $true } })
        $win0.add_Closed({
            Close-OkUstawienia; try { $script:okno.win.Content = $null } catch {}; $script:okno = $null; $script:meczePam = $null
            try { [System.Runtime.GCSettings]::LargeObjectHeapCompactionMode = 'CompactOnce' } catch {}
            try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal' } catch {}; try { Clear-Pamiec } catch {}
            if ($script:akcjaPoUst) { $x1 = $script:akcjaPoUst; $script:akcjaPoUst = $null; Set-Akcja $x1 }
        })
        $win0.add_SourceInitialized({
            $hw = (New-Object System.Windows.Interop.WindowInteropHelper($script:okno.win)).Handle
            try { if (Initialize-PanelChroma) { $script:okno.ruch.w = New-Object CodGm.Wejscie($hw) } } catch {}
            try { [ZasobnikNat]::CiemnyPasek($hw) } catch {}
            try {
                if (Initialize-PanelDwm) {
                    $zr = [System.Windows.Interop.HwndSource]::FromHwnd($hw); $zr.CompositionTarget.BackgroundColor = [System.Windows.Media.Colors]::Transparent; $c = [System.Windows.Media.ColorConverter]::ConvertFromString([string]$script:PanelTlo.kolor)
                    if ([PanelDwm]::Szklo($hw, [BitConverter]::ToInt32([byte[]]@($c.R, $c.G, $c.B, [byte]225), 0)) -ne 0) { $script:okno.win.Background = [System.Windows.Media.Brushes]::Transparent; $script:okno.rama.Background = [System.Windows.Media.Brushes]::Transparent }
                    else { $zr.CompositionTarget.BackgroundColor = [System.Windows.Media.Color]::FromRgb(27, 28, 33) }
                }
            } catch {}
        })
        $win0.add_ContentRendered({ $q = $script:okno.ruch; if ($q.w -and -not $q.start) { $q.start = $true; $q.w.Animuj(1, 0, 1, $null) } })
        $tO = New-Object System.Windows.Threading.DispatcherTimer; $tO.Interval = [TimeSpan]::FromMilliseconds(700); $tO.add_Tick({ param($s1, $e1) $s1.Stop(); if ($script:okno) { $q = $script:okno.ruch; if ($q.w -and -not $q.start) { $q.start = $true; $q.w.Animuj(1, 0, 1, $null) } } }); $tO.Start()   # zapasowo, gdy okno nie zgłosi narysowania
        $tP = New-Object System.Windows.Threading.DispatcherTimer([System.Windows.Threading.DispatcherPriority]::ApplicationIdle); $tP.Interval = [TimeSpan]::FromMilliseconds(350)   # pozostałe strony gotowe zawczasu, po jednej
        $tP.add_Tick({ param($s1, $e1) try { $br = @('Autopilot', 'Raport', 'Diagnoza', 'Start' | Where-Object { $script:okno -and -not ($script:okno.pam -and $script:okno.pam[$_]) }); if (-not $br.Count) { $s1.Stop(); if (-not $script:ui -and -not $script:naprawProc) { [void](New-OkUstawienia) }; return }; [void](Get-OkStrona $br[0]) } catch { $s1.Stop() } }); $tP.Start()
        Show-OkStrona $Strona
        try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'Normal' } catch {}
        try { Add-Type -AssemblyName WindowsFormsIntegration; [System.Windows.Forms.Integration.ElementHost]::EnableModelessKeyboardInterop($win0) } catch {}   # klawiatura w oknie WPF przy pętli WinForms
        if ($script:okTest) { $win0.WindowStartupLocation = 'Manual'; $win0.Left = -6000; $win0.Top = 0; $win0.ShowActivated = $false; $win0.ShowInTaskbar = $false }   # testy: poza ekranem
        $win0.Show(); if (-not $script:okTest) { [void]$win0.Activate() }
    } catch { LogZ ('Okno: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber); $script:okno = $null; try { $win0.Close() } catch {}; Show-Balon 'COD Godmode' 'Nie udało się otworzyć okna – szczegóły w Zasobnik_COD.log' 'warn' }
}
function Save-OkPodglad([string]$Strona, [string]$Plik) {   # testy: strona do PNG bez pokazywania okna
    $r = $null
    try {
        $script:okno = @{ win = $null; rama = $null; strona = ''; plik = [string]$script:okPlikTest; cicho = $true; ruch = @{} }; $r = New-OkRama; $script:okno.rama = $r; Show-OkStrona $Strona
        $r.Measure((New-Object System.Windows.Size(1252, 806))); $r.Arrange((New-Object System.Windows.Rect(0, 0, 1252, 806))); $r.UpdateLayout()
        $r.Dispatcher.Invoke([Action] {}, [System.Windows.Threading.DispatcherPriority]::Loaded)
        $b = New-Object System.Windows.Media.Imaging.RenderTargetBitmap(1878, 1209, 144.0, 144.0, [System.Windows.Media.PixelFormats]::Pbgra32); $b.Render($r)
        $en = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $en.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($b)); $fs = [IO.File]::Create($Plik); try { $en.Save($fs) } finally { $fs.Dispose() }
        $pr = $r.FindName('Przewijak'); return ([int]$pr.ExtentHeight - [int]$pr.ViewportHeight)
    } finally { Close-OkUstawienia; $script:okno = $null; $script:meczePam = $null }
}
