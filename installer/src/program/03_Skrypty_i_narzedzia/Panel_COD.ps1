# Panel_COD.ps1 – nakładka trybu gry w stylu „Esport” (v7): nagłówek z ikoną gry i statusem, duża wartość główna,
# kafle z mini-wykresami, pole Doradcy, pasek czasu albo przyciski (panel interaktywny z zasobnika).
# Wymaga Hud_COD.ps1 (HudNative, Get-HudIcon). Okno bez fokusu – nigdy nie zabiera gry; pokazywane tylko poza grą.
# Autor: claude-opus-5-5, 7.11.2026 (v7), 7.11.2026 (v9: styl natywny Windows 11 – akryl DWM, akcent systemu)
# v11 (29.11.2026, COD Godmode): twarde spacje – „1% low 121”, „4,8 GHz”, „▲” nie łamią się w pół; opis pod wartością główną w kolorze stanu
#      (heroOpisStan: ok / warn / crit – werdykt sesji).
# v12 (29.11.2026): marka COD Godmode – w nagłówku ikona złotego pocisku i nazwa „COD Godmode” (gra w podtytule), akcent złoty
#      (przyciski, pasek, wykresy) zamiast koloru akcentu Windows.
# v13 (29.11.2026, 1.8.1): nazwy procesów gry z jednej listy trybu gry ($codNames).
# v16 (29.11.2026, 1.10.0): progi w przebiegach (przerywana linia progu, odcinki poza progiem w kolorze ostrzeżenia, dymek:
#      min / maks. / ile czasu poza progiem); uwagi z przyciskiem naprawy (model .uwagi); pasek meczów (model .meczePasek – kolor =
#      czas na 240 Hz, kształt = lekki / ciężki, najlepszy ▲ i najsłabszy ▼, klik → raport na tym meczu); przyciski z potwierdzeniem
#      (.potw) i opisem (.opis), dwa rzędy przy długich etykietach. Podgląd po najechaniu znika od razu po zjechaniu z ikony.
#      Kliknięcie poza panelem (Gotowość, na żywo, koniec) zamyka go.
# v32 (28.12.2026, 2.0.0): karta Autopilota z paskiem postępu; pasek meczów bez podziału na lekkie i ciężkie.
# v31 (27.12.2026, 1.34.3): wykres w kaflu w normie ma jeden kolor – odcinki poza progiem wyróżnione tylko przy uwadze.
# v30 (25.12.2026, 1.34.2): krzyżyk przy uwadze (model .uwagi: zamknij).
# v29 (23.12.2026, 1.33.1): pasek rajdów – przygaszone zmiany instancji (DMZ).
# v28 (22.12.2026, 1.31.2): panel wjeżdża zza prawej krawędzi i wyjeżdża w całości jak kalendarz Windows, wolniej i łagodniej (420 / 320 ms)
# v27 (22.12.2026, 1.31.1): barwy biegną wokół ramki (osobny wątek, bez rozmycia co klatkę), okno pojawia się i znika w całości w rytmie
#      odświeżania ekranu, kafle przebudowywane tylko po zmianie danych, akcja przycisku po zniknięciu panelu
# v26 (22.12.2026, 1.31.0): platyna zamiast złota, obwódka chroma pokazująca stan i chroma na „Graj” (siła i ruch z Ustawień), ikona
#      z paska zegara w panelach, kafel z problemem: krawędź w kolorze stanu i kliknięcie = naprawa; w podglądzie kolor tylko przy uwadze.
# v25 (19.12.2026, 1.29.0): mini wykres ostatnich sesji pod tekstem po prawej (model .sesjeWykres: wysokość = czas na limicie klatek,
#      kolor = przycięcia w walce, ostatnia sesja jaśniej; podpowiedź po najechaniu).
# v24 (09.12.2026, 1.23.0): Hide-CodPodglad bez cichego błędu, gdy typ podglądu nie był jeszcze wczytany.
# v23 (08.12.2026, 1.22.0): podgląd po najechaniu chowany prawym kliknięciem i zablokowany, dopóki menu ikony jest otwarte (+1,5 s po
#      zamknięciu) – wcześniej ruch myszy nad ikoną pokazywał go znowu nad menu.
# v22 (08.12.2026, 1.21.3): przycisk w wierszu uwagi z potwierdzeniem (.potw – pierwsze kliknięcie pyta, drugie w ciągu 4 s wykonuje),
#      np. „Zapisz jako wzorzec” w Gotowości do gry.
# v21 (05.12.2026, 1.20.0): karta wyniku (model .karta) – w obrazku bez paska czasu, sam podpis ze stroną projektu.
# v20 (04.12.2026, 1.19.0): podgląd karty AMD / Intel – odczyt z aktywnego źródła (Read-GpuSurowy: NVML albo Windows), pamięć karty
#      z Get-VramKarty; bez modułu Statystyki v33 – NVML jak dotąd.
# v19 (02.12.2026, 1.16.0): język PL / EN – Convert-TrDrzewo po zbudowaniu i każdym odświeżeniu karty oraz podglądu (Jezyk_COD.ps1);
#      etykieta celu klatek z limitu gry (Get-PanelCel) zamiast stałego „240 Hz”.
# v18 (01.12.2026, 1.13.0): tagi sesji w panelu końcowym (model .tagi – przełączane jednym kliknięciem).
# v17 (01.12.2026, 1.11.0): bardziej przezroczyste szkło (przezroczystość w % z Ustawień, domyślnie 75%), lżejsze kafle;
#      sekcje podglądu po najechaniu do wyboru (Ustawienia → Dodatki), bez pingu, gdy sieć ukryta; szkło także w oknie Ustawień.
# v15 (29.11.2026, 1.9.1): podgląd po najechaniu znika zawsze – blokada ponownego wejścia (ruch myszy w trakcie budowy okienka tworzył
#      kolejne okienka, poprzednie zostawały na ekranie), lista wszystkich okienek podglądu zamykana razem, odczyt GPU bez kompilacji.
# v14 (29.11.2026, 1.9.0): tło paneli delikatnie oszronione (szkło: rozmyta tapeta + lekki ciemny ton; tryb i krycie z Ustawień),
#      Close-CodPanel – drugie kliknięcie ikony zamyka otwarty panel; podgląd parametrów po najechaniu na ikonę przy zegarze
#      (jak w Legion Toolkit): Register-CodPodglad / Show-CodPodglad – okienko bez fokusu, odświeżane co 1 s, znika, gdy kursor
#      zejdzie z ikony i okienka; dane: GPU (NVML), CPU, RAM, VRAM, ping w tle (CodGm.Podglad, Podglad_v1.dll).

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml

$script:PanelKolory = @{ ok = '#2EE66B'; off = '#9AA0A6'; warn = '#FFC400'; crit = '#FF3B30'; info = '#4FC3F7' }
$script:PanelAkcent = '#D9DCE1'

# v11: twarde spacje tam, gdzie zawijanie rozdziela liczbę od jednostki albo strzałkę trendu od wyniku
function Format-PanelTekst([string]$t) {
    if (-not $t) { return $t }
    $nb = [string][char]0x00A0
    $t = [regex]::Replace($t, '(\d) (?=(ms|MS|GHz|GHZ|MHz|°C|W|fps|FPS|h|min|GB|Hz|HZ|s)(\b|$))', ('$1' + $nb))
    $t = [regex]::Replace($t, '(?i)\b(1%|0,1%) low ', ('$1' + $nb + 'low' + $nb))
    $t = [regex]::Replace($t, '(?i)(przyc\.|rdzeń|oczek\.|śr\.|maks\.|poprz\.|wahania|utrata|przeszkody|vs|kompilacja|build) ', ('$1' + $nb))
    $t = [regex]::Replace($t, ' ([▲▼])', ($nb + '$1'))
    $t = [regex]::Replace($t, '(\d%?) =(?=\s|$)', ('$1' + $nb + '='))
    return $t
}
function ConvertTo-PanelBrush([string]$hex, [int]$alfa = 255) {
    $c = [System.Windows.Media.ColorConverter]::ConvertFromString($hex)
    $c.A = [byte]$alfa
    $b = New-Object System.Windows.Media.SolidColorBrush($c); $b.Freeze(); return $b
}

# Mini-wykres: Canvas o stałym rozmiarze, punkty skalowane do min–maks serii (null = przerwa w linii)
# v16: $Prog = @{ v = wartość; kier = 'gora' (poza progiem powyżej) | 'dol' (poniżej) } – przerywana linia progu (skala obejmuje próg),
# odcinki poza progiem w kolorze $KolorPoza, dymek: min / maks. / próg / ile czasu poza progiem
function New-PanelSpark([object[]]$Dane, [string]$Kolor, [double]$W = 96, [double]$H = 20, $Prog = $null, [string]$KolorPoza = '', [string]$Jedn = '') {
    $cv = New-Object System.Windows.Controls.Canvas
    $cv.Width = $W; $cv.Height = $H; $cv.HorizontalAlignment = 'Left'; $cv.Margin = '0,6,0,0'; $cv.ClipToBounds = $true
    $v = @($Dane | Where-Object { $null -ne $_ })
    if ($v.Count -lt 2) { return $cv }
    $min = ($v | Measure-Object -Minimum).Minimum; $max = ($v | Measure-Object -Maximum).Maximum
    $vMin = $min; $vMax = $max
    $pv = $null; $gora = $true
    if ($Prog -and $null -ne $Prog.v) { $pv = [double]$Prog.v; $gora = ([string]$Prog.kier -ne 'dol'); if ($pv -lt $min) { $min = $pv }; if ($pv -gt $max) { $max = $pv } }
    if ($max - $min -lt 1) { $max = $min + 1 }
    $n = $Dane.Count; $pts = New-Object System.Windows.Media.PointCollection
    $odc = New-Object System.Collections.Generic.List[object]
    $xs = New-Object 'double[]' $n; $ys = New-Object 'double[]' $n
    for ($i = 0; $i -lt $n; $i++) {
        $x = if ($n -gt 1) { $W * $i / ($n - 1) } else { 0 }
        if ($null -eq $Dane[$i]) { if ($pts.Count) { $odc.Add($pts); $pts = New-Object System.Windows.Media.PointCollection }; continue }
        $y = 1.5 + ($H - 3) * (1 - (($Dane[$i] - $min) / ($max - $min)))
        $xs[$i] = $x; $ys[$i] = $y
        $pts.Add((New-Object System.Windows.Point($x, $y)))
    }
    if ($pts.Count) { $odc.Add($pts) }
    if ($null -ne $pv) {   # v16: linia progu pod przebiegiem
        $yP = 1.5 + ($H - 3) * (1 - (($pv - $min) / ($max - $min)))
        $ln = New-Object System.Windows.Shapes.Line; $ln.X1 = 0; $ln.X2 = $W; $ln.Y1 = $yP; $ln.Y2 = $yP
        $ln.Stroke = ConvertTo-PanelBrush '#FFFFFF' 90; $ln.StrokeThickness = 1; $ln.StrokeDashArray = [System.Windows.Media.DoubleCollection]::Parse('2 2')
        [void]$cv.Children.Add($ln)
    }
    foreach ($p in $odc) {
        $pl = New-Object System.Windows.Shapes.Polyline
        $pl.Points = $p; $pl.Stroke = (ConvertTo-PanelBrush $Kolor); $pl.StrokeThickness = 1.4
        $pl.StrokeLineJoin = 'Round'; $pl.StrokeStartLineCap = 'Round'; $pl.StrokeEndLineCap = 'Round'
        [void]$cv.Children.Add($pl)
    }
    $tt = 'min {0} · maks. {1}{2}' -f [int][Math]::Round([double]$vMin), [int][Math]::Round([double]$vMax), $(if ($Jedn) { ' ' + $Jedn } else { '' })
    if ($null -ne $pv) {
        $poza = { param($q) if ($gora) { [double]$q -gt $pv } else { [double]$q -lt $pv } }
        if ($KolorPoza) {   # odcinki poza progiem
            for ($i = 0; $i -lt $n - 1; $i++) {
                if ($null -eq $Dane[$i] -or $null -eq $Dane[$i + 1]) { continue }
                if (-not ((& $poza $Dane[$i]) -or (& $poza $Dane[$i + 1]))) { continue }
                $lo = New-Object System.Windows.Shapes.Line; $lo.X1 = $xs[$i]; $lo.Y1 = $ys[$i]; $lo.X2 = $xs[$i + 1]; $lo.Y2 = $ys[$i + 1]
                $lo.Stroke = ConvertTo-PanelBrush $KolorPoza; $lo.StrokeThickness = 1.6; $lo.StrokeStartLineCap = 'Round'; $lo.StrokeEndLineCap = 'Round'
                [void]$cv.Children.Add($lo)
            }
        }
        $nP = @($v | Where-Object { & $poza $_ }).Count
        $tt += ' · próg {0}{1} · poza progiem {2}% czasu' -f [int][Math]::Round($pv), $(if ($Jedn) { ' ' + $Jedn } else { '' }), [int][Math]::Round(100.0 * $nP / $v.Count)
    }
    $cv.ToolTip = $tt; $cv.Background = ConvertTo-PanelBrush '#000000' 1   # tło niewidoczne – dymek działa nad całym wykresem
    return $cv
}

# Kafel: @{ l = etykieta; v = wartość; u = jednostka; s = podpis; st = ok|warn|crit|off|info; spark = @(...); c = kolor wykresu }
function New-PanelKafel($k) {
    $st = if ($k.st) { [string]$k.st } else { 'ok' }
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = 11; $b.Margin = '4'; $b.Padding = '10,9,10,8'
    $b.Background = ConvertTo-PanelBrush '#FFFFFF' 9; $b.BorderBrush = ConvertTo-PanelBrush '#FFFFFF' 13; $b.BorderThickness = 1
    $sp = New-Object System.Windows.Controls.StackPanel
    $r1 = New-Object System.Windows.Controls.StackPanel; $r1.Orientation = 'Horizontal'
    $dot = New-Object System.Windows.Shapes.Ellipse; $dot.Width = 6; $dot.Height = 6; $dot.Margin = '0,0,6,0'; $dot.VerticalAlignment = 'Center'
    $dot.Fill = ConvertTo-PanelBrush $script:PanelKolory[$st]
    $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Text = [string]$k.l; $t1.FontFamily = 'Segoe UI'; $t1.FontSize = 10.5
    $t1.Foreground = ConvertTo-PanelBrush '#8D939D'; $t1.TextTrimming = 'CharacterEllipsis'
    [void]$r1.Children.Add($dot); [void]$r1.Children.Add($t1)
    $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Margin = '0,4,0,0'; $t2.TextTrimming = 'CharacterEllipsis'
    $kolorWart = switch ($st) { 'warn' { $script:PanelKolory.warn } 'crit' { $script:PanelKolory.crit } default { '#EEF0F3' } }
    $run = New-Object System.Windows.Documents.Run([string]$k.v)
    $run.FontFamily = 'Bahnschrift'; $run.FontWeight = 'SemiBold'; $run.FontSize = 23; $run.Foreground = ConvertTo-PanelBrush $kolorWart
    [void]$t2.Inlines.Add($run)
    if ($k.u) {
        $ru = New-Object System.Windows.Documents.Run(' ' + [string]$k.u)
        $ru.FontFamily = 'Segoe UI'; $ru.FontSize = 12; $ru.Foreground = ConvertTo-PanelBrush '#8D939D'
        [void]$t2.Inlines.Add($ru)
    }
    $t3 = New-Object System.Windows.Controls.TextBlock; $t3.Text = (Format-PanelTekst ([string]$k.s)); $t3.FontFamily = 'Segoe UI'; $t3.FontSize = 10.5
    $t3.Foreground = ConvertTo-PanelBrush '#8D939D'; $t3.TextWrapping = 'Wrap'; $t3.MaxHeight = 30; $t3.Margin = '0,1,0,0'
    [void]$sp.Children.Add($r1); [void]$sp.Children.Add($t2); [void]$sp.Children.Add($t3)
    if ($k.spark) { [void]$sp.Children.Add((New-PanelSpark @($k.spark) $(if ($k.c) { [string]$k.c } else { $script:PanelAkcent }) 96 20 $k.prog $(if (@('warn', 'crit') -contains $st) { $script:PanelKolory.warn } else { '' }) ([string]$k.u))) }   # v16: próg; v31
    $b.Child = $sp
    return $b
}

# =====================================================================================================
# v9: styl „natywny” Windows 11 – akryl DWM (jak menu i powiadomienia systemu), zaokrąglone rogi i cień systemu,
# czcionka Segoe UI Variable, kolor akcentu z ustawień Windows. Styl „esport” (v7) zostaje jako zapasowy.
# =====================================================================================================
$script:PanelStyl = 'esport'
try { if ([Environment]::OSVersion.Version.Build -ge 22621) { $script:PanelStyl = 'natywny' } } catch {}   # akryl DWM: Windows 11 22H2+

