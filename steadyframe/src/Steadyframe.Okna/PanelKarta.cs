// Treść panelu przy zegarze: nagłówek ze znakiem, stan, kafle, uwagi z naprawą, przyciski. Układ i wymiary z COD Godmode 2.0.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Documents;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Shapes;
using System.Windows.Threading;
using Steadyframe.Core;

namespace Steadyframe.Okna
{
    public sealed class Przycisk { public string T = "", Akcja = "", Opis, Potw; public bool Glowny, Uwaga; }

    /// <summary>Wygląd z ustawień programu.</summary>
    public sealed class Wyglad
    {
        public string Tlo = "szklo"; public int Alfa = 40, Chroma = 60; public bool Ruch = true; public const string KolorSzkla = "#101012";
        public bool Przejrzysty { get { return Tlo == "przejrzysty"; } }
        public static Wyglad Z(Ustawienia u) { return new Wyglad { Tlo = u.Dane.T("panelTlo"), Alfa = (int)Math.Round((100 - Math.Max(0, Math.Min(90, u.Dane.L("panelPrzezr") ?? 75))) * 1.6), Chroma = u.Liczba("chromaSila"), Ruch = u.Wl("chromaRuch") }; }
        public int SzkloAbgr { get { Color c = Styl.Kolor(KolorSzkla); return BitConverter.ToInt32(new[] { c.R, c.G, c.B, (byte)Alfa }, 0); } }
    }

    public static class Styl
    {
        public static readonly FontFamily Naglowek = new FontFamily("Segoe UI Variable Display, Segoe UI"), Tekst = new FontFamily("Segoe UI Variable Text, Segoe UI"); public const string Akcent = "#D9DCE1", AkcentJasny = "#F4F5F7";
        public static Color Kolor(string h) { return (Color)ColorConverter.ConvertFromString(h); }
        public static Brush P(string h, int a) { Color c = Kolor(h); c.A = (byte)a; SolidColorBrush b = new SolidColorBrush(c); b.Freeze(); return b; }
        public static string Stan(string s) { return s == "ok" ? "#6CCB5F" : s == "warn" ? "#FCE100" : s == "crit" ? "#FF99A4" : s == "info" ? "#60CDFF" : "#9D9D9D"; }
        public static StanIkony Ikona(string s) { return s == "warn" ? StanIkony.Uwaga : s == "crit" ? StanIkony.Alarm : s == "ok" ? StanIkony.Dobrze : StanIkony.Spoczynek; }
        /// <summary>Twarde spacje: liczba nie odrywa się od jednostki.</summary>
        public static string Twarde(string t)
        {
            if (string.IsNullOrEmpty(t)) return t ?? ""; const string nb = "\u00A0"; t = Regex.Replace(t, @"(\d) (?=(ms|MS|GHz|GHZ|MHz|°C|W|fps|FPS|h|min|GB|Hz|HZ|s)(\b|$))", "$1" + nb); t = Regex.Replace(t, @"(?i)\b(1%|0,1%) low ", "$1" + nb + "low" + nb);
            t = Regex.Replace(t, @"(?i)(przyc\.|rdzeń|oczek\.|śr\.|maks\.|poprz\.|wahania|utrata|przeszkody|vs|kompilacja|build) ", "$1" + nb); t = Regex.Replace(t, " ([▲▼])", nb + "$1"); return Regex.Replace(t, @"(\d%?) =(?=\s|$)", "$1" + nb + "=");
        }
        public static string BarwyChromy(string s) { return s == "warn" ? "#FFC400,#FFE59A,#E09A00,#FFD24D,#B87A00" : s == "crit" ? "#FF5A52,#FFB3AE,#D8342C,#FF7A73,#A82019" : s == "off" ? "#8E949D,#D9DCE1,#6E737C,#B4B9C1" : "#7FD8FF,#A5A0FF,#F0A0DC,#FFC79A,#D9F2A0,#8FE8CF"; }
        static bool Zawsze(string s) { return s == "warn" || s == "crit"; }   // stan widać także przy wyłączonej chromie
        public static Pierscien Obwodka(string stan, double rog, bool ruch, bool zewnatrz, int sila) { double a = Math.Max(0, Math.Min(100, sila)) / 100.0; if (Zawsze(stan) && a < 0.35) a = 0.35; return new Pierscien { Rog = rog, Ruch = ruch, Zewnatrz = zewnatrz, Barwy = BarwyChromy(stan), Alfa = a }; }
        public static void Chroma(Grid g, string stan, double rog, bool ruch, int sila)
        {
            Pierscien byl = g.Children.OfType<Pierscien>().FirstOrDefault(x => (string)x.Tag == "chroma"); bool pusta = sila <= 0 && !Zawsze(stan);
            if (byl != null && !pusta && byl.Ruch == ruch) { Pierscien w = Obwodka(stan, rog, ruch, false, sila); byl.Barwy = w.Barwy; byl.Alfa = w.Alfa; byl.Odswiez(); return; }
            if (byl != null) g.Children.Remove(byl); if (pusta) return; Pierscien p = Obwodka(stan, rog, ruch, false, sila); p.Tag = "chroma"; if (g.RowDefinitions.Count > 1) Grid.SetRowSpan(p, g.RowDefinitions.Count); if (g.ColumnDefinitions.Count > 1) Grid.SetColumnSpan(p, g.ColumnDefinitions.Count); Panel.SetZIndex(p, 50); g.Children.Add(p);
        }
        public static FrameworkElement ZnakSlowny(Marka m)
        {
            Canvas c = new Canvas { Width = m.SzerokoscZnaku, Height = 72 }; foreach (string[] z in new[] { new[] { m.Znak, "#FFEDEFF2" }, new[] { m.Znak2, "#FFA7ACB6" } }) if (z[0] != null) c.Children.Add(new System.Windows.Shapes.Path { Data = Geometry.Parse(z[0]), Stroke = P(z[1], 255), StrokeThickness = Znak.GruboscNapisu, StrokeStartLineCap = PenLineCap.Round, StrokeEndLineCap = PenLineCap.Round, StrokeLineJoin = PenLineJoin.Round }); return c;
        }
        public static ImageSource IkonaPanelu(Marka m, string stan) { return m.IkonaStanu != null ? m.IkonaStanu(stan) : new DrawingImage(Znak.Ikona(Ikona(stan), 40, false, false)); }

