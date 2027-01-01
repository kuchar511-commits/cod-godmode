// Strona Ustawienia głównego okna: dziesięć podstron, wyszukiwarka, zapis. Układ w zasobie ustawienia.xaml.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Security;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Data;
using System.Windows.Media;
using System.Windows.Threading;
using Steadyframe.Core;

namespace Steadyframe.Okna
{
    public sealed class StanAktualizacji { public string T = "", O = "", Nowa = "", Url = ""; public bool Trwa; }
    /// <summary>Skąd strona bierze dane i komu oddaje akcje.</summary>
    public sealed class SrodowiskoUstawien
    {
        public string Katalog, FolderGry, Komputer = "", Info = "", OpisPlatformy = "", TrybLegion = "", TrybZasilania = ""; public bool Legion, JakW20; public List<string> Glosniki = new List<string>(); public Pomocnik Pomocnik; public StartZWindows Start; public string[] Niegotowe = new string[0];
        public Func<string> StanWzorca = () => ""; public Func<bool> Wolne = () => true, Gra = () => false; public Func<StanAktualizacji> Akt = () => new StanAktualizacji(); public Func<string, string> Folder = f => null; public Func<List<ProgramWTle>> Otwarte = ProgramyWTle.Otwarte;
        /// <summary>Wzorzec: true = zapisz obecne ustawienia gry, false = przywróć; zwraca, czy się udało, i tekst wyniku.</summary>
        public Func<bool, KeyValuePair<bool, string>> Wzorzec = z => new KeyValuePair<bool, string>(false, ""); public Action<string> Akcja = a => { }, Log = t => { }; public Action PoZapisie = () => { }; public Action<string, Exception> Blad = (g, e) => { };
    }

    public sealed class OknoUstawienia
    {
        sealed class Krok { public double V, Min, Maks, Skok; public string J; public bool Godzina; public TextBlock Tb; public void Pokaz() { Tb.Text = Godzina ? ((int)V).ToString("00", Liczby.IC) + ":00" : V.ToString(Liczby.IC).Replace('.', ',') + " " + J; } }
        sealed class PozWzorca { public string S, K, V; public ComboBox Cb; } sealed class Traf { public string T, S; public FrameworkElement El; }
        static readonly string[][] Strony = { new[] { "Ogolne", "Ogólne" }, new[] { "Gra", "Tryb gry" }, new[] { "Wzorzec", "Ustawienia gry" }, new[] { "System", "System" }, new[] { "Pow", "Powiadomienia" }, new[] { "Prog", "Programy w tle" }, new[] { "Dzwiek", "Dźwięk" }, new[] { "Diag", "Diagnostyka i kopie" }, new[] { "Dodatki", "Dodatki" }, new[] { "Info", "O programie" } };
        static readonly string[] Pola = { "Wentylatory", "wentylatoryMax", "PodgladIkony", "podgladIkony", "RaportAuto", "raportAuto", "OptLegion", "optLegion", "OptZasilanie", "optZasilanie", "OptTlo", "optTlo", "OptSkan", "skanDzwiek", "OptTloE", "optTloE", "PowWazne", "powWazne", "CiszaNocna", "ciszaNocna", "Diagnostyka", "diagnostyka", "AktAuto", "aktualizacjeAuto", "AktSame", "aktualizacjeSame", "KopiaPo", "kopiaPoSesji", "ChromaRuch", "chromaRuch", "SysSesja", "sysSesja", "SysWifi", "sysWifi", "SysSiec", "sysSiec", "SysPriorytet", "sysPriorytet", "SysDefender", "sysDefender" }, Sys = { "SysSesja", "SysWifi", "SysSiec", "SysPriorytet", "SysDefender" }, Sekcje = { "gpu", "cpu", "siec", "system" };
        static readonly string[][] Wybory = { new[] { "panelTlo", "szklo", "TloDelikatne", "przejrzysty", "TloPrzejrzyste", "akryl", "TloAkryl" }, new[] { "jezyk", "auto", "JezykAuto", "pl", "JezykPl", "en", "JezykEn" }, new[] { "platforma", "auto", "PlatAuto", "steam", "PlatSteam", "battlenet", "PlatBnet", "xbox", "PlatXbox" }, new[] { "trybGry", "", "TrybRozne", "dmz", "TrybDmz", "wz", "TrybWz", "mp", "TrybMp" } };

