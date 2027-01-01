# Regni di Giada

MMORPG privato in stile orientale misto, dipinto a mano, cupo di notte e alla luce delle torce, per giocare con gli amici. Il server gira in Node.js; il gioco è un programma fatto con **Godot 4.4** (cartella `godot/`).

Tre regni in guerra, quattro classi con due Vie a testa, missioni con una storia vera, dungeon a tempo, incursioni da uno a dieci contro i tre Esattori, un fabbro che ogni tanto rompe le cose.

## Provarlo subito, da soli

Serve [Node.js](https://nodejs.org) 18 o superiore. Su Windows, in PowerShell, dalla cartella del progetto:

```powershell
npm.cmd install
npm.cmd run gioca
```

(Su Linux: `npm install` e `npm run gioca`.) Fa tutto da sé: prende Godot, prepara modelli e suoni (la prima volta qualche minuto) e apre il gioco in solitaria, con quattro personaggi già cresciuti. In gioco il tasto **G** apre **«Prova tutto»**: ogni luogo, boss, Prova e regola a portata di clic.

Per avere l'ultima versione: `git pull`, e di nuovo `npm.cmd run gioca`.

## Giocare con gli amici

**1. Il server**, sul tuo computer, acceso finché si gioca:

```powershell
npm.cmd start
```

All'avvio stampa gli indirizzi a cui collegarsi. **La prima cosa da fare è registrare l'account `admin`**: è il Game Master, e chi lo registra per primo ha i comandi GM (il nome si cambia in `server/config.json`).

**2. Il gioco**, per ognuno. Gli amici non hanno bisogno di Godot né del progetto: da Godot si esporta un solo file, `RegniDiGiada.exe`, e si manda quello. Come si fa, passo per passo, è in [`godot/LEGGIMI.md`](godot/LEGGIMI.md).

**3. L'indirizzo** da scrivere nella schermata d'ingresso:

- **stessa rete di casa**: `IL-TUO-IP:3000` (l'IP lo dà `ipconfig`). Se non si collegano, consenti Node.js nel firewall di Windows;
- **case diverse, il modo più semplice**: installate tutti [Tailscale](https://tailscale.com) (gratuito) e usate l'IP Tailscale del tuo computer, senza toccare il router;
- **case diverse, senza installare altro**: inoltra la porta TCP 3000 del router verso il tuo computer e dai agli amici il tuo IP pubblico;
- **sempre acceso**: su un server Linux da pochi euro al mese, gli stessi comandi; `npx pm2 start server/index.js --name regni-di-giada` lo tiene su.

I salvataggi stanno in `data/db.json` (le password sono cifrate con scrypt): per un backup basta copiare quel file a server spento. Il server ne tiene da sé una copia al giorno per sette giorni (`db.json.giorno-…`): per tornare a ieri, a server spento, si copia quella sopra `db.json`.

**Quando si prova con gli amici.** Chi gioca scrive in chat `/segnala` e che cosa è successo: finisce in `data/segnalazioni.log` con dove era, che cosa stava facendo e che scheda video ha; da Game Master le leggi subito, e `/segnalazioni` le rilegge. Quello che il server ha scritto (errori compresi) sta in `data/server.log`. Quando tutti hanno il loro account, `/registrazioni chiudi` impedisce a chi passa di farsene uno. Se aggiorni il server e un amico ha ancora la copia vecchia del gioco, il gioco glielo dice all'ingresso.

> La cartella `client/` è il vecchio client per il browser, abbandonato: resta solo perché da lì vengono i modelli. Aprire `http://localhost:3000` nel browser mostra quello, non il gioco.

## Configurazione (`server/config.json`)

| Chiave | Significato |
|---|---|
| `port` | Porta del server (3000) |
| `rates.exp` · `rates.drop` · `rates.tael` | Moltiplicatori di esperienza, bottino e denaro |
| `gmAccounts` | Account con i comandi GM |
| `pvp` · `pvpMinLevel` | Combattimento fra regni, e da che livello |
| `maxCharsPerAccount` | Personaggi per account |
| `saveIntervalSec` | Ogni quanti secondi si salva su disco |
| `registrazioni` | `false`: non si fanno account nuovi (in gioco, da GM: `/registrazioni apri` o `chiudi`) |

## Tasti

WASD o clic per muoversi, tasto destro trascinato o Q/E per girare la visuale, rotella per lo zoom. **1-0** la barra rapida, **V** la Tecnica Suprema, **Tab** il bersaglio successivo, **R** a cavallo, **Z** raccoglie (bottino, piante, vene), **Invio** scrive.
Le finestre: **I** borsa, **C** personaggio, **K** abilità, **M** mappa, **L** diario, **J** imprese, **F** amici, **P** casata, **U** mestieri, **N** contatore dei danni, **H** aiuto, **O** impostazioni. Tutti si cambiano da Impostazioni.

In chat: `!testo` grida al regno, `#testo` scrive al gruppo, `%testo` alla casata, `/s nome testo` sussurra, `/aiuto` elenca il resto. I comandi del Game Master sono in [`COMANDI_GM.txt`](COMANDI_GM.txt); quasi tutti hanno un pulsante nel pannello **G**.

## Come si combatte

Fino al livello 5 si gioca col corredo della classe; poi si sceglie una **Via**, che ha tecniche e modo di giocare suoi (si cambia quando si vuole dal Maestro del villaggio).

| Via | Ruolo | Che cosa si raccoglie | Colpo finale |
|---|---|---|---|
| Fulmine (Lama) | Danni | Statica su ogni nemico colpito: la folgore salta fra chi è carico | Lama del Tuono, su tutti i carichi insieme |
| Montagna (Lama) | Difensore | pietre che girano attorno e fermano i colpi | Frana: le scaglia, e metà torna |
| Pugnali (Ombra) | Danni | Marchi avvelenati sul bersaglio | Morso della Vipera: li fa esplodere |
| Arco (Ombra) | Danni a distanza | frecce che restano piantate, nei nemici e a terra | Richiamo: tornano tutte insieme |
| Messe (Mietitore) | Danni | Teschi; sotto il 30% di vita un nemico è maturo | Decapitazione: chi è maturo cade sul colpo |
| Salasso (Mietitore) | Danni, si cura | Gocce della propria vita, e ferite sui nemici | Luna di Sangue: si divide sui feriti e rende vita |
| Ossario (Negromante) | Danni, evoca | Ossa: ognuna rialza uno scheletro | Fauci della Tomba: gli scheletri ci si gettano e scoppiano |
| Trapasso (Negromante) | Guaritore | Anime, dai fili tesi sui nemici | Trasfusione: le versa in chi ne ha bisogno |

Pochi tasti: due colpi base (tenendo premuto si ripetono, e portano dal nemico anche da lontano), un finale, un'interruzione, uno scatto, la mossa della Via, un'aura, il Risveglio, la Suprema. Niente sequenze da ricordare, ma giocare bene si sente:

- un finale **preparato** dà Slancio; uno **a vuoto** fa la metà, e la lama rimbalza;
- ogni Via ha un **lampo**: due ali si aprono ai lati, un tasto prende fuoco, e per dieci secondi quella tecnica è gratis e vale molto di più;
- con Fulmine, Pugnali e Salasso chi cade carico **scoppia** addosso ai vicini: i branchi cadono a catena;
- da chi cade escono **lumi** di vita e di risorsa: basta passarci vicino;
- le zone a terra dei boss fanno **barcollare**; chi ne esce per un soffio torna su di loro con un colpo solo;
- élite e boss hanno la **Postura**: a zero vanno in ginocchio, e il finale gli sale addosso.

**Segreti della Via.** Ai livelli **20, 30, 40 e 50** il Maestro confida tre cose, e se ne tiene una: la Danza delle Lame più larga o tutta per un nemico solo, le Radici che tirano da dodici metri o che piegano le ginocchia ai boss, uno scheletro che si mette in mezzo quando si sta per cadere. Si scelgono nella finestra Abilità (**K**), pagina Segreti, e si cambiano quando si vuole purché non si stia combattendo. Quelle del 50 cambiano il colpo finale; al 60 se ne riprende una fra quelle lasciate indietro.

**L'ultimo livello è il 65**, e non si fa coi mostri: arriva quando si suona la campana del villaggio, in fondo alla storia. A ogni livello una carpa passa la porta e diventa drago; quella volta il drago resta, e scende anche lui con la Suprema.

**Armi leggendarie.** Ognuna delle diciassette ha un nome suo e cambia una tecnica: la Carica attraversa il branco e chiama il tuono, le Fauci restano spalancate, le teste mozzate rotolano dal nemico dopo. Dal fabbro il loro potere si travasa in un'altra arma.

## Che cosa c'è da fare

- **La storia**: 65 missioni dal livello 1 al 64, con un finale vero: l'ultimo avversario ha la figura, l'armatura e l'arma di chi lo affronta, e quando non ha più vita fa una domanda sola. Le risposte sono due, si danno una volta, e il mondo dopo non è più lo stesso. In più, trenta incarichi giornalieri fra cui pescare.
- **Gli incontri**, quattordici missioni della storia fra il 12 e il 61 in cui non si contano i mostri: spaventapasseri da voltare verso chi tira alle facce, un coccio che batte più forte vicino al suo soldato, una tigre che cammina nelle tue impronte, gente persa nella nebbia e scimmie che fingono di conoscerti, un brigante che conta da solo per tre, una voce da seguire fra le canne, un fuoco da difendere da chi ci soffia sopra, una statua che si volta quando non la guardi, cinque bracieri da accendere di corsa, delle orme coi talloni dalla parte sbagliata, un duello che comincia con un inchino, una fiamma da portare a piedi senza farla spegnere.
- **Terre aperte e quattro mappe lontane**: Selva dei Mille Steli (30-40), Distesa dei Venti Rossi (40-50), Vestigia del Trono Vuoto (48-56), Lago del Cielo Capovolto (56-64). Obelischi che chiamano ondate, accampamenti fitti, luoghi con qualcosa da scoprire.
- **Cinque boss del mondo**, a orari annunciati: Colosso Ardente, Madre delle Canne Cantanti, Re del Miraggio Rosso, Colui che Sedeva, il Dormiente del Lago.
- **Prove del Sigillo** (da 1 a 5, dal Custode Yun): Cripta delle Mille Lanterne dal 20, Forgia del Drago Addormentato dal 35, Giardino della Luna Sommersa dal 45. Dungeon a tempo che salgono di livello con chi li vince, con modificatori e piante che cambiano ogni settimana. Ogni Prova finita in tempo mette un sigillo sui **tre cofani** di Yun, ferro lacca e giada: il lunedì se ne apre uno solo, e chi ha fatto la Prova più alta porta il titolo della settimana.
- **Incursioni** (da 1 a 10, dal 60): i tre Esattori, e per chi li ha battuti la Firma di Sangue. Poi l'ultimo, Tegata.
- **Quattro mestieri**, due a testa: Erborista, Battiferro, Intagliatore, Conciatore. Si raccoglie fuori dalle mura (una lucciola porta al nodo dopo) e si lavora accanto al maestro: decotti, armi e vesti su misura col proprio nome, gemme a scelta, talismani, tinte per l'armatura.
- **Il Mercato delle Lanterne**, lungo la strada della porta grande: sei banchi veri con le cose sopra. Metti in vendita quello che non ti serve e resta lì anche quando non ci sei; ogni giorno arrivano tre forestieri diversi, che vendono e cercano.
- **La casata**, dal livello 15, dalla Vecchia Ume davanti alla sala grande: un nome e uno stemma in tanti, un forziere in comune, tre impegni a settimana, dieci gradi, e uno stendardo che chiama gli altri dove sei. Il vessillo si porta in sella, e gli stendardi delle casate più grandi stanno davanti alla sala.
- **Arena del Loto Cremisi**, a stagioni settimanali, e combattimento fra regni fuori dalle mura.
- **Destrieri** dal livello 10, che crescono combattendo in sella; **fabbro** fino a +15; gemme, bonus casuali, pezzi unici; imprese e titoli; scambio, deposito, amici.

## Dove mettere le mani

| Cartella | Che cosa c'è |
|---|---|
| `shared/` | I dati: classi e oggetti (`data.js`), le otto Vie (`vie.js`), i Segreti (`segreti.js`), le armi leggendarie (`anime.js`), missioni, mappe, Prove, incursioni, e la geografia (`world.js`) |
| `server/` | Il server: `world.js` e i suoi moduli |
| `godot/` | Il client: script, shader, modelli, suoni |
| `tools/` | Prove automatiche (`prove/`), bot per tarare (`sim/`), banco per le foto (`banco/`), modelli da codice (`blender/`, `effetti/`), musica e gesti |
| `note/` | Un quaderno per argomento: com'è fatto, perché, e che cosa non rifare |

Dopo aver toccato `shared/`: `npm.cmd run godot:dati` (porta i dati nel client) e si riavvia il server. Il riassunto di tutto il progetto, per chi ci lavora, è in [`CLAUDE.md`](CLAUDE.md).
