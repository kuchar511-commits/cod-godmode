// Jedna sesja gry od strony programu: Autopilot i wzorzec przed startem, punkty kontrolne i benchmarki w trakcie, podsumowanie po grze, dane dla paneli.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Steadyframe.Core;

namespace Steadyframe
{
    public sealed class SesjaGry
    {
        readonly Sciezki sc; readonly Action<string> log; readonly UstawieniaPoSesji po; readonly TrybyGry tryby; readonly int progPing, progTemp; readonly Func<Historia> historia; int nr, gorace; DateTime punkt = DateTime.Now, meczeO = DateTime.MinValue; List<Mecz> mecze = new List<Mecz>(); Historia hist; Ocena ocena; WynikKontroli kontrola;
        /// <summary>Trwający pomiar; null przed startem gry.</summary>
        public Func<PomiarSesji> Zrodlo = () => null; public Func<bool> Wentylatory = () => false; PomiarSesji pomiar { get { return Zrodlo(); } }
        public Podsumowanie Wynik { get; private set; } public Action<NowyBench> Benchmark = b => { }; public List<Powiadomienie> Powiadomienia = new List<Powiadomienie>();

        public SesjaGry(Sciezki s, Action<string> dziennik, UstawieniaTrybuGry t, Ustawienia u, Platforma pl, Func<Historia> h)
        {
            sc = s; log = dziennik; historia = h; tryby = new TrybyGry(u.TrybGry); progPing = u.Liczba("progPing"); progTemp = u.Liczba("progTemp"); string dom = Path.GetDirectoryName(s.Katalog) ?? s.Katalog;
            po = new UstawieniaPoSesji { Katalog = s.Katalog, FolderGry = s.Gra, Lokalne = s.Lokalne, Benchmarki = Path.Combine(dom, "07_Call_of_Duty_MW4", "benchmarki"), Ustawienia = u, Platforma = pl, Starlink = t.Starlink, LegionToolkit = File.Exists(Sprawdzenie.LegionExe), Tryby = tryby, Historia = h, Log = dziennik };
        }
        public static void Dzwiek() { string w = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), @"Media\Windows Notify System Generic.wav"); if (File.Exists(w)) using (System.Media.SoundPlayer p = new System.Media.SoundPlayer(w)) p.PlaySync(); }

        /// <summary>Gra zamknięta: zaległe benchmarki, wariant Autopilota do wzorca, potem wzorzec do gry.</summary>
        public void PrzedGra(Func<bool> graDziala)
        {
            try { PoSesji.Benchmarki(po); } catch (IOException e) { log("Benchmark: " + e.Message); } try { new SterAutopilota(sc.Katalog, historia, log).PrzedGra(); } catch (Exception e) { log("Autopilot: " + e.Message); } kontrola = new Wzorzec(sc.Katalog, sc.Gra, graDziala).Kontrola(true); foreach (string x in kontrola.Wpisy) log("Kontrola: " + x);
        }
        public ModelPanelu Start(Ustawienia u, Platforma pl, string komputer, TrybGry t)
        {
            Gotowosc g = Sprawdzenie.Wykonaj(sc.Katalog, sc.Gra, u, pl, () => t.GraDziala, log); foreach (string x in g.Uwagi) log("Przed startem: " + x); foreach (string x in g.Info) log("Przed startem (informacja): " + x); log("Przed startem: sterownik " + g.Producent + " " + (g.Sterownik.Length > 0 ? g.Sterownik : "?") + (g.Ping.HasValue ? ", ping " + g.Ping + " ms" : "") + (g.LegionTryb.Length > 0 ? ", Legion " + g.LegionTryb : ""));
            new Wersje(sc.Katalog, log).Aktualizuj(Wersje.Teraz(sc.Katalog, sc.Gra, pl), DateTime.Now, Platforma.SteamKatalog()); JObj j = new JObj(); j["sterownik"] = g.Sterownik; j["gra"] = g.Gra; j["zapisano"] = DateTime.Now.ToString("s", Liczby.IC); Pliki.ZapiszBezpiecznie(Path.Combine(sc.Katalog, "Graj_COD.wersje.json"), Json.Zapisz(j), false);
            bool b; int? p; bool zas = Komputer.Zasilacz(out b, out p); string wz = Path.Combine(sc.Katalog, "COD_wzorzec.json"); return PaneleGry.Start(new DaneStartu { Kontrola = kontrola, G = g, Gra = PlikGry.Wczytaj(Path.Combine(sc.Gra, "s.1.0.cod26.txt")), Stan = t.Przygotowanie.Stan, Platforma = pl, LegionToolkit = po.LegionToolkit, Zasilacz = zas, MaBaterie = b, Bateria = p, Komputer = komputer, GraWzorca = File.Exists(wz) ? Autopilot.WartoscWzorca(File.ReadAllText(wz), "DLSSFrameGeneration@0") ?? "" : "", Autopilot = StanAutopilota.Wczytaj(sc.Autopilot).Wgrane.Select(z => z.K).ToList() });
        }
        /// <summary>Co 5 s na wątku trybu gry.</summary>
        public void Takt(List<Procesy.P> gra)
        {
            tryby.Zauwaz(gra.Select(x => x.Nazwa)); PomiarSesji p = pomiar; if (p == null) return; ProbkaKarty k = p.OstKarta; gorace = k != null && k.T >= progTemp ? gorace + 1 : 0;   // uwaga dopiero po 3 odczytach z rzędu
            if (++nr % 3 == 0) foreach (NowyBench b in PoSesji.Benchmarki(po)) { po.NoweBenchmarki.Add(b); Benchmark(b); }
            if ((DateTime.Now - punkt).TotalMinutes < 5) return; punkt = DateTime.Now; ZapisSesji.Punkt(sc.Katalog, PoSesji.Zbierz(p, DateTime.Now, "przerwana", po, new Podsumowanie()));
        }
        public void PoGrze(WynikSesji w) { if (w.Pomiar == null) return; po.WentylatoryMaks = Wentylatory(); Wynik = PoSesji.Wykonaj(w, po); Powiadom(Wynik.Powiadomienia); }
        public void NaKoniec(WynikSesji w) { Powiadom(PoSesji.NaKoniec(w, Wynik, po)); }
        void Powiadom(List<Powiadomienie> l) { foreach (Powiadomienie x in l) { lock (Powiadomienia) Powiadomienia.Add(x); } }

        // ---------- na żywo ----------
        /// <summary>Dane panelu na żywo; podział na mecze liczony najwyżej co 3 minuty.</summary>
        public DanePaneluGry NaZywo(TrybGry t)
        {
            PomiarSesji p = t.Wynik.Pomiar; if (hist != null) hist.TrybTeraz = p.TrybTeraz.Length > 0 ? p.TrybTeraz : null; if (hist == null) { hist = historia(); ocena = new Ocena(hist) { PominPlik = Path.GetFileName(p.Plik), Starlink = po.Starlink, LegionToolkit = po.LegionToolkit, Dlss33 = hist.Gra.Wartosc("DLSSPerfModeMP@0") == "Ultra Performance" }; } if ((DateTime.Now - meczeO).TotalMinutes >= 3) { meczeO = DateTime.Now; mecze = p.Mecze(); hist.OznaczInstancje(mecze, Path.GetFileName(p.Plik)); }
            Podsumowanie s = new Podsumowanie { Start = p.Start, Koniec = DateTime.Now, Plik = Path.GetFileName(p.Plik), Gra = tryby.DoPanelu, Lacze = p.Lacze, Karta = p.Karta(), Procesor = p.Procesor(), Klatki = p.Klatki(mecze), Mecze = mecze, Punkty = p.Punkty(), TloBezSystemu = p.Tlo != null ? p.Tlo.Najwiecej(3, true) : new List<ProgramTla>(), Historia = hist, Ocena = ocena, Bench = po.NoweBenchmarki.LastOrDefault() }; StanTrybuGry st = t.Przygotowanie.Stan;
            return new DanePaneluGry { S = s, KartaTeraz = p.OstKarta, ProcesorTeraz = p.OstProcesor, KlatkiTeraz = p.OstKlatki, StartSesji = t.Wynik.Start, GraDziala = true, Wstrzymana = st != null && (st.OneDrive || st.ICloud || st.Telefon), Wentylatory = st != null && st.Wentylatory, LegionToolkit = po.LegionToolkit, Goraco = gorace >= 3, ProgTemp = progTemp, Wykres = DanePaneluGry.ZPunktow(s.Punkty) };
        }
        public string StanIkony { get { PomiarSesji p = pomiar; if (p == null || p.Lacze.S.Pomiary == 0) return "ok"; return p.Lacze.S.TrwaPrzerwa || !p.Lacze.OstInternet.HasValue ? "crit" : p.Lacze.OstInternet > progPing || gorace >= 3 ? "warn" : "ok"; } }
        public string Dymek(TrybGry t) { PomiarSesji p = pomiar; TimeSpan d = DateTime.Now - t.Wynik.Start; return (int)d.TotalHours + ":" + d.Minutes.ToString("00") + (p != null && p.Lacze.S.Pomiary > 0 ? " · ping " + (p.Lacze.OstInternet.HasValue ? p.Lacze.OstInternet + " ms" : "BRAK") : ""); }
    }
}
