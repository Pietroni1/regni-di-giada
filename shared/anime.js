// LE ANIME — ogni arma leggendaria ha un'anima: un nome suo, e una tecnica che nelle mani di chi la porta diventa un'altra (progetto e perché: note/anime.md).
//
//   nome    il nome proprio dell'arma: sta al posto di quello comune («Passatuono», e sotto «Spada del Vento Rosso»)
//   cls, via  a chi parla. Senza `via` va bene per tutte e due le Vie della classe
//   wt      su che arma può stare
//   tec     la tecnica che cambia (id in SKILLS): il suo tasto porta il segno dell'anima
//   per     dove rende di più: 'branchi' · 'duelli' (un nemico solo, élite, boss) · 'difesa' · 'cura'
//   desc    che cosa succede, come lo legge chi gioca · storia: la riga in corsivo sotto
//   cambia  campi di SKILLS[tec] sostituiti finché si ha in mano l'arma (server/anime.js, `tecnicaDi`)
//   gli altri numeri li spiega il potere in server/anime.js. `mult` è sempre in attacchi (l'attacco di chi porta l'arma, fisico o magico: il maggiore)
//
// Regole: ogni anima cambia **come** si gioca una tecnica, non quanto fa; nessuna aggiunge tasti; quello che fa si vede nello spazio, fatto di cose vere.
// Il primo che si trova non è scelto a caso fra tutti: parla alla Via di chi l'ha guadagnato. Dal fabbro un'anima si travasa in un'altra arma leggendaria.
// Questo file non importa niente: lo leggono server, client (Dati.gioco.ANIME) e bot.

