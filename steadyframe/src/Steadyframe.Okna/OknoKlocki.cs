// Klocki stron głównego okna: teksty XAML kart, kafli, tabel i wykresów. Układ i wymiary z COD Godmode 2.0.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Security;
using System.Text;
using System.Windows;
using System.Windows.Markup;
using Steadyframe.Core;

namespace Steadyframe.Okna
{
    /// <summary>Komórka tabeli: tekst, kolor, grubość.</summary>
    public sealed class Kom { public string T, K = "#E8FFFFFF", W = "Normal"; public static implicit operator Kom(string s) { return new Kom { T = s }; } }
    public sealed class Seria { public List<double?> D; public string K, G = "1.5"; }

    public sealed class OknoKlocki
    {
        public const string Xmlns = "xmlns=\"http://schemas.microsoft.com/winfx/2006/xaml/presentation\" xmlns:x=\"http://schemas.microsoft.com/winfx/2006/xaml\"", Szary = "#87FFFFFF", Bialy = "#FFFFFFFF";
        readonly Jezyk j; public OknoKlocki(Jezyk jezyk) { j = jezyk; }
        public static string L(double v) { return v.ToString(Liczby.IC); } static string L1(double v) { return v.ToString("0.0", Liczby.IC); }
        public string Tr(string t) { return j.Tr(t); } public string E(string t) { return SecurityElement.Escape(j.Tr(t ?? "")); } public static FrameworkElement Parsuj(string x) { return (FrameworkElement)XamlReader.Parse(x); }
        public static string Ms(double? v) { return v.HasValue ? v.Value.ToString("0.0", Liczby.IC).Replace('.', ',') : "—"; } public static string Proc(double? v) { return v.HasValue ? (int)Math.Round(v.Value) + "%" : "—"; } public static string I(double? v) { return ((int)Math.Round(v ?? 0)).ToString(Liczby.IC); }
        public string T(string t, double sz = 13, string kol = Bialy, string waga = "Normal", string dod = "") { return "<TextBlock Text=\"" + E(t) + "\" FontSize=\"" + L(sz) + "\" Foreground=\"" + kol + "\" FontWeight=\"" + waga + "\" TextWrapping=\"Wrap\" " + dod + "/>"; }
        public string Karta(string w, string dod = "") { return "<Border Background=\"#0DFFFFFF\" BorderBrush=\"#18FFFFFF\" BorderThickness=\"1\" CornerRadius=\"8\" Padding=\"18,15\" " + dod + ">" + w + "</Border>"; }
        public string KartaSt(string w, string dod = "") { return Karta("<StackPanel>" + w + "</StackPanel>", dod); }
        public string Nagl(string t, string prawo = "") { return "<DockPanel Margin=\"0,0,0,10\">" + (prawo.Length > 0 ? T(prawo, 12.5, Szary, "Normal", "DockPanel.Dock=\"Right\" VerticalAlignment=\"Center\"") : "") + T(t, 15, Bialy, "SemiBold") + "</DockPanel>"; }
        public string Tytul(string t, string pod, string prawo = "") { return "<DockPanel Margin=\"2,0,2,18\">" + (prawo.Length > 0 ? "<StackPanel DockPanel.Dock=\"Right\" Orientation=\"Horizontal\" VerticalAlignment=\"Top\">" + prawo + "</StackPanel>" : "") + "<StackPanel>" + T(t, 26, Bialy, "SemiBold") + T(pod, 13.5, "#90FFFFFF", "Normal", "Margin=\"0,2,0,0\"") + "</StackPanel></DockPanel>"; }
        public string Btn(string n, string t, bool glowny = false, string dod = "") { return "<Button x:Name=\"" + n + "\" Content=\"" + E(t) + "\" Style=\"{DynamicResource " + (glowny ? "OkGlowny" : "OkBtn") + "}\" " + dod + "/>"; }
        public string Kafel(string l, string v, string u, string s, string st = "ok")
        {
            string kv = st == "warn" || st == "crit" ? Styl.Stan(st) : Bialy; return KartaSt("<StackPanel Orientation=\"Horizontal\"><Ellipse Width=\"7\" Height=\"7\" Fill=\"" + Styl.Stan(st) + "\" Margin=\"0,1,8,0\" VerticalAlignment=\"Center\"/>" + T(l, 13, "#B8FFFFFF") + "</StackPanel><TextBlock Margin=\"0,5,0,0\"><Run Text=\"" + E(v) + "\" FontSize=\"29\" FontWeight=\"SemiBold\" Foreground=\"" + kv + "\"/><Run Text=\" " + E(u) + "\" FontSize=\"13\" Foreground=\"" + Szary + "\"/></TextBlock>" + T(s, 12.5, Szary, "Normal", "Margin=\"0,2,0,0\""), "Margin=\"0,0,12,0\"");
        }
        /// <summary>szer: kolumny Grid, np. "*,90,90".</summary>
        public string Tabela(string[] naglowki, IEnumerable<Kom[]> wiersze, string szer)
        {
            string[] k = szer.Split(','); List<Kom[]> w = wiersze.ToList(); StringBuilder x = new StringBuilder("<Grid><Grid.ColumnDefinitions>" + string.Concat(k.Select(q => "<ColumnDefinition Width=\"" + q + "\"/>")) + "</Grid.ColumnDefinitions><Grid.RowDefinitions>" + string.Concat(Enumerable.Repeat("<RowDefinition Height=\"Auto\"/>", 1 + w.Count)) + "</Grid.RowDefinitions>");
            for (int c = 0; c < k.Length; c++) x.Append(T(naglowki[c], 12.5, Szary, "Normal", "Grid.Column=\"" + c + "\" Margin=\"0,0,8,7\" TextAlignment=\"" + (c > 0 ? "Right" : "Left") + "\""));
            for (int r = 1; r <= w.Count; r++) { x.Append("<Border Grid.Row=\"" + r + "\" Grid.ColumnSpan=\"" + k.Length + "\" BorderBrush=\"#12FFFFFF\" BorderThickness=\"0,1,0,0\"/>"); for (int c = 0; c < k.Length; c++) { Kom q = w[r - 1][c]; x.Append(T(q.T, 13.5, q.K, q.W, "Grid.Row=\"" + r + "\" Grid.Column=\"" + c + "\" Margin=\"0,7,8,7\" TextAlignment=\"" + (c > 0 ? "Right" : "Left") + "\"")); } } return x.Append("</Grid>").ToString();
        }
        public string Wykres(IEnumerable<Seria> serie, double sz, double wy, double min, double max, double? prog = null, IList<string> czasy = null)
        {
            const double lw = 34; double wh = wy - 18, ww = sz - lw; if (max <= min) max = min + 1; Func<double, double> Y = v => wh - (wh - 4) * (Math.Max(min, Math.Min(max, v)) - min) / (max - min); StringBuilder x = new StringBuilder("<Canvas Width=\"" + L(sz) + "\" Height=\"" + L(wy) + "\" ClipToBounds=\"True\">");
            foreach (double f in new[] { 0.0, 0.5, 1.0 }) { double v = min + (max - min) * f, y = Y(v); x.Append("<Line X1=\"34\" X2=\"" + L(sz) + "\" Y1=\"" + L1(y) + "\" Y2=\"" + L1(y) + "\" Stroke=\"#14FFFFFF\" StrokeThickness=\"1\"/><TextBlock Canvas.Left=\"0\" Canvas.Top=\"" + L1(Math.Max(0, y - 8)) + "\" Width=\"28\" TextAlignment=\"Right\" FontSize=\"11\" Foreground=\"#6FFFFFFF\" Text=\"" + (int)Math.Round(v) + "\"/>"); }
            if (prog.HasValue) { string y = L1(Y(prog.Value)); x.Append("<Line X1=\"34\" X2=\"" + L(sz) + "\" Y1=\"" + y + "\" Y2=\"" + y + "\" Stroke=\"#5AFFFFFF\" StrokeThickness=\"1\" StrokeDashArray=\"3 3\"/>"); }
            foreach (Seria s in serie)
            {
                int n = s.D.Count; if (n < 2) continue; int np = (int)Math.Round(Math.Min(n, Math.Max(40, ww / 2))); double krok = n / (double)np; StringBuilder b = new StringBuilder(); bool pisz = false;
                for (int i = 0; i < np; i++) { double su = 0; int q = 0; for (int k = (int)Math.Floor(i * krok); k < Math.Min(n, (int)Math.Floor((i + 1) * krok)); k++) if (s.D[k].HasValue) { su += s.D[k].Value; q++; } if (q == 0) { pisz = false; continue; } b.Append(pisz ? 'L' : 'M').Append(L1(lw + ww * i / Math.Max(1, np - 1))).Append(',').Append(L1(Y(su / q))).Append(' '); pisz = true; }
                if (b.Length > 0) x.Append("<Path Data=\"" + b.ToString().Trim() + "\" Stroke=\"" + s.K + "\" StrokeThickness=\"" + s.G + "\" StrokeLineJoin=\"Round\"/>");
            }
            int nc = czasy != null ? czasy.Count : 0; for (int i = 0; i < nc; i++) x.Append("<TextBlock Canvas.Left=\"" + L1(lw + (ww - 32) * i / Math.Max(1, nc - 1)) + "\" Canvas.Top=\"" + L(wy - 15) + "\" FontSize=\"11\" Foreground=\"#6FFFFFFF\" Text=\"" + SecurityElement.Escape(czasy[i]) + "\"/>"); return x.Append("</Canvas>").ToString();
        }
        public string Slupki(List<MeczH> mecze, double sz, double wy)   // czas na celu w każdym meczu
        {
            List<MeczH> m = mecze.Skip(Math.Max(0, mecze.Count - 9)).ToList(); double s = Math.Min(66, sz / Math.Max(1, m.Count)); StringBuilder x = new StringBuilder("<StackPanel Orientation=\"Horizontal\" Height=\"" + L(wy) + "\">");
            for (int i = 0; i < m.Count; i++) { double l = Math.Max(0, Math.Min(100, m[i].NaCelu ?? 0)), h = Math.Max(3, (wy - 44) * l / 100); x.Append("<StackPanel Width=\"" + L1(s) + "\" VerticalAlignment=\"Bottom\"><TextBlock Text=\"" + (int)Math.Round(l) + "%\" FontSize=\"12.5\" FontWeight=\"SemiBold\" Foreground=\"#FFFFFFFF\" HorizontalAlignment=\"Center\" Margin=\"0,0,0,4\"/><Border Width=\"32\" Height=\"" + L1(h) + "\" CornerRadius=\"4\" Background=\"" + (i == m.Count - 1 ? "#D9DCE1" : "#99D9DCE1") + "\"/><TextBlock Text=\"" + m[i].T.ToString("HH:mm", Liczby.IC) + "\" FontSize=\"11.5\" Foreground=\"" + Szary + "\" HorizontalAlignment=\"Center\" Margin=\"0,5,0,0\"/></StackPanel>"); } return x.Append("</StackPanel>").ToString();
        }
        public string Pasek(double f) { double a = Math.Max(0.0001, Math.Min(1.0, f)); return "<Grid Height=\"7\" Margin=\"0,12,0,8\"><Grid.ColumnDefinitions><ColumnDefinition Width=\"" + a.ToString("0.0000", Liczby.IC) + "*\"/><ColumnDefinition Width=\"" + (1.0001 - a).ToString("0.0000", Liczby.IC) + "*\"/></Grid.ColumnDefinitions><Border Grid.ColumnSpan=\"2\" CornerRadius=\"3.5\" Background=\"#1CFFFFFF\"/><Border CornerRadius=\"3.5\" Background=\"#D9DCE1\"/></Grid>"; }
        public string Zdarzenia(List<Zdarzenie> l)
        {
            if (l.Count == 0) return T("Brak problemów z ustaloną przyczyną.", 13.5, "#B8FFFFFF"); return string.Concat(l.Select((z, i) => "<Grid Margin=\"0," + (i > 0 ? "10" : "0") + ",0,0\"><Grid.ColumnDefinitions><ColumnDefinition Width=\"104\"/><ColumnDefinition Width=\"*\"/></Grid.ColumnDefinitions><StackPanel Orientation=\"Horizontal\" VerticalAlignment=\"Top\"><Ellipse Width=\"7\" Height=\"7\" Fill=\"" + Styl.Stan(z.Stan) + "\" Margin=\"0,2,9,0\" VerticalAlignment=\"Center\"/>" + T(z.T.ToString("dd.MM HH:mm", Liczby.IC), 12.5, Szary) + "</StackPanel><StackPanel Grid.Column=\"1\">" + T(z.Tytul, 14, Bialy, "SemiBold") + (string.IsNullOrEmpty(z.Opis) ? "" : T(z.Opis, 12.5, "#A0FFFFFF", "Normal", "Margin=\"0,2,0,0\"")) + "</StackPanel></Grid>"));
        }
        /// <summary>Dwie karty obok siebie; lewa, prawa: szerokości kolumn.</summary>
        public string Dwie(string lewa, string prawa, string a, string b, string dod = "") { return "<Grid " + dod + "><Grid.ColumnDefinitions><ColumnDefinition Width=\"" + a + "\"/><ColumnDefinition Width=\"14\"/><ColumnDefinition Width=\"" + b + "\"/></Grid.ColumnDefinitions>" + KartaSt(lewa) + KartaSt(prawa, "Grid.Column=\"2\"") + "</Grid>"; }

