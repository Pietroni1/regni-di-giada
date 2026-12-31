# Il server che regge: salvataggi, collegamento, rientri

Che cosa succede quando qualcosa va storto. Da leggere prima di toccare `server/db.js`, `server/index.js` o
`addPlayer`/`removePlayer` in `server/world.js`. Nasce dal collaudo dell'ingresso: ogni voce qui sotto era un difetto vero.

## I salvataggi (`server/db.js`)
- `save()` **non lancia mai**: scrive su un file provvisorio, lo porta fino al disco (`fsync`) e lo mette al posto di quello buono. Se
  non riesce (su Windows l'antivirus o una cartella sincronizzata tengono il file per un attimo) lo dice e riprova dopo 2 secondi.
  Prima un salvataggio fallito faceva cadere il server a tutti.
- **Copia di riserva** `db.json.riserva`: all'avvio e ogni 10 minuti. Se `db.json` non si legge (corrente saltata a metà scrittura) si
  riparte da lì e il file rovinato resta da parte come `db.json.rovinato-<istante>`. Se non si legge nemmeno la riserva il server **non
  parte**: ripartire da zero cancellerebbe i personaggi di tutti.
- Account e personaggi stanno in oggetti senza prototipo, e gli id che arrivano dal client si cercano con `Object.hasOwn`: un account
  chiamato «constructor» bastava a far cadere il server.
- Alla chiusura (`SIGINT`, `SIGTERM`, `SIGHUP` = la X della finestra su Windows, `SIGBREAK`) si salva insistendo per un paio di secondi.
- Porta occupata: lo dice in chiaro ed esce con codice 3 (`Solo` ci conta per provare la porta dopo). `ws` ascolta lo stesso errore
  del server HTTP e lo rilancia: il gestore va messo su tutti e due.

## Il collegamento
- Ogni messaggio passa da `suMessaggio` dentro un `try/catch`: uno malfatto risponde «Richiesta non valida» e il server resta in piedi.
- **Silenzio da una parte e dall'altra.** Il server manda un ping ogni 15 s e dopo quattro senza risposta chiude (`ws.muti`): prima chi
  perdeva la rete restava nel mondo coi mostri addosso anche un quarto d'ora. Il client (`rete.gd`) manda `{ t: 'eco' }` dopo 8 s senza
  notizie e dopo 24 s si considera caduto; `Rete.muto` = secondi di silenzio, per chi vuole dirlo a schermo.
  `PING_MS` accorcia l'attesa nelle prove.
- L'indirizzo si scrive come viene (`Rete.pulisci_indirizzo`): `http://…`, con o senza porta, con un percorso, la riga intera copiata
  dalla finestra del server, IPv6. La porta che manca è 3000.
- Chiudere dicendo perché: `ws.close(4000, testo)`, non un messaggio prima della chiusura (si perdeva).

## Uscire e rientrare
- Chi entra fra i mostri ha 6 secondi (`RIPARO_MS`, `p.riparoFino`) in cui non lo notano, o meno se colpisce lui.
- Le **ricariche** restano dove sono (`sospese`): uscire e rientrare non rende più pronto il Risveglio.
- Gruppo e Prova aspettano 5 minuti (`assenti`), e si tiene l'**id del personaggio**, non il nome: chi eliminava un personaggio e ne
  faceva un altro con lo stesso nome ne ereditava il posto. `dimentica(ch)` all'eliminazione.
- **Il pegno di uno scambio** (`ch.escrow`) che non entra nella borsa resta lì, salvato col personaggio, e torna da sé appena si fa
  posto (`tickSociale`). Prima cadeva a terra, e lo perdeva proprio chi stava uscendo.
- Uscendo da una Prova non finita da soli la Prova si chiude e il sigillo scende di uno: il menu Esc lo dice e chiede un secondo clic
  (`Finestre._lascia_il_mondo`), sia per «Cambia personaggio» sia per «Esci dal gioco».
- Nella schermata di scelta la zona è quella in cui si **ricomparirà** (`doveRiparte`, le stesse regole di `addPlayer`), non l'ultima.

## Prove
`node tools/prove/ingresso.mjs [porta]` (69 verifiche, due minuti; `--solo muto,riserva,…`): avanti e indietro, ricariche, combattimento,
sella, Prova da soli e in due, gruppo, scambio con la borsa piena, lo stesso account aperto due volte, chi non risponde più, nomi
cattivi, salvataggio impossibile, chiusura, porta occupata, archivio rovinato; in ogni giro conta oggetti e tael.
**Non provato**: su Windows (il file tenuto da un altro programma, la X della finestra) e con una rete che cade davvero.

## «Prova tutto» (25 dicembre)
Richiesta dell'autore: «rendimi il gioco provabile in tutte le sue features».
- **Comandi nuovi** (`server/provatutto.js`, solo GM): `/pronto [livello]`, `/prova id [sigillo]` · `boss` · `esci`, `/vicino parola`, `/presso ruolo`, `/sfida idboss`, `/grado 1-5`,
  `/potenzia n`, `/pioggia [rarità]`, `/sali`, `/immortale`. Chi porta davanti a qualcosa passa da `davantiA`: sceglie il lato in piano e all'asciutto e manda `{ t: 'guarda', x, z, d }`, con cui
  il client ci gira la visuale.
- **Personaggi pronti**: con `personaggiPronti: true` in `config.json` (lo mette il pacchetto `--gm`) o `PERSONAGGI_PRONTI=1`, ogni account trova una volta sola quattro personaggi di
  livello 60, uno per classe (`mettiPersonaggiPronti`, segno in `db.data.pronti`), e ha posto per dodici. Chi li elimina non se li ritrova.
- **Due giocatori sullo stesso computer**: in solitaria (`SOLO`) chi entra con un account già collegato diventa `giocatore2` (poi 3, 4, 5), invece di buttar fuori il primo. Il client, prima di
  accendere il suo mondo, guarda se ce n'è già uno in ascolto (`Solo._qualcuno_risponde`): due server sullo stesso salvataggio si cancellerebbero a vicenda.
- **Prova**: `node tools/prove/provatutto.mjs [porta]` (15 secondi, 144 verifiche) legge i pulsanti da `pannello_prova.gd` e scrive al server i loro comandi uno per uno: un pulsante nuovo è già
  provato. Un comando che risponde «sconosciuto», «Uso:», «inesistente» e simili è un errore.

## Chiudere il server su Windows (26 dicembre)
Verificato con segnali veri: col Ctrl+C e con la X della finestra il server salva tutto e si chiude in un decimo di secondo. Le due prove che fallivano da sempre su Windows sbagliavano loro: `kill` di Node lì ammazza il processo senza avvisarlo. Ora `ingresso.mjs`
dà al server una console sua, nascosta, e gli manda i segnali con `tools/prove/console.cs` (lo compila da sé). Un difetto vero c'era: ripartendo dalla copia di riserva `db.json` si riscriveva solo al salvataggio dopo; ora subito.

## Prima della beta (31 dicembre)
Revisione fatta pensando a una decina di amici collegati per ore a un server che nessuno guarda. Ogni voce era un buco vero.
- **Il giro del mondo non si ferma più tutto insieme.** `tick` stava in un `try` solo: un giocatore, un mostro o un modulo che lanciava un'eccezione a ogni giro lasciava fermi mostri,
  Prove e mercato per tutti, col server ancora acceso e l'errore scritto venti volte al secondo. Ora ogni giocatore, ogni mostro, ogni Prova e ogni passo dei moduli
  (`PASSI_DEL_GIRO` in `world.js`) ha il suo `try`, e `guasto(dove, e, t)` lo scrive una volta ogni cinque secondi col conto. Lo stesso per le notizie (`netTick`, `notizieA`).
  Un passo nuovo di un modulo va aggiunto a `PASSI_DEL_GIRO`, non scritto dentro `tick`.
- **Il diario su file c'è sempre**: `data/server.log` (accanto ai salvataggi), con l'ora davanti; fuori dalla solitaria resta anche la finestra. Oltre i 4 MB il file diventa `server.log.prima`.
- **Un errore sfuggito a tutti** (`uncaughtException`, `unhandledRejection`: il timer di un modulo, una promessa) prima, fuori dalla solitaria, ammazzava il processo senza scrivere né
  salvare. Ora si scrive nel diario e si resta in piedi; dieci in dieci secondi: si salva e si esce con codice 1. In solitaria si esce subito, come prima, ma dopo aver salvato.
- **Tentativi d'accesso contati** (`index.js`): controllare una password costa apposta un decimo di secondo di tutto il server (`scryptSync`). Cinque sbagli di fila sullo stesso
  collegamento: saluto e chiusura (codice 4001). Dodici sbagli al minuto o otto account nuovi all'ora da uno stesso indirizzo: non si prova più, e la password non viene guardata.
  Da questo stesso computer non si conta (la solitaria, le prove); `LIMITI_ANCHE_QUI=1` per provarlo.
- **Registrazioni che si chiudono**: `registrazioni: false` in `config.json`, o dal gioco `/registrazioni apri | chiudi` (GM). Chi sta fra i `gmAccounts` il suo account lo fa sempre.
- **`/segnala testo`** (tutti): una riga in `data/segnalazioni.log` con account, personaggio, classe, Via, livello, posizione, zona o Prova, missione, e quello che il gioco sa di sé
  (fotogrammi, qualità, schermo, scheda video, impronta: li aggiunge `hud.gd` mandando `{ t: 'segnala', m, info }`). I GM in linea la leggono subito; `/segnalazioni [n]` rilegge le ultime.
- **E quello che chi gioca non dice arriva da solo** (`godot/script/salute.gd` → messaggio `rapporto` → la stessa `segnalazioni.log`, con `tipo` «errori» o «misure»). Ogni mezzo minuto il gioco rilegge il registro che Godot tiene
  (`user://logs/godot.log`): gli errori di script nuovi partono con funzione, file e riga. Tre minuti dopo l'entrata, e poi ogni venti, partono i fotogrammi (quello di mezzo e l'uno per cento peggiore), la scheda video, il processore, la durata del
  caricamento e la linea. Si spegne nelle Impostazioni («Errori e fotogrammi a chi tiene il server»). I GM leggono in chat un errore la prima volta che capita a qualcuno; `/segnalazioni errori` e `/segnalazioni misure` li
  riassumono. **Il giorno dopo**: `npm run serata` (`tools/serata.mjs`) mette in fila che cosa hanno scritto, gli errori dal più comune, e come girava su ogni computer, col posto (`/tp x z`) per andarci.
