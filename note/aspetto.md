# L'aspetto scelto dal giocatore

Volto, capelli, pelle, segni: li sceglie chi gioca alla creazione e li ritocca dalla schermata di scelta.
Il riassunto del Blocco 17 sta in fondo a `note/soglia.md`.

## Dati e messaggi
- `shared/aspetto.js`: `CAPELLI` (9), `TINTE_CAPELLI` (13), `PELLI` (8), `OCCHI` (9), `BARBE` (6), `SEGNI` (9, con 7 tinte), `TRUCCHI` (6),
  `LINEAMENTI` (12), `VOLTI` (6 per sesso), `ASPETTO_CLASSE`. Un aspetto è
  `{ cap, tin, pel, occ, bar, seg, sti, tru, vis: [12 numeri da −10 a 10] }`. In Godot: `Dati.gioco.ASPETTO`.
- Nei salvataggi ci sono gli **indici**: alle tabelle si aggiunge sempre **in coda**.
- `pulisciAspetto` è l'unico guardiano di ciò che arriva dal client.
- Messaggi: `create {name, cls, kd, sex, asp}` → `creato {id}` e poi `chars`; `aspetto {id, sex, asp}` cambia l'aspetto dalla scelta;
  `scelta` (dal gioco) esce dal mondo e non dall'account. Le voci di `chars` portano anche equipaggiamento, regno, zona e ultima partita.
- `asp` sta anche nelle info dei giocatori: gli altri ti vedono come sei. Chi è nato prima non ce l'ha e tiene il volto del modello.

## Modelli (Blender)
- `tools/blender/volti.py`: i dodici lineamenti sono chiavi di forma `viso_<id>` su pelle, sopracciglia, ciglia, occhi, barbe e capelli:
  così si muove tutto insieme.
- `tools/blender/capigliature.py`: coda alta, nodo del viandante, treccia, chioma dell'uomo, barbe
  (`capo_capelli_<nome>__ciocche|laccio|fermaglio`, `capo_baffi|pizzetto|barba|eremita`). Le chiama `importa_eroi.py`.
- **La chioma sciolta** (`chioma` in `completi.py`): ciocche che nascono strette dentro la calotta a quote diverse (tutte alla stessa
  quota si vedeva un coperchio), tre strati sulla schiena, quattro ciocche e tre fili per lato, frangia di 31 fili pettinati di lato e
  posati sulla fronte (con lo spessore di prima sporgeva come una visiera). 4600 triangoli. Lo shader `ciocche` disegna i fili lungo la
  ciocca, non dai quadretti delle derivate.
- **Capelli lunghi sopra i mantelli**: Blender misura, per ogni capo e ogni capigliatura, quanto sporge dietro la schiena a 16 quote
  (`Sarto.misura_schiene` → `client/assets/modelli/schiena.json`, che `npm run godot:dati` copia nei dati); il client ne ricava di quanto
  spostare indietro le ciocche, quota per quota (`Aspetto.scosta`), e lo shader `ciocche` lo applica. La quota di riposo di un punto sta in
  `UV2.x`, il peso (0 sulla testa e davanti, 1 sotto il collo) nel blu dei vertici. Prima lo scostamento era uno solo per tutta la chioma:
  bastava alle spalle e non alla vita, o il contrario, e i capelli rientravano nel mantello. Quello che resta (la testa si china, la stoffa
  ondeggia) lo copre lo shader: viste da dietro, le ciocche contano come 5 cm più vicine alla visuale. Un capo nuovo che sta sulla
  schiena non chiede niente: basta ricostruire i corpi.
- **Maschera dell'Ombra** (`_telo_viso`, `_maschera`): un telo teso (involucro convesso del viso quota per quota, tangente dal naso al
  mento, ricaduta sul collo) con pieghe, cordoncino e lacci. Prima ricalcava labbra e narici. Chi la porta (`p.coperto`) non mostra la
  barba e perde i lineamenti sotto gli occhi.

- **Espressione a riposo** (`rilassa` in `volti.py`): il volto del modello di partenza aveva la bocca piegata in giù e le sopracciglia
  aggrottate, e i lineamenti le accentuavano. Angoli della bocca, guance e sopracciglia si distendono sulla forma di base, prima dei capi e
  delle chiavi, su pelle, sopracciglia, ciglia, occhi e barbe insieme.

## Client
- `aspetto.gd`: `Aspetto.applica(p, asp, donna)` si richiama quante volte si vuole sulla stessa figura; `a_caso`, `di_classe`,
  `capelli_per`. Shader `incarnato` (ricolora la pelle dipinta tenendone le ombre; barba rasata, trucco, segni), `sguardo` (iride),
  `ciuffo` (capelli del pacchetto).
- `Personaggio.da_ritoccare = true` prima del primo fotogramma tiene pronte tutte le capigliature e le barbe (di solito `sfoltisci`
  butta quelle non indossate).
- L'acconciatura resta anche sotto i copricapi di classe, che la lasciano libera; solo i cappucci di «sempre notte» mettono i capelli corti.
- Lo stile `topknot` (i mostri umani e le statue di prima: chi gioca non lo sceglie) sul corpo maschile diventa `capelli_nodo`: la
  crocchia del pacchetto è doppia ed è pensata per la donna. I talismani di carta (parte `carta`) sono gialli se nessuno chiede altro:
  bianchi, sulla veste bianca del Mistico, non si vedevano.
