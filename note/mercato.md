# Il Mercato delle Lanterne

Secondo dei tre sistemi chiesti il 30 dicembre («procedi con casata, mercato e mestieri»). Sei banchi lungo la strada che entra dalla porta grande, uguali nei tre regni: i mercanti girano, e non hanno regno.

## Come funziona
- **Vendere** (pagina «Le tue cose»): otto cose a testa, un prezzo l'una, anche una parte di un mucchio. L'oggetto lascia la borsa e resta in vendita cinque giorni, anche se si spegne il gioco. Quello che non va via
  torna nella cassa.
- **La cassa**: i tael del venduto e le cose tornate aspettano lì; si ritirano da un banco qualunque, in uno qualunque dei tre villaggi. Entrando nel mondo una riga dice quanto c'è.
- **Gabella** del 5% su quello che si vende, metà per una casata dal settimo grado. È l'unico tael che esce dal gioco col mercato: se i prezzi salgono si alza quella (`MERCATO.gabella`).
- **Comprare** (pagina «I banchi»): cerca per nome o per venditore, prima quello che la propria classe usa. Se il prezzo è cambiato fra quando lo si è visto e quando si compra, non si compra (`p` nel messaggio).
- **Un pezzo epico** messo in vendita lo grida la Banditrice Nao a tutti (al più uno ogni venti secondi).
- **I forestieri**: ogni giorno tre su sei (`forestieriDi(giorno)`, uguale per tutti), dietro ai primi tre banchi di ogni villaggio. Vendono quantità contate (in tutto il server) e **cercano** due materiali che pagano cinque o
  dieci volte il mercante, un tanto a testa (per **account**) al giorno: così il mercato serve anche in quattro amici, e lo zaino pieno di zanne vale qualcosa. Il Cieco ha quattro lame epiche già battute, una sola di ognuna. **Tre Monete** vende
  sacchetti chiusi: un pezzo della propria classe e del proprio livello, di rarità a sorte (38 comuni, 32, 20, 8,5 epici, 1,5 leggendari su cento), dodici al giorno.

## Com'è fatto
- `shared/mercato.js` dati · `server/mercato.js` regole. Tutto sta in `db.data.mercato`: `v` quello che è in vendita, `casse` per personaggio, `prezzi` l'ultimo di ogni cosa, e il giorno dei forestieri. Ogni passaggio di mano è
  una funzione sola che controlla lo spazio prima di toccare qualcosa: un oggetto sta sempre in un posto solo (lo conta la prova).
- **Quello che «vale poco»** (`nv: 1` sul pezzo): la roba dei sacchetti, le lame del Cieco e i pezzi su misura il mercante dei villaggi la paga un ventesimo (`MERCATO.poco`). Senza, dal livello 30 in su comprare e
  rivendere rendeva il doppio o il triplo della spesa, all'infinito. Fra giocatori valgono quanto si vuole. Chi aggiunge un modo di avere armi e vesti pagando in tael deve metterci `nv`.
- Un prezzo dei forestieri si cambia con attenzione: nessuno deve **cercare** una cosa a più di quanto un altro la **vende**, sennò si gira all'infinito fra i due. Lo controlla `mercato.mjs`.
- I banchi sono **entità** (ruolo `banco`, campo `ban` = nome, stemma, forestiero, sei cose in mostra): quando chi vende cambia si rimandano da sé (`vestiBanchi`).
- **Si vede** (`banco_mercato.gd`): un carretto a mano fatto coi mattoni dei villaggi (`cantiere.gd`), il telo a strisce nei due colori dello stemma di chi vende, l'insegna, una lanterna, e sopra le cose vere
  (`OggettoTerra.in_mostra`): le armi in piedi dietro, il resto davanti. **Ogni forestiero ha il suo mestiere intorno** (`_di_chi`): sacchi di spezie e trecce d'aglio, ferro e catene, tre grosse monete sopra il telo,
  tende nere e candele, lame appese e un campanello, pezze di stoffa e un filo di bottoni. Senza nessuno resta il telo legato. Sulla strada un filo di lanterne a zigzag (`villaggio.gd`, `mercato()`).
- Chi sta dietro ai banchi, Nao e la Vecchia Ume hanno un aspetto loro: tabella `SU_MISURA` in `entita.gd`.
- **Finestra** `mercato.gd`, tre pagine; col mercato aperto il clic destro sulla borsa sceglie la cosa da vendere. Il sacchetto si apre su un palco suo (`Palco`): più è raro, più si scuote.

