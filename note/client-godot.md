# Il client Godot: storia, esportazioni, icone, prove

Avvio e struttura: `godot/LEGGIMI.md`. L'interfaccia di adesso sta in `note/interfaccia.md`.

## Client Godot (in corso — direzione scelta dall'autore)
L'autore trova il client nel browser pesante e poco maneggevole: si passa a **Godot 4.4** (`godot/`). Il server Node,
`shared/` e la simulazione restano; il client nel browser resta com'è finché quello Godot non lo raggiunge.
- Avvio e struttura: `godot/LEGGIMI.md`. Dati per Godot: `npm run godot:dati` (`tools/godot/esporta.mjs`) scrive
  `godot/dati/gioco.json` (tabelle di `shared/data.js` + geografia, ostacoli, vegetazione), `godot/dati/terreno.bin`
  (altezze a 2 m e pesi dei materiali a 1 m, calcolati con `heightAt`) e copia i `.glb` in `godot/modelli/` togliendo
  Draco (`togli_draco.mjs`, usa il decodificatore di `node_modules/three`). Va rilanciato quando cambiano dati o modelli.
- Fatto: accesso e scelta/creazione del personaggio, terreno dipinto (shader procedurali), acqua, vegetazione da
  `natura.glb` (MultiMesh), villaggi costruiti da codice (`edifici.gd`: tetti concavi a coppi, pagoda, mura, porte),
  giocatori/PNG con corpo base + capi + armi + animazioni Mixamo, animali da `animali.glb`, movimento con gli stessi
  urti del server, visuale, bersagli, attacco automatico, barra rapida con ricariche, Slancio/punti/Suprema, chat con
  comandi GM, targhette e numeri di danno, effetti delle tecniche per tipo `fx` (`effetti.gd`); finestre (`finestre.gd`):
  Inventario (I), Personaggio (C) con punti statistica, Abilità (K) con scelta della Via e assegnazione alla barra, negozio,
  fabbro, dialoghi; minimappa; visuale che si accorcia davanti agli edifici (davanti agli alberi no: si aprono col foro di `traspare.gdshaderinc`, vedi `note/prove.md`); albero di animazione per gli umani
  (`_crea_albero` in `personaggio.gd`: il colpo prende solo la parte alta del corpo se ci si muove).
- Renderer predefinito: **Compatibilità** (è l'unico verificabile nel container, via `xvfb-run` + `--rendering-driver opengl3`;
  Forward+ richiede Vulkan). Con Forward+ la luce va riguardata a vista.
- Prove automatiche: `godot --path godot -- --server=localhost:3999 --auto=utente:password:Personaggio --foto=cartella
  "--comandi=/level 30;tecnica lama_tuono;attendi 0.1;foto nome"` (copione in `principale.gd`). Nel container il rendering
  è ~1 fps: usare `--fixed-fps 30` (il tempo di gioco avanza di 1/30 a fotogramma, così gli effetti si fotografano) e
  `--write-movie file.avi` per i video. Verificato a vista così: villaggio, Lama del Tuono e Tempesta di Lame sul fantoccio, lupi fuori dalle mura.
- Fatto anche: **Prove del Sigillo** (`cripta.gd` costruisce stanze e muri da `DUNGEON` all'origine data da `dg_start`;
  ambiente buio in `gioco.gd` `_ambiente`; finestra delle Prove e riquadro con tempo/forze/custode), **gruppo** (inviti,
  riquadri dei compagni, «Invita nel gruppo» sul bersaglio), **scuderia e cavalcature** (cavallo da `animali.glb`, posa
  `sella`, barra con le tecniche a cavallo), figure per lanterne, ombre, statue di terracotta, custode e obelischi.
  Il renderer Compatibilità regge poche luci: nella cripta restano accese solo le lanterne entro 42 m (`Cripta._process`).
