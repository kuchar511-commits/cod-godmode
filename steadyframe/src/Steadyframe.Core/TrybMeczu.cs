// Tryb każdego meczu (Warzone, DMZ, multi) po dacie ostatniego użycia plików gry. Czyta tylko daty plików w folderze instalacji – procesu gry nikt nie dotyka.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class SladTrybu { public double T; public string Tryb = "", Plik = ""; }

    public sealed class SladyTrybu
    {
        readonly List<string> pliki = new List<string>(); readonly Dictionary<string, DateTime> ost = new Dictionary<string, DateTime>(StringComparer.OrdinalIgnoreCase); readonly string wyj; readonly List<SladTrybu> slady = new List<SladTrybu>(); readonly object blok = new object();

        /// <summary>„wz”, „dmz”, „mp” albo "" (plik nie mówi nic o trybie). Duża mapa jest wspólna dla Warzone i DMZ, rozróżniają je ingame_br i ingame_dmz.</summary>
        public static string Tryb(string plik)
        {
            string n = (plik ?? "").ToLowerInvariant(); if (n == "ingame_dmz.ff") return "dmz"; if (n == "ingame_br.ff") return "wz"; if (!n.StartsWith("mp_", StringComparison.Ordinal) || !n.EndsWith(".ff", StringComparison.Ordinal)) return "";
            if (Regex.IsMatch(n, @"_(tr|entities|subset_ai)\.ff$|frontend|_infil|_exfil|^mp_(infil|exfil|codcaster)|benchmark|_[0-9a-f]{8}_")) return ""; if (Regex.IsMatch(n, "^mp_rex_(tumen|dmz)")) return ""; return n.StartsWith("mp_rew_", StringComparison.Ordinal) ? "wz" : "mp";
        }
        /// <summary>Folder z plikami map w instalacji gry albo null.</summary>
        public static string Folder(string instalacja)
        {
            if (string.IsNullOrEmpty(instalacja) || !Directory.Exists(instalacja)) return null; List<string> k = new List<string>(); foreach (string b in new[] { instalacja, Path.Combine(instalacja, "_retail_"), Path.Combine(instalacja, "Content") }) if (Directory.Exists(b)) { k.Add(b); k.AddRange(Directory.GetDirectories(b, "cod*")); }
            return k.Where(x => File.Exists(Path.Combine(x, "ingame_br.ff")) || File.Exists(Path.Combine(x, "ingame_dmz.ff"))).OrderByDescending(x => x, StringComparer.OrdinalIgnoreCase).FirstOrDefault();
        }
        public static string PlikObok(string plikLacza) { return Path.Combine(Path.GetDirectoryName(plikLacza) ?? "", Path.GetFileName(plikLacza).Replace("lacze_", "tryby_")); }

        public SladyTrybu(string folder, string plikLacza, DateTime start)
        {
            wyj = PlikObok(plikLacza); foreach (string f in Directory.GetFiles(folder, "*.ff")) if (Tryb(Path.GetFileName(f)).Length > 0) pliki.Add(f); Sprawdz(start.AddMinutes(-15));
        }
        public int Plikow { get { return pliki.Count; } }
        /// <summary>Zapisuje pliki użyte od poprzedniego sprawdzenia (pierwsze: od podanej chwili).</summary>
        public void Sprawdz(DateTime od)
        {
            List<SladTrybu> n = new List<SladTrybu>(); foreach (string f in pliki)
            {
                DateTime t; try { t = File.GetLastAccessTime(f); } catch (IOException) { continue; } catch (UnauthorizedAccessException) { continue; } DateTime p; bool byl = ost.TryGetValue(f, out p); ost[f] = t; if (byl ? t <= p : t < od) continue; n.Add(new SladTrybu { T = Czas.Unix(t), Tryb = Tryb(Path.GetFileName(f)), Plik = Path.GetFileName(f) });
            }
            if (n.Count == 0) return; n = n.OrderBy(x => x.T).ToList(); lock (blok) slady.AddRange(n); File.AppendAllLines(wyj, n.Select(x => x.T.ToString("F0", Liczby.IC) + ";" + x.Tryb + ";" + x.Plik), new UTF8Encoding(false));
        }
        public string Teraz { get { lock (blok) return Dla(slady, double.MaxValue); } }

        static string Dla(List<SladTrybu> l, double t) { SladTrybu s = null; foreach (SladTrybu x in l) if (x.T <= t && (s == null || x.T >= s.T)) s = x; return s != null ? s.Tryb : ""; }
        public static List<SladTrybu> Wczytaj(string plikLacza)
        {
            List<SladTrybu> l = new List<SladTrybu>(); string p = PlikObok(plikLacza); if (!File.Exists(p)) return l;
            foreach (string x in Csv.Linie(p)) { string[] k = x.Split(';'); double t; if (k.Length >= 3 && double.TryParse(k[0], System.Globalization.NumberStyles.Float, Liczby.IC, out t)) l.Add(new SladTrybu { T = t, Tryb = k[1], Plik = k[2] }); } return l;
        }
        /// <summary>Mecz dostaje tryb ostatnio wczytany przed jego początkiem (albo w pierwszych 90 s).</summary>
        public static void Przypisz(List<Mecz> mecze, string plikLacza) { if (mecze == null || mecze.Count == 0) return; Przypisz(mecze, Wczytaj(plikLacza)); }
        public static void Przypisz(List<Mecz> mecze, List<SladTrybu> l) { if (l.Count > 0) foreach (Mecz m in mecze) m.Tryb = Dla(l, m.Od + 90000); }

        public static string Nazwa(string t) { return TrybyGry.NazwaTrybu(t); } public static string Krotko(string t) { return t == "wz" ? "BR" : t == "dmz" ? "DMZ" : t == "mp" ? "Multi" : ""; }
        /// <summary>Tryb z opisu sesji („MW4 · DMZ”); kilka trybów albo dawne „MP / WARZONE” = "".</summary>
        public static string ZOpisu(string gra)
        {
            string g = (gra ?? "").ToUpperInvariant().Replace("MP / WARZONE", ""); bool d = g.Contains("DMZ"), w = g.Contains("WARZONE"), m = g.Contains("MULTIPLAYER"); return (d ? 1 : 0) + (w ? 1 : 0) + (m ? 1 : 0) != 1 ? "" : d ? "dmz" : w ? "wz" : "mp";
        }
        /// <summary>Opis sesji z trybów rozpoznanych w meczach; bez rozpoznania zostaje dotychczasowy.</summary>
        public static string Opis(string gra, IEnumerable<Mecz> mecze)
        {
            List<string> t = mecze.Where(m => m.JestMeczem && !string.IsNullOrEmpty(m.Tryb)).OrderBy(m => m.Od).Select(m => Nazwa(m.Tryb)).Distinct().ToList(); if (t.Count == 0 || string.IsNullOrEmpty(gra)) return gra; string[] cz = gra.Split(new[] { " + " }, StringSplitOptions.None); for (int i = 0; i < cz.Length; i++) if (cz[i].StartsWith("MW4", StringComparison.Ordinal)) cz[i] = "MW4 · " + string.Join(" + ", t); return string.Join(" + ", cz);
        }
    }
}
