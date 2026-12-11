# Pomocnik_COD.ps1 – pomocnik systemowy COD Godmode: zmiany w Windows, które wymagają uprawnień administratora.
# Instalacja (jedna zgoda administratora, przycisk w Ustawienia → System): kopia do Program Files\COD Godmode (zapis tylko dla
# administratora) i zadanie „\COD Godmode\COD Godmode - pomocnik” w Harmonogramie zadań (najwyższe uprawnienia, BEZ wyzwalaczy –
# uruchamia je tylko COD Godmode). Program zostawia prośbę (JSON) w %LOCALAPPDATA%\COD_Godmode\pomocnik; pomocnik wykonuje wyłącznie
# akcje z zamkniętej listy poniżej (ścieżki i wartości liczy sam – z prośby bierze tylko nazwę akcji i przełączniki tak/nie).
#   sesja-start / sesja-koniec : na czas gry – pauza Windows Update (12 h, sama wygasa), zatrzymanie pobierania (wuauserv, BITS,
#                                Optymalizacja dostarczania) i indeksowania; Wi-Fi wyłączone, gdy gra idzie po kablu – po grze wraca
#   konfiguruj {siec, priorytet, defender} : na stałe z cofaniem – karta sieciowa bez oszczędzania energii, wysoki priorytet
#                                procesora i dysku dla gry (Image File Execution Options\cod.exe\PerfOptions – bez dotykania procesu
#                                gry), wykluczenia Microsoft Defender (folder gry ze Steama, cache shaderów NVIDIA i DirectX)
#   diag-test                  : v3 – próbka procesu System (sterowniki) bez zmian w systemie – do sprawdzenia diagnostyki
#   usun                       : cofa wszystko, usuwa zadanie i folder w Program Files
# Każda zmiana ma zapisany stan sprzed zmiany (pomocnik_stan.json) – cofnięcie przywraca dokładnie to, co było.
# Autor: claude-opus-5-5, 08.12.2026 (v1, COD Godmode 1.22.0)
# v2 (09.12.2026, COD Godmode 1.23.2): POPRAWKA – w v1 sesja na czas gry nie była zapamiętywana ($s i $S to w PowerShellu ta sama
#    zmienna), więc po grze Wi-Fi zostawało wyłączone, a usługi zatrzymane. v2 zapisuje sesję poprawnie i jednorazowo naprawia
#    pozostałości v1 (Restore-PozostalosciV1): włącza karty Wi-Fi, które v1 wyłączył (wg pomocnik.log) i które nadal są wyłączone,
#    oraz uruchamia zatrzymane przez v1 usługi z autostartem. Pauza Windows Update z v1 wygasa sama (12 h).
# v3 (10.12.2026, COD Godmode 1.25.0): diagnostyka procesu System na czas gry – osobny proces pomocnika (-Probkuj, niski priorytet)
#    co 3 s liczy czas procesora wątków procesu System z migawki systemu (NtQuerySystemInformation – bez otwierania procesów, także
#    gry) i przypisuje go do sterownika, w którym wątek startuje (EnumDeviceDrivers – adresy widoczne tylko z SeDebugPrivilege).
#    Tylko odczyt, nic nie zmienia. Wyniki: Program Files\COD Godmode\system_watki_RRRRMMDD_GGMM.csv (chwile ≥450 ms / 3 s) i
#    system_sterowniki.csv (podsumowanie sesji). Kończy się sam: koniec sesji, 5 min bez gry, 8 h. Akcja diag-test – próbka 2 s.
# v4 (10.12.2026, COD Godmode 1.25.1): lista sterowników odświeżana po starcie gry i co ~30 s – w v3 brana raz na starcie, więc wątki
#    sterownika załadowanego później (antycheat gry Randgrid.sys ładuje się ze startem gry) trafiały do sterownika o najbliższym
#    niższym adresie (w sesjach 10.12 – RTCore64.sys, MSI Afterburner). Chwila zapisywana od 900 ms / 3 s (30% rdzenia; w grze
#    proces System prawie zawsze ma ≥450 ms); kolumna podsumowania chwil_30proc (stary nagłówek chwil_450ms – zamieniany raz,
#    stare wartości wyczyszczone).
# v5 (11.12.2026, COD Godmode 1.27.0): na czas gry tryb wydajności Windows (EcoQoS + priorytet „poniżej normalnego”) dla programów
#    w tle uruchomionych jako administrator (Legion Toolkit, MSI Afterburner, Rainmeter, SteelSeries GG) – COD Godmode bez uprawnień
#    administratora ich nie zmieni; z opcją tloE także przypięcie do rdzeni oszczędnych (CPU sets). Po grze wraca (sesja-koniec,
#    także po awarii – Strażnik). Tylko procesy z tej listy; gry nie otwieramy.
param([switch]$Instaluj, [string]$Uzytkownik, [string]$Wymiana, [switch]$Test, [switch]$Probkuj)

$wersjaPomocnika = 5
$tloAdminNazwy = @('Lenovo Legion Toolkit', 'LenovoLegionToolkit', 'MSIAfterburner', 'Rainmeter', 'SteelSeriesGGEZ')   # v5: działają jako administrator
$ErrorActionPreference = 'Continue'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch {}
$kat = Join-Path $env:ProgramFiles 'COD Godmode'
$stanP = Join-Path $kat 'pomocnik_stan.json'
$logP = Join-Path $kat 'pomocnik.log'
$zadNazwa = 'COD Godmode - pomocnik'; $zadSciezka = '\COD Godmode\'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$gry = @('cod.exe', 'sp26-cod.exe')

function Log([string]$T) { try { if (-not (Test-Path $kat)) { return }; [IO.File]::AppendAllText($logP, ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $T) + "`r`n", $utf8) } catch {} }
function ConvertTo-Ht($O) {   # JSON → zagnieżdżone hashtable (łatwa edycja stanu)
    if ($null -eq $O) { return $null }
    if ($O -is [System.Management.Automation.PSCustomObject]) { $h = [ordered]@{}; foreach ($p in $O.PSObject.Properties) { $h[$p.Name] = ConvertTo-Ht $p.Value }; return $h }
    if ($O -is [System.Collections.IEnumerable] -and $O -isnot [string]) { return ,@($O | ForEach-Object { ConvertTo-Ht $_ }) }
    return $O
}
function Get-Stan { if (Test-Path $stanP) { try { return (ConvertTo-Ht ([IO.File]::ReadAllText($stanP) | ConvertFrom-Json)) } catch {} }; return [ordered]@{} }
function Save-Stan($S) { $S.zapisano = (Get-Date).ToString('s'); [IO.File]::WriteAllText($stanP, ($S | ConvertTo-Json -Depth 8), $utf8) }
function Test-Admin { try { return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) } catch { return $false } }

