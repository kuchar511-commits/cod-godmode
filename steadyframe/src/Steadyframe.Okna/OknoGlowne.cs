// Główne okno: rama z nawigacją, strony liczone przy wejściu i pamiętane do zmiany danych. Start gry zamyka okno.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using Steadyframe.Core;

namespace Steadyframe.Okna
{
    public sealed class OknoGlowne
    {
        const double Sz = 1252, Wy = 806; sealed class Pam { public string Syg; public UIElement El; }
        public readonly Window Win; public readonly FrameworkElement Rama; readonly Func<DaneOkna> dane; readonly Func<string> sygnatura; readonly Jezyk j; readonly Wyglad wyg; readonly Action<string, string> akcja; readonly Action<string, Exception> blad; readonly Dictionary<string, Pam> pam = new Dictionary<string, Pam>(); DaneOkna d; string sygDanych, plik = ""; bool cicho, zamkniete, wjechalo; Wejscie wejscie;
        public string Strona = ""; public bool PozaEkranem; public Func<Action<int, bool>, OknoUstawienia> NoweUstawienia; OknoUstawienia ust; public OknoUstawienia Ustawienia { get { return ust; } } public event Action Zamkniete;
        T E<T>(string n) where T : class { return Rama.FindName(n) as T; }

        public OknoGlowne(Func<DaneOkna> zrodlo, Func<string> syg, Jezyk jezyk, Wyglad w, Marka mk, bool ruch, Action<string, string> wykonaj, Action<string, Exception> log)
        {
            dane = zrodlo; sygnatura = syg; j = jezyk; wyg = w; akcja = wykonaj; blad = log; Rama = NowaRama(j, mk, w, ruch); Rect wa = SystemParameters.WorkArea; double sk = Math.Min(1, Math.Min((wa.Width - 24) / Sz, (wa.Height - 24) / Wy)); if (sk < 1 && sk > 0.3) Rama.LayoutTransform = new ScaleTransform(sk, sk);   // mały ekran – całe okno pomniejszone zamiast ucięte
            Win = new Window { Title = mk.Nazwa, SizeToContent = SizeToContent.WidthAndHeight, ResizeMode = ResizeMode.CanMinimize, WindowStyle = WindowStyle.None, WindowStartupLocation = WindowStartupLocation.CenterScreen, Background = Styl.P("#1B1C21", 255), Content = Rama, Icon = Znak.Obraz(StanIkony.Dobrze, 64, false, true) };
            foreach (string[] s in OknoKlocki.Strony) { string n = s[0]; E<RadioButton>("N" + n).Checked += delegate { if (!cicho) Pokaz(n); }; } foreach (string n in new[] { "Marka", "Uchwyt" }) E<FrameworkElement>(n).MouseLeftButtonDown += delegate(object s, MouseButtonEventArgs e) { if (e.ClickCount == 1 && e.ButtonState == MouseButtonState.Pressed) Win.DragMove(); };
            E<Button>("X").Click += delegate { Zamknij(); }; E<Button>("Min").Click += delegate { Win.WindowState = WindowState.Minimized; }; E<Button>("Graj").Click += delegate { Zamknij(); akcja("graj", ""); }; Win.KeyDown += delegate(object s, KeyEventArgs e) { if (e.Key == Key.Escape) { e.Handled = true; if (Strona != "Ustawienia" || ust == null || !ust.WyczyscSzukanie()) Zamknij(); } };
            Win.Closed += delegate { zamkniete = true; if (ust != null) ust.Widoczna(false); ust = null; Win.Content = null; pam.Clear(); d = null; if (Zamkniete != null) Zamkniete(); };
            Win.SourceInitialized += delegate { IntPtr h = new WindowInteropHelper(Win).Handle; wejscie = new Wejscie(h); PanelDwm.CiemnyPasek(h); HwndSource z = HwndSource.FromHwnd(h); Color c = Styl.Kolor(Wyglad.KolorSzkla); z.CompositionTarget.BackgroundColor = Colors.Transparent; if (PanelDwm.Szklo(h, BitConverter.ToInt32(new[] { c.R, c.G, c.B, (byte)225 }, 0)) != 0) { Win.Background = Brushes.Transparent; ((Border)Rama).Background = Brushes.Transparent; } else z.CompositionTarget.BackgroundColor = Color.FromRgb(27, 28, 33); };
            Win.ContentRendered += delegate { Odslon(); };
        }
        public static FrameworkElement NowaRama(Jezyk j, Marka mk, Wyglad w, bool ruch)
        {
            FrameworkElement r = new OknoKlocki(j).Rama(); ((Image)r.FindName("Logo")).Source = mk.IkonaStanu != null ? mk.IkonaStanu("logo") : new DrawingImage(Znak.Ikona(StanIkony.Dobrze, 48, false, false)); ((ContentControl)r.FindName("Znak")).Content = new Viewbox { Height = 10, Stretch = Stretch.Uniform, HorizontalAlignment = HorizontalAlignment.Left, VerticalAlignment = VerticalAlignment.Center, Child = Styl.ZnakSlowny(mk) }; ((TextBlock)r.FindName("Wersja")).Text = mk.Nazwa + " " + mk.Wersja; Styl.Chroma((Grid)r.FindName("Siatka"), "ok", 8, ruch, w.Chroma); return r;
        }
        void Odslon() { if (wjechalo || zamkniete || wejscie == null) return; wjechalo = true; wejscie.Animuj(1, 0, 1, null); }   // okno pojawia się dopiero narysowane
        void Zegar(int ms, Action a) { DispatcherTimer t = new DispatcherTimer(DispatcherPriority.ApplicationIdle) { Interval = TimeSpan.FromMilliseconds(ms) }; t.Tick += delegate { t.Stop(); if (!zamkniete) a(); }; t.Start(); }