        /// <summary>Tłumaczy napisy w całym drzewie (tak jak 2.0 – na końcu, po zbudowaniu).</summary>
        public static void Tlumacz(object el, Jezyk j)
        {
            if (el == null || (!j.En && string.IsNullOrEmpty(j.Tryb))) return; TextBlock tb = el as TextBlock; ContentControl cc = el as ContentControl; FrameworkElement fe = el as FrameworkElement;
            if (tb != null) { if (tb.Inlines.Count >= 1) foreach (Run r in tb.Inlines.OfType<Run>().ToList()) { string n = j.Tr(r.Text); if (n != r.Text) r.Text = n; } } else if (cc != null && cc.Content is string) { string n = j.Tr((string)cc.Content); if (n != (string)cc.Content) cc.Content = n; }
            if (fe != null && fe.ToolTip is string) { string n = j.Tr((string)fe.ToolTip); if (n != (string)fe.ToolTip) fe.ToolTip = n; } DependencyObject d = el as DependencyObject; if (d != null) foreach (object c in LogicalTreeHelper.GetChildren(d).Cast<object>().ToList()) if (c is DependencyObject) Tlumacz(c, j);
        }
    }

    public sealed class PanelKarta
    {
        const string Xaml = @"<Grid xmlns=""http://schemas.microsoft.com/winfx/2006/xaml/presentation"" xmlns:x=""http://schemas.microsoft.com/winfx/2006/xaml"" Width=""400"" Tag=""natywny"">
  <Grid.Resources>
    <Style x:Key=""Btn"" TargetType=""Button"">
      <Setter Property=""Foreground"" Value=""#FFFFFFFF""/><Setter Property=""FontFamily"" Value=""Segoe UI Variable Text, Segoe UI""/><Setter Property=""FontSize"" Value=""13""/>
      <Setter Property=""Margin"" Value=""4,0""/><Setter Property=""MinHeight"" Value=""32""/><Setter Property=""Cursor"" Value=""Hand""/>
      <Setter Property=""Background"" Value=""#0FFFFFFF""/><Setter Property=""BorderBrush"" Value=""#17FFFFFF""/><Setter Property=""Padding"" Value=""11,5""/>
      <Setter Property=""Template""><Setter.Value><ControlTemplate TargetType=""Button"">
        <Border x:Name=""B"" CornerRadius=""4"" Background=""{TemplateBinding Background}"" BorderBrush=""{TemplateBinding BorderBrush}"" BorderThickness=""1"" Padding=""{TemplateBinding Padding}"">
          <ContentPresenter HorizontalAlignment=""Center"" VerticalAlignment=""Center""/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property=""IsMouseOver"" Value=""True""><Setter TargetName=""B"" Property=""Opacity"" Value=""0.86""/></Trigger>
          <Trigger Property=""IsPressed"" Value=""True""><Setter TargetName=""B"" Property=""Opacity"" Value=""0.7""/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Grid.Resources>
  <Grid.RenderTransform><TranslateTransform x:Name=""Slide"" X=""24""/></Grid.RenderTransform>
  <Border x:Name=""Tlo"" CornerRadius=""8"">
    <StackPanel Margin=""16,12,16,16"">
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width=""Auto""/><ColumnDefinition Width=""*""/><ColumnDefinition Width=""Auto""/><ColumnDefinition Width=""Auto""/></Grid.ColumnDefinitions>
        <Image x:Name=""Icon"" Width=""20"" Height=""20"" VerticalAlignment=""Center"" RenderOptions.BitmapScalingMode=""HighQuality""/>
        <Viewbox x:Name=""Znak"" Height=""10.5"" Stretch=""Uniform"" HorizontalAlignment=""Left"" VerticalAlignment=""Center"" Grid.Column=""1"" Margin=""10,0,8,0""/>
        <Border x:Name=""Pill"" Grid.Column=""2"" CornerRadius=""10"" Padding=""8,2,9,3"" VerticalAlignment=""Center"">
          <StackPanel Orientation=""Horizontal"">
            <Ellipse x:Name=""Dot"" Width=""6"" Height=""6"" VerticalAlignment=""Center"" Margin=""0,1,6,0""/>
            <TextBlock x:Name=""PillTekst"" FontFamily=""Segoe UI Variable Text, Segoe UI"" FontWeight=""SemiBold"" FontSize=""12"" VerticalAlignment=""Center""/>
          </StackPanel>
        </Border>
        <Button x:Name=""Zamknij"" Grid.Column=""3"" Visibility=""Collapsed"" Width=""28"" Height=""28"" Margin=""6,0,-6,0"" Cursor=""Hand"" VerticalAlignment=""Center"">
          <Button.Template><ControlTemplate TargetType=""Button""><Border x:Name=""B"" CornerRadius=""4"" Background=""#00FFFFFF"">
            <TextBlock Text=""&#xE8BB;"" FontFamily=""Segoe Fluent Icons, Segoe MDL2 Assets"" FontSize=""10"" Foreground=""#C5FFFFFF"" HorizontalAlignment=""Center"" VerticalAlignment=""Center""/></Border>
            <ControlTemplate.Triggers><Trigger Property=""IsMouseOver"" Value=""True""><Setter TargetName=""B"" Property=""Background"" Value=""#0FFFFFFF""/></Trigger></ControlTemplate.Triggers>
          </ControlTemplate></Button.Template>
        </Button>
      </Grid>
      <TextBlock x:Name=""Tytul"" Margin=""0,12,0,0"" FontFamily=""Segoe UI Variable Display, Segoe UI"" FontWeight=""SemiBold"" FontSize=""20"" Foreground=""#FFFFFFFF"" TextTrimming=""CharacterEllipsis""/>
      <TextBlock x:Name=""Podtytul"" Margin=""0,2,0,0"" FontFamily=""Segoe UI Variable Text, Segoe UI"" FontSize=""13"" Foreground=""#C5FFFFFF"" TextTrimming=""CharacterEllipsis""/>
      <Grid Margin=""0,14,0,12"">
        <Grid.ColumnDefinitions><ColumnDefinition Width=""Auto""/><ColumnDefinition Width=""*""/></Grid.ColumnDefinitions>
        <StackPanel>
          <TextBlock x:Name=""Hero"" FontFamily=""Segoe UI Variable Display, Segoe UI"" FontWeight=""SemiBold"" FontSize=""40"" Foreground=""#FFFFFFFF"" LineHeight=""46"" LineStackingStrategy=""BlockLineHeight""/>
          <TextBlock x:Name=""HeroOpis"" FontFamily=""Segoe UI Variable Text, Segoe UI"" FontSize=""12"" Foreground=""#87FFFFFF"" Margin=""1,0,0,0""/>
        </StackPanel>
        <StackPanel Grid.Column=""1"" VerticalAlignment=""Bottom"" HorizontalAlignment=""Right"" Margin=""12,0,0,1"">
          <TextBlock x:Name=""Prawo1"" FontFamily=""Segoe UI Variable Text, Segoe UI"" FontWeight=""SemiBold"" FontSize=""13"" Foreground=""#FFFFFFFF"" HorizontalAlignment=""Right"" TextTrimming=""CharacterEllipsis""/>
          <TextBlock x:Name=""Prawo2"" FontFamily=""Segoe UI Variable Text, Segoe UI"" FontSize=""12"" Foreground=""#C5FFFFFF"" HorizontalAlignment=""Right"" Margin=""0,2,0,0"" TextTrimming=""CharacterEllipsis""/>
        </StackPanel>
      </Grid>
      <UniformGrid x:Name=""Kafle"" Columns=""3"" Margin=""-4,0,-4,0""/>
      <TextBlock x:Name=""Mecze"" FontFamily=""Segoe UI Variable Text, Segoe UI"" FontSize=""12"" Foreground=""#C5FFFFFF"" TextWrapping=""Wrap"" LineHeight=""17"" Margin=""0,10,0,0"" Visibility=""Collapsed""/>
      <Grid x:Name=""Stopka"" Margin=""0,14,0,0"">
        <Grid.ColumnDefinitions><ColumnDefinition Width=""*""/><ColumnDefinition Width=""Auto""/></Grid.ColumnDefinitions>
        <Grid Height=""3"" VerticalAlignment=""Center"">
          <Border CornerRadius=""1.5"" Background=""#1FFFFFFF""/>
          <Border x:Name=""Bar"" CornerRadius=""1.5"" HorizontalAlignment=""Left"" Width=""0""/>
        </Grid>
        <TextBlock x:Name=""StopkaTekst"" Grid.Column=""1"" FontFamily=""Segoe UI Variable Text, Segoe UI"" FontSize=""12"" Foreground=""#87FFFFFF"" Margin=""12,0,0,0"" VerticalAlignment=""Center""/>
      </Grid>
      <UniformGrid x:Name=""Przyciski"" Rows=""1"" Margin=""-4,14,-4,0"" Visibility=""Collapsed""/>
    </StackPanel>
  </Border>
</Grid>";
        const string PlatynowyPrzycisk = @"<ControlTemplate xmlns=""http://schemas.microsoft.com/winfx/2006/xaml/presentation"" xmlns:x=""http://schemas.microsoft.com/winfx/2006/xaml"" TargetType=""Button""><Grid><Grid x:Name=""Ch"" IsHitTestVisible=""False""/><Border x:Name=""B"" CornerRadius=""4"" Background=""{TemplateBinding Background}"" Padding=""{TemplateBinding Padding}""><ContentPresenter HorizontalAlignment=""Center"" VerticalAlignment=""Center""/></Border></Grid><ControlTemplate.Triggers><Trigger Property=""IsMouseOver"" Value=""True""><Setter TargetName=""B"" Property=""Opacity"" Value=""0.92""/></Trigger><Trigger Property=""IsPressed"" Value=""True""><Setter TargetName=""B"" Property=""Opacity"" Value=""0.8""/></Trigger></ControlTemplate.Triggers></ControlTemplate>";
        public readonly Grid Root; readonly Marka marka; readonly Jezyk jezyk; readonly Wyglad wyg; readonly bool ruch; string stan, sygKafli, sygUwag, sygSesji, sygPaska = ""; StackPanel uwagi, sesje, pasek; WrapPanel tagi; readonly Brush opisDomyslny;
        /// <summary>Akcja z wiersza uwagi albo kafla; wynik = napis na przycisku (null = ✓).</summary>
        public Func<WierszPanelu, string> Wykonaj = delegate { return null; };
        public Action<WierszPanelu> Zamknij = delegate { };
        public Action<string> Oznacz = delegate { }; public Action<MeczPaska> KlikMeczu = delegate { };
        public readonly List<Button> Przyciski = new List<Button>();

