#!/usr/bin/env python3
"""Il copione per filmare le armi leggendarie di una classe, un pezzetto l'una:
  tools/banco/filma.sh 4141 Kaede armi "$(python3 tools/banco/copioni_anime.py lama [arma …])"      (lama Kaede, monaco Monachino, ombra Ombrina, mistico Mistichina; FPS dall'ambiente)
La Luna Prigioniera si gira da sola, nella Cripta: nel Giardino, blu su blu, si perde."""
import os, sys
FPS = int(os.environ.get("FPS", 24)); cls = sys.argv[1]; solo = sys.argv[2:]
S, E, P = "statua_muschio", "tigre_sole_rovente", "fantoccio"
prova, X0, Z0 = {"lama": ("cripta", 0, 32), "monaco": ("forgia", 0, 32), "ombra": ("cripta", 0, 32), "mistico": ("cripta", 0, 32) if solo == ["luna"] else ("giardino", 0, 99)}[cls]
def a(x, z): return f"prova_tp {X0 + x:.1f} {Z0 + z:.1f}"
def branco(tipo, n, r, x=0.0, z=0.0): return f"{a(x, z)};/spawn {tipo} {n} {r}"
def vista(gira=0.0, su=0.34, lontano=9.0): return f"dietro {gira};visuale 0 {su} {lontano};dietro {gira}"
fatte = []
def scena(nome, quanti, prima, azione):
    if nome not in solo if solo else nome == "luna": return ""
    fatte.append(nome)          # la prima volta la sala è piena: si svuota per bene, sennò qualcuno entra in scena
    return ";buio;" + "/sgombra;" + ";".join(["/uccidi"] * (16 if len(fatte) == 1 else 4)) + f";/heal;/anima {nome};/ricarica;attendi 4.5;{prima};/ricarica;vedi;attendi 0.15;ripresa {nome} {round(quanti * FPS / 24)};{azione}"
