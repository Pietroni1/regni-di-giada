"""Cerca una voce nuova per creature.json, provando a migliaia: si parte da voci che somigliano a quella che si vuole, le si fa mutare e si
tengono quelle che l'orecchio artificiale riconosce meglio; alla fine tre versioni diverse fra loro. Le voci di creature.json sono nate così.

  P=~/.cache/regni/orecchio/venv/bin/python                                                 (la prima volta: orecchio.py --prepara)
  $P tools/suoni/cerca_voci.py lince_attacca --come tigre_attacca,scimmia_attacca --durata 0.3,0.5 --si "Roaring cats=1.5,Cat=1" --no "Dog=1,Vehicle=1"
  … --scrivi                          la mette in creature.json (poi va in VOCI di creature.py e in VOCE di suoni_creature.gd)
  … --giri 8 --figli 150              cerca più a lungo (di suo due minuti)

`--come` vuole nomi di creature.json: anche una pietra o un'armatura (fatte a strati), non solo gole. Le categorie del riconoscitore si
leggono con `orecchio.py`: valgono i primi caratteri del nome, il numero è quanto contano. Non dice se una voce è bella: quello lo dice chi ascolta."""
import copy
import json
import os
import sys
import time

import numpy as np

import creature as C
import orecchio
from materia import finisci, mono, vera
from sintesi import SR

# Quello che non deve sembrare nessuna creatura
MAI = {k: 1.0 for k in ('Fart', 'Burping', 'Cowbell', 'Boing', 'Toot', 'Typ', 'Toilet', 'Quack', 'Car alarm', 'Ringtone', 'Vehicle horn', 'Siren', 'Music', 'Theremin', 'Baby cry', 'Speech', 'Hiccup')}
# Le registrazioni che hanno dato qualcosa di buono
FONTI = ('misc_crow', 'misc_burp', 'perc_door', 'guit_e_slide', 'gs_dog_bark', 'gs_car_stop', 'gs_scream', 'gs_laugh', 'gs_doorcreak', 'b_58', 'b_78', 'b_79')
# Fin dove può andare ogni numero: chi manca cambia in proporzione
LIMITI = {'da': (0, 0.9), 'q1': (0.05, 0.7), 'tiene': (0.15, 0.85), 'ruv': (0, 1.2), 'incerta': (0, 0.06), 'basso': (0, 0.9), 'soffio': (0, 3), 'sq': (0.1, 0.7), 'sat': (0, 4), 'storto': (0, 0.12),
          'k0': (0.12, 4), 'k1': (0.12, 4), 'k2': (0.1, 3.5), 'k': (0.15, 4), 'kf': (0.15, 4), 'g0': (15, 60), 'volte': (1, 7), 'db': (-22, 2), 't0': (0, 0.6)}
FERMI = ('src', 'scuro', 'alto', 'strati')


def muta(rng, p, forte, fonti, durata):
    q = copy.deepcopy(p)
    a_strati = 'strati' in q
    for r in ([q] + q['strati']) if a_strati else [q]:
        for c, v in r.items():
            if c in FERMI or not isinstance(v, (int, float)) or rng.random() > 0.5 or (a_strati and c == 'basso'):
                continue
            a, b = durata if c in ('d', 'D') and r is q else LIMITI.get(c, (0, 1e9))
            v = v + rng.normal(0, 0.12 * forte) * (b - a) if c in LIMITI and c[0] != 'k' and c != 'g0' else v * np.exp(rng.normal(0, 0.16 * forte))
            r[c] = float(np.clip(v, a, b))
        if 'src' in r and rng.random() < 0.06 * forte:
            r['src'] = fonti[int(rng.integers(len(fonti)))]
    return q


def diverse(a, b):
    """Quanto due combinazioni suonano diverse."""
    if 'strati' in a and 'strati' in b:
        return 0.5 * len({s['src'] for s in a['strati']} ^ {s['src'] for s in b['strati']}) + sum(abs(np.log(s['k'] / z['k'])) for s, z in zip(a['strati'], b['strati'])) / 2
    if 'k1' not in a or 'k1' not in b:
        return 1.0
    return (a['src'] != b['src']) + 1.2 * abs(a['da'] - b['da']) + abs(np.log(a['k1'] / b['k1'])) + 0.7 * abs(np.log(a['d'] / b['d']))