- Provato a schermo con il copione automatico: Lama (Fulmine), Ombra (Pugnali), Monaco (Ferro), Mistico (Tempesta) con
  scarichi potenti e Suprema; finestre Prove e scuderia; sella; cripta e combattimento lì dentro; invito al gruppo da un
  secondo giocatore (bot) e riquadro del compagno; dialogo del maestro; fabbro. Comandi GM aggiunti per le prove:
  `/punti` (punti al massimo) e `/suprema` (barra piena).
  Provate poi anche le Vie Montagna, Arco, Loto e Benedizione (scarichi potenti e Suprema), la morte con le due rinascite e
  una Prova del Sigillo completata fino al boss (con `/uccidi`): riquadro, esito, sigillo +2 → +5 e ricompense in inventario.
  Non provati: vendita, cure su un alleato vero, trascinamento col mouse (il copione non muove il puntatore), suoni all'ascolto.
  Nota per gli script di prova: avviando il server con `( ... nohup node ... & )` dentro uno script la cui uscita va in una
  pipe, la pipe resta aperta e il comando non termina: aggiungere `> /dev/null 2>&1` alla sottoshell.
- Aggiunti: capelli per stile (`metti_testa` in `personaggio.gd`: crocchia, lunghi, cappuccio, corti), pelo degli animali
  (`pelo.gdshader`: dorso scuro, ventre chiaro, tigrato). Occhi e volti provati e tolti: sul manichino non rendono.
