// Gotowość do gry: dane ze sprawdzenia, uwagi, stan ikony i treść panelu. Bez okien i bez odczytu systemu – tylko decyzje i teksty.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class WierszPanelu { public string T = "", St = "warn", B, Opis, Potw, Akcja, Zrodlo, Ile; public bool Zamykalny; public double? Postep; }
    public sealed class Kafel { public string L = "", V = "", U = "", St = "ok", S = "", Powod = ""; public WierszPanelu Naprawa; public double?[] Wykres; public double? Prog; public bool ProgDol; }   // Prog: linia na wykresie; ProgDol: źle poniżej progu
    public sealed class MeczPaska { public double Lim; public double? Opozn; public string Od = "", Do = "", Naj = ""; public int? Nr; public bool Instancja; }   // Naj: best | worst
    public sealed class SesjaSlupek { public string D = "", Cel = ""; public double? Lim, Walka; public double Prog = Progi.Uwaga(""); public string Tryb = ""; }
    public sealed class ModelPanelu { public string Tytul = "", Podtytul = "", Stan = "off", StanTekst = "", Hero = "", HeroOpis = "", HeroOpisStan, Prawo2Stan, Prawo1 = "", Prawo2 = "", Mecze, Stopka = ""; public List<Kafel> Kafle = new List<Kafel>(); public List<SesjaSlupek> Sesje = new List<SesjaSlupek>(); public List<WierszPanelu> Uwagi = new List<WierszPanelu>(); public List<MeczPaska> Pasek = new List<MeczPaska>(); public string PasekCel = "", Tag; public string[] Tagi; }
    public sealed class WierszPodgladu { public string L = "", V = "", U = "", St = "ok"; public double? P; }
    public sealed class SekcjaPodgladu { public string N = ""; public List<WierszPodgladu> W = new List<WierszPodgladu>(); }
    public sealed class ModelPodgladu { public string Stan = "off", StanTekst = "", Stopka = ""; public List<SekcjaPodgladu> Sekcje = new List<SekcjaPodgladu>(); }

    /// <summary>Wynik jednego sprawdzenia. MaKomputer / MaUstawienia: ta część sprawdzenia się udała.</summary>
    public sealed class Gotowosc
    {
        public DateTime Czas; public bool MaKomputer, MaUstawienia, BrakWzorca; public List<string> Uwagi = new List<string>(), Info = new List<string>(), Roznice = new List<string>(), UwagiUstawien = new List<string>(); public string Aktualizacja = "", Sterownik = "", Producent = "", SterownikOd = "", LegionTryb = "", Gra = "", Windows = "";
        public int EkranHz; public double DyskGB = -1; public bool MaSiec; public double? Ping, Wahania; public int? Utrata; public bool? Kabel; public int Razem, AwarieMecz; public int? Moc; public string AwariaOpis = "", AwariaOst = "";
        public bool Starlink; /// <summary>Starlink waha się naturalnie bardziej niż światłowód.</summary>
        public static double ProgWahan(bool starlink) { return starlink ? 20 : 15; }
        public bool MaOstatnia; public string OstData = "", OstStart = "", OstCel = ""; public double? OstLim, OstOpozn, OstWalka; public double OstProg = Progi.Uwaga(""); public List<SesjaSlupek> Sesje = new List<SesjaSlupek>();
        public bool MaBench, BenchPo; public double BenchDni; public string BenchSkladnik = "", BenchWersja = "";

        static List<string> Teksty(JObj o, string k) { return o.Lista(k).Select(Json.Tekst).Where(x => x.Length > 0).ToList(); }
        public static Gotowosc ZJson(JObj j)
        {
            Gotowosc g = new Gotowosc { Czas = DateTime.ParseExact(j.T("czas"), "s", Liczby.IC), LegionTryb = j.T("legionTryb"), Gra = j.T("gra"), Windows = j.T("windows"), SterownikOd = j.T("sterownikOd"), AwarieMecz = (int)(j.L("awarieMecz") ?? 0), AwariaOpis = j.T("awariaGl"), AwariaOst = j.T("awariaOst"), Moc = j.L("moc").HasValue ? (int)j.L("moc").Value : (int?)null };
            JObj k = j.O("kps"); if (k != null) { g.MaKomputer = true; g.Uwagi = Teksty(k, "uwagi"); g.Info = Teksty(k, "info"); g.Aktualizacja = k.T("aktualizacja"); g.Sterownik = k.T("sterownik"); g.Producent = k.T("producent"); JObj s = k.O("siec"); if (s != null) { g.MaSiec = true; g.Ping = s.L("mediana"); g.Wahania = s.L("wahania"); g.Utrata = s.L("utrata").HasValue ? (int)s.L("utrata").Value : (int?)null; g.Kabel = s["kabel"] is bool ? (bool?)s["kabel"] : null; } }
            JObj n = j.O("kontrola"); if (n != null) { g.MaUstawienia = true; g.Razem = (int)(n.L("razem") ?? 0); g.Roznice = Teksty(n, "roznice"); g.UwagiUstawien = Teksty(n, "uwagi"); g.BrakWzorca = n.B("brakWzorca"); }
            JObj o = j.O("ostatnia"); if (o != null) { g.MaOstatnia = true; g.OstData = o.T("data"); g.OstStart = o.T("start"); g.OstCel = o.T("cel"); g.OstLim = o.L("lim"); g.OstOpozn = o.L("lat"); g.OstWalka = o.L("pw"); }
            foreach (JObj q in j.Lista("sesje").OfType<JObj>()) g.Sesje.Add(new SesjaSlupek { D = q.T("d"), Cel = q.T("cel"), Lim = q.L("lim"), Walka = q.L("pw") });
            JObj b = j.O("bench"); if (b != null) { g.MaBench = true; g.BenchPo = b["po"] != null; g.BenchDni = b.L("dni") ?? 0; JObj z = b.O("zmiana"); if (z != null) { g.BenchSkladnik = z.T("sk"); g.BenchWersja = z.T("w"); } } return g;
        }
    }

    /// <summary>To, co nie pochodzi ze sprawdzenia: ustawienia programu, zasilanie, trwające zadania.</summary>
    public sealed class Otoczenie
    {
        public DateTime Teraz = DateTime.Now; public string Komputer = "", CelGry = "", Platforma = "steam", PlatformaNazwa = "Steam"; public bool Sprawdzam, GraDziala, LegionToolkit, OptLegion = true, PomocnikStary, Zasilacz = true, MaBaterie; public int? Bateria;
        public string ApNazwa, ApStan; public int ApN, ApCel; public double ApF; public Dictionary<string, string> Ukryte = new Dictionary<string, string>();
    }

    public sealed class OcenaGotowosci
    {
        readonly Gotowosc g; readonly Otoczenie o; List<string> wszystkie;
        public OcenaGotowosci(Gotowosc dane, Otoczenie otoczenie) { g = dane; o = otoczenie; }
        static bool M(string s, string w) { return Regex.IsMatch(s ?? "", w, RegexOptions.IgnoreCase); } static string Z(string s, string w, string n) { return Regex.Replace(s ?? "", w, n, RegexOptions.IgnoreCase); } static string I(double? v) { return ((int)Math.Round(v.Value)).ToString(Liczby.IC); }
        static bool Od(string s, string p) { return s.StartsWith(p, StringComparison.OrdinalIgnoreCase); }
        string Producent { get { return g.Producent.Length > 0 ? g.Producent : "NVIDIA"; } }
        string[] CzesciAktualizacji { get { return Regex.Split(g.Aktualizacja, "; (?=zmienione ustawienia grafiki)", RegexOptions.IgnoreCase).Where(x => x.Length > 0).ToArray(); } }

        // ---------- uwagi ----------
        public List<string> Wszystkie
        {
            get
            {
                if (wszystkie != null) return wszystkie; List<string> u = new List<string>(); if (g == null) return wszystkie = u; bool sl = false, mik = false; u.AddRange(g.Uwagi);
                foreach (string c in CzesciAktualizacji) if (!Od(c, "zmienione ustawienia grafiki")) u.Add(Z(c, " – pierwsze uruchomienie.*$", " – przed pierwszym meczem poczekaj ok. 2 min w menu"));
                if (g.MaUstawienia)
                {
                    foreach (string x in g.UwagiUstawien) { if (M(x, "NVIDIA")) u.Add(Z(Z(x, "^UWAGA: ", ""), " - zmienione w sterowniku.*$", " – zmienione w sterowniku NVIDIA")); else if (M(x, "dzwiek - nie widze mikrofonu")) mik = true; else if (M(x, "dzwiek - nie widze")) sl = true; else if (M(x, "dzwiek")) u.Add("nie udało się ustawić domyślnego mikrofonu Windows"); }
                    if (sl) u.Add("słuchawki niepodłączone – dźwięk w grze bez zmian"); else if (mik) u.Add("mikrofon słuchawek niewidoczny – mikrofon w grze bez zmian"); if (g.BrakWzorca) u.Add("brak wzorca ustawień gry – Ustawienia → Ustawienia gry → „Zapisz obecne ustawienia gry jako wzorzec”");
                }
                if (o.PomocnikStary) u.Add("pomocnik systemowy do aktualizacji – Ustawienia → System → Zaktualizuj pomocnika (programy administratora w tle na rdzenie oszczędne)");
                if (g.AwarieMecz >= 2) u.Add("gra wywaliła się w meczu " + g.AwarieMecz + " razy w 7 dni – " + (g.AwariaOpis.Length > 0 ? g.AwariaOpis : "w raporcie stabilność gry na wersję sterownika"));
                if (g.LegionTryb.Length > 0 && g.LegionTryb != "godmode" && !o.OptLegion) u.Add("Legion Toolkit nie jest w trybie własnym – ustaw Tryb własny");
                if (g.MaBench && !g.BenchPo && g.BenchDni <= 14) u.Add("po zmianie (" + (g.BenchSkladnik == "sterownik" ? "sterownik " + Producent + " " + g.BenchWersja : "aktualizacja gry (build " + g.BenchWersja + ")") + ") zrób benchmark w grze przed pierwszym meczem – porównam go z poprzednią wersją"); return wszystkie = u.Distinct().ToList();
            }
        }
        static bool Informacja(string u) { return M(u, "wywaliła się w meczu") && M(u, "(ten sam błąd gry|najpewniej błąd gry)"); }   // błąd gry – nic do naprawienia
        public string Klucz(string u) { return M(u, "wywaliła się w meczu") ? "awaria " + (g != null ? g.AwariaOst : "") : Regex.Replace(u.ToLower(), @"\d+([.,]\d+)*", "#"); }
        bool Ukryta(string u) { string k = Klucz(u), v; if (!o.Ukryte.TryGetValue(k, out v)) return false; if (Od(k, "awaria ")) return true; DateTime t; return DateTime.TryParseExact(v, "s", Liczby.IC, System.Globalization.DateTimeStyles.None, out t) && (o.Teraz - t).TotalHours < (Od(k, "alarm anteny") ? 168 : 24); }
        public List<string> Uwagi { get { return Wszystkie.Where(x => !Informacja(x) && !Ukryta(x)).ToList(); } }
        /// <summary>spoczynek | uwaga | brak (łącza)</summary>
        public string Stan { get { return g == null ? "spoczynek" : g.MaSiec && !g.Ping.HasValue ? "brak" : Uwagi.Count > 0 ? "uwaga" : "spoczynek"; } }
        public string StanPanelu { get { return g == null ? "off" : Stan == "brak" ? "crit" : Stan == "uwaga" ? "warn" : "ok"; } }
        static readonly string[,] Powody = { { "wywaliła się w meczu", "Awarie gry" }, { "przed pierwszym meczem", "Nowa wersja" }, { "^Legion Toolkit", "Tryb Legion" }, { "czeka na restart", "Restart Windows" }, { "Windows Update", "Windows Update" }, { "czeka na aktualizację", "Aktualizacja gry" }, { "^Steam pobiera", "Steam pobiera" }, { "benchmark", "Benchmark" }, { "NVIDIA", "Ustawienie NVIDIA" }, { "słuchawki", "Słuchawki" }, { "brak wzorca", "Brak wzorca" }, { "Wi-Fi", "Wi-Fi" }, { "utrata pakietów|wahania pingu", "Ping niestabilny" }, { "Starlink", "Starlink" }, { "baterii", "Bateria" }, { "dysku", "Mało miejsca" }, { "pamięci RAM", "Mało RAM" }, { "HAGS", "HAGS wyłączony" }, { "tryb gry Windows", "Tryb gry Windows" }, { "Game Bar", "Nagrywanie w tle" }, { "Performance Log", "Pomiar klatek" } };
        public static string Powod(string u) { for (int i = 0; i < Powody.GetLength(0); i++) if (M(u, Powody[i, 0])) return Powody[i, 1]; return "Uwaga"; }
        public string PowodTekst { get { List<string> u = Uwagi; return u.Count == 0 ? "" : Powod(u[0]) + (u.Count > 1 ? " +" + (u.Count - 1) : ""); } }
        string StanTekst { get { return g == null ? "Sprawdzam" : Stan == "brak" ? "Brak łącza" : Stan == "uwaga" ? PowodTekst : "Gotowy"; } }
        string CelOstatniej { get { return g != null && g.OstCel.Length > 0 ? g.OstCel : o.CelGry; } }
        public string Dymek(string nazwa) { if (g == null) return nazwa; string p = g.MaSiec && g.Ping.HasValue ? " · ping " + F(g.Ping) + " ms" : "", s = g.MaOstatnia && g.OstLim.HasValue ? " · " + CelOstatniej + " " + I(g.OstLim) + "%" : ""; string t = nazwa + (Stan == "brak" ? " · brak internetu" : Stan == "uwaga" ? " · " + PowodTekst + p : " · gotowy" + p + s); return t.Length > 63 ? t.Substring(0, 62) + "…" : t; }
        static string F(double? v) { return v.HasValue ? v.Value.ToString(Liczby.IC) : ""; }

        // ---------- naprawy ----------
        static WierszPanelu N(string b, string opis, string akcja) { return new WierszPanelu { B = b, Opis = opis, Akcja = akcja }; } static WierszPanelu Ust(string u) { return N("Ustawienia", "Otwiera właściwą stronę Ustawień Windows", "url:" + u); }
        public static WierszPanelu Naprawa(string u)
        {
            if (M(u, "wywaliła się w meczu")) return N("Raport", "Raport otwarty na stabilności gry (awarie na wersję sterownika i gry)", "stabilnosc"); if (M(u, "^Legion Toolkit")) return N("Tryb własny", "Przełącza Legion Toolkit na Tryb własny", "napraw:legion");
            if (M(u, "czeka na restart|Windows Update")) return N("Windows Update", "Otwiera Windows Update – restart zrobisz tam", "url:ms-settings:windowsupdate"); if (M(u, "czeka na aktualizację|^Steam pobiera")) return N("Steam", "Otwiera pobieranie w Steam", "url:steam://nav/downloads");
            if (M(u, "benchmark")) return N("Graj", "Uruchamia grę w trybie gry – benchmark w ustawieniach grafiki gry", "graj"); if (M(u, "NVIDIA")) return N("Panel NVIDIA", "Otwiera Panel sterowania NVIDIA", "napraw:nvidia"); if (M(u, "utrata pakietów|wahania pingu|Starlink")) return N("Sprawdź ponownie", "Nowe sprawdzenie łącza i gotowości", "sprawdz");
            if (M(u, "HAGS")) return Ust("ms-settings:display-advancedgraphics"); if (M(u, "tryb gry Windows")) return Ust("ms-settings:gaming-gamemode"); if (M(u, "Game Bar")) return Ust("ms-settings:gaming-gamedvr"); if (M(u, "dysku")) return Ust("ms-settings:storagesense"); return null;
        }
        static WierszPanelu Wiersz(string u, string st, bool naprawa) { WierszPanelu w = (naprawa ? Naprawa(u) : null) ?? new WierszPanelu(); w.T = Ocena.Duza(u); w.St = st; w.Zrodlo = u; w.Zamykalny = true; return w; }
        List<WierszPanelu> UwagiZNaprawa()
        {
            List<WierszPanelu> w = Uwagi.Select(u => Wiersz(u, "warn", true)).ToList(); foreach (string x in g.Info.Where(x => Od(x, "Discord w starej wersji"))) w.Add(new WierszPanelu { T = x, St = "info" });
            if (g.MaUstawienia && !g.BrakWzorca && g.Roznice.Count > 0 && !o.GraDziala)
            {
                int n = g.Roznice.Count; w.Add(new WierszPanelu { T = "Ustawienia gry: " + n + " " + Liczby.Odmiana(n, "różnica", "różnice", "różnic") + " z wzorcem – Graj poprawi przy starcie", St = "info", B = "Popraw teraz", Opis = "Przywraca ustawienia gry z wzorca (tylko przy zamkniętej grze)", Akcja = "wzorzec:popraw" });
                w.Add(new WierszPanelu { T = "Zmieniłeś je celowo? Obecne ustawienia gry mogą zostać nowym wzorcem", St = "info", B = "Zapisz jako wzorzec", Potw = "Na pewno?", Opis = "Obecne ustawienia gry (i sterownika NVIDIA) stają się wzorcem – Graj przestanie je cofać. Poprzedni wzorzec trafia do kopii zapasowych.", Akcja = "wzorzec:zapisz" });
            }
            foreach (string c in CzesciAktualizacji.Where(c => Od(c, "zmienione ustawienia grafiki"))) w.Add(new WierszPanelu { T = Ocena.Duza(c), St = "info" });
            foreach (string x in Wszystkie.Where(Informacja)) if (!Ukryta(x)) w.Add(Wiersz(x, "info", true)); foreach (string x in g.Info.Where(x => Od(x, "alarm anteny"))) if (!Ukryta(x)) w.Add(Wiersz(x, "info", false)); return w;
        }

        // ---------- panel ----------
        public ModelPanelu Panel()
        {
            ModelPanelu m = new ModelPanelu { Tytul = "Gotowość do gry", Podtytul = "Call of Duty · " + o.Komputer + (g != null ? " · sprawdzono " + g.Czas.ToString("HH:mm", Liczby.IC) : "") + (o.Sprawdzam ? " · sprawdzam…" : ""), StanTekst = "Sprawdzam", Hero = "…", HeroOpis = "sprawdzanie trwa kilka sekund" }; if (g == null) return m;
            List<string> uw = Uwagi; string st = Stan; m.Stan = StanPanelu; m.StanTekst = StanTekst;
            if (uw.Count > 0) { m.Hero = uw.Count + " " + Liczby.Odmiana(uw.Count, "uwaga", "uwagi", "uwag"); m.HeroOpis = "szczegóły niżej"; m.HeroOpisStan = st == "brak" ? "crit" : "warn"; } else { m.Hero = "Gotowy"; m.HeroOpis = "wszystko sprawdzone"; m.HeroOpisStan = "ok"; }
            if (g.MaOstatnia) { m.Prawo2Stan = g.OstWalka.HasValue ? Progi.Stan(g.OstWalka, g.OstProg) : null; DateTime? d = Czas.Minuta(g.OstData + " " + g.OstStart); m.Prawo1 = "ostatnio " + CelOstatniej + " " + (g.OstLim.HasValue ? I(g.OstLim) + "%" : "—"); m.Prawo2 = (g.OstOpozn.HasValue ? "opóźn. " + Liczby.Ms(g.OstOpozn) + " ms · " : "") + (g.OstWalka.HasValue ? "w walce " + Liczby.Ms(g.OstWalka) + "/h · " : "") + (d.HasValue ? d.Value.ToString(g.OstWalka.HasValue ? "dd.MM" : "dd.MM HH:mm", Liczby.IC) : ""); }
            if (g.Sesje.Count >= 2) m.Sesje = g.Sesje; m.Uwagi = UwagiZNaprawa(); if (o.ApNazwa != null) m.Uwagi.Add(new WierszPanelu { T = "Autopilot: " + o.ApNazwa, Ile = o.ApN + " z " + o.ApCel + " meczów", Postep = o.ApF, St = "info", Opis = string.IsNullOrEmpty(o.ApStan) ? "Szczegóły w głównym oknie" : Ocena.Duza(o.ApStan), Akcja = "autopilot" });

            if (g.MaUstawienia && g.BrakWzorca) K(m, "Ustawienia gry", "—", "", "warn", "brak wzorca"); else if (g.MaUstawienia && g.Razem > 0) { int n = g.Roznice.Count; K(m, "Ustawienia gry", (g.Razem - n) + "/" + g.Razem, "", n > 0 ? "warn" : "ok", n > 0 ? n + " do poprawy – Graj poprawi" : "zgodne z wzorcem"); } else K(m, "Ustawienia gry", "—", "", "off", "brak odczytu");
            bool nowy = M(g.Aktualizacja, "sterownik"), nv = g.UwagiUstawien.Any(x => M(x, "NVIDIA")); DateTime? od = Czas.Minuta(g.SterownikOd); K(m, "Sterownik", g.Sterownik.Length > 0 ? g.Sterownik : "—", "", nowy || nv ? "warn" : "ok", nowy ? "nowy – shadery ok. 2 min" : nv ? "zmienione ustawienie" : Producent + (od.HasValue ? " · od " + od.Value.ToString("dd.MM", Liczby.IC) : ""));
            if (g.MaSiec && g.Ping.HasValue) K(m, "Ping", F(g.Ping), "ms", g.Utrata >= 3 || g.Wahania >= Gotowosc.ProgWahan(g.Starlink) || g.Kabel == false ? "warn" : "ok", string.Join(" · ", new[] { g.Kabel == false ? "Wi-Fi" : g.Kabel == true ? "kabel" : null, g.Wahania.HasValue ? "wahania " + F(g.Wahania) + " ms" : null, g.Utrata.HasValue ? "utrata " + g.Utrata + "/10" : null }.Where(x => x != null))); else K(m, "Ping", "—", "", "crit", "brak internetu");
            bool res = g.Uwagi.Any(x => Od(x, "Windows czeka na restart")), upd = g.Uwagi.Any(x => Od(x, "Windows Update instaluje")); K(m, "Windows", res ? "Restart" : upd ? "W tle" : "OK", "", res || upd ? "warn" : "ok", res ? "po aktualizacji" : upd ? "Windows Update instaluje" : g.Windows.Length > 0 ? "kompilacja\n" + g.Windows : "");
            bool gu = g.Uwagi.Any(x => Od(x, "gra czeka na aktualizację")); K(m, "Gra", gu ? "Czeka" : "OK", "", gu ? "warn" : "ok", gu ? "aktualizacja w Steam" : o.Platforma != "steam" ? Ocena.Duza(o.PlatformaNazwa) + (g.Gra.Length > 0 ? " · " + g.Gra : "") : g.Gra.Length > 0 ? "aktualna · build " + g.Gra : "Steam");
            if (!o.LegionToolkit && g.LegionTryb.Length == 0) K(m, "Zasilanie", o.Zasilacz ? "Zasilacz" : o.Bateria + "%", "", o.Zasilacz ? "ok" : "warn", (o.Zasilacz ? (o.MaBaterie ? "bateria " + o.Bateria + "%" : "komputer stacjonarny") : "bateria – podłącz zasilacz") + (g.Moc > 0 ? " · limit karty " + g.Moc + " W" : ""));
            else K(m, "Legion", g.Moc > 0 ? g.Moc.ToString() : "—", g.Moc > 0 ? "W" : "", g.LegionTryb.Length == 0 ? "off" : g.LegionTryb != "godmode" && !o.OptLegion ? "warn" : "ok", g.LegionTryb == "godmode" ? "tryb własny" : g.LegionTryb == "performance" ? "tryb wydajność" : g.LegionTryb == "balance" ? "tryb zrównoważony" : g.LegionTryb == "quiet" ? "tryb cichy" : g.LegionTryb.Length == 0 ? "brak odczytu" : g.LegionTryb);
            Dictionary<string, string> wz = new Dictionary<string, string> { { "Ustawienia gry", "wzorc" }, { "Sterownik", "sterownik|NVIDIA|benchmark" }, { "Ping", "Wi-Fi|ping|kabel|sieć|łącz|internet" }, { "Windows", "Windows" }, { "Gra", "^gra |^Steam|aktualizacj" }, { "Legion", "Legion" }, { "Zasilanie", "zasila|bateri" } };
            foreach (Kafel k in m.Kafle) if (k.St == "warn" || k.St == "crit") k.Naprawa = m.Uwagi.FirstOrDefault(x => x.Akcja != null && x.Potw == null && M(x.T, wz[k.L])); return m;
        }
        static void K(ModelPanelu m, string l, string v, string u, string st, string s) { m.Kafle.Add(new Kafel { L = l, V = v, U = u, St = st, S = s }); }

        // ---------- podgląd po najechaniu na ikonę ----------
        static WierszPodgladu P(string l, string v, string u, string st, double? p) { return new WierszPodgladu { L = l, V = v, U = u, St = st, P = p }; }
        static WierszPodgladu Pam(string l, double[] v, bool uwaga) { return P(l, v[0].ToString("0.0", Liczby.IC).Replace('.', ',') + " / " + v[1].ToString("0", Liczby.IC), "GB", uwaga && v[0] / v[1] >= 0.95 ? "warn" : "ok", v[0] / v[1]); }
        /// <summary>karta: [°C, W, MHz, %]; pamiec i ram: [zajęte, całość]; ping: -1 czekam, -2 brak.</summary>
        public ModelPodgladu Podglad(double[] karta, double[] pamiec, double procesor, double[] ram, int ping, JObj sekcje)
        {
            ModelPodgladu m = new ModelPodgladu { Stan = StanPanelu, StanTekst = StanTekst, Stopka = "Klik: gotowość do gry · prawy przycisk: menu" }; List<WierszPodgladu> w = new List<WierszPodgladu>();
            if (karta != null) { if (karta[3] >= 0) w.Add(P("Obciążenie", I(karta[3]), "%", "ok", karta[3] / 100)); if (karta[0] >= 0) w.Add(P("Temperatura", I(karta[0]), "°C", karta[0] >= 87 ? "warn" : "ok", karta[0] / 100)); if (karta[1] >= 0) w.Add(P("Moc", I(karta[1]), "W", "ok", karta[1] / 175)); if (karta[2] >= 0) w.Add(P("Zegar", I(karta[2]), "MHz", "ok", null)); }
            if (pamiec != null && pamiec[1] > 0) w.Add(Pam("Pamięć", pamiec, true)); if (w.Count > 0 && Wl(sekcje, "gpu")) m.Sekcje.Add(new SekcjaPodgladu { N = "Karta graficzna", W = w });
            w = new List<WierszPodgladu> { procesor >= 0 ? P("Obciążenie", I(procesor), "%", "ok", procesor / 100) : P("Obciążenie", "…", "", "off", null) }; if (ram != null && ram[1] > 0) w.Add(Pam("Pamięć RAM", ram, false)); if (Wl(sekcje, "cpu")) m.Sekcje.Add(new SekcjaPodgladu { N = "Procesor", W = w });
            if (Wl(sekcje, "siec")) m.Sekcje.Add(new SekcjaPodgladu { N = "Sieć", W = { P("Ping", ping >= 0 ? ping.ToString() : ping == -2 ? "brak" : "…", ping >= 0 ? "ms" : "", ping == -2 ? "crit" : ping > 100 ? "warn" : ping >= 0 ? "ok" : "off", null) } });
            w = new List<WierszPodgladu>(); if (g != null && g.LegionTryb.Length > 0) w.Add(P("Legion", g.LegionTryb == "godmode" ? "tryb własny" : g.LegionTryb == "performance" ? "wydajność" : g.LegionTryb == "balance" ? "zrównoważony" : g.LegionTryb == "quiet" ? "cichy" : g.LegionTryb, g.Moc > 0 ? "· " + g.Moc + " W" : "", g.LegionTryb != "godmode" ? "warn" : "ok", null));
            w.Add(P("Zasilanie", o.Zasilacz ? "zasilacz" : "bateria " + o.Bateria + "%", "", o.Zasilacz ? "ok" : "warn", null)); if (g != null && g.Sterownik.Length > 0) w.Add(P("Sterownik", g.Sterownik, Producent, "ok", null));
            if (g != null && g.MaOstatnia && g.OstLim.HasValue) { w.Add(P("Ostatnia sesja", I(g.OstLim) + "%", "na " + CelOstatniej, "ok", g.OstLim / 100)); if (g.OstOpozn.HasValue) w.Add(P("Opóźnienie PC", Liczby.Ms(g.OstOpozn), "ms", "ok", null)); if (g.OstWalka.HasValue) w.Add(P("Przycięcia w walce", Liczby.Ms(g.OstWalka), "/h", Progi.Stan(g.OstWalka, g.OstProg), null)); }
            if (Wl(sekcje, "system")) m.Sekcje.Add(new SekcjaPodgladu { N = "System", W = w }); return m;
        }
        static bool Wl(JObj s, string k) { return s == null || !s.Ma(k) || s.B(k); }
    }
}
