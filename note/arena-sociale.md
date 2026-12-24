# Arena, imprese, scambio, deposito, amici, tasti

## Arena e imprese
- **Arena: stagione settimanale** (`db.data.arena`: `sett`, `cl`, `campioni`, `storico`): 10 punti a uccisione (+2 a
  uccisione in serie fino a +10, +5 se si spezza una serie ≥3, −2 alla caduta, 2 punti contro chi ha 10 livelli in meno,
  zero dalla 3ª uccisione della stessa vittima in 10 min). Gli stessi punti diventano **onore** (`ch.onore`), da spendere
  dall'Araldo (`NEGOZIO_ONORE`: titoli, essenze, gemme, Sigillo dell'Ascensione, tael). A fine settimana i primi tre
  ricevono onore e tael, il primo il titolo «Campione della Settimana» per la settimana dopo.
- **Il campo** (rifatto): sta nel cuore di un loto di pietra, con petali, gradinate, bracieri, tamburi e gong; com'è fatto e come si tocca è in `note/mondo.md` («L'Arena del Loto Cremisi, rifatta»). Le
  misure di gioco sono quelle di prima (58 m, quattro porte, nicchie a 67 m). A ogni «ha abbattuto» (`arena_k`) `viaggi.gd` chiama `ArenaLoto.onda()`: la luce corre dal centro al bordo e sale nei petali.
  (`/vita 0` non basta a vederla: serve un avversario che abbatta davvero.) Chi arriva a una porta, o ci rinasce, guarda il campo: `_su_arrivo` in `viaggi.gd` gli mette la visuale alle spalle.
- **Imprese e titoli** (`IMPRESE`, `TITOLI`; `ch.imp`, `ch.impFatte`, `ch.titoli`, `ch.titolo`): boss abbattuti, Forgia,
  sigillo +8/+15 in tempo, 25/100 abbattuti nell'arena. Il titolo scelto va nelle info (`ti`) e compare sopra il nome.
  Tasto **J**: imprese, titoli e calendario dei boss. Comando `/titolo [id]`.
- GM: `/boss` (elenco), `/boss id` (compare ora), `/boss id qui|via|tra minuti|vita 0.6|furia`, `/boss vita 0.5` (boss
  con meccaniche più vicino, anche nella Forgia), `/onore n`, `/stagione [chiudi|punti n]`, `/impresa id`.
  Variabile d'ambiente `GM_EXTRA=a,b` (solo prove con più bot) in `server/index.js`.
- Client: `rete.gd` legge fino a 4 MB a fotogramma (prima 64 KB: a pochi fotogrammi al secondo, vicino a un boss, i
  messaggi arrivavano con minuti di ritardo); il riquadro della Prova mostra il nome del boss (`bossName` in `dg`).
  Copione: `imprese`, `esci_prova`, `spendi vit N`, `prova open forgia`. Foto: boss con fasi e lanci, zone, mappa, premi,
  imprese, finestra del Custode, Forgia (sale, Yan con corazza e mantici), Araldo.
- **Non verificati**: Forgia giocata da un gruppo vero e il suo tempo, aspetto dei boss (modelli esistenti riscalati e
  tinti: servono figure proprie), annunci e premi con molti giocatori, chiusura della stagione a cavallo della mezzanotte
  di lunedì col server acceso a lungo, client nel browser (non mostra nulla di tutto questo).

