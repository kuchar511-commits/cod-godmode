// Wszystko, czego tryb gry dotyka w systemie – w jednym miejscu, żeby dało się to podmienić w testach.
// Procesu gry nikt nie otwiera ani nie zamyka siłą: tylko lista procesów, okna i zwykłe „zamknij” (jak kliknięcie X).
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Diagnostics.Eventing.Reader;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Win32;

namespace Steadyframe.Core
{
    public sealed class OknoProgramu { public IntPtr H; public string Tytul = ""; public uint Pid; public bool Widoczne; }
    public sealed class AwariaWindows { public DateTime Czas; public DateTime? Start; public string Program = "", Modul = "", Kod = ""; public int Pid; }

    /// <summary>Tryb wydajności Windows (EcoQoS) i rdzenie oszczędne dla programów w tle.</summary>
    public static class Oszczedne
    {
        [StructLayout(LayoutKind.Sequential)] struct Stan { public uint Wersja, Maska, Wartosc; } const uint Dostep = 0x0200 | 0x1000, Normalny = 0x20, PonizejNormalnego = 0x4000;
        [DllImport("kernel32.dll", SetLastError = true)] static extern IntPtr OpenProcess(uint dostep, bool dziedzicz, uint pid); [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h); [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetProcessInformation(IntPtr h, int klasa, ref Stan s, uint rozmiar);
        [DllImport("kernel32.dll", SetLastError = true)] static extern uint GetPriorityClass(IntPtr h); [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetPriorityClass(IntPtr h, uint p); [DllImport("kernel32.dll", SetLastError = true)] static extern bool GetSystemCpuSetInformation(IntPtr info, uint len, out uint ret, IntPtr proc, uint flags); [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetProcessDefaultCpuSets(IntPtr h, uint[] ids, uint n);
        static bool Eco(IntPtr h, bool wl) { Stan s = new Stan { Wersja = 1, Maska = wl ? 1u : 0u, Wartosc = wl ? 1u : 0u }; return SetProcessInformation(h, 4, ref s, (uint)Marshal.SizeOf(typeof(Stan))); }
        /// <summary>Zwraca poprzedni priorytet; 0 = nie udało się.</summary>
        public static uint Wlacz(uint pid) { IntPtr h = OpenProcess(Dostep, false, pid); if (h == IntPtr.Zero) return 0; try { uint p = GetPriorityClass(h); if (p == 0 || !Eco(h, true)) return 0; if (p == Normalny) SetPriorityClass(h, PonizejNormalnego); return p; } finally { CloseHandle(h); } }
        /// <summary>O trybie znów decyduje system; priorytet wraca tylko, gdy nadal jest nasz.</summary>
        public static bool Wylacz(uint pid, uint pop) { IntPtr h = OpenProcess(Dostep, false, pid); if (h == IntPtr.Zero) return false; try { bool ok = Eco(h, false); if (pop != 0 && pop != PonizejNormalnego && GetPriorityClass(h) == PonizejNormalnego) SetPriorityClass(h, pop); return ok; } finally { CloseHandle(h); } }
        static uint[] rdzenie;
        /// <summary>Rdzenie o najniższej klasie wydajności; pusta = procesor bez podziału na P i E.</summary>
        public static uint[] RdzenieE()
        {
            if (rdzenie != null) return rdzenie; uint len; GetSystemCpuSetInformation(IntPtr.Zero, 0, out len, IntPtr.Zero, 0); if (len == 0) return rdzenie = new uint[0]; IntPtr b = Marshal.AllocHGlobal((int)len);
            try
            {
                if (!GetSystemCpuSetInformation(b, len, out len, IntPtr.Zero, 0)) return rdzenie = new uint[0]; List<KeyValuePair<uint, byte>> l = new List<KeyValuePair<uint, byte>>(); int off = 0;
                while (off + 20 <= (int)len) { int r = Marshal.ReadInt32(b, off); if (r <= 0) break; if (Marshal.ReadInt32(b, off + 4) == 0) l.Add(new KeyValuePair<uint, byte>((uint)Marshal.ReadInt32(b, off + 8), Marshal.ReadByte(b, off + 18))); off += r; }
                if (l.Count == 0 || l.Min(x => x.Value) == l.Max(x => x.Value)) return rdzenie = new uint[0]; byte mn = l.Min(x => x.Value); return rdzenie = l.Where(x => x.Value == mn).Select(x => x.Key).ToArray();
            }
            finally { Marshal.FreeHGlobal(b); }
        }
        public static bool Przypnij(uint pid, uint[] ids) { IntPtr h = OpenProcess(0x2000 | 0x1000, false, pid); if (h == IntPtr.Zero) return false; try { return ids != null && ids.Length > 0 ? SetProcessDefaultCpuSets(h, ids, (uint)ids.Length) : SetProcessDefaultCpuSets(h, null, 0); } finally { CloseHandle(h); } }
    }

    public class SystemGry
    {
        public static readonly string[] Gra = { "cod", "sp26-cod", "cod25-cod", "cod24-cod" };
        delegate bool EnumProc(IntPtr h, IntPtr l); [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid); [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h); [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l); [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n); [DllImport("user32.dll")] static extern bool AllowSetForegroundWindow(uint pid);
        [DllImport("powrprof.dll")] static extern uint PowerSetActiveOverlayScheme(Guid g);

        public virtual DateTime Teraz { get { return DateTime.Now; } }
        public virtual void Spij(int ms) { System.Threading.Thread.Sleep(ms); }
        /// <summary>Czy proces z pliku stanu nadal prowadzi tryb gry (numer procesu bywa użyty ponownie – liczy się też nazwa i czas startu).</summary>
        public virtual bool ZyjeTrybGry(StanTrybuGry x) { string n = x.Program.Length > 0 ? x.Program : "powershell"; return Lista(n).Any(p => p.Id == (uint)x.Pid && p.Start <= x.Start.AddMinutes(1)); }
        // ---------- procesy i okna ----------
        /// <summary>Procesy o podanych nazwach (bez .exe) z migawki systemu – bez otwierania.</summary>
        public virtual List<Procesy.P> Lista(params string[] nazwy) { return Procesy.Lista(nazwy); }
        public virtual string[] NazwyOd(string poczatek) { return Procesy.Wszystkie().Select(x => Regex.Replace(x.Nazwa, @"\.exe$", "", RegexOptions.IgnoreCase)).Where(x => x.StartsWith(poczatek, StringComparison.OrdinalIgnoreCase)).Distinct(StringComparer.OrdinalIgnoreCase).ToArray(); }
        public bool Dziala(params string[] nazwy) { return Lista(nazwy).Count > 0; }
        public virtual List<OknoProgramu> Okna(IEnumerable<uint> pidy)
        {
            HashSet<uint> z = new HashSet<uint>(pidy); List<OknoProgramu> l = new List<OknoProgramu>(); if (z.Count == 0) return l;
            EnumWindows(delegate(IntPtr h, IntPtr p) { uint q; GetWindowThreadProcessId(h, out q); if (z.Contains(q)) { StringBuilder s = new StringBuilder(256); GetWindowText(h, s, 256); l.Add(new OknoProgramu { H = h, Pid = q, Tytul = s.ToString(), Widoczne = IsWindowVisible(h) }); } return true; }, IntPtr.Zero); return l;
        }
        public virtual void ZamknijOkno(OknoProgramu o) { PostMessage(o.H, 0x10, IntPtr.Zero, IntPtr.Zero); }   // WM_CLOSE
        /// <summary>Koniec siłą – nigdy dla procesów gry.</summary>
        public virtual void Zakoncz(params string[] nazwy)
        {
            foreach (string n in nazwy) { if (Gra.Contains(n, StringComparer.OrdinalIgnoreCase)) throw new InvalidOperationException("procesu gry nie zamykamy siłą"); foreach (Process p in Process.GetProcessesByName(n)) using (p) try { p.Kill(); } catch (InvalidOperationException) { } catch (System.ComponentModel.Win32Exception) { } }
        }
        public virtual void Uruchom_(string plik, string arg) { using (Process.Start(new ProcessStartInfo(plik, arg) { UseShellExecute = true })) { } }
        public virtual void PozwolNaFokus() { AllowSetForegroundWindow(uint.MaxValue); }   // bez tego gra startuje jako okno bez ramki
        // ---------- Legion, zasilanie ----------
        public virtual bool Legion { get { return File.Exists(Sprawdzenie.LegionExe); } }
        public virtual string LegionTryb() { if (!Legion) return ""; string t = (Uruchom.Program(Sprawdzenie.LegionExe, "feature get power-mode", 5000) ?? "").Split('\n')[0].Trim(); return Regex.IsMatch(t, "^[a-z]+$") ? t : ""; }
        public virtual bool LegionUstaw(string t) { return Legion && Regex.IsMatch(t, "^[a-z]+$") && Uruchom.Program(Sprawdzenie.LegionExe, "feature set power-mode " + t, 8000) != null; }
        public virtual bool LegionAkcja(string n) { return Legion && Uruchom.Program(Sprawdzenie.LegionExe, "qa " + n, 8000) != null; }
        public virtual string ZasilanieTeraz() { return Zasilanie.Teraz(); }
        public virtual bool ZasilanieUstaw(string g) { return PowerSetActiveOverlayScheme(new Guid(g)) == 0; }
        // ---------- rdzenie oszczędne ----------
        public virtual uint Eco(uint pid) { return Oszczedne.Wlacz(pid); } public virtual bool BezEco(uint pid, uint pop) { return Oszczedne.Wylacz(pid, pop); }
        public virtual bool NaRdzenieE(uint pid) { uint[] e = Oszczedne.RdzenieE(); return e.Length > 0 && Oszczedne.Przypnij(pid, e); } public virtual bool ZwolnijRdzenie(uint pid) { return Oszczedne.Przypnij(pid, null); }
        // ---------- OneDrive, Steam ----------
        public virtual string OneDrive()
        {
            string t = Registry.GetValue(@"HKEY_CURRENT_USER\Software\Microsoft\OneDrive", "OneDriveTrigger", null) as string; if (!string.IsNullOrEmpty(t) && File.Exists(t)) return t; string pf = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles);
            return new[] { Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Microsoft\OneDrive\OneDrive.exe"), pf + @"\Microsoft OneDrive\OneDrive.exe", Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86) + @"\Microsoft OneDrive\OneDrive.exe" }.FirstOrDefault(File.Exists) ?? pf + @"\Microsoft OneDrive\OneDrive.exe";
        }
        public virtual string Steam() { return Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam", "SteamExe", null) as string ?? ""; }
        public virtual bool SteamPokazujeGre() { object v = Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam", "RunningAppID", null); return v is int && (int)v == 1938090; }
        // ---------- dziennik Windows ----------
        static long Liczba(object v) { string s = Convert.ToString(v, Liczby.IC).Trim(); long l; if (s.StartsWith("0x", StringComparison.OrdinalIgnoreCase)) return long.TryParse(s.Substring(2), System.Globalization.NumberStyles.HexNumber, Liczby.IC, out l) ? l : 0; return long.TryParse(s, out l) ? l : 0; }
        static List<EventRecord> Zdarzenia(string dziennik, string warunek, DateTime od, int ile)
        {
            List<EventRecord> l = new List<EventRecord>(); try { using (EventLogReader r = new EventLogReader(new EventLogQuery(dziennik, PathType.LogName, "*[System[" + warunek + " and TimeCreated[@SystemTime>='" + od.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ", Liczby.IC) + "']]]") { ReverseDirection = true })) for (EventRecord e; l.Count < ile && (e = r.ReadEvent()) != null; ) l.Add(e); } catch (EventLogException) { } return l;
        }
        /// <summary>Awarie gry zapisane przez Windows, od najnowszej.</summary>
        public virtual List<AwariaWindows> Awarie(DateTime od)
        {
            List<AwariaWindows> w = new List<AwariaWindows>(); foreach (EventRecord e in Zdarzenia("Application", "Provider[@Name='Application Error'] and (EventID=1000)", od, 50)) using (e)
            {
                IList<EventProperty> p = e.Properties; if (p.Count < 7) continue; string n = Convert.ToString(p[0].Value, Liczby.IC); if (!Regex.IsMatch(n, "^(" + string.Join("|", Gra) + @")\.exe$", RegexOptions.IgnoreCase)) continue; AwariaWindows a = new AwariaWindows { Czas = e.TimeCreated ?? od, Program = n, Modul = Convert.ToString(p[3].Value, Liczby.IC), Kod = Regex.Replace(Convert.ToString(p[6].Value, Liczby.IC), "^0x", "") };
                if (p.Count > 8) a.Pid = (int)Liczba(p[8].Value); if (p.Count > 9) { long s = Liczba(p[9].Value); if (s > 0) a.Start = DateTime.FromFileTime(s); } w.Add(a);
            } return w;
        }
        public virtual bool ByloUspienie(DateTime od) { List<EventRecord> l = Zdarzenia("System", "Provider[@Name='Microsoft-Windows-Kernel-Power' or @Name='Microsoft-Windows-Power-Troubleshooter'] and (EventID=42 or EventID=107 or EventID=1)", od, 1); foreach (EventRecord e in l) e.Dispose(); return l.Count > 0; }
    }
}
