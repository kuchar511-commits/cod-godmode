# Hud_COD.ps1 – kompaktowe powiadomienie trybu gry (MW4 × Legion) w prawym dolnym rogu, nad zegarem.
# Okno bez fokusu, przezroczyste dla myszy, poza paskiem zadań; bez efektów rozmycia (lekkie dla GPU), zamyka się samo.
# Stany: ok = zielony (pulsuje), off = szary, warn = żółty, crit = czerwony.
# Autor: claude-opus-5-5, 24.10.2026 (v2)
# v3 (29.11.2026, COD Godmode): ikona przy zegarze = ikona gry z zainstalowanego cod.exe + kropka stanu w rogu (Get-CodExe, New-IkonaStanuGry).
# v8 (03.12.2026, 1.17.0): Get-CodExe – cod.exe z platformy gry (Steam, Battle.net, aplikacja Xbox – Get-CodPlatforma w Statystyki_COD.ps1).
# v7 (02.12.2026, 1.16.0): podpis „CALL OF DUTY // <nazwa komputera>” zamiast stałego „MODERN WARFARE 4 // LEGION PRO 7i”.
# v6 (29.11.2026, 1.9.0): HudNative kompilowany raz do DLL (szybszy start z Windows).
# v5 (29.11.2026, 1.8.1): nazwy procesów gry z jednej listy trybu gry ($codNames; wcześniej tu bez cod24-cod); UTF-8 z BOM i CRLF.
# v4 (29.11.2026, COD Godmode 1.8): w powiadomieniu ikona COD Godmode (złoty pocisk, ikony\godmode_64.png); ikona gry tylko jako zapas.

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml

$hudNativeSrc = @'
using System;
using System.Runtime.InteropServices;
public static class HudNative {
    [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
    [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern uint PrivateExtractIcons(string f, int idx, int cx, int cy, IntPtr[] ph, uint[] ids, uint n, uint flags);
    [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr h);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
}
'@
if (-not ('HudNative' -as [type])) {   # v6: kompilacja raz do DLL (Add-TypeCache z Statystyki) – szybszy start
    if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'HudNative' $hudNativeSrc) }
    if (-not ('HudNative' -as [type])) { Add-Type -TypeDefinition $hudNativeSrc }
}

$script:HudColors = @{ ok = '#2EE66B'; off = '#9AA0A6'; warn = '#FFC400'; crit = '#FF3B30' }

