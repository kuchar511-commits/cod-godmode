// Diagnoza: kto zawinił (Discord, łącze, karta, przycięcia, awarie) i zapis stanu Autopilota. Odpowiednik Autopilot_COD v1.1.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Zdarzenie { public DateTime T; public string Tytul, Opis, Stan; }
    public sealed class RwanyGlos { public int N; public DateTime Od, Do; }

    public sealed class Diagnoza
    {
        static readonly string[] Kol = { "data", "czas", "rodzaj", "tytul", "opis", "plik_lacza" }; readonly Historia h; readonly AwarieGry aw; readonly string plik;
        public Diagnoza(Historia hist, AwarieGry awarie) { h = hist; aw = awarie; plik = Path.Combine(h.Katalog, "historia_diagnoza.csv"); }
        IEnumerable<Wiersz> Wpisy() { return Csv.Czytaj(plik).Where(r => Czas.Minuta(r["data"] + " " + r["czas"]).HasValue); }

        /// <summary>Tylko chwile zerwania połączenia głosowego z dziennika Discorda; żadnych treści, nazw ani kont.</summary>
        public static List<DateTime> ZerwaniaGlosu(string katalog, DateTime od, DateTime d)
        {
            List<DateTime> w = new List<DateTime>(); if (!Directory.Exists(katalog)) return w;
            foreach (FileInfo f in new DirectoryInfo(katalog).GetFiles("discord-desktop.log*").Where(x => x.LastWriteTime >= od && x.Length > 0))
                try
                {
                    using (FileStream fs = new FileStream(f.FullName, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) using (StreamReader sr = new StreamReader(fs))
                    { string l; while ((l = sr.ReadLine()) != null) { if (!l.Contains("gateway closed") || l.IndexOf("voice", StringComparison.OrdinalIgnoreCase) < 0) continue; Match m = Regex.Match(l, "\"timestamp\":\"([^\"]+)\""); DateTime t; if (m.Success && DateTime.TryParse(m.Groups[1].Value, Liczby.IC, DateTimeStyles.AssumeUniversal, out t) && t >= od && t <= d) w.Add(t); } }
                }
                catch (IOException) { }
            w.Sort(); return w;
        }
        /// <summary>Co najmniej 2 zerwania w 5 minut; pojedyncze (np. wyjście z kanału) pomijane.</summary>
        public static RwanyGlos Glos(List<DateTime> c) { RwanyGlos n = null; foreach (DateTime t in c) { List<DateTime> q = c.Where(x => x >= t && x <= t.AddMinutes(5)).ToList(); if (q.Count >= 2 && (n == null || q.Count > n.N)) n = new RwanyGlos { N = q.Count, Od = q[0], Do = q[q.Count - 1] }; } return n; }

        public bool Dodaj(DateTime t, string rodzaj, string tytul, string opis, string plikLacza)
        {
            if (!string.IsNullOrEmpty(plikLacza) && Wpisy().Any(r => string.Equals(r["rodzaj"], rodzaj, StringComparison.OrdinalIgnoreCase) && string.Equals(r["plik_lacza"], plikLacza, StringComparison.OrdinalIgnoreCase))) return false;
            Pliki.DopiszCsv(plik, Kol, new Dictionary<string, string> { { "data", t.ToString("yyyy-MM-dd", Liczby.IC) }, { "czas", t.ToString("HH:mm", Liczby.IC) }, { "rodzaj", rodzaj }, { "tytul", tytul }, { "opis", opis }, { "plik_lacza", plikLacza } }); return true;
        }
        public void PoSesji(DateTime start, string plikLacza, RwanyGlos glos, LaczeSesji l, KlatkiSesji k, Zwalnianie z, AnalizaPrzyciec an)
        {
            if (glos != null) Dodaj(glos.Od, "discord", "Dźwięk na Discordzie rwał – serwer głosowy Discorda", glos.N + " zerwania połączenia od " + glos.Od.ToString("HH:mm", Liczby.IC) + " do " + glos.Do.ToString("HH:mm", Liczby.IC) + ". " + (l != null && l.Przerwy == 0 ? "Twoje łącze było w normie. " : "") + "Pomaga zmiana regionu kanału.", plikLacza);
            if (l != null && l.Przerwy > 0 && l.PrzerwySek >= 3) { bool lok = l.AntenaPrzerwy > 0; Dodaj(start, "lacze", lok ? "Przerwa w łączu – kabel, router lub zasilanie anteny" : "Przerwa w łączu – po stronie dostawcy", l.Przerwy + " " + Liczby.Odmiana(l.Przerwy, "przerwa", "przerwy", "przerw") + ", razem " + (int)Math.Round(l.PrzerwySek) + " s. " + (lok ? "Lokalna sieć też nie odpowiadała." : "Lokalna sieć odpowiadała."), plikLacza); }
            if (z != null) Dodaj(start, "karta", "Karta zwalniała z gorąca", Ocena.Duza(z.Tekst) + ". " + Ocena.Duza(z.Rada) + ".", plikLacza); if (k == null) return; OcenaPrzyciec o = k.Przyciecia(); if (o.Gdzie != "w walce" || !o.Uwaga) return;
            Dictionary<string, string> nz = new Dictionary<string, string> { { "tlo", "program w tle" }, { "gpu", "karta na 95–100%" }, { "moc", "limit mocy karty" }, { "cpu", "procesor na 95–100%" }, { "ping", "skoki pingu" }, { "dpc", "sterowniki (przerwania)" } }; string kto = "silnik gry albo doczytywanie mapy";
            if (k.Przyczyny != null) { string pk = nz.Keys.OrderByDescending(x => k.Przyczyny[x]).First(); if (k.Przyczyny[pk] >= Math.Max(1, Math.Ceiling(o.N * 0.4))) kto = nz[pk]; } if (an != null && an.Winne.Count > 0) kto = an.Winne[0].Nazwa; else if (an != null && an.Okres > 0) kto = "program działający co " + an.Okres + " s"; else if (an != null && an.Chwile && an.N >= 8) kto = "silnik gry"; Dodaj(start, "przyciecia", "Przycięcia w walce – " + kto, o.N.ToString(Liczby.IC) + " " + Liczby.Odmiana((int)o.N, "przycięcie", "przycięcia", "przycięć") + " w " + o.Min + " min walki." + (an != null && an.Przyczyna.Length > 0 ? " " + Ocena.Duza(an.Przyczyna) + "." : ""), plikLacza);
        }
        /// <summary>Wpis o przycięciach sprzed osobnych progów dla trybów: sesja, która mieści się w normie swojego trybu, nie jest problemem.</summary>
        bool WNormie(string plik) { if (string.IsNullOrEmpty(plik)) return false; Wiersz s = h.Sesje.LastOrDefault(x => string.Equals(x.T("plik_lacza"), plik, StringComparison.OrdinalIgnoreCase)); double? w = s != null ? h.WalkaGodz(s) : null; return w.HasValue && w < h.ProgSesji(plik, Progi.Uwaga); }
        public List<Zdarzenie> Lista(int dni, int ile)
        {
            DateTime od = h.Teraz.Date.AddDays(-dni + 1); List<Zdarzenie> w = Wpisy().Where(r => !(r["rodzaj"] == "przyciecia" && WNormie(r["plik_lacza"]))).Select(r => new Zdarzenie { T = Czas.Minuta(r["data"] + " " + r["czas"]).Value, Tytul = r.T("tytul"), Opis = r.T("opis"), Stan = r["rodzaj"] == "discord" ? "info" : "warn" }).Where(x => x.T >= od).ToList();
            Dictionary<string, GrupaAwarii> gr = aw.Grupy().ToDictionary(g => g.Klucz, StringComparer.OrdinalIgnoreCase); Dictionary<string, int> lp = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
            foreach (Awaria a in aw.Lista.OrderBy(x => x.T))
            {
                int n; lp.TryGetValue(a.Klucz, out n); lp[a.Klucz] = ++n; if (a.T < od) continue; GrupaAwarii g = gr[a.Klucz]; string kto = g.Winny == "gra" ? "błąd gry" : g.Winny == "sterownik" ? "sterownik albo karta" : g.Winny == "program" ? "obcy program: " + a.Modul : "przyczyna nieznana", gdz = a.Moment == "mecz" ? "w meczu" : a.Moment == "start" ? "przy starcie" : a.Moment == "wyjscie" ? "przy wyjściu" : "w lobby";
                w.Add(new Zdarzenie { T = a.T, Tytul = "Gra wywaliła się " + gdz + " – " + kto + (n >= 2 ? ", " + n + ". raz ten sam" : ""), Stan = g.Winny == "gra" ? "info" : "warn", Opis = (g.Winny == "gra" ? "Nie sterownik ani karta. " : "") + Ocena.Duza(AwarieGry.OpisStanu(g)) + "." });
            }
            return w.OrderByDescending(x => x.T).Take(ile).ToList();
        }
    }

    public sealed class ZmianaUstawienia { public string K, A, B; }
    public sealed class SesjaTestu { public string Plik = "", Wariant, Czas; }
    public sealed class TestAutopilota { public string Id, Nazwa, Kierunek, Start, Kopia, Wersje; public List<ZmianaUstawienia> Zmiany = new List<ZmianaUstawienia>(); public List<SesjaTestu> Sesje = new List<SesjaTestu>(); }

    /// <summary>Stan Autopilota w autopilot.json – ten sam plik i układ co w 2.0.</summary>
    public sealed class StanAutopilota
    {
        public bool Wl; public string Zgoda = "", Info = ""; public List<string> Lista = new List<string> { "model", "czasteczki", "modele", "teren", "swiatlo", "pamiec", "tekstury", "watki" }; public TestAutopilota Test; public List<ZmianaUstawienia> Wgrane = new List<ZmianaUstawienia>();
        public static StanAutopilota Wczytaj(string p)
        {
            StanAutopilota s = new StanAutopilota(); JObj j; try { if (!File.Exists(p)) return s; j = Json.Obiekt(File.ReadAllText(p)); } catch (FormatException) { return s; }
            s.Wl = j.B("wl"); s.Zgoda = j.T("zgoda"); s.Info = j.T("info"); if (j["lista"] != null) s.Lista = j.Lista("lista").Select(Json.Tekst).Where(x => x.Length > 0).ToList(); if (j["lista"] != null && !j.B("plynnosc")) s.Lista.AddRange(Autopilot.Plynnosc.Where(x => !s.Lista.Contains(x)));   /* lista sprzed 2.8 */ foreach (JObj w in j.Lista("wgrze").OfType<JObj>()) if (w.T("k").Length > 0) s.Wgrane.Add(new ZmianaUstawienia { K = w.T("k"), B = w.T("w") });
            JObj t = j.O("test"); if (t == null) return s; s.Test = new TestAutopilota { Id = t.T("id"), Nazwa = t.T("nazwa"), Kierunek = t.T("kierunek"), Start = t.T("start"), Kopia = t.T("kopia"), Wersje = t.T("wersje"), Zmiany = t.Lista("zmiany").OfType<JObj>().Select(z => new ZmianaUstawienia { K = z.T("k"), A = z.T("a"), B = z.T("b") }).ToList(), Sesje = t.Lista("sesje").OfType<JObj>().Select(x => new SesjaTestu { Plik = x.T("plik"), Wariant = x.T("war"), Czas = x.T("czas") }).ToList() }; return s;
        }
        public void Zapisz(string p)
        {
            JObj j = new JObj(); j["wl"] = Wl; j["zgoda"] = Zgoda; j["lista"] = Lista; j["plynnosc"] = true; JObj t = null;
            if (Test != null) { t = new JObj(); t["id"] = Test.Id; t["nazwa"] = Test.Nazwa; t["kierunek"] = Test.Kierunek; t["zmiany"] = Test.Zmiany.Select(z => { JObj o = new JObj(); o["k"] = z.K; o["a"] = z.A; o["b"] = z.B; return o; }).ToList(); t["start"] = Test.Start; t["kopia"] = Test.Kopia; t["wersje"] = Test.Wersje; t["sesje"] = Test.Sesje.Select(x => { JObj o = new JObj(); o["plik"] = x.Plik; o["war"] = x.Wariant; o["czas"] = x.Czas; return o; }).ToList(); }
            j["test"] = t; j["info"] = Info; j["wgrze"] = Wgrane.Select(z => { JObj o = new JObj(); o["k"] = z.K; o["w"] = z.B; return o; }).ToList(); Pliki.ZapiszBezpiecznie(p, Json.Zapisz(j), false);
        }
        /// <summary>Podmienia we wzorcu same wartości, reszta pliku zostaje co do znaku. Zwraca "", "zmienione" albo "reczna" (wartość spoza testu – nic nie zapisuje).</summary>
        public static string UstawWariant(string wzorzec, IEnumerable<ZmianaUstawienia> zmiany, bool b)
        {
            byte[] by = File.ReadAllBytes(wzorzec); bool bom = by.Length >= 3 && by[0] == 239 && by[1] == 187 && by[2] == 191; string t0 = new UTF8Encoding(false).GetString(by, bom ? 3 : 0, by.Length - (bom ? 3 : 0)), t = t0;
            foreach (ZmianaUstawienia z in zmiany) { Match m = Regex.Match(t, "\"" + Regex.Escape(z.K) + "\"\\s*:\\s*\"([^\"]*)\""); string j = m.Success ? m.Groups[1].Value : null; if (j != z.A && j != z.B) return "reczna"; t = t.Substring(0, m.Groups[1].Index) + (b ? z.B : z.A) + t.Substring(m.Groups[1].Index + m.Groups[1].Length); }
            if (t == t0) return ""; Json.Czytaj(t); File.WriteAllText(wzorzec, t, new UTF8Encoding(bom)); return "zmienione";
        }
    }
}

