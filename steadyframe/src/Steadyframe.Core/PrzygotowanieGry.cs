// Start i koniec trybu gry: co zamknąć i przełączyć na czas gry i jak to przywrócić – także po awarii programu albo komputera.
// Zasada: najpierw zapis w pliku stanu, potem zmiana. Przerwanie w dowolnym miejscu nie zostawia niczego bez śladu.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;

namespace Steadyframe.Core
{
    /// <summary>Plik stanu (Graj_COD.stan.json, te same pola co w 2.0): istnieje tylko w trakcie trybu gry.</summary>
    public sealed class StanTrybuGry
    {
        public DateTime Start; public int Pid; public string Program = ""; public bool OneDrive, ICloud, Telefon, Wentylatory, Pomocnik; public string Legion = "", Zasilanie = ""; public List<ProgramWTle> Programy = new List<ProgramWTle>();
        public static string Sciezka(string katalog) { return Path.Combine(katalog, "Graj_COD.stan.json"); }
        public static StanTrybuGry Wczytaj(string katalog)
        {
            string p = Sciezka(katalog); if (!File.Exists(p)) return null; JObj j; try { j = Json.Obiekt(File.ReadAllText(p)); } catch (FormatException) { return null; } catch (IOException) { return null; } DateTime t; if (!DateTime.TryParseExact(j.T("start"), "s", Liczby.IC, System.Globalization.DateTimeStyles.None, out t)) return null; JObj o = j.O("opt") ?? new JObj();
            return new StanTrybuGry { Start = t, Pid = (int)(j.L("pid") ?? 0), Program = j.T("program"), OneDrive = j.B("oneDrive"), ICloud = j.B("iCloud"), Telefon = j.B("phone"), Wentylatory = j.B("chlodzenie"), Pomocnik = j.B("pomocnik"), Legion = o.T("legion"), Zasilanie = o.T("zasilanie"), Programy = j.Lista("programy").OfType<JObj>().Where(x => x.T("nazwa").Length > 0).Select(x => new ProgramWTle { Nazwa = x.T("nazwa"), Uruchom = x.T("uruchom") }).ToList() };
        }
        public void Zapisz(string katalog)
        {
            JObj j = new JObj(), o = new JObj(); j["start"] = Start.ToString("s", Liczby.IC); j["pid"] = (double)Pid; j["program"] = Program; j["oneDrive"] = OneDrive; j["iCloud"] = ICloud; j["phone"] = Telefon; j["programy"] = Programy.Select(x => { JObj q = new JObj(); q["nazwa"] = x.Nazwa; q["uruchom"] = x.Uruchom; return (object)q; }).ToList(); j["chlodzenie"] = Wentylatory; j["pomocnik"] = Pomocnik; if (Legion.Length > 0) o["legion"] = Legion; if (Zasilanie.Length > 0) o["zasilanie"] = Zasilanie; j["opt"] = o; Pliki.ZapiszBezpiecznie(Sciezka(katalog), Json.Zapisz(j), false);
        }
        public static void Usun(string katalog) { File.Delete(Sciezka(katalog)); }
    }

    public sealed class ProcesTla { public uint Pid, Pop; public long Start; public string Nazwa = ""; public bool E; }

