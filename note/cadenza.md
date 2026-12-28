# La Cadenza e i varchi

Richiesta dell'autore (28 dicembre): «rendiamo il gameplay dopaminico ma punitivo se non eseguito bene, se fatto bene deve essere veloce e fluido se no può essere impacciato.
Come possiamo renderlo unico come gioco?». E, vista la prima versione: «**non mi piace la idea delle note a schermo ma il ritmo ha senso e mi piace, le spell premiano determinate
interazioni piuttosto che altre**».

Due regole, uguali per tutte le classi:
1. **Quando**: la prossima tecnica si preme quando il colpo arriva. A tempo parte subito, legata a quella di prima; troppo presto, il colpo dopo inciampa; tardi, è come si giocava prima.
2. **Quale**: ogni tecnica premia una situazione più delle altre, il suo **varco**. Quando c'è il suo tasto si accende, e presa a tempo vale di più.

Perché così: l'autore ha bocciato schivata, sequenze obbligate di tasti, barre da caricare e il ritmo «spammoso». Qui non c'è un ordine da imparare: si ascolta il ritmo e si guarda il
nemico. Le tecniche e la barra sono quelle di prima, e chi vuole andare con calma gioca come ieri. **A schermo niente note, righi o partiture**: bocciati. Il ritmo si vede nel mondo e
sui tasti, e si sente.

## Il ritmo (`shared/cadenza.js`: numeri e funzioni pure, le stesse per server, client e bot)

| giudizio | quando si è premuto, rispetto all'arrivo del colpo | che cosa succede |
|---|---|---|
| `p` preciso | da 60 ms prima a 75 dopo | come sotto, +2 tacche di Slancio, critico +12 punti, più Occasioni |
| `t` a tempo | da 130 ms prima a 210 dopo (prima: al più il 36% del tempo del colpo) | la tecnica parte appena il corpo è libero: 880 ms → 775 → 711 con lo Slancio pieno; gesto fino a 1,35 volte più svelto; Cadenza +1, +1 tacca |
| `q` quasi | un soffio prima (90 ms) | perdonato una volta se si era a tempo: tempo globale intero, niente perso |
| `l` tardi | dopo | tempo globale intero, niente guadagnato e niente perso |
| `x` presto | prima ancora, o lo stesso tasto ribattuto tre volte (`ripete`) | **inciampo**: +320 ms oltre il tempo globale, il colpo dopo all'85%, Cadenza a zero, −3 tacche |
| `h` botta | un colpo grosso (le zone annunciate a terra) preso in pieno | **barcolla** 650 ms, Cadenza e Slancio a zero. Chi è saldo no: scudo che assorbe tutto, Baluardo, pelle di pietra o di bronzo |
| `c` contrattempo | l'Interruzione negli ultimi 450 ms del lancio nemico | il colpo gli torna addosso (2,6 volte l'attacco, critico), Postura −45%, stordito 1,2 s in più, Slancio pieno, Cadenza +2 e due fili, +2 punti, ricarica dimezzata. Vale anche se il colpo lo uccide |

- **La serie e la chiusa**: ogni tecnica a tempo tende un filo di luce attorno al nemico, due se è un colpo base nel suo varco. Il finale a tempo li **chiude**: +5% a filo (al più cinque)
  e +5% se è preciso. Il finale la finisce comunque. (Nel codice la serie si chiama `frase`: la Serie, nel gioco, è quella delle uccisioni.)
- **Lo Slancio** (le cinque tacche) lo guadagna solo chi va a tempo; i colpi a segno lo tengono acceso. Dà rapidità, risorsa e il passo più corto.
- **La Cadenza** (×N, accanto alla testa di chi gioca) è quante tecniche a tempo di fila; il primato resta nel personaggio (`ch.cadenza`). Vive 3,8 s senza colpi a tempo, e fra un branco e
  l'altro finché dura la Serie.
