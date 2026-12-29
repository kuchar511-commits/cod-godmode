// Procesor i programy w tle na żywo – liczniki wydajności Windows, bez otwierania procesów (także gry).
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Rdzen { public string Nazwa; public double Zajety, Baza, Przerwania; public double? Wydajnosc, Limit; }   // Wydajnosc tylko dla rdzeni P
    public sealed class SurowyProcesor { public double Calosc; public List<Rdzen> Rdzenie = new List<Rdzen>(); public double? Gra; public bool MaLimit, MaPrzerwania; public int? Flagi; }

    public sealed class ProbkaProcesora
    {
        public double Calosc, Maks, Mhz; public double? Gra, MhzPraca, Limit, Przerwania; public int? Flagi; public string RdzenPrzerwan = "";
        public static ProbkaProcesora Z(SurowyProcesor s)
        {
            double maks = 0, mhz = 0, pW = 0, pZ = 0, lim = 0, dm = 0; string dr = ""; int nP = 0;
            foreach (Rdzen r in s.Rdzenie) { if (r.Zajety > maks) maks = r.Zajety; if (r.Przerwania > dm) { dm = r.Przerwania; dr = r.Nazwa; } if (!r.Wydajnosc.HasValue) continue; double f = r.Baza * r.Wydajnosc.Value / 100.0; mhz += f; pW += f * r.Zajety; pZ += r.Zajety; lim += r.Limit ?? 0; nP++; }
            nP = Math.Max(1, nP); return new ProbkaProcesora { Calosc = Math.Min(100, s.Calosc), Maks = Math.Min(100, maks), Mhz = mhz / nP, MhzPraca = pZ >= 5 ? pW / pZ : (double?)null, Gra = s.Gra, Limit = s.MaLimit ? lim / nP : (double?)null, Flagi = s.MaLimit ? s.Flagi : null, Przerwania = s.MaPrzerwania ? Math.Min(100.0, dm) : (double?)null, RdzenPrzerwan = s.MaPrzerwania ? dr : "" };
        }
        static string I(double v) { return ((int)Math.Round(v)).ToString(Liczby.IC); }
        public static string Csv(ProbkaProcesora s) { return s == null ? ";;;;" : ";" + I(s.Calosc) + ";" + I(s.Maks) + ";" + I(s.Mhz) + ";" + (s.Gra.HasValue ? I(s.Gra.Value) : ""); }
        public static string CsvPrzerwania(ProbkaProcesora s) { return s != null && s.Przerwania.HasValue ? ";" + I(s.Przerwania.Value) : ";"; }
    }

    public sealed class PrzerwaniaSesji { public double Srednio, Maks, GoracyProc; public string Rdzen; }
    public sealed class LicznikProcesora
    {
        int n, gor, gN, pN, lN, lC, dN, dG; double tS, mS, hS, gS, pS, lS, dS, dM; string dR = ""; readonly Dictionary<int, int> flagi = new Dictionary<int, int>(); public ProbkaProcesora Ostatnia;
        public void Dodaj(ProbkaProcesora s, bool wGrze)
        {
            if (s == null) return; Ostatnia = s; if (!wGrze) return; n++; tS += s.Calosc; mS += s.Maks; hS += s.Mhz; if (s.Maks >= 90) gor++; if (s.Gra.HasValue) { gS += s.Gra.Value; gN++; } if (s.MhzPraca.HasValue) { pS += s.MhzPraca.Value; pN++; }
            if (s.Limit.HasValue) { lN++; if (s.Limit < 99.5) { lC++; lS += s.Limit.Value; int f = s.Flagi ?? 0, c; flagi.TryGetValue(f, out c); flagi[f] = c + 1; } } if (s.Przerwania.HasValue) { dN++; dS += s.Przerwania.Value; if (s.Przerwania > dM) { dM = s.Przerwania.Value; dR = s.RdzenPrzerwan; } if (s.Przerwania >= 20) dG++; }
        }
        static int R(double v) { return (int)Math.Round(v); }
        public ProcesorSesji Podsumowanie() { if (n < 1) return null; double d = n; return new ProcesorSesji { SrCalosc = R(tS / d), SrRdzen = R(mS / d), GoracyProc = R(100.0 * gor / d), SrMhz = R(hS / d), SrGra = gN > 0 ? R(gS / gN) : (int?)null, PracaMhz = pN > 0 ? R(pS / pN) : (int?)null, LimitProc = lN > 0 ? R(100.0 * lC / lN) : (int?)null, LimitDo = lC > 0 ? R(lS / lC) : (int?)null }; }
        public PrzerwaniaSesji Przerwania() { return dN < 1 ? null : new PrzerwaniaSesji { Srednio = Math.Round(dS / dN, 1), Maks = Math.Round(dM, 1), Rdzen = dR, GoracyProc = Math.Round(100.0 * dG / dN, 1) }; }
    }

    public sealed class OdczytProcesora : IDisposable
    {
        sealed class L { public string Nazwa; public float Baza; public PerformanceCounter Czas, Wyd, Lim, Dpc, Isr; }
        const string Kat = "Processor Information"; static readonly string[] Gra = { "cod", "sp26-cod", "cod25-cod", "cod24-cod" };
        readonly List<PerformanceCounter> wszystkie = new List<PerformanceCounter>(); readonly List<L> rdzenie = new List<L>(); PerformanceCounter calosc, flagi, gra; string graNazwa; bool maLimit, maPrz;
        PerformanceCounter N(string k, string l, string i) { PerformanceCounter c = new PerformanceCounter(k, l, i, true); c.NextValue(); wszystkie.Add(c); return c; }
        public OdczytProcesora()
        {
            calosc = N(Kat, "% Processor Time", "_Total");
            foreach (string i in new PerformanceCounterCategory(Kat).GetInstanceNames().Where(x => Regex.IsMatch(x, @"^\d+,\d+$"))) { float b; using (PerformanceCounter c = new PerformanceCounter(Kat, "Processor Frequency", i, true)) b = c.NextValue(); rdzenie.Add(new L { Nazwa = i, Baza = b, Czas = N(Kat, "% Processor Time", i) }); }
            if (rdzenie.Count == 0) throw new InvalidOperationException("brak liczników rdzeni"); float maks = rdzenie.Max(r => r.Baza); foreach (L r in rdzenie.Where(r => r.Baza >= maks)) r.Wyd = N(Kat, "% Processor Performance", r.Nazwa);
            try { foreach (L r in rdzenie.Where(r => r.Wyd != null)) r.Lim = N(Kat, "% Performance Limit", r.Nazwa); flagi = N(Kat, "Performance Limit Flags", "_Total"); maLimit = true; } catch (InvalidOperationException) { }
            try { foreach (L r in rdzenie) { r.Dpc = N(Kat, "% DPC Time", r.Nazwa); r.Isr = N(Kat, "% Interrupt Time", r.Nazwa); } maPrz = true; } catch (InvalidOperationException) { }
        }
        public int LiczbaRdzeniP { get { return rdzenie.Count(r => r.Wyd != null); } }
        double? UdzialGry()   // licznik po nazwie procesu – bez otwierania procesu gry
        {
            string p = null; foreach (string g in Gra.Skip(1).Concat(Gra.Take(1))) { Process[] l = Process.GetProcessesByName(g); bool jest = l.Length > 0; foreach (Process x in l) x.Dispose(); if (jest) { p = g; break; } } if (p == null) return null;
            try { if (graNazwa != p) { if (gra != null) gra.Dispose(); gra = new PerformanceCounter("Process", "% Processor Time", p, true); graNazwa = p; gra.NextValue(); return null; } return gra.NextValue() / Environment.ProcessorCount; } catch (InvalidOperationException) { graNazwa = null; return null; }
        }
        public SurowyProcesor Surowe()
        {
            SurowyProcesor s = new SurowyProcesor { Calosc = calosc.NextValue(), MaLimit = maLimit, MaPrzerwania = maPrz };
            foreach (L r in rdzenie) s.Rdzenie.Add(new Rdzen { Nazwa = r.Nazwa, Baza = r.Baza, Zajety = r.Czas.NextValue(), Wydajnosc = r.Wyd != null ? r.Wyd.NextValue() : (double?)null, Limit = maLimit && r.Lim != null ? r.Lim.NextValue() : (double?)null, Przerwania = maPrz ? (double)r.Dpc.NextValue() + r.Isr.NextValue() : 0 }); if (maLimit) s.Flagi = (int)flagi.NextValue(); s.Gra = UdzialGry(); return s;
        }
        public ProbkaProcesora Czytaj() { try { return ProbkaProcesora.Z(Surowe()); } catch (InvalidOperationException) { return null; } }
        public void Dispose() { foreach (PerformanceCounter c in wszystkie) c.Dispose(); if (gra != null) gra.Dispose(); }
    }

    public sealed class Skok { public string Nazwa; public double Cpu, Dysk; public int NCpu, NDysk; public int Razem { get { return NCpu + NDysk; } } }

    /// <summary>Programy w tle w trakcie gry: średnie zużycie procesora i skoki (co najmniej 3% procesora albo 15 MB/s).</summary>
    public sealed class TloProcesow
    {
        static readonly HashSet<string> Pomin = Z("_Total", "Idle", "cod", "sp26-cod", "cod25-cod", "cod24-cod"), Wlasne = Z("powershell", "conhost", "Steadyframe");
        static readonly HashSet<string> Systemowe = Z("System", "Registry", "dwm", "csrss", "svchost", "audiodg", "MsMpEng", "explorer", "lsass", "services", "wininit", "winlogon", "smss", "fontdrvhost", "Memory Compression", "WmiPrvSE", "SearchIndexer", "powershell", "conhost", "Steadyframe", "PresentMon-2.6.0-x64", "nvcontainer", "NVDisplay.Container", "Lenovo Legion Toolkit", "SteelSeriesGG", "SteelSeriesEngine", "SteelSeriesSonar", "steam", "steamwebhelper", "claude");
        static HashSet<string> Z(params string[] s) { return new HashSet<string>(s, StringComparer.OrdinalIgnoreCase); } static Dictionary<string, double> Nowy() { return new Dictionary<string, double>(StringComparer.OrdinalIgnoreCase); }
        static bool PresentMon(string n) { return n.StartsWith("PresentMon", StringComparison.OrdinalIgnoreCase); }
        readonly int watki; readonly PerformanceCounterCategory kat; Dictionary<string, double> popC, popD; long popT; DateTime popCzas; readonly Dictionary<string, double> suma = Nowy(); readonly Dictionary<string, Skok> skoki = new Dictionary<string, Skok>(StringComparer.OrdinalIgnoreCase); int n; public string Wiersz = "";
        public TloProcesow(int liczbaWatkow, bool naZywo) { watki = Math.Max(1, liczbaWatkow); if (naZywo) kat = new PerformanceCounterCategory("Process"); }

        public void Probka(bool wGrze)
        {
            InstanceDataCollectionCollection k = kat.ReadCategory(); Dictionary<string, double> c = Nowy(), d = Nowy(); long t = 0;
            foreach (InstanceData i in k["% Processor Time"].Values) { if (t == 0) t = i.Sample.TimeStamp100nSec; Dolicz(c, i.InstanceName, i.RawValue); } foreach (InstanceData i in k["IO Data Bytes/sec"].Values) Dolicz(d, i.InstanceName, i.RawValue); lock (suma) Dodaj(c, d, t, DateTime.Now, wGrze);
        }
        public static void Dolicz(Dictionary<string, double> s, string nazwa, double v) { nazwa = Regex.Replace(nazwa, @"#\d+$", ""); if (Pomin.Contains(nazwa)) return; double x; s.TryGetValue(nazwa, out x); s[nazwa] = x + v; }
        Skok S(string k) { Skok s; if (!skoki.TryGetValue(k, out s)) skoki[k] = s = new Skok { Nazwa = k }; return s; }
        public void Dodaj(Dictionary<string, double> cpu, Dictionary<string, double> dysk, long t, DateTime czas, bool wGrze)
        {
            if (wGrze && popC != null && t > popT)
            {
                Dictionary<string, string> w = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); List<string> kol = new List<string>(); double dt = t - popT;
                foreach (KeyValuePair<string, double> x in cpu)
                {
                    double p; if (!popC.TryGetValue(x.Key, out p) || x.Value - p <= 0) continue; double pr = 100.0 * (x.Value - p) / dt / watki; if (pr > 100) continue; double s; suma.TryGetValue(x.Key, out s); suma[x.Key] = s + pr;
                    if (pr >= 3 && !PresentMon(x.Key) && !Wlasne.Contains(x.Key)) { Skok q = S(x.Key); q.NCpu++; q.Cpu = Math.Max(q.Cpu, pr); w[x.Key] = Liczby.Ms(pr) + "%"; kol.Add(x.Key); }
                }
                double dS = (czas - popCzas).TotalSeconds; if (dS > 1) foreach (KeyValuePair<string, double> x in dysk) { double p; if (!popD.TryGetValue(x.Key, out p) || PresentMon(x.Key) || x.Key.Equals("powershell", StringComparison.OrdinalIgnoreCase) || x.Key.Equals("Steadyframe", StringComparison.OrdinalIgnoreCase)) continue; double mb = (x.Value - p) / dS / 1048576; if (mb < 15 || mb >= 20000) continue; Skok q = S(x.Key); q.NDysk++; q.Dysk = Math.Max(q.Dysk, mb); string b; bool byl = w.TryGetValue(x.Key, out b); if (!byl) kol.Add(x.Key); w[x.Key] = (byl ? b + " " : "") + (int)Math.Round(mb) + " MB/s"; }
                n++; Wiersz = string.Join("|", kol.Select(k => Regex.Replace(k, "[;|\r\n]", " ") + " " + w[k]));
            }
            popC = cpu; popD = dysk; popT = t; popCzas = czas;
        }
        public List<ProgramTla> Najwiecej(int ile, bool bezSystemowych) { lock (suma) return n < 1 ? new List<ProgramTla>() : suma.Where(x => !bezSystemowych || (!Systemowe.Contains(x.Key) && !PresentMon(x.Key))).Select(x => new ProgramTla { Nazwa = x.Key, Proc = Math.Round(x.Value / n, 1) }).OrderByDescending(x => x.Proc).ThenBy(x => x.Nazwa, StringComparer.OrdinalIgnoreCase).Take(ile).ToList(); }
        public List<Skok> Skoki(int ile) { lock (suma) return skoki.Values.OrderByDescending(x => x.Razem).ThenByDescending(x => Math.Round(x.Cpu, 1)).ThenBy(x => x.Nazwa, StringComparer.OrdinalIgnoreCase).Take(ile).ToList(); }
        public static string OpisSkokow(IEnumerable<Skok> l, Func<string, string> czyj) { return string.Join(" · ", l.Select(x => { string p = czyj != null ? czyj(x.Nazwa) : ""; return x.Nazwa + (string.IsNullOrEmpty(p) ? "" : " [" + p + "]") + " " + string.Join(", ", new[] { x.NCpu > 0 ? Liczby.Ms(x.Cpu) + "% ×" + x.NCpu : null, x.NDysk > 0 ? Math.Round(x.Dysk).ToString(Liczby.IC) + " MB/s ×" + x.NDysk : null }.Where(q => q != null)); })); }
    }
}