# Kolor akcentu Windows (Ustawienia → Personalizacja → Kolory): paleta 8 odcieni RGBA, w trybie ciemnym używany „jasny 2”
function Get-PanelAkcentSystemu {
    try {
        $p = [byte[]](Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent' -ErrorAction Stop).AccentPalette
        if ($p.Count -ge 16) {
            $h = { param($i) '#{0:X2}{1:X2}{2:X2}' -f $p[$i * 4], $p[$i * 4 + 1], $p[$i * 4 + 2] }
            return @{ jasny3 = (& $h 0); jasny2 = (& $h 1); jasny1 = (& $h 2); baza = (& $h 3) }
        }
    } catch {}
    return @{ jasny3 = '#99EBFF'; jasny2 = '#60CDFF'; jasny1 = '#4CC2FF'; baza = '#0078D4' }   # domyślny niebieski Windows 11
}
$script:PanelAkcentSys = Get-PanelAkcentSystemu
# v12: własny akcent COD Godmode (v26: platyna) zamiast koloru akcentu Windows; $false = akcent Windows jak w v9–v11
$script:PanelAkcentZloty = $true
if ($script:PanelAkcentZloty) { $script:PanelAkcentSys = @{ jasny3 = '#F4F5F7'; jasny2 = '#D9DCE1'; jasny1 = '#B4B9C1'; baza = '#6E737C' } }
# v12: ikona w nagłówku – złoty pocisk COD Godmode (ikony\godmode_64.png); zapas: ikona gry
function Get-PanelIkona([int]$Rozmiar = 32, [string]$Stan = '') {
    if ($Stan) {   # v26: ta sama ikona co przy zegarze, kropka = stan
        try {
            $pi = Join-Path $PSScriptRoot ('ikony\godmode_' + $(switch ($Stan) { 'warn' { 'uwaga' } 'crit' { 'brak' } 'gra' { 'sesja' } default { 'spoczynek' } }) + '.ico')
            if (Test-Path $pi) {
                $fs = [IO.File]::OpenRead($pi); try { $de = New-Object System.Windows.Media.Imaging.IconBitmapDecoder($fs, 'PreservePixelFormat', 'OnLoad'); $fr = @($de.Frames | Where-Object { $_.PixelWidth -ge $Rozmiar } | Sort-Object PixelWidth)[0]; if ($fr) { $fr.Freeze(); return $fr } } finally { $fs.Dispose() }
            }
        } catch {}
    }
    try {
        $p = Join-Path $PSScriptRoot 'ikony\godmode_64.png'
        if (Test-Path $p) {
            $b = New-Object System.Windows.Media.Imaging.BitmapImage; $b.BeginInit(); $b.UriSource = New-Object Uri $p; $b.CacheOption = 'OnLoad'; $b.DecodePixelWidth = [Math]::Max(32, $Rozmiar); $b.EndInit(); $b.Freeze()
            return $b
        }
    } catch {}
    try { $ce = 'C:\Program Files (x86)\Steam\steamapps\common\Call of Duty HQ\cod.exe'; try { $x = Get-CodExe; if ($x) { $ce = $x } } catch {}; return (Get-HudIcon $ce $Rozmiar) } catch { return $null }   # v19: gra w dowolnej bibliotece Steam
}
# Kolory stanów z motywu ciemnego Windows 11 (InfoBar / ikony stanu)
$script:PanelNatKolory = @{ ok = '#6CCB5F'; warn = '#FCE100'; crit = '#FF99A4'; off = '#9D9D9D'; info = '#60CDFF' }   # v12: informacja niebieska (złoto = akcent marki)
# =====================================================================================================
# v26 (1.31.0): platyna i delikatna chroma – obwódka paneli pokazuje stan (gotowe: chroma, uwaga: bursztyn, błąd: czerwień)
# =====================================================================================================
$script:PanelChroma = @{ sila = 60; ruch = $true }
try { if (Get-Command Get-UstawieniaTrybu -ErrorAction SilentlyContinue) { $uCh = Get-UstawieniaTrybu; if ($null -ne $uCh.chromaSila) { $script:PanelChroma.sila = [int]$uCh.chromaSila }; if ($null -ne $uCh.chromaRuch) { $script:PanelChroma.ruch = [bool]$uCh.chromaRuch } } } catch {}
function Test-ChromaRuch {   # ruch tylko przy otwartym panelu i bez gry – żadnego obciążenia karty w meczu
    if ($script:PanelBezRuchu -or -not $script:PanelChroma.ruch -or [int]$script:PanelChroma.sila -le 0) { return $false }
    try { if (Get-Process -Name $(if ($codProcNames) { $codProcNames } else { @('cod', 'sp26-cod') }) -ErrorAction SilentlyContinue) { return $false } } catch {}
    return $true
}
# v27 (1.31.1): barwy biegnące wokół ramki i płynne pojawianie się okna – kod C# we własnych wątkach (raz do DLL, Add-TypeCache)
$script:chromaSrc = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
namespace CodGm {
// Pierścień chroma: barwy biegną wokół ramki. Ruch liczy osobny wątek, więc odświeżanie panelu go nie zatrzymuje.
public class Pierscien : FrameworkElement {
    public double Rog = 8; public double Alfa = 0.6; public bool Ruch; public bool Zewnatrz; public double Okres = 8; public string Barwy = "";
    static Dispatcher watek; static readonly object blokada = new object(); static readonly Stopwatch zegar = Stopwatch.StartNew();
    static readonly Dictionary<string, BitmapSource> mapy = new Dictionary<string, BitmapSource>();
    HostVisual gosc; VisualTarget cel; DrawingVisual rys; Size rozm;
    public static int Aktywne;
    public Pierscien() { IsHitTestVisible = false; PresentationSource.AddSourceChangedHandler(this, delegate(object s, SourceChangedEventArgs e) { if (e.NewSource == null) Stop(); else Start(); }); }
    static Dispatcher Watek() {
        lock (blokada) {
            if (watek != null) return watek;
            ManualResetEvent ok = new ManualResetEvent(false);
            Thread t = new Thread(delegate() { watek = Dispatcher.CurrentDispatcher; ok.Set(); Dispatcher.Run(); });
            t.SetApartmentState(ApartmentState.STA); t.IsBackground = true; t.Name = "COD Godmode chroma"; t.Priority = ThreadPriority.AboveNormal; t.Start(); ok.WaitOne();
            return watek;
        }
    }
    static BitmapSource Mapa(string barwy) {
        lock (mapy) {
            BitmapSource m; if (mapy.TryGetValue(barwy, out m)) return m;
            string[] h = barwy.Split(','); int n = h.Length; Color[] c = new Color[n];
            for (int i = 0; i < n; i++) c[i] = (Color)ColorConverter.ConvertFromString(h[i]);
            const int W = 512; byte[] p = new byte[W * W * 4];
            for (int y = 0; y < W; y++) for (int x = 0; x < W; x++) {
                double a = (Math.Atan2(y - W / 2 + 0.5, x - W / 2 + 0.5) / (2 * Math.PI) + 1) % 1 * n; int i = (int)a % n; double f = a - Math.Floor(a); f = f * f * (3 - 2 * f);
                Color k = c[i], l = c[(i + 1) % n]; int o = (y * W + x) * 4;
                p[o] = (byte)(k.B + (l.B - k.B) * f); p[o + 1] = (byte)(k.G + (l.G - k.G) * f); p[o + 2] = (byte)(k.R + (l.R - k.R) * f); p[o + 3] = 255;
            }
            m = BitmapSource.Create(W, W, 96, 96, PixelFormats.Bgra32, null, p, W * 4); m.Freeze(); mapy[barwy] = m; return m;
        }
    }
    static ImageBrush Pedzel(BitmapSource m, Size s, double alfa, RotateTransform ob) {
        double r = Math.Sqrt(s.Width * s.Width + s.Height * s.Height) / 2 + 12;
        ImageBrush b = new ImageBrush(m); b.ViewportUnits = BrushMappingMode.Absolute; b.Viewport = new Rect(s.Width / 2 - r, s.Height / 2 - r, 2 * r, 2 * r);
        b.Stretch = Stretch.Fill; b.TileMode = TileMode.None; b.Opacity = alfa; b.Transform = ob; return b;
    }
    static void Rysuj(DrawingContext dc, BitmapSource m, Size s, double rog, double alfa, bool zewn, RotateTransform ob) {
        int n = zewn ? 7 : 16;
        for (int i = 0; i < n; i++) {   // poświata: cienkie warstwy o malejącej sile zamiast rozmycia liczonego co klatkę
            double f = 1 - i / (double)n, d = zewn ? -(2.0 + i) : 1.9 + i, a = alfa * (zewn ? 0.34 : 0.24) * f * f;
            if (s.Width - 2 * d < 4 || s.Height - 2 * d < 4 || a < 0.003) continue;
            dc.DrawRoundedRectangle(null, new Pen(Pedzel(m, s, a, ob), 1.02), new Rect(d, d, s.Width - 2 * d, s.Height - 2 * d), Math.Max(1, rog - d), Math.Max(1, rog - d));
        }
        double g = zewn ? 1.5 : 1.5, z = zewn ? -0.75 : 0.75;
        dc.DrawRoundedRectangle(null, new Pen(Pedzel(m, s, Math.Min(1, alfa * (zewn ? 1.4 : 1.25)), ob), g), new Rect(z, z, s.Width - 2 * z, s.Height - 2 * z), rog - z, rog - z);
    }
    static double Kat(double okres) { return (zegar.Elapsed.TotalSeconds / okres * 360) % 360; }
    void Start() {
        if (!Ruch || gosc != null) return;
        gosc = new HostVisual(); AddVisualChild(gosc); Interlocked.Increment(ref Aktywne); HostVisual g = gosc; rozm = new Size(0, 0);
        Watek().BeginInvoke(new Action(delegate() { try { VisualTarget v = new VisualTarget(g); rys = new DrawingVisual(); v.RootVisual = rys; cel = v; } catch { } }));
        Przerysuj(RenderSize);
    }
    void Stop() {
        if (gosc == null) return;
        HostVisual g = gosc; gosc = null; Interlocked.Decrement(ref Aktywne);
        Watek().BeginInvoke(new Action(delegate() { try { if (cel != null) { cel.RootVisual = null; cel.Dispose(); } } catch { } cel = null; rys = null; }));
        try { RemoveVisualChild(g); } catch { }
    }
    public void Odswiez() { rozm = new Size(0, 0); InvalidateVisual(); Przerysuj(RenderSize); }   // zmiana siły lub stanu bez przeskoku barw
    void Przerysuj(Size s) {
        if (gosc == null || s.Width < 4 || s.Height < 4 || s == rozm) return;
        rozm = s; BitmapSource m = Mapa(Barwy); double rog = Rog, alfa = Alfa, okres = Okres; bool ze = Zewnatrz;
        Watek().BeginInvoke(new Action(delegate() {
            if (rys == null) return;
            RotateTransform ob = new RotateTransform(0, s.Width / 2, s.Height / 2); double k = Kat(okres);
            DoubleAnimation an = new DoubleAnimation(k, k + 360, new Duration(TimeSpan.FromSeconds(okres))); an.RepeatBehavior = RepeatBehavior.Forever; Timeline.SetDesiredFrameRate(an, 60);
            using (DrawingContext dc = rys.RenderOpen()) Rysuj(dc, m, s, rog, alfa, ze, ob);
            ob.BeginAnimation(RotateTransform.AngleProperty, an);
        }));
    }
    protected override int VisualChildrenCount { get { return gosc != null ? 1 : 0; } }
    protected override Visual GetVisualChild(int i) { return gosc; }
    protected override Size MeasureOverride(Size a) { return new Size(0, 0); }
    protected override Size ArrangeOverride(Size s) { Przerysuj(s); return s; }
    protected override void OnRender(DrawingContext dc) {
        if (gosc != null || RenderSize.Width < 4 || RenderSize.Height < 4) return;   // bez ruchu i w podglądzie PNG – rysunek stały
        Rysuj(dc, Mapa(Barwy), RenderSize, Rog, Alfa, Zewnatrz, new RotateTransform(210, RenderSize.Width / 2, RenderSize.Height / 2));
    }
}
// Wjazd i zjazd całego okna (razem ze szkłem) jak wysuwane panele Windows 11: osobny wątek w rytmie odświeżania ekranu (DwmFlush),
// treść nie jest przerysowywana; do startu okno jest ukryte przez DWM. Przenikania nie ma – WPF zdejmuje styl warstwowy z takich okien.
public class Wejscie {
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr p, int x, int y, int cx, int cy, uint f);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
    [DllImport("user32.dll")] static extern bool IsWindow(IntPtr h);
    [DllImport("dwmapi.dll")] static extern int DwmFlush();
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
    void Ukryj(bool u) { int v = u ? 1 : 0; DwmSetWindowAttribute(h, 13, ref v, 4); }   // DWMWA_CLOAK: okno rysuje się, ale nie widać go na ekranie
    [StructLayout(LayoutKind.Sequential)] struct R { public int L, T, P, D; }
    readonly IntPtr h; volatile int nr; bool widac; int przes, baza; readonly object b = new object();
    public double[] Klatki = new double[0]; public volatile bool Trwa;
    public Wejscie(IntPtr okno) { h = okno; Ukryj(true); }
    void Przesun(int np) {   // poza blokadą: okno odpowiada z własnego wątku
        if (np == przes) return;
        R r; if (GetWindowRect(h, out r)) SetWindowPos(h, IntPtr.Zero, baza + np, r.T, 0, 0, 0x0001 | 0x0004 | 0x0010 | 0x0200 | 0x0400); przes = np;
    }
    // łagodne krzywe: wejście wyhamowuje, wyjście przyspiesza (wolniej niż kalendarz Windows – decyzja Marcina, mniejszy krok na klatkę)
    static double Krzywa(double x, bool otw) { return otw ? 1 - Math.Pow(1 - x, 3) : x * x * x; }
    // cel = 1 pojawia się, 0 znika; droga w pikselach (w prawo); po = w wątku okna
    public void Animuj(double cel, int droga, double ms, Action po) {
        Dispatcher okno = Dispatcher.CurrentDispatcher; int moj; R r0; GetWindowRect(h, out r0);
        lock (b) { moj = ++nr; if (!Trwa) baza = r0.L - przes; Trwa = true; }
        Thread t = new Thread(delegate() {
            List<double> kl = new List<double>(400); bool otw = cel > 0; double ost = 0; int p1 = otw ? 0 : droga;
            if (otw && !widac) { Przesun(droga); DwmFlush(); DwmFlush(); widac = true; Ukryj(false); }
            int p0 = przes; DwmFlush(); Stopwatch sw = Stopwatch.StartNew();
            while (true) {
                double t1 = sw.Elapsed.TotalMilliseconds, x = Math.Min(1, t1 / ms); if (ost > 0) kl.Add(t1 - ost); ost = t1;
                if (moj != nr || !IsWindow(h)) return;
                Przesun((int)Math.Round(p0 + (p1 - p0) * Krzywa(x, otw)));
                if (x >= 1) break;
                if (DwmFlush() != 0) Thread.Sleep(4);
            }
            if (!otw) { widac = false; Ukryj(true); }
            lock (b) { if (moj == nr) Trwa = false; }
            Klatki = kl.ToArray();
            if (po != null) okno.BeginInvoke(po);
        });
        t.IsBackground = true; t.Priority = ThreadPriority.AboveNormal; t.Name = "COD Godmode okno"; t.Start();
    }
}
}
'@
$script:PanelCzas = @{ wejscie = 420; wyjscie = 320 }   # v28: czas wjazdu i zjazdu panelu (ms)
function Initialize-PanelChroma {
    if ('CodGm.Pierscien' -as [type]) { return $true }
    if ($script:chromaBrak) { return $false }
    $rf = @('PresentationFramework', 'PresentationCore', 'WindowsBase', 'System.Xaml')
    try { if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'CodGm.Pierscien' $script:chromaSrc $rf) } } catch {}
    if (-not ('CodGm.Pierscien' -as [type])) { try { Add-Type -TypeDefinition $script:chromaSrc -ReferencedAssemblies $rf -ErrorAction Stop } catch { $script:chromaBrak = $true } }
    return [bool]('CodGm.Pierscien' -as [type])
}
function Get-ChromaBarwy([string]$Stan = 'ok') {
    switch ($Stan) {
        'warn' { '#FFC400,#FFE59A,#E09A00,#FFD24D,#B87A00' }
        'crit' { '#FF5A52,#FFB3AE,#D8342C,#FF7A73,#A82019' }
        'off'  { '#8E949D,#D9DCE1,#6E737C,#B4B9C1' }
        default { '#7FD8FF,#A5A0FF,#F0A0DC,#FFC79A,#D9F2A0,#8FE8CF' }
    }
}
function New-PanelPierscien([string]$Stan = 'ok', [double]$Rog = 8, [switch]$Ruch, [switch]$Zewnatrz) {
    $p = New-Object CodGm.Pierscien; $p.Rog = $Rog; $p.Zewnatrz = [bool]$Zewnatrz; $p.Ruch = [bool]$Ruch; $p.Barwy = Get-ChromaBarwy $Stan; $p.Alfa = Get-ChromaAlfa $Stan
    return $p
}
function Get-ChromaAlfa([string]$Stan = 'ok') { $a = [Math]::Max(0, [Math]::Min(100, [int]$script:PanelChroma.sila)) / 100.0; if (@('warn', 'crit') -contains $Stan -and $a -lt 0.35) { $a = 0.35 }; return $a }
function New-ChromaBrush([string]$Stan = 'ok', [double]$Mnoznik = 1.0, [switch]$Ruch) {
    $barwy = switch ($Stan) {
        'warn' { @('#FFC400', '#FFDD75', '#E09A00', '#FFC400') }
        'crit' { @('#FF5A52', '#FF9A94', '#D8342C', '#FF5A52') }
        'off'  { @('#8E949D', '#D9DCE1', '#6E737C', '#8E949D') }
        default { @('#7FD8FF', '#A5A0FF', '#F0A0DC', '#FFC79A', '#D9F2A0', '#8FE8CF') }
    }
    $al = [byte][Math]::Max(0, [Math]::Min(255, 255.0 * [int]$script:PanelChroma.sila / 100.0 * $Mnoznik))
    if (@('warn', 'crit') -contains $Stan -and $al -lt 90 -and $Mnoznik -ge 0.8) { $al = [byte]90 }   # stan widoczny także przy wyłączonej chromie
    $gb = New-Object System.Windows.Media.LinearGradientBrush; $gb.StartPoint = '0,0'; $gb.EndPoint = '1,1'
    for ($i = 0; $i -lt $barwy.Count; $i++) {
        $c = [System.Windows.Media.ColorConverter]::ConvertFromString($barwy[$i]); $c.A = $al
        $gb.GradientStops.Add((New-Object System.Windows.Media.GradientStop($c, ($i / [double]($barwy.Count - 1)))))
    }
    $ob = New-Object System.Windows.Media.RotateTransform(0, 0.5, 0.5); $gb.RelativeTransform = $ob
    if ($Ruch) {   # jeden obrót na 20 s, 12 klatek/s
        $an = New-Object System.Windows.Media.Animation.DoubleAnimation(0, 360, [System.Windows.Duration][TimeSpan]::FromSeconds(20)); $an.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
        [System.Windows.Media.Animation.Timeline]::SetDesiredFrameRate($an, 12)
        $ob.BeginAnimation([System.Windows.Media.RotateTransform]::AngleProperty, $an)
    }
    return $gb
}
# Obwódka + słaba poświata do wewnątrz, na wierzchu siatki okna; $Siatka = Grid; zwraca dodany element
function Set-PanelChroma($Siatka, [string]$Stan = 'ok', [double]$Rog = 8, [switch]$Ruch) {
    $byl = @($Siatka.Children | Where-Object { [string]$_.Tag -eq 'chroma' }); $pusta = ([int]$script:PanelChroma.sila -le 0 -and @('warn', 'crit') -notcontains $Stan)
    if (-not $pusta -and $byl.Count -eq 1 -and (Initialize-PanelChroma) -and $byl[0] -is [CodGm.Pierscien] -and $byl[0].Ruch -eq [bool]$Ruch) {   # v27: ta sama obwódka – tylko barwy i siła, bez przeskoku
        $byl[0].Barwy = Get-ChromaBarwy $Stan; $byl[0].Alfa = Get-ChromaAlfa $Stan; $byl[0].Odswiez(); return $byl[0]
    }
    foreach ($e in $byl) { $Siatka.Children.Remove($e) }
    if ([int]$script:PanelChroma.sila -le 0 -and @('warn', 'crit') -notcontains $Stan) { return $null }
    if (Initialize-PanelChroma) {
        $p = New-PanelPierscien $Stan $Rog -Ruch:$Ruch; $p.Tag = 'chroma'
        if ($Siatka.RowDefinitions.Count -gt 1) { [System.Windows.Controls.Grid]::SetRowSpan($p, $Siatka.RowDefinitions.Count) }
        if ($Siatka.ColumnDefinitions.Count -gt 1) { [System.Windows.Controls.Grid]::SetColumnSpan($p, $Siatka.ColumnDefinitions.Count) }
        [System.Windows.Controls.Panel]::SetZIndex($p, 50); [void]$Siatka.Children.Add($p)
        return $p
    }
    $w = New-Object System.Windows.Controls.Grid; $w.Tag = 'chroma'; $w.IsHitTestVisible = $false; $w.ClipToBounds = $true
    $pos = New-Object System.Windows.Controls.Border; $pos.CornerRadius = $Rog; $pos.BorderThickness = 9; $pos.Margin = '-5'; $pos.Opacity = 0.32
    $bl = New-Object System.Windows.Media.Effects.BlurEffect; $bl.Radius = 16; $bl.RenderingBias = 'Performance'; $pos.Effect = $bl
    $lin = New-Object System.Windows.Controls.Border; $lin.CornerRadius = $Rog; $lin.BorderThickness = 1.4
    $pos.BorderBrush = New-ChromaBrush $Stan 0.8 -Ruch:$Ruch; $lin.BorderBrush = New-ChromaBrush $Stan 1.0 -Ruch:$Ruch
    [void]$w.Children.Add($pos); [void]$w.Children.Add($lin)
    if ($Siatka.RowDefinitions.Count -gt 1) { [System.Windows.Controls.Grid]::SetRowSpan($w, $Siatka.RowDefinitions.Count) }
    if ($Siatka.ColumnDefinitions.Count -gt 1) { [System.Windows.Controls.Grid]::SetColumnSpan($w, $Siatka.ColumnDefinitions.Count) }
    $w.Uid = [string]$Rog; $w.add_SizeChanged({ param($s, $e) try { $rg = [double]$s.Uid; $s.Clip = New-Object System.Windows.Media.RectangleGeometry((New-Object System.Windows.Rect(0, 0, $s.ActualWidth, $s.ActualHeight)), $rg, $rg) } catch {} })   # poświata nie wychodzi poza zaokrąglone rogi
    [System.Windows.Controls.Panel]::SetZIndex($w, 50); [void]$Siatka.Children.Add($w)
    return $w
}
# Znak słowny COD GODMODE (własny rysunek z linii – bez czcionki)
$script:ZnakSciezka = 'M67,10.5 A36,36 0 1 0 67,61.5 M130,0 A36,36 0 1 1 129.9,0 Z M193,0 H213 A36,36 0 0 1 213,72 H193 M372.4,10.5 A36,36 0 1 0 383,36 H353 M446,0 A36,36 0 1 1 445.9,0 Z M509,0 H529 A36,36 0 0 1 529,72 H509 M592,72 V0 L626,42 L660,0 V72 M723,0 A36,36 0 1 1 722.9,0 Z M786,0 H806 A36,36 0 0 1 806,72 H786 M869,0 H915 M869,36 H915 M869,72 H915'
function New-PanelZnak([double]$Wys = 11) {
    return [System.Windows.Markup.XamlReader]::Parse(('<Viewbox xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Height="{0}" Stretch="Uniform" HorizontalAlignment="Left" VerticalAlignment="Center"><Canvas Width="920.5" Height="72"><Path Data="{1}" Stroke="#FFEDEFF2" StrokeThickness="11" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox>' -f $Wys.ToString([Globalization.CultureInfo]::InvariantCulture), $script:ZnakSciezka))
}
# Główny przycisk: platyna z obwódką chroma i słabą poświatą (kolor obwódki = BorderBrush przycisku)
function Set-PrzyciskChroma($bt, [switch]$Ruch) {
    $pg = New-Object System.Windows.Media.LinearGradientBrush([System.Windows.Media.ColorConverter]::ConvertFromString('#F4F5F7'), [System.Windows.Media.ColorConverter]::ConvertFromString('#C9CDD4'), 90.0); $pg.Freeze()
    $bt.Background = $pg; $bt.Foreground = ConvertTo-PanelBrush '#14161A'; $bt.FontWeight = 'SemiBold'
    if (Initialize-PanelChroma) {   # v27
        $bt.Template = [System.Windows.Markup.XamlReader]::Parse('<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="Button"><Grid><Grid x:Name="Ch" IsHitTestVisible="False"/><Border x:Name="B" CornerRadius="4" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border></Grid><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.92"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.8"/></Trigger></ControlTemplate.Triggers></ControlTemplate>')
        if ([int]$script:PanelChroma.sila -gt 0) { [void]$bt.ApplyTemplate(); $sCh = $bt.Template.FindName('Ch', $bt); if ($sCh) { [void]$sCh.Children.Add((New-PanelPierscien 'ok' 4 -Ruch:$Ruch -Zewnatrz)) } }
        return
    }
    $bt.BorderBrush = $(if ([int]$script:PanelChroma.sila -gt 0) { New-ChromaBrush 'ok' 1.4 -Ruch:$Ruch } else { ConvertTo-PanelBrush '#C9CDD4' })
    $bt.Template = [System.Windows.Markup.XamlReader]::Parse('<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="Button"><Grid><Border Margin="-2" CornerRadius="6" Background="{TemplateBinding BorderBrush}" Opacity="0.45"><Border.Effect><BlurEffect Radius="9" RenderingBias="Performance"/></Border.Effect></Border><Border Margin="-1.5" CornerRadius="5.5" Background="{TemplateBinding BorderBrush}"/><Border x:Name="B" CornerRadius="4" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border></Grid><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.92"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.8"/></Trigger></ControlTemplate.Triggers></ControlTemplate>')
}

