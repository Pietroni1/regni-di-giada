# I segni: un po' WoW, un po' Diablo

L'autore, 28 dicembre, dopo aver visto la Cadenza (premere la tecnica quando il colpo arriva) e i varchi: «**Non mi piace questa modalità, ispirati un po' a wow mix con Diablo**». Prima aveva
chiesto un combattimento «dopaminico ma punitivo: fatto bene veloce e fluido, fatto male impacciato», con tecniche che «premiano determinate interazioni piuttosto che altre». Vale tutto ancora:
è il **tempo da tenere** che non vuole. **Non riproporre** la Cadenza: né la finestra in cui premere, né l'inciampo di chi preme presto, né note, fili, loto della serie, contrattempo.

Dal genere di WoW: colpi base che preparano e un colpo finale che scarica, tasti che si accendono quando un'altra cosa li libera, la coda delle tecniche, la risorsa che finisce. Da quello di Diablo: i
branchi che saltano in aria a catena, il tasto che si tiene premuto, i corpi che volano, le braci di vita che escono da chi cade. Di quei giochi si prende il genere: nomi, figure e numeri sono nostri.
È lo schema a Marchi dell'Ombra, che l'autore aveva approvato, portato a tutte le classi, ognuna a modo suo.

## Le regole (numeri in `shared/segni.js`)
1. **I colpi base lasciano un segno** sul nemico, fino a cinque, per 14 secondi (`marca` nelle tecniche). Stanno sul nemico, uno per giocatore: niente più punti di classe né Risonanza.
2. **Il colpo finale li fa esplodere** (`esplode`): +50% per segno (Ombra +45%), e con cinque è **sempre critico**. A 0, 1, 2, 3, 4, 5 segni vale 1 · 1,5 · 2 · 2,5 · 3 · 5,6 volte: conviene arrivare a cinque.
3. **L'esplosione corre** sui nemici segnati entro 7 metri l'uno dall'altro, dal più vicino al più vicino, uno ogni 85 ms, al 60%, ognuno coi suoi segni.
4. **Chi muore segnato scoppia** dopo 170 ms addosso a chi gli sta entro 4,5 metri (0,27 attacchi per segno) e lo segna. Chi ne muore scoppia a sua volta: finisce quando finiscono i nemici. Prende **solo chi sta
   già combattendo** (`inLotta`): i branchi accanto non si svegliano (senza, un principiante moriva delle proprie esplosioni).
5. **Il lampo** (`LAMPI`): ogni Via ha una cosa sua che, succedendo, accende un tasto per dieci secondi: gratis e più forte. In media uno ogni sette colpi base; la probabilità cresce finché non arriva.
6. **Lo Slancio** (cinque tacche) è il premio: a tacca +3% di rapidità, tempo globale −3% (da 1000 a 765 ms con le cinque), +6% di risorsa. Lo dà un finale con cinque segni (+2), un branco che ne fa
   esplodere otto fra tutti (+1), una catena, un'uccisione col finale, un lampo usato, un'interruzione (+1 l'uno). I colpi a segno lo tengono acceso, non ne danno.
7. **Fatto male**: un finale con due segni toglie una tacca; con uno o nessuno è **a vuoto**: due tacche in meno, l'arma rimbalza, la tecnica dopo tarda 300 ms, e la risorsa è spesa (60 di Ira: quattro o
   cinque colpi base). Un **colpo grosso** preso in pieno (le zone che si aprono a terra) fa barcollare 650 ms e toglie tutto lo Slancio; chi è saldo no (scudo che regge, Baluardo, pelle di pietra o di bronzo).
8. **Le mani**: un tasto tenuto premuto si ripete da sé, e se il bersaglio cade passa a chi sta entro 10 metri (non corre a svegliare un altro branco). Se il
   bersaglio è caduto un istante prima (una catena, e a schermo è ancora in piedi) la tecnica va al più vicino che combatte; il finale solo a chi ha tre segni o più, sennò non parte e non costa (`ancoraVivo`); una tecnica premuta nell'ultimo mezzo secondo aspetta in coda sul server e parte al millesimo. Premere tanto non rende e non costa.
