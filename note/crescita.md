# Crescita: branchi, livelli, missioni, bottino

## Farming nel mondo aperto: branchi (fatto)
L'autore vuole il farming «alla Metin»: branchi da falciare con i colpi ad area (la Risonanza si accende con 3+ nemici; dal 29 dicembre chi cade carico scoppia sugli altri: `note/mano.md`).
- **Branchi** (`initSpawns`, `addBranco`, `programmaRinascita`, `tickBranchi`, `chiamaBranco` in `server/world.js`): gruppi di
  4-7 mostri della stessa famiglia entro ~3,4 m dal centro (`RAGGIO_DISPERSIONE`), vagano di soli 2,5 m (`m.vaga`), branchi
  ad almeno 22 m l'uno dall'altro (`SEP_BRANCHI`), mai a meno di 58 m dai villaggi. Intorno ai villaggi: lupi, cinghiali,
  lupi del branco; più lontano: banditi con arcieri, predoni, scimmie; Altopiano: soldati di terracotta (+ spiriti a 3-4).
  **Solitari élite** (vita ≥ 1000, hanno la Postura): Lupo Anziano (nuovo, vicino al villaggio), Orso Nero, Terracotta,
  Tigre Spettrale; il Lupo Alfa resta un solitario normale (serve alle ondate dell'obelisco).
- **Aggro di branco**: il primo colpo (o la prima volta che uno ti nota) chiama i compagni vivi entro `RAGGIO_BRANCO` = 10 m
  da quel mostro; gli altri branchi non si muovono. **Rinascita**: quando TUTTO il branco è a terra rinasce insieme dopo
  `respawn` (il massimo dei suoi membri, 24-50 s); un superstite non blocca i morti, che tornano dopo 3 volte il tempo.
- `MOBS[..].bott` = moltiplicatore del bottino (tabella + `extraDrops`), 0,8-0,9 sui mostri di branco: più uccisioni
  all'ora, stesso equipaggiamento all'ora. Vita, esperienza e tael dei mostri di branco sono scalati (vita -20%, esperienza
  -17/-21%): lupo, cinghiale, lupo_branco, bandito, scimmia, arciere_bandito, predone, soldato_terracotta.
  Attenzione: lupo_alfa, terracotta e spirito_lanterna sono usati anche dalle ondate degli obelischi e dal Generale, perciò
  NON sono stati toccati; bandito sì (ondate dell'obelisco minore: ora un po' più facili).
- La radura di `npm run sim` (-228,-228) è tenuta libera da `initSpawns` (nessuno spawner a meno di 50 m).
- **Misura**: `npm run farming` (`tools/sim/farming.mjs`, istruzioni in testa al file): un bot di livello adatto cammina
  nella zona, combatte con i kit nuovi e riporta uccisioni/min, esperienza/min, danni subiti, vita minima, morti, ginseng
  bevuti, oggetti caduti. Zone `bassa` (liv. 5), `media` (12), `alta` (19); `--bonus-livello 5` prova chi è sopra la zona.
  Il bot ha latenza zero e rotazione perfetta: i numeri assoluti sono ottimistici, contano i rapporti prima/dopo.
  Dopo ogni ritocco ai mostri del mondo: `npm run farming -- --ripeti 2` e confronto con i numeri qui sotto (5 min, velocità 3,
  Fulmine / Arco; prima → dopo; esperienza al minuto): bassa 1733 → 2066 / 2023 → 2227, media 4731 → 5644 / 5360 → 6161,
  alta 10406 → 10714 / 9950 → 11608 (da +3% a +19%); uccisioni al minuto bassa 46/54 → 65/68, media 48/53 → 47/53,
  alta 40/39 → 44/49. Con +5 livelli sopra la zona l'esperienza cresce solo del 2-19% e sale di 1 livello in 5 min.
- Da sapere: il bot cammina il 25-75% del tempo (i branchi sono distanziati: è il limite del ritmo, non la vita dei
  mostri); contro un branco il Fulmine al livello 5 beve ~9 ginseng in 5 min (prima 1) ma non muore; il bottino misurato è
  molto rumoroso (decine di oggetti in 5 min), la taratura vera è nei valori attesi per uccisione.

## Crescita: missioni e bottino (fatto)
Richiesta dell'autore: «leveling experience e miglioramento degli oggetti» (le icone e l'aspetto degli oggetti a terra
li fa un altro lavoro: `icone.gd` e la figura del bottino non sono stati toccati qui).
- **Curva dei livelli** (`expToNext` e `CURVA_LIVELLI` in `shared/data.js`): la forma di prima per un fattore che cresce col
  livello (3,0 al livello 1 → 4,6 al 20 → 8,5 al 40). Stima con i numeri di `npm run farming` (giocatore vero = 45% del bot,
  missioni della catena comprese, ~1,5 min di cammino per missione; calcolo ripetibile: esperienza al minuto del bot per
  zona × curva): prima livello 10 in ~25 min, 20 in ~55 min, 30 in ~1,6 h, 40 in ~2,4 h; ora 10 in ~45 min, 20 in ~2,2 h,
  30 in ~5 h, 40 in ~9-10 h. Bot (esperienza al minuto, Fulmine): liv. 2 piana 1826, 5 piana ~2300, 8 piana 2012,
  12 confine ~6300, 16 gole 4818, 19 altopiano ~12000, 25 cuore dell'Altopiano 11429, 33 Selva 20483.
  Premi delle missioni, ricompense della Prova (5%) e perdita alla morte (3%) sono in frazioni del livello: scalano da soli.
