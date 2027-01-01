# Cielo, ore, meteo, luce della notte

## Blocco 1 (fatto): Forward+, giorno e notte, meteo per zona
- **Forward+** è il renderer del progetto (`godot/project.godot`; uniformi globali `notte` e `bagnato` in
  `[shader_globals]`). Nel container si prova col Vulkan software: `apt-get install -y mesa-vulkan-drivers`, poi
  `xvfb-run … godot --rendering-driver vulkan` (lo stesso fotogramma al secondo di prima). **Da sapere**: col motore
  nuovo il terreno veniva scuro e marrone (conversione piena da sRGB delle pile di texture) oppure slavato (nessuna):
  `terreno.gdshader` non usa `source_color` e applica `tono` = 1,45; le notti tarate sul vecchio motore venivano troppo
  chiare (`_meta_valori`: luce ×0,78, ambiente ×0,72, nebbia ×0,6). L'occlusione ambientale è accesa solo in qualità Alta.
  **Luci delle Prove**: il motore Compatibilità dava al più 8 luci a ogni mesh (e le stanze sono mesh fuse, grandi);
  Forward+ le dà tutte, e le sale venivano abbagliate: `Cripta.LUCE_PIENA` = 0,42 scala ogni lanterna (`_luce`), bagliore
  dell'ambiente 0,6 con soglia 1,2; le siepi del Giardino hanno meno luce propria (`prova_muro`, stile 2) e la sua
  tavolozza meno saturazione. Chi aggiunge luci altrove tenga conto che ora contano tutte.
