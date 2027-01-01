# Armi, effetti di potenziamento, destrieri

## Armi ed effetti di classe e potenziamento
- **Armi rifatte «cattive» e sempre più epiche col grado** (`forme_armi.gd`, geometria da codice nel sistema della presa;
  `equip.gd` le monta; `posa_arma.gd` è un `SkeletonModifier3D`): lame a sezione esagonale con filo chiaro, sagome estruse,
  tubi curvi. Spada: ferro largo → sciabola con guardia a mezzaluna → giada a due mani con guardia cornuta e uncini sul
  dorso → «Cento Gru» (1,5 m, ali di gru, uncini, incisioni luminose). Pugnali: zanna d'osso → acciaio dentato → lama
  serpentina con testa di serpe → eclissi scura con filo luminoso. Arco: bambù → corno → airone/autunno con ali di penne e
  punte a lama; corda in due tratti (`Equip.Corda`) e freccia incoccata. Pugni (ora costruiti, prima il Monaco non aveva
  nulla in mano): bende → artigli di ferro → guanti della Tigre → guanti del Sole con disco. Bastone: salice → mezzaluna →
  anello → corona di nubi con gemma sospesa che ruota; fino a 2,95 m.
  **Presa**: la lama sta ruotata di 90° (filo verso le dita, facce piatte all'esterno); `Equip.INCLINA` (spada 48°, bastone −12°,
  arco −60°), `Equip.RZ.staff` = −52° e `Equip.POSE` (chiusura delle dita, rotazione del polso, gomito) applicati da `PosaArma`
  dopo l'animazione. **Arco**: `Personaggio.tira_arco()` porta `tiro` a 1: cinematica inversa a due ossa (braccio sinistro
  teso con il telaio verticale, destro alla guancia, corda e freccia seguono la mano). Pugnali: attacchi `pugnali`, `pugni`,
  `pugni_2` (affondi). Gli effetti per potenziamento accendono solo le parti con metadato `accendi` (alone più tenue sulle
  armi corte). Visto a schermo (scena di prova + gioco): tutti i tipi e gradi, uomo e donna, da fermi, corsa, camminata,
  spada_1..3, pugni, calcio, magia, tiro con l'arco, +15 Leggendaria; il bastone anche in gioco col server.
  **Non verificato**: pugni a metà colpo (visti solo carica e calcio), la sella con le armi nuove, vecchi corpi Mixamo
  (la posa dita/polso è tarata sugli eroi), arco in gioco col bersaglio, prestazioni con molti giocatori (mesh da codice non
  condivise), scia dei colpi sulle forme nuove, aura dell'armatura. Difetti: lame con facce piatte senza texture, penne
  dell'arco un po' fitte, artigli dei pugni sottili, a riposo il bastone sfiora la gamba.
- **Effetti per classe e potenziamento** (richiesta dell'autore: «aumentiamo gli effetti e cambiamo colori e tipologia in
  base alla classe e al potenziamento»): `Equip.tema(tipo_arma, up)` → stile dalla classe (`STILE_DI`: spada = `fulmine`,
  pugnali/arco = `ombra`, pugni = `fiamma`, bastone = `astrale`) e colori dal passo (+7, +9, +12, +15: tabella `TEMI`).
  `effetti_arma(…, tipo)`: saette lungo la lama (`Equip.Saette`, nastri rifatti più volte al secondo), fumo scuro non
  additivo e gocce (`mat_fumo`), fiamme che salgono (lingue vere) con tre comete di chi ai pugni dal +12, comete in orbita attorno alla cima.
  `aura_armatura(…, tipo)`: stesso tema attorno al corpo (archi, fumo ai piedi, fiamme dal suolo, comete e un diadema di stelle), ora
  dal +7; dal +12 oggetti attorno alle caviglie (`segno_passi.gd`, sotto: prima era un cerchio di rune). Prova: vetrina con `--gradi=4,4,4,4 --up=7,9,12,15`. Storia: l'autore aveva chiesto di
  «correggere» gli effetti e li avevo abbassati (abbagliavano), poi li ha voluti più ricchi: tenere le forme leggibili.
  **Bastone**: `Equip.Piombo` lo tiene quasi a piombo (85%) anche se la mano si inclina, presa a 1,14 m dalla base, braccio
  lungo il fianco (`POSE.staff`): prima il braccio era piegato sulla pancia e il bastone attraversava manica e veste.
  Ritocchi successivi («ritocca il ritoccabile»): saette più sottili con anima chiara e alone nel colore del tema; aura
  del Mistico con due corone di luci (a terra e sopra la testa) e più stelle in orbita; senza calzari si indossano i
  `sandali` (prima piedi nudi); sull'uomo crocchia e chioma lunga del pacchetto diventano `capelli_corti`.
  Visto a schermo in vetrina: le 4 classi ai 4 passi da fermi; Lama in corsa e in attacco, Mistico in attacco (video).
  Non visto: nel gioco col server.

