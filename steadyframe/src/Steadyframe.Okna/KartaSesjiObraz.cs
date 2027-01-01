// Karta sesji: obraz PNG 1800×945 do pokazania znajomym. Układ jak w COD Godmode 2.0; znak, nazwa i ikona podawane z zewnątrz.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;
using System.Windows.Media;
using System.Windows.Media.Effects;
using System.Windows.Media.Imaging;
using System.Windows.Shapes;
using Steadyframe.Core;

namespace Steadyframe.Okna
{
    public sealed class Marka { public string Nazwa = "Steadyframe", Wersja = "", Ikona, Znak = Steadyframe.Okna.Znak.Napis1, Znak2 = Steadyframe.Okna.Znak.Napis2; public double SkalaZnaku = 0.4, OdstepZnaku = 88, SzerokoscZnaku = Steadyframe.Okna.Znak.SzerokoscNapisu; public Func<string, ImageSource> IkonaStanu; }   // Ikona: plik zamiast rysunku
    public sealed class DaneKarty
    {
        public DateTime Start; public string Koniec = "", Gra = "", Cel = ""; public double Min; public double? NaCelu, Opozn, Prawdz, Walka, WalkaN, WalkaMin, KartaC, KartaMaks, LimitMocy; public double Prog = Progi.Uwaga(""); public List<MeczH> Mecze = new List<MeczH>(); public Rekordy Rekordy;
        public static DaneKarty Z(Historia h, string plik)
        {
            Wiersz s = h.Sesje.LastOrDefault(x => Liczby.Parse0(x["minuty"]) >= 5 && (string.IsNullOrEmpty(plik) || string.Equals(x["plik_lacza"], plik, StringComparison.OrdinalIgnoreCase))); if (s == null) return null; DateTime? t = Czas.Minuta(s["data"] + " " + s["start"]); if (!t.HasValue) return null; string pl = s.T("plik_lacza"); double? wM = s.L("walka_min"), wP = s.L("przyc50_walka");
            return new DaneKarty { Start = t.Value, Koniec = s.T("koniec"), Min = Liczby.Parse0(s["minuty"]), Gra = string.Join(" + ", s.T("gra").Split(new[] { " + " }, StringSplitOptions.None).Where(x => x.Length > 0 && x != "COD HQ")), Cel = h.Etykieta(s["fps_limit"]), NaCelu = s.L("fps_limit_proc"), Opozn = s.L("opozn_sr"), Prawdz = s.L("fps_prawdz"), Walka = wP.HasValue && wM >= 5 ? Math.Round(wP.Value * 60.0 / wM.Value, 1) : (double?)null, Prog = h.ProgSesji(pl, Progi.Uwaga), WalkaN = wP, WalkaMin = wM, KartaC = s.L("gpu_sr_c"), KartaMaks = s.L("gpu_maks_c"), LimitMocy = s.L("limit_mocy_proc"),
                Mecze = pl.Length > 0 ? h.Mecze.Where(m => string.Equals(m.Plik, pl, StringComparison.OrdinalIgnoreCase)).ToList() : new List<MeczH>(), Rekordy = pl.Length > 0 ? h.RekordySesji(pl) : null };
        }
    }

    public static class KartaSesjiObraz
    {
        const double W = 1200, H = 630, L = 64, R = 1136; const string Ok = "2EE66B", Uwaga = "FFC400", Alarm = "FF4D4D", Brak = "9D9D9D", Ak = "D9DCE1";
        static readonly FontFamily FT = new FontFamily("Segoe UI Variable Display"), FX = new FontFamily("Segoe UI Variable Text");
        static Color K(string x, int a) { return Color.FromArgb((byte)a, Convert.ToByte(x.Substring(0, 2), 16), Convert.ToByte(x.Substring(2, 2), 16), Convert.ToByte(x.Substring(4, 2), 16)); }
        static Brush P(string x, int a) { SolidColorBrush b = new SolidColorBrush(K(x, a)); b.Freeze(); return b; }
        static int I(double? v) { return (int)Math.Round(v.Value); } static string S(double? v) { return v.HasValue ? Liczby.Ms(v) : "—"; }

