// Przeniesione z COD Godmode 2.0: ustawienia sterownika NVIDIA (NVAPI, tylko odczyt) i domyślne urządzenia audio Windows.
using System;
using System.Runtime.InteropServices;
namespace Steadyframe.Core {
public static class NvAudio {
    public static string Blad = "";
    [DllImport("nvapi64.dll", EntryPoint = "nvapi_QueryInterface", CallingConvention = CallingConvention.Cdecl)] static extern IntPtr QI(uint id);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int F0();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FSess(out IntPtr s);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int F1(IntPtr s);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FProf(IntPtr s, out IntPtr p);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FGet(IntPtr s, IntPtr p, uint id, byte[] buf);
    static T D<T>(uint id) where T : class { IntPtr f = QI(id); return f == IntPtr.Zero ? null : (T)(object)Marshal.GetDelegateForFunctionPointer(f, typeof(T)); }
    // wartosci DWORD z profilu globalnego; -1 = brak (domyslne sterownika), -2 = blad / inny typ; null = NVAPI niedostepne (Blad)
    public static long[] NvGlobal(uint[] ids) {
        IntPtr ses = IntPtr.Zero;
        try {
            F0 init = D<F0>(0x0150E828); if (init == null) { Blad = "brak nvapi64.dll"; return null; }
            int r = init(); if (r != 0) { Blad = "NvAPI_Initialize " + r; return null; }
            r = D<FSess>(0x0694D52E)(out ses); if (r != 0) { Blad = "DRS_CreateSession " + r; return null; }
            r = D<F1>(0x375DBD6B)(ses); if (r != 0) { Blad = "DRS_LoadSettings " + r; return null; }
            IntPtr glob; r = D<FProf>(0x617BFF9F)(ses, out glob); if (r != 0) { Blad = "DRS_GetCurrentGlobalProfile " + r; return null; }
            FGet get = D<FGet>(0x73BF8338);
            long[] w = new long[ids.Length];
            for (int i = 0; i < ids.Length; i++) {
                byte[] b = new byte[12320]; BitConverter.GetBytes((uint)(12320 | (1 << 16))).CopyTo(b, 0);
                r = get(ses, glob, ids[i], b);
                if (r == -160) w[i] = -1; else if (r != 0) w[i] = -2; else w[i] = BitConverter.ToUInt32(b, 4104) == 0 ? (long)BitConverter.ToUInt32(b, 8220) : -2;
            }
            return w;
        } catch (Exception e) { Blad = e.Message; return null; }
        finally { try { if (ses != IntPtr.Zero) { F1 dd = D<F1>(0xDAD9CFF8); if (dd != null) dd(ses); } } catch { } }
    }
    [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumeratorCo { }
    [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDeviceEnumerator {
        [PreserveSig] int EnumAudioEndpoints(int dataFlow, int mask, out IntPtr devices);
        [PreserveSig] int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice dev);
    }
    [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDevice {
        [PreserveSig] int Activate(ref Guid iid, int ctx, IntPtr p, out IntPtr o);
        [PreserveSig] int OpenPropertyStore(int access, out IntPtr store);
        [PreserveSig] int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id);
        [PreserveSig] int GetState(out int st);
    }
    [ComImport, Guid("870AF99C-171D-4F9E-AF0D-E63DF40C2BC9")] class PolicyConfigCo { }
    [ComImport, Guid("F8679F50-850A-41CF-9C72-430F290290C8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPolicyConfig {
        [PreserveSig] int GetMixFormat([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr f);
        [PreserveSig] int GetDeviceFormat([MarshalAs(UnmanagedType.LPWStr)] string d, int def, IntPtr f);
        [PreserveSig] int ResetDeviceFormat([MarshalAs(UnmanagedType.LPWStr)] string d);
        [PreserveSig] int SetDeviceFormat([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr f1, IntPtr f2);
        [PreserveSig] int GetProcessingPeriod([MarshalAs(UnmanagedType.LPWStr)] string d, int def, IntPtr a, IntPtr b);
        [PreserveSig] int SetProcessingPeriod([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr a);
        [PreserveSig] int GetShareMode([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr m);
        [PreserveSig] int SetShareMode([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr m);
        [PreserveSig] int GetPropertyValue([MarshalAs(UnmanagedType.LPWStr)] string d, int fx, IntPtr k, IntPtr v);
        [PreserveSig] int SetPropertyValue([MarshalAs(UnmanagedType.LPWStr)] string d, int fx, IntPtr k, IntPtr v);
        [PreserveSig] int SetDefaultEndpoint([MarshalAs(UnmanagedType.LPWStr)] string d, int role);
        [PreserveSig] int SetEndpointVisibility([MarshalAs(UnmanagedType.LPWStr)] string d, int v);
    }
    // flow: 0 = odtwarzanie, 1 = nagrywanie; role: 0 = konsola, 1 = multimedia, 2 = komunikacja
    public static string Domyslne(int flow, int role) {
        try { IMMDeviceEnumerator e = (IMMDeviceEnumerator)(new MMDeviceEnumeratorCo()); IMMDevice d; if (e.GetDefaultAudioEndpoint(flow, role, out d) != 0 || d == null) return ""; string id; d.GetId(out id); return id ?? ""; }
        catch (Exception ex) { Blad = ex.Message; return ""; }
    }
    public static int UstawDomyslne(string id, int role) {
        try { IPolicyConfig p = (IPolicyConfig)(new PolicyConfigCo()); return p.SetDefaultEndpoint(id, role); }
        catch (Exception ex) { Blad = ex.Message; return -1; }
    }
}
}
