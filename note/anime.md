# Le anime: un'arma leggendaria cambia una tecnica

L'autore, 28 dicembre, scegliendo fra le strade in fondo a `note/segni.md`: «**procedi con le armi leggendarie che cambiano una tecnica**». L'idea: due Lame non giocano più uguale. Dal genere di Diablo si
prende il potere leggendario; nomi, storie, figure e numeri sono nostri.

Ogni arma di rarità 4 ha un'**anima**: un nome suo al posto di quello comune («Passatuono», e sotto «Spada del Vento Rosso») e **una** tecnica che nelle mani di chi la porta diventa un'altra. Diciassette, da due a
quattro per Via. Nessuna aggiunge tasti, nessuna fa solo «più danno»: cambia il momento in cui una tecnica conviene.

| arma | Via | tecnica | che cosa cambia nel modo di giocare |
|---|---|---|---|
| Passatuono | Lama, tutte e due | Carica Fulminea | attraversa il branco e segna tutti, poi il tuono; più ne attraversi prima torna: ci si muove caricando |
| Chiodo del Cielo | Fulmine | Lama del Tuono | la spada resta piantata sette secondi e i colpi base la fanno scaricare: dopo il finale si picchia lì attorno |
| Frana Paziente | Montagna | Martello | batte due volte, e chi c'è attorno riparte con una Crepa |
| Monte che Cammina | Montagna | Radici | sei macigni attorno: partono da soli contro chi colpisce, due a ogni Martello |
| Doppia Mezzanotte | Ombra, tutte e due | Passo d'Ombra | la propria ombra resta dall'altra parte del nemico e ripete i colpi base |
| Madre delle Serpi | Pugnali | Morso della Vipera | dai Marchi esplosi escono serpi che ne portano tre a ciascun vicino: il finale prepara il finale dopo |
| Airone di Ritorno | Arco | Freccia Perforante | passa oltre, si volta e torna: conviene metterli in fila |
| Autunno Fermo | Arco | Pioggia di Frecce | le frecce restano a terra, la Perforante dopo le chiama tutte su uno |
| Due Gru Bianche | Monaco, tutte e due | Calcio della Gru | due gru di carta segnano chi il calcio non ha preso, fino a sedici metri |
| Centounesimo | Ferro | Raffica | dopo cento pugni ne arriva uno grande come una porta, che attraversa tutto |
| Fornace Chiusa | Ferro | Pelle di Bronzo | si scalda coi colpi presi e con le Braci esplose; la si ripreme per aprirla |
| Fiore che Resta | Loto | Vortice Interiore | un loto resta sei secondi: cura chi ci sta dentro e semina i nemici |
| Sasso sull'Acqua | Mistico, tutte e due | Dardo di Luce | rimbalza su quattro nemici, sempre più forte, e li segna: in un branco il colpo base diventa lui |
| Luna Prigioniera | Mistico, tutte e due | Sfera Celeste | resta sospesa e la sua luce cade; rilanciarla la fa crescere |
| Ultima a Cadere | Tempesta | Giudizio del Cielo | con cinque Stelle una resta appesa e cresce: tre Giudizi pieni di fila sullo stesso nemico. Con meno di cinque si ricomincia |
| Ciliegio Ostinato | Benedizione | Benedizione di Giada | chi colpisce il curato si riempie di Petali |
| Specchio Infranto | Benedizione | Scudo di Giada | rotto, finito o sostituito esplode, e rende in vita il 35% di quello che ha fermato |

## Le regole
- **Parla o tace.** Un'anima agisce solo se è della classe e della Via di chi impugna l'arma (`animaAscolta`): sennò l'arma vale per i suoi numeri, e la scheda lo dice in rosso.
- **Da dove viene.** Ogni arma leggendaria nasce con un'anima, scelta fra quelle che parlano a chi l'ha guadagnata (`makeEquip(id, r, up, via)`); l'Ascensione che riesce ne desta una; le leggendarie trovate prima che
  ci fossero le anime si destano impugnandole (`destaAnima`). Campo dell'oggetto: `an`.