- **Ora del giorno** (`shared/cielo.js`, `server/cielo.js` installato su World, `godot/script/cielo.gd`): la tiene il
  server, uguale per tutti; un giorno dura `CIELO.giornoMin` = 48 minuti veri, si parte alle 9. Alba 5-7, tramonto 18-20
  (`fattoreNotte`). Messaggio `cielo` { h, g: secondi veri per giorno (0 = ferma), m: { zona: tempo } } all'ingresso, a
  ogni cambio e ogni 20 s; il client fa avanzare l'ora da sé (`Cielo.ora()`, orologio vero). `Cielo.notte()` 0-1,
  `crepuscolo()`, `dir_sole()` (sorge a est alle 6, tramonta alle 19 passando a sud: alle 10 è il sole fisso di prima),
  `dir_luna()` (bassa sull'orizzonte, da est a ovest), `dir_luce()` (sole di giorno, luna di notte, mai radente).
- **Meteo per zona**: zone del cielo `piana` (sereno, nuvoloso, pioggia, temporale, nebbia), `altopiano` (anche neve e
  bufera), `borgo` (Borgo dell'Aurora: neve e bufera), `selva` (nebbia, pioggia, temporale), `distesa` (vento di sabbia,
  tempesta rossa), `arena` (pioggia di petali); cambia ogni 5-11 minuti secondo i pesi, ogni zona per conto suo. Nel
  client `Cielo.METEO` dice che cosa fa ogni tempo (nubi, nebbia, luce, pioggia, neve, sabbia, petali, vento, lampi,
  bagnato), i valori si inseguono in pochi secondi; particelle attorno a chi gioca (`_crea`: pioggia e sabbia a strisce
  allineate alla velocità, neve e petali a puntini), lampi col tuono (`Suoni` «tuono»), terreno bagnato (uniforme
  globale `bagnato`). **Da sapere**: con `turbulence_enabled` le particelle non si vedevano (tolta). È solo aspetto:
  nessun numero del gioco cambia.
  **Nello stile antico** (quello in cui si gioca) pioggia, neve, cenere, sabbia e petali non sono particelle: le fa `tempo_antico.gd` (`stile-antico.md`, «Il tempo che fa»). Quelle di `_crea` servono solo allo stile di prima (F8).
- **Colori** (`tenebra.gd`, che ora è «l'aria del mondo» e resta sempre accesa): `GIORNO[zona]` → `TAVOLOZZE[zona]`
  (la notte incantata di prima) secondo `Cielo.notte()`, poi il caldo dell'alba e del tramonto, poi il meteo (cielo
  coperto, nebbia, sabbia rossa, lampi). Di giorno la tinta della passata finale è spenta (`forza` 0) e resta solo un
  po' di colore e di nitidezza in più. Le mappe lontane prendono il giorno dal loro `tema`. Il cielo è la cupola di
  `tenebra_cielo.gdshader` a tutte le ore (sole con alone, nubi col lato in ombra, fascia calda all'orizzonte, stelle,
  luna/eclissi, galassia, aurora, `coperto`, `lampo`, `foschia`). Il terreno ha due pile di texture, giorno e notte, e
  sfuma dall'una all'altra con l'uniforme globale `notte` (`strati` / `strati_notte`; `Mondo.strati_da(nomi, di_notte)`).
  Funghi e cristalli si accendono di notte, le lucciole escono di notte col bel tempo, l'acqua vira al blu.
  Dentro le Prove del Sigillo niente cielo che cambia (quelle all'aperto hanno la loro notte e la luce della scena).
- **Impostazioni → Cielo** (`Impostazioni.stile`, salvato come `cielo`): 2 «Giorno e notte» (di base), 0 «Sempre
  giorno», 1 «Sempre notte» (la prova di stile di prima: solo qui valgono i completi scuri `<classe>_t`, il velo e gli
  occhi accesi, `Tenebra.scuro()`). Ora e tempo compaiono sotto il nome della zona («14:05 · Pioggia»).
- GM: `/ora 22`, `/ora ferma`, `/ora vai`, `/ora 22 ferma`, `/meteo tempo [zona | tutte]`, `/meteo auto`; per tutti
  `/ora` e `/meteo` dicono ora e tempo. Prove a schermo: argomento `--cielo_subito=1` (i cambi non sfumano), copione
  `stile 0|1|2`; le particelle lente (neve, petali) vogliono `attendi 7` per riempire l'aria. Filmati: `--cielo_giorno=14
  --cielo_ora=5` (un giorno in 14 secondi di gioco, da quell'ora: vale solo nel client). Copione: `vai_png ruolo`
  (teletrasporto GM accanto al PNG; per le Prove: `vai_png custode;prova key;chiudi;prova open giardino;finche_prova`).
- Prove: `node tools/prove/cielo.mjs [porta]` (29 verifiche: ore, tabelle, ingresso, comandi, chi non è GM, ora che
  avanza e tempo che cambia da sé con l'orologio accelerato).

## La «notte incantata» (terza stesura della prova di stile: ora è la notte del ciclo)
**Stato di allora: terza stesura, «notte incantata»** (le due prima, descritte più sotto, restano come storia).
L'autore ha mandato una ventina di immagini di spunto (bosco notturno con ponte di legno e selciato viola, cimitero
sotto una luna verde, torre in rovina fra i pini, giardino con edera, fiori viola e una fontana di luce, villaggio sulla
neve sotto l'aurora, lune e galassie enormi, eclissi rosse, funghi luminosi) e ha chiesto: «uno stile così, deve essere
originale ma con effetti ad alta risoluzione, texture in questo stile; usa questi spunti per dungeon, mappe e altro».
Se ne prende il genere (notte fiabesca a colori saturi), **niente luoghi o personaggi copiati**. Cosa vale ora:
- **Niente più pixel grossi né retinatura** (bocciati: «troppo low res»). `tenebra_post.gdshader` è nitido: rinforza i
  contorni delle texture (differenza con i quattro vicini, `nitidezza`), satura i colori veri (`colore` ≈ 1,5) e dà la
  tinta della notte ai soli grigi (peso `forza × (1 − saturazione)`): pietra, selciati e tronchi diventano blu-viola,
  erba, acqua, tetti e fiori restano del loro colore, più accesi. **Le luci restano quasi bianche** (vedi sotto).
- `tenebra_cielo.gdshader` (la sostanza in `cielo.gdshaderinc`, che serve anche allo specchio): stelle su due piani, nubi sottili, astro grande (`tipo` 1 luna con mari e
  alone nel suo colore, 0 eclissi con anello di fuoco; `grande` = raggio), `galassia` a spirale, `aurora` a cortine di
  tutti i colori, `guglie_forza`. Per zona (`TAVOLOZZE`): mondo aperto notte blu con luna chiara e galassia; Altopiano
  aurora; Selva luna verde; Distesa eclissi rossa su cielo viola; Arena luna magenta.
- Nel mondo (`_semina_funghi`, `tenebra_fungo.gdshader`, a zolle con `Mondo.sciame`): funghi luminosi ai piedi di un albero
  su tre, cespi fioriti accanto ai cespugli, cristalli accanto a una roccia su tre; `_crea_lucciole` (particelle attorno a
  chi gioca); `_acqua` rende l'acqua blu intenso. Nelle Prove `Tenebra.arreda_prova(cripta)` mette grappoli di funghi
  lungo i muri, nel colore dell'ala.
- Il velo sui personaggi ora è appena accennato (il contorno al neon stonava col nuovo stile); i completi modellati
  (`<classe>_t`) restano.
- Da fare: versione notturna delle texture delle mappe lontane e degli edifici, luoghi più ricchi (sono forme semplici
  da codice), il cielo con la luna anche a stile spento nel Giardino.

**Prova «retro PSX»: fatta e tolta.** L'autore aveva chiesto «un test grafico stile retro low poly e shader psx»
(pixel grossi a ~270 righe, colore a 15 bit con retinatura, vertici a scatti, modelli a pochi poligoni con i livelli di
dettaglio forzati, nebbia piatta); viste foto e video ha detto «eliminiamo questa ultima parte di test grafico e
torniamo al nostro lavoro dark fantasy». Il commit è stato annullato per intero (resta nella storia del ramo:
`087d36f`). **Non riproporlo**: la direzione è la «notte incantata» qui sopra.

L'autore ha mandato quattro immagini di riferimento (3D «d'altri tempi», pixel grossi, cieli viola e rossi con
l'eclissi, sagome nere, cristalli azzurri luminosi, neve blu) chiedendo di provare, in un altro ramo, a cambiare tutta
la grafica in quello stile: **se ne prende il genere, non si copiano personaggi o luoghi di altri giochi**.
Fatto senza toccare modelli e dati: cambia l'aria. `godot/script/tenebra.gd` (`Tenebra`, creato da `Gioco._ready`):
- **Seconda stesura** (l'autore, viste le foto della prima: «lo stile è quello ma anche con altri colori», «tieni i
  colori come li avevamo prima, fallo a tuo gusto, in quello stile ma anche i personaggi», «un po' troppo low res, un
  pelo meno»). La prima stesura ricolorava tutto in due toni per zona (viola e rosso, blu, verde acqua…) a circa 300
  righe: **non riproporla**. Ora i colori sono quelli del gioco, incupiti: la tavolozza della zona li vela soltanto.
- `TAVOLOZZE` per zona (ombra → mezzo → luce, cielo, nebbia, luci, `forza` ≈ 0,26, `soglia` del nero): `sangue` (mondo
  aperto: crepuscolo con l'eclissi), `borgo` (villaggi), `gelo` (Altopiano: freddo, luna), `selva`, `distesa`, `arena`,
  e per le Prove `cripta` / `forgia` (lì l'ambiente resta il loro). I valori si inseguono in un paio di secondi.
- `tenebra_post.gdshader` (ColorRect su un CanvasLayer a `layer = -1`: sopra il 3D, sotto l'interfaccia, che resta
  nitida): pixel appena ingranditi (450-500 righe), contrasto schiacciato verso il nero, velo della tavolozza,
  retinatura a scacchi con 22 livelli, bordi scuri.
- `tenebra_cielo.gdshader`: cupola che segue la visuale (non un `Sky`: così `TIME` non costa il ricalcolo della
  radianza), nubi a fasce, eclissi con corona o luna, guglie nere all'orizzonte. L'ambiente all'aperto è uno solo
  (`Tenebra.env`, sfondo a colore, luce d'ambiente a colore fisso, nebbia fitta colorata).
- **Da sapere**: le luci devono restare quasi bianche. Con sole e ambiente magenta l'erba verde diventava nera (un
  albedo verde non riflette il rosso): il colore lo dà la passata finale, non la luce.
- Schegge d'obelisco (`tenebra_cristallo.gdshader`): accanto a una roccia su tre; prima del 31 dicembre erano cristalli luminosi, e ce n'erano anche ai piedi degli alberi (`stile-antico.md`).
- Si accende e spegne da Impostazioni → «Stile dark fantasy (prova)» (`Impostazioni.stile`, 1 di base su questo ramo;
  `Gioco.cambia_stile()`), argomento `--stile=0|1`, comando del copione `stile 0|1`.
- Visto a schermo: villaggio, campagna, combattimento, Altopiano, in sella, Selva, Distesa, una Prova; confronto
  prima/dopo con `stile 0|1`. Non visto: Forward+, browser, prestazioni su un PC vero (la passata finale è leggera, la
  cupola è una sfera sola). Non toccati: interfaccia, modelli, schermata d'accesso, client nel browser.

## Blocco 18 (fatto): armi e destrieri che di notte si destano, i tre boss rimasti, terreno dipinto da capo
Le voci del questionario «armi con varianti notturne per i gradi alti», «destrieri con versioni spettrali al livello
massimo», «figure proprie per tutti i boss».
- **Le figure di notte** (`Tenebra._schiarisci_figure`, livello `FIGURE`): controluna personaggi, mostri e boss erano sagome nere e
  delle armature non restava niente. Una luce tenue color luna viene da sopra la spalla di chi guarda, un controluce più
  vivo ne disegna il contorno da dietro; toccano solo loro (il livello si dà a un'entità per fotogramma): terreno, case e
  nebbia non le vedono. Il lume del viandante sta un passo verso
  la visuale, non più sopra la testa. Le lucciole hanno un cuore piccolo e un alone, e sfumano vicino alla visuale.
- **Normali sul rovescio**: con `cull_disabled` Godot le gira già da sé; i nostri shader le giravano una seconda volta (stoffe,
  metalli, capelli, talismani e tetti illuminati al contrario visti da dietro o dal rovescio). Tolto.
- **Luce calda nella notte**: le lanterne non lasciavano pozze di luce, e i banchi con chi vende erano sagome nere. Tre cose insieme:
  la passata finale non dà più la tinta della notte a ciò che è illuminato da un fuoco (`tiene_caldo` in `tenebra_post`, solo
  all'aperto); il terreno, che di notte è dipinto di blu, sotto una luce calda torna del suo colore (`light()` in
  `terreno.gdshader`: le formule del motore più `di_lume`); luci vere più forti e dove servono (`Edifici.luce_notte`: sotto il telo
  di ogni banco, su tutte le lanterne di pietra, sotto i fili di lanterne di carta con `filo_lanterne(…, luci)`, stele, fontana).
  Nel braciere della Fenice arde un fuoco vero (`Fuoco`, prima cinque coni gialli) e si sente.
  **Da sapere**: il colore di una luce si scrive come quello di una foto, ma il motore lo legge in luce vera: l'arancio di una
  lanterna diventa quasi rosso e chi sta dietro un banco sembrava una carota. `luce_notte` lo schiarisce da sé; chi mette una
  luce calda sopra una figura parta da un colore chiaro (1,0 0,8 0,6), non dall'arancio della fiamma.
- **Foto senza interfaccia**: comando del copione `interfaccia 0|1`.
- **Aria della notte**: i banchi di nebbia bassa si diradano verso l'alto (`nebbia_bassa.gdshader`: finivano con una riga dritta) e
  la nebbia lontana prende il colore del cielo basso (`tenebra.gd`): i monti in fondo erano un muro nero.
- **Acqua di notte** (`acqua.gdshader`; nello stile antico la sostituisce `antico_lago`, che rovescia il cielo intero: `stile-antico.md`, «L'acqua ferma»): il largo era un buco nero; ora ha un blu suo, più vivo sul fianco delle onde. **Da sapere**:
  la passata finale satura di una volta e mezzo: un blu di notte senza un po' di verde diventa nero, uno troppo vivo elettrico.
- **Non verificati**: prestazioni su un PC vero, le mappe lontane coi materiali nuovi del mondo aperto (i loro, muschio, arenaria,
  argilla e ghiaia, sono ancora quelli di prima), i tre boss nelle loro Prove, i destrieri di notte in un gruppo.

## Blocco 24: i monti dipinti nel cielo e lo specchio del Lago
- **Il cielo sta in un file solo da includere** (`shader/cielo.gdshaderinc`: uniformi, funzioni e `cielo(direzione)`); `tenebra_cielo.gdshader` lo disegna, `specchio.gdshader`
  lo riflette con gli stessi valori (`Tenebra.copia_cielo(materiale)`, otto volte al secondo, i lampi a ogni fotogramma). Un'aggiunta al cielo si vede da sé anche nell'acqua.
- **Tre file di monti velati** (nello stile antico dal 1° gennaio sono **dipinti**, `tools/antico/monti.py`: si legge in `stile-antico.md`, «Gli orizzonti»; quello che segue vale per lo stile di prima) all'orizzonte (`monti`, `monti_forma`: 0 steli, 1 tavolati, 2 creste, 3 nevi; `Tenebra.MONTI` dice quale mappa ha che cosa). I tavolati hanno
  una formula loro (`tavolati`: cornice di roccia dura che sporge, spalla, canaloni, pietrisco, il colore dell'arenaria): coi fianchi a squadra e le righe dritte, dietro a quelli
  scolpiti, parevano lastre di vetro. Le
  guglie restano solo nelle Vestigia e nei regni, e non sono più aghi neri: torri a gradoni con la cima rotta, velate dall'aria, con qualche finestra ancora accesa.
- **Lo specchio del Lago**: il raggio riflesso cammina sopra una mappa delle altezze di tutto quello che sta sul lago (`_sagome` in `lago.gd`: terra, rocce, alberi,
  portali, sala) più otto ellissoidi per le isole sospese; dove colpisce prende il colore da quello che si vede sullo schermo, se c'è, sennò una sagoma scura. Niente texture di
  profondità (nel container vale zero). Con la qualità più bassa (`intero` = 0) resta la versione semplice di prima. Nello stile antico lo fa `antico_specchio.gdshader`, con la stessa strada del raggio.
- **Le luci vicino all'acqua**: `light_specular = 0`, sennò nello specchio si vede la lampadina.
- **I lumi**: la passata finale del Lago porta al bianco freddo tutto quello che è molto chiaro. Finestre e lanterne lì vanno sature e non forti (1,0 0,68 0,34 a 1,9).
- **Le notti sfumano** (`chiaro_di_luna`): la corona dell'astro era stretta e, a trenta gradi dalla luna, il cielo diventava nero quasi di colpo, perché la passata
  finale porta a zero tutto ciò che sta sotto un ottavo di luce (0,086 a schermo). Ora c'è un alone largo che si spegne passando per il colore della zona, e dalla parte
  opposta resta il colore della sua notte (0,085). Regola: di notte ciò che è lontano o scuro va **alzato sopra quella soglia**, sennò non è scuro, è un buco.
  Prende anche i monti dipinti, le guglie e le nubi (che lontano dalla luna erano fumo nero).
- **Le stelle** sono molte fioche e poche vive, azzurre e qualcuna d'oro, le più grandi con l'alone: tutte uguali sembravano polvere sullo schermo.
- La galassia è disegnata solo nella sua metà di cielo: il confine va sfumato (`smoothstep`, non `step`), sennò di notte si vede una riga dritta.
- I **monti dipinti dietro alla nebbia** uscivano più neri delle rocce vere che avevano davanti: `foschia` dev'essere il colore che la nebbia ha *adesso*
  (`Tenebra` lo calcola una volta, per la nebbia e per il cielo), non quello scritto nella zona.
- `prova_mappa --aria=sangue|gelo|aurora…`: il cielo e la nebbia di un'altra zona sopra una mappa qualunque («sangue» sono i tre regni).
- **Un disegno del cielo che gira tutt'attorno non si legge con l'angolo** (`atan`): a ovest, dove da +180 gradi si passa a -180, resta una riga dritta dall'orizzonte allo zenit (l'aurora l'ha avuta fino al 24
  dicembre). I rumori si leggono su un cerchio (`giro` in `cielo.gdshaderinc`, `verso` per i monti); nei seni e coseni l'angolo va moltiplicato per un numero intero di giri.

## Le nubi dipinte (1 gennaio)
Nello stile antico le nubi non si calcolano più, si leggono da due quadri (`tools/effetti/nubi.py`, `nubi_antiche.gdshaderinc`): come sono fatti e perché sta in `stile-antico.md`. Ore, meteo e tinte restano quelli di `Tenebra`, che ora passa anche un colore
del crepuscolo alle nubi e scalda la nebbia volumetrica. Per vedere il cielo da solo: `prova_mappa --viste=…` col bersaglio in alto.