## Provarlo
- `node tools/prove/mercato.mjs` (37, con l'orologio finto). A mano: `/presso banditore`, `/mercato prova`, `/mercato giorno`, `/mercato venduto`; in «Prova tutto» il capitolo «Mercato».
- Al banco: `prova_hud --mostra=mercato|mercato_forestieri|mercato_tue|mercato_sacchetto`; i banchi `prova_statue --cosa=banco:vuoto,banco:tuo,banco:cieco`, il mercato intero `GENTE=kin+vedova+bottone tools/banco/villaggio.sh tigre nome 13,22 "mercato1,0.4,21.8,1.9,-9,17.2,1.2"`, la gente `--cosa=png:forestiero:vedova`.
- **Mai provato**: i prezzi, con gente vera. Quelli di partenza sono ragionati sui guadagni di una Prova, non misurati.

## I buchi chiusi prima della beta (31 dicembre)
Il collaudo ha cercato modi di fare tael dal niente. **La regola che ne esce: nessuno deve cercare una cosa a più di quanto costa procurarsela, smontaggio compreso.** Non basta guardare chi
vende e chi cerca la stessa cosa: bisogna guardare anche in che cosa una cosa si *trasforma* (il fabbro la smonta, una ricetta la consuma).
- **La zecca dei sandali.** Mastro Weng vendeva i Sandali a 80 tael, il fabbro li smontava gratis in un Minerale di Ferro, Kin lo Zoppo pagava il ferro 320: da 300 a 9.900 tael in un giorno senza uscire dal
  villaggio, a qualunque livello. Chiuso da tre parti: quello che si compra da un mercante nasce `nv` (`onBuy`), e così il **corredo di chi nasce** (`newCharacter`: sennò un personaggio creato e smontato
  era ferro gratis); **un pezzo `nv` il fabbro non lo smonta** (`onSalvage`: lo dice e lo lascia com'è, le gemme escono con lo Scalpello); il **«tanto a testa» dei forestieri è per account**
  (`contoDi`, chiave di `presi`: `account/forestiero/oggetto`), sacchetti compresi, perché coi personaggi usa e getta ognuno aveva il suo.
  Chi aggiunge un modo di avere armi e vesti *senza fatica* (coi tael, o gratis) deve metterci `nv`; quello che si trova a caccia, nelle Prove, nei cofani e nelle missioni no.
- **«Vendi i comuni»** (`vendiComuni`, `server/sociale.js`) non guardava `nv` e pagava un pezzo comune di un sacchetto venti volte «Vendi»: al livello 60 rivendere il contenuto dei sacchetti rendeva dal 97% al
  107% della spesa, coi leggendari in regalo. Ora i due pulsanti fanno lo stesso conto.
- **I conti dei sacchetti** (1.800 a livello; il contenuto liquidato nel modo migliore fra «smontato e dato a Kin» e «venduto al mercante», leggendari tenuti):
  prima livello 1: 660 → 1.070 (+62%) · 2: 920 → 1.126 (+22%) · 3: 1.180 → 1.049 · 30: 8.200 → 4.029 · 60: 16.000 → 15.478; dopo 2, 2, 2, 505 e 2.896 tael. Non è servito un prezzo minimo.
- **I forestieri per posizione.** `prendi` e `dai` mandavano solo la posizione nell'elenco: se un altro comprava una lama del Cieco l'elenco scivolava e si pagava quella accanto (78.900 tael al posto di 44.500), e a
  mezzanotte, con la finestra aperta, lo stesso clic vendeva al forestiero un'altra cosa. Ora il messaggio porta anche **l'oggetto e il prezzo visti** (`o`, `p`: `mercato.gd`, `_vende` e `_vuole`); se non
  coincidono (o mancano) il server non fa niente, dice «Il banco è cambiato: guarda di nuovo» e rimanda l'elenco. Vale anche per il sacchetto, il cui prezzo sale col livello.
- **Eliminare un personaggio** con merce al banco o incassi nella cassa li faceva sparire (la conferma parla solo di borsa ed equipaggiamento): ora il server **rifiuta** e dice che cosa fare prima (`nonSiElimina` →
  `mercatoTrattiene`; vedi `note/server.md`). All'avvio `mercatoPulisci` toglie dai banchi la merce di chi non esiste più (un archivio di prima, o il server caduto a metà): chi la comprava non pagava nessuno.
- **Prova**: `node tools/prove/economia.mjs` (50, orologio finto; ogni verifica falliva sul codice di prima). `mercato.mjs` ora ne ha 39.
- **Resta aperto, e va saputo**: un pezzo `nv` portato a +7 o più non rende nemmeno i frammenti del potenziamento (prima smontarlo ne rendeva una parte): è il prezzo della regola semplice. I prezzi veri, con
  gente vera, non li ha ancora provati nessuno.
