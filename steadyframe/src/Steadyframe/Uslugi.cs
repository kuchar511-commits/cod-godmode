// Silnik, część druga: powiadomienia, aktualizacje, zgłoszenie problemu i widżet.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using Steadyframe.Core;
using Steadyframe.Okna;

namespace Steadyframe
{
    public sealed partial class Silnik
    {
        bool Prawdziwy { get { return System_.GetType() == typeof(SystemGry); } }   // false w testach: bez rejestru, sieci i powiadomień na ekranie
        // ---------- powiadomienia ----------
        SkrzynkaPowiadomien skrzynka; bool toast; string dymekAkcja; public Action<Powiadomienie, string> NaEkran; DateTime usl = DateTime.MinValue, startU = DateTime.UtcNow, poSesji = DateTime.MaxValue; readonly Dictionary<string, string> skroty = new Dictionary<string, string>();
        public void StartUslug()
        {
            if (NaEkran == null) NaEkran = Wyswietl; skrzynka = new SkrzynkaPowiadomien(S.Lokalne, () => ust, (p, r) => NaEkran(p, r), Log.Pisz, () => DateTime.Now); if (Prawdziwy) { try { string png = Path.Combine(S.Lokalne, "steadyframe_256.png"); if (!File.Exists(png)) { Directory.CreateDirectory(S.Lokalne); KartaSesjiObraz.Zapisz(Znak.Obraz(StanIkony.Dobrze, 256, false, true), png); } Toast.Rejestruj(png); toast = true; } catch (Exception e) { Log.Blad("powiadomienia Windows (zostają dymki ikony)", e); } }
            ikona.DymekKlik = delegate { if (dymekAkcja != null) Akcja(dymekAkcja); }; akt = Wydanie.Odczyt(PlikAkt); wid = new Widzet(!Prawdziwy ? TestSkorki : Kanal.Dopisek.Length > 0 ? null : Widzet.FolderSkorek(), S.Lokalne, Log.Pisz); try { wid.Aktualizuj(); } catch (Exception e) { Log.Blad("widżet", e); }
        }
        string SkrotAkcji(string a)
        {
            string p; if (skroty.TryGetValue(a, out p)) return p; if (Array.IndexOf(Kanal.Akcje, a) < 0) return null; string d = Path.Combine(S.Lokalne, "akcje"); Directory.CreateDirectory(d); p = Path.Combine(d, "Steadyframe " + a + ".lnk"); Skrot.Zapisz(p, Application.ExecutablePath, "--akcja " + a + S.Argumenty, "Steadyframe: przycisk w powiadomieniu"); return skroty[a] = new Uri(p).AbsoluteUri;
        }
        void Wyswietl(Powiadomienie p, string rodzaj)
        {
            string t = jezyk.Tr(p.Tytul), x = jezyk.Tr(p.Tekst); if (toast) try { Toast.Pokaz(FiltrPowiadomien.Xml(t, x, p.Stan, p.Akcja, FiltrPowiadomien.Przyciski(rodzaj, akt != null ? akt.Url : ""), SkrotAkcji, jezyk.Tr), rodzaj, false); Log.Pisz("Powiadomienie: " + p.Tytul + " – " + p.Tekst); return; } catch (Exception e) { toast = false; Log.Blad("powiadomienie Windows – dalej dymki ikony", e); }
            dymekAkcja = string.IsNullOrEmpty(p.Akcja) ? null : p.Akcja; ikona.Dymek(t, x, p.Stan); Log.Pisz("Powiadomienie (dymek): " + p.Tytul + " – " + p.Tekst);
        }
        void Powiadom(string rodzaj, string tytul, string tekst, string stan, string akcja) { skrzynka.Zwykle(new Powiadomienie { Tytul = tytul, Tekst = tekst, Stan = stan, Akcja = akcja }, rodzaj); }
        void PowiadomieniaSprawdzenia()
        {
            if (WylaczPowiadomienia) return; Historia h = H(); foreach (KeyValuePair<string, Powiadomienie> x in FiltrPowiadomien.PoSprawdzeniu(got, got.MaBench ? Benchmarki.PoZmianie(h) : null, DateTime.Now)) skrzynka.Raz(x.Key, x.Value);
            DateTime pon = FiltrPowiadomien.TydzienTeraz(DateTime.Now); string k = "tydz:" + pon.ToString("yyyy-MM-dd", Liczby.IC); if (!skrzynka.Bylo(k)) { bool biezacy = pon.AddDays(7) > DateTime.Now; if (!skrzynka.BylPrzedrostek("tydz:") && !biezacy) skrzynka.Zapamietaj(k); else { PodsumowanieTygodnia t = h.TydzienOd(pon); if (string.IsNullOrEmpty(t.Tytul)) skrzynka.Zapamietaj(k); else skrzynka.Raz(k, new Powiadomienie { Tytul = t.Tytul, Tekst = t.Tekst, Akcja = "tygodnie" }); } }
            if (DateTime.UtcNow > poSesji) { poSesji = DateTime.MaxValue; if (got.Roznice.Count > 0 && !WGrze) { Log.Pisz("Po sesji: zmienione ustawienia gry (" + got.Roznice.Count + ") – panel z pytaniem"); ikona.PokazPanel(); } }   // Popraw teraz albo Zapisz jako wzorzec
        }
        public bool WylaczPowiadomienia; public void PoZapisieTest() { PoZapisie(); }   // tylko testy

