#!/bin/bash
# classi.sh  → aggiunge all'elenco delle classi di Godot quelle appena scritte (class_name) in godot/script, e toglie quelle
# sparite. L'elenco lo rifà anche `importa.sh`, ma quello aspetta le foto in corso; questo è istantaneo.
cd "$(dirname "$0")/../.." || exit 1
python3 - <<'P'
import re, os, glob
f = 'godot/.godot/global_script_class_cache.cfg'
if not os.path.exists(f): raise SystemExit('manca ' + f + ': lanciare prima tools/banco/importa.sh')
s = open(f, encoding='utf-8').read()
voci = re.findall(r'\{[^{}]*\}', s)
note = {re.search(r'"path": "res://([^"]+)"', v).group(1): v for v in voci}
nuove = {}
for p in sorted(glob.glob('godot/script/*.gd')):
    t = open(p, encoding='utf-8').read(4000)
    c = re.search(r'^class_name (\w+)', t, re.M)
    if not c: continue
    b = re.search(r'^extends (\w+)', t, re.M)
    r = os.path.relpath(p, 'godot')
    nuove[r] = (c.group(1), b.group(1) if b else 'RefCounted')
campi = lambda v: dict(re.findall(r'"(\w+)": &?"?([^",\n]*)"?', v))
fuori, dentro = [], []
for r, v in note.items():
    if r.startswith('script/') and r not in nuove: fuori.append(r)
for r, (c, b) in nuove.items():
    if r not in note or ('"class": &"%s"' % c) not in note[r] or ('"base": &"%s"' % b) not in note[r]:
        m = voci[0]
        m = re.sub(r'"base": &"[^"]*"', '"base": &"%s"' % b, m); m = re.sub(r'"class": &"[^"]*"', '"class": &"%s"' % c, m)
        m = re.sub(r'"icon": "[^"]*"', '"icon": ""', m); m = re.sub(r'"path": "[^"]*"', '"path": "res://%s"' % r, m)
        note[r] = m; dentro.append(c)
for r in fuori: del note[r]
if fuori or dentro:
    open(f, 'w', encoding='utf-8').write('list=[' + ', '.join(note.values()) + ']\n')
print('classi nuove: %s · tolte: %s' % (' '.join(dentro) or 'nessuna', ' '.join(fuori) or 'nessuna'))
P
