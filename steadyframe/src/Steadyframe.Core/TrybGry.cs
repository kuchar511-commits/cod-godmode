// Przebieg trybu gry: przygotowanie → start gry → pilnowanie → koniec → przywrócenie. Własny wątek, okna tylko przez zdarzenia.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading;

namespace Steadyframe.Core
{
    public enum KoniecGry { Zamknieta, OknoZniknelo, Awaria, Recznie, PrzedUspieniem, PoWybudzeniu, NieWystartowala, Blad }
    public enum EtapGry { Przygotowanie, CzekamNaGre, WGrze, Sprzatanie, Koniec }
    public sealed class WynikSesji { public DateTime Start, Koniec; public bool BylaGra; public KoniecGry Powod; public AwariaWindows Awaria; public PomiarSesji Pomiar; public string Blad; }

    public sealed class UstawieniaTrybuGry
    {
        public string Katalog, FolderGry, Program = "Steadyframe"; public Ustawienia Ustawienia; public Platforma Platforma; public Pomocnik Pomocnik; public bool Dolacz, Starlink; public int Pid; public Action<string> Log = t => { }; public Func<Historia> Historia;
        /// <summary>Przed startem gry, przy zamkniętej grze: Autopilot i ustawienia z wzorca.</summary>
        public Action PrzedGra = () => { };
        /// <summary>Po przywróceniu wszystkiego: zapis sesji i podsumowanie (plik stanu jeszcze istnieje).</summary>
        public Action<WynikSesji> PoSesji = w => { };
        /// <summary>Co 5 s w trakcie gry (lista procesów gry).</summary>
        public Action<List<Procesy.P>> Takt = p => { }; public Action PoWszystkim = () => { };
        public Action<EtapGry> Etap = e => { }; public Func<PomiarSesji> Pomiar; public Action UruchomGre; public Action<string> Skan = w => { };
    }

    public sealed class TrybGry
    {
        readonly SystemGry s; readonly UstawieniaTrybuGry u; readonly PrzygotowanieGry prz; readonly ManualResetEvent stop = new ManualResetEvent(false); readonly HashSet<uint> zombie = new HashSet<uint>(); volatile bool usypianie, wybudzenie; bool oknoWidziane, awariaOkna; string stanAwarii; List<IntPtr> oknaSteam; Thread watek;
        public EtapGry Etap { get; private set; } public WynikSesji Wynik = new WynikSesji(); public PrzygotowanieGry Przygotowanie { get { return prz; } } public bool Dolaczony { get { return u.Dolacz; } }
        public TrybGry(SystemGry system, UstawieniaTrybuGry ust) { s = system; u = ust; prz = new PrzygotowanieGry(s, u.Katalog, u.Pomocnik, u.Log, Spij); if (u.UruchomGre == null) u.UruchomGre = () => u.Log(u.Platforma.Uruchom()); if (u.Pomiar == null) u.Pomiar = () => new PomiarSesji(new UstawieniaPomiaru { Katalog = u.Katalog, Gra = u.FolderGry, Instalacja = u.Platforma != null ? u.Platforma.Katalog : "", Historia = u.Historia(), Starlink = u.Starlink, Log = u.Log, Skan = w => u.Skan(w) }); }
        public void Start() { watek = new Thread(Wykonaj) { IsBackground = false, Priority = ThreadPriority.BelowNormal, Name = "Tryb gry" }; watek.SetApartmentState(ApartmentState.STA); watek.Start(); }   // nie w tle: zamknięcie programu czeka na przywrócenie
        public bool Czekaj(int ms) { return watek == null || watek.Join(ms); }
        /// <summary>„Zakończ tryb gry”.</summary>
        public void Zakoncz() { stop.Set(); }
        /// <summary>Windows usypia komputer: przy zamkniętej grze sprzątamy od razu.</summary>
        public void Usypianie() { if (GraJest()) u.Log("System: USYPIANIE w trakcie gry – po wybudzeniu gra straci połączenie z serwerem (tryb offline)"); else { u.Log("System: usypianie – gra zamknięta, kończę tryb gry przed uśpieniem"); usypianie = true; } }

