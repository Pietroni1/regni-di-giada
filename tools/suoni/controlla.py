"""Controlla i suoni di godot/suoni: qui non si ascolta, si misura e si guarda.

  python3 tools/suoni/controlla.py [nome …] [--da CARTELLA] [--immagini CARTELLA] [--intonazione]
  python3 tools/suoni/controlla.py --da godot/suoni/lotta          i suoni del combattimento (che cosa sembrano: orecchio.py)

Per ogni file: durata, canali, frequenza, peso, intensità percepita e picco vero (con ffmpeg), e per gli anelli la giunta:
  · scatto  = salto fra l'ultimo e il primo campione, in rapporto ai salti normali del suono (sotto 1 non si sente);
  · livello = differenza in dB fra gli ultimi e i primi 50 millesimi, in rapporto a quanto il suono cambia di suo;
  · acuti   = quanti dB emergono sopra i 2 kHz proprio lì, rispetto al resto del suono (uno schiocco è tutto acuti: sotto
              zero non si distingue).
`--immagini` disegna forma d'onda e spettrogramma (per gli anelli anche la giunta, col file messo due volte di fila).
`--intonazione` misura una per una le note del tema contro la scala: alla fonte (ogni strumento da solo, asciutto) e nel
brano finito, dove le note vicine e il riverbero spostano un poco la lettura."""
import os
import re
import subprocess
import sys

import numpy as np

import sintesi as S

QUI = os.path.dirname(os.path.abspath(__file__))
SUONI = os.path.normpath(os.path.join(QUI, '..', '..', 'godot', 'suoni'))


# ------------------------------------------------------------------ misure
def con_ffmpeg(percorso):
    """(LUFS integrati, massimo su 0,4 s, picco vero in dB) secondo ffmpeg."""
    o = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', percorso, '-af', 'ebur128=peak=true', '-f', 'null', '-'],
                       capture_output=True, text=True).stderr
    m = [float(v) for v in re.findall(r' M:\s*(-?[\d.]+)', o)]
    fondo = o[o.rfind('Summary:'):]
    i = re.search(r'I:\s+(-?[\d.]+|-inf|nan) LUFS', fondo)
    p = re.search(r'Peak:\s+(-?[\d.]+|-inf) dBFS', fondo)
    return float(i[1]) if i else float('nan'), max(m) if m else float('nan'), float(p[1]) if p else float('nan')


