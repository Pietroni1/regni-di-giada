# Corpi, armature, stoffe, volti

> **Dal 26 dicembre** chi gioca, le guardie e i banditi portano le armature antiche (`note/stile-antico.md`, «Armi, armature e classi»; `tools/blender/antiche.py`, `antiche.gd`). I completi raccontati qui sotto restano nei corpi per le PNG donne (`dama_*`) e come riserva.

Come sono fatti i personaggi e che cosa indossano. L'aspetto scelto da chi gioca (volti, capelli, capi visti da vicino) sta in `note/aspetto.md`.

## Modelli ad alta definizione (in corso)
Piano concordato: l'autore genera 8 personaggi (4 uomini, 4 donne) con un servizio da immagine a 3D, li rigga su
**Mixamo** e li carica in `modelli/mixamo/` (personaggi `With Skin` in T-pose; animazioni una volta sola `Without Skin`,
30 fps, `In Place` per camminata/corsa) con nomi: fermo, camminata, corsa, spada_1..3, pugnali, pugni, calcio, arco,
magia, colpito, morte, sella.
Fatto: `tools/blender/importa_mixamo.py` converte la cartella intera (istruzioni in `modelli/mixamo/LEGGIMI.md`):
- le ossa `mixamorig:*` prendono i nomi del gioco (`hips`, `spine`, `spine_1`, `chest`, `hand_R`, dita `hand_L_index1`...),
  così armi, cappelli e divisione parte alta/bassa funzionano senza casi speciali nel client;
- animazioni in un solo `mixamo_anim.glb` (tracce NLA), personaggi senza animazioni in `NOME.glb` (Draco, WebP);
- `skinned.js` (`retarget`, `withAliases`) applica le animazioni condivise: solo rotazioni + bacino riscalato, camminata e
  corsa sul posto, nomi mancanti sostituiti, attacchi accelerati a ~0,8 s (`quickAttacks`).
Le 14 animazioni sono già scaricate in `modelli/mixamo/*.fbx` e convertite in `client/assets/modelli/mixamo_anim.glb`.
Provato in gioco con il personaggio predefinito di Mixamo (fermo, corsa, spada: bene; non lasciato nel progetto).
Da verificare con gli 8 personaggi veri: pose a riposo diverse, posa `sella` sul cavallo (è una seduta su sedia),
orientamento della spada da fermo, `morte` che arretra di un paio di metri.
Nel browser integrato i download restano `.tmp` in Download: sono FBX completi, basta rinominarli.
Da fare: assegnazione in `client/assets/modelli/indice.json` (manca la scelta uomo/donna per classe), KTX2,
livelli di dettaglio, varianti (colori, proporzioni, accessori).

## Aspetto dall'equipaggiamento (prototipo)
Obiettivo dell'autore: aspetto alla WoW, cioè corpo base + capi separati che cambiano con l'equipaggiamento.
- I personaggi `base_*.fbx` in `modelli/mixamo/` sono corpi base: `importa_mixamo.py` (`crea_capi`) ricava dal corpo dei
  gusci già pesati sulle ossa (`capo_pantaloni`, `capo_veste`, `capo_stivali`, `capo_bracciali`, `capo_armatura`).
- `tools/blender/armature.py` costruisce le armature per grado (tabella `GRADI`: tunica, lamellare, giada, nubi) in stile
  lamellare orientale: corazza a file di piastre, spallacci a pannello con calotta, scarselle, bracciali, schinieri,
  fascia, collare, medaglione, aureola. Tre oggetti per grado: `capo_<grado>__piastre|bordo|stoffa`.
  Per rifare un solo corpo senza le animazioni: `--solo base_uomo`.
  Nello stesso file: `ELMI` (cappello di paglia, elmo di bronzo, cornuto, del drago: calotta, paranuca a lamelle,
  visiera, corna, cresta) e `CALZARI` (sandali, stivali di cuoio, del vento, di nuvola: gambale, anello, alette).
  Elmi e calzari si chiamano come l'id dell'oggetto (`capo_elmo_drago__piastre`), così `wear[info.h] = true` basta.
- `skinned.js` accende le mesh `capo_<capo>[__<parte>]` presenti in `o.wear` (valore: colore, `true` o `{ parte: colore }`);
  `buildPlayerModel` (`models.js`) decide `wear`: veste e pantaloni dai colori della classe, armatura dal grado del pezzo
  `body` (fascia nel colore del regno), stivali dal pezzo `feet` (il server ora manda anche `f` nelle info del giocatore).
- In `indice.json` una classe può avere un elenco di modelli (`["base_uomo", "base_donna"]`): per ora sceglie in base
  al sesso scelto alla creazione (salvato dal server).