        T E<T>(string n) where T : class { return Root.FindName(n) as T; } static T Kol<T>(T e, int k) where T : UIElement { Grid.SetColumn(e, k); return e; }
        static Grid Siatka(params GridLength[] k) { Grid g = new Grid(); foreach (GridLength l in k) g.ColumnDefinitions.Add(new ColumnDefinition { Width = l }); return g; } static GridLength Gw(double w) { return new GridLength(w, GridUnitType.Star); }

        public PanelKarta(ModelPanelu m, IList<Przycisk> przyciski, Marka mk, Jezyk j, Wyglad w, bool ruchChromy)
        {
            marka = mk; jezyk = j; wyg = w; ruch = ruchChromy; Root = (Grid)XamlReader.Parse(Xaml); E<Viewbox>("Znak").Child = Styl.ZnakSlowny(mk); E<Border>("Bar").Background = Styl.P(Styl.Akcent, 255); opisDomyslny = E<TextBlock>("HeroOpis").Foreground; Odswiez(m);
            if (przyciski != null && przyciski.Count > 0)
            {
                E<Grid>("Stopka").Visibility = Visibility.Collapsed; UniformGrid pp = E<UniformGrid>("Przyciski"); pp.Visibility = Visibility.Visible; bool dwa = przyciski.Count >= 4 && przyciski.Max(x => x.T.Length) > 11; if (dwa) { pp.Rows = 2; pp.Columns = (przyciski.Count + 1) / 2; }
                foreach (Przycisk p in przyciski)
                {
                    Button b = new Button { Style = (Style)Root.FindResource("Btn"), Content = p.T, Tag = p }; if (p.Opis != null) b.ToolTip = p.Opis; if (dwa) { b.Margin = new Thickness(4, 3, 4, 3); b.FontSize = 12.5; } else if (przyciski.Count >= 5) { b.FontSize = 11; b.Padding = new Thickness(2, 5, 2, 5); } else if (przyciski.Count >= 4) { b.FontSize = 12; b.Padding = new Thickness(4, 5, 4, 5); }
                    if (p.Glowny) Platyna(b, wyg.Chroma, ruch); else if (p.Uwaga) b.Foreground = Styl.P(Styl.Stan("crit"), 255);
                    if (wyg.Przejrzysty && !p.Glowny) { b.Background = Styl.P("#FFFFFF", 1); b.BorderBrush = Styl.P("#FFFFFF", 46); b.MouseEnter += delegate { b.Background = Styl.P("#FFFFFF", 22); }; b.MouseLeave += delegate { b.Background = Styl.P("#FFFFFF", 1); }; } pp.Children.Add(b); Przyciski.Add(b);
                }
                E<Button>("Zamknij").Visibility = Visibility.Visible;
            }
            if (wyg.Przejrzysty) { Border t = E<Border>("Tlo"); t.Background = Styl.P("#000000", 1); t.BorderBrush = Styl.P("#FFFFFF", 46); t.BorderThickness = new Thickness(1); t.Child.Effect = new System.Windows.Media.Effects.DropShadowEffect { BlurRadius = 8, ShadowDepth = 0, Opacity = 0.75, Color = Colors.Black, RenderingBias = System.Windows.Media.Effects.RenderingBias.Quality }; }
            Styl.Tlumacz(Root, jezyk);
        }
        public static void Platyna(Button b, int sila, bool ruch)
        {
            LinearGradientBrush g = new LinearGradientBrush(Styl.Kolor("#F4F5F7"), Styl.Kolor("#C9CDD4"), 90.0); g.Freeze(); b.Background = g; b.Foreground = Styl.P("#14161A", 255); b.FontWeight = FontWeights.SemiBold; b.Template = (ControlTemplate)XamlReader.Parse(PlatynowyPrzycisk);
            if (sila > 0) { b.ApplyTemplate(); Grid c = b.Template.FindName("Ch", b) as Grid; if (c != null) c.Children.Add(Styl.Obwodka("ok", 4, ruch, true, sila)); }
        }

