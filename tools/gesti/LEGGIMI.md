# I gesti d'attacco delle persone

Le regole e le misure: `note/gesti.md` (da leggere prima). Qui: come si costruiscono, come si controllano, la scheda di ogni tecnica.
Tutto in Python con numpy, senza Blender: un gesto si costruisce e si disegna in un secondo.

| file | che cosa |
|---|---|
| `moto.py` | gli strumenti: scheletro, movimenti (`Moto`), pose (`Posa`), `componi` |
| `gesti.py` | il registro (`@gesto(…)`), `guardia(arma)`, `sella(arma)` |
| `lama.py` `ombra.py` `monaco.py` `mistico.py` | i gesti di ogni classe: una funzione per gesto |
| `lunghe.py` | i gesti dei mostri con un'arma lunga: `asta`, `falce`, `maglio` (tipi d'arma di `moto.py`: stessa presa del bastone, misure loro) |
| `anteprima.py` | fogli di fotogrammi col manichino (un secondo) |
| `controlla.py` | i difetti che nei fogli non si vedono: strappi, piedi che scivolano, arma nel corpo, colpo troppo veloce |
| `genera.py` | scrive `eroe_anim.glb` e `godot/dati/gesti.json` |

## Il giro di lavoro
```
python3 tools/gesti/anteprima.py --elenco                                        i movimenti pronti da cui partire
python3 tools/gesti/anteprima.py --clip ual2:Sword_Regular_B --arma sword --istanti 18
python3 tools/gesti/anteprima.py squarcio --istanti 18                           il foglio di un gesto: SI APRE E SI GUARDA
python3 tools/gesti/anteprima.py squarcio --dove 0.34                            la posa in numeri a quell'istante (utile per ripartire da lì)
python3 tools/gesti/controlla.py lama                                            tutti i gesti di un file (o i nomi detti)
python3 tools/gesti/genera.py --solo lama && tools/banco/importa.sh              nel gioco
RIS=200x200 FPS=60 tools/banco/scena.sh prova_gesti NOME --gesti=squarcio,fendente --classe=lama [--sesso=f] [--corsa=1] [--sella=1] [--arma=bow]
RIS=200x200 FPS=30 tools/banco/scena.sh prova_gesti NOME --gesti=guardia_spada,squarcio --classe=lama --film=1 --cella=480 --viste=dietro      fotogrammi per ffmpeg
```
Il manichino serve a lavorare in fretta; **il giudizio si dà sul personaggio vero** (`prova_gesti`: armatura, arma, scie, stoffe, dentro l'albero di animazione
del gioco), di spalle e di lato, uomo e donna, e anche `--corsa=1` per ciò che si può fare correndo. Più gesti in una sola chiamata: aprire Godot costa 20 s.