        public readonly FrameworkElement El; readonly SrodowiskoUstawien s; readonly Jezyk j; readonly Action<int, bool> chroma; readonly Dictionary<string, Krok> kroki = new Dictionary<string, Krok>(); readonly List<ProgramWTle> programy; List<PozWzorca> wzorzec = new List<PozWzorca>(); readonly ListBox nav; readonly TextBox szukaj; readonly DispatcherTimer zegar; int navOst; bool poInstalacji, listaDoOdswiezenia; string kopiaFolder = "", profWynik, wzWynik, sysInfo, sygWzorca; DateTime instalacja;
        T E<T>(string n) where T : class { return El.FindName(n) as T; } Style St(string n) { return (Style)El.FindResource(n); } static Brush P(string h) { return Styl.P(h, Styl.Kolor(h).A); }
        bool Zazn(string n) { return E<ToggleButton>(n).IsChecked == true; } void Zazn(string n, bool v) { E<ToggleButton>(n).IsChecked = v; } void Widac(string n, bool v) { E<UIElement>(n).Visibility = v ? Visibility.Visible : Visibility.Collapsed; }
        void Klik(string n, Action a) { E<ButtonBase>(n).Click += delegate { try { a(); } catch (Exception e) { s.Blad("Ustawienia: " + n, e); } }; }
        static string Uklad() { using (Stream z = typeof(OknoUstawienia).Assembly.GetManifestResourceStream("ustawienia.xaml")) using (StreamReader r = new StreamReader(z)) return r.ReadToEnd(); }