9. **I lumi**: da chi cade escono braci di vita (5%) o di risorsa (15 punti), 12% delle volte, 28% se era segnato, sempre da élite e boss. Si raccolgono passando a 3,6 metri; ognuno ha le sue.

| Via | segno | che cosa fa di suo | lampo: quando, e che cosa accende |
|---|---|---|---|
| Fulmine | Scintille | ogni Squarcio ne fa saltare una su un altro nemico (tre, se il bersaglio è pieno); il finale +6% a tacca di Slancio | più spesso prendendone tre insieme → **Cielo Carico**: Lama del Tuono gratis, +25%, e il fulmine salta anche su chi non è segnato |
| Montagna | Crepe | ogni Crepa che si frantuma fa da scudo (1,6% della vita, al più 30%) | ogni sei colpi presi, o uno grosso → **Contraccolpo**: Martello gratis, +25%, scudo doppio |
| Pugnali | Marchi | alle spalle due; ogni Marchio avvelena, e lo scoppio passa il veleno; l'Esecuzione che uccide rende Energia e scatto | più spesso alle spalle → **Nell'Ombra**: Morso della Vipera gratis, +30% |
| Arco | Marchi | oltre gli 8 metri +12% | più spesso da lontano → **Fuoco Rapido**: Pioggia di Frecce subito pronta e gratis |
| Pugno di Ferro | Braci | alternando Pugno e Calcio +15% e un segno in più | più spesso alternando → **Cento Pugni**: Raffica gratis, +30% |
| Loto Interiore | Semi di loto | ogni Seme che fiorisce cura l'1,2% della vita, anche alla morte di chi lo porta | più spesso se i nemici cadono fiorendo → **Rugiada**: Vortice gratis, +20%, cura doppia |
| Tempesta | Stelle | ogni Stella dà 4 punti di critico ai colpi base; un critico ne appende una in più | più spesso su chi ne ha tre → **Tempesta Imminente**: Dardo o Sfera subito, +40%, due Stelle in più |
| Benedizione | Petali | il finale cura: +9% per ogni Petalo sui nemici attorno (fino a cinque), che si staccano e volano da chi si cura; con tre nemici segnati cura tutti | quando uno del gruppo scende sotto metà vita (al più ogni 12 s) → **Fonte di Giada**: Benedizione gratis, +40% |

Prima della Via: Tagli (Lama), Marchi (Ombra), Braci (Monaco), Stelle (Mistico), e il lampo è l'**Occasione** (finale gratis, vale come cinque segni). L'Occasione viene anche da un'interruzione riuscita e ogni
dieci uccisioni di fila. Scatti e Supreme segnano anche loro (la Carica due, ogni ondata della Suprema uno): Suprema e poi finale è il colpo più grosso che c'è.

## Che cosa si vede e si sente
- **Un numero solo per tutta la catena** (`Targhette.somma`): il totale resta fermo dove è cominciata, cresce a ogni scoppio, e sopra dice quanti ne sono saltati. Uno per colpo erano sessanta cifre una
  sull'altra. Il colpo finale sul bersaglio ha il suo, grosso, col colore del segno.
- **I segni addosso** (`segni.gd`, `segni.gdshader`): oggetti pieni, non luce sommata, così si contano a mezzogiorno sulla sabbia come nella Cripta antica. Cinque posti fissi attorno al petto (le Stelle sopra la
  testa, le Crepe piantate nel corpo); con cinque battono e girano svelti. Una mesh per nemico, le figure le muove lo shader: fermi non costano niente. Quelli dei compagni sono più piccoli e più al largo.
