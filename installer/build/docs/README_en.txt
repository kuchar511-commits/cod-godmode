COD Godmode v2.0.3 (29.12.2026)
Game mode, overlay and performance tracker for Call of Duty (Call of Duty HQ – Modern Warfare / Warzone: Steam, Battle.net or the Xbox app / PC Game Pass)
Author: Marcin · scripts: claude-opus-5-5 · github.com/kuchar511-commits/cod-godmode

WHAT IT DOES
• New in 2.0.3: full support for playing without frame generation – matches, a 120 FPS goal and Autopilot.
• New in 2.0.2: double-clicking the tray icon opens the main window and no longer closes the app.
• New in 2.0.1: Settings open instantly, the main window fits small screens, one note for an unplugged headset.
• New in 2.0.0: one main window (Home, Autopilot, Report, Diagnosis, Settings); Autopilot tests one graphics change at a time on your matches (off until you turn it on); Diagnosis shows what went wrong and why.
• New in 1.34.3: small charts in the session panel stay in one color while the tile is fine.
• New in 1.34.2: notes in the Ready panel can be closed; they return only when something new happens.
• New in 1.34.1: tiles are judged against your own recent sessions, so no more false yellow; the Frames tile shows gameplay only.
• New in 1.34.0: only important notifications pop up; statistics stay in the report (Settings → Notifications).
• New in 1.33.3: sessions cut off by a shutdown are closed after the next start; crashes in the lobby are described correctly.
• New in 1.33.2: in DMZ, a change of instance no longer counts as a raid.
• New in 1.33.0: choose what you play (DMZ, Warzone, Multiplayer), causes of game crashes from the game reports, translation and report layout fixes.
• New in 1.32.0: a warning when the GPU slows down from heat, a before / after verdict for every change, names of background programs.
• New in 1.31.3: benchmarks are compared only with the same frame generation.
• New in 1.31.2: panels slide in from the screen edge like the Windows calendar, no flash, chroma colors run around the edge.
• New in 1.31.0: a new look – platinum with a subtle chroma edge that shows the state (ready / warning / error), the tray icon used
  in the whole app, chroma strength and movement in Settings → General, a readiness tile with a problem leads to its fix, shorter
  settings descriptions, a session card with match bars, a clearer report (larger text, fewer numbers at once, one scale per chart).
• Changes in 1.30.1: raids are counted more accurately – a short loading screen now splits matches, and waiting before a raid is no
  longer a match (it inflated stutters in combat); the match history is recalculated once in the background after the update.
  The graphics profile moved from the readiness panel to Settings.
• Changes in 1.30.0: more accurate DMZ raid splitting (menus between raids without a loading screen now split matches – before,
  several raids could count as one match), one number for stutters in combat in the panel, report, session card and widget,
  a one-click graphics profile in the readiness panel ("Latency" – DLSS Ultra Performance, "Balanced" – DLSS Maximum
  Performance), notifications from quiet hours shown in the morning instead of skipped, the streak of matches without
  stutters in combat in the widget; no Discord Phoenix hint (Nitro accounts only).
• Changes in 1.29.2: the GPU warning after a session tells the cause apart – a higher temperature (check the cooling) or only
  the power limit at a normal temperature (a "GPU at the power limit more often" note – heavier scenes, not dust).
• Changes in 1.29.1: the report on ultra-wide screens – it uses the window width (up to 3400 px), and from 2200 px the
  sections below the session (Days, Weeks, Hours, Versions, Benchmarks) go in two columns.
• Changes in 1.29.0: a scoreboard at the top of the report (the last session against the 7 before it: stutters in combat,
  time at 240 Hz, latency, GPU temperature) with match records and the streak without stutters in combat; records and
  streaks also in the end panel and in a notification after the game; a session card – a PNG image in the widget's style
  to post on Discord ("Share" in the end panel or "Last session card" in the tray menu – it goes to the clipboard, Ctrl+V);
  the GPU against previous sessions – a warning when the temperature or the time at the power limit goes up (dust, a warm
  room), also in the weekly summary and the weekly table; a mini chart of recent sessions in the readiness panel; the A/B
  test of map and menu settings judges stutters at the map and menus; a hint about the new, lighter Discord (Phoenix) when
  the old one runs.
• Changes in 1.28.1: a rebuild of 1.28.0 – the 1.28.0 installer was blocked by Microsoft Defender (false positive);
  same content.
• Changes in 1.28.0: the report's frame chart shows the game phases (combat in green, map and menus in yellow); stutters in
  combat of the last session in the widget, the readiness panel and the tray preview; game mode's own processes on
  efficiency cores while playing; menu frame limit and menu V-Sync in the settings template; the tray update checks again
  when GitHub still reports an older release.
• Changes in 1.27.5: only stutters in combat count – the ones when opening the map or menus (the game turns frame generation
  off there) no longer go into the weekly summary, the frame line in the panel, the live line in game mode or the change
  comparison in the report; the report shows them as a grey "outside combat … (not counted)" note.
• Changes in 1.27.4: stutters in combat – counted only during actual fighting (no lobby, intro, map loading or the first
  minute on a map); the log, the advisor, the report and the A/B test show them first, so the number no longer depends on how
  many matches a session had.
