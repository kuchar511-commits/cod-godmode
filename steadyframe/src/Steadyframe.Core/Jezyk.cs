// Język (polski / angielski) i słownictwo trybu gry (DMZ: mecz → rajd). Odpowiednik Jezyk_COD; słownik w zasobie slownik_en.json.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Jezyk
    {
        const string Lit = "A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż";
        static readonly Regex Miejscownik = new Regex("((?:(?<![" + Lit + "])(?:w|po|o|przy|na)|[yi]m)\\s+)meczu(?![" + Lit + "])", RegexOptions.IgnoreCase), Mecz = new Regex("(?<![" + Lit + "])mecz(ami|ach|ów|om|em|u|e|y)?(?![" + Lit + "])", RegexOptions.IgnoreCase), Match_ = new Regex("(?<![A-Za-z])match(es)?(?![A-Za-z])", RegexOptions.IgnoreCase);
        static readonly Regex Litery = new Regex("[" + Lit + "]"), Przecinek = new Regex(@"(\d),(\d)"), Polskie = new Regex("[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]"), Zdania = new Regex("(?<=[a-ząćęłńóśźż0-9%°C)”][.!?]) (?=[A-ZĄĆĘŁŃÓŚŹŻ])"), Plus = new Regex(@"^(.+?) \+(\d+)$"), Grupa = new Regex(@"\$(T?)(\d)", RegexOptions.IgnoreCase);
        static readonly string[] Seps = { "\n", " · ", " – ", "; ", ": ", ", " };
        static readonly Dictionary<string, string> Nazwa = new Dictionary<string, string> { { "dmz", "DMZ" }, { "wz", "WARZONE" }, { "mp", "MULTIPLAYER" } }, Lobby = new Dictionary<string, string> { { "dmz", "typowe dla dużej mapy DMZ z botami" }, { "mp", "typowe dla dużych map" } }, Rajd = new Dictionary<string, string> { { "ami", "rajdami" }, { "ach", "rajdach" }, { "ów", "rajdów" }, { "om", "rajdom" }, { "em", "rajdem" }, { "u", "rajdu" }, { "e", "rajdy" }, { "y", "rajdów" } };

        readonly Dictionary<string, string> dok = new Dictionary<string, string>(StringComparer.Ordinal), dokI = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase), pam = new Dictionary<string, string>(StringComparer.Ordinal);
        readonly List<KeyValuePair<Regex, string>> wz = new List<KeyValuePair<Regex, string>>(), fr = new List<KeyValuePair<Regex, string>>();
        public readonly bool En; public readonly string Tryb;

        public Jezyk(bool en, string tryb, string slownik)
        {
            En = en; Tryb = tryb ?? ""; if (!en) return; JObj d = Json.Obiekt(slownik);
            foreach (object p in d.Lista("dok")) { List<object> x = (List<object>)p; string k = (string)x[0], v = (string)x[1]; dok[k] = v; if (!dokI.ContainsKey(k)) dokI[k] = v; }
            foreach (object p in d.Lista("wz")) { List<object> x = (List<object>)p; wz.Add(new KeyValuePair<Regex, string>(new Regex((string)x[0]), (string)x[1])); }
            foreach (object p in d.Lista("fr")) { List<object> x = (List<object>)p; fr.Add(new KeyValuePair<Regex, string>(new Regex("(?<![" + Lit + "])" + Regex.Escape((string)x[0]) + "(?![" + Lit + "])"), (string)x[1])); }
        }
        public static string SlownikWbudowany() { using (Stream s = typeof(Jezyk).Assembly.GetManifestResourceStream("slownik_en.json")) { if (s == null) return null; using (StreamReader r = new StreamReader(s)) return r.ReadToEnd(); } }

        /// <summary>Tekst do wyświetlenia w wybranym języku i ze słownictwem trybu gry.</summary>
        public string Tr(string s)
        {
            if (string.IsNullOrEmpty(s)) return s; if (En && s.Contains("Steadyframe")) return Tr(s.Replace("Steadyframe", "COD Godmode")).Replace("COD Godmode", "Steadyframe");   // słownik zna starą nazwę
            if (Tryb.Length == 0) return Tekst(s);
            string p = s; if (p.Contains("MP / WARZONE")) p = p.Replace("MP / WARZONE", Nazwa[Tryb]); if (Lobby.ContainsKey(Tryb)) p = p.Replace("typowe dla pełnego lobby Warzone", Lobby[Tryb]);
            string v = Tekst(p); return Tryb == "dmz" ? Terminy(v, s) : v;
        }
        static string Jak(string wzor, string n) { if (wzor.Length > 1 && wzor == wzor.ToUpper()) return n.ToUpper(); return char.IsUpper(wzor[0]) ? n.Substring(0, 1).ToUpper() + n.Substring(1) : n; }
        string Terminy(string s, string zr)
        {
            if (zr.IndexOf("mecz", StringComparison.OrdinalIgnoreCase) < 0 || zr.IndexOf("rajd", StringComparison.OrdinalIgnoreCase) >= 0) return s;
            if (En) s = Match_.Replace(s, m => Jak(m.Value, m.Groups[1].Success ? "raids" : "raid")); if (s.IndexOf("mecz", StringComparison.OrdinalIgnoreCase) < 0) return s;
            s = Miejscownik.Replace(s, m => { string g = m.Groups[1].Value; return g + Jak(m.Value.Substring(g.Length), "rajdzie"); });
            return Mecz.Replace(s, m => { string r; return Jak(m.Value, Rajd.TryGetValue(m.Groups[1].Value.ToLower(), out r) ? r : "rajd"); });
        }
        public string Tekst(string s)
        {
            if (!En) return s; string v; if (pam.TryGetValue(s, out v)) return v;
            if (!Litery.IsMatch(s)) v = s; else { string n = s.Replace('\u00A0', ' '); v = Rdzen(n) ?? Frazy(n) ?? s; }
            v = Przecinek.Replace(v, "$1.$2"); if (pam.Count < 5000) pam[s] = v; return v;
        }
        static bool Wielkie(string s) { return s == s.ToUpper() && s != s.ToLower(); }
        static string OdWielkiej(string s) { return s.Substring(0, 1).ToUpper() + s.Substring(1); }
        string Frazy(string s) { bool w = Wielkie(s); string r = w ? s.ToLower() : s; foreach (KeyValuePair<Regex, string> f in fr) r = f.Key.Replace(r, f.Value); if (w) r = r.ToUpper(); return r != s ? r : null; }
        string Czesc(string s) { return Rdzen(s) ?? Frazy(s); }
        string Czesci(string[] cz, string sep, bool puste)
        {
            bool ok = false; for (int i = 0; i < cz.Length; i++) { string r = puste || (cz[i].Length > 0 && Litery.IsMatch(cz[i])) ? Czesc(cz[i]) : null; if (r != null) { ok = true; cz[i] = r; } } return ok ? string.Join(sep, cz) : null;
        }
        string Podziel(string s)
        {
            if (Zdania.IsMatch(s)) { string r = Czesci(Zdania.Split(s), " ", true); if (r != null) return r; }
            foreach (string sep in Seps) if (s.Contains(sep)) { string r = Czesci(s.Split(new[] { sep }, StringSplitOptions.None), sep, false); if (r != null) return r; }
            return null;
        }
        string Rdzen(string s)
        {
            string v; if (dok.TryGetValue(s, out v)) return v; string t = s.Trim(); if (t.Length != s.Length && t.Length > 0 && dok.TryGetValue(t, out v)) return s.Replace(t, v);
            bool w = Wielkie(s); if (w && dokI.TryGetValue(t, out v)) return s.Replace(t, v.ToUpper());
            if (t.Length > 1 && t.EndsWith(".", StringComparison.Ordinal) && dok.TryGetValue(t.Substring(0, t.Length - 1), out v)) return s.Replace(t, v + ".");
            Match pl = Plus.Match(s); if (pl.Success) { string r = Rdzen(pl.Groups[1].Value); if (r != null) return r + " +" + pl.Groups[2].Value; }
            string m1 = null;
            if (s.Length > 1 && !w && char.IsUpper(s[0]) && !char.IsUpper(s[1]) && !Zdania.IsMatch(s))
            {
                m1 = s.Substring(0, 1).ToLower() + s.Substring(1); string r = null; if (dok.TryGetValue(m1, out v)) r = v; else if (m1.EndsWith(".", StringComparison.Ordinal) && dok.TryGetValue(m1.Substring(0, m1.Length - 1), out v)) r = v + "."; if (!string.IsNullOrEmpty(r)) return OdWielkiej(r);
            }
            foreach (KeyValuePair<Regex, string> x in wz)
            {
                Match m = x.Key.Match(s); if (m1 != null && !m.Success) m = x.Key.Match(m1); if (!m.Success) continue;
                string r = Grupa.Replace(x.Value, q => { string g = m.Groups[int.Parse(q.Groups[2].Value)].Value; return q.Groups[1].Value.Length > 0 ? Czesc(g) ?? g : g; });
                if (w) r = r.ToUpper(); else if (m1 != null && r.Length > 0) r = OdWielkiej(r);
                if (Polskie.IsMatch(r)) { string sp = Podziel(s); if (sp != null && Polskie.Matches(sp).Count < Polskie.Matches(r).Count) return sp; } return r;
            }
            return Podziel(s);
        }
    }
}
