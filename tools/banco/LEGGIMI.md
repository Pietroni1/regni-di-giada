# Banco di prova: foto e filmati del gioco senza scheda video

Attrezzi per vedere il lavoro in un container (o su Linux). Le uscite vanno in `BANCO` (predefinita `/tmp/regni-banco`):
foto in `foto/`, registri in `registri/`. Più agenti o più prove insieme: gli script fanno la fila da soli, a gettoni
da 1 GB di memoria (11 in tutto: client intero 7, soglia e mappe lontane 3, altre scene 2; vedi `posto` in `comune.sh`), basta dare a
ognuno la sua cartella `BANCO` e la sua porta. Chi vuole più di tre gettoni aspetta a uno sportello suo: finché non sono liberi tutti insieme passano
le scene piccole, dopo cinque minuti (`PAZIENZA`) tocca a lui. Un client che disegna tiene quello sportello finché gira: il secondo aspetta lì, e intanto le scene
piccole vanno avanti coi gettoni che avanzano. Chi scrive uno script suo che apre Godot includa `comune.sh` e chiami `posto <GB>`.

| comando | che cosa fa |
|---|---|
| `tools/banco/prepara.sh [blender]` | container nuovo: Godot 4.4.1, Vulkan software, dipendenze, dati e modelli importati |
| `tools/banco/sintassi.sh [mostri.gd …]` | in 4 secondi dice se gli script cambiati si leggono: **subito dopo ogni modifica**, un errore in un file comune ferma le prove di tutti |
| `tools/banco/shader.sh [terreno …]` | lo stesso per gli shader (5-10 secondi): li compila su una figura vera, cosa che `--headless` non fa. Dice anche quali sommano la luce senza `fog_disabled` (di giorno si vedrebbe un riquadro grigio) |
| `tools/banco/shader_veloce.sh [corteo …]` | gli shader senza scheda video né finestre (5 secondi, anche su Windows): gli errori di scrittura li trova, come vengono no |
| `tools/banco/scena_win.sh vetrina nome --classe=lama …` | **Windows**: la stessa foto di `scena.sh` disegnata dal solo processore su un desktop nascosto, anche mentre qualcuno gioca |
| `tools/banco/scena.sh vetrina nome --nuovo=1 --classe=lama …` | una foto da una scena senza server: `vetrina`, `bestiario`, `scuderia`, `prova_fx`, `anteprima_prova`, `soglia` |
| `tools/banco/villaggio.sh tigre nome 13,22 "porta;strada;mastio"` | un villaggio col suo terreno, da dove si vuole e alle ore che si vuole, senza server; nel registro disegni e triangoli. `GENTE=1` ci mette gli abitanti e il mercato aperto (`GENTE=kin+vedova+bottone` sceglie i forestieri), `CHI=lama:0:8:0,ombra:1:8:180:7` delle figure ferme (classe, x, z, gradi, carnagione) |
| `tools/banco/mondo.sh nome 13,22 "campo:gioca:-100:44:126:.16"` | il mondo aperto senza server: luoghi, cieli, tempo (`MAPPA=lago`, `TEMPO=bufera`), tutte le viste in un foglio. Coi tipi al posto delle viste, `mondo.sh nome 13 tombe,statua,carro 2`, si va davanti alle cose sparse (`dove.mjs` da solo dice quali tipi ci sono) |
| `RIS=1280x720 FPS=30 T=900 tools/banco/scena.sh prova_fx nome --classe=lama --lista=squarcio,carica@fulmine --t=0.2,0.45 [--subito=1] [--notte=1] [--io=1]` | le tecniche una per una su un pezzo di terreno vero, col gesto vero; `--subito=1` conta i tempi dall'inizio del gesto e fa correre chi scatta, `--sella=20` mette in sella, `--nebbia=0.03` accende la nebbia (i riquadri attorno agli effetti si vedono solo così), **`--mondo=13`** mette terreno, cielo, ore e passata finale del gioco vero e `--gioca=1` la visuale di chi gioca (con questi due si giudica; senza, si controlla la forma); **`--aure=loto:gelo,guerra --ore=13,19,22 --viste=dietro,corsa,lotta`** (con `--mondo=13 --bersagli=0`) le auree al posto delle tecniche, col colore che si vuole; `--lontano=6` stringe, `--istante=5` aspetta |
| `RIS=1800x1700 tools/banco/scena.sh bestiario nome --lista=lupo --striscia=attacco,attacco_2 --viste=lato,davanti` | i gesti di una bestia fermi a dodici istanti, col punto che colpisce (`note/gesti.md`, «Bestie»); `--corsa=4`: mentre insegue |
| `tools/banco/sale.sh 4100 giardino [cartella]` | le sale di una Prova (`cripta`, `forgia`, `giardino`) nel gioco vero, una foto per sala coi suoi mostri, e una alle spalle di chi gioca; accende e spegne il server da sé. `VISTE="fonte serra"` solo quelle, `PIANTA=2` la variante |
| `tools/banco/bestie.sh [ogni \| lupo,serpe_dune]` | tutti i gesti di bestie e figure mosse da codice senza immagini, in mezzo minuto: scatti, tempi, lanci, corsa che riprende (`ogni`: tutti i mostri che non sono persone) |
| `tools/banco/scena.sh prova_hud nome --sfondo=foto.png "--serie=lupi:scontro;borsa:pace:inventario"` | l'interfaccia vera sopra una foto del gioco, con una partita finta: stati e finestre in testa a `prova_hud.gd`; `--scala=1.3`, `--topo=x,y`, `--tempi=1` |
| `tools/banco/scena.sh prova_piante nome --specie=ciliegio --ora=tutte --dist=2.5,7,22` | un albero da vicino, a mezza strada e da lontano, di giorno e di notte; `--foro=1` ci mette dietro chi gioca |
| `RIS=520x640 tools/banco/scena.sh prova_statue nome --cosa=tigre,drago --giri=25,180 --ora=tutte` | le statue del mondo una per una, montate dalle funzioni del gioco; `--dist=0.4 --alza=1` per guardare da vicino; `--ora=cripta`, `custode` o `forgia`: con l'aria e la passata finale di quella Prova |
| `RIS=960x540 T=1500 tools/banco/scena.sh prova_mappa nome --mappa=lago --ore=22,13 --viste=riva:60:2.6:60:-10:8:-10` | una mappa lontana intera (terreno, rocce, piante, cielo, meteo, passata finale) senza server: ogni vista è `nome:x:su:z:tx:tsu:tz` in metri dal centro, `su` sopra il suolo; `--giro=x:z` dà il giro d'orizzonte; `--tempo=pioggia`; `--qualita=0`; `--mappa=regni` = i tre regni in coordinate di mondo, coi loro luoghi (`--villaggi=1`: anche i villaggi, più lenti e pesanti); `--bestie=madre_canne:0:30:180` ci mette una creatura ferma, `--desta=0…1` quanto manca alla Madre delle Canne; `nome@Pattern+Altro` toglie dei nodi da quella vista |
| `RIS=1600x900 T=900 tools/banco/scena.sh prova_mappa nome --mappa=regni --ore=13,22 --fov=28 --attesa=10 "--rassegna=serpi:serpe_dune+cobra_eclissi,re:re_miraggio"` | le creature in fila nella luce vera del gioco, con lo stile antico e la passata finale: un gruppo per foto (`nome:specie+specie`). `--posto=x:z` dove, `--verso=25` girate di quanto; `prepara_lancio` e gesti si guardano invece con `bestiario`. `--campioni=statue:guerriero` mette in fila la stessa forma nelle undici trame di `creatura_antica` |
| `RIS=200x200 FPS=60 tools/banco/scena.sh prova_gesti nome --gesti=spada_1,squarcio --classe=lama [--sesso=f] [--corsa=1] [--sella=1]` | un foglio per gesto sul personaggio vero: dodici istanti di spalle e di lato, riga rossa sull'istante del colpo; gli altri argomenti (viste, istanti, film) in testa a `prova_gesti.gd` |
| `tools/banco/classi.sh` | dopo una classe nuova (`class_name`) o cambiata di base: aggiorna l'elenco di Godot senza aspettare un'importazione |
| `tools/banco/server.sh 4100` · `… 4100 spegni` | server di prova con un database fresco (account `admin` / `prova1`, un personaggio per classe); con `DB_ARG=--veri` i personaggi sono come dopo settimane di gioco: Via, tecniche, quattro pezzi potenziati, destriero, borsa mezza piena |
| `GM_EXTRA=fila1,fila2,fila3,fila4,fila5 tools/banco/server.sh 4100` e poi `node tools/banco/sfilata.mjs 4100 -200 -176` | cinque giocatori veri in fila, ognuno con un aspetto del Guardaroba e l'aura accesa: per fotografare come si vedono gli altri |
| `tools/banco/gioco.sh 4100 Kaede villaggio "/ora 22;foto notte"` | il client intero su quel server, guidato dal copione |
| `CIECO=1 PASSO=1 tools/banco/gioco.sh 4100 Kaede cartella "…"` | lo stesso copione **senza disegnare**: mezzo minuto invece di dieci. Si prova così una scena prima di fotografarla (posizioni, messaggi, errori), coi `print` che servono messi in una copia (`albero.sh`) |
| `tools/banco/ingresso.sh 4100 cartella "aspetta porta;scrivi 0 admin;…"` | il gioco vero dalla prima schermata: accesso, scelta, creazione, caricamento, mondo e ritorno (`CIECO=1`: senza disegnare, un minuto o due) |
| `CIECO=1 tools/banco/cadute.sh 4120 nome "…;segna spegni;…"` | lo stesso giro con un server che si accende e si spegne davvero a metà strada, o con un altro che entra con lo stesso account |
| `node tools/banco/passamano.mjs 5601 5600 120 30 6 350` | una linea vera davanti al server sulla 5600: 120 ms andata e ritorno, fino a 30 di tremolio, e ogni 6 s circa un singhiozzo di 350. Il client si collega alla 5601 (`SERVER=localhost:5601 tools/banco/ingresso.sh 5600 …`) |
| `tools/banco/albero.sh NOME` · `… differenze` · `… prendi` · `… via` | una copia di lavoro del progetto in `$ALBERI/NOME`, pronta in pochi secondi (memoria di Godot compresa): **un agente, una copia**, così chi sbaglia non ferma gli altri. `prendi` porta qui le sue modifiche dopo averle guardate con `differenze` |
| `tools/banco/importa.sh` | importa i file nuovi (`.glb`, immagini, font, classi nuove) senza disturbare le foto in corso |
| `tools/banco/corpi.sh` | ricostruisce i due corpi dei personaggi in Blender, dati e importazione (~50 s) |
| `python3 tools/banco/tavola.py out.png 2 0.5 prima.png:prima dopo.png:dopo` | tavola di confronto con le etichette |
| `PASSO=1 FILM=1 FPS=24 tools/banco/gioco.sh 4100 Kaede cartella "…;ripresa nome 400;…"` | un filmato del gioco vero **col suo suono**, già montato in `cartella/nome.mp4` (server avviato con `PASSO=1`) |
| `tools/banco/filma.sh 4100 Kaede cartella "…;ripresa nome 90;…"` | lo stesso in un comando solo: accende il server, filma, lo spegne; due riprese sulla stessa porta fanno la fila. Per le armi leggendarie il copione lo scrive `copioni_anime.py` (con `mano`: cinque secondi di lotta senza; con `segreti`: i Segreti della Via) |
| `python3 tools/banco/riprese.py strisce uscita.jpg film.mp4 …` · `monta uscita.mp4 elenco.txt` · `quadro uscita.jpg elenco.txt` | guardare un filmato a fotogrammi (uno ogni 0,42 s, col tempo sopra), attaccare i pezzi col nome e una riga (con `|1.4|0.5|0.45` in fondo alla riga stringe sull'azione: dalla visuale di chi gioca è piccola), fare la tavola delle foto strette sull'azione |
| `python3 tools/banco/filmato.py out.mp4 nome cartella` | monta in un video i fotogrammi di `ripresa nome N` |
| `tools/banco/gira.sh soglia nome --schermata=porta "--copione=…"` | un filmato con l'audio da una scena di prova (`gira.sh unisci nome parte1 parte2` attacca i pezzi) |

`RIS=1500x420` cambia la misura, `T=200` i secondi al massimo, `ARGS="--cielo_subito=1"` aggiunge argomenti al client,
`FPS=24` i fotogrammi al secondo di gioco, `CASA=cartella` tiene a parte le impostazioni salvate (server, account, qualità:
senza, una prova cambia quelle di chi gioca su questo computer). Su un server un account ha un client alla volta.
Il disegno è software: 1-2 fotogrammi al secondo in gioco. **Foto e filmati in combattimento si fanno con l'orologio a passo**: `PASSO=1` al server e al client
(`PASSO=1 tools/banco/server.sh 4100`, `PASSO=1 tools/banco/gioco.sh 4100 …`). Il server manda avanti il mondo di un fotogramma alla volta, quando glielo chiede il
client che disegna, e i colpi si vedono nell'istante giusto anche col computer pieno. Guida un client solo: gli altri collegati allo stesso server seguono i suoi
tempi. L'altro modo, per due client che riprendono insieme, è rallentare l'orologio del server
(`SRV_ENV="SIM_VELOCITA=0.055" SRV_NODE="--import ./tools/sim/orologio.mjs" tools/banco/server.sh 4100`): va tarato a mano, e se il server corre più del client
i colpi si vedono in anticipo.

**Combattere dal copione**: `combatti 8` gioca da sé per otto secondi come farebbe chi conosce la sua Via (colpi base, finale quando è preparato, lampi, la tecnica che l'arma leggendaria cambia, il nemico più vicino) e
`combatti_via 8` lo fa senza fermare il copione, così intanto si fotografa o si riprende (con `fermo` in fondo aspetta chi arriva invece di corrergli incontro). `/pieno`, `/lampo`, `/slancio 5`, `/anima ID`, `/ricarica` e
`/sgombra` preparano la scena.
Nelle incursioni `combatti` esce da sé dai segni a terra e sta fermo quando Tegata si volta. `sta x z` manda chi gioca in un punto contando dal centro della sala; `tieni_parola 0|1` tiene premuta la prima o la seconda
risposta alla domanda; `relitto elmo|tavola|campana distanza altezza` mette la visuale davanti a una delle cose rimaste nel prato; `registro tegata` apre quella pagina del Registro.

**Filmare in fretta** (senza scheda video): un fotogramma a 1280×720 costa circa un secondo nelle Prove e tre o quattro nel mondo aperto, quindi si gira nelle Prove: Rotonda della Cripta (`prova_tp 0 32`), Sala
delle Incudini nella Forgia (`0 32`), Radura dei Funghi (`-43.5 35`) e Terrazza dei Glicini (`0 99`) nel Giardino. Più riprese in un giro solo: `buio` smette di disegnare mentre si prepara la scena dopo
(`/uccidi`, `/anima`, `/spawn`), `vedi` ricomincia, `ripresa nome N` prende il pezzo. Prima un giro piccolo (`RIS=480x270 FPS=12`) per le inquadrature: chi sta davanti copre tutto, e chi attacca da lontano vuole
bersagli fermi (`/spawn fantoccio 1 0.1`) e la visuale un poco di lato (`dietro 0.3`).
Anche le foto: `ARGS="--cieco=1"`, e attorno a ogni foto `vedi;attendi 0.09;foto nome;buio`: si disegnano tre fotogrammi invece di trecento.
**Il buio adesso è buio** (31 dicembre, sera): da Godot 4.4 spegnere il disegno non bastava, un fotogramma con qualcosa da liberare si disegnava lo stesso con tutto il mondo dentro. `_buio` in `principale.gd` spegne anche il mondo: la prima foto arriva in un
minuto invece di cinque, quindici foto in tre minuti invece di venti.
**Nel mondo aperto quasi metà di un fotogramma sono le ombre lontane** (misurato nella Selva: 1 secondo con, 0,55 senza; nebbia, interfaccia e terreno non pesano). Prima di filmare: `metti Sole directional_shadow_max_distance 28;piante 100`. Restano le ombre vicine, e le piante che la foschia
nasconde comunque non si disegnano. `metti Nodo proprietà valore` cambia al volo qualunque proprietà: è anche il modo di misurare che cosa pesa.
**Sapere che cosa succede**: `ARGS="… --traccia=1"` scrive nel registro ogni passo del copione, ogni messaggio degli incontri e ogni voce, con l'ora e il posto. Filmare all'aperto, senza scheda video: `metti Sole directional_shadow_max_distance 30;piante 105;nitido 0.75`. Quello che dipende dal caso non si riprende a tempo: `quando segue [secondi]` aspetta che un incontro mandi quel messaggio, e `ronda x z raggio` intanto cammina in tondo. Per gli incontri in cui si sceglie: `verso giusto|sbagliato [metri]` ci cammina (fermandosi tanti metri prima), `inquadra giusto|sbagliato pitch distanza secondi [lato]`
volta la visuale tenendolo di fianco a chi gioca (dritto dietro alle spalle lo si copre). `primopiano yaw distanza altezza mira` mette invece la visuale libera davanti a quello, dovunque sia capitato (`occhio` senza numeri la toglie).
**Prima di filmare, alla cieca** (31 dicembre): `CIECO=1` prova tutto il copione in mezzo minuto. Così si scopre subito che chi gioca sta dalla parte sbagliata, che un tasto non arriva o che la cosa da riprendere è fuori quadro
(`gioco.cam.is_position_in_frustum` in un `print`, in una copia fatta con `albero.sh`), invece di aspettare venti minuti di filmato. **Gli script del banco non si ritoccano mentre girano**: bash li legge un pezzo per volta, e
in fondo inciampano in un errore di sintassi che nel file non c'è.
**Una porta a testa**: `server.sh PORTA` riavvia il server anche se qualcuno ci sta giocando, quindi due riprese sulla stessa porta si tagliano il filo a vicenda, pure se la seconda aspetta ancora il suo turno per disegnare. Il segno:
un filmato di pochi KB e nel registro «saltata, non si è nel mondo».

**Suoni**: `suoni 1` nel copione scrive nel registro ogni suono di combattimento (quando, quale, quanto forte, da dove); `nastro nome` …
`nastro` registra quello che si sente in `nome.wav`, anche con `CIECO=1`; in quel caso `SCHEDA=1` usa una scheda audio finta col tempo
esatto (senza, l'uscita muta di Godot va a scatti di 93 ms).

**Prestazioni**: `tempi nome` (con `CIECO=1`) dà i millisecondi di processore a fotogramma, `MISURA=1` il profilo funzione per funzione, `stat nome` i disegni e i
triangoli, `censo nome` chi li fa. `scatto nome [secondi]` prende il fotogramma peggiore da adesso in poi, `pipeline nome` conta le forme e le superfici che la scheda ha dovuto preparare
dall'ultima volta (vuole il disegno vero), `rete nome [secondi]` che cosa è passato sul filo mentre si giocava: colpi al secondo, tecniche rifiutate, strattoni all'indietro. Punti fissi, numeri di partenza e regole in `note/leggerezza.md`.