def giunta(x, sr, intensita):
    """Scatto, livello e acuti alla giunta di un anello (vedi in testa al file)."""
    n = x.shape[1]
    salti = np.abs(np.diff(x, axis=1))
    scatto = float((np.abs(x[:, 0] - x[:, -1]) / np.maximum(np.quantile(salti, 0.995, axis=1), 1e-9)).max())
    k = int(0.05 * sr)

    def pezzo(i, m):
        return np.take(x, np.arange(i, i + m), axis=1, mode='wrap')

    def forza(i):
        return S.in_db(np.sqrt((pezzo(i, k) ** 2).mean()) + 1e-7)
    altrove = [abs(forza(i + k) - forza(i)) for i in np.linspace(0, n - 2 * k - 1, 200).astype(int)]
    livello = float(forza(0) - forza(n - k))

    m = 1024
    w, sopra = np.hanning(m), np.fft.rfftfreq(m, 1.0 / sr) > 2000

    def acuti(i):
        s = np.abs(np.fft.rfft(pezzo(i - m // 2, m) * w, axis=1)) ** 2
        return 10 * np.log10(s[:, sopra].sum(axis=1).max() * 2 / w.sum() ** 2 + 1e-16)
    normali = np.quantile([acuti(i) for i in np.linspace(m, n - m, 300).astype(int)], 0.95)
    return scatto, livello, float(np.quantile(altrove, 0.95)), float(acuti(n) - max(normali, intensita - 50.0))


def nota(x, sr, attesa, largo=100.0):
    """Quanti centesimi si scosta da `attesa` Hz ciò che suona lì attorno, e quanto emerge (dB sopra il vicinato). Si prende
    il baricentro dell'energia, non il picco: col vibrato le righe ai lati superano quella in mezzo."""
    n = len(x)
    m = max(1 << 19, S.fft_comoda(n * 4))
    s = np.abs(np.fft.rfft(x * np.blackman(n), m))
    f = np.fft.rfftfreq(m, 1.0 / sr)
    k = np.flatnonzero((f > attesa * 2 ** (-largo / 1200)) & (f < attesa * 2 ** (largo / 1200)))
    e = np.where(s[k] > s[k].max() * 0.12, s[k] ** 2, 0.0)
    return 1200.0 * np.log2((f[k] * e).sum() / e.sum() / attesa), float(S.in_db(s[k].max()) - S.in_db(np.median(s[k])))


# ------------------------------------------------------------------ immagini
def _tavola():
    """Colori dal buio alla luce (blu notte → viola → rosa → oro → bianco)."""
    punti = np.array([[8, 8, 22], [40, 28, 92], [118, 40, 128], [214, 72, 104], [250, 158, 72], [255, 244, 190]], dtype=float)
    u = np.linspace(0, 1, 256) * (len(punti) - 1)
    i = np.minimum(u.astype(int), len(punti) - 2)
    return (punti[i] + (punti[i + 1] - punti[i]) * (u - i)[:, None]).astype(np.uint8)


def disegna(percorso, x, sr, titolo, larga=1500, da=30.0, a=None, segni=(), minimo=-100.0):
    """Forma d'onda (un canale sopra l'altro) e spettrogramma con le ottave in verticale. `segni` = [(secondi, testo)]."""
    from PIL import Image, ImageDraw, ImageFont
    a = a or min(16000.0, sr / 2)
    alta_onda, alta_spettro, orlo = 90, 420, 52
    canali = x.shape[0]
    alta = 26 + alta_onda * canali + 8 + alta_spettro + 24
    im = Image.new('RGB', (larga + orlo + 8, alta), (14, 14, 26))
    d = ImageDraw.Draw(im)
    f = ImageFont.load_default()
    durata = x.shape[1] / sr
    d.text((6, 6), f'{titolo}   {durata:.2f} s   {sr} Hz   {canali} can.   picco {S.in_db(np.abs(x).max()):.1f} dB', fill=(235, 230, 210), font=f)
    limiti = np.linspace(0, x.shape[1], larga + 1).astype(int)
    for c in range(canali):
        y0 = 26 + alta_onda * c + alta_onda // 2
        d.line([(orlo, y0), (orlo + larga, y0)], fill=(50, 52, 80))
        for i in range(larga):
            p = x[c, limiti[i]:max(limiti[i + 1], limiti[i] + 1)]
            d.line([(orlo + i, y0 - p.max() * alta_onda * 0.48), (orlo + i, y0 - p.min() * alta_onda * 0.48)], fill=(120, 200, 190))
            r = np.sqrt((p ** 2).mean()) * alta_onda * 0.48
            d.line([(orlo + i, y0 - r), (orlo + i, y0 + r)], fill=(210, 245, 225))
    # spettrogramma: finestra lunga in basso, corta in alto (così si leggono sia le note sia gli attacchi)
    mono = x.mean(axis=0)
    freq = np.geomspace(da, a, alta_spettro)
    quadro = np.zeros((alta_spettro, larga))
    centri = (np.arange(larga) + 0.5) * x.shape[1] / larga
    for m, f0, f1 in ((16384, 0, 260), (8192, 260, 900), (4096, 900, 3000), (2048, 3000, 1e9)):
        righe = np.flatnonzero((freq >= f0) & (freq < f1))
        if len(righe) == 0:
            continue
        m = int(m * sr / 44100) // 2 * 2
        w = np.hanning(m)
        px = np.pad(mono, m)
        idx = (centri.astype(int) + m - m // 2)[:, None] + np.arange(m)[None]
        for s in range(0, larga, 256):
            sp = np.abs(np.fft.rfft(px[idx[s:s + 256]] * w, axis=1)) / (m * 0.25)
            pos = freq[righe] * m / sr
            i = np.minimum(pos.astype(int), sp.shape[1] - 2)
            fr = pos - i
            quadro[righe, s:s + 256] = (sp[:, i] * (1 - fr) + sp[:, i + 1] * fr).T
    v = np.clip((S.in_db(quadro) - minimo) / (-18.0 - minimo), 0, 1)
    img = Image.fromarray(_tavola()[(v[::-1] * 255).astype(int)], 'RGB')
    y1 = 26 + alta_onda * canali + 8
    im.paste(img, (orlo, y1))

    def riga(fz):
        return y1 + alta_spettro - 1 - int(np.log(fz / da) / np.log(a / da) * (alta_spettro - 1))
    for fz in (50, 100, 200, 500, 1000, 2000, 5000, 10000):
        if da < fz < a:
            d.line([(orlo - 5, riga(fz)), (orlo, riga(fz))], fill=(200, 200, 200))
            d.text((4, riga(fz) - 5), f'{fz}' if fz < 1000 else f'{fz // 1000}k', fill=(200, 200, 200), font=f)
    passo = next(p for p in (0.05, 0.1, 0.2, 0.5, 1, 2, 5, 10) if durata / p <= 24)
    for i in range(int(durata / passo) + 1):
        q = orlo + int(i * passo / durata * larga)
        d.line([(q, y1 + alta_spettro), (q, y1 + alta_spettro + 4)], fill=(200, 200, 200))
        d.text((q - 8, y1 + alta_spettro + 7), f'{i * passo:g}', fill=(200, 200, 200), font=f)
    for q, testo in segni:
        q = orlo + int(q / durata * larga)
        d.line([(q, 26), (q, y1 + alta_spettro)], fill=(255, 235, 120))
        d.text((q + 3, 27), testo, fill=(255, 235, 120), font=f)
    os.makedirs(os.path.dirname(os.path.abspath(percorso)), exist_ok=True)
    im.save(percorso)


def disegna_giunta(percorso, x, sr, titolo, secondi=1.5):
    """Gli ultimi e i primi istanti attaccati, come li sente chi gioca quando l'anello ricomincia."""
    k = min(int(secondi * sr), x.shape[1] // 2)
    disegna(percorso, np.concatenate([x[:, -k:], x[:, :k]], axis=1), sr, titolo + ' (la giunta è in mezzo)', larga=1200, segni=[(k / sr, 'giunta')])


# ------------------------------------------------------------------ intonazione del tema
def intonazione_tema(x, sr):
    """Le note del tema, una per una: [(strumento, battuta, battito, nota, scarto alla fonte, scarto nel brano)] in centesimi.
    Si guarda dove la partitura dice che la nota sta ferma (dopo lo scivolo, dopo l'attacco)."""
    import tema as T
    parti = {k: v.mean(axis=0) for k, v in T.suona().items()}
    voci = [('cetra', 'canto', v) for v in T.CANTO] + [('bassi', 'bassi', v) for v in T.BASSI]
    voci += [('flauto', 'eco' if f is T.FLAUTO[-1] else 'flauto', v) for f in T.FLAUTO for v in f]
    voci += [(m, 'giada', (b, q, n, 3, fo)) for b, q, n, fo, m in T.RINTOCCHI]
    brano = x.mean(axis=0)
    righe = []
    for chi, parte, v in voci:
        b, q, n, dur = v[:4]
        modo = v[5] if len(v) > 5 and isinstance(v[5], str) else ''
        t0, t1 = T.istante(b, q), T.istante(b, q + dur)
        da = t0 + (0.08 if '~' not in modo else (0.32 if S.hz(modo.split('~')[0]) < S.hz(n) else (1.75 if 'lenta' in modo else 1.0)))
        if chi == 'flauto':
            da = t0 + 0.16
        a = min(t1 - 0.03, da + 1.6)
        if a - da < 0.16:                                   # le due notine prima del giuramento
            righe.append((chi, b, q, n, None, None))
            continue

        def scarto(y, ritardo, sr):
            c, emerge = nota(y[np.arange(int((da + ritardo) * sr), int((a + ritardo) * sr)) % len(y)], sr, S.hz(n), 45.0)
            return c if emerge > 6 else None
        righe.append((chi, b, q, n, scarto(parti[parte], 0.0, S.SR), scarto(brano, T.ATTESA, sr)))
    return righe


# ------------------------------------------------------------------ comando
def main():
    arg = sys.argv[1:]

    def prendi(nome, base=None):
        if nome in arg:
            i = arg.index(nome)
            v = arg[i + 1]
            del arg[i:i + 2]
            return v
        return base
    da, imm = prendi('--da', SUONI), prendi('--immagini')
    intona = '--intonazione' in arg
    nomi = [a for a in arg if not a.startswith('--')] or sorted(f[:-4] for f in os.listdir(da) if f.endswith('.ogg'))
    import genera
    print(f'{"":18s}{"durata":>8s} {"can.":>4s} {"Hz":>6s} {"kB":>6s} {"LUFS":>7s} {"max0,4s":>8s} {"picco":>6s}   giunta: scatto  livello (altrove)   acuti')
    peso = 0
    for nome in nomi:
        p = os.path.join(da, nome + '.ogg')
        x, sr = S.leggi(p)
        i, m, k = con_ffmpeg(p)
        if x.shape[1] < 0.45 * sr:                          # troppo corto per ffmpeg: si misura qui
            i = m = S.lufs(x, sr)
        kb = os.path.getsize(p) / 1024
        peso += kb
        riga = f'{nome:18s}{x.shape[1] / sr:8.2f} {x.shape[0]:4d} {sr:6d} {kb:6.0f} {i:7.1f} {m:8.1f} {k:6.1f}'
        anello = genera.TUTTI.get(nome, {}).get('anello')
        if anello:
            s, l, alt, t = giunta(x, sr, i)
            riga += f'           {s:6.2f}  {l:+5.1f} dB ({alt:4.1f} dB)  {t:+5.0f} dB'
        print(riga)
        if imm:
            disegna(os.path.join(imm, nome + '.png'), x, sr, nome)
            if anello:
                disegna_giunta(os.path.join(imm, nome + '_giunta.png'), x, sr, nome)
        if intona and nome == 'tema_soglia':
            righe = intonazione_tema(x, sr)
            print('    centesimi di semitono fuori dalla nota: alla fonte / nel brano')
            for chi, b, q, n, fonte, brano in righe:
                print(f'    {chi:7s} batt. {b:2d} [{q:g}] {n:5s} ' + ' / '.join('  — ' if v is None else f'{v:+5.1f}' for v in (fonte, brano)))
            for dove, i in (('alla fonte', 4), ('nel brano', 5)):
                v = np.abs([r[i] for r in righe if r[i] is not None])
                print(f'    {dove}: {len(v)} note su {len(righe)}, scarto medio {v.mean():.1f}, massimo {v.max():.1f}; entro 5 centesimi {(v <= 5).sum()}')
    print(f'in tutto {peso / 1024:.2f} MB')


if __name__ == '__main__':
    main()