## Costruire un gesto
```python
@gesto('squarcio', 'sword', segni=[0.34], scia=[0.24, 0.46], libero=0.70)
def squarcio():
    """Una riga: che cosa si vede."""
    g = guardia('sword')
    carica = Posa(g).bacino(avanti=-0.08, su=-0.04, gira=-50).busto(gira=-78, avanti=2, piega=-6)
    carica.mano('R', (-0.30, 0.10, -0.35), lama=(-0.3, 0.6, -0.7)).mano('L', (0.05, -0.05, 0.5)).dita('L', 'aperta')
    colpo = Posa(g).bacino(avanti=0.18, su=-0.12, gira=-8).busto(gira=10, avanti=16).mano('R', (0.05, -0.1, 0.62), lama=(0.3, 0.1, 0.95), filo=(1, -0.2, 0)).piede('L', avanti=0.2)
    segue = Posa(colpo).busto(gira=42, avanti=18).mano('R', (0.42, -0.2, 0.25), lama=(0.9, -0.1, -0.3), filo=(0.2, 0, -1))
    return componi([(0.0, g), (0.24, carica, 'ferma'), (0.34, colpo), (0.46, segue, 'ferma'), (1.0, g)])
```
**Due strade**, anche insieme (`strato` mette le braccia di uno sulle gambe dell'altro):
1. **Dalle pose** (`Posa` + `componi`): si dice dove stanno bacino, busto, mani, lama, piedi in 3-6 istanti; `componi` ci passa liscio, fa partire bacino e
   busto prima del braccio (`frusta`), tiene i piedi piantati e fa i passi. È la strada per i gesti che non assomigliano a niente di pronto.
2. **Da un movimento pronto** (`clip(nome, arma)`): dà una naturalezza che le pose non danno. Poi: `tempo([(prima, dopo), …])` per rallentare la carica e il
   colpo; `sposta` per bacino più alto o più avanti; **`passi(guardia, […])` per comandare i piedi** (i movimenti pronti sono «sul posto» e i piedi
   scivolano: `controlla.py` lo dà come grave); `ruota(osso, …)` per i ritocchi; `dalla_guardia(g, 0.10)` e `verso_guardia(g, inizio)` per attaccarlo.
   Esempio finito: `spada_1` in `lama.py`.

Assi, visti da chi fa il gesto: x = la sua **sinistra**, y = su, z = avanti. `gira` positivo = si volta a sinistra. Il corpo è alto 2,25 m, il bacino sta a
1,18, le spalle a 1,84, un braccio teso arriva a 0,73 dalla spalla. `bacino(sinistra, su, avanti)` sposta rispetto alla posa di partenza; gli angoli
(`gira, china, piega`; per il busto `gira, avanti, piega`) sono assoluti: 0 = dritto verso il nemico. In guardia con la spada il bacino è a −24 e il petto a −42.
`mano(lato, dove, …)`: dove = (sinistra, su, avanti) dalla spalla di quel lato; con l'arma si danno `lama` (dove punta) e `filo` (dove taglia); a mani nude
`dita` (dove va il pugno) e `pollice`; se ne basta uno il polso sceglie il più comodo. `due_mani()` porta l'altra mano sull'impugnatura. `dita(lato, 'pugno |
aperta | artiglio | unite | due | morbida')`. `piede(lato, sinistra, avanti, gira, tallone)`. La testa, se non la si tocca, resta sul bersaglio.
Per un giro su sé stessi: pose col bacino a 120°, 240°, 360° (fra una e l'altra meno di 180°), con i piedi che seguono (`piede(..., gira=…)`).

### I campi di `@gesto`
`segni` quando arriva a segno · `scia` [da, a] quando l'arma lascia la scia (attorno al colpo: di solito da −0,10 a +0,12) · `libero` da quando può partirne un
altro · `anello=True` guardie e `lancio` · `sella=True` in sella, solo dalla vita in su, parte e finisce in `sella(arma)` · `corda=[da, a]` la mano destra tiene la
corda dell'arco (a = scocca) · `freccia=t` da quando la freccia è in mano · `due` non si scrive: lo misura `gesti.py` (quando la sinistra sta sull'impugnatura) · `mano='R' | 'L' | 'piede_R' | 'piede_L'` che cosa colpisce, se non è l'arma (per i
controlli) · `da='lancio'` se parte da un altro anello invece che dalla guardia · `intero=t` **fino a quell'istante il gesto comanda anche le gambe pure se chi
gioca cammina**: serve agli scatti, ai salti e ai giri su sé stessi (di solito, camminando, il gesto vale solo dalla vita in su). · `terra=t` quando il ferro batte a
terra, se non è il `segno`: il gioco ci fa partire sassi, polvere e tonfo. · `fino=m` fin dove tocca, in metri a scala 1: chi è più
in là il gioco lo colpisce con `NOME_lungo`.

