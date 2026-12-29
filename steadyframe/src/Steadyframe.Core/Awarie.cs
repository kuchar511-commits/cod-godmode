// Awarie gry: grupy tych samych awarii, winny, czy wróciła po aktualizacji. Odpowiednik Statystyki_COD v55–v57 (odczyt).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Awaria { public DateTime T; public string Data, Moment, Modul, Kod, Sygnatura, Winny, Mapa, Sek, Raport; public string Klucz { get { return Sygnatura.Length > 0 ? Sygnatura : Modul + " " + Kod; } } }
    public sealed class GrupaAwarii { public string Klucz, Moment, Mapa, Winny, Modul, Kod, Stan, Wersja; public int N; public DateTime Ostatnia, Pierwsza; public List<int> Sek; public double GodzPo, Prog; public DateTime? OdNastepnej; }

    public sealed class AwarieGry
    {
        readonly Historia h; public readonly List<Awaria> Lista;
        public AwarieGry(Historia hist) { h = hist; Lista = Wczytaj(Path.Combine(h.Katalog, "historia_awarii.csv")); }
        static List<Awaria> Wczytaj(string p)
        {
            List<Awaria> w = new List<Awaria>();
            foreach (Wiersz r in Csv.Czytaj(p)) { DateTime t; if (!DateTime.TryParseExact(r["data"] + " " + r["czas"], "yyyy-MM-dd HH:mm:ss", Liczby.IC, System.Globalization.DateTimeStyles.None, out t)) continue; w.Add(new Awaria { T = t, Data = r.T("data"), Moment = r.T("moment"), Modul = r.T("modul"), Kod = r.T("kod"), Sygnatura = r.T("sygnatura"), Winny = r.T("winny"), Mapa = r.T("mapa"), Sek = r.T("sek"), Raport = r.T("raport") }); }
            return w;
        }
        static bool R(string s, string w) { return Regex.IsMatch(s ?? "", w, RegexOptions.IgnoreCase); }
        public static string KtoWinny(string modul, string gfx)
        {
            if (R(gfx, "DEVICE_(REMOVED|HUNG|RESET)|DRIVER_INTERNAL|TDR") || R(modul, "^(nv|ati|amd|igd|igx|dxgkrnl)")) return "sterownik";
            if (R(modul, @"^((sp|cod)?\d*-?cod|cod\d*|ntdll|kernelbase|ucrtbase)(\.(exe|dll))?$")) return "gra";
            return R(modul, @"\.dll$") && !R(modul, "^(d3d|dxgi|kernel|user32|msvc|vcruntime|win|combase)") ? "program" : "";
        }
        public int Ostatnie(int dni, string moment) { string od = h.Teraz.Date.AddDays(-dni + 1).ToString("yyyy-MM-dd", Liczby.IC); return Lista.Count(a => a.Moment == moment && string.CompareOrdinal(a.Data, od) >= 0); }
        public List<GrupaAwarii> Grupy() { return Grupy(Lista); }
        public List<GrupaAwarii> Grupy(IEnumerable<Awaria> awarie)
        {
            var wg = Csv.Czytaj(Path.Combine(h.Katalog, "historia_wersji.csv")).Where(r => string.Equals(r["skladnik"], "gra", StringComparison.OrdinalIgnoreCase)).Select(r => new { W = r.T("wersja"), Od = Czas.Minuta(r["od"]) ?? DateTime.MinValue }).ToList();
            var ses = h.Sesje.Select(s => new { T = Czas.Minuta(s["data"] + " " + s["start"]), H = Liczby.Parse0(s["minuty"]) / 60.0 }).Where(s => s.T.HasValue).ToList();
            Func<DateTime, DateTime, double> godz = (a, b) => ses.Where(s => s.T >= a && s.T < b).Sum(s => s.H); List<GrupaAwarii> wyn = new List<GrupaAwarii>();
            foreach (IGrouping<string, Awaria> g in awarie.OrderBy(a => a.T).GroupBy(a => a.Klucz, StringComparer.OrdinalIgnoreCase))
            {
                List<Awaria> l = g.ToList(); Awaria o = l[l.Count - 1]; int n = l.Count; string wO = "", wP = ""; DateTime? nast = null;
                foreach (var v in wg) if (v.Od <= o.T) wO = v.W; else if (!nast.HasValue) nast = v.Od; if (n >= 2) foreach (var v in wg) if (v.Od <= l[n - 2].T) wP = v.W;
                double prog = Math.Min(40, Math.Max(10, 2 * (n >= 2 ? godz(l[0].T, o.T) / (n - 1) : 5.0))), hPo = 0; string st = "czeka";
                if (nast.HasValue) { hPo = godz(nast.Value, DateTime.MaxValue); st = hPo >= prog ? "zniknela" : "sprawdzam"; } else if (wP.Length > 0 && wO.Length > 0 && !string.Equals(wP, wO, StringComparison.OrdinalIgnoreCase)) st = "wrocila";
                wyn.Add(new GrupaAwarii { Klucz = l[0].Klucz, N = n, Ostatnia = o.T, Pierwsza = l[0].T, Moment = o.Moment, Mapa = o.Mapa, Sek = l.Where(a => a.Sek.Length > 0).Select(a => (int)Math.Round(double.Parse(a.Sek, Liczby.IC))).ToList(), Winny = o.Winny.Length > 0 ? o.Winny : KtoWinny(o.Modul, ""), Modul = o.Modul, Kod = o.Kod, Stan = st, GodzPo = Math.Round(hPo, 1), Prog = Math.Round(prog), Wersja = wO, OdNastepnej = nast });
            }
            return wyn.OrderByDescending(g => g.Ostatnia).ToList();
        }
        /// <summary>Ostatnia awaria z raportu gry od podanej chwili (bez awarii przy wyjściu).</summary>
        public GrupaAwarii Sesji(DateTime od) { Awaria a = Lista.LastOrDefault(x => x.Raport.Length > 0 && x.T >= od && x.Moment != "wyjscie"); return a == null ? null : Grupy().FirstOrDefault(g => string.Equals(g.Klucz, a.Sygnatura, StringComparison.OrdinalIgnoreCase) || g.Ostatnia == a.T); }
        /// <summary>Powtarzalne awarie, które po aktualizacji gry nie wróciły – raz na awarię i wersję; pierwszy raz tylko zapamiętuje.</summary>
        public List<GrupaAwarii> Naprawione(string plikStanu)
        {
            JObj z = new JObj(); bool raz = !File.Exists(plikStanu); if (!raz) try { z = Json.Obiekt(File.ReadAllText(plikStanu)); } catch (FormatException) { } List<GrupaAwarii> n = Grupy().Where(g => g.Stan == "zniknela" && g.N >= 2 && g.Winny == "gra" && g.OdNastepnej > h.Teraz.AddDays(-60) && z.T(g.Klucz) != g.Wersja).ToList();
            if (n.Count > 0 || raz) { foreach (GrupaAwarii g in n) z[g.Klucz] = g.Wersja; Directory.CreateDirectory(Path.GetDirectoryName(plikStanu)); Pliki.ZapiszBezpiecznie(plikStanu, Json.Zapisz(z), false); } return raz ? new List<GrupaAwarii>() : n;
        }
        public static string OpisWinnego(GrupaAwarii g)
        {
            switch (g.Winny) { case "gra": return g.N >= 2 ? "ten sam błąd gry, nie sterownik ani karta" : "najpewniej błąd gry"; case "sterownik": return "sterownik albo karta graficzna"; case "program": return "obcy program w grze (" + g.Modul + ")"; default: return "przyczyna nieznana"; }
        }
        public static string OpisStanu(GrupaAwarii g)
        {
            string hg = Math.Round(g.GodzPo).ToString(Liczby.IC);
            switch (g.Stan) { case "wrocila": return "wróciła mimo aktualizacji gry"; case "zniknela": return "nie wróciła po aktualizacji gry (" + hg + " h grania)"; case "sprawdzam": return "po aktualizacji gry sprawdzam: " + hg + " z " + g.Prog.ToString(Liczby.IC) + " h grania bez niej"; default: return "czeka na aktualizację gry"; }
        }
        static bool Frontend(string m) { return (m ?? "").IndexOf("frontend", StringComparison.OrdinalIgnoreCase) >= 0; }
        public static string Krotko(GrupaAwarii g)
        {
            string gdzie = g.Moment == "mecz" ? "w meczu" + (g.Sek.Count > 0 ? " (w " + Math.Max(1, (int)Math.Ceiling(g.Sek[g.Sek.Count - 1] / 60.0)) + ". minucie)" : "") : g.Moment == "start" ? "przy starcie" : g.Moment == "wyjscie" ? "przy wyjściu" : Frontend(g.Mapa) ? "w lobby" : "w menu";
            return "gra wywaliła się " + gdzie + " – " + OpisWinnego(g) + (g.N >= 2 ? ", " + g.N + ". raz" : "") + (g.Stan == "wrocila" ? ", wróciła mimo aktualizacji gry" : "");
        }
        public string PrzyczynaWMeczu(int dni)
        {
            DateTime od = h.Teraz.Date.AddDays(-dni + 1); List<Awaria> a = Lista.Where(x => x.Moment == "mecz" && x.T >= od).ToList(); if (a.Count < 2) return ""; List<string> k = a.Select(x => x.Klucz).Distinct().ToList(); if (k.Count > 1) return "różne przyczyny, szczegóły w raporcie";
            GrupaAwarii g = Grupy().FirstOrDefault(x => string.Equals(x.Klucz, k[0], StringComparison.OrdinalIgnoreCase)); return g != null ? OpisWinnego(g) : "";
        }
    }
}
