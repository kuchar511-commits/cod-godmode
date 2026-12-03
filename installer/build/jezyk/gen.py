import json, re, importlib.util, sys
spec = importlib.util.spec_from_file_location('s', '/home/claude/gm/i18n/slownik.py'); s = importlib.util.module_from_spec(spec); spec.loader.exec_module(s)
wz = []
for p, r in s.WZ:
    if '(?i)' in p: p = '(?i)' + p.replace('(?i)', '')
    re.compile(p.replace('(?i)', ''))   # składnia
    wz.append([p, r])
fr = sorted(([a, b] for a, b in s.FR), key=lambda x: -len(x[0]))
dane = {'dok': [[k, v] for k, v in s.DOK.items()], 'wz': wz, 'fr': fr}
js = json.dumps(dane, ensure_ascii=False, indent=0)
assert "\n'@" not in js
core = open('/home/claude/gm/i18n/jezyk_core.ps1', encoding='utf-8').read()
core = core.replace("if ($null -eq $script:TrZbieraj) { $script:TrZbieraj = $false }", "if ($null -eq $script:TrZbieraj) { $script:TrZbieraj = ($env:COD_TR_ZBIERAJ -eq '1') }   # testy: zbieranie tekstów bez tłumaczenia")
out = core.rstrip('\n') + "\n\n# --- słownik EN (generowany z i18n/slownik.py; wzorce: składnia wspólna dla .NET i JavaScript) ---\n$script:TrDaneEN = @'\n" + js + "\n'@\n"
open('/home/claude/gm/work/Jezyk_COD.ps1', 'wb').write(b'\xef\xbb\xbf' + out.replace('\n', '\r\n').encode('utf-8'))
print('dok', len(s.DOK), 'wz', len(wz), 'fr', len(fr))
