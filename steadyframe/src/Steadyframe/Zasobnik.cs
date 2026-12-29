// Ikona przy zegarze: stan kropką, klik = panel, dwuklik = główne okno, prawy przycisk = menu, najechanie = podgląd parametrów.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using Microsoft.Win32;
using Steadyframe.Core;
using Steadyframe.Okna;

namespace Steadyframe
{
    sealed class KoloryMenu : ProfessionalColorTable
    {
        static readonly Color T = Color.FromArgb(32, 32, 32), W = Color.FromArgb(55, 55, 55), R = Color.FromArgb(70, 70, 70);
        public override Color ToolStripDropDownBackground { get { return T; } } public override Color ImageMarginGradientBegin { get { return T; } } public override Color ImageMarginGradientMiddle { get { return T; } } public override Color ImageMarginGradientEnd { get { return T; } } public override Color MenuBorder { get { return R; } } public override Color MenuItemBorder { get { return W; } } public override Color MenuItemSelected { get { return W; } } public override Color MenuItemSelectedGradientBegin { get { return W; } } public override Color MenuItemSelectedGradientEnd { get { return W; } } public override Color SeparatorDark { get { return R; } } public override Color SeparatorLight { get { return R; } }
    }

    /// <summary>Skąd ikona bierze dane i komu oddaje akcje.</summary>
    public interface IProgram { OcenaGotowosci Ocena(); ModelPodgladu Podglad(); void Akcja(string a); string Napraw(WierszPanelu u); void Zamknij(WierszPanelu u); void Sprawdz(); Jezyk Jezyk { get; } Wyglad Wyglad { get; } bool PodgladWlaczony { get; } bool TrwaSesja { get; } bool MozeWidzet { get; } ModelPanelu PanelGry(); string StanGry { get; } string DymekGry { get; } }   // PanelGry i StanGry: null poza sesją

    public sealed class Zasobnik : IDisposable
    {
        [StructLayout(LayoutKind.Sequential)] struct Nii { public int cb; public IntPtr hWnd; public uint uID; public Guid guid; } [StructLayout(LayoutKind.Sequential)] struct Pr { public int L, T, R, B; } [DllImport("shell32.dll")] static extern int Shell_NotifyIconGetRect(ref Nii id, out Pr r);
        readonly NotifyIcon ikona = new NotifyIcon(); readonly IProgram p; readonly Dictionary<string, Icon> ikony = new Dictionary<string, Icon>(); readonly Timer klik = new Timer { Interval = 220 }; readonly Marka marka = new Marka(); DateTime dwuklik = DateTime.MinValue, bezPodgladu = DateTime.MinValue; bool? jasny;
        static readonly string[][] Pozycje = { new[] { "Graj", "graj" }, new[] { "Zakończ tryb gry", "koniec-gry" }, new[] { "Otwórz Steadyframe", "okno" }, new[] { "Gotowość do gry", "panel" }, new[] { "Autopilot", "autopilot" }, null, new[] { "Raport sesji", "raport" }, new[] { "Karta ostatniej sesji (do schowka)", "karta" }, new[] { "Dziennik trybu gry", "dziennik" }, new[] { "Ustawienia…", "ustawienia" }, new[] { "Sprawdź aktualizacje", "aktualizacje" }, new[] { "Zgłoś problem…", "zglos" }, new[] { "Widżet na pulpit (Rainmeter)", "widzet" }, null, new[] { "Zamknij (do następnego startu Windows)", "zamknij" } };

