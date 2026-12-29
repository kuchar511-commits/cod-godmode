// Aktualizacje z GitHub Releases: sprawdzenie, pobranie i kontrola pliku (rozmiar i suma SHA-256 podana przez GitHub).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Wydanie
    {
        public string Tag = "", Wersja = "", Url = "", Opis = "", Data = "", Suma = "", Pobierz = ""; public long Rozmiar; public DateTime Czas = DateTime.MinValue;
        public string Zapis() { JObj i = new JObj(), o = new JObj(); i["tag"] = Tag; i["wersja"] = Wersja; i["url"] = Url; i["opis"] = Opis; i["data"] = Data; i["digest"] = Suma; i["rozmiar"] = (double)Rozmiar; i["pobierz"] = Pobierz; i["czas"] = Czas.ToString("s", Liczby.IC); o["opis"] = "Steadyframe – ostatnie sprawdzenie aktualizacji (GitHub Releases)"; o["info"] = i; return Json.Zapisz(o); }
        public static Wydanie Odczyt(string plik)
        {
            try { JObj i = File.Exists(plik) ? Json.Obiekt(File.ReadAllText(plik)).O("info") : null; if (i == null || i.T("wersja").Length == 0) return null; DateTime t; DateTime.TryParseExact(i.T("czas"), "s", Liczby.IC, System.Globalization.DateTimeStyles.None, out t); return new Wydanie { Tag = i.T("tag"), Wersja = i.T("wersja"), Url = i.T("url"), Opis = i.T("opis"), Data = i.T("data"), Suma = i.T("digest"), Rozmiar = (long)(i.L("rozmiar") ?? 0), Pobierz = i.T("pobierz"), Czas = t }; } catch (FormatException) { return null; } catch (IOException) { return null; }
        }
    }
    public sealed class BladAktualizacji : Exception { public BladAktualizacji(string t) : base(t) { } }

    public static class Aktualizacje
    {
        public const string Repo = "kuchar511-commits/cod-godmode"; static readonly string[] Pliki_ = { "Steadyframe_Setup.exe", "COD_Godmode_Setup.exe" };   // druga nazwa: tę znajdują programy 2.0
        static Version W(string s) { Version v; return Version.TryParse(Regex.Replace((s ?? "").Trim(), "^[vV]", ""), out v) ? new Version(v.Major, v.Minor, Math.Max(0, v.Build)) : null; }
        public static bool Nowsza(string nowa, string jest) { Version a = W(nowa), b = W(jest); return a != null && b != null && a > b; }
        public static Wydanie ZJson(string tekst)
        {
            JObj j = Json.Obiekt(tekst); Wydanie w = new Wydanie { Tag = j.T("tag_name"), Wersja = Regex.Replace(j.T("tag_name"), "^[vV]", ""), Url = j.T("html_url"), Opis = j.T("body"), Data = j.T("published_at"), Czas = DateTime.Now }; List<JObj> a = j.Lista("assets").OfType<JObj>().ToList(); JObj p = Pliki_.Select(n => a.FirstOrDefault(x => x.T("name") == n)).FirstOrDefault(x => x != null);
            if (W(w.Wersja) == null) throw new BladAktualizacji("GitHub: nieznany numer wydania"); if (p == null) throw new BladAktualizacji("wydanie " + w.Tag + " nie ma instalatora"); w.Rozmiar = (long)(p.L("size") ?? 0); w.Suma = p.T("digest"); w.Pobierz = p.T("browser_download_url"); return w;
        }
        /// <summary>Dwa pierwsze punkty opisu wydania w wybranym języku, bez Markdown.</summary>
        public static string OpisKrotki(string opis, int maks, bool en)
        {
            if (string.IsNullOrEmpty(opis)) return "Nowa wersja na GitHubie."; int i = opis.IndexOf("**Built by GitHub Actions**", StringComparison.Ordinal); if (i > 0) opis = opis.Substring(0, i); opis = Regex.Replace(opis, @"(?m)^\*\*(.+?)\*\* · \*\*(.+?)\*\* – (.+?[.!?]) · (.+?)\s*$", en ? "$1 – $3" : "$2 – $4"); string[] w = Regex.Split(opis, "\r?\n"); Func<string, string> cz = s => Regex.Replace(s, @"\*+|`", "").Trim();
            List<string> l = w.Where(x => Regex.IsMatch(x, @"^\s*[-*]\s+")).Select(x => cz(Regex.Replace(x, @"^\s*[-*]\s+", ""))).Where(x => x.Length > 0).ToList(); string t = l.Count > 0 ? string.Join(" · ", l.Take(2)) : w.Select(x => cz(x.Replace("#", ""))).FirstOrDefault(x => x.Length > 0) ?? ""; return t.Length > maks ? t.Substring(0, maks - 1).TrimEnd() + "…" : t;
        }
        static HttpWebRequest Zadanie(string u, int ms) { ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12; HttpWebRequest r = (HttpWebRequest)WebRequest.Create(u); r.UserAgent = "Steadyframe-aktualizator"; r.Accept = "application/vnd.github+json, application/octet-stream"; r.Timeout = ms; r.ReadWriteTimeout = ms; return r; }
        static BladAktualizacji Blad(WebException e) { HttpWebResponse o = e.Response as HttpWebResponse; if (o == null) return new BladAktualizacji("brak połączenia z GitHubem"); int k = (int)o.StatusCode; return new BladAktualizacji(k == 404 ? "GitHub: brak opublikowanego wydania" : k == 403 || k == 429 ? "GitHub: chwilowy limit zapytań – spróbuję później" : "GitHub: błąd HTTP " + k); }
        public static Wydanie Sprawdz() { try { using (WebResponse o = Zadanie("https://api.github.com/repos/" + Repo + "/releases/latest", 30000).GetResponse()) using (StreamReader r = new StreamReader(o.GetResponseStream(), Encoding.UTF8)) return ZJson(r.ReadToEnd()); } catch (WebException e) { throw Blad(e); } catch (FormatException) { throw new BladAktualizacji("GitHub: niezrozumiała odpowiedź"); } }

        /// <summary>Pobiera instalator i zwraca jego ścieżkę dopiero po sprawdzeniu. Plik, który się nie zgadza, jest usuwany.</summary>
        public static string Pobierz(Wydanie w, string folder)
        {
            if (!w.Pobierz.StartsWith("https://github.com/" + Repo + "/releases/download/", StringComparison.OrdinalIgnoreCase)) throw new BladAktualizacji("nieoczekiwany adres pliku w wydaniu"); Directory.CreateDirectory(folder); string p = Path.Combine(folder, "Steadyframe_Setup.exe"); if (File.Exists(p)) File.Delete(p);
            try { using (WebResponse o = Zadanie(w.Pobierz, 60000).GetResponse()) using (Stream s = o.GetResponseStream()) using (FileStream f = new FileStream(p, FileMode.CreateNew, FileAccess.Write)) { byte[] b = new byte[81920]; int n; long r = 0; while ((n = s.Read(b, 0, b.Length)) > 0) { f.Write(b, 0, n); r += n; if (r > w.Rozmiar) break; } } } catch (WebException e) { File.Delete(p); throw Blad(e); } catch (IOException) { File.Delete(p); throw new BladAktualizacji("pobieranie przerwane"); } Zgodny(p, w); return p;
        }
        public static void Zgodny(string p, Wydanie w)
        {
            Match m = Regex.Match(w.Suma ?? "", "^sha256:([0-9a-fA-F]{64})$"); string z = null; if (!m.Success) z = "GitHub nie podał sumy kontrolnej – nie instaluję"; else if (new FileInfo(p).Length != w.Rozmiar) z = "pobrany plik ma inny rozmiar niż na GitHubie"; else if (!string.Equals(Sha256(p), m.Groups[1].Value, StringComparison.OrdinalIgnoreCase)) z = "suma SHA-256 pliku nie zgadza się z GitHubem"; if (z == null) return; File.Delete(p); throw new BladAktualizacji(z);
        }
        public static string Sha256(string p) { using (SHA256 s = SHA256.Create()) using (FileStream f = File.OpenRead(p)) return string.Concat(s.ComputeHash(f).Select(x => x.ToString("x2"))); }
    }
}
