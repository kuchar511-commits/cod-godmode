// Autopilot: kolejka testów i decyzja. Odpowiednik Autopilot_COD v1.1 (na razie bez zapisu – wyłącznie obliczenia).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Propozycja { public string Id, Nazwa, Klucz, A, B, Opis; public bool Szybciej; }
    public sealed class WynikTestu { public int NA, NB; public string Decyzja = "", Powod = ""; public double? OpoznA, OpoznB, CelA, CelB, PrawdzA, PrawdzB, Karta95A, Karta95B, WalkaA, WalkaB; }

    public static class Autopilot
    {
        public const int Rajdy = 8, MinRajdu = 10, MinTrybu = 3;
        static readonly string[][] Lista = { new[] { "model", "Model DLSS", "DLSSModelUI@0" }, new[] { "czasteczki", "Cząsteczki", "ParticleQuality@0" }, new[] { "modele", "Modele", "ModelQuality@0" }, new[] { "teren", "Teren", "TerrainQuality@0" }, new[] { "swiatlo", "Oświetlenie otoczenia", "AmbientLightingQuality@0" } };
        static readonly Regex Nietykalne = new Regex("^MaxFps|^CapFps|^NvidiaReflex|^ShadowQuality|^DLSSPerfMode|^DLSSFrameGen|Fov|^VSync", RegexOptions.IgnoreCase);

        public static string WartoscWzorca(string json, string klucz) { Match m = Regex.Match(json ?? "", "\"" + Regex.Escape(klucz) + "\"\\s*:\\s*\"([^\"]*)\""); return m.Success ? m.Groups[1].Value : null; }

        public static List<Propozycja> Kolejka(Historia h, string wzorzec, ICollection<string> dozwolone, int ile)
        {
            List<Propozycja> wyn = new List<Propozycja>(); if (string.IsNullOrEmpty(wzorzec)) return wyn; bool bez = h.BezTeraz;
            List<MeczH> mec = h.Mecze.Where(m => m.Bez == bez && m.T >= h.Teraz.AddDays(-30) && m.Min >= MinRajdu).ToList(); if (mec.Count > 10) mec = mec.GetRange(mec.Count - 10, 10); if (mec.Count < 3) return wyn;
            double? gu = Liczby.Mediana(mec.Select(m => m.Karta95)), li = Liczby.Mediana(mec.Select(m => m.NaCelu)); bool szybciej = bez || gu >= 30 || li < 50;
            HashSet<string> byly = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            foreach (Wiersz t in Csv.Czytaj(Path.Combine(h.Katalog, "historia_testow.csv"))) { DateTime? k = Czas.Minuta(t["koniec"]); if (!k.HasValue || k < h.Teraz.AddDays(-60)) continue; foreach (string z in t.T("zmiany").Split(new[] { ", " }, StringSplitOptions.None)) { Match m = Regex.Match(z, "^(.+?)=.*→(.+)$"); if (m.Success) byly.Add(m.Groups[1].Value + "=" + m.Groups[2].Value); } }
            string[] kol = bez && (!gu.HasValue || gu < 30) ? new[] { "modele", "teren", "czasteczki", "swiatlo", "model" } : szybciej ? new[] { "model", "swiatlo", "teren", "modele", "czasteczki" } : new[] { "czasteczki", "modele", "teren", "swiatlo" };
            foreach (string id in kol)
            {
                if (dozwolone != null && !dozwolone.Contains(id)) continue; string[] d = Lista.First(x => x[0] == id); string jest = WartoscWzorca(wzorzec, d[2]); Opcje o = h.Gra.OpcjeKlucza(d[2]); if (string.IsNullOrEmpty(jest) || o == null || Nietykalne.IsMatch(d[2])) continue;
                int i = Array.IndexOf(o.Lista, jest); if (i < 0) continue; string cel;
                if (id == "model") { if (!string.Equals(jest, "TRANSFORMER", StringComparison.OrdinalIgnoreCase) || !o.Lista.Contains("CNN", StringComparer.OrdinalIgnoreCase)) continue; cel = "CNN"; }
                else { int n = i + (szybciej ? -1 : 1); if (n < 0 || n >= o.Lista.Length) continue; cel = o.Lista[n]; }
                if (byly.Contains(d[2] + "=" + cel)) continue;
                wyn.Add(new Propozycja { Id = id, Nazwa = d[1] + ": " + jest + " → " + cel, Klucz = d[2], A = jest, B = cel, Szybciej = szybciej, Opis = szybciej ? "lżej dla karty – więcej klatek albo niższe opóźnienie" : "ładniejszy obraz, jeśli nic nie kosztuje" });
                if (wyn.Count >= ile) break;
            }
            return wyn;
        }

        /// <summary>Mecze (co najmniej 10 min) testu: { wariant A, wariant B }.</summary>
        public static List<MeczH>[] Grupy(Historia h, TestAutopilota t)
        {
            Dictionary<string, string> p = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); foreach (SesjaTestu s in t.Sesje) if (!string.IsNullOrEmpty(s.Plik)) p[s.Plik] = s.Wariant; List<MeczH>[] g = { new List<MeczH>(), new List<MeczH>() }; foreach (MeczH m in h.Mecze) { string w; if (m.Min >= MinRajdu && p.TryGetValue(m.Plik ?? "", out w)) g[w == "B" ? 1 : 0].Add(m); } return g;
        }
        /// <summary>Porównanie tylko w tych samych trybach: odpadają tryby, w których któryś wariant ma mniej niż 3 mecze, a przy kilku trybach wyniki są sprowadzone do wspólnego poziomu (BR, DMZ i multi mają inne klatki i opóźnienie).</summary>
        public static List<MeczH>[] Porownywalne(List<MeczH>[] g)
        {
            List<string> t = g[0].Concat(g[1]).Select(m => m.Tryb).Distinct().ToList(); if (t.Count <= 1) return g; t = t.Where(x => g[0].Count(m => m.Tryb == x) >= MinTrybu && g[1].Count(m => m.Tryb == x) >= MinTrybu).ToList(); List<MeczH>[] w = g.Select(l => l.Where(m => t.Contains(m.Tryb)).Select(m => new MeczH { T = m.T, Min = m.Min, NaCelu = m.NaCelu, Opozn = m.Opozn, Prawdz = m.Prawdz, Karta95 = m.Karta95, P50Godz = m.P50Godz, P50Walka = m.P50Walka, MinWalki = m.MinWalki, P50Mapa = m.P50Mapa, Rodzaj = m.Rodzaj, Plik = m.Plik, Tryb = m.Tryb, Bez = m.Bez }).ToList()).ToArray(); if (t.Count <= 1) return w;
            Wyrownaj(w, m => m.NaCelu, (m, v) => m.NaCelu = v); Wyrownaj(w, m => m.Opozn, (m, v) => m.Opozn = v); Wyrownaj(w, m => m.Prawdz, (m, v) => m.Prawdz = v); Wyrownaj(w, m => m.Karta95, (m, v) => m.Karta95 = v); Wyrownaj(w, m => m.MinWalki >= 5 ? m.P50Walka : null, (m, v) => m.P50Walka = v); return w;
        }
        static void Wyrownaj(List<MeczH>[] w, Func<MeczH, double?> czytaj, Action<MeczH, double?> zapisz)
        {
            Dictionary<string, double> sr = new Dictionary<string, double>(); double suma = 0; int n = 0; foreach (string t in w[0].Select(m => m.Tryb).Distinct().ToList()) { double? a = Liczby.Srednia(w[0].Where(m => m.Tryb == t).Select(czytaj)), b = Liczby.Srednia(w[1].Where(m => m.Tryb == t).Select(czytaj)); if (!a.HasValue || !b.HasValue) continue; sr[t] = (a.Value + b.Value) / 2; int k = w[0].Concat(w[1]).Count(m => m.Tryb == t && czytaj(m).HasValue); suma += sr[t] * k; n += k; }
            if (n == 0) return; double cel = suma / n; foreach (MeczH m in w[0].Concat(w[1])) { double? v = czytaj(m); double s; if (!v.HasValue) continue; zapisz(m, sr.TryGetValue(m.Tryb, out s) ? Math.Max(0, v.Value - s + cel) : (double?)null); }
        }
        public static WynikTestu Wynik(Historia h, TestAutopilota t) { List<MeczH>[] g = Porownywalne(Grupy(h, t)); return Ocen(g[0], g[1], t.Kierunek == "ladniej"); }
        /// <summary>Nazwy grup ustawień, które Autopilot może zmieniać: { id, nazwa }.</summary>
        public static IEnumerable<string[]> DoWyboru { get { return Lista.Select(x => new[] { x[0], x[1] }); } }

        public static WynikTestu Ocen(List<MeczH> a, List<MeczH> b, bool ladniej)
        {
            Func<List<MeczH>, Func<MeczH, double?>, double?> sr = (l, p) => Liczby.Srednia(l.Select(p)); Func<double?, double?, double> rz = (x, y) => x.HasValue && y.HasValue ? y.Value - x.Value : 0.0; Func<WynikWelcha, bool> pewna = x => x != null && Math.Abs(x.T) >= 2;
            WynikTestu w = new WynikTestu { NA = a.Count, NB = b.Count, OpoznA = sr(a, m => m.Opozn), OpoznB = sr(b, m => m.Opozn), CelA = sr(a, m => m.NaCelu), CelB = sr(b, m => m.NaCelu), PrawdzA = sr(a, m => m.Prawdz), PrawdzB = sr(b, m => m.Prawdz), Karta95A = sr(a, m => m.Karta95), Karta95B = sr(b, m => m.Karta95),
                WalkaA = sr(a.Where(m => m.MinWalki >= 5).ToList(), m => m.P50Walka), WalkaB = sr(b.Where(m => m.MinWalki >= 5).ToList(), m => m.P50Walka) };
            bool bez = a.Concat(b).Any(m => m.Bez); double dR = bez ? rz(w.PrawdzA, w.PrawdzB) : 0.0, dC = rz(w.CelA, w.CelB), dO = rz(w.OpoznA, w.OpoznB), dP = rz(w.WalkaA, w.WalkaB);
            Action<string, string> d = (x, p) => { w.Decyzja = x; w.Powod = p; };
            if (w.NA >= 1 && w.NB >= 1 && dC <= -40) d("cofnij", "wyraźnie mniej czasu na limicie klatek");
            else if (w.NA >= 3 && w.NB >= 3 && dC <= -20) d("cofnij", "mniej czasu na limicie klatek");
            else if (w.NA >= 3 && w.NB >= 3 && dO >= 3) d("cofnij", "wyraźnie wyższe opóźnienie");
            else if (w.NA >= Rajdy && w.NB >= Rajdy)
            {
                bool pO = pewna(Historia.Welch(a.Select(m => m.Opozn), b.Select(m => m.Opozn))), pC = pewna(Historia.Welch(a.Select(m => m.NaCelu), b.Select(m => m.NaCelu))), pR = bez && pewna(Historia.Welch(a.Select(m => m.Prawdz), b.Select(m => m.Prawdz)));
                if (dP >= 3) d("cofnij", "więcej przycięć w walce");
                else if (dO >= 0.5 && pO) d("cofnij", "wyższe opóźnienie");
                else if (dC <= -4 && pC) d("cofnij", "mniej czasu na limicie klatek");
                else if (dR <= -3 && pR) d("cofnij", "mniej prawdziwych klatek");
                else if (ladniej) { if (dO < 1 && dC > -6) d("zostaw", "ładniejszy obraz bez straty"); else d("cofnij", "możliwa strata – zostaje stare"); }
                else if (dO <= -0.5 && pO) d("zostaw", "niższe opóźnienie");
                else if (dR >= 3 && pR) d("zostaw", "więcej prawdziwych klatek");
                else if (dC >= 4 && pC) d("zostaw", "więcej czasu na limicie klatek");
                else d("cofnij", "bez wyraźnej różnicy – zostaje stare");
            }
            return w;
        }
    }
}