        sealed class Rys
        {
            public readonly Canvas C = new Canvas { Width = W, Height = H, ClipToBounds = true }; readonly Jezyk j; public Rys(Jezyk jz) { j = jz; }
            public void D(UIElement e, double x, double y) { Canvas.SetLeft(e, x); Canvas.SetTop(e, y); C.Children.Add(e); }
            public TextBlock T(string t, FontFamily f, double sz, string c, int a, bool gruby) { return new TextBlock { Text = j.Tr(t), FontFamily = f, FontSize = sz, Foreground = P(c, a), FontWeight = gruby ? FontWeights.SemiBold : FontWeights.Normal }; }
            public string Tr(string s) { return j.Tr(s); }
            public static double Szer(UIElement e) { e.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity)); return e.DesiredSize.Width; }
        }
        static string Ocen(double? v, double ok, double uw, bool mniej) { if (!v.HasValue) return Brak; return mniej ? (v < ok ? Ok : v < uw ? Uwaga : Alarm) : v >= ok ? Ok : v >= uw ? Uwaga : Alarm; }

        public static RenderTargetBitmap Rysuj(DaneKarty d, Marka mk, Jezyk jz)
        {
            Rys r = new Rys(jz); r.C.Background = new LinearGradientBrush(K("15161B", 255), K("0B0C10", 255), 60.0);
            RadialGradientBrush pos = new RadialGradientBrush { Center = new Point(0.95, 0.02), GradientOrigin = new Point(0.95, 0.02), RadiusX = 0.62, RadiusY = 1.0 }; pos.GradientStops.Add(new GradientStop(K("A5A0FF", 22), 0)); pos.GradientStops.Add(new GradientStop(K("A5A0FF", 0), 1)); r.C.Children.Add(new Rectangle { Width = W, Height = H, Fill = pos });
            LinearGradientBrush ch = new LinearGradientBrush { StartPoint = new Point(0, 1), EndPoint = new Point(1, 0) }; string[] kc = { "7FD8FF", "A5A0FF", "F0A0DC", "FFC79A", "D9F2A0", "8FE8CF" }; for (int i = 0; i < 6; i++) ch.GradientStops.Add(new GradientStop(K(kc[i], 170), i / 5.0));
            r.D(new Border { Width = W, Height = H, BorderBrush = ch, BorderThickness = new Thickness(22), Opacity = 0.22, Effect = new BlurEffect { Radius = 26 } }, 0, 0); r.D(new Border { Width = W, Height = H, BorderBrush = ch, BorderThickness = new Thickness(3) }, 0, 0);

            // nagłówek
            double xT = L + mk.OdstepZnaku; ImageSource ik; if (mk.Ikona != null) { BitmapImage bi = new BitmapImage(); bi.BeginInit(); bi.CacheOption = BitmapCacheOption.OnLoad; bi.UriSource = new Uri(mk.Ikona); bi.EndInit(); bi.Freeze(); ik = bi; } else ik = new DrawingImage(Steadyframe.Okna.Znak.Ikona(StanIkony.Spoczynek, 64, false, false)); r.D(new Image { Source = ik, Width = 64, Height = 64 }, L, 54);
            foreach (string[] zn in new[] { new[] { mk.Znak, "F2F3F5" }, new[] { mk.Znak2, "A7ACB6" } }) if (zn[0] != null) r.D(new System.Windows.Shapes.Path { Data = Geometry.Parse(zn[0]), Stroke = P(zn[1], 255), StrokeThickness = Steadyframe.Okna.Znak.GruboscNapisu, StrokeStartLineCap = PenLineCap.Round, StrokeEndLineCap = PenLineCap.Round, StrokeLineJoin = PenLineJoin.Round, LayoutTransform = new ScaleTransform(mk.SkalaZnaku, mk.SkalaZnaku) }, xT, 57);
            string czas = d.Min >= 60 ? (int)Math.Floor(d.Min / 60) + " h " + ((int)Math.Round(d.Min % 60)).ToString("00") + " min" : I(d.Min) + " min";
            r.D(r.T(string.Join("  ·  ", new[] { d.Gra.ToUpper(), d.Start.ToString("dd.MM.yyyy", Liczby.IC), d.Start.ToString("HH:mm", Liczby.IC) + (d.Koniec.Length > 0 ? "–" + d.Koniec : ""), czas }.Where(x => x.Length > 0)), FX, 19, "FFFFFF", 165, false), L + 86, 98);
            List<string> rl = d.Rekordy != null ? d.Rekordy.Lista : new List<string>(); string pt = d.Walka == 0 ? "CZYSTA SESJA" : rl.Any(x => Regex.IsMatch(x, "^(najwięcej|najniższe|rekordowa)")) ? "NOWY REKORD" : null;
            if (pt != null) { string c = d.Walka == 0 ? Ok : Ak; Border b = new Border { CornerRadius = new CornerRadius(15), Padding = new Thickness(16, 5, 16, 6), Background = P(c, 38), BorderBrush = P(c, 200), BorderThickness = new Thickness(1.5), Child = r.T(pt, FX, 16, c, 255, true) }; r.D(b, R - Rys.Szer(b), 66); }

            // kafle
            string[][] kf = {
                new[] { "Czas na " + d.Cel, d.NaCelu.HasValue ? I(d.NaCelu).ToString() : "—", "%", Ocen(d.NaCelu, 70, 40, false), d.Prawdz.HasValue ? "prawdziwe klatki " + I(d.Prawdz) + "/s" : "limit klatek w meczach" },
                new[] { "Opóźnienie PC", S(d.Opozn), "ms", Ak, "średnio w meczach" },
                new[] { "Przycięcia w walce", S(d.Walka), "/h", Ocen(d.Walka, d.Prog, 2 * d.Prog, true), d.WalkaN.HasValue && d.WalkaMin.HasValue && d.WalkaMin != 0 ? I(d.WalkaN) + " w " + I(d.WalkaMin) + " min walki" : "brak minut walki" },
                new[] { "Karta graficzna", d.KartaC.HasValue ? I(d.KartaC).ToString() : "—", "°C", Ak, string.Join(" · ", new[] { d.KartaMaks.HasValue ? "maks. " + I(d.KartaMaks) + " °C" : null, d.LimitMocy.HasValue ? "limit " + I(d.LimitMocy) + "%" : null }.Where(x => x != null)) } };
            double kw = (R - L - 3 * 24) / 4;
            for (int i = 0; i < 4; i++)
            {
                double x = L + i * (kw + 24); r.D(new Border { Width = kw, Height = 212, CornerRadius = new CornerRadius(14), Background = P("FFFFFF", 11), BorderBrush = P("FFFFFF", 22), BorderThickness = new Thickness(1) }, x, 164); r.D(new Rectangle { Width = 44, Height = 4, RadiusX = 2, RadiusY = 2, Fill = P(kf[i][3], 255) }, x + 24, 186);
                TextBlock t = r.T(kf[i][0], FX, 15.5, "FFFFFF", 160, true); t.Width = kw - 40; t.TextTrimming = TextTrimming.CharacterEllipsis; r.D(t, x + 24, 202);
                t = new TextBlock { FontFamily = FT, Foreground = P("FFFFFF", 255) }; t.Inlines.Add(new Run(r.Tr(kf[i][1])) { FontSize = 74, FontWeight = FontWeights.SemiBold }); t.Inlines.Add(new Run(" " + kf[i][2]) { FontSize = 24, Foreground = P("FFFFFF", 165) }); r.D(t, x + 21, 226);
                t = r.T(kf[i][4], FX, 15.5, "FFFFFF", 145, false); t.Width = kw - 44; t.TextTrimming = TextTrimming.CharacterEllipsis; r.D(t, x + 24, 334);
            }
            // mecze
            List<MeczH> mm = d.Mecze.OrderBy(m => m.T).ToList(); if (mm.Count > 9) mm = mm.GetRange(mm.Count - 9, 9); r.D(r.T("Czas na " + d.Cel + " w meczach", FX, 15, "FFFFFF", 150, true), L, 414);
            for (int i = 0; i < mm.Count; i++)
            {
                double x = L + i * 60, h = Math.Max(3.0, 56.0 * Math.Max(0, Math.Min(100, mm[i].NaCelu ?? 0)) / 100.0); r.D(new Border { Width = 24, Height = h, CornerRadius = new CornerRadius(3, 3, 0, 0), Background = P("C9CDD4", 255) }, x + 15, 494 - h);
                TextBlock t = r.T(mm[i].NaCelu.HasValue ? I(mm[i].NaCelu) + "%" : "—", FT, 15, "FFFFFF", 235, true); t.Width = 54; t.TextAlignment = TextAlignment.Center; r.D(t, x, 498); t = r.T(mm[i].T.ToString("HH:mm", Liczby.IC), FX, 13, "FFFFFF", 140, false); t.Width = 54; t.TextAlignment = TextAlignment.Center; r.D(t, x, 519);
            }
            if (mm.Count == 0) r.D(r.T("mecze ≥5 min pojawią się tutaj po sesji z meczami", FX, 16, "FFFFFF", 120, false), L, 450);
            // rekordy
            const double xr = 660; r.D(r.T("Rekordy i serie", FX, 15, "FFFFFF", 150, true), xr, 414); List<string> lin = rl.Take(3).ToList(); bool nowe = lin.Count > 0;
            if (!nowe && d.Rekordy != null)
            {
                Rekordy q = d.Rekordy; if (q.NajCel != null) lin.Add("rekord " + d.Cel + ": " + I(q.NajCel.NaCelu) + "% (" + q.NajCel.T.ToString("dd.MM", Liczby.IC) + ")"); if (q.NajOpozn != null) lin.Add("rekord opóźnienia: " + Liczby.Ms(q.NajOpozn.Opozn) + " ms (" + q.NajOpozn.T.ToString("dd.MM", Liczby.IC) + ")"); if (q.SeriaMMax >= 2) lin.Add("najdłuższa seria bez przycięć w walce: " + q.SeriaMMax + " " + Liczby.Odmiana(q.SeriaMMax, "mecz", "mecze", "meczów"));
            }
            double y = 442; foreach (string l0 in lin)
            {
                if (y > 528) break; r.D(r.T(nowe ? "★" : "·", FT, 18, nowe ? Ak : "FFFFFF", nowe ? 255 : 120, false), xr, y - 1); TextBlock t = r.T(Ocena.Duza(Regex.Replace(l0, @" \(mecz \d\d:\d\d, poprzedni rekord ([^)]+)\)", " (było $1)")), FX, 17, "FFFFFF", nowe ? 235 : 175, false); t.Width = R - xr - 26; t.TextWrapping = TextWrapping.Wrap; t.MaxHeight = 50; r.D(t, xr + 26, y); t.Measure(new Size(R - xr - 26, double.PositiveInfinity)); y += Math.Round(Math.Min(50, t.DesiredSize.Height)) + 10;
            }
            if (lin.Count == 0) r.D(r.T("pierwsze rekordy po kilku meczach", FX, 16, "FFFFFF", 120, false), xr, 450);
            // stopka
            r.D(new Rectangle { Width = R - L, Height = 1, Fill = P("FFFFFF", 26) }, L, 552); r.D(r.T(mk.Nazwa + (mk.Wersja.Length > 0 ? " " + mk.Wersja : ""), FX, 15, "FFFFFF", 135, true), L, 570); TextBlock st = r.T("wynik z czarnej skrzynki trybu gry", FX, 15, "FFFFFF", 105, false); r.D(st, R - Rys.Szer(st), 570);
            TextOptions.SetTextRenderingMode(r.C, TextRenderingMode.Grayscale); r.C.Measure(new Size(W, H)); r.C.Arrange(new Rect(0, 0, W, H)); r.C.UpdateLayout(); RenderTargetBitmap b2 = new RenderTargetBitmap(1800, 945, 144, 144, PixelFormats.Pbgra32); b2.Render(r.C); b2.Freeze(); return b2;
        }
        /// <summary>Obraz i plik do schowka (Discord wkleja plik PNG – bez utraty jakości).</summary>
        public static void DoSchowka(string plik)
        {
            BitmapImage b = new BitmapImage(); b.BeginInit(); b.CacheOption = BitmapCacheOption.OnLoad; b.UriSource = new Uri(plik); b.EndInit(); b.Freeze(); DataObject d = new DataObject(); d.SetImage(b); d.SetFileDropList(new System.Collections.Specialized.StringCollection { plik }); Clipboard.SetDataObject(d, true);
        }
        public static void Zapisz(BitmapSource b, string plik) { PngBitmapEncoder e = new PngBitmapEncoder(); e.Frames.Add(BitmapFrame.Create(b)); using (FileStream f = File.Create(plik)) e.Save(f); }
    }
}
