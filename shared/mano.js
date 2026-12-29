// LA MANO — le otto Vie (shared/vie.js) dicono che cosa si può fare; qui c'è quello che distingue chi lo fa bene da chi preme a caso (progetto e perché: note/mano.md).
//
//   1. un **colpo finale** si prepara: ogni Via lo misura a modo suo, da 0 a 5 (`preparato` in server/mano.js). Pieno fa correre; **a vuoto** la lama rimbalza;
//   2. ogni Via ha il suo **lampo**: giocandola come va giocata, un tasto si accende e per qualche secondo vale molto di più;
//   3. chi cade carico **scoppia** addosso ai vicini, e li carica: i branchi cadono a catena;
//   4. tutto questo dà **Slancio** — è lui che fa correre (CORSA, shared/data.js) — e chi resta dentro a un segno a terra **barcolla** e lo perde;
//   5. da chi cade escono **lumi**, di vita o di risorsa.
// Non c'è un ordine di tasti e non c'è un tempo da tenere: si guarda il nemico. Questo file non importa niente: lo legge data.js.

export const MANO = {
  pieno: 5, buono: 3, vuoto: 1,   // quanto era preparato un finale: da qui in su è pieno, buono; con tanto o meno è a vuoto (fra i due: scarso)
  rimbalzo: 300,                  // a vuoto: di quanti ms tarda la tecnica dopo
  resa: [0.5, 0.6, 0.78, 0.92, 1, 1.05],          // … e quanto fa il colpo, secondo quanto era preparato (da 0 a 5)
  daSole: 3,                      // fin dove sale lo Slancio coi soli colpi a segno: le ultime tacche si guadagnano
  // tacche di Slancio che si guadagnano e si perdono. catena: il finale ne prende tre o più · morto: uno scoppio ne uccide un altro
  slancio: { pieno: 2, buono: 1, uccide: 1, catena: 1, lampo: 1, interrompe: 1, morto: 1, scarso: -1, vuoto: -2 },
  // un colpo grosso preso in pieno (le zone dei boss che si aprono a terra): per tanti ms non si lancia niente, e lo Slancio se ne va
  barcolla: 650, saldoMs: 1500,   // saldoMs: due zone insieme fanno barcollare una volta sola
  // chi cade carico scoppia, dopo `fra` ms. m: metri · mult: attacchi a chi sta vicino (per ogni Marchio, i Pugnali) · vita: % che rende a chi lo ha caricato
  scoppio: {
    fra: 170,
    fulmine: { m: 5, mult: 0.2, tipo: 'statica' },
    pugnali: { m: 4.5, mult: 0.08, tipo: 'marchio' },
    salasso: { m: 5, mult: 0.12, vita: 1, tipo: 'sangue' },
  },
  // i lumi: li raccoglie chi ci passa vicino, ognuno i suoi. pct: probabilità da chi cade · carico: da chi è caduto carico · vita: % della massima · risorsa: punti
  lumi: { pct: 12, carico: 26, elite: 2, boss: 5, raggio: 3.6, dur: 14, dopo: 450, vita: 5, risorsa: 15 },
};