        /// <summary>Nowe dane; elementy przebudowywane tylko po zmianie treści.</summary>
        public void Odswiez(ModelPanelu m)
        {
            string st = m.Stan == "info" ? "ok" : m.Stan; if (st != stan) { stan = st; Styl.Chroma(Root, st, 8, ruch, wyg.Chroma); E<Image>("Icon").Source = Styl.IkonaPanelu(marka, st); E<Border>("Pill").Background = Styl.P(Styl.Stan(st), 38); E<Ellipse>("Dot").Fill = Styl.P(Styl.Stan(st), 255); E<TextBlock>("PillTekst").Foreground = Styl.P(Styl.Stan(st), 255); }
            E<TextBlock>("Tytul").Text = m.Tytul; E<TextBlock>("Podtytul").Text = m.Podtytul; E<TextBlock>("PillTekst").Text = m.StanTekst; E<TextBlock>("Hero").Text = m.Hero; TextBlock ho = E<TextBlock>("HeroOpis"); ho.Text = Styl.Twarde(m.HeroOpis); ho.Foreground = m.HeroOpisStan != null ? Styl.P(Styl.Stan(m.HeroOpisStan), 255) : opisDomyslny;
            E<TextBlock>("Prawo1").Text = Styl.Twarde(m.Prawo1); E<TextBlock>("Prawo2").Text = Styl.Twarde(m.Prawo2); Slupki(m.Sesje); E<TextBlock>("StopkaTekst").Text = m.Stopka; TextBlock mz = E<TextBlock>("Mecze"); mz.Text = Styl.Twarde(m.Mecze); mz.Visibility = string.IsNullOrEmpty(m.Mecze) ? Visibility.Collapsed : Visibility.Visible;
            string s = string.Join("#", m.Kafle.Select(k => string.Join("|", k.L, k.V, k.U, k.St, k.S, k.Naprawa != null ? k.Naprawa.B + k.Naprawa.Opis : "", k.Prog, k.Wykres != null ? string.Join(",", k.Wykres) : ""))); if (s != sygKafli) { sygKafli = s; UniformGrid g = E<UniformGrid>("Kafle"); g.Children.Clear(); foreach (Kafel k in m.Kafle) g.Children.Add(NowyKafel(k)); }
            Pasek(m, mz); if (m.Tagi != null && tagi == null) { tagi = Tagi(m); Panel rt = (Panel)mz.Parent; rt.Children.Insert(rt.Children.IndexOf(mz) + 1, tagi); }
            s = string.Join("#", m.Uwagi.Select(u => string.Join("|", u.T, u.B, u.St, u.Ile))); if (s != sygUwag) { sygUwag = s; Panel rodzic = (Panel)mz.Parent; if (uwagi != null) { rodzic.Children.Remove(uwagi); uwagi = null; } if (m.Uwagi.Count > 0) { uwagi = new StackPanel { Margin = new Thickness(0, 8, 0, 0) }; foreach (WierszPanelu u in m.Uwagi) { FrameworkElement e = u.Postep.HasValue ? Postep(u) : Uwaga(u); if (u.Postep.HasValue && uwagi.Children.Count > 0) e.Margin = new Thickness(0, 8, 0, 4); uwagi.Children.Add(e); } rodzic.Children.Insert(rodzic.Children.IndexOf(mz) + 1, uwagi); } }
            Styl.Tlumacz(Root, jezyk);
        }

