// Skąd jest gra: Steam, Battle.net albo aplikacja Xbox. Tylko rejestr i pliki instalacji – bez otwierania procesów gry.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using Microsoft.Win32;

namespace Steadyframe.Core
{
    public sealed class WersjaGry { public string W; public DateTime? Od; }
    public sealed class Platforma
    {
        public string Id = "steam", Nazwa = "Steam", Katalog = "", Exe = "", Start = "", Launcher = "", Wersja = "", Manifest = "";

        public static string SteamKatalog() { string p = ((Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam", "SteamPath", null) as string) ?? "").Replace('/', '\\'); return p.Length > 0 && Directory.Exists(p) ? p.TrimEnd('\\') : @"C:\Program Files (x86)\Steam"; }
        public static List<string> SteamBiblioteki()
        {
            string st = SteamKatalog(), v = Path.Combine(st, @"steamapps\libraryfolders.vdf"); List<string> b = new List<string> { st }; try { if (File.Exists(v)) b.AddRange(Regex.Matches(File.ReadAllText(v), "\"path\"\\s+\"([^\"]+)\"").Cast<Match>().Select(m => m.Groups[1].Value.Replace(@"\\", @"\"))); } catch (IOException) { }
            return b.Select(x => x.TrimEnd('\\')).Where(x => x.Length > 0).Distinct(StringComparer.OrdinalIgnoreCase).ToList();
        }
        static string T(RegistryKey k, string n) { return (k.GetValue(n) as string) ?? ""; } static string PF86 { get { return Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86); } }
        static bool Jest(string p) { return File.Exists(p) || Directory.Exists(p); }

        static Platforma Steam() { foreach (string b in SteamBiblioteki()) { string m = Path.Combine(b, @"steamapps\appmanifest_1938090.acf"); if (File.Exists(m)) return SteamZ(Path.Combine(b, @"steamapps\common\Call of Duty HQ"), m); } return null; }
        static Platforma SteamZ(string k, string m) { return new Platforma { Katalog = k, Exe = Path.Combine(k, "cod.exe"), Start = "steam://rungameid/1938090", Manifest = m }; }
        static Platforma BattleNet()
        {
            string gk = null, bn = null;
            foreach (KeyValuePair<RegistryKey, string> z in new[] { new KeyValuePair<RegistryKey, string>(Registry.LocalMachine, @"SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"), new KeyValuePair<RegistryKey, string>(Registry.LocalMachine, @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"), new KeyValuePair<RegistryKey, string>(Registry.CurrentUser, @"Software\Microsoft\Windows\CurrentVersion\Uninstall") })
                using (RegistryKey r = z.Key.OpenSubKey(z.Value))
                {
                    if (r == null) continue; foreach (string n in r.GetSubKeyNames()) using (RegistryKey k = Otworz(r, n))
                    {
                        if (k == null) continue; string us = T(k, "UninstallString"), dn = T(k, "DisplayName"), il = T(k, "InstallLocation").Trim('"').TrimEnd('\\'); if (il.Length == 0) continue; if (bn == null && dn == "Battle.net" && File.Exists(Path.Combine(il, "Battle.net.exe"))) bn = Path.Combine(il, "Battle.net.exe");
                        if (gk == null && Regex.IsMatch(us, @"battle\.net|blizzard", RegexOptions.IgnoreCase) && (Regex.IsMatch(us, @"uid=auks\b", RegexOptions.IgnoreCase) || string.Equals(dn, "Call of Duty", StringComparison.OrdinalIgnoreCase)) && Directory.Exists(il)) gk = il;
                    }
                }
            foreach (string p in new[] { Path.Combine(PF86, @"Battle.net\Battle.net.exe"), Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"Battle.net\Battle.net.exe") }) if (bn == null && File.Exists(p)) bn = p; if (gk == null && File.Exists(Path.Combine(PF86, @"Call of Duty\.build.info"))) gk = Path.Combine(PF86, "Call of Duty"); if (gk == null) return null;
            string exe = new[] { Path.Combine(gk, @"_retail_\cod.exe"), Path.Combine(gk, "cod.exe") }.FirstOrDefault(File.Exists); if (exe == null && !File.Exists(Path.Combine(gk, ".build.info"))) return null; return new Platforma { Id = "battlenet", Nazwa = "Battle.net", Katalog = gk, Exe = exe ?? "", Start = "battlenet://AUKS", Launcher = bn ?? "" };
        }
        static RegistryKey Otworz(RegistryKey r, string n) { try { return r.OpenSubKey(n); } catch (System.Security.SecurityException) { return null; } }
        static Platforma Xbox()
        {
            const string pn = "38985CA0.COREBase"; string il = null, pfn = null; Version ver = null;
            using (RegistryKey r = Registry.CurrentUser.OpenSubKey(@"Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages")) if (r != null) foreach (string n in r.GetSubKeyNames())
            { Match m = Regex.Match(n, "^" + Regex.Escape(pn) + @"_([\d.]+)_[^_]*_[^_]*_([a-z0-9]+)$", RegexOptions.IgnoreCase); Version v; if (!m.Success || !Version.TryParse(m.Groups[1].Value, out v)) continue; string p; using (RegistryKey k = r.OpenSubKey(n)) p = k != null ? T(k, "PackageRootFolder") : ""; if (p.Length > 0 && Directory.Exists(p) && (ver == null || v > ver)) { il = p; pfn = pn + "_" + m.Groups[2].Value; ver = v; } }
            if (il == null) return null; string app = "codShip"; try { Match a = Regex.Match(File.ReadAllText(Path.Combine(il, "AppxManifest.xml")), "<Application\\s[^>]*\\bId=\"([^\"]+)\""); if (a.Success) app = a.Groups[1].Value; } catch (IOException) { } catch (UnauthorizedAccessException) { } return new Platforma { Id = "xbox", Nazwa = "aplikacja Xbox", Katalog = il, Exe = Path.Combine(il, "cod.exe"), Start = @"shell:AppsFolder\" + pfn + "!" + app, Wersja = ver.ToString() };
        }
        /// <summary>Opis do Ustawień: co wykryto i przez co ruszy gra.</summary>
        public static string Opis(Platforma teraz) { string[] w = new[] { Steam(), BattleNet(), Xbox() }.Where(x => x != null).Select(x => x.Nazwa).ToArray(); return w.Length == 0 ? "Nie wykryto zainstalowanej gry – Graj uruchomi ją przez Steam." : "Wykryto: " + string.Join(", ", w) + ". Graj uruchamia grę przez: " + teraz.Nazwa + "."; }
        /// <summary>wybor: auto | steam | battlenet | xbox. Auto = jedyna wykryta, przy kilku – ta z najświeższym plikiem gry.</summary>
        public static Platforma Wykryj(string wybor)
        {
            List<Platforma> w = new[] { Steam(), BattleNet(), Xbox() }.Where(x => x != null).ToList(); Platforma p = w.FirstOrDefault(x => x.Id == wybor); if (p == null && w.Count > 0) p = w.OrderByDescending(x => File.Exists(x.Exe) ? File.GetLastWriteTime(x.Exe) : DateTime.MinValue).First();
            if (p == null) { string st = SteamKatalog(); p = SteamZ(Path.Combine(st, @"steamapps\common\Call of Duty HQ"), Path.Combine(st, @"steamapps\appmanifest_1938090.acf")); } return p;
        }
        static string Pole(string t, string n) { Match m = Regex.Match(t, "\"" + n + "\"\\s+\"([^\"]*)\""); return m.Success ? m.Groups[1].Value : ""; }
        public bool SteamAktualizacja() { int f; return Id == "steam" && File.Exists(Manifest) && int.TryParse(Pole(File.ReadAllText(Manifest), "StateFlags"), out f) && (f & (2 | 512 | 1024)) != 0; }
        /// <summary>Inne gry pobierane teraz przez Steam.</summary>
        public static List<string> SteamPobiera()
        {
            List<string> w = new List<string>(); foreach (string b in SteamBiblioteki()) { string k = Path.Combine(b, "steamapps"); if (!Directory.Exists(k)) continue; foreach (string f in Directory.GetFiles(k, "appmanifest_*.acf")) { if (f.EndsWith("_1938090.acf", StringComparison.OrdinalIgnoreCase)) continue; string t; try { t = File.ReadAllText(f); } catch (IOException) { continue; } int s; if (int.TryParse(Pole(t, "StateFlags"), out s) && (s & (512 | 1024)) != 0 && Pole(t, "name").Length > 0) w.Add(Pole(t, "name")); } } return w;
        }
        static bool Wer(string v) { return Regex.IsMatch(v ?? "", @"^\d+(\.\d+){2,}$"); }
        public WersjaGry WersjaGry()
        {
            if (Id == "steam") { if (!File.Exists(Manifest)) return null; string t = File.ReadAllText(Manifest), b = Pole(t, "buildid"); long s; return b.Length == 0 ? null : new WersjaGry { W = b, Od = long.TryParse(Pole(t, "LastUpdated"), out s) ? new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(s).ToLocalTime() : (DateTime?)null }; }
            string bi = Path.Combine(Katalog, ".build.info"); if (Id == "battlenet" && File.Exists(bi)) { WersjaGry g = ZBuildInfo(File.ReadAllLines(bi)); if (g != null) { g.Od = File.GetLastWriteTime(bi); return g; } }
            if (Id == "xbox" && Wersja.Length > 0) return new WersjaGry { W = Wersja }; if (Exe.Length > 0 && File.Exists(Exe)) { string v = FileVersionInfo.GetVersionInfo(Exe).FileVersion; if (!string.IsNullOrEmpty(v)) return new WersjaGry { W = v.Trim(), Od = File.GetLastWriteTime(Exe) }; } return null;
        }
        public static WersjaGry ZBuildInfo(string[] linie)
        {
            string[] l = linie.Where(x => x.Length > 0 && !Regex.IsMatch(x, @"^\s*#")).ToArray(); if (l.Length < 2) return null; string[] h = l[0].Split('|').Select(x => x.Split('!')[0].Trim()).ToArray(); int iv = Array.IndexOf(h, "Version"), ia = Array.IndexOf(h, "Active");
            foreach (string r in l.Skip(1)) { string[] c = r.Split('|'); if (ia >= 0 && c.Length > ia && c[ia] != "1") continue; string v = iv >= 0 && c.Length > iv ? c[iv] : ""; if (!Wer(v)) v = c.FirstOrDefault(Wer) ?? ""; if (v.Length > 0) return new WersjaGry { W = v }; } return null;
        }
        /// <summary>Uruchamia grę przez jej platformę; zwraca wpis do dziennika.</summary>
        public string Uruchom()
        {
            if (Id == "battlenet") { if (Launcher.Length > 0 && File.Exists(Launcher)) Process.Start(Launcher, "--exec=\"launch AUKS\""); else Process.Start(Start); return "Call of Duty: uruchamianie przez Battle.net"; } Process.Start(Start); return Id == "xbox" ? "Call of Duty: uruchamianie przez aplikację Xbox" : "Call of Duty: uruchamianie przez Steam";
        }
    }
}
