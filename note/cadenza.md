# La Cadenza

Richiesta dell'autore (28 dicembre): «rendiamo il gameplay dopaminico ma punitivo se non eseguito bene, se fatto bene deve essere veloce e fluido se no può essere impacciato.
Come possiamo renderlo unico come gioco?». La risposta è una regola sola, uguale per tutte le classi, più un'idea che nessun altro gioco del genere ha: **la tua arma suona**.

**La prossima tecnica si preme quando il colpo arriva.** Presa a tempo parte subito, legata a quella di prima; premuta troppo presto, il colpo dopo inciampa; tardi, è come si giocava
prima. Ogni premuta a tempo è una nota, e il colpo finale chiude la frase.

Perché così, e non altro: l'autore ha bocciato schivata, sequenze obbligate di tasti, barre da caricare e il ritmo «spammoso». Qui conta **quando** si preme, mai **che cosa**: le
tecniche e la barra sono quelle di prima, e chi vuole andare con calma gioca come ieri.

## Le regole (`shared/cadenza.js`: numeri e funzioni pure, le stesse per server, client e bot)

| giudizio | quando si è premuto, rispetto all'arrivo del colpo | che cosa succede |
|---|---|---|
| `p` preciso | da 60 ms prima a 75 dopo | come sotto, +2 tacche di Slancio, critico +12 punti, più Occasioni |
| `t` a tempo | da 130 ms prima a 210 dopo (prima: al più il 36% del tempo del colpo) | la tecnica parte appena il corpo è libero: 880 ms → 775 → 711 con lo Slancio pieno; gesto fino a 1,35 volte più svelto; Cadenza +1, +1 tacca |
| `q` quasi | un soffio prima (90 ms) | perdonato una volta se si era a tempo: tempo globale intero, niente perso |
| `l` tardi | dopo | tempo globale intero, niente guadagnato e niente perso |
| `x` presto | prima ancora, o lo stesso tasto ribattuto tre volte (`ripete`) | **inciampo**: +320 ms oltre il tempo globale, il colpo dopo all'85%, Cadenza a zero, −3 tacche |
| `h` botta | un colpo grosso (le zone annunciate a terra) preso in pieno | **barcolla** 650 ms, Cadenza e Slancio a zero. Chi è saldo no: scudo che assorbe tutto, Baluardo, pelle di pietra o di bronzo |
| `c` contrattempo | l'Interruzione negli ultimi 450 ms del lancio nemico | il colpo gli torna addosso (2,6 volte l'attacco, critico), Postura −45%, stordito 1,2 s in più, Slancio pieno, Cadenza +2 e due note, +2 punti, ricarica dimezzata |

- **La frase**: ogni nota a tempo è una corda tesa attorno al nemico. Il finale a tempo la **chiude**: +5% per nota (al più cinque) e +5% se è preciso. Il finale la finisce comunque.
- **Lo Slancio** (le cinque tacche) adesso lo guadagna solo chi va a tempo; i colpi a segno lo tengono acceso. Dà rapidità, risorsa e il passo più corto.
- **La Cadenza** (×N) è quante premute a tempo di fila; il primato resta nel personaggio (`ch.cadenza`, finestra del personaggio). Vive 3,8 s senza note, e fra un branco e l'altro finché
  dura la Serie.
- Nei colpi a più ondate (Tempesta, Pioggia…) il momento è l'ultima ondata, e premere durante le altre è sempre «quasi»: non si inciampa su un colpo che batte da solo. Nei lanci del Mistico
  il momento è la fine del lancio.
- Non ci si scalda nell'aria: a vuoto (`battuta.preso` falso) non si guadagnano né Cadenza né tacche. In sella la Cadenza non c'è.
- Tecnica premuta da lontano (ci si avvicina e parte da sé): `c` = −1, non si giudica.

