# Il mondo: terreno, villaggi, luoghi, mappe lontane

## Terreno, mappe lontane e villaggi (prime stesure)
- **Mondo più leggero e terreno con texture dipinte** (l'autore: «la mappa principale è molto pesante… più bello con
  texture migliori ma non più pesanti»). Misura con il comando `stat nome` del copione (disegni, triangoli, ms): nel
  container da ~3600-4000 disegni e ~4,2 milioni di triangoli a fotogramma a ~1200-2200 disegni e ~0,7-0,9 milioni; tempo
  del fotogramma (resa software, senza GPU: vale solo come rapporto) da ~1,3-1,6 s a ~0,76-1,0 s. Cosa è cambiato:
  `terreno.gdshader` campiona 8 materiali dipinti (`godot/texture/terreno.png`, atlante 4×2, ora da 1024 px, con altezza in
  alfa, generato da `python3 tools/godot/texture_terreno.py`; caricato come file in una `Texture2DArray` da
  `Mondo.strati_terreno`) al posto del rumore calcolato a ogni punto, con incastro per altezza ai confini e
  `texture/variazione.png` contro la ripetizione; piante divise in zolle di 64 m con distanza di vista (`_semina`);
  edifici dei villaggi fusi per materiale (`Edifici.fondi`); ombre del sole a 2 fasce fino a 95 m, atlante 2048, MSAA 2x
  in Alta e FXAA in Media; luci di lanterne e fucina che si spengono oltre 45-60 m; `Personaggio.sfoltisci` toglie i
  capi non indossati (erano un centinaio di mesh nascoste per personaggio); visuale fino a 620 m, nebbia un po' più fitta.
  Visti a schermo: villaggio, strada, campagna, altopiano. Non visti: altri due villaggi, neve e sabbia da vicino, mappe
  lontane (usano ancora `terreno_mappa` con il rumore). Restano ~1200 disegni nel villaggio: personaggi, PNG e obelischi.
