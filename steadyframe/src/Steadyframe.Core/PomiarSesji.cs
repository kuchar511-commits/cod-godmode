// Pomiar w trakcie gry: co 5 s łącze, karta, procesor, klatki i programy w tle → plik łącza + podsumowania sesji.
// Wszystko w osobnym wątku o najniższym priorytecie; procesu gry nikt nie otwiera.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net.NetworkInformation;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace Steadyframe.Core
{
    /// <summary>Łącze w sesji: pingi anteny i internetu, przerwy, skoki. Komunikaty do dziennika zwraca Dodaj.</summary>
    public sealed class LicznikLacza
    {
        public readonly LaczeSesji S = new LaczeSesji(); public int AntenaSuma, AntenaMaks, InternetMaks; public int? OstInternet, OstAntena; DateTime? przerwaOd, ostatnio; bool przerwaLokalna; readonly bool maStarlink;
        public LicznikLacza(string siec, bool starlink) { S.Siec = siec ?? ""; maStarlink = starlink; }
        public bool BezStarlinka { get { return maStarlink && ((S.Siec.Length > 0 && S.Siec.IndexOf("starlink", StringComparison.OrdinalIgnoreCase) < 0) || (S.Pomiary >= 12 && S.AntenaOk == 0)); } }
        public double SrInternet { get { return S.InternetOk > 0 ? S.InternetSuma / S.InternetOk : 30; } }
        static string N0(double v) { return v.ToString("N0", Pl); } static readonly System.Globalization.CultureInfo Pl = System.Globalization.CultureInfo.GetCultureInfo("pl-PL");
        public List<string> Dodaj(DateTime t, int? antena, int? internet)
        {
            List<string> l = new List<string>(); if (ostatnio.HasValue && (t - ostatnio.Value).TotalSeconds > 40) l.Add("Wykryto przerwę w pracy systemu (uśpienie/wstrzymanie) – " + N0((t - ostatnio.Value).TotalSeconds) + " s; gra mogła stracić połączenie"); ostatnio = t; S.Pomiary++; OstAntena = antena; OstInternet = internet;
            if (antena.HasValue) { S.AntenaOk++; AntenaSuma += antena.Value; AntenaMaks = Math.Max(AntenaMaks, antena.Value); } if (internet.HasValue) { S.InternetOk++; S.InternetSuma += internet.Value; InternetMaks = Math.Max(InternetMaks, internet.Value); if (internet > 150) S.Skoki++; }
            if (!internet.HasValue)
            {
                if (przerwaOd.HasValue) return l; przerwaOd = t; S.TrwaPrzerwa = true; przerwaLokalna = !antena.HasValue;
                l.Add("Łącze: PRZERWA – brak internetu" + (BezStarlinka ? " (sieć bez Starlinka: " + S.Siec + " – Wi-Fi albo router tej sieci)" : !antena.HasValue ? " (antena Starlink też nie odpowiada → problem lokalny: kabel / router / hub / zasilanie anteny)" : " (antena odpowiada → przerwa po stronie Starlinka: satelity / przeszkody / sieć Starlink)"));
            }
            else if (przerwaOd.HasValue) l.Add("Łącze: przywrócone po " + N0(KoniecPrzerwy(t)) + " s");
            else if (internet > 150) l.Add("Łącze: skok opóźnienia – internet " + internet + " ms (antena " + (antena.HasValue ? antena + " ms" : "brak") + ")");
            return l;
        }
        double KoniecPrzerwy(DateTime t) { double d = (t - przerwaOd.Value).TotalSeconds; S.Przerwy++; S.PrzerwySek += d; if (przerwaLokalna) S.AntenaPrzerwy++; przerwaOd = null; S.TrwaPrzerwa = false; return d; }
        /// <summary>Zamyka trwającą przerwę i zwraca wiersz podsumowania do dziennika (null = brak pomiarów).</summary>
        public string Podsumowanie(DateTime t, string plik)
        {
            if (S.Pomiary == 0) return null; if (przerwaOd.HasValue) KoniecPrzerwy(t); Func<double, int, int> sr = (a, n) => n > 0 ? (int)Math.Round(a / n) : 0;
            return "Łącze w sesji: pomiarów " + S.Pomiary + ", antena śr. " + sr(AntenaSuma, S.AntenaOk) + " ms (maks. " + AntenaMaks + "), internet śr. " + sr(S.InternetSuma, S.InternetOk) + " ms (maks. " + InternetMaks + "), brak internetu w " + Math.Round(100.0 * (S.Pomiary - S.InternetOk) / S.Pomiary, 1).ToString(Pl) + "% pomiarów, przerwy: " + S.Przerwy + " (łącznie " + N0(S.PrzerwySek) + " s, " + (BezStarlinka ? "sieć bez Starlinka: " + S.Siec : "w tym lokalnych – antena niedostępna: " + S.AntenaPrzerwy) + "), skoki >150 ms: " + S.Skoki + "; plik: " + (plik ?? "-");
        }
    }

    /// <summary>Z czym w tej samej chwili zbiegły się przycięcia w meczu.</summary>
    public sealed class ZbiegPrzyciec
    {
        public int Okna, ZLacze, ZKarta, ZProcesor; readonly bool bezG; readonly int menu; public ZbiegPrzyciec(bool bezGeneratora, int limitMenu) { bezG = bezGeneratora; menu = limitMenu; }
        public void Dodaj(OknoKlatek o, bool wGrze, int? internet, double srInternet, ProbkaKarty k, ProbkaProcesora c)
        { if (o == null || o.P50 < 1 || (bezG ? !wGrze : menu > 0 && o.Fps <= menu + 5)) return; Okna++; if (!internet.HasValue || internet > Math.Max(100, 2 * srInternet)) ZLacze++; if (k != null && k.U >= 95) ZKarta++; if (c != null && c.Maks >= 95) ZProcesor++; }
    }

    /// <summary>Czy to mecz: karta co najmniej 60%, a bez generatora klatek – obciążenie procesora przez grę (menu ma wtedy tyle samo klatek).</summary>
    public sealed class RozpoznanieGry
    {
        readonly bool bezGeneratora; readonly int watki; readonly List<double> g = new List<double>(); public RozpoznanieGry(bool bezG, int liczbaWatkow) { bezGeneratora = bezG; watki = Math.Max(1, liczbaWatkow); }
        public bool WGrze(ProbkaKarty k, double? procesorGry)
        {
            if (k == null) return true; if (!bezGeneratora) return k.U >= 60; if (k.U < 40) return false; if (!procesorGry.HasValue) return true;
            g.Add(procesorGry.Value); double p = 17.4 * 24.0 / watki; if (g.Count >= 60) { double[] s = g.ToArray(); Array.Sort(s); p = Math.Max(p, 0.75 * s[(int)Math.Floor(0.75 * (s.Length - 1))]); } return procesorGry.Value >= p;
        }
    }

    /// <summary>Skan startowy gry (antycheat): proces System zajmuje rdzeń przez pierwsze minuty. „gotowe” raz, gdy się skończy.</summary>
    public sealed class SkanStartowy
    {
        double wys, nis; bool wykryty; string wynik; DateTime? od, poczatek, ostatnio; long cpu; public double Minuty;
        public string Krok(double proc, double dt, DateTime t)
        {
            if (wynik != null) return ""; if (!poczatek.HasValue) poczatek = t; if (proc >= 60) { if (!od.HasValue) od = t; wys += dt; nis = 0; if (wys >= 30) wykryty = true; } else if (wykryty && proc < 35) { nis += dt; if (nis >= 10) { Minuty = (t - od.Value).TotalMinutes; return wynik = "gotowe"; } } else nis = 0;
            return !wykryty && (t - poczatek.Value).TotalMinutes >= 10 ? wynik = "brak" : "";
        }
        /// <summary>Kolejny odczyt czasu procesu System (100 ns).</summary>
        public string Odczyt(long czasCpu, DateTime t) { string w = ""; if (ostatnio.HasValue) { double dt = (t - ostatnio.Value).TotalSeconds; if (dt > 0.5) w = Krok((czasCpu - cpu) / 1e7 / dt * 100.0, dt, t); } cpu = czasCpu; ostatnio = t; return w; }
        public bool Koniec { get { return wynik != null; } }
    }

    public sealed class PunktSesji { public DateTime T; public double? Ping, KartaC, KartaProc, KartaW, Rdzen, Fps, Opozn, Prawdz; }
    public sealed class UstawieniaPomiaru { public string Katalog, Gra, Instalacja = ""; public Historia Historia; public bool Starlink; public string[] Procesy = new string[0]; public Action<string> Log = t => { }; public Action<string> Skan = w => { }; }

    public sealed class PomiarSesji : IDisposable
    {
        public const string Naglowek = "czas;antena_ms;internet_ms;gpu_c;gpu_w;gpu_mhz;gpu_proc;gpu_limit;cpu_proc;cpu_rdzen_maks;cpu_p_mhz;cpu_gra_proc;fps;fps_low1;przyc50;opozn_ms;prawdz_fps;tlo;przyc_rodzaj;dpc";
        static readonly UTF8Encoding U8 = new UTF8Encoding(false); readonly UstawieniaPomiaru u; readonly Thread watek; readonly ManualResetEvent stop = new ManualResetEvent(false); readonly object blok = new object(); readonly List<PunktSesji> punkty = new List<PunktSesji>(); readonly DateTime start = DateTime.Now; bool zamkniete;
        readonly LicznikKarty lKarty = new LicznikKarty(); readonly LicznikProcesora lProcesora = new LicznikProcesora(); LicznikLacza lLacza; PomiarKlatek klatki; volatile OdczytProcesora procesor; volatile TloProcesow tlo; readonly SkanStartowy skan = new SkanStartowy(); readonly int limitMenu; readonly bool bezG; readonly ZbiegPrzyciec zbieg; string bladKlatek = "";
        public string Plik { get; private set; } public DateTime Start { get { return start; } } public bool WGrze { get; private set; }
        public OknoKlatek OstKlatki { get; private set; } public ProbkaKarty OstKarta { get; private set; } public ProbkaProcesora OstProcesor { get; private set; }

        public PomiarSesji(UstawieniaPomiaru up)
        {
            u = up; PlikGry g = PlikGry.Wczytaj(Path.Combine(u.Gra, "s.1.0.cod26.txt")); bezG = !g.GeneratorWl && g.Tekst.Length > 0; int cel = (int)u.Historia.Cel; int lm; Match m = Regex.Match(g.Tekst, @"(?m)^MaxFpsInMenu@0;[^=]*= (\d+)"); limitMenu = m.Success && int.TryParse(m.Groups[1].Value, out lm) ? lm : 0; zbieg = new ZbiegPrzyciec(bezG, limitMenu);
            string kat = Path.Combine(u.Katalog, "logi_lacza"); Directory.CreateDirectory(kat); Plik = Path.Combine(kat, "lacze_" + start.ToString("yyyyMMdd_HHmm", Liczby.IC) + ".csv"); File.WriteAllText(Plik, Naglowek + "\r\n", U8);
            TrybCelu t = !bezG ? TrybCelu.Generator : cel == Historia.CelBezFg && g.Limit != Historia.CelBezFg ? TrybCelu.CelBezGeneratora : TrybCelu.BezGeneratora; string pm = PomiarKlatek.Znajdz(u.Katalog);
            if (pm == null) bladKlatek = "brak programu PresentMon"; else if (!Komputer.MaPrawaKlatek()) bladKlatek = "brak_uprawnien"; else { bool nv = File.Exists(Path.Combine(Environment.SystemDirectory, "nvml.dll")); klatki = new PomiarKlatek(pm, new LicznikKlatek(cel, bezG ? 0 : limitMenu, t, !nv), !nv, u.Procesy); u.Log("Klatki: pomiar uruchomiony (" + Path.GetFileName(pm) + (cel > 0 ? ", cel " + cel + " FPS" : "") + (nv ? "" : ", opóźnienie od myszy / klawiatury do obrazu") + ")"); }
            if (bladKlatek.Length > 0) u.Log("Klatki: pomiar pominięty – " + (bladKlatek == "brak_uprawnien" ? "konto poza grupą Performance Log Users (instrukcja: README)" : bladKlatek));
            lLacza = new LicznikLacza(Siec(), u.Starlink); watek = new Thread(Petla) { IsBackground = true, Priority = ThreadPriority.Lowest, Name = "Pomiar sesji" }; watek.Start(); slWatek = new Thread(Antena_) { IsBackground = true, Priority = ThreadPriority.Lowest, Name = "Starlink" }; slWatek.Start();
        }
        static string Siec()   // nazwa sieci z internetem – jak w Ustawieniach Windows
        {
            try { object m = Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("DCB00C01-570F-4A9B-8D69-199FDBA5723B"))); System.Collections.IEnumerable l = (System.Collections.IEnumerable)m.GetType().InvokeMember("GetNetworks", System.Reflection.BindingFlags.InvokeMethod, null, m, new object[] { 1 }); foreach (object n in l) { if (!(bool)n.GetType().InvokeMember("IsConnectedToInternet", System.Reflection.BindingFlags.GetProperty, null, n, null)) continue; return (string)n.GetType().InvokeMember("GetName", System.Reflection.BindingFlags.InvokeMethod, null, n, null); } }
            catch (System.Runtime.InteropServices.COMException) { } catch (System.Reflection.TargetInvocationException) { } return "";
        }
        // ---------- antena Starlink: osobny wątek, bo odczyt potrafi trwać kilka sekund ----------
        StarlinkSesji sl; Thread slWatek; string Grpc { get { return Narzedzia.Plik(u.Katalog, @"Starlink\grpcurl.exe"); } }
        void Antena_()
        {
            if (!File.Exists(Grpc) || stop.WaitOne(1000)) return; if (!Antena.Odpowiada()) { if (u.Starlink && lLacza.S.Siec.Length > 0 && lLacza.S.Siec.IndexOf("starlink", StringComparison.OrdinalIgnoreCase) < 0) u.Log("Starlink: sieć bez Starlinka (" + lLacza.S.Siec + ") – odczyt anteny pominięty"); return; }
            sl = new StarlinkSesji(start, StarlinkSesji.PlikObok(Plik)); u.Log("Starlink: odczyt anteny włączony (utrata pakietów, przerwy łącza satelitarnego, przeszkody)"); do CzytajAntene(); while (!stop.WaitOne(300000));
        }
        // ---------- tryb gry (Warzone, DMZ, multi) po plikach, które gra wczytuje ----------
        ZapisChwil chwile; volatile SladyTrybu slady; public string TrybTeraz { get { SladyTrybu s = slady; return s != null ? s.Teraz : ""; } }
        void Tryby(int nr)
        {
            if (nr == 0) { try { string f = SladyTrybu.Folder(u.Instalacja); if (f != null) { slady = new SladyTrybu(f, Plik, start); if (klatki != null) chwile = new ZapisChwil(Plik, f, klatki.Licznik.Chwile, () => WGrze, u.Log); } } catch (Exception e) { u.Log("Tryb gry: nie rozpoznam – " + e.Message); } return; }
            if (slady != null && nr % 4 == 0) slady.Sprawdz(start);
        }
        void CzytajAntene() { try { sl.Dodaj(Antena.Zapytaj(Grpc, "get_history", 6), DateTime.Now); } catch (IOException e) { u.Log("Starlink: " + e.Message); } }
        /// <summary>Po Koniec(): ostatnie sekundy z anteny, wpis do historii i tekst do dziennika (null = bez Starlinka).</summary>
        public string PodsumowanieAnteny()
        {
            if (sl == null) return null; CzytajAntene(); PodsumowanieStarlink p = sl.Podsumowanie(Antena.Stan(Grpc)); if (p == null) return sl.Bledy > 0 ? "Starlink: brak odczytu z anteny (" + sl.Bledy + " prób)" : null; StarlinkSesji.DoHistorii(Path.Combine(u.Katalog, "historia_starlink.csv"), p, start, DateTime.Now, Path.GetFileName(Plik)); return p.Tekst;
        }
        static int? Pinguj(Ping p, string h, int ms) { try { PingReply r = p.Send(h, ms); return r.Status == IPStatus.Success ? (int)r.RoundtripTime : (int?)null; } catch (PingException) { return null; } }

        void Petla()
        {
            Thread licz = new Thread(delegate()   // liczniki Windows otwierają się kilka sekund – pomiar łącza i klatek nie czeka
            {
                try { procesor = new OdczytProcesora(); } catch (Exception e) { u.Log("CPU: liczniki wydajności niedostępne – " + e.Message); } try { tlo = new TloProcesow(Environment.ProcessorCount, true); } catch (Exception e) { u.Log("Tło: " + e.Message); }
            }) { IsBackground = true, Priority = ThreadPriority.Lowest, Name = "Liczniki" }; licz.Start();
            RozpoznanieGry gra = new RozpoznanieGry(bezG, Environment.ProcessorCount); string ostBlad = "", tloWiersz = ""; int nr = 0; Stopwatch zegar = Stopwatch.StartNew(); double nast = 0;
            using (OdczytKarty karta = new OdczytKarty()) using (Ping ping = new Ping())
            {
                if (klatki != null) klatki.Pilnuj();
                while (true)
                {
                    nast += 5000; double ile = nast - zegar.ElapsedMilliseconds; if (ile < -20000) { nast = zegar.ElapsedMilliseconds; ile = 0; } if (stop.WaitOne((int)Math.Max(0, ile))) break;   // równe okna po 5 s; po uśpieniu od nowa
                    try { Probka(DateTime.Now, nr++, karta, ping, procesor, gra, ref tloWiersz); ostBlad = ""; } catch (Exception e) { if (e.Message != ostBlad) { ostBlad = e.Message; u.Log("Pomiar: " + e.GetType().Name + " – " + e.Message); } }   // jedna nieudana próbka nie kończy pomiaru
                }
                if (chwile != null) chwile.Dispose(); if (klatki != null) { klatki.Dispose(); Thread.Sleep(300); klatki.Licznik.Okno(WGrze); }
            }
            licz.Join(10000); if (procesor != null) procesor.Dispose();
        }
        void Probka(DateTime t, int nr, OdczytKarty karta, Ping ping, OdczytProcesora cpu, RozpoznanieGry gra, ref string tloWiersz)
        {
            ProbkaKarty k = karta.Czytaj(); ProbkaProcesora c = cpu != null ? cpu.Czytaj() : null; bool w = gra.WGrze(k, c != null ? c.Gra : null); OknoKlatek o = null; if (klatki != null) { o = klatki.Licznik.Okno(w); klatki.Pilnuj(); }
            int? an = Pinguj(ping, "192.168.100.1", 500), inn = Pinguj(ping, "1.1.1.1", 1000) ?? Pinguj(ping, "8.8.8.8", 1000); List<string> wpisy; bool obc = k != null && k.U >= 50; string tw = "";
            Tryby(nr); if (tlo != null && nr % 4 == 0) { tlo.Probka(obc); tw = tlo.Wiersz; tlo.Wiersz = ""; }   // programy w tle co 20 s
            lock (blok)
            {
                double sr = lLacza.SrInternet; WGrze = w; OstKarta = k; OstProcesor = c; OstKlatki = o; if (k != null) lKarty.Dodaj(k, karta.Pamiec); lProcesora.Dodaj(c, obc); wpisy = lLacza.Dodaj(t, an, inn);
                zbieg.Dodaj(o, w, inn, sr, k, c); Func<double, double?> d = v => v >= 0 ? v : (double?)null; punkty.Add(new PunktSesji { T = t, Ping = inn, KartaC = k != null ? d(k.T) : null, KartaProc = k != null ? d(k.U) : null, KartaW = k != null ? d(k.W) : null, Rdzen = c != null ? c.Maks : (double?)null, Fps = o != null && o.Fps > 0 ? o.Fps : (double?)null, Opozn = o != null && o.OpoznN > 0 ? o.Opozn : (double?)null, Prawdz = o != null && o.Prawdz > 0 ? o.Prawdz : (double?)null });
            }
            File.AppendAllText(Plik, Wiersz(t, an, inn, k, c, o, tw) + "\r\n", U8); foreach (string x in wpisy) u.Log(x);
            if (!skan.Koniec) { Procesy.P s = Procesy.Wszystkie().FirstOrDefault(x => x.Id == 4); if (s != null) { string r = skan.Odczyt(s.Cpu, t); if (r == "gotowe") { u.Log("Skan startowy gry zakończony – proces System zajmował rdzeń przez " + Liczby.Ms(skan.Minuty) + " min (najpewniej antycheat); można zaczynać mecz"); u.Skan(r); } else if (r == "brak") u.Log("Skan startowy gry: bez długiego obciążenia procesu System w pierwszych 10 min"); } }
        }
        public static string Wiersz(DateTime t, int? antena, int? internet, ProbkaKarty k, ProbkaProcesora c, OknoKlatek o, string tlo) { return t.ToString("HH:mm:ss", Liczby.IC) + ";" + (antena.HasValue ? antena.ToString() : "brak") + ";" + (internet.HasValue ? internet.ToString() : "brak") + ProbkaKarty.Csv(k) + ProbkaProcesora.Csv(c) + OknoKlatek.Csv(o) + ";" + Regex.Replace(tlo ?? "", "[;\r\n]", " ") + OknoKlatek.CsvRodzaj(o) + ProbkaProcesora.CsvPrzerwania(c); }

        // ---------- wyniki (można wołać w trakcie) ----------
        public KartaSesji Karta() { lock (blok) return lKarty.Podsumowanie(); } public ProcesorSesji Procesor() { lock (blok) return lProcesora.Podsumowanie(); } public PrzerwaniaSesji Przerwania() { lock (blok) return lProcesora.Przerwania(); } public LicznikLacza Lacze { get { return lLacza; } } public TloProcesow Tlo { get { return tlo; } }
        public string BladKlatek { get { return klatki != null ? klatki.Blad : bladKlatek; } } public List<PunktSesji> Punkty() { lock (blok) return punkty.ToList(); }
        public KlatkiSesji Klatki(List<Mecz> mecze) { if (klatki == null) return null; KlatkiSesji s = KlatkiSesji.Z(klatki.Licznik.Sesja(), mecze); if (s != null) lock (blok) { s.Okna = zbieg.Okna; s.ZLacze = zbieg.ZLacze; s.ZKarta = zbieg.ZKarta; s.ZProcesor = zbieg.ZProcesor; } return s; }
        public List<Mecz> Mecze() { double cel = u.Historia.Cel; List<Mecz> m = Podzial.Policz(Plik, cel > 0 ? cel : (double?)null, Core.Starlink.Wczytaj(Plik), Environment.ProcessorCount) ?? new List<Mecz>(); SladyTrybu.Przypisz(m, Plik); return m; }
        /// <summary>Kończy pomiar i czeka, aż ostatnie okno trafi do podsumowania.</summary>
        public void Koniec() { if (zamkniete) return; zamkniete = true; stop.Set(); watek.Join(15000); slWatek.Join(10000); } public void Dispose() { Koniec(); }

        /// <summary>Średnie z ostatnich punktów do małego wykresu.</summary>
        public static double?[] Wykres(List<double?> l, int ostatnie, int punkty)
        {
            if (l.Count < 2) return null; int od = ostatnie > 0 ? Math.Max(0, l.Count - ostatnie) : 0, krok = Math.Max(1, (int)Math.Ceiling((l.Count - od) / (double)punkty)); List<double?> w = new List<double?>();
            for (int i = od; i < l.Count; i += krok) { double s = 0; int n = 0; for (int j = i; j < Math.Min(l.Count, i + krok); j++) if (l[j].HasValue) { s += l[j].Value; n++; } w.Add(n > 0 ? s / n : (double?)null); } return w.ToArray();
        }
    }
}