- **La sete** (`SETE` in `shared/anime.js`). Col bottino di prima un'arma leggendaria della propria classe usciva ogni otto ore di caccia circa: troppo poco per la cosa che cambia il gioco. Ora ogni nemico pesa
  (1 un mostro, 8 un'élite, 20 un obelisco, 90 un boss, 150 e più una Prova) e la probabilità cresce col quadrato di quanto si è già aspettato: metà delle volte entro 2600 mostri, cioè in un paio d'ore, mai
  subito e quasi mai oltre 5000. Cade per lui solo, del suo livello, per la sua Via. Dal livello 5. Si azzera appena ne trova una, comunque. Sta nel personaggio (`ch.sete`).
- **Il travaso.** Dal fabbro l'anima di un'arma passa a un'altra leggendaria dello stesso tipo: la prima si scioglie, le gemme tornano in borsa, quella che c'era va perduta. Costa secondo il livello
  (`costoTravaso`: 3000 tael al 10, 27000 e un'essenza al 30, 60800 e due essenze al 45): così la propria anima si porta avanti crescendo.
- **Cambiare arma, cadere, andare lontano** (oltre 40 metri) spegne quello che era acceso: la spada piantata, i macigni, la luna.
- Colpisce solo **chi sta già combattendo** (`inMischia`, `inLinea`), come gli scoppi dei segni: nessun potere sveglia il branco accanto.

## Com'è fatto
- `shared/anime.js`: nomi, testi, numeri (`mult` è sempre in attacchi). `cambia` sono campi di `SKILLS[tec]` sostituiti finché si ha l'arma in mano.
- `server/anime.js`: `POTERI`, una voce per anima, che reagisce a quello che succede: `dopo` (la sua tecnica è andata a segno), `base` (un colpo base), `finale`, `preso` (colpito), `prima` (si ripreme la sua tecnica),
  `giro` (a ogni giro del mondo). Ciò che è acceso sta in `p.poteri`; su chi è curato in `q.ciliegio` e `q.specchio`. I colpi partono dopo, con `this.scoppia`: il client riceve subito `fx` `anima` con `ms` = fra quanto
  arrivano, e gli `hit` (`sk: 'anima_ID'`) quando arrivano davvero.
- `godot/script/anime.gd`: una regia per anima. Quello che resta acceso è un `Resta` (sottoclassi `Chiodo`, `Sassi`, `OmbraViva`, `Frecce`, `Braciere`, `Fiore`, `Luna`, `Stella`, `Ciliegio`, `Specchi`), tenuto in `_accese` con la
  chiave «id/anima»; quello che vola è un `Volo` con la sua strada. `Anime.impugnata(gioco)` dice qual è quella attiva: la usano barra, libro, schede.
- **Le forme** (`tools/effetti/anime.py` → `modelli/anime.glb`, 15 s): vipera, airone, gru di carta, luna coi crateri e la maglia della sua catena, ramo di ciliegio, piastra del braciere, tre schegge di specchio, stella,
  foglia d'acero, freccia, piuma. Shader: `fx_serpe` (l'onda sta ferma nel mondo ed è la serpe che ci passa dentro), `fx_uccello` (penne o carta), `fx_luna` (le fasi), `fx_ramo` (cresce e fiorisce), `fx_vetro` (un cielo
  finto dentro ogni faccia: sembra specchio anche al buio), `fx_bronzo` (si arroventa), `fx_pieno` (cose piccole col colore nei vertici).
- **La Doppia Mezzanotte** non anima un secondo personaggio: tiene da parte le pose vere per 170 ms e le rimette su uno scheletro gemello, dall'altra parte del nemico. Costa copiare le ossa una volta a fotogramma.
- **Interfaccia**: scheda dell'arma con la tecnica che cambia, la sua icona e la storia; sul tasto l'orlo e una gemma d'arancio (per la Fornace anche quanto è calda: finché arde si può ripremere); la riga nel libro;
  il nome a terra, nella chat e in grande sullo schermo quando la si raccoglie o la si impugna; il contatore dei danni; il travaso nella fucina. I numeri dei suoi colpi sono arancio.

## Taratura
`node tools/sim/anime.mjs [--vie … --anime … --bersagli 1,5 --secondi 40]`: la stessa arma con e senza l'anima (`--anima muta`), livello 48, mano buona. Il rumore di una prova da 40 secondi è ±5%.

| | un bersaglio | cinque |
|---|---|---|
| Passatuono (Fulmine · Montagna) | +2% · −3% | +12% · +13% |
| Chiodo del Cielo | +9% | +5% |
| Frana Paziente · Monte che Cammina | +4% · +14% | +12% · +5% |
| Doppia Mezzanotte (Pugnali · Arco) | +5% · −2% | +2% · −5% |
| Madre delle Serpi | +9% | +3% |
| Airone di Ritorno · Autunno Fermo | +6% · +7% | +9% · −2% |
| Due Gru Bianche (Ferro · Loto) | +7% · −2% | +6% · +2% |
| Centounesimo · Fornace Chiusa | +7% · +9% | +23% · +1% |
| Fiore che Resta | +16% | +21% |
| Sasso sull'Acqua (Tempesta · Benedizione) | +7% · +14% | +11% · +12% |
| Luna Prigioniera (Tempesta · Benedizione) | +8% · +4% | +19% · +16% |
| Ultima a Cadere | +13% | +3% |

L'obiettivo: da sei a dodici su uno per quelle da duello, da dieci a venti su cinque per quelle da branchi; quelle da difesa e da cura rendono poco e servono ad altro. Ciliegio e Specchio sui fantocci non si misurano.
- **Pesano più i segni dei danni**: togliere un segno alla Frana la portava da +40% a +12% su cinque; un Seme ogni due secondi invece che uno al Fiore, da +33% a +21%.
- Col Dardo che rimbalza il bot nel branco usa lui al posto della Sfera (`TASTI_ANIMA` in `mano.mjs`), sennò quell'anima misura zero.

## Provarla
- In gioco: «Prova tutto» (G) → «Armi leggendarie»: un clic la mette in mano (cambia anche la Via, se serve). GM: `/anima` elenca quelle della classe, `/anima luna`, `/anima nessuna`, `/anima muta` (leggendaria senza anima, per
  misurare). `/anima borsa` e `/presso fabbro` per il travaso, `/pioggia 4` ne butta a terra.
- `node tools/prove/anime.mjs` (62 verifiche, 3 s, senza server): dati, oggetti, sete, travaso, ogni potere con l'orologio finto.
- Da vicino, senza server: `scena.sh prova_fx nome --classe=mistico --lista=anima@luna,anima@ultima --t=1.5,3 --bersagli=4`; con `--antico=1 --x=4000 --z=4033` nella Cripta. L'interfaccia: `prova_hud` con `--anima=chiodo` e le
  finestre `arma`, `arma_muta`, `tecnica`, `nome`, `travaso`.
- Nel copione `combatti 8` usa da sé anche la tecnica che l'arma cambia; con `tecniche 1` il registro scrive `ANIMA id fase`.

## Insidie
- Un'anima nuova: una voce in `shared/anime.js`, una in `POTERI`, una regia in `anime.gd` (e in `prova_fx._anima`), poi `npm run godot:dati`. La descrizione deve nominare la tecnica: lo controlla la prova.
- Le mani di luce sono cave al polso, e chi gioca le vede da dietro: il pugno di Centounesimo nasce **alzato**, col dorso verso la visuale, e poi si abbatte; dal polso esce una vampa che chiude il buco.
- I colori scritti nei vertici arrivano allo shader così come sono: vanno elevati a 2,2, sennò il rosso dell'acero diventa giallo.
- `CPUParticles3D` non fa rotolare le mesh: ci pensa `fx_pieno` con `rotola`, dall'angolo e dall'età che stanno in `INSTANCE_CUSTOM`.
- Chi cambia `makeEquip` o aggiunge un modo di dare armi passi la Via di chi le riceve, sennò può uscire un'anima che tace.
- **Le misure si decidono da dove si gioca**, non dal banco: l'obiettivo sta a otto o nove metri dalla schiena e i nemici altri sei più in là. Quello che al banco sembrava giusto nel filmato era un filo: i macigni parevano ciottoli
  (raddoppiati, e a 2,3 metri invece che a 1,8), le frecce piantate si riducevano alle foglie (aste più grosse di due volte e mezza e accese), l'airone un gabbiano lontano (vola grande e rimpicciolisce tornando in mano), il Dardo che
  rimbalza un cristallo celeste su un prato blu (adesso è un sasso d'oro, e gli archi restano nell'aria sei decimi). Ciò che passa davanti all'obiettivo sta basso, sotto la schiena di chi gioca.

## Mai verificato
- Nessuno l'ha giocato con le mani: né se la sete ha il ritmo giusto, né se la Fornace ripremuta viene naturale.
- Più giocatori con poteri accesi sullo stesso branco (tre lune, sei macigni a testa): quanto pesa, e se si capisce di chi sono.
- I suoni: sono tutti già del gioco, intonati diversamente; nessuno li ha ascoltati.
