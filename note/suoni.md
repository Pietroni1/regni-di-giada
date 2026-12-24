# Suoni e musica

Prima `godot/suoni/LEGGIMI.md`: l'elenco dei file, quando suona che cosa, come si aggiunge un brano, gli strumenti e i loro crediti. Qui c'è il perché e
quello che si è imparato. **Nessuno ha mai ascoltato niente**: nel container si misura e si guarda lo spettro, il giudizio è dell'autore.

## Chi fa che cosa
- `godot/script/suoni.gd` (autoload `Suoni`) suona i file: `suona` un colpo dell'interfaccia, `musica` e `fondo` in dissolvenza incrociata ("" spegne),
  `momento` qualche secondo di musica per un fatto; **nel mondo** `qui(nome, punto, dB, tono, peso)` e `addosso(nome, dB, tono)`. Canali `Musica`,
  `Ambiente`, `Effetti` (con dentro `Mondo`), coi cursori nelle impostazioni.
- `godot/script/suoni_lotta.gd` (`gioco.lotta`) decide **che cosa si sente combattendo**: gesti, colpi, tecniche, Supreme, auree, Risvegli, boss.
- `godot/script/regia_musicale.gd` decide **quale** musica e **quando si tace**; `ambiente_sonoro.gd` i fondi e i versi per zona, ora, tempo e Prova.
- `tools/suoni/`: `sintesi.py` (strumenti calcolati, riverbero, livelli), `tema.py` e `soglia.py` (l'accesso), `mondo.py` (fondi e versi),
  `orchestra.py` (la notazione, gli strumenti campionati, il missaggio), `brani.py` e `brani_lontani.py` (le partiture), `materia.py` e `lotta.py` (il combattimento),
  `genera.py`, `controlla.py`, `orecchio.py` (a che cosa somiglia un suono), `ricette.py` (quanto è forte ogni tecnica nel gioco).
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
- Suoni vecchi che l'orecchio **non** riconosce, da rifare: `lupo` (una sirena), `gufo` (un theremin), `vento` (un'esplosione), `fuoco` (un temporale).

## La musica del mondo (prima parte: villaggi, terre aperte, boss, momenti)
- **Tutto nasce da `la re fa~mi`**, il motivo della soglia: tre note che salgono e una che ricade senza arrivare a casa. Si resta in re minore
  pentatonico (il villaggio di giorno è in fa maggiore, le stesse note), e solo la vittoria su un boss arriva davvero sul re.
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
- Un filmato del gioco vero col suo suono: `FILM=1 FPS=20 tools/banco/gioco.sh 4100 Kaede cartella "…;ripresa lotta 400;…"`.
