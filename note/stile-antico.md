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
- **Terreno**: `tools/antico/terreno.py` riduce i sedici riquadri dipinti a 256 pixel (erano 128) e li ferma sulle loro terre (`texture/antico/terreno.png`); `Antico.terreno` ne fa la pila. Un materiale solo per pixel.
  Dove un pixel del dipinto ne copre tanti dello schermo (pendii, visuale bassa) `antico_terreno` rilegge lo stesso riquadro quasi cinque volte più fitto (`presso`, `mosso`, `minuto`): ciuffi e foglie al posto dei quadretti. Il peso non cambia.
  Tre riquadri (31 dicembre) sono **dipinti a mano** lì dentro, `A_MANO`: la sabbia di fiume, la neve (crosta di vento, ombre d'ardesia: la stessa scala dei tetti del Borgo dell'Aurora, `FREDDA`) e le dune rosse, che ridotte a 128 pixel erano strisce da zebra e righe nere. Una macchia grande e scura
  si vede ripetere ogni cinque metri: contrasti larghi bassi, il disegno nel minuto. Gira anche senza Blender: `OMP_NUM_THREADS=1 python3 tools/antico/terreno.py`, poi `tools/banco/importa.sh`.
- **La roccia** (1° gennaio) è una sola per monti, rupi, massi, isole sospese e rovine: `tools/antico/roccia.py` la dipinge (numpy, quindici secondi: pezzi rotti e inclinati, luce da un lato solo, mensole interrotte, colature) in
  tre versioni, *spaccata*, *col muschio* (Selva) e *a strati* (Distesa). Ne escono due misure: il riquadro da toccare (cinque metri, strato 5 del terreno) e il **versante** (`rupe.png`, quaranta metri), che da vicino resta come chiari e
  scuri larghi e da lontano prende il suo posto. Prima il riquadro da cinque metri si ripeteva fino in cielo: ogni orizzonte era un muro a secco alto cento metri.
  - `roccia_antica.gdshaderinc`: `ra_roccia` (da vicino a lontano **sfumando**: a pixel sparsi è un retino), `ra_versante` (due posture del riquadro, e dove si incontrano vince la più chiara: il taglio cade sugli spigoli e la
    ripetizione non si vede), `ra_piega` (costole e canaloni larghi decine di metri fatti **girando la normale**, senza un triangolo in più). L'alfa di `rupe.png` dice dove la roccia fa da mensola: lì stanno neve, erba e muschio.
  - Il terreno la usa in `antico_terreno`, tutto il resto in `antico_rupe` (al posto di `rupe.gdshader`). Sotto i cinque metri (`passo`) è un masso, e prende il versante rimpicciolito quattro volte: la grana da parete, su una cosa alta
    un metro, erano quadrettoni chiari.
- **Le cose scolpite** (1° gennaio): statue, tombe, ossa, colonne, legno morto, pietra squadrata, nastri, drappi, fiori, ninfee, fiamme e lumi hanno ognuno il suo shader, `antico_<nome>` al posto di `<nome>` (`Antico.RIFATTI`,
  stessi parametri: le ricette restano quelle). Passate per il traduttore erano gesso a quadretti col muschio mimetico e le rune al neon.
  - Le **pelli** stanno in una pila sola, `texture/antico/scolpite.png`, dipinta da `tools/antico/scolpite.py` (otto riquadri da 256 pixel, 80 al metro): pietra, marmo, osso, bronzo, ferro, legno, muschio, tela. Non sono colori,
    sono **dati**: R il tono (0,4 = la tinta della cosa), G dove sotto c'è altro (lichene, verderame, ruggine, legno nudo), B il rilievo, A le macchie larghe. Il colore lo mette la ricetta: `antica()` lo porta fra le terre, `rampa()` lo
    stende dal bruno all'osso (`pelli_antiche.gdshaderinc`). Ci si arriva col parametro globale `scolpite`: nessuno deve dare l'immagine al materiale. Una cosa nuova prende uno di questi shader e non serve altro.
  - Tutto si legge **al centro del pixel dipinto, luce compresa** (`al_centro`, `LIGHT_VERTEX`, `a_gradini`): l'ombra cade a quadretti interi. `LIGHT_VERTEX` sta un dito fuori dalla superficie, sennò sulle cose tonde l'ombra di sé stesse fa la scacchiera.
  - La pelle sta sulla cosa guardata dal suo lato, oppure segue la **venatura** se il modello ce l'ha (legno: UV in metri, attorno e lungo il ramo). `oggetti.glb` le aveva perse per strada e i tronchi erano di cartone liscio: se un legno
    torna liscio, si guarda prima se nel file c'è `TEXCOORD_0`.
  - **Le luci fredde** diventano lume di palude, le viola brace (`lume_antico.gdshaderinc`): rune, fuochi fatui, bracieri «spettro». Un lume cambiato si porta dietro la sua luce vera (`Fatui.LUME`, `Fuoco.TINTE`), sennò la fiamma è gialla e l'erba turchese.
  - **Il fuoco** (`antico_fuoco`): otto pose dipinte, dieci al secondo, le stesse di `Antico.fiamma()` (parametro globale `pose_fuoco`).
    Le dipinge `tools/antico/fiamme.py`: non un fluido vero, che a questa misura era un filo di fumo, ma calore portato da un'aria guidata che accelera, si stringe e fa vortici, e poi il giro di otto pose che si richiude meglio.
  - Su una striscia stretta la trama della tela fa i pioli di una scala: lì restano pieghe e macchie. Una stoffa pesante in una ricetta di pietra si accende con `"panno": 1.0` (il mantello sul trono vuoto).
  - Si guardano con `tools/banco/mondo.sh`.
