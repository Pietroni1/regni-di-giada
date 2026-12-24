# Gesti d'attacco

Richiesta dell'autore (23 dicembre): «migliora anche le animazioni, in termini di attacco e la velocità di animazione di attacco che è molto alta».

## Che cosa non andava
Ogni gesto veniva schiacciato dentro 0,8 s (uno di 2 s girava a due volte e mezzo), ripartiva ogni 0,5-0,9 s e veniva tagliato da quello dopo senza
sfumatura; quelli corti erano mezzi gesti senza il ritorno. Tutte le tecniche usavano a caso i gesti dell'attacco normale. L'arciere e il Mistico,
fra un colpo e l'altro, restavano immobili nella posa del tiro.

## Le regole
- **Un gesto ha tre tempi**: si carica (lento, si legge che cosa sta per fare), colpisce (un decimo di secondo: è l'unica parte veloce), si ricompone.
  Il peso viene dal corpo: bacino e busto partono prima del braccio, un piede si pianta, la testa resta sul bersaglio.
- **Si vede alla velocità in cui è disegnato.** Il client lo accelera solo se chi colpisce ha meno tempo di quanto il gesto ne chiede per arrivare a
  `libero` (non a `dura`: la coda, dove ci si ricompone, si può tagliare), e mai oltre 1,35 volte. Gli attacchi normali vanno sempre a velocità naturale.
- **Chi taglia un gesto ancora in corso entra più dolce** (fino a 0,18 s, mai più di quattro decimi della sua carica); da fermi bastano 0,1 s.
- **Parte e finisce nella posa di guardia** della sua arma: così due gesti qualsiasi si attaccano. Il bacino torna dov'era (mai spostamenti che restano).
- **Mentre si cammina o si è in sella** vale solo dalla vita in su: il gesto deve reggere anche senza le gambe.
- Chi gioca lo guarda **di spalle**: un gesto che si legge solo di fronte non serve. Braccia larghe, archi ampi, mai mani nascoste dal corpo.
- Mentre è in corso il gesto di una tecnica, l'attacco normale non ne ha uno suo: il suo colpo arriva insieme a quello della tecnica.

## Le misure
Stanno in `godot/dati/gesti.json` (persone, scritte da `tools/gesti/genera.py`) e `godot/dati/gesti_bestie.json` (bestie e mostri, chiave `famiglia:azione`,
per esempio `lupo:attacco`); le legge `Gesti.di(nome, famiglia)`. In secondi, alla velocità in cui il gesto è disegnato:

| campo | che cosa |
|---|---|
| `dura` | quanto dura tutto |
| `segni` | quando arriva a segno: uno o più istanti (lì cadono numero, scintille, suono) |
| `libero` | da quando può partirne un altro senza tagliare niente che conti (di solito: `segno` + 0,35) |
| `scia` | [da, a]: quando l'arma lascia la scia |
| `due` | [da, a]: quando la mano sinistra sta sull'impugnatura (spada e bastone a due mani: `PosaArma` ce la porta con precisione) |
| `corda`, `freccia` | [da, a]: quando la mano destra tiene la corda dell'arco (a = scocca); da quando la freccia è in mano |
| `intero` | fino a quando il gesto comanda anche le gambe pure se si cammina (scatti, salti, giri su sé stessi) |

| | quanto dura | quando arriva a segno |
|---|---|---|
| attacco normale: spada, arco, bastone | 1,2-1,4 | 0,42-0,50 |
| attacco normale: pugnali, pugni | 0,9-1,05 | 0,28-0,36 |
| colpo base di una tecnica | 1,0 | 0,30-0,38 |
| finale (colpo potente) | 1,2-1,35 | 0,42-0,52 |
| mossa libera (interruzione, scatto) | 0,75-0,9 | 0,18-0,28 |
| Suprema | 1,6-2,2 | come dice la sua regia |
| bestie | 0,9-1,2 | 0,38-0,50 |

I nomi: `guardia_spada|pugnali|arco|pugni|bastone` (ad anello), attacchi normali `spada_1…3`, `pugnali_1…3`, `pugni_1…4`, `arco_1`, `bastone_1…2`, ogni
tecnica col suo id (`squarcio`), `id__arco` se con l'arco il gesto è un altro, `lancio` (ad anello, mentre si prepara un incantesimo), `sella_ARMA` in sella.

## Come si vedono nel gioco
- **Orologio**: `Gesti.ora()` (millisecondi di gioco, avanza coi fotogrammi: `rete.gd`), non `Time.get_ticks_msec()`: con le immagini lente gesto, scia e
  suono restavano sfasati.
- **La regia aspetta il gesto**: effetti, suoni e numeri di una tecnica partono dopo `Personaggio.ritardo(id, SuoniLotta.ARRIVO[id])`, così il loro colpo cade
  sul `segno` del gesto. `fx.tecnica` prende la mano com'è in quell'istante (`Personaggio.da_dove`: cima del bastone, arco, lama, in mezzo ai pugni).
- **Camminando e in sella** il gesto vale dalla vita in su; le ossa della schiena sono disegnate sopra il bacino del gesto, perciò `_dopo_animazione`
  torce la vita di quanto manca (al più 80 gradi). Con `intero` il gesto tiene anche le gambe; in sella vuol dire **in piedi sulla sella**
  (`Personaggio.ritto`, `Entita._siedi`), come nel Balzo della Gru e nella Ruota del Sole.
- **Scatti** (`Entita.scatta`): il server sposta subito chi scatta, il client lo fa correre dal punto di partenza in 0,22 s (0,28 in sella; i calci volanti
  in arco), con la visuale che lo segue; quello che si lascia dietro (aria, copie di sé) lo fa `Effetti.scatto` (`note/effetti.md`). I teletrasporti restano dov'erano finché il gesto non arriva a segno, poi sono di là: a scorrere è solo la
  visuale. Durante lo scatto l'arma non lascia la scia.
- **Le persone che preparano un colpo** (briganti, guardie, armigeri: il `cast` dei mostri a due gambe) caricano con l'arma: `Personaggio.carica_colpo(ms,
  area)` prende la carica di un gesto vero (`CARICHE`: una per i colpi ad area, una per quelli mirati), la **tiene** tremando e la scarica nell'istante in
  cui il server fa partire il colpo. Interrotti, smettono subito. Arma senza carica sua: `lancio`.
- Si guardano col banco: `tools/banco/scena.sh prova_gesti` (a piedi, `--corsa=1`, `--sella=20`), poi nel gioco vero.

## Bestie
Quadrupedi (`animali.glb`, `mostri.glb`), creature importate (`creatura_*.glb`) e figure mosse da codice (lanterne, ombre, armi erranti, funghi, serpi).
Ognuna ha **due attacchi che si alternano**, sobbalzo, morte, e un `lancio` suo se nei dati ha un `cast`.

**Dove si disegnano**
- I modelli: `tools/gesti/bestie.py`, una tabella di pose per gesto (istruzioni in testa al file). Riscrive nei `.glb` di `client/assets/` **solo le
  animazioni** e misura i tempi in `gesti_bestie.json`; poi `npm run --silent godot:dati` e `tools/banco/importa.sh`. **Chi rifà un modello in Blender**
  (`animali.py`, `mostri.py`, `importa_creature.py`) **deve rilanciarlo**, sennò tornano gli attacchi vecchi (`--controlla`: i file sono a posto?).
- Le figure da codice: `gesti` dice quanto dura e quando arriva a segno; la madre (`Mostri.Fluttuante`) conta i tre tempi (`carica`, `affondo`, `segue`,
  `torna`) e ogni figura ci sposta i suoi pezzi.

**Come si guardano**
- `python3 tools/gesti/bestie.py --foglio=cartella lupo:attacco`: il disegno in due secondi, senza Godot.
- `RIS=1800x1700 tools/banco/scena.sh bestiario nome --lista=lupo --striscia=attacco,attacco_2 --viste=lato,davanti`: la figura vera ferma a dodici istanti,
  il pallino rosso sulla bocca o sulla zampa quando arriva a segno. `--striscia=lancio,colpito,morte --colonne=8 --istanti=8`; `--corsa=4`: mentre insegue.
- `tools/banco/bestie.sh`: i gesti senza immagini, in mezzo minuto: scatti, tempi, lanci, corsa che riprende, chi è ucciso resta a terra. Dopo ogni ritocco;
  `bestie.sh ogni` (da uno a quattro minuti) passa tutti i mostri che non sono persone.
- Nel gioco: `/spawn tipo n raggio`. Lupi, cinghiali, orsi e scimmie semplici sono tranquilli (`aggro: 0`): finché non li si colpisce non attaccano.

**Come si comportano nel gioco** (`bestia.gd`)
- Il server non ferma chi attacca: se il bersaglio scappa il mostro lo insegue a metà del gesto (0,5-2 m). Perciò le zampe corrono sotto l'attacco (`Zampe`):
  chi morde corre con tutte e quattro, e del gesto restano collo, testa e bocca; chi colpisce con una zampa corre con quelle che il gesto non stacca da terra
  (`alza` nelle misure). Dato il colpo, si torna alla corsa senza finire di ricomporsi.
- Nelle tabelle di `bestie.py` un comando non nominato in una posa **si interpola** fra quelle che lo nominano: la zampa che regge il peso vuole `_s: 0` e `_f: 0` scritti
  in ogni posa in cui poggia, sennò con zampe grosse le dita vanno 4-6 cm sotto terra. `aggiusta(g, (istante, {comandi}), …)` ritocca pose singole;
  `MORTE_PESANTE` è per chi ha zampe grosse; `cade` negativo per chi ha una criniera dura, che si schiaccia (il leone).
- **Passo e corsa** delle bestie di `mostri.glb` li disegna `tools/gesti/andature.py` e li scrive `bestie.py`: non pose ma ruote (quando tocca, quanto resta e
  dove poggia ogni zampa) più le onde del corpo. Prima la zampa a terra scivolava in avanti e affondava di 5-12 cm; ora affonda meno di 1,5 cm e pattina meno
  di 5. Ogni andatura ha nelle misure la sua velocità, `va` (metri al secondo della zampa piantata, a ritmo 1 e grandezza 1): il client ci regola il ritmo e
  sceglie fra passo e corsa (`Bestia.andatura`, `ritmo_di`), così nessuno pattina e un gigante insegue al passo. Le spalle scivolano sul torace: la loro traccia
  di posizione sta in tutte le azioni, spostata di un decimo di millimetro, sennò Godot butta quella ferma e la spalla resta dov'era. `bestie.sh` misura
  affondo, pattinata e ritmo di ogni mostro.
- Il `lancio` dura quanto dice il server: si carica, **tiene** la posa fra i due istanti di `tieni` (trema) e scatta quando il colpo parte.
- Un colpo preso correndo o attaccando non gli cambia il gesto: cede la schiena (`Scossa`); da fermo fa `colpito`. I grandi cedono meno.
- Due compagni che partono nello stesso istante fanno uno un attacco e uno l'altro (`Bestia.non_in_coro`), sennò per tutto lo scontro sembrano allo specchio.
- Chi muore a metà di un attacco si ferma dov'è e da lì cade. Il server toglie il corpo 2,5 s dopo il colpo mortale: una morte dura al più 2 s, e
  nell'ultimo mezzo secondo il corpo affonda nell'erba (`Entita._affonda`).

**Lezioni**
- **Il segno si misura**: è l'istante in cui la bocca o la zampa vanno più forte in avanti, un fotogramma prima del punto più lontano.
- La carica si legge dalla **sagoma** (il lupo si schiaccia, l'orso si alza, il cinghiale abbassa la testa): muovere solo il collo da lontano non si vede.
- Fra la carica e lo scatto un attimo di **fermo** (0,05-0,08 s): fa pesare il colpo più della velocità.
- Le zampe che non colpiscono restano piantate; quella che colpisce va dritta al bersaglio e torna in arco.
- La pelle di un giunto piegato troppo si schiaccia, e la zampa alzata pare appesa a un filo: polso e gomito si fermano prima (`polso` e `tenuta` in
  `bestie.py`).
- Un lancio si legge se cresce: la gola che si accende, il corpo che si alza sempre più. Non deve somigliare alla carica di un attacco.
- Due sfumature insieme (quella del lettore e quella di un modificatore) passano per la posa sbagliata e le zampe affondano: mentre il lettore sfuma il
  modificatore sta tutto dentro o tutto fuori.
- Per lasciare un gesto a metà: `player.play(quello, 0.0, 0.0)` lo ferma, poi si sfuma nell'altro; sennò mentre sfuma va avanti e la zampa salta.
- `get_bone_global_pose` non vede i modificatori dello scheletro: la posa vera c'è solo durante il segnale `skeleton_updated`.
- Quello che segue un pezzo (la fiamma in cima all'asta) si mette **dopo** averlo mosso: in un colpo, un fotogramma di ritardo è un metro.
- Un gesto nuovo mostra cose che prima non si vedevano: va guardato anche **da vicino** (`--istanti=4 --colonne=4 --largo=0.6`). Alzate le braccia, gli
  artigli dell'ombra erano staccati dalle maniche; alzato l'orso, la mezzaluna gli scendeva dal petto al fianco (il mantello si disegnava sulla posa
  del momento: adesso su quella ferma, `Mostri._da_ferma`).
- Una morte si guarda di lato, all'ultimo istante, e in tutti e due i versi: che niente affondi e che niente resti **sospeso** (il braccio del golem,
  i piedi del mannaro e le code stavano a una spanna da terra, e il corpo pareva nuotare).
- Chi ha le braccia muore a modo suo (`MORTE_SCIMMIA` in `bestie.py`): la mano di sotto si affloscia sull'erba, il braccio e la gamba di sopra, sbalzati dal tonfo,
  ricadono per ultimi davanti al corpo, palmo e pianta a terra. Con la morte degli altri restavano tesi in aria.
- Una morte va vista **nel gioco**, uccidendo un mostro vero: nel bestiario cadevano tutti, nel gioco nessuno (`Entita.aggiorna` li rialzava, perché
  il server il segno di morte lo manda solo per chi gioca: per i mostri vale la vita a zero).
- Passo e corsa devono finire nella posa in cui cominciano: alle creature importate mancava l'ultimo fotogramma e a ogni falcata le gambe ne saltavano uno
  (`Glb.chiudi_ciclo`).
- **La bocca**: le bestie scolpite hanno l'osso `jaw`. In `bestie.py` si comanda con `fauci=[(quando, gradi), …]`, una fila a parte dalle pose: si spalanca nel
  caricamento e si serra sul colpo. `FAUCI` la muove da fermo, nel passo e in corsa: ci vuole in ogni azione, sennò chi ha morso resta a bocca aperta. Dove poggia
  il corpo caduto si misura sulla carne, non sulle ciocche (`che_regge`).
- **Le orecchie**: chi ha le ossa `ear_L` ed `ear_R` (lupi, sciacallo, volpe, cinghiali) le muove `tools/gesti/orecchie.py`, che `bestie.py` chiama per ultimo.
  L'umore lo dice il nome dell'azione (`UMORE`: tese mentre carica, schiacciate sul colpo e quando è colpito, indietro in corsa; da fermo ogni tanto uno scatto) e una
  molla le fa arrivare dopo la testa. La traccia sta in ogni azione, sennò restano basse. `FAUCI_DI` è la bocca di chi non ansima: i cinghiali corrono a denti stretti.
  Una specie nata sulle ossa di un'altra fa i suoi gesti finché in `GESTI` non ha i propri.