## La musica
- Il motivo dei Regni è `la re fa~mi` (`godot/suoni/LEGGIMI.md`): resta in aria, e finora lo risolveva solo la musica della vittoria. Qui le premute a tempo salgono per la pentatonica di re minore (quattro salite, `Cadenza.SALITE`), il
  finale si preme sul **mi**, che resta in aria, e quando il colpo arriva suona il **re**: il motivo torna a casa. Solo chi gioca bene lo sente finire.
- Ogni classe uno strumento: Lama la cetra, Ombra il liuto, Monaco i legni, Mistico le campane. Stessa scala per tutti, quindi più amici insieme sono sempre in armonia (gli altri si sentono più
  piano, da dove sono).
- La nota segue la bravura: precisa è piena con i sonagli, a tempo è asciutta, tardi è smorzata; l'inciampo è una corda che si rompe. File `cad_*` in `godot/suoni/lotta`, fatti da
  `tools/suoni/cadenza.py` (`python3 tools/suoni/genera.py cadenza`).

## Che cosa si vede
- **Zampe** (`segno_bersaglio.gd`): si aprono quando parte la tecnica e si serrano nell'istante giusto. D'oro se si è presi a tempo, d'argento mentre il nemico carica (lì l'interruzione è un
  contrattempo), scure e slabbrate dopo un inciampo.
- **Corde** (`corde.gd`, `corde.gdshader`): una per nota, fino a cinque, tese attorno al nemico come quelle di un'arpa che lo chiude dentro. Al finale a tempo si serrano, un fermo-immagine, e
  **sbocciano in un loto d'oro: un petalo per nota**; poi le note tornano al petto di chi le ha suonate (`Effetti.chiusa`, `NotaVola`) e il numero del danno è il più grosso di tutti, d'oro rosso.
  Se si inciampa si spezzano in cima e ricadono arricciate, come fruste. Senza note nuove per 4 s si ritirano.
- **Rigo** (`rigo.gd`, sopra la barra): la nota vuota che arriva da destra è il colpo in volo, il filo d'oro è il momento. Ci resta scritto se si era in anticipo o in ritardo. Si toglie dalle
  impostazioni: zampe e suono dicono la stessa cosa.
- **Il corpo**: gesti più svelti a tempo (`ve`), gesto d'inciampo o di barcollamento per ogni arma (`tools/gesti/passi_falsi.py`), scie dell'arma che crescono con lo Slancio.
- **La visuale**: si apre un poco con lo Slancio (60° → 65,5°), un cenno in avanti sul preciso, uno scossone storto sull'inciampo.
- Il tasto dell'Interruzione si accende quando il nemico carica e diventa bianco negli ultimi 450 ms.

## Come passa fra client e server
- Client → server: `{t:'skill', s, id, c}`, con `c` = a che millisecondo della tecnica in corso si è premuto **per chi gioca** (0 niente in corso, −1 non premuta dalla mano). Per
  l'Interruzione `c` = quanti ms mancano al colpo nemico. Il server usa `c` solo se è credibile (al più 450 ms di rete, `rete`), sennò il suo orologio: con 180 ms di linea il passo è uguale
  a chi gioca in casa. Senza `c` si gioca come prima: tempo globale e niente Slancio.
- Server → client: `cd` e `cast` portano `ba: [arrivo del colpo, passo svelto, passo pieno, quasi, ondate, prima]`; il giudizio è `fx` `cad` `{s, q, n, f, sl, sk, ms}`; `fx` `sk` porta `ve` (gesto
  più svelto) e `ch` (note della chiusa); `me`/`r` portano `ca`, `fr`, `cp` (primato).
- La tecnica premuta in anticipo sta in coda sul server e ha una sveglia sua (`alMomento`): parte al millesimo, non al giro dei 50 ms.
- Il client giudica da sé con le stesse regole (`cadenza.gd`) e risponde subito a occhi e orecchie; il server conferma. `scarto` accorda il gioco alla mano di chi gioca (fino a ±70 ms).
- `server/cadenza.js` (metodi aggiunti a World): `premi`, `lancia`, `scocca`, `segnaTempo`, `chiusaDi`, `barcolla`, `contrattempo`.

