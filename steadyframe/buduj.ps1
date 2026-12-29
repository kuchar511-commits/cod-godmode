# Builds Steadyframe with the C# compiler that ships with Windows (.NET Framework 4.8), to %TEMP%\steadyframe
param([switch]$Wydanie)   # -Wydanie: copies the program files for the installer to instalator\program
$csc = "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe"; $w = "$env:TEMP\steadyframe"; New-Item -ItemType Directory -Force $w | Out-Null
$o = '/nologo', '/utf8output', '/codepage:65001', '/langversion:5', '/optimize+', '/warn:4'
& $csc $o /target:library /r:System.IO.Compression.dll "/resource:$PSScriptRoot\src\Steadyframe.Core\slownik_en.json,slownik_en.json" "/resource:$PSScriptRoot\src\Steadyframe.Core\raport.html,raport.html" "/resource:$PSScriptRoot\src\Steadyframe.Core\widzet.ini,widzet.ini" "/resource:$PSScriptRoot\src\Steadyframe.Core\widzet_nazwa.png,widzet_nazwa.png" "/out:$w\Steadyframe.Core.dll" "$PSScriptRoot\src\Steadyframe.Core\*.cs"; if ($LASTEXITCODE) { exit 1 }
$wpf = "$(Split-Path $csc)\WPF"; $rw = "/r:$wpf\PresentationCore.dll", "/r:$wpf\PresentationFramework.dll", "/r:$wpf\WindowsBase.dll", '/r:System.Xaml.dll'
& $csc $o /target:library $rw "/r:$w\Steadyframe.Core.dll" "/resource:$PSScriptRoot\src\Steadyframe.Okna\ustawienia.xaml,ustawienia.xaml" "/out:$w\Steadyframe.Okna.dll" "$PSScriptRoot\src\Steadyframe.Okna\*.cs"; if ($LASTEXITCODE) { exit 1 }
$rf = '/r:System.Windows.Forms.dll', '/r:System.Drawing.dll', "/r:$wpf\WindowsFormsIntegration.dll"
& $csc $o /target:winexe "/win32icon:$PSScriptRoot\ikony\steadyframe.ico" $rw $rf "/r:$w\Steadyframe.Core.dll" "/r:$w\Steadyframe.Okna.dll" "/out:$w\Steadyframe.exe" "$PSScriptRoot\src\Steadyframe\*.cs"; if ($LASTEXITCODE) { exit 1 }

if ($Wydanie) {
    $p = "$PSScriptRoot\instalator\program"; New-Item -ItemType Directory -Force $p | Out-Null; Copy-Item "$w\Steadyframe.exe", "$w\Steadyframe.Core.dll", "$w\Steadyframe.Okna.dll" $p -Force; Copy-Item "$PSScriptRoot\ikony\steadyframe.ico" "$PSScriptRoot\instalator\gfx\steadyframe.ico" -Force
    "instalator\program gotowy (dołóż PresentMon-2.6.0-x64.exe i grpcurl.exe), potem: makensis instalator\Steadyframe.nsi"; exit 0
}
"zbudowane: $w"