        bool znak; /// <summary>Wersja, która po instalacji nie uruchomiła się poprawnie i została wycofana przez instalator; sama nie zainstaluje się ponownie.</summary>
        string Wycofana { get { string p = Path.Combine(S.Lokalne, "wycofana.txt"); try { return File.Exists(p) ? File.ReadAllText(p).Trim() : ""; } catch (IOException) { return ""; } } } bool BylaWycofana(string w) { string x = Wycofana; return x.Length > 0 && !string.IsNullOrEmpty(w) && !Aktualizacje.Nowsza(x, w) && !Aktualizacje.Nowsza(w, x); }   // „2.8” i „2.8.0” to ta sama wersja
        /// <summary>Raz na sekundę z zegara programu.</summary>
        void TaktUslug(DateTime t)
        {
            if (!znak && (t - startU).TotalSeconds >= 4) { znak = true; try { Directory.CreateDirectory(S.Lokalne); File.WriteAllText(Path.Combine(S.Lokalne, "uruchomiona.txt"), Wersja); } catch (IOException e) { Log.Blad("znak uruchomienia", e); } catch (UnauthorizedAccessException e) { Log.Blad("znak uruchomienia", e); } }   // instalator czeka na ten plik; bez niego przywraca poprzednią wersję
            if (skrzynka == null) return; string a = wid.Klik(); if (a != null) { Log.Pisz("Widżet: " + a); Akcja(a); } if ((t - usl).TotalSeconds < 5) return; usl = t; if (wid.Jest) wid.Dane(Widzet.Tekst(got, Ocena(), HistoriaWidzetu(), TrwaSesja ? tryb.Wynik.Start == DateTime.MinValue ? DateTime.Now.ToString("HH:mm", Liczby.IC) : tryb.Wynik.Start.ToString("HH:mm", Liczby.IC) : null, jezyk));
            if (gra || TrwaSesja) return; skrzynka.PoCiszy(); if (!Prawdziwy) return; if ((t - startU).TotalSeconds >= 12) WynikInstalacji(); if (aktTrwa || (t - startU).TotalSeconds < 120) return; if ((ust.Wl("aktualizacjeAuto") || ust.Wl("aktualizacjeSame")) && (t - aktSpr).TotalHours >= 24) SprawdzAktualizacje(false, false); else if (ust.Wl("aktualizacjeSame") && JestNowa) InstalujSama(t);
        }

        // ---------- widżet ----------
        /// <summary>Rainmeter jest, a skórki jeszcze nie ma – pozycja w menu ikony. Rainmetera program nie uruchamia.</summary>
        public bool MozeWidzet { get { return wid != null && wid.Mozna && !wid.Jest; } } void DodajWidzet() { if (!MozeWidzet) return; wid.Zapisz(); usl = DateTime.MinValue; Log.Pisz("Widżet: skórka zapisana w folderze Rainmetera"); Powiadom("widzet", "Widżet na pulpit", "Skórka jest gotowa – włącz ją w Rainmeterze: ikona Rainmetera → Skórki → Steadyframe → Status → Status.ini.", "info", ""); }
        Widzet wid; public string TestSkorki; Historia widH; long widO; Historia HistoriaWidzetu() { long c = File.GetLastWriteTimeUtc(Path.Combine(S.Katalog, "historia_sesji.csv")).Ticks ^ File.GetLastWriteTimeUtc(Path.Combine(S.Gra, "s.1.0.cod26.txt")).Ticks; if (widH == null || c != widO) { widH = H(); widO = c; } return widH; }

