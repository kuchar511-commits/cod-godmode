// Okna przy zegarze: panel (szkło, wjazd z prawej, znika po kliknięciu obok) i podgląd po najechaniu na ikonę. Żadne nie zabiera fokusu.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using Steadyframe.Core;

namespace Steadyframe.Okna
{
    public static class SystemWin
    {
        [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i); [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr h, int i, int v);
        [StructLayout(LayoutKind.Sequential)] struct Pt { public int X, Y; } [DllImport("user32.dll")] static extern bool GetCursorPos(out Pt p); [DllImport("user32.dll")] static extern short GetAsyncKeyState(int k);
        [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid); [DllImport("psapi.dll")] static extern bool EmptyWorkingSet(IntPtr h);
        [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long wolne, out long jadro, out long uzytk);
        [StructLayout(LayoutKind.Sequential)] class Pamiec { public uint Dl = 64, Obc; public ulong Razem, Wolne, A, B, C, D, E; } [DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx([In, Out] Pamiec m);
        public static void BezFokusu(IntPtr h, bool przepuscMysz) { SetWindowLong(h, -20, GetWindowLong(h, -20) | 0x08000000 | 0x80 | (przepuscMysz ? 0x20 : 0)); }   // NOACTIVATE | TOOLWINDOW | TRANSPARENT
        public static Point Kursor() { Pt p; GetCursorPos(out p); return new Point(p.X, p.Y); }
        public static bool Wcisniety() { return GetAsyncKeyState(1) < 0 || GetAsyncKeyState(2) < 0 || GetAsyncKeyState(4) < 0; }
        public static bool GraNaWierzchu() { uint pid; GetWindowThreadProcessId(GetForegroundWindow(), out pid); try { using (System.Diagnostics.Process p = System.Diagnostics.Process.GetProcessById((int)pid)) return Gra(p.ProcessName); } catch (ArgumentException) { return false; } catch (InvalidOperationException) { return false; } }
        static readonly string[] Nazwy = { "cod", "sp26-cod", "cod25-cod", "cod24-cod" }; static bool Gra(string n) { return Nazwy.Contains(n, StringComparer.OrdinalIgnoreCase); }
        public static bool GraDziala() { return Procesy.Lista(Nazwy).Count > 0; }   // jedna migawka, bez otwierania procesów
        static long pw, pc; public static double Procesor() { long w, j, u; if (!GetSystemTimes(out w, out j, out u)) return -1; long dw = w - pw, dc = j + u - pc; bool raz = pc == 0; pw = w; pc = j + u; return raz || dc <= 0 ? -1 : Math.Max(0, Math.Min(100, (dc - dw) * 100.0 / dc)); }
        public static double[] Ram() { Pamiec m = new Pamiec(); return GlobalMemoryStatusEx(m) ? new[] { (m.Razem - m.Wolne) / 1073741824.0, m.Razem / 1073741824.0 } : new double[] { -1, -1 }; }
        static int oddaje;
        /// <summary>W tle: czekanie na sprzątanie obiektów potrafi trwać tyle, ile żyje wątek trybu gry (obiekty COM), więc nigdy na wątku okien.</summary>
        public static void OddajPamiec() { if (System.Threading.Interlocked.Exchange(ref oddaje, 1) != 0) return; System.Threading.Tasks.Task.Factory.StartNew(delegate { try { OddajTeraz(); } finally { oddaje = 0; } }, System.Threading.CancellationToken.None, System.Threading.Tasks.TaskCreationOptions.LongRunning, System.Threading.Tasks.TaskScheduler.Default); }
        static void OddajTeraz() { GC.Collect(); GC.WaitForPendingFinalizers(); GC.Collect(); using (System.Diagnostics.Process p = System.Diagnostics.Process.GetCurrentProcess()) EmptyWorkingSet(p.Handle); }
        static DispatcherTimer sprzatanie;
        /// <summary>2 s po zamknięciu okna: animacje WPF zamkniętych okien liczą się w tle, dopóki pamięć nie zostanie zwolniona (ok. 2% rdzenia).</summary>
        public static void SprzatajPoOknie() { if (sprzatanie == null) { sprzatanie = new DispatcherTimer { Interval = TimeSpan.FromSeconds(2) }; sprzatanie.Tick += delegate { if (PanelOkno.Otwarty || PodgladOkno.Widoczny) return; sprzatanie.Stop(); OddajPamiec(); }; } sprzatanie.Stop(); sprzatanie.Start(); }
        /// <summary>Szkło w tle okna; false = brak efektu (wtedy tło jednolite).</summary>
        public static bool Szklo(IntPtr h, Wyglad w) { HwndSource.FromHwnd(h).CompositionTarget.BackgroundColor = Colors.Transparent; return (w.Tlo == "szklo" && PanelDwm.Szklo(h, w.SzkloAbgr) != 0) || PanelDwm.Ustaw(h) == 0; }
        /// <summary>Piksele ekranu → jednostki WPF.</summary>
        public static double Skala(Visual v) { PresentationSource s = PresentationSource.FromVisual(v); return s != null ? s.CompositionTarget.TransformFromDevice.M11 : 1; }

        public static void DoPng(FrameworkElement el, double margines, string plik)
        {
            LinearGradientBrush g = new LinearGradientBrush { StartPoint = new Point(0, 0), EndPoint = new Point(1, 1) }; g.GradientStops.Add(new GradientStop(Styl.Kolor("#0E3A44"), 0)); g.GradientStops.Add(new GradientStop(Styl.Kolor("#2A0C14"), 0.55)); g.GradientStops.Add(new GradientStop(Styl.Kolor("#6E0E1A"), 1));
            Grid t = new Grid { Background = g }; el.Margin = new Thickness(margines); t.Children.Add(el); t.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity)); t.Arrange(new Rect(t.DesiredSize)); t.UpdateLayout(); RenderTargetBitmap b = new RenderTargetBitmap((int)Math.Round(t.ActualWidth * 2), (int)Math.Round(t.ActualHeight * 2), 192, 192, PixelFormats.Pbgra32); b.Render(t); KartaSesjiObraz.Zapisz(b, plik);
        }
    }

    public sealed class PanelOkno
    {
        const double CzasWjazdu = 420, CzasZjazdu = 320; static PanelOkno otwarty; public static bool Otwarty { get { return otwarty != null; } } public static bool ZamknijOtwarty() { if (otwarty == null) return false; otwarty.Zamknij(null); return true; }
        readonly Window win; public readonly PanelKarta Karta; /// <summary>Panel znika sam, gdy warunek się spełni (okno gry na ekranie).</summary>
        public Func<bool> ZamknijGdy; int takt; readonly DispatcherTimer koniec, odswiez, klik; Wejscie ruch; bool wRuchu, zamykanie, bylWcisniety = true; int droga; readonly Func<Rect?> ikona; readonly Action<string> akcja; public double[] KlatkiRuchu { get { return ruch != null ? ruch.Klatki : new double[0]; } } string poZamknieciu;

        public PanelOkno(ModelPanelu m, IList<Przycisk> przyciski, Marka mk, Jezyk j, Wyglad w, bool ruchChromy, double sekundy, Func<ModelPanelu> nowyModel, Func<Rect?> prostokatIkony, Action<string> wykonaj)
        {
            ikona = prostokatIkony; akcja = wykonaj; Karta = new PanelKarta(m, przyciski, mk, j, w, ruchChromy); Grid root = Karta.Root; ((TranslateTransform)root.RenderTransform).X = 0;
            win = new Window { WindowStyle = WindowStyle.None, AllowsTransparency = w.Przejrzysty, ResizeMode = ResizeMode.NoResize, Background = Brushes.Transparent, Topmost = true, ShowInTaskbar = false, ShowActivated = false, Focusable = false, SizeToContent = SizeToContent.WidthAndHeight, WindowStartupLocation = WindowStartupLocation.Manual, Left = -10000, Top = -10000, Content = root }; if (w.Przejrzysty) root.Margin = new Thickness(10);
            win.SourceInitialized += delegate { IntPtr h = new WindowInteropHelper(win).Handle; SystemWin.BezFokusu(h, false); ruch = new Wejscie(h); if (!w.Przejrzysty && !SystemWin.Szklo(h, w)) ((Border)root.FindName("Tlo")).Background = Styl.P("#202020", 245); };
            win.Loaded += delegate { Rect wa = SystemParameters.WorkArea; win.Left = wa.Right - win.ActualWidth - 12 + root.Margin.Right; win.Top = wa.Bottom - win.ActualHeight - 12 + root.Margin.Bottom; DoubleAnimation p = new DoubleAnimation(1, 0.35, TimeSpan.FromMilliseconds(700)) { AutoReverse = true, RepeatBehavior = RepeatBehavior.Forever }; Timeline.SetDesiredFrameRate(p, 30); ((UIElement)root.FindName("Dot")).BeginAnimation(UIElement.OpacityProperty, p); };
            win.ContentRendered += delegate { Wjedz(); }; win.SizeChanged += delegate { if (wRuchu && !zamykanie) win.Top = SystemParameters.WorkArea.Bottom - win.ActualHeight - 12 + root.Margin.Bottom; };
            koniec = new DispatcherTimer { Interval = TimeSpan.FromSeconds(sekundy) }; koniec.Tick += delegate { Zamknij(null); }; root.MouseEnter += delegate { koniec.Stop(); }; root.MouseLeave += delegate { if (zamykanie) return; koniec.Interval = TimeSpan.FromSeconds(4); koniec.Start(); };
            odswiez = new DispatcherTimer { Interval = TimeSpan.FromSeconds(2) }; odswiez.Tick += delegate { if (nowyModel != null) Karta.Odswiez(nowyModel()); }; klik = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(50) }; klik.Tick += delegate { SprawdzKlik(); };
            foreach (Button b in Karta.Przyciski) { Button q = b; Przycisk p = (Przycisk)b.Tag; Potwierdzenie z = new Potwierdzenie(b, p.T, p.Potw, j); q.Click += delegate { if (z.Zgoda()) Zamknij(p.Akcja); }; } ((Button)root.FindName("Zamknij")).Click += delegate { Zamknij(null); };
            if (Karta.Przyciski.Count == 0) { root.MouseLeftButtonUp += delegate { Zamknij(null); }; win.Loaded += delegate { Border b = (Border)root.FindName("Bar"); DoubleAnimation a = new DoubleAnimation(0, ((FrameworkElement)b.Parent).ActualWidth, TimeSpan.FromSeconds(Math.Max(1, sekundy - 0.3))); Timeline.SetDesiredFrameRate(a, 60); b.BeginAnimation(FrameworkElement.WidthProperty, a); }; }   // powiadomienie: kliknięcie zamyka, pasek pokazuje czas
        }
        public void Pokaz() { if (otwarty != null) otwarty.Zamknij(null); PodgladOkno.Schowaj(); otwarty = this; win.Show(); koniec.Start(); odswiez.Start(); klik.Start(); DispatcherTimer z = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(500) }; z.Tick += delegate { z.Stop(); Wjedz(); }; z.Start(); }
        void Droga()   // do prawej krawędzi ekranu; drugi ekran po prawej – tylko krótkie przesunięcie
        {
            droga = 24; System.Drawing.Rectangle e = System.Windows.Forms.Screen.FromHandle(new WindowInteropHelper(win).Handle).Bounds; if (!System.Windows.Forms.Screen.AllScreens.Any(x => x.Bounds.Left >= e.Right)) droga = Math.Max(24, (int)(e.Right - win.Left / SystemWin.Skala(win)));
        }
        void Wjedz() { if (wRuchu || zamykanie || ruch == null) return; wRuchu = true; Droga(); ruch.Animuj(1, droga, CzasWjazdu, null); }
        /// <summary>Akcja przycisku rusza dopiero po zniknięciu panelu – nie zacina animacji.</summary>
        public void Zamknij(string po)
        {
            if (zamykanie) return; zamykanie = true; poZamknieciu = po; koniec.Stop(); odswiez.Stop(); klik.Stop(); if (otwarty == this) otwarty = null; win.IsHitTestVisible = false; Action k = delegate { ((UIElement)Karta.Root.FindName("Dot")).BeginAnimation(UIElement.OpacityProperty, null); win.Close(); SystemWin.SprzatajPoOknie(); if (poZamknieciu != null && akcja != null) akcja(poZamknieciu); };
            if (ruch == null) { k(); return; } Droga(); ruch.Animuj(0, droga, CzasZjazdu, k);
        }
        void SprawdzKlik()   // kliknięcie poza panelem zamyka go; tylko odczyt stanu przycisku, bez haka myszy
        {
            if (ZamknijGdy != null && ++takt % 5 == 0 && ZamknijGdy()) { Zamknij(null); return; }
            bool w = SystemWin.Wcisniety(); if (w && !bylWcisniety) { Point p = SystemWin.Kursor(); double s = SystemWin.Skala(win); Rect? i = ikona != null ? ikona() : null; bool wPanelu = new Rect(win.Left, win.Top, win.ActualWidth, win.ActualHeight).Contains(new Point(p.X * s, p.Y * s)); if (!wPanelu && !(i.HasValue && Rect.Inflate(i.Value, 2, 2).Contains(p))) Zamknij(null); } bylWcisniety = w;
        }
    }

    public sealed class PodgladOkno
    {
        static PodgladOkno jest; public static bool Widoczny { get { return jest != null; } } readonly Window win; readonly Border ramka; readonly DispatcherTimer zegar; readonly Func<ModelPodgladu> model; readonly Func<Rect?> ikona; readonly Marka mk; readonly Jezyk j; Rect? r; DateTime odsw = DateTime.UtcNow;
        static TextBlock T(string t, double sz, Brush b, bool gruby) { return new TextBlock { Text = t, FontFamily = Styl.Tekst, FontSize = sz, Foreground = b, FontWeight = gruby ? FontWeights.SemiBold : FontWeights.Normal }; } static string Kolor(string s) { return s == "ok" || s == "warn" || s == "crit" || s == "info" ? Styl.Stan(s) : "#F2F2F2"; }
        static Grid Siatka(params GridLength[] k) { Grid g = new Grid(); foreach (GridLength l in k) g.ColumnDefinitions.Add(new ColumnDefinition { Width = l }); return g; }

        public static UIElement Tresc(ModelPodgladu m, Marka mk, Jezyk j)
        {
            StackPanel sp = new StackPanel(); Grid h = Siatka(GridLength.Auto, new GridLength(1, GridUnitType.Star), GridLength.Auto); h.Margin = new Thickness(0, 0, 0, 8); h.Children.Add(new Image { Width = 20, Height = 20, Margin = new Thickness(0, 0, 8, 0), Source = Styl.IkonaPanelu(mk, m.Stan) });
            Viewbox z = new Viewbox { Height = 11.5, Stretch = Stretch.Uniform, HorizontalAlignment = HorizontalAlignment.Left, VerticalAlignment = VerticalAlignment.Center, Margin = new Thickness(2, 0, 0, 0), Child = Styl.ZnakSlowny(mk) }; Grid.SetColumn(z, 1); h.Children.Add(z);
            if (m.StanTekst.Length > 0) { Border b = new Border { CornerRadius = new CornerRadius(9), Padding = new Thickness(8, 2, 8, 2), VerticalAlignment = VerticalAlignment.Center, Background = Styl.P(Kolor(m.Stan), 40), Child = T(m.StanTekst, 11.5, Styl.P(Kolor(m.Stan), 255), true) }; Grid.SetColumn(b, 2); h.Children.Add(b); } sp.Children.Add(h);
            foreach (SekcjaPodgladu s in m.Sekcje)
            {
                TextBlock n = T(s.N.ToUpper(), 10.5, Styl.P("#FFFFFF", 153), true); n.Margin = new Thickness(0, 6, 0, 3); sp.Children.Add(n);
                foreach (WierszPodgladu x in s.W)
                {
                    Grid g = Siatka(new GridLength(108), new GridLength(1, GridUnitType.Star), new GridLength(64)); g.Margin = new Thickness(0, 1, 0, 1); TextBlock l = T(x.L, 12.5, Styl.P("#FFFFFF", 200), false); l.VerticalAlignment = VerticalAlignment.Center; g.Children.Add(l); bool pasek = x.P.HasValue && x.P >= 0;
                    TextBlock v = new TextBlock { FontFamily = Styl.Tekst, FontSize = 12.5, HorizontalAlignment = HorizontalAlignment.Right, VerticalAlignment = VerticalAlignment.Center, Margin = new Thickness(6, 0, pasek ? 10 : 0, 0), TextTrimming = TextTrimming.CharacterEllipsis }; v.Inlines.Add(new Run(x.V) { FontWeight = FontWeights.SemiBold, Foreground = Styl.P(x.St == "ok" ? "#F2F2F2" : Kolor(x.St), 255) }); if (x.U.Length > 0) v.Inlines.Add(new Run(" " + x.U) { Foreground = Styl.P("#FFFFFF", 153), FontSize = 11 }); Grid.SetColumn(v, 1); if (!pasek) Grid.SetColumnSpan(v, 2); g.Children.Add(v);
                    if (pasek) { Grid p = new Grid(); p.Children.Add(new Border { Height = 4, CornerRadius = new CornerRadius(2), Background = Styl.P("#FFFFFF", 28), VerticalAlignment = VerticalAlignment.Center }); p.Children.Add(new Border { Height = 4, CornerRadius = new CornerRadius(2), HorizontalAlignment = HorizontalAlignment.Left, Width = Math.Round(Math.Max(2, 64 * Math.Min(1, x.P.Value))), Background = Styl.P(x.St == "ok" ? Styl.Akcent : Kolor(x.St), 255) }); Grid.SetColumn(p, 2); g.Children.Add(p); } sp.Children.Add(g);
                }
            }
            if (m.Stopka.Length > 0) { TextBlock s = T(m.Stopka, 11, Styl.P("#FFFFFF", 128), false); s.Margin = new Thickness(0, 8, 0, 0); s.TextWrapping = TextWrapping.Wrap; sp.Children.Add(s); } Styl.Tlumacz(sp, j); return sp;
        }
        public static Grid Karta(ModelPodgladu m, Marka mk, Jezyk j, Wyglad w, bool ruch, out Border b) { b = new Border { Width = 300, Padding = new Thickness(14, 12, 14, 12), CornerRadius = new CornerRadius(8), BorderBrush = Brushes.Transparent, BorderThickness = new Thickness(1), Child = Tresc(m, mk, j) }; Grid g = new Grid(); g.Children.Add(b); Styl.Chroma(g, m.Stan, 8, ruch, w.Chroma); return g; }

        PodgladOkno(Func<ModelPodgladu> dane, Func<Rect?> prostokat, Marka m, Jezyk jz, Wyglad w, bool ruch)
        {
            model = dane; ikona = prostokat; mk = m; j = jz; Grid g = Karta(dane(), m, jz, w, ruch, out ramka); win = new Window { WindowStyle = WindowStyle.None, ResizeMode = ResizeMode.NoResize, Topmost = true, ShowInTaskbar = false, ShowActivated = false, Focusable = false, SizeToContent = SizeToContent.WidthAndHeight, WindowStartupLocation = WindowStartupLocation.Manual, Left = -10000, Top = -10000, AllowsTransparency = false, Background = Brushes.Transparent, Content = g };
            win.SourceInitialized += delegate { IntPtr h = new WindowInteropHelper(win).Handle; SystemWin.BezFokusu(h, true); if (!SystemWin.Szklo(h, w)) ramka.Background = Styl.P("#1C1C1E", 240); }; zegar = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(50) }; zegar.Tick += delegate { Takt(); };
        }
        public static void Pokaz(Func<ModelPodgladu> dane, Func<Rect?> prostokat, Marka m, Jezyk jz, Wyglad w, bool ruch)
        {
            if (jest != null || PanelOkno.Otwarty || SystemWin.GraNaWierzchu()) return; PodgladOkno p = new PodgladOkno(dane, prostokat, m, jz, w, ruch); jest = p; p.r = prostokat(); p.win.Show(); Rect wa = SystemParameters.WorkArea; double x = SystemWin.Kursor().X * SystemWin.Skala(p.win) - p.win.ActualWidth / 2;
            p.win.Left = Math.Max(wa.Left + 8, Math.Min(x, wa.Right - p.win.ActualWidth - 8)); p.win.Top = wa.Bottom - p.win.ActualHeight - 10; p.zegar.Start();
        }
        public static void Schowaj() { PodgladOkno p = jest; jest = null; if (p == null) return; p.zegar.Stop(); p.win.Close(); SystemWin.SprzatajPoOknie(); }
        void Takt()   // znika od razu po zjechaniu z ikony; dane co sekundę
        {
            if (jest != this) return; if (!r.HasValue) r = ikona(); if (!r.HasValue || !Rect.Inflate(r.Value, 1, 1).Contains(SystemWin.Kursor()) || PanelOkno.Otwarty || SystemWin.GraNaWierzchu()) { Schowaj(); return; } if ((DateTime.UtcNow - odsw).TotalMilliseconds < 1000) return;
            odsw = DateTime.UtcNow; double h = win.ActualHeight; ramka.Child = Tresc(model(), mk, j); win.UpdateLayout(); if (win.ActualHeight != h) win.Top = SystemParameters.WorkArea.Bottom - win.ActualHeight - 10;
        }
    }
}
