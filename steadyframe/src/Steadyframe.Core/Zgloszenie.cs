// „Zgłoś problem”: diagnostyka do formularza na GitHubie. Bez nazwy użytkownika, ścieżek profilu, nazw sieci i kont. Nic nie wychodzi samo – użytkownik widzi tekst i sam wysyła.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public static class Zgloszenie
    {
        const string Zdarzenia = "START |KONIEC |Gra działa|Gra nie wystartowała|Gra zamknięta|Dołączenie|Zakończenie trybu gry|awaria gry|BŁĄD|Pełny raport gotowy|Aktualizacje:";
        public static string Bezosobowo(string t)
        {
            string pr = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), u = Environment.UserName, k = Environment.MachineName; if (pr.Length > 3) t = Regex.Replace(t, Regex.Escape(pr), "%USERPROFILE%", RegexOptions.IgnoreCase); if (u.Length >= 3) t = Regex.Replace(t, @"(?<!\w)" + Regex.Escape(u) + @"(?!\w)", "<user>", RegexOptions.IgnoreCase); if (k.Length >= 3) t = Regex.Replace(t, @"(?<!\w)" + Regex.Escape(k) + @"(?!\w)", "<pc>", RegexOptions.IgnoreCase);
            return Regex.Replace(Regex.Replace(t, @"[\w.+-]+@[\w-]+\.[\w.]+", "<email>"), @"(?<![\d.,:-])\d{10,20}(?![\d.,:-])", "<id>");
        }
        public static string Tekst(string wersja, string katalog, string lokalne, Platforma pl, string platformaWybrana, bool en, Gotowosc g)
        {
            List<string> l = new List<string>(); Func<bool, string> tn = b => b ? "yes" : "no"; l.Add("Steadyframe " + wersja + " · language " + (en ? "en" : "pl")); const string nt = @"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion"; int bl; int.TryParse(Komputer.Rej(nt, "CurrentBuild") as string, out bl); l.Add("Windows " + (bl >= 22000 ? "11" : "10") + " " + Komputer.Rej(nt, "DisplayVersion") + " (build " + bl + "." + Komputer.Rej(nt, "UBR") + ")");
            string pc = Komputer.Nazwa(); l.Add("PC: " + (pc.Length > 0 && !string.Equals(pc, Environment.MachineName, StringComparison.OrdinalIgnoreCase) ? pc : "model unknown")); KartaWSystemie k = Komputer.Karta(); if (k != null) l.Add("GPU: " + k.Nazwa + " · driver " + k.Wersja); l.Add("CPU: " + ((Komputer.Rej(@"HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0", "ProcessorNameString") as string) ?? "?").Trim() + " · threads " + Environment.ProcessorCount + " · RAM " + Math.Round(Komputer.PamiecGB()) + " GB");
            l.Add("Game platform: " + pl.Id + " (setting: " + platformaWybrana + ") · game " + (g != null && g.Gra.Length > 0 ? g.Gra : "?")); l.Add("Extras: Legion Toolkit " + tn(File.Exists(Sprawdzenie.LegionExe)) + " · Starlink " + tn(File.Exists(Path.Combine(lokalne, "starlink.txt"))) + " · PresentMon " + tn(PomiarKlatek.Znajdz(katalog) != null) + " · frame permission " + tn(Komputer.MaPrawaKlatek()) + " · settings template " + tn(File.Exists(Path.Combine(katalog, "COD_wzorzec.json"))));
            string lg = Path.Combine(lokalne, "Steadyframe.log"); if (File.Exists(lg)) { List<string> z = Csv.Linie(lg).Where(x => Regex.IsMatch(x, @"^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d  .*(" + Zdarzenia + ")")).ToList(); if (z.Count > 0) { l.Add("Last events (Steadyframe.log):"); l.AddRange(z.Skip(Math.Max(0, z.Count - 14)).Select(x => "  " + (x.Length > 220 ? x.Substring(0, 219) + "…" : x))); } } return Bezosobowo(string.Join("\n", l));
        }
        public static string Adres(string diag) { string b = "https://github.com/" + Aktualizacje.Repo + "/issues/new?template=problem.yml", u = b + "&diag=" + Uri.EscapeDataString(diag); return u.Length > 7000 ? b : u; }
    }
}
namespace Steadyframe.Core
{
    /// <summary>Dodatkowe programy (PresentMon, grpcurl): obok danych jak w 2.0 albo obok programu.</summary>
    public static class Narzedzia { public static string Obok = AppDomain.CurrentDomain.BaseDirectory; public static string Plik(string katalog, string sciezka) { string p = Path.Combine(Obok, sciezka); return File.Exists(p) ? p : Path.Combine(katalog, sciezka); } }
}
