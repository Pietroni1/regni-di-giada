# Le anime: un'arma leggendaria cambia una tecnica

L'autore, 28 dicembre: «**procedi con le armi leggendarie che cambiano una tecnica**». L'idea: due Lame non giocano più uguale. Dal genere di Diablo si prende il potere leggendario; nomi, storie, figure e numeri sono
nostri. La prima versione era per le classi di prima: lui, il 29, «ma non ci sono più queste classi in teoria, ci sono quelle nuove». Questa parla alle **otto Vie** di adesso.

Ogni arma di rarità 4 ha un'**anima**: un nome suo al posto di quello comune («Passatuono», e sotto «Spada del Vento Rosso») e **una** tecnica che nelle mani di chi la porta diventa un'altra. Diciassette. Nessuna aggiunge
tasti, nessuna fa solo «più danno»: cambia il momento in cui una tecnica conviene. (I **pezzi unici** degli Esattori sono un'altra cosa: hanno già il loro potere, e non hanno un'anima.)

| arma | Via | tecnica | che cosa cambia nel modo di giocare |
|---|---|---|---|
| Passatuono | Lama, tutte e due | Carica Fulminea | attraversa il branco, poi il tuono; più ne attraversi prima torna: ci si muove caricando |
| Chiodo del Cielo | Fulmine | Lama del Tuono | la spada resta piantata sette secondi e i colpi base la fanno scaricare: dopo il finale si picchia lì attorno |
| Frana Paziente | Montagna | Frana | batte due volte, e le pietre tornano tutte: il finale prepara il finale dopo |
| Monte che Cammina | Montagna | Radici della Montagna | un giro di macigni segue chi cammina, e a ogni passo la terra salta: si combatte muovendosi |
| Doppia Mezzanotte | Pugnali | Passo d'Ombra | la propria ombra resta dall'altra parte del nemico e ripete i colpi base |
| Madre delle Serpi | Pugnali | Morso della Vipera | dai Marchi esplosi escono serpi che ne portano a ciascun vicino |
| Airone di Ritorno | Arco | Richiamo | una freccia è un airone: passa su quattro nemici e ne pianta di nuove. Il Richiamo dopo ha già di che tornare |
| Autunno Fermo | Arco | Pioggia di Frecce | otto frecce a terra, non tre, e saltano addosso da sole al più vicino |
| Una Tira l'Altra | Messe | Decapitazione | le teste rotolano ridendo dal prossimo e gli scoppiano fra i piedi: se lo rendono maturo si riparte |
| Nessuno Cade Solo | Messe | Covone di Catene | chi è legato divide il dolore: ogni colpo dato a uno arriva a tutti |
| Parlamento dei Corvi | Mietitore, tutte e due | Balzo del Corvo | uno stormo becca chi si colpisce, e raccoglie Teschi o Gocce |
| Luna Prigioniera | Salasso | Luna di Sangue | la luna resta sospesa, ferisce e cura; rilanciarla la fa crescere: falce, mezza, piena |
| Sangue Freddo | Salasso | Patto di Sangue | quello che si beve si gela addosso: uno scudo, che rompendosi ferisce tutti |
| Fame Antica | Ossario | Fauci della Tomba | le Fauci restano aperte sei secondi; chi ci muore dentro si rialza dalla propria parte |
| Dado Truccato | Ossario | Punta d'Osso | rimbalza su quattro nemici, e a ogni rimbalzo fa un numero (mai l'uno): in un branco il colpo base diventa lui |
| Ciliegio Ostinato | Trapasso | Trasfusione | chi colpisce il curato resta legato ai fili |
| Osso Duro | Trapasso | Gabbia d'Ossa | rotta o finita va in schegge: ferisce, lega tre nemici, e rende in vita una parte di quello che ha fermato |

## Le regole
- **Parla o tace.** Un'anima agisce solo se è della classe e della Via di chi impugna l'arma (`animaAscolta`): sennò l'arma vale per i suoi numeri, e la scheda lo dice in rosso.
- **Da dove viene.** Ogni arma leggendaria nasce con un'anima, scelta fra quelle che parlano a chi l'ha guadagnata (`makeEquip(id, r, up, via)`); l'Ascensione che riesce ne desta una; le leggendarie trovate prima, o con
  l'anima di una classe che non c'è più, si destano impugnandole (`destaAnima`). Campo dell'oggetto: `an`.
