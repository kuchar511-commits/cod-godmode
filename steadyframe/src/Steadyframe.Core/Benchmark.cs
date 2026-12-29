// Benchmarki z gry: odczyt raportu, porównanie z wzorcem albo ostatnim takim samym. Odpowiednik Statystyki_COD (benchmark, v53).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Bench { public string Plik = "", Mapa = "", Limit = "", Render = "", Skalowanie = ""; public DateTime? Data; public double? Fps, Low1, Fg, FgLow1, Cpu, CpuLow1, Gpu, GpuLow1, Opozn, CpuBn, KartaC, KartaMaks; public bool Poprzedni; public int Mnoznik { get { return Fps > 0 && Fg > Fps * 1.2 ? (int)Math.Round(Fg.Value / Fps.Value) : 1; } } }
    public sealed class PorownanieBench { public bool Inna, Poprz; public string Powod = ""; public double? DFps, DLow; }
    public sealed class BenchPoZmianie { public string Skladnik, Wersja; public DateTime T; public Bench Przed, Po; public double? DFps, DLow; }

    public static class Benchmarki
    {
        public static Bench Wczytaj(string sciezka)
        {
            Dictionary<string, string> h = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase), m = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            using (StreamReader sr = new StreamReader(sciezka))
            {
                string l; while ((l = sr.ReadLine()) != null)
                {
                    if (l.StartsWith("cpu_fps,", StringComparison.Ordinal)) break; if (l.StartsWith("#", StringComparison.Ordinal)) { Match x = Regex.Match(l, @"^#\s*([^,]+?)\s*,\s*(.*?)\s*$"); if (x.Success) h[x.Groups[1].Value] = x.Groups[2].Value; continue; }
                    string[] p = l.Split(','); if (p.Length >= 2 && p[0].Trim().Length > 0) m[p[0].Trim()] = p[1].Trim();
                }
            }
            Func<string, double?> num = k => { string v; double? d = m.TryGetValue(k, out v) ? Liczby.Parse(v) : null; return d.HasValue ? Math.Round(d.Value) : (double?)null; }; Func<string, string> t = k => { string v; return h.TryGetValue(k, out v) ? v : ""; };
            string plik = Path.GetFileName(sciezka); DateTime dt; DateTime? data = null; if (DateTime.TryParseExact(t("DateTime"), "yyyy/MM/dd HH:mm", Liczby.IC, DateTimeStyles.None, out dt)) data = dt;
            else { Match x = Regex.Match(plik, @"_(\d{8})_(\d{6})\.csv$"); if (x.Success && DateTime.TryParseExact(x.Groups[1].Value + x.Groups[2].Value, "yyyyMMddHHmmss", Liczby.IC, DateTimeStyles.None, out dt)) data = dt; }
            Bench b = new Bench { Plik = plik, Data = data ?? File.GetLastWriteTime(sciezka), Mapa = t("Map"), Limit = t("Framerate Limit"), Render = t("Render Resolution"), Skalowanie = t("Upscaling/Sharpening"), Fps = num("Global Average FPS"), Low1 = num("Global Low 1th FPS"), Fg = num("GlobalFrameGen Average FPS"), FgLow1 = num("GlobalFrameGen Low 1th FPS"),
                Cpu = num("Cpu Average FPS"), CpuLow1 = num("Cpu Low 1th FPS"), Gpu = num("Gpu Average FPS"), GpuLow1 = num("Gpu Low 1th FPS"), Opozn = num("Input Latency Average MS"), CpuBn = num("Cpu Bottleneck (%)"), KartaC = num("Gpu Average Temperature (C)"), KartaMaks = num("Gpu Max Temperature (C)") };
            if (!b.Fg.HasValue || !b.Fps.HasValue || b.Fg <= b.Fps * 1.2) { b.Fg = null; b.FgLow1 = null; } return b;
        }
        static Bench ZWiersza(Wiersz r) { return new Bench { Plik = r.T("plik"), Data = Czas.Minuta(r["data"]), Mapa = r.T("mapa"), Limit = r.T("limit"), Render = r.T("render"), Skalowanie = r.T("skalowanie"), Fps = r.L("fps"), Low1 = r.L("low1"), Fg = r.L("fg"), FgLow1 = r.L("fg_low1"), Cpu = r.L("cpu"), CpuLow1 = r.L("cpu_low1"), Gpu = r.L("gpu"), GpuLow1 = r.L("gpu_low1"), Opozn = r.L("opoznienie_ms"), CpuBn = r.L("cpu_bn"), KartaC = r.L("gpu_c"), KartaMaks = r.L("gpu_maks_c") }; }
        public static List<Bench> Historia(string katalog) { return Csv.Czytaj(Path.Combine(katalog, "historia_benchmarkow.csv")).Select(ZWiersza).ToList(); }
        public static Bench Wzorzec(string katalog)
        {
            string p = Path.Combine(katalog, "benchmark_wzorzec.json"); if (!File.Exists(p)) return null;
            try { JObj j = Json.Obiekt(File.ReadAllText(p)); return new Bench { Plik = j.T("plik"), Data = Czas.Minuta(j.T("data")), Mapa = j.T("mapa"), Limit = j.T("limit"), Render = j.T("render"), Skalowanie = j.T("skalowanie"), Fps = j.L("fps"), Low1 = j.L("low1"), Fg = j.L("fg"), FgLow1 = j.L("fgLow1"), Cpu = j.L("cpu"), Gpu = j.L("gpu"), Opozn = j.L("lat"), KartaC = j.L("gpuT"), KartaMaks = j.L("gpuTMax") }; } catch (FormatException) { return null; }
        }
        static bool Ta(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }
        static bool TenSamAlboBrak(string a, string b) { return a.Length == 0 || b.Length == 0 || Ta(a, b); }
        /// <summary>Wzorzec, a przy innym renderze, limicie albo generatorze – ostatni wcześniejszy benchmark z takimi samymi ustawieniami.</summary>
        public static Bench Odniesienie(string katalog, Bench b)
        {
            Bench r = Wzorzec(katalog); if (b == null || b.Render.Length == 0) return r; if (r != null && (r.Render.Length == 0 || Ta(r.Render, b.Render)) && TenSamAlboBrak(r.Limit, b.Limit) && r.Mnoznik == b.Mnoznik) return r;
            DateTime bd = (b.Data ?? DateTime.Now).AddSeconds(-59); Bench k = Historia(katalog).LastOrDefault(x => !Ta(x.Plik, b.Plik) && Ta(x.Render, b.Render) && TenSamAlboBrak(x.Limit, b.Limit) && TenSamAlboBrak(x.Mapa, b.Mapa) && x.Fps >= 30 && x.Low1.HasValue && x.Mnoznik == b.Mnoznik && x.Data.HasValue && x.Data < bd);
            if (k != null) { k.Poprzedni = true; k.Limit = ""; return k; } return r;
        }
        static double? Zm(double? nowy, double? stary) { return stary.HasValue && stary != 0 && nowy.HasValue ? Math.Round(100.0 * (nowy.Value - stary.Value) / stary.Value, 1) : (double?)null; }
        public static PorownanieBench Porownaj(Bench b, Bench r)
        {
            if (b == null || r == null) return null; string p = !TenSamAlboBrak(r.Mapa, b.Mapa) ? "mapa" : !TenSamAlboBrak(r.Render, b.Render) ? "render" : !TenSamAlboBrak(r.Limit, b.Limit) ? "limit" : r.Mnoznik != b.Mnoznik ? "fg" : ""; if (p.Length > 0) return new PorownanieBench { Inna = true, Powod = p };
            return new PorownanieBench { DFps = Zm(b.Fps, r.Fps), DLow = Zm(b.Low1, r.Low1), Poprz = r.Poprzedni };
        }
        public static string Proc(double? v) { return !v.HasValue ? "" : (v >= 0 ? "+" : "") + Math.Round(v.Value, 1).ToString("0.#", Liczby.IC).Replace('.', ',') + "%"; }
        public static string Opis(Bench b, PorownanieBench c, out bool uwaga)
        {
            uwaga = false; string t = b.Fg.HasValue && b.Fg != 0 ? b.Fg + "/" + b.Fps + " FPS" : b.Fps + " FPS"; if (b.Low1.HasValue) t += " · 1% " + b.Low1;
            if (c != null && c.Inna) t += c.Powod == "render" ? " · INNY RENDER" : c.Powod == "limit" ? " · INNY LIMIT FPS" : c.Powod == "fg" ? " · INNY GENERATOR KLATEK" : " · INNA MAPA"; else if (c != null && c.DLow.HasValue) { t += " · " + Proc(c.DLow); uwaga = c.DLow < -2 || c.DFps < -2; } return t;
        }
        public static BenchPoZmianie PoZmianie(Historia h)
        {
            Wiersz z = Csv.Czytaj(Path.Combine(h.Katalog, "historia_wersji.csv")).Where(r => r.T("poprzednia").Length > 0 && (Ta(r["skladnik"], "sterownik") || Ta(r["skladnik"], "gra")) && Czas.Minuta(r["od"]).HasValue).OrderBy(r => Czas.Minuta(r["od"]).Value).LastOrDefault(); if (z == null) return null;
            BenchPoZmianie w = new BenchPoZmianie { Skladnik = z.T("skladnik"), Wersja = z.T("wersja"), T = Czas.Minuta(z["od"]).Value }; List<Bench> b = Historia(h.Katalog).Where(x => x.Data.HasValue).OrderBy(x => x.Data.Value).ToList(); w.Po = b.FirstOrDefault(x => x.Data >= w.T); if (w.Po == null) return w;
            w.Przed = b.LastOrDefault(x => x.Data < w.T && Ta(x.Mapa, w.Po.Mapa) && Ta(x.Render, w.Po.Render) && Ta(x.Limit, w.Po.Limit) && x.Mnoznik == w.Po.Mnoznik); if (w.Przed != null) { w.DFps = Zm(w.Po.Fps, w.Przed.Fps); w.DLow = Zm(w.Po.Low1, w.Przed.Low1); } return w;
        }
    }
}
