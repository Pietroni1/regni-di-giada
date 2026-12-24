# Gesti d'attacco

Richiesta dell'autore (23 dicembre): «migliora anche le animazioni, in termini di attacco e la velocità di animazione di attacco che è molto alta».

## Che cosa non andava
Ogni gesto veniva schiacciato dentro 0,8 s (uno di 2 s girava a due volte e mezzo), ripartiva ogni 0,5-0,9 s e veniva tagliato da quello dopo senza
sfumatura; quelli corti erano mezzi gesti senza il ritorno. Tutte le tecniche usavano a caso i gesti dell'attacco normale. L'arciere e il Mistico,
fra un colpo e l'altro, restavano immobili nella posa del tiro.

## Le regole
- **Un gesto ha tre tempi**: si carica (lento, si legge che cosa sta per fare), colpisce (un decimo di secondo: è l'unica parte veloce), si ricompone.
  Il peso viene dal corpo: bacino e busto partono prima del braccio, un piede si pianta, la testa resta sul bersaglio.
- **Si vede alla velocità in cui è disegnato.** Il client lo accelera solo se chi colpisce ha meno tempo del gesto, e mai oltre 1,35 volte.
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
- Si guardano col banco: `tools/banco/scena.sh prova_gesti` (a piedi, `--corsa=1`, `--sella=20`), poi nel gioco vero.
