#!/usr/bin/env python3
"""I dieci obelischi (Blocco 38): ogni pietra tiene prigioniera una voce, e quando la si rompe si rompe davvero.

    python3 tools/effetti/obelischi.py --tieni CARTELLA                            # li rifà tutti (un paio di minuti l'uno) → godot/modelli/obelischi.glb, godot/dati/obelischi.json
    python3 tools/effetti/obelischi.py --tieni CARTELLA --solo obelisco_minore     # uno solo; gli altri li prende dalla cartella dove si tengono quelli già fatti
    … --fitta                                                                      # riprende la pelle fitta dell'ultima volta e rifà tagli, triangoli e luce: un paio di minuti
    … --attorno                                                                    # rifà soltanto quello che sta attorno alla pietra (funi, pose, nucleo, strisce): pochi secondi
    … --rimonta                                                                    # non scolpisce niente: rimette insieme quelli già fatti (di chi ha solo la bozza, la bozza)
    … --bozza --foto CARTELLA                                                      # alla svelta e a grana grossa, coi fogli da guardare: intero, e ai quattro tempi della rottura

COM'È FATTO UNO: una funzione (lupo, canne…) che è la pietra intera, e la sua ricetta in fondo al file: dove si spacca (`conca`, `piano_rotto`), in che ordine, da che parte cadono i pezzi,
dov'è il nucleo, il bavaglio (fune, catene…: mesh a parte, che contano come pezzi anche loro). Tagliare, chiudere le facce rotte e calcolare la luce lo fa spacca.py; il volo dei pezzi lo fa
lo shader (obelisco_volo.gdshaderinc) coi numeri di obelischi.json. I tempi sono i quattro del server: 1 = 80% di vita, 2 = 60%, 3 = 40%, 4 = 20%.
COME SI FA L'UNDICESIMO: note/mostri.md, «Gli obelischi».
"""
import json, os, pickle, sys, time
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V  # noqa: E402
from statue import liscio  # noqa: E402
import scolpisci  # noqa: E402
from oggetti import veduta  # noqa: E402
from spacca import _ruota, luce_dentro, posa, quota, spacca, unisci6  # noqa: E402
from rada import scolpisci_fine  # noqa: E402
from obelischi_attrezzi import adagia, rumore  # noqa: E402
from obelischi_piana import _abisso, _lupo  # noqa: E402
from obelischi_selva import _canne, _giada_marcia  # noqa: E402
from obelischi_distesa import _miraggio, _sabbia  # noqa: E402
from obelischi_vestigia import _cenere, _trono  # noqa: E402
from obelischi_lago import _ninfee, _specchio  # noqa: E402

OBELISCHI = {"obelisco_minore": _lupo, "obelisco_abisso": _abisso, "obelisco_canne": _canne, "obelisco_giada_marcia": _giada_marcia, "obelisco_sabbia": _sabbia, "obelisco_miraggio": _miraggio,
             "obelisco_cenere": _cenere, "obelisco_trono": _trono, "obelisco_ninfee": _ninfee, "obelisco_specchio": _specchio}


# ------------------------------------------------------------------ dalla ricetta alla mesh
G_ = 11.5                                                           # la gravità dei pezzi: la stessa dello shader