        /// <summary>chroma(siła, ruch): podgląd obwódki na oknie bez zapisu.</summary>
        public OknoUstawienia(SrodowiskoUstawien sr, Jezyk jezyk, Marka mk, Action<int, bool> podgladChromy)
        {
            s = sr; j = jezyk; chroma = podgladChromy; Func<string, string> e = t => SecurityElement.Escape(j.Tr(t)); El = OknoKlocki.Parsuj(Uklad().Replace("%WL%", e("Włączone")).Replace("%WYL%", e("Wyłączone")).Replace("%NAZWA%", mk.Nazwa)); ((Border)El).Background = Brushes.Transparent; El.HorizontalAlignment = HorizontalAlignment.Left; Button zp = E<Button>("Zapisz"); zp.BorderBrush = P("#B4B9C1"); zp.Foreground = Brushes.Black; if (!s.JakW20) ((Grid)((Border)El).Child).RowDefinitions[1].Height = new GridLength(692);   // 2.0 zostawiało pusty pas pod „Zapisz”
            nav = E<ListBox>("Nav"); szukaj = E<TextBox>("Szukaj"); programy = ProgramyWTle.Wczytaj(s.Katalog); Ustawienia u = Wczytaj(); JObj w = EdycjaWzorca.Wczytaj(s.Katalog);
            // stan z pliku ustawień
            for (int i = 0; i < Pola.Length; i += 2) Zazn(Pola[i], u.Wl(Pola[i + 1])); foreach (string[] q in Wybory) { string v = u.Dane.T(q[0]).ToLowerInvariant(); int i = 1; for (int k = 1; k < q.Length; k += 2) if (q[k] == v) i = k; E<RadioButton>(q[i + 1]).IsChecked = true; }
            foreach (string k in Sekcje) Zazn("Pod_" + k, u.Dane.O("podgladSekcje").B(k)); foreach (string k in u.Dane.O("powiadomienia").Klucze) if (E<CheckBox>("Pow_" + k) != null) Zazn("Pow_" + k, u.Dane.O("powiadomienia").B(k)); Widac("PowRodzaje", !Zazn("PowWazne")); Klik("PowWazne", () => Widac("PowRodzaje", !Zazn("PowWazne")));
            NowyKrok(u, "PanelKoniecSek", 6, 60, 2, "s", false); NowyKrok(u, "ProgPing", 40, 250, 10, "ms", false); NowyKrok(u, "ProgTemp", 75, 95, 1, "°C", false); NowyKrok(u, "CiszaOd", 0, 23, 1, "", true); NowyKrok(u, "CiszaDo", 0, 23, 1, "", true); NowyKrok(u, "KopieIle", 2, 20, 1, "", false); NowyKrok(u, "PanelPrzezr", 0, 90, 5, "%", false);
            Slider cs = E<Slider>("ChromaSila"); cs.Value = u.Liczba("chromaSila"); TextBlock cp = E<TextBlock>("ChromaProc"); cp.Text = u.Liczba("chromaSila") + "%"; cs.ValueChanged += delegate { cp.Text = (int)cs.Value + "%"; chroma((int)cs.Value, Zazn("ChromaRuch")); }; Klik("ChromaRuch", () => chroma((int)cs.Value, Zazn("ChromaRuch")));
            bool zad = s.Start.JestZadanie; Zazn("Autostart", zad || s.Start.JestSkrot); Zazn("StartNatychmiast", zad); if (!s.Legion) { Widac("Wentylatory", false); E<TextBlock>("WentylatoryOpis").Text = "Wentylatory sterowane przez system (opcja „na maksimum” wymaga Lenovo Legion Toolkit)."; E<CheckBox>("OptLegion").IsEnabled = false; E<TextBlock>("OptLegionOpis").Text = "Wymaga Lenovo Legion Toolkit (laptopy Lenovo Legion) – na tym komputerze go nie ma."; }
            E<TextBlock>("PlatOpis").Text = s.OpisPlatformy; E<TextBlock>("OptStan").Text = OpisyUstawien.Optymalizacja(u, s.Legion, s.TrybLegion, s.TrybZasilania, j); E<TextBlock>("SysStraznik").Text = j.Tr(OpisyUstawien.Straznik(s.Katalog));
            E<Image>("LogoInfo").Source = mk.IkonaStanu != null ? mk.IkonaStanu("ok") : new DrawingImage(Znak.Ikona(StanIkony.Dobrze, 64, false, false)); E<ContentControl>("ZnakInfo").Content = new Viewbox { Height = 19, Stretch = Stretch.Uniform, Child = Styl.ZnakSlowny(mk) }; E<TextBlock>("Wersja").Text = "wersja " + mk.Wersja + " · " + s.Komputer + " · Call of Duty"; E<TextBlock>("InfoTekst").Text = s.Info; E<TextBlock>("Info").Text = "Kopie zmienianych plików trafiają do _kopie_zapasowe. Zmiany trybu gry działają od następnej sesji.";
            kopiaFolder = u.Dane.T("kopiaFolder"); Action kf = () => E<TextBlock>("KopiaFolderOpis").Text = kopiaFolder.Length > 0 ? kopiaFolder : KopiaHistorii.Domyslny(); kf(); Klik("KopiaWybierz", () => { string f = s.Folder(kopiaFolder.Length > 0 ? kopiaFolder : KopiaHistorii.Domyslny()); if (string.IsNullOrEmpty(f)) return; kopiaFolder = f; kf(); Zazn("KopiaPo", true); });
            Dzwiek(w); Programy(); Klik("Dodaj", Dodaj); Klik("Zapisz", () => Zapisz());
            // nawigacja i wyszukiwarka
            nav.SelectionChanged += delegate { ListBoxItem i = nav.SelectedItem as ListBoxItem; if (i == null) return; foreach (string[] q in Strony) Widac("Str_" + q[0], q[0] == (string)i.Tag); Widac("Str_Szukaj", false); E<ScrollViewer>("Tresc").ScrollToTop(); }; szukaj.TextChanged += delegate { Szukaj(); }; Klik("OptSystem", () => Strona("System"));
            foreach (string n in new[] { "OtworzDiag", "OtworzLog", "OtworzLogZ", "OtworzKopie", "OtworzFolder", "OtworzRaport", "OtworzRepo", "ZglosProblem", "TestPow", "SysLog", "AktSprawdz", "AktZainstaluj", "AktCoNowego" }) { string a = n; Klik(n, () => s.Akcja(a)); } foreach (string n in s.Niegotowe) E<Button>(n).IsEnabled = false;
            // wzorzec, profil grafiki, pomocnik
            Klik("ProfOpoznienie", () => Profil("opoznienie")); Klik("ProfBalans", () => Profil("balans")); Potwierdz("WzZapisz", () => Wz(true)); Potwierdz("WzPrzywroc", () => Wz(false)); Klik("SysInstaluj", () => { Instaluj(); System_(); }); Potwierdz("SysUsun", UsunPomocnika);
            Lista(); Odswiez(); Styl.Tlumacz(El, j); zegar = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(700) }; zegar.Tick += delegate { try { Odswiez(); } catch (Exception x) { s.Blad("Ustawienia: odświeżanie", x); } };
        }
        Ustawienia Wczytaj() { return Ustawienia.Wczytaj(Path.Combine(s.Katalog, "tryb_gry_ustawienia.json")); }
        /// <summary>Stan wzorca i pomocnika odświeża się tylko przy widocznej stronie.</summary>
        public void Widoczna(bool v) { if (v) { Odswiez(); zegar.Start(); } else zegar.Stop(); }
        public void Strona(string n) { szukaj.Text = ""; foreach (ListBoxItem i in nav.Items.OfType<ListBoxItem>()) if ((string)i.Tag == n) i.IsSelected = true; }
        /// <summary>Esc najpierw czyści wyszukiwarkę.</summary>
        public bool WyczyscSzukanie() { if (szukaj.Text.Length == 0) return false; szukaj.Text = ""; return true; }
        void Odswiez() { if (listaDoOdswiezenia) Lista(); StanWzorca(); StanProfilu(); System_(); StanAkt(); }