    public sealed class PrzygotowanieGry
    {
        const string ICloudApp = @"shell:AppsFolder\AppleInc.iCloud_nzyj5cx40ttqa!iCloudDrive";   // uruchamia całe iCloud w tle; samo „!iCloud” otwiera okno
        static readonly string[] DoOszczednych = { "steamwebhelper", "SteelSeriesGG", "SteelSeriesGGEZ", "SteelSeriesGGClient", "SteelSeriesEngine", "SteelSeriesPrism", "MSIAfterburner", "Lenovo Legion Toolkit", "LenovoLegionToolkit", "iCloudHome", "iCloudServices", "iCloudDrive", "iCloudPhotos", "iCloudChrome", "msedgewebview2", "wallpaper64", "wallpaper32", "now-playing", "SearchHost", "Widgets", "WidgetService", "PhoneExperienceHost", "TranslucentTB", "Rainmeter", "GoogleDriveFS" };
        readonly SystemGry s; readonly string katalog; readonly Action<string> log; readonly Action<int> spij; readonly Pomocnik pomocnik; readonly List<ProcesTla> tlo = new List<ProcesTla>(); readonly HashSet<uint> wlasne = new HashSet<uint>(); bool przypinaj, oszczedzaj; int powroty; public StanTrybuGry Stan;
        public PrzygotowanieGry(SystemGry system, string kat, Pomocnik pom, Action<string> dziennik, Action<int> czekaj) { s = system; katalog = kat; pomocnik = pom; log = dziennik; spij = czekaj; }
        string PlikTla { get { return Path.Combine(katalog, "tlo_oszczedne.json"); } }
        void Czesc(string n, Action a) { try { a(); } catch (Exception e) { log(n + ": " + e.Message); } }   // jedna nieudana część nie zatrzymuje reszty
        bool Zniknie(string[] n, int ms) { for (int i = 0; i < ms; i += 250) { if (!s.Dziala(n)) return true; spij(250); } return !s.Dziala(n); }