T = lambda *l: ";".join(f"tecnica {q}" if isinstance(q, str) and not q.startswith("/") and q not in ("bersaglio",) else (f"attendi {q}" if not isinstance(q, str) else q) for q in l)
C = {
 "lama": [
  scena("passatuono", 85, ";".join([branco("servo_senza_nome", 5, 1.8, 0, 1.5), branco(S, 1, 0.8, 0, 1.5), a(0, -8.5), "attendi 0.4;bersaglio", vista()]), T(0.3, "carica", 3.4)),
  scena("chiodo", 125, ";".join([branco(S, 3, 2.4), "attendi 1.6;bersaglio", vista(), "/segni"]), T("bersaglio", 0.1, "lama_tuono", 1.05, "squarcio", 0.95, "squarcio", 0.95, "fendente", 0.95, "squarcio", 1.4)),
  scena("frana", 80, ";".join([branco(S, 2, 2.4), "/spawn servo_senza_nome 4 3;attendi 1.4;bersaglio", vista(), "/segni"]), T("bersaglio", 0.1, "martello_monte", 3.4)),
  scena("monte", 120, ";".join([branco(S, 1, 0.3, 0.8, 9), branco("servo_senza_nome", 2, 0.6, -2, 10), a(0, 0), "attendi 0.2;bersaglio", vista(0.15, 0.32, 8)]), T("radici_monte", 3.0, "/segni", "bersaglio", "martello_monte", 2.6))],
 "monaco": [
  scena("gru", 80, ";".join([branco(S, 1, 0.4, 0, -5), branco("armigero_trono", 2, 1.5, 5, 4), branco("armigero_trono", 2, 1.5, -5, 4), a(0, -6.5), "attendi 0.4;bersaglio", vista()]), T(0.2, "calcio_gru", 0.95, "calcio_gru", 2.4)),
  scena("centounesimo", 80, ";".join([branco(S, 3, 2.0), "/spawn armigero_trono 3 2.4", a(0, -5), "attendi 0.9;bersaglio", vista(), "/segni"]), T("bersaglio", 0.1, "raffica", 3.4)),
  scena("fornace", 135, ";".join([branco(S, 1, 0.3, 0, 3.5), branco("armigero_trono", 1, 0.4, 4, 4), branco("armigero_trono", 1, 0.4, -4, 4), a(0, 0.5), "attendi 0.9;bersaglio", vista(0, 0.40, 8)]), T("pelle_bronzo", 0.7, "calcio_gru", 0.95, "/segni", "bersaglio", "raffica", 1.2, "/segni", "pugno_ferro", 0.9, "pelle_bronzo", 2.4)),
  scena("fiore", 105, ";".join([branco(S, 1, 0.4, 0, 3), branco("armigero_trono", 3, 2.0, 0, 5), a(0, 0), "attendi 1.0;bersaglio", vista(0, 0.46, 9), "/segni"]), T("bersaglio", 0.1, "vortice_interiore", 1.3, "calcio_gru", 0.95, "calcio_gru", 2.2))],
 "ombra": [
  scena("serpi", 85, ";".join([branco(P, 1, 0.1, 0, 2.0), branco(P, 1, 0.1, 5.0, 3.6), branco(P, 1, 0.1, -5.0, 3.2), branco(P, 1, 0.1, 0.4, 7.4), a(0, 0), "attendi 0.4;bersaglio", vista(0.12, 0.55, 7.8), "/segni"]), T("bersaglio", 0.1, "taglio_finale", 3.6)),
  scena("mezzanotte", 120, ";".join([branco(P, 1, 0.1, 0, 1), a(0, -5.5), "attendi 0.4;bersaglio", vista(0.70, 0.30, 7.2)]), T(0.2, "passo_ombra", 0.8, "colpo_rapido", 0.9, "colpo_rapido", 0.9, "ventaglio", 0.9, "colpo_rapido", 1.5)),
  scena("airone", 95, ";".join([branco(P, 1, 0.1, 0, 0), branco(P, 1, 0.1, 0.8, 3.6), branco(P, 1, 0.1, -0.8, 7.2), a(0, -5.0), "attendi 0.4;bersaglio", vista(0.42, 0.24, 6.6), "/segni"]), T("bersaglio", 0.1, "freccia_perforante", 1.9, "/ricarica", "/segni", "bersaglio", "freccia_perforante", 1.9)),
  scena("autunno", 125, ";".join([branco(P, 1, 0.1, 0, 0), branco(P, 1, 0.1, 2.2, 1.8), branco(P, 1, 0.1, -2.2, 1.8), a(0, -4.6), "attendi 0.4;bersaglio", vista(0.50, 0.40, 5.8)]), T("pioggia_frecce", 2.2, "/ricarica", "/segni", "bersaglio", "freccia_perforante", 3.2))],
 "mistico": [
  scena("luna", 135, ";".join([branco(P, 1, 0.1, 0, 0), branco(P, 1, 0.1, -3.2, 2.6), branco(P, 1, 0.1, 3.4, 2.2), a(0, -5.6), "attendi 0.4;bersaglio", vista(0.42, 0.11, 8.8)]), T("sfera_celeste", 1.3, "sfera_celeste", 1.3, "sfera_celeste", 3.2)),
  scena("ultima", 125, ";".join([branco(P, 1, 0.1, 0, 0), a(0, -6.5), "attendi 0.4;bersaglio", vista(0.55, 0.10, 10), "/segni"]), T("bersaglio", 0.1, "giudizio_cielo", 1.65, "/segni", "bersaglio", "/risorsa", 0.1, "giudizio_cielo", 1.65, "/segni", "bersaglio", "/risorsa", 0.1, "giudizio_cielo", 2.0)),
  scena("sasso", 92, ";".join([branco(P, 1, 0.1, 0, 0), branco(P, 1, 0.1, -3.8, 1.6), branco(P, 1, 0.1, -1.4, 5.0), branco(P, 1, 0.1, 2.6, 3.2), branco(P, 1, 0.1, -5.0, 6.4), a(0, -5.5), "attendi 0.4;bersaglio", vista(0.22, 0.40, 8.0)]), T("dardo_luce", 1.5, "dardo_luce", 2.4)),
  scena("ciliegio", 95, ";".join([branco(E, 1, 0.3, 1.0, 5), a(0, 0), "/vita 45;attendi 0.5;bersaglio", vista(0.12, 0.20, 6.8)]), T("tocco_curativo", 1.7, "dardo_luce", 1.1, "dardo_luce", 1.6)),
  scena("specchio", 100, ";".join([branco(E, 2, 1.0, 0, 5), a(0, 0), "attendi 0.6;bersaglio", vista(0.12, 0.26, 7.5)]), T("scudo_giada", 1.7, "dardo_luce", 0.9, "/ricarica", "scudo_giada", 2.2))],
}[cls]
print(f"/immortale;/prova {prova} 12;finche_prova;attendi 1.0;chiudi;{a(0, 0)};attendi 0.6;tecniche 1" + "".join(C))
