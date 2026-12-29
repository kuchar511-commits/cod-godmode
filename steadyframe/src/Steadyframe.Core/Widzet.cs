// Widżet na pulpicie (Rainmeter): dane dla skórki, odbiór kliknięć i nowe pliki skórki. Samego Rainmetera program nie uruchamia – skórkę wczyta przy odświeżeniu.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Widzet
    {
        readonly string skorki, folder, dane, ini; readonly Action<string> log; string ostatni;
        static readonly HashSet<string> Akcje = new HashSet<string> { "panel", "graj", "raport", "autopilot", "ustawienia" };
        public bool Jest { get; private set; } public bool Mozna { get { return skorki != null; } }

        /// <summary>skorki: folder skórek Rainmetera albo null. Skórka zainstalowana jako „COD Godmode” zostaje w swoim miejscu na pulpicie.</summary>
        public Widzet(string skorkiRainmetera, string lokalne, Action<string> dziennik)
        {
            skorki = skorkiRainmetera; log = dziennik; dane = Path.Combine(lokalne, "widzet.txt"); if (skorki == null) return; string s = Path.Combine(skorki, "COD Godmode"); folder = File.Exists(Path.Combine(s, @"Status\Status.ini")) ? s : Path.Combine(skorki, "Steadyframe"); ini = Path.Combine(folder, @"Status\Status.ini"); Jest = File.Exists(ini);
        }
        public static string FolderSkorek()
        {
            string p = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), @"Rainmeter\Rainmeter.ini"); if (File.Exists(p)) foreach (string l in Csv.Linie(p)) if (l.StartsWith("SkinPath=", StringComparison.OrdinalIgnoreCase)) { string k = l.Substring(9).Trim().TrimEnd('\\'); if (k.Length > 0 && Directory.Exists(k)) return k; } p = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), @"Rainmeter\Skins"); return Directory.Exists(p) ? p : null;
        }
        static int Wersja(string t) { Match m = Regex.Match(t, @"(?m)^WersjaSkorki=(\d+)"); return m.Success ? int.Parse(m.Groups[1].Value) : 1; }
        static string Wbudowana() { using (Stream s = typeof(Widzet).Assembly.GetManifestResourceStream("widzet.ini")) using (StreamReader r = new StreamReader(s)) return Regex.Replace(r.ReadToEnd(), "\r?\n", "\r\n"); }
        /// <summary>Starsza skórka dostaje nowe pliki; rozmiar i wyrównanie zostają.</summary>
        public bool Aktualizuj() { if (!Jest || Wersja(File.ReadAllText(ini)) >= Wersja(Wbudowana())) return false; Zapisz(); log("Widżet: nowa skórka – Rainmeter wczyta ją przy odświeżeniu"); return true; }
        public void Zapisz()
        {
            string res = Path.Combine(folder, "@Resources"), t = Wbudowana(); Encoding u = new UnicodeEncoding(false, true); Directory.CreateDirectory(Path.GetDirectoryName(ini)); Directory.CreateDirectory(res);   // Rainmeter: pliki ini w UTF-16
            if (File.Exists(ini)) { string st = File.ReadAllText(ini); if (Wersja(st) >= 2) foreach (string z in new[] { "Skala", "WyrTryb" }) { Match m = Regex.Match(st, "(?m)^" + z + @"=[ \t]*(-?\d+(\.\d+)?)[ \t]*\r?$"); if (m.Success) t = Regex.Replace(t, "(?m)^" + z + @"=[^\r\n]*", z + "=" + m.Groups[1].Value); } }
            File.WriteAllText(ini, t, u); using (Stream s = typeof(Widzet).Assembly.GetManifestResourceStream("widzet_nazwa.png")) using (FileStream f = File.Create(Path.Combine(res, "nazwa.png"))) s.CopyTo(f); File.WriteAllText(Path.Combine(res, "Sciezka.inc"), "[Variables]\r\nPlik=" + dane + "\r\n", u); string ty = Czcionka("Anurati", res), tx = Czcionka("Quicksand", res); File.WriteAllText(Path.Combine(res, "Styl.inc"), "[Variables]\r\nCzcionkaTytul=" + (ty ?? "Segoe UI Variable Display") + "\r\nCzcionka=" + (tx ?? "Segoe UI Variable Text") + "\r\nOdstepTytul=" + (ty != null ? "10" : "4") + "\r\n", u); Jest = true;
        }
        /// <summary>Czcionka z innej skórki użytkownika, żeby widżet pasował do reszty pulpitu.</summary>
        string Czcionka(string nazwa, string res)
        {
            foreach (string k in Directory.GetDirectories(skorki)) { string f = Path.Combine(k, @"@Resources\Fonts"); if (!Directory.Exists(f)) continue; string p = Directory.GetFiles(f, nazwa + "*").FirstOrDefault(x => Regex.IsMatch(x, @"\.(otf|ttf)$", RegexOptions.IgnoreCase)); if (p == null) continue; string c = Path.Combine(res, "Fonts", Path.GetFileName(p)); if (!File.Exists(c)) { Directory.CreateDirectory(Path.GetDirectoryName(c)); File.Copy(p, c); } return nazwa; } return null;
        }

        /// <summary>15 wierszy w stałej kolejności (tak czyta je skórka). sesjaOd: „21:05” w trakcie trybu gry, inaczej null.</summary>
        public static string Tekst(Gotowosc g, OcenaGotowosci o, Historia h, string sesjaOd, Jezyk j)
        {
            Func<string, string> tr = j.Tr; string st = sesjaOd != null ? "sesja" : g == null ? "start" : o.Stan == "brak" ? "brak" : o.Stan == "uwaga" ? "uwaga" : "ok", nag = tr(st == "sesja" ? "Tryb gry" : st == "start" ? "Sprawdzam gotowość…" : st == "brak" ? "Brak internetu" : st == "uwaga" ? o.PowodTekst : "Gotowy do gry"), pod = st == "sesja" ? tr("od") + " " + sesjaOd : g != null && g.MaSiec && g.Ping.HasValue ? "ping " + (int)Math.Round(g.Ping.Value) + " ms" : "";
            string v1 = "", v2 = "", v3 = "", v4 = "", sto = "", et = h.Etykieta(null); if (g != null && g.MaOstatnia)
            {
                Wiersz s = h.Sesje.LastOrDefault(x => x.T("data") == g.OstData && x.T("start") == g.OstStart); if (g.OstCel.Length > 0) et = g.OstCel; Func<double?, string> c = v => v.HasValue ? ((int)Math.Round(v.Value)).ToString(Liczby.IC) : ""; if (g.OstLim.HasValue) v1 = c(g.OstLim) + "%"; if (g.OstOpozn.HasValue) v2 = Liczby.Ms(g.OstOpozn); if (s != null) v3 = c(s.L("fps_prawdz")); if (g.OstWalka.HasValue) v4 = Liczby.Ms(g.OstWalka);
                DateTime? d = Czas.Minuta(g.OstData + " " + g.OstStart); int mm = s != null ? (int)(s.L("minuty") ?? 0) : 0; sto = tr("Ostatnia sesja") + (d.HasValue ? " · " + d.Value.ToString("dd.MM HH:mm", Liczby.IC) : "") + (mm >= 60 ? " · " + mm / 60 + " h " + mm % 60 + " min" : mm > 0 ? " · " + mm + " min" : "");
                if (s != null && s.T("plik_lacza").Length > 0) { Rekordy r = h.RekordySesji(s.T("plik_lacza")); if (r != null && r.SeriaM >= 2) sto += " · " + tr("seria") + " " + r.SeriaM + " " + tr("bez przycięć") + (r.SeriaM >= 3 && r.SeriaM >= r.SeriaMMax ? " ★" : ""); }
            }
            string wy = string.Join(" · ", new[] { v1.Length > 0 ? tr(et) + " " + v1 : "", v2.Length > 0 ? v2 + " ms" : "", v3.Length > 0 ? v3 + " " + tr("kl/s") : "", v4.Length > 0 ? tr("w walce") + " " + v4 + "/h" : "" }.Where(x => x.Length > 0));
            return Wiersze("stan", st, "naglowek", nag, "podpis", pod, "v1", v1, "l1", tr(et), "v2", v2, "l2", tr("opóźnienie ms"), "v3", v3, "l3", tr("prawdziwe kl/s"), "stopka", sto, "graj", tr("Graj"), "status", nag + (pod.Length > 0 ? " · " + pod : ""), "wyniki", wy, "lgot", tr("Gotowość"), "lrap", tr("Raport"), "v4", v4, "l4", tr("przycięcia w walce na godz."));
        }
        static string Wiersze(params string[] p) { StringBuilder b = new StringBuilder(); for (int i = 0; i < p.Length; i += 2) b.Append(p[i]).Append('=').Append(Regex.Replace(p[i + 1] ?? "", "[\r\n]", " ")).Append('\n'); return b.ToString(); }
        public static string Wylaczony(Jezyk j) { string n = j.Tr("Steadyframe nie działa"); return Wiersze("stan", "off", "naglowek", n, "podpis", "", "v1", "", "l1", "", "v2", "", "l2", "", "v3", "", "l3", "", "stopka", "", "graj", j.Tr("Graj"), "status", n, "wyniki", "", "lgot", j.Tr("Gotowość"), "lrap", j.Tr("Raport"), "v4", "", "l4", ""); }
        /// <summary>Zapis tylko przy zmianie.</summary>
        public void Dane(string t) { if (!Jest || t == ostatni) return; try { Directory.CreateDirectory(Path.GetDirectoryName(dane)); File.WriteAllText(dane, t, new UTF8Encoding(false)); ostatni = t; } catch (IOException) { } }

        /// <summary>Kliknięcie w widżecie: Rainmeter zapisuje akcję w pliku. Null = nic nowego.</summary>
        public string Klik()
        {
            if (!Jest) return null; string p = Path.Combine(folder, @"@Resources\akcja.ini"); if (!File.Exists(p)) return null; string t; DateTime w; try { w = File.GetLastWriteTime(p); t = File.ReadAllText(p); } catch (IOException) { return null; } catch (UnauthorizedAccessException) { return null; }
            Match m = Regex.Match(t, @"(?m)^[ \t]*Nazwa[ \t]*=[ \t]*(\w+)"); if (!m.Success) return null; try { File.Delete(p); } catch (UnauthorizedAccessException) { try { File.WriteAllText(p, "[Akcja]\r\nNazwa=\r\n"); } catch (UnauthorizedAccessException) { return null; } } catch (IOException) { return null; }   // plik Rainmetera uruchomionego jako administrator bywa nieusuwalny – wtedy tylko czyszczony
            return (DateTime.Now - w).TotalSeconds > 30 || !Akcje.Contains(m.Groups[1].Value) ? null : m.Groups[1].Value;
        }
    }
}
