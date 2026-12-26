# Le incursioni: gli scontri coi tre Esattori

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
**Mai provati dieci giocatori** (il gruppo dei bot arriva a cinque) **né giocatori veri**.
Un personaggio con armatura e armi potenziate fa molto più danno dei bot: per lui gli scontri sono più corti.

## Come si prova
- `node tools/prove/incursioni.mjs PORTA`: 47 verifiche in un minuto, col server avviato con `DB_ARG=--veri` (firma, arena, ogni mossa, faccia, pegno, garante, vittoria, premi).
- Nel gioco, da Game Master: `/incursione omote | nanashi | kotoba`; da dentro `/incursione fase 2`, `/incursione vita 4`, `/incursione mossa artigli` (dopo una mossa chiesta così il giro si ferma per un minuto). Anche dal
  pannello «Prova tutto», capitolo «I tre Esattori».

## Da sapere
- Le istanze sono quelle delle Prove (`inst`), con in più `inst.inc`; quasi ogni funzione delle Prove comincia chiedendosi se c'è. Le arene sono piante come le altre (`PIANTE`), in coda.
- Tutto ciò che è a tempo passa da `fraInc`: una sconfitta alza `epoca` e ciò che era in volo si perde. Un `setTimeout` qui sopravviverebbe allo scontro.
- `dentroForma` esiste due volte, uguale: `shared/incursioni.js` (chi è colpito) e `Incursione.dentro` (dove salta il pavimento); una terza è scritta nello shader. Se cambia una forma cambiano tutte e tre.
- Una mossa nuova: il metodo `m_nome` in `server/incursioni.js` (rende quanto dura), il nome nel giro (`GIRI`), una riga in `INCURSIONI.mosse`; se usa solo `zonaInc` il client non va toccato.
- I colossi hanno `raggio` nei dati: è quello che conta per la portata, non la scala.

## Lasciato aperto
- Che cosa succede al re quando i tre sono battuti: per ora solo le tre frasi della vittoria.
- Una versione più difficile.
