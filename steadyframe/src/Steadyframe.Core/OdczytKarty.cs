// Karta graficzna na żywo: sterownik NVIDIA (nvml.dll), a bez niego dane z Windows. Nigdy nie dotyka procesu gry.
using System;
using System.IO;
using System.Runtime.InteropServices;

namespace Steadyframe.Core
{
    public sealed class ProbkaKarty
    {
        public double T, W, C, U; public bool Moc, Temp, LimitOk;   // -1 = brak odczytu
        public string Limit { get { return Moc && Temp ? "moc+temp" : Moc ? "moc" : Temp ? "temp" : ""; } }
        public static ProbkaKarty Z(double[] r)
        {
            if (r == null || (r[0] < 0 && r[1] < 0 && r[2] < 0 && r[3] < 0)) return null; ulong q = r[4] >= 0 ? (ulong)r[4] : 0;
            return new ProbkaKarty { T = r[0], W = r[1], C = r[2], U = r[3], Moc = (q & 0x104) != 0, Temp = (q & 0xC8) != 0, LimitOk = r[4] >= 0 };
        }
        static string I(double v) { return v >= 0 ? ((int)Math.Round(v)).ToString(Liczby.IC) : ""; }
        public static string Csv(ProbkaKarty s) { return s == null ? ";;;;;" : ";" + I(s.T) + ";" + I(s.W) + ";" + I(s.C) + ";" + I(s.U) + ";" + (s.Limit.Length > 0 ? s.Limit : "-"); }
    }

    /// <summary>Statystyki sesji – tylko próbki pod obciążeniem co najmniej 50% (gra, nie pulpit).</summary>
    public sealed class LicznikKarty
    {
        int n, tN, wN, cN, lN, pelne, moc, temp, vN, v95; double tS, tM, wS, wM, cS, uS, vM, vT; public ProbkaKarty Ostatnia;
        public void Dodaj(ProbkaKarty s, Func<double[]> pamiec)
        {
            if (s == null) return; Ostatnia = s; if (s.U < 50) return; n++;
            if (s.T >= 0) { tS += s.T; tN++; tM = Math.Max(tM, s.T); } if (s.W >= 0) { wS += s.W; wN++; wM = Math.Max(wM, s.W); } if (s.C >= 0) { cS += s.C; cN++; }
            if (s.LimitOk) lN++; uS += s.U; if (s.U >= 95) pelne++; if (s.Moc) moc++; if (s.Temp) temp++;
            if (n % 5 == 1 && pamiec != null) { double[] v = pamiec(); if (v[0] >= 0 && v[1] > 0) { vN++; vT = v[1]; vM = Math.Max(vM, v[0]); if (v[0] / v[1] >= 0.95) v95++; } }
        }
        static int R(double v) { return (int)Math.Round(v); }
        public KartaSesji Podsumowanie()
        {
            if (n < 1) return null; double d = n;
            return new KartaSesji { SrC = tN > 0 ? R(tS / tN) : (int?)null, MaksC = tN > 0 ? R(tM) : (int?)null, SrW = wN > 0 ? R(wS / wN) : (int?)null, MaksW = wN > 0 ? R(wM) : (int?)null, SrMhz = cN > 0 ? R(cS / cN) : (int?)null, SrObc = R(uS / d), PelneProc = R(100.0 * pelne / d), LimitMocy = lN > 0 ? R(100.0 * moc / d) : (int?)null, LimitTemp = lN > 0 ? R(100.0 * temp / d) : (int?)null, N = n,
                VramMaks = vN > 0 ? Math.Round(vM, 1) : (double?)null, VramRazem = vN > 0 ? Math.Round(vT) : (double?)null, Vram95 = vN > 0 ? R(100.0 * v95 / vN) : (int?)null };
        }
    }

