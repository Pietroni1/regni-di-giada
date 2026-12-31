# La casata

Richiesta dell'autore (30 dicembre): «procedi con casata, mercato e mestieri». Nel mondo degli Esattori un nome si può portare via a chiunque l'abbia firmato da solo: la casata è l'unica firma che
nessuno può riscuotere, perché è di più persone insieme. La tiene la **Vecchia Ume**, Registro delle Casate, davanti alla sala grande di ogni villaggio.

## Come funziona
- **Fondarla**: livello 15, 15.000 tael, un nome (3-20 lettere, unico fra i tre regni) e uno stemma. Una casata è di un regno solo, come i gruppi. Fino a trenta.
- **Ruoli**: un capo, gli anziani (invitano, mandano via i membri, scrivono in bacheca, muovono i tael), i membri. Se il capo se ne va il comando passa da sé all'anziano, o al membro, che ha portato più onori. L'ultimo che
  esce la scioglie, ma prima svuota il forziere.
- **Forziere** in comune, da Ume: da 16 a 48 caselle col grado, i tael, e il registro di chi ha messo e chi ha preso (sessanta righe). Alla nascita prendono solo capo e anziani (gli altri mettono e non prendono, nemmeno
  scambiando di posto due cose); il capo può dare le chiavi a tutti.
- **Onori**: una Prova finita (6 + sigillo), un boss del mondo (20), un Esattore (50), un obelisco (3). Fatte insieme valgono di più (`insieme`: in due 2,5 volte, in cinque 7). Fanno salire i **dieci gradi**: vessillo in sella
  al 2, forziere più grande, esperienza in più accanto a un altro della casata (dal 4: +4% … +12%), metà gabella al mercato al 7, frangia d'oro al 10.
- **Tre impegni a settimana**, a misura di quanti si vedono davvero negli ultimi quattordici giorni (`misuraCasata`): chi è solo non riceve cose da fare in due, chi è basso non riceve Prove. Il premio va nel forziere; se è pieno
  aspetta (`att`). Cambiano il lunedì, come i cofani e l'Arena.
- **Lo stendardo che chiama** (`/aduna`, o il pulsante): lo si pianta dove si è, resta quaranta secondi, e chi è in linea può arrivare lì accanto. Non da dentro una Prova né dall'Arena, non mentre si combatte, e nelle mappe
  lontane solo col livello che serve. Uno ogni dieci minuti.
- **Chat**: `%testo` oppure `/c testo`.

## Com'è fatto
- `shared/casata.js` dati e testi · `server/casata.js` le regole; la casata sta in `db.data.casate`, sul personaggio c'è solo `ch.cas`. Quello che succede nel mondo arriva da un gancio solo, `casataFatto(chi, onori, impegni, frase)`,
  chiamato da `completeTrial`, `mobDie`, `bossMondoMorto`, `vinciIncursione`.
- Nelle informazioni di chi gioca `cas` = { n, s, g }: stemma accanto al nome, casata scritta sotto da vicino, vessillo in sella.
- **Stemmi**: `[figura, scudo, campo, segno]`, indici nei salvataggi: si aggiunge **in coda**. Le 24 figure e gli 8 scudi li disegna `tools/godot/stemmi.py` (mezzo minuto) in una tavola sola, `texture/stemmi.png`; in due
  dimensioni li colora `stemma.gd`, sulle stoffe `vessillo.gdshader`, che sta fuori dalla traduzione nello stile antico perché lo stemma dev'essere nitido. Sono nostri, nel genere degli stemmi di famiglia giapponesi. Una prima
  versione del tuono, quattro spirali in giro attorno a un centro, ricordava un simbolo da non usare: attenzione alle figure che girano a quattro.
