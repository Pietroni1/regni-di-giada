# Verso la beta: che cosa c'è, che cosa manca

Richiesta dell'autore (31 dicembre): «fai una revisione specifica del lavoro fatto, pensiamo a cosa manca per rilasciare una beta». La beta è una decina di amici collegati allo
stesso server per qualche sera. Qui sta l'elenco, tenuto aggiornato: **chi chiude una voce la sposta in fondo**, con la data. Due sessioni lavorano sullo stesso ramo: una al
finale della storia, l'altra a questo elenco.

## Com'è messo il gioco (misurato il 31 dicembre sul ramo `claude/busy-franklin-mkzud0`)
- **Prove automatiche**: 39 suite, circa 2250 verifiche, tutte riuscite. Quelle con la sorte dentro (`gruppo`, `sangue`, `unici`, `luoghi`) sono state rese ferme: rifatte da sei a trentasei volte di fila, anche a macchina carica, non sbagliano più.
- **Client**: i 197 script si leggono, i 200 shader compilano, una partita alla cieca attraverso luoghi, villaggi e boss del mondo esce senza errori di script.
- **Scambi fra giocatori** (mercato, scambio e pegno, deposito, forziere, ricette, fabbro, gemme, travaso) e **riavvio del server**: 324.000 messaggi a caso, metà malfatti, senza un
  oggetto perso, raddoppiato o in due posti; spento bene o ammazzato, al riavvio compratore e venditore stanno sempre nello stesso salvataggio.
- **Non verificato da nessuno**: una scheda video media di qualche anno fa; i suoni e le musiche all'ascolto; persone vere (finora solo bot); Windows per tutto ciò che è nato dopo il 26 dicembre.

## Prima di chiamare gli amici
Quello che, lasciato com'è, rovina una serata di prova.