- **Corpi base originali (fatti)**: `base_uomo` / `base_donna` non sono più i manichini di Mixamo. `tools/blender/corpo_base.py`
  li genera dalla mesh e dalle forme di **MakeHuman** (CC0) secondo i parametri in `modelli/corpi/*.json` (sesso, muscoli,
  peso, etnia, forme di dettaglio: istruzioni in `modelli/corpi/LEGGIMI.md`), riporta giunti e pesi di MakeHuman sulle ossa
  di Mixamo, porta gli arti nella posa a T dello scheletro (`modelli/scheletri/manichino_*.fbx`, solo come scheletro) e
  salva `modelli/mixamo/base_*.blend`, che `importa_mixamo.py` tratta come un personaggio (capi e armature come prima).
  Aggiunge la seconda UV `Viso` (pelle: x labbra, y sopracciglia; occhi: coordinate sul bulbo → `occhio.gdshader`),
  la chioma `capo_capelli` dal cuoio capelluto e le misure del cranio (`indice.json` → `testa`), usate da `metti_testa`.
  Nel container: `pip install bpy` (Blender come modulo Python) e i dati di MakeHuman con `git clone --sparse`; dopo aver
  cambiato un `.glb` serve `godot --headless --path godot --import` (senza, Godot usa la copia importata vecchia).
  Visti a schermo nel client Godot: uomo e donna, viso, chioma, vesti, spada e bastone in mano, posa da fermi.
  **Gusto dell'autore** (dopo aver visto la prima versione, orientale e snella: non gli è piaciuta): niente lineamenti
  orientali marcati (al più qualche tratto), fisici forti e muscolosi «da eroe», uomo e donna belli. I parametri attuali
  vanno in quella direzione (etnia 0,8 caucasica / 0,2 asiatica, muscoli al massimo, torso a V, spalle larghe, mascella
  forte; donna atletica a clessidra con `seno` e `tonicita`).
  Schiena e collo vanno allineati allo scheletro (`FIGLIO` in `corpo_base.py`, testa esclusa): con la postura rilassata
  di MakeHuman i personaggi stavano ingobbiti (l'autore l'ha notato subito). Proporzioni «da eroe»: gambe più lunghe,
  testa più piccola. L'autore cita i personaggi di Metin 2 come riferimento di stile (portamento e fisico), non da copiare.
  L'autore ha poi mandato due schermate del guerriero di Metin 2 chiedendo «simile a questo» (la versione realistica
  non gli piaceva per niente): **non si copia quel personaggio**, se ne prende il genere. Fatto: voce `stile` nei
  parametri (`corpo_base.py`: spalle, torace, vita, collo, testa, braccia, avambracci, mani, cosce, polpacci, piedi —
  scalature con i pesi delle ossa), ombre fra i muscoli nel colore dei vertici (`Col`, usato da `pelle.gdshader`), pelle
  abbronzata, `veste` senza maniche, `pantaloni` larghi raccolti sotto il ginocchio, capi nuovi `bracciali` e `gambali`
  (`crea_capi`, con orli lisciati), chioma a ciuffi.
  Da migliorare: attaccatura dei capelli seghettata, pelle uniforme (nessuna texture, muscoli poco leggibili sotto le
  vesti aderenti), scollo della veste seghettato, stili di capelli diversi. Il client nel browser non è stato riprovato
  con i corpi nuovi.
