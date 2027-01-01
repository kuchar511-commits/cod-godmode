# Steadyframe

*Formerly COD Godmode.*

**Play. It tunes the rest.** Free game mode, Autopilot and performance tracker for Call of Duty on PC (Call of Duty HQ – Modern Warfare / Warzone / Black Ops) on **Steam, Battle.net or the Xbox app / PC Game Pass**. Interface in English and Polish.

<p align="center"><img src="docs/home.png" width="860" alt="Steadyframe 2.5: main window with readiness, last session, Autopilot and Diagnosis"></p>

<p align="center"><b><a href="https://github.com/kuchar511-commits/cod-godmode/releases/latest">Download Steadyframe_Setup.exe</a></b> · free · open source (MIT) · Windows 10/11 · <a href="https://kuchar511-commits.github.io/cod-godmode/">Website &amp; FAQ</a></p>

- **Before you play** – one panel checks what costs you frames or ping: game settings vs. your saved template, GPU driver, ping and packet loss, Windows Update, downloads in the background, power. One-click fixes.
- **Play** – quiets OneDrive and the apps you choose, launches the game, restores everything when you quit – also after a crash.
- **During the game** – hover the tray icon for live GPU / CPU / ping; connection drops are logged with time.
- **After the game** – time at your FPS goal, real FPS with frame generation, 1% lows, stutters in combat, PC latency, a verdict for every match and an offline HTML report. **Share** puts a picture of your result on the clipboard.
- **Autopilot** – tests one graphics change at a time on your own matches and keeps the better one; off until you turn it on.
- **Knows the mode** – tells Warzone, DMZ and multiplayer apart in every match and compares matches only within the same mode.
- **Diagnosis** – tells you whether it was the game, your connection, the GPU or Discord, whether an update made things worse, and what happened at the moments of the stutters (map streaming, disk, GPU, ping, background programs).
- **Stays out of the game** – nothing is injected and the game process is never opened; frames are measured by Intel PresentMon from Windows events, and the game mode is told from the last-used dates of the game files (use at your own risk).

**PL** · Tryb gry, Autopilot ustawień i pomiar wydajności dla Call of Duty na PC. Dawniej COD Godmode. *Opis po polsku niżej.*

<p align="center"><img src="docs/ready.png" width="290" alt="Ready to play panel"> <img src="docs/after.png" width="290" alt="After the game panel"> <img src="docs/tray.png" width="230" alt="Tray icon preview"></p>

<p align="center"><img src="docs/autopilot.png" width="860" alt="Autopilot page"></p>

<p align="center"><sub>Screenshots show sample data.</sub></p>

## New in 2.6

- **Warzone, DMZ and multiplayer separately.** The mode of every match is recognised automatically; trends, records, change verdicts and Autopilot compare like with like.

## New in 2.5

- **One program instead of scripts.** COD Godmode rebuilt in C#: the main window opens at once, the full report is ready in about a second.
- **A clear goal.** With frame generation the goal is your frame cap (e.g. 240 Hz), without it 120 FPS; every session keeps its own.
- **Safer game mode.** If the program or the PC goes down during a game, everything it paused is restored at the next start.
- **A new name and look.** Your history, settings, template and Autopilot tests move over by themselves; a backup is made first.

## Download

