"""L'orchestra dei Regni: le partiture stanno in chiaro nel codice (brani.py e brani_lontani.py), qui c'è chi le suona.

Un brano è fatto di parti; ogni parte è uno spartito in riga dato a uno strumento. Gli strumenti sono di due specie:
  · **nostri**, calcolati da sintesi.py: cetra, flauto (di bambù), viella, ancia (canna scura ad ancia doppia), giada, vetro, tubi (di bambù,
    accordati), incudine (accordata), tamburone;
  · **campionati**, dalla raccolta libera MuseScore General (licenza MIT) suonata da fluidsynth: archi, corni, arpa, koto,
    salterio, tamburi, coro… La raccolta dà solo il suono di uno strumento che fa una nota: le musiche sono nostre.
       apt-get install fluidsynth musescore-general-soundfont-lossless      (o SOUNDFONT=/percorso/altro.sf2)

Come si scrive (`spartito`), battito per battito:
    'la4 re5:.5 do5:.5 la4:2 | sol4:3 -'     nota:durata (senza durata = 1), `-` pausa, `|` controlla che la battuta torni
    'fa3+la3+do4:4'                           accordo            '%60' forza 0,60 da qui   '%40>70' cresce fino al prossimo %
    'do5^re5'  abbellimento prima della nota  'fa5~mi5:3'  si attacca sulla prima e si scivola sulla seconda
    "'"  un respiro (flauto, viella)          segni dopo la barra: 're5:2/a'  a accento · s staccato · n nuovo arco o lingua ·
                                              g scivolo lento dalla nota prima · d dritta (senza vibrato) · m mordente ·
                                              r arpeggiato dal basso · f tremolo fitto
Il tempo respira: `respiro` = battiti al minuto di alcune battute, in mezzo si passa piano dall'una all'altra.

Gli strumenti campionati si **calibrano da soli** (`calibra`): ogni nota ha il suo ritardo d'attacco (gli archi lenti arrivano a
metà del suono anche dopo mezzo secondo), la sua intonazione e la sua forza; si misurano una volta e chi suona parte prima, così
tutti cadono insieme sul battito e nessuna nota spicca per caso."""
import json
import os
import re
import struct
import subprocess
import tempfile
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import sintesi as S
from sintesi import SEMITONI, SR, caso, dolce, posa
from tema import pizzica

RACCOLTA = os.environ.get('SOUNDFONT', '/usr/share/sounds/sf2/MuseScore_General_Full.sf2')
CALIBRI = os.path.expanduser('~/.cache/regni/strumenti.json')

# nome: (banco, programma, famiglia) — 'p' pizzicati e percossi (la nota si spegne da sola), 'a' archi, fiati e voci (la nota tiene)
CAMPIONI = {
    'arpa': (0, 46, 'p'), 'koto': (0, 107, 'p'), 'koto_dolce': (8, 107, 'p'), 'salterio': (0, 15, 'p'), 'liuto': (0, 106, 'p'), 'celesta': (0, 8, 'p'),
    'campanelli': (0, 9, 'p'), 'carillon': (0, 10, 'p'), 'marimba': (0, 12, 'p'), 'kalimba': (0, 108, 'p'), 'campana': (8, 14, 'p'),
    'xilofono': (0, 13, 'p'), 'vibrafono': (0, 11, 'p'), 'mandolino': (16, 25, 'p'),
    'violini': (20, 49, 'a'), 'violini_svelti': (20, 48, 'a'), 'violini_tremolo': (20, 44, 'a'), 'violini_pizzicati': (20, 45, 'p'),
    'secondi': (25, 49, 'a'), 'secondi_svelti': (25, 48, 'a'), 'secondi_tremolo': (25, 44, 'a'), 'secondi_pizzicati': (25, 45, 'p'),
    'viole': (30, 49, 'a'), 'viole_svelte': (30, 48, 'a'), 'viole_tremolo': (30, 44, 'a'), 'viole_pizzicate': (30, 45, 'p'),
    'celli': (40, 49, 'a'), 'celli_svelti': (40, 48, 'a'), 'celli_tremolo': (40, 44, 'a'), 'celli_pizzicati': (40, 45, 'p'),
    'bassi': (50, 49, 'a'), 'bassi_svelti': (50, 48, 'a'), 'bassi_tremolo': (50, 44, 'a'), 'bassi_pizzicati': (50, 45, 'p'),
    'violoncello': (0, 42, 'a'), 'viola_sola': (0, 41, 'a'), 'violino': (8, 40, 'a'), 'corni': (0, 60, 'a'), 'tromboni': (0, 57, 'a'), 'tuba': (0, 58, 'a'), 'trombe': (0, 56, 'a'),
    'ottoni': (0, 61, 'a'), 'oboe': (0, 68, 'a'), 'corno_inglese': (0, 69, 'a'), 'fagotto': (0, 70, 'a'), 'clarinetto': (0, 71, 'a'), 'ocarina': (0, 79, 'a'), 'shakuhachi': (0, 77, 'a'),
    'flauto_di_pan': (0, 75, 'a'), 'flauto_dolce': (0, 74, 'a'), 'organetto': (0, 20, 'a'),
    'coro': (0, 52, 'a'), 'voci': (0, 53, 'a'), 'voce_sola': (0, 85, 'a'), 'vetro_strofinato': (0, 92, 'a'),
    'taiko': (0, 116, 'p'), 'grancassa': (8, 116, 'p'), 'timpani': (0, 47, 'p'), 'tom': (0, 117, 'p'), 'blocchi': (1, 115, 'p'), 'legnetti': (0, 115, 'p'), 'nacchere': (8, 115, 'p'),
    'percussioni': (128, 48, 'p'),
}
# sezioni che si aiutano: ogni nota la prende chi, fra questi, attacca più svelto (a certe note i violini arrivano dopo mezzo secondo)
INSIEMI = {'archi_canto': ('violini_svelti', 'secondi_svelti', 'viole_svelte'), 'archi_gravi': ('celli_svelti', 'viole_svelte')}
NOSTRI = ('cetra', 'cetra_bassa', 'flauto', 'viella', 'ancia', 'giada', 'vetro', 'tubi', 'incudine', 'tamburone')
SENZA_NOTA = ('taiko', 'grancassa', 'tom', 'blocchi', 'legnetti', 'nacchere', 'percussioni', 'tamburone', 'incudine')      # per `attriti` non contano


