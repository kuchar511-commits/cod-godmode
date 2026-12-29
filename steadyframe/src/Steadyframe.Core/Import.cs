// Nowe dane z gry: raporty awarii (zip) → historia_awarii.csv, benchmarki → historia_benchmarkow.csv. Tylko odczyt plików gry.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace Steadyframe.Core
{
    public static class ImportAwarii
    {
        static readonly string[] Kol = { "data", "czas", "moment", "app", "modul", "kod", "sterownik", "gra", "plik_lacza", "sygnatura", "winny", "mapa", "sek", "kompilacja", "raport" }; static readonly string[] ZRaportu = { "moment", "modul", "kod", "sygnatura", "winny", "mapa", "sek", "kompilacja", "raport" };
        sealed class W { public DateTime T; public Dictionary<string, string> D; }
        static bool Frontend(string m) { return (m ?? "").IndexOf("frontend", StringComparison.OrdinalIgnoreCase) >= 0; }
        /// <summary>Czyta z raportu tylko pola techniczne – bez identyfikatorów konta.</summary>
        static W Raport(FileInfo f)
        {
            JObj j; using (FileStream fs = new FileStream(f.FullName, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) using (ZipArchive z = new ZipArchive(fs, ZipArchiveMode.Read)) { ZipArchiveEntry e = z.GetEntry("info.json"); if (e == null || e.Length > 4194304) return null; using (StreamReader sr = new StreamReader(e.Open(), Encoding.UTF8)) j = Json.Obiekt(sr.ReadToEnd()); }
            DateTime t = f.LastWriteTime; Match m = Regex.Match(j.T("crash_time"), @"(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)"); if (m.Success) t = DateTime.SpecifyKind(DateTime.ParseExact(m.Groups[1].Value, "yyyy-MM-dd HH:mm:ss", Liczby.IC), DateTimeKind.Utc).ToLocalTime();
            string mapa = j.T("map"), modul = j.T("crashed_module_file"), kod = Regex.Replace(j.T("exception_code"), "^0x", "", RegexOptions.IgnoreCase); bool znana = mapa.Length > 0 && mapa[0] != '<'; double sek = j.L("gametime_sec") ?? 0; string mo = j["is_bootcrash"] is bool && (bool)j["is_bootcrash"] ? "start" : znana && !Frontend(mapa) && sek > 0 ? "mecz" : "menu";
            Dictionary<string, string> d = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); d["moment"] = mo; d["modul"] = modul; d["kod"] = kod; d["sygnatura"] = j.T("crash_signature"); d["mapa"] = znana ? mapa : ""; d["sek"] = mo == "mecz" ? ((int)Math.Round(sek)).ToString(Liczby.IC) : ""; d["kompilacja"] = j.T("changelist"); d["winny"] = AwarieGry.KtoWinny(modul, (j.T("gfx_error_desc") + " " + j.T("gfx_error_removed_desc")).Trim()); d["raport"] = f.Name; return new W { T = t, D = d };
        }
        static string WersjaWDniu(List<Wiersz> hw, string sk, DateTime t) { string s = t.ToString("yyyy-MM-dd HH:mm", Liczby.IC), w = ""; foreach (Wiersz x in hw) if (string.Equals(x["skladnik"], sk, StringComparison.OrdinalIgnoreCase) && (x.T("od").Length == 0 || string.CompareOrdinal(x.T("od"), s) <= 0)) w = x.T("wersja"); return w; }
        /// <summary>Dopisuje nowe awarie; zwraca ich liczbę. Raport z awarią znaną już z dziennika Windows (±3 min) uzupełnia tamten wiersz.</summary>
        public static int Aktualizuj(string katalog, string raporty)
        {
            if (!Directory.Exists(raporty)) return 0; List<FileInfo> zipy = new DirectoryInfo(raporty).GetFiles("*.zip").OrderBy(f => f.LastWriteTime).ToList(); if (zipy.Count > 60) zipy = zipy.GetRange(zipy.Count - 60, 60); if (zipy.Count == 0) return 0; string p = Path.Combine(katalog, "historia_awarii.csv");
            using (Mutex mx = new Mutex(false, @"Local\COD_Godmode_awarie"))
            {
                bool mam = false; try { mam = mx.WaitOne(5000); } catch (AbandonedMutexException) { mam = true; } if (!mam) return 0;
                try
                {
                    List<W> l = new List<W>(); foreach (Wiersz r in Csv.Czytaj(p)) { DateTime t; if (!DateTime.TryParseExact(r["data"] + " " + r["czas"], "yyyy-MM-dd HH:mm:ss", Liczby.IC, System.Globalization.DateTimeStyles.None, out t)) continue; Dictionary<string, string> d = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); foreach (string k in Kol) d[k] = r.T(k); l.Add(new W { T = t, D = d }); }
                    bool popr = false; foreach (W x in l) if (x.D["moment"] == "mecz" && Frontend(x.D["mapa"])) { x.D["moment"] = "menu"; x.D["sek"] = ""; popr = true; }
                    HashSet<string> znane = new HashSet<string>(l.Select(x => x.D["raport"]), StringComparer.OrdinalIgnoreCase); List<FileInfo> nowe = zipy.Where(f => !znane.Contains(f.Name)).ToList(); if (nowe.Count == 0 && !popr) return 0;
                    List<Wiersz> hw = Csv.Czytaj(Path.Combine(katalog, "historia_wersji.csv")); string ll = Path.Combine(katalog, "logi_lacza"); FileInfo[] lacza = Directory.Exists(ll) ? new DirectoryInfo(ll).GetFiles("lacze_*.csv").OrderBy(f => f.Name, StringComparer.OrdinalIgnoreCase).ToArray() : new FileInfo[0]; int n = 0;
                    foreach (FileInfo f in nowe)
                    {
                        W a; try { a = Raport(f); } catch (IOException) { continue; } catch (InvalidDataException) { continue; } catch (FormatException) { continue; } if (a == null) continue;
                        W w = l.FirstOrDefault(x => x.D["raport"].Length == 0 && Math.Abs((x.T - a.T).TotalSeconds) <= 180);
                        if (w == null) { string lp = ""; foreach (FileInfo q in lacza) { DateTime? dl = Czas.ZPliku(q.Name); if (dl.HasValue && dl <= a.T && q.LastWriteTime >= a.T.AddMinutes(-3)) lp = q.Name; } w = new W { T = a.T, D = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase) }; foreach (string k in Kol) w.D[k] = ""; w.D["data"] = a.T.ToString("yyyy-MM-dd", Liczby.IC); w.D["czas"] = a.T.ToString("HH:mm:ss", Liczby.IC); w.D["app"] = "cod.exe"; w.D["sterownik"] = WersjaWDniu(hw, "sterownik", a.T); w.D["gra"] = WersjaWDniu(hw, "gra", a.T); w.D["plik_lacza"] = lp; l.Add(w); n++; }
                        foreach (string k in ZRaportu) w.D[k] = a.D[k];
                    }
                    StringBuilder b = new StringBuilder(string.Join(";", Kol) + "\r\n"); foreach (W x in l.OrderBy(x => x.T)) b.Append(string.Join(";", Kol.Select(k => Regex.Replace(x.D[k] ?? "", "[;\r\n]", " ")))).Append("\r\n"); Pliki.ZapiszBezpiecznie(p, b.ToString(), true); return n;
                }
                finally { mx.ReleaseMutex(); }
            }
        }
    }

    public sealed class NowyBench { public Bench B, Odniesienie; public PorownanieBench Wynik; public string Opis; public bool Uwaga; }
    public static class ImportBenchmarkow
    {
        static readonly string[] Kol = { "data", "plik", "mapa", "limit", "render", "skalowanie", "fps", "low1", "fg", "fg_low1", "cpu", "cpu_low1", "gpu", "gpu_low1", "opoznienie_ms", "cpu_bn", "gpu_c", "gpu_maks_c", "zmiana_fps_proc", "zmiana_low1_proc" };
        static string L(double? v) { return v.HasValue ? v.Value.ToString(Liczby.IC) : ""; } static string P(double? v) { return L(v).Replace('.', ','); }
        public static void Dopisz(string katalog, Bench b, PorownanieBench c)
        {
            Pliki.DopiszCsv(Path.Combine(katalog, "historia_benchmarkow.csv"), Kol, new Dictionary<string, string> { { "data", b.Data.Value.ToString("yyyy-MM-dd HH:mm", Liczby.IC) }, { "plik", b.Plik }, { "mapa", b.Mapa }, { "limit", b.Limit }, { "render", b.Render }, { "skalowanie", b.Skalowanie }, { "fps", L(b.Fps) }, { "low1", L(b.Low1) }, { "fg", L(b.Fg) }, { "fg_low1", L(b.FgLow1) }, { "cpu", L(b.Cpu) }, { "cpu_low1", L(b.CpuLow1) }, { "gpu", L(b.Gpu) }, { "gpu_low1", L(b.GpuLow1) }, { "opoznienie_ms", L(b.Opozn) }, { "cpu_bn", L(b.CpuBn) }, { "gpu_c", L(b.KartaC) }, { "gpu_maks_c", L(b.KartaMaks) }, { "zmiana_fps_proc", P(c == null ? null : c.DFps) }, { "zmiana_low1_proc", P(c == null ? null : c.DLow) } });
        }
        /// <summary>Nowe raporty z folderu gry (starsze niż 5 s): kopia do archiwum i wiersz w historii.</summary>
        public static List<NowyBench> Skanuj(string katalog, string folderGry, string archiwum)
        {
            List<NowyBench> w = new List<NowyBench>(); if (!Directory.Exists(folderGry)) return w; HashSet<string> znane = new HashSet<string>(Benchmarki.Historia(katalog).Select(b => b.Plik), StringComparer.OrdinalIgnoreCase); DateTime gr = DateTime.Now.AddSeconds(-5);
            foreach (FileInfo f in new DirectoryInfo(folderGry).GetFiles("cod*_Benchmark_*.csv").Where(f => !znane.Contains(f.Name) && f.LastWriteTime < gr).OrderBy(f => f.LastWriteTime))
            { Bench b; try { b = Benchmarki.Wczytaj(f.FullName); } catch (IOException) { continue; } if (!b.Fps.HasValue) continue; Directory.CreateDirectory(archiwum); string d = Path.Combine(archiwum, f.Name); if (!File.Exists(d)) f.CopyTo(d); Bench r = Benchmarki.Odniesienie(katalog, b); PorownanieBench c = Benchmarki.Porownaj(b, r); Dopisz(katalog, b, c); bool u; string o = Benchmarki.Opis(b, c, out u); w.Add(new NowyBench { B = b, Odniesienie = r, Wynik = c, Opis = o, Uwaga = u }); } return w;
        }
    }
}
