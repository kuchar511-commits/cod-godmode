// Sprawdzenie gotowości do gry: komputer, sieć, sterownik, Windows, gra, ustawienia. Tylko odczyt – niczego nie zmienia i nie dotyka gry.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net.NetworkInformation;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.Win32;

namespace Steadyframe.Core
{
    public sealed class StanAnteny { public double Przeszkody, Utrata; public double? Opozn; public bool Zaslonieta; public List<string> Alarmy = new List<string>(); public string Aktualizacja = ""; }
    public static class Antena
    {
        static readonly Dictionary<string, string> Opisy = new Dictionary<string, string> { { "thermalThrottle", "przegrzanie anteny (zwolnienie)" }, { "thermalShutdown", "przegrzanie anteny (wyłączenie)" }, { "motorsStuck", "silniki anteny zablokowane" }, { "mastNotNearVertical", "antena przechylona" }, { "slowEthernetSpeeds", "wolny kabel anteny" }, { "unexpectedLocation", "nieoczekiwana lokalizacja" }, { "isHeating", "grzanie (topienie śniegu)" }, { "powerSupplyThermalThrottle", "przegrzanie zasilacza" }, { "lowerSignalThanPredicted", "słabszy sygnał niż zwykle" }, { "obstructionMapReset", "mapa przeszkód zresetowana" }, { "roaming", "roaming" } };
        public static bool Odpowiada() { using (System.Net.Sockets.TcpClient c = new System.Net.Sockets.TcpClient()) { try { return c.ConnectAsync("192.168.100.1", 9200).Wait(300) && c.Connected; } catch (AggregateException) { return false; } } }
        /// <summary>Odpowiedź anteny (gRPC przez grpcurl) albo null.</summary>
        public static JObj Zapytaj(string grpcurl, string metoda, int sek) { if (!File.Exists(grpcurl) || !Odpowiada()) return null; string o = Uruchom.Program(grpcurl, "-plaintext -max-time " + sek + " -d \"{\\\"" + metoda + "\\\":{}}\" 192.168.100.1:9200 SpaceX.API.Device.Device/Handle", (sek + 2) * 1000); if (string.IsNullOrEmpty(o)) return null; try { return Json.Obiekt(o); } catch (FormatException) { return null; } }
        public static StanAnteny Stan(string grpcurl) { JObj j = Zapytaj(grpcurl, "get_status", 4); return j == null ? null : ZJson(j.O("dishGetStatus")); }
        public static StanAnteny ZJson(JObj d)
        {
            if (d == null) return null; StanAnteny s = new StanAnteny { Opozn = d.L("popPingLatencyMs"), Utrata = d.L("popPingDropRate") ?? 0, Aktualizacja = d.T("softwareUpdateState") }; JObj a = d.O("alerts"), o = d.O("obstructionStats"); if (a != null) foreach (string k in a.Klucze) if (a[k] is bool && (bool)a[k]) { string n; s.Alarmy.Add(Opisy.TryGetValue(k, out n) ? n : k); } if (o != null) { s.Przeszkody = (o.L("fractionObstructed") ?? 0) * 100; s.Zaslonieta = o.B("currentlyObstructed"); } return s;
        }
    }

    public static class Uruchom
    {
        /// <summary>Program konsolowy bez okna; wyjście albo null (błąd, za długo).</summary>
        public static string Program(string exe, string arg, int ms)
        {
            try { using (Process p = Process.Start(new ProcessStartInfo(exe, arg) { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, StandardOutputEncoding = System.Text.Encoding.UTF8 })) { Task<string> t = p.StandardOutput.ReadToEndAsync(); if (!p.WaitForExit(ms)) { try { p.Kill(); } catch (InvalidOperationException) { } return null; } return p.ExitCode == 0 && t.Wait(2000) ? t.Result : null; } } catch (System.ComponentModel.Win32Exception) { return null; }
        }
    }

