# I Segreti della Via

30 dicembre. L'autore chiede «continuiamo con lo sviluppo, cosa manca per renderlo un gioco completo». Guardando che cosa succede livello per livello il buco più grosso era questo: **l'ultima tecnica si impara
al 15, che si raggiunge in poco più di un'ora; da lì al 64 non s'imparava più niente**. Si trovavano pezzi migliori e basta. I Segreti sono scelte vere, una ogni dieci livelli, che cambiano **come** si usano le
tecniche che si hanno già. Nessun tasto in più.

## Come funzionano
- Quattro gradini, **20, 30, 40 e 50**; a ognuno tre possibilità, se ne tiene una. Il 20, il 40 e il 50 sono della Via (i colpi di sempre; la mossa; il colpo finale), il 30 di tutta la classe (scatto,
  interruzione, pelle). Ottantaquattro in tutto.
- **Al 60 il Segreto ritrovato** (31 dicembre): se ne riprende uno fra quelli lasciati indietro, di qualunque gradino. Uno solo, uno per Via (`ch.rit`), e si cambia come gli altri. Due che dicono il
  contrario insieme non stanno (campo `contro`, calcolato: chi allarga e chi stringe la stessa cosa, come *Temporale* e *Grandine*). Nella pagina le carte non scelte hanno un tasto «riprendi».
- A ogni gradino i tre servono a cose diverse: uno per i **branchi**, uno per i **duelli** (élite, boss, un nemico solo), uno per **restare in piedi**, muoversi, o il gruppo.
- Si scelgono nella finestra Abilità (K), pagina **Segreti**, e si cambiano quando si vuole, gratis: basta non stare combattendo. Cambiando Via si ritrovano quelli scelti per lei.
- Che ce n'è uno da scegliere lo dicono: l'avviso al passaggio di livello, il numero sul tasto del menu (il libro si apre già su quella pagina), il Maestro del villaggio (se non ha una missione da dare: quella
  viene prima). A chi sceglie resta la frase del Maestro, che è solo di quel Segreto (`detto`).

## Dove stanno le cose
| | |
|---|---|
| `shared/segreti.js` | nomi, testi, detti, numeri; gli effetti che mettono addosso (`BUFFS_SEGRETI`); `fondi`, che unisce i pezzi ai numeri di partenza |
| `server/segreti.js` | i numeri già fusi (`segretiDi(p)`), le regole di chi ne ha una (`REGOLE`), la scelta, `/segreto` |
| `godot/script/segreti.gd` | la stessa fusione per chi gioca (`Segreti.tecnica(id)`, `Segreti.motore(via)`), e come si vedono (`succede`) |
| `godot/script/pagina_segreti.gd` | la pagina e la scheda |
| `tools/prove/segreti.mjs` | i dati, la scelta, e **tutti e ottantaquattro uno per uno**, più quello ritrovato |