- **Buchi riempiti**: `razziatore_gola` (liv. 15, branchi nelle gole lontane dai villaggi, 142-182 m) e `lanciere_bronzo`
  (liv. 24, cuore dell'Altopiano 36-60 m attorno al Generale; i soldati ora 52-92 m). Etichette della mappa grande: confine
  8-18, Altopiano 17-28.
- **Missioni** (`shared/missioni.js` dati, `server/missioni.js` logica installata su World come `server/mappe.js`):
  catena di 34 missioni dal livello 1 al 40 (piana → Via al 5 → obelisco → puledro al 10 → confine → gole → fabbro →
  Altopiano → Prova del Sigillo al 20 → Generale al 25 → Selva dal 28 → Distesa al 38-40) e 22 incarichi giornalieri
  (3 al giorno, 4 dal 20, scelti per livello con un seme personaggio+giorno; dalla **Scrivana Mei**, PNG
  `scrivano` nei villaggi vicino all'arrivo, o dalla Viandante Lu nelle mappe lontane; si consegnano a entrambi).
  Obiettivi: `uccidi`, `raccogli` (oggetti del bottino raccolti dopo l'accettazione; con la missione aperta i mostri giusti
  lasciano l'oggetto più spesso), `parla`, `prova`, `obelisco`, `luogo`, `livello`, `via`, `destriero`, `arena`.
  Premi: esperienza in frazione del livello della missione, tael, oggetti, **equipaggiamento della classe** scelto
  all'accettazione (per l'arma il tipo impugnato: l'Ombra con l'arco riceve archi), destriero.
  Agganci in `world.js`: `missioniEntra` (addPlayer), `missioniMorte` (mobDie: contano tutti quelli che hanno colpito e i
  loro compagni entro 80 m), `missioniRaccolta` (onPickup), `missioniPng` (onNpc: il dialogo delle missioni si apre
  accanto alla finestra del PNG; per maestro e guardie sostituisce le solite frasi), `missioniEvento` (Prova completata,
  uccisione nell'arena in `server/mappe.js`), `missioniLivello` (gainExp e `/level`), `tickMissioni`, messaggio `mis`.
  Salvataggio: `ch.mis = { cat, att, gg }`; i personaggi di prima ricevono `mis` al primo ingresso e la catena riparte
  dalla missione del loro livello (nessun azzeramento, `DATA_VERSION` invariato).
  Messaggi: `mis` (stato completo: aperte con avanzamento, premio e `dove` {x, z, n}; `png` ruolo → «!»/«?»; `pross`;
  `gg`), `mis_png` (dialogo: offerte e consegne), `mis_ev` (nuova/avanza/pronta/fatta/via), `sblocchi` (passaggio di
  livello: tecniche, Via, cavalcatura, Prove, mappe, pezzi nuovi). Client → server: `{ t: 'mis', a: accetta|consegna|abbandona, id, npc }`.
  GM: `/missione c07` (porta lì la catena e la accetta), `/missione fatta` (obiettivi aperti completati), `/missione giorno`.
- **Oggetti**: 48 pezzi intermedi (livelli 5, 15, 25, 35, 40, 45 per ogni arma e per armatura, copricapo, calzari; id
  `spada_15`, `corazza_25`, `elmo_5`…) con `tier` del grado vicino per l'aspetto; copricapi e calzari hanno `aspetto` (id del
  modello dei quattro gradi, usato da `entita.gd`). Il client nel browser non li conosce come modelli: mostra il corpo senza elmo.
- **Bottino** (`server/bottino.js`, `extraDrops` spostato lì): pezzi del livello della zona (livello richiesto in
  (L-10, L+1], di solito il gradino più alto), 75% della classe di chi ha fatto più danni (armi del tipo impugnato al 70%);
  élite (vita ≥ 1000) 30% di un pezzo con rarità `RARITY_WEIGHTS.elite`, gemme 8%; tolti dai mostri del mondo i pezzi
  fissi di qualsiasi classe; minerale di ferro un po' più frequente da orso e terracotta. Premi della Prova del Sigillo:
  pezzi della classe (livello 30, 35 dal sigillo +4, 40 dal +8). Misura (`npm run farming`, nuova colonna «utili/h»:
  pezzi della propria classe indossabili e non più vecchi di un grado; 5 min per prova, molto rumorosa):

  | zona/via | equip/h prima → dopo | utili/h prima → dopo | di cui Pregiati o meglio |
  |---|---|---|---|
  | bassa (5) Fulmine / Arco | 144-192 / 288-336 → 48 / 72 | 60 / 228 → 48 / 60 | 0 / 24 → 36 / 36 |
  | media (12) Fulmine / Arco | 96-180 / 300 → 48 / 60 | 24 → 24 / 48 | 24 → 24 / 12 |
  | alta (19) Fulmine / Arco | 96-144 / 108-156 → 156 / 168 | 0 / 0 → 84 / 60 | 0 → 60 / 36 |

  Prima nella piana gli «utili» erano quasi tutti pezzi del livello 1 (tunica, sandali, cappello); ora i pezzi a terra sono
  meno, del livello giusto e della classe. `farming.mjs` ha anche le zone `gole`, `cuore`, `selva`, `distesa` e `--porte`
  (`simula.mjs`: `--porta`). La Distesa al livello 43 non parte (il bot non ha Tomi per le abilità oltre il 10).
- **Client Godot** (`godot/script/missioni.gd`): diario (tasto **L**, nell'aiuto H), elenco a destra sotto la minimappa
  («◆» catena, «◇» incarichi, «✓ Torna da…»), dialogo con Accetta/Consegna, «!» e «?» disegnati sopra i PNG (controllo
  `segni`, sotto le finestre), rombo dorato sulla minimappa (freccia sul bordo se lontano) e sulla mappa grande
  (`MappaGrande.punto_mappa`, anche nei dischi delle mappe lontane), riquadro del passaggio di livello, riga
  d'avanzamento. Tooltip delle caselle con i valori effettivi (potenziamento e rarità) e il confronto con il pezzo
  indossato («▲ +12 attacco» verde, «▼ -3 difesa» rosso, «✕ Serve il livello…»; `Casella._make_custom_tooltip`).
  Copione: `diario`, `missione accetta|consegna id|*` (aspetta il dialogo), `png ruolo` ora sceglie il PNG più vicino.
  Nota: nel container il client è lentissimo quando girano altri Godot (risposte del server mostrate dopo 1-2 minuti):
  nelle prove a schermo servono attese lunghe.
- Prove: `node tools/prove/missioni.mjs [porta]` (31 verifiche: prima missione automatica, segni, consegne, uccisioni,
  raccolta, premi della classe anche per l'Ombra con l'arco, Via, livello, incarichi e nuovo giorno, rientro e database,
  abbandono, personaggio vecchio senza `mis`, bottino per classe e livello).
- **Non verificati**: tempi della curva con giocatori veri (sono stime dal bot), Distesa col bot, missioni di gruppo e
  dell'arena giocate davvero, tooltip del confronto a schermo, client nel browser con i pezzi nuovi.

## Blocco 13 (fatto): la catena delle missioni continua fino al 63
`shared/missioni.js`: dodici missioni nuove (`c35`-`c46`, in tutto 46), tutte dalla Viandante Lu (`guida`, che sta nei
villaggi e all'arrivo di ogni mappa): **oltre le dune** (42-47: serpi, l'esercito d'arenaria, il Campione che porta
l'insegna di un trono vuoto), **le Vestigia** (48-55: arrivarci, servi e segugi, la guardia della Via Regia, la
litania scritta nella polvere degli officianti, il Cavaliere dell'Ultimo Giuramento), **il Lago** (56-63: arrivarci,
la ronda dei portali, le squame che mostrano quello che l'acqua ha visto, Leone di Giada e Serpente del Sonno
Leggero). Il filo: un re giurò ai tre regni di custodire qualcosa, smise di rispondere e consegnò la sua parola al
lago; i due boss del mondo (Colui che Sedeva, il Dormiente) sono il seguito facoltativo, **non** obiettivi della
catena (compaiono a tempo: avrebbero bloccato chi gioca da solo). Premi: pezzi della classe dei livelli 40-60.
La chiusa della vecchia ultima missione (`c34`) non congeda più: rimanda alla Viandante. Chi aveva finito la catena
trova la `c35` alla prossima visita. `missioni.mjs` 31/31. È una prima stesura dei testi: **la storia «vera» resta
da decidere con l'autore** (nomi, tono, che cosa custodiva il re).

## La prima ora (31 dicembre): chi comincia da zero
Giocata da capo da un collaudo, e poi da bot appena nati nei tre regni con le quattro classi. Quello che non andava, e com'è adesso:
- **La freccia portava attraverso le mura.** Ora c'è *la strada*: `strada(da, a)` in `shared/world.js` e, uguale, `Dati.strada` nel client. Dà i metri veri e il punto a cui mirare adesso: dai villaggi si esce e si entra solo
  dalle tre porte, in due passi (davanti, poi al di là), e le mura si aggirano per la tangente. La usano la freccia accanto alla missione, la punta sulla minimappa e il server quando sceglie *quale* branco indicare.
- **La prima caccia («Lupi alle porte») mandava i nati nella Fenice dai Lupi del Branco, livello 6.** Il server sceglieva il branco più vicino in linea d'aria. Ora conta la strada, e ogni livello di troppo pesa quaranta metri
  (`doveMissione` in `server/missioni.js`).
- **Attorno ai villaggi i branchi erano sparsi a caso.** Restano gli stessi, negli stessi posti, ma dopo averli messi il server li riordina (`primaIDeboli` in `server/world.js`): i più deboli davanti alle porte, i più forti
  dietro le mura. Il generatore a seme non se ne accorge: il resto del mondo non si sposta.
- **Lungo la strada maestra ci si faceva assalire a livello 1** (nella Fenice da tre branchi di livello 6, uno di livello 22 e uno di 26). Ora i branchi a meno di sedici metri dalla strada e a meno di 138 dal villaggio sono
  *quieti* (`sp.quieto`): si difendono, ma non attaccano per primi. La guardia lo dice: «finché resti sulla strada le bestie ti lasciano passare: nell'erba no».
- **Senza una Via (fino al livello 5) il client scriveva quarantasette errori** in pochi minuti: `io.via` è nullo, e `String(null)` ferma la funzione. Si legge con `Dati.via_di(io)`.
- La striscia dei primi passi, dentro le mura, diceva «clicca un nemico» davanti ai fantocci di paglia: adesso manda a provarci la mano (`fantoccio` in `PASSI`).

**Misure** (bot che segue la freccia e beve un ginseng sotto il 35%): prima, nella Fenice, Lama 146 punti vita rimasti su 292, Ombra 89 su 201, Negromante 27 su 184 *giocando senza un errore*. Adesso tutti e tre i regni danno Lupi
Grigi di livello 2, a 69-82 metri di strada, e la vita non scende sotto il 60%.

**Prove**: `node tools/prove/strada.mjs` (senza server, tre secondi: millecinquecento strade seguite passo per passo, la prima caccia di ogni regno, le strade quiete, i branchi in ordine) e `tools/prove/strada.sh`, che rifà gli stessi conti
nel client. Un personaggio appena nato: `DB_ARG=--nuovi tools/banco/server.sh PORTA` (account `novizio`/`prova1`), e col client senza schermo (`CIECO=1 tools/banco/ingresso.sh`) il giro intero costa un minuto.

## Fino al 65, e com'è salire (31 dicembre)
L'autore: «fermiamoci al 65, facciamo un altro livello, il leveling com'è, bello divertente?». Prima si saliva fino al 99, ma zone, pezzi e storia finivano al 64.

**Quanto dura, e dove annoia.** `node tools/sim/crescita.mjs` lo calcola: esperienza al minuto misurata coi bot zona per zona (`farming.mjs`), una persona al 45% di un bot (`--mano`), missioni comprese.

| si arriva al livello | 20 | 30 | 40 | 50 | 60 | 65 | minuti a livello dopo il 40 | il vuoto più lungo |
|---|---|---|---|---|---|---|---|---|
| prima | 1,5 h | 3,1 | 5,8 | 9,0 | 13,2 | 14,8 | 21-24 | dal 46 al 54, tre ore |
| con gli otto incontri dal 43 in su | 1,5 h | 3,1 | 5,8 | 8,1 | 10,8 | 12,0 | 12-19 | dal 30 al 35, un'ora e mezza |
| coi tre della Selva | 1,5 h | 3,1 | 5,1 | 7,4 | 10,1 | 11,4 | 12-19 | dal 46 al 50, un'ora |
| **adesso**, coi tre prima del 30 | 1,4 h | 2,9 | 5,0 | 7,2 | 9,9 | 11,2 | 12-19 | dal 46 al 50, un'ora |

Fino al 20 un livello dura da tre a sei minuti, fino al 40 da nove a diciotto. Dal 31 al 35 erano diciotto, con tre missioni tutte di mostri da contare: coi tre incontri della Selva undici.
Il conto delle novità (`--riga`: tecniche, scelte, pezzi, zone, missioni) diceva la cosa vera: **fino al 40 è bello, dopo no**. L'ultima tecnica al 15, l'ultima scelta al 40, dal 46 al 54 tre ore senza niente di nuovo, e quasi solo
missioni «uccidine dodici». Per questo: i Segreti del 50 e quello ritrovato al 60 (`note/segreti.md`), e gli incontri (`note/incontri.md`).

**L'ultimo livello non si fa coi mostri** (`shared/ultimo.js`, `server/ultimo.js`): al 64 la barra si riempie e si ferma; il 65 arriva quando si suona la campana per la prima volta, dopo aver risposto a Tegata.
- La barra ferma è d'oro e lo dice; chi non può più salire riceve in tael l'esperienza dei premi.
- **La carpa** che a ogni livello passa la porta e diventa drago (`salita.gd`) quella volta è grande il doppio e più lenta, la visuale si allontana da sola (`gioco.stacco`), il drago scende a spirale attorno a chi è salito, si fa piccolo e **resta**:
  gira sopra la testa (`drago_fedele.gd`), e quando parte la Suprema cala anche lui sul bersaglio, 2,6 volte l'attacco a tutti entro cinque metri e mezzo.
- Chi era già oltre il 65 torna al 65: perde solo i punti non ancora spesi. Chi esce a metà dei rintocchi sale al rientro.
- Prove: `node tools/prove/ultimo.mjs`. Per guardarlo: pannello G, «Il finale», «L'ultimo livello».