def fai(nome, bozza=False, pietra=None, cassa=None, riusa=False):
    """`pietra`: quella già scolpita e spaccata, se si rifanno soltanto funi, pose, nucleo e strisce."""
    t0 = time.time(); r = OBELISCHI[nome](); storto = r.get("storto"); casa = (lambda q: np.asarray(q, float)) if storto is None else (lambda q: np.asarray(q, float) @ storto.T); fonti = [tuple(casa(q[:3])) + (q[3],) for q in r["fonti"]]; lento = 1.7 if bozza else 1.0
    rotture = r["rotture"]; intera = not rotture                                 # (il boccio: niente da spaccare, si aprono i petali)
    guscio = pietra if pietra is not None else sana(r, lento, fonti) if intera else spacca(r["f"], r["scatola"], r["passo"] * lento, r["triangoli"], [q["taglio"] for q in rotture], [q["tempo"] for q in rotture], fonti, forza=r.get("forza", 0.10), maglia=0.095, importa=r.get("importa"), cassa=cassa, riusa=riusa)
    cuore = r["cuore"]; cuore = (casa(cuore[0]), casa(cuore[1])) + cuore[2:]
    terra = quota(r["terra"]); voci = list(rotture); forme = [guscio]; numeri = []
    for q in r["aggiunte"]:
        voci.append(q); forma = unisci6(q["forma"]); q["anelli"] = forma[5][:, 0].copy() if len(q["forma"]) > 5 and "apre" not in q else None; forma[5][:, 0] = 0 if q.get("fermo") else len(voci); forma[5][:, 1] = np.where(forma[2][:, 1] > 0.5, np.maximum(forma[5][:, 1], 9.0), 0.0); forme.append(forma)
    tutto = unisci6(*forme)
    for k, q in enumerate(voci, 1):
        p = tutto[0][tutto[5][:, 0] == k]
        if q.get("poggia"):                                                     # sta per terra da sola: segue il pendio
            m = (p.min(0) + p.max(0)) / 2 if len(p) else V(0, 0, 0); numeri.append(dict(perno=list(m), tempo=-1, arrivo=list(m), durata=0.0, asse=[0, 1, 0], angolo=0.0)); continue
        perno, arrivo, asse, ang = posa(p, terra, q["verso"], q["quanto"], q.get("gradi", (60, 125)), 100 + k, q.get("affonda", 0.05), perno=q.get("perno")); da = perno + V(0, q.get("sospeso", 0.0), 0)
        if q.get("anelli") is not None:                                         # la fune, a terra, si adagia
            arrivo = arrivo - V(0, 0.10, 0); m = tutto[5][:, 0] == k; tutto[5][m, 1] = adagia((p - perno) @ _ruota(asse, ang).T + arrivo, q["anelli"], terra)
        if q.get("tela"):                                                       # la stoffa, a terra, si affloscia: ogni punto scende quasi fino al suolo
            m = tutto[5][:, 0] == k; w = (p - perno) @ _ruota(asse, ang).T + arrivo; tutto[5][m, 1] = np.maximum(w[:, 1] - terra(w) - 0.03 - q.get("mucchio", 0.12) * rumore(w * V(1, 0.4, 1), 2.6, k), 0)
        giu = max(da[1] - arrivo[1], 0.05); via = 0.9 if q["tempo"] > 1 else 2.2; durata = (via + np.sqrt(via * via + 2 * G_ * giu)) / G_
        if "apre" in q:                                                         # un petalo: nel cadere dura quanto ci mette la sua punta
            durata = 0.62 + 0.10 * (k % 4)
        numeri.append(dict(perno=list(perno), tempo=q["tempo"], arrivo=list(arrivo), durata=durata, asse=list(asse), angolo=float(ang), sospeso=-q["apre"] if "apre" in q else q.get("sospeso", 0.0), **({"libero": q["libero"]} if "libero" in q else {})))
    carte = [dict(da=list(q["da"]), fuori=list(q["fuori"]), largo=q["largo"], lungo=q["lungo"], tempo=q["tempo"]) for q in r["carte"]]
    schegge_ = [list((cuore[0][cuore[5][:, 0] == k].min(0) + cuore[0][cuore[5][:, 0] == k].max(0)) / 2) for k in range(int(cuore[5][:, 0].max()) + 1)]
    dati = dict(altezza=r["altezza"], **{x: r[x] for x in ("note", "tavole", "morsi") if x in r}, pezzi=numeri, carte=carte, cuore=dict(centro=list(casa(r["centro"])), schegge=schegge_), luce=list(casa(r["luce"])))
    print("%s: %d triangoli (guscio %d, cuore %d), %d pezzi, %.0f s" % (nome, len(tutto[3]) + len(cuore[3]), len(tutto[3]), len(cuore[3]), len(numeri), time.time() - t0)); return dict(guscio=tutto, cuore=cuore, dati=dati, pietra=guscio)


