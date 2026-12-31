# Le incursioni: gli scontri coi tre Esattori

C'è anche un quarto scontro, l'ultimo della storia: **Tegata**, sul Foglio. Usa lo stesso motore, ma è raccontato in `finale.md`.

Richieste dell'autore (26 dicembre): «tutto il gioco [nello stile Hexen] e disegna delle boss fight per i boss finali». Alla domanda su dove metterli ha scelto **raid da 1 a 10**: tre arene senza stanze prima, vita e
danni che si adattano a quanti si è. Durante le missioni i tre compaiono e basta, come prima (`storia.md`).

**Dove stanno le cose**: numeri, arene, mosse e testi in `shared/incursioni.js`; la lotta in `server/incursioni.js`; nel client `incursione.gd` (tutto ciò che si vede), `sale_esattori.gd` (le arene),
`figure_esattori.gd` (colossi e servitori), `registro_tre.gd` (la finestra della firma), `shader/antico_zona.gdshader` (le forme che ardono a terra).

## Le regole
- **Si firma** dalla Viandante Lu (finestra dei Sentieri → «Il Registro dei Tre»), dal livello 60. Chi firma per primo decide quando si parte; gli altri firmano dalla stessa Viandante entro 40 m. Non serve
  essere in gruppo (il gruppo arriva a cinque, il Registro a dieci) né dello stesso regno: chi è dentro insieme si cura e non si colpisce.
- **Il pegno.** Chi cade non rinasce: l'Esattore si tiene quello che ha firmato. Omote ne fa un doppio che combatte, Nanashi una tavoletta, Kotoba una campana. Un compagno la abbatte, e chi era a terra si rialza lì.
- **Il re garante.** Cadono tutti: «Rispondo io per loro», e ci si rialza (due volte fino a due giocatori, una da tre in su). Finite le sue parole lo scontro ricomincia da capo, nella stessa arena, quante volte si vuole.
- Il colosso **non si sposta**. Fa un giro di mosse sempre nello stesso ordine, una alla volta, tre giri per tre fasi: si impara. I danni delle mosse sono in parti della vita massima, così valgono per ogni armatura.
- Dopo nove-dieci minuti arriva **la scadenza** (furia). Non si perde esperienza cadendo.
- **Premi**: due pezzi della propria classe (il primo almeno Epico), un trofeo per Esattore, essenze, pietre, gemma, tael, un titolo. Dalla seconda vittoria dello stesso giorno: un pezzo e un terzo del resto.

## I tre scontri
| | Omote, il Palco dei Volti | Nanashi, l'Isola dei Nomi | Kotoba, la Riva della Parola |
|---|---|---|---|
| dove sta | oltre l'orlo nord del palco | nel mezzo di un'isola rotonda | oltre la riva, seduto davanti al portale |
| fase 1 | quattro maschere, ognuna annuncia la sua mossa: **artigli** (corsie), **ventaglio** (spicchi alterni), **gran vento** (spinge sugli aghi: corri sotto di lui), **sguardo** (girati) | **appello** (il cerchio ti segue e lascia inchiostro), **rotoli** (due registri che girano come lancette), **pennellata** (mezzo giro, poi l'altra metà) | **parola** (fai quello che dice), **mano** (cerchio e poi l'onda), **rintocco** (salvi solo nei cerchi) |
| fase 2 | **i fili**: il doppio di qualcuno, che gli tira via la vita | **il registro**: legge un nome, si spezza solo la tavoletta giusta; **le anime** da fermare; spariscono i nomi di tutti | **le bocche** da far tacere, **l'eclissi**: resta una candela che cammina |
| fase 3 | **la tua faccia**: si mette quella di chi gli ha fatto più male, e quello non lo ferisce più finché non si rompe lo specchio; l'orlo del palco brucia | **l'inchino**: quattro spazzate, il quarto libero gira di un quarto a ogni colpo | **la bugia**: se la parola è rossa si fa il contrario; sotto l'8% l'ultimo rintocco, ventidue secondi per finirlo |

## La Firma di Sangue
La versione difficile. Dal Registro, contro un Esattore che si è già battuto, si può firmare «col sangue» invece che con l'inchiostro. Lo decide chi firma per primo (è lui che deve averlo battuto); gli altri firmano allo stesso modo, anche alla loro prima volta.
Numeri in `SANGUE` e `INCURSIONI[id].sangue` (`shared/incursioni.js`), giri in `GIRI_SANGUE` (`server/incursioni.js`).
- **Il re garante non risponde**: caduti tutti, si ricomincia subito da capo. Il pegno e il riscatto restano.
- **Vita ×2,6, danni ×1,35, pause ×0,75**, un minuto in più prima della scadenza. L'ultimo rintocco di Kotoba parte al 5% invece che all'8%.
- **Una fase in più**, sotto un quinto della vita: «Senza maschera», «Il margine», «Il silenzio».
- **Le mosse nuove**
  - Omote, **il canovaccio**: mostra tre maschere in fila e poi recita le loro mosse nello stesso ordine senza dirle, con avvisi lunghi poco più della metà (`inc.memoria`). Chi le ricorda è già al suo posto. **Il duetto**: ventaglio e sguardo insieme.
  - Nanashi, **le righe**: tre fasci di strisce parallele, ognuno girato di sessanta gradi; resta libera metà dell'isola e il posto buono dopo è a quattro passi. **Il margine**: nell'ultima fase fuori dai 17 metri si brucia.
  - Kotoba, **due ordini**: «AVANTI, POI FERMO»; il secondo arriva tre secondi dopo e non lo ripete («E POI?»). **Le campane**: il rintocco, e la mano dove uno stava.
