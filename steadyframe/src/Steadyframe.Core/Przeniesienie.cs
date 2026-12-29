// Przejście z COD Godmode 2.0: kopia danych, odłożenie skryptów 2.0, usunięcie ich skrótów i wpisów, dołączenie sesji z innego folderu (np. z wersji próbnej).
// Historia, ustawienia i wzorzec zostają tam, gdzie były. Żaden plik spoza listy nie jest ruszany.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using Microsoft.Win32;

namespace Steadyframe.Core
{
    public sealed class Przeniesienie
    {
        public const string Skr = "03_Skrypty_i_narzedzia"; public string Dane; public Action<string> Log = t => { }; public Func<DateTime> Teraz = () => DateTime.Now; string Kopie_ { get { return Path.Combine(Dane, "_kopie_zapasowe"); } }
        static readonly string[] Program20 = { "Autopilot_COD.ps1", "Graj_COD.ps1", "Graj_COD.bat", "Hud_COD.ps1", "Jezyk_COD.ps1", "Klatki_COD.ps1", "Kontrola_COD.ps1", "Okno_COD.ps1", "Panel_COD.ps1", "Pomocnik_COD.ps1", "Raport_COD.ps1", "Starlink_COD.ps1", "Statystyki_COD.ps1", "Straznik_COD.ps1", "Zasobnik_COD.ps1", "Zapisz_wzorzec_COD.bat", "Zasobnik_COD.log", "diagnostyka_COD.log", "Graj_COD.klatki.json", @"widzet\Status.ini" };
        static readonly string[] Obok20 = { "godmode.ico", "README.txt", "LICENSE.txt", "PresentMon_LICENSE.txt" }, Zbedne20 = { @"PresentMon\PresentMon-2.6.0-x64.exe", @"Starlink\grpcurl.exe", @"Starlink\grpcurl_LICENSE.txt" };   // dodatki przychodzą z nowym programem

        /// <summary>Folder główny zainstalowanego COD Godmode 2.0 albo null.</summary>
        public static string Folder20() { string p = Komputer.Rej(@"HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall\COD_Godmode", "InstallLocation") as string; return !string.IsNullOrEmpty(p) && Directory.Exists(Path.Combine(p, Skr)) ? p : null; }
        public bool Jest20 { get { return File.Exists(Path.Combine(Dane, "Zasobnik_COD.ps1")); } }

