# COD Godmode

**One click before you play – the full story after.** Free game mode, overlay and performance tracker for Call of Duty on PC (Call of Duty HQ – Modern Warfare / Warzone / Black Ops) on **Steam, Battle.net or the Xbox app / PC Game Pass**. Interface in English and Polish.

<p align="center"><img src="docs/demo.gif" width="430" alt="COD Godmode: ready check, session start, live stats, session summary"></p>

<p align="center"><b><a href="https://github.com/kuchar511-commits/cod-godmode/releases/latest">Download COD_Godmode_Setup.exe</a></b> · free · open source (MIT) · Windows 10/11 · <a href="https://kuchar511-commits.github.io/cod-godmode/">Website &amp; FAQ</a></p>

- **Before you play** – one panel checks what costs you frames or ping: game settings vs. your saved template, GPU driver, ping and packet loss, Windows Update, downloads in the background, power. One-click fixes.
- **Play** – pauses OneDrive and the apps you choose, launches the game through its launcher, restores everything when you quit.
- **During the game** – hover the tray icon for live GPU / CPU / ping; connection drops are logged with time.
- **After the game** – time at your FPS cap, real FPS with frame generation, 1% lows, stutters, PC latency (Reflex), a verdict for every match and an offline HTML report. One click on **Share** puts a picture of your session result on the clipboard.
- **Stays out of the game** – nothing is injected and the game process is never opened; frames are measured by Intel PresentMon from Windows events (use at your own risk).

**PL** · Tryb gry, nakładka i tracker wydajności dla Call of Duty na PC (Steam, Battle.net, aplikacja Xbox / PC Game Pass) – jedno kliknięcie przed grą, pełne podsumowanie po niej. Interfejs po polsku i po angielsku. *Opis po polsku niżej.*

<p align="center"><img src="docs/panel_gotowosc.png" width="300" alt="Ready to play panel"> <img src="docs/panel_live.png" width="300" alt="Live panel"> <img src="docs/podglad.png" width="260" alt="Tray icon preview"></p>

## Download