$script:PanelNatIkony = @{ ok = [string][char]0xE930; info = [string][char]0xE946; warn = [string][char]0xE7BA; crit = [string][char]0xEA39; off = [string][char]0xE946 }
$script:PanelFontDisplay = 'Segoe UI Variable Display, Segoe UI'
$script:PanelFontText = 'Segoe UI Variable Text, Segoe UI'
# Tło panelu (tryb):
#  'przejrzysty' (v10, domyślny) – w pełni przezroczysty jak TranslucentTB „clear”: cienka ramka okna Windows 11, kafle z obrysem, cień pod tekstem
#  'szklo' (v9.1) – rozmyta tapeta z przyciemnieniem (alfa 0–255: mniej → więcej tapety) · 'akryl' (v9) – akryl systemowy jak menu Windows
$script:PanelTlo = @{ tryb = 'szklo'; kolor = '#101012'; alfa = 40 }   # v17: bardziej przezroczyste szkło (było 70), rozmycie bez zmian
# v17: ton szkła z przezroczystości w % (Ustawienia → Ogólne): 75% → 40, 50% → 80, 0% → 160
function Get-PanelAlfaZPrzezr($P) { return [int][Math]::Round((100 - [Math]::Max(0, [Math]::Min(90, [double]$P))) * 1.6) }
$script:PodgladSekcje = @{ gpu = $true; cpu = $true; siec = $true; system = $true }   # v17: sekcje podglądu po najechaniu (Ustawienia → Dodatki)
try { if (Get-Command Get-UstawieniaTrybu -ErrorAction SilentlyContinue) { $uP = Get-UstawieniaTrybu; if ($uP.panelTlo) { $script:PanelTlo.tryb = [string]$uP.panelTlo }
      if ($null -ne $uP.panelPrzezr) { $script:PanelTlo.alfa = Get-PanelAlfaZPrzezr $uP.panelPrzezr } elseif ($null -ne $uP.panelKrycie) { $script:PanelTlo.alfa = [Math]::Max(0, [Math]::Min(255, [int]$uP.panelKrycie)) }
      if ($uP.podgladSekcje) { foreach ($k in @($uP.podgladSekcje.Keys)) { $script:PodgladSekcje[$k] = [bool]$uP.podgladSekcje[$k] } } } } catch {}
# v17: model podglądu bez sekcji wyłączonych w Ustawieniach (karta / procesor / sieć / system; sekcja sesji zostaje zawsze)
function Select-PodgladSekcje($M) {
    if (-not $M -or -not $M.sekcje) { return $M }
    $mapa = @{ 'Karta graficzna' = 'gpu'; 'Procesor' = 'cpu'; 'Sieć' = 'siec'; 'System' = 'system' }
    $M.sekcje = @(@($M.sekcje) | Where-Object { $_ -and -not ($mapa.ContainsKey([string]$_.n) -and $script:PodgladSekcje[$mapa[[string]$_.n]] -eq $false) })
    return $M
}
# v10: porady Doradcy tylko w raporcie HTML i dzienniku – nakładka bez porad ($true = pokazuj jak w v9)
$script:PanelPorady = $false
function Test-PanelPrzejrzysty { return ($script:PanelStyl -eq 'natywny' -and $script:PanelTlo.tryb -eq 'przejrzysty') }
function Get-PanelSzkloAbgr {
    $c = [System.Windows.Media.ColorConverter]::ConvertFromString([string]$script:PanelTlo.kolor)
    return [BitConverter]::ToInt32([byte[]]@($c.R, $c.G, $c.B, [byte][int]$script:PanelTlo.alfa), 0)   # 0xAABBGGRR
}

$panelDwmSrc = @'
using System;
using System.Runtime.InteropServices;
public static class PanelDwm {
    [StructLayout(LayoutKind.Sequential)] public struct MARGINS { public int L, R, T, B; }
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
    [DllImport("dwmapi.dll")] static extern int DwmExtendFrameIntoClientArea(IntPtr h, ref MARGINS m);
    // tryb ciemny (20), zaokrąglone rogi (33 = 2), szkło na całe okno, tło systemowe 38 = 3 (akryl jak menu i wysuwane panele)
    public static int Ustaw(IntPtr h) {
        int jeden = 1, rogi = 2, akryl = 3;
        DwmSetWindowAttribute(h, 20, ref jeden, 4);
        DwmSetWindowAttribute(h, 33, ref rogi, 4);
        MARGINS m = new MARGINS(); m.L = -1; m.R = -1; m.T = -1; m.B = -1;
        DwmExtendFrameIntoClientArea(h, ref m);
        return DwmSetWindowAttribute(h, 38, ref akryl, 4);
    }
    // v9.1: szkło jak TranslucentTB – rozmycie tapety z lekkim przyciemnieniem (kolor ABGR), bez mlecznej warstwy akrylu systemowego
    [StructLayout(LayoutKind.Sequential)] struct ACCENT { public int State, Flags, Color, Anim; }
    [StructLayout(LayoutKind.Sequential)] struct WCAD { public int Attr; public IntPtr Data; public int Size; }
    [DllImport("user32.dll")] static extern int SetWindowCompositionAttribute(IntPtr h, ref WCAD d);
    public static int Szklo(IntPtr h, int abgr) {
        int jeden = 1, rogi = 2;
        DwmSetWindowAttribute(h, 20, ref jeden, 4);
        DwmSetWindowAttribute(h, 33, ref rogi, 4);
        MARGINS m = new MARGINS(); m.L = -1; m.R = -1; m.T = -1; m.B = -1;
        DwmExtendFrameIntoClientArea(h, ref m);
        ACCENT a = new ACCENT(); a.State = 4; a.Flags = 2; a.Color = abgr;
        int sz = Marshal.SizeOf(a); IntPtr p = Marshal.AllocHGlobal(sz);
        try {
            Marshal.StructureToPtr(a, p, false);
            WCAD d = new WCAD(); d.Attr = 19; d.Data = p; d.Size = sz;
            return SetWindowCompositionAttribute(h, ref d);   // != 0 → sukces
        } finally { Marshal.FreeHGlobal(p); }
    }
}
'@
function Initialize-PanelDwm {   # v14: kompilacja raz do DLL (Add-TypeCache)
    if ('PanelDwm' -as [type]) { return $true }
    try { if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'PanelDwm' $panelDwmSrc) } } catch {}
    if ('PanelDwm' -as [type]) { return $true }
    try { Add-Type -TypeDefinition $panelDwmSrc -ErrorAction Stop; return $true } catch { return $false }
}

# Kafel w stylu Windows 11: karta 6 px, etykieta, wartość Segoe UI Variable Display, podpis, mini-wykres w kolorze akcentu
function New-PanelKafelNat($k) {
    $st = if ($k.st) { [string]$k.st } else { 'ok' }
    $kol = $script:PanelNatKolory[$st]; if (-not $kol) { $kol = $script:PanelNatKolory.ok }
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = 6; $b.Margin = '4'; $b.Padding = '12,10,10,10'
    $b.Background = ConvertTo-PanelBrush '#FFFFFF' 10; $b.BorderBrush = ConvertTo-PanelBrush '#FFFFFF' 22; $b.BorderThickness = 1   # v17: lżejsze tło kafla, wyraźniejsza krawędź szkła
    if (Test-PanelPrzejrzysty) { $b.Background = $null; $b.BorderBrush = ConvertTo-PanelBrush '#FFFFFF' 30 }   # v10: sam obrys, bez wypełnienia
    if (@('warn', 'crit') -contains $st) { $b.BorderBrush = ConvertTo-PanelBrush $kol 170 }   # v26: kafel z problemem
    if ($k.nap -and $k.nap.a) {   # v26: kliknięcie = ta sama naprawa co przycisk przy uwadze
        $b.Cursor = 'Hand'; $b.Tag = $k.nap; $b.ToolTip = $(if ($k.nap.opis) { [string]$k.nap.opis } else { [string]$k.nap.b })
        $b.add_MouseLeftButtonUp({ param($s, $e) $x = $s.Tag; if (-not $x -or $s.Opacity -lt 0.9) { return }; $s.Tag = $null; $s.Opacity = 0.6; try { [void](& $x.a $x) } catch {}; $e.Handled = $true })
    }
    $sp = New-Object System.Windows.Controls.StackPanel
    $r1 = New-Object System.Windows.Controls.StackPanel; $r1.Orientation = 'Horizontal'
    $dot = New-Object System.Windows.Shapes.Ellipse; $dot.Width = 6; $dot.Height = 6; $dot.Margin = '0,1,6,0'; $dot.VerticalAlignment = 'Center'
    $dot.Fill = ConvertTo-PanelBrush $kol
    $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Text = [string]$k.l; $t1.FontFamily = $script:PanelFontText; $t1.FontSize = 12
    $t1.Foreground = ConvertTo-PanelBrush '#FFFFFF' 197; $t1.TextTrimming = 'CharacterEllipsis'
    [void]$r1.Children.Add($dot); [void]$r1.Children.Add($t1)
    $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Margin = '0,5,0,0'; $t2.TextTrimming = 'CharacterEllipsis'
    $run = New-Object System.Windows.Documents.Run([string]$k.v)
    $run.FontFamily = $script:PanelFontDisplay; $run.FontWeight = 'SemiBold'; $run.FontSize = 24
    $run.Foreground = $(if (@('warn', 'crit') -contains $st) { ConvertTo-PanelBrush $kol } else { ConvertTo-PanelBrush '#FFFFFF' })
    [void]$t2.Inlines.Add($run)
    if ($k.u) {
        $ru = New-Object System.Windows.Documents.Run(' ' + [string]$k.u)
        $ru.FontFamily = $script:PanelFontText; $ru.FontSize = 12; $ru.Foreground = ConvertTo-PanelBrush '#FFFFFF' 135
        [void]$t2.Inlines.Add($ru)
    }
    $t3 = New-Object System.Windows.Controls.TextBlock; $t3.Text = (Format-PanelTekst ([string]$k.s)); $t3.FontFamily = $script:PanelFontText; $t3.FontSize = 11.5
    $t3.Foreground = ConvertTo-PanelBrush '#FFFFFF' 135; $t3.TextWrapping = 'Wrap'; $t3.MaxHeight = 48; $t3.Margin = '0,1,0,0'   # v11: do 3 linii (klatki + opóźnienie)
    [void]$sp.Children.Add($r1); [void]$sp.Children.Add($t2); [void]$sp.Children.Add($t3)
    if ($k.spark) {
        $kw = if (@('warn', 'crit') -contains $st) { $kol } else { $script:PanelAkcentSys.jasny2 }
        [void]$sp.Children.Add((New-PanelSpark @($k.spark) $kw 92 20 $k.prog $(if (@('warn', 'crit') -contains $st) { $script:PanelNatKolory.crit } else { '' }) ([string]$k.u)))   # v16: próg; v31: kafel w normie = wykres w jednym kolorze
    }
    $b.Child = $sp
    return $b
}

