// Przeniesione z COD Godmode 2.0: lista procesów z czasem procesora bez otwierania procesów (także gry).
using System; using System.Collections.Generic; using System.Runtime.InteropServices;
namespace Steadyframe.Core {
public static class Procesy {
    [DllImport("ntdll.dll")] static extern int NtQuerySystemInformation(int cls, IntPtr buf, int len, out int ret);
    public class P { public uint Id; public uint Rodzic; public string Nazwa; public DateTime Start; public long Cpu; }
    public static List<P> Lista(string[] nazwy) {
        var szukane = new HashSet<string>(StringComparer.OrdinalIgnoreCase); foreach (var n in nazwy) szukane.Add(n + ".exe");
        return Migawka(szukane);
    }
    public static List<P> Wszystkie() { return Migawka(null); }
    static List<P> Migawka(HashSet<string> szukane) {
        int len = 1 << 20; IntPtr buf = IntPtr.Zero; var w = new List<P>();
        try {
            for (int i = 0; ; i++) {
                buf = Marshal.AllocHGlobal(len); int ret;
                int st = NtQuerySystemInformation(5, buf, len, out ret);
                if (st == unchecked((int)0xC0000004) && i < 8) { Marshal.FreeHGlobal(buf); buf = IntPtr.Zero; len = Math.Max(len * 2, ret + 65536); continue; }
                if (st != 0) throw new InvalidOperationException("NtQuerySystemInformation 0x" + st.ToString("X8"));
                break;
            }
            int ps = IntPtr.Size, oBuf = 56 + ps, oPid = ((oBuf + ps + 4) + ps - 1) / ps * ps;
            int off = 0;
            while (true) {
                IntPtr e = IntPtr.Add(buf, off);
                int next = Marshal.ReadInt32(e, 0);
                int nLen = Marshal.ReadInt16(e, 56) & 0xFFFF; IntPtr nPtr = Marshal.ReadIntPtr(e, oBuf);
                if (nPtr != IntPtr.Zero && nLen > 0) {
                    string n = Marshal.PtrToStringUni(nPtr, nLen / 2);
                    if (szukane == null || szukane.Contains(n)) w.Add(new P { Id = (uint)Marshal.ReadIntPtr(e, oPid).ToInt64(), Rodzic = (uint)Marshal.ReadIntPtr(e, oPid + ps).ToInt64(),
                        Nazwa = n, Start = DateTime.FromFileTime(Marshal.ReadInt64(e, 32)), Cpu = Marshal.ReadInt64(e, 40) + Marshal.ReadInt64(e, 48) });
                }
                if (next == 0) break; off += next;
            }
        } finally { if (buf != IntPtr.Zero) Marshal.FreeHGlobal(buf); }
        return w;
    }
}
}