• Changes in 1.27.3: the settings A/B test also counts stutters in matches (per hour of play) and uses them for the
  "keep / revert" advice; "Save as template" keeps the world streaming quality; the background watchdog no longer suggests
  adding windowless Windows services (e.g. the Office updater) to Background programs.
• Fix in 1.27.2: "driver interrupts" is reported as a stutter cause only for a spike above the usual level of that
  session (≥1.6 × the typical level and ≥20% of a core) – the fixed 10% threshold was below the normal background and
  flagged almost every stutter.
• Change in 1.27.1: the notification area icon matches the system icons (network, volume) – a white bullet outline
  using the full icon height with the status dot in the corner; a dark outline on a light taskbar.
• New in 1.27.0: for every stutter the report shows where it came from – the game engine (the CPU did not prepare the
  frame in time), the graphics card or the display path (driver / system); driver interrupts (DPC and ISR) are measured
  during the game and matched with stutters; helper version 5 also puts programs running as administrator (Legion
  Toolkit, Afterburner, Rainmeter, SteelSeries) into efficiency mode while playing; a new switch "Background programs only
  on efficiency cores (pinning)" in Settings → Game mode (off by default). Helper: Settings → System → "Update helper".
• Fix in 1.26.1: after the game background programs really leave efficiency mode (in 1.26.0 they stayed in it until the
  program or the PC was restarted).
• New in 1.26.0: background programs run in Windows efficiency mode while playing – the CPU runs them on efficiency cores
  and leaves the performance cores to the game (nothing is closed, everything returns afterwards); a short sound when the
  start-up scan after launching the game is over (the System process stops keeping a core busy) – the best moment to start
  a match. Both switches: Settings → Game mode.
• Fix in 1.25.1: the System process measurement now names drivers loaded during the game correctly (the game's anti-cheat
  threads were attributed to MSI Afterburner), and the log describes known drivers (Windows kernel, DirectX scheduler,
  NVIDIA driver, game anti-cheat). Helper version 4 – Settings → System → "Update helper".
• New in 1.25.0: system helper version 3 – with "Uninterrupted session" it measures during the game how much CPU the
  System process uses and in which drivers its threads start (read-only, without opening the game process); after the
  session a "System process in session" entry in the log. If the helper is enabled: Settings → System → "Update helper".
• New in 1.24.0: every stutter in a match is linked to the program that was using the CPU or disk at that moment – in the
  report next to the match "background program 5 (MsMpEng 3, Discord 2)"; VERSION CHANGES gets REAL FRAMES and STUTTERS
  IN MATCHES columns (before → after each graphics, driver or game change); automatic Settings clickability test before
  every release.
• Fix in 1.23.3: the pre-start check no longer shows "CHECK: FG" with a fixed frame generation multiplier ×3 (or any other than ×2).
• Fix in 1.23.2: system helper version 2 really turns Wi-Fi back on and resumes services after the game (version 1 did
  not). If the helper is enabled: Settings → System → "Update helper" (one administrator consent); the update turns
  back on the Wi-Fi that version 1 left off.
• Fix in 1.23.1: the Settings window pages switch again when clicked.
• New in 1.23.0: game mode now optimises the game first – on start Legion Custom mode (Legion Toolkit) and the Windows
  power mode "Best performance", and after the game (also after a crash) the previous ones return (Settings → Game mode →
  Game optimisation at start). The Settings window looks like the tray panel (glass, Windows 11 controls), the System page
  switches can always be ticked – Save asks once for administrator consent. Clicking a notification opens the right window.
  Installer with correct Polish characters and updated descriptions.
• New in 1.22.0: Settings → "Game settings" – the template laid out like the game graphics menu (allowed values read
  from the game files, a different value in the game now shown in yellow, edit and save with a backup). After a game in
  which you changed settings, COD Godmode asks: save as template or restore. Settings → "System" – system helper (one
  administrator consent, everything can be undone): uninterrupted session (Windows Update and indexing paused for the game),
  Wi-Fi off when the game runs over cable, network adapter without power saving, high CPU and disk priority for the game
  (a Windows setting, the game process is not touched), Defender exclusions (game folder, shader caches). In-game watchdog:
  programs that used the CPU or disk during matches – in the report (BACKGROUND INTERFERENCE) with advice.
• COD Godmode tray icon – runs from Windows startup. Click: "Ready to play" panel (game settings vs. your template,
  driver, ping, Windows Update, game update, power, last session) with Play, Report and Settings buttons; double-click opens the main window.
  Notes have one-click fix buttons. Hover the icon for a live preview (GPU, CPU, RAM, ping) – optional, Settings → Extras.
