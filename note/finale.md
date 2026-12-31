# Il finale della storia

Richiesta dell'autore (31 dicembre): «procedi con il finale della storia». Fino a ieri la catena si fermava al livello 64 con i tre Esattori fuori dalla porta e «la scadenza è alla prossima luna»:
i raid c'erano, ma nessuna missione ci mandava, e batterli non cambiava niente. Qui c'è come finisce; come sono fatti i raid resta in `incursioni.md`, tutto quello che viene prima in `storia.md`.

## Che cosa succede

**La trappola.** Shou l'aveva detto al livello 27: «non firmare mai niente». Ma per combattere gli Esattori bisogna firmare, uno alla volta. Si firma per Omote (il volto), per Nanashi (il nome), per Kotoba (la parola),
si vincono tutti e tre gli scontri, la gente ricomincia a ricordare. Poi il palmo diventa rosso: **con tre firme si fa una persona**. Si sono fatti battere: gli servivano le firme.

**Tegata.** In giapponese è l'impronta della mano con cui firmava chi non sapeva scrivere, ed è anche il nome della cambiale. È il debito che si è fatto persona: ha la faccia di chi gioca, il suo nome, la sua
parola. Gli manca solo la mano, da premere in fondo al contratto. Lo si affronta **sul contratto stesso**, un foglio grande come una piazza, steso su un mare d'inchiostro: ci si combatte sopra le parole.

**L'ultima riga.** *E per me risponda chi arriverà quando suonano le campane.* L'ha scritta la Viandante Lu, a sei anni: era lei a portare le tre copie, perché conosceva le strade. Il re, che stava per dare via la sua
parola, le disse di scrivere che un giorno qualcuno rispondesse. Lei scrisse proprio così: *risponda*, non *paghi*.

**La domanda.** Tegata non muore: si inginocchia e chiede, con la voce di chi gioca, «Chi risponde?». Si dice **No** o **Sì**, tenendo premuta la parola o scrivendola in chat. **Chi tace acconsente**: finito il tempo è un sì.

| | No | Sì |
|---|---|---|
| perché | c'era scritto di rispondere, non che cosa | si prende il posto del re: gli altri sono liberi |
| che cosa si vede | «No.» lo ripetono uno alla volta tutti quelli incontrati nella storia, fino a Lu e al re; il foglio brucia dai piedi di chi ha risposto, il gigante con lui | le facce, i nomi e le parole tornano a casa, tutti tranne i suoi; i tre si inchinano e gli fanno posto |
| al tramonto, fuori dalla porta | nessuno: nel prato restano una maschera, una tavoletta bianca e una campana crepata | sono in **quattro**, e il quarto ha la faccia di chi gioca |
| titolo | Chi ha detto No | Il Garante |

La risposta si dà **una volta sola** per personaggio: è la regola di Shou al livello 5, «sui passi si può tornare, sulle parole no». Chi rifà lo scontro trova una voce sola: «Ho già risposto».
Chi accompagna un amico senza essere arrivato a quel punto della storia combatte e prende i premi, ma la domanda non è per lui.

**Per chi suonavano.** L'ultima missione è suonare la campana del villaggio. Da quel momento chi ha finito la storia può farlo una volta al giorno: la sentono tutti, ovunque siano, chi sta crescendo impara più in fretta per mezz'ora, e chi
crea un personaggio quel giorno legge il nome di chi l'ha suonata per lui. Shou chiude come aveva aperto: al livello 1 «le tue mani tremano appena», all'ultima riga «non tremano più».

Il motto del gioco, sotto il titolo, dopo il finale cambia: «Tre regni, un giuramento, **una risposta**.»

## Le missioni (`n06`…`n11`, tutte al 64)
| | che cosa si fa | che cosa succede nella storia |
|---|---|---|
| n06 La prima firma | battere Omote | Mastro Bo si ricorda che suo fratello aveva il naso storto |
| n07 La seconda firma | battere Nanashi | la città sotto la sabbia si chiamava Asagiri, «nebbia del mattino»; la tigre della Selva portava il nome della madre di Lu |
| n08 La terza firma | battere Kotoba | Lu dice «te lo prometto» per la prima volta in mille anni. Poi guarda la mano di chi gioca. **◆ I tre**, in piedi: non li ha battuti nessuno |
| n09 L'ultima riga | parlare con Mei e con Shou | la riga è scritta da un bambino; Lu confessa |
| n10 Il Foglio | battere Tegata e rispondere | la domanda |
| n11 Per chi suonavano | suonare la campana | Shou guarda le mani |

Chi aveva finito la catena prima di oggi riparte da `n06`; un Esattore già battuto conta subito.

## Lo scontro: Il Foglio
Quarta pagina del Registro: si vede solo quando si è battuto almeno uno dei tre, la apre chi li ha battuti tutti e tre. Da 1 a 10, come gli altri, senza Firma di Sangue. Il re non può garantire (è lui il debitore): rialzano la squadra **quelli che hanno detto di no**,
Shen, Yan e Lian, una volta l'uno (tre fino a due giocatori, due da tre in su). Il pegno di chi cade è un pugno di carta: i compagni lo aprono.

