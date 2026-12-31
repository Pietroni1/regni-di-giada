# Regni di Giada — client Godot

Client del gioco fatto con **Godot 4.4** al posto del client nel browser (`client/`). Il server è lo stesso
(`server/`, Node.js): questo progetto si collega via WebSocket e mostra quello che il server decide.

## Il modo più corto (Windows)
Nella cartella del progetto: `npm.cmd install` (una volta), poi **`npm.cmd run gioca`**. Prende da sé Godot, prepara modelli e suoni (la prima volta qualche minuto), apre il gioco in
solitaria con quattro personaggi già cresciuti e i comandi da Game Master: in gioco **G** apre «Prova tutto». Per l'ultima versione: `git pull` e di nuovo `npm.cmd run gioca`.
Un secondo giocatore, da soli: `npm.cmd run gioca -- --secondo` mentre la prima finestra è aperta.

## Come si avvia a mano (Windows)
1. Scarica **Godot 4.4** (versione standard, non .NET) da https://godotengine.org/download — è un solo `.exe`, non si installa.
2. Avvia il server del gioco dalla cartella del progetto: `npm.cmd start`.
3. Apri Godot → **Importa** → scegli `godot/project.godot`. La prima volta importa i modelli (qualche secondo).
4. Premi **F5** (o il tasto ▶ in alto a destra). Server: `localhost:3000`, poi account e password come nel browser.

## Far giocare gli amici
**Il programma.** Gli amici non hanno bisogno di Godot: gli dai un solo file.
In Godot: Progetto → Esporta → «Windows» → **Esporta progetto** (la prima volta l'editor chiede di scaricare i
«modelli di esportazione»: un clic). Esce `esporta/RegniDiGiada.exe`: mandalo agli amici, si avvia con un doppio clic.
Windows può avvisare che il programma non è firmato: «Ulteriori informazioni» → «Esegui comunque».
Le preimpostazioni sono già in `export_presets.cfg` (includono la cartella `dati/`).