        void Spij(int ms) { s.Spij(ms); }
        bool Przerwany { get { return stop.WaitOne(0) || usypianie || wybudzenie; } }
        void Ustaw(EtapGry e) { Etap = e; try { u.Etap(e); } catch (Exception x) { u.Log("Tryb gry (" + e + "): " + x.Message); } }
        void Czesc(string n, Action a) { try { a(); } catch (Exception e) { u.Log(n + ": " + e.Message); } }
        List<Procesy.P> Procesy_() { return s.Lista(SystemGry.Gra).Where(x => !zombie.Contains(x.Id)).ToList(); }
        bool GraJest() { return Procesy_().Count > 0; }
        bool OknoGry() { return s.Okna(Procesy_().Select(x => x.Id)).Any(x => x.Widoczne && x.Tytul.Length > 0); }
        /// <summary>Okno gry jest już na ekranie.</summary>
        public bool JestOkno { get { return OknoGry(); } }
        /// <summary>„Zamknij grę”: jak Alt+F4, bez otwierania procesu gry. Tryb gry kończy się sam, gdy gra zniknie.</summary>
        public void ZamknijGre() { List<OknoProgramu> l = s.Okna(Procesy_().Select(x => x.Id)).Where(x => x.Widoczne && x.Tytul.Length > 0).ToList(); foreach (OknoProgramu o in l) s.ZamknijOkno(o); u.Log("Zamknij grę: poproszono okna gry o zamknięcie (" + l.Count + ")"); }
        /// <summary>Gra działa (procesy pozostałe po awarii się nie liczą).</summary>
        public bool GraDziala { get { return GraJest(); } }
        static string Nazwa(Procesy.P x) { return x.Nazwa + " #" + x.Id; }
        bool Zniklo(HashSet<uint> l) { return !s.Lista(SystemGry.Gra).Any(x => l.Contains(x.Id)); }
        bool ZniknaZombie(int sek) { for (int i = 0; i < sek * 2; i++) { if (Zniklo(zombie)) { zombie.Clear(); return true; } Spij(500); } return false; }