    public sealed class KartaWSystemie { public string Nazwa = "", Producent = "", Wersja = ""; public DateTime? Od; public double Pamiec; }
    public static class Komputer
    {
        [StructLayout(LayoutKind.Sequential)] struct Zas { public byte Linia, Bateria, Procent, Oszcz; public int Czas, Pelny; } [DllImport("kernel32.dll")] static extern bool GetSystemPowerStatus(out Zas z);
        [StructLayout(LayoutKind.Sequential)] class Pam { public uint Dl = 64, Obc; public ulong Razem, Wolne, A, B, C, D, E; } [DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx([In, Out] Pam m); [DllImport("iphlpapi.dll")] static extern int GetBestInterface(uint ip, out int idx);
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Dd { public int cb; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Nazwa; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Opis; public int Flagi; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Id; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Klucz; }
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Dm { [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Nazwa; public short V1, V2, Rozm, Dod; public int Pola, X, Y, Obrot, Stal; public short Kol, Dup, Yr, Tt, Coll; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Form; public short Log; public int Bity, Szer, Wys, Flagi, Hz, I1, I2, I3, I4, I5, I6, I7, I8; }
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplayDevices(string d, uint i, ref Dd dd, uint f); [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplaySettings(string d, int tryb, ref Dm m);
        [DllImport("nvml.dll")] static extern int nvmlInit_v2(); [DllImport("nvml.dll")] static extern int nvmlShutdown(); [DllImport("nvml.dll")] static extern int nvmlDeviceGetHandleByIndex_v2(uint i, out IntPtr d); [DllImport("nvml.dll")] static extern int nvmlDeviceGetEnforcedPowerLimit(IntPtr d, out uint mw); [DllImport("nvml.dll")] static extern int nvmlSystemGetDriverVersion(byte[] b, uint n);

        public static object Rej(string k, string n) { return Registry.GetValue(k, n, null); } static bool Rej(string k, string n, int v) { object o = Rej(k, n); return o is int && (int)o == v; }
        /// <summary>zasilacz (komputer stacjonarny = tak), czy jest bateria, procent.</summary>
        public static bool Zasilacz(out bool bateria, out int? proc) { Zas z; bateria = false; proc = null; if (!GetSystemPowerStatus(out z) || (z.Bateria & 128) != 0 || z.Bateria == 255) return true; bateria = true; proc = z.Procent <= 100 ? (int?)z.Procent : null; return z.Linia == 1; }
        public static double PamiecGB() { Pam m = new Pam(); return GlobalMemoryStatusEx(m) ? m.Razem / 1073741824.0 : -1; } public static double WolnaPamiecGB() { Pam m = new Pam(); return GlobalMemoryStatusEx(m) ? m.Wolne / 1073741824.0 : -1; }
        /// <summary>Sterownik i limit mocy z NVML; null / 0 = brak karty NVIDIA.</summary>
        public static string Nvidia(out int moc)
        {
            moc = 0; try { if (nvmlInit_v2() != 0) return null; try { byte[] b = new byte[80]; string w = nvmlSystemGetDriverVersion(b, 80) == 0 ? System.Text.Encoding.ASCII.GetString(b).TrimEnd('\0') : null; IntPtr d; uint mw; if (nvmlDeviceGetHandleByIndex_v2(0, out d) == 0 && nvmlDeviceGetEnforcedPowerLimit(d, out mw) == 0) moc = (int)Math.Round(mw / 1000.0); return w; } finally { nvmlShutdown(); } } catch (DllNotFoundException) { return null; } catch (EntryPointNotFoundException) { return null; }
        }
        public static string WersjaNv(string dv) { string[] c = (dv ?? "").Split('.'); string s = string.Concat(c.Skip(Math.Max(0, c.Length - 2))); if (!Regex.IsMatch(s, @"^\d{5,}$")) return null; s = s.Substring(s.Length - 5); return s.Substring(0, 3) + "." + s.Substring(3); }

        static IEnumerable<Dd> Ekrany() { for (uint i = 0; ; i++) { Dd d = new Dd(); d.cb = Marshal.SizeOf(typeof(Dd)); if (!EnumDisplayDevices(null, i, ref d, 0)) yield break; yield return d; } }
        /// <summary>Karta z największą pamięcią dedykowaną wśród widocznych w Windows (rejestr sterowników).</summary>
        public static KartaWSystemie Karta()
        {
            HashSet<string> obecne = new HashSet<string>(Ekrany().Select(x => (x.Opis ?? "").Trim()), StringComparer.OrdinalIgnoreCase); List<KartaWSystemie> l = new List<KartaWSystemie>();
            using (RegistryKey k = Registry.LocalMachine.OpenSubKey(@"SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}")) if (k != null) foreach (string n in k.GetSubKeyNames().Where(x => Regex.IsMatch(x, @"^\d{4}$")))
            {
                RegistryKey s; try { s = k.OpenSubKey(n); } catch (System.Security.SecurityException) { continue; } if (s == null) continue; using (s)
                {
                    string o = ((s.GetValue("DriverDesc") as string) ?? "").Trim(), dv = (s.GetValue("DriverVersion") as string) ?? "", id = ((s.GetValue("MatchingDeviceId") as string) ?? "").ToLowerInvariant(), ol = o.ToLowerInvariant(); if (o.Length == 0 || dv.Length == 0) continue; string p = id.Contains("ven_10de") ? "NVIDIA" : id.Contains("ven_1002") || id.Contains("ven_1022") ? "AMD" : id.Contains("ven_8086") ? "Intel" : ol.Contains("nvidia") ? "NVIDIA" : Regex.IsMatch(ol, @"\bamd\b|radeon") ? "AMD" : ol.Contains("intel") ? "Intel" : null; if (p == null) continue;
                    double mem = 0; foreach (string z in new[] { "HardwareInformation.qwMemorySize", "HardwareInformation.MemorySize" }) { object m = s.GetValue(z); byte[] b = m as byte[]; if (b != null) mem = b.Length >= 8 ? BitConverter.ToUInt64(b, 0) : b.Length >= 4 ? BitConverter.ToUInt32(b, 0) : 0; else if (m is long) mem = (long)m; else if (m is int) mem = (uint)(int)m; if (mem > 0) break; }
                    string w = p == "NVIDIA" ? WersjaNv(dv) : p == "AMD" ? s.GetValue("RadeonSoftwareVersion") as string : null; DateTime od; bool jest = DateTime.TryParseExact((s.GetValue("DriverDate") as string) ?? "", "M-d-yyyy", Liczby.IC, System.Globalization.DateTimeStyles.None, out od); l.Add(new KartaWSystemie { Nazwa = o, Producent = p, Wersja = string.IsNullOrEmpty(w) ? dv : w, Od = jest ? od : (DateTime?)null, Pamiec = mem });
                }
            }
            List<KartaWSystemie> q = l.Where(x => obecne.Count == 0 || obecne.Contains(x.Nazwa)).ToList(); return (q.Count > 0 ? q : l).OrderByDescending(x => x.Pamiec).ThenBy(x => x.Producent == "NVIDIA" ? 0 : x.Producent == "AMD" ? 1 : 2).FirstOrDefault();
        }
        static int Hz(int v) { return v == 59 || v == 119 || v == 143 || v == 164 || v == 239 || v == 359 ? v + 1 : v; }   // Windows podaje np. 239,99 Hz jako 239
        /// <summary>Odświeżanie ekranu karty do gier: teraz i najwyższe przy tej rozdzielczości.</summary>
        public static bool Ekran(out int teraz, out int maks, out string opis)
        {
            teraz = maks = 0; opis = ""; Dd? w = Ekrany().Where(x => (x.Flagi & 1) != 0).OrderByDescending(x => (x.Opis ?? "").IndexOf("NVIDIA", StringComparison.OrdinalIgnoreCase) >= 0).ThenByDescending(x => (x.Flagi & 4) != 0).Cast<Dd?>().FirstOrDefault(); if (!w.HasValue) return false; Dm m = new Dm(); m.Rozm = (short)Marshal.SizeOf(typeof(Dm)); if (!EnumDisplaySettings(w.Value.Nazwa, -1, ref m)) return false; int s = m.Szer, h = m.Wys, t = m.Hz;
            int mx = t; for (int i = 0; ; i++) { Dm n = new Dm(); n.Rozm = (short)Marshal.SizeOf(typeof(Dm)); if (!EnumDisplaySettings(w.Value.Nazwa, i, ref n)) break; if (n.Szer == s && n.Wys == h) mx = Math.Max(mx, n.Hz); } teraz = Hz(t); maks = Hz(mx); opis = s + "×" + h + " @ " + teraz + " Hz"; return true;
        }
        /// <summary>true = kabel, false = Wi-Fi, null = nie wiadomo (trasa do 1.1.1.1).</summary>
        public static bool? Kabel()
        {
            int idx; if (GetBestInterface(0x01010101, out idx) != 0) return null; foreach (NetworkInterface n in NetworkInterface.GetAllNetworkInterfaces()) { int i; try { i = n.GetIPProperties().GetIPv4Properties().Index; } catch (NetworkInformationException) { continue; } if (i == idx) return !(n.NetworkInterfaceType == NetworkInterfaceType.Wireless80211 || Regex.IsMatch(n.Description, @"Wi-?Fi|Wireless|802\.11", RegexOptions.IgnoreCase)); } return null;
        }
        public static bool MaPrawaKlatek() { using (WindowsIdentity u = WindowsIdentity.GetCurrent()) return u.Groups.Any(g => g.Value == "S-1-5-32-559") || new WindowsPrincipal(u).IsInRole(WindowsBuiltInRole.Administrator); }
        public static bool WindowsInstaluje() { long a = Cpu("TiWorker"); if (a < 0) return false; Thread.Sleep(800); return Cpu("TiWorker") - a >= 80000; }   // TiWorker zostaje kilka minut po instalacji
        static long Cpu(string n) { List<Procesy.P> l = Procesy.Lista(new[] { n }); return l.Count == 0 ? -1 : l.Sum(x => x.Cpu); }
        public static string Nazwa()
        {
            foreach (string k in new[] { "SystemFamily", "SystemVersion", "SystemProductName" }) { string v = ((Rej(@"HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\BIOS", k) as string) ?? "").Trim(); if (v.Length > 0 && !Regex.IsMatch(v, "to be filled|default string|system product name|not applicable|^none$|^[0-9a-f]{6,}$", RegexOptions.IgnoreCase) && !Regex.IsMatch(v, "^[A-Z0-9_-]{2,12}$")) return Regex.Replace(v, @"\s+\d{2}[A-Z]{2,}[A-Z0-9]*$", "").Trim(); } return Environment.MachineName;
        }
        public static List<string> UstawieniaWindows()   // tylko odczyt; co i gdzie przestawić – w treści uwagi
        {
            List<string> u = new List<string>(); if (Rej(@"HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\GraphicsDrivers", "HwSchMode", 1)) u.Add("harmonogram GPU (HAGS) wyłączony – Frame Generation go wymaga: Ustawienia → System → Ekran → Grafika"); if (Rej(@"HKEY_CURRENT_USER\Software\Microsoft\GameBar", "AutoGameModeEnabled", 0)) u.Add("tryb gry Windows wyłączony: Ustawienia → Granie → Tryb gry");
            if (Rej(@"HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\GameDVR", "HistoricalCaptureEnabled", 1)) u.Add("Xbox Game Bar nagrywa w tle: Ustawienia → Granie → Przechwytywanie → Nagrywaj, co się stało"); return u;
        }
    }

    public static class Sprawdzenie
    {
        static readonly System.Globalization.CultureInfo Pl = System.Globalization.CultureInfo.GetCultureInfo("pl-PL");
        /// <summary>Mediana, wahania i utrata serii; null w liście = brak odpowiedzi.</summary>
        public static void Seria(IList<int?> p, Gotowosc g) { List<int> l = p.Where(x => x.HasValue).Select(x => x.Value).ToList(); g.MaSiec = true; g.Utrata = p.Count - l.Count; if (l.Count == 0) return; List<int> s = l.OrderBy(x => x).ToList(); g.Ping = s[(s.Count - 1) / 2]; double w = 0; for (int i = 1; i < l.Count; i++) w += Math.Abs(l[i] - l[i - 1]); g.Wahania = l.Count > 1 ? Math.Round(w / (l.Count - 1)) : 0; }
        static List<int?> Pingi() { List<int?> w = new List<int?>(); using (Ping p = new Ping()) for (int i = 0; i < 10; i++) { int? r = null; try { PingReply o = p.Send("1.1.1.1", 800); if (o.Status == IPStatus.Success) r = (int)o.RoundtripTime; } catch (PingException) { } w.Add(r); Thread.Sleep(150); } return w; }
        /// <summary>Uwagi o sieci i antenie z gotowych pomiarów.</summary>
        public static void UwagiSieci(Gotowosc g, StanAnteny a, bool starlink)
        {
            if (g.Utrata >= 3) g.Uwagi.Add("utrata pakietów przed grą: " + g.Utrata + " z 10 pingów – sprawdź " + (starlink ? "Starlink" : "router") + " i kabel"); else if (g.Wahania >= 15) g.Uwagi.Add("duże wahania pingu przed grą (" + g.Wahania + " ms) – ktoś w domu mocno używa łącza?"); if (a == null) return;
            if (a.Przeszkody >= 0.5) g.Uwagi.Add("antena Starlink zasłonięta " + a.Przeszkody.ToString("0.0", Pl) + "% czasu – sprawdź przeszkody w aplikacji Starlink"); if (a.Alarmy.Count > 0) (a.Alarmy.All(x => x == "słabszy sygnał niż zwykle") && g.Utrata < 3 && (g.Wahania ?? 0) < 15 ? g.Info : g.Uwagi).Add("alarm anteny Starlink: " + string.Join(", ", a.Alarmy)); if (a.Aktualizacja.Length > 0 && a.Aktualizacja != "IDLE") g.Info.Add("antena Starlink: aktualizacja oprogramowania (" + a.Aktualizacja + ")");
        }
        /// <summary>Nowy sterownik albo gra od ostatniego uruchomienia trybu gry.</summary>
        public static string Aktualizacja(JObj poprz, string producent, string sterownik, string gra)
        {
            if (poprz == null) return ""; List<string> z = new List<string>(); string s = poprz.T("sterownik"), b = poprz.T("gra"); if (!string.IsNullOrEmpty(sterownik) && s.Length > 0 && s != sterownik) z.Add("nowy sterownik " + producent + " " + sterownik + " (było " + s + ")"); if (!string.IsNullOrEmpty(gra) && b.Length > 0 && b != gra) z.Add("gra zaktualizowana");
            return z.Count == 0 ? "" : string.Join(", ", z) + " – pierwsze uruchomienie potrwa kilka minut dłużej (gra przebuduje shadery przy logo Ricochet), pierwszy mecz może mieć więcej przycięć; przed pierwszym meczem poczekaj ok. 2 min w menu i zrób benchmark w grze – porównam go z poprzednią wersją";
        }

        /// <summary>Pełne sprawdzenie (ok. 3 s) – wołać poza wątkiem okien.</summary>
        public static Gotowosc Wykonaj(string katalog, string folderGry, Ustawienia u, Platforma pl, Func<bool> graDziala, Action<string> blad)
        {
            Gotowosc g = new Gotowosc { MaKomputer = true, Producent = "NVIDIA" }; Action<string, Action> S = delegate(string n, Action a) { try { a(); } catch (Exception e) { blad("Sprawdzenie – " + n + ": " + e.Message); } };   // jedna nieudana część nie zatrzymuje reszty
            Task<List<int?>> pg = Task.Run(() => Pingi()); Task<StanAnteny> an = Task.Run(() => Antena.Stan(Narzedzia.Plik(katalog, @"Starlink\grpcurl.exe")));
            S("gra", delegate { if (pl.SteamAktualizacja()) g.Uwagi.Add("gra czeka na aktualizację w Steam"); WersjaGry w = pl.WersjaGry(); g.Gra = w != null ? w.W : ""; });
            S("Windows", delegate { using (RegistryKey k = Registry.LocalMachine.OpenSubKey(@"SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired")) if (k != null) g.Uwagi.Add("Windows czeka na restart po aktualizacji"); if (Komputer.WindowsInstaluje()) g.Uwagi.Add("Windows Update instaluje aktualizacje w tle"); const string cv = @"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion"; g.Windows = Komputer.Rej(cv, "CurrentBuild") + "." + Komputer.Rej(cv, "UBR"); });
            S("dysk i pamięć", delegate { double d = new DriveInfo("C").AvailableFreeSpace / 1073741824.0, r = Komputer.WolnaPamiecGB(); g.DyskGB = Math.Round(d); if (d < 30) g.Uwagi.Add("mało miejsca na dysku C: (" + d.ToString("N0", Pl) + " GB)"); if (r >= 0 && r < 8) g.Uwagi.Add("mało wolnej pamięci RAM (" + r.ToString("N1", Pl) + " GB)"); });
            S("karta", delegate { int moc; g.Sterownik = Komputer.Nvidia(out moc) ?? ""; if (moc > 0) g.Moc = moc; if (g.Sterownik.Length == 0) { KartaWSystemie k = Komputer.Karta(); if (k != null) { g.Sterownik = k.Wersja; g.Producent = k.Producent; } } });
            S("ustawienia Windows", delegate { bool b; int? p; if (!Komputer.Zasilacz(out b, out p)) g.Uwagi.Add("laptop pracuje na baterii – podłącz zasilacz"); g.Uwagi.AddRange(Komputer.UstawieniaWindows()); });
            S("ekran", delegate { int t, m; string o; bool ok = Komputer.Ekran(out t, out m, out o); if (ok) g.EkranHz = t; if (ok && t < m - 1) g.Uwagi.Add("monitor działa na " + t + " Hz zamiast " + m + " Hz: Ustawienia → System → Ekran → Zaawansowane ustawienia wyświetlania → Częstotliwość odświeżania"); });
            Wzorzec wz = new Wzorzec(katalog, folderGry, graDziala);
            S("wersje", delegate { string p = Path.Combine(katalog, "Graj_COD.wersje.json"); g.Aktualizacja = Aktualizacja(File.Exists(p) ? Json.Obiekt(File.ReadAllText(p)) : null, g.Producent, g.Sterownik, g.Gra); if (g.Aktualizacja.Length > 0) g.Info.Add(g.Aktualizacja); string s = wz.UwagaGrafiki(); if (s != null) { g.Info.Add(s); g.Aktualizacja = (g.Aktualizacja.Length > 0 ? g.Aktualizacja + "; " : "") + s; } });
            S("sieć", delegate { g.Kabel = Komputer.Kabel(); if (g.Kabel == false) g.Uwagi.Add("gra pójdzie przez Wi-Fi – podłącz kabel sieciowy, Wi-Fi daje skoki pingu"); List<string> st = Platforma.SteamPobiera(); if (st.Count > 0) g.Uwagi.Add("Steam pobiera: " + string.Join(", ", st.Take(2)) + " – wstrzymaj pobieranie na czas gry"); Seria(pg.Result, g); StanAnteny a = an.Result; UwagiSieci(g, a, a != null || File.Exists(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"COD_Godmode\starlink.txt"))); });
            S("pomiar klatek", delegate { if (PomiarKlatek.Znajdz(katalog) != null && !Komputer.MaPrawaKlatek()) g.Uwagi.Add("pomiar klatek czeka na grupę „Performance Log Users” (instrukcja: README)"); });
            S("ustawienia gry", delegate { WynikKontroli k = wz.Kontrola(false); g.MaUstawienia = true; g.Razem = k.Razem; g.Roznice = k.Roznice; g.UwagiUstawien = k.Uwagi; g.BrakWzorca = k.BrakWzorca; });
            S("Legion", delegate { if (File.Exists(LegionExe)) g.LegionTryb = (Uruchom.Program(LegionExe, "feature get power-mode", 5000) ?? "").Split('\n')[0].Trim(); });
            S("historia", delegate { Historia(g, katalog, folderGry, u); }); g.Czas = DateTime.Now; return g;
        }
        public static string LegionExe { get { return @"C:\Program Files\LenovoLegionToolkit\llt.exe"; } }

        /// <summary>Ostatnia sesja, awarie, benchmark po zmianie wersji – z plików historii.</summary>
        public static void Historia(Gotowosc g, string katalog, string folderGry, Ustawienia u)
        {
            ImportAwarii.Aktualizuj(katalog, Path.Combine(Path.GetDirectoryName(folderGry), "crash_reports")); Historia h = new Historia(katalog, PlikGry.Wczytaj(Path.Combine(folderGry, "s.1.0.cod26.txt")), u.TrybGry, DateTime.Now); Func<Wiersz, double?> wa = delegate(Wiersz s) { double? m = s.L("walka_min"), p = s.L("przyc50_walka"); return p.HasValue && m >= 5 ? Math.Round(p.Value * 60.0 / m.Value, 1) : (double?)null; };
            List<Wiersz> l = h.Sesje.Where(s => s.T("fps_limit_proc").Length > 0 && Liczby.Parse0(s["minuty"]) >= 10 && !(s.T("benchmark").Length > 0 && Liczby.Parse0(s["mecze_min"]) < 5)).ToList();   // sam benchmark to nie sesja gry
            g.Sesje = l.Skip(Math.Max(0, l.Count - 8)).Select(s => { string d = s.T("data"); return new SesjaSlupek { D = d.Length >= 10 ? d.Substring(8, 2) + "." + d.Substring(5, 2) : d, Lim = s.L("fps_limit_proc"), Cel = h.Etykieta(s["fps_limit"]), Walka = wa(s), Prog = h.ProgSesji(s.T("plik_lacza"), Progi.Uwaga), Tryb = string.Join("+", h.TrybySesji(s.T("plik_lacza")).Select(SladyTrybu.Krotko)) }; }).ToList();
            if (l.Count > 0) { Wiersz s = l[l.Count - 1]; g.MaOstatnia = true; g.OstData = s.T("data"); g.OstStart = s.T("start"); g.OstLim = s.L("fps_limit_proc"); g.OstCel = h.Etykieta(s["fps_limit"]); g.OstOpozn = s.L("opozn_sr"); g.OstWalka = wa(s); g.OstProg = h.ProgSesji(s.T("plik_lacza"), Progi.Uwaga); }
            AwarieGry a = new AwarieGry(h); g.AwarieMecz = a.Ostatnie(7, "mecz"); if (g.AwarieMecz >= 2) { g.AwariaOpis = a.PrzyczynaWMeczu(7) ?? ""; Awaria o = a.Lista.Where(x => x.Moment == "mecz").OrderBy(x => x.T).LastOrDefault(); g.AwariaOst = o != null ? o.T.ToString("s", Liczby.IC) : ""; }
            BenchPoZmianie b = Benchmarki.PoZmianie(h); if (b != null) { g.MaBench = true; g.BenchPo = b.Po != null; g.BenchDni = (h.Teraz - b.T).TotalDays; g.BenchSkladnik = b.Skladnik; g.BenchWersja = b.Wersja; }
            Wiersz st = Csv.Czytaj(Path.Combine(katalog, "historia_wersji.csv")).LastOrDefault(r => string.Equals(r["skladnik"], "sterownik", StringComparison.OrdinalIgnoreCase) && r.T("od").Length > 0); g.SterownikOd = st != null ? st.T("od") : "";
        }
    }
}
