# Regni di Giada — note per Claude Code

MMORPG originale in stile orientale misto, per l'autore e i suoi amici: gioco alla WoW, grind coreano, dungeon a tempo (Prove del
Sigillo), cavalcature, obelischi. Server Node, client **Godot 4.4** (`godot/`). **Tutto deve restare originale**: niente nomi, asset, mappe o
grafica di giochi esistenti (Metin 2, WoW, ecc.): dei giochi che l'autore cita si prende il genere.

**Questo file è il riassunto.** I particolari di ogni argomento stanno in `note/`: si legge la nota giusta **prima** di metterci mano.

| nota | quando leggerla |
|---|---|
| `note/corpi-armature.md` | corpi, completi, copricapi, abiti, stoffe che si muovono, stivali, Mixamo ed eroi importati |
| `note/aspetto.md` | volti, capelli, pelli, segni scelti da chi gioca; capi visti da vicino |
| `note/armi-destrieri.md` | armi, presa, effetti del potenziamento, destrieri e tecniche a cavallo |
| `note/effetti.md` | effetti delle tecniche, Supreme, scatti, auree, Risvegli, `prova_fx` |
| `note/gesti.md` | animazioni d'attacco di persone e bestie: tempi, regole, come si legano a effetti e suoni (`tools/gesti/LEGGIMI.md` per farne) |
| `note/combattimento.md` | kit delle classi, regole del server, taratura coi bot, gioco in gruppo |
| `note/mano.md` | giocare bene la propria Via: finale preparato o a vuoto, il lampo di ogni Via, chi cade carico scoppia, barcollare, i lumi |
| `note/guardaroba.md` | il Guardaroba: l'aspetto di ogni pezzo scelto da solo, le tinte, l'aura e i bagliori a scelta o nascosti; come si dividono i modelli delle armature |
| `note/anime.md` | le armi leggendarie: ognuna ha un nome suo e cambia una tecnica; come si trovano, come si travasano, come se ne fa una nuova |
| `note/segreti.md` | i Segreti della Via: le scelte ai livelli 20, 30, 40 e 50, e quello che si riprende al 60; **da dove si leggono i numeri di chi gioca**; come se ne fa uno nuovo |
| `note/crescita.md` | branchi e farming, curva dei livelli, missioni, bottino; **quanto dura salire fino al 65** (`tools/sim/crescita.mjs`) e com'è l'ultimo livello |
| `note/incontri.md` | le quattordici missioni in cui succede qualcosa (12-61): gli spaventapasseri, i soldati senza faccia, la tigre che cammina nelle tue orme, chi ti chiama per nome nella nebbia, il Quattro, il fuoco da difendere, la statua che si volta, la corsa ai bracieri, il duello…; come se ne fa una |
| `note/mostri.md` | figure, famiglie, creature importate, boss e loro meccaniche |
| `note/mondo.md` | terreno, villaggi, luoghi, scenografia, mappe lontane, Vestigia, Lago |
| `note/cielo-luce.md` | giorno e notte, meteo, nebbia, passata finale, luci, acqua |
| `note/prove.md` | Cripta, Forgia, Giardino: piante, varianti, temi, arredi, tempi |
| `note/arena-sociale.md` | Arena, onori, imprese, scambio, deposito, amici, tasti |
| `note/casata.md` | la casata: fondarla, ruoli, forziere, onori e gradi, impegni della settimana, stemmi e stendardi |
| `note/mercato.md` | il Mercato delle Lanterne: vendere anche da non in linea, i forestieri del giorno, prezzi e gabella, i banchi |
| `note/mestieri.md` | i quattro mestieri: imparare, i nodi nel mondo, la lucciola, ricette, effetti, su misura; come se ne aggiunge uno |
| `note/soglia.md` | accesso, scelta, creazione, caricamento |
| `note/suoni.md` | suoni, musiche, quando suona che cosa; scrivere musica senza sentirla |
| `note/interfaccia.md` | riquadri, barra, finestre, mappa dipinta, banco `prova_hud` |
| `note/server.md` | salvataggi, collegamento, uscite e rientri; **il server che regge una serata con gli amici**: giro del mondo, diario, segnalazioni, accessi, copie dei giorni |
| `note/leggerezza.md` | prestazioni: che cosa pesa, come si misura, le regole per chi aggiunge figure, armi, case o pezzi d'interfaccia |
| `note/storia.md` | la storia: i tre Esattori, chi sono, missione per missione, che cosa dicono e quando compaiono |
| `note/finale.md` | come finisce la storia: le ultime sei missioni, Tegata, la domanda e le due risposte, che cosa cambia nel mondo, la campana |
| `note/incursioni.md` | gli scontri coi tre Esattori: firma, pegni, mosse fase per fase, taratura coi bot, come si aggiunge una mossa |
| `note/stile-antico.md` | lo stile «alla Hexen 2» di tutto il gioco (26 dicembre): terreno, cielo, luci, interfaccia, traduzione degli shader; F8 |
| `note/client-godot.md` | storia del client, esportazioni, versione web, pacchetto «gioca da solo», icone degli oggetti |
| `note/beta.md` | **che cosa manca per la beta con gli amici**: l'elenco tenuto aggiornato, le decisioni che spettano all'autore, la sera della prova |