        public void Wykonaj()
        {
            DateTime? start = null; try
            {
                Ustaw(EtapGry.Przygotowanie); u.Log("START trybu gry"); s.PozwolNaFokus(); StanTrybuGry poprz = StanTrybuGry.Wczytaj(u.Katalog); if (poprz != null) u.Log("UWAGA: poprzednia sesja (start " + poprz.Start.ToString("yyyy-MM-dd HH:mm", Liczby.IC) + ") została przerwana – nie zakończyła się poprawnie"); if (poprz != null) Czesc("Sesja przerwana", delegate { ZapisSesji.Przerwana(u.Katalog, poprz.Start); });
                prz.Start(u.Ustawienia, ProgramyWTle.Wczytaj(u.Katalog), poprz, u.Pid, u.Program); if (!u.Dolacz) { Czesc("Pozostałości po awarii", PozostalosciPrzedStartem); Czesc("Przed grą", u.PrzedGra); } else u.Log("Dołączenie – gra uruchomiona bez trybu gry (np. ze Steama); ustawienia gry sprawdzę przy następnym starcie");
                oknaSteam = OknaSteam().Select(x => x.H).ToList(); if (!u.Dolacz) { s.PozwolNaFokus(); Czesc("Start gry", u.UruchomGre); }
                Ustaw(EtapGry.CzekamNaGre); if (CzekajNaGre()) { start = s.Teraz; Wynik.Start = start.Value; Wynik.BylaGra = true; u.Log("Gra działa – czekam na wyjście; pomiar włączony"); Czesc("Pomiar", delegate { Wynik.Pomiar = u.Pomiar(); }); Ustaw(EtapGry.WGrze); Wynik.Powod = WGrze(start.Value); }
                else Wynik.Powod = wybudzenie ? KoniecGry.PoWybudzeniu : usypianie ? KoniecGry.PrzedUspieniem : stop.WaitOne(0) ? KoniecGry.Recznie : KoniecGry.NieWystartowala; u.Log(OpisKonca());
            }
            catch (Exception e) { Wynik.Powod = KoniecGry.Blad; Wynik.Blad = e.Message; u.Log("BŁĄD KRYTYCZNY: " + e.Message); }
            Ustaw(EtapGry.Sprzatanie); Wynik.Koniec = s.Teraz; Czesc("Pomiar", delegate { if (Wynik.Pomiar != null) Wynik.Pomiar.Koniec(); }); if (Wynik.Awaria != null) Czesc("Okno błędu", delegate { ZamknijOknoBledu(); }); Czesc("Steam", delegate { SchowajSteam(); }); Czesc("Przywracanie", delegate { if (prz.Stan != null) prz.Przywroc(prz.Stan, false); });
            Czesc("Po sesji", delegate { u.PoSesji(Wynik); }); Czesc("Plik stanu", delegate { StanTrybuGry.Usun(u.Katalog); }); u.Log("KONIEC trybu gry"); Ustaw(EtapGry.Koniec); if (start.HasValue && Wynik.Powod != KoniecGry.PrzedUspieniem) { Czesc("Po awarii", delegate { PoWyjsciu(start.Value); }); } if (start.HasValue) Czesc("Na koniec", u.PoWszystkim);
        }
        string OpisKonca()
        {
            AwariaWindows a = Wynik.Awaria; bool g = Wynik.BylaGra; switch (Wynik.Powod)
            {
                case KoniecGry.Recznie: return g ? "Tryb gry zakończony ręcznie" : "Tryb gry zakończony ręcznie przed startem gry"; case KoniecGry.PoWybudzeniu: return g ? "Gra zamknięta – sesja zakończona po wybudzeniu systemu" : "Wybudzenie przed startem gry – kończę tryb gry"; case KoniecGry.PrzedUspieniem: return g ? "Gra zamknięta – zakończenie przed uśpieniem systemu" : "Usypianie przed startem gry – kończę tryb gry"; case KoniecGry.NieWystartowala: return "Gra nie wystartowała w ciągu 5 minut";
                case KoniecGry.Awaria: return "Gra zamknięta – awaria gry (" + a.Program + ", moduł " + a.Modul + ", kod 0x" + a.Kod + ", " + a.Czas.ToString("HH:mm:ss", Liczby.IC) + "); launcher i okno błędu mogą zostać – kończę tryb gry"; case KoniecGry.OknoZniknelo: return "Gra zamknięta – okno gry zniknęło 15 s temu (procesy gry kończą się jeszcze w tle)"; default: return "Gra zamknięta";
            }
        }

