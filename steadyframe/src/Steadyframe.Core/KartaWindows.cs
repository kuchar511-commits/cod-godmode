// Przeniesione bez zmian z COD Godmode 2.0 (CodGpuWin).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.InteropServices;
using System.Text;

namespace Steadyframe.Core
{
// Odczyt karty graficznej dowolnego producenta (AMD, Intel, NVIDIA) z Windows – bez sterownika producenta i bez dostępu do gry:
// wybór karty: DXGI (najwięcej pamięci dedykowanej, bez karty programowej); obciążenie i pamięć: liczniki „GPU Engine” i
// „GPU Adapter Memory” (te same co Menedżer zadań); temperatura i zegar: D3DKMT (dane wydajności karty z jądra grafiki Windows).
public static class KartaWindows
{
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct DXGI_ADAPTER_DESC1
    {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Description;
        public uint VendorId, DeviceId, SubSysId, Revision;
        public UIntPtr DedicatedVideoMemory, DedicatedSystemMemory, SharedSystemMemory;
        public uint LuidLow; public int LuidHigh;
        public uint Flags;
    }
    [ComImport, Guid("29038f61-3839-4626-91fd-086879011a05"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IDXGIAdapter1
    {
        void _SetPrivateData(); void _SetPrivateDataInterface(); void _GetPrivateData(); void _GetParent();
        void _EnumOutputs(); void _GetDesc(); void _CheckInterfaceSupport();
        [PreserveSig] int GetDesc1(out DXGI_ADAPTER_DESC1 d);
    }
    [ComImport, Guid("770aae78-f26f-4dba-a829-253c83d1b387"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IDXGIFactory1
    {
        void _SetPrivateData(); void _SetPrivateDataInterface(); void _GetPrivateData(); void _GetParent();
        void _EnumAdapters(); void _MakeWindowAssociation(); void _GetWindowAssociation(); void _CreateSwapChain(); void _CreateSoftwareAdapter();
        [PreserveSig] int EnumAdapters1(uint i, out IDXGIAdapter1 a);
    }
    [DllImport("dxgi.dll")] static extern int CreateDXGIFactory1([In] ref Guid riid, out IntPtr f);

    [StructLayout(LayoutKind.Sequential)] struct OPENADAPTERFROMLUID { public uint LuidLow; public int LuidHigh; public uint hAdapter; }
    [StructLayout(LayoutKind.Sequential)] struct CLOSEADAPTER { public uint hAdapter; }
    [StructLayout(LayoutKind.Sequential)] struct QUERYADAPTERINFO { public uint hAdapter; public int Type; public IntPtr pData; public uint DataSize; }
    [StructLayout(LayoutKind.Sequential)] struct ADAPTER_PERFDATA
    {
        public uint PhysicalAdapterIndex;
        public ulong MemoryFrequency, MaxMemoryFrequency, MaxMemoryFrequencyOC, MemoryBandwidth, PCIEBandwidth;
        public uint FanRPM, Power, Temperature;   // Power: dziesiąte części procenta; Temperature: dziesiąte części °C
        public byte PowerStateOverride;
    }
    [StructLayout(LayoutKind.Sequential)] struct NODE_PERFDATA
    {
        public uint NodeOrdinal, PhysicalAdapterIndex;
        public ulong Frequency, MaxFrequency, MaxFrequencyOC;   // Hz
        public uint Voltage, VoltageMax, VoltageMaxOC;
        public ulong MaxTransitionLatency;
    }
    [DllImport("gdi32.dll")] static extern int D3DKMTOpenAdapterFromLuid(ref OPENADAPTERFROMLUID p);
    [DllImport("gdi32.dll")] static extern int D3DKMTCloseAdapter(ref CLOSEADAPTER p);
    [DllImport("gdi32.dll")] static extern int D3DKMTQueryAdapterInfo(ref QUERYADAPTERINFO p);
    const int KMTQAITYPE_NODEPERFDATA = 61, KMTQAITYPE_ADAPTERPERFDATA = 62;

    [DllImport("pdh.dll", CharSet = CharSet.Unicode)] static extern uint PdhOpenQuery(string src, IntPtr user, out IntPtr q);
    [DllImport("pdh.dll", CharSet = CharSet.Unicode, EntryPoint = "PdhAddEnglishCounterW")] static extern uint PdhAddEnglishCounter(IntPtr q, string path, IntPtr user, out IntPtr c);
    [DllImport("pdh.dll")] static extern uint PdhCollectQueryData(IntPtr q);
    [DllImport("pdh.dll", CharSet = CharSet.Unicode, EntryPoint = "PdhGetFormattedCounterArrayW")] static extern uint PdhGetFormattedCounterArray(IntPtr c, uint fmt, ref uint size, out uint count, IntPtr buf);
    [DllImport("pdh.dll")] static extern uint PdhCloseQuery(IntPtr q);
    const uint PDH_MORE_DATA = 0x800007D2, PDH_FMT_DOUBLE = 0x200, PDH_FMT_LARGE = 0x400, PDH_FMT_NOCAP100 = 0x8000;

    static readonly object L = new object();
    static bool ok;
    static uint luidLow; static int luidHigh; static string luidTxt = "";
    static uint hAd; static int wezel = -1; static double pamiecGB = -1;
    static IntPtr q = IntPtr.Zero, cEng = IntPtr.Zero, cMem = IntPtr.Zero;
    static DateTime tZbior = DateTime.MinValue;
    public static string Nazwa = "", Producent = "", Blad = "";
    public static uint VendorId;
    public static bool Zintegrowana;

    static string Prod(uint v, string opis)
    {
        if (v == 0x10DE) return "NVIDIA"; if (v == 0x1002 || v == 0x1022) return "AMD"; if (v == 0x8086) return "Intel";
        if (opis.IndexOf("NVIDIA", StringComparison.OrdinalIgnoreCase) >= 0) return "NVIDIA";
        if (opis.IndexOf("AMD", StringComparison.OrdinalIgnoreCase) >= 0 || opis.IndexOf("Radeon", StringComparison.OrdinalIgnoreCase) >= 0) return "AMD";
        if (opis.IndexOf("Intel", StringComparison.OrdinalIgnoreCase) >= 0) return "Intel";
        return "";
    }

    // Wszystkie karty (do diagnostyki): nazwa | producent | pamięć dedykowana GB | luid
    public static string[] Karty()
    {
        List<string> w = new List<string>();
        try
        {
            Guid g = typeof(IDXGIFactory1).GUID; IntPtr pf;
            if (CreateDXGIFactory1(ref g, out pf) != 0 || pf == IntPtr.Zero) return w.ToArray();
            IDXGIFactory1 f = (IDXGIFactory1)Marshal.GetObjectForIUnknown(pf); Marshal.Release(pf);
            try
            {
                for (uint i = 0; i < 16; i++)
                {
                    IDXGIAdapter1 a; if (f.EnumAdapters1(i, out a) != 0 || a == null) break;
                    try
                    {
                        DXGI_ADAPTER_DESC1 d; if (a.GetDesc1(out d) != 0) continue;
                        w.Add(string.Format(CultureInfo.InvariantCulture, "{0} | {1} | {2:0.0} GB | 0x{3:X8}_0x{4:X8} | flagi {5}", (d.Description ?? "").Trim(), Prod(d.VendorId, d.Description ?? ""),
                            d.DedicatedVideoMemory.ToUInt64() / 1073741824.0, (uint)d.LuidHigh, d.LuidLow, d.Flags));
                    }
                    finally { Marshal.ReleaseComObject(a); }
                }
            }
            finally { Marshal.ReleaseComObject(f); }
        }
        catch (Exception ex) { w.Add("błąd: " + ex.Message); }
        return w.ToArray();
    }

    public static bool Start()
    {
        lock (L)
        {
            if (ok) return true;
            Blad = "";
            try
            {
                Guid g = typeof(IDXGIFactory1).GUID; IntPtr pf;
                int hr = CreateDXGIFactory1(ref g, out pf);
                if (hr != 0 || pf == IntPtr.Zero) { Blad = "DXGI " + hr.ToString("X"); return false; }
                IDXGIFactory1 f = (IDXGIFactory1)Marshal.GetObjectForIUnknown(pf); Marshal.Release(pf);
                ulong najw = 0; bool jest = false;
                try
                {
                    for (uint i = 0; i < 16; i++)
                    {
                        IDXGIAdapter1 a; if (f.EnumAdapters1(i, out a) != 0 || a == null) break;
                        try
                        {
                            DXGI_ADAPTER_DESC1 d; if (a.GetDesc1(out d) != 0) continue;
                            if ((d.Flags & 2) != 0 || d.VendorId == 0x1414) continue;   // karta programowa (Microsoft Basic Render)
                            ulong m = d.DedicatedVideoMemory.ToUInt64();
                            if (!jest || m > najw)
                            {
                                jest = true; najw = m; luidLow = d.LuidLow; luidHigh = d.LuidHigh; VendorId = d.VendorId;
                                Nazwa = (d.Description ?? "").Trim(); Producent = Prod(d.VendorId, Nazwa);
                            }
                        }
                        finally { Marshal.ReleaseComObject(a); }
                    }
                }
                finally { Marshal.ReleaseComObject(f); }
                if (!jest) { Blad = "brak karty"; return false; }
                pamiecGB = najw / 1073741824.0;
                Zintegrowana = najw < 1073741824UL;   // < 1 GB pamięci dedykowanej = karta zintegrowana (pamięć współdzielona z RAM)
                luidTxt = string.Format(CultureInfo.InvariantCulture, "luid_0x{0:X8}_0x{1:X8}", (uint)luidHigh, luidLow);

                OPENADAPTERFROMLUID o = new OPENADAPTERFROMLUID(); o.LuidLow = luidLow; o.LuidHigh = luidHigh;
                if (D3DKMTOpenAdapterFromLuid(ref o) == 0) hAd = o.hAdapter;

                if (PdhOpenQuery(null, IntPtr.Zero, out q) != 0) { q = IntPtr.Zero; Blad = "PDH"; }
                else
                {
                    if (PdhAddEnglishCounter(q, "\\GPU Engine(*)\\Utilization Percentage", IntPtr.Zero, out cEng) != 0) cEng = IntPtr.Zero;
                    if (PdhAddEnglishCounter(q, "\\GPU Adapter Memory(*)\\Dedicated Usage", IntPtr.Zero, out cMem) != 0) cMem = IntPtr.Zero;
                    if (PdhCollectQueryData(q) == 0) tZbior = DateTime.UtcNow;
                }
                ok = (hAd != 0 || cEng != IntPtr.Zero);
                if (!ok && Blad == "") Blad = "brak odczytu";
                return ok;
            }
            catch (Exception ex) { Blad = ex.Message; return false; }
        }
    }

    public static void Stop()
    {
        lock (L)
        {
            try { if (q != IntPtr.Zero) PdhCloseQuery(q); } catch { }
            q = IntPtr.Zero; cEng = IntPtr.Zero; cMem = IntPtr.Zero;
            try { if (hAd != 0) { CLOSEADAPTER c = new CLOSEADAPTER(); c.hAdapter = hAd; D3DKMTCloseAdapter(ref c); } } catch { }
            hAd = 0; ok = false; wezel = -1;
        }
    }

    static List<KeyValuePair<string, double>> Tablica(IntPtr c, uint fmt)
    {
        List<KeyValuePair<string, double>> w = new List<KeyValuePair<string, double>>();
        if (c == IntPtr.Zero) return w;
        uint size = 0, n;
        uint r = PdhGetFormattedCounterArray(c, fmt, ref size, out n, IntPtr.Zero);
        if (r != PDH_MORE_DATA || size == 0) return w;
        IntPtr buf = Marshal.AllocHGlobal((int)size);
        try
        {
            if (PdhGetFormattedCounterArray(c, fmt, ref size, out n, buf) != 0) return w;
            int krok = IntPtr.Size == 8 ? 24 : 16, przes = IntPtr.Size == 8 ? 8 : 4, wart = IntPtr.Size == 8 ? 16 : 8;
            for (int i = 0; i < n; i++)
            {
                IntPtr p = new IntPtr(buf.ToInt64() + (long)i * krok);
                string nazwa = Marshal.PtrToStringUni(Marshal.ReadIntPtr(p));
                int st = Marshal.ReadInt32(new IntPtr(p.ToInt64() + przes));
                if (st != 0 && st != 1) continue;
                long raw = Marshal.ReadInt64(new IntPtr(p.ToInt64() + wart));
                double v = (fmt & PDH_FMT_LARGE) != 0 ? (double)raw : BitConverter.Int64BitsToDouble(raw);
                w.Add(new KeyValuePair<string, double>(nazwa ?? "", v));
            }
        }
        finally { Marshal.FreeHGlobal(buf); }
        return w;
    }

    static T Zapytaj<T>(int typ, T wej, out bool udane) where T : struct
    {
        udane = false;
        int sz = Marshal.SizeOf(typeof(T));
        IntPtr p = Marshal.AllocHGlobal(sz);
        try
        {
            Marshal.StructureToPtr(wej, p, false);
            QUERYADAPTERINFO qi = new QUERYADAPTERINFO(); qi.hAdapter = hAd; qi.Type = typ; qi.pData = p; qi.DataSize = (uint)sz;
            if (D3DKMTQueryAdapterInfo(ref qi) != 0) return wej;
            udane = true;
            return (T)Marshal.PtrToStructure(p, typeof(T));
        }
        finally { Marshal.FreeHGlobal(p); }
    }

    // [temperatura °C, moc W (-1: Windows nie podaje watów), zegar MHz, obciążenie %, powody obniżenia zegara (-1)]; -1 = brak odczytu
    // – ten sam układ co KartaNvidia.Czytaj()
    public static double[] Read()
    {
        double[] r = new double[] { -1, -1, -1, -1, -1 };
        lock (L)
        {
            if (!ok) return r;
            try
            {
                bool zebrane = q != IntPtr.Zero && PdhCollectQueryData(q) == 0;
                if (zebrane) tZbior = DateTime.UtcNow;
                if (zebrane && cEng != IntPtr.Zero)
                {
                    // obciążenie = najbardziej zajęty silnik karty (suma po procesach) – jak w Menedżerze zadań
                    Dictionary<string, double> silniki = new Dictionary<string, double>();
                    int w3d = -1; bool jest = false;
                    foreach (KeyValuePair<string, double> kv in Tablica(cEng, PDH_FMT_DOUBLE | PDH_FMT_NOCAP100))
                    {
                        string n = kv.Key;
                        int il = n.IndexOf(luidTxt, StringComparison.OrdinalIgnoreCase); if (il < 0) continue;
                        jest = true;
                        int ie = n.IndexOf("_eng_", il, StringComparison.OrdinalIgnoreCase); if (ie < 0) continue;
                        string klucz = n.Substring(il);
                        double s; silniki.TryGetValue(klucz, out s); silniki[klucz] = s + Math.Max(0, kv.Value);
                        if (wezel < 0 && n.EndsWith("engtype_3D", StringComparison.OrdinalIgnoreCase))
                        {
                            int a = ie + 5, b = n.IndexOf('_', a); int e;
                            if (b > a && int.TryParse(n.Substring(a, b - a), out e) && (w3d < 0 || e < w3d)) w3d = e;
                        }
                    }
                    if (wezel < 0 && w3d >= 0) wezel = w3d;
                    if (jest) { double mx = 0; foreach (double v in silniki.Values) if (v > mx) mx = v; r[3] = Math.Min(100.0, mx); }
                }
            }
            catch { }
            if (hAd != 0)
            {
                try
                {
                    bool u; ADAPTER_PERFDATA a = new ADAPTER_PERFDATA();
                    a = Zapytaj(KMTQAITYPE_ADAPTERPERFDATA, a, out u);
                    if (u && a.Temperature > 0 && a.Temperature < 1500) r[0] = a.Temperature / 10.0;
                }
                catch { }
                try
                {
                    bool u; NODE_PERFDATA nd = new NODE_PERFDATA(); nd.NodeOrdinal = (uint)Math.Max(0, wezel);
                    nd = Zapytaj(KMTQAITYPE_NODEPERFDATA, nd, out u);
                    ulong mxF = Math.Max(nd.MaxFrequency, nd.MaxFrequencyOC);   // 1.19.1: zegar ponad maksimum karty (Intel zintegrowana w spoczynku: 8550 przy maks. 1900 MHz) – pomijany
                    if (u && nd.Frequency > 0 && nd.Frequency < 6000000000UL && (mxF == 0 || nd.Frequency <= mxF + mxF / 20)) r[2] = Math.Round(nd.Frequency / 1000000.0);
                }
                catch { }
            }
        }
        return r;
    }

    // [zajęta pamięć karty GB, cała pamięć dedykowana GB]; karta zintegrowana albo brak odczytu: -1
    public static double[] Vram()
    {
        double[] r = new double[] { -1, -1 };
        lock (L)
        {
            if (!ok || Zintegrowana || cMem == IntPtr.Zero || pamiecGB <= 0) return r;
            try
            {
                if (q != IntPtr.Zero && (DateTime.UtcNow - tZbior).TotalSeconds > 1.5 && PdhCollectQueryData(q) == 0) tZbior = DateTime.UtcNow;   // zwykle zebrane chwilę wcześniej w Read()
                double suma = 0; bool jest = false;
                foreach (KeyValuePair<string, double> kv in Tablica(cMem, PDH_FMT_LARGE))
                    if (kv.Key.IndexOf(luidTxt, StringComparison.OrdinalIgnoreCase) >= 0) { suma += kv.Value; jest = true; }
                if (jest) { r[0] = suma / 1073741824.0; r[1] = pamiecGB; }
            }
            catch { }
        }
        return r;
    }

    public static string Opis()
    {
        return string.Format(CultureInfo.InvariantCulture, "{0} ({1}) · {2:0.0} GB · {3} · 3D {4} · D3DKMT {5} · PDH {6}{7}",
            Nazwa, Producent == "" ? "?" : Producent, pamiecGB, luidTxt, wezel, hAd != 0 ? "+" : "-", cEng != IntPtr.Zero ? "+" : "-", Blad == "" ? "" : " · " + Blad);
    }
}
}