    public static class KartaNvidia
    {
        [StructLayout(LayoutKind.Sequential)] struct Uzycie { public uint Gpu, Pamiec; }
        [StructLayout(LayoutKind.Sequential)] struct Pam { public ulong Razem, Wolne, Zajete; }
        [DllImport("nvml.dll")] static extern int nvmlInit_v2();
        [DllImport("nvml.dll")] static extern int nvmlShutdown();
        [DllImport("nvml.dll")] static extern int nvmlDeviceGetHandleByIndex_v2(uint i, out IntPtr d);
        [DllImport("nvml.dll")] static extern int nvmlDeviceGetTemperature(IntPtr d, int czujnik, out uint t);
        [DllImport("nvml.dll")] static extern int nvmlDeviceGetPowerUsage(IntPtr d, out uint mw);
        [DllImport("nvml.dll")] static extern int nvmlDeviceGetClockInfo(IntPtr d, int typ, out uint mhz);
        [DllImport("nvml.dll")] static extern int nvmlDeviceGetUtilizationRates(IntPtr d, out Uzycie u);
        [DllImport("nvml.dll")] static extern int nvmlDeviceGetMemoryInfo(IntPtr d, out Pam m);
        [DllImport("nvml.dll")] static extern int nvmlDeviceGetCurrentClocksEventReasons(IntPtr d, out ulong r);
        [DllImport("nvml.dll")] static extern int nvmlDeviceGetCurrentClocksThrottleReasons(IntPtr d, out ulong r);
        static IntPtr dev = IntPtr.Zero;
        public static bool Start() { try { if (nvmlInit_v2() != 0) return false; IntPtr d; if (nvmlDeviceGetHandleByIndex_v2(0, out d) != 0) { nvmlShutdown(); return false; } dev = d; return true; } catch (DllNotFoundException) { return false; } catch (EntryPointNotFoundException) { return false; } }
        public static void Stop() { if (dev == IntPtr.Zero) return; dev = IntPtr.Zero; try { nvmlShutdown(); } catch (DllNotFoundException) { } }
        /// <summary>[°C, W, MHz, %, powody obniżenia zegara]; -1 = brak odczytu.</summary>
        public static double[] Czytaj()
        {
            double[] r = { -1, -1, -1, -1, -1 }; if (dev == IntPtr.Zero) return r; uint v; ulong q; Uzycie u;
            if (nvmlDeviceGetTemperature(dev, 0, out v) == 0) r[0] = v; if (nvmlDeviceGetPowerUsage(dev, out v) == 0) r[1] = v / 1000.0; if (nvmlDeviceGetClockInfo(dev, 0, out v) == 0) r[2] = v; if (nvmlDeviceGetUtilizationRates(dev, out u) == 0) r[3] = u.Gpu;
            try { if (nvmlDeviceGetCurrentClocksEventReasons(dev, out q) == 0) r[4] = q; } catch (EntryPointNotFoundException) { try { if (nvmlDeviceGetCurrentClocksThrottleReasons(dev, out q) == 0) r[4] = q; } catch (EntryPointNotFoundException) { } } return r;
        }
        public static double[] Pamiec() { Pam m; if (dev == IntPtr.Zero || nvmlDeviceGetMemoryInfo(dev, out m) != 0) return new double[] { -1, -1 }; return new[] { m.Zajete / 1073741824.0, m.Razem / 1073741824.0 }; }
    }

    /// <summary>Wybiera źródło: sterownik NVIDIA albo Windows; po awarii sterownika ponawia próbę co 10 minut.</summary>
    public sealed class OdczytKarty : IDisposable
    {
        enum Zr { Brak, Nvidia, Windows } Zr zr = Zr.Brak; DateTime proba = DateTime.MinValue;
        public string Zrodlo { get { return zr == Zr.Nvidia ? "NVML" : zr == Zr.Windows ? "Windows" : ""; } }
        bool Uruchom()
        {
            if (zr == Zr.Nvidia) return true; if ((DateTime.UtcNow - proba).TotalSeconds < (zr == Zr.Windows ? 600 : 60)) return zr != Zr.Brak; proba = DateTime.UtcNow;
            if (File.Exists(Path.Combine(Environment.SystemDirectory, "nvml.dll")) && KartaNvidia.Start()) { if (zr == Zr.Windows) KartaWindows.Stop(); zr = Zr.Nvidia; return true; } if (zr == Zr.Windows) return true; if (KartaWindows.Start()) { zr = Zr.Windows; return true; } return false;
        }
        public ProbkaKarty Czytaj() { if (!Uruchom()) return null; ProbkaKarty p = ProbkaKarty.Z(zr == Zr.Nvidia ? KartaNvidia.Czytaj() : KartaWindows.Read()); if (p == null && zr == Zr.Nvidia) { KartaNvidia.Stop(); zr = Zr.Brak; } return p; }
        public double[] Pamiec() { return zr == Zr.Nvidia ? KartaNvidia.Pamiec() : zr == Zr.Windows ? KartaWindows.Vram() : new double[] { -1, -1 }; }
        public void Dispose() { if (zr == Zr.Nvidia) KartaNvidia.Stop(); else if (zr == Zr.Windows) KartaWindows.Stop(); zr = Zr.Brak; }
    }
}