        // ---------- przed startem ----------
        /// <summary>Procesy gry, które Windows zapisał jako awarię: numer procesu i czas startu.</summary>
        List<string> ZnajdzPoAwarii(DateTime od)
        {
            List<string> w = new List<string>(); List<AwariaWindows> l = s.Awarie(od); foreach (Procesy.P x in s.Lista(SystemGry.Gra)) { AwariaWindows a = l.FirstOrDefault(q => q.Pid == x.Id); if (a == null || !(a.Start.HasValue ? Math.Abs((x.Start - a.Start.Value).TotalSeconds) < 3 : x.Start < a.Czas)) continue; zombie.Add(x.Id); w.Add(Nazwa(x) + " (awaria " + a.Czas.ToString("HH:mm", Liczby.IC) + ")"); } return w;
        }
        /// <summary>Launcher COD trzyma sterownik anti-cheat; zwykłe zamknięcie jego ukrytego okna zwalnia proces gry po awarii.</summary>
        int ZamknijLauncher() { List<OknoProgramu> l = s.Okna(s.Lista("bootstrapper").Select(x => x.Id)).Where(x => x.Tytul == "Ricochet Service Manager").ToList(); foreach (OknoProgramu o in l) s.ZamknijOkno(o); return l.Count; }
        void PozostalosciPrzedStartem()
        {
            if (!s.Dziala(SystemGry.Gra)) return; List<string> r = ZnajdzPoAwarii(s.Teraz.AddHours(-24)); if (r.Count > 0) { int n = GraJest() ? 0 : ZamknijLauncher(); if (n > 0 && ZniknaZombie(20)) { u.Log("Przed startem: pozostałości po awarii poprzedniej sesji zniknęły po normalnym zamknięciu launchera COD (" + string.Join(", ", r) + ")"); Spij(2000); } else u.Log("Przed startem: proces gry po awarii poprzedniej sesji jeszcze jest – pomijany: " + string.Join(", ", r)); }
            if (OknoGry()) return; List<Procesy.P> z = Procesy_().Where(x => x.Start < s.Teraz.AddSeconds(-60)).ToList(); if (z.Count == 0) return; foreach (Procesy.P x in z) zombie.Add(x.Id); u.Log("Przed startem: gra z poprzedniej sesji jeszcze się zamyka w tle (" + string.Join(", ", z.Select(Nazwa)) + ") – poczekam i uruchomię grę");
        }
        bool CzekajNaGre()
        {
            int limit = u.Dolacz ? 20 : zombie.Count > 0 ? 900 : 300; for (int w = 0; !GraJest(); )
            {
                if (w >= limit || Przerwany) return false; Krok(); w += 5; if (zombie.Count == 0 || !Zniklo(zombie)) continue; zombie.Clear(); u.Log("Proces gry po awarii zniknął (po " + w + " s czekania) – uruchamiam grę ponownie"); Spij(3000); s.PozwolNaFokus(); Czesc("Start gry", u.UruchomGre); w = 0; limit = 300;
            }
            return true;
        }
        /// <summary>5 sekund czekania; luka w czasie = uśpienie, którego ten laptop nie zgłasza programom.</summary>
        void Krok()
        {
            DateTime a = s.Teraz; for (int i = 0; i < 20 && !Przerwany; i++) Spij(250); double luka = (s.Teraz - a).TotalSeconds; if (luka <= 35 || Przerwany) return;
            if (!s.ByloUspienie(a.AddSeconds(-5))) { u.Log("Tryb gry: pętla wstrzymana " + luka.ToString("0", Liczby.IC) + " s bez uśpienia systemu (chwilowe pełne obciążenie CPU) – działam dalej"); return; }
            string t = "System: wybudzenie po " + luka.ToString("0", Liczby.IC) + " s przerwy (uśpienie / hibernacja) – gra "; if (GraJest()) u.Log(t + "działa, ale mogła stracić połączenie z serwerem"); else { u.Log(t + "zamknięta, kończę tryb gry"); wybudzenie = true; }
        }