def sana(r, lento, fonti):
    """Chi non ha lastroni da perdere: scolpito e basta, con la luce del nucleo."""
    p, n, c, fa = scolpisci_fine(r["f"], *r["scatola"], r["passo"] * lento, r["triangoli"], luce=(0.05, 0.16, 0.45), largo=0.08, intera=200); voce = luce_dentro(p, n, r["f"], fonti); return p, n, c, fa, np.stack([voce, 0 * voce], 1), np.stack([0 * voce, 0 * voce + 9.0], 1)


def rompi(forma, dati, tempi, morte=-1.0):
    """La stessa mossa dello shader (obelisco_volo.gdshaderinc), per guardare le rotture senza accendere il gioco. `tempi`: secondi passati da ognuna delle quattro."""
    p, n = forma[0].copy(), forma[1].copy(); k = forma[5][:, 0].astype(int)
    for i, q in enumerate(dati["pezzi"], 1):
        if q["tempo"] < 1 or not (k == i).any():
            continue
        m = k == i; t = morte if q["tempo"] == 5 else tempi[q["tempo"] - 1]; pe, ar = V(*q["perno"]), V(*q["arrivo"]); alza = q.get("sospeso", 0.0); su = V(0, max(alza, 0), 0) * np.clip(t / 1.2, 0, 1); prima = np.eye(3)
        if alza < 0:                                                           # il petalo si apre sul suo perno
            prima = _ruota(V(pe[2], 0, -pe[0]) / np.hypot(pe[0], pe[2]), -alza * np.clip(t / 0.8, 0, 1) * (1 - np.clip(morte / q["durata"], 0, 1)))
        if alza:
            t = morte
        f = np.clip(t / q["durata"], 0, 1); R = _ruota(V(*q["asse"]), q["angolo"] * f) @ prima; c = pe + su; c = c + (ar - c) * f + V(0, 0.5 * G_ * q["durata"] ** 2 * f * (1 - f), 0); p[m] = (p[m] - pe) @ R.T + c; n[m] = n[m] @ R.T; p[m, 1] -= (1 - forma[2][m, 1]) * forma[5][m, 1] * liscio(0.6, 1.0, f)
    return (p, n) + tuple(forma[2:4])


def riverbero(g, largo=0.17, quanto=0.5):
    """La luce del nucleo che gira l'angolo: dalle labbra della fessura si spande sulla pelle lì attorno e si perde in due spanne. Si cammina di lato in lato, solo sulla pietra intera."""
    p, _, c, fa, uv, uv2 = g; pietra = (c[:, 1] > 0.5) & (uv2[:, 1] >= 0) & (uv[:, 0] >= 0); _, uno = np.unique(np.round(p / 0.0015).astype(np.int64), axis=0, return_inverse=True); uno = uno.reshape(-1)
    l = np.zeros(uno.max() + 1); np.maximum.at(l, uno[pietra], np.minimum(uv[pietra, 0], 1.6)); f = fa[pietra[fa].all(1)]; e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); calo = np.exp(-np.linalg.norm(p[e[:, 0]] - p[e[:, 1]], axis=1) / largo); a, b = uno[e[:, 0]], uno[e[:, 1]]
    for _ in range(14):
        n = l.copy(); np.maximum.at(n, a, l[b] * calo); np.maximum.at(n, b, l[a] * calo); l = n
    uv = uv.copy(); uv[pietra, 0] = np.maximum(uv[pietra, 0], quanto * l[uno[pietra]]); return p, g[1], c, fa, uv, uv2