namespace Steadyframe.Core
{
    using System;
    using System.Collections.Generic;
    using System.Globalization;
    using System.IO;
    using System.Linq;

    public sealed class RadaPoAktualizacji { public DateTime T; public string Nazwa, Wynik, Rada, Stan; }

    /// <summary>Strażnik aktualizacji: werdykt „przed i po” z radą.</summary>
    public static class RadyAktualizacji
    {
        public static string NazwaZmiany(Werdykt w, string producent) { return w.Skladnik == "gra" ? "Aktualizacja gry" : (w.Skladnik == "sterownik" ? "Sterownik " + producent : "Windows") + ": " + w.Zmiana.P + " → " + w.Zmiana.W; }
        public static List<RadaPoAktualizacji> Lista(Historia h, string producent)
        {
            return h.WerdyktyZmian().Where(w => w.Skladnik == "sterownik" || w.Skladnik == "gra" || w.Skladnik == "windows").OrderByDescending(w => w.Zmiana.T).Select(w => new RadaPoAktualizacji
            {
                T = w.Zmiana.T, Nazwa = NazwaZmiany(w, producent), Wynik = w.Ocena == "malo" ? "za wcześnie" : w.Ocena == "mieszane" ? "raz lepiej, raz gorzej" : w.Ocena == "bez" ? "bez różnicy" : w.Ocena, Stan = w.Ocena == "gorzej" ? "warn" : w.Ocena == "lepiej" || w.Ocena == "bez" ? "ok" : "info",
                Rada = w.Ocena == "gorzej" ? (w.Skladnik == "sterownik" ? "Wróć do poprzedniego sterownika" : w.Skladnik == "windows" ? "Rozważ odinstalowanie aktualizacji w Windows Update" : "Poczekaj na kolejną aktualizację gry") : w.Ocena == "mieszane" ? "Zostaw, sprawdzam dalej" : w.Ocena == "malo" ? "Sprawdzam: " + Math.Min(5, w.NB) + " z 5 meczów" : "Zostaw"
            }).ToList();
        }
    }

