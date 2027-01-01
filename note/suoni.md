# Suoni e musica

Prima `godot/suoni/LEGGIMI.md`: l'elenco dei file, quando suona che cosa, come si aggiunge un brano, gli strumenti e i loro crediti. Qui c'è il perché e
quello che si è imparato. **Nessuno ha mai ascoltato niente**: nel container si misura e si guarda lo spettro, il giudizio è dell'autore.

## Chi fa che cosa
- `godot/script/suoni.gd` (autoload `Suoni`) suona i file: `suona` un colpo dell'interfaccia, `musica` e `fondo` in dissolvenza incrociata ("" spegne),
  `momento` qualche secondo di musica per un fatto; **nel mondo** `qui(nome, punto, dB, tono, peso)` e `addosso(nome, dB, tono)`. Canali `Musica`,
  `Ambiente`, `Effetti` (con dentro `Mondo`), coi cursori nelle impostazioni.
- `godot/script/suoni_lotta.gd` (`gioco.lotta`) decide **che cosa si sente combattendo**: gesti, colpi, tecniche, Supreme, auree, Risvegli, boss.
- `godot/script/suoni_creature.gd` (`gioco.creature`) tutto il resto che si muove: le voci dei mostri e dei boss, i passi, gli zoccoli, gli oggetti.
- `godot/script/regia_musicale.gd` decide **quale** musica e **quando si tace**; `ambiente_sonoro.gd` i fondi e i versi per zona, ora, tempo e Prova.
- `tools/suoni/`: `sintesi.py` (strumenti calcolati, riverbero, livelli), `tema.py` e `soglia.py` (l'accesso), `mondo.py` (fondi e versi),
  `orchestra.py` (la notazione, gli strumenti campionati, il missaggio), `brani.py` e `brani_lontani.py` (le partiture), `materia.py` e `lotta.py` (il
  combattimento), `creature.py` con `creature.json` (le voci trovate) e `cerca_voci.py` (chi le trova), `genera.py`, `controlla.py`, `orecchio.py` (a che
  cosa somiglia un suono), `ricette.py` (quanto è forte ogni tecnica nel gioco).
- `varco.ogg` culmina a 2,2 s come il volo di `soglia.gd`: se cambia l'uno va cambiato l'altro (`CULMINE` in `tools/suoni/soglia.py`).

## Il combattimento
- **Quattro strati**: il gesto (l'arma nell'aria), l'arma che arriva, la materia di chi la prende (`MATERIA`: metallo, pietra, legno, spirito, molle), lo
  schianto dei critici. Sopra, la ricetta della tecnica.
- **Tutto è contato dal culmine**, non dall'inizio del file: le tabelle dicono «il fulmine si sente a 0,20 s», `CULMINE` sa che in quel file lo schianto
  sta a tanto, e `_metti` fa partire il suono prima (o da metà, se non c'è tempo). Cambiando un file si rimisura il suo culmine.
- **Si sente quando si vede.** Il server decide il colpo nell'istante in cui si preme; il client aspetta che l'arma arrivi: `A_SEGNO` di `personaggio.gd` per
  gli attacchi normali (misurato sulle ossa: quando la mano va più veloce), `ARRIVO` per le tecniche, il volo per frecce e luce. Aspettano insieme
  numero, scintille, sobbalzo, suono, e anche la caduta di chi muore (`Entita.cadi`). Il contatore dei danni no: conta subito.
- **I ruoli contano più dei gusti**: un colpo base che copre un finale confonde. `ricette.py` rifà fuori dal gioco quello che si sente e lo confronta col
  ruolo (attacco normale −20,5 LUFS, base −16,5, medio e mosse −15, finale −13,5, Risveglio −13, Suprema −11 con tutto il contorno); `--correggi` pareggia.
- **Vicino e lontano**: quello di chi gioca è «addosso» o pieno fino a 13 m; gli altri 7 dB sotto e nel punto dove sono; le Supreme e i boss si sentono
  da lontano. L'orecchio sta sul personaggio, non sulla visuale. Con un branco addosso, dei colpi dello stesso istante si sentono i primi tre.
- **Posti contati**: 26 voci nel mondo e 12 addosso; se finiscono cede la meno importante e più vecchia. Un limitatore sul canale generale tiene le punte;
  la musica si abbassa fino a 4 dB sotto i colpi forti. Nelle Prove c'è l'eco della stanza (`ECHI`).

## Le creature, i passi, gli oggetti
- **La voce sta sotto ai colpi**: -22 LUFS chi attacca, -20 chi muore (un colpo base è a -16,5); i boss -15…-17. Più taglia (`scale`), più grave.
- **In un branco non gridano tutti**: al più tre voci in un secondo e mezzo; chi ha gridato tace da uno e mezzo a tre secondi; attaccando si grida una
  volta su due (una su cinque se il colpo è per un altro). Dieci lupi presi dalla stessa tecnica cadono in tre gridi, ognuno un poco più piano.
- **Si è accorto di te**: il server non lo dice. Il client lo capisce da solo: un mostro che vaga va piano, chi ci ha visto ci viene addosso di corsa.
- **La morte suona quando la figura cade** (`Entita._giu`), non quando arriva il pacchetto. Nello stesso punto c'era un difetto: per i mostri il server
  manda «morto = 0» con vita 0, `aggiorna` li rialzava subito e la caduta non partiva mai.
- **I boss**: `mcast` è l'inizio di un lancio, `warn` la zona (un avviso ogni tanto, non uno per cerchio), la furia arriva col messaggio `boss`, che però
  c'è solo per chi ha meccaniche: per il Custode Insonne la si legge dalla vita (`FURIA_SOTTO`).
- **I passi li detta l'animazione** (`Falcata`): si guarda l'osso di ogni piede e il rumore cade quando si posa, a qualunque andatura; in sella vale per le
  quattro zampe. Il terreno è quello dipinto (`suolo`: il materiale che pesa di più in `Dati.pesi_a/b`, o in `TerraLontana.pesi_di` nelle mappe lontane),
  poi i ponti, la quota dell'acqua e, nelle Prove, il motivo del pavimento.
- **Gli oggetti** si deducono dalla borsa che cambia (`_su_inv`): una pozione in meno a bottega chiusa è una pozione bevuta.

## Le voci
Nessuna raccolta libera ha lupi e orsi, e una gola tutta calcolata sembra un giocattolo. Quello che funziona:
- **Una registrazione vera d'altro genere, riletta a velocità che cambia** (`verso` in `materia.py`): un corvo diventa lupo, rana o scimmia; un rutto un
  cinghiale; una frenata d'auto una tigre, un orso, un gemito. Le combinazioni le trova `cerca_voci.py` per mutazioni, giudicandole con l'orecchio.
- **Chi non ha gola è fatto a strati** (pietra, spiriti, lanterne): quattro o sei registrazioni una sull'altra, scelte allo stesso modo. Un colosso di
  pietra è un orso letto a sei decimi dentro lo scricchiolio dei massi. Le armi stregate sono una campanella a metà velocità: a strati parevano spari.
- **Letture fortunate**: tuono = un fiume in piena a un quarto della velocità · incudine = una campanella (`perc_bell`) a un quarto · gufo = una cuíca (il
  tamburo che si strofina) a metà, senza niente sopra i 700 Hz · un cancello = il vibraslap avanti e indietro, come un verricello · **il vento = il
  fruscio di un disco** (`vinyl_hiss`) fra un settimo e metà della velocità: cinque tappeti (`_tappeto` in `mondo.py`), e la folata passa dall'uno all'altro.
  Il rumore calcolato e filtrato restava un'esplosione comunque lo si filtrasse.
- **Il fuoco** è calcolato: la fiamma è un rumore sotto i 40 Hz spremuto (`tanh`) finché si spezza, il sibilo va a sbuffi, gli schiocchi sono trenta al
  secondo e vengono a grappoli. Con pochi schiocchi e un soffio continuo era un temporale.
- **L'ululato** è l'unica gola calcolata: quasi tutto nelle prime due armoniche, sale in due gradini, resta fermo e scivola. Con più armoniche era una sirena.
- **Le voci che parlano** (`tools/suoni/selva.py`, gli incontri della Selva) sono una gola calcolata anche loro: gli impulsi della glottide e cinque risonanze che si spostano sillaba per sillaba, con le sillabe vere della frase.
  Il riconoscitore le chiama «Speech» quasi tutte; dentro la canna cava (un tubo chiuso da una parte: restano le armoniche dispari) «Chant», «Horn». Le parole non si capiscono sempre: per questo la frase è anche scritta,
  nel punto da cui viene. *Uno* è la più debole: le vocali tenute sulla stessa nota diventano uno strumento. **Vanno ascoltate**: è la cosa di cui si sa meno in tutto il gioco.
- **Prima di calcolare un suono si prova a rileggerne uno che c'è già, ad altra velocità** (`tools/suoni/confine.py`). Cinque archi che si tendono, calcolati, al riconoscitore sembravano maiali; un obelisco colpito, letto un terzo più veloce, cigola («Squeak», «Creak»). Il coccio che batte è un
  coccio che cade, letto a un terzo della velocità, due volte: «Heart sounds» al 74%, al 98% un solo colpo. Coi tonfi calcolati era una tastiera. Si cerca a caso fra cinquecento ricette in quaranta secondi, e vince quella che `orecchio.py` chiama col nome giusto.
- **Una voce dentro un vaso**: la gola di sempre, una risonanza bassa (172 Hz) e la parete che la rimanda un centesimo di secondo dopo. Con due risonanze più strette non parlavano più: cantavano. Il laccio coi campanelli a colpi regolari era un telefono: ogni campanello suona quando gli capita.
- **I passi si giudicano in fila**, a secco (chiave `fila` della ricetta): uno solo non sembra niente, e con un filo di riverbero cinque diventano musica.
  Per zoccoli e passi sulla pietra una ricetta sola con semi diversi: cinque note diverse suonano una melodia. Pietra = terra un poco più chiara.
- Il riconoscitore non ha categorie per scimmie, incudini, stoffa, sorsi: lì valgono «animale», «clangore», «strofinio» e i numeri.
- Un suono si giudica **alla sua velocità**: 44,1 kHz (`materia.py`) letti come 32 (`mondo.py`) fanno trovare numeri buoni per un altro suono.

## Fare suoni senza sentirli
- **L'orecchio artificiale** (`orecchio.py`, la prima volta `--prepara`): un riconoscitore di 521 categorie dice a che cosa somiglia un suono. Non dice se è
  bello, ma trova quelli sbagliati: il primo colpo era una grancassa elettronica, il ferro un campanaccio, il ciclone uno scacciapensieri. Ogni ricetta
  dichiara che cosa deve sembrare; `--attesi` le controlla tutte. Di molti suoni si fanno dodici **prese** e si tiene la migliore (`lotta.py --prese NOME`).
- **Che cosa rende credibile un suono**, trovato provando a migliaia:
  colpo = rumore largo che scende da 290 a 110 Hz in 50 ms, con sopra 40 ms di rumore medio (una nota che scivola è un tamburo elettronico) ·
  ferro = una ventina di toni irregolari e fitti, tutti sopra i 900 Hz, 0,6-0,9 s (pochi e larghi = campanaccio) · legno = 220-400 Hz, corpo forte ·
  pietra = uno sparo grave più ghiaia a grumi (granelli contati = macchina per scrivere) · ruggito = parte da 150 Hz e **sale** del doppio, ruvido, poco fiato ·
  fuoco = più di un secondo, centrato a 530 Hz, tanto scoppiettio · elettricità = 0,15-0,2 s, che trema a 45 Hz · vetro = 35-70 schegge da tre toni stonati
  (un tono per scheggia = gocce d'acqua) · gong = un piatto letto a tre volte più piano · vento = centrato a 200-250 Hz, largo un'ottava e mezza, asciutto,
  senza campanelle nemmeno 27 dB sotto · acido = 2,5-7,8 kHz a grana fine, più di un secondo e mezzo.
- **Le versioni dello stesso suono devono essere forti uguali**: `finisci` le porta tutte alla stessa forza sul 0,4 s più forte. A parità di volume, i suoni
  con le punte alte restavano 4 dB sotto agli altri.
- I file mono il gioco li manda interi in tutte e due le casse: contano 3 dB in più di quello che misura `controlla.py`; `ricette.py` ne tiene conto.
- **I fondi del mondo rifatti con l'orecchio** (prima → adesso): `pioggia` (un ruscello → pioggia 86: sotto c'è una pioggia vera, `_tappeto`), `grilli` (uccelli →
  grilli 89: la voce di un grillo è un filo di rumore largo cento hertz, mai una nota pura, che trema 26 volte al secondo), `goccia` (un sonar → un «plop» 92: poco
  eco, la nota quasi niente), `fornace` (un temporale → fuoco 34: sono gli schiocchi fitti a dire che brucia, non il rombo), `sotterraneo` (solo rumore → vento 55)
  e `incudine` (un fuoco d'artificio → acciaio battuto 85; si chiamava `martello`, come quello della lotta: due suoni con lo stesso nome si coprono).

## La musica del mondo (prima parte: villaggi, terre aperte, boss, momenti)
- **Voci dei luoghi** (Blocco 30): un nodo nel gruppo `voci_luogo` con `voce`, `raggio` e `forza` (`Arrivi._voce`) accende un fondo ad anello attorno a sé. `canto` (Selva: frasi di
  flauto piene d'aria su re-la-mi, le note comuni al brano del giorno e a quello della notte), `ossa` (Distesa: le folate di `vento`, due fischi cavi, i teli che sbattono), `loti` (Lago:
  ciotole sfiorate e gocce). Per l'orecchio: `ossa` vento 57, `loti` ciotola 17 (e musica 52), `canto` musica 85, cioè uno strumento a fiato; il primo tentativo, sinusoidi soffiate a
  147 Hz, sembrava la sirena di una nave.
  `canne` (la radura della Madre, 31 dicembre): sei canne grosse chiuse in fondo, cioè solo armoniche dispari; col vento forte saltano alla dodicesima. La prima stesura era un accordo d'organo, tenuto: una canna suonata dal vento **respira**,
  perciò ognuna va e viene di 25-30 dB con una folata sua, e quello che non canta è soffio. Sopra, le frasi di flauto del Cantore e i flauti appesi che si urtano. La voce sale quando la Madre sta per destarsi (`RaduraCanne._process`).
- **Tutto nasce da `la re fa~mi`**, il motivo della soglia: tre note che salgono e una che ricade senza arrivare a casa. Si resta in re minore
  pentatonico (il villaggio di giorno è in fa maggiore, le stesse note), e solo la vittoria su un boss arriva davvero sul re. E, dal 31 dicembre, il finale del «No».
- **Il silenzio fa parte della regia**: un brano si sente una volta, poi 75-150 secondi di vento e passi. Una musica che non smette mai dopo mezz'ora
  non si sente più. Quando viene notte si lascia finire il brano che c'è; cambiando posto invece sfuma.
- **I boss**: vale per chiunque abbia `boss` in `MOBS`, vivo e già ferito, entro 48 m. Non ci si appoggia ai messaggi `boss` del server, che arrivano
  solo per chi ha meccaniche: `custode_insonne` e `generale` ne restano fuori.
- **I momenti** hanno un ordine d'importanza (`MOMENTI` in `suoni.gd`): boss caduto, missione finita e livello arrivano spesso nello stesso istante.

## La musica del mondo (seconda parte: mappe lontane, Prove, Arena)
Le partiture sono in `brani_lontani.py`; in testa c'è **la cosa sola che ogni posto fa al motivo**, ed è l'idea da cui è nato tutto il resto (passo,
scala, strumenti). Un brano nuovo parte da lì, non da un elenco di strumenti.
- **La notte è la stessa musica vista da un'altra parte**, non un brano nuovo: la Selva una quarta sotto con lo shakuhachi e il clarinetto basso; il
  freddo della Distesa raddrizza il motivo che il caldo storceva; la corte delle Vestigia balla con un passo che manca; nel Lago canta il riflesso.
- **Nelle Vestigia non c'è un mi**, di giorno in tutto il brano tranne una volta (la voce, alla battuta 30), di notte mai: se ci si rimette mano, si
  controlla (è la nota che chiude il motivo, il trono vuoto). **Nel Lago** melodia e riflesso sono esatti attorno al sol4: si cambiano insieme.
- **Le Prove spingono senza stancare**: anelli di 2'08"-2'17" con dentro cinque o sei stanze diverse (una sempre quasi vuota) e nessuna battuta
  uguale a un'altra. In dieci minuti di Prova un anello si sente quattro o cinque volte: è la varietà dentro, non la lunghezza, che lo regge.
- **Il boss di una Prova** ha il brano dei boss, più svelto e con sotto l'orologio di legno della Cripta (`boss_prova`): è lo stesso giuramento, ma
  il tempo corre. Un brano intero per ogni boss non serve finché non si è sentito questo.
- **Nelle Prove non c'è silenzio**, perché corre il tempo; all'Arena sì, se si resta soli. Volumi: luoghi −3 dB, Prove e Arena −1,5, boss 0.
- **Il fondo delle Prove copriva la musica**, e dai file non si vedeva: registrando il gioco (`nastro`), i passi nel basso della Cripta stavano 8 dB
  sotto il suo brusio, nato quando laggiù la musica non c'era. Finché suona, brusio e fornace scendono di 12 dB (`CON_MUSICA` in
  `ambiente_sonoro.gd`) e tornano quando tace. Nel mondo aperto la pioggia piena stava 9 dB sopra la musica: mentre suona un brano scende di 7 (`PIOGGIA_CON_MUSICA`).

## Scrivere musica senza sentirla
- **Prima i conti, poi il suono**: battute che tornano e note che si pestano i piedi (`attriti`) si trovano leggendo la partitura, in un secondo;
  suonare un brano costa un minuto o due.
- **La melodia coperta** è il difetto più comune, e a guardare i volumi non si vede: coi corni 8 dB sotto l'ostinazione il brano del boss era giusto
  sulla carta e muto nella melodia (53% del tempo). `in_evidenza` lo dice; si abbassa chi accompagna mentre qualcuno canta (`curva=fa_posto`), non il contrario.
- **Corde pizzicate**: se ogni corda suona finché muore, l'accordo di prima stona su quello dopo. `arpeggio` le smorza al cambio d'accordo.
- **Archi**: a certe note arrivano mezzo secondo dopo. `calibra` anticipa ogni nota del suo ritardo, e negli `INSIEMI` ognuna la prende la sezione più svelta.
- **Note ribattute**: sullo stesso canale MIDI la fine della prima spegne la seconda; una parte gira su otto canali.
- **Il margine non è il volume**: quello che `in_evidenza` scrive accanto alla percentuale vale nella banda dove la melodia esce meglio; +25 dB vuol
  dire che ha un registro tutto suo, non che copre gli altri. Misurata contro tutto il resto insieme, nei nostri brani la melodia sta fra −9 e +3 dB.
- **Il segno del posto si controlla a parte**: `in_evidenza` guarda chi canta, non chi batte. Nella Forgia le incudini sparivano appena entravano tutti;
  ora crescono col pieno. Un colpo breve si misura nei suoi primi 50 millesimi: sulla media della battuta sembra sempre muto.
- **La forma si legge dalla forza di ogni battuta**: se la tempesta non esce dalla carovana, o l'anello sale una volta sola e resta lì, sulla partitura
  sembrava giusto. `Brano(forma=…)` muove tutti insieme; `curva` una parte sola.
- **Trappole della notazione**: la durata va prima dell'articolazione (`sol1:.5/a`); `ritmo` ha il passo di mezzo battito (sedicesimi: `passo=.25`);
  `blocchi` della raccolta ha una nota sola (do4), per i legni intonati c'è `legnetti`; lo shenai della raccolta è un clacson: l'ancia è la nostra.
- **La lunghezza conta**: con un numero di campioni qualunque le trasformate vanno dieci volte più piano. Ai brani ci pensa `Brano` allungando la coda;
  a un anello no: gli si sceglie il passo (la Forgia va a 236,25 perché duri 128 secondi esatti).
- **I momenti durano poco**: i primi erano da 13-17 secondi e coprivano quello che succedeva dopo. Da 5 a 10 bastano, con la coda che sfuma da sé.

## Provarla nel gioco
- Senza disegnare, in due minuti: `CIECO=1 tools/banco/ingresso.sh 4100 cartella "…;mondo;gioco /tp fenice;gioco attendi 7;gioco musica;…"`. La voce
  `musica` scrive che cosa suona, il momento, il luogo, il boss e il silenzio che resta; `musica ora` salta il silenzio. Aiutano `/ora 23 ferma`,
  `/spawn generale 1 6`, `/uccidi`, `/vita 0`, `/tp`. Il boss di una Prova va colpito davvero (`bersaglio`, `attacca`): a chi non combatte la vita
  torna piena in un attimo, e per la regia non è in lotta.
- `suoni 1` scrive nel registro ogni suono di colpi e tecniche, con istante, volume e distanza: così si trova una tecnica muta o in ritardo.
  `nastro NOME` … `nastro` salva in `NOME.wav` quello che il gioco manda alle casse, anche senza disegnare; con `SCHEDA=1` il tempo è esatto. Ci si
  misura anche la musica: allineato il file al registrato, quello che avanza sono i fondi e i colpi (e la giunta di un anello: esatta al campione).
- Un filmato del gioco vero col suo suono: `PASSO=1 FILM=1 FPS=24 tools/banco/gioco.sh 4100 Kaede cartella "…;ripresa lotta 400;…"` (server con `PASSO=1`).

## I suoni dei morti (26 dicembre)
`tools/suoni/morte.py` (si lancia dentro Blender, che scrive gli ogg) → `godot/suoni/lotta/`: falce che passa e che entra, catena, ossa che volano e si rompono, terra che si apre, teschio che urla, sangue che torna, gabbia, più aura, Risveglio e
Suprema delle due classi. Le tabelle sono in `suoni_lotta.gd`. **Nessuno li ha ancora ascoltati.**

## I suoni delle Vie (26 dicembre)
Le tecniche nuove non hanno file nuovi: in `suoni_lotta.gd` sono ricette fatte coi suoni che c'erano (tuono, pietra, ossa, sangue, catena), a tempi e altezze loro. **Nessuno le ha ancora ascoltate.**

## Il finale (31 dicembre)
- **Le musiche** sono in `brani_finale.py`. `tegata`, lo scontro, è **la melodia del villaggio di giorno** (quella del livello 1) con un passo che zoppica (tre, tre e due) e accordi che non le vogliono bene; nel mezzo, dieci secondi
  di koto da solo, com'era a casa. `finale_no`: il motivo sale e ricade come sempre, poi il coro dei «No», un silenzio con una nota sola, e alla nona battuta **arriva sul re**. `finale_si`: lo stesso motivo nelle voci basse, che
  non arriva; in fondo tre campane, e una quarta sotto. Durano quanto le scene di `finale.gd`: se si allunga una battuta si guarda anche la musica.
- **I suoni** (`tools/suoni/tegata.py`, gli attrezzi sono quelli di `esattori.py` e non serve più Blender per scriverli): lo strappo, il sigillo, la pagina, la lama lunga venti metri, il colpo di ogni «No», il fuoco, la domanda detta di
  fiato, l'arrivo. La carta è fatta di fibre che si spezzano una per una (`fibre`).
- **La gola del gigante** (`voce`: impulsi a un'altezza che cambia, passati per le forme di una bocca che si muove): `urlo` parte da una voce sola, si spacca in quattro gole e finisce in carta strappata; `conta_1/2/3` sono «uno», «due», «tre» sottovoce,
  vicini all'orecchio, con la stessa parola un'ottava sotto; `risucchio` è un respiro che sale per un secondo e due e si ferma di colpo **quando comincia a tirare**; poi `morso` (legni che si chiudono), `occhi` (si è voltato) e `battito`, il cuore dal terzo
  atto, che accelera con la sua vita che cala. Prima di allungarne uno si guardano i tempi in `server/finale.js`: ogni suono ha un istante da rispettare (`_suona_fra`).
- **Chi tiene la musica**: durante la domanda e le due scene la regia tace (`RegiaMusicale.zitta`) e comanda `finale.gd`.
- Misurati (−18,0…−18,5 LUFS, come i boss; giunta dell'anello di `tegata` 0,59). **Nessuno li ha ancora ascoltati.**
