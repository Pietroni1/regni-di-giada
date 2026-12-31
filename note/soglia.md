# La soglia dei Regni: accesso, scelta, creazione, caricamento

Le schermate prima del gioco. In fondo c'è il riassunto del Blocco 17. Suoni e musica: `note/suoni.md`.

## Chi fa che cosa
- `principale.gd` tiene il collegamento e passa da una schermata all'altra.
- `soglia.gd` (`Soglia`) = visuale e figure: `POSE` (porta, schiera, figura, volto), `posa(nome)`, `margini(sinistra, destra)` (la figura
  sta nel posto che i pannelli lasciano libero), `schiera(personaggi)`, `modella(info)` (rifà la figura solo se cambia ciò che lo
  richiede), `aspetto(info)`, `varca()`. Sta a x = 3000 e non ha niente del mondo. All'accesso si vede di spalle l'ultimo personaggio
  giocato (`Impostazioni.ultimo`).
- `soglia_luogo.gd` (`SogliaLuogo`) = il posto. Da fuori si usano solo `ambiente()`, `regno(id)`, `soffio(pos, colore)`, `varco(t)`, `segui(cam)`.
- `accesso.gd` (`Accesso`): solo pannelli, parla coi segnali; `schermata` dice quale c'è. `creazione.gd` (`Creazione`): sei schede (Regno,
  Classe, Volto, Capelli, Pelle, Segni), a destra la presentazione, sotto «Come sarai» (gli abiti ai livelli alti, «Vedi un colpo», tre
  inquadrature) e il nome controllato mentre si scrive. Tutto si usa anche da tastiera (Tab, frecce, Invio, Esc).
- `ritratti.gd` disegna le miniature con la figura vera (una scenetta fuori campo). `stile.gd` (`Stile`) = tavolozza, tema e pezzi pronti
  dell'interfaccia: in testa al file c'è come si usa. `emblemi.gd` = emblemi e pulsanti disegnati. Titoli col carattere Amarante (OFL,
  `font/titoli.woff2`).
- `velo.gd` (`Velo`): il caricamento, con la luna che si riempie a ogni passo e i consigli. Dal 31 dicembre è nello stile antico, lo stesso cielo dell'accesso: rosso e nero, fumo a falde, braci che salgono, luna rossa; la giada
  spenta è pietra vecchia e si accende dove arriva la luce. Si guarda a quadretti di due o tre punti dello schermo, con 24 toni: perciò `px` si calcola, non si prende da `fwidth`.

## Il luogo
Una terrazza sul lago di notte, l'anello di pietra e giada dei tre regni (spezzato in cima) con la luna enorme dentro, tre pagode sui
pinnacoli, cascate, lanterne che salgono, glicini, bracieri; stendardi, sigillo a terra e pagoda prendono il colore del regno scelto.
- Strati di visibilità: 1 figure e luci vere; 2 `RIFLESSA`, disegnato due volte (shader senza luci vere, niente geometria sotto il pelo
  dell'acqua a −0,55); 4 `VICINA`; 8 `RAMO`, non toccato dai bracieri; 16 `TELO`, lo sfondo sfocato dietro al volto (la sfocatura del
  motore vuole la profondità, che nel container vale zero).
- Sei luci vere, una con le ombre; quelle di posa cambiano col campo visivo (`_luci_vive`). Il chiarore delle lanterne sulla passerella
  è finto (`lumi` in `soglia_pietra`). Nella schiera chi è scelto fa un passo avanti ed entra nella luce calda dei bracieri, gli altri
  restano in quella della luna.
- La figura della creazione si inquadra dalla sua altezza vera, aureola e bastone compresi (`_cima`, `_inquadra`), nella fascia che la barra
  del nome lascia libera (`FASCIA`). Il soggetto sta al centro di ciò che i pannelli lasciano: `volta` dice quanta parte di quello
  spostamento si fa girando la visuale (all'accesso così la testa dell'eroe resta dentro la luna) e quanta spostandola di lato.
- Ogni figura della schiera ha il suo livello di resa, cioè la sua luce (`SogliaLuogo.POSTI`); chi aspetta sta in `RIPOSO`.
- I ritrattini della creazione sono busti presi dalla figura vera, con la testa di tre quarti; quelli degli abiti si fermano al petto.
- **Da vicino l'occhio segue la testa vera** (`_testa_giu` in `soglia.gd`): dopo un gesto la figura resta qualche secondo in guardia, con la testa bassa, e il volto finiva dietro la barra del nome. Nella scheda «Volto» la guardia
  finisce col gesto. Vale solo da vicino: a figura intera l'inquadratura è quella di sempre.