        // ---------- przed grą ----------
        /// <summary>poprz: stan przerwanej sesji – po tej grze wraca też to, co wyłączyła tamta.</summary>
        public void Start(Ustawienia u, List<ProgramWTle> programy, StanTrybuGry poprz, int pid, string program)
        {
            Stan = new StanTrybuGry { Start = s.Teraz, Pid = pid, Program = program }; StanTrybuGry p = poprz ?? new StanTrybuGry(); Stan.Legion = p.Legion; Stan.Zasilanie = p.Zasilanie; Stan.Programy.AddRange(p.Programy); Stan.Wentylatory = p.Wentylatory; Stan.OneDrive = s.Dziala("OneDrive") || p.OneDrive; Stan.ICloud = s.Dziala("iCloudDrive", "iCloudPhotos") || p.ICloud; Stan.Telefon = s.Dziala("PhoneExperienceHost"); Stan.Zapisz(katalog);
            if (poprz != null && (p.OneDrive || p.ICloud || p.Programy.Count > 0)) log("Po przerwanej sesji przywrócę po grze: " + string.Join(", ", new[] { p.OneDrive ? "OneDrive" : null, p.ICloud ? "iCloud" : null }.Where(x => x != null).Concat(p.Programy.Select(x => x.Nazwa))));
            Czesc("OneDrive", ZamknijOneDrive); Czesc("iCloud", delegate { if (!s.Dziala("iCloudDrive", "iCloudPhotos")) return; s.Zakoncz(s.NazwyOd("iCloud")); log("iCloud: zamknięty"); }); Czesc("Łącze z telefonem", delegate { if (!Stan.Telefon) return; s.Zakoncz("PhoneExperienceHost"); log("Łącze z telefonem: zamknięte"); });
            Czesc("Programy w tle", delegate { ZamknijProgramy(programy); });
            if (u.Wl("wentylatoryMax")) Czesc("Chłodzenie", delegate { Stan.Wentylatory = true; Stan.Zapisz(katalog); if (s.LegionAkcja("COD-Wentylatory-MAX")) log("Chłodzenie: wentylatory na maksimum (czas gry)"); else { Stan.Wentylatory = p.Wentylatory; log("Chłodzenie: szybka akcja COD-Wentylatory-MAX niedostępna"); } });
            Czesc("Pomocnik systemowy", delegate { PomocnikStart(u, poprz != null); }); Czesc("Optymalizacja", delegate { Optymalizuj(u); }); oszczedzaj = u.Wl("optTlo"); przypinaj = u.Wl("optTloE"); if (oszczedzaj) Czesc("Programy w tle (tryb wydajności)", delegate { TloOszczedne(true); }); Stan.Zapisz(katalog);
        }
        void ZamknijOneDrive()
        {
            if (!s.Dziala("OneDrive")) return; s.Uruchom_(s.OneDrive(), "/shutdown"); log("OneDrive: zamknięty"); Zniknie(new[] { "OneDrive" }, 3000); if (s.Dziala("OneDrive.Sync.Service")) { s.Zakoncz("OneDrive.Sync.Service"); log("OneDrive: silnik synchronizacji (OneDrive.Sync.Service) zamknięty"); }
            if (s.Dziala("FileCoAuth")) { s.Zakoncz("FileCoAuth"); log("OneDrive: pomocnik FileCoAuth zamknięty (potrafi w trakcie gry uruchomić OneDrive ponownie)"); }
        }
        void ZamknijProgramy(List<ProgramWTle> l)
        {
            int nowe = 0; List<ProgramWTle> cel = new List<ProgramWTle>(); foreach (ProgramWTle p in l.Where(x => x.Zamykaj && x.Proces.Length > 0))   // tylko program z otwartym oknem; działający wyłącznie w tle zostaje
            {
                List<OknoProgramu> o = s.Okna(s.Lista(p.Proces).Select(x => x.Id)).Where(x => x.Widoczne && x.Tytul.Length > 0).ToList(); if (o.Count == 0) continue; cel.Add(p); Stan.Programy.RemoveAll(x => x.Nazwa == p.Nazwa); Stan.Programy.Insert(nowe++, new ProgramWTle { Nazwa = p.Nazwa, Uruchom = p.Uruchom }); Stan.Zapisz(katalog); foreach (OknoProgramu x in o) s.ZamknijOkno(x);
            }
            if (cel.Count == 0) return; Zniknie(cel.Select(x => x.Proces).ToArray(), 5000); foreach (ProgramWTle p in cel) { if (s.Dziala(p.Proces)) { s.Zakoncz(p.Proces); log("Programy w tle: " + p.Nazwa + " nie zamknął się sam w 5 s – zamknięty siłą"); } log("Programy w tle: " + p.Nazwa + " zamknięty na czas gry"); }
        }
        bool Aktywna() { JObj j = pomocnik.Stan(), q = j != null ? j.O("sesja") : null; return q != null && q.B("aktywna"); }
        void PomocnikStart(Ustawienia u, bool poPrzerwanej)
        {
            JObj st = pomocnik.Stan(); if (st == null) return; if (poPrzerwanej && Aktywna() && pomocnik.Popros("sesja-koniec", null)) for (int i = 0; i < 24; i++) { spij(500); if (!Aktywna()) { spij(700); log("Pomocnik systemowy: cofnięte zmiany, które zostały po przerwanej sesji"); break; } }
            bool se = u.Wl("sysSesja"), wi = u.Wl("sysWifi"), t = u.Wl("optTlo"); if (!se && !wi) return; if ((st.L("wersja") ?? 0) < 2) { log("Pomocnik systemowy: stara wersja nie cofała zmian po grze – pominięty; zaktualizuj go w Ustawienia → System"); return; }
            JObj o = new JObj(); o["wu"] = se; o["indeks"] = se; o["wifi"] = wi; o["diag"] = se; o["tlo"] = t; o["tloE"] = t && u.Wl("optTloE"); Stan.Pomocnik = true; Stan.Zapisz(katalog); if (pomocnik.Popros("sesja-start", o)) log("Pomocnik systemowy: zmiany na czas gry (wg Ustawienia → System) – szczegóły w dzienniku ikony"); else Stan.Pomocnik = false;
        }
        void Optymalizuj(Ustawienia u)
        {
            if (u.Wl("optLegion") && s.Legion) { string b = s.LegionTryb(), st = Stan.Legion; if (b.Length > 0 && b != "godmode") { Stan.Legion = b; Stan.Zapisz(katalog); if (s.LegionUstaw("godmode")) log("Optymalizacja: Legion " + b + " -> tryb własny"); else { Stan.Legion = st; log("Optymalizacja: nie udało się przełączyć trybu Legion"); } } }   // Legion najpierw – potrafi sam zmienić zasilanie Windows
            if (u.Wl("optZasilanie")) { string b = s.ZasilanieTeraz(), st = Stan.Zasilanie; if (b.Length > 0 && b != Zasilanie.Najlepsza) { Stan.Zasilanie = b; Stan.Zapisz(katalog); if (s.ZasilanieUstaw(Zasilanie.Najlepsza)) log("Optymalizacja: zasilanie Windows " + Zasilanie.Nazwa(b) + " -> Najlepsza wydajność"); else { Stan.Zasilanie = st; log("Optymalizacja: nie udało się przełączyć zasilania Windows"); } } }
        }
        /// <summary>Tylko nowe procesy z listy; lista trafia do pliku, zanim gra ruszy dalej.</summary>
        void TloOszczedne(bool pierwszy)
        {
            HashSet<string> z = new HashSet<string>(tlo.Select(x => x.Pid + "|" + x.Start)); int n = tlo.Count; foreach (Procesy.P p in s.Lista(DoOszczednych)) { if (!z.Add(p.Id + "|" + p.Start.Ticks)) continue; uint pop = s.Eco(p.Id); if (pop == 0) continue; tlo.Add(new ProcesTla { Pid = p.Id, Start = p.Start.Ticks, Nazwa = System.Text.RegularExpressions.Regex.Replace(p.Nazwa, @"\.exe$", ""), Pop = pop, E = przypinaj && s.NaRdzenieE(p.Id) }); }
            if (tlo.Count != n) Pliki.ZapiszBezpiecznie(PlikTla, Json.Zapisz(tlo.Select(x => { JObj q = new JObj(); q["pid"] = (double)x.Pid; q["start"] = x.Start.ToString(Liczby.IC); q["nazwa"] = x.Nazwa; q["pop"] = (double)x.Pop; q["e"] = x.E; return (object)q; }).ToList()), false);
            if (pierwszy) log("Programy w tle: tryb wydajności Windows (rdzenie E" + (przypinaj ? ", przypięte: " + tlo.Count(x => x.E) : "") + ") na czas gry – " + tlo.Count + " proc.: " + Nazwy(tlo));
        }
        public static string Nazwy(IEnumerable<ProcesTla> l) { return string.Join(", ", l.GroupBy(x => x.Nazwa, StringComparer.OrdinalIgnoreCase).OrderBy(x => x.Key, StringComparer.CurrentCultureIgnoreCase).Select(x => x.Key + (x.Count() > 1 ? " ×" + x.Count() : ""))); }

