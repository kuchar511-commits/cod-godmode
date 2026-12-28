# Kontrola_COD.ps1 - pilnuje ustawien MW4 po latkach i zmianach gry.
#   bez parametrow     : porownuje kluczowe ustawienia z wzorcem (COD_wzorzec.json) i przywraca odchylenia; zwraca liste korekt
#   -ZapiszWzorzec     : zapisuje obecne ustawienia jako nowy wzorzec (uzyj po swiadomej zmianie w grze)
# Dziala tylko przy zamknietej grze. Wywolywany automatycznie przez Graj_COD.ps1. Autor: claude-opus-5-5, 24.10.2026

#   -TylkoSprawdz      : tylko raportuje roznice ("Roznica ..."), niczego nie zapisuje
# v4 (27.11.2026): dzwiek - gdy wzorzec ma sekcje "audio" ("urzadzenie": np. "Arctis"), gra dostaje to urzadzenie jako
#   wyjscie dzwieku (SoundOutputDevice), wyjscie czatu glosowego (VoiceOutputDevice) i mikrofon (SoundInputDevice).
#   Identyfikator urzadzenia jest odczytywany przy kazdej kontroli z Windows (zmienia sie np. po przelozeniu odbiornika
#   do innego portu USB). Urzadzenie niepodlaczone = bez zmian + UWAGA. -ZapiszWzorzec zachowuje sekcje "audio".
# v5 (28.11.2026): "audio"."domyslnyMikrofonWindows" = true -> domyslny mikrofon Windows (wszystkie role) = ten sam mikrofon.
#   Sekcja "nvidia": ustawienia sterownika (profil globalny) odczytane przez NVAPI - tylko odczyt, roznica = UWAGA (po aktualizacji
#   sterownika). -ZapiszWzorzec zapisuje obecne ustawienia sterownika do sekcji "nvidia". Kod natywny kompilowany raz do
#   %LOCALAPPDATA%\COD_Godmode\KontrolaNat_v1.dll (kolejne kontrole bez kompilacji; v6: folder COD Godmode).
# v7 (05.12.2026, COD Godmode 1.20.2): wiecej kluczy obrazu we wzorcu - HDR, glebia ostrosci (DofEnable), rozmycie broni
#   (WeaponMotionBlur), wyostrzanie DLSS (DLSSSharpnessMP), FOV w multiplayer (profil: Fov@1) i FOV przy celowaniu (ADSFovScaling).
#   Porownanie jak dotad tylko dla kluczy obecnych we wzorcu - starsze wzorce dzialaja bez zmian, nowe klucze po -ZapiszWzorzec.
# v8 (08.12.2026, COD Godmode 1.21.3): -ZapiszWzorzec robi kopie poprzedniego wzorca (_kopie_zapasowe\COD_wzorzec.json.backup_
#   rrrrMMdd_GGmmss_zapis) i zwraca liste zmienionych wartosci ("Zmiana (sekcja): klucz  stara -> nowa") - zapis z programu
#   (Zasobnik: Ustawienia -> Tryb gry, Gotowosc do gry) zamiast recznego uruchamiania skryptu.
# v9 (13.12.2026, COD Godmode 1.27.3): WorldStreamingQuality@0 (jakosc strumieniowania swiata) w kluczach wzorca - -ZapiszWzorzec
#   zachowuje Low po tescie A/B z 13.12 (wczesniej zapis wzorca gubil ten klucz).
# v10 (17.12.2026, COD Godmode 1.28.0): MaxFpsInMenu@0 i VSyncInMenu@0 (limit klatek i V-Sync w menu - mapa i plecak w DMZ to menu)
#   w kluczach wzorca - test A/B 1.28.0 (237 / bez V-Sync w menu); porownanie jak dotad tylko, gdy klucz jest we wzorcu.
param([switch]$ZapiszWzorzec, [switch]$TylkoSprawdz, [int[]]$PomijajPid = @())   # -PomijajPid: procesy gry zawieszone po awarii (Graj_COD v20)

$players = Join-Path $env:LOCALAPPDATA 'Activision\Call of Duty\players'   # COD_goodmode: bez nazwy uzytkownika
$wzorzecPath = Join-Path $PSScriptRoot 'COD_wzorzec.json'
$enc = New-Object System.Text.UTF8Encoding($false)

