# Generuje 03_Skrypty_i_narzedzia/Jezyk_COD.ps1 = jezyk_core.ps1 + słownik (slownik.py). Uruchom: python gen.py
import json, re, importlib.util, sys, os
D = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('s', os.path.join(D, 'slownik.py')); s = importlib.util.module_from_spec(spec); spec.loader.exec_module(s)
wz = []
for p, r in s.WZ:
    if '(?i)' in p: p = '(?i)' + p.replace('(?i)', '')
    re.compile(p.replace('(?i)', ''))   # składnia
    wz.append([p, r])
fr = sorted(([a, b] for a, b in s.FR), key=lambda x: -len(x[0]))
dane = {'dok': [[k, v] for k, v in s.DOK.items()], 'wz': wz, 'fr': fr}
js = json.dumps(dane, ensure_ascii=False, indent=0)
assert "\n'@" not in js
core = open(os.path.join(D, 'jezyk_core.ps1'), encoding='utf-8').read()
core = core.replace("if ($null -eq $script:TrZbieraj) { $script:TrZbieraj = $false }", "if ($null -eq $script:TrZbieraj) { $script:TrZbieraj = ($env:COD_TR_ZBIERAJ -eq '1') }   # testy: zbieranie tekstów bez tłumaczenia")
out = core.rstrip('\n') + "\n\n# --- słownik EN (generowany z i18n/slownik.py; wzorce: składnia wspólna dla .NET i JavaScript) ---\n$script:TrDaneEN = @'\n" + js + "\n'@\n"
open(os.path.join(D, '..', '..', '..', '..', '03_Skrypty_i_narzedzia', 'Jezyk_COD.ps1'), 'wb').write(b'\xef\xbb\xbf' + out.replace('\n', '\r\n').encode('utf-8'))
print('dok', len(s.DOK), 'wz', len(wz), 'fr', len(fr))