        // ---------- w grze ----------
        KoniecGry WGrze(DateTime start)
        {
            int brak = 0, bezOkna = 0; DateTime tlo = s.Teraz; for (int k = 1; ; k++)
            {
                if (brak >= 10) return KoniecGry.Zamknieta; Krok(); if (stop.WaitOne(0)) return KoniecGry.Recznie; if (wybudzenie) return KoniecGry.PoWybudzeniu; if (usypianie) return KoniecGry.PrzedUspieniem;
                if (k % 6 == 3) Czesc("OneDrive", prz.PilnujOneDrive); Wynik.Awaria = SprawdzAwarie(start, k); if (Wynik.Awaria != null) return KoniecGry.Awaria; if (!GraJest()) { brak += 5; continue; } brak = 0; Czesc("W trakcie gry", delegate { u.Takt(Procesy_()); });
                if ((s.Teraz - tlo).TotalSeconds >= 60) { tlo = s.Teraz; prz.Pilnuj(); } if (OknoGry()) { oknoWidziane = true; bezOkna = 0; } else if (oknoWidziane) bezOkna += 5; if (bezOkna >= 15) return KoniecGry.OknoZniknelo;
            }
        }
        /// <summary>Dziennik Windows czytany tylko, gdy zmienił się zestaw procesów gry albo zgłaszania błędów, a poza tym co 30 s.</summary>
        AwariaWindows SprawdzAwarie(DateTime start, int krok)
        {
            List<Procesy.P> p = s.Lista(new[] { "codCrashHandler", "bootstrapperCrashHandler", "WerFault" }.Concat(SystemGry.Gra).ToArray()); string st = string.Join(",", p.Select(x => x.Id).OrderBy(x => x)); bool zmiana = stanAwarii != null && st != stanAwarii; stanAwarii = st;
            return zmiana || krok % 6 == 0 || p.Any(x => x.Nazwa.StartsWith("WerFault", StringComparison.OrdinalIgnoreCase)) ? s.Awarie(start).FirstOrDefault() : null;
        }