        /// <summary>Historia i ustawienia do jednego ZIP-a przed zmianami.</summary>
        public string Kopia()
        {
            Directory.CreateDirectory(Kopie_); string z = Path.Combine(Kopie_, "przed_Steadyframe_" + Teraz().ToString("yyyyMMdd_HHmmss", Liczby.IC) + ".zip"); int n = 0;
            using (FileStream f = new FileStream(z, FileMode.CreateNew)) using (ZipArchive a = new ZipArchive(f, ZipArchiveMode.Create)) foreach (string p in Directory.GetFiles(Dane).Where(x => new[] { ".csv", ".json" }.Contains(Path.GetExtension(x).ToLowerInvariant())).OrderBy(x => x)) { using (Stream c = a.CreateEntry(Path.GetFileName(p), CompressionLevel.Optimal).Open()) using (FileStream s = new FileStream(p, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) s.CopyTo(c); n++; } Log("Przeniesienie: kopia " + n + " plików danych → " + Path.GetFileName(z)); return z;
        }
        /// <summary>Skrypty 2.0 trafiają do kopii zapasowych (nie są kasowane).</summary>
        public int Odloz()
        {
            string k = Path.Combine(Kopie_, "COD_Godmode_2.0"), dom = Path.GetDirectoryName(Dane); int n = 0; Action<string, string> P = (z, d) => { if (!File.Exists(z)) return; Directory.CreateDirectory(Path.GetDirectoryName(d)); if (File.Exists(d)) File.Delete(d); File.Move(z, d); n++; };
            foreach (string x in Program20) P(Path.Combine(Dane, x), Path.Combine(k, Skr, x)); string ik = Path.Combine(Dane, "ikony"); if (Directory.Exists(ik)) foreach (string x in Directory.GetFiles(ik, "godmode_*")) P(x, Path.Combine(k, Skr, "ikony", Path.GetFileName(x))); if (File.Exists(Path.Combine(dom, "Odinstaluj_COD_Godmode.exe"))) { foreach (string x in Obok20) P(Path.Combine(dom, x), Path.Combine(k, x)); File.Delete(Path.Combine(dom, "Odinstaluj_COD_Godmode.exe")); }
            foreach (string x in Zbedne20) UsunPlik(Path.Combine(Dane, x)); foreach (string x in new[] { "ikony", "widzet", "PresentMon", "Starlink" }) { string d = Path.Combine(Dane, x); UsunPusty(d); } Log("Przeniesienie: " + n + " plików programu 2.0 odłożonych do _kopie_zapasowe\\COD_Godmode_2.0"); return n;
        }
        /// <summary>Skróty, start z Windows i wpis w Aplikacjach programu 2.0. Pomocnik systemowy zostaje – korzysta z niego Steadyframe.</summary>
        public void Skroty20(string pulpit, string programy, string autostart)
        {
            Action<string> U = p => { if (File.Exists(p)) { File.Delete(p); Log("Przeniesienie: usunięty skrót " + Path.GetFileName(p)); } }; U(Path.Combine(pulpit, "COD Godmode.lnk")); U(Path.Combine(autostart, "COD Godmode - ikona przy zegarze.lnk")); string m = Path.Combine(programy, "COD Godmode"); if (Directory.Exists(m)) { foreach (string p in Directory.GetFiles(m, "*.lnk")) File.Delete(p); UsunPusty(m); Log("Przeniesienie: usunięty folder skrótów COD Godmode w menu Start"); }
        }
        public void Wpisy20()
        {
            const string z = "COD Godmode - ikona przy zegarze"; try { if (HarmonogramZadan.Jest(z)) { HarmonogramZadan.Usun(z); Log("Przeniesienie: usunięte zadanie startu COD Godmode"); } } catch (Exception e) { Log("Przeniesienie: zadanie startu 2.0 zostało – " + e.Message); }
            foreach (string k in new[] { @"Software\Microsoft\Windows\CurrentVersion\Uninstall\COD_Godmode", @"Software\Classes\AppUserModelId\COD.Godmode" }) Registry.CurrentUser.DeleteSubKeyTree(k, false);
        }
        /// <summary>Pliki pomocnicze skryptów 2.0 w %LOCALAPPDATA%\COD_Godmode (folder zostaje).</summary>
        public static void Lokalne20(string lokalne)
        {
            if (!Directory.Exists(lokalne)) return; foreach (string p in Directory.GetFiles(lokalne, "*.dll").Concat(new[] { "powiadomienia.jsonl", "powiadomienia_odlozone.jsonl", "aktualizacja_wynik.json", "aktualizuj.flag", "Zainstaluj aktualizacje COD Godmode.lnk", "raport_stabilnosc.html", "raport_tygodnie.html", "mecze_v42.txt", "naprawa_wzorzec.txt", "zapis_wzorzec.txt" }.Select(x => Path.Combine(lokalne, x)))) try { File.Delete(p); } catch (UnauthorizedAccessException) { } catch (IOException) { }
        }

        // ---------- dołączenie danych z innego folderu ----------
        static readonly string[] Tabele = { "historia_sesji.csv", "historia_meczow.csv", "historia_starlink.csv", "historia_benchmarkow.csv", "historia_wersji.csv", "historia_testow.csv", "historia_diagnoza.csv", "historia_awarii.csv", "historia_ustawien.csv", "tagi_sesji.csv" };
        static Func<string[], string> Klucz(List<string> k) { int a = k.IndexOf("plik_lacza"), od = k.IndexOf("od"), d = k.IndexOf("data"), c = k.IndexOf("czas"); return w => a >= 0 ? w[a] : d >= 0 ? w[d] + " " + (c >= 0 ? w[c] : "") : od >= 0 ? w[od] : ""; }
        /// <summary>Wiersze z „inny”, których nie ma w „cel”, na swoje miejsce w czasie. Zwraca liczbę dodanych.</summary>
        public static int Scal(string cel, string inny)
        {
            if (!File.Exists(inny)) return 0; List<string> b = Csv.Linie(inny).Where(x => x.Length > 0).ToList(); if (b.Count < 2) return 0; if (!File.Exists(cel)) { File.Copy(inny, cel); return b.Count - 1; } List<string> a = Csv.Linie(cel).Where(x => x.Length > 0).ToList(); if (a.Count == 0) { File.Copy(inny, cel, true); return b.Count - 1; }
            List<string> ka = a[0].TrimStart('\uFEFF').Split(';').ToList(), kb = b[0].TrimStart('\uFEFF').Split(';').ToList(), k = ka.Concat(kb.Where(x => !ka.Contains(x))).ToList(); Func<string, List<string>, string[]> P = (l, kk) => { string[] w = Csv.Pola(l); Dictionary<string, string> s = new Dictionary<string, string>(); for (int i = 0; i < kk.Count; i++) s[kk[i]] = i < w.Length ? w[i] : ""; return k.Select(x => s.ContainsKey(x) ? s[x] : "").ToArray(); };
            Func<string[], string> kl = Klucz(k); int ip = k.IndexOf("plik_lacza"); List<string[]> wa = a.Skip(1).Select(x => P(x, ka)).ToList(); HashSet<string> sa = new HashSet<string>(wa.Select(x => string.Join(";", x))), pliki = new HashSet<string>(ip >= 0 ? wa.Select(x => x[ip]).Where(x => x.Length > 0) : new string[0], StringComparer.OrdinalIgnoreCase); List<string[]> nowe = b.Skip(1).Select(x => P(x, kb)).Where(x => !sa.Contains(string.Join(";", x)) && (ip < 0 || !pliki.Contains(x[ip]))).ToList(); if (nowe.Count == 0) return 0;
            foreach (string[] n in nowe) { string z = kl(n); int i = wa.Count; if (z.Length > 0) while (i > 0 && string.CompareOrdinal(kl(wa[i - 1]), z) > 0) i--; wa.Insert(i, n); } Func<string, string> cu = s => s.IndexOfAny(new[] { ';', '"', '\n' }) >= 0 ? "\"" + s.Replace("\"", "\"\"") + "\"" : s; Kopie.Zrob(cel, "yyyyMMdd_HHmmss", "scalenie"); Pliki.ZapiszBezpiecznie(cel, string.Join("\r\n", new[] { string.Join(";", k) }.Concat(wa.Select(x => string.Join(";", x.Select(cu))))) + "\r\n", true); return nowe.Count;
        }
        static int Brakujace(string z, string d, string maska) { if (!Directory.Exists(z)) return 0; int n = 0; Directory.CreateDirectory(d); foreach (string p in Directory.GetFiles(z, maska)) { string c = Path.Combine(d, Path.GetFileName(p)); if (File.Exists(c)) continue; File.Copy(p, c); n++; } return n; }
        /// <summary>Pusty folder; OneDrive oznacza foldery jako tylko do odczytu, a pozostawiony pusty folder w niczym nie przeszkadza.</summary>
        void UsunPusty(string d) { try { if (!Directory.Exists(d) || Directory.EnumerateFileSystemEntries(d).Any()) return; new DirectoryInfo(d).Attributes = FileAttributes.Directory; Directory.Delete(d); } catch (IOException e) { Log("Przeniesienie: pusty folder został – " + e.Message); } catch (UnauthorizedAccessException e) { Log("Przeniesienie: pusty folder został – " + e.Message); } }
        static void UsunPlik(string p) { if (File.Exists(p)) File.Delete(p); }
        bool Nowszy(string inny, string nazwa) { string a = Path.Combine(Dane, nazwa), b = Path.Combine(inny, nazwa); if (!File.Exists(b)) return false; if (File.Exists(a) && (File.GetLastWriteTimeUtc(b) <= File.GetLastWriteTimeUtc(a) || File.ReadAllText(a) == File.ReadAllText(b))) return false; File.Copy(b, a, true); Log("Dołączenie: " + nazwa + " – nowsza wersja z drugiego folderu"); return true; }
        /// <summary>Sesje, mecze, pomiary, benchmarki i stan Autopilota z drugiego folderu danych. Drugi raz nic nie dodaje.</summary>
        public int Dolacz(string inny)
        {
            int r = 0; foreach (string t in Tabele) { int n = Scal(Path.Combine(Dane, t), Path.Combine(inny, t)); r += n; if (n > 0) Log("Dołączenie: " + t + " + " + n); } int p = Brakujace(Path.Combine(inny, "logi_lacza"), Path.Combine(Dane, "logi_lacza"), "*.csv"), b = Brakujace(Path.Combine(Path.GetDirectoryName(inny), @"07_Call_of_Duty_MW4\benchmarki"), Path.Combine(Path.GetDirectoryName(Dane), @"07_Call_of_Duty_MW4\benchmarki"), "*.csv"); if (p + b > 0) Log("Dołączenie: pliki pomiarów " + p + ", benchmarki " + b);
            if (Nowszy(inny, "autopilot.json")) { string wa = Path.Combine(Dane, "COD_wzorzec.json"), wb = Path.Combine(inny, "COD_wzorzec.json"); if (File.Exists(wb) && (!File.Exists(wa) || File.ReadAllText(wa) != File.ReadAllText(wb))) { File.Copy(wb, wa, true); Log("Dołączenie: COD_wzorzec.json – razem z Autopilotem"); } }   // Autopilot i wzorzec muszą opisywać ten sam wariant
            foreach (string n in new[] { "tryb_gry_ustawienia.json", "tryb_gry_programy.json", "Graj_COD.wersje.json", "Graj_COD.grafika.json" }) if (Nowszy(inny, n)) r++; return r;
        }
    }
}
