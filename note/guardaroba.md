# Il Guardaroba: l'aspetto separato dai numeri

Richiesta dell'autore (2 gennaio): «una condizione di personalizzazione totale delle armature, tipo trasmog, e anche delle auree; visibili e non decide il player».
I numeri restano quelli dei quattro pezzi che si indossano; quello che si vede lo sceglie chi gioca, pezzo per pezzo, e qualunque cosa si può nascondere.

## Che cosa si sceglie
- **Nove pezzi**: copricapo, spalle, petto, dorso, mantello, braccia, fianchi, gambe, stivali. Ognuno da un completo qualunque (quattro classi, gradi 0-4), dai copricapi unici dei
  tre Esattori, o niente («l'occhio»). Petto e stivali si cambiano ma non si tolgono: sotto non c'è niente da mostrare.
- **L'arma**: l'aspetto di un altro grado, o di un pezzo unico, dello stesso tipo. Spada resta spada: il tipo decide i gesti.
- **Le tinte**, per materia e non per pezzo (stoffe, drappi, piastre, orli, cuoio, ossa, occhi e pietre): un pezzo del Negromante e uno della Lama tinti di nero stanno bene insieme.
- **Le luci**: bagliore dell'arma, bagliore dell'armatura (quello ai piedi), **corona del copricapo** (tamburi, eclissi, falci, anime: anche a testa scoperta), ognuno suo, di
  un'altra classe, o spento. Si accendono dal +7 come sempre: qui si sceglie quale, non se ne regala uno.
- **L'aura**: dieci forme, otto fuochi, o nessuna (`note/effetti.md`). Nascosta, la tecnica funziona lo stesso e anche la vampata dell'accensione non si vede.
- **Il drago del 65** si può nascondere.
- **Sei completi salvati**, col nome.

## Come si trova
Vale per **tutto l'account**, e quello che si era già trovato prima c'è già dentro (al primo ingresso si guardano tutti i personaggi, le borse, il deposito, i titoli).
Il grado di armatura si ha arrivando al livello in cui la si porta (1, 10, 20, 30) o avendone avuto un pezzo; i pezzi unici trovandoli; le tinte rare usandole (i Conciatori) o dai
cinque pezzi dei boss del mondo; le sei auree nuove e qualche colore coi titoli (Esattori, Firma di Sangue, Prove, Arena, la fine della storia). Le cose delle **altre classi** chi non
ha un personaggio se le fa fare: 3 000 / 12 000 / 40 000 / 100 000 tael per grado, 60 000 un'aura, 30 000 un bagliore. È dove finiscono i tael di chi è al massimo.
Nella finestra si prova anche quello che non si ha: la figura lo indossa, e sotto c'è scritto come si trova.

## Come viaggia
- L'aspetto è un oggetto solo, `ap`, con le lettere dette in cima a `shared/guardaroba.js`. Quello che manca è «com'è davvero». `pulisci()` butta quello che non esiste e dice che chiavi
  servono: il server non si fida del client.
- Salvataggio: `ch.gua = { ap, compl }`, e `acc.guarda` l'elenco delle chiavi dell'account. Messaggi: `gua` (tutto, all'ingresso e a ogni cambio), `gua_nuovo` (che cosa si è trovato);
  dal client `gua` con `a: metti | salva | indossa | scorda | sblocca`. Non in combattimento (4 s) né da caduti.
- Agli altri arriva in `gr` nelle informazioni del giocatore, nelle copie (Tegata, i cloni) e nell'elenco dei personaggi; `tn` resta la tinta dei drappi, per chi legge solo quella.
- `/guardaroba` apre la finestra; `tutto | niente | spoglia | caso`, o `z.s=ombra4 z.m=- t.dr=giada a.sword=sword2 ba=- bc=sangue co=ombra au=corvi ac=viola dr=0`. In «Prova tutto»: Il personaggio.

## Come si veste la figura
- I modelli delle armature sono uno per classe e grado, interi. `tools/godot/zone_armature.py` li divide: per ogni triangolo, a che pezzo appartiene (dall'osso che lo muove, dalla
  materia e dalla quota), e scrive `godot/dati/zone_armature.json`. **Si rilancia quando cambia un modello d'armatura**; senza, il taglio cade sui triangoli sbagliati.
- `Guardaroba.taglio()` tiene di un modello solo i triangoli dei pezzi che servono, livelli di dettaglio compresi, e se lo ricorda. `Guardaroba.corpo()` decide che capi indossare; chi non mescola
  niente porta i modelli interi, come prima. La veste di sotto è quella di chi dà il petto.
- Quanto pesa (misurato): figura intera 22 pezzi e 48 mila triangoli, otto completi diversi 38 e 57 mila; la prima volta 20-30 ms in più, poi niente.
- Un altro giocatore si costruisce con `Guardaroba.davanti(info)`, che gli toglie le luci se chi guarda le ha spente (Impostazioni, «Auree e bagliori degli altri»).
- `Entita.cambia_aspetto` **toglie** quello che non gli si nomina (arma, corazza…): per il solo aspetto scelto c'è `cambia_guardaroba`.

## Aggiungere
- **Un colore**: una riga in coda a `COLORI` (con `da` se si trova), poi `npm run godot:dati`.
- **Un'aura**: la forma in `aura_via.gd` (`note/effetti.md`, «Auree a scelta»), una riga in `AUREE`, e il suo ritratto da vicino in `AURA_DA_VICINO` di `foto_icone.gd`. **Una corona**: una funzione in `elmi.gd` e una riga in `CORONE`.
- **Un completo o un grado nuovo**: modello, `zone_armature.py`, e i ritratti: `tools/banco/scena.sh foto_icone pezzi --pezzi=1`, poi `tools/godot/icone_oggetti.py` col foglio
  `icone_guardaroba` (comando in testa allo script).

## Prove e foto
`node tools/prove/guardaroba.mjs` (regole, collezione, salvataggi, chi prova a barare) · la finestra da sola: `tools/banco/scena.sh prova_hud nome "--serie=g0:pace:guardaroba0;…"` (0-4 le
schede) · figure in fila: `vetrina` con `--gr='[{…},…]'` · **come si vedono gli altri** nel gioco vero: `tools/banco/sfilata.mjs` mette cinque giocatori in fila, ognuno col suo aspetto.
