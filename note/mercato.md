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
  dieci volte il mercante, un tanto a testa al giorno: così il mercato serve anche in quattro amici, e lo zaino pieno di zanne vale qualcosa. Il Cieco ha quattro lame epiche già battute, una sola di ognuna. **Tre Monete** vende
  sacchetti chiusi: un pezzo della propria classe e del proprio livello, di rarità a sorte (38 comuni, 32, 20, 8,5 epici, 1,5 leggendari su cento), dodici al giorno.

## Com'è fatto
- `shared/mercato.js` dati · `server/mercato.js` regole. Tutto sta in `db.data.mercato`: `v` quello che è in vendita, `casse` per personaggio, `prezzi` l'ultimo di ogni cosa, e il giorno dei forestieri. Ogni passaggio di mano è
  una funzione sola che controlla lo spazio prima di toccare qualcosa: un oggetto sta sempre in un posto solo (lo conta la prova).
- **Quello che «vale poco»** (`nv: 1` sul pezzo): la roba dei sacchetti, le lame del Cieco e i pezzi su misura il mercante dei villaggi la paga un ventesimo (`MERCATO.poco`). Senza, dal livello 30 in su comprare e
  rivendere rendeva il doppio o il triplo della spesa, all'infinito. Fra giocatori valgono quanto si vuole. Chi aggiunge un modo di avere armi e vesti pagando in tael deve metterci `nv`.
- Un prezzo dei forestieri si cambia con attenzione: nessuno deve **cercare** una cosa a più di quanto un altro la **vende**, sennò si gira all'infinito fra i due. Lo controlla `mercato.mjs`.
- I banchi sono **entità** (ruolo `banco`, campo `ban` = nome, stemma, forestiero, sei cose in mostra): quando chi vende cambia si rimandano da sé (`vestiBanchi`).
- **Si vede** (`banco_mercato.gd`): un carretto a mano scolpito (`tools/effetti/mercato.py`, 23 s), il telo a strisce nei due colori dello stemma di chi vende, l'insegna, una lanterna, e sopra le cose vere
  (`OggettoTerra.in_mostra`): le armi in piedi dietro, il resto davanti. Senza nessuno resta il fagotto legato. Sulla strada un filo di lanterne a zigzag (`villaggio.gd`, `mercato()`).
- Chi sta dietro ai banchi, Nao e la Vecchia Ume hanno un aspetto loro: tabella `SU_MISURA` in `entita.gd`.
- **Finestra** `mercato.gd`, tre pagine; col mercato aperto il clic destro sulla borsa sceglie la cosa da vendere. Il sacchetto si apre su un palco suo (`Palco`): più è raro, più si scuote.

## Provarlo
- `node tools/prove/mercato.mjs` (37, con l'orologio finto). A mano: `/presso banditore`, `/mercato prova`, `/mercato giorno`, `/mercato venduto`; in «Prova tutto» il capitolo «Mercato».
- Al banco: `prova_hud --mostra=mercato|mercato_forestieri|mercato_tue|mercato_sacchetto`; i banchi `prova_statue --cosa=banco:vuoto,banco:tuo,banco:cieco`, la gente `--cosa=png:forestiero:vedova`.
- **Mai provato**: i prezzi, con gente vera. Quelli di partenza sono ragionati sui guadagni di una Prova, non misurati.