- **Acqua a riva** (`antico_lago`): il fondo traspare a gradini e la schiuma è un merletto largo in **metri** (si divide la quota per la pendenza). Coi pixel sparsi a caso, da vicino, la riva friggeva di quadrati bianchi.
- **Cielo e luce**: `Antico.GIORNO` e `Antico.NOTTE`, tavolozze per zona al posto di quelle di `Tenebra`, che continua a mescolare ore e tempo. La passata finale (`antico_post`) porta i colori freddi verso la terra del posto
  (`TINTE`) e lascia stare rossi, ori e ciò che fa luce. Di notte chi gioca porta una torcia che trema.
- **Ciò che era a tinta liscia** (`Edifici._materia_piana`) prende una grana di pietra stesa sul mondo (`Antico.grana`, `texture/antico/grana.png`).
- **Interfaccia** (`stile.gd`): fondi d'ardesia (`texture/antico/pannello.png`), fili di bronzo a due luci, borchie. I nomi dei colori sono quelli di prima (NOTTE, GIADA…); i blu sparsi nelle finestre li converte `Stile.terra`.
- **La Cripta** ha stanze sue: `tools/antico/dipingi.py` (32 materie da 128 pixel in `mura.png`), `mattoni.gd`, `sale_antiche.gd` (una tavola, `VESTI`, dice le fasce dei muri di ogni ala). Le arene degli Esattori usano gli stessi
  mattoni (`sale_esattori.gd`). Forgia e Giardino hanno le stanze di prima, tradotte.
- Peso: la scheda video lavora meno di prima (piazza del Borgo, RTX 3070 Ti a 1280×720: 2,5 ms contro 4,9; 130 fotogrammi al secondo).

- **I villaggi** (31 dicembre): stessi mattoni all'aperto, `villaggio_antico.gd` e `cantiere.gd`; si leggono in `mondo.md`, «I villaggi a mattoni». Il Borgo dell'Aurora è fatto con lo stesso cantiere (`luogo_neve.gd`).
- **Manopole di `antico.gdshader`**, spente di loro: `ritagli` (da quello strato in poi dove l'alfa è zero non c'è niente: ghiaccioli, rami, orme) `fredda` (la luce azzurra resta azzurra anche sulla carta ambra) e `fini` (le luci forti hanno fino a sei volte più toni: sulla neve si vedevano gli anelli attorno a ogni
  fuoco). Le accende `Antico.villaggio(fermo, fredda)`. Il terreno i toni in più per le luci che non sono il sole ce li ha sempre.
