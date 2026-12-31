# Gli incontri: le missioni in cui succede qualcosa

31 dicembre. L'autore: «il leveling com'è, bello divertente?». Misurato (`note/crescita.md`): fino al 40 sì, dopo no. Dal 40 al 64 i nemici cambiavano e la missione no: «uccidine dodici», e fra una e
l'altra buchi di due o tre livelli. Gli incontri sono otto missioni messe in quei buchi. **In nessuna si contano i mostri**: ognuna chiede una cosa diversa, sta in un posto che c'era già, e racconta un pezzo della storia.

| liv | missione | dove | che cosa si fa | che cosa succede se si fa male |
|---|---|---|---|---|
| 43 | Il fuoco nel cranio | Distesa, le ossa piccole | cinque ondate: metà viene addosso, metà va dritta a **soffiare sul fuoco** e non guarda nessuno finché non la si colpisce | il fuoco si spegne; le ondate passate restano passate |
| 44 | Uno di troppo | Distesa, la duna lunga | sette soldati in fila, uno è vivo: **quando non lo si guarda si volta, ed esce dalla fila**: più a lungo gli si danno le spalle più è vicino | chi sbaglia sveglia quello e i due accanto, poi la fila si rimescola |
| 46 | Fino al suo posto | Distesa, da ovest a est | si accompagna quello della fila: marcia se gli si sta vicino, **corre se gli si passa davanti** (il passo lo decide chi gioca: niente scorte lente), tre agguati, sei cose da dire | se resta solo un minuto torna indietro |
| 50 | I cinque bracieri | Vestigia, la Via Regia | si accendono passandoci accanto, e vanno visti **accesi tutti insieme** (21 secondi l'uno): si corre, con le guardie dietro. Accesa la strada, le guardie si inginocchiano otto secondi e subiscono il 40% in più | si spengono uno alla volta |
| 52 | Le orme all'indietro | Vestigia, dietro le ultime case | si seguono orme coi talloni dalla parte sbagliata; in fondo non c'è nessuno, perché **è dietro**. Colui che Cammina all'Indietro viene avanti di spalle | si ricomincia dalla prima orma |
| 54 | Il Secondo | Vestigia, davanti al trono | **uno contro uno**: prima si inchina. Chi aspetta fa il 12% di danni in più; gli altri non lo possono toccare | chi lo colpisce mentre si inchina lo trova più forte del 30%; chi esce dal campo lo perde |
| 58 | La fiamma che non si posa | Lago, dalla riva all'albero | si porta una fiamma a piedi: **ogni colpo preso la abbassa, ogni nemico che cade la rialza**. Arrivata, passa sull'altare, gira attorno al tronco e sale ad accendere la chioma; chi inseguiva si inginocchia, e poi se ne va | si spegne, e si torna a riva |
| 61 | Un filo per dito | Lago, la mano di pietra | un filo rosso per dito, e qualcuno che tira: **prima chi tira** (18 secondi), gli altri dopo | a tre dita perse la mano si apre |

## La storia (la tabella grande è in `storia.md`)
- Il soldato del 44 è quello del 46: si nasconde dall'appello che Nanashi fa al 45. Lei crede che manchi solo il re («ne manca sempre uno»), e di lui non si è accorta. Arrivato al suo posto dice «Presente», e a
  segnarlo è la Viandante Lu.
- Il Secondo si toglie l'elmo per farsi vedere in faccia, e sotto non c'è niente: è di quelli che Omote ha avuto per primi. Dopo di lui il cavaliere del 55 è solo.
- Al 58 Lu racconta di aver portato la fiamma da piccola: «lassù si può dire qualunque cosa, e non vale». È l'unico posto dove avrebbe potuto promettere senza perdere la parola.
- Al 61, sul palmo della mano, «una riga scritta con un pennello troppo grosso»: è la mano di chi, a sei anni, scrisse l'ultima riga delle tre copie (si scopre al 64).

## Com'è fatto
| | |
|---|---|
| `shared/incontri.js` | posti, tempi, ondate, frasi; i due nemici che si incontrano solo qui (`MOBS_INCONTRI`, con le mosse dei boss: `mecc`) |
| `server/incontri.js` | le regole: `TIPI[tipo]` con `apre`, `tocca`, `giro` (dieci volte al secondo), `morte`, `posto` |
| `godot/script/incontri.gd` | le scene: una `Cosa` per tipo, che nasce quando ci si avvicina con la missione aperta |
| `tools/prove/incontri.mjs` | ognuno giocato bene e giocato male, da soli e in gruppo, con l'orologio finto (mezzo secondo) |

- **Di chi è**: di chi ha la missione e l'ha cominciato. I compagni di gruppo entro 72 metri lo vedono, e se hanno la stessa missione vale anche per loro: un incontro solo per tutto il gruppo. Chi non c'entra vede solo i mostri.
- **Il messaggio** è `{ t: 'incontro', id, k, … }` nei due sensi (`inc` era già delle incursioni). L'obiettivo nella missione è `{ tipo: 'incontro', chi: 'fuoco', n: 5 }`.
- **I mostri che hanno altro da fare** (chi soffia, chi tira) li muove `guidaIncontro`, chiamato da `updateMob`: `m.inc = { I, fa: 'soffia' | 'tira' }`.
- **Il soldato lo muove il client**, che è il solo a sapere dove si guarda. Il server dice soltanto quale. Girare la testa non bastava: a chi gli sta davanti non si notava, e adesso viene anche
  avanti, un passo ogni due secondi in cui non lo si guarda (`esce`: al massimo quattro metri e mezzo, che il server aggiunge alla distanza da cui lo si può toccare). Chi non è sicuro si volta un'altra volta: la difficoltà se la regola da sé.
- **Chi si incontrerà si prepara mentre ci si avvicina** (`Incontri._chi_viene`): i due che stanno solo qui il server non li nomina arrivando nella mappa, e la prima volta di una specie ferma il gioco per un istante, proprio mentre
  lui sbuca alle spalle (`leggerezza.md`, «Gli scatti»).
- **Provarli**: `/incontro fuoco` (o `fila`, `ritardatario`, `bracieri`, `orme`, `secondo`, `fiamma`, `fili`) dà livello e missione e porta lì davanti; `/incontro vinci` lo chiude. `/incontro quasi`, dopo averlo
  cominciato, porta all'ultimo passo: per vedere come finisce senza rifare la strada. Nel pannello G, «Gli incontri».

## Farne uno nuovo
1. Una voce in `INCONTRI`. Se il tipo c'è già basta quella: posto, ondate, frasi. Il posto si sceglie lontano dai branchi, dagli ostacoli e **dai boss del mondo** (la prova lo controlla). Dove il posto era troppo bello per rinunciarci c'è
   `altrove`: il duello è sulla terrazza, e quando si alza Colui che Sedeva il Secondo scende ad aspettare ai piedi della scala.
2. Un tipo nuovo: le regole in `TIPI` sul server, una classe `Cosa` nel client, la sua prova.
3. La missione in `shared/missioni.js`, al suo livello; `npm run godot:dati`.

**Regole seguite**: chi arriva in fondo **vede** qualcosa (la strada accesa, la chioma accesa, «Presente.» scritto grande), e lì nessuno lo disturba; si capisce guardando (il fuoco è alto quanto è vivo, i bracieri si abbassano, il filo si tende e trema: nessuna barra); sbagliare costa poco e si riprova subito; il tasto è uno solo, quello di sempre.

## Quanto sono duri
`node tools/sim/incontri.mjs` li fa giocare ai bot, uno per Via, al livello della missione, con pezzi di qualche livello prima (`--mano scarsa`, `--indietro 2`). Coi mostri della zona così com'erano nessuno perdeva un quinto della vita: adesso
ognuno ha i suoi (`duri`: vita e attacco rispetto alla zona; più vita ancora se si è in tanti). Un bot di mano media ci mette da mezzo minuto a un minuto, e per strada perde da metà a una volta e mezza la sua vita (la riprende bevendo e colpendo). La Montagna e il
Trapasso, che esistono per non cadere, non cadono.

**Da vedere**: nessuno li ha ancora giocati con le mani. I tempi (21 secondi ai bracieri, 18 ai fili) sono giusti per un personaggio che corre: se risultano stretti sono `dura` e `tempo`.

## Se piacciono: dove metterne altri (idee, niente di deciso)
Prima del 43 le missioni sono 38, e 28 sono solo mostri da contare o cose da raccogliere. Il punto più lento della salita è **dal 30 al 35**, nella Selva (`crescita.md`): si comincerebbe di lì. I testi delle missioni promettono già cose che nel gioco non succedono:
- **31, «si chiamano per numero»**: i briganti contano ad alta voce, da dietro le canne. *Uno. Due. Tre.* Quello che non risponde è il Quattro, ed è già accanto.
- **33, le canne cave**: cantano con voci di persone, e una sola è quella giusta. Si segue con le orecchie, la visuale non aiuta.
- **34, le scimmie che ripetono i nomi**: chiamano chi gioca da fuori del sentiero, e se è in gruppo lo chiamano coi nomi dei suoi compagni veri. Chi risponde esce dalla strada.
- **22, le tigri che non lasciano impronte**: la caccia al contrario. Si crede di seguirla.
- **12, gli arcieri che mirano sempre al viso**: di corsa nell'erba alta, da un riparo all'altro.