Le note vecchie raccontano anche com'era prima: quando due voci si contraddicono vale la più recente (i «Blocchi» sono in ordine).

## Lingua e preferenze dell'autore
- Si scrive in **italiano** (risposte, testi del gioco, commenti nel codice, messaggi di commit).
- Dà comandi brevi («procedi», «vai», «continuiamo») e vuole **immagini e video** dei risultati. **Consegne a blocchi piccoli, con le foto.**
- Qualità: dipinto a mano, alta definizione, non pochi poligoni. **Ogni blocco porta atmosfera, non solo tinte**: profondità, oggetti che
  raccontano, luce che conta, cose che si muovono, suono.
- **Eseguibili, zip e versione web solo su richiesta** («non serve che mi ricompili l'installer tutte le volte, te lo dico io quando
  farlo»). A fine lavoro basta il ramo inviato su GitHub, con le immagini. Usa Windows (PowerShell: `npm.cmd install`, `npm.cmd start`).
- **Gli piacciono**: colori accesi e puliti nella notte, lune e cieli enormi, fisici forti da eroe, uomo e donna belli, armature sempre più
  epiche col grado con una particolarità per classe, elmi piccoli e a tema, il caschetto e la chioma lunga con la frangia sulle donne,
  effetti epici fatti di oggetti veri nello spazio, colpi che si sentono, pochi tasti, **combattimento che scorre** («voglio flow flow flow», 26 dicembre: i colpi portano dal nemico, niente tempi morti fra uno e l'altro); attacchi che si leggono e pesano, non frenetici («la velocità
  di animazione di attacco è molto alta»: 23 dicembre); **boss che fanno paura, scontri finali «assurdi» e difficili** (31 dicembre).
- **Bocciati, da non riproporre**: pixel grossi, retinatura, stile «retro PSX» a pochi poligoni; tutto ricolorato in due toni; fili d'erba 3D;
  lineamenti orientali marcati e fisici snelli; corpi generati da codice; il ciuffo corto sulle donne; cerchi e linee piatte a terra per gli
  effetti; il tempo globale da mezzo secondo («troppo spammoso»); la schivata; sequenze obbligate di tasti; barre da caricare per la Suprema;
  per l'Ombra Flusso, Taglio Gemello e scarichi a Punti combo.

## Decisioni dell'autore (questionario del 16 dicembre) — valgono per tutto il lavoro che segue
L'autore ha compilato la lista delle decisioni (pagina `decisioni-dark-fantasy`, 37 voci). In breve:
- **Dal 26 dicembre vale lo stile «alla Hexen» con trama giapponese per tutto il gioco** (giorno cupo ma leggibile, notte con le torce): dove le righe qui sotto dicono altro sui colori, vince questo.
- **Direzione**: non solo notte: «stile fantasy, e dark in certe istanze e situazioni». **Giorno e notte che si
  alternano**, tono **fiabesco a colori accesi**, impronta orientale **mista** (né tutta orientale né tolta). Si resta su
  questo ramo.
- **Personaggi**: cinque gradi di armatura per classe (come i completi di oggi, nello stile nuovo), volto a scelta del
  giocatore, PNG con un ritocco leggero, armi con varianti notturne per i gradi alti, destrieri con versioni spettrali
  al livello massimo. **Nomi delle classi nuovi**: li darà lui più avanti (non inventarli).
