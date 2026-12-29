// Przeniesione z COD Godmode 2.0: szkło, zaokrąglone rogi i akryl okna.
using System;
using System.Runtime.InteropServices;
namespace Steadyframe.Okna {
public static class PanelDwm {
    public static void CiemnyPasek(IntPtr h) { int jeden = 1; DwmSetWindowAttribute(h, 20, ref jeden, 4); }
    [StructLayout(LayoutKind.Sequential)] public struct MARGINS { public int L, R, T, B; }
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
    [DllImport("dwmapi.dll")] static extern int DwmExtendFrameIntoClientArea(IntPtr h, ref MARGINS m);
    // tryb ciemny (20), zaokrąglone rogi (33 = 2), szkło na całe okno, tło systemowe 38 = 3 (akryl jak menu i wysuwane panele)
    public static int Ustaw(IntPtr h) {
        int jeden = 1, rogi = 2, akryl = 3;
        DwmSetWindowAttribute(h, 20, ref jeden, 4);
        DwmSetWindowAttribute(h, 33, ref rogi, 4);
        MARGINS m = new MARGINS(); m.L = -1; m.R = -1; m.T = -1; m.B = -1;
        DwmExtendFrameIntoClientArea(h, ref m);
        return DwmSetWindowAttribute(h, 38, ref akryl, 4);
    }
    // v9.1: szkło jak TranslucentTB – rozmycie tapety z lekkim przyciemnieniem (kolor ABGR), bez mlecznej warstwy akrylu systemowego
    [StructLayout(LayoutKind.Sequential)] struct ACCENT { public int State, Flags, Color, Anim; }
    [StructLayout(LayoutKind.Sequential)] struct WCAD { public int Attr; public IntPtr Data; public int Size; }
    [DllImport("user32.dll")] static extern int SetWindowCompositionAttribute(IntPtr h, ref WCAD d);
    public static int Szklo(IntPtr h, int abgr) {
        int jeden = 1, rogi = 2;
        DwmSetWindowAttribute(h, 20, ref jeden, 4);
        DwmSetWindowAttribute(h, 33, ref rogi, 4);
        MARGINS m = new MARGINS(); m.L = -1; m.R = -1; m.T = -1; m.B = -1;
        DwmExtendFrameIntoClientArea(h, ref m);
        ACCENT a = new ACCENT(); a.State = 4; a.Flags = 2; a.Color = abgr;
        int sz = Marshal.SizeOf(a); IntPtr p = Marshal.AllocHGlobal(sz);
        try {
            Marshal.StructureToPtr(a, p, false);
            WCAD d = new WCAD(); d.Attr = 19; d.Data = p; d.Size = sz;
            return SetWindowCompositionAttribute(h, ref d);   // != 0 → sukces
        } finally { Marshal.FreeHGlobal(p); }
    }
}
}