        // ---------- kontrolki ----------
        void NowyKrok(Ustawienia u, string n, double min, double maks, double skok, string jedn, bool godz)
        {
            string kl = n.Substring(0, 1).ToLowerInvariant() + n.Substring(1); TextBlock t = new TextBlock { MinWidth = 70, TextAlignment = TextAlignment.Center, VerticalAlignment = VerticalAlignment.Center, FontSize = 13, FontWeight = FontWeights.SemiBold, Foreground = Brushes.White }; Krok k = new Krok { V = Math.Max(min, Math.Min(maks, u.Liczba(kl))), Min = min, Maks = maks, Skok = skok, J = jedn, Godzina = godz, Tb = t }; kroki[kl] = k; k.Pokaz();
            Func<string, int, Button> b = (z, d) => { Button q = new Button { Style = St("Krok"), Content = z }; q.Click += delegate { k.V = k.Godzina ? (k.V + 24 + d) % 24 : Math.Max(k.Min, Math.Min(k.Maks, k.V + d * k.Skok)); k.Pokaz(); }; return q; }; StackPanel p = E<StackPanel>("Kr_" + n); p.Children.Add(b("−", -1)); p.Children.Add(t); p.Children.Add(b("+", 1));
        }
        void Potwierdz(string n, Action a) { Button b = E<Button>(n); string t = (string)b.Content; Potwierdzenie p = new Potwierdzenie(b, t, "Na pewno? Kliknij jeszcze raz", j); Klik(n, () => { if (!p.Zgoda()) return; b.Content = j.Tr(t); a(); }); }
        void Dzwiek(JObj w)
        {
            JObj a = w != null ? w.O("audio") : null; string t = a != null ? a.T("urzadzenie") : ""; Zazn("Mikrofon", a != null && a.B("domyslnyMikrofonWindows")); StackPanel p = E<StackPanel>("Audio"); bool jest = false; Func<string, string, bool, int> d = (n, tag, z) => p.Children.Add(new RadioButton { Content = n, GroupName = "au", Tag = tag, IsChecked = z });
            d("Bez zmian (dźwięk ustawiony w grze)", "", t.Length == 0); foreach (string g in s.Glosniki) { bool to = !jest && t.Length > 0 && g.IndexOf(t, StringComparison.OrdinalIgnoreCase) >= 0; jest |= to; d(g, to ? t : g, to); } if (t.Length > 0 && !jest) d(t + " (teraz niepodłączone)", t, true);   // obecny wybór zostaje w tej samej postaci (np. „Arctis”)
        }
        static T Kol<T>(T e, int k) where T : UIElement { Grid.SetColumn(e, k); return e; } static Grid Siatka(params GridLength[] k) { Grid g = new Grid(); foreach (GridLength l in k) g.ColumnDefinitions.Add(new ColumnDefinition { Width = l }); return g; } static readonly GridLength Gw = new GridLength(1, GridUnitType.Star);
        void Programy()
        {
            StackPanel l = E<StackPanel>("Programy"); l.Children.Clear(); foreach (ProgramWTle x in programy)
            {
                ProgramWTle p = x; Grid g = Siatka(GridLength.Auto, Gw, GridLength.Auto, GridLength.Auto); g.Children.Add(new TextBlock { Style = St("Ik"), Text = "\uE71D" }); StackPanel t = Kol(new StackPanel { VerticalAlignment = VerticalAlignment.Center }, 1); t.Children.Add(new TextBlock { Style = St("WTytul"), Text = p.Nazwa }); t.Children.Add(new TextBlock { Style = St("WOpis"), Text = p.Proces + ".exe" });
                CheckBox c = Kol(new CheckBox { IsChecked = p.Zamykaj, Margin = new Thickness(16, 0, 0, 0), ToolTip = j.Tr("Zamykaj na czas gry") }, 2); c.Click += delegate { p.Zamykaj = c.IsChecked == true; }; Button u = Kol(new Button { Style = St("Btn"), MinWidth = 0, Content = j.Tr("Usuń"), Margin = new Thickness(12, 0, 0, 0), VerticalAlignment = VerticalAlignment.Center }, 3); u.Click += delegate { programy.Remove(p); Programy(); };
                g.Children.Add(t); g.Children.Add(c); g.Children.Add(u); l.Children.Add(new Border { Style = St("Wiersz"), MinHeight = 56, Child = g });
            }
        }
        void Dodaj()
        {
            StackPanel o = E<StackPanel>("Otwarte"); o.Children.Clear(); List<ProgramWTle> l = s.Otwarte().Where(x => !programy.Any(q => string.Equals(q.Proces, x.Proces, StringComparison.OrdinalIgnoreCase))).ToList(); if (l.Count == 0) o.Children.Add(new TextBlock { Text = j.Tr("Brak innych otwartych programów z oknem."), Foreground = P("#9AFFFFFF") });
            foreach (ProgramWTle x in l) { ProgramWTle p = x; Button b = new Button { Style = St("Link"), HorizontalAlignment = HorizontalAlignment.Left, Margin = new Thickness(-6, 0, 0, 0), Content = "+ " + p.Nazwa + "  (" + p.Proces + ")" }; b.Click += delegate { programy.Add(p); Widac("Otwarte", false); Programy(); }; o.Children.Add(b); } Widac("Otwarte", true);
        }

