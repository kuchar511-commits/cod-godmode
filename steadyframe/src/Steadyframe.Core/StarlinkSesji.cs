// Starlink w trakcie gry: bufor anteny (900 s co 1 s) czytany co 5 minut i na końcu – utrata pakietów, opóźnienie, przerwy. Tylko odczyt.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;

namespace Steadyframe.Core
{
    public sealed class PodsumowanieStarlink { public int Sek, SekUtrata, SekBezLacza, Przerwy; public double Utrata, PrzerwySek; public string Przyczyny = "", Alarmy = "", Tekst = ""; public double? Op50, Op95, Przeszkody; }
    public sealed class StarlinkSesji
    {
        sealed class Przerwa { public DateTime T; public double S; public string Przyczyna; }
        static readonly Dictionary<string, string> Opisy = new Dictionary<string, string> { { "OBSTRUCTED", "przeszkoda" }, { "NO_SCHEDULE", "brak przydziału" }, { "NO_SATS", "brak satelity" }, { "NO_DOWNLINK", "brak sygnału z satelity" }, { "NO_PINGS", "brak odpowiedzi sieci" }, { "BOOTING", "restart anteny" }, { "STOWED", "antena złożona" }, { "THERMAL_SHUTDOWN", "przegrzanie" }, { "SLEEPING", "uśpienie" }, { "MOVING_WHILE_NOT_PERMITTED", "ruch anteny" }, { "CABLE_TEST", "test kabla" } };
        static readonly UTF8Encoding U8 = new UTF8Encoding(false); static readonly CultureInfo Pl = CultureInfo.GetCultureInfo("pl-PL"); readonly DateTime start; readonly string csv; long? ostatni; int sek, sekUtrata, sekCalk; double suma; readonly List<double> opozn = new List<double>(); readonly Dictionary<string, Przerwa> przerwy = new Dictionary<string, Przerwa>(); public int Bledy, Udane;
        public StarlinkSesji(DateTime poczatek, string plik) { start = poczatek; csv = plik; File.WriteAllText(csv, "czas;utrata;opozn_ms\r\n", U8); }
        public static string PlikObok(string plikLacza) { return Path.Combine(Path.GetDirectoryName(plikLacza), Path.GetFileName(plikLacza).Replace("lacze_", "starlink_")); }