**Per chi scrive regole**: i numeri di chi gioca non si leggono più da `VIE[...]` o `SKILLS[...]`. Sul server `motore(p)`, `maestria(p)`, `segniDella(p)`, `tecnicaDi(p, sid)`, `durataDi(p, effetto)`; nel client `Segreti.tecnica`
e `Segreti.motore`. Chi legge la tabella nuda dà a tutti i numeri di chi non ha Segreti (e l'arma leggendaria che cambia la stessa tecnica si perde).

Nei salvataggi: `ch.sg`, l'elenco degli id scelti, anche dell'altra Via, e `ch.rit`, quello ritrovato di ogni Via. Quelli che valgono li decide `segretoVale`. Nel messaggio `me` ci sono `sg` e `rit`; la scelta è `{ t: 'segreto', id }`, con `rit: 1` per riprenderlo. Sul server `segretiScelti(p)` sono quelli dei gradini, `segretiAttivi(p)` anche quello ritrovato.
Una tecnica allargata (`radius`, `waves`) la dice a tutti il messaggio `sk` (`ra`, `on`): chi guarda vede la Danza larga com'è.

## Farne uno nuovo
1. Una voce in `shared/segreti.js`. Se basta cambiare numeri (`sk`, `motore`, `maestria`, `segni`, `durate`) è finito. Il testo deve dire i numeri veri: la prova lo controlla.
2. Se fa qualcosa di suo, una voce in `REGOLE` con lo stesso id; i suoi numeri stanno in `n`.
3. Se si vede, un caso in `Segreti.succede`, con le cose vere della classe (una pietra che parte, una catena che si stringe, un pezzo d'osso). Se è solo un numero no.
4. La prova sua in `segreti.mjs` (alla fine si controlla che siano state provate tutte), poi `npm run godot:dati`.
5. `node tools/sim/confronta.mjs segreti --vie messe` (`--forza 3 --solo difesa` per quelli che servono quando si è colpiti).

## Quanto valgono (bot, livello 45, uno alla volta)
Nel loro campo: **duelli fra +3 e +7%** contro un boss, **branchi fra +2 e +9%** su branchi di cinque. Tutti e tre insieme: contro un boss +11/18% (il Trapasso, che cura, resta com'era), sui branchi +5/12%.
Con nemici che picchiano il triplo: Pelle di Folgore −24% di danni subiti, Fumo Addosso −20%, Pane Rosso e Pelle Dura dimezzano le cadute.
- La vita dei boss e delle incursioni **non è stata rialzata**: chi ha i tre Segreti fa uno scontro un po' più corto. Da rivedere quando ci avrà giocato qualcuno.
- *Fino all'Osso* sul banco segna zero, perché lì la Postura non cala: toglie quanto un colpo finale, e in gruppo serve a tutti.
- *Coppa Comune*, *Due Gabbie*, *Quarto Filo* contano solo in compagnia: da soli non si misurano.

## Che cosa si è capito facendoli
- Un Segreto «per i duelli» non deve rendere di più anche sui branchi: *Dentro il Lampo* dava il 30% a tutta la Lama del Tuono, che prende tutti i carichi, e batteva quello per i branchi. Adesso vale solo per chi si ha davanti (`primoDmg` in BUFFS).
- Se i nemici del banco hanno tutti la stessa vita conta solo se ne servono quattro giri o cinque: +10% di danni non si vedeva. Adesso ognuno ha la sua (`veloce.mjs`).
- Ogni tanto nel minuto simulato compariva un **boss del mondo** e il bot gli correva dietro: una prova su dieci usciva dimezzata. Tolto da `veloce`, `otto` e `compagnia`.
- La Folgorata sui branchi conta poco (un decimo dei danni): per sentire *Folgore Affamata* il salto ha dovuto raddoppiare.

## Il gradino del 50: il colpo finale (31 dicembre)
Nati da «il leveling com'è, bello divertente?»: dal 40 in su non si sceglieva più niente per nove ore (`note/crescita.md`, in fondo). Ventiquattro, tre per Via, tutti sul colpo finale. Misurati coi bot al livello 55
(`confronta.mjs segreti --gradino 50 --livello 55`), nel loro campo: duelli fra +6 e +13%, branchi fra +8 e +15%, difesa fra −17 e −55% di danni subiti contro nemici normali (la metà se picchiano il triplo).
- **Una seconda cosa che succede deve arrivare dopo la prima.** *Un Altro Giro* e *Mezzaluna* partivano a sei decimi dal lancio, e a schermo si sovrapponevano al colpo che le faceva nascere: nove decimi si leggono «uno… due».
- **Dietro al bersaglio non c'è mai nessuno.** La prima *Valanga* rotolava avanti: sul banco faceva +0%, perché il branco sta addosso a chi gioca, non oltre il nemico. Adesso travolgono le pietre che tornano, e passano in mezzo a tutti.
- **Uno scudo a ogni colpo finale è fortissimo** anche piccolo: *Dietro al Rombo* al 15% toglieva il 97% dei danni, ed è finito al 4.
- Quelli di chi cura (*Vasi Comunicanti*, *L'Ultima Anima*) da soli non si misurano: la prova controlla che curino quanto dicono.

**Per dopo**: nessuno ne ha ancora giocato uno con le mani.
