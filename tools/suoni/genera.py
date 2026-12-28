"""Genera i suoni e le musiche del gioco in godot/suoni (Ogg Vorbis).

  python3 tools/suoni/genera.py                    i suoni e il tema della soglia (circa un minuto e mezzo)
  python3 tools/suoni/genera.py lotta              i suoni del combattimento, in godot/suoni/lotta (mezzo minuto)
  python3 tools/suoni/genera.py cadenza            gli strumenti della Cadenza, anche questi in godot/suoni/lotta (un minuto)
  python3 tools/suoni/genera.py creature           voci delle creature, passi, oggetti, in godot/suoni/creature (un minuto)
  python3 tools/suoni/genera.py musiche            tutte le musiche del mondo e i momenti (circa un quarto d'ora)
  python3 tools/suoni/genera.py lontane            solo quelle dei posti lontani, delle Prove e dell'Arena (una decina di minuti)
  python3 tools/suoni/genera.py vento boss         solo questi
  python3 tools/suoni/genera.py --in CARTELLA …    in un'altra cartella (per provare)

Servono numpy e ffmpeg; per le musiche del mondo (brani.py, brani_lontani.py) anche fluidsynth e la raccolta libera di strumenti: vedi orchestra.py;
per il combattimento e le creature (lotta.py, creature.py) anche le registrazioni libere di sonic-pi-samples e Fluid R3: vedi materia.py.
Le musiche una alla volta: usano già quattro processi da 1-2 GB l'uno (`QUANTI=2` ne usa due); due generatori insieme si fanno chiudere.
Stesso codice, stesso file: i numeri casuali hanno il seme preso dal nome del suono.
Poi: `python3 tools/suoni/controlla.py --immagini CARTELLA` per misurarli e `tools/banco/importa.sh` per Godot."""
import os
import sys
import time

import numpy as np

import brani
import brani_lontani
import cadenza
import creature
import lotta
import mondo
import orchestra
import sintesi as S
import soglia
import tema

QUI = os.path.dirname(os.path.abspath(__file__))
SUONI_GODOT = os.path.normpath(os.path.join(QUI, '..', '..', 'godot', 'suoni'))

# nome → chi lo fa, qualità Vorbis, se è un anello, che cosa deve sembrare (vedi orecchio.py)
SUONI = {
    'tema_soglia': {'fa': tema.genera, 'q': 6, 'anello': True, 'fermo': True, 'titolo': tema.TITOLO},
    'ambiente_soglia': {'fa': soglia.lago, 'q': 5, 'anello': True},
    'varco': {'fa': soglia.varco, 'q': 6},
    'ui_tocco': {'fa': soglia.ui_tocco, 'q': 6},
    'ui_scelta': {'fa': soglia.ui_scelta, 'q': 6},
    'ui_conferma': {'fa': soglia.ui_conferma, 'q': 6},
    'ui_indietro': {'fa': soglia.ui_indietro, 'q': 6},
    'ui_nega': {'fa': soglia.ui_nega, 'q': 6},
    'ui_dado': {'fa': soglia.ui_dado, 'q': 6},
    'vento': {'fa': mondo.vento, 'q': 4, 'anello': True, 'sembra': ('Wind=', 'Wind noise')},
    'pioggia': {'fa': mondo.pioggia, 'q': 4, 'anello': True, 'sembra': ('Rain=', 'Rain on')},
    'grilli': {'fa': mondo.grilli, 'q': 4, 'anello': True, 'sembra': ('Cricket', 'Insect')},
    'fuoco': {'fa': mondo.fuoco, 'q': 5, 'anello': True, 'sembra': ('Fire=', 'Crackle')},
    'campanelle': {'fa': mondo.campanelle, 'q': 5, 'anello': True},
    'canto': {'fa': mondo.canto, 'q': 4, 'anello': True, 'sembra': ('Flute=', 'Wind instrument, woodwind instrument')},
    'ossa': {'fa': mondo.ossa, 'q': 4, 'anello': True, 'sembra': ('Wind=', 'Whistle')},
    'loti': {'fa': mondo.loti, 'q': 4, 'anello': True, 'sembra': ('Singing bowl=', 'Chime')},
    'sotterraneo': {'fa': mondo.sotterraneo, 'q': 4, 'anello': True, 'sembra': ('Wind=', 'Rumble')},
    'fornace': {'fa': mondo.fornace, 'q': 4, 'anello': True, 'sembra': ('Fire=', 'Crackle')},
    'goccia': {'fa': mondo.goccia, 'q': 5, 'sembra': ('Drip', 'Plop', 'Water=')},
    'incudine': {'fa': mondo.incudine, 'q': 5, 'sembra': ('Hammer', 'Clang', 'Ding')},
    'lamento': {'fa': mondo.lamento, 'q': 5},
    'gufo': {'fa': mondo.gufo, 'q': 5, 'sembra': ('Owl', 'Hoot')},
    'lupo': {'fa': mondo.lupo, 'q': 5, 'sembra': ('Howl', 'Canidae')},
    'campana': {'fa': mondo.campana, 'q': 5},
}
MUSICHE = {n: {'fa': (lambda f=f: orchestra.genera(f())), 'q': 5, 'brano': f, 'anello': f().giro, 'fermo': True}
           for n, f in (brani.BRANI | brani_lontani.BRANI).items()}

