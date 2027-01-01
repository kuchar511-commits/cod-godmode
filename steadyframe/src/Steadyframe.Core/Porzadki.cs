// Porządek w plikach programu: stare kopie zapasowe do archiwum, pomiary łącza starsze niż 60 dni do Kosza.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public static class Porzadki
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Op { public IntPtr Okno; public uint Co; public string Od, Do; public ushort Flagi; public bool Przerwane; public IntPtr Mapa; public string Tytul; } [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SHFileOperation(ref Op o);
        /// <summary>Do Kosza, bez pytań i okien.</summary>
        public static bool DoKosza(string plik) { Op o = new Op { Co = 3, Od = plik + "\0\0", Flagi = 0x40 | 0x10 | 0x4 | 0x400 }; return SHFileOperation(ref o) == 0 && !o.Przerwane; }

        /// <summary>Na każdy plik zostaje tyle najnowszych kopii; starsze trafiają do archiwum_kopii.zip i znikają dopiero po sprawdzeniu zapisu.</summary>
        public static int Kopie(string katalog, int zostaw)
        {
            string kd = Path.Combine(katalog, "_kopie_zapasowe"); if (!Directory.Exists(kd)) return 0; Regex w = new Regex(@"^(.+?)\.backup_");
            List<FileInfo> st = new DirectoryInfo(kd).GetFiles().Where(f => w.IsMatch(f.Name) && !f.Extension.Equals(".zip", StringComparison.OrdinalIgnoreCase)).GroupBy(f => w.Match(f.Name).Groups[1].Value, StringComparer.OrdinalIgnoreCase).SelectMany(g => g.OrderByDescending(f => f.LastWriteTime).Skip(zostaw)).ToList(); if (st.Count == 0) return 0;
            string zip = Path.Combine(kd, "archiwum_kopii.zip"); Dictionary<FileInfo, string> n = new Dictionary<FileInfo, string>();
            using (FileStream fs = new FileStream(zip, FileMode.OpenOrCreate, FileAccess.ReadWrite)) using (ZipArchive z = new ZipArchive(fs, ZipArchiveMode.Update)) foreach (FileInfo f in st) { string e = f.Name; if (z.GetEntry(e) != null) e += "_" + f.LastWriteTime.ToString("yyyyMMddHHmmss", Liczby.IC); if (z.GetEntry(e) != null) continue; using (Stream o = z.CreateEntry(e, CompressionLevel.Optimal).Open()) using (FileStream i = f.OpenRead()) i.CopyTo(o); n[f] = e; }
            int ile = 0; Dictionary<string, long> jest; using (FileStream fs = File.OpenRead(zip)) using (ZipArchive z = new ZipArchive(fs, ZipArchiveMode.Read)) jest = z.Entries.GroupBy(e => e.Name).ToDictionary(g => g.Key, g => g.Last().Length); foreach (KeyValuePair<FileInfo, string> x in n) { long d; if (jest.TryGetValue(x.Value, out d) && d == x.Key.Length) { x.Key.Delete(); ile++; } } return ile;
        }
        /// <summary>Podsumowania starych sesji zostają w historii; do Kosza idą tylko surowe pomiary.</summary>
        public static int Pomiary(string katalog, int dni, DateTime teraz)
        {
            string k = Path.Combine(katalog, "logi_lacza"); if (!Directory.Exists(k)) return 0; return new DirectoryInfo(k).GetFiles("*.csv").Where(f => Regex.IsMatch(f.Name, "^(lacze|starlink|tryby|chwile)_", RegexOptions.IgnoreCase) && f.LastWriteTime < teraz.AddDays(-dni)).ToList().Count(f => DoKosza(f.FullName));
        }
    }
}
