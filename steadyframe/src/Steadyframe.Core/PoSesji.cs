// Po sesji: podsumowanie do dziennika, historia, awarie, Doradca, trendy, werdykty zmian, rekordy, Diagnoza i Autopilot. Kolejność jak w 2.0.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Powiadomienie { public string Tytul, Tekst, Akcja = "", Stan = "info"; public bool Wazne; }
    /// <summary>Średnia z poprzednich krótkich historii, gdy nie ma jeszcze historii meczów.</summary>
    public sealed class TrendSesji { public int N; public double? NaCelu, Opozn; }

    public sealed class UstawieniaPoSesji
    {
        public string Katalog, FolderGry, Lokalne, Benchmarki; public Ustawienia Ustawienia; public Platforma Platforma; public bool Starlink, LegionToolkit, WentylatoryMaks; public TrybyGry Tryby; public List<NowyBench> NoweBenchmarki = new List<NowyBench>(); public Func<Historia> Historia; public Action<string> Log = t => { };
        public string FolderBenchmarkow { get { return Path.Combine(FolderGry, "performance_results"); } } public string Raporty { get { return Path.Combine(Path.GetDirectoryName(FolderGry) ?? "", "crash_reports"); } }
        public Func<DateTime, DateTime, List<DateTime>> ZerwaniaGlosu = (a, b) => Diagnoza.ZerwaniaGlosu(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Discord\phoenix\logs"), a, b);
    }

    public sealed class Podsumowanie
    {
        public DateTime Start, Koniec; public string Plik = "", Gra = "", Wynik = "", Producent = "NVIDIA"; public double Minuty { get { return (Koniec - Start).TotalMinutes; } }
        public LicznikLacza Lacze; public KartaSesji Karta; public ProcesorSesji Procesor; public KlatkiSesji Klatki; public List<Mecz> Mecze = new List<Mecz>(); public List<PunktSesji> Punkty = new List<PunktSesji>(); public List<ProgramTla> Tlo = new List<ProgramTla>(), TloBezSystemu = new List<ProgramTla>(); public List<Skok> Skoki = new List<Skok>(); public PrzerwaniaSesji Przerwania; public string BladKlatek = "";
        public AnalizaPrzyciec Analiza; public int Roznice; public GrupaAwarii Awaria; public Zwalnianie Zwalnianie; public TrendKarty TrendKarty; public Rada Rada; public Trend Trend; public TrendSesji TrendSesji; public Rekordy Rekordy; public string Werdykt, OpisMeczow; public NowyBench Bench; public Historia Historia; public Ocena Ocena; public List<Powiadomienie> Powiadomienia = new List<Powiadomienie>();
        public bool Przywrocone;   // OneDrive albo iCloud wróciły po grze
    }

    public static class PoSesji
    {
        static readonly System.Globalization.CultureInfo PL = System.Globalization.CultureInfo.GetCultureInfo("pl-PL"); static string L(double? v) { return v.HasValue ? v.Value.ToString(Liczby.IC).Replace('.', ',') : ""; } static string Dz(string t) { return Core.Ocena.Duza(t); }
        public static string Kod(KoniecGry p) { return p == KoniecGry.Recznie ? "reczny" : p == KoniecGry.PoWybudzeniu ? "wybudzenie" : p == KoniecGry.PrzedUspieniem ? "usypianie" : p == KoniecGry.NieWystartowala ? "timeout" : "ok"; }
        public static string Strzalka(double? teraz, double? zwykle, double prog) { if (!teraz.HasValue || !zwykle.HasValue) return ""; double d = teraz.Value - zwykle.Value; return d >= prog ? "▲" : d <= -prog ? "▼" : "="; }

        /// <summary>Dane zebrane przez pomiar – także w trakcie gry (punkt kontrolny).</summary>
        public static DaneSesji Zbierz(PomiarSesji p, DateTime koniec, string wynik, UstawieniaPoSesji u, Podsumowanie s)
        {
            Historia h = u.Historia(); s.Start = p.Start; s.Koniec = koniec; s.Plik = Path.GetFileName(p.Plik); s.Gra = u.Tryby.Tekst; s.Wynik = wynik; s.Lacze = p.Lacze; s.Karta = p.Karta(); s.Procesor = p.Procesor(); s.Mecze = p.Mecze(); s.Gra = SladyTrybu.Opis(s.Gra, s.Mecze); h.OznaczInstancje(s.Mecze, s.Plik); s.Klatki = p.Klatki(s.Mecze); s.Punkty = p.Punkty(); s.Przerwania = p.Przerwania(); s.BladKlatek = p.BladKlatek; s.Historia = h;
            TloProcesow t = p.Tlo; if (t != null) { s.Tlo = t.Najwiecej(int.MaxValue, false); s.TloBezSystemu = t.Najwiecej(3, true); s.Skoki = t.Skoki(4); } s.Bench = u.NoweBenchmarki.LastOrDefault();
            return new DaneSesji { Start = s.Start, Koniec = koniec, Gra = s.Gra, Wynik = wynik, PlikLacza = s.Plik, Lacze = s.Lacze, Karta = s.Karta, Procesor = s.Procesor, Klatki = s.Klatki, Cel = h.Cel, Tlo = Tlo(s.Tlo, 3), SkokiTla = TloProcesow.OpisSkokow(s.Skoki, CzyjProgram.Opis), Benchmarki = u.NoweBenchmarki.Select(b => b.B.Plik).ToList() };
        }
        static string Tlo(IEnumerable<ProgramTla> l, int ile) { return string.Join(" · ", l.Take(ile).Select(x => x.Nazwa + " " + L(x.Proc) + "%")); }
        static void Czesc(UstawieniaPoSesji u, string n, Action a) { try { a(); } catch (Exception e) { u.Log("Po sesji – " + n + ": " + e.GetType().Name + " – " + e.Message); } }   // jedna nieudana część nie zatrzymuje reszty
        /// <summary>Nowe benchmarki z gry: archiwum, historia, wpis w dzienniku.</summary>
        public static List<NowyBench> Benchmarki(UstawieniaPoSesji u)
        {
            List<NowyBench> l = ImportBenchmarkow.Skanuj(u.Katalog, u.FolderBenchmarkow, u.Benchmarki); foreach (NowyBench b in l) u.Log("Benchmark: " + b.B.Plik + " – " + b.Opis + (b.Wynik != null && b.Wynik.DFps.HasValue ? " (średnio " + Core.Benchmarki.Proc(b.Wynik.DFps) + ")" : "") + "; kopia w folderze benchmarków"); return l;
        }

        public static Podsumowanie Wykonaj(WynikSesji w, UstawieniaPoSesji u)
        {
            Podsumowanie s = new Podsumowanie(); PomiarSesji p = w.Pomiar; if (p == null) return null; Action<string, Action> C = (n, a) => Czesc(u, n, a); Action<string> log = u.Log; DaneSesji d = null;
            C("Starlink", delegate { string t = p.PodsumowanieAnteny(); if (t != null) log(t); }); string lt = p.Lacze.Podsumowanie(w.Koniec, Path.GetFileName(p.Plik)); if (lt != null) log(lt); C("benchmark", delegate { u.NoweBenchmarki.AddRange(Benchmarki(u)); });
            d = Zbierz(p, w.Koniec, Kod(w.Powod), u, s); s.Producent = p.OstKarta != null && !File.Exists(Path.Combine(Environment.SystemDirectory, "nvml.dll")) ? (Komputer.Karta() ?? new KartaWSystemie { Producent = "NVIDIA" }).Producent : "NVIDIA"; C("dziennik", delegate { foreach (string x in Dziennik(s)) log(x); });
            C("wersje", delegate { new Wersje(u.Katalog, log).Aktualizuj(Wersje.Teraz(u.Katalog, u.FolderGry, u.Platforma), DateTime.Now, Platforma.SteamKatalog()); }); C("historia ustawień", delegate { new Wersje(u.Katalog, log).Ustawienia(u.LegionToolkit ? u.WentylatoryMaks : (bool?)null, Wersje.Fov(u.Katalog, u.FolderGry), s.Start); });
            C("historia sesji", delegate { ZapisSesji.Zapisz(u.Katalog, d); }); if (w.Powod != KoniecGry.PrzedUspieniem) C("ustawienia po sesji", delegate { List<string> r = new Wzorzec(u.Katalog, u.FolderGry, () => false).Kontrola(false).Roznice; s.Roznice = r.Count; foreach (string x in r) log("Po sesji: " + x); });
            C("awarie", delegate { ImportAwarii.Aktualizuj(u.Katalog, u.Raporty); s.Awaria = new AwarieGry(u.Historia()).Sesji(s.Start); if (s.Awaria != null) log("Raport awarii gry: " + AwarieGry.Krotko(s.Awaria) + " · " + AwarieGry.OpisStanu(s.Awaria)); });
            Ocen(s, u); return s;
        }
        /// <summary>Doradca, trendy, historia meczów, werdykty, rekordy, Diagnoza, Autopilot – z zebranych danych.</summary>
        public static void Ocen(Podsumowanie s, UstawieniaPoSesji u)
        {
            Action<string, Action> C = (n, a) => Czesc(u, n, a); Action<string> log = u.Log; Historia h = s.Historia = u.Historia(); h.TrybTeraz = SladyTrybu.ZOpisu(s.Gra); bool dluga = s.Minuty >= 20; KlatkiSesji k = s.Klatki; List<Mecz> mecze = s.Mecze.Where(m => m.JestMeczem && m.NaCelu.HasValue).ToList();
            Ocena o = s.Ocena = new Ocena(h) { PominPlik = s.Plik, Starlink = u.Starlink, LegionToolkit = u.LegionToolkit, Dlss33 = Regex.IsMatch(h.Gra.Tekst, @"(?m)^DLSSPerfModeMP@0;[^=]*= Ultra Performance") };
            C("zegar karty", delegate { if (dluga) s.Zwalnianie = o.Zwalnia(mecze, s.Karta != null ? s.Karta.SrMhz : null, s.Karta != null ? s.Karta.SrC : null, u.WentylatoryMaks); log("Zegar karty w meczach: " + (s.Zwalnianie != null ? "UWAGA – " + s.Zwalnianie.Tekst + " – " + s.Zwalnianie.Rada : "stabilny")); });
            C("analiza przycięć", delegate { string pl = Path.Combine(u.Katalog, "logi_lacza", s.Plik); if (s.Plik.Length == 0 || !File.Exists(pl) || mecze.Count == 0) return; s.Analiza = AnalizaPrzyciec.Policz(pl, mecze); if (s.Analiza == null || s.Analiza.N == 0) return; if (s.Analiza.N >= 8) o.Analiza = s.Analiza.Opis; log("Przycięcia – analiza chwil (" + s.Analiza.N + "): " + (s.Analiza.N < 8 ? "za mało przycięć do oceny" : s.Analiza.Opis.Length > 0 ? s.Analiza.Opis : "nic się nie wyróżnia") + (s.Analiza.Chwile ? " | " + string.Join("; ", s.Analiza.Czynniki.Where(c => c.Z > 0).OrderByDescending(c => c.Pewnosc).Take(5).Select(c => c.Tekst)) : "")); string tg = mecze.Where(m => m.Tryb.Length > 0).GroupBy(m => m.Tryb).OrderByDescending(g => g.Sum(m => m.Min)).Select(g => g.Key).FirstOrDefault(); int ns; AnalizaPrzyciec rz = tg != null && s.Analiza.Chwile ? AnalizaPrzyciec.ZOstatnich(u.Katalog, tg, h.Cel, Environment.ProcessorCount, out ns) : null; if (rz == null || rz.N < 8) return; log("Przycięcia – analiza łączna (" + SladyTrybu.Krotko(tg) + ", " + rz.N + " zdarzeń z ostatnich sesji): " + (rz.Przyczyna.Length > 0 ? rz.Przyczyna : "nic się nie wyróżnia") + " | " + string.Join("; ", rz.Czynniki.Where(c => c.Z > 0).OrderByDescending(c => c.Pewnosc).Take(3).Select(c => c.Tekst))); if (s.Analiza.Winne.Count == 0 && rz.Winne.Count > 0) { s.Analiza = rz; o.Analiza = rz.Opis; } });
            C("Doradca", delegate { s.Rada = o.Doradca(s.Karta, s.Procesor, s.Lacze.S, s.Bench != null ? s.Bench.Wynik : null, s.Roznice, k, s.TloBezSystemu, s.Zwalnianie, s.Awaria); log("Doradca: " + s.Rada.Tekst); });
            C("trend karty", delegate { if (!dluga || s.Karta == null) return; TrendKarty t = s.TrendKarty = o.Karta(s.Karta.SrC, s.Karta.LimitMocy); if (t != null) log("Karta na tle " + t.N + " poprzednich sesji: " + t.Tekst + (t.Stan == "warn" ? " – UWAGA: " + t.Rada : t.Stan == "info" ? " – informacja: " + t.Rada : " – w normie")); });
            log("Strażnik w tle: " + (s.Skoki.Count == 0 ? "bez skoków procesora i dysku w tle" : TloProcesow.OpisSkokow(s.Skoki.Take(3), CzyjProgram.Opis) + " – " + string.Join("; ", s.Skoki.Take(3).Select(x => x.Nazwa + ": " + CzyjProgram.Rada(x.Nazwa)))));
            C("mecze", delegate
            {
                if (dluga && k != null) { if (mecze.Count > 0) s.Trend = o.TrendTeraz = h.TrendMeczy(s.Mecze, s.Plik); if (s.Trend == null) s.TrendSesji = Sesje(h, s.Plik); } if (k != null && mecze.Count > 0 && (dluga || mecze.Any(m => m.Min >= Core.Autopilot.MinRajdu))) { PlikChwil.Uzupelnij(Path.Combine(u.Katalog, "logi_lacza", s.Plik), mecze); ZapisSesji.Mecze(u.Katalog, s.Plik, mecze); } s.OpisMeczow = k != null ? Mecze(h, mecze) : null;
                if (s.Trend != null && k != null) log("Trend (mecze: " + s.Trend.N + "; zwykle = " + s.Trend.NHist + " ostatnich z tym samym generatorem klatek): na celu klatek " + k.NaCelu + "% vs " + L(s.Trend.NaCelu) + "% " + Strzalka(k.NaCelu, s.Trend.NaCelu, 3) + " · opóźnienie " + Liczby.Ms(k.Opozn) + " ms vs " + Liczby.Ms(s.Trend.Opozn) + " ms " + Strzalka(k.Opozn, s.Trend.Opozn, 0.3)); if (s.OpisMeczow != null) log(s.OpisMeczow); List<string> tr = mecze.Where(m => m.Tryb.Length > 0).Select(m => Godzina(m.Od) + " " + SladyTrybu.Krotko(m.Tryb)).ToList(); if (tr.Count > 0) log("Tryb meczów: " + string.Join(", ", tr));
            });
            C("werdykty zmian", delegate
            {
                if (!dluga) return; Historia n = u.Historia(); List<Werdykt> l = n.WerdyktyZmian(); foreach (Werdykt x in l) log("Zmiana: " + Wersje.Tekst(x, s.Producent)); Werdykt ost = l.Where(x => x.Ocena != "malo" && x.Zmiana.T >= DateTime.Now.AddDays(-14)).OrderBy(x => x.Zmiana.T).LastOrDefault(); PorownanieZmiany pz = n.PoZmianie(); if (pz != null) { s.Werdykt = (pz.Skladnik == "sterownik" ? "Sterownik " + s.Producent + " " + pz.W : pz.Skladnik == "gra" ? "Aktualizacja gry " + pz.W : pz.Skladnik == "windows" ? "Windows " + pz.W : "Grafika") + ": mecze " + Math.Round(pz.Po) + "% vs " + Math.Round(pz.Przed) + "% " + Strzalka(pz.Po, pz.Przed, 3); log("Od zmiany wersji (" + pz.NPo + " " + Liczby.Odmiana(pz.NPo, "mecz", "mecze", "meczów") + " po, " + pz.NPrzed + " przed): " + s.Werdykt); } if (ost != null) s.Werdykt = Wersje.Tekst(ost, s.Producent);
                List<Werdykt> nw = Wersje.Nowe(Path.Combine(u.Lokalne, "werdykty.json"), l); foreach (Werdykt x in nw.Skip(Math.Max(0, nw.Count - 2))) s.Powiadomienia.Add(new Powiadomienie { Tytul = "Wynik zmiany: " + Wersje.Ocena(x), Tekst = Wersje.Tekst(x, s.Producent) + ".", Akcja = "raport", Stan = x.Ocena == "gorzej" ? "warn" : "info" });
            });
            C("rekordy", delegate
            {
                s.Rekordy = u.Historia().RekordySesji(s.Plik); if (!dluga) return; List<string> r = s.Rekordy.Lista; if (r.Count == 0) return; log("Rekordy: " + string.Join(" · ", r)); s.Powiadomienia.Add(new Powiadomienie { Tytul = r.Any(x => Regex.IsMatch(x, "^(najwięcej|najniższe|rekordowa)")) ? "Nowy rekord!" : "Czysta gra", Tekst = string.Join(" · ", r.Select(Dz)) + ". Kliknij – karta sesji trafi do schowka.", Akcja = "karta", Stan = "ok" });
            });
            if (s.Zwalnianie != null) s.Powiadomienia.Add(new Powiadomienie { Tytul = "Karta zwalniała z gorąca", Tekst = Dz(s.Zwalnianie.Tekst) + ". " + Dz(s.Zwalnianie.Rada) + ".", Akcja = "raport", Stan = "warn", Wazne = true }); TrendKarty tk = s.TrendKarty; if (tk != null && tk.Stan != "ok" && !(s.Zwalnianie != null && tk.Rodzaj == "temp")) s.Powiadomienia.Add(new Powiadomienie { Tytul = tk.Tytul, Tekst = Dz(tk.Tekst) + ". " + Dz(tk.Rada) + ".", Akcja = "raport", Stan = tk.Stan });
            C("Diagnoza", delegate { RwanyGlos g = u.Ustawienia.Wl("diagDiscord") ? Diagnoza.Glos(u.ZerwaniaGlosu(s.Start, s.Koniec)) : null; new Diagnoza(h, new AwarieGry(h)).PoSesji(s.Start, s.Plik, g, s.Lacze.S, k, s.Zwalnianie, s.Analiza); });
            C("termika", delegate { PlikChwil.Zwolnij(); Historia n = u.Historia(); WynikTermiki w = Termika.Licz(n); if (w == null) return; log("Termika karty: " + Liczby.Ms(w.Teraz) + " °C przy " + w.Moc + " W, na początku " + Liczby.Ms(w.Baza) + " °C (" + (w.Roz >= 0 ? "+" : "") + Liczby.Ms(w.Roz) + ")"); Powiadomienie p = Termika.Sygnal(w, Path.Combine(u.Lokalne, "termika.json"), DateTime.Now); if (p == null) return; new Diagnoza(n, new AwarieGry(n)).Dodaj(s.Start, "pogorszenie", p.Tytul, p.Tekst, s.Plik); s.Powiadomienia.Add(p); });
            C("pogorszenie", delegate { Historia n = u.Historia(); List<Odchylenie> l = Pogorszenie.Szukaj(n, s.Plik), nw = Pogorszenie.Nowe(Path.Combine(u.Lokalne, "pogorszenia.json"), l, n.Mecze.Where(m => m.Min >= 10 && string.Equals(m.Plik, s.Plik, StringComparison.OrdinalIgnoreCase)).Select(m => m.Tryb), DateTime.Now); foreach (Odchylenie x in l) { string pr = Pogorszenie.Przyczyna(x, s, n, u.Katalog), tr = x.Tryb.Length > 0 ? SladyTrybu.Krotko(x.Tryb) + ": " : ""; log("Pogorszenie " + tr + x.Tekst + " (norma z " + x.NHist + " meczów) – " + (pr.Length > 0 ? pr : "przyczyna nieznana")); if (nw.Count == 0 || x != nw[0]) continue; new Diagnoza(n, new AwarieGry(n)).Dodaj(s.Start, "pogorszenie", "Gorzej niż zwykle – " + tr + x.Tekst, pr.Length > 0 ? "Prawdopodobna przyczyna: " + pr + "." : "Przyczyna jeszcze nieznana – sprawdzam dalej.", s.Plik); if (s.Zwalnianie == null) s.Powiadomienia.Add(new Powiadomienie { Tytul = "Gorzej niż zwykle", Tekst = Dz(tr + x.Tekst) + ". " + (pr.Length > 0 ? "Prawdopodobna przyczyna: " + pr + "." : "Przyczyna jeszcze nieznana – sprawdzam dalej."), Akcja = "diagnoza", Stan = "warn", Wazne = true }); } });
            C("Autopilot", delegate { new SterAutopilota(u.Katalog, u.Historia, log).PoSesji(s.Plik); });
        }

        static TrendSesji Sesje(Historia h, string pomin)
        {
            bool bez = h.Cel == Historia.CelBezFg; List<Wiersz> r = h.Sesje.Where(x => h.TenSamTryb(x) && x.T("fps_limit_proc").Length > 0 && !string.Equals(x.T("plik_lacza"), pomin, StringComparison.OrdinalIgnoreCase) && Liczby.Parse0(x["minuty"]) >= 20 && ((int)Math.Round(Liczby.Parse0(x["fps_limit"])) == Historia.CelBezFg) == bez).ToList(); if (r.Count > 5) r = r.GetRange(r.Count - 5, 5); if (r.Count < 3) return null;
            Func<string, double?> sr = q => { double? v = Liczby.Srednia(r.Select(x => x.L(q))); return v.HasValue ? Math.Round(v.Value, 1) : (double?)null; }; return new TrendSesji { N = r.Count, NaCelu = sr("fps_limit_proc"), Opozn = sr("opozn_sr") };
        }
        public static string Godzina(double ms) { return new DateTimeOffset(621355968000000000L + (long)ms * 10000L, TimeSpan.Zero).ToLocalTime().ToString("HH:mm", Liczby.IC); }
        public static Mecz Najlepszy(IEnumerable<Mecz> m) { return m.OrderByDescending(x => x.NaCelu).ThenBy(x => x.Opozn ?? 999).FirstOrDefault(); } public static Mecz Najslabszy(IEnumerable<Mecz> m) { return m.OrderBy(x => x.NaCelu).ThenByDescending(x => x.Opozn ?? 0).FirstOrDefault(); }
        public static string Mecze(Historia h, List<Mecz> l)
        {
            int ni = l.Count(x => x.Instancja); List<Mecz> m = l.Where(x => !x.Instancja).ToList(); if (m.Count == 0) return null; string cel = h.Etykieta(null), inst = ni > 0 ? " · " + ni + " " + Liczby.Odmiana(ni, "zmiana", "zmiany", "zmian") + " instancji" : ""; Func<Mecz, string> op = x => cel + " " + x.NaCelu.Value.ToString(Liczby.IC) + "%" + (x.Opozn.HasValue ? ", " + L(x.Opozn) + " ms" : "");
            if (m.Count == 1) return "Mecz: 1 · " + op(m[0]) + inst; Mecz a = Najlepszy(m), b = Najslabszy(m); return "Mecze: " + m.Count + " · najlepszy " + Godzina(a.Od) + " – " + op(a) + " · najsłabszy " + Godzina(b.Od) + " – " + op(b) + inst;
        }
        static string Przyczyny(Dictionary<string, int> p)
        {
            string[][] n = { new[] { "gpu", "karta 95–100%" }, new[] { "moc", "limit mocy karty" }, new[] { "cpu", "rdzeń CPU 95%+" }, new[] { "ping", "skok pingu" }, new[] { "sl", "utrata Starlink" }, new[] { "tlo", "program w tle" }, new[] { "dpc", "przerwania sterowników" } }; Func<string, int> v = k => p.ContainsKey(k) ? p[k] : 0; List<string> l = n.Where(x => v(x[0]) > 0).OrderByDescending(x => v(x[0])).Select(x => x[1] + " " + v(x[0])).ToList(); if (v("bez") > 0) l.Add("bez związku " + v("bez")); return string.Join(", ", l);
        }
        static IEnumerable<string> Dziennik(Podsumowanie s)
        {
            KartaSesji g = s.Karta; ProcesorSesji c = s.Procesor; KlatkiSesji k = s.Klatki;
            if (g != null) { List<string> l = new List<string>(); if (g.SrC.HasValue) l.Add("śr. " + g.SrC + " °C (maks. " + g.MaksC + ")"); if (g.SrW.HasValue) l.Add("moc śr. " + g.SrW + " W (maks. " + g.MaksW + ")"); if (g.SrMhz.HasValue) l.Add("zegar śr. " + g.SrMhz + " MHz"); l.Add("obciążenie śr. " + g.SrObc + "% (na limicie ≥95%: " + g.PelneProc + "% czasu)"); if (g.LimitMocy.HasValue) l.Add("limit mocy " + g.LimitMocy + "% czasu, limit temperatury " + g.LimitTemp + "%"); yield return "GPU w sesji: " + string.Join(", ", l) + " (próbek pod obciążeniem: " + g.N + ")"; if (g.VramMaks.HasValue) yield return "VRAM w sesji: maks. " + L(g.VramMaks) + " / " + g.VramRazem + " GB · ≥95%: " + g.Vram95 + "% czasu gry"; }
            if (c != null) { yield return "CPU w sesji: obciążenie całości śr. " + c.SrCalosc + "%, najbardziej obciążony rdzeń śr. " + c.SrRdzen + "% (≥90%: " + c.GoracyProc + "% czasu), zegar rdzeni P śr. " + c.SrMhz + " MHz, gra śr. " + (c.SrGra.HasValue ? c.SrGra.ToString() : "-") + "% CPU"; if (c.LimitProc.HasValue) yield return c.LimitProc == 0 ? "CPU: Windows nie ograniczał wydajności procesora" : "CPU: Windows ograniczał wydajność procesora przez " + c.LimitProc + "% czasu (średnio do " + c.LimitDo + "% możliwości)"; }
            if (k != null)
            {
                yield return "Klatki w meczu: śr. " + k.Fps + " fps, 1% low " + k.Low1 + ", 0,1% low " + k.Low01 + ", najdłuższa klatka " + k.MaksMs + " ms, przycięcia ≥25 ms: " + k.P25 + ", ≥50 ms: " + k.P50 + " (" + L(k.P50Godz) + "/h; razem ze skokiem pingu: " + k.ZLacze + ", z kartą ≥95%: " + k.ZKarta + ", z rdzeniem CPU ≥95%: " + k.ZProcesor + ")" + (k.NaCelu.HasValue ? ", na limicie " + k.Limit + " FPS " + k.NaCelu + "% meczu" : "") + (k.Opozn.HasValue ? ", opóźnienie " + (k.OdWejscia ? "od myszy do obrazu" : "PC") + " śr. " + Liczby.Ms(k.Opozn) + " ms (najgorszy 1%: " + Liczby.Ms(k.Opozn99) + " ms)" : ", opóźnienie PC: brak znaczników Reflex z gry");
                if (k.P50Mecze.HasValue) yield return "Przycięcia w meczach (mecze: " + k.NMecze + ", " + k.MeczeMin + " min gry): ≥50 ms: " + k.P50Mecze + (k.P50MeczeGodz.HasValue ? " (" + L(k.P50MeczeGodz) + "/h)" : ""); if (k.P50Walka.HasValue) yield return "Przycięcia w walce (" + k.WalkaMin + " min): ≥50 ms: " + k.P50Walka + " (" + L(k.P50WalkaGodz) + "/h; próg uwagi dla trybu " + Math.Round(k.ProgWalka) + "/h)"; if (k.P50Mecze > 0 && k.Przyczyny != null) yield return "Przycięcia w meczach – zbieżne z: " + Przyczyny(k.Przyczyny);
                if ((k.RodzSilnik ?? 0) + (k.RodzKarta ?? 0) + (k.RodzObraz ?? 0) > 0) yield return "Przycięcia w grze – rodzaj klatki: silnik gry " + k.RodzSilnik + ", karta " + k.RodzKarta + ", wyświetlanie (sterownik / system) " + k.RodzObraz;
            }
            else if (!string.IsNullOrEmpty(s.BladKlatek)) yield return "Klatki: brak pomiaru – " + (s.BladKlatek == "brak_uprawnien" ? "konto poza grupą Performance Log Users" : s.BladKlatek);
            if (s.Przerwania != null) yield return "Przerwania sterowników (DPC + ISR, najbardziej obciążony rdzeń): śr. " + L(s.Przerwania.Srednio) + "%, maks. " + L(s.Przerwania.Maks) + "% (rdzeń " + s.Przerwania.Rdzen + "), ≥20% w " + L(s.Przerwania.GoracyProc) + "% próbek"; if (s.Tlo.Count > 0) yield return "Tło w meczu razem: " + s.Tlo.Sum(x => x.Proc).ToString("0.0", PL) + "% całego CPU (wszystko poza grą); największe: " + Tlo(s.Tlo, 8);
        }

        /// <summary>Już po panelu i sprzątaniu: awaria z dziennika Windows, raport gry (bywa gotowy dopiero po chwili), naprawione awarie, porządki.</summary>
        public static List<Powiadomienie> NaKoniec(WynikSesji w, Podsumowanie s, UstawieniaPoSesji u)
        {
            List<Powiadomienie> l = new List<Powiadomienie>(); Action<string, Action> C = (n, a) => Czesc(u, n, a);
            C("historia awarii", delegate { if (w.Awaria == null) return; string m = ZapisSesji.Moment(w.Awaria, w.Powod == KoniecGry.OknoZniknelo, s != null ? s.Mecze : null); Func<string, string> v = q => { Wiersz x = Csv.Czytaj(Path.Combine(u.Katalog, "historia_wersji.csv")).LastOrDefault(r => string.Equals(r["skladnik"], q, StringComparison.OrdinalIgnoreCase)); return x != null ? x.T("wersja") : ""; }; if (ZapisSesji.Awaria(u.Katalog, w.Awaria, m, v("sterownik"), v("gra"), s != null ? s.Plik : "")) u.Log("Awaria gry " + (m == "mecz" ? "W MECZU" : "przy wyjściu") + " – zapisana w historii awarii"); });
            C("raport awarii", delegate
            {
                ImportAwarii.Aktualizuj(u.Katalog, u.Raporty); AwarieGry a = new AwarieGry(u.Historia()); GrupaAwarii g = (s != null ? s.Awaria : null) ?? a.Sesji(w.Start); if (g != null) l.Add(new Powiadomienie { Tytul = "Awaria gry", Tekst = Dz(AwarieGry.Krotko(g)) + ". " + (g.Winny == "sterownik" ? "Sprawdź w raporcie, czy powtarza się na tym sterowniku." : "Szczegóły w raporcie."), Akcja = "stabilnosc", Stan = "warn", Wazne = g.Winny == "sterownik" || g.Winny == "program" });
                foreach (GrupaAwarii x in a.Naprawione(Path.Combine(u.Lokalne, "awarie_stan.json"))) l.Add(new Powiadomienie { Tytul = "Awaria gry naprawiona", Tekst = "Awaria, która wywaliła grę " + x.N + " razy, nie wróciła po aktualizacji gry (" + Math.Round(x.GodzPo) + " h grania).", Akcja = "stabilnosc", Stan = "ok" });
            });
            C("kopia historii", delegate { if (!u.Ustawienia.Wl("kopiaPoSesji") || s == null) return; string p = KopiaHistorii.Zrob(u.Katalog, KopiaHistorii.Folder(u.Ustawienia), DateTime.Now); if (p != null) u.Log("Kopia historii: " + Path.GetFileName(p) + " (" + new FileInfo(p).Length / 1024 + " KB)"); });
            C("porządki", delegate { int n = Porzadki.Kopie(u.Katalog, Math.Max(2, u.Ustawienia.Liczba("kopieIle"))); if (n > 0) u.Log("Porządek: " + n + " starszych kopii zapasowych → archiwum_kopii.zip"); n = Porzadki.Pomiary(u.Katalog, 60, DateTime.Now); if (n > 0) u.Log("Porządek: " + n + " plików pomiarów starszych niż 60 dni → Kosz (podsumowania zostają w historii)"); }); return l;
        }
    }

    /// <summary>Czyj to program w tle i co z nim zrobić. Procesu gry nikt tu nie pyta – nie ma go na liście tła.</summary>
    public static class CzyjProgram
    {
        static readonly Dictionary<string, string> pam = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); static readonly HashSet<string> System_ = new HashSet<string>(new[] { "System", "Registry", "dwm", "csrss", "svchost", "audiodg", "explorer", "lsass", "services", "wininit", "winlogon", "smss", "fontdrvhost", "Memory Compression", "WmiPrvSE", "SearchIndexer", "powershell", "conhost", "Steadyframe", "nvcontainer", "NVDisplay.Container", "Lenovo Legion Toolkit", "SteelSeriesGG", "SteelSeriesEngine", "SteelSeriesSonar", "steam", "steamwebhelper", "claude", "cod", "sp26-cod", "cod25-cod", "cod24-cod" }, StringComparer.OrdinalIgnoreCase);
        static bool M(string t, string w) { return Regex.IsMatch(t ?? "", w, RegexOptions.IgnoreCase); }
        public static string Opis(string n)
        {
            lock (pam)
            {
                string w; if (pam.TryGetValue(n, out w)) return w; if (System_.Contains(n) || M(n, "^(MsMpEng|MpDefender|TiWorker|TrustedInstaller|Search|PresentMon|cod|sp\\d+-)")) return ""; System.Diagnostics.Process[] l = System.Diagnostics.Process.GetProcessesByName(n); try { foreach (System.Diagnostics.Process p in l) try { System.Diagnostics.FileVersionInfo v = p.MainModule.FileVersionInfo; return pam[n] = Zloz(n, v.ProductName, v.FileDescription, v.CompanyName, p.MainModule.FileName); } catch (System.ComponentModel.Win32Exception) { } catch (InvalidOperationException) { } catch (FileNotFoundException) { } } finally { foreach (System.Diagnostics.Process p in l) p.Dispose(); } return "";
            }
        }
        public static string Zloz(string n, string produkt, string opis, string firma, string sciezka)
        {
            string p = (produkt ?? "").Trim(), f = Regex.Replace((firma ?? "").Trim(), @",?\s+(Inc\.?|LLC|Ltd\.?|Corporation|Corp\.?|GmbH|B\.V\.|S\.A\.)$", "", RegexOptions.IgnoreCase); if (p.Length == 0) p = (opis ?? "").Trim(); if (p.Length == 0) p = (Path.GetDirectoryName(sciezka) ?? "").Split('\\').LastOrDefault(x => x.Length > 0 && !M(x, @"^(bin|current|app-[\d.]+|x64|x86|resources|[\d.]+|Temp|\w:)$")) ?? "";
            string w = p.Length > 0 && f.Length > 0 && p.IndexOf(f, StringComparison.OrdinalIgnoreCase) < 0 ? p + ", " + f : p.Length > 0 ? p : f; w = Regex.Replace(Regex.Replace(w, @"[;|·\[\]\r\n®™]", " "), @"\s{2,}", " ").Trim(); if (w.Length > 48) w = w.Substring(0, 47).TrimEnd() + "…"; Func<string, string> g = x => Regex.Replace(x, "[^A-Za-z0-9]", ""); return string.Equals(g(w), g(n), StringComparison.OrdinalIgnoreCase) ? "" : w;
        }
        static readonly string[][] Rady = { new[] { "^(MsMpEng|MpDefenderCoreService|NisSrv|MpCmdRun)$", "skanowanie Microsoft Defender – Ustawienia → System: wykluczenia Defendera" }, new[] { "^(TiWorker|TrustedInstaller|MoUsoCoreWorker|wuauclt|usocoreworker|UsoClient|WaaSMedicAgent|SIHClient)$", "Windows Update – Ustawienia → System: sesja bez przeszkód" }, new[] { "^(SearchIndexer|SearchProtocolHost|SearchFilterHost)$", "indeksowanie Windows – Ustawienia → System: sesja bez przeszkód" }, new[] { "^(CompatTelRunner|DeviceCensus|DiagTrack)$", "telemetria Windows (zadanie zgodności) – zwykle raz na kilka dni" }, new[] { @"^(OneDrive|OneDrive\.Sync\.Service|FileCoAuth)$", "OneDrive – tryb gry go zamyka; wrócił w trakcie gry" }, new[] { "^(steam|steamwebhelper|steamservice)$", "Steam – pobieranie lub aktualizacja w tle" }, new[] { "^(svchost|System|Registry|dwm|csrss|audiodg|Memory Compression|explorer|lsass|services)$", "proces systemu Windows" }, new[] { "^(OfficeClickToRun|OfficeC2RClient|integrator)$", "aktualizacja Microsoft Office w tle" } };
        public static string Rada(string n) { string[] r = Rady.FirstOrDefault(x => M(n, x[0])); if (r != null) return r[1]; if (M(n, "(updat|setup|install)")) { string p; lock (pam) pam.TryGetValue(n, out p); return "aktualizacja" + (string.IsNullOrEmpty(p) ? " programu" : " (" + p + ")") + " w tle – kończy się sama; gdy wraca w każdej sesji, wyłącz jej autostart w tym programie"; } return "można dodać do Programów w tle (zamykane na czas gry)"; }
    }
}