- I PNG hanno ognuno il suo volto (`Entita._volto_png`: sempre lo stesso per quella persona; donne con chioma o caschetto, le guardie
  anche coda e treccia; il maestro con la barba bianca, il Vecchio Han con la cicatrice sull'occhio).

## I capi visti da vicino
Nella creazione le armature si guardano a mezzo metro. Rifatto ciò che lì mostrava gli spigoli o si bucava (`completi.py`):
- **Pietre tagliate** (`Sarto.gemma`): cintura, due giri di faccette, tavola, castone di metallo (`castone=(parte, colore)`). La UV `Orlo`
  porta il posto sulla pietra (10 + x, y): `gemma.gdshader` (UV2.x > 5) ne fa le faccette vive e una luce sul fondo che si sposta con la
  visuale. `accesa=True` = niente taglio, luce piena (occhi delle maschere).
- **Colletto** del Mistico (`colletto_aperto`), **sciarpa** dell'Ombra (`sciarpa`: due giri di stoffa a pieghe), gorgiere tonde
  (`arto(morbido=True)`), grani e aureole tondi. I triangoli in più li toglie Godot da lontano (`generate_lods` nell'importazione).
- **Stola** del Mistico: parte da sotto l'orlo vero della mantellina, sta tesa davanti alla veste (sul busto della donna la veste la bucava)
  e lascia posto al medaglione.
- **Lama**: `gorgiera` = una piastra vera che gira attorno al collo e si posa sul gambesone (prima si vedeva solo il filo dell'orlo). Il
  gambesone misura la corazza già costruita e le resta sotto (`Sarto.distanza`), sale sopra colletto e cordoncini della veste di sotto; la
  pietra del petto e le borchie stanno sulla piastra vera, inclinate come lei. Il viandante (grado 0) ha una sciarpa. La **sagoma** è più
  slanciata: cintura sul punto vita (sulla donna i fianchi la allargavano), scarselle che scendendo si aprono coi fianchi
  (`falde(segue=True)`: con un raggio solo erano una botte attorno alla vita), schinieri fino alla caviglia, pantaloni infilati negli
  stivali (`pantaloni(infilati=…)`), sopravveste posata sulle scarselle (`falde(sopra=(capo, parte))`). Dal grado 2 della veste di sotto
  restano solo i pantaloni (`senza` nei colori del capo, `Entita.completo_nuovo`): il resto è coperto e un lembo spuntava.
- **Colletti** delle vesti (`fascia_scollo`): una fascia posata sulla stoffa vera lungo l'orlo dello scollo. Tesa fra i punti dell'orlo
  restava sospesa sul busto della donna e bucava la corazza.
- **Fasce a tracolla** sul busto della donna (`tracolla_tesa`): misurate da dentro il busto sopra i capi già costruiti e poi tese come uno
  spago; seguendo la pelle si strozzavano fra i seni.
- **Cordoni** del petto (`cordoni_spalle(da=…, sopra=…)`): partono da due punti veri (l'orlo della gorgiera o della mantellina) e stanno
  appoggiati ai pezzi che hanno sotto.
- **Mantellina** del Mistico: vicino al collo aderisce, verso le spalle si allarga (gonfiata tutta uguale si accartocciava nella piega);
  l'apertura è un tondo attorno all'asse del collo (tagliata a quota fissa, sui trapezi quasi piatti, l'orlo ondeggiava).
- **Ordine**: si costruisce prima ciò che sta sotto, e ciò che sta sopra lo misura (`S.ingombro`, `S.distanza`, `davanti_a`) invece di
  fidarsi di uno stacco fisso dalla pelle: uomo e donna hanno busti troppo diversi.
- Cordoncini degli orli (`guscio(bordo=…)`) su una linea lisciata, non sugli spigoli della maglia.
- **Ricamo degli orli** (`griglia(orli='bordi')`): la coordinata lungo l'orlo gira attorno al pannello — orizzontale sopra e sotto, verticale
  sui fianchi — e nei quattro angoli il quadretto si divide sulla diagonale. Prima correva solo in orizzontale e sui fianchi di drappi,
  sopravvesti e mantelli il motivo della classe si spezzava.
- **Vita della Lama donna** (`corazza(stretta=…, dente_fondo=…)`): la piastra segue la vita, il cinturone le sta sopra e le scarselle
  partono da lì. **Pantaloni** (`pantaloni(pieghe=…)`): pieghe irregolari vere nella maglia, non solo nello shader.
- **Prova veloce, senza GPU**: `SOLO_CORPO=base_uomo SOLO_NUOVO=mistico python3 tools/blender/importa_eroi.py -- modelli/eroi CARTELLA`
  e poi `python3 tools/blender/anteprima_capi.py CARTELLA/base_uomo.glb mistico_base,mistico_4,mistico_x4 foto.png --da 1.35`.
  Guardare sempre uomo **e** donna, di fronte e di tre quarti: quasi tutti i difetti erano su uno solo dei due.

## Prove
`node tools/prove/aspetto.mjs [porta]` (68 verifiche); vetrina `--varia=cap|tin|pel|occ|bar|seg|tru|volto|vis`, `--png=maestro,erbe,…`.