## Taratura (`tools/sim/mano.mjs`: quanto è brava la mano del bot)
`--mano maestro|buona|media|calma|pesta` in `simula.mjs` e `farming.mjs`, variabile `MANO` per tutti. La predefinita è `buona`. Danni al secondo al livello 30, un bersaglio, 60 s, media delle Vie
da danno; prima della Cadenza erano 1523:

| mano | che cosa fa | danni al secondo | rispetto a prima |
|---|---|---|---|
| maestro | 97% a tempo | 1987 | +30% |
| buona | 80% a tempo, 5% presto | 1714 | +13% |
| media | 55% a tempo, 12% presto: chi sta imparando | 1526 | uguale |
| calma | aspetta sempre il tempo globale | 1242 | −18% |
| pesta | cinque volte al secondo | 940 | −38% |

Fra chi pesta i tasti e chi suona c'è più del doppio. Le Vie restano fra loro entro ±11% (com'erano), Montagna 68%, Benedizione 62%.

## Provarla
- In gioco: «Prova tutto» (G) → nemici → «La Cadenza» e «Il contrattempo». GM: `/cadenza n`, `/barcolla`.
- `node tools/prove/cadenza.mjs PORTA` (regole, mondo con l'orologio finto, server vero con e senza ritardo) e `ritmo.mjs`.
- I pezzi da vicino, senza server (un minuto): `scena.sh prova_fx nome --segno=1 --lista=corde@4,chiusa@5,rotta@4,contrattempo --t=0.05,0.14,0.25,0.4 --dist=3` (con `--antico=1 --x=4000
  --z=4032` nello stile antico); il rigo: `scena.sh prova_hud nome "--serie=frase:scontro,frase;chiusa:scontro,chiusa;inciampo:scontro,inciampo;contra:scontro,contrattempo"`.
- Copione: `batti COME id id…` (`p` `t` `x` `l`) preme da sé al momento detto e scrive nel registro giudizio e passo; `interrompi id nome 250` interrompe quando mancano 250 ms, `contro id 250` lo
  stesso senza fermare il copione.

## Insidie
- Gli istanti in cui ogni tecnica arriva (`TEMPI`, `TEMPI_ARCO`) sono copiati da `godot/dati/gesti.json`: se si rifà un gesto d'attacco vanno aggiornati, sennò il server giudica un colpo che non è
  quello che si vede (la prova lo controlla).
- La finestra prima del colpo è in proporzione (`primaPct`): coi colpi rapidissimi (0,28 s) una finestra fissa premiava chi pesta i tasti.
- Una tecnica nuova nel tempo globale va a cadenza da sé; se ha ondate o lancio basta che lo dica (`waves`, `cast`).
- Una zona nuova che si apre a terra deve chiamare `hit(..., { grosso: true })` (o `barcolla`), sennò prenderla in pieno non costa niente.

## Mai verificato
- L'ha giocata solo il bot: nessuno l'ha ancora provata con le mani, né ha sentito i suoni (misurati: intonazione entro 6 centesimi, forza, attacco).
- Con molti giocatori insieme, e su una linea che va a singhiozzo.

## Dove può andare (idee, da decidere con l'autore)
- **L'accordo**: in gruppo, due finali a tempo quasi insieme sullo stesso nemico suonano un accordo e valgono di più: il gioco di squadra si sente.
- **Boss col loro ritmo**: ogni boss un tempo suo da imparare, che accelera quando è ferito.
- **Le voci degli obelischi**: ogni voce liberata è un timbro o un verso in più per la propria arma, da collezionare e far sentire agli altri.
- **La storia**: il motivo dei Regni non arriva mai a casa. Chi l'ha interrotto, e chi può finirlo?