# ---------------------------------------------------------------------------------------------------- sieć
function Get-LaczeGlowne {   # karta, przez którą idzie internet (jak kontrola przed startem w COD Godmode)
    try { $r = Find-NetRoute -RemoteIPAddress 1.1.1.1 -ErrorAction Stop | Where-Object { $_.InterfaceIndex } | Select-Object -First 1; if ($r) { return (Get-NetAdapter -InterfaceIndex $r.InterfaceIndex -ErrorAction Stop) } } catch {}
    return $null
}
function Test-Kabel($A) { return [bool]($A -and $A.Status -eq 'Up' -and ([string]$A.PhysicalMediaType -match '802\.3' -or [string]$A.MediaType -eq '802.3') -and [string]$A.PhysicalMediaType -notmatch '802\.11') }
function Get-KartyWifi([int]$Pomin) { @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { [string]$_.PhysicalMediaType -match '802\.11' -and $_.ifIndex -ne $Pomin -and @('Up', 'Disconnected') -contains [string]$_.Status }) }   # bez kart „Not Present” (odłączone adaptery USB)
$kluczeEnergii = @('*EEE', 'EEELinkAdvertisement', 'AdvancedEEE', 'EnableGreenEthernet', 'GigaLite', 'PowerSavingMode', 'EnablePowerSaving', 'ULPMode', 'SavePowerNowEnabled', 'ReduceSpeedOnPowerDown', 'AutoPowerSaveModeEnabled', 'EnableSavePowerNow', 'EnableDynamicPowerGating')
function Get-WartoscWylaczona($P) {   # wartość rejestru oznaczająca „wyłączone” dla właściwości karty
    $dv = @($P.ValidDisplayValues); $rv = @($P.ValidRegistryValues)
    for ($i = 0; $i -lt [Math]::Min($dv.Count, $rv.Count); $i++) { if ([string]$dv[$i] -match '(?i)^(disabled?|off|wyłączon[ey]|wyłącz|wył\.?|nieaktywn[ey])$') { return [string]$rv[$i] } }
    if ($rv -contains '0') { return '0' }
    return $null
}
function Set-SiecBezOszczedzania($S, [bool]$Wl) {
    if (-not $S.siec) { $S.siec = [ordered]@{ wl = $false; karta = ''; zmiany = @() } }
    if ($Wl -and -not $S.siec.wl) {
        $a = Get-LaczeGlowne
        if (-not (Test-Kabel $a)) { return 'karta sieciowa: pominięte – internet nie idzie po kablu' }
        $zm = @()
        foreach ($k in $kluczeEnergii) {
            $p = Get-NetAdapterAdvancedProperty -Name $a.Name -RegistryKeyword $k -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $p) { continue }
            $dis = Get-WartoscWylaczona $p; $teraz = [string](@($p.RegistryValue) -join ',')
            if ($null -eq $dis -or $teraz -eq $dis) { continue }
            try { Set-NetAdapterAdvancedProperty -Name $a.Name -RegistryKeyword $k -RegistryValue $dis -NoRestart -ErrorAction Stop; $zm += [ordered]@{ k = $k; poprzednia = $teraz; nazwa = [string]$p.DisplayName } } catch { Log ("karta sieciowa: $k – " + $_.Exception.Message) }
        }
        if ($zm.Count) { try { Restart-NetAdapter -Name $a.Name -Confirm:$false -ErrorAction Stop } catch { Log ('karta sieciowa: restart – ' + $_.Exception.Message) } }
        $S.siec = [ordered]@{ wl = $true; karta = [string]$a.Name; zmiany = @($zm) }
        return ('karta sieciowa ' + $a.Name + ': ' + $(if ($zm.Count) { 'wyłączone oszczędzanie energii (' + ((@($zm) | ForEach-Object { $_.nazwa }) -join ', ') + ')' } else { 'oszczędzanie energii było już wyłączone' }))
    }
    if (-not $Wl -and $S.siec.wl) {
        $n = [string]$S.siec.karta; $ok = 0
        foreach ($z in @($S.siec.zmiany)) { if (-not $z) { continue }; try { Set-NetAdapterAdvancedProperty -Name $n -RegistryKeyword $z.k -RegistryValue ([string]$z.poprzednia -split ',') -NoRestart -ErrorAction Stop; $ok++ } catch { Log ("karta sieciowa (cofanie): $($z.k) – " + $_.Exception.Message) } }
        if ($ok) { try { Restart-NetAdapter -Name $n -Confirm:$false -ErrorAction Stop } catch {} }
        $S.siec = [ordered]@{ wl = $false; karta = ''; zmiany = @() }
        return ('karta sieciowa ' + $n + ': oszczędzanie energii przywrócone (' + $ok + ')')
    }
    return $null
}

# ---------------------------------------------------------------------------------------------------- priorytet gry (IFEO PerfOptions)
$ifeo = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options'
function Set-PriorytetGry($S, [bool]$Wl) {
    if (-not $S.priorytet) { $S.priorytet = [ordered]@{ wl = $false; poprzednie = [ordered]@{} } }
    if ($Wl -and -not $S.priorytet.wl) {
        $pop = [ordered]@{}
        foreach ($e in $gry) {
            $kE = Join-Path $ifeo $e; $kP = Join-Path $kE 'PerfOptions'
            $st = [ordered]@{ exe = [bool](Test-Path $kE); perf = [bool](Test-Path $kP); cpu = $null; io = $null }
            if ($st.perf) { $v = Get-ItemProperty $kP -ErrorAction SilentlyContinue; if ($null -ne $v.CpuPriorityClass) { $st.cpu = [int]$v.CpuPriorityClass }; if ($null -ne $v.IoPriority) { $st.io = [int]$v.IoPriority } }
            New-Item $kP -Force | Out-Null
            New-ItemProperty $kP -Name 'CpuPriorityClass' -Value 3 -PropertyType DWord -Force | Out-Null   # 3 = wysoki
            New-ItemProperty $kP -Name 'IoPriority' -Value 3 -PropertyType DWord -Force | Out-Null         # 3 = wysoki (Windows może go ograniczyć)
            $pop[$e] = $st
        }
        $S.priorytet = [ordered]@{ wl = $true; poprzednie = $pop }
        return ('priorytet gry: wysoki procesor i dysk dla ' + ($gry -join ', ') + ' (od następnego uruchomienia gry)')
    }
    if (-not $Wl -and $S.priorytet.wl) {
        foreach ($e in $gry) {
            $st = $S.priorytet.poprzednie[$e]; $kE = Join-Path $ifeo $e; $kP = Join-Path $kE 'PerfOptions'
            if (-not (Test-Path $kP)) { continue }
            foreach ($n in 'CpuPriorityClass', 'IoPriority') { $pv = $(if ($st) { $st[$(if ($n -eq 'CpuPriorityClass') { 'cpu' } else { 'io' })] } else { $null }); if ($null -ne $pv) { New-ItemProperty $kP -Name $n -Value ([int]$pv) -PropertyType DWord -Force | Out-Null } else { Remove-ItemProperty $kP -Name $n -ErrorAction SilentlyContinue } }
            if ($st -and -not $st.perf -and -not @((Get-Item $kP).Property).Count -and -not @(Get-ChildItem $kP -ErrorAction SilentlyContinue).Count) { Remove-Item $kP -Force -ErrorAction SilentlyContinue }
            if ($st -and -not $st.exe -and (Test-Path $kE) -and -not @((Get-Item $kE).Property).Count -and -not @(Get-ChildItem $kE -ErrorAction SilentlyContinue).Count) { Remove-Item $kE -Force -ErrorAction SilentlyContinue }
        }
        $S.priorytet = [ordered]@{ wl = $false; poprzednie = [ordered]@{} }
        return 'priorytet gry: przywrócony domyślny'
    }
    return $null
}

