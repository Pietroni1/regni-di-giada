# Suoni e musiche

Tutto ciò che sta qui è **originale**: melodie, armonie e arrangiamenti sono nostri, e i file li calcolano gli script di `tools/suoni/`
(Python con numpy, più `ffmpeg` per scrivere gli Ogg Vorbis). Il tema della soglia e i suoni dell'interfaccia non usano niente di terzi; le
**musiche del mondo** suonano anche strumenti campionati di una raccolta libera, i **suoni del combattimento e delle creature** e quasi tutti i
fondi del mondo mescolano a quelli calcolati anche registrazioni libere (vedi «Strumenti e registrazioni» in fondo). Non si ritoccano i file a mano: si
cambia lo script e si rigenera. Stesso codice, stesso file: i numeri casuali hanno il seme preso dal nome.

```
python3 tools/suoni/genera.py                         i suoni e il tema della soglia (circa un minuto e mezzo)
python3 tools/suoni/genera.py lotta                   i suoni del combattimento (12 secondi)
python3 tools/suoni/genera.py creature                le voci delle creature, i passi, gli oggetti (un minuto)
python3 tools/suoni/genera.py musiche                 le musiche del mondo e i momenti (circa un quarto d'ora)
python3 tools/suoni/genera.py lontane                 solo quelle delle mappe lontane, delle Prove e dell'Arena (una decina di minuti)
python3 tools/suoni/genera.py vento boss              solo questi  (--in CARTELLA per provare altrove)
python3 tools/suoni/controlla.py [nome …] --immagini CARTELLA --intonazione      livelli, picchi, giunte, spettri
python3 tools/suoni/tema.py                           la partitura del tema, nota per nota
python3 tools/suoni/orecchio.py --attesi              a che cosa somigliano lotta, creature e versi del mondo, contro quello che devono essere
python3 tools/suoni/ricette.py                        quanto è forte ogni tecnica nel gioco, contro quanto deve per il suo ruolo
… tools/suoni/cerca_voci.py lince_attacca --come …    cerca la voce di una bestia nuova (due minuti; come si usa sta in testa allo script)
tools/banco/importa.sh                                poi: Godot li deve importare (gli `.import` vanno consegnati)
```

