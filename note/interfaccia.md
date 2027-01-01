# L'interfaccia in gioco: riquadri, barra, finestre, mappa

In fondo c'è il riassunto del Blocco 19. Le schermate prima del gioco sono in `note/soglia.md`.

## Le regole
- **Il mondo si vede**: ciò che resta sempre a schermo non ha finestre. Scritte con l'orlo scuro e barre sottili direttamente sul gioco
  (vita, bersaglio, missioni, Prova, arena, danni, chat); una cornice piena ce l'hanno solo le finestre e la barra rapida.
- **Un colore vuol dire una cosa sola**: oro = c'è qualcosa da fare o da prendere, verde = fatto, si consegna, si può; rosso brace = non si
  può, pericolo; viola = Prove e obelischi. Ogni classe e ogni regno ha il suo (`Stile.regno`, `Stile.classe`).
- Testo mai sotto i 15 punti. Lo schermo logico è 1600×900; con l'interfaccia al 130% ne restano circa 1230×692, e deve starci tutto.
- Le finestre dicono prima quello che serve a decidere (quanto migliora, quanto costa, quanto manca), poi il resto.
- I testi del gioco non presumono il genere di chi gioca, oppure usano `oa(p)` nel server.

## Chi fa che cosa
- `stile.gd` (`Stile`): tavolozza, caratteri, tema, pulsanti, campi, schede. `emblemi.gd`: i segni in oro. `icone.gd` tecniche ed effetti (quadretti dal foglio `texture/icone_tecniche.png`, qui sotto «Le icone delle tecniche»),
  `icone_oggetti.gd` oggetti: il ritratto della cosa vera, dal foglio `texture/icone_oggetti.png` (come si rifà: `note/effetti.md`, «Il bottino a terra»).
- `pezzi.gd` (`Pezzi`): i mattoni. `Barra` (chi perde vita lascia una scia chiara), `Effetto`, `Tondo` (medaglione), `Tael`, `Zona`,
  `Etichette` (mette i nomi su una carta senza che si coprano: chi non trova posto non si scrive), `scrivi`, `targa_tasto`, `descrizione`,
  `ombra_destra` (il velo scuro sotto le scritte di destra), `puntini`.
- `finestra.gd` (`Finestra`): cornice, titolo, tasto, crocetta; si trascina e ricorda il posto, scorre solo se non ci sta, Esc chiude
  l'ultima (`Finestra.chiudi_ultima`). Una finestra nuova: `extends Finestra`, `func _init(): super(id, titolo, emblema, larga, azione)`,
  `func costruisci()` riempie `corpo` e `piede`, poi `gioco.hud.finestre.aggiungi(f)`. La barra rapida resta sempre scoperta: ci si
  trascinano sopra tecniche e oggetti.
- `oggetti.gd` (`Oggetti.scheda`): la descrizione di un oggetto, la stessa in borsa, bottega, fucina, scambio e chat. `casella.gd`: la
  casella che si trascina; la rarità la dice due volte, col colore dello smalto e con la cornice (le borchie dall'Epico, i cantonali d'oro sul Leggendario), e il filo d'oro vuol dire solo «scelta» o «sotto il mouse».
  Sotto i 26 punti (le righe di chat) l'oggetto si disegna senza casella. `figura_viva.gd`: una figura 3D dentro una finestra (personaggio, destriero).
- `hud.gd` mette i riquadri al loro posto (`_disponi`: con poco spazio chat e menu salgono sopra la barra): `quadro_io`, `quadri_gruppo`,
  `quadro_nemico` (anche i boss), `minimappa`, `riquadro_prova`, `barra_rapida`, `riquadro_chat`, `menu_rapido`, `targhette`, `momenti`.
- **Chi cede il posto a chi** (31 dicembre; si vede al 130% su un 1366×768, dove restano 1230×692): la barra del boss si stringe per finire prima della minimappa, col posto per «Interrompi»; la chat comincia sotto i compagni
  di gruppo (`RiquadroChat.comincia`, tre righe le tiene sempre); il promemoria lascia ai danni la testa e una riga (`Contatore.MINIMO`) e quello che non ci sta diventa «…e altre N nel diario». Un riquadro nuovo si guarda
  a quella misura, col gruppo al completo e un boss davanti: `RIS=1366x768 … --scala=1.3 "--serie=a:scontro,boss,gruppo,furia"`. In 4K è tutto come a 1080.
