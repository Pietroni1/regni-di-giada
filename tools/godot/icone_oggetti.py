"""Le icone dell'inventario, dai ritratti degli oggetti veri.

    tools/banco/scena.sh foto_icone icone                                        # fotografa tutti gli oggetti: $BANCO/foto/icone.png e .json
    python3 tools/godot/icone_oggetti.py $BANCO/foto/icone.png                  # scrive godot/texture/icone_oggetti.png e godot/dati/icone_oggetti.json
    tools/banco/importa.sh

I pezzi del Guardaroba (`scena.sh foto_icone pezzi --pezzi=1`) allo stesso modo: `icone_oggetti.py $BANCO/foto/pezzi.png godot/texture/icone_guardaroba.png godot/dati/icone_guardaroba.json`.

Ogni cella si rimpicciolisce a 128 punti e prende un contorno scuro e un'ombra sotto: a 40 punti, nella sua casella, è quello che la stacca. Le armi lunghe escono dalla cella (di falci
e bastoni si vede la cima): lì il manico si perde nel buio, sennò dentro la cornice sembrerebbe mozzato. In coda al foglio ci sono le caselle
(`tools/antico/caselle.py`): ferro e smalto, una per rarità, più quella vuota. Si rifà quando cambia una forma di `bottino.glb`, un'arma o la tabella di `oggetto_terra.gd`, e quando nasce un oggetto nuovo (senza, l'icona resta quella disegnata da codice).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

RADICE = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RADICE / 'tools/antico'))
from caselle import casella  # noqa: E402

LATO = 128
BORDO = (20, 14, 24)


def _sfuma(q, r=9.0):
    """Sfumatura gaussiana di `r` punti (quella di Pillow non accetta i numeri con la virgola)."""
    t = np.arange(-int(r * 3), int(r * 3) + 1)
    g = np.exp(-t * t / (2.0 * r * r))
    g /= g.sum()
    for asse in (0, 1):
        q = np.apply_along_axis(lambda v: np.convolve(np.pad(v, len(g) // 2, mode='edge'), g, 'valid'), asse, q)
    return q


def cella(im):
    """Un ritratto (RGBA, colore già moltiplicato per l'alfa agli orli) → la sua icona."""
    a = np.asarray(im, float) / 255.0
    pieno = a[..., 3:4]
    k = im.size[0] // LATO
    n = im.size[0] // k
    pre = a[..., :3] * np.where(pieno > 0.999, 1.0, 1.0)
    pre = pre[:n * k, :n * k].reshape(n, k, n, k, 3).mean((1, 3))
    alfa = pieno[:n * k, :n * k, 0].reshape(n, k, n, k).mean((1, 3))
    col = pre / np.maximum(alfa, 1e-3)[..., None]
    # il contrasto fra una parte e la sua vicina: dà corpo a quello che è tutto chiaro (il vello, la perla) o tutto scuro
    luce = col @ np.array([0.299, 0.587, 0.114])
    intorno = _sfuma(luce * alfa) / np.maximum(_sfuma(alfa), 0.02)
    voluta = np.clip(intorno * 0.93 + (luce - intorno) * 1.55, 0.015, 1.0)
    voluta = np.where(voluta > 0.72, 0.72 + (voluta - 0.72) * 0.72, voluta)          # i chiarissimi si trattengono: restano bianchi, ma con le pieghe
    col = np.clip(col * np.clip(voluta / np.maximum(luce, 0.02), 0.45, 1.7)[..., None], 0, 1)
    # un poco più contrasto, e i colori portati verso le terre: è roba usata, trovata in un mondo cupo
    luce = col @ np.array([0.299, 0.587, 0.114])
    col = luce[..., None] + (col - luce[..., None]) * 0.94
    col = np.clip(col, 0, 1)
    col = col * (1 - 0.22) + 0.22 * col * col * (3 - 2 * col)
    col = np.clip(col * np.array([1.0, 0.955, 0.89]), 0, 1)
    sagoma = Image.fromarray((alfa * 255).astype(np.uint8))
    orlo = np.asarray(sagoma.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.9)), float) / 255.0
    ombra = Image.new('L', sagoma.size)
    ombra.paste(sagoma, (2, 4))
    ombra = np.asarray(ombra.filter(ImageFilter.GaussianBlur(3.2)), float) / 255.0 * 0.62
    sotto = 1 - (1 - orlo * 0.94) * (1 - ombra)
    tot = alfa + sotto * (1 - alfa)
    fuori = (col * alfa[..., None] + np.array(BORDO) / 255.0 * (sotto * (1 - alfa))[..., None]) / np.maximum(tot, 1e-3)[..., None]
    fuori[tot < 0.004] = np.array(BORDO) / 255.0
    for lato in range(4):                    # chi esce da questo lato ci si perde dentro in un quinto di cella
        if (np.rot90(alfa, lato)[-1] > 0.35).sum() > 3:
            tot = tot * np.rot90(np.clip((n - 1 - np.arange(n)) / 26.0, 0, 1)[:, None] ** 1.2 * np.ones((1, n)), -lato)
    return Image.fromarray((np.dstack([fuori, tot]) * 255 + 0.5).astype(np.uint8), 'RGBA')


def main():
    foto = Path(sys.argv[1])
    dati = json.loads(foto.with_suffix('.json').read_text())
    im = Image.open(foto).convert('RGBA')
    la, co = int(dati['lato']), int(dati['colonne'])
    quante = max(int(v) for v in dati['celle'].values()) + 1
    righe = -(-(quante + (6 if len(sys.argv) < 3 else 0)) // co)
    out = Image.new('RGBA', (co * LATO, righe * LATO), BORDO + (0,))
    for q in range(quante):
        x, y = q % co, q // co
        out.paste(cella(im.crop((x * la, y * la, (x + 1) * la, (y + 1) * la))), (x * LATO, y * LATO))
    celle = {k: int(v) for k, v in dati['celle'].items()}
    for g in range(6 if len(sys.argv) < 3 else 0):          # le caselle, in coda: una per rarità e quella vuota (solo nel foglio degli oggetti)
        q = quante + g
        out.paste(casella(g), (q % co * LATO, q // co * LATO))
        celle[f'casella_{g}'] = q
    dove = Path(sys.argv[2]) if len(sys.argv) > 2 else RADICE / 'godot/texture/icone_oggetti.png'
    out.save(dove, optimize=True)
    js = Path(sys.argv[3]) if len(sys.argv) > 3 else RADICE / 'godot/dati/icone_oggetti.json'
    js.write_text(json.dumps({'lato': LATO, 'colonne': co, 'celle': celle}, separators=(',', ':')) + '\n')
    print(f'{quante} icone, {out.size[0]}×{out.size[1]}, {dove.stat().st_size / 1e6:.2f} MB')


if __name__ == '__main__':
    main()