- **Lo scoppio** (`scoppi.gd`), diverso per ogni segno, e il modo in cui corre: un arco di fulmine (`fx_arco.gdshader`), la terra che si apre, una vampa, un raggio di petali. Dal quarto insieme in poi ognuno
  costa molto meno (`_posto`): dieci nemici con cinque segni pesano 26 superfici in più su 517, e quando saltano tutti altrettante. Niente anelli: fino a dove arriva lo dicono le schegge.
  Archi, saette e scintille **svaniscono sotto i tre metri dalla visuale** (`smoothstep` su `length(VERTEX)`): con la visuale stretta a un muro accecavano.
- **Chi muore di uno scoppio vola via** (`Gioco._spinta`, `Entita._vola_via`), mai dentro un muro. I guerrieri vuoti vanno in pezzi come prima.
- **Il lampo** (`ali_lampo.gd`): due ali fatte col segno di chi gioca si aprono ai lati delle spalle, e il suo tasto brucia. Sulla barra il tasto del finale **conta i segni** con cinque rombi, e si accende quando
  sono pieni o quando il branco ne ha dieci fra tutti.
- **A vuoto**: «A VUOTO» grigio, scintille spente, un clangore sordo, il corpo che perde l'appoggio, uno scossone storto della visuale.
- **Suoni**: `VOCE_SEGNO` in `suoni_lotta.gd`, tutti già del gioco: il segno che si posa sale di tono, il quinto ha un tocco di bronzo.

