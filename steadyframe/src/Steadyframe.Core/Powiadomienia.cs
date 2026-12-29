// Powiadomienia: które pokazać, kiedy i z jakimi przyciskami. Samo wyświetlanie (powiadomienia Windows) jest w programie – Toast.cs.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Security;
using System.Text;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    /// <summary>Przycisk powiadomienia: otwiera adres (plik, strona, steam:, ms-settings:) albo program z akcją. Drzemka = przypomnienie Windows.</summary>
    public sealed class PrzyciskPow { public string T, Adres = "", Akcja = ""; public bool Drzemka; }

    public static class FiltrPowiadomien
    {
        static readonly HashSet<string> tylkoZwykle = new HashSet<string> { "programinfo", "raport", "akt", "bench", "benchwyn", "tydz", "restart" };
        /// <summary>Rodzaj z Ustawień dla klucza („steam:…”, „tydz:…”).</summary>
        public static string Typ(string klucz) { string r = Rodzaj(klucz); switch (r) { case "akt": case "steam": case "nv": return "aktualizacja"; case "restart": return "windows"; case "bench": case "benchwyn": return "bench"; case "tydz": return "tydzien"; default: return ""; } }
        public static string Rodzaj(string klucz) { int i = klucz.IndexOf(':'); return i < 0 ? klucz : klucz.Substring(0, i); }
        public static string TypTrybu(string tytul) { return Regex.IsMatch(tytul ?? "", "awari|wywali", RegexOptions.IgnoreCase) ? "awaria" : "tryb"; }
        /// <summary>„ok”, „wylaczone” (rodzaj odznaczony w Ustawieniach) albo „cisza” (pokazać po ciszy nocnej; krytyczne zawsze).</summary>
        public static string Wolno(Ustawienia u, string typ, string stan, DateTime teraz)
        {
            JObj p = u.Dane.O("powiadomienia"); if (!string.IsNullOrEmpty(typ) && p != null && p.Ma(typ) && !p.B(typ)) return "wylaczone"; if (!u.Wl("ciszaNocna") || stan == "crit") return "ok"; int h = teraz.Hour, od = u.Liczba("ciszaOd"), d = u.Liczba("ciszaDo"); return (od <= d ? h >= od && h < d : h >= od || h < d) ? "cisza" : "ok";
        }
        public static bool PomijajPrzyWaznych(string rodzaj) { return tylkoZwykle.Contains(rodzaj ?? ""); }
        /// <summary>Z trybu gry: przy „Tylko najważniejsze” tylko oznaczone jako ważne; z tym samym tytułem – ostatnie.</summary>
        public static List<Powiadomienie> Wybierz(IEnumerable<Powiadomienie> l, bool tylkoWazne, Action<string> log)
        {
            List<Powiadomienie> w = new List<Powiadomienie>(); foreach (Powiadomienie p in l) { if (tylkoWazne && !p.Wazne) { log("Powiadomienie pominięte (tylko najważniejsze): " + p.Tytul); continue; } w.RemoveAll(x => x.Tytul == p.Tytul); w.Add(p); } return w;
        }

        public static List<PrzyciskPow> Przyciski(string rodzaj, string coNowego)
        {
            Func<string, string, PrzyciskPow> a = (t, k) => new PrzyciskPow { T = t, Akcja = k }, u = (t, k) => new PrzyciskPow { T = t, Adres = k }; PrzyciskPow dr = new PrzyciskPow { Drzemka = true }; List<PrzyciskPow> l = new List<PrzyciskPow>(); bool nowe = !string.IsNullOrEmpty(coNowego);
            switch (rodzaj)
            {
                case "raport": case "benchwyn": l.Add(a("Otwórz raport", "pelny-raport")); l.Add(a("Dziennik sesji", "dziennik")); break; case "tydz": l.Add(a("Tygodnie w raporcie", "tygodnie")); break; case "bench": l.Add(a("Graj i zrób benchmark", "graj")); l.Add(dr); break; case "akt": l.Add(a("Graj", "graj")); break;
                case "steam": l.Add(u("Otwórz Steam", "steam://nav/downloads")); break; case "restart": l.Add(u("Windows Update", "ms-settings:windowsupdate")); l.Add(dr); break; case "program": l.Add(a("Zainstaluj", "aktualizuj")); if (nowe) l.Add(u("Co nowego", coNowego)); l.Add(dr); break;
                case "programok": case "programinfo": if (nowe) l.Add(u("Co nowego", coNowego)); break; case "awaria": l.Add(a("Dziennik sesji", "dziennik")); break; case "test": l.Add(a("Dziennik sesji", "dziennik")); l.Add(dr); break;
            }
            return l;
        }
        static string E(string s) { return SecurityElement.Escape(new string((s ?? "").Where(c => c >= ' ' || c == '\n' || c == '\t').ToArray())); }
        /// <summary>Treść powiadomienia Windows. skrot: adres pliku .lnk uruchamiającego program z daną akcją.</summary>
        public static string Xml(string tytul, string tekst, string stan, string akcja, List<PrzyciskPow> l, Func<string, string> skrot, Func<string, string> tr)
        {
            StringBuilder b = new StringBuilder("<toast"); string k = string.IsNullOrEmpty(akcja) ? null : skrot(akcja); if (k != null) b.Append(" activationType=\"protocol\" launch=\"" + E(k) + "\""); b.Append("><visual><binding template=\"ToastGeneric\"><text>" + E(tytul) + "</text><text>" + E(tekst) + "</text></binding></visual>");
            if (l.Count > 0)
            {
                bool dr = l.Any(x => x.Drzemka); b.Append("<actions>"); if (dr) b.Append("<input id=\"drzemka\" type=\"selection\" defaultInput=\"1440\"><selection id=\"180\" content=\"" + E(tr("Za 3 godziny")) + "\"/><selection id=\"1440\" content=\"" + E(tr("Jutro")) + "\"/></input>");
                foreach (PrzyciskPow p in l.Where(x => !x.Drzemka)) { string ad = p.Adres.Length > 0 ? p.Adres : skrot(p.Akcja); if (ad != null) b.Append("<action content=\"" + E(tr(p.T)) + "\" activationType=\"protocol\" arguments=\"" + E(ad) + "\"/>"); } if (dr) b.Append("<action activationType=\"system\" arguments=\"snooze\" hint-inputId=\"drzemka\" content=\"" + E(tr("Przypomnij później")) + "\"/>"); b.Append("</actions>");
            }
            if (stan != "warn" && stan != "crit") b.Append("<audio silent=\"true\"/>"); return b.Append("</toast>").ToString();
        }

        /// <summary>Powiadomienia ze sprawdzenia gotowości; klucz pilnuje, żeby każde było raz.</summary>
        public static List<KeyValuePair<string, Powiadomienie>> PoSprawdzeniu(Gotowosc g, BenchPoZmianie b, DateTime teraz)
        {
            List<KeyValuePair<string, Powiadomienie>> l = new List<KeyValuePair<string, Powiadomienie>>(); Action<string, string, string, string, string> D = (k, t, x, st, a) => l.Add(new KeyValuePair<string, Powiadomienie>(k, new Powiadomienie { Tytul = t, Tekst = x, Stan = st, Akcja = a })); string dz = teraz.ToString("yyyyMMdd", Liczby.IC); Func<string, bool> u = p => g.Uwagi.Any(x => x.StartsWith(p, StringComparison.OrdinalIgnoreCase));
            string ak = string.Join("; ", Regex.Split(g.Aktualizacja ?? "", "; (?=zmienione ustawienia grafiki)", RegexOptions.IgnoreCase).Where(x => x.Length > 0 && !x.StartsWith("zmienione ustawienia grafiki", StringComparison.OrdinalIgnoreCase))); if (ak.Length > 0) D("akt:" + g.Sterownik + ":" + g.Gra, "Nowa wersja przed grą", ak.Replace(" – pierwsze uruchomienie potrwa", ". Pierwsze uruchomienie potrwa"), "info", "panel");
            if (u("gra czeka na aktualizację")) D("steam:" + g.Gra + ":" + dz, "Call of Duty czeka na aktualizację", "Zaktualizuj grę w Steam przed meczem – inaczej Steam zrobi to przy starcie.", "warn", "panel"); if (u("Windows czeka na restart")) D("restart:" + dz, "Windows czeka na restart", "Zrób restart przed grą – aktualizacja Windows nie wejdzie w trakcie meczu.", "warn", "panel");
            if (b != null)
            {
                double dni = (teraz - b.T).TotalDays; string op = b.Skladnik == "sterownik" ? "sterownik " + (g.Producent.Length > 0 ? g.Producent : "NVIDIA") + " " + b.Wersja : "aktualizacja gry (build " + b.Wersja + ")", kl = b.Skladnik + ":" + b.Wersja;
                if (b.Po == null && dni <= 14) D("bench:" + kl, "Zrób benchmark po zmianie", "Po zmianie (" + op + ") uruchom benchmark w grze przed pierwszym meczem – porównam go z poprzednią wersją (ta sama mapa i render).", "info", "panel");
                if (b.Po != null && dni <= 30)
                {
                    Func<double?, string> pr = d => !d.HasValue ? "—" : Math.Abs(d.Value) < 0.5 ? "bez zmian" : (d > 0 ? "+" : "−") + Math.Abs(Math.Round(d.Value, 1)).ToString(Liczby.IC).Replace('.', ',') + "%"; string f = "Prawdziwe " + Math.Round(b.Po.Fps ?? 0) + " fps", lo = "1% low " + Math.Round(b.Po.Low1 ?? 0);
                    D("benchwyn:" + kl, "Benchmark po zmianie: " + op, b.Przed == null ? f + ", " + lo + ". Przed zmianą nie było benchmarku z tą samą mapą, renderem i limitem – ten będzie punktem odniesienia." : b.DFps.HasValue && Math.Abs(b.DFps.Value) < 0.5 && (!b.DLow.HasValue || Math.Abs(b.DLow.Value) < 0.5) ? f + ", " + lo + " – bez zmian względem ostatniego benchmarku przed zmianą (ta sama mapa, render i limit)." : f + " (" + pr(b.DFps) + "), " + lo + " (" + pr(b.DLow) + ") względem ostatniego benchmarku przed zmianą – ta sama mapa, render i limit.", "info", "raport");
                }
            }
            foreach (string x in g.UwagiUstawien.Where(x => x.Contains("NVIDIA - "))) D("nv:" + x, "Sterownik NVIDIA zmienił ustawienie", Regex.Replace(Regex.Replace(x, "^UWAGA: NVIDIA - ", ""), " - zmienione w sterowniku.*$", " – popraw w Panelu sterowania NVIDIA"), "warn", "panel"); return l;
        }
        /// <summary>Podsumowanie tygodnia: niedziela od 21:00 albo pierwsze uruchomienie po niedzieli. Null = nie teraz.</summary>
        public static DateTime TydzienTeraz(DateTime teraz) { DateTime pon = teraz.Date.AddDays(-(((int)teraz.DayOfWeek + 6) % 7)); return teraz.DayOfWeek == DayOfWeek.Sunday && teraz.Hour >= 21 ? pon : pon.AddDays(-7); }
    }

    /// <summary>Pamięć pokazanych (każde raz) i kolejka na czas ciszy nocnej.</summary>
    public sealed class SkrzynkaPowiadomien
    {
        readonly string plik, odlozone; readonly Func<Ustawienia> ust; readonly Action<Powiadomienie, string> pokaz; readonly Action<string> log; readonly Func<DateTime> teraz; readonly Dictionary<string, string> pam = new Dictionary<string, string>(StringComparer.Ordinal);
        /// <summary>pokaz: treść i rodzaj (od niego zależą przyciski).</summary>
        public SkrzynkaPowiadomien(string lokalne, Func<Ustawienia> ustawienia, Action<Powiadomienie, string> wyswietl, Action<string> dziennik, Func<DateTime> zegar)
        {
            plik = Path.Combine(lokalne, "powiadomienia.json"); odlozone = Path.Combine(lokalne, "powiadomienia_noc.json"); ust = ustawienia; pokaz = wyswietl; log = dziennik; teraz = zegar;
            string stare = Path.Combine(lokalne, "zasobnik.json"); try { JObj j = File.Exists(plik) ? Json.Obiekt(File.ReadAllText(plik)) : File.Exists(stare) ? Json.Obiekt(File.ReadAllText(stare)).O("powiadomione") : null; if (j != null) foreach (string k in j.Klucze) pam[k] = j.T(k); } catch (FormatException) { } catch (IOException) { }   // zasobnik.json: pamięć 2.0
        }
        public bool Bylo(string klucz) { return pam.ContainsKey(klucz); } public DateTime? Kiedy(string klucz) { string s; DateTime t; return pam.TryGetValue(klucz, out s) && DateTime.TryParseExact(s, "s", Liczby.IC, System.Globalization.DateTimeStyles.None, out t) ? t : (DateTime?)null; }
        public bool BylPrzedrostek(string p) { return pam.Keys.Any(k => k.StartsWith(p, StringComparison.Ordinal)); }
        public void Zapamietaj(string klucz)
        {
            pam[klucz] = teraz().ToString("s", Liczby.IC); if (pam.Count > 300) foreach (string k in pam.OrderBy(x => x.Value, StringComparer.Ordinal).Take(pam.Count - 200).Select(x => x.Key).ToList()) pam.Remove(k); JObj j = new JObj(); foreach (KeyValuePair<string, string> x in pam) j[x.Key] = x.Value; Directory.CreateDirectory(Path.GetDirectoryName(plik)); Pliki.ZapiszBezpiecznie(plik, Json.Zapisz(j), false);
        }
        /// <summary>Jedno powiadomienie na klucz; w ciszy nocnej wróci przy następnym sprawdzeniu.</summary>
        public void Raz(string klucz, Powiadomienie p)
        {
            if (pam.ContainsKey(klucz)) return; string w = FiltrPowiadomien.Wolno(ust(), FiltrPowiadomien.Typ(klucz), p.Stan, teraz()); if (w == "cisza") return; Zapamietaj(klucz); if (w == "wylaczone") { log("Powiadomienie wyłączone w Ustawieniach: " + p.Tytul); return; } Zwykle(p, FiltrPowiadomien.Rodzaj(klucz));
        }
        /// <summary>Bez pamięci i ciszy nocnej; „Tylko najważniejsze” pomija rodzaje informacyjne.</summary>
        public void Zwykle(Powiadomienie p, string rodzaj) { if (FiltrPowiadomien.PomijajPrzyWaznych(rodzaj) && ust().Wl("powWazne")) { log("Powiadomienie pominięte (tylko najważniejsze): " + p.Tytul); return; } pokaz(p, rodzaj); }
        public void ZTrybuGry(IEnumerable<Powiadomienie> l)
        {
            Ustawienia u = ust(); List<Powiadomienie> noc = new List<Powiadomienie>(); foreach (Powiadomienie p in FiltrPowiadomien.Wybierz(l, u.Wl("powWazne"), log)) { string t = FiltrPowiadomien.TypTrybu(p.Tytul), w = FiltrPowiadomien.Wolno(u, t, p.Stan, teraz()); if (w == "ok") pokaz(p, t); else if (w == "cisza") { noc.Add(p); log("Powiadomienie odłożone do końca ciszy nocnej: " + p.Tytul); } else log("Powiadomienie pominięte (" + w + "): " + p.Tytul); }
            if (noc.Count > 0) { List<object> o = Odlozone(); foreach (Powiadomienie p in noc) { JObj j = new JObj(); j["t"] = p.Tytul; j["x"] = p.Tekst; j["a"] = p.Akcja; j["s"] = p.Stan; j["w"] = p.Wazne; j["czas"] = teraz().ToString("s", Liczby.IC); o.Add(j); } Directory.CreateDirectory(Path.GetDirectoryName(odlozone)); Pliki.ZapiszBezpiecznie(odlozone, Json.Zapisz(o), false); }
        }
        List<object> Odlozone() { try { return File.Exists(odlozone) ? ((System.Collections.IEnumerable)Json.Czytaj(File.ReadAllText(odlozone))).Cast<object>().ToList() : new List<object>(); } catch (FormatException) { return new List<object>(); } catch (InvalidCastException) { return new List<object>(); } }
        /// <summary>Po ciszy nocnej: odłożone z ostatnich 18 godzin.</summary>
        public void PoCiszy()
        {
            if (!File.Exists(odlozone) || FiltrPowiadomien.Wolno(ust(), "tryb", "info", teraz()) == "cisza") return; List<JObj> l = Odlozone().OfType<JObj>().ToList(); File.Delete(odlozone); List<Powiadomienie> w = new List<Powiadomienie>();
            foreach (JObj j in l) { DateTime t; if (DateTime.TryParseExact(j.T("czas"), "s", Liczby.IC, System.Globalization.DateTimeStyles.None, out t) && (teraz() - t).TotalHours > 18) { log("Powiadomienie odłożone – za stare: " + j.T("t")); continue; } w.Add(new Powiadomienie { Tytul = j.T("t"), Tekst = j.T("x"), Akcja = j.T("a"), Stan = j.T("s"), Wazne = j.B("w") }); } if (w.Count > 0) ZTrybuGry(w);
        }
    }
}
