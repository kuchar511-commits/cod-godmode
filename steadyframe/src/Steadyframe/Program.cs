// Steadyframe – program przy zegarze: sprawdza gotowość do gry, pokazuje panel i podgląd, naprawia ustawienia.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net.NetworkInformation;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;
using Steadyframe.Core;
using Steadyframe.Okna;

namespace Steadyframe
{
    public sealed class Dziennik
    {
        readonly string plik; readonly object b = new object(); string ostatni;
        public Dziennik(string p) { plik = p; Directory.CreateDirectory(Path.GetDirectoryName(p)); }
        public void Pisz(string t) { lock (b) { ostatni = null; Zapisz(t); } }
        public void Blad(string gdzie, Exception e) { string t = "BŁĄD (" + gdzie + "): " + e.GetType().Name + " – " + e.Message; lock (b) { if (t == ostatni) return; ostatni = t; Zapisz(t + "\r\n" + e.StackTrace); } }   // ten sam błąd pod rząd – raz
        void Zapisz(string t) { try { if (File.Exists(plik) && new FileInfo(plik).Length > 1048576) { File.Copy(plik, plik + ".1", true); File.Delete(plik); } File.AppendAllText(plik, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss", Liczby.IC) + "  " + t + "\r\n", new UTF8Encoding(false)); } catch (IOException) { } catch (UnauthorizedAccessException) { } }
    }

    public sealed class Sciezki { public string Katalog, Gra, Lokalne, Karty, Argumenty = ""; public string Ustawienia { get { return Path.Combine(Katalog, "tryb_gry_ustawienia.json"); } } public string Autopilot { get { return Path.Combine(Katalog, "autopilot.json"); } } public string Ukryte { get { return Path.Combine(Lokalne, "uwagi_ukryte.json"); } } }

    public sealed partial class Silnik : IProgram, IDisposable
    {
        public readonly Sciezki S; public readonly Dziennik Log; readonly Zasobnik ikona; readonly System.Windows.Forms.Timer zegar = new System.Windows.Forms.Timer { Interval = 1000 }; readonly OdczytKarty karta = new OdczytKarty(); readonly TaskScheduler okna; Ustawienia ust; Platforma pl; Gotowosc got; Otoczenie otoczenie; Dictionary<string, string> ukryte = new Dictionary<string, string>();
        bool sprawdzam, gra, koniec; int coIle = 20; int ping = -1, pingTrwa; DateTime ostSpr = DateTime.MinValue, poprz = DateTime.UtcNow, sprO = DateTime.MaxValue, stanGry = DateTime.MinValue, pingO = DateTime.MinValue; Jezyk jezyk; Wyglad wyglad; string komputer; public event Action<Gotowosc> PoSprawdzeniu;

        public readonly SystemGry System_; bool GraDziala_() { return System_.Dziala(SystemGry.Gra); }
        public Silnik(Sciezki s, Dziennik log) : this(s, log, new SystemGry()) { }
        /// <summary>system: w testach podstawiony.</summary>
        public Silnik(Sciezki s, Dziennik log, SystemGry system)
        {
            S = s; Log = log; System_ = system; okna = TaskScheduler.FromCurrentSynchronizationContext(); Wczytaj(); WczytajUkryte(); komputer = Komputer.Nazwa(); gra = System_.Dziala(SystemGry.Gra); ikona = new Zasobnik(this); if (Prawdziwy) StartUslug(); zegar.Tick += delegate { try { Takt(); } catch (Exception e) { Log.Blad("zegar", e); } }; zegar.Start(); SystemEvents.PowerModeChanged += Zasilanie_; Task.Factory.StartNew(delegate { try { TrybGry.Posprzataj(System_, S.Katalog, Pom, Log.Pisz); } catch (Exception e) { Log.Blad("sprzątanie po przerwanej sesji", e); } }); if (!gra) Sprawdz(true);
        }
        void Wczytaj()
        {
            ust = Ustawienia.Wczytaj(S.Ustawienia); wyglad = Okna.Wyglad.Z(ust); pl = Platforma.Wykryj(ust.Dane.T("platforma")); string j = ust.Dane.T("jezyk"); if (j != "pl" && j != "en") { string r = Komputer.Rej(@"HKEY_CURRENT_USER\Software\Steadyframe", "Jezyk") as string ?? Komputer.Rej(@"HKEY_CURRENT_USER\Software\COD_Godmode", "Jezyk") as string; j = r == "pl" || r == "en" ? r : System.Globalization.CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "pl" ? "pl" : "en"; } jezyk = new Jezyk(j == "en", ust.TrybGry, Core.Jezyk.SlownikWbudowany());
        }
        public Jezyk Jezyk { get { return jezyk; } } public Wyglad Wyglad { get { return wyglad; } } public bool PodgladWlaczony { get { return ust.Wl("podgladIkony"); } } public Zasobnik Ikona { get { return ikona; } } public bool Gotowe { get { return got != null && !sprawdzam; } }

        // ---------- sprawdzanie ----------
        public void Sprawdz() { if (got == null || (DateTime.UtcNow - ostSpr).TotalSeconds >= 45) Sprawdz(false); }
        public void Sprawdz(bool wymus)
        {
            if (sprawdzam || gra) return; sprawdzam = true; ostSpr = DateTime.UtcNow; sprO = DateTime.MaxValue; Ustawienia u = ust; Platforma p = pl;
            Task.Factory.StartNew(() => Sprawdzenie.Wykonaj(S.Katalog, S.Gra, u, p, GraDziala_, Log.Pisz), CancellationToken.None, TaskCreationOptions.LongRunning, TaskScheduler.Default).ContinueWith(delegate(Task<Gotowosc> t)
            {
                sprawdzam = false; if (koniec) return; if (t.IsFaulted) { Log.Blad("sprawdzenie", t.Exception.InnerException); return; } got = t.Result; SiecPoStarcie(); otoczenie = null; ikona.Odswiez(); OcenaGotowosci o = Ocena(); List<string> l = o.Uwagi; coIle = l.Any(Przejsciowe.IsMatch) ? 2 : 20; Log.Pisz("Gotowość: " + (l.Count > 0 ? l.Count + " " + Liczby.Odmiana(l.Count, "uwaga", "uwagi", "uwag") + " – " + string.Join("; ", l) : "gotowy do gry")); if (okno != null) okno.Odswiez(); if (PoSprawdzeniu != null) PoSprawdzeniu(got); if (skrzynka != null) PowiadomieniaSprawdzenia(); SystemWin.OddajPamiec();
            }, okna);
        }
        Otoczenie Teraz()   // zasilanie i stan gry zawsze świeże, reszta raz na sprawdzenie
        {
            if (otoczenie == null)
            {
                Historia h = new Historia(S.Katalog, PlikGry.Wczytaj(Path.Combine(S.Gra, "s.1.0.cod26.txt")), ust.TrybGry, DateTime.Now); otoczenie = new Otoczenie { Komputer = komputer, CelGry = h.Etykieta(null), Platforma = pl.Id, PlatformaNazwa = pl.Nazwa, LegionToolkit = File.Exists(Sprawdzenie.LegionExe), OptLegion = ust.Wl("optLegion"), Ukryte = ukryte };
                StanAutopilota a = StanAutopilota.Wczytaj(S.Autopilot); if (a.Wl && a.Test != null) { WynikTestu n = Autopilot.Wynik(h, a.Test); otoczenie.ApNazwa = a.Test.Nazwa; otoczenie.ApStan = n.Stan; otoczenie.ApCel = 2 * Autopilot.Rajdy; otoczenie.ApN = Math.Min(n.NA, Autopilot.Rajdy) + Math.Min(n.NB, Autopilot.Rajdy); otoczenie.ApF = otoczenie.ApN / (double)otoczenie.ApCel; }
            }
            bool b; int? p; otoczenie.Zasilacz = Komputer.Zasilacz(out b, out p); otoczenie.MaBaterie = b; otoczenie.Bateria = p; otoczenie.Teraz = DateTime.Now; otoczenie.Sprawdzam = sprawdzam; otoczenie.GraDziala = gra; return otoczenie;
        }
        public OcenaGotowosci Ocena() { return new OcenaGotowosci(got, Teraz()); }
        public ModelPodgladu Podglad()
        {
            if (WGrze) { ModelPodgladu gp = PaneleGry.Podglad(sesja.NaZywo(tryb)); ProbkaKarty gk = tryb.Wynik.Pomiar.OstKarta; gp.Sekcje.AddRange(Ocena().Podglad(gk != null ? new[] { gk.T, gk.W, gk.C, gk.U } : null, null, SystemWin.Procesor(), SystemWin.Ram(), -1, ust.Dane.O("podgladSekcje")).Sekcje.Where(x => x.N != "Sieć")); return gp; }
            JObj s = ust.Dane.O("podgladSekcje"); if ((s == null || s.B("siec")) && (DateTime.UtcNow - pingO).TotalSeconds >= 2 && Interlocked.Exchange(ref pingTrwa, 1) == 0) { if ((DateTime.UtcNow - pingO).TotalSeconds > 10) ping = -1; pingO = DateTime.UtcNow; Task.Run(delegate { try { using (Ping p = new Ping()) { PingReply r = p.Send("1.1.1.1", 900); ping = r.Status == IPStatus.Success ? (int)r.RoundtripTime : -2; } } catch (PingException) { ping = -2; } finally { Interlocked.Exchange(ref pingTrwa, 0); } }); }
            ProbkaKarty k = karta.Czytaj(); return Ocena().Podglad(k != null ? new[] { k.T, k.W, k.C, k.U } : null, karta.Pamiec(), SystemWin.Procesor(), SystemWin.Ram(), ping, s);
        }
        static readonly Regex Przejsciowe = new Regex("Windows Update instaluje|Steam pobiera|czeka na aktualizację w Steam|utrata pakietów|wahania pingu|na baterii|pójdzie przez Wi-Fi", RegexOptions.IgnoreCase);
        void Takt()
        {
            DateTime t = DateTime.UtcNow; if ((t - poprz).TotalSeconds > 90) { Log.Pisz("Wybudzenie – sprawdzę gotowość ponownie"); sprO = t.AddSeconds(15); } poprz = t;   // po uśpieniu
            if ((t - stanGry).TotalSeconds >= 3) { stanGry = t; OdpowiedziPomocnika(); if (WGrze) { ikona.Odswiez(); if (nowyBench != null && !SystemWin.GraNaWierzchu()) { NowyBench b = nowyBench; nowyBench = null; ikona.Pokaz(PaneleGry.BenchPanel(b), null, 10, SystemWin.GraNaWierzchu); } } bool g = System_.Dziala(SystemGry.Gra); Dolaczanie(); if (g != gra) { gra = g; if (g) Log.Pisz("Gra działa"); else if (tryb == null) Log.Pisz("Gra zamknięta");   /* koniec sesji zapisuje tryb gry */  if (g) { PodgladOkno.Schowaj(); if (okno != null) okno.Zamknij(); } else sprO = t.AddSeconds(5); } }
            TaktUslug(t); if (!sprawdzam && !gra && !TrwaSesja && (t >= sprO || (t - ostSpr).TotalMinutes >= coIle)) Sprawdz(true);
        }

        /// <summary>Tuż po starcie Windows kabel (np. w stacji albo hubie) bywa gotowy później niż Wi-Fi: uwaga dopiero, gdy potwierdzi ją drugie sprawdzenie. Działający kabel kasuje też dawne zamknięcie tej uwagi.</summary>
        void SiecPoStarcie()
        {
            if (got == null) return; if (got.Kabel == false && UwagaWifiZaWczesna(startU, DateTime.UtcNow)) { got.Uwagi.RemoveAll(x => x.StartsWith(Wifi_, StringComparison.Ordinal)); got.Kabel = null; sprO = DateTime.UtcNow.AddSeconds(60); Log.Pisz("Gotowość: połączenie przez Wi-Fi zaraz po starcie – sprawdzę kabel za minutę"); }
            if (got.Kabel == true) { List<string> l = ukryte.Keys.Where(k => k.StartsWith(Wifi_, StringComparison.OrdinalIgnoreCase)).ToList(); if (l.Count > 0) { foreach (string k in l) ukryte.Remove(k); ZapiszUkryte(); } }
        }
        const string Wifi_ = "gra pójdzie przez Wi-Fi"; public static bool UwagaWifiZaWczesna(DateTime start, DateTime teraz) { return (teraz - start).TotalSeconds < 90; }

        // ---------- uwagi zamknięte krzyżykiem ----------
        void ZapiszUkryte() { JObj j = new JObj(); foreach (KeyValuePair<string, string> x in ukryte) j[x.Key] = x.Value; Directory.CreateDirectory(S.Lokalne); Pliki.ZapiszBezpiecznie(S.Ukryte, Json.Zapisz(j), false); }
        void WczytajUkryte() { try { if (!File.Exists(S.Ukryte)) return; JObj j = Json.Obiekt(File.ReadAllText(S.Ukryte)); foreach (string k in j.Klucze) ukryte[k] = j.T(k); } catch (FormatException) { } catch (IOException) { } }
        public void Zamknij(WierszPanelu u)
        {
            ukryte[Ocena().Klucz(u.Zrodlo)] = DateTime.Now.ToString("s", Liczby.IC); foreach (string k in ukryte.Keys.ToList()) { DateTime t; if (!DateTime.TryParseExact(ukryte[k], "s", Liczby.IC, System.Globalization.DateTimeStyles.None, out t) || (DateTime.Now - t).TotalDays > 30) ukryte.Remove(k); }
            ZapiszUkryte(); Log.Pisz("Gotowość: zamknięto – " + u.Zrodlo);
        }

        // ---------- akcje ----------
        /// <summary>Naprawa z panelu; zwraca napis na przycisku.</summary>
        public string Napraw(WierszPanelu u)
        {
            string a = u.Akcja ?? ""; if (a.StartsWith("url:", StringComparison.Ordinal)) { Process.Start(a.Substring(4)); return "otwarte"; }
            if (a == "sprawdz") { Sprawdz(true); return "sprawdzam"; } if (a == "napraw:nvidia") { Process.Start("explorer.exe", @"shell:AppsFolder\NVIDIACorp.NVIDIAControlPanel_56jybvy8sckqj!NVIDIACorp.NVIDIAControlPanel"); return "otwarte"; }
            if (a == "napraw:legion") { if (!File.Exists(Sprawdzenie.LegionExe)) return "brak LLT"; bool ok = Uruchom.Program(Sprawdzenie.LegionExe, "feature set power-mode godmode", 5000) != null; Log.Pisz("Napraw: Legion Toolkit → Tryb własny" + (ok ? "" : " – nie udało się")); if (ok) sprO = DateTime.UtcNow.AddSeconds(2); return ok ? "ustawione" : "Błąd"; }
            if (a == "wzorzec:popraw" || a == "wzorzec:zapisz") { bool z = a == "wzorzec:zapisz"; WynikKontroli k = WzorzecGry(z); return k.Pominieto ? "gra działa" : Zle(k) ? "Błąd" : null; }
            return null;
        }
        static bool Zle(WynikKontroli k) { return k.BrakWzorca || k.Wpisy.Any(x => x.StartsWith("BRAK PLIKU", StringComparison.Ordinal)); }
        WynikKontroli WzorzecGry(bool zapisz)
        {
            Wzorzec w = new Wzorzec(S.Katalog, S.Gra, GraDziala_); WynikKontroli k = zapisz ? w.Zapisz() : w.Kontrola(true); foreach (string x in k.Wpisy) Log.Pisz((zapisz ? "Wzorzec (zapis): " : "Napraw (wzorzec): ") + x); if (!k.Pominieto) { if (!sprawdzam) Sprawdz(true); else sprO = DateTime.UtcNow.AddSeconds(3); } return k;
        }
        // ---------- strona Ustawienia ----------
        Pomocnik pomocnik; Pomocnik Pom { get { return pomocnik ?? (pomocnik = Start.Pomocnik(S, Log)); } }
        OknoUstawienia NoweUstawienia(Action<int, bool> chroma)
        {
            SrodowiskoUstawien s = new SrodowiskoUstawien { Katalog = S.Katalog, FolderGry = S.Gra, Komputer = komputer, OpisPlatformy = Platforma.Opis(pl), TrybLegion = got != null ? got.LegionTryb : "", TrybZasilania = Zasilanie.Teraz(), Legion = File.Exists(Sprawdzenie.LegionExe), Glosniki = EdycjaWzorca.Glosniki(), Pomocnik = Pom, Start = new StartZWindows(Application.ExecutablePath, Environment.GetFolderPath(Environment.SpecialFolder.Startup)), Log = Log.Pisz, Blad = Log.Blad, Gra = GraDziala_, Wolne = () => !gra, StanWzorca = StanWzorca, Akcja = AkcjaUstawien, PoZapisie = PoZapisie };
            s.Info = "Folder: " + Path.GetDirectoryName(S.Katalog) + "\nDane: historia sesji, meczów, benchmarków i wersji w " + Path.GetFileName(S.Katalog) + "; raport w 07_Call_of_Duty_MW4.\nAutor: Marcin · program: claude-opus-5-6"; s.Akt = StanAkt; s.Folder = f => { using (FolderBrowserDialog o = new FolderBrowserDialog { Description = jezyk.Tr("Folder na kopię historii"), SelectedPath = Directory.Exists(f) ? f : Path.GetDirectoryName(f) ?? "" }) return o.ShowDialog() == DialogResult.OK ? o.SelectedPath : null; };
            s.Wzorzec = z =>
            {
                WynikKontroli k = WzorzecGry(z); if (k.Pominieto) return new KeyValuePair<bool, string>(false, "Gra działa – zapis i przywracanie po zamknięciu gry"); if (Zle(k)) return new KeyValuePair<bool, string>(false, "Nie udało się – szczegóły w dzienniku"); int n = z ? k.Wpisy.Count(x => x.StartsWith("Zmiana", StringComparison.Ordinal) || x.StartsWith("Nowy klucz", StringComparison.Ordinal)) : k.Korekty.Count;
                return new KeyValuePair<bool, string>(true, z ? (n > 0 ? "Zapisano nowy wzorzec · " + n + " " + Liczby.Odmiana(n, "zmiana", "zmiany", "zmian") + " · poprzedni w kopiach zapasowych" : "Zapisano – wzorzec był już zgodny z grą") : n > 0 ? n + " " + Liczby.Odmiana(n, "ustawienie wróciło", "ustawienia wróciły", "ustawień wróciło") + " do wartości z wzorca" : "Gra miała już ustawienia z wzorca");
            };
            return new OknoUstawienia(s, jezyk, new Marka { Wersja = Wersja }, chroma);
        }
        string StanWzorca()
        {
            string p = Path.Combine(S.Katalog, "COD_wzorzec.json"); if (!File.Exists(p)) return "Brak wzorca – Graj nie pilnuje ustawień gry"; DateTime m = File.GetLastWriteTime(p); string t = "Wzorzec z " + m.ToString("dd.MM.yyyy HH:mm", Liczby.IC); if (gra) return t + " · gra działa – zapis i przywracanie po zamknięciu gry"; if (sprawdzam || sprO != DateTime.MaxValue) return t + " · sprawdzam zgodność z grą…"; if (got == null || !got.MaUstawienia || got.Czas < m.AddSeconds(-2)) return t;
            int n = got.Roznice.Count; return t + " · " + (n > 0 ? n + " " + Liczby.Odmiana(n, "różnica", "różnice", "różnic") + " z grą – Graj przywróci wzorzec przy starcie" : "zgodny z grą");
        }
        /// <summary>Zapisane ustawienia działają od razu: wygląd, język, platforma, podgląd, ikona. Otwarte okno zmienia język przy następnym otwarciu.</summary>
        void PoZapisie() { string p = pl.Id; Wczytaj(); otoczenie = null; ikona.Odswiez(); if (pl.Id != p) { Log.Pisz("Platforma gry: " + pl.Nazwa); sprO = DateTime.UtcNow.AddSeconds(2); } }
        void AkcjaUstawien(string a)
        {
            Action<string> notatnik = p => { if (File.Exists(p)) Process.Start("notepad.exe", "\"" + p + "\""); else Log.Pisz("Brak pliku: " + Path.GetFileName(p)); }, folder = p => { if (Directory.Exists(p)) Process.Start("explorer.exe", "\"" + p + "\""); else Log.Pisz("Brak folderu: " + Path.GetFileName(p)); };
            if (a == "OtworzDiag") notatnik(Path.Combine(S.Katalog, "diagnostyka_COD.log")); else if (a == "OtworzLog") notatnik(Path.Combine(S.Katalog, "Graj_COD.log")); else if (a == "OtworzLogZ") notatnik(Path.Combine(S.Lokalne, "Steadyframe.log")); else if (a == "SysLog") notatnik(Pom.Dziennik); else if (a == "OtworzKopie") folder(Path.Combine(S.Katalog, "_kopie_zapasowe")); else if (a == "OtworzFolder") folder(Path.GetDirectoryName(S.Katalog));
            else if (a == "OtworzRaport") AkcjaOkna("pelny-raport", ""); else if (a == "OtworzRepo") Otworz("https://github.com/" + Aktualizacje.Repo); else if (a == "TestPow") Powiadom("test", "Steadyframe – test", "Tak wyglądają powiadomienia Steadyframe – z przyciskami i przypomnieniem.", "info", ""); else if (a == "ZglosProblem") ZglosProblem(); else if (a == "AktSprawdz") SprawdzAktualizacje(false, false); else if (a == "AktZainstaluj") Instaluj(); else if (a == "AktCoNowego") { if (akt != null && akt.Url.StartsWith("https://github.com/", StringComparison.Ordinal)) Otworz(akt.Url); } else Log.Pisz("Ustawienia: „" + a + "” – nieznana akcja");
        }
        void OdpowiedziPomocnika() { foreach (JObj w in Pom.Wyniki()) { Log.Pisz("Pomocnik (" + w.T("akcja") + "): " + string.Join("; ", w.Lista("wynik").Select(Json.Tekst).Where(x => x.Length > 0))); if (w.T("akcja") == "usun" && okno != null && okno.Ustawienia != null) okno.Ustawienia.PomocnikGotowy(); } }
        public void Akcja(string a)
        {
            try
            {
                if (a == "okno" || a == "raport" || a == "ustawienia" || a == "autopilot" || a == "diagnoza" || a == "stabilnosc") { Okno(a == "okno" ? "Start" : a == "stabilnosc" ? "Diagnoza" : a.Substring(0, 1).ToUpper() + a.Substring(1)); return; }
                if (a == "graj") Graj(false); else if (a == "zamknij-gre") { if (WGrze) tryb.ZamknijGre(); } else if (a == "koniec-gry") { if (TrwaSesja) { Log.Pisz("Zakończenie trybu gry z menu"); tryb.Zakoncz(); } } else if (a == "zamknij") { if (TrwaSesja) tryb.Zakoncz();   /* program zniknie dopiero po przywróceniu wszystkiego */ Log.Pisz("Zamknięty z menu"); koniec = true; Application.ExitThread(); } else if (a == "karta") KartaSesji(true); else if (a == "dziennik") { string p = Path.Combine(S.Lokalne, "Steadyframe.log"); if (File.Exists(p)) Process.Start("notepad.exe", "\"" + p + "\""); } else if (a == "panel") { if (!PanelOkno.Otwarty) ikona.PokazPanel(); } else if (a == "pelny-raport") PelnyRaport(true, null); else if (a == "tygodnie") PelnyRaport(true, "s-tyg"); else if (a == "aktualizacje") SprawdzAktualizacje(true, false); else if (a == "aktualizuj") Instaluj(); else if (a == "aktinfo") Okno("Ustawienia"); else if (a == "zglos") ZglosProblem(); else if (a == "widzet") DodajWidzet(); else Log.Pisz("Akcja „" + a + "” – nieznana");
            }
            catch (Exception e) { Log.Blad("akcja " + a, e); }
        }
        // ---------- tryb gry ----------
        TrybGry tryb; public TrybGry Tryb { get { return tryb; } } public bool TrwaSesja { get { return tryb != null && tryb.Etap != EtapGry.Koniec; } } readonly HashSet<uint> znane = new HashSet<uint>(); readonly Dictionary<uint, int> kandydaci = new Dictionary<uint, int>(); DateTime startTrybu = DateTime.MinValue;
        public Action<UstawieniaTrybuGry> ZmienTryb;   // tylko testy
        void Zasilanie_(object o, PowerModeChangedEventArgs e) { if (e.Mode == PowerModes.Suspend && TrwaSesja) tryb.Usypianie(); }
        public void Graj(bool dolacz)
        {
            if (TrwaSesja) { Log.Pisz("Graj: tryb gry już działa"); return; } if (StaryDziala()) { Log.Pisz("Graj: COD Godmode 2.0 jeszcze działa – dwa tryby gry naraz przeszkadzałyby sobie"); ikona.Pokaz(PaneleGry.Komunikat("stary", DateTime.Now, null), null, 10, SystemWin.GraNaWierzchu); return; } if ((DateTime.UtcNow - startTrybu).TotalSeconds < 5) return; startTrybu = DateTime.UtcNow; PodgladOkno.Schowaj(); PanelOkno.ZamknijOtwarty(); if (okno != null) okno.Zamknij(); Wczytaj(); Ustawienia uz = ust; TrybGry t = null; int pid; string prog; using (Process p = Process.GetCurrentProcess()) { pid = p.Id; prog = p.ProcessName; }
            UstawieniaTrybuGry u = new UstawieniaTrybuGry { Katalog = S.Katalog, FolderGry = S.Gra, Program = prog, Pid = pid, Ustawienia = uz, Platforma = pl, Pomocnik = Pom, Dolacz = dolacz, Starlink = File.Exists(Path.Combine(S.Lokalne, "starlink.txt")), Log = Log.Pisz, Historia = H };
            SesjaGry x = new SesjaGry(S, Log.Pisz, u, uz, pl, H); x.Benchmark = b => Task.Factory.StartNew(delegate { if (sesja == x) nowyBench = b; }, CancellationToken.None, TaskCreationOptions.None, okna); x.Zrodlo = () => t != null ? t.Wynik.Pomiar : null; x.Wentylatory = () => t.Przygotowanie.Stan != null && t.Przygotowanie.Stan.Wentylatory; sesja = x; nowyBench = null; u.PrzedGra = delegate { x.PrzedGra(() => t.GraDziala); }; u.Takt = x.Takt; u.PoSesji = x.PoGrze; u.PoWszystkim = delegate { x.NaKoniec(t.Wynik); if (x.Wynik != null) PelnyRaport(false, null); Task.Factory.StartNew(delegate { if (koniec || skrzynka == null) return; poSesji = DateTime.UtcNow; List<Powiadomienie> l; lock (x.Powiadomienia) { l = x.Powiadomienia.ToList(); x.Powiadomienia.Clear(); } skrzynka.ZTrybuGry(l); if (x.Wynik != null && FiltrPowiadomien.Wolno(ust, "raport", "info", DateTime.Now) == "ok") Powiadom("raport", "Raport sesji gotowy", "Kliknij, aby otworzyć raport ostatniej sesji.", "info", "pelny-raport"); }, CancellationToken.None, TaskCreationOptions.None, okna); }; u.Skan = delegate { if (uz.Wl("skanDzwiek")) SesjaGry.Dzwiek(); };
            u.Etap = e => Task.Factory.StartNew(() => EtapSesji(t, e), CancellationToken.None, TaskCreationOptions.None, okna); if (ZmienTryb != null) ZmienTryb(u); tryb = t = new TrybGry(System_, u); UruchomStraznika(pid); t.Start();
        }
        /// <summary>Poprzednik (COD Godmode 2.0) przy zegarze – wtedy to on prowadzi sesję.</summary>
        bool StaryDziala() { if (System_.GetType() != typeof(SystemGry)) return false; Mutex m; if (!Mutex.TryOpenExisting(@"Local\COD_Godmode_Zasobnik", out m)) return false; m.Dispose(); return true; }
        void UruchomStraznika(int pid) { if (System_.GetType() != typeof(SystemGry)) return; try { using (Process.Start(new ProcessStartInfo(Application.ExecutablePath, "--straznik " + pid + " --katalog \"" + S.Katalog + "\" --lokalne \"" + S.Lokalne + "\"") { UseShellExecute = false, CreateNoWindow = true })) { } } catch (System.ComponentModel.Win32Exception e) { Log.Blad("strażnik", e); } }
        void EtapSesji(TrybGry t, EtapGry e)
        {
            if (koniec || t != tryb) return; using (Process p = Process.GetCurrentProcess()) p.PriorityClass = e == EtapGry.WGrze ? ProcessPriorityClass.Idle : ProcessPriorityClass.BelowNormal; if (e == EtapGry.WGrze) SystemWin.OddajPamiec();   // w grze program schodzi do najniższego priorytetu
            if (e == EtapGry.CzekamNaGre && !t.Dolaczony) PanelStartu(t); if (e == EtapGry.Koniec) { PanelKonca(t); foreach (Procesy.P x in System_.Lista(SystemGry.Gra)) znane.Add(x.Id); otoczenie = null; sprO = DateTime.UtcNow.AddSeconds(25); } ikona.Odswiez();
        }
        // ---------- panele sesji ----------
        SesjaGry sesja; NowyBench nowyBench; public SesjaGry Sesja { get { return sesja; } } bool WGrze { get { return TrwaSesja && tryb.Etap == EtapGry.WGrze && tryb.Wynik.Pomiar != null; } }
        public ModelPanelu PanelGry() { return WGrze ? PaneleGry.NaZywo(sesja.NaZywo(tryb)) : null; } public string StanGry { get { return WGrze ? sesja.StanIkony : null; } } public string DymekGry { get { return WGrze ? "Steadyframe · " + sesja.Dymek(tryb) : null; } }
        /// <summary>Sprawdzenie i panel startowy idą obok uruchamiania gry – nie opóźniają jej.</summary>
        void PanelStartu(TrybGry t)
        {
            SesjaGry x = sesja; Ustawienia u = ust; Platforma p = pl; Task.Factory.StartNew(() => x.Start(u, p, komputer, t), CancellationToken.None, TaskCreationOptions.LongRunning, TaskScheduler.Default).ContinueWith(delegate(Task<ModelPanelu> w) { if (koniec) return; if (w.IsFaulted) { Log.Blad("panel startowy", w.Exception.InnerException); return; } if (t != tryb || t.Etap == EtapGry.Koniec || t.JestOkno) return; ikona.Pokaz(w.Result, null, 6, () => t.JestOkno); }, okna);
        }
        void PanelKonca(TrybGry t)
        {
            WynikSesji w = t.Wynik; Podsumowanie s = sesja.Wynik; if (w.Powod == KoniecGry.PrzedUspieniem) return; if (t.GraDziala && w.Awaria == null && w.Powod != KoniecGry.OknoZniknelo) { Log.Pisz("Panel końcowy pominięty – gra nadal działa"); return; }
            if (s == null) { if (w.Powod == KoniecGry.NieWystartowala || w.Powod == KoniecGry.Blad) ikona.Pokaz(PaneleGry.Komunikat(w.Powod == KoniecGry.Blad ? "blad" : "timeout", DateTime.Now, w.Blad), null, 8, SystemWin.GraNaWierzchu); return; } s.Przywrocone = t.Przygotowanie.Stan != null && (t.Przygotowanie.Stan.OneDrive || t.Przygotowanie.Stan.ICloud);
            PanelOkno o = ikona.Pokaz(PaneleGry.Koniec(new DanePaneluGry { S = s, ProgTemp = ust.Liczba("progTemp"), Wykres = DanePaneluGry.ZPunktow(s.Punkty) }), new[] { new Przycisk { T = "Raport sesji", Akcja = "raport", Glowny = true }, new Przycisk { T = "Udostępnij", Akcja = "karta", Opis = "Karta sesji (obrazek) – do schowka (Discord: Ctrl+V) i do folderu Obrazy" }, new Przycisk { T = "Dziennik sesji", Akcja = "dziennik" } }, Math.Max(6, ust.Liczba("panelKoniecSek")), SystemWin.GraNaWierzchu);
            o.Karta.KlikMeczu = x => { Log.Pisz("Panel końcowy: raport, mecz " + x.Nr + " (" + x.Od + ")"); o.Zamknij(null); PelnyRaport(true, Raport.Miejsce(s.Plik, x.Nr)); }; if (s.Minuty >= 20) { System.Windows.Forms.Timer kt = new System.Windows.Forms.Timer { Interval = 1000 }; kt.Tick += delegate { if (PanelOkno.Otwarty && !koniec) return; kt.Dispose(); if (koniec) return; try { KartaSesji(false); } catch (IOException e) { Log.Blad("karta sesji", e); } }; kt.Start(); }   /* rysowanie zajmuje wątek okien – dopiero po zniknięciu panelu */ if (ust.Wl("raportAuto")) PelnyRaport(true, null);
        }
        /// <summary>Gra uruchomiona bez „Graj” (np. ze Steama): gdy jej okno jest widoczne ok. 10 s, tryb gry dołącza sam.</summary>
        void Dolaczanie()
        {
            List<Procesy.P> p = System_.Lista(SystemGry.Gra); if (TrwaSesja) { foreach (Procesy.P x in p) znane.Add(x.Id); kandydaci.Clear(); return; } if (p.Count == 0) { kandydaci.Clear(); znane.Clear(); return; } if (p.All(x => znane.Contains(x.Id)) || StaryDziala()) return; HashSet<uint> z = new HashSet<uint>(System_.Okna(p.Select(x => x.Id)).Where(x => x.Widoczne && x.Tytul.Length > 0).Select(x => x.Pid));
            foreach (Procesy.P x in p.Where(q => !znane.Contains(q.Id))) { int n; if (!z.Contains(x.Id)) { kandydaci.Remove(x.Id); continue; } kandydaci.TryGetValue(x.Id, out n); kandydaci[x.Id] = n + 1; if (n + 1 >= 3) { Log.Pisz("Dołączenie: gra uruchomiona bez trybu gry – włączam tryb gry"); Graj(true); return; } }
        }
        // ---------- główne okno ----------
        OknoGlowne okno; public OknoGlowne Glowne { get { return okno; } } public bool PozaEkranem;   // PozaEkranem: tylko testy
        public void Okno(string strona)
        {
            if (gra && System_.Okna(System_.Lista(SystemGry.Gra).Select(x => x.Id)).Any(x => x.Widoczne && x.Tytul.Length > 0)) { Log.Pisz("Okno: gra działa – otworzę po zamknięciu gry"); return; } if (okno != null) { okno.Pokaz(strona); return; }
            okno = new OknoGlowne(Dane, Sygnatura, jezyk, wyglad, new Marka { Wersja = Wersja }, wyglad.Ruch && wyglad.Chroma > 0, AkcjaOkna, Log.Blad); okno.Zamkniete += delegate { okno = null; using (Process p = Process.GetCurrentProcess()) p.PriorityClass = ProcessPriorityClass.BelowNormal; SystemWin.SprzatajPoOknie(); };
            using (Process p = Process.GetCurrentProcess()) p.PriorityClass = ProcessPriorityClass.Normal; System.Windows.Forms.Integration.ElementHost.EnableModelessKeyboardInterop(okno.Win); okno.PozaEkranem = PozaEkranem; okno.NoweUstawienia = NoweUstawienia; okno.Pokaz(strona);
        }
        Historia H() { return new Historia(S.Katalog, PlikGry.Wczytaj(Path.Combine(S.Gra, "s.1.0.cod26.txt")), ust.TrybGry, DateTime.Now); }
        DaneOkna Dane() { string w = Path.Combine(S.Katalog, "COD_wzorzec.json"); return new DaneOkna { H = H(), G = Ocena(), Got = got, Ap = StanAutopilota.Wczytaj(S.Autopilot), U = ust, Wzorzec = File.Exists(w) ? File.ReadAllText(w) : "", GraDziala = gra }; }
        /// <summary>Od czego zależą strony – bez zmian strona wraca od razu, bez liczenia od nowa.</summary>
        string Sygnatura() { return string.Join("|", new[] { "historia_sesji.csv", "historia_meczow.csv", "historia_testow.csv", "historia_wersji.csv", "historia_diagnoza.csv", "historia_awarii.csv", "autopilot.json", "COD_wzorzec.json", "tryb_gry_ustawienia.json" }.Select(x => Path.Combine(S.Katalog, x)).Concat(new[] { Path.Combine(S.Gra, "s.1.0.cod26.txt") }).Select(x => File.GetLastWriteTimeUtc(x).Ticks.ToString(Liczby.IC))) + "|" + (got != null ? got.Czas.Ticks : 0) + "|" + ukryte.Count + "|" + gra; }
        void AkcjaOkna(string a, string p)
        {
            SterAutopilota s = new SterAutopilota(S.Katalog, H, Log.Pisz); if (a.StartsWith("ap-", StringComparison.Ordinal)) { if (System_.Dziala(SystemGry.Gra)) return; if (a == "ap-wlacz") s.Wlacz(true); else if (a == "ap-wstrzymaj") s.Wlacz(false); else s.Dozwolone(p, a == "ap-dodaj"); otoczenie = null; }
            else if (a == "discord") { ust.Dane["diagDiscord"] = p.Length > 0; ust.Zapisz(); Log.Pisz("Diagnoza Discorda: " + (p.Length > 0 ? "włączona" : "wyłączona")); } else if (a == "pelny-raport") PelnyRaport(true, null); else Akcja(a);
        }
        /// <summary>Raport HTML liczony obok, na niskim priorytecie; nigdy nad działającą grą. miejsce = od razu wskazany mecz.</summary>
        public Action<string> Otworz = p => Process.Start(p); readonly object raportBlok = new object();
        public Task PelnyRaport(bool otworz, string miejsce)
        {
            bool sl = File.Exists(Path.Combine(S.Lokalne, "starlink.txt")); string pr = got != null && !string.IsNullOrEmpty(got.Producent) ? got.Producent : "NVIDIA"; if (otworz) System_.PozwolNaFokus();
            return Task.Factory.StartNew(delegate
            {
                Thread.CurrentThread.Priority = ThreadPriority.BelowNormal; try { lock (raportBlok) { if (System_.Dziala(SystemGry.Gra) && !otworz) return; Stopwatch w = Stopwatch.StartNew(); new Raport { Katalog = S.Katalog, Komputer = komputer, Producent = pr, Starlink = sl, En = jezyk.En, H = H(), GraDziala = () => System_.Dziala(SystemGry.Gra), Log = Log.Pisz }.Zapisz(RaportHtml); Log.Pisz("Pełny raport gotowy (" + w.ElapsedMilliseconds + " ms)"); } }
                catch (Exception e) { Log.Blad("pełny raport", e); } if (!otworz) return; try { if (File.Exists(RaportHtml)) Otworz(Raport.Skok(RaportHtml, S.Lokalne, miejsce)); } catch (Exception e) { Log.Blad("otwarcie raportu", e); }
            }, CancellationToken.None, TaskCreationOptions.LongRunning, TaskScheduler.Default);
        }
        public string RaportHtml { get { return Path.Combine(Path.GetDirectoryName(S.Katalog) ?? "", "07_Call_of_Duty_MW4", "Raport_sesji_COD.html"); } }
        /// <summary>Karta ostatniej sesji: PNG w Obrazach (30 ostatnich), w schowku (Discord: Ctrl+V) i otwarta.</summary>
        public string KartaSesji(bool pokaz)
        {
            Historia h = new Historia(S.Katalog, PlikGry.Wczytaj(Path.Combine(S.Gra, "s.1.0.cod26.txt")), ust.TrybGry, DateTime.Now); DaneKarty d = DaneKarty.Z(h, null); if (d == null) return null; Directory.CreateDirectory(S.Karty); string p = Path.Combine(S.Karty, "Karta_sesji_" + d.Start.ToString("yyyy-MM-dd_HHmm", Liczby.IC) + ".png"); KartaSesjiObraz.Zapisz(KartaSesjiObraz.Rysuj(d, new Marka { Wersja = Wersja }, jezyk), p);
            foreach (string s in Directory.GetFiles(S.Karty, "Karta_sesji_*.png").OrderByDescending(x => x, StringComparer.OrdinalIgnoreCase).Skip(30)) File.Delete(s); if (!pokaz) return p; KartaSesjiObraz.DoSchowka(p); Log.Pisz("Karta sesji: " + Path.GetFileName(p) + " – w schowku"); Process.Start(p); return p;
        }
        public static string Wersja { get { Version v = typeof(Silnik).Assembly.GetName().Version; return v.Major + "." + v.Minor + (v.Build > 0 ? "." + v.Build : ""); } }
        public void Dispose() { koniec = true; SystemEvents.PowerModeChanged -= Zasilanie_; if (TrwaSesja) { tryb.Zakoncz(); tryb.Czekaj(60000); } if (okno != null) okno.Zamknij(); if (wid != null) wid.Dane(Widzet.Wylaczony(jezyk)); zegar.Dispose(); ikona.Dispose(); karta.Dispose(); }
    }

    public static class Start
    {
        static string Arg(string[] a, string n, string d) { int i = Array.IndexOf(a, n); return i >= 0 && i + 1 < a.Length ? a[i + 1] : d; }
        public static Sciezki Sciezki(string[] a) { string l = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData); string d = Komputer.Rej(@"HKEY_CURRENT_USER\Software\Steadyframe", "Dane") as string; if (string.IsNullOrEmpty(d) || !Directory.Exists(d)) d = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "dane"); string[] inne = { "--katalog", "--gra", "--lokalne", "--karty", "--nazwa" }; return new Sciezki { Argumenty = string.Concat(inne.Where(x => Array.IndexOf(a, x) >= 0).Select(x => " " + x + " \"" + Arg(a, x, "") + "\"")), Katalog = Arg(a, "--katalog", d), Gra = Arg(a, "--gra", Path.Combine(l, @"Activision\Call of Duty\players")), Lokalne = Arg(a, "--lokalne", Path.Combine(l, "COD_Godmode")), Karty = Arg(a, "--karty", Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyPictures), "Steadyframe")) }; }
        public static Pomocnik Pomocnik(Sciezki s, Dziennik log) { return new Pomocnik(Core.Pomocnik.KatalogSystemowy, Path.Combine(s.Lokalne, "pomocnik"), s.Katalog, log.Pisz); }
        /// <summary>Osobny, uśpiony egzemplarz na czas gry: gdy główny program zniknie bez sprzątania, przywraca wszystko.</summary>
        static int Straznik(Sciezki s, string pid)
        {
            try { using (Process ja = Process.GetCurrentProcess()) ja.PriorityClass = ProcessPriorityClass.Idle; using (Process p = Process.GetProcessById(int.Parse(pid))) while (!p.WaitForExit(30000)) if (!File.Exists(StanTrybuGry.Sciezka(s.Katalog))) return 0; } catch (ArgumentException) { } catch (FormatException) { return 1; } Thread.Sleep(3000);
            Dziennik log = new Dziennik(Path.Combine(s.Lokalne, "Steadyframe.log")); try { TrybGry.Posprzataj(new SystemGry(), s.Katalog, Pomocnik(s, log), log.Pisz); return 0; } catch (Exception e) { log.Blad("strażnik", e); return 1; }
        }
        [STAThread]
        public static int Main(string[] a)
        {
            Sciezki s = Sciezki(a); Kanal.Dopisek = Arg(a, "--nazwa", ""); int st = Array.IndexOf(a, "--straznik"); if (st >= 0 && st + 1 < a.Length) return Straznik(s, a[st + 1]); if (Array.IndexOf(a, "--zamknij") >= 0) return Instalacja.Zamknij(s); if (Array.IndexOf(a, "--przenies") >= 0) return Instalacja.Przenies(s, Arg(a, "--dolacz", ""), Array.IndexOf(a, "--z20") >= 0); if (Array.IndexOf(a, "--odinstaluj") >= 0) return Instalacja.Odinstaluj(s); string ak = Arg(a, "--akcja", "okno"); bool cicho = Array.IndexOf(a, "--cicho") >= 0, pierwszy; using (Mutex m = new Mutex(true, Kanal.Blokada, out pierwszy))
            {
                if (!pierwszy) { if (!cicho) { new SystemGry().PozwolNaFokus(); Kanal.Wyslij(ak); } return 0; } Dziennik log = new Dziennik(Path.Combine(s.Lokalne, "Steadyframe.log")); Application.EnableVisualStyles(); Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException); Application.ThreadException += delegate(object o, ThreadExceptionEventArgs e) { log.Blad("okna", e.Exception); };
                System.Windows.Threading.Dispatcher.CurrentDispatcher.UnhandledException += delegate(object o, System.Windows.Threading.DispatcherUnhandledExceptionEventArgs e) { log.Blad("panel", e.Exception); e.Handled = true; }; AppDomain.CurrentDomain.UnhandledException += delegate(object o, UnhandledExceptionEventArgs e) { Exception x = e.ExceptionObject as Exception; if (x != null) log.Blad("program", x); };
                SynchronizationContext.SetSynchronizationContext(new WindowsFormsSynchronizationContext()); using (Process p = Process.GetCurrentProcess()) p.PriorityClass = ProcessPriorityClass.BelowNormal; log.Pisz("START Steadyframe " + Silnik.Wersja); Directory.CreateDirectory(s.Katalog); SynchronizationContext kt = SynchronizationContext.Current; using (Silnik si = new Silnik(s, log)) using (new Kanal(x => kt.Post(delegate { log.Pisz("Z zewnątrz: " + x); si.Akcja(x); }, null))) { if (Array.IndexOf(a, "--akcja") >= 0) kt.Post(delegate { si.Akcja(ak); }, null); Application.Run(); } log.Pisz("KONIEC Steadyframe"); GC.KeepAlive(m); return 0;
            }
        }
    }
}
