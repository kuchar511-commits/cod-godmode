// Ustawienia programu (tryb_gry_ustawienia.json) – te same klucze i wartości domyślne co w 2.0; nieznane klucze zostają w pliku.
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

namespace Steadyframe.Core
{
    public sealed class Ustawienia
    {
        static JObj Ob(params object[] p) { JObj o = new JObj(); for (int i = 0; i < p.Length; i += 2) o[(string)p[i]] = p[i + 1] is int ? (double)(int)p[i + 1] : p[i + 1]; return o; }
        public static JObj Domyslne()
        {
            return Ob("wentylatoryMax", false, "diagnostyka", true, "podgladIkony", true, "panelTlo", "szklo", "panelKrycie", 70, "raportAuto", false, "panelKoniecSek", 12, "progPing", 100, "progTemp", 87,
                "powiadomienia", Ob("raport", true, "aktualizacja", true, "bench", true, "tydzien", true, "windows", true, "awaria", true, "tryb", true, "program", true), "powWazne", true, "ciszaNocna", false, "ciszaOd", 23, "ciszaDo", 8, "kopieIle", 5,
                "startNatychmiast", false, "panelPrzezr", 75, "chromaSila", 60, "chromaRuch", true, "podgladSekcje", Ob("gpu", true, "cpu", true, "siec", true, "system", true), "jezyk", "auto", "trybGry", "", "platforma", "auto", "aktualizacjeAuto", true, "aktualizacjeSame", false, "kopiaPoSesji", false, "kopiaFolder", "",
                "optLegion", true, "optZasilanie", true, "optTlo", true, "skanDzwiek", true, "optTloE", false, "sysSesja", false, "sysWifi", false, "sysSiec", false, "sysPriorytet", false, "diagDiscord", false, "sysDefender", false);
        }
        public readonly JObj Dane; readonly string sciezka;
        Ustawienia(JObj d, string p) { Dane = d; sciezka = p; }
        public static Ustawienia Wczytaj(string sciezka)
        {
            JObj u = Domyslne(), j = null; try { if (File.Exists(sciezka)) j = Json.Obiekt(File.ReadAllText(sciezka)); } catch (Exception) { }
            if (j != null) foreach (string k in new List<string>(u.Klucze))
            {
                if (j[k] == null) continue; JObj z = u[k] as JObj, n = j[k] as JObj;
                if (z != null) { if (n != null) foreach (string p in new List<string>(z.Klucze)) if (n[p] != null) z[p] = n.B(p); } else u[k] = j[k];
            }
            return new Ustawienia(u, sciezka);
        }
        public void Zapisz()
        {
            JObj o = null; try { if (File.Exists(sciezka)) o = Json.Obiekt(File.ReadAllText(sciezka)); } catch (Exception) { } if (o == null) o = new JObj();
            JObj w = new JObj(); w["opis"] = o["opis"] ?? "Ustawienia programu – zmieniaj w oknie Ustawienia (ikona przy zegarze)."; foreach (string k in Dane.Klucze) w[k] = Dane[k]; foreach (string k in o.Klucze) if (!w.Ma(k)) w[k] = o[k];
            Pliki.ZapiszBezpiecznie(sciezka, Json.Zapisz(w), true);
        }
        public string TrybGry { get { string t = Dane.T("trybGry").ToLowerInvariant(); return t == "dmz" || t == "wz" || t == "mp" ? t : ""; } }
        public bool Wl(string k) { return Dane.B(k); }
        public int Liczba(string k) { return (int)Math.Round(Dane.L(k) ?? 0); }
    }

    public static class Pliki
    {
        /// <summary>Zapis przez plik tymczasowy: przerwany zapis nie niszczy poprzedniej wersji.</summary>
        public static void ZapiszBezpiecznie(string sciezka, string tekst, bool bom) { ZapiszBezpiecznie(sciezka, tekst, new UTF8Encoding(bom)); }
        static void ZapiszBezpiecznie(string sciezka, string tekst, Encoding e)
        {
            string tmp = sciezka + ".tmp"; File.WriteAllText(tmp, tekst, e);
            try { if (File.Exists(sciezka)) File.Replace(tmp, sciezka, null); else File.Move(tmp, sciezka); } catch (IOException) { File.Copy(tmp, sciezka, true); File.Delete(tmp); }
        }
        /// <summary>Dopisuje wiersz CSV; nowe kolumny na końcu zmieniają tylko nagłówek.</summary>
        public static void DopiszCsv(string sciezka, string[] kolumny, IDictionary<string, string> w)
        {
            string h = string.Join(";", kolumny);
            if (!File.Exists(sciezka)) File.WriteAllText(sciezka, h + "\r\n", new UTF8Encoding(true));
            else { string[] l = Csv.Linie(sciezka); if (l.Length > 0 && l[0] != h && h.StartsWith(l[0] + ";", StringComparison.Ordinal)) { l[0] = h; File.WriteAllLines(sciezka, l, new UTF8Encoding(true)); } }
            List<string> p = new List<string>(); foreach (string k in kolumny) { string v; p.Add(w.TryGetValue(k, out v) && v != null ? v.Replace(';', ' ').Replace('\r', ' ').Replace('\n', ' ') : ""); }
            File.AppendAllText(sciezka, string.Join(";", p) + "\r\n", new UTF8Encoding(false));
        }
    }
}
