// Wzorzec ustawień gry: porównanie, przywracanie odchyleń, zapis nowego wzorca. Pliki gry zmienia tylko przy zamkniętej grze.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Win32;

namespace Steadyframe.Core
{
    public sealed class WynikKontroli
    {
        public bool Pominieto, BrakWzorca; public int Razem; public List<string> Wpisy = new List<string>(); static bool Od(string x, string p) { return x.StartsWith(p, StringComparison.OrdinalIgnoreCase); }
        public List<string> Roznice { get { return Wpisy.Where(x => Od(x, "Roznica")).ToList(); } } public List<string> Uwagi { get { return Wpisy.Where(x => Od(x, "UWAGA")).ToList(); } } public List<string> Korekty { get { return Wpisy.Where(x => Od(x, "Korekta")).ToList(); } }
    }

    public sealed class Wzorzec
    {
        sealed class Nv { public string K, N; public uint Id; public Dictionary<long, string> O; }
        static readonly Nv[] NvUst = {
            new Nv { K = "vsync", Id = 0x00A879CF, N = "V-Sync", O = new Dictionary<long, string> { { 0x08416747, "wymuszony WYL" }, { 0x47814940, "wymuszony WL" }, { 0x60925292, "wedlug aplikacji" }, { 0x18888888, "szybki (Fast Sync)" } } }, new Nv { K = "gsync", Id = 0x1094F157, N = "G-SYNC", O = new Dictionary<long, string> { { 0, "wylaczony" }, { 1, "wlaczony" } } },
            new Nv { K = "gsyncTryb", Id = 0x1194F158, N = "G-SYNC tryb", O = new Dictionary<long, string> { { 0, "wylaczony" }, { 1, "pelny ekran" }, { 2, "pelny ekran i okno" } } }, new Nv { K = "limitFps", Id = 0x10835002, N = "limit FPS sterownika", O = new Dictionary<long, string> { { 0, "wylaczony" } } }, new Nv { K = "cacheShaderow", Id = 0x00AC8497, N = "cache shaderow", O = new Dictionary<long, string> { { 4294967295, "bez limitu" } } } };
        readonly string katalog, players; readonly Func<bool> graDziala; static readonly UTF8Encoding U8 = new UTF8Encoding(false);
        public Wzorzec(string katalogProgramu, string folderGry, Func<bool> gra) { katalog = katalogProgramu; players = folderGry; graDziala = gra; }
        public string Plik { get { return Path.Combine(katalog, "COD_wzorzec.json"); } }

        public KeyValuePair<string, string>[] PlikiGry()
        {
            string p = Directory.Exists(players) ? Directory.GetDirectories(players).FirstOrDefault(x => Regex.IsMatch(Path.GetFileName(x), @"^\d{10,}$")) : null; Func<string, string, KeyValuePair<string, string>> z = (a, b) => new KeyValuePair<string, string>(a, b);
            return new[] { z("ustawienia", Path.Combine(players, "s.1.0.cod26.txt")), z("profil", p != null ? Path.Combine(p, "g.cod26.1.0.l.txt") : null), z("profilWZ", p != null ? Path.Combine(p, "g.cod26.pm.1.0.l.txt") : null) };
        }
        static Regex Wzor(string k) { return new Regex("(?m)^(" + Regex.Escape(k) + @";[^=\r\n]*=[ \t]*)([^\r\n]*?)([ \t]*//[^\r\n]*)?(?=\r?$)"); }   // Klucz@idx;hash;hash = wartość // komentarz
        static bool Ten(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }

