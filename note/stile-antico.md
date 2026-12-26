# Lo stile antico

Richiesta dell'autore (25 dicembre): «fai il gioco in stile Hexen 2, non rifarlo tutto, scegli una parte sample»; dopo il campione: «stile simile a Hexen, in quello stile con una trama giapponese»; il 26: «tutto il
gioco». Di quei giochi si prende il genere (blocchi di pietra, torce, buio, pochi colori di terra): texture, stanze e ornamenti sono nostri. «Pixel grossi, retinatura, stile retro PSX» erano stati bocciati: lo stile
di partenza è quello *nitido*, i pixel grossi stanno solo nel terzo modo. Luce scelta da lui: **giorno cupo ma leggibile** (cielo pesante color ruggine), **notte buia con le torce**.

## Come si guarda
- **F8** gira fra tre modi: com'era prima · antico nitido (all'avvio) · com'era nel 1997 (400 righe, 256 colori). `Antico.modo`; nelle prove `--antico=0|1|2`. L'interfaccia di pietra resta in tutti e tre.
- Regole, mostri, ostacoli, visuale e comandi non cambiano.

## Com'è fatto
- **Il traduttore** (`antico.gd`, `traduci`): all'avvio riscrive il codice di tutti gli shader del gioco, i materiali restano loro. Il disegno si guarda al centro di quadretti di tre centimetri: di chi ha una venatura (UV) sui
  suoi, di chi non ce l'ha (rocce, intonaco, muri) su quelli del mondo, dal lato da cui lo si vede. Pochi toni, niente lucido, luce ferma sullo stesso quadretto.
  - Le misure sullo schermo (`dFdx`, `fwidth`, il livello delle texture) si prendono dal disegno di prima: `_misure` sostituisce le variabili con ciò che c'è scritto dentro (`_disteso`). Sul disegno a quadretti farebbero zero
    dentro e un salto sul bordo. `a0_k` = quante volte il quadretto è più grande del punto dello schermo: così da lontano non frigge.
  - `RIFATTI`: terreno, cielo e laghi hanno uno shader antico scritto apposta (`antico_terreno`, `antico_cielo`, `antico_lago`), con gli stessi parametri. `RITOCCHI`: una riga in più per uno shader (ciliegi rosso sangue, bambù
    spenti, selciati scuri). `FUORI`: chi non si tocca. Uno shader nuovo entra da solo; se esce male, un ritocco o una versione sua.
- **Terreno**: `tools/antico/terreno.py` riduce i sedici riquadri dipinti a 128 pixel e li ferma sulle loro terre (`texture/antico/terreno.png`); `Antico.terreno` ne fa la pila. Un materiale solo per pixel, i monti lontani coi
  blocchi quattro volte più larghi.
- **Cielo e luce**: `Antico.GIORNO` e `Antico.NOTTE`, tavolozze per zona al posto di quelle di `Tenebra`, che continua a mescolare ore e tempo. La passata finale (`antico_post`) porta i colori freddi verso la terra del posto
  (`TINTE`) e lascia stare rossi, ori e ciò che fa luce. Di notte chi gioca porta una torcia che trema.
- **Ciò che era a tinta liscia** (`Edifici._materia_piana`) prende una grana di pietra stesa sul mondo (`Antico.grana`, `texture/antico/grana.png`).
- **Interfaccia** (`stile.gd`): fondi d'ardesia (`texture/antico/pannello.png`), fili di bronzo a due luci, borchie. I nomi dei colori sono quelli di prima (NOTTE, GIADA…); i blu sparsi nelle finestre li converte `Stile.terra`.
- **La Cripta** ha stanze sue: `tools/antico/dipingi.py` (32 materie da 128 pixel in `mura.png`), `mattoni.gd`, `sale_antiche.gd` (una tavola, `VESTI`, dice le fasce dei muri di ogni ala). Le arene degli Esattori usano gli stessi
  mattoni (`sale_esattori.gd`). Forgia e Giardino hanno le stanze di prima, tradotte.
- Peso: la scheda video lavora meno di prima (piazza del Borgo, RTX 3070 Ti a 1280×720: 2,5 ms contro 4,9; 130 fotogrammi al secondo).

## Insidie
- Uno shader tradotto va **tenuto in memoria** (`_tenuti`): lasciato andare, il gioco lo ricarica dal disco col codice vecchio.
- Lo strato di un `sampler2DArray` è già un numero intero: con `+ 0.5` ogni materia prendeva quella accanto.
- Una texture messa a un materiale liscio lo toglie dalla fusione (`Edifici._piano`): la grana si dà solo al materiale già fuso.
- Le foto senza scheda video non danno la nebbia volumetrica né i tempi.

## Resta da fare
Le schermate prima del gioco (accesso, scelta, creazione) hanno la pietra nei pannelli ma la scena di prima; le icone sono quelle di prima; i capi e gli abitanti non hanno modelli nuovi.