| file | che cos'è | chi lo suona |
|---|---|---|
| `tema_soglia` | la musica dell'accesso, 98 s ad anello: «L'anello spezzato» | `Suoni.musica("tema_soglia")` |
| `villaggio_giorno` `villaggio_notte` | «Tre tetti rossi» (1'54") · «Quando si accendono i lumi» (2'17") | `regia_musicale.gd` |
| `terre_giorno` `terre_notte` | «La via dei tre regni» (2'15") · «Lucciole e vecchie strade» (2'34") | `regia_musicale.gd` |
| `selva_giorno` `selva_notte` | «Mille steli» (2'10") · «Mille steli, al buio» (2'00") | `regia_musicale.gd` |
| `distesa_giorno` `distesa_notte` | «Il vento cancella i passi» (2'26") · «Le stelle non si spostano» (1'58") | `regia_musicale.gd` |
| `vestigia_giorno` `vestigia_notte` | «La nota che manca» (2'13") · «La corte balla ancora» (1'52") | `regia_musicale.gd` |
| `lago_giorno` `lago_notte` | «Come in cielo» (2'17") · «Così in terra» (2'00") | `regia_musicale.gd` |
| `cripta` `forgia` `giardino` | le Prove, ad anello: «I passi di chi non c'è» (2'17") · «Due, due, tre» (2'08") · «La Dama non si posa» (2'17") | `regia_musicale.gd` |
| `arena` | «Senza bandiere», 76 s ad anello | `regia_musicale.gd` |
| `boss` `boss_prova` | «Il giuramento spezzato», 67 s ad anello · la stessa contro il tempo, per i boss delle Prove, 62 s | `regia_musicale.gd` |
| `momento_vittoria` `momento_caduta` `momento_livello` `momento_missione` `momento_luogo` | da 5 a 10 secondi: il boss è caduto · si è caduti · un livello · una missione · un luogo nuovo | `Suoni.momento("momento_…")` |
| `ambiente_soglia` | il lago di notte, 36 s ad anello: acqua sulla pietra, vento, grilli lontani, una campanella | `Suoni.fondo("ambiente_soglia")` |
| `varco` | si attraversa l'anello di luna: 4,7 s, il culmine a **2,2 s** (la durata del volo in `soglia.gd`: se cambia l'uno va cambiato l'altro, `CULMINE` in `tools/suoni/soglia.py`) | `Suoni.suona("varco")` |
| `ui_tocco` `ui_scelta` `ui_conferma` `ui_indietro` `ui_nega` `ui_dado` | il puntatore passa sopra · una voce fra tante · l'azione principale · indietro · non si può · «A caso» | `Suoni.suona("ui_…")` |
| `vento` `pioggia` `grilli` `fuoco` `campanelle` `sotterraneo` `fornace` | i fondi del mondo e delle Prove, 12-26 s ad anello | `ambiente_sonoro.gd` |
| `canto` `ossa` `loti` | le voci degli arrivi: il Cantore della Selva, il vento fra le ossa della Distesa, le ciotole sotto i loti del Lago; 28-32 s ad anello | `ambiente_sonoro.gd` (gruppo `voci_luogo`, vedi `Arrivi._voce`) |
| `goccia` `incudine` `lamento` `gufo` `lupo` `campana` | i versi che arrivano ogni tanto | `ambiente_sonoro.gd` |
| `confine/` `tende` `cuore` `laccio` `posa` `soldato_1..3` `cielo` `capofila` | i tre incontri prima del 30: gli archi che si tendono, il coccio che batte, il laccio coi campanelli (che scatta, che si posa), i soldati d'argilla che parlano da dentro il vaso (`tools/suoni/confine.py`) | `incontri_confine.gd` |
| `selva/` `conta_1..3` `voce_1..5` `eco_1..5` `perso_1..4` `finto_1..2` `grazie` · `fronde` `spacca` | gli incontri della Selva: chi conta fra le canne, la canna viva e quelle che ripetono, chi si è perso, chi finge, chi ringrazia · le canne scosse, la canna che si spacca (`tools/suoni/selva.py`) | `incontri_selva.gd` |

## I suoni del combattimento (`lotta/`, 126 file, 1,8 MB)
Li sceglie `godot/script/suoni_lotta.gd`. Più versioni dello stesso suono hanno un numero in coda (`taglio_1`…`taglio_4`): si chiama
`taglio` e il gioco ne prende una a caso, mai due volte la stessa di fila.

| file | che cosa si sente |
|---|---|
| `fendente` `pugnale` `pugno` `arco` | l'arma nell'aria: spadone, pugnale, pugno o calcio, la corda dell'arco |
| `taglio` `punta` `percossa` `freccia` `luce_colpo` | l'arma che arriva: lama, pugnale, pugno, freccia, luce del Mistico |
| `su_metallo` `su_pietra` `su_legno` `su_spirito` `su_molle` | di che cosa è fatto chi prende il colpo (la carne non aggiunge niente) |
| `critico` `subito` `parata` `scudo_rompe` | lo schianto dei critici · un colpo preso · lo scudo che lo ferma · qualcosa che si spezza |
| `carica` `tuono_colpo` `scossa` `terra` `roccia` `martello` `lama_cade` | Lama: lo scatto, il fulmine e i suoi archi, il suolo che si apre, le spade che cadono |
| `ventaglio` `ombra_lama` `ombra_passo` `esecuzione` `marchio` `marchio_scoppia` `pugnale_pianta` `freccia_potente` `frecce_pioggia` | Ombra |
| `pugno_fuoco` `fiamma` `onda` `bronzo` `vortice` `meditazione` `drago_ruggito` | Monaco |
| `luce_dardo` `raccoglie` `lancia_luce` `raggio` `sigillo` `ciclone` `stelle` `cura` `scudo` | Mistico (`raccoglie` è il lancio: culmina quando il dardo parte) |
| `aura_…` `aura_spenta` `risveglio_…` `suprema_carica` `suprema_…` | uno per classe |
| `veleno` | pronto, non lo usa ancora nessuno |

**Una tecnica nuova** vuole una riga in `TECNICHE` di `suoni_lotta.gd` (che suoni, quando culminano, dove) e una in `ARRIVO` (quando l'arma arriva: lo
stesso istante in cui compaiono numero e scintille). Poi `ricette.py NOME` dice se è forte quanto il suo ruolo, `ricette.py --correggi NOME` la
pareggia. **Un suono nuovo** è una funzione in `tools/suoni/lotta.py`, con che cosa deve sembrare; se il culmine non è all'inizio va in `CULMINE`.

## Le creature, i passi, gli oggetti (`creature/`, 300 file, 3,8 MB)
Li sceglie `godot/script/suoni_creature.gd`: chi grida, quando, quanto forte. Come per la lotta, il numero in coda è la versione.

| file | che cosa si sente |
|---|---|
| `lupo_…` `cinghiale_…` `orso_…` `tigre_…` `scimmia_…` `serpe_…` `fungo_…` `uomo_…` `morto_…` | chi ha una gola: `avvisa` (si accorge di te), `attacca`, `colpito`, `muore`, tre versioni l'uno. `uomo` solo fiati e sforzi, mai parole |
| `pietra_…` `armatura_…` `arma_…` `spirito_…` `lanterna_…` `obelisco_…` | chi non ce l'ha: pietra che striscia, ferro che geme, soffi, vetri (l'obelisco non attacca) |
| `boss_armatura_…` `boss_pietra_…` `boss_spirito_…` `boss_bestia_…` | i boss: `entra`, `lancia` (comincia un lancio), `furia`, `muore`; quale boss usa quale sta in `BOSS` dello script |
| `coccio_…` `bronzo_…` `arenaria_…` | i guerrieri vuoti non gridano, si rompono: `rompe` (il vaso che si apre) e `cade` (i pezzi a terra, uno alla volta) |
| `avviso` · `passo_gigante` | una zona sta per esplodere sotto i piedi · il passo di un boss |
| `passo_erba` `_terra` `_sabbia` `_pietra` `_legno` `_neve` `_acqua` · `zoccolo_terra` `_pietra` `_neve` | cinque per terreno, a tempo con la falcata; in sella un colpo per zampa |
| `moneta` · `bottino_grado0`…`bottino_grado4` | i tael · una cosa raccolta, un file per rarità: più è rara, più corde d'arpa |
| `pozione` `equipaggia_arma` `equipaggia_veste` `viaggio` `porta` | si beve · ci si arma e ci si veste (o ci si spoglia) · si parte e si arriva per magia · il cancello di una Prova |
| `forgia_riesce` `forgia_fallisce` `forgia_rompe` | il responso del fabbro |
| `clic` `errore` `morte` | un pulsantino (il contatore dei danni) · «non si può» · chi gioca cade (il gemito è `uomo_muore`, con la voce di chi cade) |
| `corvo` `tuono` | li suonano `ambiente_sonoro.gd` e `cielo.gd` |

**Un mostro nuovo** parla se il suo `model` è in `VOCE` di `suoni_creature.gd`; se si vede diverso dalla sua famiglia ha una riga in `VOCE_DI`; più è
grosso, più la voce è grave (`scale`). **Un boss** ha una riga in `BOSS`. **Un terreno nuovo**: `SUOLO` (materiali) o `PAVIMENTO` (Prove).
**Una voce nuova**: `cerca_voci.py … --scrivi`, una riga in `VOCI` di `tools/suoni/creature.py`, poi `genera.py`, `orecchio.py --attesi`, `importa.sh`.

## Quando suona che cosa
Lo decide `godot/script/regia_musicale.gd`. Un luogo ha un brano di giorno e uno di notte: si sente **una volta**, poi uno o due minuti di
solo vento e grilli, poi di nuovo. Un boss che combatte entro 48 m porta la sua ad anello, dal primo colpo a quando cade o ci si allontana. I
momenti passano davanti (la musica sotto si abbassa di 15 dB); se due cadono insieme suona il più importante e l'altro aspetta.
Una **Prova** ha il suo anello: parte quando parte il tempo, cede il posto alla musica del boss appena qualcuno lo ferisce, torna se il boss cade
(o ci si allontana) e al Sigillo mancano ancora forze; a Prova compiuta c'è la vittoria, poi si tace. Nell'**Arena** l'anello comincia mettendo
piede sul lastrico e finisce uscendone; dopo due minuti e mezzo senza nessuno da sfidare tace, finché non arriva qualcuno.

## Aggiungere una musica
1. Una funzione in `tools/suoni/brani.py` (villaggi, terre, boss, momenti) o `brani_lontani.py` (mappe lontane, Prove, Arena) che ritorna un
   `Brano`, e il suo nome in `BRANI`: note, strumenti e volumi stanno lì in chiaro; come si scrivono è in testa a `orchestra.py`. Un controllo
   ferma le battute che non tornano.
2. `python3 tools/suoni/genera.py NOME`, `controlla.py NOME`, `tools/banco/importa.sh`.
3. In `regia_musicale.gd` una riga in `BRANI` per un luogo (`"selva": ["selva_giorno", "selva_notte"]`), in `PROVE` per una Prova. Altrove
   `Suoni.musica("NOME")`: passa in dissolvenza incrociata da quella di prima e ricomincia da sola (il ciclo lo mette il codice, non
   l'importazione). `Suoni.musica("")` la spegne; `Suoni.musica("NOME", 3.0, -6.0)` = in 3 secondi, 6 dB più piano. Un nome che non c'è tace
   e lo scrive una volta nel registro.
Va bene anche un `NOME.ogg` fatto altrove, se la licenza lo permette: si mette qui e si chiama per nome.

- **La melodia si deve sentire**: `Brano.canta(('flauto', 5, 12))` dichiara chi la porta e in quali battute, e `orchestra.in_evidenza` misura per
  quanto tempo esce dal resto (almeno due terzi d'ottava sopra tutto). Sotto il 70% l'accompagnamento copre: si abbassa lui
  (`curva`, `eq`), non si alza lei. `orchestra.attriti` trova le note che si pestano i piedi (un semitono insieme, a lungo).
- **Gli strumenti veri attaccano in ritardo** e ogni nota a modo suo, anche di mezzo secondo: `calibra` li misura una volta e li fa partire prima.

- **Anelli esatti**: si compone su una «tela» lunga quanto il giro, dove code, filtri e riverbero che escono dalla fine
  rientrano dall'inizio (`posa`, `filtra(giro=True)`, `convolvi(giro=True)` in `sintesi.py`). `controlla.py` misura la giunta.
- **Livelli**: musica −20 LUFS, picco vero sotto −2 dB; interfaccia sotto la musica; il fondo della soglia −30, che coi
  cursori predefiniti (musica 0,6, ambiente 0,8) resta 8 dB sotto al tema. I fondi e i versi del mondo hanno i livelli dei
  suoni che sostituiscono: i volumi scritti in `ambiente_sonoro.gd` valgono per quelli.
- **Un fondo non deve cantare dove canta la musica**: il lago ha poca voce fra 300 e 700 Hz. Si misura mettendoli insieme,
  non uno per volta: da solo il primo lago era a posto, sotto al tema lo copriva un istante su otto. Per questo il fondo di Cripta e Forgia si
  abbassa di 12 dB finché suona la musica (`CON_MUSICA` in `ambiente_sonoro.gd`).
- **Canali**: `Musica`, `Ambiente`, `Effetti` sotto `Master`, e `Mondo` (colpi e tecniche, con l'eco delle Prove) sotto `Effetti`: li crea
  `suoni.gd`; i cursori sono in Impostazioni.
- 44,1 kHz per musica, varco, combattimento, creature e gufo, 32 kHz il resto: sopra i 14 kHz non hanno nulla.

## Strumenti e registrazioni
Nostri, calcolati (`sintesi.py`): cetra, flauto di bambù, viella, ancia, giada, vetro, tubi di bambù, incudine, tamburone. Campionati: la raccolta **MuseScore General**,
suonata da `fluidsynth` (`apt-get install fluidsynth musescore-general-soundfont-lossless`). La raccolta non sta nel progetto: qui ci sono solo
le nostre musiche. È libera anche per giochi in vendita (MIT, con parti di pubblico dominio e CC0); i crediti da tenere:
MuseScore General © 2018-2021 S. Christian Collins · Fluid (R3) Mono © 2014-2017 Michael Cowgill · Fluid (R3) GM © 2000-2002, 2008 Frank Wen ·
Temple Blocks © 2002 Ethan Winer · Drumline Cymbals © 2016 Michael Schorsch · archi da VSCO 2 Community Edition (CC0, Versilian Studios).

Nei suoni del combattimento e delle creature, oltre a tamburi, piatti, voci e arpa di quella raccolta, ci sono pezzi di registrazioni di
freesound.org di **pubblico dominio** (CC0: nessun obbligo, ma si dice grazie), dal pacchetto di Ubuntu `sonic-pi-samples`: `misc_crow` di
davidworksonline (54973) · `misc_burp` di anas76 (222022) · `perc_bell` di AlaskaRobotics (221515) · `perc_till` di Zott820 (209578) · `perc_swash` di
qubodup (60009) · `perc_snap2` di Peram (158615) · `misc_cineboom` di Northern_Monkey (177242) · `drum_cymbal_pedal` di menegass (100054) · `vinyl_hiss`
di veezay (130393: è il vento) · `ambi_choir` di Exsomniel (207809) · `ambi_glass_rub` di ani_music (198403) · `ambi_haunted_hum` di kaligari (35392) ·
`ambi_lunar_land` di maqsim (172157) · `ambi_swoosh` di Halgrimm (169867) · `ambi_dark_woosh` di EcoDTR (27281) · di hullum `ambi_sauna` (415551),
`perc_door` (415579), `perc_impact1` e `2` (415578, 415581), `glitch_perc1`-`4` (415548, 415555, 415554, 415553), `mehackit_phone3` e `4` (415562,
415563), `mehackit_robot1`, `2` e `4` (415560, 415561, 415567) · `elec_plip` di looppool (13093: è la goccia).

Le voci delle creature e la pioggia nascono anche dagli **effetti della raccolta Fluid R3 GS** (una frenata, una porta, un cane, un fiume, un passo, il cuore…):
licenza MIT, da tenere: Fluid (R3) GS © 2000-2002, 2008 Frank Wen, © 2008 Toby Smithe. I pacchetti servono solo a chi rigenera i suoni:
`apt-get install sonic-pi-samples fluid-soundfont-gs`.

## Il tema
Re minore pentatonico (re fa sol la do) più il **mi**, che la cetra non ha: si ottiene solo tirando la corda del re o
lasciando ricadere quella del fa, ed è la nota della malinconia. Cetra, flauto di bambù, bordone, giada e vetro, un tamburo
lontano; 24 battute fra 54 e 63 battiti al minuto. Il motivo è `la re fa~mi`: la cetra lo propone, il flauto lo riprende più
in alto, poi si rovescia; alla battuta 15 («il giuramento») suonano tutti; dopo, la domanda torna da sola e resta sul
**secondo grado** (mi), senza il re che la chiuderebbe. È il motivo dei Regni e torna in ogni musica: in maggiore al villaggio di giorno,
cullato in tre la sera, richiamo di corni nelle terre, un flauto solo di notte, largo negli ottoni contro i boss. Lontano da casa ogni posto gli
fa una cosa sola: la Selva lo passa di canna in canna, la Distesa lo storce, nelle Vestigia manca l'ultima nota, il Lago lo specchia; nella Cripta è
nei passi, nella Forgia nei martelli, nel Giardino gira e non si posa, nell'Arena se lo gridano tre schiere. Solo la vittoria lo risolve.
