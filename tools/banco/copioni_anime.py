#!/usr/bin/env python3
"""Il copione per filmare le armi leggendarie di una classe, un pezzetto l'una (quattro secondi circa):
  tools/banco/filma.sh 4141 Kaede armi "$(python3 tools/banco/copioni_anime.py lama [arma …])"      (lama Kaede, ombra Ombrina, mietitore Falco, negromante Ossana; FPS dall'ambiente)
Con PROVA=cripta|forgia|giardino si cambia scenario."""
import os, sys
FPS = int(os.environ.get("FPS", 24)); cls = sys.argv[1]; solo = sys.argv[2:]
S, E, P, G, N = "statua_muschio", "tigre_sole_rovente", "fantoccio", "armigero_trono", "servo_senza_nome"
DOVE = {"cripta": (0, 32), "forgia": (0, 32), "giardino": (0, 99)}
prova = os.environ.get("PROVA") or {"lama": "cripta", "ombra": "giardino", "mietitore": "cripta", "negromante": "forgia"}[cls]
X0, Z0 = DOVE[prova]
def a(x, z): return f"prova_tp {X0 + x:.1f} {Z0 + z:.1f}"
def branco(tipo, n, r, x=0.0, z=0.0): return f"{a(x, z)};/spawn {tipo} {n} {r}"
def sparsi(tipo, *posti): return ";".join(branco(tipo, 1, 0.1, x, z) for x, z in posti)
def vista(gira=0.0, su=0.34, lontano=9.0): return f"dietro {gira};visuale 0 {su} {lontano};dietro {gira}"
fatte = []
def scena(nome, quanti, prima, azione):
    if solo and nome not in solo: return ""
    fatte.append(nome)          # la prima volta la sala è piena: si svuota per bene, sennò qualcuno entra in scena
    return ";buio;" + "/sgombra;" + ";".join(["/uccidi"] * (16 if len(fatte) == 1 else 4)) + f";/heal;/anima {nome};/ricarica;attendi 4.5;{prima};/ricarica;vedi;attendi 0.15;ripresa {nome} {round(quanti * FPS / 24)};{azione}"
