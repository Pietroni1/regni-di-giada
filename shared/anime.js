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
    desc: 'La Carica Fulminea non si ferma davanti al nemico: lo attraversa, lui e chiunque trovi sulla strada. Un istante dopo, su ognuno, arriva il tuono. Per ogni nemico attraversato torna pronta un secondo prima.',
    storia: 'Chi la forgiò contava i passi fra il lampo e il tuono. Un giorno smise di contare.',
    cambia: { oltre: 4, linea: 2.6 }, mult: 0.6, fra: 420, resa: 1000, resaMax: 5000,
  },
  chiodo: {
    nome: 'Chiodo del Cielo', cls: 'lama', via: 'fulmine', wt: ['sword'], tec: 'lama_tuono', per: 'duelli',
    desc: 'La spada di fulmine della Lama del Tuono resta piantata a terra per sette secondi. Finché è lì, ogni tuo colpo base a segno ne fa partire una saetta sui tre nemici più vicini a lei, e li lascia carichi.',
    storia: 'Qualcuno, una volta, inchiodò il cielo alla terra perché non cadesse. Poi si riprese il chiodo.',
    dur: 7, raggio: 8, mult: 0.46, quanti: 3, marca: 1,
  },
  frana: {
    nome: 'Frana Paziente', cls: 'lama', via: 'montagna', wt: ['sword'], tec: 'frana', per: 'duelli',
    desc: 'La Frana batte due volte: un attimo dopo la terra risponde, e una corona di roccia si alza attorno al bersaglio. E le pietre che hai scagliato ti tornano addosso tutte, non metà.',
    storia: 'Le frane non hanno fretta. Aspettano che tu ti volti.',
    fra: 900, raggio: 5.5, mult: 0.45,
  },
  monte: {
    nome: 'Monte che Cammina', cls: 'lama', via: 'montagna', wt: ['sword'], tec: 'radici_monte', per: 'difesa',
    desc: 'Con le Radici della Montagna il monte ti viene dietro: per otto secondi ogni tuo passo fa saltare la terra, ferisce chi ti sta vicino e lo volta verso di te. Ogni due passi a segno ti si alza attorno una pietra.',
    storia: 'Il villaggio la mattina dopo trovò la valle vuota, e le orme.',
    dur: 8, raggio: 4.6, mult: 0.34, passo: 2.6, svelto: 480, fermo: 1300, pietra: 2,          // un passo ogni `passo` metri; da fermi il monte respira ogni `fermo` ms
  },
  // ---------------------------------------------------------------- pugnali e archi
  mezzanotte: {
    nome: 'Doppia Mezzanotte', cls: 'ombra', via: 'pugnali', wt: ['daggers'], tec: 'passo_ombra', per: 'duelli',
    desc: "Col Passo d'Ombra tu sparisci e la tua ombra resta. Per sei secondi combatte dal lato opposto al tuo: ripete ogni tuo colpo base, più piano, e incide un Marchio anche lei.",
    storia: "L'orologio della torre batte dodici colpi. Chi è nella piazza ne sente ventiquattro.",
    dur: 6, pct: 38, marca: 1, fra: 170,
  },
  serpi: {
    nome: 'Madre delle Serpi', cls: 'ombra', via: 'pugnali', wt: ['daggers'], tec: 'taglio_finale', per: 'branchi',
    desc: 'Dai Marchi che il Morso della Vipera fa esplodere nascono fino a tre serpi. Strisciano dai nemici vicini, li mordono forte e lasciano un Marchio. Se non c\'è nessun altro tornano dal bersaglio: morsi piccoli, e un Marchio in tutto.',
    storia: 'Il manico è tiepido. Se lo appoggi all\'orecchio, qualcosa si gira nel sonno.',
    n: 3, mult: 0.75, marca: 1, piccolo: 0.25, raggio: 11, passo: 10, fra: 480,
  },
  airone: {
    nome: 'Airone di Ritorno', cls: 'ombra', via: 'arco', wt: ['bow'], tec: 'richiamo', per: 'branchi',
    desc: 'Quando fai il Richiamo, una delle frecce non è una freccia: è un airone. Invece di tornare dritto passa sopra quattro nemici, li taglia con le ali e pianta una freccia in ognuno. Il Richiamo dopo ha già di che tornare.',
    storia: 'Partì con la prima neve. Il fabbro lasciò la finestra aperta per trent\'anni.',
    n: 4, raggio: 24, mult: 0.26, marca: 1, passo: 19, fra: 380,
  },
  autunno: {
    nome: 'Autunno Fermo', cls: 'ombra', via: 'arco', wt: ['bow'], tec: 'pioggia_frecce', per: 'duelli',
    desc: 'La Pioggia di Frecce ne lascia piantate a terra otto, non tre, con le foglie d\'acero al posto delle penne. E non aspettano il Richiamo: una alla volta si strappano dal terreno e si piantano nel nemico più vicino.',
    storia: 'Le foglie cadono. Queste, dicono, ci stanno ancora pensando.',
    cambia: { terra: 8 }, ogni: 700, raggio: 10, mult: 0.34, fra: 280, marca: 1,
  },
  // ---------------------------------------------------------------- falci
  testa: {
    nome: "Una Tira l'Altra", cls: 'mietitore', via: 'messe', wt: ['scythe'], tec: 'decapitazione', per: 'branchi',
    desc: 'Le teste che la Decapitazione taglia non restano dove cadono: rotolano ridendo dal nemico più vicino e gli scoppiano fra i piedi. Se così diventa maturo anche lui, la falce è già pronta. Élite e boss la testa non la perdono, ma una risata sì.',
    storia: 'Come le ciliegie.',
    n: 4, raggio: 13, mult: 1.05, attorno: 2.8, altri: 0.5, passo: 8, fra: 620,
  },
  covone: {
    nome: 'Nessuno Cade Solo', cls: 'mietitore', via: 'messe', wt: ['scythe'], tec: 'sudario', per: 'branchi',
    desc: 'Le catene del Covone di Catene non si sciolgono: per otto secondi chi ci è legato divide il dolore con gli altri. Una parte di ogni colpo che dai a uno arriva a tutti.',
    storia: 'Erano in fila, legati alla stessa corda. Ne cadde uno solo, dicono. Il primo.',
    dur: 8, pct: 20, quanti: 6, lungo: 15,
  },
  corvi: {
    nome: 'Parlamento dei Corvi', cls: 'mietitore', wt: ['scythe'], tec: 'balzo_corvo', per: 'duelli',
    desc: 'Il Balzo del Corvo non lo fai da solo: dove atterri arriva uno stormo, e per sei secondi becca il nemico che stai colpendo. Ogni quattro beccate ti rende quello che i tuoi colpi raccolgono: un Teschio, o una Goccia.',
    storia: 'Si riuniscono all\'alba sul tetto della torre, discutono, votano. Vince sempre la carne.',
    dur: 6, ogni: 520, mult: 0.2, pts: 4, raggio: 11,
  },
  luna: {
    nome: 'Luna Prigioniera', cls: 'mietitore', via: 'salasso', wt: ['scythe'], tec: 'luna_sangue', per: 'branchi',
    desc: 'La Luna di Sangue non cade e basta: resta sospesa sopra il bersaglio, tenuta da tre catene, per sette secondi. La sua luce ferisce chiunque ci stia sotto, e ti ridà un po\' di vita. Rilanciarla la fa crescere: falce, mezza, piena.',
    storia: 'Da allora, una notte al mese, il cielo la cerca.',
    dur: 7, ogni: 1100, raggio: 4.5, mult: 0.1, fasi: 3, vita: 0.4,
  },
  gelo: {
    nome: 'Sangue Freddo', cls: 'mietitore', via: 'salasso', wt: ['scythe'], tec: 'patto_sangue', per: 'difesa',
    desc: 'Quello che bevi col Patto di Sangue ti si gela addosso in cristalli: uno scudo, anche quando non avanza niente. Quando si rompe, o finisce, i cristalli partono in tutte le direzioni e lasciano ferito chi prendono.',
    storia: '«Come fai a restare così calmo?» gli chiedevano. Lui non rispondeva. Colava.',
    scudo: 9, dura: 9, raggio: 6.5, mult: 1.6,
  },
  // ---------------------------------------------------------------- bastoni d'ossa
  fame: {
    nome: 'Fame Antica', cls: 'negromante', via: 'ossario', wt: ['staff'], tec: 'fauci_tomba', per: 'branchi',
    desc: 'Le Fauci della Tomba non si richiudono: restano spalancate per sei secondi e masticano chi ci sta sopra. Chi ci muore dentro si rialza subito, dalla tua parte.',
    storia: 'La tomba era per uno. Ne ha presi quaranta, e non ha ancora detto basta.',
    dur: 6, ogni: 1000, raggio: 4.5, mult: 0.16, lento: 1.2,
  },
  dado: {
    nome: 'Dado Truccato', cls: 'negromante', via: 'ossario', wt: ['staff'], tec: 'punta_osso', per: 'branchi',
    desc: "La Punta d'Osso è un dado: colpisce, rimbalza su un altro nemico, poi su un altro ancora, fino a quattro volte. A ogni rimbalzo fa un numero, e più è alto più fa male. Col sei ti rende un Osso. L'uno non esce mai.",
    storia: 'Si giocarono un regno in una notte. Vinse chi aveva portato il dado.',
    salti: 4, raggio: 9, pct: 17, solo: 4, ogni: 270,          // pct: % del colpo per ogni punto del dado; solo: lo stesso quando ricade sul bersaglio
  },
  ciliegio: {
    nome: 'Ciliegio Ostinato', cls: 'negromante', via: 'trapasso', wt: ['staff'], tec: 'trasfusione', per: 'cura',
    desc: 'Su chi curi con la Trasfusione fiorisce un ciliegio, per sette secondi: le sue ferite continuano a chiudersi, e ogni nemico che lo colpisce resta legato a un tuo filo.',
    storia: 'Lo tagliarono tre volte. La quarta venne giù l\'ascia.',
    dur: 7, cura: 1.4, ogni: 800, marca: 1,
  },
  osso: {
    nome: 'Osso Duro', cls: 'negromante', via: 'trapasso', wt: ['staff'], tec: 'gabbia_ossa', per: 'cura',
    desc: "Quando la Gabbia d'Ossa si rompe, o finisce, va in mille schegge: feriscono tutti i nemici attorno a chi la portava, ne legano tre ai tuoi fili, e a lui rendono in vita una parte di quello che ha fermato.",
    storia: 'Tre cani, un inverno intero. È ancora tutto.',
    raggio: 6, mult: 1.0, resa: 30, fili: 3,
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
