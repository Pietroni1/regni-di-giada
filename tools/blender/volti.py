# Lineamenti regolabili del viso: chiavi di forma del corpo («shape key») che il client Godot muove coi cursori della
# creazione del personaggio. Elenco, nomi e ordine: LINEAMENTI in shared/aspetto.js. Le usa importa_eroi.py.
#
# Ogni lineamento è un campo di spostamenti nello spazio della testa, calcolato sui punti veri del viso (centro e raggio
# degli occhi, punta del naso, linea della bocca, mento, larghezza della mascella): lo stesso campo si applica a pelle,
# sopracciglia, ciglia, barba e capigliature, che così si muovono insieme. Il peso va da -1 a +1: il verso opposto del
# cursore è lo stesso campo col segno cambiato. Gli occhi (sfere) non si muovono: sono le palpebre a scorrerci sopra.
#
# Le funzioni lavorano su matrici numpy (n×3, metri, z in alto, viso verso -y) e non sanno niente di Blender: si provano
# anche da sole. `crea_volti` è l'unica che tocca gli oggetti.
import numpy as np

NOMI = ['mascella', 'mento', 'zigomi', 'guance', 'naso', 'punta', 'gobba', 'labbra', 'bocca', 'occhi', 'taglio', 'arcata']
PREFISSO = 'viso_'


def _camp(d, r):
    """Campana liscia: 1 al centro, 0 a distanza r."""
    q = np.clip(1 - (d / r) ** 2, 0, None)
    return q * q


def _sal(a, b, x):
    """Salita liscia da 0 (in a) a 1 (in b); con a > b scende."""
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def misure(pelle, occhi):
    """Punti di riferimento del viso. pelle, occhi: vertici n×3 del corpo e dei globi oculari."""
    L = {}
    # occhi: la sfera che passa per i vertici di ciascun globo
    for s, nome in ((1, 'occhio_s'), (-1, 'occhio_d')):
        v = occhi[occhi[:, 0] * s > 0]
        A = np.c_[2 * v, np.ones(len(v))]
        x = np.linalg.lstsq(A, (v ** 2).sum(1), rcond=None)[0]
        L[nome] = x[:3]
        L['raggio'] = float(np.sqrt(x[3] + (x[:3] ** 2).sum()))
    ze = float(L['occhio_s'][2])
    u = L['u'] = float(L['occhio_s'][0]) / 0.0436          # scala del viso (1 = il corpo maschile alto 2,35 m)
    # profilo: i vertici sulla linea di mezzo, dalla fronte al collo
    m = (np.abs(pelle[:, 0]) < 0.0013) & (pelle[:, 1] < 0.0) & (pelle[:, 2] < ze + 0.06) & (pelle[:, 2] > ze - 0.17)
    p = pelle[m]
    naso = p[np.argmin(np.where((p[:, 2] < ze - 0.03) & (p[:, 2] > ze - 0.08), p[:, 1], 9))]
    L['naso'] = naso
    # bocca: fra naso e mento il profilo rientra dove le labbra si toccano (i vertici più interni sono dentro la bocca)
    sotto = p[(p[:, 2] < naso[2] - 0.028) & (p[:, 2] > naso[2] - 0.062)]
    dentro = sotto[sotto[:, 1] > naso[1] + 0.05]
    L['zb'] = float(dentro[:, 2].mean()) if len(dentro) else float(naso[2] - 0.044)
    zb = L['zb']
    labbro = p[(np.abs(p[:, 2] - zb) < 0.02) & (p[:, 1] < naso[1] + 0.045)]
    L['yb'] = float(labbro[:, 1].min())
    mento = p[(p[:, 2] < zb - 0.022) & (p[:, 2] > zb - 0.062) & (p[:, 1] < naso[1] + 0.06)]
    L['mento'] = mento[np.argmin(mento[:, 1] + 0.12 * (mento[:, 2] - zb))]
    L['zmin'] = float(mento[:, 2].min())
    # mascella: dove la testa è più larga all'altezza della bocca
    fascia = pelle[(np.abs(pelle[:, 2] - zb) < 0.012) & (pelle[:, 1] < 0.02) & (np.abs(pelle[:, 0]) < 0.11 * u)]
    g = fascia[np.argmax(np.abs(fascia[:, 0]))]
    L['mascella'] = np.array([abs(g[0]), g[1], zb])
    return L


def _specchio(co, L, f):
    """Somma f(punto, centro occhio, segno) sui due lati."""
    return f(1, L['occhio_s']) + f(-1, L['occhio_d'])