LOTTA = lotta.RICETTE                                                 # stessa forma, con in più la sottocartella e che cosa devono sembrare
CREATURE = creature.RICETTE
CADENZA = cadenza.RICETTE
TUTTI = SUONI | MUSICHE | LOTTA | CREATURE | CADENZA


def inizio_quieto(x, sr, finestra=0.12):
    """Gira l'anello perché cominci nel punto più quieto: la giunta è già esatta, ma lì la compressione non ha nulla da sbagliare."""
    k = int(finestra * sr)
    e = np.concatenate([(x ** 2).sum(axis=0), (x[:, :k] ** 2).sum(axis=0)])
    s = np.concatenate([[0.0], np.cumsum(e)])
    i = int(np.argmin(s[k:k + x.shape[1]] - s[:x.shape[1]])) + k // 2
    return np.roll(x, -i, axis=1)


def genera(nome, cartella=SUONI_GODOT):
    voce = TUTTI[nome]
    x, sr = voce['fa']()
    x = np.atleast_2d(x)
    if voce.get('anello') and not voce.get('fermo'):               # le musiche cominciano dove dice la partitura
        x = inizio_quieto(x, sr)
    percorso = os.path.join(cartella, voce.get('cartella', ''), nome + '.ogg')
    os.makedirs(os.path.dirname(percorso), exist_ok=True)
    S.scrivi_ogg(percorso, x, sr, voce['q'], voce['brano']().titolo if 'brano' in voce else voce.get('titolo'))
    return percorso


def main():
    arg = sys.argv[1:]
    cartella = SUONI_GODOT
    if '--in' in arg:
        i = arg.index('--in')
        cartella = os.path.abspath(arg[i + 1])
        del arg[i:i + 2]
    if 'musiche' in arg:
        arg = [a for a in arg if a != 'musiche'] + list(MUSICHE)
    for gruppo, dentro in (('lontane', brani_lontani.BRANI), ('lotta', LOTTA), ('cadenza', CADENZA), ('creature', CREATURE)):
        if gruppo in arg:
            arg = [a for a in arg if a != gruppo] + list(dentro)
    ignoti = [a for a in arg if a not in TUTTI]
    if ignoti:
        sys.exit('non conosco: ' + ', '.join(ignoti) + '\nci sono: ' + ', '.join([*SUONI, 'musiche', 'lontane', *MUSICHE, 'lotta', *LOTTA, 'cadenza', *CADENZA, 'creature', *CREATURE]))
    corti = [a for a in arg if 'cartella' in TUTTI[a]]
    if corti:                                                         # tanti file da pochi centesimi di secondo: quattro alla volta
        from concurrent.futures import ProcessPoolExecutor
        t = time.time()
        with ProcessPoolExecutor(int(os.environ.get('QUANTI', 4))) as e:
            peso = sum(os.path.getsize(p) for p in e.map(genera, corti, [cartella] * len(corti)))
        print(f'{len(corti)} suoni di lotta e creature, {peso / 1024:.0f} kB   ({time.time() - t:.1f} s)', flush=True)
        arg = [a for a in arg if a not in corti]
        if not arg:
            return
    for nome in arg or SUONI:
        t = time.time()
        p = genera(nome, cartella)
        print(f'{nome:18s} {os.path.getsize(p) / 1024:7.0f} kB   ({time.time() - t:.1f} s)', flush=True)


if __name__ == '__main__':
    main()
