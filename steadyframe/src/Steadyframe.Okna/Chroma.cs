// Przeniesione z COD Godmode 2.0: obwódka chroma i ruch całego okna.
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
namespace Steadyframe.Okna {
// Pierścień chroma: barwy biegną wokół ramki. Ruch liczy osobny wątek, więc odświeżanie panelu go nie zatrzymuje.
public class Pierscien : FrameworkElement {
    public double Rog = 8; public double Alfa = 0.6; public bool Ruch; public bool Zewnatrz; public double Okres = 8; public string Barwy = "";
    static Dispatcher watek; static readonly object blokada = new object(); static readonly Stopwatch zegar = Stopwatch.StartNew();
    static readonly Dictionary<string, BitmapSource> mapy = new Dictionary<string, BitmapSource>();
    HostVisual gosc; VisualTarget cel; DrawingVisual rys; Size rozm; RotateTransform obrot;
    public static int Aktywne;
    public Pierscien() { IsHitTestVisible = false; PresentationSource.AddSourceChangedHandler(this, delegate(object s, SourceChangedEventArgs e) { if (e.NewSource == null) Stop(); else Start(); }); }
    static Dispatcher Watek() {
        lock (blokada) {
            if (watek != null) return watek;
            ManualResetEvent ok = new ManualResetEvent(false);
            Thread t = new Thread(delegate() { watek = Dispatcher.CurrentDispatcher; ok.Set(); Dispatcher.Run(); });
            t.SetApartmentState(ApartmentState.STA); t.IsBackground = true; t.Name = "Steadyframe chroma"; t.Priority = ThreadPriority.AboveNormal; t.Start(); ok.WaitOne();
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
        Watek().BeginInvoke(new Action(delegate() { try { if (obrot != null) obrot.BeginAnimation(RotateTransform.AngleProperty, null); if (cel != null) { cel.RootVisual = null; cel.Dispose(); } } catch { } cel = null; rys = null; obrot = null; }));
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
            if (obrot != null) obrot.BeginAnimation(RotateTransform.AngleProperty, null);   // poprzednia animacja bez zatrzymania liczyłaby się dalej w tle
            obrot = ob; ob.BeginAnimation(RotateTransform.AngleProperty, an);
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
        t.IsBackground = true; t.Priority = ThreadPriority.AboveNormal; t.Name = "Steadyframe okno"; t.Start();
    }
}
}