# ------------------------------------------------------------------ partitura
_N = r'(?:do|re|mi|fa|sol|la|si)[#b]?\d'
_VOCE = re.compile(rf'(?:(?P<grazia>{_N})\^)?(?:(?P<da>{_N})~)?(?P<note>{_N}(?:\+{_N})*|\d+)(?::(?P<dur>\d*\.?\d+))?(?:/(?P<segni>[a-z]+))?$')


def altezza(nota):
    """'la4' → 69 (numero di semitoni, come nel MIDI)."""
    m = re.fullmatch(r'(do|re|mi|fa|sol|la|si)([#b]?)(\d)', nota)
    return SEMITONI[m[1]] + {'#': 1, 'b': -1, '': 0}[m[2]] + 12 * (int(m[3]) + 1)


def frequenza(a):
    return 440.0 * 2.0 ** ((a - 69) / 12.0)


class Voce:
    """Una nota (o un accordo): battito da cui parte, altezze, durata in battiti, forza 0-1, segni."""
    __slots__ = ('b', 'note', 'dur', 'forza', 'segni', 'da', 'grazia', 'respiro')

    def __init__(self, b, note, dur, forza, segni='', da=None, grazia=None, respiro=False):
        self.b, self.note, self.dur, self.forza, self.segni, self.da, self.grazia, self.respiro = b, note, dur, forza, segni, da, grazia, respiro


def spartito(testo, tempo=4, forza=0.6, unita=1.0):
    """Legge uno spartito in riga (vedi in testa al file): elenco di Voce, coi battiti contati dall'inizio."""
    voci, b, rampe, respira = [], 0.0, [(0, forza, None)], True
    for i, pezzo in enumerate(testo.split()):
        if pezzo == '|':
            if abs(b / tempo - round(b / tempo)) > 1e-6:
                raise ValueError(f'battuta {int(b // tempo) + 1}: arriva a {b % tempo:g} battiti su {tempo} («{" ".join(testo.split()[max(0, i - 7):i + 1])}»)')
            continue
        if pezzo == "'":
            respira = True
            continue
        if pezzo[0] == '%':
            f = [float(x) / 100.0 for x in pezzo[1:].split('>')]
            rampe.append((len(voci), f[0], f[1] if len(f) > 1 else None))
            continue
        if pezzo[0] == '-':
            b += (float(pezzo[2:]) if ':' in pezzo else 1.0) * unita
            respira = True
            continue
        m = _VOCE.match(pezzo)
        if not m:
            raise ValueError(f'non capisco «{pezzo}»')
        dur = (float(m['dur']) if m['dur'] else 1.0) * unita
        note = [int(m['note'])] if m['note'].isdigit() else [altezza(x) for x in m['note'].split('+')]
        voci.append(Voce(b, note, dur, 0.0, m['segni'] or '', altezza(m['da']) if m['da'] else None, altezza(m['grazia']) if m['grazia'] else None, respira))
        respira = False
        b += dur
    rampe.append((len(voci), 0, None))
    for (i, f0, f1), (j, _, _) in zip(rampe, rampe[1:]):
        for k in range(i, j):
            voci[k].forza = f0 if f1 is None else f0 + (f1 - f0) * (k - i) / max(j - i - 1, 1)
    return voci