• Game mode: launches the game through its platform (Steam, Battle.net or the Xbox app – Settings → General → Game platform;
  with Battle.net, click Play in Battle.net if the game doesn't start by itself), pauses OneDrive, iCloud, Phone Link and apps
  you choose for the session, and restores everything after the game. A game started directly from its launcher is detected after ~10 s.
• Tracker: FPS (average, 1% low, stutters), real frames with frame generation, PC latency (Reflex; without Reflex – mouse /
  keyboard to display), time at your FPS cap (e.g. "240 Hz" = the frame limit set in the game), GPU (NVIDIA: temperature,
  power, clock; AMD and Intel: load, temperature, clock, memory – read from Windows), CPU, ping and dropouts.
  Matches are compared with your own recent ones.
• Overlay and panels (Windows 11 style, frosted glass): session start, live status, end-of-session summary with a verdict.
• Share card (since 1.20.0): the Share button in the end-of-session panel makes a PNG of your session result (no PC name
  or personal data) – copied to the clipboard (Ctrl+V, e.g. on Discord) and saved in Pictures\COD Godmode.
• Autopilot (since 2.0.0): main window → Autopilot → "Turn on Autopilot". Between sessions it alternates your current settings with
  one graphics change (particles, models, terrain, ambient lighting, DLSS model), 8 matches each, and decides by itself: better, or
  prettier at no cost, stays; the rest goes back. Always with a backup, only while the game is closed. It never touches shadows,
  field of view, frame cap, Reflex, DLSS mode or frame generation. Results also in the report (Version changes → Settings tests).
• Diagnosis (since 2.0.0): crashes, connection outages, GPU throttling, stutters in combat and (if you allow it) Discord voice
  drops – with the cause; a before / after verdict for driver, game and Windows updates.
• Desktop widget (since 1.21.0, needs Rainmeter): tray menu → "Desktop widget (Rainmeter)" – readiness, ping and the last session;
  minimal style like clock skins (no background, reuses fonts from your other skins); PLAY, READINESS and REPORT links.
• Session report – an offline HTML page: history, weeks, hour map, driver comparison (A/B), game stability, benchmarks,
  per-match details, CSV export, phone layout.
• Windows notifications with buttons: report ready, new driver or game update, benchmark reminder, weekly summary,
  new COD Godmode version (Install / What's new / Remind me later).
• Updates: the icon checks GitHub for a new release at startup and once a day (no account needed). Installation only after
  you click Install and never during a game; the file is verified with the SHA-256 from GitHub.
• Report a problem: tray icon menu → Report a problem… (or Settings → About) opens a GitHub form with diagnostics
  (versions, Windows, GPU, game platform, recent game events – no user name, paths or network names). You review and
  send it yourself (GitHub account needed); the diagnostics are also copied to the clipboard.
• Optional: Lenovo Legion Toolkit (Legion power mode, fans) and Starlink (dish statistics) – shown only if you have them.
• Safe for anti-cheat: nothing is injected into the game; the game process is never opened or closed (detected only by
  process name and window). Frames are measured by PresentMon (Intel) from Windows events. Use at your own risk.

REQUIREMENTS
• Windows 10 (1809 or newer) or Windows 11, Call of Duty HQ on Steam, Battle.net or the Xbox app (PC Game Pass).
  The game-update check and tidying the Steam window after a game work only with the Steam version.
• NVIDIA GPU for full data (with Reflex also PC latency). AMD and Intel (since 1.19.0): GPU load, temperature (if the driver
  reports it), clock and memory read from Windows, latency from mouse / keyboard to display; no power in watts ("—").
• Your account in the "Performance Log Users" group (frame measurement). The installer adds it after one administrator
  prompt. Then sign out and sign in again (or restart the PC).

FIRST STEPS
1. Start the game normally, set graphics and audio, close the game.
2. COD Godmode Settings (tray icon) → Game settings → "Save current game settings as template" (or Start menu →
   COD Godmode → "Save my game settings as template"). Without a template the settings check fixes nothing.
3. Play with the Play button under the COD Godmode tray icon or with the COD Godmode shortcut (desktop / Start menu).
4. After the game open the report from the Start menu → "Session report".
• Changed game settings on purpose? With the game closed: Settings → Game settings → "Save current game settings as template"
  (or "Save as template" in Ready to play, or Start menu "Save my game settings as template"), otherwise the check
  will revert the change at the next start. The previous template goes to _kopie_zapasowe.
• Language: Settings → General → Language (Automatic / Polski / English). The session log stays in Polish.

FILES (in the installation folder)
• 03_Skrypty_i_narzedzia – scripts, session log Graj_COD.log, session history, connection logs.
• 07_Call_of_Duty_MW4 – Raport_sesji_COD.html and copies of in-game benchmarks.
• tryb_gry_programy.json – apps closed for the game (change them in Settings → Background apps).
• tryb_gry_ustawienia.json – settings from the Settings window; Zasobnik_COD.log – tray icon log.

NOTES
• The installer is not code-signed yet: if Windows SmartScreen appears, click "More info" → "Run anyway".
• Uninstall: Settings → Apps, or Start menu → COD Godmode → "Uninstall COD Godmode". History and reports stay unless
  you choose to delete them.

LICENSE
MIT (LICENSE.txt). PresentMon © Intel Corporation – MIT (PresentMon_LICENSE.txt). grpcurl © FullStory – MIT.
COD Godmode is not affiliated with Activision, Call of Duty, Lenovo, NVIDIA or Starlink.
