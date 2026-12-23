# Suoni e musica

Prima `godot/suoni/LEGGIMI.md`: l'elenco dei file, quando suona che cosa, come si aggiunge un brano, gli strumenti e i loro crediti. Qui c'è il perché e
quello che si è imparato. **Nessuno ha mai ascoltato niente**: nel container si misura e si guarda lo spettro, il giudizio è dell'autore.

## Chi fa che cosa
- `godot/script/suoni.gd` (autoload `Suoni`) suona i file: `suona` un colpo, `musica` e `fondo` in dissolvenza incrociata ("" spegne), `momento`
  qualche secondo di musica per un fatto. Canali `Musica`, `Ambiente`, `Effetti`, coi cursori nelle impostazioni. Gli effetti di
  combattimento li calcola ancora lui all'avvio.
- `godot/script/regia_musicale.gd` decide **quale** musica e **quando si tace**; `ambiente_sonoro.gd` i fondi e i versi per zona, ora, tempo e Prova.
- `tools/suoni/`: `sintesi.py` (strumenti calcolati, riverbero, livelli), `tema.py` e `soglia.py` (l'accesso), `mondo.py` (fondi e versi),
  `orchestra.py` (la notazione, gli strumenti campionati, il missaggio), `brani.py` (le partiture), `genera.py`, `controlla.py`.
- `varco.ogg` culmina a 2,2 s come il volo di `soglia.gd`: se cambia l'uno va cambiato l'altro (`CULMINE` in `tools/suoni/soglia.py`).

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
- Un filmato del gioco vero col suo suono: `FILM=1 FPS=20 tools/banco/gioco.sh 4100 Kaede cartella "…;ripresa lotta 400;…"`.
