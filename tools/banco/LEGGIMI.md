# Banco di prova: foto e filmati del gioco senza scheda video

Attrezzi per vedere il lavoro in un container (o su Linux). Le uscite vanno in `BANCO` (predefinita `/tmp/regni-banco`):
foto in `foto/`, registri in `registri/`. Più agenti o più prove insieme: gli script fanno la fila da soli (al massimo due
client interi e tre scene di prova per volta), basta dare a ognuno la sua cartella `BANCO` e la sua porta.

| comando | che cosa fa |
|---|---|
| `tools/banco/prepara.sh [blender]` | container nuovo: Godot 4.4.1, Vulkan software, dipendenze, dati e modelli importati |
| `tools/banco/scena.sh vetrina nome --nuovo=1 --classe=lama …` | una foto da una scena senza server: `vetrina`, `bestiario`, `scuderia`, `prova_fx`, `anteprima_prova`, `soglia` |
| `tools/banco/server.sh 4100` · `… 4100 spegni` | server di prova con un database fresco (account `admin` / `prova1`, un personaggio per classe) |
| `tools/banco/gioco.sh 4100 Kaede villaggio "/ora 22;foto notte"` | il client intero su quel server, guidato dal copione |
| `tools/banco/importa.sh` | importa i file nuovi (`.glb`, immagini, font, classi nuove) senza disturbare le foto in corso |
| `tools/banco/corpi.sh` | ricostruisce i due corpi dei personaggi in Blender, dati e importazione (~50 s) |
| `python3 tools/banco/tavola.py out.png 2 0.5 prima.png:prima dopo.png:dopo` | tavola di confronto con le etichette |
| `python3 tools/banco/filmato.py out.mp4 nome cartella` | monta in un video i fotogrammi di `ripresa nome N` |

`RIS=1500x420` cambia la misura, `T=200` i secondi al massimo, `ARGS="--cielo_subito=1"` aggiunge argomenti al client,
`CASA=cartella` tiene a parte le impostazioni salvate (server, account, qualità).
Il disegno è software: 1-2 fotogrammi al secondo in gioco. Per le foto in combattimento conviene rallentare l'orologio del
server: `SRV_ENV="SIM_VELOCITA=0.2" SRV_NODE="--import ./tools/sim/orologio.mjs" tools/banco/server.sh 4100`.
