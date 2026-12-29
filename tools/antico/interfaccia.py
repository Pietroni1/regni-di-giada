# La pietra dei pannelli dell'interfaccia nello stile antico: ardesia battuta, a grigi, che si moltiplica per il colore del pannello (Stile.d_riempi). Poco contrasto: sopra ci si legge.
#   python tools/antico/interfaccia.py        (serve numpy: va bene il python dentro Blender)
# Scrive godot/texture/antico/pannello.png e grana.png (128 x 128, si ripetono).
import os
import numpy as np
import dipingi as D

if __name__ == '__main__':
    D.rng = np.random.default_rng(77)
    q = D.Quadro('grigio', 8.0)
    D.conci(q, [64, 64], [1, 1], 1.4, 3.0, 0.8, vari=0.4)
    D.crepe(q, 9, 46, 0.8)
    im = q.finisci(0.8, 1.5, 1.9)[..., :3].astype(float).mean(-1)
    im = im / im.mean()
    im = np.clip(0.80 + (im - 1.0) * 0.42, 0.42, 1.0)
    im = np.round(im * 20) / 20
    g = (im * 255).astype(np.uint8)
    D.png(os.path.join(D.FUORI, 'pannello.png'), np.dstack([g, g, g]))
    # la grana di ciò che nel mondo era a tinta liscia (Antico.grana): più forte, a schegge
    D.rng = np.random.default_rng(78)
    q = D.Quadro('grigio', 8.0)
    q.h += np.kron(D.nube(16, 4), np.ones((D.S, D.S))) * 2.4
    D.crepe(q, 26, 30, 0.9)
    D.colature(q, 22, lunghe=50)
    im = q.finisci(1.0, 1.9, 2.2)[..., :3].astype(float).mean(-1)
    im = np.round(np.clip(0.74 + (im / im.mean() - 1.0) * 0.80, 0.22, 1.0) * 12) / 12
    k = (im * 255).astype(np.uint8)
    D.png(os.path.join(D.FUORI, 'grana.png'), np.dstack([k, k, k]))
    print('pannello', g.min(), g.mean(), g.max(), 'grana', k.min(), k.mean(), k.max())