        // ---------- aktualizacje ----------
        Wydanie akt; bool aktTrwa; string aktBlad, aktRobi = ""; DateTime aktSpr = DateTime.MinValue; string PlikAkt { get { return Path.Combine(S.Lokalne, "aktualizacja.json"); } } string PlikWyniku { get { return Path.Combine(S.Lokalne, "aktualizacja_steadyframe.json"); } }
        bool JestNowa { get { return akt != null && Aktualizacje.Nowsza(akt.Wersja, Wersja); } }
        StanAktualizacji StanAkt()
        {
            StanAktualizacji s = new StanAktualizacji { Trwa = aktTrwa, Nowa = JestNowa ? akt.Wersja : "", Url = akt != null ? akt.Url : "" }; if (aktTrwa) s.T = aktRobi; else if (JestNowa) { s.T = "Dostępna wersja " + akt.Wersja + " (zainstalowana " + Wersja + ")"; s.O = aktBlad ?? Aktualizacje.OpisKrotki(akt.Opis, 300, jezyk.En); } else if (aktBlad != null) { s.T = "Wersja " + Wersja + " · nie udało się sprawdzić"; s.O = aktBlad; }
            else if (akt != null) s.T = "Masz najnowszą wersję " + Wersja + (akt.Czas > DateTime.MinValue ? " · sprawdzono " + akt.Czas.ToString("dd.MM HH:mm", Liczby.IC) : ""); else s.T = "Wersja " + Wersja + " · jeszcze nie sprawdzano"; return s;
        }
        void WTle<T>(string co, Func<T> praca, Action<T> gotowe, Action<string> blad)
        {
            aktTrwa = true; aktRobi = co; aktBlad = null; if (okno != null && okno.Ustawienia != null) okno.Ustawienia.OdswiezAktualizacje(); Task.Factory.StartNew(praca).ContinueWith(delegate(Task<T> t)
            {
                aktTrwa = false; if (koniec) return; try { if (t.IsFaulted) { Exception e = t.Exception.InnerException; aktBlad = e is BladAktualizacji ? e.Message : e.GetType().Name + " – " + e.Message; Log.Pisz("Aktualizacje: " + aktBlad); blad(aktBlad); } else gotowe(t.Result); } catch (Exception e) { Log.Blad("aktualizacje", e); } if (okno != null && okno.Ustawienia != null) okno.Ustawienia.OdswiezAktualizacje();
            }, okna);
        }
        /// <summary>reczne: wynik pokazuje powiadomienie; instaluj: od razu pobranie i instalacja nowszej wersji.</summary>
        public void SprawdzAktualizacje(bool reczne, bool instaluj)
        {
            if (aktTrwa) return; aktSpr = DateTime.UtcNow; WTle("Sprawdzam GitHub…", Aktualizacje.Sprawdz, delegate(Wydanie w)
            {
                akt = w; Directory.CreateDirectory(S.Lokalne); Pliki.ZapiszBezpiecznie(PlikAkt, w.Zapis(), false); Log.Pisz("Aktualizacje: " + (JestNowa ? "dostępna " + w.Wersja + " (zainstalowana " + Wersja + ")" : "najnowsza wersja " + w.Wersja + " – zainstalowana " + Wersja)); if (instaluj && JestNowa) { Instaluj(); return; }
                if (JestNowa) { if (!reczne && BylaWycofana(w.Wersja)) return; if (!reczne && ust.Wl("aktualizacjeSame") && !WeryfikujProbe(skrzynka.Kiedy("sama:" + w.Wersja), DateTime.Now)) return;   /* zainstaluje się sama */ if (!reczne && okno != null && okno.Strona == "Ustawienia") return; string k = "program:" + w.Wersja; DateTime? b = skrzynka.Kiedy(k); if (!reczne && ((b.HasValue && (DateTime.Now - b.Value).TotalHours < 20) || FiltrPowiadomien.Wolno(ust, "program", "info", DateTime.Now) != "ok")) return; skrzynka.Zapamietaj(k); Powiadom("program", "Steadyframe " + w.Wersja + " jest dostępny", Aktualizacje.OpisKrotki(w.Opis, 180, jezyk.En) + " Zainstalowana: " + Wersja + ".", "info", "aktinfo"); }
                else if (reczne) Powiadom("programok", "Steadyframe jest aktualny", "Masz najnowszą wersję " + Wersja + ".", "info", "");
            }, delegate(string b) { aktSpr = DateTime.UtcNow.AddHours(-23); if (reczne) Powiadom("programblad", instaluj ? "Aktualizacja nie powiodła się" : "Aktualizacje Steadyframe", (instaluj ? "" : "Nie udało się sprawdzić: ") + b + ".", "warn", ""); });
        }
        /// <summary>„Instaluj nowe wersje automatycznie”: tylko poza grą, przy zamkniętych oknach programu i najwyżej jedna próba danej wersji na 20 godzin.</summary>
        DateTime samaOd = DateTime.MinValue;
        void InstalujSama(DateTime t)
        {
            if (t < samaOd || okno != null || PanelOkno.Otwarty) return; samaOd = t.AddMinutes(10); if (BylaWycofana(akt.Wersja)) return;   // ponowna próba także po braku sieci
            if (WeryfikujProbe(skrzynka.Kiedy("sama:" + akt.Wersja), DateTime.Now)) return;
            if ((t - aktSpr).TotalMinutes > 25) { SprawdzAktualizacje(false, false); return; }   // najpierw świeże dane wydania
            skrzynka.Zapamietaj("sama:" + akt.Wersja); Log.Pisz("Aktualizacje: automatyczna instalacja " + akt.Wersja); Instaluj();
        }
        /// <summary>Czy ta wersja była już próbowana w ostatnich 20 godzinach.</summary>
        public static bool WeryfikujProbe(DateTime? bylo, DateTime teraz) { return bylo.HasValue && (teraz - bylo.Value).TotalHours < 20; }
        /// <summary>Pobranie, kontrola pliku i cicha instalacja; instalator sam zamyka ten program i uruchamia nową wersję.</summary>
        DateTime instOd = DateTime.MinValue;   // instalator już działa – druga próba w tym czasie nie ma sensu
        public void Instaluj()
        {
            if ((DateTime.UtcNow - instOd).TotalMinutes < 3) return; if (gra || TrwaSesja) { Powiadom("programblad", "Aktualizacja poczeka", "Zainstaluj ją po zamknięciu gry.", "info", ""); return; } if (!JestNowa || (DateTime.UtcNow - aktSpr).TotalMinutes > 30) { SprawdzAktualizacje(true, true); return; } Wydanie w = akt; WTle("Pobieram " + w.Wersja + "…", () => Aktualizacje.Pobierz(w, Path.Combine(S.Lokalne, "aktualizacja")), delegate(string p)
            {
                if (gra || TrwaSesja) { Powiadom("programblad", "Aktualizacja poczeka", "Zainstaluj ją po zamknięciu gry.", "info", ""); return; } JObj j = new JObj(); j["z"] = Wersja; j["na"] = w.Wersja; Pliki.ZapiszBezpiecznie(PlikWyniku, Json.Zapisz(j), false); Log.Pisz("Aktualizacje: instaluję " + w.Wersja + " (z " + Wersja + ") – ikona wróci po instalacji"); instOd = DateTime.UtcNow; skrzynka.Zapamietaj("sama:" + w.Wersja); using (Process.Start(new ProcessStartInfo(p, "/S") { UseShellExecute = false })) { }
            }, b => Powiadom("programblad", "Aktualizacja nie powiodła się", b + " – Steadyframe działa dalej w wersji " + Wersja + ".", "warn", ""));
        }
        void WynikInstalacji()
        {
            if (!File.Exists(PlikWyniku)) return; if ((DateTime.Now - File.GetLastWriteTime(PlikWyniku)).TotalMinutes < 3 && aktTrwa) return; JObj j; try { j = Json.Obiekt(File.ReadAllText(PlikWyniku)); } catch (FormatException) { File.Delete(PlikWyniku); return; } string z = j.T("z"), na = j.T("na"); if (z == Wersja && (DateTime.Now - File.GetLastWriteTime(PlikWyniku)).TotalMinutes < 3) return;   // instalator jeszcze pracuje
            File.Delete(PlikWyniku); string d = Path.Combine(S.Lokalne, "aktualizacja"); try { if (Directory.Exists(d)) Directory.Delete(d, true); } catch (IOException) { } catch (UnauthorizedAccessException) { } if (z != Wersja) { Log.Pisz("Aktualizacje: zainstalowano " + Wersja + " (było " + z + ")"); Powiadom("programinfo", "Zaktualizowano do " + Wersja, "Steadyframe " + z + " → " + Wersja + ". " + (akt != null ? Aktualizacje.OpisKrotki(akt.Opis, 150, jezyk.En) : ""), "info", ""); } else if (BylaWycofana(na)) { Log.Pisz("Aktualizacje: wersja " + na + " nie uruchomiła się poprawnie – przywrócona " + Wersja); Powiadom("programblad", "Aktualizacja wycofana", "Nowa wersja nie uruchomiła się poprawnie. Działa poprzednia: " + Wersja + ".", "warn", ""); } else { Log.Pisz("Aktualizacje: instalacja " + na + " nieudana"); Powiadom("programblad", "Aktualizacja nie powiodła się", "Działa wersja " + Wersja + ".", "warn", ""); }
        }

        // ---------- zgłoszenie problemu ----------
        void ZglosProblem()
        {
            string d = Zgloszenie.Tekst(Wersja, S.Katalog, S.Lokalne, pl, ust.Dane.T("platforma"), jezyk.En, got); try { Clipboard.SetText(d); } catch (System.Runtime.InteropServices.ExternalException) { } System_.PozwolNaFokus(); Otworz(Zgloszenie.Adres(d)); Log.Pisz("Zgłoszenie problemu: formularz na GitHubie otwarty (diagnostyka w schowku)");
            Powiadom("zglos", "Zgłoś problem", "Formularz na GitHubie ma już diagnostykę (bez danych osobistych) – opisz, co się stało, i wyślij. Diagnostyka jest też w schowku.", "info", "");
        }
    }
}
