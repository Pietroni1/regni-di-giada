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
- **Che cosa pesa in una vista, senza server** (un minuto): `tools/banco/scena.sh prova_mappa nome --mappa=selva --stat=2 "--viste=…"` scrive i totali (`STAT`) e le quattordici forme più pesanti (`PESA`: triangoli a
  dettaglio pieno per quanti pezzi ne sono in vista, senza le ombre). **Il totale di Godot mente sui mucchi** (`MultiMesh`): se la forma ha i livelli di dettaglio ne conta un pezzo solo. I duecento corvi dei
  regni, 352 mila triangoli veri in ogni fotogramma, per lui erano 1.700.
- Punti fissi, a mezzogiorno col sereno, `/invisibile`: altopiano `/tp 30 -60` (`visuale 0 0.42 9`), prato dei banditi `/tp -200 -168` (idem), borgo della Fenice
  `/tp 0 -178` (`visuale 3.1416 0.3 9`).

| | processore prima → dopo | disegni prima → dopo |
|---|---|---|
| altopiano (210 figure) | 24,5 → 5,0 ms (a 100 fotogrammi al secondo; 7,8 a 60) | 2850 → 1919 |
| prato dei banditi | — → 4,6-5,2 ms (a 60) | 2258 → 1582 |
| borgo | 14,6 → 5,2 ms (6,0 a 60) | 2715 → 1952 |

Le superfici che fanno ombra, da sole: altopiano da 1918 a 577, prato da 699 a 178, borgo da 549 a 357. Fra due giri lo stesso punto cambia di qualche decina di disegni:
mostri e passanti si muovono.

**Casata e mercato** (31 dicembre, sei banchi pieni, tre forestieri, gli stendardi): il punto del borgo dà **1927** disegni (1952 il 25 dicembre), la strada del mercato 1708. Nel censo i banchi sono la quinta
famiglia (25 superfici in vista, 190 mila triangoli), dopo lupi, chiome, cinghiali e cortecce. La merce si vede solo entro 26 metri; dopo la misura la lanterna del banco è stata fusa. Non misurato su un computer vero.

**Gli scoppi a catena** (29 dicembre, `scoppi.gd`; prato dei banditi, mezzogiorno, 1280×720, dieci nemici carichi fatti cadere nello stesso istante). Pugnali: 1559 disegni prima, **1493 al massimo** mentre
scoppiano: i caduti ne tolgono più di quanti ne aggiungano gli scoppi. Fulmine: 1489 prima, 1515 quattro decimi dopo, e un decimo di triangoli in più. Per confronto un colpo ad area qualunque (Cerchio di Saette) ne aggiunge
un centinaio. Il freno (`Scoppi._posto`: dal quarto scoppio nello stesso mezzo secondo ognuno costa molto meno) basta. Il Salasso non è stato misurato.
- **Insidia della misura**: `stat` legge dodici fotogrammi e un'esplosione dura meno: si guarda la **punta** che scrive in fondo, e si fa sempre una foto nello stesso istante. La prima volta il branco non era ancora caduto, e il
  numero diceva una cosa falsa.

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
- **Mai un mucchio solo (`MultiMesh`) grande come la mappa** (31 dicembre): la visuale ci sta sempre dentro, perciò si disegna tutto, sempre, e a dettaglio pieno. Le cose piccole sparse si seminano con
  `Mondo.sciame` (zolle da 64 m, una distanza di vista); quelle che si muovono si contano fra le vicine (`corvi.gd`, `visible_instance_count`). Così sono andati via, in ogni vista dei tre regni, 224 mila triangoli di
  cristalli e funghi e 300-350 mila di corvi (da 660-810 a 400-590 mila sul contatore, che i corvi non li vedeva nemmeno); sul Lago 235 mila di ninfee.
- **Le cose sottili e tante partono già snelle** (`Mondo.snella(forma, livello)`: una forma che comincia da uno dei suoi livelli di dettaglio). Le canne di bambù della Selva: 448 triangoli invece di 1.372, cinque
  millimetri di differenza, 450-600 mila triangoli in meno per vista. Le chiome e i piloni: «La Selva» qui sotto.
- Provato e scartato: zolle di alberi più grandi (128 m invece di 64). La distanza di vista si misura dal **centro** della zolla, perciò gli alberi sarebbero comparsi più
  vicini, e il guadagno era del 2%.

