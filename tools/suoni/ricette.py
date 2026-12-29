"""Le ricette dei suoni di lotta (tabelle di godot/script/suoni_lotta.gd) suonate fuori dal gioco, come le mescola lui.

  python3 tools/suoni/ricette.py [tecnica …]             quanto è forte ognuna, contro quanto dovrebbe per il suo ruolo
  python3 tools/suoni/ricette.py --suona CARTELLA […]    in più, un .wav per tecnica (col colpo a segno su un nemico di carne)
  python3 tools/suoni/ricette.py --orecchio […]          in più, che cosa ci sente l'orecchio artificiale (vedi orecchio.py)
  python3 tools/suoni/ricette.py --correggi […]          sposta i dB nelle tabelle finché ogni tecnica è forte quanto il suo ruolo

I ruoli contano più dei gusti: un colpo base che copre un finale confonde. Le misure sono LUFS sul 0,4 s più forte, con «Colpi e
tecniche» al volume di partenza (0,8), prima del volume generale. Combaciano entro 1 dB con quello che il gioco registra davvero
(copione `nastro`, vedi note/suoni.md)."""
import ast, json, os, re, subprocess, sys
import numpy as np
import sintesi as S

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.join(QUI, '..', '..')
SR = 44100
# Attacco normale −20,5; poi a salire. Le Supreme qui sono solo il colpo finale: con le spade, i draghi e le lance di mezzo fanno −11.
GIUSTO = {'auto': -20.5, 'quieta': -17.5, 'base': -16.5, 'aura': -16.0, 'medio': -15.0, 'mossa': -15.0, 'finale quieto': -15.0, 'potente': -13.5, 'risveglio': -13.0, 'suprema': -12.5}
CANALE = 20 * np.log10(0.8)                          # il volume di partenza del canale Effetti
PIENO = 13.0                                         # fin dove un suono di chi gioca resta pieno (suoni.gd, peso 2)


def tabelle():
    """Le costanti di suoni_lotta.gd, lette dal file: sono dizionari e liste come quelli di Python."""
    testo = open(os.path.join(RADICE, 'godot/script/suoni_lotta.gd'), encoding='utf-8').read()
    fuori = {}
    for m in re.finditer(r'^const (\w+) := (\{.*?\})(?:[ \t]*#[^\n]*)?$', testo, re.M | re.S):
        corpo = re.sub(r'(?m)(^|\s)#[^\n]*', ' ', m[2])
        try:
            fuori[m[1]] = ast.literal_eval(corpo)
        except (ValueError, SyntaxError):
            pass
    return fuori


def tecniche():
    codice = "import {SKILLS} from './shared/data.js'; console.log(JSON.stringify(SKILLS))"
    return json.loads(subprocess.run(['node', '--input-type=module', '-e', codice], cwd=RADICE, capture_output=True, text=True, check=True).stdout)


_file = {}