- **L'impronta delle regole** (`server/impronta.js`): dieci cifre dai file di `shared/`. `npm run godot:dati` la scrive in `gioco.json`, il server la dice in `auth_ok` (`imp`); se sono
  diverse il gioco avvisa alla scelta del personaggio e in chat (`Rete.copia_diversa`), senza chiudere la porta. Succede dopo un aggiornamento (chi ospita ha la versione nuova, gli amici
  la copia vecchia) o se si è toccato `shared/` senza rifare i dati: la prova `tenuta.mjs` fallisce apposta in quel caso.
- **Una copia dei salvataggi al giorno**, tenute sette (`db.json.giorno-2026-12-31`, accanto a `db.json`; `copiaDelGiorno` in `db.js`): la riserva è una sola e ha dieci minuti, e se un difetto
  rovina i personaggi per una sera intera serve poter tornare a ieri. Per tornarci: server spento, si copia quel file sopra `db.json`.
- `CONFIG_FILE` (variabile d'ambiente): un `config.json` altrove, per le prove.
- **Prova**: `node tools/prove/tenuta.mjs [porta]` (29 verifiche, mezzo minuto, tre porte): errori finti nel giro, segnalazioni, accessi, registrazioni, diario, bombe nello stesso processo del server.
**Non provato**: gli indirizzi di una rete vera (IPv6, un inoltro di porta); il diario su Windows con la finestra chiusa dalla X. Il ritardo e i singhiozzi invece sì: «La linea vera», in fondo.

## L'account di chi tiene il server, ed eliminare un personaggio (31 dicembre, collaudo dell'economia)
- **Il nome di chi tiene il server.** Su un archivio nuovo l'account GM di `config.json` («admin») non esiste: chi lo registrava per primo, da qualunque computer, aveva `/tael` e `/item`. Ora un nome che dà i
  poteri di Game Master (`gmAccounts`, più `GM_ACCOUNTS` e `GM_EXTRA` delle prove) **si registra solo da questo stesso computer** (`daQui`: 127.0.0.1, ::1, ::ffff:127.0.0.1; non si spegne con
  `LIMITI_ANCHE_QUI`); da fuori: «Questo nome è riservato a chi tiene il server». Chi ospita su una macchina lontana mette `gmDaFuori: true` in `config.json` (e allora lo registra chiunque: prima lui).
  All'avvio, finché quell'account non esiste, il server lo scrive in chiaro nella finestra («ATTENZIONE: l'account GM … NON ESISTE ANCORA»).
  **Attenzione ai programmi che fanno da ponte** (un tunnel acceso sullo stesso computer del server): per il server tutti arrivano da 127.0.0.1, e il nome torna di chi lo registra per primo. In quel caso conta
  solo l'avviso: registrarlo prima di dare l'indirizzo. Con un inoltro di porta o una rete privata fra amici gli indirizzi sono veri.
- **Eliminare un personaggio** (`delete` in `index.js`). Il server **rifiuta** (`auth_err`, che la schermata di scelta mostra) finché quel personaggio ha merce al banco o incassi da ritirare, o è l'ultimo di
  una casata con qualcosa nel forziere o nel tesoro, e dice che cosa fare prima: `World.nonSiElimina(ch)` (`mercatoTrattiene`, `casataTrattiene`). Chi aggiunge un posto dove un personaggio tiene cose fuori
  dalla borsa lo aggiunge lì. Quando elimina, **prima `dimentica`, poi `deleteChar`** (che salva): nell'ordine inverso, se il server cadeva nel mezzo, al riavvio la merce di chi non esisteva più era ancora al banco.
- **Quello che va per nome si dimentica con il personaggio**: classifica e Campione dell'Arena (`arenaDimentica`), albo e titolo delle Prove (`alboDimentica`). Prima chi rifaceva un personaggio con lo stesso nome,
  su qualunque account, ne ereditava i punti, il titolo e il premio del lunedì (150.000 tael e 600 d'onore al primo).
- **Prove**: `tenuta.mjs` (35: il nome riservato, `gmDaFuori`, l'avviso; «da fuori» è l'indirizzo di rete della macchina al posto di 127.0.0.1, e senza una scheda di rete quelle tre si saltano) e
  `ingresso.mjs --solo elimina` (4, con un server vero); il resto in `economia.mjs`.

## Il collaudo della tenuta (31 dicembre, sera)
Un agente ha passato due ore a far cadere il server: 307.000 messaggi malfatti in tredici stati diversi (nessuno stato impossibile, nessun comando GM aperto a chi non lo è), entrate e uscite a
centinaia, mezzanotti e lunedì con la gente dentro, e il carico con 10, 20, 40 e 80 bot. Gli attrezzi restano in `scratchpad/revisione/robustezza/` (`sonda.mjs` misura il server con `node --import`, senza toccarlo).
- **Bastava un messaggio per far cadere tutto**, anche da chi non era entrato: un pezzo WebSocket più grande di `maxPayload` (8 kB), non mascherato o non UTF-8 fa emettere `error` a `ws`, e
  senza nessuno in ascolto Node chiude il processo, senza salvare. Ora ogni collegamento ha `ws.on('error')`. **Chi aggiunge un altro posto dove si ascolta la rete ci metta il suo.**
- **Bastava una richiesta web**: `GET /%` o `/%00` (le mandano i robot che scandagliano Internet). `decodeURIComponent` e `fs` lanciano subito: il gestore HTTP ora sta in un `try` e risponde 400.
- Chi apre il collegamento e non entra viene chiuso dopo due minuti (`ATTESA_ACCESSO_MS`); chi manda ma non legge oltre due milioni di byte in coda (`CODA_MASSIMA`); dopo cinque sbagli di fila
  i messaggi di quel collegamento non si guardano più. Prima 300 tentativi d'accesso in un colpo fermavano il mondo undici secondi.
- I campi che fingono di essere valori (`{"toString": …}`, `{"valueOf": …}`) si scartano prima di arrivare ai gestori (`VELENO`): erano l'unica classe di errore trovata dal fuzz, uno stack a messaggio.
  Gli errori nei messaggi si scrivono per intero la prima volta, poi una riga ogni due secondi (`erroreVisto`).
- Se entrare nel mondo lancia a metà (`addPlayer`), il personaggio non resta come fantasma. Un personaggio non si può chiamare «constructor» o «toString». L'orologio del computer che torna
  indietro non rende più sordo il server né manda le risorse sotto zero. La tecnica di `skill` deve essere una stringa, la direzione un numero sensato: prima passavano tali e quali ai vicini.
- **Carico** (una macchina a 4 processori, divisa con altro): 10 giocatori 11% di un processore, 20 il 20%, 40 il 36% senza un giro in ritardo; il limite è fra 60 e 80 sparsi, o 40 nella stessa
  mischia. L'82% del giro è `updateMob`, l'87% della banda è `v` (ognuno riceve dieci volte al secondo i mostri attorno, `VIEW = 105`). Il salvataggio è sincrono: 7 ms con 40 personaggi a borsa
  piena, 16 ms con 200.
- **Prima del processore cedeva la banda in salita di chi ospita**: 25-40 kB/s per giocatore, cioè 2,2 Mbit/s per dieci e 4,2 per venti. Risolto la stessa sera: «Il filo stretto», qui sotto.
- **Chi mandava tanti piccoli `move` correva dodici volte più veloce**: chiuso la stessa sera, «La linea vera» qui sotto.
- Prova: le verifiche stanno in `tools/prove/tenuta.mjs` (40).

## Il filo stretto (31 dicembre)
Dieci volte al secondo il server ridice a ognuno chi ha attorno, dove, con quanta vita: quasi sempre le stesse cifre. Adesso tutto quello che va verso un giocatore passa in **un unico flusso zlib con la memoria di quello che è già passato**
(`server/filo.js`), e se ne mandano solo le differenze. Venti bot, misurati insieme sulla stessa macchina:

| | testo, com'era | filo stretto |
|---|---|---|
| verso ogni giocatore | 27,4 kB/s (il più carico 47,1) | **1,0 kB/s** (1,5) |
| in tutto | 547 kB/s, cioè 4,4 Mbit/s | 20,5 kB/s, cioè 0,16 Mbit/s |
| processore del server | 19,8% | 21,4% |
| memoria del server | 173 MB | 178 MB |

A questi vanno aggiunte le buste dei pacchi (una ventina al secondo, meno di 1 kB/s a testa). Comprimere ogni messaggio da solo rendeva tre volte invece di venticinque: è la memoria fra un giro e l'altro che conta.
- **Come si parlano**: il client, appena aperto il collegamento, manda `{t:'eco', z:1}` («so leggere il filo stretto»). Fino all'accesso il server risponde in testo; dopo manda solo pacchi binari. Dentro c'è un messaggio JSON per riga (`JSON.stringify` non scrive mai un a capo);
  quello che parte nello stesso giro va in un pacco solo. Verso il server resta tutto testo: sono pochi byte.
- **Chi non lo chiede riceve testo**: i client di prima, i bot, le prove. `FILO=largo` nell'ambiente del server lo spegne per tutti (per leggere i messaggi con uno strumento di rete), e con l'orologio a passo (`SIM_PASSO`) è spento da sé: lì i
  messaggi devono essere già partiti quando il giro finisce.
- **Nel client** (`rete.gd`, `_srotola`): `StreamPeerGZIP` tenuto aperto per tutto il collegamento. Un pacco può finire a metà di una riga, e uno grosso (la borsa e il mondo attorno di chi entra) può non starci in una volta: sono i due casi scritti nel codice.
- **Chiudere dicendo perché** si fa con `sess.chiudi(codice, frase)`, non con `ws.close`: prima deve uscire quello che è ancora in macchina.
- Prova: `tools/prove/banda.sh` (server e client vero senza schermo, mezzo minuto) o solo `node tools/prove/banda.mjs`.

## La linea vera (31 dicembre)
Tutto era stato provato con server e client sullo stesso computer. Fra due case una domanda ci mette da 30 a 150 millesimi ad andare e tornare (il **giro**), e ogni tanto la linea si pianta per mezzo secondo. Con
`tools/banco/passamano.mjs` in mezzo (ritardo, tremolio, singhiozzi: `tools/banco/LEGGIMI.md`) il client vero ha detto che cosa si rompeva, e `tools/prove/linea.mjs` lo rifà con un orologio finto, in quattro secondi.

Quaranta secondi su un fantoccio, col copione che gioca (`rete` in `tools/banco/LEGGIMI.md`); fino a 30 ms di tremolio e 350 ms di singhiozzo ogni sei secondi circa. Danni al secondo, e fra parentesi quante tecniche il server ha rifiutato:

| | linea perfetta, prima | 120 ms, prima | linea perfetta, adesso | 120 ms, adesso | 200 ms, adesso |
|---|---|---|---|---|---|
| Lama (Via del Fulmine) | 2767 (12) | 2383 (82) | 2888 (0) | 2919 (0) | 2901 (0) |
| Ombra (Via dei Pugnali) | 2812 (13) | 2598 (74) | 3097 (0) | 2978 (0) | |
| Mietitore (Via della Messe) | 1888 (0) | 1608 (72) | 1993 (0) | 1898 (0) | |
| Negromante (Via dell'Ossario) | 3097 (5) | 2481 (58) | 2982 (0) | 3183 (1) | 2944 (1) |

Fra una misura e l'altra ballano di un 5%: quello che conta è che a 120 ms si perdeva dall'8 al 20%, e adesso niente.

- **Il ritmo si conta da quando si preme**, non da quando arriva la risposta (`gioco.gd`, `_su_cd`, `_su_cast`: `ora() - Rete.giro`): il server ha cominciato mezzo giro dopo, e un altro mezzo giro ci metterà la prossima richiesta. La
  tecnica in coda parte `ANTICIPO` (80 ms) prima di essere pronta; il server ne accetta fino a 150 **senza accorciare il ritmo** (`p.gcdUntil` riparte da quando toccava, non da adesso). Il tempo globale gira sul tasto appena lo si preme
  (`_chiedi`), e se il server dice di no torna com'era; se dice «è presto» (`skfail` con `g`) la si richiede da soli.
- **Premuta mentre finisce un lancio, aspetta sul server** (`p.casting.dopo`, gli ultimi 400 ms) e parte nell'istante in cui il lancio è finito. Prima si perdeva un giro intero dopo ogni lancio.
- **Gli avvisi si chiudono un giro prima** (`gioco.decide_fra`, `Rete.in_tempo`): quello che si vede è arrivato mezzo giro dopo, e l'ultimo passo ci mette mezzo giro ad arrivare di là. In quell'istante parte un `move` in più, senza aspettare
  il decimo di secondo. Vale per la terra che si spacca, i lanci da interrompere, tutto quello che nei raid ha un `ms`, il conto di Tegata. **Regola**: un messaggio nuovo con una scadenza si legge con `decide_fra(ms)`, mai con `ms` nudo.
- **Gli spostamenti decisi dal server sono numerati** (`eccoQui`, server/world.js): il client ridice il numero (`n`) con ogni passo, e i passi partiti prima di saperlo non contano. Prima, dopo ogni scatto, il server rivedeva chi giocava
  dov'era prima e lo tirava indietro. **Regola**: chi sposta un giocatore usa `this.eccoQui(p, {…})`, mai un `pos` a mano.
- **La strada si conta nel tempo** (`p.strada`, `onMove`): un quinto più del dovuto, con quattro secondi da parte per chi ha la linea piantata. Un client che manda tanti piccoli passi ora corre 1,2 volte quello che deve, non dodici.
- **Quanto è lenta si legge**: `Rete.linea`, il valore di mezzo delle ultime sette misure (un `eco` ogni tre secondi). Sotto la minimappa con «Fotogrammi e linea» (Impostazioni), da sola la scritta «linea lenta» sopra i 250 ms, e dentro ogni
  `/segnala`. Con l'orologio a passo (`PASSO=1`) vale zero.
- **Resta com'è**: il gesto parte quando il server risponde, cioè un giro dopo la pressione. A 40-80 ms non si nota; anticiparlo vorrebbe dire a volte mostrare un colpo che non c'è stato.
