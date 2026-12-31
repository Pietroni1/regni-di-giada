"""Un orecchio artificiale: qui i suoni non si ascoltano, ma un riconoscitore può dire a che cosa somigliano.

  python3 tools/suoni/orecchio.py --prepara              la prima volta: scarica il modello (4 MB) e il suo motore
  python3 tools/suoni/orecchio.py [nome …]               che cosa ci sente, dal più sicuro (percentuali)
  python3 tools/suoni/orecchio.py --da CARTELLA …        su file in un'altra cartella
  python3 tools/suoni/orecchio.py --attesi [nome …]      confronta con ciò che ogni suono **dovrebbe** sembrare (`sembra` in genera.py)

È YAMNet, un modello pubblico di Google che distingue 521 suoni (fruscio, tonfo, tuono, passi, fuoco, campana…). Sbaglia volentieri
con i suoni inventati (una magia non esiste in natura), ma quando un lupo gli sembra una sirena, sembra una sirena anche a noi.
Non dice se un suono è **bello**: per quello serve l'autore. Il modello sta in ~/.cache/regni/orecchio, non nel progetto."""
import os
import subprocess
import sys
import urllib.request
import zipfile

CASA = os.path.expanduser('~/.cache/regni/orecchio')
MODELLO = 'https://storage.googleapis.com/mediapipe-models/audio_classifier/yamnet/float32/1/yamnet.tflite'
QUI = os.path.dirname(os.path.abspath(__file__))
SUONI = os.path.normpath(os.path.join(QUI, '..', '..', 'godot', 'suoni'))
PITONE = os.path.join(CASA, 'venv', 'bin', 'python')


def prepara():
    os.makedirs(CASA, exist_ok=True)
    if not os.path.exists(CASA + '/yamnet.tflite'):
        urllib.request.urlretrieve(MODELLO, CASA + '/yamnet.tflite')
    if not os.path.exists(PITONE):
        subprocess.run([sys.executable, '-m', 'venv', CASA + '/venv'], check=True)
        subprocess.run([PITONE, '-m', 'pip', '-q', 'install', 'ai-edge-litert', 'numpy'], check=True)
    print('pronto:', CASA)


class Orecchio:
    def __init__(self):
        import numpy as np
        from ai_edge_litert.interpreter import Interpreter
        self.np = np
        z = zipfile.ZipFile(CASA + '/yamnet.tflite')                 # l'elenco delle categorie sta dentro al modello
        self.categorie = z.read(z.namelist()[0]).decode().splitlines()
        self.io = Interpreter(model_path=CASA + '/yamnet.tflite', num_threads=1)
        self.io.allocate_tensors()
        self.entra, self.esce = self.io.get_input_details()[0], self.io.get_output_details()[0]

    def leggi(self, percorso):
        d = subprocess.run(['ffmpeg', '-nostdin', '-loglevel', 'error', '-i', percorso, '-ac', '1', '-ar', '16000', '-f', 'f32le', '-'], capture_output=True, check=True).stdout
        return self.np.frombuffer(d, '<f4').copy()

    def senti(self, x, lungo=False):
        """Quanto ogni categoria è sicura (0-1). Finestre di un secondo, con un po' di silenzio attorno come nel gioco: conta quella
        più sicura; per gli anelli (`lungo`) la media, perché un fondo deve sembrare sé stesso sempre."""
        np = self.np
        x = x / max(np.abs(x).max(), 1e-9) * 0.5
        n = int(self.entra['shape'][0])
        y = x if lungo and len(x) > n else np.concatenate([np.zeros(1600), x, np.zeros(1600)])
        y = np.pad(y, (0, max(0, n - len(y)))).astype(np.float32)
        p = []
        for i in range(0, len(y) - n + 1, n // 2):
            self.io.set_tensor(self.entra['index'], y[i:i + n])
            self.io.invoke()
            p.append(self.io.get_tensor(self.esce['index']).reshape(-1).copy())
        return np.mean(p, axis=0) if lungo else np.max(p, axis=0)

    def dice(self, v, quante=6, minimo=0.03):
        o = self.np.argsort(-v)[:quante]
        return ' · '.join(f'{self.categorie[i]} {v[i] * 100:.0f}' for i in o if v[i] >= minimo) or '(niente di sicuro)'

    def in_fila(self, voci, quando):
        """Più suoni uno dopo l'altro (`quando` cade ognuno, in secondi), a turno: i passi si riconoscono camminando, non da uno solo."""
        y = self.np.zeros(int((max(quando) + 0.5) * 16000))
        for i, q in enumerate(quando):
            x = voci[i % len(voci)]
            a = int(q * 16000)
            y[a:a + len(x)] += x[:len(y) - a]
        return y

    def sicuro(self, v, nomi):
        """La categoria più sicura fra quelle il cui nome comincia per una di queste parole: (nome, quanto). «Wind=» vuole proprio quel
        nome: senza l'uguale varrebbero anche gli strumenti a fiato (Wind instrument) e il disturbo di un microfono."""
        def va(n, p):
            return n.lower() == p[:-1].lower() if p.endswith('=') else n.lower().startswith(p.lower())
        c = [(v[i], n) for i, n in enumerate(self.categorie) if any(va(n, p) for p in nomi)]
        if not c:
            raise ValueError(f'nessuna categoria comincia per {nomi}')
        q, n = max(c)
        return n, float(q)


def main():
    arg = sys.argv[1:]
    if '--prepara' in arg:
        return prepara()
    try:
        import ai_edge_litert  # noqa: F401
    except ImportError:
        if not os.path.exists(PITONE):
            sys.exit('manca il riconoscitore: python3 tools/suoni/orecchio.py --prepara')
        os.execv(PITONE, [PITONE, os.path.abspath(__file__), *arg])
    da = SUONI
    if '--da' in arg:
        i = arg.index('--da')
        da = arg[i + 1]
        del arg[i:i + 2]
    attesi = '--attesi' in arg
    arg = [a for a in arg if a != '--attesi']
    sys.path.insert(0, QUI)
    import genera
    voci = genera.TUTTI
    nomi = arg or [n for n in voci if not attesi or voci[n].get('sembra')]
    o = Orecchio()
    bene = 0
    for nome in nomi:
        v = voci.get(nome, {})
        file = os.path.join(da, v.get('cartella', '') if da == SUONI else '', nome + '.ogg')
        x = o.leggi(file)
        if v.get('fila'):
            fratelli = [file.replace(nome, nome[:-1] + str(k)) for k in range(1, 6)]
            x = o.in_fila([x] + [o.leggi(f) for f in fratelli if f != file and os.path.exists(f)], v['fila'])
        s = o.senti(x, bool(v.get('anello')))
        if attesi:
            c, q = o.sicuro(s, v['sembra'])
            ok = q >= 0.12
            bene += ok
            print(f"{'  ' if ok else 'NO'} {nome:26s} {c} {q * 100:.0f}   |  {o.dice(s, 4)}")
        else:
            print(f'{nome:26s} {o.dice(s)}')
    if attesi:
        print(f'{bene} su {len(nomi)} sembrano quello che devono essere')


if __name__ == '__main__':
    main()