## Che cosa pesa ancora, dal più pesante
Le figure vestite in vista (una da vicino sono ancora 25-40 disegni: servirebbe una versione lontana fusa in un pezzo solo), le case del villaggio, le chiome degli alberi
(due superfici a zolla e molte zolle in vista), gli obelischi (16 pezzi l'uno), l'ordinamento delle targhette coi nomi (≈1 ms con duecento figure).

## Su un computer vero (25 dicembre)
Windows, scheda della classe RTX 3070, qualità alta, eseguibile. Voce del copione `scheda nome [secondi]`: fotogrammi al secondo, l'uno per cento peggiore, millisecondi della
scheda. Il gioco va avviato con `--disable-vsync`, sennò si misura lo schermo.

| 1920×1080, mezzogiorno | fotogrammi/s | 1% peggiore | scheda | disegni | triangoli |
|---|---|---|---|---|---|
| altopiano | 185 | 8,8 ms | 3,7 ms | 1534 | 2,0 M |
| prato dei banditi | 296 | 5,8 ms | 2,7 ms | 1288 | 0,8 M |
| borgo | 210 | 7,4 ms | 4,0 ms | 1603 | 1,3 M |
| Selva (arrivo) | 191 | 5,9 ms | 5,1 ms | 1065 | 2,4 M |
| Vestigia (arrivo) | 330 | 4,9 ms | 2,6 ms | 1012 | 1,4 M |
| Lago (arrivo) | 321 | 4,7 ms | 2,7 ms | 1028 | 1,2 M |

| 2560×1421, le 23 | fotogrammi/s | 1% peggiore | scheda | disegni | triangoli |
|---|---|---|---|---|---|
| borgo | 150 | 8,4 ms | 6,4 ms | 1658 | 1,5 M |
| altopiano | 141 | 10,2 ms | 5,7 ms | 1752 | 3,4 M |
| Selva (arrivo) | 116 | 9,4 ms | 8,5 ms | 1136 | 3,6 M |
| Re del Miraggio, scontro | 185 | 8,0 ms | 4,8 ms | 1502 | 2,4 M |
| Forgia, ingresso | 181 | 6,4 ms | 5,4 ms | 1183 | 0,6 M |

- **La Selva di notte è il punto più caro per la scheda.** Dove i suoi millisecondi sono quasi tutto il fotogramma (Selva, Borgo di notte, Forgia) è lei a fare da freno; sull'altopiano
  e nel prato, pieni di figure, è il processore.
- **La prima Suprema fa uno scatto** (un fotogramma da 81 ms): trovato e tolto il 31 dicembre, «Gli scatti» qui sotto.
- È una scheda forte: per quella «media di qualche anno fa» il conto resta da fare, su un computer così.
- Una cartella di prova col percorso lungo (oltre 260 caratteri con la memoria degli shader) riempie il registro di `err != OK`: è Windows, non il gioco.

## Il finale (31 dicembre)
La domanda di Tegata, con quattro colossi insieme (lui, Omote e Nanashi contro la luna, Kotoba alle spalle), l'arena col foglio, 330 mani e le pile: **177 disegni, 398 mila triangoli** a fotogramma (`stat` nel copione, 1280×720). Merito delle versioni leggere
che Godot fa da sé e di `lod_bias` a 0,7 sugli altri tre. **Lo scontro**, coi riquadri a schermo (960×540, quarto atto): 1318 disegni e 232 mila triangoli mentre
combatte, **al massimo 1413 e 318 mila con le mille mani** addosso: sotto al borgo (1927). Le mani a ondate usano la forma leggera (`mano_affiora`); quando i colpi cadono tutti insieme i sassi sono cinque a colpo invece di ventidue. Le cose nel prato dopo il «No» (`relitti.gd`) ci sono solo a meno di 95 metri dal villaggio e non si disegnano oltre i 210. Su una scheda vera non l'ha ancora misurato nessuno.

## Gli scatti (31 dicembre)
Un fotogramma lungo proprio mentre si salta o si scatena la Suprema si sente più di dieci fotogrammi al secondo in meno. Si misura **senza scheda video**: il client alla cieca (`CIECO=1`) col copione `scatto nome [secondi]`, che
stampa i cinque fotogrammi più cari in millisecondi di processore (`/proc/self/schedstat`: non conta l'attesa, perciò vale anche a macchina carica); si fa due volte la stessa cosa, la prima paga e la seconda no.
**Non erano le tecniche.** Coi cronometri dentro: gesti, suoni ed effetti costano da 0,1 a 4 ms l'uno, la Suprema dell'Ombra 11-15 a fotogramma. Costavano le **figure che nascono** mentre ci si muove:

| che cosa | in un fotogramma solo |
|---|---|
| uno scatto che porta in vista da quattro a otto banditi (3-6 ms l'uno) | 36-47 ms |
| un teletrasporto in mezzo a una zona | 296-394 ms |
| la **prima** creatura di una specie (modello, texture, ossa) | lupi e orsi 23-35, guerrieri di bronzo 148-156 |
| la **prima** volta che un'aura si accende | 43-88 ms |

- **Chi entra in vista nasce un poco per volta** (`gioco.gd`: `_culla`, `_fai_nascere`): il più vicino per primo, 4 ms a fotogramma. Compaiono a 105 metri: nessuno vede il ritardo. Subito nascono solo chi è a meno di 16 metri, le
  cose a terra e chi si riveste. **Regola**: un messaggio che nomina un'entità la cerca con `gioco._ent(id)`, mai con `ents.get(id)`: chi è ancora in culla nasce in quel momento; con `ents.get` il colpo andrebbe perso.
- **Le specie della mappa si preparano dietro il velo**, una a fotogramma: il server le dice in `enter` (`sp`) e quando si cambia mappa (`specie`). Ventiquattro nei tre regni, da dieci a tredici nelle mappe lontane; tutte e centododici
  sarebbero 2,8 secondi e mezzo giga di memoria. Anche le aure della classe si costruiscono una volta lì (`prepara_aure`).
- Prima e dopo, il fotogramma più caro (ms, stesso computer; a vuoto 8-9): Velo d'Ombra 89 → 9, Passo d'Ombra 45 → 23, Mille Ombre 63 → 26, Taglio Finale 48 → 15, Suprema dell'Ombra 87 → 10, Grido di Guerra 69 → 11, Cavalca il
  Fulmine 47 → 22, Passo di Nebbia 50 → 28.
- **La scheda video, la prima sera.** Ogni forma e superficie mai vista fa preparare alla scheda un programma suo (una «pipeline»), una volta sola: poi se lo ricorda, anche la sera dopo. Contate col copione `pipeline nome` (vuole
  il disegno vero; `ARGS="--cieco=1"` disegna solo mentre servono): dietro il velo ne passano 538, e **dopo**, alla prima volta di ogni tecnica dell'Ombra, dieci per il Passo d'Ombra, otto per il Velo, quattro per l'Eclissi e i
  colpi base, zero per le altre e per la Suprema; alla seconda volta sempre zero. Ventotto in tutto: non vale un riscaldamento apposta. Se un amico dice che «la prima volta va a scatti», è questo, e gli passa.

## La Selva (31 dicembre)
Era il punto più caro del gioco: da due a tre milioni di triangoli per vista. Cinque viste alle 13, 1120×630, stesso banco prima e dopo:

| vista | triangoli prima | dopo | tempo di disegno prima | dopo |
|---|---|---|---|---|
| addosso a un branco | 2,91 M | 0,73 M | 813 ms | 601 ms |
| sulla strada, fra i lupi | 2,32 M | 0,67 M | 681 | 470 |
| dentro la radura | 2,09 M | 0,36 M | 648 | 363 |
| nel fitto, all'altezza degli occhi | 2,95 M | 0,74 M | 796 | 523 |
| la porta del Cantore da lontano | 3,16 M | 0,99 M | 873 | 615 |

I millisecondi sono del container, che disegna col processore: conta solo il rapporto (un terzo in meno, da misurare su una scheda vera). Nei tre regni 100 mila triangoli in meno per vista. Da vicino e da lontano non si vede differenza
(il colore medio delle chiome cambia di 0,2 su 255).
- **Le foglie sono cotte** (`note/mondo.md`, «Le chiome da vicino»): una o due letture di texture al posto di nove foglie provate in ogni punto, due volte.
- **Le chiome lontane hanno meno carte, più grandi** (`Mondo.rada`): una su tre oltre i cinquanta metri, una su otto oltre i cento. Godot non lo fa da sé, perché per lui ogni carta è un pezzo a parte e togliere un vertice la rompe.
  I livelli si aggiungono alla forma con `add_surface_from_arrays(…, lods)`: la chiave è l'errore dichiarato in metri, e a 1920 punti si passa a quel livello a 1160 metri per metro d'errore (diviso `lod_bias`).
- **I piloni di pietra** (sessantamila triangoli l'uno, otto o tredici in vista) dichiaravano un errore da venti centimetri, perciò restavano a dettaglio pieno fino a trecento metri: `Rupi.FINEZZA` (0,28 di `lod_bias`). **Regola**: una forma scolpita
  grande e ripetuta vuole il suo `lod_bias`; si guarda con `--stat=2`, che elenca le forme più pesanti.
- `prova_mappa … --scheda=N` stampa quanto ci mette la scheda a disegnare ogni vista (il valore di mezzo di N fotogrammi).
- **Le foglie dipinte** (1 gennaio, `antico_chioma.gdshader`) non costano di più, anzi: stessi disegni e stessi triangoli, 484 → 447 ms, 480 → 448 e 465 → 414 in tre viste (un nono in meno: il ritaglio si legge da
  un'immagine con le sue riduzioni, invece di calcolarlo), e due megabyte in meno di memoria.

## La grafica scende da sé (31 dicembre)
Il gioco parte in «Alta» per tutti, e chi ha un computer lento non sa che c'è una «Bassa». `salute.gd` misura i fotogrammi a finestre di otto secondi (il valore di mezzo: gli scatti dei caricamenti non contano), solo nel mondo e
sulla soglia, con la finestra davanti. Due finestre di fila sotto i 38 al secondo: scende di un gradino, poi rimisura. **Se non è servito** (meno del 10%: il freno era un limite a 30 della scheda, o il processore) torna com'era e non
ci riprova; se è servito lo dice in chat, coi numeri. Non risale mai da sola, e appena uno la sceglie a mano non si tocca più (`Impostazioni.qualita_scelta`). Provato con fotogrammi finti (`tools/prove/accesso.sh`); **su un
computer lento vero, no**.
