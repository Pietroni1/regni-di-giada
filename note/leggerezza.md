# Leggerezza: che cosa pesa, come si misura, regole (Blocco 28)

Il computer più debole è una scheda media di qualche anno fa col suo processore. I conti da fare sono due e si misurano a parte: quanto lavora il
**processore** (script, animazioni, scheletri) e quanti **disegni** riceve la scheda. Nel container non c'è una scheda video: i millisecondi del client
che disegna sono di un disegno software e non dicono niente.

## Come si misura
- **Processore**: `CIECO=1 tools/banco/ingresso.sh PORTA nome "aspetta porta;…;mondo;gioco /tp 30 -60;gioco attendi 6;gioco tempi altopiano"`. La voce
  `tempi nome` dà i millisecondi di processore del filo principale a fotogramma (letti da `/proc/self/schedstat`: non contano le attese, perciò il numero
  regge anche col container pieno). Con `MISURA=1` nel registro c'è, una volta al secondo, il profilo di Godot funzione per funzione: è così che si è trovato
  che cosa pesava. Da fermo e senza profilo; il personaggio invisibile, sennò i mostri lo attaccano e cambia tutto.
- **Disegni**: nel gioco che disegna, `stat nome` (il totale vero) e `censo nome` (chi li fa: per famiglia, quanti pezzi in vista, quanti fanno ombra, quanti
  triangoli; e per ogni specie di figura da quali pezzi è fatta). In Forward+ ogni superficie opaca in vista sono **due** disegni (profondità e colore), ogni
  superficie che fa ombra **uno o due** in più (le fasce dell'ombra del sole), ogni `material_overlay` un altro.
- Punti fissi, a mezzogiorno col sereno, `/invisibile`: altopiano `/tp 30 -60` (`visuale 0 0.42 9`), prato dei banditi `/tp -200 -168` (idem), borgo della Fenice
  `/tp 0 -178` (`visuale 3.1416 0.3 9`).

| | processore prima → dopo | disegni prima → dopo |
|---|---|---|
| altopiano (210 figure) | 24,5 → 5,0 ms (a 100 fotogrammi al secondo; 7,8 a 60) | 2850 → 1919 |
| prato dei banditi | — → 4,6-5,2 ms (a 60) | 2258 → 1582 |
| borgo | 14,6 → 5,2 ms (6,0 a 60) | 2715 → 1952 |

Le superfici che fanno ombra, da sole: altopiano da 1918 a 577, prato da 699 a 178, borgo da 549 a 357. Fra due giri lo stesso punto cambia di qualche decina di disegni:
mostri e passanti si muovono.

## Che cosa si è fatto, e le regole che restano
- **Le figure lontane si muovono meno volte al secondo** (`Entita._ritmo`): sempre entro 15 m, per sé e per chi scatta; 33 volte al secondo oltre i 36 m, 22 oltre i 62,
  13 chi respira e basta oltre i 24 m, 11 chi è fuori dallo sguardo. Il tempo saltato si somma (`_saltato`), perciò passi e gesti restano alla loro velocità. **Chi
  aggiunge del movimento a una figura lo mette in `muovi`/`anima`**, che ricevono il `dt` giusto: un `_process` suo girerebbe a ogni fotogramma per duecento figure.
- **Le animazioni le guida `Personaggio.avanza(dt)`** (AnimationMixer in modo manuale), non Godot. Ogni `Skeleton3D` di Godot 4.4 nasce con un figlio interno, il
  simulatore delle ossa fisiche, che gli fa rifare tutte le ossa a ogni fotogramma anche da fermo: si toglie. Vetrina e banchi non passano da `Entita`: lì ci pensa Godot.
- **Cercare le ossa per nome costa** (`find_bone`): si fa una volta e si tiene l'indice (`posa_arma.gd::_prepara`).
- **Gli ostacoli sono 751**: mai scorrerli tutti a ogni fotogramma. `Dati.ostacoli_vicini(x, z)` dà quelli della casella; la visuale che non attraversa i muri li provava
  tutti sedici volte e si prendeva 5,5 ms.
- **Quello che non cambia a ogni fotogramma non si ricalcola a ogni fotogramma**: colori dell'aria 10 volte al secondo (la sfumatura resta continua), fuochi e campanelle da
  ascoltare 5, minimappa 33. I cento pallini della minimappa sono un'immagine tonda già pronta: calcolare un cerchio liscio a ogni disegno costava più del resto.
- **Una figura vestita ha 12-25 pezzi** (`Personaggio.alleggerisci`, chiamata da `Entita` a figura finita): i minuti (ciglia, gemme, nappe) non fanno ombra e spariscono a
  40 m, gli orli a 60, le cose piccole appese alle ossa secondo la misura; oltre i 34 m fanno ombra solo il corpo e la veste e il velo del contorno (`tenebra_velo`) resta
  soltanto a loro, oltre i 52 fa ombra solo il corpo. Un boss vale di più, in proporzione alla scala. Un pezzo nuovo di completo: se è minuto, il nome della sua parte va in
  `MINUTI` o in `ORLI`.
- **Le armi nascono fuse** (`Forme._forgia`): la spada di grado 4 aveva 29 pezzi, ora 5. Chi aggiunge un'arma o ne cambia una scrive la funzione `_spada`, `_arco`… come prima: la
  fusione è fuori. Restano separati i pezzi che si accendono (`ACCENDI`) e quelli che girano (il nodo che la funzione rende). Da fuse fanno anche ombra, che prima non c'era.
  Per gli accessori fatti di molti pezzetti c'è `Forme.raduna(chiave, osso, pezzi)`: nella chiave va **tutto** ciò che cambia forma o colore.
- **I colori lisci si fondono in un materiale solo** (`Edifici.fondi`, `_piano`): una casa ha una ventina di materiali diversi solo nella tinta; la tinta va nei vertici. Un materiale
  che cambia mentre si gioca (si accende, sfuma) non deve essere un `StandardMaterial3D` liscio dentro un gruppo fuso: `lume`, un'emissione o uno script sul nodo lo tengono fuori.
- **Un modello scolpito e fermo** (statue, rocce, case, oggetti: niente ossa) nel suo `.import` ha `meshes/create_shadow_meshes=false`: Godot sennò tiene una seconda copia dei punti per le ombre, e il
  file importato pesa quasi il doppio (−43% togliendola; misurato il 25 dicembre su tutti, nessuna differenza che si veda né nel tempo di disegno). Si mette dopo la prima importazione e si rifà `tools/banco/importa.sh`.
- Provato e scartato: zolle di alberi più grandi (128 m invece di 64). La distanza di vista si misura dal **centro** della zolla, perciò gli alberi sarebbero comparsi più
  vicini, e il guadagno era del 2%.

## Che cosa pesa ancora, dal più pesante
Le figure vestite in vista (una da vicino sono ancora 25-40 disegni: servirebbe una versione lontana fusa in un pezzo solo), le case del villaggio, le chiome degli alberi
(due superfici a zolla e molte zolle in vista), gli obelischi (16 pezzi l'uno), l'ordinamento delle targhette coi nomi (≈1 ms con duecento figure).
**Mai misurato su una scheda vera.**