        public Zasobnik(IProgram program)
        {
            p = program; ContextMenuStrip m = new ContextMenuStrip { Renderer = new ToolStripProfessionalRenderer(new KoloryMenu()), ShowImageMargin = false, BackColor = Color.FromArgb(32, 32, 32), ForeColor = Color.FromArgb(240, 240, 240) }; Font f = new Font("Segoe UI", 10), fb = new Font("Segoe UI Semibold", 10);
            foreach (string[] z in Pozycje) { if (z == null) { m.Items.Add(new ToolStripSeparator()); continue; } string a = z[1]; ToolStripItem i = m.Items.Add(z[0]); i.AccessibleName = z[0]; i.Font = a == "graj" || a == "koniec-gry" ? fb : f; i.ForeColor = m.ForeColor; i.Padding = new Padding(4, 3, 4, 3); i.Click += delegate { Akcja(a); }; }
            m.Opening += delegate { bezPodgladu = DateTime.MaxValue; PodgladOkno.Schowaj(); foreach (ToolStripItem i in m.Items) if (!string.IsNullOrEmpty(i.AccessibleName)) { i.Text = p.Jezyk.Tr(i.AccessibleName); if (i.AccessibleName == "Graj") i.Visible = !p.TrwaSesja; else if (i.AccessibleName == "Zakończ tryb gry") i.Visible = p.TrwaSesja; else if (i.AccessibleName == "Widżet na pulpit (Rainmeter)") i.Visible = p.MozeWidzet; } }; m.Closed += delegate { bezPodgladu = DateTime.UtcNow.AddSeconds(1.5); }; ikona.ContextMenuStrip = m;
            // Pojedyncze kliknięcie czeka 0,22 s, żeby przy dwukliku panel się nie pokazał
            klik.Tick += delegate { klik.Stop(); Akcja("panel"); };
            ikona.MouseClick += delegate(object s, MouseEventArgs e) { if (e.Button != MouseButtons.Left) return; PodgladOkno.Schowaj(); if ((DateTime.UtcNow - dwuklik).TotalMilliseconds < 700) return; if (!PanelOkno.ZamknijOtwarty()) { klik.Stop(); klik.Start(); } };
            ikona.MouseDoubleClick += delegate(object s, MouseEventArgs e) { if (e.Button != MouseButtons.Left) return; klik.Stop(); dwuklik = DateTime.UtcNow; PodgladOkno.Schowaj(); PanelOkno.ZamknijOtwarty(); Akcja("okno"); };
            ikona.MouseDown += delegate(object s, MouseEventArgs e) { if (e.Button == MouseButtons.Right) { bezPodgladu = DateTime.UtcNow.AddSeconds(3); PodgladOkno.Schowaj(); } };
            ikona.MouseMove += delegate { if (p.PodgladWlaczony && DateTime.UtcNow > bezPodgladu) PodgladOkno.Pokaz(p.Podglad, Prostokat, marka, p.Jezyk, p.Wyglad, Ruch()); };
            ikona.BalloonTipClicked += delegate { DymekKlik(); }; Odswiez(); ikona.Visible = true;
        }
        bool Ruch() { return p.Wyglad.Ruch && p.Wyglad.Chroma > 0 && !SystemWin.GraDziala(); }   // bez animacji w trakcie gry
        void Akcja(string a) { if (a == "panel") PokazPanel(); else p.Akcja(a); }