- **Basi di gioco** (richieste dall'autore prima della sua prova): icone degli effetti attivi su di sé (`me.buffs`) e di
  quelli messi sul bersaglio (messaggi `dot`, `stun`, `post` → `gioco.effetti_bersagli`), coda dei comandi (`gioco.coda`,
  mezzo secondo), bottino e tael in chat, colonna di luce sugli oggetti a terra, intenti `parla`/`raccogli` (si cammina fino
  al PNG o all'oggetto), rinascita sul posto o al villaggio, gemme e pergamene (`apply`, `combine`), trascinamento fra
  inventario, equipaggiamento e barra rapida, menu (Esc), impostazioni salvate (`impostazioni.gd`, autoload), aiuto (H),
  suoni generati da codice (`suoni.gd`, autoload: `Suoni.suona(nome, dB, intonazione)`), barra dell'esperienza.
- **Versione per il browser** (l'autore: far giocare un amico «senza l'exe e senza fargli scaricare tutta sta roba»):
  preimpostazione «Web» in `export_presets.cfg` (senza thread: non servono intestazioni speciali) → cartella `web/`
  (ignorata da git: `index.pck` 62 MB, `index.wasm` 44 MB). `godot --headless --path godot --export-release "Web"
  ../web/index.html`, poi `npm run web:comprimi` (`tools/web/comprimi.mjs`: copie `.gz`, 67 MB da scaricare la prima
  volta). `server/index.js` la serve da `/gioca/` (`servWeb`: a flusso, ETag, gzip se c'è la copia). Nel browser
  `principale.gd` nasconde il campo del server e usa l'indirizzo della pagina (`Rete.ospite_web`, `wss://` se la pagina è
  in https: funziona dietro un tunnel). Il modello d'esportazione `web_nothreads_release.zip` non è nel container di
  base: lo si estrae dall'archivio ufficiale dei modelli 4.4.1 (1,2 GB) con richieste a intervalli, senza scaricarlo tutto
  (script `prendi.py`, tenuto nello scratchpad). Provato con Chromium senza scheda video (Playwright): accesso, elenco dei
  personaggi, ingresso nel mondo con terreno, piante, personaggio e interfaccia. **Non provati**: un browser vero con GPU
  (fluidità), suoni, tastiera e mouse in gioco, telefono, tunnel https.
- **Pacchetto «gioca da solo»** (l'autore: l'amico deve poter giocare «da solo sul suo pc senza che io apra nulla»):
  `npm run pacchetto` (`tools/pacchetto/solo.mjs`, dopo l'esportazione «Windows») → `esporta/solo/RegniDiGiada/` e
  `esporta/RegniDiGiada-solo-windows.zip` (117 MB): l'eseguibile più la cartella `server_locale/` (`server/`, `shared/`,
  `node_modules/ws` e il `node.exe` ufficiale 22.12 scaricato da nodejs.org con controllo dell'impronta, tenuto in
  `esporta/cache/`). Opzioni: `--piattaforma linux` (copia il Node in uso), `--node file`, `--gm` (l'account interno ha
  i comandi GM), `--niente-zip`. Client: `godot/script/solo.gd` (`Solo`): se accanto all'eseguibile c'è
  `server_locale/server/index.js` la schermata iniziale mostra «Gioca» (e «Gioca in rete con gli amici…» per i soliti
  campi); `Solo.avvia()` lancia Node senza finestra con `SOLO=1`, `PORT=31717` (se la porta è presa prova 31718 e 31719)
  e `DB_FILE` nella cartella dei dati dell'utente (`…/app_userdata/Regni di Giada/salvataggi/solitaria.json`: i
  personaggi restano quando si sostituisce la cartella del gioco), poi `principale.gd` riprova il collegamento finché
  il server risponde (fino a 45 s) ed entra con l'account interno `giocatore` (creato alla prima partita). Server
  (`SOLO` in `server/index.js`): ascolta solo su 127.0.0.1 (niente avviso del firewall), scrive in `server.log` accanto
  ai salvataggi, si spegne salvando dopo 10 s senza nessuno collegato (120 s all'avvio); il gioco non lo uccide mai.
  Prova automatica: `./RegniDiGiada.x86_64 -- --solo=Nome [--foto_inizio=1] --foto=cartella "--comandi=…"` (crea il
  personaggio se manca ed entra). Provato col pacchetto Linux sotto `xvfb-run`: prima partita da zero, seconda col
  personaggio già salvato, porta occupata da un altro programma, spegnimento del server alla chiusura.
  **Non provato su Windows** (nel container non c'è né Windows né Wine): avvio di `node.exe` senza finestra, percorsi
  con spazi o accenti, antivirus e SmartScreen sono da verificare sul PC dell'amico.
- **Dal progetto, senza eseguibile** (25 dicembre): `npm run gioca` (`tools/pacchetto/gioca.mjs`) prende da sé Godot 4.4.1 dalla pagina ufficiale (impronta controllata, resta in `esporta/cache/`), fa
  importare quello che è cambiato e apre la partita in solitaria col server del progetto (`REGNI_SERVER`, `REGNI_NODE`), i personaggi pronti e i comandi GM. È la strada per provare l'ultima versione
  con un `git pull`, senza scaricare ogni volta il pacchetto. Provato qui con Linux (`GIOCA_PARLA=1 node tools/pacchetto/gioca.mjs --senza-importare -- --headless -- --solo=Kaede "--comandi=…"`: uscita 0); su Windows no.
- **Il pacchetto per provare** (25 dicembre): `npm run pacchetto -- --gm` → quattro personaggi pronti, dodici posti, tasto G «Prova tutto», una seconda copia aperta insieme entra come un altro giocatore
  (vedi `note/server.md`). La cartella `esporta/solo/` è la stessa per le due piattaforme e si svuota a ogni giro: prima Linux (la si prova qui con `xvfb-run`), poi Windows.
- **Il peso del pacchetto** (364 MB lo zip a dicembre; il 1 gennaio era salito a 457: tolta la copia per le ombre a Esattori, ombre, lanterne, Tegata, confine e forme di luce, e salvati con perdita, 0,92, i quattro atlanti del terreno, le sei mappe e i due fogli delle icone; `pietra` e `pietra_loto` no, perché portano dati e non colori; i modelli con le ossa quella copia non ce l'hanno: toccarli non serve). Un file si riesce a mandare all'autore solo se sta **sotto i 400 MB**. Godot tiene di ogni modello una seconda copia per le ombre: alle sculture ferme non
  serve, e nel loro `.import` si mette `meshes/create_shadow_meshes=false` (−43% per ognuna: gli ultimi 98 MB sono usciti di lì). Le immagini che
  Godot estrae da un `.glb` nascono «senza perdita» e pesano venti volte l'originale: nel loro `.import` si mette `compress/mode=1` e `lossy_quality=0.92` (fatto per corpi e creature, 53 MB → 8). Quelle di
  `texture/` nell'eseguibile ci sono una volta sola, già importate: i filtri d'esportazione non aggiungono i PNG che hanno un `.import`.
- **Difetto delle esportazioni corretto**: `terreno.png`, `variazione.png` e il font venivano letti come file, ma
  l'esportazione tiene solo le risorse importate: negli eseguibili (e nel browser) il terreno restava senza texture e il
  font era quello predefinito. Ora `Mondo.leggi_immagine` e `Impostazioni._metti_font` ripiegano sulla risorsa importata.
  Verificato con l'eseguibile Linux esportato (terreno e font giusti). Gli eseguibili Windows mandati fra il lavoro sul
  terreno dipinto e questa correzione avevano con ogni probabilità quel difetto.
- **Eseguibile**: `godot/export_presets.cfg` (Windows e Linux, `include_filter="dati/*"`). Nel container:
  `godot --headless --path godot --export-release "Windows" ../esporta/RegniDiGiada.exe` (modelli di esportazione in
  `~/.local/share/godot/export_templates/4.4.1.stable/`). L'eseguibile Linux esportato è stato provato ed entra in gioco;
  quello Windows non si può provare qui. `esporta/` è ignorata da git.
- Limiti delle prove nel container: i suoni non si possono ascoltare (nessuna uscita audio); con `--fixed-fps` il tempo
  reale corre ~30 volte più del tempo di gioco, quindi i timer basati sull'orologio (ricariche, icone degli effetti) scadono
  subito nelle foto; a 1 fps reale il movimento è limitato a 0,1 s per fotogramma (`gioco.gd`).
- **Grafica, dopo la prima prova dell'autore** (spada storta, effetti persi, texture povere, piedi storti):
  - `equip.gd`: armi rifatte e **presa calcolata sulla posa a riposo** (`Equip.impugna`: +y = lato del pollice, +z = dita;
    `inclina` in gradi: spada 28, pugnali 20, bastone −78 cioè lungo l'avambraccio); scia dei colpi (`Equip.Scia`).
  - **Effetti per potenziamento** (`Equip.LIVELLI`: +7 gelo, +9 fuoco, +12 tempesta, +15 leggenda): lama accesa,
    particelle, alone, luce, spirali; aura dell'armatura dal +9 o Epica (il cerchio di rune di allora non c'è più: note/armi-destrieri.md).
    Il proprio equipaggiamento arriva da `inv.eq` (`wu`, `wr`, `bu`, `br`), quello degli altri dalle info del server.
  - `piedi_dritti.gd` (`SkeletonModifier3D`): toglie ai piedi la rotazione verso l'esterno dopo l'animazione.
  - `effetti.gd` riscritto: mattoni `rune`, `crepe`, `spirale`, `bagliore`, `polvere`, `taglio`; colori resi saturi da
    `vivo()` (i colori pastello sommati diventavano bianchi: tenere basse le intensità additive); `_suprema` ha una regia
    per classe distesa su `waves × waveGap`.
  - Texture da codice in `shader/`: `comune.gdshaderinc` (rumore, celle, `rilievo` da derivate), `intonaco`, `legno`,
    `pietra`, `stoffa` (trama + orlo ricamato nel colore `trim` della classe), `metallo`, `pelle`; rilievo anche su tetti
    e terreno, fiorellini nell'erba.
  Visto a schermo: presa della spada da fermo e in corsa, spada +15 Leggendaria, scia, Lama del Tuono, Tempesta di Lame,
  Giudizio dei Tuoni, edifici e personaggio con le texture nuove; poi pugnali +9, arco +12 e bastone +7 in mano, Mille Ombre,
  Collera del Cielo, Drago Celeste (rifatto: era un disco bianco) e il cerchio di rune dell'armatura +15 Leggendaria.
  Non visti: le scintille dell'aura dell'armatura (dal +9), l'arco nel momento del tiro. Il ricamo a fasce della stoffa è
  stato tolto (sui capi aderenti faceva anelli): ora sono punti radi.
- **Mappa grande, icone e font** (richiesti dall'autore dopo la sua prova): `mappa_grande.gd` (tasto M: mondo dipinto dai
  dati del terreno, zone con livelli, villaggi, strade, Sentieri Lontani, posizione propria; fasce 1-8 / 8-16 / 16-25
  ricavate dai livelli dei mostri); `icone.gd` (`Icone.disegna(ci, id, rett, spento)`: icone delle tecniche e degli effetti
  disegnate da codice al posto dei kanji; gli oggetti tranne le pozioni hanno ancora il glifo); font in `godot/font/`
  (Tahoma libero di Wine, LGPL: l'autore voleva «il font di Metin 2», cioè Tahoma di Microsoft, non distribuibile),
  caricato come file da `impostazioni.gd` `_metti_font` (il tema non attraversa CanvasLayer/Node3D: viene dato al primo
  Control di ogni ramo). Una classe nuova (`class_name`) dà errori al primo avvio senza editor finché la cache delle
  classi non è rigenerata: rilanciare una volta. Visti a schermo: mappa nel mondo aperto, font, icone in barra e finestra
  Abilità. Non visti: mappa da dentro le mappe lontane, icone degli effetti attivi, trascinamento.
- **Icone degli oggetti e oggetti a terra riconoscibili** (richiesta dell'autore: «quando droppano gli oggetti che si capisca cosa
  sono, in piccolo»). `icone_oggetti.gd` (`IconeOggetti`): dal Blocco 41 le icone sono i ritratti delle cose scolpite (`note/effetti.md`); quelle disegnate da codice descritte qui sotto (stesso
  `Icone.Pennello` delle tecniche, niente kanji) restano per gli oggetti che nel foglio non ci sono ancora. `IconeOggetti.disegna(ci, id, rett, spento, rarita, potenziamento)` dentro un `_draw()`; `IconeOggetti.Vista`
  è il controllo pronto (id, rarità, `up`, `n`), `IconeOggetti.tooltip` la descrizione con l'icona grande, `IconeOggetti.texture` l'icona come
  texture (righe di chat). Il disegno si ricava dal TIPO, non da un elenco di id, quindi vale anche per gli oggetti nuovi: `weapon` → sagoma
  per `wt` (spada, pugnali incrociati, arco incoccato, guanto, bastone) e per `tier` 1-4 come in `forme_armi.gd` (ferro largo / sciabola con
  guardia a mezzaluna / giada con guardia cornuta e uncini / «Cento Gru» con ali; zanna / dentato / serpentino / eclissi; bambù / corno /
  airone / autunno con penne; bende / artigli / guanti della Tigre / guanti del Sole; salice / mezzaluna / anello / nubi); `body`, `head`,
  `feet` → corazza, elmo, calzari del `tier` (tunica / lamellare / giada / nubi, ecc.); `potion` (fiala del colore o tazza di tè), `scroll`,
  `book`, `seal`, `key`, `mod` (cote, rotolo con frecce, sigillo con freccia in su, scalpello), `gem` (sagoma per `gem`: rubino brillante,
  zaffiro esagonale, giada a disco forato, ambra ovale, onice ottagonale, perla; `grade` 0 = tre schegge, 1 = gemma, 2 = grande con alone e
  scintille, nel `color` dell'oggetto) e `material` (sagoma dalle parole dell'id/nome: zanna, pelle, benda, coccio, minerale, cristallo,
  essenza, osso, erba, lingotto, polvere; altrimenti sacchetto nel `color`). Id sconosciuti: runa generica. Fondo e cornice seguono la
  **rarità** (`IconeOggetti.rarita(id, voce)`: `r` dell'esemplare per l'equipaggiamento; per gli altri il `tier` o un valore dedotto dal prezzo),
  il «+N» del potenziamento sta in alto a sinistra. Usate in inventario, equipaggiamento, negozio (il fabbro usa l'inventario), barra rapida,
  trascinamento, tooltip (`Casella._make_custom_tooltip`), righe di chat del bottino e delle ricompense delle Prove (`hud.riga_chat_oggetto`;
  il server manda solo il nome dell'oggetto, l'id si ricava con `IconeOggetti.id_da_nome`). Gli effetti attivi e le tecniche restano in `icone.gd`.
  `oggetto_terra.gd` (`OggettoTerra`): l'entità di tipo «d». Dal Blocco 41 è la cosa vera posata a terra con la sua lanterna (`note/effetti.md`, «Il bottino a terra»); prima era un modellino che girava in una
  colonna di luce. L'etichetta col nome si vede solo da vicino (12 m, un po' di più per le rarità alte), col bersaglio o col puntatore sopra. Il messaggio `v` dei «drop» porta `it`, `n`, `up`, `r`, `own`, `op`.
  Prove: nel copione `butta id...` (getta una copia a terra, aspetta che sia nell'inventario), `raccogli`, `ricompense` (simula la riga delle
  ricompense di una Prova), `chiudi`, `reale N` (secondi veri), `aspetta_oggetto id`, `finche_oggetti N raggio`, `finche_vuoto raggio` e
  l'argomento `--attesa_comandi=N` (fotogrammi di attesa dopo ogni comando di chat, predefinito 3). Con la macchina sotto carico un fotogramma
  costa secondi e il server risponde dopo 2-3 fotogrammi, mentre gli oggetti buttati a terra durano solo 60 s: conviene aspettare le
  condizioni (`finche_*`) invece di contare i fotogrammi, e scattare subito. Corretto un errore che c'era già: `Entita.da_info` faceva
  `String(i.n)` con `n` intero (la quantità degli oggetti a terra) e l'entità non nasceva; ora `str()`.
  Visti a schermo: griglia di tutte le icone a 44 e 88 px e varianti di rarità, inventario, personaggio, negozio, oggetti a terra da vicino e
  da lontano. Non verificati: etichette degli oggetti con molti oggetti vicini, prestazioni con decine di oggetti, il tael a terra nel gioco
  (il server oggi non lo getta: è il bottino che va direttamente alla borsa), suoni all'ascolto.
- Da fare: corpi base originali con volto (il manichino resta il limite più evidente), edifici veri fatti in Blender, resa con Forward+ da guardare su PC con GPU, suoni veri al posto di quelli sintetici.
- Da fare: corpi base originali con volto (il manichino resta il limite più evidente), edifici veri fatti in Blender,
  modelli per scimmie e banditi, resa con Forward+ da guardare su PC con GPU, suoni veri al posto di quelli sintetici.

## Altri passi grafici in sospeso (client nel browser)
- Fatto: occlusione ambientale (GTAO, solo qualità Alta) e correzione colore finale (`GradeShader`) in `post.js`.
- Da fare: luce da HDRI vera; il bilanciamento `LUCE` va riguardato a vista insieme a GTAO e correzione colore.
- Fatto (`world3d.js`, `terrain.js`): ombra del sole agganciata alla visuale con scatto al texel e scostamenti in
  proporzione al texel (`OMBRA`); bilanciamento sole/cielo/rimbalzo del terreno (`LUCE`, suolo caldo nell'ambiente PMREM);
  rilievo da derivate sullo schermo (altezza nel canale alfa delle texture del terreno, pennellate e coppi degli edifici;
  spento in Bassa: `q.relief ?? q.composer`); nebbia atmosferica all'aperto = ramo `FogExp2` di three riscritto
  (quota + tinta verso il sole), la cripta resta con `Fog` lineare. Sole fisso: l'ambiente si calcola una volta sola.
- Scartati: ombre a cascata (CSM, troppi shader personalizzati da agganciare) e `PCFShadowMap` con raggio (penombra a gradini).
  Da verificare su PC con GPU e in gioco: tremolio del rilievo in movimento, resa a 1080p, cripta vera.
- Edifici più dettagliati (modelli importati o Blender), texture del mondo dipinte da strumenti AI.
