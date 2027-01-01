// Pełny raport sesji: jedna strona HTML działająca bez internetu. Tu powstają dane, wygląd i wykresy są w szablonie raport.html (zasób).
using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace Steadyframe.Core
{
    public sealed class Raport
    {
        public string Katalog, Komputer = "", Producent = "NVIDIA"; public bool Starlink, En; public Historia H; public Func<bool> GraDziala = () => false; public Action<string> Log = t => { };
        string P(string n) { return Path.Combine(Katalog, n); } string Lacze(string n) { return Path.Combine(Katalog, "logi_lacza", n); }

        // ---------- JSON do strony (liczby w pełnej dokładności, „<” zakodowane) ----------
        static void Napis(StringBuilder b, string s) { b.Append('"'); foreach (char c in s) switch (c) { case '\\': b.Append("\\\\"); break; case '"': b.Append("\\\""); break; case '\r': b.Append("\\r"); break; case '\n': b.Append("\\n"); break; case '\t': b.Append("\\t"); break; case '<': b.Append("\\u003c"); break; default: if (c < ' ' || c == '\u2028' || c == '\u2029') b.Append("\\u").Append(((int)c).ToString("x4")); else b.Append(c); break; } b.Append('"'); }
        static void Pisz(StringBuilder b, object v)
        {
            if (v == null) { b.Append("null"); return; } string s = v as string; if (s != null) { Napis(b, s); return; } if (v is bool) { b.Append((bool)v ? "true" : "false"); return; } JObj o = v as JObj; bool pierwszy = true;
            if (o != null) { b.Append('{'); foreach (string k in o.Klucze) { if (!pierwszy) b.Append(','); pierwszy = false; Napis(b, k); b.Append(':'); Pisz(b, o[k]); } b.Append('}'); return; } IEnumerable l = v as IEnumerable; if (l != null) { b.Append('['); foreach (object x in l) { if (!pierwszy) b.Append(','); pierwszy = false; Pisz(b, x); } b.Append(']'); return; } b.Append(Convert.ToDouble(v, Liczby.IC).ToString("R", Liczby.IC));
        }
        static JObj Ob(params object[] p) { JObj o = new JObj(); for (int i = 0; i < p.Length; i += 2) o[(string)p[i]] = p[i + 1]; return o; } static object N(double? v) { return v.HasValue ? (object)v.Value : null; } static object R(double? v, int m) { return v.HasValue ? (object)Math.Round(v.Value, m) : null; }

        // ---------- sesje ----------
        static readonly string[][] PolaSesji = { new[] { "min", "minuty" }, new[] { "ping", "ping_sr" }, new[] { "pingMax", "ping_maks" }, new[] { "ant", "antena_sr" }, new[] { "przerwy", "przerwy" }, new[] { "przerwyS", "przerwy_s" }, new[] { "skoki", "skoki" }, new[] { "gT", "gpu_sr_c" }, new[] { "gTMax", "gpu_maks_c" }, new[] { "gW", "gpu_sr_w" }, new[] { "gWMax", "gpu_maks_w" }, new[] { "gMhz", "gpu_sr_mhz" }, new[] { "limMoc", "limit_mocy_proc" }, new[] { "limTemp", "limit_temp_proc" }, new[] { "gU", "gpu_obc_proc" }, new[] { "gFull", "gpu_pelne_proc" }, new[] { "cT", "cpu_sr_proc" }, new[] { "cM", "cpu_rdzen_proc" }, new[] { "cHot", "cpu_rdzen90_proc" }, new[] { "cMhz", "cpu_p_mhz" }, new[] { "fps", "fps_sr" }, new[] { "fLow", "fps_low1" }, new[] { "fLow01", "fps_low01" }, new[] { "p25", "przyc25" }, new[] { "p50", "przyc50" }, new[] { "p50g", "przyc50_gra" }, new[] { "graMin", "gra_min" }, new[] { "cPr", "cpu_praca_mhz" }, new[] { "cLim", "cpu_limit_proc" }, new[] { "p50m", "przyc50_mecze" }, new[] { "mMin", "mecze_min" }, new[] { "p50w", "przyc50_walka" }, new[] { "wMin", "walka_min" }, new[] { "fLim", "fps_limit" }, new[] { "fLimP", "fps_limit_proc" }, new[] { "lat", "opozn_sr" }, new[] { "lat99", "opozn_99" }, new[] { "fReal", "fps_prawdz" } };
        static JObj Sesja(Wiersz r) { JObj o = Ob("data", r.T("data"), "start", r.T("start"), "koniec", r.T("koniec"), "gra", r.T("gra"), "wynik", r.T("wynik"), "bench", r.T("benchmark"), "plik", r.T("plik_lacza"), "tlo", r.T("cpu_tlo"), "tloSk", r.T("tlo_skoki")); foreach (string[] p in PolaSesji) o[p[0]] = N(r.L(p[1])); return o; }
        List<JObj> Sesje()
        {
            List<JObj> l = H.Sesje.Select(Sesja).ToList(); HashSet<string> zn = new HashSet<string>(H.Sesje.Select(s => s.T("plik_lacza")), StringComparer.OrdinalIgnoreCase); string k = Path.Combine(Katalog, "logi_lacza"); if (!Directory.Exists(k)) return l;
            FileInfo f = new DirectoryInfo(k).GetFiles("lacze_*.csv").Where(x => !zn.Contains(x.Name) && x.LastWriteTime > H.Teraz.AddMinutes(-10)).OrderBy(x => x.Name, StringComparer.OrdinalIgnoreCase).LastOrDefault(); Dictionary<string, string> w = f != null ? ZapisSesji.ZPlikuLacza(f.FullName) : null; if (w != null) { w["wynik"] = "w toku"; l.Add(Sesja(new Wiersz(w))); } return l;
        }

        // ---------- przebieg sesji: do 1200 punktów, ping = najwyższy w przedziale ----------
        static JObj Seria(string plik, Starlink sl)
        {
            DateTime? d0 = Czas.ZPliku(Path.GetFileName(plik)); if (!d0.HasValue) return null; List<double> t = new List<double>(); List<double?[]> w = new List<double?[]>(); List<int> fl = new List<int>(); DateTime dzien = d0.Value.Date; TimeSpan? pop = null; string[] l = Csv.Linie(plik);   // w: ping, antena, °C, W, MHz, karta %, procesor, rdzeń, fps, 1% low, przycięcia, opóźnienie, prawdziwe
            for (int i = 1; i < l.Length; i++)
            {
                string[] k = l[i].Split(';'); TimeSpan c; if (k.Length < 3 || !TimeSpan.TryParse(k[0], out c)) continue; if (pop.HasValue && c < pop) dzien = dzien.AddDays(1); pop = c; t.Add(Czas.Unix(dzien + c)); bool g = k.Length >= 8, p = k.Length >= 11, f = k.Length >= 15; Func<int, double?> z = n => { double? v = Liczby.Parse(k[n]); return v < 0 ? null : v; };
                fl.Add(!g ? 0 : (k[7].Contains("moc") ? 1 : 0) | (k[7].Contains("temp") ? 2 : 0)); w.Add(new[] { Liczby.Parse(k[2]), Liczby.Parse(k[1]), g ? z(3) : null, g ? z(4) : null, g ? z(5) : null, g ? Liczby.Parse(k[6]) : null, p ? Liczby.Parse(k[8]) : null, p ? Liczby.Parse(k[9]) : null, f ? Liczby.Parse(k[12]) : null, f ? Liczby.Parse(k[13]) : null, f ? Liczby.Parse(k[14]) : null, k.Length >= 16 ? Liczby.Parse(k[15]) : null, k.Length >= 17 ? Liczby.Parse(k[16]) : null });
            }
            int ile = t.Count; if (ile == 0) return null; int krok = Math.Max(1, (int)Math.Ceiling(ile / 1200.0)); string[] nz = { "t", "p", "a", "o", "gt", "gw", "gc", "lim", "gu", "ct", "cm", "fp", "fl", "fh", "lt", "rf" }; JObj o = new JObj(); Dictionary<string, List<object>> s = nz.ToDictionary(x => x, x => new List<object>()); foreach (string x in nz) o[x] = s[x];
            for (int i = 0; i < ile; i += krok)
            {
                int b = Math.Min(ile, i + krok); Func<int, bool, List<double>> v = (n, dod) => { List<double> q = new List<double>(); for (int j = i; j < b; j++) if (w[j][n].HasValue && (!dod || w[j][n] > 0)) q.Add(w[j][n].Value); return q; }; Func<int, bool, int, object> sr = (n, dod, m) => { List<double> q = v(n, dod); return q.Count > 0 ? (object)Math.Round(q.Sum() / q.Count, m) : null; }; int fg = 0; bool brak = false; for (int j = i; j < b; j++) { fg |= fl[j]; if (!w[j][0].HasValue) brak = true; }
                List<double> pi = v(0, false), an = v(1, false), lo = v(9, true), pr = v(10, false); s["t"].Add(t[i]); s["p"].Add(pi.Count > 0 ? (object)pi.Max() : null); s["a"].Add(an.Count > 0 ? (object)an.Max() : null); s["o"].Add(brak ? 1 : 0); s["gt"].Add(sr(2, false, 1)); s["gw"].Add(sr(3, false, 0)); s["gc"].Add(sr(4, false, 0)); s["lim"].Add(fg); s["gu"].Add(sr(5, false, 0)); s["ct"].Add(sr(6, false, 0)); s["cm"].Add(sr(7, false, 0)); s["fp"].Add(sr(8, true, 0)); s["fl"].Add(lo.Count > 0 ? (object)lo.Min() : null); s["fh"].Add(pr.Count > 0 ? (object)pr.Sum() : null); s["lt"].Add(sr(11, true, 1)); s["rf"].Add(sr(12, true, 0));
            }
            if (sl == null) return o; List<object> u = new List<object>(); int jj = 0; bool jest = false; List<object> tt = s["t"]; for (int i = 0; i < tt.Count; i++) { double od = (double)tt[i], d = i + 1 < tt.Count ? (double)tt[i + 1] : od + 5000; while (jj < sl.T.Count && sl.T[jj] < od) jj++; double? mx = null; for (int q = jj; q < sl.T.Count && sl.T[q] < d; q++) if (!mx.HasValue || sl.D[q] > mx) mx = sl.D[q]; if (mx.HasValue) jest = true; u.Add(mx.HasValue ? (object)Math.Round(100 * mx.Value, 1) : null); } if (jest) o["sl"] = u; return o;
        }
        static JObj Mecz_(Mecz m)
        {
            JObj p = new JObj(), g = null; if (m.Przyczyny != null) foreach (KeyValuePair<string, int> x in m.Przyczyny) p[x.Key] = x.Value; if (m.Programy != null && m.Programy.Count > 0) { g = new JObj(); foreach (KeyValuePair<string, int> x in m.Programy) g[x.Key] = x.Value; }
            JObj o = Ob("nr", m.Nr.HasValue ? (object)m.Nr.Value : null, "typ", m.Typ, "od", m.Od, "do", m.Do, "min", m.Min, "fps", N(m.Fps), "real", N(m.Prawdz), "lim", N(m.NaCelu), "lat", N(m.Opozn), "p50", m.P50, "p50h", N(m.P50Godz), "gtMax", N(m.KartaMaks), "gu", N(m.Karta), "ping", N(m.Ping), "pingMax", N(m.PingMaks), "slU", N(m.Utrata), "slS", N(m.SekUtrata), "gu95", N(m.Karta95), "z1", N(m.Zegar1), "z2", N(m.Zegar2), "zt", N(m.ZegarT), "zl1", N(m.ZegarL1), "zl2", N(m.ZegarL2), "p50g", m.P50Gra, "sekG", m.SekGra, "p50w", N(m.P50Walka), "sekW", N(m.SekWalka), "przycz", p, "przTlo", g); if (m.Tryb.Length > 0) o["tr"] = SladyTrybu.Krotko(m.Tryb); if (m.Instancja) o["inst"] = 1; return o;
        }

        // ---------- awarie ----------
        void Awarie(JObj d)
        {
            AwarieGry a = new AwarieGry(H); List<JObj> l = new List<JObj>(); List<double> czasy = new List<double>(); foreach (Wiersz r in Csv.Czytaj(P("historia_awarii.csv"))) { DateTime t; if (!Sek(r["data"] + " " + r["czas"], out t)) continue; czasy.Add(Czas.Unix(t)); l.Add(Ob("t", Czas.Unix(t), "m", r.T("moment"), "mod", r.T("modul"), "kod", r.T("kod"), "st", r.T("sterownik"))); }
            List<Awaria> wsz = a.Lista.ToList(); string lg = P("Graj_COD.log"); if (File.Exists(lg)) foreach (string x in Csv.Linie(lg))   // starsze awarie są tylko w dzienniku 2.0
            {
                Match m = Regex.Match(x, @"^(\d{4}-\d\d-\d\d) \d\d:\d\d:\d\d\s+(?:Gra zamknięta . awaria gry \((?:[^,]+), moduł (?<mod>[^,]+), kod 0x(?<kod>\w+), (?<cz>\d\d:\d\d:\d\d)\)|Po wyjściu: awaria gry przy zamykaniu \((?:[^,]+), (?<cz2>\d\d:\d\d:\d\d)\))"); if (!m.Success) continue; bool wyj = m.Groups["cz2"].Success; DateTime t; if (!Sek(m.Groups[1].Value + " " + (wyj ? m.Groups["cz2"] : m.Groups["cz"]).Value, out t)) continue; double u = Czas.Unix(t); if (czasy.Any(q => Math.Abs(q - u) < 180000)) continue;
                czasy.Add(u); l.Add(Ob("t", u, "m", wyj ? "wyjscie" : "?", "mod", m.Groups["mod"].Value, "kod", m.Groups["kod"].Value, "st", "")); if (m.Groups["mod"].Value.Length > 0) wsz.Add(new Awaria { T = t, Data = m.Groups[1].Value, Moment = wyj ? "wyjscie" : "", Modul = m.Groups["mod"].Value, Kod = m.Groups["kod"].Value, Sygnatura = "", Winny = "", Mapa = "", Sek = "", Raport = "" });
            }
            d["awarie"] = l; d["awGrupy"] = a.Grupy(wsz).Take(12).Select(g => { Match s = Regex.Match(g.Klucz, "^([0-9A-F]{8})-", RegexOptions.IgnoreCase); return Ob("ost", g.Ostatnia.ToString("dd.MM.yyyy HH:mm", Liczby.IC), "n", g.N, "moment", g.Moment, "lob", (g.Mapa ?? "").IndexOf("frontend", StringComparison.OrdinalIgnoreCase) >= 0 ? (object)1 : null, "min", g.Sek.Select(q => Math.Max(1, (int)Math.Ceiling(q / 60.0))).ToList(), "przyczyna", AwarieGry.OpisWinnego(g), "stan", AwarieGry.OpisStanu(g), "szczeg", string.Join(" · ", new[] { g.Modul, g.Kod.Length > 0 ? "0x" + g.Kod : "", s.Success ? s.Groups[1].Value : "" }.Where(q => !string.IsNullOrEmpty(q)))); }).ToList();
        }
        static bool Sek(string s, out DateTime t) { return DateTime.TryParseExact(s, "yyyy-MM-dd HH:mm:ss", Liczby.IC, System.Globalization.DateTimeStyles.None, out t); }

        /// <summary>Sesje z ostatnich 14 dni bez wierszy w historii meczów (komputer zgasł, zanim program je zapisał). Zwraca liczbę dopisanych.</summary>
        public static int Brakujace(string katalog, Historia h, Func<string, List<Mecz>> mecze)
        {
            string p = Path.Combine(katalog, "historia_meczow.csv"); if (!File.Exists(p)) return 0; List<string> l = Csv.Linie(p).Where(x => x.Length > 0).ToList(); if (l.Count < 2) return 0; HashSet<string> sa = new HashSet<string>(l.Skip(1).Select(x => x.Split(';')[0]), StringComparer.OrdinalIgnoreCase); string od = h.Teraz.Date.AddDays(-14).ToString("yyyy-MM-dd", Liczby.IC); SortedDictionary<string, List<string>> nowe = new SortedDictionary<string, List<string>>(StringComparer.Ordinal);
            foreach (Wiersz s in h.Sesje) { string n = s.T("plik_lacza"); if (n.Length == 0 || sa.Contains(n) || string.CompareOrdinal(s.T("data"), od) < 0 || Liczby.Parse0(s["minuty"]) < 20) continue; List<Mecz> m = mecze(n); if (m == null) continue; List<string> w = m.Where(x => x.JestMeczem && x.NaCelu.HasValue).Select(x => { Dictionary<string, string> q = ZapisSesji.WierszMeczu(n, x); return string.Join(";", l[0].TrimStart('\uFEFF').Split(';').Select(k => q.ContainsKey(k) ? q[k] : "")); }).ToList(); if (w.Count > 0) nowe[n] = w; }
            if (nowe.Count == 0) return 0; int ile = nowe.Sum(x => x.Value.Count); Kopie.Zrob(p, "yyyyMMdd_HHmmss", "uzupelnienie"); List<string> wy = new List<string> { l[0].TrimStart('\uFEFF') }; foreach (string x in l.Skip(1)) { string n = x.Split(';')[0]; foreach (string q in nowe.Keys.Where(k => string.CompareOrdinal(k, n) < 0).ToList()) { wy.AddRange(nowe[q]); nowe.Remove(q); } wy.Add(x); } foreach (List<string> q in nowe.Values) wy.AddRange(q); Pliki.ZapiszBezpiecznie(p, string.Join("\r\n", wy) + "\r\n", true); return ile;
        }

        // ---------- całość ----------
        public JObj Dane()
        {
            List<JObj> ses = Sesje(); JObj serie = new JObj(), mecze = new JObj(); Dictionary<string, List<Mecz>> mm = new Dictionary<string, List<Mecz>>(StringComparer.OrdinalIgnoreCase); List<JObj> ost = ses.Where(s => s.T("plik").Length > 0 && File.Exists(Lacze(s.T("plik")))).ToList();
            foreach (JObj s in ost.Skip(Math.Max(0, ost.Count - 12))) { string n = s.T("plik"), p = Lacze(n); Starlink sl = Core.Starlink.Wczytaj(p); JObj z = Seria(p, sl); if (z != null) serie[n] = z; List<Mecz> m = Podzial.Policz(p, s.L("fLim"), sl, Environment.ProcessorCount); if (m == null || m.Count == 0) continue; SladyTrybu.Przypisz(m, p); H.OznaczInstancje(m, n); mm[n] = m; mecze[n] = m.Select(Mecz_).ToList(); AnalizaPrzyciec an = AnalizaPrzyciec.Policz(p, m); if (an != null && an.N >= 8 && an.Opis.Length > 0) s["an"] = an.Opis; }
            Dictionary<string, JObj> slH = new Dictionary<string, JObj>(StringComparer.OrdinalIgnoreCase); foreach (Wiersz r in Csv.Czytaj(P("historia_starlink.csv"))) if (r.T("plik_lacza").Length > 0) slH[r.T("plik_lacza")] = Ob("sek", N(r.L("sekundy")), "utr", N(r.L("utrata_proc")), "sekU", N(r.L("sek_utrata")), "sekB", N(r.L("sek_bez_lacza")), "prz", N(r.L("przerwy")), "przS", N(r.L("przerwy_s")), "przycz", r.T("przyczyny"), "op50", N(r.L("opozn_p50")), "op95", N(r.L("opozn_p95")), "zasl", N(r.L("przeszkody_proc")), "al", r.T("alarmy")); foreach (JObj s in ses) { JObj q; if (slH.TryGetValue(s.T("plik"), out q)) s["sl"] = q; if (s.T("plik").Length > 0) { s["trs"] = H.TrybySesji(s.T("plik")).Select(x => (object)SladyTrybu.Krotko(x)).ToList(); s["tr"] = SladyTrybu.Krotko(H.TrybSesji(s.T("plik"))); s["pU"] = Math.Round(H.ProgSesji(s.T("plik"), Progi.Uwaga), 1); s["pM"] = Math.Round(H.ProgSesji(s.T("plik"), Progi.UwagaMecz), 1); } }
            if (!GraDziala()) try { int n = Brakujace(Katalog, H, x => { List<Mecz> m; return mm.TryGetValue(x, out m) ? m : null; }); if (n > 0) { Log("Historia meczów: uzupełniona o " + n + " odcinków z przerwanych sesji"); H = new Historia(Katalog, H.Gra, H.Tryb, H.Teraz); } } catch (IOException e) { Log("Historia meczów – uzupełnienie: " + e.Message); }
            JObj ref_ = null; string bw = P("benchmark_wzorzec.json"); if (File.Exists(bw)) try { ref_ = Json.Obiekt(File.ReadAllText(bw)); } catch (FormatException) { } JObj wz = null; if (ref_ != null) { wz = Ob("plik", ref_.T("plik"), "data", ref_.T("data"), "mapa", ref_.T("mapa")); foreach (string k in new[] { "fps", "low1", "fg", "fgLow1", "cpu", "gpu", "lat" }) wz[k] = N(ref_.L(k)); }
            List<JObj> be = Csv.Czytaj(P("historia_benchmarkow.csv")).Select(r => Ob("data", r.T("data"), "plik", r.T("plik"), "mapa", r.T("mapa"), "limit", r.T("limit"), "render", r.T("render"), "skal", r.T("skalowanie"), "fps", N(r.L("fps")), "low1", N(r.L("low1")), "fg", N(r.L("fg")), "fgLow1", N(r.L("fg_low1")), "cpu", N(r.L("cpu")), "cpuLow1", N(r.L("cpu_low1")), "gpu", N(r.L("gpu")), "gpuLow1", N(r.L("gpu_low1")), "lat", N(r.L("opoznienie_ms")), "cpuBn", N(r.L("cpu_bn")), "gT", N(r.L("gpu_c")), "gTMax", N(r.L("gpu_maks_c")), "wzorzec", ref_ != null && r.T("plik") == ref_.T("plik"))).ToList();
            Func<DateTime?, object> ms = t => t.HasValue ? (object)Czas.Unix(t.Value) : null; JObj d = Ob("tryb", H.Tryb, "karta", Producent, "jezyk", En ? "en" : "pl", "komputer", Komputer, "starlink", Starlink || slH.Count > 0, "cel", H.Etykieta(null), "celN", H.Cel, "wygenerowano", H.Teraz.ToString("dd.MM.yyyy HH:mm", Liczby.IC), "sesje", ses, "serie", serie, "bench", be, "wzorzec", wz, "mecze", mecze); d["progi"] = Ob("BR", Progi.Uwaga("wz"), "DMZ", Progi.Uwaga("dmz"), "Multi", Progi.Uwaga("mp"));
            d["wersje"] = Csv.Czytaj(P("historia_wersji.csv")).Select(r => Ob("od", ms(Czas.Minuta(r["od"])), "sk", r.T("skladnik"), "w", r.T("wersja"), "p", r.T("poprzednia"), "opis", r.T("opis"))).ToList(); bool bez = H.Cel == Historia.CelBezFg; d["meczeH"] = H.Mecze.Select(m => Ob("t", Czas.Unix(m.T), "r", m.Rodzaj, "min", N(m.Min), "lim", m.Bez == bez ? N(m.NaCelu) : null, "lat", N(m.Opozn), "p50w", N(m.P50Walka), "wmin", N(m.MinWalki), "tr", SladyTrybu.Krotko(m.Tryb))).ToList(); Awarie(d);
            d["testy"] = Ob("akt", null, "hist", Csv.Czytaj(P("historia_testow.csv")).Select(r => Ob("start", r.T("start"), "nazwa", r.T("nazwa"), "wynik", r.T("wynik"), "decyzja", r.T("decyzja"), "nA", N(r.L("mecze_a")), "nB", N(r.L("mecze_b")), "limA", N(r.L("lim_a")), "limB", N(r.L("lim_b")), "latA", N(r.L("lat_a")), "latB", N(r.L("lat_b")), "realA", N(r.L("real_a")), "realB", N(r.L("real_b")))).ToList());
            d["werdykty"] = H.WerdyktyZmian().Select(w => Ob("sk", w.Skladnik, "n", Wersje.Nazwa(w, Producent), "t", w.Zmiana.T.ToString("dd.MM HH:mm", Liczby.IC), "nA", w.NA, "nB", w.NB, "o", w.Ocena, "pe", w.Pewnosc, "on", Wersje.Ocena(w), "i", w.Inne, "la", w.Opozn != null ? R(w.Opozn.A, 1) : null, "lb", w.Opozn != null ? R(w.Opozn.B, 1) : null, "ga", w.NaCelu != null ? R(w.NaCelu.A, 0) : null, "gb", w.NaCelu != null ? R(w.NaCelu.B, 0) : null, "pa", w.Przyciecia != null ? R(w.Przyciecia.A, 1) : null, "pb", w.Przyciecia != null ? R(w.Przyciecia.B, 1) : null)).ToList();
            JObj tr = null; if (En) { JObj s = Json.Obiekt(Jezyk.SlownikWbudowany().Replace("COD Godmode", "Steadyframe").Replace("COD GODMODE", "STEADYFRAME")); tr = Ob("dok", s["dok"], "wz", s["wz"], "fr", s["fr"]); } d["tr"] = tr; return d;
        }
        public static string Szablon() { using (Stream s = typeof(Raport).Assembly.GetManifestResourceStream("raport.html")) using (StreamReader r = new StreamReader(s)) return r.ReadToEnd(); }
        public string Html() { StringBuilder b = new StringBuilder(262144); Pisz(b, Dane()); return Szablon().Replace("/*__DANE__*/null", b.ToString()); }
        /// <summary>Zapis; plik bywa chwilowo zajęty (OneDrive, antywirus) – do 4 s ponawiania.</summary>
        public void Zapisz(string plik) { string h = Html(); Directory.CreateDirectory(Path.GetDirectoryName(plik)); for (int i = 0; ; i++) try { File.WriteAllText(plik, h, new UTF8Encoding(false)); return; } catch (IOException) { if (i >= 9) throw; Thread.Sleep(400); } }
        /// <summary>Windows gubi „#miejsce” przy otwieraniu pliku, więc otwiera się mała strona, która przenosi w to miejsce raportu.</summary>
        public static string Skok(string raport, string lokalne, string kotwica)
        {
            if (string.IsNullOrEmpty(kotwica)) return raport; string u = new Uri(raport).AbsoluteUri + "#" + kotwica, p = Path.Combine(lokalne, "raport_skok.html"); StringBuilder b = new StringBuilder(); Napis(b, u); Directory.CreateDirectory(lokalne); File.WriteAllText(p, "<!doctype html><html lang=\"pl\"><head><meta charset=\"utf-8\"><title>Steadyframe – raport</title><meta http-equiv=\"refresh\" content=\"0;url=" + System.Security.SecurityElement.Escape(u) + "\"></head><body style=\"background:#0b0d10\"><script>location.replace(" + b + ")</script></body></html>", new UTF8Encoding(false)); return p;
        }
        public static string Miejsce(string plikLacza, int? nr) { return "m=" + Uri.EscapeDataString(plikLacza ?? "") + "&nr=" + nr; }
    }
}