export const ANIME = {
  // ---------------------------------------------------------------- spade
  passatuono: {
    nome: 'Passatuono', cls: 'lama', wt: ['sword'], tec: 'carica', per: 'branchi',
    desc: 'La Carica Fulminea non si ferma davanti al nemico: lo attraversa, lui e chiunque trovi sulla strada, e li segna tutti. Un istante dopo, su ognuno, arriva il tuono. Per ogni nemico attraversato torna pronta un secondo prima.',
    storia: 'Chi la forgiò contava i passi fra il lampo e il tuono. Un giorno smise di contare.',
    cambia: { oltre: 4, linea: 2.6 }, mult: 0.7, fra: 420, resa: 1000, resaMax: 5000,
  },
  chiodo: {
    nome: 'Chiodo del Cielo', cls: 'lama', via: 'fulmine', wt: ['sword'], tec: 'lama_tuono', per: 'duelli',
    desc: 'La spada di fulmine della Lama del Tuono resta piantata a terra per sette secondi. Finché è lì, ogni tuo colpo base a segno ne fa partire una saetta sui tre nemici più vicini a lei.',
    storia: 'Qualcuno, una volta, inchiodò il cielo alla terra perché non cadesse. Poi si riprese il chiodo.',
    dur: 7, raggio: 8, mult: 0.38, quanti: 3,
  },
  frana: {
    nome: 'Frana Paziente', cls: 'lama', via: 'montagna', wt: ['sword'], tec: 'martello_monte', per: 'difesa',
    desc: 'Il Martello della Montagna batte due volte: un attimo dopo la terra risponde, e una corona di roccia si alza attorno al bersaglio. Chi ne è preso resta con una Crepa: la prossima non parte da zero.',
    storia: 'Le frane non hanno fretta. Aspettano che tu ti volti.',
    fra: 650, raggio: 5.5, mult: 0.6, marca: 1,
  },
  monte: {
    nome: 'Monte che Cammina', cls: 'lama', via: 'montagna', wt: ['sword'], tec: 'radici_monte', per: 'difesa',
    desc: 'Con le Radici della Montagna sei macigni si staccano da terra e ti girano attorno. A ogni colpo che prendi uno parte e schianta chi te l\'ha dato, lasciandogli una Crepa; il Martello della Montagna ne scaglia altri due.',
    storia: 'Il villaggio la mattina dopo trovò la valle vuota, e le orme.',
    n: 6, dur: 15, mult: 0.7, marca: 1, ogni: 300, raggio: 18, martello: 2,
  },
  // ---------------------------------------------------------------- pugnali e archi
  mezzanotte: {
    nome: 'Doppia Mezzanotte', cls: 'ombra', wt: ['daggers', 'bow'], tec: 'passo_ombra', per: 'duelli',
    desc: "Col Passo d'Ombra tu sparisci e la tua ombra resta. Per sei secondi combatte dal lato opposto al tuo: ripete ogni tuo colpo base, più piano, e incide un Marchio anche lei.",
    storia: "L'orologio della torre batte dodici colpi. Chi è nella piazza ne sente ventiquattro.",
    dur: 6, pct: 45, marca: 1, fra: 170,
  },
  serpi: {
    nome: 'Madre delle Serpi', cls: 'ombra', via: 'pugnali', wt: ['daggers'], tec: 'taglio_finale', per: 'branchi',
    desc: 'Dai Marchi che il Morso della Vipera fa esplodere nascono fino a tre serpi. Strisciano dai nemici vicini, li mordono forte e lasciano tre Marchi. Se non c\'è nessun altro tornano dal bersaglio: morsi piccoli, e un Marchio solo.',
    storia: 'Il manico è tiepido. Se lo appoggi all\'orecchio, qualcosa si gira nel sonno.',
    n: 3, mult: 1.2, marca: 3, piccolo: 0.4, raggio: 11, passo: 10, fra: 420,
  },
  airone: {
    nome: 'Airone di Ritorno', cls: 'ombra', via: 'arco', wt: ['bow'], tec: 'freccia_perforante', per: 'branchi',
    desc: 'La Freccia Perforante trapassa tutti quelli che ha dietro il bersaglio, si volta in volo e torna da te ripassando in mezzo a loro. Al ritorno lascia un Marchio e ti rende 3 Energia per ognuno.',
    storia: 'Partì con la prima neve. Il fabbro lasciò la finestra aperta per trent\'anni.',
    oltre: 10, largo: 2.4, mult: 0.5, ritorno: 0.4, marca: 1, energia: 3, energiaMax: 15, fra: 900,
  },
  autunno: {
    nome: 'Autunno Fermo', cls: 'ombra', via: 'arco', wt: ['bow'], tec: 'pioggia_frecce', per: 'duelli',
    desc: 'Le frecce della Pioggia restano piantate a terra per dieci secondi. La prossima Freccia Perforante le chiama: si staccano tutte insieme e le vanno dietro, addosso al bersaglio.',
    storia: 'Una foglia rossa è incisa sul legno. Ogni anno, lo stesso giorno, cade.',
    n: 12, dur: 10, mult: 3, volate: 6, raggio: 2.6, portata: 24, fra: 420,
  },
  // ---------------------------------------------------------------- pugni
  gru: {
    nome: 'Due Gru Bianche', cls: 'monaco', wt: ['fists'], tec: 'calcio_gru', per: 'branchi',
    desc: 'A ogni Calcio della Gru si alzano in volo due gru di carta. Vanno dai nemici che il calcio non ha preso, fino a sedici metri, li feriscono e gli portano un segno. Se sono tutti lì, picchiano su di loro.',
    storia: 'Mille gru di carta esaudiscono un desiderio. Queste due sono scappate prima.',
    n: 2, mult: 0.6, marca: 1, raggio: 16, passo: 17, fra: 260,
  },
  centounesimo: {
    nome: 'Centounesimo', cls: 'monaco', via: 'ferro', wt: ['fists'], tec: 'raffica', per: 'duelli',
    desc: 'Dopo la Raffica dei Cento Pugni ne arriva un altro: un pugno di fuoco grande come una porta, che attraversa il bersaglio e tutto quello che ha dietro per nove metri, e lascia una Brace.',
    storia: 'Il maestro ne insegnava cento. Dell\'altro diceva solo: «Quando arriva, spostati».',
    lungo: 9, largo: 2.8, mult: 1, dietro: 0.75, marca: 1, fra: 760,
  },
  fornace: {
    nome: 'Fornace Chiusa', cls: 'monaco', via: 'ferro', wt: ['fists'], tec: 'pelle_bronzo', per: 'difesa',
    desc: 'Finché hai la Pelle di Bronzo ogni colpo che prendi la arroventa, e ogni Brace che fai esplodere: fino a dieci. Quando finisce, o se la ripremi prima, si spalanca: tutto quel calore esce addosso a chi hai attorno, e lascia Braci.',
    storia: 'Non ha sportello. Lo hanno cercato in molti.',
    dur: 10, max: 10, raggio: 7, mult: 0.5, colpo: 0.32, ogniBraci: 4,
  },
  fiore: {
    nome: 'Fiore che Resta', cls: 'monaco', via: 'loto', wt: ['fists'], tec: 'vortice_interiore', per: 'duelli',
    desc: 'Dove si apre il Vortice Interiore resta un loto grande come una stanza, per sei secondi. A chi sta con te cura le ferite; ai nemici fa male ogni secondo, e un secondo su due lascia un Seme.',
    storia: 'Tutti i fiori del lago si chiusero, quella sera. Tranne uno, che aspettava qualcuno.',
    dur: 6, raggio: 4.5, ogni: 1000, mult: 0.14, marca: 1, marcaOgni: 2, cura: 1.2, quanti: 2,
  },
  // ---------------------------------------------------------------- bastoni
  sasso: {
    nome: "Sasso sull'Acqua", cls: 'mistico', wt: ['staff'], tec: 'dardo_luce', per: 'branchi',
    desc: "Il Dardo di Luce rimbalza come un sasso sull'acqua: dal bersaglio a un altro nemico, fino a quattro volte. A ogni salto fa un po' più male, e lascia un segno.",
    storia: 'Il primo rimbalzo è per chi se n\'è andato, il secondo per chi resta, il terzo per chi deve venire. Il quarto non lo conta nessuno.',
    salti: 4, raggio: 9, pct: 65, cresce: 15, solo: 14, marca: 1, ogni: 210,
  },
  luna: {
    nome: 'Luna Prigioniera', cls: 'mistico', wt: ['staff'], tec: 'sfera_celeste', per: 'branchi',
    desc: 'La Sfera Celeste non scoppia e basta: resta sospesa sopra il bersaglio come una piccola luna, per sette secondi, e la sua luce cade su chiunque ci stia sotto. Rilanciarla la fa crescere: falce, mezza, piena.',
    storia: 'Da allora, una notte al mese, il cielo la cerca.',
    dur: 7, ogni: 1100, raggio: 4.5, mult: 0.13, marcaOgni: 2, fasi: 3,
  },
  ultima: {
    nome: 'Ultima a Cadere', cls: 'mistico', via: 'tempesta', wt: ['staff'], tec: 'giudizio_cielo', per: 'duelli',
    desc: 'Quando il Giudizio del Cielo fa cadere cinque Stelle, una resta appesa al bersaglio e cresce. Al Giudizio dopo cade per ultima, più pesante, e ne resta un\'altra ancora più grande: tre volte. Se le Stelle non erano cinque cade lei, e si ricomincia.',
    storia: 'Le altre la chiamano testarda. Lei le guarda, da sopra.',
    restano: 1, mult: 0.42, grande: 3, fra: 620, dur: 40,
  },
  ciliegio: {
    nome: 'Ciliegio Ostinato', cls: 'mistico', via: 'benedizione', wt: ['staff'], tec: 'tocco_curativo', per: 'cura',
    desc: 'Su chi curi con la Benedizione di Giada fiorisce un ciliegio, per sette secondi: le sue ferite continuano a chiudersi, e ogni nemico che lo colpisce si ritrova addosso un Petalo.',
    storia: 'Lo tagliarono tre volte. La quarta venne giù l\'ascia.',
    dur: 7, cura: 1.5, ogni: 800, marca: 1,
  },
  specchio: {
    nome: 'Specchio Infranto', cls: 'mistico', via: 'benedizione', wt: ['staff'], tec: 'scudo_giada', per: 'cura',
    desc: 'Quando lo Scudo di Giada si rompe, o finisce, va in mille schegge: feriscono tutti i nemici attorno a chi lo portava e lasciano due Petali, e a lui rendono in vita una parte di quello che ha fermato.',
    storia: 'Sette anni di sventura, dicono. Non dicono a chi.',
    raggio: 6, mult: 1.3, marca: 2, resa: 35,
  },
};
for (const [id, a] of Object.entries(ANIME)) a.id = id;

