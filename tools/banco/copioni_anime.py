#!/usr/bin/env python3
"""Il copione per filmare le armi leggendarie di una classe, un pezzetto l'una (quattro secondi circa):
  tools/banco/filma.sh 4141 Kaede armi "$(python3 tools/banco/copioni_anime.py lama [arma …])"      (lama Kaede, ombra Ombrina, mietitore Falco, negromante Ossana; FPS dall'ambiente)
Con `mano` al posto delle armi filma cinque secondi di lotta senza arma leggendaria.
Con `segreti [id …]` filma i Segreti della Via (note/segreti.md) invece delle armi: `copioni_anime.py lama segreti punto_debole`.
Con PROVA=cripta|forgia|giardino si cambia scenario."""
import math, os, sys
FPS = int(os.environ.get("FPS", 24)); cls = sys.argv[1]; solo = sys.argv[2:]
SEGRETI = "segreti" in solo; solo = [q for q in solo if q != "segreti"]
S, E, P, G, N = "statua_muschio", "tigre_sole_rovente", "fantoccio", "armigero_trono", "servo_senza_nome"
DOVE = {"cripta": (0, 32), "forgia": (0, 32), "giardino": (0, 99)}
prova = os.environ.get("PROVA") or {"lama": "cripta", "ombra": "giardino", "mietitore": "cripta", "negromante": "forgia"}[cls]
X0, Z0 = DOVE[prova]
def a(x, z): return f"prova_tp {X0 + x:.1f} {Z0 + z:.1f}"
def branco(tipo, n, r, x=0.0, z=0.0): return f"{a(x, z)};/spawn {tipo} {n} {r}"
def sparsi(tipo, *posti): return ";".join(branco(tipo, 1, 0.1, x, z) for x, z in posti)
def vista(gira=0.0, su=0.34, lontano=9.0): return f"dietro {gira};visuale 0 {su} {lontano};dietro {gira}"
fatte = []
def scena(nome, quanti, prima, azione, arma=None):
    if nome not in solo if solo else nome == "mano": return ""
    fatte.append(nome)          # la prima volta la sala è piena: si svuota per bene, sennò qualcuno entra in scena
    return ";buio;" + "/sgombra;" + ";".join(["/uccidi"] * (16 if len(fatte) == 1 else 4)) + f";/heal;{arma or ('/anima nessuna;/segreto nessuno;/segreto ' if SEGRETI else '/anima ') + nome};/ricarica;attendi 4.5;{prima};/ricarica;vedi;attendi 0.15;ripresa {nome} {round(quanti * FPS / 24)};{azione}"