        // ---------- urządzenia audio ----------
        sealed class Audio { public string Id, Opis; } const string Mm = @"SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\";
        static Audio Urzadzenie(string typ, string nazwa)
        {
            using (RegistryKey b = Registry.LocalMachine.OpenSubKey(Mm + typ)) if (b != null) foreach (string n in b.GetSubKeyNames().OrderBy(x => x, StringComparer.CurrentCultureIgnoreCase)) using (RegistryKey u = b.OpenSubKey(n))
            { if (u == null || !(u.GetValue("DeviceState") is int) || (int)u.GetValue("DeviceState") != 1) continue; string n1 = Wl(u, "{a45c254e-df1c-4efd-8020-67d146a850e0},2"), n2 = Wl(u, "{b3f8fa53-0004-438e-9003-51a46e139bfc},6"); if ((n2 + "\n" + n1).IndexOf(nazwa, StringComparison.OrdinalIgnoreCase) >= 0) return new Audio { Id = (typ == "Capture" ? "{0.0.1.00000000}." : "{0.0.0.00000000}.") + n.ToLowerInvariant(), Opis = n2.Length > 0 ? n2 : n1 }; } return null;
        }
        static string Wl(RegistryKey u, string n) { using (RegistryKey p = u.OpenSubKey("Properties")) return p != null ? (p.GetValue(n) as string) ?? "" : ""; }
        static string OpisMikrofonu(string id) { Match m = Regex.Match(id, @"(\{[0-9a-f\-]{36}\})$", RegexOptions.IgnoreCase); string o = id; if (m.Success) using (RegistryKey u = Registry.LocalMachine.OpenSubKey(Mm + @"Capture\" + m.Groups[1].Value)) if (u != null) o = Wl(u, "{b3f8fa53-0004-438e-9003-51a46e139bfc},6"); return o.Length > 0 ? o : "brak"; }

        // ---------- sterownik NVIDIA (tylko odczyt) ----------
        public static JObj NvidiaTeraz() { long[] w = NvAudio.NvGlobal(NvUst.Select(x => x.Id).ToArray()); if (w == null) return null; JObj o = new JObj(); for (int i = 0; i < w.Length; i++) o[NvUst[i].K] = w[i] == -1 ? "domyslne" : w[i] == -2 ? "blad" : "0x" + w[i].ToString("X8"); return o; }
        static string OpisNv(Nv n, string w) { if (!Regex.IsMatch(w, "^0x[0-9A-Fa-f]+$")) return w; long v = Convert.ToInt64(w.Substring(2), 16); string o; return n.O.TryGetValue(v, out o) ? o : n.K == "limitFps" ? v + " FPS" : w; }

        /// <summary>Porównuje ustawienia gry z wzorcem; popraw = przywraca odchylenia (kopia pliku obok).</summary>
        public WynikKontroli Kontrola(bool popraw)
        {
            WynikKontroli w = new WynikKontroli(); if (graDziala()) { w.Pominieto = true; w.Wpisy.Add("POMINIETO: gra jest uruchomiona"); return w; } if (!File.Exists(Plik)) { w.BrakWzorca = true; w.Wpisy.Add("BRAK WZORCA"); return w; }
            JObj wz = Json.Obiekt(File.ReadAllText(Plik)); foreach (string s in wz.Klucze) { JObj o = wz.O(s); if (o != null) w.Razem += s == "audio" ? 3 + (o.B("domyslnyMikrofonWindows") ? 1 : 0) : o.Klucze.Count(); }
            List<string[]> audio = new List<string[]>(); JObj au = wz.O("audio"); string an = au != null ? au.T("urzadzenie") : "";   // { klucz, wartość, opis }
            if (an.Length > 0)
            {
                Audio wy = Urzadzenie("Render", an), mi = Urzadzenie("Capture", an); if (wy != null) { audio.Add(new[] { "SoundOutputDevice@0", wy.Id, "wyjscie dzwieku -> " + wy.Opis }); audio.Add(new[] { "VoiceOutputDevice@0", wy.Id, "wyjscie czatu glosowego -> " + wy.Opis }); } else w.Wpisy.Add("UWAGA: dzwiek - nie widze urzadzenia '" + an + "' (sluchawki / odbiornik niepodlaczone?) - wyjscie dzwieku w grze bez zmian");
                if (mi != null) audio.Add(new[] { "SoundInputDevice@0", mi.Id, "mikrofon -> " + mi.Opis }); else w.Wpisy.Add("UWAGA: dzwiek - nie widze mikrofonu '" + an + "' - mikrofon w grze bez zmian");
                if (mi != null && au.B("domyslnyMikrofonWindows"))
                {
                    string inny = new[] { 0, 2 }.Select(r => NvAudio.Domyslne(1, r).ToLowerInvariant()).FirstOrDefault(x => x != mi.Id); if (inny != null)
                    { string byl = OpisMikrofonu(inny); if (!popraw) w.Wpisy.Add("Roznica (dzwiek): domyslny mikrofon Windows  " + byl + " (wzorzec: " + mi.Opis + ")"); else { int[] k = new[] { 0, 1, 2 }.Select(r => NvAudio.UstawDomyslne(mi.Id, r)).ToArray(); w.Wpisy.Add(k.Any(x => x != 0) ? "UWAGA: dzwiek - nie udalo sie ustawic domyslnego mikrofonu Windows (kody: " + string.Join(",", k) + " " + NvAudio.Blad + ")" : "Korekta (dzwiek): domyslny mikrofon Windows -> " + mi.Opis + "  (bylo: " + byl + ")"); } }
                }
            }
            JObj nv = wz.O("nvidia"); if (nv != null) { JObj t = NvidiaTeraz(); if (t == null) w.Wpisy.Add("UWAGA: NVIDIA - nie udalo sie odczytac ustawien sterownika (" + NvAudio.Blad + ")"); else foreach (string k in nv.Klucze) { Nv n = NvUst.FirstOrDefault(x => x.K == k); if (n != null && !Ten(t.T(k), nv.T(k))) w.Wpisy.Add("UWAGA: NVIDIA - " + n.N + ": " + OpisNv(n, t.T(k)) + " (wzorzec: " + OpisNv(n, nv.T(k)) + ") - zmienione w sterowniku (aktualizacja?), popraw w Panelu sterowania NVIDIA"); } }
            Dictionary<string, string> ap = StanAutopilota.Wczytaj(Path.Combine(katalog, "autopilot.json")).Wgrane.GroupBy(x => x.K).ToDictionary(x => x.Key, x => x.Last().B);   // wartości wpisane przez Autopilota to nie zmiana użytkownika

            foreach (KeyValuePair<string, string> p in PlikiGry())
            {
                JObj s = wz.O(p.Key); if (s == null) continue; if (p.Value == null || !File.Exists(p.Value)) { w.Wpisy.Add("UWAGA: brak pliku (" + p.Key + ") - gra odtworzy go przy starcie"); continue; }
                string txt = File.ReadAllText(p.Value), nowy = txt; foreach (string[] z in s.Klucze.Select(k => new[] { k, s.T(k), null }).Concat(p.Key == "ustawienia" ? audio : new List<string[]>()))
                {
                    Regex r = Wzor(z[0]); Match m = r.Match(nowy); if (!m.Success) { w.Wpisy.Add("UWAGA: brak klucza " + z[0] + " (" + p.Key + ") - mogl zmienic nazwe po latce"); continue; } string jest = m.Groups[2].Value.Trim(), a; if (Ten(jest, z[1])) continue;
                    if (!popraw) { if (p.Key == "ustawienia" && ap.TryGetValue(z[0], out a) && a == jest) continue; w.Wpisy.Add("Roznica (" + p.Key + "): " + z[0] + "  " + jest + " (wzorzec: " + z[1] + ")"); continue; }
                    nowy = r.Replace(nowy, x => x.Groups[1].Value + z[1] + x.Groups[3].Value, 1); w.Wpisy.Add(z[2] != null ? "Korekta (dzwiek): " + z[0] + "  " + z[2] + "  (bylo: " + jest + ")" : "Korekta (" + p.Key + "): " + z[0] + "  " + jest + " -> " + z[1]);
                }
                if (nowy != txt) { File.Copy(p.Value, p.Value + ".przed_kontrola", true); File.WriteAllText(p.Value, nowy, U8); }
            }
            if (w.Wpisy.Count == 0) w.Wpisy.Add("OK: wszystkie ustawienia zgodne z wzorcem"); return w;
        }

        /// <summary>Obecne ustawienia gry i sterownika stają się wzorcem; poprzedni trafia do kopii zapasowych.</summary>
        public static bool JakW20;   // tylko porównania: zapis wzorca gubi części bez pliku, jak w 2.0
        public WynikKontroli Zapisz()
        {
            WynikKontroli w = new WynikKontroli(); if (graDziala()) { w.Pominieto = true; w.Wpisy.Add("POMINIETO: gra jest uruchomiona"); return w; } JObj st = null; try { if (File.Exists(Plik)) st = Json.Obiekt(File.ReadAllText(Plik)); } catch (FormatException) { } JObj wz = new JObj();
            foreach (KeyValuePair<string, string> p in PlikiGry()) { if (p.Value == null || !File.Exists(p.Value)) { if (!JakW20 && p.Key != "ustawienia" && st != null && st.O(p.Key) != null) wz[p.Key] = st[p.Key]; continue; }   /* brak pliku profilu nie kasuje tej części wzorca (2.0 ją gubi) */ string t = File.ReadAllText(p.Value); JObj s = new JObj(); foreach (string k in p.Key == "ustawienia" ? KluczeGry.Ustawienia : p.Key == "profil" ? KluczeGry.Profil : KluczeGry.ProfilWZ) { Match m = Wzor(k).Match(t); if (m.Success) s[k] = m.Groups[2].Value.Trim(); } wz[p.Key] = s; }
            if (wz.O("ustawienia") == null) { w.Wpisy.Add("BRAK PLIKU GRY - wzorzec bez zmian"); return w; }
            if (st != null && st.O("audio") != null) wz["audio"] = st["audio"]; JObj nv = NvidiaTeraz() ?? (st != null ? st.O("nvidia") : null); if (nv != null) wz["nvidia"] = nv;
            if (st != null) foreach (string p in wz.Klucze) { if (p == "audio") continue; JObj n = wz.O(p), b = st.O(p); foreach (string k in n.Klucze) if (b == null || !b.Ma(k)) w.Wpisy.Add("Nowy klucz (" + p + "): " + k + " = " + n.T(k)); else if (!Ten(b.T(k), n.T(k))) w.Wpisy.Add("Zmiana (" + p + "): " + k + "  " + b.T(k) + " -> " + n.T(k)); }
            if (File.Exists(Plik)) { string kd = Path.Combine(katalog, "_kopie_zapasowe"); Directory.CreateDirectory(kd); File.Copy(Plik, Path.Combine(kd, "COD_wzorzec.json.backup_" + DateTime.Now.ToString("yyyyMMdd_HHmmss", Liczby.IC) + "_zapis"), true); } Pliki.ZapiszBezpiecznie(Plik, Json.Zapisz(wz), false); return w;
        }

        // ---------- zmiany grafiki, które przebudują shadery ----------
        static readonly Regex BezShaderow = new Regex("^(MaxFpsInGame|CapFps|VSync|NvidiaReflex|DLSSFrameGeneration|DLSSSharpness|DisplayMode|PreferredDisplayMode|DynamicSceneResolution|Fov|ADSFovScaling|ShowBrass|BloodLimit|CorpseLimit|MarksEntsPlayerOnly|MotionBlur|WeaponMotionBlur|EnableVelocityBasedBlur|DofEnable|HDR|RendererWorkerCount|VideoMemoryScale)", RegexOptions.IgnoreCase);
        /// <summary>Ustawienia obrazu z wzorca; warianty testu Autopilota liczone jako stara wartość.</summary>
        public SortedDictionary<string, string> Grafika()
        {
            SortedDictionary<string, string> o = new SortedDictionary<string, string>(StringComparer.CurrentCultureIgnoreCase); if (!File.Exists(Plik)) return o; JObj u; try { u = Json.Obiekt(File.ReadAllText(Plik)).O("ustawienia"); } catch (FormatException) { return o; } if (u == null) return o;
            foreach (string k in u.Klucze) if (!Regex.IsMatch(k, "volume|audio|sonic", RegexOptions.IgnoreCase)) o[k] = u.T(k); StanAutopilota a = StanAutopilota.Wczytaj(Path.Combine(katalog, "autopilot.json")); if (a.Test != null) foreach (ZmianaUstawienia z in a.Test.Zmiany) if (o.ContainsKey(z.K)) o[z.K] = z.A; return o;
        }
        public static string Skrot(SortedDictionary<string, string> g) { if (g.Count == 0) return null; using (System.Security.Cryptography.MD5 m = System.Security.Cryptography.MD5.Create()) return string.Concat(m.ComputeHash(Encoding.UTF8.GetBytes(string.Join("\n", g.Select(x => x.Key + "=" + x.Value)))).Take(4).Select(b => b.ToString("x2"))); }
        /// <summary>Opis zmian grafiki od ostatniej sesji, które mogą przebudować shadery ("" = brak).</summary>
        public string ZmianyShaderowe()
        {
            string p = Path.Combine(katalog, "Graj_COD.grafika.json"); if (!File.Exists(p)) return ""; JObj s; try { s = Json.Obiekt(File.ReadAllText(p)); } catch (FormatException) { return ""; } List<string> z = new List<string>();
            foreach (KeyValuePair<string, string> x in Grafika()) { if (BezShaderow.IsMatch(x.Key)) continue; string a = s.T(x.Key); if (!Ten(a, x.Value)) z.Add(KluczeGry.Nazwa(x.Key) + ": " + (a.Length > 0 ? KluczeGry.Wartosc(a) : "—") + " → " + KluczeGry.Wartosc(x.Value)); } return z.Count > 3 ? string.Join(", ", z.Take(3)) + " i " + (z.Count - 3) + " innych" : string.Join(", ", z);
        }
        /// <summary>Uwaga o shaderach po zmianie grafiki od ostatniej sesji (null = brak).</summary>
        public string UwagaGrafiki()
        {
            string h = Skrot(Grafika()); Wiersz o = Csv.Czytaj(Path.Combine(katalog, "historia_wersji.csv")).LastOrDefault(r => Ten(r["skladnik"], "grafika")); if (h == null || o == null || o.T("wersja") == h) return null; string z = ZmianyShaderowe(); return z.Length == 0 ? null : "zmienione ustawienia grafiki od ostatniej sesji (" + z + ") – gra może doczytywać shadery w pierwszych minutach: przed pierwszym meczem poczekaj ok. 2 min w menu";
        }
    }
}