function New-CodPanelCardNat($M, [object[]]$Przyciski) {
    $stan = if ($M.stan) { [string]$M.stan } else { 'ok' }
    $c = $script:PanelNatKolory[$stan]; if (-not $c) { $c = $script:PanelNatKolory.ok }
    $fd = $script:PanelFontDisplay; $ft = $script:PanelFontText
    $xaml = @"
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="400" Tag="natywny">
  <Grid.Resources>
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="Margin" Value="4,0"/><Setter Property="MinHeight" Value="32"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Background" Value="#0FFFFFFF"/><Setter Property="BorderBrush" Value="#17FFFFFF"/><Setter Property="Padding" Value="11,5"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="B" CornerRadius="4" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.86"/></Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.7"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Grid.Resources>
  <Grid.RenderTransform><TranslateTransform x:Name="Slide" X="24"/></Grid.RenderTransform>
  <Border x:Name="Tlo" CornerRadius="8">
    <StackPanel Margin="16,12,16,16">
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <Image x:Name="Icon" Width="20" Height="20" VerticalAlignment="Center" RenderOptions.BitmapScalingMode="HighQuality"/>
        <Viewbox Height="10.5" Stretch="Uniform" HorizontalAlignment="Left" VerticalAlignment="Center" Grid.Column="1" Margin="10,0,8,0"><Canvas Width="920.5" Height="72"><Path Data="M67,10.5 A36,36 0 1 0 67,61.5 M130,0 A36,36 0 1 1 129.9,0 Z M193,0 H213 A36,36 0 0 1 213,72 H193 M372.4,10.5 A36,36 0 1 0 383,36 H353 M446,0 A36,36 0 1 1 445.9,0 Z M509,0 H529 A36,36 0 0 1 529,72 H509 M592,72 V0 L626,42 L660,0 V72 M723,0 A36,36 0 1 1 722.9,0 Z M786,0 H806 A36,36 0 0 1 806,72 H786 M869,0 H915 M869,36 H915 M869,72 H915" Stroke="#FFEDEFF2" StrokeThickness="11.0" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox>
        <Border x:Name="Pill" Grid.Column="2" CornerRadius="10" Padding="8,2,9,3" VerticalAlignment="Center">
          <StackPanel Orientation="Horizontal">
            <Ellipse x:Name="Dot" Width="6" Height="6" VerticalAlignment="Center" Margin="0,1,6,0"/>
            <TextBlock x:Name="PillTekst" FontFamily="$ft" FontWeight="SemiBold" FontSize="12" VerticalAlignment="Center"/>
          </StackPanel>
        </Border>
        <Button x:Name="Zamknij" Grid.Column="3" Visibility="Collapsed" Width="28" Height="28" Margin="6,0,-6,0" Cursor="Hand" VerticalAlignment="Center">
          <Button.Template><ControlTemplate TargetType="Button"><Border x:Name="B" CornerRadius="4" Background="#00FFFFFF">
            <TextBlock Text="&#xE8BB;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="10" Foreground="#C5FFFFFF" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
            <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#0FFFFFFF"/></Trigger></ControlTemplate.Triggers>
          </ControlTemplate></Button.Template>
        </Button>
      </Grid>
      <TextBlock x:Name="Tytul" Margin="0,12,0,0" FontFamily="$fd" FontWeight="SemiBold" FontSize="20" Foreground="#FFFFFFFF" TextTrimming="CharacterEllipsis"/>
      <TextBlock x:Name="Podtytul" Margin="0,2,0,0" FontFamily="$ft" FontSize="13" Foreground="#C5FFFFFF" TextTrimming="CharacterEllipsis"/>
      <Grid Margin="0,14,0,12">
        <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <StackPanel>
          <TextBlock x:Name="Hero" FontFamily="$fd" FontWeight="SemiBold" FontSize="40" Foreground="#FFFFFFFF" LineHeight="46" LineStackingStrategy="BlockLineHeight"/>
          <TextBlock x:Name="HeroOpis" FontFamily="$ft" FontSize="12" Foreground="#87FFFFFF" Margin="1,0,0,0"/>
        </StackPanel>
        <StackPanel Grid.Column="1" VerticalAlignment="Bottom" HorizontalAlignment="Right" Margin="12,0,0,1">
          <TextBlock x:Name="Prawo1" FontFamily="$ft" FontWeight="SemiBold" FontSize="13" Foreground="#FFFFFFFF" HorizontalAlignment="Right" TextTrimming="CharacterEllipsis"/>
          <TextBlock x:Name="Prawo2" FontFamily="$ft" FontSize="12" Foreground="#C5FFFFFF" HorizontalAlignment="Right" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
        </StackPanel>
      </Grid>
      <UniformGrid x:Name="Kafle" Columns="3" Margin="-4,0,-4,0"/>
      <TextBlock x:Name="Mecze" FontFamily="$ft" FontSize="12" Foreground="#C5FFFFFF" TextWrapping="Wrap" LineHeight="17" Margin="0,10,0,0" Visibility="Collapsed"/>
      <Border x:Name="Rada" CornerRadius="6" Padding="12,10" Margin="0,8,0,0" Visibility="Collapsed">
        <Grid>
          <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
          <TextBlock x:Name="RadaIkona" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="16" Margin="0,1,10,0" VerticalAlignment="Top"/>
          <TextBlock x:Name="RadaTekst" Grid.Column="1" FontFamily="$ft" FontSize="13" TextWrapping="Wrap" LineHeight="19"/>
        </Grid>
      </Border>
      <Grid x:Name="Stopka" Margin="0,14,0,0">
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <Grid Height="3" VerticalAlignment="Center">
          <Border CornerRadius="1.5" Background="#1FFFFFFF"/>
          <Border x:Name="Bar" CornerRadius="1.5" HorizontalAlignment="Left" Width="0"/>
        </Grid>
        <TextBlock x:Name="StopkaTekst" Grid.Column="1" FontFamily="$ft" FontSize="12" Foreground="#87FFFFFF" Margin="12,0,0,0" VerticalAlignment="Center"/>
      </Grid>
      <UniformGrid x:Name="Przyciski" Rows="1" Margin="-4,14,-4,0" Visibility="Collapsed"/>
    </StackPanel>
  </Border>
</Grid>
"@
    $root = [System.Windows.Markup.XamlReader]::Parse($xaml)
    $img = Get-PanelIkona 40 $stan
    if ($img) { $root.FindName('Icon').Source = $img }
    $root.FindName('Pill').Background = ConvertTo-PanelBrush $c 38
    $root.FindName('Dot').Fill = ConvertTo-PanelBrush $c
    $root.FindName('PillTekst').Foreground = ConvertTo-PanelBrush $c
    $root.FindName('Bar').Background = ConvertTo-PanelBrush $script:PanelAkcentSys.jasny2
    Update-CodPanelCard $root $M
    if ($Przyciski -and $Przyciski.Count) {
        $root.FindName('Stopka').Visibility = 'Collapsed'
        $pp = $root.FindName('Przyciski'); $pp.Visibility = 'Visible'
        $dwa = Set-PanelPrzyciskiUklad $pp $Przyciski   # v16
        foreach ($p in $Przyciski) {
            $bt = New-Object System.Windows.Controls.Button
            $bt.Style = $root.FindResource('Btn'); $bt.Content = [string]$p.t; $bt.Tag = $p.a
            Set-PanelPrzyciskDane $bt $p
            if ($dwa) { $bt.Margin = '4,3'; $bt.FontSize = 12.5 }
            elseif ($Przyciski.Count -ge 5) { $bt.FontSize = 11; $bt.Padding = '2,5' }   # v26: 5 przycisków (z „Zamknij grę”)
            elseif ($Przyciski.Count -ge 4) { $bt.FontSize = 12; $bt.Padding = '4,5' }   # 4 przyciski w jednym rzędzie – mniejszy odstęp
            if ($p.styl -eq 'glowny') {   # przycisk z akcentem (jak AccentButton w Windows 11, tryb ciemny: tekst czarny)
                Set-PrzyciskChroma $bt -Ruch:(Test-ChromaRuch)   # v26
            } elseif ($p.styl -eq 'uwaga') { $bt.Foreground = ConvertTo-PanelBrush $script:PanelNatKolory.crit }
            [void]$pp.Children.Add($bt)
        }
        $root.FindName('Zamknij').Visibility = 'Visible'
    }
    if (Test-PanelPrzejrzysty) {   # v10: przezroczysta karta – ramka jak krawędź okna, przyciski z obrysem, miękki cień pod treścią
        $tlo = $root.FindName('Tlo')
        $tlo.Background = ConvertTo-PanelBrush '#000000' 1   # niewidoczne, ale łapie mysz (bez dziur między kafelkami)
        $tlo.BorderBrush = ConvertTo-PanelBrush '#FFFFFF' 46; $tlo.BorderThickness = 1
        foreach ($bt in $root.FindName('Przyciski').Children) {
            if (-not ($bt.Background -is [System.Windows.Media.SolidColorBrush]) -or $bt.Background.Color.A -ge 200) { continue }   # przycisk akcentu bez zmian
            $bt.Background = ConvertTo-PanelBrush '#FFFFFF' 1; $bt.BorderBrush = ConvertTo-PanelBrush '#FFFFFF' 46
            $bt.add_MouseEnter({ param($s, $e) $s.Background = ConvertTo-PanelBrush '#FFFFFF' 22 })   # podświetlenie jak przycisk Windows 11
            $bt.add_MouseLeave({ param($s, $e) $s.Background = ConvertTo-PanelBrush '#FFFFFF' 1 })
        }
        $cien = New-Object System.Windows.Media.Effects.DropShadowEffect
        $cien.BlurRadius = 8; $cien.ShadowDepth = 0; $cien.Opacity = 0.75; $cien.Color = [System.Windows.Media.Colors]::Black; $cien.RenderingBias = 'Quality'
        $tlo.Child.Effect = $cien
    }
    return $root
}

# Model panelu: @{ tytul; podtytul; stan; stanTekst; hero; heroOpis; heroOpisStan (v11); prawo1; prawo2; kafle = @(...); mecze; rada; radaStan; stopka }
function New-CodPanelCard($M, [object[]]$Przyciski) {
    if ($script:PanelStyl -eq 'natywny') { return (New-CodPanelCardNat $M $Przyciski) }   # v9: styl Windows 11
    $stan = if ($M.stan) { [string]$M.stan } else { 'ok' }
    $c = $script:PanelKolory[$stan]
    $akcent = if ($stan -eq 'crit') { $script:PanelKolory.crit } else { $script:PanelAkcent }
    $xaml = @"
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Margin="26">
  <Grid.Resources>
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="#EEF0F3"/><Setter Property="FontFamily" Value="Segoe UI"/><Setter Property="FontSize" Value="12"/>
      <Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="4,0"/>
      <Setter Property="Background" Value="#16FFFFFF"/><Setter Property="BorderBrush" Value="#14FFFFFF"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="B" CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="10,7">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.82"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Grid.Resources>
  <Grid.RenderTransform><TranslateTransform x:Name="Slide" X="34"/></Grid.RenderTransform>
  <Border Width="404" CornerRadius="16" BorderBrush="#16FFFFFF" BorderThickness="1">
    <Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#F216181E" Offset="0"/><GradientStop Color="#F20D0E12" Offset="1"/></LinearGradientBrush></Border.Background>
    <Border.Effect><DropShadowEffect BlurRadius="30" ShadowDepth="8" Direction="270" Opacity="0.55" Color="#000000"/></Border.Effect>
    <Grid>
      <Rectangle Height="2" VerticalAlignment="Top" Margin="16,0,0,0">
        <Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="$akcent" Offset="0"/><GradientStop Color="#FFB4B9C1" Offset="0.4"/><GradientStop Color="#00B4B9C1" Offset="0.85"/></LinearGradientBrush></Rectangle.Fill>
      </Rectangle>
      <StackPanel Margin="16,16,16,14">
        <Grid>
          <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <Border Width="40" Height="40" CornerRadius="10" Background="#FF0B0B0C" BorderBrush="#16FFFFFF" BorderThickness="1" ClipToBounds="True">
            <Image x:Name="Icon" Width="32" Height="32" RenderOptions.BitmapScalingMode="HighQuality"/>
          </Border>
          <StackPanel Grid.Column="1" Margin="12,0,8,0" VerticalAlignment="Center">
            <TextBlock x:Name="Tytul" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="15" Foreground="#EEF0F3" TextTrimming="CharacterEllipsis"/>
            <TextBlock x:Name="Podtytul" FontFamily="Segoe UI" FontSize="12" Foreground="#8D939D" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
          </StackPanel>
          <Border x:Name="Pill" Grid.Column="2" CornerRadius="13" Padding="10,5" VerticalAlignment="Center" BorderThickness="1">
            <StackPanel Orientation="Horizontal">
              <Ellipse x:Name="Dot" Width="7" Height="7" VerticalAlignment="Center" Margin="0,0,7,0">
                <Ellipse.Effect><DropShadowEffect x:Name="Glow" BlurRadius="10" ShadowDepth="0" Opacity="0.9"/></Ellipse.Effect>
              </Ellipse>
              <TextBlock x:Name="PillTekst" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="11.5" VerticalAlignment="Center"/>
            </StackPanel>
          </Border>
          <Button x:Name="Zamknij" Grid.Column="3" Visibility="Collapsed" Width="26" Height="26" Margin="8,0,0,0" Cursor="Hand" VerticalAlignment="Center">
            <Button.Template><ControlTemplate TargetType="Button"><Border x:Name="B" CornerRadius="13" Background="#00FFFFFF">
              <TextBlock Text="✕" FontSize="12" Foreground="#8D939D" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
              <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#16FFFFFF"/></Trigger></ControlTemplate.Triggers>
            </ControlTemplate></Button.Template>
          </Button>
        </Grid>
        <Grid Margin="2,16,2,10">
          <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
          <StackPanel>
            <TextBlock x:Name="Hero" FontFamily="Bahnschrift" FontWeight="SemiBold" FontSize="40" Foreground="#EEF0F3" LineHeight="40" LineStackingStrategy="BlockLineHeight"/>
            <TextBlock x:Name="HeroOpis" FontFamily="Segoe UI" FontSize="11.5" Foreground="#8D939D" Margin="0,4,0,0"/>
          </StackPanel>
          <StackPanel Grid.Column="1" VerticalAlignment="Bottom" HorizontalAlignment="Right" Margin="12,0,0,2">
            <TextBlock x:Name="Prawo1" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="13" Foreground="#EEF0F3" TextAlignment="Right" HorizontalAlignment="Right"/>
            <TextBlock x:Name="Prawo2" FontFamily="Segoe UI" FontSize="12" Foreground="#8D939D" TextAlignment="Right" HorizontalAlignment="Right" Margin="0,2,0,0"/>
          </StackPanel>
        </Grid>
        <UniformGrid x:Name="Kafle" Columns="3" Margin="-4,0,-4,0"/>
        <TextBlock x:Name="Mecze" FontFamily="Segoe UI" FontSize="12" Foreground="#B9BEC6" TextWrapping="Wrap" LineHeight="17" Margin="0,8,0,0" Visibility="Collapsed"/>
        <Border x:Name="Rada" CornerRadius="10" Padding="11,9" Margin="0,8,0,0" BorderThickness="1" Visibility="Collapsed">
          <TextBlock x:Name="RadaTekst" FontFamily="Segoe UI" FontSize="12" TextWrapping="Wrap" LineHeight="17"/>
        </Border>
        <Grid x:Name="Stopka" Margin="0,12,0,0">
          <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <Grid Height="3" VerticalAlignment="Center">
            <Border CornerRadius="2" Background="#12FFFFFF"/>
            <Border x:Name="Bar" CornerRadius="2" HorizontalAlignment="Left" Width="0" Background="$c"/>
          </Grid>
          <TextBlock x:Name="StopkaTekst" Grid.Column="1" FontFamily="Segoe UI" FontSize="11" Foreground="#6F7580" Margin="10,0,0,0" VerticalAlignment="Center"/>
        </Grid>
        <UniformGrid x:Name="Przyciski" Rows="1" Margin="-4,12,-4,0" Visibility="Collapsed"/>
      </StackPanel>
    </Grid>
  </Border>
</Grid>
"@
    $root = [System.Windows.Markup.XamlReader]::Parse($xaml)
    $img = Get-PanelIkona 64
    if ($img) { $root.FindName('Icon').Source = $img }
    $root.FindName('Pill').Background = ConvertTo-PanelBrush $c 26
    $root.FindName('Pill').BorderBrush = ConvertTo-PanelBrush $c 64
    $root.FindName('Dot').Fill = ConvertTo-PanelBrush $c
    $root.FindName('Glow').Color = [System.Windows.Media.ColorConverter]::ConvertFromString($c)
    $root.FindName('PillTekst').Foreground = ConvertTo-PanelBrush $c
    Update-CodPanelCard $root $M
    if ($Przyciski -and $Przyciski.Count) {
        $root.FindName('Stopka').Visibility = 'Collapsed'
        $pp = $root.FindName('Przyciski'); $pp.Visibility = 'Visible'
        $dwa = Set-PanelPrzyciskiUklad $pp $Przyciski   # v16
        foreach ($p in $Przyciski) {
            $bt = New-Object System.Windows.Controls.Button
            $bt.Style = $root.FindResource('Btn'); $bt.Content = [string]$p.t; $bt.Tag = $p.a
            Set-PanelPrzyciskDane $bt $p; if ($dwa) { $bt.Margin = '4,3' }
            if ($p.styl -eq 'glowny') { $bt.Background = ConvertTo-PanelBrush $script:PanelAkcent; $bt.Foreground = ConvertTo-PanelBrush '#141414'; $bt.BorderBrush = ConvertTo-PanelBrush $script:PanelAkcent }
            elseif ($p.styl -eq 'uwaga') { $bt.Foreground = ConvertTo-PanelBrush '#FF8A80'; $bt.BorderBrush = ConvertTo-PanelBrush $script:PanelKolory.crit 70 }
            [void]$pp.Children.Add($bt)
        }
        $root.FindName('Zamknij').Visibility = 'Visible'
    }
    return $root
}