## Come passa fra server e client
- `fx` `segni` `{d, s, g, n, ms}`: chi (`s`) ha lasciato `n` segni di figura `g` su `d`; `da` se è saltato da un altro nemico; `boom` quanti ne sono esplosi (`n: 0`); `verso` da chi volano (il guaritore).
- `fx` `scoppio` `{d, s, g, n, x, z, r}`; `salto` `{d, s, da, g}` (l'esplosione su chi non era segnato); `lume` `{id, x, z, v, ms}` e `{id, preso}`; `barcolla` `{s, ms}`.
- `sk` porta `mk` (quanti segni ha contato il finale), `vu` (a vuoto), `la` (preso col lampo), `ve` (il gesto più svelto). `hit` porta `k2` (è l'esplosione che corre), `pi` (cinque segni); `sk: 'scoppio'` per chi muore.
- Il server dice tutto subito, il client lo fa vedere quando l'arma arriva: `Entita.colpo_in_volo` è l'orologio di ogni nemico, `finale_fra` quello dell'esplosione che ne parte.
- `server/segni.js` (metodi aggiunti a World): coda e passo (`accoda`, `passoOra`, `scocca`, `lancia`), segni (`mettiSegni`, `togliSegni`), finale (`finaleDi`, `corri`, `contaFinale`, `resaSegni`), `scoppiaMorto`,
  lampi (`provaLampo`, `accendiLampo`), Slancio (`tacche`), `barcolla`, lumi.
- Client: `combattimento.gd` tiene tasti premuti, coda, segni messi, lampo, visuale.

## Taratura (`tools/sim/mano.mjs`: quanto è bravo il bot)
`--mano buona|media|scarsa` in `simula.mjs` e `farming.mjs`, variabile `MANO` per tutti. La predefinita è `buona`. Danni al secondo, media delle sei Vie da danno; «prima» è il combattimento di
`prova-stile-hexen` (e14080f), con un bot che non sbagliava mai.

| | prima | buona | media | scarsa |
|---|---|---|---|---|
| che cosa fa | | prepara cinque segni, tre su un branco, e prende i lampi | scarica a due o tre segni, vede un lampo su due | preme quello che è acceso, a caso |
| livello 30, un bersaglio | 1523 | 1585 (+4%) | 1420 (−7%) | 1120 (−26%) |
| livello 30, cinque bersagli | 4109 | 4196 (+2%) | | |
| finali a vuoto · Slancio in media | | 0% · 4,5 | 0% · 4 | 35% · 2 |
| Colosso Ardente, livello 32, in tre | 145 s | 118 s, un caduto | 138 s | 165-172 s, due o tre caduti; una volta su tre non ce l'hanno fatta |
| farming, livello 5 / 28 / Selva, esperienza al minuto | Fulmine 2599 / 17433 / 25640, Tempesta 2910 / 17709 / 24587 | Fulmine +7% / +10% / −4%, Tempesta −3% / +2% / +3% | | Fulmine +6% / −8%, Tempesta nella Selva −22% |

Fra chi prepara e chi preme a caso c'è il 40%, e nei branchi facili molto meno: lì chiunque fa saltare tutto, ed è giusto. Le Vie da danno restano fra loro entro ±8% su un bersaglio (Pugnali la più
forte) e ±11% su cinque (Fulmine la più forte, Ferro la meno); Montagna 66%, Benedizione 61%. Cripta +4 al livello 26 in tre: 1:20, era 1:48.

- **Che cosa muove che cosa**: `slancio` (genPct, passoPct) alza tutti insieme; `esplode.pct` quanto conta preparare; `catena` e `morte.mult` i branchi e quindi il farming (da 0,30 a 0,27 di `morte.mult` il
  farming alto passava da +18% a +8%); `LAMPI.ogni` quanto spesso brucia un tasto.
- L'Occasione della Serie arriva ogni dieci uccisioni, non cinque: con i morti che scoppiano ne arrivava una ogni tre secondi e mezzo.

## Provarla
- In gioco: «Prova tutto» (G) → nemici → «I segni e l'esplosione», «Un branco che salta in aria». GM: `/segni [n]`, `/lampo`, `/slancio n`, `/barcolla`.
- `node tools/prove/segni.mjs PORTA`: dati, regole con l'orologio finto, coda sul server vero. Poi `ritmo.mjs` e `gruppo.mjs`.
- I pezzi da vicino, senza server: `scena.sh prova_fx nome --lista=segni@statica@5,boato@seme@5,morto@brace@5,ali@crepa --t=0.15,0.35 --bersagli=5` (figure: taglio statica crepa marchio brace seme stella petalo).
- Copione: `combatti 8` gioca da sé (`combatti_via` senza fermare il copione), `tieni id 5` è il tasto tenuto giù, `premi 49 per=5` lo tiene giù davvero, `tecniche 1` scrive nel registro ogni tecnica coi segni e lo Slancio.

## Insidie
- Una zona nuova che si apre a terra deve chiamare `hit(..., { grosso: true })` (o `barcolla`), sennò prenderla in pieno non costa niente.
- `corri` e `scoppiaMorto` danno colpi **dopo**: vivono in `p.scoppi`, con la loro sveglia. Una prova con l'orologio finto li deve far passare (`passa` in `segni.mjs`), sennò finiscono nella verifica dopo.
- `e.segni` resta sul morto finché non sparisce: è da lì che lo scoppio sa quanti erano. Chi toglie i segni prima del colpo toglie anche lo scoppio.
- Un effetto con `consume` e `skillDmg` insieme vale solo per la tecnica che lo consuma; con `instant`, se arriva mentre si sta già lanciando resta per il lancio dopo.
- Le tecniche a cavallo hanno `esplode` ma non sono finali: niente «a vuoto» in sella.

## Mai verificato
- L'ha giocato solo il bot: nessuno l'ha ancora provato con le mani, e nessuno ha sentito i suoni.
- Più di tre giocatori insieme sullo stesso branco: quanti scoppi, e se si capisce di chi sono.

## Dove può andare (da decidere con l'autore)
- **Poteri leggendari**: un'arma leggendaria cambia una tecnica (la Carica lascia una scia di Scintille, il Martello frantuma due volte, i Semi sbocciano due volte). Due Lame non giocherebbero più uguale.
- **Campioni nel mondo aperto**: un branco ogni tanto ha un capo con una o due qualità (fulmineo, scudato, che si divide), più lumi e più bottino.
- **Altari di passaggio**: un minuto di potere, trovato per strada.