        /// <summary>Kropka stanu i dymek. Przy włączonym podglądzie dymek jest pusty – nie zasłania okienka.</summary>
        public void Odswiez()
        {
            bool j = JasnyPasek(); if (jasny != j) { jasny = j; foreach (Icon i in ikony.Values) i.Dispose(); ikony.Clear(); } OcenaGotowosci o = p.Ocena(); string st = p.StanGry ?? o.StanPanelu; Icon ik;
            if (!ikony.TryGetValue(st, out ik)) { using (System.IO.MemoryStream m = new System.IO.MemoryStream(Znak.Ico(Styl.Ikona(st), j, false))) ikony[st] = ik = new Icon(m, SystemInformation.SmallIconSize); } ikona.Icon = ik; ikona.Text = p.PodgladWlaczony ? "" : p.Jezyk.Tr(p.DymekGry ?? o.Dymek("Steadyframe"));
        }
        static bool JasnyPasek() { using (RegistryKey k = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize")) return k != null && k.GetValue("SystemUsesLightTheme") is int && (int)k.GetValue("SystemUsesLightTheme") == 1; }
        /// <summary>Tylko testy: okno, do którego Windows wysyła kliknięcia ikony.</summary>
        public IntPtr OknoIkony { get { return ((NativeWindow)typeof(NotifyIcon).GetField("window", BindingFlags.NonPublic | BindingFlags.Instance).GetValue(ikona)).Handle; } }
        public Action DymekKlik = delegate { }; public void Dymek(string t, string x, string stan) { ikona.ShowBalloonTip(8000, t.Length > 60 ? t.Substring(0, 59) + "…" : t, x.Length == 0 ? " " : x.Length > 250 ? x.Substring(0, 249) + "…" : x, stan == "crit" ? ToolTipIcon.Error : stan == "warn" ? ToolTipIcon.Warning : ToolTipIcon.Info); }
        public bool Widoczna { get { return ikona.Visible; } set { if (ikona.Visible != value) ikona.Visible = value; } }

        PanelOkno PanelSesji(ModelPanelu m)
        {
            PanelOkno o = new PanelOkno(m, new[] { new Przycisk { T = "Dziennik sesji", Akcja = "dziennik" }, new Przycisk { T = "Zamknij grę", Akcja = "zamknij-gre", Uwaga = true, Potw = "Na pewno?", Opis = "Jak Alt+F4 – z meczu wyjdziesz od razu, sesja zostanie zapisana" }, new Przycisk { T = "Zakończ", Akcja = "koniec-gry", Uwaga = true, Opis = "Kończy tryb gry i przywraca programy; gra działa dalej" } }, marka, p.Jezyk, p.Wyglad, false, 15, p.PanelGry, Prostokat, p.Akcja) { ZamknijGdy = SystemWin.GraNaWierzchu }; o.Pokaz(); return o;
        }
        /// <summary>Panel z gotową treścią: start sesji, koniec sesji, benchmark, komunikat.</summary>
        public PanelOkno Pokaz(ModelPanelu m, IList<Przycisk> przyciski, double sekundy, Func<bool> zamknijGdy) { PanelOkno o = new PanelOkno(m, przyciski, marka, p.Jezyk, p.Wyglad, Ruch(), sekundy, null, Prostokat, p.Akcja) { ZamknijGdy = zamknijGdy }; o.Pokaz(); return o; }

        public PanelOkno PokazPanel()
        {
            ModelPanelu gm = p.PanelGry(); if (gm != null) return PanelSesji(gm);
            p.Sprawdz(); PanelOkno o = new PanelOkno(p.Ocena().Panel(), new[] { new Przycisk { T = "Graj", Akcja = "graj", Glowny = true }, new Przycisk { T = "Raport", Akcja = "raport" }, new Przycisk { T = "Ustawienia", Akcja = "ustawienia" } }, marka, p.Jezyk, p.Wyglad, Ruch(), 20, delegate { return p.Ocena().Panel(); }, Prostokat, p.Akcja);
            o.Karta.Wykonaj = delegate(WierszPanelu u) { if (u.Akcja == "graj" || u.Akcja == "autopilot" || u.Akcja == "stabilnosc") { o.Zamknij(u.Akcja); return null; } return p.Napraw(u); }; o.Karta.Zamknij = delegate(WierszPanelu u) { p.Zamknij(u); Odswiez(); }; o.Pokaz(); return o;
        }

        System.Windows.Rect? Prostokat()   // położenie ikony na ekranie (piksele)
        {
            BindingFlags b = BindingFlags.NonPublic | BindingFlags.Instance; FieldInfo fi = typeof(NotifyIcon).GetField("id", b), fw = typeof(NotifyIcon).GetField("window", b); if (fi == null || fw == null) return null; NativeWindow w = fw.GetValue(ikona) as NativeWindow; if (w == null) return null;
            Nii n = new Nii { hWnd = w.Handle, uID = (uint)Convert.ToInt32(fi.GetValue(ikona)) }; n.cb = Marshal.SizeOf(typeof(Nii)); Pr r; if (Shell_NotifyIconGetRect(ref n, out r) != 0) return null; return new System.Windows.Rect(r.L, r.T, r.R - r.L, r.B - r.T);
        }
        public void Dispose() { klik.Dispose(); PodgladOkno.Schowaj(); ikona.Visible = false; ikona.Dispose(); foreach (Icon i in ikony.Values) i.Dispose(); }
    }
}
