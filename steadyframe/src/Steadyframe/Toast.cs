// Powiadomienia Windows z nazwą i ikoną Steadyframe oraz skróty, które otwierają program po kliknięciu.
using System;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

namespace Steadyframe
{
    /// <summary>Typy Windows Runtime przez odbicie – bez dodatkowych bibliotek przy budowaniu.</summary>
    public static class Toast
    {
        public const string Id = "Steadyframe"; static Type T(string n, string b) { return Type.GetType(n + ", " + b + ", ContentType=WindowsRuntime", true); }
        static object Menedzer(string metoda, params object[] p) { Type m = T("Windows.UI.Notifications.ToastNotificationManager", "Windows.UI.Notifications"); return m.GetMethod(metoda, Array.ConvertAll(p, x => x.GetType())).Invoke(null, p); }
        /// <summary>Nazwa i ikona w powiadomieniach (HKCU, bez uprawnień administratora).</summary>
        public static void Rejestruj(string png)
        {
            using (RegistryKey k = Registry.CurrentUser.CreateSubKey(@"Software\Classes\AppUserModelId\" + Id)) { if ((k.GetValue("DisplayName") as string) == "Steadyframe" && (k.GetValue("IconUri") as string) == png) return; k.SetValue("DisplayName", "Steadyframe"); k.SetValue("IconUri", png); k.SetValue("ShowInSettings", 1, RegistryValueKind.DWord); }
        }
        /// <summary>rodzaj: nowe powiadomienie tego rodzaju zastępuje poprzednie. cicho: tylko centrum powiadomień (testy).</summary>
        public static void Pokaz(string xml, string rodzaj, bool cicho)
        {
            Type d = T("Windows.Data.Xml.Dom.XmlDocument", "Windows.Data.Xml.Dom"), n = T("Windows.UI.Notifications.ToastNotification", "Windows.UI.Notifications"); object x = Activator.CreateInstance(d); d.GetMethod("LoadXml", new[] { typeof(string) }).Invoke(x, new object[] { xml }); object t = Activator.CreateInstance(n, x);
            n.GetProperty("Group").SetValue(t, Id, null); if (!string.IsNullOrEmpty(rodzaj)) n.GetProperty("Tag").SetValue(t, rodzaj.Length > 16 ? rodzaj.Substring(0, 16) : rodzaj, null); if (cicho) n.GetProperty("SuppressPopup").SetValue(t, true, null); object z = Menedzer("CreateToastNotifier", Id); z.GetType().GetMethod("Show").Invoke(z, new[] { t });
        }
        public static void Usun(string rodzaj) { object h = T("Windows.UI.Notifications.ToastNotificationManager", "Windows.UI.Notifications").GetProperty("History").GetValue(null, null); h.GetType().GetMethod("Remove", new[] { typeof(string), typeof(string), typeof(string) }).Invoke(h, new object[] { rodzaj, Id, Id }); }
    }

    public static class Skrot
    {
        public static void Zapisz(string plik, string program, string argumenty, string opis)
        {
            object sh = Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell")), l = sh.GetType().InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, sh, new object[] { plik }); Action<string, string> u = (n, v) => l.GetType().InvokeMember(n, BindingFlags.SetProperty, null, l, new object[] { v });
            u("TargetPath", program); u("Arguments", argumenty); u("WorkingDirectory", Path.GetDirectoryName(program)); u("Description", opis); l.GetType().InvokeMember("Save", BindingFlags.InvokeMethod, null, l, null);
        }
    }

    /// <summary>Drugi egzemplarz (skrót, kliknięte powiadomienie) przekazuje akcję działającemu programowi.</summary>
    public sealed class Kanal : IDisposable
    {
        public static readonly string[] Akcje = { "okno", "panel", "graj", "raport", "pelny-raport", "tygodnie", "ustawienia", "autopilot", "diagnoza", "stabilnosc", "karta", "dziennik", "aktualizacje", "aktualizuj", "aktinfo", "zamknij" };
        /// <summary>Osobna nazwa dla próbnego egzemplarza (--nazwa), żeby nie mieszał się z zainstalowanym.</summary>
        public static string Dopisek = ""; public static string Blokada { get { return @"Local\Steadyframe" + Dopisek; } } static string N(string a) { return Blokada + "_akcja_" + a; } readonly List<EventWaitHandle> z = new List<EventWaitHandle>(); readonly List<RegisteredWaitHandle> r = new List<RegisteredWaitHandle>();
        public Kanal(Action<string> odbierz) { foreach (string a in Akcje) { string k = a; EventWaitHandle e = new EventWaitHandle(false, EventResetMode.AutoReset, N(a)); z.Add(e); r.Add(ThreadPool.RegisterWaitForSingleObject(e, delegate { odbierz(k); }, null, Timeout.Infinite, false)); } }
        public static bool Wyslij(string a) { EventWaitHandle e; if (Array.IndexOf(Akcje, a) < 0 || !EventWaitHandle.TryOpenExisting(N(a), out e)) return false; using (e) return e.Set(); }
        public void Dispose() { foreach (RegisteredWaitHandle x in r) x.Unregister(null); foreach (EventWaitHandle x in z) x.Dispose(); }
    }
}
