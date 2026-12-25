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
  loro tema. Nuovi shader: `fx_forma` (mirino, loto, costellazione, sigillo di giada, palmo, vento, stella: `forma(pos, F_*, ...)`),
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
  del bersaglio e barretta sulle targhette (`gioco.lanci_nemici`), cerchio a terra per i lanci ad area, scritta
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

- **Il fumo rasente a terra** (`Equip.fumo_basso(p, alto)`, `fumo_basso.gdshader`): un cartello di fumo che entra nel suolo si vede tagliato in una riga dritta. Questo materiale
  si dirada negli ultimi 22 cm: `alto` è quanto il nodo delle particelle sta sopra al terreno (lo shader legge la sua posizione, `NODE_POSITION_WORLD`). Usato ai piedi dell'Ombra,
  nella sua aura e nella polvere dei cocci; da usare per ogni fumo che striscia. Su un pendio ripido il lato a monte si dirada più in alto: non si nota.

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
  calcolate una volta, girate e stirate a ogni uso); `RocceRotte.materiale(vene, intera)` il materiale (`shader/lastra.gdshader`: strati,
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