// Le anime che possono stare su un'arma di tipo `wt`; con `via` solo quelle che parlano a chi la segue (tutte quelle della classe, se la Via non ce l'ha ancora).
export function animePer(wt, via = null) {
  const l = Object.values(ANIME).filter((a) => a.wt.includes(wt));
  return (l.some((a) => a.via === via) ? l.filter((a) => !a.via || a.via === via) : l).map((a) => a.id);          // un arco per chi segue la Via dei Pugnali: valgono tutte
}
// Quest'anima parla a chi è di quella classe e segue quella Via?
export const animaAscolta = (id, cls, via) => !!ANIME[id] && ANIME[id].cls === cls && (!ANIME[id].via || ANIME[id].via === via);

// Travasare un'anima dal fabbro: dall'arma che si scioglie a quella che resta (tutte e due leggendarie, dello stesso tipo). Costa secondo il livello di quella che resta:
// tael = `tael` × livello², e un'essenza da `una` in su, due da `due` (la stessa formula è in godot/script/fucina.gd).
export const TRAVASO = { tael: 30, mat: 'essenza_celeste', una: 20, due: 35 };
export const costoTravaso = (liv) => ({ tael: Math.round(TRAVASO.tael * liv * liv / 100) * 100, essenze: liv >= TRAVASO.due ? 2 : liv >= TRAVASO.una ? 1 : 0 });

// La sete: ogni nemico abbattuto pesa qualcosa, e più è che non si trova un'arma leggendaria della propria classe, più è vicina. La probabilità a ogni passo è
// peso × k × (quanto si è già pesato)²: quasi niente subito dopo averne trovata una, metà delle volte arriva entro 2300, quasi mai si va oltre 4500. Un'ora di caccia
// pesa fra 1200 e 1800. Vale oltre al bottino normale; quella che esce è del proprio livello, e parla alla propria Via (server/anime.js, `sete`).
export const SETE = { mob: 1, elite: 8, stone: 20, boss: 90, prova: 150, provaSigillo: 12, k: 1.7e-10, liv: 5 };
