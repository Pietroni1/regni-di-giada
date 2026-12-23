"""Genera i suoni del gioco in godot/suoni (Ogg Vorbis). Tutto originale, sintetizzato da qui: nessun file di terzi.

  python3 tools/suoni/genera.py                    tutti (circa un minuto e mezzo)
  python3 tools/suoni/genera.py vento ui_dado      solo questi
  python3 tools/suoni/genera.py --in CARTELLA …    in un'altra cartella (per provare)

Servono numpy e ffmpeg. Stesso codice, stesso file: i numeri casuali hanno il seme preso dal nome del suono.
Poi: `python3 tools/suoni/controlla.py --immagini CARTELLA` per misurarli e `tools/banco/importa.sh` per Godot."""
import os
import sys
import time

import numpy as np

import mondo
import sintesi as S
import soglia
import tema

QUI = os.path.dirname(os.path.abspath(__file__))
SUONI_GODOT = os.path.normpath(os.path.join(QUI, '..', '..', 'godot', 'suoni'))

# nome → chi lo fa, qualità Vorbis, se è un anello
SUONI = {
    'tema_soglia': {'fa': tema.genera, 'q': 6, 'anello': True, 'titolo': tema.TITOLO},
    'ambiente_soglia': {'fa': soglia.lago, 'q': 5, 'anello': True},
    'varco': {'fa': soglia.varco, 'q': 6},
    'ui_tocco': {'fa': soglia.ui_tocco, 'q': 6},
    'ui_scelta': {'fa': soglia.ui_scelta, 'q': 6},
    'ui_conferma': {'fa': soglia.ui_conferma, 'q': 6},
    'ui_indietro': {'fa': soglia.ui_indietro, 'q': 6},
    'ui_nega': {'fa': soglia.ui_nega, 'q': 6},
    'ui_dado': {'fa': soglia.ui_dado, 'q': 6},
    'vento': {'fa': mondo.vento, 'q': 4, 'anello': True},
    'pioggia': {'fa': mondo.pioggia, 'q': 4, 'anello': True},
    'grilli': {'fa': mondo.grilli, 'q': 4, 'anello': True},
    'fuoco': {'fa': mondo.fuoco, 'q': 5, 'anello': True},
    'campanelle': {'fa': mondo.campanelle, 'q': 5, 'anello': True},
    'sotterraneo': {'fa': mondo.sotterraneo, 'q': 4, 'anello': True},
    'fornace': {'fa': mondo.fornace, 'q': 4, 'anello': True},
    'goccia': {'fa': mondo.goccia, 'q': 5},
    'martello': {'fa': mondo.martello, 'q': 5},
    'lamento': {'fa': mondo.lamento, 'q': 5},
    'gufo': {'fa': mondo.gufo, 'q': 5},
    'lupo': {'fa': mondo.lupo, 'q': 5},
    'campana': {'fa': mondo.campana, 'q': 5},
}


def inizio_quieto(x, sr, finestra=0.12):
    """Gira l'anello perché cominci nel punto più quieto: la giunta è già esatta, ma lì la compressione non ha nulla da sbagliare."""
    k = int(finestra * sr)
    e = np.concatenate([(x ** 2).sum(axis=0), (x[:, :k] ** 2).sum(axis=0)])
    s = np.concatenate([[0.0], np.cumsum(e)])
    i = int(np.argmin(s[k:k + x.shape[1]] - s[:x.shape[1]])) + k // 2
    return np.roll(x, -i, axis=1)


def genera(nome, cartella=SUONI_GODOT):
    voce = SUONI[nome]
    x, sr = voce['fa']()
    x = np.atleast_2d(x)
    if voce.get('anello') and nome != 'tema_soglia':
        x = inizio_quieto(x, sr)
    percorso = os.path.join(cartella, nome + '.ogg')
    S.scrivi_ogg(percorso, x, sr, voce['q'], voce.get('titolo'))
    return percorso


def main():
    arg = sys.argv[1:]
    cartella = SUONI_GODOT
    if '--in' in arg:
        i = arg.index('--in')
        cartella = os.path.abspath(arg[i + 1])
        del arg[i:i + 2]
    ignoti = [a for a in arg if a not in SUONI]
    if ignoti:
        sys.exit('non conosco: ' + ', '.join(ignoti) + '\nci sono: ' + ', '.join(SUONI))
    for nome in arg or SUONI:
        t = time.time()
        p = genera(nome, cartella)
        print(f'{nome:18s} {os.path.getsize(p) / 1024:7.0f} kB   ({time.time() - t:.1f} s)', flush=True)


if __name__ == '__main__':
    main()