- **La sete** (`SETE` in `shared/anime.js`). Col bottino di prima un'arma leggendaria della propria classe usciva ogni otto ore di caccia circa: troppo poco per la cosa che cambia il gioco. Ora ogni nemico pesa
  (1 un mostro, 8 un'élite, 20 un obelisco, 90 un boss, 150 e più una Prova) e la probabilità cresce col quadrato di quanto si è già aspettato: metà delle volte in un paio d'ore, mai subito e quasi mai oltre quattro.
  Cade per lui solo, del suo livello, per la sua Via. Dal livello 5. Si azzera appena ne trova una, comunque. Sta nel personaggio (`ch.sete`).
- **Il travaso.** Dal fabbro l'anima di un'arma passa a un'altra leggendaria dello stesso tipo: la prima si scioglie, le gemme tornano in borsa, quella che c'era va perduta. Costa secondo il livello
  (`costoTravaso`: 3000 tael al 10, 27000 e un'essenza al 30, 60800 e due essenze al 45): così la propria anima si porta avanti crescendo.
- **Cambiare arma, cadere, andare lontano** (oltre 40 metri) spegne quello che era acceso: la spada piantata, lo stormo, le Fauci.
- Colpisce solo **chi sta già combattendo** (`inLotta`, `servo: true`), come gli scoppi: nessun potere sveglia il branco accanto.

## Com'è fatto
- `shared/anime.js`: nomi, testi, numeri (`mult` è sempre in attacchi). `cambia` sono campi di `SKILLS[tec]` sostituiti finché si ha l'arma in mano.
- `server/anime.js`: `POTERI`, una voce per anima, che reagisce a quello che succede: `dopo` (la sua tecnica è andata a segno), `base` (un colpo base), `preso` (colpito), `ferito` (chi la porta ha fatto male a uno), `prima` (si
  ripreme la sua tecnica), `muore` (cade uno che lo combatteva), `giro` (a ogni giro del mondo). Lavora sui motori delle Vie (`server/vie.js`, `servi.js`): Statica, pietre, frecce a terra, teste, ferite, scheletri, fili. Ciò
  che è acceso sta in `p.acceso` (`p.poteri` è dei pezzi unici); su chi è protetto in `q.ciliegio` e `q.guscio`. I colpi partono dopo, con `this.scoppia`: il client riceve subito `fx` `anima` con `ms` = fra quanto arrivano, e
  gli `hit` (`sk: 'anima_ID'`) quando arrivano davvero.
- `godot/script/anime.gd`: una regia per anima. Quello che resta acceso è un `Resta` (sottoclassi `Chiodo`, `Monte`, `OmbraViva`, `Foglie`, `Catene`, `Stormo`, `Luna`, `Guscio` → `Gelo` e `Gabbia`, `Fauci`, `Ciliegio`), tenuto in
  `_accese` con la chiave «id/anima»; quello che vola è un `Volo` con la sua strada, o un nodo suo (`Serpe`, `Testa`, `Dado`). `Anime.impugnata(gioco)` dice qual è quella attiva: la usano barra, libro, schede.
- **Le forme** (`tools/effetti/anime.py` → `modelli/anime.glb`, 15 s): vipera, airone, luna coi crateri e la maglia della sua catena, dado d'osso (i punti ardono; dove ci andrebbe l'uno c'è un altro sei), tre ciuffi di sangue
  gelato, ramo di ciliegio, foglia d'acero, freccia, piuma. Teschi, costole, corvi e spine di sangue sono quelli del gioco (`ossa.glb`, `corvi.glb`, `ViaSangue.spina`). Shader: `fx_serpe` (l'onda sta ferma nel mondo ed è la serpe
  che ci passa dentro), `fx_uccello`, `fx_luna` (le fasi), `fx_ramo` (cresce e fiorisce), `fx_vetro` (un cielo finto dentro ogni faccia), `fx_pieno` (cose piccole col colore nei vertici).
- **La Doppia Mezzanotte** non anima un secondo personaggio: tiene da parte le pose vere per 170 ms e le rimette su uno scheletro gemello, dall'altra parte del nemico. Costa copiare le ossa una volta a fotogramma.
- **L'Autunno Fermo** non ha frecce sue: riveste quelle che la Via dell'Arco lascia a terra (`ViaArco.ATerra`), così il Richiamo se le riprende come sempre.
- **Interfaccia**: scheda dell'arma con la tecnica che cambia, la sua icona e la storia; sul tasto l'orlo e una gemma d'arancio; la riga nel libro; il nome a terra, nella chat e in grande sullo schermo quando la si raccoglie o la si
  impugna; il contatore dei danni; il travaso nella fucina. I numeri dei suoi colpi sono arancio.

## Taratura
`node tools/sim/confronta.mjs armi [--vie messe]`: la stessa arma con l'anima e muta, livello 45, mano buona, dieci giri per Via (quattro secondi in tutto).

| | un boss | branchi di cinque |
|---|---|---|
| Passatuono (Fulmine · Montagna) | +2% · 0 | +11% · +1% |
| Chiodo del Cielo | +4% | +8% |
| Frana Paziente · Monte che Cammina | +12% · +6% | +6% · +4% |
| Doppia Mezzanotte · Madre delle Serpi | +12% · +9% | +5% · +14% |
| Airone di Ritorno · Autunno Fermo | +10% · +5% | +12% · +1% |
| Una Tira l'Altra · Nessuno Cade Solo | +3% · 0 | +8% · +10% |
| Parlamento dei Corvi (Messe · Salasso) | +3% · +8% | +8% · +2% |
| Luna Prigioniera · Sangue Freddo | +3% · 0 | +8% · 0 |
| Fame Antica · Dado Truccato | +1% · +6% | +9% · +6% |
| Ciliegio Ostinato · Osso Duro | 0 · 0 | −1% · +6% |

L'obiettivo è da 0 a +15%: abbastanza da sentirla, non da rendere brutte le altre. Quelle che servono quando si è colpiti (Sangue Freddo, Ciliegio, Osso Duro) sui fantocci non si misurano.
- **Pesano più le cariche dei danni**: le serpi con due Marchi a testa facevano +21% sui branchi, con uno +14%.
- Col Dado Truccato il bot nel branco usa la Punta d'Osso al posto dell'Eruzione (`rotazioni.mjs`), sennò quell'anima misura zero.

## Provarla
- In gioco: «Prova tutto» (G) → «Armi leggendarie»: un clic la mette in mano (cambia anche la Via, se serve). GM: `/anima` elenca quelle della classe, `/anima luna`, `/anima nessuna`, `/anima muta` (leggendaria senza anima, per
  misurare). `/anima borsa` e `/presso fabbro` per il travaso, `/pioggia 4` ne butta a terra.
- `node tools/prove/compagnia.mjs` (17 verifiche, 3 s, senza server): otto persone insieme, una per Via, tutte le armi in tre turni: branchi, un boss vero, quattro contro quattro. Niente si rompe, nessuno si
  prende il potere di un altro, finita la lotta si spegne tutto; e quanto pesa (`--numeri`).
- `node tools/prove/anime.mjs` (75 verifiche, 2 s, senza server): dati, oggetti, sete, travaso, ogni potere con l'orologio finto.
- Da vicino, senza server: `scena.sh prova_fx nome --classe=mietitore --lista=anima@testa@0.7+0.9,anima@luna@1.2+2.9 --bersagli=5` (dopo l'ultima chiocciola gli istanti delle foto). L'interfaccia: `prova_hud` con
  `--anima=chiodo` e le finestre `arma`, `arma_muta`, `tecnica`, `nome`, `travaso`.
- Il filmato: `tools/banco/filma.sh PORTA Falco armi "$(python3 tools/banco/copioni_anime.py mietitore)"`.

## Insidie
- Un'anima nuova: una voce in `shared/anime.js`, una in `POTERI`, una regia in `anime.gd` (e in `prova_fx._anima`), poi `npm run godot:dati`. La descrizione deve nominare la tecnica: lo controlla la prova.
- **I tempi si contano dal gesto.** I gesti dell'autore arrivano a segno dopo mezzo secondo (`segni` in `gesti.json`): un potere che parte dalla tecnica aspetta quel mezzo secondo (`_gesto`, `_dopo_il_gesto`), e sul server `fra`
  deve lasciare il tempo di vederlo. Le teste con `fra: 380` avevano un sesto di secondo per rotolare: non si vedevano.
- I colori scritti nei vertici arrivano allo shader così come sono: vanno elevati a 2,2, sennò il rosso dell'acero diventa giallo.
- `CPUParticles3D` non fa rotolare le mesh: ci pensa `fx_pieno` con `rotola`, dall'angolo e dall'età che stanno in `INSTANCE_CUSTOM`.
- Chi cambia `makeEquip` o aggiunge un modo di dare armi passi la Via di chi le riceve, sennò può uscire un'anima che tace.
- **Le misure si decidono da dove si gioca**, non dal banco: l'obiettivo sta a otto o nove metri dalla schiena e i nemici altri sei più in là. Quello che da vicino sembra giusto nel gioco è un filo: frecce a terra, airone, teste, dado
  sono due o tre volte la misura vera. Ciò che passa davanti all'obiettivo sta basso, sotto la schiena di chi gioca.

## Mai verificato
- Nessuno l'ha giocato con le mani: né se la sete ha il ritmo giusto, né se si sente la differenza fra un'arma e l'altra.
- Più giocatori con poteri accesi sullo stesso branco (tre lune, due stormi): quanto pesa, e se si capisce di chi sono.
- I suoni: sono tutti già del gioco, intonati diversamente; nessuno li ha ascoltati.