$profilDir = Get-ChildItem $players -Directory -ErrorAction SilentlyContinue | Where-Object Name -match '^\d{10,}$' | Select-Object -First 1
$pliki = [ordered]@{
    'ustawienia' = Join-Path $players 's.1.0.cod26.txt'
    'profil'     = if ($profilDir) { Join-Path $profilDir.FullName 'g.cod26.1.0.l.txt' } else { $null }
    'profilWZ'   = if ($profilDir) { Join-Path $profilDir.FullName 'g.cod26.pm.1.0.l.txt' } else { $null }   # Warzone (od 6.11.2026): FOV
}

$klucze = @{
    'ustawienia' = @(
        'DisplayMode@0','PreferredDisplayMode@0','CapFps@0','MaxFpsInGame@0','VSync@0','NvidiaReflex@0','MaxFpsInMenu@0','VSyncInMenu@0',   # v10: menu
        'DynamicSceneResolution@0','ResolutionMultiplier@0',
        'DLSSPerfModeMP@0','DLSSModelUI@0','DLSSFrameGeneration@0','DLSSFrameGenerationmultiType@0','DLSSFrameGenerationDynamicMulti@1','DLSSFrameGenerationmulti@0','DLSSFrameGenerationmulti@1',
        'DxrMode@0','DxrMode@1','TextureQuality@0','TextureFilter@0','VRS@0','VideoMemoryScaleMP@0',
        'ShadingQuality@0','ShadowQuality@0','ShadowFilteringQuality@0','ScreenSpaceShadowQuality@0','StaticSunshadowClipmapResolution@0',
        'ModelQuality@0','TerrainQuality@0','ParticleQuality@0','STLodSkip@0','Tessellation@0','SubdivisionLevel@0',
        'VolumetricQuality@0','VolumetricQuality@1','AmbientLightingQuality@0','WeatherGridVolumesQuality@0','WaterCausticsMode@0',
        'SSRQuality@0','SSRQuality@1','ReflectionProbeHalfResolution@0','DepthOfFieldQuality@0','MotionBlur@0','DeferredPhysics@0',
        'ShaderQuality@0','RendererWorkerCount@0','ShowBrass@0','MarksEntsPlayerOnly@0','BloodLimit@0',
        'CorpseLimit@0','EnableVelocityBasedBlur@0','WorldStreamingQuality@0',   # v9: strumieniowanie swiata
        'HDR@0','DofEnable@0','WeaponMotionBlur@0','DLSSSharpnessMP@0',   # v7: obraz
        'Volume@0','EffectsVolume@0','MusicVolume@0','VoiceVolume@0','WarTracksVolume@0','HitMarkersVolume@0',
        'WindowsSonicEnable@0','AudioWantedChannelsNumber@0'
    )
    'profil' = @(
        'AudioMixPreset@0','AltShellShock@0','MonoSound@0','ImmerseSpatialAudio@0','ThxLssEnabled@0',
        'Volume@0','EffectsVolume@0','MusicVolume@0','VoiceVolume@0','WarTracksVolume@0','HitMarkersVolume@0',
        'Fov@1','ADSFovScaling@0'   # v7: FOV w multiplayer i FOV przy celowaniu
    )
    'profilWZ' = @('Fov@0')
}

# v4: aktywne urzadzenie audio Windows (Render = odtwarzanie, Capture = nagrywanie), ktorego nazwa lub opis pasuje do wzorca
function Get-UrzadzenieAudio([string]$Typ, [string]$Nazwa) {
    $baza = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\$Typ"
    foreach ($u in @(Get-ChildItem $baza -ErrorAction SilentlyContinue | Sort-Object PSChildName)) {
        $st = (Get-ItemProperty $u.PSPath -Name DeviceState -ErrorAction SilentlyContinue).DeviceState
        if ($st -ne 1) { continue }   # 1 = aktywne (podlaczone, wlaczone)
        $pr = Get-ItemProperty "$($u.PSPath)\Properties" -ErrorAction SilentlyContinue
        $n1 = [string]$pr.'{a45c254e-df1c-4efd-8020-67d146a850e0},2'; $n2 = [string]$pr.'{b3f8fa53-0004-438e-9003-51a46e139bfc},6'
        if (($n2 -match [regex]::Escape($Nazwa)) -or ($n1 -match [regex]::Escape($Nazwa))) {
            $pref = if ($Typ -eq 'Capture') { '{0.0.1.00000000}.' } else { '{0.0.0.00000000}.' }
            return [pscustomobject]@{ id = $pref + $u.PSChildName.ToLower(); opis = $(if ($n2) { $n2 } else { $n1 }) }
        }
    }
    return $null
}