# v16: długie etykiety przy ≥4 przyciskach – dwa rzędy (zamiast ściskania tekstu); dane przycisku: potwierdzenie i opis w dymku
function Set-PanelPrzyciskiUklad($pp, [object[]]$Przyciski) {
    $dl = 0; foreach ($p in $Przyciski) { if (([string]$p.t).Length -gt $dl) { $dl = ([string]$p.t).Length } }
    if ($Przyciski.Count -ge 4 -and $dl -gt 11) { $pp.Rows = 2; $pp.Columns = [int][Math]::Ceiling($Przyciski.Count / 2.0); return $true }
    return $false
}
function Set-PanelPrzyciskDane($bt, $p) {
    $bt.DataContext = @{ t = [string]$p.t; potw = [string]$p.potw; czas = $null }
    if ($p.opis) { $bt.ToolTip = [string]$p.opis }
}
# v16: wiersz uwagi: kropka stanu, tekst, opcjonalny przycisk naprawy (@{ t; st; b = etykieta; a = { param($u) … }; opis })
# akcja zwraca opcjonalnie tekst na przycisku po wykonaniu (domyślnie ✓)
# v32: Autopilot – karta z paskiem postępu (model .uwagi: postep = 0..1, t, ile, a = szczegóły po kliknięciu)
function New-PanelPostep($u, [bool]$Nat) {
    $ft = $(if ($Nat) { $script:PanelFontText } else { 'Segoe UI' }); $f = [Math]::Max(0.0, [Math]::Min(1.0, [double]$u.postep))
    $b = New-Object System.Windows.Controls.Border; $b.CornerRadius = $(if ($Nat) { 6 } else { 11 }); $b.Margin = '0,-4,0,4'; $b.Padding = '12,10,12,12'
    $b.Background = ConvertTo-PanelBrush '#FFFFFF' 10; $b.BorderBrush = ConvertTo-PanelBrush '#FFFFFF' 22; $b.BorderThickness = 1
    if ($Nat -and (Test-PanelPrzejrzysty)) { $b.Background = $null; $b.BorderBrush = ConvertTo-PanelBrush '#FFFFFF' 30 }
    $sp = New-Object System.Windows.Controls.StackPanel; $g = New-Object System.Windows.Controls.Grid
    foreach ($w in '*', 'Auto') { $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = $w; [void]$g.ColumnDefinitions.Add($cd) }
    $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Text = (Format-PanelTekst ([string]$u.t)); $t1.FontFamily = $ft; $t1.FontSize = 13; $t1.FontWeight = 'SemiBold'; $t1.Foreground = ConvertTo-PanelBrush '#FFFFFF' 235; $t1.TextTrimming = 'CharacterEllipsis'
    $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Text = (Format-PanelTekst ([string]$u.ile)); $t2.FontFamily = $ft; $t2.FontSize = 12; $t2.Foreground = ConvertTo-PanelBrush '#FFFFFF' 145; $t2.Margin = '10,0,0,0'; $t2.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($t2, 1); [void]$g.Children.Add($t1); [void]$g.Children.Add($t2); [void]$sp.Children.Add($g)
    $gp = New-Object System.Windows.Controls.Grid; $gp.Height = 6; $gp.Margin = '0,9,0,0'
    foreach ($w in $f, (1.0 - $f)) { $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = New-Object System.Windows.GridLength($w, [System.Windows.GridUnitType]::Star); [void]$gp.ColumnDefinitions.Add($cd) }
    $tl = New-Object System.Windows.Controls.Border; $tl.CornerRadius = 3; $tl.Background = ConvertTo-PanelBrush '#FFFFFF' 28; [System.Windows.Controls.Grid]::SetColumnSpan($tl, 2); [void]$gp.Children.Add($tl)
    $pa = New-Object System.Windows.Controls.Border; $pa.CornerRadius = 3; $pa.Background = ConvertTo-PanelBrush '#D9DCE1'; [void]$gp.Children.Add($pa)
    [void]$sp.Children.Add($gp); $b.Child = $sp
    if ($u.a) { $b.Cursor = 'Hand'; $b.Tag = $u; if ($u.opis) { $b.ToolTip = (Tr ([string]$u.opis)) }; $b.add_MouseLeftButtonUp({ param($s, $e) $x = $s.Tag; try { [void](& $x.a $x) } catch {}; $e.Handled = $true }) }
    return $b
}
function New-PanelUwagaWiersz($u, $root, [bool]$Nat) {
    if ($null -ne $u.postep) { return (New-PanelPostep $u $Nat) }   # v32
    $kol = $(if ($Nat) { $script:PanelNatKolory } else { $script:PanelKolory })
    $st = if ($u.st) { [string]$u.st } else { 'warn' }
    $g = New-Object System.Windows.Controls.Grid; $g.Margin = '0,3,0,3'
    foreach ($w in 'Auto', '*', 'Auto', 'Auto') { $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = $w; [void]$g.ColumnDefinitions.Add($cd) }
    $dot = New-Object System.Windows.Shapes.Ellipse; $dot.Width = 6; $dot.Height = 6; $dot.Margin = '0,6,8,0'; $dot.VerticalAlignment = 'Top'
    $dot.Fill = ConvertTo-PanelBrush $(if ($kol[$st]) { $kol[$st] } else { $kol.warn }); [void]$g.Children.Add($dot)
    $tb = New-Object System.Windows.Controls.TextBlock; $tb.Text = (Format-PanelTekst ([string]$u.t)); $tb.FontSize = 12; $tb.TextWrapping = 'Wrap'; $tb.LineHeight = 17; $tb.VerticalAlignment = 'Center'
    $tb.FontFamily = $(if ($Nat) { $script:PanelFontText } else { 'Segoe UI' }); $tb.Foreground = ConvertTo-PanelBrush '#FFFFFF' 205
    [System.Windows.Controls.Grid]::SetColumn($tb, 1); [void]$g.Children.Add($tb)
    if ($u.b -and $u.a) {
        $bt = New-Object System.Windows.Controls.Button; $sb = $root.TryFindResource('Btn'); if ($sb) { $bt.Style = $sb }
        $bt.Content = [string]$u.b; $bt.FontSize = 11.5; $bt.Padding = '10,3'; $bt.MinHeight = 26; $bt.Margin = '10,0,0,0'; $bt.VerticalAlignment = 'Center'
        $bt.Background = ConvertTo-PanelBrush $script:PanelAkcentSys.jasny2 36; $bt.BorderBrush = ConvertTo-PanelBrush $script:PanelAkcentSys.jasny2 120; $bt.Foreground = ConvertTo-PanelBrush $script:PanelAkcentSys.jasny3
        if ($u.opis) { $bt.ToolTip = [string]$u.opis }
        $bt.Tag = $u
        $bt.add_Click({ param($s, $e)
            $x = $s.Tag
            if ($x.potw) {   # v22: przycisk z potwierdzeniem (.potw) – pierwsze kliknięcie pyta, drugie w ciągu 4 s wykonuje
                if (-not ($s.DataContext -is [hashtable])) { $s.DataContext = @{ czas = $null } }
                $dc = $s.DataContext
                if (-not $dc.czas -or ((Get-Date) - $dc.czas).TotalSeconds -gt 4) {
                    $dc.czas = Get-Date; $s.Content = (Tr ([string]$x.potw))
                    $tq = New-Object System.Windows.Threading.DispatcherTimer; $tq.Interval = [TimeSpan]::FromSeconds(4); $tq.Tag = $s
                    $tq.add_Tick({ param($t0, $e0) $t0.Stop(); try { $b0 = $t0.Tag; if ($b0.IsEnabled -and $b0.DataContext.czas -and ((Get-Date) - $b0.DataContext.czas).TotalSeconds -ge 3.9) { $b0.DataContext.czas = $null; $b0.Content = (Tr ([string]$b0.Tag.b)) } } catch {} }); $tq.Start()
                    return
                }
                $dc.czas = $null
            }
            $s.IsEnabled = $false; $s.Content = '…'
            try { $wyn = & $x.a $x; $s.Content = $(if ($wyn -is [string] -and $wyn) { Tr $wyn } else { '✓' }) } catch { $s.Content = (Tr 'Błąd') }
        })
        [System.Windows.Controls.Grid]::SetColumn($bt, 2); [void]$g.Children.Add($bt)
    }
    if ($u.zamknij) {   # v30: krzyżyk – zamknięcie uwagi
        $bz = New-Object System.Windows.Controls.Button; $sz = $root.TryFindResource('Btn'); if ($sz) { $bz.Style = $sz }
        $bz.Content = '✕'; $bz.FontFamily = 'Segoe UI Symbol'; $bz.FontSize = 11; $bz.Padding = '6,3'; $bz.MinHeight = 26; $bz.MinWidth = 28; $bz.Margin = '4,0,0,0'; $bz.VerticalAlignment = 'Center'
        $bz.Background = ConvertTo-PanelBrush '#FFFFFF' 1; $bz.BorderBrush = ConvertTo-PanelBrush '#FFFFFF' 0; $bz.Foreground = ConvertTo-PanelBrush '#FFFFFF' 160
        $bz.ToolTip = (Tr 'Zamknij'); $bz.Tag = @{ u = $u; g = $g }
        $bz.add_Click({ param($s, $e) $q = $s.Tag; $s.IsEnabled = $false; try { [void](& $q.u.zamknij $q.u); $q.g.Visibility = 'Collapsed' } catch { $s.IsEnabled = $true } })
        [System.Windows.Controls.Grid]::SetColumn($bz, 3); [void]$g.Children.Add($bz)
    }
    return $g
}
# v16: pasek meczów (panel końcowy): @(@{ lim; ciezki; od; do; lat; nr; naj = 'best' | 'worst' | ''; a = { param($m) … } })
function Get-PanelCel { try { if (Get-Command Get-EtykietaCelu -ErrorAction SilentlyContinue) { return [string](Get-EtykietaCelu) } } catch {}; return '240 Hz' }   # v19
function New-PanelMeczePasek($mm, [bool]$Nat) {
    $kol = $(if ($Nat) { $script:PanelNatKolory } else { $script:PanelKolory })
    $ft = $(if ($Nat) { $script:PanelFontText } else { 'Segoe UI' })
    $sp = New-Object System.Windows.Controls.StackPanel; $sp.Margin = '0,10,0,0'
    $h = New-Object System.Windows.Controls.TextBlock; $h.FontFamily = $ft; $h.FontSize = 11; $h.Foreground = ConvertTo-PanelBrush '#FFFFFF' 140
    $h.Text = 'Mecze · kolor = czas na ' + (Get-PanelCel) + $(if (@($mm | Where-Object { $_.inst }).Count) { ' · przygaszony = zmiana instancji' } else { '' }); $h.TextTrimming = 'CharacterEllipsis'
    [void]$sp.Children.Add($h)
    $wp = New-Object System.Windows.Controls.WrapPanel; $wp.Margin = '0,4,0,0'
    $n = @($mm).Count; $sz = $(if ($n -le 9) { 34 } else { [Math]::Max(22, [int](360 / $n) - 6) })
    foreach ($x in @($mm)) {
        $c = New-Object System.Windows.Controls.StackPanel; $c.Margin = '0,0,6,2'; $c.Cursor = 'Hand'; $c.Background = ConvertTo-PanelBrush '#000000' 1
        $zn = New-Object System.Windows.Controls.TextBlock; $zn.FontSize = 8.5; $zn.Height = 11; $zn.HorizontalAlignment = 'Center'
        if ($x.naj -eq 'best') { $zn.Text = '▲'; $zn.Foreground = ConvertTo-PanelBrush $kol.ok } elseif ($x.naj -eq 'worst') { $zn.Text = '▼'; $zn.Foreground = ConvertTo-PanelBrush $kol.crit } else { $zn.Text = ' ' }
        $lim = $(if ($null -ne $x.lim) { [double]$x.lim } else { -1 })
        $stM = $(if ($lim -lt 0) { 'off' } elseif ($lim -ge 70) { 'ok' } elseif ($lim -ge 40) { 'warn' } else { 'crit' })
        $b = New-Object System.Windows.Controls.Border; $b.Width = $sz; $b.Height = 22; $b.CornerRadius = $(if ($x.ciezki) { 3 } else { 11 })
        $b.Background = ConvertTo-PanelBrush $(if ($kol[$stM]) { $kol[$stM] } else { '#9D9D9D' }) 215
        $t = New-Object System.Windows.Controls.TextBlock; $t.Text = $(if ($lim -ge 0) { [string][int][Math]::Round($lim) } else { '—' }); $t.FontFamily = $ft; $t.FontSize = 10.5; $t.FontWeight = 'SemiBold'
        $t.Foreground = ConvertTo-PanelBrush '#000000' 225; $t.HorizontalAlignment = 'Center'; $t.VerticalAlignment = 'Center'; $b.Child = $t
        $g = New-Object System.Windows.Controls.TextBlock; $g.Text = [string]$x.od; $g.FontFamily = $ft; $g.FontSize = 9.5; $g.Foreground = ConvertTo-PanelBrush '#FFFFFF' 130; $g.HorizontalAlignment = 'Center'; $g.Margin = '0,2,0,0'
        [void]$c.Children.Add($zn); [void]$c.Children.Add($b); [void]$c.Children.Add($g)
        if ($x.inst) { $c.Opacity = 0.4 }   # v29: zmiana instancji (DMZ)
        $c.ToolTip = ('Mecz {0} · {1}–{2} · {7} {4}{5}{6}' -f $x.nr, $x.od, $x.do, '', $(if ($lim -ge 0) { [string][int][Math]::Round($lim) + '%' } else { '—' }),
            $(if ($null -ne $x.lat) { ' · opóźn. ' + ([string]$x.lat).Replace('.', ',') + ' ms' } else { '' }), $(if ($x.naj -eq 'best') { ' · najlepszy' } elseif ($x.naj -eq 'worst') { ' · najsłabszy' } elseif ($x.inst) { ' · zmiana instancji' } else { '' }), (Get-PanelCel)) + ' · klik: raport na tym meczu'
        $c.Tag = $x
        $c.add_MouseLeftButtonUp({ param($s, $e) $m = $s.Tag; if ($m -and $m.a) { try { & $m.a $m } catch {} }; try { [void](Close-CodPanel) } catch {} })
        [void]$wp.Children.Add($c)
    }
    [void]$sp.Children.Add($wp)
    return $sp
}
# v18: tagi sesji – @{ lista; wybrany; plik; a = { param($tag, $model) … } }; drugie kliknięcie wybranego tagu go zdejmuje
function New-PanelTagi($T, [bool]$Nat) {
    $ft = $(if ($Nat) { $script:PanelFontText } else { 'Segoe UI' })
    $wp = New-Object System.Windows.Controls.WrapPanel; $wp.Margin = '0,10,0,0'
    $h = New-Object System.Windows.Controls.TextBlock; $h.Text = 'Oznacz sesję:'; $h.FontFamily = $ft; $h.FontSize = 11.5; $h.Foreground = ConvertTo-PanelBrush '#FFFFFF' 150; $h.VerticalAlignment = 'Center'; $h.Margin = '0,0,8,4'
    [void]$wp.Children.Add($h)
    $stan = @{ wybrany = [string]$T.wybrany; przyciski = (New-Object System.Collections.ArrayList); T = $T }   # stan w DataContext przycisków (obsługa kliknięcia działa poza tą funkcją)
    foreach ($tg in @($T.lista)) {
        $b = New-Object System.Windows.Controls.Button; $b.Content = [string]$tg; $b.Tag = [string]$tg; $b.FontFamily = $ft; $b.FontSize = 11.5; $b.Padding = '10,2'; $b.Margin = '0,0,6,4'; $b.Cursor = 'Hand'
        $b.BorderBrush = ConvertTo-PanelBrush $script:PanelAkcentSys.jasny2 110; $b.BorderThickness = 1
        $b.Template = [System.Windows.Markup.XamlReader]::Parse('<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" TargetType="Button"><Border CornerRadius="10" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border></ControlTemplate>')
        $b.DataContext = $stan
        $b.add_Click({ param($s, $e) $st = $s.DataContext; $n = $(if ($st.wybrany -eq [string]$s.Tag) { '' } else { [string]$s.Tag }); try { & $st.T.a $n $st.T; $st.wybrany = $n; Update-PanelTagi $st } catch {} })
        [void]$stan.przyciski.Add($b); [void]$wp.Children.Add($b)
    }
    Update-PanelTagi $stan
    return $wp
}
function Update-PanelTagi($Stan) {
    foreach ($b in $Stan.przyciski) { $on = ([string]$b.Tag -eq $Stan.wybrany); $b.Background = ConvertTo-PanelBrush $script:PanelAkcentSys.jasny2 $(if ($on) { 200 } else { 18 }); $b.Foreground = ConvertTo-PanelBrush $(if ($on) { '#000000' } else { '#FFFFFF' }) $(if ($on) { 255 } else { 215 }) }
}
# v25: mini wykres ostatnich sesji pod „Prawo2” – przebudowa tylko po zmianie danych
function Update-PanelSesjeWykres($root, $M) {
    $p2 = $root.FindName('Prawo2'); if (-not $p2) { return }
    $sp = $p2.Parent; if (-not ($sp -is [System.Windows.Controls.Panel])) { return }
    $ses = @(@($M.sesjeWykres) | Where-Object { $_ })
    $syg = (@($ses | ForEach-Object { "$($_.d)|$($_.lim)|$($_.pw)" })) -join '#'
    if (-not ($p2.Tag -is [hashtable])) { $p2.Tag = @{ el = $null; syg = '' } }
    $d = $p2.Tag; if ($d.syg -eq $syg) { return }
    if ($d.el) { $sp.Children.Remove($d.el); $d.el = $null }
    $d.syg = $syg
    if ($ses.Count -lt 2) { return }
    $nat = ([string]$root.Tag -eq 'natywny'); $kol = $(if ($nat) { $script:PanelNatKolory } else { $script:PanelKolory })
    $rz = New-Object System.Windows.Controls.StackPanel; $rz.Orientation = 'Horizontal'; $rz.HorizontalAlignment = 'Right'; $rz.Margin = '0,7,0,0'; $rz.Background = ConvertTo-PanelBrush '#000000' 1
    $et = New-Object System.Windows.Controls.TextBlock; $et.Text = 'ostatnie sesje'; $et.FontSize = 10.5; $et.VerticalAlignment = 'Bottom'; $et.Margin = '0,0,6,0'
    $et.FontFamily = $(if ($nat) { $script:PanelFontText } else { 'Segoe UI' }); $et.Foreground = ConvertTo-PanelBrush '#FFFFFF' 120; [void]$rz.Children.Add($et)
    for ($i = 0; $i -lt $ses.Count; $i++) {
        $x = $ses[$i]; $lim = $(if ($null -ne $x.lim) { [double]$x.lim } else { 0.0 })
        $stP = $(if ($null -eq $x.pw) { 'off' } elseif ([double]$x.pw -lt 3) { 'ok' } elseif ([double]$x.pw -lt 12) { 'warn' } else { 'crit' })
        $b = New-Object System.Windows.Controls.Border; $b.Width = 7; $b.Height = 4.0 + 18.0 * [Math]::Max(0.0, [Math]::Min(1.0, ($lim - 40.0) / 60.0)); $b.VerticalAlignment = 'Bottom'; $b.CornerRadius = 2; $b.Margin = '3,0,0,0'   # wysokość: skala 40–100% (różnice widoczne)
        $b.Background = ConvertTo-PanelBrush $(if ($kol[$stP]) { $kol[$stP] } else { '#9D9D9D' }) $(if ($i -eq $ses.Count - 1) { 255 } else { 140 })
        $b.ToolTip = ('{0} · {1} {2} · przycięcia w walce {3}' -f $x.d, $(if ($x.cel) { [string]$x.cel } else { Get-PanelCel }), $(if ($null -ne $x.lim) { [string][int][Math]::Round($lim) + '%' } else { '—' }), $(if ($null -ne $x.pw) { ([string]$x.pw).Replace('.', ',') + '/h' } else { '—' }))
        [void]$rz.Children.Add($b)
    }
    $ob = New-Object System.Windows.Controls.Border; $ob.Height = 22; $ob.Width = 0; [void]$rz.Children.Add($ob)   # stała wysokość wiersza
    [void]$sp.Children.Add($rz); $d.el = $rz
}
# v16: dodatki pod kaflami – pasek meczów (przed tekstem „Mecze”) i uwagi z przyciskami (po nim); przebudowa tylko po zmianie treści
function Update-PanelDodatki($root, $M) {
    $mz = $root.FindName('Mecze'); if (-not $mz) { return }
    $sp = $mz.Parent; if (-not $sp) { return }
    $nat = ([string]$root.Tag -eq 'natywny')
    if (-not ($mz.Tag -is [hashtable])) { $mz.Tag = @{ pasek = $null; pasekSyg = ''; uwagi = $null; uwagiSyg = '' } }
    $d = $mz.Tag
    $syg = (@($M.meczePasek) | Where-Object { $_ } | ForEach-Object { "$($_.nr)|$($_.lim)|$($_.naj)" }) -join '#'
    if ($syg -ne $d.pasekSyg) {
        if ($d.pasek) { $sp.Children.Remove($d.pasek); $d.pasek = $null }
        if ($syg) { $d.pasek = New-PanelMeczePasek @($M.meczePasek | Where-Object { $_ }) $nat; $sp.Children.Insert($sp.Children.IndexOf($mz), $d.pasek) }
        $d.pasekSyg = $syg
    }
    if ($M.tagi -and -not $d.tagi) { $d.tagi = New-PanelTagi $M.tagi $nat; $sp.Children.Insert($sp.Children.IndexOf($mz) + 1, $d.tagi) }   # v18: raz (stan trzyma sam wiersz)
    $syg = (@($M.uwagi) | Where-Object { $_ } | ForEach-Object { "$($_.t)|$($_.b)|$($_.st)|$($_.ile)" }) -join '#'
    if ($syg -ne $d.uwagiSyg) {
        if ($d.uwagi) { $sp.Children.Remove($d.uwagi); $d.uwagi = $null }
        if ($syg) {
            $d.uwagi = New-Object System.Windows.Controls.StackPanel; $d.uwagi.Margin = '0,8,0,0'
            foreach ($u in @($M.uwagi | Where-Object { $_ })) { $elU = New-PanelUwagaWiersz $u $root $nat; if ($null -ne $u.postep -and $d.uwagi.Children.Count) { $elU.Margin = '0,8,0,4' }; [void]$d.uwagi.Children.Add($elU) }
            $sp.Children.Insert($sp.Children.IndexOf($mz) + 1, $d.uwagi)
        }
        $d.uwagiSyg = $syg
    }
}