        // ---------- wzorzec i profil ----------
        void Lista()
        {
            listaDoOdswiezenia = false; StackPanel l = E<StackPanel>("WzLista"); l.Children.Clear(); wzorzec = new List<PozWzorca>(); JObj w = EdycjaWzorca.Wczytaj(s.Katalog); if (w == null) { l.Children.Add(new TextBlock { Text = j.Tr("Brak wzorca – Graj nie pilnuje ustawień gry"), Style = St("Etyk") }); return; }
            Dictionary<string, OpisKlucza> op = EdycjaWzorca.Opisy(s.Katalog, s.FolderGry); foreach (KeyValuePair<string, KluczGry[]> kat in KluczeGry.Kategorie)
            {
                bool nagl = false; foreach (KluczGry k in kat.Value)
                {
                    JObj sek = w.O(k.Sekcja); if (sek == null || !sek.Ma(k.Klucz)) continue; if (!nagl) { nagl = true; l.Children.Add(new TextBlock { Text = j.Tr(kat.Key), Style = St("Grupa") }); } string v = sek.T(k.Klucz); OpisKlucza o; op.TryGetValue(k.Sekcja + "|" + k.Klucz, out o);
                    Grid g = Siatka(Gw, GridLength.Auto); StackPanel p = new StackPanel { VerticalAlignment = VerticalAlignment.Center, Margin = new Thickness(0, 0, 12, 0) }; TextBlock t = new TextBlock { Text = j.Tr(k.Nazwa), Style = St("WTytul"), ToolTip = k.Klucz }; p.Children.Add(t); if (o != null && !Ten(o.V, v)) p.Children.Add(new TextBlock { Text = j.Tr("w grze teraz") + ": " + j.Tr(KluczeGry.Wartosc(o.V)), FontSize = 11.5, FontFamily = t.FontFamily, Foreground = P("#FFFCE100") });   // inna wartość w grze teraz
                    ComboBox c = Kol(new ComboBox { Style = St("Lista"), VerticalAlignment = VerticalAlignment.Center }, 1); foreach (string x in EdycjaWzorca.Wartosci(k, o, v)) { ComboBoxItem i = new ComboBoxItem { Content = j.Tr(KluczeGry.Wartosc(x)), Tag = x }; c.Items.Add(i); if (Ten(x, v)) c.SelectedItem = i; } g.Children.Add(p); g.Children.Add(c); l.Children.Add(new Border { Style = St("Wiersz"), MinHeight = 56, Child = g }); wzorzec.Add(new PozWzorca { S = k.Sekcja, K = k.Klucz, V = v, Cb = c });
                }
            }
        }
        static bool Ten(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }
        void StanWzorca() { E<TextBlock>("WzStan").Text = j.Tr(s.StanWzorca()); Wynik("WzWynik", wzWynik); bool w = s.Wolne(); foreach (string n in new[] { "WzZapisz", "WzPrzywroc" }) E<Button>(n).IsEnabled = w; }
        void Wynik(string n, string t) { TextBlock b = E<TextBlock>(n); if (!string.IsNullOrEmpty(t)) b.Text = j.Tr(t); Widac(n, !string.IsNullOrEmpty(t)); }
        void Wz(bool zapisz) { wzWynik = s.Wzorzec(zapisz).Value; sygWzorca = null; Lista(); StanWzorca(); StanProfilu(); }
        void StanProfilu()   // czytane ponownie tylko po zmianie wzorca
        {
            string k = File.GetLastWriteTimeUtc(EdycjaWzorca.Plik(s.Katalog)).Ticks + "|" + profWynik; if (k == sygWzorca) return; sygWzorca = k; ProfilGrafiki p = EdycjaWzorca.Profil(s.Katalog); E<TextBlock>("ProfStan").Text = j.Tr(p != null ? "Profil grafiki: " + p.Nazwa + " (DLSS " + p.Dlss + ")" : "Brak trybu DLSS we wzorcu – najpierw zapisz ustawienia gry jako wzorzec");
            foreach (string[] q in new[] { new[] { "ProfOpoznienie", "opoznienie", "Opóźnienie" }, new[] { "ProfBalans", "balans", "Balans" } }) { Button b = E<Button>(q[0]); b.Content = (p != null && p.Id == q[1] ? "✓ " : "") + j.Tr(q[2]); b.IsEnabled = p != null; } Wynik("ProfWynik", profWynik);
        }
        void Profil(string id)
        {
            ProfilGrafiki p = EdycjaWzorca.Profil(s.Katalog); if (p != null && p.Id == id) profWynik = "Ten profil jest już ustawiony"; else if (!EdycjaWzorca.UstawProfil(s.Katalog, id, s.Log)) profWynik = "Błąd"; else { profWynik = "Zapisane – gra dostanie profil przy następnym Graj"; if (!s.Gra() && s.Wzorzec(false).Key) profWynik = "Zapisane i ustawione w grze"; Lista(); } sygWzorca = null; StanWzorca(); StanProfilu();
        }

