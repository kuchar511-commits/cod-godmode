// Ocena sesji: podsumowania karty, procesora, łącza i klatek, Doradca, trend i zwalnianie karty. Odpowiednik Statystyki_COD v62.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class KartaSesji { public int? SrC, MaksC, SrW, MaksW, SrMhz, LimitMocy, LimitTemp, Vram95; public int SrObc, PelneProc, N; public double? VramMaks, VramRazem; }
    public sealed class ProcesorSesji { public int SrCalosc, SrRdzen, GoracyProc, SrMhz; public int? SrGra, PracaMhz, LimitProc, LimitDo; }
    public sealed class LaczeSesji { public int Przerwy, Skoki, Pomiary, InternetOk, AntenaOk; public bool TrwaPrzerwa; public double InternetSuma, PrzerwySek, AntenaPrzerwy; public string Siec = ""; public int? PingSr { get { return InternetOk > 0 ? (int)Math.Round(InternetSuma / InternetOk) : (int?)null; } } }
    public sealed class ProgramTla { public string Nazwa; public double Proc; }
    /// <summary>Progi przycięć osobno dla trybu. BR na dużej mapie przycina w walce średnio ok. 25 razy na godzinę na dobrym komputerze, DMZ i multi prawie wcale.</summary>
    public static class Progi
    {
        /// <summary>Przycięcia w walce na godzinę, od których jest uwaga (żółto); od dwa razy większych – alarm (czerwono).</summary>
        public static double Uwaga(string tryb) { return tryb == "wz" ? 45 : 12; }
        /// <summary>Stan wyniku względem progu: w normie, uwaga, a od dwukrotności alarm – ta sama zasada w każdym miejscu programu.</summary>
        public static string Stan(double? naGodz, double prog) { return !naGodz.HasValue ? "off" : naGodz < prog ? "ok" : naGodz < 2 * prog ? "warn" : "crit"; }
        /// <summary>To samo na cały mecz (z doczytywaniem na początku i końcu).</summary>
        public static double UwagaMecz(string tryb) { return tryb == "wz" ? 75 : 25; }
        /// <summary>Sesja z kilkoma trybami: progi ważone czasem walki.</summary>
        public static double Wazony<T>(IEnumerable<T> l, Func<T, string> tryb, Func<T, double> waga, Func<string, double> prog) { double s = 0, w = 0; foreach (T x in l) { double q = waga(x); if (q <= 0) continue; s += q * prog(tryb(x)); w += q; } return w > 0 ? s / w : prog(""); }
    }
    public sealed class OcenaPrzyciec { public double N; public double? NaGodz; /// <summary>Próg uwagi na godzinę; 0 = bez progu trybu.</summary>
        public double Prog; public int Min; public string Gdzie = ""; public bool Uwaga; }

    public sealed class KlatkiSesji
    {
        public int Fps, Low1, Low01, MaksMs, P25, P50, Limit, Okna, ZLacze, ZKarta, ZProcesor; public double Min, P50Godz; public int? NaCelu, Prawdz, FpsGra, Low1Gra, GraMin, P50Gra, P50Mecze, MeczeMin, NMecze, P50Walka, WalkaMin, RodzSilnik, RodzKarta, RodzObraz; public double? Opozn, Opozn99, P50GraGodz, P50MeczeGodz, P50WalkaGodz; public bool OdWejscia, BezFg; public double ProgWalka = Progi.Uwaga(""), ProgMecze = Progi.UwagaMecz(""); public Dictionary<string, int> Przyczyny;
        static int I(double? v) { return (int)Math.Round(v ?? 0); }
        /// <summary>Z pomiaru klatek (sekcja „sesja” pliku klatek) i podziału na mecze; null = za mało klatek.</summary>
        public static KlatkiSesji Z(JObj s, List<Mecz> mecze)
        {
            if (s == null || (s.L("klatki") ?? 0) < 100 || (s.L("sek") ?? 0) <= 0) return null; Func<string, double> L = k => s.L(k) ?? 0; double min = L("sek") / 60.0; bool maP50g = s.Ma("p50g"), gra60 = L("sekG") >= 60;
            KlatkiSesji k1 = new KlatkiSesji { Fps = I(L("fps")), Low1 = I(L("low1")), Low01 = I(L("low01")), MaksMs = I(L("maksMs")), P25 = I(L("p25")), P50 = I(L("p50")), Min = min, P50Godz = Math.Round(L("p50") * 60.0 / Math.Max(1.0, min), 1), Limit = I(L("limit")),
                NaCelu = L("okna") > 0 && L("limit") > 0 ? I(100.0 * I(L("oknaLimit")) / I(L("okna"))) : (int?)null, BezFg = I(L("limit")) == Historia.CelBezFg && L("real") > 0 && L("fps") / L("real") < 1.3, Opozn = L("latN") >= 100 ? Math.Round(L("lat"), 1) : (double?)null, Opozn99 = L("latN") >= 100 ? Math.Round(L("lat99"), 1) : (double?)null, OdWejscia = L("latN") >= 100 && L("latWe") > L("latN") / 2,
                Prawdz = L("realN") >= 100 && L("real") > 0 ? I(L("real")) : (int?)null, P50Gra = maP50g && L("sekG") > 0 ? I(L("p50g")) : (int?)null, P50GraGodz = maP50g && gra60 ? Math.Round(L("p50g") * 3600.0 / L("sekG"), 1) : (double?)null, FpsGra = L("fpsG") > 0 && gra60 ? I(L("fpsG")) : (int?)null, Low1Gra = L("low1G") > 0 && gra60 ? I(L("low1G")) : (int?)null, GraMin = L("sekG") > 0 ? I(L("sekG") / 60.0) : (int?)null,
                RodzSilnik = s.Ma("rp") ? I(L("rp")) : (int?)null, RodzKarta = s.Ma("rk") ? I(L("rk")) : (int?)null, RodzObraz = s.Ma("rw") ? I(L("rw")) : (int?)null };
            if (mecze != null)
            {
                List<Mecz> m = mecze.Where(x => x.JestMeczem && x.NaCelu.HasValue).ToList(); double p = m.Sum(x => x.P50Gra), sek = m.Sum(x => x.SekGra); List<Mecz> w = m.Where(x => x.P50Walka.HasValue && x.SekWalka >= 60).ToList(); k1.P50Mecze = I(p); k1.NMecze = m.Count; k1.ProgMecze = Progi.Wazony(m, x => x.Tryb, x => x.SekGra, Progi.UwagaMecz); k1.ProgWalka = Progi.Wazony(w, x => x.Tryb, x => x.SekWalka.Value, Progi.Uwaga); k1.MeczeMin = I(sek / 60.0); if (sek >= 60) k1.P50MeczeGodz = Math.Round(p * 3600.0 / sek, 1);
                if (w.Count > 0) { double pw = w.Sum(x => x.P50Walka.Value), sw = w.Sum(x => x.SekWalka.Value); k1.P50Walka = I(pw); k1.P50WalkaGodz = Math.Round(pw * 3600.0 / sw, 1); k1.WalkaMin = I(sw / 60.0); }
                if (m.Count > 0) k1.Przyczyny = Podzial.Przyczyny.ToDictionary(k => k, k => m.Sum(x => x.Przyczyny[k]));
            }
            return k1;
        }
        public OcenaPrzyciec Przyciecia()
        {
            if (P50WalkaGodz.HasValue) return new OcenaPrzyciec { N = P50Walka.Value, NaGodz = P50WalkaGodz, Min = WalkaMin.Value, Gdzie = "w walce", Uwaga = P50WalkaGodz >= ProgWalka, Prog = ProgWalka }; if (P50Mecze.HasValue) return new OcenaPrzyciec { N = P50Mecze.Value, NaGodz = P50MeczeGodz, Min = MeczeMin ?? 0, Gdzie = "w meczach", Uwaga = P50MeczeGodz >= ProgMecze, Prog = ProgMecze };
            return new OcenaPrzyciec { N = P50Gra ?? P50, NaGodz = P50GraGodz ?? P50Godz, Min = P50GraGodz.HasValue ? GraMin ?? 0 : I(Min), Gdzie = P50Gra.HasValue ? "w grze" : "", Uwaga = P50GraGodz.HasValue ? P50GraGodz >= 25 : P50Godz >= 6 };
        }
    }

    public sealed class Rada { public string Tekst, Stan; }
    public sealed class TrendKarty { public string Stan, Tekst, Rodzaj = "", Tytul = "", Rada = ""; public int N; public double T, Zwykle, Najlepiej; public double? Limit, LimitZwykle; }
    public sealed class Zwalnianie { public string Tekst, Rada; public int Spadek; public Mecz Mecz; }

    public sealed class Ocena
    {
        static readonly CultureInfo PL = CultureInfo.GetCultureInfo("pl-PL"); readonly Historia h; public bool Starlink, LegionToolkit, Dlss33; public string PominPlik = ""; /// <summary>Tylko do porównania ze skryptami: przy remisie najpierw informacja.</summary>
        public bool RemisInformacja; public Trend TrendTeraz; public string Analiza = "";
        public Ocena(Historia hist) { h = hist; }

        public string StanKlatek(double? naCelu, double limit, double? graMin, bool naZywo)
        {
            if (!naCelu.HasValue || limit < 30 || (naZywo && (!graMin.HasValue || graMin < 5)) || naCelu >= 85) return "ok"; Norma n = h.NormaSesji(limit, PominPlik); if (n == null) return naCelu < 60 ? "warn" : "ok"; if (naCelu >= n.NaCelu - 15) return "ok"; return TrendTeraz != null && TrendTeraz.NaCeluTeraz >= TrendTeraz.NaCelu - 15 ? "ok" : "warn";
        }
        public string StanOpoznienia(double? ms, double limit)
        {
            if (!ms.HasValue) return "ok"; Norma n = h.NormaSesji(limit, PominPlik); if (n != null && n.Opozn.HasValue) return ms <= n.Opozn + 2 ? "ok" : ms <= n.Opozn + 8 ? "warn" : "crit"; return ms <= 26 ? "ok" : ms <= 35 ? "warn" : "crit";
        }
        public bool KartaHamuje(KartaSesji g, KlatkiSesji k) { if (g == null || g.PelneProc < 20) return false; if (k == null || !k.NaCelu.HasValue || k.Limit < 30) return true; return k.NaCelu < 60 || StanKlatek(k.NaCelu, k.Limit, k.GraMin, false) != "ok"; }

        sealed class R { public int W; public string S, T; }
        static readonly Dictionary<string, string> Zbieg = new Dictionary<string, string> { { "tlo", "z programem w tle (skok procesora albo dysku) – nazwy w raporcie przy meczu" }, { "gpu", "z kartą na 95–100% – pomoże DLSS 33% albo niższy limit FPS" }, { "moc", "z limitem mocy karty – pomoże niższy limit FPS albo lżejsze ustawienia" }, { "cpu", "z rdzeniem procesora na 95–100% – zamknij programy w tle" }, { "ping", "ze skokami pingu – to łącze lub serwer, nie komputer" }, { "dpc", "z przerwaniami sterowników (DPC) – sterownik zajmuje rdzeń; sprawdź sterowniki sieci, dźwięku i karty" } };
        const string BezZwiazku = "bez związku z pingiem i obciążeniem – zwykle doczytywanie mapy lub shaderów";
        static string L(double? v) { return v.HasValue ? v.Value.ToString(Liczby.IC).Replace('.', ',') : ""; }

        /// <summary>Jeden lub dwa najważniejsze wnioski z sesji albo „wszystko w normie”.</summary>
        public Rada Doradca(KartaSesji g, ProcesorSesji c, LaczeSesji l, PorownanieBench bench, int roznice, KlatkiSesji k, List<ProgramTla> tlo, Zwalnianie zw, GrupaAwarii awaria)
        {
            List<R> r = new List<R>(); Action<int, string, string> d = (w, s, t) => r.Add(new R { W = w, S = s, T = t }); if (awaria != null) d(97, "warn", AwarieGry.Krotko(awaria) + ".");
            if (l != null)
            {
                int prz = l.Przerwy + (l.TrwaPrzerwa ? 1 : 0); int? ping = l.PingSr;
                if (prz > 0)
                {
                    bool bezSl = Starlink && ((l.Siec.Length > 0 && l.Siec.IndexOf("starlink", StringComparison.OrdinalIgnoreCase) < 0) || (l.Pomiary >= 12 && l.AntenaOk == 0));
                    d(100, "crit", "łącze: " + prz + " " + Liczby.Odmiana(prz, "przerwa", "przerwy", "przerw") + " (" + l.PrzerwySek.ToString("N0", PL) + " s)" + (bezSl ? " w sieci bez Starlinka" + (l.Siec.Length > 0 ? " (" + l.Siec + ")" : "") + " – Wi-Fi albo router tej sieci" : l.AntenaPrzerwy > 0 ? " – antena też nie odpowiadała: kabel, router lub zasilanie anteny" : " po stronie Starlinka (antena odpowiadała)") + ".");
                }
                else if (ping > 45) d(70, "warn", "ping średnio " + ping + " ms – powyżej 45 ms."); else if (l.Skoki >= 3) d(50, "warn", l.Skoki + " skoki pingu powyżej 150 ms.");
            }
            if (zw != null) d(90, "warn", zw.Tekst + " – " + zw.Rada + ".");
            bool bezFg = k != null && k.BezFg; int? cel = k != null ? k.NaCelu : null;
            if (g != null)
            {
                if (g.PelneProc >= 20) { bool ham = KartaHamuje(g, k); d(ham ? 80 : 28, ham ? "warn" : "info", "karta na limicie " + g.PelneProc + "% czasu" + (g.SrC.HasValue ? " (śr. " + g.SrC + " °C, maks. " + g.MaksC + " °C)" : "") + ". " + (Dlss33 ? "DLSS jest już na 33% – zapas tylko w ustawieniach grafiki albo krzywej karty." : "Mniej obciąży ją DLSS 33%.")); }
                else if (bezFg) { if (g.SrObc < 90) d(55, "info", "bez generatora klatek ogranicza procesor i silnik gry: karta średnio " + g.SrObc + "%, prawdziwe klatki " + k.Prawdz + " – lżejsza grafika dałaby niewiele."); }
                else if (g.SrObc < 75 && g.PelneProc < 5 && k != null && k.Limit > 0 && cel < 50) d(55, "info", "procesor ogranicza klatki: karta średnio " + g.SrObc + "%, a gra tylko " + cel + "% meczu przy limicie " + k.Limit + " FPS" + (k.Prawdz.HasValue && k.Prawdz != 0 ? " (prawdziwe klatki " + k.Prawdz + ")" : "") + " – typowe dla pełnego lobby Warzone; grafika nic tu nie zmieni.");
                else if (g.SrObc < 75 && g.PelneProc < 5 && !(cel >= 50)) d(30, "info", "karta ma zapas (średnio " + g.SrObc + "%, na limicie " + g.PelneProc + "% czasu) – można podnieść jakość obrazu.");
            }
            bool naLim = !bezFg && cel >= 50; if (c != null && c.LimitProc >= 10) d(58, "warn", "procesor hamowany przez " + c.LimitProc + "% czasu (Windows: limit wydajności, średnio do " + c.LimitDo + "%) – zapas jest w chłodzeniu, nie w ustawieniach gry.");
            bool cpuOgr = c != null && g != null && c.GoracyProc >= 30 && g.SrObc < 85 && !naLim; if (cpuOgr) d(60, "warn", "procesor ogranicza klatki: rdzeń ≥90% przez " + c.GoracyProc + "% czasu, karta średnio " + g.SrObc + "%.");
            if (bench != null && !bench.Inna && bench.DLow < -2) d(65, "warn", "benchmark: 1% low " + Benchmarki.Proc(bench.DLow) + " względem " + (bench.Poprz ? "poprzedniego przy tym samym renderze" : "wzorca") + ".");
            if (roznice > 0) d(40, "info", "gra zmieniła " + roznice + " " + Liczby.Odmiana(roznice, "ustawienie", "ustawienia", "ustawień") + " – poprawię przy następnym starcie.");
            if (k != null)
            {
                OcenaPrzyciec o = k.Przyciecia();
                if (o.Uwaga)
                {
                    int[] z = { k.ZLacze, k.ZKarta, k.ZProcesor }; int zi = z[1] > z[0] ? (z[2] > z[1] ? 2 : 1) : z[2] > z[0] ? 2 : 0; string opis = k.Okna > 0 && z[zi] >= Math.Max(1, Math.Ceiling(k.Okna * 0.4)) ? "najczęściej razem " + Zbieg[new[] { "ping", "gpu", "cpu" }[zi]] : BezZwiazku;
                    if ((o.Gdzie == "w meczach" || o.Gdzie == "w walce") && k.Przyczyny != null && o.N > 0) { string pk = Zbieg.Keys.OrderByDescending(x => k.Przyczyny.ContainsKey(x) ? k.Przyczyny[x] : 0).First(); opis = (k.Przyczyny.ContainsKey(pk) ? k.Przyczyny[pk] : 0) >= Math.Max(1, Math.Ceiling(o.N * 0.4)) ? "najczęściej razem " + Zbieg[pk] : BezZwiazku; } if (!string.IsNullOrEmpty(Analiza)) opis = Analiza;
                    string gd = o.Gdzie == "w grze" ? "w samej grze" : o.Gdzie.Length > 0 ? o.Gdzie : "w meczu"; if (gd == "w samej grze" && !k.P50GraGodz.HasValue) gd = "w meczu"; double nn = gd == "w samej grze" ? k.P50Gra.Value : gd == "w meczu" ? k.P50 : o.N; double? gh = gd == "w meczu" ? k.P50Godz : o.NaGodz;
                    d(75, "warn", nn.ToString(Liczby.IC) + " " + Liczby.Odmiana((int)nn, "przycięcie", "przycięcia", "przycięć") + " ≥50 ms " + gd + " (" + L(gh) + "/h), " + opis + ".");
                }
                if (k.Limit > 0 && cel.HasValue && !bezFg) { if (cel >= 60 && g != null && g.PelneProc < 10) d(25, "info", "gra przez " + cel + "% meczu stała na limicie " + k.Limit + " FPS, karta ma zapas."); else if (cel < 20 && g != null && g.PelneProc >= 20) d(35, "info", "limit " + k.Limit + " FPS osiągany tylko przez " + cel + "% meczu – nie odciąża karty; zostaje DLSS 33%."); }
            }
            ProgramTla t0 = tlo != null ? tlo.FirstOrDefault() : null; if (t0 != null && (t0.Proc >= 3 || (cpuOgr && t0.Proc >= 1.5))) d(cpuOgr ? 55 : 35, "warn", "w tle najwięcej procesora brał " + t0.Nazwa + " (" + L(t0.Proc) + "% całego CPU) – dodaj go w Ustawieniach COD Godmode (programy zamykane na czas gry).");
            if (r.Count == 0)
            {
                List<string> cz = new List<string>(); if (k != null) cz.Add("klatki " + k.Fps + " fps (1% low " + k.Low1 + ", przycięć ≥50 ms" + (k.P50Walka.HasValue ? " w walce: " + k.P50Walka : k.P50Mecze.HasValue ? " w meczach: " + k.P50Mecze : k.P50Gra.HasValue ? " w grze: " + k.P50Gra : ": " + k.P50) + ")");
                if (g != null) cz.Add("karta " + g.SrObc + "%"); if (c != null) cz.Add("procesor " + c.SrCalosc + "% (rdzeń " + c.SrRdzen + "%)"); if (l != null && l.PingSr.HasValue) cz.Add("ping " + l.PingSr + " ms"); return new Rada { Tekst = "wszystko w normie" + (cz.Count > 0 ? ": " + string.Join(", ", cz) : "") + ".", Stan = "ok" };
            }
            List<R> top = r.OrderByDescending(x => x.W).ThenBy(x => (x.S == "info") == RemisInformacja ? 0 : 1).Take(2).ToList();   // przy równej wadze najpierw rada, z którą można coś zrobić
             return new Rada { Tekst = string.Join(" ", top.Select((x, i) => i == 0 ? x.T : Duza(x.T))), Stan = top[0].S };
        }
        public static string Duza(string s) { return string.IsNullOrEmpty(s) ? s : s.Substring(0, 1).ToUpper() + s.Substring(1); }

        List<Wiersz> Ostatnie10(string kol) { List<Wiersz> w = h.Sesje.Where(s => !string.Equals(s.T("plik_lacza"), PominPlik, StringComparison.OrdinalIgnoreCase) && Liczby.Parse0(s["minuty"]) >= 20 && s.L(kol).HasValue).ToList(); return w.Count > 10 ? w.GetRange(w.Count - 10, 10) : w; }
        static int C(double? v) { return (int)Math.Round(v.Value); }
        public TrendKarty Karta(double? srC, double? limitMocy)
        {
            if (!srC.HasValue) return null; List<Wiersz> hs = Ostatnie10("gpu_sr_c"); if (hs.Count < 5) return null; double zw = Liczby.Mediana(hs.Select(s => s.L("gpu_sr_c"))).Value, naj = hs.Min(s => s.L("gpu_sr_c").Value); double? lZ = Liczby.Mediana(hs.Select(s => s.L("limit_mocy_proc")));
            bool c = srC - zw >= 3, m = limitMocy - lZ >= 5 && limitMocy >= 8;
            return new TrendKarty { Stan = c ? "warn" : m ? "info" : "ok", N = hs.Count, T = srC.Value, Zwykle = zw, Najlepiej = naj, Limit = limitMocy, LimitZwykle = lZ, Rodzaj = c ? "temp" : m ? "moc" : "", Tytul = c ? "Karta cieplejsza niż zwykle" : m ? "Karta częściej na limicie mocy" : "",
                Tekst = "karta " + C(srC) + " °C (zwykle " + C(zw) + ", najlepiej " + C(naj) + ")" + (limitMocy.HasValue && lZ.HasValue ? " · limit mocy " + C(limitMocy) + "% czasu (zwykle " + C(lZ) + "%)" : ""),
                Rada = c ? "sprawdź chłodzenie: kurz w wylotach i radiatorze, wolne wloty pod laptopem, podstawka, temperatura w pokoju" : m ? "temperatura w normie, więc to nie kurz ani chłodzenie – karta częściej dochodziła do limitu mocy w cięższych scenach (np. ciężkie mecze)" : "" };
        }
        public Zwalnianie Zwalnia(IEnumerable<Mecz> mecze, double? srMhz, double? srC, bool wentylatoryMaks)
        {
            Mecz n = null; foreach (Mecz m in mecze) if (m.Zegar1.HasValue && m.Zegar2.HasValue && m.ZegarT >= 85 && m.Zegar1 - m.Zegar2 >= 80 && (n == null || m.Zegar1 - m.Zegar2 > n.Zegar1 - n.Zegar2)) n = m; string t = null; int sp = 0;
            if (n != null) { sp = C(n.Zegar1 - n.Zegar2); t = "w meczu " + new DateTimeOffset(621355968000000000L + (long)n.Od * 10000L, TimeSpan.Zero).ToLocalTime().ToString("HH:mm", Liczby.IC) + " zegar karty spadł z " + C(n.Zegar1) + " do " + C(n.Zegar2) + " MHz przy " + C(n.ZegarT) + " °C"; if (n.ZegarL2 - n.ZegarL1 >= 1) t += ", opóźnienie wzrosło z " + Liczby.Ms(n.ZegarL1) + " do " + Liczby.Ms(n.ZegarL2) + " ms"; }
            else if (srMhz.HasValue && srC >= 84.5) { List<Wiersz> hz = Ostatnie10("gpu_sr_mhz"); if (hz.Count >= 5) { double zw = Liczby.Mediana(hz.Select(s => s.L("gpu_sr_mhz"))).Value; sp = C(zw - srMhz); if (sp >= 80) t = "zegar karty średnio " + C(srMhz) + " MHz, zwykle " + C(zw) + ", przy " + C(srC) + " °C"; } }
            return t == null ? null : new Zwalnianie { Tekst = t, Spadek = sp, Mecz = n, Rada = !wentylatoryMaks && LegionToolkit ? "włącz wentylatory na maksimum na czas gry (Ustawienia → Tryb gry)" : "sprawdź chłodzenie: kurz w wylotach, wolne wloty pod laptopem, podstawka, temperatura w pokoju" };
        }
    }
}