- **Mappe lontane con texture dipinte e villaggi con più carattere** (seguito della voce sopra: «migliora tutto il
  migliorabile»). Mappe: `terra_lontana.gd` usa ora `terreno.gdshader` (nuovo parametro `centro`) con 8 strati scelti fra
  due atlanti (`TerraLontana.STRATI`, `Mondo.strati_da(["m0", "t4", …])`); secondo atlante `godot/texture/terreno_mappe.png`
  (muschio, foglie di bambù, terra umida, roccia muschiosa, sabbia rossa, arenaria, argilla crepata, ghiaia del deserto;
  ora li dipinge `tools/godot/terreno_mappe.py`: vedi «Terreni delle mappe lontane ridipinti»). I pesi (1 px = 2 m) si calcolano una volta per mappa in
  `_pesi` da pendenza, quota, rumori `FastNoiseLite` in blocco, sentieri arrivo → centro → obelischi, lettiera sotto i
  bambù, erba secca attorno ai cespugli, lastricato attorno all'arena e viali dalle porte (0,3-0,7 s nel container
  carico). Piante a zolle con `Mondo.semina` (statica, condivisa); i fusti dei bambù (1372 triangoli l'uno, 4017 nella
  Selva) senza ombra e visibili fino a 120 m. Arrivo, rovine e arena passano da `Edifici.fondi`. `terreno_mappa.gdshader`
  tolto. Villaggi (`edifici.gd`, `villaggio.gd`): tetti con code ricurve al colmo, punte e campanelle agli
  angoli (`tetto(..., ornati)`), griglia dei tetti in proporzione (le mura passano da 1568 a ~190 triangoli a tratto);
  case con tendina sulla porta, insegna dorata (motivo astratto) e lanterne di carta alla gronda; porte con basi di
  bronzo, mensole, targa e secondo tetto; mura più alte con coronamento; torri ottagonali sugli ostacoli dei tratti ai lati
  di ogni porta e lungo il giro, con stendardi del regno; fili di lanterne fra le gronde (sopra la testa); bancarelle con
  merci (armi: lame, scudi, lance; erbe: ceste, vasi, mazzi appesi); piazza lastricata con cordolo e, al posto del pozzo
  (stesso ostacolo), un elemento per regno: braciere della Fenice (con luce), tigre che scende dal monte, fontana del Drago (scolpiti: «Le statue»);
  casse, botti e pini in vaso dentro la fascia d'ostacolo delle mura. Niente di nuovo sta dove il server lascia passare.
  `Edifici.fondi` ora fonde anche le mesh con figli (prima tetti e stendardi restavano fuori: un disegno ciascuno).
  Copione: `vicino x z` aspetta che il personaggio arrivi dopo un `/tp` (con la macchina carica la risposta tarda minuti).
  Misura (`stat`, vecchio e nuovo in parallelo con due server; ms molto rumorosi, contano disegni e triangoli):
  Selva 841 → 887 disegni, 7,03 → 2,19 milioni di triangoli; Distesa 958 → 959, 514k → 391k; Arena 1326 → 836, 438k →
  472k. Villaggi (dalla porta / in piazza): Fenice 1386 → 1341 e 727k → 665k / 1226 → 1249 e 659k → 681k; Tigre
  1427 → 1389 e 669k → 605k / 1186 → 1236 e 593k → 662k; Drago 1355 → 1306 e 643k → 581k / 1162 → 1209 e 483k → 536k.
  In piazza i triangoli salgono del 3-12% (i tetti fusi non si scartano più a pezzi fuori vista; i PNG che si muovono
  danno ±7% fra una prova e l'altra), dalla porta scendono dell'8-10%; ms invariati entro il rumore.
  Visti a schermo: le tre mappe (arrivo, dall'alto), i tre villaggi (porta e piazza). Non visti: Forward+, l'interno delle
  mappe lontano dall'arrivo, i villaggi di notte; le lanterne di carta non fanno luce vera (solo emissione).

## Mappe da esperienza e Arena PvP
- Definizioni in `shared/mappe.js` (nessun import: lo importano `data.js`, che aggiunge `MOBS_MAPPE` a `MOBS` e
  `NPC_MAPPE` a `NPC_ROLES`, e `world.js`, dove `heightAt`, `safeZoneAt` e `zoneAt` passano alle mappe per x > `MAPPE_X` = 5000).
  **Selva dei Mille Steli** (centro 6000, 0; raggio 160; livelli 30-40, minimo 28), **Distesa dei Venti Rossi** (7000, 0;
  raggio 170; 40-50, minimo 38), **Arena del Loto Cremisi** (8000, 0; pavimento di raggio 58, 4 porte con nicchie sicure).
  Poi le **Vestigia del Trono Vuoto** (9000, 0; raggio 165; 48-56, minimo 46: vedi «Blocco 9»).
  Terreno da `altezzaMappa` (stessa funzione per server ed esportazione), arrivo pianeggiante e sicuro, confine circolare.
- Server in `server/mappe.js` (metodi aggiunti a World con `installaMappe`): branchi e obelischi (`initMappe`), PNG `guida`
  (anche nei villaggi, `VILLAGE_LAYOUT.npcs`) e `araldo` (nicchie dell'arena), messaggio `viaggio` (`info`/`vai`/`torna`),
  PvP dell'arena (`pvpArena` in `canAttack`, `alleato` per cure e sostegno), uccisioni annunciate (`arena_k`) e classifica
  della sessione (`arena`), rinascita a una porta (da soli dopo 5 s), nessuna perdita alla morte nell'arena.
  Al login: chi era in una mappa da esperienza riparte dal suo arrivo (se ha il livello), dall'arena si torna al villaggio.
  Comandi GM: `/tp selva|distesa|arena`.
- Client Godot: `mappe.gd` (geografia e altezze da `dati/mappe.bin`), `terra_lontana.gd` (terreno, piante, arrivo, rovine,
  arena costruita da codice), `viaggi.gd` (finestra della guida, classifica, annunci); shader `terreno_mappa` e `arena`.
  Gli shader `pietra`, `intonaco` e `roccia` hanno il parametro `origine`: lontano dall'origine il rumore perde precisione,
  quindi nelle mappe i materiali si copiano con il centro della mappa (`TerraLontana._localizza`).
- Prova con bot: `node tools/prove/mappe.mjs [porta]` (27 verifiche: viaggi, mostri, obelisco, ritorno, confini, arena, gruppo, rientro).
  Viste a schermo nel client Godot: le tre mappe con i loro temi e gli obelischi dentro Selva e Distesa.
  Non viste: la finestra dei viaggi, la classifica dell'arena, i branchi del mondo aperto e l'uscita dai muri nella cripta.
- Revisione del server (controllore): corretti viaggio con mappa inesistente (faceva cadere il server; ora `Object.hasOwn`
  e try/catch attorno a `world.handle`), sostegno dalle nicchie dell'arena (`alleato`), finale della Via nella barra al
  login (`autoQuickbar` in `addPlayer`), veleni e ondate azzerati da `viaggia` e alla morte, `interrompi` con `canAttack`.
  Deciso: l'arena resta PvP anche con `cfg.pvp` spento (ci si entra apposta dall'Araldo; `cfg.pvp` vale per il mondo
  aperto). Corretto: un tentativo di stordimento respinto in PvP non rinnova più la finestra di 15 s (prima l'immunità
  con più storditori non finiva mai); la finestra riparte solo dagli stordimenti andati a segno.
- Nota per l'orchestrazione con agenti: mai `pkill -f "node server/index.js"` (uccide i server degli altri agenti):
  chiudere solo per porta, `kill $(lsof -ti tcp:PORTA)`.

## Blocco 2 (fatto): Selva, Distesa e Arena di notte
- **Terreno**: `godot/texture/terreno_mappe_notte.png` ha gli stessi 8 materiali e le stesse forme di `terreno_mappe.png` (rifatti
  tutti nel Blocco 24: vedi «Terreni delle mappe lontane ridipinti»).
  `Mondo._riquadro(nome, di_notte)` la prende da sé per i riquadri «m». **Gusto**: la prima versione della Distesa era
  troppo magenta: tenere le dune sul viola-blu, poco sature.
- **Punti accesi del terreno**: in `terreno.gdshader`, di notte, i puntini molto chiari e saturi delle texture (spore,
  crepe, schegge, fiorellini) fanno un filo di luce (`EMISSION`, proporzionale a `notte`); neve e riflessi chiari no
  (poco saturi).
- **Chiome**: `chioma.gdshader` ha `tinta_notte`, `forza_notte`, `luce_notte` (con l'uniforme globale `notte`): di notte
  le foglie virano verso la tinta della zona. Nel mondo dei regni azzurrine (di base), nelle mappe i valori di
  `Tenebra.LUCI_MAPPE[id].chioma`.
- **Luci della notte nelle mappe**: `Tenebra.luci_mappa(radice, id, veg, centro)` (chiamata da `TerraLontana._piante`):
  funghi ai piedi di un fusto ogni `ogni`, gigli accanto ai cespugli, schegge d'obelisco accanto alle rocce, nei colori
  di `LUCI_MAPPE` (Selva verde, Distesa braci, Lago azzurro e osso, Vestigia viola e rosso, Arena rosso); a zolle.
  Di giorno restano ma quasi spenti (uniforme `notte`).
- Visti a schermo: Selva (arrivo, dentro il bambù, giorno, tramonto, notte), Distesa (arrivo, dune, dall'alto), Arena di
  notte. Non visti: i bordi delle mappe lontano dall'arrivo, le mappe con la pioggia o la tempesta di notte.

## Blocco 3 (fatto): villaggi che si accendono di notte, tre elementi nuovi
- **`Edifici.lume(colore, acceso, spento)`** (`shader/lume.gdshader`, uniforme globale `notte`): il materiale di tutto
  ciò che fa luce nei villaggi. Di giorno quasi spento, dal tramonto acceso, di notte tremola appena (ogni finestra
  per conto suo). Lo usano la carta delle finestre (case, pagoda, torri), le lanterne di carta, le fiammelle delle
  lanterne di pietra, candele e lumini. Chi aggiunge una cosa che fa luce in un villaggio usi `lume`, non
  `mat(…, emissione)` (che resta per fuochi e braci sempre accesi).
- **Luci vere** dei villaggi nel gruppo `luci_notte` (meta `energia`): `Tenebra._process` le tiene al 10% di giorno e
  piene di notte. **Falene** (`Edifici.falene`, gruppo `falene`) attorno alle lanterne di pietra, solo di notte e
  entro 38 m. **Aiuole** di fiori che si accendono lungo le mura (un MultiMesh per villaggio, `tenebra_fungo`).
- **Elementi nuovi** (`VILLAGE_LAYOUT.elementi` in `shared/world.js`: tipo, x, z, r → ostacolo tondo in
  `buildColliders`; `Edifici.elemento(tipo, tetto, accento)`, rivolti verso la piazza), negli angoli liberi lontano
  dalle strade delle porte: **altarino degli antenati** (−8,3, −24,5, fra la pagoda e la sala: nicchia col tetto, tavoletta, incenso, dieci candele,
  offerte), **campana del borgo** (24, 26: quattro colonne, tettoia, campana di bronzo col battente a tronco),
  **albero dei desideri** (−24, 26: tronco spoglio in un'aiuola di pietra, nastri rossi, strisce coi voti, lumini e
  candele). Per ora sono da guardare: nessuna interazione. Dopo aver toccato `VILLAGE_LAYOUT`: `npm run godot:dati` e
  riavviare il server.

## Blocco 4 (fatto): atmosfera — nebbia vera, scenografia cupa, vita e suoni d'ambiente
L'autore, visti i primi tre blocchi: «lavoriamo molto anche sull'atmosfera dark fantasy, deve dare l'idea bene, è
necessario immergersi, non avere solo i colori». **Da qui in poi ogni blocco deve portare atmosfera, non solo tinte**:
profondità (nebbia, sagome), oggetti che raccontano (rovine, ossa, armi abbandonate), luce che conta (pozze di luce nel
buio), cose che si muovono (corvi, pipistrelli, falene), suono.
- **Nebbia volumetrica** (Forward+, `Tenebra._nebbia_volumetrica`, solo qualità Media e Alta): un velo leggero
  dappertutto (fasci di luce del sole basso e della luna, aloni delle lanterne) e i **banchi bassi** che strisciano sul
  terreno (`shader/nebbia_bassa.gdshader`, un `FogVolume` grande quanto il mondo: la quota del terreno arriva da una
  texture fatta con `Dati.altezze`, il rumore 3D li fa muovere, ristagnano nelle conche). Crescono di notte, all'alba e
  al tramonto, con la nebbia e la pioggia. **Da sapere**: di notte la nebbia senza luce propria diventava un sipario
  nero → ha un chiarore suo (`volumetric_fog_emission`, colore della luna) e prende la luce d'ambiente. Vale solo nel
  mondo dei regni (le mappe lontane e le Prove non hanno ancora i banchi bassi).
- **Scenografia** (`shared/scenografia.js` → `W.scenografia()`, ~350 oggetti da un seme fisso; `SCENA_TIPI[tipo].r` =
  raggio dell'ostacolo in `buildColliders`; in `gioco.json` come `SCENOGRAFIA` [tipo, x, z, rot, scala]; client
  `godot/script/scenografia.gd`, una funzione per tipo con gli attrezzi di `Edifici`, zolle di 64 m fuse per
  materiale): alberi morti, ceppi, lapidi storte con la candela, ossa, **carcasse** (le costole di una bestia enorme),
  colonne e **archi in rovina** con la pietra runica in chiave, **statue** ammantate senza volto con la ciotola dalla
  fiamma fredda, **pietre runiche** che di notte si accendono, **spaventapasseri** dagli occhi di brace; lungo le
  strade **lanterne appese ai pali** (luce vera + falene), edicole con le candele, gabbie di ferro, carri abbandonati,
  stendardi laceri; sull'Altopiano delle Spade Spezzate **spade giganti** piantate o spezzate e fasci di lance. A
  chiazze: un rumore decide i «posti cupi», radi altrove; niente in villaggi, luoghi, strade, acqua, pendii, radura
  delle simulazioni e arene dei boss. Dopo aver toccato `shared/scenografia.js`: `npm run godot:dati` e riavviare il server.
  Le forme oggi sono scolpite: «Gli oggetti sparsi», in fondo.
- **Vita d'ambiente** (`godot/script/corvi.gd`, `shader/corvo.gdshader`): stormi di corvi che girano sopra i posti
  cupi (`Scenografia.cupi`) e pipistrelli che escono col buio — due MultiMesh animati dallo shader (orbita e battito
  d'ali in `INSTANCE_CUSTOM`, nessun conto per fotogramma); corvi appollaiati sui posatoi annotati dalla scenografia
  (`Scenografia.posatoi`) che **volano via gracchiando** quando la visuale arriva a 10 m e tornano dopo 45 s.
- **Lume del viandante** (`Tenebra._lume_mio`): di notte (e nelle Prove) chi gioca porta una luce calda di 11 m.
- **Suoni d'ambiente** (`godot/script/ambiente_sonoro.gd`, generati da codice, **mai ascoltati**: sono segnaposto):
  fondi ad anello vento, pioggia, grilli della notte (volume da ora, tempo e zona); versi ogni 28-75 s (gufo o lupo di
  notte, corvo di giorno); la campana del borgo all'alba (6) e al tramonto (19) entro 150 m da un villaggio.
- Copione: `occhio x su z tx tsu tz` = visuale libera per le foto (quote in metri sopra il terreno); `occhio` la toglie.

## Terreno di notte, luoghi, Borgo dell'Aurora
- **Terreno ridipinto per la notte** (l'autore: «procedi con texture del terreno e luoghi nuovi»):
  `tools/godot/texture_terreno.py` ha `fai_notte()` → `godot/texture/terreno_notte.png` (gli stessi 8 materiali a
  **1024 px** per riquadro; tutti ridipinti nel «Blocco 18»): erba verde viva con ombre blu e fiorellini accesi, erba d'argento, sottobosco blu
  con foglie viola e spore, sabbia lilla, terra viola coi sassolini, roccia azzurra con licheni turchesi, neve blu,
  **selciato di ciottoli tondi** viola e azzurri col riflesso della luna (`luce_da`: ombreggiatura dipinta dal rilievo).
  Il client lo usa a stile acceso: `Mondo.notte` (lo mette `Tenebra._mostra`), `Mondo._riquadro` sceglie l'atlante,
  `strati_da` porta tutti i riquadri di una pila allo stesso lato (le mappe lontane mescolano riquadri dei due atlanti).
- **Luoghi nuovi nel mondo aperto** (valgono per tutto il ramo, non solo a stile acceso, perché cambiano terreno e
  ostacoli): `shared/luoghi.js` (`LUOGHI`: posizione, `rot`, `piano` {y, r0, r1} che spiana il terreno in `heightAt`
  via `quotaLuoghi`, `urti` in coordinate locali aggiunti a `buildColliders`, `libero` = niente piante
  nell'esportazione, `quiete` = niente branchi in `initSpawns` e nome della zona in `zoneAt`; `ponte` {lung, larg, y,
  arco}). Client: `godot/script/luoghi.gd` (`Luoghi.crea(mondo)`, da `Mondo._ready`) li costruisce da codice e li fonde
  per materiale; nomi sulla mappa grande. Sul ponte si cammina alla quota dell'impalcato: `Dati.altezza` la aggiunge,
  `Dati.altezza_terreno` è il terreno vero (lo usa la mesh del terreno).
  **Passerella delle Lucciole** (−116, 169: ponte di legno a schiena d'asino, pali, corde, lanterne), **Giardino della
  Fonte Lunare** (96, 60: terrazza lastricata, emiciclo di archi con l'edera, aiuole di fiori viola, vasca con una
  colonna di luce azzurra), **Torre del Guardiano Muto** (−92, −172: torre tonda diroccata su un colle fra i pini, una
  feritoia accesa), **Campo dei Senza Nome** (−100, 44: rifatto scolpito, vedi «I luoghi dei tre regni scolpiti (Blocco 36)»). Dopo aver toccato `shared/luoghi.js`: `npm run godot:dati` e riavviare il server.
- **Borgo dell'Aurora** (l'autore: «procedi con il villaggio sulla neve e la Prova in questo stile»): quinto luogo in
  `shared/luoghi.js` (`tipo: 'neve'`, 196/−196, nell'angolo nord-est a ridosso dei monti: sulla mappa il nord è z negativa; `/tp borgo`, e così gli altri
  luoghi: `/tp giardino|torre|cimitero|ponte`). I campi dei luoghi nati qui valgono per tutti: urti a rettangolo `{ t: 'b', x, z, hw, hd, rot }`, `colli` (gobbe sopra il
  piano), `neve` { r0, r1 } e `sentieri` (li dipinge `pitturaLuoghi` → `tools/godot/esporta.mjs` nei pesi di neve e
  selciato del terreno), `png` (li fa nascere `initNpcs`), più i dati che il client legge per costruire (`case`, `pini`,
  `lampioni`, `torre`, `cancello`, `banco`). `gioco.nome_zona()` conosce i luoghi. **Com'è fatto adesso**: «Il Borgo dell'Aurora a mattoni», più sotto.

## Blocco 5 (fatto): luoghi con qualcosa da fare — tempio caduto, santuario, bivacco, fuochi
Cinque luoghi nuovi in `shared/luoghi.js` (campi nuovi: `punti`, `rito`, `offerta`, `branchi`, `terra`, `arida`),
costruiti da `godot/script/luoghi.gd`; le cose da fare stanno in `server/luoghi.js` (installato su World).
- **Punti dei luoghi** = entità di tipo PNG con ruolo `falo` | `altare` | `braciere` (ci si «parla» col clic, come
  coi PNG: `luoghiPng` in testa a `onNpc`); stato `st` (0 spento, 1 acceso, 2 braci) e `tg` (taglia) nelle info.
  **Da sapere**: per rimandare al client l'aspetto cambiato serve `e.vis++` oltre a `touch` (`cambia(e)`). Nel client
  `Entita._costruisci` li disegna con `Fuoco.punto(info)` (`godot/script/fuoco.gd`), i PNG veri stanno in `_png()`.
- **Fuoco** (`fuoco.gd`, `shader/fuoco.gdshader`): lingue di fiamma su quadrati rivolti alla visuale (uniforme
  d'istanza `fase`), faville, colonna di fumo che si vede da lontano, luce che tremola e una **pozza di luce a terra**
  (disco additivo `chiazza`: di notte il terreno è blu e la luce arancio vera non si vedeva). Tinte `fuoco` e
  `spettro` (la fiamma fredda verde acqua del rito). `Tenebra.buio` (statica) = la notte di adesso, per chi non ha il
  nodo; gruppo `nebbie_notte` (FogVolume locali con meta `densita`: radi di giorno, pieni di notte).
- **Tempio dei Giuramenti Infranti** (−203/−101, `/tp tempio`; ovest, sotto i monti, terra morta attorno: `arida`
  entra in `terraMorta`): viale di colonne spezzate con due sentinelle, sala senza tetto (colonne intere, mozze,
  cadute), muro di fondo con l'occhio rotto, il **Giurato** di pietra inginocchiato e senza testa con la spada
  piantata (la testa è rotolata fra le colonne), altare, cerchio del rito. **Rito**: accesi i tre bracieri (restano
  accesi 90 s) si desta **Il Giurato Senza Riposo** (`giurato_caduto`, élite di livello 24, 15000 vita, lancio ad
  area da interrompere; figura in `Mostri.STATUE`); abbattuto lascia a ciascuno di chi l'ha combattuto un pezzo della
  sua classe del livello 25 (Pregiato 55%, Raro 33%, Epico 12%) e i bracieri restano braci per 10 minuti; lasciato
  solo 150 s torna alla pietra. Due branchi di Spiriti della Lanterna vegliano il viale. GM: `/rito`, `/rito pronto`.
- **Santuario delle Cento Campanelle** (147/−49, `/tp santuario`; colle a est): scala di pietra sotto sette portali
  laccati, terrazza col padiglione (finestra tonda accesa, campana), l'**Albero Bianco** (chioma di cespi che di
  notte fa luce, petali che cadono), corde di campanelle fra i pali (MultiMesh), conca dell'incenso. **Offerta**
  all'altare: 15 tael per livello → «Favore delle Campanelle» 30 min (+12% tael, +8% bottino); il primo tocco dice
  il costo, il secondo entro 20 s paga.
- **Bivacco dei Senza Strada** (−22/158, `/tp bivacco`; a sud, 50 m dalla Valle delle Braci) e due **fuochi
  solitari** in riva ai laghi (`/tp fuoco_riva`, `/tp fuoco_pietre`). **Riposo** (`RIPOSO`): entro 6,5 m da un
  fuoco, fuori dal combattimento da 5 s, vita e Mana +6% al secondo; dopo 6 s «Ben riposato» 20 min (+5%
  esperienza). Cliccando il fuoco lo si sceglie per **rinascere** (`ch.falo`; `dead` porta `falo`, `respawn` con
  `mode: 'falo'`; solo per chi cade nel mondo aperto; terzo pulsante nella finestra della morte). Al bivacco la
  **Vivandiera Ruo** (negozio `erbe`) e il **Vecchio Han** (ruolo `veterano`: frasi a rotazione che indicano gli
  altri luoghi, `FRASI_VETERANO`).
- Gli effetti dei luoghi (`BUFFS` con `luogo: true`) si salvano in `ch.favori` (id → scadenza), tornano rientrando
  e **si perdono cadendo**. `recalc` somma ora `expPct`, `taelPct`, `dropPct` anche dagli effetti.
- Nebbia bassa anche nelle **mappe lontane** (`Tenebra._materiale_mappa`, `BANCHI_MAPPE`: Selva ×1,5, Distesa
  ×0,55, Arena ×0,8); nelle Prove no (lì l'aria è la loro: si farà col ritocco delle Prove).
- Suoni (generati, mai ascoltati): fuoco che scoppietta vicino a falò e bracieri accesi, campanelle al santuario.
  Icone degli effetti `ben_riposato` e `favore_santuario`; paragrafo «I LUOGHI» nell'aiuto (H).
- Prove: `node tools/prove/luoghi.mjs [porta]` (54 verifiche, orologio ×6, bot invisibili ai mostri: terreno spianato, punti raggiungibili,
  riposo, rinascita al fuoco, offerta, rientro col favore, rito intero con spegnimento, attesa e ritorno alla pietra).
- **Da sapere**: aggiungere un luogo sposta i branchi del mondo aperto (`initSpawns` consuma lo stesso generatore:
  i punti scartati cambiano la sequenza) e gli oggetti di scena attorno. I cespi (`Tenebra.mesh_cespo`) da vicino
  sembrano una rete: bene per fiori e chiome luminose, male come edera sulle rovine (nel tempio c'è muschio piatto).
- **Non verificati**: il custode del rito combattuto davvero (taratura a stima: mai misurato coi bot), il rito in
  gruppo, i suoni all'ascolto, prestazioni su un PC vero (ogni fuoco ha una luce e tre sistemi di particelle),
  la rinascita al fuoco e l'icona dei favori viste a schermo, la nebbia nelle mappe con la pioggia.

## Blocco 9 (fatto): zona nuova — Vestigia del Trono Vuoto (il regno caduto, livelli 48-56)
La prima delle zone nuove chieste dall'autore («un tempio caduto» nel genere dei regni in rovina dei giochi d'azione
cupi: genere, non copia). Quarta mappa lontana (`vestigia` in `shared/mappe.js`, centro 9000/0, raggio 165, minimo 46,
6000 tael dalla guida; `/tp vestigia`): la capitale di un regno che ha rotto i suoi giuramenti.
- **La città** (`MAPPE.vestigia.citta`, coordinate locali): Porta dei Giuramenti (due piloni, uno mozzo, architrave
  caduto, drappi cremisi), **Via Regia** fra otto re di pietra (interi, senza testa, spezzati alla vita, col volto
  spaccato e i ceri ai piedi), la **terrazza del tempio** (rialzo piatto di 7 m: `terreno.forma: 'rovine'` con
  `tempio` in `grezza`), anello di 16 colonne con gli architravi rimasti, il **trono vuoto** (schienale a guglia, la
  corona posata sul seggio sotto un fascio di luce, due bracieri dalla fiamma fredda, l'anello di pietra spezzato
  alle spalle), 16 case sventrate, la torre mozza, l'acquedotto oltre il confine come sagoma nella foschia.
  Client: `godot/script/vestigia.gd` (`Vestigia.crea(terra)`, chiamata da `TerraLontana` se la mappa ha `citta`):
  nodo «Citta» fuso per materiale, «CittaViva» per fuochi, luci, nebbia; ~64 oggetti di `Scenografia` sparsi.
- **Ostacoli nelle mappe** (novità: prima le mappe lontane non ne avevano): `urtiMappe()` in `shared/mappe.js` li
  ricava da `citta`, `buildColliders` li aggiunge (li usa il client; il server non applica urti a nessuno),
  `occupatoMappa` tiene i branchi fuori dai muri (`initMappe`), `tools/godot/esporta.mjs` tiene libere dalle piante
  terrazza, via e case. Una mappa nuova con una città = una voce `citta` con gli stessi campi.
- **Terreno**: `TerraLontana.STRATI.vestigia` usa i riquadri di sempre ingrigiti: `terreno.gdshader` ha `grigio` e
  `tinta` (dal `tema` della mappa). Lastricato rotto su via, terrazza e attorno alle case; cenere a cumuli.
- **Cielo**: zona `vestigia` (sereno raro, nuvoloso, nebbia, temporale e **pioggia di cenere**: tempo nuovo `cenere`,
  particelle grigie lente in `cielo.gd`); di notte luna pallida enorme, guglie nere all'orizzonte, banchi di nebbia
  viola (`Tenebra.TAVOLOZZE.vestigia`, `BANCHI_MAPPE` 1,3). **Da sapere**: la prima stesura della notte era nera
  (soglia 0,3 e ambiente basso: pietra grigia e terreno ingrigito non riflettono niente): ora `soglia` 0,2, `amb_e`
  0,95, luna 1,15. `Corvi.crea_in(genitore, cupi, posatoi)`: stormi e corvi appollaiati anche fuori dal mondo dei regni.
- **La corte caduta** (8 mostri, `MOBS_MAPPE`): Segugio di Cenere (48), **Servo Senza Nome** (49, lo zombie CC0 di
  Grab3D importato come `creatura_servo.glb`, 6,5 mila triangoli, ingrigito: i vestiti moderni spariscono),
  Pellegrino di Cenere (50), Armigero del Trono Vuoto (51), Sicario Velato (52, tira), Officiante Cieco (53, lancia),
  élite **Cavaliere dell'Ultimo Giuramento** (54) e **Guardiano delle Porte** (55, il golem in pietra nera e viola).
  Pellegrini, armigeri, sicari, officianti e cavaliere portano i **completi scuri** `<classe>_t` e i copricapi
  `<classe>_te` (voce `"scuro": classe` in `Mostri.UMANI`, luce nel colore `luce`): prima servivano solo ai giocatori
  con «Sempre notte». In `Mostri.crea` le ricette `UMANI` hanno ora la precedenza sul `model` dei dati.
  Due obelischi dei Giuramenti Infranti e l'Obelisco del Trono Vuoto, trofeo `polvere_trono`, incarichi `g_servi` e
  `g_corte`. **Da sapere**: un mostro normale deve restare **sotto i 1000 di vita** (da 1000 il gioco lo tratta da
  élite: Postura e bottino da élite; la prima stesura, a 1010-1100, dava 1140 pezzi all'ora).
- Misura (`npm run farming -- --minuti 3 --velocita 3 --zone distesa,vestigia`, una prova): esperienza all'ora in
  livelli, Distesa (43) 384%, Vestigia (51) 347% Fulmine e 294% Arco; nessuna morte, 80-160 pezzi all'ora.
  Statistiche messe in scala coi vicini: **non tarate oltre questo**.
- Bestiario: `--gruppo=vestigia`. Corretto di passaggio: l'arco non ha più la scia dei colpi (un velo bianco).
- Prove: `famiglie.mjs` 52 verifiche (12 per le Vestigia: dati, nascite fuori dai muri, terrazza piana, viaggio).
- Visti in gioco: arrivo, porta, via, terrazza e trono, dall'alto, una casa, la torre; giorno, tramonto, pioggia di
  cenere, notte. **Non verificati**: i corvi appollaiati da vicino, l'interno delle case, il confine, la mappa grande
  e la finestra della guida con la quarta mappa, le prestazioni su un PC vero (~820 disegni, 465 mila triangoli
  dalla via), un boss del mondo per la zona (non c'è), missioni della storia (la catena finisce al 40).

## Blocco 10 (fatto): zona nuova — Lago del Cielo Capovolto (il santuario, livelli 56-64)
La seconda zona nuova («un santuario»), pensata come il contrario delle Vestigia: fiabesca e a colori accesi di giorno,
la notte più limpida del gioco. Quinta mappa lontana (`lago`, centro 10000/0, raggio 165, minimo 54, 8000 tael;
`/tp lago`): un lago basso come uno specchio in cima ai monti, dove **si cammina nell'acqua**.
- **Terreno** (`terreno.forma: 'lago'` in `grezza`, `shared/mappe.js`): fondo quasi piano 30 cm sotto il pelo
  (`acqua`, `fondo`), isole dove il rumore sale, `spiazzi` asciutti [x, z, raggio, metri sopra l'acqua] (arrivo, isola del
  santuario, obelischi, due isolotti) e `passerelle` [x1, z1, x2, z2] di pietra 12 cm sopra l'acqua. Due terzi della
  mappa sono acqua bassa: nessuna regola di movimento nuova (il server non sa niente dell'acqua).
  **Da sapere**: `tools/godot/esporta.mjs` ora manda al client anche `terreno` delle mappe (prima lo toglieva).
- **Lo specchio** (`shader/specchio.gdshader`, un piano solo alla quota dell'acqua; `godot/script/lago.gd`,
  `LagoSacro`): riflette il cielo di adesso (`Tenebra.cielo_alto` / `cielo_basso` / `cielo_stelle`, statiche nuove,
  passate ogni 0,15 s), di notte ha le stelle nel riflesso, guardando in giù lascia vedere il fondo, a riva sfuma con un
  filo di schiuma (dalle quote del terreno: vedi «Blocco 16»). **Da sapere**: un `FogVolume` grande quanto il lago, visto di
  taglio, sbiancava tutto: tolto (bastano i banchi bassi di `Tenebra`).
- **Il santuario**: isola centrale col cordolo di pietre e i gradini, due leoni di pietra, il **grande albero** in
  fiore (chioma di cespi che di notte fa luce, corda dei voti con le strisce di carta, petali che cadono), altare dei
  voti coi ceri, la sala (`Edifici.pagoda`) e la campana (`Edifici.campana`); **portali rossi** lungo la passerella
  dell'arrivo e ai capi delle altre, lanterne di pietra; ninfee, loti e **lanterne di carta che galleggiano**
  (MultiMesh; i loti e le lanterne si accendono di notte); sette **cascate** sulle rupi del bordo
  (`shader/cascata.gdshader` + nuvola d'acqua); tre **mani di pietra** enormi che escono dal lago (una regge una
  lanterna, su una cresce un pino): «quello che dorme sotto l'acqua». Ostacoli: `MAPPE.lago.urti` (elenco esplicito,
  accanto a `citta`: `urtiMappe` legge tutti e due).
- **Cielo**: zona `lago` (sereno, pioggia di petali, poco altro); notte con galassia e aurora (`TAVOLOZZE.lago`).
- **I custodi** (8 mostri, tutti con figure già esistenti in vesti nuove): Volpe dei Lumi (56), Novizio Sommerso
  (57), Guardia dei Portali (58), Serpe del Lago (59), Lanterna dei Voti Dimenticati (60, lancia; id
  `campana_errante`), Sacerdote del Loto Chiuso (61, lancia), élite **Leone di Giada** (62) e **Serpente del Sonno
  Leggero** (64, la serpe col cappuccio in bianco e azzurro). Obelischi delle Ninfee e dello Specchio, trofeo
  `squama_specchio`, incarichi `g_custodi` e `g_squame`.
- **Pezzi dei livelli 50, 55 e 60** (`LIV_INTERMEDI` in `shared/data.js`: 24 pezzi nuovi, id `spada_50`,
  `corazza_60`…; stesso passo dei gradini di prima, aspetto del grado 4): prima l'equipaggiamento si fermava al 45 e
  nelle zone nuove non c'era niente di utile da trovare. Il bottino li prende da sé (livello della zona).
- Misura (`npm run farming -- --minuti 3 --velocita 3 --zone vestigia,lago`, una prova, coi pezzi nuovi): Vestigia
  368% di un livello all'ora, Lago 355% (Fulmine) e 265% (Arco); 60-120 pezzi utili all'ora; nessuna morte.
  **Da sapere**: coi mostri normali fermi sotto i 1000 di vita (soglia delle élite) oltre il 55 cadono in fretta:
  al Lago ho alzato la difesa (60-94) al posto della vita. Se si aggiungono zone più alte conviene far dipendere la
  soglia delle élite dal livello (oggi `hp >= 1000` è scritto in più punti: server, bottino, client).
  Mancano ancora le missioni della storia oltre il 40 (i boss del mondo delle due zone: vedi «Blocco 12»).
- Bestiario: `--gruppo=lago`. Prove: `famiglie.mjs` 60 verifiche (8 per il lago: acqua bassa mai oltre il ginocchio,
  spiazzi e passerelle asciutti, nascite fuori dagli ostacoli).
- **Non verificati**: i mostri che camminano nell'acqua visti da vicino (affondano fino alla caviglia, come chi
  gioca), i destrieri nell'acqua, la pioggia sullo specchio, le prestazioni su un PC vero (il piano d'acqua è
  trasparente su tutto lo schermo), la chioma del grande albero da vicino (i cespi da vicino sembrano una rete).

## Pendii e terreno ridipinto da capo (Blocco 18)
- **Pendii del terreno** (`terreno.gdshader`): sui fianchi ripidi (oltre ~40°) affiora la roccia proiettata di lato: le texture
  stese dall'alto vi si stiravano a strisce (si vedeva sulle rive). Da lontano le texture si sfumano: di notte i pendii in
  fondo erano una grana di puntini.
- **Terreno ridipinto da capo** (`tools/godot/texture_terreno.py`, tutti e quattro gli atlanti a 1024 px per riquadro): il prato era
  una stuoia di trattini coi fiori a coriandoli. Ora `prato()` dipinge ciuffi veri a tre strati che seguono una corrente lenta,
  con fiori a petali e foglioline; `sottobosco()` ci posa le foglie cadute; `roccia()` blocchi sfaccettati che sporgono, a strati, col
  muschio dove si ferma l'acqua; `terra()` impasto, crepe, sassolini mezzi sepolti e fili pestati; `neve()`, `sabbia()`, `selciato()`.
  Giorno e notte hanno **le stesse forme** (stessi semi): all'alba e al tramonto un'immagine sfuma nell'altra senza nuotare.
  `pari(c, media)` tiene il colore medio di prima: le luci tarate restano valide, chi ridipinge un riquadro la usi.
  `python3 tools/godot/texture_terreno.py [--solo terreno,terreno_notte] [--anteprima cartella]` (4 processi, 3 min: in fila con
  `posto 3` se fa tutti e quattro gli atlanti), poi `tools/banco/importa.sh`. **Non rigenerare mentre un gioco si sta avviando**: legge il file a metà.
  Contro la ripetizione ogni 5 m: i materiali senza un verso (`Mondo.senza_verso` → `giranti` in `terreno.gdshader`) si leggono
  girati a chiazze; sabbia, neve, roccia e selciato no. La **roccia lontana** (oltre ~40 m) si legge molto più larga, due volte, con
  canaloni che scendono (`roccia()` nello shader): sui monti in fondo lo stesso riquadro ogni 5 m faceva una griglia. Il selciato
  ha fughe strette e mai nere: larghe e scure facevano una rete che riempiva la piazza e si mangiava le figure.

## Terreni delle mappe lontane ridipinti (Blocco 24)
- **Gli otto riquadri «m» da capo** in `tools/godot/terreno_mappe.py` (lo chiama `texture_terreno.py`). Pittura a rilievo: ogni cuscino di muschio, foglia, sasso o
  placca ha una quota su una tela da 2048, e da lì vengono luce, ombra e l'altezza nell'alfa. Le forme si calcolano una volta e si tingono con due tavolozze:
  giorno e notte combaciano al pixel.
- **Di notte** pietre, sabbia e argilla sono quasi grigie e chiare (medie 0,26-0,40): il blu e il viola li mettono la luna e la passata finale. Colore pieno solo a
  muschio, spore e braci. Si accende solo ciò che sta in `accesi`; `finisci` smorza il resto. (Prima mezza Distesa, di notte, usciva quasi nera.)
- **Contro la ripetizione**: niente oggetti unici, macchie larghe livellate (`livella`), strati dell'arenaria di spessori diversi. Nella roccia muschiosa il muschio
  segue spacchi e bordi: a macchie grandi, sulle guglie faceva una mimetica.
- **Shader** (`terreno.gdshader`): i materiali senza verso si leggono girati di 37 gradi (a 126 la luce dipinta si capovolgeva e i sassi sembravano buchi: vale anche per i
  Regni). L'arenaria è «a corsi» (`Mondo.senza_verso`, bit 8 + strato): la lettura larga non la gira, e da vicino tinge i banchi. L'emissione cala con `grigio`
  (Vestigia): le crepe accese erano fili bianchi.
- **Rupi** (`rupe.gdshader`): la lettura fitta da vicino si divide per sé stessa sfocata e salta il muschio. Il `passo` delle guglie resta 11: a 7,5 è un muro di sassi.
- **Rifarli**: `bash -c 'source tools/banco/comune.sh; posto 2; exec python3 tools/godot/texture_terreno.py --solo terreno_mappe,terreno_mappe_notte [--riquadri 3,5]
  [--anteprima cartella]'` (3 minuti, 1,6 GB), poi `tools/banco/importa.sh`. I due PNG pesano 15,0 e 14,6 MB: il limite che ci si dà è 16.
- **Restano**: da venti metri le guglie della Selva sono un po' a chiazze di pietra e di verde; a uno o due metri da una guglia la texture è molle (1024 punti stesi su
  undici metri); in piena ombra di luna fango e foglie della Selva sono quasi neri. In `terreno_notte.png` t3, t5 e t7 sono più blu e viola dei riquadri nuovi.

## Le chiome da vicino (Blocco 19)
- **Foglie vere** (`shader/chioma.gdshader`): da vicino i ritagli rotondi della chioma sembravano dischi di plastica. Ora ogni riquadro porta
  una foglia della sua specie (fiore di ciliegio a cinque petali, acero a punte col picciolo, aghi di pino, foglia a mandorla con le
  nervature), a strati, ognuna con la sua luce; da lontano (quando un riquadro scende sotto pochi punti dello schermo: `lontano`) tornano
  le macchie di prima, che tremano meno.
- Le foglie a meno di 4,6 m dalla visuale si diradano (`mi_copre_da(…, 4.6)` in `traspare.gdshaderinc`), e con loro si apre il foro davanti a chi
  gioca (vedi `prove.md`).
- Banco: `tools/banco/scena.sh prova_piante nome [--specie=ciliegio,acero] [--ora=giorno|notte|tutte] [--dist=2.5,7,22] [--foro=1]`.

## Le statue (Blocco 23)
- **Scolpite a formula** (`tools/effetti/statue.py`, gli stessi strumenti delle forme di luce): ogni statua è una somma di volumi morbidi con pieghe,
  crepe, scheggiature e pezzi mancanti già dentro; ne escono la mesh, le normali e nei **colori dei vertici** le pieghe (R), il secondo materiale (G = 0: oro,
  gemma, strisce, buio di un cappuccio), gli spigoli consumati (B) e la rupe di sotto (A = 0). Ventuno forme in `godot/modelli/statue.glb` (15 MB):
  i re della Via Regia (`re_corpo`, `re_moncone`, `re_busto`, `re_testa`, `re_testa_rotta`, `re_spada`), la piangente col cappuccio (`dolente`,
  `dolente_rotta`, `dolente_testa`), il Giurato (`giurato`, `giurato_elmo`, `giurato_spada`), i leoni del Lago (`leone_sfera`, `leone_cucciolo`), la mano
  che esce dal Lago (`mano`), i tre centri di piazza (`fonte_drago`, `braciere_fenice`, `tigre`), i guerrieri delle Prove (`guerriero`, `guardiano`).
- **Nel gioco**: `Statue.crea("tigre", {"colore": …, "altro": …, "muschio": 0.4}, genitore, dove, giro, misura, vista)` (`godot/script/statue.gd`); le voci della
  ricetta sono i valori di `shader/scolpita.gdshader`: `colore`, `rupe`, `altro` con `altro_metallo` e `altro_luce` (di notte si accende), `muschio`,
  `colature` (le righe scure della pioggia), `crepe`, `metallo` e `verderame` (bronzo), `lucida` (giada). La stessa ricetta = lo stesso materiale.
  `fiamma` (dove arde un fuoco addosso alla statua e fin dove arriva) e `fiamma_colore`: la pietra si scalda da quella parte senza costare una luce.
- **Dentro le Prove la pietra va quasi neutra** (`Cripta.PIETRE`: terracotta, bronzo, muschiosa). La passata finale lì accende ogni colore caldo: una terracotta
  color terracotta, sotto le torce, era brace. Si giudica con le ore del banco `cripta`, `custode`, `forgia`, che montano l'aria e la passata di quella Prova.
- **Le statue non si fondono**: `Edifici.fondi` salta le mesh con uno script, e `Statue` ne ha uno apposta. Fuse perderebbero i livelli di dettaglio che
  Godot fa all'importazione (una tigre ha 60 mila triangoli da vicino, poche centinaia in fondo alla strada). `vista` = oltre quanti metri non si disegna.
- **I volti si scolpiscono a parte**, più fini del corpo, e si incollano: la testa della tigre a 1,5 cm su un corpo a 2,7, quelle dei guerrieri a mezzo centimetro
  su un corpo a 1,4 (`senza`, `insieme`, `_due_finezze`). Con un passo solo gli occhi sparivano, i baffi diventavano un becco e le punte delle corna si staccavano:
  un particolare vuole almeno tre passi di griglia nel punto più sottile.
- **Le mani del Lago** stanno in acqua aperta, tre, dove si vedono arrivando; hanno l'ostacolo loro (`MAPPE.lago.urti`, raggio 1,9).
- **Rifarne una**: `python3 tools/effetti/statue.py --solo tigre --foto CARTELLA` (l'anteprima, 10-30 s), poi `--solo tigre --dentro` (la mette nel file senza rifare
  le altre) e `tools/banco/importa.sh`. Tutte insieme: 3 minuti. Se avvisa «la forma tocca il bordo», allargare la griglia nell'ultima riga della funzione.
- **Banco**: `RIS=520x640 tools/banco/scena.sh prova_statue nome --cosa=tigre,drago --giri=25,180 --ora=tutte [--dist=0.4 --alza=1]` (20 s): monta le statue con
  le stesse funzioni del gioco. Le tinte si giudicano poi nel gioco vero: di giorno la pietra chiara brucia presto (sotto 0,45 di chiaro).
- **Che cosa ha funzionato**: volumi pieni e non gusci sottili (il consumo li bucava); una sola idea forte per statua (la spada, la perla, il cucciolo sotto la
  zampa); la rottura a piano storto e a schegge, mai una conca tonda; roccia di un'altra tinta sotto la figura, sennò la sagoma si impasta.

## L'Arena del Loto Cremisi, rifatta
Prima: un disco di pietra vuoto, un parapetto di scatole, gradinate lisce, bracieri senza fiamma, e di notte un magenta pieno. Ora si combatte **nel cuore di un
loto di pietra grande come una collina**: ventiquattro petali alti 11-19 metri attorno alle gradinate, a mazzi di tre (due davanti, uno largo dietro) fra le porte e le
pagode d'angolo. Nei varchi si vedono luna, rupi e monti; tre petali sono spezzati e la punta giace lì fuori. La geometria di gioco è quella di prima.
- **Le forme** (`tools/effetti/arena.py` → `godot/modelli/arena.glb`, 33 MB): venti, scolpite a formula come rocce e statue, a grandezza vera: `petalo`, `petalo_largo`,
  `petalo_rotto`, `petalo_punta`, `braciere` e `piedistallo`, `parapetto` (e `_rotto`), `merlo`, `spalto_a`/`_b`/`_rotto`, `testata`, `podio`, `pilastro`, `architrave`, `tetto` (mezzo: l'altra
  metà è la stessa girata, e la coda oltre il mezzo si assottiglia per infilarsi sotto l'altra senza riga), `lanterna` (il lume dentro è un cilindro con `Edifici.lume`), `tamburo`, `gong`.
  Rifarne una: `python3 tools/effetti/arena.py --solo gong --foto CARTELLA`, poi `--solo gong --dentro` e `tools/banco/importa.sh`. `Svelta` calcola la formula solo vicino
  alla superficie (un petalo sono tre milioni di punti: ci mette un sesto del tempo). Va nella fila del banco. Le rotture grandi non si fanno coi `lastroni` delle rocce (a blocchi sfalsati
  sembravano cubetti): onde a punta storte dal rumore, `Petalo.taglio`.
- **Dove stanno i petali**: `PETALI` e `PUNTE` in `tools/godot/esporta.mjs`, che li scrive in `mappe.arena.petali` (`[forma, x, y, z, angolo, misura, piega]`) e tiene lontane le
  piante. Cambiarli = `npm run godot:dati` e ridipingere la carta (`mappe_dipinte.py --solo arena`: il loto si vede anche lì, dall'alto).
- **Chi monta tutto**: `godot/script/arena_loto.gd` (`ArenaLoto.costruisci`, chiamata da `terra_lontana.gd`). Ogni pezzo grande è una mesh con lo script, così `Edifici.fondi` la salta e
  tiene i livelli di dettaglio; `dettaglio` (= `lod_bias`) è 0,42 per la pietra lavorata e 0,65 per i petali: le forme sono fini, a 1 non si vedeva la differenza e costavano il
  doppio. I merli e i petali caduti sono `MultiMesh` a spicchi (il livello di dettaglio si sceglie per tutto il gruppo).
- **La pietra** è una texture sola che non è un colore (`texture/pietra_loto.png`, `tools/godot/texture_arena.py`): tono, pendenza, crepe. `pietra_loto.gdshaderinc` la stende dai tre lati;
  la usano `petalo`, `arena_pietra`, `tamburo` e il pavimento (`arena`). Le ricette (colori, muschio, polvere) le dà `ArenaLoto.materia`.
- **Il pavimento** (`shader/arena.gdshader`, tutto disegnato in formula coi metri dal centro): loto intarsiato di tredici metri e mezzo a tre giri di petali, viali alle quattro porte, giro
  di petali sbiaditi lungo il bordo, lastre a corsi concentrici, graffi e tagli di spada, sabbia sotto il parapetto. Due petali vicini dello stesso giro si tagliano al bordo dello spicchio e
  lì corre il filetto d'oro: senza, la giunta era una riga dura. La sfumatura del filetto si conta di traverso alla riga (`di_taglio`): con una misura sola per tutte le direzioni, dalla
  telecamera bassa i filetti che corrono verso chi guarda si sfocavano. Di notte tengono un filo di luce; niente cerchi luminosi.
- **L'oro** (`oro_vivo` in `pietra_loto.gdshaderinc`): col cielo dipinto su una cupola e `reflected_light` spento il metallo non ha niente da riflettere e veniva marrone. Riflette un cielo
  finto in formula (chiaro in alto, fascia all'orizzonte, lampo del sole; viola e brace di notte).
- **I petali di notte**: sette vene con un filo di luce cremisi, più viva in basso, che respira piano (`linfa`). Le vene vengono dalle UV, quindi restano nitide anche da lontano, dove il petalo ha
  poche centinaia di triangoli; `sagoma(t)` nello shader è la stessa curva `SAGOMA` di `arena.py`: se cambia una, cambia l'altra (e `_petalo` in `mappe_dipinte.py`).
- **Bracieri**: dodici luci vere in tutto (`Fuoco.crea`, senza la chiazza piatta a terra). A ogni porta, tamburo grande a sinistra e gong a destra: chi arriva ne vede il lato dove il braciere non
  batte, e di notte li rischiara la lanterna di pietra lì accanto, in formula (`lume` in `tamburo.gdshader`). Fili di lanterne fra le punte dei petali.
- **La visuale**: architrave e tetto delle porte stanno all'altezza della telecamera di chi è nella nicchia, e a due metri dagli occhi il solito foro non basta. `mi_copre_grande`
  (`traspare.gdshaderinc`) fa svanire per intero quello che sta fra la telecamera e chi gioca ed è più vicino di tanti metri (`grande`: 8 le porte, 9 i petali). Si prova solo nel gioco vero.
- **Il giorno**: cielo azzurro, sole caldo, aria pulita dove si combatte. Il cielo e le tinte dei ciliegi li dà il `tema` della mappa; luce d'ombra, nubi e saturazione `GIORNO["arena"]` in `tenebra.gd`
  (per le mappe lontane `_copia_giorno` prende prima il tema e poi quello che c'è in `GIORNO`), il velo d'aria `VELO_MAPPE`. Un'ombra troppo azzurra (0,58 0,70 1,0) faceva blu tutta la pietra
  che non guarda il sole: qui, dove le gradinate danno le spalle al sole, va quasi neutra. Petali e gradinate in ombra li accende `rimbalzo` (`pietra_loto.gdshaderinc`): la luce calda che
  il campo, chiaro e pieno di sole, rimanda a chi gli sta attorno. Di notte e con la pioggia si spegne.
- **La notte**: cremisi e oro su blu-viola. Sotto `soglia × (1 − scuro/contrasto)` la passata finale schiaccia sul nero: `ombra` (il colore di ciò che è più scuro) resta un blu e il contrasto è
  basso (1,15; `scuro` 0,90). `alto` e `basso` invece stanno bassi: l'alone largo e il blu lontano dalla luna li mette già il cielo comune (`chiaro_di_luna`), e alzarli anche qui faceva un cielo viola
  chiaro. Di notte il riflesso della brace sull'oro dei petali c'è solo dalla parte del campo: sul dorso l'orlo sembrava vernice arancione.
- **Il prato attorno** (`_pesi`, ramo dell'arena): erba secca, terra e roccia a chiazze, sabbia al piede dei petali, sassi e cespugli in più, un tappeto di petali rosa sotto ogni ciliegio. `grigio` nel tema
  toglie colore anche alle chiome: qui 0,12, il resto lo fa `tinta`.
- **L'onda** (`ArenaLoto.onda`, da `viaggi.gd` a ogni «ha abbattuto»): una luce corre dal cuore al parapetto in un secondo e mezzo, nei filetti e
  fra una lastra e l'altra come brace sotto la pietra (mai un cerchio pieno), poi sale nelle vene dei petali. Banco: `--onda=1.0`; nel gioco vero serve un abbattimento vero.
- **Misure** (1280×720, due personaggi fermi, prima → dopo): da chi gioca al centro 303 disegni e 0,92 milioni di triangoli → 382 e 1,11; dal bordo 140 e 0,75 → 194 e 1,27; dall'alto 298 e 1,01 →
  456 e 1,28; memoria video 637 → 705 MB. La vista più cara è quella dalla nicchia dove si arriva, con tutta l'arena davanti: 227 e 1,36 → 452 e 2,42, di notte 3,0 (0,8-0,9 sono le rupi del
  confine). La prima volta che ci si entra costruirla costa mezzo secondo in più, le altre niente. Per tenerla lì: le gradinate non fanno ombra, le lanterne delle nicchie non hanno luce vera.
- **Banco**: in `prova_mappa` ci sono `--chi=lama:0:0:180` (personaggi fermi), `--stat=1` (disegni, triangoli, memoria di ogni vista), `--onda=`.

## Orizzonti veri nelle mappe lontane (Blocco 24)
Prima ogni mappa lontana finiva contro un muro di monti liscio e scuro, alto mezzo schermo: chiudeva il cielo e la luna non si vedeva. Ora il confine è basso e
quello che si alza è roccia scolpita, diversa per ogni luogo; dietro, tre file di monti dipinti nel cielo si perdono nell'aria.
- **Le rocce** (`tools/effetti/rocce.py` → `godot/modelli/rupi.glb`, 20 MB, e `godot/dati/rupi.json` con altezza, larghezza e i posti dei pini): sedici forme
  scolpite a formula come le statue. *Steli* di calcare (`stelo_alto`, `stelo_doppio`, `stelo_largo`, `stelo_ago`), camini di fata (`camino_alto`,
  `camino_gemelli`), `arco`, `bastione` (un gruppo di tavolati a strati), `torre_rotta` e `mura_rotte`, `salto` (la parete di una cascata), `isola_sospesa`,
  `tronco_sacro` (il ciliegio del Lago), `masso_1..3`. Rifarne una: `python3 tools/effetti/rocce.py --solo arco --foto CARTELLA`, poi `--solo arco --dentro`,
  `npm run godot:dati`, `tools/banco/importa.sh`. **Sotto i 65535 vertici** a forma: il file ha gli indici a 16 bit.
- **Come si scolpisce una roccia che sembri roccia**: blocchi grandi spostati di molto (`lastroni`) e crepe sottili. Spostamenti piccoli e solchi larghi
  fanno un guscio di tartaruga. I tavolati squadrati sembravano castelli: piante a lobi, strati duri che sporgono, un cappello scuro, il pietrisco ai piedi.
- **I buchi nelle pareti** (puntini di cielo fra le crepe) erano triangoli girati al contrario: lo scultore ne decideva il verso uno per uno dalle normali, che nelle
  fessure si contraddicono. Ora il verso è uno per tutta la forma (`scolpisci.superficie`); raddrizzate anche le statue.
- **Dove stanno**: la corona sul confine in `CORONE` di `tools/godot/esporta.mjs` (`rupiMappa`), quelle dentro la mappa in `MAPPE[id].pietre` di `shared/mappe.js`:
  queste **fermano chi cammina** (`PIEDI`, cerchi alla base di ogni forma, diventano `urti`), tengono lontani branchi e obelischi (`occupatoMappa`) e
  piante. Spostarne una può spostare i branchi: prima e dopo si confrontano le posizioni.
- **Com'è fatto il confine**: `terreno.monti = { forma, alto }`: `poggi` (Selva e Arena), `tavolati` (dune su cui poggiano i bastioni della Distesa), `creste`
  (Vestigia), `dolci` (Lago), con le insenature delle cascate in `terreno.cascate`.
- **La Distesa**: un grande arco a cavallo della pista, un altro nel varco in fondo; camini di fata fra le dune; i tavolati attorno.
- **Il Lago**: sette isole sospese coi loro pini, da qualcuna un filo d'acqua che si scioglie prima di arrivare; quattro cascate in fondo alle insenature; il
  ciliegio sacro scolpito, col cavo e la corda dei voti; loti veri, lanterne di carta; e lo **specchio** (`note/cielo-luce.md`).
- **Le rocce non si fondono** (`Rupi` ha uno script, come `Statue`): tengono i livelli di dettaglio. Il materiale è `Rupi.materia(id, terreno)`: la roccia dipinta di
  quella mappa proiettata dai tre lati (`shader/rupe.gdshader`), con strati di colore, muschio sui ripiani, e il buco attorno a chi gioca quando si mettono davanti.
- **La roccia dei monti da vicino**: sui pendii di confine il terreno usa i blocchi larghi anche a due passi (`confine` in `terreno.gdshader`); coi blocchi da
  mezzo metro le sponde delle cascate erano un muro di ciottoli.
- **Pareti della pagoda** (`Edifici._parete_pagoda`): campate, finestre a grata che si accendono, porta, balaustre, mensole. Erano muri lisci.
- **I fiori sono fiori**: `Tenebra.mesh_fiori()` (un ciuffo di cinque gigli ragno coi petali arricciati, gli stami e le foglie, un migliaio di triangoli) con
  `Tenebra.materia_fiori()` (`shader/fiore_notte.gdshader`: stelo verde, petali del colore dell'istanza, che di notte si accendono dalla punta). Stanno attorno ai
  cespugli, fuori dalle foglie, quanti ne dice `ciuffi` in `LUCI_MAPPE`; nelle Vestigia sono **rossi** (nella tradizione segnano la via di chi se n'è andato) con
  qualcuno bianco. `mesh_cespo()` resta per edera e cuscini fioriti (Cripta): i pallini in rete sono diventati fiorellini a cinque petali.
- **Teli al vento** (`Drappo.crea`, `shader/drappo.gdshader`): stendardi di villaggi, torri e pagode, aste piantate nelle terre aperte, drappi delle Vestigia. Un solo
  quadrato suddiviso scalato alle misure del telo; `logoro` lo fa a strisce, buchi e fili, `segno` ci ricama il loto o il trono a cinque lame (l'insegna del re delle
  Vestigia). `Edifici.gonfalone` è l'asta piantata a terra col telo lungo (portali, piazze, Arena), `Edifici.stendardo` quello appeso. Prima erano cinque scatole sottili. Un segno va guardato da lontano: il primo (un trono stilizzato) si leggeva come una «H» da eliporto, il secondo (la spada nell'anello
  spezzato, oro su rosso) come la bandiera di un partito: quello è rimasto solo nella pietra.
- **La Via Regia è bordata di gigli rossi** (`Vestigia._gigli`, a chiazze, mai sulle lastre) e nelle nicchie della Porta e nelle lanterne arde una fiamma vera.
- **Piante delle Vestigia**: `cenere` in `chioma.gdshader` toglie colore alle foglie quanto `tema.grigio`: i cespugli erano verde vivo in mezzo alla cenere.
- **Pini e cespugli di notte** (`verdi` in `LUCI_MAPPE`): nel Lago e nell'Arena prendevano il rosa dei ciliegi e venivano grigi; ora hanno la loro tinta.
- **La roccia di notte** (`spenta` in `Rupi.RICETTE`): quasi grigia. Il blu lo mettono già la luna e la passata finale; una roccia blu di suo diventava elettrica.
- **Le gradinate dell'Arena non si erano mai viste**: `Edifici.fondi` allungava una copia delle coordinate (`(g.uv as PackedVector2Array).resize`), e la mesh fusa di tutta la
  pietra veniva rifiutata («Invalid array format for surface» nel registro). Un errore nel registro si cerca, anche se il gioco va avanti: qui mancava mezza mappa.
- **Banco**: `RIS=960x540 T=1500 tools/banco/scena.sh prova_mappa nome --mappa=lago --ore=22,13 --viste=nome:x:su:z:tx:tsu:tz,…` (`su` = metri sopra il suolo),
  senza server, un paio di minuti. Le carte dipinte (`mappe_dipinte.py`) mostrano rocce, archi e insenature.

## Le Vestigia scolpite (Blocco 29)
La città in rovina era fatta di scatole: ora ogni pezzo è scolpito, e racconta un regno di un re gigante che si fidava delle promesse. Le misure sono quelle di prima (gli ostacoli sono di
`shared/mappe.js`): è cambiato quello che si vede.
- **Che cosa c'è**: la *Porta dei Giuramenti* (due piloni da cui due braccia di pietra si stringevano la mano sopra la via: una è ancora tesa sul vuoto con lo straccio del giuramento al polso,
  l'altra è a terra col palmo in su); la *corona del tempio* (sedici colonne; da quelle intere partono le costole della volta crollata, che si piegano verso il centro come dita); due colonne col drago
  all'ingresso; il *trono*, un fascio di lame di pietra col segno del regno traforato, e sul seggio il mantello e la corona di chi non c'è più; l'*anello spezzato* con le rune accese; tre case
  sventrate diverse (la finestra a luna, le bifore, la torretta); la *torre mozza* con la breccia che lascia vedere la scala; l'acquedotto a due ordini.
- **La soglia dei pellegrini** (`Vestigia.arrivo`): dove si arriva non c'è più la porta laccata delle altre mappe ma un portale di colonne con lo stendardo, sei lampioni caldi, una cappella coi ceri e il
  braciere accanto alla guida. È l'unica luce calda della mappa: qualcuno la tiene accesa. I tre portali sparsi nella piana (`TerraLontana._rovine`) qui sono `Vestigia.portale(…, false)`.
- **Le forme** (`tools/effetti/rovine.py` → `godot/modelli/rovine.glb`, 41 pezzi, 18 MB): `--solo trono --foto CARTELLA` per l'anteprima, `--solo trono --dentro` per rimetterla nel file;
  tutte insieme 20-30 minuti con tre processi. `--deposito CARTELLA` tiene da parte le forme intere: cambiando solo `RESTA` (quanti triangoli restano) bastano quattro minuti.
- **`consuma`, `rottura`, `conci`**: la pietra vecchia si fa con schegge angolose a chiazze (i buchi tondi sembravano tarli); un taglio di rottura non deve cambiare lungo il proprio asse (`asse`):
  col rumore in tre dimensioni veniva carta stagnola con le briciole per aria; i conci sporgono o rientrano appena, la fuga fra l'uno e l'altro la dipinge lo shader.
- **L'acquedotto** (`citta.acquedotto` in `shared/mappe.js`: lo leggono il client, la carta e la corona di rocce) sta 5 metri oltre il confine, davanti ai monti: a 34, dov'era quando i monti erano
  bassi, le creste nuove lo coprivano. Il varco crollato è alle spalle del trono; sul suo tratto la corona di mura e torri non c'è (`tranne` in `CORONE`), tre torri stanno alte sulla cresta dietro.
- **Meno triangoli** (`rada.snellisci`): dove la pietra è piana ne bastano pochi. Da 2,9 milioni a 0,9 senza differenze a tre passi di distanza. E `FINEZZA` (`lod_bias` 0,45) passa prima
  alle versioni leggere. Di notte a 1280×720, prima (scatole) → adesso: arrivo 282 → 439 disegni e 1,3 → 1,9 milioni di triangoli, scala del tempio 196 → 331 e 1,3 → 2,3, dall'alto
  185 → 285 e 1,1 → 1,7; 293 → 332 MB di memoria video. La Selva ne fa 933 e 3,2.
- **La pietra dipinta** (`godot/texture/pietra.png`, da `tools/godot/pietra_dipinta.py`): colpi di scalpello, scaglie, vene e licheni; il grigio medio lascia il colore com'è, l'alfa è il rilievo. In
  `scolpita.gdshader`: `pelle`, `forza_pelle`, `lato_pelle` (metri per piastrella), `corsi` (altezza della fila e lunghezza del concio: ogni concio ha il suo tono, la sua pendenza e il suo pezzo di
  pelle, con la fuga scura), `tondo` per le torri (i conci si contano sul giro). Serve anche alle altre statue: per ora la portano i re della Via Regia.
- **Ricette** in `Vestigia.pietra(nome)`; un pezzo si posa con `_pezzo(forma, pietra, genitore, dove, giro, misura, vista)`; i piccoli e ripetuti (cordoli, spallette) con `_molti` (un MultiMesh ogni 24 m).
- **Il mantello**: seguendo i gradini uno per uno, coi rigonfi, sembrava un materasso. Una stoffa che scende sta tesa sugli spigoli, e le pieghe partono da dove è appoggiata e si aprono a ventaglio.
- **Le costole lunghe stanno ai lati** del tempio: di fronte, dietro il trono, una curva vista di punta è un palo.
- **Il fascio di luna sul trono** sono due quadrati polverosi girati verso chi guarda (`prova_luce.gdshader`, tipo 2) più un faro vero: il cono di prima da vicino mostrava i bordi.
- **Oro e luci colorate**: con `altro_metallo` alto il gallone d'oro rifletteva i bracieri spettrali e diventava verde. Per l'oro che deve restare oro: 0,35.

## Gli arrivi scolpiti (Blocco 30)
La prima cosa che si vede arrivando dice dove si è: prima Selva, Distesa e Lago avevano la stessa porta laccata e la stessa casa. Tutto sta in `godot/script/arrivi.gd`
(`Arrivi.crea`, chiamato da `TerraLontana._arrivo`), le forme in `godot/modelli/arrivi.glb` da `tools/effetti/arrivi.py`, i posti e gli ostacoli in `shared/mappe.js`.
- **Selva: il Cantore**, un volto di pietra alto ventidue metri che canta a occhi chiusi, con una corona di canne per organo. La strada gli passa per la bocca, fra le lanterne a zucca (cinque
  metri di passaggio). Si dorme in una canna cava grande come una casa; attorno i tre volti del coro, piccoli, col lume in bocca. Altri tre stanno soli nel bosco.
- **Distesa: le costole del cobra**. Si arriva dentro lo scheletro di un serpente lungo sessanta metri, dove le carovane tirano i teli e accendono il fuoco: le costole una ogni 2,70 m, la coda che
  affonda nella duna alle spalle, il collo che scende di lato, il cappuccio coricato, il cranio voltato a guardare chi arriva con le orbite che covano. Misure e giri di ogni osso stanno in
  `MAPPE.distesa.scheletro`: il client lo mette in piedi e il server ne fa gli ostacoli (`urtiScheletro`). Due serpenti più piccoli finiscono nella sabbia più in là. Sotto la veranda: un tappeto
  annodato (`Tenda.tappeto` + `tappeto.gdshader`), la tavola col tè, giare, sacchi e tappeti arrotolati (forme `giare`, `bagagli`, `tavola`: servono anche altrove), i cuscini (`Arrivi.cuscino`: una stoffa per colore).
- **Lago: i due loti di alabastro** alti dieci metri che si inchinano ai lati della strada, col lume nel cuore che passa attraverso i petali (`velo` in `scolpita.gdshader`: quanto la luce di `fiamma` esce
  dall'altra parte), i petali che cadono, sei boccioli attorno allo spiazzo, un baldacchino di foglie di giada. In mezzo alla passerella l'**anello di luna**: mezzo è di pietra riparata con l'oro, l'altra
  metà la dà l'acqua. Dall'arrivo lo si deve vedere: perciò i loti stanno larghi e fino all'anello, al posto dei portali, ci sono boccioli accesi (`Arrivi.bocciolo`). I portali laccati delle passerelle
  sono scolpiti (`Arrivi.portale`), con due lanterne di carta e una luce dalla parte di chi arriva (senza, di notte la lacca rossa era nera); tre stanno piegati nell'acqua bassa.
- **`dritto`, `spoglio`, `radure`, `reliquie`** in `shared/mappe.js`: per quanti metri dall'arrivo la strada va dritta (prima curvava subito e la porta non la prendeva mai; la formula è in `stradaMappa` e, uguale, in
  `TerraLontana._pesi`), quanto resta senza piante attorno allo spiazzo, altri tondi senza piante, i pezzi sparsi lontano dall'arrivo coi loro ostacoli (`urtiReliquie`). I branchi non si sono mossi (uno
  solo, le dieci volpi del Lago che stavano sotto l'anello): si controlla prima di spostare un ostacolo.
- **Lo specchio del Lago** non vede quello che è alto e sottile: legge un'altezza per punto. L'anello glielo si dice a parte (`anello` in `specchio.gdshader`: centro a pelo d'acqua e raggio), come le isole sospese.
- **`Tenda`** (`tenda.gd` + `tenda.gdshader`): un telo teso fra quattro punti, che fa la pancia e che il vento gonfia; il sole ci passa attraverso. Per quelli appesi in alto e liberi in basso resta `Drappo`.
- **Righe sottili come vene del legno** sulle ossa, sul marmo e sulla torre caduta delle Vestigia: erano le colature di `scolpita.gdshader`. La loro coordinata moltiplicava la normale per la
  posizione (spostata di quaranta metri dal seme): un grado di curvatura diventava settanta centimetri di disegno. Ora sono due piani dritti mescolati secondo la faccia (`cola`). In uno shader una
  coordinata non si gira mai con la normale interpolata. (Prima di trovarle ho incolpato il rumore e l'ombra di contatto: si prova una cosa alla volta, sulla stessa foto.)
- **Le prove** (`tools/prove/famiglie.mjs`) contano gli ostacoli dell'arrivo e delle reliquie e percorrono la strada dall'arrivo al centro: nel punto più stretto deve restare almeno un metro per lato
  (oggi 1,6 fra le costole, 2,6 nella bocca del Cantore).
- **La pozza di luce dipinta sotto i fuochi** (`Fuoco._pozza`) cala come una luce vera: prima aveva un orlo, e sul lastricato si leggeva un tondo arancio.
- **La mappa dipinta** disegna gli arrivi di faccia, come gli alberi (`arrivo_scolpito` in `mappe_dipinte.py`).
- **I corvi** (`tools/effetti/corvi.py` → `modelli/corvi.glb`) non sono più triangoli neri: posato con la barba di penne, che gira la testa a scatti; in volo con le maestre aperte e l'ala che si piega in due punti;
  il pipistrello con la sua membrana. Le ali le muove `corvo.gdshader`, che conta su 5 e 39 cm dal mezzo del corpo. Nel banco: `prova_statue --cosa=corvi`.

## Gli oggetti sparsi, scolpiti (Blocco 27)
I 312 oggetti delle terre aperte (e quelli delle Vestigia e dei luoghi che escono dalle stesse funzioni) erano scatole e cilindri; ora sono forme scolpite.
- **Le forme** (`tools/effetti/oggetti.py` → `godot/modelli/oggetti.glb` e `godot/dati/oggetti.json` coi posatoi dei corvi, gli stoppini delle candele e i punti d'appoggio): alberi morti
  (`albero_storto`, `albero_fulmine`, `albero_corda`), `ossa_bestia`, `ossa_guerriero`, `carcassa`, lapidi (`lapide_tonda`, `_tetto`, `_spezzata`, `_rozza`, `tumulo`, `ceri`),
  pietre runiche (`runica_alta`, `_forata`, `_rotta` + `runica_cima`), spade (`spada_intera`, `spada_moncone` + `spada_elsa`, `sciabola`), rovine (`colonna_alta`, `_rotta`, `_bassa`, `fusto_caduto`,
  `concio`, `arco`, l'edera a parte: `arco_edera`, `colonna_edera`), `ceppo` e `ascia`, `palo` con `lanterna` o `gabbia` appesa, `sassi`, `lancia`, `scudo`, `elmo`, lo spaventapasseri
  in due pezzi (`spaventa_legno`, `spaventa_panni`), `carro`, `ruota`, `cassa`, `botte`, `edicola`. I glifi sono inventati e illeggibili: nessun segno religioso vero.
- **Rifarne una**: `python3 tools/effetti/oggetti.py --solo ceppo --foto CARTELLA` (anteprima), poi `--solo ceppo --dentro` e `tools/banco/importa.sh`. L'edera nasce sulla pietra già fatta:
  dopo l'arco o la colonna si rifà anche lei (parte sempre dalla pietra come sta nel file, `_finita`: con un'ultima cifra diversa cresceva un'altra edera). Tutto da zero, venti minuti: esce lo stesso file. Una forma nuova: la funzione, la voce in `FORME`, la voce in `Scolpiti.DI_CHE` (che materia è) e, se serve, la ricetta in `Scolpiti.MATERIE`.
- **Lo scultore a blocchi** (`tools/effetti/rada.py`): lavora solo vicino alla superficie, così il passo può essere di 6-12 mm; poi snellisce la mesh a 2-15 mila triangoli tenendo gli
  spigoli e i colori. Una fessura più stretta di due passi buca la forma: si fa a V. Se avvisa «facce perse», allargare il margine di `presso`/`largo`. Una punta più sottile di tre passi
  viene seghettata (le costole delle ossa, la prima volta): si ingrossa la punta o si stringe il passo.
- **Segni incisi che si leggono**: snellendo, il vertice sull'orlo di un solco resta con la normale inclinata e, attaccato a un triangolo lungo, spande l'ombra a stella su tutta la faccia:
  le lapidi sembravano di cera sciolta. Alzare i triangoli o pesare di più le normali non bastava; `raddrizza` (in `rada.py`) dà a ogni vertice la normale delle facce più grandi che lo
  toccano, e con gli stessi triangoli i nomi tornano leggibili. Un segno consumato dal tempo si fa meno **profondo** (`_incidi` prende una profondità per punto), mai più stretto:
  stringendolo si spezza in fossette. Chi cresce sulla pietra (l'edera) vuole invece normali dolci: `_edera` le media a caselle di 12 cm, sennò si ferma al primo spigolo.
- **I livelli di dettaglio** li fa Godot, ma rinuncia del tutto per una dozzina di triangoli nulli (l'arco si disegnava intero a duecento metri: `salda` in `oggetti.py` li toglie) e sulle foglie
  staccate (l'edera). Sui rami stima errori grandi e tiene la forma intera fino a sessanta metri: `Scolpiti.PRIMA` dimezza la soglia agli oggetti di legno e alle rovine, mai a quelli coi segni
  incisi. Per vedere i livelli di una forma: `ImporterMesh.generate_lods(60, 25, [])` sugli array della mesh importata.
- **I colori dei vertici**: R le pieghe, B gli spigoli, G = 0 il secondo materiale, A = 0 il terzo. Nel legno (`shader/tarlato.gdshader`) la venatura corre nelle UV (metri attorno, metri
  lungo) e segue ogni ramo; nella pietra e nel ferro (`shader/scolpita.gdshader`) `ferro` dice chi è di metallo: 1 il materiale principale (spade, gabbia), 2 il secondo (lame ed elmi fra le
  ossa, ascia, lancia, scudo). Nelle pietre runiche l'alfa è l'alone attorno al solco acceso. Le ricette stanno in `Scolpiti.MATERIE`.
- **Le estrazioni a caso non si toccano** (`_salta` consuma quelle che non servono più, `_a_parte` dà un caso nuovo senza rubarne): nelle Vestigia un generatore solo serve tutti gli
  oggetti in fila, una in meno sposterebbe quelli dopo. Posti e raggi degli ostacoli sono quelli di prima.
- **Sul pendio** (`Scenografia.posa`): ogni forma porta in `oggetti.json` i punti dove tocca terra (`piede`, presi dalla mesh finita), e l'oggetto affonda finché quei punti toccano: prima
  se ne vedeva il sotto, e le radici restavano sospese anche di un metro. Il meta `posa` dice quanto si piega col terreno (1 = giace, come ossa, carcasse, tumuli e fusti caduti: un piano
  passa in mezzo ai suoi punti), quanta parte dei punti deve toccare e al più quanto affonda; i pezzi in `a_terra` si posano ognuno per conto suo. Un pezzo che giace lontano dal resto dev'essere
  una forma a sé (la `runica_cima`): attaccato, in discesa resta per aria. Dove il terreno è bianco la stessa materia prende la neve (`Scolpiti.innevata`): oggi nessuno dei 312 ci capita, ma
  funziona (`--neve=1` al banco).
- **Il legno da vicino e da lontano**: la fibra più fitta dei punti dello schermo si spegne da sola (`nitida` in `tarlato`): prima sulle assi faceva una trama a trattini che in movimento
  brulicava. `piede` dice fin dove sale il muschio: 1,7 m sugli alberi, poco sopra terra su botti, casse e ruote.
- **Quel che si muove**: la lanterna e la gabbia dondolano dal loro gancio con la luce attaccata (`dondola`), gli stracci sono `Drappo` con `segno` -1
  (niente gallone d'oro), agganciati dentro l'orlo e sempre appesi dritti anche se l'asta è storta. Le candele hanno la fiamma (`Statue.lingua`) e un alone
  tondo (`Statue.alone`): lo shader del fuoco non legge la larghezza dalla scala del nodo, va data al quadrato, sennò ogni candela era un fuso orizzontale.
- **Mai moltiplicare una posizione per la normale** (`scolpita.gdshader`): la coordinata delle colature era `posizione · tangente`, e la normale cambia un poco da un vertice all'altro: ogni pietra
  liscia si copriva di curve di livello a puntini, fitte nel mondo (il seme, fino a 40 metri, stava nel prodotto) e larghe sulle statue grandi. Ora sono due piani mescolati secondo la faccia.
  All'origine il seme è zero e al banco non si vedeva: `prova_statue` monta tutto lontano dall'origine.
- **Le crepe della pietra** nascono e sfumano con un rumore continuo e il loro rilievo si spegne quando sono più sottili di cinque punti dello schermo: accese cella per cella avevano un labbro solo, e il
  gradino in mezzo disegnava un tratteggio a scacchi (`rilievo` legge la pendenza a blocchi di due punti: un gradino netto nell'altezza si vede sempre così). Dove c'è la `grana` il rilievo non ce
  l'hanno proprio, sono fessure scure: di notte, sulle facce in ombra, il labbro inclinato verso una candela si accendeva e faceva una cucitura di perline chiare.
- **Ossa di notte**: `luna` in `scolpita` dà loro un filo di chiarore; pallide come sono, senza, sparivano nel buio.
- **La pietra guardata da un passo** (`scolpita`): `grana` mette granelli e forellini e si spegne da sé quando sono più piccoli di un punto dello schermo, `licheni` le croste pallide e ocra;
  senza, le lapidi in ombra parevano di creta. Di base sono a zero, e le statue sono rimaste com'erano: per provarle lì basta accenderle nella ricetta. `scrosta` = 1 dove il primo colore
  è vernice (lo scudo): il vertice dice solo **quanto** è consumata, le scaglie le taglia lo shader con un rumore allungato lungo la fibra. Col rumore tondo nei vertici lo scudo era pezzato come una mucca.
- **Un rilievo fitto vuole la pendenza vera**: `rilievo` legge l'altezza sullo schermo a blocchi di due punti, e un dettaglio largo tre o quattro punti diventa una trama di trattini (si vedeva sulle
  facce in ombra delle lapidi, a due metri). Con la `grana` accesa la normale si piega con la derivata esatta del rumore (`rum3p`, `fbm3p` in `scolpita`): costa uguale e resta pulita.
- **La ruggine**: il rumore va girato (dritto sugli assi, sulle lame, veniva a quadretti) ma storto appena: storcendolo molto si ripiega su se stesso e fa le volute della carta marmorizzata.
- **La luce di una fiamma senza luce vera** (`fiamma` in `scolpita`) non deve arrivare alle facce girate dall'altra parte: il lume nella nicchia macchiava di rosso il retro della lapide. E nemmeno il
  suo alone, che è tirato verso chi guarda e bucava il pilastro: `Statue.alone(…, davanti)` dice da che parte è aperta la nicchia; oltre i settanta gradi da lì
  è spento (guardandola quasi di taglio sbordava rosso sul fianco).
- **Banco**: `RIS=720x600 tools/banco/scena.sh prova_statue nome --cosa=oggetto:ceppo,scena:tombe:3 --giri=25,200 --ora=tutte --passo=1` (`oggetto:` una forma, `scena:TIPO:SEME` l'oggetto montato
  come nel mondo, `--passo=1` una sagoma di un metro e ottanta accanto, `--sopra=0.42` dall'alto come guarda chi gioca, `--neve=1` innevati).
- **Quanto pesano**: 44 forme, 424 mila triangoli, 9,3 MB. Nelle dodici inquadrature di `stat` (selvaggio, bosco cupo, Altopiano, strada; giorno e notte) i disegni sono quelli di prima (+1,5 % in media,
  da -7 a +8) e i triangoli il 15 % in più: niente sulla strada, un terzo in più dove gli alberi morti sono fitti, 2,0 milioni al massimo (prima 1,8). Un disegno per forma e per livello di dettaglio, non per
  oggetto: Forward+ mette insieme da sé quelli uguali. In più conta solo la forma che si vede da vicino: prima di aggiungerne una da 15 mila triangoli, chiedersi quante ce ne stanno in un'inquadratura.

## I luoghi dei tre regni scolpiti (Blocco 36)
- **Il Campo dei Senza Nome** (`Luoghi._cimitero`, forme in `tools/effetti/oggetti.py`): le pietre sono **lisce**. Nessuno ha cancellato un nome, non ce l'hanno mai scritto. Al posto del nome c'è una
  striscia di lino bianco, una per ognuno: pendono dalla corda dello steccato e, a decine, dai rami dell'albero secco. Ai piedi di ogni pietra un piattino di coccio per il lume, e solo tre sono accesi. Al
  cancello due edicole con le candele, dentro un sentiero di pietre affondate, le pile di sassi di chi è passato (`PILE_SASSI`), gigli ragno bianchi, corvi, nebbia bassa. Prima c'erano delle croci: fuori posto.
- **I fuochi fatui** (`fatui.gd`, `Fatui.crea([posti])`, `fatuo.gdshader`): una goccia di fiamma fredda col vuoto scuro in mezzo, un quadrato solo rivolto a chi guarda. Sono **timidi e curiosi**: si scostano da chi
  passa, restano a tre passi e gli si fanno attorno; quando se ne va tornano a casa. I primi due portano la luce vera del luogo, perciò le ombre delle pietre si muovono con loro. Dove sta chi gioca lo dice
  `Tenebra.chi` (statico, lo scrive `gioco.gd` a ogni fotogramma): il parametro globale `chi_gioca` dagli script non si rilegge senza fermare il disegno.
- **`Scolpiti.tante(nome, genitore, [Transform3D…])`**: la stessa forma tante volte in un disegno solo (picchetti, corde, tumuli, sassi). La corda (`corda_tesa`) è lunga quanto la distanza fra due picchetti e chi la
  monta la stira; le strisce si appendono alla stessa curva. I punti sotto i rami dove si appende qualcosa stanno in `dati/oggetti.json` (`Scolpiti.punti("albero_corda", "appigli")`).
- **Le Nove Lame** (`lame.gd`, `shared/world.js` LAME, forme `lama_*`, `impronta_*`, `spada_soldato*` in `oggetti.py`): attorno alla piazza del Generale Senza Volto, al posto delle nove lastre grigie, nove spade di pietra
  piantate di punta, una per capitano, con la sua faccia di coccio ad altezza d'occhi rivolta al centro. Il Generale ne ha strappate cinque, quelle che provavano qualcosa: sono **le stesse cinque** che porta sulla
  schiena, e nella malta ne è rimasto lo stampo. `impronta_ira` e le altre si fanno con `capo_generale._faccia` rovesciata in profondità: è l'illusione della maschera cava, la faccia pare sporgere e seguire chi le
  gira attorno. Le grappe di bronzo sono piegate in fuori, ai corni della guardia resta uno straccio col colore di quella bandiera, ai piedi le spade della compagnia sono spezzate e sparse. Le altre quattro facce, quelle
  che non provano niente, sono ancora al loro posto: ceri accesi, i nomi della compagnia su una striscia di lino, le spade in fila e un elmo posato su un'elsa. Due lame sono cadute fuori dal cerchio.
  Le lame sono ostacoli (in coda a `buildColliders`), le strade passano nei varchi. L'ordine delle vuote in `LAME` e quello di `Lame.VOLTI` vanno insieme.
- **I fuochi per riposare** (`luogo_fuoco.gd`; forme in `tools/effetti/luogo_vecchi.py` e `luogo_fuoco.py`). *Fuoco delle Tre Pietre*: da lontano sono tre massi, da vicino tre vecchi seduti con la coperta sulle spalle.
  Uno racconta (dito alzato, bocca aperta, in testa il cappello di paglia di qualcuno di passaggio), una ride piano con le mani alla fiamma, uno dorme. Davanti a ognuno c'è una ciotola di tè che fuma: qualcuno la tiene
  piena. **Quello che dorme sbircia**: se chi gioca gli resta vicino apre un occhio, lo segue con lo sguardo tre o quattro secondi e lo richiude (`Occhio` in `luogo_fuoco.gd`; le palpebre e l'occhio sono forme a sé).
  *Fuoco del Barcaiolo*: la barca in secca ha la prua d'airone, un fianco sfondato con l'erba dentro, la rete ad asciugare all'albero come una vela e un nido d'anatra a prua, che è il motivo per cui nessuno l'ha più mossa.
  Il cappello è appeso alla poppa e la tazza è ancora calda, ma il barcaiolo non c'è. La luce dei vecchi non è una luce vera: è la `fiamma` della loro materia (`scolpita.gdshader`), messa dove sta il fuoco.
- **Il falò** (`Fuoco.falo`) è uno solo per tutti i fuochi del mondo: sassi anneriti, ceppi arsi, tizzoni (`fuoco_falo`). Panca, fagotto, ramo con la lanterna, cuccuma, tazza, spiedi e cappello sono forme a sé
  (`Fuoco.FORME`, chiamare `Fuoco.forme()` prima di usarle): vanno bene anche per il Bivacco. `luogo_fuoco.gd` ha `vapore(nodo, dove, taglia)` e `appendi(nodo, dove)` (una lanterna che dondola, con la sua luce).
- **Il Tempio dei Giuramenti Infranti** (`luogo_tempio.gd`; forme in `tools/effetti/luogo_tempio.py`). Il tetto lo reggevano le mani di chi aveva giurato: ogni colonna è un braccio di pietra alzato, con la manica
  rimboccata e un bracciale di ferro, e tiene la trave sul palmo. Qualcuno ha abbassato la mano, e il resto è venuto giù. Lungo il viale le stesse mani hanno due dita alzate. Dal muro di fondo guarda un occhio: la
  pupilla è una fessura vera, ci passa il cielo. La catena del rito, mezza affondata nel lastricato, gira sotto i tre bracieri (due mani a coppa, `Fuoco.braciere`) e finisce murata nell'altare; di notte le corre sotto un
  chiarore, come se dall'altra parte qualcuno tirasse (`Corrente`). **Quello che risponde**: sotto una mano che regge le dita si stringono e cade un filo di polvere (`Stretta`: le dita le muove lo shader, `nocche` e `stretta`
  di `scolpita.gdshader`); quando il custode è desto sul basamento non c'è più nessuno, solo il segno delle ginocchia e la fessura della spada (`Ginocchio` guarda il gruppo `giurato_desto`, dove `entita.gd` mette il
  boss). Il Giurato di pietra è spostato di lato (`shared/luoghi.js`), perché dal viale si veda l'occhio.
- **Il Santuario delle Cento Campanelle** (`luogo_santuario.gd`; `tools/effetti/luogo_santuario.py` per lacca, bronzo, paglia e stoffa, `luogo_suonatori.py` per la pietra e l'Albero). Si sale sotto sette portali: due
  corna di lacca scrostata che si incrociano, legate con la corda, e all'incrocio una campana, ognuna con un fregio suo (onde, nubi, pesci, foglie, uccelli, mani, luna). In basso la più piccola e acuta, in cima la più
  grande e grave. Lassù quattro suonatori hanno posato lo strumento (tamburo, flauto, liuto, gong) per reggere sulle spalle una campana grande quanto una casa, che si è spaccata: uno ride, uno conta, uno dorme, uno
  piange, tutti coi paraorecchi. Le offerte si lasciano lì sotto, dove il battaglio non batte più. **L'Albero Bianco** è un albero da ogni parte; solo dalla cassa delle offerte, guardando fuori, è una donna di spalle con le
  braccia alzate, e i rami le nascono dalle mani. **Quello che risponde**: ogni campana suona quando ci si passa sotto (`Campana`) e a ogni nota i fiori dell'Albero fanno più luce; chi le fa suonare tutte e sette in poco
  più di un minuto sente rispondere quella spaccata (`Coro`): un colpo solo, bassissimo, la polvere cade dalle spalle di chi la regge, dallo squarcio esce una luce e l'Albero lascia andare i petali. Non dà premi: è un
  segreto da raccontarsi. Il lastricato è fatto di cerchi attorno alla campana, come un suono che si allarga; sui pali le rondini di legno girano tutte insieme col vento (`gira`), i fili e le campanelle dondolano (`dondola`).
- **La Torre del Guardiano Muto** (`luogo_torre.gd`; `tools/effetti/luogo_torre.py`). Da lontano, fra i pini, è una torre mozza coi merli in cima. Da vicino la torre è lui: un guerriero di pietra sepolto fino alle spalle,
  con l'elmo che gli fa da merli. Gridava, e gli hanno murato la bocca coi mattoni. In cima ci è cresciuto un pino, e le radici gli scendono sulla fronte come capelli; un corno è rotolato ai piedi della porta. Mattoni e
  porta (`torre_bocca`, `torre_porta`) sono forme a sé nelle coordinate della testa: al passo della testa venivano grumi. **Quello che risponde**: dietro la celata qualcuno va avanti e indietro con un lume, e quando si
  avvicina chi gioca passa da una feritoia all'altra per seguirlo (`Lume`); la cesta che pende la tira su in fretta (`Cesta`); ogni tanto il guardiano ci riprova, a parlare: un brontolio, e dai mattoni cade la polvere (`Fiato`).
- **Il Giardino della Fonte Lunare** (`luogo_giardino.gd`; `tools/effetti/luogo_fonte.py` per la pietra, `luogo_giardino.py` per lastricato, fiori e legno). Qui l'acqua cade in su. Dal bordo della vasca otto coppe, ognuna con la sua
  fase della luna, mandano su fili d'acqua lenti che riempiono una luna larga due metri ferma a mezz'aria. Il lastricato è fatto a onde, come l'anello di una goccia; i fiori si girano a guardarla; i pilastri sono glicini
  diventati pietra, coi grappoli ancora vivi. Chi abita qui prende l'acqua col secchio capovolto e tiene chiuso con un sasso quello pieno. All'ingresso due conigli di pietra reggono una lanterna più grande di loro.
  **Quello che risponde**: avvicinandosi, la luna si gonfia verso chi guarda come una goccia che sta per cadere, e non cade mai (`Luna`). L'acqua della sfera non è uno specchio finto: `fonte_luna.gdshader` calcola dove finisce ogni
  raggio (cielo vero, lastricato, sagoma di chi gioca capovolta), perciò non le serve la foto dello schermo. I suoi parametri cominciano con `fonte_`: `verso` è anche una variabile dentro `cielo()` e Godot metteva il parametro
  al suo posto (compila, poi la scheda rifiuta il codice; `tools/banco/shader.sh` ora lo dice).
- **La Passerella delle Lucciole** (`luogo_ponte.gd`; `tools/effetti/luogo_ponte.py`). Il ponte è vivo: i pali erano rami di salice appena tagliati, piantati nel fondo hanno messo radici e in cima sono tornati a buttare; il
  corrimano è intrecciato coi loro rami. Dai quattro salici dei capi pende un cestino di vimini col letto di muschio. A metà qualcuno ha lasciato la canna col filo in acqua e i sandali. **Quello che risponde**: all'imbrunire le
  lucciole arrivano dal bosco e si infilano nei cestini, dove respirano tutte insieme e li accendono; chi sale sul ponte le sveglia, escono in fila e gli fanno strada, poi tornano a letto (`Lucciole`, la strada la fa
  `ponte_lucciole.gdshader`; quattro luci piccole vanno con loro). `Luoghi.quota_ponte` resta in `luoghi.gd`: la usa `dati.gd` per l'altezza di chi cammina.
- **Rifare un altro luogo**: `Luoghi.crea` cerca `godot/script/luogo_<tipo>.gd` (tipo: `cimitero neve bivacco` sono ancora in `luoghi.gd`) e, se c'è, chiama `costruisci(n, solidi, l)` al posto della funzione
  vecchia. Le forme di un luogo stanno in un file loro, `tools/effetti/luogo_<nome>.py`, che finisce con `oggetti.principale(FORME, uscita, dati)` e ha le stesse opzioni (`--solo`, `--foto`, `--tieni`, `--rifai`);
  scrive `modelli/luogo_<nome>.glb` e `dati/luogo_<nome>.json`, e lo script le aggiunge con `Scolpiti.unisci("luogo_<nome>", DI_CHE, MATERIE)`. Così più luoghi si rifanno insieme senza toccare gli stessi file.
- **La faccia che si guarda da vicino è una forma a parte** (`viso_capitano`, 5 600 triangoli): fusa nella lama, che è alta nove metri, le toccavano pochi triangoli e le sopracciglia venivano a scalini. Lo stesso per gli stampi vuoti
  (`impronta_*`): chi ritaglia una superficie tenga i triangoli con **almeno un** vertice dentro la sagoma, non tutti e tre, sennò il bordo viene seghettato; quello che avanza sta sotto la pietra. La luce fredda dentro gli stampi si vede solo di
  notte: `fiamma_giorno` (`scolpita.gdshader`) è quanto resta di giorno della luce finta dei lumi, 0 = niente.
- **Il banco del mondo aperto**: `prova_mappa --mappa=regni` mostra i tre regni in coordinate di mondo, senza server e in un minuto (i villaggi solo con `--villaggi=1`); il copione del Campo e quello di tutti i
  luoghi stanno nel banco (`LEGGIMI.md`).

## I villaggi a mattoni (31 dicembre) — vale questo, non più il Blocco 37

«Non mi piace lo stile del villaggio»: i tre villaggi scolpiti (facce di tigre, ali di tegole, un drago per muro) erano da fiaba, mentre tutto il resto era già pietra, assi nere e torce. Si rifanno
**nella lingua della Cripta**: blocchi, travi, tegole, ferro, stoffe strappate, fuoco vero, texture da 128 pixel ogni quattro metri. Un'immagine sola, enorme, dice di chi è il posto; il resto è gente che ci vive.

- **La Rocca dei Bambù** (`villaggio_tigre.gd`): un castello di montagna tirato su **dentro la carcassa di una bestia**. Il teschio sta sopra la porta grande, col fuoco nelle orbite; la spina corre sopra la strada del mercato e le costole la reggono, con le lanterne
  appese (una costola è spezzata, mancano due vertebre: ci passa una catena). In piazza la lastra coi tre solchi dell'ultima zampata. Bianco, nero, pietra grigia, il rosso solo dell'artigliata.
- **Il telaio** (`villaggio_antico.gd`, `VillaggioAntico`): la pianta la decide il server e non cambia; ogni villaggio riscrive i pezzi (`_edificio`, `_banco`, `_piazza`, `_lampione`, `_elemento`, `_tratto`, `_porta`, `_torre`, `_mercato`, `_vita`, `_strade`). Ognuno riceve un
  `Cantiere` già al suo posto, col fronte verso z. In `_lampione` e `_tratto` il cantiere è di molti: niente `c.qui()`, si salva e si rimette `c._t`. `_vesti(c)` dà a ogni cantiere le stoffe, la formella, il colmo e il colore del fuoco di quel regno.
- **Il cantiere** (`cantiere.gd`): `corpo` (quattro pareti), `scarpa` (base inclinata coi conci), `fascia` (il muro che sale fin dentro il tetto: senza, fra muro e tegole si vede il cielo), `tetto`, `tetto_timpani`, `gonna`, `tettuccio`, `trave`, `palo`, `curva`, `finestra`, `uscio`,
  `stendardo`, `carta`, `corda`, `catena`, `lanterna_carta`, `cesto`, `torcia`, `candela`, `bambu`, `scolpito` (una forma di `tools/effetti` vestita con le stesse materie; il rosso dei vertici è la luce che le arriva). Una casa è **un disegno solo**, tutto il fuoco del
  villaggio un altro. `ombra(…)` e `appeso(…)` valgono sull'ultimo quadrilatero.
- **Le materie**: `tools/antico/villaggio.py` → `texture/antico/villaggio.png` (otto per riga, dieci secondi), stesso ordine dell'`enum` in `cantiere.gd`. Le ultime due righe sono del Borgo (`villaggio_fenice.py`) e dell'Approdo (`villaggio_drago.py`). Se cambia il numero di righe
  va cambiato `slices/vertical` nel `.import`. Lo shader è quello della Cripta (`antico.gdshader`) con qualche manopola in più, spenta di suo.
- **Guardarlo**: `tools/banco/villaggio.sh tigre nome 13,22 "porta;strada;pozzo;mastio;…"` (le viste hanno un nome, o si scrivono i punti). Con le righe `STAT` nel registro. Fino alla sera del 31 dicembre il banco mentiva due volte: il personaggio finto scivolava
  verso il centro del mondo e l'aria diventava quella dell'altopiano, grigia; e la nebbia bassa della notte non c'era. Le foto fatte prima sono più fredde e più nitide di com'è il gioco.
- **Le regole**: sotto i due metri e mezzo niente di nuovo fuori dagli ostacoli del server; fili e corde sopra i sei metri dove si cammina (più in basso passano davanti alla visuale di chi gioca); ciò che può coprire la visuale (travi grandi, costole, soffitto della porta) si costruisce
  con `c.grande = true`; `Edifici.fondi` non deve mai toccare queste mesh, perde lo strato.
- **Il Borgo delle Braci** (`villaggio_fenice.gd`, forme in `tools/effetti/fenice_ferro.py`, 160 kB): qui si lavora il fuoco da sempre. Sulla porta grande **una fenice di ferro battuto**, le ali di penne di lamiera da una torre all'altra col fuoco che ci corre sopra, la brace nella
  gabbia del petto; sulle porte di lato due ali chiuse che si incrociano. La strada passa sotto cinque portali di lacca (uno è bruciato e nessuno l'ha toccato, uno ha ceduto e l'hanno puntellato) fra due canaletti di brace; in piazza l'uovo nel nido di ferro; in fondo la Torre del Rogo.
  Le case hanno un mestiere: carbonaio, tegolaio che si rifà il tetto, tintora coi teli stesi, vasaio. Che cosa ha insegnato: ciò che deve leggersi in mezzo a cose scure va **liscio e chiaro** (il becco di ferro spariva, di bronzo no; l'uovo a penne pure); verso l'interno le mura
  vogliono un materiale chiaro, alle 13 sono in ombra; chi vende sta un metro e mezzo dietro il banco, all'ombra del telo: il mezzo del banco resta libero e serve un lume fuori dal gruppo `luci_notte`; davanti alle porte non ci sono ostacoli, quello che sporge si appende sopra la testa
  di chi passa; un tetto aperto da sotto vuole `_soffitto`; `_con` unisce in un disegno solo quello che si vede sempre insieme. Le tinte dei vertici sono luce lineare: un oro si scrive (1,0 0,43 0,055).
- **L'Approdo delle Nebbie** (`villaggio_drago.gd`, materie in `tools/antico/villaggio_drago.py`, la testa in `tools/effetti/polena.py`, 190 kB): una flotta è finita qui nella nebbia e ci si è fatta il paese. Sulla porta grande **la prua di una giunca da
  guerra** con la polena di verderame, un drago che tiene fra i denti la lanterna verde; sulle porte di lato due mezze prue con l'occhio dipinto che si guardano. Le mura sono fiancate, le torri alberi maestri con la coffa, il Castello la poppa della stessa nave col
  faro in cima, le case hanno **uno scafo capovolto per tetto** (pescatore, maestro d'ascia con la barca in costruzione, lanternaia, affumicatoio). In piazza l'ancora gigante sulla rosa dei venti; sopra il mercato vele, reti, lanterne e pesci di carta.
  Verde solo la luce, il resto legno nero e pietra. Come è fatto: `Scafo` dà i punti di una fiancata e `_pelle` ci stende le tavole, la stessa funzione per navi, mura e tetti; l'ombra di tutto il paese la fa **una mesh sola** (`_sagoma`: ogni pezzo grande nuovo
  vuole la sua `_ombra_…`, sennò non ne fa), che ha tolto settantamila triangoli e venti disegni per vista e varrebbe anche per gli altri villaggi. Che cosa ha insegnato: sotto quel sole un avorio tinto di verde diventa oliva, per il verderame serve molto azzurro
  (`PATINA`); il ferro caldo si fa a tinta piena (`_rovente`), la materia `BRACE` su pezzi sottili si legge a trattini; le luci dei lampioni stanno in mezzo ai vetri; niente banchi di nebbia volumetrica nei villaggi, di notte ci sono già quelli del mondo; un
  villaggio si guarda anche dalla visuale di chi gioca (tredici metri dietro, sette d'altezza), che vede i tetti da sopra e il suolo per mezza inquadratura.
- **Gli ostacoli**: portali del Borgo, costole della Rocca, alberi maestri dell'Approdo e torrioni accanto alle porte sono ostacoli veri (in coda a `buildColliders`, `shared/world.js`: `COLONNE` ha gli stessi numeri degli script). Chi sposta una colonna sulla strada la sposta in tutti e due i posti; dietro i banchi del
  mercato si deve poter passare.
- **I conti** (dal banco, 1120×630, mezzogiorno): 90-185 disegni e 260-470 mila triangoli a seconda di dove si guarda, terreno e piante compresi; ventinove luci vere, accese solo di notte. Nel gioco vero, da fuori della porta: 1552 disegni (il Borgo scolpito ne dava 1927).

### Il Borgo dell'Aurora a mattoni (31 dicembre)

Anche il villaggio sulla neve parlava la lingua di prima (tetti bianchi a cuscino, lampioncini, un pupazzo di neve). Rifatto con lo stesso cantiere: `luogo_neve.gd` (gancio dei luoghi, `costruisci`), materie in `tools/antico/villaggio_aurora.py` (l'ultima riga della tavola).

- **La storia che si legge**: in fondo al viale una **lanterna di pietra grande come una torre** tiene accesa una fiamma azzurra, e i Vegliardi delle Nevi si fermano dove finisce la sua luce. Lo dicono le cose: le orme larghe come scudi che girano attorno al paese e si fermano; la sesta casa
  sfondata, con le unghiate, la porta inchiodata e i lumini spenti, sola a non avere il suo filo di luci (è strappato); **il braccio gelato** di uno che ci era quasi arrivato, con la mano aperta verso il fuoco. In mezzo alla piazza la stessa fiamma in una gabbia di ghiaccio.
- **Ogni casa la sua**: il pescatore (pesci a seccare, buchi, racchette), il bagno caldo che fuma, la locanda con la pentola sul fuoco e la lanterna rossa, il granaio coi cachi e le balle di riso, il lanternaio con lo scaffale delle lanterne finite e di quelle da finire. Lungo la via sei
  **viandanti di pietra** col cappello di paglia e il bavaglino rosso: la lanterna la reggono loro. Tutto è dentro gli ostacoli di prima.
- **La neve è una scala di tinte, non bianco**: `FREDDA` e `GELO` in `villaggio_aurora.py` (azzurra nelle ombre, calda al colmo), e la stessa scala l'ha presa la neve del terreno (`tools/antico/terreno.py`, riquadro 6): grigia, sotto il sole basso, era sabbia. I mucchi si stendono **dall'alto**
  (uv dal mondo): girati attorno si vedono gli spicchi. Sul tetto la coltre ha uno spessore vero e l'ultimo metro è un orlo mangiato.
- **Da `ORLO` in poi gli strati sono ritagliati** (`ritagli` in `antico.gdshader`: dove l'alfa è zero non c'è niente): ghiaccioli, orli della neve, rami dei pini, orme. **La luce fredda**: la carta delle lanterne è ambra e tinta d'azzurro diventava verde; con `fredda` (`Antico.villaggio(…, true)`) un
  punto acceso la cui tinta è più blu che rossa prende la tinta e basta.
- **L'aurora** sta nel cielo antico (`tende` in `antico_cielo.gdshader`): tre strisce che ondeggiano con l'orlo di sotto netto, solo dove la tavolozza ha `aurora` sopra 0,3 (il Borgo) e di notte; col sereno le nubi si fanno da parte. Le tinte sono piene apposta: la passata finale porta verso
  la terra i verdi e gli azzurri smorti e lascia stare quelli accesi. Dal banco si vede solo con `--aria=aurora`.
- **Le luci grandi** (oltre i 18 metri di raggio: la lanterna e il Lume) si spengono a 130 metri e non a 60: dal cancello si devono vedere.

## I tre villaggi scolpiti (Blocco 37: superato dal 31 dicembre)

- **Perché**: accanto al mondo scolpito i villaggi erano rimasti lo stesso borgo tre volte, in rosso, grigio e verde. Ogni regno avrà **una lingua di forme sua**, che si riconosca anche in bianco e nero: nel *Borgo delle Braci* la fenice ha fatto il nido
  e la gente ci abita dentro (case intrecciate, tetti ad ali chiuse, lanterne-uovo); la *Rocca dei Bambù* è una tigre accovacciata che non si vede finché non si muove (zampe, strisce a pennello, finestre a occhio, palizzata di canne giganti); all'*Approdo delle Nebbie* le mura
  sono il drago che dorme attorno alle case.
- **Il gancio**: `Mondo._villaggio` chiama `Villaggio.per(regno).costruisci(mondo)` (`villaggio.gd`). La pianta è una e la decide il server (`VILLAGE_LAYOUT`: tutto è anche ostacolo); a ogni pezzo corrisponde una funzione (`edificio`, `banco`, `piazza`, `lanterna`,
  `elemento`, `mura`, `porta`, `torre`, `fili`, `mucchi`, `aiuole`, `bandiere`) che di suo costruisce quello di sempre con `Edifici`. Un regno rifatto ha la sua classe, `villaggio_<regno>.gd` (`extends Villaggio`), e riscrive solo i pezzi che ha scolpito: gli altri restano.
  Le forme: `tools/effetti/villaggio_<regno>.py` → `modelli/villaggio_<regno>.glb`, aggiunte in `prepara()` con `Scolpiti.unisci`.

### Il Borgo delle Braci (Blocco 37, primo dei tre)

- **L'idea**: la fenice ha fatto il nido qui e la gente ci abita dentro. Case di tronchi e argilla sotto **tetti che sono ali chiuse** di tegole a penna; la porta grande sono **due ali laccate che si sfiorano**, le laterali un'ala sola piegata; la pagoda è la coda,
  con sette penne di rame che girano piano col vento; le torri sono trespoli; le lanterne sono **uova su tre artigli**. Ogni casa ha chi ci sta: il tegolaio che si sta rifacendo il tetto, la covata grande coi panni stesi (due volte, una allo specchio), il fornaio. Le altre
  cose raccontano lo stesso: i banchi sotto un'ala tesa ad asciugare, la campana in un uovo di rami rimasto aperto, l'altarino con l'uovo che non si è mai schiuso, l'albero del primo nido bruciato a metà coi nastri dei desideri.
- **Che cosa risponde e che cosa si muove**: a chi passa vicino a una lanterna l'uovo si sveglia (`uova.gd`: il guscio si scosta, l'ombra del pulcino alza il capo, la luce sale). Da soli: le penne sulla pagoda (`gira`), una piuma ogni ventitré secondi (`cade`), i fili dei lumi
  (`dondola`), nastri, panni e drappi (`al_vento`), le foglie, le faville che si staccano dalla metà bruciata dell'albero, chi passa dietro le finestre di notte.
- **Luci vere: ventuno**, le stesse di prima (braciere, 8 lanterne, 2 banchi, 4 case, sala, pagoda, fucina, porta grande, altarino, albero). Tutto il resto della luce calda è **scritto nei punti** (`Mucchio.lume`): non costa niente e ha le sue ombre.
- **Il selciato** è una ruota di penne attorno al braciere e tre strade a penna, a pietre vere incassate fra quelle dipinte dal terreno: le tinte delle cinque pietre (`selce_0…4`) sono prese da lì, e di notte `di_notte()` le ridipinge come fa `terreno.gdshader`.
  Sopra ci si vive: muschio lungo le mura e dietro le case, cenere attorno al braciere, il cammino consumato dalla porta alla pagoda (il **velo**, più sotto). Il terreno comune non è stato toccato.

### L'Approdo delle Nebbie (Blocco 37, terzo dei tre)

- **C'è**: tutto quello che sta nella pianta: le mura che sono il corpo del drago, testa e coda alla porta grande, spire sopra le porte di lato, garitte, lanterne-artiglio; le quattro case, la pagoda-faro, la sala della barca delle feste, la fucina, i due banchi; il selciato a onde, i fili coi
  pesci di carta, le pietre e le perle lungo la strada; la campana, l'altarino, il salice dei desideri, i mucchi, i pini sulla schiena, le offerte davanti al muso, la nebbia bassa. **Di prima restano** la statua sul pozzo, i ciliegi e i fiori sotto le mura.
- **L'idea**: una sera di nebbia un drago stanco è venuto a riva, si è acciambellato attorno al pozzo e dorme; la gente del fiume ha tirato su le case dentro, e nessuno parla forte (le campanelle hanno il batacchio fasciato, la campana ha la sciarpa, il tamburo della sala sta sotto una trapunta).
  Non c'è una porta: c'è **il varco fra il muso e la coda**, con una corda di perle legata al corno e al gambo della coda; dalle porte di lato si passa **sotto una spira**.
- **Il corpo** (`corpo()` in `tools/effetti/villaggio_drago.py`): dieci file di scaglie sempre, dal collo alla coda, contate in raggi e non in metri; `Spira` per i tratti sul giro (quota, raggi e pancia sono funzioni), `Serpe` per una curva qualsiasi (la coda, la spalla delle zampe). Dove due
  pezzi si incontrano la sezione è sempre `FISSO`, e ogni pezzo costruisce anche due file del vicino, che fanno ombra e basta: la giunta non si vede. Ordine dalla testa: collo, a, arco, b a b a, arco, b, coda.
- **Il respiro** lo fa lo shader (`approdo.gdshader`, ramo della giada): due onde girano attorno al villaggio in venti secondi, ogni scaglia ruota sulla sua radice (`a` dice da che parte del corpo sta); di notte sotto quelle sollevate passa un filo di luce. **L'occhio** (`drago_dorme.gd`): a chi
  passa davanti al muso la palpebra si alza di una fessura, l'iride lo segue per quattro secondi, sbuffa e si riaddormenta.
- **I tetti sono onde** (`Onda`: quanto è alta la cresta e quanto si rompe, lungo la facciata): la stessa superficie regge le tegole a scaglia, il rovescio di gesso, il fregio di riccioli e taglia le pareti in alto. Tre case diverse (scriba, pescatori, maga delle nebbie), la quarta è la prima allo
  specchio con un altro smalto (`tinta` d'istanza).
- **Il selciato** è uno shader (`approdo_terra.gdshaderinc`): le creste delle onde sono una formula (`cresta`), e **la stessa formula sta in `creste()`** dello script Python, che ci posa sopra le volute di sassi veri: chi tocca una tocca l'altra. Fuori dalle porte i sassi si diradano
  (`approdo_terra_orlo`). Le pozze riflettono il cielo vero (`Tenebra.copia_cielo`) e le perle delle lanterne (`PERLE`: le stesse posizioni di `LANTERNE` in `villaggio_drago.gd`).
- **Una materia può avere una sorella**: oltre certi metri di venatura lo stesso numero vuol dire altro (il gesso oltre 40 è acqua ferma, la carta oltre 9 è un pesce acceso, la perla oltre 18 è l'occhio, la pietra da selciato oltre 36 è in mezzo alla strada e ci sale sopra la terra, stoffe e foglie oltre 30 si muovono col vento; una foglia con `a` = 1 è un'alga). La
  scrittura del .glb si ferma se la venatura esce da −12…52.
- **`Edifici.fondi` fonde ogni `MeshInstance3D` ferma**: una forma che si muove nello shader attorno al suo centro (la luce del faro, `approdo_faro.gdshader`) va messa in una `MultiMeshInstance3D`, anche di una copia sola; sennò sparisce senza un errore.
- **Il calcolo lungo è uno solo**, la pelle della testa (dieci minuti): con `TIENI_PELLE=cartella` resta da parte e barba, corna e criniera si rifanno in dieci secondi.

### Gli attrezzi per un villaggio scolpito (servono anche a Tigre e Drago)

- **`tools/effetti/borgo.py`** è il vocabolario comune, `villaggio_fenice.py` l'esempio. Ogni attrezzo rende un `Pezzo` di triangoli con la materia, la venatura in metri e un numero a caso suo: `tronco` (tagliato, spezzato, bruciato; `sbieco` gira le teste segate verso chi
  guarda: senza, un muro di tronchi pare un'assito), `asse`, `penna`, `pietra`, `tornito`, `telo`, `corda`, `guscio`, `segui` (piega un pezzo lungo una curva), `posa_su` (lo posa su una superficie), `Giro` (una parete dal contorno tondo), `celle`/`assesta`/`selci`/`letto`/`tono`
  (un selciato a pietre vere). `scolpito` (dalla formula) solo per le cose vive: teste, gatti, zampe.
- Si montano in un `Mucchio` e `finisci()` fa il resto: toglie quel che è murato o sotto terra, calcola le pieghe e la luce dei lumi. Poi `dirada` toglie i punti superflui (un sesto dei triangoli).
- **Una forma, un disegno**: tutte le materie (sedici, `COLOR.a`) stanno in `shader/borgo.gdshader`. Un regno nuovo cambia i colori nella ricetta (`MATERIE` in `villaggio_<regno>.gd`), non lo shader; le uniformi hanno i valori della Fenice.
- **Copie leggere**: i nomi in `LEGGERE` si costruiscono due volte, la seconda con `borgo.leggera()` vero (meno lati, niente minuzie, stessa sagoma): `nome_l`. `Villaggio.forma(nome, presto, vista, cambio)` mostra la vera fino a `cambio` metri e poi la leggera, che da vicino fa anche l'ombra.
  Con queste una casa da quarantamila triangoli costa quarantamila solo a chi le sta davanti. `tingi(g, parametro, valore)` dà un parametro d'istanza a tutte e due, `senza_ombra(g)` è per quel che sta steso a terra.
- **Sciami**: le cose piccole e tutte uguali (i ventisei lumi dei fili, i duecento ciuffi di foglie dell'albero) sono una forma sola messa tante volte: `Villaggio.sciame(nome, dove, dati, cambio)`, una MultiMesh con quattro numeri per copia (luce in più, altezza del filo a cui
  è appesa, quanto sta all'aperto, tinta). I posti li annota lo scalpello (`annota("appesi", …)`, `annota("ciuffi", …)`), e il nome va in `INTERE`: queste forme non si diradano.
- **Un albero vivo**: `chioma(M, rami, nuvole, …)` fa partire dai rami grossi rametti veri verso ogni nuvola di foglie e dice dove attaccare i `ciuffo`; le foglie (dieci centimetri, cinque punte, piegate) hanno una faccia sola e uno shader loro, `borgo_foglie.gdshader`, che le disegna dalle due
  parti e ci fa passare il sole. Per un altro albero bastano altre tinte (`tinta_0…3`).
- **Lumi di carta**: `lume_carta(r, seme, nappa)`. Il tondo lo fanno i triangoli (trenta lati), stecche, fibre e fili della nappa li disegna lo shader, che li assottiglia con la distanza: dipinti costano zero e non sgranano mai.
- **Il velo per terra**: `strato(peso)` (in `borgo.py`; `lungo()` per i cammini) scrive dove c'è muschio, dove cenere, dove si cammina; `Villaggio.velo(nome)` lo stende due millimetri sopra il terreno e `borgo_terra.gdshader` fa il resto. Rilegge l'altezza dipinta del lastricato, perciò sa
  dove sono le fughe: il muschio nasce lì e poi sale sulle pietre. Un disegno solo per tutto il villaggio; sotto le pietre scolpite ci passa da sé. Dove il muschio è fitto nasce qualche pianticella a foglia larga (`erbetta`, uno sciame: rosette, non fili).
- **Mura**: tre tratti diversi (`fenice_mura_a/b/c`), tronchi più lunghi del tratto così entrano nei vicini, metà dei tratti girata al contrario (le due facce sono diverse). L'argilla ai due capi del tratto arriva alla stessa quota e le sue macchie sono prese dal mondo: sennò si vede il taglio.
- **Prove rapide**: `python3 tools/effetti/villaggio_fenice.py --solo NOME --foto CARTELLA --viste=25:10 --dist 13` (secondi, senza Godot; `--centro x,y,z --largo m` per guardare da vicino). Costruzione intera un minuto e mezzo; `--tieni CARTELLA` tiene le forme fatte, `--dentro` rifà solo quelle dette.
  Nel banco: `prova_mappa --mappa=regni --villaggi=fenice` (solo quel villaggio col terreno; in fondo al registro i millisecondi).

### Trappole trovate

- **Il .glb è a sedici bit** (24 byte a punto invece di 40): i punti sono divisi per sedici metri e li rimette in misura `nodes/root_scale=16.0` nel `.import`, che perciò **va consegnato col modello**. Una forma non può uscire da sedici metri dal suo mezzo: i fili lunghi si ingrandiscono nel nodo.
- `importa.sh` dice «importato» anche quando Godot ha rifiutato il file: si guarda che nel `.import` non ci sia `valid=false` e che in `.godot/imported/` lo `.scn` abbia la data nuova. Con `extensionsRequired` nel .glb Godot rifiuta; `extensionsUsed` basta.
- La passata finale satura e sbianca: un lume scritto più forte di uno diventa bianco. Sotto un ottavo di luce è nero: per questo le pieghe hanno un colore (`fondo`) e non sono mai nere, e i tronchi hanno il tondo dipinto (all'ombra la luce viene da ogni parte e un tronco pare un'asse).
- **Godot, importando, fa da sé copie leggere di ogni forma**, e una forma piana la riduce «a errore zero»: usa sempre quella, anche a un metro. **Il velo per terra oggi ne soffre**: da seimila triangoli passa a settecento, i pesi scritti nei punti si spalmano e muschio e
  cammino si vedono appena. Da fare: in `velo()` rifare la forma intera (`surface_get_arrays` → `add_surface_from_arrays`) e insieme abbassare pesi e tinte, sennò dietro le case viene un prato. `mesh.get("_surfaces")[0]["lods"]` dice errore e triangoli.
- **Al sole il lastricato è quasi bianco**, e lassù la curva della luce schiaccia tutto: dimezzare un colore lo scurisce di un sesto. Quel che ci si posa sopra vuole tinte molto più scure e piene di quelle che si vogliono vedere.
- La venatura porta anche dei segni (`borgo.py`, in testa): `v` ≥ 10 asse o tronco, ≥ 26 selciato, ≥ 30 stoffa appesa, ≥ 40 testa segata.
- **`dirada` conta in centimetri**: va bene per una casa, ma un lume largo un palmo lo riduceva a un prisma, e anche con trenta lati si contavano gli spigoli. Chi è piccolo e tondo ha una tolleranza sua, o sta in `INTERE`.
- **I colori scritti a mano dentro lo shader sono già lineari** (`vec3(0.4, 0.5, 0.6)` è molto più chiaro di quel che pare): le teste segate dei tronchi venivano celesti. Le tinte vanno nelle uniformi con `source_color`.
- Due cose cucite insieme (un drappo e il suo ricamo d'oro) devono avere **lo stesso numero a caso** `s`: il vento prende il tempo da lì, sennò si separano e il ricamo affonda nella stoffa. Lo stesso fra un filo e i suoi lumi, che contano il tempo dal posto nel mondo.