def presa(nome, rng):
    """Una versione a caso di un suono, mono."""
    if nome not in _file:
        d = os.path.join(RADICE, 'godot/suoni/lotta')
        trovati = sorted(f for f in os.listdir(d) if re.fullmatch(re.escape(nome) + r'(_\d+)?\.ogg', f))
        assert trovati, f'manca il suono «{nome}»'
        _file[nome] = []
        for f in trovati:
            # (i canali si leggono come sono: «-ac 2» di ffmpeg toglierebbe 3 dB ai file mono, che il gioco invece manda interi in tutte e due le casse)
            via = os.path.join(d, f)
            canali = int(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'stream=channels', '-of', 'csv=p=0', via], capture_output=True, text=True, check=True).stdout.strip().strip(','))
            dati = subprocess.run(['ffmpeg', '-v', 'error', '-i', via, '-f', 'f32le', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
            x = np.frombuffer(dati, dtype='<f4').reshape(-1, canali).astype(float).T
            _file[nome].append(np.repeat(x, 2, axis=0) if canali == 1 else x)
    return _file[nome][rng.integers(len(_file[nome]))]


class Banco:
    """Un pezzo di silenzio in cui si mettono i suoni, come fa SuoniLotta._metti."""
    def __init__(self, culmine, durata=6.0, seme=1):
        self.y = np.zeros((2, int(durata * SR)))
        self.culmine = culmine
        self.rng = np.random.default_rng(seme)

    def metti(self, fra, nome, volume, intonazione=1.0):
        x = presa(nome, self.rng)
        prima = self.culmine.get(nome, 0.0) / intonazione
        parte, da = max(0.0, fra - prima), max(0.0, prima - fra) * intonazione
        passi = np.arange(da * SR, x.shape[1] - 1, intonazione)
        i = int(parte * SR)
        n = min(len(passi), self.y.shape[1] - i)
        if n > 0:
            for c in range(2):
                self.y[c, i:i + n] += np.interp(passi[:n], np.arange(x.shape[1]), x[c]) * S.db(volume + CANALE)


def suona(id, sk, T, lontano=None, arco=False, carne=True, seme=1):
    """La tecnica intera: la sua ricetta e i colpi a segno (tre bersagli se è ad area)."""
    b = Banco(T['CULMINE'], seme=seme)
    ricetta = (T['CON_ARCO'].get(id) if arco else None) or T['TECNICHE'].get(id, [])
    distanza = lontano if lontano is not None else (12.0 if sk['cls'] == 'negromante' or arco else 2.4)
    spazio = min(0.0, 20 * np.log10(PIENO / max(distanza, 0.1)))
    for quando, nome, volume, dove, tono in ricetta:
        b.metti(quando, nome, volume + (spazio if dove != 'io' else 0.0), tono)
    a = (T['ARRIVO_ARCO'].get(id) if arco else None) or T['ARRIVO'].get(id)
    if a:
        arma = a[2] or T['ARMA'][{'lama': 'sword', 'ombra': 'bow' if arco else 'daggers', 'mietitore': 'fists', 'negromante': 'staff'}[sk['cls']]]
        fra = a[0] + (distanza / a[1] if a[1] else 0.0)
        quanti = 3 if 'radius' in sk else 1
        for onda in range(int(sk.get('waves', 1))):
            for k in range(quanti):
                q = fra + onda * float(sk.get('waveGap', 0.3)) + 0.045 * k
                if a[3] > -20.0:
                    b.metti(q, arma, a[3] - 5.0 * k + spazio)
                if not carne:
                    b.metti(q, 'su_legno', a[4] - 5.0 * k + spazio)
    return b.y


def suprema(id, sk, T, seme=1):
    """Le Supreme sono scritte in codice (SuoniLotta._suprema): qui se ne rifà il colpo finale con la sua carica."""
    b = Banco(T['CULMINE'], 8.0, seme)
    onde, passo = int(sk.get('waves', 4)), float(sk.get('waveGap', 0.3))
    if sk['cls'] == 'mietitore':
        onde = max(onde, 3)
    fine = {'lama': 0.30, 'ombra': 0.32, 'mietitore': 0.20, 'negromante': 0.35}[sk['cls']] + onde * passo
    b.metti(fine, 'suprema_carica', -3.0)
    b.metti(fine, 'suprema_' + sk['cls'], 0.0)
    return b.y


def ruolo(sk):
    if sk.get('sup'):
        return 'suprema'
    if sk['id'] in ('risveglio_drago', 'eclissi', 'luna_rossa', 'ora_morti'):
        return 'risveglio'
    if sk.get('type') == 'aura':
        return 'aura'
    ferisce = 'dmg' in sk
    if sk.get('ruolo') == 'potente':
        return 'potente' if ferisce else 'finale quieto'
    if sk.get('ruolo') == 'medio':
        return 'medio'
    if ferisce and not sk.get('offgcd') and sk.get('cd', 0) <= 3:
        return 'base'
    return 'mossa' if ferisce else 'quieta'


def forza_di(id, sk, T, arco):
    return float(np.mean([S.lufs(suona(id, sk, T, arco=arco, seme=s), SR, True)[1] for s in (1, 2, 3, 4)]))


def sposta(testo, tabella, id, di):
    """Aggiunge `di` dB alle voci di una tecnica in una tabella di suoni_lotta.gd (mezzo dB per volta)."""
    inizio = testo.index(f'const {tabella} := {{')
    fine = testo.index('\n}', inizio)
    m = re.compile(r'"' + id + r'": (\[\[.*?\]\]|\[[^\[\]]*\])', re.S).search(testo, inizio, fine)
    if not m:
        return testo
    num = r'(-?\d+\.\d+)'
    pari = lambda x: f'{round((float(x) + di) * 2) / 2:.1f}'
    if tabella.startswith('ARRIVO'):            # [quando, volo, suono, dB dell'arma, dB della materia]
        nuovo = re.sub(r'^(\[[^,]+,[^,]+,[^,]+, )' + num + ', ' + num, lambda k: k[1] + (pari(k[2]) if float(k[2]) > -20 else k[2]) + ', ' + pari(k[3]), m[1])
    else:                                       # [quando, suono, dB, dove, tono] …
        nuovo = re.sub(r'(\[[^,\[]+, "\w+", )' + num, lambda k: k[1] + pari(k[2]), m[1])
    return testo[:m.start(1)] + nuovo + testo[m.end(1):]


def correggi(voci):
    via = os.path.join(RADICE, 'godot/script/suoni_lotta.gd')
    for giro in range(3):
        T, tutte, mosse = tabelle(), tecniche(), 0
        testo = open(via, encoding='utf-8').read()
        for id, sk in tutte.items():
            sk['id'] = id
            r = ruolo(sk)
            if r in ('suprema', 'aura', 'risveglio') or (voci and id not in voci):
                continue
            for arco in ((False, True) if id in T['CON_ARCO'] else (False,)):
                di = GIUSTO[r] - forza_di(id, sk, T, arco)
                if abs(di) > 0.7:
                    mosse += 1
                    testo = sposta(testo, 'CON_ARCO' if arco else 'TECNICHE', id, di)
                    testo = sposta(testo, 'ARRIVO_ARCO' if arco else 'ARRIVO', id, di)
        open(via, 'w', encoding='utf-8').write(testo)
        print(f'giro {giro + 1}: {mosse} spostate')
        if not mosse:
            break


def main():
    voci = [a for a in sys.argv[1:] if not a.startswith('--')]
    if '--correggi' in sys.argv:
        correggi(voci)
    cartella = None
    if '--suona' in sys.argv:
        cartella = voci.pop(0)
        os.makedirs(cartella, exist_ok=True)
    orecchio = None
    if '--orecchio' in sys.argv:
        from orecchio import Orecchio
        orecchio = Orecchio()
    T, tutte = tabelle(), tecniche()
    storte = 0
    for id, sk in tutte.items():
        sk['id'] = id
        if voci and id not in voci:
            continue
        modi = [False]
        if sk['cls'] == 'ombra' and (id in T['CON_ARCO']):
            modi = [True] if sk.get('req') == 'bow' else [False, True]
        for arco in modi:
            r = ruolo(sk)
            if r == 'suprema':
                y = suprema(id, sk, T)
            elif r in ('aura', 'risveglio'):
                b = Banco(T['CULMINE'])
                b.metti(1.0, (T['AURE'] if r == 'aura' else T['RISVEGLI'])[id], 0.0 if r == 'aura' else 2.0)
                y = b.y
            else:
                y = suona(id, sk, T, arco=arco)
            forza = S.lufs(y, SR, True)[1] if r in ('suprema', 'aura', 'risveglio') else forza_di(id, sk, T, arco)
            manca = GIUSTO[r] - forza
            storta = abs(manca) > 1.6
            storte += storta
            riga = f"{sk['cls']:8s}{id + (' (arco)' if arco else ''):28s}{r:14s} {forza:6.1f}  giusto {GIUSTO[r]:6.1f}  {manca:+5.1f} {'<<' if storta else '  '}  picco {20 * np.log10(np.abs(y).max() + 1e-9):5.1f}"
            if orecchio is not None:
                x = S.filtra(y.mean(0), SR, ('basso', 7600, 0.7))
                x = np.interp(np.arange(int(len(x) * 16000 / SR)) * SR / 16000, np.arange(len(x)), x)
                riga += '   ' + str(orecchio.dice(orecchio.senti(x), 3))
            print(riga)
            if cartella:
                _wav(os.path.join(cartella, id + ('_arco' if arco else '') + '.wav'), y)
    print(f'{storte} fuori misura')


def _wav(nome, y):
    import wave
    with wave.open(nome, 'wb') as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(y.T, -1, 1) * 32767).astype('<i2').tobytes())


if __name__ == '__main__':
    main()
