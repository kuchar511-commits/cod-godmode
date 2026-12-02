# COD Godmode

**EN** · Game mode, overlay and performance tracker for Call of Duty (Steam: Call of Duty HQ – Modern Warfare / Warzone) on Windows. Interface in **English** and **Polish**.
**PL** · Tryb gry, nakładka i tracker wydajności dla Call of Duty (Steam: Call of Duty HQ) na Windows. Interfejs **po polsku** i **po angielsku**. *Opis po polsku niżej.*

<p align="center"><img src="docs/panel_gotowosc.png" width="380" alt="Ready to play panel"> <img src="docs/panel_koniec.png" width="380" alt="Session ended panel"></p>

## Download

Latest installer: **[Releases → COD_Godmode_Setup.exe](https://github.com/kuchar511-commits/cod-godmode/releases/latest)**

The installer is not code-signed yet, so Windows SmartScreen may warn – choose **More info → Run anyway**. The SHA-256 of each file is on the release page. No administrator rights are needed (except one prompt for frame measurement – PresentMon). New versions are offered automatically with an **Install** button.

## What it does

- **Tray icon – Ready to play:** game settings vs. your saved template, driver, ping, Windows Update, game update, power; one-click fixes.
- **Game mode:** launches the game through Steam, pauses OneDrive and other apps you choose for the session, restores everything after the game. A game started from Steam is detected automatically.
- **Tracker:** FPS, 1% lows, stutters, real frames with frame generation, PC latency (Reflex), time at your FPS cap, GPU, CPU, ping; light and heavy matches.
- **Session report (offline HTML):** sessions, weeks, hour map, driver comparison (A/B), game stability, benchmarks.
- **Windows notifications** with buttons, and **automatic updates** from this page.
- **Optional:** Lenovo Legion Toolkit (Legion power mode, fans) and Starlink (dish statistics) – shown only if you have them.

## Requirements

- Windows 10 or 11 (64-bit), PowerShell 5.1 (built in).
- Call of Duty on **Steam** (Call of Duty HQ). Battle.net is not supported.
- Full GPU data (temperature, power, clock, latency) – NVIDIA GPU. Other GPUs: frames and network work.

## Safety and privacy

- **Nothing is injected into the game.** The game process is never opened or closed – it is detected only by process name and window. Frames are measured by PresentMon (Intel) from Windows events. Use at your own risk.
- All data stays on your PC. The app goes online only to measure ping and to check this page for a new release.

---

## Po polsku

**Pobieranie:** [Releases → COD_Godmode_Setup.exe](https://github.com/kuchar511-commits/cod-godmode/releases/latest). Instalator nie jest jeszcze podpisany cyfrowo – przy ostrzeżeniu SmartScreen wybierz **Więcej informacji → Uruchom mimo to**. Instalacja bez uprawnień administratora (poza jednorazową zgodą na pomiar klatek). Kolejne wersje program proponuje sam – przycisk **Zainstaluj**.

**Co robi:** ikona przy zegarze z „Gotowością do gry” (ustawienia gry względem wzorca, sterownik, ping, Windows Update, aktualizacja gry, zasilanie, naprawa jednym kliknięciem); tryb gry (start przez Steam, wstrzymanie OneDrive i wybranych programów na czas gry); tracker klatek, przycięć, opóźnienia PC, karty, procesora i pingu; raport sesji HTML offline; powiadomienia Windows z przyciskami; automatyczne aktualizacje. Lenovo Legion Toolkit i Starlink – opcjonalnie, tylko jeśli je masz.

**Wymagania:** Windows 10/11 64-bit; Call of Duty ze **Steama** (Battle.net nieobsługiwany); pełne dane karty – NVIDIA.

**Bezpieczeństwo i prywatność:** nic nie jest wstrzykiwane do gry, proces gry nie jest otwierany ani zamykany. Dane zostają na komputerze; internet tylko do pomiaru pingu i sprawdzenia nowego wydania.

## License / Licencja

[MIT](LICENSE). Third-party components: see [NOTICE.md](NOTICE.md).
COD Godmode is not affiliated with Activision, Call of Duty, Lenovo, NVIDIA or Starlink.