## Comodità sociali: scambio, deposito, amici, tasti (fatto)
Richiesta dell'autore: le comodità di un gruppo di amici. Server in `server/sociale.js` (modulo installato su World come
`mappe.js`/`missioni.js`; dati in `shared/sociale.js`), client Godot in `godot/script/sociale.gd`, `tasti.gd`, `pannello_tasti.gd`.
Il client nel browser non ne sa nulla.
- **Scambio** (`{t:'scambio', a:...}`: `chiedi` id|n, `rispondi` ok, `offri` i n, `togli` k, `tael` n, `conferma` v, `annulla`; il
  server manda `richiesta`, `stato` con le due colonne e `fine`). Come evita i duplicati: l'oggetto offerto LASCIA la borsa e va nel
  «pegno» `ch.escrow = { o: [{ it, slot }], tael }` (tael compresi); torna indietro solo se lo scambio si annulla (casella d'origine,
  se non c'è posto cade a terra solo per lui). Lo scambio riuscito (`scambioEsegui`) è una funzione sincrona che controlla lo spazio
  di entrambi (`entrano`) e sposta i pegni: un oggetto sta sempre in un solo posto, quindi spostare/usare/buttare/vendere la casella
  offerta non fa nulla. La conferma vale per la versione `v` dell'offerta e ogni modifica la azzera per tutti e due. Si annulla da
  solo se uno muore, entra in una Prova o nell'Arena, si allontana oltre 16 m (richiesta entro 10 m) o esce; il pegno è salvato col
  personaggio e al login (`socialeEntra`) torna nella borsa. Borsa piena: non si conclude, resta aperto. Massimo 8 oggetti per parte.
- **Deposito**: PNG `magazziniere` (Cassiere Zhou, in ogni villaggio accanto allo Scrivano, `VILLAGE_LAYOUT.npcs`), `acc.deposito` =
  48 caselle per ACCOUNT (condiviso fra i personaggi). Messaggi `{t:'dep', a: metti|prendi|sposta|ordina, npc, i, s, n}` → `dep`/`stato`.
  Client: caselle `Finestre.Casella` (sottoclasse `Sociale.CasellaS`), trascinamento (anche tra le caselle del deposito; sopra una
  casella occupata si scambiano di posto), clic destro (deposita dall'inventario aperto, ritira dal deposito), quantità per le pile.
- **Amici**: `acc.amici` = nomi di personaggi (per account, massimo 50). `{t:'amico', a: aggiungi|rimuovi}` e `{t:'amici'}` → `amici`
  (in linea, livello, classe, zona; fuori linea: ultimo livello) aggiornata a ogni entrata/uscita e ogni 4 s a finestra aperta;
  `amico_on` + riga di sistema quando un amico entra. Sussurri: `/s nome testo`, `/r testo` (e `@nome` di prima); nomi cliccabili in
  chat (menu: Sussurra, Invita nel gruppo, Scambia, Amici), «Scambia» e «Amico» nel riquadro del bersaglio, tasto **F** (finestra Amici),
  anche `/amico nome`, `/amici`, `/scambia nome`.
- **Tasti personalizzabili** (l'autore: «anche personalizzazione dei tasti»; la prima versione aveva un tasto solo per
  azione, senza combinazioni né mouse): `Tasti` (`tasti.gd`). Ogni azione di `AZIONI` ha **due comandi** (principale e
  alternativo); un comando è un intero: codice fisico del tasto | `MAIUSC` | `CTRL` | `ALT`, oppure `TOPO` | indice del
  tasto del mouse (centrale 3, laterali 8 e 9). `codici(id)`, `azione_evento(ev)` (prima il comando esatto, poi lo stesso
  tasto senza modificatori: W cammina anche con Maiusc premuto), `comando_evento(ev)`, `premuto(id)`, `assegna(id, posto,
  comando)` (il comando viene tolto all'azione che lo aveva e ne restituisce l'id), `togli`, `senza_tasto()`,
  `nome_tasto` («Maiusc+1», «Mouse 4») e `nome_breve` («M-1», «C-Q», «Ms4»: barra rapida). Fissi solo Esc, tasto
  sinistro, destro e rotella; frecce, F1, F11 e Invio del tastierino sono alternativi predefiniti che si possono cambiare.
  Azioni aggiunte: `autocorsa` (X o tasto centrale: `gioco.autocorsa`, si ferma con avanti/indietro, Esc o un clic),
  `bersaglio_prec` (Maiusc+Tab), `attacca` (T), `imprese` (J, prima fisso), `schermo_intero` (F11), inventario anche su B.
  `gioco._azione(az)` esegue le azioni da tastiera e dal mouse. Salvataggio in `impostazioni.cfg`, sezione `tasti`:
  `id = [principale, alternativo]` (il vecchio formato con un intero si legge ancora; comandi doppi si tolgono al
  caricamento). Pagina «Personalizza i tasti» (`PannelloTasti`: due caselle per azione; clic, poi il comando; Esc annulla,
  Backspace o clic destro svuotano; avvisa delle azioni rimaste senza tasto), da Impostazioni e dal menu Esc. I testi
  hanno segnaposto `{azione}` e si registrano con `Tasti.registra(controllo, modello)`.
  Copione: `premi codice [maiusc] [ctrl] [alt]` e `mouse indice` mandano un evento vero (`Input.parse_input_event`),
  `sociale cattura azione [posto]`, `sociale ripristina_tasti`, `sociale tasto azione codice [posto]`.
  Visto a schermo con eventi simulati: cattura di Maiusc+1, Ctrl+G e Mouse 4, inventario aperto col tasto laterale, corsa
  automatica, «M-1» sulla barra. **Non verificato**: tastiera e mouse veri, layout non QWERTY, browser.
- **Extra**: «Ordina» nell'inventario (`{t:'ordina'}`: raggruppa le pile, ordina per tipo/livello/nome/rarità; anche il deposito),
  «Vendi comuni» nel negozio (`{t:'vendi_comuni', npc}`: equipaggiamento bianco senza potenziamenti né gemme e trofei «Si vende ai
  mercanti»; non tocca materiali del fabbro, pozioni, gemme), Maiusc+clic su un oggetto dell'inventario lo mostra in chat (`[[3]]` →
  `⟦json⟧` allegato dal server, nel client «[Nome]» colorato con la descrizione al passaggio del mouse).
- Prove: `node tools/prove/sociale.mjs [porta]` (71 verifiche: scambio riuscito/annullato/rifiutato, doppia offerta, spostare-usare-
  buttare con lo scambio aperto, tael, conferma vecchia, conferme azzerate, disconnessione a metà, troppo lontani, borsa piena, limite di
  8 oggetti, deposito fra due personaggi dello stesso account e da lontano, deposito pieno, amici, sussurri, `/r`, ordinamento, vendita,
  oggetti in chat, salvataggio e conservazione delle quantità nel database). Copione Godot: `sociale apri amici|tasti|deposito`,
  `sociale scambia nome`, `sociale offri i [n]`, `sociale tael n`, `sociale conferma`, `sociale aspetta_scambio`, `sociale deposita i`,
  `sociale tasto azione codice`… (vedi `Sociale.copione`).
- **Non verificato**: trascinamento col mouse vero (il copione non muove il puntatore), clic sui nomi in chat e passaggio del mouse sugli
  oggetti collegati, pagina «Tasti…» con la tastiera vera, tasti con layout non QWERTY, scambio tra due client Godot veri.
