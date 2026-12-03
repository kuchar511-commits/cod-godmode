# COD_goodmode – uprawnienia do pomiaru klatek (PresentMon bez administratora wymaga grupy „Performance Log Users”, SID S-1-5-32-559)
#   -Sprawdz        : kod 0 = konto ma uprawnienia teraz; 2 = dodane, potrzebne ponowne logowanie; 1 = brak
#   -Dodaj -Konto X : (jako administrator) dodaje konto X do grupy; kod 0 = OK
param([switch]$Sprawdz, [switch]$Dodaj, [string]$Konto)
$sid = 'S-1-5-32-559'
try { $grupa = (New-Object Security.Principal.SecurityIdentifier($sid)).Translate([Security.Principal.NTAccount]).Value.Split('\')[-1] } catch { exit 1 }
if ($Sprawdz) {
    if (([Security.Principal.WindowsIdentity]::GetCurrent().Groups | ForEach-Object { $_.Value }) -contains $sid) { exit 0 }
    $czlonkowie = @(& net.exe localgroup "$grupa" 2>$null | ForEach-Object { $_.Trim() })
    $ja = "$env:USERDOMAIN\$env:USERNAME"
    if ($czlonkowie -contains $ja -or $czlonkowie -contains $env:USERNAME) { exit 2 }
    exit 1
}
if ($Dodaj -and $Konto) {
    & net.exe localgroup "$grupa" "$Konto" /add *> $null
    if ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 2) { exit 0 }   # 2 = konto już jest w grupie
    exit $LASTEXITCODE
}
exit 1