        void Slupki(List<SesjaSlupek> l)
        {
            string s = string.Join("#", l.Select(x => x.D + "|" + x.Lim + "|" + x.Walka)); if (s == sygSesji) return; sygSesji = s; Panel sp = (Panel)E<TextBlock>("Prawo2").Parent; if (sesje != null) { sp.Children.Remove(sesje); sesje = null; } if (l.Count < 2) return;
            sesje = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right, Margin = new Thickness(0, 7, 0, 0), Background = Styl.P("#000000", 1) }; sesje.Children.Add(new TextBlock { Text = "ostatnie sesje", FontSize = 10.5, VerticalAlignment = VerticalAlignment.Bottom, Margin = new Thickness(0, 0, 6, 0), FontFamily = Styl.Tekst, Foreground = Styl.P("#FFFFFF", 120) });
            for (int i = 0; i < l.Count; i++) { SesjaSlupek x = l[i]; string st = !x.Walka.HasValue ? "off" : x.Walka < 3 ? "ok" : x.Walka < 12 ? "warn" : "crit"; sesje.Children.Add(new Border { Width = 7, Height = 4.0 + 18.0 * Math.Max(0.0, Math.Min(1.0, ((x.Lim ?? 0) - 40.0) / 60.0)), VerticalAlignment = VerticalAlignment.Bottom, CornerRadius = new CornerRadius(2), Margin = new Thickness(3, 0, 0, 0), Background = Styl.P(Styl.Stan(st), i == l.Count - 1 ? 255 : 140), ToolTip = x.D + " · " + x.Cel + " " + (x.Lim.HasValue ? (int)Math.Round(x.Lim.Value) + "%" : "—") + " · przycięcia w walce " + (x.Walka.HasValue ? x.Walka.Value.ToString(Liczby.IC).Replace('.', ',') + "/h" : "—") }); }
            sesje.Children.Add(new Border { Height = 22, Width = 0 }); sp.Children.Add(sesje);
        }