        // ---------- w trakcie ----------
        /// <summary>Co minutę: nowe procesy na rdzenie oszczędne, także własne (program i PresentMon).</summary>
        public void Pilnuj() { if (oszczedzaj) Czesc("Programy w tle (tryb wydajności)", delegate { TloOszczedne(false); }); if (przypinaj && Stan != null) foreach (uint p in s.Lista(NazwaPomiaru).Select(x => x.Id).Concat(new[] { (uint)Stan.Pid })) if (!wlasne.Contains(p) && s.NaRdzenieE(p)) wlasne.Add(p); }
        public string NazwaPomiaru = "PresentMon-2.6.0-x64";
        /// <summary>OneDrive potrafi w trakcie gry wrócić sam – zamykany ponownie, wpis w dzienniku najwyżej 3 razy.</summary>
        public void PilnujOneDrive()
        {
            if (Stan == null || !Stan.OneDrive || !s.Dziala("OneDrive", "OneDrive.Sync.Service")) return; powroty++; if (s.Dziala("OneDrive")) s.Uruchom_(s.OneDrive(), "/shutdown"); Zniknie(new[] { "OneDrive" }, 3000); s.Zakoncz("OneDrive.Sync.Service", "FileCoAuth"); if (powroty <= 3) log("OneDrive: uruchomił się ponownie w trakcie gry – zamknięty" + (powroty == 3 ? " (kolejne powroty już bez wpisu)" : ""));
        }

