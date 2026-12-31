#!/usr/bin/env python3
"""Guardare e montare le riprese.
  riprese.py strisce uscita.jpg film.mp4 [film.mp4 …]     i fotogrammi in fila, col tempo scritto sopra, un film sotto l'altro   (OGNI=0.42 COLONNE=6 LARGO=330)
  riprese.py monta uscita.mp4 elenco.txt                  un pezzo per riga, «film|da|a|Nome|che cosa si guarda», con le due scritte in basso; in fondo, se si vuole, «|zoom|cx|cy»: stretto
                                                          attorno a (cx, cy) da 0 a 1 (dalla visuale di chi gioca l'azione è piccola; 1.4 basta). SCRITTE=2.5: le scritte restano solo i primi due secondi e mezzo
  riprese.py quadro uscita.jpg elenco.txt                 una foto per riga, «film o foto|secondi|cx|cy|zoom|Nome|riga», stretta attorno a (cx, cy) da 0 a 1   (COLONNE=3 LARGO=640 ALTO=400)
Negli elenchi le righe vuote e quelle che cominciano con # non contano, e un film che manca si salta."""
import os, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFont

FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/font/testo_grassetto.ttf')
ARANCIO, ff = (255, 180, 90), ['ffmpeg', '-nostdin', '-y', '-loglevel', 'error']
num = lambda nome, se_no: float(os.environ.get(nome, se_no))


def elenco(f):
    voci = [r.rstrip('\n').split('|') for r in open(f, encoding='utf-8') if r.strip() and not r.startswith('#')]
    for v in voci:
        if not os.path.exists(v[0]): print('manca', v[0])
    return [v for v in voci if os.path.exists(v[0])]


