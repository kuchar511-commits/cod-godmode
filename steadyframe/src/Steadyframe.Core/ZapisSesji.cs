// Zapis sesji do historii: wiersz sesji, mecze, punkt kontrolny w trakcie gry, sesja przerwana wyłączeniem komputera, awarie z dziennika Windows. Te same pliki i kolumny co w 2.0.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    /// <summary>Tryby gry widziane w sesji (po nazwach procesów).</summary>
    public sealed class TrybyGry
    {
        readonly string tryb; readonly List<string> l = new List<string>(); public TrybyGry(string trybGry) { tryb = trybGry ?? ""; }
        public static string NazwaTrybu(string t) { return t == "dmz" ? "DMZ" : t == "wz" ? "WARZONE" : t == "mp" ? "MULTIPLAYER" : ""; }
        public string Nazwa(string proces)
        {
            proces = Regex.Replace((proces ?? "").ToLowerInvariant(), @"\.exe$", ""); if (proces == "sp26-cod") return "MW4 · " + (NazwaTrybu(tryb).Length > 0 ? NazwaTrybu(tryb) : "MP / WARZONE"); return proces == "cod25-cod" ? "BLACK OPS 7" : proces == "cod24-cod" ? "BLACK OPS 6" : proces == "cod" ? "COD HQ" : "";
        }
        public void Zauwaz(IEnumerable<string> procesy)   // samo menu HQ liczy się tylko, gdy nic innego nie działało
        {
            string p = procesy.OrderBy(x => x.StartsWith("cod.", StringComparison.OrdinalIgnoreCase) || x.Equals("cod", StringComparison.OrdinalIgnoreCase) ? 1 : 0).FirstOrDefault(), n = p != null ? Nazwa(p) : ""; lock (l) { if (n.Length > 0 && !l.Contains(n)) l.Add(n); if (l.Count > 1) l.Remove("COD HQ"); }
        }
        public string Tekst { get { lock (l) return string.Join(" + ", l); } } public string DoPanelu { get { lock (l) { string t = string.Join(" + ", l.Where(x => x != "COD HQ")); return t.Length > 0 ? t : l.Count > 0 ? l[0] : "Call of Duty"; } } }
    }

    /// <summary>Wszystko, co po sesji trafia do historii.</summary>
    public sealed class DaneSesji
    {
        public DateTime Start, Koniec; public string Gra = "", Wynik = "", PlikLacza = "", Tlo = "", SkokiTla = ""; public int Cel; public List<string> Benchmarki = new List<string>();
        public LicznikLacza Lacze; public KartaSesji Karta; public ProcesorSesji Procesor; public KlatkiSesji Klatki;
    }

    public static class ZapisSesji
    {
        public static readonly string[] Kolumny = ("data;start;koniec;minuty;gra;wynik;ping_sr;ping_maks;antena_sr;przerwy;przerwy_s;skoki;gpu_sr_c;gpu_maks_c;gpu_sr_w;gpu_maks_w;gpu_sr_mhz;limit_mocy_proc;limit_temp_proc;benchmark;plik_lacza;gpu_obc_proc;gpu_pelne_proc;cpu_sr_proc;cpu_rdzen_proc;cpu_rdzen90_proc;cpu_p_mhz;fps_sr;fps_low1;fps_low01;przyc25;przyc50;fps_limit;fps_limit_proc;cpu_tlo;opozn_sr;opozn_99;fps_prawdz;przyc50_gra;gra_min;cpu_praca_mhz;cpu_limit_proc;przyc50_mecze;mecze_min;tlo_skoki;przyc50_walka;walka_min").Split(';');
        public static readonly string[] KolumnyMeczow = { "plik_lacza", "data", "od", "do", "min", "rodzaj", "lim", "lat", "real", "gu", "gu95", "p50h", "p50w", "wmin", "p50p", "tryb", "zdh" };
        static readonly string[] KolumnyAwarii = { "data", "czas", "moment", "app", "modul", "kod", "sterownik", "gra", "plik_lacza", "sygnatura", "winny", "mapa", "sek", "kompilacja", "raport" };
        public static string PlikSesji(string katalog) { return Path.Combine(katalog, "historia_sesji.csv"); } public static string PlikPunktu(string katalog) { return Path.Combine(katalog, "punkt_sesji.json"); }
        static string I(int? v) { return v.HasValue ? v.Value.ToString(Liczby.IC) : ""; } static int R(double v) { return (int)Math.Round(v); }

        public static Dictionary<string, string> Wiersz(DaneSesji d)
        {
            Dictionary<string, string> r = new Dictionary<string, string>(); LaczeSesji l = d.Lacze.S; KartaSesji g = d.Karta; ProcesorSesji c = d.Procesor; KlatkiSesji k = d.Klatki;
            r["data"] = d.Start.ToString("yyyy-MM-dd", Liczby.IC); r["start"] = d.Start.ToString("HH:mm", Liczby.IC); r["koniec"] = d.Koniec.ToString("HH:mm", Liczby.IC); r["minuty"] = I(R((d.Koniec - d.Start).TotalMinutes)); r["gra"] = d.Gra; r["wynik"] = d.Wynik; r["przerwy"] = I(l.Przerwy); r["przerwy_s"] = I(R(l.PrzerwySek)); r["skoki"] = I(l.Skoki); r["plik_lacza"] = d.PlikLacza; r["benchmark"] = string.Join(" ", d.Benchmarki);
            if (l.InternetOk > 0) { r["ping_sr"] = I(l.PingSr); r["ping_maks"] = I(d.Lacze.InternetMaks); } if (l.AntenaOk > 0) r["antena_sr"] = I(R(d.Lacze.AntenaSuma / (double)l.AntenaOk));
            if (g != null) { r["gpu_sr_c"] = I(g.SrC); r["gpu_maks_c"] = I(g.MaksC); r["gpu_sr_w"] = I(g.SrW); r["gpu_maks_w"] = I(g.MaksW); r["gpu_sr_mhz"] = I(g.SrMhz); r["limit_mocy_proc"] = I(g.LimitMocy); r["limit_temp_proc"] = I(g.LimitTemp); r["gpu_obc_proc"] = I(g.SrObc); r["gpu_pelne_proc"] = I(g.PelneProc); }
            if (c != null) { r["cpu_sr_proc"] = I(c.SrCalosc); r["cpu_rdzen_proc"] = I(c.SrRdzen); r["cpu_rdzen90_proc"] = I(c.GoracyProc); r["cpu_p_mhz"] = I(c.SrMhz); r["cpu_praca_mhz"] = I(c.PracaMhz); r["cpu_limit_proc"] = I(c.LimitProc); }
            if (k != null)
            {
                r["fps_sr"] = I(k.Fps); r["fps_low1"] = I(k.Low1); r["fps_low01"] = I(k.Low01); r["przyc25"] = I(k.P25); r["przyc50"] = I(k.P50); r["fps_limit_proc"] = I(k.NaCelu); if (k.Opozn.HasValue) { r["opozn_sr"] = Liczby.Ms(k.Opozn); r["opozn_99"] = Liczby.Ms(k.Opozn99); } r["fps_prawdz"] = I(k.Prawdz);
                if (k.P50Gra.HasValue) { r["przyc50_gra"] = I(k.P50Gra); r["gra_min"] = I(k.GraMin); } if (k.P50Mecze.HasValue) { r["przyc50_mecze"] = I(k.P50Mecze); r["mecze_min"] = I(k.MeczeMin); } if (k.P50Walka.HasValue && k.WalkaMin > 0) { r["przyc50_walka"] = I(k.P50Walka); r["walka_min"] = I(k.WalkaMin); }
            }
            if (d.Cel > 0) r["fps_limit"] = I(d.Cel); r["cpu_tlo"] = d.Tlo; r["tlo_skoki"] = d.SkokiTla; return r;
        }
        public static void Zapisz(string katalog, DaneSesji d) { Pliki.DopiszCsv(PlikSesji(katalog), Kolumny, Wiersz(d)); File.Delete(PlikPunktu(katalog)); }
        /// <summary>Co kilka minut w trakcie gry: gdy zniknie prąd, sesja zostaje w historii.</summary>
        public static void Punkt(string katalog, DaneSesji d) { JObj w = new JObj(), j = new JObj(); foreach (KeyValuePair<string, string> x in Wiersz(d)) w[x.Key] = x.Value; w["wynik"] = "przerwana"; j["czas"] = DateTime.Now.ToString("s", Liczby.IC); j["wiersz"] = w; Pliki.ZapiszBezpiecznie(PlikPunktu(katalog), Json.Zapisz(j), false); }

        // ---------- mecze ----------
        public static string Rodzaj(Mecz m) { return m.Karta95 >= 30 ? "ciezki" : "lekki"; }
        static DateTime Lok(double ms) { return new DateTimeOffset(621355968000000000L + (long)ms * 10000L, TimeSpan.Zero).ToLocalTime().DateTime; }
        /// <summary>Mecze z wynikiem na celu; sesja zapisana wcześniej jest pomijana.</summary>
        public static bool Mecze(string katalog, string plikLacza, IEnumerable<Mecz> mecze)
        {
            string p = Path.Combine(katalog, "historia_meczow.csv"); if (Csv.Czytaj(p).Any(r => string.Equals(r.T("plik_lacza"), plikLacza, StringComparison.OrdinalIgnoreCase))) return false;
            foreach (Mecz m in mecze.Where(x => x.JestMeczem && x.NaCelu.HasValue)) Pliki.DopiszCsv(p, KolumnyMeczow, WierszMeczu(plikLacza, m)); return true;
        }
        public static Dictionary<string, string> WierszMeczu(string plikLacza, Mecz m)
        {
                DateTime od = Lok(m.Od); bool gra = m.SekGra >= 60, walka = m.P50Walka.HasValue && m.SekWalka >= 60; Func<double?, string> f = v => v.HasValue ? v.Value.ToString(Liczby.IC) : "";
                return new Dictionary<string, string> { { "plik_lacza", plikLacza }, { "data", od.ToString("yyyy-MM-dd", Liczby.IC) }, { "od", od.ToString("HH:mm", Liczby.IC) }, { "do", Lok(m.Do).ToString("HH:mm", Liczby.IC) }, { "min", Liczby.Ms(m.Min) }, { "rodzaj", Rodzaj(m) }, { "lim", f(m.NaCelu) }, { "lat", Liczby.Ms(m.Opozn) }, { "real", Liczby.Ms(m.Prawdz) }, { "gu", Liczby.Ms(m.Karta) }, { "gu95", f(m.Karta95) },
                    { "p50h", gra ? Liczby.Ms(m.P50Gra * 3600.0 / m.SekGra) : "" }, { "p50w", walka ? Liczby.Ms(m.P50Walka.Value * 3600.0 / m.SekWalka.Value) : "" }, { "wmin", walka ? Liczby.Ms(m.SekWalka.Value / 60.0) : "" }, { "p50p", m.Min >= 5 ? Liczby.Ms(Math.Max(0.0, m.P50 - m.P50Gra) * 60.0 / m.Min) : "" }, { "tryb", m.Tryb }, { "zdh", m.Zdarz.HasValue ? Liczby.Ms(m.Zdarz) : "" } };   // p50p: przy mapie i menu
        }

        // ---------- sesja przerwana ----------
        /// <summary>Wiersz odtworzony z samego pliku łącza (ping, karta, procesor).</summary>
        public static Dictionary<string, string> ZPlikuLacza(string sciezka)
        {
            DateTime? d0 = Czas.ZPliku(Path.GetFileName(sciezka)); string[] l = Csv.Linie(sciezka); DateTime dzien = (d0 ?? File.GetCreationTime(sciezka)).Date; TimeSpan? pop = null; DateTime? pierwszy = null, ostatni = null, brakOd = null; int inOk = 0, anOk = 0, prz = 0, sk = 0, gN = 0, pelne = 0, moc = 0, temp = 0, tN = 0, wN = 0, mN = 0, cN = 0, gor = 0; double inS = 0, inM = 0, anS = 0, przS = 0, tS = 0, tM = 0, wS = 0, wM = 0, mS = 0, uS = 0, cS = 0, cM = 0, cZ = 0;
            for (int i = 1; i < l.Length; i++)
            {
                string[] p = l[i].Split(';'); TimeSpan cz; if (p.Length < 3 || !TimeSpan.TryParse(p[0], out cz)) continue; if (pop.HasValue && cz < pop) dzien = dzien.AddDays(1); pop = cz; DateTime t = dzien + cz; if (!pierwszy.HasValue) pierwszy = t; ostatni = t; double? an = Liczby.Parse(p[1]), inn = Liczby.Parse(p[2]);
                if (an.HasValue) { anOk++; anS += an.Value; } if (inn.HasValue) { inOk++; inS += inn.Value; inM = Math.Max(inM, inn.Value); if (inn > 150) sk++; if (brakOd.HasValue) { prz++; przS += (t - brakOd.Value).TotalSeconds; brakOd = null; } } else if (!brakOd.HasValue) brakOd = t;
                double? u = p.Length >= 8 ? Liczby.Parse(p[6]) : null; if (!(u >= 50)) continue; double? c = Liczby.Parse(p[3]), w = Liczby.Parse(p[4]), m = Liczby.Parse(p[5]); gN++; uS += u.Value; if (u >= 95) pelne++; if (c >= 0) { tS += c.Value; tN++; tM = Math.Max(tM, c.Value); } if (w >= 0) { wS += w.Value; wN++; wM = Math.Max(wM, w.Value); } if (m >= 0) { mS += m.Value; mN++; } if (p[7].Contains("moc")) moc++; if (p[7].Contains("temp")) temp++;
                double? cc = p.Length >= 11 ? Liczby.Parse(p[8]) : null, cm = p.Length >= 11 ? Liczby.Parse(p[9]) : null; if (!cc.HasValue || !cm.HasValue) continue; cN++; cS += cc.Value; cM += cm.Value; if (cm >= 90) gor++; cZ += Liczby.Parse(p[10]) ?? 0;
            }
            if (!pierwszy.HasValue) return null; if (brakOd.HasValue) { prz++; przS += (ostatni.Value - brakOd.Value).TotalSeconds; } DateTime a = pierwszy.Value, b = ostatni.Value;
            Dictionary<string, string> r = new Dictionary<string, string> { { "data", a.ToString("yyyy-MM-dd", Liczby.IC) }, { "start", a.ToString("HH:mm", Liczby.IC) }, { "koniec", b.ToString("HH:mm", Liczby.IC) }, { "minuty", I(R((b - a).TotalMinutes)) }, { "gra", "" }, { "wynik", "przerwana" }, { "plik_lacza", Path.GetFileName(sciezka) }, { "przerwy", I(prz) }, { "przerwy_s", I(R(przS)) }, { "skoki", I(sk) } };
            if (inOk > 0) { r["ping_sr"] = I(R(inS / inOk)); r["ping_maks"] = I(R(inM)); } if (anOk > 0) r["antena_sr"] = I(R(anS / anOk)); if (gN > 0) { if (tN > 0) { r["gpu_sr_c"] = I(R(tS / tN)); r["gpu_maks_c"] = I(R(tM)); } if (wN > 0) { r["gpu_sr_w"] = I(R(wS / wN)); r["gpu_maks_w"] = I(R(wM)); r["limit_mocy_proc"] = I(R(100.0 * moc / gN)); r["limit_temp_proc"] = I(R(100.0 * temp / gN)); } if (mN > 0) r["gpu_sr_mhz"] = I(R(mS / mN)); r["gpu_obc_proc"] = I(R(uS / gN)); r["gpu_pelne_proc"] = I(R(100.0 * pelne / gN)); }
            if (cN > 0) { r["cpu_sr_proc"] = I(R(cS / cN)); r["cpu_rdzen_proc"] = I(R(cM / cN)); r["cpu_rdzen90_proc"] = I(R(100.0 * gor / cN)); r["cpu_p_mhz"] = I(R(cZ / cN)); } return r;
        }
        /// <summary>Sesja, która skończyła się bez zapisu (brak prądu, zawieszenie): z pliku łącza i punktu kontrolnego. Zwraca plik łącza albo null.</summary>
        public static string Przerwana(string katalog, DateTime start)
        {
            string k = Path.Combine(katalog, "logi_lacza"); if (!Directory.Exists(k)) return null; string f = Directory.GetFiles(k, "lacze_*.csv").Where(x => { DateTime? d = Czas.ZPliku(Path.GetFileName(x)); return d >= start.AddMinutes(-1) && d <= start.AddMinutes(15); }).OrderBy(x => x, StringComparer.OrdinalIgnoreCase).FirstOrDefault(); if (f == null) return null;
            string n = Path.GetFileName(f); if (Csv.Czytaj(PlikSesji(katalog)).Any(r => string.Equals(r.T("plik_lacza"), n, StringComparison.OrdinalIgnoreCase))) return null; Dictionary<string, string> w = ZPlikuLacza(f); if (w == null) return null;
            string pp = PlikPunktu(katalog); if (File.Exists(pp)) { JObj p = null; try { p = Json.Obiekt(File.ReadAllText(pp)).O("wiersz"); } catch (FormatException) { } if (p != null && p.T("plik_lacza") == n) foreach (string q in p.Klucze) { string v; if (!w.TryGetValue(q, out v) || string.IsNullOrEmpty(v)) w[q] = p.T(q); } File.Delete(pp); }
            Pliki.DopiszCsv(PlikSesji(katalog), Kolumny, w); return n;
        }

        // ---------- awarie z dziennika Windows ----------
        /// <summary>„mecz”, gdy odcinek meczu trwał do najwyżej 45 s przed awarią; inaczej „wyjscie”.</summary>
        public static string Moment(AwariaWindows a, bool oknoZniknelo, IEnumerable<Mecz> mecze) { double t = Czas.Unix(a.Czas); return !oknoZniknelo && mecze != null && mecze.Any(m => m.JestMeczem && m.NaCelu.HasValue && m.Od <= t && m.Do >= t - 45000) ? "mecz" : "wyjscie"; }
        /// <summary>false = ta sama awaria jest już z raportu gry (±3 min).</summary>
        public static bool Awaria(string katalog, AwariaWindows a, string moment, string sterownik, string gra, string plikLacza)
        {
            string p = Path.Combine(katalog, "historia_awarii.csv"); foreach (Wiersz r in Csv.Czytaj(p)) { DateTime t; if (r.T("raport").Length > 0 && DateTime.TryParseExact(r["data"] + " " + r["czas"], "yyyy-MM-dd HH:mm:ss", Liczby.IC, System.Globalization.DateTimeStyles.None, out t) && Math.Abs((t - a.Czas).TotalSeconds) <= 180) return false; }
            Pliki.DopiszCsv(p, KolumnyAwarii, new Dictionary<string, string> { { "data", a.Czas.ToString("yyyy-MM-dd", Liczby.IC) }, { "czas", a.Czas.ToString("HH:mm:ss", Liczby.IC) }, { "moment", moment }, { "app", a.Program }, { "modul", a.Modul }, { "kod", a.Kod }, { "sterownik", sterownik }, { "gra", gra }, { "plik_lacza", plikLacza } }); return true;
        }

        // ---------- tagi ----------
        public static Dictionary<string, string> Tagi(string katalog) { Dictionary<string, string> t = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); foreach (Wiersz r in Csv.Czytaj(Path.Combine(katalog, "tagi_sesji.csv"))) if (r.T("plik_lacza").Length > 0) t[r.T("plik_lacza")] = r.T("tag"); return t; }
        public static void Tag(string katalog, string plik, string tag) { Dictionary<string, string> t = Tagi(katalog); if (string.IsNullOrEmpty(tag)) t.Remove(plik); else t[plik] = tag; Pliki.ZapiszBezpiecznie(Path.Combine(katalog, "tagi_sesji.csv"), "plik_lacza;tag\r\n" + string.Concat(t.OrderBy(x => x.Key, StringComparer.OrdinalIgnoreCase).Select(x => x.Key + ";" + x.Value + "\r\n")), true); }
    }
}