        /// <summary>Dopisuje nowe sekundy z odpowiedzi get_history.</summary>
        public void Dodaj(JObj odp, DateTime teraz)
        {
            JObj h = odp != null ? odp.O("dishGetHistory") : null; List<object> dr = h != null ? h.Lista("popPingDropRate") : null, la = h != null ? h.Lista("popPingLatencyMs") : null; long cur = h != null ? (long)(h.L("current") ?? 0) : 0; int n = dr != null ? dr.Count : 0; if (n < 1 || cur < 1) { Bledy++; return; } Udane++;
            long od = cur - Math.Min(n, Math.Max(0, (long)Math.Floor((teraz - start).TotalSeconds))); if (ostatni.HasValue && ostatni.Value > od) od = ostatni.Value; StringBuilder b = new StringBuilder();
            for (long c = od; c < cur; c++)
            {
                int i = (int)(c % n); double d = Json.Liczba(dr[i]) ?? 0; sek++; suma += d; if (d > 0) sekUtrata++; if (d >= 0.999) sekCalk++; double? l = i < la.Count ? Json.Liczba(la[i]) : null; if (l <= 0 || d >= 0.999) l = null; if (l.HasValue) opozn.Add(l.Value);
                b.Append(teraz.AddSeconds(-(cur - 1 - c)).ToString("HH:mm:ss", Liczby.IC)).Append(';').Append(d.ToString("0.###", Liczby.IC).Replace('.', ',')).Append(';').Append(Liczby.Ms(l)).Append("\r\n");
            }
            ostatni = cur; if (b.Length > 0) File.AppendAllText(csv, b.ToString(), U8);
            foreach (JObj o in h.Lista("outages").OfType<JObj>())   // czas GPS (od 6.01.1980) w ns, minus 18 sekund przestępnych
            {
                string k = o.T("startTimestampNs"); double? ns = Liczby.Parse(k); if (k.Length == 0 || !ns.HasValue || przerwy.ContainsKey(k)) continue; DateTime t = new DateTime(1980, 1, 6, 0, 0, 0, DateTimeKind.Utc).AddSeconds(ns.Value / 1e9 - 18).ToLocalTime(); if (t >= start) przerwy[k] = new Przerwa { T = t, S = (Liczby.Parse(o.T("durationNs")) ?? 0) / 1e9, Przyczyna = o.T("cause") };
            }
        }
        public PodsumowanieStarlink Podsumowanie(StanAnteny a)
        {
            if (sek < 30) return null; List<Przerwa> l = przerwy.Values.OrderBy(x => x.T).ToList(); string o; Func<Przerwa, string> nazwa = p => p.Przyczyna.Length == 0 ? "przełączenie satelity" : Opisy.TryGetValue(p.Przyczyna, out o) ? o : p.Przyczyna.ToLowerInvariant(); List<double> s = opozn.OrderBy(x => x).ToList(); Func<double, double?> kw = q => s.Count > 0 ? s[(int)Math.Floor((s.Count - 1) * q)] : (double?)null; Func<double?, string> ms = v => v.HasValue ? Math.Round(v.Value).ToString(Liczby.IC) : "?";
            PodsumowanieStarlink w = new PodsumowanieStarlink { Sek = sek, Utrata = 100.0 * suma / sek, SekUtrata = sekUtrata, SekBezLacza = sekCalk, Przerwy = l.Count, PrzerwySek = l.Sum(x => x.S), Przyczyny = string.Join(", ", l.GroupBy(nazwa).OrderByDescending(x => x.Count()).ThenBy(x => x.Key, StringComparer.CurrentCultureIgnoreCase).Select(x => x.Key + " " + x.Count())), Op50 = kw(0.5), Op95 = kw(0.95), Przeszkody = a != null ? a.Przeszkody : (double?)null, Alarmy = a != null ? string.Join(", ", a.Alarmy) : "" };
            w.Tekst = "Starlink w sesji: utrata pakietów " + w.Utrata.ToString("0.00", Pl) + "% (" + sekUtrata + " s z utratą, " + sekCalk + " s bez łącza), przerwy łącza satelitarnego: " + l.Count + (l.Count > 0 ? " (łącznie " + w.PrzerwySek.ToString("0.0", Pl) + " s; " + w.Przyczyny + ")" : "") + ", opóźnienie do sieci Starlink " + ms(w.Op50) + " ms (95%: " + ms(w.Op95) + " ms), przeszkody na niebie " + (w.Przeszkody.HasValue ? w.Przeszkody.Value.ToString("0.00", Pl) + "%" : "?") + (w.Alarmy.Length > 0 ? "; ALARM: " + w.Alarmy : ""); return w;
        }
        static readonly string[] Kolumny = "data;start;koniec;plik_lacza;sekundy;utrata_proc;sek_utrata;sek_bez_lacza;przerwy;przerwy_s;przyczyny;opozn_p50;opozn_p95;przeszkody_proc;alarmy".Split(';');
        public static void DoHistorii(string plik, PodsumowanieStarlink p, DateTime start, DateTime koniec, string plikLacza)
        {
            Func<double?, string, string> f = (v, w) => v.HasValue ? v.Value.ToString(w, Liczby.IC).Replace('.', ',') : ""; string[] d = { start.ToString("yyyy-MM-dd", Liczby.IC), start.ToString("HH:mm", Liczby.IC), koniec.ToString("HH:mm", Liczby.IC), plikLacza, p.Sek.ToString(), f(p.Utrata, "0.000"), p.SekUtrata.ToString(), p.SekBezLacza.ToString(), p.Przerwy.ToString(), f(p.PrzerwySek, "0.0"), p.Przyczyny.Replace(';', ','), f(p.Op50, "0"), f(p.Op95, "0"), f(p.Przeszkody, "0.000"), p.Alarmy.Replace(';', ',') };
            Dictionary<string, string> w1 = new Dictionary<string, string>(); for (int i = 0; i < d.Length; i++) w1[Kolumny[i]] = d[i]; Pliki.DopiszCsv(plik, Kolumny, w1);
        }
    }
}
