# COD Godmode

**PL** · Tryb gry, nakładka i tracker wydajności dla Call of Duty (Steam: Call of Duty HQ – Modern Warfare / Warzone) na Windows.
**EN** · Game mode, overlay and performance tracker for Call of Duty (Steam: Call of Duty HQ – Modern Warfare / Warzone) on Windows. *English below.*

> Wersja 1.15 jest jeszcze dostrojona do laptopa Lenovo Legion z kartą NVIDIA. Wersja ogólna (dowolny komputer) i interfejs po angielsku są w przygotowaniu.
> Version 1.15 is still tuned for a Lenovo Legion laptop with an NVIDIA GPU. A general version (any PC) and an English interface are in progress.

## Pobieranie

Najnowszy instalator: **[Releases → COD_Godmode_Setup.exe](https://github.com/kuchar511-commits/cod-godmode/releases/latest)**

Instalator nie jest jeszcze podpisany cyfrowo, więc Windows może pokazać „System Windows ochronił ten komputer”. Kliknij **Więcej informacji → Uruchom mimo to**. Sumę SHA-256 pliku pokazuje strona wydania.

Instalacja nie wymaga uprawnień administratora (wyjątek: jednorazowa zgoda na pomiar klatek – PresentMon). Kolejne wersje program pobiera sam: powiadomienie z przyciskiem **Zainstaluj**.

## Wymagania

- Windows 10 albo 11 (64-bit), PowerShell 5.1 (jest w systemie).
- Call of Duty ze **Steama** (Call of Duty HQ). Wersja z Battle.net nie jest obsługiwana.
- Pełne dane karty graficznej (temperatura, moc, zegar) – karta NVIDIA.

## Co robi

- **Ikona przy zegarze** – panel „Gotowość do gry”: ustawienia gry zgodne z Twoim wzorcem, sterownik, ping, Windows Update, aktualizacja gry; przy uwagach przycisk naprawy.
- **Tryb gry** – uruchamia grę przez Steam, na czas gry wstrzymuje synchronizację (OneDrive i inne wybrane programy) i przywraca wszystko po grze. Grę uruchomioną prosto ze Steama wykrywa sam.
- **Tracker** – klatki (średnia, 1% low, przycięcia), opóźnienie PC (Reflex), karta graficzna, procesor, ping; mecze lekkie i ciężkie.
- **Raport sesji (HTML, offline)** – sesje, tygodnie, mapa godzin, porównanie sterowników, stabilność gry, benchmarki.
- **Powiadomienia Windows** – raport gotowy, nowy sterownik, aktualizacja gry, podsumowanie tygodnia, nowa wersja programu.

## Bezpieczeństwo i prywatność

- **Nic nie jest wstrzykiwane do gry.** Proces gry nie jest otwierany ani zamykany – gra jest wykrywana tylko po nazwie procesu i oknie. Mimo to używasz programu na własną odpowiedzialność.
- Wszystkie dane (historia sesji, raporty, ustawienia) zostają na Twoim komputerze. Program łączy się z internetem tylko po to, by zmierzyć ping i sprawdzić nowe wydanie na GitHubie.

---

## English

**Download:** [Releases → COD_Godmode_Setup.exe](https://github.com/kuchar511-commits/cod-godmode/releases/latest). The installer is not code-signed yet, so Windows SmartScreen may warn – choose **More info → Run anyway**. The SHA-256 of each file is shown on the release page. No admin rights needed (except a one-time consent for frame-time measurement via PresentMon). New versions are offered automatically with an **Install** button.

**Requirements:** Windows 10/11 64-bit; Call of Duty on **Steam** (Call of Duty HQ – Battle.net is not supported); full GPU telemetry needs an NVIDIA GPU.

**What it does:** a tray icon with a "ready to play" check (game settings vs. your saved template, driver, ping, Windows Update, game update, one-click fixes); a game mode that launches the game through Steam and pauses syncing apps for the session; a tracker for FPS, 1% lows, stutters, PC latency (Reflex), GPU, CPU and ping; an offline HTML session report; Windows notifications.

**Safety and privacy:** nothing is injected into the game; the game process is never opened or closed – it is detected only by process name and window. Use at your own risk. All data stays on your PC; the app only goes online to measure ping and to check GitHub for a new release.

The interface is Polish for now; English is coming in a future version.

## Licencja / License

[MIT](LICENSE). Bundled: [PresentMon](https://github.com/GameTechDev/PresentMon) (MIT), [grpcurl](https://github.com/fullstorydev/grpcurl) (MIT).
COD Godmode is not affiliated with Activision, Call of Duty, Lenovo, NVIDIA or Starlink.
