// Podział sesji na mecze / rajdy z pomiarów co 5 s (plik łącza). Odpowiednik Get-MeczeZCsv z Raport_COD v51.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Okno
    {
        public double T; public int I;
        public double? Ping, KartaC, KartaProc, Fps, P50, Opozn, Prawdz, KartaMhz, RdzenMaks, KartaW, GraProc, Dpc;
        public string Limit = "", Tlo = "", Rodzaj = "";
    }

    public sealed class Mecz
    {
        public string Tryb = ""; public bool JestMeczem; public int? Nr; public double Od, Do, Min; public bool Instancja;
        public double? Fps, Prawdz, NaCelu, Opozn, P50Godz, KartaMaks, Karta, Ping, PingMaks, Utrata, Karta95, Zegar1, Zegar2, ZegarT, ZegarL1, ZegarL2, P50Walka, SekWalka, Zdarz;
        public int? SekUtrata; public double P50, P50Gra, SekGra;
        public Dictionary<string, int> Przyczyny; public SortedDictionary<string, int> Programy;
        public string Typ { get { return JestMeczem ? "mecz" : "lobby"; } }
    }

    public sealed class Starlink
    {
        public readonly List<double> T = new List<double>(), D = new List<double>();
        public static Starlink Wczytaj(string plikLacza)
        {
            string sp = Regex.Replace(plikLacza, @"lacze_(\d{8}_\d{4})\.csv$", "starlink_$1.csv"); if (sp == plikLacza || !File.Exists(sp)) return null;
            DateTime? d0 = Czas.ZPliku(Path.GetFileName(plikLacza)); if (!d0.HasValue) return null;
            Starlink s = new Starlink(); DateTime day = d0.Value.Date; TimeSpan? pop = null; string[] l = Csv.Linie(sp);
            for (int i = 1; i < l.Length; i++)
            {
                string[] k = l[i].Split(';'); if (k.Length < 2) continue; TimeSpan cz; if (!TimeSpan.TryParse(k[0], out cz)) continue;
                if (pop.HasValue && cz < pop.Value) day = day.AddDays(1); pop = cz;
                double? v = Liczby.Parse(k[1]); if (!v.HasValue) continue; s.T.Add(Czas.Unix(day + cz)); s.D.Add(v.Value);
            }
            return s.T.Count > 0 ? s : null;
        }
    }

    public static class Podzial
    {
        public static readonly string[] Przyczyny = { "gpu", "moc", "cpu", "ping", "sl", "tlo", "dpc", "bez", "kp", "kk", "kw" };

        public static List<Okno> Okna(string sciezka)
        {
            DateTime? d0 = Czas.ZPliku(Path.GetFileName(sciezka)); if (!d0.HasValue) return null;
            List<Okno> w = new List<Okno>(); DateTime day = d0.Value.Date; TimeSpan? pop = null; string[] l = Csv.Linie(sciezka);
            for (int i = 1; i < l.Length; i++)
            {
                string[] k = l[i].Split(';'); if (k.Length < 17) continue; TimeSpan cz; if (!TimeSpan.TryParse(k[0], out cz)) continue;
                if (pop.HasValue && cz < pop.Value) day = day.AddDays(1); pop = cz;
                w.Add(new Okno {
                    T = Czas.Unix(day + cz), I = w.Count, Ping = Liczby.Parse(k[2]), KartaC = Liczby.Parse(k[3]), KartaW = Liczby.Parse(k[4]), KartaMhz = Liczby.Parse(k[5]), KartaProc = Liczby.Parse(k[6]), Limit = k[7],
                    RdzenMaks = Liczby.Parse(k[9]), GraProc = Liczby.Parse(k[11]), Fps = Liczby.Parse(k[12]), P50 = Liczby.Parse(k[14]), Opozn = Liczby.Parse(k[15]), Prawdz = Liczby.Parse(k[16]),
                    Tlo = k.Length >= 18 ? k[17] : "", Rodzaj = k.Length >= 19 ? k[18] : "", Dpc = k.Length >= 20 ? Liczby.Parse(k[19]) : null });
            }
            return w;
        }

        static double Kwantyl(List<double> posort, double q) { return posort[(int)Math.Floor(q * (posort.Count - 1))]; }
        static double Srodek(List<double> posort) { return posort[(int)Math.Floor((posort.Count - 1) / 2.0)]; }
        static double? Sr(IEnumerable<Okno> l, Func<Okno, double?> p) { double? s = Liczby.Srednia(l.Select(p)); return s.HasValue ? Math.Round(s.Value, 1) : (double?)null; }
        static double? Mx(IEnumerable<Okno> l, Func<Okno, double?> p) { double? m = null; foreach (Okno x in l) { double? v = p(x); if (v.HasValue && (!m.HasValue || v.Value > m.Value)) m = v; } return m; }

        struct Odc { public int A, B; public Odc(int a, int b) { A = a; B = b; } }

        /// <summary>null = za mało danych (mniej niż 24 okna albo nazwa pliku bez daty).</summary>
        public static List<Mecz> Policz(string sciezka, double? limit, Starlink sl, int watki)
        {
            List<Okno> lista = Okna(sciezka); if (lista == null || lista.Count < 24) return null;
            Okno[] w = lista.ToArray(); int n = w.Length; double lim = limit.HasValue && limit.Value >= 30 ? limit.Value : 237.0; watki = Math.Max(1, watki);

            // progi zbieżności przycięć
            List<double> dv = w.Where(x => x.Dpc.HasValue).Select(x => x.Dpc.Value).OrderBy(x => x).ToList();
            double dpcProg = Math.Max(20.0, dv.Count > 0 ? 1.6 * Srodek(dv) : 0.0);
            double pS = 0; int pN = 0; foreach (Okno x in w) if (x.Ping.HasValue) { pS += x.Ping.Value; pN++; }
            double pingProg = Math.Max(100, 2 * (pN > 0 ? pS / pN : 30));
            HashSet<long> slSet = null; if (sl != null) { slSet = new HashSet<long>(); for (int q = 0; q < sl.T.Count; q++) if (sl.D[q] > 0) slSet.Add((long)Math.Floor(sl.T[q] / 1000)); }

            // złe okna: brak klatek, ładowanie, menu bez obciążenia
            bool[] zly = new bool[n], lad = new bool[n];
            for (int i = 0; i < n; i++) { Okno x = w[i]; zly[i] = !x.Fps.HasValue || x.Fps <= 0 || (x.Opozn.HasValue && x.Opozn > 80) || (x.KartaProc.HasValue && x.KartaProc < 20); }
            List<double> gwS = w.Where(x => x.KartaW.HasValue && x.KartaW > 0 && x.Fps.HasValue && x.Fps > 0).Select(x => x.KartaW.Value).OrderBy(x => x).ToList();
            if (gwS.Count >= 24) { double p = 0.42 * Srodek(gwS); for (int i = 0; i < n; i++) if (w[i].KartaW.HasValue && w[i].KartaW < p) { lad[i] = true; zly[i] = true; } }

            // granica = co najmniej 2 złe okna z rzędu albo ekran ładowania
            List<Odc> odc = new List<Odc>(); int st = -1;
            for (int i = 0; i < n; )
            {
                if (!zly[i]) { if (st < 0) st = i; i++; continue; }
                int j = i; bool jestLad = false; while (j < n && zly[j]) { if (lad[j]) jestLad = true; j++; }
                if (j - i >= 2 || jestLad || j >= n) { if (st >= 0) { odc.Add(new Odc(st, i - 1)); st = -1; } }
                i = j;
            }
            if (st >= 0) odc.Add(new Odc(st, n - 1));

            // gra bez generatora klatek: rajd poznajemy po obciążeniu procesora przez grę
            int nRz = 0, nGn = 0; foreach (Okno x in w) if (x.Prawdz.HasValue && x.Prawdz > 0 && x.Fps.HasValue && x.Fps > 0) { nRz++; if (x.Fps >= 1.5 * x.Prawdz) nGn++; }
            bool bezGen = nRz >= 24 && nGn < 0.05 * nRz; double cgP = 0;
            if (bezGen)
            {
                List<double> cg = new List<double>(); for (int i = 0; i < n; i++) if (!zly[i] && w[i].GraProc.HasValue) cg.Add(w[i].GraProc.Value); cg.Sort();
                if (cg.Count >= 24) cgP = Math.Max(17.4 * 24.0 / watki, 0.75 * Kwantyl(cg, 0.75));
            }
            bool[] akt = new bool[n], poza = new bool[n], bezFg = new bool[n];
            for (int i = 0; i < n; i++)
            {
                Okno x = w[i]; bool maR = x.Prawdz.HasValue && x.Prawdz > 0;
                if (bezGen) { akt[i] = x.Fps.HasValue && x.Fps > 0 && (cgP <= 0 || !x.GraProc.HasValue || x.GraProc >= cgP); poza[i] = !akt[i]; bezFg[i] = !zly[i] && poza[i]; }
                else { akt[i] = maR && x.Fps >= 1.5 * x.Prawdz; poza[i] = maR && x.Fps < 1.8 * x.Prawdz; bezFg[i] = !zly[i] && maR && x.Fps < 1.5 * x.Prawdz; }
            }
            double limP = 0.93 * lim;
            if (bezGen) { List<double> f = new List<double>(); for (int i = 0; i < n; i++) if (akt[i] && !zly[i]) f.Add(w[i].Fps.Value); f.Sort(); if (f.Count > 0 && Kwantyl(f, 0.9) > 1.05 * lim) limP = lim; }

            Func<int, int, double> udzial = (od, d) => { int c = 0, o = 0; for (int q = od; q <= d; q++) if (!zly[q]) { c++; if (bezFg[q]) o++; } return c >= 6 ? o / (double)c : 1.0; };
            // lobby i oglądanie na brzegach odcinka
            List<Odc> odc2 = new List<Odc>();
            foreach (Odc o in odc)
            {
                int a = o.A, b = o.B, k = a, m = b;
                while (k + 11 <= b && udzial(k, k + 11) >= 0.6) k += 12;
                while (m - 11 >= k && udzial(m - 11, m) >= 0.6) m -= 12;
                if (k - a >= 24 && k <= b) odc2.Add(new Odc(a, k - 1)); else k = a;
                Odc? kon = null; if (b - m >= 24 && m >= k) kon = new Odc(m + 1, b); else m = b;
                if (m >= k) odc2.Add(new Odc(k, m));
                if (kon.HasValue) odc2.Add(kon.Value);
            }
            // menu w środku odcinka (co najmniej 2 min)
            odc = new List<Odc>();
            foreach (Odc o in odc2)
            {
                int a = o.A, b = o.B; if (b - a + 1 < 72) { odc.Add(o); continue; }
                List<Odc> blk = new List<Odc>(); List<bool> menu = new List<bool>();
                for (int q = a; q <= b; q += 12) { int qd = Math.Min(b, q + 11); blk.Add(new Odc(q, qd)); menu.Add(qd - q >= 11 && udzial(q, qd) >= 0.6); }
                int pocz = a, iB = 0;
                while (iB < blk.Count)
                {
                    if (!menu[iB]) { iB++; continue; }
                    int jB = iB; while (jB < blk.Count && menu[jB]) jB++;
                    if (jB - iB >= 2 && iB > 0 && jB < blk.Count) { int lo = blk[iB].A, hi = blk[jB - 1].B; if (lo - 1 >= pocz) odc.Add(new Odc(pocz, lo - 1)); odc.Add(new Odc(lo, hi)); pocz = hi + 1; }
                    iB = jB;
                }
                if (pocz <= b) odc.Add(new Odc(pocz, b));
            }
            // oczekiwanie przed rajdem: generator działa, ale gra używa mało procesora
            double progC = 14.5 * 24.0 / watki, maksC = 0; Dictionary<int, double> medC = new Dictionary<int, double>(), udzF = new Dictionary<int, double>();
            foreach (Odc o in odc)
            {
                List<double> cL = new List<double>(); int nF = 0, nO = 0;
                for (int i = o.A; i <= o.B; i++) { if (zly[i]) continue; nO++; if (akt[i]) { nF++; if (w[i].GraProc.HasValue) cL.Add(w[i].GraProc.Value); } }
                if (nO < 24 || cL.Count < 12) continue;
                cL.Sort(); double mC = Srodek(cL); medC[o.A] = mC; udzF[o.A] = nF / (double)nO; if (mC > maksC) maksC = mC;
            }

            List<Mecz> wyn = new List<Mecz>(); int nr = 0;
            foreach (Odc o in odc)
            {
                int a = o.A, b = o.B; List<Okno> okna = new List<Okno>(); for (int i = a; i <= b; i++) if (!zly[i]) okna.Add(w[i]);
                if (okna.Count < 24) continue;
                List<Okno> fg = okna.Where(x => akt[x.I]).ToList(), cel = okna.Where(x => !poza[x.I]).ToList();
                bool mecz = fg.Count >= 0.5 * okna.Count;
                if (mecz && !bezGen && medC.ContainsKey(a)) { double mC = medC[a]; if (mC < 0.85 * progC || (mC < progC && maksC >= 1.2 * mC) || (mC < 1.1 * progC && udzF[a] < 0.7 && maksC >= 1.2 * mC)) mecz = false; }
                Mecz m = new Mecz { JestMeczem = mecz, Od = w[a].T, Do = w[b].T + 5000 };
                if (mecz) m.Nr = ++nr;
                double minut = (m.Do - m.Od) / 60000.0; m.Min = Math.Round(minut, 1);
                foreach (Okno x in okna) if (x.P50.HasValue) m.P50 += x.P50.Value;
                foreach (Okno x in cel) if (x.P50.HasValue) m.P50Gra += x.P50.Value;
                m.P50Godz = minut > 0 ? Math.Round(m.P50 * 60 / minut, 1) : (double?)null; m.SekGra = 5 * cel.Count;
                if (mecz && cel.Count > 0) Walka(w, zly, poza, bezGen, a, b, cel, m);
                Przyczyna(w, cel, m, pingProg, dpcProg, slSet, n);
                if (mecz) Zegar(fg, m);
                if (sl != null)
                {
                    double s1 = 0; int c1 = 0, s2 = 0; for (int q = 0; q < sl.T.Count; q++) if (sl.T[q] >= m.Od && sl.T[q] < m.Do) { s1 += sl.D[q]; c1++; if (sl.D[q] > 0) s2++; }
                    if (c1 > 0) { m.Utrata = Math.Round(100 * s1 / c1, 2); m.SekUtrata = s2; }
                }
                m.Fps = Sr(fg, x => x.Fps); m.Prawdz = Sr(okna, x => x.Prawdz);
                m.NaCelu = cel.Count > 0 ? Math.Round(100.0 * cel.Count(x => x.Fps >= limP) / cel.Count) : (double?)null;
                m.Opozn = Sr(okna.Where(x => x.Opozn.HasValue && x.Opozn > 0 && x.Opozn <= 80), x => x.Opozn);
                m.KartaMaks = Mx(okna, x => x.KartaC); m.Karta = Sr(okna, x => x.KartaProc); m.Ping = Sr(okna, x => x.Ping); m.PingMaks = Mx(okna, x => x.Ping);
                m.Karta95 = cel.Count > 0 ? Math.Round(100.0 * cel.Count(x => x.KartaProc.HasValue && x.KartaProc >= 95) / cel.Count) : (double?)null;
                wyn.Add(m);
            }
            return wyn;
        }

        // przycięcia w walce: okna gry z klatkami co najmniej 0,8 mediany, od 61. sekundy ciągłej gry (przerwy do 15 s nie zerują)
        static void Walka(Okno[] w, bool[] zly, bool[] poza, bool bezGen, int a, int b, List<Okno> cel, Mecz m)
        {
            List<double> fC = cel.Where(x => x.Fps.HasValue).Select(x => x.Fps.Value).OrderBy(x => x).ToList(); if (fC.Count == 0) return;
            double med = Srodek(fC), p = 0; int nW = 0, bieg = 0, luka = 0, kW = b;
            if (bezGen) { while (kW > a && (zly[kW] || poza[kW])) kW--; kW -= 6; }
            for (int i = a; i <= kW; i++)
            {
                if (!zly[i] && w[i].Fps.HasValue && w[i].Fps >= 0.8 * med && !poza[i]) { bieg++; luka = 0; if (bieg > 12) { nW++; if (w[i].P50.HasValue) p += w[i].P50.Value; } }
                else { luka++; if (luka > 3) bieg = 0; }
            }
            m.P50Walka = p; m.SekWalka = 5 * nW;
        }

        static void Przyczyna(Okno[] w, List<Okno> cel, Mecz m, double pingProg, double dpcProg, HashSet<long> slSet, int n)
        {
            Dictionary<string, int> prz = Przyczyny.ToDictionary(k => k, k => 0); SortedDictionary<string, int> pt = new SortedDictionary<string, int>(StringComparer.OrdinalIgnoreCase);
            foreach (Okno x in cel)
            {
                if (!x.P50.HasValue || x.P50 == 0) continue; int ile = (int)Math.Round(x.P50.Value); bool jest = false;
                string tl = ""; int qM = Math.Min(n - 1, x.I + 4); for (int q = x.I; q <= qM; q++) if (w[q].Tlo.Length > 0) { tl = w[q].Tlo; break; }
                if (tl.Length > 0)
                {
                    prz["tlo"] += ile; jest = true;
                    foreach (string nm in tl.Split('|')) { string nn = Regex.Replace(Regex.Replace(nm, @"\s+[\d,]+%.*$", ""), @"\s+\d+ MB/s.*$", "").Trim(); if (nn.Length > 0) { int c; pt.TryGetValue(nn, out c); pt[nn] = c + ile; } }
                }
                if (x.KartaProc >= 95) { prz["gpu"] += ile; jest = true; }
                if (string.Equals(x.Limit, "moc", StringComparison.OrdinalIgnoreCase)) { prz["moc"] += ile; jest = true; }
                if (x.RdzenMaks >= 95) { prz["cpu"] += ile; jest = true; }
                if (!x.Ping.HasValue || x.Ping > pingProg) { prz["ping"] += ile; jest = true; }
                if (slSet != null) { long s0 = (long)Math.Floor(x.T / 1000); for (int q = 0; q < 5; q++) if (slSet.Contains(s0 - q)) { prz["sl"] += ile; jest = true; break; } }
                if (x.Dpc >= dpcProg) { prz["dpc"] += ile; jest = true; }
                if (!jest) prz["bez"] += ile;
                Match r = Regex.Match(x.Rodzaj, @"^(\d+):(\d+):(\d+)$"); if (r.Success) { prz["kp"] += int.Parse(r.Groups[1].Value); prz["kk"] += int.Parse(r.Groups[2].Value); prz["kw"] += int.Parse(r.Groups[3].Value); }
            }
            m.Przyczyny = prz; m.Programy = pt.Count > 0 ? pt : null;
        }

        // zegar karty pod obciążeniem: pierwsze i ostatnie do 10 min meczu, bez pierwszej minuty
        static void Zegar(List<Okno> fg, Mecz m)
        {
            List<Okno> oz = fg.Where(x => x.KartaMhz.HasValue && x.KartaMhz > 0 && x.KartaProc.HasValue && x.KartaProc >= 75).ToList(); if (oz.Count < 72) return;
            int kz = Math.Min(120, (int)Math.Floor((oz.Count - 12) / 3.0)); List<Okno> p1 = oz.Skip(12).Take(kz).ToList(), p2 = oz.Skip(oz.Count - kz).ToList();
            m.Zegar1 = Math.Round(Sr(p1, x => x.KartaMhz).Value); m.Zegar2 = Math.Round(Sr(p2, x => x.KartaMhz).Value); m.ZegarT = Sr(p2, x => x.KartaC); m.ZegarL1 = Sr(p1, x => x.Opozn); m.ZegarL2 = Sr(p2, x => x.Opozn);
        }
    }
}