# Wypełnienie / odświeżenie treści (panel interaktywny odświeża się co 2 s)
function Update-CodPanelCard($root, $M) {
    if ([string]$root.Tag -eq 'natywny') {   # v26: obwódka i ikona w kolorze stanu (przebudowa tylko po zmianie stanu)
        $stC = $(if ($M.stan) { [string]$M.stan } else { 'ok' }); if ($stC -eq 'info') { $stC = 'ok' }
        if (-not ($root.DataContext -is [hashtable]) -or $root.DataContext.chroma -ne $stC) {
            $root.DataContext = @{ chroma = $stC }
            try { [void](Set-PanelChroma $root $stC 8 -Ruch:(Test-ChromaRuch)) } catch {}
            try { $iS = Get-PanelIkona 40 $stC; if ($iS) { $root.FindName('Icon').Source = $iS } } catch {}
            $kC = $script:PanelNatKolory[$stC]; if ($kC) { $root.FindName('Pill').Background = ConvertTo-PanelBrush $kC 38; $root.FindName('Dot').Fill = ConvertTo-PanelBrush $kC; $root.FindName('PillTekst').Foreground = ConvertTo-PanelBrush $kC }
        }
    }
    $root.FindName('Tytul').Text = [string]$M.tytul
    $root.FindName('Podtytul').Text = [string]$M.podtytul
    $root.FindName('PillTekst').Text = [string]$M.stanTekst
    $root.FindName('Hero').Text = [string]$M.hero
    $ho = $root.FindName('HeroOpis'); $ho.Text = (Format-PanelTekst ([string]$M.heroOpis))
    if ($null -eq $ho.Tag) { $ho.Tag = $ho.Foreground }   # v11: kolor domyślny – do przywrócenia przy odświeżaniu
    if ($M.heroOpisStan) {
        $hk = if ([string]$root.Tag -eq 'natywny') { $script:PanelNatKolory[[string]$M.heroOpisStan] } else { $script:PanelKolory[[string]$M.heroOpisStan] }
        if ($hk) { $ho.Foreground = ConvertTo-PanelBrush $hk } else { $ho.Foreground = $ho.Tag }
    } else { $ho.Foreground = $ho.Tag }
    $root.FindName('Prawo1').Text = (Format-PanelTekst ([string]$M.prawo1))
    $root.FindName('Prawo2').Text = (Format-PanelTekst ([string]$M.prawo2))
    try { Update-PanelSesjeWykres $root $M } catch {}   # v25
    $root.FindName('StopkaTekst').Text = [string]$M.stopka
    $mz = $root.FindName('Mecze')   # v26: linia z najlepszym / najsłabszym meczem (panel końcowy)
    if ($mz) { if ($M.mecze) { $mz.Text = (Format-PanelTekst ([string]$M.mecze)); $mz.Visibility = 'Visible' } else { $mz.Visibility = 'Collapsed' } }
    $kp = $root.FindName('Kafle')
    $nat = ([string]$root.Tag -eq 'natywny')
    $pod = (@($M.kafle) | ForEach-Object { if ($_) { @($_.l, $_.v, $_.u, $_.st, $_.s, $_.prog, (@($_.spark) -join ','), $(if ($_.nap) { [string]$_.nap.b + [string]$_.nap.opis } else { '' })) -join '|' } }) -join '#'   # v27: te same dane – kafle zostają
    $klikniety = [bool]@($kp.Children | Where-Object { $_.Opacity -lt 0.9 }).Count
    if ($kp.Children.Count -eq 0 -or $klikniety -or [string]$kp.Uid -ne $pod) { $kp.Children.Clear(); $kp.Uid = $pod; foreach ($k in @($M.kafle)) { if ($k) { [void]$kp.Children.Add($(if ($nat) { New-PanelKafelNat $k } else { New-PanelKafel $k })) } } }
    $rada = $root.FindName('Rada')
    if (-not $script:PanelPorady) { $rada.Visibility = 'Collapsed' }   # v10: porady tylko w raporcie
    elseif ($M.rada -and $nat) {   # v9: pasek informacyjny jak InfoBar w Windows 11 (ikona stanu, tło w kolorze stanu)
        $rs = if ($M.radaStan) { [string]$M.radaStan } else { 'warn' }
        $rc = $script:PanelNatKolory[$rs]; if (-not $rc) { $rc = $script:PanelNatKolory.info }
        $rada.Visibility = 'Visible'; $rada.Background = ConvertTo-PanelBrush $rc 30; $rada.BorderBrush = $null
        $ik = $root.FindName('RadaIkona'); $ik.Text = $script:PanelNatIkony[$rs]; $ik.Foreground = ConvertTo-PanelBrush $rc
        $tb = $root.FindName('RadaTekst'); $tb.Inlines.Clear()
        $r1 = New-Object System.Windows.Documents.Run('Doradca  '); $r1.FontWeight = 'SemiBold'; $r1.Foreground = ConvertTo-PanelBrush '#FFFFFF'
        $r2 = New-Object System.Windows.Documents.Run([string]$M.rada); $r2.Foreground = ConvertTo-PanelBrush '#FFFFFF' 210
        [void]$tb.Inlines.Add($r1); [void]$tb.Inlines.Add($r2)
    } elseif ($M.rada) {
        $rs = if ($M.radaStan) { [string]$M.radaStan } else { 'warn' }
        $rc = $script:PanelKolory[$rs]
        $rada.Visibility = 'Visible'; $rada.Background = ConvertTo-PanelBrush $rc 18; $rada.BorderBrush = ConvertTo-PanelBrush $rc 46
        $tb = $root.FindName('RadaTekst'); $tb.Inlines.Clear()
        $r1 = New-Object System.Windows.Documents.Run('Doradca: '); $r1.FontWeight = 'SemiBold'; $r1.Foreground = ConvertTo-PanelBrush $rc
        $kolorTekstu = switch ($rs) { 'warn' { '#E9D9A6' } 'crit' { '#F2B8B3' } 'ok' { '#C9EFD6' } default { '#D7D9DE' } }
        $r2 = New-Object System.Windows.Documents.Run([string]$M.rada); $r2.Foreground = ConvertTo-PanelBrush $kolorTekstu
        [void]$tb.Inlines.Add($r1); [void]$tb.Inlines.Add($r2)
    } else { $rada.Visibility = 'Collapsed' }
    try { Update-PanelDodatki $root $M } catch {}   # v16
    try { Convert-TrDrzewo $root } catch {}   # v19: język
}

# Pokazanie panelu.
#  -CloseOnGameWindow: zamknij, gdy pojawi się okno gry (start) · -CloseWhenGameForeground: zamknij, gdy gra wróci na pierwszy plan
#  -Przyciski @(@{ t; a = { akcja }; styl = glowny|uwaga|'' }) → panel interaktywny (klikalny, bez zabierania fokusu)
#  -Odswiez { zwraca nowy model } – co 2 s, tylko w panelu interaktywnym · -RenderTo plik.png – podgląd bez okna
# v32.1 (28.12.2026, 2.0.2): błąd w obsłudze okna (zegar, animacja, przycisk) trafia do dziennika i nie zamyka programu
$script:bledyOkien = 0; $script:ochronaOkien = $false
function Initialize-OchronaOkien {
    if ($script:ochronaOkien) { return }; $script:ochronaOkien = $true
    try {
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.add_UnhandledException({ param($s0, $e0)
            $e0.Handled = $true; $script:bledyOkien++
            if ($script:bledyOkien -le 20) {
                $x0 = $e0.Exception; $ti = 'Błąd okna (program działa dalej): ' + $x0.Message; try { if ($x0.ErrorRecord) { $ti += ' @ ' + (Split-Path ([string]$x0.ErrorRecord.InvocationInfo.ScriptName) -Leaf) + ':' + $x0.ErrorRecord.InvocationInfo.ScriptLineNumber } } catch {}
                try { if (Get-Command LogZ -ErrorAction SilentlyContinue) { LogZ $ti } elseif (Get-Command Log -CommandType Function -ErrorAction SilentlyContinue) { Log $ti } } catch {}
            }
        })
    } catch {}
}
function Show-CodPanel {
    param($Model, [double]$Seconds = 6, [switch]$CloseOnGameWindow, [switch]$CloseWhenGameForeground, [object]$AnchorRightPx = $null,
          [object[]]$Przyciski, [scriptblock]$Odswiez, [string]$RenderTo)
    Initialize-OchronaOkien
    $bezR = $script:PanelBezRuchu; if ($RenderTo) { $script:PanelBezRuchu = $true }   # v27: podgląd PNG – obwódka stała
    try { $root = New-CodPanelCard $Model $Przyciski } finally { $script:PanelBezRuchu = $bezR }
    try { Convert-TrDrzewo $root } catch {}   # v19: język

    $nat = ([string]$root.Tag -eq 'natywny')
    if ($RenderTo) {
        $root.RenderTransform.X = 0; $root.FindName('Bar').Width = 160
        if ($Model -is [hashtable] -and $Model.karta) { try { $root.FindName('Bar').Parent.Visibility = 'Hidden' } catch {} }   # v21: karta wyniku – bez paska czasu
        $bg = New-Object System.Windows.Controls.Grid
        $bg.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFrom('#1B1F2A')
        if ($nat) {   # podgląd: tło jak tapeta (turkus → czerwień) + przyciemniony akryl pod kartą
            $gr = New-Object System.Windows.Media.LinearGradientBrush; $gr.StartPoint = '0,0'; $gr.EndPoint = '1,1'
            $gr.GradientStops.Add((New-Object System.Windows.Media.GradientStop([System.Windows.Media.ColorConverter]::ConvertFromString('#0E3A44'), 0)))
            $gr.GradientStops.Add((New-Object System.Windows.Media.GradientStop([System.Windows.Media.ColorConverter]::ConvertFromString('#2A0C14'), 0.55)))
            $gr.GradientStops.Add((New-Object System.Windows.Media.GradientStop([System.Windows.Media.ColorConverter]::ConvertFromString('#6E0E1A'), 1)))
            $bg.Background = $gr; $root.Margin = '28'
            if (-not (Test-PanelPrzejrzysty)) { $root.FindName('Tlo').Background = ConvertTo-PanelBrush '#202020' ([Math]::Min(230, [int]$script:PanelTlo.alfa + 110)) }   # v17: podgląd PNG ≈ szkło z Ustawień
        }
        [void]$bg.Children.Add($root)
        $bg.Measure([System.Windows.Size]::new([double]::PositiveInfinity, [double]::PositiveInfinity))
        $bg.Arrange([System.Windows.Rect]::new($bg.DesiredSize)); $bg.UpdateLayout()
        $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap([int]($bg.ActualWidth * 2), [int]($bg.ActualHeight * 2), 192, 192, [System.Windows.Media.PixelFormats]::Pbgra32)
        $rtb.Render($bg)
        $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
        $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
        $fs = [IO.File]::Create($RenderTo); $enc.Save($fs); $fs.Close()
        return
    }

    $interaktywny = [bool]($Przyciski -and $Przyciski.Count); $plynne = $false; $ruchOkna = @{ w = $null; start = $false; droga = 0 }; $script:panelPo = $null
    $win = New-Object System.Windows.Window
    $przejrzysty = ($nat -and (Test-PanelPrzejrzysty))
    if ($przejrzysty) {
        # v10: okno warstwowe w pełni przezroczyste – rysujemy tylko ramkę, kafle i tekst; margines 10 px na cień pod treścią
        $win.WindowStyle = 'None'; $win.AllowsTransparency = $true; $win.ResizeMode = 'NoResize'; $win.Background = [System.Windows.Media.Brushes]::Transparent
        $root.Margin = '10'; $root.Opacity = 0
    } elseif ($nat -and (Initialize-PanelDwm)) {
        # v9: zwykłe okno bez ramki – tło rysuje system (akryl DWM), rogi i cień jak w menu Windows 11
        $win.WindowStyle = 'None'; $win.AllowsTransparency = $false; $win.ResizeMode = 'NoResize'; $win.Background = [System.Windows.Media.Brushes]::Transparent
        $plynne = [bool](Initialize-PanelChroma)   # v27: pojawia się i znika całe okno razem ze szkłem
        if ($plynne) { $root.RenderTransform.X = 0 } else { $root.Opacity = 0 }
    } else {
        $nat = $false
        if ([string]$root.Tag -eq 'natywny') { $root.FindName('Tlo').Background = ConvertTo-PanelBrush '#202020' 245; $root.Margin = '26' }
        $win.WindowStyle = 'None'; $win.AllowsTransparency = $true; $win.Background = [System.Windows.Media.Brushes]::Transparent; $win.Opacity = 0
    }
    $win.Topmost = $true; $win.ShowInTaskbar = $false; $win.ShowActivated = $false; $win.Focusable = $false
    $win.SizeToContent = 'WidthAndHeight'; $win.IsHitTestVisible = ($interaktywny -or $nat)
    $win.WindowStartupLocation = 'Manual'; $win.Left = -10000; $win.Top = -10000
    $win.Content = $root

    $win.add_SourceInitialized({
        $hwnd = (New-Object System.Windows.Interop.WindowInteropHelper($win)).Handle
        $ex = [HudNative]::GetWindowLong($hwnd, -20)
        $ex = $ex -bor 0x08000000 -bor 0x00000080          # NOACTIVATE | TOOLWINDOW – nigdy nie zabiera fokusu
        if (-not $interaktywny -and -not $nat) { $ex = $ex -bor 0x00000020 }   # TRANSPARENT – powiadomienie przepuszcza mysz (styl warstwowy)
        [void][HudNative]::SetWindowLong($hwnd, -20, $ex)
        if ($plynne) { try { $ruchOkna.w = New-Object CodGm.Wejscie($hwnd); $script:PanelOstRuch = $ruchOkna.w } catch { $ruchOkna.w = $null } }
        if ($nat -and -not $przejrzysty) {
            try {
                ([System.Windows.Interop.HwndSource]::FromHwnd($hwnd)).CompositionTarget.BackgroundColor = [System.Windows.Media.Colors]::Transparent
                $szkloOk = $false
                if ($script:PanelTlo.tryb -eq 'szklo') { try { $szkloOk = ([PanelDwm]::Szklo($hwnd, (Get-PanelSzkloAbgr)) -ne 0) } catch { $szkloOk = $false } }
                if (-not $szkloOk -and [PanelDwm]::Ustaw($hwnd) -ne 0) { $root.FindName('Tlo').Background = ConvertTo-PanelBrush '#202020' 245 }   # brak szkła i akrylu → jednolite ciemne tło
            } catch { $root.FindName('Tlo').Background = ConvertTo-PanelBrush '#202020' 245 }
        }
    })

    $frame = New-Object System.Windows.Threading.DispatcherFrame
    $script:panelZamykanie = $false
    $win.add_Closed({ $frame.Continue = $false; $script:CodPanelZamknij = $null })
    $timer = New-Object System.Windows.Threading.DispatcherTimer; $timer.Interval = [TimeSpan]::FromSeconds($Seconds)
    $fadeOut = {
        if ($script:panelZamykanie) { return }
        $script:panelZamykanie = $true
        foreach ($t in @($timer, $watch, $fgWatch, $odsw, $klik)) { if ($t) { $t.Stop() } }
        $koniecP = { $poA = $script:panelPo; $script:panelPo = $null; try { $win.Close() } catch {}; if ($poA) { try { & $poA } catch {} } }   # v27: akcja przycisku po zniknięciu panelu – nie zacina animacji
        if ($ruchOkna.w) { $win.IsHitTestVisible = $false; & $drogaR; $ruchOkna.w.Animuj(0, $ruchOkna.droga, $script:PanelCzas.wyjscie, [Action]$koniecP); return }
        $out = New-Object System.Windows.Media.Animation.DoubleAnimation(0.97, 0, [System.Windows.Duration][TimeSpan]::FromMilliseconds(260))
        $out.add_Completed($koniecP)
        if ($nat) { $root.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $out) } else { $win.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $out) }
        $root.RenderTransform.BeginAnimation([System.Windows.Media.TranslateTransform]::XProperty, (New-Object System.Windows.Media.Animation.DoubleAnimation(0, 24, [System.Windows.Duration][TimeSpan]::FromMilliseconds(260))))
    }
    $drogaR = {   # v28: droga do prawej krawędzi ekranu (piksele); drugi ekran po prawej – tylko krótkie przesunięcie
        $ruchOkna.droga = 24
        try {
            $hO = (New-Object System.Windows.Interop.WindowInteropHelper($win)).Handle; $eO = [System.Windows.Forms.Screen]::FromHandle($hO).Bounds
            if (-not @([System.Windows.Forms.Screen]::AllScreens | Where-Object { $_.Bounds.Left -ge $eO.Right }).Count) {
                $skO = [System.Windows.PresentationSource]::FromVisual($win).CompositionTarget.TransformToDevice.M11
                $ruchOkna.droga = [Math]::Max(24, [int]($eO.Right - $win.Left * $skO))
            }
        } catch {}
    }
    $script:CodPanelZamknij = $fadeOut   # v14: drugie kliknięcie ikony przy zegarze zamyka panel (Close-CodPanel)
    try { Hide-CodPodglad } catch {}
    $timer.add_Tick({ $timer.Stop(); & $fadeOut })

    $win.add_Loaded({
        $wa = [System.Windows.SystemParameters]::WorkArea
        if ($nat) { $win.Left = $wa.Right - $win.ActualWidth - 12 + $root.Margin.Right; $win.Top = $wa.Bottom - $win.ActualHeight - 12 + $root.Margin.Bottom }   # jak powiadomienia Windows 11 (v10: korekta o margines cienia)
        else { $win.Left = $wa.Right - $win.ActualWidth + 12; $win.Top = $wa.Bottom - $win.ActualHeight + 14 }   # margines cienia (26 px) częściowo poza krawędzią
        if ($AnchorRightPx -ne $null) {
            $skala = 1.0
            try { $src = [System.Windows.PresentationSource]::FromVisual($win); if ($src) { $skala = $src.CompositionTarget.TransformFromDevice.M11 } } catch {}
            $lewo = ([double]$AnchorRightPx * $skala) - $win.ActualWidth + $(if ($nat) { $root.Margin.Right } else { 26 })
            if ($lewo -ge ($wa.Left + 8) -and $lewo -lt $win.Left) { $win.Left = $lewo }
        }
        $ease = New-Object System.Windows.Media.Animation.CubicEase; $ease.EasingMode = 'EaseOut'
        if ($nat -and -not $plynne) { $root.BeginAnimation([System.Windows.UIElement]::OpacityProperty, (New-Object System.Windows.Media.Animation.DoubleAnimation(0, 1, [System.Windows.Duration][TimeSpan]::FromMilliseconds(220)))) }
        elseif (-not $nat) { $win.BeginAnimation([System.Windows.UIElement]::OpacityProperty, (New-Object System.Windows.Media.Animation.DoubleAnimation(0, 0.97, [System.Windows.Duration][TimeSpan]::FromMilliseconds(200)))) }
        $a2 = New-Object System.Windows.Media.Animation.DoubleAnimation($(if ($nat) { 24 } else { 34 }), 0, [System.Windows.Duration][TimeSpan]::FromMilliseconds(360)); $a2.EasingFunction = $ease
        if (-not $plynne) { $root.RenderTransform.BeginAnimation([System.Windows.Media.TranslateTransform]::XProperty, $a2) }
        $i = 0
        foreach ($ch in $root.FindName('Kafle').Children) {
            if ($plynne) { break }   # v27: całe okno wchodzi jednym ruchem, z gotową treścią
            $ch.Opacity = 0; $ch.RenderTransform = New-Object System.Windows.Media.TranslateTransform(0, 6)
            $o = New-Object System.Windows.Media.Animation.DoubleAnimation(0, 1, [System.Windows.Duration][TimeSpan]::FromMilliseconds(220)); $o.BeginTime = [TimeSpan]::FromMilliseconds(160 + $i * 70)
            $ch.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $o)
            $y = New-Object System.Windows.Media.Animation.DoubleAnimation(6, 0, [System.Windows.Duration][TimeSpan]::FromMilliseconds(260)); $y.BeginTime = $o.BeginTime; $y.EasingFunction = $ease
            $ch.RenderTransform.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $y)
            $i++
        }
        $bar = $root.FindName('Bar')
        $aBar = New-Object System.Windows.Media.Animation.DoubleAnimation(0, $bar.Parent.ActualWidth, [System.Windows.Duration][TimeSpan]::FromSeconds([Math]::Max(1, $Seconds - 0.3))); [System.Windows.Media.Animation.Timeline]::SetDesiredFrameRate($aBar, 60)
        $bar.BeginAnimation([System.Windows.FrameworkElement]::WidthProperty, $aBar)
        $p = New-Object System.Windows.Media.Animation.DoubleAnimation(1, 0.35, [System.Windows.Duration][TimeSpan]::FromMilliseconds(700))
        [System.Windows.Media.Animation.Timeline]::SetDesiredFrameRate($p, 30); $p.AutoReverse = $true; $p.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
        $root.FindName('Dot').BeginAnimation([System.Windows.UIElement]::OpacityProperty, $p)
    })

    if ($CloseOnGameWindow) {
        $watch = New-Object System.Windows.Threading.DispatcherTimer; $watch.Interval = [TimeSpan]::FromMilliseconds(300)
        $watch.add_Tick({ if (Get-Process -Name $(if ($codNames) { $codNames } else { @('cod', 'sp26-cod', 'cod25-cod', 'cod24-cod') }) -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }) { $watch.Stop(); & $fadeOut } })
        $watch.Start()
    }
    if ($CloseWhenGameForeground) {
        $fgWatch = New-Object System.Windows.Threading.DispatcherTimer; $fgWatch.Interval = [TimeSpan]::FromMilliseconds(250)
        $fgWatch.add_Tick({
            try {
                $fpid = [uint32]0; [void][HudNative]::GetWindowThreadProcessId([HudNative]::GetForegroundWindow(), [ref]$fpid)
                $fp = Get-Process -Id $fpid -ErrorAction SilentlyContinue
                if ($fp -and @($(if ($codNames) { $codNames } else { @('cod', 'sp26-cod', 'cod25-cod', 'cod24-cod') })) -contains $fp.ProcessName) { $fgWatch.Stop(); & $fadeOut }
            } catch {}
        })
        $fgWatch.Start()
    }
    if ($interaktywny) {
        foreach ($bt in $root.FindName('Przyciski').Children) {
            $bt.add_Click({ param($s, $e)
                $dc = $s.DataContext
                if ($dc -is [hashtable] -and $dc.potw -and (-not $dc.czas -or ((Get-Date) - $dc.czas).TotalSeconds -gt 4)) {   # v16: pierwsze kliknięcie pyta „Na pewno?”
                    $dc.czas = Get-Date; $s.Content = (Tr ([string]$dc.potw))
                    $tq = New-Object System.Windows.Threading.DispatcherTimer; $tq.Interval = [TimeSpan]::FromSeconds(4); $tq.Tag = $s
                    $tq.add_Tick({ param($t0, $e0) $t0.Stop(); try { $b0 = $t0.Tag; $b0.Content = (Tr ([string]$b0.DataContext.t)); $b0.DataContext.czas = $null } catch {} }); $tq.Start()
                    return
                }
                if ($script:panelZamykanie) { return }; $script:panelPo = $s.Tag; & $fadeOut })
        }
        $root.FindName('Zamknij').add_Click({ & $fadeOut })
        # v16: kliknięcie poza panelem zamyka go (jak wysuwane okna Windows) – tylko odczyt stanu przycisku myszy co 50 ms, bez haka myszy;
        # kliknięcie ikony przy zegarze pomijane (ikona sama przełącza panel)
        if (Initialize-PodgladNat) {
            $klikStan = @{ prev = $true }   # przycisk wciśnięty przy otwarciu (kliknięcie ikony) nie zamyka
            $klik = New-Object System.Windows.Threading.DispatcherTimer; $klik.Interval = [TimeSpan]::FromMilliseconds(50)
            $klik.add_Tick({
                try {
                    $w = [CodGm.Podglad]::Wcisniety()
                    if ($w -and -not $klikStan.prev -and $win.IsVisible) {
                        $k = [CodGm.Podglad]::Kursor(); $sk = [System.Windows.SystemParameters]::PrimaryScreenWidth / [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width
                        $kx = $k[0] * $sk; $ky = $k[1] * $sk
                        $wPanelu = ($kx -ge $win.Left -and $kx -le $win.Left + $win.ActualWidth -and $ky -ge $win.Top -and $ky -le $win.Top + $win.ActualHeight)
                        $r = $null; try { $r = Get-CodTrayRect } catch {}
                        $wIkonie = ($r -and $k[0] -ge $r[0] - 2 -and $k[0] -le $r[2] + 2 -and $k[1] -ge $r[1] - 2 -and $k[1] -le $r[3] + 2)
                        if (-not $wPanelu -and -not $wIkonie) { & $fadeOut }
                    }
                    $klikStan.prev = $w
                } catch {}
            })
            $klik.Start()
        }
        # Mysz nad panelem wstrzymuje zamykanie; po zjechaniu kursora zamyka się po 4 s
        $root.add_MouseEnter({ $timer.Stop(); $root.FindName('Bar').BeginAnimation([System.Windows.FrameworkElement]::WidthProperty, $null) })
        $root.add_MouseLeave({ $timer.Interval = [TimeSpan]::FromSeconds(4); $timer.Start() })
        if ($Odswiez) {
            $odsw = New-Object System.Windows.Threading.DispatcherTimer; $odsw.Interval = [TimeSpan]::FromSeconds(2)
            $odsw.add_Tick({ try { $nowyModel = & $Odswiez; if ($nowyModel) { Update-CodPanelCard $root $nowyModel } } catch {} })
            $odsw.Start()
        }
    }

    if ($nat -and -not $interaktywny) { $root.add_MouseLeftButtonUp({ & $fadeOut }) }   # v9: powiadomienie zamyka się kliknięciem (jak w Windows)
    if ($plynne) {   # v27: ruch dopiero po narysowaniu treści (zapas: 500 ms), wysokość po odświeżeniu trzyma się dołu ekranu
        $startR = { if ($ruchOkna.w -and -not $ruchOkna.start -and -not $script:panelZamykanie) { $ruchOkna.start = $true; & $drogaR; $ruchOkna.w.Animuj(1, $ruchOkna.droga, $script:PanelCzas.wejscie, $null) } }
        $win.add_ContentRendered($startR)
        $tR = New-Object System.Windows.Threading.DispatcherTimer; $tR.Interval = [TimeSpan]::FromMilliseconds(500); $tR.add_Tick({ param($s2, $e2) $s2.Stop(); if ($startR) { & $startR } }); $tR.Start()   # v32.1: zegar z argumentu – panel zamknięty przed 500 ms (dwuklik) kończył cały program
        $win.add_SizeChanged({ if ($ruchOkna.start -and -not $script:panelZamykanie) { $win.Top = [System.Windows.SystemParameters]::WorkArea.Bottom - $win.ActualHeight - 12 + $root.Margin.Bottom } })
    }
    $win.Show(); $timer.Start()
    [System.Windows.Threading.Dispatcher]::PushFrame($frame)
    foreach ($t in @($timer, $watch, $fgWatch, $odsw, $klik, $tR)) { if ($t) { $t.Stop() } }
    try { $root.FindName('Dot').BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null) } catch {}
}