# v3: cod.exe z instalacji Steam (domyślna biblioteka albo inna z libraryfolders.vdf); $null = gra niezainstalowana
function Get-CodExe {
    try { if (Get-Command Get-CodPlatforma -ErrorAction SilentlyContinue) { $x = [string](Get-CodPlatforma).exe; if ($x -and (Test-Path $x)) { return $x } } } catch {}   # v8
    $p = 'C:\Program Files (x86)\Steam\steamapps\common\Call of Duty HQ\cod.exe'
    if (Test-Path $p) { return $p }
    try {
        $st = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath -replace '/', '\'
        $bib = @($st) + @([regex]::Matches([IO.File]::ReadAllText((Join-Path $st 'steamapps\libraryfolders.vdf')), '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' })
        foreach ($b in $bib) { $k = Join-Path $b 'steamapps\common\Call of Duty HQ\cod.exe'; if (Test-Path $k) { return $k } }
    } catch {}
    return $null
}
# v3: ikona przy zegarze – ikona gry (z pliku gry, rysowana w rozmiarze ikon zasobnika) + kropka stanu w prawym dolnym rogu.
# Uchwyt ikony zostaje na cały czas działania programu (4 ikony na proces). $null = brak ikony gry → plik .ico jako zapas.
function New-IkonaStanuGry([string]$Exe, [string]$Kolor) {
    if (-not $Exe -or -not (Test-Path $Exe)) { return $null }
    try {
        Add-Type -AssemblyName System.Drawing, System.Windows.Forms
        $sz = [System.Windows.Forms.SystemInformation]::SmallIconSize.Width; if ($sz -lt 16) { $sz = 16 }
        $h = New-Object IntPtr[] 1; $ids = New-Object uint32[] 1
        $n = [HudNative]::PrivateExtractIcons($Exe, 0, 256, 256, $h, $ids, 1, 0)
        if ($n -le 0 -or $h[0] -eq [IntPtr]::Zero) { return $null }
        $src = [System.Drawing.Icon]::FromHandle($h[0]).ToBitmap(); [void][HudNative]::DestroyIcon($h[0])
        $bmp = New-Object System.Drawing.Bitmap($sz, $sz, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'
        $g.DrawImage($src, 0, 0, $sz, $sz)
        if ($Kolor) {
            $d = [double][Math]::Round($sz * 0.5); $x = $sz - $d; $y = $sz - $d
            $g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 14, 14, 14))), [single]($x - 0.5), [single]($y - 0.5), [single]($d + 0.5), [single]($d + 0.5))   # obwódka – kropka czytelna na każdym tle
            $g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($Kolor))), [single]($x + 1), [single]($y + 1), [single]($d - 2.5), [single]($d - 2.5))
        }
        $g.Dispose(); $src.Dispose()
        return [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
    } catch { return $null }
}
function Get-HudIcon([string]$exe, [int]$size = 64) {
    try {
        $h = New-Object IntPtr[] 1; $ids = New-Object uint32[] 1
        $n = [HudNative]::PrivateExtractIcons($exe, 0, $size, $size, $h, $ids, 1, 0)
        if ($n -gt 0 -and $h[0] -ne [IntPtr]::Zero) {
            $src = [System.Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($h[0], [System.Windows.Int32Rect]::Empty, [System.Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
            [void][HudNative]::DestroyIcon($h[0]); $src.Freeze(); return $src
        }
    } catch {}
    return $null
}

function New-HudCard {
    param([string]$Title, [string]$Chip, [string]$State, [object[]]$Lines, [string]$Footer, [string]$IconExe)
    $c = $script:HudColors[$State]; if (-not $c) { $c = $script:HudColors.ok }
    $cA = '#33' + $c.Substring(1); $cB = '#66' + $c.Substring(1)
    $hudPodpis = 'CALL OF DUTY'; try { if (Get-Command Get-NazwaKomputera -ErrorAction SilentlyContinue) { $hudPodpis += '  //  ' + ([string](Get-NazwaKomputera)).ToUpper() } } catch {}   # v7
    $hudPodpis = [System.Security.SecurityElement]::Escape($hudPodpis)
    $xaml = @"
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
  <Grid.RenderTransform><TranslateTransform x:Name="Slide" X="40"/></Grid.RenderTransform>
  <Border Width="380" CornerRadius="6" Background="#D90B0C0E" BorderBrush="$cB" BorderThickness="1" ClipToBounds="True">
    <Grid>
      <Rectangle Opacity="0.05">
        <Rectangle.Fill>
          <DrawingBrush TileMode="Tile" Viewport="0,0,3,3" ViewportUnits="Absolute">
            <DrawingBrush.Drawing><GeometryDrawing Brush="White"><GeometryDrawing.Geometry><RectangleGeometry Rect="0,0,3,1"/></GeometryDrawing.Geometry></GeometryDrawing></DrawingBrush.Drawing>
          </DrawingBrush>
        </Rectangle.Fill>
      </Rectangle>
      <Border Width="3" HorizontalAlignment="Left" CornerRadius="5,0,0,5" Background="$c"/>
      <Path Data="M0,0 L10,0 L10,10" Stroke="$c" StrokeThickness="1.5" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,6,6,0" Opacity="0.8"/>
      <Path Data="M10,0 L10,10 L0,10" Stroke="$c" StrokeThickness="1.5" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,6,6" Opacity="0.8"/>
      <StackPanel Margin="16,13,18,12">
        <Grid>
          <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <Border Width="38" Height="38" Background="#14FFFFFF" CornerRadius="3" Margin="0,0,12,0">
            <Image x:Name="Icon" Width="34" Height="34" RenderOptions.BitmapScalingMode="HighQuality"/>
          </Border>
          <StackPanel Grid.Column="1" VerticalAlignment="Center">
            <TextBlock Text="$Title" FontFamily="Bahnschrift" FontWeight="Bold" FontStretch="Condensed" FontSize="20" Foreground="#F5F5F5"/>
            <TextBlock Text="$hudPodpis" FontFamily="Bahnschrift" FontStretch="SemiCondensed" FontSize="10.5" Foreground="#8A9099" Margin="1,0,0,0"/>
          </StackPanel>
          <Border x:Name="Chip" Grid.Column="2" VerticalAlignment="Center" Padding="8,3,9,4" CornerRadius="3" Background="$cA" BorderBrush="$c" BorderThickness="1" Margin="0,0,6,0">
            <StackPanel Orientation="Horizontal">
              <Ellipse Width="7" Height="7" Fill="$c" VerticalAlignment="Center" Margin="0,1,6,0"/>
              <TextBlock x:Name="ChipText" FontFamily="Bahnschrift" FontWeight="Bold" FontStretch="Condensed" FontSize="12.5" Foreground="$c"/>
            </StackPanel>
          </Border>
        </Grid>
        <Rectangle Height="1" Margin="0,10,0,6">
          <Rectangle.Fill>
            <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
              <GradientStop Color="$c" Offset="0"/><GradientStop Color="$cA" Offset="0.6"/><GradientStop Color="#00000000" Offset="1"/>
            </LinearGradientBrush>
          </Rectangle.Fill>
        </Rectangle>
        <StackPanel x:Name="LinesPanel"/>
        <Grid Margin="0,8,0,0">
          <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
          <TextBlock x:Name="Footer" FontFamily="Bahnschrift" FontWeight="SemiBold" FontStretch="Condensed" FontSize="10.5" Foreground="#8A9099" VerticalAlignment="Center" Margin="0,0,10,0"/>
          <Grid Grid.Column="1" Height="2" VerticalAlignment="Center">
            <Rectangle Fill="#1AFFFFFF"/>
            <Rectangle x:Name="Bar" HorizontalAlignment="Left" Width="0" Fill="$c"/>
          </Grid>
        </Grid>
      </StackPanel>
    </Grid>
  </Border>
</Grid>
"@
    $root = [System.Windows.Markup.XamlReader]::Parse($xaml)
    $bc = New-Object System.Windows.Media.BrushConverter
    $img = $null
    try { $ip = Join-Path $PSScriptRoot 'ikony\godmode_64.png'; if (Test-Path $ip) { $img = New-Object System.Windows.Media.Imaging.BitmapImage; $img.BeginInit(); $img.UriSource = New-Object Uri $ip; $img.CacheOption = 'OnLoad'; $img.EndInit(); $img.Freeze() } } catch { $img = $null }   # v4
    if (-not $img) { $img = Get-HudIcon $IconExe 64 }
    if ($img) { $root.FindName('Icon').Source = $img }
    $root.FindName('ChipText').Text = $Chip
    $root.FindName('Footer').Text = $Footer
    $dotBrush = [System.Windows.Markup.XamlReader]::Parse('<DrawingBrush xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" TileMode="Tile" Viewport="0,0,3,1" ViewportUnits="Absolute"><DrawingBrush.Drawing><GeometryDrawing Brush="#33FFFFFF"><GeometryDrawing.Geometry><RectangleGeometry Rect="0,0,1,1"/></GeometryDrawing.Geometry></GeometryDrawing></DrawingBrush.Drawing></DrawingBrush>')
    $panel = $root.FindName('LinesPanel')
    foreach ($l in $Lines) {
        $label = [string]$l[0]; $value = [string]$l[1]; $st = if ($l.Count -gt 2) { [string]$l[2] } else { 'ok' }
        $valCol = switch ($st) { 'warn' { $script:HudColors.warn } 'crit' { $script:HudColors.crit } 'dim' { '#8A9099' } default { '#F0F0F0' } }
        $g = New-Object System.Windows.Controls.Grid
        $g.Margin = '0,2,0,2'; $g.Opacity = 0
        $g.RenderTransform = New-Object System.Windows.Media.TranslateTransform(-8, 0)
        foreach ($w in 'Auto','*','Auto') { $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = $w; [void]$g.ColumnDefinitions.Add($cd) }
        $t1 = New-Object System.Windows.Controls.TextBlock
        $t1.Text = $label; $t1.FontFamily = 'Cascadia Mono, Consolas'; $t1.FontSize = 10.5; $t1.Foreground = $bc.ConvertFrom('#AEB4BC'); $t1.VerticalAlignment = 'Center'
        $dots = New-Object System.Windows.Shapes.Rectangle
        $dots.Height = 1; $dots.VerticalAlignment = 'Center'; $dots.Margin = '8,2,8,0'; $dots.Fill = $dotBrush
        $t2 = New-Object System.Windows.Controls.TextBlock
        $t2.Text = $value; $t2.FontFamily = 'Bahnschrift'; $t2.FontWeight = 'SemiBold'; $t2.FontStretch = 'SemiCondensed'; $t2.FontSize = 12
        $t2.Foreground = $bc.ConvertFrom($valCol); $t2.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($dots, 1); [System.Windows.Controls.Grid]::SetColumn($t2, 2)
        [void]$g.Children.Add($t1); [void]$g.Children.Add($dots); [void]$g.Children.Add($t2)
        [void]$panel.Children.Add($g)
    }
    try { if (Get-Command Convert-TrDrzewo -ErrorAction SilentlyContinue) { Convert-TrDrzewo $root } } catch {}   # v7: język
    return $root
}

function Show-CodHud {
    param(
        [string]$Title = 'TRYB GRY',
        [string]$Chip = 'AKTYWNY',
        [ValidateSet('ok','off','warn','crit')][string]$State = 'ok',
        [object[]]$Lines = @(),
        [string]$Footer = '',
        [double]$Seconds = 5,
        [switch]$CloseOnGameWindow,      # zamknij wcześniej, gdy pojawi się okno gry (nic nie nachodzi na grę)
        [switch]$CloseWhenGameForeground, # zamknij od razu, gdy gra wróci na pierwszy plan (podgląd statusu w trakcie gry)
        [object]$AnchorRightPx = $null,  # prawa krawędź karty w pikselach ekranu (np. lewa krawędź menu w zasobniku)
        [string]$IconExe = 'C:\Program Files (x86)\Steam\steamapps\common\Call of Duty HQ\cod.exe',
        [string]$RenderTo
    )
    $root = New-HudCard -Title $Title -Chip $Chip -State $State -Lines $Lines -Footer $Footer -IconExe $IconExe

    if ($RenderTo) {
        $root.RenderTransform.X = 0; $root.FindName('Bar').Width = 150
        foreach ($ch in $root.FindName('LinesPanel').Children) { $ch.Opacity = 1; $ch.RenderTransform.X = 0 }
        $bg = New-Object System.Windows.Controls.Grid
        $bg.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFrom('#2A1218'); $bg.Opacity = 1
        $root.Margin = '24'; $root.Opacity = 0.96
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

    $win = New-Object System.Windows.Window
    $win.WindowStyle = 'None'; $win.AllowsTransparency = $true; $win.Background = [System.Windows.Media.Brushes]::Transparent
    $win.Topmost = $true; $win.ShowInTaskbar = $false; $win.ShowActivated = $false; $win.Focusable = $false
    $win.IsHitTestVisible = $false; $win.SizeToContent = 'WidthAndHeight'; $win.Opacity = 0
    $win.WindowStartupLocation = 'Manual'; $win.Left = -10000; $win.Top = -10000
    $win.Content = $root

    $win.add_SourceInitialized({
        $hwnd = (New-Object System.Windows.Interop.WindowInteropHelper($win)).Handle
        $ex = [HudNative]::GetWindowLong($hwnd, -20)
        [void][HudNative]::SetWindowLong($hwnd, -20, ($ex -bor 0x08000000 -bor 0x00000080 -bor 0x00000020))  # NOACTIVATE | TOOLWINDOW | TRANSPARENT
    })

    $frame = New-Object System.Windows.Threading.DispatcherFrame
    $script:hudClosing = $false
    $win.add_Closed({ $frame.Continue = $false })

    $fadeOut = {
        if ($script:hudClosing) { return }
        $script:hudClosing = $true
        if ($timer) { $timer.Stop() }
        if ($watch) { $watch.Stop() }
        if ($fgWatch) { $fgWatch.Stop() }
        $out = New-Object System.Windows.Media.Animation.DoubleAnimation(0.95, 0, [System.Windows.Duration][TimeSpan]::FromMilliseconds(320))
        $out.add_Completed({ $win.Close() })
        $win.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $out)
        $root.RenderTransform.BeginAnimation([System.Windows.Media.TranslateTransform]::XProperty, (New-Object System.Windows.Media.Animation.DoubleAnimation(0, 30, [System.Windows.Duration][TimeSpan]::FromMilliseconds(320))))
    }

    $win.add_Loaded({
        $wa = [System.Windows.SystemParameters]::WorkArea
        $win.Left = $wa.Right - $win.ActualWidth - 12
        $win.Top  = $wa.Bottom - $win.ActualHeight - 12
        if ($AnchorRightPx -ne $null) {
            $scale = 1.0
            try { $src = [System.Windows.PresentationSource]::FromVisual($win); if ($src) { $scale = $src.CompositionTarget.TransformFromDevice.M11 } } catch {}
            $left = ([double]$AnchorRightPx * $scale) - 10 - $win.ActualWidth
            if ($left -ge ($wa.Left + 8)) { $win.Left = $left }
        }
        $ease = New-Object System.Windows.Media.Animation.CubicEase; $ease.EasingMode = 'EaseOut'
        $a1 = New-Object System.Windows.Media.Animation.DoubleAnimation(0, 0.95, [System.Windows.Duration][TimeSpan]::FromMilliseconds(220))
        $win.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $a1)
        $a2 = New-Object System.Windows.Media.Animation.DoubleAnimation(40, 0, [System.Windows.Duration][TimeSpan]::FromMilliseconds(380)); $a2.EasingFunction = $ease
        $root.RenderTransform.BeginAnimation([System.Windows.Media.TranslateTransform]::XProperty, $a2)
        $i = 0
        foreach ($ch in $root.FindName('LinesPanel').Children) {
            $o = New-Object System.Windows.Media.Animation.DoubleAnimation(0, 1, [System.Windows.Duration][TimeSpan]::FromMilliseconds(200)); $o.BeginTime = [TimeSpan]::FromMilliseconds(250 + $i * 110)
            $ch.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $o)
            $x = New-Object System.Windows.Media.Animation.DoubleAnimation(-8, 0, [System.Windows.Duration][TimeSpan]::FromMilliseconds(240)); $x.BeginTime = $o.BeginTime; $x.EasingFunction = $ease
            $ch.RenderTransform.BeginAnimation([System.Windows.Media.TranslateTransform]::XProperty, $x)
            $i++
        }
        $bar = $root.FindName('Bar')
        $b = New-Object System.Windows.Media.Animation.DoubleAnimation(0, $bar.Parent.ActualWidth, [System.Windows.Duration][TimeSpan]::FromSeconds([Math]::Max(1, $Seconds - 0.4)))
        $bar.BeginAnimation([System.Windows.FrameworkElement]::WidthProperty, $b)
        $p = New-Object System.Windows.Media.Animation.DoubleAnimation(1, 0.35, [System.Windows.Duration][TimeSpan]::FromMilliseconds(650))
        $p.AutoReverse = $true; $p.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
        $root.FindName('Chip').BeginAnimation([System.Windows.UIElement]::OpacityProperty, $p)
    })

    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromSeconds($Seconds)
    $timer.add_Tick({ $timer.Stop(); & $fadeOut })

    if ($CloseOnGameWindow) {
        $watch = New-Object System.Windows.Threading.DispatcherTimer
        $watch.Interval = [TimeSpan]::FromMilliseconds(300)
        $watch.add_Tick({
            $g = Get-Process -Name $(if ($codNames) { $codNames } else { @('cod', 'sp26-cod', 'cod25-cod', 'cod24-cod') }) -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }   # v5: + cod24-cod (lista z trybu gry)
            if ($g) { $watch.Stop(); & $fadeOut }
        })
        $watch.Start()
    }

    if ($CloseWhenGameForeground) {
        $fgWatch = New-Object System.Windows.Threading.DispatcherTimer
        $fgWatch.Interval = [TimeSpan]::FromMilliseconds(250)
        $fgWatch.add_Tick({
            try {
                $fpid = [uint32]0
                [void][HudNative]::GetWindowThreadProcessId([HudNative]::GetForegroundWindow(), [ref]$fpid)
                $fp = Get-Process -Id $fpid -ErrorAction SilentlyContinue
                if ($fp -and @($(if ($codNames) { $codNames } else { @('cod', 'sp26-cod', 'cod25-cod', 'cod24-cod') })) -contains $fp.ProcessName) { $fgWatch.Stop(); & $fadeOut }
            } catch {}
        })
        $fgWatch.Start()
    }

    $win.Show(); $timer.Start()
    [System.Windows.Threading.Dispatcher]::PushFrame($frame)
    # Sprzątanie: żaden timer ani animacja nie może odpalić się po zamknięciu powiadomienia
    $timer.Stop()
    if ($watch) { $watch.Stop() }
    if ($fgWatch) { $fgWatch.Stop() }
    try { $root.FindName('Chip').BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null) } catch {}
}