        Border NowyKafel(Kafel k)
        {
            bool zle = k.St == "warn" || k.St == "crit"; string kol = Styl.Stan(k.St); Border b = new Border { CornerRadius = new CornerRadius(6), Margin = new Thickness(4), Padding = new Thickness(12, 10, 10, 10), Background = Styl.P("#FFFFFF", 10), BorderBrush = Styl.P("#FFFFFF", 22), BorderThickness = new Thickness(1) }; if (wyg.Przejrzysty) { b.Background = null; b.BorderBrush = Styl.P("#FFFFFF", 30); } if (zle) b.BorderBrush = Styl.P(kol, 170);
            if (k.Naprawa != null) { WierszPanelu n = k.Naprawa; bool raz = false; b.Cursor = Cursors.Hand; b.ToolTip = n.Opis ?? n.B; b.MouseLeftButtonUp += delegate(object s, MouseButtonEventArgs e) { e.Handled = true; if (raz) return; raz = true; b.Opacity = 0.6; Wykonaj(n); sygKafli = null; }; }
            StackPanel sp = new StackPanel(), r = new StackPanel { Orientation = Orientation.Horizontal }; r.Children.Add(new Ellipse { Width = 6, Height = 6, Margin = new Thickness(0, 1, 6, 0), VerticalAlignment = VerticalAlignment.Center, Fill = Styl.P(kol, 255) }); r.Children.Add(new TextBlock { Text = k.L, FontFamily = Styl.Tekst, FontSize = 12, Foreground = Styl.P("#FFFFFF", 197), TextTrimming = TextTrimming.CharacterEllipsis });
            TextBlock v = new TextBlock { Margin = new Thickness(0, 5, 0, 0), TextTrimming = TextTrimming.CharacterEllipsis }; v.Inlines.Add(new Run(k.V) { FontFamily = Styl.Naglowek, FontWeight = FontWeights.SemiBold, FontSize = 24, Foreground = zle ? Styl.P(kol, 255) : Styl.P("#FFFFFF", 255) }); if (k.U.Length > 0) v.Inlines.Add(new Run(" " + k.U) { FontFamily = Styl.Tekst, FontSize = 12, Foreground = Styl.P("#FFFFFF", 135) });
            sp.Children.Add(r); sp.Children.Add(v); sp.Children.Add(new TextBlock { Text = Styl.Twarde(k.S), FontFamily = Styl.Tekst, FontSize = 11.5, Foreground = Styl.P("#FFFFFF", 135), TextWrapping = TextWrapping.Wrap, MaxHeight = 48, Margin = new Thickness(0, 1, 0, 0) }); if (k.Wykres != null) sp.Children.Add(Wykres(k, zle ? kol : Styl.Akcent, zle ? Styl.Stan("crit") : null)); b.Child = sp; return b;
        }

        /// <summary>Mały wykres 92×20 z linią progu; odcinki poza progiem w kolorze alarmu, dymek z liczbami.</summary>
        static Canvas Wykres(Kafel k, string kolor, string poza)
        {
            const double sz = 92, wy = 20; Canvas c = new Canvas { Width = sz, Height = wy, HorizontalAlignment = HorizontalAlignment.Left, Margin = new Thickness(0, 6, 0, 0), ClipToBounds = true }; double?[] d = k.Wykres; List<double> v = d.Where(x => x.HasValue).Select(x => x.Value).ToList(); if (v.Count < 2) return c;
            double vMin = v.Min(), vMax = v.Max(), min = vMin, max = vMax; if (k.Prog.HasValue) { min = Math.Min(min, k.Prog.Value); max = Math.Max(max, k.Prog.Value); } if (max - min < 1) max = min + 1; int n = d.Length; Func<int, double> x0 = i => n > 1 ? sz * i / (n - 1) : 0; Func<double, double> y0 = w => 1.5 + (wy - 3) * (1 - (w - min) / (max - min));
            if (k.Prog.HasValue) { double y = y0(k.Prog.Value); c.Children.Add(new Line { X1 = 0, X2 = sz, Y1 = y, Y2 = y, Stroke = Styl.P("#FFFFFF", 90), StrokeThickness = 1, StrokeDashArray = new DoubleCollection { 2, 2 } }); }
            PointCollection p = null; List<PointCollection> odc = new List<PointCollection>(); for (int i = 0; i < n; i++) { if (!d[i].HasValue) { p = null; continue; } if (p == null) odc.Add(p = new PointCollection()); p.Add(new Point(x0(i), y0(d[i].Value))); } foreach (PointCollection q in odc) c.Children.Add(new Polyline { Points = q, Stroke = Styl.P(kolor, 255), StrokeThickness = 1.4, StrokeLineJoin = PenLineJoin.Round, StrokeStartLineCap = PenLineCap.Round, StrokeEndLineCap = PenLineCap.Round });
            string t = "min " + (int)Math.Round(vMin) + " · maks. " + (int)Math.Round(vMax) + (k.U.Length > 0 ? " " + k.U : "");
            if (k.Prog.HasValue)
            {
                double g = k.Prog.Value; Func<double, bool> zla = w => k.ProgDol ? w < g : w > g; if (poza != null) for (int i = 0; i < n - 1; i++) if (d[i].HasValue && d[i + 1].HasValue && (zla(d[i].Value) || zla(d[i + 1].Value))) c.Children.Add(new Line { X1 = x0(i), Y1 = y0(d[i].Value), X2 = x0(i + 1), Y2 = y0(d[i + 1].Value), Stroke = Styl.P(poza, 255), StrokeThickness = 1.6, StrokeStartLineCap = PenLineCap.Round, StrokeEndLineCap = PenLineCap.Round });
                t += " · próg " + (int)Math.Round(g) + (k.U.Length > 0 ? " " + k.U : "") + " · poza progiem " + (int)Math.Round(100.0 * v.Count(zla) / v.Count) + "% czasu";
            }
            c.ToolTip = t; c.Background = Styl.P("#000000", 1); return c;
        }

