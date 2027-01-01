// Klatki z prawdziwej gry: PresentMon od Intela czyta zdarzenia Windows, bez wstrzykiwania i bez otwierania procesu gry.
// LicznikKlatek liczy, PomiarKlatek prowadzi program PresentMon.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading;

namespace Steadyframe.Core
{
    /// <summary>Jedno okno pomiaru (5 s). Wartości zaokrąglone do 0,1 – tak trafiają do pliku łącza.</summary>
    public sealed class OknoKlatek
    {
        public double Fps, Low1, MaksMs, Opozn, Prawdz; public int P25, P50, N, OpoznN, OdWejscia, Silnik, Karta, Obraz;
        static string I(double v) { return ((int)Math.Round(v)).ToString(Liczby.IC); }
        /// <summary>Kolumny fps;fps_low1;przyc50;opozn_ms;prawdz_fps.</summary>
        public static string Csv(OknoKlatek k) { return k == null ? ";;;;;" : ";" + I(k.Fps) + ";" + I(k.Low1) + ";" + k.P50 + ";" + (k.OpoznN > 0 ? I(k.Opozn) : "") + ";" + (k.Prawdz > 0 ? I(k.Prawdz) : ""); }
        /// <summary>Kolumna przyc_rodzaj: silnik gry:karta:wyświetlanie; pusta bez przycięć.</summary>
        public static string CsvRodzaj(OknoKlatek k) { return k == null || k.Silnik + k.Karta + k.Obraz <= 0 ? ";" : ";" + k.Silnik + ":" + k.Karta + ":" + k.Obraz; }
    }

    public enum TrybCelu { BezGeneratora = 0, Generator = 1, CelBezGeneratora = 2 }   // CelBezGeneratora: limit to cel (120) i liczy się od pełnej wartości

    public sealed class LicznikKlatek
    {
        sealed class Obraz   // jeden łańcuch wymiany (swap chain): gra albo nakładka
        {
            public readonly List<double> Ms = new List<double>(2048), Opozn = new List<double>(1024), Gra = new List<double>(1024), Czeka = new List<double>(); public int OdWejscia; public readonly int[] Rodzaj = new int[3]; public double Procesor = -1, Karta = -1;
            public void Nowe() { Ms.Clear(); Opozn.Clear(); Gra.Clear(); OdWejscia = 0; Rodzaj[0] = Rodzaj[1] = Rodzaj[2] = 0; }   // przycięcia czekające na klatkę gry przechodzą do następnego okna
        }
        readonly object b = new object(); readonly Dictionary<string, Obraz> obrazy = new Dictionary<string, Obraz>(); readonly int limit, limitMenu; readonly TrybCelu tryb; readonly bool wejscie; int iCzas = -1, iQpc = -1, iSwap = -1, iDisp = -1, iLat = -1, iSim = -1, iIn = -1, iCpu = -1, iGpu = -1;
        readonly long[] hist = new long[2001], histG = new long[2001], histLat = new long[2001]; long nKl, nKlG, h25, h50, h50g, h25g, okienCel, okienLim, okienWszystkie, nLat, nWe, nSim, sP, sK, sW; double sumMs, sumMsG, maxMs, sumLat, sumSim;
        public LicznikKlatek(int limitFps, int limitMenuFps, TrybCelu cel, bool opoznienieOdMyszy) { limit = limitFps; limitMenu = limitMenuFps; tryb = cel; wejscie = opoznienieOdMyszy; }
        sealed class Chwila { public string Lancuch; public double T, Ms; } readonly List<Chwila> chwile = new List<Chwila>(); double przes = double.NaN; string glowny = "";
        /// <summary>Przycięcia (≥50 ms) obrazu gry od ostatniego pytania, z czasem zegarowym: z licznika QPC początku klatki, a bez niego z najmniejszej różnicy między nadejściem wiersza a czasem PresentMona.</summary>
        public List<Przyciecie> Chwile()
        {
            lock (b) { List<Przyciecie> l = double.IsNaN(przes) ? new List<Przyciecie>() : chwile.Where(x => glowny.Length == 0 || x.Lancuch == glowny).Select(x => new Przyciecie { T = x.T + przes, Ms = x.Ms }).ToList(); chwile.Clear(); return l; }
        }
        public int Limit { get { return limit; } } public long Klatki { get { lock (b) return nKl; } } public bool Cokolwiek { get { lock (b) return okienWszystkie > 0; } }

