// Dane strony Ustawienia: programy w tle, dźwięk i lista wzorca, profil grafiki, pomocnik systemowy, start z Windows. Bez okien.
using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security;
using System.Security.Principal;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Win32;

namespace Steadyframe.Core
{
    public static class Kopie
    {
        /// <summary>Kopia pliku w _kopie_zapasowe przed zmianą.</summary>
        public static void Zrob(string plik, string wzorCzasu, string dopisek) { string k = Path.Combine(Path.GetDirectoryName(plik), "_kopie_zapasowe"); Directory.CreateDirectory(k); File.Copy(plik, Path.Combine(k, Path.GetFileName(plik) + ".backup_" + DateTime.Now.ToString(wzorCzasu, Liczby.IC) + "_" + dopisek), true); }
        public static void Ustawien(string plik) { Zrob(plik, "yyyyMMdd_HHmm", "ustawienia"); }
    }

    // ---------- programy zamykane na czas gry ----------
    public sealed class ProgramWTle { public string Nazwa = "", Proces = "", Uruchom = ""; public bool Zamykaj; }
    public static class ProgramyWTle
    {
        const string Opis = "Programy zamykane na czas gry i przywracane po grze. Zmieniaj w Ustawieniach (ikona przy zegarze). Nie dodawaj tu SteelSeries (słuchawki), Steam ani Claude.";
        static readonly string[] Blokowane = { "steam", "steamwebhelper", "steamservice", "claude", "explorer", "powershell", "pwsh", "conhost", "cmd", "WindowsTerminal", "ApplicationFrameHost", "TextInputHost", "SystemSettings", "ShellExperienceHost", "StartMenuExperienceHost", "SearchHost", "LockApp", "LenovoLegionToolkit", "Lenovo Legion Toolkit", "MSIAfterburner", "RTSS", "Rainmeter", "wallpaper32", "wallpaper64", "webwallpaper32", "TranslucentTB", "NVIDIA app", "NVIDIA Overlay", "nvcontainer", "Taskmgr", "notepad", "Steadyframe", "sp26-cod" };
        public static string Plik(string katalog) { return Path.Combine(katalog, "tryb_gry_programy.json"); }
        static ProgramWTle P(string n, string p, string u) { return new ProgramWTle { Nazwa = n, Proces = p, Uruchom = u }; }
        public static List<ProgramWTle> Wczytaj(string katalog)
        {
            string p = Plik(katalog); if (!File.Exists(p)) return new List<ProgramWTle> { P("WhatsApp", "WhatsApp.Root", @"shell:AppsFolder\5319275A.WhatsAppDesktop_cv1g1gvanyjgm!App"), P("Discord", "Discord", @"shell:AppsFolder\com.squirrel.Discord.Discord"), P("Microsoft Teams", "ms-teams", @"shell:AppsFolder\MSTeams_8wekyb3d8bbwe!MSTeams"), P("Microsoft Edge", "msedge", "msedge.exe") };   // nic nie jest zamykane bez wyboru w Ustawieniach
            try { return Json.Obiekt(File.ReadAllText(p)).Lista("programy").OfType<JObj>().Select(x => new ProgramWTle { Nazwa = x.T("nazwa"), Proces = x.T("proces"), Uruchom = x.T("uruchom"), Zamykaj = x.B("zamykaj") }).ToList(); } catch (FormatException) { return new List<ProgramWTle>(); }
        }
        static string Klucz(IEnumerable<ProgramWTle> l) { return string.Join(";", l.Select(x => x.Proces + "|" + x.Zamykaj)); }
        /// <summary>true = lista się zmieniła i jest zapisana (kopia poprzedniej obok).</summary>
        public static bool Zapisz(string katalog, List<ProgramWTle> l)
        {
            if (string.Equals(Klucz(Wczytaj(katalog)), Klucz(l), StringComparison.OrdinalIgnoreCase)) return false; string p = Plik(katalog); if (File.Exists(p)) Kopie.Ustawien(p);
            JObj o = new JObj(); o["opis"] = Opis; o["programy"] = l.Select(x => { JObj q = new JObj(); q["nazwa"] = x.Nazwa; q["proces"] = x.Proces; q["uruchom"] = x.Uruchom; q["zamykaj"] = x.Zamykaj; return (object)q; }).ToList(); Pliki.ZapiszBezpiecznie(p, Json.Zapisz(o), true); return true;
        }
        /// <summary>Programy z otwartym oknem, które można dodać. Nazwa sprawdzana najpierw – procesu gry nie dotykamy wcale.</summary>
        public static List<ProgramWTle> Otwarte()
        {
            Dictionary<string, ProgramWTle> w = new Dictionary<string, ProgramWTle>(StringComparer.OrdinalIgnoreCase); string win = Environment.GetFolderPath(Environment.SpecialFolder.Windows) + "\\";
            foreach (Process p in Process.GetProcesses()) using (p)
            {
                string n = p.ProcessName; if (w.ContainsKey(n) || Blokowane.Contains(n, StringComparer.OrdinalIgnoreCase) || new[] { "SteelSeries", "Claude", "cod" }.Any(x => n.StartsWith(x, StringComparison.OrdinalIgnoreCase))) continue;
                try { if (p.MainWindowHandle == IntPtr.Zero || p.MainWindowTitle.Length == 0) continue; string s = p.MainModule.FileName; if (s.StartsWith(win, StringComparison.OrdinalIgnoreCase)) continue; string o = p.MainModule.FileVersionInfo.FileDescription; w[n] = P(string.IsNullOrEmpty(o) ? n : o, n, s); w[n].Zamykaj = true; }
                catch (System.ComponentModel.Win32Exception) { } catch (InvalidOperationException) { }   // program innego użytkownika albo właśnie zamknięty
            }
            return w.Values.OrderBy(x => x.Nazwa, StringComparer.CurrentCultureIgnoreCase).ToList();
        }
    }