- Volo nell'anello (2,2 s, come il culmine di `varco.ogg`): la luce è un fronte che parte dalla luna (`sommerge` in
  `soglia_comune.gdshaderinc`). Un materiale nuovo oltre la terrazza va aggiunto agli elenchi di `varco()`, sennò resta scuro nella luce.
- **Da sapere**: in uno shader Godot un parametro di funzione con lo stesso nome di un uniform del file che include viene letto come
  l'uniform, senza errori. La curva ACES di Godot schiarisce di circa 1,8 volte: i colori della notte si scrivono molto bassi. Davanti
  alla luna chiara l'MSAA non basta: i contorni li liscia `soglia_passata`, dopo la curva dei toni.
- Peso col riflesso (disegni / triangoli): porta 158 / 371 mila, scelta con quattro figure 340 / 509 mila.

## Il caricamento
- Il mondo si costruisce **a passi** (`Mondo.costruisci`, `Edifici`, `Luoghi`, `Scenografia` cedono il fotogramma): la finestra non si blocca.
- **Mai caricare modelli in un altro filo** (`ResourceLoader.load_threaded_request`): in Godot 4.4.1 un `.glb` che arriva in un altro filo crea
  lì i suoi materiali, e l'elenco dei materiali di uno shader non ha blocchi (`MaterialStorage::material_set_shader`). Con due file insieme,
  o uno solo mentre il gioco costruisce il mondo, all'avvio il gioco **crollava (segnale 11) o restava fermo per sempre, circa una volta
  su tre**. Ora `Personaggio.prepara(nomi)` li mette in fila e ogni `arrivati()` ne carica uno nel filo principale, col velo che si
  ridisegna fra l'uno e l'altro. Il taglio degli atlanti del terreno in `WorkerThreadPool` va bene: tocca solo `Image`.
- Dal menu Esc «Cambia personaggio» (messaggio `scelta`): si esce dal mondo e non dall'account. Server spento, caduto alla scelta,
  nell'anello o nel mondo: si torna all'accesso con l'account scritto e la ragione detta in chiaro. Chi entra con lo stesso account da
  un'altra parte scalza il primo, che lo viene a sapere (il motivo viaggia nella chiusura del collegamento, `ws.close(4000, testo)`:
  mandato come messaggio si perdeva).

## Dalla soglia al mondo e ritorno
- `principale.gd`: `stato` = `soglia` | `andata` | `mondo` | `ritorno` (`_vai_nel_mondo`, `_torna_alla_soglia`). Chi li deve fermare scrive il
  motivo in `_caduta`; il messaggio `play` parte solo quando il mondo è pronto (prima i vicini e i colpi arrivavano a un mondo a metà).
- `Mondo.costruisci()` scorre i passi di `_passi()` (nome, funzione, testo per il velo, peso in millisecondi): ogni 12 ms un
  `await respira(quota)`, che torna `false` se si è annullato (allora ci si ferma lì). I passi che mostrano materiali mai visti stanno in
  `NUOVI`. Un pezzo nuovo del gioco va in `Gioco._passi()`; ciò che `Gioco` cambia fuori da sé si rimette a posto in `_exit_tree`.
- Il velo prende l'aria del posto dove si va (`Velo.aria(nome)`, `velo_luoghi.gdshaderinc`): pagode e monti per i borghi, bambù per la
  Selva, dune, rovine, specchio d'acqua, neve… Un luogo nuovo = una voce in `Velo.POSTI` (id del luogo o della mappa → sagoma, tinta) e, se
  serve una sagoma nuova, il suo disegno in `velo_luoghi`. Per vederlo da solo, leggero: `scena.sh soglia nome --schermata=velo --velo=0.7 "--copione=dove Selva dei Mille Steli;attendi 1.2;foto selva"`.
- `Velo`: `mostra(subito, dalla_luna)` → segnale `chiuso`, `dove(nome)`, `avanza(0-1, testo)` (non torna mai indietro), `daccapo()`, `togli()`.
- Chiudere dicendo perché: dal server `ws.close(4000, testo)` → `Rete.motivo`; dal client `Rete.chiudi()` (non manda il segnale `chiusa`).
- Tempi nel container (senza scheda video, contano i rapporti; prima → dopo): nascita del gioco 6,7 → 2,2 s la prima volta e 1,7 le altre,
  mondo 4,8 → 1,9 s, blocco più lungo 6,7 → 0,2 s. La prima volta che compaiono gli abitanti il velo resta al 97% per 7-9 secondi: è la
  scheda finta che prepara i materiali, **su un PC vero non è misurato**.
- **Da sapere** (GDScript): `return funzione_che_aspetta()` senza `await` è un errore; un `Tween` su `shader_parameter/x` vuole che il
  parametro sia già stato scritto una volta.

