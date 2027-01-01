# La mano: giocare bene la propria Via

L'autore, 28 dicembre: «rendiamo il gameplay dopaminico ma punitivo se non eseguito bene, se fatto bene deve essere veloce e fluido se no può essere impacciato». Prima strada, il ritmo con le note: bocciata
(«non mi piace la idea delle note a schermo»). Seconda: «le spell premiano determinate interazioni», «ispirati un po' a wow mix con Diablo».

Le otto Vie (`note/combattimento.md`) dicono già **che cosa** si può fare, e a Slancio pieno si corre. Mancava la differenza fra chi lo fa bene e chi preme a caso. È uno strato sottile sopra le Vie: non aggiunge tasti, non
chiede un ordine, non misura il tempo. Si guarda il nemico.

## Le cinque regole
1. **Il finale si prepara.** Ogni Via lo misura a modo suo, da 0 a 5 (`preparato`): Statica, pietre, Gocce raccolte · Marchi sul bersaglio · frecce fuori · Teschi, o un nemico maturo lì accanto · scheletri in piedi. Il
   Trapasso è sempre a posto: una cura non è mai sprecata. **Pieno** dà due tacche di Slancio, buono (3-4) una, scarso ne toglie una; **a vuoto** (0-1) ne toglie due, fa la metà e la lama rimbalza: tre decimi prima della
   tecnica dopo. Se uccide, o ne prende tre, non è mai a vuoto. Le cinque tacche sul tasto dicono quanto è pronto, prima di premerlo. Fino alla Via (livello 5) non giudica nessuno.
2. **Il lampo.** Ogni Via ha il suo: un tasto prende fuoco, per dieci secondi quella tecnica è gratis e vale molto di più, e ai lati di chi gioca si aprono due ali. Arriva più spesso a chi gioca la Via come va giocata.
3. **Chi cade carico scoppia** (Fulmine, Pugnali, Salasso) addosso ai vicini, e li carica: un branco può cadere tutto a catena. Le altre Vie non ne hanno bisogno: Messe ha le teste, Ossario gli scheletri, Montagna i massi,
   Arco le frecce che trapassano, Trapasso i fili.
