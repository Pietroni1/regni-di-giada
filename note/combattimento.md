# Il combattimento

Regole del server, kit delle classi, taratura coi bot, gioco in gruppo. Gli effetti che si vedono stanno in `note/effetti.md`.
Dal 29 dicembre, sopra le otto Vie: **`note/mano.md`** (il finale preparato o a vuoto, il lampo di ogni Via, chi cade carico scoppia, barcollare; lo Slancio coi soli colpi arriva a tre) e **`note/anime.md`** (le armi
leggendarie che cambiano una tecnica). Dal 30 dicembre, dal livello 20, anche **`note/segreti.md`** (come ognuno cambia le sue tecniche).

## Sistema di combattimento (in corso)
Linea voluta dall'autore: generare risorsa in modo dinamico e scaricarla in tecniche epiche, quasi incantesimi; gioco
dinamico e divertente, difficoltà delle classi progressiva. **Niente schivata per ora** (l'ha esclusa lui).
- Fase 1 fatta: **Slancio** (`SLANCIO` in `shared/data.js`; `gainSlancio`/`giveRes` in `server/world.js`): ogni colpo a
  segno dà una tacca (max 5) che aumenta risorsa generata, rapidità e rigenerazione; cala se smetti di colpire.
  `BONUS_RISORSA`: risorsa extra per più bersagli colpiti, critici e uccisioni. Vale per tutte le classi.
  Client: tacche sotto la barra della risorsa (`ui.js`, `me.sl`), fermo-immagine e scossa sui colpi pesanti (`game.js`, `hitStop`).
- Fase 2 scritta: **Tecnica Suprema** (`SUPREMA`, `supremaOf` e le 4 tecniche `sup: true` in `shared/data.js`): barra
  `p.sup` che si riempie spendendo risorsa e punti, dal livello 15; tasto V o clic sulla barra; ondate (`waves`,
  `waveGap`) gestite in `tickPlayer`; effetti in `vfx.js`, rallentatore e lampo in `game.js`.
  Verificata dai numeri del server solo sulla Lama (4 ondate, barra azzerata, secondo lancio rifiutato).
  **Da verificare**: effetti a vista di tutte e 4, e Ombra/Monaco/Mistico in gioco (personaggi di prova Ombrina,
  Monachino, Mistichino già creati sull'account `admin` del database di prova).
- Fase 3 (superata dalla fase 4): **kit «2 accumuli + 4 scarichi»** per ogni Via (campo `ruolo` in `SKILLS`: `accumulo`, `medio`, `potente`).
  Di base: 2 accumuli (livello 1, gratuiti, generano risorsa/punti) e lo scarico medio singolo (livello 3). Dalla Via: scarico
  medio ad area (5), supporto (7), scarico potente singolo (9), scarico potente ad area (12), supporto (15), Suprema (15).
  Costi: medio 30-35, potente 45-60 (Mana 4-5% e 10-12%); per Ombra, Monaco e Mistico i potenti consumano anche tutti i punti.
  Energia 5,5/s e Chi 7/s: senza accumuli non si regge il ritmo. `DATA_VERSION = 4` azzera abilità e barra rapida.
  Mistico: accumuli con tempo di lancio, scarichi istantanei; la Benedizione ha cure al posto dei danni (`spendBonus`).
  Motore: i `dot` valgono anche per le tecniche ad area, `waves` anche fuori dalle Supreme, passivo `chainHeal` (Loto).
  Client: ruolo nel tooltip e nella finestra Abilità, tacca colorata sotto i tasti della barra (verde/oro/rosso).
- **Fase 4 — kit a pochi tasti (richiesta dell'autore, sostituisce i kit della fase 3)**: vuole 4-5 tasti per classe, colpi
  base «sempre spalmabili», finali epici, **niente sequenze di tasti** ma passive in stile maestria; farming alla Metin,
  dungeon alla WoW con interruzioni e stordimenti, PvP misto; la Benedizione resta guaritore.
  Ogni Via: 2 colpi base (`ruolo: 'accumulo'`: uno singolo con `pts: 1`, uno ad area con `risonanza: true`), 1 colpo
  finale (`finale: true`, `ruolo: 'potente'`), 1 interruzione (`interrupt: true`, fuori dal tempo globale) e, tranne la
  Lama, 1 mossa di Via; più la Suprema. Prima della Via c'è un finale di base (`finoVia: true`) che quello della Via
  sostituisce anche nella barra rapida. `DATA_VERSION = 5` azzera abilità e barra dei personaggi esistenti.
  Regole in `COMBAT` (`shared/data.js`) e `resolveSkill` (`server/world.js`):
  - **Concentrazione** (i punti di tutte le classi: Impeto, Punti combo, Sfere, Cariche): il finale li consuma, +9% a punto;
  - **Risonanza** (effetto `risonanza`): il colpo base ad area che prende ≥3 nemici la accende; il finale la consuma e
    colpisce (o cura) tutti attorno al bersaglio al 60% a testa; l'effetto parte con `ris: 1`;
  - **Maestrie** (`VIE[via].maestria`): slancio (Fulmine), baluardo (Montagna), veleno (Pugnali), distanza (Arco),
    ritmo (Ferro), cura (Loto), critPts (Tempesta), grazia (Benedizione: i danni dei colpi base curano il più ferito);
  - **Lanci dei mostri** (`MOBS[..].cast`: arciere bandito, spirito della lanterna, generale, lanterna e custode della
    cripta): effetti `mcast` / `mcastend`; stordimento, Squilibrio e interruzione li spezzano (`interrompi`);
  - **PvP**: stordimenti ripetuti entro 15 s durano la metà, poi un quarto, poi immunità (`stun`).
  Simulazione aggiornata (`rotazione` in `tools/sim/simula.mjs`). Misura dopo la taratura (40 s, velocità 4, una prova
  per scenario): Vie da danno entro ±8% fra loro al livello 30 su 1 bersaglio (1087-1264 DPS), su 5 bersagli (2670-3071)
  e al livello 15 (473-533); Montagna al 58-64%, Benedizione al 57% su un bersaglio e al 39% su cinque (il suo finale cura,
  non fa danni); barra Suprema ~53 s. Non misurato a velocità reale né con più ripetizioni; cure e tenuta del difensore
  non sono misurate. Visto a schermo nel client Godot (Lama): Risonanza, finale ad area, lancio di una Lanterna Insonne
  con la barra, interruzione con la Carica e stordimento.
- **Ritmo raddoppiato, scatti e potenziamenti di classe** (richiesta dell'autore: «dimezza il gcd», «ombra deve
  teletrasportarsi dietro il bersaglio e il lama charga davanti a lui», «una spell di buff per ogni classe»):
  `GCD_MS` 500 (minimo 375); per non raddoppiare i danni `COMBAT.scalaTecniche` = 0,62 moltiplica i danni di ogni tecnica
  (non gli attacchi base né le cure), i lanci del Mistico sono dimezzati (Dardo 0,5 s, Sfera 0,6 s) e la barra Suprema
  si riempie più piano (`perRes` 0,052, `perManaPct` 0,36). Misura (30 s, velocità 4, una prova): Vie da danno fra
  1234 e 1496 danni al secondo (−11% … +8%), Montagna 63%, Benedizione 58%, barra Suprema 46-58 s (Tempesta 33 s prima
  dell'ultimo ritocco a `perManaPct`, non rimisurata). Cure e farming non rimisurati con il ritmo nuovo.
  Scatti (`resolveSkill`): la carica si ferma davanti al bersaglio sulla linea d'arrivo; con `behindDash` si riappare alle
  spalle rispetto a dove il bersaglio guarda (`target.r`) e l'effetto porta `tp: 1` (il client lo mostra come teletrasporto).
  Potenziamenti (livello 8, fuori dal tempo globale, in `baseSkills`): Lama `grido_guerra` (12 s, danni + e danni subiti −,
  anche ai compagni entro 15 m, +25 Ira), Ombra `velo_ombra` (10 s, critico e velocità, +30 Energia), Monaco
  `respiro_drago` (12 s, rapidità e furto di vita, +2 Sfere), Mistico `benedizione_astri` (15 s, attacco e rigenerazione,
  anche ai compagni entro 20 m, +12% Mana). Campi nuovi: `gruppo` (raggio), `manaPct`; statistiche dei buff `lifesteal`,
  `spdPct`. Provato con un bot: i 4 potenziamenti si attivano, l'Ombra arriva dietro, la Lama sulla linea di carica.
- **Fase 5 — flow** (richiesta dell'autore: «rendilo fluido, con un flow divertente e rapido, parola chiave FLOW»).
  Diagnosi: nel farming il bot camminava il 70-77% del tempo (branchi distanti, Slancio e Ira che calavano fra un branco e
  l'altro); Monaco, Mistico e Ombra con l'arco non avevano modo di avvicinarsi o riposizionarsi; i lanci del Mistico si
  annullavano muovendosi; dopo uno scatto il client spegneva l'attacco automatico (`_su_pos` azzerava `intento`) e i tasti
  WASD lo spegnevano sempre; le uccisioni rendevano solo 10 punti di risorsa; l'interruzione riuscita rendeva solo risorsa;
  l'Arco aveva due potenziamenti quasi uguali (Occhio del Falco e Velo d'Ombra); la Montagna (difensore) non aveva
  provocazione né difesa attiva. Cambiato (server, dati, client Godot; `DATA_VERSION` resta 5):
  - **Serie di uccisioni** (`SERIE` in `shared/data.js`, `uccisione` in `server/world.js`, chiamata da `mobDie` per chi ha
    combattuto il mostro entro 40 m): ogni uccisione entro 7 s dalla precedente allunga la serie; in serie si corre più
    veloci (+4% a uccisione, max +24%: in `recalc`), Slancio e Ira non calano, ogni uccisione toglie 2 s alle ricariche
    degli scatti (`scatto: true`) e 1 s a quella del potenziamento (`potenziamento: true`; messaggio `cd` con `rid` e `tot`),
    ogni 5 uccisioni un'Occasione. Al client arriva in `me`/`r` (`se`, `sems`): scritta «Serie ×N +X%» accanto allo Slancio.
  - **Occasione** (effetto `occasione`, `finaleGratis`): il prossimo finale non costa risorsa e vale come Concentrazione piena
    (5 punti). Viene da un colpo base a segno (`COMBAT.occasionePct` = 6%), da ogni interruzione riuscita (`interrompi`) e
    dalla serie. Il tasto del finale lampeggia come per la Risonanza.
  - **Scatti per tutti**: Carica (Lama, ora +20 Ira), Passo d'Ombra (Pugnali), **Ala di Vento** (Arco, sostituisce il tasto
    Occhio del Falco: `dashDist` 9, porta a 9 m dal bersaglio avanti o indietro, raffica di penne che rallenta, 2 Punti
    combo e l'effetto Occhio del Falco per 6 s), **Calcio Volante** (Monaco, base, livello 4: balzo fino a 12 m, +1 Sfera),
    **Passo di Luce** (Mistico, base, livello 4: tipo `blink`, 10 m nella direzione `r` mandata dal client con `skill`).
  - **Radici della Montagna** (Montagna, livello 7, mossa di Via): provoca tutti i nemici entro 8 m (`provoca`, stessa logica
    della vecchia `taunt`) e dà Pelle di Pietra per 10 s.
  - **Lanci in movimento**: Dardo e Sfera hanno `mobile: true` (il server non li annulla in `onMove`, il client non manda `cancel`).
  - Client: attacco automatico che continua camminando con WASD sul bersaglio già ingaggiato (`_attacco_in_movimento`), lo
    scatto non spegne l'attacco, ruoli «Scatto» (viola) e «Potenziamento» (arancio) sotto i tasti (`Hud.ruolo_di`), icone
    disegnate per le tecniche nuove, i 4 potenziamenti e l'Occasione (`icone.gd`), aiuto in gioco aggiornato.
  - Tecniche tolte (Occhio del Falco come tasto): `pulisciTecniche` in `migrate` restituisce i punti spesi e toglie il tasto.
  - Simulazione: i bot di `npm run sim` ora usano anche i potenziamenti di classe e le mosse nuove (prima no: i numeri
    vecchi erano un po' più bassi del gioco vero); `npm run farming` usa gli scatti per avvicinarsi (`scatti` nella tabella
    `ROTAZIONI`) e stampa scatti al minuto e serie massima. Prova funzionale delle meccaniche nuove: 18 verifiche con un bot.
  Taratura dopo le aggiunte: Occhio del Falco rapidità 15% (era 25%, ora 6 s legato all'Ala di Vento), Freccia
  Perforante 2,8 (era 2,9), Raffica 3,9 (era 3,75). Misura (60 s, velocità 2, 2 in parallelo, una prova; la macchina era
  molto carica: contano i rapporti; «prima» = codice precedente con lo stesso bot che usa anche i potenziamenti):

  | scenario | prima (min … max delle Vie da danno) | dopo | Montagna | Benedizione |
  |---|---|---|---|---|
  | liv. 30, 1 bersaglio | 1313 … 1567 (−9% / +9%) | 1396 … 1629 (−8% / +7%) | 64% → 62% | 56% → 54% |
  | liv. 30, 5 bersagli | 3274 … 4068 (−9% / +13%) | 3354 … 4016 (−9% / +9%) | 65% → 64% | 39% → 37% |
  | liv. 15, 1 bersaglio | 574 … 663 (−7% / +7%) | 612 … 690 (−4% / +8%) | 64% → 65% | 58% → 59% |

  Barra Suprema invariata (45-54 s su un bersaglio; Tempesta 36 s su 5 bersagli come prima). Farming (`npm run farming
  -- --minuti 3 --vie fulmine,arco,ferro,tempesta`, velocità 3; prima → dopo): uccisioni al minuto bassa 64-69 → 85-93,
  media 51-57 → 65-73; esperienza al minuto +23…+35%; tempo a camminare da 53-78% a 53-67% (Fulmine 76 → 67%, Arco 71 → 57-65%); 7-14 scatti al minuto; la
  serie in pratica non si spezza mai (massimo 56-128 uccisioni). **Da sapere**: l'esperienza all'ora sale di circa un terzo
  (e il bottino all'ora con lei); se è troppo, abbassare `SERIE.velMax` o `scattoS` prima dei mostri.
  Non verificati: la resa a vista degli scatti nuovi (gli effetti li disegna `effetti.gd`, `fx: 'dash'`/`'quake'`), il
  Passo di Luce con mouse e tastiera veri, cure e tenuta del difensore con le Radici in un dungeon vero.
- **Tempo globale riportato a 1 secondo** (l'autore, dopo aver provato il mezzo secondo: «troppo spammoso»): `GCD_MS` 1000
  (minimo 750), `COMBAT.scalaTecniche` 1, lanci del Mistico 1,0 s (Dardo) e 1,2 s (Sfera), `SUPREMA.perRes` 0,082 e
  `perManaPct` 0,58 come prima. **Non riproporre il tempo globale dimezzato.** Restano scatti, potenziamenti, Serie e
  Occasione. Freccia Perforante 2,55 (con il tempo lungo l'Arco era a +14%). Misura (30 s, velocità 4, una prova): Vie da
  danno 1216-1422 (−7% … +9%), Montagna 63%, Benedizione 52%, barra Suprema 50-63 s (Benedizione ~94 s: da riguardare).
- **Auree di classe al posto dei potenziamenti a tempo** (l'autore: «cambia l'idea di spell passive con buff, pensa alle
  auree»): le quattro tecniche del livello 8 (stessi id) sono ora `type: 'aura'`, `aura: true`: un tasto le accende e
  restano finché non si ripreme, si cade o si cambia Via (`mettiAura` in `server/world.js`; `p.aura`, effetto in
  `p.buffs` con `aura: true` senza scadenza). **Aura di Guerra** (Lama: danni +, danni subiti −; gruppo entro 15 m),
  **Aura d'Ombra** (critico e velocità), **Aura del Drago** (Monaco: rapidità e furto di vita), **Aura degli Astri**
  (Mistico: attacco e rigenerazione; gruppo entro 20 m). Valori circa il 40% dei vecchi potenziamenti a tempo, niente
  risorsa regalata all'accensione. `tickAure`: i compagni di gruppo nel raggio la ricevono come effetto breve rinnovato
  ogni secondo. Agli altri: `au` nelle info del giocatore ed effetto `{ k: 'aura', s, a }`. Client Godot:
  `Personaggio.metti_aura` (gli oggetti che girano attorno al corpo li fa `Tecniche.aura`: note/effetti.md; prima era un cerchio di rune a terra), ruolo «Aura» sotto il tasto, icona senza conto alla rovescia.
  I bot di `sim` e `farming` la accendono una volta. Misura (30 s, velocità 4): Vie da danno −5% … +5%.
  Viste a schermo in gioco le quattro auree accese. Non visti: spegnimento, aura vista da un altro giocatore, gruppo.
  Il client nel browser non le mostra. `SERIE.potS` non serve più (nessuna tecnica `potenziamento`).
- **Tecnica Suprema nella rotazione** (l'autore: «non voglio che si carichi ma che faccia parte della rotazione, con del
  cd»): niente più barra che si riempie spendendo risorsa. `SUPREMA = { cd: 30, finaleS: 2 }`: ricarica di 30 s che ogni
  colpo finale accorcia di 2 s (`p.supAt` in `server/world.js`; `supPct` → `su` 0-100 e `sums` millisecondi nei messaggi
  `me`/`r`, così bot e client restano compatibili). Torna pronta ogni 14-15 s (Mistico 18-22 s, fa meno finali). Danni
  ridotti del 15% (Lama 2,2, Ombra 0,94, Monaco 3,05; Mistico invariato) e **Mille Ombre** ora colpisce anche attorno al
  bersaglio (`splash: 5`: su un gruppo l'Ombra restava indietro). Client: la barra sotto la risorsa si riempie col tempo,
  mostra i secondi e lampeggia «PRONTA» (`Hud._aggiorna_suprema`). GM `/suprema` la rende pronta.
  Misura (40 s, velocità 4, una prova, macchina carica): 1 bersaglio Vie da danno −4% … +5%, Montagna 67%, Benedizione
  60%, Suprema al 10-19% dei danni; 5 bersagli −12% … +11%, Suprema 8-31%. **Non visto a schermo** (macchina satura).
- **Ombra: assassino a Marchi** (terza versione). Storia: il kit «generatore e scarichi a Punti combo con Flusso» è stato
  **bocciato dall'autore** («non mi piace il gameplay, rifallo»: colpi senza impatto, non sembrava un assassino); ha scelto
  «assassino a Marchi». **Non riproporre Flusso, Taglio Gemello, scarichi a Punti.** Le altre tre classi hanno ancora il kit
  della fase 4: prima di portarle a uno schema nuovo chiedere all'autore.
  - **Marchi** (`CLASSES.ombra.marchi = { max: 5, dur: 14 }`; `marchiDi`, `mettiMarchi`, `togliMarchi` in `server/world.js`;
    stanno sul nemico in `e.marchi[idGiocatore]`): li incidono le tecniche con `marca: N` (anche a ogni ondata). Effetto
    `marchi` a tutti i vicini (`d`, `s`, `n`, `ms`; `boom: N` quando esplodono). Con la Via dei Pugnali ogni Marchio avvelena.
  - Tecniche: **Colpo Rapido** (12 Energia, 1 Marchio; 2 alle spalle o in Agguato: `behind.marchi`), **Esecuzione** (id
    `taglio_netto`; con la Via **Morso della Vipera** `taglio_finale` / **Freccia Perforante**; `finale: true`, 25 Energia,
    `esplode: { pct: 60, raggio: 6, catena: 60, energia: 25 }`: +60% per Marchio, i nemici marchiati entro 6 m saltano a
    catena, se il bersaglio cade rende Energia e azzera le ricariche degli scatti), **Passo d'Ombra** (ora di base, livello
    3, ricarica 8 s: alle spalle + effetto `agguato` per 5 s), **Ventaglio** (30 Energia, 1 Marchio a tutti), **Danza delle
    Lame / Pioggia di Frecce** (livello 10, 4 ondate, un Marchio a ondata su tutta la zona, ricarica 16 s), Colpo alla Gola,
    Ala di Vento (marca), Mille Ombre (`marca: 2`). Risveglio **Eclissi**: Colpo Rapido gratuito e un Marchio in più.
    L'Occasione rende gratuita l'Esecuzione e vale come prima per il finale. I Punti combo non si usano più per l'Ombra.
  - Client: schegge cremisi che girano attorno al nemico (`Afflizioni.marchi`, `Entita.marchi`), contatore «✦✦✦··» sotto
    l'Energia per il bersaglio (`gioco.marchi_miei`), tasto dell'Esecuzione che lampeggia a 5 Marchi, esplosione
    (`Effetti.esplosione_marchi`: i tagli si chiudono uno dopo l'altro, poi lo scoppio; scritta «ESECUZIONE ✦×N» e
    fermo-immagine proporzionale). Restano gli effetti per tecnica e per arma (`_ombra_lame`, `_ombra_arco`, `dardo()`),
    **senza segni a terra**, e gli **effetti addosso ai nemici** (`afflizioni.gd`: effetto `aff` per danni nel tempo, marchi
    e rallentamenti; veleno, sangue, stelle dello stordimento, brina; valgono per tutte le classi).
  - Bot (`ombra()` in `simula.mjs` e `farming.mjs`): Colpo Rapido fino a 5 Marchi poi Esecuzione; sui gruppi danza,
    Ventaglio, Esecuzione a 3 Marchi. Misura (60 s, velocità 4, una prova): liv. 30 su 1 bersaglio Pugnali e Arco ±0%; su 5
    bersagli +12% / +4%; liv. 15 +4% / −2%. Esecuzione a 5 Marchi ~2050 contro ~290 del Colpo Rapido (livello 40).
    Farming zona media 60 uccisioni/min, nessuna morte.
  - Prove a schermo: con `--fixed-fps` i Marchi (14 s d'orologio) scadevano fra un comando e l'altro: avviare il server
    con l'orologio rallentato, `SIM_VELOCITA=0.06 node --import ./tools/sim/orologio.mjs server/index.js`.
  - Visto in gioco (pugnali): Marchi sul nemico e nel riquadro, Agguato, Esecuzione a 5 Marchi, Danza e catena su 4
    fantocci. **Non visti**: con l'arco, l'uccisione che rende il Passo d'Ombra, PvP, Marchi di due Ombre sullo stesso nemico.
- **Risvegli: i cooldown offensivi** (l'autore: «cooldown offensivi per tutte le classi: abilità che potenziano le abilità
  base e le cambiano, cambiano colori ed effetti»). Una tecnica per classe, livello 12, in `baseSkills`: `type: 'buff'`,
  `risveglio: true`, fuori dal tempo globale, ricarica 60 s, effetto di 12 s (stesso id per tecnica ed effetto).
  `BUFFS[id].risveglio` dice come cambiano i colpi base (ruolo `accumulo` o `base: true`): `eco` (secondo colpo al N%),
  `scoppio` (il colpo singolo esplode attorno al bersaglio), `genPct`, `gratis`, `ptsExtra`, `istantanei`; più `stats`
  (`dmgPct`) per tutta la durata. In `resolveSkill`: `risv`, `scalaColpo`, e `pot: 1` nell'effetto `sk` del colpo base.
  **Risveglio del Drago** (Lama: Squarcio e Fendente colpiscono due volte, +50% Ira; rosso e oro), **Eclissi** (Ombra:
  Colpo Rapido gratuito e 3 Punti, un taglio in più anche sul Taglio Gemello; bianco lunare e cremisi), **Cuore del Sole**
  (Monaco: il Pugno esplode attorno al bersaglio e dà una Sfera in più, il Calcio colpisce due volte; bianco e oro),
  **Congiunzione** (Mistico: Dardo e Sfera istantanei e a coppie; oro). Client: `Effetti.PALETTE_RISVEGLIO`, `_potenziato`
  (l'effetto in più per classe), `_risveglio_accendi`, `risveglio()` (il corpo arde finché dura: effetto `risveglio` con
  `a`, `ms`, a tutti i vicini); ruolo «Risveglio» (tacca d'oro), i tasti dei colpi base hanno la cornice d'oro finché
  dura, icone nuove. I bot di `sim` e `farming` lo usano appena pronto. Misura (60 s, velocità 4, una prova): Vie da
  danno −5% … +3%, Montagna 65%, Benedizione 59%; i danni salgono di circa il 5% per tutti.
- **Contatore dei danni** (`godot/script/contatore.gd`, tasto **N** rimappabile, visibile di base, scelta salvata):
  si alimenta dagli effetti `hit` (nessun messaggio nuovo): danni al secondo, totale e quota di ogni giocatore in vista
  (barre nel colore della classe), e le quattro tecniche proprie più pesanti. Vista «Scontro» (si chiude dopo 6 s senza
  colpi) o «Totale» (clic per cambiare, clic destro per azzerare). Non conta le cure.
- **Postura** di élite e boss: fatta (`shared/postura.js`, `colpisciPostura`/`tickPostura` nel server, barre nel client).
- **Simulazione senza browser**: `npm run sim` (`tools/sim/simula.mjs`). Avvia da sé un server di prova, crea un personaggio
  per Via (livello, arma, punti statistica e abilità), lo porta davanti ai fantocci e gioca una rotazione sensata (tabella
  `ROTAZIONI` nel file); stampa danni al secondo, quote per ruolo, danno per uso e per punto di risorsa degli scarichi,
  risorsa sprecata, tempo della barra Suprema, Squilibri e il confronto con gli obiettivi di taratura.
  Opzioni: `--livello 30 --secondi 60 --vie fulmine,arco --bersagli 1|5 --ripeti 2 --dettagli --json file`;
  `--velocita 4` accelera l'orologio del server (per tarare in fretta; i numeri definitivi a velocità 1).
  Dopo ogni ritocco ai numeri di `shared/data.js`: `npm run sim -- --velocita 4`, anche con `--bersagli 5` e `--livello 15`.
  `/spawn tipo n [raggio]` ha un raggio facoltativo (serve allo strumento per i gruppi stretti).
- **Taratura fatta con lo strumento** (solo numeri: moltiplicatori, costi, `RESOURCES`, `SUPREMA`, `BONUS_RISORSA`).
  Obiettivi: Vie da danno entro ±10% (±15% su 5 bersagli), difensore e guaritore al 60-75%, scarico potente più forte del
  medio per uso ma meno per punto di risorsa, accumuli al 20-35% dei danni, barra Suprema in 45-60 s, Suprema sotto il 20%.
  Risultato (danni al secondo, 60 s, media di 2 prove a velocità reale; fra parentesi i secondi della barra Suprema al 30):

  | Via | liv. 30, 1 bersaglio | liv. 30, 5 bersagli | liv. 15, 1 bersaglio | liv. 15, 5 bersagli |
  |---|---|---|---|---|
  | fulmine | 987 (54 s) | 2267 (46 s) | 454 | 997 |
  | montagna (difensore) | 684 (54 s) | 1599 (48 s) | 316 | 710 |
  | pugnali | 1103 (54 s) | 2211 (46 s) | 442 | 945 |
  | arco | 1039 (51 s) | 2304 (45 s) | 421 | 933 |
  | ferro | 1010 (50 s) | 2273 (45 s) | 459 | 1033 |
  | loto | 973 (53 s) | 2302 (47 s) | 446 | 1034 |
  | tempesta | 1034 (53 s) | 2122 (45 s) | 485 | 979 |
  | benedizione (guaritore) | 664 (57 s) | 1012 (57 s) | 292 | 460 |

  Prima della taratura, con lo stesso bot: da 789 (loto) a 1266 (pugnali) su un bersaglio, da 1557 a 3170 su cinque.
  Come gioca il bot: 2 punti statistica su 3 al valore primario (la Montagna 2 su 3 in vitalità, da difensore), di fronte
  al bersaglio, scarico potente a punti pieni, scarico medio con la risorsa che avanza; contro un gruppo il Monaco usa
  Calcio della Gru + scarico medio ad area (la sequenza rende meno); il guaritore fa danni tenendo su di sé Loto e Scudo.
  **Fuori obiettivo, da sapere**: accumuli dell'Arco al 17% (la Freccia Inchiodante, che pure dà punti, conta come supporto: con lei 25%) e
  dell'Ombra al 10% su 5 bersagli (i suoi accumuli colpiscono un nemico solo); Benedizione al 45% su 5 bersagli (non ha
  scarichi ad area che fanno danni); in prove lunghe (180 s) il Mistico cala del 5-10% perché il Mana si consuma.
  Gli attacchi base pesano molto (dal 13% del Mistico al 39% dei Pugnali): per questo gli scarichi dei Pugnali sono bassi.
- Due difetti del motore corretti durante la taratura: l'effetto «prossimo accumulo istantaneo» (Tempesta Imminente) veniva
  consumato dal lancio già in corso; le Cariche spese da Scudo di Giada e Pioggia di Petali non riempivano la barra Suprema.
- Da fare: prova a vista giocando (soprattutto cure e difensore: lo strumento misura solo i danni), effetti da ricontrollare
  su PC con GPU. La Postura (`shared/postura.js`) non è stata tarata: il Mistico squilibra il fantoccio 2-3 volte al minuto,
  le altre classi 5.

## Gioco in gruppo (prova con bot)
L'autore gioca con 2-3 amici: `node tools/prove/gruppo.mjs [porta]` (65 verifiche, ~6 min; `--solo gruppo,auree,cure,
difensore,serie,bottino,missioni,prova,arena,disconnessione`) con difensore Montagna, guaritrice Benedizione, Monaco del
Loto, un estraneo dello stesso regno e uno straniero, tutti di livello 40. Il server di prova dà il GM agli account in
`GM_ACCOUNTS` (variabile d'ambiente, non va in `config.json`); comando GM nuovo `/vita %` (0 = cadi).
- Difetti trovati e corretti: (1) la minaccia non contava: un mostro restava su chi l'aveva preso per primo finché non
  moriva o veniva provocato (la «minaccia ×4» della Montagna non serviva) → `updateMob` ogni 0,5 s passa a chi ha più del
  110% della minaccia del bersaglio; (2) la Serie toccava solo chi aveva colpito: il guaritore restava indietro senza la
  corsa in più → valgono anche i compagni di gruppo entro 40 m; (3) i pezzi della classe cadevano quasi sempre per chi fa
  più danni → in gruppo la classe va a turno fra i compagni vicini (`extraDrops(m, top, perChi)`), il bottino resta del
  gruppo; (4) l'oggetto delle missioni «raccogli» caduto per un compagno lo poteva raccogliere chiunque del gruppo (e
  contava per lui) → `spawnDrop(..., solo)` solo per chi ha la missione (per 60 s); (5) una disconnessione toglieva dal
  gruppo (sciogliendo quello di due) e dalla Prova, e se era il capo il sigillo scendeva → `removePlayer` lascia il posto
  per 5 minuti (`assenti`, `rientra` in `addPlayer`): si rientra nel gruppo e nella Prova non finita; il sigillo scende
  solo se la Prova si chiude incompiuta; nel riquadro del gruppo i disconnessi compaiono in grigio (`off` nel messaggio
  `party`); (6) stordimenti in PvP (vedi sopra); (7) la propria aura e la stessa aura ricevuta da un compagno si sommavano
  per 2,5 s (`mettiAura`); (8) l'icona dell'aura ricevuta da un compagno spariva dopo 2,5 s nel client (l'effetto si
  rinnova ogni secondo senza un nuovo `me`) → mandata senza scadenza come le auree; (9) client Godot: il riquadro del
  bersaglio offriva «Invita nel gruppo» anche sui compagni e a chi non è capogruppo → solo se si può invitare.
- Client Godot con due bot accanto (foto con il copione): riquadri dei compagni con vita e risorsa, aura degli Astri e del
  Drago dei compagni, tecniche del monaco sul fantoccio, riquadro e targhetta dell'alleato selezionato, cura ricevuta.
  Copione nuovo: `accetta` aspetta l'invito, `finche_gruppo N`, `finche_vita < 50`, `finche_cura`, `seleziona Nome`.
- Verificato e funzionante: inviti, capogruppo, uscita, espulsione; auree ai compagni nel raggio e non agli estranei,
  `au` per chi arriva, spegnimento e morte; cure sull'alleato scelto, sul più ferito, Grazia, Risonanza che cura il gruppo,
  Scudo di Giada, maestria del Loto (il `chainHeal` del Loto non esiste più dalla fase 4), niente cure a un altro regno;
  Radici della Montagna su élite e branco; Occasione di ciascuno; esperienza (40% a testa in tre) e tael divisi; missioni
  dei compagni entro 80 m; Prova del Sigillo in tre con una morte, un rientro e le ricompense a tutti; arena.
- Lasciati: le cure non generano minaccia (i mostri non si girano sul guaritore); chi viene espulso dal gruppo resta
  nella Prova; il compagno lontano più di 80 m non prende esperienza né missioni.
- Misura della tenuta (`--misura [--secondi 60] [--ripeti N] [--senza-guaritore] [--elite …] [--branco …] [--equip
  up,rarità]`): difensore e guaritrice di livello 40 con pezzi del 40 comuni +0, contro un Campione d'Arenaria (élite
  48) e branchi di 5 Guerrieri d'Arenaria (47) rimessi appena cadono, 60 s (2 prove): ~100 colpi ricevuti, danni in
  arrivo 26-32 al secondo (meno dell'1% della vita di 3445 al secondo), tutti assorbiti dallo Scudo di Giada; cure
  effettive 0-2 al secondo (non c'è niente da curare), vita minima 95-100%, nessuna morte; il difensore infligge 615-636
  danni al secondo e abbatte 8 branchi al minuto. Senza guaritore: 33 danni al secondo, vita minima 88%, la Pelle di Pietra
  basta. Con pezzi +9 Pregiati la difesa sale da 235 a 368 e i danni subiti scendono ancora. **Da sapere per la taratura**:
  con la formula `60 / (60 + difesa)` un difensore del 40 quasi non sente i mostri del 47-48 nel mondo aperto; il
  bisogno del guaritore va misurato nelle Prove a sigillo alto e contro i boss (non fatto).

## Ritmo dei colpi (23 dicembre)
L'autore: «la velocità di animazione di attacco che è molto alta». Meno colpi e più pesanti, **con la stessa forza al secondo**: gli attacchi
normali sono circa il 40% in meno (col bastone fino al 20%). Sostituisce i numeri di prima (intervalli di 0,76-1,3 s, tempo globale minimo 750).
- **Una formula sola**, `ritmo(base, min, passo, velocità)` in `shared/data.js`: un colpo ogni `base / velocità` ms, mai sotto `min`, che
  pesa `intervallo × velocità / passo`. Il danno al secondo è sempre `velocità / passo`: la Rapidità che al minimo non può più accorciare
  l'attesa diventa colpo più pesante. **Per cambiare il ritmo si toccano `aspd` e `min` di `WEAPON_TYPES`, per la forza `passo`.**
- Attacchi normali (base → minimo): spada 1900 → 1400, pugnali 1350 → 1000, arco 2000 → 1500, pugni e mani nude 1250 → 950, bastone 2000 →
  1500. `recalc` dà `p.aspd` e `p.pesoColpo`; in `onAttack` vanno a peso danno, risorsa dal critico e Slancio (la parte di tacca che avanza
  resta in `slancioResto`). Chi aggiunge qualcosa «a ogni attacco» lo moltiplichi per il peso, sennò rende il 40% in meno.
- Tempo globale: minimo 900. La Rapidità in più, fino a quella che prima lo portava a 750 (`GCD_PIENO_MS`), diventa peso delle tecniche senza
  ricarica propria (`ritmoTecnica`): danno, Postura, cura, risorsa resa, Slancio, secondi tolti alla Suprema, probabilità d'Occasione. Costi,
  punti, Marchi e veleni restano a lancio. Lo stesso per i lanci del Mistico, che non finiscono mai prima del tempo globale.
- Il `passo` è il vecchio intervallo dell'arma, tranne il bastone (1600, era 1300): il Mistico attacca solo fra un lancio e l'altro e prima
  perdeva un colpo su cinque nell'attesa, ora no; con 1300 al livello 5 era a +5…+7%. Chi attacca e basta, senza lanciare, fa il 19% in meno.
- Un attacco può arrivare fino a 300 ms prima (`ANTICIPO_MS`), ma il successivo si conta da quando toccava lui: chi ne manda troppi non
  guadagna niente, chi ha la linea ballerina ne perde meno di prima.
- Misurato coi bot con gli stessi semi, prima e dopo, tutte le Vie dal livello 5 al 64: danno al secondo, uccisioni, esperienza e danni subiti
  entro ±3% in media, boss entro ±5%. Fanno eccezione l'Ombra di livello 5 su cinque fantocci (+10%, nel farming non si vede) e la squadra senza
  scudo né cure contro il Colosso, troppo capricciosa per dirlo (64 scontri per parte: mediana 178 → 189 s, scontri oltre 350 s 4 → 8).
  Il colpo grosso spreca di più sull'ultimo mostro: ci perde soprattutto l'Arco (−2,5% di esperienza).
- Prova: `node tools/prove/ritmo.mjs [porta]` (72 verifiche, 30 s), da rifare quando si toccano intervalli, tempo globale o quel che rende un colpo.
- **Durante un lancio la tecnica premuta aspetta il `castend` del server** (`usa_tecnica` in `gioco.gd`). Prima partiva 30 ms avanti e, col server
  vicino, `onSkill` la rifiutava: il Mistico che premeva una volta sola la perdeva sempre. Tenerla in coda sul server chiuderebbe anche il viaggio
  della rete, ma non lascerebbe più tempo agli attacchi normali: sarebbe da ritarare.

## Mietitore e Negromante (26 dicembre): Monaco e Mistico non ci sono più
Richiesta dell'autore: «togliamo monk e il caster, facciamo qualcosa di più vicino allo stile, tipo negromante che è anche curatore e un fighter stile Hexen 2 che usa le falci come armi». I nomi sono **provvisori** (li dà lui).
Tutto quello che in queste note dice Monaco o Mistico vale come storia: i numeri e lo schema a pochi tasti sono passati, tecnica per tecnica, alle classi nuove.
- **Mietitore** (`mietitore`, falce, risorsa Sangue, punti Teschi). Base: Falciata, Mulinello (gruppi), Mietitura, Uncino, Balzo del Corvo, Ali del Corvo (aura), Luna Rossa (Risveglio), La Grande Messe (Suprema).
  Vie: **Messe** (Decapitazione, Sudario di Ferro; maestria `ferite: 35`: il finale fa fino al 35% in più, in proporzione alla vita che manca al bersaglio) e **Salasso** (Luna di Sangue a dieci passi, Patto di Sangue; `cura: 6`).
  La falce è lenta e larga: `WEAPON_TYPES.scythe` colpisce ogni 2,05 s (mai sotto 1,5) a 3,4 m.
- **Uncino** (campo `tira`): interrompe e trascina il bersaglio a 2,2 m (`trascina` in `world.js`). Boss, élite, obelischi e fantocci restano dove sono. Nel messaggio `fx` ci sono `tira`, `fx/fz`, `tx/tz`.
- **Negromante** (`negromante`, bastone d'ossa, Mana, punti Anime). Base: Dardo d'Osso, Teschio Urlante (gruppi), Lancia d'Osso, Mano Sepolta, Passo di Nebbia, Aura delle Anime, Ora dei Morti, Il Signore delle Ossa.
  Vie: **Ossario** (Fauci della Tomba, Chiama i Servi) e **Trapasso**, il guaritore (Trasfusione, Gabbia d'Ossa; `grazia: 40`, cure +15%).
- **I Servi** (`server/servi.js`): sul server sono colpi a tempo, non creature; le figure le muove il client (`servi.gd`). Vanno **sugli altri** nemici che ce l'hanno con chi li ha chiamati, e solo se non ce n'è su quello che sta colpendo;
  il colpo prende anche chi sta accanto (`attorno`, `aCanto`); un loro colpo (`servo`) non fa chiamare il branco. Finché ci sono, chi li ha chiamati lancia più in fretta e subisce meno danni.
- **Il lancio non va più perso**: se il bersaglio cade mentre si lancia, il colpo passa al nemico più vicino che ce l'ha con te (`chiRestaDi`). Coi servi che finivano il bersaglio a metà lancio l'Ossario uccideva un terzo degli altri.
- **Chi giocava prima** (`server/conversione.js`): all'avvio del server Monaco → Mietitore e Mistico → Negromante, con livello, punti, tecniche, barra, oggetti, gemme e potenziamenti; i pugni diventano falci. Una volta sola; accanto ai
  salvataggi resta `<file>.prima-del-mietitore`. `DATA_VERSION` non è cambiata.
- Prova: `node tools/prove/classi.mjs` (38 verifiche, un secondo, senza porte).
- Misure (livello 45, orologio ×3; fra parentesi com'erano Ferro, Loto, Tempesta e Benedizione). Un bersaglio: Messe 1975 (2168; sui fantocci, sempre interi, la sua maestria non conta), Salasso 2123 (2134), Ossario 2193 (2135),
  Trapasso 1291 (1303); Fulmine 2173. Cinque bersagli: Messe 5362 (5610), Salasso 5681 (5337), Ossario 6704 (6133), Trapasso 2865 (2681); Fulmine 5964. Farming in Distesa: Messe 53 uccisioni al minuto, Salasso 56, Ossario 54 (Fulmine e
  Arco 48). Colosso Ardente in tre: 124-143 s. Omote in tre (Messe, Arco, Ossario): 290 s, una caduta.
- `npm run sim` oltre il livello ~40 si fermava (tetto dei punti statistica e tomi): corretto.

## Otto Vie, otto modi di giocare (26 dicembre)
Richiesta dell'autore: «ogni classe deve avere due specializzazioni diverse e con abilità e gameplay diverso». Prima le due Vie di una classe avevano gli stessi colpi base, lo stesso Risveglio e la stessa Suprema: cambiavano solo il finale e
una mossa. Ora di comune restano **interruzione, scatto e aura**; colpi base, finale, mossa, Risveglio e Suprema sono della Via. Stessi tasti di prima. Tutto quello che sta scritto sopra sulle singole tecniche delle Vie vale come storia.

| Via | il suo motore | come si gioca |
|---|---|---|
| **Fulmine** (Lama, danni) | Statica: una carica per nemico, la folgore salta fra chi ne ha | ogni colpo porta addosso al nemico; la Lama del Tuono cade su tutti i carichi e riporta pronto il Cavalcafulmine; se uccidi, la Carica torna pronta |
| **Montagna** (Lama, difensore) | cinque Pietre che girano attorno, ognuna −5% di danni presi | tenerle per reggere, scagliarle (Frana: metà torna indietro) o sbatterle a terra (Radici: stordisce e attira) |
| **Pugnali** (Ombra, danni) | Marchi che avvelenano, due se colpisci alle spalle | sparisce e riappare al fianco, ogni terzo colpo alle spalle; il Morso li fa scoppiare; se uccide, il contagio passa ai vicini |
| **Arco** (Ombra, a distanza) | frecce che restano piantate, nei nemici e per terra | mettersi dalla parte giusta e richiamarle: tornano trapassando chi sta in mezzo, e avvicinano l'Ala di Vento |
| **Messe** (Mietitore, danni) | sotto il 30% di vita un nemico è «maturo» | la falce lo trascina in mezzo e stringe il branco; indebolirlo tutto, poi un giro solo: la Decapitazione uccide i maturi e ridà Sangue e Teschi |
| **Salasso** (Mietitore, danni e tenuta) | i colpi costano vita; meno ne hai più fai male (fino a +60%) | restare vicino al bordo, e bere (Patto di Sangue) dai nemici feriti prima di caderci |
| **Ossario** (Negromante, danni) | Ossa: ognuna rialza uno scheletro, fino a cinque | mandarli su chi si indica, poi farli scoppiare con le Fauci e ricominciare |
| **Trapasso** (Negromante, guaritore) | fili d'anima fra i nemici e i compagni (di base Filo d'Anime e, ad area, Corteo dei Perduti, che ha preso il posto della Rete d'Anime il 26 dicembre con le stesse regole) | quello che fanno i fili cura; la Suprema è l'unica che rialza un caduto |

- **Dove sta che cosa**: `shared/vie.js` (tecniche, Risvegli, Supreme, numeri del `motore`), `server/vie.js` (le regole che i campi non bastano a dire), `server/servi.js` (gli scheletri), nel client `vie_lama.gd`, `vie_arco.gd`,
  `vie_sangue.gd`, `vie_ossa.gd`, `segni_via.gd`, `servi.gd`.
- **Il posto conta, non il nome** (`posto`: colpo, area, finale, mossa, scatto, risveglio, suprema). Il livello di una tecnica è del posto (`radiceDi`): cambiando Via non si perde un punto e la barra resta com'era. Le tecniche di base
  (`finoVia`) valgono fino alla scelta; `resta` dice la Via che se le tiene anche dopo. Una tecnica tolta va in `RITIRATE`, col nome di chi ne prende il livello. `DATA_VERSION` non è cambiata.
- **La Via si cambia** dal Maestro del villaggio, gratis, fuori dal combattimento da 6 secondi. (Prima era per sempre.)
- **Difese che non si vedono nei numeri**: Pietre 5% l'una, scheletri 4% l'uno (sul gioco vero contano più delle cure). Il debito di sangue del Salasso non uccide mai da solo.
- **Sui grossi** (élite e boss) la Decapitazione non uccide sul colpo: fa il 60% in più. L'Uncino e il Covone non li spostano.
- **Bot**: le rotazioni stanno in un file solo, `tools/sim/rotazioni.mjs`, per `simula`, `farming` e `veloce`. **`tools/sim/veloce.mjs`** fa girare il server nello stesso processo con un orologio finto: boss o branco in pochi secondi, per tarare; i numeri
  da credere restano quelli di `farming` e delle squadre.
- **Prove**: `node tools/prove/vie.mjs` (69 verifiche, un secondo, senza porte). `incursioni.mjs` vuole i personaggi veri (`DB_ARG=--veri`).
- **Misure** (livello 45; fra parentesi com'era prima). Danni al secondo su un boss / su branchi di cinque, con `veloce`: Fulmine 2015/3322 (2094/3606), Montagna 1335/2687 (1420/2684), Pugnali 2332/3776 (2307/3210), Arco 2110/3196 (2229/2800),
  Messe 1959/4294 (1960/3098), Salasso 1901/3541 (1967/2959), Ossario 2190/3023 (2212/3465), Trapasso 1243/1927 (1299/1936). La Messe sui branchi è alta perché le teste cadono prima: nel farming vero non si vede.
  Uccisioni al minuto, terre di mezzo a livello 12: Fulmine 64 (54), Montagna 57 (47), Pugnali 55 (58), Arco 58 (54), Messe 52 (53), Salasso 56 (57), Ossario 60 (55); Distesa a livello 43: 55 (52), 49 (43), 42 (44), 45 (40), 47 (48), 49 (50), 44 (51).
  Colosso Ardente in tre: 109-150 s. Omote in tre: 242 s con due danni e un Ossario, 529 s con Montagna, Salasso e Trapasso. Giardino +4: 2:43 e 4:13, nessun caduto.
- **Una misura di farming da sola non dice niente**: da un giro all'altro cambia anche del 15% (Messe: 42, 44, 47, 56). Messe e Pugnali sembravano calate di un quinto; con quattro misure a testa sono pari a prima. Almeno tre, e si guarda
  l'esperienza al minuto, che balla meno delle uccisioni.

## La Lama scorre (26 dicembre, notte)
L'autore, dopo aver giocato: «il Negromante è bello, il war[rior] non mi piace, voglio flow flow flow». Che cosa la inceppava: un tasto premuto correndo, col nemico un passo troppo lontano, andava perso; fra un nemico e l'altro ci si
arrivava a piedi (scatti da 12-14 secondi); il colpo base era sempre lo stesso gesto. Il danno al secondo **non è cambiato**, è cambiato come ci si muove.
- **Il colpo porta dal nemico** (`porta`, metri, su colpi base e finali della Lama; `World.siPorta`): oltre la portata dell'arma si scivola addosso al bersaglio, fermandosi al primo muro. 9 m il Fulmine, 7 la Montagna e chi non ha
  ancora la Via; contro altri giocatori 4,5. I colpi tutt'attorno entrano in mezzo a loro, se intorno non c'è già nessuno.
- **Di corsa** (`CORSA` in `shared/data.js`): da almeno 3 m il colpo fa il 20% in più e taglia (30%) chi sta sulla strada, lasciandogli la Statica. Solo chi sta già combattendo: un branco che dorme non si sveglia per sbaglio.
- **Slancio pieno**, solo la Lama: corre il 15% in più e il tempo globale scende a 870 ms (non di più: mezzo secondo l'autore l'aveva bocciato). La visuale si apre un poco, a terra restano scariche o sassi.
- **Fulmine**: ogni Statica spesa dalla Lama del Tuono toglie 1,4 s al Cavalcafulmine, ogni nemico ucciso 1: torna ogni 3-6 secondi invece di 14. **Montagna**: 1,7 s dopo una Frana metà delle pietre torna rotolando, e ogni pietra
  scagliata toglie un secondo alle Radici.
- **Nel client** (`gioco.gd`), per tutte le classi: un colpo base **si ripete tenendo premuto il tasto** (finali e mosse no: quelli si decidono); una tecnica premuta correndo un passo troppo lontano parte appena il nemico è a portata
  (`voglia`, 0,9 s). Per la Lama il bersaglio passa da sé al nemico più comodo fra quelli già in lotta (`scorre_su`): vicino, e dalla parte in cui si va.
- **Gesti in catena** (`Personaggio.CATENE`): ogni colpo comincia dove quello prima è finito; anche il suono sale di un filo a ogni anello. Vedi `note/gesti.md`.
- **Misure** (tre a testa). Uccisioni al minuto, terre di mezzo e Distesa: Fulmine 69 e 60 (era 64 e 55), Montagna 61 e 51 (57 e 49). Su un boss che sta fermo 2062 e 1455 al secondo (2015 e 1335). Appena fatta uccideva il 20% in più:
  camminando meno rendeva di più, perciò sono scesi il Cerchio, il Cavalcafulmine e il tuono sugli altri carichi, non i colpi sul bersaglio.
- Prova: `node tools/prove/vie.mjs` («La Lama scorre»). Nel copione `tieni 87,49 3` tiene giù W e 1 per tre secondi.

## Scorrono anche Ombra e Mietitore (27 dicembre)
L'autore: «Sì, anche loro». Stessa idea (`porta`, colpi in catena, tasto tenuto premuto), ma **ognuna si muove a modo suo**: i numeri stanno in `CORSA` di `shared/data.js`, uno scomparto per classe; le regole in `World.siPorta`.
Il danno al secondo è rimasto quello di prima.
- **Pugnali: sparisce e ricompare.** Colpo Rapido e Ventaglio da 7 m, Danza e finali da 8: lancia un pugnale, svanisce, e riappare **al fianco** del nemico, una volta a destra e una a sinistra. Non alle spalle: i due Marchi restano da
  guadagnare. Ogni **terzo Colpo Rapido di fila** (`affonda`; entro 1,9 s l'uno dall'altro, come la catena dei gesti) e ogni **finale** la fanno passare oltre il nemico: il colpo dopo è da dietro.
  Finisce **di tre quarti** (120° da dove lui guarda), mai dritta dietro: contro un campione d'arenaria spariva alla vista per tre secondi. **Coi boss no**: lì dove stare lo decide chi gioca (ripari,
  avvisi a terra); ci riappare solo se era lontana.
- **L'immagine** che si lascia indietro prende i colpi dei mostri al posto suo per 0,9 s, non più di una volta ogni 3,5; le tecniche dei boss no. Sopra la testa esce «immagine». Vale anche per il Passo d'Ombra.
- Ogni Marchio che il Morso fa scoppiare toglie un secondo al Passo d'Ombra (8 s): dopo un Morso pieno è quasi pronto.
- **Arco**: si tira da dove si è. Ogni freccia che torna toglie 0,8 s all'Ala di Vento (15 s); tre tiri diversi in catena.
- **Messe: la falce trascina.** Da 6-9 m la falce vola avanti sulla catena, morde, e il suo peso lo porta dal nemico. Chi sta sulla strada prende il 25% del colpo e viene trascinato con lui; l'Andana a ogni giro stringe tutti di un passo. A Slancio
  pieno il colpo base passa anche in altri due a portata (30%). Una testa ridà subito il Balzo del Corvo. Il tempo globale non si accorcia: la falce pesa.
- **Salasso**: Vena Aperta arriva da sé fino a 7 m; fra 7 e 11 la catena è di sangue e lo tira a tre metri e mezzo dal nemico, non addosso. Ogni ferito che la Luna prende toglie 1,2 s al Balzo. Corre di più quando è **sotto il 60% di vita**, non a
  Slancio pieno (`corre` nel suo motore).
- «Chi corre lanciato» lo decide il server (`inCorsa`) e lo dice al client con `co`: apre la visuale e lascia un segno a ogni passo (`Passi.di_corsa`: copie d'ombra, faville della falce che striscia, spine di sangue).
- Nel client tutto passa da `passi.gd` (`Passi.porta`, che per la Lama chiama `ViaLama.porta`).
- **Misure** (tre o quattro a testa). Uccisioni al minuto, terre di mezzo e Distesa: Pugnali 63 e 47 (era 55 e 42), Arco 59 e 44 (58 e 45), Messe 60 e 52 (52 e 47), Salasso 57 e 47 (56 e 49); la Lama del Fulmine fa 69 e 60. Pugnali e Messe
  rendono di più perché camminano meno, e restano sotto la Lama. Su un boss che sta fermo, al secondo: 2366, 2272, 1974, 1900 (era 2332, 2138, 1974, 1903). All'Arco, che scattando via più spesso perdeva qualcosa sui branchi, il Ventaglio di Frecce e il
  Richiamo sugli altri fanno un filo di più.
- Prova: `node tools/prove/vie.mjs` («L'Ombra sparisce e ricompare», «La falce trascina il Mietitore»).

## Contro un boss si scorre (27 dicembre)
L'autore: «Si», alla domanda se far scorrere così anche le lotte coi boss. Com'era: il boss piantato, chi gioca che gli batte addosso da fermo; per uscire da un segno a terra si smetteva di combattere; e il colpo che porta dal
nemico riportava dritto dentro al segno. **Nessun tasto in più**: è tutto camminare e colpire. Regole in `server/giganti.js`, numeri in `GIGANTI` (`shared/data.js`), a vederlo `giganti.gd` (`note/effetti.md`).
- **Per un soffio.** Ogni segno a terra di un boss passa da `segna()`: il mondo sa dove, quando scoppia, e chi c'era dentro un attimo prima. Chi ne esce negli ultimi 0,7 s (o rientra all'ultimo in un riparo) riparte **lanciato**: Slancio pieno, scatto
  pronto, e per 5 s il colpo dopo lo porta sul boss **da 17 metri** e fa il 30% in più. Non più di una volta ogni 3,5 s. Vale per tutte le classi (chi non ha colpi che portano ha scatto e danno), e anche per le forme degli Esattori. Uscire
  con comodo va benissimo: solo, non dà niente. Non è una schivata (bocciata): non c'è un tasto, è restare un colpo in più.
- **Il colpo non posa mai dentro a un segno**: `siPorta` gira attorno al boss fino a un posto pulito (`postoPulito`; scansa anche le pozze). Se attorno è tutto segnato il server risponde `aspetta` e il client fa partire il colpo da sé un attimo dopo lo
  scoppio, senza spendere niente; intanto chi gioca non ci cammina dentro. Chi è già sotto al boss resta dov'è: decide lui.
- **Il boss va altrove** (`salto` nei suoi dati): *balzo* (Colosso, Dormiente, Yan), *carica* (Madre, Colui che Sedeva, Generale), *miraggio* (Re, Lian, Shen: due o tre segni, uno solo è quello vero). Va da chi sta più lontano, sennò dove capita;
  ogni 18-24 s, mai sopra un altro segno. Per 3,5 s dopo l'arrivo lo si raggiunge da 17 metri con un colpo. Il resto delle sue mosse aspetta che abbia finito.
- **Squilibrato, va in ginocchio**: i suoi segni si richiudono, tutti ripartono lanciati, e il finale di chi combatte da vicino **gli sale addosso** (+20%; `scala` in `siPorta`, `sc` nel messaggio) e scende sull'altro fianco. Di fianco e dalla parte che si vede
  (`scendeDa`: i finali mandano al server dove sta la visuale), non dietro: dietro il boss la nascondeva a chi la guida. Un Esattore barcolla, e si torna giù dov'era. Il pestone del Generale adesso si annuncia (prima colpiva senza avviso).
- **Provarlo a volontà** (Game Master): `/gigante salta | cede | segno | anello`, col boss più vicino.
- **Misure** (`tools/sim/boss.mjs`; `--audaci`: bot che escono all'ultimo). Con la vita di prima, tre bot: Colosso 97 s (99 prima), Re 112 (120); audaci 81 e 92. Duravano già poco per farsi vedere, e adesso c'è di più da vedere: **vita dei cinque boss
  del mondo +20%**. Ora Colosso 123 s (98 gli audaci), Re 143 (122), Madre in due 196 (169). Yan e Lian non sono cambiati.
  Esattori, squadra di tre che sbaglia una mossa su otto, due misure a testa: Nanashi 219 s (247 prima), Omote 258 (266). Prove +4: Cripta 2:16, Forgia 2:51, Giardino 3:53, nessun caduto.
- Prova: `node tools/prove/giganti.mjs` (46 verifiche, due secondi, senza porte).