## I testi
- `shared/presentazioni.js` → `Dati.gioco.PRESENTAZIONI`: motto, classi, Vie, regni, schede, 40 consigli (due utili e uno di sapore a giro).
  I consigli dicono regole vere: se cambia la regola si cambia anche il consiglio. Il nome della classe non compare nei suoi testi (i nomi
  nuovi li darà l'autore).
- Storia introdotta qui, **da confermare con l'autore**: il braciere della Fenice arde dal giorno del giuramento; il solco del re levigato
  via dalla stele della Tigre; l'ultima lettera del Drago tornata chiusa e bagnata; tre copie del giuramento mai confrontate.
- **Tasti nei testi del server**: `sys`, `err`, `dialog`, `mis*`, `sblocchi`, `notice` portano i tasti come segnaposto (`{abilita}`,
  `{cavalcatura}`, `{suprema}`: gli id di `Tasti.AZIONI`) e li scrive il client (`Rete._scrivi_tasti`). Mai più lettere fisse nei testi di
  `shared/` e `server/`. **Maschile e femminile**: `oa(p)` in `server/world.js` dà la desinenza («è entrat${oa(p)}»); i mostri donna hanno
  `fem: true`.

## Finestre nuove nello stile
- `Stile.tema()` al primo `Control` della finestra; un solo pulsante «Grande» (verde) per schermata. Nell'`_input` di chi apre le finestre
  `Stile.guarda(ev, get_viewport())`: il contorno verde dei comandi compare solo a chi usa i tasti.
- Amarante (`Stile.titoli()`) solo dai 18 punti in su; niente testi sotto i 15.
- Suoni: `ui_tocco` al passaggio, `ui_scelta` sui pulsanti, `ui_conferma` per l'azione principale, `ui_indietro`, `ui_nega`, `ui_dado`.
  `Stile.pulsante` li mette da sé; su un comando fatto a mano `Stile.sonoro(b)`.
- I copioni premono i comandi per nome: metadato `nome` sul comando. Dall'esterno `Accesso.apri_scheda(nome)` e `Accesso.schermata`.
- **Da sapere**: un'etichetta che va a capo e finisce coi puntini ha altezza minima quasi zero (le va data); un `PanelContainer` fuori da un
  contenitore vuole `reset_size()` quando cambia il contenuto; una finestrella deve togliere il fuoco ai comandi che ha sotto
  (`Accesso._fermi`), sennò Tab e frecce ci escono.

## Prove
- Le schermate senza disegnare niente e senza server: `tools/prove/accesso.sh` (`tools/prove/accesso.gd`, 118 verifiche in mezzo minuto:
  segnali, tastiera, errori, suoni, volumi, bozza della creazione anche se il server cade mentre il personaggio nasce, indirizzi).
- Il server durante uscite, rientri e cadute: `node tools/prove/ingresso.mjs` (69 verifiche, vedi `note/server.md`).
- Senza server: `tools/banco/scena.sh soglia NOME --schermata=porta|scelta|creazione …` (argomenti in testa a `prova_soglia.gd`);
  `--copione="scelta 1;attendi 1;premi nuovo;scheda volto;foto x"` (le foto in `$BANCO/foto/NOME/`); filmati con l'audio: `tools/banco/gira.sh soglia NOME …`.
- Nel gioco vero, gli stessi passi: `--ingresso="aspetta porta;scrivi 0 nome;scrivi 1 parola;premi entra;aspetta scelta;…"`
  (`copione_soglia.gd`, `tools/banco/ingresso.sh`), più quelli di `_passo_del_giro` in `principale.gd`: `entra Nome`, `clicca`,
  `finche andata 0.4` (o `soglia`, `ritorno`), `mondo`, `cambia_personaggio`, `avviso` (stampa il messaggio a schermo), `conta nome`
  (nodi, orfani, ascoltatori: alla soglia devono restare 5 ascoltatori e 0 orfani). `--tempi=1` stampa quanto dura ogni passo.
- Cadute del server: `CIECO=1 tools/banco/cadute.sh porta nome "…;segna spegni;…"` (senza disegnare, un minuto o due).

## Il Blocco 17 in breve
Richiesta dell'autore: «vai con accesso e creazione del personaggio» (nel questionario: «accesso e creazione con sfondo e
luci nello stile», «volto a scelta del giocatore»). I particolari stanno in `note/soglia.md` (schermate, luogo,
caricamento, testi), `note/aspetto.md` (volti, capelli, capi visti da vicino) e `note/server.md` (salvataggi, collegamento,
rientri): **leggerli prima di toccare quei file**.
- **La soglia dei Regni** (`soglia.gd` visuale e figure, `soglia_luogo.gd` il posto): terrazza su un lago di notte, l'anello
  spezzato dei tre regni con la luna dentro, pagode, glicini, bracieri. Accesso → scelta (fino a quattro personaggi in
  piedi, coi loro abiti veri) → creazione in sei schede (`accesso.gd`, `creazione.gd`, `ritratti.gd`) → volo nell'anello →
  caricamento (`velo.gd`). Dal menu Esc «Cambia personaggio».