        // ---------- System ----------
        void System_()
        {
            JObj p = s.Pomocnik.Stan(); int zr = s.Pomocnik.WersjaZrodla(); if (p != null && sysInfo != null && sysInfo.StartsWith("czekam", StringComparison.Ordinal)) { sysInfo = null; s.Log("Pomocnik: włączony (wersja " + p.T("wersja") + ")"); }
            if (poInstalacji) { if (p != null) { poInstalacji = false; JObj o = Pomocnik.Opcje(Wczytaj()); if (o.Klucze.Any(o.B)) s.Pomocnik.Popros("konfiguruj", o); } else if ((DateTime.UtcNow - instalacja).TotalMinutes > 10) poInstalacji = false; }   // funkcje na stałe zaznaczone wcześniej – bez drugiego Zapisz
            bool stary = p != null && (p.L("wersja") ?? 0) < zr; JObj se = p != null ? p.O("sesja") : null; string t = p == null ? "Pomocnik nie jest włączony – zaznacz funkcje poniżej i kliknij Zapisz (Windows poprosi raz o zgodę administratora)" : stary ? "Pomocnik włączony – jest nowsza wersja: kliknij Zaktualizuj pomocnika" : "Pomocnik włączony · bez okien zgody przy grze" + (se != null && se.B("aktywna") ? " · teraz aktywne zmiany na czas gry" : "");
            E<TextBlock>("SysStan").Text = j.Tr(t) + (sysInfo != null ? " · " + j.Tr(sysInfo) : ""); E<Button>("SysInstaluj").Content = j.Tr(p == null ? "Włącz pomocnika (zgoda administratora)" : "Zaktualizuj pomocnika (zgoda administratora)"); Widac("SysInstaluj", p == null || stary); Widac("SysUsun", p != null); Widac("SysLog", p != null);
        }
        bool Instaluj() { string b = s.Pomocnik.Instaluj(); sysInfo = b ?? "czekam na zgodę administratora…"; if (b != null) return false; poInstalacji = true; instalacja = DateTime.UtcNow; return true; }
        void UsunPomocnika()
        {
            if (s.Pomocnik.Popros("usun", null)) { sysInfo = "usuwam i cofam zmiany…"; Ustawienia u = Wczytaj(); foreach (string n in Sys) { u.Dane["s" + n.Substring(1)] = false; Zazn(n, false); } u.Zapisz(); s.PoZapisie(); } else sysInfo = "pomocnik nie odpowiada"; System_();
        }
        /// <summary>Odpowiedź pomocnika po usunięciu: informacja znika.</summary>
        public void PomocnikGotowy() { sysInfo = null; System_(); }
        public void OdswiezAktualizacje() { StanAkt(); }
        void StanAkt() { StanAktualizacji a = s.Akt(); E<TextBlock>("AktStan").Text = j.Tr(a.T); E<TextBlock>("AktOpis").Text = j.Tr(a.O); Widac("AktOpis", a.O.Length > 0); Widac("AktZainstaluj", a.Nowa.Length > 0 && !a.Trwa); E<Button>("AktZainstaluj").Content = j.Tr("Zainstaluj") + " " + a.Nowa; Widac("AktCoNowego", a.Url.Length > 0); if (!s.Niegotowe.Contains("AktSprawdz")) E<Button>("AktSprawdz").IsEnabled = !a.Trwa; }