- **Mostri e boss**: i mostri di oggi restano, più famiglie nuove nelle zone alte; figure proprie per tutti i boss.
- **Mondo**: villaggi con elementi nuovi in più; altri cinque o sei luoghi nel mondo aperto (rovine e templi caduti,
  santuari e altari, accampamenti e fuochi, torri e fari, laghi cascate paludi, altri borghi come quello sulla neve),
  alcuni con qualcosa da fare; Selva, Distesa e Arena con terreno e piante ridipinti per la notte; due o più zone nuove
  («un tempio caduto» nel genere dei regni in rovina dei giochi d'azione cupi, e un santuario: genere, non copia).
- **Prove**: Cripta e Forgia ritoccate nello stile, nessuna Prova nuova per ora, il Giardino lo taro io con i bot.
- **Interfaccia, suono, meteo**: interfaccia ritoccata nello stile, accesso e creazione con sfondo e luci nello stile,
  musiche e suoni liberi da cercare, **meteo per zona**.
- **Tecnica**: il computer più debole è una scheda media di qualche anno fa; **si passa a Forward+**; la versione nel
  browser non serve più e il vecchio client nel browser si abbandona (`client/` resta solo come sorgente dei modelli).
- **Testi e gioco**: i nomi nuovi nel tono notturno, i vecchi restano; **una storia vera con missioni sue**; il
  combattimento di Lama, Monaco e Mistico dopo la grafica (il 26 dicembre Monaco e Mistico li ha fatti togliere).
- **Ordine**: subito mostri nuovi, villaggi, luoghi nuovi, mappe lontane, Prove del Sigillo, meteo; dopo armature per
  grado e figure dei boss; più avanti interfaccia, musica e suoni. **Consegne a blocchi piccoli, con le foto.**
  Eseguibile solo quando lo chiede.

## A che punto siamo (ramo `claude/busy-franklin-mkzud0`: dal 29 dicembre il lavoro sta qui, niente pull request; ci lavorano due sessioni: prima di ogni invio `git fetch` e unire)
Fatto, in ordine: Forward+, giorno e notte, meteo (Blocco 1) · mappe lontane di notte (2) · villaggi (3) · atmosfera: nebbia, scenografia, corvi
(4) · luoghi con qualcosa da fare (5) · famiglie nuove di mostri (6) · Cripta e Forgia (7) · Prove coi bot e Giardino tarato (8) · Vestigia del Trono
Vuoto, livelli 48-56 (9) · Lago del Cielo Capovolto, 56-64 (10) · figure dei boss (11) · boss del mondo delle zone nuove (12) · missioni fino
al 63 (13) · armature a cinque gradi (14) · regie delle tecniche, Supreme, auree, Risvegli (15) · stoffe, stivali, falce dei colpi (16) ·
accesso, scelta, creazione (17) · armi e destrieri di notte, terreno ridipinto (18) · interfaccia in gioco (19) · musica del mondo:
villaggi, terre aperte, mappe lontane, Prove, Arena, boss, momenti (20) · suoni di combattimento, versi delle creature, passi (21) · gesti
d'attacco nuovi, uno per tecnica e due per ogni bestia, ritmo più lento, scatti che si vedono (22) · statue vere, scolpite (23) · orizzonti veri nelle mappe lontane: rocce scolpite,
luna e monti velati, specchio del Lago, gigli, teli al vento, terreni e cieli di notte ridipinti (24) · il gioco pesa un terzo in meno: figure,
interfaccia e alberi più leggeri (28) · la città delle Vestigia scolpita: porta, corona del tempio, trono, anello, case, torre, acquedotto (29) · gli arrivi di Selva,
Distesa e Lago scolpiti: il Cantore, le costole del cobra, i loti di alabastro e l'anello di luna; corvi veri (30) · l'Arena del
Loto scolpita: ventiquattro petali di pietra attorno agli spalti, pavimento intarsiato, porte con tamburo e gong, bracieri (26) · orso, tigri, leone
di giada, volpi, sciacalli, cinghiali e scimmie riscolpiti (25) · i guerrieri vuoti: esercito di terracotta, sentinelle di bronzo, soldati d'arenaria, Avaro, Scoria e Guardiano dei
Sigilli sono vasi a forma d'uomo con la brace dentro, e quando cadono vanno in pezzi (31) ·
gli oggetti sparsi scolpiti: alberi morti, ossa, carcasse, tombe, pietre runiche, spade giganti, carri, lanterne, posati sul pendio (27) ·
i boss scolpiti con la stessa tecnica (33): Shen con la cera e le lanterne, Colui che Sedeva col trono sulle spalle, il Generale Senza Volto con le facce rubate, Yan che è la fornace stessa, il Re del Miraggio con la sua città in testa, il
Custode della Serra di porcellana con una peonia sotto la campana di vetro, il Giurato Senza Riposo con una fiamma fredda al posto della testa ·
i luoghi dei tre regni scolpiti (36, in corso): il Campo dei Senza Nome, con le pietre lisce, le strisce bianche e i fuochi fatui che si scostano da chi passa; le Nove Lame dell'Altopiano, spade di pietra con la faccia di
ogni capitano, o lo stampo vuoto di quelle che il Generale si è preso; il Tempio dei Giuramenti Infranti (mani di pietra che stringono), il Santuario dei Suonatori (la campana spaccata), la Torre del Guardiano Muto (una testa con la bocca murata), il Giardino della Fonte Lunare (l'acqua cade in su e riempie una luna), la Passerella delle Lucciole, il Bivacco dei Senza Strada (la strada arrotolata come un tappeto) · attorno a élite e boss, al posto del cerchio piatto, le pietre si staccano da terra (`segno_terra.gd`); alle caviglie di chi gioca, dal +12, oggetti veri della sua classe (`segno_passi.gd`), comete con la scia al posto dei pallini (`comete.gd`), fuoco a lingue (38, in corso: gli obelischi) · niente più cerchi piatti: gli avvisi dei boss e delle
trappole spaccano la terra, quattro zampe stringono il bersaglio, i rinforzi escono dal suolo, dal fumo o dalla pietra, talismani di carta al posto delle rune (40) · si sale di livello con la carpa che
passa la porta e diventa drago; il bottino a terra è la cosa vera, legata a una lanterna di carta che ne dice la rarità, e le icone della borsa sono i ritratti di quelle stesse cose (41) · **i villaggi a mattoni, alla Hexen con trama giapponese** (31 dicembre, «non mi piace lo stile del villaggio»: quelli scolpiti erano da fiaba): la Rocca dei Bambù dentro la carcassa di una bestia, il Borgo delle Braci sotto una fenice di ferro battuto, l'Approdo delle Nebbie fatto coi resti di una flotta, la prua col drago di polena sopra la porta, il Borgo dell'Aurora attorno a una lanterna di pietra grande come una torre (`note/mondo.md`, «I villaggi a mattoni»); nella stessa lingua la Radura delle Canne Cantanti, dove la Madre si vede e si sente arrivare · colpi pesanti di
lance, falcioni e magli (34) · le sale di Cripta (qui dormono tutti) e Forgia (dentro un drago) scolpite (35) · dieci obelischi scolpiti, ognuno con la sua voce prigioniera: finiti tutti e dieci
(38) · le icone delle tecniche sono quadretti con le cose vere del gioco (42) · **«Prova tutto»** (tasto G per i Game Master): ogni luogo, boss, Prova e regola a portata di clic;
quello che si aggiunge al gioco si aggiunge anche lì (`pannello_prova.gd`) · **tutto il gioco nello stile antico, alla Hexen** (ramo `storia-tre-esattori`): terreno, cielo, acqua, villaggi, Prove, interfaccia, ingresso
(`note/stile-antico.md`) · i tre raid contro gli Esattori, da 1 a 10 (`note/incursioni.md`) · **armi, armature, PNG, banditi e
icone nello stesso stile; via Monaco e Mistico, al loro posto Mietitore (falce) e Negromante (ossa, tre scheletri, o cure)**: nomi provvisori, i personaggi vecchi si convertono da soli ·
**otto Vie, ognuna col suo modo di giocare**: colpi base, finale, mossa, Risveglio e Suprema propri, e si cambia dal Maestro (`note/combattimento.md`, ultima parte) · otto **pezzi unici** dei tre Esattori, con
figura e potere loro, e la **Firma di Sangue**, la versione difficile dei tre raid (`note/incursioni.md`) · copricapi di classe che si accendono col potenziamento, il Corteo dei Perduti al posto della Rete d'Anime (`note/stile-antico.md`) ·
nelle Prove **chi tiene insieme il branco** va abbattuto per primo, e da raid e Prove si esce anche a metà (`note/prove.md`, in fondo) · **il combattimento scorre, e ogni classe si muove a modo suo**: la Lama scivola, l'Ombra sparisce e ricompare lasciando la sua immagine, il Mietitore si fa
trascinare dalla falce; i colpi base si incatenano e si ripetono tenendo premuto il tasto (`CORSA` in `shared/data.js`, `passi.gd`, `note/combattimento.md` in fondo); chi muore vola via col colpo e il bottino comune arriva da solo (`note/effetti.md`) · **anche contro i boss** (`server/giganti.js`): chi esce per un soffio da un segno a terra torna su di lui con un colpo solo, i boss saltano altrove e li si insegue, Squilibrati vanno in ginocchio e i finali gli salgono addosso ·
**la mano** (`note/mano.md`): un finale preparato dà Slancio, a vuoto rimbalza; un lampo per Via, con due ali ai lati e il tasto che brucia; chi cade carico scoppia sul branco; chi resta in una zona a terra barcolla ·
**diciassette armi leggendarie** con un nome loro, ognuna cambia una tecnica (`note/anime.md`): la Carica che attraversa il branco, le teste che rotolano, le Fauci che restano aperte, il dado d'osso; dal fabbro si travasano ·
**ottantaquattro Segreti della Via** (`note/segreti.md`): ai livelli 20, 30, 40 e 50 se ne sceglie uno fra tre, al 60 se ne riprende uno lasciato indietro, e cambia le tecniche che si hanno (finestra Abilità, K); prima dal 15 in poi non s'imparava più niente · **i primi passi** di chi comincia da zero: una striscia, una cosa alla volta, che se ne va appena la si è fatta (`primi_passi.gd`, `note/interfaccia.md`) ·
**i tre cofani di Yun** e l'albo della settimana: il premio per chi le Prove le sa già finire; e i premi di Prove e boss arrivano ai pezzi del 60, prima si fermavano al 45 (`note/prove.md`, in fondo) · **la casata** (`note/casata.md`): stemma, forziere, impegni, dieci gradi,
stendardi davanti alla sala, in sella, e quello che chiama gli altri dove sei · **il Mercato delle Lanterne** (`note/mercato.md`): sei banchi veri per villaggio, si vende anche da non in linea, e ogni giorno tre forestieri che vendono e cercano ·
**quattro mestieri** (`note/mestieri.md`): si raccoglie nel mondo seguendo una lucciola, si lavora accanto al maestro; decotti, armi su misura firmate, gemme a scelta, talismani, tinte ·
**la storia ha un finale** (`note/finale.md`): i tre raid entrano nella catena, e poi **Tegata**, il gigante di carta con la figura, l'armatura e l'arma di chi lo guarda, lo scontro più duro e più spaventoso del gioco (cinque atti: conta al buio, foglio spaccato in due, mille mani, bocca
che risucchia; a ogni sconfitta una voce in più rialza la squadra). Quando non ha più vita fa una domanda sola. Due risposte, due finali, e il mondo dopo non è più lo stesso; la campana del villaggio la suona chi ha risposto, per chi comincia. ·
**il gioco si ferma al 65** (deciso il 31 dicembre): l'ultimo livello lo dà la campana, in fondo alla storia, e il drago che a ogni livello se ne va quella volta resta (`shared/ultimo.js`, `drago_fedele.gd`) ·
**quattordici incontri** fra il 12 e il 61 (`note/incontri.md`): missioni in cui non si contano i mostri, con le loro regole (`server/incontri.js`) e le loro scene (`incontri.gd`, `incontri_selva.gd`, `incontri_confine.gd`); i tre prima del 30 stanno nel mondo aperto ·
**tutto quello che restava dello stile di prima** (31 dicembre e 1 gennaio, dopo «non mi piace lo stile del villaggio»): i quattro villaggi a mattoni (`note/mondo.md`), gente e banchi, creature e boss, tecniche a inchiostro e brace
(`note/effetti.md`), icone, ingresso, cielo dipinto, Giardino, luce e pieghe delle figure (`note/stile-antico.md`). Le sale delle Prove si guardano con `tools/banco/sale.sh`. ·
**il Guardaroba** (2 gennaio, «personalizzazione totale, visibili e non decide il player»: `note/guardaroba.md`): nove pezzi d'armatura, arma, tinte, aura, bagliori e corona scelti uno per uno o nascosti, per tutto l'account; i numeri non cambiano.

**Da fare**, in ordine di peso (30 dicembre, «cosa manca per renderlo un gioco completo»): far provare tutto a persone vere (per ora solo bot) · versioni leggere, fuse, delle figure lontane · prima del 12 le missioni sono ancora tutte «uccidine dodici»: qualche incontro in più, se quelli di adesso piacciono (idee in fondo a `note/incontri.md`).

**Da decidere con l'autore**: nomi nuovi delle classi (li dà lui: «Mietitore» e «Negromante» sono provvisori); se i calzari devono tornare a cambiare aspetto; un parere sulle musiche (nessuno le ha ancora ascoltate).

**Visto su un computer vero** (Windows, scheda forte, 25 dicembre): eseguibile e pacchetto partono, resa giusta di giorno e di notte, 116-330 fotogrammi al
secondo (numeri in `note/leggerezza.md`). **Mai verificato da nessuno**: una scheda media di qualche anno fa, i suoni all'ascolto, molti giocatori insieme
(otto bot insieme sì, uno per Via con le armi leggendarie in mano: `tools/prove/compagnia.mjs`).

## Avvio
```
npm install
npm start          # http://localhost:3000 — account GM: "admin" (server/config.json)
npm run gioca      # tutto da sé: Godot, importazione, mondo interno, personaggi pronti, «Prova tutto» (G)
npm run serata     # il giorno dopo una prova con gli amici: che cosa hanno scritto, in quali errori sono incappati, come girava da ognuno
```
Il client: `godot/LEGGIMI.md`. Comandi GM in chat: `/level 65`, `/item id quantità potenziamento rarità`, `/spawn tipo n [raggio]`, `/tp x z` (o il nome
di un luogo o di una mappa), `/ora 22 ferma`, `/meteo tempo`, `/destriero 20`, `/sigillo 15`, `/pianta n`, `/via id`, `/abilita id livello`, `/punti`,
`/suprema`, `/unico omote`, `/boss id`, `/missione c07`, `/invisibile`, `/vita %`, `/uccidi`, `/aiuto`; per provare in fretta: `/pronto 60`, `/prova cripta 5`, `/vicino obelisco`, `/presso fabbro`, `/gigante salta|cede|segno|anello` (col boss vicino),
`/pieno`, `/lampo`, `/slancio 5`, `/barcolla`, `/anima luna`, `/segreto un_ago`, `/segreto ritrova crepa`, `/incontro fuoco` (poi `quasi`, `abbatti`, `vinci`), `/cofani pronti 6 8`, `/casata fonda Tre Lanterne 7 5 7 4`, `/mercato prova`, `/mestiere impara erborista`, `/guardaroba tutto`, `/incursione tegata` (da dentro `/incursione domanda`), `/risposta no`, `/campana`, `/vicino relitti`, `/ricarica`, `/sgombra`, `/segnalazioni`, `/registrazioni apri|chiudi`, `/sfida re_miraggio`, `/grado 1-5`, `/potenzia 12`, `/pioggia`, `/sali`, `/immortale` (tutti nel pannello, tasto G).

## Struttura
- `server/` — Node.js (HTTP + WebSocket), logica autoritativa: `world.js` più i moduli installati su World (`mappe`, `missioni`, `bottino`,
  `altolivello`, `prove`, `luoghi`, `cielo`, `sociale`, `mischia`, `vie`, `servi`, `unici`, `incursioni`, `giganti`, `mano`, `anime`, `segreti`, `cofani`, `casata`, `mercato`, `mestieri`, `finale`, `ultimo`, `incontri`, `guardaroba`: un passo nuovo del giro del mondo va in `PASSI_DEL_GIRO`, non dentro `tick`; **mai due metodi con lo stesso nome**, il secondo copre il primo in silenzio e lo controlla
  `tools/prove/anime.mjs`), salvataggi JSON (`db.js`).
- `shared/` — dati (`data.js`: classi, abilità, oggetti, mostri; `vie.js`: le otto Vie; `unici.js`: i pezzi unici; `mano.js`: lampi e colpi preparati; `anime.js`: le armi leggendarie; `segreti.js`: i Segreti della Via; `cofani.js`: il premio della settimana; `casata.js`: gradi, ruoli, impegni e stemmi; `mercato.js`: forestieri, prezzi e gabella; `mestieri.js`: mestieri, ricette, effetti; `nodi.js`: dove si raccoglie; `finale.js`: la risposta a Tegata e la campana; `ultimo.js`: il livello 65; `incontri.js`: i quattordici incontri; `guardaroba.js`: che cosa si sceglie di far vedere, e come si trova; `missioni`, `mappe`, `prove`, `altolivello`, `luoghi`, `aspetto`, `cielo`, `sociale`,
  `postura`, `scenografia`) e geografia (`world.js`: terreno, villaggi, strade, ostacoli).
- `godot/` — il client: script in `godot/script/`, shader in `godot/shader/`, dati esportati in `godot/dati/`, modelli in `godot/modelli/`,
  texture, font e suoni. `tools/godot/` esporta i dati, dipinge terreno e mappe.
- `client/` — il vecchio client nel browser, **abbandonato**: `client/assets/` resta la sorgente dei modelli (`.glb`) che `npm run godot:dati` copia.
- `tools/blender/` script che costruiscono i modelli · `tools/sim/` bot e tarature (`npm run sim`, `farming`, `prova`; `tools/sim/boss.mjs`; per tarare in fretta `tools/sim/veloce.mjs` e `confronta.mjs`, in gruppo `otto.mjs`; quanto dura salire `crescita.mjs`; gli incontri `incontri.mjs`; le rotazioni di tutti in `rotazioni.mjs`) ·
  `tools/prove/` prove automatiche del server e delle schermate · `tools/suoni/` musica e suoni calcolati · `tools/gesti/` animazioni d'attacco calcolate ·
  `tools/effetti/` forme scolpite da codice: quelle di luce (mani, armi, drago), le statue, le rocce, le rovine, gli arrivi, i corvi · `tools/banco/` foto, client e server di prova.

## Come si lavora
- Dopo **ogni** ritocco: `tools/banco/sintassi.sh [script.gd …]` per gli script (4 s), `tools/banco/shader.sh [nome …]` per gli shader (su Windows `shader_veloce.sh`, e per le foto senza scheda `scena_win.sh`; 5-10 s:
  `--headless` non li compila). Dopo una classe nuova (`class_name`) `tools/banco/classi.sh`; dopo file nuovi (immagini, modelli, shader)
  `tools/banco/importa.sh`.
- Dopo aver toccato `shared/`: `npm run godot:dati` (i dati del client) e riavviare il server. Se cambiano terreno, villaggi, luoghi o piante si
  ridipinge anche la mappa (`tools/godot/mappe_dipinte.py`).
- Dopo aver cambiato un modello: `npm run godot:dati` e `tools/banco/importa.sh`, sennò Godot usa la copia vecchia. I corpi ricostruiti
  pesano 50 MB nella storia di GitHub: mandarli solo quando sono quelli buoni.
- Un lavoro è finito quando si è **visto** (foto del banco o del gioco vero, aperte e guardate) e le prove sono passate
  (`node tools/prove/NOME.mjs PORTA`, `tools/prove/accesso.sh`). Quello che non si è potuto verificare si scrive.
- Foto nel gioco vero: `tools/banco/server.sh PORTA` + `tools/banco/gioco.sh PORTA Personaggio cartella "copione"`; `DB_ARG=--veri` dà personaggi
  come dopo settimane di gioco. Con `PASSO=1` (server e client vanno avanti insieme, un fotogramma alla volta) i combattimenti si fotografano. Prato aperto per le
  foto: `/tp -200 -168`.
- I server si chiudono **solo per porta** (`tools/banco/server.sh PORTA spegni`), mai `pkill`: spegne quelli degli altri.
- Suoni e musica nel container non si ascoltano: si controllano coi numeri (`tools/suoni/controlla.py`).

## Squadra di agenti (`.claude/agents/`)
Richiesta dell'autore: «crea agenti adatti a coprire ogni ruolo di sviluppo». Un agente per ruolo, con competenze, file, insidie
e prove del suo mestiere; le regole dell'autore e quelle per lavorare insieme sono uguali in tutti. Li si usa per nome.

| agente | di che cosa si occupa | modifica? |
|---|---|---|
| `progettista-gioco` | regole e contenuti prima del codice: kit, meccaniche, piani di blocco | no |
| `server-regole` | server Node, dati condivisi, salvataggi, prove automatiche | sì |
| `client-godot` | codice del client: stato, entità, personaggi, rete, visuale | sì |
| `modelli-blender` | corpi, volti, capelli, armature, animazioni, importazioni | sì |
| `effetti-shader` | shader, tecniche, auree, stoffe, acqua, cielo | sì |
| `interfaccia` | accesso, creazione, barra, finestre, mappa, icone, tasti | sì |
| `mondo-atmosfera` | terreno, villaggi, luoghi, mappe, Prove come ambienti, meteo | sì |
| `mostri-boss` | figure, famiglie, boss, scontri | sì |
| `bilanciamento` | taratura con i bot | solo i numeri |
| `storia-testi` | missioni, dialoghi, descrizioni | i testi |
| `suoni-musica` | effetti sonori, fondi, musiche libere | sì |
| `collaudo` | prove e controllo qualità: segnala, non corregge | solo `tools/prove/` |
| `direzione-artistica` | giudica le foto coi gusti dell'autore | no |
| `prestazioni` | disegni, triangoli, luci, caricamento | sì |
| `rilascio` | eseguibili e pacchetti, **solo su richiesta** | sì |

- Come si divide un blocco: `progettista-gioco` se c'è da decidere; poi chi costruisce, insieme se i file sono diversi; poi
  `collaudo` e `direzione-artistica` sul risultato. Commit e push li fa sempre la sessione principale, che guarda le foto prima.
- Ognuno ha un suo intervallo di porte. Conviene affidare compiti stretti, coi file da leggere già nominati: ogni agente
  parte da zero (riceve questo file, non la conversazione) e legge da sé la nota del suo mestiere.
- Più agenti insieme: **una copia di lavoro a testa** (`tools/banco/albero.sh NOME`), così chi sbaglia non ferma gli altri; la sessione principale guarda
  le differenze, rifà le prove e poi le prende.
- **Banco di prova** (`tools/banco/`, istruzioni in `LEGGIMI.md`): gli script per foto, client, server e corpi, che prima stavano
  in una cartella temporanea. Fanno la fila da soli (a gettoni di memoria: vedi `posto` in `comune.sh`), perciò più agenti
  possono lanciarli insieme. In un container nuovo: `tools/banco/prepara.sh [blender]`.
- Quello che si impara va scritto **una volta sola**: nella nota dell'argomento (`note/`); nel file del ruolo se è una regola del mestiere; qui solo
  se serve a tutti (un gusto dell'autore, un'insidia comune, lo stato dei lavori). Questo file resta corto: si rilegge a ogni sessione.

## Da sapere sempre
**Dati e server**
- Un mostro normale resta **sotto i 1000 punti vita** (da 1000 il gioco lo tratta da élite: Postura, bottino). `lupo_alfa`, `terracotta`,
  `spirito_lanterna` e `bandito` servono anche a obelischi e boss: toccarli tocca anche quelli.
- `initSpawns` e la scenografia consumano generatori a seme fisso: le aggiunte vanno **in coda**, sennò si sposta tutto il resto.
- `DATA_VERSION` azzera abilità e barra di tutti: non alzarla se c'è un altro modo. Alle tabelle di `shared/aspetto.js` si aggiunge **in coda**
  (nei salvataggi ci sono gli indici).
- Per rimandare ai client l'aspetto cambiato di un'entità serve `e.vis++` oltre a `touch`.
- I numeri di chi gioca non si leggono da `SKILLS[…]` o `VIE[…]`: li cambiano Segreti e armi leggendarie. Sul server `tecnicaDi(p, id)`, `motore(p)`, `maestria(p)`, `segniDella(p)`; nel client `Segreti.tecnica(id)`.
- Nei testi del server i tasti sono segnaposto `{azione}` e il genere di chi gioca si evita, oppure `oa(p)`.
- Dopo ogni ritocco ai numeri si misura coi bot: contano i rapporti prima e dopo, non i valori assoluti (il bot non sbaglia mai).

**Client Godot**
- **Mai caricare modelli in un altro filo** (`load_threaded_request`): crolli all'avvio una volta su tre.
- Godot rinomina le ossa nei file con più scheletri (`hips_2`): `Destrieri.osso`, `Capi._su`, mai `find_bone` col nome nudo.
- Il glTF capovolge la v delle UV, Godot no: negli shader `1.0 - UV.y`. Con `cull_disabled` le normali sul rovescio le gira già Godot.
- Un `Color` dato a un parametro d'istanza (`set_instance_shader_parameter`) Godot lo rende lineare da sé; un `Vector3` no. Convertito due volte, il colore
  diventa quasi nero.
- `NODE_POSITION_WORLD` si legge solo dentro `vertex()`. `hint_depth_texture` nel container vale zero: non usarla.
- `custom_aabb` si conta dal nodo: una forma coi punti scritti nelle coordinate del mondo, e il nodo rimasto a zero, vicino al centro si vede e altrove mai. Il nodo si mette lì, e i punti si contano da lui.
- Fuori dall'albero niente `look_at`. `_ready`, `_process` e `_input` riscritti in una sottoclasse non chiamano quelli della madre.
- Particelle **non additive** con `BILLBOARD_PARTICLES`: serve `billboard_keep_scale = true`, sennò quelle non nate si vedono nere.

**Luce e colore**
- Le luci restano quasi bianche: il colore lo dà la passata finale (`tenebra_post`). Una luce calda sopra una figura parte da un colore chiaro
  (1,0 0,8 0,6): l'arancio della fiamma diventa rosso. In Forward+ ogni luce conta (prima al più 8 per mesh).
- Ciò che fa luce nei villaggi usa `Edifici.lume` e `Edifici.luce_notte`. I colori pastello sommati diventano bianchi: additivi bassi e saturi.
- La luce delle Prove si giudica nel gioco vero: l'anteprima non ha la passata finale.
- Si gioca guardando il personaggio di spalle: aure e segni addosso lo **incorniciano**, non gli coprono la schiena.

## Pipeline Blender
```
blender -b --factory-startup --python tools/blender/personaggio.py -- client/assets/personaggio.glb
blender -b --factory-startup --python tools/blender/animali.py -- client/assets/animali.glb
blender -b --factory-startup --python tools/blender/natura.py -- client/assets/natura.glb
blender -b --factory-startup --python tools/blender/importa_modello.py -- modelli/X.glb client/assets/modelli/X.glb --altezza 2.35
```
- I vestiti della gente del villaggio: `python3 tools/blender/gente.py -- uomo|donna` (pochi secondi, basta il modulo `bpy`; `note/corpi-armature.md`).
- `forme.py` strumenti comuni; `umanoide_anim.py` le 17 animazioni dell'umanoide (riusabili su altre armature).
- Convenzioni: Blender Z in alto, personaggio rivolto verso -Y; ossa umanoide `hips, spine, chest, neck, head,
  shoulder/upper_arm/forearm/hand_L/R, thigh/shin/foot_L/R`; animali con 19 ossa e azioni `specie:azione`.
- Il glTF capovolge la v delle UV: per dati nelle UV si scrive `1 - v`.
- La seconda UV (`Part`) indica la parte del modello (maschera di visibilità), la terza (`Ombra`) l'ombreggiatura dipinta.
- Nel container cloud la cottura (bake) di Cycles non funzionava (build di Ubuntu): con Blender ufficiale e GPU dovrebbe.
