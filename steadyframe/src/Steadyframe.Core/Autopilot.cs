// Autopilot: kolejka testów i decyzja. Odpowiednik Autopilot_COD v1.1 (na razie bez zapisu – wyłącznie obliczenia).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Propozycja { public string Id, Nazwa, Klucz, A, B, Opis; public bool Szybciej; /// <summary>szybciej | ladniej | plynniej</summary>
        public string Kierunek { get { return kier ?? (Szybciej ? "szybciej" : "ladniej"); } set { kier = value; } } string kier; }
    public sealed class WynikTestu { public int NA, NB, Brakuje, Policzone, Cel = 16; public int? Pewnosc; public string Stan = ""; public string Decyzja = "", Powod = ""; public double? OpoznA, OpoznB, CelA, CelB, PrawdzA, PrawdzB, Karta95A, Karta95B, WalkaA, WalkaB; }

    public static class Autopilot
    {
        public const int Rajdy = 8, MinRajdu = 10, MinTrybu = 3, RajdyPrzyciec = 16; /// <summary>Od tylu przycięć na godzinę (mediana ostatnich meczów BR) Autopilot szuka najpierw płynności.</summary>
        public const double DuzoPrzyciec = 10; public static readonly string[] Plynnosc = { "pamiec", "tekstury", "watki" };
        static readonly string[][] Lista = { new[] { "model", "Model DLSS", "DLSSModelUI@0" }, new[] { "czasteczki", "Cząsteczki", "ParticleQuality@0" }, new[] { "modele", "Modele", "ModelQuality@0" }, new[] { "teren", "Teren", "TerrainQuality@0" }, new[] { "swiatlo", "Oświetlenie otoczenia", "AmbientLightingQuality@0" }, new[] { "pamiec", "Pamięć karty dla gry", "VideoMemoryScaleMP@0" }, new[] { "tekstury", "Tekstury", "TextureQuality@0" }, new[] { "watki", "Wątki renderowania", "RendererWorkerCount@0" } };
        static readonly Regex Nietykalne = new Regex("^MaxFps|^CapFps|^NvidiaReflex|^ShadowQuality|^DLSSPerfMode|^DLSSFrameGen|Fov|^VSync", RegexOptions.IgnoreCase);

        public static string WartoscWzorca(string json, string klucz) { Match m = Regex.Match(json ?? "", "\"" + Regex.Escape(klucz) + "\"\\s*:\\s*\"([^\"]*)\""); return m.Success ? m.Groups[1].Value : null; }

        public static List<Propozycja> Kolejka(Historia h, string wzorzec, ICollection<string> dozwolone, int ile)
        {
            List<Propozycja> wyn = new List<Propozycja>(); if (string.IsNullOrEmpty(wzorzec)) return wyn; bool bez = h.BezTeraz;
            List<MeczH> mec = h.Mecze.Where(m => m.Bez == bez && m.T >= h.Teraz.AddDays(-30) && m.Min >= MinRajdu).ToList(); if (mec.Count > 10) mec = mec.GetRange(mec.Count - 10, 10); if (mec.Count < 3) return wyn;
            double? gu = Liczby.Mediana(mec.Select(m => m.Karta95)), li = Liczby.Mediana(mec.Select(m => m.NaCelu)); bool szybciej = bez || gu >= 30 || li < 50;
            HashSet<string> byly = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            foreach (Wiersz t in Csv.Czytaj(Path.Combine(h.Katalog, "historia_testow.csv"))) { DateTime? k = Czas.Minuta(t["koniec"]); if (!k.HasValue || k < h.Teraz.AddDays(-60)) continue; foreach (string z in t.T("zmiany").Split(new[] { ", " }, StringSplitOptions.None)) { Match m = Regex.Match(z, "^(.+?)=.*→(.+)$"); if (m.Success) byly.Add(m.Groups[1].Value + "=" + m.Groups[2].Value); } }
            List<MeczH> br = h.Mecze.Where(m => m.Tryb == "wz" && m.Bez == bez && m.T >= h.Teraz.AddDays(-30) && m.Min >= MinRajdu && m.MinWalki >= 5).ToList(); br = br.Skip(Math.Max(0, br.Count - 10)).ToList(); if (br.Count >= 3 && Liczby.Mediana(br.Select(m => m.P50Walka)) >= DuzoPrzyciec) foreach (string id in Plynnosc)   // najpierw to, co może zmniejszyć liczbę przycięć
            {
                if (dozwolone != null && !dozwolone.Contains(id)) continue; string[] d = Lista.First(x => x[0] == id); string jest = WartoscWzorca(wzorzec, d[2]), cel = LzejDlaPrzyciec(id, jest); if (cel == null || byly.Contains(d[2] + "=" + cel)) continue;
                wyn.Add(new Propozycja { Id = id, Nazwa = d[1] + ": " + Czytelnie(id, jest) + " → " + Czytelnie(id, cel), Klucz = d[2], A = jest, B = cel, Kierunek = "plynniej", Opis = "może być mniej przycięć w BR" }); if (wyn.Count >= ile) return wyn;
            }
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

        /// <summary>Jeden krok w stronę mniejszego doczytywania; null = nie ma czego zmieniać.</summary>
        static string LzejDlaPrzyciec(string id, string jest)
        {
            double v; if (string.IsNullOrEmpty(jest) || !double.TryParse(jest, System.Globalization.NumberStyles.Float, Liczby.IC, out v)) return null; return id == "pamiec" ? (v > 0.81 && v <= 1 ? "0.800000" : null) : id == "tekstury" ? (v == 0 ? "1" : null) : v > 6 && v <= 16 ? "6" : null;
        }
        static string Czytelnie(string id, string v) { double x; return id == "pamiec" && double.TryParse(v, System.Globalization.NumberStyles.Float, Liczby.IC, out x) ? Math.Round(100 * x) + "%" : id == "tekstury" ? (v == "0" ? "najwyższe" : v == "1" ? "wysokie" : v) : v; }
        /// <summary>Mecze (co najmniej 10 min) testu: { wariant A, wariant B }.</summary>
        public static List<MeczH>[] Grupy(Historia h, TestAutopilota t)
        {
            Dictionary<string, string> p = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); foreach (SesjaTestu s in t.Sesje) if (!string.IsNullOrEmpty(s.Plik)) p[s.Plik] = s.Wariant; List<MeczH>[] g = { new List<MeczH>(), new List<MeczH>() }; foreach (MeczH m in h.Mecze) { string w; if (m.Min >= MinRajdu && (t.Kierunek != "plynniej" || m.Tryb == "wz") && p.TryGetValue(m.Plik ?? "", out w)) g[w == "B" ? 1 : 0].Add(m); } return g;
        }
        /// <summary>Porównanie tylko w tych samych trybach: odpadają tryby, w których któryś wariant ma mniej niż 3 mecze, a przy kilku trybach wyniki są sprowadzone do wspólnego poziomu (BR, DMZ i multi mają inne klatki i opóźnienie).</summary>
        public static List<MeczH>[] Porownywalne(List<MeczH>[] g)
        {
            List<string> t = g[0].Concat(g[1]).Select(m => m.Tryb).Distinct().ToList(); if (t.Count <= 1) return g; t = t.Where(x => g[0].Count(m => m.Tryb == x) >= MinTrybu && g[1].Count(m => m.Tryb == x) >= MinTrybu).ToList(); List<MeczH>[] w = g.Select(l => l.Where(m => t.Contains(m.Tryb)).Select(m => new MeczH { T = m.T, Min = m.Min, NaCelu = m.NaCelu, Opozn = m.Opozn, Prawdz = m.Prawdz, Karta95 = m.Karta95, P50Godz = m.P50Godz, P50Walka = m.P50Walka, MinWalki = m.MinWalki, P50Mapa = m.P50Mapa, Zdarz = m.Zdarz, Rodzaj = m.Rodzaj, Plik = m.Plik, Tryb = m.Tryb, Bez = m.Bez }).ToList()).ToArray(); if (t.Count <= 1) return w;
            Wyrownaj(w, m => m.NaCelu, (m, v) => m.NaCelu = v); Wyrownaj(w, m => m.Opozn, (m, v) => m.Opozn = v); Wyrownaj(w, m => m.Prawdz, (m, v) => m.Prawdz = v); Wyrownaj(w, m => m.Karta95, (m, v) => m.Karta95 = v); Wyrownaj(w, m => m.MinWalki >= 5 ? m.P50Walka : null, (m, v) => m.P50Walka = v); Wyrownaj(w, m => m.Zdarz, (m, v) => m.Zdarz = v); return w;
        }
        static void Wyrownaj(List<MeczH>[] w, Func<MeczH, double?> czytaj, Action<MeczH, double?> zapisz)
        {
            Dictionary<string, double> sr = new Dictionary<string, double>(); double suma = 0; int n = 0; foreach (string t in w[0].Select(m => m.Tryb).Distinct().ToList()) { double? a = Liczby.Srednia(w[0].Where(m => m.Tryb == t).Select(czytaj)), b = Liczby.Srednia(w[1].Where(m => m.Tryb == t).Select(czytaj)); if (!a.HasValue || !b.HasValue) continue; sr[t] = (a.Value + b.Value) / 2; int k = w[0].Concat(w[1]).Count(m => m.Tryb == t && czytaj(m).HasValue); suma += sr[t] * k; n += k; }
            if (n == 0) return; double cel = suma / n; foreach (MeczH m in w[0].Concat(w[1])) { double? v = czytaj(m); double s; if (!v.HasValue) continue; zapisz(m, sr.TryGetValue(m.Tryb, out s) ? Math.Max(0, v.Value - s + cel) : (double?)null); }
        }
        public static WynikTestu Wynik(Historia h, TestAutopilota t) { List<MeczH>[] g = Porownywalne(Grupy(h, t)); WynikTestu w = Ocen(g[0], g[1], t.Kierunek); w.Policzone = Math.Min(w.NA, w.Cel / 2) + Math.Min(w.NB, w.Cel / 2); if (w.Decyzja.Length > 0) return w; List<MeczH>[] p = Pokaz(h, t); int ile = Math.Min(p[0].Count, Rajdy) + Math.Min(p[1].Count, Rajdy); if (ile > w.Policzone) { w.Policzone = ile; w.Brakuje = 2 * Rajdy - ile; w.Stan = "za wcześnie na ocenę · brakuje " + w.Brakuje + " " + Liczby.Odmiana(w.Brakuje, "meczu", "meczów", "meczów"); } return w; }
        /// <summary>Mecze do pokazania postępu: porównywalne, a zanim będą – z trybu, w którym test jest najdalej.</summary>
        public static List<MeczH>[] Pokaz(Historia h, TestAutopilota t)
        {
            List<MeczH>[] g = Grupy(h, t), p = Porownywalne(g); Func<List<MeczH>[], int> ile = x => Math.Min(x[0].Count, Rajdy) + Math.Min(x[1].Count, Rajdy); List<MeczH>[] n = g[0].Concat(g[1]).Select(m => m.Tryb).Distinct().Select(tr => g.Select(l => l.Where(m => m.Tryb == tr).ToList()).ToArray()).OrderByDescending(ile).FirstOrDefault(); return n != null && ile(n) > ile(p) ? n : p;
        }
        /// <summary>Nazwy grup ustawień, które Autopilot może zmieniać: { id, nazwa }.</summary>
        public static IEnumerable<string[]> DoWyboru { get { return Lista.Select(x => new[] { x[0], x[1] }); } }

        // ---------- miary odporne na jeden nietypowy mecz ----------
        sealed class Seria { public double Srednia, Wariancja; public int N; }
        /// <summary>Średnia ważona czasem walki. Wartości dalekie od mediany są przycięte do 3 odchyleń, a jeden długi mecz waży najwyżej 2 razy tyle co typowy.</summary>
        static Seria Solidna(List<MeczH> l, Func<MeczH, double?> p, double podloga)
        {
            List<MeczH> m = l.Where(x => p(x).HasValue).ToList(); if (m.Count == 0) return null; List<double> v = m.Select(x => p(x).Value).ToList(), w = m.Select(x => x.MinWalki > 0 ? x.MinWalki.Value : x.Min > 0 ? x.Min.Value : 1).ToList(); double mw = Liczby.Mediana(w.Select(x => (double?)x)).Value; w = w.Select(x => Math.Max(0.5 * mw, Math.Min(2 * mw, x))).ToList();
            if (v.Count >= 3) { double me = Liczby.Mediana(v.Select(x => (double?)x)).Value, gr = 3 * Math.Max(podloga, 1.4826 * Liczby.Mediana(v.Select(x => (double?)Math.Abs(x - me))).Value); v = v.Select(x => Math.Max(me - gr, Math.Min(me + gr, x))).ToList(); }
            double sw = w.Sum(), sr = 0, w2 = 0, wa = 0; for (int i = 0; i < v.Count; i++) { sr += v[i] * w[i] / sw; w2 += w[i] * w[i] / (sw * sw); } for (int i = 0; i < v.Count; i++) wa += w[i] / sw * (v[i] - sr) * (v[i] - sr); return new Seria { Srednia = sr, N = v.Count, Wariancja = v.Count > 1 && w2 < 1 ? wa / (1 - w2) * w2 : 0 };
        }
        public sealed class Roznica { public double? A, B; public double D, T; public int Pewnosc; public bool Jest; }
        static Roznica Porownaj(List<MeczH> a, List<MeczH> b, Func<MeczH, double?> p, double podloga)
        {
            Seria x = Solidna(a, p, podloga), y = Solidna(b, p, podloga); Roznica r = new Roznica { A = x != null ? x.Srednia : (double?)null, B = y != null ? y.Srednia : (double?)null }; if (x == null || y == null) return r; r.Jest = true; r.D = y.Srednia - x.Srednia; if (x.N < 3 || y.N < 3) return r;
            double s = Math.Sqrt(x.Wariancja + y.Wariancja + 1e-12); r.T = s > 1e-5 ? r.D / s : Math.Abs(r.D) < 1e-9 ? 0 : 99 * Math.Sign(r.D); r.Pewnosc = Historia.Pewnosc(r.T, x.N + y.N - 2); return r;
        }
        static string Ma(double v, string f) { return (v > 0 ? "+" : "−") + Math.Abs(v).ToString(f, Liczby.IC).Replace('.', ','); }

        public static WynikTestu Ocen(List<MeczH> a, List<MeczH> b, bool ladniej) { return Ocen(a, b, ladniej ? "ladniej" : "szybciej"); }
        public static WynikTestu Ocen(List<MeczH> a, List<MeczH> b, string kierunek)
        {
            bool ladniej = kierunek == "ladniej", plynniej = kierunek == "plynniej", zd = a.Concat(b).All(m => m.Zdarz.HasValue);   // dokładny licznik, gdy mają go wszystkie mecze
            Roznica o = Porownaj(a, b, m => m.Opozn, 0.5), c = Porownaj(a, b, m => m.NaCelu, 5), r = Porownaj(a, b, m => m.Prawdz, 4), g = Porownaj(a, b, m => m.Karta95, 10), p = Porownaj(a.Where(m => m.MinWalki >= 5).ToList(), b.Where(m => m.MinWalki >= 5).ToList(), m => zd ? m.Zdarz : m.P50Walka, 2); bool bez = a.Concat(b).Any(m => m.Bez); Func<Roznica, bool> pewna = x => Math.Abs(x.T) >= 2;
            WynikTestu w = new WynikTestu { NA = a.Count, NB = b.Count, OpoznA = o.A, OpoznB = o.B, CelA = c.A, CelB = c.B, PrawdzA = r.A, PrawdzB = r.B, Karta95A = g.A, Karta95B = g.B, WalkaA = p.A, WalkaB = p.B }; double dR = bez ? r.D : 0.0, dC = c.D, dO = o.D, dP = p.D;
            Action<string, string, Roznica> d = (x, q, z) => { w.Decyzja = x; w.Powod = q; if (z != null && z.Pewnosc > 0) w.Pewnosc = z.Pewnosc; };
            if (w.NA >= 2 && w.NB >= 2 && dC <= -40 && b.All(m => !(m.NaCelu > c.A - 25))) d("cofnij", "wyraźnie mniej czasu na limicie klatek", c);   // jeden mecz nie kończy testu
            else if (w.NA >= 3 && w.NB >= 3 && dC <= -20) d("cofnij", "mniej czasu na limicie klatek", c);
            else if (w.NA >= 3 && w.NB >= 3 && dO >= 3) d("cofnij", "wyraźnie wyższe opóźnienie", o);
            else if (w.NA >= Rajdy && w.NB >= Rajdy)
            {
                if (dP >= 3 && Math.Abs(p.T) >= 1.5) d("cofnij", "więcej przycięć w walce", p);
                else if (dO >= 0.5 && pewna(o)) d("cofnij", "wyższe opóźnienie", o);
                else if (dC <= -4 && pewna(c)) d("cofnij", "mniej czasu na limicie klatek", c);
                else if (dR <= -3 && pewna(r)) d("cofnij", "mniej prawdziwych klatek", r);
                else if (plynniej)   // przycięcia mocno się wahają, więc gdy po 8 meczach nie ma pewności, test trwa do 16 na wariant
                {
                    bool mniej = dP <= -3 && p.A > 0 && -dP / p.A >= 0.2; if (mniej && p.T <= -2) d("zostaw", "mniej przycięć w walce", p); else if (w.NA >= RajdyPrzyciec && w.NB >= RajdyPrzyciec) d("cofnij", "bez wyraźnej różnicy – zostaje stare", null); else w.Cel = 2 * RajdyPrzyciec;
                }
                else if (ladniej) { if (dO < 1 && dC > -6) d("zostaw", "ładniejszy obraz bez straty", null); else d("cofnij", "możliwa strata – zostaje stare", null); }
                else if (dO <= -0.5 && pewna(o)) d("zostaw", "niższe opóźnienie", o);
                else if (dR >= 3 && pewna(r)) d("zostaw", "więcej prawdziwych klatek", r);
                else if (dC >= 4 && pewna(c)) d("zostaw", "więcej czasu na limicie klatek", c);
                else d("cofnij", "bez wyraźnej różnicy – zostaje stare", null);
            }
            w.Brakuje = Math.Max(0, w.Cel / 2 - w.NA) + Math.Max(0, w.Cel / 2 - w.NB); if (w.Decyzja.Length > 0) return w;
            // stan w trakcie: najbardziej znacząca różnica, jej pewność i liczba brakujących meczów
            var l = new[] { new { R = o, Z = -1, P = 0.3, N = "opóźnienie " + Ma(dO, "0.0") + " ms" }, new { R = c, Z = 1, P = 2.0, N = "czas na celu " + Ma(dC, "0") + " pkt %" }, new { R = r, Z = 1, P = bez ? 2.0 : 1e9, N = "prawdziwe klatki " + Ma(dR, "0") }, new { R = p, Z = -1, P = 2.0, N = "przycięcia w walce " + Ma(dP, "0") + "/h" } }.Where(x => x.R.Pewnosc >= 70 && Math.Abs(x.R.D) >= x.P).OrderByDescending(x => x.R.Pewnosc).FirstOrDefault();
            if (l != null) w.Pewnosc = l.R.Pewnosc; w.Stan = (w.NA < 3 || w.NB < 3 ? "za wcześnie na ocenę" : l == null ? "na razie bez różnicy" : "nowe na razie " + (Math.Sign(l.R.D) == l.Z ? "lepiej" : "gorzej") + ": " + l.N + ", pewność " + l.R.Pewnosc + "%") + " · brakuje " + w.Brakuje + " " + Liczby.Odmiana(w.Brakuje, "meczu", "meczów", "meczów"); return w;
        }
    }
}