Latest installer: **[Releases → COD_Godmode_Setup.exe](https://github.com/kuchar511-commits/cod-godmode/releases/latest)** · website with FAQ: **[kuchar511-commits.github.io/cod-godmode](https://kuchar511-commits.github.io/cod-godmode/)**

The installer is not code-signed yet, so Windows SmartScreen may warn – choose **More info → Run anyway**. The SHA-256 of each file is on the release page. No administrator rights are needed (except one prompt for frame measurement – PresentMon). New versions are offered automatically with an **Install** button.

## What it does

- **Tray icon – Ready to play:** game settings vs. your saved template, driver, ping, Windows Update, game update, power; one-click fixes.
- **Game mode:** launches the game through its platform – Steam, Battle.net or the Xbox app (detected automatically, or choose in Settings → General → Game platform) – pauses OneDrive and other apps you choose for the session, restores everything after the game. A game started directly from its launcher is detected automatically.
- **Tracker:** FPS, 1% lows, stutters, real frames with frame generation, PC latency (Reflex; without Reflex – mouse to display), time at your FPS cap, GPU (NVIDIA, AMD, Intel), CPU, ping; light and heavy matches.
- **Session report (offline HTML):** sessions, weeks, hour map, driver comparison (A/B), game stability, benchmarks.
- **Share card** (since 1.20.0): the **Share** button in the end-of-session panel copies a PNG of your result to the clipboard – paste it on Discord or Reddit – and saves it in Pictures\COD Godmode. No PC name or personal data.
- **A/B settings test** (since 1.21.0): suggestions from your own matches (frame cap, DLSS mode or model), one change at a time; after 5 matches it compares time at your FPS cap, PC latency and real FPS with the 10 matches before – keep or revert with one click.
- **Desktop widget** (since 1.21.0, needs [Rainmeter](https://www.rainmeter.net/)): readiness, ping and your last session on the desktop; click for the readiness panel, **Play** starts game mode.
- **Windows notifications** with buttons, and **automatic updates** from this page.
- **Optional:** Lenovo Legion Toolkit (Legion power mode, fans) and Starlink (dish statistics) – shown only if you have them.

## Requirements

- Windows 10 or 11 (64-bit), PowerShell 5.1 (built in).
- Call of Duty (Call of Duty HQ) on **Steam**, **Battle.net** or the **Xbox app / PC Game Pass**. The game-update check before playing works with the Steam version only. With Battle.net, if the game doesn't start by itself, click **Play** in Battle.net.
- Graphics card: **NVIDIA** – full data (temperature, power, clock; PC latency with Reflex). **AMD and Intel** (since 1.19.0) – load, temperature (if the driver reports it), clock and memory read from Windows, latency from mouse / keyboard to display; no power in watts.

## Report a problem

Tray icon menu → **Report a problem…** (or Settings → About) opens a [GitHub issue form](https://github.com/kuchar511-commits/cod-godmode/issues/new?template=problem.yml) with diagnostics already filled in – versions, Windows, GPU, game platform and recent game events, without your user name, paths or network names. You review it and send it yourself (GitHub account needed). Reports from **Battle.net** and **Xbox app** players are especially welcome – those platforms are new.

## Safety and privacy

- **Nothing is injected into the game.** The game process is never opened or closed – it is detected only by process name and window. Frames are measured by PresentMon (Intel) from Windows events. Use at your own risk.
- All data stays on your PC. The app goes online only to measure ping and to check this page for a new release.

---

## Po polsku

**Pobieranie:** [Releases → COD_Godmode_Setup.exe](https://github.com/kuchar511-commits/cod-godmode/releases/latest). Instalator nie jest jeszcze podpisany cyfrowo – przy ostrzeżeniu SmartScreen wybierz **Więcej informacji → Uruchom mimo to**. Instalacja bez uprawnień administratora (poza jednorazową zgodą na pomiar klatek). Kolejne wersje program proponuje sam – przycisk **Zainstaluj**. Strona po polsku z FAQ: [kuchar511-commits.github.io/cod-godmode/pl](https://kuchar511-commits.github.io/cod-godmode/pl/).

**Co robi:** ikona przy zegarze z „Gotowością do gry” (ustawienia gry względem wzorca, sterownik, ping, Windows Update, aktualizacja gry, zasilanie, naprawa jednym kliknięciem); tryb gry (start przez Steam, Battle.net albo aplikację Xbox – wykrywane samo albo Ustawienia → Ogólne → Platforma gry; wstrzymanie OneDrive i wybranych programów na czas gry); tracker klatek, przycięć, opóźnienia PC, karty, procesora i pingu; raport sesji HTML offline; karta wyniku do udostępnienia (od 1.20.0: przycisk **Udostępnij** po grze – obrazek z wynikiem w schowku do wklejenia na Discordzie i w folderze Obrazy\COD Godmode); test A/B ustawień (od 1.21.0: jedna zmiana, po 5 meczach porównanie z 10 meczami sprzed niej – zostaw albo cofnij); widżet na pulpit dla Rainmetera (gotowość, ping, ostatnia sesja); powiadomienia Windows z przyciskami; automatyczne aktualizacje. Lenovo Legion Toolkit i Starlink – opcjonalnie, tylko jeśli je masz.

**Wymagania:** Windows 10/11 64-bit; Call of Duty ze **Steama**, z **Battle.net** albo z **aplikacji Xbox / PC Game Pass** (kontrola aktualizacji gry przed grą – tylko Steam; przy Battle.net, gdy gra sama nie ruszy, kliknij **Graj** w Battle.net); karta: **NVIDIA** – pełne dane; **AMD i Intel** (od 1.19.0) – obciążenie, temperatura (gdy sterownik ją podaje), zegar i pamięć z Windows, opóźnienie od myszy do obrazu, bez mocy w W.

**Zgłoś problem:** menu ikony przy zegarze → **Zgłoś problem…** (albo Ustawienia → O programie) otwiera [formularz na GitHubie](https://github.com/kuchar511-commits/cod-godmode/issues/new?template=problem.yml) z diagnostyką (wersje, Windows, karta, platforma gry, ostatnie zdarzenia gry – bez nazwy użytkownika, ścieżek i nazw sieci). Sprawdzasz i wysyłasz go sam (konto GitHub). Szczególnie przydadzą się zgłoszenia od graczy z **Battle.net** i **aplikacji Xbox**.

**Bezpieczeństwo i prywatność:** nic nie jest wstrzykiwane do gry, proces gry nie jest otwierany ani zamykany. Dane zostają na komputerze; internet tylko do pomiaru pingu i sprawdzenia nowego wydania.

## Source code and build · Kod źródłowy

- **Program:** PowerShell scripts in [`installer/src/program/03_Skrypty_i_narzedzia`](installer/src/program/03_Skrypty_i_narzedzia) – plain text, nothing compiled or obfuscated.
- **Installer:** NSIS script [`installer/build/COD_Godmode.nsi`](installer/build/COD_Godmode.nsi); translations generated from [`installer/build/jezyk`](installer/build/jezyk).
- **Build:** GitHub Actions ([Build installer](.github/workflows/build.yml)) builds the installer from this repository on every push. Third-party tools are downloaded from their upstream releases and verified by SHA-256: [PresentMon](https://github.com/GameTechDev/PresentMon) 2.6.0 (Intel, MIT) and [grpcurl](https://github.com/fullstorydev/grpcurl) 1.9.4 (FullStory, MIT).
- **Releases:** since 1.18.1 the installer attached to each [release](https://github.com/kuchar511-commits/cod-godmode/releases) is the one built by GitHub Actions from this repository – the release notes link the build run and give the SHA-256.
- **PL:** cały kod programu (skrypty PowerShell) i instalatora (NSIS) jest w tym repozytorium; od 1.18.1 instalator w wydaniach jest budowany przez GitHub Actions z tego kodu (w opisie wydania: link do budowania i SHA-256).

## Code signing policy

Releases are **not code-signed yet**. We are preparing to apply for free code signing for open-source projects from [SignPath Foundation](https://signpath.org). If approved, release installers will be built by GitHub Actions from this repository and signed with a certificate issued to SignPath Foundation.

- Committers and reviewers: [kuchar511-commits](https://github.com/kuchar511-commits) (Marcin)
- Approvers: [kuchar511-commits](https://github.com/kuchar511-commits) (Marcin)

**PL:** instalator nie jest jeszcze podpisany. Przygotowujemy wniosek o darmowy podpis dla projektów open source (SignPath Foundation).

## Privacy policy · Prywatność

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it, with these exceptions:

- **Update check:** reads the latest release from GitHub (api.github.com, downloads from github.com only after you click Install) at startup and once a day – can be turned off in Settings → About.
- **Network quality:** ping to public DNS servers (1.1.1.1, 8.8.8.8) to measure latency and packet loss; nothing is sent besides the ping.
- **Starlink:** the dish's local address (192.168.100.1) is pinged and, on Starlink networks, read for statistics – a private address that stays in your local network.
- **Report a problem** only opens a pre-filled form in your browser; nothing is sent unless you submit it yourself.

No telemetry, no accounts, no analytics. Session history, logs and reports stay on your PC. · Bez telemetrii i kont; historia sesji, dzienniki i raporty zostają na komputerze.

## License / Licencja

[MIT](LICENSE). Third-party components: see [NOTICE.md](NOTICE.md).
COD Godmode is not affiliated with Activision, Call of Duty, Lenovo, NVIDIA or Starlink.
