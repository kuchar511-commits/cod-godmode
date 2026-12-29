// Ustawienia gry (tylko odczyt): limit klatek, generator klatek, wartości i dozwolone opcje.
using System;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class Opcje { public string Jest; public string[] Lista; }

    public sealed class PlikGry
    {
        public readonly string Tekst;
        public PlikGry(string tekst) { Tekst = tekst ?? ""; }
        public static PlikGry Wczytaj(string sciezka) { try { return new PlikGry(File.ReadAllText(sciezka)); } catch { return new PlikGry(null); } }

        bool Jest(string w) { return Regex.IsMatch(Tekst, "(?m)" + w, RegexOptions.IgnoreCase); }
        string Grupa(string w) { Match m = Regex.Match(Tekst, "(?m)" + w, RegexOptions.IgnoreCase); return m.Success ? m.Groups[1].Value : null; }

        public bool GeneratorWl { get { return Jest(@"^DLSSFrameGeneration@0;[^=]*= true"); } }
        /// <summary>1 = bez generatora, 2–4 = mnożnik, 0 = dynamiczny albo nie wiadomo.</summary>
        public int Mnoznik
        {
            get
            {
                if (Tekst.Length == 0) return 2;
                if (!GeneratorWl) return 1;
                if (Jest(@"^DLSSFrameGenerationmultiType@0;[^=]*= Dynamic")) return 0;
                string g = Grupa(@"^DLSSFrameGenerationmulti@0;[^=]*= (\d)"); return g != null ? int.Parse(g) + 1 : 2;
            }
        }
        /// <summary>Limit klatek w grze; 0 = bez limitu. Przy dynamicznym generatorze liczy się jego cel.</summary>
        public int Limit
        {
            get
            {
                try
                {
                    if (GeneratorWl && Jest(@"^DLSSFrameGenerationmultiType@0;[^=]*= Dynamic Manual"))
                    { string g = Grupa(@"^DLSSFrameGenerationDynamicMulti@1;[^=]*= ([\d.]+)"); if (g != null) return (int)Math.Round(double.Parse(g, Liczby.IC)); }
                    if (GeneratorWl && Jest(@"^DLSSFrameGenerationmultiType@0;[^=]*= Dynamic Auto"))
                    { string g = Grupa(@"^RefreshRate@0;[^=]*= (?:Auto:)?([\d.]+)"); if (g != null) return (int)Math.Round(double.Parse(g, Liczby.IC)); }
                    if (Jest(@"^CapFps@0;[^=]*= false")) return 0;
                    string l = Grupa(@"^MaxFpsInGame@0;[^=]*= (\d+)"); return l != null ? int.Parse(l) : 0;
                }
                catch (FormatException) { return 0; }
            }
        }
        public string Wartosc(string klucz)
        {
            Match m = Regex.Match(Tekst, "(?m)^" + Regex.Escape(klucz) + @";[^=\r\n]*=[ \t]*([^\r\n]*?)([ \t]*//[^\r\n]*)?(?=\r?$)"); return m.Success ? m.Groups[1].Value.Trim() : null;
        }
        public Opcje OpcjeKlucza(string klucz)
        {
            Match m = Regex.Match(Tekst, "(?m)^" + Regex.Escape(klucz) + @";[^=\r\n]*=[ \t]*([^\r\n]*?)[ \t]*//[ \t]*one of ([^\r\n]+)"); if (!m.Success) return null;
            return new Opcje { Jest = m.Groups[1].Value.Trim(), Lista = m.Groups[2].Value.Split(',').Select(x => x.Trim()).Where(x => x.Length > 0).ToArray() };
        }
    }
}