        // ---------- po grze ----------
        void ZamknijOknoBledu() { if (awariaOkna) return; awariaOkna = true; List<OknoProgramu> l = s.Okna(s.Lista("codCrashHandler", "bootstrapperCrashHandler").Select(x => x.Id)).Where(x => x.Widoczne).ToList(); foreach (OknoProgramu o in l) s.ZamknijOkno(o); if (l.Count > 0) u.Log("Po awarii: okno zgłaszania błędu COD zamknięte (okien: " + l.Count + ")"); }
        List<OknoProgramu> OknaSteam() { return s.Okna(s.Lista("steam", "steamwebhelper").Select(x => x.Id)).Where(x => x.Widoczne && x.Tytul.Length > 0).ToList(); }
        /// <summary>Główne okno Steam, którego nie było przed grą, wraca do zasobnika; inne okna Steam zostają.</summary>
        bool SchowajSteam()
        {
            if (oknaSteam == null || (u.Platforma != null && u.Platforma.Id != "steam")) return false; List<OknoProgramu> n = OknaSteam().Where(x => !oknaSteam.Contains(x.H)).ToList(); if (n.Count == 0) return false; oknaSteam.AddRange(n.Select(x => x.H)); List<OknoProgramu> gl = n.Where(x => x.Tytul == "Steam").ToList(), inne = n.Where(x => x.Tytul != "Steam").ToList();
            foreach (OknoProgramu o in gl) s.ZamknijOkno(o); if (gl.Count > 0) { Spij(2000); if (!s.Dziala("steam") && s.Steam().Length > 0) { s.Uruchom_(s.Steam(), "-silent"); u.Log("Po grze: Steam uruchomiony ponownie w tle"); } u.Log("Po grze: okno Steam schowane do zasobnika (Steam działa dalej)"); } if (inne.Count > 0) u.Log("Po grze: inne okna Steam zostawione: " + string.Join(", ", inne.Select(x => x.Tytul))); return gl.Count > 0;
        }
        bool NowaSesja { get { return File.Exists(StanTrybuGry.Sciezka(u.Katalog)); } }
        /// <summary>Po zapisaniu sesji: porządek po awarii (tylko zwykłe zamykanie okien) i okno Steam. Nowa sesja kończy pilnowanie.</summary>
        void PoWyjsciu(DateTime start)
        {
            if (Wynik.Awaria == null && Wynik.Powod == KoniecGry.OknoZniknelo) { Wynik.Awaria = s.Awarie(start).FirstOrDefault(); if (Wynik.Awaria != null) u.Log("Po wyjściu: awaria gry przy zamykaniu (" + Wynik.Awaria.Program + ", " + Wynik.Awaria.Czas.ToString("HH:mm:ss", Liczby.IC) + ") – sprzątam"); }
            if (Wynik.Awaria != null) PoAwarii(Wynik.Awaria); if (Wynik.Powod == KoniecGry.OknoZniknelo) { for (int i = 0; i < 180 && GraJest() && !NowaSesja; i++) { Spij(1000); SchowajSteam(); } if (!GraJest()) u.Log("Po wyjściu: procesy gry zakończyły się w tle"); } for (int i = 0; i < 20 && !NowaSesja; i++) { Spij(1000); if (SchowajSteam()) break; }   // Steam pokazuje okno nawet kilkanaście sekund po grze
        }
        void PoAwarii(AwariaWindows a)
        {
            ZamknijOknoBledu(); string st = u.Platforma == null || u.Platforma.Id != "steam" ? "" : s.SteamPokazujeGre() ? " (Steam jeszcze pokazuje grę jako uruchomioną)" : " – Steam widzi grę jako zamkniętą"; if (!GraJest()) { u.Log("Po awarii: proces gry i launcher COD zamknęły się same" + st); return; }
            if (Procesy_().Any(x => x.Start > a.Czas.AddSeconds(5))) { u.Log("Po awarii: gra uruchomiona ponownie – pozostałości po awarii zostawione"); return; } List<OknoProgramu> o = s.Okna(Procesy_().Select(x => x.Id)).Where(x => x.Widoczne).ToList(); foreach (OknoProgramu x in o) s.ZamknijOkno(x); for (int i = 0; i < 10 && GraJest(); i++) Spij(1000); if (!GraJest()) { u.Log("Po awarii: COD HQ zamknięty"); return; }
            List<string> z = ZnajdzPoAwarii(a.Czas.AddMinutes(-1)); if (z.Count == 0) { u.Log("Po awarii: COD HQ nie zamknął się (okien: " + o.Count + "), a dziennik Windows nie wskazuje procesu po awarii – zostawiony"); return; } int n = GraJest() ? 0 : ZamknijLauncher(); if (n > 0 && ZniknaZombie(20)) { u.Log("Po awarii: launcher COD zamknięty normalnie – proces gry po awarii (" + string.Join(", ", z) + ") zniknął"); return; }
            u.Log("Po awarii: proces gry po awarii (" + string.Join(", ", z) + ") jeszcze jest" + (n > 0 ? " mimo zamknięcia launchera" : " (launcher bez okna do zamknięcia)") + " – nie zamykam go siłą (to zawiesza go do restartu komputera); przy następnym starcie spróbuję ponownie i poczekam");
        }

        // ---------- strażnik ----------
        /// <summary>Sprząta po trybie gry, który zginął bez przywracania (wyłączenie komputera, awaria). false = nie ma czego sprzątać.</summary>
        public static bool Posprzataj(SystemGry s, string katalog, Pomocnik pom, Action<string> log)
        {

            StanTrybuGry x = StanTrybuGry.Wczytaj(katalog); if (x == null) return false; if (s.ZyjeTrybGry(x)) return false; log("Strażnik: tryb gry zakończył się bez sprzątania (np. hibernacja lub awaria) – przywracam"); new PrzygotowanieGry(s, katalog, pom, log, s.Spij).Przywroc(x, true); try { string pl = ZapisSesji.Przerwana(katalog, x.Start); if (pl != null) log("Historia: sesja przerwana zapisana (" + pl + ")"); } catch (IOException e) { log("Historia sesji: " + e.Message); } StanTrybuGry n = StanTrybuGry.Wczytaj(katalog); if (n != null && n.Start == x.Start && n.Pid == x.Pid) StanTrybuGry.Usun(katalog); log("KONIEC trybu gry (posprzątał strażnik)"); return true;
        }
    }
}
