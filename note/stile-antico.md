# Lo stile antico (campione, ramo `prova-stile-hexen`)

Richiesta dell'autore (25 dicembre): «fai il gioco in stile Hexen 2, non rifarlo tutto, scegli una parte sample per capire se può piacermi lo stile o no», e poi: «non prima
persona, gameplay rimane questo». Il campione è la **Cripta delle Mille Lanterne**. Di quei giochi si prende il genere (blocchi di pietra, torce, buio, pochi colori di terra): texture,
stanze e ornamenti sono nostri.

**28 dicembre: le modifiche nuove partono da questo ramo** («sul branch chiaramente stile hexen2 intendo, la partenza delle mod»). Se portare lo stile fuori dalla Cripta resta da chiedere.
«Pixel grossi, retinatura, stile retro PSX» erano stati bocciati: perciò lo stile di partenza è quello *nitido*, e i pixel grossi stanno solo nel terzo modo.

## Come si guarda
- **F8** (`Tasti`, azione `stile_antico`) gira fra tre modi, anche a metà Prova: com'è oggi · antico nitido · com'era nel 1997 (400 righe, 256 colori). `Antico.modo`, all'avvio 1.
- Regole, mostri, ostacoli, porte, visuale e comandi non cambiano: server e `shared/` non sono stati toccati. Per entrare in fretta da GM: `/prova cripta 2`.
- Anteprima: `anteprima_prova.tscn -- --prova=cripta --antico=1 --figure=lama:m@0,30,180;sentinella_cripta@-2,26,0`.

## Com'è fatto
- `tools/antico/dipingi.py` (numpy, 17 s): 32 materie da 128 pixel in `mura.png` (8×4, importata come `2d_array_texture`), il fuoco in 8 pose, la tavolozza da 256 colori e il cubo per
  arrivarci. Un pixel = 3 cm. L'alfa di `mura.png` vuol dire «fa luce da sé».
- `mattoni.gd` posa facce e blocchi (UV nel mondo, 4 m a texture; lo strato in UV2.x) e a fine stanza ne fa mesh da 12 m: una mesh grande quanto la sala prenderebbe tutte le torce.
- `sale_antiche.gd` veste la pianta di `shared/prove.js`: una tavola (`VESTI`) dice le fasce dei muri di ogni ala. Le torce (`Lumi`) tremano a passi, dieci volte al secondo; fanno
  ombra solo le due più vicine.
- `antico.gdshader`: la luce si legge al centro del pixel della texture e si ferma su 20 toni.
- **Figure ed effetti non hanno modelli nuovi**: entrando nella Cripta `Antico.traduci_tutti` riscrive i loro shader (disegno fermo su pixel di 3 cm, pochi toni, niente lucido), uscendo
  rimette quelli di prima. Uno shader nuovo che non deve cambiare va in `Antico.FUORI`. I corpi usano da vicino le versioni leggere che Godot tiene già (`lod_bias` 0.45: a 0.12 si bucano).

## Insidie
- Uno shader tradotto va **tenuto in memoria** (`_tenuti`): lasciato andare, il gioco lo ricarica dal disco col codice vecchio.
- Lo strato di un `sampler2DArray` è già un numero intero: con `+ 0.5` ogni materia prendeva quella accanto.
- Le foto senza scheda video (`--rendering-method mobile` con SwiftShader) danno stanze e figure giuste, ma non la nebbia volumetrica né i tempi.

- **Quello che si aggiunge al combattimento si guarda anche qui**: segni, scoppi e ali del lampo (`note/segni.md`) reggono la traduzione così come sono, perché sono corpi pieni; i colori pallidi diventano beige,
  quelli puri restano. `scena.sh prova_fx … --antico=1 --x=4000 --z=4032` li mostra nella Rotonda.

## Se piace
Restano da fare le altre Prove, il mondo aperto, l'interfaccia, i mostri con texture loro. Se non piace: il ramo si lascia, `prova-dark-fantasy` non ne sa niente.
