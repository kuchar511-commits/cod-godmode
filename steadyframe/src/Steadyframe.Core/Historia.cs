// Historia sesji i meczów, cel klatek, normy, rekordy, werdykty zmian, podsumowanie tygodnia. Odpowiednik Statystyki_COD v62.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class MeczH
    {
        public DateTime T; public double? Min, NaCelu, Opozn, Prawdz, Karta95, P50Godz, P50Walka, MinWalki, P50Mapa, Zdarz; public string Rodzaj, Plik, Tryb = ""; public bool Bez;
    }
    public sealed class Norma { public int N; public double NaCelu; public double? Opozn; }
    public sealed class WynikWelcha { public double A, B, D, T; public int Pewnosc; }
    public sealed class Zmiana { public DateTime T; public string W, P, Opis; }
    public sealed class Werdykt { public string Skladnik, Ocena = "malo", Opis = "", Inne = "", Klucz; public Zmiana Zmiana; public int NA, NB; /// <summary>Pewność najmocniejszej z uznanych różnic; 0 = brak.</summary>
        public int Pewnosc; public WynikWelcha Opozn, NaCelu, Przyciecia, Prawdz; }
    public sealed class Rekordy { public List<string> Lista = new List<string>(); public MeczH NajCel, NajOpozn; public int SeriaM, SeriaMMax, SeriaS, SeriaSMax; public bool Czysta; }
    public sealed class PorownanieZmiany { public string Skladnik, W; public double Przed, Po; public int NPrzed, NPo; }
    public sealed class Trend { public double NaCeluTeraz, NaCelu; public double? Opozn; public int N, NHist; }
    public sealed class Tydzien { public int N, NL, NC; public double Godz; public List<TydzienTrybu> Tryby = new List<TydzienTrybu>(); public double? Opozn, Ping, PrzMecze, PrzWalka, Lekkie, Ciezkie, KartaC, LimitMocy; }
    public sealed class TydzienTrybu { public string Tryb; public int N; public double Godz; public double? NaCelu, Opozn, PrzWalka; }
    public sealed class PodsumowanieTygodnia { public DateTime Od, Do; public Tydzien A, B; public double? NajC, NajL; public string Tytul, Tekst; public bool Ostrzezenie; }

    public sealed class Historia
    {
        public const int CelBezFg = 120;
        public readonly string Katalog; public readonly PlikGry Gra; public readonly string Tryb; public readonly DateTime Teraz;
        public readonly List<Wiersz> Sesje; readonly Dictionary<string, string> graSesji = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        readonly Dictionary<string, bool> celBez = new Dictionary<string, bool>(StringComparer.OrdinalIgnoreCase); readonly Dictionary<string, int> fgPliku = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
        List<MeczH> mecze; int? cel;

        public Historia(string katalog, PlikGry gra, string tryb, DateTime teraz)
        {
            Katalog = katalog; Gra = gra; Tryb = tryb ?? ""; Teraz = teraz; Sesje = Csv.Czytaj(P("historia_sesji.csv"));
            foreach (Wiersz s in Sesje) { string pl = s.T("plik_lacza"); if (pl.Length == 0) continue; graSesji[pl] = s.T("gra"); celBez[pl] = (int)Math.Round(Liczby.Parse0(s["fps_limit"])) == CelBezFg && FgSesji(s) < 2;   // z generatorem celem jest zawsze limit gry (np. 237 → 240 Hz)
                fgPliku[pl] = FgSesji(s); }
        }
        string P(string n) { return Path.Combine(Katalog, n); }

        // ---------------------------------------------------------------- cel klatek i generator
        public static int FgSesji(Wiersz s)
        {
            double f = Liczby.Parse0(s["fps_sr"]), p = Liczby.Parse0(s["fps_prawdz"]); if (f == 0 || p == 0) return 0;
            double q = f / p; return q < 1.3 ? 1 : q < 2.05 ? 2 : q < 3.1 ? 3 : 4;
        }
        /// <summary>Limit gry, a bez generatora przy limicie 200+ cel 120 FPS (chyba że komputer zwykle dochodzi do limitu).</summary>
        public int Cel
        {
            get
            {
                if (cel.HasValue) return cel.Value;
                int l = Gra.Limit; if (l < 200 || Gra.Mnoznik != 1) { cel = l; return l; }
                List<double?> v = Ostatnie(Sesje.Where(s => FgSesji(s) == 1 && Liczby.Parse0(s["minuty"]) >= 20), 10).Select(s => s.L("fps_sr")).ToList();
                double? m = v.Count >= 3 ? Liczby.Mediana(v) : null; cel = m.HasValue && m.Value >= 0.85 * l ? l : CelBezFg; return cel.Value;
            }
        }
        public bool BezTeraz { get { return Cel == CelBezFg && Gra.Mnoznik == 1; } }
        public string Etykieta(string limit)
        {
            double d; int l = 0; if (!string.IsNullOrEmpty(limit) && double.TryParse(limit.Replace(',', '.'), System.Globalization.NumberStyles.Float, Liczby.IC, out d)) l = (int)Math.Round(d);
            if (l < 30) l = Cel; if (l == CelBezFg) return l + " FPS";
            if (l >= 30) { foreach (int hz in new[] { 60, 75, 90, 100, 120, 144, 160, 165, 170, 175, 180, 200, 240, 280, 300, 360, 480, 500, 540 }) if (hz >= l && hz - l <= 10) return hz + " Hz"; return l + " FPS"; }
            return "na limicie";
        }
        static List<T> Ostatnie<T>(IEnumerable<T> l, int n) { List<T> x = l.ToList(); return x.Count > n ? x.GetRange(x.Count - n, n) : x; }

        public bool SesjaDmz(string plik)
        {
            string g; if (!graSesji.TryGetValue(plik ?? "", out g)) g = "";
            if (g.IndexOf("DMZ", StringComparison.OrdinalIgnoreCase) >= 0) return true;
            if (g.Length > 0 && g.IndexOf("MP / WARZONE", StringComparison.OrdinalIgnoreCase) < 0 && Regex.IsMatch(g, "MW4|WARZONE|MULTIPLAYER|BLACK OPS", RegexOptions.IgnoreCase)) return false;
            return Tryb == "dmz";
        }

        // ---------------------------------------------------------------- tryb: z meczu, a w starszych wpisach z opisu sesji
        /// <summary>Tryb właśnie granej albo ocenianej sesji; null = taki jak w ostatniej sesji.</summary>
        public string TrybTeraz;
        public string TrybSesji(string plik) { string g; return graSesji.TryGetValue(plik ?? "", out g) ? SladyTrybu.ZOpisu(g) : ""; }
        /// <summary>Tryby meczów sesji w kolejności grania; bez meczów – z opisu sesji.</summary>
        public List<string> TrybySesji(string plik) { List<string> l = Mecze.Where(m => Rowne(m.Plik, plik) && m.Tryb.Length > 0).Select(m => m.Tryb).Distinct().ToList(); string t = TrybSesji(plik); if (l.Count == 0 && t.Length > 0) l.Add(t); return l; }
        /// <summary>Przycięcia w walce na godzinę – jedna liczba dla całego programu: z meczów sesji, a bez nich z zapisu sesji.</summary>
        public double? WalkaGodz(Wiersz s)
        {
            double? m = s.L("walka_min"), p = s.L("przyc50_walka"); if (!p.HasValue || !(m >= 5)) return null; string plik = s.T("plik_lacza"); List<MeczH> l = plik.Length > 0 ? Mecze.Where(x => Rowne(x.Plik, plik) && x.P50Walka.HasValue && x.MinWalki > 0).ToList() : new List<MeczH>(); double w = l.Sum(x => x.MinWalki.Value);
            return Math.Round(l.Count > 0 && Math.Abs(w - m.Value) <= 2 ? l.Sum(x => x.P50Walka.Value * x.MinWalki.Value) / w : p.Value * 60.0 / m.Value, 1);
        }
        /// <summary>Próg przycięć w walce dla sesji, według trybów jej meczów.</summary>
        public double ProgSesji(string plik, Func<string, double> prog) { List<MeczH> l = Mecze.Where(m => Rowne(m.Plik, plik) && m.MinWalki > 0).ToList(); return l.Count > 0 ? Progi.Wazony(l, m => m.Tryb, m => m.MinWalki.Value, prog) : prog(TrybSesji(plik).Length > 0 || Tryb != "wz" ? TrybSesji(plik) : Tryb); }
        string TrybWiersza(Wiersz r) { string t = r.T("tryb"); return t.Length > 0 ? t : TrybSesji(r.T("plik_lacza")); }
        bool Dmz(Wiersz r) { string t = r.T("tryb"); return t.Length > 0 ? t == "dmz" : SesjaDmz(r.T("plik_lacza")); }
        string Klasa { get { string t = TrybTeraz ?? (Sesje.Count > 0 ? SladyTrybu.ZOpisu(Sesje[Sesje.Count - 1].T("gra")) : ""); return t.Length > 0 ? t : Tryb; } }
        /// <summary>Sesja w tym samym trybie co teraz (nieznany z nieznanym).</summary>
        public bool TenSamTryb(Wiersz s) { return SladyTrybu.ZOpisu(s.T("gra")) == Klasa; }

        // ---------------------------------------------------------------- mecze
        static bool ZmianaInstancji(double min, double przerwa) { return min < 6 && przerwa >= -1 && przerwa <= 3; }
        public void OznaczInstancje(List<Mecz> l, string plik)
        {
            List<Mecz> m = l.Where(x => x.JestMeczem).ToList(); if (m.Count < 2) return; bool sd = SesjaDmz(plik);
            for (int i = 0; i < m.Count - 1; i++) if ((m[i].Tryb.Length > 0 ? m[i].Tryb == "dmz" : sd) && ZmianaInstancji((m[i].Do - m[i].Od) / 60000.0, (m[i + 1].Od - m[i].Do) / 60000.0)) m[i].Instancja = true;
        }
        static void OdDo(Wiersz r, out DateTime? od, out DateTime? d)
        {
            od = Czas.Minuta(r["data"] + " " + r["od"]); d = od.HasValue ? Czas.Minuta(r["data"] + " " + r["do"]) : null; if (od.HasValue && d.HasValue && d < od) d = d.Value.AddDays(1);
        }
        static string Txt(double? v) { return v.HasValue ? v.Value.ToString(Liczby.IC).Replace('.', ',') : ""; }
        static List<Wiersz> PolaczRestarty(List<Wiersz> w)   // rajd po restarcie gry = jeden
        {
            List<Wiersz> wyn = new List<Wiersz>(); Wiersz pop = null; DateTime? popDo = null; string popPlik = "";
            foreach (Wiersz r in w)
            {
                DateTime? od, d; OdDo(r, out od, out d); string plik = r.T("plik_lacza"); bool lacz = false;
                Match m = Regex.Match(plik, @"_(\d{8})_(\d{4})");
                if (pop != null && od.HasValue && popDo.HasValue && !string.Equals(plik, popPlik, StringComparison.OrdinalIgnoreCase) && m.Success)
                { DateTime? s = Czas.ZPliku("lacze_" + m.Groups[1].Value + "_" + m.Groups[2].Value); if (s.HasValue) { double p = (s.Value - popDo.Value).TotalMinutes; lacz = p >= -1 && p <= 3 && (od.Value - s.Value).TotalMinutes <= 3; } string t1 = pop.T("tryb"), t2 = r.T("tryb"); if (t1.Length > 0 && t2.Length > 0 && t1 != t2) lacz = false; }
                if (!lacz) { pop = r.Kopia(); popDo = d; popPlik = plik; wyn.Add(pop); continue; }
                double m1 = Liczby.Parse0(pop["min"]), m2 = Liczby.Parse0(r["min"]), w1 = Liczby.Parse0(pop["wmin"]), w2 = Liczby.Parse0(r["wmin"]);
                foreach (string k in new[] { "lim", "lat", "real", "gu", "gu95", "p50h", "p50p", "p50w", "zdh" })
                {
                    if (!pop.Ma(k)) continue; double? a = pop.L(k), b = r.L(k); double q1 = k == "p50w" ? w1 : m1, q2 = k == "p50w" ? w2 : m2;
                    pop[k] = Txt(a.HasValue && b.HasValue && q1 + q2 > 0 ? Math.Round((a.Value * q1 + b.Value * q2) / (q1 + q2), 1) : a ?? b);
                }
                pop["min"] = Txt(Math.Round(m1 + m2, 1)); if (pop.Ma("wmin")) pop["wmin"] = w1 + w2 > 0 ? Txt(Math.Round(w1 + w2, 1)) : "";
                double? g = pop.L("gu95"); if (g.HasValue) pop["rodzaj"] = g.Value >= 30 ? "ciezki" : "lekki";
                pop["do"] = r["do"]; pop["plik_lacza"] = plik; popDo = d; popPlik = plik;
            }
            return wyn;
        }
        public List<MeczH> Mecze
        {
            get
            {
                if (mecze != null) return mecze;
                List<Wiersz> w = PolaczRestarty(Csv.Czytaj(P("historia_meczow.csv"))); List<MeczH> wyn = new List<MeczH>();
                for (int i = 0; i < w.Count; i++)
                {
                    if (i + 1 < w.Count)
                    {
                        DateTime? o1, d1, o2, d2; OdDo(w[i], out o1, out d1); OdDo(w[i + 1], out o2, out d2);
                        if (d1.HasValue && o2.HasValue && ZmianaInstancji(Liczby.Parse0(w[i]["min"]), (o2.Value - d1.Value).TotalMinutes) && Dmz(w[i])) continue;
                    }
                    Wiersz r = w[i]; DateTime? t = Czas.Minuta(r["data"] + " " + r["od"]); if (!t.HasValue) continue; string pl = r.T("plik_lacza"); bool bz; if (!celBez.TryGetValue(pl, out bz)) bz = BezTeraz;
                    wyn.Add(new MeczH { T = t.Value, Min = r.L("min"), Rodzaj = r.T("rodzaj"), NaCelu = r.L("lim"), Opozn = r.L("lat"), Prawdz = r.L("real"), Karta95 = r.L("gu95"), P50Godz = r.L("p50h"), P50Walka = r.L("p50w"), MinWalki = r.L("wmin"), P50Mapa = r.L("p50p"), Zdarz = r.L("zdh"), Plik = pl, Bez = bz, Tryb = TrybWiersza(r) });
                }
                mecze = wyn.OrderBy(x => x.T).ToList(); return mecze;
            }
        }

        // ---------------------------------------------------------------- norma i trend
        public Norma NormaSesji(double limit, string pomin)
        {
            int fg = Gra.Mnoznik; pomin = pomin ?? "";
            List<Wiersz> w = Sesje.Where(s => !string.Equals(s.T("plik_lacza"), pomin, StringComparison.OrdinalIgnoreCase) && Liczby.Parse0(s["minuty"]) >= 20 && s.L("fps_limit_proc").HasValue && (limit <= 0 || Math.Abs(Liczby.Parse0(s["fps_limit"]) - limit) <= 10))
                .Where(s => { int x = FgSesji(s); return fg == 0 || x == 0 || x == fg; }).ToList();
            List<Wiersz> h = Ostatnie(w.Where(TenSamTryb), 10); if (h.Count < 5) return null;
            double? o = Liczby.Mediana(h.Select(s => s.L("opozn_sr"))); return new Norma { N = h.Count, NaCelu = Math.Round(Liczby.Mediana(h.Select(s => s.L("fps_limit_proc"))).Value), Opozn = o.HasValue ? Math.Round(o.Value, 1) : (double?)null };
        }
        public Trend TrendMeczy(List<Mecz> teraz, string pomin)   // każdy mecz na tle 20 ostatnich w tym samym trybie i z tym samym mnożnikiem
        {
            List<Mecz> m = teraz.Where(x => x.JestMeczem && x.NaCelu.HasValue && !x.Instancja).ToList(); if (m.Count == 0) return null; int fg = Gra.Mnoznik;
            List<Wiersz> wsz = MeczeWiersze().Where(r => { string pl = r.T("plik_lacza"); int f; fgPliku.TryGetValue(pl, out f); return !string.Equals(pl, pomin, StringComparison.OrdinalIgnoreCase) && (fg == 0 || f == 0 || f == fg); }).ToList();
            double su = 0, sM = 0, sH = 0, sO = 0, wO = 0; int n = 0, nh = 0; foreach (IGrouping<string, Mecz> g in m.GroupBy(x => x.Tryb.Length > 0 ? x.Tryb : Klasa))
            {
                List<Wiersz> h = Ostatnie(wsz.Where(r => TrybWiersza(r) == g.Key), 20); List<double?> vl = h.Select(r => r.L("lim")).Where(v => v.HasValue).ToList(), vo = h.Select(r => r.L("lat")).Where(v => v.HasValue).ToList(); if (vl.Count < 3) continue;
                double mi = g.Sum(x => x.Min); su += mi; sM += g.Sum(x => x.Min * x.NaCelu.Value); sH += mi * Liczby.Srednia(vl).Value; n += g.Count(); nh += vl.Count; if (vo.Count > 0) { sO += mi * Liczby.Srednia(vo).Value; wO += mi; }
            }
            if (su <= 0) return null; return new Trend { NaCeluTeraz = Math.Round(sM / su, 1), NaCelu = Math.Round(sH / su, 1), Opozn = wO > 0 ? Math.Round(sO / wO, 1) : (double?)null, N = n, NHist = nh };
        }
        List<Wiersz> MeczeWiersze()
        {
            List<Wiersz> w = PolaczRestarty(Csv.Czytaj(P("historia_meczow.csv"))), wyn = new List<Wiersz>();
            for (int i = 0; i < w.Count; i++)
            {
                if (i + 1 < w.Count) { DateTime? o1, d1, o2, d2; OdDo(w[i], out o1, out d1); OdDo(w[i + 1], out o2, out d2); if (d1.HasValue && o2.HasValue && ZmianaInstancji(Liczby.Parse0(w[i]["min"]), (o2.Value - d1.Value).TotalMinutes) && Dmz(w[i])) continue; }
                wyn.Add(w[i]);
            }
            return wyn;
        }

        /// <summary>Mecze przed ostatnią zmianą wersji (20) i po niej, ten sam generator; tylko 14 dni od zmiany. null = nie ma czego porównać.</summary>
        public PorownanieZmiany PoZmianie()
        {
            var v = Csv.Czytaj(P("historia_wersji.csv")).Where(r => r.T("od").Length > 0 && r.T("poprzednia").Length > 0).Select(r => new { T = Czas.Minuta(r["od"]), R = r }).Where(x => x.T.HasValue).OrderBy(x => x.T).LastOrDefault(); if (v == null || (Teraz - v.T.Value).TotalDays > 14) return null; int fg = Gra.Mnoznik;
            var m = MeczeWiersze().Select(r => new { T = Czas.Minuta(r["data"] + " " + r["od"]), R = r }).Where(x => x.T.HasValue).Where(x => { int f; fgPliku.TryGetValue(x.R.T("plik_lacza"), out f); return fg == 0 || f == 0 || f == fg; }).ToList(); string tr = TrybPorownania(m.Where(x => x.T < v.T).Select(x => TrybWiersza(x.R)), m.Where(x => x.T >= v.T).Select(x => TrybWiersza(x.R))); m = m.Where(x => TrybWiersza(x.R) == tr).ToList(); List<Wiersz> a = Ostatnie(m.Where(x => x.T < v.T).Select(x => x.R), 20), b = m.Where(x => x.T >= v.T).Select(x => x.R).ToList(); if (a.Count < 3 || b.Count == 0) return null;
            Func<List<Wiersz>, string, double?> sr = (l, k) => { double s = 0, w = 0; foreach (Wiersz r in l) { double? x = r.L(k); if (!x.HasValue) continue; double q = r.L("min") ?? 0; if (q == 0) q = 1; s += x.Value * q; w += q; } return w > 0 ? s / w : (double?)null; }; double? la = sr(a, "lim"), lb = sr(b, "lim"); if (!la.HasValue || !lb.HasValue) return null; return new PorownanieZmiany { Skladnik = v.R.T("skladnik"), W = v.R.T("wersja"), Przed = la.Value, Po = lb.Value, NPrzed = a.Count, NPo = b.Count };
        }

        /// <summary>Przed i po porównuje się w jednym trybie – w tym, w którym jest najwięcej meczów po obu stronach.</summary>
        static string TrybPorownania(IEnumerable<string> przed, IEnumerable<string> po)
        {
            List<string> a = przed.ToList(), b = po.ToList(); return a.Concat(b).Distinct().OrderByDescending(t => Math.Min(a.Count(x => x == t), b.Count(x => x == t))).ThenByDescending(t => b.Count(x => x == t)).FirstOrDefault() ?? "";
        }

        // ---------------------------------------------------------------- test Welcha, zmiany, werdykty
        /// <summary>Z jaką pewnością (50–99%) kierunek różnicy jest prawdziwy: rozkład t w przybliżeniu normalnym.</summary>
        public static int Pewnosc(double t, int stopnie)
        {
            t = Math.Abs(t); double n = Math.Max(1, stopnie), z = t * (1 - 1 / (4 * n)) / Math.Sqrt(1 + t * t / (2 * n)), k = 1 / (1 + 0.2316419 * z), f = Math.Exp(-z * z / 2) / Math.Sqrt(2 * Math.PI) * k * (0.319381530 + k * (-0.356563782 + k * (1.781477937 + k * (-1.821255978 + k * 1.330274429)))); return Math.Max(50, Math.Min(99, (int)Math.Round(100 * (1 - f))));
        }
        public static WynikWelcha Welch(IEnumerable<double?> a, IEnumerable<double?> b)
        {
            double[] x = a.Where(v => v.HasValue).Select(v => v.Value).ToArray(), y = b.Where(v => v.HasValue).Select(v => v.Value).ToArray(); if (x.Length < 5 || y.Length < 5) return null;
            double sa = x.Sum() / x.Length, sb = y.Sum() / y.Length, va = 0, vb = 0; foreach (double v in x) va += (v - sa) * (v - sa); va /= x.Length - 1; foreach (double v in y) vb += (v - sb) * (v - sb); vb /= y.Length - 1;
            double s = Math.Sqrt(va / x.Length + vb / y.Length), d = sb - sa; double tw = s > 1e-9 ? d / s : Math.Abs(d) < 1e-9 ? 0.0 : 99.0 * Math.Sign(d); return new WynikWelcha { A = sa, B = sb, D = d, T = tw, Pewnosc = Pewnosc(tw, x.Length + y.Length - 2) };
        }
        public Dictionary<string, List<Zmiana>> Zmiany()
        {
            Dictionary<string, List<Zmiana>> z = new Dictionary<string, List<Zmiana>>(StringComparer.OrdinalIgnoreCase);
            foreach (string pl in new[] { "historia_wersji.csv", "historia_ustawien.csv" })
                foreach (Wiersz r in Csv.Czytaj(P(pl))) { string k = r.T("skladnik"); if (!z.ContainsKey(k)) z[k] = new List<Zmiana>(); z[k].Add(new Zmiana { T = Czas.Minuta(r["od"]) ?? DateTime.MinValue, W = r.T("wersja"), P = r.T("poprzednia"), Opis = r.T("opis") }); }
            foreach (string k in z.Keys.ToList()) z[k] = z[k].OrderBy(x => x.T).ToList(); return z;
        }
        static string WCzasie(List<Zmiana> l, DateTime t) { string v = null; foreach (Zmiana x in l) { if (x.T <= t) v = x.W; else { if (v == null) v = x.P; break; } } return v; }
        static bool Rowne(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }
        public List<Werdykt> WerdyktyZmian()
        {
            Dictionary<string, List<Zmiana>> z = Zmiany(); List<MeczH> mec = Mecze.Where(m => m.Min >= 10 && m.T >= Teraz.AddDays(-45)).ToList(); List<Werdykt> wyn = new List<Werdykt>(); string[] ust = { "grafika", "wentylatory", "fov" };
            foreach (string sk in new[] { "wentylatory", "fov", "grafika", "sterownik", "gra", "windows" })
            {
                List<Zmiana> l; if (!z.TryGetValue(sk, out l) || l.Count == 0) continue; Zmiana v = l[l.Count - 1]; if (v.P.Length == 0 || v.T < Teraz.AddDays(-30)) continue;
                Dictionary<string, string> stale = new Dictionary<string, string>(); foreach (string k in ust) if (k != sk && z.ContainsKey(k)) stale[k] = WCzasie(z[k], v.T);
                Dictionary<string, string> nazwy = new Dictionary<string, string> { { "sterownik", "sterownik" }, { "gra", "aktualizacja gry" }, { "windows", "Windows" } };
                List<string> inne = nazwy.Keys.Where(k => k != sk && z.ContainsKey(k) && z[k].Any(x => x.P.Length > 0 && Math.Abs((x.T - v.T).TotalHours) <= 48)).Select(k => nazwy[k]).ToList();
                List<MeczH> ga = new List<MeczH>(), gb = new List<MeczH>();
                foreach (MeczH m in mec)
                {
                    string x = WCzasie(l, m.T); if (!Rowne(x, v.P) && !Rowne(x, v.W)) continue;
                    if (!ust.Contains(sk) && Rowne(x, v.W) && m.T < v.T) continue;
                    bool ok = true; foreach (KeyValuePair<string, string> s in stale) { string y = WCzasie(z[s.Key], m.T); if (!string.IsNullOrEmpty(y) && !string.IsNullOrEmpty(s.Value) && !Rowne(y, s.Value)) { ok = false; break; } }
                    if (!ok) continue; if (Rowne(x, v.W)) gb.Add(m); else ga.Add(m);
                }
                string tr = TrybPorownania(ga.Select(m => m.Tryb), gb.Select(m => m.Tryb)); List<MeczH> a = Ostatnie(ga.Where(m => m.Tryb == tr), 20), b = Ostatnie(gb.Where(m => m.Tryb == tr), 20);
                Werdykt r = new Werdykt { Skladnik = sk, Zmiana = v, NA = a.Count, NB = b.Count, Inne = string.Join(", ", inne), Klucz = sk + "|" + v.P + "|" + v.W + "|" + v.T.ToString("yyyyMMddHHmm", Liczby.IC) };
                if (a.Count >= 5 && b.Count >= 5)
                {
                    r.Opozn = Welch(a.Select(m => m.Opozn), b.Select(m => m.Opozn)); r.NaCelu = Welch(a.Select(m => m.NaCelu), b.Select(m => m.NaCelu)); r.Przyciecia = Welch(a.Where(m => m.MinWalki >= 5).Select(m => m.P50Walka), b.Where(m => m.MinWalki >= 5).Select(m => m.P50Walka));
                    List<bool> rodz = a.Concat(b).Select(m => m.Bez).Distinct().ToList(); if (rodz.Count > 1) r.NaCelu = null; if (rodz.Contains(true)) r.Prawdz = Welch(a.Select(m => m.Prawdz), b.Select(m => m.Prawdz));
                    int plus = 0, minus = 0; List<string> cz = new List<string>();
                    Ocena(r.Opozn, 0.5, -1, "opóźnienie {0} ms", "0.0", ref plus, ref minus, cz); Ocena(r.NaCelu, 3.0, 1, Etykieta(null) + " {0} pkt %", "0", ref plus, ref minus, cz); Ocena(r.Prawdz, 3.0, 1, "prawdziwe klatki {0}", "0", ref plus, ref minus, cz); Ocena(r.Przyciecia, 1.0, -1, "przycięcia w walce {0}/h", "0.0", ref plus, ref minus, cz);
                    r.Ocena = plus > 0 && minus > 0 ? "mieszane" : plus > 0 ? "lepiej" : minus > 0 ? "gorzej" : "bez"; r.Opis = string.Join(", ", cz); r.Pewnosc = new[] { new { W = r.Opozn, P = 0.5 }, new { W = r.NaCelu, P = 3.0 }, new { W = r.Prawdz, P = 3.0 }, new { W = r.Przyciecia, P = 1.0 } }.Where(x => x.W != null && Math.Abs(x.W.T) >= 2 && Math.Abs(x.W.D) >= x.P).Select(x => x.W.Pewnosc).DefaultIfEmpty(0).Max();
                }
                wyn.Add(r);
            }
            return wyn;
        }
        static void Ocena(WynikWelcha w, double prog, int dobrze, string wzor, string fmt, ref int plus, ref int minus, List<string> cz)
        {
            if (w == null || Math.Abs(w.T) < 2 || Math.Abs(w.D) < prog) return; if (Math.Sign(w.D) == dobrze) plus++; else minus++;
            cz.Add(string.Format(wzor, (w.D > 0 ? "+" : "−") + Math.Abs(w.D).ToString(fmt, Liczby.IC).Replace('.', ',')));
        }

        // ---------------------------------------------------------------- rekordy i serie
        public Rekordy RekordySesji(string plik)
        {
            Rekordy r = new Rekordy(); List<MeczH> mec = Mecze.Where(m => m.Min >= 10).ToList(), nowe = mec.Where(m => m.Plik.Length > 0 && Rowne(m.Plik, plik)).ToList();
            DateTime? t1 = nowe.Count > 0 ? nowe.Min(m => m.T) : (DateTime?)null; List<MeczH> stare = t1.HasValue ? mec.Where(m => m.T < t1.Value).ToList() : mec; bool bez = nowe.Count > 0 ? nowe[0].Bez : BezTeraz;
            Func<List<MeczH>, MeczH> cel1 = l => l.Where(m => m.NaCelu.HasValue && m.Bez == bez).OrderByDescending(m => m.NaCelu.Value).FirstOrDefault(), op1 = l => l.Where(m => m.Opozn > 0).OrderBy(m => m.Opozn.Value).FirstOrDefault();
            string ot = nowe.Count > 0 ? nowe[nowe.Count - 1].Tryb : mec.Count > 0 ? mec[mec.Count - 1].Tryb : ""; List<MeczH> wT = mec.Where(m => m.Tryb == ot).ToList(); r.NajCel = cel1(wT); r.NajOpozn = op1(wT); bool kilka = mec.Select(m => m.Tryb).Distinct().Count() > 1;
            foreach (string tb in nowe.Select(m => m.Tryb).Distinct().ToList())   // rekord tylko na tle tego samego trybu
            {
                List<MeczH> st = stare.Where(m => m.Tryb == tb).ToList(), nw = nowe.Where(m => m.Tryb == tb).ToList(); if (st.Count < 5) continue; string gdzie = kilka && tb.Length > 0 ? SladyTrybu.Krotko(tb) + ", " : ""; MeczH s = cel1(st), n = cel1(nw); if (s != null && n != null && n.NaCelu > s.NaCelu) r.Lista.Add(string.Format(Liczby.IC, "najwięcej czasu na {0}: {1}% ({4}mecz {2:HH:mm}, poprzedni rekord {3}%)", Etykieta(null), (int)Math.Round(n.NaCelu.Value), n.T, (int)Math.Round(s.NaCelu.Value), gdzie));
                s = op1(st); n = op1(nw); if (s != null && n != null && n.Opozn < s.Opozn - 0.05) r.Lista.Add(string.Format(Liczby.IC, "najniższe opóźnienie: {0} ms ({3}mecz {1:HH:mm}, poprzedni rekord {2} ms)", Liczby.Ms(n.Opozn), n.T, Liczby.Ms(s.Opozn), gdzie));
            }
            string trS = TrybSesji(plik); List<MeczH> w5 = mec.Where(m => m.P50Walka.HasValue && m.MinWalki >= 5 && m.Tryb == ot).OrderBy(m => m.T).ToList(); int bieg = 0, maks = 0; foreach (MeczH m in w5) if (m.P50Walka == 0) bieg++; else { maks = Math.Max(maks, bieg); bieg = 0; }
            r.SeriaM = bieg; r.SeriaMMax = Math.Max(bieg, maks); if (w5.Count > 0 && Rowne(w5[w5.Count - 1].Plik, plik) && bieg >= 3) r.Lista.Add((bieg > maks ? "rekordowa seria: " : "seria: ") + bieg + " " + Liczby.Odmiana(bieg, "mecz", "mecze", "meczów") + " z rzędu bez przycięć w walce");
            List<Wiersz> hs = Sesje.Where(s => Liczby.Parse0(s["walka_min"]) >= 5 && s.L("przyc50_walka").HasValue && SladyTrybu.ZOpisu(s.T("gra")) == trS).ToList(); int bS = 0, mS = 0; foreach (Wiersz s in hs) if (s.L("przyc50_walka") == 0) bS++; else { mS = Math.Max(mS, bS); bS = 0; }
            r.SeriaS = bS; r.SeriaSMax = Math.Max(bS, mS);
            if (hs.Count > 0 && Rowne(hs[hs.Count - 1].T("plik_lacza"), plik) && bS >= 1) { r.Czysta = true; r.Lista.Add("czysta sesja: 0 przycięć w " + (int)Math.Round(hs[hs.Count - 1].L("walka_min").Value) + " min walki" + (bS >= 2 ? " – " + bS + ". z rzędu" + (bS > mS ? " (rekord)" : "") : "")); }
            return r;
        }

        // ---------------------------------------------------------------- tydzień
        sealed class SesT { public DateTime T; public double? Min, Opozn, Ping, PM, MM, PG, GM, C, Lm; }
        public PodsumowanieTygodnia TydzienOd(DateTime pon)
        {
            pon = pon.Date; List<SesT> ses = Sesje.Select(s => new { s, t = Czas.Minuta(s["data"] + " " + s["start"]) }).Where(x => x.t.HasValue).Select(x => new SesT { T = x.t.Value, Min = x.s.L("minuty"), Opozn = x.s.L("opozn_sr"), Ping = x.s.L("ping_sr"), PM = x.s.L("przyc50_mecze"), MM = x.s.L("mecze_min"), PG = x.s.L("przyc50_gra"), GM = x.s.L("gra_min"), C = x.s.L("gpu_sr_c"), Lm = x.s.L("limit_mocy_proc") }).ToList();
            bool bezT = BezTeraz; List<MeczH> mec = Mecze;
            Func<DateTime, DateTime, Tydzien> licz = (od, d) =>
            {
                List<SesT> s = ses.Where(x => x.T >= od && x.T < d && x.Min >= 10).ToList(); List<MeczH> m = mec.Where(x => x.T >= od && x.T < d).ToList(); double p = 0, q = 0, wP = 0, wM = 0;
                foreach (SesT x in s) if (x.PM.HasValue && x.MM > 0) { p += x.PM.Value; q += x.MM.Value; } else if (x.PG.HasValue && x.GM > 0) { p += x.PG.Value; q += x.GM.Value; }
                foreach (MeczH x in m) if (x.P50Walka.HasValue && x.MinWalki > 0) { wP += x.P50Walka.Value * x.MinWalki.Value / 60.0; wM += x.MinWalki.Value; }
                List<MeczH> mL = m.Where(x => x.Rodzaj == "lekki").ToList(), mC = m.Where(x => x.Rodzaj == "ciezki").ToList(); Func<MeczH, double?> lim = x => x.Bez == bezT ? x.NaCelu : null; List<SesT> s20 = s.Where(x => x.Min >= 20).ToList();
                return new Tydzien { Tryby = TrybyTygodnia(m, bezT), N = s.Count, Godz = s.Count > 0 ? s.Sum(x => x.Min.Value) / 60.0 : 0.0, Opozn = Liczby.SredniaWazona(s, x => x.Opozn, x => x.Min), Ping = Liczby.SredniaWazona(s, x => x.Ping, x => x.Min), PrzMecze = q >= 10 ? p * 60.0 / q : (double?)null, PrzWalka = wM >= 10 ? wP * 60.0 / wM : (double?)null,
                    Lekkie = Liczby.SredniaWazona(mL, lim, x => x.Min), Ciezkie = Liczby.SredniaWazona(mC, lim, x => x.Min), NL = mL.Count, NC = mC.Count, KartaC = Liczby.SredniaWazona(s20, x => x.C, x => x.Min), LimitMocy = Liczby.SredniaWazona(s20, x => x.Lm, x => x.Min) };
            };
            Tydzien naj = null; for (int i = 1; i <= 4; i++) { Tydzien t = licz(pon.AddDays(-7 * i), pon.AddDays(-7 * (i - 1))); if (t.KartaC.HasValue && (naj == null || t.KartaC < naj.KartaC)) naj = t; }
            PodsumowanieTygodnia w = new PodsumowanieTygodnia { Od = pon, Do = pon.AddDays(6), A = licz(pon, pon.AddDays(7)), B = licz(pon.AddDays(-7), pon), NajC = naj != null ? naj.KartaC : null, NajL = naj != null ? naj.LimitMocy : null }; Opisz(w); return w;
        }
        /// <summary>Mecze tygodnia osobno dla BR, DMZ i multi (średnie ważone czasem meczu albo walki).</summary>
        static List<TydzienTrybu> TrybyTygodnia(List<MeczH> m, bool bez)
        {
            return new[] { "wz", "dmz", "mp" }.Select(t => m.Where(x => x.Tryb == t).ToList()).Where(l => l.Count > 0).Select(l => { double wm = l.Where(x => x.P50Walka.HasValue).Sum(x => x.MinWalki ?? 0); return new TydzienTrybu { Tryb = l[0].Tryb, N = l.Count, Godz = l.Sum(x => x.Min ?? 0) / 60.0, NaCelu = Liczby.SredniaWazona(l, x => x.Bez == bez ? x.NaCelu : null, x => x.Min), Opozn = Liczby.SredniaWazona(l, x => x.Opozn, x => x.Min), PrzWalka = wm >= 10 ? Liczby.SredniaWazona(l, x => x.P50Walka, x => x.MinWalki) : null }; }).ToList();
        }
        static string Roz(double? x, double? y, double prog)
        {
            if (!x.HasValue || !y.HasValue) return ""; double d = x.Value - y.Value; if (Math.Abs(d) < prog) return " (=)";
            return " (" + (d > 0 ? "+" : "−") + (prog >= 1 ? ((int)Math.Round(Math.Abs(d))).ToString(Liczby.IC) : Liczby.Ms(Math.Abs(d))) + ")";
        }
        void Opisz(PodsumowanieTygodnia p)
        {
            Tydzien a = p.A, b = p.B; if (a.N == 0) return; List<string> cz = new List<string>(); Func<double?, string> c0 = v => ((int)Math.Round(v.Value)).ToString(Liczby.IC);
            if (a.Tryby.Count > 1) foreach (TydzienTrybu t in a.Tryby)   // kilka trybów: każdy osobno, bo mają inne klatki, opóźnienie i przycięcia
            {
                TydzienTrybu q = b.Tryby.FirstOrDefault(x => x.Tryb == t.Tryb) ?? new TydzienTrybu(); List<string> w = new List<string> { Liczby.Ms(Math.Round(t.Godz, 1)) + " h" }; if (t.NaCelu.HasValue) w.Add(c0(t.NaCelu) + "% czasu " + (Cel < 30 ? "na limicie" : "na " + Etykieta(null)) + Roz(t.NaCelu, q.NaCelu, 2)); if (t.Opozn.HasValue) w.Add(Liczby.Ms(Math.Round(t.Opozn.Value, 1)) + " ms" + Roz(t.Opozn, q.Opozn, 0.3)); if (t.PrzWalka.HasValue) w.Add("przycięcia " + c0(t.PrzWalka) + "/h" + Roz(t.PrzWalka, q.PrzWalka, 1)); cz.Add(SladyTrybu.Krotko(t.Tryb) + ": " + string.Join(", ", w));
            }
            bool jeden = a.Tryby.Count < 2; List<string> k = new List<string>(); if (jeden && a.Lekkie.HasValue) k.Add("lekkie " + c0(a.Lekkie) + "%" + Roz(a.Lekkie, b.Lekkie, 2)); if (jeden && a.Ciezkie.HasValue) k.Add("ciężkie " + c0(a.Ciezkie) + "%" + Roz(a.Ciezkie, b.Ciezkie, 2)); if (k.Count > 0) cz.Add(Etykieta(null) + " – " + string.Join(", ", k));
            if (jeden && a.Opozn.HasValue) cz.Add("opóźnienie " + Liczby.Ms(a.Opozn) + " ms" + Roz(a.Opozn, b.Opozn, 0.3));
            if (jeden) { if (a.PrzWalka.HasValue) cz.Add("przycięcia w walce " + Liczby.Ms(a.PrzWalka) + "/h" + Roz(a.PrzWalka, b.PrzWalka, 0.9)); else if (a.PrzMecze.HasValue) cz.Add("przycięcia w meczach " + c0(a.PrzMecze) + "/h" + Roz(a.PrzMecze, b.PrzMecze, 2)); }
            if (a.KartaC.HasValue) cz.Add("karta " + c0(a.KartaC) + " °C" + Roz(a.KartaC, b.KartaC, 1) + (a.LimitMocy.HasValue ? ", limit mocy " + c0(a.LimitMocy) + "% czasu" : ""));
            WynikTermiki cieplo = Termika.Licz(this); string ost = ""; if (a.KartaC.HasValue && p.NajC.HasValue && a.KartaC - p.NajC >= 3 && (cieplo == null || cieplo.Roz >= 2)) ost = " Karta cieplejsza o " + c0(a.KartaC - p.NajC) + " °C niż w najlepszym z 4 poprzednich tygodni – sprawdź kurz w wylotach i radiatorze, wolne wloty pod laptopem i temperaturę w pokoju.";
            int nM = a.NL + a.NC; cz.Add(a.N + " " + Liczby.Odmiana(a.N, "sesja", "sesje", "sesji") + (nM > 0 ? ", " + nM + " " + Liczby.Odmiana(nM, "mecz", "mecze", "meczów") : ""));
            p.Tytul = string.Format(Liczby.IC, "Tydzień {0:dd.MM}–{1:dd.MM}: {2} h gry", p.Od, p.Do, Liczby.Ms(a.Godz)) + (b.N > 0 ? " (" + (a.Godz >= b.Godz ? "+" : "−") + Liczby.Ms(Math.Abs(a.Godz - b.Godz)) + " h)" : "");
            p.Tekst = string.Join(" · ", cz) + (b.N > 0 ? ". W nawiasach: zmiana względem poprzedniego tygodnia." : "") + ost; p.Ostrzezenie = ost.Length > 0;
        }
    }
}
