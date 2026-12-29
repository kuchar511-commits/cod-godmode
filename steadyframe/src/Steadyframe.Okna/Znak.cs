// Znak programu: napis STEADYFRAME i ikona „kadr i linia” rysowane z linii (bez plików i czcionek). Do 28 pikseli – osobny, prostszy rysunek.
using System;
using System.Collections.Generic;
using System.IO;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace Steadyframe.Okna
{
    public enum StanIkony { Spoczynek, Dobrze, Uwaga, Alarm }

    public static class Znak
    {
        public const string Napis1 = "M50,0 H18 A18,18 0 0 0 18,36 H32 A18,18 0 0 1 32,72 H0 M80,0 H136 M108,0 V72 M168,0 H214 M168,36 H214 M168,72 H214 M240,72 L271,0 L302,72 M334,0 H354 A36,36 0 0 1 354,72 H334 M414,0 L443,38 L472,0 M443,38 V72";
        public const string Napis2 = "M548,0 H504 V72 M504,36 H540 M584,72 V0 H612 A18,18 0 0 1 612,36 H584 M610,36 L632,72 M656,72 L687,0 L718,72 M750,72 V0 L784,42 L818,0 V72 M854,0 H900 M854,36 H900 M854,72 H900";
        public const double SzerokoscNapisu = 900, WysokoscNapisu = 72, GruboscNapisu = 11;
        const string Duza = "M8,21 V15 A7,7 0 0 1 15,8 H21 M43,8 H49 A7,7 0 0 1 56,15 V21 M21,56 H15 A7,7 0 0 1 8,49 V43 M8,32 H14 L20,19 L28,45 L34,32 H56";
        const string Mala = "M6,15 V6 H15 M49,6 H58 V15 M15,58 H6 V49 M6,31 H15 L23,17 L32,45 L39,31 H58";
        static readonly string[] Chroma = { "#7FD8FF", "#A5A0FF", "#F0A0DC", "#FFC79A", "#D9F2A0", "#8FE8CF" };
        static Color K(string s) { return (Color)ColorConverter.ConvertFromString(s); }
        static Brush P(string s) { SolidColorBrush b = new SolidColorBrush(K(s)); b.Freeze(); return b; }
        public static string Kolor(StanIkony s) { return s == StanIkony.Dobrze ? "#2EE66B" : s == StanIkony.Uwaga ? "#FFC400" : s == StanIkony.Alarm ? "#FF4D4D" : "#9AA0A6"; }

        /// <summary>Rysunek w polu 64×64. jasnyPasek: ciemne linie na jasny pasek zadań. kafel: ciemne tło z obwódką chroma (ikona programu).</summary>
        public static DrawingGroup Ikona(StanIkony stan, int px, bool jasnyPasek, bool kafel)
        {
            bool mala = px <= 28; double sr = kafel ? 0.66 : 1; Brush linie;
            if (jasnyPasek) linie = P("#1B1D22"); else if (mala) linie = P("#F0F1F4"); else { linie = new LinearGradientBrush(K("#FFFFFF"), K("#B4B9C3"), new Point(0, 0), new Point(64, 64)) { MappingMode = BrushMappingMode.Absolute }; linie.Freeze(); }
            Geometry obrys = Geometry.Parse(mala ? Mala : Duza).GetWidenedPathGeometry(new Pen(Brushes.White, mala ? 6 : 5) { StartLineCap = PenLineCap.Round, EndLineCap = PenLineCap.Round, LineJoin = PenLineJoin.Round }); Point s = mala ? new Point(51, 51) : new Point(50, 50); double r = mala ? 10.5 : 9;
            Geometry linia = Geometry.Combine(obrys, new EllipseGeometry(s, r + 4, r + 4), GeometryCombineMode.Exclude, null);
            DrawingGroup znak = new DrawingGroup(); using (DrawingContext d = znak.Open()) { d.DrawGeometry(linie, null, linia); d.DrawEllipse(P(Kolor(stan)), null, s, r, r); }
            DrawingGroup w = new DrawingGroup(); using (DrawingContext d = w.Open())
            {
                d.DrawRectangle(Brushes.Transparent, null, new Rect(0, 0, 64, 64));
                if (kafel)
                {
                    LinearGradientBrush ch = new LinearGradientBrush { StartPoint = new Point(0, 1), EndPoint = new Point(1, 0) }; for (int i = 0; i < 6; i++) ch.GradientStops.Add(new GradientStop(K(Chroma[i]), i / 5.0));
                    double g = mala ? 2 : 1.2; d.DrawRoundedRectangle(new LinearGradientBrush(K("#1C1D24"), K("#0B0C10"), 60), new Pen(ch, g), new Rect(1 + g / 2, 1 + g / 2, 62 - g, 62 - g), 14, 14); d.PushTransform(new ScaleTransform(sr, sr, 32, 32)); d.DrawDrawing(znak); d.Pop();
                }
                else d.DrawDrawing(znak);
            }
            w.Freeze(); return w;
        }
        public static BitmapSource Obraz(StanIkony stan, int px, bool jasnyPasek, bool kafel)
        {
            DrawingVisual v = new DrawingVisual(); using (DrawingContext d = v.RenderOpen()) { d.PushTransform(new ScaleTransform(px / 64.0, px / 64.0)); d.DrawDrawing(Ikona(stan, px, jasnyPasek, kafel)); d.Pop(); }
            RenderTargetBitmap b = new RenderTargetBitmap(px, px, 96, 96, PixelFormats.Pbgra32); b.Render(v); b.Freeze(); return b;
        }

        /// <summary>Plik .ico: 16–64 px jako bitmapy, 128 i 256 px jako PNG.</summary>
        public static byte[] Ico(StanIkony stan, bool jasnyPasek, bool kafel)
        {
            int[] roz = { 16, 20, 24, 28, 32, 40, 48, 64, 128, 256 }; List<byte[]> dane = new List<byte[]>(); foreach (int px in roz) dane.Add(px >= 128 ? Png(Obraz(stan, px, jasnyPasek, kafel)) : Dib(Obraz(stan, px, jasnyPasek, kafel)));
            using (MemoryStream m = new MemoryStream()) using (BinaryWriter w = new BinaryWriter(m))
            {
                w.Write((short)0); w.Write((short)1); w.Write((short)roz.Length); int poz = 6 + 16 * roz.Length;
                for (int i = 0; i < roz.Length; i++) { byte b = (byte)(roz[i] == 256 ? 0 : roz[i]); w.Write(b); w.Write(b); w.Write((short)0); w.Write((short)1); w.Write((short)32); w.Write(dane[i].Length); w.Write(poz); poz += dane[i].Length; }
                foreach (byte[] d in dane) w.Write(d); w.Flush(); return m.ToArray();
            }
        }
        static byte[] Png(BitmapSource b) { PngBitmapEncoder e = new PngBitmapEncoder(); e.Frames.Add(BitmapFrame.Create(b)); using (MemoryStream m = new MemoryStream()) { e.Save(m); return m.ToArray(); } }
        static byte[] Dib(BitmapSource b)
        {
            int n = b.PixelWidth, maska = (n + 31) / 32 * 4; byte[] p = new byte[n * n * 4]; new FormatConvertedBitmap(b, PixelFormats.Bgra32, null, 0).CopyPixels(p, n * 4, 0);
            using (MemoryStream m = new MemoryStream()) using (BinaryWriter w = new BinaryWriter(m)) { w.Write(40); w.Write(n); w.Write(n * 2); w.Write((short)1); w.Write((short)32); w.Write(0); w.Write(n * n * 4 + maska * n); w.Write(0); w.Write(0); w.Write(0); w.Write(0); for (int y = n - 1; y >= 0; y--) w.Write(p, y * n * 4, n * 4); w.Write(new byte[maska * n]); w.Flush(); return m.ToArray(); }
        }
    }
}
