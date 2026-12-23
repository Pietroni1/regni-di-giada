# Suoni e musiche

Tutto ciò che sta qui è **originale**: lo calcolano gli script di `tools/suoni/` (Python con il solo numpy, più `ffmpeg` per
scrivere gli Ogg Vorbis). Nessun file di terzi, nessuna licenza da seguire. Non si ritoccano i file a mano: si cambia lo
script e si rigenera. Stesso codice, stesso file: i numeri casuali hanno il seme preso dal nome del suono.

```
python3 tools/suoni/genera.py                         tutti (circa un minuto e mezzo)
python3 tools/suoni/genera.py vento ui_dado           solo questi  (--in CARTELLA per provare altrove)
python3 tools/suoni/controlla.py [nome …] --immagini CARTELLA --intonazione      livelli, picchi, giunte, spettri
python3 tools/suoni/tema.py                           la partitura del tema, nota per nota
tools/banco/importa.sh                                poi: Godot li deve importare (gli `.import` vanno consegnati)
```

| file | che cos'è | chi lo suona |
|---|---|---|
| `tema_soglia` | la musica dell'accesso, 98 s ad anello: «L'anello spezzato» | `Suoni.musica("tema_soglia")` |
| `ambiente_soglia` | il lago di notte, 36 s ad anello: acqua sulla pietra, vento, grilli lontani, una campanella | `Suoni.fondo("ambiente_soglia")` |
| `varco` | si attraversa l'anello di luna: 4,7 s, il culmine a **2,2 s** (la durata del volo in `soglia.gd`: se cambia l'uno va cambiato l'altro, `CULMINE` in `tools/suoni/soglia.py`) | `Suoni.suona("varco")` |
| `ui_tocco` `ui_scelta` `ui_conferma` `ui_indietro` `ui_nega` `ui_dado` | il puntatore passa sopra · una voce fra tante · l'azione principale · indietro · non si può · «A caso» | `Suoni.suona("ui_…")` |
| `vento` `pioggia` `grilli` `fuoco` `campanelle` `sotterraneo` `fornace` | i fondi del mondo e delle Prove, 12-26 s ad anello | `ambiente_sonoro.gd` |
| `goccia` `martello` `lamento` `gufo` `lupo` `campana` | i versi che arrivano ogni tanto | `ambiente_sonoro.gd` |

Gli effetti di combattimento non sono qui: li calcola `godot/script/suoni.gd` all'avvio (0,2 s in tutto).

## Aggiungere una musica
Un file `NOME.ogg` in questa cartella e `Suoni.musica("NOME")` dove serve: passa in dissolvenza incrociata da quella di
prima e ricomincia da capo da sola (il ciclo lo mette il codice, non l'importazione). `Suoni.musica("")` la spegne;
`Suoni.musica("NOME", 3.0, -6.0)` = in 3 secondi, 6 dB più piano. Un nome che non c'è tace e lo scrive una volta nel registro.
Lo script si aggiunge all'elenco `SUONI` di `tools/suoni/genera.py`.

- **Anelli esatti**: si compone su una «tela» lunga quanto il giro, dove code, filtri e riverbero che escono dalla fine
  rientrano dall'inizio (`posa`, `filtra(giro=True)`, `convolvi(giro=True)` in `sintesi.py`). `controlla.py` misura la giunta.
- **Livelli**: musica −20 LUFS, picco vero sotto −2 dB; interfaccia sotto la musica; il fondo della soglia −30, che coi
  cursori predefiniti (musica 0,6, ambiente 0,8) resta 8 dB sotto al tema. I fondi e i versi del mondo hanno i livelli dei
  suoni che sostituiscono: i volumi scritti in `ambiente_sonoro.gd` valgono per quelli.
- **Un fondo non deve cantare dove canta la musica**: il lago ha poca voce fra 300 e 700 Hz. Si misura mettendoli insieme,
  non uno per volta: da solo il primo lago era a posto, sotto al tema lo copriva un istante su otto.
- **Canali**: `Musica`, `Ambiente`, `Effetti` sotto `Master` (li crea `suoni.gd`); i cursori sono in Impostazioni.
- 44,1 kHz per musica e varco, 32 kHz il resto: sopra i 14 kHz non hanno nulla.

## Il tema
Re minore pentatonico (re fa sol la do) più il **mi**, che la cetra non ha: si ottiene solo tirando la corda del re o
lasciando ricadere quella del fa, ed è la nota della malinconia. Cetra, flauto di bambù, bordone, giada e vetro, un tamburo
lontano; 24 battute fra 54 e 63 battiti al minuto. Il motivo è `la re fa~mi`: la cetra lo propone, il flauto lo riprende più
in alto, poi si rovescia; alla battuta 15 («il giuramento») suonano tutti; dopo, la domanda torna da sola e resta sul
**secondo grado** (mi), senza il re che la chiuderebbe. Chi scriverà altre musiche può ripartire da lì: è il motivo dei Regni.