- **Da vedere**: buio rosso, pioggia di sangue, tutto quello che arde a terra è rosso (`TINTA_SANGUE`); restano del loro colore solo gli aghi e il cerchio delle parole.
- **Premi**: pieno del giorno a parte da quello dell'inchiostro; pezzi almeno Epici (il primo Leggendario), nove essenze, cinque pietre; pezzo unico al 60%, garantito alla seconda, metà delle volte Leggendario; tre titoli (Capocomico, Fuori dal Margine, Il Silenzio). Nel
  salvataggio `sn`, `stempo`, `sgiorno` accanto a `n`, `tempo`, `giorno`.
- **Prova**: `node tools/prove/sangue.mjs` (36 verifiche, sei secondi, senza porte). Da Game Master: `/incursione omote sangue`, e da dentro `/incursione fase 4`, `/incursione mossa canovaccio`.
- **Misure** (`tools/sim/incursione.mjs --sangue --unici`: bot coi pezzi unici +9, che sbagliano una mossa su otto). In tre, con guaritore: Omote 324-372 s, Nanashi 249-304 s, Kotoba 509-579 s, da zero a sette cadute. In tre senza guaritore: Omote 262 s con sette cadute, Kotoba
  414 s con undici, Nanashi due volte **persa** (46 e 155 s). In cinque Omote 307 s, sette cadute. Da solo, un bot attento (uno su venti) batte Omote in 237 s. Con la prima taratura (vita ×1,2, danni ×1,1) le stesse squadre vincevano in due minuti senza cadere: coi pezzi migliori si fa il
  triplo dei danni di una squadra coi pezzi comuni. Vale anche per la versione con l'inchiostro, che per chi è già ben armato è una passeggiata.

## I pezzi unici
Otto in tutto, con figura e potere loro: `shared/unici.js` (numeri e testi), `server/unici.js` (le regole), nel client `unici.gd` (le figure) e `unici_fx.gd` (i poteri da vedere).
| Esattore | copricapo (per tutti) | armi |
|---|---|---|
| Omote | **Il Volto in Prestito**: chi uccidi ti lascia la faccia, +3% di danni l'una, fino a quattro (due da élite e boss) | **Riso e Pianto** (pugnali): i critici si alternano, uno cura e uno fa sanguinare · **Il Sipario** (falce): ogni otto colpi la tenda crolla sul bersaglio |
| Nanashi | **Il Velo di Chi Non è Scritto**: una volta ogni tre minuti il colpo mortale non ti trova | **Il Pennello** (arco): la quinta freccia scrive il nome, +9% su di lui; se cade l'inchiostro schizza · **Il Registro** (bastone): ogni sette colpi base il finale è gratis e pieno |
| Kotoba | **La Campana Muta**: ogni otto colpi presi suona, stordisce attorno e fa da scudo | **L'Ultimo Rintocco** (spada): ogni nove colpi suona, colpisce attorno e attira i nemici |
- **Come si trovano**: alla prima vittoria del giorno, 30%, garantito alla quarta senza; almeno Epico. Se l'Esattore ha l'arma che impugni, sei volte su dieci è quella, sennò il copricapo. Mai l'arma di un altro.
- **Quanto valgono**: le armi hanno il 7% di attacco in più di una dello stesso livello; il potere da solo vale il 2-7% dei danni (`veloce.mjs --livello 60 --pezzi spada_rintocco`, e lo stesso con `--spenti`: la differenza è il potere). Il Registro col Trapasso non si misura così: serve alle cure.
- Un colpo nato da un potere (`opts.unico`) non ne fa scattare altri, e un potere ad area prende solo chi è già nella lotta: non sveglia i branchi vicini.
- Per provarli: `/unico omote | nanashi | kotoba` li mette addosso (anche dal pannello «Prova tutto»). Prova: `node tools/prove/unici.mjs` (49 verifiche, un secondo, senza porte).