### Come il gesto si lega agli effetti
Gli effetti e i suoni di una tecnica hanno già la loro regia, contata dall'istante in cui parte: `godot/script/suoni_lotta.gd` (`TECNICHE`: ogni suono col suo
istante; `ARRIVO` e `ARRIVO_ARCO`: il primo numero è quando il colpo prende il nemico; il secondo, se c'è, è la velocità del proiettile) e `tecniche.gd`/
`effetti.gd` (le figure). Il gioco fa partire la regia con un ritardo: **`ritardo = segni[0] − ARRIVO[id][0]`** (se non c'è in ARRIVO: −0,15), mai sotto zero. Perciò
ogni cosa della regia si vede a `ritardo + il suo istante`: il gesto deve averla lì. Le tecniche a ondate (`waves`, `waveGap` in `shared/data.js`) colpiscono a
`segni[0] + k × waveGap`: si mettono tutte in `segni` e il corpo dà un impulso a ognuna. Con l'arco e con i dardi `segni[0]` è quando parte il proiettile.
**Il server conosce questi istanti**: `segni` e `libero` dei gesti d'attacco (e degli scatti) sono ricopiati in `shared/cadenza.js` (`TEMPI`, `TEMPI_ARCO`, `TEMPI_SCATTO`), perché chi gioca è
giudicato su quando il colpo arriva. Cambiandone uno si ricopia lì, si rifà `npm run godot:dati` e `node tools/prove/cadenza.mjs` dice se torna tutto.
**Gli scatti** (`carica`, `calcio_volante`…): il gioco porta il corpo dal punto di partenza al bersaglio in 0,22 s da quando comincia il gesto; il gesto resta sul
posto e disegna chi si lancia. I teletrasporti (`passo_ombra`, `passo_luce`) spostano subito: il gesto è di chi ricompare.

## Che cosa rende buono un gesto
- **La carica si legge**: 0,2-0,35 s in cui il corpo si torce dalla parte opposta, il peso va indietro, l'arma arriva più lontano possibile. Poi un colpo di un
  decimo di secondo, 0,05-0,10 s di fermo a fine corsa nei colpi potenti, e un ritorno più lento con un filo di rimbalzo.
- **Prima il bacino, poi il petto, poi la spalla, poi la mano, ultima la punta.** Un braccio che si muove da solo sembra un burattino.
- **I piedi raccontano il peso**: uno si pianta quando il colpo parte, l'altro fa perno col tallone alzato. Le ginocchia mai dritte. Bacino che scende nei colpi pesanti.
- **La mano libera fa qualcosa**: bilancia, si apre, si stringe, punta il nemico.
- **Archi, non linee**: la punta dell'arma disegna una curva larga e pulita (la riga gialla nel foglio); niente gomiti.
- **Si riconosce dalla sagoma di spalle**: due tecniche della stessa classe non devono avere la stessa posa al colpo. Mani e arma fuori dal profilo del corpo.
- **Eroi forti**: petto aperto, gambe larghe, gesti grandi. Niente mosse molli, niente pose da ballerino (salvo il Mistico, che è elegante, non fragile).
- Velocità della punta al colpo: spada al più 55 m/s, bastone 45, pugnali 34, pugni e piedi 24. Sopra non si vede: si allarga il tratto del colpo.

## Prima di dire «fatto»
1. `controlla.py` del file: nessun ✗; ogni avviso (!) guardato e o tolto o giustificato in una riga.
2. Il foglio col manichino di ogni gesto aperto e guardato; il foglio sul personaggio vero per tutti, uomo e donna; `--corsa=1` per ciò che si può fare correndo.
3. Un film dei gesti in fila (guardia, attacchi normali, tecniche) guardato in un foglio di fotogrammi fitti: gli attacchi fra un gesto e l'altro sono lisci?

## Le schede
Tempi in secondi. «Arrivo» = `ARRIVO` di oggi. Sono indicazioni: se un tempo diverso rende meglio, si cambia e lo si scrive.

### Lama — spada (dal terzo grado a due mani). Peso, passi larghi, colpi che spostano l'aria
| gesto | dura · segno | che cosa si vede |
|---|---|---|
| `guardia_spada`, `spada_1` | fatti | la guardia; fendente dall'alto a destra in basso a sinistra, col passo |
| `spada_2` | 1,25 · 0,44 | rovescio: la spada passa a sinistra oltre il fianco e torna larga verso destra, all'altezza del petto |
| `spada_3` | 1,35 · 0,50 | a due mani sopra la testa e giù dritto davanti; ginocchia che si piegano al colpo |
| `squarcio` (arrivo 0,08) | 1,0 · 0,34 | il colpo base: spazzata orizzontale larghissima da destra a sinistra, busto che ruota di 100° |
| `fendente` (0,10) | 1,1 · 0,36 | giro completo su sé stesso con la spada tesa all'altezza della vita; `intero` fino a fine giro |
| `affondo_ira` (0,20) | 1,3 · 0,46 | la spada torna indietro al fianco a due mani, poi un affondo lungo e basso, lama dritta al petto del nemico, tenuto un istante |
| `carica` (0,16) | 0,85 · 0,24 | scatto basso con la spalla sinistra avanti e la spada tirata indietro, che arriva dal basso all'urto; `intero` 0,5 |
| `lama_tuono` (0,20) | 1,3 · 0,46 | punta la spada al cielo (lì nasce il fulmine), poi la cala davanti a sé come un comando |
| `radici_monte` (0,15; la terra si alza a 0,22) | 1,25 · 0,40 | solleva il ginocchio e pesta; la spada piantata a terra a due mani |
| `martello_monte` (0,20) | 1,35 · 0,50 | un saltello, spada a due mani dietro la testa, e giù come un maglio: ginocchia a fondo, resta lì un istante |
| `giudizio_tuoni` (0,33; 4 ondate ogni 0,28) Suprema | 2,1 · 0,45 | scatto, montante che apre il cielo, spada tenuta in alto mentre cadono i fulmini, e in fondo la calata a due mani; `intero` 0,6 |
| `grido_guerra` aura | 1,1 · 0,45 | urlo di guerra: petto fuori, braccia aperte, spada alta |
| `risveglio_drago` (divampa 0,20 dopo il segno) | 1,5 · 0,35 | si raccoglie, poi esplode: braccia spalancate, testa indietro |
| in sella: `sella_spada` `falciata_sella` (0,11) `carica_travolgente` (0,24) `impennata_ferro` (0,40) `galoppo_tuono` (0,27; 3 ondate ogni 0,4) | 1,2 | tagli larghi dal lato destro; la spada in resta; levata in alto e giù col cavallo; alta contro il cielo e poi avanti |

### Ombra — pugnali e arco. Bassa, scattante, mai ferma a lungo; con l'arco composta e precisa
| gesto | dura · segno | che cosa si vede |
|---|---|---|
| `guardia_pugnali`, `guardia_arco` | anelli 1,6-2,4 | accucciata di tre quarti, un pugnale avanti basso e uno indietro; arco in mano a mezz'altezza, piedi larghi, freccia no |
| `pugnali_1…3` | 0,95-1,05 · 0,30-0,36 | taglio incrociato rapido; doppio (destro e sinistro, due segni ravvicinati ma ne conta uno: il primo); stoccata bassa con rotazione |
| `colpo_rapido` (0,05) | 0,95 · 0,28 | un passo dentro e un taglio netto di rovescio |
| `ventaglio` (0,10, poi volano a 34 m/s) | 1,0 · 0,34 | braccia incrociate al petto che si aprono di scatto: le lame partono a ventaglio |
| `taglio_netto` (0,13) | 1,2 · 0,44 | si raccoglie bassissima, poi un balzo corto con le due lame a croce |
| `colpo_gola` (0,05) | 0,8 · 0,22 | stoccata alta alla gola, l'altra mano avanti a coprire |
| `taglio_finale` (0,14) | 1,25 · 0,46 | le due lame in alto come zanne e giù insieme, il corpo dietro |
| `danza_lame` (0,06; 4 ondate ogni 0,3) | 1,6 · 0,24 | quattro tagli in fila cambiando mano e altezza, il corpo gira; `intero` |
| `passo_ombra` (0,16; teletrasporto) | 0,85 · 0,24 | ricompare accucciata e sale col taglio |
| `mille_ombre` (0,12; 3 ondate ogni 0,22) Suprema | 1,8 · 0,34 | tre affondi da tre pose diverse, poi le lame strappate via verso l'esterno; `intero` |
| `velo_ombra` aura, `eclissi` Risveglio | 1,1 · 0,45 / 1,5 · 0,35 | lame incrociate davanti al volto che si aprono; si chiude su sé stessa e si riapre |
| `arco_1` | 1,35 · 0,48 | la destra prende la freccia alla faretra, incocca, tende alla guancia, scocca, la mano scappa indietro |
| `colpo_rapido__arco` `colpo_gola__arco` | 1,0 · 0,34 / 0,85 · 0,28 | tiro breve, arco inclinato; tiro alto di scatto con mezzo passo |
| `ventaglio__arco` | 1,05 · 0,38 | arco orizzontale, più frecce insieme |
| `taglio_netto__arco` `freccia_perforante` | 1,3 · 0,50 | tensione lunga, corpo che si allunga, piede dietro che spinge; la seconda in affondo basso |
| `pioggia_frecce` (`ARRIVO_ARCO` 0,50, scocca a 0,04) | 1,35 · 0,88 | mira al cielo; scocca a 0,42 (perciò il segno è 0,88) |
| `ala_vento` | 0,9 · 0,30 | un balzo di lato con tiro in aria; `intero` |
| `mille_ombre__arco` `velo_ombra__arco` `eclissi__arco` | come sopra | se con l'arco in mano la posa non regge |
| in sella: `sella_pugnali` `sella_arco` `lame_galoppo` (+`__arco`) `passaggio_tagliente` (0,16) `agguato_buio` (0,21) `branco_ombre` (0,14; 4 ondate ogni 0,4) | 0,95-1,3 | lancio largo; busto fuori dalla sella con la lama tesa di lato; colpo dall'alto; il braccio che manda avanti le sagome |

### Monaco — pugni e calci. Radicato, esplosivo, posizioni larghe e basse; pugni che partono dai piedi
| gesto | dura · segno | che cosa si vede |
|---|---|---|
| `guardia_pugni` | anello 1,8-2,4 | posizione larga di tre quarti, una mano aperta avanti, l'altro pugno al fianco |
| `pugni_1…4` | 0,9-1,0 · 0,28-0,34 | diretto, gancio, montante, calcio frontale (`mano='piede_R'`) |
| `pugno_ferro` (0,07) | 1,0 · 0,32 | affondo profondo e pugno rovescio con tutta l'anca |
| `calcio_gru` (0,10) | 1,1 · 0,36 | calcio girato a gamba tesa, giro completo, braccia ad ala; `intero` |
| `onda_chi` (0,19; il fascio parte a 0,15) | 1,3 · 0,50 | raccoglie il chi al fianco fra le mani, poi due palmi avanti, tenuti mentre il fascio corre |
| `calcio_volante` (0,25) | 0,95 · 0,28 | balzo, gamba tesa avanti, atterra; `intero` 0,65; il bacino sale di 0,4-0,5 |
| `palmo_chi` (0,13) | 0,8 · 0,24 | mezzo passo e palmo aperto al petto |
| `raffica` (0,56: è il pugno finale; i piccoli a 0,08 0,17 0,27 0,36 0,45) | 1,35 · 0,66 | cinque pugni alternati fitti, poi una carica breve e il pugno enorme |
| `pelle_bronzo` (gong a 0,34; vale −0,15) | 1,15 · 0,30 | braccia incrociate, poi pugni giù ai fianchi e petto fuori, un piede che batte |
| `vortice_interiore` (0,22) | 1,3 · 0,48 | un cerchio largo con le due mani (tai chi) e i palmi che spingono avanti e in basso |
| `meditazione` (a 0,50; −0,15) | 1,5 · 0,35 | le braccia salgono in cerchio, le mani si uniscono davanti al petto, respiro |
| `drago_celeste` (0,10; 3 ondate ogni 0,4) Suprema | 2,1 · 0,40 | si raccoglie a terra, montante che sale con tutto il corpo, poi pugno a terra a ogni ondata |
| `respiro_drago` aura, `cuore_sole` Risveglio | 1,1 · 0,45 / 1,5 · 0,35 | pugni al petto che si aprono; si raccoglie e spalanca le braccia col volto al sole |
| in sella: `sella_pugni` `onda_ardente` (0,20) `zoccoli_fiamma` (0,10) | 0,95-1,1 | pugno di lato; palmo avanti; pugno alzato che cala |
| `balzo_gru` (0,34), `ruota_sole` (0,10; 3 ondate ogni 0,3) | 1,05 · 0,34 / 1,25 · 0,16 | **in piedi, tutto il corpo** (`sella=False`, `intero` fino alla fine): il primo salta raccolto (la capriola la fa il gioco), batte il palmo a terra, resta fino a 0,58 e torna su raccolto; il secondo tiene la gamba tesa di lato (due giri: li fa il gioco). Il gioco alza in piedi il cavaliere finché dura `intero` |

### Mistico — bastone. Alto, elegante, sicuro: comanda la luce, non la spinge
| gesto | dura · segno | che cosa si vede |
|---|---|---|
| `guardia_bastone` | anello 2-2,6 | bastone nella destra, inclinato avanti, la sinistra aperta a mezz'altezza |
| `bastone_1…2` | 1,25 · 0,44 | il bastone rotea e si punta avanti: parte una scheggia di luce; la seconda dal basso, di rovescio |
| `lancio` | anello 1,2-1,6 | la sinistra raccoglie luce davanti alla cima del bastone; piccoli cerchi; si fa anche camminando |
| `dardo_luce` (0, vola a 34 m/s) `da='lancio'` | 0,85 · 0,16 | dal lancio: il bastone scatta avanti e resta puntato |
| `sfera_celeste` (0,30; parte a 0,05) `da='lancio'` | 0,95 · 0,43 | dal lancio: la sinistra spinge la sfera in alto e avanti (parte a 0,18) |
| `lancia_luce` (0,20) | 1,25 · 0,46 | bastone alzato in verticale con due mani, poi tirato giù: la lancia scende con lui |
| `passo_luce` (teletrasporto) | 0,75 · 0,15 | ricompare di tre quarti con la veste che gira, bastone largo |
| `sigillo_silenzio` (0,18) | 0,85 · 0,26 | due dita della sinistra puntate al nemico, il bastone indietro |
| `giudizio_cielo` (0,26) | 1,35 · 0,52 | braccia aperte al cielo, poi il piede del bastone batte a terra |
| `occhio_ciclone` (il vento a 0,70) | 1,25 · 0,35 | il bastone gira sopra la testa |
| `tocco_curativo` (a 0,20; −0,15) | 1,2 · 0,38 | la mano sinistra sale col palmo in su, la luce, e si offre avanti |
| `scudo_giada` (a 0,30; −0,15) | 1,0 · 0,32 | bastone di traverso con due mani, spinto avanti come un muro |
| `collera_cielo` (0,27; 5 ondate ogni 0,35) Suprema | 2,3 · 0,50 | bastone levato al cielo a due mani, il corpo si allunga, un impulso a ogni ondata, in fondo la calata |
| `benedizione_astri` aura, `congiunzione` Risveglio | 1,1 · 0,45 / 1,5 · 0,35 | un cerchio largo col bastone; le mani si allineano davanti al volto e salgono |
| in sella: `sella_bastone` `dardi_astri` (0,02) `velo_stelle` (0,22) `cometa` (0,42) `pioggia_stelle` (0,20) | 1,0-1,3 | bastone puntato; braccio che traccia un arco sopra la testa; bastone alto che cala; bastone levato e tenuto |

### Tutte le classi — passi falsi (`passi_falsi.py`). Il corpo che perde il ritmo; di spalle si legge solo quello che va di lato e scende
| gesto | dura · libero | che cosa si vede |
|---|---|---|
| `inciampo_spada` `_pugnali` `_arco` `_pugni` `_bastone` | 0,84 · 0,74 | il piede scivola, il busto casca avanti e di lato (piega −27°, bacino giù 0,29), l'arma larga tira a terra, l'altro piede lo riprende |
| `barcolla_…` (le stesse armi) | 0,82 · 0,60 | spinto sui talloni, il petto aperto, le braccia che cercano l'equilibrio |

### Mostri — armi lunghe (`lunghe.py`). Enormi, corazzati, lenti a partire, terribili quando arrivano; si guardano da davanti
Il perché e le trappole: `note/gesti.md`, «Le armi lunghe». Tipi d'arma `asta`, `falce`, `maglio` (e `cerbottana`): `anteprima.py` disegna il ferro alla sua misura, `--schiena` ci mette anche lo schienale di Colui che Sedeva.
| gesto | dura · segno | che cosa si vede |
|---|---|---|
| `asta_1` `asta_1_lungo` `asta_2` | 1,43 · 0,50 / 1,52 · 0,52 / 1,43 · 0,46 | affondo a due mani col passo, la punta al petto di chi gioca (tocca a 3,0 m; quello lungo a 3,5, e ci resta un attimo); fendente di punta all'altezza del petto |
| `falce_1` `falce_2` `falce_3` | 1,58 · 0,54 / 1,62 · 0,53 / 1,60 · 0,53 | mietitura da un fianco all'altro; calata di sbieco dalla spalla destra; strappo dal basso, di diritto |
| `maglio_1` `maglio_2` | 1,63 · 0,55 (`terra` 0,60) / 1,68 · 0,55 | dall'alto, e la testa resta a terra fino a 0,86; giro largo trascinato dai fianchi |
| `asta_area` `falce_area` `maglio_area` | 2,68 / 2,70 / 2,77 · 1,50 | la carica si tiene fra 0,40 e 1,20 (lì il gioco la stira), poi lo schianto a terra |
| `asta_mira` `falce_mira` `maglio_mira` | 2,62 / 2,67 / 2,72 · 1,50 | lo stesso contro uno solo: affondo, calata, giro di lato |
| `cerbottana_1` | 1,38 · 0,53 | la canna alla bocca a due mani, il petto che si gonfia e si svuota (`_alla_bocca`: mette il bocchino sulle labbra di qualunque posa) |

**Attrezzi**: `tiene(posa, dove, lama, sinistra)` mette le mani sull'asta (`dove`: metri dal petto, voltati con lui; `sinistra`: a quanti metri dall'altra, negativo verso il puntale);
`brandisci([(istante, posa), …], strada, prende, lascia, forza, fremito)` ne fa il gesto: la cima va per la strada più corta, i polsi scelgono da sé il modo più comodo, il ferro si volta di taglio
quando corre. **Misure comode** (dal petto): colpo basso, destra a (0,10…0,20; −0,24…−0,35; 0,35) e sinistra a −0,50; sopra la testa, destra a (0…0,14; 0,60…0,76; 0…0,06) e sinistra a −0,52…−0,74; levata in una mano sola, destra a (−0,27; 0,80; 0,10);
affondo, destra a (−0,16; −0,28; 0,44), sinistra a 0,19, busto a −20 (lungo: (0,04; −0,18; 0,66), 0,13, −10). Negli schianti il bacino non scende oltre 0,35, sennò la coda entra nella coscia sinistra.

## Imparato facendo
- I movimenti «sul posto» fanno scivolare i piedi anche di un metro: `passi` li comanda e basta. Se l'affondo di partenza è più lungo dei passi che gli si danno, si
  alza il bacino con `sposta`, sennò il corpo va a sedersi.
- Nelle librerie il colpo di spada dura tre fotogrammi (la punta va a 80-90 m/s): si allarga con `tempo` finché sta sotto i 55.
- L'accelerazione del bacino si vede più di tutto: un avvio in un fotogramma solo è uno strappo. Fra due pose del bacino almeno 0,12 s.
- Correndo o in sella le gambe non sono quelle del gesto, ma il busto sì: il gioco torce la vita di quanto serve (`Personaggio._dopo_animazione`).
- `genera.py --solo FILE` riscrive solo i gesti di quel file. `--solo` tocca anche `gesti.json`: prima toglieva `pugni_2` del Monaco se il file era un altro (corretto).
- L'arco e il bastone hanno rotazioni in più che il gioco aggiunge dopo (`posa_arma.gd`): `genera.py` le toglie prima, quindi qui si disegna la posa finale.