        static bool Pole(string[] k, int i, out double v) { v = 0; return i >= 0 && i < k.Length && double.TryParse(k[i], NumberStyles.Float, Liczby.IC, out v); } static double R(double v) { return Math.Round(v, 1); }
        static void Do(long[] h, double ms) { int q = (int)(ms * 10); h[q > 2000 ? 2000 : q]++; }

        /// <summary>Jeden wiersz CSV z PresentMona (pierwszy to nagłówek).</summary>
        public void Linia(string l)
        {
            if (l.Length == 0) return; string[] k = l.Split(',');
            if (k[0] == "Application") { Func<string, int> n = x => Array.IndexOf(k, x); lock (b) { przes = double.NaN; chwile.Clear(); iCzas = n("TimeInMs"); iQpc = n("CPUStartQPCTimeInMs"); iSwap = n("SwapChainAddress"); iDisp = n("MsBetweenDisplayChange"); iLat = n("MsPCLatency"); iSim = n("MsBetweenSimulationStart"); iIn = wejscie ? n("MsAllInputToPhotonLatency") : -1; iCpu = n("MsCPUBusy"); iGpu = n("MsGPUBusy"); } return; }
            double ms, v; if (!Pole(k, iDisp, out ms) || ms <= 0 || ms > 5000) return;   // klatka niewyświetlona
            string s = iSwap >= 0 && iSwap < k.Length ? k[iSwap] : "";
            lock (b)
            {
                Obraz o; if (!obrazy.TryGetValue(s, out o)) obrazy[s] = o = new Obraz(); o.Ms.Add(ms); double cz; if (iQpc >= 0) { double za; if (ms >= 50 && chwile.Count < 5000 && Pole(k, iQpc, out cz) && (za = Stopwatch.GetTimestamp() * 1000.0 / Stopwatch.Frequency - cz) > -1000 && za < 30000) { przes = 0; chwile.Add(new Chwila { Lancuch = s, T = Czas.Unix(DateTime.Now) - za, Ms = ms }); } } else if (Pole(k, iCzas, out cz)) { double p0 = Czas.Unix(DateTime.Now) - cz; if (double.IsNaN(przes) || p0 < przes) przes = p0; if (ms >= 50 && chwile.Count < 5000) chwile.Add(new Chwila { Lancuch = s, T = cz, Ms = ms }); }
                if (Pole(k, iLat, out v) && v > 0 && v < 1000) o.Opozn.Add(v); else if (Pole(k, iIn, out v) && v > 0 && v < 1000) { o.Opozn.Add(v); o.OdWejscia++; }   // bez znaczników Reflex: od myszy / klawiatury do obrazu
                double gra; bool maGre = Pole(k, iSim, out gra) && gra > 0.2 && gra < 1000; if (maGre) o.Gra.Add(gra);
                if (Pole(k, iCpu, out v) && v >= 0 && v < 5000) o.Procesor = v; if (Pole(k, iGpu, out v) && v >= 0 && v < 5000) o.Karta = v;
                // przycięcie czeka na najbliższą klatkę policzoną przez grę: długi odstęp klatek gry = stanęła gra albo karta, krótki = gra zdążyła, a obraz przyszedł późno
                if (ms >= 50 && o.Czeka.Count < 50) o.Czeka.Add(ms); if (!maGre || o.Czeka.Count == 0) return;
                foreach (double p in o.Czeka) o.Rodzaj[gra >= Math.Min(40.0, 0.6 * p) ? (o.Karta > o.Procesor ? 1 : 0) : 2]++; o.Czeka.Clear();
            }
        }