T = lambda *l: ";".join(f"tecnica {q}" if isinstance(q, str) and not q.startswith("/") and " " not in q and q != "bersaglio" else (f"attendi {q}" if not isinstance(q, str) else q) for q in l)
R = ("/pieno", "/risorsa", "bersaglio", 0.1)          # il finale pronto, addosso a chi si ha davanti
# `mano`: cinque secondi di lotta com'è adesso, senza arma leggendaria (note/mano.md): il lampo acceso, il branco carico, e poi gioca da sé
def mano(via, n=8): return scena("mano", 125, ";".join([branco(N, n, 3.4, 0, 2.4), a(0, -2.0), "/pieno;/lampo;/slancio 4;/risorsa;attendi 0.3;bersaglio", vista(0.0, 0.42, 9.5)]), T("combatti 5.4"), f"/anima nessuna;/via {via}")
ANIME = {
 "lama": lambda: [
  mano("fulmine"),
  scena("passatuono", 64, ";".join([branco(N, 5, 1.8, 0, 1.5), branco(S, 1, 0.8, 0, 1.5), a(0, -8.5), "attendi 0.4;bersaglio", vista()]), T(0.3, "carica", 3.4)),
  scena("chiodo", 118, ";".join([sparsi(P, (0, 1.6), (3.0, 3.4), (-3.0, 3.2)), a(0, -2.2), "attendi 0.4;bersaglio", vista(0.16, 0.36, 9.0)]), T(*R, "lama_tuono", 1.45, "folgorata", 0.95, "folgorata", 0.95, "cerchio_saette", 0.95, "folgorata", 1.3)),
  scena("frana", 80, ";".join([sparsi(P, (0, 2.0), (2.4, 3.4), (-2.4, 3.6)), branco(N, 3, 1.6, 0, 4.6), a(0, -4.6), "attendi 0.5;bersaglio", vista(0.10, 0.36, 9.0)]), T(*R, "frana", 3.6)),
  scena("monte", 104, ";".join([sparsi(P, (1.6, 0.4), (-1.8, 2.6), (1.4, 5.0)), branco(N, 3, 2.0, 0, 2.0), a(0, -7.5), "attendi 0.2;bersaglio", vista(0.0, 0.38, 9.5)]), T("radici_monte", 0.75, "tieni 87 1.35", 2.5))],
 "ombra": lambda: [
  mano("pugnali"),
  scena("serpi", 80, ";".join([sparsi(P, (0, 2.0), (5.0, 3.6), (-5.0, 3.2), (0.4, 7.4)), a(0, 0), "attendi 0.4;bersaglio", vista(0.12, 0.55, 7.8)]), T(*R, "taglio_finale", 3.7)),
  scena("mezzanotte", 115, ";".join([sparsi(P, (0, 1)), a(0, -5.5), "attendi 0.4;bersaglio", vista(0.45, 0.36, 7.6)]), T(0.2, "passo_ombra", 0.8, "colpo_rapido", 0.95, "colpo_rapido", 0.95, "ventaglio", 0.95, "colpo_rapido", 1.6)),
  scena("airone", 84, ";".join([sparsi(P, (0, 0.5), (3.4, 2.6), (-3.2, 3.4), (0.6, 6.2), (4.2, 7.2)), a(0, -6.0), "attendi 0.4;bersaglio", vista(0.16, 0.42, 8.0)]), T(*R, "richiamo", 4.0)),
  scena("autunno", 132, ";".join([sparsi(P, (0, 0), (2.8, 2.2), (-2.8, 2.0)), a(0, -5.6), "attendi 0.4;bersaglio", vista(0.30, 0.42, 7.0)]), T(0.1, "pioggia_frecce", 6.2))],
 "mietitore": lambda: [
  mano("salasso"),
  # chi cade sta vicino, e le teste rotolano fino ai fantocci, che stanno fermi
  scena("testa", 84, ";".join([sparsi(P, (4.6, 4.4), (-4.4, 4.8), (0.6, 7.8), (-1.8, 9.4)), sparsi(N, (0, 1.6), (0.9, 1.9), (-0.9, 1.9)), a(0, -2.6), "attendi 0.25;bersaglio", vista(0.10, 0.50, 9.0)]), T(*R, "decapitazione", 3.8)),
  # i fantocci non si lasciano trascinare: le catene restano tese fra l'uno e l'altro, e si vedono
  scena("covone", 124, ";".join([sparsi(P, (0, 2.2), (4.2, 3.6), (-4.2, 3.4), (2.6, 7.0), (-2.6, 6.8)), a(0, -0.6), "attendi 0.4;bersaglio", vista(0.12, 0.52, 9.0)]), T(0.1, "sudario", 1.6, "bersaglio", "primo_taglio", 0.95, "primo_taglio", 0.95, "andana", 1.8)),
  scena("corvi", 122, ";".join([sparsi(S, (0, 1)), a(0, -6.5), "attendi 0.4;bersaglio", vista(0.45, 0.24, 7.6)]), T(0.2, "balzo_corvo", 1.1, "primo_taglio", 0.95, "primo_taglio", 0.95, "primo_taglio", 0.95, "primo_taglio", 1.6)),
  scena("luna", 128, ";".join([sparsi(P, (0, 0), (-3.2, 2.6), (3.4, 2.2)), a(0, -5.6), "attendi 0.4;bersaglio", vista(0.42, 0.13, 8.8)]), T(*R, "luna_sangue", 1.35, *R, "luna_sangue", 1.35, *R, "luna_sangue", 3.0)),
  scena("gelo", 108, ";".join([branco(G, 3, 2.0, 0, 3.4), a(0, 0), "attendi 0.6;bersaglio", vista(0.0, 0.36, 8.0)]), T("/pieno", 0.1, "patto_sangue", 2.1, "/ricarica", "/pieno", "patto_sangue", 2.4))],
 "negromante": lambda: [
  mano("ossario"),
  scena("fame", 140, ";".join([branco(N, 6, 2.2, 0, 2.6), branco(S, 1, 0.3, 0.4, 3.0), a(0, -5.2), "attendi 0.5;bersaglio", vista(0.12, 0.42, 9.2)]), T(*R, "fauci_tomba", 6.4)),
  scena("dado", 92, ";".join([sparsi(P, (0, 0), (-3.8, 1.6), (-1.4, 5.0), (2.6, 3.2), (-5.0, 6.4)), a(0, -5.5), "attendi 0.4;bersaglio", vista(0.20, 0.38, 8.2)]), T(0.1, "punta_osso", 1.9, "bersaglio", "punta_osso", 2.4)),
  scena("ciliegio", 92, ";".join([branco(E, 1, 0.3, 1.0, 5), a(0, 0), "/vita 45;attendi 0.5;bersaglio", vista(0.12, 0.20, 6.8)]), T("/pieno", 0.1, "trasfusione", 1.7, "filo_anime", 1.0, "filo_anime", 1.6)),
  scena("osso", 100, ";".join([branco(G, 3, 1.4, 0, 4), a(0, 0), "attendi 0.6;bersaglio", vista(0.10, 0.34, 8.0)]), T("/pieno", 0.1, "gabbia_ossa", 2.0, "/ricarica", "gabbia_ossa", 2.4))],
}
anello = lambda tipo, n, r, z=0.0: sparsi(tipo, *((r * math.sin(i * 6.283 / n + 0.4), z + r * math.cos(i * 6.283 / n + 0.4)) for i in range(n)))
SEGRETE = {
 "lama": lambda: [
  scena("affamata", 60, ";".join([sparsi(P, (0, 1.6), (3.4, 4.0), (-3.6, 3.2), (5.2, 7.6), (-4.8, 7.8), (0.4, 9.4), (1.6, 6.2)), a(0, -1.6), "attendi 0.4;/pieno;bersaglio", vista(0.10, 0.50, 9.0)]), T(0.2, "folgorata", 1.0, "/pieno", "folgorata", 1.3)),
  scena("sette_passaggi", 66, ";".join([sparsi(P, (0, 0), (3.4, 2.8), (-2.6, 4.6), (2.8, 7.0), (-3.4, 8.6), (1.6, 10.6), (-1.4, 12.6)), a(0, -4.6), "attendi 0.4;bersaglio", vista(0.10, 0.52, 10.0)]), T(0.3, "cavalca_fulmine", 2.4)),
  scena("chi_tocca", 96, ";".join([branco(G, 4, 1.6, 0, 1.8), a(0, 0), "attendi 0.6;bersaglio", vista(0.0, 0.36, 8.0)]), T(0.4, "colpo_roccia", 1.1, "colpo_roccia", 1.1, "scossa_monte", 1.2)),
  scena("punto_debole", 140, ";".join([sparsi(P, (0, 1.4)), a(0, -1.0), "attendi 0.4;bersaglio", vista(0.6, 0.26, 6.4)]), T(0.1, *(["colpo_roccia", 0.95] * 6))),
  scena("radici_lunghe", 70, ";".join([anello(N, 9, 9.4), a(0, 0), "/punti;attendi 0.3", vista(0.0, 0.62, 12.0)]), T(0.2, "radici_monte", 2.6)),
  scena("fino_osso", 64, ";".join([sparsi(P, (0, 2.4)), a(0, -1.0), "/punti;attendi 0.3;bersaglio", vista(0.35, 0.30, 7.4)]), T(0.2, "radici_monte", 2.4)),
  scena("seconda_pelle", 56, ";".join([branco(G, 2, 1.0, 0, 2.0), a(0, 0), "attendi 0.5;bersaglio", vista(0.5, 0.24, 6.4)]), T(0.4, "/vita 34", 1.9))],
 "ombra": lambda: [
  scena("danza_larga", 66, ";".join([sparsi(P, (0, 2.2)), anello(P, 6, 6.4, 2.2), a(0, 0), "attendi 0.4;bersaglio", vista(0.10, 0.60, 10.0)]), T(0.2, "danza_lame", 2.5)),
  scena("quattr_occhi", 60, ";".join([sparsi(P, (0, 2.0)), a(0, 0), "attendi 0.4;bersaglio", vista(0.5, 0.28, 6.6)]), T(0.2, "danza_lame", 2.2)),
  scena("non_cero", 72, ";".join([branco(G, 2, 0.8, 0, 2.0), a(0, 0), "attendi 0.5;bersaglio", vista(0.5, 0.26, 6.8)]), T(0.1, "/immortale", "/vita 25.5", 2.6, "/immortale")),
  scena("punta_lunga", 72, ";".join([sparsi(P, (0, 1.0), (0.2, 4.2), (-0.2, 7.2)), a(0, -7.0), "attendi 0.4;bersaglio", vista(0.55, 0.30, 7.6)]), T(0.2, "freccia_piantata", 1.1, "freccia_piantata", 1.4)),
  scena("temporale", 72, ";".join([sparsi(P, (0, 0)), anello(P, 6, 6.6), a(0, -9.0), "attendi 0.4;bersaglio", vista(0.10, 0.50, 9.0)]), T(0.2, "pioggia_frecce", 2.8)),
  scena("grandine", 66, ";".join([sparsi(P, (0, 0), (5.0, 1.0)), a(0, -8.0), "attendi 0.4;bersaglio", vista(0.14, 0.42, 8.0)]), T(0.2, "pioggia_frecce", 2.5)),
  scena("selva_aste", 100, ";".join([sparsi(P, (0, 0)), a(0, -8.0), "attendi 0.4;bersaglio", vista(0.14, 0.42, 8.0)]), T(0.2, "pioggia_frecce", 1.4, branco(N, 4, 1.6, 0, 1.0), a(0, -8.0), 2.0))],
 "mietitore": lambda: [
  scena("falce_larga", 60, ";".join([anello(N, 7, 6.2), a(0, 0), "attendi 0.3;bersaglio", vista(0.10, 0.58, 10.0)]), T(0.1, "andana", 1.0, "andana", 1.3)),
  scena("pane_rosso", 72, ";".join([sparsi(N, (0, 1.6), (1.0, 2.0), (-1.0, 2.0)), a(0, -2.2), "/vita 40;attendi 0.25;bersaglio", vista(0.10, 0.36, 8.0)]), T(*R, "decapitazione", 2.8)),
  scena("covone_grande", 84, ";".join([anello(N, 9, 12.5), a(0, 0), "attendi 0.2", vista(0.0, 0.70, 14.0)]), T(0.2, "sudario", 3.0)),
  scena("nodo", 84, ";".join([branco(S, 1, 0.1, 0, 3.0), a(0, 0), "attendi 0.4;bersaglio", vista(0.30, 0.28, 8.4)]), T(0.2, "sudario", 1.4, "primo_taglio", 1.7)),
  scena("cerchio_largo", 60, ";".join([anello(N, 7, 6.8), a(0, 0), "attendi 0.3;bersaglio", vista(0.10, 0.58, 10.0)]), T(0.1, "cerchio_sangue", 1.0, "cerchio_sangue", 1.3)),
  scena("crosta", 72, ";".join([sparsi(P, (0, 2.2), (2.2, 3.0), (-2.2, 3.0)), a(0, 0), "/vita 50;attendi 0.4;bersaglio", vista(0.4, 0.26, 6.8)]), T("/pieno", 0.1, "patto_sangue", 2.8)),
  scena("tre_punte", 66, ";".join([sparsi(N, (0, 3.6), (3.6, 4.6), (-3.6, 4.6)), a(0, -4.6), "attendi 0.2;bersaglio", vista(0.10, 0.44, 9.0)]), T(0.1, "uncino", 2.5))],
 "negromante": lambda: [
  scena("terra_grassa", 72, ";".join([sparsi(P, (0, 1.0)), anello(P, 5, 5.2, 1.0), a(0, -8.0), "attendi 0.4;bersaglio", vista(0.10, 0.46, 8.6)]), T(0.1, "eruzione_ossa", 2.9)),
  scena("non_restano", 96, ";".join([sparsi(N, (0, 1.0), (1.4, 1.8), (-1.4, 1.8)), a(0, -5.4), "attendi 0.3;bersaglio", vista(0.14, 0.38, 8.4)]), T(*R, "fauci_tomba", 3.8)),
  scena("posto_tuo", 96, ";".join([branco(G, 3, 1.2, 0, 2.4), a(0, 0), "/pieno;attendi 0.6;bersaglio", vista(0.4, 0.28, 7.4)]), T(0.1, "/immortale", "/vita 31", 3.6, "/immortale")),
  scena("gabbia_spine", 84, ";".join([branco(G, 3, 1.4, 0, 2.4), a(0, 0), "attendi 0.6;bersaglio", vista(0.4, 0.28, 7.4)]), T(0.1, "gabbia_ossa", 3.2)),
  scena("mani_sepolte", 60, ";".join([sparsi(N, (0, 1.6), (3.0, 2.6), (-3.0, 2.6)), a(0, -6.0), "attendi 0.2;bersaglio", vista(0.14, 0.36, 8.0)]), T(0.1, "mano_sepolta", 2.3)),
  scena("tributo", 60, ";".join([sparsi(N, (0.6, 3.0), (-1.6, 4.0)), a(0, -2.4), "/vita 40;attendi 0.3;bersaglio", vista(0.20, 0.30, 7.6)]), T(0.2, "/uccidi", 0.5, "/uccidi", 1.7))],
}
C = (SEGRETE if SEGRETI else ANIME)[cls]()          # (solo le scene della sua classe: `fatte` conta quelle)
print(f"/immortale;/prova {prova} 12;finche_prova;attendi 1.0;chiudi;{a(0, 0)};attendi 0.6" + "".join(C))
