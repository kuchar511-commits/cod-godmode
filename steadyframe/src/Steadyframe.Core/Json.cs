// Mały odczyt i zapis JSON (pliki ustawień, stanu i słownika) – bez dodatkowych bibliotek.
using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

namespace Steadyframe.Core
{
    /// <summary>Obiekt JSON: klucze bez rozróżniania wielkości liter, kolejność zachowana.</summary>
    public sealed class JObj
    {
        readonly List<string> klucze = new List<string>(); readonly Dictionary<string, object> d = new Dictionary<string, object>(StringComparer.OrdinalIgnoreCase);
        public IEnumerable<string> Klucze { get { return klucze; } }
        public object this[string k] { get { object v; return d.TryGetValue(k, out v) ? v : null; } set { if (!d.ContainsKey(k)) klucze.Add(k); d[k] = value; } }
        public void Usun(string k) { if (d.Remove(k)) klucze.RemoveAll(x => string.Equals(x, k, StringComparison.OrdinalIgnoreCase)); }
        public bool Ma(string k) { return d.ContainsKey(k); }
        public string T(string k) { return Json.Tekst(this[k]); }
        public double? L(string k) { return Json.Liczba(this[k]); }
        public bool B(string k) { object v = this[k]; if (v is bool) return (bool)v; if (v is double) return (double)v != 0; string s = v as string; return s != null ? s.Length > 0 : v != null; }
        public JObj O(string k) { return this[k] as JObj; }
        public List<object> Lista(string k) { object v = this[k]; List<object> l = v as List<object>; if (l != null) return l; l = new List<object>(); if (v != null) l.Add(v); return l; }
    }

    public static class Json
    {
        public static string Tekst(object v)
        {
            if (v == null) return ""; if (v is bool) return (bool)v ? "True" : "False";
            if (v is double) return ((double)v).ToString(CultureInfo.InvariantCulture); return v as string ?? "";
        }
        public static double? Liczba(object v) { if (v is double) return (double)v; if (v is int) return (int)v; return Liczby.Parse(v as string); }
        public static object Czytaj(string s) { int i = 0; if (s.Length > 0 && s[0] == '\uFEFF') i = 1; object v = Wart(s, ref i); Biale(s, ref i); if (i < s.Length) throw new FormatException("JSON: znak " + i); return v; }
        public static JObj Obiekt(string s) { JObj o = Czytaj(s) as JObj; if (o == null) throw new FormatException("JSON: oczekiwany obiekt"); return o; }

        static void Biale(string s, ref int i) { while (i < s.Length && (s[i] == ' ' || s[i] == '\t' || s[i] == '\r' || s[i] == '\n')) i++; }
        static char Znak(string s, int i) { if (i >= s.Length) throw new FormatException("JSON: nagły koniec"); return s[i]; }
        static object Wart(string s, ref int i)
        {
            Biale(s, ref i); char c = Znak(s, i);
            if (c == '{')
            {
                JObj o = new JObj(); i++; Biale(s, ref i); if (Znak(s, i) == '}') { i++; return o; }
                while (true) { Biale(s, ref i); if (Znak(s, i) != '"') throw new FormatException("JSON: klucz, znak " + i); string k = Napis(s, ref i); Biale(s, ref i); if (Znak(s, i) != ':') throw new FormatException("JSON: dwukropek, znak " + i); i++; o[k] = Wart(s, ref i); Biale(s, ref i); if (Znak(s, i) == ',') { i++; continue; } if (s[i] == '}') { i++; return o; } throw new FormatException("JSON: obiekt, znak " + i); }
            }
            if (c == '[')
            {
                List<object> l = new List<object>(); i++; Biale(s, ref i); if (Znak(s, i) == ']') { i++; return l; }
                while (true) { l.Add(Wart(s, ref i)); Biale(s, ref i); if (Znak(s, i) == ',') { i++; continue; } if (s[i] == ']') { i++; return l; } throw new FormatException("JSON: tablica, znak " + i); }
            }
            if (c == '"') return Napis(s, ref i);
            if (string.CompareOrdinal(s, i, "true", 0, 4) == 0) { i += 4; return true; } if (string.CompareOrdinal(s, i, "false", 0, 5) == 0) { i += 5; return false; } if (string.CompareOrdinal(s, i, "null", 0, 4) == 0) { i += 4; return null; }
            int p = i; while (i < s.Length && "+-0123456789.eE".IndexOf(s[i]) >= 0) i++; double x; if (p == i || !double.TryParse(s.Substring(p, i - p), NumberStyles.Float, CultureInfo.InvariantCulture, out x)) throw new FormatException("JSON: wartość, znak " + p); return x;
        }
        static string Napis(string s, ref int i)
        {
            StringBuilder b = new StringBuilder(); i++;
            while (true)
            {
                char c = Znak(s, i++); if (c == '"') return b.ToString(); if (c != '\\') { b.Append(c); continue; }
                c = Znak(s, i++);
                switch (c) { case 'n': b.Append('\n'); break; case 'r': b.Append('\r'); break; case 't': b.Append('\t'); break; case 'b': b.Append('\b'); break; case 'f': b.Append('\f'); break; case 'u': Znak(s, i + 3); b.Append((char)int.Parse(s.Substring(i, 4), NumberStyles.HexNumber, CultureInfo.InvariantCulture)); i += 4; break; default: b.Append(c); break; }
            }
        }
        public static string Zapisz(object v) { StringBuilder b = new StringBuilder(); Pisz(b, v, 0); return b.ToString(); }
        static void Pisz(StringBuilder b, object v, int w)
        {
            string wc = new string(' ', 2 * (w + 1)), wk = new string(' ', 2 * w); JObj o = v as JObj; IList l = v as IList;
            if (v == null) b.Append("null"); else if (v is bool) b.Append((bool)v ? "true" : "false"); else if (v is string) Cudz(b, (string)v);
            else if (o != null) { int n = 0; foreach (string k in o.Klucze) { b.Append(n++ == 0 ? "{\r\n" : ",\r\n").Append(wc); Cudz(b, k); b.Append(": "); Pisz(b, o[k], w + 1); } b.Append(n == 0 ? "{}" : "\r\n" + wk + "}"); }
            else if (l != null) { int n = 0; foreach (object x in l) { b.Append(n++ == 0 ? "[\r\n" : ",\r\n").Append(wc); Pisz(b, x, w + 1); } b.Append(n == 0 ? "[]" : "\r\n" + wk + "]"); }
            else b.Append(Convert.ToString(v, CultureInfo.InvariantCulture));
        }
        static void Cudz(StringBuilder b, string s)
        {
            b.Append('"'); foreach (char c in s) switch (c) { case '"': b.Append("\\\""); break; case '\\': b.Append("\\\\"); break; case '\n': b.Append("\\n"); break; case '\r': b.Append("\\r"); break; case '\t': b.Append("\\t"); break; default: if (c < ' ') b.Append("\\u").Append(((int)c).ToString("x4")); else b.Append(c); break; } b.Append('"');
        }
    }
}