# ---------------------------------------------------------------------------------------------------- Microsoft Defender
function Get-FolderGrySteam {   # biblioteka Steam z appmanifest_1938090.acf (Call of Duty) → steamapps\common\<installdir>
    $st = $null; try { $st = ([string](Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath) -replace '/', '\' } catch {}
    if (-not $st) { $st = 'C:\Program Files (x86)\Steam' }
    $bib = @($st.TrimEnd('\'))
    try { $bib += @([regex]::Matches([IO.File]::ReadAllText((Join-Path $st 'steamapps\libraryfolders.vdf')), '"path"\s+"([^"]+)"') | ForEach-Object { ($_.Groups[1].Value -replace '\\\\', '\').TrimEnd('\') }) } catch {}
    foreach ($b in @($bib | Select-Object -Unique)) {
        $m = Join-Path $b 'steamapps\appmanifest_1938090.acf'
        if (Test-Path $m) { try { if ([IO.File]::ReadAllText($m) -match '"installdir"\s+"([^"]+)"') { $f = Join-Path $b ('steamapps\common\' + $matches[1]); if (Test-Path $f) { return $f } } } catch {} }
    }
    return $null
}
function Get-FolderyDefendera($S) {
    $la = $(if ($S.wymiana) { Split-Path (Split-Path ([string]$S.wymiana)) } else { $env:LOCALAPPDATA })   # %LOCALAPPDATA% gracza (z instalacji)
    $l = @(); $g = Get-FolderGrySteam; if ($g) { $l += $g }
    foreach ($p in (Join-Path $la 'NVIDIA\DXCache'), (Join-Path $la 'NVIDIA\GLCache'), (Join-Path $la 'D3DSCache')) { if (Test-Path $p) { $l += $p } }
    return $l
}
function Set-WykluczeniaDefendera($S, [bool]$Wl) {
    if (-not $S.defender) { $S.defender = [ordered]@{ wl = $false; dodane = @() } }
    if ($Wl -and -not $S.defender.wl) {
        $jest = @(); try { $jest = @((Get-MpPreference -ErrorAction Stop).ExclusionPath) } catch { return ('Defender: niedostępny – ' + $_.Exception.Message) }
        $dod = @()
        foreach ($p in @(Get-FolderyDefendera $S)) { if ($jest -contains $p) { continue }; try { Add-MpPreference -ExclusionPath $p -ErrorAction Stop; $dod += $p } catch { Log ("Defender: $p – " + $_.Exception.Message) } }
        $S.defender = [ordered]@{ wl = $true; dodane = @($dod) }
        return ('Defender: wykluczenia ' + $(if ($dod.Count) { ($dod -join ', ') } else { 'były już ustawione' }))
    }
    if (-not $Wl -and $S.defender.wl) {
        $n = 0; foreach ($p in @($S.defender.dodane)) { if (-not $p) { continue }; try { Remove-MpPreference -ExclusionPath ([string]$p) -ErrorAction Stop; $n++ } catch { Log ("Defender (cofanie): $p – " + $_.Exception.Message) } }
        $S.defender = [ordered]@{ wl = $false; dodane = @() }
        return ('Defender: wykluczenia usunięte (' + $n + ')')
    }
    return $null
}

# ---------------------------------------------------------------------------------------------------- v3: diagnostyka procesu System
$sysTyp = @'
using System; using System.Runtime.InteropServices; using System.Collections.Generic; using System.Text;
public static class CodSysWatki {
    [DllImport("ntdll.dll")] static extern int NtQuerySystemInformation(int cls, IntPtr buf, int len, out int ret);
    [DllImport("psapi.dll", SetLastError = true)] static extern bool EnumDeviceDrivers([Out] UIntPtr[] a, uint cb, out uint need);
    [DllImport("psapi.dll", CharSet = CharSet.Unicode)] static extern uint GetDeviceDriverBaseNameW(UIntPtr b, StringBuilder n, uint sz);
    // wątki procesu System (PID 4) z migawki systemu (bez otwierania procesów): [adres startu, czas CPU w 100 ns, id wątku]
    public static ulong[][] Probka() {
        int len = 1 << 20; IntPtr buf = IntPtr.Zero; int ret;
        for (int proba = 0; proba < 6; proba++) {
            buf = Marshal.AllocHGlobal(len);
            int st = NtQuerySystemInformation(5, buf, len, out ret);
            if (st == unchecked((int)0xC0000004)) { Marshal.FreeHGlobal(buf); buf = IntPtr.Zero; len = Math.Max(len * 2, ret + 65536); continue; }
            if (st != 0) { Marshal.FreeHGlobal(buf); return null; }
            break;
        }
        if (buf == IntPtr.Zero) return null;
        try {
            long off = 0;
            while (true) {
                IntPtr p = new IntPtr(buf.ToInt64() + off);
                int next = Marshal.ReadInt32(p, 0); int n = Marshal.ReadInt32(p, 4);
                if (Marshal.ReadIntPtr(p, 0x50).ToInt64() == 4) {
                    ulong[][] r = new ulong[n][];
                    for (int i = 0; i < n; i++) {
                        IntPtr t = new IntPtr(p.ToInt64() + 0x100 + (long)i * 0x50);
                        long czas = Marshal.ReadInt64(t, 0) + Marshal.ReadInt64(t, 8);
                        r[i] = new ulong[] { unchecked((ulong)Marshal.ReadIntPtr(t, 0x20).ToInt64()), (ulong)czas, (ulong)Marshal.ReadIntPtr(t, 0x30).ToInt64() };
                    }
                    return r;
                }
                if (next == 0) break; off += next;
            }
        } finally { Marshal.FreeHGlobal(buf); }
        return null;
    }
    // sterowniki jądra: adresy bazowe rosnąco + nazwy (adresy niezerowe tylko z włączonym SeDebugPrivilege – pomocnik)
    public static KeyValuePair<ulong, string>[] Sterowniki() {
        uint need; EnumDeviceDrivers(null, 0, out need);
        UIntPtr[] a = new UIntPtr[need / (uint)UIntPtr.Size]; if (a.Length == 0 || !EnumDeviceDrivers(a, need, out need)) return new KeyValuePair<ulong, string>[0];
        List<KeyValuePair<ulong, string>> l = new List<KeyValuePair<ulong, string>>();
        foreach (UIntPtr b in a) { if (b.ToUInt64() == 0) continue; StringBuilder sb = new StringBuilder(260); GetDeviceDriverBaseNameW(b, sb, 260); l.Add(new KeyValuePair<ulong, string>(b.ToUInt64(), sb.ToString())); }
        l.Sort((x, y) => x.Key.CompareTo(y.Key)); return l.ToArray();
    }
    public static string Modul(KeyValuePair<ulong, string>[] s, ulong adr) {
        if (adr == 0 || s.Length == 0) return "?";
        int lo = 0, hi = s.Length - 1, best = -1;
        while (lo <= hi) { int m = (lo + hi) / 2; if (s[m].Key <= adr) { best = m; lo = m + 1; } else hi = m - 1; }
        return best < 0 ? "?" : s[best].Value;
    }
    static Dictionary<ulong, ulong> pop = null;
    public static Dictionary<string, double> Suma = new Dictionary<string, double>();
    public static double Razem = 0; public static int Probek = 0;
    // krok co kilka sekund: czas CPU wątków Systemu od poprzedniej próbki (ms) w podziale na sterownik startu wątku
    public static Dictionary<string, double> Krok(KeyValuePair<ulong, string>[] s) {
        ulong[][] a = Probka(); if (a == null) return null;
        Dictionary<ulong, ulong> teraz = new Dictionary<ulong, ulong>(a.Length); Dictionary<string, double> mod = new Dictionary<string, double>();
        foreach (ulong[] x in a) {
            teraz[x[2]] = x[1]; ulong p;
            if (pop != null && pop.TryGetValue(x[2], out p) && x[1] > p) { double d = (x[1] - p) / 10000.0; string m = Modul(s, x[0]); double v; mod.TryGetValue(m, out v); mod[m] = v + d; }
        }
        bool pierwsza = (pop == null); pop = teraz; if (pierwsza) return null;
        Probek++; foreach (KeyValuePair<string, double> kv in mod) { double v; Suma.TryGetValue(kv.Key, out v); Suma[kv.Key] = v + kv.Value; Razem += kv.Value; }
        return mod;
    }
    public static double Razem_(Dictionary<string, double> d) { double t = 0; foreach (double v in d.Values) t += v; return t; }
    public static string Top(Dictionary<string, double> d, int ile, double proc) {   // proc > 0: udział w % tej sumy zamiast ms
        List<KeyValuePair<string, double>> l = new List<KeyValuePair<string, double>>(d); l.Sort((x, y) => y.Value.CompareTo(x.Value));
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < l.Count && i < ile; i++) { if (sb.Length > 0) sb.Append('|'); sb.Append(l[i].Key).Append(' ').Append(proc > 0 ? Math.Round(100.0 * l[i].Value / proc).ToString() + '%' : ((long)Math.Round(l[i].Value)).ToString()); }
        return sb.ToString();
    }
}
'@
function Initialize-SysWatki {   # klasa + włączone SeDebugPrivilege (adresy sterowników); $true = adresy dostępne
    try { [void][Diagnostics.Process]::EnterDebugMode() } catch {}
    if (-not ('CodSysWatki' -as [type])) { Add-Type -TypeDefinition $sysTyp -ErrorAction Stop }
    return ([CodSysWatki]::Sterowniki().Count -gt 0)
}
function Start-Probkowanie {   # osobny proces pomocnika na czas gry (zadanie kończy się od razu, próbkowanie trwa dalej)
    try {
        $cel = Join-Path $kat 'Pomocnik_COD.ps1'; if (-not (Test-Path $cel)) { return 'diagnostyka procesu System: brak pliku pomocnika w Program Files' }
        $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $p = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\conhost.exe') -ArgumentList ('--headless "' + $ps + '" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + $cel + '" -Probkuj') -WindowStyle Hidden -PassThru -ErrorAction Stop
        return ('diagnostyka procesu System: włączona na czas gry (proces ' + $p.Id + ', próbki co 3 s)')
    } catch { return ('diagnostyka procesu System: nie uruchomiona – ' + $_.Exception.Message) }
}
function Invoke-Probkowanie {   # pętla procesu -Probkuj
    try { [Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal' } catch {}
    $pidP = Join-Path $kat 'probkowanie.pid'   # jeden proces próbkowania naraz
    try { if (Test-Path $pidP) { $sp0 = [int]([IO.File]::ReadAllText($pidP).Trim()); if ($sp0 -and $sp0 -ne $PID -and (Get-Process -Id $sp0 -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -eq 'powershell' -and $_.StartTime -le (Get-Item $pidP).LastWriteTime })) { return } } } catch {}   # ten sam proces (nie PID użyty ponownie po restarcie)
    try { [IO.File]::WriteAllText($pidP, [string]$PID, $utf8) } catch {}
    try { Invoke-ProbkowaniePetla } finally { try { Remove-Item $pidP -Force -ErrorAction SilentlyContinue } catch {} }
}
function Invoke-ProbkowaniePetla {
    $adresy = $false; try { $adresy = Initialize-SysWatki } catch { Log ('diagnostyka procesu System: ' + $_.Exception.Message); return }
    $ster = [CodSysWatki]::Sterowniki(); $start = Get-Date
    $plik = Join-Path $kat ('system_watki_{0:yyyyMMdd_HHmm}.csv' -f $start)
    try { [IO.File]::WriteAllText($plik, "czas;system_ms;moduly`r`n", $utf8) } catch { Log ('diagnostyka procesu System: ' + $_.Exception.Message); return }
    Log ('diagnostyka procesu System: start (' + $(if ($adresy) { 'sterowników: ' + $ster.Count } else { 'BEZ adresów sterowników – tylko suma' }) + ')')
    $ostGra = $start; $graBylo = $false; $ostStan = $start; $powod = 'limit 8 h'; $nZap = 0; $nKrok = 0
    while (((Get-Date) - $start).TotalHours -lt 8) {
        Start-Sleep -Seconds 3
        $t = Get-Date
        if (($t - $ostStan).TotalSeconds -ge 6) { $ostStan = $t; $st = Get-Stan; if ($st.Contains('wersja') -and -not ($st.sesja -and $st.sesja.aktywna)) { $powod = 'koniec sesji'; break } }   # nieudany odczyt (zapis w toku) – bez przerywania
        if (@(Get-Process -Name 'cod', 'sp26-cod' -ErrorAction SilentlyContinue).Count) { $ostGra = $t; if (-not $graBylo) { try { $ster = [CodSysWatki]::Sterowniki() } catch {} }; $graBylo = $true }   # po nazwie – bez uchwytu do gry; v4: sterowniki gry
        elseif (($t - $ostGra).TotalMinutes -ge $(if ($graBylo) { 5 } else { 15 })) { $powod = $(if ($graBylo) { '5 min bez gry' } else { 'gra nie wystartowała w 15 min' }); break }
        $nKrok++; if (($nKrok % 10) -eq 0) { try { $ster = [CodSysWatki]::Sterowniki() } catch {} }   # v4: sterowniki załadowane w trakcie (np. antycheat)
        $m = $null; try { $m = [CodSysWatki]::Krok($ster) } catch {}
        if (-not $m) { continue }
        $tot = [CodSysWatki]::Razem_($m)
        if ($tot -ge 900 -and $nZap -lt 20000) { $nZap++; try { [IO.File]::AppendAllText($plik, ('{0:HH:mm:ss};{1};{2}' -f $t, [int][Math]::Round($tot), [CodSysWatki]::Top($m, 4, 0)) + "`r`n", $utf8) } catch {} }   # v4: próg 30% rdzenia
    }
    $koniec = Get-Date; $n = [CodSysWatki]::Probek; $raz = [CodSysWatki]::Razem
    $rdz = $(if ($n) { [Math]::Round(100.0 * $raz / ($n * 3000.0), 1) } else { 0 })
    $mod = [CodSysWatki]::Top([CodSysWatki]::Suma, 6, [Math]::Max($raz, 1))
    $sp = Join-Path $kat 'system_sterowniki.csv'
    try {
        if (-not (Test-Path $sp)) { [IO.File]::WriteAllText($sp, "data;start;koniec;minuty;rdzen_proc;chwil_30proc;adresy;moduly;plik`r`n", $utf8) }
        else {   # v4: nagłówek v3 (chwil_450ms) → chwil_30proc, stare liczby (inny próg) wyczyszczone
            $lin = [IO.File]::ReadAllLines($sp, $utf8)
            if ($lin.Count -and $lin[0] -match 'chwil_450ms') { $lin[0] = $lin[0].Replace('chwil_450ms', 'chwil_30proc'); for ($i = 1; $i -lt $lin.Count; $i++) { $c = $lin[$i] -split ';'; if ($c.Count -ge 6) { $c[5] = ''; $lin[$i] = $c -join ';' } }; [IO.File]::WriteAllLines($sp, $lin, $utf8) }
        }
        [IO.File]::AppendAllText($sp, (@($start.ToString('yyyy-MM-dd'), $start.ToString('HH:mm'), $koniec.ToString('HH:mm'), [int][Math]::Round(($koniec - $start).TotalMinutes), ([string]$rdz).Replace('.', ','), $nZap, $(if ($adresy) { 'tak' } else { 'nie' }), $mod, (Split-Path $plik -Leaf)) -join ';') + "`r`n", $utf8)
    } catch {}
    try { Get-ChildItem $kat -Filter 'system_watki_*.csv' -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -Skip 30 | Remove-Item -Force -ErrorAction SilentlyContinue } catch {}
    Log ('diagnostyka procesu System: koniec (' + $powod + ') – śr. ' + ([string]$rdz).Replace('.', ',') + '% jednego rdzenia, chwil ≥30% rdzenia: ' + $nZap + $(if ($mod) { ' · ' + ($mod -replace '\|', ', ') } else { '' }))
}
# ---------------------------------------------------------------------------------------------------- v5: programy w tle (administrator)
$tloTyp = @'
using System; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class CodPomTlo {
    [StructLayout(LayoutKind.Sequential)] struct Stan { public uint Wersja; public uint Maska; public uint Wartosc; }
    [DllImport("kernel32.dll", SetLastError = true)] static extern IntPtr OpenProcess(uint dostep, bool dziedzicz, uint pid);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetProcessInformation(IntPtr h, int klasa, ref Stan s, uint rozmiar);
    [DllImport("kernel32.dll", SetLastError = true)] static extern uint GetPriorityClass(IntPtr h);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetPriorityClass(IntPtr h, uint p);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool GetSystemCpuSetInformation(IntPtr info, uint len, out uint ret, IntPtr proc, uint flags);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetProcessDefaultCpuSets(IntPtr h, uint[] ids, uint n);
    const uint Dostep = 0x0200 | 0x1000 | 0x2000;
    public static uint Wlacz(uint pid, uint[] rdzE) {   // EcoQoS + BELOW_NORMAL (gdy był NORMAL) + opcjonalnie rdzenie oszczędne; poprzedni priorytet albo 0
        IntPtr h = OpenProcess(Dostep, false, pid); if (h == IntPtr.Zero) return 0;
        try {
            uint pop = GetPriorityClass(h); if (pop == 0) return 0;
            Stan s = new Stan { Wersja = 1, Maska = 1, Wartosc = 1 };
            if (!SetProcessInformation(h, 4, ref s, (uint)Marshal.SizeOf(typeof(Stan)))) return 0;
            if (pop == 0x20) SetPriorityClass(h, 0x4000);
            if (rdzE != null && rdzE.Length > 0) SetProcessDefaultCpuSets(h, rdzE, (uint)rdzE.Length);
            return pop;
        } finally { CloseHandle(h); }
    }
    public static bool Wylacz(uint pid, uint pop) {
        IntPtr h = OpenProcess(Dostep, false, pid); if (h == IntPtr.Zero) return false;
        try {
            Stan s = new Stan { Wersja = 1, Maska = 0, Wartosc = 0 };
            bool ok = SetProcessInformation(h, 4, ref s, (uint)Marshal.SizeOf(typeof(Stan)));
            SetProcessDefaultCpuSets(h, null, 0);
            if (pop != 0 && pop != 0x4000 && GetPriorityClass(h) == 0x4000) SetPriorityClass(h, pop);
            return ok;
        } finally { CloseHandle(h); }
    }
    public static uint[] RdzenieE() {
        uint len; GetSystemCpuSetInformation(IntPtr.Zero, 0, out len, IntPtr.Zero, 0); if (len == 0) return new uint[0];
        IntPtr buf = Marshal.AllocHGlobal((int)len);
        try {
            if (!GetSystemCpuSetInformation(buf, len, out len, IntPtr.Zero, 0)) return new uint[0];
            List<uint> ids = new List<uint>(); List<byte> kl = new List<byte>(); int off = 0;
            while (off + 20 <= (int)len) { int rozm = Marshal.ReadInt32(buf, off); if (rozm <= 0) break; if (Marshal.ReadInt32(buf, off + 4) == 0) { ids.Add((uint)Marshal.ReadInt32(buf, off + 8)); kl.Add(Marshal.ReadByte(buf, off + 18)); } off += rozm; }
            if (kl.Count == 0) return new uint[0];
            byte mn = 255, mx = 0; foreach (byte b in kl) { if (b < mn) mn = b; if (b > mx) mx = b; }
            if (mn == mx) return new uint[0];
            List<uint> w = new List<uint>(); for (int i = 0; i < ids.Count; i++) if (kl[i] == mn) w.Add(ids[i]);
            return w.ToArray();
        } finally { Marshal.FreeHGlobal(buf); }
    }
}
'@
function Start-TloAdmin($Ses, [bool]$RdzenieE) {
    try { if (-not ('CodPomTlo' -as [type])) { Add-Type -TypeDefinition $tloTyp -ErrorAction Stop } } catch { return ('programy w tle (administrator): ' + $_.Exception.Message) }
    $rdz = $null; if ($RdzenieE) { try { $rdz = [CodPomTlo]::RdzenieE(); if (-not $rdz -or $rdz.Length -eq 0) { $rdz = $null } } catch { $rdz = $null } }
    $lista = @()
    foreach ($p in @(Get-Process -Name $tloAdminNazwy -ErrorAction SilentlyContinue)) {
        $st = ''; try { $st = [string]$p.StartTime.Ticks } catch { continue }
        $pop = 0; try { $pop = [CodPomTlo]::Wlacz([uint32]$p.Id, [uint32[]]$rdz) } catch {}
        if ($pop) { $lista += [ordered]@{ pid = [int]$p.Id; start = $st; nazwa = [string]$p.ProcessName; pop = [int]$pop } }
    }
    $Ses.tlo = @($lista)
    if (-not $lista.Count) { return 'programy w tle (administrator): brak działających' }
    return ('programy w tle (administrator) w trybie wydajności' + $(if ($rdz) { ' na rdzeniach oszczędnych' } else { '' }) + ': ' + ((@($lista | ForEach-Object { $_.nazwa }) | Select-Object -Unique) -join ', '))
}
function Stop-TloAdmin($Lista) {
    $l = @($Lista | Where-Object { $_ -and $_.pid }); if (-not $l.Count) { return $null }
    try { if (-not ('CodPomTlo' -as [type])) { Add-Type -TypeDefinition $tloTyp -ErrorAction Stop } } catch { return ('programy w tle (administrator): ' + $_.Exception.Message) }
    $n = 0
    foreach ($x in $l) {
        $p = Get-Process -Id ([int]$x.pid) -ErrorAction SilentlyContinue; if (-not $p) { continue }
        $st = ''; try { $st = [string]$p.StartTime.Ticks } catch {}
        if ($st -ne [string]$x.start) { continue }   # inny proces z tym samym numerem
        try { if ([CodPomTlo]::Wylacz([uint32]$x.pid, [uint32]$x.pop)) { $n++ } } catch {}
    }
    return ('programy w tle (administrator): tryb wydajności wyłączony (' + $n + ' z ' + $l.Count + ')')
}
function Get-DiagTest {   # akcja diag-test: dwie migawki co 2 s, bez zapisu plików
    $adresy = Initialize-SysWatki; $ster = [CodSysWatki]::Sterowniki(); $a = [CodSysWatki]::Probka()
    $w = @('wątków procesu System: ' + @($a).Count + ' · z adresem startu: ' + @($a | Where-Object { $_[0] -ne 0 }).Count + ' · sterowników z adresem: ' + $ster.Count)
    [void][CodSysWatki]::Krok($ster); Start-Sleep -Seconds 2; $m = [CodSysWatki]::Krok($ster)
    if ($m) { $w += ('2 s: ' + [int][CodSysWatki]::Razem_($m) + ' ms CPU · ' + ([CodSysWatki]::Top($m, 5, 0) -replace '\|', ', ')) }
    return $w
}

# ---------------------------------------------------------------------------------------------------- na czas gry
$wuKlucz = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
$wuNazwy = @('PauseUpdatesStartTime', 'PauseUpdatesExpiryTime', 'PauseFeatureUpdatesStartTime', 'PauseFeatureUpdatesEndTime', 'PauseQualityUpdatesStartTime', 'PauseQualityUpdatesEndTime')
function Test-InstalacjaTrwa {   # TiWorker pracuje (instalacja w toku) – wtedy nie zatrzymujemy usług
    try {
        $a = @(Get-Process TiWorker -ErrorAction SilentlyContinue); if (-not $a.Count) { return $false }
        $c0 = 0.0; foreach ($x in $a) { $c0 += $x.TotalProcessorTime.TotalMilliseconds }
        Start-Sleep -Milliseconds 700
        $c1 = 0.0; foreach ($x in @(Get-Process TiWorker -ErrorAction SilentlyContinue)) { $c1 += $x.TotalProcessorTime.TotalMilliseconds }
        return (($c1 - $c0) -gt 8)
    } catch { return $true }
}
function Start-Sesja($S, $O) {
    $w = @()
    if ($S.sesja -and $S.sesja.aktywna) { $w += 'sesja już trwa – bez zmian' ; return $w }
    $ses = [ordered]@{ aktywna = $true; start = (Get-Date).ToString('s'); wu = $null; uslugi = @(); wifi = @() }
    if ($O.wu) {
        $p = Get-ItemProperty $wuKlucz -ErrorAction SilentlyContinue
        $exp = $null; try { if ($p -and $p.PauseUpdatesExpiryTime) { $exp = [datetime]::Parse([string]$p.PauseUpdatesExpiryTime, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal) } } catch {}
        if ($exp -and $exp -gt (Get-Date).ToUniversalTime().AddHours(12)) { $w += 'Windows Update: już wstrzymany przez Ciebie – bez zmian' }
        else {
            $pop = [ordered]@{}; foreach ($n in $wuNazwy) { $pop[$n] = $(if ($p -and $null -ne $p.$n) { [string]$p.$n } else { $null }) }
            $f = 'yyyy-MM-ddTHH:mm:ssZ'; $t0 = (Get-Date).ToUniversalTime().ToString($f); $t1 = (Get-Date).ToUniversalTime().AddHours(12).ToString($f)
            if (-not (Test-Path $wuKlucz)) { New-Item $wuKlucz -Force | Out-Null }
            foreach ($n in 'PauseUpdatesStartTime', 'PauseFeatureUpdatesStartTime', 'PauseQualityUpdatesStartTime') { New-ItemProperty $wuKlucz -Name $n -Value $t0 -PropertyType String -Force | Out-Null }
            foreach ($n in 'PauseUpdatesExpiryTime', 'PauseFeatureUpdatesEndTime', 'PauseQualityUpdatesEndTime') { New-ItemProperty $wuKlucz -Name $n -Value $t1 -PropertyType String -Force | Out-Null }
            $ses.wu = [ordered]@{ poprzednie = $pop; do = $t1 }
            $w += 'Windows Update: wstrzymany na czas gry (sam wygaśnie po 12 h)'
        }
        if (Test-InstalacjaTrwa) { $w += 'Windows Update: instalacja w toku – usług nie zatrzymuję' }
        else { foreach ($u in 'wuauserv', 'BITS', 'DoSvc') { try { $sv = Get-Service $u -ErrorAction Stop; if ($sv.Status -eq 'Running') { Stop-Service $u -Force -ErrorAction Stop; $ses.uslugi += $u } } catch { Log ("usługa $u – " + $_.Exception.Message) } } }
    }
    if ($O.indeks) { try { $sv = Get-Service WSearch -ErrorAction Stop; if ($sv.Status -eq 'Running') { Stop-Service WSearch -Force -ErrorAction Stop; $ses.uslugi += 'WSearch' } } catch { Log ('usługa WSearch – ' + $_.Exception.Message) } }
    if (@($ses.uslugi).Count) { $w += ('zatrzymane na czas gry: ' + (@($ses.uslugi) -join ', ')) }
    if ($O.wifi) {
        $a = Get-LaczeGlowne
        if (Test-Kabel $a) { foreach ($x in (Get-KartyWifi $a.ifIndex)) { if ($x.Status -eq 'Disabled') { continue }; try { Disable-NetAdapter -Name $x.Name -Confirm:$false -ErrorAction Stop; $ses.wifi += [string]$x.Name } catch { Log ("Wi-Fi $($x.Name) – " + $_.Exception.Message) } }; if (@($ses.wifi).Count) { $w += ('Wi-Fi wyłączone na czas gry: ' + (@($ses.wifi) -join ', ')) } }
        else { $w += 'Wi-Fi: zostaje – internet nie idzie po kablu' }
    }
    $S.sesja = $ses
    if ($O.tlo) { $w += Start-TloAdmin $ses ([bool]$O.tloE) }   # v5: przed zapisem sesji (lista do cofnięcia trafia do stanu)
    if ($O.diag) { $w += Start-Probkowanie }   # v3: po zapisaniu sesji (proces próbkowania czyta stan sesji)
    return $w
}
function Stop-Sesja($S) {
    $w = @()
    if (-not $S.sesja -or -not $S.sesja.aktywna) { return @('sesja nie trwała – bez zmian') }
    $ses = $S.sesja
    foreach ($x in @($ses.wifi)) { if (-not $x) { continue }; try { Enable-NetAdapter -Name ([string]$x) -Confirm:$false -ErrorAction Stop; $w += "Wi-Fi włączone: $x" } catch { $w += "Wi-Fi ${x}: nie udało się włączyć – " + $_.Exception.Message } }
    if ($ses.wu) {
        $p = Get-ItemProperty $wuKlucz -ErrorAction SilentlyContinue
        if ($p -and [string]$p.PauseUpdatesExpiryTime -eq [string]$ses.wu.do) {
            foreach ($n in $wuNazwy) { $v = $ses.wu.poprzednie[$n]; if ($null -eq $v) { Remove-ItemProperty $wuKlucz -Name $n -ErrorAction SilentlyContinue } else { New-ItemProperty $wuKlucz -Name $n -Value ([string]$v) -PropertyType String -Force | Out-Null } }
            $w += 'Windows Update: wznowiony'
        } else { $w += 'Windows Update: pauza zmieniona w międzyczasie – zostawiam' }
    }
    foreach ($u in @($ses.uslugi)) { if (-not $u) { continue }; try { Start-Service ([string]$u) -ErrorAction Stop } catch { Log ("usługa $u (start) – " + $_.Exception.Message) } }
    if (@($ses.uslugi).Count) { $w += ('wznowione: ' + (@($ses.uslugi) -join ', ')) }
    if ($ses.tlo) { $rT = Stop-TloAdmin $ses.tlo; if ($rT) { $w += $rT } }   # v5
    $S.sesja = [ordered]@{ aktywna = $false; koniec = (Get-Date).ToString('s') }
    return $w
}

function Restore-PozostalosciV1($S) {   # v2: jednorazowo – to, czego v1 nie cofnął po grze (wg własnego dziennika)
    if ($S.naprawaV1) { return @() }
    $w = @(); $wyl = @{}; $usl = @{}
    try {
        if (Test-Path $logP) {
            foreach ($l in [IO.File]::ReadAllLines($logP, $utf8)) {
                if ($l -match 'sesja-start: Wi-Fi wyłączone na czas gry: (.+)$') { foreach ($n in ($matches[1] -split ', ')) { if ($n.Trim()) { $wyl[$n.Trim()] = $true } } }
                elseif ($l -match 'sesja-koniec: Wi-Fi włączone: (.+)$') { $wyl.Remove($matches[1].Trim()) }
                elseif ($l -match 'sesja-start: zatrzymane na czas gry: (.+)$') { foreach ($n in ($matches[1] -split ', ')) { if ($n.Trim()) { $usl[$n.Trim()] = $true } } }
            }
        }
        foreach ($n in @($wyl.Keys)) {
            $k = Get-NetAdapter -Name $n -ErrorAction SilentlyContinue
            if ($k -and $k.Status -eq 'Disabled') { try { Enable-NetAdapter -Name $n -Confirm:$false -ErrorAction Stop; $w += "naprawa po v1: Wi-Fi włączone: $n" } catch { $w += "naprawa po v1: Wi-Fi ${n}: nie udało się włączyć – " + $_.Exception.Message } }
        }
        foreach ($u in @($usl.Keys)) {
            try { $sv = Get-Service $u -ErrorAction Stop; if ($sv.Status -ne 'Running' -and [string]$sv.StartType -eq 'Automatic') { Start-Service $u -ErrorAction Stop; $w += "naprawa po v1: usługa uruchomiona: $u" } } catch { Log ("naprawa po v1: usługa $u – " + $_.Exception.Message) }
        }
    } catch { $w += 'naprawa po v1: ' + $_.Exception.Message }
    $S.naprawaV1 = (Get-Date).ToString('s')
    if (-not $w.Count) { $w += 'naprawa po v1: nic do naprawienia' }
    return $w
}

# ---------------------------------------------------------------------------------------------------- test (bez zmian, bez uprawnień)
if ($Test) {
    $a = Get-LaczeGlowne
    'pomocnik v' + $wersjaPomocnika + ' · administrator: ' + (Test-Admin)
    'łącze: ' + $(if ($a) { $a.Name + ' (' + $a.PhysicalMediaType + ', ' + $a.Status + ') · kabel: ' + (Test-Kabel $a) } else { 'brak' })
    'Wi-Fi do wyłączenia: ' + $(if ($a -and (Test-Kabel $a)) { ((Get-KartyWifi $a.ifIndex) | ForEach-Object { $_.Name + ' (' + $_.Status + ')' }) -join ', ' } else { '— (nie po kablu)' })
    $kl = @(); if ($a) { foreach ($k in $kluczeEnergii) { $p = Get-NetAdapterAdvancedProperty -Name $a.Name -RegistryKeyword $k -ErrorAction SilentlyContinue | Select-Object -First 1; if ($p) { $kl += ($p.DisplayName + '=' + $p.DisplayValue + ' → ' + (Get-WartoscWylaczona $p)) } } }
    'oszczędzanie energii karty: ' + $(if ($kl.Count) { $kl -join ' · ' } else { 'brak takich właściwości' })
    'folder gry: ' + (Get-FolderGrySteam)
    'foldery Defendera: ' + ((Get-FolderyDefendera ([ordered]@{ wymiana = (Join-Path $env:LOCALAPPDATA 'COD_Godmode\pomocnik') })) -join ' · ')
    $p = Get-ItemProperty $wuKlucz -ErrorAction SilentlyContinue; 'Windows Update – pauza teraz: ' + $(if ($p -and $p.PauseUpdatesExpiryTime) { $p.PauseUpdatesExpiryTime } else { 'brak' })
    'IFEO cod.exe PerfOptions: ' + (Test-Path (Join-Path $ifeo 'cod.exe\PerfOptions'))
    'TiWorker pracuje: ' + (Test-InstalacjaTrwa)
    try { if (-not ('CodPomTlo' -as [type])) { Add-Type -TypeDefinition $tloTyp -ErrorAction Stop }; 'rdzenie oszczędne (CPU sets): ' + @([CodPomTlo]::RdzenieE()).Count + ' · programy w tle (administrator) teraz: ' + ((@(Get-Process -Name $tloAdminNazwy -ErrorAction SilentlyContinue | ForEach-Object { $_.ProcessName }) | Select-Object -Unique) -join ', ') } catch { 'rdzenie oszczędne: błąd – ' + $_.Exception.Message }   # v5
    try { [void](Initialize-SysWatki); $a = [CodSysWatki]::Probka(); 'proces System (migawka): wątków ' + @($a).Count + ' · z adresem startu ' + @($a | Where-Object { $_[0] -ne 0 }).Count + ' (bez administratora 0)' } catch { 'proces System (migawka): błąd – ' + $_.Exception.Message }
    exit
}

# ---------------------------------------------------------------------------------------------------- v3: próbkowanie procesu System (osobny proces na czas gry)
if ($Probkuj) { Invoke-Probkowanie; exit }

# ---------------------------------------------------------------------------------------------------- instalacja (z okna zgody administratora)
if ($Instaluj) {
    if (-not (Test-Admin)) { 'Brak uprawnień administratora'; exit 1 }
    New-Item -ItemType Directory -Force -Path $kat | Out-Null
    $cel = Join-Path $kat 'Pomocnik_COD.ps1'
    if ($PSCommandPath -and ($PSCommandPath -ne $cel)) { Copy-Item $PSCommandPath $cel -Force }
    if (-not $Uzytkownik) { $Uzytkownik = "$env:USERDOMAIN\$env:USERNAME" }
    if (-not $Wymiana) { $Wymiana = Join-Path $env:LOCALAPPDATA 'COD_Godmode\pomocnik' }
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $akc = New-ScheduledTaskAction -Execute (Join-Path $env:SystemRoot 'System32\conhost.exe') -Argument ('--headless "' + $ps + '" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + $cel + '"')
    $pri = New-ScheduledTaskPrincipal -UserId $Uzytkownik -LogonType Interactive -RunLevel Highest
    $set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 3) -MultipleInstances Queue
    Register-ScheduledTask -TaskName $zadNazwa -TaskPath $zadSciezka -Action $akc -Principal $pri -Settings $set -Force -Description 'COD Godmode: zmiany w Windows na czas gry i na stałe (z cofaniem). Uruchamiane tylko przez COD Godmode; usuwanie: Ustawienia → System → Usuń pomocnika.' | Out-Null
    $S = Get-Stan; $S.wersja = $wersjaPomocnika; $S.uzytkownik = $Uzytkownik; $S.wymiana = $Wymiana; $S.zainstalowano = (Get-Date).ToString('s')
    foreach ($k in 'sesja', 'siec', 'priorytet', 'defender') { if (-not $S.Contains($k)) { $S[$k] = $null } }
    Log ("instalacja v$wersjaPomocnika (zadanie $zadSciezka$zadNazwa, użytkownik $Uzytkownik)")
    foreach ($x in @(Restore-PozostalosciV1 $S)) { Log $x }   # v2: od razu przy aktualizacji z v1
    Save-Stan $S
    'OK'
    exit 0
}

# ---------------------------------------------------------------------------------------------------- prośby od COD Godmode (uruchomienie z zadania)
$S = Get-Stan
if (-not $S.wymiana -or -not (Test-Path ([string]$S.wymiana))) { Log 'brak folderu próśb'; exit }
if (-not $S.naprawaV1) { foreach ($x in @(Restore-PozostalosciV1 $S)) { Log $x }; Save-Stan $S }   # v2: gdyby aktualizacja ominęła naprawę
$prosby = @(Get-ChildItem ([string]$S.wymiana) -Filter 'pomocnik_zadanie_*.json' -ErrorAction SilentlyContinue | Sort-Object Name)
foreach ($f in $prosby) {
    $z = $null; try { $z = [IO.File]::ReadAllText($f.FullName) | ConvertFrom-Json } catch {}
    try { Remove-Item $f.FullName -Force } catch {}
    if (-not $z -or -not $z.akcja) { continue }
    $wiek = 0; try { $wiek = ((Get-Date) - [datetime]::Parse([string]$z.czas, [Globalization.CultureInfo]::InvariantCulture)).TotalMinutes } catch {}
    $wyn = @(); $ok = $true
    try {
        if ($wiek -gt 30 -and [string]$z.akcja -ne 'sesja-koniec') { $wyn += 'prośba sprzed ponad 30 min – pominięta' }
        else {
            switch ([string]$z.akcja) {
                'sesja-start' { $wyn += Start-Sesja $S @{ wu = [bool]$z.opcje.wu; indeks = [bool]$z.opcje.indeks; wifi = [bool]$z.opcje.wifi; diag = [bool]$z.opcje.diag; tlo = [bool]$z.opcje.tlo; tloE = [bool]$z.opcje.tloE } }   # v3: diag; v5: tlo, tloE
                'sesja-koniec' { $wyn += Stop-Sesja $S }
                'konfiguruj' {
                    foreach ($r in @((Set-SiecBezOszczedzania $S ([bool]$z.opcje.siec)), (Set-PriorytetGry $S ([bool]$z.opcje.priorytet)), (Set-WykluczeniaDefendera $S ([bool]$z.opcje.defender)))) { if ($r) { $wyn += $r } }
                    if (-not $wyn.Count) { $wyn += 'bez zmian' }
                }
                'stan' { $wyn += 'pomocnik v' + $wersjaPomocnika + ' działa' }
                'diag-test' { $wyn += Get-DiagTest }   # v3: tylko odczyt
                'usun' {
                    if ($S.sesja -and $S.sesja.aktywna) { $wyn += Stop-Sesja $S }
                    foreach ($r in @((Set-SiecBezOszczedzania $S $false), (Set-PriorytetGry $S $false), (Set-WykluczeniaDefendera $S $false))) { if ($r) { $wyn += $r } }
                    $wyn += 'pomocnik usunięty'
                }
                default { $ok = $false; $wyn += ('nieznana akcja: ' + [string]$z.akcja) }
            }
        }
    } catch { $ok = $false; $wyn += ('błąd: ' + $_.Exception.Message) }
    foreach ($x in $wyn) { Log ([string]$z.akcja + ': ' + $x) }
    try { [IO.File]::WriteAllText((Join-Path ([string]$S.wymiana) ('pomocnik_wynik_' + [string]$z.id + '.json')), ([ordered]@{ id = [string]$z.id; akcja = [string]$z.akcja; ok = $ok; wynik = @($wyn); czas = (Get-Date).ToString('s') } | ConvertTo-Json -Depth 4), $utf8) } catch {}
    if ([string]$z.akcja -eq 'usun') {
        try { Unregister-ScheduledTask -TaskName $zadNazwa -TaskPath $zadSciezka -Confirm:$false -ErrorAction Stop } catch { Log ('usuwanie zadania – ' + $_.Exception.Message) }
        try { Remove-Item $kat -Recurse -Force -ErrorAction Stop } catch {}
        exit
    }
    Save-Stan $S
}