def campo(nome, co, no, L):
    """Spostamento (n×3) di ogni vertice col cursore al massimo (+10)."""
    x, y, z = co[:, 0], co[:, 1], co[:, 2]
    d = np.zeros_like(co)
    u = L['u']
    nt, zb, zm = L['naso'], L['zb'], L['zmin']
    ze = float(L['occhio_s'][2])
    davanti = _sal(0.075, -0.02, y)                 # niente nuca
    if nome == 'mascella':
        jx = L['mascella'][0]
        w = _sal(zm - 0.030, zm + 0.012, z) * _sal(ze - 0.012, zb + 0.004, z) * _sal(0.30 * jx, 0.92 * jx, np.abs(x)) * _sal(0.055, 0.005, y)
        d[:, 0] = np.sign(x) * 0.0095 * u * w
        d[:, 2] = -0.0035 * u * w * _sal(zb + 0.03, zm + 0.01, z)
    elif nome == 'mento':
        c = L['mento'] + np.array([0, 0.004, -0.008])
        w = _camp(np.sqrt((x * 0.85) ** 2 + (y - c[1]) ** 2 * 0.6 + (z - c[2]) ** 2), 0.046 * u)
        d[:, 1] = -0.0078 * u * w
        d[:, 2] = -0.0105 * u * w
    elif nome == 'zigomi':
        for s in (1, -1):
            c = np.array([s * 0.0715 * u, -0.078, ze - 0.030 * u])
            w = _camp(np.linalg.norm((co - c) * np.array([1, 0.8, 1.15]), axis=1), 0.042 * u)
            d += no * (0.0068 * u * w)[:, None]
            d[:, 2] += 0.0022 * u * w
            # sotto lo zigomo la guancia rientra un poco: è l'ombra che lo fa sembrare alto
            c = np.array([s * 0.068 * u, -0.075, ze - 0.068 * u])
            d -= no * (0.0030 * u * _camp(np.linalg.norm(co - c, axis=1), 0.034 * u))[:, None]
    elif nome == 'guance':
        for s in (1, -1):
            c = np.array([s * 0.066 * u, -0.075, zb + 0.016 * u])
            w = _camp(np.linalg.norm((co - c) * np.array([1, 0.75, 0.95]), axis=1), 0.050 * u)
            d += no * (0.0085 * u * w)[:, None]
    elif nome == 'naso':
        w = _camp(z - (nt[2] - 0.010 * u), 0.036 * u) * _sal(nt[1] + 0.048 * u, nt[1] + 0.026 * u, y) * _camp(x, 0.044 * u)
        d[:, 0] = x * 0.40 * w
        d[:, 1] = -0.0010 * u * w
        # il dorso segue di meno, sennò sembra schiacciato
        w2 = _camp(z - (nt[2] + 0.026 * u), 0.034 * u) * _sal(nt[1] + 0.048 * u, nt[1] + 0.020 * u, y) * _camp(x, 0.030 * u)
        d[:, 0] += x * 0.20 * w2
    elif nome == 'punta':
        w = _camp(np.sqrt((x * 0.9) ** 2 + ((y - nt[1]) * 0.75) ** 2 + (z - nt[2] + 0.004) ** 2), 0.034 * u)
        d[:, 1] = -0.0036 * u * w
        d[:, 2] = -0.0068 * u * w
    elif nome == 'gobba':
        zc = nt[2] + 0.45 * (ze - nt[2])
        w = _camp(z - zc, 0.036 * u) * _camp(x, 0.021 * u) * _sal(nt[1] + 0.052 * u, nt[1] + 0.022 * u, y)
        d[:, 1] = -0.0078 * u * w
    elif nome in ('labbra', 'bocca'):
        fuori = _sal(L['yb'] + 0.034 * u, L['yb'] + 0.018 * u, y)       # solo le labbra, non l'interno della bocca
        if nome == 'labbra':
            dz = z - zb
            e = np.sqrt((x / (0.043 * u)) ** 2 + (dz / (0.024 * u)) ** 2)
            w = _camp(e, 1.0) * fuori
            gonfio = np.clip(np.abs(dz) / (0.007 * u), 0, 1)              # la linea di contatto resta chiusa
            d[:, 1] = -0.0036 * u * w * (0.35 + 0.65 * gonfio)
            d[:, 2] = dz * 0.36 * w
        else:
            e = np.sqrt((x / (0.066 * u)) ** 2 + ((z - zb) / (0.034 * u)) ** 2)
            w = _camp(e, 1.0) * fuori
            d[:, 0] = x * 0.29 * w
            d[:, 1] = 0.0016 * u * w * np.clip(np.abs(x) / (0.03 * u), 0, 1)     # gli angoli seguono la curva del viso
    elif nome in ('occhi', 'taglio'):
        for s, E in ((1, L['occhio_s']), (-1, L['occhio_d'])):
            r = co - E
            lato = r[:, 0] * s                                   # verso la tempia
            lon = np.sqrt((lato * 0.72) ** 2 + r[:, 2] ** 2)
            avanti = _sal(0.012, -0.004, r[:, 1])
            if nome == 'occhi':
                w = _camp(lon, 0.031 * u) * avanti
                sp = np.zeros_like(co)
                sp[:, 2] = r[:, 2] * 0.38 * w
                sp[:, 0] = r[:, 0] * 0.07 * w
            else:
                w = _camp(np.sqrt((lato * 0.5) ** 2 + r[:, 2] ** 2), 0.036 * u) * avanti
                t = np.clip(lato / (0.024 * u), -1.2, 1.6)
                sp = np.zeros_like(co)
                sp[:, 2] = np.where(t > 0, 0.0068 * t, 0.0020 * t) * u * w
            # la palpebra scorre sul globo: stessa distanza dal centro dell'occhio
            n0 = np.linalg.norm(r, axis=1)
            q = r + sp
            q *= (n0 / np.maximum(np.linalg.norm(q, axis=1), 1e-9))[:, None]
            vicino = _sal(1.75 * L['raggio'], 1.25 * L['raggio'], n0)[:, None]      # lontano dal globo: spostamento semplice
            d += (q - r) * vicino + sp * (1 - vicino)
    elif nome == 'arcata':
        zs = ze + 0.024 * u
        w = _camp(z - zs, 0.030 * u) * _sal(0.0, 0.016 * u, np.abs(x)) * _sal(0.112 * u, 0.085 * u, np.abs(x)) * davanti
        w *= _sal(ze + 0.004 * u, ze + 0.013 * u, z)                       # le palpebre restano dove sono
        d[:, 2] = 0.0076 * u * w
    else:
        raise KeyError(nome)
    return d