## Taratura
`node tools/sim/incursione.mjs --chi omote --vie fulmine,arco,tempesta --errore 0.12` : bot che conoscono le mosse e ne sbagliano una su otto, con l'equipaggiamento comune del loro livello.
Misure del 26 dicembre: tre bot vincono fra i sette e i nove minuti, con zero-sei cadute; cinque bot contro Omote in sette e mezzo. Da soli, un bot attento ha battuto Omote e Kotoba in cinque minuti e ha
perso con Nanashi (poi ammorbidita: meno vita, e il nome cancellato non uccide più chi è da solo; non rimisurata). Chi ignora tutte le mosse (`--errore 1`) in tre perde sempre, in tre-quattro minuti.
**Tegata** (31 dicembre; `--tentativi 6`: dopo una sconfitta si riprova, e ogni volta c'è una voce in più che rialza). Una misura per riga, e la fortuna conta molto: servono a vedere la forma, non i decimali.

| squadra di bot | mosse sbagliate | com'è andata (fra parentesi la vita che gli restava a ogni sconfitta) |
|---|---|---|
| da solo (Fulmine) | 1 su 10 | vinta al primo, 6 minuti e mezzo, una caduta e la voce spesa |
| | 1 su 4 | vinta al terzo (5, 28%) |
| | 4 su 10 | vinta al sesto (69, 7, 48, 28, 28%) |
| in tre col guaritore (Salasso, Trapasso, Fulmine) | 1 su 10 | vinta al primo, 8 minuti, 4 cadute |
| | 1 su 4 | vinta al quarto (23, 4, 2%) |
| | 4 su 10 | persi tutti e sei (28, 9, 29, 23, 3, 6%): per questo le voci adesso arrivano a dieci |
| in tre senza (Fulmine, Arco, Ossario) | 1 su 4 | una volta persi sei di fila (9, 30, 3, 9, 9, 3%), un'altra vinta al terzo (36, 1%) |
| in cinque (Montagna, Trapasso, Arco, Messe, Pugnali) | 1 su 10 | vinta al primo, 5 minuti e mezzo, 2 cadute |
| | 1 su 4 | vinta al primo, 6 minuti e mezzo, 20 cadute e la voce spesa |
| | 4 su 10 | vinta al secondo (9%), 111 cadute |

Che cosa si è imparato tarandolo, buono anche per il prossimo colosso:
- **Difficile non è ingiusto**: nell'ultimo atto il respiro trascinava la gente dentro ai sigilli che stavano già cadendo, e cinque bot perdevano sei volte su sei col 2-10% rimasto. Mai due mosse di cui una sposta e l'altra copre mezza sala.
- **La vita del colosso si taglia sul gruppo col guaritore**, non su chi picchia e basta: a parità di teste fa un terzo di danni in meno, e una scadenza stretta lo condanna anche se gioca bene.
- **Le spirali**: chi cade va liberato, e intanto nessuno picchia. Il pugno che stringe di più a ogni caduta serve in cinque (sennò ci si rialza all'infinito), in tre va tenuto leggero (`cadute` in `server/incursioni.js`).
- **Un aiuto che si annulla da solo non è un aiuto**: ogni voce ridava a lui il 2% di vita, e in tre si perdeva sei volte al 6, 5, 4, 4, 2, 1%.
- Fra un tentativo e l'altro i bot si riforniscono di ginseng: senza, dal quarto in poi le misure peggioravano solo per quello.

**Mai provati dieci giocatori** (il gruppo dei bot arriva a cinque) **né giocatori veri**.
Un personaggio con armatura e armi potenziate fa molto più danno dei bot: per lui gli scontri sono più corti.

## Come si prova
- `node tools/prove/incursioni.mjs PORTA`: 47 verifiche in un minuto, col server avviato con `DB_ARG=--veri` (firma, arena, ogni mossa, faccia, pegno, garante, vittoria, premi).
- Nel gioco, da Game Master: `/incursione omote | nanashi | kotoba`; da dentro `/incursione fase 2`, `/incursione vita 4`, `/incursione mossa artigli` (dopo una mossa chiesta così il giro si ferma per un minuto). Anche dal
  pannello «Prova tutto», capitolo «I tre Esattori».

## Da sapere
- Le istanze sono quelle delle Prove (`inst`), con in più `inst.inc`; quasi ogni funzione delle Prove comincia chiedendosi se c'è. Le arene sono piante come le altre (`PIANTE`), in coda.
- Tutto ciò che è a tempo passa da `fraInc`: una sconfitta alza `epoca` e ciò che era in volo si perde. Un `setTimeout` qui sopravviverebbe allo scontro.
- `dentroForma` esiste due volte, uguale: `shared/incursioni.js` (chi è colpito) e `Incursione.dentro` (dove salta il pavimento); una terza è scritta nello shader. Se cambia una forma cambiano tutte e tre. Dal 31 dicembre c'è anche la forma `mano`.
- L'orologio dello scontro nel client è quello del gioco (`Gesti.ora()`), non quello del computer: nei filmati a passo le mani cadono insieme al colpo.
- Una mossa nuova: il metodo `m_nome` in `server/incursioni.js` (rende quanto dura), il nome nel giro (`GIRI`), una riga in `INCURSIONI.mosse`; se usa solo `zonaInc` il client non va toccato.
- I colossi hanno `raggio` nei dati: è quello che conta per la portata, non la scala.

## Lasciato aperto
- Che cosa succede al re quando i tre sono battuti: per ora solo le tre frasi della vittoria.