def strisce(esce, film):
    ogni, col, w = num('OGNI', 0.42), int(num('COLONNE', 6)), int(num('LARGO', 330)); fogli = []
    for f in film:
        d = tempfile.mkdtemp(); subprocess.run(['ffmpeg', '-nostdin', '-loglevel', 'error', '-i', f, '-vf', f'fps=1/{ogni},scale={w}:-1', d + '/%03d.png'], check=True)
        im = [Image.open(os.path.join(d, x)).convert('RGB') for x in sorted(os.listdir(d))]; h = im[0].height
        t = Image.new('RGB', (w * col, h * -(-len(im) // col))); q = ImageDraw.Draw(t)
        for k, i in enumerate(im):
            t.paste(i, (k % col * w, k // col * h)); q.text((k % col * w + 4, k // col * h + 3), '%.2f' % ((k + 0.5) * ogni), fill=(255, 240, 150))
        fogli.append(t)
    tutto = Image.new('RGB', (w * col, sum(t.height + 6 for t in fogli)), (120, 60, 10)); y = 0
    for t in fogli: tutto.paste(t, (0, y)); y += t.height + 6
    tutto.save(esce, quality=88); print(esce, tutto.size)


def misure(f):
    return map(int, subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries', 'stream=width,height', '-of', 'csv=p=0:s=x', f], capture_output=True, text=True).stdout.strip().split('x'))


def monta(esce, voci):
    slega = lambda t: t.replace('fi', 'f\u200ci').replace('fl', 'f\u200cl').replace('ff', 'f\u200cf')          # ffmpeg fonde «fi» in un segno solo, che poi non disegna: «Un filo» diventava «Un lo»
    scritta = lambda t: slega(t).replace('\\', '\\\\').replace(':', '\\:').replace("'", '’').replace('%', '\\%')
    tmp = tempfile.mkdtemp(); pezzi = []
    for i, (f, da, a, nome, riga, *stretta) in enumerate(voci):
        dur = float(a) - float(da); n = f'{tmp}/{i}.mp4'; pezzi.append(n); k = list(misure(f))[1] / 720          # le scritte sono misurate sui 720p
        fine = min(dur, num('SCRITTE', dur))
        vf = [f"drawtext=fontfile={FONT}:text='{scritta(t)}':fontsize={round(mis * k)}:fontcolor={c}:borderw={max(2, round(4 * k))}:bordercolor=black@0.85:x=(w-text_w)/2:y=h-{round(y * k)}:alpha='max(0,min(1,min(t/0.25,({fine}-t)/0.3)))'"
              for t, mis, y, c in ((nome, 38, 104 if stretta else 206, '0xFFB45A'), (riga, 24, 54 if stretta else 156, 'white'))]          # stretto, la barra delle tecniche è fuori: le scritte scendono
        if stretta:
            z, cx, cy = (float(q) for q in (stretta + ['0.5', '0.5'])[:3]); w, h = misure(f)
            lw, lh = int(w / z) // 2 * 2, int(h / z) // 2 * 2; vf.insert(0, f'crop={lw}:{lh}:{int(min(max(0, cx * w - lw / 2), w - lw))}:{int(min(max(0, cy * h - lh / 2), h - lh))},scale={w}:{h}:flags=lanczos')
        vf += ['fade=t=in:st=0:d=0.18', f'fade=t=out:st={dur - 0.22:.2f}:d=0.22']
        subprocess.run(ff + ['-ss', da, '-t', str(dur), '-i', f, '-vf', ','.join(vf), '-af', f'afade=t=in:d=0.1,afade=t=out:st={dur - 0.25:.2f}:d=0.25',
                             '-c:v', 'libx264', '-crf', os.environ.get('CRF', '23'), '-preset', 'slow', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k', '-ar', '48000', n], check=True)
    open(f'{tmp}/l.txt', 'w').write(''.join(f"file '{n}'\n" for n in pezzi))
    subprocess.run(ff + ['-f', 'concat', '-safe', '0', '-i', f'{tmp}/l.txt', '-c', 'copy', '-movflags', '+faststart', esce], check=True)
    print(esce, f'{len(pezzi)} pezzi', round(os.path.getsize(esce) / 1e6, 1), 'MB')


def quadro(esce, voci):
    col, L, A, m = int(num('COLONNE', 3)), int(num('LARGO', 640)), int(num('ALTO', 400)), 6
    f1, f2 = ImageFont.truetype(FONT, 27), ImageFont.truetype(FONT, 17); tmp = tempfile.mkdtemp()
    q = Image.new('RGB', (col * (L + m) + m, -(-len(voci) // col) * (A + m) + m), (14, 12, 16))
    velo = Image.new('L', (1, A)); velo.putdata([int(max(0, (y - A * 0.70) / (A * 0.30)) * 205) for y in range(A)]); velo = velo.resize((L, A))
    for i, (f, s, cx, cy, zoom, nome, riga) in enumerate(voci):
        p = f
        if f.endswith('.mp4'): p = f'{tmp}/{i}.png'; subprocess.run(ff + ['-ss', s, '-i', f, '-frames:v', '1', p], check=True)
        im = Image.open(p).convert('RGB'); w, h = im.size; lw = w / float(zoom); lh = lw * A / L
        x0, y0 = min(max(0, float(cx) * w - lw / 2), w - lw), min(max(0, float(cy) * h - lh / 2), h - lh)
        im = im.crop((int(x0), int(y0), int(x0 + lw), int(y0 + lh))).resize((L, A), Image.LANCZOS)
        im.paste(Image.new('RGB', (L, A), (8, 6, 10)), (0, 0), velo); d = ImageDraw.Draw(im)
        d.text((14, A - 56), nome, font=f1, fill=ARANCIO, stroke_width=2, stroke_fill=(0, 0, 0)); d.text((14, A - 25), riga, font=f2, fill=(240, 236, 228), stroke_width=1, stroke_fill=(0, 0, 0))
        q.paste(im, (m + i % col * (L + m), m + i // col * (A + m)))
    q.save(esce, quality=91); print(esce, q.size)


che, esce, resto = sys.argv[1], sys.argv[2], sys.argv[3:]
if che == 'strisce': strisce(esce, resto)
else: {'monta': monta, 'quadro': quadro}[che](esce, elenco(resto[0]))