- **Corpi base attuali: modelli di terzi CC0** (decisione dell'autore dopo aver bocciato tutte le versioni generate da
  codice: «trovane di buoni online e usiamo quelli come base»). `modelli/eroi/` contiene i corpi «Superhero» uomo e donna,
  le capigliature e la Universal Animation Library di **Quaternius** (CC0, nota in `modelli/eroi/LEGGIMI.md`; presi da una
  copia su GitHub perché il sito dell'autore non è raggiungibile dal container). `tools/blender/importa_eroi.py` rinomina
  le ossa (stile Unreal → nomi del gioco), sceglie le animazioni (tabella `ANIMAZIONI`: fermo, guardia, camminata, corsa,
  spada_1..3, pugni, calcio, arco, magia, colpito, morte, sella…) in `eroe_anim.glb`, lega le capigliature alla testa
  (`capo_capelli_corti|crocchia|lunghi|rasati__N`, `capo_barba`) e ricostruisce capi e armature con le funzioni di
  `importa_mixamo.py`. In `indice.json`: `"dipinto": true` (il corpo tiene le sue texture; niente `pelle.gdshader` né
  `PiediDritti`), `"anim": "eroe_anim.glb"` (`_libreria_umani` legge il file dall'indice; con l'osso `root` il movimento
  del bacino resta intero). `metti_testa` accende la capigliatura dello stile e la tinge insieme alle sopracciglia.
  I corpi generati con MakeHuman (`corpo_base.py`, `modelli/corpi/`) restano come strumento ma non sono più usati.
  **Dal Blocco 22 (24 dicembre) in `eroe_anim.glb` restano di Quaternius solo fermo, camminata, corsa, colpito, morte e sella**:
  guardie e attacchi sono i nostri, calcolati da `tools/gesti/` (`note/gesti.md`). Se si rilancia `importa_eroi.py`, che riscrive il file con le
  animazioni di prima, dopo si rilancia `python3 tools/gesti/genera.py`.
  Le vesti di prima (gusci ricavati dal corpo) restano nel `.glb` solo per il client nel browser.
- **Completi per classe e grado (fatto, client Godot)** — richiesta dell'autore: «rifacciamo le armature, mantieni gli
  effetti, sempre più epiche col livello, una particolarità per classe». `tools/blender/completi.py` (chiamato da
  `importa_eroi.py`, ~40 s per tutto) costruisce su entrambi i corpi `capo_<classe>_base__<parte>` (vesti di sotto, sempre
  indossate) e `capo_<classe>_<g>__<parte>` con g = 0 (senza armatura) … 4 (grado `tier` del pezzo `body`).
  Strumenti (classe `Sarto`): `guscio` (pelle ritagliata su una linea esatta campo = 0 → orli puliti, gonfiata, lisciata,
  ridotta al 40%), `busto`/`arto` (anelli campionati con raggi dall'interno, rientri riempiti, file di lamelle a gradino),
  `falde` (pannelli appesi in vita, pesi bacino → coscia), `spallaccio`, `striscia` (cinghie, stole, colletti), `tubo`,
  `sfera`, `gemma`, `borchia`, `lama`, `aureola`, `mantello`. Pesi: punto del corpo più vicino; pezzi duri pesi rigidi.
  Parti: `stoffa` (robe), `stoffa2` (pants), `fascia` (trim), `regno` (colore del regno), `cuoio`, `piastre`, `lamelle`
  (giunture disegnate da `metallo.gdshader`, parametro `lamelle`), `bordo`, `grani`, `gemma` (`gemma.gdshader`, luce
  bassa che pulsa), `carta`. Le UV non arrivano nel glTF (nessuna texture): gli shader usano le coordinate del modello.
  Identità: **Lama** veste incrociata senza maniche → cuoio → lamelle laccate rosse → acciaio con specchio sul petto e
  gorgiera → nero e oro con ali sugli spallacci, gemme e mantello del regno; **Ombra** aderente scuro, sciarpa rossa,
  gilet di cuoio, un solo spallaccio (sinistro), cinghie a croce con lame da lancio, poi lame sugli avambracci, code della
  sciarpa, borse; al 4 mezza maschera e ventaglio di lame sulla schiena; **Monaco** busto nudo (la donna ha una fascia al
  petto, `donna=True`), pantaloni larghi con fasce, grani grossi, tracolla, cordone con nappe, bracciali e cavigliere
  d'oro, spallaccio d'oro e giada, al 4 anelli fluttuanti dietro la schiena; **Mistico** veste lunga a 8 falde con spacchi,
  maniche a campana, colletto alto, stola con talismani, mantellina del regno, spallacci di giada, al 4 aureola dietro la
  testa, talismani sospesi e seconda falda.
  Client: `Entita.completo(classe, grado, colori)` sceglie i capi; `_giocatore` (colori del `look` + regno), PNG
  (abitanti `lama_0`, guardie `lama_2`, araldo `lama_3`, maestri/guide/erboriste veste del Mistico) e mostri umani
  (banditi `ombra_0/1`, generale e custode `lama_4`, terracotta `lama_2` d'argilla) li usano se il modello li ha
  (`Entita.ha_completi`), altrimenti i capi di prima. Effetti `Equip.aura_armatura`/`cerchio_rune` invariati.
  Prove: `godot --path godot res://scene/vetrina.tscn -- --classe=lama --sesso=m --posa=fermo|corsa|attacco
  [--gradi=0,1,2,3,4] [--yaw=3.14] --foto=x.png` (vetrina senza server, con `--fixed-fps 30`); copione: comando `togli body`,
  `usa` prende la copia più potenziata. Nota: nel copione `/level` fa ripartire il copione (si rientra in gioco).
  Corretto: `Hair_SimpleParted` portava una sfera d'aiuto di 2 m (`capo_capelli_corti__2`), ora scartata.
  Dimensioni: `base_uomo.glb` ~10 MB, `base_donna.glb` ~11 MB (i capi vecchi per il browser ne pesano ~1).
  Visti a schermo (vetrina Godot e anteprime Blender): tutte le classi, gradi 0-4, uomo e donna, davanti e dietro; corsa e
  attacco col grado 4. Nel gioco vero (server, copione) visto solo la Lama. **Non verificati**: le altre animazioni
  (morte, sella, arco), elmi e calzari sopra i completi, PNG e mostri con i completi, resa con Forward+.
  Difetti noti: le chiome lunghe dell'uomo (Mistico) sono quelle del pacchetto (calvizie in cima).
- **Completi più ricchi (fatto)** — richiesta dell'autore: «più alta qualità e molti più dettagli, ognuno per classe»
  (le sagome gli piacevano: arricchite, non cambiate). Tre strumenti nuovi in `completi.py`, letti dagli shader:
  - seconda UV `Orlo` (TEXCOORD_1 → `UV2` in Godot): x = metri lungo l'orlo, y = metri dall'orlo. **Il glTF capovolge
    la v e Godot no**: negli shader `d = 1.0 - UV2.y` (vale anche per `UV`, vedi `carta.gdshader`). `griglia(orli=…)`:
    `'bordi'`, `'nastro'` (cinghie, stole), `'file0'`/`'file1'` (file di piastre: ogni fila ha il suo orlo, x della fila
    presa dall'orlo così le giunture vengono dritte), `None`; `guscio` la calcola dagli orli ritagliati (`_uv_orlo`);
  - occlusione dipinta nel colore dei vertici `Occl` (COLOR_0; `_occlusione`: 9 raggi entro 8 cm contro corpo, vesti di
    sotto e capo stesso): incavi e parti sotto le piastre più scuri. Il materiale la usa (nodo Color Attribute) sennò
    l'esportatore non la scrive;
  - spessore solo come bordino lungo gli orli (`_solido`, niente seconda pelle): metà dei triangoli di prima.
  Shader: `ornati.gdshaderinc` (motivo per classe lungo gli orli: Lama onde e nuvole, Ombra denti di sega, Monaco grani,
  Mistico rombi ricamati; `Personaggio.MOTIVI`), `metallo` (orlo consumato, doppio filetto, ribattini a cupola ogni
  4,5 cm, fascia incisa, martellatura, patina negli incavi; lamelle laccate con giunture, smusso, tinta per piastrina e
  allacciature nel colore del regno; `oro` per il riflesso caldo, `grani` per i solchi dei grani), `stoffa` (fascia
  ricamata lungo gli orli nel colore delle finiture, d'oro sulle finiture e sul regno; cuciture sul cuoio; `ritorto`
  per i cordoni, `frange` per le nappe, `piume`), `carta` (talismani con segni d'inchiostro inventati e sigillo rosso).
  Parti nuove in `personaggio.gd`: `cordone` e `nappa` (seta nel colore del regno), `piume`, `carta`.
  Pezzi nuovi (pochi triangoli): `fila_borchie`, `cordone`, `nodo` (nodo ornamentale a quattro asole), `fibbia`, `placca`
  (giada intagliata), `fodero`, `borsa`, `spirale` (fasce avvolte), `sonaglio`, `anellino`, `emblema_nuvola`, `denti`,
  `piume`, `sottoveste` (stoffa che spunta sotto le scarselle). Per classe: **Lama** teste di chiodo su cintura e
  cinturone, cordone annodato (0), file di chiodi e cinghie con fibbie sul petto (1), emblema della nuvola e cordoni a V
  con nodo e nappa (2), corona di chiodi attorno allo specchio, nuvole d'oro, cordoni (3), catenella d'oro e nappe al
  cinturone (4), sottoveste dal 2; **Ombra** fibbia, cinghie sulla coscia con pugnale nel fodero (0; due dal 2), fibbie
  sulle bandoliere, tasca (1), tasche, denti di sega sullo spallaccio (2), penne scure sulla spalla (3-4); **Monaco**
  fasce a spirale, cordone ritorto con anelli d'oro e sonagli, cavigliere coi sonagli e giro di grani al polso (2),
  anelli appesi allo spallaccio (3) e all'aureola (4); **Mistico** cordone e nodo con nappa in vita, nodi sulla stola,
  placche di giada sopra i talismani (2), pendente di giada (2), placche e nappe alla fascia (3-4).
  Triangoli per completo indossato (base + grado, uomo): Lama 3,9k / 6,4k / 8,9k / 10,5k / 11,8k (gradi 0-4), Ombra
  4,7k / 7,0k / 9,6k / 10,6k / 12,4k, Monaco 4,1k / 4,7k / 6,6k / 8,1k / 9,8k, Mistico 5,6k / 6,4k / 8,6k / 9,8k /
  12,0k (prima, con meno dettagli: grado 4 fra 12,9k e 15,3k). `base_uomo.glb` 11,0 MB, `base_donna.glb` 11,8 MB.
  Corretti: righe verticali sui pantaloni (erano le pieghe a seno dello shader; da vicino resta qualche filo scuro
  appena visibile lungo le vecchie cuciture della pelle), top dipinto ai lati della fascia della Monaca
  (fascia più larga e più alta), falde rigide (`falde`: pesi a curva morbida, i pannelli davanti e dietro divisi fra le
  due cosce secondo il lato; Mistico `coscia` 0,55). Vetrina: `--zoom=3 --mira=1.4 --fuoco=2` per i primi piani.
  Non verificati: gioco col server, Forward+, animazioni diverse da fermo/corsa, PNG e mostri con i completi nuovi.
- **Copricapi per classe** (l'autore: «gli elmi più piccoli e più a tema con la classe»): `copricapo()` e `Testa` in
  `tools/blender/completi.py` → `capo_<classe>_e<g>` (g = `tier` 1-4 del pezzo `head`), misurati sul cranio con i capelli
  corti. Lama: fascia con placca → frontale di ferro → frontale con mezzaluna e guanciali → corona da guerra nera e oro;
  Ombra: bandana → maschera di stoffa → placca dentata → diadema scuro con una lama di lato e penne; Monaco: corda
  annodata → giro di grani → cerchio d'oro con disco di giada → cerchio doppio con fiamma e sonagli; Mistico: nastro con
  talismano → fermacapelli con spillone → diadema di giada con pendenti → coroncina con stella. `entita.gd` li sceglie
  dalla classe e dal grado (i vecchi elmi restano per PNG, mostri e browser). Vetrina: `--elmo=1` (o `vecchio`),
  `--passo=0.72`. Visti in vetrina: tutte le classi, uomo e donna, davanti e dietro. Non visti: in gioco, con le
  capigliature lunghe (sotto il copricapo si mettono i capelli corti), in corsa.
- **La gente del villaggio** (31 dicembre, con lo stile antico): `tools/blender/gente.py -- uomo|donna` (3 e 6 s) → `godot/modelli/gente_uomo.glb` e `gente_donna.glb`, dieci vestiti, uno per mestiere, e **si capisce
  chi è dalla sagoma**: `armi` il grembiule di cuoio coi coltelli, `fabbro` a braccia nude col grembiule fino ai piedi e il martello, `stalliere` la corda a tracolla e i ferri di cavallo, `erbe` la gerla piena, `scriba`
  la veste rossa col rotolo, `cassa` le chiavi e la borsa, `via` lo zaino da viandante, `banditrice` il tamburo, `vedova` il nero e le catene, `sarta` spilli e forbici. Li appende allo scheletro `antiche.gd`
  (`gente_*`), li sceglie `SU_MISURA` in `entita.gd` (`g` il vestito; `ca`, `ba`, `ti` taglio, barba e tinta per regno: l'armaiolo della Tigre non è quello della Fenice). Il panno è `PANNO`, dello stesso colore dei teli.
  Hanno preso il posto degli abiti a spacco qui sotto, che accanto ai mattoni stonavano: le donne restano belle, con busto e corsetto, ma vestite da chi lavora.
  **Regole del sarto**: un capo, un colore per ogni nome di parte; `S.guscio` sulle mani le fa esplodere, si usa `guanto`; lo smanicato lascia un buco nero sotto l'ascella → `maniche=-0.55`; i calzoni nello stivale con
  `infilati`; una catena appesa cade dritta.
- **PNG donne, chioma lunga e busto** (com'era prima; restano la chioma e il busto) (l'autore: «fammi i personaggi PNG donne più provocanti», poi «la fronte è troppo
  alta e il taglio di capelli fa cagare, falla con i capelli lunghi e con seno più pronunciato», poi «il caschetto comunque
  mi piaceva»). Prima c'era una sola donna (Nonna Lin). Ora sono donne: **Dama Lin** (speziale, ruolo `erbe`), **Scrivana
  Mei** (`scrivano`), **Cassiera Zhou** (`magazziniere`), la **Viandante Lu** (`guida`) e una guardia su due (id pari); i
  testi che li nominano sono stati volti al femminile. Abiti solo sul corpo femminile, `dama(S, g)` in
  `tools/blender/completi.py` → `capo_dama_0|1|2`: 0 abito a spacco (tubino senza spalline, schiena nuda, apertura a goccia
  sul ventre, due teli lunghi davanti e dietro con le gambe scoperte ai lati, fusciacca del regno), 1 danzatrice (fascia
  al petto, ventre nudo, cinta d'oro bassa con due veli, cavigliere, sonagli), 2 guerriera (corpetto di lamelle laccate,
  ventre nudo, uno spallaccio, gonnellino corto di lamelle, schinieri). Il corpo ha dipinti una fascia grigia al petto e
  uno slip: gli abiti li coprono (`z_seno`, `z_slip`). Scelta in `entita.gd` (tipo «n»). Vetrina: `--classe=dama
  --gradi=0,1,2 --sesso=f [--capelli=chioma|long]`.
  **Capigliature**: `"long"` = il caschetto del pacchetto (**all'autore piace: va tenuto**), `"chioma"` = chioma lunga
  fino a metà schiena con frangia che abbassa l'attaccatura, costruita da `chioma(S, T)` (`capo_capelli_chioma__ciocche`:
  calotta, due strati di ciocche sulla schiena, due ciocche davanti fino alla clavicola, frangia; pesi dal corpo, niente
  fisica). Le PNG donne alternano le due. Il ciuffo corto (`short`) sulle donne non gli piace.
  **Busto**: `gonfia_seno` in `importa_eroi.py` accentua il seno di `base_donna` (vale per TUTTE le donne, giocatrici
  comprese); le normali importate si ricalcolano. Per non far bucare le vesti dal corpo, `guscio` dopo la riduzione
  riporta fuori le facce finite sotto la pelle (dal lato della veste e dal lato dei vertici del corpo): la correzione
  tocca anche le vesti maschili (stessa forma, `base_uomo.glb` rigenerato). `base_donna.glb` 14,4 MB.
  Visti in vetrina: i tre abiti davanti e dietro con chioma e con caschetto, Lama donna gradi 0/2/4; in gioco gli abiti
  su Scrivana e Cassiera da lontano. **Non visti**: da vicino in gioco, la chioma in corsa e con i copricapi (sotto i
  copricapi si mettono i capelli corti), Mistica e Monaca col busto nuovo, le vesti maschili dopo la correzione.
- Da fare: capelli e volti, nascondere il corpo sotto i capi. Dopo: l'autore vuole lavorare sul sistema di combattimento.
- Proporzioni: `"spalle": 1.22` nella voce del modello in `indice.json` allontana le braccia dal busto (`skinned.js`).
- In corsa `SkinAnim.straightFeet` raddrizza i piedi (la corsa scelta li ruota verso l'esterno).
- L'autore vuole animazioni ed effetti "epici/possenti": armi +15 con alone, cerchio di rune, spirali e scariche
  (`gear-fx.js`, livello `legend`).
- Per tornare ai personaggi di prima: svuotare `"classi"` in `client/assets/modelli/indice.json`.
- Server di prova per il browser integrato: `.claude/launch.json` (porta 3999, database in `%TEMP%`).

## Blocco 14 (fatto): armature a cinque gradi nello stile nuovo, tutte le classi — ora in gioco
La decisione era «cinque gradi di armatura per classe, come i completi di oggi, nello stile nuovo». Fatta prima la
Lama da sola come bozza; l'autore: «ci sta, per ora va bene così, continuiamo». Poi le altre tre classi.
- **L'idea comune**: fantasia da fiaba con impronta mista, **stivali veri** (niente piedi nudi), la **stoffa nel colore
  del regno che cresce col grado** (drappo, sopravveste, mantello) e il cupo solo in cima (mantello a brandelli al 4).
- **Lama rifatta** (`tools/blender/completi.py`, `nuovo(S, T, 'lama', g)` → `capo_lama_n0` … `n4`, sopra `lama_base`):
  meno lamellare laccato, più cavaliere. 0 **viandante** (mantellina lacera sulla schiena, sciarpa, tracolla, borsa,
  stivali di cuoio) → 1 **scudiero** (gambesone con le maniche, pettorale di cuoio, un solo spallaccio d'acciaio,
  sopravveste corta) → 2 **cavaliere** (piastre d'acciaio chiaro a poche file larghe, due spallacci, gorgiera bassa,
  scarselle, schinieri, scarpe di ferro, cordoni) → 3 **campione** (acciaio azzurrato e oro, spallaccio sinistro più
  grande, pietra accesa sul petto in una corona di borchie, mantello del regno) → 4 **signore della guerra** (piastre
  nere e oro, lame sugli spallacci, aureola di lame dietro le spalle, mantello lungo a brandelli, pietre accese).
- **Ombra, Monaco, Mistico: le sagome di oggi restano** (erano già le loro, e all'autore piacevano) e lo stile nuovo ci
  mette sopra **un capo in più per grado**, `capo_<classe>_x0` … `x4` (`aggiunte_nuove`), da indossare INSIEME a
  `<classe>_<g>`. **Ombra**: stivali scuri col risvolto, drappo del regno sul fianco e dietro che si allunga, cappa
  corta e lacera scura (1-2), mantello del regno a brandelli (3 a mezza coscia, 4 al ginocchio). **Monaco**: scarpe di
  stoffa fasciate, sopravveste del regno davanti e dietro appesa alla fascia (orlo di bronzo dal 2, d'oro dal 3), al 4
  un mantello stretto a brandelli sotto gli anelli. **Mistico**: gambali di cuoio che tengono dentro i pantaloni,
  sopravveste del regno davanti (0-3), mantello del regno lungo con l'orlo d'oro (3), a brandelli fino alle caviglie (4).
- **Nel gioco**: `Entita.completo_nuovo(modello, classe, grado, colori)` (e `ha_nuovi`) sceglie i capi — `lama_n<g>`
  oppure completo di sempre + `<classe>_x<g>` — e **`Entita._giocatore` lo usa per tutti i giocatori**. Con lo stile
  nuovo gli stivali fanno parte del completo: il pezzo `feet` non cambia più l'aspetto (né si mettono i sandali).
  PNG e mostri tengono i completi di prima (le guardie `lama_2` restano lamellari: si distinguono dai giocatori).
  Per tornare indietro: in `_giocatore` rimettere `completo(classe, grado, tinte)` e togliere il ramo `ha_nuovi`.
- **Copricapi**: quelli per classe di oggi (`<classe>_e1..e4`: fasce, frontali, diademi, corone) stanno bene sopra i
  completi nuovi di tutte le classi (visti in vetrina): **non rifatti**. L'autore li aveva voluti piccoli e a tema.
- Strumenti: `stivali_nuovi(S, C, parte, colore, alto, risvolto, stacco)` (guscio su piede e caviglia, più largo dei
  pantaloni), `_lame_spalla`. `pantaloni` ha lo stacco di base a 0,013 (era 0,008: in corsa la pelle bucava la stoffa
  sulla coscia). **Da sapere**: più sopra nel file c'era già `ACCIAIO` (scuro, usato dai completi di oggi): l'acciaio
  chiaro dello stile nuovo si chiama `ACCIAIO_CHIARO` (la bozza lo aveva coperto per sbaglio, schiarendo i vecchi).
  Prova rapida su un corpo (12-40 s): `SOLO_CORPO=base_uomo SOLO_NUOVO=<classe> python3 tools/blender/importa_eroi.py
  -- modelli/eroi <cartella di prova>` (non tocca `indice.json`). Vetrina: `--nuovo=1 [--elmo=1]`.
- Peso: `base_uomo.glb` 16,9 MB, `base_donna.glb` 20,5 MB (erano 13,7 e 16,1 prima dello stile nuovo). I cinque
  completi vecchi della Lama (`lama_0..4`) servono ancora a PNG e mostri.
- **Pelle che rientra sotto i pantaloni**: `sotto_i_panni` in `importa_eroi.py` dà al corpo la chiave di forma
  `sotto_gambe` (dalla vita a sotto il ginocchio la pelle rientra di 1,2 cm; si esporta con `export_morph=True`);
  `Personaggio.umano` la porta a 1 quando fra i capi indossati c'è un `<classe>_base` (gli abiti a gambe nude delle
  dame no). Prima, in corsa, la coscia bucava i pantaloni a ogni falcata (si vedeva su Lama e Ombra ai gradi 0-1).
  Lo stesso sistema può servire per busto e braccia (un'altra chiave, un'altra regola): non fatto.
- Visti in vetrina: le quattro classi ai cinque gradi, uomo davanti e dietro, in corsa, in attacco (Lama, Ombra,
  Monaco), donna coi copricapi. Visti **in gioco col server** i quattro personaggi di prova (Lama e Monaco uomini, Ombra
  e Mistica donne) ai gradi 2 e 4 nella piazza del villaggio, davanti e dietro.
  I difetti elencati qui in origine (schiena di stoffa, pettorale largo della donna, stivali a forma di piede, mantelli
  rigidi, ginocchio del Mistico, ginocchiere a sfera) sono stati tolti: vedi «Blocco 16». **Non visti**: i completi
  nuovi nelle Prove, con la schermata di creazione del personaggio; morte e tiro con l'arco.
- Da decidere con l'autore: se rifare anche le sagome di Ombra, Monaco e Mistico come quella della Lama (ora hanno
  solo le aggiunte), se togliere i completi vecchi della Lama dai PNG, se i calzari devono tornare a cambiare aspetto.

## Blocco 16 (fatto): stoffe che si muovono, stivali veri, difetti delle armature, falce dei colpi
- **Stoffa sciolta** (`shader/panno.gdshaderinc`): mantelli, sopravvesti, falde di stoffa, stola e talismani del Mistico,
  code della sciarpa, nappe e chioma lunga si alzano col vento della corsa, ondeggiano, restano indietro nelle svolte e
  ricadono quando ci si ferma. Nessuna simulazione: ogni vertice sa quanti **metri di stoffa** lo separano dalla
  cucitura (verde del colore dei vertici × 1,5; il rosso resta l'occlusione) e si comporta come un pendolo piegato dal
  vento. In Blender tutto ciò che si costruisce dentro `with S.sciolto(metri_fn):` è sciolto (`Sarto.sciolto`, strato
  `lib`): orli, placche e nappe appesi alla stessa stoffa vanno costruiti **nello stesso blocco**, così restano
  attaccati. `falde(vivo=…)` = quanto è sciolta (0,8 le stoffe, 0 cuoio e piastre). Lo usano `stoffa`, `metallo`,
  `carta`, `gemma`, `ciocche` (nuovo: fili e lucentezza della chioma lunga) e il velo di «sempre notte».
  Nel client `Personaggio._soffia` (chiamata da `muovi`) ricava il vento dallo spostamento vero della figura (quindi
  anche passi di lato, scatti, sella), lo passa in una molla smorzata e manda `spinta` alle mesh sciolte (uniforme
  d'istanza; oltre 55 m non si aggiorna); `scuoti(x, y)` = strattone (colpo dato, lancio, colpo preso);
  `Personaggio.vento` = il vento del tempo che fa, lo aggiorna `Cielo` (con la bufera i mantelli sbattono da fermi).
  **Da sapere**: `NODE_POSITION_WORLD` si legge solo dentro `vertex()`, non nelle funzioni incluse; un modello senza
  colore dei vertici vale bianco = tutto sciolto, perciò gli shader comuni leggono la libertà solo con `usa_orlo` /
  `appesa`; dietro la stoffa non viene mai avanti e davanti non va mai indietro (ci sono le gambe).
- **Vesti lunghe che seguono le gambe**: `Sarto.pesi_gambe` (bacino → coscia → stinco del proprio lato, divise in mezzo);
  la stola del Mistico si appoggia sulla veste vera (`davanti_a(capo, parte, x, z)` = raggio contro un pezzo già
  costruito). `stoffa.gdshader`: trama fine (`trama` 1100: prima ogni «filo» era largo 4 cm e i mantelli parevano
  trapuntati) e pieghe morbide sulla stoffa che pende.
- **Stivali veri** (`stivali_nuovi`): tomaia tirata sulla forma del piede senza dita, suola (parte nuova `suola`),
  gambale, risvolto, cinturino con fibbia; scarpe di ferro a lame per la Lama dal grado 2 (`piastre=5`).
- **Pelle che rientra sotto i panni**: accanto a `sotto_gambe` ci sono `sotto_braccia` (gomiti, per chi ha le maniche
  lunghe: `mistico_base`, `lama_n2..4`) e `sotto_piedi` (per chi porta gli stivali veri: la pianta del piede bucava la
  suola). Le accende `Personaggio.umano` guardando i capi indossati.
- **Mantelli sopra le scarselle** (`_tela`, `_sopra_a_tutto`, `Sarto.ingombro` = raggio dall'esterno contro i pezzi già
  costruiti): il mantello va costruito **per ultimo**, così cade da solo sopra quello che c'è sotto la vita; un poco
  segue le cosce (`_pesi_mantello`).
- **Corazza a piastre grandi** che seguono il corpo (`griglia(per_fila=…)`: più anelli per fila): prima la piastra
  dritta tagliava la curva della schiena e spuntava la stoffa. La donna ha le stesse piastre dell'uomo e la vita segnata
  (`corazza(drappo=2.6)`). `scudetto_ginocchio` al posto delle cupole; tracolla che scende sulla spalla (`spalla=`).
- **Nuca**: `cuoio_capelluto` (`importa_eroi.py`) mette una calotta nel colore dei capelli sotto le ciocche del pacchetto
  (da dietro si vedevano chiazze di pelle).
- **Falce dei colpi** (`Equip.Scia`, `shader/fx_falce.gdshader`): al posto dei teli bianchi squadrati un arco liscio
  (curva fra le pose della lama) acceso sul filo della punta, solo quando la punta corre davvero; colore dalla classe
  (`SCIA_DI`) o dal potenziamento.
- **Rive dei laghi** (`acqua.gdshader`, `specchio.gdshader`, `fondale.gdshaderinc`): il piano dell'acqua tagliava il
  terreno con un bordo netto. Ora la trasparenza segue quanta acqua c'è sotto ogni punto (le quote del terreno in una
  texture: `Mondo.passa_quote`), a riva c'è un filo di schiuma che va e viene e si intravede il fondale; onde da una
  texture di rilievo che scorre, riflesso del cielo di adesso (`Tenebra` passa `alto` e `basso`). La terra a riva è
  bagnata (`pelo` in `terreno.gdshader`: quota dell'acqua, anche nel Lago del Cielo Capovolto). **Da sapere**: la
  profondità della scena (`hint_depth_texture`) nel container vale sempre zero: non usarla. Di notte l'acqua ha un blu
  suo e le stelle nel riflesso; i banchi di nebbia bassa poggiano sul pelo dell'acqua (`pelo` in `nebbia_bassa`), prima
  finivano sotto, sul fondale.
- Vetrina: `--posa=giro --film=6.4` (corsa in tondo, fermata, due colpi; `--segue=1` = visuale da dietro come in gioco),
  `--classe=lama,ombra,monaco,mistico` (una figura per classe), `--sessi=`, `--su=`. Corpi: ricostruiti in 50 s lanciando
  i due `SOLO_CORPO` insieme. Copione: `ripresa nome fotogrammi` = un'immagine per fotogramma mentre il gioco va avanti
  (da montare con ffmpeg, seguita da un `attendi` lungo quanto la ripresa); per salire in sella bisogna essere fermi.
- Visti in gioco col server: Lama a piedi e al galoppo (grado 4), Mistica in corsa (gradi 3 e 4), Ombra in «sempre
  notte», la bufera al Borgo, le rive di giorno, all'alba e di notte, il Lago del Cielo Capovolto; in vetrina tutte le
  classi ai gradi 1-4 (uomo e donna), gli abiti delle dame con la chioma lunga. **Non visti**: i completi vecchi di PNG e
  mostri da vicino con le stoffe nuove, il mantello da fermi in sella (scende dentro la groppa), le Prove, le
  prestazioni su un PC vero, la falce dei colpi in un combattimento vero.

## Lo stile «sempre notte» sui personaggi (prova di stile)
- **Personaggi** (`tenebra_velo.gdshader` come `material_overlay`): un velo scuro a grana grossa e il contorno acceso
  nel colore di chi è — per classe ai giocatori (`ACCENTI`), rosso ai nemici, oro spento ai PNG. `_vela_un_po` guarda
  un'entità a fotogramma (i modelli si rifanno quando cambia l'equipaggiamento) e salta le parti che fanno luce
  (materiali senza ombreggiatura o additivi: `_fa_luce`); spegnendo lo stile `_togli_veli` li leva. È una bozza: per
  figure davvero in quello stile (scheletriche, incappucciate, armature nere) servono modelli nuovi.
- **Aspetto dei personaggi nello stile** (l'autore: «possiamo provare anche un cambio di stile dei personaggi più
  verso questo tema»). Tutto da codice sopra i completi di sempre, si toglie spegnendo lo stile:
  `Tenebra.colori(classe, regno)` dà ai completi stoffe quasi nere e metalli bruniti con un solo accento per classe
  (le chiavi sono le parti dei completi: il dizionario `wear` accetta un colore per ogni parte, anche `piastre`,
  `lamelle`, `bordo`, `cuoio`, `grani`); `Tenebra.trucca(p, classe, accento)` aggancia alle ossa `head` e `chest`
  (con gli strumenti degli accessori dei banditi: `Mostri._testa`, `_cil`, `_sfera`, `_striscia`, `_nastro`) un
  copricapo che nasconde il volto, occhi accesi e un mantello a brandelli (`_mantello`: strisce di lunghezze diverse
  che ondeggiano). **Lama** cavaliere: elmo chiuso nero con la feritoia accesa, cresta e corna, lungo mantello;
  **Ombra** sicario: cappuccio, bavaglio cremisi, occhi rossi, mantellina a brandelli e code di sciarpa; **Monaco**
  pellegrino: largo cappello a cono con strisce di carta appese, volto in ombra, occhi di brace, due stole;
  **Mistico** veggente: cappuccio a punta, occhi pallidi, anello spezzato dietro la testa, mantello fino ai piedi.
  I nemici in forma d'uomo prendono solo gli occhi di brace (`Tenebra.occhi`). I colori scuri valgono per i modelli
  costruiti a stile acceso (cambiando stile in gioco restano quelli di prima finché il personaggio non si rifà).
  Vetrina: `--tenebra=1`. Figure di genere, niente di copiato da altri giochi. Limiti della bozza: copricapi e
  mantelli sono forme semplici e rigide (l'elmo è una sfera con becco e corna), i capelli lunghi spuntano dai
  cappucci, PNG e bestie non cambiano forma.
- **Completi dark fantasy modellati** (l'autore, vista la bozza da codice: «proprio di modelli e armature, fammi una
  bozza»). In `tools/blender/completi.py`, sezione «stile tenebra»: `tenebra(S, T, classe)` (chiamata da
  `crea_completi`) costruisce per ogni classe, su tutti e due i corpi, un completo `capo_<classe>_t__<parte>` e un
  copricapo `capo_<classe>_te__<parte>`, con gli strumenti di sempre più `mantello_lacero` (orlo a brandelli: ogni
  colonna finisce a una quota sua), `_elmo_chiuso` / `_calotta` / `_raggio_elmo` (guscio attorno alla testa, mai più
  stretto del cranio), `_cappuccio` (aperto sul volto, sporge sulla fronte, ricade sulle spalle), `_occhi_accesi`.
  **Lama** cavaliere: corazza, scarselle, bracciali e schinieri a piastre nere, spallaccio sinistro enorme con tre lame
  e destro più piccolo, gorgiera alta, pietra accesa al petto, mantello lacero; elmo chiuso a becco con la feritoia
  accesa (parte `gemma`), pinna sulla cima e due corna. **Ombra** sicario: gilet di cuoio, cinghie a croce, uno
  spallaccio, lame sugli avambracci, mantellina lacera; cappuccio, mezza maschera, occhi accesi. **Monaco**
  pellegrino: grani d'osso, due teli laceri in vita, bende a braccia e gambe, una spalla di cuoio, stendardo di
  preghiere sulla schiena (asta di lato, tre strisce di carta, una pietra accesa in cima); largo cappello a cono con le
  strisce appese, occhi accesi. **Mistico** veggente: mantello lacero fino ai piedi, spallacci ad ala, colletto alto,
  catena con placca e pietra, anello di lame dietro la testa; cappuccio a punta, benda sugli occhi, un occhio solo
  acceso in fronte. Client: `Tenebra.ha_modelli(modello, classe)` → `Entita._giocatore` e la vetrina indossano
  `{<classe>_base, <classe>_t, <classe>_te}` (un solo completo per classe, il grado non conta; sotto il copricapo i
  capelli corti), i colori li dà `Tenebra.colori` per parte (`gemma` = accento della classe) e il trucco da codice
  (`Tenebra.trucca`) resta solo per i modelli che non li hanno. `base_uomo.glb` 13,7 MB, `base_donna.glb` 16,1 MB.
  Visti in vetrina: le quattro classi davanti e dietro (Lama e Monaco uomo, Ombra e Mistico donna). Limiti: un solo
  completo per classe (niente gradi), piedi scalzi o coi sandali, la calotta dell'elmo è liscia, mantelli rigidi (pesi
  dal busto), niente prova in corsa e in attacco.
