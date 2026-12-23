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
  `orchestra.py` (la notazione, gli strumenti campionati, il missaggio), `brani.py` (le partiture), `materia.py` e `lotta.py` (il combattimento),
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

## Scrivere musica senza sentirla
- **Prima i conti, poi il suono**: battute che tornano e note che si pestano i piedi (`attriti`) si trovano leggendo la partitura, in un secondo;
  suonare un brano costa due o tre minuti.
- **La melodia coperta** è il difetto più comune, e a guardare i volumi non si vede: coi corni 8 dB sotto l'ostinazione il brano del boss era giusto
  sulla carta e muto nella melodia (53% del tempo). `in_evidenza` lo dice; si abbassa chi accompagna mentre qualcuno canta (`curva=fa_posto`), non il contrario.
- **Corde pizzicate**: se ogni corda suona finché muore, l'accordo di prima stona su quello dopo. `arpeggio` le smorza al cambio d'accordo.
- **Archi**: a certe note arrivano mezzo secondo dopo. `calibra` anticipa ogni nota del suo ritardo, e negli `INSIEMI` ognuna la prende la sezione più svelta.
- **Note ribattute**: sullo stesso canale MIDI la fine della prima spegne la seconda; una parte gira su otto canali.
- **I momenti durano poco**: i primi erano da 13-17 secondi e coprivano quello che succedeva dopo. Da 5 a 10 bastano, con la coda che sfuma da sé.

## Provarla nel gioco
- Senza disegnare, in due minuti: `CIECO=1 tools/banco/ingresso.sh 4100 cartella "…;mondo;gioco /tp fenice;gioco attendi 7;gioco musica;…"`. La voce
  `musica` scrive che cosa suona, il momento, il luogo, il boss e il silenzio che resta; `musica ora` salta il silenzio. Aiutano `/ora 23 ferma`,
  `/spawn generale 1 6`, `/uccidi`, `/vita 0`, `/tp`.
- `suoni 1` scrive nel registro ogni suono di colpi e tecniche, con istante, volume e distanza: così si trova una tecnica muta o in ritardo.
  `nastro NOME` … `nastro` salva in `NOME.wav` quello che il gioco manda alle casse, anche senza disegnare; con `SCHEDA=1` il tempo è esatto.
- Un filmato del gioco vero col suo suono: `FILM=1 FPS=20 tools/banco/gioco.sh 4100 Kaede cartella "…;ripresa lotta 400;…"`.
