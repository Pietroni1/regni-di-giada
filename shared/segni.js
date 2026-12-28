// I SEGNI — il combattimento «un po' WoW, un po' Diablo» (progetto e perché: note/segni.md).
//
//   1. i **colpi base** lasciano un segno sul nemico, fino a cinque: ogni Via ha il suo (scintille, crepe, marchi, braci, semi, stelle, petali);
//   2. il **colpo finale** li fa esplodere: più segni, più grosso, e con cinque è sempre critico. L'esplosione salta da un nemico segnato all'altro;
//   3. **chi muore segnato scoppia** addosso a chi gli sta vicino, e lo segna: i branchi cadono a catena;
//   4. ogni Via ha il suo **lampo**: combattendo, un tasto si accende e per qualche secondo vale molto di più;
//   5. chi fa tutto questo prende **Slancio** (va più svelto e ha più risorsa); chi scarica **a vuoto** lo perde, chi si prende un colpo grosso
//      barcolla e lo perde tutto.
// Non c'è un ordine di tasti e non c'è un tempo da tenere: si guarda il nemico.
//
// Qui ci sono numeri e parole, usati da server (server/segni.js), client (Dati.gioco) e bot (tools/sim/). Questo file non importa niente.

export const SEGNI = {
  max: 5, dur: 14,              // su un nemico, per chi li ha messi: quanti al massimo, per quanti secondi (ogni segno nuovo li rinnova tutti)
  // --- il colpo finale (`esplode` in SKILLS: di quanto vale di più per ogni segno, e che cosa rende)
  vuoto: 1, rimbalzo: 300,      // con tanti segni o meno è «a vuoto»: l'arma rimbalza, e la tecnica dopo tarda di tanti ms…
  buono: 3,                     // … da qui in su è ben preparato; con due soli costa una tacca
  // --- … e l'esplosione corre sui nemici segnati
  raggio: 7, catena: 60,        // salta su chi è entro tanti metri dall'ultimo scoppiato, e vale tanto % di quella piena
  salto: 85,                    // ms fra uno scoppio e il prossimo: si vede correre
  // --- chi muore segnato
  morte: { raggio: 4.5, mult: 0.27, segna: 1, fra: 170 },      // mult: attacchi per ogni segno che aveva addosso; fra: ms fra la caduta e lo scoppio
  // --- tacche di Slancio che si guadagnano e si perdono: `pieno` un finale con cinque segni · `branco` ne esplodono otto fra tutti · `catena` salta su due nemici o più
  //     `uccide` il finale abbatte il bersaglio · `lampo` si usa quello della Via · `morto` uno scoppio ne uccide un altro · `cura` tre Petali o più · `pochi` due segni · `vuoto`
  slancio: { pieno: 2, branco: 1, catena: 1, uccide: 1, lampo: 1, interrompe: 1, morto: 1, cura: 1, pochi: -1, vuoto: -2 },
  // --- il colpo grosso (le zone che si aprono a terra, da cui ci si può togliere): per tanti ms non si lancia niente
  barcolla: 650, saldoMs: 1500, // saldoMs: due zone che scoppiano insieme fanno barcollare una volta sola
  // --- i lumi: le braci di vita e di risorsa che escono da chi cade. Le raccoglie chi ci passa vicino
  lumi: { pct: 12, catena: 28, elite: 2, boss: 5, raggio: 3.6, dur: 14, dopo: 450, vita: 5, risorsa: 15 },      // vita: % della massima; risorsa: punti
};

// Quanto prima della fine del tempo globale si può premere la tecnica dopo: resta in coda sul server e parte da sé, al millesimo. Vale l'ultima premuta.
export const CODA_MS = 500;

// Che segno lascia chi gioca: quello della sua Via, o della classe finché non l'ha scelta. `id` = la figura (godot/script/segni.gd).
export const SEGNO = {
  lama: { id: 'taglio', nome: 'Tagli', uno: 'Taglio' },
  fulmine: { id: 'statica', nome: 'Scintille', uno: 'Scintilla' },
  montagna: { id: 'crepa', nome: 'Crepe', uno: 'Crepa' },
  ombra: { id: 'marchio', nome: 'Marchi', uno: 'Marchio' },
  monaco: { id: 'brace', nome: 'Braci', uno: 'Brace' },
  loto: { id: 'seme', nome: 'Semi di loto', uno: 'Seme di loto' },
  mistico: { id: 'stella', nome: 'Stelle', uno: 'Stella' },
  benedizione: { id: 'petalo', nome: 'Petali', uno: 'Petalo' },
};
export const segnoDi = (cls, via) => SEGNO[via] || SEGNO[cls];

// I LAMPI — che cosa accende il tasto di ogni Via (`buff` in BUFFS dice che cosa cambia).
//   ogni    ogni colpo base a segno alza la probabilità di tanti punti %, finché il lampo non arriva: con 3 arriva in media ogni sette colpi, e mai di fila
//   doppio  quando vale due volte: 'spalle' alle spalle del nemico · 'lontano' oltre 8 metri · 'alterna' un colpo base diverso da quello di prima ·
//           'mucchio' tre nemici presi insieme · 'pieno' su chi ha già tre segni
//   presi   ogni tanti colpi subiti (o uno grosso) arriva di sicuro · morti: vale tanto per ogni nemico segnato che cade · ferito: arriva quando
//           un compagno (o chi gioca) scende sotto questa parte di vita, al più ogni `riposo` secondi
//   `quando` è la riga per il libro delle tecniche
export const LAMPI = {
  lama: { buff: 'occasione', ogni: 2.2, quando: 'un colpo base ogni tanto' },
  ombra: { buff: 'occasione', ogni: 2.2, doppio: 'spalle', quando: 'un colpo base ogni tanto, più spesso alle spalle' },
  monaco: { buff: 'occasione', ogni: 2.2, quando: 'un colpo base ogni tanto' },
  mistico: { buff: 'occasione', ogni: 2.2, quando: 'un colpo base ogni tanto' },
  fulmine: { buff: 'scintilla', ogni: 2.6, doppio: 'mucchio', quando: 'un colpo base ogni tanto, più spesso se ne prende tre insieme' },
  montagna: { buff: 'contraccolpo', ogni: 1.2, presi: 6, quando: 'ogni sei colpi che prendi, o uno grosso' },
  pugnali: { buff: 'nell_ombra', ogni: 2.2, doppio: 'spalle', quando: 'un colpo base ogni tanto, più spesso alle spalle' },
  arco: { buff: 'fuoco_rapido', ogni: 2.2, doppio: 'lontano', quando: 'un colpo base ogni tanto, più spesso da lontano' },
  ferro: { buff: 'forma_perfetta', ogni: 2.2, doppio: 'alterna', quando: 'un colpo base ogni tanto, più spesso se alterni Pugno e Calcio' },
  loto: { buff: 'rugiada', ogni: 2.2, morti: 4, quando: 'un colpo base ogni tanto, più spesso quando un nemico cade fiorendo' },
  tempesta: { buff: 'tempesta_imminente', ogni: 3.0, doppio: 'pieno', quando: 'un colpo base ogni tanto, più spesso su chi ha tre Stelle' },
  benedizione: { buff: 'fonte_giada', ogni: 1.6, ferito: 0.5, riposo: 12, quando: 'quando qualcuno di voi scende sotto metà vita, e a volte da un colpo base' },
};
export const lampoDi = (cls, via) => LAMPI[via] || LAMPI[cls];