    // ---------- wzorzec: dźwięk, lista wartości, profil grafiki ----------
    public sealed class OpisKlucza { public string V = ""; public string[] Opcje; public double? Min, Maks; }
    public sealed class ZmianaWzorca { public string Sekcja, Klucz, Bylo, Jest; }
    public sealed class ProfilGrafiki { public string Id = "", Nazwa = "własny", Dlss = ""; }
    public static class EdycjaWzorca
    {
        const string KluczDlss = "DLSSPerfModeMP@0"; static readonly string[][] Profile = { new[] { "opoznienie", "Opóźnienie", "Ultra Performance" }, new[] { "balans", "Balans", "Maximum Performance" } };
        static bool Ten(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }
        public static string Plik(string katalog) { return Path.Combine(katalog, "COD_wzorzec.json"); }
        public static JObj Wczytaj(string katalog) { try { string p = Plik(katalog); return File.Exists(p) ? Json.Obiekt(File.ReadAllText(p)) : null; } catch (FormatException) { return null; } }

        static readonly Regex Linia = new Regex(@"(?m)^(?<k>[^;=\r\n/]+);[^=\r\n]*=[ \t]*(?<v>[^\r\n]*?)(?:[ \t]*//[ \t]*(?<c>[^\r\n]*?))?[ \t]*\r?$"), Lista = new Regex("^one of (.+)$", RegexOptions.IgnoreCase), Zakres = new Regex(@"^(-?[\d.]+) to (-?[\d.]+)$", RegexOptions.IgnoreCase), Dziesietna = new Regex(@"\.\d{6}$");
        /// <summary>„sekcja|klucz” → wartość w grze i dozwolone wartości z komentarza w pliku gry.</summary>
        public static Dictionary<string, OpisKlucza> Opisy(string katalog, string folderGry)
        {
            Dictionary<string, OpisKlucza> w = new Dictionary<string, OpisKlucza>(StringComparer.OrdinalIgnoreCase);
            foreach (KeyValuePair<string, string> p in new Wzorzec(katalog, folderGry, () => false).PlikiGry())
            {
                string t; if (p.Value == null || !File.Exists(p.Value)) continue; try { using (StreamReader r = new StreamReader(new FileStream(p.Value, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))) t = r.ReadToEnd(); } catch (IOException) { continue; }
                foreach (Match m in Linia.Matches(t))
                {
                    OpisKlucza o = new OpisKlucza { V = m.Groups["v"].Value.Trim() }; string c = m.Groups["c"].Value; Match a = Lista.Match(c), b = Zakres.Match(c);
                    if (a.Success) o.Opcje = a.Groups[1].Value.Split(',').Select(x => x.Trim()).Where(x => x.Length > 0).ToArray(); else if (b.Success) { o.Min = double.Parse(b.Groups[1].Value, Liczby.IC); o.Maks = double.Parse(b.Groups[2].Value, Liczby.IC); } else if (Ten(o.V, "true") || Ten(o.V, "false")) o.Opcje = new[] { "true", "false" };
                    w[p.Key + "|" + m.Groups["k"].Value.Trim()] = o;
                }
            }
            return w;
        }
        /// <summary>Wartości do wyboru na liście (surowe, jak w pliku gry).</summary>
        public static List<string> Wartosci(KluczGry k, OpisKlucza o, string v)
        {
            List<string> l = new List<string>(); string[] pod = k.Podpowiedzi ?? new string[0];
            if (o != null && o.Opcje != null) l.AddRange(o.Opcje);
            else if (o != null && o.Min.HasValue)
            {
                bool dz = Dziesietna.IsMatch(o.V) || Dziesietna.IsMatch(v); if (!dz && o.Maks - o.Min <= 16) for (int i = (int)Math.Round(o.Min.Value); i <= (int)Math.Round(o.Maks.Value); i++) l.Add(i.ToString(Liczby.IC));
                else foreach (string x in pod) { double d = double.Parse(x, Liczby.IC); if (d >= o.Min && d <= o.Maks) l.Add(dz ? d.ToString("F6", Liczby.IC) : ((int)Math.Round(d)).ToString(Liczby.IC)); }
            }
            else l.AddRange(pod);
            if (v.Length > 0 && !l.Contains(v)) l.Insert(0, v); if (o != null && o.V.Length > 0 && !l.Contains(o.V)) l.Add(o.V); return l;
        }
        public static void Zmien(string katalog, List<ZmianaWzorca> z)
        {
            string p = Plik(katalog); JObj w = Json.Obiekt(File.ReadAllText(p)); Kopie.Zrob(p, "yyyyMMdd_HHmmss", "edycja"); foreach (ZmianaWzorca x in z) w.O(x.Sekcja)[x.Klucz] = x.Jest; Pliki.ZapiszBezpiecznie(p, Json.Zapisz(w), false);
        }
        /// <summary>Urządzenie dźwięku pilnowane przez Graj ("" = bez zmian). true = zapisane.</summary>
        public static bool Dzwiek(string katalog, string urzadzenie, bool mikrofon)
        {
            JObj w = Wczytaj(katalog); if (w == null) return false; JObj a = w.O("audio"); string bylo = a != null ? a.T("urzadzenie") : ""; bool bm = a != null && a.B("domyslnyMikrofonWindows"); if (Ten(bylo, urzadzenie) && (urzadzenie.Length == 0 || bm == mikrofon)) return false;
            string p = Plik(katalog); Kopie.Ustawien(p); byte[] r = File.ReadAllBytes(p); bool bom = r.Length >= 3 && r[0] == 0xEF && r[1] == 0xBB && r[2] == 0xBF;
            if (urzadzenie.Length > 0) { a = new JObj(); a["urzadzenie"] = urzadzenie; a["domyslnyMikrofonWindows"] = mikrofon; w["audio"] = a; } else w.Usun("audio"); Pliki.ZapiszBezpiecznie(p, Json.Zapisz(w), bom); return true;
        }
        /// <summary>Aktywny profil według wzorca; Id "" = własne ustawienie, null = wzorzec bez trybu DLSS.</summary>
        public static ProfilGrafiki Profil(string katalog)
        {
            JObj w = Wczytaj(katalog), u = w != null ? w.O("ustawienia") : null; if (u == null || !u.Ma(KluczDlss)) return null; string d = u.T(KluczDlss); string[] p = Profile.FirstOrDefault(x => Ten(x[2], d)); return p == null ? new ProfilGrafiki { Dlss = d } : new ProfilGrafiki { Id = p[0], Nazwa = p[1], Dlss = d };
        }
        public static bool UstawProfil(string katalog, string id, Action<string> log)
        {
            string[] p = Profile.FirstOrDefault(x => x[0] == id); JObj w = Wczytaj(katalog), u = w != null ? w.O("ustawienia") : null; if (p == null || u == null) return false; Kopie.Zrob(Plik(katalog), "yyyyMMdd_HHmmss", "profil"); u[KluczDlss] = p[2]; Pliki.ZapiszBezpiecznie(Plik(katalog), Json.Zapisz(w), false); log("Profil grafiki: " + p[1] + " (" + KluczDlss + " = " + p[2] + ")"); return true;
        }
        /// <summary>Włączone teraz wyjścia dźwięku Windows (nazwy).</summary>
        public static List<string> Glosniki()
        {
            List<string> l = new List<string>(); using (RegistryKey b = Registry.LocalMachine.OpenSubKey(@"SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render")) if (b != null) foreach (string n in b.GetSubKeyNames().OrderBy(x => x, StringComparer.CurrentCultureIgnoreCase)) using (RegistryKey u = b.OpenSubKey(n), q = b.OpenSubKey(n + @"\Properties"))
            { if (u == null || q == null || !(u.GetValue("DeviceState") is int) || (int)u.GetValue("DeviceState") != 1) continue; string d = q.GetValue("{b3f8fa53-0004-438e-9003-51a46e139bfc},6") as string; if (string.IsNullOrEmpty(d)) d = q.GetValue("{a45c254e-df1c-4efd-8020-67d146a850e0},2") as string; if (!string.IsNullOrEmpty(d) && !l.Contains(d)) l.Add(d); } return l;
        }
    }