- `finestre.gd` crea le finestre e le apre quando il server lo dice: `borsa`, `scheda_personaggio`, `libro_tecniche`, `bottega`, `fucina`,
  `custode`, `stalla`, `colloquio`, `menu_gioco`, `pannello_impostazioni`, `pannello_aiuto`, `quantita`. Si aggiungono da sé `diario` e
  `colloquio_missioni` (da `missioni.gd`), `imprese` e `onori` (da `altolivello.gd`), `sentieri` (da `viaggi.gd`), `elenco_amici`, `baratto`,
  `deposito` e `pannello_tasti` (da `sociale.gd`).
- `momenti.gd` = ciò che riempie lo schermo per un momento (luogo, livello, annunci, inviti, errori, caduta): uno alla volta, gli annunci
  sotto il nome del luogo. **Al centro ci sta una scritta grande per volta** (31 dicembre: livello, luogo e boss si scrivevano uno sull'altro): `_luogo_poi` è la fila; il nome di un posto butta via quello di prima, un'arma
  leggendaria passa davanti, il livello aspetta che finisca il nome del luogo e manda via l'annuncio che c'è, tutto il resto aspetta il livello. `promemoria.gd`, `riquadro_arena.gd` e `contatore.gd` stanno a destra e si fanno posto fra loro; nelle Prove e
  nell'Arena le missioni spariscono.

- `primi_passi.gd` = **i primi passi** (30 dicembre). Una striscia sopra la barra per chi comincia da zero: camminare, seguire la freccia fino al Maestro, scegliere un bersaglio, tenere premuto il colpo base,
  il finale con almeno tre segni, quello per i gruppi, spezzare un lancio, scegliere la Via. Una cosa alla volta, detta **quando serve** (`_pronto`) e tolta **appena la si è fatta** (`_fatto`), coi tasti veri
  di chi gioca. Quello che uno ha già imparato da sé non si dice. La crocetta li chiude per sempre, e dal livello 9 se ne vanno da soli. Il server ne tiene solo il conto (`ch.passi`, un bit a passo: ce l'hanno
  soltanto i personaggi nati da quel giorno). Un passo nuovo: una voce in fondo a `PASSI`, i suoi due casi, e `TUTTI`. Si prova dalla prima schermata, con un account nuovo: `ingresso.sh`, e nel copione `gioco primi`.

## La mappa
- Le carte sono dipinte dai dati veri del terreno con `tools/godot/mappe_dipinte.py` → `godot/texture/mappe/<id>.webp` (`--solo mondo,selva`).
  Dal 31 dicembre sono **carte vecchie**: chi dipinge usa ancora i colori veri, e in fondo `patina` porta ogni tinta sulla sua terra (`TERRE`: prati muschio, acqua piombo, ciliegi sangue; `PIETRA` ciò che è grigio), ferma i toni su
  scalini, mette fibre, macchie, pieghe e orli bruciati. Oltre il confine resta la carta nuda (`NUDA`). Per cambiarne l'aria si toccano quelle tre tavole, non i pennelli. Quindici secondi in tutto; poi `importa.sh`.
  **Va rilanciato quando cambiano terreno, villaggi, luoghi o piante**, poi `importa.sh`. Le usano mappa, minimappa, mete dei viaggi.
- `mappa_grande.gd`: rotella per ingrandire, trascinare per spostarsi, clic destro per il proprio segno (lo mostrano anche minimappa e
  promemoria); da vicino compaiono i PNG. `mostra(punto)` la apre lì. Dentro una Prova c'è la pianta con le strade della settimana
  (`Cripta.solo_pianta` la calcola senza costruire niente).
- Un luogo nuovo in `shared/luoghi.js` ha `nota` (che cosa dice la mappa); una mappa nuova in `shared/mappe.js` ha `breve` (una riga sola) oltre
  a `desc`.

## Il banco
- `tools/banco/scena.sh prova_hud nome --sfondo=foto.png "--serie=nome:stati:finestre;…"`: l'interfaccia vera sopra una foto del gioco, con una
  partita finta, pochi secondi a foto. Stati e finestre stanno in testa a `prova_hud.gd`; `--scala=1.3`, `--topo=x,y` (il passaggio del
  mouse), `--tempi=1` (quanto costa a fotogramma), `--icone=oggetti|tecniche|emblemi`.
- Dopo aver scritto una classe nuova (`class_name`) o cambiato da chi eredita: `tools/banco/classi.sh`, sennò gli altri script non la vedono.
- La grandezza dell'interfaccia (`Impostazioni.scala_interfaccia`) vale solo nel mondo: si applica dietro il velo del caricamento.

## Da sapere
- In Godot il segnale `draw` parte **prima** di `_draw()`: chi disegna sopra un controllo altrui (missioni e boss sulla minimappa) finisce sotto
  quello che disegna lui. Per stare sopra serve un controllo suo.
- `Stile.testo` va a capo e in una riga orizzontale si stringe a zero: lì ci vuole `Stile.una_riga`.
- Una sottoclasse che riscrive `_ready`, `_process` o `_input` non chiama quelle della base: `super()`.
- I tasti nei messaggi del server sono segnaposto `{azione}`: li scrive `rete.gd` per tutti, in un posto solo.
- **Niente scritte una sull'altra**: `Hud.coperti()` dà i posti occupati dai riquadri fissi in questo momento, e i nomi sopra le teste
  (`targhette.gd`) ci svaniscono sotto, anche quello del bersaglio (un boss alto finiva dietro il suo riquadro). Un riquadro fisso nuovo
  va aggiunto lì. Élite e boss che si accavallano salgono di un gradino; oltre il secondo resta solo la barretta.
- **Numeri dei colpi**: `Hud.numero(pos, testo, colore, grande, chi)`. Con lo stesso `chi` quelli arrivati entro mezzo secondo diventano un
  numero solo che cresce (colpi di un branco, veleno, compagni). Partono da `gioco._sopra(d)`, mai più su di 2,7 m da terra.
- **Chi affida missioni e ha anche un mestiere** (vende, porta via, apre le Prove): il server manda le due cose insieme; il mestiere passa da
  `Finestre.servizio(m, invito, finestra, apri_la)`, che lo tiene in fondo al dialogo delle missioni.
- **I tagli non superano il riquadro**: `Stile.d_smussi` e `d_tacche` accorciano l'angolo quando il riquadro è più piccolo dei suoi tagli (`_angolo`), e `d_riempi` non disegna
  ciò che non ha ancora una misura: prima i lati si incrociavano e Godot rifiutava la sagoma («Invalid polygon data, triangulation failed»). Nelle partite vere dell'autore
  quell'errore c'era (fino a 344 volte in una), ma **non si è riusciti a rifarlo**: se torna, cercarlo altrove (le prove fatte: tutte le finestre, le quattro classi, il
  puntatore su ogni elemento, accesso, viaggio, finestra ridotta a icona).
- **La tastiera è del gioco** (`Hud._solo_campi`): i pulsanti non se la tengono, ma la lasciano **solo quando si alza il dito**. Se la perdono mentre sono premuti Godot
  annulla il clic: con un mouse vero (Windows, 25 dicembre) non rispondeva quasi nessun pulsante delle finestre, e il banco non se n'era accorto perché `clicca` fa scattare il pulsante
  da sé. Per provare un pulsante come chi gioca c'è la voce del copione `clic testo` (puntatore, dito giù qualche fotogramma, dito su), che dice se è scattato. La voce `puntatore [nome]` passa col
  puntatore su tutti i pulsanti che si vedono e dice quanti sono coperti da qualcos'altro: il giro di tutte le finestre e di tutti i PNG (25 dicembre) ne ha trovati zero.
- `Momenti.mezzo` sta sotto le finestre (nome del luogo, annunci, inviti): quello che non deve coprire una finestra aperta va lì.
- I secondi e i decimali si scrivono con la virgola (`.replace(".", ",")` sul testo già fatto).

## Il Blocco 19 in breve
«Interfaccia ritoccata nello stile», dal questionario. Le voci delle altre note su mappa grande, diario, contatore, viaggi e imprese
raccontano com'era prima: per l'aspetto vale questa.
- **Il mondo resta scoperto**: vita, bersaglio, missioni, Prova, arena, danni e chat sono scritte con l'orlo e barre direttamente sul
  gioco; una cornice piena ce l'hanno la barra rapida e le finestre. In basso a destra il menu con otto icone (un numero d'oro dice dove
  c'è qualcosa da fare). In alto a sinistra il volto vero di chi gioca, con le tacche dello Slancio attorno.
- **Finestre tutte nuove** (`Finestra`: si trascinano, ricordano il posto, Esc chiude l'ultima): borsa e personaggio con la figura vera che si
  gira, libro delle tecniche, bottega che mette prima quello che ti migliora, fucina, Custode con le piante delle Prove, scuderia, diario,
  dialoghi, scambio, deposito, amici, tasti, impostazioni, aiuto, imprese, onori dell'Arena, viaggi.
- **Mappa dipinta** (`tools/godot/mappe_dipinte.py` → `godot/texture/mappe/`): si ingrandisce con la rotella, si trascina, col clic destro ci si
  mette il proprio segno; la stessa carta fa da minimappa. **Se cambiano terreno, villaggi, luoghi o piante va ridipinta.**
- **Icone**: i pezzi unici dei boss hanno la tinta del loro boss, i trofei una forma propria; premi delle missioni con le icone.
- **Grandezza dell'interfaccia** nelle impostazioni (fino al 130%): tutto ci sta anche a 1280×720.
- **Banco**: `scena.sh prova_hud` (l'interfaccia vera sopra una foto, senza server, pochi secondi) e `classi.sh` dopo ogni `class_name` nuovo.
- **Non verificati**: Windows, un PC con la scheda video, mouse e tastiera veri (trascinare, rotella, clic destro sulla mappa), schermi 4K.

## Le icone delle tecniche (Blocco 42)
Erano pittogrammi disegnati da codice: chiari, ma piatti. Ora ogni tecnica ed effetto è un quadretto fatto con **le cose vere del gioco**: il fendente è la Lama che tira quel fendente, la Vipera sono i
due pugnali dell'Ombra sotto due occhi nel buio, l'Impennata è il cavallo di guerra. L'idea di ogni vecchio pittogramma è rimasta (chi giocava le riconosce), è cambiata la mano.
- **I pezzi** li fotografa la scena `foto_tecniche` (`tools/banco/scena.sh foto_tecniche pezzi [--solo=id,id]`): figure delle quattro classi nel gesto vero, armi, forme di luce, destrieri, rocce, su fondo
  trasparente. La tabella `PEZZI` dice che cosa, da dove si guarda e a che istante del gesto. Le forme di luce del gioco sono additive e non lasciano trasparenza: qui si fotografano in creta bianca e
  il colore lo mette la pittura (`toni`).
- **La pittura** è in `tools/godot/pittura.py` (numpy, tela di 384 punti, coordinate da −1 a 1): fondo del tema con le pennellate, raggi, falci, saette, fiamme, fumo, onde, stelle, occhi, petali, crepe.
  `tools/godot/icone_tecniche.py CARTELLA_DEI_PEZZI` compone il foglio (una funzione per icona, `@icona('id', tema=…)`) e scrive `godot/texture/icone_tecniche.png` e `godot/dati/icone_tecniche.json`;
  con `--solo a,b --prova foglio.png` ne fa solo qualcuna, grande e a 56, 44 e 28 punti: **si giudica da quelle piccole**.
- Dopo: `tools/banco/importa.sh`, e nel `.import` `mipmaps/generate=true` (senza, a 44 punti friggono).
- **Regole**: una sola idea per icona, grande, che tocca quasi gli orli; il colore del fondo dice l'elemento come prima (`TEMI`); le tecniche a cavallo hanno il ferro d'oro in basso a sinistra, le Supreme la
  corona d'oro (la disegna `Icone`). Una tecnica nuova senza quadretto ha ancora il pittogramma: basta la voce in `Icone.MAPPA`.
- Il foglio prende anche dei ritratti dal bottino (`ritaglio('sigillo')`): se si rifanno quelli, si rifanno anche queste.

**Dal 1 gennaio, nello stile antico**: via raggi, aloni e stelline al neon. Il fondo è cuoio affumicato col colore del tema appena sotto; la luce (`Tela.luce`, `raggi`, `falce`, `saetta`, `stella`, `onda`, `lingua`) è inchiostro rovente come
nel gioco, con la stessa scala (`brace` in `pittura.py` è `pn_brace`); ogni colore passa da `quieta()`, che ferma i freddi a 0,62 e sporca d'osso i pastelli. **Un cremisi ha tinta oltre 345°**: `quieta` piega verso la ruggine solo gli
ori (fra 30° e 58°), sennò il sangue diventava verde acqua. Teschi, mani, penne e frecce sono i pezzi veri fotografati, non più disegni: quelli a contorno (guanti bianchi, teschio da cartone) si riconoscevano a un metro.
Per rifarle: `tools/banco/scena.sh foto_tecniche pezzi`, poi i due passi qui sopra; si giudicano a 56, 44 e 28 punti.

**Dal 26 dicembre** (otto Vie): 25 quadretti nuovi. I punti sopra la barra hanno la forma della Via (fulmine, pietra, freccia, teschio, goccia, osso, filo: `forma` in `shared/vie.js`, disegnate in `pezzi.gd`); il finale si accende quando è il momento
(`_e_il_momento` in `hud.gd`). Il libro delle tecniche mostra solo quelle della propria Via; il Maestro ha il tasto per cambiarla.

## Il pannello «Prova tutto» (tasto G, solo Game Master)
`pannello_prova.gd`: dieci capitoli (personaggio, villaggi, terre lontane, nemici, boss, Prove, ora e tempo, oggetti e mestieri, missioni, compagnia); per ogni cosa due righe su che cosa guardare e i pulsanti
che ci portano o la fanno succedere. Un pulsante scrive in chat dei comandi veri, separati da «;»: una voce nuova è **una riga in `PAGINE`**, e quando si aggiunge qualcosa al gioco la si aggiunge anche lì.
Un clic che porta altrove chiude la finestra (`PORTANO`). Al banco: `scena.sh prova_hud NOME "--serie=p0:pace:provatutto0"` (il numero è il capitolo).

## La finestra di Yun (30 dicembre)
`custode.gd` ha due pagine: «Le Prove» (com'era, più la riga d'oro di chi è in testa all'albo) e «I tre cofani» (`pagina_cofani.gd`). Se c'è un cofano da aprire si apre lì e la linguetta lo dice; sotto la minimappa il promemoria.
- In alto i tre cofani veri (`Cofani.Vista`: un mondo piccolo suo, disegnato solo mentre si vede), sotto a ognuno i foglietti coi numeri delle Prove e che cosa c'è dentro. «Apri questo» chiede conferma da sé (`Pezzi.sicuro`):
  gli altri due si richiudono, e non si torna indietro.
- Aperto uno, la visuale gli va incontro e quello che esce viene verso chi guarda, di traverso se è un'arma, della stessa altezza qualunque cosa sia. Finché dura, quello che manda il server aspetta (`_in_scena`, `Cofani._scena`).
- L'altezza della scena è quella che avanza (`_misura`): con l'interfaccia al 130% si stringe lei, non i pulsanti.
- Al banco: `prova_hud --mostra=cofani|cofani_pronti|cofano_ferro|cofano_lacca|cofano_giada`, con `--dopo=` il momento dell'apertura.

## Casata, mercato, mestieri (30 e 31 dicembre)

- **Tre finestre nuove**: `finestra_casata.gd` (P) con `forziere_casata.gd`, `mercato.gd` (si apre dai banchi), `finestra_mestieri.gd` (U). Regole e dati: `note/casata.md`, `note/mercato.md`, `note/mestieri.md`.
- **Il palco** (`palco.gd`): una cosa vera del gioco (`OggettoTerra.in_mostra`) che gira nella luce della sua rarità, dentro una finestra. `posa(s)` la mostra, `nasce(s)` la fa uscire dalla luce, `apri(s)` da un
  sacchetto. Si disegna solo mentre si vede.
- **Il menu in basso a destra** ha dieci voci su due file da cinque: sotto quelle che si aprono di continuo, sopra il resto. In fila toccava la barra delle tecniche.
- Gli effetti fatti a mano hanno accanto al ritratto **la figura dell'oggetto** (`Pezzi.Effetto.oggetto`), non un segno disegnato.
- I maestri dei mestieri hanno il pulsante «Impara il mestiere» in fondo alla loro finestra; la Scrivana, che non ne ha una, lo offre in fondo al dialogo degli incarichi (`finestre.servizio`).
- Una finestra che si riempie di continuo tiene una **firma** di quello che mostra (`JSON.stringify`) e si rifà solo se cambia: così i pulsanti non spariscono sotto il dito.
