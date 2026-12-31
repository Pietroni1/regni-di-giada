# I mestieri

Terzo dei tre sistemi chiesti il 30 dicembre («procedi con casata, mercato e mestieri»). Quattro, due a testa: si raccoglie nel mondo, si lavora accanto al maestro, e quello che si fa serve a tutti. Il punto è il
giro fra i tre sistemi: ognuno ha bisogno di tutti e quattro i mestieri e ne sa due, perciò si scambia, si riempie il forziere della casata, si va al mercato.

## Come funziona
- **Imparare**: livello 5, 500 tael, dal maestro giusto, che è uno che nei villaggi c'era già: Dama Lin (Erborista), Fabbro Gao (Battiferro), Scrivana Mei (Intagliatore), Mastro Bo (Conciatore). Il pulsante sta nella loro
  finestra; con Mei, che non ne ha una, in fondo al dialogo degli incarichi. Se ne può dimenticare uno.
- **Raccogliere** (Z, o un clic): 312 fra piante, vene e cristalli, in tre fasce: attorno ai villaggi, sull'Altopiano e nella Selva, nelle mappe lontane. Il gesto dura 1,3 secondi e si interrompe muovendosi o prendendo un
  colpo. **Ognuno ha i suoi**: un nodo raccolto è vuoto solo per chi l'ha preso, per nove minuti, così in quattro amici non ci si pesta i piedi. Uno su nove, ogni giorno diverso, è *rigoglioso* e rende il triplo.
- **La lucciola**: raccolto un nodo, parte una lucciola e vola al prossimo dello stesso tipo (entro 130 metri). Non scappa: se si resta indietro aspetta girando su sé stessa. È quello che toglie la noia di cercare:
  si raccoglie, si segue, si raccoglie.
- **Il cuoio** non si raccoglie: lo lasciano da sé, a chi è Conciatore, le bestie che abbatte.
- Quello che si raccoglie conta anche per un impegno della casata («Raccogliete {n} fra erbe, metalli, cristalli e cuoi»).
- **Cinque ranghi**, a punti. Si impara da quello che è alla propria altezza: un Artigiano dal cespo di brace non impara più niente.
- **Lavorare**: accanto al maestro, in un villaggio qualunque. Niente attese: si preme, la cosa nasce sul palco della finestra.

## Che cosa si fa
| mestiere | ranghi, dal primo |
|---|---|
| Erborista | infusi · Carpa (+12% esperienza) · Tartaruga (+10% vita, +5% difesa) · Tigre (+6% danni) · Gru (+8% rapidità) · **Calderone della Festa**: si posa a terra, ne bevono tutti, un'ora di Tigre e Tartaruga insieme |
| Battiferro | Cote (+5% attacco) · **Lamina di Tempra** (+6 punti dal fabbro) · arma su misura fino al 34 · fino al 60 · Sigillo del Fabbro · Sigillo dell'Ascensione |
| Intagliatore | gemma grezza del tipo che si vuole, scalpelli · lucida · **Talismano della Carta Bruciata** (sotto un quarto della vita: uno scudo) · gemma perfetta · **Secondo Respiro** (la prima volta che si cadrebbe si resta in piedi) |
| Conciatore | Fodera (−5% danni subiti), **tinte** per l'armatura in otto colori · gualdrappe, veste su misura fino al 34 · fino al 60 · Fodera di Scaglie · Sella del Corriere (+10% per sempre) |

- Gli effetti hanno un **posto** (`decotto`, `arma`, `veste`, `talismano`): uno per posto, quattro insieme. Restano uscendo dal gioco e cadendo (`ch.doni`).
- **Su misura**: del tipo scelto, al livello di chi lo fa, mai meno di raro, col nome di chi l'ha fatto (`mk`). Al Gran Maestro 41 rari, 55 epici, 4 leggendari su cento; un leggendario ha la sua anima, come gli altri.
  Al mercante valgono poco (`nv`, vedi `note/mercato.md`).

## Com'è fatto
- `shared/mestieri.js` dati (oggetti, effetti, ricette) · `shared/nodi.js` i posti, da un seme loro: le aggiunte **in coda**, perché l'indice è il nome del nodo · `server/mestieri.js` le regole. Il client riceve gli stessi
  posti da `dati/nodi.json` (`npm run godot:dati`) e la prova li confronta uno per uno.
- **Una ricetta nuova**: una riga in `RICETTE`; se fa un oggetto nuovo, in `ITEMS_MESTIERI`, la sua forma in `COSE` (`oggetto_terra.gd`) e le icone da rifare (`foto_icone`, poi `icone_oggetti.py`). La prova controlla che i
  materiali si trovino davvero e che non ci sia un giro fra chi vende e chi compra.
- **Nel mondo** `raccolta.gd`: i nodi (scolpiti da `tools/effetti/mestieri.py`, 8 s; le stesse forme sono l'oggetto e l'icona), il luccichio solo su quello che si sa prendere, i nomi, i rombi sulla mappa piccola, la lucciola.
  Il gesto è `cogli_ARMA` (`tools/gesti/raccolta.py`) per le erbe; vene e cristalli si spaccano con l'arma che si ha in mano.
- **Finestra** `finestra_mestieri.gd` (tasto {mestieri} = U). Il palco (`palco.gd`) è lo stesso dei sacchetti di Tre Monete.
- La tinta (`tn`) e la gualdrappa (`gu`) viaggiano nelle informazioni di chi gioca; colorano mantello, strisce e fasce, non le piastre.

## Provarli
- `node tools/prove/mestieri.mjs` (71, orologio finto). A mano: `/mestiere impara erborista`, `punti erborista 200`, `roba 20`, `nodo erbe 1`, `dono tinta_giada 1`, `tutto`; in «Prova tutto» il capitolo «Mestieri».
- Al banco: `prova_hud --mostra=mestieri|mestieri_impara|mestieri_gemme|mestieri_arma`.
- **Coi bot** (`tools/sim/veloce.mjs --livello 60 --doni festa,filo_vivo,fodera_scaglie`): calderone, filo e fodera insieme danno il 10-11% di danni in più, uguale per tutte le otto Vie, e nei branchi si subisce il 10-17%
  in meno. Aiutano, ma una Prova si fa anche senza.
- **Mai provato**: quanto ci si mette davvero a salire di rango, e se la gente si scambia le cose.