    // ---------- teksty stanu ----------
    public static class Zasilanie
    {
        [DllImport("powrprof.dll")] static extern uint PowerGetEffectiveOverlayScheme(out Guid g); public const string Najlepsza = "ded574b5-45a0-4f42-8737-46345c09c238";
        public static string Teraz() { Guid g; try { return PowerGetEffectiveOverlayScheme(out g) == 0 ? g.ToString() : ""; } catch (EntryPointNotFoundException) { return ""; } }
        public static string Nazwa(string g) { return g == Najlepsza ? "Najlepsza wydajność" : g == "00000000-0000-0000-0000-000000000000" ? "Zrównoważony" : g == "961cc777-2547-4f9d-8174-7d86181b8a7a" ? "Lepsza bateria" : g == "3af9b8d9-7c97-431d-ad78-34a8bfea439f" ? "Najlepsza efektywność energetyczna" : g; }
    }
    public static class OpisyUstawien
    {
        /// <summary>Co tryb gry przełączy przy starcie (Ustawienia → Tryb gry).</summary>
        public static string Optymalizacja(Ustawienia u, bool legion, string trybLegion, string zasilanie, Jezyk j)
        {
            List<string> c = new List<string>(); string tw = j.Tr("Tryb własny"), wg = j.Tr("w grze"), nw = j.Tr("Najlepsza wydajność"), za = j.Tr("zasilanie") + ": "; Dictionary<string, string> nz = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase) { { "performance", "Wydajność" }, { "balance", "Zrównoważony" }, { "quiet", "Cichy" }, { "extreme", "Ekstremalny" } }; string n;
            if (u.Wl("optLegion") && legion) c.Add(trybLegion == "godmode" ? "Legion: " + tw + " ✓" : !string.IsNullOrEmpty(trybLegion) ? "Legion: " + j.Tr(nz.TryGetValue(trybLegion, out n) ? n : trybLegion) + " → " + tw + " " + wg : "Legion: " + tw + " " + wg);
            if (u.Wl("optZasilanie")) c.Add(zasilanie == Zasilanie.Najlepsza ? za + nw + " ✓" : !string.IsNullOrEmpty(zasilanie) ? za + j.Tr(Zasilanie.Nazwa(zasilanie)) + " → " + nw + " " + wg : za + nw + " " + wg); return c.Count == 0 ? j.Tr("Teraz: bez przełączania trybów zasilania") : j.Tr("Teraz") + ": " + string.Join(" · ", c);
        }
        /// <summary>Przeszkody w tle z ostatniej sesji.</summary>
        public static string Straznik(string katalog)
        {
            Wiersz h = Csv.Czytaj(Path.Combine(katalog, "historia_sesji.csv")).LastOrDefault(x => (x.L("minuty") ?? 0) >= 10); if (h == null || h["tlo_skoki"] == null) return "Dane pojawią się po najbliższej sesji."; string d = h.T("data"); DateTime t; if (DateTime.TryParseExact(d, "yyyy-MM-dd", Liczby.IC, System.Globalization.DateTimeStyles.None, out t)) d = t.ToString("dd.MM", Liczby.IC); d = "Ostatnia sesja (" + d + " " + h.T("start") + "): "; return d + (h.T("tlo_skoki").Length == 0 ? "bez skoków w tle." : h.T("tlo_skoki"));
        }
    }

    // ---------- pomocnik systemowy (zadanie z uprawnieniami administratora, włączane jedną zgodą) ----------
    public sealed class Pomocnik
    {
        const string Zadanie = @"\COD Godmode\COD Godmode - pomocnik"; readonly string program, wymiana, skrypt; readonly Action<string> log;
        public Pomocnik(string katalogPomocnika, string katalogWymiany, string katalogProgramu, Action<string> dziennik) { program = katalogPomocnika; wymiana = katalogWymiany; skrypt = Narzedzia.Plik(katalogProgramu, "Pomocnik_COD.ps1"); log = dziennik; Start = () => HarmonogramZadan.Uruchom(Zadanie); }
        public Action Start;   // w testach podmieniane
        public static string KatalogSystemowy { get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "COD Godmode"); } }
        /// <summary>null = pomocnik nie jest włączony.</summary>
        public JObj Stan() { string p = Path.Combine(program, "pomocnik_stan.json"); try { return File.Exists(p) ? Json.Obiekt(File.ReadAllText(p)) : null; } catch (FormatException) { return null; } catch (IOException) { return null; } }
        public int WersjaZrodla() { if (!File.Exists(skrypt)) return 0; Match m = Regex.Match(File.ReadAllText(skrypt), @"(?m)^\$wersjaPomocnika\s*=\s*(\d+)"); return m.Success ? int.Parse(m.Groups[1].Value) : 0; }
        public string Dziennik { get { return Path.Combine(program, "pomocnik.log"); } }
        public bool Popros(string akcja, JObj opcje)
        {
            if (Stan() == null) return false; string id = DateTime.Now.ToString("yyyyMMddHHmmssfff", Liczby.IC) + "_" + Guid.NewGuid().ToString("N").Substring(0, 6); JObj o = new JObj(); o["id"] = id; o["akcja"] = akcja; o["opcje"] = opcje ?? new JObj(); o["czas"] = DateTime.Now.ToString("s", Liczby.IC);
            try { Directory.CreateDirectory(wymiana); File.WriteAllText(Path.Combine(wymiana, "pomocnik_zadanie_" + id + ".json"), Json.Zapisz(o), new UTF8Encoding(false)); Start(); return true; } catch (Exception e) { log("Pomocnik: zadanie się nie uruchomiło (" + akcja + ") – " + e.Message); return false; }
        }
        public static JObj Opcje(Ustawienia u) { JObj o = new JObj(); o["siec"] = u.Wl("sysSiec"); o["priorytet"] = u.Wl("sysPriorytet"); o["defender"] = u.Wl("sysDefender"); return o; }
        /// <summary>Odpowiedzi pomocnika; pliki są po odczycie usuwane.</summary>
        public List<JObj> Wyniki()
        {
            List<JObj> w = new List<JObj>(); if (Directory.Exists(wymiana)) foreach (string f in Directory.GetFiles(wymiana, "pomocnik_wynik_*.json").OrderBy(x => x, StringComparer.OrdinalIgnoreCase)) try { w.Add(Json.Obiekt(File.ReadAllText(f))); File.Delete(f); } catch (FormatException) { File.Delete(f); } catch (IOException) { } return w;
        }
        /// <summary>Włączenie albo aktualizacja: jedno okno zgody administratora. null = okno pokazane, inaczej powód.</summary>
        public string Instaluj()
        {
            if (!File.Exists(skrypt)) return "brak pliku Pomocnik_COD.ps1 – zainstaluj Steadyframe ponownie"; string kto; using (WindowsIdentity w = WindowsIdentity.GetCurrent()) kto = w.Name;
            try { using (Process.Start(new ProcessStartInfo("powershell.exe", "-NoProfile -ExecutionPolicy Bypass -File \"" + skrypt + "\" -Instaluj -Uzytkownik \"" + kto + "\" -Wymiana \"" + wymiana + "\"") { Verb = "runas", UseShellExecute = true, WindowStyle = ProcessWindowStyle.Hidden })) { } log("Pomocnik: instalacja – okno zgody administratora"); return null; }
            catch (System.ComponentModel.Win32Exception e) { log("Pomocnik: instalacja anulowana – " + e.Message); return "zgoda administratora nie została udzielona"; }
        }
    }

    /// <summary>Harmonogram zadań Windows (COM, bez dodatkowych bibliotek).</summary>
    public static class HarmonogramZadan
    {
        static object W(object o, string n, params object[] p) { try { return o.GetType().InvokeMember(n, BindingFlags.InvokeMethod, null, o, p); } catch (TargetInvocationException e) { throw e.InnerException ?? e; } }
        static object Folder(string f) { object s = Activator.CreateInstance(Type.GetTypeFromProgID("Schedule.Service")); W(s, "Connect"); return W(s, "GetFolder", f); }
        public static bool Jest(string n) { try { return W(Folder("\\"), "GetTask", n) != null; } catch (FileNotFoundException) { return false; } catch (COMException) { return false; } }
        public static void Uruchom(string n) { W(W(Folder("\\"), "GetTask", n), "Run", new object[] { null }); }
        public static void Usun(string n) { W(Folder("\\"), "DeleteTask", n, 0); }
        /// <summary>Zadanie „po zalogowaniu” z uprawnieniami zwykłego użytkownika; tylkoSprawdz = Windows ocenia opis, niczego nie tworzy.</summary>
        public static void PoZalogowaniu(string n, string exe, string opis, bool tylkoSprawdz)
        {
            string kto; using (WindowsIdentity w = WindowsIdentity.GetCurrent()) kto = SecurityElement.Escape(w.Name);
            string x = "<Task version=\"1.2\" xmlns=\"http://schemas.microsoft.com/windows/2004/02/mit/task\"><RegistrationInfo><Description>" + SecurityElement.Escape(opis) + "</Description></RegistrationInfo><Triggers><LogonTrigger><UserId>" + kto + "</UserId></LogonTrigger></Triggers><Principals><Principal id=\"Author\"><UserId>" + kto + "</UserId><LogonType>InteractiveToken</LogonType><RunLevel>LeastPrivilege</RunLevel></Principal></Principals><Settings><MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy><DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries><StopIfGoingOnBatteries>false</StopIfGoingOnBatteries><ExecutionTimeLimit>PT0S</ExecutionTimeLimit><Priority>6</Priority></Settings><Actions Context=\"Author\"><Exec><Command>" + SecurityElement.Escape(exe) + "</Command><WorkingDirectory>" + SecurityElement.Escape(Path.GetDirectoryName(exe)) + "</WorkingDirectory></Exec></Actions></Task>";
            W(Folder("\\"), "RegisterTask", n, x, tylkoSprawdz ? 1 : 6, null, null, 3, null);
        }
    }

    /// <summary>Start z Windows: skrót w Autostarcie albo zadanie w Harmonogramie – zawsze tylko jeden sposób.</summary>
    public class StartZWindows
    {
        public const string Nazwa = "Steadyframe - ikona przy zegarze"; readonly string exe, skrot;
        public StartZWindows(string program, string folderAutostartu) { exe = program; skrot = Path.Combine(folderAutostartu, Nazwa + ".lnk"); }
        public virtual bool JestSkrot { get { return File.Exists(skrot); } } public virtual bool JestZadanie { get { return HarmonogramZadan.Jest(Nazwa); } }
        protected virtual void Zadanie(bool wl) { if (wl) HarmonogramZadan.PoZalogowaniu(Nazwa, exe, "Steadyframe: ikona przy zegarze od razu po zalogowaniu (Ustawienia → Ogólne)", false); else HarmonogramZadan.Usun(Nazwa); }
        protected virtual void Skrot(bool wl)
        {
            if (!wl) { File.Delete(skrot); return; } object sh = Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell")), l = sh.GetType().InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, sh, new object[] { skrot }); Action<string, string> u = (n, v) => l.GetType().InvokeMember(n, BindingFlags.SetProperty, null, l, new object[] { v });
            u("TargetPath", exe); u("WorkingDirectory", Path.GetDirectoryName(exe)); u("Description", "Steadyframe przy zegarze: gotowość do gry i tryb gry"); l.GetType().InvokeMember("Save", BindingFlags.InvokeMethod, null, l, null);
        }
        /// <summary>true = coś się zmieniło; blad = powód, gdy Harmonogram odmówił (zostaje skrót).</summary>
        public bool Ustaw(bool wl, bool odRazu, Action<string> log, out string blad)
        {
            blad = null; bool z = JestZadanie, s = JestSkrot; odRazu &= wl; if (wl == (z || s) && odRazu == z) return false;
            if (!wl) { if (z) Zadanie(false); if (s) Skrot(false); }
            else if (odRazu) { try { Zadanie(true); if (s) Skrot(false); } catch (Exception e) { log("Ustawienia (Harmonogram zadań): " + e.Message); if (!s) Skrot(true); blad = "Harmonogram zadań odmówił – zostaje skrót w Autostarcie."; } }
            else { if (z) Zadanie(false); if (!s) Skrot(true); }
            log("Ustawienia: start z Windows – " + (JestZadanie ? "Harmonogram zadań" : JestSkrot ? "skrót w Autostarcie" : "wyłączony")); return true;
        }
    }
}
