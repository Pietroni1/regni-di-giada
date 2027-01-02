# Gli effetti delle tecniche

## Temi, gradi, kit nel client
- **Aspetto delle tecniche per livello dell'abilità** (richiesto dall'autore): il server manda il livello nell'effetto
  (`fx` `sk` con campo `l`); `Effetti.grado()` lo traduce in 5 gradi — Appresa (1), Affinata (5), Esperta (10), Maestra (15),
  Perfetta (20) — e `_arricchisci` aggiunge strati (rune, eco del colpo, più saette/proiettili, crepe e onda, sigillo
  d'oro e tinta dorata al 20); le forme principali crescono dell'8% a grado. Il grado compare nella finestra Abilità e nel
  tooltip. Comando GM `/abilita id livello` per provarli. Visto a schermo: Lama del Tuono ai livelli 1, 10 e 20.
- **Temi visivi per classe e Via** (richiesta dell'autore: «il tema delle abilità è molto tutto fulmini, diversifichiamolo per
  classe»): `Effetti.tema_di(sk)` ricava il tema dalla Via (`sk.via`), altrimenti dalla classe (`sk.cls`); `PALETTE` dà i tre
  colori del tema (il colore della tecnica non conta più, salvo la virata all'oro del grado Perfetta). Temi: **acciaio** (Lama
  base: fendenti netti, scintille di metallo), **fulmine** (Via del Fulmine: le uniche saette), **roccia** (Montagna: `lastre`
  che spuntano, `schegge`, crepe, polvere), **ombra** (Ombra base e Pugnali: `fumo` e `nube` viola, `taglio_ombra` scuro col
  bordo acido, `gocce`, `sagoma` = copie d'ombra), **vento** (Arco: scie d'aria, `petali` usati come penne, mirino dorato),
  **fiamma** (Monaco base e Ferro: impronte di palmo, onde calde, `fiamme`), **loto** (petali e fiori che sbocciano, onde
  verde giada), **astrale** (Mistico base e Tempesta: costellazioni, `stelle`, `raggio_luce`, vento stellato), **giada**
  (Benedizione: colonne verde-oro, sigilli, `cupola`). Ogni tema ha la sua funzione (`_acciaio`, `_roccia`, `_ombra`, `_vento`,
  `_fiamma`, `_loto`, `_astrale`, `_giada`) che sceglie per `fx`; le cavalcature (tema `neutro`) e ogni `fx` non previsto
  ricadono su `_generico` e, per le aure, su `_aura` (un `fx` sconosciuto non dà errori). `_arricchisci` (gradi), `_risonanza` e
  `_firma` (segno a terra di annuncio/Affinata) seguono il tema; le 4 Supreme (`_suprema`) hanno una regia per classe nel
  loro tema. Nuovi shader (i segni piatti di `fx_forma`, mirini, sigilli, stelle, sono stati tolti il 1 gennaio: in fondo, «A pennello»),
  `fx_ombra` (taglio scuro, fusione normale), `fx_cupola`; `fx_fendente` ha il parametro `bianco`. Texture di particelle
  (stella, petalo/penna) generate da codice. Leggerezza: particelle poche, `proiettile`/`fulmine` hanno `luce := false` quando
  ce ne sono molti (niente luci dinamiche in serie).
  **Scatti** (`fx: 'dash'`): `_carica` (Lama: scia a terra, polvere lungo il percorso, saette se Via del Fulmine, lastre se
  Montagna, impatto frontale) e `_teletrasporto` (Ombra: sbuffo di fumo alla partenza e un altro alle spalle del bersaglio,
  nessuna scia). Partenza da `fx`/`fz` del messaggio; l'arrivo da `tx`/`tz` se il server li manda, altrimenti si ricava dal
  bersaglio (davanti, o alle spalle per l'Ombra) perché chi scatta può non essere ancora stato spostato nel client.
  **Buff di classe** (`fx: 'buff_lama'`, `'buff_ombra'`, `'buff_monaco'`, `'buff_mistico'`: Grido di Guerra, Velo d'Ombra,
  Respiro del Drago, Benedizione degli Astri; `_buff_classe`): con `ally: 1` (effetto mandato agli alleati) la versione è ridotta.
  Prova senza server: `godot --path godot res://scene/prova_fx.tscn --fixed-fps 30 -- --classe=lama --lista=squarcio,carica@fulmine
  --cartella=/percorso --t=0.15,0.5 [--l=20] [--ris=1] [--dist=10]` (`id@via` forza la Via; `#polvere`, `#nube`, `#fumo`, `#forma`
  provano i mattoni; `base` fotografa la scena vuota); la scena di prova non è nel repository.
  Visti a schermo (scena di prova, Compatibilità): tutte le tecniche di base e di Via delle 4 classi, le 4 Supreme, i 2 scatti,
  i 4 buff, gradi 10/15/20 e Risonanza su alcune. **Non visti**: in gioco col server (solo la scena di prova), il rendering
  Forward+, i buff sugli alleati, `tx`/`tz` dello scatto, prestazioni con molti giocatori che lanciano insieme.
- **Kit a pochi tasti nel client Godot**: finale con Risonanza mostrato ad area (`Effetti._risonanza`), barra di lancio
  del bersaglio e barretta sulle targhette (`gioco.lanci_nemici`), avviso a terra per i lanci ad area (`AvvisoTerra`, in fondo), scritta
  «INTERROTTO», il tasto dell'Interruzione lampeggia quando il bersaglio lancia e quello del finale quando c'è la
  Risonanza; ruoli rinominati (Colpo base, Colpo finale, Interruzione). Il client nel browser non è stato aggiornato ai
  nuovi kit: funziona ancora ma mostra testi e tacche dei ruoli vecchi.

## Blocco 15 (fatto): una regia propria per ogni tecnica di Lama, Monaco e Mistico
L'autore: «personalizziamo ed epicizziamo gli effetti delle spell». Prima Lama, Monaco e Mistico avevano effetti per
TIPO (`fx`: slash, spin, bolt…) dentro il tema della Via: due tecniche dello stesso tipo si somigliavano, ed erano
quasi tutte segni piatti a terra (anelli, sigilli, rune) più particelle. Ora **ogni tecnica ha la sua figura**, fatta
di **oggetti veri nello spazio** (l'Ombra aveva già le sue regie; le tecniche a cavallo pure).
- `godot/script/tecniche.gd` (`Tecniche.ha(sk)` / `Tecniche.tecnica(fx, c)`, chiamata da `Effetti.tecnica` prima dei
  temi; elenco `REGIE`, una funzione per tecnica). Chi non è nell'elenco (scatti, auree, Risvegli, Supreme, Ombra)
  passa per le strade di prima. Queste tecniche **non** passano più da `_arricchisci` né da `_firma` (niente segni a
  terra d'annuncio): la figura cresce da sé col grado di padronanza (`c.g`: più lame, più pugni, forme più grandi) e
  al grado Perfetta c'è una salita di scintille d'oro. `_potenziato` (Risveglio) resta; la Risonanza ha una versione
  sua (`Tecniche._risonanza`: un anello vero e una figura del tema su ogni nemico vicino — spade che cadono, lastre,
  pugni dall'alto, loti, lance, colonne di giada).
- **Oggetti spettrali**: `shader/fx_spettro.gdshader` (corpo velato nel colore, contorno e venature accesi, `fase`
  0-1: nasce, resta, si sbriciola dal rumore) e `Tecniche.mat(c1, c2, pieno, forza, grana, esce)`. Attrezzi:
  `spadone` (la forma VERA della spada del grado, `Forme.spada`, ingrandita; `punta = true` mette l'origine in punta),
  `pugno`, `palmo`, `lancia`, `scheggia` (rombo di stella), `loto` (petali che si aprono: `_sboccia`), `ala` (ventaglio
  di penne), `onda` (anello vero, un toro attorno a un asse qualsiasi: sostituisce gli anelli a terra), `fascio`
  (cilindro di luce fra due punti), `_scaglie` (piastre che si chiudono sul corpo), `lama_cade`, `_lancia_cade`,
  `_pugno_vola`, `nasce`/`vola`, `base(dir, su)` (asse Y lungo una direzione). **Da sapere**: i colori chiari dei temi
  moltiplicati diventano bianco (`mat` satura il colore del corpo); le lame a facce piatte non hanno contorno acceso
  (la luce di taglio vuole normali curve): contano le venature.
- **Lama**: *Squarcio* spada di luce che spazza davanti (croce dal grado Esperta); *Fendente Rotante* ruota di 3-5
  spade attorno a sé; *Affondo dell'Ira* l'ira prende fuoco, una spada di sei metri parte da dietro le spalle e
  trapassa il bersaglio (lame di scorta col grado); *Lama del Tuono* una spada di fulmine alta come una casa cade dal
  cielo, resta piantata a scaricare archi elettrici, poi esplode; *Martello della Montagna* un maglio di roccia con
  le fasce di brace cala dall'alto, lastre e schegge; *Radici della Montagna* tre onde di lastre, un filo di brace
  da ogni nemico provocato, scaglie di pietra che si chiudono addosso.
- **Monaco**: *Pugno di Ferro* un pugno di fuoco grande come uno scudo (due dal grado Esperta); *Calcio della Gru* due
  ali di fuoco che spazzano il giro e penne ardenti; *Onda di Chi* carica fra le mani e un fascio con gli anelli che
  gli corrono lungo; *Palmo che Spezza* una mano aperta alta due metri; *Raffica dei Cento Pugni* grandinata di pugni
  e un pugno enorme in fondo; *Pelle di Bronzo* piastre di bronzo che si chiudono sul corpo, gong; *Vortice Interiore*
  un loto grande quanto una stanza sboccia sotto il bersaglio; *Meditazione* loto sotto chi medita, luci di giada.
- **Mistico**: *Dardo di Luce* scheggia di stella che gira con la coda (due di scorta); *Sfera Celeste* sfera
  armillare che vola e si spalanca in cupola e pioggia di stelle; *Lancia di Luce* una lancia di otto metri scende di
  sbieco, ventaglio di lance minori; *Giudizio del Cielo* la porta del cielo (due cerchi con le stelle incastonate) e
  una colonna larga come una torre; *Sigillo del Silenzio* talismani di carta che girano attorno alla testa e
  bruciano; *Occhio del Ciclone* archi di vento che salgono girando; *Scudo di Giada* piastre esagonali che si
  incastrano in cupola; *Benedizione di Giada* aureola che scende, due ali di luce, penne d'oro.
- **Banco di prova** (ora nel progetto): `godot --path godot res://scene/prova_fx.tscn --fixed-fps 30 -- --classe=lama
  --lista=squarcio,lama_tuono@fulmine --t=0.12,0.3,0.6 --cartella=DIR [--l=20] [--ris=1] [--pot=1] [--bersagli=5]
  [--notte=1] [--zoom=1.3] [--mira=2.2] [--film=2.3]` (`id@via` forza la Via; foto `<id>_<ms>.png`; con `--film` e
  `--write-movie` lancia e aspetta). Usa un quadrato del terreno vero attorno a (-228, -228).
  **Da sapere**: i veli bianchi a triangolo accanto a chi attacca nelle foto sono la scia dell'arma (`Equip.Scia`) a
  pochi fotogrammi al secondo, non un difetto delle tecniche.
- Visti nel banco di prova: tutte le 22 tecniche a quattro istanti; in gioco col server Squarcio, Fendente, Lama del
  Tuono con la Risonanza (di notte) e Lancia di Luce (di giorno). **Non visti**: le altre in gioco, con molti giocatori
  insieme (ogni spada gigante è una decina di mesh; la Raffica lancia 12-28 pugni da 7 mesh l'uno in mezzo secondo),
  le cure su un alleato vero, i gradi 0 e 4 di tutte.
- **Le quattro Supreme rifatte** nello stesso stile (`Tecniche.suprema`, una chiamata sola: le ondate le conta la
  regia; la vecchia `_suprema` di effetti.gd è stata tolta). **Giudizio dei Cento Tuoni** (Lama): la carica, sei spade
  di fulmine cadono in cerchio attorno al bersaglio e lo chiudono in una gabbia di archi elettrici, poi la spada
  maestra di dodici metri. **Danza delle Mille Ombre** (Ombra): le copie piantano nel bersaglio, da ogni lato, pugnali
  d'ombra lunghi due metri (`pugnalone`: la forma vera dei pugnali) che restano conficcati e vengono strappati via
  tutti insieme; una lama anche sui vicini; **nessun segno a terra** (prima c'erano nube, anello e mirino).
  **Ascesa del Drago Celeste** (Monaco): un drago di fuoco vero (`Tecniche.Drago`: testa con corna e baffi, 24
  segmenti con la cresta, sale a spirale attorno al Monaco), un anello di fiamma a ogni ondata, il ruggito in cima.
  **Collera del Cielo** (Mistico): la porta del cielo (`_porta`, la stessa del Giudizio del Cielo) sopra l'area, una
  pioggia di lance di luce e schegge di stella, in fondo la lancia maestra dentro una colonna.
- **Scatti**: `Tecniche.carica` (Lama: una spada di luce apre la strada, sagome lungo il percorso, urto in piedi
  all'arrivo; archi elettrici o lastre secondo la Via) e `Tecniche.balzo` (Monaco: arco di fuoco nell'aria, ali della
  gru in cima al salto, atterraggio). Passo d'Ombra, Ala di Vento e Passo di Luce restano quelli di prima.
  Non toccati: auree, Risvegli, le tecniche dell'Ombra (avevano già regie proprie).
  Viste nel banco di prova le quattro Supreme e i due scatti; in gioco col server il Giudizio dei Cento Tuoni (di
  notte) e l'Ascesa del Drago (di giorno). **Non viste in gioco**: Mille Ombre e Collera del Cielo, i due scatti (nel
  banco chi scatta non si sposta), le Supreme con molti giocatori (la gabbia della Lama tiene sette spade giganti e
  una quarantina di archi elettrici per un secondo e mezzo). Difetto: la porta del cielo sta a 8 m e con la visuale bassa
  può restare fuori dallo schermo. (Sagome e drago sono stati rifatti: Blocco 22.)

- **Il fumo rasente a terra** (`Equip.fumo_basso(p, alto)`, oggi `fumo.gdshader` con `Equip.mat_fumo(alto)`): un cartello di fumo che entra nel suolo si vede tagliato in una riga dritta. Questo materiale
  si dirada negli ultimi 22 cm: `alto` è quanto il nodo delle particelle sta sopra al terreno (lo shader legge la sua posizione, `NODE_POSITION_WORLD`). Usato ai piedi dell'Ombra,
  nella sua aura e nella polvere dei cocci; da usare per ogni fumo che striscia. Su un pendio ripido il lato a monte si dirada più in alto: non si nota.

- **Auree di classe** (1 gennaio, nello stile antico; **questa voce sostituisce la parte sulle auree di quella qui sotto**): `aura_via.gd` e `fx_aura.gdshader`. Cose vere che girano attorno a chi le accende, ognuna col suo fuoco dietro.
  *Lama* tre spade di chi è caduto (una diritta, una ricurva, una spezzata) che bruciano con la punta in giù; *Ombra* cinque lame da lancio che corrono basse e un velo di fuoco nero ai piedi; *Mietitore* cinque corvi con la brace
  sull'orlo delle penne, e le piume che perdono; *Negromante* quattro teschi che guardano dove vanno, con l'anima che resta indietro.
  - **Una mesh sola per aura** (prima 15-30): che figura è sta nel colore del vertice, il giro lo fa lo shader (`giro`: raggio, quota, velocità, fase). Un'aura nuova è una voce in `AuraVia.FORME` e le sue figure in `figura()`.
  - **Vive con chi la porta**: resta indietro se corre; quando combatte si allarga, gira più svelta e scotta di più (`stato`). Si accende quando il gesto arriva in fondo (`divampa`, chiamata da `Tecniche.aura_accendi`): un giro di lingue vere
    divampa da terra, le cose escono dal petto; quando si spegne ci tornano (`spegni`). Chi entra in vista con l'aura già accesa non la vede divampare.
  - **Insidie trovate**: un fuoco fatto con un telo solo, piegato dietro alla lama, è una bandiera: servono tante lingue piccole una sull'altra. Una lingua che esce da terra col piede largo è una tenda, col piede tondo un pallone: il piede è a
    brandelli, e sul pendio segue il suolo (`pende`). Il fuoco nero vuole il colore solo sull'orlo e in qualche filo, e sotto una certa brace è nero davvero. Una faccia dipinta in una fiamma, da dove si gioca, è un occhio di pavone: ci va un teschio vero.
  - **Chi gioca si guarda di spalle**: il giro pende verso chi guarda (basso di qua, alto di là) e di qua corre (`quota`, `di_corsa` in `fx_aura`): le cose stanno ai lati e sopra la testa, davanti al mantello ci passano in fretta.
- **Auree a scelta, e il loro colore** (2 gennaio, per il Guardaroba): `AuraVia.crea(forma, tinta)`. Dieci forme, le quattro di classe e sei per chiunque: `maschere` (le facce di Omote: ferme a fissare chi le guarda, ogni 2,7 s si cambia scena),
  `fogli` (il registro di Nanashi: due rotoli che scorrono e bruciano, e pagine che salgono), `campane` (di Kotoba: non girano, dondolano e rintoccano, una è spaccata), `catene` (un giro storto che va a strappi, con gli ultimi anelli roventi e il ceppo),
  `lanterne` (di carta nera, la brace passa dall'una all'altra), `loto` (un fiore nero che respira attorno alle gambe, coi petali che se ne staccano). Le forme vengono da `tools/effetti/aure.py` → `modelli/aure.glb`; materie e movimenti da
  `fx_aura_scelte.gdshader`; quello che hanno in comune con le quattro (nascita, vampata, lingue) sta in `fx_aura.gdshaderinc`. Foto: `prova_fx --mondo=13 --bersagli=0 --aure=loto:gelo,campane --ore=13,19,22 --viste=dietro,davanti,lato,corsa,lotta,vampa,spegne`.
  - **Farne una nuova**: la forma in `aure.py`, la voce in `FORME` (`c`, `moto`, `quante`, `posa`), le figure in `figura()` con `_pezzo` e `_attaccata` (una lingua legata a un punto), il suo ramo `moto` in `vertex()`. Tetto: 4416 triangoli, un disegno.
  - **La tinta** è un colore da schermo qualunque; `_gradi` ne ricava i due gradi del fuoco (quello tenuto e quello rovente), quindi un colore nuovo non vuole lavoro. Senza tinta le quattro di classe restano com'erano, al pixel. Imparato: verdi, azzurri e viola
    accesi quanto il rosso sono neon (si tengono più bassi); un giallo scuro è oliva o cuoio (si tiene alto e si spegne verso il rame); il verde va spinto verso il giallo, sennò si confonde con la giada; oltre 0,86 di calore un orlo sottile viene bianco.
  - **Ogni forma col suo moto, contato da chi guarda** (`verso_chi`, 0 = davanti a lui): sei volte lo stesso giro con un oggetto diverso era una giostra. Chi passa davanti alla schiena scende ai polpacci, chi passa di là
    sta sopra il nome (`sopra_nome`): nel banco non si vede, in gioco gli elmi alti e il nome finivano addosso alla maschera di cima e alla catena.
  - Agli shader non si passano gli array delle costanti (`.duplicate()`): il motore prova a svuotarli e scrive «Array is in read-only state».
  - Un orlo acceso tutto uguale è un filo al neon: arde a tratti (`pn_rr` lungo l'orlo). Buchi tondi e pieni di luce sono fari: la bocca è lunga, coi denti, accesa solo in fondo. Petali diritti sono assi: vanno in fuori e poi in su.
- **Auree e Risvegli nello stesso stile, drago rifatto** (seguito: «continuiamo»).
  **Auree** (`Tecniche.aura(id)`, usata da `Personaggio.metti_aura`): oggetti
  che girano attorno al corpo al posto del cerchio di rune. *Aura di Guerra* tre spade di luce puntate in giù attorno
  alle spalle e faville; *Aura d'Ombra* quattro pugnali viola che corrono bassi e fumo; *Aura del Drago* un
  draghetto di fuoco che gira attorno al corpo senza fermarsi (`Drago.ciclo`); *Aura degli Astri* due cerchi azzurri a
  quote diverse con le schegge di stella d'oro e una coroncina sopra la testa. Girano con `Tecniche.Orbita`; materiale
  spettrale con `fase` ferma a 0,3. L'accensione (`Tecniche.aura_accendi`) è un'onda dal petto: la vecchia
  `_buff_classe`, con cerchi e colonne a terra, è stata tolta. Peso: 15-30 mesh per aura, finché resta accesa.
  **Risvegli**: all'accensione la figura della classe (`Tecniche.risveglio_accendi`, sopra lo scoppio di prima) —
  Lama un drago rosso e oro che le sale attorno a spirale e ruggisce; Ombra le ombre convergono e due anelli si
  stringono sul corpo; Monaco raggi di sole che partono dal petto; Mistico tre astri arrivano da lontano, si allineano
  sopra la testa e scende la luce — e finché dura **un segno addosso** (`Tecniche.emblema_risveglio`, tenuto da
  `tieni`): due ali di spade ai lati delle spalle che battono piano (`Battito`), l'eclissi nera con la corona cremisi
  sopra la testa (`VersoVisuale`), un cerchio di sole coi raggi attorno alla figura, tre astri in fila sopra la testa.
  **Regola per i segni addosso**: si gioca guardando il personaggio da dietro, quindi il segno deve INCORNICIARLO, non
  coprirgli la schiena (la prima stesura aveva un disco di sole e un ventaglio di spade sulla schiena: non si vedeva più
  il personaggio), e ciò che sta in alto va sopra il nome (`Tecniche.SOPRA` = 3,35 m). Due cerchi incrociati alla
  stessa altezza sembrano il simbolo dell'atomo: tenerli a quote diverse.
  Banco di prova: le auree e i Risvegli si provano con il loro id (`--lista=grido_guerra,risveglio_drago --dura=3`);
  `--io=1 --lontano=7 --yaw=1.57` inquadra chi lancia, da dietro come in gioco.
  Viste nel banco di prova e **in gioco col server** le quattro auree e i quattro Risvegli (da dietro, di giorno e di
  notte). **Non visti**: aura e Risveglio di un altro giocatore, lo spegnimento, in sella, peso con molti giocatori.
- **Da sapere per le prove**: ogni client intero nel container usa ~4 GB (il quarto in parallelo viene chiuso dal
  sistema, codice 137): due insieme sono sicuri, tre solo se non gira altro (`tools/banco/gioco.sh` fa la fila da sé). Il banco di prova e la vetrina ne usano molta meno. Prato aperto e piano
  per le foto in gioco: `/tp -200 -168` (la radura delle prove a −228/−228 ha alberi davanti alla visuale);
  `visuale 0 0.36 7.5;dietro` avvicina la visuale alle spalle.

## Particelle non additive (Blocco 18)
- **Fumo e particelle fantasma**: il fumo dell'Ombra ai piedi era una palla nera. Le `CPUParticles3D` non ancora nate hanno
  colore nero opaco e matrice zero, ma un materiale `BILLBOARD_PARTICLES` senza `billboard_keep_scale` ignora la scala: si
  vedevano tutte, a misura piena, nell'origine del corpo (con la fusione additiva il nero non si nota, con quella normale
  sì). Chi fa particelle **non additive** metta `billboard_keep_scale = true` (`Equip.mat_fumo`, `Effetti._materiale`,
  `Afflizioni.mat_goccia`). Il fumo ora è a sbuffi sfilacciati (`Equip.sbuffo`), girati e che si allargano salendo.

## Rocce spezzate (Blocco 19)
- Le lastre che spuntano da terra (Montagna, Suprema della Lama, impatti) erano prismi lisci color crema. Ora vengono da
  `rocce_rotte.gd`: `RocceRotte.lastra(i)` e `RocceRotte.sasso(i)` danno mesh a strati, col bordo rotto e irregolare (poche forme
  calcolate una volta, girate e stirate a ogni uso); `RocceRotte.materiale(vene, intera)` il materiale (`shader/antico_lastra.gdshader`: strati,
  spigoli chiari, terra al piede, crepe). Le crepe **ardono e si spengono** col colore delle `vene`: ogni lastra ha il suo
  `acceso` e il suo `seme` (parametri d'istanza), perciò il materiale è uno solo per colore.
- `Effetti.lastre(centro, raggio, quante, alt, durata, vene)` e `lastre_linea(…, vene)`: `vene` nero = pietra spenta. `schegge` usa i sassi.
- Una funzione anonima che cattura un nodo e scatta dopo che il nodo è sparito scrive «Lambda capture at index 0 was freed»: per
  spegnere le particelle si usa `p.set_emitting.bind(false)`.

## Luce che è luce (Blocco 22)
- **Cristallo del Mistico** (`Tecniche.cristallo`, `shader/fx_cristallo.gdshader`): sei facce piane con toni diversi, spigoli accesi, **pieno**. La scheggia di prima
  era un velo piatto e bianco: di giorno non si capiva che cosa volasse. Dietro ha una coda (`coda_luce`, `fx_coda.gdshader`): due piani in croce che si
  assottigliano, attaccati all'oggetto; un nastro disegnato dai fotogrammi, su un volo di due decimi, si staccava e pareva un'asse.
- **Fasci e colonne** (`fascio` con `fx_fascio.gdshader`, `Effetti.colonna` con `fx_colonna.gdshader`): un cilindro si vede come luce se la forza segue quanto lo si
  guarda di fronte (`dot(NORMAL, VIEW)`: chiaro in mezzo, niente sul bordo). `blend_premul_alpha` copre in parte lo sfondo: la luce solo sommata, sul prato di
  giorno, sparisce. Niente strisce a gradini (`floor(UV…)`): sembrano pixel.
- `prova_fx` fa il gesto vero della tecnica e aspetta che arrivi a segno, come il gioco: i tempi delle foto (`--t`) contano da lì; con `--subito=1`
  dall'inizio del gesto, e chi scatta corre davvero.
- **Fulmini** (`Equip.Saette`): spezzate frattali (il punto di mezzo si sposta, poi quello delle due metà…) disegnate come un nastro solo che guarda la
  visuale, alone morbido e cuore chiaro, con un ramo ogni tanto. Prima erano pezzi staccati.
- **Lingue di fuoco e scintille** (`fx_lingua`, `fx_favilla`, `Effetti._brace`): le lingue hanno il bordo scuro e saturo e il cuore più chiaro, **mai bianco**, dentro corrono in fili e la
  base svanisce; le scintille sono strisce lungo la loro strada. Il colore di una particella arriva a uno shader **com'è dipinto, non lineare**: `fx_lingua` lo converte da sé
  (senza, di giorno il fuoco era color crema); chi scrive un altro shader che legge `COLOR` dalle particelle deve fare lo stesso.
- **Niente pallini**: la doppia `spirale` (cure, aure, grado Perfetta) è due nastri continui (`fx_spirale`: la strada la calcola il vertice), il `proiettile` generico
  una goccia allungata con la `coda_luce`. Le file di puntini tondi, viste da vicino, sembravano palline.
- **Faville nette** (Blocco 38): `Equip.mat_particella(misura)` fino a trenta centimetri dà un punto netto con un alone appena accennato (`Equip.favilla`), più in su la macchia morbida di prima.
  Quel che brucia si fa con `Equip.a_lingue(p, misura, colore)` (lingue strappate in punta), quel che schizza con `Equip.a_strisce(p, larga, lunga)`: si chiamano dopo `Equip.particelle`.
- **Comete** (`comete.gd`, `comete.gdshader`): ciò che gira attorno a qualcuno lasciando una scia (le stelle del Mistico e della cima del bastone, il chi ai pugni del Monaco, le due spirali
  sulle lame Leggendarie) e le costellazioni (il diadema del Mistico). Una mesh sola per tutta la figura: la strada la calcola il vertice dal tempo, quindi niente perni, niente animazioni e niente
  particelle; prima erano fino a undici emettitori che lasciavano file di pallini. `Comete.crea(chiave, [Comete.cometa(…), Comete.costellazione(…)], c1, c2)`: la chiave dice quali mesh sono uguali.
- **Le particelle nascono spente** (`_particelle`, `_pezzi`): si preparano e poi si mette `emitting = true`. Con `emitting` acceso dalla nascita la prima
  raffica parte **subito**, con direzione e velocità di fabbrica, e di uno scoppio (`explosiveness` vicina a 1) si vedevano due o tre pezzi fermi. Era così ovunque.

## I bordi dritti (29 dicembre)
Un effetto fatto di un quadrato si tradisce dove finisce di netto. A occhio, in un fotogramma buio, si nota appena; **si vede sottraendo due fotogrammi** (prima e durante) e moltiplicando per quattro: è così che si sono trovati
questi due, e conviene rifarlo con ogni effetto nuovo.
- **I bagliori** (`Effetti.bagliore`, un'ottantina di posti) sono quadrati in piedi, e il pavimento li tagliava: una riga dritta sotto ogni scoppio, un riquadro quando ne scoppiano dieci. Adesso `fx_bagliore.gdshader` sa la
  quota del suolo sotto il centro e sfuma prima di toccarlo; il centro resta sempre pieno, sennò uno scoppio raso terra si spegnerebbe. È fra i `FUORI` di `antico.gd`, così resta liscio com'era (prima usava un materiale di Godot, che il traduttore non tocca). Chi fa un alone grande con
  `TecnicheDestriero._lume` ha lo stesso difetto: per i colpi si usa `bagliore`.
  **Dal 1 gennaio un bagliore non è più un disco**: tre giri di raggi a punta (7, 12 e 23), strappati a setole, che si svuotano dal mezzo e lasciano volare le punte. Largo e freddo (lo scoppio di chi cade carico, quasi quattro metri) era una
  stella celeste a quattro toni, piatta: la cosa più finta della lotta. I quadretti sono sempre trenta al metro, qualunque sia la misura.
- **La nebbia dentro la luce** (31 dicembre). Attorno a ogni avviso a terra, di giorno, c'era un velo quadrato grigio, e dietro ogni lingua di fuoco (`Equip.a_lingue`) un rettangolo chiaro. Godot mescola la nebbia al colore *prima* di sommarlo: uno
  shader che somma (`blend_premul_alpha`, o `blend_add` senza scrivere `ALPHA`) la aggiunge anche dov'è trasparente. **Questi shader vogliono `fog_disabled`**: erano undici senza. `tools/banco/shader.sh` adesso lo dice, e `prova_fx --nebbia=0.03`
  lo fa vedere (il banco nebbia non ne aveva: ecco perché non se n'era accorto nessuno). In più il rosso degli avvisi di giorno era slavato, e adesso si legge. I materiali di Godot (`StandardMaterial3D`) vanno bene se l'immagine finisce nel trasparente, non nel nero.
- **Gli artigli d'ombra** (`taglio_ombra`) finivano con un taglio dritto, come un pezzo di carta: verso la punta la lama si stringe sul filo (`stretta` in `fx_ombra`, `artiglio` in `fx_fendente`, che per le spade resta a zero).

## Forme scolpite (Blocco 22)
- **`tools/effetti/scolpisci.py`** calcola le forme che la luce deve avere: mani (pugno, palmo) col rosario e le fasce, ala e petalo, lancia, le quattro spade e i
  quattro pugnali dei gradi, i pezzi del drago, il maglio di roccia → `godot/modelli/forme_luce.glb`. Solo numpy, un minuto:
  `python3 tools/effetti/scolpisci.py [--solo a,b] [--foto CARTELLA]` (la foto è un disegno al volo, basta per giudicare la forma), poi `tools/banco/importa.sh`.
  Una forma nuova è una funzione di distanza (`capsula`, `catena`, `ellissoide`, `scatola`, `anello`, unite con `fondi`) o una pelle tesa fra profili
  (`telo`, `penna`, `lama`), aggiunta a `FORME`.
- **Perché**: mani e spade fatte di scatole velate una sull'altra si vedevano da dentro, come scatole. Una pelle chiusa sola, più il **fondo**
  (`fx_spettro_fondo`: scrive solo la profondità, un soffio più indietro, prima del colore), mostra la faccia davanti e basta.
- `Tecniche.scolpita(nome, materiale, misura)` dà la forma di luce; `Tecniche.forma_scolpita(nome)` la mesh nuda (per materiali veri, come il maglio). I colori
  dei vertici: R = quanta luce entra nelle pieghe, 1 − G = gemme e solchi accesi, A = dove la forma si perde nel nulla (polso, fondo dell'asta).
- Sulle forme scolpite le venature sono **fili sottili** (`scolpito` in `fx_spettro`): a chiazze cancellavano il rilievo.
- **Drago** (`Tecniche._drago(m, grosso, lungo, serpe, serpe_f)`): testa scolpita, corpo in un pezzo solo con scaglie, piastre del ventre e cresta a lingue, quattro
  zampe, ventaglio in coda. Il corpo lo piega lo shader (`fx_drago.gdshaderinc`), che ripete la strada di `Drago.punto`: **se cambia una cambia l'altra**.

## Gli scatti si vedono (Blocco 22)
- **`Copia`** (`godot/script/copia.gd`): una statua di luce del personaggio com'è in quell'istante (corpo, abiti, arma nella posa vera), che sfuma. La usano gli
  scatti (`Effetti.scia_di_se`: una ogni due metri circa), i teletrasporti e le Mille Ombre, al posto delle sagome a capsula. Al più 14 insieme.
  Il corpo tiene il colore puro della Via e **copre più di metà** dello sfondo (un velo sommato al prato, di giorno, è bianco); l'oro del grado Perfetta sta nel contorno.
- **Chi scrive la profondità senza vedersi** (i «fondi» di `Copia`, delle forme scolpite, del drago) cancella tutto ciò che è trasparente e viene disegnato dopo:
  si vedeva un buco nel lago. Perciò l'acqua ha `render_priority = -10`; chi aggiunge una superficie d'acqua o un vetro grande faccia lo stesso.
- **`Effetti.scatto`** è la regia di ogni scatto: la striscia d'aria e le copie lungo la strada, **niente segni a terra**. `Tecniche.carica` e `balzo` aggiungono la
  spada che apre la strada e la coda di fiamme.

## Gli avvisi a terra (Blocco 40)
- **`AvvisoTerra`** (`avviso_terra.gd`; shader `avviso_terra` per la pelle, `avviso_sassi` per le pietre) al posto dei cerchi rossi e verdi di boss, élite, trappole e pozze (l'autore non vuole
  cerchi e linee piatte a terra). La terra si apre: l'**orlo** è una spaccatura accesa con un giro di denti di pietra, c'è tutto entro un decimo del tempo e dice *fin dove*; dentro il fuoco corre
  nelle crepe dal centro e **arriva all'orlo nell'istante del colpo**: dice *quando*. Poi le pietre saltano in aria, ricadono, le crepe si raffreddano.
  - `apri(dove, punto, raggio, ms, tipo, trappola)`: `PERICOLO`, `RIPARO` (l'anello `vicino` dei boss: denti di giada, dentro si è al sicuro, il fuoco arriva da fuori), `POZZA` (crosta e fiamme finché
    dura). `colpo(…)` lo fa scoppiare: cerca l'avviso aperto in quel punto, e se non c'è (il pestone del Generale, la furia) spacca la terra di colpo. `smetti()` se il lancio è interrotto; se il
    colpo non arriva (chi lo caricava è morto) si spegne da sé dopo un terzo di secondo: **mai uno scoppio senza un danno vero**.
  - **Il rosso è lo stesso ovunque** (è una regola da imparare una volta sola); del posto è la pietra (`_pietra_di`: arenaria nella Distesa, grigio azzurra alle Vestigia…).
  - Due disegni ad avviso. Sul pendio la pelle è fatta degli **stessi triangoli del terreno**, tre centimetri più su, e il tondo lo fa lo shader (`_combacia`): un disco a giri suoi, dove il terreno fa una
    piega, ci finiva sotto a chiazze. In piano (le Prove) pelle e pietre sono le stesse per tutti gli avvisi larghi uguale. Gli avvisi delle trappole hanno metà dei denti e niente luce; la scossa
    della visuale cala con la distanza. Una pelle trasparente a terra vuole `render_priority` negativa (qui -4): con 1 copriva le fiamme che le stanno sopra.
  - Le pietre sono sassi spezzati a facce piane (`SegnoTerra.pietra`), dipinti a quadretti da `sasso.gdshaderinc` come quelle che girano attorno a élite e capi: la luce sta nelle crepe e in basso, mai su
    tutta la pietra (lisce e luminose sembravano gemme).
  - **La pelle** (rifatta il 1 gennaio, `avviso_terra.gdshader`): prima l'orlo era un anello acceso e il fuoco un reticolo arancione sotto un velo rosso, cioè un disco di lava al neon. Adesso l'orlo è una spaccatura **nera** a schegge dritte di mezzo
    metro, interrotta, con la brace solo in fondo e una crepa che scappa fuori da ogni spigolo; dentro le zolle diventano carbone man mano che il fuoco ci passa sotto, e il nero delle fessure è il doppio della brace. Di giorno si legge dal nero, al buio
    dalla brace, e non serve più sapere se è notte. Il colpo sono lingue strappate che corrono in fuori (un quarto di secondo); poi il carbone se ne va una zolla alla volta. L'orlo sbanda al più di 17 centimetri: dice ancora il vero.
  - Banco: `prova_fx --lista=avviso@4:2300:0` (raggio : millisecondi : tipo), con `--io=1 --lontano=9 --yaw=1.57 --su=0.36` si vede come in gioco.
- **`SegnoBersaglio`** (`segno_bersaglio.gd`): attorno a chi si è scelto quattro zampe da drago, di ferro laccato, che escono da terra e si chiudono (prima un anello arancione piatto). Strette e accese
  quando si è a portata del colpo normale, aperte e spente quando no; di brace per chi si può colpire, d'oro pallido per gli altri. Banco: `prova_fx --segno=1` (o `lontano`, o `--amico=1`).
- **I rinforzi arrivano** (`gioco.gd:_arriva`): chi compare entro un secondo e mezzo da un `wave`, vicino a chi l'ha mandato, balza fuori dalla pietra se era un obelisco (`Effetti.balza_fuori`), si tira
  su da terra se è un soldato o una bestia, esce dal fumo se è uno spirito o gente velata (`Effetti.sorge`, `Entita.esce`): finché non è in piedi resta dov'è, anche se il server lo fa già correre.
- **I mattoni comuni senza più cerchi piatti**: `Effetti.anello` alza un'onda di terra vera (`Tecniche.onda`) e `Effetti.rune` leva un giro di talismani di carta (`Talismani.leva`: segni a pennello
  inventati, si accendono e bruciano dal basso; un disegno solo). Li usano le tecniche a cavallo, quelle senza una regia propria, i risvegli dei luoghi. Banco: `prova_fx --lista=talismani@2.4,onda@4`.
- **La prima posa subito** (`Entita.desta`): una figura appena aggiunta si disegnava per un fotogramma a braccia aperte, prima che l'animazione partisse.

## La salita di livello (Blocco 41)
- `Salita` (`salita.gd`, chiamata da `Effetti.salita_livello`) al posto del cerchio di rune con la colonna di luce: **la leggenda della carpa che risale la cascata e diventa drago**. Ai piedi si apre l'acqua,
  una carpa d'oro sale a spirale attorno a chi è salito (1,1 s), sopra la testa si forma una porta d'oro, la carpa ci passa sotto e di là esce un drago di luce (`Tecniche._drago`) che fa un giro largo e se ne
  va in cielo; ricadono le scaglie. Tre secondi, e finché dura si può combattere: niente copre il personaggio né l'arma. In sella tutto parte un metro più su.
- **Si guarda di spalle, e la porta si vede di tre quarti**: il verso lo prende dalla visuale nell'istante in cui parte (`_apri`), sennò una volta su quattro la porta era una riga. Il drago va **lento e largo**
  (raggio 1,55, un giro e mezzo in 1,75 s): dritto verso l'alto usciva dall'inquadratura prima che si capisse che cos'era.
- **L'ultima volta** (livello 65, 31 dicembre): `Salita.parti(fx, chi, true)` è grande quasi il doppio e più lenta; dal vano esce un drago enorme che scende a spirale attorno a chi è salito, e quando è arrivato sopra la testa
  lascia il posto a `DragoFedele` (`drago_fedele.gd`): piccolo, d'oro, gira in tondo più in alto dei segni della Via e non se ne va più. Con la Suprema sparisce, cala grande sul bersaglio (`scende`) e poi torna. La visuale si
  allontana da sola per sette secondi (`gioco.stacco`: cerca dove c'è spazio, chi trascina se la riprende), e la medaglia col numero aspetta che il drago si sia posato.
- `fase` a zero in `fx_drago` vuol dire «non ancora nato»: un drago che resta deve stare fra 0,06 ed `esce`. Il drago piccolo per un'ora non si è visto per questo.
- Le forme: `python3 tools/effetti/carpa.py godot/modelli/carpa.glb [--foto CARTELLA]` scrive `carpa` (17 mila triangoli) e `porta` (9 mila: due colonne sui plinti, tre travi, le mensole, il tetto coi pesci in cima e
  la perla). La carpa nasce diritta lungo -Y e la piega lo shader lungo la stessa strada del drago (`fx_drago.gdshaderinc`, `punto(u)`): se cambia la strada in `Salita.punto` cambia anche lì. Nuota da sola:
  l'onda corre dalla testa alla coda, le pinne le vanno dietro. L'acqua (`fx_rivolo`) è mezzo tubo calcolato dallo shader sulla stessa strada, a righe che scorrono. Per dare la materia di luce a una forma
  qualsiasi c'è `Tecniche.di_luce(mesh, materiale, misura)`.
- Banco: `prova_fx --lista=livello --t=0.12,0.3,0.55,0.85,1.05,1.3,1.8,2.4 --io=1 --dist=6 --l=20 --lontano=9 --mira=2.6 --su=0.22`. Nel gioco vero la fa partire **`/exp quantità`**; `/level` no (cambia il livello senza passare
  di lì). Dal 30: `/level 30`, poi `/exp 280000`.

## Il colpo che uccide porta via il corpo (27 dicembre)
`sbalzo.gd`, solo da vedere: il server i caduti li ha già tolti dal conto. Quanto lontano lo dicono la tecnica (`RUOLO`: colpo base 1,7 m, finale 3,6, Suprema 4,8), la classe (`COME`: la Lama spinge avanti, la Montagna solleva, la falce porta di
lato, i pugnali quasi niente) e quanto pesa chi cade (`leggero`: un lupo vola, un orso si accascia, un boss resta lì).
- `gioco.gd` segna la forza su chi prende il colpo (`Entita.spinta`), `Entita._giu` lancia. Si rovescia all'indietro e gira di mezzo giro mentre vola: il gesto della morte cade in avanti, così finisce disteso con la testa lontana da chi l'ha colpito.
- Il gesto della morte degli eroi tiene in piedi chi muore per quasi mezzo secondo: `Personaggio.crolla` salta quella parte (0,42 s in 0,09) e poi va più svelto. Le bestie cominciano subito a cadere e non ne hanno bisogno.
- **Chi moriva restava in piedi fino a un secondo**: `colpo_in_volo` teneva il più lontano fra i colpi in arrivo, e un attacco normale partito insieme alla tecnica faceva aspettare tutti. Ora conta l'ultimo, che è quello che uccide.
- I guerrieri vuoti vanno in cocci, e i cocci volano con la stessa forza (`Cocci.rompi`, `forza`). Nelle Prove e contro case e alberi si fermano al muro (`_fin_dove`).

## La lotta coi boss (27 dicembre)
`giganti.gd`; le regole in `note/combattimento.md`, «Contro un boss si scorre».
- **Per un soffio** (`Schegge`): otto pezzi della terra che è scoppiata si fermano a mezz'aria attorno a chi è uscito, con le vene del colore della sua Via, e vanno addosso al boss col colpo dopo. Stanno **a corona, di faccia a chi guarda, le punte in fuori**:
  in giro attorno alla figura, piccole, non si vedevano. Se in 5 s non parte un colpo tornano sassi e cadono.
- **Il ginocchio**: `Personaggio.cede`. Chi ha un'arma lunga ha il suo gesto (`falce_cede`, `maglio_cede`, `asta_cede`: `note/gesti.md`); creature importate e bestie fanno il principio del loro cadere (`CEDE`: dove l'anca è più bassa, misurata sul modello) e
  tornano su; chi non ha niente si piega. Il cerchio dorato piatto di prima non c'è più: attorno si alzano lastre e polvere, le pietre che gli girano attorno vanno a terra con lui.
- **Salire addosso** (`scala`): un arco alto quanto il boss in ginocchio, e il colpo arriva in cima: `Entita.petto_su` sposta lì in alto effetti e numeri. La visuale segue il salto a metà.
- **I salti dei boss** (`salta`): il balzo lascia un cratere di lastre, la carica solleva la terra lungo la strada, il miraggio si disfa in sabbia (o petali) del suo colore. Contro un boss alto la visuale arretra fino a 2,2 m.

## Il bottino a terra (Blocco 41)
**Dal 27 dicembre le cose comuni volano da sé** a chi le ha guadagnate e gli passa entro 7,5 m (`gioco.gd`, `_segue_bottino`; sul server `onPickup` con `daSe`): materiali, pozioni e gemme fino al Raro, pezzi d'equipaggiamento Comuni. Una alla volta, dopo che
si è visto cadere che cos'è. Quello con la lanterna aspetta: è un momento, non una pulizia. Si sceglie nelle Impostazioni (niente, cose comuni, tutto). Ciò che uno posa apposta resta dov'è, il bottino degli altri anche.
Prova: `node tools/prove/bottino.mjs`. **Non usare `/rate` nelle prove**: riscrive `server/config.json`, quello vero.

- Una vecchia richiesta: «quando droppano gli oggetti che si capisca cosa sono». Al posto del modellino che girava dentro una colonna di luce c'è **la cosa vera posata a terra**, ferma, girata verso chi guarda e
  inclinata col pendio, e legata a lei con un filo **una lanterna di carta** (vecchia, affumicata, strappata qua e là) che ne dice la rarità. La forma cambia insieme al colore, così si legge da lontano e anche da chi i colori li distingue male:

  | rarità | lanterna | alta | luce vera |
  |---|---|---|---|
  | Comune | nessuna, solo un luccichio che attraversa l'oggetto ogni 3,6 s | | no |
  | Pregiato | bariletto verde | 0,86 m | no |
  | Raro | la lanterna tonda delle feste, blu | 1,12 m | sì, piccola |
  | Epico | zucca doppia viola coi campanelli | 1,42 m | sì |
  | Leggendario | loto arancione coi nastri | 1,78 m | sì |

- `OggettoTerra` (`oggetto_terra.gd`): `crea(info)`, `salta(da, fra)`, `preso(chi, padre)`, `riservato(secondi)`. Le forme stanno in `modelli/bottino.glb` (`python3 tools/effetti/bottino.py`, o `--solo nome,nome --dentro` per rifarne
  qualcuna; 285 mila triangoli in tutto, 2-9 mila l'una; 13 mila la filza dei tael, che a terra non cade mai e serve solo alle icone); tutti gli oggetti del gioco ne hanno una, anche i quattro trofei degli Esattori (mezza maschera, la tavoletta
  col nome, l'impronta rossa, il sonaglio). **Un oggetto nuovo** è una riga in `COSE` (`id → [forma, misura, colori "rrggbb[*luce][|metallo][~trama]"]`; le trame sono in cima a `bottino.gdshader`); vesti, elmi e calzari si vestono da soli dal
  `tier` e dal numero in fondo all'id (`SERIE`). Le armi sono quelle che si hanno in mano (`Forme.*`), piantate per terra. Se una voce manca esce il sacchetto.
- `dati/bottino.json` (lo scrive lo stesso script) dice per ogni forma quanto è alta e **a che altezza si annoda il filo**: la pelle sopra l'asse, non la cima della scatola.
- **Come cade** (`Gioco._butta`): salta fuori dal mostro appena morto entro 3,6 m, o da chi l'ha gettato entro 1,7 m; un arco di 0,52 s, un rimbalzo col suono della sua materia, e poi la lanterna si apre. Chi arriva
  dopo lo trova già posato. Se è di un altro la lanterna resta piegata e quasi spenta finché non è di tutti (20 s).
- **Come si raccoglie** (`Gioco._porta_via`): la cosa vola al petto di chi la prende e la lanterna, slegata, se ne va in cielo: 15 m, dall'Epico in su 27. Al massimo quattordici per aria. Se scade si spegne e basta.
  Si può cliccare anche sulla lanterna.
- **Quanto costa**: fermo niente (`_process` si spegne da sé; dondolio e luccichio li fanno gli shader): un disegno la cosa, uno la lanterna.
- **Che cosa si è imparato**: un filo di mezzo centimetro da nove metri si rompe in trattini: lo shader non lo lascia mai sotto 1,7 punti. Coi colori dei nomi, accesi, le lanterne diventavano tutte color pastello: hanno
  i loro (`LUCI`), più pieni. Petali, gusci e lame fatti di voxel escono seghettati: superfici esatte. Le gemme sono poliedri veri.
- **Le icone della borsa sono il ritratto di queste stesse cose**: `tools/banco/scena.sh foto_icone icone` le fotografa tutte una per una su fondo trasparente (`foto_icone.gd`), `python3 tools/godot/icone_oggetti.py
  $BANCO/foto/icone.png` ne fa il foglio `texture/icone_oggetti.png` (128 punti l'una, contorno scuro e ombra) con `dati/icone_oggetti.json` (id → cella), poi `importa.sh`. **Si rifà** dopo un oggetto nuovo, una forma o
  un'arma cambiata: chi nel foglio non c'è ha ancora la sagoma disegnata da codice. In coda allo stesso foglio ci sono le caselle, una per rarità (`tools/antico/caselle.py`, le mette `icone_oggetti.py`); «+N» lo scrive `IconeOggetti`. Falci e bastoni
  escono dalla cella: il manico si perde nel buio, sennò nella cornice sembrava mozzato. Nel ritratto archi, spade e bastoni sono un
  poco più grossi del vero (`_ingrossa`): a cinquanta punti un arco vero è un filo.
- Nel mondo vero, di giorno e di notte: `prova_mappa --mappa=regni --villaggi=fenice "--cose=spada_giada:0:-137:3:7,cespo_brace:2:-137,…"` (oggetti con la loro lanterna, nodi dei mestieri, `calderone_acceso`).
- Banco: `prova_fx --lista=bottino@id.rarità.potenziamento+id… [--colonne=8 --passo=0.8 --file=1.5] [--salta=1] [--presi=2.5] --mostro=lupo_alfa`; le foto prendono il nome dal primo oggetto. Nel gioco vero: `butta id…`,
  `raccogli`, `finche_oggetti N raggio`.

## Sangue e ossa (26 dicembre)
Le due classi nuove hanno il loro file, `tecniche_morte.gd`: niente stelle, soli e fiamme d'oro, ma lame di sangue, corvi, catene, costole che escono dalla terra, teschi che urlano, fuoco verde. Tavolozze `sangue`, `salasso`, `ossa`, `anime`.
- `costola_esce`, `osso_vola`, `corvi_scoppiano`, `taglio`, `briciole`, `si_disfa`: i mattoni con cui sono fatte tutte. `Gigante`: la figura enorme delle due Supreme; sta **oltre** i nemici e guarda chi l'ha chiamato, sennò copre la visuale.
- Un nodo scolpito messo in un `MultiMesh` va spogliato dei colori dei suoi vertici (`segno_passi.gd`, `_senza_colori`): lì il colore porta le misure del pezzo.
- Una figura appena nata si credeva in lotta per i primi sei secondi dall'avvio (`_fine_gesto` partiva da zero): nei banchi stava in guardia. Corretto.

## Le otto Vie (26 dicembre)
Ogni Via ha il suo oggetto, che si vede **sempre**, non solo quando colpisce: scariche addosso a chi ha la Statica, pietre che girano attorno alla Montagna, frecce che restano piantate, una falce rossa sospesa sopra chi è maturo, fili con piccoli teschi,
scheletri. Da lontano si capisce che Via è e che cosa sta per fare.
- File: `vie_lama.gd` (`Pietre`, `Scariche`), `vie_arco.gd`, `vie_sangue.gd`, `vie_ossa.gd` (`Barca`), `segni_via.gd` (`Statica`, `Filo`, `Maturo`: segni attaccati a un nemico). Il sangue è `sangue.gdshader`: liquido e lucido, non luce.
- **Le luci a strisce** (`fx_fulmine`) devono spegnersi prima del bordo del loro rettangolo: con un alone che non arriva a zero, all'aperto si vedono i pannelli.
- **Una maglia lunga** (filo, corda) si posa vicino a ciò che lega e si misura da lì: con l'origine a zero, lontano dal centro del mondo Godot la crede fuori dallo sguardo e la toglie.
- Un `timer` con una funzione che ricorda un nodo: se il nodo muore prima, Godot protesta. Si ricorda un `weakref`.
- Quello che copre chi gioca è sbagliato anche se è bello: la Marea Rossa si alza solo **dall'altra parte** e sui fianchi.
- Foto al banco: `prova_fx` con `--segni=statica:1|frecce:4|filo:1|maturo:1`, `--pietre=5`, `--servi=5`.

## A pennello (1 gennaio): le tecniche nello stile antico
«Non mi piace lo stile» detto del villaggio valeva anche qui: nella luce vera del gioco ogni colpo era una sfumatura liscia di luce sommata, di giorno bianca e lucida come plastica. Adesso un effetto è **un colpo di pennello carico d'inchiostro
passato sulla brace**: copre ciò che ha dietro, è scuro, il colore sta nelle setole e il chiaro solo sul filo.
- **`fx_pennello.gdshaderinc`** ha i mattoni: `pn_setole(x)` (ogni setola porta la sua parte d'inchiostro) e `pn_brace(colore, t)` (0 inchiostro · 0,35 tizzone · 0,7 il suo colore · 1 il filo rovente, a otto gradini). `pn_brace` tiene basso
  qualunque colore gli si dia: niente neon nemmeno se la tavolozza è accesa. Rosso e oro arroventano in **arancio**: in panna, il sangue diventava rosa.
- **La fiamma** è `pn_fiamma(p, seme, t, fase, calore)`: tre lingue diverse, il piede strappato, le setole che salgono. Con una punta sola e il piede tondo era una goccia, rossa e lucida un peperoncino. La usano `fx_lingua` (particelle) e
  `destriero_fx`; la stessa, per le icone, è `Tela.lingua` in `pittura.py`. Si prova fuori dal gioco in un secondo copiandola in numpy.
- **Il colpo di pennello** è `pn_tratto(s, secca, pressa, viva, calore)`: `s` è la carica di quella setola, **la stessa dall'inizio alla fine del colpo**. È quello che fa le righe: una nera e asciutta accanto a una che arde. Quando il tono cambiava da un
  lato all'altro della striscia, invece che da una setola all'altra, scie e fendenti erano lastre di vetro colorato. Finendo il colpo si asciuga (`pressa` scende con la fase), non sbiadisce tutto insieme. In coda al colpo restano due o tre setole.
- **Setole mai più fitte di due quadretti** (`pn_fitte(quante, fwidth(x))`, a raddoppi): più fini si impastano, e da lontano il colpo torna un nastro liscio di plastica; ma mai meno di due e mezza nella striscia. `fwidth` si
  scrive dentro `fragment()`, non in una funzione: lì `Antico` lo misura sul disegno di prima e lo allarga quanto un quadretto.
- **Una lastra a mezza tinta è vetro**: la cupola e le colonne larghe un metro sembravano bottiglie. Fili stretti, che sbandano, quasi coprenti; il vuoto fra uno e l'altro lascia vedere chi sta dentro. La cupola sono due fasci che si incrociano (30 e 23 fili).
- **Il filo rovente si misura in quadretti** (`clamp(fwidth(d) * 2.5, 0.006, 0.040)`): in proporzione al colpo, da vicino era un tubo al neon e da lontano spariva. E lungo la setola il colore **si rompe** (`calore` cala dove `secca` è bassa): tirato uguale da
  capo a fondo, un arco era un cerchio di plastica coi solchi.
- **Un colpo dritto sbanda**: le scie (`fx_scia`) partono sottili, ondeggiano in coda e si rompono. Dritte e larghe uguali, tre insieme dietro all'arciere erano aste d'ottone appese per aria.
- **Per terra si misura in metri**, non in parti della figura: cresta dell'onda, polvere e crepe hanno la stessa grana su un cerchio di due metri e su uno di dieci.
- **`fx_pennello` si include prima delle uniform**: i suoi parametri si chiamano `fase` e `seme`, e dopo una uniform con lo stesso nome lo shader non si compila più. L'effetto sparisce e basta: lo dice solo `shader.sh` (successo a `fx_copia`).
- **I cavalli d'ombra** (`destriero_sagoma`) sono inchiostro che si apre a strisce asciutte, il viola solo sul filo del contorno: tutti viola erano di carta.
- **Regole per ogni effetto nuovo**: `blend_premul_alpha` e `fog_disabled`; **si consuma dagli orli**, non sbiadisce; il rovente sta su un filo, mai su una toppa; **niente segni disegnati per terra** (mirini, sigilli, stelle: tolti `fx_forma`, `fx_anello`,
  `fx_bronzo`, `fx_rune`, e con loro `Equip.cerchio_rune`): chi prende di mira usa quattro `morsa` di ferro che si chiudono, chi cura alza petali o braci.
- **I colori dei vertici e delle particelle** arrivano come sono dipinti: negli shader `pow(COLOR.rgb, vec3(2.2))`. Un `Color` dato a un parametro d'istanza è già lineare. `INSTANCE_CUSTOM.x` è l'angolo della particella, `.y` l'età.
- **Le tavolozze** (`PALETTE`, `PALETTE_RISVEGLIO`, `Mano.TINTE`, `Anime.TINTE`, `AliLampo.FORME`): freddi, verdi, viola e rosa stanno sotto 0,66 di chiaro. I caldi possono salire.
- **Materie vere** al posto della luce: `osso` (segnato in **metri veri**: il gigante della Suprema, a misura di mano, era di plastica), `barca` (fasciame incatramato), `freccia` (canna affumicata, legature, ferro battuto, penne strappate: una maglia sola per
  frecce e coltelli, `ViaArco.freccia`), `sangue` (denso, a fili, `tinta`), `luna_rossa` (mari, crateri, lingue di nebbia), `fumo` (dipinto, `tools/effetti/fumo.py`), `fx_passi`, `corteo`, `legame`.
- **Le copie che restano indietro** (`fx_copia`) hanno macchie grandi quanto lo schermo le vuole, a potenze di due: più fini di quattro punti diventavano retinatura bianca e azzurra.
- **Le armi potenziate** (`arma.gdshader`): dove arde il ferro è nero, e la brace sta a chiazze. Accesa dappertutto sopra l'acciaio chiaro, un pugnale rosso era rosa.
- **Foto**: `prova_fx --mondo=13` (o 22) mette il terreno, il cielo e la passata finale del gioco vero, `--gioca=1` la visuale di chi gioca. Gli effetti si giudicano solo lì, di giorno e di notte.

## Una funzione che aspetta non tiene un personaggio (1 gennaio)
«Lambda capture at index 0 was freed» nel registro: una `func` data a un tween o a un timer si era portata dietro un'`Entita`, e quando parte quella non c'è più (è morta, si è usciti dalla Prova). `is_instance_valid` **dentro** la
funzione non basta: Godot si lamenta prima di entrarci, e in un `tween_method` a ogni fotogramma (le dieci frecce delle ali del lampo: trecento righe in un'uscita dalla Forgia).
- Chi vola verso qualcuno: `var suo: WeakRef = weakref(d)` fuori, `var lui := suo.get_ref() as Entita` dentro, poi `Tecniche._vivo(lui)`. Con un timer basta il numero: `var lui := d.id` e `_ent(lui)`.
- `fx._dopo` ci pensa da sé quando si entra o si esce da una Prova: gli effetti che aspettavano nel posto di prima non partono più (`si_cambia_posto`).
- Peggio del richiamo orfano è la **chiamata col tipo**: `_segui(chi: Entita)` con `chi` già sparito è uno SCRIPT ERROR prima ancora di entrarci, a ogni fotogramma (1180 righe col Monte che Cammina in mano). Chi tiene un'`Entita` in un campo la passa
  a funzioni **senza tipo** (`_vivo(e)`, `_segui(chi, …)`) o la controlla prima. `fx._dopo(sec, f.bind(chi))` lo controlla da sé: se uno degli argomenti è sparito, non parte.
- **Per trovarne un altro**: l'errore non dice di chi è. Si fa una copia del progetto (collegamenti a tutto, tranne `godot/script` che si copia), `python3 tools/banco/spia.py COPIA/godot/script` fa dire a ogni funzione anonima il suo file e la sua riga, si gioca alla cieca, e si guarda la riga stampata subito dopo l'errore.