        void Pasek(ModelPanelu m, TextBlock mz)
        {
            string s = string.Join("#", m.Pasek.Select(x => x.Nr + "|" + x.Lim + "|" + x.Naj)); if (s == sygPaska) return; sygPaska = s; Panel rodzic = (Panel)mz.Parent; if (pasek != null) { rodzic.Children.Remove(pasek); pasek = null; } int n = m.Pasek.Count; if (n == 0) return; pasek = new StackPanel { Margin = new Thickness(0, 10, 0, 0) };
            pasek.Children.Add(new TextBlock { FontFamily = Styl.Tekst, FontSize = 11, Foreground = Styl.P("#FFFFFF", 140), Text = "Mecze · kolor = czas na " + m.PasekCel + (m.Pasek.Any(x => x.Instancja) ? " · przygaszony = zmiana instancji" : ""), TextTrimming = TextTrimming.CharacterEllipsis }); WrapPanel w = new WrapPanel { Margin = new Thickness(0, 4, 0, 0) }; double sz = n <= 9 ? 34 : Math.Max(22, (int)Math.Round(360.0 / n) - 6);
            foreach (MeczPaska q in m.Pasek)
            {
                MeczPaska x = q; int proc = (int)Math.Round(x.Lim); StackPanel c = new StackPanel { Margin = new Thickness(0, 0, 6, 2), Cursor = Cursors.Hand, Background = Styl.P("#000000", 1), Opacity = x.Instancja ? 0.4 : 1 }; TextBlock z = new TextBlock { FontSize = 8.5, Height = 11, HorizontalAlignment = HorizontalAlignment.Center, Text = x.Naj == "best" ? "▲" : x.Naj == "worst" ? "▼" : " " }; if (x.Naj.Length > 0) z.Foreground = Styl.P(Styl.Stan(x.Naj == "best" ? "ok" : "crit"), 255); c.Children.Add(z);
                c.Children.Add(new Border { Width = sz, Height = 22, CornerRadius = new CornerRadius(11), Background = Styl.P(Styl.Stan(x.Lim >= 70 ? "ok" : x.Lim >= 40 ? "warn" : "crit"), 215), Child = new TextBlock { Text = proc.ToString(), FontFamily = Styl.Tekst, FontSize = 10.5, FontWeight = FontWeights.SemiBold, Foreground = Styl.P("#000000", 225), HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center } });
                c.Children.Add(new TextBlock { Text = x.Od, FontFamily = Styl.Tekst, FontSize = 9.5, Foreground = Styl.P("#FFFFFF", 130), HorizontalAlignment = HorizontalAlignment.Center, Margin = new Thickness(0, 2, 0, 0) }); c.ToolTip = "Mecz " + x.Nr + " · " + x.Od + "–" + x.Do + " · " + m.PasekCel + " " + proc + "%" + (x.Opozn.HasValue ? " · opóźn. " + Liczby.Ms(x.Opozn) + " ms" : "") + (x.Naj == "best" ? " · najlepszy" : x.Naj == "worst" ? " · najsłabszy" : x.Instancja ? " · zmiana instancji" : "") + " · klik: raport"; c.MouseLeftButtonUp += delegate(object o, MouseButtonEventArgs e) { e.Handled = true; KlikMeczu(x); }; w.Children.Add(c);
            }
            pasek.Children.Add(w); rodzic.Children.Insert(rodzic.Children.IndexOf(mz), pasek);
        }

        const string PigulkaXaml = @"<ControlTemplate xmlns=""http://schemas.microsoft.com/winfx/2006/xaml/presentation"" TargetType=""Button""><Border CornerRadius=""10"" Background=""{TemplateBinding Background}"" BorderBrush=""{TemplateBinding BorderBrush}"" BorderThickness=""{TemplateBinding BorderThickness}"" Padding=""{TemplateBinding Padding}""><ContentPresenter HorizontalAlignment=""Center"" VerticalAlignment=""Center""/></Border></ControlTemplate>";
        /// <summary>Tag sesji – nieobowiązkowy; drugie kliknięcie wybranego zdejmuje go.</summary>
        WrapPanel Tagi(ModelPanelu m)
        {
            WrapPanel w = new WrapPanel { Margin = new Thickness(0, 10, 0, 0) }; w.Children.Add(new TextBlock { Text = "Oznacz sesję:", FontFamily = Styl.Tekst, FontSize = 11.5, Foreground = Styl.P("#FFFFFF", 150), VerticalAlignment = VerticalAlignment.Center, Margin = new Thickness(0, 0, 8, 4) }); string wybrany = m.Tag ?? ""; List<Button> l = new List<Button>(); ControlTemplate ct = (ControlTemplate)XamlReader.Parse(PigulkaXaml);
            Action kolory = delegate { foreach (Button b in l) { bool on = (string)b.Tag == wybrany; b.Background = Styl.P(Styl.Akcent, on ? 200 : 18); b.Foreground = Styl.P(on ? "#000000" : "#FFFFFF", on ? 255 : 215); } };
            foreach (string t in m.Tagi) { Button b = new Button { Content = t, Tag = t, FontFamily = Styl.Tekst, FontSize = 11.5, Padding = new Thickness(10, 2, 10, 2), Margin = new Thickness(0, 0, 6, 4), Cursor = Cursors.Hand, BorderBrush = Styl.P(Styl.Akcent, 110), BorderThickness = new Thickness(1), Template = ct }; b.Click += delegate { wybrany = wybrany == (string)b.Tag ? "" : (string)b.Tag; Oznacz(wybrany); kolory(); }; l.Add(b); w.Children.Add(b); } kolory(); return w;
        }