# =====================================================================================================
# v14: zamykanie otwartego panelu drugim kliknięciem ikony
# =====================================================================================================
$script:CodPanelZamknij = $null
function Close-CodPanel { if ($script:CodPanelZamknij) { try { & $script:CodPanelZamknij } catch {}; return $true }; return $false }

# =====================================================================================================
# v14: podgląd parametrów po najechaniu na ikonę przy zegarze (jak w Lenovo Legion Toolkit)
# Okienko bez fokusu nad zegarem, odświeżane co 1 s; znika od razu po zejściu kursora z ikony (v16), przy otwarciu panelu
# i gdy gra jest na pierwszym planie. Model: @{ tytul; stan; stanTekst; sekcje = @( @{ n = 'GPU'; w = @( @{ l; v; u; st; p } ) } ); stopka }
# (p = 0–1 – pasek). Dane sprzętowe: CodGm.Podglad (CPU z GetSystemTimes, RAM, VRAM z NVML, ping w tle co 2 s, prostokąt ikony).
# =====================================================================================================
$podgladSrc = @'
using System; using System.Threading; using System.Runtime.InteropServices; using System.Net.NetworkInformation;
namespace CodGm {
public static class Podglad {
    [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
    [StructLayout(LayoutKind.Sequential)] class MEM { public uint len = 64; public uint load; public ulong tot, av, tpf, apf, tv, av2, ave; }
    [DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx([In, Out] MEM m);
    static long pi, pk, pu;
    public static double Cpu() {
        long i, k, u; if (!GetSystemTimes(out i, out k, out u)) return -1;
        long di = i - pi, dk = k - pk, du = u - pu; bool pierwszy = (pk == 0); pi = i; pk = k; pu = u;
        long tot = dk + du; if (pierwszy || tot <= 0) return -1;
        return Math.Max(0.0, Math.Min(100.0, (tot - di) * 100.0 / tot));
    }
    public static double[] Ram() { var m = new MEM(); if (!GlobalMemoryStatusEx(m)) return new double[] { -1, -1 }; return new double[] { (m.tot - m.av) / 1073741824.0, m.tot / 1073741824.0 }; }
    [StructLayout(LayoutKind.Sequential)] struct NvMem { public ulong total, free, used; }
    [DllImport("nvml.dll", EntryPoint = "nvmlInit_v2")] static extern int NvInit();
    [DllImport("nvml.dll", EntryPoint = "nvmlDeviceGetHandleByIndex_v2")] static extern int NvHandle(uint i, out IntPtr d);
    [DllImport("nvml.dll", EntryPoint = "nvmlDeviceGetMemoryInfo")] static extern int NvMemInfo(IntPtr d, out NvMem m);
    static IntPtr nvd = IntPtr.Zero; static bool nvProba;
    public static double[] Vram() {
        try {
            if (!nvProba) { nvProba = true; if (NvInit() == 0) { IntPtr d; if (NvHandle(0, out d) == 0) nvd = d; } }
            if (nvd == IntPtr.Zero) return new double[] { -1, -1 };
            NvMem m; if (NvMemInfo(nvd, out m) != 0) return new double[] { -1, -1 };
            return new double[] { m.used / 1073741824.0, m.total / 1073741824.0 };
        } catch { return new double[] { -1, -1 }; }
    }
    static Timer pt; static volatile int ms = -1; static string cel = "1.1.1.1"; static int zajety;
    public static int PingMs { get { return ms; } }
    public static void StartPing(string h) {
        if (!string.IsNullOrEmpty(h)) cel = h;
        if (pt != null) return;
        pt = new Timer(delegate(object o) {
            if (Interlocked.Exchange(ref zajety, 1) == 1) return;
            try { using (var p = new Ping()) { var r = p.Send(cel, 900); ms = (r.Status == IPStatus.Success) ? (int)r.RoundtripTime : -2; } }
            catch { ms = -2; }
            finally { Interlocked.Exchange(ref zajety, 0); }
        }, null, 0, 2000);
    }
    public static void StopPing() { if (pt != null) { pt.Dispose(); pt = null; } ms = -1; }
    [StructLayout(LayoutKind.Sequential)] struct NII { public int cb; public IntPtr hWnd; public uint uID; public Guid guid; }
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int L, T, R, B; }
    [DllImport("shell32.dll")] static extern int Shell_NotifyIconGetRect(ref NII id, out RECT r);
    public static int[] IkonaRect(IntPtr h, uint id) {
        var n = new NII(); n.cb = Marshal.SizeOf(typeof(NII)); n.hWnd = h; n.uID = id; RECT r;
        if (Shell_NotifyIconGetRect(ref n, out r) != 0) return null; return new int[] { r.L, r.T, r.R, r.B };
    }
    [StructLayout(LayoutKind.Sequential)] struct PT { public int X, Y; }
    [DllImport("user32.dll")] static extern bool GetCursorPos(out PT p);
    public static int[] Kursor() { PT p; GetCursorPos(out p); return new int[] { p.X, p.Y }; }
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int k);
    public static bool Wcisniety() { return (GetAsyncKeyState(1) & 0x8000) != 0 || (GetAsyncKeyState(2) & 0x8000) != 0 || (GetAsyncKeyState(4) & 0x8000) != 0; }   // v16: lewy, prawy albo środkowy przycisk myszy
}
}
'@
function Initialize-PodgladNat {
    if ('CodGm.Podglad' -as [type]) { return $true }
    try { if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'CodGm.Podglad' $podgladSrc) } } catch {}
    if (-not ('CodGm.Podglad' -as [type])) { try { Add-Type -TypeDefinition $podgladSrc -ErrorAction Stop } catch {} }
    return [bool]('CodGm.Podglad' -as [type])
}
$script:CodPodglad = $null; $script:CodPodgladModel = $null; $script:CodPodgladTray = $null; $script:CodPodgladWl = $true
$script:CodPodgladBudowa = $false; $script:CodPodgladOkna = New-Object System.Collections.ArrayList   # v15: blokada ponownego wejścia + wszystkie okienka
$script:CodPodgladBlokDo = [datetime]::MinValue   # v23: blokada podglądu (prawy klik, otwarte menu)
function Set-CodPodgladBlokada([double]$Sek) { $script:CodPodgladBlokDo = (Get-Date).AddSeconds($Sek); if ($Sek -gt 0) { try { Hide-CodPodglad } catch {} } }
function Test-CodPodgladBlokada { return ((Get-Date) -lt $script:CodPodgladBlokDo) }
function Register-CodPodglad($Tray, [scriptblock]$Model) {
    $script:CodPodgladTray = $Tray; $script:CodPodgladModel = $Model
    try { if (Get-Command Get-UstawieniaTrybu -ErrorAction SilentlyContinue) { $u = Get-UstawieniaTrybu; if ($null -ne $u.podgladIkony) { $script:CodPodgladWl = [bool]$u.podgladIkony } } } catch {}
    if ($script:CodPodgladWl) { try { $Tray.Text = '' } catch {} }   # natywny dymek nie zasłania podglądu
    $Tray.add_MouseMove({ if ($script:CodPodgladWl -and -not (Test-CodPodgladBlokada)) { try { Show-CodPodglad } catch {} } })
    $Tray.add_MouseDown({ param($s, $e) if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Right) { Set-CodPodgladBlokada 3 } })   # v23
    if ($Tray.ContextMenuStrip) {   # v23: menu otwarte – bez podglądu; po zamknięciu chwila przerwy (kursor zwykle jest jeszcze nad ikoną)
        $Tray.ContextMenuStrip.add_Opening({ Set-CodPodgladBlokada 86400 })
        $Tray.ContextMenuStrip.add_Closed({ $script:CodPodgladBlokDo = (Get-Date).AddSeconds(1.5) })
    }
}
function Get-CodTrayRect {
    try {
        $bf = [Reflection.BindingFlags]'NonPublic,Instance'
        $id = [uint32][System.Windows.Forms.NotifyIcon].GetField('id', $bf).GetValue($script:CodPodgladTray)
        $w = [System.Windows.Forms.NotifyIcon].GetField('window', $bf).GetValue($script:CodPodgladTray)
        return [CodGm.Podglad]::IkonaRect($w.Handle, $id)
    } catch { return $null }
}
function Test-CodGraNaWierzchu {
    try { $fp = [uint32]0; [void][HudNative]::GetWindowThreadProcessId([HudNative]::GetForegroundWindow(), [ref]$fp); $p = Get-Process -Id $fp -ErrorAction SilentlyContinue
          return [bool]($p -and @($(if ($codNames) { $codNames } else { @('cod', 'sp26-cod', 'cod25-cod', 'cod24-cod') })) -contains $p.ProcessName) } catch { return $false }
}
function New-CodPodgladTresc($M) {
    $bc = New-Object System.Windows.Media.BrushConverter
    $kol = { param($st) switch ($st) { 'ok' { '#6CCB5F' } 'warn' { '#FCE100' } 'crit' { '#FF99A4' } 'info' { '#60CDFF' } default { '#F2F2F2' } } }
    $sp = New-Object System.Windows.Controls.StackPanel
    # nagłówek: ikona, nazwa, plakietka stanu
    $h = New-Object System.Windows.Controls.Grid; $h.Margin = '0,0,0,8'
    foreach ($w in 'Auto', '*', 'Auto') { $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = $w; [void]$h.ColumnDefinitions.Add($cd) }
    $ik = New-Object System.Windows.Controls.Image; $ik.Width = 20; $ik.Height = 20; $ik.Margin = '0,0,8,0'; try { $ik.Source = Get-PanelIkona 40 $(if ($M.stan) { [string]$M.stan } else { 'ok' }) } catch {}
    [void]$h.Children.Add($ik)
    $tt = New-Object System.Windows.Controls.TextBlock; $tt.Text = [string]$M.tytul; $tt.FontFamily = $script:PanelFontDisplay; $tt.FontSize = 14; $tt.FontWeight = 'SemiBold'; $tt.Foreground = $bc.ConvertFrom('#F2F2F2'); $tt.VerticalAlignment = 'Center'
    if ([string]$M.tytul -eq 'COD Godmode') { $tt = New-PanelZnak 11.5; $tt.Margin = '2,0,0,0' }   # v26: znak słowny
    [System.Windows.Controls.Grid]::SetColumn($tt, 1); [void]$h.Children.Add($tt)
    if ($M.stanTekst) {
        $pb = New-Object System.Windows.Controls.Border; $pb.CornerRadius = 9; $pb.Padding = '8,2,8,2'; $pb.VerticalAlignment = 'Center'
        $c0 = [string](& $kol $M.stan); $pb.Background = ConvertTo-PanelBrush $c0 40
        $pt = New-Object System.Windows.Controls.TextBlock; $pt.Text = [string]$M.stanTekst; $pt.FontFamily = $script:PanelFontText; $pt.FontSize = 11.5; $pt.FontWeight = 'SemiBold'; $pt.Foreground = $bc.ConvertFrom($c0)
        $pb.Child = $pt; [System.Windows.Controls.Grid]::SetColumn($pb, 2); [void]$h.Children.Add($pb)
    }
    [void]$sp.Children.Add($h)
    foreach ($s in @($M.sekcje)) {
        if (-not $s) { continue }
        $sn = New-Object System.Windows.Controls.TextBlock; $sn.Text = ([string]$s.n).ToUpper(); $sn.FontFamily = $script:PanelFontText; $sn.FontSize = 10.5; $sn.FontWeight = 'SemiBold'
        $sn.Foreground = $bc.ConvertFrom('#99FFFFFF'); $sn.Margin = '0,6,0,3'; [void]$sp.Children.Add($sn)
        foreach ($r in @($s.w)) {
            if (-not $r) { continue }
            $g = New-Object System.Windows.Controls.Grid; $g.Margin = '0,1,0,1'
            foreach ($w in '108', '*', '64') { $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = $w; [void]$g.ColumnDefinitions.Add($cd) }
            $l = New-Object System.Windows.Controls.TextBlock; $l.Text = [string]$r.l; $l.FontFamily = $script:PanelFontText; $l.FontSize = 12.5; $l.Foreground = $bc.ConvertFrom('#C8FFFFFF'); $l.VerticalAlignment = 'Center'
            [void]$g.Children.Add($l)
            $v = New-Object System.Windows.Controls.TextBlock; $v.FontFamily = $script:PanelFontText; $v.FontSize = 12.5; $v.HorizontalAlignment = 'Right'; $v.VerticalAlignment = 'Center'; $v.Margin = '6,0,10,0'
            $r1 = New-Object System.Windows.Documents.Run([string]$r.v); $r1.FontWeight = 'SemiBold'; $r1.Foreground = $bc.ConvertFrom([string](& $kol $(if ([string]$r.st -eq 'ok') { '' } else { $r.st })));   # v26: kolor tylko przy uwadze
            [void]$v.Inlines.Add($r1)
            if ($r.u) { $r2 = New-Object System.Windows.Documents.Run(' ' + [string]$r.u); $r2.Foreground = $bc.ConvertFrom('#99FFFFFF'); $r2.FontSize = 11; [void]$v.Inlines.Add($r2) }
            $v.TextTrimming = 'CharacterEllipsis'; [System.Windows.Controls.Grid]::SetColumn($v, 1); [void]$g.Children.Add($v)
            if ($null -eq $r.p -or [double]$r.p -lt 0) { [System.Windows.Controls.Grid]::SetColumnSpan($v, 2); $v.Margin = '6,0,0,0' }   # v14: wiersz bez paska – wartość na całą szerokość
            if ($null -ne $r.p -and [double]$r.p -ge 0) {   # pasek 0–1
                $bg = New-Object System.Windows.Controls.Border; $bg.Height = 4; $bg.CornerRadius = 2; $bg.Background = ConvertTo-PanelBrush '#FFFFFF' 28; $bg.VerticalAlignment = 'Center'
                $fg = New-Object System.Windows.Controls.Border; $fg.Height = 4; $fg.CornerRadius = 2; $fg.HorizontalAlignment = 'Left'; $fg.Width = [Math]::Max(2, 64 * [Math]::Min(1, [double]$r.p))
                $fg.Background = $bc.ConvertFrom($(if ($r.st -and $r.st -ne 'ok') { [string](& $kol $r.st) } else { [string]$script:PanelAkcentSys.jasny2 }))
                $gg = New-Object System.Windows.Controls.Grid; [void]$gg.Children.Add($bg); [void]$gg.Children.Add($fg); [System.Windows.Controls.Grid]::SetColumn($gg, 2); [void]$g.Children.Add($gg)
            }
            [void]$sp.Children.Add($g)
        }
    }
    if ($M.stopka) { $st = New-Object System.Windows.Controls.TextBlock; $st.Text = (Tr ([string]$M.stopka)); $st.FontFamily = $script:PanelFontText; $st.FontSize = 11; $st.Foreground = $bc.ConvertFrom('#80FFFFFF'); $st.Margin = '0,8,0,0'; $st.TextWrapping = 'Wrap'; [void]$sp.Children.Add($st) }
    try { Convert-TrDrzewo $sp } catch {}   # v19: język
    return $sp
}
function Hide-CodPodglad {
    $p = $script:CodPodglad
    $script:CodPodglad = $null
    if ($p) { try { $p.timer.Stop() } catch {}; try { $p.win.Close() } catch {} }
    foreach ($w in @($script:CodPodgladOkna)) { try { if ($w.IsVisible -or $w.IsLoaded) { $w.Close() } } catch { try { $w.Hide() } catch {} } }   # v15: także okienka bez właściciela
    $script:CodPodgladOkna.Clear()
    if ('CodGm.Podglad' -as [type]) { try { [CodGm.Podglad]::StopPing() } catch {} }   # v24: bez cichego błędu, gdy podgląd jeszcze nie był użyty
}
function Show-CodPodglad([string]$RenderTo) {
    if (-not $RenderTo) {
        if (Test-CodPodgladBlokada) { return }   # v23: prawy klik / otwarte menu
        if ($script:CodPodglad) { $script:CodPodglad.ruch = Get-Date; return }
        if ($script:CodPodgladBudowa) { return }   # v15: okienko właśnie powstaje (ruch myszy w trakcie budowy)
        if ($script:CodPanelZamknij -or -not $script:CodPodgladModel) { return }   # otwarty panel – bez podglądu
        if (Test-CodGraNaWierzchu) { return }
        $script:CodPodgladBudowa = $true
        try { New-CodPodgladOkno } finally { $script:CodPodgladBudowa = $false }
        return
    }
    New-CodPodgladOkno -RenderTo $RenderTo
}
function New-CodPodgladOkno([string]$RenderTo) {
    if (-not $RenderTo -and $script:CodPodgladOkna.Count) { Hide-CodPodglad }   # v15: nigdy dwa okienka naraz
    if (-not (Initialize-PodgladNat)) { if (-not $RenderTo) { return } }
    try { if ($script:PodgladSekcje.siec -ne $false) { [CodGm.Podglad]::StartPing($null) }; if (-not $RenderTo) { [void][CodGm.Podglad]::Cpu() } } catch {}   # pierwszy pomiar CPU – wartość od drugiego odświeżenia; v17: bez pingu, gdy sieć ukryta
    $M = $null; try { $M = Select-PodgladSekcje (& $script:CodPodgladModel) } catch {}
    if (-not $M) { return }
    $border = New-Object System.Windows.Controls.Border; $border.Width = 300; $border.Padding = '14,12,14,12'; $border.CornerRadius = 8
    $border.BorderBrush = ConvertTo-PanelBrush '#FFFFFF' 34; $border.BorderThickness = 1
    $border.Child = New-CodPodgladTresc $M
    $ramka = $border
    if (Initialize-PanelChroma) {   # v27: ta sama obwódka co w panelach
        $ramka = New-Object System.Windows.Controls.Grid; [void]$ramka.Children.Add($border); $border.BorderBrush = [System.Windows.Media.Brushes]::Transparent
        [void](Set-PanelChroma $ramka $(if ($M.stan) { [string]$M.stan } else { 'ok' }) 8 -Ruch:(-not $RenderTo -and (Test-ChromaRuch)))
    } elseif ([int]$script:PanelChroma.sila -gt 0 -or @('warn', 'crit') -contains [string]$M.stan) { $border.BorderBrush = New-ChromaBrush $(if ($M.stan) { [string]$M.stan } else { 'ok' }); $border.BorderThickness = 1.4 }   # v26
    if ($RenderTo) {   # podgląd do PNG (test): tło jak tapeta + rozmyte szkło
        $bg = New-Object System.Windows.Controls.Grid; $gr = New-Object System.Windows.Media.LinearGradientBrush; $gr.StartPoint = '0,0'; $gr.EndPoint = '1,1'
        foreach ($s in @(@('#0E3A44', 0), @('#2A0C14', 0.55), @('#6E0E1A', 1))) { $gr.GradientStops.Add((New-Object System.Windows.Media.GradientStop([System.Windows.Media.ColorConverter]::ConvertFromString($s[0]), $s[1]))) }
        $bg.Background = $gr; $ramka.Margin = '24'; $border.Background = ConvertTo-PanelBrush '#18181A' ([Math]::Min(230, [int]$script:PanelTlo.alfa + 110)); [void]$bg.Children.Add($ramka)
        $bg.Measure([System.Windows.Size]::new([double]::PositiveInfinity, [double]::PositiveInfinity)); $bg.Arrange([System.Windows.Rect]::new($bg.DesiredSize)); $bg.UpdateLayout()
        $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap([int]($bg.ActualWidth * 2), [int]($bg.ActualHeight * 2), 192, 192, [System.Windows.Media.PixelFormats]::Pbgra32); $rtb.Render($bg)
        $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb)); $fs = [IO.File]::Create($RenderTo); $enc.Save($fs); $fs.Close()
        return
    }
    $win = New-Object System.Windows.Window
    $win.WindowStyle = 'None'; $win.ResizeMode = 'NoResize'; $win.Topmost = $true; $win.ShowInTaskbar = $false; $win.ShowActivated = $false; $win.Focusable = $false
    $win.SizeToContent = 'WidthAndHeight'; $win.WindowStartupLocation = 'Manual'; $win.Left = -10000; $win.Top = -10000
    $szklo = ($script:PanelStyl -eq 'natywny') -and (Initialize-PanelDwm)
    if ($szklo) { $win.AllowsTransparency = $false; $win.Background = [System.Windows.Media.Brushes]::Transparent }
    else { $win.AllowsTransparency = $true; $win.Background = [System.Windows.Media.Brushes]::Transparent; $border.Background = ConvertTo-PanelBrush '#1C1C1E' 240 }
    $win.Content = $ramka
    [void]$script:CodPodgladOkna.Add($win)   # v15
    $win.add_SourceInitialized({
        $hw = (New-Object System.Windows.Interop.WindowInteropHelper($win)).Handle
        $ex = [HudNative]::GetWindowLong($hw, -20); [void][HudNative]::SetWindowLong($hw, -20, ($ex -bor 0x08000000 -bor 0x00000080 -bor 0x00000020))   # bez fokusu, bez paska zadań, przepuszcza mysz
        if ($szklo) {
            try {
                ([System.Windows.Interop.HwndSource]::FromHwnd($hw)).CompositionTarget.BackgroundColor = [System.Windows.Media.Colors]::Transparent
                $ok = $false; try { $ok = ([PanelDwm]::Szklo($hw, (Get-PanelSzkloAbgr)) -ne 0) } catch {}
                if (-not $ok -and [PanelDwm]::Ustaw($hw) -ne 0) { $border.Background = ConvertTo-PanelBrush '#1C1C1E' 240 }
            } catch { $border.Background = ConvertTo-PanelBrush '#1C1C1E' 240 }
        }
    })
    $win.Show()
    # pozycja: nad ikoną (środek okienka nad kursorem), w obszarze roboczym ekranu
    try {
        $wa = [System.Windows.SystemParameters]::WorkArea; $skala = [System.Windows.SystemParameters]::PrimaryScreenWidth / [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width
        $k = [CodGm.Podglad]::Kursor(); $x = $k[0] * $skala - $win.ActualWidth / 2
        $win.Left = [Math]::Max($wa.Left + 8, [Math]::Min($x, $wa.Right - $win.ActualWidth - 8)); $win.Top = $wa.Bottom - $win.ActualHeight - 10
    } catch { $wa = [System.Windows.SystemParameters]::WorkArea; $win.Left = $wa.Right - $win.ActualWidth - 12; $win.Top = $wa.Bottom - $win.ActualHeight - 10 }
    $script:CodPodglad = @{ win = $win; border = $border; ruch = (Get-Date); odsw = (Get-Date); poza = $null; timer = $null; rect = (Get-CodTrayRect) }
    # v16: znika od razu po zjechaniu kursorem z ikony – sprawdzenie co 50 ms (prostokąt ikony zapamiętany, w ticku tylko pozycja kursora),
    # bez zatrzymywania nad samym okienkiem (okienko leży nad ikoną i przepuszcza mysz, więc ruch w górę je trzymał)
    $tm = New-Object System.Windows.Threading.DispatcherTimer; $tm.Interval = [TimeSpan]::FromMilliseconds(50)
    $tm.add_Tick({
        $p = $script:CodPodglad; if (-not $p) { return }
        try {
            $k = [CodGm.Podglad]::Kursor(); $nad = $false
            $r = $p.rect; if (-not $r) { $r = Get-CodTrayRect; $p.rect = $r }
            if ($r) { $nad = ($k[0] -ge $r[0] - 1 -and $k[0] -le $r[2] + 1 -and $k[1] -ge $r[1] - 1 -and $k[1] -le $r[3] + 1) } else { $nad = (((Get-Date) - $p.ruch).TotalMilliseconds -lt 400) }
            if (-not $nad) { Hide-CodPodglad; return }   # v16: od razu
            if ($script:CodPanelZamknij -or (Test-CodGraNaWierzchu)) { Hide-CodPodglad; return }
            if (((Get-Date) - $p.odsw).TotalMilliseconds -ge 1000) {
                $p.odsw = Get-Date; $M2 = $null; try { $M2 = Select-PodgladSekcje (& $script:CodPodgladModel) } catch {}
                if ($M2) { $h0 = $p.win.ActualHeight; $p.border.Child = New-CodPodgladTresc $M2; $p.win.UpdateLayout(); if ($p.win.ActualHeight -ne $h0) { $p.win.Top = [System.Windows.SystemParameters]::WorkArea.Bottom - $p.win.ActualHeight - 10 } }
            }
        } catch { Hide-CodPodglad }
    })
    $script:CodPodglad.timer = $tm; $tm.Start()
}
# Wiersze sprzętowe do podglądu (wspólne): GPU z NVML (Read-GpuNow, gdy telemetria działa), CPU z GetSystemTimes, RAM, VRAM, ping w tle
function Get-CodPodgladSprzet {
    $sek = @()
    $gpu = $null; try { if (Get-Command Start-GpuTelemetry -ErrorAction SilentlyContinue) { if (Start-GpuTelemetry) { if (Get-Command Read-GpuSurowy -ErrorAction SilentlyContinue) { $gpu = Read-GpuSurowy } else { $gpu = [CodNvml]::Read() } } } } catch {}   # v20: NVML albo Windows (AMD / Intel); v15: Start-GpuTelemetry nie kompiluje (DLL) i po błędzie czeka 60 s
    $vr = @(-1, -1); try { if (Get-Command Get-VramKarty -ErrorAction SilentlyContinue) { $vr = Get-VramKarty } else { $vr = [CodGm.Podglad]::Vram() } } catch {}   # v20
    $w = @()
    if ($gpu -and $gpu[3] -ge 0) { $w += @{ l = 'Obciążenie'; v = [string][int]$gpu[3]; u = '%'; st = 'ok'; p = $gpu[3] / 100.0 } }
    if ($gpu -and $gpu[0] -ge 0) { $w += @{ l = 'Temperatura'; v = [string][int]$gpu[0]; u = '°C'; st = $(if ($gpu[0] -ge 87) { 'warn' } else { 'ok' }); p = $gpu[0] / 100.0 } }
    if ($gpu -and $gpu[1] -ge 0) { $w += @{ l = 'Moc'; v = [string][int]$gpu[1]; u = 'W'; st = 'ok'; p = $gpu[1] / 175.0 } }
    if ($gpu -and $gpu[2] -ge 0) { $w += @{ l = 'Zegar'; v = [string][int]$gpu[2]; u = 'MHz'; st = 'ok'; p = $null } }
    if ($vr[1] -gt 0) { $w += @{ l = 'Pamięć'; v = ('{0:0.0} / {1:0}' -f $vr[0], $vr[1]).Replace('.', ','); u = 'GB'; st = $(if ($vr[0] / $vr[1] -ge 0.95) { 'warn' } else { 'ok' }); p = $vr[0] / $vr[1] } }
    if ($w.Count) { $sek += @{ n = 'Karta graficzna'; w = $w } }
    $w = @()
    $cpu = -1; try { $cpu = [CodGm.Podglad]::Cpu() } catch {}
    if ($cpu -ge 0) { $w += @{ l = 'Obciążenie'; v = [string][int]$cpu; u = '%'; st = 'ok'; p = $cpu / 100.0 } } else { $w += @{ l = 'Obciążenie'; v = '…'; u = ''; st = 'off'; p = $null } }
    $ram = @(-1, -1); try { $ram = [CodGm.Podglad]::Ram() } catch {}
    if ($ram[1] -gt 0) { $w += @{ l = 'Pamięć RAM'; v = ('{0:0.0} / {1:0}' -f $ram[0], $ram[1]).Replace('.', ','); u = 'GB'; st = 'ok'; p = $ram[0] / $ram[1] } }
    $sek += @{ n = 'Procesor'; w = $w }
    $pm = -1; try { $pm = [CodGm.Podglad]::PingMs } catch {}
    $sek += @{ n = 'Sieć'; w = @(@{ l = 'Ping'; v = $(if ($pm -ge 0) { [string]$pm } elseif ($pm -eq -2) { 'brak' } else { '…' }); u = $(if ($pm -ge 0) { 'ms' } else { '' }); st = $(if ($pm -eq -2) { 'crit' } elseif ($pm -gt 100) { 'warn' } elseif ($pm -ge 0) { 'ok' } else { 'off' }); p = $null }) }
    return $sek   # v14: bez przecinka – sekcje jako osobne elementy (z ,$sek @() dawało jedną sekcję z trzema nagłówkami)
}
