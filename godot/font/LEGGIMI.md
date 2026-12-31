# Font del gioco

`testo.ttf` e `testo_grassetto.ttf` sono il «Tahoma» libero del progetto Wine (https://www.winehq.org), un font
ridisegnato da zero con le stesse misure del Tahoma di Windows — lo stile compatto dei vecchi MMORPG.
Licenza: GNU LGPL 2.1 o successiva (testo in `COPYING.LIB`). Non è il Tahoma di Microsoft, che non si può distribuire.
I caratteri che mancano (kanji, simboli) vengono presi dal font predefinito di Godot (`impostazioni.gd`, `_metti_font`).

## Il carattere dei titoli

`titoli.woff2` è **Amarante** (Sorkin Type Co, 2011), con licenza **SIL Open Font License 1.1**: si può usare e
distribuire col gioco, purché la licenza lo accompagni (`OFL-titoli.txt`) e non lo si venda da solo. Il nome «Amarante» è
riservato: se si modifica il disegno delle lettere, il file modificato deve chiamarsi in un altro modo. Preso dal pacchetto
npm `@fontsource/amarante` 5.3.1 (taglio «latin», ha tutte le accentate italiane: à è é ì ò ù e le maiuscole).

Lo usa `Stile.titoli()` (`godot/script/stile.gd`) solo per titoli, nomi, pulsanti e numeri in evidenza, dai 18 punti in su:
più piccolo si legge male. Tutto il resto dei testi resta nel carattere di sempre. Il file passa dall'importazione di
Godot (`titoli.woff2.import`), così c'è anche negli eseguibili.
