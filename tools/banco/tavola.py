#!/usr/bin/env python3
# Tavola di confronto con le etichette: python3 tools/banco/tavola.py uscita.png colonne scala immagine[:etichetta] …
import sys
from PIL import Image, ImageDraw, ImageFont
usc, col, sc = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
voci = [a.split(':', 1) if ':' in a else [a, ''] for a in sys.argv[4:]]
imm = [Image.open(v[0]).convert('RGB') for v in voci]
w, h = int(imm[0].width * sc), int(imm[0].height * sc)
righe = (len(imm) + col - 1) // col
tav = Image.new('RGB', (col * w + (col + 1) * 6, righe * h + (righe + 1) * 6), (18, 18, 22))
try:
    font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', max(14, int(h / 22)))
except Exception:
    font = ImageFont.load_default()
d = ImageDraw.Draw(tav)
for i, (im, v) in enumerate(zip(imm, voci)):
    x, y = 6 + (i % col) * (w + 6), 6 + (i // col) * (h + 6)
    tav.paste(im.resize((w, h), Image.LANCZOS), (x, y))
    if v[1]:
        box = d.textbbox((0, 0), v[1], font=font)
        d.rectangle([x, y, x + box[2] + 16, y + box[3] + 12], fill=(0, 0, 0))
        d.text((x + 8, y + 4), v[1], fill=(255, 235, 170), font=font)
tav.save(usc)