def espressione(co, no, L, sorriso, fronte):
    """Spostamento (n×3) che toglie il broncio alla forma di partenza: gli angoli della bocca salgono di un paio di millimetri
    (un accenno di sorriso, non di più: è gente che va in battaglia) e l'inizio delle sopracciglia si distende."""
    x, y, z = co[:, 0], co[:, 1], co[:, 2]
    d = np.zeros_like(co)
    u, zb = L['u'], L['zb']
    ze = float(L['occhio_s'][2])
    fuori = _sal(L['yb'] + 0.040 * u, L['yb'] + 0.022 * u, y)
    davanti = _sal(0.0, -0.05, y)
    for s in (1, -1):
        w = _camp(np.sqrt(((x - s * 0.0285 * u) * 0.9) ** 2 + ((z - zb) * 1.25) ** 2), 0.024 * u) * fuori * sorriso
        d[:, 2] += 0.0034 * u * w
        d[:, 0] += s * 0.0012 * u * w
        d[:, 1] += 0.0006 * u * w
        # la guancia si solleva appena
        w = _camp(np.hypot(x - s * 0.055 * u, z - (zb + 0.026 * u)), 0.030 * u) * davanti * sorriso
        d += no * (0.0014 * u * w)[:, None]
        w = _camp(np.hypot(x - s * 0.016 * u, z - (ze + 0.024 * u)), 0.024 * u) * davanti * fronte * _sal(ze + 0.004 * u, ze + 0.014 * u, z)
        d[:, 2] += 0.0030 * u * w
    return d


def rilassa(ob, altri, sorriso=1.0, fronte=1.0):
    """Applica `espressione` alla forma di base del corpo, delle sopracciglia, delle ciglia e delle barbe. Prima delle chiavi di
    forma e dei capi."""
    per_nome = {o.name: o for o in altri}
    L = misure(_matrice(ob, 'co'), _matrice(per_nome['occhi'], 'co'))
    for o in [ob] + [q for q in altri if q.name in ('sopracciglia', 'ciglia') or q.name.startswith('capo_barba')]:
        co = _matrice(o, 'co')
        o.data.vertices.foreach_set('co', (co + espressione(co, _matrice(o, 'normal'), L, sorriso, fronte)).ravel())
        o.data.update()


# capigliature e barba seguono solo la forma larga del viso
SEGUONO = {'capelli': ('mascella', 'zigomi', 'guance')}
SEGUONO.update({b: ('mascella', 'mento', 'zigomi', 'guance', 'labbra', 'bocca') for b in ('barba', 'baffi', 'pizzetto', 'eremita')})


def _matrice(o, che):
    v = np.empty(len(o.data.vertices) * 3)
    o.data.vertices.foreach_get(che, v)
    return v.reshape(-1, 3)


def crea_volti(ob, altri):
    """Aggiunge le chiavi `viso_*` al corpo, a sopracciglia e ciglia, alla barba e alle capigliature che toccano il viso.
    altri: oggetti già legati allo scheletro (occhi, sopracciglia, ciglia, capo_barba__* e le altre barbe, capo_capelli_*)."""
    per_nome = {o.name: o for o in altri}
    pelle = _matrice(ob, 'co')
    L = misure(pelle, _matrice(per_nome['occhi'], 'co'))
    fatte = 0
    for o in [ob] + list(altri):
        if o.name == 'occhi':
            continue
        nomi = NOMI
        if o.name.startswith('capo_'):
            nomi = SEGUONO.get(o.name[5:].split('_')[0], ())
        co, no = _matrice(o, 'co'), _matrice(o, 'normal')
        for nome in nomi:
            d = campo(nome, co, no, L)
            mossi = np.abs(d).max(1) > 2e-5
            if not mossi.any():
                continue
            if not o.data.shape_keys:
                o.shape_key_add(name='Basis')
            k = o.shape_key_add(name=PREFISSO + nome)
            k.data.foreach_set('co', (co + d * mossi[:, None]).ravel())
            k.slider_min, k.value = -1.0, 0.0
            fatte += 1
    return fatte