def foglio(nome, fatto, cartella):
    from PIL import Image
    g, d = fatto["guscio"], fatto["dati"]; cu = fatto["cuore"]; L, A = 560, 900; viste = []; m = (d["altezza"] + 1.5) / A; no = [-1.0] * 4; fatto_ = [9.0] * 4
    insieme = lambda t, mo=-1.0: tuple(np.concatenate(v) for v in zip(*[(x[0], x[1], x[2]) for x in (rompi(g, d, t, mo), cu)])) + (np.concatenate([g[3], cu[3] + len(g[0])]),)
    for t, mo in ((no, -1), ([9, -1, -1, -1], -1), ([9, 9, -1, -1], -1), ([9, 9, 9, -1], -1), (fatto_, -1), (fatto_, 9)):
        viste.append(np.concatenate([veduta(insieme(t, mo), y, 14, L, A, centro=(0, d["altezza"] / 2 - 0.1, 0), misura=m) for y in (8, -48)], 0))
    os.makedirs(cartella, exist_ok=True); Image.fromarray(np.concatenate(viste, 1)).save(os.path.join(cartella, nome + ".png")); print("  foglio:", os.path.join(cartella, nome + ".png"))


def main():
    voci = {}; a = sys.argv[1:]
    while a:
        k = a.pop(0)[2:]; voci[k] = a.pop(0) if a and not a[0].startswith("--") else True
    radice = os.path.join(QUI, "..", ".."); tieni = voci.get("tieni"); bozza = bool(voci.get("bozza")); soli = str(voci["solo"]).split(",") if "solo" in voci else list(OBELISCHI); fatti = {}
    for nome in OBELISCHI:
        cassa = os.path.join(tieni, nome + (".bozza" if bozza else "") + ".pkl") if tieni else None
        if nome in soli and not voci.get("rimonta"):
            gia = pickle.load(open(cassa, "rb")) if voci.get("attorno") and cassa and os.path.exists(cassa) else {}; fatti[nome] = fai(nome, bozza, gia.get("pietra"), cassa and cassa.replace(".pkl", ".fitta"), bool(voci.get("fitta")))
            if cassa:
                os.makedirs(tieni, exist_ok=True); pickle.dump(fatti[nome], open(cassa, "wb"))
        elif cassa and os.path.exists(cassa):
            fatti[nome] = pickle.load(open(cassa, "rb"))
        elif cassa and os.path.exists(cassa.replace(".pkl", ".bozza.pkl")):
            fatti[nome] = pickle.load(open(cassa.replace(".pkl", ".bozza.pkl"), "rb")); print("  %s: c'è solo la bozza" % nome)
        else:
            print("manca", nome, "(si rifà senza --solo, o si dà --tieni)")
        if voci.get("foto") and nome in soli and nome in fatti:
            foglio(nome, fatti[nome], voci["foto"])
    if bozza and not voci.get("scrivi"):
        return
    if len(fatti) < len(OBELISCHI):                                         # un modello con dentro solo qualcuno farebbe sparire gli altri dal gioco
        print("non scrivo il modello: mancano", ", ".join(n for n in OBELISCHI if n not in fatti)); return
    forme = {}
    for nome, q in fatti.items():
        forme[nome] = riverbero(q["guscio"]); forme[nome + "_cuore"] = q["cuore"]
    dove = os.path.join(radice, "godot", "modelli", "obelischi.glb"); scolpisci.scrivi_glb(dove, forme); arrotonda = lambda x: {k: arrotonda(v) for k, v in x.items()} if isinstance(x, dict) else [arrotonda(v) for v in x] if isinstance(x, (list, tuple, np.ndarray)) else round(float(x), 4) if isinstance(x, (float, np.floating)) else x
    json.dump({n: arrotonda(q["dati"]) for n, q in fatti.items()}, open(os.path.join(radice, "godot", "dati", "obelischi.json"), "w"), ensure_ascii=False, separators=(",", ":")); print("%s: %.1f MB" % (dove, os.path.getsize(dove) / 1e6))


if __name__ == "__main__":
    main()
