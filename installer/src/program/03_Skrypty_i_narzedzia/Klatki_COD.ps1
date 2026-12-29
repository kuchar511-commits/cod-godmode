# Klatki_COD.ps1 – pomiar klatek w prawdziwym meczu (PresentMon od Intela: zdarzenia ETW Windows, bez wstrzykiwania do gry).
# Uruchamiany przez Graj_COD.ps1 na czas gry (bez okna, niski priorytet). Co 5 s zapisuje Graj_COD.klatki.json:
# klatki wyświetlane na sekundę, 1% low, najdłuższa klatka, przycięcia ≥25 ms i ≥50 ms + podsumowanie sesji (tylko w meczu,
# gdy Graj_COD.ps1 zgłasza obciążenie karty ≥50% w pliku Graj_COD.klatki.gra). Kończy się sam razem z trybem gry.
# Wymaga konta w grupie „Performance Log Users” (S-1-5-32-559) albo uprawnień administratora. Autor: claude-opus-5-5, 7.11.2026 (v8)
# v8.1: PresentMon dostaje numer procesu gry (--process_id) – anti-cheat nie pozwala odczytać nazwy procesu gry, więc --process_name
#       nie łapał żadnej klatki; bez śledzenia pracy GPU (--no_track_gpu) – mniejsze obciążenie.
# v8.3: obraz gry prezentuje cod.exe (COD HQ, właściciel okna), nie sp26-cod.exe – pomiar idzie za procesem z oknem.
# v8.4: okna 5 s z FPS na poziomie limitu menu (MaxFpsInMenu, np. 120) nie wchodzą do podsumowania meczu (menu, lobby, ładowanie).
# v11: opóźnienie PC (MsPCLatency, --track_pc_latency) – znaczniki NVIDIA Reflex z gry: od odczytu sterowania (pad / mysz) do obrazu
#      na ekranie; średnia i najgorszy 1% w meczu. Gdy PresentMon odrzuci opcję – pomiar klatek dalej działa bez opóźnienia.
# v13: prawdziwe klatki (MsBetweenSimulationStart ze znaczników Reflex) – ile klatek liczy gra, reszta to generator.
# v14: okna 5 s ze średnim opóźnieniem >80 ms (ładowanie, przejścia) nie wchodzą do średniej i najgorszego 1% opóźnienia.
# v15: -Fg 1 (generator włączony): okna, w których generator nie działa (na ekranie < 1,8 × prawdziwe – killcam, odrodzenie,
#      ekrany między rundami) nie liczą się do „240 Hz” (części meczu przy limicie).
# v16 (27.11.2026): przycięcia osobno dla samej gry (okna z działającym generatorem – bez killcamów, odradzania, lobby):
#      p25g / p50g i czas tych okien sekG w podsumowaniu sesji. Dotychczasowe p25 / p50 (wszystkie okna meczu) bez zmian.
# v18 (05.12.2026, 1.20.3): kod C# pomiaru (CodKlatki) kompilowany raz do %LOCALAPPDATA%\COD_Godmode\CodKlatki_<skrót>.dll – przy
#      kolejnych sesjach tylko wczytanie (bez kompilatora C# w tle w chwili uruchamiania gry); awaryjnie kompilacja jak dotąd.
# v17 (04.12.2026, 1.19.0): -Wejscie 1 (karta AMD / Intel – bez NVIDIA Reflex): PresentMon śledzi mysz i klawiaturę, a opóźnienie
#      to MsAllInputToPhotonLatency (od ruchu myszy / klawisza do obrazu) w klatkach bez znaczników Reflex; latWe = ile takich
#      pomiarów (okno i sesja). Z NVIDIA (-Wejscie 0) PresentMon uruchamiany jak dotąd (--no_track_input).
# v20 (25.12.2026, 1.34.1): fpsG / low1G – średnia i 1% low z samej gry (okna z działającym generatorem, bez mapy, ładowania i menu).
# v19 (11.12.2026, 1.27.0): rodzaj każdego przycięcia ≥50 ms – po najbliższej klatce gry (MsBetweenSimulationStart, MsCPUBusy,
#      MsGPUBusy): „silnik gry” (gra liczyła klatkę ≥40 ms, procesor dłużej niż karta), „karta” (to samo, karta dłużej), „wyświetlanie”
#      (gra policzyła klatkę na czas, a obraz przyszedł późno – sterownik / system). Okno: rp / rk / rw, sesja (sama gra) tak samo.
#      PresentMon znów śledzi pracę karty (bez --no_track_gpu) – potrzebne MsGPUBusy.