def arpeggio(accordi, schema, passo=0.5, forza=0.55, accenti=None, dura=None, lascia=False):
    """Corde in fila: `accordi` = un accordo a battuta, dal basso ('fa3 do4 sol4 la4 do5'; con '*2' vale due battute; 'uno / due' =
    mezza battuta ciascuno); `schema` = quali corde, una ogni `passo` battiti ('0 1 2 3 4 3 2 1', '.' = niente, '04' = due
    insieme); `accenti` = quanto è forte ogni passo; `dura` = quanto suona ogni nota, in battiti (senza: finché la stessa corda non
    serve di nuovo o l'accordo cambia, al più 2,5); `lascia` = l'ultimo accordo resta a suonare."""
    passi = schema.split()
    acc = accenti or [1.0] * len(passi)
    voci, b, cambi = [], 0.0, []
    for a in accordi:
        a, volte = (a.split('*')[0], int(a.split('*')[1])) if '*' in a else (a, 1)
        parti = [[altezza(x) for x in q.split()] for q in a.split('/')]
        for _ in range(volte):
            for k, p in enumerate(passi):
                corde = parti[k * len(parti) // len(passi)]
                if k % (len(passi) // len(parti)) == 0:
                    cambi.append((b + k * passo, set(corde)))
                if p != '.':
                    voci.append(Voce(b + k * passo, [corde[min(int(c), len(corde) - 1)] for c in p], dura or 2.5, forza * acc[k % len(acc)]))
            b += len(passi) * passo
    if not lascia:
        cambi.append((b, set()))
    if dura is None:
        dopo = {}
        for v in reversed(voci):
            fine = min([v.b + 2.5] + [dopo[n] for n in v.note if n in dopo] + [t for t, c in cambi if t > v.b and not set(v.note) <= c])
            v.dur = fine - v.b
            for n in v.note:
                dopo[n] = v.b
    return voci


def ritmo(disegno, nota, passo=0.5, forza=1.0, volte=1, dura=1.0):
    """Percussioni a disegno: una cifra per passo, 1 piano … 9 forte, '.' = niente (gli spazi non contano)."""
    d = [c for c in disegno if c in '.123456789']
    n = int(nota) if str(nota).isdigit() else altezza(nota)
    return [Voce((j * len(d) + i) * passo, [n], dura, forza * int(c) / 9.0) for j in range(volte) for i, c in enumerate(d) if c != '.']


class Parte:
    def __init__(self, brano, nome, strumento, livello=-24.0, lato=0.0, largo=1.0, spazio=-9.0, eq=(), curva=None, articola=1.0, trasponi=0, anticipa=1.0,
                 sbanda=1.0, respira=1.0):
        """`livello` LUFS della parte asciutta · `lato` −1…1 · `largo` 0 = mono, 1 = com'è · `spazio` dB mandati al riverbero (rispetto alla
        parte) · `eq` stadi di `filtra` · `curva` [(battuta, dB), …] volume nel tempo · `articola` quanta parte della durata suona ·
        `anticipa` quanto del ritardo d'attacco si compensa · `sbanda` quanto è umano il tempo · `respira` quanto cresce e cala ogni
        nota tenuta."""
        self.brano, self.nome, self.strumento = brano, nome, strumento
        self.livello, self.lato, self.largo, self.spazio, self.eq, self.curva = livello, lato, largo, spazio, list(eq), curva
        self.articola, self.trasponi, self.anticipa, self.sbanda, self.respira = articola, trasponi, anticipa, sbanda, respira
        self.voci = []

    def scrivi(self, battuta, cosa, forza=0.6, unita=1.0, quanto=1.0, ottava=0, volte=1, ogni=None):
        """Mette dalla `battuta` (1 = la prima; anche 3.5 = a metà della terza) uno spartito, un arpeggio o un ritmo. `quanto` lo
        rende più o meno forte, `ottava` lo sposta, `volte` lo ripete `ogni` tante battute."""
        voci = spartito(cosa, self.brano.tempo, forza, unita) if isinstance(cosa, str) else cosa
        base = (battuta - 1) * self.brano.tempo
        for j in range(volte):
            for v in voci:
                o = 12 * ottava + self.trasponi
                self.voci.append(Voce(base + j * (ogni or 0) * self.brano.tempo + v.b, [n + o for n in v.note], v.dur, min(v.forza * quanto, 1.0), v.segni,
                                      None if v.da is None else v.da + o, None if v.grazia is None else v.grazia + o, v.respiro))
        return self


class Brano:
    def __init__(self, nome, titolo, battute, respiro, tempo=4, giro=False, testa=0.25, coda=6.0, sala=None, lufs=-20.0, aria=1.5, forma=None):
        """`respiro` = [(battuta, battiti al minuto), …]. `giro` = anello esatto (niente testa né coda: ciò che esce rientra). `sala` =
        opzioni di `S.riverbero` · `aria` = dB sopra i 5 kHz (i brani di notte, tutti corde e legni, ne hanno poca) · `forma` = [(battuta,
        dB), …] il volume di tutti insieme nel tempo, dove il brano respira e dove arriva in cima (in un anello parte e finisce uguale)."""
        self.nome, self.titolo, self.battute, self.tempo, self.giro, self.lufs = nome, titolo, battute, tempo, giro, lufs
        self.testa, self.coda = (0.0, 0.0) if giro else (testa, coda)
        self.aria, self.forma = aria, forma
        self.sala = sala or {}
        self.parti = []
        self.canti = []                                            # chi porta la melodia, e dove: vedi `canta`
        n = battute * tempo
        bpm = np.interp(np.arange(n) / tempo + 1.0, [r[0] for r in respiro], [r[1] for r in respiro])
        self._b = np.concatenate([[0.0], np.cumsum(60.0 / bpm)])
        if not giro:                                               # un numero di campioni comodo: con uno qualunque le trasformate vanno dieci volte più piano
            m = int(round(self.durata * SR))
            self.coda += (S.fft_comoda(m, (2, 3, 5, 7)) - m) / SR

    def parte(self, nome, strumento, **come):
        p = Parte(self, nome, strumento, **come)
        self.parti.append(p)
        return p

    def canta(self, *chi):
        """Dice chi porta la melodia: ('flauto', 5, 12) = il flauto dalla battuta 5 alla 12 compresa. Serve a `in_evidenza`."""
        self.canti += chi

    @property
    def durata(self):
        return self.testa + float(self._b[-1]) + self.coda

    def istante(self, b):
        """Secondi dall'inizio del file al battito `b` (0 = il primo). Oltre la fine si va avanti col passo dell'ultima battuta."""
        n = len(self._b) - 1
        if b <= n:
            return self.testa + float(np.interp(b, np.arange(n + 1), self._b)) if b >= 0 else self.testa + b * float(self._b[1])
        return self.testa + float(self._b[-1]) + (b - n) * float(self._b[-1] - self._b[-2])


# ------------------------------------------------------------------ strumenti campionati
def _vlq(n):
    o = [n & 0x7f]
    n >>= 7
    while n:
        o.append((n & 0x7f) | 0x80)
        n >>= 7
    return bytes(reversed(o))


def _midi(eventi):
    """Un file MIDI da [(secondi, ordine, byte)], col passo di mezzo millesimo."""
    t, b = 0, b'\x00\xff\x51\x03' + (500000).to_bytes(3, 'big')
    for s, _, e in sorted(eventi, key=lambda x: (x[0], x[1])):
        k = max(int(round(s * 2000)), t)
        b += _vlq(k - t) + e
        t = k
    b += _vlq(4000) + b'\xff\x2f\x00'
    return b'MThd' + struct.pack('>IHHH', 6, 0, 1, 1000) + b'MTrk' + struct.pack('>I', len(b)) + b


def _suona(eventi):
    """fluidsynth, asciutto (niente riverbero né coro suoi): 2×n."""
    if not os.path.exists(RACCOLTA):
        raise SystemExit(f'manca la raccolta di strumenti {RACCOLTA}: apt-get install fluidsynth musescore-general-soundfont-lossless')
    with tempfile.TemporaryDirectory() as d:
        open(d + '/x.mid', 'wb').write(_midi(eventi))
        subprocess.run(['fluidsynth', '-ni', '-q', '-g', '0.5', '-r', str(SR), '-R', '0', '-C', '0', '-o', 'synth.dynamic-sample-loading=1', '-o', 'synth.polyphony=1024',
                        '-o', 'synth.midi-bank-select=gs', '-O', 'float', '-T', 'raw', '-F', d + '/x.raw', RACCOLTA, d + '/x.mid'],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return np.fromfile(d + '/x.raw', '<f4').reshape(-1, 2).T.astype(float)


def _comincia(strumento, quanti=1):
    """(canali, eventi per prepararli). Le note di una parte girano su più canali: la fine di una nota spegnerebbe anche quella uguale
    appena riattaccata, e uno scivolo piegherebbe tutte le altre."""
    banco, prog, _ = CAMPIONI[strumento]
    canali = [9] if banco == 128 else list(range(quanti))
    ev = []
    for ch in canali:
        ev += [(0.0, i, e) for i, e in enumerate((bytes([0xB0 | ch, 101, 0]), bytes([0xB0 | ch, 100, 0]), bytes([0xB0 | ch, 6, 12]), bytes([0xB0 | ch, 38, 0])))]
        if banco != 128:
            ev.append((0.0, 8, bytes([0xB0 | ch, 0, banco])))
        ev.append((0.001, 9, bytes([0xC0 | ch, prog])))
    return canali, ev


_calibri = {}


def calibra(strumento, note):
    """{nota: (ritardo d'attacco in secondi, centesimi, forza in LUFS o None se è muta)}: misurati una volta e tenuti da parte."""
    chiave = f'{os.path.basename(RACCOLTA)}:{strumento}'
    if chiave not in _calibri:
        _calibri[chiave] = {}
        if os.path.exists(CALIBRI):
            _calibri[chiave] = {int(k): v for k, v in json.load(open(CALIBRI)).get(chiave, {}).items()}
    sa = _calibri[chiave]
    mancano = sorted(set(note) - set(sa))
    if mancano:
        (ch,), ev = _comincia(strumento)
        tiene = CAMPIONI[strumento][2] == 'a'
        passo = 3.4
        for i, n in enumerate(mancano):
            ev += [(0.1 + i * passo, 10, bytes([0x90 | ch, n, 92])), (0.1 + i * passo + 1.9, 10, bytes([0x80 | ch, n, 0]))]
        x = _suona(ev)
        for i, n in enumerate(mancano):
            a = int((0.1 + i * passo) * SR)
            y = x[:, a:a + int(3.2 * SR)]
            e = np.sqrt(np.convolve((y ** 2).mean(axis=0), np.ones(441) / 441, 'same'))
            pieno = e[:int((1.2 if tiene else 0.4) * SR)].max() if y.shape[1] else 0.0
            if pieno < 1e-5:
                sa[n] = [0.0, 0.0, None]
                continue
            ritardo = float(np.argmax(e > pieno * (0.55 if tiene else 0.6)) / SR)
            m = y.mean(axis=0)[int(0.3 * SR):int(1.6 * SR)]
            f = frequenza(n)
            cent = 0.0
            if tiene and np.abs(m).max() > 1e-4:
                z = np.abs(np.fft.rfft(m * np.hanning(len(m)), 8 * len(m)))
                fr = np.arange(len(z)) * SR / (8 * len(m))
                dentro = (fr > f * 0.965) & (fr < f * 1.036)
                cent = float(1200 * np.log2(fr[dentro][np.argmax(z[dentro])] / f))
            sa[n] = [ritardo, cent, float(S.lufs(y[:, :int((1.5 if tiene else 0.8) * SR)], SR, True)[1])]
        os.makedirs(os.path.dirname(CALIBRI), exist_ok=True)
        tutto = json.load(open(CALIBRI)) if os.path.exists(CALIBRI) else {}
        tutto.setdefault(chiave, {}).update({str(k): v for k, v in sa.items()})
        open(CALIBRI + f'.{os.getpid()}', 'w').write(json.dumps(tutto))
        os.replace(CALIBRI + f'.{os.getpid()}', CALIBRI)
    return {n: tuple(sa[n]) for n in set(note)}


def _chi(strumento, note):
    """{nota: (strumento che la suona, ritardo, centesimi, dB rispetto alla media)}."""
    fila = INSIEMI.get(strumento, (strumento,))
    cal = [calibra(s, note) for s in fila]
    presi = {}
    for n in note:
        buoni = [i for i in range(len(fila)) if cal[i][n][2] is not None]
        if buoni:
            primo = buoni[0]                                       # il primo della fila è il titolare: cede il posto se è lento e un altro no
            i = primo if cal[primo][n][0] < 0.19 else min(buoni, key=lambda j: cal[j][n][0] + (0.04 if j != primo else 0.0))
            presi[n] = (fila[i],) + cal[i][n]
    if len(presi) < len(set(note)):
        raise ValueError(f'{strumento}: non ha le note {sorted(_nome(n) for n in set(note) - set(presi))}')
    media = float(np.mean([v[3] for v in presi.values()]))
    return {n: v[:3] + (v[3] - media,) for n, v in presi.items()}


def _campionato(brano, parte, tela):
    rng = caso(brano.nome + ' ' + parte.nome)
    note = {n for v in parte.voci for n in v.note} | {v.da for v in parte.voci if v.da} | {v.grazia for v in parte.voci if v.grazia}
    chi = _chi(parte.strumento, note)
    tiene = CAMPIONI[INSIEMI.get(parte.strumento, (parte.strumento,))[0]][2] == 'a'
    prima = 1.2                                                    # il file comincia un po' prima del brano: chi ha l'attacco lento parte in anticipo
    leggii = {}                                                    # strumento → {canali, eventi, prossimo canale, accordatura}
    for s in {v[0] for v in chi.values()}:
        canali, ev = _comincia(s, 8)
        storta = float(np.median([v[2] for v in chi.values() if v[0] == s])) if tiene else 0.0
        leggii[s] = {'canali': canali, 'ev': ev + [(0.002, 10, _piega(c, -storta)) for c in canali], 'poi': 0, 'storta': storta}

    def nota(t0, t1, n, forza):
        s, ritardo, _, spicca = chi[n]
        q = leggii[s]
        ch = q['canali'][q['poi'] % len(q['canali'])]
        q['poi'] += 1
        dB = 28.0 * np.log10(max(forza, 0.03)) - 0.7 * np.clip(spicca, -7, 7)
        t0 -= min(ritardo, 0.36) * parte.anticipa
        tenuta = max(t1, t0 + 0.04) - t0
        fondo = 4.0 * parte.respira * float(np.clip((tenuta - 0.5) / 2.0, 0, 1)) if tiene else 0.0
        for u in (np.linspace(0, 1, 2 + int(tenuta / 0.12)) if fondo else (0.0,)):   # nasce sotto, è piena poco prima di metà, cala
            giu = fondo * (0.75 * (1.0 - dolce(min(u / 0.42, 1.0))) + dolce(max((u - 0.42) / 0.58, 0.0)))
            q['ev'].append((prima + t0 + u * tenuta, 11 if u == 0 else 14, bytes([0xB0 | ch, 11, int(round(127 * 10.0 ** (-giu / 40.0)))])))
        q['ev'].append((prima + t0, 12, bytes([0x90 | ch, n, int(np.clip(round(116.0 * 10.0 ** (dB / 40.0)), 1, 127))])))
        q['ev'].append((prima + max(t1, t0 + 0.04), 11, bytes([0x80 | ch, n, 0])))
        return q, ch

    sigma = (0.009 if tiene else 0.006) * parte.sbanda
    for v in parte.voci:
        t = brano.istante(v.b) + float(np.clip(rng.normal(0, sigma), -2.2 * sigma, 2.2 * sigma))
        lunga = brano.istante(v.b + v.dur * (0.45 if 's' in v.segni else parte.articola)) - brano.istante(v.b)
        forza = v.forza * (1.22 if 'a' in v.segni else 1.0) * rng.uniform(0.95, 1.05)
        if 'f' in v.segni:                                         # tremolo fitto: la nota ribattuta
            u, fine = t, t + lunga
            while u < fine:
                for n in v.note:
                    nota(u, u + 0.12, n, forza * rng.uniform(0.62, 0.86) * (0.7 + 0.3 * (u - t) / max(lunga, 0.1)))
                u += rng.uniform(0.082, 0.096)
            continue
        if v.grazia is not None:
            nota(t - 0.075, t - 0.005, v.grazia, forza * 0.72)
        for k, n in enumerate(sorted(v.note)):
            sfila = (0.038 if 'r' in v.segni else 0.0) * k + (abs(rng.normal(0, 0.005)) if len(v.note) > 1 else 0.0)
            if v.da is not None and k == len(v.note) - 1:          # si attacca sulla prima, si scivola sulla seconda
                q, ch = nota(t + sfila, t + lunga, v.da, forza)
                for u in np.linspace(0, 1, 24):
                    q['ev'].append((prima + t + 0.07 + 0.13 * u, 13, _piega(ch, 100.0 * (n - v.da) * float(dolce(u)) - q['storta'])))
                q['ev'].append((prima + t + lunga + 0.30, 9, _piega(ch, -q['storta'])))
            else:
                nota(t + sfila, t + lunga + (0.05 if tiene else 0.0), n, forza)
    for s in sorted(leggii):
        _stendi(tela, _suona(leggii[s]['ev']), -prima, brano.giro)


def _piega(ch, cent):
    v = int(np.clip(round(8192 + 8192 * cent / 1200.0), 0, 16383))
    return bytes([0xE0 | ch, v & 0x7f, v >> 7])


def _stendi(tela, x, quando, giro):
    """Mette un suono 2×n sulla tela; ciò che sta fuori rientra dall'altra parte (`giro`) o si perde."""
    n = tela.shape[1]
    i = int(round(quando * SR))
    if giro:
        if i < 0 and np.abs(x[:, :-i]).max(initial=0) < 1e-7:      # il silenzio davanti non serve
            x, i = x[:, -i:], 0
        posa(tela, x, i / SR, SR)
        return
    a, b = max(i, 0), min(i + x.shape[1], n)
    if b > a:
        tela[:, a:b] += x[:, a - i:b - i]


# ------------------------------------------------------------------ strumenti nostri
def _mono(tela, y, quando, giro):
    _stendi(tela, np.stack([y, y]), quando, giro)


def _frasi(brano, parte, rng):
    """Le note legate in frasi (un fiato, un'arcata) per flauto, viella e ancia: [(battito, [(t0, t1, Hz, forza, opzioni)])] coi tempi da t0."""
    frasi, prima = [], None
    for v in sorted(parte.voci, key=lambda v: v.b):
        nuova = v.respiro or prima is None or v.b > prima.b + prima.dur + 1e-6
        if nuova:
            frasi.append([])
        frasi[-1].append(v)
        prima = v
    for fr in frasi:
        t0 = brano.istante(fr[0].b) + rng.normal(0, 0.008) * parte.sbanda
        note = []
        for i, v in enumerate(fr):
            a = brano.istante(v.b) - brano.istante(fr[0].b) + (rng.normal(0, 0.006) * parte.sbanda if i else 0.0)
            z = brano.istante(v.b + v.dur * (parte.articola if i == len(fr) - 1 else 1.0)) - brano.istante(fr[0].b)
            f, forza = frequenza(v.note[-1]), v.forza * (1.15 if 'a' in v.segni else 1.0)
            op = {}
            if 'n' in v.segni:
                op = {'lingua': 1, 'arco': 1}
            if 'g' in v.segni:
                op['porta'] = 0.19
            if 'd' in v.segni:
                op['dritta'] = 1
            if v.grazia is not None:                               # la notina prende il posto di un pezzetto della nota
                note.append((a, a + 0.075, frequenza(v.grazia), forza * 0.8, dict(op, porta=0.03)))
                a, op = a + 0.075, {'porta': 0.035}
            if v.da is not None:
                note.append((a, a + 0.16, frequenza(v.da), forza * 0.92, op))
                a, op = a + 0.16, {'porta': 0.13}
            if 'm' in v.segni:                                     # mordente: nota, quella sopra (della scala), nota
                sopra = v.note[-1] + (3 if v.note[-1] % 12 in (2, 9, 4) else 2)
                note += [(a, a + 0.085, f, forza, op), (a + 0.085, a + 0.16, frequenza(sopra), forza * 0.85, {'porta': 0.03})]
                a, op = a + 0.16, {'porta': 0.035}
            note.append((a, max(z, a + 0.06), f, forza, op))
        yield t0, note


def _nostro(brano, parte, tela):
    rng = caso(brano.nome + ' ' + parte.nome)
    s = parte.strumento
    if s in ('flauto', 'viella', 'ancia'):
        for t0, note in _frasi(brano, parte, rng):
            y, prima = {'flauto': S.flauto, 'viella': S.viella, 'ancia': S.ancia}[s](note, rng)
            _mono(tela, y, t0 - prima, brano.giro)
        return
    for v in parte.voci:
        t = brano.istante(v.b) + rng.normal(0, 0.006) * parte.sbanda
        lunga = brano.istante(v.b + v.dur) - brano.istante(v.b)
        forza = v.forza * (1.2 if 'a' in v.segni else 1.0) * rng.uniform(0.95, 1.05)
        for k, n in enumerate(sorted(v.note)):
            q = t + (0.038 if 'r' in v.segni else 0.004) * k
            if s in ('cetra', 'cetra_bassa'):
                canto = s == 'cetra'
                nome = _nome(n)
                if 'f' in v.segni:
                    u = q
                    while u < q + lunga:
                        _mono(tela, pizzica(nome, 0.12, forza * rng.uniform(0.6, 0.9), rng, canto=canto), u, brano.giro)
                        u += rng.uniform(0.092, 0.108)
                    continue
                if v.grazia is not None:
                    _mono(tela, pizzica(_nome(v.grazia), 0.10, forza * 0.7, rng, canto=canto), q - 0.08, brano.giro)
                modo = (_nome(v.da) + '~ ' if v.da is not None else '') + ('v' if lunga > 0.9 and canto and 'd' not in v.segni else '')
                _mono(tela, pizzica(nome, lunga + (0.8 if canto else 0.0), forza, rng, modo, 0.62, canto), q, brano.giro)
            elif s in ('giada', 'vetro'):
                y = S.rintocco(frequenza(n), 6.0, rng, modi=S.VETRO if s == 'vetro' else S.GIADA, t60=4.8 if s == 'vetro' else 3.4, duro=0.45)
                _mono(tela, y * forza, q, brano.giro)
            elif s in ('tubi', 'incudine'):
                _mono(tela, (S.tubo if s == 'tubi' else S.ferro)(frequenza(n), forza, rng) * forza ** 1.2, q, brano.giro)
            else:
                _mono(tela, S.tamburo(frequenza(n) * rng.uniform(0.99, 1.01), 2.6, rng, t60=1.3) * forza ** 1.3, q, brano.giro)


_NOMI = ['do', 'do#', 're', 're#', 'mi', 'fa', 'fa#', 'sol', 'sol#', 'la', 'la#', 'si']


def _nome(n):
    return f'{_NOMI[n % 12]}{n // 12 - 1}'


# ------------------------------------------------------------------ esecuzione e mescola
def _una(compito):
    brano, i = compito
    p = brano.parti[i]
    tela = np.zeros((2, int(round(brano.durata * SR))))
    if not p.voci:
        return tela.astype('f4')
    (_nostro if p.strumento in NOSTRI else _campionato)(brano, p, tela)
    giro = brano.giro
    if p.strumento in ('cetra', 'cetra_bassa'):                    # la cassa di legno e le corde libere che rispondono, come nel tema
        y = S.convolvi(tela, S.cassa(SR, caso('tema cassa')), giro=giro)[:, :tela.shape[1]]
        tela = S.filtra(y + 0.11 * S.simpatia(y, SR, ['re3', 'la3', 're4', 'fa4', 'sol4', 'la4', 'do5', 're5', 'fa5', 'la5']), SR,
                        ('ripiano_alto', 2600, .7, 4.0), ('alto', 170 if p.strumento == 'cetra' else 58, .7), giro=giro)
    if p.eq:
        tela = S.filtra(tela, SR, *p.eq, giro=giro)
    if p.largo != 1.0:
        m, d = (tela[0] + tela[1]) / 2, (tela[0] - tela[1]) / 2 * p.largo
        tela = np.stack([m + d, m - d])
    if p.lato:                                                     # si sposta senza perdere il lato lontano: a potenza costante
        a = (np.clip(p.lato, -1, 1) + 1.0) * np.pi / 4.0
        tela = tela * np.array([[np.cos(a)], [np.sin(a)]]) * np.sqrt(2.0)
    if p.curva:
        b = [(c[0] - 1) * brano.tempo for c in p.curva]
        t = np.arange(tela.shape[1]) / SR
        tela = tela * S.db(np.interp(t, [brano.istante(x) for x in b], [c[1] for c in p.curva]))
    v = S.lufs(tela, SR)
    return (tela * S.db(p.livello - v)).astype('f4') if v > -90 else tela.astype('f4')


def suona(brano, quanti=None):
    """Le parti, asciutte e già al loro livello: {nome: 2×n}. Ogni processo può volere 2 GB: `QUANTI=2` se la memoria non basta."""
    quanti = quanti or int(os.environ.get('QUANTI', 4))
    for p in brano.parti:                                          # le calibrazioni prima, una alla volta: poi le leggono tutti
        if p.strumento not in NOSTRI and p.voci:
            _chi(p.strumento, {n for v in p.voci for n in v.note} | {v.da for v in p.voci if v.da} | {v.grazia for v in p.voci if v.grazia})
    with ProcessPoolExecutor(quanti) as ex:
        return dict(zip([p.nome for p in brano.parti], ex.map(_una, [(brano, i) for i in range(len(brano.parti))])))


def mescola(brano, parti, solo=None):
    """La sala: il suono diretto più il riverbero comune, a cui ogni parte manda quanto è lontana."""
    n = int(round(brano.durata * SR))
    secco, spazio = np.zeros((2, n)), np.zeros((2, n))
    forma = 1.0
    if brano.forma:
        forma = S.db(np.interp(np.arange(n) / SR, [brano.istante((q - 1) * brano.tempo) for q, _ in brano.forma], [v for _, v in brano.forma]))
    for p in brano.parti:
        if solo and p.nome not in solo:
            continue
        y = parti[p.nome].astype(float) * forma
        secco += y
        spazio += y * S.db(p.spazio)
    sala = dict(t60=((125, 2.6), (500, 2.7), (2000, 2.2), (8000, 1.0)), durata=4.5, anticipo=0.026, cresce=0.030, taglio=190.0)
    sala.update(brano.sala)
    ir = S.riverbero(SR, caso(brano.nome + ' sala'), **sala)
    coda = S.convolvi(S.ondeggia(spazio, SR, caso(brano.nome + ' onde')), ir, giro=brano.giro)[:, :n]
    return S.filtra(secco + coda, SR, ('alto', 32, .7), ('campana', 280, .8, -1.5), ('ripiano_alto', 5200, .7, brano.aria), giro=brano.giro)


def finisci(brano, y, accompagna=0.15):
    """Il volume finale; se non è un anello, l'ultimo secondo e mezzo si spegne del tutto."""
    y = S.a_livello(S.accompagna(y, SR, accompagna) if accompagna else y, SR, brano.lufs, -3.4, giro=brano.giro)
    if not brano.giro:
        k = int(1.5 * SR)
        y[:, -k:] *= 1.0 - dolce(np.arange(k) / k)
    return y


def genera(brano):
    return finisci(brano, mescola(brano, suona(brano))), SR


# ------------------------------------------------------------------ controllo della partitura
def attriti(brano, passo=0.5, soglia=0.75):
    """I semitoni che due parti tengono insieme per più di `soglia` battiti: quelli voluti si riconoscono, gli altri sono errori di
    scrittura. (Dentro una stessa parte sono una scelta: la nona stretta dell'arpa, le corde lasciate risuonare.)"""
    trovati = {}
    righe = [(p.nome, v.b, v.b + v.dur, n) for p in brano.parti if p.strumento not in SENZA_NOTA for v in p.voci for n in v.note]
    for b in np.arange(0, brano.battute * brano.tempo, passo):
        vive = [r for r in righe if r[1] <= b + 1e-6 < r[2] - 1e-6]
        for i, x in enumerate(vive):
            for y in vive[i + 1:]:
                if x[0] == y[0]:
                    continue
                d = abs(x[3] - y[3])
                if d % 12 in (1, 11) and d < 26 and not (d == 11 or d == 23):
                    k = tuple(sorted([(x[0], _nome(x[3])), (y[0], _nome(y[3]))])) + (int(b // brano.tempo) + 1,)
                    trovati[k] = trovati.get(k, 0) + passo
    return [f'battuta {k[2]}: {k[0][0]} {k[0][1]} con {k[1][0]} {k[1][1]} per {v:g} battiti' for k, v in sorted(trovati.items(), key=lambda q: q[0][2]) if v >= soglia]


def in_evidenza(brano, parti):
    """Per ogni canto dichiarato con `canta`: quanta parte del tempo la melodia esce dal resto. Esce quando in almeno due bande di un
    terzo d'ottava, fra quelle che la fanno riconoscere, è più forte di tutti gli altri messi insieme (o in una sola, ma di 8 dB: il
    flauto è quasi tutto nella sua nota)."""
    nf, passo = 4096, 2048
    bordi = 200.0 * 2.0 ** (np.arange(0, 16) / 3.0)
    fr = np.fft.rfftfreq(nf, 1 / SR)
    dove = [(fr >= a) & (fr < b) for a, b in zip(bordi, bordi[1:])]
    out = []
    for nome, da, a in brano.canti:
        i, j = int(brano.istante((da - 1) * brano.tempo) * SR), int(brano.istante(a * brano.tempo) * SR)
        capo = parti[nome][:, i:j].astype(float).mean(axis=0)
        resto = sum(q[:, i:j].astype(float) for n, q in parti.items() if n != nome).mean(axis=0)
        k = np.arange(0, len(capo) - nf, passo)[:, None] + np.arange(nf)
        L, R = (np.stack([(np.abs(np.fft.rfft(x[k] * np.hanning(nf), axis=1)) ** 2)[:, d].sum(axis=1) for d in dove], axis=1) + 1e-9 for x in (capo, resto))
        L, R = 10 * np.log10(L), 10 * np.log10(R)
        forte = L.max(axis=1)
        vivo = forte > np.percentile(forte, 95) - 22
        conta = L > forte[:, None] - 24
        esce = (((L > R) & conta).sum(axis=1) >= 2) | ((L > R + 8) & conta).any(axis=1)
        out.append((nome, da, a, float(esce[vivo].mean()) if vivo.any() else 0.0, float(np.median((L - R).max(axis=1)[vivo])) if vivo.any() else -99.0))
    return out


def tavola(brano, parti, y, percorso, largo=1900):
    """Una pagina da guardare: le note di ogni parte coi colori, la forza di ognuna nel tempo, lo spettro del brano finito."""
    from PIL import Image, ImageDraw, ImageFont
    colori = [(240, 200, 90), (110, 220, 190), (240, 120, 110), (130, 170, 255), (230, 150, 240), (170, 230, 110), (255, 170, 80), (120, 220, 250), (220, 220, 220),
              (250, 130, 180), (160, 150, 250), (90, 190, 120), (210, 170, 130), (180, 200, 160), (255, 240, 150), (150, 120, 120)]
    T = brano.durata
    im = Image.new('RGB', (largo, 1120), (14, 16, 30))
    d = ImageDraw.Draw(im)
    try:
        f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 13)
    except OSError:
        f = ImageFont.load_default()
    X = lambda t: 60 + t / T * (largo - 70)
    Y = lambda n: 560 - (n - 26) * 7.4
    for b in range(brano.battute + 1):
        x = X(brano.istante(b * brano.tempo))
        d.line((x, 20, x, 1110), fill=(46, 50, 78) if b % 4 == 0 else (28, 31, 50))
        if b % 4 == 0:
            d.text((x + 3, 4), str(b + 1), font=f, fill=(150, 150, 180))
    for n in range(26, 100):
        if n % 12 == 2:
            d.line((60, Y(n), largo - 10, Y(n)), fill=(60, 54, 40))
            d.text((8, Y(n) - 8), _nome(n), font=f, fill=(170, 160, 120))
    for i, p in enumerate(brano.parti):
        c = colori[i % len(colori)]
        for v in p.voci:
            for n in v.note:
                x0, x1 = X(brano.istante(v.b)), X(brano.istante(v.b + v.dur * 0.94))
                k = 0.35 + 0.65 * v.forza
                d.rectangle((x0, Y(n) - 3, max(x1, x0 + 2), Y(n) + 2), fill=tuple(int(q * k) for q in c))
        d.text((70 + (i % 8) * 225, 572 + (i // 8) * 16), f'■ {p.nome} {p.livello:.0f}', font=f, fill=c)
    passo = int(0.1 * SR)
    for i, p in enumerate(brano.parti + [None]):
        q = parti[p.nome].astype(float) if p else y
        e = (S._pesa(q, SR) ** 2).sum(axis=0)
        s = np.concatenate([[0], np.cumsum(e)])
        k = np.arange(0, q.shape[1] - 4 * passo, passo)
        v = -0.691 + 10 * np.log10(np.maximum((s[k + 4 * passo] - s[k]) / (4 * passo), 1e-9))
        pts = [(X((j + 2 * passo) / SR), 610 + np.clip(-10 - w, 0, 45) / 45 * 200) for j, w in zip(k, v)]
        d.line(pts, fill=colori[i % len(colori)] if p else (255, 255, 255), width=1 if p else 3)
    for w in (-10, -20, -30, -40, -50):
        d.text((8, 603 + (-10 - w) / 45 * 200), str(w), font=f, fill=(150, 150, 180))
    m = y.mean(axis=0)
    nf, col = 4096, largo - 70
    img = np.zeros((280, col, 3), np.uint8)
    fr = np.geomspace(40, 14000, 280)
    for x in range(col):
        a = int(x / col * (len(m) - nf))
        z = np.abs(np.fft.rfft(m[a:a + nf] * np.hanning(nf)))
        v = 20 * np.log10(np.interp(fr, np.arange(len(z)) * SR / nf, z) * np.sqrt(fr / 200.0) + 1e-6)
        q = np.clip((v + 22) / 62, 0, 1)
        img[::-1, x] = np.stack([255 * np.clip(q * 1.6 - .3, 0, 1), 255 * np.clip(q * 1.8 - .75, 0, 1), 255 * np.clip(q * 1.4, 0, 1) * (1 - .4 * q)], axis=1)
    im.paste(Image.fromarray(img), (60, 830))
    for h in (50, 100, 200, 500, 1000, 2000, 5000, 10000):
        d.text((8, 830 + 280 * (1 - np.log(h / 40) / np.log(14000 / 40)) - 8), str(h), font=f, fill=(150, 150, 180))
    im.save(percorso)
