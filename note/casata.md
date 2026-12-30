# La casata

Richiesta dell'autore (30 dicembre): «procedi con casata, mercato e mestieri». Nel mondo degli Esattori un nome si può portare via a chiunque l'abbia firmato da solo: la casata è l'unica firma che
nessuno può riscuotere, perché è di più persone insieme. La tiene la **Vecchia Ume**, Registro delle Casate, davanti alla sala grande di ogni villaggio.

## Come funziona
- **Fondarla**: livello 15, 15.000 tael, un nome (3-20 lettere, unico fra i tre regni) e uno stemma. Una casata è di un regno solo, come i gruppi. Fino a trenta.
- **Ruoli**: un capo, gli anziani (invitano, mandano via i membri, scrivono in bacheca, muovono i tael), i membri. Se il capo se ne va il comando passa da sé all'anziano, o al membro, che ha portato più onori. L'ultimo che
  esce la scioglie, ma prima svuota il forziere.
- **Forziere** in comune, da Ume: da 16 a 48 caselle col grado, i tael, e il registro di chi ha messo e chi ha preso (sessanta righe). Il capo può dare le chiavi ai soli anziani: gli altri mettono e non prendono, nemmeno
  scambiando di posto due cose.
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
