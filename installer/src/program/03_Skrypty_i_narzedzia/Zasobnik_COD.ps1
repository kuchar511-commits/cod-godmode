# Zasobnik_COD.ps1 – COD Godmode przy zegarze: działa od startu Windows (skrót w Autostarcie, -Autostart = start po 30 s).
# Klik w ikonę: panel „Gotowość do gry” (sterownik, ping, Windows, gra, ustawienia gry, Legion) z przyciskami Graj / Raport /
# Dziennik / Ustawienia. Gdy gra wystartuje bez trybu gry (np. ze Steama), sam włącza tryb gry (Graj_COD.ps1 -Dolacz).
# Ikona: kropka w środku celownika = stan (szara: spoczynek, żółta: uwaga, czerwona: brak łącza); w trakcie sesji ikonę pokazuje
# tryb gry, a ta się chowa. Powiadomienia Windows (nowy sterownik, raport gotowy, komunikaty trybu gry) wyświetla ten program.
# Gra wykrywana tylko po nazwie procesu i jego oknie – bez otwierania procesu gry (anti-cheat). Priorytet niski, w trakcie gry najniższy.
# Sprawdzenia gotowości tylko do odczytu (bez zmian w ustawieniach gry i plikach wersji) i tylko, gdy gra nie działa.
# Autor: claude-opus-5-5, 29.11.2026 (v1; v2: ikona gry MW4 z cod.exe + kropka stanu, skróty z ikoną gry)
# v3 (29.11.2026): ikona COD Godmode – złoty pocisk (skróty, okno ustawień, ikona przy zegarze z kropką stanu); powiadomienia Windows
#      z nazwą i ikoną COD Godmode (AppUserModelId COD.Godmode, zapas: dymek); podsumowanie tygodnia (niedziela 21:00 albo pierwsze
#      uruchomienie po tygodniu); benchmark po zmianie sterownika / gry: podpowiedź w gotowości i powiadomienie z wynikiem przed / po.
# v4 (29.11.2026, 1.8.1 – audyt): pętla zdarzeń zamiast pętli co 200 ms (Application.Run + zegar WinForms co 1 s; akcje z menu,
#      panelu i powiadomień przez krótki zegar akcji) – mniej CPU w spoczynku; gra wykrywana z migawki systemu (Initialize-Migawka,
#      bez otwierania procesów), Get-Process tylko gdy gra jest; tryb diagnostyczny (Save-BledyCiche co 5 min); porządek w kopiach
#      zapasowych raz na uruchomienie (5 najnowszych wersji, starsze do archiwum ZIP); tryby testowe piszą do %TEMP%.
# v43 (28.12.2026, 2.0.0): główne okno (Okno_COD.ps1: Start, Autopilot, Raport, Diagnoza, Ustawienia), karta Autopilota w panelu, trzy przyciski, dwuklik ikony.
# v42 (25.12.2026, 1.34.2): uwagi w Gotowości zamykane krzyżykiem (uwagi_ukryte.json); powtarzający się błąd gry = informacja.
# v41 (24.12.2026, 1.34.0): „Tylko najważniejsze” powiadomienia (domyślnie) – bez rekordów, raportów, werdyktów, benchmarków, tygodnia
#      i kroków aktualizacji; to samo powiadomienie z nocy najwyżej raz.
# v40 (24.12.2026, 1.33.3): po starcie Windows domyka sesję przerwaną wyłączeniem komputera; uwaga o awariach z prawdziwą przyczyną.
# v39 (23.12.2026, 1.33.0): Ustawienia → Ogólne → W co grasz (DMZ / Warzone / Multiplayer); awarie z raportów gry w gotowości;
#      opis nowej wersji tylko w wybranym języku.
# v38 (22.12.2026, 1.31.3): sesja z samym benchmarkiem nie jest „ostatnią sesją” w widżecie i panelu gotowości
# v37 (22.12.2026, 1.31.2): okno Ustawień pokazuje się dopiero po narysowaniu treści
# v36 (22.12.2026, 1.31.1): okno Ustawień pojawia się i znika płynnie; chroma przygotowana przy starcie
# v35 (22.12.2026, 1.31.0): platyna i chroma (Ustawienia → Ogólne: siła i ruch), krótsze opisy, przełączniki bez napisu, kafel
#      gotowości z problemem klikalny (ta sama naprawa co przycisk przy uwadze).
# v34 (22.12.2026, 1.30.1): profil grafiki („Opóźnienie” / „Balans”) w Ustawieniach → Ustawienia gry zamiast w panelu gotowości; po
#      aktualizacji jednorazowe przeliczenie historii meczów w tle (Raport_COD.ps1 -PrzeliczMecze, tylko przy zamkniętej grze).
# v33 (21.12.2026, 1.30.0): profil grafiki w panelu gotowości (przycisk „Opóźnienie” / „Balans” – tryb DLSS, gra ustawiana od razu
#      przy zamkniętej grze), powiadomienia z ciszy nocnej odkładane i pokazywane po jej końcu (do 18 h), widżet: seria meczów bez
#      przycięć w walce w stopce (★ = rekord).
# v32 (19.12.2026, 1.29.0): mini wykres ostatnich sesji w panelu gotowości (pod „ostatnio 240 Hz …”), „Karta ostatniej sesji (do
#      schowka)” w menu i po kliknięciu w powiadomienie o rekordzie (akcja „karta”), wynik testu A/B z przycięciami przy mapie i menu,
#      podpowiedź o nowym Discordzie (Phoenix) w gotowości – informacja, bez zmiany stanu.
# v31 (17.12.2026, 1.28.0): przycięcia w walce ostatniej sesji – widżet (wiersz wyników „w walce x/h”, v4 / l4), panel gotowości
#      (prawy górny róg) i podgląd po najechaniu; sygnał instalacji z wersją nowszą niż podaje GitHub – ponowne sprawdzenie po minucie
#      (do 5 razy) zamiast powiadomienia „aktualny”.
# v30 (13.12.2026, 1.27.4): wynik testu A/B podaje przycięcia w walce (przed → po), gdy są; inaczej w meczach.
# v29 (13.12.2026, 1.27.3): wynik testu A/B podaje też przycięcia w meczach na godzinę (przed → po).
# v28 (12.12.2026, 1.27.1): ikona przy zegarze w stylu ikon systemowych (biały obrys pocisku, kropka stanu w rogu); przy jasnym pasku
#      zadań wariant z ciemnym obrysem (Get-PlikIkony, pliki godmode_*_jasny.ico).
# v27 (11.12.2026, 1.27.0): Ustawienia → Tryb gry – „Programy w tle tylko na rdzeniach oszczędnych (przypięcie)” (optTloE);
#      uwaga o aktualizacji pomocnika mówi, co da v5 (programy administratora w tle na rdzenie oszczędne).
# v26 (10.12.2026, 1.26.0): Ustawienia → Tryb gry – „Programy w tle na rdzenie oszczędne” (optTlo) i „Dźwięk po skanie startowym
#      gry” (skanDzwiek).
# v25 (10.12.2026, 1.25.0): uwaga o aktualizacji pomocnika mówi, co da v3 (diagnostyka procesu System na czas gry); opis „Sesja bez
#      przeszkód” wspomina pomiar procesu System.
# v24 (10.12.2026, 1.24.0): test klikalności okna Ustawień w -TestPanel (każda kontrolka na każdej stronie: włączona, niczym niezasłonięta
#      – test trafienia w jej środku; zakładki przełączają strony) – wydanie przerywa się, gdy coś jest zasłonięte.
# v23.2 (09.12.2026, 1.23.2): uwaga w gotowości, gdy pomocnik systemowy jest w starszej wersji (v1 nie cofał zmian po grze).
# v23.1 (09.12.2026, 1.23.1): POPRAWKA – zakładki Ustawień znów się przełączają (ListBoxItem z Focusable=False nie zaznacza się
#      po kliknięciu – WPF wybiera element tylko, gdy dostanie fokus); przyciski bez ramki fokusu zamiast Focusable=False.
# v23 (09.12.2026, 1.23.0): okno Ustawień spójne z panelem trybu gry przy zegarze – bez paska tytułu Windows, szkło w tonie paneli,
#      nagłówek z ikoną i X (przeciąganie za nagłówek, Esc zamyka); kontrolki Windows 11 wg motywu Fluent z dotnet/wpf (MIT): przełącznik
#      z napisem Włączone/Wyłączone, pole wyboru, przyciski, lista, pole tekstowe, cienki pasek przewijania. Strona System: przełączniki
#      zawsze do zaznaczenia – Zapisz sam prosi o zgodę na pomocnika i od razu ustawia funkcje „na stałe”. Tryb gry: Optymalizacja gry
#      przy starcie (Tryb własny Legion, zasilanie Windows „Najlepsza wydajność”). Kliknięcie w treść powiadomienia działa (skrót .lnk
#      zamiast zdarzenia WinRT, którego PowerShell 5.1 nie obsługuje); wersje przez [version]::TryParse.
# v22 (08.12.2026, 1.22.1): okno Ustawień jak Ustawienia Windows 11 – każda opcja to kafelek (ikona, tytuł, opis, przełącznik / lista /
#      przycisk po prawej), grupy z nagłówkami, przełączniki zamiast pól wyboru, wyszukiwarka nad nawigacją (tytuły, grupy, opcje → klik
#      przenosi do strony), szersze okno, akcent systemu; Zapisz nie zamyka okna – potwierdzenie u dołu („✓ Zapisano – …”), Anuluj → Zamknij.
# v21 (08.12.2026, 1.22.0): Ustawienia → „Ustawienia gry” – wzorzec ułożony jak menu grafiki w gry (listy dozwolonych wartości z plików
#      gry, na żółto inna wartość w grze teraz, zapis z kopią poprzedniego); po sesji ze zmienionymi ustawieniami panel „Zmienione
#      ustawienia gry” – Zapisz jako wzorzec / Przywróć wzorzec / Później; uwaga o shaderach jako informacja (nie „uwaga”) i tylko przy
#      zmianach jakości; potwierdzenie zapisu i przywrócenia powiadomieniem; gotowość świeża przy otwarciu panelu (starsza niż 45 s),
#      a przy uwagach przejściowych (Windows Update, Steam, ping) sprawdzenie co 2 min; strona „System” – pomocnik systemowy
#      (Pomocnik_COD.ps1: sesja bez przeszkód, Wi-Fi przy kablu, karta sieciowa bez oszczędzania energii, priorytet gry, wykluczenia
#      Defendera; jedna zgoda administratora, wszystko z cofaniem) i strażnik w trakcie gry (przeszkody w tle z ostatniej sesji);
#      po przerwanej sesji pomocnik przywraca zmiany na czas gry.
# v20.2 (08.12.2026, 1.21.3): widżet rozjechany po aktualizacji do skórki v3 – przy przenoszeniu rozmiaru drugie -match nadpisywało
#      $matches i skórka dostała pustą „Skala=” (błędy formuł w Rainmeterze); naprawione, skórka v4 (ta sama, poprawia też pustą Skalę).
#      Zapis wzorca ustawień gry w programie – Ustawienia → Tryb gry → „Ustawienia gry – wzorzec” (stan wzorca,
#      zgodność z grą, „Zapisz obecne ustawienia gry jako wzorzec” / „Przywróć ustawienia z wzorca”, oba z potwierdzeniem) i w Gotowości
#      do gry przy różnicach: „Zapisz jako wzorzec” obok „Popraw teraz”. Zapis: Kontrola_COD.ps1 -ZapiszWzorzec w osobnym procesie
#      (kopia poprzedniego wzorca, lista zmian w dzienniku); trwający test A/B bez wartości B w nowym wzorcu kończy się jako cofnięty.
# v20.1 (05.12.2026, 1.21.2): skórka widżetu v3 (okno dopasowane do napisów, wyrównanie wg krawędzi ekranu); przy aktualizacji skórki
#      (od v2) zostają rozmiar (Skala) i wybrane wyrównanie (WyrTryb). Kliknięcia w widżecie nie działały: Rainmeter pozwala
#      !WriteKeyValue tylko w folderze skórek („Illegal path” dla %LOCALAPPDATA%) – plik akcji teraz w @Resources skórki (akcja.ini).
#      Panel testu A/B w trakcie testu (przed wynikiem): tylko „Przerwij test” (wraca stara wartość) – „Zostaw” dopiero z wynikiem.
# v20 (05.12.2026, 1.21.1): widżet w stylu skórek z pulpitu (skórka v2: bez tła, białe napisy, wyśrodkowane, WIELKIE litery; czcionki
#      Anurati / Quicksand z innych skórek Rainmetera, gdy są – inaczej Segoe UI Variable; Styl.inc w @Resources). Dane: dodatkowe wiersze
#      status, wyniki, lgot, lrap (wiersze 1–11 bez zmian – skórka v1 działa dalej). Przy starcie: zainstalowana skórka starsza niż w
#      programie → pliki skórki odświeżone (Rainmeter wczyta je przy następnym odświeżeniu). Włączenie z menu – jedno wywołanie Rainmetera
#      ([!RefreshApp][!Delay][!ActivateConfig], przy Rainmeterze jako administrator – jedno okno zgody); anulowane → wskazówka.
#      „Co nowego” w powiadomieniu – bez gwiazdek z Markdown.
# v19 (05.12.2026, 1.21.0): widżet na pulpit (Rainmeter) – menu „Widżet na pulpit (Rainmeter)” (gdy Rainmeter jest): skórka z folderu
#      programu (widzet\Status.ini) do folderu skórek Rainmeter (COD Godmode\Status), ikona i ścieżki w @Resources, włączenie skórki.
#      Dane: %LOCALAPPDATA%\COD_Godmode\widzet.txt (stan, powód / ping, ostatnia sesja) – co 5 s, zapis tylko przy zmianie i tylko
#      z zainstalowanym widżetem; przy zamknięciu „off”. Kliknięcia w widżecie → widzet_akcja.ini (!WriteKeyValue) → ta sama akcja co w menu.
# v18 (05.12.2026, 1.21.0): test A/B ustawień – menu „Test A/B ustawień…” (panel: propozycje z ostatnich meczów, postęp, zostaw /
#      cofnij), wiersz testu w panelu gotowości, powiadomienie z wynikiem po 5 meczach (Statystyki v34).
# v17 (05.12.2026, 1.20.1): jedna ikona przy zegarze – ikona programu chowa się, gdy tylko tryb gry pokaże swoją (znacznik
#      Local\COD_Godmode_TrybGryIkona z Graj v42, sprawdzany co 1 s), i wraca dopiero po schowaniu ikony trybu gry (po panelu
#      końcowym), a nie zaraz po usunięciu pliku stanu. Schowana ikona = znak Local\COD_Godmode_ZasobnikSchowany dla trybu gry.
#      Start programu w trakcie sesji – bez chwilowej ikony; bez dołączania, gdy tryb gry już ma ikonę.
# v16 (05.12.2026, 1.19.3): sygnał instalacji także w folderze programu (03_Skrypty_i_narzedzia\aktualizuj.flag) – wdrożenie
#      nowej wersji tylko publikuje wydanie na GitHubie i zostawia ten plik, a instaluje działająca ikona (świeże sprawdzenie GitHuba,
#      pobranie, SHA-256, instalacja przy zamkniętej grze). Ten sam mechanizm co przycisk „Zainstaluj”; plik starszy niż 10 min –
#      pomijany. Testy (-TestPanel / -TestDolacz) nie czytają tego pliku. „Co nowego” w powiadomieniu – z opisu zmian, bez sekcji
#      budowania (wcześniej pokazywało „Build run · Commit”).
# v15 (05.12.2026, 1.19.2): wersja zainstalowana – po starcie z Windows (zadanie w Harmonogramie, -Autostart) odczyt przez
#      Get-ItemProperty zwracał pustą wersję, więc aktualizacje nigdy nie były proponowane. Teraz: rejestr przez .NET, potem
#      Get-ItemProperty, na końcu nagłówek README.txt; nieudane źródła raz na uruchomienie w dzienniku (z modułem PowerShell
#      i PSModulePath – do ustalenia przyczyny). Ustawienia → O programie i sprawdzenie po instalacji – ten sam odczyt (.NET).
# v14 (04.12.2026, 1.19.0): kafel „Sterownik” z producentem karty (AMD / Intel – wersja z rejestru, Statystyki v33); podgląd karty
#      AMD / Intel przez Panel v20.
# v13 (03.12.2026, 1.18.0): Zgłoś problem (menu ikony, Ustawienia → O programie) – formularz na GitHubie z diagnostyką
#      (Get-DiagnostykaZgloszenia, bez danych osobistych), kopia diagnostyki w schowku; wysyła użytkownik. Uwaga „zrób benchmark po
#      zmianie” znika od razu po benchmarku (Update-BenchGotowosci – nowy wpis w historii benchmarków), panel po sesji sprawdza gotowość
#      od nowa; pamięć powiadomień scalana z plikiem przy zapisie (powiadomienie „już było” nie ginie), testy z osobną pamięcią w %TEMP%.
# v12 (03.12.2026, 1.17.0): gra ze Steama, z Battle.net albo z aplikacji Xbox – Ustawienia → Ogólne → Platforma gry (auto / wybór),
#      kafel „Gra” z nazwą platformy i wersją gry (Statystyki_COD.ps1: Get-CodPlatforma).
# v11 (02.12.2026, 1.16.0): język PL / EN (Jezyk_COD.ps1: Ustawienia → Ogólne → Język; menu, dymek, powiadomienia z przyciskami,
#      okno Ustawień, panele) – teksty tłumaczone przy wyświetlaniu, logika i dziennik bez zmian; dla każdego komputera – nazwa komputera z BIOS w panelu i Ustawieniach, kafel „Zasilanie” zamiast „Legion”
#      bez Legion Toolkit, opcja wentylatorów tylko z Legion Toolkit, cel klatek z limitu gry zamiast stałego „240 Hz”.
# v10 (02.12.2026, 1.15.0): aktualizacje z publicznego repozytorium github.com/kuchar511-commits/cod-godmode przez zwykłe HTTPS
#      (bez GitHub CLI i logowania – każdy użytkownik); gh tylko jako zapas. Przed instalacją zawsze świeże dane wydania z tego
#      uruchomienia ikony (nie z aktualizacja.json).
# v9.1 (01.12.2026, 1.14.1): przycisk „Zainstaluj” w powiadomieniu działa (sygnał był odrzucany jako stary – czas pliku czytany po usunięciu).
# v9 (01.12.2026, 1.14.0): aktualizacje z GitHub Releases – sprawdzenie przy starcie (po 2 min) i co 24 h przez GitHub CLI (repo
#      prywatne), powiadomienie „COD Godmode X jest dostępny” z przyciskami Zainstaluj / Co nowego / Przypomnij później; pobranie
#      Setup.exe, sprawdzenie sumy SHA-256 z GitHuba, cicha instalacja tylko przy zamkniętej grze (osobny proces), ikona wraca sama
#      i pokazuje „Zaktualizowano do X”. Ustawienia → O programie: stan, Sprawdź teraz, Zainstaluj; menu ikony: Sprawdź aktualizacje.
# v8.1 (01.12.2026, 1.13.1): po zamknięciu Ustawień zwalniane całe okno (odwołania w zmiennych skryptu, kompaktowanie dużych obiektów);
#      plik znów z końcami linii CRLF (1.11.0–1.13.0 miał LF – bez wpływu na działanie).
# v8 (01.12.2026, 1.12.0): uwaga w Gotowości przy ≥2 awariach gry w meczu w 7 dni (przycisk: raport na stabilności gry).
# v7 (01.12.2026, 1.11.0): strona Ustawień „Dodatki” – podgląd po najechaniu jako funkcja dodatkowa z wyborem sekcji (karta,
#      procesor, sieć, system); przezroczystość szyby w % (Ogólne); okno Ustawień też jako mrożona szyba (rozmyta tapeta).
# v6 (29.11.2026, 1.10.0): naprawa jednym kliknięciem w Gotowości do gry (Tryb własny Legion, Windows Update, Steam, Panel NVIDIA,
#      Graj na benchmark, ustawienia Windows, „Popraw teraz” – wzorzec ustawień gry przy zamkniętej grze); plakietka i dymek ikony
#      z konkretnym powodem; przyciski w powiadomieniach (Otwórz raport, Dziennik sesji, Graj, Steam, Windows Update, Tygodnie
#      w raporcie, „Przypomnij później” – drzemka systemowa) i zastępowanie powiadomień tego samego rodzaju (Tag).
# v5.1 (29.11.2026, 1.9.1): odczyt GPU (NVML) włączany w głównym wątku zaraz po starcie, zanim sprawdzenie gotowości w tle wczyta
#      ten sam kod – podgląd po najechaniu ma dane karty i nie kompiluje niczego w obsłudze ruchu myszy.
# v5 (29.11.2026, 1.9.0): szybszy start z Windows (ikona od razu, bez 30 s czekania; kod C# z pamięci podręcznej DLL; opcjonalnie start
#      z Harmonogramu zadań od razu po zalogowaniu); podgląd parametrów po najechaniu na ikonę (jak w Legion Toolkit); drugie kliknięcie
#      zamyka otwarty panel; powiadomienia według Ustawień (rodzaje, cisza nocna); nowe okno Ustawień z nawigacją (Ogólne, Tryb gry,
#      Powiadomienia, Programy, Dźwięk, Diagnostyka, O programie).
param([switch]$Autostart, [switch]$TestPanel, [string]$TestOut, [switch]$TestDolacz, [switch]$Aktualizuj, [switch]$Wymus, [string]$PowKlik)
if ($Aktualizuj) {   # v9: przycisk „Zainstaluj” w powiadomieniu (skrót) – sygnał dla działającej ikony przy zegarze; -Wymus: ta sama wersja (test)
    $dA = Join-Path $env:LOCALAPPDATA 'COD_Godmode'
    try { if (-not (Test-Path $dA)) { New-Item -ItemType Directory -Force -Path $dA | Out-Null }; [IO.File]::WriteAllText((Join-Path $dA 'aktualizuj.flag'), $(if ($Wymus) { 'wymus' } else { 'zainstaluj' })) } catch {}
    $mA = $null; if ([System.Threading.Mutex]::TryOpenExisting('Local\COD_Godmode_Zasobnik', [ref]$mA)) { $mA.Dispose(); exit }   # ikona działa – ona zainstaluje; inaczej startujemy jako ikona
}
if ($PowKlik) {   # v23: kliknięcie w treść powiadomienia Windows (skrót .lnk) – sygnał dla działającej ikony przy zegarze; zamknięta lista akcji
    if ($PowKlik -notmatch '^(panel|graj|ustawienia|testab|wzorzec-pytaj|aktinfo|dziennik|raport|karta|stabilnosc)$') { exit }   # v32: karta
    $dK = Join-Path $env:LOCALAPPDATA 'COD_Godmode'
    try { if (-not (Test-Path $dK)) { New-Item -ItemType Directory -Force -Path $dK | Out-Null }; [IO.File]::WriteAllText((Join-Path $dK 'akcja_klik.txt'), $PowKlik) } catch {}
    $mK = $null; if ([System.Threading.Mutex]::TryOpenExisting('Local\COD_Godmode_Zasobnik', [ref]$mK)) { $mK.Dispose(); exit }   # inaczej startujemy jako ikona i wykonamy akcję
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$utf8 = New-Object System.Text.UTF8Encoding($false)
$logZ = Join-Path $PSScriptRoot 'Zasobnik_COD.log'
if ($TestPanel -or $TestDolacz) { $logZ = Join-Path $env:TEMP 'Zasobnik_COD_test.log' }   # v4: testy nie piszą do dziennika
$global:MaximumErrorCount = 1024   # v4: tryb diagnostyczny
function LogZ([string]$t) {
    try {
        $l = @(); if (Test-Path $logZ) { $l = @([IO.File]::ReadAllLines($logZ, $utf8) | Select-Object -Last 299) }
        $l += ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $t)
        [IO.File]::WriteAllLines($logZ, [string[]]$l, $utf8)
    } catch {}
}
function Log($t) { LogZ $t }   # komunikaty modułu Statystyki (Stat-Log) trafiają do dziennika programu przy zegarze

# Jedna kopia programu (Statystyki: Test-ZasobnikDziala sprawdza ten sam mutex – wtedy tryb gry wysyła powiadomienia tutaj)
$script:mutex = $null
if (-not $TestPanel) {
    $nowy = $false
    try { $script:mutex = [System.Threading.Mutex]::new($true, 'Local\COD_Godmode_Zasobnik', [ref]$nowy) } catch {}
    if (-not $nowy) { exit }
}
# v5: ikona przy zegarze od razu (tooltip „uruchamiam…”), moduły ładują się po niej; ta sama ikona zostaje później jako właściwa
$script:trayStart = $null
function Get-PlikIkony([string]$Stan) {   # v28: ikona przy zegarze w stylu systemowym – przy jasnym pasku zadań wariant z ciemnym obrysem (zapas: zwykła)
    if ($null -eq $script:ikonySuf) { $script:ikonySuf = ''; try { if ((Get-ItemPropertyValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'SystemUsesLightTheme' -ErrorAction Stop) -eq 1) { $script:ikonySuf = '_jasny' } } catch {} }
    $p = Join-Path $PSScriptRoot ('ikony\godmode_' + $Stan + $script:ikonySuf + '.ico')
    if ($script:ikonySuf -and -not (Test-Path $p)) { $p = Join-Path $PSScriptRoot ('ikony\godmode_' + $Stan + '.ico') }
    return $p
}
if (-not $TestPanel) {
    try {
        $p0 = Get-PlikIkony 'spoczynek'   # v28
        $igS = $null; $igJest = $false; try { $igJest = [System.Threading.Mutex]::TryOpenExisting('Local\COD_Godmode_TrybGryIkona', [ref]$igS); if ($igS) { $igS.Dispose() } } catch {}   # v17: tryb gry ma już ikonę
        if ((Test-Path $p0) -and -not $igJest) { $script:trayStart = New-Object System.Windows.Forms.NotifyIcon; $script:trayStart.Icon = New-Object System.Drawing.Icon($p0, [System.Windows.Forms.SystemInformation]::SmallIconSize); $script:trayStart.Text = 'COD Godmode – uruchamiam…'; $script:trayStart.Visible = $true }
    } catch {}
}
if ($Autostart) { Start-Sleep -Seconds 2 }   # v5: było 30 s – ciężkie sprawdzenie i tak startuje dopiero po 45 s
try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal' } catch {}

# --- moduły (te same co tryb gry) ---
$script:statOk = $false; $script:panelOk = $false
try { . (Join-Path $PSScriptRoot 'Statystyki_COD.ps1'); $script:statOk = $true } catch { LogZ ('Statystyki: nie załadowano – ' + $_.Exception.Message) }
try { . (Join-Path $PSScriptRoot 'Hud_COD.ps1'); . (Join-Path $PSScriptRoot 'Panel_COD.ps1'); $script:panelOk = $true } catch { LogZ ('Panel: nie załadowano – ' + $_.Exception.Message) }
$script:oknoOk = $false; try { . (Join-Path $PSScriptRoot 'Okno_COD.ps1'); $script:oknoOk = ($script:panelOk -and $script:statOk) } catch { LogZ ('Okno: nie załadowano – ' + $_.Exception.Message) }   # v43 (2.0.0): główne okno
$zasobnikNatSrc = @'
using System;
using System.Runtime.InteropServices;
public static class ZasobnikNat {
    [DllImport("user32.dll")] public static extern bool AllowSetForegroundWindow(int pid);
    [DllImport("psapi.dll")] public static extern bool EmptyWorkingSet(IntPtr h);
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
    public static void CiemnyPasek(IntPtr h) { int jeden = 1; DwmSetWindowAttribute(h, 20, ref jeden, 4); }   // ciemny pasek tytułu (Windows 11)
}
'@
if (-not ('ZasobnikNat' -as [type])) {   # v5: kompilacja raz do DLL
    try { if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'ZasobnikNat' $zasobnikNatSrc) } } catch {}
    if (-not ('ZasobnikNat' -as [type])) { try { Add-Type -TypeDefinition $zasobnikNatSrc } catch {} }
}

$grajPath = Join-Path $PSScriptRoot 'Graj_COD.ps1'
$stanPath = Join-Path $PSScriptRoot 'Graj_COD.stan.json'
$codNames = $(if ($codProcNames) { $codProcNames } else { @('cod', 'sp26-cod', 'cod25-cod', 'cod24-cod') })   # v4: jedna lista – $codProcNames w Statystyki_COD.ps1
$script:migawkaOk = $false; try { $script:migawkaOk = [bool](Initialize-Migawka) } catch {}
if ($script:statOk -and -not $TestPanel) { try { [void](Start-GpuTelemetry) } catch {} }   # v5.1: NVML w głównym wątku od startu (podgląd po najechaniu)   # v4: procesy z migawki systemu (bez otwierania procesów)
function Get-ProcesyGry {   # v4: najpierw tania migawka (tylko nazwy); Get-Process (okno gry) dopiero, gdy gra jest
    if ($script:migawkaOk) { try { if (-not @([CodGm.Procesy]::Lista([string[]]$codNames)).Count) { return @() } } catch {} }
    return @(Get-Process -Name $codNames -ErrorAction SilentlyContinue)
}
if (-not $godmodeLocal) { $godmodeLocal = Join-Path $env:LOCALAPPDATA 'COD_Godmode' }
if (-not $powiadomieniaPath) { $powiadomieniaPath = Join-Path $godmodeLocal 'powiadomienia.jsonl' }
$script:powOdlozPath = Join-Path $godmodeLocal 'powiadomienia_odlozone.jsonl'   # v33: odłożone w ciszy nocnej
$stanZPath = Join-Path $godmodeLocal 'zasobnik.json'
if ($TestPanel -or $TestDolacz) { $stanZTest = Join-Path $env:TEMP 'Zasobnik_COD_test_pamiec.json'; try { if (Test-Path $stanZPath) { Copy-Item $stanZPath $stanZTest -Force } } catch {}; $stanZPath = $stanZTest }   # v13: testy nie zapisują pamięci powiadomień programu
$startupLnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'COD Godmode - ikona przy zegarze.lnk'
$repoGitHub = 'kuchar511-commits/cod-godmode'   # v9: aktualizacje z wydań (GitHub Releases); v10: repozytorium publiczne
$aktPath = Join-Path $godmodeLocal 'aktualizacja.json'; $aktFlaga = Join-Path $godmodeLocal 'aktualizuj.flag'; $aktWynikPath = Join-Path $godmodeLocal 'aktualizacja_wynik.json'
$aktFlagaProg = $(if ($TestPanel -or $TestDolacz) { $null } else { Join-Path $PSScriptRoot 'aktualizuj.flag' })   # v16: sygnał wdrożenia w folderze programu
$aktLnk = Join-Path $godmodeLocal 'Zainstaluj aktualizacje COD Godmode.lnk'
$ikonaApp = Join-Path (Split-Path $PSScriptRoot -Parent) 'godmode.ico'
$script:codExe = $null; try { $script:codExe = Get-CodExe } catch {}   # v2: ikona gry (MW4) – skróty, okno ustawień, ikona przy zegarze
$ikonaSkrotu = if (Test-Path $ikonaApp) { "$ikonaApp,0" } elseif ($script:codExe) { "$($script:codExe),0" } else { $null }   # v3: złoty pocisk

# --- stan zapamiętany między uruchomieniami: które powiadomienia już były ---
$script:pamiec = @{ powiadomione = @{} }
try { if (Test-Path $stanZPath) { $j = [IO.File]::ReadAllText($stanZPath) | ConvertFrom-Json; foreach ($p in @($j.powiadomione.PSObject.Properties)) { $script:pamiec.powiadomione[$p.Name] = [string]$p.Value } } } catch {}
function Save-Pamiec {
    try {
        if (-not (Test-Path $godmodeLocal)) { New-Item -ItemType Directory -Force -Path $godmodeLocal | Out-Null }
        if (Test-Path $stanZPath) {   # v13: scalenie z plikiem – wpisy zapisane w międzyczasie przez inną kopię programu zostają
            try { $j = [IO.File]::ReadAllText($stanZPath) | ConvertFrom-Json; foreach ($p in @($j.powiadomione.PSObject.Properties)) { if (-not $script:pamiec.powiadomione.ContainsKey($p.Name)) { $script:pamiec.powiadomione[$p.Name] = [string]$p.Value } } } catch {}
        }
        [IO.File]::WriteAllText($stanZPath, ($script:pamiec | ConvertTo-Json -Depth 4), $utf8)
    } catch {}
}

# =====================================================================================================
# Sprawdzenie gotowości – w osobnym wątku (ping, Starlink, sterownik, Legion trwają kilka sekund; ikona nie może się zawiesić)
# =====================================================================================================
$skryptTla = {
    param($dir)
    $ErrorActionPreference = 'SilentlyContinue'
    . (Join-Path $dir 'Statystyki_COD.ps1')
    if (Test-Path (Join-Path $dir 'Starlink_COD.ps1')) { try { . (Join-Path $dir 'Starlink_COD.ps1'); [void](Test-Starlink) } catch {} }
    $w = @{ czas = (Get-Date) }
    try { $w.kps = Invoke-KontrolaPrzedStartem -TylkoOdczyt } catch { $w.blad = $_.Exception.Message }
    try {
        $kon = @(& (Join-Path $dir 'Kontrola_COD.ps1') -TylkoSprawdz)
        $razem = 0
        try { $wz = [IO.File]::ReadAllText((Join-Path $dir 'COD_wzorzec.json')) | ConvertFrom-Json; foreach ($s in $wz.PSObject.Properties) { if ($s.Name -eq 'audio') { $razem += 3 + $(if ($s.Value.domyslnyMikrofonWindows) { 1 } else { 0 }); continue }; $razem += @($s.Value.PSObject.Properties).Count } } catch {}
        $w.kontrola = @{ razem = $razem; roznice = @($kon | Where-Object { $_ -like 'Roznica*' }); uwagi = @($kon | Where-Object { $_ -like 'UWAGA*' }); brakWzorca = [bool]@($kon | Where-Object { $_ -like 'BRAK WZORCA*' }).Count }
    } catch {}
    try {
        $llt = 'C:\Program Files\LenovoLegionToolkit\llt.exe'
        if (Test-Path $llt) { $w.legionTryb = ([string](& $llt feature get power-mode 2>$null | Select-Object -First 1)).Trim() }
        $moc = (& nvidia-smi --query-gpu=enforced.power.limit --format=csv,noheader,nounits 2>$null | Select-Object -First 1)
        if ($moc) { $w.moc = [int][double]::Parse("$moc".Trim(), [Globalization.CultureInfo]::InvariantCulture) }
    } catch {}
    try { $wt = Get-WersjeTeraz $(if ($w.kps) { $w.kps.sterownik } else { $null }); $w.gra = $(if ($wt.gra) { $wt.gra.w } else { $null }); $w.windows = $(if ($wt.windows) { $wt.windows.w } else { $null }) } catch {}
    try {
        $hWsz = @(Read-HistoriaSesji | Where-Object { $_.fps_limit_proc -and (ConvertTo-Liczba $_.minuty) -ge 10 -and -not ([string]$_.benchmark -and (ConvertTo-Liczba $_.mecze_min) -lt 5) }); $h = $hWsz | Select-Object -Last 1   # v38: sam benchmark to nie sesja gry
        try { if ($h -and [string]$h.plik_lacza) { $rkS = Get-NoweRekordy ([string]$h.plik_lacza); if ($rkS) { $w.seria = @{ m = [int]$rkS.seriaM; mMax = [int]$rkS.seriaMMax } } } } catch {}   # v33: seria w widżecie
        $w.sesje = @($hWsz | Select-Object -Last 8 | ForEach-Object { $wM2 = ConvertTo-Liczba $_.walka_min; $wP2 = ConvertTo-Liczba $_.przyc50_walka; $dt = [string]$_.data
            @{ d = $(if ($dt.Length -ge 10) { $dt.Substring(8, 2) + '.' + $dt.Substring(5, 2) } else { $dt }); lim = (ConvertTo-Liczba $_.fps_limit_proc); cel = (Get-EtykietaCelu $_.fps_limit); pw = $(if ($null -ne $wP2 -and $wM2 -ge 5) { [Math]::Round($wP2 * 60.0 / $wM2, 1) } else { $null }) } })   # v32: mini wykres w panelu gotowości
        if ($h) { $w.ostatnia = @{ data = [string]$h.data; start = [string]$h.start; lim = (ConvertTo-Liczba $h.fps_limit_proc); cel = (Get-EtykietaCelu $h.fps_limit); lat = (ConvertTo-Liczba $h.opozn_sr); min = (ConvertTo-Liczba $h.minuty); real = (ConvertTo-Liczba $h.fps_prawdz)
                                   pw = $(try { $wM = ConvertTo-Liczba $h.walka_min; $wP = ConvertTo-Liczba $h.przyc50_walka; if ($null -ne $wP -and $wM -ge 5) { [Math]::Round($wP * 60.0 / $wM, 1) } else { $null } } catch { $null }) } }   # v19: real – widżet; v31: pw – przycięcia w walce na godz.
    } catch {}
    try { [void](Update-AwarieZRaportow); $w.awarieMecz = Get-AwarieOstatnie 7 'mecz'; if ($w.awarieMecz -ge 2) { $w.awariaGl = Get-PrzyczynaAwariiMeczu 7; $w.awariaOst = [string](@(Read-Awarie | Where-Object { $_.moment -eq 'mecz' } | Sort-Object t | Select-Object -Last 1) | ForEach-Object { $_.t.ToString('s') }) } } catch {}   # v8: awarie gry w meczu z 7 dni; v39: też z raportów gry
    try { $w.bench = Get-BenchPoZmianie } catch {}   # v3: benchmark po ostatniej zmianie sterownika / gry
    try {
        $hw = Join-Path $dir 'historia_wersji.csv'
        if (Test-Path $hw) { $s = @(Import-Csv $hw -Delimiter ';' -Encoding UTF8 | Where-Object { $_.skladnik -eq 'sterownik' -and $_.od }) | Select-Object -Last 1; if ($s) { $w.sterownikOd = [string]$s.od } }
    } catch {}
    return $w
}
$script:bg = $null; $script:got = $null; $script:ostSpr = [datetime]::MinValue
# Po sprawdzeniu i po zamknięciu okien oddajemy pamięć (wątek sprawdzenia ładuje moduły – bez tego ok. 200 MB zamiast kilkudziesięciu)
function Clear-Pamiec { try { [System.GC]::Collect(); [System.GC]::WaitForPendingFinalizers(); [System.GC]::Collect(); [void][ZasobnikNat]::EmptyWorkingSet([System.Diagnostics.Process]::GetCurrentProcess().Handle) } catch {} }
function Start-Sprawdzenie {
    if ($script:bg) { return }
    try {
        $rs = [runspacefactory]::CreateRunspace(); $rs.ApartmentState = 'STA'; $rs.ThreadOptions = 'ReuseThread'; $rs.Open()
        $ps = [powershell]::Create(); $ps.Runspace = $rs
        [void]$ps.AddScript($skryptTla.ToString()).AddArgument($PSScriptRoot)
        $script:bg = @{ ps = $ps; rs = $rs; h = $ps.BeginInvoke(); t = (Get-Date) }
        $script:ostSpr = Get-Date
    } catch { LogZ ('Sprawdzenie gotowości: ' + $_.Exception.Message); $script:bg = $null }
}
function Receive-Sprawdzenie {
    if (-not $script:bg) { return $false }
    if (-not $script:bg.h.IsCompleted) {
        if (((Get-Date) - $script:bg.t).TotalSeconds -gt 120) { try { $script:bg.ps.Stop() } catch {}; LogZ 'Sprawdzenie gotowości: przerwane po 120 s' } else { return $false }
    }
    try { $r = $script:bg.ps.EndInvoke($script:bg.h); if ($r -and $r.Count) { $script:got = $r[$r.Count - 1]; Update-PoSprawdzeniu } }
    catch { LogZ ('Sprawdzenie gotowości: ' + $_.Exception.Message) }
    finally { try { $script:bg.ps.Dispose(); $script:bg.rs.Dispose() } catch {}; $script:bg = $null; Clear-Pamiec }
    return $true
}

# v42: uwagę i informację można zamknąć krzyżykiem – awaria wraca przy nowej awarii, sygnał anteny po 7 dniach, reszta po dobie
$script:ukrytePath = Join-Path $godmodeLocal 'uwagi_ukryte.json'; $script:ukryte = $null
function Get-UkryteUwagi {
    if ($null -eq $script:ukryte) {
        $script:ukryte = @{}
        try { if (Test-Path $script:ukrytePath) { $jU = [IO.File]::ReadAllText($script:ukrytePath) | ConvertFrom-Json; foreach ($pU in @($jU.PSObject.Properties)) { $script:ukryte[$pU.Name] = $(if ($pU.Value -is [datetime]) { $pU.Value.ToString('s') } else { [string]$pU.Value }) } } } catch {}
    }
    return $script:ukryte
}
function Get-KluczUwagi([string]$U) {   # bez liczb – „2 z 10” i „3 z 10” to ta sama uwaga
    if ($U -match 'wywaliła się w meczu') { return ('awaria ' + $(if ($script:got) { [string]$script:got.awariaOst } else { '' })) }
    return ($U.ToLower() -replace '\d+([.,]\d+)*', '#')
}
function Test-UwagaUkryta([string]$U) {
    $k = Get-KluczUwagi $U; $h = Get-UkryteUwagi; if (-not $h.ContainsKey($k)) { return $false }
    if ($k -like 'awaria *') { return $true }
    try { $t = [datetime]::ParseExact([string]$h[$k], 's', [Globalization.CultureInfo]::InvariantCulture) } catch { return $false }
    return (((Get-Date) - $t).TotalHours -lt $(if ($k -like 'alarm anteny*') { 168 } else { 24 }))
}
function Hide-Uwaga([string]$U) {
    $h = Get-UkryteUwagi; $h[(Get-KluczUwagi $U)] = (Get-Date).ToString('s')
    foreach ($k in @($h.Keys)) { $t = [datetime]::MinValue; if (-not [datetime]::TryParse([string]$h[$k], [ref]$t) -or ((Get-Date) - $t).TotalDays -gt 30) { $h.Remove($k) } }
    try { [IO.File]::WriteAllText($script:ukrytePath, ([pscustomobject]$h | ConvertTo-Json -Compress), (New-Object System.Text.UTF8Encoding($false))) } catch { LogZ ('Ukryte uwagi: zapis nieudany – ' + $_.Exception.Message) }
    LogZ ('Gotowość: zamknięto – ' + $U); try { Update-Ikona } catch {}
}
function Test-UwagaInfo([string]$U) { return ($U -match 'wywaliła się w meczu' -and $U -match '(ten sam błąd gry|najpewniej błąd gry)') }   # błąd gry – nic do naprawienia po stronie użytkownika
function Get-UwagiGotowosci { return @(Get-UwagiWszystkie | Where-Object { $_ -and -not (Test-UwagaInfo $_) -and -not (Test-UwagaUkryta $_) }) }
# Uwagi do gotowości (krótko, dla panelu i ikony)
function Get-UwagiWszystkie {
    $g = $script:got; $u = New-Object System.Collections.Generic.List[string]; $uSl = $false; $uMik = $false
    if (-not $g) { return @() }
    if ($g.kps) { foreach ($x in @($g.kps.uwagi)) { if ($x) { $u.Add([string]$x) } } }
    if ($g.kps -and $g.kps.aktualizacja) { foreach ($cz in @(([string]$g.kps.aktualizacja) -split '; (?=zmienione ustawienia grafiki)')) { if ($cz -and $cz -notlike 'zmienione ustawienia grafiki*') { $u.Add(($cz -replace ' – pierwsze uruchomienie.*$', ' – przed pierwszym meczem poczekaj ok. 2 min w menu')) } } }   # v21: zmiana grafiki = informacja (Get-InfoGotowosci)
    if ($g.kontrola) {
        foreach ($x in @($g.kontrola.uwagi)) { if ($x -match 'NVIDIA') { $u.Add(([string]$x -replace '^UWAGA: ', '' -replace ' - zmienione w sterowniku.*$', ' – zmienione w sterowniku NVIDIA')) } elseif ($x -match 'dzwiek - nie widze mikrofonu') { $uMik = $true } elseif ($x -match 'dzwiek - nie widze') { $uSl = $true } elseif ($x -match 'dzwiek') { $u.Add('nie udało się ustawić domyślnego mikrofonu Windows') } }
        if ($uSl) { $u.Add('słuchawki niepodłączone – dźwięk w grze bez zmian') } elseif ($uMik) { $u.Add('mikrofon słuchawek niewidoczny – mikrofon w grze bez zmian') }   # v43.1: słuchawki i ich mikrofon = jedna uwaga
        if ($g.kontrola.brakWzorca) { $u.Add('brak wzorca ustawień gry – Ustawienia → Ustawienia gry → „Zapisz obecne ustawienia gry jako wzorzec”') }
    }
    try { if ($script:statOk) { $pst = Get-PomocnikStan; if ($pst -and [int]$pst.wersja -lt (Get-PomocnikWersjaZrodla)) { $u.Add('pomocnik systemowy do aktualizacji – Ustawienia → System → Zaktualizuj pomocnika (programy administratora w tle na rdzenie oszczędne)') } } } catch {}   # v23.2; v27: opis v5
    if ($g.awarieMecz -ge 2) { $u.Add("gra wywaliła się w meczu $($g.awarieMecz) razy w 7 dni – " + $(if ($g.awariaGl) { [string]$g.awariaGl } else { 'w raporcie stabilność gry na wersję sterownika' })) }   # v8
    $optL = $true; try { $optL = [bool](Get-UstawieniaTrybu).optLegion } catch {}   # v23: tryb gry sam włącza Tryb własny na czas gry
    if ($g.legionTryb -and $g.legionTryb -ne 'godmode' -and -not $optL) { $u.Add('Legion Toolkit nie jest w trybie własnym – ustaw Tryb własny') }
    if ($g.bench -and -not $g.bench.po -and $g.bench.dni -le 14) { $u.Add('po zmianie (' + (Get-OpisZmiany $g.bench.zmiana) + ') zrób benchmark w grze przed pierwszym meczem – porównam go z poprzednią wersją') }   # v3
    return @($u.ToArray() | Select-Object -Unique)
}
function Get-StanGotowosci {
    $g = $script:got
    if (-not $g) { return 'spoczynek' }
    if ($g.kps -and $g.kps.siec -and $null -eq $g.kps.siec.mediana) { return 'brak' }
    if (@(Get-UwagiGotowosci).Count) { return 'uwaga' }
    return 'spoczynek'
}

# =====================================================================================================
# Ikona przy zegarze
# =====================================================================================================
$script:ikony = @{}
foreach ($n in 'spoczynek', 'uwaga', 'brak') { $p = Get-PlikIkony $n; if (Test-Path $p) { try { $script:ikony[$n] = New-Object System.Drawing.Icon($p, [System.Windows.Forms.SystemInformation]::SmallIconSize) } catch {} } }   # v3: złoty pocisk; v28: obrys w stylu systemowym
if (-not $script:ikony.Count -and $script:codExe -and (Get-Command New-IkonaStanuGry -ErrorAction SilentlyContinue)) {   # v2 jako zapas: ikona gry + kropka stanu
    foreach ($s in @(@('spoczynek', '#9AA0A6'), @('uwaga', '#FFC400'), @('brak', '#FF3B30'))) { $i = New-IkonaStanuGry $script:codExe $s[1]; if ($i) { $script:ikony[$s[0]] = $i } }
}
if (-not $script:ikony.Count) { foreach ($n in 'spoczynek', 'uwaga', 'brak') { $p = Get-PlikIkony $n; if (Test-Path $p) { try { $script:ikony[$n] = New-Object System.Drawing.Icon($p, [System.Windows.Forms.SystemInformation]::SmallIconSize) } catch {} } } }
$tray = if ($script:trayStart) { $script:trayStart } else { New-Object System.Windows.Forms.NotifyIcon }   # v5: ta sama ikona co przy starcie
$script:trayStart = $null
if ($script:ikony.spoczynek) { $tray.Icon = $script:ikony.spoczynek } elseif (Test-Path $ikonaApp) { try { $tray.Icon = New-Object System.Drawing.Icon($ikonaApp) } catch {} }
if (-not $tray.Icon) { $tray.Icon = [System.Drawing.SystemIcons]::Application }
$tray.Text = 'COD Godmode'
function Set-TrayTekst([string]$T) { $T = Tr $T; if (-not $script:CodPodgladWl -or -not $script:panelOk) { try { $tray.Text = $(if ($T.Length -gt 63) { $T.Substring(0, 62) + '…' } else { $T }) } catch {} } }   # v5: przy podglądzie bez natywnego dymka
function Update-Ikona {
    $st = Get-StanGotowosci
    if ($script:ikony.ContainsKey($st)) { try { $tray.Icon = $script:ikony[$st] } catch {} }
    Set-TrayTekst (Get-DymekIkony $st)   # v6: dymek z danymi (powód, ping, ostatnia sesja)
}
# v6: krótki powód uwagi – plakietka panelu, podgląd i dymek ikony („Windows Update”, „Tryb Legion”, „Restart Windows”…)
function Get-PowodUwagi([string]$U) {
    switch -Regex ($U) {
        'wywaliła się w meczu' { return 'Awarie gry' }   # v8
        'przed pierwszym meczem' { return 'Nowa wersja' }
        '^Legion Toolkit' { return 'Tryb Legion' }
        'czeka na restart' { return 'Restart Windows' }
        'Windows Update' { return 'Windows Update' }
        'czeka na aktualizację' { return 'Aktualizacja gry' }
        '^Steam pobiera' { return 'Steam pobiera' }
        'benchmark' { return 'Benchmark' }   # przed NVIDIA – tekst benchmarku zawiera „sterownik NVIDIA …”
        'NVIDIA' { return 'Ustawienie NVIDIA' }
        'słuchawki' { return 'Słuchawki' }
        'brak wzorca' { return 'Brak wzorca' }
        'Wi-Fi' { return 'Wi-Fi' }
        'utrata pakietów|wahania pingu' { return 'Ping niestabilny' }
        'Starlink' { return 'Starlink' }
        'baterii' { return 'Bateria' }
        'dysku' { return 'Mało miejsca' }
        'pamięci RAM' { return 'Mało RAM' }
        'HAGS' { return 'HAGS wyłączony' }
        'tryb gry Windows' { return 'Tryb gry Windows' }
        'Game Bar' { return 'Nagrywanie w tle' }
        'Performance Log' { return 'Pomiar klatek' }
    }
    return 'Uwaga'
}
function Get-PowodTekst {   # „Windows Update” albo „Windows Update +1”
    $uw = @(Get-UwagiGotowosci); if (-not $uw.Count) { return '' }
    return (Get-PowodUwagi $uw[0]) + $(if ($uw.Count -gt 1) { ' +' + ($uw.Count - 1) } else { '' })
}
function Get-CelOstatniej { $o = $(if ($script:got) { $script:got.ostatnia } else { $null }); if ($o -and $o.cel) { return [string]$o.cel }; return [string](Get-EtykietaCelu) }   # v43.3: cel klatek z tamtej sesji
function Get-DymekIkony([string]$St) {   # do 63 znaków (limit Windows)
    $g = $script:got
    if (-not $g) { return 'COD Godmode' }
    $pg = $(if ($g.kps -and $g.kps.siec -and $null -ne $g.kps.siec.mediana) { " · ping $($g.kps.siec.mediana) ms" } else { '' })
    $os = $(if ($g.ostatnia -and $null -ne $g.ostatnia.lim) { " · $(Get-CelOstatniej) $([int]$g.ostatnia.lim)%" } else { '' })
    switch ($St) { 'brak' { return 'COD Godmode · brak internetu' } 'uwaga' { return 'COD Godmode · ' + (Get-PowodTekst) + $pg } default { return 'COD Godmode · gotowy' + $pg + $os } }
}

# v19: widżet na pulpit (Rainmeter) – plik danych + akcje z kliknięć
$widzetPath = Join-Path $godmodeLocal 'widzet.txt'; $widzetAkcjaPath = Join-Path $godmodeLocal 'widzet_akcja.ini'
$script:widzetOst = ''; $script:tWidzet = [datetime]::MinValue; $script:sesjaOd = ''
function Get-RainmeterExe { foreach ($p in @((Join-Path $env:ProgramFiles 'Rainmeter\Rainmeter.exe'), (Join-Path ${env:ProgramFiles(x86)} 'Rainmeter\Rainmeter.exe'))) { if ($p -and [IO.File]::Exists($p)) { return $p } }; return $null }
function Get-RainmeterSkorki {   # folder skórek z Rainmeter.ini (SkinPath), inaczej Dokumenty\Rainmeter\Skins
    try { $ini = Join-Path $env:APPDATA 'Rainmeter\Rainmeter.ini'; if ([IO.File]::Exists($ini)) { foreach ($l in [IO.File]::ReadAllLines($ini)) { if ($l -match '^SkinPath=(.+)$') { $p = $matches[1].Trim(); if ($p -and (Test-Path $p)) { return $p.TrimEnd('\') } } } } } catch {}
    $d = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Rainmeter\Skins'; if (Test-Path $d) { return $d }; return $null
}
function Test-WidzetZainstalowany { $sk = Get-RainmeterSkorki; return [bool]($sk -and [IO.File]::Exists((Join-Path $sk 'COD Godmode\Status\Status.ini'))) }
$script:widzetWl = $false; if (-not $TestPanel) { try { $script:widzetWl = Test-WidzetZainstalowany } catch {} }
function Get-WidzetTekst {   # 11 wierszy w stałej kolejności (RegExp skórki); etykiety w języku programu
    $g = $script:got; $st = Get-StanGotowosci
    $stan = $(if ($script:sesja) { 'sesja' } elseif (-not $g) { 'start' } elseif ($st -eq 'brak') { 'brak' } elseif ($st -eq 'uwaga') { 'uwaga' } else { 'ok' })
    $nag = switch ($stan) { 'sesja' { Tr 'Tryb gry' } 'start' { Tr 'Sprawdzam gotowość…' } 'brak' { Tr 'Brak internetu' } 'uwaga' { Tr (Get-PowodTekst) } default { Tr 'Gotowy do gry' } }
    $pg = $null; if ($g -and $g.kps -and $g.kps.siec -and $null -ne $g.kps.siec.mediana) { $pg = [int]$g.kps.siec.mediana }
    $pod = $(if ($stan -eq 'sesja') { $(if ($script:sesjaOd) { (Tr 'od') + ' ' + $script:sesjaOd } else { '' }) } elseif ($null -ne $pg) { "ping $pg ms" } else { '' })
    $o = $(if ($g) { $g.ostatnia } else { $null })
    $v1 = $(if ($o -and $null -ne $o.lim) { [string][int][Math]::Round([double]$o.lim) + '%' } else { '' })
    $v2 = $(if ($o -and $null -ne $o.lat) { Format-Ms $o.lat } else { '' })
    $v3 = $(if ($o -and $null -ne $o.real) { [string][int][Math]::Round([double]$o.real) } else { '' })
    $v4 = $(if ($o -and $null -ne $o.pw) { Format-Ms $o.pw } else { '' })   # v31: przycięcia w walce
    $sto = ''
    if ($o) {
        $d = $null; try { $d = [datetime]::ParseExact("$($o.data) $($o.start)", 'yyyy-MM-dd HH:mm', $statIc) } catch {}
        $mm = 0; try { $mm = [int][double]$o.min } catch {}
        $sto = (Tr 'Ostatnia sesja') + $(if ($d) { ' · ' + $d.ToString('dd.MM HH:mm') } else { '' }) + $(if ($mm -ge 60) { ' · ' + [int][Math]::Floor($mm / 60) + ' h ' + ($mm % 60) + ' min' } elseif ($mm -gt 0) { " · $mm min" } else { '' })
        if ($g.seria -and [int]$g.seria.m -ge 2) { $sto += ' · ' + (Tr 'seria') + ' ' + [int]$g.seria.m + ' ' + (Tr 'bez przycięć') + $(if ([int]$g.seria.m -ge 3 -and [int]$g.seria.m -ge [int]$g.seria.mMax) { ' ★' } else { '' }) }   # v33
    }
    $et = 'na limicie'; try { $et = Get-EtykietaCelu } catch {}
    $wyn = (@($(if ($v1) { (Tr $et) + ' ' + $v1 }), $(if ($v2) { "$v2 ms" }), $(if ($v3) { $v3 + ' ' + (Tr 'kl/s') }), $(if ($v4) { (Tr 'w walce') + ' ' + $v4 + '/h' })) | Where-Object { $_ }) -join ' · '   # v20; v31: w walce
    $w = [ordered]@{ stan = $stan; naglowek = $nag; podpis = $pod; v1 = $v1; l1 = (Tr $et); v2 = $v2; l2 = (Tr 'opóźnienie ms'); v3 = $v3; l3 = (Tr 'prawdziwe kl/s'); stopka = $sto; graj = (Tr 'Graj')
                     status = $nag + $(if ($pod) { ' · ' + $pod } else { '' }); wyniki = $wyn; lgot = (Tr 'Gotowość'); lrap = (Tr 'Raport'); v4 = $v4; l4 = (Tr 'przycięcia w walce na godz.') }   # v20: wiersze dla skórki v2; v31: v4 / l4 na końcu (skórka czyta wiersze 1–15)
    return (($w.Keys | ForEach-Object { $_ + '=' + ([string]$w[$_] -replace '[\r\n]', ' ') }) -join "`n") + "`n"
}
function Save-Widzet([switch]$Wymus, [switch]$Wylaczony) {   # tylko przy zmianie (i tylko z zainstalowanym widżetem)
    if (-not $script:widzetWl -and -not $Wymus) { return }
    try {
        $t = $(if ($Wylaczony) { "stan=off`nnaglowek=$(Tr 'COD Godmode nie działa')`npodpis=`nv1=`nl1=`nv2=`nl2=`nv3=`nl3=`nstopka=`ngraj=$(Tr 'Graj')`nstatus=$(Tr 'COD Godmode nie działa')`nwyniki=`nlgot=$(Tr 'Gotowość')`nlrap=$(Tr 'Raport')`n" } else { Get-WidzetTekst })
        if (-not $Wymus -and -not $Wylaczony -and $t -eq $script:widzetOst) { return }
        if (-not (Test-Path $godmodeLocal)) { New-Item -ItemType Directory -Force -Path $godmodeLocal | Out-Null }
        [IO.File]::WriteAllText($widzetPath, $t, $utf8); $script:widzetOst = $t
    } catch {}
}
$script:widzetAkcjaRes = $null   # v20.1: plik akcji w @Resources skórki (Rainmeter zapisuje tylko w folderze skórek)
function Receive-WidzetAkcja {   # kliknięcie w widżecie (Rainmeter !WriteKeyValue) → akcja jak z menu
    if (-not $script:widzetAkcjaRes) { try { $sk = Get-RainmeterSkorki; if ($sk) { $script:widzetAkcjaRes = Join-Path $sk 'COD Godmode\@Resources\akcja.ini' } } catch {} }
    foreach ($pa in @($script:widzetAkcjaRes, $widzetAkcjaPath)) {
        if (-not $pa -or -not [IO.File]::Exists($pa)) { continue }
        $a = ''; $wt = [datetime]::MinValue; $tx = ''
        try { $wt = [IO.File]::GetLastWriteTime($pa); $tx = [IO.File]::ReadAllText($pa) } catch { continue }
        if ($tx -match '(?m)^[ \t]*Nazwa[ \t]*=[ \t]*(\w+)') { $a = $matches[1] } else { continue }   # pusty (już obsłużony)
        try { [IO.File]::Delete($pa) } catch { try { [IO.File]::WriteAllText($pa, "[Akcja]`r`nNazwa=`r`n") } catch {} }   # plik zapisany przez Rainmeter jako administrator – gdy nie da się usunąć, czyścimy
        if (((Get-Date) - $wt).TotalSeconds -gt 30) { continue }
        if (@('panel', 'graj', 'raport', 'testab', 'ustawienia') -contains $a) { LogZ ('Widżet: ' + $a); Set-Akcja $a; return }
    }
}
function Get-WersjaSkorki([string]$Tekst) { if ($Tekst -match '(?m)^WersjaSkorki=(\d+)') { return [int]$matches[1] }; return 1 }
function Set-WidzetPliki([string]$Sk) {   # v20: skórka, ścieżki danych, czcionki (Anurati / Quicksand z innych skórek, gdy są) – bez wywoływania Rainmetera
    $cel = Join-Path $Sk 'COD Godmode'; $st = Join-Path $cel 'Status'; $res = Join-Path $cel '@Resources'; $fo = Join-Path $res 'Fonts'
    foreach ($d in $st, $res) { if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null } }
    $u16 = New-Object System.Text.UnicodeEncoding($false, $true)   # Rainmeter: pliki ini w UTF-16 LE (polskie znaki)
    $src = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'widzet\Status.ini'), [Text.Encoding]::UTF8)
    $iniCel = Join-Path $st 'Status.ini'
    if ([IO.File]::Exists($iniCel)) {   # rozmiar (kółko myszy) i wyrównanie (menu skórki) zostają – od skórki v2 te same jednostki
        try {
            $stary = [IO.File]::ReadAllText($iniCel)
            if ((Get-WersjaSkorki $stary) -ge 2 -and (Get-WersjaSkorki $src) -ge 2) {
                foreach ($zm in 'Skala', 'WyrTryb') {   # v20.2: wartość zapamiętana przed sprawdzeniem źródła (dawniej drugie -match nadpisywało $matches → pusta „Skala=” i rozjechany widżet)
                    $mS = [regex]::Match($stary, '(?m)^' + $zm + '=[ \t]*(-?\d+(\.\d+)?)[ \t]*\r?$')
                    if ($mS.Success -and [regex]::IsMatch($src, '(?m)^' + $zm + '=')) { $src = [regex]::Replace($src, '(?m)^' + $zm + '=[^\r\n]*', ($zm + '=' + $mS.Groups[1].Value)) }
                }
            }
        } catch {}
    }
    [IO.File]::WriteAllText($iniCel, $src, $u16)
    [IO.File]::WriteAllText((Join-Path $res 'Sciezka.inc'), ("[Variables]`r`nPlik=" + $widzetPath + "`r`nAkcja=" + $widzetAkcjaPath + "`r`n"), $u16)
    Copy-Item (Join-Path $PSScriptRoot 'ikony\godmode_64.png') (Join-Path $res 'godmode.png') -Force
    try { Copy-Item (Join-Path $PSScriptRoot 'ikony\godmode_nazwa.png') (Join-Path $res 'nazwa.png') -Force -ErrorAction Stop } catch { LogZ ('Widżet: brak znaku słownego – ' + $_.Exception.Message) }   # v35
    $tyt = $null; $txt = $null
    foreach ($fd in @(Get-ChildItem $Sk -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'COD Godmode' })) {
        $ff = Join-Path $fd.FullName '@Resources\Fonts'; if (-not (Test-Path $ff)) { continue }
        foreach ($f in @(Get-ChildItem $ff -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match '^\.(otf|ttf)$' })) {
            if (-not $tyt -and $f.BaseName -match '^Anurati') { $tyt = $f }
            if (-not $txt -and $f.BaseName -match '^Quicksand') { $txt = $f }
        }
    }
    if ($tyt -or $txt) { if (-not (Test-Path $fo)) { New-Item -ItemType Directory -Force -Path $fo | Out-Null }; foreach ($f in @($tyt, $txt)) { if ($f) { Copy-Item $f.FullName (Join-Path $fo $f.Name) -Force } } }
    $styl = "[Variables]`r`nCzcionkaTytul=" + $(if ($tyt) { 'Anurati' } else { 'Segoe UI Variable Display' }) + "`r`nCzcionka=" + $(if ($txt) { 'Quicksand' } else { 'Segoe UI Variable Text' }) + "`r`nOdstepTytul=" + $(if ($tyt) { '10' } else { '4' }) + "`r`n"
    [IO.File]::WriteAllText((Join-Path $res 'Styl.inc'), $styl, $u16)
    return $(if ($tyt -or $txt) { 'czcionki ze skórek: ' + ((@($tyt, $txt) | Where-Object { $_ } | ForEach-Object { $_.Name }) -join ', ') } else { 'czcionki Windows' })
}
function Update-WidzetSkorka {   # v20: przy starcie – zainstalowana skórka starsza niż w programie → nowe pliki (Rainmeter wczyta je przy odświeżeniu)
    if (-not $script:widzetWl) { return }
    try {
        $sk = Get-RainmeterSkorki; $iniCel = Join-Path $sk 'COD Godmode\Status\Status.ini'
        $nowa = Get-WersjaSkorki ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'widzet\Status.ini'), [Text.Encoding]::UTF8)); $jest = Get-WersjaSkorki ([IO.File]::ReadAllText($iniCel))
        if ($jest -lt $nowa) { $o = Set-WidzetPliki $sk; LogZ ("Widżet: skórka v$jest → v$nowa ($o) – Rainmeter wczyta ją przy odświeżeniu") }
    } catch { LogZ ('Widżet: aktualizacja skórki – ' + $_.Exception.Message) }
}
function Install-Widzet {   # skórka do folderu Rainmeter + włączenie (Rainmeter sam – bez zmian w Windows)
    $exe = Get-RainmeterExe; $sk = Get-RainmeterSkorki
    if (-not $exe -or -not $sk) { Show-Balon 'Widżet na pulpit' 'Widżet działa w programie Rainmeter (rainmeter.net) – po jego instalacji wybierz tę opcję jeszcze raz.' 'info'; return }
    try {
        $o = Set-WidzetPliki $sk
        $script:widzetWl = $true; Save-Widzet -Wymus
        $znana = $false; try { $znana = [bool](Select-String -Path (Join-Path $env:APPDATA 'Rainmeter\Rainmeter.ini') -Pattern '^\[COD Godmode\\Status\]' -Quiet) } catch {}
        $bang = $(if ($znana) { '!ActivateConfig "COD Godmode\Status" "Status.ini"' } else { '[!RefreshApp][!Delay 3000][!ActivateConfig "COD Godmode\Status" "Status.ini"]' })   # jedno wywołanie = jedno okno zgody, gdy Rainmeter działa jako administrator
        try { Start-Process $exe -ArgumentList $bang -ErrorAction Stop }
        catch { LogZ ('Widżet: Rainmeter nie przyjął polecenia – ' + $_.Exception.Message); Show-Balon 'Widżet na pulpit' 'Skórka jest gotowa – włącz ją w Rainmeterze: ikona Rainmetera → Skórki → COD Godmode → Status → Status.ini.' 'info'; return }
        LogZ ('Widżet: zainstalowany w Rainmeter (' + (Join-Path $sk 'COD Godmode') + ', ' + $o + ')')
        Show-Balon 'Widżet na pulpit' 'Widżet COD Godmode jest na pulpicie – przeciągnij go myszą, kółkiem zmienisz rozmiar.' 'info'
    } catch { LogZ ('Widżet: ' + $_.Exception.Message); Show-Balon 'Widżet na pulpit' ('Nie udało się: ' + $_.Exception.Message) 'warn' }
}

$zasobnikKoloSrc = @'
using System.Drawing;
using System.Windows.Forms;
public class ZasobnikKolory : ProfessionalColorTable {
    static readonly Color Bg = Color.FromArgb(32, 32, 32);
    static readonly Color Sel = Color.FromArgb(55, 55, 55);
    static readonly Color Ram = Color.FromArgb(70, 70, 70);
    public override Color ToolStripDropDownBackground { get { return Bg; } }
    public override Color ImageMarginGradientBegin { get { return Bg; } }
    public override Color ImageMarginGradientMiddle { get { return Bg; } }
    public override Color ImageMarginGradientEnd { get { return Bg; } }
    public override Color MenuBorder { get { return Ram; } }
    public override Color MenuItemBorder { get { return Sel; } }
    public override Color MenuItemSelected { get { return Sel; } }
    public override Color MenuItemSelectedGradientBegin { get { return Sel; } }
    public override Color MenuItemSelectedGradientEnd { get { return Sel; } }
    public override Color MenuItemPressedGradientBegin { get { return Sel; } }
    public override Color MenuItemPressedGradientEnd { get { return Sel; } }
    public override Color SeparatorDark { get { return Ram; } }
    public override Color SeparatorLight { get { return Bg; } }
}
'@
if (-not ('ZasobnikKolory' -as [type])) {   # v5: kompilacja raz do DLL
    try { if (Get-Command Add-TypeCache -ErrorAction SilentlyContinue) { [void](Add-TypeCache 'ZasobnikKolory' $zasobnikKoloSrc @('System.Windows.Forms', 'System.Drawing')) } } catch {}
    if (-not ('ZasobnikKolory' -as [type])) { try { Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition $zasobnikKoloSrc } catch {} }
}
$script:akcja = $null
# v4: akcje z menu, ikony, panelu i powiadomień – krótki zegar akcji (start na żądanie), wykonanie poza obsługą kliknięcia
$script:tAkcja = New-Object System.Windows.Forms.Timer; $script:tAkcja.Interval = 40
function Set-Akcja([string]$A) { if (-not $A) { return }; $script:akcja = $A; try { $script:tAkcja.Interval = 40; $script:tAkcja.Start() } catch {} }
function Invoke-TickAkcja {   # akcje z ikony, menu i paneli – po jednej, poza zagnieżdżonym panelem
    $script:tAkcja.Stop()
    if ($script:wTicku) { $script:tAkcja.Interval = 200; $script:tAkcja.Start(); return }   # po zamknięciu panelu
    $a = $script:akcja; $script:akcja = $null
    if ($a) { $script:wTicku = $true; try { Invoke-Akcja $a } catch { Write-BladZegara $_ } finally { $script:wTicku = $false } }
    if ($script:akcja) { $script:tAkcja.Interval = 40; $script:tAkcja.Start() }   # kolejna akcja z panelu
    if ($script:koniec) { [System.Windows.Forms.Application]::ExitThread() }
}
$menu = New-Object System.Windows.Forms.ContextMenuStrip
try { $menu.Renderer = New-Object System.Windows.Forms.ToolStripProfessionalRenderer((New-Object ZasobnikKolory)) } catch {}
$menu.ShowImageMargin = $false; $menu.BackColor = [System.Drawing.Color]::FromArgb(32, 32, 32); $menu.ForeColor = [System.Drawing.Color]::FromArgb(240, 240, 240)
$fMenu = New-Object System.Drawing.Font('Segoe UI', 10); $fMenuB = New-Object System.Drawing.Font('Segoe UI Semibold', 10)
function Add-Pozycja([string]$t, [string]$a, [switch]$Gruba) {
    $i = $menu.Items.Add((Tr $t)); $i.AccessibleName = $t; $i.Font = $(if ($Gruba) { $fMenuB } else { $fMenu }); $i.ForeColor = [System.Drawing.Color]::FromArgb(240, 240, 240)
    $i.Padding = New-Object System.Windows.Forms.Padding(4, 3, 4, 3); $i.Tag = $a
    $i.add_Click({ param($s, $e) Set-Akcja ([string]$s.Tag) })
}
Add-Pozycja 'Graj' 'graj' -Gruba
Add-Pozycja 'Otwórz COD Godmode' 'okno'   # v43
Add-Pozycja 'Gotowość do gry' 'panel'
Add-Pozycja 'Autopilot' 'autopilot'   # v43: dawniej „Test A/B ustawień…” (ręczny test nadal działa, gdy już trwa)
if (Get-RainmeterExe) { Add-Pozycja 'Widżet na pulpit (Rainmeter)' 'widzet' }   # v19
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
Add-Pozycja 'Raport sesji' 'raport'
Add-Pozycja 'Karta ostatniej sesji (do schowka)' 'karta'   # v32: obrazek PNG – Discord: Ctrl+V
Add-Pozycja 'Dziennik trybu gry' 'dziennik'
Add-Pozycja 'Ustawienia…' 'ustawienia'
Add-Pozycja 'Sprawdź aktualizacje' 'aktualizacje'; $script:miAkt = $menu.Items[$menu.Items.Count - 1]   # v9: po wykryciu nowej wersji – „Zainstaluj …”
Add-Pozycja 'Zgłoś problem…' 'zglos'   # v13
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
Add-Pozycja 'Zamknij (do następnego startu Windows)' 'zamknij'
$tray.ContextMenuStrip = $menu
$menu.add_Opening({ try { Convert-TrMenu $menu.Items } catch {} })   # v11: język (także po zmianie w Ustawieniach)
# v43.2 (2.0.2): pojedyncze kliknięcie = panel (drugie go zamyka), dwuklik = główne okno. Panel czeka 0,22 s, żeby przy dwukliku w ogóle się nie pokazał;
#      przy wolniejszym dwukliku panel się chowa i otwiera się okno.
$script:dwuklik = $null; $script:tKlik = New-Object System.Windows.Forms.Timer; $script:tKlik.Interval = 220
$script:tKlik.add_Tick({ $script:tKlik.Stop(); Set-Akcja 'panel' })
function Invoke-KlikIkony {
    try { Hide-CodPodglad } catch {}
    if ($script:dwuklik -and ((Get-Date) - $script:dwuklik).TotalMilliseconds -lt 700) { return }
    $zam = $false; try { $zam = Close-CodPanel } catch {}
    if (-not $zam) { $script:tKlik.Stop(); $script:tKlik.Start() }
}
function Invoke-DwuklikIkony { $script:tKlik.Stop(); $script:dwuklik = Get-Date; try { Hide-CodPodglad } catch {}; try { [void](Close-CodPanel) } catch {}; Set-Akcja 'okno' }
$tray.add_MouseClick({ param($s, $e) if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { Invoke-KlikIkony } })   # v5: drugie kliknięcie zamyka panel
$tray.add_MouseDoubleClick({ param($s, $e) if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { Invoke-DwuklikIkony } })
$tray.add_MouseDown({ param($s, $e) if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Right) { try { Hide-CodPodglad } catch {} } })
$script:balonAkcja = $null; $script:balonUkryj = $null
$tray.add_BalloonTipClicked({ if ($script:balonAkcja) { Set-Akcja $script:balonAkcja } })

# v3: powiadomienia Windows z nazwą i ikoną COD Godmode – rejestracja AppUserModelId (HKCU, jak instalator) i powiadomienie Windows
$script:aumid = 'COD.Godmode'; $script:toastOk = $false; $script:toasty = @{}
function Register-Aumid {
    try {
        $k = 'HKCU:\Software\Classes\AppUserModelId\' + $script:aumid
        if (-not (Test-Path $k)) { New-Item -Path $k -Force | Out-Null }
        Set-ItemProperty -Path $k -Name DisplayName -Value 'COD Godmode'
        $png = Join-Path $PSScriptRoot 'ikony\godmode_256.png'; if (Test-Path $png) { Set-ItemProperty -Path $k -Name IconUri -Value $png }
        New-ItemProperty -Path $k -Name ShowInSettings -Value 1 -PropertyType DWord -Force | Out-Null
        return $true
    } catch { LogZ ('Powiadomienia: rejestracja – ' + $_.Exception.Message); return $false }
}
try {
    [void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
    [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
    if (-not $TestPanel) { $script:toastOk = Register-Aumid }
} catch { LogZ ('Powiadomienia Windows niedostępne – dymki z ikony: ' + $_.Exception.Message) }
# v6: przyciski w powiadomieniach – otwierane przez Windows (protokół: plik, steam:, ms-settings:), bez czekania na ten program;
# „Przypomnij później” = drzemka systemowa Windows (3 godziny albo jutro). Rodzaj = prefiks klucza powiadomienia albo nazwa.
function Get-PrzyciskiToastu([string]$Rodzaj) {
    $u = { param($p) if ($p -and (Test-Path $p)) { ([Uri]$p).AbsoluteUri } else { $null } }
    $logG = Join-Path $PSScriptRoot 'Graj_COD.log'
    $lnkG = Join-Path ([Environment]::GetFolderPath('Programs')) 'COD Godmode\COD Godmode - Graj.lnk'
    $l = @()
    switch -Regex ($Rodzaj) {
        '^(raport|benchwyn)$' { $l += @{ t = 'Otwórz raport'; uri = (& $u $raportPath) }; $l += @{ t = 'Dziennik sesji'; uri = (& $u $logG) } }
        '^tydz' { $sk = $null; try { $sk = Get-RaportSkok 's-tyg' 'raport_tygodnie' } catch {}; $l += @{ t = 'Tygodnie w raporcie'; uri = (& $u $sk) }; $l += @{ t = 'Raport'; uri = (& $u $raportPath) } }
        '^bench$' { $l += @{ t = 'Graj i zrób benchmark'; uri = (& $u $lnkG) }; $l += @{ drzemka = $true } }
        '^akt$' { $l += @{ t = 'Graj'; uri = (& $u $lnkG) } }
        '^steam$' { $l += @{ t = 'Otwórz Steam'; uri = 'steam://nav/downloads' } }
        '^(restart|windows)$' { $l += @{ t = 'Windows Update'; uri = 'ms-settings:windowsupdate' }; $l += @{ drzemka = $true } }
        '^program$' { $l += @{ t = 'Zainstaluj'; uri = (& $u $aktLnk) }; if ($script:akt.info -and $script:akt.info.url) { $l += @{ t = 'Co nowego'; uri = [string]$script:akt.info.url } }; $l += @{ drzemka = $true } }   # v9
        '^program(ok|info)$' { if ($script:akt.info -and $script:akt.info.url) { $l += @{ t = 'Co nowego'; uri = [string]$script:akt.info.url } } }
        '^(awaria|test)$' { $l += @{ t = 'Dziennik sesji'; uri = (& $u $logG) }; if ($Rodzaj -eq 'test') { $l += @{ drzemka = $true } } }
    }
    return @($l | Where-Object { $_.drzemka -or $_.uri })
}
function Show-Toast([string]$Tytul, [string]$Tekst, [string]$Stan, [string]$Akcja, [string]$Rodzaj = '') {
    if (-not $script:toastOk) { return $false }
    try {
        $e = { param($s) [System.Security.SecurityElement]::Escape([string]$s) }
        $launch = ''
        if ($Akcja -eq 'raport' -and $raportPath -and (Test-Path $raportPath)) { $launch = ' activationType="protocol" launch="' + (& $e ([Uri]$raportPath).AbsoluteUri) + '"' }
        elseif ($Akcja) { $lk = Get-KlikSkrot $Akcja; if ($lk) { $launch = ' activationType="protocol" launch="' + (& $e ([Uri]$lk).AbsoluteUri) + '"' } }   # v23: kliknięcie w treść – skrót .lnk (zamiast zdarzenia WinRT)
        $audio = if (@('warn', 'crit') -contains $Stan) { '' } else { '<audio silent="true"/>' }
        $akc = ''   # v6: przyciski
        $pz = @(); try { $pz = @(Get-PrzyciskiToastu $Rodzaj) } catch {}
        if ($pz.Count) {
            $akc = '<actions>'
            if (@($pz | Where-Object { $_.drzemka }).Count) { $akc += '<input id="drzemka" type="selection" defaultInput="1440"><selection id="180" content="' + (& $e (Tr 'Za 3 godziny')) + '"/><selection id="1440" content="' + (& $e (Tr 'Jutro')) + '"/></input>' }
            foreach ($b in $pz) { if ($b.uri) { $akc += '<action content="' + (& $e (Tr $b.t)) + '" activationType="protocol" arguments="' + (& $e $b.uri) + '"/>' } }
            if (@($pz | Where-Object { $_.drzemka }).Count) { $akc += '<action activationType="system" arguments="snooze" hint-inputId="drzemka" content="' + (& $e (Tr 'Przypomnij później')) + '"/>' }
            $akc += '</actions>'
        }
        $x = '<toast' + $launch + '><visual><binding template="ToastGeneric"><text>' + (& $e $Tytul) + '</text><text>' + (& $e $Tekst) + '</text></binding></visual>' + $akc + $audio + '</toast>'
        $doc = New-Object Windows.Data.Xml.Dom.XmlDocument; $doc.LoadXml($x)
        $t = [Windows.UI.Notifications.ToastNotification]::new($doc); $t.Group = 'COD Godmode'
        if ($Rodzaj) { try { $t.Tag = ($Rodzaj -replace '[^\w]', '').Substring(0, [Math]::Min(16, ($Rodzaj -replace '[^\w]', '').Length)) } catch {} }   # v6: nowe powiadomienie tego rodzaju zastępuje poprzednie
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($script:aumid).Show($t)
        return $true
    } catch { LogZ ('Powiadomienie Windows: ' + $_.Exception.Message + ' – dymek z ikony'); $script:toastOk = $false; return $false }
}
function Receive-KlikniecieToast {
    foreach ($ev in @(Get-Event -ErrorAction SilentlyContinue | Where-Object { $_.SourceIdentifier -like 'GodmodeToast_*' })) {
        $a = [string]$ev.MessageData; try { Remove-Event -EventIdentifier $ev.EventIdentifier } catch {}
        if ($a) { Invoke-Akcja $a }
    }
    foreach ($id in @($script:toasty.Keys)) {   # sprzątanie po 6 h
        if (((Get-Date) - $script:toasty[$id]).TotalHours -ge 6) { try { Unregister-Event -SourceIdentifier $id } catch {}; $script:toasty.Remove($id) }
    }
}
# Powiadomienie: najpierw powiadomienie Windows z nazwą i ikoną COD Godmode, a gdy niedostępne – dymek z ikony przy zegarze
# (w trakcie gry pełnoekranowej Windows sam je wycisza)
function Show-Balon([string]$Tytul, [string]$Tekst, [string]$Stan = 'info', [string]$Akcja = '', [string]$Rodzaj = '') {
    if ($Rodzaj -and @('programinfo', 'raport', 'akt', 'bench', 'benchwyn', 'tydz', 'restart') -contains $Rodzaj -and (Test-TylkoWazne)) { LogZ ('Powiadomienie pominięte (tylko najważniejsze): ' + $Tytul); return }   # v41
    $Tytul = Tr $Tytul; $Tekst = Tr $Tekst   # v11: język
    if (Show-Toast $Tytul $Tekst $Stan $Akcja $Rodzaj) { LogZ ('Powiadomienie: ' + $Tytul + $(if ($Tekst) { ' – ' + $Tekst } else { '' })); return }
    try {
        if (-not $tray.Visible) { $tray.Visible = $true; $script:balonUkryj = (Get-Date).AddSeconds(12) }   # w trakcie sesji ikonę pokazuje tryb gry – nasza tylko na chwilę
        $ik = switch ($Stan) { 'crit' { [System.Windows.Forms.ToolTipIcon]::Error } 'warn' { [System.Windows.Forms.ToolTipIcon]::Warning } default { [System.Windows.Forms.ToolTipIcon]::Info } }
        $script:balonAkcja = $(if ($Akcja) { $Akcja } else { $null })
        $tx = if ($Tekst.Length -gt 250) { $Tekst.Substring(0, 249) + '…' } else { $Tekst }
        $tray.ShowBalloonTip(8000, $(if ($Tytul.Length -gt 60) { $Tytul.Substring(0, 59) + '…' } else { $Tytul }), $(if ($tx) { $tx } else { ' ' }), $ik)
        LogZ ('Powiadomienie: ' + $Tytul + $(if ($Tekst) { ' – ' + $Tekst } else { '' }))
    } catch {}
}
function Select-PowiadomieniaWazne($Linie) {   # v41: z trybu gry tylko oznaczone jako ważne; z tym samym tytułem – tylko ostatnie
    $tw = Test-TylkoWazne; $ost = [ordered]@{}
    foreach ($x in @($Linie | Where-Object { $_ -and $_.Trim() })) {
        $o = $null; try { $o = $x | ConvertFrom-Json } catch {}; if (-not $o) { continue }
        if ($tw -and -not $o.w) { LogZ ('Powiadomienie pominięte (tylko najważniejsze): ' + [string]$o.t); continue }
        if ($ost.Contains([string]$o.t)) { $ost.Remove([string]$o.t) }; $ost[[string]$o.t] = $x
    }
    return @($ost.Values)
}
function Show-PowiadomieniaZKolejki {
    try { Show-PowiadomieniaOdlozone } catch {}   # v33
    try {
        if (-not (Test-Path $powiadomieniaPath)) { return }
        if ((Get-Item $powiadomieniaPath).Length -eq 0) { return }
        $l = @([IO.File]::ReadAllLines($powiadomieniaPath, $utf8)); [IO.File]::WriteAllText($powiadomieniaPath, '', $utf8)
        $l = @(Select-PowiadomieniaWazne $l); $l = @($l | Where-Object { $_ -and $_.Trim() -and -not (Add-PowiadomienieOdlozone $_) })   # v33: w ciszy nocnej – odłożone, nie pominięte
        foreach ($x in $l) { if ($x.Trim()) { try { $o = $x | ConvertFrom-Json; $typ = $(if ([string]$o.t -match '(?i)awari|wywali') { 'awaria' } else { 'tryb' }); $wl = 'ok'; try { $wl = Test-PowiadomienieWl $typ ([string]$o.s) } catch {}; if ($wl -eq 'ok') { Show-Balon ([string]$o.t) ([string]$o.x) ([string]$o.s) ([string]$o.a) $typ } else { LogZ ('Powiadomienie pominięte (' + $wl + '): ' + [string]$o.t) } } catch {} } }   # v5: rodzaj + cisza nocna
    } catch {}
}
# v33: powiadomienia trybu gry z ciszy nocnej – zapisane i pokazane po jej końcu (najwyżej 18 h; awarie i stan „crit” jak dotąd od razu)
function Add-PowiadomienieOdlozone([string]$X) {   # $true = odłożone (trwa cisza nocna)
    try {
        $o = $X | ConvertFrom-Json; $typ = $(if ([string]$o.t -match '(?i)awari|wywali') { 'awaria' } else { 'tryb' })
        $wl = 'ok'; try { $wl = Test-PowiadomienieWl $typ ([string]$o.s) } catch {}
        if ($wl -ne 'cisza') { return $false }
        if (-not (Test-Path $godmodeLocal)) { New-Item -ItemType Directory -Force -Path $godmodeLocal | Out-Null }
        [IO.File]::AppendAllText($script:powOdlozPath, $X.Trim() + "`r`n", $utf8)
        LogZ ('Powiadomienie odłożone do końca ciszy nocnej: ' + [string]$o.t)
        return $true
    } catch { return $false }
}
function Show-PowiadomieniaOdlozone {
    if (-not (Test-Path $script:powOdlozPath) -or (Get-Item $script:powOdlozPath).Length -eq 0) { return }
    $l = @([IO.File]::ReadAllLines($script:powOdlozPath, $utf8) | Where-Object { $_ -and $_.Trim() }); if (-not $l.Count) { return }
    $o0 = $null; try { $o0 = $l[0] | ConvertFrom-Json } catch {}
    $wl = 'ok'; if ($o0) { try { $wl = Test-PowiadomienieWl 'tryb' ([string]$o0.s) } catch {} }
    if ($wl -eq 'cisza') { return }   # cisza trwa – czekamy
    [IO.File]::WriteAllText($script:powOdlozPath, '', $utf8); $l = @(Select-PowiadomieniaWazne $l)   # v41
    foreach ($x in $l) {
        try {
            $o = $x | ConvertFrom-Json
            $wiek = 0.0; try { $wiek = ((Get-Date) - [datetime]::Parse([string]$o.czas, [Globalization.CultureInfo]::InvariantCulture)).TotalHours } catch {}
            if ($wiek -gt 18) { LogZ ('Powiadomienie odłożone – za stare (' + [int]$wiek + ' h): ' + [string]$o.t); continue }
            $typ = $(if ([string]$o.t -match '(?i)awari|wywali') { 'awaria' } else { 'tryb' })
            if ($wl -eq 'ok') { Show-Balon ([string]$o.t) ([string]$o.x) ([string]$o.s) ([string]$o.a) $typ } else { LogZ ('Powiadomienie pominięte (' + $wl + '): ' + [string]$o.t) }
        } catch {}
    }
}
# Powiadomienia z wyniku sprawdzenia – każde raz (pamięć w %LOCALAPPDATA%\COD_Godmode\zasobnik.json)
function Get-TypPowiadomienia([string]$Klucz) {   # v5: rodzaj z prefiksu klucza (Ustawienia → Powiadomienia)
    switch -Regex ($Klucz) { '^(akt|steam|nv):' { 'aktualizacja' } '^restart:' { 'windows' } '^bench(wyn)?:' { 'bench' } '^tydz:' { 'tydzien' } default { '' } }
}
function Send-Raz([string]$Klucz, [string]$Tytul, [string]$Tekst, [string]$Stan = 'info', [string]$Akcja = 'panel') {
    if ($script:pamiec.powiadomione.ContainsKey($Klucz)) { return }
    $wl = 'ok'; try { $wl = Test-PowiadomienieWl (Get-TypPowiadomienia $Klucz) $Stan } catch {}
    if ($wl -eq 'cisza') { return }   # pokażemy po ciszy nocnej (przy kolejnym sprawdzeniu)
    if ($wl -eq 'wylaczone') { $script:pamiec.powiadomione[$Klucz] = (Get-Date).ToString('s'); Save-Pamiec; LogZ ('Powiadomienie wyłączone w Ustawieniach: ' + $Tytul); return }
    $script:pamiec.powiadomione[$Klucz] = (Get-Date).ToString('s'); Save-Pamiec
    Show-Balon $Tytul $Tekst $Stan $Akcja ($Klucz -replace ':.*$', '')   # v6: rodzaj = prefiks klucza (przyciski, Tag)
}
function Update-PoSprawdzeniu {
    Update-Ikona
    $g = $script:got; if (-not $g) { return }
    $n = @(Get-UwagiGotowosci).Count
    LogZ ('Gotowość: ' + $(if ($n) { "$n " + (Get-Odmiana $n 'uwaga' 'uwagi' 'uwag') + ' – ' + ((Get-UwagiGotowosci) -join '; ') } else { 'gotowy do gry' }))
    $aktBezGraf = $(if ($g.kps -and $g.kps.aktualizacja) { (@(([string]$g.kps.aktualizacja) -split '; (?=zmienione ustawienia grafiki)') | Where-Object { $_ -and $_ -notlike 'zmienione ustawienia grafiki*' }) -join '; ' } else { '' })   # v21
    if ($aktBezGraf) { Send-Raz ('akt:' + $g.kps.sterownik + ':' + $g.gra) 'Nowa wersja przed grą' ($aktBezGraf -replace ' – pierwsze uruchomienie potrwa', '. Pierwsze uruchomienie potrwa') 'info' }
    if ($script:pytajWzorzec -and $g.kontrola -and $g.czas -and [datetime]$g.czas -gt $script:pytajWzorzec) {   # v21: pierwsze sprawdzenie po sesji – zmienione ustawienia gry → pytanie
        $script:pytajWzorzec = $null
        if (-not $script:sesja -and -not $script:graDziala -and @(Get-ZmianyUstawienLista).Count) { Set-Akcja 'wzorzec-pytaj' }
    }
    if ($g.kps -and @($g.kps.uwagi | Where-Object { $_ -like 'gra czeka na aktualizację*' }).Count) { Send-Raz ('steam:' + $g.gra + ':' + (Get-Date).ToString('yyyyMMdd')) 'Call of Duty czeka na aktualizację' 'Zaktualizuj grę w Steam przed meczem – inaczej Steam zrobi to przy starcie.' 'warn' }
    if ($g.kps -and @($g.kps.uwagi | Where-Object { $_ -like 'Windows czeka na restart*' }).Count) { Send-Raz ('restart:' + (Get-Date).ToString('yyyyMMdd')) 'Windows czeka na restart' 'Zrób restart przed grą – aktualizacja Windows nie wejdzie w trakcie meczu.' 'warn' }
    if ($g.bench -and -not $g.bench.po -and $g.bench.dni -le 14) { Send-Raz ('bench:' + $g.bench.klucz) 'Zrób benchmark po zmianie' ('Po zmianie (' + (Get-OpisZmiany $g.bench.zmiana) + ') uruchom benchmark w grze przed pierwszym meczem – porównam go z poprzednią wersją (ta sama mapa i render).') 'info' }
    if ($g.bench -and $g.bench.po -and $g.bench.dni -le 30) {   # v3: wynik benchmarku po zmianie – raz
        $bz = $g.bench
        $pr = { param($d) if ($null -eq $d) { '—' } elseif ([Math]::Abs([double]$d) -lt 0.5) { 'bez zmian' } else { $(if ($d -gt 0) { '+' } else { '−' }) + ([string][Math]::Abs([Math]::Round([double]$d, 1))).Replace('.', ',') + '%' } }
        $tx = if ($bz.przed -and $null -ne $bz.dFps -and [Math]::Abs([double]$bz.dFps) -lt 0.5 -and ($null -eq $bz.dLow -or [Math]::Abs([double]$bz.dLow) -lt 0.5)) { 'Prawdziwe {0} fps, 1% low {1} – bez zmian względem ostatniego benchmarku przed zmianą (ta sama mapa, render i limit).' -f [int]$bz.po.fps, [int]$bz.po.low1 }
              elseif ($bz.przed) { 'Prawdziwe {0} fps ({1}), 1% low {2} ({3}) względem ostatniego benchmarku przed zmianą – ta sama mapa, render i limit.' -f [int]$bz.po.fps, (& $pr $bz.dFps), [int]$bz.po.low1, (& $pr $bz.dLow) }
              else { 'Prawdziwe {0} fps, 1% low {1}. Przed zmianą nie było benchmarku z tą samą mapą, renderem i limitem – ten będzie punktem odniesienia.' -f [int]$bz.po.fps, [int]$bz.po.low1 }
        Send-Raz ('benchwyn:' + $bz.klucz) ('Benchmark po zmianie: ' + (Get-OpisZmiany $bz.zmiana)) $tx 'info' 'raport'
    }
    if ($g.kontrola) { foreach ($x in @($g.kontrola.uwagi | Where-Object { $_ -match 'NVIDIA - ' })) { Send-Raz ('nv:' + $x) 'Sterownik NVIDIA zmienił ustawienie' (([string]$x -replace '^UWAGA: NVIDIA - ', '') -replace ' - zmienione w sterowniku.*$', ' – popraw w Panelu sterowania NVIDIA') 'warn' } }
}

# =====================================================================================================
# v9: aktualizacje z GitHub Releases; v10: repozytorium publiczne – zwykłe HTTPS (api.github.com), GitHub CLI tylko jako zapas.
# Sprawdzenie i pobranie w osobnym wątku; instalacja w osobnym procesie (instalator zamyka ikonę), tylko przy zamkniętej grze.
# =====================================================================================================
$skryptAkt = {
    param($gh, $repo, $tryb, $tag, $katalog, $digest, $rozmiar, $url)
    $ErrorActionPreference = 'Stop'
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
    function New-Wc {   # v10: HTTPS bez logowania (repozytorium publiczne)
        $c = New-Object System.Net.WebClient; $c.Encoding = [Text.Encoding]::UTF8
        $c.Headers['User-Agent'] = 'COD-Godmode-aktualizator'; $c.Headers['Accept'] = 'application/vnd.github+json'
        return $c
    }
    function Get-OpisBleduWeb($E) {
        $we = $E.Exception; while ($we -and -not ($we -is [System.Net.WebException])) { $we = $we.InnerException }
        if ($we -and $we.Response) { $k = [int]$we.Response.StatusCode; if ($k -eq 404) { return 'GitHub: brak opublikowanego wydania' }; if ($k -eq 403) { return 'GitHub: chwilowy limit zapytań – spróbuję później' }; return "GitHub: błąd HTTP $k" }
        return ('brak połączenia z GitHubem – ' + $E.Exception.Message)
    }
    function Invoke-Gh([string]$Arg, [int]$Sek) {   # wyjście gh w UTF-8 (opis wydania z polskimi znakami), bez okna
        $psi = New-Object System.Diagnostics.ProcessStartInfo $gh
        $psi.Arguments = $Arg; $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [Text.Encoding]::UTF8; $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
        foreach ($k in 'GH_NO_UPDATE_NOTIFIER', 'GH_PROMPT_DISABLED', 'NO_COLOR') { $psi.EnvironmentVariables[$k] = '1' }
        $p = [System.Diagnostics.Process]::Start($psi)
        $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync()
        if (-not $p.WaitForExit($Sek * 1000)) { try { $p.Kill() } catch {}; throw "GitHub CLI nie odpowiada ($Sek s)" }
        $p.WaitForExit()
        if ($p.ExitCode) { $m = ([string]$e.Result + ' ' + [string]$o.Result).Trim(); throw ('GitHub CLI: ' + $(if ($m) { ($m -split "`n")[0].Trim() } else { 'kod ' + $p.ExitCode })) }
        return [string]$o.Result
    }
    $w = @{ tryb = $tryb; czas = (Get-Date) }
    try {
        if ($tryb -eq 'sprawdz') {
            $tx = $null
            try { $tx = (New-Wc).DownloadString('https://api.github.com/repos/' + $repo + '/releases/latest'); $w.zrodlo = 'HTTPS' }
            catch { $bw = Get-OpisBleduWeb $_; if ($gh) { try { $tx = Invoke-Gh ('api repos/' + $repo + '/releases/latest') 60; $w.zrodlo = 'GitHub CLI' } catch { throw $bw } } else { throw $bw } }
            $j = $tx | ConvertFrom-Json
            $a = @($j.assets | Where-Object { $_.name -eq 'COD_Godmode_Setup.exe' }) | Select-Object -First 1
            $w.tag = [string]$j.tag_name; $w.wersja = ([string]$j.tag_name) -replace '^[vV]', ''; $w.url = [string]$j.html_url; $w.opis = [string]$j.body; $w.data = [string]$j.published_at
            if ($a) { $w.rozmiar = [long]$a.size; $w.digest = [string]$a.digest; $w.pobierz = [string]$a.browser_download_url } else { $w.blad = 'wydanie ' + $w.tag + ' nie ma pliku COD_Godmode_Setup.exe' }
        } else {
            if (-not (Test-Path $katalog)) { New-Item -ItemType Directory -Force -Path $katalog | Out-Null }
            $plik = Join-Path $katalog 'COD_Godmode_Setup.exe'
            if (Test-Path $plik) { Remove-Item $plik -Force }
            if ($url -match '^https://github\.com/') { try { (New-Wc).DownloadFile($url, $plik) } catch { if (Test-Path $plik) { Remove-Item $plik -Force }; if (-not $gh) { throw (Get-OpisBleduWeb $_) } } }   # v10: HTTPS
            if (-not (Test-Path $plik)) { if ($gh) { [void](Invoke-Gh ('release download ' + $tag + ' -R ' + $repo + ' -p COD_Godmode_Setup.exe -D "' + $katalog + '" --clobber') 600) } else { throw 'brak adresu pliku w wydaniu' } }
            if (-not (Test-Path $plik)) { throw 'pobrany plik nie istnieje' }
            $dl = (Get-Item $plik).Length
            if ([long]$rozmiar -and $dl -ne [long]$rozmiar) { Remove-Item $plik -Force; throw ('pobrany plik ma ' + $dl + ' B zamiast ' + $rozmiar + ' B') }
            $sha = (Get-FileHash $plik -Algorithm SHA256).Hash.ToLower()
            if ([string]$digest -match '^sha256:([0-9a-fA-F]{64})$') {
                if ($sha -ne $Matches[1].ToLower()) { Remove-Item $plik -Force; throw 'suma SHA-256 pliku nie zgadza się z GitHubem – plik usunięty' }
                $w.suma = 'suma SHA-256 zgodna z GitHubem'
            } else { $w.suma = 'GitHub nie podał sumy – sprawdzony rozmiar' }
            $w.plik = $plik; $w.sha = $sha
        }
    } catch { $w.blad = $_.Exception.Message }
    return $w
}
$script:akt = @{ bg = $null; ost = [datetime]::MinValue; nowa = $null; info = $null; blad = $null; instaluj = $false; wymus = $false; gotowa = $false; plik = $null; reczne = $false; cicho = $false; czekaInfo = $false; wynikSpr = $false; oczek = $null; ponow = $null; prob = 0 }   # v31: oczek – wersja z sygnału instalacji, ponow – ponowne sprawdzenie
$script:aktAuto = $true; try { $script:aktAuto = [bool](Get-UstawieniaTrybu).aktualizacjeAuto } catch {}
$script:werDiag = $false
function Get-WersjaZainstalowana {   # v15: .NET → Get-ItemProperty → README.txt; nieudane źródła raz w dzienniku
    $w = ''; $bl = [System.Collections.Generic.List[string]]::new()   # bez poleceń modułów PowerShell (Management / Utility) – działa także, gdy się nie ładują
    try {
        $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Uninstall\COD_Godmode')
        if ($k) { try { $w = [string]$k.GetValue('DisplayVersion') } finally { $k.Close() } } else { $bl.Add('rejestr (.NET): brak klucza') }
        if ($k -and -not $w) { $bl.Add('rejestr (.NET): pusta DisplayVersion') }
    } catch { $bl.Add('rejestr (.NET): ' + $_.Exception.Message) }
    $ps = ''
    if (-not $w -or -not $script:werDiag) {   # Get-ItemProperty – zapas, a przy pierwszym odczycie także sprawdzenie (diagnostyka)
        try { $ps = [string](Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\COD_Godmode' -ErrorAction Stop).DisplayVersion; if (-not $ps) { $bl.Add('Get-ItemProperty: pusta DisplayVersion') } }
        catch { $bl.Add('Get-ItemProperty: ' + [string]$_.FullyQualifiedErrorId + ' – ' + $_.Exception.Message) }
        if (-not $w) { $w = $ps }
    }
    if (-not $w) {
        try {
            $rd = [IO.Path]::Combine([IO.Path]::GetDirectoryName($PSScriptRoot), 'README.txt')
            if ([IO.File]::Exists($rd)) { $p1 = @([IO.File]::ReadAllLines($rd, [Text.Encoding]::UTF8))[0]; if ($p1 -match 'v(\d+\.\d+\.\d+)') { $w = $Matches[1]; $bl.Add('wersja z README.txt') } else { $bl.Add('README.txt: brak wersji') } }
            else { $bl.Add('README.txt: brak pliku') }
        } catch { $bl.Add('README.txt: ' + $_.Exception.Message) }
    }
    if (-not $script:werDiag) {
        $script:werDiag = $true
        if ($bl.Count) {
            $mod = $(try { [bool](Get-Module Microsoft.PowerShell.Management) } catch { $false })
            $pmp = $(try { [bool](([string]$env:PSModulePath -split ';') -contains [IO.Path]::Combine($PSHOME, 'Modules')) } catch { $false })
            LogZ ('Wersja programu: ' + $(if ($w) { $w } else { 'nieznana' }) + ' – ' + ($bl -join '; ') + ' · moduł Management: ' + $(if ($mod) { 'załadowany' } else { 'brak' }) + ', PSModulePath z $PSHOME\Modules: ' + $(if ($pmp) { 'tak' } else { 'nie' }) + $(if ($Autostart) { ' · start z Windows' } else { '' }))
        }
    }
    return $w
}
function ConvertTo-WersjaAkt([string]$S) { $v = $null; if ([version]::TryParse((([string]$S).Trim() -replace '^[vV]', ''), [ref]$v)) { return $v }; return $null }   # v23: TryParse – pusta wersja bez cichego błędu
function Test-WersjaNowsza([string]$Nowa, [string]$Jest) { $n = ConvertTo-WersjaAkt $Nowa; $j = ConvertTo-WersjaAkt $Jest; return [bool]($n -and $j -and $n -gt $j) }
function Get-GhExe {
    $c = Get-Command gh.exe -ErrorAction SilentlyContinue | Select-Object -First 1; if ($c) { return $c.Source }
    foreach ($p in (Join-Path $env:ProgramFiles 'GitHub CLI\gh.exe'), (Join-Path $env:LOCALAPPDATA 'Programs\GitHub CLI\gh.exe')) { if (Test-Path $p) { return $p } }
    return $null
}
function Save-AktStan {
    try {
        $i = $script:akt.info; if (-not $i) { return }
        $o = [ordered]@{ opis = 'COD Godmode – ostatnie sprawdzenie aktualizacji (GitHub Releases)'; info = [ordered]@{ tag = $i.tag; wersja = $i.wersja; url = $i.url; opis = $i.opis; data = $i.data; digest = $i.digest; rozmiar = $i.rozmiar; pobierz = $i.pobierz; czas = ([datetime]$i.czas).ToString('s') } }
        if (-not (Test-Path $godmodeLocal)) { New-Item -ItemType Directory -Force -Path $godmodeLocal | Out-Null }
        [IO.File]::WriteAllText($aktPath, ($o | ConvertTo-Json -Depth 4), $utf8)
    } catch {}
}
try {   # stan z poprzedniego uruchomienia: najnowsza wersja i opis zmian (menu i Ustawienia od razu, sprawdzenie i tak po 2 min)
    if (Test-Path $aktPath) {
        $j = [IO.File]::ReadAllText($aktPath) | ConvertFrom-Json
        if ($j.info -and $j.info.wersja) {
            $script:akt.info = @{ tag = [string]$j.info.tag; wersja = [string]$j.info.wersja; url = [string]$j.info.url; opis = [string]$j.info.opis; data = [string]$j.info.data; digest = [string]$j.info.digest; rozmiar = [long]$j.info.rozmiar; pobierz = [string]$j.info.pobierz; czas = [datetime]::MinValue }
            try { $script:akt.info.czas = [datetime]::ParseExact([string]$j.info.czas, 's', [Globalization.CultureInfo]::InvariantCulture) } catch {}
            if (Test-WersjaNowsza $script:akt.info.wersja (Get-WersjaZainstalowana)) { $script:akt.nowa = $script:akt.info.wersja }
        }
    }
} catch {}
function Get-AktOpisKrotki([int]$Max = 180) {   # pierwsze punkty z opisu wydania, bez Markdown
    $i = $script:akt.info; if (-not $i -or -not $i.opis) { return 'Nowa wersja na GitHubie.' }
    $op = [string]$i.opis; $ib = $op.IndexOf('**Built by GitHub Actions**'); if ($ib -gt 0) { $op = $op.Substring(0, $ib) }   # v16: bez sekcji budowania (link, commit, SHA-256) – „Co nowego” z opisu zmian
    $op = [regex]::Replace($op, '(?m)^\*\*(.+?)\*\* · \*\*(.+?)\*\* – (.+?[.!?]) · (.+?)\s*$', $(if ((Get-JezykApp) -eq 'en') { '$1 – $3' } else { '$2 – $4' }))   # v39: opis wydania po angielsku i polsku – tylko wybrany język
    $l = @(($op -split "`r?`n") | Where-Object { $_ -match '^\s*[-*]\s+' } | ForEach-Object { (($_ -replace '^\s*[-*]\s+', '') -replace '\*+|`', '').Trim() } | Where-Object { $_ })
    $t = $(if ($l.Count) { ($l | Select-Object -First 2) -join ' · ' } else { (($op -replace '\*+|`|#', '') -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -First 1) })
    if ($t.Length -gt $Max) { $t = $t.Substring(0, $Max - 1).TrimEnd() + '…' }
    return $t
}
$script:klikLnk = @{}
function Get-KlikSkrot([string]$A) {   # v23: kliknięcie w treść powiadomienia → skrót .lnk otwierany przez Windows (PowerShell 5.1 nie odbiera zdarzeń WinRT)
    if ($A -notmatch '^(panel|graj|ustawienia|testab|wzorzec-pytaj|aktinfo|dziennik|raport|karta|stabilnosc)$') { return $null }   # v32: karta
    if ($script:klikLnk[$A]) { return $script:klikLnk[$A] }
    try {
        $dir = Join-Path $godmodeLocal 'akcje'; if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        $p = Join-Path $dir ($A + '.lnk')
        $sh = New-Object -ComObject WScript.Shell; $l = $sh.CreateShortcut($p)
        $l.TargetPath = "$env:SystemRoot\System32\conhost.exe"
        $l.Arguments = '--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $PSScriptRoot 'Zasobnik_COD.ps1') + '" -PowKlik ' + $A
        $l.WorkingDirectory = $PSScriptRoot; if ($ikonaSkrotu) { $l.IconLocation = $ikonaSkrotu }
        $l.Description = 'COD Godmode: kliknięcie w powiadomienie'; $l.Save()
        $script:klikLnk[$A] = $p; return $p
    } catch { LogZ ('Powiadomienia: skrót kliknięcia – ' + $_.Exception.Message); return $null }
}
function Receive-AkcjaKlik {   # v23: sygnał z kliknięcia w powiadomienie (Zasobnik_COD.ps1 -PowKlik)
    $p = Join-Path $godmodeLocal 'akcja_klik.txt'
    if (-not (Test-Path $p)) { return }
    $a = ''; try { $a = ([IO.File]::ReadAllText($p)).Trim() } catch {}; try { Remove-Item $p -Force } catch {}
    if ($a -match '^(panel|graj|ustawienia|testab|wzorzec-pytaj|aktinfo|dziennik|raport|karta|stabilnosc)$') { LogZ ('Powiadomienie: kliknięcie → ' + $a); Set-Akcja $a }   # v32: karta
}
function Set-AktSkrot {   # skrót dla przycisku „Zainstaluj” w powiadomieniu (Windows otwiera go sam, także gdy ten program nie czeka)
    try {
        if (-not (Test-Path $godmodeLocal)) { New-Item -ItemType Directory -Force -Path $godmodeLocal | Out-Null }
        $sh = New-Object -ComObject WScript.Shell; $l = $sh.CreateShortcut($aktLnk)
        $l.TargetPath = "$env:SystemRoot\System32\conhost.exe"
        $l.Arguments = '--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $PSScriptRoot 'Zasobnik_COD.ps1') + '" -Aktualizuj'
        $l.WorkingDirectory = $PSScriptRoot; if ($ikonaSkrotu) { $l.IconLocation = $ikonaSkrotu }
        $l.Description = 'COD Godmode: zainstaluj nową wersję (przycisk w powiadomieniu)'; $l.Save()
        return $true
    } catch { LogZ ('Aktualizacje: skrót przycisku – ' + $_.Exception.Message); return $false }
}
function Update-MenuAkt {
    try {
        $tA = $(if ($script:akt.nowa) { 'Zainstaluj COD Godmode ' + $script:akt.nowa } else { 'Sprawdź aktualizacje' })
        $script:miAkt.AccessibleName = $tA; $script:miAkt.Text = (Tr $tA)   # v11: język
        if ($script:akt.nowa) { $script:miAkt.Tag = 'aktualizuj'; $script:miAkt.Font = $fMenuB } else { $script:miAkt.Tag = 'aktualizacje'; $script:miAkt.Font = $fMenu }
    } catch {}
}
function Start-AktZadanie([string]$Tryb) {
    if ($script:akt.bg) { return $true }
    $gh = Get-GhExe   # v10: tylko zapas – zwykle HTTPS bez logowania
    $i = $script:akt.info
    try {
        $rs = [runspacefactory]::CreateRunspace(); $rs.Open(); $ps = [powershell]::Create(); $ps.Runspace = $rs
        [void]$ps.AddScript($skryptAkt.ToString()).AddArgument($gh).AddArgument($repoGitHub).AddArgument($Tryb).AddArgument($(if ($i) { [string]$i.tag } else { '' })).AddArgument((Join-Path $godmodeLocal 'aktualizacja')).AddArgument($(if ($i) { [string]$i.digest } else { '' })).AddArgument($(if ($i) { [long]$i.rozmiar } else { [long]0 })).AddArgument($(if ($i) { [string]$i.pobierz } else { '' }))
        $script:akt.bg = @{ ps = $ps; rs = $rs; h = $ps.BeginInvoke(); t = Get-Date; tryb = $Tryb }
        return $true
    } catch { LogZ ('Aktualizacje: ' + $_.Exception.Message); $script:akt.bg = $null; return $false }
}
function Receive-AktZadanie {
    $b = $script:akt.bg; if (-not $b) { return $false }
    $w = $null
    if (-not $b.h.IsCompleted) {
        if (((Get-Date) - $b.t).TotalSeconds -lt $(if ($b.tryb -eq 'sprawdz') { 120 } else { 900 })) { return $false }
        try { $b.ps.Stop() } catch {}; $w = @{ blad = 'brak odpowiedzi GitHuba' }
    } else {
        try { $r = $b.ps.EndInvoke($b.h); if ($r -and $r.Count) { $w = $r[$r.Count - 1] } } catch { $w = @{ blad = $_.Exception.Message } }
    }
    try { $b.ps.Dispose(); $b.rs.Dispose() } catch {}
    $script:akt.bg = $null; Clear-Pamiec
    if (-not $w) { $w = @{ blad = 'brak wyniku' } }
    if ($b.tryb -eq 'sprawdz') { Complete-AktSprawdzenie $w } else { Complete-AktPobranie $w }
    return $true
}
function Complete-AktSprawdzenie($W) {
    $script:akt.ost = Get-Date; $jest = Get-WersjaZainstalowana
    $rc = $script:akt.reczne; $ci = $script:akt.cicho; $script:akt.reczne = $false; $script:akt.cicho = $false
    if ($W.blad) {
        $script:akt.blad = [string]$W.blad; $script:akt.ost = (Get-Date).AddHours(-23)   # kolejna próba za godzinę
        LogZ ('Aktualizacje: sprawdzenie nieudane – ' + $W.blad)
        if ($script:akt.instaluj) { $script:akt.instaluj = $false; Show-Balon 'Aktualizacja nie powiodła się' ([string]$W.blad + ' – COD Godmode działa dalej w wersji ' + $jest + '.') 'warn' '' 'programblad' }
        elseif ($rc -and -not $ci) { Show-Balon 'Aktualizacje COD Godmode' ('Nie udało się sprawdzić: ' + $W.blad) 'warn' '' 'programblad' }
        return
    }
    $script:akt.blad = $null
    $script:akt.info = @{ tag = [string]$W.tag; wersja = [string]$W.wersja; url = [string]$W.url; opis = [string]$W.opis; data = [string]$W.data; digest = [string]$W.digest; rozmiar = [long]$W.rozmiar; pobierz = [string]$W.pobierz; czas = Get-Date }
    $nowsza = Test-WersjaNowsza $W.wersja $jest
    $script:akt.nowa = $(if ($nowsza) { [string]$W.wersja } else { $null })
    Save-AktStan; Update-MenuAkt
    LogZ ('Aktualizacje: ' + $(if ($nowsza) { 'dostępna ' + $W.wersja + ' (zainstalowana ' + $jest + ')' } else { 'najnowsza wersja ' + $W.wersja + ' – zainstalowana ' + $jest }))
    if ($script:akt.instaluj) {
        if ($nowsza -or $script:akt.wymus) { $script:akt.oczek = $null; Start-AktPobranie }
        elseif ($script:akt.oczek -and (Test-WersjaNowsza $script:akt.oczek $W.wersja) -and $script:akt.prob -lt 5) {   # v31: GitHub podaje jeszcze starsze wydanie niż sygnał – ponowię za minutę
            $script:akt.prob++; $script:akt.ponow = (Get-Date).AddSeconds(60)
            LogZ ('Aktualizacje: GitHub podaje jeszcze ' + $W.wersja + ', sygnał dotyczy ' + $script:akt.oczek + ' – ponowię za minutę (' + $script:akt.prob + '/5)')
        }
        else { $script:akt.instaluj = $false; $script:akt.oczek = $null; Show-Balon 'COD Godmode jest aktualny' ('Masz najnowszą wersję ' + $jest + '.') 'info' '' 'programok' }
        return
    }
    if ($nowsza -and -not $ci) { Show-AktPowiadomienie -Wymus:$rc }
    elseif ($rc -and -not $ci) { Show-Balon 'COD Godmode jest aktualny' ('Masz najnowszą wersję ' + $jest + '.') 'info' '' 'programok' }
}
function Show-AktPowiadomienie([switch]$Wymus) {   # raz na dobę dla danej wersji; nie w trakcie gry; Ustawienia → Powiadomienia
    $n = $script:akt.nowa; if (-not $n -or $script:sesja -or $script:graDziala) { return }
    $k = 'program:' + $n
    if (-not $Wymus -and $script:pamiec.powiadomione.ContainsKey($k)) { try { if (((Get-Date) - [datetime]$script:pamiec.powiadomione[$k]).TotalHours -lt 20) { return } } catch {} }
    $wl = 'ok'; try { $wl = Test-PowiadomienieWl 'program' 'info' } catch {}
    if (-not $Wymus -and $wl -ne 'ok') { if ($wl -eq 'wylaczone') { $script:pamiec.powiadomione[$k] = (Get-Date).ToString('s'); Save-Pamiec }; return }
    $script:pamiec.powiadomione[$k] = (Get-Date).ToString('s'); Save-Pamiec
    [void](Set-AktSkrot)
    Show-Balon ('COD Godmode ' + $n + ' jest dostępny') ((Get-AktOpisKrotki) + ' Zainstalowana: ' + (Get-WersjaZainstalowana) + '.') 'info' 'aktinfo' 'program'
}
function Start-AktInstalacja([switch]$Wymus) {   # przycisk Zainstaluj (powiadomienie, menu, Ustawienia): świeże dane wydania → pobranie → instalacja
    $script:akt.instaluj = $true; $script:akt.wymus = [bool]$Wymus
    if ($script:akt.bg) { return }   # trwa sprawdzenie albo pobieranie – instalacja po nim
    if (-not $script:akt.info -or ((Get-Date) - $script:akt.ost).TotalMinutes -gt 30) {   # v9.2: tylko sprawdzenie z tego uruchomienia (nie zapamiętane z pliku)
        if (-not (Start-AktZadanie 'sprawdz')) { $script:akt.instaluj = $false; Show-Balon 'Aktualizacja nie powiodła się' ([string]$script:akt.blad) 'warn' '' 'programblad' }
        return
    }
    if (-not $script:akt.nowa -and -not $Wymus) { $script:akt.instaluj = $false; Show-Balon 'COD Godmode jest aktualny' ('Masz najnowszą wersję ' + (Get-WersjaZainstalowana) + '.') 'info' '' 'programok'; return }
    Start-AktPobranie
}
function Start-AktPobranie {
    LogZ ('Aktualizacje: pobieram ' + $script:akt.info.tag)
    Show-Balon ('Pobieram COD Godmode ' + $script:akt.info.wersja) 'Po pobraniu i sprawdzeniu pliku instalacja ruszy sama (przy zamkniętej grze) – ikona przy zegarze zniknie na kilkanaście sekund.' 'info' '' 'programinfo'
    if (-not (Start-AktZadanie 'pobierz')) { $script:akt.instaluj = $false; Show-Balon 'Aktualizacja nie powiodła się' ([string]$script:akt.blad) 'warn' '' 'programblad' }
}
function Complete-AktPobranie($W) {
    $script:akt.instaluj = $false
    if ($W.blad) { LogZ ('Aktualizacje: pobieranie nieudane – ' + $W.blad); Show-Balon 'Aktualizacja nie powiodła się' ([string]$W.blad + ' – COD Godmode działa dalej w wersji ' + (Get-WersjaZainstalowana) + '.') 'warn' '' 'programblad'; return }
    LogZ ('Aktualizacje: pobrano ' + $script:akt.info.tag + ' (' + $W.suma + ')')
    $script:akt.plik = [string]$W.plik; $script:akt.gotowa = $true; $script:akt.czekaInfo = $false   # instalacja z zegara, gdy gra zamknięta
}
function Invoke-AktInstalator {   # osobny proces: chwila na zamknięcie tej ikony, cicha instalacja, wynik do pliku, ikona startuje ponownie
    $script:akt.gotowa = $false
    if (-not $script:akt.plik -or -not (Test-Path $script:akt.plik)) { Show-Balon 'Aktualizacja nie powiodła się' 'Pobrany instalator zniknął – spróbuj jeszcze raz.' 'warn' '' 'programblad'; return }
    $q = { param($s) ([string]$s).Replace("'", "''") }
    $lnkZ = Join-Path ([Environment]::GetFolderPath('Programs')) 'COD Godmode\COD Godmode - ikona przy zegarze.lnk'
    $kod = @'
$ErrorActionPreference = 'Stop'
$w = [ordered]@{ z = '__Z__'; na = '__NA__'; start = (Get-Date).ToString('s') }
try {
    Start-Sleep -Seconds 4
    $p = Start-Process -FilePath '__SETUP__' -ArgumentList '/S', '/D=__DIR__' -Wait -PassThru
    $w.kod = $p.ExitCode
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Uninstall\COD_Godmode'); if ($k) { try { $w.jest = [string]$k.GetValue('DisplayVersion') } finally { $k.Close() } }   # v15: .NET (jak Get-WersjaZainstalowana)
    if (-not $w.jest) { $w.jest = [string](Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\COD_Godmode').DisplayVersion }
    $w.wynik = $(if ($w.kod -eq 0 -and $w.jest -eq $w.na) { 'ok' } else { 'blad' })
    if ($w.wynik -ne 'ok') { $w.blad = 'instalator zakończył się kodem ' + $w.kod + ', zainstalowana wersja ' + $w.jest }
} catch { $w.wynik = 'blad'; $w.blad = $_.Exception.Message }
$w.koniec = (Get-Date).ToString('s')
try { [IO.File]::WriteAllText('__WYNIK__', ($w | ConvertTo-Json), (New-Object System.Text.UTF8Encoding($false))) } catch {}
try { Remove-Item '__SETUP__' -Force } catch {}
Start-Sleep -Seconds 1
if (Test-Path '__LNK__') { Start-Process '__LNK__' } else { Start-Process "$env:SystemRoot\System32\conhost.exe" -ArgumentList '--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', '"__ZAS__"' }
'@
    $kod = $kod.Replace('__Z__', (& $q (Get-WersjaZainstalowana))).Replace('__NA__', (& $q $script:akt.info.wersja)).Replace('__SETUP__', (& $q $script:akt.plik)).Replace('__DIR__', (& $q (Split-Path $PSScriptRoot -Parent)))
    $kod = $kod.Replace('__WYNIK__', (& $q $aktWynikPath)).Replace('__LNK__', (& $q $lnkZ)).Replace('__ZAS__', (& $q (Join-Path $PSScriptRoot 'Zasobnik_COD.ps1')))
    try {
        Start-Process "$env:SystemRoot\System32\conhost.exe" -ArgumentList '--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', ([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($kod)))
        LogZ ('Aktualizacje: instaluję ' + $script:akt.info.wersja + ' (z ' + (Get-WersjaZainstalowana) + ') – ikona wróci po instalacji')
        $script:koniec = $true   # zamykamy się sami (czysto, bez ducha ikony); instalator czeka 4 s
    } catch { LogZ ('Aktualizacje: instalator – ' + $_.Exception.Message); Show-Balon 'Aktualizacja nie powiodła się' $_.Exception.Message 'warn' '' 'programblad' }
}
function Show-AktWynikInstalacji {   # po ponownym starcie: „Zaktualizowano do X” albo błąd instalatora
    $script:akt.wynikSpr = $true
    if (-not (Test-Path $aktWynikPath)) { return }
    $w = $null; try { $w = [IO.File]::ReadAllText($aktWynikPath) | ConvertFrom-Json } catch {}
    try { Remove-Item $aktWynikPath -Force } catch {}
    if (-not $w) { return }
    if ($w.wynik -eq 'ok') { LogZ ('Aktualizacje: zainstalowano ' + $w.na + ' (było ' + $w.z + ')'); Show-Balon ('Zaktualizowano do ' + $w.na) ('COD Godmode ' + $w.z + ' → ' + $w.na + '. ' + (Get-AktOpisKrotki 150)) 'info' '' 'programinfo' }
    else { LogZ ('Aktualizacje: instalacja nieudana – ' + $w.blad); Show-Balon 'Aktualizacja nie powiodła się' ([string]$w.blad + ' – działa wersja ' + (Get-WersjaZainstalowana) + '.') 'warn' '' 'programblad' }
}
function Receive-AktFlaga {   # przycisk „Zainstaluj” z powiadomienia (skrót -Aktualizuj zostawia plik-sygnał); v16: także plik w folderze programu (wdrożenie)
    foreach ($f in @($aktFlaga, $aktFlagaProg)) {
        if (-not $f -or -not [IO.File]::Exists($f)) { continue }
        $wt = [datetime]::MinValue; $tr = ''; try { $wt = [IO.File]::GetLastWriteTime($f); $tr = ([IO.File]::ReadAllText($f)).Trim(); [IO.File]::Delete($f) } catch { continue }   # v9.1: czas przed usunięciem (po usunięciu FileInfo podaje 1601 r.)
        if (((Get-Date) - $wt).TotalMinutes -gt 10) { LogZ 'Aktualizacje: stary sygnał instalacji pominięty'; continue }   # ikona nie działała, gdy kliknięto – pomijamy
        if ($f -eq $aktFlagaProg) { $script:akt.ost = [datetime]::MinValue; LogZ ('Aktualizacje: sygnał instalacji z folderu programu' + $(if ($tr) { ' (' + $tr + ')' } else { '' })) }   # v16: zawsze świeże sprawdzenie GitHuba
        $script:akt.oczek = $(if ($tr -match '(\d+\.\d+\.\d+)') { $matches[1] } else { $null }); $script:akt.prob = 0; $script:akt.ponow = $null   # v31: wersja z sygnału
        Set-Akcja $(if ($tr -eq 'wymus' -or $tr -like 'wymus *') { 'aktualizuj-wymus' } else { 'aktualizuj' })
        return
    }
}
function Get-AktStanTekst {   # Ustawienia → O programie
    $jest = Get-WersjaZainstalowana; $i = $script:akt.info
    if ($script:akt.bg) { return @{ t = $(if ($script:akt.bg.tryb -eq 'sprawdz') { 'Sprawdzam GitHub…' } else { 'Pobieram ' + $i.wersja + '…' }); o = '' } }
    if ($script:akt.nowa) { return @{ t = 'Dostępna wersja ' + $script:akt.nowa + ' (zainstalowana ' + $jest + ')'; o = (Get-AktOpisKrotki 300) } }
    $kiedy = $(if ($i -and ([datetime]$i.czas) -gt [datetime]::MinValue) { ' · sprawdzono ' + ([datetime]$i.czas).ToString('dd.MM HH:mm') } else { '' })
    if ($script:akt.blad) { return @{ t = 'Wersja ' + $jest + ' · nie udało się sprawdzić'; o = [string]$script:akt.blad } }
    if ($i) { return @{ t = 'Masz najnowszą wersję ' + $jest + $kiedy; o = '' } }
    return @{ t = 'Wersja ' + $jest + ' · jeszcze nie sprawdzano'; o = '' }
}
function Update-UstAkt($ui) {
    try {
        $s = Get-AktStanTekst; $ui.FindName('AktStan').Text = (Tr $s.t); $o = $ui.FindName('AktOpis'); $o.Text = (Tr $s.o); $o.Visibility = $(if ($s.o) { 'Visible' } else { 'Collapsed' })
        $z = $ui.FindName('AktZainstaluj'); $z.Visibility = $(if ($script:akt.nowa -and -not $script:akt.bg) { 'Visible' } else { 'Collapsed' }); $z.Content = (Tr 'Zainstaluj') + ' ' + $script:akt.nowa
        $ui.FindName('AktCoNowego').Visibility = $(if ($script:akt.info -and $script:akt.info.url) { 'Visible' } else { 'Collapsed' })
        $ui.FindName('AktSprawdz').IsEnabled = -not [bool]$script:akt.bg
    } catch {}
}

# v13: zgłoszenie problemu – formularz „problem.yml” w publicznym repozytorium, pole „diag” wypełnione z góry (parametr adresu);
# gdy formularza nie ma albo adres za długi – sama strona zgłoszenia, diagnostyka w schowku. Nic nie jest wysyłane bez użytkownika.
function Get-AdresZgloszenia([string]$Diag) {
    $baza = 'https://github.com/' + $repoGitHub + '/issues/new?template=problem.yml'
    $u = $baza + '&diag=' + [Uri]::EscapeDataString($Diag)
    if ($u.Length -gt 7000) { return $baza }
    return $u
}
function Open-ZgloszenieProblemu {
    $d = ''; try { $d = Get-DiagnostykaZgloszenia } catch {}
    if (-not $d) { $d = 'COD Godmode ' + (Get-WersjaZainstalowana) }
    $wSchowku = $false; try { [System.Windows.Forms.Clipboard]::SetText($d); $wSchowku = $true } catch {}
    try { [void][ZasobnikNat]::AllowSetForegroundWindow(-1) } catch {}
    try { Start-Process (Get-AdresZgloszenia $d) } catch { LogZ ('Zgłoszenie problemu: ' + $_.Exception.Message); return }
    LogZ ('Zgłoszenie problemu: formularz na GitHubie otwarty' + $(if ($wSchowku) { ' (diagnostyka w schowku)' } else { '' }))
    Show-Balon 'Zgłoś problem' 'Formularz na GitHubie ma już diagnostykę (bez danych osobistych) – opisz, co się stało, i wyślij. Diagnostyka jest też w schowku.' 'info'
}
# v12: platforma gry (Statystyki_COD.ps1); bez modułu Statystyki – Steam jak dotąd
function Get-PlatformaIdZ { try { if (Get-Command Get-CodPlatforma -ErrorAction SilentlyContinue) { return [string](Get-CodPlatforma).id } } catch {}; return 'steam' }
if (-not (Get-Command Get-NazwaPlatformy -ErrorAction SilentlyContinue)) { function Get-NazwaPlatformy([switch]$Duza) { 'Steam' } }
function Get-OpisPlatformy {   # Ustawienia → Ogólne → Platforma gry
    $w = @(); try { $w = @(Get-CodPlatformyWykryte) } catch {}
    if (-not $w.Count) { return 'Nie wykryto zainstalowanej gry – Graj uruchomi ją przez Steam.' }
    return ('Wykryto: ' + (@($w | ForEach-Object { $_.nazwa }) -join ', ') + '. Graj uruchamia grę przez: ' + (Get-NazwaPlatformy) + '.')
}
# =====================================================================================================
# Panel „Gotowość do gry”
# =====================================================================================================
function Get-PanelGotowoscModel {
    $g = $script:got; $tr = [bool]$script:bg
    $m = @{ tytul = 'Gotowość do gry'; podtytul = 'Call of Duty · ' + (Get-NazwaKomputera) + $(if ($g) { ' · sprawdzono ' + ([datetime]$g.czas).ToString('HH:mm') } else { '' }) + $(if ($tr) { ' · sprawdzam…' } else { '' })
            stan = 'off'; stanTekst = 'Sprawdzam'; hero = '…'; heroOpis = 'sprawdzanie trwa kilka sekund'; prawo1 = ''; prawo2 = ''; kafle = @(); mecze = $null; stopka = '' }
    if (-not $g) { return $m }
    $uw = @(Get-UwagiGotowosci); $st = Get-StanGotowosci
    $m.stan = switch ($st) { 'brak' { 'crit' } 'uwaga' { 'warn' } default { 'ok' } }
    $m.stanTekst = switch ($st) { 'brak' { 'Brak łącza' } 'uwaga' { Get-PowodTekst } default { 'Gotowy' } }   # v6: powód zamiast „Uwaga”
    if ($uw.Count) { $m.hero = "$($uw.Count) " + (Get-Odmiana $uw.Count 'uwaga' 'uwagi' 'uwag'); $m.heroOpis = 'szczegóły niżej'; $m.heroOpisStan = $(if ($st -eq 'brak') { 'crit' } else { 'warn' }) }
    else { $m.hero = 'Gotowy'; $m.heroOpis = 'wszystko sprawdzone'; $m.heroOpisStan = 'ok' }
    if ($g.ostatnia) {
        $d = $null; try { $d = [datetime]::ParseExact("$($g.ostatnia.data) $($g.ostatnia.start)", 'yyyy-MM-dd HH:mm', $statIc) } catch {}
        $m.prawo1 = 'ostatnio ' + (Get-CelOstatniej) + ' ' + $(if ($null -ne $g.ostatnia.lim) { "$([int]$g.ostatnia.lim)%" } else { '—' })
        $m.prawo2 = $(if ($null -ne $g.ostatnia.lat) { 'opóźn. ' + (Format-Ms $g.ostatnia.lat) + ' ms · ' } else { '' }) + $(if ($null -ne $g.ostatnia.pw) { 'w walce ' + (Format-Ms $g.ostatnia.pw) + '/h · ' } else { '' }) + $(if ($d) { $d.ToString($(if ($null -ne $g.ostatnia.pw) { 'dd.MM' } else { 'dd.MM HH:mm' })) } else { '' })   # v31: w walce (data bez godziny – mieści się w panelu)
    }
    if (@($g.sesje).Count -ge 2) { $m.sesjeWykres = @($g.sesje) }   # v32: mini wykres ostatnich sesji pod „ostatnio …”
    $m.uwagi = @(Get-UwagiZNaprawa)   # v6: uwagi z przyciskiem naprawy (zamiast listy tekstu)
    if ($script:statOk) { try { $apP = Get-ApPostep; if ($apP) { $m.uwagi += @{ t = 'Autopilot: ' + $apP.nazwa; ile = "$($apP.n) z $($apP.cel) meczów"; postep = $apP.f; st = 'info'; opis = 'Szczegóły w głównym oknie'; a = { Set-Akcja 'autopilot'; try { [void](Close-CodPanel) } catch {} } } } } catch {} }   # v43
    if ($script:statOk) { try { $tt = Get-TestAB; if ($tt) { $ww = Get-WynikTestuAB $tt; $m.uwagi += @{ t = 'Test A/B: ' + $tt.nazwa + ' – ' + $(if (-not $tt.zastosowano) { 'czeka na Graj' } elseif ($ww -and $ww.gotowy) { 'wynik gotowy' } else { "$(if ($ww) { $ww.nB } else { 0 })/$($script:testAbMecze) meczów" }); st = 'info'; b = 'Szczegóły'; a = { Set-Akcja 'testab'; try { [void](Close-CodPanel) } catch {}; 'Otwieram' } } } } catch {} }   # v18
    $k = $g.kps; $kon = $g.kontrola; $k6 = @()
    # 1. ustawienia gry (wzorzec)
    if ($kon -and $kon.brakWzorca) { $k6 += @{ l = 'Ustawienia gry'; v = '—'; u = ''; st = 'warn'; s = 'brak wzorca' } }
    elseif ($kon -and $kon.razem) { $nr = @($kon.roznice).Count; $k6 += @{ l = 'Ustawienia gry'; v = "$([int]$kon.razem - $nr)/$([int]$kon.razem)"; u = ''; st = $(if ($nr) { 'warn' } else { 'ok' }); s = $(if ($nr) { "$nr do poprawy – Graj poprawi" } else { 'zgodne z wzorcem' }) } }
    else { $k6 += @{ l = 'Ustawienia gry'; v = '—'; u = ''; st = 'off'; s = 'brak odczytu' } }
    # 2. sterownik NVIDIA
    $nowySt = ($k -and $k.aktualizacja -and [string]$k.aktualizacja -match 'sterownik')
    $nvUw = ($kon -and @($kon.uwagi | Where-Object { $_ -match 'NVIDIA' }).Count)
    $odT = ''; if ($g.sterownikOd) { try { $odT = 'od ' + ([datetime]::ParseExact([string]$g.sterownikOd, 'yyyy-MM-dd HH:mm', $statIc)).ToString('dd.MM') } catch {} }
    $k6 += @{ l = 'Sterownik'; v = $(if ($k -and $k.sterownik) { [string]$k.sterownik } else { '—' }); u = ''; st = $(if ($nowySt -or $nvUw) { 'warn' } else { 'ok' })
              s = $(if ($nowySt) { 'nowy – shadery ok. 2 min' } elseif ($nvUw) { 'zmienione ustawienie' } else { (@($(if ($k -and $k.producent) { [string]$k.producent } else { 'NVIDIA' }), $odT) | Where-Object { $_ }) -join ' · ' }) }   # v14: producent karty (AMD / Intel)
    # 3. ping
    $sn = if ($k) { $k.siec } else { $null }
    if ($sn -and $null -ne $sn.mediana) {
        $pst = if ($sn.utrata -ge 3 -or $sn.wahania -ge 15 -or $sn.kabel -eq $false) { 'warn' } else { 'ok' }
        $k6 += @{ l = 'Ping'; v = "$($sn.mediana)"; u = 'ms'; st = $pst; s = (@($(if ($sn.kabel -eq $false) { 'Wi-Fi' } elseif ($sn.kabel) { 'kabel' }), $(if ($null -ne $sn.wahania) { "wahania $($sn.wahania) ms" }), $(if ($null -ne $sn.utrata) { "utrata $($sn.utrata)/10" })) | Where-Object { $_ }) -join ' · ' }
    } else { $k6 += @{ l = 'Ping'; v = '—'; u = ''; st = 'crit'; s = 'brak internetu' } }
    # 4. Windows
    $wRes = ($k -and @($k.uwagi | Where-Object { $_ -like 'Windows czeka na restart*' }).Count); $wUpd = ($k -and @($k.uwagi | Where-Object { $_ -like 'Windows Update instaluje*' }).Count)
    $k6 += @{ l = 'Windows'; v = $(if ($wRes) { 'Restart' } elseif ($wUpd) { 'W tle' } else { 'OK' }); u = ''; st = $(if ($wRes -or $wUpd) { 'warn' } else { 'ok' }); s = $(if ($wRes) { 'po aktualizacji' } elseif ($wUpd) { 'Windows Update instaluje' } elseif ($g.windows) { 'kompilacja' + [char]10 + $g.windows } else { '' }) }
    # 5. gra
    $gUpd = ($k -and @($k.uwagi | Where-Object { $_ -like 'gra czeka na aktualizację*' }).Count)
    $k6 += @{ l = 'Gra'; v = $(if ($gUpd) { 'Czeka' } else { 'OK' }); u = ''; st = $(if ($gUpd) { 'warn' } else { 'ok' }); s = $(if ($gUpd) { 'aktualizacja w Steam' } elseif ((Get-PlatformaIdZ) -ne 'steam') { (Get-NazwaPlatformy -Duza) + $(if ($g.gra) { ' · ' + $g.gra } else { '' }) } elseif ($g.gra) { 'aktualna · build ' + $g.gra } else { 'Steam' }) }   # v12
    # 6. Legion (v11: bez Legion Toolkit – zasilanie)
    if (-not (Test-LegionToolkit) -and -not $g.legionTryb) {
        $zs = Get-Zasilanie
        $k6 += @{ l = 'Zasilanie'; v = $(if ($zs.ac) { 'Zasilacz' } else { "$($zs.proc)%" }); u = ''; st = $(if ($zs.ac) { 'ok' } else { 'warn' })
                  s = (@($(if ($zs.ac) { $(if ($zs.bateria) { "bateria $($zs.proc)%" } else { 'komputer stacjonarny' }) } else { 'bateria – podłącz zasilacz' }), $(if ($g.moc) { "limit karty $($g.moc) W" })) | Where-Object { $_ }) -join ' · ' }
    } else {
    $optL = $true; try { $optL = [bool](Get-UstawieniaTrybu).optLegion } catch {}   # v23: tryb gry sam włączy Tryb własny – bez żółtego kafla
    $k6 += @{ l = 'Legion'; v = $(if ($g.moc) { "$($g.moc)" } else { '—' }); u = $(if ($g.moc) { 'W' } else { '' }); st = $(if ($g.legionTryb -and $g.legionTryb -ne 'godmode' -and -not $optL) { 'warn' } elseif ($g.legionTryb) { 'ok' } else { 'off' })
              s = $(switch ($g.legionTryb) { 'godmode' { 'tryb własny' } 'performance' { 'tryb wydajność' } 'balance' { 'tryb zrównoważony' } 'quiet' { 'tryb cichy' } $null { 'brak odczytu' } default { [string]$g.legionTryb } }) }
    }
    # v35: kafel z problemem prowadzi do tej samej naprawy co przycisk przy uwadze (bez akcji z potwierdzeniem)
    $wzN = @{ 'Ustawienia gry' = 'wzorc'; 'Sterownik' = 'sterownik|NVIDIA|benchmark'; 'Ping' = 'Wi-Fi|ping|kabel|sieć|łącz|internet'; 'Windows' = 'Windows'; 'Gra' = '^gra |^Steam|aktualizacj'; 'Legion' = 'Legion'; 'Zasilanie' = 'zasila|bateri' }
    foreach ($kf in $k6) { if (@('warn', 'crit') -contains $kf.st -and $wzN.ContainsKey([string]$kf.l)) { $nu = @($m.uwagi | Where-Object { $_ -and $_.a -and -not $_.potw -and [string]$_.t -match $wzN[[string]$kf.l] })[0]; if ($nu) { $kf.nap = $nu } } }
    $m.kafle = $k6
    return $m
}
# v6: naprawa jednym kliknięciem – przycisk przy uwadze; akcja zwraca napis na przycisku po wykonaniu
function Get-NaprawaUwagi([string]$U) {
    $ust = { param($s) @{ b = 'Ustawienia'; opis = 'Otwiera właściwą stronę Ustawień Windows'; a = [scriptblock]::Create("Start-Process '$s'; 'otwarte'") } }
    switch -Regex ($U) {
        'wywaliła się w meczu' { return @{ b = 'Raport'; opis = 'Raport otwarty na stabilności gry (awarie na wersję sterownika i gry)'; a = { try { [void][ZasobnikNat]::AllowSetForegroundWindow(-1) } catch {}; Start-Process (Get-RaportSkok 's-stab' 'raport_stabilnosc'); 'otwarte' } } }   # v8
        '^Legion Toolkit' { return @{ b = 'Tryb własny'; opis = 'Przełącza Legion Toolkit na Tryb własny'; a = { Invoke-NaprawLegion } } }
        'czeka na restart|Windows Update' { return @{ b = 'Windows Update'; opis = 'Otwiera Windows Update – restart zrobisz tam'; a = { Start-Process 'ms-settings:windowsupdate'; 'otwarte' } } }
        'czeka na aktualizację|^Steam pobiera' { return @{ b = 'Steam'; opis = 'Otwiera pobieranie w Steam'; a = { Start-Process 'steam://nav/downloads'; 'otwarte' } } }
        'benchmark' { return @{ b = 'Graj'; opis = 'Uruchamia grę w trybie gry – benchmark w ustawieniach grafiki gry'; a = { try { [void](Close-CodPanel) } catch {}; Start-Graj; 'start' } } }   # przed NVIDIA
        'NVIDIA' { return @{ b = 'Panel NVIDIA'; opis = 'Otwiera Panel sterowania NVIDIA'; a = { Open-PanelNvidia } } }
        'utrata pakietów|wahania pingu|Starlink' { return @{ b = 'Sprawdź ponownie'; opis = 'Nowe sprawdzenie łącza i gotowości'; a = { $script:naprawSpr = Get-Date; 'sprawdzam' } } }
        'HAGS' { return (& $ust 'ms-settings:display-advancedgraphics') }
        'tryb gry Windows' { return (& $ust 'ms-settings:gaming-gamemode') }
        'Game Bar' { return (& $ust 'ms-settings:gaming-gamedvr') }
        'dysku' { return (& $ust 'ms-settings:storagesense') }
    }
    return $null
}
function Get-UwagiZNaprawa {
    $w = @()
    foreach ($u in @(Get-UwagiGotowosci)) {
        $r = @{ t = $u.Substring(0, 1).ToUpper() + $u.Substring(1); st = 'warn'; zr = $u; zamknij = { param($x) Hide-Uwaga ([string]$x.zr) } }   # v42
        $n = Get-NaprawaUwagi $u; if ($n) { $r.b = $n.b; $r.a = $n.a; $r.opis = $n.opis }
        $w += $r
    }
    if ($script:got -and $script:got.kps) { foreach ($x in @($script:got.kps.info)) { if ([string]$x -like 'Discord w starej wersji*') { $w += @{ t = [string]$x; st = 'info' } } } }   # v32: informacja – bez zmiany stanu gotowości
    $kon = if ($script:got) { $script:got.kontrola } else { $null }
    if ($kon -and -not $kon.brakWzorca -and @($kon.roznice).Count -and -not $script:graDziala) {   # ustawienia gry różne od wzorca – Graj i tak poprawi
        $nr = @($kon.roznice).Count
        $w += @{ t = "Ustawienia gry: $nr " + (Get-Odmiana $nr 'różnica' 'różnice' 'różnic') + ' z wzorcem – Graj poprawi przy starcie'; st = 'info'; b = 'Popraw teraz'; opis = 'Przywraca ustawienia gry z wzorca (tylko przy zamkniętej grze)'; a = { Invoke-NaprawWzorzec } }
        $w += @{ t = 'Zmieniłeś je celowo? Obecne ustawienia gry mogą zostać nowym wzorcem'; st = 'info'; b = 'Zapisz jako wzorzec'; potw = 'Na pewno?'; opis = 'Obecne ustawienia gry (i sterownika NVIDIA) stają się wzorcem – Graj przestanie je cofać. Poprzedni wzorzec trafia do kopii zapasowych.'; a = { Invoke-NaprawWzorzec -Zapisz } }   # v20.2
    }
    foreach ($x in @(Get-InfoGotowosci)) { $w += @{ t = $x; st = 'info' } }   # v21
    $inU = @(Get-UwagiWszystkie | Where-Object { Test-UwagaInfo $_ }); if ($script:got -and $script:got.kps) { $inU += @(@($script:got.kps.info) | Where-Object { [string]$_ -like 'alarm anteny*' }) }   # v42
    foreach ($x in $inU) { if (Test-UwagaUkryta $x) { continue }; $r = @{ t = $x.Substring(0, 1).ToUpper() + $x.Substring(1); st = 'info'; zr = [string]$x; zamknij = { param($x) Hide-Uwaga ([string]$x.zr) } }; if (Test-UwagaInfo $x) { $n = Get-NaprawaUwagi $x; if ($n) { $r.b = $n.b; $r.a = $n.a; $r.opis = $n.opis } }; $w += $r }
    return $w
}
function Invoke-NaprawLegion {
    $llt = 'C:\Program Files\LenovoLegionToolkit\llt.exe'
    if (-not (Test-Path $llt)) { return 'brak LLT' }
    try { $o = (& $llt feature set power-mode godmode 2>&1 | Out-String).Trim(); if ($LASTEXITCODE -ne 0) { LogZ ('Napraw: Tryb własny – nie udało się: ' + $o); return 'Błąd' } } catch { return 'Błąd' }
    LogZ 'Napraw: Legion Toolkit → Tryb własny (przycisk w Gotowości do gry)'
    $script:naprawSpr = (Get-Date).AddSeconds(2); return 'ustawione'
}
function Open-PanelNvidia {
    try { Start-Process explorer.exe -ArgumentList 'shell:AppsFolder\NVIDIACorp.NVIDIAControlPanel_56jybvy8sckqj!NVIDIACorp.NVIDIAControlPanel'; LogZ 'Napraw: Panel sterowania NVIDIA otwarty'; return 'otwarte' } catch { return 'Błąd' }
}
$script:naprawSpr = $null; $script:naprawProc = $null; $script:naprawTyp = 'napraw'; $script:wzWynik = $null
function Invoke-NaprawWzorzec([switch]$Zapisz) {   # Kontrola_COD.ps1 bez parametrów (sama pilnuje zamkniętej gry) – w osobnym procesie, wynik do dziennika
    # v20.2: -Zapisz = Kontrola_COD.ps1 -ZapiszWzorzec (obecne ustawienia gry jako nowy wzorzec, kopia poprzedniego)
    if (@(Get-ProcesyGry).Count) { return 'gra działa' }
    if ($script:naprawProc -and -not $script:naprawProc.HasExited) { return 'trwa…' }
    $k = Join-Path $PSScriptRoot 'Kontrola_COD.ps1'; if (-not (Test-Path $k)) { return 'Błąd' }
    $out = Join-Path $godmodeLocal $(if ($Zapisz) { 'zapis_wzorzec.txt' } else { 'naprawa_wzorzec.txt' })
    try {
        $cmd = "& '" + $k.Replace("'", "''") + "'" + $(if ($Zapisz) { ' -ZapiszWzorzec' } else { '' }) + " *> '" + $out.Replace("'", "''") + "'"
        $script:naprawTyp = $(if ($Zapisz) { 'zapis' } else { 'napraw' }); $script:wzWynik = $null
        $script:naprawProc = Start-Process conhost.exe -ArgumentList @('--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', ('"' + $cmd + '"')) -WindowStyle Hidden -PassThru
        LogZ $(if ($Zapisz) { 'Wzorzec: zapisuję obecne ustawienia gry jako nowy wzorzec (Kontrola_COD.ps1 -ZapiszWzorzec)' } else { 'Napraw: przywracam ustawienia gry z wzorca (Kontrola_COD.ps1)' })
        return $(if ($Zapisz) { 'zapisuję…' } else { 'poprawiam…' })
    } catch { return 'Błąd' }
}
function Test-TestABPoZapisie {   # v20.2: nowy wzorzec bez wartości B trwającego testu A/B → test nie ma czego mierzyć – kończy się jako cofnięty
    if (-not $script:statOk) { return }
    $t = Get-TestAB; if (-not $t) { return }
    $wz = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'COD_wzorzec.json')) | ConvertFrom-Json
    foreach ($z in @($t.zmiany)) {
        if ([string]$wz.ustawienia.($z.k) -ne [string]$z.b) { [void](Stop-TestAB -Cofnij); LogZ ('Test A/B: zakończony – nowy wzorzec ma ' + $z.k + ' = ' + [string]$wz.ustawienia.($z.k) + ' (test: ' + $z.b + ')'); return }
    }
}
function Get-WzorzecStan {   # v20.2: data wzorca i zgodność z grą (z ostatniego sprawdzenia gotowości) – okno Ustawień
    $p = Join-Path $PSScriptRoot 'COD_wzorzec.json'
    if (-not (Test-Path $p)) { return 'Brak wzorca – Graj nie pilnuje ustawień gry' }
    $mt = (Get-Item $p).LastWriteTime; $t = 'Wzorzec z ' + $mt.ToString('dd.MM.yyyy HH:mm')
    if ($script:naprawProc) { return $t + ' · ' + $(if ($script:naprawTyp -eq 'zapis') { 'zapisuję…' } else { 'przywracam ustawienia gry…' }) }
    if ($script:graDziala -or $script:sesja) { return $t + ' · gra działa – zapis i przywracanie po zamknięciu gry' }
    $kon = $(if ($script:got) { $script:got.kontrola } else { $null })
    if (-not $kon -or -not $script:got.czas -or $script:got.czas -lt $mt.AddSeconds(-2) -or $script:naprawSpr -or $script:bg) { return $t + $(if ($script:bg -or $script:naprawSpr) { ' · sprawdzam zgodność z grą…' } else { '' }) }
    $nr = @($kon.roznice).Count
    return $t + ' · ' + $(if ($nr) { "$nr " + (Get-Odmiana $nr 'różnica' 'różnice' 'różnic') + ' z grą – Graj przywróci wzorzec przy starcie' } else { 'zgodny z grą' })
}
function Receive-Naprawa {   # z odświeżania panelu: koniec Kontroli → dziennik + nowe sprawdzenie
    if ($script:naprawProc -and $script:naprawProc.HasExited) {
        $script:naprawProc = $null; $zap = ($script:naprawTyp -eq 'zapis')
        try {
            $o = @([IO.File]::ReadAllLines((Join-Path $godmodeLocal $(if ($zap) { 'zapis_wzorzec.txt' } else { 'naprawa_wzorzec.txt' }))) | Where-Object { $_.Trim() })
            foreach ($x in ($o | Select-Object -First $(if ($zap) { 60 } else { 12 }))) { LogZ ($(if ($zap) { 'Wzorzec (zapis): ' } else { 'Napraw (wzorzec): ' }) + $x) }
            if ($zap) {   # v20.2
                $ok = [bool]@($o | Where-Object { $_ -like 'Wzorzec zapisany*' }).Count; $nz = @($o | Where-Object { $_ -like 'Zmiana*' -or $_ -like 'Nowy klucz*' }).Count
                $script:wzWynik = $(if (-not $ok) { 'Nie zapisano – ' + $(if (@($o | Where-Object { $_ -like 'POMINIETO*' }).Count) { 'gra działa' } else { 'szczegóły w dzienniku ikony' }) } elseif ($nz) { "Zapisano nowy wzorzec · $nz " + (Get-Odmiana $nz 'zmiana' 'zmiany' 'zmian') + ' · poprzedni w kopiach zapasowych' } else { 'Zapisano – wzorzec był już zgodny z grą' })
                if ($ok) { try { Test-TestABPoZapisie } catch {}; $script:wzListaOdswiez = $true; Show-Balon 'Wzorzec ustawień gry' $script:wzWynik 'info' 'ustawienia' }   # v21: potwierdzenie
            } else {   # v21: przywrócenie – potwierdzenie i świeża lista w Ustawieniach
                $nk = @($o | Where-Object { $_ -like 'Korekta*' }).Count; $script:wzListaOdswiez = $true
                if (@($o | Where-Object { $_ -like 'POMINIETO*' }).Count) { Show-Balon 'Ustawienia gry' 'Gra działa – przywrócę wzorzec przy zamkniętej grze (Graj robi to przy starcie)' 'warn' }
                elseif ($nk) { Show-Balon 'Ustawienia gry przywrócone' ("$nk " + (Get-Odmiana $nk 'ustawienie wróciło' 'ustawienia wróciły' 'ustawień wróciło') + ' do wartości z wzorca') 'info' }
            }
        } catch {}
        $script:naprawSpr = Get-Date
    }
    if ($script:naprawSpr -and (Get-Date) -ge $script:naprawSpr -and -not $script:bg) { $script:naprawSpr = $null; Start-Sprawdzenie }
}
function Get-PrzyciskiGotowosci {
    return ,@(@{ t = 'Graj'; styl = 'glowny'; a = { Set-Akcja 'graj' } }, @{ t = 'Raport'; a = { Set-Akcja 'raport' } },
              @{ t = 'Ustawienia'; a = { Set-Akcja 'ustawienia' } })   # v43: Dziennik na stronie Diagnoza
}
# v13: uwaga „zrób benchmark po zmianie” – od razu po nowym benchmarku (historia_benchmarkow.csv / historia_wersji.csv nowsze niż
# ostatnie sprawdzenie), bez czekania na pełne sprawdzenie gotowości; dwa małe pliki CSV, bez sieci
$script:benchSpr = $null; $script:tBench = [datetime]::MinValue
function Update-BenchGotowosci {
    $g = $script:got; if (-not $g -or -not $script:statOk) { return $false }
    $t = [datetime]::MinValue
    foreach ($p in $histBenchPath, $histWersjiPath) { try { if ($p -and (Test-Path $p)) { $x = [IO.File]::GetLastWriteTime($p); if ($x -gt $t) { $t = $x } } } catch {} }
    $od = [datetime]::MinValue; try { $od = [datetime]$g.czas } catch {}
    if ($script:benchSpr -and $script:benchSpr -gt $od) { $od = $script:benchSpr }
    if ($t -le $od) { return $false }
    $script:benchSpr = Get-Date
    $przed = [bool]($g.bench -and -not $g.bench.po)
    try { $g.bench = Get-BenchPoZmianie } catch { return $false }
    if ($przed -and $g.bench -and $g.bench.po) { LogZ ('Benchmark po zmianie wykryty (' + $g.bench.po.t.ToString('dd.MM HH:mm') + ') – uwaga o benchmarku zdjęta') }
    return $true
}
# v18: test A/B ustawień (Statystyki v34) – panel: propozycje z ostatnich meczów albo postęp testu, zostaw / cofnij
function Get-TekstWynikuAB($W) {
    if (-not $W -or -not $W.decyzja) { return '' }
    $cz = @('Zalecenie: ' + $(if ($W.decyzja -eq 'zostaw') { 'zostaw' } else { 'cofnij' }) + ' (' + $W.powod + ')')
    if ($null -ne $W.latA -and $null -ne $W.latB) { $cz += 'opóźnienie ' + (Format-Ms $W.latA) + ' → ' + (Format-Ms $W.latB) + ' ms' }
    if ($null -ne $W.limA -and $null -ne $W.limB) { $cz += 'na limicie ' + [int][Math]::Round($W.limA) + '% → ' + [int][Math]::Round($W.limB) + '%' }
    if ($W.PSObject.Properties['p50wA'] -and $null -ne $W.p50wA -and $null -ne $W.p50wB) { $cz += 'przycięcia w walce ' + (Format-Ms $W.p50wA) + ' → ' + (Format-Ms $W.p50wB) + ' na godz.' }   # v30
    elseif ($W.PSObject.Properties['p50hA'] -and $null -ne $W.p50hA -and $null -ne $W.p50hB) { $cz += 'przycięcia w meczach ' + (Format-Ms $W.p50hA) + ' → ' + (Format-Ms $W.p50hB) + ' na godz.' }   # v29
    if ($W.PSObject.Properties['p50pA'] -and $null -ne $W.p50pA -and $null -ne $W.p50pB) { $cz += 'przy mapie i menu ' + (Format-Ms $W.p50pA) + ' → ' + (Format-Ms $W.p50pB) + ' na godz.' }   # v32
    return ($cz -join ' · ')
}
function Get-PanelTestABModel {
    $t = $null; $w = $null; try { $t = Get-TestAB; if ($t) { $w = Get-WynikTestuAB $t } } catch {}
    $m = @{ tytul = 'Test A/B ustawień'; podtytul = 'jedna zmiana · mecze przed i po'; stan = 'ok'; stanTekst = 'Bez testu'; hero = '—'; heroOpis = ''; heroOpisStan = 'ok'
            prawo1 = ''; prawo2 = ''; kafle = @(); mecze = $null; stopka = ''; uwagi = @() }
    $pct = { param($v) if ($null -eq $v) { '—' } else { [string][int][Math]::Round([double]$v) } }
    if (-not $t) {
        $pr = @(); try { $pr = @(Get-PropozycjeTestuAB) } catch {}
        $mec = @(); try { $mec = @(Read-MeczeHistoria | Where-Object { $_.t -ge (Get-Date).AddDays(-30) } | Select-Object -Last 10) } catch {}
        $m.hero = $(if ($pr.Count) { "$($pr.Count) " + (Get-Odmiana $pr.Count 'propozycja' 'propozycje' 'propozycji') } else { 'Brak propozycji' })
        $m.heroOpis = $(if ($pr.Count) { 'z ostatnich meczów – wybierz jedną' } elseif ($mec.Count -lt 3) { 'potrzebne co najmniej 3 mecze z ostatnich 30 dni' } else { 'ustawienia pasują do ostatnich meczów' })
        if ($mec.Count) {
            $m.kafle = @(@{ l = 'Prawdziwe klatki'; v = (& $pct (Get-Mediana @($mec | ForEach-Object { $_.real }))); u = '/s'; st = 'ok'; s = 'mediana ' + $mec.Count + ' ' + (Get-Odmiana $mec.Count 'meczu' 'meczów' 'meczów') }
                         @{ l = (Get-EtykietaCelu); v = (& $pct (Get-Mediana @($mec | ForEach-Object { $_.lim }))); u = '%'; st = 'ok'; s = 'czas na limicie klatek' }
                         @{ l = 'Karta ≥95%'; v = (& $pct (Get-Mediana @($mec | ForEach-Object { $_.gu95 }))); u = '%'; st = 'ok'; s = 'czas karty na limicie' })
        }
        $m.uwagi = @($pr | ForEach-Object { @{ t = [string]$_.nazwa; st = 'info'; b = 'Testuj'; opis = [string]$_.opis; p = $_; a = { param($x) Start-TestAB $x.p } } })
        $m.rada = 'Jedna zmiana we wzorcu – gra dostanie ją przy następnym starcie przez Graj. Po ' + $script:testAbMecze + ' meczach (min. ' + $script:testAbMinuty + ' min) porównanie z 10 meczami sprzed testu.'
        $m.radaStan = 'info'
        return $m
    }
    $zast = [bool]$t.zastosowano; $got = [bool]($w -and $w.gotowy)
    $m.stan = $(if ($got -and $w.decyzja -eq 'cofnij') { 'warn' } elseif ($got) { 'ok' } else { 'off' })
    $m.stanTekst = $(if (-not $zast) { 'Czeka na Graj' } elseif ($got) { 'Wynik gotowy' } else { 'Trwa' })
    $nB = $(if ($w) { [int]$w.nB } else { 0 })
    $m.hero = "$nB/$($script:testAbMecze)"; $m.heroOpis = 'meczów z nową wartością' + $(if ($w -and $w.minB) { ' · ' + $w.minB + ' min' } else { '' }); $m.heroOpisStan = $(if ($got) { 'ok' } else { 'warn' })
    $sd = ConvertTo-DataTestu $t.start
    $m.prawo1 = [string]$t.nazwa; $m.prawo2 = $(if ($sd) { 'od ' + $sd.ToString('dd.MM HH:mm') } else { '' })
    if ($w) {
        $kaf = { param($l, $a, $b, $u, [double]$tol, [switch]$Mniej)
            $st = $(if ($null -eq $b -or $null -eq $a) { 'off' } elseif ($(if ($Mniej) { [double]$b -le [double]$a + $tol } else { [double]$b -ge [double]$a - $tol })) { 'ok' } else { 'warn' })
            @{ l = $l; v = $(if ($null -eq $b) { '—' } elseif ($u -eq 'ms') { Format-Ms $b } else { [string][int][Math]::Round([double]$b) }); u = $u; st = $st
               s = 'przed: ' + $(if ($null -eq $a) { '—' } elseif ($u -eq 'ms') { (Format-Ms $a) + ' ms' } else { [string][int][Math]::Round([double]$a) + $(if ($u -eq '%') { '%' } else { '' }) }) } }
        $m.kafle = @((& $kaf (Get-EtykietaCelu) $w.limA $w.limB '%' 2), (& $kaf 'Opóźnienie' $w.latA $w.latB 'ms' 0.5 -Mniej), (& $kaf 'Prawdziwe klatki' $w.realA $w.realB '/s' 1))
    }
    $m.rada = $(if (-not $zast) { 'Zmiana jest we wzorcu – wejdzie do gry przy następnym starcie przez Graj (przy zamkniętej grze).' }
                elseif ($got) { Get-TekstWynikuAB $w }
                else { 'Wynik po ' + $script:testAbMecze + ' meczach i ' + $script:testAbMinuty + ' min gry. Przed = ' + $(if ($w) { $w.nA } else { 0 }) + ' meczów sprzed testu (ten sam miks lekkich i ciężkich).' })
    $m.radaStan = $(if ($got -and $w.decyzja -eq 'cofnij') { 'warn' } else { 'info' })
    $stare = (@($t.zmiany) | ForEach-Object { [string]$_.a }) -join ', '
    $m.uwagi = $(if ($got) { @(@{ t = 'Zostaw zmianę – nowa wartość zostaje we wzorcu'; st = 'ok'; b = 'Zostaw'; a = { Stop-TestAB } }
                               @{ t = 'Cofnij zmianę – wraca ' + $stare; st = 'warn'; b = 'Cofnij'; a = { Stop-TestAB -Cofnij } }) }
                 else { @(@{ t = 'Przerwij test – wraca ' + $stare; st = 'warn'; b = 'Przerwij'; a = { Stop-TestAB -Cofnij } }) })   # v20.1: przed wynikiem tylko przerwanie (dawniej „Zostaw” kończył test bez pomiaru)
    return $m
}
function Show-TestAB {
    if (-not $script:panelOk -or -not $script:statOk) { Show-Balon 'COD Godmode' 'Panel niedostępny – szczegóły w Zasobnik_COD.log' 'warn'; return }
    $me = [System.Diagnostics.Process]::GetCurrentProcess(); try { $me.PriorityClass = 'Normal' } catch {}
    try { Show-CodPanel -Model (Get-PanelTestABModel) -Seconds 30 -Przyciski @(@{ t = 'Gotowość do gry'; a = { Set-Akcja 'panel' } }, @{ t = 'Raport'; a = { Set-Akcja 'raport' } }) -Odswiez { Get-PanelTestABModel } }
    catch { LogZ ('Panel testu A/B: ' + $_.Exception.Message) }
    try { $me.PriorityClass = 'BelowNormal' } catch {}
    Clear-Pamiec
}
$script:tTestAB = [datetime]::MinValue; $script:testAbMt = [datetime]::MinValue
function Test-WynikTestuAB {   # po meczach testu – jedno powiadomienie z wynikiem (klik → panel testu)
    if (-not $script:statOk) { return }
    $t = Get-TestAB; if (-not $t -or $t.wynikPokazany -or -not $t.zastosowano) { return }
    $mt = [datetime]::MinValue; try { $mt = [IO.File]::GetLastWriteTime((Join-Path $PSScriptRoot 'historia_meczow.csv')) } catch {}
    if ($mt -le $script:testAbMt) { return }; $script:testAbMt = $mt
    $w = Get-WynikTestuAB $t; if (-not $w -or -not $w.gotowy) { return }
    $t.wynikPokazany = $true; Save-TestAB $t
    LogZ ('Test A/B: wynik – ' + $t.nazwa + ' – ' + (Get-TekstWynikuAB $w))
    Show-Balon ('Test A/B: ' + $t.nazwa) ((Get-TekstWynikuAB $w) + ' · kliknij, żeby zostawić albo cofnąć') $(if ($w.decyzja -eq 'cofnij') { 'warn' } else { 'info' }) 'testab' 'testab'
}

function Show-Gotowosc {
    if (-not $script:panelOk) { Show-Balon 'COD Godmode' 'Panel niedostępny – szczegóły w Zasobnik_COD.log' 'warn'; return }
    try { if (Update-BenchGotowosci) { if (-not $script:sesja -and -not $script:graDziala) { Update-PoSprawdzeniu } else { Update-Ikona } } } catch {}   # v13
    $poSesji = $false; try { $poSesji = [bool]($script:got -and $script:koniecSesji -and [datetime]$script:got.czas -lt $script:koniecSesji) } catch {}   # v13: gotowość sprzed sesji – od nowa
    if (-not $script:bg -and (-not $script:got -or $poSesji -or ((Get-Date) - [datetime]$script:got.czas).TotalSeconds -ge 45) -and -not $script:graDziala) { Start-Sprawdzenie }   # v21: 45 s zamiast 5 min
    $me = [System.Diagnostics.Process]::GetCurrentProcess()
    try { $me.PriorityClass = 'Normal' } catch {}
    try { Show-CodPanel -Model (Get-PanelGotowoscModel) -Seconds 20 -Przyciski (Get-PrzyciskiGotowosci) -Odswiez { try { Receive-Naprawa } catch {}; [void](Receive-Sprawdzenie); Get-PanelGotowoscModel } }   # v6: naprawa
    catch { LogZ ('Panel gotowości: ' + $_.Exception.Message) }
    try { $me.PriorityClass = 'BelowNormal' } catch {}
    Clear-Pamiec
}

# =====================================================================================================
# Ustawienia (okno): autostart, wentylatory MAX, programy zamykane na czas gry, urządzenie audio
# =====================================================================================================
$script:blokowane = @('steam', 'steamwebhelper', 'steamservice', 'claude', 'explorer', 'powershell', 'pwsh', 'conhost', 'cmd', 'WindowsTerminal', 'ApplicationFrameHost', 'TextInputHost',
    'SystemSettings', 'ShellExperienceHost', 'StartMenuExperienceHost', 'SearchHost', 'LockApp', 'LenovoLegionToolkit', 'Lenovo Legion Toolkit', 'MSIAfterburner', 'RTSS', 'Rainmeter',
    'wallpaper32', 'wallpaper64', 'webwallpaper32', 'TranslucentTB', 'NVIDIA app', 'NVIDIA Overlay', 'nvcontainer', 'Taskmgr', 'notepad') + $codNames
function Get-OknaProgramow {
    $o = @()
    foreach ($p in @(Get-Process -ErrorAction SilentlyContinue)) {
        $n = $p.ProcessName
        if ($script:blokowane -contains $n -or $n -like 'SteelSeries*' -or $n -like 'Claude*' -or $n -like 'cod*') { continue }   # nazwa najpierw – procesu gry nie dotykamy wcale
        if ($p.MainWindowHandle -eq [IntPtr]::Zero -or -not $p.MainWindowTitle) { continue }
        $sciezka = $null; try { $sciezka = $p.Path } catch {}
        if (-not $sciezka -or $sciezka -like "$env:SystemRoot\*") { continue }
        $opis = $null; try { $opis = $p.MainModule.FileVersionInfo.FileDescription } catch {}
        $o += [pscustomobject]@{ nazwa = $(if ($opis) { [string]$opis } else { $n }); proces = $n; uruchom = $sciezka }
    }
    return @($o | Sort-Object proces -Unique | Sort-Object nazwa)
}
function Get-UrzadzeniaOdtwarzania {
    $l = @()
    foreach ($u in @(Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render' -ErrorAction SilentlyContinue)) {
        $stA = (Get-ItemProperty $u.PSPath -Name DeviceState -ErrorAction SilentlyContinue).DeviceState; if ($stA -ne 1) { continue }
        $pr = Get-ItemProperty "$($u.PSPath)\Properties" -ErrorAction SilentlyContinue
        $d = [string]$pr.'{b3f8fa53-0004-438e-9003-51a46e139bfc},6'; if (-not $d) { $d = [string]$pr.'{a45c254e-df1c-4efd-8020-67d146a850e0},2' }
        if ($d) { $l += $d }
    }
    return @($l | Select-Object -Unique)
}
function Set-Autostart([bool]$Wl) {
    if ($Wl) {
        $sh = New-Object -ComObject WScript.Shell; $lnk = $sh.CreateShortcut($startupLnk)
        $lnk.TargetPath = "$env:SystemRoot\System32\conhost.exe"
        $lnk.Arguments = '--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $PSScriptRoot 'Zasobnik_COD.ps1') + '" -Autostart'
        $lnk.WorkingDirectory = $PSScriptRoot; if ($ikonaSkrotu) { $lnk.IconLocation = $ikonaSkrotu }
        $lnk.Description = 'COD Godmode przy zegarze: gotowość do gry, Graj, tryb gry także po starcie gry ze Steama'
        $lnk.Save(); LogZ 'Ustawienia: autostart włączony'
    } elseif (Test-Path $startupLnk) { Remove-Item $startupLnk -Force; LogZ 'Ustawienia: autostart wyłączony' }
}
function Copy-KopiaUstawien([string]$Plik) {
    try { $kd = Join-Path $PSScriptRoot '_kopie_zapasowe'; if (-not (Test-Path $kd)) { New-Item -ItemType Directory -Force -Path $kd | Out-Null }; Copy-Item $Plik (Join-Path $kd ((Split-Path $Plik -Leaf) + '.backup_' + (Get-Date).ToString('yyyyMMdd_HHmm') + '_ustawienia')) -Force } catch {}
}
function Update-UstChroma($ui) {   # v35: obwódka okna Ustawień (podgląd siły i ruchu od razu)
    try { if (Get-Command Set-PanelChroma -ErrorAction SilentlyContinue) { [void](Set-PanelChroma $ui.Child 'ok' 8 -Ruch:(Test-ChromaRuch)) } } catch { LogZ ('Chroma (Ustawienia): ' + $_.Exception.Message) }
}
function New-UstawieniaUI {
    # v5 (1.9.0): okno z nawigacją po lewej (jak Ustawienia Windows 11); nazwy kontrolek z v1 zostają (zapis programów i dźwięku bez zmian)
    $ft = 'Segoe UI Variable Text, Segoe UI'; $fd = 'Segoe UI Variable Display, Segoe UI'; $fi = 'Segoe Fluent Icons, Segoe MDL2 Assets'
    $akc = $(if ($script:PanelAkcentSys -and $script:PanelAkcentSys.jasny2) { [string]$script:PanelAkcentSys.jasny2 } else { '#E3B341' })   # v22: akcent systemu (przełączniki, wybór, przycisk Zapisz)
    $tWl = [Security.SecurityElement]::Escape((Tr 'Włączone')); $tWyl = [Security.SecurityElement]::Escape((Tr 'Wyłączone')); $tZamknij = [Security.SecurityElement]::Escape((Tr 'Zamknij (Esc)'))   # v23: napisy przełączników (szablon – poza tłumaczeniem drzewa)
    $xaml = @"
<Border xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" x:Name="Okno" Background="#202020" CornerRadius="8" Width="1000">
  <Border.Resources>
    <!-- v23 (1.23.0): wygląd jak panel trybu gry przy zegarze (szkło, karty 6 px, nagłówek z ikoną i X) + kontrolki Windows 11 (Fluent)
         na podstawie motywu Fluent z dotnet/wpf (PresentationFramework.Fluent, Dark.xaml, licencja MIT, © .NET Foundation):
         kolory ControlFill / ControlStrongStroke / TextFill, przełącznik 40×20, pole wyboru 20 px, pasek przewijania 2→6 px, rogi 4 / 8 px -->
    <Style x:Key="Karta" TargetType="Border"><Setter Property="Background" Value="#0DFFFFFF"/><Setter Property="BorderBrush" Value="#16FFFFFF"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="6"/><Setter Property="Padding" Value="16,12"/><Setter Property="Margin" Value="0,0,0,4"/></Style>
    <Style x:Key="Wiersz" TargetType="Border"><Setter Property="Background" Value="#0DFFFFFF"/><Setter Property="BorderBrush" Value="#16FFFFFF"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="6"/><Setter Property="Padding" Value="16,11"/><Setter Property="Margin" Value="0,0,0,4"/><Setter Property="MinHeight" Value="64"/></Style>
    <Style x:Key="Grupa" TargetType="TextBlock"><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="14"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="Margin" Value="2,18,0,8"/></Style>
    <Style x:Key="Ik" TargetType="TextBlock"><Setter Property="FontFamily" Value="$fi"/><Setter Property="FontSize" Value="18"/><Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="Width" Value="22"/><Setter Property="TextAlignment" Value="Center"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Margin" Value="2,0,18,0"/></Style>
    <Style x:Key="WTytul" TargetType="TextBlock"><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="14"/><Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="WOpis" TargetType="TextBlock"><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="12"/><Setter Property="Foreground" Value="#C5FFFFFF"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="Margin" Value="0,2,0,0"/></Style>
    <Style x:Key="Nagl" TargetType="TextBlock"><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="14"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="Margin" Value="2,18,0,8"/></Style>
    <Style x:Key="Opis" TargetType="TextBlock"><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="12"/><Setter Property="Foreground" Value="#C5FFFFFF"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="Margin" Value="0,2,0,0"/></Style>
    <Style x:Key="Etyk" TargetType="TextBlock"><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="14"/><Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="Tytul" TargetType="TextBlock"><Setter Property="FontFamily" Value="$fd"/><Setter Property="FontSize" Value="26"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="Margin" Value="2,0,0,6"/></Style>
    <Style TargetType="ToolTip"><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="12"/><Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="Background" Value="#FF2C2C2C"/><Setter Property="BorderBrush" Value="#24FFFFFF"/><Setter Property="Padding" Value="8,5"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ToolTip"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="4" Padding="{TemplateBinding Padding}"><ContentPresenter/></Border></ControlTemplate></Setter.Value></Setter></Style>
    <!-- przełącznik (ToggleSwitch Windows 11): napis Włączone / Wyłączone po lewej, tor 40×20, kulka 12 px (14 px pod kursorem) -->
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="14"/><Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Grid Background="Transparent"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <ContentPresenter VerticalAlignment="Center" Margin="0,0,14,0"/>
          <TextBlock x:Name="Napis" Visibility="Collapsed" Grid.Column="1" Text="$tWyl" FontFamily="$ft" FontSize="14" Foreground="#FFFFFFFF" VerticalAlignment="Center" Margin="0,0,12,0"/>
          <Border x:Name="Tor" Grid.Column="2" Width="40" Height="20" CornerRadius="10" BorderThickness="1" BorderBrush="#8BFFFFFF" Background="#19000000" VerticalAlignment="Center">
            <Ellipse x:Name="Kulka" Width="12" Height="12" Fill="#C5FFFFFF" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="3,0,0,0"/></Border>
        </Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Tor" Property="Background" Value="#0BFFFFFF"/><Setter TargetName="Kulka" Property="Width" Value="14"/><Setter TargetName="Kulka" Property="Height" Value="14"/><Setter TargetName="Kulka" Property="Margin" Value="2,0,0,0"/></Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="Kulka" Property="Width" Value="17"/><Setter TargetName="Kulka" Property="Height" Value="14"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="Napis" Property="Text" Value="$tWl"/><Setter TargetName="Tor" Property="Background" Value="$akc"/><Setter TargetName="Tor" Property="BorderBrush" Value="$akc"/><Setter TargetName="Kulka" Property="Fill" Value="#FF000000"/><Setter TargetName="Kulka" Property="HorizontalAlignment" Value="Right"/><Setter TargetName="Kulka" Property="Margin" Value="0,0,3,0"/></Trigger>
          <MultiTrigger><MultiTrigger.Conditions><Condition Property="IsChecked" Value="True"/><Condition Property="IsMouseOver" Value="True"/></MultiTrigger.Conditions><Setter TargetName="Tor" Property="Opacity" Value="0.9"/><Setter TargetName="Kulka" Property="Margin" Value="0,0,2,0"/></MultiTrigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Napis" Property="Foreground" Value="#5DFFFFFF"/><Setter TargetName="Tor" Property="Opacity" Value="0.45"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="RadioButton">
      <Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="14"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,5,0,5"/><Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <StackPanel Orientation="Horizontal" Background="Transparent">
          <Grid Width="20" Height="20" VerticalAlignment="Center"><Ellipse x:Name="Zew" Stroke="#8BFFFFFF" StrokeThickness="1" Fill="#19000000"/><Ellipse x:Name="Wew" Width="12" Height="12" Fill="#FF000000" Visibility="Collapsed"/></Grid>
          <ContentPresenter VerticalAlignment="Center" Margin="12,0,0,0"/>
        </StackPanel>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Zew" Property="Fill" Value="#0BFFFFFF"/><Setter TargetName="Wew" Property="Width" Value="14"/><Setter TargetName="Wew" Property="Height" Value="14"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="Zew" Property="Fill" Value="$akc"/><Setter TargetName="Zew" Property="Stroke" Value="$akc"/><Setter TargetName="Wew" Property="Visibility" Value="Visible"/></Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="Wew" Property="Width" Value="10"/><Setter TargetName="Wew" Property="Height" Value="10"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <!-- przyciski: ControlFill Default / Secondary / Tertiary (#0F / #15 / #08), obrys #17, rogi 4 – jak przyciski panelu przy zegarze -->
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="13"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Background" Value="#0FFFFFFF"/><Setter Property="BorderBrush" Value="#17FFFFFF"/><Setter Property="Padding" Value="12,5"/><Setter Property="MinWidth" Value="96"/><Setter Property="MinHeight" Value="32"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="B" CornerRadius="4" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#15FFFFFF"/></Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Background" Value="#08FFFFFF"/><Setter Property="Foreground" Value="#C5FFFFFF"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Background" Value="#0BFFFFFF"/><Setter Property="Foreground" Value="#5DFFFFFF"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
      <Setter Property="HorizontalContentAlignment" Value="Center"/>
    </Style>
    <Style x:Key="BtnAkcent" TargetType="Button" BasedOn="{StaticResource Btn}"><Setter Property="Background" Value="$akc"/><Setter Property="BorderBrush" Value="$akc"/><Setter Property="Foreground" Value="#FF000000"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="B" CornerRadius="4" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.9"/></Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.8"/><Setter Property="Foreground" Value="#80000000"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Background" Value="#28FFFFFF"/><Setter TargetName="B" Property="BorderBrush" Value="#00FFFFFF"/><Setter Property="Foreground" Value="#87FFFFFF"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="Link" TargetType="Button" BasedOn="{StaticResource Btn}"><Setter Property="Background" Value="Transparent"/><Setter Property="BorderBrush" Value="Transparent"/><Setter Property="Foreground" Value="$akc"/><Setter Property="Padding" Value="6,2"/><Setter Property="MinWidth" Value="0"/><Setter Property="MinHeight" Value="0"/><Setter Property="FontSize" Value="13"/></Style>
    <Style x:Key="Suwak" TargetType="Slider"><Setter Property="Focusable" Value="False"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Height" Value="24"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Slider"><Grid Background="Transparent">
        <Border Height="4" CornerRadius="2" Background="#33FFFFFF" VerticalAlignment="Center" Margin="4,0"/>
        <Track x:Name="PART_Track">
          <Track.DecreaseRepeatButton><RepeatButton Command="Slider.DecreaseLarge" Focusable="False"><RepeatButton.Template><ControlTemplate TargetType="RepeatButton"><Grid Background="Transparent"><Border Height="4" CornerRadius="2" Background="$akc" VerticalAlignment="Center" Margin="4,0,0,0"/></Grid></ControlTemplate></RepeatButton.Template></RepeatButton></Track.DecreaseRepeatButton>
          <Track.IncreaseRepeatButton><RepeatButton Command="Slider.IncreaseLarge" Focusable="False"><RepeatButton.Template><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></RepeatButton.Template></RepeatButton></Track.IncreaseRepeatButton>
          <Track.Thumb><Thumb Focusable="False"><Thumb.Template><ControlTemplate TargetType="Thumb"><Ellipse Width="16" Height="16" Fill="$akc" Stroke="#FF1A1B20" StrokeThickness="3"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
        </Track></Grid></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="Krok" TargetType="Button" BasedOn="{StaticResource Btn}"><Setter Property="Padding" Value="0"/><Setter Property="MinWidth" Value="32"/><Setter Property="Width" Value="32"/><Setter Property="Height" Value="30"/><Setter Property="MinHeight" Value="0"/><Setter Property="FontSize" Value="15"/></Style>
    <!-- pasek przewijania Windows 11: cienki (2 px), pod kursorem szerszy (6 px) ze strzałkami i tłem -->
    <Style x:Key="PasekPrzycisk" TargetType="RepeatButton"><Setter Property="Focusable" Value="False"/><Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"><ContentPresenter x:Name="G" TextElement.FontFamily="$fi" TextElement.FontSize="8" TextElement.Foreground="#C5FFFFFF" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="G" Property="TextElement.Foreground" Value="#FFFFFFFF"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="PasekStrona" TargetType="RepeatButton"><Setter Property="Focusable" Value="False"/><Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="PasekKciuk" TargetType="Thumb"><Setter Property="Focusable" Value="False"/><Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Thumb"><Border CornerRadius="3" Background="#8BFFFFFF"/></ControlTemplate></Setter.Value></Setter></Style>
    <ControlTemplate x:Key="PasekPionowy" TargetType="ScrollBar">
      <Grid x:Name="G" Background="Transparent">
        <Grid.RowDefinitions><RowDefinition Height="12"/><RowDefinition Height="*"/><RowDefinition Height="12"/></Grid.RowDefinitions>
        <Border x:Name="Tlo" Grid.RowSpan="3" CornerRadius="6" Background="#2C2C2C" Opacity="0"/>
        <RepeatButton x:Name="W" Style="{StaticResource PasekPrzycisk}" Content="&#xEDDB;" Command="ScrollBar.LineUpCommand" Opacity="0"/>
        <Track x:Name="PART_Track" Grid.Row="1" IsDirectionReversed="True">
          <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource PasekStrona}" Command="ScrollBar.PageUpCommand"/></Track.DecreaseRepeatButton>
          <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource PasekStrona}" Command="ScrollBar.PageDownCommand"/></Track.IncreaseRepeatButton>
          <Track.Thumb><Thumb x:Name="K" Style="{StaticResource PasekKciuk}" Width="2" HorizontalAlignment="Center" MinHeight="24"/></Track.Thumb>
        </Track>
        <RepeatButton x:Name="N" Grid.Row="2" Style="{StaticResource PasekPrzycisk}" Content="&#xEDDC;" Command="ScrollBar.LineDownCommand" Opacity="0"/>
      </Grid>
      <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Tlo" Property="Opacity" Value="1"/><Setter TargetName="W" Property="Opacity" Value="1"/><Setter TargetName="N" Property="Opacity" Value="1"/><Setter TargetName="K" Property="Width" Value="6"/></Trigger></ControlTemplate.Triggers>
    </ControlTemplate>
    <ControlTemplate x:Key="PasekPoziomy" TargetType="ScrollBar">
      <Grid Background="Transparent">
        <Grid.ColumnDefinitions><ColumnDefinition Width="12"/><ColumnDefinition Width="*"/><ColumnDefinition Width="12"/></Grid.ColumnDefinitions>
        <Border x:Name="Tlo" Grid.ColumnSpan="3" CornerRadius="6" Background="#2C2C2C" Opacity="0"/>
        <RepeatButton x:Name="W" Style="{StaticResource PasekPrzycisk}" Content="&#xEDD9;" Command="ScrollBar.LineLeftCommand" Opacity="0"/>
        <Track x:Name="PART_Track" Grid.Column="1">
          <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource PasekStrona}" Command="ScrollBar.PageLeftCommand"/></Track.DecreaseRepeatButton>
          <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource PasekStrona}" Command="ScrollBar.PageRightCommand"/></Track.IncreaseRepeatButton>
          <Track.Thumb><Thumb x:Name="K" Style="{StaticResource PasekKciuk}" Height="2" VerticalAlignment="Center" MinWidth="24"/></Track.Thumb>
        </Track>
        <RepeatButton x:Name="N" Grid.Column="2" Style="{StaticResource PasekPrzycisk}" Content="&#xEDDA;" Command="ScrollBar.LineRightCommand" Opacity="0"/>
      </Grid>
      <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Tlo" Property="Opacity" Value="1"/><Setter TargetName="W" Property="Opacity" Value="1"/><Setter TargetName="N" Property="Opacity" Value="1"/><Setter TargetName="K" Property="Height" Value="6"/></Trigger></ControlTemplate.Triggers>
    </ControlTemplate>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="12"/><Setter Property="MinWidth" Value="12"/><Setter Property="Background" Value="Transparent"/><Setter Property="Template" Value="{StaticResource PasekPionowy}"/>
      <Style.Triggers><Trigger Property="Orientation" Value="Horizontal"><Setter Property="Width" Value="Auto"/><Setter Property="MinWidth" Value="0"/><Setter Property="Height" Value="12"/><Setter Property="MinHeight" Value="12"/><Setter Property="Template" Value="{StaticResource PasekPoziomy}"/></Trigger></Style.Triggers>
    </Style>
    <!-- lista wyboru (ComboBox Windows 11): pole #0F, rozwijana lista #2C2C2C z rogami 8 px, zaznaczenie z paskiem akcentu -->
    <Style x:Key="Lista" TargetType="ComboBox">
      <Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="13"/><Setter Property="Width" Value="220"/><Setter Property="Height" Value="32"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox">
        <Grid>
          <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
            <ToggleButton.Template><ControlTemplate TargetType="ToggleButton">
              <Border x:Name="B" CornerRadius="4" Background="#0FFFFFFF" BorderBrush="#17FFFFFF" BorderThickness="1"><TextBlock Text="&#xE70D;" FontFamily="$fi" FontSize="11" Foreground="#C5FFFFFF" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,12,0"/></Border>
              <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#15FFFFFF"/></Trigger><Trigger Property="IsChecked" Value="True"><Setter TargetName="B" Property="Background" Value="#08FFFFFF"/></Trigger></ControlTemplate.Triggers>
            </ControlTemplate></ToggleButton.Template>
          </ToggleButton>
          <ContentPresenter IsHitTestVisible="False" Content="{TemplateBinding SelectionBoxItem}" Margin="12,0,32,0" VerticalAlignment="Center" HorizontalAlignment="Left"/>
          <Popup IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True" Focusable="False" PopupAnimation="Fade">
            <Border Background="#FF2C2C2C" BorderBrush="#24FFFFFF" BorderThickness="1" CornerRadius="8" MinWidth="{TemplateBinding ActualWidth}" MaxHeight="340" Margin="0,4,0,0" Padding="0,3"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel IsItemsHost="True"/></ScrollViewer></Border>
          </Popup>
        </Grid>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="13"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem">
        <Grid Margin="5,2"><Border x:Name="B" CornerRadius="4" Background="Transparent" Padding="11,6"><ContentPresenter/></Border><Border x:Name="P" Width="3" Height="16" CornerRadius="1.5" HorizontalAlignment="Left" Background="$akc" Visibility="Collapsed"/></Grid>
        <ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="B" Property="Background" Value="#0FFFFFFF"/><Setter TargetName="P" Property="Visibility" Value="Visible"/></Trigger><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="B" Property="Background" Value="#15FFFFFF"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <!-- pole tekstowe (TextBox Windows 11): dolna krawędź #8B, po kliknięciu akcent 2 px i ciemniejsze tło -->
    <Style x:Key="SzukajPole" TargetType="TextBox">
      <Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="CaretBrush" Value="#FFFFFFFF"/><Setter Property="SelectionBrush" Value="$akc"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="13"/><Setter Property="Height" Value="34"/><Setter Property="Padding" Value="34,0,10,0"/><Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
        <Grid><Border x:Name="B" CornerRadius="4" Background="#0FFFFFFF" BorderBrush="#12FFFFFF" BorderThickness="1"><ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="Center"/></Border>
          <Border x:Name="D" Height="1" VerticalAlignment="Bottom" Margin="3,0" Background="#8BFFFFFF"/></Grid>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#15FFFFFF"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="Background" Value="#B31E1E1E"/><Setter TargetName="D" Property="Background" Value="$akc"/><Setter TargetName="D" Property="Height" Value="2"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="NavItem" TargetType="ListBoxItem">
      <Setter Property="Foreground" Value="#FFFFFFFF"/><Setter Property="FontFamily" Value="$ft"/><Setter Property="FontSize" Value="14"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,1"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem">
        <Grid><Border x:Name="Bg" CornerRadius="4" Background="Transparent" Padding="12,8"><ContentPresenter/></Border>
          <Border x:Name="Pas" Width="3" Height="16" CornerRadius="1.5" HorizontalAlignment="Left" Background="$akc" Visibility="Collapsed"/></Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bg" Property="Background" Value="#0FFFFFFF"/></Trigger>
          <Trigger Property="IsSelected" Value="True"><Setter TargetName="Bg" Property="Background" Value="#12FFFFFF"/><Setter TargetName="Pas" Property="Visibility" Value="Visible"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Border.Resources>
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="270"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="640"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <Grid x:Name="Naglowek" Grid.ColumnSpan="2" Background="Transparent" Margin="18,12,10,10">
      <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <Image x:Name="LogoU" Width="20" Height="20" VerticalAlignment="Center" RenderOptions.BitmapScalingMode="HighQuality"/>
      <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center"><Viewbox Height="11" Stretch="Uniform" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="12,0,0,0"><Canvas Width="920.5" Height="72"><Path Data="M67,10.5 A36,36 0 1 0 67,61.5 M130,0 A36,36 0 1 1 129.9,0 Z M193,0 H213 A36,36 0 0 1 213,72 H193 M372.4,10.5 A36,36 0 1 0 383,36 H353 M446,0 A36,36 0 1 1 445.9,0 Z M509,0 H529 A36,36 0 0 1 529,72 H509 M592,72 V0 L626,42 L660,0 V72 M723,0 A36,36 0 1 1 722.9,0 Z M786,0 H806 A36,36 0 0 1 806,72 H786 M869,0 H915 M869,36 H915 M869,72 H915" Stroke="#FFEDEFF2" StrokeThickness="11.0" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox><TextBlock x:Name="Podtytul" Text="Ustawienia" Margin="14,0,8,0" FontFamily="$ft" FontSize="12" Foreground="#C5FFFFFF" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/></StackPanel>
      <Button x:Name="ZamknijX" Grid.Column="2" Width="36" Height="30" Cursor="Hand" Focusable="False" VerticalAlignment="Center" ToolTip="$tZamknij">
        <Button.Template><ControlTemplate TargetType="Button"><Border x:Name="B" CornerRadius="4" Background="#00FFFFFF">
          <TextBlock Text="&#xE8BB;" FontFamily="$fi" FontSize="10" Foreground="#C5FFFFFF" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
          <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#0FFFFFFF"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Background" Value="#08FFFFFF"/></Trigger></ControlTemplate.Triggers>
        </ControlTemplate></Button.Template>
      </Button>
    </Grid>
    <DockPanel Grid.Row="1" Margin="14,0,8,0">
      <Grid DockPanel.Dock="Top" Margin="0,2,6,12">
        <TextBox x:Name="Szukaj" Style="{StaticResource SzukajPole}"/>
        <TextBlock FontFamily="$fi" Text="&#xE721;" FontSize="14" Foreground="#C5FFFFFF" VerticalAlignment="Center" Margin="12,0,0,0" IsHitTestVisible="False"/>
        <TextBlock x:Name="SzukajPodp" Text="Znajdź ustawienie" FontFamily="$ft" FontSize="13" Foreground="#87FFFFFF" VerticalAlignment="Center" Margin="35,0,0,0" IsHitTestVisible="False"/>
      </Grid>
      <ListBox x:Name="Nav" Background="Transparent" BorderThickness="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
        <ListBoxItem Style="{StaticResource NavItem}" Tag="Ogolne" IsSelected="True"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xE713;" Margin="0,2,14,0"/><TextBlock Text="Ogólne"/></StackPanel></ListBoxItem>
        <ListBoxItem Style="{StaticResource NavItem}" Tag="Gra"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xE7FC;" Margin="0,2,14,0"/><TextBlock Text="Tryb gry"/></StackPanel></ListBoxItem>
        <ListBoxItem Style="{StaticResource NavItem}" Tag="Wzorzec"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xE790;" Margin="0,2,14,0"/><TextBlock Text="Ustawienia gry"/></StackPanel></ListBoxItem>
        <ListBoxItem Style="{StaticResource NavItem}" Tag="System"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xE7F8;" Margin="0,2,14,0"/><TextBlock Text="System"/></StackPanel></ListBoxItem>
        <ListBoxItem Style="{StaticResource NavItem}" Tag="Pow"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xEA8F;" Margin="0,2,14,0"/><TextBlock Text="Powiadomienia"/></StackPanel></ListBoxItem>
        <ListBoxItem Style="{StaticResource NavItem}" Tag="Prog"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xE71D;" Margin="0,2,14,0"/><TextBlock Text="Programy w tle"/></StackPanel></ListBoxItem>
        <ListBoxItem Style="{StaticResource NavItem}" Tag="Dzwiek"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xE767;" Margin="0,2,14,0"/><TextBlock Text="Dźwięk"/></StackPanel></ListBoxItem>
        <ListBoxItem Style="{StaticResource NavItem}" Tag="Diag"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xE9D9;" Margin="0,2,14,0"/><TextBlock Text="Diagnostyka i kopie"/></StackPanel></ListBoxItem>
        <ListBoxItem Style="{StaticResource NavItem}" Tag="Dodatki"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xEA86;" Margin="0,2,14,0"/><TextBlock Text="Dodatki"/></StackPanel></ListBoxItem>
        <ListBoxItem Style="{StaticResource NavItem}" Tag="Info"><StackPanel Orientation="Horizontal"><TextBlock FontFamily="$fi" Text="&#xE946;" Margin="0,2,14,0"/><TextBlock Text="O programie"/></StackPanel></ListBoxItem>
      </ListBox>
    </DockPanel>
    <ScrollViewer x:Name="Tresc" Grid.Row="1" Grid.Column="1" VerticalScrollBarVisibility="Auto" Margin="8,0,14,0">
      <Grid Margin="0,0,12,12">
        <StackPanel x:Name="Str_Ogolne">
          <TextBlock Text="Ogólne" Style="{StaticResource Tytul}"/>
          <TextBlock Text="Start" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE7E8;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Ikona COD Godmode przy zegarze od startu Windows"/><TextBlock Style="{StaticResource WOpis}" Text="Gotowość i tryb gry działają także, gdy uruchomisz grę ze Steama, Battle.net albo Xbox."/></StackPanel>
            <CheckBox x:Name="Autostart" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE823;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Start od razu po zalogowaniu (Harmonogram zadań Windows)"/><TextBlock Style="{StaticResource WOpis}" Text="Ikona pojawia się kilka sekund po zalogowaniu. Bez uprawnień administratora."/></StackPanel>
            <CheckBox x:Name="StartNatychmiast" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <TextBlock Text="Gra" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE7FC;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Platforma gry"/><TextBlock x:Name="PlatOpis" Style="{StaticResource WOpis}" Text=""/></StackPanel></Grid>
            <StackPanel Margin="42,10,0,0">
              <RadioButton x:Name="PlatAuto" GroupName="plat" Content="Automatycznie – tam, gdzie gra jest zainstalowana"/>
              <RadioButton x:Name="PlatSteam" GroupName="plat" Content="Steam"/>
              <RadioButton x:Name="PlatBnet" GroupName="plat" Content="Battle.net"/>
              <RadioButton x:Name="PlatXbox" GroupName="plat" Content="Aplikacja Xbox (PC Game Pass)"/></StackPanel></StackPanel></Border>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE707;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="W co grasz"/><TextBlock Style="{StaticResource WOpis}" Text="Od tego zależą nazwy i porady w panelach, powiadomieniach i raporcie."/></StackPanel></Grid>
            <StackPanel Margin="42,10,0,0">
              <RadioButton x:Name="TrybDmz" GroupName="trybgry" Content="DMZ"/>
              <RadioButton x:Name="TrybWz" GroupName="trybgry" Content="Warzone"/>
              <RadioButton x:Name="TrybMp" GroupName="trybgry" Content="Multiplayer"/>
              <RadioButton x:Name="TrybRozne" GroupName="trybgry" Content="Różne tryby"/></StackPanel></StackPanel></Border>
          <TextBlock Text="Wygląd" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE771;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Tło paneli"/><TextBlock Style="{StaticResource WOpis}" Text="Dotyczy paneli, podglądu po najechaniu i tego okna."/></StackPanel></Grid>
            <StackPanel Margin="42,10,0,0">
              <RadioButton x:Name="TloDelikatne" GroupName="tlo" Content="Mrożona szyba – rozmyta tapeta (zalecane)"/>
              <RadioButton x:Name="TloMocne" GroupName="tlo" Content="Mocniej oszronione" Visibility="Collapsed"/>
              <RadioButton x:Name="TloPrzejrzyste" GroupName="tlo" Content="Przejrzyste – bez rozmycia"/>
              <RadioButton x:Name="TloAkryl" GroupName="tlo" Content="Akryl systemowy – jak menu Windows"/></StackPanel></StackPanel></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE790;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Przezroczystość szyby"/><TextBlock Style="{StaticResource WOpis}" Text="Więcej = więcej tapety (zawsze rozmytej). Przy bardzo jasnej tapecie zmniejsz."/></StackPanel>
            <StackPanel x:Name="Kr_PanelPrzezr" Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE781;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Siła chromy"/><TextBlock Style="{StaticResource WOpis}" Text="Świecąca obwódka paneli i przycisku Graj. 0% wyłącza ją, kolory uwagi i błędu zostają."/></StackPanel>
            <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Margin="16,0,0,0"><Slider x:Name="ChromaSila" Style="{StaticResource Suwak}" Width="180" Minimum="0" Maximum="100" TickFrequency="5" IsSnapToTickEnabled="True" LargeChange="10"/><TextBlock x:Name="ChromaProc" Width="46" TextAlignment="Right" FontFamily="$ft" FontSize="13" FontWeight="SemiBold" Foreground="#FFFFFFFF" VerticalAlignment="Center"/></StackPanel></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE72C;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Powolny ruch chromy"/><TextBlock Style="{StaticResource WOpis}" Text="Jeden obrót na 20 s, tylko przy otwartym panelu. W trakcie gry zawsze stoi."/></StackPanel>
            <CheckBox x:Name="ChromaRuch" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE774;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Język · Language"/><TextBlock Style="{StaticResource WOpis}" Text="Panele, powiadomienia, menu i raport. To okno zmieni język przy następnym otwarciu."/></StackPanel></Grid>
            <StackPanel Margin="42,10,0,0">
              <RadioButton x:Name="JezykAuto" GroupName="jezyk" Content="Automatycznie – jak w instalatorze albo w Windows"/>
              <RadioButton x:Name="JezykPl" GroupName="jezyk" Content="Polski"/>
              <RadioButton x:Name="JezykEn" GroupName="jezyk" Content="English"/></StackPanel></StackPanel></Border>
        </StackPanel>
        <StackPanel x:Name="Str_Gra" Visibility="Collapsed">
          <TextBlock Text="Tryb gry" Style="{StaticResource Tytul}"/>
          <TextBlock Text="Optymalizacja gry przy starcie" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE7FC;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Tryb gry przygotowuje komputer i grę przy każdym starcie – po grze wszystko wraca"/><TextBlock Style="{StaticResource WOpis}" Text="Zawsze: ustawienia z wzorca, limit klatek, dźwięk i zamykanie programów w tle. Resztę włączasz poniżej i na stronie System."/>
              <TextBlock x:Name="OptStan" Style="{StaticResource WOpis}" Margin="0,6,0,0" Foreground="$akc"/></StackPanel></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE7F8;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Tryb własny Legion na czas gry"/><TextBlock x:Name="OptLegionOpis" Style="{StaticResource WOpis}" Text="Legion Toolkit przełącza laptop w Tryb własny (pełna moc procesora i karty graficznej) przy starcie trybu gry; po grze wraca poprzedni tryb."/></StackPanel>
            <CheckBox x:Name="OptLegion" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE945;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Zasilanie Windows: Najlepsza wydajność na czas gry"/><TextBlock Style="{StaticResource WOpis}" Text="Przełączany przy starcie, po grze wraca poprzedni."/></StackPanel>
            <CheckBox x:Name="OptZasilanie" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xEC4A;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Programy w tle na rdzenie oszczędne na czas gry"/><TextBlock Style="{StaticResource WOpis}" Text="Rdzenie wydajne zostają dla gry. Nic nie jest zamykane."/></StackPanel>
            <CheckBox x:Name="OptTlo" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE718;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Programy w tle tylko na rdzeniach oszczędnych (przypięcie)"/><TextBlock Style="{StaticResource WOpis}" Text="Mocniejsza wersja opcji powyżej: programy w tle ani na chwilę nie zabierają rdzeni wydajnych."/></StackPanel>
            <CheckBox x:Name="OptTloE" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE767;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Dźwięk po skanie startowym gry"/><TextBlock Style="{StaticResource WOpis}" Text="Po starcie gry przez kilka minut jest więcej przycięć. Dźwięk oznacza, że można zaczynać mecz."/></StackPanel>
            <CheckBox x:Name="OptSkan" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE770;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Więcej optymalizacji Windows"/><TextBlock Style="{StaticResource WOpis}" Text="Windows Update, Wi-Fi, karta sieciowa, priorytet gry i Defender."/></StackPanel>
            <Button x:Name="OptSystem" Grid.Column="2" Style="{StaticResource Btn}" Content="Otwórz stronę System" Margin="16,0,0,0"/></Grid></Border>
          <TextBlock Text="Na czas gry" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE9CA;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Wentylatory na maksimum"/><TextBlock x:Name="WentylatoryOpis" Style="{StaticResource WOpis}" Text="Szybkie akcje Legion Toolkit COD-Wentylatory-MAX / -Auto. Głośno – domyślnie wyłączone."/></StackPanel>
            <CheckBox x:Name="Wentylatory" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <TextBlock Text="Po sesji" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE8A5;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Otwieraj raport sesji w przeglądarce od razu po grze"/></StackPanel>
            <CheckBox x:Name="RaportAuto" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE7F4;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Panel końcowy widoczny przez"/></StackPanel>
            <StackPanel x:Name="Kr_PanelKoniecSek" Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Margin="16,0,0,0"/></Grid></Border>
          <TextBlock Text="Progi uwag (ikona i podgląd)" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE839;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Ping – żółta ikona od"/></StackPanel>
            <StackPanel x:Name="Kr_ProgPing" Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE7BA;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Temperatura karty – żółta ikona od"/></StackPanel>
            <StackPanel x:Name="Kr_ProgTemp" Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Margin="16,0,0,0"/></Grid></Border>
        </StackPanel>
        <StackPanel x:Name="Str_Wzorzec" Visibility="Collapsed">
          <TextBlock Text="Ustawienia gry" Style="{StaticResource Tytul}"/>
          <TextBlock Text="Profil grafiki" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE7F4;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock x:Name="ProfStan" Style="{StaticResource WTytul}"/><TextBlock Style="{StaticResource WOpis}" Text="Opóźnienie: DLSS Ultra Performance. Balans: ładniejszy obraz, opóźnienie ok. 2 ms wyższe. Działa od razu, bez Zapisz."/>
              <TextBlock x:Name="ProfWynik" Style="{StaticResource WOpis}" Margin="0,6,0,0" Foreground="#FF6CCB5F" Visibility="Collapsed"/></StackPanel></Grid>
            <StackPanel Orientation="Horizontal" Margin="42,12,0,0"><Button x:Name="ProfOpoznienie" Style="{StaticResource Btn}" Content="Opóźnienie" Margin="0,0,8,0"/><Button x:Name="ProfBalans" Style="{StaticResource Btn}" Content="Balans"/></StackPanel></StackPanel></Border>
          <TextBlock Text="Wzorzec" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE81C;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock x:Name="WzStan" Style="{StaticResource WTytul}"/><TextBlock Style="{StaticResource WOpis}" Text="Graj przy każdym starcie przywraca ustawienia z wzorca. Po celowej zmianie w grze zapisz je jako nowy wzorzec."/>
              <TextBlock x:Name="WzWynik" Style="{StaticResource WOpis}" Margin="0,6,0,0" Foreground="#FF6CCB5F" Visibility="Collapsed"/></StackPanel></Grid>
            <StackPanel Orientation="Horizontal" Margin="42,12,0,0"><Button x:Name="WzZapisz" Style="{StaticResource Btn}" Content="Zapisz obecne ustawienia gry jako wzorzec" Margin="0,0,8,0"/><Button x:Name="WzPrzywroc" Style="{StaticResource Btn}" Content="Przywróć ustawienia z wzorca"/></StackPanel></StackPanel></Border>
          <TextBlock Style="{StaticResource WOpis}" Margin="2,10,0,0" Text="Wartości wzorca ułożone jak w menu grafiki gry. Zmiana na liście trafia do wzorca po kliknięciu Zapisz u dołu okna – gra dostanie ją przy następnym Graj (albo od razu: Przywróć ustawienia z wzorca, przy zamkniętej grze). Na żółto: inna wartość w grze teraz."/>
          <StackPanel x:Name="WzLista"/>
        </StackPanel>
        <StackPanel x:Name="Str_System" Visibility="Collapsed">
          <TextBlock Text="System" Style="{StaticResource Tytul}"/>
          <TextBlock Text="Pomocnik systemowy" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xEA18;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock x:Name="SysStan" Style="{StaticResource WTytul}"/><TextBlock Style="{StaticResource WOpis}" Text="Zmiany w Windows wymagają uprawnień administratora. Pomocnik to zadanie w Harmonogramie zadań, które uruchamia tylko COD Godmode (na starcie i końcu gry albo po kliknięciu Zapisz). Jedna zgoda teraz – potem bez okien zgody. Każdą zmianę da się cofnąć."/></StackPanel></Grid>
            <WrapPanel Margin="42,12,0,0"><Button x:Name="SysInstaluj" Style="{StaticResource BtnAkcent}" Content="Włącz pomocnika (zgoda administratora)" Margin="0,0,8,0"/><Button x:Name="SysUsun" Style="{StaticResource Btn}" Content="Usuń pomocnika i cofnij zmiany" Margin="0,0,8,0"/><Button x:Name="SysLog" Style="{StaticResource Link}" Content="Dziennik pomocnika"/></WrapPanel></StackPanel></Border>
          <TextBlock Text="Na czas gry – po grze wraca" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE895;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Sesja bez przeszkód: wstrzymaj Windows Update i indeksowanie"/><TextBlock Style="{StaticResource WOpis}" Text="Pauza aktualizacji (sama wygasa po 12 h), zatrzymane pobieranie w tle i indeksowanie plików. Trwającej instalacji nie przerywa. Do tego pomiar, które sterowniki obciążają proces System (tylko odczyt). OneDrive, iCloud i Łącze z telefonem tryb gry zamyka już teraz."/></StackPanel>
            <CheckBox x:Name="SysSesja" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE701;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Wyłącz Wi-Fi, gdy gra idzie po kablu"/><TextBlock Style="{StaticResource WOpis}" Text="Wi-Fi szukające sieci w tle potrafi dawać skoki pingu."/></StackPanel>
            <CheckBox x:Name="SysWifi" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <TextBlock Text="Na stałe – z cofaniem" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE839;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Karta sieciowa bez oszczędzania energii"/><TextBlock Style="{StaticResource WOpis}" Text="Łącze nie zasypia między pakietami. Przy zmianie karta rozłączy się na kilka sekund."/></StackPanel>
            <CheckBox x:Name="SysSiec" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE945;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Wysoki priorytet procesora i dysku dla gry"/><TextBlock Style="{StaticResource WOpis}" Text="Ustawienie Windows, bez dotykania procesu gry. Działa od następnego uruchomienia gry."/></StackPanel>
            <CheckBox x:Name="SysPriorytet" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xEA18;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Wyklucz folder gry i cache shaderów ze skanowania Defendera"/><TextBlock Style="{StaticResource WOpis}" Text="Mniej przycięć przy wczytywaniu map. Te foldery nie będą skanowane w czasie rzeczywistym."/></StackPanel>
            <CheckBox x:Name="SysDefender" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <TextBlock Text="Strażnik w trakcie gry" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE9D9;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock x:Name="SysStraznik" Style="{StaticResource WTytul}"/><TextBlock Style="{StaticResource WOpis}" Text="Zapisuje programy, które w trakcie gry zajmowały procesor lub dysk. Wynik jest w raporcie sesji."/></StackPanel></Grid></Border>
        </StackPanel>
        <StackPanel x:Name="Str_Pow" Visibility="Collapsed">
          <TextBlock Text="Powiadomienia" Style="{StaticResource Tytul}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE7ED;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Tylko najważniejsze"/><TextBlock Style="{StaticResource WOpis}" Text="Karta zwalnia z gorąca, awaria przez sterownik lub obcy program, gra czeka na aktualizację, sterownik zmienił ustawienie, nowa wersja programu albo jej nieudana instalacja. Reszta czeka w raporcie i panelu."/></StackPanel>
            <CheckBox x:Name="PowWazne" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <StackPanel x:Name="PowRodzaje">
          <TextBlock Text="Rodzaje" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE8A5;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Raport sesji gotowy"/><CheckBox x:Name="Pow_raport" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE895;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Nowy sterownik NVIDIA, aktualizacja gry, zmienione ustawienie sterownika"/><CheckBox x:Name="Pow_aktualizacja" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE9D9;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Benchmark po zmianie wersji – przypomnienie i wynik"/><CheckBox x:Name="Pow_bench" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE787;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Podsumowanie tygodnia (niedziela 21:00)"/><CheckBox x:Name="Pow_tydzien" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE777;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Windows czeka na restart"/><CheckBox x:Name="Pow_windows" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE7BA;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Awaria gry – przyczyna i sprzątanie"/><CheckBox x:Name="Pow_awaria" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE7FC;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Komunikaty trybu gry (już działa, gra się zamyka, przerwana sesja)"/><CheckBox x:Name="Pow_tryb" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE896;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Nowa wersja COD Godmode (raz na dobę, z przyciskiem Zainstaluj)"/><CheckBox x:Name="Pow_program" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          </StackPanel>
          <TextBlock Text="Cisza nocna" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE708;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Nie pokazuj powiadomień w nocy (krytyczne zawsze)"/><TextBlock Style="{StaticResource WOpis}" Text="Pominięte w nocy powiadomienia z ikony przy zegarze pojawią się po ciszy nocnej."/></StackPanel>
            <CheckBox x:Name="CiszaNocna" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE823;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Godziny ciszy"/>
            <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center"><TextBlock Text="od" Style="{StaticResource Etyk}" Margin="0,0,8,0"/><StackPanel x:Name="Kr_CiszaOd" Orientation="Horizontal"/>
              <TextBlock Text="do" Style="{StaticResource Etyk}" Margin="16,0,8,0"/><StackPanel x:Name="Kr_CiszaDo" Orientation="Horizontal"/></StackPanel></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xEA8F;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Tak wyglądają powiadomienia COD Godmode"/>
            <Button x:Name="TestPow" Grid.Column="2" Style="{StaticResource Btn}" Content="Wyślij powiadomienie testowe" Margin="16,0,0,0"/></Grid></Border>
        </StackPanel>
        <StackPanel x:Name="Str_Prog" Visibility="Collapsed">
          <TextBlock Text="Programy w tle" Style="{StaticResource Tytul}"/>
          <TextBlock Text="Zamykane na czas gry i przywracane po grze" Style="{StaticResource Grupa}"/>
          <StackPanel x:Name="Programy"/>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE710;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Dodaj program"/><TextBlock Style="{StaticResource WOpis}" Text="Nie dodawaj tu SteelSeries (słuchawki), Steam ani Claude – nie ma ich na liście. Program dostaje 5 s na zwykłe zamknięcie, dopiero potem zamykany jest siłą."/></StackPanel>
            <Button x:Name="Dodaj" Grid.Column="2" Style="{StaticResource Btn}" Content="+ Dodaj otwarty program" Margin="16,0,0,0"/></Grid>
            <StackPanel x:Name="Otwarte" Visibility="Collapsed" Margin="42,8,0,0"/></StackPanel></Border>
        </StackPanel>
        <StackPanel x:Name="Str_Dzwiek" Visibility="Collapsed">
          <TextBlock Text="Dźwięk" Style="{StaticResource Tytul}"/>
          <TextBlock Text="Dźwięk w grze" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE767;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Wyjście dźwięku, czat głosowy i mikrofon w grze"/><TextBlock Style="{StaticResource WOpis}" Text="Graj ustawia w grze wybrane urządzenie przy każdym starcie."/></StackPanel></Grid>
            <StackPanel x:Name="Audio" Margin="42,10,0,0"/></StackPanel></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE720;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Ustaw też domyślny mikrofon Windows (np. dla Discorda)"/>
            <CheckBox x:Name="Mikrofon" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
        </StackPanel>
        <StackPanel x:Name="Str_Diag" Visibility="Collapsed">
          <TextBlock Text="Diagnostyka i kopie" Style="{StaticResource Tytul}"/>
          <TextBlock Text="Diagnostyka" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE9D9;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Zapisuj ciche błędy skryptów (diagnostyka__COD.log)"/><TextBlock Style="{StaticResource WOpis}" Text="Pomaga znaleźć błędy, których nie widać."/></StackPanel>
            <CheckBox x:Name="Diagnostyka" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE8A5;"/>
            <WrapPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Dzienniki" VerticalAlignment="Center" Margin="0,0,12,0"/><Button x:Name="OtworzDiag" Style="{StaticResource Link}" Content="Dziennik diagnostyczny"/><Button x:Name="OtworzLog" Style="{StaticResource Link}" Content="Dziennik trybu gry"/><Button x:Name="OtworzLogZ" Style="{StaticResource Link}" Content="Dziennik ikony"/></WrapPanel></Grid></Border>
          <TextBlock Text="Kopie zapasowe" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE8C8;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Najnowszych kopii każdego pliku"/><TextBlock Style="{StaticResource WOpis}" Text="Starsze kopie trafiają do _kopie_zapasowe\archiwum_kopii.zip – nic nie ginie."/></StackPanel>
            <StackPanel x:Name="Kr_KopieIle" Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE8B7;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Folder kopii zapasowych"/>
            <Button x:Name="OtworzKopie" Grid.Column="2" Style="{StaticResource Btn}" Content="Otwórz folder kopii" Margin="16,0,0,0"/></Grid></Border>
        </StackPanel>
        <StackPanel x:Name="Str_Dodatki" Visibility="Collapsed">
          <TextBlock Text="Dodatki" Style="{StaticResource Tytul}"/>
          <TextBlock Text="Podgląd po najechaniu na ikonę" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE7B3;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Pokazuj podgląd parametrów po najechaniu na ikonę przy zegarze"/><TextBlock Style="{StaticResource WOpis}" Text="Znika od razu po zjechaniu z ikony i nie pokazuje się w trakcie gry."/></StackPanel>
            <CheckBox x:Name="PodgladIkony" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <TextBlock Text="Pokazuj w podglądzie" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE7F4;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Karta graficzna – obciążenie, temperatura, moc, zegar, pamięć"/><CheckBox x:Name="Pod_gpu" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE7F8;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Procesor – obciążenie i pamięć RAM"/><CheckBox x:Name="Pod_cpu" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE701;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="Sieć – ping (zapytanie co 2 s tylko przy otwartym podglądzie)"/><CheckBox x:Name="Pod_siec" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock Style="{StaticResource Ik}" Text="&#xE83F;"/>
            <TextBlock Grid.Column="1" Style="{StaticResource WTytul}" VerticalAlignment="Center" Text="System – zasilanie, sterownik, ostatnia sesja (z Legion Toolkit także tryb Legion)"/><CheckBox x:Name="Pod_system" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
        </StackPanel>
        <StackPanel x:Name="Str_Info" Visibility="Collapsed">
          <TextBlock Text="O programie" Style="{StaticResource Tytul}"/>
          <Border Style="{StaticResource Wiersz}" Margin="0,14,0,4"><StackPanel>
            <StackPanel Orientation="Horizontal"><Image x:Name="LogoInfo" Width="56" Height="56" Margin="0,0,16,0"/>
              <StackPanel VerticalAlignment="Center"><Viewbox Height="19" Stretch="Uniform" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="1,0,0,8"><Canvas Width="920.5" Height="72"><Path Data="M67,10.5 A36,36 0 1 0 67,61.5 M130,0 A36,36 0 1 1 129.9,0 Z M193,0 H213 A36,36 0 0 1 213,72 H193 M372.4,10.5 A36,36 0 1 0 383,36 H353 M446,0 A36,36 0 1 1 445.9,0 Z M509,0 H529 A36,36 0 0 1 529,72 H509 M592,72 V0 L626,42 L660,0 V72 M723,0 A36,36 0 1 1 722.9,0 Z M786,0 H806 A36,36 0 0 1 806,72 H786 M869,0 H915 M869,36 H915 M869,72 H915" Stroke="#FFEDEFF2" StrokeThickness="11.0" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/></Canvas></Viewbox>
                <TextBlock x:Name="Wersja" FontFamily="$ft" FontSize="13" Foreground="#C5FFFFFF"/></StackPanel></StackPanel>
            <TextBlock x:Name="InfoTekst" Style="{StaticResource WOpis}" Margin="0,12,0,0"/></StackPanel></Border>
          <TextBlock Text="Linki" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><StackPanel>
            <WrapPanel Margin="-6,0,0,0"><Button x:Name="OtworzFolder" Style="{StaticResource Link}" Content="Folder programu"/><Button x:Name="OtworzRaport" Style="{StaticResource Link}" Content="Raport sesji"/><Button x:Name="OtworzRepo" Style="{StaticResource Link}" Content="Repozytorium na GitHubie"/><Button x:Name="ZglosProblem" Style="{StaticResource Link}" Content="Zgłoś problem"/></WrapPanel>
            <TextBlock Style="{StaticResource WOpis}" Margin="0,6,0,0" Text="Zgłoś problem otwiera formularz na GitHubie z diagnostyką: wersje, Windows, karta, platforma gry i ostatnie zdarzenia gry – bez nazwy użytkownika, ścieżek i nazw sieci. Sprawdzasz i wysyłasz go sam (potrzebne konto GitHub); diagnostyka trafia też do schowka."/></StackPanel></Border>
          <TextBlock Text="Aktualizacje" Style="{StaticResource Grupa}"/>
          <Border Style="{StaticResource Wiersz}"><StackPanel><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE895;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock x:Name="AktStan" Style="{StaticResource WTytul}"/><TextBlock x:Name="AktOpis" Style="{StaticResource WOpis}" Visibility="Collapsed"/></StackPanel></Grid>
            <WrapPanel Margin="42,12,0,0"><Button x:Name="AktZainstaluj" Style="{StaticResource BtnAkcent}" Content="Zainstaluj" Visibility="Collapsed" Margin="0,0,8,0"/><Button x:Name="AktSprawdz" Style="{StaticResource Btn}" Content="Sprawdź teraz" Margin="0,0,8,0"/><Button x:Name="AktCoNowego" Style="{StaticResource Link}" Content="Co nowego" Visibility="Collapsed"/></WrapPanel></StackPanel></Border>
          <Border Style="{StaticResource Wiersz}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock Style="{StaticResource Ik}" Text="&#xE823;"/>
            <StackPanel Grid.Column="1" VerticalAlignment="Center"><TextBlock Style="{StaticResource WTytul}" Text="Sprawdzaj nowe wersje przy starcie i raz dziennie"/><TextBlock Style="{StaticResource WOpis}" Text="Instalacja tylko po kliknięciu Zainstaluj, nigdy w trakcie gry. Plik sprawdzany sumą SHA-256 z GitHuba."/></StackPanel>
            <CheckBox x:Name="AktAuto" Grid.Column="2" Margin="16,0,0,0"/></Grid></Border>
        </StackPanel>
        <StackPanel x:Name="Str_Szukaj" Visibility="Collapsed">
          <TextBlock Text="Wyniki wyszukiwania" Style="{StaticResource Tytul}"/>
          <StackPanel x:Name="SzukajWyniki" Margin="0,14,0,0"/>
        </StackPanel>
      </Grid>
    </ScrollViewer>
    <Border Grid.Row="2" Grid.ColumnSpan="2" BorderBrush="#15FFFFFF" BorderThickness="0,1,0,0" Margin="0,10,0,0" Padding="22,12,22,14"><Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <TextBlock x:Name="Info" FontFamily="$ft" FontSize="12.5" Foreground="#C5FFFFFF" TextWrapping="Wrap" VerticalAlignment="Center" Margin="0,0,16,0"/>
      <StackPanel Grid.Column="1" Orientation="Horizontal">
        <Button x:Name="Anuluj" Style="{StaticResource Btn}" Content="Zamknij" Margin="0,0,8,0"/>
        <Button x:Name="Zapisz" Style="{StaticResource BtnAkcent}" Content="Zapisz" MinWidth="110"/>
      </StackPanel>
    </Grid></Border>
  </Grid>
</Border>
"@
    $ui = [System.Windows.Markup.XamlReader]::Parse($xaml)
    $ak = if ($script:PanelAkcentSys) { $script:PanelAkcentSys } else { @{ jasny2 = '#60CDFF'; jasny1 = '#4CC2FF' } }
    $zp = $ui.FindName('Zapisz'); $zp.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFrom($ak.jasny2); $zp.BorderBrush = (New-Object System.Windows.Media.BrushConverter).ConvertFrom($ak.jasny1); $zp.Foreground = [System.Windows.Media.Brushes]::Black
    foreach ($n in 'Dodaj', 'TestPow', 'OtworzDiag', 'OtworzLog', 'OtworzLogZ', 'OtworzKopie', 'OtworzFolder', 'OtworzRaport', 'OtworzRepo', 'ZglosProblem', 'AktZainstaluj', 'AktSprawdz', 'AktCoNowego', 'WzZapisz', 'WzPrzywroc', 'SysInstaluj', 'SysUsun', 'SysLog') { $b = $ui.FindName($n); if ($b -and $b.Style -eq $ui.FindResource('Link')) { $b.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFrom($ak.jasny2) } }   # v5: wszystkie linki w kolorze akcentu

    # stan obecny
    $ui.FindName('Autostart').IsChecked = (Test-Path $startupLnk)
    $u = Get-UstawieniaTrybu; $ui.FindName('Wentylatory').IsChecked = [bool]$u.wentylatoryMax
    if (-not (Test-LegionToolkit)) { $ui.FindName('Wentylatory').Visibility = 'Collapsed'; $ui.FindName('WentylatoryOpis').Text = 'Wentylatory sterowane przez system (opcja „na maksimum” wymaga Lenovo Legion Toolkit).' }   # v11
    $script:uiProg = New-Object System.Collections.ArrayList
    foreach ($p in @(Get-ProgramyKonfig)) { [void]$script:uiProg.Add([pscustomobject]@{ nazwa = [string]$p.nazwa; proces = [string]$p.proces; uruchom = [string]$p.uruchom; zamykaj = [bool]$p.zamykaj }) }
    $wz = $null; try { $wz = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'COD_wzorzec.json')) | ConvertFrom-Json } catch {}
    $audioTeraz = if ($wz -and $wz.audio) { [string]$wz.audio.urzadzenie } else { '' }
    $ui.FindName('Mikrofon').IsChecked = [bool]($wz -and $wz.audio -and $wz.audio.domyslnyMikrofonWindows)
    $ap = $ui.FindName('Audio')
    $rb0 = New-Object System.Windows.Controls.RadioButton; $rb0.Content = 'Bez zmian (dźwięk ustawiony w grze)'; $rb0.GroupName = 'au'; $rb0.Tag = ''; [void]$ap.Children.Add($rb0)
    $jest = $false
    foreach ($d in (Get-UrzadzeniaOdtwarzania)) {
        $rb = New-Object System.Windows.Controls.RadioButton; $rb.Content = $d; $rb.GroupName = 'au'; $rb.Tag = $d
        if ($audioTeraz -and -not $jest -and $d -match [regex]::Escape($audioTeraz)) { $rb.IsChecked = $true; $rb.Tag = $audioTeraz; $jest = $true }   # obecny wybór zostaje w tej samej postaci (np. „Arctis”)
        [void]$ap.Children.Add($rb)
    }
    if ($audioTeraz -and -not $jest) { $rbX = New-Object System.Windows.Controls.RadioButton; $rbX.Content = "$audioTeraz (teraz niepodłączone)"; $rbX.GroupName = 'au'; $rbX.Tag = $audioTeraz; $rbX.IsChecked = $true; [void]$ap.Children.Add($rbX) }
    elseif (-not $audioTeraz) { $rb0.IsChecked = $true }

    $script:uiUst = $ui
    $script:odswiezProg = {
        $pp = $script:uiUst.FindName('Programy'); $pp.Children.Clear()
        foreach ($p in $script:uiProg) {   # v22: kafelek jak w Windows 11 – ikona, nazwa i proces, przełącznik, Usuń
            $kr = New-Object System.Windows.Controls.Border; $kr.Style = $script:uiUst.FindResource('Wiersz'); $kr.MinHeight = 56
            $g = New-Object System.Windows.Controls.Grid; $kr.Child = $g
            foreach ($cw in 'Auto', '*', 'Auto', 'Auto') { $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = $cw; [void]$g.ColumnDefinitions.Add($cd) }
            $ik = New-Object System.Windows.Controls.TextBlock; $ik.Style = $script:uiUst.FindResource('Ik'); $ik.Text = [string][char]0xE71D; [void]$g.Children.Add($ik)
            $tp = New-Object System.Windows.Controls.StackPanel; $tp.VerticalAlignment = 'Center'; [System.Windows.Controls.Grid]::SetColumn($tp, 1)
            $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Style = $script:uiUst.FindResource('WTytul'); $t1.Text = [string]$p.nazwa; [void]$tp.Children.Add($t1)
            $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Style = $script:uiUst.FindResource('WOpis'); $t2.Text = [string]$p.proces + '.exe'; [void]$tp.Children.Add($t2)
            $cb = New-Object System.Windows.Controls.CheckBox; $cb.IsChecked = $p.zamykaj; $cb.Tag = $p; $cb.Margin = '16,0,0,0'; $cb.ToolTip = (Tr 'Zamykaj na czas gry'); [System.Windows.Controls.Grid]::SetColumn($cb, 2)
            $cb.add_Click({ param($s, $e) $s.Tag.zamykaj = [bool]$s.IsChecked })
            $usun = New-Object System.Windows.Controls.Button; $usun.Style = $script:uiUst.FindResource('Btn'); $usun.MinWidth = 0; $usun.Content = (Tr 'Usuń'); $usun.Tag = $p; $usun.Margin = '12,0,0,0'; $usun.VerticalAlignment = 'Center'; [System.Windows.Controls.Grid]::SetColumn($usun, 3)
            $usun.add_Click({ param($s, $e) $script:uiProg.Remove($s.Tag); & $script:odswiezProg })
            [void]$g.Children.Add($tp); [void]$g.Children.Add($cb); [void]$g.Children.Add($usun); [void]$pp.Children.Add($kr)
        }
    }
    & $script:odswiezProg
    $ui.FindName('Dodaj').add_Click({
        $ot = $script:uiUst.FindName('Otwarte'); $ot.Children.Clear()
        $lista = @(Get-OknaProgramow | Where-Object { $pr = $_.proces; -not @($script:uiProg | Where-Object { $_.proces -eq $pr }).Count })
        if (-not $lista.Count) { $t = New-Object System.Windows.Controls.TextBlock; $t.Text = (Tr 'Brak innych otwartych programów z oknem.'); $t.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFrom('#9AFFFFFF'); [void]$ot.Children.Add($t) }
        foreach ($x in $lista) {
            $b = New-Object System.Windows.Controls.Button; $b.Style = $script:uiUst.FindResource('Link'); $b.HorizontalAlignment = 'Left'; $b.Margin = '-6,0,0,0'; $b.Tag = $x
            $b.Content = '+ ' + $x.nazwa + '  (' + $x.proces + ')'
            $b.add_Click({ param($s, $e) [void]$script:uiProg.Add([pscustomobject]@{ nazwa = [string]$s.Tag.nazwa; proces = [string]$s.Tag.proces; uruchom = [string]$s.Tag.uruchom; zamykaj = $true }); $script:uiUst.FindName('Otwarte').Visibility = 'Collapsed'; & $script:odswiezProg })
            [void]$ot.Children.Add($b)
        }
        $ot.Visibility = 'Visible'
    })
    $ui.FindName('Info').Text = 'Kopie zmienianych plików trafiają do _kopie_zapasowe. Zmiany trybu gry działają od następnej sesji.'
    Initialize-UstawieniaV5 $ui
    try { Convert-TrDrzewo $ui } catch {}   # v11: język – całe okno (strony, opisy, przyciski)
    return $ui
}
# v5: kroki liczbowe (− wartość +) zamiast suwaków – czytelne w ciemnym motywie; wartość w $script:uiKroki[nazwa].v
function New-Krok($ui, [string]$Nazwa, [double]$Min, [double]$Max, [double]$Krok, [double]$Wart, [string]$Jedn, [switch]$Godzina) {
    $sp = $ui.FindName('Kr_' + $Nazwa); if (-not $sp) { return }
    $st = $ui.FindResource('Krok'); $bc = New-Object System.Windows.Media.BrushConverter
    $minus = New-Object System.Windows.Controls.Button; $minus.Style = $st; $minus.Content = '−'
    $tb = New-Object System.Windows.Controls.TextBlock; $tb.MinWidth = 70; $tb.TextAlignment = 'Center'; $tb.VerticalAlignment = 'Center'; $tb.FontSize = 13; $tb.FontWeight = 'SemiBold'; $tb.Foreground = [System.Windows.Media.Brushes]::White
    $plus = New-Object System.Windows.Controls.Button; $plus.Style = $st; $plus.Content = '+'
    $k = @{ v = [Math]::Max($Min, [Math]::Min($Max, $Wart)); min = $Min; max = $Max; krok = $Krok; u = $Jedn; tb = $tb; g = [bool]$Godzina }
    $script:uiKroki[$Nazwa] = $k
    $pokaz = { param($k) $k.tb.Text = $(if ($k.g) { '{0:00}:00' -f [int]$k.v } else { ([string]$k.v).Replace('.', ',') + ' ' + $k.u }) }
    & $pokaz $k
    $minus.Tag = $Nazwa; $plus.Tag = $Nazwa
    $minus.add_Click({ param($s, $e) $k = $script:uiKroki[[string]$s.Tag]; if ($k.g) { $k.v = ($k.v + 23) % 24 } else { $k.v = [Math]::Max($k.min, $k.v - $k.krok) }; $k.tb.Text = $(if ($k.g) { '{0:00}:00' -f [int]$k.v } else { ([string]$k.v).Replace('.', ',') + ' ' + $k.u }) })
    $plus.add_Click({ param($s, $e) $k = $script:uiKroki[[string]$s.Tag]; if ($k.g) { $k.v = ($k.v + 1) % 24 } else { $k.v = [Math]::Min($k.max, $k.v + $k.krok) }; $k.tb.Text = $(if ($k.g) { '{0:00}:00' -f [int]$k.v } else { ([string]$k.v).Replace('.', ',') + ' ' + $k.u }) })
    [void]$sp.Children.Add($minus); [void]$sp.Children.Add($tb); [void]$sp.Children.Add($plus)
}
$zadanieNazwa = 'COD Godmode - ikona przy zegarze'
function Test-StartZadanie {   # v43.1: bezpośrednio przez Harmonogram (COM) – moduł PowerShell wczytywał się ok. 0,4 s
    $hz = $null
    try { $hz = New-Object -ComObject Schedule.Service; $hz.Connect() } catch { try { return [bool](Get-ScheduledTask -TaskName $zadanieNazwa -ErrorAction SilentlyContinue) } catch { return $false } }
    try { return [bool]($hz.GetFolder('\').GetTask($zadanieNazwa)) } catch { return $false }
}
function Set-StartZadanie([bool]$Wl) {   # v5: start ikony przy zegarze z Harmonogramu zadań (od razu po zalogowaniu) zamiast skrótu w Autostarcie
    if ($Wl) {
        $a = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\conhost.exe" -Argument ('--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $PSScriptRoot 'Zasobnik_COD.ps1') + '" -Autostart') -WorkingDirectory $PSScriptRoot
        $uz = "$env:USERDOMAIN\$env:USERNAME"
        $tr = New-ScheduledTaskTrigger -AtLogOn -User $uz
        $s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew -Priority 6
        $pr = New-ScheduledTaskPrincipal -UserId $uz -LogonType Interactive -RunLevel Limited
        Register-ScheduledTask -TaskName $zadanieNazwa -Action $a -Trigger $tr -Settings $s -Principal $pr -Description 'COD Godmode: ikona przy zegarze od razu po zalogowaniu (Ustawienia COD Godmode → Ogólne)' -Force -ErrorAction Stop | Out-Null
        if (Test-Path $startupLnk) { Remove-Item $startupLnk -Force }   # jeden sposób startu
        LogZ 'Ustawienia: start z Harmonogramu zadań włączony'
    } else {
        if (Test-StartZadanie) { Unregister-ScheduledTask -TaskName $zadanieNazwa -Confirm:$false -ErrorAction Stop; LogZ 'Ustawienia: start z Harmonogramu zadań wyłączony' }
    }
}
function Initialize-UstawieniaV5($ui) {
    $script:uiKroki = @{}
    $u = Get-UstawieniaTrybu
    try { $lg = Get-PanelIkona 64 'ok'; if ($lg) { $ui.FindName('LogoU').Source = $lg; $ui.FindName('LogoInfo').Source = $lg } } catch {}
    $wer = ''; try { $wer = Get-WersjaZainstalowana } catch {}   # v15
    $ui.FindName('Podtytul').Text = $(if ($wer) { "$wer · " } else { '' }) + (Tr 'Ustawienia')   # v23: nagłówek jak w panelu przy zegarze
    $ui.FindName('Wersja').Text = $(if ($wer) { "wersja $wer" } else { 'wersja nieznana' }) + ' · ' + (Get-NazwaKomputera) + ' · Call of Duty'
    $ui.FindName('InfoTekst').Text = "Folder: $(Split-Path $PSScriptRoot -Parent)`nDane: historia sesji, meczów, benchmarków i wersji w 03_Skrypty_i_narzedzia; raport w 07_Call_of_Duty_MW4.`nAutor: Marcin · skrypty: claude-opus-5-5"
    $zad = Test-StartZadanie
    $ui.FindName('Autostart').IsChecked = ((Test-Path $startupLnk) -or $zad)
    $ui.FindName('StartNatychmiast').IsChecked = $zad
    $ui.FindName('PodgladIkony').IsChecked = [bool]$u.podgladIkony
    $tl = [string]$u.panelTlo; $kr = [int]$u.panelKrycie
    foreach ($k in 'gpu', 'cpu', 'siec', 'system') { $cb = $ui.FindName('Pod_' + $k); if ($cb) { $cb.IsChecked = ($u.podgladSekcje[$k] -ne $false) } }   # v7: Dodatki
    if ($tl -eq 'przejrzysty') { $ui.FindName('TloPrzejrzyste').IsChecked = $true } elseif ($tl -eq 'akryl') { $ui.FindName('TloAkryl').IsChecked = $true } else { $ui.FindName('TloDelikatne').IsChecked = $true }
    $ui.FindName('RaportAuto').IsChecked = [bool]$u.raportAuto
    $ui.FindName('OptLegion').IsChecked = [bool]$u.optLegion; $ui.FindName('OptZasilanie').IsChecked = [bool]$u.optZasilanie   # v23: optymalizacja gry
    $ui.FindName('OptTlo').IsChecked = [bool]$u.optTlo; $ui.FindName('OptSkan').IsChecked = [bool]$u.skanDzwiek   # v26
    $ui.FindName('OptTloE').IsChecked = [bool]$u.optTloE   # v27
    if (-not (Test-LegionToolkit)) { $ui.FindName('OptLegion').IsEnabled = $false; $ui.FindName('OptLegionOpis').Text = 'Wymaga Lenovo Legion Toolkit (laptopy Lenovo Legion) – na tym komputerze go nie ma.' }
    try { $ui.FindName('OptStan').Text = Get-OptStanTekst } catch {}
    $ui.FindName('OptSystem').add_Click({ try { foreach ($it in $script:uiUst.FindName('Nav').Items) { if ([string]$it.Tag -eq 'System') { $it.IsSelected = $true } } } catch {} })
    foreach ($k in @($u.powiadomienia.Keys)) { $cb = $ui.FindName('Pow_' + $k); if ($cb) { $cb.IsChecked = [bool]$u.powiadomienia[$k] } }
    $pwC = $ui.FindName('PowWazne'); $pwC.IsChecked = [bool]$u.powWazne; $ui.FindName('PowRodzaje').Visibility = $(if ($u.powWazne) { 'Collapsed' } else { 'Visible' })   # v41: rodzaje tylko, gdy przełącznik wyłączony
    $pwC.add_Click({ param($s, $e) try { $script:uiUst.FindName('PowRodzaje').Visibility = $(if ($s.IsChecked) { 'Collapsed' } else { 'Visible' }) } catch {} })
    $ui.FindName('CiszaNocna').IsChecked = [bool]$u.ciszaNocna
    $ui.FindName('Diagnostyka').IsChecked = [bool]$u.diagnostyka
    New-Krok $ui 'PanelKoniecSek' 6 60 2 ([int]$u.panelKoniecSek) 's'
    New-Krok $ui 'ProgPing' 40 250 10 ([int]$u.progPing) 'ms'
    New-Krok $ui 'ProgTemp' 75 95 1 ([int]$u.progTemp) '°C'
    New-Krok $ui 'CiszaOd' 0 23 1 ([int]$u.ciszaOd) '' -Godzina
    New-Krok $ui 'CiszaDo' 0 23 1 ([int]$u.ciszaDo) '' -Godzina
    New-Krok $ui 'KopieIle' 2 20 1 ([int]$u.kopieIle) ''
    New-Krok $ui 'PanelPrzezr' 0 90 5 ([int]$u.panelPrzezr) '%'   # v7: przezroczystość szyby
    # v35: chroma – suwak z podglądem na obwódce tego okna
    $ui.FindName('ChromaSila').Value = [int]$u.chromaSila; $ui.FindName('ChromaProc').Text = [string][int]$u.chromaSila + '%'; $ui.FindName('ChromaRuch').IsChecked = [bool]$u.chromaRuch
    $script:PanelChroma.sila = [int]$u.chromaSila; $script:PanelChroma.ruch = [bool]$u.chromaRuch; Update-UstChroma $ui
    $ui.FindName('ChromaSila').add_ValueChanged({ param($s, $e) try { $script:PanelChroma.sila = [int]$s.Value; $script:uiUst.FindName('ChromaProc').Text = [string][int]$s.Value + '%'; Update-UstChroma $script:uiUst } catch {} })
    $ui.FindName('ChromaRuch').add_Click({ param($s, $e) try { $script:PanelChroma.ruch = [bool]$s.IsChecked; Update-UstChroma $script:uiUst } catch {} })
    # nawigacja
    $ui.FindName('Nav').add_SelectionChanged({ param($s, $e)
        if (-not $s.SelectedItem) { return }   # v22: wyniki wyszukiwania (bez zaznaczonej strony)
        $wyb = [string]$s.SelectedItem.Tag
        foreach ($n in 'Ogolne', 'Gra', 'Wzorzec', 'System', 'Pow', 'Prog', 'Dzwiek', 'Diag', 'Dodatki', 'Info') { $pg = $script:uiUst.FindName('Str_' + $n); if ($pg) { $pg.Visibility = $(if ($n -eq $wyb) { 'Visible' } else { 'Collapsed' }) } }
        try { $script:uiUst.FindName('Str_Szukaj').Visibility = 'Collapsed'; $script:uiUst.FindName('Tresc').ScrollToTop() } catch {}
    })
    $ui.FindName('Szukaj').add_TextChanged({ try { Update-UstSzukaj $script:uiUst } catch {} })   # v22: wyszukiwarka ustawień
    $otw = { param($p) try { if (Test-Path $p) { Start-Process $p } } catch {} }
    $ui.FindName('OtworzDiag').add_Click({ $p = Join-Path $PSScriptRoot 'diagnostyka_COD.log'; if (-not (Test-Path $p)) { [IO.File]::WriteAllText($p, '', (New-Object System.Text.UTF8Encoding($true))) }; Start-Process notepad.exe -ArgumentList ('"' + $p + '"') })
    $ui.FindName('OtworzLog').add_Click({ Start-Process notepad.exe -ArgumentList ('"' + (Join-Path $PSScriptRoot 'Graj_COD.log') + '"') })
    $ui.FindName('OtworzLogZ').add_Click({ Start-Process notepad.exe -ArgumentList ('"' + (Join-Path $PSScriptRoot 'Zasobnik_COD.log') + '"') })
    $ui.FindName('OtworzKopie').add_Click({ Start-Process explorer.exe -ArgumentList ('"' + (Join-Path $PSScriptRoot '_kopie_zapasowe') + '"') })
    $ui.FindName('OtworzFolder').add_Click({ Start-Process explorer.exe -ArgumentList ('"' + (Split-Path $PSScriptRoot -Parent) + '"') })
    $ui.FindName('OtworzRaport').add_Click({ try { if (Test-Path $raportPath) { Start-Process $raportPath } else { Start-Raport -Otworz } } catch {} })   # od razu, także przy otwartym oknie
    $ui.FindName('OtworzRepo').add_Click({ Start-Process 'https://github.com/kuchar511-commits/cod-godmode' })
    $ui.FindName('ZglosProblem').add_Click({ Open-ZgloszenieProblemu })   # v13
    $ui.FindName('TestPow').add_Click({ Show-Balon 'COD Godmode – test' 'Tak wyglądają powiadomienia COD Godmode – z przyciskami i przypomnieniem.' 'info' '' 'test' })
    Update-UstWzorzec $ui   # v20.2: wzorzec ustawień gry
    try { New-WzorzecLista $ui } catch { LogZ ('Ustawienia gry (lista): ' + $_.Exception.Message) }   # v21: wzorzec jak w grze
    # v21: strona System – pomocnik systemowy
    foreach ($n in 'SysSesja', 'SysWifi', 'SysSiec', 'SysPriorytet', 'SysDefender') { $ui.FindName($n).IsChecked = [bool]$u[$n.Substring(0, 1).ToLower() + $n.Substring(1)] }
    try { $ui.FindName('SysStraznik').Text = (Tr (Get-StraznikTekst)) } catch {}
    Update-UstSystem $ui
    $ui.FindName('SysLog').add_Click({ $p = Join-Path $script:PomocnikKatalog 'pomocnik.log'; if (Test-Path $p) { Start-Process notepad.exe -ArgumentList ('"' + $p + '"') } })
    $ui.FindName('SysInstaluj').add_Click({ if (Start-PomocnikInstalacja) { $script:pomKonfigPoInst = $true }; Update-UstSystem $script:uiUst })   # v23: wspólne z Zapisz
    $ui.FindName('SysUsun').Tag = @{ t = [string]$ui.FindName('SysUsun').Content; czas = $null }
    $ui.FindName('SysUsun').add_Click({ param($s, $e)
        $d = $s.Tag
        if (-not $d.czas -or ((Get-Date) - $d.czas).TotalSeconds -gt 4) { $d.czas = Get-Date; $s.Content = (Tr 'Na pewno? Kliknij jeszcze raz'); return }
        $d.czas = $null; $s.Content = (Tr ([string]$d.t))
        if (Invoke-Pomocnik 'usun' @{}) {
            $script:sysInfo = 'usuwam i cofam zmiany…'; LogZ 'Pomocnik: usuwanie (Ustawienia → System)'
            try { $uu = Get-UstawieniaTrybu; foreach ($k in 'sysSesja', 'sysWifi', 'sysSiec', 'sysPriorytet', 'sysDefender') { $uu[$k] = $false }; Save-UstawieniaTrybu $uu } catch {}
            foreach ($n in 'SysSesja', 'SysWifi', 'SysSiec', 'SysPriorytet', 'SysDefender') { $script:uiUst.FindName($n).IsChecked = $false }
        } else { $script:sysInfo = 'pomocnik nie odpowiada' }
        Update-UstSystem $script:uiUst
    })

    # v34: profil grafiki – zmienia wzorzec i przy zamkniętej grze od razu ustawia grę
    $script:profWynik = $null; $script:profStan = $null
    $ui.FindName('ProfOpoznienie').Tag = 'opoznienie'; $ui.FindName('ProfBalans').Tag = 'balans'
    foreach ($n in 'ProfOpoznienie', 'ProfBalans') {
        $ui.FindName($n).add_Click({ param($s, $e)
            try { $script:profWynik = Invoke-ProfilGrafiki ([string]$s.Tag) } catch { LogZ ('Profil grafiki: ' + $_.Exception.Message) }
            $script:profStan = $null; Update-UstProfil $script:uiUst
        })
    }
    Update-UstProfil $ui
    foreach ($n in 'WzZapisz', 'WzPrzywroc') {
        $ui.FindName($n).Tag = @{ t = [string]$ui.FindName($n).Content; czas = $null }
        $ui.FindName($n).add_Click({ param($s, $e)
            $d = $s.Tag
            if (-not $d.czas -or ((Get-Date) - $d.czas).TotalSeconds -gt 4) {   # pierwsze kliknięcie pyta (4 s na potwierdzenie)
                $d.czas = Get-Date; $s.Content = (Tr 'Na pewno? Kliknij jeszcze raz')
                $tq = New-Object System.Windows.Threading.DispatcherTimer; $tq.Interval = [TimeSpan]::FromSeconds(4); $tq.Tag = $s
                $tq.add_Tick({ param($t0, $e0) $t0.Stop(); try { $b0 = $t0.Tag; if ($b0.Tag.czas -and ((Get-Date) - $b0.Tag.czas).TotalSeconds -ge 3.9) { $b0.Tag.czas = $null; $b0.Content = (Tr ([string]$b0.Tag.t)) } } catch {} }); $tq.Start()
                return
            }
            $d.czas = $null; $s.Content = (Tr ([string]$d.t))
            $wyn = $(if ($s.Name -eq 'WzZapisz') { Invoke-NaprawWzorzec -Zapisz } else { Invoke-NaprawWzorzec })
            if ($wyn -eq 'gra działa' -or $wyn -eq 'Błąd') { $script:wzWynik = $(if ($wyn -eq 'Błąd') { 'Nie udało się uruchomić Kontroli ustawień' } else { 'Gra działa – zapis i przywracanie po zamknięciu gry' }) }
            elseif ($s.Name -eq 'WzPrzywroc') { $script:wzWynik = 'Przywracam ustawienia gry z wzorca – lista zmian w dzienniku ikony' }
            Update-UstWzorzec $script:uiUst
        })
    }
    # v9: aktualizacje (O programie)
    $ui.FindName('AktAuto').IsChecked = ($u.aktualizacjeAuto -ne $false)
    $jz = [string]$u.jezyk; if ($jz -eq 'pl') { $ui.FindName('JezykPl').IsChecked = $true } elseif ($jz -eq 'en') { $ui.FindName('JezykEn').IsChecked = $true } else { $ui.FindName('JezykAuto').IsChecked = $true }   # v11
    $pl = [string]$u.platforma; $ui.FindName($(switch ($pl) { 'steam' { 'PlatSteam' } 'battlenet' { 'PlatBnet' } 'xbox' { 'PlatXbox' } default { 'PlatAuto' } })).IsChecked = $true   # v12
    try { $ui.FindName('PlatOpis').Text = Get-OpisPlatformy } catch {}
    $ui.FindName($(switch ([string]$u.trybGry) { 'dmz' { 'TrybDmz' } 'wz' { 'TrybWz' } 'mp' { 'TrybMp' } default { 'TrybRozne' } })).IsChecked = $true   # v39
    Update-UstAkt $ui
    $ui.FindName('AktCoNowego').add_Click({ try { if ($script:akt.info -and $script:akt.info.url) { Start-Process ([string]$script:akt.info.url) } } catch {} })
    $ui.FindName('AktZainstaluj').add_Click({ param($s, $e) [void](Save-UstawieniaZOkna $script:uiUst); $script:akcjaPoUst = 'aktualizuj'; [System.Windows.Window]::GetWindow($s).Close() })
    $ui.FindName('AktSprawdz').add_Click({
        $script:akt.reczne = $true; $script:akt.cicho = $true
        if (Start-AktZadanie 'sprawdz') {
            Update-UstAkt $script:uiUst
            $script:tAktUi = New-Object System.Windows.Threading.DispatcherTimer; $script:tAktUi.Interval = [TimeSpan]::FromMilliseconds(400)
            $script:tAktUi.add_Tick({ if ($script:akt.bg -and -not $script:akt.bg.h.IsCompleted) { return }; $script:tAktUi.Stop(); [void](Receive-AktZadanie); if ($script:uiUst) { Update-UstAkt $script:uiUst } })
            $script:tAktUi.Start()
        } else { $script:akt.reczne = $false; $script:akt.cicho = $false; Update-UstAkt $script:uiUst }
    })
}
function Save-UstawieniaZOkna($ui) {
    $zm = @()
    # v5: start z Windows – skrót w Autostarcie albo zadanie w Harmonogramie (od razu po zalogowaniu)
    try {
        $a = [bool]$ui.FindName('Autostart').IsChecked; $n = $a -and [bool]$ui.FindName('StartNatychmiast').IsChecked
        $byloA = ((Test-Path $startupLnk) -or (Test-StartZadanie)); $byloN = Test-StartZadanie
        if ($a -ne $byloA -or $n -ne $byloN) {
            if (-not $a) { Set-StartZadanie $false; if (Test-Path $startupLnk) { Set-Autostart $false } }
            elseif ($n) { try { Set-StartZadanie $true } catch { LogZ ('Ustawienia (Harmonogram zadań): ' + $_.Exception.Message); if (-not (Test-Path $startupLnk)) { Set-Autostart $true }; $script:uiBlad = 'Harmonogram zadań odmówił – zostaje skrót w Autostarcie.' } }
            else { Set-StartZadanie $false; if (-not (Test-Path $startupLnk)) { Set-Autostart $true } }
            $zm += 'start z Windows'
        }
    } catch { LogZ ('Ustawienia (autostart): ' + $_.Exception.Message) }
    try {
        $u = Get-UstawieniaTrybu; $przed = ($u | ConvertTo-Json -Depth 4 -Compress)
        $w = [bool]$ui.FindName('Wentylatory').IsChecked; if ($w -ne [bool]$u.wentylatoryMax) { $u.wentylatoryMax = $w; $zm += 'wentylatory' }
        $u.podgladIkony = [bool]$ui.FindName('PodgladIkony').IsChecked
        if ($ui.FindName('TloPrzejrzyste').IsChecked) { $u.panelTlo = 'przejrzysty' } elseif ($ui.FindName('TloAkryl').IsChecked) { $u.panelTlo = 'akryl' } else { $u.panelTlo = 'szklo' }   # v7: przezroczystość w %, nie „mocniej / delikatnie”
        $u.chromaSila = [int]$ui.FindName('ChromaSila').Value; $u.chromaRuch = [bool]$ui.FindName('ChromaRuch').IsChecked   # v35
        $psk = [ordered]@{}; foreach ($k in 'gpu', 'cpu', 'siec', 'system') { $cb = $ui.FindName('Pod_' + $k); $psk[$k] = [bool]($cb -and $cb.IsChecked) }; $u.podgladSekcje = $psk
        $u.raportAuto = [bool]$ui.FindName('RaportAuto').IsChecked
        $oL = [bool]$ui.FindName('OptLegion').IsChecked; $oZ = [bool]$ui.FindName('OptZasilanie').IsChecked   # v23: optymalizacja gry
        if ($oL -ne [bool]$u.optLegion -or $oZ -ne [bool]$u.optZasilanie) { $u.optLegion = $oL; $u.optZasilanie = $oZ; $zm += 'optymalizacja gry' }
        $optTl = [bool]$ui.FindName('OptTlo').IsChecked; $optSk = [bool]$ui.FindName('OptSkan').IsChecked   # v26
        $optTlEc = [bool]$ui.FindName('OptTloE').IsChecked   # v27
        if ($optTl -ne [bool]$u.optTlo -or $optSk -ne [bool]$u.skanDzwiek -or $optTlEc -ne [bool]$u.optTloE) { $u.optTlo = $optTl; $u.skanDzwiek = $optSk; $u.optTloE = $optTlEc; $zm += 'programy w tle' }
        foreach ($k in @($u.powiadomienia.Keys)) { $cb = $ui.FindName('Pow_' + $k); if ($cb) { $u.powiadomienia[$k] = [bool]$cb.IsChecked } }
        $u.powWazne = [bool]$ui.FindName('PowWazne').IsChecked   # v41
        $u.ciszaNocna = [bool]$ui.FindName('CiszaNocna').IsChecked; $u.diagnostyka = [bool]$ui.FindName('Diagnostyka').IsChecked
        $u.aktualizacjeAuto = [bool]$ui.FindName('AktAuto').IsChecked; $script:aktAuto = [bool]$u.aktualizacjeAuto   # v9
        $u.jezyk = $(if ($ui.FindName('JezykPl').IsChecked) { 'pl' } elseif ($ui.FindName('JezykEn').IsChecked) { 'en' } else { 'auto' })   # v11
        $plN = $(if ($ui.FindName('PlatSteam').IsChecked) { 'steam' } elseif ($ui.FindName('PlatBnet').IsChecked) { 'battlenet' } elseif ($ui.FindName('PlatXbox').IsChecked) { 'xbox' } else { 'auto' })   # v12
        $u.trybGry = $(if ($ui.FindName('TrybDmz').IsChecked) { 'dmz' } elseif ($ui.FindName('TrybWz').IsChecked) { 'wz' } elseif ($ui.FindName('TrybMp').IsChecked) { 'mp' } else { '' })   # v39
        if ($plN -ne [string]$u.platforma) { $u.platforma = $plN; $script:platZm = $true }
        $sysPrzed = @{ siec = [bool]$u.sysSiec; priorytet = [bool]$u.sysPriorytet; defender = [bool]$u.sysDefender }   # v21: strona System
        foreach ($n in 'SysSesja', 'SysWifi', 'SysSiec', 'SysPriorytet', 'SysDefender') { $cb = $ui.FindName($n); if ($cb) { $u[$n.Substring(0, 1).ToLower() + $n.Substring(1)] = [bool]$cb.IsChecked } }   # v23: zawsze do zaznaczenia
        $sysPo = @{ siec = [bool]$u.sysSiec; priorytet = [bool]$u.sysPriorytet; defender = [bool]$u.sysDefender }
        $sysWl = [bool]($u.sysSesja -or $u.sysWifi -or $u.sysSiec -or $u.sysPriorytet -or $u.sysDefender)
        if (-not (Get-PomocnikStan)) {   # v23: pomocnik niewłączony – po Zapisz jedna zgoda administratora, potem ustawienia na stałe same
            if ($sysWl -and -not $script:pomKonfigPoInst) {
                if (Start-PomocnikInstalacja) { $script:pomKonfigPoInst = $true; $zm += 'pomocnik systemowy (zgoda administratora)' }
                else { $script:uiBlad = 'Funkcje systemowe zapisane, ale bez zgody administratora nie zadziałają – System → Włącz pomocnika.' }
            }
        } elseif (($sysPo.siec -ne $sysPrzed.siec) -or ($sysPo.priorytet -ne $sysPrzed.priorytet) -or ($sysPo.defender -ne $sysPrzed.defender)) { if (Invoke-Pomocnik 'konfiguruj' $sysPo) { $zm += 'funkcje systemowe'; LogZ ('Pomocnik: konfiguracja – karta sieciowa ' + $sysPo.siec + ', priorytet gry ' + $sysPo.priorytet + ', Defender ' + $sysPo.defender) } }
        foreach ($k in 'PanelKoniecSek', 'ProgPing', 'ProgTemp', 'CiszaOd', 'CiszaDo', 'KopieIle', 'PanelPrzezr') { if ($script:uiKroki[$k]) { $u[$k.Substring(0, 1).ToLower() + $k.Substring(1)] = [int]$script:uiKroki[$k].v } }
        if (($u | ConvertTo-Json -Depth 4 -Compress) -ne $przed) {
            if (Test-Path $ustawieniaPath) { Copy-KopiaUstawien $ustawieniaPath }
            Save-UstawieniaTrybu $u; if (-not ($zm -contains 'wentylatory')) { $zm += 'ogólne' }
            # od razu w programie przy zegarze: podgląd i tło paneli
            $script:CodPodgladWl = [bool]$u.podgladIkony; if ($script:CodPodgladWl) { try { $tray.Text = '' } catch {} } else { try { Update-Ikona } catch {} }
            $script:PanelChroma.sila = [int]$u.chromaSila; $script:PanelChroma.ruch = [bool]$u.chromaRuch   # v35
            $script:PanelTlo.tryb = [string]$u.panelTlo; try { $script:PanelTlo.alfa = Get-PanelAlfaZPrzezr $u.panelPrzezr } catch {}   # v7
            try { foreach ($k in @($u.podgladSekcje.Keys)) { $script:PodgladSekcje[$k] = [bool]$u.podgladSekcje[$k] } } catch {}
            try { Reset-JezykApp; Convert-TrMenu $menu.Items; Update-MenuAkt; Update-Ikona } catch {}   # v11: język od razu (menu, dymek; panele przy następnym otwarciu)
            if ($script:platZm) { $script:platZm = $false; try { Reset-CodPlatforma; $script:codExe = Get-CodExe; LogZ ('Platforma gry: ' + $plN + ' → ' + (Get-NazwaPlatformy)); $script:naprawSpr = (Get-Date).AddSeconds(2) } catch {} }   # v12: nowe sprawdzenie gotowości
        }
    } catch { LogZ ('Ustawienia (tryb gry): ' + $_.Exception.Message) }
    try {
        $stare = @(Get-ProgramyKonfig | ForEach-Object { "$($_.proces)|$([bool]$_.zamykaj)" }) -join ';'
        $nowe = @($script:uiProg | ForEach-Object { "$($_.proces)|$([bool]$_.zamykaj)" }) -join ';'
        if ($stare -ne $nowe) {
            Copy-KopiaUstawien $programyPath
            $o = [ordered]@{ opis = 'Programy zamykane na czas gry i przywracane po grze. Zmieniaj w Ustawieniach COD Godmode (ikona przy zegarze). Nie dodawaj tu SteelSeries (słuchawki), Steam ani Claude.'
                             programy = @($script:uiProg | ForEach-Object { [ordered]@{ nazwa = $_.nazwa; proces = $_.proces; uruchom = $_.uruchom; zamykaj = [bool]$_.zamykaj } }) }
            [IO.File]::WriteAllText($programyPath, ($o | ConvertTo-Json -Depth 4), (New-Object System.Text.UTF8Encoding($true))); $zm += 'programy'
        }
    } catch { LogZ ('Ustawienia (programy): ' + $_.Exception.Message) }
    try {
        $wp = Join-Path $PSScriptRoot 'COD_wzorzec.json'
        if (Test-Path $wp) {
            $raw = [IO.File]::ReadAllBytes($wp); $bom = ($raw.Length -ge 3 -and $raw[0] -eq 0xEF -and $raw[1] -eq 0xBB -and $raw[2] -eq 0xBF)
            $wz = [IO.File]::ReadAllText($wp) | ConvertFrom-Json
            $sel = @($ui.FindName('Audio').Children | Where-Object { $_.IsChecked }) | Select-Object -First 1
            $nowyA = if ($sel) { [string]$sel.Tag } else { '' }; $mik = [bool]$ui.FindName('Mikrofon').IsChecked
            $staryA = if ($wz.audio) { [string]$wz.audio.urzadzenie } else { '' }; $staryM = [bool]($wz.audio -and $wz.audio.domyslnyMikrofonWindows)
            if ($nowyA -ne $staryA -or ($nowyA -and $mik -ne $staryM)) {
                Copy-KopiaUstawien $wp
                if ($nowyA) {
                    $aud = [pscustomobject]@{ urzadzenie = $nowyA; domyslnyMikrofonWindows = $mik }
                    if ($wz.PSObject.Properties['audio']) { $wz.audio = $aud } else { $wz | Add-Member -NotePropertyName audio -NotePropertyValue $aud }
                } elseif ($wz.PSObject.Properties['audio']) { $wz.PSObject.Properties.Remove('audio') }
                [IO.File]::WriteAllText($wp, ($wz | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($bom))); $zm += 'dźwięk'
            }
        }
    } catch { LogZ ('Ustawienia (dźwięk): ' + $_.Exception.Message) }
    try { $nw = Save-WzorzecZListy; if ($nw) { $zm += ('wzorzec ustawień gry (' + $nw + ')') } } catch { LogZ ('Ustawienia (wzorzec gry): ' + $_.Exception.Message) }   # v21
    LogZ ('Ustawienia: zapisane' + $(if ($zm.Count) { ' – ' + ($zm -join ', ') } else { ' (bez zmian)' }))
    return $zm
}
# v22 (1.22.1): wyszukiwarka ustawień (jak w Ustawieniach Windows 11) – tytuły kafelków, nagłówki grup, opcje wyboru
$script:UstStrony = [ordered]@{ Ogolne = 'Ogólne'; Gra = 'Tryb gry'; Wzorzec = 'Ustawienia gry'; System = 'System'; Pow = 'Powiadomienia'; Prog = 'Programy w tle'; Dzwiek = 'Dźwięk'; Diag = 'Diagnostyka i kopie'; Dodatki = 'Dodatki'; Info = 'O programie' }
function Find-UstTeksty($O, $Lista, [string]$Strona) {
    foreach ($c in [System.Windows.LogicalTreeHelper]::GetChildren($O)) {
        if ($c -is [System.Windows.Controls.TextBlock]) {
            if ($c.Text -and ($c.Style -eq $script:uiUst.TryFindResource('WTytul') -or $c.Style -eq $script:uiUst.TryFindResource('Grupa') -or $c.Style -eq $script:uiUst.TryFindResource('Etyk'))) { [void]$Lista.Add(@{ t = [string]$c.Text; el = $c; s = $Strona }) }
        } elseif (($c -is [System.Windows.Controls.RadioButton]) -and ($c.Content -is [string]) -and $c.Visibility -eq 'Visible') { [void]$Lista.Add(@{ t = [string]$c.Content; el = $c; s = $Strona }) }
        if ($c -is [System.Windows.DependencyObject]) { Find-UstTeksty $c $Lista $Strona }
    }
}
function Update-UstSzukaj($ui) {
    if (-not $ui) { return }
    $q = ([string]$ui.FindName('Szukaj').Text).Trim()
    $ui.FindName('SzukajPodp').Visibility = $(if ($q) { 'Collapsed' } else { 'Visible' })
    $str = $ui.FindName('Str_Szukaj'); $nav = $ui.FindName('Nav')
    if ($q.Length -lt 2) {
        if ($str.Visibility -eq 'Visible') { $str.Visibility = 'Collapsed'; $i = $(if ($script:uiNavOst -ge 0) { $script:uiNavOst } else { 0 }); $nav.SelectedIndex = -1; $nav.SelectedIndex = $i }
        return
    }
    if ($nav.SelectedIndex -ge 0) { $script:uiNavOst = $nav.SelectedIndex }
    $l = New-Object System.Collections.ArrayList
    foreach ($k in $script:UstStrony.Keys) { $pg = $ui.FindName('Str_' + $k); if ($pg) { Find-UstTeksty $pg $l $k } }
    $tr = @($l | Where-Object { $_.t.IndexOf($q, [StringComparison]::CurrentCultureIgnoreCase) -ge 0 } | Select-Object -First 40)
    $wy = $ui.FindName('SzukajWyniki'); $wy.Children.Clear()
    $bc = New-Object System.Windows.Media.BrushConverter
    foreach ($x in $tr) {
        $b = New-Object System.Windows.Controls.Button; $b.Style = $ui.FindResource('Btn'); $b.HorizontalContentAlignment = 'Stretch'; $b.Padding = '16,10'; $b.Margin = '0,0,0,4'; $b.Background = $bc.ConvertFrom('#10FFFFFF'); $b.Tag = $x
        $sp = New-Object System.Windows.Controls.StackPanel
        $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Text = $x.t; $t1.FontSize = 14; $t1.TextWrapping = 'Wrap'; $t1.Foreground = [System.Windows.Media.Brushes]::White
        $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Text = (Tr ([string]$script:UstStrony[$x.s])); $t2.FontSize = 12; $t2.Foreground = $bc.ConvertFrom('#A8FFFFFF'); $t2.Margin = '0,2,0,0'
        [void]$sp.Children.Add($t1); [void]$sp.Children.Add($t2); $b.Content = $sp
        $b.add_Click({ param($s, $e)
            $x = $s.Tag; $n = $script:uiUst.FindName('Nav')
            foreach ($it in $n.Items) { if ([string]$it.Tag -eq [string]$x.s) { $n.SelectedItem = $it } }
            $el = $x.el; [void]$script:uiUst.Dispatcher.BeginInvoke([Action]{ try { $el.BringIntoView() } catch {} }, [System.Windows.Threading.DispatcherPriority]::Loaded)
        })
        [void]$wy.Children.Add($b)
    }
    if (-not $tr.Count) { $t = New-Object System.Windows.Controls.TextBlock; $t.Text = (Tr 'Brak wyników – spróbuj innego słowa'); $t.FontSize = 13; $t.Foreground = $bc.ConvertFrom('#A8FFFFFF'); [void]$wy.Children.Add($t) }
    foreach ($k in $script:UstStrony.Keys) { $pg = $ui.FindName('Str_' + $k); if ($pg) { $pg.Visibility = 'Collapsed' } }
    $str.Visibility = 'Visible'; $nav.SelectedIndex = -1; try { $ui.FindName('Tresc').ScrollToTop() } catch {}
}
$script:uiNavOst = 0
# v21 (1.22.0): wzorzec jak menu grafiki w grze (Ustawienia → Ustawienia gry) – listy wartości z plików gry, zapis z kopią poprzedniego
$script:uiWz = $null; $script:wzListaOdswiez = $false
function New-WzorzecLista($ui) {
    $sp = $ui.FindName('WzLista'); if (-not $sp) { return }
    $sp.Children.Clear(); $script:uiWz = New-Object System.Collections.ArrayList
    if (-not $script:statOk) { return }
    $bc = New-Object System.Windows.Media.BrushConverter
    $wz = $null; try { $wz = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'COD_wzorzec.json')) | ConvertFrom-Json } catch {}
    if (-not $wz) { $tb = New-Object System.Windows.Controls.TextBlock; $tb.Text = (Tr 'Brak wzorca – Graj nie pilnuje ustawień gry'); $tb.Style = $ui.TryFindResource('Etyk'); [void]$sp.Children.Add($tb); return }
    $op = @{}; try { $op = Get-OpisyKluczyGry } catch {}
    $sty = $ui.TryFindResource('Lista')
    foreach ($kat in $script:WzorzecKategorie) {
        $wiersze = @()
        foreach ($e in $kat.k) {
            $s = $(if ($e.s) { [string]$e.s } else { 'ustawienia' })
            $sek = $wz.$s; if (-not $sek -or -not $sek.PSObject.Properties[$e.k]) { continue }
            $wiersze += @{ e = $e; s = $s; v = [string]$sek.($e.k) }
        }
        if (-not $wiersze.Count) { continue }
        $h = New-Object System.Windows.Controls.TextBlock; $h.Text = (Tr ([string]$kat.n)); $h.Style = $ui.TryFindResource('Grupa'); [void]$sp.Children.Add($h)   # v22: grupa jak w Windows 11
        foreach ($w in $wiersze) {
            $o = $op[$w.s + '|' + $w.e.k]
            $karta = New-Object System.Windows.Controls.Border; $karta.Style = $ui.TryFindResource('Wiersz'); $karta.MinHeight = 56
            $g = New-Object System.Windows.Controls.Grid; $karta.Child = $g
            foreach ($cw in '*', 'Auto') { $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = $cw; [void]$g.ColumnDefinitions.Add($cd) }
            $lp = New-Object System.Windows.Controls.StackPanel; $lp.VerticalAlignment = 'Center'; $lp.Margin = '0,0,12,0'
            $l = New-Object System.Windows.Controls.TextBlock; $l.Text = (Tr ([string]$w.e.n)); $l.Style = $ui.TryFindResource('WTytul'); $l.ToolTip = [string]$w.e.k
            [void]$lp.Children.Add($l)
            if ($o -and [string]$o.v -ne $w.v) {   # inna wartość w grze teraz
                $d = New-Object System.Windows.Controls.TextBlock; $d.Text = (Tr 'w grze teraz') + ': ' + (Tr (Format-WartoscGry ([string]$o.v))); $d.FontSize = 11.5; $d.FontFamily = $l.FontFamily; $d.Foreground = $bc.ConvertFrom('#FFFCE100'); [void]$lp.Children.Add($d)
            }
            [void]$g.Children.Add($lp)
            $cb = New-Object System.Windows.Controls.ComboBox; if ($sty) { $cb.Style = $sty }; $cb.VerticalAlignment = 'Center'
            foreach ($x in (Get-OpcjeKluczaWzorca $w.e $o $w.v)) { $it = New-Object System.Windows.Controls.ComboBoxItem; $it.Content = (Tr (Format-WartoscGry $x)); $it.Tag = [string]$x; [void]$cb.Items.Add($it); if ([string]$x -eq $w.v) { $cb.SelectedItem = $it } }
            [System.Windows.Controls.Grid]::SetColumn($cb, 1); [void]$g.Children.Add($cb)
            [void]$sp.Children.Add($karta)
            [void]$script:uiWz.Add(@{ s = $w.s; k = [string]$w.e.k; cb = $cb; v = $w.v })
        }
    }
}
function Save-WzorzecZListy {   # zmiany z listy → wzorzec (kopia poprzedniego w _kopie_zapasowe); zwraca liczbę zmian
    if (-not $script:uiWz -or -not $script:uiWz.Count) { return 0 }
    $zm = @(); foreach ($x in $script:uiWz) { $sel = $x.cb.SelectedItem; if (-not $sel) { continue }; $nv = [string]$sel.Tag; if ($nv -ne $x.v) { $zm += @{ s = $x.s; k = $x.k; a = $x.v; b = $nv } } }
    if (-not $zm.Count) { return 0 }
    $wzP = Join-Path $PSScriptRoot 'COD_wzorzec.json'
    try { $kd = Join-Path $PSScriptRoot '_kopie_zapasowe'; New-Item -ItemType Directory -Force -Path $kd | Out-Null; Copy-Item $wzP (Join-Path $kd ('COD_wzorzec.json.backup_' + (Get-Date).ToString('yyyyMMdd_HHmmss') + '_edycja')) -Force } catch {}
    $wz = [IO.File]::ReadAllText($wzP) | ConvertFrom-Json
    foreach ($z in $zm) { $wz.($z.s).($z.k) = [string]$z.b; LogZ ('Wzorzec (edycja w Ustawieniach): ' + $z.k + '  ' + $z.a + ' -> ' + $z.b) }
    [IO.File]::WriteAllText($wzP, ($wz | ConvertTo-Json -Depth 4), (New-Object System.Text.UTF8Encoding($false)))
    try { Test-TestABPoZapisie } catch {}
    return $zm.Count
}
# v21: po sesji, gdy ustawienia gry różnią się od wzorca – pytanie: zapisać jako wzorzec czy przywrócić
$script:pytajWzorzec = $null
function Get-ZmianyUstawienLista {
    $kon = $(if ($script:got) { $script:got.kontrola } else { $null }); $l = @()
    foreach ($r in @(if ($kon) { $kon.roznice })) {
        if ([string]$r -match '^Roznica \((ustawienia|profil|profilWZ)\): (\S+)\s+(.*?) \(wzorzec: (.*)\)$') {
            $l += @{ k = $matches[2]; t = (Get-NazwaKluczaWzorca $matches[2]) + ': ' + (Format-WartoscGry $matches[4].Trim()) + ' → ' + (Format-WartoscGry $matches[3].Trim()) }
        }
    }
    return $l
}
function Get-PanelZmianyModel {
    $z = @(Get-ZmianyUstawienLista)
    $m = @{ tytul = 'Zmienione ustawienia gry'; podtytul = 'w grze inaczej niż we wzorcu'; stan = 'info'; stanTekst = 'Po grze'; hero = "$($z.Count) " + (Get-Odmiana $z.Count 'zmiana' 'zmiany' 'zmian')
            heroOpis = 'wzorzec → teraz w grze'; heroOpisStan = 'info'; prawo1 = ''; prawo2 = ''; kafle = @(); mecze = $null; stopka = ''; uwagi = @() }
    if (-not $z.Count) { $m.hero = 'Zgodne'; $m.heroOpis = 'gra ma ustawienia z wzorca'; $m.stan = 'ok'; $m.heroOpisStan = 'ok' }
    $m.uwagi = @($z | Select-Object -First 9 | ForEach-Object { @{ t = $_.t; st = 'info' } })
    if ($z.Count -gt 9) { $m.uwagi += @{ t = 'i ' + ($z.Count - 9) + ' innych'; st = 'off' } }
    $m.rada = 'Zapisz – te ustawienia zostają jako nowy wzorzec, Graj przestanie je cofać. Przywróć – gra wraca do wzorca (przy następnym Graj i tak by wróciła).'; $m.radaStan = 'info'
    return $m
}
function Show-ZmianyUstawien {
    if (-not $script:panelOk -or -not $script:statOk) { return }
    $z = @(Get-ZmianyUstawienLista); if (-not $z.Count) { return }
    LogZ ('Po sesji: zmienione ustawienia gry (' + $z.Count + ') – pytam: zapisać jako wzorzec czy przywrócić')
    $me = [System.Diagnostics.Process]::GetCurrentProcess(); try { $me.PriorityClass = 'Normal' } catch {}
    try { Show-CodPanel -Model (Get-PanelZmianyModel) -Seconds 90 -Przyciski @(@{ t = 'Zapisz'; potw = 'Na pewno?'; opis = 'Obecne ustawienia gry stają się wzorcem – poprzedni trafia do kopii zapasowych'; a = { [void](Invoke-NaprawWzorzec -Zapisz) } }, @{ t = 'Przywróć'; opis = 'Gra wraca do ustawień z wzorca (tylko przy zamkniętej grze)'; a = { [void](Invoke-NaprawWzorzec) } }, @{ t = 'Później'; a = { LogZ 'Po sesji: decyzja o ustawieniach gry odłożona (Graj przywróci wzorzec przy starcie)' } }) }
    catch { LogZ ('Panel zmian ustawień: ' + $_.Exception.Message) }
    try { $me.PriorityClass = 'BelowNormal' } catch {}
    Clear-Pamiec
}
function Get-InfoGotowosci {   # v21: informacje bez wpływu na stan ikony (np. zmienione ustawienia jakości – shadery)
    $g = $script:got; $l = @()
    if ($g -and $g.kps -and $g.kps.aktualizacja) { foreach ($cz in @(([string]$g.kps.aktualizacja) -split '; (?=zmienione ustawienia grafiki)')) { if ($cz -like 'zmienione ustawienia grafiki*') { $l += ($cz.Substring(0, 1).ToUpper() + $cz.Substring(1)) } } }
    return $l
}
function Test-UwagiPrzejsciowe {   # v21: uwagi, które same mijają – sprawdzenie co 2 min zamiast co 20
    return [bool]@(Get-UwagiGotowosci | Where-Object { $_ -match 'Windows Update instaluje|Steam pobiera|czeka na aktualizację w Steam|utrata pakietów|wahania pingu' }).Count
}
# v21: pomocnik systemowy w Ustawieniach (strona System) i odpowiedzi pomocnika
$script:sysInfo = $null; $script:pomSpr = $false
function Update-UstSystem($ui) {
    if (-not $ui -or -not $script:statOk) { return }
    try {
        $ps = Get-PomocnikStan; $wzr = Get-PomocnikWersjaZrodla
        if ($ps -and $script:sysInfo -like 'czekam*') { $script:sysInfo = $null; LogZ ('Pomocnik: włączony (wersja ' + $ps.wersja + ')') }
        Test-PomocnikPoInstalacji   # v23
        $tx = $(if (-not $ps) { 'Pomocnik nie jest włączony – zaznacz funkcje poniżej i kliknij Zapisz (Windows poprosi raz o zgodę administratora)' }
                elseif ([int]$ps.wersja -lt $wzr) { 'Pomocnik włączony – jest nowsza wersja: kliknij Zaktualizuj pomocnika' }
                else { 'Pomocnik włączony · bez okien zgody przy grze' + $(if ($ps.sesja -and $ps.sesja.aktywna) { ' · teraz aktywne zmiany na czas gry' } else { '' }) })
        $ui.FindName('SysStan').Text = (Tr $tx) + $(if ($script:sysInfo) { ' · ' + (Tr $script:sysInfo) } else { '' })
        $b = $ui.FindName('SysInstaluj'); $b.Content = (Tr $(if (-not $ps) { 'Włącz pomocnika (zgoda administratora)' } else { 'Zaktualizuj pomocnika (zgoda administratora)' }))
        $b.Visibility = $(if (-not $ps -or [int]$ps.wersja -lt $wzr) { 'Visible' } else { 'Collapsed' })
        $ui.FindName('SysUsun').Visibility = $(if ($ps) { 'Visible' } else { 'Collapsed' }); $ui.FindName('SysLog').Visibility = $(if ($ps) { 'Visible' } else { 'Collapsed' })
        foreach ($n in 'SysSesja', 'SysWifi', 'SysSiec', 'SysPriorytet', 'SysDefender') { $ui.FindName($n).IsEnabled = $true }   # v23: zawsze do zaznaczenia (wcześniej wyszarzone bez pomocnika)
    } catch {}
}
function Get-StraznikTekst {   # ostatnia sesja – przeszkody w tle
    try {
        $h = @(Read-HistoriaSesji | Where-Object { (ConvertTo-Liczba $_.minuty) -ge 10 }) | Select-Object -Last 1
        if (-not $h -or -not $h.PSObject.Properties['tlo_skoki']) { return 'Dane pojawią się po najbliższej sesji.' }
        $d = [string]$h.data; try { $d = ([datetime]::ParseExact([string]$h.data, 'yyyy-MM-dd', $null)).ToString('dd.MM') } catch {}
        if (-not [string]$h.tlo_skoki) { return ('Ostatnia sesja (' + $d + ' ' + $h.start + '): bez skoków w tle.') }
        return ('Ostatnia sesja (' + $d + ' ' + $h.start + '): ' + [string]$h.tlo_skoki)
    } catch { return '' }
}
function Start-PomocnikInstalacja {   # v23: włączenie / aktualizacja pomocnika – jedno okno zgody administratora (przycisk albo Zapisz)
    $src = Join-Path $PSScriptRoot 'Pomocnik_COD.ps1'
    if (-not (Test-Path $src)) { $script:sysInfo = 'brak pliku Pomocnik_COD.ps1 – zainstaluj COD Godmode ponownie'; return $false }
    try {
        $kto = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $src + '"'), '-Instaluj', '-Uzytkownik', ('"' + $kto + '"'), '-Wymiana', ('"' + $script:PomocnikWymiana + '"'))
        $script:sysInfo = 'czekam na zgodę administratora…'; $script:pomInstStart = Get-Date; LogZ 'Pomocnik: instalacja – okno zgody administratora'
        return $true
    } catch { $script:sysInfo = 'zgoda administratora nie została udzielona'; LogZ ('Pomocnik: instalacja anulowana – ' + $_.Exception.Message); return $false }
}
function Test-PomocnikPoInstalacji {   # v23: zaraz po włączeniu pomocnika – ustawienia „na stałe” zaznaczone w Ustawieniach (bez drugiego Zapisz)
    if (-not $script:pomKonfigPoInst) { return }
    if (-not (Get-PomocnikStan)) { if ($script:pomInstStart -and ((Get-Date) - $script:pomInstStart).TotalMinutes -gt 10) { $script:pomKonfigPoInst = $false }; return }
    $script:pomKonfigPoInst = $false
    try {
        $u = Get-UstawieniaTrybu; $o = @{ siec = [bool]$u.sysSiec; priorytet = [bool]$u.sysPriorytet; defender = [bool]$u.sysDefender }
        if ($o.siec -or $o.priorytet -or $o.defender) { if (Invoke-Pomocnik 'konfiguruj' $o) { LogZ ('Pomocnik: po włączeniu – karta sieciowa ' + $o.siec + ', priorytet gry ' + $o.priorytet + ', Defender ' + $o.defender) } }
    } catch { LogZ ('Pomocnik: konfiguracja po włączeniu – ' + $_.Exception.Message) }
}
$script:pomKonfigPoInst = $false; $script:pomInstStart = $null
function Get-OptStanTekst {   # v23: co tryb gry przełączy przy starcie (Ustawienia → Tryb gry) – tryb Legion z ostatniego sprawdzenia gotowości
    $u = Get-UstawieniaTrybu; $c = New-Object System.Collections.Generic.List[string]
    $nz = @{ godmode = 'Tryb własny'; performance = 'Wydajność'; balance = 'Zrównoważony'; quiet = 'Cichy'; extreme = 'Ekstremalny' }
    if ($u.optLegion -and (Test-LegionToolkit)) {
        $lt = $(if ($script:got) { [string]$script:got.legionTryb } else { '' })
        $c.Add($(if ($lt -eq 'godmode') { 'Legion: ' + (Tr 'Tryb własny') + ' ✓' } elseif ($lt) { 'Legion: ' + (Tr $(if ($nz[$lt]) { $nz[$lt] } else { $lt })) + ' → ' + (Tr 'Tryb własny') + ' ' + (Tr 'w grze') } else { 'Legion: ' + (Tr 'Tryb własny') + ' ' + (Tr 'w grze') }))
    }
    if ($u.optZasilanie) {
        $g = $null; try { $g = Get-TrybZasilaniaWindows } catch {}
        $c.Add($(if ($g -eq $script:ZasilanieNajlepsza) { (Tr 'zasilanie') + ': ' + (Tr 'Najlepsza wydajność') + ' ✓' } elseif ($g) { (Tr 'zasilanie') + ': ' + (Tr (Get-NazwaZasilania $g)) + ' → ' + (Tr 'Najlepsza wydajność') + ' ' + (Tr 'w grze') } else { (Tr 'zasilanie') + ': ' + (Tr 'Najlepsza wydajność') + ' ' + (Tr 'w grze') }))
    }
    if (-not $c.Count) { return (Tr 'Teraz: bez przełączania trybów zasilania') }
    return ((Tr 'Teraz') + ': ' + ($c -join ' · '))
}
function Receive-PomocnikWyniki {
    foreach ($w in @(Get-PomocnikWyniki)) {
        if (-not $w) { continue }
        $tx = (@($w.wynik) | Where-Object { $_ }) -join '; '
        LogZ ('Pomocnik (' + [string]$w.akcja + '): ' + $tx)
        if (@('konfiguruj', 'usun') -contains [string]$w.akcja) { Show-Balon $(if ($w.akcja -eq 'usun') { 'Pomocnik systemowy usunięty' } else { 'Funkcje systemowe' }) $tx $(if ($w.ok) { 'info' } else { 'warn' }) 'ustawienia' }
        if ([string]$w.akcja -eq 'usun') { $script:sysInfo = $null }
    }
}
function Invoke-ProfilGrafiki([string]$Id) {   # v34: wynik do pokazania pod profilem
    $p0 = Get-ProfilGrafiki; if ($p0 -and $p0.id -eq $Id) { return 'Ten profil jest już ustawiony' }
    $r = Set-ProfilGrafiki $Id; $p1 = Get-ProfilGrafiki
    if (-not $p1 -or $p1.id -ne $Id) { return $r.Substring(0, 1).ToUpper() + $r.Substring(1) }
    $script:wzListaOdswiez = $true
    if (@(Get-ProcesyGry).Count) { return 'Zapisane – gra dostanie profil przy następnym Graj' }
    $k = [string](Invoke-NaprawWzorzec)
    return $(if ($k -eq 'poprawiam…') { 'Zapisane i ustawione w grze' } else { 'Zapisane – gra dostanie profil przy następnym Graj' })
}
function Update-UstProfil($ui) {   # v34: czytane ponownie tylko po zmianie wzorca
    if (-not $ui -or -not $script:statOk) { return }
    try {
        $kl = ''; $wzP = Join-Path $PSScriptRoot 'COD_wzorzec.json'; if (Test-Path $wzP) { $kl = [string][IO.File]::GetLastWriteTimeUtc($wzP).Ticks }
        $kl += '|' + [bool](Get-TestAB) + '|' + $script:profWynik
        if ($script:profStan -eq $kl) { return }; $script:profStan = $kl
        $pg = Get-ProfilGrafiki
        $ui.FindName('ProfStan').Text = (Tr $(if ($pg) { 'Profil grafiki: ' + $(if ($pg.id) { $pg.nazwa } else { 'własny' }) + ' (DLSS ' + $pg.dlss + ')' } else { 'Brak trybu DLSS we wzorcu – najpierw zapisz ustawienia gry jako wzorzec' }))
        foreach ($n in 'ProfOpoznienie', 'ProfBalans') { $b = $ui.FindName($n); $nz = $(if ([string]$b.Tag -eq 'balans') { 'Balans' } else { 'Opóźnienie' }); $b.Content = $(if ($pg -and $pg.id -eq [string]$b.Tag) { '✓ ' } else { '' }) + (Tr $nz); $b.IsEnabled = [bool]$pg }
        $pw = $ui.FindName('ProfWynik'); if ($script:profWynik) { $pw.Text = (Tr ([string]$script:profWynik)); $pw.Visibility = 'Visible' } else { $pw.Visibility = 'Collapsed' }
    } catch { LogZ ('Profil grafiki (Ustawienia): ' + $_.Exception.Message) }
}
function Update-UstWzorzec($ui) {   # v20.2: stan wzorca w oknie Ustawień (co 0,7 s przy otwartym oknie)
    if (-not $ui) { return }
    if ($script:wzListaOdswiez -and -not $script:naprawProc) { $script:wzListaOdswiez = $false; try { New-WzorzecLista $ui } catch { LogZ ('Ustawienia gry (lista): ' + $_.Exception.Message) } }   # v21
    try {
        $ui.FindName('WzStan').Text = (Tr (Get-WzorzecStan))
        $ww = $ui.FindName('WzWynik'); if ($script:wzWynik) { $ww.Text = (Tr ([string]$script:wzWynik)); $ww.Visibility = 'Visible' } else { $ww.Visibility = 'Collapsed' }
        $wolne = -not ($script:naprawProc -or $script:graDziala -or $script:sesja)
        foreach ($n in 'WzZapisz', 'WzPrzywroc') { $ui.FindName($n).IsEnabled = $wolne }
    } catch {}
}
function Show-Ustawienia {
    try {
        $me = [System.Diagnostics.Process]::GetCurrentProcess(); try { $me.PriorityClass = 'Normal' } catch {}
        $ui = New-UstawieniaUI
        if ($script:ustStrona) { try { foreach ($it in $ui.FindName('Nav').Items) { if ([string]$it.Tag -eq $script:ustStrona) { $it.IsSelected = $true } } } catch {}; $script:ustStrona = $null }   # v9: z powiadomienia → O programie
        $script:akcjaPoUst = $null
        $win = New-Object System.Windows.Window
        $win.Title = (Tr 'Ustawienia') + ' · COD Godmode'; $win.Content = $ui; $win.SizeToContent = 'WidthAndHeight'; $win.ResizeMode = 'CanMinimize'
        $win.WindowStartupLocation = 'CenterScreen'; $win.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFrom('#202020')
        # v23 (1.23.0): okno jak panel trybu gry przy zegarze – bez paska tytułu Windows, szkło z tonem paneli, rogi i cień Windows 11, nagłówek z ikoną i X
        $win.WindowStyle = 'None'; $win.AllowsTransparency = $false
        $ui.FindName('Naglowek').add_MouseLeftButtonDown({ param($s, $e) try { if ($e.ClickCount -eq 1) { $win.DragMove() } } catch {} })
        $ui.FindName('ZamknijX').add_Click({ $win.Close() })
        $win.add_Closed({ try { $uz = Get-UstawieniaTrybu; $script:PanelChroma.sila = [int]$uz.chromaSila; $script:PanelChroma.ruch = [bool]$uz.chromaRuch } catch {} })   # v35: podgląd chromy bez Zapisz wraca
        $win.add_KeyDown({ param($s, $e) if ($e.Key -eq 'Escape') { $sz = $ui.FindName('Szukaj'); if ($sz.Text) { $sz.Text = '' } else { $win.Close() }; $e.Handled = $true } })
        $wi = $null; try { $wi = Get-PanelIkona 64 } catch {}   # v3: złoty pocisk
        if ($wi) { $win.Icon = $wi } elseif (Test-Path $ikonaApp) { try { $win.Icon = [System.Windows.Media.Imaging.BitmapFrame]::Create((New-Object Uri $ikonaApp)) } catch {} }
        $ruchU = @{ w = $null; start = $false }   # v37: okno widać dopiero, gdy jest w całości narysowane
        $startU = { if ($ruchU.w -and -not $ruchU.start) { $ruchU.start = $true; $ruchU.w.Animuj(1, 0, 1, $null) } }
        $win.add_ContentRendered($startU)
        $tU = New-Object System.Windows.Threading.DispatcherTimer; $tU.Interval = [TimeSpan]::FromMilliseconds(700); $tU.add_Tick({ param($s2, $e2) $s2.Stop(); if ($startU) { & $startU } }); $tU.Start()
        $win.add_SourceInitialized({
            $hw = (New-Object System.Windows.Interop.WindowInteropHelper($win)).Handle
            try { if (Initialize-PanelChroma) { $ruchU.w = New-Object CodGm.Wejscie($hw) } } catch { $ruchU.w = $null }
            try { [ZasobnikNat]::CiemnyPasek($hw) } catch {}
            try {   # v23: to samo szkło co panele przy zegarze (ton i przezroczystość z Ustawienia → Ogólne), trochę ciemniejsze dla czytelności opisów
                if (Initialize-PanelDwm) {
                    $ok = $false
                    ([System.Windows.Interop.HwndSource]::FromHwnd($hw)).CompositionTarget.BackgroundColor = [System.Windows.Media.Colors]::Transparent
                    if ($script:PanelTlo.tryb -eq 'akryl') { $ok = ([PanelDwm]::Ustaw($hw) -eq 0) }
                    else { $c = [System.Windows.Media.ColorConverter]::ConvertFromString([string]$script:PanelTlo.kolor); $a = [Math]::Min(210, [int]$script:PanelTlo.alfa + 70); $ok = ([PanelDwm]::Szklo($hw, [BitConverter]::ToInt32([byte[]]@($c.R, $c.G, $c.B, [byte]$a), 0)) -ne 0) }
                    if ($ok) { $win.Background = [System.Windows.Media.Brushes]::Transparent; $ui.Background = [System.Windows.Media.Brushes]::Transparent }
                    else { ([System.Windows.Interop.HwndSource]::FromHwnd($hw)).CompositionTarget.BackgroundColor = [System.Windows.Media.Color]::FromRgb(32, 32, 32) }
                }
            } catch {}
        })
        $ui.FindName('Anuluj').add_Click({ $win.Close() })
        $script:uiBlad = $null
        $ui.FindName('Zapisz').add_Click({   # v22: zapis bez zamykania okna – potwierdzenie u dołu
            $script:uiBlad = $null; $zm = @(Save-UstawieniaZOkna $ui); $inf = $ui.FindName('Info'); $bc = New-Object System.Windows.Media.BrushConverter
            if ($script:uiBlad) { $inf.Text = (Tr $script:uiBlad); $inf.Foreground = $bc.ConvertFrom('#FFFCE100') }
            else { $inf.Text = '✓ ' + $(if ($zm.Count) { (Tr 'Zapisano') + ' – ' + ((@($zm) | ForEach-Object { Tr ([string]$_) }) -join ', ') + ' · ' + (Tr 'tryb gry: od następnej sesji') } else { Tr 'Bez zmian – wszystko zapisane' }); $inf.Foreground = $bc.ConvertFrom('#FF6CCB5F') }
            $script:wzListaOdswiez = $true
        })
        $script:wzWynik = $null
        $script:tWzUi = New-Object System.Windows.Threading.DispatcherTimer; $script:tWzUi.Interval = [TimeSpan]::FromMilliseconds(700)   # v20.2: stan wzorca na żywo
        $script:tWzUi.add_Tick({ try { if ($script:naprawProc -or $script:naprawSpr) { Receive-Naprawa }; [void](Receive-Sprawdzenie); Update-UstWzorzec $script:uiUst; Update-UstProfil $script:uiUst; Update-UstSystem $script:uiUst } catch {} }); $script:tWzUi.Start()
        [void]$win.ShowDialog()
        try { if ($script:tWzUi) { $script:tWzUi.Stop(); $script:tWzUi = $null } } catch {}
        try { if ($script:tAktUi) { $script:tAktUi.Stop(); $script:tAktUi = $null } } catch {}   # v9: sprawdzenie dokończy zegar główny
        try { $me.PriorityClass = 'BelowNormal' } catch {}
        # v8.1: po zamknięciu okna zwalniamy całe drzewo Ustawień (odwołania w zmiennych skryptu trzymały je do restartu: ok. +100 MB)
        try { $win.Content = $null } catch {}
        $script:uiUst = $null; $script:uiKroki = @{}; $script:uiProg = $null; $ui = $null; $win = $null
        try { [System.Runtime.GCSettings]::LargeObjectHeapCompactionMode = 'CompactOnce' } catch {}
        Clear-Pamiec
        if ($script:akcjaPoUst) { $x = $script:akcjaPoUst; $script:akcjaPoUst = $null; Set-Akcja $x }   # v9: Zainstaluj z O programie
    } catch { LogZ ('Ustawienia: ' + $_.Exception.Message); Show-Balon 'Ustawienia' ('Nie udało się otworzyć okna – ' + $_.Exception.Message) 'warn' }
}

# =====================================================================================================
# Tryb gry: start przyciskiem i dołączanie do gry uruchomionej bez trybu gry
# =====================================================================================================
function Test-SesjaAktywna {
    if (-not (Test-Path $stanPath)) { return $false }
    try {
        $s = [IO.File]::ReadAllText($stanPath) | ConvertFrom-Json
        if ($script:sesjaPid -ne [int]$s.pid) {
            $pp = Get-CimInstance Win32_Process -Filter "ProcessId=$([int]$s.pid)" -ErrorAction SilentlyContinue
            $script:sesjaPid = [int]$s.pid; $script:sesjaPidOk = [bool]($pp -and [string]$pp.CommandLine -match 'Graj_COD\.ps1')
        } elseif ($script:sesjaPidOk -and -not (Get-Process -Id $script:sesjaPid -ErrorAction SilentlyContinue)) { $script:sesjaPidOk = $false }
        return $script:sesjaPidOk
    } catch { return $false }
}
$script:sesjaPid = 0; $script:sesjaPidOk = $false; $script:grajStart = [datetime]::MinValue
function Test-IkonaTrybuGry {   # v17: tryb gry pokazuje swoją ikonę przy zegarze (Graj v42: nazwany mutex – tylko sprawdzenie istnienia)
    $m = $null
    try { if ([System.Threading.Mutex]::TryOpenExisting('Local\COD_Godmode_TrybGryIkona', [ref]$m)) { $m.Dispose(); return $true } } catch {}
    return $false
}
$script:schowany = $null
function Set-IkonaProgramu([bool]$Pokaz) {   # v17: jedna ikona przy zegarze – pokaż / schowaj; schowana = znak dla trybu gry (może pokazać swoją)
    if ($tray.Visible -ne $Pokaz) { try { $tray.Visible = $Pokaz } catch {}; LogZ $(if ($Pokaz) { 'Ikona przy zegarze: widoczna' } else { 'Ikona przy zegarze: schowana – ikonę pokazuje tryb gry' }) }
    if ($Pokaz) { if ($script:schowany) { try { $script:schowany.Dispose() } catch {}; $script:schowany = $null } }
    elseif (-not $script:schowany) { try { $script:schowany = New-Object System.Threading.EventWaitHandle($false, [System.Threading.EventResetMode]::ManualReset, 'Local\COD_Godmode_ZasobnikSchowany') } catch {} }
}
function Start-Graj([switch]$Dolacz) {
    if (Test-SesjaAktywna) { Show-Balon 'COD Godmode już działa' 'Sesja trwa – panel na żywo pod ikoną trybu gry.' 'info'; return }
    if (((Get-Date) - $script:grajStart).TotalSeconds -lt 60) { return }   # podwójne kliknięcie – tryb gry dopiero startuje
    if ($TestDolacz) { LogZ ('TEST: uruchomiłbym tryb gry' + $(if ($Dolacz) { ' -Dolacz' } else { '' })); $script:grajStart = Get-Date; return }
    try { [void][ZasobnikNat]::AllowSetForegroundWindow(-1) } catch {}   # gra po starcie ze Steama musi dostać fokus (inaczej okno bez ramki)
    $a = @('--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $grajPath + '"')); if ($Dolacz) { $a += '-Dolacz' }
    Start-Process "$env:SystemRoot\System32\conhost.exe" -ArgumentList $a -WorkingDirectory $PSScriptRoot -WindowStyle Hidden
    $script:grajStart = Get-Date
    LogZ $(if ($Dolacz) { 'Dołączenie: gra uruchomiona bez trybu gry – włączam tryb gry (Graj_COD.ps1 -Dolacz)' } else { 'Graj: uruchamiam tryb gry (Graj_COD.ps1)' })
}
$script:znane = @{}; $script:kand = @{}; $script:sesja = $false; $script:graDziala = $false; $script:koniecSesji = $null
function Update-StanGry {
    $sesjaTeraz = Test-SesjaAktywna
    $p = @(Get-ProcesyGry)   # tylko nazwa, Id i okno – bez otwierania procesu gry
    $script:graDziala = [bool]$p.Count
    if ($sesjaTeraz -or (Test-IkonaTrybuGry) -or ((Get-Date) - $script:grajStart).TotalSeconds -lt 120) {   # v17: tryb gry z ikoną (start / panel końcowy) – też jego gra   # sesja albo tryb gry właśnie startuje – jego gra, nie dołączamy
        foreach ($x in $p) { $script:znane[[int]$x.Id] = $true }; $script:kand.Clear()
    } else {
        foreach ($x in $p) {
            $id = [int]$x.Id; if ($script:znane.ContainsKey($id)) { continue }
            if ($x.MainWindowHandle -eq [IntPtr]::Zero) { [void]$script:kand.Remove($id); continue }   # proces bez okna (np. po awarii) – nie gra
            $script:kand[$id] = 1 + [int]$script:kand[$id]
            if ($script:kand[$id] -ge 3) {   # okno gry przez ok. 10 s
                foreach ($y in $p) { $script:znane[[int]$y.Id] = $true }; $script:kand.Clear()
                Start-Graj -Dolacz; break
            }
        }
        foreach ($k in @($script:kand.Keys)) { if (-not @($p | Where-Object { [int]$_.Id -eq $k }).Count) { [void]$script:kand.Remove($k) } }
    }
    if ($sesjaTeraz -and -not $script:sesja) {
        $script:sesja = $true; Set-IkonaProgramu $false   # v17
        try { Hide-Okno } catch {}   # v43: główne okno znika na czas gry
        try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'Idle' } catch {}
        LogZ 'Sesja trybu gry – ikonę przy zegarze pokazuje teraz tryb gry'
        $script:sesjaOd = (Get-Date).ToString('HH:mm')   # v19: widżet
    } elseif (-not $sesjaTeraz -and $script:sesja) {
        $script:sesja = $false; $script:koniecSesji = Get-Date; if (-not (Test-IkonaTrybuGry)) { Set-IkonaProgramu $true }   # v17: inaczej wróci po schowaniu ikony trybu gry (zegar co 1 s)
        try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal' } catch {}
        $script:ostSpr = (Get-Date).AddMinutes(-20).AddSeconds(25)   # v21: świeża gotowość ok. 25 s po sesji (pytanie o zmienione ustawienia)
        $script:pytajWzorzec = Get-Date
        LogZ 'Sesja zakończona – ikona COD Godmode wraca'
    }
}
function Test-RaportGotowy {
    if (-not $script:koniecSesji) { return }
    if (((Get-Date) - $script:koniecSesji).TotalMinutes -gt 6) { $script:koniecSesji = $null; return }
    try {
        if ((Test-Path $raportPath) -and (Get-Item $raportPath).LastWriteTime -gt $script:koniecSesji.AddSeconds(-5)) {
            $script:koniecSesji = $null
            $wlR = 'ok'; try { $wlR = Test-PowiadomienieWl 'raport' 'info' } catch {}
            if ($wlR -eq 'ok') { Show-Balon 'Raport sesji gotowy' 'Kliknij, aby otworzyć raport ostatniej sesji.' 'info' 'raport' 'raport' }   # v5: Ustawienia → Powiadomienia
        }
    } catch {}
}
# v3: podsumowanie tygodnia – niedziela od 21:00 (bieżący tydzień) albo pierwsze uruchomienie po niedzieli (poprzedni tydzień); raz na tydzień
function Test-Tydzien {
    if ($script:sesja -or $script:graDziala) { return }
    $teraz = Get-Date; $pon = $teraz.Date.AddDays(-((([int]$teraz.DayOfWeek) + 6) % 7))
    $cel = if ($teraz.DayOfWeek -eq [DayOfWeek]::Sunday -and $teraz.Hour -ge 21) { $pon } else { $pon.AddDays(-7) }
    $klucz = 'tydz:' + $cel.ToString('yyyy-MM-dd')
    if ($script:pamiec.powiadomione.ContainsKey($klucz)) { return }
    if (-not @($script:pamiec.powiadomione.Keys | Where-Object { $_ -like 'tydz:*' }).Count -and $cel -lt $pon) {   # pierwsze uruchomienie funkcji – bez zaległego tygodnia
        $script:pamiec.powiadomione[$klucz] = (Get-Date).ToString('s'); Save-Pamiec; return
    }
    $f = $null; try { $f = Format-PodsumowanieTygodnia (Get-PodsumowanieTygodnia $cel) } catch { LogZ ('Tydzień: ' + $_.Exception.Message) }
    if (-not $f) { $script:pamiec.powiadomione[$klucz] = (Get-Date).ToString('s'); Save-Pamiec; return }   # tydzień bez gry – bez powiadomienia
    Send-Raz $klucz $f.tytul $f.tekst 'info' 'raport'
}
# v5: podgląd po najechaniu – sprzęt na żywo (GPU, CPU, RAM, ping) + system z ostatniego sprawdzenia gotowości
function Get-PodgladZasobnika {
    $g = $script:got; $st = 'off'; $stT = 'Sprawdzam'
    if ($g) {
        $s = Get-StanGotowosci; $nU = @(Get-UwagiGotowosci).Count
        $st = switch ($s) { 'brak' { 'crit' } 'uwaga' { 'warn' } default { 'ok' } }
        $stT = switch ($s) { 'brak' { 'Brak łącza' } 'uwaga' { Get-PowodTekst } default { 'Gotowy' } }   # v6: powód
    }
    $sek = @(Get-CodPodgladSprzet)
    $w = @()
    if ($g -and $g.legionTryb) { $w += @{ l = 'Legion'; v = $(switch ($g.legionTryb) { 'godmode' { 'tryb własny' } 'performance' { 'wydajność' } 'balance' { 'zrównoważony' } 'quiet' { 'cichy' } default { [string]$g.legionTryb } }); u = $(if ($g.moc) { "· $($g.moc) W" } else { '' }); st = $(if ($g.legionTryb -ne 'godmode') { 'warn' } else { 'ok' }) } }
    $ps = [System.Windows.Forms.SystemInformation]::PowerStatus
    $w += @{ l = 'Zasilanie'; v = $(if ($ps.PowerLineStatus -eq 'Online') { 'zasilacz' } else { 'bateria ' + [int]($ps.BatteryLifePercent * 100) + '%' }); u = ''; st = $(if ($ps.PowerLineStatus -eq 'Online') { 'ok' } else { 'warn' }) }
    if ($g -and $g.kps -and $g.kps.sterownik) { $w += @{ l = 'Sterownik'; v = [string]$g.kps.sterownik; u = $(if ($g.kps.producent) { [string]$g.kps.producent } else { 'NVIDIA' }); st = 'ok' } }   # v14: producent karty
    if ($g -and $g.ostatnia -and $null -ne $g.ostatnia.lim) { $w += @{ l = 'Ostatnia sesja'; v = "$([int]$g.ostatnia.lim)%"; u = ('na ' + (Get-CelOstatniej)); st = 'ok'; p = [double]$g.ostatnia.lim / 100 }; if ($null -ne $g.ostatnia.lat) { $w += @{ l = 'Opóźnienie PC'; v = (Format-Ms $g.ostatnia.lat); u = 'ms'; st = 'ok' } }; if ($null -ne $g.ostatnia.pw) { $w += @{ l = 'Przycięcia w walce'; v = (Format-Ms $g.ostatnia.pw); u = '/h'; st = $(if ($g.ostatnia.pw -ge 12) { 'warn' } else { 'ok' }) } } }   # v31
    $sek += @{ n = 'System'; w = $w }
    return @{ tytul = 'COD Godmode'; stan = $st; stanTekst = $stT; sekcje = $sek; stopka = 'Klik: gotowość do gry · prawy przycisk: menu' }
}
function Open-KartaSesji {   # v32: karta ostatniej sesji (PNG w stylu widżetu, Statystyki v49) – do schowka (Discord: Ctrl+V) i otwarta
    if (-not $script:statOk -or $script:sesja) { return }
    $p = $null; try { $p = New-KartaSesji } catch { LogZ ('Karta sesji: ' + $_.Exception.Message) }
    if (-not $p) { Show-Balon 'Karta sesji' 'Brak zapisanej sesji (co najmniej 5 minut gry).' 'info'; return }
    $sk = $false; try { $sk = Copy-KartaDoSchowka $p } catch {}
    LogZ ('Karta sesji: ' + (Split-Path $p -Leaf) + $(if ($sk) { ' – w schowku (Discord: Ctrl+V)' } else { '' }))
    try { [void][ZasobnikNat]::AllowSetForegroundWindow(-1) } catch {}; try { Start-Process $p } catch {}
}
function Invoke-Akcja([string]$A) {
    switch ($A) {
        'panel' { Show-Gotowosc }
        'graj' { Start-Graj }
        'raport' { if ($script:oknoOk) { Show-Okno 'Raport'; return }; try { [void][ZasobnikNat]::AllowSetForegroundWindow(-1) } catch {}; try { if ((Test-Path $raportPath) -and -not $script:sesja) { Start-Process $raportPath } else { Start-Raport -Otworz } } catch {} }
        'dziennik' { try { Start-Process notepad.exe -ArgumentList ('"' + (Join-Path $PSScriptRoot 'Graj_COD.log') + '"') } catch {} }
        'karta' { Open-KartaSesji }   # v32
        'stabilnosc' { try { [void][ZasobnikNat]::AllowSetForegroundWindow(-1) } catch {}; try { Start-Process (Get-RaportSkok 's-aw' 'raport_stabilnosc') } catch {} }   # v39
        'ustawienia' { if ($script:oknoOk) { Show-Okno 'Ustawienia' } else { Show-Ustawienia } }
        'okno' { if ($script:oknoOk) { Show-Okno 'Start' } }   # v43: dwuklik ikony, menu
        'autopilot' { if ($script:oknoOk) { Show-Okno 'Autopilot' } }
        'diagnoza' { if ($script:oknoOk) { Show-Okno 'Diagnoza' } }
        'testab' { Show-TestAB }   # v18
        'wzorzec-pytaj' { Show-ZmianyUstawien }   # v21
        'widzet' { Install-Widzet }   # v19
        'aktualizacje' { $script:akt.reczne = $true; if (-not (Start-AktZadanie 'sprawdz')) { $script:akt.reczne = $false; Show-Balon 'Aktualizacje COD Godmode' ('Nie mogę sprawdzić: ' + $script:akt.blad) 'warn' '' 'programblad' } }   # v9
        'aktualizuj' { Start-AktInstalacja }
        'aktualizuj-wymus' { Start-AktInstalacja -Wymus }   # test: ta sama wersja jeszcze raz (Zasobnik_COD.ps1 -Aktualizuj -Wymus)
        'aktinfo' { $script:ustStrona = 'Info'; if ($script:oknoOk) { Show-Okno 'Ustawienia' } else { Show-Ustawienia } }
        'zglos' { Open-ZgloszenieProblemu }   # v13
        'zamknij' { $script:koniec = $true; LogZ 'Zamknięty z menu (wróci przy następnym starcie Windows)' }
    }
}

# =====================================================================================================
# Podgląd (bez ikony i bez pętli): panel gotowości i okno ustawień do PNG
# =====================================================================================================
if ($TestPanel) {
    $script:PanelBezRuchu = $true   # v36: zrzuty PNG – obwódka stała
    if (-not $TestOut) { $TestOut = Join-Path $env:TEMP 'cod_godmode_test' }
    New-Item -ItemType Directory -Force -Path $TestOut | Out-Null
    $wyn = @()
    try { $sw = [Diagnostics.Stopwatch]::StartNew(); $script:got = & $skryptTla $PSScriptRoot; $wyn += "sprawdzenie: $($sw.ElapsedMilliseconds) ms" } catch { $wyn += 'sprawdzenie: ' + $_.Exception.Message }
    try { $wyn += 'uwagi: ' + ((Get-UwagiGotowosci) -join ' | ') + ' · stan: ' + (Get-StanGotowosci) } catch {}
    try { Show-CodPanel -Model (Get-PanelGotowoscModel) -Przyciski (Get-PrzyciskiGotowosci) -RenderTo (Join-Path $TestOut 'panel_gotowosc.png'); $wyn += 'panel: OK' }
    catch { $wyn += 'panel: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber }
    try {   # v6: podgląd uwag z przyciskami naprawy (przykładowe uwagi – bez wykonywania akcji)
        $mU = Get-PanelGotowoscModel; $przyk = @('Legion Toolkit nie jest w trybie własnym – ustaw Tryb własny', 'Windows czeka na restart po aktualizacji', 'po zmianie (sterownik NVIDIA 621.40) zrób benchmark w grze przed pierwszym meczem')
        $konB = $(if ($script:got) { $script:got.kontrola } else { $null }); $wierszeWz = @()   # v20.2: wiersze wzorca z prawdziwej funkcji (przykładowe 2 różnice)
        try { if ($script:got) { $script:got.kontrola = @{ razem = 62; roznice = @('Roznica (ustawienia): ShadowQuality@0  High (wzorzec: Medium)', 'Roznica (ustawienia): MaxFpsInGame@0  237 (wzorzec: 220)'); uwagi = @(); brakWzorca = $false }; $wierszeWz = @(Get-UwagiZNaprawa | Where-Object { $_.t -like 'Ustawienia gry*' -or $_.t -like 'Zmieniłeś*' }); $script:got.kontrola = $konB } } catch { if ($script:got) { $script:got.kontrola = $konB } }
        $wyn += 'gotowość – wiersze wzorca: ' + ((@($wierszeWz) | ForEach-Object { $_.b + $(if ($_.potw) { ' (potw.)' } else { '' }) }) -join ', ') + ' · stan wzorca: ' + (Get-WzorzecStan)
        try {   # v21: panel po sesji ze zmienionymi ustawieniami (przykładowe różnice)
            if ($script:got) { $script:got.kontrola = @{ razem = 62; roznice = @('Roznica (ustawienia): ShadowQuality@0  High (wzorzec: Medium)', 'Roznica (ustawienia): MaxFpsInGame@0  237 (wzorzec: 240)', 'Roznica (profil): Fov@1  105.000000 (wzorzec: 110.000000)'); uwagi = @(); brakWzorca = $false }
                $wyn += 'po sesji – zmiany: ' + ((@(Get-ZmianyUstawienLista) | ForEach-Object { $_.t }) -join ' | ')
                Show-CodPanel -Model (Get-PanelZmianyModel) -Przyciski @(@{ t = 'Zapisz'; potw = 'Na pewno?'; a = {} }, @{ t = 'Przywróć'; a = {} }, @{ t = 'Później'; a = {} }) -RenderTo (Join-Path $TestOut 'panel_zmiany.png'); $wyn += 'panel zmian po sesji: OK'
                $script:got.kontrola = $konB }
        } catch { $wyn += 'panel zmian po sesji: ' + $_.Exception.Message; if ($script:got) { $script:got.kontrola = $konB } }
        $mU.uwagi = @($przyk | ForEach-Object { $n = Get-NaprawaUwagi $_; @{ t = $_.Substring(0, 1).ToUpper() + $_.Substring(1); st = 'warn'; b = $n.b; a = $n.a; opis = $n.opis } }) + @(@($wierszeWz) | ForEach-Object { $x = $_.Clone(); $x.a = {}; $x })
        $mU.stan = 'warn'; $mU.stanTekst = (Get-PowodUwagi $przyk[0]) + ' +2'; $mU.hero = '3 uwagi'; $mU.heroOpis = 'napraw jednym kliknięciem'; $mU.heroOpisStan = 'warn'
        Show-CodPanel -Model $mU -Przyciski (Get-PrzyciskiGotowosci) -RenderTo (Join-Path $TestOut 'panel_gotowosc_uwagi.png'); $wyn += 'panel z uwagami: OK'
    } catch { $wyn += 'panel: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber }
    if ($script:statOk) {   # v18: test A/B – propozycje z prawdziwych danych (bez zmian we wzorcu) i podgląd trwającego testu (plik testu tylko w folderze testu)
        $pTest = @(@{ t = 'Gotowość do gry'; a = {} }, @{ t = 'Raport'; a = {} })
        try {
            $testAbPath = Join-Path $TestOut 'test_ab.json'; if (Test-Path $testAbPath) { Remove-Item $testAbPath -Force }
            $prT = @(Get-PropozycjeTestuAB)
            $wyn += 'test A/B: propozycje ' + $prT.Count + $(if ($prT.Count) { ' – ' + ((@($prT) | ForEach-Object { $_.nazwa }) -join ' | ') } else { '' })
            Show-CodPanel -Model (Get-PanelTestABModel) -Przyciski $pTest -RenderTo (Join-Path $TestOut 'panel_testab.png')
            $p0 = $(if ($prT.Count) { $prT[0] } else { [pscustomobject]@{ id = 'limit'; kierunek = 'szybciej'; nazwa = 'Limit klatek 237 → 220'; zmiany = @(@{ k = 'MaxFpsInGame@0'; a = '237'; b = '220' }) } })
            $odT = (Get-Date).AddDays(-2).ToString('s')
            Save-TestAB ([ordered]@{ id = [string]$p0.id; nazwa = [string]$p0.nazwa; kierunek = [string]$p0.kierunek; start = $odT; zastosowano = $odT; kopia = ''; wynikPokazany = $false; zmiany = @(@($p0.zmiany) | ForEach-Object { [ordered]@{ k = [string]$_.k; a = [string]$_.a; b = [string]$_.b } }) })
            $wT = Get-WynikTestuAB; $wyn += ('test A/B (podgląd, start 2 dni temu): A {0} meczów, B {1} meczów / {2} min, gotowy {3} · {4}' -f $wT.nA, $wT.nB, $wT.minB, $wT.gotowy, (Get-TekstWynikuAB $wT))
            Show-CodPanel -Model (Get-PanelTestABModel) -Przyciski $pTest -RenderTo (Join-Path $TestOut 'panel_testab_trwa.png')
            $wyn += 'test A/B przyciski: ' + ((@((Get-PanelTestABModel).uwagi) | ForEach-Object { $_.b }) -join ', ')   # v20.1
            $mG = Get-PanelGotowoscModel; $wyn += 'test A/B w panelu gotowości: ' + ((@($mG.uwagi) | Where-Object { $_.t -like 'Test A/B*' } | ForEach-Object { $_.t }) -join ' | ')
            Remove-Item $testAbPath -Force -ErrorAction SilentlyContinue
            $wyn += 'test A/B: panele OK'
            try { $widzetPath = Join-Path $TestOut 'widzet.txt'; Save-Widzet -Wymus; $wyn += 'widżet: ' + (([IO.File]::ReadAllText($widzetPath)) -replace "`n", ' | ') } catch { $wyn += 'widżet: ' + $_.Exception.Message }   # v19
        } catch { $wyn += 'test A/B: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber; try { Remove-Item $testAbPath -Force -ErrorAction SilentlyContinue } catch {} }
    }
    try {   # v9: aktualizacje – sprawdzenie GitHuba (bez pobierania i instalacji; stan i skrót tylko w folderze testu)
        $aktPath = Join-Path $TestOut 'aktualizacja.json'; $aktLnk = Join-Path $TestOut 'Zainstaluj_test.lnk'
        if ($true) {   # v10: test bez GitHub CLI (samo HTTPS – jak u każdego użytkownika)
            $sw = [Diagnostics.Stopwatch]::StartNew(); $wA = & $skryptAkt $null $repoGitHub 'sprawdz' '' '' '' 0 ''
            if ($wA.blad) { $wyn += 'aktualizacje: ' + $wA.blad } else {
                $script:akt.ost = Get-Date; $script:akt.cicho = $true; Complete-AktSprawdzenie $wA
                $wyn += ('aktualizacje: {0} ms · {7} · najnowsza {1} · zainstalowana {2} · nowsza: {3} · {4} B · {5} · plik: {8} · opis: {6}' -f $sw.ElapsedMilliseconds, $wA.wersja, (Get-WersjaZainstalowana), [bool]$script:akt.nowa, $wA.rozmiar, $(if ($wA.digest -match '^sha256:') { 'SHA-256 z GitHuba' } else { 'BRAK SUMY' }), (Get-AktOpisKrotki 90), $wA.zrodlo, $(if ($wA.pobierz) { 'adres OK' } else { 'BRAK' }))
                $script:akt.nowa = '9.9.9'; $sk = Set-AktSkrot; $wyn += 'aktualizacje: przyciski powiadomienia (test 9.9.9): ' + ((@(Get-PrzyciskiToastu 'program') | ForEach-Object { if ($_.drzemka) { 'Przypomnij później' } else { $_.t } }) -join ', ') + ' · skrót: ' + $sk + ' · ' + (Get-AktStanTekst).t
                $aktFlaga = Join-Path $TestOut 'aktualizuj.flag'; [IO.File]::WriteAllText($aktFlaga, 'wymus'); $script:akcja = $null; Receive-AktFlaga   # v9.1: sygnał z przycisku → akcja (bez wykonania)
                $wyn += 'aktualizacje: sygnał przycisku → akcja „' + $script:akcja + '”, plik usunięty: ' + (-not (Test-Path $aktFlaga)); $script:akcja = $null; try { $script:tAkcja.Stop() } catch {}
            }
        }
    } catch { $wyn += 'aktualizacje: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber }
    try {   # v13: zgłoszenie problemu – diagnostyka i adres formularza (bez otwierania przeglądarki)
        $dz = Get-DiagnostykaZgloszenia; $uz = Get-AdresZgloszenia $dz
        [IO.File]::WriteAllText((Join-Path $TestOut 'zgloszenie.txt'), ($dz + "`n`n" + $uz), (New-Object System.Text.UTF8Encoding($true)))
        $wyn += ('zgłoszenie: {0} wierszy diagnostyki · adres {1} znaków · {2}' -f @($dz -split "`n").Count, $uz.Length, $(if ($uz -match '&diag=') { 'z diagnostyką' } else { 'bez diagnostyki (za długi adres)' }))
        if ($env:USERNAME -and $env:USERNAME.Length -ge 3 -and $dz -match [regex]::Escape($env:USERNAME)) { $wyn += 'zgłoszenie: UWAGA – nazwa użytkownika w diagnostyce' }
    } catch { $wyn += 'zgłoszenie: ' + $_.Exception.Message }
    try {   # v13: uwaga o benchmarku znika po nowym benchmarku (stan sprzed benchmarku udawany, potem przywrócony)
        if ($script:got) {
            $czasB = $script:got.czas; $benchB = $script:got.bench
            $script:got.bench = [pscustomobject]@{ po = $null; dni = 1; zmiana = [pscustomobject]@{ sk = 'gra'; w = 'test' } }; $script:got.czas = (Get-Date).AddDays(-60); $script:benchSpr = $null
            $przed = [bool](@(Get-UwagiGotowosci | Where-Object { $_ -like '*zrób benchmark*' }).Count)
            $ok = Update-BenchGotowosci
            $wyn += ('benchmark: uwaga przed {0} · odświeżenie {1} · benchmark po zmianie {2} · uwaga po {3}' -f $przed, $ok, $(if ($script:got.bench -and $script:got.bench.po) { $script:got.bench.po.t.ToString('dd.MM HH:mm') } else { 'brak' }), [bool](@(Get-UwagiGotowosci | Where-Object { $_ -like '*zrób benchmark*' }).Count))
            $script:got.czas = $czasB; $script:got.bench = $benchB; $script:benchSpr = $null
        }
    } catch { $wyn += 'benchmark: ' + $_.Exception.Message }
    try {   # v5: każda strona Ustawień do osobnego PNG
        $ui = New-UstawieniaUI
        # v23: podgląd PNG jak okno na pulpicie – tapeta (turkus → czerwień) pod szkłem w tonie paneli
        $tl = New-Object System.Windows.Controls.Grid; $gr = New-Object System.Windows.Media.LinearGradientBrush; $gr.StartPoint = '0,0'; $gr.EndPoint = '1,1'
        foreach ($gs in @(@('#0E3A44', 0), @('#2A0C14', 0.55), @('#6E0E1A', 1))) { $gr.GradientStops.Add((New-Object System.Windows.Media.GradientStop([System.Windows.Media.ColorConverter]::ConvertFromString($gs[0]), $gs[1]))) }
        $tl.Background = $gr; $ui.Margin = '24'
        try { $ui.Background = ConvertTo-PanelBrush ([string]$script:PanelTlo.kolor) ([Math]::Min(210, [int]$script:PanelTlo.alfa + 70) + 40) } catch {}   # +40 ≈ rozmycie tapety
        [void]$tl.Children.Add($ui)
        foreach ($str in 'Ogolne', 'Gra', 'Wzorzec', 'System', 'Pow', 'Prog', 'Dzwiek', 'Diag', 'Dodatki', 'Info') {
            foreach ($n in 'Ogolne', 'Gra', 'Wzorzec', 'System', 'Pow', 'Prog', 'Dzwiek', 'Diag', 'Dodatki', 'Info') { $ui.FindName('Str_' + $n).Visibility = $(if ($n -eq $str) { 'Visible' } else { 'Collapsed' }) }
            foreach ($it in $ui.FindName('Nav').Items) { $it.IsSelected = ([string]$it.Tag -eq $str) }
            $tl.Measure([System.Windows.Size]::new([double]::PositiveInfinity, [double]::PositiveInfinity)); $tl.Arrange([System.Windows.Rect]::new($tl.DesiredSize)); $tl.UpdateLayout()
            $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap([int]($tl.ActualWidth * 2), [int]($tl.ActualHeight * 2), 192, 192, [System.Windows.Media.PixelFormats]::Pbgra32); $rtb.Render($tl)
            $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
            $fs = [IO.File]::Create((Join-Path $TestOut ('ustawienia_' + $str + '.png'))); $enc.Save($fs); $fs.Close()
        }
        $wyn += 'ustawienia: OK (10 stron)'
        try {   # v23.1: zakładki – zmiana zaznaczenia w nawigacji przełącza stronę; element nawigacji musi przyjmować fokus (inaczej klik nie zaznacza)
            foreach ($n in 'Ogolne', 'Gra', 'Wzorzec', 'System', 'Pow', 'Prog', 'Dzwiek', 'Diag', 'Dodatki', 'Info') { $ui.FindName('Str_' + $n).Visibility = $(if ($n -eq 'Ogolne') { 'Visible' } else { 'Collapsed' }) }
            $ui.FindName('Nav').SelectedIndex = 0; $ui.FindName('Nav').SelectedIndex = 4
            $navF = @($ui.FindResource('NavItem').Setters | Where-Object { $_.Property -and $_.Property.Name -eq 'Focusable' -and -not $_.Value }).Count
            $navI = @($ui.FindName('Nav').Items | Where-Object { -not $_.Focusable }).Count
            $wyn += 'ustawienia: zakładki – po wyborze Powiadomień widać ' + (@('Ogolne', 'Gra', 'Wzorzec', 'System', 'Pow', 'Prog', 'Dzwiek', 'Diag', 'Dodatki', 'Info') | Where-Object { $ui.FindName('Str_' + $_).Visibility -eq 'Visible' }) + ' · elementy nawigacji przyjmują fokus: ' + (-not $navF -and -not $navI)
        } catch { $wyn += 'ustawienia: zakładki – ' + $_.Exception.Message }
        try {   # v24 (1.24.0): klikalność – każda kontrolka na każdej stronie: włączona i trafiona testem trafienia w swoim środku (nic jej nie zasłania)
            $typy = @([System.Windows.Controls.Primitives.ButtonBase], [System.Windows.Controls.ComboBox], [System.Windows.Controls.TextBox], [System.Windows.Controls.ListBoxItem])
            $zbierz = { param($o, $l) foreach ($c in @([System.Windows.LogicalTreeHelper]::GetChildren($o))) { if (-not ($c -is [System.Windows.DependencyObject])) { continue }; if ($c -is [System.Windows.UIElement] -and $c.Visibility -ne 'Visible') { continue }
                foreach ($ty in $typy) { if ($c -is $ty) { [void]$l.Add($c); break } }; & $zbierz $c $l } }
            $opisK = { param($c) if ($c.Name) { $c.Name } elseif ($c.Content -is [string]) { [string]$c.Content } elseif ($c.Tag -and $c.Tag.nazwa) { [string]$c.Tag.nazwa } else { $c.GetType().Name } }
            $filtrK = [System.Windows.Media.HitTestFilterCallback]{ param($o) if ($o -is [System.Windows.UIElement] -and ($o.Visibility -ne 'Visible' -or -not $o.IsHitTestVisible)) { return [System.Windows.Media.HitTestFilterBehavior]::ContinueSkipSelfAndChildren }; return [System.Windows.Media.HitTestFilterBehavior]::Continue }
            $wynikK = [System.Windows.Media.HitTestResultCallback]{ param($r) $script:hitV = $r.VisualHit; return [System.Windows.Media.HitTestResultBehavior]::Stop }
            $diagK = @(); $trS = $ui.FindName('Tresc'); $nK = 0; $nPoza = 0; $zasl = New-Object System.Collections.Generic.List[string]; $wylK = New-Object System.Collections.Generic.List[string]
            $stron = @('Ogolne', 'Gra', 'Wzorzec', 'System', 'Pow', 'Prog', 'Dzwiek', 'Diag', 'Dodatki', 'Info'); $nav = $ui.FindName('Nav')
            foreach ($str in $stron) {
                foreach ($it in $nav.Items) { if ([string]$it.Tag -eq $str) { $it.IsSelected = $true } }
                $tl.UpdateLayout()
                $lst = New-Object System.Collections.ArrayList; & $zbierz ($ui.FindName('Str_' + $str)) $lst
                if ($str -eq 'Ogolne') { foreach ($nm in 'ZamknijX', 'Szukaj', 'Anuluj', 'Zapisz') { [void]$lst.Add($ui.FindName($nm)) }; foreach ($it in $nav.Items) { [void]$lst.Add($it) } }
                foreach ($c in $lst) {
                    if (-not $c -or $c.ActualWidth -le 0) { continue }
                    $nK++; $nmK = & $opisK $c
                    if (-not $c.IsEnabled) { $wylK.Add($nmK); continue }
                    $wTresci = $false; $v = $c; while ($v) { if ($v -eq $trS) { $wTresci = $true; break }; $v = [System.Windows.Media.VisualTreeHelper]::GetParent($v) }
                    if ($wTresci) { $c.BringIntoView(); $tl.UpdateLayout() }
                    $pt = $c.TranslatePoint((New-Object System.Windows.Point(($c.ActualWidth / 2), ($c.ActualHeight / 2))), $tl)
                    if ($wTresci) { $p0 = $trS.TranslatePoint((New-Object System.Windows.Point(0, 0)), $tl); if ($pt.Y -lt $p0.Y -or $pt.Y -gt ($p0.Y + $trS.ViewportHeight) -or $pt.X -gt ($p0.X + $trS.ViewportWidth)) { $nPoza++; continue } }
                    # jak w oknie: ukryte i zwinięte elementy (oraz IsHitTestVisible = False) nie łapią kliknięć – bez filtra test trafienia widzi stare strony
                    $script:hitV = $null; [System.Windows.Media.VisualTreeHelper]::HitTest($tl, $filtrK, $wynikK, (New-Object System.Windows.Media.PointHitTestParameters($pt))); $v = $script:hitV; $v0 = $v
                    while ($v -and $v -ne $c) { $v = [System.Windows.Media.VisualTreeHelper]::GetParent($v) }
                    if (-not $v) { $zasl.Add($str + ':' + $nmK)
                        if ($zasl.Count -le 2) { $an = @(); $q = $v0; while ($q -and $an.Count -lt 6) { $an += ($q.GetType().Name + $(if ($q.Name) { '#' + $q.Name } else { '' })); $q = [System.Windows.Media.VisualTreeHelper]::GetParent($q) }
                            $diagK += ($nmK + ' @' + [int]$pt.X + ',' + [int]$pt.Y + ' trafia: ' + $(if ($v0) { $an -join ' < ' } else { 'nic' })) } }
                }
            }
            $nav.SelectedIndex = 0; $tl.UpdateLayout()
            $wyn += ('ustawienia – klikalność: ' + $nK + ' kontrolek na ' + $stron.Count + ' stronach · zasłonięte: ' + $(if ($zasl.Count) { ($zasl | Select-Object -First 8) -join ', ' } else { 'brak' }) + ' · wyłączone: ' + $(if ($wylK.Count) { ($wylK | Select-Object -First 8) -join ', ' } else { 'brak' }) + ' · poza widokiem: ' + $nPoza + $(if ($diagK.Count) { ' · diagnoza: ' + ($diagK -join ' | ') } else { '' }))
        } catch { $wyn += 'ustawienia – klikalność: błąd ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber }
        try { $wyn += ('ustawienia gry: ' + $(if ($script:uiWz) { $script:uiWz.Count } else { 0 }) + ' wierszy · jedna wartość do wyboru: ' + ((@($script:uiWz | Where-Object { $_.cb.Items.Count -lt 2 }) | ForEach-Object { $_.k }) -join ', ') + ' · system: ' + $ui.FindName('SysStan').Text + ' · strażnik: ' + $ui.FindName('SysStraznik').Text) } catch { $wyn += 'ustawienia gry: ' + $_.Exception.Message }   # v21
        $mA = [System.Diagnostics.Process]::GetCurrentProcess().PrivateMemorySize64   # v8.1: pamięć zwolniona po zamknięciu Ustawień
        $script:uiUst = $null; $script:uiKroki = @{}; $script:uiProg = $null; $ui = $null; try { [System.Runtime.GCSettings]::LargeObjectHeapCompactionMode = 'CompactOnce' } catch {}; Clear-Pamiec
        $wyn += ('ustawienia: pamięć po zamknięciu {0:N0} → {1:N0} MB' -f ($mA / 1MB), ([System.Diagnostics.Process]::GetCurrentProcess().PrivateMemorySize64 / 1MB))
    } catch { $wyn += 'ustawienia: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber }
    try { $script:CodPodgladModel = { Get-PodgladZasobnika }; [void](Initialize-PodgladNat); [CodGm.Podglad]::StartPing($null); [void](Get-PodgladZasobnika); Start-Sleep -Milliseconds 1200; Show-CodPodglad -RenderTo (Join-Path $TestOut 'podglad.png'); $wyn += 'podgląd: OK'
          $sw = [Diagnostics.Stopwatch]::StartNew(); $c0 = [System.Diagnostics.Process]::GetCurrentProcess().TotalProcessorTime   # v6: koszt odświeżenia podglądu (co 1 s przy najechaniu)
          for ($i = 0; $i -lt 10; $i++) { $mP = & $script:CodPodgladModel; $tr = New-CodPodgladTresc $mP; $tr.Measure([System.Windows.Size]::new(272, [double]::PositiveInfinity)) }
          $c1 = [System.Diagnostics.Process]::GetCurrentProcess().TotalProcessorTime; $wyn += ('podgląd: odświeżenie {0:N0} ms (CPU {1:N0} ms) – przy najechaniu ok. {2:N1}% jednego rdzenia' -f ($sw.ElapsedMilliseconds / 10), (($c1 - $c0).TotalMilliseconds / 10), (($c1 - $c0).TotalMilliseconds / 10 / 10)) } catch { $wyn += 'podgląd: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber }
    try { $wyn += 'programy z oknem: ' + ((Get-OknaProgramow | ForEach-Object { "$($_.nazwa) ($($_.proces))" }) -join ', ') } catch {}
    if ($script:oknoOk) {   # v43: strony głównego okna do PNG; Autopilot – stan przykładowy na prawdziwych meczach, plik stanu tylko w folderze testu
        try {
            $apPath = Join-Path $TestOut 'autopilot.json'; Remove-Item $apPath -Force -ErrorAction SilentlyContinue; $bl0 = $Error.Count
            $st0 = @('Start', 'Autopilot', 'Raport', 'Diagnoza', 'Ustawienia' | ForEach-Object { $_ + ' ' + (Save-OkPodglad $_ (Join-Path $TestOut ('okno_' + $_.ToLower() + '.png'))) })
            $pl4 = @(Read-MeczeHistoria | ForEach-Object { $_.plik } | Select-Object -Unique | Select-Object -Last 4); $sT = Get-Autopilot; $sT.wl = $true; $sT.zgoda = (Get-Date).ToString('s'); $kT = @(Get-ApKolejka 1)
            if (-not $kT.Count) { $kT = @([pscustomobject]@{ id = 'czasteczki'; nazwa = 'Cząsteczki: low → medium'; kierunek = 'ladniej'; zmiany = @([pscustomobject]@{ k = 'ParticleQuality@0'; a = 'low'; b = 'medium' }) }) }
            $iT = 0; $sT.test = [pscustomobject]@{ id = $kT[0].id; nazwa = $kT[0].nazwa; kierunek = $kT[0].kierunek; zmiany = @($kT[0].zmiany); start = (Get-Date).ToString('s'); kopia = ''; wersje = ''; sesje = @($pl4 | ForEach-Object { $iT++; [pscustomobject]@{ plik = $_; war = $(if ($iT % 2) { 'A' } else { 'B' }) } }) }; Save-Autopilot $sT
            $st0 += @('Start', 'Autopilot' | ForEach-Object { $_ + '+test ' + (Save-OkPodglad $_ (Join-Path $TestOut ('okno_' + $_.ToLower() + '_test.png'))) })
            Show-CodPanel -Model (Get-PanelGotowoscModel) -Przyciski (Get-PrzyciskiGotowosci) -RenderTo (Join-Path $TestOut 'panel_autopilot.png')
            # prawdziwe okno (poza ekranem): otwarcie, zmiana stron w tym samym oknie, zamknięcie, pusta gotowość tuż po starcie
            $script:okTest = $true; $gotT = $script:got; $script:got = $null; $pompa = { param($ms) $sw1 = [Diagnostics.Stopwatch]::StartNew(); while ($sw1.ElapsedMilliseconds -lt $ms) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 5 } }
            $sw1 = [Diagnostics.Stopwatch]::StartNew(); Show-Okno 'Start'; $czO = @("otwarcie $($sw1.ElapsedMilliseconds)"); $w1 = $script:okno.win; & $pompa 2600; $script:got = $gotT
            foreach ($sO in 'Autopilot', 'Raport', 'Diagnoza', 'Ustawienia', 'Start') { $sw1 = [Diagnostics.Stopwatch]::StartNew(); $script:okno.rama.FindName('N' + $sO).IsChecked = $true; $czO += "$sO $($sw1.ElapsedMilliseconds)" + $(if ($script:okno.strona -ne $sO) { ' NIE' } else { '' }); & $pompa 120 }
            Show-Okno 'Raport'; $toSamo = [object]::ReferenceEquals($w1, $script:okno.win); $wid = $w1.IsVisible; $script:okno.rama.FindName('X').RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent))); & $pompa 100
            $wyn += 'okno na żywo (ms): ' + ($czO -join ' · ') + " · jedno okno $toSamo · widoczne $wid · zamknięte $($null -eq $script:okno -and $null -eq $script:ui)"; $script:okTest = $false
            # v43.2: klikanie ikony w prawdziwej pętli programu (panel i okno na ekranie przez kilka sekund) – program ma to przeżyć w każdym tempie
            $bl1 = $script:bledyOkien; $script:okTest = $true; $script:klikWyn = @(); $script:tAkcja.add_Tick({ Invoke-TickAkcja }); $script:klikPlan = New-Object System.Collections.Queue
            foreach ($sc in @(@('dwuklik', 0, 120, 2), @('wolny dwuklik', 0, 380, 2), @('dwuklik w ruchu', 0, 520, 2), @('klik i klik', 0, 700, 1), @('dwuklik przy oknie', 0, 150, 3))) { $script:klikPlan.Enqueue($sc) }
            $script:klikNr = $null; $script:klikSw = [Diagnostics.Stopwatch]::StartNew(); $script:klikEt = 0; $tS = New-Object System.Windows.Forms.Timer; $tS.Interval = 15
            $tS.add_Tick({ param($s2, $e2)
                if (-not $script:klikNr) { if (-not $script:klikPlan.Count) { $s2.Stop(); $z = New-Object System.Windows.Threading.DispatcherTimer; $z.Interval = [TimeSpan]::FromMilliseconds(20); $z.add_Tick({ param($s3, $e3) $s3.Stop(); $nic = $null; $nic.Brak() }); $z.Start(); $k9 = New-Object System.Windows.Forms.Timer; $k9.Interval = 400; $k9.add_Tick({ param($s4, $e4) $s4.Stop(); [System.Windows.Forms.Application]::ExitThread() }); $k9.Start(); return }; $script:klikNr = $script:klikPlan.Dequeue(); $script:klikEt = 0; $script:klikSw.Restart(); $script:dwuklik = $null }
                $n = $script:klikNr; $ms = $script:klikSw.ElapsedMilliseconds
                if ($script:klikEt -eq 0) { $script:klikEt = 1; Invoke-KlikIkony }
                elseif ($script:klikEt -eq 1 -and $ms -ge $n[2]) { $script:klikEt = 2; if ($n[3] -eq 1) { Invoke-KlikIkony } else { Invoke-DwuklikIkony } }
                elseif ($script:klikEt -eq 2 -and $ms -ge $n[2] + 2300) {
                    $okO = [bool]$script:okno; $okP = [bool]$script:CodPanelZamknij; $script:klikWyn += ($n[0] + ' ' + $(if ($okO) { 'okno' } elseif ($okP) { 'panel' } else { 'nic' })); if ($okP) { [void](Close-CodPanel) }; if ($n[0] -ne 'dwuklik w ruchu') { Hide-Okno }; $script:klikNr = $null } })
            $tS.Start(); $petla = 'tak'; try { [System.Windows.Forms.Application]::Run() } catch { $petla = 'PRZERWANA: ' + $_.Exception.Message }
            Hide-Okno; $script:okTest = $false; $bl2 = $script:bledyOkien - $bl1; if ($bl2 -eq 1) { $Error.Clear(); $bl0 = 0 }   # jeden błąd celowy (ochrona)
            $wyn += 'klikanie ikony: ' + ($script:klikWyn -join ' · ') + " · pętla $petla · złapane błędy $bl2"
            $wyn += 'okno: ' + ($st0 -join ' · ') + ' · błędy ' + ($Error.Count - $bl0); for ($iE = 0; $iE -lt [Math]::Min(6, $Error.Count - $bl0); $iE++) { $wyn += '  okno – ' + $Error[$iE].Exception.Message + ' @ ' + $Error[$iE].InvocationInfo.ScriptName + ':' + $Error[$iE].InvocationInfo.ScriptLineNumber }
        } catch { $wyn += 'okno: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber }
    }
    [IO.File]::WriteAllLines((Join-Path $TestOut 'zasobnik_test.txt'), [string[]]$wyn, $utf8)
    try { Save-TrBrak (Join-Path $TestOut 'brak_tlumaczenia.txt') } catch {}   # v11: teksty bez tłumaczenia (test języka)
    $wyn
    exit
}

# =====================================================================================================
# Pętla główna
# =====================================================================================================
# v5: podgląd parametrów po najechaniu na ikonę (jak w Legion Toolkit)
if ($script:panelOk) { try { [void](Initialize-PanelChroma) } catch {} }   # v36: raz do DLL, żeby pierwszy panel otworzył się od razu
if ($script:panelOk) { try { Register-CodPodglad $tray { Get-PodgladZasobnika } } catch { LogZ ('Podgląd ikony: ' + $_.Exception.Message) } }
if (Test-IkonaTrybuGry) { Set-IkonaProgramu $false } else { $tray.Visible = $true }   # v17: start w trakcie trybu gry – bez drugiej ikony
Update-WidzetSkorka   # v20
Update-MenuAkt   # v9: „Zainstaluj …” od razu, gdy poprzednie sprawdzenie znalazło nowszą wersję
LogZ ('START COD Godmode przy zegarze' + $(if ($Autostart) { ' (start Windows)' } else { '' }) + $(if ($TestDolacz) { ' – TEST dołączania (bez uruchamiania trybu gry)' } else { '' }))
foreach ($x in @(Get-Process -Name $codNames -ErrorAction SilentlyContinue)) { if ($x.MainWindowHandle -eq [IntPtr]::Zero) { $script:znane[[int]$x.Id] = $true } }   # pozostałości bez okna – nie gra
$script:koniec = $false; $script:startZ = Get-Date; $script:tTydz = [datetime]::MinValue
Clear-Pamiec
$script:tStan = [datetime]::MinValue; $script:tPow = [datetime]::MinValue; $script:tPoprz = Get-Date; $script:tDiag = Get-Date
$script:wTicku = $false; $script:bladTick = ''; $script:kopieZrobione = $false
# v4: praca co 1 s z zegara WinForms (to samo, co wcześniej robiła pętla co 200 ms); okna i menu obsługuje natywna pętla komunikatów
function Invoke-TickGlowny {
    $teraz = Get-Date
    if (($teraz - $script:tPoprz).TotalSeconds -gt 90) { $script:ostSpr = $teraz.AddMinutes(-19); LogZ 'Wybudzenie / przerwa w pracy systemu – gotowość sprawdzę ponownie' }   # po uśpieniu
    $script:tPoprz = $teraz
    if (($teraz - $script:tStan).TotalSeconds -ge $(if ($script:sesja) { 5 } else { 3 })) { $script:tStan = $teraz; Update-StanGry }
    if (-not $script:balonUkryj -and -not $script:koniec) { Set-IkonaProgramu (-not ($script:sesja -or (Test-IkonaTrybuGry))) }   # v17: jedna ikona przy zegarze (co 1 s)
    if (($teraz - $script:tPow).TotalSeconds -ge 2) {
        $script:tPow = $teraz; Show-PowiadomieniaZKolejki; Test-RaportGotowy
        if ($script:toasty.Count) { Receive-KlikniecieToast }   # v3
        try { Receive-AkcjaKlik } catch {}   # v23: kliknięcie w powiadomienie (skrót .lnk)
        if ($script:naprawSpr -or $script:naprawProc) { try { Receive-Naprawa } catch {} }   # v6: naprawa skończona po zamknięciu panelu
        if ($script:statOk) { try { Receive-PomocnikWyniki } catch {}; try { Test-PomocnikPoInstalacji } catch {} }   # v21: odpowiedzi pomocnika systemowego; v23: konfiguracja po włączeniu
        if ($script:statOk -and -not $script:pomSpr -and ($teraz - $script:startZ).TotalSeconds -ge 60 -and -not $script:sesja -and -not $script:graDziala) {   # v21: przerwana sesja zostawiła zmiany na czas gry
            $script:pomSpr = $true
            try {   # v40: sesja przerwana wyłączeniem komputera – sprząta i zapisuje ją strażnik (ten sam co po awarii trybu gry)
                if (Test-Path $stanPath) { $stP = [IO.File]::ReadAllText($stanPath) | ConvertFrom-Json; $ppS = $null; try { $ppS = Get-CimInstance Win32_Process -Filter "ProcessId=$([int]$stP.pid)" -ErrorAction Stop } catch {}
                    if ([int]$stP.pid -and -not ($ppS -and [string]$ppS.CommandLine -match 'Graj_COD\.ps1')) { LogZ 'Poprzednia sesja przerwana (wyłączenie komputera) – strażnik sprząta i zapisuje ją'; Start-Process "$env:SystemRoot\System32\conhost.exe" -ArgumentList '--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + (Join-Path $PSScriptRoot 'Straznik_COD.ps1') + '"'), '-GlownyPid', [string][int]$stP.pid, '-PoStarcie' } }
            } catch { LogZ ('Przerwana sesja: ' + $_.Exception.Message) }
            try { $psS = Get-PomocnikStan; if ($psS -and $psS.sesja -and $psS.sesja.aktywna -and -not (Test-Path (Join-Path $PSScriptRoot 'Graj_COD.stan.json'))) { LogZ 'Pomocnik: zmiany na czas gry zostały po przerwanej sesji – przywracam'; [void](Stop-PomocnikSesja) } } catch {}
        }
        if ($script:akt.bg) { [void](Receive-AktZadanie) }   # v9: aktualizacje
        elseif ($script:akt.ponow -and $teraz -ge $script:akt.ponow) { $script:akt.ponow = $null; $script:akt.ost = [datetime]::MinValue; if (-not (Start-AktZadanie 'sprawdz')) { $script:akt.instaluj = $false; $script:akt.oczek = $null } }   # v31: ponowne sprawdzenie po sygnale
        Receive-AktFlaga
        if ($script:widzetWl) { Receive-WidzetAkcja; if (($teraz - $script:tWidzet).TotalSeconds -ge 5) { $script:tWidzet = $teraz; Save-Widzet } }   # v19
        if (-not $script:sesja -and -not $script:graDziala -and ($teraz - $script:tTestAB).TotalSeconds -ge 30) { $script:tTestAB = $teraz; try { Test-WynikTestuAB } catch {} }   # v18
        if (-not $script:akt.wynikSpr -and ($teraz - $script:startZ).TotalSeconds -ge 4) { Show-AktWynikInstalacji }
        if ($script:akt.gotowa) {
            if ($script:sesja -or $script:graDziala) { if (-not $script:akt.czekaInfo) { $script:akt.czekaInfo = $true; LogZ 'Aktualizacje: instalacja po zamknięciu gry'; Show-Balon ('COD Godmode ' + $script:akt.info.wersja + ' pobrany') 'Zainstaluję go sam po zamknięciu gry.' 'info' '' 'programinfo' } }
            else { Invoke-AktInstalator }
        }
        if (($teraz - $script:tTydz).TotalMinutes -ge 5 -and ($teraz - $script:startZ).TotalSeconds -ge 60) { $script:tTydz = $teraz; Test-Tydzien }   # v3
        if (($teraz - $script:tBench).TotalSeconds -ge 10 -and -not $script:bg -and -not $script:sesja -and -not $script:graDziala) { $script:tBench = $teraz; try { if (Update-BenchGotowosci) { Update-PoSprawdzeniu } } catch {} }   # v13
        if ($script:balonUkryj -and $teraz -gt $script:balonUkryj) { $script:balonUkryj = $null; if ($script:sesja -or (Test-IkonaTrybuGry)) { Set-IkonaProgramu $false } }   # v17
    }
    if (Receive-Sprawdzenie) {   # v4: po sprawdzeniu – raz na uruchomienie porządek w kopiach zapasowych
        if (-not $script:kopieZrobione -and -not $script:sesja -and -not $script:graDziala -and $script:statOk) {
            $script:kopieZrobione = $true; $nK = 0; $ileK = 5; try { $ileK = [Math]::Max(2, [int](Get-UstawieniaTrybu).kopieIle) } catch {}; try { $nK = Invoke-PorzadekKopii $ileK } catch {}
            if ($nK) { LogZ ("Kopie zapasowe: $nK starszych wersji przeniesionych do _kopie_zapasowe\archiwum_kopii.zip (zostaje $ileK najnowszych każdego pliku)") }
        }
    }
    if (-not $script:bg -and -not $script:sesja -and -not $script:graDziala -and ($teraz - $script:startZ).TotalSeconds -ge 45 -and ($teraz - $script:ostSpr).TotalMinutes -ge $(if (Test-UwagiPrzejsciowe) { 2 } else { 20 })) { Start-Sprawdzenie }   # v21: uwagi przejściowe – co 2 min
    if ($script:aktAuto -and -not $script:akt.bg -and -not $script:bg -and -not $script:sesja -and -not $script:graDziala -and ($teraz - $script:startZ).TotalSeconds -ge 120 -and ($teraz - $script:akt.ost).TotalHours -ge 24) { [void](Start-AktZadanie 'sprawdz') }   # v9: przy starcie (po 2 min) i co 24 h
    if ($script:akt.nowa -and -not $script:akt.bg -and ($teraz - $script:tTydz).TotalSeconds -lt 2) { Show-AktPowiadomienie }   # v9: przypomnienie raz na dobę (co 5 min sprawdzane razem z tygodniem)
    if (-not $script:przeliczZrobione -and -not $script:sesja -and -not $script:graDziala -and ($teraz - $script:startZ).TotalSeconds -ge 90) {   # v34: raz po zmianie podziału na mecze
        $script:przeliczZrobione = $true; $znP = Join-Path $godmodeLocal 'mecze_v42.txt'
        if (-not (Test-Path $znP) -and (Test-Path (Join-Path $PSScriptRoot 'historia_meczow.csv'))) {
            try {
                $cmdP = "& '" + (Join-Path $PSScriptRoot 'Raport_COD.ps1').Replace("'", "''") + "' -PrzeliczMecze -Znacznik '" + $znP.Replace("'", "''") + "'"
                [void](Start-Process conhost.exe -ArgumentList @('--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', ('"' + $cmdP + '"')) -WindowStyle Hidden -PassThru)
                LogZ 'Historia meczów: przeliczam w tle (nowy podział na mecze) – wynik w Graj_COD.log'
            } catch { LogZ ('Historia meczów (przeliczenie): ' + $_.Exception.Message) }
        }
    }
    if ($script:statOk -and ($teraz - $script:tDiag).TotalMinutes -ge 5) { $script:tDiag = $teraz; try { Save-BledyCiche 'ikona przy zegarze' } catch {} }   # v4
}
function Write-BladZegara($E) {   # ten sam błąd zapisany raz (zegar wywołuje się co sekundę)
    $m = 'BŁĄD (zegar): ' + $E.Exception.Message + ' @ ' + $E.InvocationInfo.ScriptLineNumber
    if ($m -ne $script:bladTick) { $script:bladTick = $m; LogZ $m }
}
$script:tGlowny = New-Object System.Windows.Forms.Timer; $script:tGlowny.Interval = 1000
$script:tGlowny.add_Tick({
    if ($script:wTicku) { return }   # trwa akcja (panel, ustawienia) – jak dawniej pętla czeka
    $script:wTicku = $true
    try { Invoke-TickGlowny } catch { Write-BladZegara $_ } finally { $script:wTicku = $false }
    if ($script:koniec) { [System.Windows.Forms.Application]::ExitThread() }
})
$script:tAkcja.add_Tick({ Invoke-TickAkcja })
try {
    $script:tGlowny.Start(); try { Initialize-OchronaOkien } catch {}
    for ($proba = 1; $proba -le 10; $proba++) {   # v43.2: nieobsłużony błąd nie zamyka programu – wpis w dzienniku i pętla rusza dalej
        try { [System.Windows.Forms.Application]::Run(); break }
        catch { if ($script:koniec) { break }; LogZ ('Błąd obsłużony (' + $proba + ', program działa dalej): ' + $_.Exception.Message); $script:wTicku = $false; try { $script:tGlowny.Start() } catch {} }
    }
} catch { LogZ ('BŁĄD: ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.ScriptLineNumber) }
finally {
    try { $script:tGlowny.Stop(); $script:tGlowny.Dispose(); $script:tAkcja.Stop(); $script:tAkcja.Dispose() } catch {}
    try { if ($script:statOk) { Save-BledyCiche 'ikona przy zegarze (koniec)' } } catch {}
    try { Hide-CodPodglad } catch {}
    try { $tray.Visible = $false; $tray.Dispose() } catch {}
    try { if ($script:widzetWl) { Save-Widzet -Wylaczony } } catch {}   # v19: widżet – „COD Godmode nie działa”
    try { if ($script:schowany) { $script:schowany.Dispose() } } catch {}   # v17
    try { if ($script:bg) { $script:bg.ps.Stop(); $script:bg.ps.Dispose(); $script:bg.rs.Dispose() } } catch {}
    try { if ($script:akt.bg) { $script:akt.bg.ps.Stop(); $script:akt.bg.ps.Dispose(); $script:akt.bg.rs.Dispose() } } catch {}
    try { if ($script:mutex) { $script:mutex.ReleaseMutex(); $script:mutex.Dispose() } } catch {}
    LogZ 'KONIEC COD Godmode przy zegarze'
}