| che cosa | stato |
|---|---|
| Il server si fermava per tutti se un pezzo sbagliava; cadeva senza salvare né scrivere; nessun limite agli accessi | **chiuso** il 31 (`note/server.md`, «Prima della beta») |
| Nessun modo di dire «qui non va» dal gioco | **chiuso**: `/segnala testo` → `data/segnalazioni.log` |
| Un amico con la copia vecchia del gioco dopo un aggiornamento | **chiuso**: il gioco lo dice alla scelta del personaggio (l'impronta delle regole) |
| Un amico incappa in un errore e non lo dice; un computer lento parte in grafica «Alta» e va a scatti | **chiuso** il 31: errori e fotogrammi arrivano da soli a chi ospita (`npm run serata` il giorno dopo); la grafica scende da sé, solo se serve (`note/leggerezza.md`) |
| Una sola riserva dei salvataggi, vecchia dieci minuti | **chiuso**: una copia al giorno per sette giorni |
| Stampare denaro: sandali smontati e rivenduti a Kin, sacchetti ai livelli bassi, «Vendi i comuni», casata sciolta e rifondata | **chiuso** il 31 (`tools/prove/economia.mjs`, 50 verifiche; `note/mercato.md` e `note/casata.md` in fondo) |
| Comprare e vendere dai forestieri la cosa sbagliata (si andava per posizione nell'elenco) | **chiuso** il 31; da vedere nel gioco vero come compare «Il banco è cambiato» |
| Eliminando un personaggio sparivano incassi, merce al banco e, se era l'ultimo, il forziere della casata | **chiuso** il 31: il server rifiuta finché non sono in salvo; da vedere nella schermata di scelta |
| Chi registrava per primo il nome di `gmAccounts` era Game Master | **chiuso** il 31: quel nome si registra solo dal computer del server (`gmDaFuori` per chi ospita lontano) |
| Un solo messaggio più grande di 8 kB, o una richiesta web con un `%` sbagliato, facevano cadere il server a tutti | **chiuso** il 31 (`note/server.md`, «Il collaudo della tenuta») |
| Tenuta con dieci, venti, quaranta giocatori; messaggi malfatti in ogni stato | **misurato** il 31: dieci giocatori usano l'11% di un processore; 307.000 messaggi rotti senza uno stato impossibile |
| La banda in salita di chi ospita: 25-40 kB/s a giocatore, con 1 Mbit si giocava in tre o quattro | **chiuso** il 31: 1 kB/s a giocatore, dieci stanno in un decimo di quella linea (`note/server.md`, «Il filo stretto»; `tools/prove/banda.sh`) |
| Giocare da un'altra casa: con 120 ms di ritardo si perdeva fino a un quinto dei danni, il server tirava indietro dopo ogni scatto e gli avvisi a terra colpivano chi se ne vedeva già fuori | **chiuso** il 31: a 120 e a 200 ms si gioca come accanto al server (`note/server.md`, «La linea vera»; `tools/prove/linea.mjs`) |
| La prima ora di chi non ha mai visto il gioco, da livello 1: la freccia passava dai muri, la prima caccia mandava da lupi di livello 6, quarantasette errori prima della Via | **chiuso** il 31 (`note/crescita.md`, «La prima ora»; `tools/prove/strada.sh`); da far provare a una persona vera |
| Il finale della storia | **chiuso** il 31 (`note/finale.md`): provato coi bot e fotografato, da far giocare a persone vere |
| L'eseguibile per gli amici (solo il gioco, che si collega al server di chi ospita) | **quando l'autore lo chiede**: `godot/LEGGIMI.md`, «Far giocare gli amici» |

## Si vede, ma non ferma
- **Scolpire**: gli obelischi sono finiti tutti e dieci e i giganti sono nello stile antico (1 gennaio). Il Guardiano delle Porte è ancora una figura importata, ridipinta: una scultura sua, quando ci sarà tempo.
- ~~«Lambda capture … was freed» nel registro del client~~: **chiuso** il 1 gennaio (`note/effetti.md`, in fondo). Erano le frecce delle ali del lampo, che a ogni fotogramma cercavano un nemico già sparito.
- **Versioni leggere delle figure lontane.**
- **Prima del 12 le missioni sono ancora tutte «uccidine dodici»**, e fra il 12 e il 30 gli incontri sono tre (`note/incontri.md`, in fondo altre tre idee). Se a chi prova piacciono, qualcuno in più.

## Decisioni che spettano all'autore
1. ~~A che livello si ferma~~: **deciso il 31 dicembre, al 65**. L'ultimo livello lo dà la campana, in fondo alla storia (`note/crescita.md`).
2. **I nomi delle classi** («Mietitore» e «Negromante» sono provvisori).
3. **Le musiche e i suoni**: nessuno li ha mai ascoltati. Bastano dieci minuti: i tre villaggi, una zona aperta di giorno e di notte, una Prova, un boss, un raid.
4. **«Un tanto a testa»** dai forestieri: a persona (account) o a personaggio. Intanto va per account, che è il solo modo di farlo tenere.

## La sera della prova (per chi ospita)
1. `git pull`, `npm.cmd install`, `npm.cmd run godot:dati`, `npm.cmd start`. La finestra dice se l'account Game Master esiste già: se no, registralo tu per primo, da quel computer.
2. Manda agli amici l'eseguibile di **questa** versione: se ne hanno uno vecchio il gioco glielo dice.
3. Quando tutti hanno l'account: `/registrazioni chiudi`.
4. Di' a tutti: se qualcosa non va, in chat `/segnala` e due parole.
   Al finale, se un amico è rimasto zitto per sbaglio davanti a Tegata (chi tace acconsente, ed è per sempre): `/risposta annulla Nome` gliela ridà.
5. Il giorno dopo: `npm.cmd run serata`. In ordine: che cosa hanno scritto, gli errori in cui è incappato il gioco di ognuno (anche se non l'hanno detto), quanti fotogrammi faceva ogni computer. Per i particolari `data/segnalazioni.log`
   e `data/server.log`; `db.json.giorno-…` se serve tornare a ieri. Di' agli amici che errori e fotogrammi ti arrivano da soli: si spegne nelle Impostazioni.
6. Su una scheda lenta: Impostazioni, qualità bassa; e F8 non serve toccarlo.

## Chiuso
- 1 gennaio: **il pacchetto «gioca da solo» per Windows mandato all'autore** (392 MB, versione `249e9cc`). Prima si sono premuti in automatico tutti i pulsanti di «Prova tutto» e impugnate tutte e diciassette le armi leggendarie, sul
  pacchetto esportato e non sul progetto: zero errori di script. Ne erano usciti quattro: il Monte che Cammina che riempiva il registro, le frecce del lampo, i segni dei nomi fuori schermo, la barra del boss che seguiva chi se n'era già andato.
  **Mai aperto su un Windows vero** dopo il 25 dicembre: è la prima cosa che l'autore ci dirà.
- 31 dicembre: pozioni, gemme, materiali, lanterne del bottino e caselle della borsa nello stile antico (erano lisci e lucidi, con cornici fluorescenti); i quattro trofei dei raid degli Esattori hanno una forma loro, prima erano sacchetti (`note/stile-antico.md`, `note/effetti.md`).
- 31 dicembre: nella Selva le chiome dei bambù coprivano la lotta: la visuale ci sta dentro, e di quattro lupi attorno se ne vedeva uno. Adesso le foglie si aprono sopra chi combatte e sopra il nemico scelto (`note/mondo.md`, «Le chiome da vicino»). E la Selva, il punto più caro del gioco, ha un quarto dei triangoli (`note/leggerezza.md`).
- 31 dicembre: la Madre delle Canne ha un posto suo, la Radura delle Canne Cantanti (`note/mondo.md`): prima nasceva fra i bambù e non la si vedeva intera. Le canne attorno cantano, e più forte nei cinque minuti prima che arrivi: **la voce non l'ha ancora ascoltata nessuno**.
- 31 dicembre: il velo quadrato che di giorno stava attorno a ogni avviso dei boss, e il rettangolo dietro ogni fiamma (`note/effetti.md`, «I bordi dritti»).
- 31 dicembre: chi manda tanti piccoli passi (un client modificato) non corre più dodici volte più veloce: la strada si conta nel tempo (`note/server.md`, «La linea vera»).
- 31 dicembre: salire dal 42 al 65. Misurato (`tools/sim/crescita.mjs`): c'erano tre ore di fila senza niente di nuovo, e solo mostri da contare. Adesso undici incontri (`note/incontri.md`), i Segreti del 50 e quello ritrovato
  al 60 (`note/segreti.md`), l'ultimo livello alla campana, e fino in fondo undici ore e mezza invece di quasi quindici (`note/crescita.md`). **Nessuno li ha giocati con le mani**: solo i bot.
- 31 dicembre: gli scatti. Il fotogramma lungo a ogni balzo dell'Ombra, alla prima Suprema e alla prima aura (fino a 89 ms) erano le figure che nascevano tutte insieme: ora nascono un poco per volta, e le specie della mappa si preparano dietro il velo (`note/leggerezza.md`, «Gli scatti»).
- 31 dicembre: le sei mappe dipinte e il velo di caricamento nello stile antico (erano rimasti verdi, azzurri e blu notte); nella creazione il volto non finisce più dietro la barra del nome.
- 31 dicembre: i villaggi rifatti nello stile antico («non mi piace lo stile del villaggio»): la Rocca dei Bambù dentro la carcassa di una bestia, il Borgo delle Braci sotto la fenice di ferro, l'Approdo delle Nebbie fatto coi resti di una flotta, il Borgo dell'Aurora attorno alla lanterna gigante (`note/mondo.md`, «I villaggi a mattoni»).
- 31 dicembre: i sei luoghi scolpiti (Tempio, Santuario, Torre, Giardino della Fonte, Passerella, Bivacco) uniti al ramo nello stile antico.
- 31 dicembre: la tenuta del server (`tools/prove/tenuta.mjs`, 35 verifiche).
- 31 dicembre: recuperati dal lavoro del 25 tre giganti (Colosso, Dormiente, Madre delle Canne), le sale della Prova del Giardino e quattro obelischi fini.
- 31 dicembre: il finale della storia (`tools/prove/finale.mjs`, 78 verifiche): sei missioni, Tegata, due risposte, la campana. Lo stesso giorno lo scontro è stato rifatto (cinque atti, molto più duro e più
  spaventoso; `note/finale.md`): coi bot un gruppo che sbaglia una mossa su quattro ci mette da uno a quattro tentativi. **È la cosa da far provare per prima ai più bravi**: se è troppo, `hp` di `esa_tegata` in `shared/incursioni.js`. Le musiche nuove, come le altre, non le ha ascoltate nessuno.