T = lambda *l: ";".join(f"tecnica {q}" if isinstance(q, str) and not q.startswith("/") and " " not in q and q != "bersaglio" else (f"attendi {q}" if not isinstance(q, str) else q) for q in l)
R = ("/pieno", "/risorsa", "bersaglio", 0.1)          # il finale pronto, addosso a chi si ha davanti
C = {
 "lama": [
  scena("passatuono", 85, ";".join([branco(N, 5, 1.8, 0, 1.5), branco(S, 1, 0.8, 0, 1.5), a(0, -8.5), "attendi 0.4;bersaglio", vista()]), T(0.3, "carica", 3.4)),
  scena("chiodo", 130, ";".join([branco(S, 3, 2.4), "attendi 1.6;bersaglio", vista()]), T(*R, "lama_tuono", 1.45, "folgorata", 0.95, "folgorata", 0.95, "cerchio_saette", 0.95, "folgorata", 1.3)),
  scena("frana", 85, ";".join([branco(S, 2, 2.4), f"/spawn {N} 4 3;attendi 1.4;bersaglio", vista()]), T(*R, "frana", 3.6)),
  scena("monte", 110, ";".join([sparsi(S, (0.6, 5.5)), branco(N, 4, 2.4, 0, 6.5), a(0, -2.5), "attendi 0.3;bersaglio", vista(0.0, 0.36, 9.5)]), T("radici_monte", 0.95, "tieni 87 1.5", 2.2))],
 "ombra": [
  scena("serpi", 90, ";".join([sparsi(P, (0, 2.0), (5.0, 3.6), (-5.0, 3.2), (0.4, 7.4)), a(0, 0), "attendi 0.4;bersaglio", vista(0.12, 0.55, 7.8)]), T(*R, "taglio_finale", 3.7)),
  scena("mezzanotte", 125, ";".join([sparsi(P, (0, 1)), a(0, -5.5), "attendi 0.4;bersaglio", vista(0.70, 0.30, 7.2)]), T(0.2, "passo_ombra", 0.8, "colpo_rapido", 0.95, "colpo_rapido", 0.95, "ventaglio", 0.95, "colpo_rapido", 1.6)),
  scena("airone", 100, ";".join([sparsi(P, (0, 0.5), (3.4, 2.6), (-3.2, 3.4), (0.6, 6.2), (4.2, 7.2)), a(0, -6.0), "attendi 0.4;bersaglio", vista(0.16, 0.42, 8.0)]), T(*R, "richiamo", 4.0)),
  scena("autunno", 150, ";".join([sparsi(P, (0, 0), (2.8, 2.2), (-2.8, 2.0)), a(0, -5.6), "attendi 0.4;bersaglio", vista(0.30, 0.42, 7.0)]), T(0.1, "pioggia_frecce", 6.2))],
 "mietitore": [
  scena("testa", 110, ";".join([sparsi(N, (0, 1.8), (3.6, 4.6), (-3.6, 4.4), (0.8, 7.6), (-2.4, 8.4)), a(0, -1.4), "attendi 0.4;bersaglio", vista(0.10, 0.48, 9.0)]), T(*R, "decapitazione", 2.0, *R, "decapitazione", 2.4)),
  scena("covone", 130, ";".join([sparsi(G, (0, 5.0), (4.6, 3.6), (-4.6, 3.4), (3.0, 7.4), (-3.0, 7.2)), a(0, 0), "attendi 0.5;bersaglio", vista(0.0, 0.44, 9.0)]), T(0.1, "sudario", 1.6, "bersaglio", "primo_taglio", 0.95, "primo_taglio", 0.95, "andana", 1.8)),
  scena("corvi", 140, ";".join([sparsi(S, (0, 1)), a(0, -6.5), "attendi 0.4;bersaglio", vista(0.45, 0.24, 7.6)]), T(0.2, "balzo_corvo", 1.1, "primo_taglio", 0.95, "primo_taglio", 0.95, "primo_taglio", 0.95, "primo_taglio", 1.6)),
  scena("luna", 145, ";".join([sparsi(P, (0, 0), (-3.2, 2.6), (3.4, 2.2)), a(0, -5.6), "attendi 0.4;bersaglio", vista(0.42, 0.13, 8.8)]), T(*R, "luna_sangue", 1.35, *R, "luna_sangue", 1.35, *R, "luna_sangue", 3.0)),
  scena("gelo", 115, ";".join([branco(G, 3, 2.0, 0, 3.4), a(0, 0), "attendi 0.6;bersaglio", vista(0.0, 0.36, 8.0)]), T("/pieno", 0.1, "patto_sangue", 2.1, "/ricarica", "/pieno", "patto_sangue", 2.4))],
 "negromante": [
  scena("fame", 160, ";".join([branco(N, 6, 2.2, 0, 2.6), branco(S, 1, 0.3, 0.4, 3.0), a(0, -5.2), "attendi 0.5;bersaglio", vista(0.12, 0.42, 9.2)]), T(*R, "fauci_tomba", 6.4)),
  scena("dado", 100, ";".join([sparsi(P, (0, 0), (-3.8, 1.6), (-1.4, 5.0), (2.6, 3.2), (-5.0, 6.4)), a(0, -5.5), "attendi 0.4;bersaglio", vista(0.20, 0.38, 8.2)]), T(0.1, "punta_osso", 1.9, "bersaglio", "punta_osso", 2.4)),
  scena("ciliegio", 105, ";".join([branco(E, 1, 0.3, 1.0, 5), a(0, 0), "/vita 45;attendi 0.5;bersaglio", vista(0.12, 0.20, 6.8)]), T("/pieno", 0.1, "trasfusione", 1.7, "filo_anime", 1.0, "filo_anime", 1.6)),
  scena("osso", 110, ";".join([branco(G, 3, 1.4, 0, 4), a(0, 0), "attendi 0.6;bersaglio", vista(0.10, 0.34, 8.0)]), T("/pieno", 0.1, "gabbia_ossa", 2.0, "/ricarica", "gabbia_ossa", 2.4))],
}[cls]
print(f"/immortale;/prova {prova} 12;finche_prova;attendi 1.0;chiudi;{a(0, 0)};attendi 0.6" + "".join(C))