    /// <summary>Zgoda, wstrzymanie, lista dozwolonych zmian i zakończenie testu Autopilota.</summary>
    public sealed class SterAutopilota
    {
        static readonly string[] Kol = { "start", "koniec", "nazwa", "zmiany", "decyzja", "wynik", "mecze_a", "mecze_b", "lim_a", "lim_b", "lat_a", "lat_b", "real_a", "real_b", "gu95_a", "gu95_b", "p50h_a", "p50h_b", "p50w_a", "p50w_b", "p50p_a", "p50p_b" };
        readonly string katalog; readonly Func<Historia> historia; readonly Action<string> log; public SterAutopilota(string kat, Func<Historia> h, Action<string> dziennik) { katalog = kat; historia = h; log = dziennik; }
        string Plik { get { return Path.Combine(katalog, "autopilot.json"); } } string Wzorzec { get { return Path.Combine(katalog, "COD_wzorzec.json"); } }
        public void Wlacz(bool wl)   // wstrzymany = w grze zostają stare ustawienia
        {
            StanAutopilota s = StanAutopilota.Wczytaj(Plik); s.Wl = wl; if (wl && s.Zgoda.Length == 0) s.Zgoda = DateTime.Now.ToString("s", Liczby.IC); if (!wl && s.Test != null) { StanAutopilota.UstawWariant(Wzorzec, s.Test.Zmiany, false); s.Test.Sesje.RemoveAll(x => string.IsNullOrEmpty(x.Plik)); }
            s.Zapisz(Plik); log("Autopilot: " + (wl ? "włączony" : "wstrzymany" + (s.Test != null ? " – w grze zostają stare ustawienia" : "")));
        }
        public void Dozwolone(string id, bool wl) { StanAutopilota s = StanAutopilota.Wczytaj(Plik); s.Lista.RemoveAll(x => x == id); if (wl) s.Lista.Add(id); s.Zapisz(Plik); if (!wl && s.Test != null && s.Test.Id == id) Zakoncz("przerwany", "ustawienie wyjęte z listy", null); }
        /// <summary>Gra, sterownik, Windows i generator klatek – zmiana w trakcie testu zaczyna go od nowa.</summary>
        string WersjeTeraz(Historia h) { List<Wiersz> w = Csv.Czytaj(Path.Combine(katalog, "historia_wersji.csv")); return string.Join("|", new[] { "gra", "sterownik", "windows" }.Select(s => { Wiersz x = w.LastOrDefault(r => string.Equals(r["skladnik"], s, StringComparison.OrdinalIgnoreCase)); return x != null ? s + "=" + x.T("wersja") : null; }).Where(x => x != null).Concat(new[] { "fg=" + h.Gra.Mnoznik })); }
        /// <summary>Przed startem gry (gra zamknięta): wariant na tę sesję trafia do wzorca. Zwraca "A", "B" albo "" (nic do sprawdzania).</summary>
        public string PrzedGra()
        {
            StanAutopilota s = StanAutopilota.Wczytaj(Plik); if (s.Wgrane.Count > 0) { s.Wgrane.Clear(); s.Zapisz(Plik); } if (!s.Wl || File.Exists(Path.Combine(katalog, "test_ab.json"))) return ""; Historia h = historia();
            if (s.Test == null)
            {
                if (!File.Exists(Wzorzec)) return ""; Propozycja p = Autopilot.Kolejka(h, File.ReadAllText(Wzorzec), s.Lista, 1).FirstOrDefault(); if (p == null) return ""; string kd = Path.Combine(katalog, "_kopie_zapasowe"), k = "COD_wzorzec.json.backup_" + DateTime.Now.ToString("yyyyMMdd_HHmmss", Liczby.IC) + "_autopilot"; Directory.CreateDirectory(kd); File.Copy(Wzorzec, Path.Combine(kd, k), true);
                s.Test = new TestAutopilota { Id = p.Id, Nazwa = p.Nazwa, Kierunek = p.Kierunek, Start = DateTime.Now.ToString("s", Liczby.IC), Kopia = k, Wersje = WersjeTeraz(h), Zmiany = new List<ZmianaUstawienia> { new ZmianaUstawienia { K = p.Klucz, A = p.A, B = p.B } } }; log("Autopilot: nowy test – " + p.Nazwa);
            }
            TestAutopilota t = s.Test; string w = WersjeTeraz(h); if (t.Wersje != w) { t.Wersje = w; if (t.Sesje.Count > 0) { t.Sesje.Clear(); log("Autopilot: aktualizacja gry, sterownika lub Windows – test liczony od nowa"); } }
            t.Sesje.RemoveAll(x => string.IsNullOrEmpty(x.Plik)); List<MeczH>[] g = Autopilot.Grupy(h, t); MeczH om = g[0].Concat(g[1]).OrderBy(m => m.T).LastOrDefault(); string tr = om != null ? om.Tryb : ""; int a = g[0].Count(m => m.Tryb == tr), b = g[1].Count(m => m.Tryb == tr);   /* ten sam tryb co ostatnio */ string ost = t.Sesje.Count > 0 ? t.Sesje[t.Sesje.Count - 1].Wariant : "B", war = b < a ? "B" : a < b ? "A" : ost == "A" ? "B" : "A";
            if (StanAutopilota.UstawWariant(Wzorzec, t.Zmiany, war == "B") == "reczna") { s.Zapisz(Plik); Zakoncz("przerwany", "ustawienie zmienione ręcznie", null); return ""; }
            t.Sesje.Add(new SesjaTestu { Wariant = war, Czas = DateTime.Now.ToString("s", Liczby.IC) }); s.Wgrane = t.Zmiany.Select(z => new ZmianaUstawienia { K = z.K, B = war == "B" ? z.B : z.A }).ToList(); s.Zapisz(Plik); log("Autopilot: ta sesja = wariant " + war + " (" + string.Join(", ", s.Wgrane.Select(z => z.K + " = " + z.B)) + ") · rajdy dotąd: " + a + " A, " + b + " B" + (tr.Length > 0 ? " (" + SladyTrybu.Krotko(tr) + ")" : "")); return war;
        }
        /// <summary>Po sesji: rajdy przypisane do wariantu, decyzja bez klikania.</summary>
        public void PoSesji(string plikLacza)
        {
            StanAutopilota s = StanAutopilota.Wczytaj(Plik); TestAutopilota t = s.Test; if (t == null || string.IsNullOrEmpty(plikLacza) || t.Sesje.Count == 0 || !string.IsNullOrEmpty(t.Sesje[t.Sesje.Count - 1].Plik)) return; t.Sesje[t.Sesje.Count - 1].Plik = plikLacza; s.Zapisz(Plik); WynikTestu w = Autopilot.Wynik(historia(), t); int cel = w.Cel;
            log("Autopilot: " + t.Nazwa + " – rajdy " + w.Policzone + " z " + cel + (w.Decyzja.Length == 0 ? " · " + w.Stan : "") + (w.NA > 0 && w.NB > 0 ? " · opóźnienie A " + Liczby.Ms(w.OpoznA) + " / B " + Liczby.Ms(w.OpoznB) + " ms" : "")); if (w.Decyzja.Length > 0) Zakoncz(w.Decyzja, w.Powod, w);
        }
        static string F(double? v) { return v.HasValue ? Math.Round(v.Value, 1).ToString(Liczby.IC).Replace('.', ',') : ""; }
        /// <summary>decyzja: zostaw | cofnij | przerwany – wzorzec, historia testów, porządek w stanie.</summary>
        public void Zakoncz(string decyzja, string powod, WynikTestu w)
        {
            StanAutopilota s = StanAutopilota.Wczytaj(Plik); TestAutopilota t = s.Test; if (t == null) return; if (StanAutopilota.UstawWariant(Wzorzec, t.Zmiany, decyzja == "zostaw") == "reczna") powod = "ustawienie zmienione ręcznie – zostaje Twoje"; w = w ?? Autopilot.Wynik(historia(), t);
            string d = decyzja == "zostaw" ? "zostawiony" : decyzja == "cofnij" ? "cofnięty" : "przerwany", st = t.Start.Replace('T', ' '); if (st.Length == 19) st = st.Substring(0, 16);
            Pliki.DopiszCsv(Path.Combine(katalog, "historia_testow.csv"), Kol, new Dictionary<string, string> { { "start", st }, { "koniec", DateTime.Now.ToString("yyyy-MM-dd HH:mm", Liczby.IC) }, { "nazwa", "Autopilot: " + t.Nazwa }, { "zmiany", string.Join(", ", t.Zmiany.Select(z => z.K + "=" + z.A + "→" + z.B)) }, { "decyzja", d }, { "wynik", powod }, { "mecze_a", w.NA.ToString(Liczby.IC) }, { "mecze_b", w.NB.ToString(Liczby.IC) }, { "lim_a", F(w.CelA) }, { "lim_b", F(w.CelB) }, { "lat_a", F(w.OpoznA) }, { "lat_b", F(w.OpoznB) }, { "real_a", F(w.PrawdzA) }, { "real_b", F(w.PrawdzB) }, { "gu95_a", F(w.Karta95A) }, { "gu95_b", F(w.Karta95B) }, { "p50w_a", F(w.WalkaA) }, { "p50w_b", F(w.WalkaB) } });
            s.Test = null; s.Info = t.Nazwa + " – " + d + ": " + powod + (w.Pewnosc.HasValue && decyzja != "przerwany" && !powod.StartsWith("bez wyraźnej") ? " (pewność " + w.Pewnosc + "%)" : ""); s.Zapisz(Plik); log("Autopilot: " + s.Info + " (rajdy: " + w.NA + " A, " + w.NB + " B)");
        }
    }
}