- **L'aurora boreale** è nel cielo antico, sopra il Borgo dell'Aurora e basta: `tende` in `nubi_antiche.gdshaderinc`.
- **Le nubi sono dipinte** (1 gennaio): `tools/effetti/nubi.py` fa due quadri che si richiudono da sé, `nubi_falda.png` (la coltre in alto) e `nubi_banco.png` (i banchi all'orizzonte), con volume, lume e ombra in canali separati;
  `nubi_antiche.gdshaderinc` li stende a due velocità e li tinge con l'ora. Calcolate a soglie, le nubi erano campiture da carta geografica. Lo stesso file serve a tutta l'acqua ferma, che le rovescia (chi lo vuole definisce `NUBI_ANTICHE`).
  I **cumuli** sono lobi uno davanti all'altro, girati verso fuori, con l'orlo ad archetti che prende la luce: in certi punti l'orlo si legge, in altri si scioglie nella massa (`perso`). Fatti di palle erano mucchi di sassi.
- **Gli orizzonti sono dipinti** (1 gennaio): `tools/antico/monti.py` (numpy, un minuto) modella un paesaggio vero attorno a chi guarda, fino a sedici chilometri, e ne fa un giro d'orizzonte: pilastri (Selva, Arena), tavolati (Distesa),
  creste (Vestigia), cime innevate (Lago), più un quinto giro, la **città morta**, che si vede dietro il trono e, di notte, oltre i monti dei regni, con qualche finestra accesa. `monti.png` non ha colori: luce col sole a sinistra, luce col sole a
  destra, che cosa c'è sopra (bosco, strati, cenere, neve; per la città le finestre), quanto è lontano. I colori li mette `monti_antichi.gdshaderinc` secondo l'ora e l'aria. Prima erano tre sagome piatte. Una misura sola nelle creste: con sette ottave,
  di notte, un monte sembrava un bosco; e la neve solo in alto (di quota, non di pendenza), sennò da lontano è una nube.
  - **L'aria che li vela è quella della terra**, non quella del cielo: `Tenebra._aria_dei_monti` fa il conto della nebbia che si ha davanti (`aria_monti`), sennò dietro a un mondo scuro i monti sono carta illuminata. Col tempo brutto un
    colore parente (`velo_cielo`, `Tenebra._vela_il_cielo`) si stende anche sul cielo, di notte più chiaro: prima, col temporale, i monti erano chiari sotto un cielo nero. Più la nebbia è fitta più sale, e la sabbia si mangia anche le nubi.
- **Il tempo che fa** (1 gennaio; `tempo_antico.gd`, `antico_tempo`, `antico_schizzi`, `antico_radente`): pioggia, neve, cenere, sabbia e petali senza particelle. Ogni goccia ha un posto suo in una scatola che si ripete attorno alla visuale, e
  lo shader la sposta col vento; è **una cosa vera lunga quanto fa in un fotogramma**, due capi nello spazio, e la prospettiva la accorcia da sé quando viene verso chi guarda. Le strisce delle particelle di Godot restano lunghe da
  qualunque parte si guardino: la tempesta di sabbia era una pioggia di stecchini, e neve e cenere pallini sfocati. In più: la pioggia schizza a terra e fa i cerchi sull'acqua, la sabbia e la neve corrono rasente a pennellate seguendo le
  gobbe del terreno, di notte quello che passa vicino alla torcia prende luce. Pesa come prima. La tinta è sempre quella dell'aria di quel momento (`Tenebra.aria_ora`): un bianco o un giallo fissi si staccano dal posto.
  - Una riga più sottile di due punti dello schermo si rompe in trattini: si tiene larga e la si fa più trasparente. In `vertex()` `PROJECTION_MATRIX[1][1]` è **negativo** (la y è rovesciata): per misurare quanto è grande un punto ci vuole `abs`.
  - **Una uniform che si chiama come il parametro di una funzione inclusa gli passa davanti**, senza errori: `passo` in `tempo_antico.gdshaderinc` faceva diventare chiazze i fili di `pn_fitte(quante, passo)`. Nei file da includere, nomi lunghi, o col trattino in fondo (`spenta_`).
    Erano trentuno: le fiamme dei destrieri nascevano mezze spente, il rilievo dei boss prendeva la forza del lume, il Lago di notte rifletteva un cielo grigio. Ora li trova `tools/prove/nomi_shader.py`, che `shader.sh` chiama da sé.
- **Niente retinatura, da nessuna parte** (1 gennaio): né nel cielo né nell'ingresso. Un rumore più fine di quattro punti dello schermo lo diventa da sé: si ingrandisce a potenze di due con la distanza.
- **Le figure** (1 gennaio) erano piatte e sgranate, e le cause erano cinque: il velo a grani steso su ogni pezzo (`vela_corpo`, tolto: un disegno in meno a pezzo); la loro luce che veniva quasi dalla visuale (adesso di tre quarti e dall'alto,
  `Antico.verso_chiarore`, e c'è anche di giorno; `anteprima_prova.gd` ne tiene una copia uguale); pieghe del mantello più fini di un quadretto (ora larghe, dalla cucitura in giù, lise sul colmo e infangate all'orlo: la voce `"stoffa"` di
  `RITOCCHI`); le ombre morbide, che Godot fa a puntini (`traduci_tutti` le vuole nette); e il filo di luna azzurra sugli orli, che sul bronzo veniva lilla: `traduci` lo cerca in tutti gli shader e lo fa di polvere.
- **Quello che sta fra la visuale e chi gioca** (muri, alberi, tetti) non si buca più a puntini: si **strappa**, con l'orlo frastagliato che si allarga (`tr_strappo` in `traspare.gdshaderinc`). Chi fa uno shader nuovo che può coprire chi gioca usa quello.
- **Gli alberi** (1 gennaio; `antico_chioma.gdshader`, `tools/antico/foglie.py`): la fronda è dipinta foglia per foglia (fiori a cinque petali, mazzetti d'aghi, foglie d'acero a stella, foglie lunghe di bambù), coi rametti e qualche foglia
  secca, e si legge **così com'è**, senza quadretti da tre centimetri: di una foglia restavano due o tre quadri, cioè coriandoli. Da lontano si leggono le misure ridotte del dipinto. Tre cose che la tengono in piedi: le carte sono girate perché
  le foglie pendano (`cards` in `natura.py`); quelle viste di taglio se ne vanno (`di_faccia`), sennò il dipinto si allunga a strisce; e davanti alla lotta la chioma si apre **a ciuffi**, non foglia per foglia, che da lontano era un retino.
- **L'acqua ferma** (1 gennaio; `acqua_antica.gdshaderinc`, una sola per il Lago e per i laghi dei regni): scura come il tè, il fondo che traspare a riva, il cielo dipinto rovesciato, le folate che lo rompono in fili, una bava sottile a smerli.
  Prima il Lago aveva una fascia di puntini larga dieci metri e i laghi dei regni maglie celesti da piscina. **Regola**: su una distesa piatta niente toni a gradini e niente caso punto per punto; quello che cambia, cambia a chiazze (`macchie`).
- **Un triangolo voltato male non dà errori**: i funghi del mondo erano costruiti a rovescio, e al posto del cappello si vedeva il disco acceso delle lamelle. Per Godot il davanti è in senso **orario**. Se una cosa fatta a mano da
  `SurfaceTool` sembra piatta o bucata, prima di toccare lo shader si guarda lì.
- **L'orizzonte lilla di giorno** veniva da `fog_aerial_perspective`, che prende il colore dal vecchio cielo azzurro nascosto sotto il nostro: nello stile antico vale zero (`tenebra.gd`).
- **L'ingresso** (1 gennaio; `antico_soglia.gdshader`): una scala sola, dal nero al rosso all'osso; il blu non supera mai il verde, sennò gli aloni dei fuochi sulla notte azzurra vengono lilla. La stendono anche i ritratti nei riquadri.

- **I luoghi dei tre regni** (1 gennaio). Legno, argilla, tegole, stoffe e selciati dei luoghi scolpiti passano per `antico_borgo` (al posto di `borgo`, stesse materie nell'alfa dei vertici); la Fonte Lunare ha `antico_luna` (di giorno acqua
  di stagno che mostra il mondo a rovescio, di notte una luna d'osso) e `antico_filo` (i fili che salgono e il pelo della vasca).
  - **Fiori e foglie appesi** (albero delle campanelle, glicine): `tools/effetti/fronde.py` fa grappoli di carte con la fioritura dipinta (`fioritura.gdshader`, parametro globale `foglie`) al posto di migliaia di petali scolpiti: un
    quindicesimo dei triangoli, e da lontano non sono coriandoli. I petali che cadono sono `antico_petalo`: uno solo, che gira su sé stesso.
  - La **neve vecchia** di `antico_terreno` (`neve` = 1 dove il sesto strato è neve: nella Distesa e nelle Vestigia lì c'è arenaria): dove il vento l'ha portata via affiora la terra. Chiara com'era, di notte era un foglio bianco.
  - Ciò che ha un lume dentro (zucche, occhi, lanterne scolpite: `altro_luce` in una ricetta `scolpita`) è chiaro dove la buccia guarda chi guarda e scuro di brace verso gli orli. Tutto uguale era una sagoma ritagliata nell'arancione.
  - Una **macchia stesa a terra** si fa grande come si vede: la stella di brina, sessanta pixel su nove metri, era vernice; adesso sono nove stelle da tre metri.
- **L'Arena del Loto** (1 gennaio): era smalto cremisi e oro. Adesso è pietra vecchia con la lacca color sangue che si scrosta e il bronzo strappato via in più punti (`arena_antica.gdshaderinc`, usato da `antico_arena` il pavimento,
  `antico_arena_pietra` gli spalti e le porte, `antico_petalone` i ventiquattro petali, `antico_tamburo` tamburi e gong; `antico_carta` le lanterne). Il muschio sta dove non si cammina, la sabbia si raccoglie sotto il parapetto. Quando
  qualcuno cade, la brace corre nelle fughe dal cuore al bordo e sale nelle vene dei petali: è il momento dell'Arena, e deve vedersi anche di giorno (`prova_mappa --onda=0.8`).
  - Al posto delle quattro pagode, **quattro torri di guardia** (`torri_arena.gd`, a mattoni di `cantiere.gd`) col fuoco acceso in cima, che dal campo si vede sopra i petali; una è bruciata. Stanno in un nodo loro, «Torri», **fuori da
    «Arena»**: `Edifici.fondi` fonde le mesh di quel nodo e butta via la seconda UV, dove i mattoni tengono il materiale, e tutto diventa pietra grigia. Vale per ogni cosa fatta col `Cantiere`.
  - Di notte il cielo dell'Arena era viola: `chiaro_di_luna` aggiunge ovunque il colore di `alto` **portato a 1**, perciò di `NOTTE[mappa].alto` conta la tinta, non quanto è scuro.
- **Tronchi, canne, funghi e massi** (1 gennaio). `antico_corteccia` legge due pelli nuove di `scolpite.png` (8 `scorza`, 9 `ciliegio`; gli aceri prendono il legno) lungo il fusto: le UV dicono il giro e la lunghezza, e quanti metri fa il giro
  si ricava dalle derivate, **a ottave**, così i quadretti restano quadrati dal piede ai rami. Le canne si fanno nello shader (fibra, nodi col collare di cera, una su sei secca). I funghi del mondo sono riscolpiti (`Tenebra._mesh_funghi`: lamelle,
  anello, orlo strappato, e il loro livello leggero) con `antico_fungo`, che fa anche i cuscini di foglie. Sui massi la roccia «col muschio» dei versanti, rimpicciolita quattro volte, era una tuta mimetica: lì è sempre pietra spaccata, e il muschio sta
  solo sopra (`Rupi.materia`).
  - **Punti chiari sparsi uguali dappertutto** (i sassolini e i fiorellini dei riquadri del terreno) da lontano sono sale su una tovaglia: `terreno.py` li ferma a tre toni sopra la media del riquadro.
- **Il santuario del Lago** (1 gennaio, `santuario_lago.gd`, a mattoni): la pagoda e la campana da giocattolo raccontano adesso quello che dicono le missioni. Nella **sala**, aperta su tutti i lati, una ruota su cui si avvolgono
  cinque fili rossi: escono, passano su un cavalletto e scendono nell'acqua verso le mani di pietra; ogni sette secondi qualcuno di là tira, e la ruota cede di uno scatto (`LagoSacro._gira`). Attorno, i calzari che i pellegrini si
  toglievano. La **campana** è appesa a testa in giù e piena d'acqua ferma: dentro c'è il cielo di adesso, la notte con la luna (`antico_conca`). L'**altare** l'ha spaccato da sotto un braccio di pietra, che tiene sul palmo la conca della
  cenere: la fiamma dell'incontro dei pellegrini si posa lì (`FUOCO`, letto da `incontri.gd`). La corda dei voti è una treccia vera (`_treccia`), grossa davanti e sottile dietro.
  - Il nodo è «Isola», fuori da «Santuario» che viene fuso. Gli ostacoli del server sono quelli di prima.
  - Le pietre sole (`_concio`) prendono un concio solo del riquadro PIETRA, ognuna il suo: stendendoci sopra tutto il riquadro si vedevano le fughe di un muro su una lastra intera.
  - La lacca sui pali vuole la vena in piedi (`_fusto`): `Cantiere.palo` mette la grana lungo la x del riquadro, e la lacca diventava a strisce orizzontali.
- **Una lanterna di carta sola per tutto il gioco** (1 gennaio): `Cantiere.lanterna_carta` per i mattoni, `Edifici.lanterna_carta` per il resto; la forma è quella dell'Arena (`ArenaLoto.lanterna_grande`), la carta è `antico_carta`, e
  `Cantiere.accendi` le disegna tutte insieme. Ogni villaggio ci ha dipinto il suo segno (`insegna` nelle vesti del cantiere: piuma, artigli, mezzaluna; il loto è dell'Arena); `accesa = false` la lascia spenta. Da lontano le stecche
  sfumano nella carta: a tre punti l'una dall'altra erano puntini.

- **Quello che stonava nel mondo** (31 dicembre, dopo i villaggi: «non mi piace lo stile del villaggio»). I luoghi scolpiti restano, le loro tinte no: tende del Bivacco di ruggine, senape e canapa; l'albero del
  Santuario d'avorio col cuore di brace; il lastricato del Giardino di pietra grigia, coi fiori viola scuro e la luna d'acqua di cui la notte si vedono i mari; i loti del Lago color osso; i cofani di Yun di ferro
  arrugginito, lacca scrostata e giada scura (`vecchio` e `sotto` in `bottino.gdshader`). Il filo di luna azzurro sugli orli (`borgo`, `scolpita`) tingeva di lilla legno e tela: lo toglie una riga di `RITOCCHI`.
  **Regola**: accanto ai mattoni una tinta chiara e liscia sembra plastica. Un colore di `Color(…)` sopra lo 0,6 nelle ricette dei materiali è quasi sempre troppo; oro → bronzo, bianco → osso, rosa → ruggine.

- **Schegge, funghi e gigli** (31 dicembre): al posto dei cristalli rosa e celesti sparsi per tutto il mondo ci sono **schegge cadute dagli obelischi** (`Tenebra._mesh_schegge`, `tenebra_cristallo.gdshader`): pietra
  nera sfaldata, e nella crepa la brace di chi ci stava dentro, nel colore del regno più vicino (Fenice arancio, Tigre rosso, Drago verde, azzurra sull'Altopiano) o della mappa. I funghi sono bruni coi puntini, e di notte
  si accende appena il sotto del cappello. Le emissioni stanno basse, 0,15-0,40: più su la passata finale le fa bianche. Il banco delle mappe prima nascondeva tutto il gruppo, e il giro del mondo non li aveva visti.

- **La gente e il mercato** (31 dicembre): dieci vestiti da mestiere (`tools/blender/gente.py`, `note/corpi-armature.md`, «La gente del villaggio») e i carretti rifatti a mattoni (`banco_mercato.gd`,
  `note/mercato.md`). Con loro: gli stendardi sono dipinti a quadretti e sporchi di
  fumo (`vessillo.gdshader`), le due carnagioni più scure non diventano più una sagoma nera (`PELLI` in `shared/aspetto.js`).
- **Dalla visuale del gioco** (3,6 m d'altezza, 6,7 m dietro) una lanterna appesa davanti a un banco, o un telo con l'orlo a due metri, coprono la testa di chi vende: le lanterne stanno **fuori dai pali, su un
  braccio**, e l'orlo sta sopra i due metri e mezzo (le figure sono alte 2,2 m). Le foto ad altezza d'occhi non lo dicono: in `villaggio.sh` si aggiunge sempre una vista da lì (`g1,0.2,18.2,3.4,-8.6,15.6,1.5`).
- **Le cose della borsa e a terra** (31 dicembre): pozioni di lacca venuta via, sacchetti di tela sporca, bronzo col verderame, carta ingiallita, gemme scure a facce, un sigillo col teschio cornuto. Lo stile sta scritto
  in `bottino.gdshader` e in `lanterna_bottino.gdshader`, non nel traduttore (`FUORI`): così è lo stesso nel mondo, nelle finestre e nei ritratti della borsa, che il traduttore non lo caricano. Dieci **trame** (tela, pietra, legno e
  cuoio, gemma, madreperla, pelo, lacca, carta, resina; sopra 0,3 di metallo è metallo), quadretti di un centimetro, e i colori delle ricette li porta alle terre la funzione `terra`: si possono scrivere accesi. Le
  lanterne del bottino erano palloncini pastello: adesso carta affumicata e strappata, con lo stesso colore di rarità.
- **Le caselle** (`tools/antico/caselle.py`): ferro e smalto consumato al posto di fondo, vetro e cornice fluorescente disegnati da codice (`note/interfaccia.md`). I fili azzurri di ciò che è vuoto o non scelto sono bronzo (`Stile.FILO`).

## Insidie
- Uno shader tradotto va **tenuto in memoria** (`_tenuti`): lasciato andare, il gioco lo ricarica dal disco col codice vecchio.
- Lo strato di un `sampler2DArray` è già un numero intero: con `+ 0.5` ogni materia prendeva quella accanto.
- Una texture messa a un materiale liscio lo toglie dalla fusione (`Edifici._piano`): la grana si dà solo al materiale già fuso.
- Le foto senza scheda video non danno la nebbia volumetrica né i tempi.

## Resta da fare
Il velo di caricamento e le sei mappe dipinte ci sono arrivati il 31 dicembre (`note/soglia.md` e `note/interfaccia.md`). I villaggi si rifanno a mattoni, uno per volta (`note/mondo.md`, «I villaggi a mattoni»).

## Armi, armature e classi (26 dicembre)
«Possiamo portare tutto il gioco in questo stile? Anche armi e armature»: ferro nero, osso, cuoio e brandelli al posto di oro, giada e seta.
- **Ossa**: `tools/effetti/ossa.py` scolpisce teschi (intero, rado, che urla, di corvo), gabbia, bacino, osso lungo, mano, costola, vertebra → `modelli/ossa.glb`, shader `osso.gdshader`. Si prendono con `TecnicheMorte.pezzo` o `Forme.ossa`.
- **Armature**: `tools/blender/antiche.py -- uomo|donna` (15 s l'uno) → `modelli/antiche_uomo.glb` e `antiche_donna.glb`. Non stanno nel corpo: `antiche.gd` appende allo scheletro solo i capi che servono. `<classe>_a0…a4`, copricapi
  `<classe>_ae1…ae4`, `mietitore_base` e `negromante_base`. `Antiche.veste` le mette a chi non gioca (guardie, PNG, banditi, la corte caduta, i custodi del lago), `Antiche.posa` ne fa l'oggetto a terra e nella borsa.
- **Copricapi per classe** (26 dicembre sera: «il teschio come elmo mi piace ma solo per Hoshimi, le altre personalizzale alla classe», «anche semplici ma con effetti belli epici, sempre in base al livello
  dell'up»). Le ossa in testa le porta **solo il Negromante**. *Lama*, la guerra e la tempesta: cuffia col nasale, elmo a secchio con la croce, elmo a becco con due mezzelune d'acciaio, visiera a sbarre con due
  saette per corna e la criniera del regno. *Ombra*, la notte: benda con la falcetta, cappuccio con tre lame da lancio, maschera di lacca nera con la crepa che arde, la stessa con un'eclissi di undici lame dietro la
  testa. *Mietitore*, il boia: cappuccio col cappio al collo, maschera di ferro ribattuta, medico della peste con le ali di corvo, cappello di ferro sbrecciato con le falci appese alla tesa. Il cappuccio è cucito
  da capo per tutti (`cappuccio` in `antiche.py`): stretto alla nuca, a pieghe sulle spalle, la punta che ricade; quello di prima, da dietro, era un cilindro liscio, ed è di spalle che si vede la testa giocando.
  Parti nuove: `acciaio` (lame lucide che nessuna classe tinge) e `corda`. In un capo ogni parte ha **un colore solo**, il primo dato: due ferri diversi vogliono due parti.
- **Copricapi potenziati** (`elmi.gd`): al +7, +9, +12 e +15 (o rarità Epica e Leggendaria) attorno alla testa arrivano gli oggetti della classe. *Lama* saette fra le corna, poi tre, cinque, sette tamburi del tuono ad arco
  dietro la testa, e al +15 il fulmine che ci cade sopra. *Ombra* fumo dal cappuccio, lame da lancio in giro con la scia, la corona del sole nero (`fx_elmo_corona.gdshader`), sei lame a raggiera. *Mietitore* braci, due corvi, la
  corona di falci roventi, la luna rossa e altri due corvi. *Negromante* fiamme verdi, tre lumi, la corona di fuoco coi teschi, quattro teschi. Colori del potenziamento delle armi (`Equip.TEMI`). Li muove
  `fx_elmo.gdshader`: da uno a sei disegni a figura. Il server manda `hu` e `hr` (potenziamento e rarità del copricapo). Vetrina: `--elmo=1 --hup=7,9,12,15`. **Insidia**: il colore di una copia in un MultiMesh è arrotondato;
  una velocità che deve combaciare con quella di una cometa va in un parametro del materiale, sennò dopo mezz'ora la scia è altrove.
- **Armi** (`forme_armi.gd`): spade, pugnali, archi, bastoni e falci rifatti, quattro gradi. Temi del potenziamento nuovi: `sangue` (Mietitore) e `ossa` (Negromante).
- **Effetti**: `tecniche_morte.gd` (tutte le tecniche delle due classi, il gigante delle Supreme), `servi.gd` (i tre scheletri). Quelli di Monaco e Mistico sono stati tolti da `tecniche.gd` ed `effetti.gd`.
- **Icone**: rifatte tutte, tecniche (93) e oggetti (128), con le figure e le armi nuove. `foto_tecniche` e `foto_icone` scattano i ritratti, `tools/godot/icone_tecniche.py` (`antica`: la patina finale) e `icone_oggetti.py` li dipingono.
  Quelle delle tecniche sono state ridipinte il 1 gennaio (inchiostro e brace al posto di raggi e aloni: `interfaccia.md`, «Le icone delle tecniche»).
- **Insidia**: gli shader che nelle UV tengono dati e non una venatura (`bestia`, `destriero`) vanno in `Antico.SUL_CORPO`, col nome del dato che dice dove sta il punto a corpo fermo: con le UV il pelo scuro era pieno di puntini.
- **Il Foglio e Tegata** (31 dicembre, `finale.md`): gli shader `esa_*` hanno i quadretti già dentro (`quadro`, in metri) e `Antico` non li traduce. Un pavimento solo, piatto e grande, **non vuole la luce a gradini**: ogni lampada ci
  disegna un cerchio. Lì i gradini stanno solo nel colore.
- **Il mercato** stonava: i fili di lanterne passavano davanti agli occhi (una fascia nera larga come lo schermo) e i teli erano troppo puliti. Adesso i fili sono a sei metri e mezzo, svaniscono entro due metri e mezzo dalla visuale
  (`filo.gdshader`, e lo stesso in `lume.gdshader`), e i teli sono stinti e affumicati.
- **Creature, guerrieri e boss** (1 gennaio): come sono rifatti sta in fondo a `mostri.md`. Due cose che valgono per ogni shader tradotto: `Antico` porta a quadretti solo quello che si legge **dentro `fragment()`**; quello che una funzione
  calcola per conto suo resta liscio e coi tredici toni diventa una chiazza piatta, perciò i quadretti (o i tratti) si disegnano nella funzione. E il metallo perde i riflessi: il suo colore va scelto come se fosse pittura vecchia.
- **Il reticolo sulle ossa della Forgia** (1 gennaio) pareva retinatura ed era un errore di misura: una funzione fuori da `fragment()` che chiede da sé `fwidth` o `dFdx` su un dato già a quadretti trova zero dentro il quadretto e uno scatto sul
  bordo. Quanto misura un punto dello schermo (`passo`) si calcola in `fragment()` e si passa alla funzione; il finto rilievo (`rilievo`) lì non serve.
- **Gli effetti delle tecniche sono fuori dal traduttore** (1 gennaio: tutti gli `fx_`, `comete`, `alone_arma`). Sono già dipinti a pennellate (`fx_pennello`), e passandoci diventavano quadri di tre centimetri: archi spezzati, scintille come stecchini.
  Chi scrive un effetto nuovo lo chiama `fx_…` e lo dipinge con `pn_brace`, `pn_fiamma`, `pn_tratto` (`effetti.md`, «A pennello»).
- **Le tinte delle tecniche, da vecchie** (1 gennaio): `pn_brace` riconosce tre famiglie e le invecchia da sé, qualunque colore riceva: il rosso puro diventa sangue di ieri (arroventa in arancio, mai in rosa), il viola inchiostro di prugna,
  il verde assenzio (menta e neon no). Non si correggono i colori uno per uno nelle tecniche.
- **Scie e archi** (`fx_fendente`): il raggio trema come a mano libera e la fascia non è mai più sottile di un quinto del raggio; più fine, da lontano, era un cerchio tirato col compasso. Quello che è grande ha **più** fili, non fili più
  larghi (`sangue`, `fx_coda`): stirati sono fogli di plastica. Un piede o una testa tagliati dritti fanno una tenda: si strappano.
- **Le cose evocate sono di materia** (`fx_spettro` con `ferro` 1): `strato`, `materia` e `sporco` dicono quale pelle dipinta (`scolpite`) e che tinta; le spade sono ferro, la falce di luna dell'arciere pietra coi licheni, e arde solo il filo.
  L'eclissi dell'Ombra è un quadro solo rivolto alla visuale (`fx_eclissi`): orlo che arde da una parte, corona strappata, inchiostro che cola.
- **Roccia spezzata** (`antico_lastra`, usata da `RocceRotte.materiale`: Montagna, giganti, Segreti, impatti): la pelle della pietra in metri veri anche se il pezzo è stirato, spaccature a spigoli (confini fra celle, non tutte aperte) con la
  brace in fondo; `grande` le allarga e le allontana sui massi grossi come case. `vene` nero: pietra spenta, e le spaccature si vedono lo stesso.
- **Ali della Sete Rossa** (`fx_ali_sangue`): dita d'osso piegate e nodose e sangue rappreso teso in mezzo, intero al polso e strappato all'orlo. Dritte e chiare, le ossa erano le stecche di un ombrello; tutta a fili, la pelle era una frangia di capelli.
- **Folgori dal cielo, copie e velo** (1 gennaio): la folgore (`fx_fulmine`) ha l'anima che vaga dentro la frustata e a tratti si sfila in due: chiara in mezzo e scura ai lati, dritta, era un tubo di vetro. Le copie che una figura
  si lascia dietro (`fx_copia`) **coprono** e se ne vanno a strisce che cadono, come inchiostro che si asciuga: trasparenti e a chiazze tonde erano cellophane. Il velo che protegge (`fx_cupola`) è di fili sottili: larghi, lamiere verdi.
- **Fumo, aloni, falene, fuochi fatui** (1 gennaio). Il fumo di un fuoco (`Fuoco._fumo(taglia)`, `antico_pennacchio`) è **un quadro solo** per fuoco, piegato dal vento, a volute dipinte che in basso prendono il rosso della fiamma e in
  alto si strappano: erano ventisei dischi sfocati. Vicino alla visuale si dirada, perché attorno ai fuochi si combatte. L'alone dei lumi (`antico_alone`) si rompe nella foschia: con la griglia di quadretti, da vicino, era una scacchiera.
  Le falene (`antico_falena`) hanno ali a punta con gli occhi; i fuochi fatui (`antico_fatuo`) le lingue strappate di `pn_fiamma`, a fili verdi, e in mezzo il vuoto. Per guardarli: `prova_mappa --cose=falo:x:z[:taglia]`.
- **Le cose grandi come una casa** (la campana del Santuario) fra la visuale e chi gioca spariscono **intere**: `"si_apre": metri` nella ricetta di `Scolpiti` (lo strappo solito lasciava mezzo schermo di bronzo). E sui panni la pelle «tela»
- **La torre e la luna d'acqua** (1 gennaio). Anche la Torre del Guardiano Muto si apre intera (`si_apre` su torre, porta, spalla, cesta): con le spalle al muro la visuale ci sta dentro. La Fonte Lunare di giorno mostra la luna
  spenta sul fondo, e all'orizzonte della palla c'è foschia: col mondo capovolto e una fila d'alberi nera in mezzo sembrava una biglia mimetica tagliata a metà.
- **Gli anelli in aria** (`fx_onda`, non a terra) sono un colpo di pennello di mezzo giro, storto: il filo chiaro tutto attorno tornava un cerchio da compasso.
  va sfumata: i suoi fili sono larghi cinque centimetri, e una bandierina sembrava un muro di mattoni (`antico_borgo`, materia 6).
- **Le cose che si tengono in mano** vogliono un pixel da tre millimetri (`antico_arma`, `antico_osso`), non da tre centimetri: chi gioca le ha davanti tutto il tempo.
- **La luce sommata** (`blend_add`: aloni, raggi, polvere) tiene 48 toni, non 13: sul buio il primo gradino si vedeva già, e gli aloni erano cipolle, i raggi strisce. Quello che **copre** resta a 13.
- **I corvi** (`antico_corvo`, al posto di `corvo` in `Antico.RIFATTI`): le penne sono dipinte una per una e quelli che combattono hanno la brace sull'orlo (`acceso`). Passando dal traduttore, da vicino erano sagome grigie.
- **Glicine e Serra del Giardino** (1 gennaio, `giardino_corpo.gdshaderinc`, materie 15 e 10): i grappoli sono prugna e sangue secco, a chiazze già marci; i fiori di vetro hanno la polvere di cent'anni nelle pieghe. Lilla e verde bottiglia puliti erano da cartolina.
- **Grana fine su muri, legni e stoffe** (1 gennaio, `antico.gdshader`): le tavole da 128 quadretti ogni quattro metri, a due passi, erano mattonelle da tre centimetri (i «pixel grossi» che l'autore non vuole). Il disegno è rimasto quello; sopra ci
  va la pelle della sua materia a ottanta quadretti al metro (vena del legno, scheggiature, trama), e il passaggio fra un quadretto e l'altro cade dove lo spinge la pelle: l'orlo è scheggiato, non a scala. Vale per villaggi, Cripta, arene degli
  Esattori e Santuario. **Uno strato nuovo nella tavola va scritto anche in `Antico.PELLI`** (numero della pelle più uno, negativo se la vena corre di traverso), sennò resta liscio. Da lontano la tavola si legge un livello più nitido (`gx * 0.5`): mescolando i quadretti, da dieci metri il selciato si scioglieva. Costa un 3% alla scheda.
- **Ali del lampo, braci dei caduti, auree** (1 gennaio): ferro, osso, roccia e legno con la loro pelle (`pelli_antiche`), la brace solo sul filo. Come sono fatte sta in `effetti.md` e `mano.md`.
- **Boss e giganti** (1 gennaio). Le luci viola e menta che avevano addosso passano dalla stessa regola del resto (`RITOCCHI` in `antico.gd`, una riga per figura): il viola di Colui che Sedeva è chiarore di luna vecchia, la menta del Giurato e della Madre
  delle Canne lume di legno marcio, e **quello che ha dentro una figura deve essere buio**, con la luce solo in fondo. La luna del trono (`antico_luna_foro`) è d'osso coi mari scuri; la fiamma del Giurato (`antico_giurato_fiamma`) è fatta di `pn_fiamma`.
  Chi è alto cinque metri vuole una grana più fitta (`FITTI`, due volte e mezzo): a trentadue quadretti al metro il muschio del Dormiente e lo smalto del Colosso erano una tuta mimetica. E una figura fatta di tante figure (il Colosso) si legge col
  **nero nelle pieghe** e una tinta sola, non coi colori.
- **Lance, falcioni e bastoni dei mostri** (`Forme.ferro`, `Forme.legno`): lo stesso materiale delle armi vere steso dai tre lati (parti 0 e 6 di `antico_arma`). `Forme.acciaio` e `Forme.opaco` sono tinte unite: per una cosa nuova non si usano.