        public static readonly string[][] Strony = { new[] { "Start", "&#xE80F;" }, new[] { "Autopilot", "&#xE945;" }, new[] { "Raport", "&#xE9D9;" }, new[] { "Diagnoza", "&#xE9D5;" }, new[] { "Ustawienia", "&#xE713;" } };
        public FrameworkElement Rama()
        {
            string nav = string.Concat(Strony.Select(q => "<RadioButton x:Name=\"N" + q[0] + "\" Tag=\"" + q[0] + "\" GroupName=\"okNav\" Style=\"{StaticResource OkNav}\"><StackPanel Orientation=\"Horizontal\"><TextBlock Text=\"" + q[1] + "\" FontFamily=\"Segoe Fluent Icons, Segoe MDL2 Assets\" FontSize=\"15\" Margin=\"0,1,13,0\" VerticalAlignment=\"Center\"/><TextBlock Text=\"" + (q[0] == "Start" && j.En ? "Home" : E(q[0])) + "\"/></StackPanel></RadioButton>"));
            return Parsuj(OknoRama.Xaml.Replace("%XMLNS%", Xmlns).Replace("%NAV%", nav).Replace("%GRAJ%", E("Graj")).Replace("%MIN%", E("Zminimalizuj")).Replace("%X%", E("Zamknij (Esc)")));
        }
    }
}
