// Tryby uruchamiane przez instalator: zamknięcie działającego programu, przejście z COD Godmode 2.0, porządek przy odinstalowaniu.
using System;
using System.IO;
using System.Threading;
using Microsoft.Win32;
using Steadyframe.Core;

namespace Steadyframe
{
    public static class Instalacja
    {
        static bool Dziala() { Mutex m; if (!Mutex.TryOpenExisting(Kanal.Blokada, out m)) return false; m.Dispose(); return true; }
        /// <summary>0 = program nie działa, 1 = nie zamknął się, 2 = trwa gra – instalator ma poczekać.</summary>
        public static int Zamknij(Sciezki s)
        {
            if (new SystemGry().Dziala(SystemGry.Gra)) return 2; if (!Dziala()) return 0; Kanal.Wyslij("zamknij"); for (int i = 0; i < 300; i++) { if (!Dziala()) { Thread.Sleep(500); return 0; } Thread.Sleep(200); } return 1;
        }
        /// <summary>Dane zostają w swoim folderze. Kolejność: kopia, sesje z drugiego folderu, skrypty 2.0 do kopii, skróty i wpisy. Po przerwaniu można powtórzyć: każdy krok robi tylko to, co zostało.</summary>
        public static int Przenies(Sciezki s, string dolacz, bool z20)
        {
            Directory.CreateDirectory(s.Katalog); Dziennik log = new Dziennik(Path.Combine(s.Lokalne, "Steadyframe.log")); try
            {
                Przeniesienie p = new Przeniesienie { Dane = s.Katalog, Log = log.Pisz }; bool st = z20 || p.Jest20, dol = dolacz.Length > 0 && Directory.Exists(dolacz) && !string.Equals(Path.GetFullPath(dolacz).TrimEnd('\\'), Path.GetFullPath(s.Katalog).TrimEnd('\\'), StringComparison.OrdinalIgnoreCase); if (st || dol) p.Kopia();
                if (dol) { p.Dolacz(dolacz); string wl = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "dane"); if (string.Equals(Path.GetFullPath(dolacz), Path.GetFullPath(wl), StringComparison.OrdinalIgnoreCase) && p.Dolacz(dolacz) == 0) { Porzadki.DoKosza(wl); string rp = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "07_Call_of_Duty_MW4"); if (Directory.Exists(rp)) Porzadki.DoKosza(rp); log.Pisz("Dołączenie: podwójny folder danych z folderu programu → Kosz"); } } if (!st) return 0;
                int zle = 0; Action<string, Action> K = (n, a) => { try { a(); } catch (Exception e) { zle++; log.Blad("przeniesienie: " + n, e); } };
                K("skrypty 2.0", () => p.Odloz()); K("skróty 2.0", () => p.Skroty20(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), Environment.GetFolderPath(Environment.SpecialFolder.Programs), Environment.GetFolderPath(Environment.SpecialFolder.Startup))); K("wpisy 2.0", p.Wpisy20); K("pliki pomocnicze 2.0", () => Przeniesienie.Lokalne20(s.Lokalne)); log.Pisz("Przeniesienie: " + (zle == 0 ? "gotowe" : "nieudanych kroków " + zle) + " – dane w " + s.Katalog); return zle == 0 ? 0 : 1;
            }
            catch (Exception e) { log.Blad("przeniesienie", e); return 1; }
        }
        /// <summary>Start z Windows, pomocnik systemowy (sam cofa swoje zmiany) i wpis powiadomień. Danych nie rusza.</summary>
        public static int Odinstaluj(Sciezki s)
        {
            if (Kanal.Dopisek.Length > 0) return 0;   // egzemplarz próbny nie rusza wspólnych wpisów
            Dziennik log = new Dziennik(Path.Combine(s.Lokalne, "Steadyframe.log")); try { if (HarmonogramZadan.Jest(StartZWindows.Nazwa)) HarmonogramZadan.Usun(StartZWindows.Nazwa); } catch (Exception e) { log.Blad("odinstalowanie: zadanie startu", e); } try { Pomocnik p = Start.Pomocnik(s, log); if (p.Stan() != null) p.Popros("usun", null); } catch (Exception e) { log.Blad("odinstalowanie: pomocnik", e); }
            Registry.CurrentUser.DeleteSubKeyTree(@"Software\Classes\AppUserModelId\" + Toast.Id, false); string a = Path.Combine(s.Lokalne, "akcje"); try { if (Directory.Exists(a)) Directory.Delete(a, true); } catch (IOException) { } return 0;
        }
    }
}