        /// <summary>Zamyka okno. Obraz gry = łańcuch z największą liczbą klatek; null = mniej niż 5 klatek.</summary>
        public OknoKlatek Okno(bool wGrze)
        {
            lock (b)
            {
                Obraz o = null; foreach (KeyValuePair<string, Obraz> x in obrazy) if (o == null || x.Value.Ms.Count > o.Ms.Count) { o = x.Value; glowny = x.Key; }
                try
                {
                    if (o == null || o.Ms.Count < 5) return null; List<double> l = o.Ms; double suma = 0, mx = 0; int c25 = 0, c50 = 0; foreach (double ms in l) { suma += ms; if (ms > mx) mx = ms; if (ms >= 25) c25++; if (ms >= 50) c50++; } l.Sort();
                    double p99 = l[Math.Max(0, Math.Min(l.Count - 1, (int)Math.Ceiling(l.Count * 0.99) - 1))], fps = suma > 0 ? l.Count * 1000.0 / suma : 0, sL = 0, sS = 0; foreach (double v in o.Opozn) sL += v; foreach (double v in o.Gra) sS += v;
                    double op = o.Opozn.Count > 0 ? sL / o.Opozn.Count : 0, prawdz = o.Gra.Count >= 5 && sS > 0 ? o.Gra.Count * 1000.0 / sS : 0; okienWszystkie++;
                    if (wGrze && (limitMenu <= 0 || fps > limitMenu + 5))   // menu i lobby (limit klatek w menu) poza meczem
                    {
                        foreach (double ms in l) Do(hist, ms); nKl += l.Count; sumMs += suma; maxMs = Math.Max(maxMs, mx); h25 += c25; h50 += c50;
                        if (tryb != TrybCelu.Generator || prawdz <= 0 || fps >= prawdz * 1.8)   // okno z niedziałającym generatorem (killcam, odrodzenie) poza „samą grą”
                        { okienCel++; if (limit > 0 && fps >= (tryb == TrybCelu.CelBezGeneratora ? limit : limit * 0.93)) okienLim++; h25g += c25; h50g += c50; sumMsG += suma; nKlG += l.Count; foreach (double ms in l) Do(histG, ms); sP += o.Rodzaj[0]; sK += o.Rodzaj[1]; sW += o.Rodzaj[2]; }
                        if (op <= 80) { foreach (double v in o.Opozn) Do(histLat, v); nLat += o.Opozn.Count; sumLat += sL; nWe += o.OdWejscia; }   // średnio ponad 80 ms = ładowanie
                        if (o.Gra.Count >= 5) { nSim += o.Gra.Count; sumSim += sS; }
                    }
                    return new OknoKlatek { Fps = R(fps), Low1 = R(p99 > 0 ? 1000.0 / p99 : 0), MaksMs = R(mx), P25 = c25, P50 = c50, N = l.Count, Opozn = R(op), OpoznN = o.Opozn.Count, OdWejscia = o.OdWejscia, Prawdz = R(prawdz), Silnik = o.Rodzaj[0], Karta = o.Rodzaj[1], Obraz = o.Rodzaj[2] };
                }
                finally { foreach (Obraz x in obrazy.Values) x.Nowe(); }
            }
        }

        static double Kwantyl(long[] h, double q) { long r = 0, s = 0; foreach (long v in h) r += v; if (r == 0) return 0; long cel = (long)Math.Ceiling(r * q); for (int i = 0; i < h.Length; i++) { s += h[i]; if (s >= cel) return (i + 0.5) / 10.0; } return 0; }
        static double Low(long[] h, double q) { double k = Kwantyl(h, q); return k > 0 ? 1000.0 / k : 0; }
        /// <summary>Podsumowanie sesji (te same pola co w 2.0) – wejście dla KlatkiSesji.Z.</summary>
        public JObj Sesja()
        {
            JObj s = new JObj(); Action<string, double> d = (k, v) => s[k] = v; lock (b)
            {
                d("klatki", nKl); d("sek", R(sumMs / 1000)); d("fps", R(sumMs > 0 ? nKl * 1000.0 / sumMs : 0)); d("low1", R(Low(hist, 0.99))); d("low01", R(Low(hist, 0.999))); d("maksMs", R(maxMs)); d("p25", h25); d("p50", h50); d("okna", okienCel); d("oknaLimit", okienLim); d("limit", limit);
                d("lat", R(nLat > 0 ? sumLat / nLat : 0)); d("lat99", R(Kwantyl(histLat, 0.99))); d("latN", nLat); d("latWe", nWe); d("real", R(nSim > 0 && sumSim > 0 ? nSim * 1000.0 / sumSim : 0)); d("realN", nSim); d("p25g", h25g); d("p50g", h50g); d("sekG", R(sumMsG / 1000)); d("fpsG", R(sumMsG > 0 ? nKlG * 1000.0 / sumMsG : 0)); d("low1G", R(Low(histG, 0.99))); d("rp", sP); d("rk", sK); d("rw", sW); return s;
            }
        }
    }