param([int]$GlownyPid, [string]$Wyjscie, [int]$Limit = 0, [string]$Procesy = '', [int]$LimitMenu = 0, [int]$Fg = 0, [int]$Wejscie = 0)   # -Procesy: tylko do testów (domyślnie procesy gry COD)

try { [System.Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal' } catch {}
$utf8 = New-Object System.Text.UTF8Encoding($false)
$log = Join-Path $PSScriptRoot 'Graj_COD.log'
function Log($t) { try { [IO.File]::AppendAllText($log, ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $t) + "`r`n", $utf8) } catch {} }

$pm = Get-ChildItem (Join-Path $PSScriptRoot 'PresentMon') -Filter 'PresentMon-*-x64.exe' -File -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
if (-not $pm) { Log 'Klatki: brak PresentMon w 03_Skrypty_i_narzedzia\PresentMon – pomiar pominięty'; exit }
if (-not $Wyjscie) { $Wyjscie = Join-Path $PSScriptRoot 'Graj_COD.klatki.json' }
$flaga = [IO.Path]::ChangeExtension($Wyjscie, 'gra')

try {
    $klSrc = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Text;
using System.Threading;

public static class CodKlatki
{
    static readonly object L = new object();
    static readonly CultureInfo IC = CultureInfo.InvariantCulture;
    static Dictionary<string, List<double>> okno = new Dictionary<string, List<double>>();
    static long[] hist = new long[2001];          // czas klatki co 0,1 ms; [2000] = 200 ms i więcej
    static Dictionary<string, List<double>> oknoLat = new Dictionary<string, List<double>>();   // v11: opóźnienie PC klatek okna
    static long[] histLat = new long[2001];       // v11: opóźnienie PC co 0,1 ms; [2000] = 200 ms i więcej
    static long nLat; static double sumLat, lLat; static int lLatN, iLat = -1; static bool latFlaga = true;
    static int wejscie, iIn = -1, lWe; static long nWe;   // v17: opóźnienie od myszy / klawiatury do obrazu (bez Reflexa)
    static Dictionary<string, int> oknoWe = new Dictionary<string, int>();
    static Dictionary<string, List<double>> oknoSim = new Dictionary<string, List<double>>();   // v13: odstępy prawdziwych klatek
    static long nSim; static double sumSim, lReal; static int iSim = -1;
    static long nKl, h25, h50, okien, okienLim, okienWszystkie, okienCel; static int fg;   // v21: fg 0 = bez generatora, 1 = generator, 2 = bez generatora, limit to cel (liczy się od pełnej wartości)
    static long h25g, h50g, nKlG; static double sumMsG; static long[] histG = new long[2001];   // v16: przycięcia i czas w samej grze (generator aktywny)
    static int iCpuB = -1, iGpuB = -1, lRp, lRk, lRw; static long sRp, sRk, sRw;   // v19: rodzaj przycięć (silnik gry / karta / wyświetlanie)
    static Dictionary<string, double[]> ostKl = new Dictionary<string, double[]>();          // ostatnia klatka gry: procesor, karta (ms)
    static Dictionary<string, List<double>> czekaPrz = new Dictionary<string, List<double>>();   // przycięcia czekające na klatkę gry
    static Dictionary<string, int[]> oknoRodz = new Dictionary<string, int[]>();
    static double sumMs, maxMs;
    static double lFps, lLow, lMax; static int lH25, lH50, lN;
    static string wyjscie, flaga, stan = "start", blad = "";
    static int iSwap = -1, iDisp = -1, limit, limitMenu;
    static StringBuilder err = new StringBuilder();

    static Process pm; static int pmPid; static int bledow, ostatniKod; static string exePath;
    static string[] gry = { "cod", "sp26-cod", "cod25-cod", "cod24-cod" };

    // Proces, który wyświetla obraz gry = proces COD z otwartym oknem (w COD HQ to cod.exe – sp26-cod.exe nie ma okna i nie prezentuje
    // klatek). Szukany po nazwie na liście procesów, bez otwierania go (anti-cheat blokuje dostęp), dlatego PresentMon dostaje numer procesu.
    static int Gra()
    {
        int zapas = 0;
        foreach (string n in gry)
        {
            try
            {
                foreach (Process x in Process.GetProcessesByName(n))
                {
                    if (zapas == 0) zapas = x.Id;
                    try { if (x.MainWindowHandle != IntPtr.Zero) return x.Id; } catch { }
                }
            }
            catch { }
        }
        return zapas;
    }
    static bool Zyje(int pid)
    {
        if (pid <= 0) return false;
        foreach (string n in gry) { try { foreach (Process x in Process.GetProcessesByName(n)) if (x.Id == pid) return true; } catch { } }
        return false;
    }
    static void StartPM(int pid)
    {
        ProcessStartInfo psi = new ProcessStartInfo(exePath,
            "--process_id " + pid + " --output_stdout --no_console_stats" + (wejscie > 0 ? "" : " --no_track_input") + (latFlaga ? " --track_pc_latency" : "") + " --session_name CodTrybGry --stop_existing_session");   // v17: -Wejscie 1 – śledzenie myszy i klawiatury
        psi.UseShellExecute = false; psi.RedirectStandardOutput = true; psi.RedirectStandardError = true; psi.CreateNoWindow = true;
        Process p = Process.Start(psi);
        try { p.PriorityClass = ProcessPriorityClass.BelowNormal; } catch { }
        p.ErrorDataReceived += (snd, ev) => { if (ev.Data != null) lock (L) { if (err.Length < 4000) err.AppendLine(ev.Data); } };
        p.BeginErrorReadLine();
        Thread czytnik = new Thread(() => { try { string line; while ((line = p.StandardOutput.ReadLine()) != null) Linia(line); } catch { } });
        czytnik.IsBackground = true; czytnik.Start();
        pm = p; pmPid = pid;
    }
    static void StopPM()
    {
        if (pm == null) return;
        try
        {
            if (!pm.HasExited)
            {
                ProcessStartInfo t = new ProcessStartInfo(exePath, "--terminate_existing_session --session_name CodTrybGry");
                t.UseShellExecute = false; t.CreateNoWindow = true; t.RedirectStandardOutput = true; t.RedirectStandardError = true;
                Process tp = Process.Start(t); tp.WaitForExit(5000);
            }
        }
        catch { }
        try { if (!pm.WaitForExit(3000)) pm.Kill(); } catch { }
        pm = null; pmPid = 0;
    }

    public static string Run(string exe, int parentPid, string outPath, string flagPath, int fpsLimit, string procesy, int fpsMenu, int generator, int wej)
    {
        fg = generator; wejscie = wej;
        limitMenu = fpsMenu;
        if (!string.IsNullOrEmpty(procesy)) gry = procesy.Split(new char[] { ',' }, StringSplitOptions.RemoveEmptyEntries);
        exePath = exe; wyjscie = outPath; flaga = flagPath; limit = fpsLimit;
        Process parent = null;
        try { if (parentPid > 0) parent = Process.GetProcessById(parentPid); } catch { }
        stan = "pomiar"; Zapisz();
        Stopwatch sw = Stopwatch.StartNew();
        while (true)
        {
            // pomiar zawsze na aktualnym procesie gry (MP / Warzone / ponowne uruchomienie = nowy numer procesu)
            if (pm != null && pm.HasExited)
            {
                try { ostatniKod = pm.ExitCode; } catch { }
                if (ostatniKod != 0) { if (latFlaga && nKl == 0) latFlaga = false; else bledow++; }   // v11: pierwszy błąd – ponów bez opóźnienia PC
                pm = null; pmPid = 0;
            }
            int g = Gra();
            if (pm != null && (!Zyje(pmPid) || (g > 0 && g != pmPid))) StopPM();   // gra zamknięta albo obraz przejął inny proces
            if (pm == null && bledow < 3 && g > 0)
            {
                try { StartPM(g); } catch (Exception ex) { bledow++; lock (L) { err.AppendLine(ex.Message); } }
            }
            Thread.Sleep(5000);
            double sek = sw.Elapsed.TotalSeconds; sw.Restart();
            Okno(sek);
            bool koniecGlownego = false;
            try { koniecGlownego = parent == null || parent.HasExited; } catch { koniecGlownego = true; }
            if (koniecGlownego) break;
        }
        StopPM();
        Thread.Sleep(500);
        Okno(0);
        lock (L)
        {
            string eTxt = err.ToString();
            if (nKl == 0 && okienWszystkie == 0 && eTxt.IndexOf("access denied", StringComparison.OrdinalIgnoreCase) >= 0) { stan = "blad"; blad = "brak_uprawnien"; }
            else if (nKl == 0 && okienWszystkie == 0 && bledow >= 3) { stan = "blad"; blad = "kod " + ostatniKod + ": " + Skroc(eTxt); }
            else stan = "koniec";
            Zapisz();
            return Podsumowanie();
        }
    }

    static void Linia(string line)
    {
        if (line.Length == 0) return;
        string[] k = line.Split(',');
        if (k[0] == "Application")
        {
            iSwap = Array.IndexOf(k, "SwapChainAddress");
            iDisp = Array.IndexOf(k, "MsBetweenDisplayChange");
            iLat = Array.IndexOf(k, "MsPCLatency");
            iSim = Array.IndexOf(k, "MsBetweenSimulationStart");
            iIn = wejscie > 0 ? Array.IndexOf(k, "MsAllInputToPhotonLatency") : -1;   // v17
            iCpuB = Array.IndexOf(k, "MsCPUBusy"); iGpuB = Array.IndexOf(k, "MsGPUBusy");   // v19
            return;
        }
        if (iDisp < 0 || iDisp >= k.Length) return;
        double ms;
        if (!double.TryParse(k[iDisp], NumberStyles.Float, IC, out ms) || ms <= 0 || ms > 5000) return;   // klatka niewyświetlona (NA / 0)
        string sc = (iSwap >= 0 && iSwap < k.Length) ? k[iSwap] : "";
        lock (L)
        {
            List<double> l;
            if (!okno.TryGetValue(sc, out l)) { l = new List<double>(2048); okno[sc] = l; }
            l.Add(ms);
            double lt;
            if (iLat >= 0 && iLat < k.Length && double.TryParse(k[iLat], NumberStyles.Float, IC, out lt) && lt > 0 && lt < 1000)
            {
                List<double> ll;
                if (!oknoLat.TryGetValue(sc, out ll)) { ll = new List<double>(1024); oknoLat[sc] = ll; }
                ll.Add(lt);
            }
            else if (iIn >= 0 && iIn < k.Length && double.TryParse(k[iIn], NumberStyles.Float, IC, out lt) && lt > 0 && lt < 1000)
            {   // v17: klatka bez znaczników Reflex – opóźnienie od myszy / klawiatury do obrazu
                List<double> ll;
                if (!oknoLat.TryGetValue(sc, out ll)) { ll = new List<double>(1024); oknoLat[sc] = ll; }
                ll.Add(lt);
                int we; oknoWe.TryGetValue(sc, out we); oknoWe[sc] = we + 1;
            }
            double sim; bool simOk = false;
            if (iSim >= 0 && iSim < k.Length && double.TryParse(k[iSim], NumberStyles.Float, IC, out sim) && sim > 0.2 && sim < 1000)
            {
                List<double> ls;
                if (!oknoSim.TryGetValue(sc, out ls)) { ls = new List<double>(1024); oknoSim[sc] = ls; }
                ls.Add(sim); simOk = true;
            }
            else sim = 0;
            // v19: rodzaj przycięcia – przycięcie czeka na najbliższą klatkę policzoną przez grę (z generatorem pierwsza spóźniona bywa klatką
            // wygenerowaną); długi odstęp klatek gry = gra się zatrzymała (silnik gry albo karta), krótki = gra zdążyła, obraz przyszedł późno
            double[] ok; if (!ostKl.TryGetValue(sc, out ok)) { ok = new double[] { -1, -1 }; ostKl[sc] = ok; }
            double cb, gb;
            if (iCpuB >= 0 && iCpuB < k.Length && double.TryParse(k[iCpuB], NumberStyles.Float, IC, out cb) && cb >= 0 && cb < 5000) ok[0] = cb;
            if (iGpuB >= 0 && iGpuB < k.Length && double.TryParse(k[iGpuB], NumberStyles.Float, IC, out gb) && gb >= 0 && gb < 5000) ok[1] = gb;
            List<double> cz; if (!czekaPrz.TryGetValue(sc, out cz)) { cz = new List<double>(); czekaPrz[sc] = cz; }
            if (ms >= 50 && cz.Count < 50) cz.Add(ms);
            if (simOk && cz.Count > 0)
            {
                int[] c; if (!oknoRodz.TryGetValue(sc, out c)) { c = new int[3]; oknoRodz[sc] = c; }
                foreach (double p in cz) { int r = (sim >= Math.Min(40.0, 0.6 * p)) ? ((ok[1] > ok[0]) ? 1 : 0) : 2; c[r]++; }
                cz.Clear();
            }
        }
    }

    static bool WGrze()
    {
        try { if (!File.Exists(flaga)) return true; return File.ReadAllText(flaga).Trim() != "0"; } catch { return true; }
    }

    // Okno 5 s: łańcuch wymiany (swap chain) z największą liczbą klatek = obraz gry (nakładki Steam / NVIDIA pomijane)
    static void Okno(double sek)
    {
        bool gra = WGrze();
        lock (L)
        {
            List<double> best = null; string bestKey = null;
            foreach (KeyValuePair<string, List<double>> kv in okno) if (best == null || kv.Value.Count > best.Count) { best = kv.Value; bestKey = kv.Key; }
            if (best == null || best.Count < 5)
            {
                lFps = 0; lLow = 0; lMax = 0; lH25 = 0; lH50 = 0; lN = 0; lLat = 0; lLatN = 0; lReal = 0; lWe = 0; lRp = 0; lRk = 0; lRw = 0; okno.Clear(); oknoLat.Clear(); oknoSim.Clear(); oknoWe.Clear(); oknoRodz.Clear();
                if (sek > 0) Zapisz();
                return;
            }
            double suma = 0, mx = 0; int c25 = 0, c50 = 0;
            foreach (double ms in best) { suma += ms; if (ms > mx) mx = ms; if (ms >= 25) c25++; if (ms >= 50) c50++; }
            best.Sort();
            double p99 = best[Math.Max(0, Math.Min(best.Count - 1, (int)Math.Ceiling(best.Count * 0.99) - 1))];
            lN = best.Count; lFps = suma > 0 ? best.Count * 1000.0 / suma : 0; lLow = p99 > 0 ? 1000.0 / p99 : 0; lMax = mx; lH25 = c25; lH50 = c50;
            List<double> lat = null; if (bestKey != null) oknoLat.TryGetValue(bestKey, out lat);
            double sLat = 0; int cLat = 0;
            if (lat != null) foreach (double v in lat) { sLat += v; cLat++; }
            lLat = cLat > 0 ? sLat / cLat : 0; lLatN = cLat;
            int cWe = 0; if (bestKey != null) oknoWe.TryGetValue(bestKey, out cWe); lWe = cWe;   // v17
            List<double> sm = null; if (bestKey != null) oknoSim.TryGetValue(bestKey, out sm);
            double sSim = 0; int cSim = 0;
            if (sm != null) foreach (double v in sm) { sSim += v; cSim++; }
            lReal = (cSim >= 5 && sSim > 0) ? cSim * 1000.0 / sSim : 0;
            int[] rz = null; if (bestKey != null) oknoRodz.TryGetValue(bestKey, out rz);   // v19
            lRp = rz != null ? rz[0] : 0; lRk = rz != null ? rz[1] : 0; lRw = rz != null ? rz[2] : 0;
            okienWszystkie++;
            if (gra && (limitMenu <= 0 || lFps > limitMenu + 5))   // menu / lobby COD HQ (limit klatek w menu) nie liczą się do meczu
            {
                foreach (double ms in best) { int b = (int)(ms * 10); if (b > 2000) b = 2000; hist[b]++; }
                nKl += best.Count; sumMs += suma; if (mx > maxMs) maxMs = mx; h25 += c25; h50 += c50; okien++;
                bool bezFG = fg == 1 && lReal > 0 && lFps < lReal * 1.8;   // v15: generator nieaktywny w tym oknie – poza „240 Hz”
                if (!bezFG) { okienCel++; if (limit > 0 && lFps >= (fg == 2 ? limit : limit * 0.93)) okienLim++; h25g += c25; h50g += c50; sumMsG += suma; nKlG += best.Count; foreach (double ms in best) { int bG = (int)(ms * 10); if (bG > 2000) bG = 2000; histG[bG]++; } sRp += lRp; sRk += lRk; sRw += lRw; }   // v16: sama gra; v19: rodzaj przycięć
                if (lat != null && lLat <= 80) { foreach (double v in lat) { int b = (int)(v * 10); if (b > 2000) b = 2000; histLat[b]++; } nLat += cLat; sumLat += sLat; nWe += cWe; }   // v17: nWe – pomiary od myszy / klawiatury   // v14: okno ze średnim opóźnieniem >80 ms = ładowanie / przejście (np. start benchmarku) – poza statystyką opóźnienia
                if (cSim >= 5) { nSim += cSim; sumSim += sSim; }
            }
            okno.Clear(); oknoLat.Clear(); oknoSim.Clear(); oknoWe.Clear(); oknoRodz.Clear();
            Zapisz();
        }
    }

    static double Low(double q) { return LowH(hist, q); }
    static double LowH(long[] hist, double q)   // v20: także z samej gry (histG)
    {
        long tot = 0; foreach (long v in hist) tot += v;
        if (tot == 0) return 0;
        long cel = (long)Math.Ceiling(tot * q), sum = 0;
        for (int b = 0; b < hist.Length; b++) { sum += hist[b]; if (sum >= cel) return 1000.0 / ((b + 0.5) / 10.0); }
        return 0;
    }
    // v11: opóźnienie PC (ms) na danym kwantylu meczu, np. 0.99 = najgorszy 1%
    static double LatQ(double q)
    {
        long tot = 0; foreach (long v in histLat) tot += v;
        if (tot == 0) return 0;
        long cel = (long)Math.Ceiling(tot * q), sum = 0;
        for (int b = 0; b < histLat.Length; b++) { sum += histLat[b]; if (sum >= cel) return (b + 0.5) / 10.0; }
        return 0;
    }
    static string F(double v) { return Math.Round(v, 1).ToString(IC); }
    static string Esc(string s) { return (s ?? "").Replace("\\", "\\\\").Replace("\"", "\\\"").Replace("\r", " ").Replace("\n", " "); }
    static string Skroc(string s) { s = (s ?? "").Replace("\r", " ").Replace("\n", " ").Trim(); return s.Length > 160 ? s.Substring(0, 160) : s; }

    static void Zapisz()
    {
        try
        {
            double sFps = sumMs > 0 ? nKl * 1000.0 / sumMs : 0;
            StringBuilder sb = new StringBuilder(512);
            sb.Append("{\"czas\":\"").Append(DateTime.Now.ToString("s", IC)).Append("\",\"stan\":\"").Append(stan).Append("\",\"blad\":\"").Append(Esc(blad)).Append("\"");
            sb.Append(",\"fps\":").Append(F(lFps)).Append(",\"low1\":").Append(F(lLow)).Append(",\"maksMs\":").Append(F(lMax));
            sb.Append(",\"p25\":").Append(lH25).Append(",\"p50\":").Append(lH50).Append(",\"n\":").Append(lN);
            sb.Append(",\"lat\":").Append(F(lLat)).Append(",\"latN\":").Append(lLatN).Append(",\"latWe\":").Append(lWe).Append(",\"real\":").Append(F(lReal));   // v17: latWe
            sb.Append(",\"rp\":").Append(lRp).Append(",\"rk\":").Append(lRk).Append(",\"rw\":").Append(lRw);   // v19: rodzaj przycięć w oknie
            sb.Append(",\"sesja\":{\"klatki\":").Append(nKl).Append(",\"sek\":").Append(F(sumMs / 1000.0)).Append(",\"fps\":").Append(F(sFps));
            sb.Append(",\"low1\":").Append(F(Low(0.99))).Append(",\"low01\":").Append(F(Low(0.999))).Append(",\"maksMs\":").Append(F(maxMs));
            sb.Append(",\"p25\":").Append(h25).Append(",\"p50\":").Append(h50).Append(",\"okna\":").Append(okienCel).Append(",\"oknaLimit\":").Append(okienLim).Append(",\"limit\":").Append(limit);
            sb.Append(",\"lat\":").Append(F(nLat > 0 ? sumLat / nLat : 0)).Append(",\"lat99\":").Append(F(LatQ(0.99))).Append(",\"latN\":").Append(nLat).Append(",\"latWe\":").Append(nWe);   // v17
            sb.Append(",\"real\":").Append(F(nSim > 0 && sumSim > 0 ? nSim * 1000.0 / sumSim : 0)).Append(",\"realN\":").Append(nSim)
              .Append(",\"p25g\":").Append(h25g).Append(",\"p50g\":").Append(h50g).Append(",\"sekG\":").Append(F(sumMsG / 1000.0))   // v16
              .Append(",\"fpsG\":").Append(F(sumMsG > 0 ? nKlG * 1000.0 / sumMsG : 0)).Append(",\"low1G\":").Append(F(LowH(histG, 0.99)))   // v20: klatki z samej gry
              .Append(",\"rp\":").Append(sRp).Append(",\"rk\":").Append(sRk).Append(",\"rw\":").Append(sRw).Append("}}");   // v19
            string tmp = wyjscie + ".tmp";
            File.WriteAllText(tmp, sb.ToString(), new UTF8Encoding(false));
            try { if (File.Exists(wyjscie)) File.Replace(tmp, wyjscie, null); else File.Move(tmp, wyjscie); }
            catch { File.Copy(tmp, wyjscie, true); File.Delete(tmp); }
        }
        catch { }
    }

    static string Podsumowanie()
    {
        if (stan == "blad") return blad == "brak_uprawnien" ? "brak uprawnień do pomiaru (konto poza grupą Performance Log Users)" : ("błąd PresentMon – " + blad);
        if (nKl == 0) return "brak klatek gry w pomiarze";
        double sFps = nKl * 1000.0 / sumMs;
        return string.Format(IC, "{0} klatek w meczu ({1:0} min), śr. {2:0} fps, 1% low {3:0}, 0,1% low {4:0}, najdłuższa klatka {5:0} ms, przycięcia ≥25 ms: {6}, ≥50 ms: {7}{8}",
            nKl, sumMs / 60000.0, sFps, Low(0.99), Low(0.999), maxMs, h25, h50,
            limit > 0 && okienCel > 0 ? string.Format(IC, ", na limicie {0} FPS {1:0}% czasu", limit, 100.0 * okienLim / okienCel) : "")
            + (nLat > 0 ? string.Format(IC, nWe * 2 > nLat ? ", opóźnienie od myszy do obrazu śr. {0:0.0} ms (najgorszy 1%: {1:0.0} ms)" : ", opóźnienie PC śr. {0:0.0} ms (najgorszy 1%: {1:0.0} ms)", sumLat / nLat, LatQ(0.99)) : "")
            + (nSim > 0 && sumSim > 0 ? string.Format(IC, ", prawdziwe klatki śr. {0:0} fps", nSim * 1000.0 / sumSim) : "");
    }
}
'@
    # v18: raz do DLL (jak Add-TypeCache w Statystyki), awaryjnie kompilacja w pamięci jak dotąd
    try {
        $sh = [System.Security.Cryptography.SHA1]::Create(); $hx = ([BitConverter]::ToString($sh.ComputeHash([Text.Encoding]::UTF8.GetBytes($klSrc))) -replace '-', '').Substring(0, 10)
        $klDll = Join-Path $env:LOCALAPPDATA ('COD_Godmode\CodKlatki_' + $hx + '.dll')
        if (Test-Path $klDll) { try { Add-Type -Path $klDll -ErrorAction Stop } catch {} }
        if (-not ('CodKlatki' -as [type])) {
            try { New-Item -ItemType Directory -Force -Path (Split-Path $klDll) | Out-Null; Add-Type -TypeDefinition $klSrc -OutputAssembly $klDll -OutputType Library -ErrorAction Stop } catch {}
            if (-not ('CodKlatki' -as [type]) -and (Test-Path $klDll)) { try { Add-Type -Path $klDll -ErrorAction Stop } catch {} }
        }
    } catch {}
    if (-not ('CodKlatki' -as [type])) { Add-Type -TypeDefinition $klSrc }
} catch { Log ('Klatki: błąd kompilacji – ' + $_.Exception.Message); exit }

Log ('Klatki: pomiar uruchomiony (' + $pm.Name + $(if ($Limit) { ", limit $Limit FPS" } else { '' }) + $(if ($Wejscie) { ', opóźnienie od myszy / klawiatury do obrazu' } else { '' }) + ')')
$wynik = [CodKlatki]::Run($pm.FullName, $GlownyPid, $Wyjscie, $flaga, $Limit, $Procesy, $LimitMenu, $Fg, $Wejscie)
if ($wynik -match '^(brak|błąd|PresentMon)') { Log ('Klatki: ' + $wynik) }   # podsumowanie sesji zapisuje Graj_COD.ps1