# v5: kod natywny - NVAPI (odczyt ustawien sterownika NVIDIA) i domyslne urzadzenia audio Windows (odczyt / ustawienie)
$natSrc = @'
using System;
using System.Runtime.InteropServices;
public static class CodKontrolaNat {
    public static string Blad = "";
    [DllImport("nvapi64.dll", EntryPoint = "nvapi_QueryInterface", CallingConvention = CallingConvention.Cdecl)] static extern IntPtr QI(uint id);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int F0();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FSess(out IntPtr s);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int F1(IntPtr s);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FProf(IntPtr s, out IntPtr p);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int FGet(IntPtr s, IntPtr p, uint id, byte[] buf);
    static T D<T>(uint id) where T : class { IntPtr f = QI(id); return f == IntPtr.Zero ? null : (T)(object)Marshal.GetDelegateForFunctionPointer(f, typeof(T)); }
    // wartosci DWORD z profilu globalnego; -1 = brak (domyslne sterownika), -2 = blad / inny typ; null = NVAPI niedostepne (Blad)
    public static long[] NvGlobal(uint[] ids) {
        IntPtr ses = IntPtr.Zero;
        try {
            F0 init = D<F0>(0x0150E828); if (init == null) { Blad = "brak nvapi64.dll"; return null; }
            int r = init(); if (r != 0) { Blad = "NvAPI_Initialize " + r; return null; }
            r = D<FSess>(0x0694D52E)(out ses); if (r != 0) { Blad = "DRS_CreateSession " + r; return null; }
            r = D<F1>(0x375DBD6B)(ses); if (r != 0) { Blad = "DRS_LoadSettings " + r; return null; }
            IntPtr glob; r = D<FProf>(0x617BFF9F)(ses, out glob); if (r != 0) { Blad = "DRS_GetCurrentGlobalProfile " + r; return null; }
            FGet get = D<FGet>(0x73BF8338);
            long[] w = new long[ids.Length];
            for (int i = 0; i < ids.Length; i++) {
                byte[] b = new byte[12320]; BitConverter.GetBytes((uint)(12320 | (1 << 16))).CopyTo(b, 0);
                r = get(ses, glob, ids[i], b);
                if (r == -160) w[i] = -1; else if (r != 0) w[i] = -2; else w[i] = BitConverter.ToUInt32(b, 4104) == 0 ? (long)BitConverter.ToUInt32(b, 8220) : -2;
            }
            return w;
        } catch (Exception e) { Blad = e.Message; return null; }
        finally { try { if (ses != IntPtr.Zero) { F1 dd = D<F1>(0xDAD9CFF8); if (dd != null) dd(ses); } } catch { } }
    }
    [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumeratorCo { }
    [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDeviceEnumerator {
        [PreserveSig] int EnumAudioEndpoints(int dataFlow, int mask, out IntPtr devices);
        [PreserveSig] int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice dev);
    }
    [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDevice {
        [PreserveSig] int Activate(ref Guid iid, int ctx, IntPtr p, out IntPtr o);
        [PreserveSig] int OpenPropertyStore(int access, out IntPtr store);
        [PreserveSig] int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id);
        [PreserveSig] int GetState(out int st);
    }
    [ComImport, Guid("870AF99C-171D-4F9E-AF0D-E63DF40C2BC9")] class PolicyConfigCo { }
    [ComImport, Guid("F8679F50-850A-41CF-9C72-430F290290C8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPolicyConfig {
        [PreserveSig] int GetMixFormat([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr f);
        [PreserveSig] int GetDeviceFormat([MarshalAs(UnmanagedType.LPWStr)] string d, int def, IntPtr f);
        [PreserveSig] int ResetDeviceFormat([MarshalAs(UnmanagedType.LPWStr)] string d);
        [PreserveSig] int SetDeviceFormat([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr f1, IntPtr f2);
        [PreserveSig] int GetProcessingPeriod([MarshalAs(UnmanagedType.LPWStr)] string d, int def, IntPtr a, IntPtr b);
        [PreserveSig] int SetProcessingPeriod([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr a);
        [PreserveSig] int GetShareMode([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr m);
        [PreserveSig] int SetShareMode([MarshalAs(UnmanagedType.LPWStr)] string d, IntPtr m);
        [PreserveSig] int GetPropertyValue([MarshalAs(UnmanagedType.LPWStr)] string d, int fx, IntPtr k, IntPtr v);
        [PreserveSig] int SetPropertyValue([MarshalAs(UnmanagedType.LPWStr)] string d, int fx, IntPtr k, IntPtr v);
        [PreserveSig] int SetDefaultEndpoint([MarshalAs(UnmanagedType.LPWStr)] string d, int role);
        [PreserveSig] int SetEndpointVisibility([MarshalAs(UnmanagedType.LPWStr)] string d, int v);
    }
    // flow: 0 = odtwarzanie, 1 = nagrywanie; role: 0 = konsola, 1 = multimedia, 2 = komunikacja
    public static string Domyslne(int flow, int role) {
        try { IMMDeviceEnumerator e = (IMMDeviceEnumerator)(new MMDeviceEnumeratorCo()); IMMDevice d; if (e.GetDefaultAudioEndpoint(flow, role, out d) != 0 || d == null) return ""; string id; d.GetId(out id); return id ?? ""; }
        catch (Exception ex) { Blad = ex.Message; return ""; }
    }
    public static int UstawDomyslne(string id, int role) {
        try { IPolicyConfig p = (IPolicyConfig)(new PolicyConfigCo()); return p.SetDefaultEndpoint(id, role); }
        catch (Exception ex) { Blad = ex.Message; return -1; }
    }
}
'@
$script:natOk = $false; $script:natBlad = ''
function Get-Natywne {
    if ($script:natOk) { return $true }
    try {
        if (-not ('CodKontrolaNat' -as [type])) {
            $dir = Join-Path $env:LOCALAPPDATA 'COD_Godmode'; $dll = Join-Path $dir 'KontrolaNat_v1.dll'
            $wczytane = $false
            if (Test-Path $dll) { try { Add-Type -Path $dll -ErrorAction Stop; $wczytane = $true } catch { $wczytane = $false } }
            if (-not $wczytane) {
                try { New-Item -ItemType Directory -Force -Path $dir | Out-Null; Remove-Item $dll -Force -ErrorAction SilentlyContinue; Add-Type -TypeDefinition $natSrc -OutputAssembly $dll -OutputType Library -ErrorAction Stop } catch {}
                if (-not ('CodKontrolaNat' -as [type])) { if (Test-Path $dll) { try { Add-Type -Path $dll -ErrorAction Stop } catch {} } }
                if (-not ('CodKontrolaNat' -as [type])) { Add-Type -TypeDefinition $natSrc -ErrorAction Stop }   # awaryjnie: tylko w pamieci
            }
        }
        $script:natOk = [bool]('CodKontrolaNat' -as [type])
    } catch { $script:natOk = $false; $script:natBlad = $_.Exception.Message }
    return $script:natOk
}
# v5: ustawienia sterownika NVIDIA pilnowane we wzorcu (profil globalny)
$nvUst = [ordered]@{
    'vsync'         = @{ id = 0x00A879CF; n = 'V-Sync'; o = @{ 0x08416747 = 'wymuszony WYL'; 0x47814940 = 'wymuszony WL'; 0x60925292 = 'wedlug aplikacji'; 0x18888888 = 'szybki (Fast Sync)' } }
    'gsync'         = @{ id = 0x1094F157; n = 'G-SYNC'; o = @{ 0 = 'wylaczony'; 1 = 'wlaczony' } }
    'gsyncTryb'     = @{ id = 0x1194F158; n = 'G-SYNC tryb'; o = @{ 0 = 'wylaczony'; 1 = 'pelny ekran'; 2 = 'pelny ekran i okno' } }
    'limitFps'      = @{ id = 0x10835002; n = 'limit FPS sterownika'; o = @{ 0 = 'wylaczony' } }
    'cacheShaderow' = @{ id = 0x00AC8497; n = 'cache shaderow'; o = @{ 4294967295 = 'bez limitu' } }
}
function Get-NvidiaTeraz {
    if (-not (Get-Natywne)) { return $null }
    $ids = [uint32[]]@($nvUst.Values | ForEach-Object { [uint32]$_.id })
    $w = [CodKontrolaNat]::NvGlobal($ids); if ($null -eq $w) { return $null }
    $r = [ordered]@{}; $i = 0
    foreach ($k in $nvUst.Keys) { $v = [long]$w[$i]; $r[$k] = $(if ($v -eq -1) { 'domyslne' } elseif ($v -eq -2) { 'blad' } else { '0x{0:X8}' -f $v }); $i++ }
    return $r
}
function Get-OpisNv([string]$Klucz, [string]$Wart) {
    if ($Wart -notmatch '^0x[0-9A-Fa-f]+$') { return $Wart }
    $v = [Convert]::ToInt64($Wart.Substring(2), 16); $o = $nvUst[$Klucz].o
    foreach ($x in $o.Keys) { if ([long]$x -eq $v) { return $o[$x] } }
    if ($Klucz -eq 'limitFps') { return "$v FPS" }
    return $Wart
}

function Get-Wzor([string]$klucz) {
    # linia: Klucz@idx;hash;hash = wartosc // komentarz   (komentarz opcjonalny)
    '(?m)^(' + [regex]::Escape($klucz) + ';[^=\r\n]*=[ \t]*)([^\r\n]*?)([ \t]*//[^\r\n]*)?(?=\r?$)'
}

if (@(Get-Process -Name 'cod','sp26-cod','cod25-cod','cod24-cod' -ErrorAction SilentlyContinue | Where-Object { $PomijajPid -notcontains $_.Id }).Count) { return @('POMINIETO: gra jest uruchomiona') }

if ($ZapiszWzorzec) {
    $stary = $null; try { if (Test-Path $wzorzecPath) { $stary = [IO.File]::ReadAllText($wzorzecPath) | ConvertFrom-Json } } catch {}
    $wz = [ordered]@{}
    foreach ($p in $pliki.Keys) {
        if (-not $pliki[$p] -or -not (Test-Path $pliki[$p])) { continue }
        $txt = [IO.File]::ReadAllText($pliki[$p])
        $sekcja = [ordered]@{}
        foreach ($k in $klucze[$p]) {
            $m = [regex]::Match($txt, (Get-Wzor $k))
            if ($m.Success) { $sekcja[$k] = $m.Groups[2].Value.Trim() }
        }
        $wz[$p] = $sekcja
    }
    try { if ($stary -and $stary.audio) { $wz['audio'] = $stary.audio } } catch {}   # v4: zachowaj wybor urzadzenia audio
    try { $nvT = Get-NvidiaTeraz; if ($nvT) { $wz['nvidia'] = $nvT } elseif ($stary -and $stary.nvidia) { $wz['nvidia'] = $stary.nvidia } } catch {}   # v5: obecne ustawienia sterownika NVIDIA
    $zm = New-Object System.Collections.Generic.List[string]   # v8: co sie zmienia wzgledem poprzedniego wzorca
    if ($stary) {
        foreach ($p in @($wz.Keys)) {
            if ($p -eq 'audio') { continue }
            $sek = $wz[$p]; $ks = $(if ($sek -is [System.Collections.IDictionary]) { @($sek.Keys) } else { @($sek.PSObject.Properties | ForEach-Object { $_.Name }) })
            foreach ($k in $ks) {
                $nowa = [string]$(if ($sek -is [System.Collections.IDictionary]) { $sek[$k] } else { $sek.$k })
                $bylo = $null; if ($stary.$p -and $stary.$p.PSObject.Properties[$k]) { $bylo = [string]$stary.$p.$k }
                if ($null -eq $bylo) { $zm.Add("Nowy klucz ($p): $k = $nowa") } elseif ($bylo -ne $nowa) { $zm.Add("Zmiana ($p): $k  $bylo -> $nowa") }
            }
        }
    }
    $kop = ''
    if (Test-Path $wzorzecPath) {   # v8: kopia poprzedniego wzorca
        try { $kd = Join-Path $PSScriptRoot '_kopie_zapasowe'; if (-not (Test-Path $kd)) { New-Item -ItemType Directory -Force -Path $kd | Out-Null }; $kop = 'COD_wzorzec.json.backup_' + (Get-Date).ToString('yyyyMMdd_HHmmss') + '_zapis'; Copy-Item $wzorzecPath (Join-Path $kd $kop) -Force } catch { $kop = '' }
    }
    [IO.File]::WriteAllText($wzorzecPath, ($wz | ConvertTo-Json -Depth 4), $enc)
    $out = @("Wzorzec zapisany: $wzorzecPath")
    if ($kop) { $out += "Kopia poprzedniego: $kop" }
    if ($stary) { if ($zm.Count) { $out += @($zm) } else { $out += 'Bez zmian wartosci (wzorzec byl zgodny z gra)' } }
    return $out
}

if (-not (Test-Path $wzorzecPath)) { return @('BRAK WZORCA - uruchom: Kontrola_COD.ps1 -ZapiszWzorzec') }
$wzorzec = [IO.File]::ReadAllText($wzorzecPath) | ConvertFrom-Json
$wynik = New-Object System.Collections.Generic.List[string]

# v4: urzadzenie audio z wzorca -> docelowe identyfikatory w ustawieniach gry (s.1.0.cod26.txt)
$audioCel = New-Object System.Collections.Generic.List[object]
$audioNazwa = if ($wzorzec.audio -and $wzorzec.audio.urzadzenie) { [string]$wzorzec.audio.urzadzenie } else { '' }
if ($audioNazwa) {
    $uw = Get-UrzadzenieAudio 'Render' $audioNazwa; $um = Get-UrzadzenieAudio 'Capture' $audioNazwa
    if ($uw) { $audioCel.Add([pscustomobject]@{ k = 'SoundOutputDevice@0'; v = $uw.id; opis = "wyjscie dzwieku -> $($uw.opis)" }); $audioCel.Add([pscustomobject]@{ k = 'VoiceOutputDevice@0'; v = $uw.id; opis = "wyjscie czatu glosowego -> $($uw.opis)" }) }
    else { $wynik.Add("UWAGA: dzwiek - nie widze urzadzenia '$audioNazwa' (sluchawki / odbiornik niepodlaczone?) - wyjscie dzwieku w grze bez zmian") }
    if ($um) { $audioCel.Add([pscustomobject]@{ k = 'SoundInputDevice@0'; v = $um.id; opis = "mikrofon -> $($um.opis)" }) }
    else { $wynik.Add("UWAGA: dzwiek - nie widze mikrofonu '$audioNazwa' - mikrofon w grze bez zmian") }
    # v5: domyslny mikrofon Windows (programy ustawione na "domyslny", np. Discord) = ten sam mikrofon
    if ($um -and $wzorzec.audio.domyslnyMikrofonWindows) {
        if (Get-Natywne) {
            $dom = @(0, 2 | ForEach-Object { [CodKontrolaNat]::Domyslne(1, $_).ToLower() })
            if (@($dom | Where-Object { $_ -ne $um.id }).Count) {
                $byl = ($dom | Where-Object { $_ -ne $um.id } | Select-Object -First 1); $bylOpis = $byl
                if ($byl -match '(\{[0-9a-f\-]{36}\})$') { try { $bylOpis = [string](Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Capture\$($matches[1])\Properties" -ErrorAction Stop).'{b3f8fa53-0004-438e-9003-51a46e139bfc},6' } catch {} }
                if (-not $bylOpis) { $bylOpis = 'brak' }
                if ($TylkoSprawdz) { $wynik.Add("Roznica (dzwiek): domyslny mikrofon Windows  $bylOpis (wzorzec: $($um.opis))") }
                else {
                    $kody = @(0, 1, 2 | ForEach-Object { [CodKontrolaNat]::UstawDomyslne($um.id, $_) })
                    if (@($kody | Where-Object { $_ -ne 0 }).Count) { $wynik.Add("UWAGA: dzwiek - nie udalo sie ustawic domyslnego mikrofonu Windows (kody: $($kody -join ',') $([CodKontrolaNat]::Blad))") }
                    else { $wynik.Add("Korekta (dzwiek): domyslny mikrofon Windows -> $($um.opis)  (bylo: $bylOpis)") }
                }
            }
        } else { $wynik.Add("UWAGA: dzwiek - brak dostepu do ustawien audio Windows ($script:natBlad)") }
    }
}

# v5: ustawienia sterownika NVIDIA - tylko odczyt i porownanie z wzorcem
if ($wzorzec.nvidia) {
    $nvT = $null; try { $nvT = Get-NvidiaTeraz } catch {}
    if (-not $nvT) { $wynik.Add("UWAGA: NVIDIA - nie udalo sie odczytac ustawien sterownika ($(if ($script:natOk) { [CodKontrolaNat]::Blad } else { $script:natBlad }))") }
    else {
        foreach ($w in $wzorzec.nvidia.PSObject.Properties) {
            if (-not $nvUst.Contains($w.Name)) { continue }
            $jest = [string]$nvT[$w.Name]; $chce = [string]$w.Value
            if ($jest -ne $chce) { $wynik.Add(("UWAGA: NVIDIA - {0}: {1} (wzorzec: {2}) - zmienione w sterowniku (aktualizacja?), popraw w Panelu sterowania NVIDIA" -f $nvUst[$w.Name].n, (Get-OpisNv $w.Name $jest), (Get-OpisNv $w.Name $chce))) }
        }
    }
}

# v11 (28.12.2026, COD Godmode 2.0.0): wartosci wpisane do gry przez Autopilota (autopilot.json: wgrze) nie sa zmiana uzytkownika
$apWgrze = @{}; try { $apP = Join-Path $PSScriptRoot 'autopilot.json'; if (Test-Path $apP) { foreach ($z in @(([IO.File]::ReadAllText($apP) | ConvertFrom-Json).wgrze)) { if ($z -and $z.k) { $apWgrze[[string]$z.k] = [string]$z.w } } } } catch {}

foreach ($p in $pliki.Keys) {
    $plik = $pliki[$p]
    $sekcja = $wzorzec.$p
    if (-not $sekcja) { continue }
    if (-not $plik -or -not (Test-Path $plik)) { $wynik.Add("UWAGA: brak pliku ($p) - gra odtworzy go przy starcie"); continue }
    $txt = [IO.File]::ReadAllText($plik)
    $nowy = $txt
    $pary = New-Object System.Collections.Generic.List[object]
    foreach ($w in $sekcja.PSObject.Properties) { $pary.Add([pscustomobject]@{ k = $w.Name; v = [string]$w.Value; opis = $null }) }
    if ($p -eq 'ustawienia') { foreach ($a in $audioCel) { $pary.Add($a) } }   # v4
    foreach ($w in $pary) {
        $k = $w.k; $chce = [string]$w.v
        $m = [regex]::Match($nowy, (Get-Wzor $k))
        if (-not $m.Success) { $wynik.Add("UWAGA: brak klucza $k ($p) - mogl zmienic nazwe po latce"); continue }
        $jest = $m.Groups[2].Value.Trim()
        if ($jest -ne $chce -and $TylkoSprawdz -and $p -eq 'ustawienia' -and $apWgrze.ContainsKey($k) -and $apWgrze[$k] -ceq $jest) { continue }   # v11: wariant wpisany przez Autopilota - stare ustawienie wroci samo przy starcie gry
        if ($jest -ne $chce -and $TylkoSprawdz) { $wynik.Add("Roznica ($p): $k  $jest (wzorzec: $chce)"); continue }
        if ($jest -ne $chce) {
            $re = New-Object System.Text.RegularExpressions.Regex((Get-Wzor $k))
            $nowy = $re.Replace($nowy, [System.Text.RegularExpressions.MatchEvaluator]{ param($x) $x.Groups[1].Value + $chce + $x.Groups[3].Value }, 1)
            if ($w.opis) { $wynik.Add("Korekta (dzwiek): $k  $($w.opis)  (bylo: $jest)") } else { $wynik.Add("Korekta ($p): $k  $jest -> $chce") }
        }
    }
    if ($nowy -ne $txt) {
        Copy-Item $plik "$plik.przed_kontrola" -Force
        [IO.File]::WriteAllText($plik, $nowy, $enc)
    }
}
if ($wynik.Count -eq 0) { $wynik.Add('OK: wszystkie ustawienia zgodne z wzorcem') }
return $wynik