        UIElement El(string n)
        {
            if (n == "Ustawienia") { try { if (ust == null) ust = NoweUstawienia((sila, ruch) => Styl.Chroma(E<Grid>("Siatka"), "ok", 8, ruch && sila > 0, sila)); return ust.El; } catch (Exception x) { blad("strona " + n, x); return new OknoStrony(null, j, Rama, plik).Blad(n); } }   // jedna na otwarcie okna – niezapisane zmiany zostają przy przełączaniu stron
            string s = sygnatura(); Pam p; if (pam.TryGetValue(n, out p) && p.Syg == s) return p.El; if (d == null || sygDanych != s) { d = dane(); sygDanych = s; }
            OknoStrony o = new OknoStrony(d, j, Rama, plik) { Akcja = Wykonaj }; UIElement e; try { e = o.Strona(n); } catch (Exception x) { blad("strona " + n, x); return o.Blad(n); } if (n == "Raport") plik = o.Plik; pam[n] = new Pam { Syg = s, El = e }; return e;
        }
        void Wykonaj(string a, string p) { if (a == "strona") { Pokaz(p); return; } if (a == "sesja") { plik = p; pam.Remove("Raport"); Pokaz("Raport"); return; } try { akcja(a, p); } catch (Exception x) { blad("okno: " + a, x); } if (!zamkniete && (a.StartsWith("ap-", StringComparison.Ordinal))) { pam.Clear(); d = null; Pokaz(Strona); } }

        public void Pokaz(string n)
        {
            Strona = n; ContentControl t = E<ContentControl>("Tresc"); t.Content = El(n); bool u = n == "Ustawienia"; t.Margin = u ? new Thickness(6, 0, 6, 10) : new Thickness(28, 0, 28, 22); if (ust != null) ust.Widoczna(u); ScrollViewer pr = E<ScrollViewer>("Przewijak"); pr.VerticalScrollBarVisibility = u ? ScrollBarVisibility.Disabled : ScrollBarVisibility.Auto; pr.ScrollToTop(); RadioButton b = E<RadioButton>("N" + n); if (b.IsChecked != true) { cicho = true; b.IsChecked = true; cicho = false; }
            if (Win.IsVisible) { if (Win.WindowState == WindowState.Minimized) Win.WindowState = WindowState.Normal; if (!PozaEkranem) Win.Activate(); return; }
            if (PozaEkranem) { Win.WindowStartupLocation = WindowStartupLocation.Manual; Win.Left = -6000; Win.Top = 0; Win.ShowActivated = false; Win.ShowInTaskbar = false; } Win.Show(); if (!PozaEkranem) Win.Activate(); Zegar(700, Odslon); Zegar(350, Zawczasu);
        }
        /// <summary>Pozostałe strony gotowe zawczasu, po jednej w wolnej chwili.</summary>
        void Zawczasu() { string s = sygnatura(); string n = OknoKlocki.Strony.Select(x => x[0]).FirstOrDefault(x => x == "Ustawienia" ? ust == null : !pam.ContainsKey(x) || pam[x].Syg != s); if (n == null) return; El(n); if (n != "Ustawienia" && pam.ContainsKey(n)) Zegar(120, Zawczasu); }
        /// <summary>Po nowym sprawdzeniu gotowości: strona Start z aktualnymi danymi.</summary>
        public void Odswiez() { if (!zamkniete && Strona == "Start") E<ContentControl>("Tresc").Content = El("Start"); }
        public void Zamknij() { if (!zamkniete) Win.Close(); }
    }
}
