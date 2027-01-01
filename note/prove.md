# Le Prove del Sigillo

Cripta delle Mille Lanterne, Forgia del Drago Addormentato, Giardino della Luna Sommersa.

## Prove del Sigillo: piante a strade, varianti settimanali, architettura (fatto)
Richiesta dell'autore: «rifacciamo anche i dungeon, grafiche migliori e strade diverse». Le due Prove (Cripta delle
Mille Lanterne, Forgia del Drago Addormentato) non sono più una fila di stanze. Tempo, forze richieste (100%), sigillo,
affissi, boss e loro meccaniche sono quelli di prima.
- **Dati** in `shared/prove.js` (nessun import; `PIANTE.cripta|forgia`): `stanze` (id, nome, `tipo` ingresso/corridoio/
  bivio/sala/ponte/passerella/cancello/tesoro/boss, rettangolo, `ala`, `porta`), `ali` (nome, colore, nota), `porte`
  (`apre: 'branco'|'leva'`), `leve`, `vuoti` (abisso, lago di lava: non si calpestano ma lasciano passare vista e colpi a
  distanza), `ostacoli` [x, z, raggio, forma], `branchi` (con `ala`, `apre`, `tesoro`), `pericoli` (trappole a tempo),
  `ritorni` (Braciere del Ritorno), `tesoro`, `varianti`. `componiPianta(id, v, porteAperte)` dà la pianta giocabile
  (`rooms`, `walls` con tipo 0 muro / 1 parapetto / 2 roccia, `packs`, `frane`, `porte`, confini): `DUNGEON` e `FORGIA`
  tengono la pianta «tutta aperta» (per chi non conosce le varianti: il client nel browser), il server compone quella
  dell'istanza. Mostri nuovi `MOBS_PROVE`: Guardiano dei Sigilli, Avaro Sepolto, Scoria Vivente (élite).
  - **Cripta**: Soglia → Discesa → **Rotonda dei Tre Sentieri** → tre strade fino alla **Sala dei Sigilli** → Custode.
    Ovest *Catacombe dei Sussurri* (lunga, molte Ombre, forze 46%), centro *Via dei Guardiani* (corta: il Guardiano dei
    Sigilli tiene chiuso il cancello, 33%), est *Galleria delle Lanterne* (lanterne che tirano da oltre l'abisso e i Fuochi
    sul ponte, 44%); sale comuni 42%; dalla Sala dei Sigilli si scende alla **Camera delle Offerte** (Avaro Sepolto, 14%).
    Varianti: una delle tre strade è franata (il varco murato si vede dalla sala).
  - **Forgia**: Bocca → **Sala delle Incudini** affacciata sul **Lago del Crogiolo** → due archi attorno al lago fino
    alla **Terrazza del Drago** → Cuore della Forgia. Ovest *Fonderia* (lunga, sfiati di lava, 52%), est *Galleria dei
    Mantici* (due Martellatori e i magli, 46%), in mezzo il **Ponte del Crogiolo**, sommerso: lo fa emergere la leva sulla
    Terrazza (scorciatoia per chi rinasce e unica via per l'**Isola** con la Scoria Vivente e lo scrigno, 14%); sale comuni
    42%. Varianti: colata sul tratto di mezzo dell'arco ovest o est (le due metà restano vicoli ciechi), oppure ponte già emerso.
  - Variante = settimana (`varianteSettimana`, le due Prove sfasate); il Custode la annuncia nella finestra e in chat.
    Forze: le due ali aperte insieme superano sempre il 100%; un'ala sola + tesoro arriva al 100% con l'ala lunga.
- **Server** `server/prove.js` (installato su World): `inst.dg` è la pianta dell'istanza e si ricompone quando una porta
  si apre (`apriPortaProva`); `dg_start` porta `pianta` { v, stanze, porte, rit, tes }, `dg` ogni secondo `po`, `rit`,
  `tes` e `chi` (posizioni dei compagni). **I muri ora valgono anche per il server** (prima solo il client li
  rispettava): `passoLecitoProva` in `onMove` (margine 0,3 m; al più due varchi fra i due punti), `scattoProva`
  (ci si ferma al primo muro, vuoto od ostacolo: niente Passo di Luce oltre l'abisso), mostri che camminano per stanze
  (`prossimoPasso` sul grafo dei varchi, `fuoriDagliOstacoli`) e si accorgono/colpiscono solo con la vista libera
  (`vedeProva`); `/tp` e nascite vanno al punto libero più vicino. Branchi legati (`m.pk`: il primo che ti nota chiama i
  suoi), leve (un vivo entro 2,6 m), Braciere del Ritorno (chi cade rinasce lì), trappole (`tickProva`: preavviso `warn`,
  poi danno a chi è dentro; si vedono come gli altri avvisi, con meno denti: `AvvisoTerra`; nella Cripta, da ferme,
  sono una grata di ferro con la brace sotto, in mezzo ad assi bruciate: lo strato `BOCCA` di `mura.png`), scrigno (un pezzo, un'essenza e il 30% di tael in più a fine Prova).
  GM: `/pianta n` (forza la variante delle Prove che apri), `/invisibile` (i mostri non ti vedono: per foto e prove).
- **Client Godot** `cripta.gd` riscritto: `Cripta.crea(ox, oz, id, pianta)`, `passo` (scivola lungo muri e ostacoli),
  `visuale_libera`, `aggiorna_stato` (cancello che scende, ponte che emerge, braciere, scrigno), `Cripta.ambiente(id)`.
  Tema per Prova (`TEMI`). Cripta: conci con fregio a greca, pilastri, nicchie con statue, sarcofagi, urne, radici,
  stendardi, lanterne appese nel colore dell'ala, nebbia bassa, lame di luce, abisso con lanterne sospese, guardiano
  gigante con l'aureola nella sala del boss. Forgia: basalto fasciato di ferro con fessure incandescenti, lago e colate di
  lava, canali sotto le grate, incudini, crogioli, mantici che soffiano, catene, la fornace con gli occhi del drago; il
  «Mantice Ardente» di Yan è un mantice vero (`Cripta.mantice_ardente`). **Segni**: ogni varco di un'ala ha due grandi
  fiamme, stendardi e disco nel colore dell'ala, il boss il suo; ala chiusa = varco murato con assi in croce.
  Shader nuovi `prova_muro`, `prova_pavimento` (UV = metri dal centro, UV2 = mezze misure, COLOR = tipo e colore),
  `prova_fluido`, `prova_luce` (fiamme, aloni, fasci, nebbia: additivi in MultiMesh, colore per istanza),
  `prova_lanterna`, `prova_stendardo`. Leggerezza: ogni stanza fusa per materiale (`Edifici.fondi`, vista 92 m),
  lanterne e fili in un MultiMesh per stanza, luci vere solo entro 46 m.
  **Da sapere**: un valore costante passato per vertice (UV2) arriva al frammento sporco di un niente: dentro `h21` dava
  righe orizzontali su tutto il pavimento → arrotondarlo (`floor(UV2 * 2.0 + 0.5) * 0.5`).
  **Mappa della Prova**: la minimappa dentro una Prova è la pianta intera (ali colorate, porte chiuse, frane, boss,
  tesoro, braciere, compagni); tasto M: pianta grande con nomi, variante e forze di ogni strada (`Cripta.disegna_pianta`).
  Corretto: uscendo da una Prova o entrando in un'altra restavano a schermo i mostri di prima (`_svuota_entita`).
- **Temi per ala** (l'autore, vedendo le prime foto: «dai dei temi ai dungeon mi raccomando, non tutti con grafica
  uguale»): oltre al tema della Prova (`TEMI`), ogni ala ha il suo in `Cripta.ALI_TEMI[prova][chiave]` (chiave = ala,
  `"boss"`, `"tesoro"` o `""` per le sale comuni): colori di muro e pavimento, `var` (variante di `prova_muro`),
  `motivo` ed `emblema` (`prova_pavimento`), fregio acceso, nebbia bassa. `_usa_tema(stanza)` cambia `_mat.muro` e
  `_mat.pav` prima di costruire stanza, muri, varchi (il varco prende il tema dell'ala in cui porta) e ostacoli.
  **Cripta**: sale comuni pietra viola con greca e stella a petali; *Catacombe* ossario color osso (loculi coi teschi,
  a qualcuno brillano le orbite; lastre irregolari su terra; luna); *Via dei Guardiani* bronzo e giada (pannelli lisci,
  lesene borchiate, fili di giada accesi; scacchi diagonali lucidi; sigillo); *Galleria delle Lanterne* lacca rossa
  (tavole, grata a rombi con la carta illuminata; assito; sole); *Camera delle Offerte* oro (fascia di dischi d'oro,
  scacchi dorati). **Forgia**: sale comuni basalto e ferro con la ruota dentata; *Fonderia* scoria nera piena di crepe
  accese; *Galleria dei Mantici* lamiera d'acciaio azzurra ribattuta, tubi di bronzo, filo freddo acceso; *Ponte e
  Isola* ossidiana a faccette; *Cuore* sole a raggi. Una Prova nuova = una voce in `TEMI` e una in `ALI_TEMI`.
  Viste in anteprima tutte le ali delle due Prove; in gioco col server ingresso, rotonda, mappa (M), sala dei sigilli
  con i mostri e, coi temi, Catacombe e Galleria delle Lanterne. Non viste in gioco le ali della Forgia.
  I pilastri che coprono il personaggio si aprono (vedi «Il foro davanti a chi gioca», in fondo).
- **Anteprima senza server**: `godot --path godot res://scene/anteprima_prova.tscn --fixed-fps 30 -- --prova=cripta|forgia
  --var=0 [--porte=sigilli:1] [--rit=sigilli] [--tes=1] --cartella=DIR [--viste=nome:x,y,z:tx,ty,tz;…] [--alto=1]
  [--mappa=1] [--stat=1] [--conta=1]`.
- **Prove**: `node tools/prove/prove_sigillo.mjs [porta]` (95 verifiche, ~12 min: per ogni Prova e variante la pianta di
  `dg_start` coincide con server e `gioco.json`, forze per strada, muri/ali chiuse/cancello respingono, ogni strada porta
  al boss camminando con le regole del client senza un passo respinto, leva, braciere, scrigno, completamento; in testa
  scatti e vista senza server). Aggiornate `gruppo.mjs` e `altolivello.mjs` (seguono la pianta dell'istanza).
- Misura (`stat`, disegni / triangoli a fotogramma in gioco, prima → dopo; i mostri in vista cambiano da una prova
  all'altra): Cripta ingresso 1123 / 148k → 960-989 / 177-183k, sala grande 1153 / 134k → bivio 922-951 / 155-167k,
  boss 772 / 72k → 590 / 75k; Forgia ingresso 1603 / 225k → 1011 / 158k, sala 1580 / 282k → bivio 991 / 181k,
  boss 643 / 76k → 541 / 62k. Meno disegni ovunque, triangoli circa uguali (di più nella Cripta all'ingresso).
- **Non verificati**: una Prova giocata da un gruppo vero e i suoi tempi (le strade allungano il cammino: 15 e 18 minuti
  non sono stati ritarati), danni delle trappole a sigillo alto, mostri contro i muri con molti giocatori, scatti di
  tutte le classi in gioco (provata la funzione), l'apertura di cancello e ponte vista a schermo in gioco (viste in
  anteprima), Forward+, client nel browser (disegna la pianta tutta aperta e il server lo respinge alle porte chiuse).
  Difetti noti: la fornace del boss è povera, i massi della frana si confondono col
  muro, i mostri attraversano gli angoli dei pilastri solo scivolando (niente vero aggiramento).

## La Forgia: come è nata
- **Forgia del Drago Addormentato** (`FORGIA`, dal livello 35, 18 min, stesso Sigillo della Cripta; la pianta è stata
  rifatta: vedi «Prove del Sigillo: piante a strade»): allora 9 stanze (muri
  ricavati con `muriDaStanze`), Fabbri di Cenere, Cani di Brace, Spiriti della Fornace (lancio), Martellatori (élite con
  lancio ad area), boss **Yan, il Cuore della Fornace** (`general` ×2,2 rosso scuro: Colata Ardente da interrompere, Martello
  del Drago a terra, Cani al 75%, Corazza di Brace al 50% con 3 Mantici Ardenti da spegnere, furia al 20%). Le Prove ora
  leggono la definizione da `inst.dg` (ex `DUNGEON` fisso); il Custode offre entrambe (`trial` con `prove`, `open` con `p`).
  Premi della Forgia dal livello 40, un'essenza e il 40% di tael in più; `ch.prove[id]` = migliore superata.
  Client: `Cripta.crea(ox, oz, id)` con `tema` (muri bruniti, lumi arancio, canali di lava, incudini, fornace).

## Il Giardino della Luna Sommersa
- **Giardino della Luna Sommersa** — terza Prova del Sigillo, in questo stile (livello 45+, 20 minuti, stesso Sigillo;
  id `giardino`, definizione `GIARDINO` in `shared/altolivello.js`, pianta `GIARDINO_PIANTA` in `shared/prove.js`).
  È **all'aperto**, di notte: dalla **Piazza della Fonte Lunare** tre strade fino alla **Terrazza dei Glicini**, poi la
  Scalinata della Luna e la **Terrazza dell'Eclissi**. Ovest *Bosco dei Funghi Lucenti* (lungo: Veli di Spore, Volpi di
  Luna, sbuffi di spore; forze 46%), centro *Viale dei Glicini* (corto: il Giardiniere dei Rovi tiene chiuso il Cancello
  delle Spine; 33%), est *Campo dei Senza Luna* (lapidi, la **Passerella delle Lucciole** sullo **Stagno della Luna** coi
  fuochi fatui, la Cappella Diroccata; 44%); sale comuni 42%; dalla Terrazza la **Serra dei Fiori di Vetro** (Custode
  della Serra e scrigno, 14%). Varianti: bosco chiuso dai rovi, viale sbarrato, passerella marcita (le due metà dell'est
  restano vicoli ciechi con le loro forze). Mostri (livello 46-48, in `MOBS_ALTO`): Guardiano di Muschio, Volpe di Luna,
  Lume dei Senza Nome (lancia), Velo di Spore, Giardiniere dei Rovi e Custode della Serra (élite); boss **Lian, la Dama
  della Luna Sommersa** (`dama_luna`, 300000 vita: lumi al 75%, Velo di Petali al 50% con 3 **Fiori di Luna** da recidere,
  furia al 20%; lanci Canto della Luna Sommersa e Lama di Petali, Radici di Luce a terra, Marea Lunare ad anello).
  Impresa «La luna ripescata» e titolo «Figlio della Luna». `varianteSettimana` sfasa le Prove per posizione in `PIANTE`.
  Client (`cripta.gd`, **stile 2**, `"aperto": true` in `TEMI`): `Cripta.all_aperto(id)` → resta accesa la luna
  (`gioco._ambiente`), `Tenebra.zona` mostra cielo e lucciole con la tavolozza `giardino` (luna enorme e galassia).
  Muri = zoccolo di pietra + siepe disegnata da `prova_muro` (`stile == 2`; `siepe = 0` per pilastri e architravi:
  materiale `_mat.pietra`), pilastri col lume in cima (`_muro_giardino`, `_campata_giardino`); varianti del muro 8 bosco
  di tronchi coi funghetti, 9 glicini che pendono, 10 pietra con edera e muffa verde, 11 serra di vetro, 12 pietra di
  luna col fregio delle fasi lunari; pavimenti `motivo` 7 ciottoli, 8 sottobosco con le spore, 9 lastre coi petali,
  10 terra del cimitero, 11 pietra di luna; `prova_fluido` tipo 2 = stagno con le stelle e la luna riflessa e le ninfee.
  Ostacoli nuovi (`_ostacolo_giardino`): `fontana`, `lanterna`, `fungo` (gigante), `aiuola`, `lapide`, `albero`,
  `altare`, pergola (`pilastro`), colonne spezzate. `_boss_giardino`: gradoni e la **Porta della Luna** (anello di pietra
  col disco a falce). `_fuori_giardino`: suolo scuro e ~400 pini in un MultiMesh attorno alle siepi (niente vuoto oltre
  i muri). Fiori, edera e rovi sono cespi (`_cespi`, mesh e shader di `Tenebra`). Figure: ricette in `mostri.gd`
  (`dungeonBoss` vale come capo), `Cripta.fiore_luna`. Anteprima: `--prova=giardino` (mette luna e cielo senza la
  passata finale). Prove: `node tools/prove/prove_sigillo.mjs 4104 --solo giardino` (49 verifiche; tutte le Prove 137).
  A stile spento resta un giardino buio sotto un cielo di colore pieno (niente luna): è pensato per lo stile acceso.
  Da sapere: i funghi giganti non superano i tre metri (più alti coprivano il personaggio alla visuale); siepi e
  tronchi hanno un filo di luce propria nello shader (all'aperto il lato in ombra diventava nero con la passata
  finale); nel copione `/invisibile` è un interruttore (mandato due volte i mostri tornano a vederti); con la visuale
  bassa lo stagno si vede di taglio (la luna riflessa rende meglio dall'alto o dalla passerella).
  Misura di Lian fuori dalla Prova (`node tools/sim/boss.mjs --boss dama_luna`, velocità 3, una prova, bot di livello
  48 con pezzi comuni): 3 bot 137 s, 2 bot 199 s, nessuna morte, niente furia.
  Visti in gioco col server (variante «Viale sbarrato»): soglia, fonte, radura e cerchio dei funghi, passerella,
  cappella, terrazza, serra col Custode, Terrazza dell'Eclissi con Lian; in anteprima anche il roseto coi glicini e lo
  stagno dall'alto. **Non verificati**: taratura dei mostri normali e dei 20 minuti (messi a stima sulla scala della
  Forgia), la Prova giocata da un gruppo, cancello e varianti viste in gioco, Forward+, prestazioni su un PC vero.

## Blocco 7 (fatto): Cripta e Forgia nello stile — buio, nebbia vera, arredi che raccontano, volte, suoni
Le due Prove al chiuso erano pulite ma piatte: luce uniforme, nero sopra i muri, niente per terra, niente che si
muovesse. Piante, mostri, tempi e meccaniche non sono cambiati (**nessuna modifica al server**): è tutto nel client.
- **Buio con pozze di luce**: `TEMI.cripta|forgia` hanno meno luce d'ambiente (`amb_forza` 0,92 e 0,78, erano 1,05 e
  1,12) e la Forgia ha basalto più scuro e freddo (muro e pavimento), così lava e fuochi fanno contrasto. **Da
  sapere**: la passata finale (`Tenebra.TAVOLOZZE.cripta|forgia`) schiacciava i toni scuri sul nero (`soglia` 0,26):
  con meno ambiente i muri in ombra sparivano. Ora dentro le Prove `soglia` 0,15-0,16, `contrasto` 1,12, `scuro` 0,95.
  L'anteprima (`anteprima_prova.tscn`) non ha la passata finale: **la luce delle Prove va giudicata in gioco**.
- **Nebbia vera** (solo qualità Media e Alta; `Cripta.ambiente` accende la nebbia volumetrica, `_aria` mette i volumi):
  un `FogVolume` a scatola per stanza con `shader/prova_nebbia.gdshader` (banchi bassi nel colore dell'ala, fitti al
  suolo, sfumati ai bordi della scatola), uno sopra ogni vuoto: aria rovente sopra la lava (fa luce e si vede da
  lontano), foschia fredda che sale dall'abisso. La nebbia finta a quadrati resta solo in qualità Bassa.
  **Da sapere**: (1) la nebbia senza luce propria, al buio, non si vede: ha un chiarore suo (`luce`); (2) banchi
  piccoli e luminosi visti da lontano vengono **a blocchi** (la griglia della nebbia è grossa): per lava e abisso
  masse grandi e poco contrasto (`grana`, `contrasto`); (3) dentro la nebbia i quadrati additivi (aloni, fiamme,
  fasci di `prova_luce`) prendevano la sua luce e mostravano i bordi: `render_mode fog_disabled`.
- **Arredi** (`godot/script/arredi_prova.gd`, `ArrediProva.arreda(cripta)`, chiamata da `Cripta._costruisci`): oggetti
  senza urti addossati ai muri, fra il pilastro e la torcia di ogni campata (i muri pieni stanno in `Cripta._telai`),
  mai nei vuoti né accanto agli ostacoli; si fondono con la stanza. **Cripta**: mucchi d'ossa e teschi, grappoli di
  candele accese (fiammelle e alone nei MultiMesh di sempre), macerie, urne rotte con la cenere, scheletri seduti
  contro il muro, ragnatele fra pilastro e fregio (`shader/ragnatela.gdshader`); le dosi cambiano per ala (ossario a
  ovest, candele a est, macerie al centro). **Forgia**: mucchi di scorie con le braci, carbone con la pala,
  rastrelliere di lame (una rovente), banchi con martello e tenaglie, pile di lingotti, barili di tempra; il
  carrello all'ingresso porta minerale a pezzi (prima una lastra gialla). Nella Forgia non ci sono più i funghi luminosi
  di `Tenebra.arreda_prova`; il fascio di luce fredda dell'ingresso è più stretto e tenue (velava di latte la sala).
- **Volte**: sopra ogni sala le costole (`_volta`): archi a sesto acuto di pietra nella Cripta, con qualche catena
  che pende dal colmo; travi di ferro con catena e gancio nella Forgia. Materiale con dissolvenza vicino alla
  visuale (`distance_fade`), così non la coprono.
- **Movimento**: pipistrelli che girano nelle sale grandi della Cripta (MultiMesh e shader dei corvi), pulviscolo
  chiaro nell'aria e, nella Forgia, faville che salgono (un `GPUParticles3D` che segue la visuale, `Cripta._process`).
- **Suoni** (`ambiente_sonoro.gd`, generati, **mai ascoltati**): fondo `sotterraneo` (soffio cupo) e `fornace` (rombo),
  versi `goccia` (con l'eco), `lamento` (raro), `martello` (incudine lontana). Il Giardino (all'aperto) non li ha.
- Copione: `prova_occhio x su z tx tsu tz` (visuale libera in coordinate della pianta; senza numeri torna normale),
  accanto a `prova_tp x z`; dopo `finche_prova` serve `chiudi` (la finestra delle Prove resta aperta).
- **Peso** (anteprima, senza mostri: disegni / triangoli per vista, prima → dopo): Cripta ingresso 88 / 19k →
  131 / 46k, rotonda 93 / 18k → 128 / 38k, boss 15 / 11k → 23 / 26k; Forgia ingresso 127 / 15k → 163 / 23k, sala
  84 / 15k → 99 / 19k, boss 31 / 12k → 50 / 20k. Gli arredi sono centinaia: sfere a 48 triangoli, cilindri a 4-7 lati
  (la prima stesura, con le sfere di `Scenografia`, pesava il doppio). In gioco (con mostri e funghi, prima
  dell'alleggerimento): Cripta 810-840 disegni e 240-260k triangoli, Forgia 900-910 e 170-190k.
- Visti in gioco col server (Cripta variante 0, Forgia variante 2): soglia, rotonda, ossario, sala dei sigilli, ponte
  sull'abisso, sala del Custode; bocca, sala delle incudini, lago, fonderia, cuore. In anteprima il prima/dopo.
  **Non verificati**: i suoni all'ascolto; le prestazioni su un PC vero (nebbia volumetrica con un volume per stanza);
  la qualità Bassa (senza nebbia vera il buio nuovo non è stato guardato); le costole della volta con la visuale mossa
  a mano; i pipistrelli da vicino; il Giardino non è stato toccato.

## Blocco 8 (fatto): una Prova giocata dai bot, Giardino tarato
- **`npm run prova`** (`tools/sim/prova.mjs`): un gruppo di bot di `farming.mjs` gioca una Prova del Sigillo per intero.
  Si mettono in gruppo, il capo apre la Prova dal Custode (`/pianta`, `/sigillo`), camminano per le stanze come il
  client (`prossimoPasso` + il passo di `cripta.gd`), abbattono i branchi dal più vicino per stanze finché le forze
  bastano, tirano le leve, poi il boss (prima i servitori della corazza); interrompono, escono dai cerchi, bevono
  ginseng, rinascono dove la Prova li rimette. Opzioni: `--prova giardino|cripta|forgia --vie a,b,c --livello N
  --sigillo 2 --variante 0 --velocita 3 --ripeti 1 --porte 3960-3961 --verboso` (diario: obiettivi e forze).
  Un obiettivo che non si chiude in 4 minuti viene lasciato. Le Vie senza rotazione in `farming.mjs` (Benedizione) non
  si possono usare. Più prove insieme: una per intervallo di `--porte`.
- **Che cosa ha mostrato** (tre bot fulmine+arco+tempesta al livello minimo, pezzi comuni +0; il bot non sbaglia e non
  esita: un gruppo vero conta un 50-100% in più): le Prove sono corte rispetto al limite e **i branchi non pesano**:
  Cripta +2 1:42 e +8 3:12 su 15 minuti; Forgia +2 2:06 e +8 4:18 su 18; in tutte le forze si raggiungono in 30-60
  secondi e il resto è il boss. Il limite di tempo comincia a contare solo verso +12/+15 (la scala è +10% di vita e
  +8% di danni a sigillo). **Cripta e Forgia non sono state toccate**: se si vogliono branchi che contano, la stessa
  cura del Giardino (vita ×2,5 ai mostri normali, boss un po' più corto) vale anche lì — da decidere con l'autore.
- **Giardino tarato**: vita dei mostri normali ×2,5 (Guardiano di Muschio 10000, Volpe, Lume 5200, Velo 4800,
  Giardiniere 26000, Custode della Serra 34000) e Lian 300000 → 240000: la durata resta quella, ma un terzo del tempo
  ora si passa nelle stanze. Misura (velocità 3, una o due prove; il boss varia di ±30 s): +2 2:31-2:38 (due bot 3:46),
  nessuna caduta, 7-11 ginseng; +5 3:59 (1 caduta); +8 6:01-6:09 (1 caduta, 45 ginseng); +12 8:44 (13 cadute, ancora in
  tempo); +15 13:47 più 8 minuti di penalità: fuori tempo. Le tre varianti si completano (forze 115-133%); con
  montagna+ferro+pugnali +5 in 3:22. I 20 minuti restano: non stringono prima di +12.
- Prove dopo il ritocco: `prove_sigillo.mjs --solo giardino` 49/49, `altolivello.mjs` 33/33.

## Il foro davanti a chi gioca, il portone, la bocca (Blocco 19)
- **Foro** (`shader/traspare.gdshaderinc`): ciò che sta fra la visuale e il personaggio si apre in un cerchio sfumato di 2,3 m, e si vedono
  sé stessi e chi si ha addosso. Vale per muri, pilastri, stendardi e lanterne delle Prove e, fuori, per chiome, cortecce, pietre, legni e
  rocce: un materiale nuovo che può mettersi in mezzo include il file e scarta con `if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD))
  discard;`. Foglie, canne e tronchi hanno funzioni loro (`note/mondo.md`, «Le chiome da vicino»). I due valori globali (`chi_gioca`, `da_dove`, dichiarati in `project.godot`) li scrive `gioco._visuale`; con la visuale libera delle foto
  il foro è spento. Le ombre restano intere. Si prova senza server con `scena.sh anteprima_prova … --omino=x,z --foro=1`.
- **Portone d'ingresso** (`Cripta._portone`): niente pilastri, nicchie o cascate di lava entro 2,6 m dal centro della parete d'ingresso
  (`_davanti_porta`): una statua spuntava dai battenti.
- **Bocca della Forgia** (`shader/prova_bocca.gdshader`): fuori si vedono cielo, tre file di monti innevati e neve che cade; prima era un
  rettangolo bianco.
- **Le statue** (Blocco 23) sono guerrieri veri, con l'armatura a lamelle e la spada piantata davanti; i grandi, di bronzo, hanno l'elmo con le corna:
  `Cripta._statua(alta, guardiano, luce)`, con le pietre di `Cripta.PIETRE` (quasi neutre: il caldo lo mette la passata finale), forme in `modelli/statue.glb`.
  Come si fanno: `note/mondo.md`, «Le statue».
- **L'emblema sopra le porte e sui cancelli** (`shader/prova_emblema.gdshader`, `Cripta._emblema`) era un disco di luce piena, un bottone colorato
  nel buio: ora è ferro battuto con l'anello spezzato, il rombo e otto tacche accese, lo stesso segno degli stendardi. Il disegno si legge
  dalle UV delle facce del cilindro: `Edifici.fondi` fonde le parti ferme di una stanza in una mesh sola e di ogni pezzo restano solo quelle.

## Le sale scolpite (Blocco 35, in corso)
- **Perché**: guardie e boss sono sculture (Blocchi 31 e 33) e stavano in stanze fatte di scatole.
- **Come ci si aggancia** (`script/sale.gd`, `class_name Sale`): `Cripta` compone la pianta e a ogni pezzo (muro, campata, pilastrino, torcia, nicchia, varco, ostacolo, cancello, ponte, tesoro, braciere, volta…) chiede prima a
  `_sale`; chi risponde `true` l'ha già messo, sennò si fanno le scatole di sempre. Una Prova ha la sua classe, `script/sale_ID.gd` (si carica da sé se il file c'è: `Sale.per`), che riscrive solo le funzioni dei pezzi scolpiti, e le sue forme in
  `modelli/sale_ID.glb` (le scrive `tools/effetti/sale_ID.py`). `metti` raccoglie i pezzi che si ripetono e alla fine ne fa un disegno solo per forma, materia e stanza; `nodo` mette quelli unici o che si muovono, coi loro livelli di dettaglio.
- **Quello che si rifà deve restare al suo posto**: dove si cammina lo decide il server. Scrigno, leve e bracieri registrano le stesse voci di prima in `_mobili` e `_accesi` (`__scrigno`, `__leva:porta`, `tes`, `rit:id`), sennò `aggiorna_stato` non li muove.
- Un MultiMesh usa **lo stesso dettaglio per tutti i suoi pezzi**, quello del più vicino: un pezzo che si ripete molto resta sotto i cinquemila triangoli.
- Messi i ganci e nessuna forma, le Prove sono identiche a prima (stessi triangoli in tutte le varianti: `anteprima_prova --conta=1`).

### La Cripta delle Mille Lanterne: «qui dormono tutti, tranne uno»
- **L'idea, prima dei pezzi.** Chiunque sia scolpito nella Cripta dorme e regge un lume che nessuno ha mai spento; la cera di mille anni è colata su tutto. Nessuno si sveglia perché le lanterne le tiene accese Shen, che ha
  giurato di non chiudere gli occhi: nell'ultima sala il gigante di bronzo è l'unico con gli occhi aperti, tirati su da fili d'oro con gli stessi uncini. Niente di macabro: chi dorme è sereno, vestito, coperto; di pelle si vedono solo volto e
  mani (un corpo tutto di cera, senza una piega, pareva nudo).
- **Le ali**: comuni (pietra fredda, cera avorio, nicchie a forma di palpebra; nella prima sala un letto scavato nel pavimento, **vuoto**, con l'impronta di chi c'era e le orme che se ne vanno; nella rotonda la conca dei sette
  ceri, uno spento) · Catacombe (tufo, radici, loculi, un gatto acciambellato) · Via dei Guardiani (bronzo e giada, guerrieri addormentati in piedi, **uno manca**: resta l'elmo; per terra un orologio d'incenso con un angolo rotto) · Galleria delle
  Lanterne (legno, lacca, scaffali di lumi, urne con gli occhi chiusi; il ponte di assi coi bimbi sui pilastrini, e le pareti dell'abisso a scaffali di lanterne che scendono) · Camera delle Offerte (monete col buco quadro, quello che la gente ha
  lasciato perché qualcuno si svegliasse) · Sala del Custode (il lago di cera coi mozziconi, la cupola coi ceri su per le costole).
- **I file**: `tools/effetti/sale_cripta.py` (muri, nicchie, colonne, varchi, sala del Custode) con `sale_cripta_volte.py` (volta, catene, quello che sta posato nel pavimento) e `sale_cripta_arredi.py` (letti, urne, scrigno, doni, cancello,
  parapetti, bocche del ponte, scaffali dell'abisso, frana…); `dormienti.py` fa le figure, `sale_attrezzi.py` gli attrezzi. Scrivono `modelli/sale_cripta.glb` e `script/sale_cripta_lumi.gd` (dove stanno lumi, fiammelle, occhi: non si tocca a
  mano). `sale_cripta_terra.py` cuoce le due immagini del pavimento (`texture/sale_cripta_tombe.png`, `sale_cripta_cera.png`). Li mette al loro posto `script/sale_cripta.gd`, li dipinge `shader/sala_scolpita.gdshader`; il raggio che entra dalla
  volta e gli aloni sono `shader/sala_raggio.gdshader`; il pavimento è `prova_pavimento.gdshader` con `inciso` a uno (a zero, le altre Prove restano com'erano).
- **Aggiungere o rifare un pezzo**: `python3 tools/effetti/sale_cripta.py --solo NOME --foto CARTELLA --giorno` lo scolpisce e lo fotografa da solo (con `--dentro` lo mette nel file, lasciando gli altri), poi `tools/banco/importa.sh`. Un pezzo da muro
  conta dal **filo della pianta** (z = 0; la faccia del muro è a +0,15; una nicchia arriva a −0,58; sotto i 2,2 m niente oltre +0,50). `materia("ala@forma")` dà la materia dell'ala con i `RITOCCHI` di quella forma. `DA_DOVE` dice da dove un pezzo
  si guarda: `spogliata` ne toglie i triangoli che da lì non si vedono mai (un quinto del peso); una forma nuova va messa nella sua voce, sennò perde il dietro o il sotto.
- **Le cose piccole si fanno a mano** (`tornito`, `piastre`, `tubo`, `tappeto`, `uovo`…), non con la griglia: un dito o un montante sottile, scolpiti col passo di una figura, diventano blocchi. Si uniscono prima di cuocere la luce
  (`Scena.sciolti`); perché facciano ombra si dà una forma alla buona in `Scena.ombre`.
- **La luce è cotta nei pezzi**: le UV dicono quanto ogni punto vede il suo lume (x) e quanta gli torna dalle altre facce (y); lo shader ci mette colore, tremolio e distanza. Una nicchia accesa non costa una luce vera. Per terra la luce la porta una
  **mappa** (`chiarore`: una casella per metro, dipinta in `_chiarore` con la tabella `TERRA`): la leggono il pavimento, quello che ci sta posato e, dal basso, volta, cupola e muri (`dal_basso`).
- **Per terra** c'è una seconda mappa, `tracce` (due caselle al metro, `_tracce`): dove si è sempre camminato (da varco a varco, girando attorno a ciò che sta in mezzo), la cera uscita dalle nicchie e colata lungo i muri, il legno bruciato attorno alle
  bocche del ponte, e quali lastre sono **tombe** (al più una ogni sei, mai sotto un ostacolo): figure a bassorilievo in un'immagine sola, due per due. Il lago del Custode è un'altra immagine: tre mani di cera, coi bordi gonfi.
- **Il buio va misurato**: la passata finale fa `1,25·l − 0,155`, e un grigio che nell'anteprima si vedeva a schermo spariva. `anteprima_prova --passata=1` usa gli stessi valori del gioco. Metà bassa della foto: mediana almeno 20-25 su 255; sul
  ponte, che è il punto più scuro, 15-20.
- **Trappole**: un disegno piatto a terra, per quanto bello, pare incollato: tutto quello che sta nel pavimento ha il suo buco (`incavi`) e sta a filo · un arco con fili di cera tesi pareva un arco da tiro · troppi raggi dalla volta paiono
  cascatelle: uno per sala, senza righe, solo pulviscolo, e **da una parte**, sennò copre il volto sopra il varco (per lo stesso motivo lanterne e catene si scostano: `_volti`) · un'iride a cerchi pare un bersaglio: raggi, pupilla piccola · un fregio
  di tre metri si riconosce dopo due campate: la cera della cornice cambia da sé col posto (`ghirlanda`) · lanterne di carta a decine diventano tutte bianche (`carta_forte`), e senza stecche paiono uova (`stecche`) · gli aloni addossati a chi guarda
  sono nebbia grigia (`sala_raggio` li spegne sotto i sei metri) · i livelli di dettaglio dell'importazione tolgono i punti in mezzo a un pannello piatto, e con loro la sfumatura scritta nei vertici: `carta_sfuma` alta diventa grigia da lontano.

### La Forgia: dentro il drago (`tools/effetti/sale_forgia.py`, `script/sale_forgia.gd`, `shader/forgia*`)
- **L'idea**: non è una galleria sotto una montagna, è l'interno di un drago che dorme, e i fabbri ci hanno costruito una fornace senza svegliarlo. Si entra dalla bocca (denti, gengive, la neve di fuori); le volte sono costole, il colmo è la
  spina, i muri sono scaglie grandi come scudi, il lago è lo stomaco, nei Mantici ci sono i polmoni. In fondo al Cuore c'è il muso, con la fornace murata in gola e nessuno dentro: Yan si è alzato da lì, restano i suoi mattoni e i tubi strappati.
- **Due mani che si distinguono sempre**: quello che è cresciuto (osso, scaglie, carne, uovo: curve, niente chiodi) e quello che è stato battuto (fasce, toppe, grate, incudini: ferro ammaccato, pochi chiodi grossi lungo l'orlo, un angolo
  che manca). Un pezzo nuovo deve stare da una parte o dall'altra.
- **Le ali** (`ALI`): ognuna una tinta di luce contro una di ombra. Comuni brace contro corno bruno; Fonderia oro contro il nero; Mantici verde rame dalla parte dei polmoni e caldi dalla parte del lago (`_faccia`, confine a x = 30); ponte e
  isola di ossidiana bruna; Cuore brace contro il bronzo verde. In ogni sala un punto freddo: uno squarcio con la luna (`SQUARCI`), l'acqua di tempra, la neve della bocca. (Fino al 31 dicembre ardesia, blu e viola.)
- **Nello stile antico** (1 gennaio, visto sala per sala): scaglie di corno e ferro con gli archi di crescita, la ruggine e il filo consumato dell'orlo; ossa d'avorio affumicato, con le crepe nere larghe due quadretti, le schegge saltate e la
  fuliggine che sale dal basso; carne conciata dal fumo col grasso giallo sui colmi (era gomma rosa); crogioli di ghisa (erano di marmo). Le fiamme sono quelle dipinte della Cripta (`Antico.fiamma()`, il punto è il piede), e **non ci sono più
  aloni**: attorno a ogni lanterna c'era una cipolla d'anelli. Il fuoco freddo dei Mantici brucia rame, ed è verde. L'aria rovente sul lago sta bassa: alta sette metri e rossa stendeva un telo davanti a mezza sala. I Fabbri di Cenere sono cenere
  scura sui carboni, non gesso rosa.
- **Respira**: `fiati()` (`forgia.gdshaderinc`) dice, per ogni punto della pianta, quanto lì filtra la brace e a che punto è il fiato: poche macchie per parete, ognuna col suo tempo. La usano scaglie, pavimento, costole e polmoni. `battito()` sono i due
  colpi del cuore (la valvola in mezzo alla sala del boss). Tutto con `TIME`, nessun nodo.
- **Com'è montata una sala**: griglia di 4,7 m; a ogni passo due costole vanno alla spina (`volta`), in mezzo c'è un modulo di muro (`muro_a…d`) stirato di poco. La costola è una sola forma: lo shader la allunga da cinque metri in su fino al colmo della
  sala (`INSTANCE_CUSTOM`). Dove c'è una porta il modulo si taglia da sé nello shader e sopra continua. Il telaio (`varco`) è largo sei metri, si stira per le altre misure.
- **La luce**: i lumi sono dipinti. `_lato` decide dove stanno torce, colate e squarci di ogni parete; `_porta_lumi` li dà a tutti i materiali dell'ala (al più 64: oltre, un avviso), che ci calcolano chiarore e riflesso (`lumi_sala`) e, da lontano, un
  filo sull'orlo delle scaglie fino in cima al muro (`riverbero`). Le luci vere sono quante prima, quasi bianche. Un lume in più si aggiunge a `_altri_lumi`.
- **I colori dei vertici sono dati**: R luce nelle pieghe, B spigolo (o quanto scotta, con `per_b`), G e A la materia, da una a quattro. Quale materia sia lo dice la ricetta (`materie` in `sale_forgia.gd`: `primo`, `secondo`, `terzo`, `quarto`).
- **Aggiungere un pezzo**: una funzione in `sale_forgia.py` (campi di distanza con `scolpisci`, o lastre e chiodi con `Rete`) e il suo nome in `FORME`; `--solo nome --foto cartella` per guardarlo, `--solo nome --dentro` per rimetterlo nel file; poi
  `importa.sh`, una riga in `materie` e `posa` (si ripete) o `nodo` (unico, o si muove). Oltre dieci copie per stanza: sotto i 5 mila triangoli.
- **Come si guarda**: `anteprima_prova --prova=forgia --passata=1` mette anche la passata finale; `--scatta=maglio1 --fotogrammi=48` fa partire una trappola. La luce si giudica comunque nel gioco vero.
- **Trappole**:
  - **Uno shader su tutto e la brace attorno a ogni scaglia è una rete**; i bottoni in fila sono lamiera antiscivolo; le martellate a celle un selciato; le crepe accese dappertutto a terra si confondono col lago; la brina a nuvole è una mucca. Un segno si
    ripete a chiazze, con del vuoto in mezzo.
  - Un `MultiMesh` solo per tutta la Prova non vuole distanza massima: si misura dal suo centro, e ai due capi le fiamme sparivano.
  - I colori dati a un MultiMesh non diventano lineari da soli, quelli dati a un materiale sì.
  - Due facce alla stessa quota tremano: la riva sotto il parapetto sta quattro dita sotto il pavimento.
  - Rumore semplice con una soglia netta = quadretti: si storcono prima le coordinate e si usa `fbm`. Dettagli più stretti di cinque punti dello schermo non si mettono nel rilievo (`rilievo()` lavora a blocchi di due): sull'osso c'è `inclina()`.
  - Se si allunga una forma nello shader si allungano anche le normali, a poco a poco, e le quote scritte in metri (cerchi di ferro, ruggine) si leggono com'erano prima (`alta`).
  - Una forma con spigoli doppi (tre facce sullo stesso) resta senza livelli di dettaglio e Godot non lo dice: si rifà con un altro passo, o si passa da `oggetti.salda`.
  - La passata finale mangia tutto quello che sta sotto 0,02 e accende ogni caldo: l'osso si dipinge grigio-azzurro, e un pavimento che si deve vedere sta attorno a 0,35.
  - Snellendo una forma i bordi aperti si ritirano anche di venti centimetri: un modulo di parete si scolpisce 45-60 centimetri più largo del suo posto, sennò fra due moduli resta uno spacco.
  - La carne si dipinge quasi marrone (`CARNE`) e sotto una luce quasi bianca: la passata finale satura, e un rosso già rosso diventa rosso puro; con la luce del giorno, azzurra, diventa viola.
  - Un numero che fa da seme ai numeri a caso passa dal vertice al punto con `varying flat`: interpolato cambia di un niente fra una riga e l'altra, e le gocce vengono a righe.
  - Niente tondi di luce a terra: `chiudi` svuota `c._aloni`. Fiamme e aloni svaniscono a due passi dalla visuale, e il foro che fa vedere chi gioca dietro ai muri non buca niente sotto i 40 centimetri.
  - Magli e sfiati si muovono solo se `gioco.gd`, all'avviso della trappola, chiama `cripta.scatta(id, secondi)`.

### Il Giardino: la luna è caduta nello stagno e si è rotta (`tools/effetti/sale_giardino*.py`, `script/sale_giardino.gd`, `shader/giardino*`)
**A che punto**: ci sono tutti e sei i gruppi (sale comuni, Porta della Luna, funghi, glicini, campo e stagno, Serra). Ridipinto il 1 gennaio nello stile antico (qui sotto), visto sala per sala nel gioco vero.
- **L'idea**: la luna in cielo è un'immagine; quella vera è qui, a pezzi, e i giardinieri li hanno piantati. Sotto tutto quello che cresce c'è una scheggia, e **ogni lume del giardino è una scheggia**, non una fiamma. In fondo Lian la rimette
  insieme: la Porta della Luna è fatta coi pezzi ritrovati, saldati con l'oro, e ne manca uno. (Nasceva argento, lilla, latte e verde acqua contro il blu: dal 1 gennaio no.)
- **Nello stile antico**: era l'ultimo posto pastello del gioco (siepi menta, funghi di plastica azzurra, pavimenti lilla, marmi bianchi). Adesso: siepi d'oliva con le chiazze secche color ruggine, pietra vecchia che cola e mette il lichene, funghi
  bruni a croste, glicine quasi nero col fiore spento, porcellana ingiallita, vetri da chiesa. Le schegge di luna restano l'unica cosa **chiara e fredda**, le lanterne e i ceri l'unica **calda** (`FUOCO` per la luce sulla pietra, `FIAMMA` per la
  lingua: con lo stesso colore, sommata alla pietra chiara, veniva bianca). I ceri (`_ceri`, `CERI`) stanno alle lapidi e all'altare: qualcuno ai Senza Luna porta ancora un lume.
  - Le tinte stanno in quattro posti: `ALI` in `sale_giardino.gd`, la voce `"giardino"` nella tabella delle Prove e in `ALI_TEMI` (`cripta.gd`), le materie in `giardino_corpo.gdshaderinc`, il `notte` di `giardino.gdshaderinc`.
  - **`di_notte` è un nome riservato**: `antico.gd` riscrive ogni funzione che si chiama così in «torna com'è». Qui ce n'era una che faceva un'altra cosa, e tutto il Giardino era iridescente. Adesso si chiama `chiaror_di_fondo`.
  - Una luce o una macchia larga e morbida, ridotta a tredici toni, disegna **curve di livello**: una mimetica. Si leggono in un punto spostato dalla lastra e da due rumori (`storto` in `giardino_pavimento`), così il tono cambia sull'orlo delle pietre.
  - Lucciole e aloni sospesi svaniscono sotto i cinque metri (`lontano` in `prova_luce`): addosso alla visuale erano quadrati bianchi.
- **Si guarda con** `tools/banco/sale.sh 4100 giardino` (anche `cripta`, `forgia`; `VISTE="fonte serra"` per due sale sole): il gioco vero, una foto per sala coi mostri che ci stanno. L'anteprima senza server non ha la passata finale, e i colori sono altri.
- **Le ali** (`ALI` in `sale_giardino.gd`: luce, foglie, pietra, pavimento, muschio di ognuna): comuni latte e lilla (siepi a onde e gobbe di luna, porte rotonde, mezzaluna intarsiata a cui manca un pezzo) · Bosco turchese (un pilastro sì e
  uno no è un tronco vero, funghi con le lamelle accese, stelle di terra che si gonfiano prima delle spore) · Viale viola (pergole, grappoli in due file, petali che cadono, il Cancello delle Spine con un bocciolo per serratura) · Campo dei
  Senza Luna (ogni lapide ha una conca vuota dove andava la sua scheggia, una sola ce l'ha ancora; il muro dei nomi; l'albero coi frammenti legati a un filo da chi ne aveva; lo stagno, la passerella di assi, la cappella di pietra) · **Serra**
  (è morto tutto, e il Custode ha rifatto ogni fiore di vetro: guardano il piedistallo vuoto da cui ha preso la campana che porta in testa; ferro a rami, vetri rotti, vasi dipinti a cobalto e saldati con l'oro) · Terrazza dell'Eclissi.
- **Com'è montato**: `muro`, `varco` e `frana` segnano soltanto; costruisce tutto `chiudi`, quando le porte si conoscono. Un muro è una fila di moduli di 6,6 m stirati di poco fra un pilastro e l'altro; ogni varco è una **porta a luna**
  (cerchio di conci, raggio 3,6 a sei metri di larghezza) e le siepi vicine si tagliano da sé sul cerchio, nello shader, coi dati della copia (`INSTANCE_CUSTOM`: x, y, z = di lato, raggio, quota; w = quanto è accesa la scheggia). Una stanza con
  muri suoi va in `MURI_DI` (cappella, Serra). `fuori` e `vuoto` sono ganci nuovi di `sale.gd`: il bosco attorno e lo stagno.
- **La luce**: i lumi sono dipinti (`lume(dove, forza, colore, portata)`), un materiale per stanza (`«materia:stanza:ala»`) riceve i 24 che gli arrivano (`_porta_lumi`). Le luci vere sono quelle di prima (la griglia di `Cripta`, Fonte, stagno, Porta) più una sull'aiuola della Serra. Un posto che non è una stanza ma ha i suoi
  lumi (lo stagno) si dichiara in `_rett`.
- **I colori dei vertici sono dati**: R pieghe, G quanto si muove, B spigolo (nei grappoli: 0 in cima, 1 in punta), A la materia / 15 (`PIETRA … GRAPPOLO` in `sale_giardino_attrezzi.py`, lo stesso ordine in `giardino_corpo.gdshaderinc`). UV2: x un
  numero a caso (nel vetro la tinta), y = 1 foglie, petali e porcellana dipinta, che hanno UV vere.
- **Aggiungere un pezzo**: una funzione nel file dell'ala (`sale_giardino.py` sale comuni, `_ali.py` le tre ali, `_serra.py` Serra, cancello, coppa) e il suo nome in `FORME`; `--solo nome --foto cartella` per guardarlo, `--solo nome --dentro` per
  metterlo nel file, `importa.sh`, poi `posa` (si ripete) o `nodo` (unico, o si muove). Le pelli dipinte le fa `sale_giardino_pelli.py`.
- **Trappole**:
  - **Tondo e liscio si fa a mano, non con la griglia** (`_giro`, `tornio`, `blocco`, `attorno`): vasche, anelli, conci, gradini, cappelli dei funghi venivano frastagliati e col doppio dei triangoli. La griglia va bene per pietra rotta e cortecce.
  - Una forma scolpita che finisce a terra si taglia **25-30 cm sotto** il pavimento: il bordo aperto viene a denti, e se è a filo si vede.
  - Una scheggia con la stessa luce su tutte le facce è una macchia bianca: ogni faccia della rottura ha la sua (`faccia`), più forte di sotto. Il lume di una cosa caduta sta a un paio di metri, sennò la brucia.
  - La passata finale qui fa `1,25·c − 0,116` e spinge i mezzi toni verso il blu: pietre e pavimenti si dipingono caldi, i lumi quasi bianchi, sennò tutto diventa viola.
  - Un tronco sotto il filo della siepe sparisce fra le foglie (restavano solo le mensole, come dischi bianchi per aria): va 20 cm in fuori.
  - Il muschio in tutte le fughe è una rete verde: a chiazze, e dove si cammina (`_sentieri`) la pietra è pulita.
  - I tondi (oculi, lune, gobbe) si mettono solo dove il modulo si stira poco (5,9-7,5 m), sennò diventano uova. Un MultiMesh non sopporta misure negative: la forma girata si fa con `Pezzo.specchio()`.
  - La luna in cielo sta davanti a chi avanza (+z): un pezzo di luna caduto nella stessa direzione ci si sovrappone e non si legge più nessuno dei due (`CADUTE`).
  - Davanti al cancello il bosco si apre (`fuori`): alla partenza la visuale sta lì, dietro il cancello.

## Chi tiene insieme il branco, e uscire a metà (26 dicembre, sera)
Era rimasto da fare «branchi di Cripta e Forgia che contino come quelli del Giardino». Nella Forgia i bot arrivavano da Yan in 25 secondi: i branchi cadevano in tre secondi l'uno. Solo più vita sarebbe stata noia: ogni Prova ha
un mostro da abbattere per primo (`LEGAMI` in `shared/prove.js`, regole in `server/prove.js`).
- **Cripta**, le Lanterne Insonni: *velo*, i compagni subiscono il 40% in meno dai colpi diretti (ferite e veleni passano sotto). **Forgia**, gli Spiriti: *mantice*, i compagni colpiscono una volta e mezza più forte e molto più
  spesso. **Giardino**, i Lumi: *riaccende*, un lancio di 4 secondi che si può interrompere e rialza i caduti col 60% della vita, ognuno una volta sola e senza rendere forze di nuovo.
- Chi lega **balza alle spalle dei suoi** (`BALZO`: con un nemico sotto i 6 m va a 9 m, ogni 10 s; stordito o rallentato non può). È quello che fa funzionare tutto: in mezzo agli altri lo abbattevano per caso i colpi ad area, e
  ignorarlo non costava niente (misurato). Per la stessa ragione ha **meno** vita dei compagni: se ne ha di più, conviene lasciarlo per ultimo.
- **Si vede** (`legame.gd`, `legame.gdshader`): una corda di paglia con le strisce di carta scritta, un tubo di brace coi carboni che corrono, un filo pallido con le fiammelle. Due disegni a branco. I numeri dei colpi sotto il velo sono
  viola. Lo si dice nella finestra del Custode, e a tutti la prima volta che un branco si sveglia.
- **Vita**: sentinella 6400, ombra e lanterna 3400; fabbro 13000, cane 7000, spirito 6500, martellatore 26000; statua 14000, volpe 7600, velo 7000, lume 7000, giardiniere 32000; Yan 180 → 160 mila.
- **Misure**. `node tools/sim/veloce.mjs --modo legami --prova cripta --livello 20` (due secondi): chi colpisce il più vicino invece di chi lega ci mette il 36% in più in Cripta, l'1% nella Forgia, il 30% nel Giardino, e subisce il
  99%, il 75% e il 54% in più. Prove intere, tre bot attenti (tempo in tutto, e di questo quanto nelle stanze): Cripta +2 1:38 (0:50), +8 3:13 (1:19); Forgia +2 2:15 (0:55; prima 0:25), +8 4:03 (1:21; prima 0:33); Giardino +2
  2:09 (0:44), +8 4:54 (1:14); nessuno caduto. `prova.mjs --distratti` gioca senza badarci. Una Prova intera varia di ±10 secondi: per tarare un branco si usa `veloce`.
- **Uscire a metà**: sotto la minimappa c'è sempre un pulsante, spento, per lasciare la Prova o lo scontro con un Esattore; il primo clic chiede e dice che cosa si perde, il secondo esce. Prima nelle Prove compariva solo passandoci
  sopra, e nei raid non c'era.
- Prova automatica: `node tools/prove/legami.mjs` (18). Al banco: `prova_fx --legame=velo|mantice|riaccende --mostro=lanterna_cripta,sentinella_cripta,ombra_cripta --bersagli=4`.
- **Non provato**: con persone vere, che ci mettono di più dei bot e non interrompono sempre.

## La settimana: i tre cofani di Yun e l'albo (30 dicembre)
«Cosa manca per renderlo un gioco completo»: chi era arrivato in cima non aveva un motivo per tornare la settimana dopo. E guardando i premi è venuto fuori un guasto: **le Prove e i boss del mondo davano pezzi al massimo di
livello 45**, mentre ne esistono fino al 60; il Dormiente del Lago, livello 64, lasciava roba vecchia di quindici livelli.
- **Il tetto** ora è `LIV_PEZZI_MAX` = 60 per i boss (livello del boss + 3) e `livPremioProva` per le Prove: fino al 40 è come prima, poi mai più di cinque livelli sopra chi gioca (sennò un +12 dava a un 45 pezzi da 60).
- **I cofani** (`shared/cofani.js`, `server/cofani.js`). Ogni Prova finita in tempo mette un sigillo, a chiunque sia dentro. Con **uno** si apre il ferro (essenze, frammenti, sigilli del fabbro e dell'Ascensione, tael), con **tre** la
  lacca (il pezzo d'armatura che si ha più indietro, epico e già potenziato; dal +10 leggendario), con **sei** la giada (un'arma leggendaria che parla alla propria Via, con un'anima che non si possiede ancora finché ce n'è una).
  Il lunedì (mezzanotte di Greenwich, come le piante e l'Arena) se ne apre **uno solo**. Quanto vale un cofano lo dice la Prova più bassa fra quelle che servono ad aprirlo: sei Prove facili non fanno una giada bella.
  - Quello che c'è dentro si tira a sorte la prima volta che si guarda e resta quello. La giada ne tiene una per Via, perché la Via si può cambiare. Chi non viene lo ritrova anche dopo settimane, finché non guadagna sigilli nuovi.
  - Aprire la giada calma la sete (`ch.sete`), come trovare un'arma leggendaria.
- **L'albo**: di ogni Prova la più alta della settimana, coi nomi e il tempo, nella finestra di Yun. Di ogni compagnia resta solo la migliore; il lunedì chi è in testa a tutto porta per sette giorni il titolo «Il Sigillo più Alto»
  (a parità di sigillo, chi aveva più tempo avanzato). Sta in `db.data.albo`.
- **Si vede** (`cofani.gd`, `cofano.gd`): tre cofani scolpiti (`tools/effetti/cofani.py` → `modelli/cofani.glb`, 17 s) su tre gradini accanto a Yun, in ogni villaggio, e gli stessi dentro la sua finestra (`pagina_cofani.gd`). Ognuno
  vede i suoi: a ogni Prova finita un foglio di carta si stende sul coperchio (`sigillo_carta.gdshader`), il lunedì i segni ardono, i coperchi si sollevano di un dito e sussultano. Scelto uno, i fogli bruciano, il coperchio si
  spalanca e ne esce la cosa vera (`OggettoTerra`); gli altri due ricadono. Dal 31 dicembre sono cose vecchie (ruggine, lacca scrostata, giada scura): lucidi, accanto ai villaggi a mattoni, sembravano di plastica.
- Prova automatica: `node tools/prove/cofani.mjs` (47, orologio finto). A mano: `/cofani pronti 6 8`, `/cofani sigillo 6`, `/cofani lunedi`, `/cofani albo …`; in «Prova tutto» sotto «Prove del Sigillo».
  Al banco: `prova_hud --mostra=cofani|cofani_pronti|cofano_giada|cofano_ferro`; nel villaggio `prova_mappa --mappa=regni --villaggi=fenice --cofani=3.75:-213.75:0`.
- **Non misurato**: quanto in fretta si arriva a +9 con un ferro alla settimana. I numeri vengono dai prezzi: a +6 un ferro vale quattro o cinque Prove finite, ma con persone vere
  non l'ha provato nessuno.

## I cofani e l'albo dopo il collaudo dell'economia (31 dicembre)
- **Il Cofano di Ferro con le pile quasi piene.** `apriCofano` contava le caselle oggetto per oggetto: con quattro pile quasi piene e una sola casella libera ognuna «ci stava» grazie alla stessa casella, il cofano
  si apriva, la prima se la prendeva e l'avanzo delle altre spariva (nemmeno a terra), col cofano della settimana ormai andato. Ora si chiede a `entrano(borsa, tutto)` (`server/sociale.js`): se non entra tutto il
  cofano **non si apre** e lo dice. Chi dà più oggetti insieme passa da `entrano`, non da `canAdd` uno alla volta.
- **L'albo va per nome**: un personaggio eliminato ne esce (`alboDimentica`: le righe della sua compagnia restano, senza di lui) e perde «Il Sigillo più Alto»; prima lo ereditava chi ne rifaceva uno con lo stesso nome.
- Prova: `tools/prove/economia.mjs` (capitoli «Il Cofano di Ferro» ed «Eliminato e rifatto con lo stesso nome»); in `cofani.mjs` la verifica sul ferro ora aspetta «non si apre finché non ci sta tutto».