        // ---------- po grze ----------
        /// <summary>Przywraca wszystko ze stanu; poAwarii = sprząta następne uruchomienie albo strażnik.</summary>
        public void Przywroc(StanTrybuGry x, bool poAwarii)
        {
            string kto = poAwarii ? "Strażnik: " : "";
            Czesc("OneDrive", delegate { if (!x.OneDrive || (poAwarii && s.Dziala("OneDrive"))) return; s.Uruchom_(s.OneDrive(), "/background"); log(kto + "OneDrive: przywrócony"); }); Czesc("iCloud", delegate { if (!x.ICloud) return; if (s.Dziala("iCloudDrive")) { if (!poAwarii) log("iCloud: już działa"); return; } s.Uruchom_("explorer.exe", ICloudApp); log(kto + "iCloud: przywrócony"); }); if (x.Telefon && !poAwarii) log("Łącze z telefonem: wznowi się samo");
            Czesc("Pomocnik systemowy", delegate { if (x.Pomocnik && pomocnik.Popros("sesja-koniec", null)) log(kto + "Pomocnik systemowy: prośba o cofnięcie zmian na czas gry wysłana – wynik w dzienniku ikony i pomocnika"); });
            Czesc("Legion", delegate { if (x.Legion.Length > 0 && s.LegionTryb() == "godmode" && s.LegionUstaw(x.Legion)) log(kto + "Optymalizacja: Legion z powrotem " + x.Legion); }); Czesc("Zasilanie", delegate { if (x.Zasilanie.Length > 0 && s.ZasilanieTeraz() == Zasilanie.Najlepsza && s.ZasilanieUstaw(x.Zasilanie)) log(kto + "Optymalizacja: zasilanie Windows z powrotem " + Zasilanie.Nazwa(x.Zasilanie)); });   // zmienione ręcznie w trakcie gry – zostaje
            foreach (uint p in wlasne) s.ZwolnijRdzenie(p); wlasne.Clear(); Czesc("Programy w tle (tryb wydajności)", delegate { ZwolnijTlo(kto); });
            foreach (ProgramWTle p in x.Programy.Where(q => q.Uruchom.Length > 0)) try { if (p.Uruchom.StartsWith("shell:", StringComparison.OrdinalIgnoreCase)) s.Uruchom_("explorer.exe", p.Uruchom); else s.Uruchom_(p.Uruchom, ""); log(kto + "Programy w tle: " + p.Nazwa + " przywrócony"); } catch (Exception e) { log(kto + "Programy w tle: " + p.Nazwa + " – nie udało się przywrócić (" + e.Message + ")"); }
            Czesc("Chłodzenie", delegate { if (x.Wentylatory) log(kto + (s.LegionAkcja("COD-Wentylatory-Auto") ? "Chłodzenie: wentylatory normalnie (krzywa Legion)" : "Chłodzenie: UWAGA – nie udało się wyłączyć wentylatorów MAX (wyłącz w Legion Toolkit)")); });
        }
        void ZwolnijTlo(string kto)
        {
            if (!File.Exists(PlikTla)) return; List<ProcesTla> l = tlo.Count > 0 ? tlo : new List<ProcesTla>(); if (l.Count == 0) { try { l = ((List<object>)Json.Czytaj(File.ReadAllText(PlikTla))).OfType<JObj>().Select(x => new ProcesTla { Pid = (uint)(x.L("pid") ?? 0), Start = long.Parse(x.T("start")), Nazwa = x.T("nazwa"), Pop = (uint)(x.L("pop") ?? 0), E = x.B("e") }).ToList(); } catch (FormatException) { File.Delete(PlikTla); return; } }
            HashSet<string> z = new HashSet<string>(s.Lista(l.Select(x => x.Nazwa).Distinct().ToArray()).Select(x => x.Id + "|" + x.Start.Ticks)); int n = 0; foreach (ProcesTla x in l) if (z.Contains(x.Pid + "|" + x.Start)) { if (x.E) s.ZwolnijRdzenie(x.Pid); if (s.BezEco(x.Pid, x.Pop)) n++; }   // numer procesu i czas startu – nigdy cudzy proces
            File.Delete(PlikTla); log(kto + "Programy w tle: tryb wydajności wyłączony – " + n + " z " + l.Count + " proc. (reszta zakończyła się w trakcie)"); tlo.Clear();
        }
    }
}