4. **Lo Slancio si guadagna.** I colpi a segno arrivano a tre tacche; le ultime due, quelle che fanno correre, le danno un finale preparato, un lampo usato, un branco preso insieme, un'interruzione, uno scoppio che
   uccide. Una zona a terra presa in pieno fa **barcollare**: via tutto lo Slancio, e per sei decimi non si lancia niente (non con la Pelle di Pietra, le Radici, tre pietre attorno, o uno scudo che l'ha fermata).
5. **I lumi.** Da chi cade escono braci di vita (rosse) o di risorsa: li raccoglie chi ci passa vicino, ognuno i suoi. Più da chi era carico.

| Via | lampo | la tecnica che accende | quando arriva di più | le ali |
|---|---|---|---|---|
| Fulmine | Cielo Carico | Lama del Tuono, anche su chi non è carico | arrivando addosso al nemico da lontano | saette |
| Montagna | Contraccolpo | Frana, e le pietre tornano tutte | ogni sei colpi presi, o uno grosso | cunei di roccia |
| Pugnali | Nell'Ombra | Morso della Vipera, come con tre Marchi | alle spalle | zanne |
| Arco | Fuoco Rapido | Pioggia di Frecce, pronta subito | da oltre otto metri | frecce |
| Messe | Filo Nuovo | Decapitazione: maturo sotto il 45% | su chi è maturo | lame di falce |
| Salasso | Ultima Goccia | Luna di Sangue, e cura il doppio | con meno di metà vita | gocce |
| Ossario | Danza Macabra | Fauci: chi ci si getta si rialza | con tre scheletri in piedi, e quando qualcuno cade vicino | costole |
| Trapasso | Dall'Altra Riva | Trasfusione, +40% | quando uno del gruppo scende sotto metà vita | teschi con la loro anima dietro |

## Com'è fatto
- `shared/mano.js`: numeri (`MANO`), `LAMPI` (quanto spesso, quando vale doppio), `BUFFS_LAMPI` (che cosa cambia). `server/mano.js`: `preparato`, `giudica`, `tacche`, `provaLampo`, `scoppiaMorto`/`scoppio`, `barcolla`,
  `lasciaLumi`. Agganci in `world.js`: `resolveSkill` (`pronto`, `resa`, `c.rimbalzo`), `mobDie`, la fine dei segni a terra (`opts.grosso`), `gainSlancio` (il tetto dei soli colpi).
- La probabilità di un lampo cresce a ogni colpo base finché non arriva, poi riparte: mai due di fila, mai un'eternità senza. Prima di conoscere la tecnica che accende arriva un'Occasione.
- Messaggi: `sk` con `pr` (preparato), `vu` (a vuoto), `la` (preso col lampo); `scoppio`, `barcolla`, `lume`. I colpi degli scoppi hanno `sk: 'scoppio'` e partono dopo (`this.scoppia`: una sveglia loro, non il giro del mondo).
- Client: `mano.gd` (il lampo acceso, la catena in un numero solo, la visuale che si storce, `preparato` rifatto coi dati che ha: tiene il passo del server per le tacche sul tasto), `ali_lampo.gd` (due ali, una mesh di cinque
  figure a lato, `fx_ali.gdshader`; premendo il tasto le dieci figure partono e si piantano dove arriva il colpo), `scoppi.gd` (folgore, artigli, spine di sangue; dal quarto scoppio insieme ognuno costa meno),
  `lumi_caduti.gd` (carboni spaccati con la loro fiamma, `Scoppi.brace` e `fx_lume.gdshader`: li usa anche la brace che torna nel petto). Il corpo cede un passo con `inciampo_ARMA` e `barcolla_ARMA` (`tools/gesti/passi_falsi.py`, sei armi).
- La prima volta in una partita che un finale va a vuoto, che una zona a terra toglie lo Slancio o che un lampo si accende, una riga in chat dice perché (`mano.gd::spiega`). Poi basta.
- **Le ali non coprono la schiena**: stanno sempre ai lati di chi guarda, da qualunque parte lo si guardi.

## Taratura
`node tools/sim/confronta.mjs mani` (dieci secondi): i bot giocano bene (`buona`: finali pieni, lampi subito), così così (`media`: a tre, metà dei lampi) o male (`scarsa`: scaricano a caso). Livello 45, danni al secondo, contro
la versione senza questo strato:

| | un boss: buona · media · scarsa | branchi di cinque: buona · media · scarsa |
|---|---|---|
| Fulmine | +2 · +1 · −18% | +7 · +5 · −7% |
| Montagna | +3 · +2 · −13% | +6 · +9 · −6% |
| Pugnali | +5 · +2 · −16% | +8 · +11 · −10% |
| Arco | 0 · 0 · −12% | +5 · +14 · +6% |
| Messe | +3 · +3 · −8% | 0 · +4 · −7% |
| Salasso | +2 · +2 · −12% | +2 · +1 · −2% |
| Ossario | +8 · −9 · −20% | +7 · +8 · −6% |
| Trapasso | 0 · 0 · 0% | 0 · 0 · 0% |

Chi gioca bene fa quasi quanto prima (i boss e le Prove non vanno rifatti); chi scarica a caso perde un decimo o due, e soprattutto **non corre**. Quanto tempo si sta a Slancio pieno contro un boss (`veloce.mjs`, ultima colonna):
buona e media dal 92 al 98%, come nella versione senza questo strato; scarsa 18% Fulmine e Pugnali, 25% Salasso, 30% Arco, 38% Messe, 44% Montagna, 47% Ossario. È la frase dell'autore, misurata: «se fatto bene deve essere
veloce e fluido, se no può essere impacciato». Sui branchi la differenza è più piccola apposta: lì diverte vederli saltare.

**In otto, una per Via** (`node tools/sim/otto.mjs`, tredici secondi; danni al secondo a testa, livello 52, branchi da quindici e un boss vero). In gruppo i nemici cadono per mano di tutti, e chi vive di chi cade guadagna
di più: i Pugnali +41% sui branchi, ma partivano fra gli ultimi. Fra la Via più forte e la più debole (senza chi cura) c'era un divario del 46%: con la mano resta quello (48%), con le armi leggendarie scende al 30%.
L'Ossario era ed è l'ultimo sui branchi grossi, pur aprendo le Fauci trentuno volte al minuto come da solo: se giocando si sente, la prima cosa da provare è il loro raggio (`scoppio.raggio`, 4,5 m).

| | branchi: prima → la mano → con le armi leggendarie | boss: prima → la mano → con le armi |
|---|---|---|
| Fulmine | 4870 → 5150 → 5360 | 2390 → 2420 → 2490 |
| Montagna | 5400 → 5660 → 6250 | 1990 → 2030 → 2220 |
| Pugnali | 4100 → 5780 → 6550 | 2980 → 3160 → 3410 |
| Arco | 5450 → 5770 → 5970 | 2960 → 2890 → 3150 |
| Messe | 5550 → 5540 → 6170 | 2400 → 2470 → 2500 |
| Salasso | 3960 → 4640 → 5330 | 1980 → 1980 → 2100 |
| Ossario | 3810 → 3910 → 5020 | 2280 → 2440 → 2480 |
| Trapasso (chi cura) | 2250 → 1920 → 1870 | 1550 → 1480 → 1500 |

## Provarla
- In gioco: «Prova tutto» (G) → «La mano». GM: `/pieno` (il finale pronto, i nemici attorno carichi, feriti o maturi), `/lampo`, `/slancio 5`, `/barcolla`, `/sgombra`.
- `node tools/prove/mano.mjs` (45 verifiche, 2 s, senza server). Da vicino: `scena.sh prova_fx nome --lista=ali@messe,parte@messe,scoppio@sangue --io=1 --lontano=9 --yaw=1.57`.
- Nel copione `combatti 8` gioca da sé: colpi base, finale quando è pronto, lampi, la tecnica dell'arma leggendaria.

## Mai verificato
- Nessuno l'ha giocato con le mani. Da guardare: se il rimbalzo del finale a vuoto (tre decimi) si sente come un impaccio giusto o come un torto; se le tacche sul tasto bastano a capire; se le ali per dieci secondi stancano.
- Nei tre raid non si barcolla (i colpi degli Esattori passano da `colpoInc`): lì la punizione sono già i pegni. Se giocandoli manca, basta chiamarla da lì.