        FrameworkElement Postep(WierszPanelu u)
        {
            double f = Math.Max(0, Math.Min(1, u.Postep.Value)); Border b = new Border { CornerRadius = new CornerRadius(6), Margin = new Thickness(0, -4, 0, 4), Padding = new Thickness(12, 10, 12, 12), Background = Styl.P("#FFFFFF", 10), BorderBrush = Styl.P("#FFFFFF", 22), BorderThickness = new Thickness(1) }; if (wyg.Przejrzysty) { b.Background = null; b.BorderBrush = Styl.P("#FFFFFF", 30); }
            StackPanel sp = new StackPanel(); Grid g = Siatka(Gw(1), GridLength.Auto); g.Children.Add(new TextBlock { Text = Styl.Twarde(u.T), FontFamily = Styl.Tekst, FontSize = 13, FontWeight = FontWeights.SemiBold, Foreground = Styl.P("#FFFFFF", 235), TextTrimming = TextTrimming.CharacterEllipsis }); g.Children.Add(Kol(new TextBlock { Text = Styl.Twarde(u.Ile), FontFamily = Styl.Tekst, FontSize = 12, Foreground = Styl.P("#FFFFFF", 145), Margin = new Thickness(10, 0, 0, 0), VerticalAlignment = VerticalAlignment.Center }, 1)); sp.Children.Add(g);
            Grid p = Siatka(Gw(f), Gw(1 - f)); p.Height = 6; p.Margin = new Thickness(0, 9, 0, 0); Border t = new Border { CornerRadius = new CornerRadius(3), Background = Styl.P("#FFFFFF", 28) }; Grid.SetColumnSpan(t, 2); p.Children.Add(t); p.Children.Add(new Border { CornerRadius = new CornerRadius(3), Background = Styl.P(Styl.Akcent, 255) }); sp.Children.Add(p); b.Child = sp;
            if (u.Akcja != null) { b.Cursor = Cursors.Hand; b.ToolTip = u.Opis; b.MouseLeftButtonUp += delegate(object s, MouseButtonEventArgs e) { e.Handled = true; Wykonaj(u); }; } return b;
        }

        FrameworkElement Uwaga(WierszPanelu u)
        {
            Grid g = Siatka(GridLength.Auto, Gw(1), GridLength.Auto, GridLength.Auto); g.Margin = new Thickness(0, 3, 0, 3); g.Children.Add(new Ellipse { Width = 6, Height = 6, Margin = new Thickness(0, 6, 8, 0), VerticalAlignment = VerticalAlignment.Top, Fill = Styl.P(Styl.Stan(u.St), 255) });
            g.Children.Add(Kol(new TextBlock { Text = Styl.Twarde(u.T), FontSize = 12, TextWrapping = TextWrapping.Wrap, LineHeight = 17, VerticalAlignment = VerticalAlignment.Center, FontFamily = Styl.Tekst, Foreground = Styl.P("#FFFFFF", 205) }, 1));
            if (u.B != null && u.Akcja != null)
            {
                Button b = new Button { Style = (Style)Root.FindResource("Btn"), Content = u.B, FontSize = 11.5, Padding = new Thickness(10, 3, 10, 3), MinHeight = 26, Margin = new Thickness(10, 0, 0, 0), VerticalAlignment = VerticalAlignment.Center, Background = Styl.P(Styl.Akcent, 36), BorderBrush = Styl.P(Styl.Akcent, 120), Foreground = Styl.P(Styl.AkcentJasny, 255), ToolTip = u.Opis }; Potwierdzenie q = new Potwierdzenie(b, u.B, u.Potw, jezyk);
                b.Click += delegate { if (!q.Zgoda()) return; b.IsEnabled = false; string w; try { w = Wykonaj(u); } catch (Exception) { w = "Błąd"; } b.Content = w == null ? "✓" : jezyk.Tr(w); }; g.Children.Add(Kol(b, 2));
            }
            if (u.Zamykalny)
            {
                Button z = new Button { Style = (Style)Root.FindResource("Btn"), Content = "✕", FontFamily = new FontFamily("Segoe UI Symbol"), FontSize = 11, Padding = new Thickness(6, 3, 6, 3), MinHeight = 26, MinWidth = 28, Margin = new Thickness(4, 0, 0, 0), VerticalAlignment = VerticalAlignment.Center, Background = Styl.P("#FFFFFF", 1), BorderBrush = Styl.P("#FFFFFF", 0), Foreground = Styl.P("#FFFFFF", 160), ToolTip = "Zamknij" };
                z.Click += delegate { z.IsEnabled = false; Zamknij(u); g.Visibility = Visibility.Collapsed; }; g.Children.Add(Kol(z, 3));
            }
            return g;
        }
    }

    /// <summary>Pierwsze kliknięcie pyta, drugie w ciągu 4 s wykonuje.</summary>
    public sealed class Potwierdzenie
    {
        readonly Button b; readonly string napis, pytanie; readonly Jezyk j; DateTime? kiedy;
        public Potwierdzenie(Button przycisk, string tekst, string potw, Jezyk jezyk) { b = przycisk; napis = tekst; pytanie = potw; j = jezyk; }
        public bool Zgoda()
        {
            if (pytanie == null) return true; if (kiedy.HasValue && (DateTime.UtcNow - kiedy.Value).TotalSeconds <= 4) { kiedy = null; return true; } DateTime t = DateTime.UtcNow; kiedy = t; b.Content = j.Tr(pytanie);
            DispatcherTimer z = new DispatcherTimer { Interval = TimeSpan.FromSeconds(4) }; z.Tick += delegate { z.Stop(); if (kiedy == t) { kiedy = null; b.Content = j.Tr(napis); } }; z.Start(); return false;
        }
    }
}
