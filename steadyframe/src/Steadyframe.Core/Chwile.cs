// Co działo się w chwili przycięcia: dokładny czas klatki, doczytywane fragmenty mapy i odczyt z dysku co sekundę. Analiza porównuje to z resztą meczu,
// bo czynnik obecny przez pół meczu „zbiega się” z połową przycięć także wtedy, gdy nie ma z nimi nic wspólnego.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace Steadyframe.Core
{
    public sealed class Przyciecie { public double T, Ms; }

    /// <summary>Licznik odczytów dysku z grą; uchwyt bez praw do odczytu danych, więc bez uprawnień administratora.</summary>
    public sealed class LicznikDysku : IDisposable
    {
        [StructLayout(LayoutKind.Sequential)] struct Dysk { public long Czyt, Zap, CzasCzyt, CzasZap, Bezcz; public uint NCzyt, NZap, Kolejka, Podz; public long Kiedy; public uint Nr; [MarshalAs(UnmanagedType.ByValArray, SizeConst = 8)] public ushort[] Nazwa; }
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateFile(string n, uint prawa, uint wspol, IntPtr z, uint jak, uint flagi, IntPtr w); [DllImport("kernel32.dll", SetLastError = true)] static extern bool DeviceIoControl(IntPtr h, uint kod, IntPtr we, uint ile, out Dysk wy, uint rozm, out uint zwr, IntPtr o); [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
        IntPtr h = new IntPtr(-1); Dysk pop; bool jest; public double MB, Ms;
        public LicznikDysku(string folder) { string r = Path.GetPathRoot(Path.GetFullPath(folder)); if (r.Length >= 2 && r[1] == ':') h = CreateFile(@"\\.\" + r.Substring(0, 2), 0, 3, IntPtr.Zero, 3, 0, IntPtr.Zero); }
        /// <summary>Od poprzedniego odczytu: przeczytane MB i średni czas jednego odczytu. false = brak danych.</summary>
        public bool Czytaj()
        {
            if (h == new IntPtr(-1)) return false; Dysk d; uint z; if (!DeviceIoControl(h, 0x70020, IntPtr.Zero, 0, out d, (uint)Marshal.SizeOf(typeof(Dysk)), out z, IntPtr.Zero)) return false; bool b = jest; if (b) { MB = Math.Max(0, (d.Czyt - pop.Czyt) / 1048576.0); uint n = d.NCzyt - pop.NCzyt; Ms = n > 0 ? Math.Max(0, (d.CzasCzyt - pop.CzasCzyt) / 10000.0 / n) : 0; } pop = d; jest = true; return b;
        }
        public void Dispose() { if (h != new IntPtr(-1)) { CloseHandle(h); h = new IntPtr(-1); } }
    }

    /// <summary>Fragmenty dużej mapy (mp_…_tr.ff) użyte od poprzedniego sprawdzenia. Co 5 s tylko pliki ostatnio używanej mapy, co minutę wszystkie (zanim mapa jest znana: co 15 s); daty zostają w plikach, więc nic nie ginie.</summary>
    public sealed class SladyMapy
    {
        readonly Dictionary<string, List<string>> mapy = new Dictionary<string, List<string>>(StringComparer.OrdinalIgnoreCase); readonly Dictionary<string, DateTime> ost = new Dictionary<string, DateTime>(StringComparer.OrdinalIgnoreCase); string teraz; int nr;
        public SladyMapy(string folder) { foreach (string f in Directory.GetFiles(folder, "mp_*_tr.ff")) { Match m = Regex.Match(Path.GetFileName(f), "^mp_[a-z]+_[a-z]+", RegexOptions.IgnoreCase); if (!m.Success) continue; List<string> l; if (!mapy.TryGetValue(m.Value, out l)) mapy[m.Value] = l = new List<string>(); l.Add(f); } Nowe(); }
        public List<DateTime> Nowe()
        {
            List<DateTime> w = new List<DateTime>(); DateTime naj = DateTime.MinValue; string mn = null; bool wszystkie = nr % (teraz == null ? 3 : 12) == 0; nr++;
            foreach (KeyValuePair<string, List<string>> m in mapy) if (wszystkie || m.Key == teraz) foreach (string f in m.Value)
            { DateTime t, p; try { t = File.GetLastAccessTime(f); } catch (IOException) { continue; } catch (UnauthorizedAccessException) { continue; } bool byl = ost.TryGetValue(f, out p); ost[f] = t; if (!byl || t <= p) continue; w.Add(t); if (t > naj) { naj = t; mn = m.Key; } }
            if (mn != null) teraz = mn; return w;
        }
    }

    /// <summary>Zapis w trakcie gry do chwile_….csv: p = przycięcie (czas, ms), m = doczytany fragment mapy, d = odczyt z dysku (MB/s, ms na odczyt).</summary>
    public sealed class ZapisChwil : IDisposable
    {
        readonly string plik, folder; readonly Func<List<Przyciecie>> nowe; readonly Func<bool> wGrze; readonly Thread watek; readonly ManualResetEvent stop = new ManualResetEvent(false); readonly Action<string> log;
        public static string PlikObok(string plikLacza) { return Path.Combine(Path.GetDirectoryName(plikLacza) ?? "", Path.GetFileName(plikLacza).Replace("lacze_", "chwile_")); }
        public ZapisChwil(string plikLacza, string folderMap, Func<List<Przyciecie>> przyciecia, Func<bool> czyWGrze, Action<string> dziennik) { plik = PlikObok(plikLacza); folder = folderMap; nowe = przyciecia; wGrze = czyWGrze; log = dziennik; watek = new Thread(Petla) { IsBackground = true, Priority = ThreadPriority.Lowest, Name = "Chwile" }; watek.Start(); }
        void Petla()
        {
            try
            {
                SladyMapy mapa = null; using (LicznikDysku dysk = new LicznikDysku(folder)) for (int i = 0; ; i++)
                {
                    bool k = stop.WaitOne(1000); StringBuilder b = new StringBuilder(); DateTime t = DateTime.Now; if (dysk.Czytaj() && dysk.MB >= 1) b.Append("d;").Append(Czas.Unix(t).ToString("F0", Liczby.IC)).Append(';').Append(dysk.MB.ToString("0.#", Liczby.IC)).Append(';').Append(dysk.Ms.ToString("0.##", Liczby.IC)).Append("\r\n");
                    if (k || i % 5 == 4) { if (mapa == null) mapa = new SladyMapy(folder); else if (k || wGrze()) foreach (DateTime x in mapa.Nowe()) b.Append("m;").Append(Czas.Unix(x).ToString("F0", Liczby.IC)).Append("\r\n"); foreach (Przyciecie p in nowe()) b.Append("p;").Append(p.T.ToString("F0", Liczby.IC)).Append(';').Append(p.Ms.ToString("0.#", Liczby.IC)).Append("\r\n"); }
                    if (b.Length > 0) File.AppendAllText(plik, b.ToString(), new UTF8Encoding(false)); if (k) return;
                }
            }
            catch (Exception e) { log("Chwile przycięć: zapis przerwany – " + e.Message); }
        }
        public void Dispose() { stop.Set(); watek.Join(5000); }
    }

    /// <summary>Środek meczu (bez zrzutu i końca rundy) i progi „dużo jak na ten mecz”.</summary>
    public sealed class ProgiMeczu { public long Od, Do; public int Mapa; public double Dysk; }
    /// <summary>Odczytany plik chwil: przycięcia, doczytane fragmenty mapy i dysk co sekundę.</summary>
    public sealed class PlikChwil
    {
        public readonly List<Przyciecie> Przyciecia = new List<Przyciecie>(); readonly Dictionary<long, int> mapa = new Dictionary<long, int>(); readonly Dictionary<long, double[]> dysk = new Dictionary<long, double[]>(); public bool JestMapa { get { return mapa.Count > 0; } } public bool JestDysk { get { return dysk.Count > 0; } }
        public PlikChwil(string plik)
        {
            foreach (string x in Csv.Linie(plik)) { string[] k = x.Split(';'); double t; if (k.Length < 2 || !double.TryParse(k[1], System.Globalization.NumberStyles.Float, Liczby.IC, out t)) continue; long s = (long)Math.Floor(t / 1000); if (k[0] == "m") { int n; mapa.TryGetValue(s, out n); mapa[s] = n + 1; } else if (k[0] == "d" && k.Length >= 4) dysk[s] = new[] { Liczby.Parse(k[2]) ?? 0, Liczby.Parse(k[3]) ?? 0 }; else if (k[0] == "p") Przyciecia.Add(new Przyciecie { T = t, Ms = k.Length > 2 ? Liczby.Parse(k[2]) ?? 50 : 50 }); } Przyciecia.Sort((a, b) => a.T.CompareTo(b.T));
        }
        static PlikChwil ost; static string klucz; static readonly object blok = new object(); /// <summary>Ostatnio czytany plik zostaje w pamięci tylko na czas liczenia jednej sesji (trzy analizy czytają to samo).</summary>
        public static PlikChwil Wczytaj(string plik) { FileInfo f = new FileInfo(plik); string k = f.FullName + "|" + f.Length + "|" + f.LastWriteTimeUtc.Ticks; lock (blok) { if (k != klucz) { ost = new PlikChwil(plik); klucz = k; } return ost; } } public static void Zwolnij() { lock (blok) { ost = null; klucz = null; } }
        /// <summary>Seria przycięć obok siebie (do 2 s) = jedno zdarzenie; klatki od 300 ms to ekrany ładowania.</summary>
        public List<Przyciecie> Zdarzenia() { List<Przyciecie> w = new List<Przyciecie>(); double ost = double.MinValue; foreach (Przyciecie p in Przyciecia) { if (p.Ms >= 300) continue; if (p.T - ost > 2000) w.Add(p); ost = p.T; } return w; }
        int Mapa4(long s) { int r = 0, n; for (long q = s - 4; q <= s; q++) if (mapa.TryGetValue(q, out n)) r += n; return r; }
        public ProgiMeczu Progi(Mecz m)
        {
            ProgiMeczu g = new ProgiMeczu { Od = (long)(m.Od / 1000) + 90, Do = (long)(m.Do / 1000) - 30 }; if (g.Do - g.Od < 120) return null; List<double> mb = new List<double>(); List<int> mp = new List<int>(); for (long s = g.Od; s <= g.Do; s++) { double[] v; mb.Add(dysk.TryGetValue(s, out v) ? v[0] : 0); mp.Add(Mapa4(s)); }
            mb.Sort(); mp.Sort(); g.Dysk = Math.Max(20, mb[(int)(0.9 * (mb.Count - 1))]); g.Mapa = Math.Max(2, mp[(int)(0.9 * (mp.Count - 1))]); return g;   // mapa doczytuje się prawie cały czas – liczą się tylko chwile, gdy idzie jej najwięcej
        }
        public bool DuzaMapa(long s, ProgiMeczu g) { return Mapa4(s) > g.Mapa; } public bool DuzyDysk(long s, ProgiMeczu g) { double[] v; for (long q = s - 2; q <= s + 1; q++) if (dysk.TryGetValue(q, out v) && v[0] > g.Dysk) return true; return false; } public bool WolnyDysk(long s) { double[] v; for (long q = s - 2; q <= s + 1; q++) if (dysk.TryGetValue(q, out v) && v[1] >= 15) return true; return false; }
        /// <summary>Zdarzenia w środku meczu na godzinę – bez zrzutu, końca rundy i ładowania, więc mniej przypadku niż w „przycięciach w walce”.</summary>
        public double? NaGodzine(Mecz m, List<Przyciecie> zd) { ProgiMeczu g = Progi(m); return g == null ? (double?)null : Math.Round(zd.Count(p => p.T / 1000 >= g.Od && p.T / 1000 <= g.Do) * 3600.0 / (g.Do - g.Od + 1), 1); }
        public static void Uzupelnij(string plikLacza, List<Mecz> l) { string p = ZapisChwil.PlikObok(plikLacza); if (!File.Exists(p) || l.Count == 0) return; PlikChwil f = PlikChwil.Wczytaj(p); List<Przyciecie> zd = f.Zdarzenia(); foreach (Mecz m in l) if (m.JestMeczem) m.Zdarz = f.NaGodzine(m, zd); }
    }

    /// <summary>Jedno przycięcie na osi czasu: Rodzaj „l” = ładowanie, zrzut albo koniec rundy, „d” = doczytywanie, „s” = komputer lub sieć, „n” = nic się nie wyróżnia.</summary>
    public sealed class PunktOsi { public double T, Ms; public string Rodzaj = "n"; public List<string> Co = new List<string>(); }
    public static class OsPrzyciec
    {
        /// <summary>null = sesja sprzed dokładnych pomiarów (przed wersją 2.7). pasy: okresy dużego doczytywania mapy i dysku { od, do, 0 = mapa / 1 = dysk }.</summary>
        public static List<PunktOsi> Policz(string plikLacza, List<Mecz> mecze, List<double[]> pasy)
        {
            string p = ZapisChwil.PlikObok(plikLacza); if (!File.Exists(p)) return null; PlikChwil f = PlikChwil.Wczytaj(p); List<Okno> w = Podzial.Okna(plikLacza) ?? new List<Okno>(); double pS = w.Where(x => x.Ping.HasValue).Select(x => x.Ping.Value).DefaultIfEmpty(30).Average(), ping = Math.Max(100, 2 * pS); double? dM = Liczby.Mediana(w.Select(x => x.Dpc)); double dpc = Math.Max(20, 1.6 * (dM ?? 0));
            var mm = mecze.Where(m => m.JestMeczem).Select(m => new { M = m, G = f.Progi(m) }).ToList(); foreach (var m in mm) if (m.G != null) for (int k = 0; k < 2; k++) { double od = -1; for (long s = m.G.Od; s <= m.G.Do + 1; s++) { bool t = s <= m.G.Do && (k == 0 ? f.DuzaMapa(s, m.G) : f.DuzyDysk(s, m.G)); if (t && od < 0) od = s; if (!t && od >= 0) { pasy.Add(new[] { od * 1000, s * 1000.0, k }); od = -1; } } }
            List<PunktOsi> l = new List<PunktOsi>(); int oi = 0; foreach (Przyciecie x in f.Przyciecia)
            {
                PunktOsi q = new PunktOsi { T = x.T, Ms = Math.Round(x.Ms) }; long s = (long)Math.Floor(x.T / 1000); var m = mm.FirstOrDefault(y => x.T >= y.M.Od && x.T <= y.M.Do); ProgiMeczu g = m != null ? m.G : null; if (g == null || s < g.Od || s > g.Do || x.Ms >= 300) { q.Rodzaj = "l"; l.Add(q); continue; }
                if (f.DuzaMapa(s, g)) q.Co.Add("doczytywanie mapy"); if (f.WolnyDysk(s)) q.Co.Add("wolny odczyt z dysku"); else if (f.DuzyDysk(s, g)) q.Co.Add("odczyt z dysku"); int dc = q.Co.Count; while (oi < w.Count && w[oi].T < x.T) oi++; Okno o = oi < w.Count && w[oi].T - x.T <= 10000 ? w[oi] : null;   // okno 5 s, w którym było przycięcie
                if (o != null) { if (o.KartaProc >= 95) q.Co.Add("karta na 95–100%"); if (string.Equals(o.Limit, "moc", StringComparison.OrdinalIgnoreCase)) q.Co.Add("limit mocy karty"); if (o.RdzenMaks >= 95) q.Co.Add("rdzeń procesora na 95–100%"); if (!o.Ping.HasValue || o.Ping > ping) q.Co.Add("skok pingu"); if (o.Dpc >= dpc) q.Co.Add("przerwania sterowników"); if (o.Tlo.Length > 0) q.Co.Add("program w tle: " + Regex.Replace(o.Tlo.Split('|')[0], @"\s+[\d,]+( MB/s|%).*$", "")); }
                q.Rodzaj = dc > 0 ? "d" : q.Co.Count > 0 ? "s" : "n"; l.Add(q);
            }
            return l;
        }
    }

    public sealed class Czynnik
    {
        public string Id, Nazwa; public int N, Z; public double Zwykle; public double? Wariancja;   // N przycięć, Z z czynnikiem; Zwykle = udział czasu z czynnikiem
        public double Udzial { get { return N > 0 ? Z / (double)N : 0; } } public double Ile { get { return Udzial / Math.Max(Zwykle, 0.01); } } public double Pewnosc { get { double p = Math.Min(0.99, Math.Max(Zwykle, 0.005)); return N > 0 ? (Z - N * p) / Math.Sqrt(Wariancja.HasValue ? Math.Max(Wariancja.Value, N * 0.005 * 0.995) : N * p * (1 - p)) : 0; } }
        /// <summary>Wyraźnie częściej przy przycięciach niż zwykle i dotyczy co najmniej co czwartego.</summary>
        public bool Winny { get { return N >= 8 && Udzial >= 0.25 && Ile >= 1.7 && Pewnosc >= 3.5; } }
        public string Tekst { get { return Nazwa + " przy " + (int)Math.Round(100 * Udzial) + "% przycięć (zwykle " + (Zwykle > 0 && Zwykle < 0.005 ? "<1" : ((int)Math.Round(100 * Zwykle)).ToString(Liczby.IC)) + "% czasu)"; } }
    }
    public sealed class AnalizaPrzyciec
    {
        public List<Czynnik> Czynniki = new List<Czynnik>(); public int N, Okres; public bool Chwile;
        public List<Czynnik> Winne { get { return Czynniki.Where(c => c.Winny).OrderByDescending(c => c.Pewnosc).Take(2).ToList(); } }
        /// <summary>Przyczyna do pokazania; "" = za mało przycięć albo nic się nie wyróżnia.</summary>
        public string Przyczyna { get { List<string> l = Winne.Select(c => c.Tekst).ToList(); if (Okres > 0 && l.Count == 0) l.Add("przycięcia wracają co " + Okres + " s – wygląda na program działający w tle"); return string.Join(", ", l); } }

        /// <summary>Do raportu i Doradcy: przyczyna albo – gdy były dokładne pomiary – że nic się nie wyróżnia; "" = za mało danych.</summary>
        public string Opis { get { return Przyczyna.Length > 0 ? Przyczyna : Chwile && N >= 8 ? "w chwilach przycięć nic się nie wyróżnia (mapa, dysk, karta, procesor, ping, programy w tle) – najpewniej silnik gry" : ""; } }

        static readonly Dictionary<string, string> Nazwy = new Dictionary<string, string> { { "mapa", "doczytywanie dużych fragmentów mapy" }, { "dysk", "odczyt z dysku" }, { "wolny", "wolny odczyt z dysku" }, { "gpu", "karta na 95–100%" }, { "moc", "limit mocy karty" }, { "cpu", "rdzeń procesora na 95–100%" }, { "ping", "skok pingu" }, { "tlo", "program w tle" }, { "dpc", "przerwania sterowników" }, { "zegar", "spadek zegara karty" } };

        /// <summary>null = brak meczu albo pomiarów. Mecze bez pierwszych 90 i ostatnich 30 s (zrzut, koniec rundy). Seria przycięć obok siebie = jedno zdarzenie, klatki od 300 ms to ekrany ładowania.</summary>
        public static AnalizaPrzyciec Policz(string plikLacza, IEnumerable<Mecz> mecze)
        {
            List<Okno> w = Podzial.Okna(plikLacza); List<Mecz> l = mecze.Where(m => m.JestMeczem && m.Min >= 5).ToList(); if (w == null || l.Count == 0) return null; AnalizaPrzyciec a = new AnalizaPrzyciec();
            Dictionary<string, int[]> lic = new Dictionary<string, int[]>(); Action<string, bool, int> dod = (k, jest, ile) => { int[] x; if (!lic.TryGetValue(k, out x)) lic[k] = x = new int[4]; x[1]++; if (jest) x[0]++; x[3] += ile; if (jest) x[2] += ile; };   // chwil z czynnikiem, chwil, przycięć z czynnikiem, przycięć
            double pS = w.Where(x => x.Ping.HasValue).Select(x => x.Ping.Value).DefaultIfEmpty(30).Average(), ping = Math.Max(100, 2 * pS); double? dM = Liczby.Mediana(w.Select(x => x.Dpc)); double dpc = Math.Max(20, 1.6 * (dM ?? 0));
            foreach (Mecz m in l)
            {
                double od = m.Od + 90000, d = m.Do - 30000; List<Okno> q = w.Where(x => x.T >= od && x.T <= d && x.Fps > 0 && !(x.Opozn > 80)).ToList(); double? mhz = Liczby.Mediana(q.Where(x => x.KartaProc >= 50).Select(x => x.KartaMhz));
                foreach (Okno x in q)
                {
                    int ile = x.P50 > 0 ? 1 : 0; a.N += ile; dod("gpu", x.KartaProc >= 95, ile); dod("moc", string.Equals(x.Limit, "moc", StringComparison.OrdinalIgnoreCase), ile); dod("cpu", x.RdzenMaks >= 95, ile); dod("ping", !x.Ping.HasValue || x.Ping > ping, ile); dod("dpc", x.Dpc >= dpc, ile); bool t = false; for (int i = x.I; i <= Math.Min(w.Count - 1, x.I + 4); i++) if (w[i].Tlo.Length > 0) t = true; dod("tlo", t, ile); if (mhz > 0) dod("zegar", x.KartaProc >= 50 && x.KartaMhz < 0.9 * mhz, ile);
                }
            }
            string cp = ZapisChwil.PlikObok(plikLacza); List<double> prz = new List<double>(); if (File.Exists(cp)) Sekundy(cp, l, dod, prz, a);
            foreach (KeyValuePair<string, int[]> x in lic) if (x.Value[1] > 0) a.Czynniki.Add(new Czynnik { Id = x.Key, Nazwa = Nazwy[x.Key], N = x.Value[3], Z = x.Value[2], Zwykle = x.Value[0] / (double)x.Value[1] }); a.Okres = Rytm(prz); return a;
        }
        /// <summary>Kilka sesji razem: każda porównana z własnym tłem, więc różnice między sesjami nie udają przyczyny.</summary>
        public static AnalizaPrzyciec Razem(List<AnalizaPrzyciec> l)
        {
            AnalizaPrzyciec w = new AnalizaPrzyciec { N = l.Sum(a => a.N), Chwile = l.All(a => a.Chwile) }; foreach (IGrouping<string, Czynnik> g in l.SelectMany(a => a.Czynniki).GroupBy(c => c.Id)) { int n = g.Sum(c => c.N); if (n == 0) continue; w.Czynniki.Add(new Czynnik { Id = g.Key, Nazwa = g.First().Nazwa, N = n, Z = g.Sum(c => c.Z), Zwykle = g.Sum(c => c.N * c.Zwykle) / n, Wariancja = g.Sum(c => c.N * c.Zwykle * (1 - c.Zwykle)) }); } return w;
        }
        /// <summary>Ostatnie sesje z dokładnymi pomiarami (do 8), tylko mecze w danym trybie; null = mniej niż 2 sesje.</summary>
        public static AnalizaPrzyciec ZOstatnich(string katalog, string tryb, double cel, int watki, out int sesji)
        {
            List<AnalizaPrzyciec> l = new List<AnalizaPrzyciec>(); sesji = 0; string k = Path.Combine(katalog, "logi_lacza"); if (!Directory.Exists(k)) return null;
            foreach (string c in Directory.GetFiles(k, "chwile_*.csv").OrderByDescending(x => x, StringComparer.OrdinalIgnoreCase).Take(8)) { string p = Path.Combine(k, Path.GetFileName(c).Replace("chwile_", "lacze_")); if (!File.Exists(p)) continue; List<Mecz> m = Podzial.Policz(p, cel, null, watki); if (m == null) continue; SladyTrybu.Przypisz(m, p); AnalizaPrzyciec a = Policz(p, m.Where(x => x.Tryb == tryb)); if (a != null && a.Chwile && a.N > 0) l.Add(a); }
            sesji = l.Count; return l.Count >= 2 ? Razem(l) : null;
        }
        static void Sekundy(string plik, List<Mecz> l, Action<string, bool, int> dod, List<double> prz, AnalizaPrzyciec a)
        {
            PlikChwil f = PlikChwil.Wczytaj(plik); List<double> wszystkie = f.Przyciecia.Where(p => p.Ms < 300).Select(p => p.T).ToList(); HashSet<long> zd = new HashSet<long>(f.Zdarzenia().Select(p => (long)Math.Floor(p.T / 1000))); a.Chwile = true; a.N = 0;
            foreach (Mecz m in l)
            {
                ProgiMeczu g = f.Progi(m); if (g == null) continue; prz.AddRange(wszystkie.Where(t => t / 1000 >= g.Od && t / 1000 <= g.Do));
                for (long s = g.Od; s <= g.Do; s++) { int ile = zd.Contains(s) ? 1 : 0; a.N += ile; if (f.JestMapa) dod("mapa", f.DuzaMapa(s, g), ile); if (f.JestDysk) { dod("dysk", f.DuzyDysk(s, g), ile); dod("wolny", f.WolnyDysk(s), ile); } }
            }
        }
        /// <summary>Stały odstęp między przycięciami (5–120 s), np. program odzywający się co 30 s; 0 = brak rytmu.</summary>
        public static int Rytm(List<double> t)
        {
            if (t.Count < 12) return 0; List<double> x = new List<double>(); foreach (double v in t.OrderBy(v => v)) if (x.Count == 0 || v - x[x.Count - 1] > 2000) x.Add(v); if (x.Count < 12) return 0; int naj = 0; double wyn = 0;
            for (int p = 5; p <= 120; p++) { double c = 0, s = 0; foreach (double v in x) { double f = 2 * Math.PI * ((v / 1000) % p) / p; c += Math.Cos(f); s += Math.Sin(f); } double r = (c * c + s * s) / x.Count; if (r > wyn) { wyn = r; naj = p; } } return wyn >= 14 && wyn >= 0.45 * x.Count ? naj : 0;
        }
    }
}