**Il server.** Gira sul tuo PC (`npm.cmd start`) e deve restare acceso mentre si gioca.
- Stessa casa / stessa rete: gli amici scrivono come server `IL-TUO-IP:3000` (l'IP lo vedi con `ipconfig`).
- Case diverse, tre strade:
  1. aprire la porta **3000 TCP** sul router verso il tuo PC e dare agli amici il tuo IP pubblico;
  2. una rete privata virtuale gratuita (per esempio Tailscale o ZeroTier): ognuno la installa e usa l'IP che gli assegna;
  3. mettere il server su una macchina in rete sempre accesa (serve solo Node.js).
Il client ricorda l'ultimo server e l'ultimo account usati.

**Da soli, senza server da tenere acceso: il pacchetto «gioca da solo».** Dopo l'esportazione «Windows»,
`npm.cmd run pacchetto` prepara `esporta/RegniDiGiada-solo-windows.zip` (circa 120 MB): dentro ci sono il gioco e la
cartella `server_locale` con il server e un Node già pronto. Chi lo riceve estrae lo zip, apre `RegniDiGiada.exe` e
preme «Gioca»: il gioco avvia da sé il suo mondo sul computer (nessuna finestra in più, niente da installare, niente
Internet) e lo spegne quando si chiude. I personaggi stanno in `%APPDATA%\Godot\app_userdata\Regni di Giada\salvataggi`
e restano quando si sostituisce la cartella con una versione nuova. È una partita a parte: quei personaggi non sono
quelli del tuo server. Dalla stessa schermata «Gioca in rete con gli amici…» porta ai soliti campi (server, account).

**Senza installare niente: dal browser.** Lo stesso client si esporta anche per il browser (preimpostazione «Web»,
cartella `web/` accanto a `server/`, fuori da git perché pesa 100 MB). Il server del gioco la serve da solo: chi gioca
apre `http://INDIRIZZO:3000/gioca`, crea l'account ed entra — nessun programma da scaricare, il server è quello della
pagina. La prima volta il browser scarica circa 70 MB (poi li tiene in memoria); serve un browser recente con la scheda
video attiva (WebGL 2). Dopo ogni esportazione: `npm.cmd run web:comprimi` (prepara le copie compresse).
Per dare il link a chi è fuori casa senza toccare il router: un tunnel gratuito verso il tuo PC, per esempio
`cloudflared tunnel --url http://localhost:3000` (stampa un indirizzo `https://….trycloudflare.com`: il link da mandare
è quello più `/gioca`; cambia a ogni avvio) oppure Tailscale Funnel. Perché un amico giochi anche quando il tuo PC è
spento il server va messo su una macchina sempre accesa (basta Node.js, la cartella del progetto e la cartella `web/`).

## Comandi
- **Movimento**: WASD o clic sul terreno · tasto destro trascinato o Q/E per girare la visuale · rotellina per lo zoom.
- **Combattimento**: clic o Tab per il bersaglio · 1-0 barra rapida · V Tecnica Suprema. Una tecnica premuta poco prima
  che sia pronta parte da sola.
- **Finestre**: I inventario · C personaggio · K abilità · O impostazioni · H aiuto · Esc chiude le finestre, poi apre il menu.
- **Barra rapida**: trascina tecniche (da K) e pozioni (da I) sui tasti; tasto destro su un tasto per svuotarlo.
- **Oggetti**: trascina per spostare e indossare; gemme e pergamene si trascinano su un'arma o un'armatura; clic destro usa,
  fonde tre gemme uguali o vende (col negozio aperto).
- **Tasti**: tutti rimappabili da Impostazioni (O) → «Tasti…»; qui sono indicati quelli predefiniti.
- **Gruppo di amici**: clic su un giocatore → «Scambia» / «Amico» / «Invita nel gruppo»; F apre la lista amici; `/s nome testo` sussurra;
  il Magazziniere dei villaggi custodisce un deposito di 48 caselle per tutti i tuoi personaggi; Maiusc+clic su un oggetto lo mostra in chat.
- **Altro**: Z raccoglie · R cavalcatura · Invio chat (comandi GM compresi) · F11 schermo intero.
- **Viaggi**: la Guida dei Sentieri (vicino alla porta est di ogni villaggio) porta alle mappe da esperienza e all'arena;
  in ogni mappa una guida (o l'Araldo, alle porte dell'arena) riporta al villaggio. GM: `/tp selva`, `/tp distesa`, `/tp arena`.
- **Comandi GM utili per provare**: `/level 30`, `/via fulmine`, `/risorsa`, `/punti`, `/suprema`, `/abilita lama_tuono 20`, `/spawn fantoccio 3`, `/tael 50000`.

## Quando cambiano i dati del gioco
Tecniche, mostri, oggetti e terreno arrivano da `shared/data.js` e `shared/world.js`. Dopo averli modificati
(o dopo aver rigenerato i modelli con Blender) lancia dalla cartella del progetto:
```
npm.cmd run godot:dati
```
Riscrive `godot/dati/` (tabelle e terreno) e `godot/modelli/` (copie dei `.glb` senza compressione Draco, che Godot non legge).

## Struttura
- `scene/principale.tscn` — scena d'avvio: qui si regolano **dall'editor** cielo, nebbia, sole e correzione colore.
- `script/dati.gd`, `script/rete.gd` — caricati sempre (autoload): tabelle + terreno, connessione al server.
- `script/principale.gd` — il collegamento e il passaggio fra le schermate: accesso, scelta, caricamento, mondo, ritorno.
- `script/soglia.gd`, `script/soglia_luogo.gd`, `script/accesso.gd`, `script/creazione.gd`, `script/velo.gd` — la notte dell'accesso, la
  scelta e la creazione del personaggio, il velo del caricamento (particolari in `note/soglia.md` e `note/aspetto.md`).
- `script/stile.gd` — colori, cornici e pulsanti dell'interfaccia: le finestre nuove partono da qui.
- `script/gioco.gd` — la partita: messaggi del server, movimento, visuale, bersagli, tecniche.
- `script/entita.gd`, `script/personaggio.gd` — creature del mondo e loro aspetto (capi indossati, armi, animazioni).
- `script/mondo.gd`, `script/edifici.gd` — terreno, acqua, vegetazione, villaggi (edifici costruiti da codice).
- `script/effetti.gd` + `shader/fx_*.gdshader` — effetti delle tecniche, composti da pochi mattoni riusabili.
- `script/hud.gd` — interfaccia di gioco; `script/finestre.gd` — inventario, personaggio, abilità, negozi, menu, impostazioni.
- `script/cripta.gd` — la cripta delle Prove del Sigillo.
- `script/mappe.gd`, `script/terra_lontana.gd`, `script/viaggi.gd` — mappe da esperienza (Selva dei Mille Steli, Distesa dei
  Venti Rossi) e Arena del Loto Cremisi: geografia, costruzione da codice, finestra della Guida dei Sentieri e classifica.
- `script/impostazioni.gd`, `script/suoni.gd` — caricati sempre: impostazioni salvate, suoni e musica. Musiche, fondi e suoni
  dell'interfaccia stanno in `suoni/` (originali, calcolati dagli script di `tools/suoni/`); quelli di combattimento li calcola il gioco.
- `shader/` — terreno dipinto, chiome, cortecce, rocce, tetti a coppi, acqua.

## Resa grafica
Il progetto usa il renderer **Forward+** (la «modalità piena», Vulkan): l'ha scelto l'autore, che gioca con gli amici
su schede video medie di qualche anno fa. Il cielo, la luce e i colori cambiano con l'ora del giorno e col tempo che
fa (`script/cielo.gd`, `script/tenebra.gd`; li manda il server). Su una scheda che non regge Vulkan Godot ripiega da
solo sul renderer Compatibilità: il gioco gira, ma il terreno viene un po' più scuro e la luce non è tarata lì.
Nel container delle prove Forward+ gira con il Vulkan software di Mesa (`apt-get install mesa-vulkan-drivers`,
`xvfb-run … godot --rendering-driver vulkan`), circa un fotogramma al secondo.

## Cosa manca rispetto al client nel browser
Niente di importante: restano da rifinire grafica e modelli (corpi base, edifici, mostri senza modello). I suoni sono calcolati, non registrati: si possono sostituire con registrazioni vere mettendo un file con lo stesso nome in `suoni/`.

## Prove dalla riga di comando
Il gioco sa seguire un copione, per foto e controlli: `--auto=account:password:Personaggio "--comandi=…"` entra da solo e lavora nel
mondo, `"--ingresso=aspetta porta;scrivi 0 nome;…"` parte dalla prima schermata, `--foto=cartella` dice dove salvare le immagini,
`--tempi=1` stampa quanto dura ogni passo del caricamento. Gli script pronti sono in `tools/banco/` (`LEGGIMI.md`).