        // ---------- wyszukiwarka ----------
        void Teksty(DependencyObject o, List<Traf> l, string str, Style[] st)
        {
            foreach (object c in LogicalTreeHelper.GetChildren(o)) { TextBlock t = c as TextBlock; RadioButton r = c as RadioButton; if (t != null) { if (t.Text.Length > 0 && st.Contains(t.Style)) l.Add(new Traf { T = t.Text, El = t, S = str }); } else if (r != null && r.Content is string && r.Visibility == Visibility.Visible) l.Add(new Traf { T = (string)r.Content, El = r, S = str }); DependencyObject d = c as DependencyObject; if (d != null) Teksty(d, l, str, st); }
        }
        void Szukaj()
        {
            string q = szukaj.Text.Trim(); Widac("SzukajPodp", q.Length == 0); StackPanel str = E<StackPanel>("Str_Szukaj"), wy = E<StackPanel>("SzukajWyniki"); if (q.Length < 2) { if (str.Visibility == Visibility.Visible) { Widac("Str_Szukaj", false); int i = navOst; nav.SelectedIndex = -1; nav.SelectedIndex = i; } return; }
            if (nav.SelectedIndex >= 0) navOst = nav.SelectedIndex; List<Traf> l = new List<Traf>(); Style[] st = { St("WTytul"), St("Grupa"), St("Etyk") }; foreach (string[] n in Strony) Teksty(E<StackPanel>("Str_" + n[0]), l, n[0], st); l = l.Where(x => x.T.IndexOf(q, StringComparison.CurrentCultureIgnoreCase) >= 0).Take(40).ToList(); wy.Children.Clear();
            foreach (Traf x in l)
            {
                Traf t = x; StackPanel p = new StackPanel(); p.Children.Add(new TextBlock { Text = t.T, FontSize = 14, TextWrapping = TextWrapping.Wrap, Foreground = Brushes.White }); p.Children.Add(new TextBlock { Text = j.Tr(Strony.First(n => n[0] == t.S)[1]), FontSize = 12, Foreground = P("#A8FFFFFF"), Margin = new Thickness(0, 2, 0, 0) });
                Button b = new Button { Style = St("Btn"), HorizontalContentAlignment = HorizontalAlignment.Stretch, Padding = new Thickness(16, 10, 16, 10), Margin = new Thickness(0, 0, 0, 4), Background = P("#10FFFFFF"), Content = p }; b.Click += delegate { Strona(t.S); El.Dispatcher.BeginInvoke(new Action(t.El.BringIntoView), DispatcherPriority.Loaded); }; wy.Children.Add(b);
            }
            if (l.Count == 0) wy.Children.Add(new TextBlock { Text = j.Tr("Brak wyników – spróbuj innego słowa"), FontSize = 13, Foreground = P("#A8FFFFFF") }); foreach (string[] n in Strony) Widac("Str_" + n[0], false); Widac("Str_Szukaj", true); nav.SelectedIndex = -1; E<ScrollViewer>("Tresc").ScrollToTop();
        }

