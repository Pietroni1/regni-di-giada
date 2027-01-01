# Mostri, creature, boss

Figure, famiglie, boss e i loro scontri.

## Le figure dei mostri
- **Figure dei mostri** (richiesta dell'autore: ogni famiglia riconoscibile dalla sagoma, élite e capi col loro segno):
  `godot/script/mostri.gd` (`Mostri.crea(ty, voce)`, chiamato da `Entita._costruisci` prima dei ripieghi di prima) ha una
  ricetta per ogni tipo di `MOBS` (tabelle `CAVI`, `BESTIE`, `LANTERNE`, `OMBRE`, `UMANI`, `STATUE`; ripiego per `model`).
  - Bestie: `tools/blender/mostri.py` → `client/assets/modelli/mostri.glb` (`python3 tools/blender/mostri.py --
    client/assets/modelli/mostri.glb`, poi `npm run godot:dati` e `--import`): stesso scheletro e stesse azioni di
    `animali.py` (`animali.glb` resta a cavallo e browser), 3400 triangoli a specie tranne quelle scolpite, qui sotto (suddivisione e poi Decimate; i pezzi a
    punta — orecchie, artigli, zanne, cresta — restano fuori dalla suddivisione, `netto=True`). Specie: `lupo` (con
    criniera corta), `lupo_capo` (alfa e anziano: petto e criniera grandi), `sciacallo` (snello, orecchie enormi), `volpe` (coda di fuoco),
    `cinghiale` (zanne ricurve, cresta irta), `cinghiale_ferro` (zanne di ferro e piastra borchiata), `orso`, `tigre`
    (basette), `scimmia` e `scimmia_urlatrice` (spalle alte, braccia lunghe sulle nocche, faccia nuda, coda arricciata;
    l'urlatrice con mantello di pelo e barba; attacco: si alza e schiaccia a due braccia). Orso e tigre attaccano di zampata,
    il cinghiale di zanne. Nel glTF: UV.x = casella della parte, UV.y = curvatura, UV2.y = occlusione dipinta.
    `Personaggio.quadrupede(file, specie, materiale, scala)` (prima era dentro `animale`; la libreria delle azioni ora
    tiene solo le azioni della specie esatta). Shader `bestia.gdshader` (+ `bestia.gdshaderinc`): colore per parte
    (pelo, ventre, criniera, occhi accesi, zanne, faccia, metallo, artigli), dorso scuro, ciuffi, strisce, sella scura,
    mezzaluna sul petto dell'orso, ventre luminoso; `bestia_spettro.gdshader` per la Tigre Spettrale (traslucida, strisce
    e contorno di luce). Un materiale per tipo di mostro, condiviso dal branco. Il disegno si calcola su dove il vertice sta
    a bestia **ferma** (`Mostri._da_ferma` lo scrive in CUSTOM0 e CUSTOM1 quando il modello serve la prima volta, 1 ms, 8-12 per le bestie scolpite):
    sulla posa del momento scorreva, e all'orso che si alza la mezzaluna scendeva dal petto al fianco.
  - **Bestie scolpite** (Blocco 25: `lupo`, `lupo_capo`; le altre specie una alla volta): `tools/effetti/belve.py` rifà la mesh di una specie dentro
    `mostri.glb` attorno allo scheletro che c'è già, senza Blender (`--solo lupo`, `--bozza --foto cartella` per provare; come si fa una specie nuova e le
    trappole stanno in testa al file; i gruppi in `belve_<gruppo>.py`). 28-30 mila triangoli, 1,6 MB l'una. **Chi rilancia `tools/blender/mostri.py` deve poi
    rilanciare `belve.py` e `tools/gesti/bestie.py`**, sennò tornano i lupi vecchi.
    Dati in più per lo shader: UV2.x tono del mantello (0 criniera, 0,5 pelo, 1 ventre), COLOR.rgb verso del pelo, COLOR.a quanto si è in punta; le bestie senza
    colore dei vertici seguono il disegno di prima. Nelle ricette `punte` stacca le ciocche una dall'altra (serve alle bestie nere) e `faccia` è la pelle nuda. Il
    Cane di Brace usa il lupo e ha la sua ricetta: pelo di carbone con la brace che si vede in fondo alle ciocche, a chiazze che si spostano piano (`tizzone`), la gola accesa,
    faville dalla schiena; quando muore si spegne tutto insieme (`vivo`). Il Lupo Anziano è la creatura importata.
    I livelli lontani dipendono da `godot/modelli/mostri.glb.import` (angolo di fusione 180, niente tangenti: lo scrive `belve.py`); se si rompono dalle foto non
    si vede, lo dice `tools/banco/bestie.sh` (riga «scolpita: …»). Dopo ogni mesh nuova si rilancia `tools/gesti/bestie.py`: passo e corsa si adattano da soli
    alla pelle nuova, e le zampe scolpite devono poggiare entro 1,2 cm da zero.
    **Le grandi** (`belve_grandi.py`): `orso`, `tigre`, `leone`; il leone di giada è una specie nuova sulle ossa della tigre (`'leone': (leone, 'tigre')`,
    `Glb.nuova_specie`). Parametri di scultura: `b.briciole` (900 per le grandi: con 60 restano punte di pelo staccate), `b.muscoli` (solo sul corpo: sulla testa
    fa un livido). Il seme si sceglie contando quanta pelle resta scoperta; cambiare `passo`, `larga`, `vietate`, le guide o l'altezza dei piedi rimescola le ciocche.
    Nello shader, tutto a 0 per le altre: `raso` (pelo corto), `tigrato` (solo la tigre: i segni della testa stanno dov'è la sua), `segni_pieni` (spettrale), `filtra`
    (la luce del ventre fra le ciocche), `giada` (pietra con le crepe d'oro), `luna` (di notte orla le punte dei manti scuri, sennò contro luce sono una macchia
    nera: si giudica nel gioco, la passata finale la smorza; orso nero 1,6, di giada 0,6).
    Trappole: i baffi sono la casella dei denti con tono oltre 0,85 e da lontano non si disegnano; `PROJECTION_MATRIX[1][1]` è negativa in Vulkan; i numeri a caso delle
    crepe non usano seni, sennò cambiano da scheda a scheda; le figure dello stesso mostro hanno il materiale in comune (per confrontare due valori servono due
    scatti); piedi grandi nuovi vogliono `'giri': 12` in `andature.py`.
    **Canidi e cinghiali**: `belve_canidi.py` (`sciacallo`; `volpe`, specie nuova sulle ossa dello sciacallo: la indossano `volpe_lumi` e `volpe_luna`) e
    `belve_cinghiali.py` (`cinghiale`, `cinghiale_ferro`). Nelle ricette, a 0 per le altre: `umida` (la `faccia` è naso bagnato e pelle viva), `ruggine` (il `metallo` è
    ferro battuto), `fuoco` (il `cristallo` è fiamma: guizza di più dov'è più alta, lo dice la `piega` del pezzo; non fa ombra). Alla morte `Bestia._lumi` porta `vivo`
    da 1 a 0: i fuochi si raccolgono sopra di lei e si spengono, `rialza` li riaccende, `bestie.sh` lo controlla.
    Trappole: `Bestia` riscrive `muori` senza chiamare quella di `Personaggio`: ciò che si aggiunge lì alle bestie non arriva. Mentre si disegnano le ombre
    `INV_VIEW_MATRIX` è della luce, `MAIN_CAM_INV_VIEW_MATRIX` di chi guarda. Quello che una bestia porta addosso si chiude anche sotto: i bordi aperti fermano i
    livelli lontani. Una ciocca di troppo si toglie da `pe.lame` in `b.ciocche`, una in più si mette in coda, sennò si rimescolano tutte.
    **Le scimmie** (`belve_scimmie.py`: `scimmia`, `scimmia_urlatrice`). Stanno sedute sulle anche con la schiena a 45 gradi: il tronco si disegna lungo la spina (un
    `Locale` girato) e i pesi sono loro (`b.pesi`: davanti e dietro li dice il gruppo, non la z; `gola` e `guancia` tengono il sacco e le guance con mandibola e testa).
    `coriacea` nella ricetta (0 per le altre) è l'altezza, in metri, sotto cui il pelo sfuma nella pelle nuda di mani e piedi: con l'orlo netto parevano guanti. L'orlo
    della faccia nuda si fa col tono sotto zero (`tinge`, `b.tono_min`), le cicatrici con un solco e il rosso nel tono (`b.cura` 500): una parte a sé, così sottile, va in
    scaglie. Sulla pelle nuda i rilievi sotto i 5 mm diventano sfaccettature, le pieghe di 8-9 mm reggono.
    Ciocche poche e grandi: oltre le 900 lame la semplificazione si ferma. `sfoltisci` toglie per ultime quelle che da vicino sono difetti, anche scelte sulle foto: se
    cambiano carne o guide il pelo nasce diverso, il programma si ferma apposta e le foto si riguardano da capo.
    `b.concordi` (spento per le altre) apre lo spigolo dove la normale di un punto guarda dall'altra parte di una sua faccia: da vicino erano rombi neri. Costa un decimo di
    punti in più. La bocca si apre di 38 gradi, quella dell'urlatrice di 48. Viste nel gioco, di notte nella Selva: ferme, in cammino, in attacco e mentre cadono.
    Difetti noti: da ferme la mano destra resta alzata di 7-9 cm (l'aveva già la figura vecchia: si toglie piegando `paw_fR` nella posa base di `Quadrupede`, ma cambia passo
    e corsa); di notte la faccia dell'urlatrice è quasi nera, si leggono occhi, denti e criniera.
  - Lanterne e ombre: dal 1 gennaio sono scolpite, ognuna nel suo file (`lanterne.gd`, `ombre.gd`: «Creature nello stile antico», in fondo). Le muove ancora il codice (`Mostri.Fluttuante`: fluttuare,
    inclinarsi in corsa, affondo, scossa da colpo, morte).
  - Banditi: completi delle classi nei loro colori più accessori agganciati alla testa o al petto (`_accessorio`:
    `fazzoletto`, `velo`, `turbante`, `fascia_fronte`, `pittura`, `pelliccia`, `foglie`, `pennacchio`, `stendardi`) e capi
    del modello (cappello di paglia, elmo cornuto). Armi nuove sulla presa del bastone (`_arma_speciale`: `lancia`,
    `falcione`, `cerbottana`; il bastone resta di grado 1, quelli più alti hanno parti animate che si romperebbero).
  - Statue (`STATUE`): corpo e vesti con `statua.gdshader` (`materia` 0 argilla con resti di pittura, 1 bronzo con patina,
    2 arenaria a strati, 3 pietra scura; crepe che possono brillare, foglia d'oro), occhi accesi per le élite; il Custode
    Insonne ha l'aureola di rune. (Il Generale, Shen e il re delle Vestigia oggi sono scolpiti: «I capi scolpiti».)
  - Élite (vita ≥ 1000, come il server) e capi: figura più grande dell'8-12% e **pietre sollevate da terra** (`segno_terra.gd`,
    `sasso_levato.gdshader`; prima era un cerchio piatto disegnato ai piedi): undici schegge che girano piano attorno alle gambe, trenta e più
    alte per i capi, accese da sotto del loro colore. Salgono mentre si prepara un colpo grosso (`carica`) e cadono di schianto col colpo, in furia restano
    alte, alla morte cadono. Un disegno per figura; i movimenti li fa lo shader. Dal 1 gennaio sono **sassi spezzati** (`SegnoTerra.pietra`, una ventina di facce piane; pittura in
    `sasso.gdshaderinc`, la stessa degli avvisi a terra): smussati e sfumati com'erano, accanto alle creature dipinte sembravano quarzi. Nessuna luce dinamica, mesh e materiali condivisi (`Mostri._cil`, `_sfera`).
  - **Bestiario** senza server: `godot --path godot res://scene/bestiario.tscn --fixed-fps 30 -- --gruppo=lupi|bestie|
    spiriti|banditi|statue|capi [--lista=id,id] [--posa=fermo|passo|corsa|attacco|morte] [--yaw=3.6] --foto=x.png`.
  Visti a schermo: tutte le figure nel bestiario (davanti e
  dietro per capi e banditi; bestie in corsa, attacco e morte; lanterne e ombre in attacco e morte); in gioco col server
  un branco di lupi, branchi di cinghiali, banditi e lanterne che combattono. Non visti: in gioco statue, tigri,
  ombre e capi (i `/spawn` in fila del copione ne fanno nascere solo i primi); camminata delle figure fluttuanti;
  prestazioni con molti branchi in vista; resa Forward+. Gli obelischi hanno la loro sezione («Gli obelischi», Blocco 38).
  Difetti noti: niente stivali sui corpi (i capi `stivali_*` del modello sono solo piastre: piedi nudi anche per
  generale e statue), criniere dei lupi a ciocche un po' regolari, la morte delle bestie è quella di `animali.py`.

## Blocco 6 (fatto): famiglie nuove di mostri nelle zone alte
Tre famiglie, tre creature l'una (branco, tiratore con un lancio da interrompere, élite con un lancio ad area), con
sagome proprie e **animate da codice** in `godot/script/famiglie.gd` (classi `ArmaErrante`, `Fungo`, `Serpe` sopra
`Famiglie.Desta`, che estende `Mostri.Fluttuante`; `Mostri.crea` le prova per prime con `Famiglie.ha(ty, modello)`).
L'idea comune, per l'atmosfera: **da ferme sembrano parte del paesaggio, poi si destano** (`desta` 0-1: sale quando
la figura si muove, colpisce, lancia o viene colpita, ricade dopo 5 s).
- **Armi dei Caduti** (Altopiano; `shared/data.js`): `lama_errante` (22, branchi di 4-5 con 1-2 lance),
  `lancia_errante` (23, tira da 11 m, «Affondo del Caduto»), `stendardo_caduti` (élite 26, «Chiamata alle Armi»
  raggio 8). Piantate nel terreno fra le spade spezzate della scenografia; sveglie fluttuano rette da una fiammella
  fredda, volano di punta, affondano. Come sono fatte adesso: «I morti velati», in fondo.
  Nascono in coda a `initSpawns` (3 branchi + 2 stendardi: i branchi di prima non si spostano).
- **Micelio** (Selva; `shared/mappe.js`): `fungo_saltatore` «Saltafungo» (31), `fungo_sporifero` «Soffiaspore»
  (34, «Nube di Spore»), `patriarca_micelio` (élite 38, «Pioggia di Spore» raggio 7). Fermi hanno gli occhi spenti e
  affondano un poco: funghi come gli altri della Selva, con lamelle e macchie che di notte fanno luce
  (`Edifici.lume`); si muovono a saltelli, la cappella ondeggia in ritardo, il lancio la gonfia e fa uno sbuffo di
  spore. **Gusto e originalità**: la prima stesura (cappella rossa a pallini bianchi, occhi sul gambo) somigliava
  troppo ai funghi di un gioco famoso: ora cappella a punta storta blu-verde, vescia giallo-oliva, mensola viola
  scuro, occhi a brace con l'arcata storta, radici al posto dei piedi. **Non tornare al rosso a pallini.**
- (1 gennaio: il corpo, le teste e il cappuccio sono rifatti nello stile antico: «Creature nello stile antico», in fondo.)
- **Serpi delle Dune** (Distesa; `shared/mappe.js`): `serpe_dune` (41), `serpe_sputabraci` «Sputabraci» (44, «Sputo
  Rovente»), `cobra_eclissi` (élite 48, «Sguardo dell'Eclissi» raggio 8). Corpo = 30 anelli in un MultiMesh (un
  disegno solo), allungati lungo la spina e a fasce (colore per istanza: serve `vertex_color_is_srgb`, sennò
  slavati). Ferme stanno arrotolate; in caccia la coda striscia a onde e il davanti si drizza; il cobra apre il
  cappuccio con l'anello dell'eclissi. Nelle mappe i branchi nuovi stanno **in coda** a `MAPPE[..].branchi`.
- Trofei da vendere (`scheggia_lama`, `cappella_fungo`, `pelle_serpe`: le icone le ricava `IconeOggetti` dalle
  parole dell'id), tre incarichi giornalieri (`g_lame`, `g_funghi` di raccolta, `g_serpi`). Statistiche copiate
  dalla scala dei vicini di livello: **non tarate coi bot**.
- **Bestiario**: gruppi `nuovi`, `armi`, `funghi`, `serpi`; posa nuova `--posa=lancio`. Da ferme (`fermo`) si vedono
  addormentate; `corsa`, `attacco`, `lancio` le mostrano sveglie.
- **Da sapere**: `Personaggio` ha già un membro `_posa` (non chiamare così una funzione nelle figure); per orientare
  un pezzo fuori dall'albero niente `look_at` (usare `Basis(Quaternion(Vector3.UP, normale))`). Nelle foto in gioco
  con `--fixed-fps` il server va ~30 volte più svelto del client: i mostri abbattono il personaggio prima dello
  scatto → server con l'orologio rallentato (`SRV_ENV="… SIM_VELOCITA=0.07" SRV_NODE="--import
  ./tools/sim/orologio.mjs"` per `srv.sh`).
- Quanti: nella Selva 3 branchi di Saltafunghi, 2 di Soffiaspore, 2 Patriarchi; nella Distesa 3 di Serpi, 2 di
  Sputabraci, 2 Cobra. **Farming** (`npm run farming -- --minuti 3 --velocita 3 --zone alta,selva,distesa --vie
  fulmine`, una prova; prima → dopo, esperienza al minuto): alta 17349 → 17601, selva 25570 → 26129, distesa 46381 →
  50571; nessuna morte. Il ritmo della crescita non cambia (le differenze stanno nel rumore della misura).
- Prove: `node tools/prove/famiglie.mjs [porta]` (37 verifiche: dati, figure nel client, nascita senza spostare i
  branchi di prima, lanci, Postura delle élite, trofei).

## Creature da modelli di terzi (fatto: importate e adattate allo stile)
L'autore: «per i mostri non possiamo trovare dei modelli base, importarli e lavorare su quelli?», poi «scaricali tu
tanto dopo li adattiamo alla grafica del gioco». Si parte quindi da modelli liberi già fatti e ci si mette sopra il
materiale del gioco.
- **Fonti** (`modelli/creature/LEGGIMI.md`): catalogo `oosawak/cc0-monsters` su GitHub (115 modelli CC0 di più autori).
  I primi tre sono di **Grab3D**, CC0, **dichiarati «AI-assisted»** dal loro autore (da dichiarare dove un negozio lo
  chiede): golem di pietra, lupo mannaro, yeti. Riggati con 24 ossa da umanoide, ~300 mila triangoli, tre texture,
  solo camminata e corsa. I sorgenti (14 MB l'uno) non stanno nel progetto: si riprendono col `git clone --sparse`
  scritto nel LEGGIMI. Le licenze sono quelle dichiarate nel catalogo: le pagine d'origine non sono raggiungibili dal
  container. Nel catalogo ci sono anche uno zombie riggato allo stesso modo (non usato), modelli senza scheletro ad
  alta definizione (idra, viverna, cervo spirito, kitsune, draghi, gargolla: servirebbe riggarli) e bestie piccole
  (pipistrello, corvo, ratto). I pacchetti di mostri di Quaternius hanno le animazioni complete ma sono a pochi
  poligoni (e il suo sito non si raggiunge da qui).
- **`tools/blender/importa_creature.py`** (`python3 tools/blender/importa_creature.py -- <cartella del catalogo>
  client/assets/modelli [--solo golem]`, tabella `CREATURE`, ~1 min l'una): Decimate a 14-16 mila triangoli, texture a
  1024 px, `walk`/`run` → `passo`/`corsa`, e le azioni che mancano costruite da codice (`Animatore`: `fermo`, `attacco`
  a due mani o d'artiglio, `lancio` = ruggito a braccia larghe per i lanci, `colpito`, `morte`). **Dopo va rilanciato
  `tools/gesti/bestie.py`**: attacchi, lancio, sobbalzo e morte buoni li scrive lui. **Da sapere**: la posa
  a riposo di questi modelli ha le braccia già abbassate, quindi le braccia si danno come direzioni d'arrivo
  (`('verso', (x, y, z))`), non come rotazioni da una T. Escono `creatura_golem.glb` 1,7 MB, `creatura_mannaro.glb`
  1,6 MB, `creatura_yeti.glb` 1,5 MB.
- **Stile** (`shader/creatura.gdshader`, parametri nella voce `aspetto` di `Mostri.CREATURE`): sopra le texture del
  modello colore più pieno (`dipinto`), `tinta`, `grigio` (toglie il colore del modello e lascia la tinta); **parti
  accese** = i punti della texture di una certa tonalità (`accesi_tono`, `accesi_soglia`, `accesi_sat`) fanno luce nel
  colore `accesi_col`, poco di giorno e di più di notte (`accesi_giorno` / `accesi_notte`, uniforme globale `notte`);
  **crepe** = gli incavi scuri della texture ardono (`crepe_forza`, `crepe_buio`); `bordo` = filo di luce di taglio di
  notte. Le texture sono atlanti a frammenti (niente maschere per zona): per questo si lavora per tonalità.
  Una variante nuova dello stesso modello = una voce con un altro `aspetto` (un materiale per voce, condiviso).
- **Chi sono** (`Mostri.CREATURE`, provata prima di `Famiglie`; `Personaggio.creatura(file, alta, aspetto)`; l'altezza
  si misura dalla scatola della pelle, che in questi file è già in metri anche se il nodo dell'armatura è scalato 0,01):
  **Lupo Anziano** → lupo mannaro (2,35 m, occhi azzurri accesi); **Guardiano di Muschio** del Giardino → golem (2,7 m,
  vene e gemma turchesi accese); **Colosso Ardente** → lo stesso golem di 6,2 m in roccia nera, vene e gemma di lava,
  incavi che ardono (prima stesura: tinta rosso mattone, di notte sagoma nera o neon rosa: **non tornarci**);
  **Vegliardo delle Nevi** → yeti (3,1 m, pelle di ghiaccio con un chiarore freddo di notte). Per tornare alle figure
  di prima basta togliere la voce da `Mostri.CREATURE`.
- **Vegliardo delle Nevi** (mostro nuovo, `vegliardo_nevi` in `shared/data.js`): élite solitaria di livello 18 (1500
  vita, lancio ad area «Urlo della Valanga», raggio 7), due sulla neve a 61-73 m dal Borgo dell'Aurora (in coda a
  `initSpawns`: gli altri branchi non si spostano), trofeo `vello_nevi`, incarico giornaliero `g_nevi` (15-24).
  Statistiche messe fra Orso Nero e Tigre Spettrale: **non tarate coi bot**.
- Bestiario: `--lista=lupo_anziano,@creatura_yeti` (`@creatura_<nome>` = il modello così com'è, senza il materiale
  del gioco). I gesti si guardano con `--striscia` (`note/gesti.md`, «Bestie»).
- Prove: `famiglie.mjs` ha tre verifiche per il Vegliardo (40 in tutto).
- Visti a schermo: i quattro nel bestiario (fermo, lancio; prima anche corsa, attacco, caduta); in gioco il Colosso
  al tramonto e di notte (da lontano e da vicino), il Vegliardo che lancia l'urlo, Lupo Anziano e Guardiano nella
  radura. **Non fatto**: taglio dei triangoli per la distanza (nessun livello di dettaglio: ~15 mila triangoli a
  creatura, il Lupo Anziano ha 9 punti di nascita), prestazioni con più creature in vista, il Guardiano dentro la
  Prova, la texture del metallo/ruvidità del modello (non usata: ruvidità fissa), figure proprie per gli altri boss.

## Blocco 11 (fatto): figure proprie per quattro boss
Yan e il Re del Miraggio erano un bandito ingrandito in tunica, la Madre delle Canne una tigre verde, Lian un'ombra
qualsiasi. Ora (`godot/script/capi.gd`, `Capi.vesti(p, ty)` chiamata da `Mostri.crea` per i tipi in `Capi.CHI`; le
ricette di base stanno in `mostri.gd`): **Yan, il Cuore della Fornace** = corpo di basalto con le crepe di lava
(`STATUE`, materia 3), maglio con la fascia rovente (arma speciale `martello`), bocca di fornace con la grata nel
petto, catene a croce, lastra d'incudine sulla spalla, tre camini accesi sulla schiena, fasce roventi alle braccia;
**Re del Miraggio Rosso** = re d'arenaria e oro (`STATUE`, materia 2, veste del Mistico), corona alta a sette punte
con la pietra rossa, maschera d'oro con due fessure accese, pendenti, manto a cinque strisce, collare, due anelli
d'oro che gli girano attorno, scettro col disco del sole (arma speciale `scettro`); **Madre delle Canne Cantanti** =
tigre a strisce accese con le canne cave radicate nella schiena (tre tinte, nodi, foglie che ricadono, bocche buie con la luce in fondo) e una collana di
nove cannucce; **Lian** dal 1 gennaio è un'altra («I morti velati», in fondo). Tutto agganciato alle ossa (o ai
perni delle figure fluttuanti): segue le animazioni. **Da sapere**: nei file con più scheletri Godot rinomina le ossa
(`chest_7`): `Capi._su(p, osso)` le trova anche così e dà la posa a riposo per mettere i pezzi «in alto» nello
spazio dello scheletro. Bestiario: `--gruppo=capi` (tutti gli otto boss).
Visti nel bestiario: fermi, in attacco, in corsa. **Non visti**: in gioco, la caduta, i lanci; i boss delle Prove
(Generale, Custode Insonne) e il Giurato restano com'erano.

## I tre boss rimasti e le statue (Blocco 18)
- **Tre boss** (`capi.gd`): il **Generale Senza Volto** (maschera liscia di porcellana con la crepa che arde, falce d'oro
  sull'elmo, raggiera di sette maschere d'argilla dietro il capo: le facce prese ai suoi soldati); **Shen, il Custode
  Insonne** (giogo di ferro con sei lanterne, candele colate sulle spalle, aureola di nove occhi spalancati che guardano
  ognuno per conto suo — `shader/occhio_insonne.gdshader` — e un occhio nel petto); **il Giurato Senza Riposo** (la statua
  del tempio: senza testa, con la fiamma fredda del rito al suo posto, il sigillo sul petto, le catene e la lastra del
  giuramento spezzata sulla schiena, la spada di pietra: arma speciale `spadone`).
- **Statue** (`statua.gdshader`): le crepe che ardono erano una rete di celle che da lontano si sbriciolava in puntini bianchi, e
  di notte il corpo spariva. Ora sono vene continue (rumore 3D storto, mai più sottili di un punto dello schermo) con un alone, più
  forti di notte, e la pietra ha un filo di luna sul bordo. **Niente capelli sotto un elmo** (`Mostri.umanoide`): bucavano la calotta.

## La corte calzata, il re che non sorride, l'altezza vera (Blocco 19)
- La corte delle Vestigia e il suo re erano **scalzi**: portano ora il capo di base dello stile nuovo della classe (`"sopra": ["ombra_x0"]`
  e fratelli: stivali veri e un drappo). Chi ha gli stivali veri non mette più `stivali_cuoio` (sono solo piastre e li bucavano: succedeva
  anche al Generale). Scalzi restano banditi, guardie dei portali, sacerdoti del loto: stesso rimedio, quando si rifaranno.
- **Elmo chiuso della Lama** (`lama_te`): la fessura accesa è una riga sola che sale ai lati e da lontano pareva un sorriso. `Mostri._ciglia_elmo`
  ci mette davanti un nasale e due ciglia di ferro: due occhi stretti verso il naso. Il re ha anche un collo di panno scuro nella gorgiera.
- **`Entita.alta()`** è l'altezza vera, scala compresa: `corpo.altezza` è quella del modello, e un élite o un boss umanoide ingrandito
  dichiarava quella di un uomo (il nome gli stava a metà corpo, i numeri sul ventre). `testa()`, `petto()`, afflizioni e Risveglio la usano.

## I guerrieri vuoti (Blocco 31)
I nove mostri «di terracotta» e i tre élite delle Prove non sono più il corpo dei giocatori ricolorato: sono **vasi a forma d'uomo**, scolpiti pezzo per pezzo e vuoti
  dentro, con la brace.
- **Chi**: `Mostri.CAVI` (prima di ogni altra tabella): per ogni mostro la figura (più d'una = si alternano), l'arma scolpita, la materia, i numeri del materiale e
  le tinte della stoffa. Argilla dipinta: `soldato_terracotta`, `terracotta` (crepe accese), `soldato_brace`, `fabbro_cenere` (grigio cenere). Bronzo:
  `lanciere_bronzo` (il coperchio a montagna dei bruciaprofumi al posto della testa), `sentinella_cripta` e `martellatore_bronzo` (il calderone quadrato con le braci
  scoperte e tre bastoncini accesi). Arenaria: `guerriero_arenaria` (turbante e velo), `campione_arenaria` (il cappuccio di un cobra, con gli occhi disegnati sul
  rovescio: accesi, si leggono da dietro). I boss (`yan_fornace`, `re_miraggio`, i custodi) restano in `STATUE`.
- **I tre élite** (`tools/effetti/cavi_prove.py`, uno solo per Prova): l'**Avaro Sepolto** è una giara invetriata piena di monete (la crepa da cui escono, i mucchi sulle
  spalle, il grembiule di monete infilate; la testa è una moneta grande, col foro quadrato acceso per occhio e il berretto ad ali dei funzionari; in mano la
  stadera); la **Scoria Vivente** è crosta di lava su un fuoco che si vede dalle finestre, con gli attrezzi dei fabbri rimasti nella schiena e un'incudine per
  maglio (`materia` 3: grumi, bolle, vetro); il **Guardiano dei Sigilli** è un vaso di bronzo col sigillo a labirinto inciso davanti e dietro, la testa a campana e un
  timbro grande come un'incudine. In `CAVI`: `ferro` = ritocchi al materiale dell'arma, `monete` = quante ne saltano fuori quando si rompe (`Cocci._monete`: rimbalzano
  e suonano).
- **Il modello**: `python3 tools/effetti/terrecotte.py` (numpy, senza Blender; nove figure e nove armi, 10 MB) → `godot/modelli/terrecotte.glb`, poi
  `tools/banco/importa.sh`. Le forme stanno in `cavi_argilla.py`, `cavi_bronzo.py`, `cavi_arenaria.py`, `cavi_prove.py`, gli attrezzi in `cavi_forme.py`. Un pezzo per osso, rigido:
  si vedono le giunture, ed è voluto. I pezzi già scolpiti restano in `~/.cache/regni/cavi`: si rifà solo quello che è cambiato (tutto da capo: 5 minuti).
  Provare: `--solo bronzo_1 --foto CARTELLA --viste=20:0.35 --largo 1.05 --centro 0,1.72,0`. 14-19 mila punti e 23-30 mila triangoli a figura, un disegno solo più l'arma.
  Sei figure insieme (`bestiario … --pesa=1`): 54 disegni contro i 342 di prima (ombre comprese), 0,65 milioni di triangoli contro 0,49, 23 MB di memoria video in più.
- **Trappole**: un volume scavato va chiuso da ogni parte, sennò buca il pezzo accanto; un particolare più sottile di tre passi della griglia si sbriciola; il vento
  (`_vento`) non si passa sulle stoffe sottili; un vuoto «a rumore» (`_finestre`) va tenuto dentro il corpo (`d - 0.012`), sennò mangia anche spuntoni e manici; una spalla costruita in piedi, a braccio abbassato guarda di lato. `--svelto` serve per la sagoma, non per giudicare.
- **Disegni fini e distanza**: la greca del bronzo, il pettine del vasaio e le piastrine da lontano sfrigolano: ognuno sbiadisce per conto suo con `passo` (quanto
  misura un punto dello schermo sulla figura), quanto prima è fitto.
- **Il materiale** `cotto.gdshader`: la pittura a scaglie, le piastrine coi lacci (gli stessi conti con cui il modello fa i gradini fra una fila e l'altra), la patina e la
  greca del bronzo, gli strati dell'arenaria, la polvere sui ripiani, la fuliggine attorno alla brace. Per figura: `suo` (ognuno è scrostato a modo suo), `veste`, `fuoco`
  (la brace), `ferite` (la vita persa).
- **Le ferite si vedono** (`Personaggio.stato`): a ogni colpo la brace soffia, e più perdono vita più le crepe si allargano e si accendono.
- **La morte** (`cocci.gd`): niente animazione, vanno in pezzi. La mesh si separa per osso, i gusci grandi in due-cinque schegge (in un altro filo, quando la figura si vede
  la prima volta: `Cocci.prepara`); ogni coccio cade con un peso e un rimbalzo, via da dove è arrivato il colpo (`colpito_da`), l'arma cade con loro, la polvere
  esce tutta insieme e la brace si spegne, anche nell'arma. Al posto del grido, il vaso che si rompe (`coccio_rompe`, `bronzo_rompe`, `arenaria_rompe`, e `_cade` quando toccano terra).

**I soldati della fossa e il Capofila** (1 gennaio, `capo_fossa.py` → `capo_fossa.glb`, 2 MB; `note/incontri.md`). Sono questi, con un'altra testa: `testa_vuota` toglie un ovale netto dalla fronte al mento (baffi, pizzo e punte delle sopracciglia compresi: restavano a mezz'aria) e dentro si vede la brace;
`testa_stampo` ci lega davanti un mattone d'argilla con l'impronta di un viso al rovescio, la faccia «sonno» del Generale. È concava, e sembra che segua chi la guarda. Stanno in un file loro come i capi, con la loro spada e il loro falcione: il gioco li carica solo per chi ha quella missione.
**La Tigre Senza Impronte** è la tigre di sempre con una ricetta nuova (`BESTIE.tigre_cenere`): pelo di cenere, e fra le strisce la brace, come le zampate che lascia. Bianca e nera era soltanto una tigre bianca.

## I capi scolpiti (Blocco 33)
Accanto ai guerrieri vuoti i boss sembravano più poveri delle loro guardie: si rifanno con la stessa tecnica, uno alla volta.
- **Un capo = un modulo, un file, uno shader suoi**: `tools/effetti/capo_NOME.py` (dà `FIGURE`, `PARTI`, `ARMI`, `TINTE`: `terrecotte.py` li raccoglie da sé), `python3
  tools/effetti/terrecotte.py --capo NOME` → `godot/modelli/capo_NOME.glb` (il gioco lo carica solo quando quel capo c'è), `godot/shader/capo_NOME.gdshader` se la
  materia è sua. Nessuno tocca i file degli altri.
- **In `Mostri.CAVI`**: `file` = `capo_NOME`, `pelle` = lo shader del corpo (senza: `cotto`), `pelle_arma` quello dell'arma, `rompe` = il suono dei cocci (coccio, bronzo,
  arenaria). Il resto come gli altri; il boss si toglie da `STATUE` o da `UMANI`.
- **Lo shader** è diviso: `cotto_comune.gdshaderinc` (i numeri, `Punto`, `Pelle`, e `pelle_cotta` con le quattro materie di base), `cotto_corpo.gdshaderinc` (polvere,
  crepe, ferite, spigoli, fuliggine, brace: uguali per tutti). Un capo scrive solo la sua `void pelle_NOME(Punto o, inout Pelle s)`, che può chiamare `pelle_cotta` per
  stoffa, cuoio e oro e fare da sé il resto; `s.luce` brilla da sé e si spegne con lui, `s.fuoco` decide che cosa si vede nel vuoto (`o.dentro` = 1).

  ```glsl
  shader_type spatial;
  render_mode diffuse_burley;
  #include "res://shader/cotto_comune.gdshaderinc"
  void pelle_shen(Punto o, inout Pelle s) { … }
  #define PELLE pelle_shen
  #include "res://shader/cotto_corpo.gdshaderinc"
  ```
- **Quello che si muove o arde da sé** (fiammelle, occhi, lanterne che dondolano, nastri) resta in `capi.gd`, appeso alle ossa. Quando il capo va in pezzi (`Cocci.rompi`) le cose
  appese cadono con gli altri cocci, le particelle smettono, le luci si spengono; quello che non può cadere (aloni, fiamme, occhi di luce) si segna con
  `set_meta("svanisce", true)` e sparisce subito. Le cose disegnate in un colpo solo (una MultiMesh: i nastri scritti) si separano e cadono una per una; `set_meta("peso", 0.2)` per la
  carta, che l'aria tiene su. `schegge` nella voce di `Mostri.CAVI` dice in quanti pezzi si rompono i gusci di quel capo (`{"chest": 11}`: gli altri come `Cocci.SCHEGGE`).
- **Un pezzo appeso a un osso si mette con `Capi._riposo(p, osso) * Transform3D(…)`**, nelle coordinate della scultura: le ossa a riposo **non** sono diritte (bacino +16°, petto
  -13°, collo +17°, braccia ±90°), e togliere solo la loro origine lascia i pezzi storti e fuori posto di cinque o dieci centimetri.
- **Shen, il Custode Insonne** (`capo_shen.py`, `Capi._insonne`): il principe che giurò di non chiudere gli occhi finché bruciavano le lanterne. Il corpo è una veste funebre di
  piastrine di giada cucite col filo d'oro, sopra il vuoto acceso di viola; la testa una maschera di giada bianca con le palpebre tenute su dagli uncini, le lacrime
  d'oro, la bocca cucita e, al posto dei capelli, mille anni di cera colata dalle candele; sulle spalle il giogo di ferro con le lanterne; la seta è tessuta di occhi.
  - Scolpiti: corpo, giogo, maschera, cera, bastone a voluta di felce, aureola di nove cornici (il file dà anche `lanterna_shen` e `aureola_shen`). In `capi.gd` resta ciò che si
    muove o brilla: gli occhi (una sola MultiMesh di dieci più due dietro la maschera, `occhio_insonne`), le fiammelle sulle candele (`fiammella`, `ritta` = 1: restano
    verticali anche se lui si china), le cinque lanterne che dondolano (`Appesa`: un pendolo nello spazio del mondo, che non sale mai ritto sopra il suo perno e a terra si corica), quattro strisce coi nomi delle anime
    (`nastro`, `scritto`: segni di pennello inventati, nessuna lettera vera), una luce sola.
  - `punte()` in `capo_shen.py` dice dove bruciano le candele: gli stessi numeri stanno in `_insonne`.
  - **Trappole**: la cera a ciocche regolari pareva una capigliatura bionda (servono strati e colature disuguali); cinque punti regolari sulla bocca parevano denti (tre, di
    sbieco, su labbra piene); le piastrine a scacchi parevano un pavimento (file sfalsate, contrasto basso); gli occhi di ferro sulle lanterne parevano bersagli (ora
    sono dipinti a inchiostro sulla carta, nello shader).
- **Colui che Sedeva** (`capo_sedeva.py`, `Capi._sedeva`): è stato seduto così a lungo che il trono non l'ha più lasciato: quando si alza gli viene via lo schienale, sette
  lame di pietra (una rotta) col segno del regno traforato in quella di mezzo, e lui lo porta sulle spalle. Il corpo sta diventando la pietra del seggio (voluta di un bracciolo sulla spalla destra, dita di pietra che lo stringono in vita,
  ginocchia a colonna, piedi ad artiglio); addosso ha ancora il velluto, l'ermellino, la corona a otto punte (una rotta: è quella che sta sul seggio del mondo), la barba a trecce
  legate d'oro; l'arma è la spada dei giuramenti montata su un'asta, a cui manca un pezzo.
  - In `_sedeva` resta ciò che non sta fermo: la luna nel foro (`luna_foro`: disco e alone, una MultiMesh di tre), quattro schegge della lama rotta che provano a tornare al loro
    posto (`Sospesa`), nove giuramenti scritti inchiodati allo schienale, il fiato, una luce. `Alzato`: finché lui è in piedi, corona e manto spariscono dal seggio delle Vestigia
    (gruppo `seggio_del_re`, contati perché l'entità può essere ricreata) e ci tornano quando muore.
  - **Trappola**: il segno del regno (anello spezzato e spada) ripetuto in oro sul velluto rosso pareva un simbolo politico. Sulla stoffa c'è la **sua** insegna, il trono a
    cinque lame visto di fronte (`insegna`, uguale nello scultore e nello shader); le lame stanno affiancate, non a ventaglio (da un punto solo parevano una foglia).
- **Il Generale Senza Volto** (`capo_generale.py`, `Capi._generale`): chi fece l'esercito d'argilla diede a ogni soldato una faccia diversa; arrivato a lui non ne aveva più.
  Da allora se le prende dai suoi, con i colori: per questo loro sono scoloriti e lui è dipinto di fresco (cinabro, malachite, porpora, oro; al fianco ha i pennelli e il
  vasetto). Al posto del volto una pezza di porcellana, bucata sul fuoco, coi resti delle facce che ci ha dipinto e cancellato; due volti d'oro sugli spallacci (uno ride, uno
  piange); sul petto uno specchio in cui affiora una faccia che non è di nessuno; la lama esce dalla bocca di un volto che grida («Grido di Guerra»).
  - **Le facce** sono una formula sola (`_faccia(w, umore)` + `UMORI`: urlo, pianto, riso, sonno, ira): un guscio chiuso dietro, col fuoco dentro. Le usano spallacci, lama e
    stendardi.
  - In `_generale` i sei stendardi (`Stendardo`: la cima resta indietro quando lui scatta, la bandiera pende sempre a piombo). Cinque portano una faccia e una bandiera del
    colore che aveva addosso chi l'ha persa; il sesto ha la cornice vuota e un telo grezzo, e aspetta. I numeri di `ASTE` stanno anche lì.
  - Il disegno è in `capo_generale.gdshader` (la stoffa a losanghe, le nuvole d'oro sulla lacca, lo specchio, la porcellana), quello delle bandiere in `stendardo_volto.gdshader`:
    `drappo.gdshader` non va su chi si muove, perché strappi e macchie dipendono da dove sta.
  - Dietro ogni faccia c'è il **bollo** di chi la portava, impresso prima di cuocerla (un segno e un numero a tacche: `bollo()` nello shader): da dietro, dove si sta quando si
    combatte in gruppo, si vedono quelli.
- **Orli puliti** (`_rifila` in `cavi_forme.py`, vale per tutte le figure): il materiale si decide triangolo per triangolo, e gli orli fra oro e stoffa, le palpebre, i labbri dei
  vuoti seguivano i gradini della griglia. Ora i punti di confine si spostano dove la formula cambia davvero. Dove i triangoli contano di più (un volto) si scrive
  `funzione.importa = _guarda`, una funzione dei punti che dà un peso.
- **I pezzi già scolpiti stanno in un serbo**, con per nome la firma della formula: contano il sorgente, le costanti scritte fuori, `cavi_forme.py` intero e quello che una formula
  fatta in serie si porta dentro (`def stendardo(k): def f(p, st)…`: senza, erano tutti uguali al primo).
- **Le ferite**: poche crepe larghe che si interrompono e si ramificano, e più la vita scende più ci passa il fuoco. Un reticolo fitto e regolare copriva la scultura, da giraffa. Al
  banco si guardano con `--ferite=0.8`. Lo stesso per le crepe che uno ha di suo (`crepe`, `accese`): stanno **in poche zone** (`dove` in `cotto_corpo`: da un ventesimo a mezzo
  corpo, diverse da uno all'altro). Al bestiario un campione d'arenaria ne aveva poche, nel gioco un altro ne era coperto: la copertura si misura su molti individui, non su uno.
  `set_meta("svanisce", true)` e sparisce subito.
- **Yan, il Cuore della Fornace** (`capo_yan.py`, `capo_yan.gdshader`): non è un fabbro, **è la fornace**, che si è alzata e cammina. Il busto è un altoforno di mattoni col muso di
  un drago di rame verde che dorme: la bocca del drago è quella del forno, i denti sono la griglia, i baffi sono i tubi che gli portano l'aria dal mantice che ha sulla schiena.
  Dietro le spalle quattro bocche che fumano (la canna di mattoni col tettuccio, quella di ferro col cappello, una spezzata, un tubo di rame a tromba): è da lì che lo si riconosce
  da lontano. Una spalla è un'incudine, l'altra un crogiolo che cola; la testa è una stufa e la maschera il suo sportello, rimasto socchiuso (dietro non c'è una faccia, c'è il
  fuoco), con la barba di metallo fuso; la vita è un soffietto di cuoio, e in fondo alle pieghe si vede il fuoco; le gambe sono due fornetti con la bocchetta; il maglio è
  un lingotto rovente stretto nelle spire di un drago addormentato.
  - **Nello scontro**: con le ferite si accendono, a chiazze, le fughe fra i mattoni, e i muri si crepano a fulmine (`crepa`: un gomito per corso, un ramo, sempre più lunga);
    all'ultimo quinto di vita, quando il server annuncia che «il drago sotto la forgia apre un occhio», il drago del petto apre davvero il sinistro (l'altro dorme ancora). Va in
    pezzi come i guerrieri di bronzo; la voce resta la sua. Nei copioni `/uccidi` colpisce il nemico più vicino: coi Cani attorno va dato più volte.
  - **In `capi.gd`** resta quello che si muove: il mantice (`Capi.Soffietto`: un pezzo dello stesso `.glb`, si gonfia piano e soffia in fretta, e a ogni soffio la luce della bocca si
    ravviva), una luce, un fumo solo e un solo getto di faville per tutte le bocche (`EMISSION_SHAPE_POINTS`), le gocce del crogiolo. Otto disegni in tutto.
  - **Trappole di forma**: il petto in guardia sta chinato di 28 gradi sulla vita e arretrato di quindici centimetri (in corsa quasi 50): la vita è un soffietto scolpito a
    ventaglio, tagliato in cima più storto del busto, sennò davanti spunta nella bocca e dietro si apre. Per lo stesso motivo quello che deve stare a piombo (camini, pozza, colate)
    è storto nella scultura (`SU`, `SU_SPALLA`). I denti si aggiungono dopo `fine()`, sennò lo scavo della bocca se li mangia.
  - **Trappole di pelle**: un'apertura più piccola di dieci centimetri **non si scava, si disegna**: occhi, prese d'aria e feritoie sono distanze calcolate (`sguardo`, `feritoia`), col
    bordo netto, lo spessore del ferro in alto e i colori del rinvenimento attorno. L'indice del materiale è interpolato fra i vertici: dove ghisa (3) e rame vivo (6) si toccano si
    passa per il metallo fuso (5) e si vedeva un filo acceso; un materiale che brilla vale solo nei posti dove deve esserci. Le squame si disegnano dal verso in cui guarda la
    superficie (davanti, da sopra, di fianco): da un verso solo si stiravano in righine che sfarfallavano; e spariscono prima che un punto dello schermo ne copra un terzo. Un mattone
    è cotto o affumicato **tutto intero** (il calore si misura nel suo mezzo, `mezzo`), e la malta non è uguale dappertutto: rifatta qui, caduta lì, nera vicino al fuoco. Dove la
    superficie è vista di taglio il rilievo si spegne, sennò lascia punti neri lungo i bordi. Una griglia curva sotto gli occhi pare un sorriso: le prese d'aria sono dritte.
- **Il Re del Miraggio Rosso** (`re_miraggio`; `tools/effetti/capo_re.py`, `capo_re.gdshader`, `capo_re.glb`): il re di una città che il deserto ha inghiottito, e che lui continua
  a vedere. **In testa la porta**: mura, sette torri, il palazzo con la cupola d'oro, le finestre accese (sono i vuoti con la brace). Dietro è crollata, e la sabbia di quel
  quartiere gli scende dalla nuca e diventa il **manto**: una duna sull'altra, con le cupole e le torri che ne spuntano ancora. Il corpo è una parete di canyon, a lastre; dove
  l'ha preso il fulmine la sabbia è diventata **vetro** (spalla e braccio sinistri, una colata sul petto fino allo **specchio** tondo, dove la città è capovolta e intera).
  Maschera d'oro senza bocca, lisciata dal vento da una parte, con una lacrima di vetro dall'altra; alla cintura le chiavi delle porte, sul pannello le sette porte ricamate; i
  sandali che non lasciano impronte; lo scettro è quel fulmine, con un sole di vetro in cima. 28,3 mila punti e 44,9 mila triangoli in un disegno, lo scettro 3,4 mila.
  - **Resta in `capi.gd`** (`_re`) quello che si muove da sé: due cerchi di vetro spezzati che girano ai fianchi (`anello_re`); la città intera capovolta sopra la corona
    (`miraggio_re`, d'aria: `miraggio_re_fondo` scrive solo la profondità e `miraggio_re` la colora, sennò si vedevano tutte le torri una attraverso l'altra); la sabbia che cade
    dal quartiere crollato e dagli orli della veste (`_tenda` e `sabbia_re.gdshader`: una striscia appesa all'orlo, la riga di sotto scende dritta nel mondo comunque stia la
    gamba); una luce. Sfere, cilindri e cerchi di prima non ci sono più.
  - **Il vetro senza trasparenza** (`m == 5` in `capo_re.gdshader`; vale per chi ne avrà bisogno): lo sguardo si piega ed entra (`entra`: la direzione nella posa ferma si ricava da
    come cambia lo stesso punto, in posa e a riposo, da un punto dello schermo a quello accanto), dentro incontra vene a due profondità, bolle e un filo di luce (`passa`). Il
    colore sfuma **lungo il pezzo** dalla nascita alla punta: con un rumore a macchie pareva una tuta mimetica. È quasi metallo (0,8) con la sua tinta: da dielettrico il
    cielo riflesso ci stendeva sopra un velo di latte.
  - **La roccia a strati**: trenta strati sottili scolpiti parevano cartapesta stropicciata, fasce tonde tutte uguali un omino di gomme. Poche lastre grosse e storte nella rete
    (scalini di almeno tre passi della griglia), le righe fini dipinte dallo shader sulla stessa onda (`_onda` = `onda_strati`: se ne cambia una si cambia anche l'altra).
  - **Trappole**: una finestra è un vuoto, va chiusa anche verso fuori o taglia a fette le torri accanto; il vuoto sta più in fondo della lastra più rientrata, sennò la roccia si
    buca come un pizzo; il manto finisce sotto al colletto (più su, quando la testa si gira, buca la maschera) e gli edifici sepolti si tagliano a filo dalla parte di dentro
    (`_solo_fuori`), che fra le gambe si vede; in guardia la gamba destra va indietro: veste stretta dietro e orlo del manto mangiato lì; le chiavi in guardia le copriva la
    veste, stanno sul fianco destro. Occhi accesi sull'oro non si leggono: attorno ci vuole scuro (il bistro di smalto). Le gambe fino a terra parevano tronchi: balza a mezzo
    stinco, schiniere, piede. Un nodo specchiato (scala −1) ha davanti e dietro scambiati: `faceforward` nello shader. `veste` è già un nome di `cotto_comune`.
  - **I colori si giudicano con la luce del posto**: nel bestiario la roccia d'ocra era giusta, nella Distesa spariva sulla sabbia (ora è rosso cupo, e la veste scende nel vino
    come il manto); di notte `tenebra.gd` mette sulle figure una luce loro, e tutto quello che è crema diventava rosa: in fondo a `pelle_re` roccia e intonaco si scuriscono con
    `notte`, così restano accese le finestre, gli occhi, lo specchio e il vetro.
  - **Se un pezzo non scende ai triangoli chiesti** (la semplificazione si pianta: succede a caso, con certe griglie) si cambia di poco il passo in `PARTI`: 0,0084 → 0,0086 è
    bastato per passare da 1958 a 1804.
  - **Il nome sopra la testa**: `p.altezza` dice dove gli effetti cercano la testa e resta quella di un uomo; chi ha addosso qualcosa di molto alto scrive in `cima` (un meta, in metri
    della figura) dove finisce davvero, e il nome sta lì sopra (`Entita.cima`).
- **Il Custode della Serra** (`capo_serra.py`, pelle `capo_serra`, `Capi._serra`): il giardiniere di una serra che non c'è più. È porcellana bianca dipinta a cobalto, rotta tante
  volte e ogni volta saldata con l'oro; dove i cocci mancano è cresciuto il glicine, ed è lui che lo tiene in piedi (la vita è un fascio di radici). Per testa ha l'ultima
  campana di vetro col suo pomo d'oro, e dentro l'ultimo fiore vivo, che fa luce. Sulla schiena quello che ha salvato: una serra piccola coi vetri accesi e i vasetti. Addosso
  solo cose sue: scodelle per spallacci e ginocchi, il grembiule con le cesoie, l'annaffiatoio, gli sgabelli intagliati per piedi, uno svettatoio di bambù con le lame di vetro.
  - In `capi.gd` resta: la campana (`Campana`: un tornio a parte, trasparente, pelle `capo_serra_vetro`; quando `Cocci` la nasconde al suo posto cadono sedici schegge), una luce
    sola davanti al vetro (dentro bruciava il fiore), i petali che si staccano. La forma del vetro e il centro del fiore sono scritti anche lì e nello shader.
  - I disegni (`pittura_blu`) sono calcolati parte per parte con le misure della scultura: la luna sul petto fra le cinghie, il mare in basso, le rondini, le nuvole, le foglie.
    La rete delle saldature è quella delle crepe piccole di `cotto_corpo`: accanto ai tagli delle ferite si riapre dove c'era l'oro.
  - **Trappole**: sul bianco la fuliggine attorno ai vuoti prende il colore della brace, e gomiti e ginocchi parevano in fiamme (`_pulito`: poco più di metà); il bianco di notte
    diventa grigio se non ha un filo di luce sua; le saldature tutte larghe uguali parevano una catena (sottili, disuguali, e ogni coccio appena storto rispetto ai vicini:
    `coccio3`); una fascia o un orlo piccolo non si affida al materiale dei triangoli, che va a denti: un materiale solo, e lo decide lo shader con le stesse misure (`fascia`);
    il glicine liscio e lucido pareva un grappolo d'ametista.
- **Il Giurato Senza Riposo** (`capo_giurato.py`, pelle `capo_giurato`, `Capi._giurato`): la statua inginocchiata e senza testa del Tempio, che si è alzata. Il disegno è quello di
  `statue.py` pezzo per pezzo (la corazza col sigillo a losanga, gli spallacci a tre lame con la cresta, le fasce, il mantello, la crepa di sbieco: `_statua` porta i punti nelle
  misure della statua, `_appeso` riporta le lame sul braccio teso). In più quello che gli è successo: il ginocchio destro piallato da mille anni a terra, un angolo del basamento
  ancora attaccato al piede sinistro, il mantello spezzato, e sulla schiena, incatenata, la lastra su cui aveva giurato: è rotta in due, il nome di chi non ha mantenuto è
  scalpellato via, e in cima un corvo ci ha fatto il nido. La spada è quella piantata davanti alla statua: fin dove stava nel basamento la pietra è rimasta chiara.
  - In `capi.gd` resta la fiamma al posto della testa (un quadrato solo, pelle `capo_giurato_fiamma`: cinque lingue fuse, va in su anche quando lui si china), una luce quasi bianca
    e le faville. Tutto il chiarore sulle spalle, sulla lastra e sul nido lo calcola la pelle.
  - La pioggia gli batteva sempre dallo stesso lato (`PIOGGIA`, alle spalle a sinistra): lì muschio, licheni e righe nere. Il muschio è un tappeto dipinto (`tappeto`, `verde`), non
    una forma. Le braccia sono scolpite tese ma mille anni le ha tenute giù: `in_giu` riporta il punto a com'era allora, sennò acqua e muschio andavano di traverso.
  - Le righe del giuramento si spengono una a una con `ferite`, e una luce le percorre: le rilegge. La scrittura è inventata (`lettera`): attenti a non rifare F e H.
  - **Trappole**: il colore della pietra si giudica solo nel gioco vero. Il grigio caldo che nel bestiario pareva giusto, al sole del Tempio diventava panna, e di notte lilla
    (la passata finale dà a tutti i grigi la tinta viola del cielo): ora `nudo` è grigio-azzurro col verde più alto del rosso, e di notte la pelle toglie un quinto del rosso.
    Senza grana, da vicino, pareva gesso (`grana`: tre misure che si danno il cambio con la distanza, coi pori tondi; su assi storti, perché il rumore a soglia sulle facce
    piatte fa trattini in fila); le righe nere dell'acqua partono da un orlo preciso (`strie`: collare, cintura, cresta, ginocchio), sparse a caso non raccontano niente; la
    ruggine mescolata a una pietra chiara diventa rosa (si moltiplica), e sulla catena sta nelle conche, col dorso di ferro scuro: a macchie sparse pareva pelle di leopardo, o
    lava; una frattura solo ondulata è un foglio strappato (va a facce e spigoli, e dietro dev'essere piena); le `schegge` di `Coccio.fine` seguono i quadri del rumore e su uno
    stinco liscio paiono finestrelle (`_logora`: tre rumori insieme); fiamme solo sommate, di giorno, fanno un cono bianco (`blend_premul_alpha`, orlo scuro), e senza
    `fog_disabled` la nebbia si somma a tutto il quadrato, che di notte contro il cielo si vede; quando corre la lastra gli si china sul collo e tagliava la fiamma di netto (in
    cima il quadrato viene un poco verso chi guarda); una gemma piccola perde il tondo coi triangoli: il bordo lo disegna la pelle.

## I giganti scolpiti (Blocco 39, tre su cinque)

Colosso, Dormiente e Guardiano delle Porte erano lo stesso modello comprato, ricolorato tre volte; la Madre era la tigre tinta di verde. Fatti il 25 dicembre, entrati il 31 (l'agente
si era fermato col limite della settimana: il lavoro è stato ripreso dalla sua copia e unito al ramo nello stile antico).
- **Colosso Ardente**, «la fornata andata male»: una fornata intera dell'esercito di terracotta fusa in un corpo solo. Si riconoscono elmi, facce, scudi, lance; la bocca del forno è il
  petto, con lo sportello che pende da un cardine (`Capi.Sportello`) e il cuore che batte dentro (`Capi.Batticuore`, gli stessi tempi di `capo_colosso.gdshader`). Cade in cocci.
- **Il Dormiente del Lago**, «l'isola che si è alzata»: metà pietra levigata dall'acqua, metà muschio, con un pino e un tempietto sulla spalla e una barca rimasta impigliata; l'acqua
  gli cola ancora di dosso (`acqua_dormiente.gdshader`), gli occhi si accendono quando li apre (`Capi.Sveglio`).
- **La Madre delle Canne Cantanti**: una tigre cava, intrecciata di bambù vivo e di canne vecchie, col canneto sulla schiena (`Capi.Canneto`). Le strisce sono fessure: quello che ci si
  vede dentro è il vuoto, calcolato lungo lo sguardo (`vuoto()` in `capo_madre.gdshader`). **Da rifinire**: quel vuoto è ancora troppo chiaro e da vicino il corpo sembra di smeraldo
  pieno (il 31 l'ho scurito, non basta); `Capi.APPESI` è vuoto (campanelli e tavolette votive non sono ancora appesi).
- Come sono montati: `Mostri.gigante` (`mostri.gd`): ossa e gesti di una creatura importata (`gesti`: golem, tigre), pelle a gusci come i guerrieri vuoti (`rompe`), quello che nel file
  sta fuori dallo scheletro lo appende `capi.gd` (`Mostri._gusci`). Scultori: `tools/effetti/giganti*.py`, `gigante_colosso.py`, `gigante_dormiente.py`, `gigante_madre.py`.
- **I pesi presi in prestito** (31 dicembre): la Madre prende i pesi delle ossa dalla pelle della tigre, che elenca le ossa in un altro ordine da quello dello scheletro. Scambiati, quasi tutto il
  tronco seguiva l'osso sbagliato: ferma non si vede, in cammino il petto se ne andava con una zampa. Si passa sempre dal **nome** dell'osso, mai dal numero della colonna.
- **Il passo si rifà sui piedi veri**: con quello della tigre le sue dita, più lunghe, a ogni falcata aravano la terra (5 cm nella scultura, 14 nel gioco). `PASSI` in `gigante_madre.py` lo
  ricalcola sulla sua pelle con `tools/gesti/andature.py`; `fitto` è quante pose per quadro (fra una posa e l'altra il piede toccava), e il file si importa a 90 pose al secondo
  (`animation/fps` in `creatura_madre.glb.import`), sennò Godot ne butta due su tre. Si rifà tutto in 12 secondi: `python3 tools/effetti/giganti.py madre`, poi `importa.sh` e `bestie.sh madre_canne`.
- **Dove si desta la Madre**: in una radura sua, fra canne che suonano da sole quando sta per arrivare (`note/mondo.md`, «La Radura delle Canne Cantanti»). Prima era in mezzo al bambù fitto e non la si vedeva. Un boss così grande vuole
  almeno venti metri senza fusti attorno: il suo colpo largo arriva a quattordici.
- **Non fatto**: il Guardiano delle Porte (Lian sta fra «I morti velati», in fondo). **Non visti**: il Dormiente e la Madre mentre muoiono; i tre con molti giocatori attorno.

## Gli obelischi (Blocco 38)
L'idea comune ai dieci: **ogni pietra tiene prigioniera una voce**. Perciò un obelisco è una gola di pietra aperta da cima a fondo, con un nucleo di cristallo che trema in fondo; addosso
ha il **bavaglio** di chi ha provato a zittirla; attorno la terra che ha spaccato venendo su. La luce esce solo dalla gola e dalle spaccature. Mai cerchi a terra, mai cristalli in orbita.

| id | che cos'è | il bavaglio |
|---|---|---|
| `obelisco_minore` | la pietra che ulula: un lupo col muso alla luna, testa girata di 40 gradi | fune di paglia con le strisce scritte |
| `obelisco_abisso` | il cuore: colonne di basalto come costole, mani di terracotta dal basso | lance di ferro e catene |
| `obelisco_canne` | il flauto: canne giganti di pietra, le note salgono una alla volta | stracci e corde nelle bocche |
| `obelisco_giada_marcia` | la giada marcia: lucida a sinistra, mangiata dai funghi a destra | graffe d'oro a coda di rondine |
| `obelisco_sabbia` | l'ocarina: una pinna di arenaria avvitata, coi fori da cui cola la sabbia | due tende arrotolate, una tromba d'ottone |
| `obelisco_miraggio` | il fulmine di vetro: quattro fette che non si toccano, una c'è solo ogni tanto | catene d'oro con gli specchietti |
| `obelisco_cenere` | il mucchio dei giuramenti: tavole scritte e mani alzate senza dita | catena e sigilli di cera nera |
| `obelisco_trono` | lo schienale: parente del trono delle Vestigia (stesso segno, stesse teste di drago) | un telo da re |
| `obelisco_ninfee` | il boccio d'alabastro, che a ogni ondata si apre di un giro di petali | cordoni rossi con le campanelle |
| `obelisco_specchio` | la guglia al contrario: la punta sfiora terra, la radice sta in alto | cerchi d'argento scritti, uno spezzato |

- **Come si rompe** (`godot/script/obelischi.gd`, classe `Obelisco`, e dentro `Pietra`). Il server chiama le ondate a 80, 60, 40 e 20 su cento di vita: a 80 salta il bavaglio, a 60 il primo
  lastrone davanti, a 40 la cima, che **resta sospesa** a girare piano, a 20 il resto: il nucleo è nudo e batte in fretta. Morta, il nucleo scoppia e quello che era sospeso cade; i pezzi
  passano al mondo, restano a terra trenta secondi e poi affondano. Se la si lascia stare il server le ridà la vita e la pietra **si ricompone**, all'indietro.
- **Una mesh sola, un disegno solo**: il numero del pezzo sta in `UV2.x` e il volo lo fa lo shader (`obelisco_volo.gdshaderinc`), che riceve per ogni pezzo perno, arrivo, asse e angolo da
  `dati/obelischi.json`. Lo script tiene solo i secondi passati da ogni rottura (parametri d'istanza `rotture`, `vita`, `posto`). Niente nodi per pezzo, niente fisica.
- Gli shader: `obelisco_guscio` (la pietra e il bavaglio, tutte le materie), `obelisco_cuore` (i cristalli), `obelisco_carte` (strisce, cenere che sale, gocce). I colori dei vertici e i codici
  di UV sono scritti in cima a `obelisco_guscio.gdshader`. Le tinte di ognuno in `PELLI`.
- La luce vera (una sola) non illumina la pietra (livello `VOCE`): sennò si tinge tutta del colore della voce. Quella che esce dalle spaccature è già calcolata nella mesh, con le sue ombre.
- Il meta `bocca` (metri della figura) è il punto della gola da cui escono i nemici chiamati.
- **Per scolpirli** (Python e numpy, un filo solo; la bozza da uno a nove minuti, il pezzo fine una ventina): `python3 tools/effetti/obelischi.py --tieni CARTELLA --solo id --bozza --foto CARTELLA` (bozza col suo foglio), senza `--bozza` il pezzo fine, `--rimonta` rimette insieme
  `godot/modelli/obelischi.glb` e i dati, poi `tools/banco/importa.sh`. Le ricette stanno per regno (`obelischi_piana.py`, `_selva`, `_distesa`, `_vestigia`, `_lago`), gli attrezzi comuni in
  `obelischi_attrezzi.py`, il taglio in pezzi in `spacca.py`. Nella cartella di `--tieni` devono esserci tutti e dieci, sennò il modello non viene scritto: chi parte da zero li rifà tutti.
- **L'undicesimo**: una formula che rende la distanza dalla superficie, la scatola in cui sta, e un dizionario con le `rotture` (dove si spacca, quando, dove cade), le `aggiunte` (il bavaglio), i
  cristalli del `cuore` e le `fonti` di luce; poi una riga in `obelischi.py` e una in `PELLI`. Da sapere: i mostri nascono girati a caso, perciò la pietra si deve riconoscere da almeno tre
  lati su quattro (si guarda col foglio dai quattro lati); una rottura che tocca una parte sola vuole `limita`; quello che sta per terra deve finire sotto i 70 cm prima del bordo della scatola.
- **Nello stile antico** (1 gennaio) la pietra la dipinge `antico_obelisco`, il prigioniero `antico_voce` (un coccio nero con vene sottili di brace che salgono: i cristalli accesi erano al neon), strisce e cenere `antico_carte`: prendono il posto
  dei tre di sopra con gli stessi parametri (`Antico.RIFATTI`). Che pelle dipinta porta ogni pietra lo dice `trama` in `PELLI`. Le crepe seguono celle **storte** (diritte erano un circuito stampato), le vene restano sottili (larghe, metà e metà,
  erano un leopardo), e i segni scritti respirano uno per volta.
- Per guardarli: `tools/banco/scena.sh prova_mappa nome --mappa=regni --ore=13,22 --fov=28 --posto=-200:-168 "--rassegna=a:obelisco_minore*0.85+obelisco_abisso^"`: `*0.85` = ha perso l'85% della vita, `^` = chiama i suoi, `!` = muore quando tocca
  al suo gruppo (il bestiario mostra solo lo stile di prima).
- **A che punto sono** (1 gennaio): **fini tutti e dieci**, da 18 a 28 mila triangoli. Il Miraggio è diventato **un fulmine solo, piatto, spaccato in quattro** (`SCHEGGIONI` in `obelischi_distesa.py`): prima, da lontano, erano quattro sassi uno sull'altro.
  Chi ha tante parti fuse insieme (le costole dell'abisso) si snellisce in più riprese (`spacca.py`). Alla giada marcia resta una scheggia che galleggia nell'ultima rottura

## Blocco 12 (fatto): un boss del mondo per ciascuna delle due zone nuove
Stesso sistema degli altri tre (`BOSS_MONDO` e `mecc` in `shared/altolivello.js`: nessun codice nuovo nel server).
- **Colui che Sedeva** (`colui_che_sedeva`, liv. 56, 430000 vita, sulla terrazza del tempio delle Vestigia, 0/28): l'ultimo
  re. Armigeri al 70%, officianti e cenere a terra al 40%, furia al 15%; lanci «Editto del Trono Vuoto» (ad area, da
  interrompere) e «Spada del Giuramento»; anello «In ginocchio» (stringersi). Figura: scolpita nel Blocco 33 (vedi «I capi
  scolpiti»). Pezzi unici del 55: Corazza dell'Ultimo Giuramento, Corona di Colui
  che Sedeva, Passi sulla Cenere; trofeo Sigillo Reale Spezzato; impresa «Il trono resta vuoto», titolo «Senza Re».
- **Il Dormiente del Lago** (`dormiente_lago`, liv. 64, 540000 vita, nelle acque dell'est, 62/62): le mani di pietra
  del lago sono le sue. Serpi al 75%, sacerdoti e gorghi al 45%, furia al 15%; «Marea del Risveglio» e «Palmo di
  Pietra»; anello «Onda Capovolta» (alterna stringersi e allontanarsi). Figura: il golem importato, 6,6 m, in pietra
  chiara bagnata con vene e gemma d'acqua. Pezzi unici del 60: Veste dello Specchio Quieto, Diadema del Dormiente,
  Passi sulle Acque; trofeo Scheggia del Palmo di Pietra; impresa «Buonanotte», titolo «Veglia sul Lago».
- Misura (`node tools/sim/boss.mjs`, velocità 3, una prova, bot perfetti con pezzi comuni): Colui che Sedeva in due
  204 s (in tre, con 560000 di vita, 267 s: per questo è sceso a 430000); Dormiente in tre 168 s (con 680000: 247 s).
  In linea con gli altri (146-178 s in tre, 208-256 in due). Nessuna furia.
- `altolivello.mjs` 33/33 (l'elenco dei boss ora ne ha cinque). L'impresa «Cacciatore di leggende» resta sui primi tre.
- Visti in gioco col server: i due boss comparsi al loro posto (`/boss id`), l'annuncio in chat, la mappa grande con
  le cinque mappe lontane e i tempi dei boss, la finestra della guida con le due mete nuove, la finestra delle Imprese
  coi cinque boss, la missione `c37` offerta a un personaggio del 60. **Non visti**: i combattimenti veri (solo coi bot).
  Da sapere: `famiglie.mjs` con la macchina molto carica può fallire una verifica a tempo (rilanciata da sola passa).

## Livello alto: boss del mondo, Forgia, stagioni dell'Arena, imprese (fatto)
Richiesta: contenuto dal 30-40 in su e ragioni per rigiocare. Dati in `shared/altolivello.js` (nessun import: `data.js`
aggiunge `MOBS_ALTO` a `MOBS`, `OGGETTI_ALTO` a `ITEMS` ed esporta `PROVE = { cripta: DUNGEON, forgia: FORGIA }`), logica
in `server/altolivello.js` (installato su World come `mappe.js`/`missioni.js`), client in `godot/script/altolivello.gd`.
- **Meccaniche dei boss** (campo `mecc` del mostro, `bossMecc`): fasi a soglie di vita (annuncio, `rinforzi`, `furia`,
  `zoneOgni`), lanci interrompibili a rotazione (usano `m.cast` di `updateMob` con `def`: interrotti tolgono `post` di
  Postura), terra che si apre sotto ogni giocatore con pozze ardenti (`warn` → colpo, `hazard`; `this.pozze`; si vede come dice
  `note/effetti.md`, «Gli avvisi a terra»), anello attorno al boss (`lontano` = allontanarsi, `vicino` = stringersi, fx `warn` con `in: 1`), corazza (`scudo`: danni −85% finché i
  servitori sono in piedi, poi Squilibrio; `m.riduzione` in `mitigate`), **furia a tempo** (`furiaS`, `FURIA`: onda ogni
  2 s e cure ricevute −75%, `antiCura` in `heal`). Senza avversari per 6 s un boss con `mecc` torna al suo posto e si
  ricompone (niente vittorie rinascendo sul posto). Stato al client ogni 0,5 s (`boss`: fase, corazza, secondi alla furia).
- **Boss del mondo a tempo** (`BOSS_MONDO`): Colosso Ardente (liv. 32, Valle delle Braci a nord, 0/206; modello
  `terracotta` ×2,8 color brace), Madre delle Canne Cantanti (liv. 40, Selva; `tiger` ×2,6 verde giada), Re del Miraggio
  Rosso (liv. 50, Distesa; `general` ×2,5 rosso sabbia). Ogni 45-75 min, avvisi a tutti 5 e 1 minuto prima e alla
  comparsa, `boss_mondo` (elenco con posizione e conto alla rovescia: teschio sulla mappa grande e sulla minimappa). Se
  nessuno lo sfida se ne va dopo 20 min. Premi personali (`premiBoss`) a chi ha almeno 20 s di presenza in combattimento
  entro 45 m o il 3% dei danni: 2 pezzi della classe (Rari o meglio), 25% un **pezzo unico** del boss (garantito alla 4ª
  uccisione senza: `ch.pieta`) con due bonus fissi (`fissi`), trofeo, essenze, gemma, tael, 6% di livello. I pezzi unici
  (`boss` nella voce) sono esclusi dal bottino normale (`bottino.js`). Le arene dei boss restano libere dai branchi.
- **Prove**: `node tools/prove/altolivello.mjs [porta]` (33 verifiche). **Taratura**: `node tools/sim/boss.mjs --boss id
  --vie fulmine,arco,tempesta [--livello N] [--goffi] --porte 3977-3978` (bot di `farming.mjs`, ora anche modulo: rinascono
  sul posto, interrompono, schivano). Misura (velocità 3, una prova, equipaggiamento comune +0 del livello del boss):

  | boss | 3 bot | 2 bot | 1 bot |
  |---|---|---|---|
  | Colosso (32) | 155-167 s (goffi 118 s, 4 morti) | 208 s, 1 morto | furia a 300 s, muore, boss si ricompone |
  | Madre (40) | 146 s | 216 s | furia, al 80% |
  | Re (50) | 178 s | 256 s, 2 morti | furia, al 77% |
  | Yan (38, fuori dalla Prova, 180000 vita = sigillo +2 per 4 giocatori) | 70 s | — | 208 s |

  Il bot è perfetto e a latenza zero: i giocatori veri ci metteranno di più. Da sapere: i bot «goffi» (che non schivano)
  battono il Colosso bevendo più ginseng (le pozioni non hanno ricarica: è il limite del sistema), la Forgia non è stata
  misurata in una Prova vera con la scala del sigillo.

- **Dal 27 dicembre** i boss saltano altrove (`salto`), vanno in ginocchio quando sono Squilibrati, e i cinque del mondo hanno il 20% di vita in più: `note/combattimento.md`, «Contro un boss si scorre». Un boss nuovo prende tutto da sé se ha `salto` nei dati;
  i suoi segni a terra vanno fatti con `segnoBoss` o annunciati con `segna`, sennò chi ne esce per un soffio non se lo vede riconosciuto e i colpi ci riportano dentro.

## La mischia (`server/mischia.js`)
- Ogni mostro corre dritto al bersaglio e si ferma alla sua portata: un branco finiva tutto nello stesso punto, uno dentro l'altro. Adesso chi ha un compagno
  addosso gli scivola di lato **girando attorno al bersaglio, alla stessa distanza**: resta a portata e non perde colpi (provato: gli stessi 78 in venti secondi).
- Lo spazio viene dalla stazza (`radiusOf`), di lato conta il doppio che in fila; chi pesa di più cede meno; chi lancia, chi è stordito e i boss non si spostano. In
  tanti ci si stringe (`stretto`), sennò si spingerebbero in eterno. Nelle Prove nessuno entra nei muri.
- Le tecniche ad area restano piene: sono tutte cerchi di 4,5 m o più attorno a chi le fa o al bersaglio, e il branco sta entro 3 m da chi lo combatte. Una tecnica nuova
  **a ventaglio** invece prenderebbe meno nemici di prima: tenerne conto.
- Prova: `node tools/prove/mischia.mjs` (19 controlli, due secondi, senza porte).

## Il fantoccio d'addestramento (25 dicembre)
- **L'idea**: lo hanno fatto le reclute ed è la caricatura del Generale Senza Volto: lui le facce le ruba, loro gliene dipingono una nuova ogni volta che la pioggia lava la vecchia (la ciotola d'inchiostro col pennello è ai suoi piedi). Una
  pentola ammaccata per elmo, mezza corazza a cui mancano le piastre, scudo e spada di legno legati alle braccia di paglia, le frecce di chi ha mirato male, le tacche di chi conta i colpi. Ce ne sono due in ogni villaggio (`VILLAGE_LAYOUT.dummies`), e `/spawn fantoccio`.
- `tools/effetti/fantoccio.py` (attrezzi e materie di `borgo.py`, tre secondi) → `modelli/fantoccio.glb`, tre forme: piede, corpo, testa. `script/fantoccio.gd` (`Fantoccio extends Personaggio`) le muove: `colpito()` spinge il corpo dalla parte opposta a chi ha
  colpito (`colpito_da`), una molla lo riporta su in un paio di secondi, la testa arriva dopo e gira sul collo (tanti colpi di fila: un giro intero), la paglia salta verso chi ha colpito. Da fermo `_process` è spento.
- La faccia sono pennellate vere (`segno`), posate sulla pelle del sacco: per un'altra faccia si cambiano le spezzate in `testa()`.

## I tre Esattori (26 dicembre)
(Come si combattono: `incursioni.md`. Qui le figure.)
Richiesta: «i boss devono essere esageratamente epici e iconici, grandi e con effetti», poi «stile simile a Hexen, in quello stile con una trama giapponese». Chi sono: `note/storia.md`. Non sono mostri:
niente entità, vita né urti; compaiono con `apparizioni.gd`.
- **Le forme** le scolpisce `tools/effetti/esattori.py` (un minuto e mezzo tutte insieme, solo numpy, un processo per forma: funziona anche su Windows) → `modelli/esattori.glb`. Due modi: `scolpita` a
  formula, come le statue, e `telo`, una superficie disegnata punto per punto con le coordinate della stoffa (vesti, maniche).
- **Il montaggio** è `esattori.gd` (`Esattori.crea("omote" | "nanashi" | "kotoba", opz)`, poi `entra`, `parla`, `cambia_faccia`, `batti`, `esci`). Quello che si ripete è una MultiMesh: 39 maschere, un migliaio di
  tavolette, 108 grani. Le facce della ruota sono cinque forme: vecchio che ride, Hannya, fanciulla, Tengu, spettro.
- **La faccia di chi gioca** (`_testa_di`): i triangoli della testa del corpo vero, coi lineamenti scelti già applicati, ingranditi tredici volte e ridipinti da `esa_volto.gdshader`.
- **Lo stile** è quello antico della Cripta, ma scritto negli shader `esa_*` e non tradotto (`Antico.FUORI`): il disegno si ferma su quadretti di `quadro` metri (10, 13 e 30 centimetri: visti dalla distanza
  giusta sono due pixel e mezzo di schermo per tutti e tre), pochi toni, luce a gradini in `light()`, niente lucido vero: il metallo è una macchia dipinta (`lustro`). Il fuoco è quello della Cripta.
- **Guardarli**: `anteprima_esattori.tscn -- --chi=omote --io=26 "--viste=nome:1,3.3,43:0,11,0" --cartella=…`; `--battuta=chi:testo` mette le bande come nel gioco, `--vis=…` prova i lineamenti.
- **Trappole**: con `diffuse_lambert, specular_disabled` un materiale METALLIC è nero; le derivate (`fwidth`) di una coordinata ferma a quadretti sono zero o enormi: le righe sottili si misurano in metri; i
  segni di pennello fatti di tratti dritti finivano per scrivere caratteri veri («albero»), perciò sono volute e uncini; raggi rossi tutti uguali attorno a un disco sono una bandiera, meglio una luna.

## Creature nello stile antico (1 gennaio)
Le figure mosse da codice (serpi, funghi, lanterne, ombre) erano palle e cilindri lisci, a tinte pastello: accanto ai villaggi a mattoni sembravano giocattoli. Si rifanno tutte con lo stesso sistema.
- **Le forme** si scolpiscono in Python (`tools/effetti/creature_FAMIGLIA.py`, solo numpy, un minuto) → `godot/modelli/creature_FAMIGLIA.glb`. Ogni pezzo porta nei colori dei vertici la luce delle pieghe e fino a tre materie.
- **La pelle** è una sola per tutte: `creatura_antica.gdshaderinc` (undici trame: carne, tela, pietra, legno, squame, osso, pelo, lacca, carta, bagnato, lamelle), con `creatura_antica` per i corpi chiusi e
  `creatura_antica_orli` per membrane, stoffe e carta (due facce, orlo a brandelli). Dipinge a quadretti con pochi toni, non è mai lucida, e una cosa che fa luce è brace, non neon. Una figura è un po' di colori e di
  numeri: `CreatureAntiche.materia(nome, {"prima": [colore, metallo, lustro, luce, trama], …})`, poi `metti(file, pezzo, materia, padre, …)`. `fitto` = quadretti al metro: 36-44 a misura d'uomo, di più per chi è ingrandito.
- **Regole**: il chiaro sta su un quinto della figura (osso, denti, lumi); ognuna **porta addosso una cosa vera** che ne dice la storia; la sagoma si riconosce a trenta metri; i colori si giudicano nella luce del gioco
  (`prova_mappa --rassegna`, `tools/banco/LEGGIMI.md`), mai nel bestiario. Chi si piega con le ossa porta in CUSTOM0/1 dov'è a figura ferma, sennò il disegno gli scorre addosso.
- **Il peso**: un mostro di branco al più 9000 triangoli in 7 pezzi, un'élite 16000 in 9, un boss 45000 in 14. Lo controlla `tools/banco/bestie.sh` (le vecchie avevano pochi triangoli ma anche 50 pezzi, cioè 50 disegni).
- **Serpi** (`godot/script/serpi.gd`, `creature_serpi.py`): un tubo solo, cucito a trenta ossa in fila che `_disponi` mette dove vuole a ogni fotogramma. Ogni osso si porta dietro il dorso di quello prima, così drizzandosi
  il ventre viene sul davanti e la pelle non si torce. Cappuccio e branchie sono una membrana su otto ossa loro, che si allargano di traverso. Ferme stanno arrotolate con gli occhi bassi, e sembrano un mucchio di corda.
  La Serpe delle Dune è una vipera cornuta col sonaglio d'osso; lo Sputabraci ha al collo il collare di ferro di una fornace, e la gola gli si accende prima di sputare; il Cobra dell'Eclissi ha la corona d'ossa e sul
  petto un disco di bronzo inchiodato; la Serpe del Lago è un'anguilla con la pinna lacera; il Serpente del Sonno Leggero porta la corda di paglia, le carte e lo specchio di chi voleva che continuasse a dormire.
- **Lanterne spiritate** (`lanterne.gd`; `tools/effetti/creature_lanterne.py` → `creature_lanterne.glb`; prima `Mostri.Lanterna`, la stessa cupola ricolorata): dieci cose diverse che qualcuno ha lasciato accese, l'elenco
  sta in testa a `lanterne.gd`. Chi ha `model: 'lantern'` senza ricetta prende `spirito_lanterna`. Il mantice di Yan è `Lanterne.Mantice` (lo chiama `Cripta.mantice_ardente`), le anime dei raid sono `esa_anima`.
  - Tre shader sopra `creatura_antica`: `_lume` (carta, bronzo, pietra rischiarati da dentro: `rischiara`, e `traspare` per carta e tela), `_pende` (catene, stracci, radici: un pendolo per pezzo, scritto nelle UV), `_fuoco`
    (lingue a quadretti, niente aloni). Nessuna luce vera addosso, un colore di fuoco per specie.
  - I modi stanno nella ricetta: `china` quanto si rovescia nel colpo (1 sputa il fuoco dalla bocca in cima, poco chi ha un volto o un tetto, -1 la campana che arriva con la bocca), `soffia` quanto divampa (poco sotto un tetto,
    sennò lo buca), `spinge` quanto il fuoco esce in avanti, `punta` che cosa tocca, `gancio` attorno a che cosa oscilla, `vuota` chi si affloscia invece di rovesciarsi.
  - **Trappole**: una mesh che apre lo shader (la fiamma: quattro vertici nello stesso punto) misura zero, e `Personaggio.alleggerisci` la spegneva a trenta metri: `visibility_range_end` e `custom_aabb` si dicono a mano. Il velo di Tenebra
    («sempre notte») è una seconda pelle senza buchi e copre gli strappi fatti col `discard`: le lanterne hanno la meta `ten` e non lo prendono.
  - Rifare un pezzo: `creature_lanterne.py --tieni CARTELLA --rifai --solo anima_sudario --foto CARTELLA`, poi lo script intero e `importa.sh`. Il mantice `bestie.sh` non lo conosce (nasce in `entita.gd`): si conta a parte.
  - **Da guardare**: lo spirito della fornace da dietro è quasi una sagoma nera; `esa_anima` non porta più la sua lampada, e nel raid va vista quando è Squilibrata.
- **I morti velati** (`ombre.gd`, `tools/effetti/creature_ombre.py`): la Velata della Cripta, il Velo di Spore, l'Anima del Miraggio, Lian e le armi dei caduti. Le ricette stanno in `Ombre.CHI` e `Ombre.CADUTI`; chi ha `model: 'shade'` senza
  ricetta è una Velata. Lo Stendardo e le due armi li muove ancora `famiglie.gd` (`ArmaErrante`).
  - **Le stoffe pendono davvero** (`creatura_antica_ombre.gdshader`): nelle mesh UV.x dice quanto un punto è sciolto (2-3 = sabbia che cola), UV.y quanto è strappato. Ogni pezzo è una `Ombre.Sciolta`, un peso con una molla: `molla` e `aria` basse =
    pesante e lento (Lian 13 e 4,2), alte = svelto (Miraggio 60 e 8).
  - **Lian**: la maschera rotta, la falce di luna incatenata che la segue in ritardo, le mani che stanno nelle maniche ed escono solo nei gesti. Nella carica la scheggia si stacca, e torna a casa col colpo; morendo si spegne e affonda.
  - **Armi dei caduti**: una mano d'osso che non ha mollato, e al posto del braccio un fuoco fatuo (`Ombre.fatuo`). Lo Stendardo addormentato è una bandiera qualunque; sveglio gli ardono gli orli (`arde`) e le orbite. Lo stemma è la ruota delle nove
    lame attorno a un posto vuoto.
  - **Trappole**: sulle stoffe `macchie` oltre 0,4 fa una tuta mimetica; una fiamma fredda vuole la tinta in lineare e `cuore` 0,12 (`antico_fiamma.gdshader`), sennò sembra una candela; un guscio sottile non si alleggerisce (la maschera di rame cava
    pesava 3616 triangoli, piena 1050); due braci tonde nelle orbite diventano occhi da pupazzo, meglio tizzoni storti sotto l'arcata.
  - **Da guardare**: il Velo di Spore da dietro ha la testa tonda; nel secondo attacco la stoffa dello Stendardo passa davanti all'asta; le lame viste di taglio sono sottili.
- **Il Micelio e il Fiore di Luna** (`funghi.gd`, `tools/effetti/creature_funghi.py`): il Saltafungo è un ceppo spaccato a saetta sotto un cappuccio di cuoio, col campanello e il sandalo di un pellegrino; il Soffiaspore un
  mantice di pelle con la bocca ricucita e il sigillo strappato; il Patriarca un tronco sotto tre tettoie da pagoda, col teschio e il cappello di chi si è seduto lì; il fiore nasce da un cranio. Una brace per specie, in fondo a
  una spaccatura (`creatura_antica_fungo`: nelle UV di quanto si sposta il labbro, istanza `apre`).
  - **Una fessura accesa**: a mandorla con le labbra lisce sembra carne, due crepe accese sembrano occhi, un mucchio tondo una pupilla. Il legno si spacca a saetta, orlo a scaglie, attorno carbone; la brace di una bocca è un
    letto basso da un angolo all'altro, col buio sopra. Questi difetti si vedono nel posto vero, non nella scena spoglia.
  - **Versioni leggere**: `Antico.figura` mette `lod_bias` 0,45 e Godot, semplificando, non guarda i colori dei vertici: barba e teschio si rovinavano senza risparmiare niente. `creature_funghi.glb.import` ha
    `generate_lods=false`: tenerlo. (`creature_serpi`, `creature_ombre` e `creature_lanterne` ce l'hanno ancora acceso.)
  - **Luci fredde**: `antico_post` porta verso la terra verdi, azzurri e viola se il canale più alto non supera 0,55-0,85 e la saturazione 0,35-0,65; un azzurro debole diventa grigio. Poca luce, ma forte e vicina alla sorgente.
  - Il fiore vive solo nella sala della Dama, a tredici metri da lei: si giudica lì. Lo fanno trovare la luce che passa fra le nervature e i semi che salgono (`_polline`), niente aloni.
  - `--tieni` di `creature_funghi.py` riusa i pezzi già scolpiti anche se lo script è cambiato: prima di consegnare si ricostruisce tutto da zero.
  - **Da guardare**: la brace del Patriarca resta nascosta dalla barba di tre quarti; morendo, il suo cappello resta piantato come un ventaglio; i funghi addormentati sono bruni sul bruno della Selva.
- **Trappole**: le facce di una mesh fatta da codice vanno in senso orario viste da fuori (al contrario si vede l'interno del tubo, e sembra solo «troppo scuro»); uno strappo a quadretti sembra un'immagine rotta, perciò gli orli
  sono lisci e a quadretti è solo la pittura; il ventre che guarda chi combatte va dipinto come se fosse «sopra», sennò resta nero.
- **Il pelo delle bestie** (`bestia.gdshaderinc`, `tratto`): mattoncini larghi due centimetri e lunghi sei, stesi lungo il verso del pelo e sfalsati da una fila all'altra; ognuno ha un tono solo. Le pennellate lisce di prima, coi
  pochi toni dello stile antico, si fondevano in chiazze piatte da cartone animato. L'asse del tratto si sceglie fra quelli distesi sulla pelle: dove il verso guarda in faccia chi gioca (il muso dell'orso) se ne vedevano le teste,
  e parevano mattonelle. Nelle figure ingrandite i tratti sono più fitti, così a schermo sono larghi uguale. La giada del leone è a riquadri con la sua grana.
- **Oro, bronzo e colori pieni** (`metallo_vecchio` e `tinta_vecchia` in `comune.gdshaderinc`; li usano guerrieri vuoti, boss, giganti e obelischi): il traduttore dello stile antico toglie i riflessi, e un oro senza riflessi è una
  tinta gialla di plastica. Il metallo è bruno, chiaro solo dove si consuma. I colori hanno un tetto, e i freddi (menta, azzurro, viola) perdono un terzo: a far sembrare un boss un giocattolo erano loro più di ogni altra cosa. Una
  tinta nuova di un boss si sceglie cupa (al più 0,6 nel canale più alto) e si guarda di giorno, che è quando stona; di notte perdona.
- **Le creature importate** (`creatura.gdshader`): `tinta` e `grigio` le portano nel mondo; `bordo` e `accesi_notte` bassi, sennò di notte hanno un filo di neon attorno.
- `prova_mappa --rassegna=gruppo:eroe@lama@20@f+…` mette in fila anche chi gioca (classe, livello del destriero, sesso): 0 = a piedi.