def cerca(nome, partenze, fonti, durata, bene, male, giri=6, figli=110, versioni=3, seme=1):
    o = orecchio.Orecchio()
    quali = [(np.array([n.lower().startswith(k.lower()) for n in o.categorie]), w) for k, w in [*bene.items(), *((k, -w) for k, w in {**MAI, **male}.items())]]
    rng, t0 = np.random.default_rng(seme), time.time()

    def giudica(p, s):
        x = mono(finisci(C.fai(np.random.default_rng(s), p), -20))
        n, m = len(x), int(len(x) * 16000 / SR)
        v = o.senti((np.fft.irfft(np.fft.rfft(x)[:m // 2 + 1], m) * m / n).astype(np.float32))
        voto = sum(w * v[i].max() for i, w in quali if i.any())
        if 'k1' in p and 'volte' not in p:                                                # più di un giro e un terzo della registrazione: si sente che gira
            voto -= 1.5 * max(0, p['d'] * (p['k0'] * p['q1'] + p['k1'] + p['k2'] * (1 - p['q1'])) / 2 / (len(vera(p['src'])[0]) / SR) - 1.35)
        return float(voto), v

    gente = [(giudica(p, 1)[0], p) for p in partenze]
    for g in range(giri):
        gente.sort(key=lambda a: -a[0])
        padri = []
        for w, p in gente:                                                                # famiglie diverse, non dieci fratelli
            if all(diverse(p, q) > 0.2 for q in padri):
                padri.append(p)
            if len(padri) >= 12:
                break
        for j in range(figli):
            p = muta(rng, padri[int(rng.integers(len(padri)))], 1.0 - 0.6 * g / giri, fonti, durata)
            gente.append((giudica(p, 1000 * g + j)[0], p))
    gente.sort(key=lambda a: -a[0])
    scelti = []
    for w, p in gente[:60]:
        prove = [giudica(p, 50000 + s) for s in range(4)]                                 # deve riuscire sempre, non una volta sola
        scelti.append((np.mean([a for a, _ in prove]) + min(a for a, _ in prove), p, prove[0][1]))
    scelti.sort(key=lambda a: -a[0])
    fine = []
    for w, p, v in scelti:
        if all(diverse(p, q) > 0.3 for _, q, _ in fine):
            fine.append((w, p, v))
        if len(fine) == versioni:
            break
    print(f'{nome}  ({time.time() - t0:.0f} s)')
    for w, p, v in fine:
        print(f'  {w / 2:5.2f}  {o.dice(v, 5)}')
    return [p for _, p, _ in fine]


def tondo(v):
    return float(f'{v:.3g}') if isinstance(v, float) else {k: tondo(w) for k, w in v.items()} if isinstance(v, dict) else [tondo(w) for w in v] if isinstance(v, list) else v


def main():
    arg = sys.argv[1:]

    def prendi(nome, senza):
        return arg[arg.index(nome) + 1] if nome in arg else senza
    if len(arg) < 3 or '--come' not in arg:
        sys.exit(__doc__)
    nome = arg[0]
    pesi = lambda t: {k.strip(): float(v or 1) for k, _, v in (c.partition('=') for c in t.split(',') if c.strip())}
    partenze = [p for n in prendi('--come', '').split(',') for p in C.TROVATE[n]]
    fonti = [f for f in prendi('--fonti', '').split(',') if f] or sorted({*FONTI, *(s['src'] for p in partenze for s in p.get('strati', [p]))} if 'strati' not in partenze[0] else {s['src'] for p in partenze for s in p['strati']})
    durata = tuple(float(v) for v in prendi('--durata', '0.3,0.9').split(','))
    trovate = cerca(nome, partenze, fonti, durata, pesi(prendi('--si', '')), pesi(prendi('--no', '')), int(prendi('--giri', 6)), int(prendi('--figli', 110)))
    if '--scrivi' in arg:
        C.TROVATE[nome] = [tondo(p) for p in trovate]
        with open(os.path.join(C.QUI, 'creature.json'), 'w', encoding='utf-8') as f:
            f.write('{\n' + ',\n'.join(f'"{k}": [\n ' + ',\n '.join(json.dumps(p, ensure_ascii=False, separators=(',', ':')) for p in v) + ']' for k, v in sorted(C.TROVATE.items())) + '\n}\n')
        print('scritta in creature.json')


if __name__ == '__main__':
    main()