        // ---------- zapis ----------
        static string Wybrane(OknoUstawienia o, string[] q) { for (int k = 1; k < q.Length; k += 2) if (o.Zazn(q[k + 1])) return q[k]; return q[1]; }
        /// <summary>Zapisuje wszystko, co się zmieniło; zwraca nazwy zmienionych części.</summary>
        public List<string> Zapisz()
        {
            List<string> z = new List<string>(); string blad = null; Action<string, Action> czesc = (n, a) => { try { a(); } catch (Exception e) { s.Blad("Ustawienia (" + n + ")", e); blad = "Nie udało się zapisać wszystkich zmian – szczegóły w dzienniku."; } };
            czesc("autostart", () => { string b; if (s.Start.Ustaw(Zazn("Autostart"), Zazn("StartNatychmiast"), s.Log, out b)) z.Add("start z Windows"); if (b != null) blad = b; });
            czesc("tryb gry", () =>
            {
                Ustawienia u = Wczytaj(); JObj d = u.Dane; string przed = Json.Zapisz(d); Func<string, bool> inne = p => d.B(Array.IndexOf(Pola, p) >= 0 ? Pola[Array.IndexOf(Pola, p) + 1] : p) != Zazn(p); JObj sys = Pomocnik.Opcje(u);
                if (inne("Wentylatory")) z.Add("wentylatory"); if (inne("OptLegion") || inne("OptZasilanie")) z.Add("optymalizacja gry"); if (inne("OptTlo") || inne("OptSkan") || inne("OptTloE")) z.Add("programy w tle");
                for (int i = 0; i < Pola.Length; i += 2) d[Pola[i + 1]] = Zazn(Pola[i]); foreach (string[] q in Wybory) d[q[0]] = Wybrane(this, q); foreach (KeyValuePair<string, Krok> k in kroki) d[k.Key] = k.Value.V; d["kopiaFolder"] = kopiaFolder; d["chromaSila"] = (double)(int)E<Slider>("ChromaSila").Value;
                foreach (string k in Sekcje) d.O("podgladSekcje")[k] = Zazn("Pod_" + k); JObj pw = d.O("powiadomienia"); foreach (string k in pw.Klucze.ToList()) if (E<CheckBox>("Pow_" + k) != null) pw[k] = Zazn("Pow_" + k);
                JObj po = Pomocnik.Opcje(u); if (s.Pomocnik.Stan() == null) { if (!poInstalacji && Sys.Any(Zazn)) { if (Instaluj()) z.Add("pomocnik systemowy (zgoda administratora)"); else blad = "Funkcje systemowe zapisane, ale bez zgody administratora nie zadziałają – System → Włącz pomocnika."; } }
                else if (Json.Zapisz(po) != Json.Zapisz(sys) && s.Pomocnik.Popros("konfiguruj", po)) { z.Add("funkcje systemowe"); s.Log("Pomocnik: konfiguracja – karta sieciowa " + po.T("siec") + ", priorytet gry " + po.T("priorytet") + ", Defender " + po.T("defender")); }
                if (Json.Zapisz(d) == przed) return; string plik = Path.Combine(s.Katalog, "tryb_gry_ustawienia.json"); if (File.Exists(plik)) Kopie.Ustawien(plik); u.Zapisz(); if (!z.Contains("wentylatory")) z.Add("ogólne"); s.PoZapisie();
            });
            czesc("programy", () => { if (ProgramyWTle.Zapisz(s.Katalog, programy)) z.Add("programy"); });
            czesc("dźwięk", () => { RadioButton r = E<StackPanel>("Audio").Children.OfType<RadioButton>().FirstOrDefault(x => x.IsChecked == true); if (EdycjaWzorca.Dzwiek(s.Katalog, r != null ? (string)r.Tag : "", Zazn("Mikrofon"))) z.Add("dźwięk"); });
            czesc("wzorzec gry", () => { List<ZmianaWzorca> l = wzorzec.Where(x => x.Cb.SelectedItem != null && !Ten((string)((ComboBoxItem)x.Cb.SelectedItem).Tag, x.V)).Select(x => new ZmianaWzorca { Sekcja = x.S, Klucz = x.K, Bylo = x.V, Jest = (string)((ComboBoxItem)x.Cb.SelectedItem).Tag }).ToList(); if (l.Count == 0) return; EdycjaWzorca.Zmien(s.Katalog, l); foreach (ZmianaWzorca x in l) s.Log("Wzorzec (edycja w Ustawieniach): " + x.Klucz + "  " + x.Bylo + " -> " + x.Jest); z.Add("wzorzec ustawień gry (" + l.Count + ")"); });
            s.Log("Ustawienia: zapisane" + (z.Count > 0 ? " – " + string.Join(", ", z) : " (bez zmian)")); TextBlock i1 = E<TextBlock>("Info"); i1.Text = blad != null ? j.Tr(blad) : "✓ " + (z.Count > 0 ? j.Tr("Zapisano") + " – " + string.Join(", ", z.Select(j.Tr)) + " · " + j.Tr("tryb gry: od następnej sesji") : j.Tr("Bez zmian – wszystko zapisane")); i1.Foreground = P(blad != null ? "#FFFCE100" : "#FF6CCB5F"); listaDoOdswiezenia = true; return z;
        }
    }
}