- **Stendardi** (`vessillo.gd`, forme da `tools/effetti/vessillo.py`): piantato, davanti alla sala, in sella. Davanti alla sala ci sono quattro pietre (`VILLAGE_LAYOUT.elementi`, tipo `zoccolo`): vuote finché nel regno non c'è una
  casata; la più grande ne prende due dal quinto grado. In sella il vessillo sta da una parte, così la schiena resta scoperta, e al galoppo si distende.
- **Client**: `casata.gd` (stato, domande, stendardi, trascinamenti), `finestra_casata.gd` (tasto {casata} = P), `forziere_casata.gd`.

## Provarla
- `node tools/prove/casata.mjs` (74, orologio finto). A mano: `/casata fonda Tre Lanterne 7 5 7 4`, `grado 10`, `impegno`, `onori 100`, `membro Nome`, `stendardo`, `sciogli`; in «Prova tutto» il capitolo «Casata».
- Al banco: `prova_hud --mostra=casata_nuova|casata|casata_gradi|casata_forziere|casata_stemma`.
- **Mai provato**: con persone vere, e quanto ci mette una casata vera a salire (coi numeri di oggi: grado 5 in una decina di giorni per quattro amici che fanno una Prova al giorno e mantengono gli impegni, grado 10 in tre mesi).

## I buchi chiusi prima della beta (31 dicembre)
- **Sciolta e rifondata.** Gli impegni erano della casata: chi la scioglieva (uscendo per ultimo) e ne fondava un'altra riceveva tre impegni nuovi nella stessa settimana, 34.000 tael netti a giro più sigilli ed
  essenze. Ora **i premi si contano sul personaggio**: `ch.impSett = { s, n }`, al più tre a settimana (`PREMI_A_SETTIMANA`), in qualunque casata. Quando Ume mette un premio nel forziere lo ha avuto ognuno di
  quelli che ci sono dentro (`contaPremio`), e **un impegno lo chiude solo chi ha ancora premi da avere**: sennò resta a un passo dalla fine (`avantiImpegno`, `chi`), lo si dice nella chat della casata, e lo
  chiude il primo che ne ha ancora, o il lunedì. Una casata che non ha mai cambiato gente non se ne accorge. Il premio grosso viaggia col terzo impegno: non ha un conto suo.
  (`ch.imp` è già delle Imprese: per questo il campo si chiama `impSett`.)
- **Rifondarla non cambia gli impegni**: escono da chi fonda (`c.seme`), non dal numero della casata. Prima 15.000 tael bastavano a rifare il sorteggio finché non uscivano tre impegni comodi.
- **La misura al primo sguardo.** In otto si usciva in sette la domenica, il lunedì chi restava guardava (quote da uno: 60 raccolte invece di 270) e gli altri rientravano. Ora chi entra a settimana cominciata fa
  **crescere** le quote degli impegni non ancora mantenuti (`rimisuraImpegni`, da `mettiInCasata`); non scendono mai. Chi fonda da solo e poi invita gli amici le vede salire: è voluto.
- **Il forziere di chi è appena entrato.** Nasceva con `pr: 'tutti'`: un invitato entrato da un secondo poteva portarsi via tutti gli oggetti (i tael no). Ora nasce con `pr: 'anziani'`, e il capo allarga con «chiavi».
  Le casate che esistono già restano come sono.
- **Eliminare l'ultimo personaggio di una casata** faceva sparire forziere e tesoro, cosa che «esci» impedisce: ora il server rifiuta finché non sono vuoti (`casataTrattiene`, vedi `note/server.md`).
- **Prova**: in `tools/prove/economia.mjs`, capitoli «La casata sciolta e rifondata» e «La misura degli impegni»; `casata.mjs` ora ne ha 75.
- **Resta aperto**: in tanti ci si può ancora dividere in casate da uno, ognuna coi suoi tre impegni a quote da uno (è così da sempre: i premi sono per casata), e se a rifondare è un altro del gruppo
  gli impegni cambiano (ma i premi no: li ha già avuti chi c'era). Con persone vere non l'ha provato nessuno.
