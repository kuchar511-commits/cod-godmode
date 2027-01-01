// Wersje gry, sterownika, Windows i grafiki: co jest teraz, historia zmian, historia ustawień (wentylatory, pole widzenia), nowe werdykty. Te same pliki co w 2.0.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using Microsoft.Win32;

namespace Steadyframe.Core
{
    public sealed class WersjaTeraz { public string Skladnik, W, Opis = ""; public DateTime? Od; public SortedDictionary<string, string> Grafika; }

    public sealed class Wersje
    {
        static readonly string[] Kol = { "od", "skladnik", "wersja", "poprzednia", "opis" }; readonly string katalog; readonly Action<string> log; [DllImport("kernel32.dll")] static extern ulong GetTickCount64();
        public Wersje(string kat, Action<string> dziennik) { katalog = kat; log = dziennik; } string P(string n) { return Path.Combine(katalog, n); } static bool Ta(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); } static string D(DateTime t) { return t.ToString("yyyy-MM-dd HH:mm", Liczby.IC); }

        /// <summary>Data instalacji sterownika = utworzenie jego folderu w DriverStore.</summary>
        static DateTime? Instalacja(KartaWSystemie k)
        {
            using (RegistryKey r = Registry.LocalMachine.OpenSubKey(@"SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}")) if (r != null) foreach (string n in r.GetSubKeyNames().Where(x => Regex.IsMatch(x, @"^\d{4}$"))) using (RegistryKey s = r.OpenSubKey(n))
            { if (s == null || !Ta(((s.GetValue("DriverDesc") as string) ?? "").Trim(), k.Nazwa)) continue; string[] w = s.GetValue("UserModeDriverName") as string[]; string d = w != null && w.Length > 0 ? Path.GetDirectoryName(w[0]) : null; if (!string.IsNullOrEmpty(d) && Directory.Exists(d)) return Directory.GetCreationTime(d); } return k.Producent == "NVIDIA" ? null : k.Od;
        }
        public static List<WersjaTeraz> Teraz(string katalog, string folderGry, Platforma pl)
        {
            List<WersjaTeraz> w = new List<WersjaTeraz>(); int moc; string nv = Komputer.Nvidia(out moc); KartaWSystemie k = Komputer.Karta(); string st = !string.IsNullOrEmpty(nv) ? nv : k != null ? k.Wersja : null; if (!string.IsNullOrEmpty(st)) w.Add(new WersjaTeraz { Skladnik = "sterownik", W = st, Od = k != null ? Instalacja(k) : null });
            WersjaGry g = pl.WersjaGry(); if (g != null && !string.IsNullOrEmpty(g.W)) w.Add(new WersjaTeraz { Skladnik = "gra", W = g.W, Od = g.Od }); const string cv = @"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion"; w.Add(new WersjaTeraz { Skladnik = "windows", W = Komputer.Rej(cv, "CurrentBuild") + "." + Komputer.Rej(cv, "UBR"), Od = DateTime.Now.AddMilliseconds(-(double)GetTickCount64()), Opis = Convert.ToString(Komputer.Rej(cv, "DisplayVersion")) });   // aktualizacja wchodzi po restarcie
            SortedDictionary<string, string> gr = new Wzorzec(katalog, folderGry, () => false).Grafika(); string h = Wzorzec.Skrot(gr); if (h != null) w.Add(new WersjaTeraz { Skladnik = "grafika", W = h, Grafika = gr }); return w;
        }
        string OpisGrafiki(SortedDictionary<string, string> n)
        {
            JObj st = null; string p = P("Graj_COD.grafika.json"); if (File.Exists(p)) try { st = Json.Obiekt(File.ReadAllText(p)); } catch (FormatException) { } if (st == null || n == null) return ""; List<string> z = n.Where(x => st.T(x.Key) != x.Value && !Ta(st.T(x.Key), x.Value)).Select(x => Regex.Replace(x.Key, @"@\d+$", "") + ": " + (st.T(x.Key).Length > 0 ? st.T(x.Key) : "—") + " → " + x.Value).ToList();
            return z.Count > 4 ? string.Join(", ", z.Take(4)) + " i " + (z.Count - 4) + " innych" : string.Join(", ", z);
        }
        void ZapiszGrafike(SortedDictionary<string, string> g) { if (g == null || g.Count == 0) return; JObj j = new JObj(); foreach (KeyValuePair<string, string> x in g) j[x.Key] = x.Value; Pliki.ZapiszBezpiecznie(P("Graj_COD.grafika.json"), Json.Zapisz(j), false); }
        void Dopisz(string plik, string od, string sk, string w, string pop, string opis) { Pliki.DopiszCsv(P(plik), Kol, new Dictionary<string, string> { { "od", od }, { "skladnik", sk }, { "wersja", w }, { "poprzednia", pop }, { "opis", opis } }); }
        /// <summary>Pierwsza historia: wcześniejsze aktualizacje gry z dziennika Steama.</summary>
        void ZeSteama(string steam)
        {
            string p = Path.Combine(steam ?? "", @"logs\content_log.txt"), pop = ""; if (!File.Exists(p)) return; foreach (string l in Csv.Linie(p)) { Match m = Regex.Match(l, @"^\[(\d{4}-\d\d-\d\d \d\d:\d\d):\d\d\] AppID 1938090 finished update.*\(BuildID (\d+)\)"); if (!m.Success || m.Groups[2].Value == pop) continue; Dopisz("historia_wersji.csv", m.Groups[1].Value, "gra", m.Groups[2].Value, pop, "z logu Steam"); pop = m.Groups[2].Value; }
        }
        /// <summary>Dopisuje zmiany od ostatniego razu; pierwszy wpis składnika nie jest zmianą.</summary>
        public List<Zmiana> Aktualizuj(IEnumerable<WersjaTeraz> teraz, DateTime chwila, string steam)
        {
            List<Zmiana> zm = new List<Zmiana>(); if (!File.Exists(P("historia_wersji.csv"))) ZeSteama(steam); List<Wiersz> h = Csv.Czytaj(P("historia_wersji.csv"));
            foreach (WersjaTeraz x in teraz)
            {
                if (string.IsNullOrEmpty(x.W)) continue; Wiersz o = h.LastOrDefault(r => Ta(r["skladnik"], x.Skladnik)); if (o != null && o.T("wersja") == x.W) { if (x.Grafika != null && !File.Exists(P("Graj_COD.grafika.json"))) ZapiszGrafike(x.Grafika); continue; }
                DateTime od = chwila; DateTime? ost = o != null ? Czas.Minuta(o["od"]) : null; if (x.Od.HasValue && x.Od <= chwila && (!ost.HasValue || x.Od > ost)) od = x.Od.Value; string opis = x.Grafika != null ? OpisGrafiki(x.Grafika) : x.Opis, pop = o != null ? o.T("wersja") : "";
                Dopisz("historia_wersji.csv", D(od), x.Skladnik, x.W, pop, opis); ZapiszGrafike(x.Grafika); log("Historia wersji: " + x.Skladnik + " " + (o != null ? pop + " → " : "") + x.W + " (od " + D(od) + ")" + (opis.Length > 0 ? " – " + opis : "")); if (o != null) zm.Add(new Zmiana { T = od, W = x.W, P = pop, Opis = opis });
            }
            return zm;
        }
        public static string Fov(string katalog, string folderGry)
        {
            List<string> w = new List<string>(); foreach (KeyValuePair<string, string> p in new Wzorzec(katalog, folderGry, () => false).PlikiGry()) { string k = p.Key == "profil" ? "Fov@1" : p.Key == "profilWZ" ? "Fov@0" : null; if (k == null || p.Value == null || !File.Exists(p.Value)) continue; string v = new PlikGry(string.Join("\n", Csv.Linie(p.Value))).Wartosc(k); double d; if (!string.IsNullOrEmpty(v) && double.TryParse(v, System.Globalization.NumberStyles.Float, Liczby.IC, out d)) w.Add(d.ToString("0.#", Liczby.IC)); } return w.Count == 0 ? null : string.Join(" / ", w.Distinct());
        }
        /// <summary>wentylatory: null = bez Legion Toolkit.</summary>
        public void Ustawienia(bool? wentylatoryMaks, string fov, DateTime od)
        {
            List<Wiersz> h = Csv.Czytaj(P("historia_ustawien.csv")); foreach (string[] x in new[] { new[] { "wentylatory", !wentylatoryMaks.HasValue ? null : wentylatoryMaks.Value ? "MAX" : "krzywa Legion" }, new[] { "fov", fov } })
            { if (string.IsNullOrEmpty(x[1])) continue; Wiersz o = h.LastOrDefault(r => Ta(r["skladnik"], x[0])); if (o != null && Ta(o.T("wersja"), x[1])) continue; string pop = o != null ? o.T("wersja") : ""; Dopisz("historia_ustawien.csv", D(od), x[0], x[1], pop, ""); log("Historia ustawień: " + x[0] + " " + (o != null ? pop + " → " : "") + x[1]); }
        }
        /// <summary>Werdykty, o których jeszcze nie było mowy; pierwszy raz tylko zapamiętuje.</summary>
        public static List<Werdykt> Nowe(string plik, List<Werdykt> l)
        {
            List<string> zn = null; if (File.Exists(plik)) try { zn = ((System.Collections.IList)Json.Czytaj(File.ReadAllText(plik))).Cast<object>().Select(Json.Tekst).ToList(); } catch (FormatException) { } catch (InvalidCastException) { }
            List<Werdykt> got = l.Where(w => w.Ocena != "malo").ToList(), n = zn == null ? new List<Werdykt>() : got.Where(w => !zn.Contains(w.Klucz)).ToList(); List<string> w1 = (zn ?? new List<string>()).Concat(got.Select(w => w.Klucz)).Where(x => x.Length > 0).Distinct().ToList(); if (w1.Count > 60) w1 = w1.GetRange(w1.Count - 60, 60); Directory.CreateDirectory(Path.GetDirectoryName(plik)); Pliki.ZapiszBezpiecznie(plik, Json.Zapisz(w1), false); return n;
        }
        static readonly Dictionary<string, string> Nazwy = new Dictionary<string, string> { { "lepiej", "lepiej" }, { "gorzej", "gorzej" }, { "mieszane", "raz lepiej, raz gorzej" }, { "bez", "bez różnicy" }, { "malo", "za mało meczów" } }; public static string Ocena(Werdykt w) { return Nazwy[w.Ocena]; }
        public static string Nazwa(Werdykt w, string producent)
        {
            Zmiana v = w.Zmiana; string z = v.P + " → " + v.W; switch (w.Skladnik) { case "wentylatory": return "Wentylatory: " + z; case "fov": return "Pole widzenia: " + z; case "sterownik": return "Sterownik " + producent + ": " + z; case "gra": return "Aktualizacja gry"; case "windows": return "Windows: " + z; } if (string.IsNullOrEmpty(v.Opis)) return "Grafika: zmienione ustawienia";
            return string.Join(", ", Regex.Split(v.Opis, @",\s(?=[A-Za-z]+: )").Select(x => { Match m = Regex.Match(x, @"^([A-Za-z0-9]+): (.+?) → (.+?)( i \d+ innych)?$"); if (!m.Success) return x; string k = m.Groups[1].Value, n = KluczeGry.Nazwa(k + "@0"); if (n == k) n = KluczeGry.Nazwa(k + "@1"); return n + ": " + KluczeGry.Wartosc(m.Groups[2].Value) + " → " + KluczeGry.Wartosc(m.Groups[3].Value) + m.Groups[4].Value; }).Distinct());
        }
        public static string Tekst(Werdykt w, string producent)
        {
            string n = Nazwa(w, producent); if (w.Ocena == "malo") return n + " – za mało porównywalnych meczów (" + w.NA + " przed, " + w.NB + " po, potrzeba po 5; brakuje " + (Math.Max(0, 5 - w.NA) + Math.Max(0, 5 - w.NB)) + ")"; return n + " – " + Nazwy[w.Ocena] + (w.Opis.Length > 0 ? ": " + w.Opis : "") + " (mecze: " + w.NA + " przed, " + w.NB + " po" + (w.Pewnosc > 0 ? ", pewność " + w.Pewnosc + "%" : "") + ")" + (w.Inne.Length > 0 ? " · w tym samym czasie też: " + w.Inne : "");
        }
    }
}