- **Lo scatto da fermi è già una battuta** (`battutaScatto`): la prima tecnica si preme quando il piede tocca terra. Chi preme in volo parte all'arrivo e non inciampa.
- Nei colpi a più ondate il momento è l'ultima ondata, e premere durante le altre è sempre «quasi». Nei lanci del Mistico il momento è la fine del lancio.
- Non ci si scalda nell'aria: a vuoto (`battuta.preso` falso) non si guadagnano né Cadenza né tacche. In sella la Cadenza non c'è.
- Tecnica premuta da lontano (ci si avvicina e parte da sé): `c` = −1, non si giudica.

## I varchi (`VARCHI` in `shared/cadenza.js`, campo `premia` delle tecniche in `shared/data.js`)

| situazione | come si riconosce | chi la premia |
|---|---|---|
| `carica` il nemico carica un colpo | zampe d'argento, barra arancione | Squarcio · Freccia Perforante · Dardo di Luce |
| `scoperto` stordito o squilibrato | dopo un'interruzione, un contrattempo, la Postura a zero | Affondo dell'Ira, Lama del Tuono · Danza delle Lame · Pugno di Ferro, Onda di Chi · Lancia di Luce, Giudizio del Cielo |
| `arrivo` entro 1,5 s da uno scatto addosso | lo si è appena fatto | Fendente · Ventaglio · Calcio della Gru |
| `rivalsa` entro 3 s da un colpo grosso preso, anche fermato dallo scudo (almeno l'8% della vita, o una zona a terra) | si è appena presa una botta | Martello della Montagna · Raffica |
| `ferito` sotto il 35% di vita | la barra | Esecuzione, Morso della Vipera |
| `mucchio` tre nemici entro 5 m | si contano | Pioggia di Frecce · Vortice Interiore · Sfera Celeste |
| `spalle` | si è dietro | Colpo Rapido (il Marchio in più ce l'aveva già: qui conta per i fili) |
| `soccorso` un alleato sotto metà vita | i riquadri del gruppo | Benedizione di Giada |

- **Che cosa vale** (solo a tempo): un colpo base dà un punto in più (all'Ombra un Marchio su ognuno) e tende due fili; un colpo finale fa il 25% in più, danni o cura, e lascia due punti
  (all'Ombra 15 Energia); una mossa di Via torna in sei decimi della ricarica.
- **Si giudica in due istanti**, quando si preme e quando parte: basta che la situazione ci fosse in uno dei due. Chi preme bene non è punito perché il nemico ha finito di caricare intanto.
- **Le scelte che ne nascono**: la Carica della Lama è scatto e interruzione insieme, quindi o si apre con lei (e il Fendente è premiato) o la si tiene per il contrattempo; mentre si aspetta
  l'ultimo istante per interrompere, lo Squarcio rende doppio; chi ha la pelle di pietra o di bronzo può prendersi apposta il colpo grosso e rispondere col Martello o con la Raffica.
- Una tecnica nuova del tempo globale deve avere il suo `premia` (la prova lo controlla). Si sceglie una cosa che *succede* e che si vede, mai «dopo quel tasto».

## Che cosa si vede e si sente
- **Zampe** (`segno_bersaglio.gd`): si aprono quando parte la tecnica e si serrano nell'istante giusto. D'oro se si è presi a tempo, d'argento mentre il nemico carica, scure e slabbrate dopo un
  inciampo.
- **Tasti** (`barra_rapida.gd`, `Hud._tasti`): la ruota finisce il giro quando il colpo arriva, e finché è il momento il tasto è d'oro. Nel suo varco gli si alza sopra una gemma con la vampa del
  colore del suo mestiere (`Cadenza.varco` rifà il conto nel client; decide il server). L'Interruzione diventa bianca negli ultimi 450 ms.
- **Fili e loto** (`corde.gd`, `corde.gdshader`): uno per colpo a tempo, fino a cinque, tesi attorno al nemico. Al finale a tempo si serrano, un fermo-immagine, e **sbocciano in un loto d'oro: un
  petalo per filo**; poi la luce torna al petto di chi l'ha tesa (`Effetti.chiusa`, `LuceTorna`) e il numero del danno è il più grosso di tutti. Se si inciampa si spezzano in cima e ricadono
  arricciati. Quando il finale parte, i fili che sta per chiudere si staccano (`stacca`): la serie nuova comincia prima che il colpo arrivi, e il bersaglio può cambiare o cadere.
- **Il colpo nel varco** passa il nemico da parte a parte: una lama di luce e tre schegge dalla schiena (`Effetti.varco`), numero del colore della classe, un ferro che canta (`cad_varco`).
- **Il corpo**: gesti più svelti a tempo (`ve`), gesto d'inciampo o di barcollamento per ogni arma (`tools/gesti/passi_falsi.py`), scie dell'arma che crescono con lo Slancio.
- **La visuale**: si apre un poco con lo Slancio (60° → 65,5°), un cenno in avanti sul preciso, uno scossone storto sull'inciampo.
- **Il suono**: ogni premuta a tempo fa risuonare l'arma, con uno strumento per classe (Lama cetra, Ombra liuto, Monaco legni, Mistico campane), sulla stessa scala della musica del gioco: re
  minore pentatonico. Il finale si preme sul mi, che resta in aria, e quando il colpo arriva suona il re: è il motivo dei Regni, `la re fa~mi`, che finora risolveva solo la musica della
  vittoria. L'inciampo è una corda che si rompe. File `cad_*` in `godot/suoni/lotta`, fatti da `tools/suoni/cadenza.py`; quanto si sente sta nelle Impostazioni, «Il suono della Cadenza».

## Come passa fra client e server
- Client → server: `{t:'skill', s, id, c}`, con `c` = a che millisecondo della tecnica in corso si è premuto **per chi gioca** (0 niente in corso, −1 non premuta dalla mano). Per
  l'Interruzione `c` = quanti ms mancano al colpo nemico. Il server usa `c` solo se è credibile (al più 450 ms di rete, `rete`), sennò il suo orologio: con 180 ms di linea il passo è uguale
  a chi gioca in casa. Senza `c` si gioca come prima: tempo globale e niente Slancio.
- Server → client: `cd` e `cast` portano `ba: [arrivo del colpo, passo svelto, passo pieno, quasi, ondate, prima]`; il giudizio è `fx` `cad` `{s, q, n, f, sl, sk, ms, v}` (`v` = il varco); `fx`
  `sk` porta `ve` (gesto più svelto), `ch` (fili chiusi) e `va` (varco); `fx` `hit` porta `ve`, `ch`, `va`; `me`/`r` portano `ca`, `fr`, `cp` (primato), `rv` (ms di rivalsa).
- La tecnica premuta in anticipo sta in coda sul server e ha una sveglia sua (`alMomento`): parte al millesimo, non al giro dei 50 ms.
- Il client giudica da sé con le stesse regole (`cadenza.gd`) e risponde subito a occhi e orecchie; il server conferma. `scarto` accorda il gioco alla mano di chi gioca (fino a ±70 ms).
- `server/cadenza.js` (metodi aggiunti a World): `premi`, `lancia`, `scocca`, `segnaTempo`, `varcoDi`, `arriva`, `incassa`, `chiusaDi`, `barcolla`, `contrattempo`.

## Taratura (`tools/sim/mano.mjs`: quanto è brava la mano del bot)
`--mano maestro|buona|media|calma|pesta` in `simula.mjs` e `farming.mjs`, variabile `MANO` per tutti. La predefinita è `buona`.
Danni al secondo al livello 30, un fantoccio, 60 s, due giri, media delle Vie da danno (prima della Cadenza: 1523); ed esperienza al minuto nel farming (bassa, alta, Selva; Fulmine e Tempesta):

| mano | che cosa fa | danni al secondo | farming |
|---|---|---|---|
| maestro | 97% a tempo | 1997 (+31%) | |
| buona | 80% a tempo, 5% presto | 1875 (+23%) | +10% |
| media | 55% a tempo, 12% presto: chi sta imparando | 1597 (+5%) | |
| calma | aspetta sempre il tempo globale | 1214 (−20%) | −6% |
| pesta | cinque volte al secondo | 957 (−37%) | −23% |

Fra chi pesta i tasti e chi gioca bene c'è il doppio. Le Vie restano fra loro entro ±13% (Tempesta la più forte, Ferro la meno: com'era), Montagna 60%, Benedizione 55%. Sul fantoccio i varchi
pesano più che nel mondo, perché ogni stordimento apre quello di metà delle tecniche; il bot non li cerca, li prende quando capitano. Boss del mondo in tre (Colosso, livello 32): 145 s prima,
112 con la mano buona, 168 con la calma, 185-192 pestando i tasti. La vita dei boss non è stata toccata: chi gioca bene finisce prima, è il suo premio.

## Provarla
- In gioco: «Prova tutto» (G) → nemici → «La Cadenza», «I varchi», «Il contrattempo». GM: `/cadenza n`, `/barcolla`.
- `node tools/prove/cadenza.mjs PORTA` (regole, mondo con l'orologio finto, varchi, server vero con e senza ritardo) e `ritmo.mjs`.
- I pezzi da vicino, senza server (un minuto): `scena.sh prova_fx nome --segno=1 --lista=corde@4,chiusa@5,rotta@4,contrattempo,varco --t=0.05,0.14,0.25,0.4 --dist=3` (con `--antico=1 --x=4000
  --z=4032` nello stile antico); i tasti: `scena.sh prova_hud nome "--serie=ritmo:scontro,ritmo;varco:scontro,varco;spezzata:scontro,spezzata"`.
- Copione: `batti COME id id…` (`p` `t` `x` `l`) preme da sé al momento detto e scrive nel registro giudizio e passo; `interrompi id nome 250` interrompe quando mancano 250 ms, `contro id 250` lo
  stesso senza fermare il copione.

## Insidie
- Gli istanti in cui ogni tecnica arriva (`TEMPI`, `TEMPI_ARCO`, `TEMPI_SCATTO`) sono copiati da `godot/dati/gesti.json`: se si rifà un gesto d'attacco vanno aggiornati, sennò il server
  giudica un colpo che non è quello che si vede (la prova lo controlla).
- La finestra prima del colpo è in proporzione (`primaPct`): coi colpi rapidissimi (0,28 s) una finestra fissa premiava chi pesta i tasti.
- Chi gioca perfetto preme la tecnica dopo **prima** che il finale arrivi: qualunque effetto della chiusa che stia sulle corde vive va staccato, sennò lui, e solo lui, non lo vede.
- Una zona nuova che si apre a terra deve chiamare `hit(..., { grosso: true })` (o `barcolla`), sennò prenderla in pieno non costa niente.
- In Godot `set_process(false)` dentro `_init` non vale: si rimette da solo. Va in `_ready`.

## Mai verificato
- L'ha giocata solo il bot: nessuno l'ha ancora provata con le mani, né ha sentito i suoni (misurati: intonazione entro 6 centesimi, forza, attacco).
- Con molti giocatori insieme, e su una linea che va a singhiozzo.

## Dove può andare (idee, da decidere con l'autore)
- **Varchi che si aprono in due**: in gruppo, chi stordisce apre il varco a tutti; due finali a tempo quasi insieme sullo stesso nemico valgono di più.
- **Boss col loro ritmo**: ogni boss un tempo suo da imparare, che accelera quando è ferito, e un varco tutto suo.
- **Varchi da trovare**: le armi leggendarie, o le voci liberate dagli obelischi, cambiano la situazione che una tecnica premia. Due Lame non giocherebbero più uguale.