// I LAMPI — che cosa accende il tasto di ogni Via (`buff` in BUFFS_LAMPI dice che cosa cambia).
//   ogni     ogni colpo base a segno alza la probabilità di tanti punti %, finché il lampo non arriva: con 2,4 arriva in media ogni otto colpi, e mai di fila
//   doppio   quando un colpo vale due volte: 'corsa' è arrivato da lontano addosso al nemico · 'spalle' da dietro · 'lontano' oltre 8 metri · 'maturo' su chi è maturo ·
//            'ferito' chi colpisce ha meno di metà vita · 'servi' con tre scheletri o più in piedi
//   presi    ogni tanti colpi subiti (o uno grosso) arriva di sicuro · morti: vale tanto per ogni nemico che cade vicino
//   compagno arriva quando uno del gruppo (o chi gioca) scende sotto questa parte di vita, al più ogni `riposo` secondi
//   `quando` è la riga per il libro delle tecniche
export const LAMPI = {
  fulmine: { buff: 'cielo_carico', ogni: 2.2, doppio: 'corsa', quando: 'un colpo base ogni tanto, più spesso se arrivi addosso al nemico da lontano' },
  montagna: { buff: 'contraccolpo', ogni: 1.2, presi: 6, quando: 'ogni sei colpi che prendi, o uno grosso' },
  pugnali: { buff: 'nell_ombra', ogni: 2.0, doppio: 'spalle', quando: 'un colpo base ogni tanto, più spesso alle spalle' },
  arco: { buff: 'fuoco_rapido', ogni: 2.0, doppio: 'lontano', quando: 'un colpo base ogni tanto, più spesso da lontano' },
  messe: { buff: 'filo_nuovo', ogni: 2.0, doppio: 'maturo', quando: 'un colpo base ogni tanto, più spesso su chi è maturo' },
  salasso: { buff: 'ultima_goccia', ogni: 2.0, doppio: 'ferito', quando: 'un colpo base ogni tanto, più spesso quando hai meno di metà vita' },
  ossario: { buff: 'danza_macabra', ogni: 1.0, doppio: 'servi', morti: 1, quando: 'un colpo base ogni tanto, più spesso con tre scheletri in piedi e quando qualcuno ti cade vicino' },
  trapasso: { buff: 'altra_riva', ogni: 1.6, compagno: 0.5, riposo: 12, quando: 'quando uno di voi scende sotto metà vita, e a volte da un colpo base' },
};

// lampo: è il lampo di una Via · free: gratis · consume: chi lo spende · pieno: quel finale vale come preparato in pieno · pronta: la rende subito pronta
export const BUFFS_LAMPI = {
  cielo_carico: { name: 'Cielo Carico', glyph: '雷', dur: 10, lampo: true, pieno: true, free: ['lama_tuono'], consume: ['lama_tuono'], skillDmg: { lama_tuono: 10 }, tutti: true, desc: 'La prossima Lama del Tuono è gratis, vale come a Statica piena, e cade anche su chi non è carico.' },
  contraccolpo: { name: 'Contraccolpo', glyph: '反', dur: 10, lampo: true, pieno: true, free: ['frana'], consume: ['frana'], tornano: true, desc: 'La prossima Frana è gratis, vale come con cinque pietre, e le pietre ti tornano tutte.' },
  nell_ombra: { name: "Nell'Ombra", glyph: '闇', dur: 10, lampo: true, pieno: true, free: ['taglio_finale'], consume: ['taglio_finale'], skillDmg: { taglio_finale: 15 }, marchi: 3, desc: 'Il prossimo Morso della Vipera è gratis, fa il 15% in più, e vale come se il bersaglio avesse almeno tre Marchi.' },
  fuoco_rapido: { name: 'Fuoco Rapido', glyph: '速', dur: 10, lampo: true, free: ['pioggia_frecce'], consume: ['pioggia_frecce'], skillDmg: { pioggia_frecce: 20 }, pronta: ['pioggia_frecce'], desc: 'La Pioggia di Frecce è pronta subito, e gratis.' },
  filo_nuovo: { name: 'Filo Nuovo', glyph: '研', dur: 10, lampo: true, pieno: true, free: ['decapitazione'], consume: ['decapitazione'], maturo: 45, desc: 'La prossima Decapitazione è gratis, e per lei è maturo chiunque abbia meno del 45% di vita.' },
  ultima_goccia: { name: 'Ultima Goccia', glyph: '滴', dur: 10, lampo: true, pieno: true, free: ['luna_sangue'], consume: ['luna_sangue'], cura: 2, desc: 'La prossima Luna di Sangue è gratis, vale come a Gocce piene, e ti ridà il doppio della vita.' },
  danza_macabra: { name: 'Danza Macabra', glyph: '舞', dur: 10, lampo: true, pieno: true, free: ['fauci_tomba'], consume: ['fauci_tomba'], restano: true, desc: 'Le prossime Fauci sono gratis, e gli scheletri che ci si gettano si rialzano subito.' },
  altra_riva: { name: "Dall'Altra Riva", glyph: '岸', dur: 10, lampo: true, pieno: true, free: ['trasfusione'], consume: ['trasfusione'], cura: 1.4, desc: "La prossima Trasfusione è gratis, vale come ad Anime piene, e cura il 40% in più." },
};
export const lampoDi = (via) => LAMPI[via] || null;