- **Stile dell'interfaccia** in `stile.gd`: tavolozza, tema, cornici, pulsanti, campi, schede (in testa al file c'è come si
  usa). Le finestre nuove partono da lì; quelle in gioco sono ancora del prototipo (prossimo blocco).
- **Aspetto** (`shared/aspetto.js`, `asp` nel personaggio; client `aspetto.gd`): 9 acconciature, 13 tinte, 8 pelli, 9 occhi, 6
  barbe, 9 segni, 6 trucchi, 12 lineamenti. Alle tabelle si aggiunge sempre **in coda** (nei salvataggi ci sono gli indici).
  Gli altri ti vedono come sei; i PNG hanno ognuno il suo volto. L'aspetto si ritocca quando si vuole dalla scelta.
- **Capi visti da vicino** (`completi.py`): pietre tagliate col castone, colletto aperto del Mistico, sciarpa dell'Ombra, stola,
  gambesone, cordoncini e grani lisci, chioma e maschera rifatte. Anteprima senza GPU in 10 s: `tools/blender/anteprima_capi.py`.
  Ogni ricostruzione dei corpi mandata su GitHub pesa 50 MB nella storia: mandarla solo quando è quella buona.
- **Colore dei regni**: `hex` è quello degli emblemi, `stoffa` (dove c'è) quello di mantelli e drappi: `Dati.stoffa_regno(id)`.
- **Il server regge** (nato dal collaudo): un salvataggio che non riesce o un messaggio malfatto non lo fanno più cadere, c'è una
  copia di riserva dei salvataggi, chi perde la rete esce dopo un minuto, le ricariche non si azzerano uscendo e rientrando, gli
  oggetti di uno scambio interrotto non cadono più a terra. L'indirizzo si scrive come viene (`http://…`, senza porta, con percorso).
- **Mai caricare modelli in un altro filo** (`load_threaded_request`): Godot 4.4.1 crollava o restava fermo all'avvio, circa una
  volta su tre. Il mondo si costruisce a passi nel filo principale (`Mondo.costruisci`, `Personaggio.prepara`/`arrivati`).
- **Testi del server**: i tasti sono segnaposto `{azione}` (li scrive il client), mai lettere fisse; `oa(p)` dà «entrato/entrata».
- **Nebbia** (`tenebra.gd`): col tempo «nebbia» non si vedeva nemmeno il proprio personaggio. Le tre nebbie hanno ognuna un
  tetto, attorno a chi gioca i banchi si aprono (`qui` in `nebbia_bassa`) e di giorno sono color perla.
- **Avvisi dei boss del mondo** solo a chi è a meno di 10 livelli dal boss, o oltre (`annunciaBossMondo`): prima chi comincia ne leggeva una
  quindicina all'ora. Gli altri li trovano nelle Imprese e sulla mappa. Dal 31 dicembre chi li ha superati di oltre sedici livelli ha la riga in chat, e «torna a dormire» è una riga per tutti: a chi sta in cima ne
  arrivavano una ventina a giro.
- **Suoni e musica**: tema «L'anello spezzato», lago di notte, varco, suoni dei pulsanti; tutto in `note/suoni.md`.
- **Banco**: una fila sola a gettoni di memoria (`posto <GB>` in `comune.sh`: i comandi della sessione hanno un tetto comune di 13
  GB e oltre vengono chiusi tutti). Dopo **ogni** ritocco: `sintassi.sh [script.gd …]` (4 s) per gli script, `shader.sh [nome …]`
  (5-10 s) per gli shader, che `--headless` non compila. `importa.sh` = importazione di Godot, aspetta le foto in corso;
  `gira.sh` = filmati con l'audio; `ingresso.sh` = le schermate nel gioco vero; `CASA=cartella` tiene separate le impostazioni.
- Prove: `tools/prove/accesso.sh` (118 verifiche sulle schermate, senza disegnare e senza server), `node tools/prove/ingresso.mjs`
  (69: uscite, rientri, salvataggi, rete), `node tools/prove/aspetto.mjs` (68).
- **Non verificati**: Windows, un PC con la scheda video, tastiera e mouse veri, i suoni all'ascolto, una rete che cade davvero.