    /// <summary>Program PresentMon: zawsze na aktualnym procesie gry, po 3 błędach przestaje.</summary>
    public sealed class PomiarKlatek : IDisposable
    {
        const string Sesja = "CodTrybGry"; readonly string exe; readonly LicznikKlatek licznik; readonly bool wejscie; readonly string[] gry; readonly StringBuilder err = new StringBuilder(); Process pm; int pid, bledy, kod; bool opoznienie = true, qpc = true;
        public PomiarKlatek(string program, LicznikKlatek l, bool opoznienieOdMyszy, params string[] procesy) { exe = program; licznik = l; wejscie = opoznienieOdMyszy; gry = procesy.Length > 0 ? procesy : new[] { "cod", "sp26-cod", "cod25-cod", "cod24-cod" }; }
        public static string Znajdz(string katalog) { string p = Path.Combine(Narzedzia.Obok, "PresentMon"); if (!Directory.Exists(p)) p = Path.Combine(katalog, "PresentMon"); return Directory.Exists(p) ? Directory.GetFiles(p, "PresentMon-*-x64.exe").OrderBy(x => x, StringComparer.OrdinalIgnoreCase).LastOrDefault() : null; }
        public LicznikKlatek Licznik { get { return licznik; } } public bool Dziala { get { return pm != null; } }
        /// <summary>"" = w porządku; „brak_uprawnien” albo opis błędu.</summary>
        public string Blad { get { string e; lock (err) e = err.ToString(); if (licznik.Cokolwiek) return ""; if (e.IndexOf("access denied", StringComparison.OrdinalIgnoreCase) >= 0) return "brak_uprawnien"; e = e.Replace("\r", " ").Replace("\n", " ").Trim(); return bledy >= 3 ? "kod " + kod + ": " + (e.Length > 160 ? e.Substring(0, 160) : e) : ""; } }

        // Obraz gry wyświetla proces z oknem (w COD HQ cod.exe, nie sp26-cod.exe). Szukany po nazwie, bez otwierania.
        int Gra()
        {
            int zapas = 0, z = 0; foreach (string n in gry) foreach (Process x in Process.GetProcessesByName(n)) using (x) { if (zapas == 0) zapas = x.Id; try { if (z == 0 && x.MainWindowHandle != IntPtr.Zero) z = x.Id; } catch (InvalidOperationException) { } } return z > 0 ? z : zapas;
        }
        bool Zyje(int p) { foreach (string n in gry) foreach (Process x in Process.GetProcessesByName(n)) using (x) if (x.Id == p) return true; return false; }
        void Start(int p)
        {
            Process n = Process.Start(new ProcessStartInfo(exe, "--process_id " + p + " --output_stdout --no_console_stats" + (wejscie ? "" : " --no_track_input") + (opoznienie ? " --track_pc_latency" : "") + (qpc ? " --qpc_time_ms" : "") + " --session_name " + Sesja + " --stop_existing_session") { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, RedirectStandardError = true });
            try { n.PriorityClass = ProcessPriorityClass.BelowNormal; } catch (InvalidOperationException) { } catch (System.ComponentModel.Win32Exception) { }
            n.ErrorDataReceived += delegate(object o, DataReceivedEventArgs e) { if (e.Data != null) lock (err) if (err.Length < 4000) err.AppendLine(e.Data); }; n.BeginErrorReadLine();
            new Thread(delegate() { try { string l; while ((l = n.StandardOutput.ReadLine()) != null) licznik.Linia(l); } catch (IOException) { } catch (ObjectDisposedException) { } catch (InvalidOperationException) { } }) { IsBackground = true, Priority = ThreadPriority.BelowNormal, Name = "PresentMon" }.Start(); pm = n; pid = p;
        }
        void Zatrzymaj()
        {
            if (pm == null) return; if (!pm.HasExited) Uruchom.Program(exe, "--terminate_existing_session --session_name " + Sesja, 5000); try { if (!pm.WaitForExit(3000)) pm.Kill(); } catch (InvalidOperationException) { } catch (System.ComponentModel.Win32Exception) { } pm = null; pid = 0;
        }
        /// <summary>Wołane co okno: pilnuje, żeby pomiar szedł za grą (MP / Warzone / ponowne uruchomienie = nowy numer procesu).</summary>
        public void Pilnuj()
        {
            if (pm != null && pm.HasExited) { kod = pm.ExitCode; if (kod != 0) { if (qpc && !licznik.Cokolwiek) qpc = false; else if (opoznienie && !licznik.Cokolwiek) opoznienie = false; else bledy++; } pm = null; pid = 0; }   // pierwszy błąd – ponów bez opóźnienia
            int g = Gra(); if (pm != null && (!Zyje(pid) || (g > 0 && g != pid))) Zatrzymaj(); if (pm != null || bledy >= 3 || g <= 0) return;
            try { Start(g); } catch (Exception e) { bledy++; lock (err) err.AppendLine(e.Message); }
        }
        public void Dispose() { Zatrzymaj(); }
    }
}
