// Steadyframe – odczyt danych (CSV, liczby) i drobne obliczenia wspólne. Pliki te same co w COD Godmode 2.0.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public static class Liczby
    {
        public static readonly CultureInfo IC = CultureInfo.InvariantCulture;
        static readonly Regex Wzor = new Regex(@"^-?\d+(\.\d+)?$", RegexOptions.CultureInvariant);

        /// <summary>„12,5” / „12.5” → liczba; pusty tekst i „brak” → null.</summary>
        public static double? Parse(string s)
        {
            if (s == null) return null;
            s = s.Trim().Replace(',', '.');
            if (s.Length == 0 || !Wzor.IsMatch(s)) return null;
            return double.Parse(s, IC);
        }
        public static double Parse0(string s) { return Parse(s) ?? 0.0; }
        public static double? Mediana(IEnumerable<double?> x)
        {
            double[] s = x.Where(v => v.HasValue).Select(v => v.Value).OrderBy(v => v).ToArray();
            int n = s.Length; if (n == 0) return null;
            return n % 2 == 1 ? s[(n - 1) / 2] : (s[n / 2 - 1] + s[n / 2]) / 2.0;
        }
        public static double? Srednia(IEnumerable<double?> x)
        {
            double a = 0; int n = 0; foreach (double? v in x) if (v.HasValue) { a += v.Value; n++; }
            return n > 0 ? a / n : (double?)null;
        }
        public static double? SredniaWazona<T>(IEnumerable<T> l, Func<T, double?> p, Func<T, double?> waga)
        {
            double a = 0, b = 0;
            foreach (T x in l)
            {
                double? v = p(x); if (!v.HasValue) continue;
                double q = 1.0; if (waga != null) { double? w = waga(x); if (w.HasValue && w.Value != 0) q = w.Value; }
                a += v.Value * q; b += q;
            }
            return b > 0 ? a / b : (double?)null;
        }
        /// <summary>Liczba z przecinkiem, do 1 miejsca („18,4”; „18”).</summary>
        public static string Ms(double? v) { return v.HasValue ? Math.Round(v.Value, 1).ToString(IC).Replace('.', ',') : ""; }
        public static string Odmiana(int n, string jeden, string kilka, string wiele)
        {
            if (n == 1) return jeden;
            if (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14)) return kilka;
            return wiele;
        }
    }

    /// <summary>Wiersz CSV: kolumny po nazwie (bez rozróżniania wielkości liter), brak kolumny = null.</summary>
    public sealed class Wiersz
    {
        readonly Dictionary<string, string> d;
        public Wiersz(Dictionary<string, string> dane) { d = dane; }
        public string this[string k] { get { string v; return d.TryGetValue(k, out v) ? v : null; } set { d[k] = value; } }
        public bool Ma(string k) { return d.ContainsKey(k); }
        public string T(string k) { return this[k] ?? ""; }
        public double? L(string k) { return Liczby.Parse(this[k]); }
        public Wiersz Kopia() { return new Wiersz(new Dictionary<string, string>(d, StringComparer.OrdinalIgnoreCase)); }
    }

    public static class Csv
    {
        public static string[] Linie(string sciezka)
        {
            using (FileStream fs = new FileStream(sciezka, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
            using (StreamReader sr = new StreamReader(fs, Encoding.UTF8, true))
            {
                List<string> l = new List<string>(); string s; while ((s = sr.ReadLine()) != null) l.Add(s); return l.ToArray();
            }
        }
        public static string[] Pola(string linia)
        {
            if (linia.IndexOf('"') < 0) return linia.Split(';');
            List<string> w = new List<string>(); StringBuilder b = new StringBuilder(); bool q = false;
            for (int i = 0; i < linia.Length; i++)
            {
                char c = linia[i];
                if (q) { if (c == '"') { if (i + 1 < linia.Length && linia[i + 1] == '"') { b.Append('"'); i++; } else q = false; } else b.Append(c); }
                else if (c == '"' && b.Length == 0) q = true;
                else if (c == ';') { w.Add(b.ToString()); b.Clear(); }
                else b.Append(c);
            }
            w.Add(b.ToString()); return w.ToArray();
        }
        public static List<Wiersz> Czytaj(string sciezka)
        {
            List<Wiersz> wyn = new List<Wiersz>(); if (!File.Exists(sciezka)) return wyn;
            string[] l = Linie(sciezka); if (l.Length < 2) return wyn;
            string[] h = Pola(l[0]);
            for (int i = 1; i < l.Length; i++)
            {
                if (l[i].Length == 0) continue;
                string[] p = Pola(l[i]); Dictionary<string, string> d = new Dictionary<string, string>(h.Length, StringComparer.OrdinalIgnoreCase);
                for (int j = 0; j < h.Length; j++) d[h[j]] = j < p.Length ? p[j] : null;
                wyn.Add(new Wiersz(d));
            }
            return wyn;
        }
    }

    public static class Czas
    {
        public static DateTime? Minuta(string s) { DateTime t; return DateTime.TryParseExact(s, "yyyy-MM-dd HH:mm", Liczby.IC, DateTimeStyles.None, out t) ? t : (DateTime?)null; }
        public static DateTime? ZPliku(string nazwa)
        {
            Match m = Regex.Match(nazwa ?? "", @"lacze_(\d{8})_(\d{4})", RegexOptions.IgnoreCase); if (!m.Success) return null;
            DateTime t; return DateTime.TryParseExact(m.Groups[1].Value + m.Groups[2].Value, "yyyyMMddHHmm", Liczby.IC, DateTimeStyles.None, out t) ? t : (DateTime?)null;
        }
        public static double Unix(DateTime lokalny) { return (double)((long)((new DateTimeOffset(lokalny).UtcTicks - 621355968000000000L) / 10000L)); }
    }
}