## Destrieri e tecniche a cavallo
- **Destrieri per classe** (richiesta dell'autore: «cavalli veri e in base alla classe, tematizzati; a livello massimo
  effetti sempre tematizzati molto importanti»; niente cerchi o linee a terra: «proprio effetti»).
  `tools/blender/destrieri.py` → `client/assets/modelli/destrieri.glb` (`python3 tools/blender/destrieri.py --
  client/assets/modelli/destrieri.glb [--solo lama] [--anteprima cartella] [--niente-glb]`, ~15 s; poi `npm run godot:dati`
  e `--import`). Il corpo nasce da sezioni anatomiche (tronco, collo, testa, zampe con ginocchia, garretti e nodelli,
  masse di spalla e groppa) fuse in una pelle sola col Remesh a voxel, lisciata (molto sul tronco, poco su zampe e muso)
  e ridotta a ~2700 triangoli con le normali della pelle fitta; pesi col calore delle ossa di Blender. Parametri per
  classe (`CLASSI`: tronco, fondo, zampe, collo, collo_alto, testa, muscoli, crini): **Lama** destriero da guerra massiccio,
  baio scuro con lista e balzane; **Ombra** corsiero nero asciutto, criniera rasata a cresta, occhi accesi; **Monaco** sauro
  compatto dai crini biondi, quattro balzane; **Mistico** bianco pomellato slanciato, collo alto, crini lunghissimi.
  Scheletro proprio (30 ossa: `hips, spine, chest, neck1, neck2, head, spalla/avambraccio/stinco_a/piede_a_L/R,
  coscia/gamba/stinco_p/piede_p_L/R, tail1-3, ear_L/R`, più `crini` = vento della criniera, `sella` = seggio, `muso`).
  **Godot rinomina le ossa degli scheletri dopo il primo dello stesso file (`hips_2`, `hips_3`…)**: usare
  `Destrieri.osso(sk, nome)` / `Destrieri.suffisso(sk)`, mai `find_bone` col nome nudo.
  Azioni `<classe>:fermo|passo|corsa|impennata` (classe `Andatura`: il corpo si muove come deciso e le zampe seguono
  il nodello con la cinematica inversa, zoccoli fermi in appoggio; corsa = galoppo a tre tempi con sospensione, 14
  fotogrammi: a 12-16 m/s la falcata è di 6-7 m come un cavallo vero).
  Finimenti in oggetti `<classe>_tAB` (visibili dal passo A al passo B; passi = livelli 1-5, 6-12, 13-19, 20:
  `Destrieri.PASSI`), costruiti con `p_avvolgi` (gusci attorno a un asse, anche a file di lamelle), `p_drappo` (stoffa che
  pende a piombo), `p_cinghia`, `p_tubo3d`, `p_arcione`, `p_nappa`, `p_anello`, `p_placca`. Lama: sella laccata → pettorale
  con lo specchio → pettiera e groppiera a lamelle, gualdrappa del regno, frontale di ferro → gorgiera a lamelle, corna
  d'oro, pennacchio, stendardi. Ombra: cuoio borchiato e bisacce → maschera d'acciaio, collare a punte, sciarpa del
  regno → mantello rosso lacero, lame sulla cresta, pugnali. Monaco: cavezza e corde, grani e nappe → collana di grani,
  sonagli, stuoia → anelli d'oro alle zampe, disco del sole. Mistico: gualdrappa ricamata → pendenti di giada, disco di
  giada, talismani → drappo del regno sulla groppa, diadema, mezzaluna, nastri.
  Dati per lo shader (niente texture): UV.x = casella della parte (`SLOT`), UV.y = curvatura o metri dal bordo × 2,
  UV2 = (metri lungo il pezzo / 4, occlusione), colore dei vertici = posizione a riposo (macchie, balzane, lista e
  pomelli restano fermi sul mantello) e in alfa quanto il crine è libero. `destriero.gdshaderinc` + `destriero.gdshader`
  (corpo) e `destriero_finimenti.gdshader` (due facce); orli ricamati col motivo della classe.
  Client: `destrieri.gd` (`Destrieri.crea(classe, livello, regno)` → `Destrieri.Destriero`, un `Personaggio` con `muovi`,
  `impenna()`, `posto()`; tabella `CLASSI` con mantelli, materiali e taglia; materiali condivisi per classe e regno).
  `Entita.in_sella(livello)` prende ora il **livello** del destriero (`sella` = livello): sceglie il destriero dalla classe
  (`info.cls`), impenna alla salita, e a ogni fotogramma siede il cavaliere sull'osso `sella` (`_siedi`: segue sobbalzi e
  impennata; i fianchi letti dalla posa vanno sul seggio). `posa_sella.gd` apre e abbassa le cosce sopra l'animazione
  «sella». Il server manda il livello agli altri in `ml` (accanto a `mt`, che resta per il browser).
  **Effetti del livello 20** (`Destrieri.EffettiDestriero`, shader `destriero_fx` con fiamma / stella / ciuffo di saette
  su quadrati rivolti alla visuale, `destriero_sagoma`): Lama saette agli zoccoli, sugli stinchi, lungo la criniera e
  attorno al corpo, scintille e scie elettriche al galoppo; Ombra fumo che cola da criniera e coda, lingue viola, occhi
  di brace, sbuffi agli zoccoli e tre sagome in ritardo al galoppo (copie della pelle sullo stesso scheletro); Monaco
  fiamme su zoccoli, criniera e coda, lingue di fuoco che si staccano, veli caldi, strisce di fuoco; Mistico comete in orbita attorno alla schiena
  (`comete.gd`: un'ellisse lunga quanto il cavallo), stelle su criniera e coda, una costellazione sopra la testa, polvere di stelle. L'alone degli zoccoli è una
  cupola che poggia a terra (`forma 3`): tondo, il terreno lo tagliava dritto. Le scie al galoppo cominciano a filo e poi si allargano. Criniera, coda e zoccoli hanno luce propria
  nello shader (`stile_luce`). Nessuna luce dinamica, nessun segno a terra; ~40-90 particelle e 10-25 quadrati a destriero.
  Triangoli (corpo con crini e zoccoli / con i finimenti ai passi 1-4): Lama 4,1k / 4,8k-5,9k; Ombra 3,5k / 4,1k-4,8k;
  Monaco 4,0k / 4,7k-6,3k; Mistico 4,1k / 4,7k-5,9k. `destrieri.glb` 1,6 MB.
  **Scuderia** senza server: `godot --path godot res://scene/scuderia.tscn --fixed-fps 30 -- [--classi=lama,ombra]
  [--livelli=1,6,13,20] [--cavaliere=1 --equip=1] [--posa=fermo|passo|galoppo|impennata] [--corre=1] [--fasi=7
  --azione=corsa] [--vecchio=1] [--spento=1] [--yaw=1.1 --zoom=1 --mira=1.3 --su=0.2 --cx=0] --foto=x.png [--film=4]`.
  `tools/blender/anteprima.py`: anteprima di una mesh con numpy, senza GPU (usata da `--anteprima`).
  Visti a schermo (scuderia): le 4 classi ai 4 passi, con e senza cavaliere, fermi, galoppo (anche in movimento con le
  scie), impennata, fasi del galoppo; in gioco col server Lama, Ombra e Mistico al livello 20 (salita con impennata,
  galoppo con sagome e fumo). **Non verificati**: destrieri degli altri giocatori in gioco (`ml`), il passo (solo le
  fasi), prestazioni con molti destrieri al 20, Forward+, tecniche a cavallo sopra il destriero nuovo, cavaliere donna
  su tutte le classi (vista solo la Mistica), client nel browser (usa ancora `animali.glb`).
  Difetti noti: barda e drappi sono rigidi (al galoppo le zampe li attraversano un poco), le mani non reggono le
  redini e l'arma resta in pugno, ciocche della criniera piatte viste da vicino, la criniera lunga del Mistico al
  galoppo si alza troppo compatta, le fiamme perse dagli zoccoli del Monaco sono globi tondi, Ombra ai passi 1-2 poco
  diversa (nero su nero).
- **Tecniche a cavallo per classe** (l'autore: «fammi anche le spell della cavalcatura dedicate per classe»): al posto
  delle quattro uguali per tutti, quattro per classe (`MOUNT_SKILLS[classe]`, `mountSkillsOf` in `shared/data.js`), ai
  livelli 1, 5, 10 e 15 del destriero (`hlvl`); il livello della tecnica è quello del destriero, non usano risorsa né
  tempo di lancio, ognuna ha la sua ricarica e si usano galoppando. **Lama** Falciata dalla Sella · Carica Travolgente
  (in linea, stordisce) · Impennata di Ferro · Galoppo del Tuono (carica lunga + tre scariche); **Ombra** Lame al Galoppo
  (un Marchio a ogni colpito) · Passaggio Tagliente (attraversa il bersaglio, due Marchi) · Agguato dal Buio (alle
  spalle, fa esplodere i Marchi e a catena quelli vicini) · Branco d'Ombre (quattro sagome che inseguono, un Marchio
  l'una); **Monaco** Onda Ardente (in linea oltre il bersaglio) · Zoccoli di Fiamma (scia di fuoco per 5 s) · Balzo della
  Gru Ardente · Ruota del Sole (tre giri che seguono il cavaliere, lasciano in fiamme); **Mistico** Dardi d'Astri · Velo
  di Stelle (difesa e passo, anche al gruppo entro 15 m) · Cometa · Pioggia di Stelle (sei scrosci che seguono).
  Campi nuovi del motore (`resolveSkill`, valgono per qualsiasi tecnica): `linea` (colpisce chi sta entro N metri dalla
  linea percorsa; `lineaOltre`), `oltre` (lo scatto finisce N metri dopo il bersaglio), `segue: 'se'|'bersaglio'` (le
  ondate seguono chi lancia o il bersaglio), `scia` (tratti a terra che bruciano chi li calpesta). Le tecniche
  dell'Ombra erano nate con le Ferite del kit bocciato: ora usano `marca` ed `esplode` come a piedi.
  Client: `tecniche_destriero.gd` (`TecnicheDestriero.tecnica`, chiamata da `Effetti.tecnica` quando la tecnica ha
  `mount`: effetti per tecnica nei colori del destriero, niente segni a terra), barra in sella, icone, scuderia.
  Prova: `node tools/prove/destriero.mjs [porta]` (134 verifiche; `--misura` dà i danni al secondo in sella).
  Viste a schermo in gioco le quattro tecniche di ogni classe sui fantocci. **Non verificati**: taratura dei danni in
  sella rispetto a quelli a piedi (non misurata dopo il passaggio ai Marchi), in movimento vero col galoppo, in gruppo,
  il client nel browser (mostra le tecniche ma con gli effetti vecchi).

## Armi e destrieri di notte (Blocco 18)
- **Armi** (`shader/arma.gdshader`, `Forme.mat_arma(tipo, grado, parte, colore, ruvido, tratto, largo)` in
  `forme_armi.gd`): al posto del metallo piatto di prima, acciaio battuto (pieghe, graffi della mola, tempra ondulata
  lungo il filo, solchi), legno con le venature, ferro e oro delle guardie macchiati. `parte` 0 metallo, 1 lama (UV.x 0
  filo … 1 dorso, UV.y metri: le mette `Forme.lama`), 2 asta (UV.x giro, UV.y metri, UV2.x giro in metri: le mette
  `Forme.tubo`). Dal **grado 3** ogni tipo porta segni incisi (`NOTTE`: disegno, colore del metallo al buio, luce): spada
  scrittura inventata e una vena di fulmine sul dorso, pugnali falci di luna e spine, arco le fasi della luna, pugni
  crepe di brace, bastone una costellazione che sale a spirale. Di giorno sono incisioni; seguendo l'uniforme globale
  `notte` si accendono dall'impugnatura alla punta mentre cala il sole, e il metallo si fa blu notte. Il grado 4 ha un
  filo di luce anche di giorno. I potenziamenti (+7…+15) passano dagli uniformi `brace` e `brace_forza` (l'arma arde a
  chiazze che corrono lungo la lama, più forte sul filo, e lascia leggibili i segni): `Equip.effetti_arma`.
  **Da sapere**: i segni della prima stesura somigliavano a ideogrammi veri: ora `glifo()` li compone da cuori, cappelli e
  piedi astratti. `Forme.tubo` aveva i triangoli al rovescio (la luce arrivava dal lato sbagliato): corretto.
  Vetrina: `--armi=spada,pugnale,arco,pugni,bastone --gradi=3,4 [--up=12] --notte=1` (le armi in fila, senza figure),
  `--arma=bow`, `--notte=0…1`.
- **Destrieri del livello massimo** (`mantello_notturno` in `destriero.gdshaderinc`, solo con `stile_luce` > 0): di notte il
  corpo non ha più un mantello, è un pezzo di cielo della sua classe — Lama una nube di tempesta coi lampi dentro, Ombra
  un'eclissi nera con le vene viola, Monaco carbone con la brace che sale dalle zampe, Mistico una galassia con le stelle —
  e sotto il ginocchio le zampe si sfrangiano in fumo (`discard`). Il cambio sale dalle zampe alla testa mentre cala il
  sole. Finimenti e particelle restano quelli. La prima stesura del Monaco, a celle, sembrava una giraffa: venature.
  Scuderia: `--notte=1`.
- **Luce delle armi potenziate**: quella dei pugnali (+9 in su, due, a un palmo dal corpo) tingeva tutta la figura.
- **Segni a terra** (gli oggetti alle caviglie, scintille e fumo ai piedi): stanno sotto `Personaggio.terra()` ed `Entita._posa_segni` li posa sul
  terreno com'è, anche su un pendio e sotto il cavallo (prima galleggiavano alla sua pancia). In sella la luce di un'arma
  potenziata si abbassa a un quarto. L'alone delle armi non c'è più: è fuoco (qui sotto).

- **Che cosa gira attorno alle caviglie** (Blocco 38; `segno_passi.gd`, `fx_passi.gdshader`): dal +12, e di più al +15 o Leggendaria, al posto del cerchio di rune disegnato per
  terra (l'autore non vuole cerchi e linee piatte; dentro aveva anche una stella a sei punte). Oggetti veri, uno per classe: **Lama** punte di spada spezzate, dritte con la punta
  in giù, lo sguscio acceso; **Ombra** gocce che si gonfiano da terra e cadono all'insù (niente segni a terra: solo fumo e gocce, richiesta sua); **Monaco** una collana di grani di
  legno, i più grossi d'ottone, con la brace nella scanalatura; **Mistico** otto lune che mentre girano crescono e calano, con mari e crateri. Restano indietro quando si corre (fino a
  0,6 m) e si allargano quando si colpisce (`Personaggio.impegnato`). Un disegno per figura, i movimenti li fa lo shader, spariscono a 48 m; in sella il giro si allarga col
  destriero ma i pezzi no (lo shader divide per la scala del nodo). Le misure sono da vista di spalle a nove metri: a tre metri le lame parevano larghe, a nove erano fili.
  Del Mistico è andato via anche il giro di lucine rasente a terra. `Equip.cerchio_rune` non c'è più (1 gennaio).
  Dal 1 gennaio i pezzi sono vecchi, con le pelli dipinte (`fx_passi.gdshader`, non passa dal traduttore): *Lama* ferro rotto e rugginoso con la brace nello sguscio a tratti; *Ombra* gocce d'inchiostro con la coda che si strappa; *Mietitore* teschi
  ingialliti con la brace in fondo agli occhi; *Negromante* mani che portano su la terra da cui escono. Le lune del Mistico non servivano più a nessuno e sono andate via.
- **Il cavallo che lancia le sue copie** (1 gennaio): le sagome del destriero dell'Ombra erano cavallini di vetro lilla. Adesso `destriero_sagoma.gdshader` è inchiostro pieno col contorno a setole, mangiato a chiazze (`forza`: quanto ne
  resta); lo usano il galoppo (`destrieri.gd`) e le tecniche (`tecniche_destriero.gd`). I crini smorti del cavallo pallido hanno la brace verde in qualche filo soltanto: a puntini chiari erano una coda di menta. Le fiamme sono
  `pn_fiamma` (`effetti.md`, «A pennello»).

## Le armi nello stile antico (1 gennaio)
Erano la cosa più brutta da vicino: la lama passava dal traduttore (`stile-antico.md`) e a tre centimetri il pixel era una scacchiera bianca e rosa, l'alone un foglio di cellophane colorato, le faville stecchini quadrati, l'impugnatura plastilina.
- **Il ferro** è `antico_arma.gdshader`, al posto di `arma.gdshader` coi suoi stessi parametri (`Antico.RIFATTI`): a tre millimetri il pixel, con le pelli dipinte di `scolpite.png`. Lama nera di forgia, tempra a onde, mola di traverso, ruggine alla
  guardia, **tacche vere** nel filo (lì si scarta il punto: la sagoma è morsa). I segni sono solchi larghi, di giorno scuri, di notte con la brace in fondo. Il potenziamento arde nelle crepe, sul filo a tratti e a chiazze che salgono: il ferro resta nero.
  `parte` nuove: 3 fasciatura a giri stretti, 4 elsa a nastro incrociato con la pelle di razza nei rombi (`Forme.fascia`), 5 un tizzone (`Forme.tizzone`: occhi, gemme). `Forme.opaco` e `Forme.luce` non vanno più usati per le armi.
- **Il fuoco** è `alone_arma.gdshader`, fuori dal traduttore. Spade, pugnali e falci: un nastro (`Equip.nastro_vampa`) steso lungo la *strada* della lama, che `Forme.lama` e `lama_curva` lasciano scritta nel metadato `strada`: segue anche le lame a onda e le falci,
  sta un palmo dietro al ferro, e se la punta guarda in giù corre al contrario (il fuoco sale). Un fuoco solo, pettinato di sbieco: una lingua alla volta, col suo contorno, erano piume di plastica. Passata la punta si raddrizza, sennò le due
  metà facevano una treccia; la strada va lisciata, o i denti del dorso la mandano a zig zag. Bastoni: fiamme in piedi (candela, lanterna, testa). Archi: solo la brace nei flettenti. Faville e fumo nascono **dal ferro** (`Equip._dal_ferro`).
- **Le ossa** (`antico_osso.gdshader` al posto di `osso.gdshader`, anche per le tecniche del Negromante): venature e crepe dipinte, la grana più larga sulle ossa grandi.
- Il ferro grigio, dopo la passata finale, è legno: la tinta di base va verso il blu (`vec3(0.76, 1.0, 1.36)`).
- **Icone della borsa**: `foto_icone.gd` mette alle armi gli stessi due shader, le fotografa di notte (si vede la brace dei segni) e con la posa più lunga (`ESPOSTE`); le altre cose come prima.
- Al banco: `scena.sh prova_mappa NOME --mappa=regni --ore=13,22 "--armi=spade:spada.1.0+spada.4.15,falci:falce.3.9"` (tipo.grado.potenziamento[.rarità]) mette le armi in fila nel mondo vero, con la passata finale; `<gruppo>_v_<ora>.png` è da vicino.

## Falci, ossa e i cavalli dei morti (26 dicembre)
- **Falce** (`Forme.falce`, tipo `scythe`, id `falce_fienaia` → `falce_eclissi`, poi `falce_5…60`): 1 ferro da fieno · 2 dorso strappato, teschio alla giuntura · 3 becco di corvo · 4 lama d'eclissi con le vene accese (`arma.gdshader`, motivo 6) e
  una seconda lama dietro. Si tiene a due mani come i bastoni; nelle foto la lama sta lungo X (guardandola lungo Z la si vede di faccia).
- **Destrieri**: Mietitore e Negromante cavalcano i modelli di Monaco e Mistico (`Destrieri.MODELLO`), con mantello, finimenti e fuochi loro: nero di pira e cavallo pallido. `_ossa_addosso` gli cala un cranio sul muso (dal secondo passo), teschi al
  petto (terzo), costole sulla groppa (quarto). Di notte, al massimo, il cavallo pallido è fumo freddo con le costole accese dentro (`mantello_notturno`, stile 4).
- **Tecniche a cavallo**: Solco, Zoccoli della Pira, Calata del Boia, Ruota delle Falci · Schegge d'Osso, Velo d'Anime, Teschio Cadente, Pioggia d'Ossa.

## I pezzi unici degli Esattori (26 dicembre)
Per chi costruisce le armi un pezzo unico è il **quinto grado** (`Unici.UNICO`, `Unici.grado(it)`): ce n'è uno per tipo, perciò `Forme.spada(a, 5)` basta a dire quale. I copricapi unici non stanno in `antiche_*.glb`: li appende alla testa `Unici.capo`.
- Le forme sono quelle dei tre colossi, alleggerite: `tools/effetti/unici.py` (dentro Blender) → `modelli/unici.glb`, 737 KB contro 22 MB. Normali e colori vengono dal vertice più vicino della scultura intera, perciò a duemila triangoli il rilievo resta.
- Un'arma unica arde del colore del suo Esattore, non di quello della classe: i temi `sword_u`, `daggers_u`, `bow_u` in `Equip.STILE_DI`.
- **Trappole**: la striscia di `Esattori._striscia` ha le normali verso l'interno (lì è tutta luce propria e non si vede; con la carta illuminata restava nera). `esa_rotolo.gdshader` muove i vertici di mezzo metro: si costruisce il nastro grande e si rimpicciolisce il nodo.
  `foto_icone` conta anche i `MultiMesh` (facce, tavolette), sennò il ritratto esce tagliato.
- Al banco: `scena.sh vetrina nome --indosso=lama:m:spada_rintocco+campana_kotoba,ombra:f:velo_nanashi`; i poteri con `prova_fx --lista=unico@sipario`.
