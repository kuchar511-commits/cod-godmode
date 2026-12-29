// Klucze ustawień gry: co pilnuje wzorzec i nazwy do pokazania (z COD Godmode 2.0).
using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;

namespace Steadyframe.Core
{
    public sealed class KluczGry { public string Klucz, Nazwa, Sekcja; public string[] Podpowiedzi; }
    public static class KluczeGry
    {
        public static readonly KeyValuePair<string, KluczGry[]>[] Kategorie = {
            new KeyValuePair<string, KluczGry[]>("Wyświetlanie", new[] {
                new KluczGry { Klucz = "DisplayMode@0", Nazwa = "Tryb wyświetlania", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "PreferredDisplayMode@0", Nazwa = "Preferowany tryb wyświetlania", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "CapFps@0", Nazwa = "Własny limit klatek", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "MaxFpsInGame@0", Nazwa = "Limit klatek w grze", Sekcja = "ustawienia", Podpowiedzi = new[] { "120", "144", "165", "180", "200", "220", "230", "237", "240", "250", "300" } },
                new KluczGry { Klucz = "VSync@0", Nazwa = "Synchronizacja pionowa (V-Sync)", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "NvidiaReflex@0", Nazwa = "NVIDIA Reflex Low Latency", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "HDR@0", Nazwa = "HDR", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "MaxFpsInMenu@0", Nazwa = "Limit klatek w menu", Sekcja = "ustawienia", Podpowiedzi = new[] { "60", "120", "144", "165", "200", "237", "240" } },
                new KluczGry { Klucz = "VSyncInMenu@0", Nazwa = "V-Sync w menu", Sekcja = "ustawienia" } }),
            new KeyValuePair<string, KluczGry[]>("Skalowanie i generowanie klatek", new[] {
                new KluczGry { Klucz = "DynamicSceneResolution@0", Nazwa = "Dynamiczna rozdzielczość", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "ResolutionMultiplier@0", Nazwa = "Rozdzielczość renderowania (%)", Sekcja = "ustawienia", Podpowiedzi = new[] { "50", "66", "75", "80", "90", "100", "110", "125", "150" } },
                new KluczGry { Klucz = "DLSSPerfModeMP@0", Nazwa = "DLSS Super Resolution – tryb", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DLSSModelUI@0", Nazwa = "DLSS – model", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DLSSSharpnessMP@0", Nazwa = "Wyostrzanie DLSS", Sekcja = "ustawienia", Podpowiedzi = new[] { "0.000000", "0.100000", "0.200000", "0.300000", "0.400000", "0.500000", "0.600000", "0.700000", "0.800000", "1.000000" } },
                new KluczGry { Klucz = "DLSSFrameGeneration@0", Nazwa = "Generowanie klatek DLSS", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DLSSFrameGenerationmultiType@0", Nazwa = "Generowanie klatek – tryb", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DLSSFrameGenerationmulti@0", Nazwa = "Generowanie klatek – mnożnik", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DLSSFrameGenerationmulti@1", Nazwa = "Generowanie klatek – mnożnik (2)", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DLSSFrameGenerationDynamicMulti@1", Nazwa = "Generowanie dynamiczne – cel kl/s", Sekcja = "ustawienia", Podpowiedzi = new[] { "120.000000", "144.000000", "165.000000", "180.000000", "200.000000", "220.000000", "237.000000", "240.000000", "300.000000", "360.000000", "480.000000" } },
                new KluczGry { Klucz = "VRS@0", Nazwa = "Cieniowanie o zmiennej szybkości (VRS)", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "VideoMemoryScaleMP@0", Nazwa = "Docelowe użycie pamięci karty (VRAM)", Sekcja = "ustawienia", Podpowiedzi = new[] { "0.600000", "0.700000", "0.750000", "0.800000", "0.850000", "0.900000", "0.950000", "1.000000" } } }),
            new KeyValuePair<string, KluczGry[]>("Szczegóły i tekstury", new[] {
                new KluczGry { Klucz = "TextureQuality@0", Nazwa = "Rozdzielczość tekstur (0 = najwyższa)", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "TextureFilter@0", Nazwa = "Filtrowanie tekstur", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "ModelQuality@0", Nazwa = "Jakość modeli", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "ParticleQuality@0", Nazwa = "Jakość cząsteczek", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DeferredPhysics@0", Nazwa = "Jakość fizyki", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "TerrainQuality@0", Nazwa = "Jakość terenu", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "Tessellation@0", Nazwa = "Teselacja", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "SubdivisionLevel@0", Nazwa = "Poziom podziału siatki", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "STLodSkip@0", Nazwa = "Pomijanie poziomów szczegółów (STLodSkip)", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "ShaderQuality@0", Nazwa = "Jakość shaderów", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "ShadingQuality@0", Nazwa = "Jakość cieniowania", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "RendererWorkerCount@0", Nazwa = "Wątki renderowania", Sekcja = "ustawienia", Podpowiedzi = new[] { "4", "6", "8", "10", "12", "16" } } }),
            new KeyValuePair<string, KluczGry[]>("Cienie i oświetlenie", new[] {
                new KluczGry { Klucz = "ShadowQuality@0", Nazwa = "Jakość cieni", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "ShadowFilteringQuality@0", Nazwa = "Filtrowanie cieni", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "ScreenSpaceShadowQuality@0", Nazwa = "Cienie w przestrzeni ekranu", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "StaticSunshadowClipmapResolution@0", Nazwa = "Rozdzielczość statycznych cieni słońca", Sekcja = "ustawienia", Podpowiedzi = new[] { "512", "1024", "2048", "4096" } },
                new KluczGry { Klucz = "AmbientLightingQuality@0", Nazwa = "Oświetlenie otoczenia (AO)", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "VolumetricQuality@0", Nazwa = "Efekty wolumetryczne", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "VolumetricQuality@1", Nazwa = "Efekty wolumetryczne (2)", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "WeatherGridVolumesQuality@0", Nazwa = "Pogoda wolumetryczna", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "SSRQuality@0", Nazwa = "Odbicia w przestrzeni ekranu (SSR)", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "SSRQuality@1", Nazwa = "Odbicia SSR (2)", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "ReflectionProbeHalfResolution@0", Nazwa = "Sondy odbić w połowie rozdzielczości", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "WaterCausticsMode@0", Nazwa = "Kaustyka wody", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DxrMode@0", Nazwa = "Ray tracing", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DxrMode@1", Nazwa = "Ray tracing (2)", Sekcja = "ustawienia" } }),
            new KeyValuePair<string, KluczGry[]>("Efekty i widok", new[] {
                new KluczGry { Klucz = "Fov@1", Nazwa = "Pole widzenia (FOV)", Sekcja = "profil", Podpowiedzi = new[] { "80.000000", "90.000000", "95.000000", "100.000000", "105.000000", "110.000000", "115.000000", "120.000000" } },
                new KluczGry { Klucz = "ADSFovScaling@0", Nazwa = "Skalowanie FOV przy celowaniu", Sekcja = "profil" },
                new KluczGry { Klucz = "DepthOfFieldQuality@0", Nazwa = "Jakość głębi ostrości", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "DofEnable@0", Nazwa = "Głębia ostrości", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "MotionBlur@0", Nazwa = "Rozmycie ruchu", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "WeaponMotionBlur@0", Nazwa = "Rozmycie ruchu broni", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "EnableVelocityBasedBlur@0", Nazwa = "Rozmycie zależne od prędkości", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "ShowBrass@0", Nazwa = "Łuski", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "BloodLimit@0", Nazwa = "Ograniczenie krwi", Sekcja = "ustawienia" },
                new KluczGry { Klucz = "CorpseLimit@0", Nazwa = "Limit ciał", Sekcja = "ustawienia", Podpowiedzi = new[] { "0", "2", "4", "8", "16" } },
                new KluczGry { Klucz = "MarksEntsPlayerOnly@0", Nazwa = "Ślady tylko od graczy", Sekcja = "ustawienia" } }),
        };
        public static readonly string[] Ustawienia = { "DisplayMode@0", "PreferredDisplayMode@0", "CapFps@0", "MaxFpsInGame@0", "VSync@0", "NvidiaReflex@0", "MaxFpsInMenu@0", "VSyncInMenu@0", "DynamicSceneResolution@0", "ResolutionMultiplier@0", "DLSSPerfModeMP@0", "DLSSModelUI@0", "DLSSFrameGeneration@0", "DLSSFrameGenerationmultiType@0", "DLSSFrameGenerationDynamicMulti@1", "DLSSFrameGenerationmulti@0", "DLSSFrameGenerationmulti@1", "DxrMode@0", "DxrMode@1", "TextureQuality@0", "TextureFilter@0", "VRS@0", "VideoMemoryScaleMP@0", "ShadingQuality@0", "ShadowQuality@0", "ShadowFilteringQuality@0", "ScreenSpaceShadowQuality@0", "StaticSunshadowClipmapResolution@0", "ModelQuality@0", "TerrainQuality@0", "ParticleQuality@0", "STLodSkip@0", "Tessellation@0", "SubdivisionLevel@0", "VolumetricQuality@0", "VolumetricQuality@1", "AmbientLightingQuality@0", "WeatherGridVolumesQuality@0", "WaterCausticsMode@0", "SSRQuality@0", "SSRQuality@1", "ReflectionProbeHalfResolution@0", "DepthOfFieldQuality@0", "MotionBlur@0", "DeferredPhysics@0", "ShaderQuality@0", "RendererWorkerCount@0", "ShowBrass@0", "MarksEntsPlayerOnly@0", "BloodLimit@0", "CorpseLimit@0", "EnableVelocityBasedBlur@0", "WorldStreamingQuality@0", "HDR@0", "DofEnable@0", "WeaponMotionBlur@0", "DLSSSharpnessMP@0", "Volume@0", "EffectsVolume@0", "MusicVolume@0", "VoiceVolume@0", "WarTracksVolume@0", "HitMarkersVolume@0", "WindowsSonicEnable@0", "AudioWantedChannelsNumber@0" };
        public static readonly string[] Profil = { "AudioMixPreset@0", "AltShellShock@0", "MonoSound@0", "ImmerseSpatialAudio@0", "ThxLssEnabled@0", "Volume@0", "EffectsVolume@0", "MusicVolume@0", "VoiceVolume@0", "WarTracksVolume@0", "HitMarkersVolume@0", "Fov@1", "ADSFovScaling@0" };
        public static readonly string[] ProfilWZ = { "Fov@0" };
        public static string Nazwa(string klucz) { KluczGry k = Kategorie.SelectMany(x => x.Value).FirstOrDefault(x => x.Klucz == klucz); return k != null ? k.Nazwa : Regex.Replace(klucz, @"@\d+$", ""); }
        /// <summary>Wartość z pliku gry po ludzku (zapis zostaje surowy).</summary>
        public static string Wartosc(string v)
        {
            if (Regex.IsMatch(v, "^true$", RegexOptions.IgnoreCase)) return "Wł."; if (Regex.IsMatch(v, "^false$", RegexOptions.IgnoreCase)) return "Wył.";
            Match m = Regex.Match(v, "^QUALITY_(.+)$", RegexOptions.IgnoreCase); if (m.Success) { string x = Regex.Replace(Regex.Replace(m.Groups[1].Value, "VERYHIGH", "Very High", RegexOptions.IgnoreCase), "VERYLOW", "Very Low", RegexOptions.IgnoreCase); x = x.Substring(0, 1) + x.Substring(1).ToLower(); return x.Replace("Very high", "Very High").Replace("Very low", "Very Low"); }
            m = Regex.Match(v, @"^\d_(.+)$"); if (m.Success) return m.Groups[1].Value.Replace('_', ' '); if (Regex.IsMatch(v, @"^-?\d+\.\d{6}$")) return double.Parse(v, Liczby.IC).ToString("0.##", Liczby.IC); return v.Replace('_', ' ');
        }
    }
}