**[Releases → Steadyframe_Setup.exe](https://github.com/kuchar511-commits/cod-godmode/releases/latest)**. Updating from COD Godmode 2.0: click **Install** when it offers the new version, or run this installer. (`COD_Godmode_Setup.exe` on the release page is the same file – the 2.0 updater looks for that name.)

The installer is not code-signed yet, so Windows SmartScreen may warn – choose **More info → Run anyway**. The SHA-256 of each file is on the release page. No administrator rights are needed, except one prompt for frame measurement.

## Requirements

- Windows 10 or 11 (64-bit) with .NET Framework 4.8 (built into Windows 11 and current Windows 10).
- Call of Duty HQ on **Steam**, **Battle.net** or the **Xbox app / PC Game Pass**. The game-update check works with Steam only. With Battle.net, if the game doesn't start by itself, click **Play** in Battle.net.
- **NVIDIA** – full data, PC latency with Reflex. **AMD and Intel** – load, temperature (if the driver reports it), clock and memory from Windows, latency from mouse / keyboard to display; no power in watts.
- Optional, shown only if you have them: Lenovo Legion Toolkit, Starlink, [Rainmeter](https://www.rainmeter.net/) (desktop widget).

## Report a problem

Tray icon menu → **Report a problem…** opens a [GitHub form](https://github.com/kuchar511-commits/cod-godmode/issues/new?template=problem.yml) with diagnostics filled in – versions, Windows, GPU, platform and recent events, without your user name, paths or network names. You review and send it yourself. Reports from **Battle.net** and **Xbox app** players are especially welcome.

---

## Po polsku

**Pobieranie:** [Releases → Steadyframe_Setup.exe](https://github.com/kuchar511-commits/cod-godmode/releases/latest). Masz COD Godmode 2.0? Kliknij **Zainstaluj**, gdy sam zaproponuje nową wersję, albo uruchom ten instalator – historia, ustawienia, wzorzec i testy Autopilota zostają, a najpierw powstaje kopia. Instalator nie jest jeszcze podpisany cyfrowo: przy ostrzeżeniu SmartScreen wybierz **Więcej informacji → Uruchom mimo to**. Strona z FAQ: [kuchar511-commits.github.io/cod-godmode/pl](https://kuchar511-commits.github.io/cod-godmode/pl/).

**Nowe w 2.6:** program sam rozpoznaje Warzone, DMZ i multi w każdym meczu, a trendy, rekordy, oceny zmian i Autopilot porównują tylko mecze z tego samego trybu.

**Nowe w 2.5:** jeden program w C# zamiast skryptów – okno otwiera się od razu, a pełny raport jest gotowy po ok. sekundzie; cel klatek zależny od generatora (limit gry, np. 240 Hz, albo 120 FPS bez niego); po awarii programu lub komputera wszystko, co było wstrzymane na czas gry, wraca przy następnym starcie; nowa nazwa i wygląd.

**Co robi:** sprawdza komputer przed grą i naprawia uwagi jednym kliknięciem; na czas gry wycisza OneDrive i wybrane programy, a potem je przywraca; mierzy klatki, przycięcia, opóźnienie, łącze, kartę i procesor; po grze pokazuje ocenę każdego meczu i raport bez internetu; **Autopilot** (za Twoją zgodą) sprawdza jedną zmianę grafiki naraz na Twoich meczach; **Diagnoza** mówi, czy zawiniła gra, łącze, karta czy Discord.

**Bezpieczeństwo i prywatność:** nic nie jest wstrzykiwane do gry, a jej proces nie jest otwierany. Dane zostają na komputerze; internet tylko do pomiaru pingu i sprawdzenia nowego wydania.

---

## Source code and build · Kod źródłowy

- **Program:** C# in [`steadyframe/src`](steadyframe/src) – `Steadyframe.Core` (data and measurements), `Steadyframe.Okna` (windows, WPF), `Steadyframe` (tray program). No external libraries.
- **Build:** [`steadyframe/buduj.ps1`](steadyframe/buduj.ps1) uses the C# compiler that ships with Windows; the installer is NSIS ([`steadyframe/instalator`](steadyframe/instalator)).
- **Releases:** the installer attached to each [release](https://github.com/kuchar511-commits/cod-godmode/releases) is built by GitHub Actions ([Build installer](.github/workflows/build.yml)) from this repository. Third-party tools come from their upstream releases and are verified by SHA-256: [PresentMon](https://github.com/GameTechDev/PresentMon) 2.6.0 (Intel, MIT) and [grpcurl](https://github.com/fullstorydev/grpcurl) 1.9.4 (FullStory, MIT).
- **COD Godmode 2.0** (PowerShell) stays available under the tag [`v2.0.3`](https://github.com/kuchar511-commits/cod-godmode/tree/v2.0.3).

## Code signing policy

See [CODE_SIGNING_POLICY.md](CODE_SIGNING_POLICY.md). Releases are **not code-signed yet**; an application to [SignPath Foundation](https://signpath.org) is planned.

## Privacy policy · Prywatność

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it, with these exceptions:

- **Update check:** reads the latest release from GitHub (api.github.com) at startup and once a day; downloads and installs only after you click Install, or by itself outside the game if you turn on automatic installation (off by default). Can be turned off in Settings → About.
- **Network quality:** ping to 1.1.1.1 and 8.8.8.8; nothing is sent besides the ping.
- **Starlink:** the dish's local address (192.168.100.1) is pinged and, on Starlink networks, read for statistics – it stays in your local network.
- **Report a problem** only opens a pre-filled form in your browser.
- **Discord voice checks** (off by default): only voice disconnect entries are read from Discord's log on your PC; nothing is sent.

No telemetry, no accounts, no analytics. · Bez telemetrii i kont; historia sesji, dzienniki i raporty zostają na komputerze.

## License / Licencja

[MIT](LICENSE). Third-party components: see [NOTICE.md](NOTICE.md).
Steadyframe is not affiliated with Activision, Call of Duty, Lenovo, NVIDIA or Starlink.