**Ognuno vede sé stesso**: il gigante lo disegna il client, con l'aspetto, l'armatura e l'arma di chi guarda; le mosse sono le stesse per tutti, il gesto è quello della propria classe.

| fase | che cosa ti prende | mosse nuove |
|---|---|---|
| 1 La mano (100%) | niente: il gigante è carta bianca | **le impronte** (la mano cala dove stai, e il segno resta), **il fendente** (una corsia, poi le due accanto), **i timbri** (sigilli grandi come case, a scacchiera), **l'incasso** (tutte le impronte rimaste ricolpiscono insieme) |
| 2 Il volto (75%) | la faccia: la tua resta liscia, ce l'ha lui | **la falciata** (prima lontano, poi vicino), **la piega** (mezzo foglio si alza e si chiude), **le firme** (mani d'inchiostro che camminano) |
| 3 Il nome (50%) | i nomi di tutti; il suo adesso è il tuo | **la tua Suprema**: ferisce ovunque tranne sulla firma del re, che sta sempre nello stesso punto del foglio |
| 4 La parola (25%) | le icone e i nomi delle tecniche: resta la Via, a memoria; quello che scrivi in chat lo dice lui | tutto, più in fretta |

## Com'è nel gioco

**Server** (`server/finale.js`, modulo installato su World; dati e testi in `shared/finale.js`, lo scontro in `shared/incursioni.js`):
- È un'incursione come le altre (`GIRI.tegata`, quattro fasi). In più c'è la forma **`mano`** (`daMano`: palmo e cinque dita; gli stessi numeri stanno in `incursione.gd` e in `shader/mano.gdshaderinc`, e la prova controlla che siano uguali),
  le impronte che restano (`inc.impronte`, al più nove) e `m.nonCade`: a un punto vita non cade, passa allo stato `domanda`.
- La risposta sta in `ch.mis.risposta` ('no' | 'si') e non cambia più. Può rispondere chi è almeno a `n10` (`puoRispondere`). Le risposte si leggono **prima** di `pulisciIncursione`: è lui che cancella la domanda.
- `mis.fuori` dice al client chi c'è fuori dalla porta: 'tre' (aspettano ancora), 'no', 'si', o niente.
- La campana: `onCampana` (messaggio `{t:'campana'}`), una volta al giorno (`ch.campana`); l'ultimo che ha suonato sta in `db.data.campane`. Il favore `campane` (+20% di esperienza, mezz'ora) va a chi è in linea sotto il 64 e a chi nasce quel giorno.

**Client**:
| file | che cosa fa |
|---|---|
| `tegata.gd` | il gigante: la figura vera di chi gioca (`Entita.figura_giocatore`) per venti, tutta ridipinta di carta e inchiostro (`shader/esa_carta`); i gesti sono quelli della classe, guidati a mano perché l'arma cada nell'istante del colpo |
| `incursione_tegata.gd` | le mosse da vedere (mani, sigilli, pagina, lama), quello che prende dai riquadri (volto, nome, icone), la voce |
| `finale.gd` | la domanda e le due scene. Le parole si tengono premute 0,9 secondi; Esc salta alla carta |
| `sale_esattori.gd` (`_foglio`) | il Foglio: un pavimento che si legge, si timbra, brucia (`shader/esa_foglio`); la scrittura è `texture/antico/foglio.png`, fatta da `tools/antico/foglio.py` |
| `apparizioni.gd`, `relitti.gd` | dopo: i tre che aspettano, i quattro, o le loro cose nel prato |
| `campana.gd` | la corda, i rintocchi, le lanterne di carta che salgono |

Le forme (mani, pugno, sigillo) sono in `modelli/tegata.glb`, da `tools/effetti/tegata.py`. I suoni da `tools/suoni/tegata.py`, le musiche da `tools/suoni/brani_finale.py`: quella dello scontro è **la melodia del villaggio**, scura; nel finale
del «No» il motivo di tutto il gioco, che sale sempre e non arriva mai, arriva; in quello del «Sì» no, e in fondo si sentono tre campane e poi una quarta.

**Taratura coi bot** (`node tools/sim/incursione.mjs --chi tegata …`): si veda la tabella in fondo a `incursioni.md`.

**Provare**: pannello «Prova tutto» (G), capitolo «Il finale». Comandi: `/incursione tegata`, da dentro `/incursione fase 2…4`, `/incursione mossa impronte | fendente | falciata | timbri | piega | firme | suprema`, `/incursione domanda`; `/risposta no | si | annulla [nome]` (col nome vale per un altro in linea: «chi tace acconsente» è per sempre, e a chi è rimasto zitto perché gli è squillato il telefono la risposta può ridarla solo chi tiene il server);
`/campana` (suona subito quella del proprio villaggio), `/vicino campana`, `/vicino relitti`; `/missione n06…n11`. Prova automatica: `node tools/prove/finale.mjs`.
