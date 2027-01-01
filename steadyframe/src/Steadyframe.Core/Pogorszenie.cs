// Samodzielne wykrywanie pogorszenia: tryb tej sesji na tle własnej normy (do 20 ostatnich meczów w tym samym trybie). Powiadomienie raz, dopóki tryb nie wróci do normy.
// Kopia historii: po sesji spakowany komplet plików historii w wybranym folderze (np. OneDrive).
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Odchylenie { public string Tryb = "", Co = "", Tekst = ""; public double Teraz, Zwykle, Sila; public int N, NHist; }

    public static class Pogorszenie
    {
        sealed class Miara { public string Id, Wzor, Fmt; public double Podloga, Prog; public int Znak; public Func<MeczH, double?> V; public Func<MeczH, double> Waga; }
        static readonly Miara[] Miary =
        {
            new Miara { Id = "op", Wzor = "opóźnienie {0} ms zamiast {1} ms", Fmt = "0.0", Podloga = 0.7, Prog = 2.5, Znak = 1, V = m => m.Opozn, Waga = m => m.Min ?? 0 }, new Miara { Id = "cel", Wzor = "czas na celu klatek {0}% zamiast {1}%", Fmt = "0", Podloga = 5, Prog = 15, Znak = -1, V = m => m.NaCelu, Waga = m => m.Min ?? 0 },
            new Miara { Id = "przyc", Wzor = "przycięcia w walce {0}/h zamiast {1}/h", Fmt = "0", Podloga = 4, Prog = 12, Znak = 1, V = m => m.MinWalki >= 5 ? m.P50Walka : null, Waga = m => m.MinWalki ?? 0 }
        };
        /// <summary>Wyraźne odchylenia sesji od normy trybu: co najmniej 20 min gry w trybie, 8 wcześniejszych meczów, różnica ponad próg i ponad 3 odchylenia.</summary>
        public static List<Odchylenie> Szukaj(Historia h, string plik)
        {
            List<Odchylenie> w = new List<Odchylenie>(); List<MeczH> mec = h.Mecze.Where(m => m.Min >= 10).ToList();
            foreach (IGrouping<string, MeczH> g in mec.Where(m => string.Equals(m.Plik, plik, StringComparison.OrdinalIgnoreCase)).GroupBy(m => m.Tryb))
            {
                List<MeczH> t = g.ToList(); if (t.Sum(m => m.Min ?? 0) < 20) continue; DateTime od = t.Min(m => m.T); bool bez = t[0].Bez; List<MeczH> st = mec.Where(m => m.T < od && m.Tryb == g.Key && m.Bez == bez).ToList(); st = st.Skip(Math.Max(0, st.Count - 20)).ToList();
                foreach (Miara q in Miary)
                {
                    List<double> v = st.Select(q.V).Where(x => x.HasValue).Select(x => x.Value).ToList(); List<MeczH> tt = t.Where(m => q.V(m).HasValue && q.Waga(m) > 0).ToList(); if (v.Count < 8 || tt.Count == 0) continue;
                    double teraz = tt.Sum(m => q.V(m).Value * q.Waga(m)) / tt.Sum(q.Waga), zw = Liczby.Mediana(v.Select(x => (double?)x)).Value, rozrzut = Math.Max(q.Podloga, 1.4826 * Liczby.Mediana(v.Select(x => (double?)Math.Abs(x - zw))).Value), roz = q.Znak * (teraz - zw); if (roz < q.Prog || roz < 3 * rozrzut) continue;
                    if (q.Id == "przyc" && tt.Sum(m => m.P50Walka.Value * m.MinWalki.Value / 60) < 6) continue; Func<double, string> f = x => x.ToString(q.Fmt, Liczby.IC).Replace('.', ',');
                    w.Add(new Odchylenie { Tryb = g.Key, Co = q.Id, Teraz = teraz, Zwykle = zw, N = tt.Count, NHist = v.Count, Sila = Math.Min(roz / q.Prog, 20), Tekst = string.Format(q.Wzor, f(teraz), f(zw)) });
                }
            }
            return w.OrderByDescending(x => x.Sila).ToList();
        }
        /// <summary>Tylko odchylenia jeszcze niezgłoszone; tryb, który wrócił do normy, może być zgłoszony ponownie.</summary>
        public static List<Odchylenie> Nowe(string plikStanu, List<Odchylenie> l, IEnumerable<string> grane, DateTime teraz)
        {
            JObj z = new JObj(), n = new JObj(); try { if (File.Exists(plikStanu)) z = Json.Obiekt(File.ReadAllText(plikStanu)); } catch (FormatException) { } HashSet<string> tr = new HashSet<string>(grane); List<Odchylenie> w = new List<Odchylenie>(); Func<Odchylenie, string> kl = o => o.Tryb + "|" + o.Co;
            foreach (string k in z.Klucze) { DateTime d; bool stare = !DateTime.TryParse(z.T(k), Liczby.IC, System.Globalization.DateTimeStyles.None, out d) || (teraz - d).TotalDays > 30; if (!stare && (!tr.Contains(k.Substring(0, Math.Max(0, k.IndexOf('|')))) || l.Any(o => kl(o) == k))) n[k] = z[k]; }
            foreach (Odchylenie o in l) if (!n.Ma(kl(o))) { n[kl(o)] = teraz.ToString("yyyy-MM-dd", Liczby.IC); w.Add(o); } if (Json.Zapisz(n) != Json.Zapisz(z)) { Directory.CreateDirectory(Path.GetDirectoryName(plikStanu)); Pliki.ZapiszBezpiecznie(plikStanu, Json.Zapisz(n), false); } return w;
        }
        /// <summary>Prawdopodobna przyczyna z tego, co program wie o sesji; "" = nieznana.</summary>
        public static string Przyczyna(Odchylenie o, Podsumowanie s, Historia h, string katalog)
        {
            if (o.Co == "przyc" && s.Analiza != null && s.Analiza.Przyczyna.Length > 0) return s.Analiza.Przyczyna; if (o.Co != "przyc" && s.Zwalnianie != null) return "karta zwalniała z gorąca"; TestAutopilota t = StanAutopilota.Wczytaj(Path.Combine(katalog, "autopilot.json")).Test; SesjaTestu x = t != null ? t.Sesje.LastOrDefault() : null;
            if (x != null && x.Wariant == "B" && (string.IsNullOrEmpty(x.Plik) || x.Plik == s.Plik)) return "sprawdzane ustawienie Autopilota (" + t.Nazwa + ")"; Dictionary<string, string> nz = new Dictionary<string, string> { { "sterownik", "nowy sterownik karty" }, { "gra", "aktualizacja gry" }, { "windows", "aktualizacja Windows" }, { "grafika", "zmienione ustawienia grafiki" }, { "fov", "zmienione pole widzenia" }, { "wentylatory", "zmienione wentylatory" } };
            MeczH ost = h.Mecze.LastOrDefault(m => m.Min >= 10 && m.Tryb == o.Tryb && !string.Equals(m.Plik, s.Plik, StringComparison.OrdinalIgnoreCase)); if (ost != null) foreach (KeyValuePair<string, List<Zmiana>> z in h.Zmiany().OrderByDescending(q => q.Value.Count > 0 ? q.Value.Max(y => y.T) : DateTime.MinValue)) if (nz.ContainsKey(z.Key) && z.Value.Any(y => y.P.Length > 0 && y.T > ost.T && y.T <= s.Koniec)) return nz[z.Key];   // zmiana od ostatniego meczu w tym trybie
            if (o.Co != "przyc") { double? a = Liczby.Srednia(h.Mecze.Where(m => string.Equals(m.Plik, s.Plik, StringComparison.OrdinalIgnoreCase) && m.Tryb == o.Tryb).Select(m => m.Karta95)), b = Liczby.Mediana(h.Mecze.Where(m => !string.Equals(m.Plik, s.Plik, StringComparison.OrdinalIgnoreCase) && m.Tryb == o.Tryb && m.Min >= 10).Select(m => m.Karta95)); if (a - b >= 25) return "karta częściej na 95–100% (cięższe sceny)"; }
            ProgramTla p = s.TloBezSystemu.FirstOrDefault(); return p != null && p.Proc >= 3 ? "program w tle: " + p.Nazwa : "";
        }
    }

    public sealed class WynikTermiki { public int Moc, N; public double Baza, Teraz, Roz; }
    /// <summary>Temperatura karty sprowadzona do tej samej mocy. Cięższy tryb gry grzeje bardziej, bo karta bierze więcej prądu – to nie jest sygnał. Ten sam rachunek co wykres termiki w raporcie.</summary>
    public static class Termika
    {
        public const double Prog = 3;
        /// <summary>Ostatnie 3–5 sesji (21 dni) na tle pierwszych 40% sesji z 90 dni, z tym samym stanem generatora klatek; null = za mało sesji.</summary>
        public static WynikTermiki Licz(Historia h)
        {
            Wiersz osw = h.Sesje.LastOrDefault(s => s.L("gpu_sr_c").HasValue && s.L("minuty") >= 20); if (osw == null) return null; bool bez = Historia.FgSesji(osw) == 1;   // bez generatora klatek procesor liczy więcej klatek i grzeje wspólny radiator – porównuję tylko takie same sesje
            var p = h.Sesje.Where(s => (Historia.FgSesji(s) == 1) == bez).Select(s => new { T = Czas.Minuta(s["data"] + " " + s["start"]), C = s.L("gpu_sr_c"), W = s.L("gpu_sr_w"), M = s.L("minuty") }).Where(x => x.T.HasValue && x.C.HasValue && x.W > 40 && x.M >= 20 && x.T >= h.Teraz.Date.AddDays(-90)).OrderBy(x => x.T).ToList(); if (p.Count < 8) return null;
            double mW = p.Average(x => x.W.Value), mC = p.Average(x => x.C.Value), cov = p.Sum(x => (x.W.Value - mW) * (x.C.Value - mC)), v = p.Sum(x => (x.W.Value - mW) * (x.W.Value - mW)), b = Math.Min(0.3, Math.Max(0, v > 0 ? cov / v : 0)); List<double> ws = p.Select(x => x.W.Value).OrderBy(x => x).ToList(); int moc = (int)Math.Floor(ws[ws.Count / 2] / 5 + 0.5) * 5;
            List<double?> n = p.Select(x => (double?)(x.C.Value + b * (moc - x.W.Value))).ToList(); int ile = Math.Max(3, (int)Math.Floor(p.Count * 0.4)); List<double?> o = n.Where((x, i) => i >= Math.Max(ile, p.Count - 5) && p[i].T >= h.Teraz.Date.AddDays(-21)).ToList(); if (o.Count < 3 || (p[p.Count - o.Count].T.Value - p[ile - 1].T.Value).TotalDays < 14) return null;   // początek musi być co najmniej 2 tygodnie wcześniej
            WynikTermiki w = new WynikTermiki { Moc = moc, N = o.Count, Baza = Liczby.Mediana(n.Take(ile)).Value, Teraz = Liczby.Mediana(o).Value }; w.Roz = Math.Round(w.Teraz - w.Baza, 1); return w;
        }
        /// <summary>Jedno powiadomienie, gdy karta jest cieplejsza od 3 °C przez kilka sesji; kolejne dopiero po powrocie do normy albo po 30 dniach.</summary>
        public static Powiadomienie Sygnal(WynikTermiki w, string plikStanu, DateTime teraz)
        {
            if (w == null) return null; List<Odchylenie> l = new List<Odchylenie>(); if (w.Roz >= Prog) l.Add(new Odchylenie { Tryb = "karta", Co = "termika", Teraz = w.Teraz, Zwykle = w.Baza }); if (Pogorszenie.Nowe(plikStanu, l, w.Roz < Prog - 1 ? new[] { "karta" } : new string[0], teraz).Count == 0) return null;
            return new Powiadomienie { Tytul = "Karta grzeje się bardziej niż kiedyś", Tekst = "O " + Liczby.Ms(w.Roz) + " °C więcej przy tej samej mocy (" + w.Moc + " W), od kilku sesji. Wyczyść wyloty i radiator z kurzu, odsłoń wloty pod laptopem i sprawdź temperaturę w pokoju.", Akcja = "diagnoza", Stan = "warn", Wazne = true };
        }
    }

    public static class KopiaHistorii
    {
        public const int Ile = 10; static readonly Regex Nazwa = new Regex(@"^Steadyframe_historia_\d{4}-\d\d-\d\d_\d{4}\.zip$", RegexOptions.IgnoreCase);
        /// <summary>OneDrive, a bez niego Dokumenty.</summary>
        public static string Domyslny() { string o = Komputer.Rej(@"HKEY_CURRENT_USER\Software\Microsoft\OneDrive", "UserFolder") as string; return Path.Combine(!string.IsNullOrEmpty(o) && Directory.Exists(o) ? o : Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), "Steadyframe"); }
        public static string Folder(Ustawienia u) { string f = u.Dane.T("kopiaFolder"); return f.Length > 0 ? f : Domyslny(); }
        /// <summary>Pliki historii (.csv, .json) w jednym archiwum; zapis jest sprawdzany, zostaje 10 najnowszych kopii. Zwraca ścieżkę.</summary>
        public static string Zrob(string katalog, string folder, DateTime teraz)
        {
            Directory.CreateDirectory(folder); List<FileInfo> l = new DirectoryInfo(katalog).GetFiles().Where(f => (f.Extension.Equals(".csv", StringComparison.OrdinalIgnoreCase) || f.Extension.Equals(".json", StringComparison.OrdinalIgnoreCase)) && f.Length < 50L * 1048576).ToList(); if (l.Count == 0) return null;
            string p = Path.Combine(folder, "Steadyframe_historia_" + teraz.ToString("yyyy-MM-dd_HHmm", Liczby.IC) + ".zip"), t = p + ".tmp"; using (FileStream fs = new FileStream(t, FileMode.Create)) using (ZipArchive z = new ZipArchive(fs, ZipArchiveMode.Create)) foreach (FileInfo f in l) { ZipArchiveEntry e = z.CreateEntry(f.Name, CompressionLevel.Optimal); e.LastWriteTime = f.LastWriteTime; using (Stream o = e.Open()) using (FileStream i = new FileStream(f.FullName, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) i.CopyTo(o); }
            int n; using (FileStream fs = File.OpenRead(t)) using (ZipArchive z = new ZipArchive(fs, ZipArchiveMode.Read)) n = z.Entries.Count; if (n != l.Count) { File.Delete(t); throw new IOException("kopia niepełna (" + n + " z " + l.Count + " plików)"); } if (File.Exists(p)) File.Delete(p); File.Move(t, p);
            foreach (FileInfo f in new DirectoryInfo(folder).GetFiles("Steadyframe_historia_*.zip").Where(f => Nazwa.IsMatch(f.Name)).OrderByDescending(f => f.Name, StringComparer.Ordinal).Skip(Ile)) f.Delete(); return p;
        }
    }
}
