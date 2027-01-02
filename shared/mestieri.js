// I mestieri: quattro, due a testa. Si imparano dai maestri che nei villaggi ci sono già, si raccoglie nel mondo (dove, lo dice shared/nodi.js) e si lavora accanto al maestro. Ognuno fa cose che
// servono a tutti, anche a chi non lo sa fare: un decotto, il filo all'arma, la fodera sotto l'armatura e un talismano si possono portare insieme, e ognuno viene da un mestiere diverso.
// Nessun import: lo importa data.js (oggetti, effetti). Le regole sono in server/mestieri.js, la finestra in godot/script/finestra_mestieri.gd, i nodi in godot/script/raccolta.gd, la nota in note/mestieri.md.

export const MESTIERI = {
  erborista: { nome: 'Erborista', maestro: 'erbe', raccoglie: 'erbe', fa: 'Decotti che durano mezz\'ora.', breve: 'Raccoglie erbe. Fa decotti: più danni, più vita, più esperienza.',
    detto: '«Le piante non mentono. Le persone sì, ma le piante le tradiscono: guarda dove mettono i piedi.»' },
  battiferro: { nome: 'Battiferro', maestro: 'fabbro', raccoglie: 'vene', fa: 'Filo per le armi, lamine per il fabbro, armi su misura.', breve: 'Spacca vene di metallo. Dà il filo alle armi, le fa su misura, e aiuta il fabbro.',
    detto: '«Il ferro lo batti tu o ti batte lui. Oggi si vede chi comincia.»' },
  intagliatore: { nome: 'Intagliatore', maestro: 'scrivano', raccoglie: 'cristalli', fa: 'Gemme del tipo che vuoi, talismani.', breve: 'Stacca cristalli. Taglia la gemma che si vuole, e scrive talismani.',
    detto: '«Una firma è un taglio. Una gemma anche. Se sbagli il primo, il resto è polvere.»' },
  conciatore: { nome: 'Conciatore', maestro: 'stalliere', raccoglie: 'cuoi', fa: 'Fodere, vesti su misura, tinte, gualdrappe.', breve: 'Prende il cuoio dalle bestie che abbatte. Fa fodere, vesti su misura, tinte e gualdrappe.',
    detto: '«Una bestia ti dà la pelle una volta sola. Vedi di non sprecarla.»' },
};
export const MESTIERI_IDS = Object.keys(MESTIERI);

export const NPC_MESTIERI = { calderone: { name: 'Calderone della Festa', title: 'Bevine' } };

export const MESTIERE = {
  quanti: 2, liv: 5,                         // quanti a testa, e da che livello
  impara: 500,                               // tael al maestro
  gesto: 1300,                               // ms per raccogliere
  raggio: 4.2,                               // da quanto lontano si raccoglie
  torna: 9 * 60000,                          // un nodo, per chi l'ha raccolto, torna dopo nove minuti
  vicino: 12,                                // da quanto lontano dal maestro si lavora
  cuoio: 0.5,                                // quante bestie lasciano il cuoio
  rigoglio: 9,                               // un nodo su nove, ogni giorno, è rigoglioso: rende il triplo
};
export const RANGHI = [['Apprendista', 0], ['Garzone', 25], ['Artigiano', 80], ['Maestro', 190], ['Gran Maestro', 380]];
export const rango = (punti) => { let r = 0; while (r + 1 < RANGHI.length && punti >= RANGHI[r + 1][1]) r++; return r + 1; };
// Quanto si impara: da quello che è alla propria altezza, il doppio; da quello di un gradino sotto, qualcosa; dal resto niente.
export const imparaRaccolta = (fascia, r) => { const q = Math.min(r, 3) - 1; return fascia >= q ? 2 : fascia === q - 1 ? 1 : 0; };          // fascia 0-2
export const imparaRicetta = (quale, r) => (quale >= r ? 3 : quale === r - 1 ? 1 : 0);

// Le tre fasce di ogni cosa che si raccoglie: [nel mondo, che cosa dà]. La fascia dice anche il rango che serve (1, 2, 3).
export const NODI = {
  erbe: [['Cespo di Brace', 'erba_brace'], ['Orchidea di Nebbia', 'orchidea_nebbia'], ['Radice di Luna', 'radice_luna']],
  vene: [['Vena di Ferro', 'minerale_ferro'], ["Vena d'Argento", 'argento_rugiada'], ['Sasso di Stella', 'ferro_stella']],
  cristalli: [['Quarzo di Fonte', 'quarzo_fonte'], ['Ametista Velata', 'ametista_velata'], ['Cristallo del Vuoto', 'cristallo_vuoto']],
};
export const NODI_TIPI = Object.keys(NODI);
export const CUOI = [[1, 'cuoio_grezzo'], [21, 'cuoio_spesso'], [40, 'cuoio_scaglie']];      // dal livello della bestia
export const cuoioDi = (lvl) => { let r = 0; for (let i = 0; i < CUOI.length; i++) if (lvl >= CUOI[i][0]) r = i; return r; };
// Le bestie che hanno una pelle da prendere (il modello, MOBS[…].model).
export const BESTIE = ['wolf', 'boar', 'tiger', 'bear', 'monkey', 'serpe'];

// Le tinte per l'armatura e per la gualdrappa del destriero.
export const TINTE = {
  lacca: ['Lacca', 0x8e1f1a], vermiglio: ['Vermiglio', 0xb4481f], zafferano: ['Zafferano', 0xb98a24], giada: ['Giada', 0x2c7d5c],
  notte: ['Notte', 0x25356e], glicine: ['Glicine', 0x643f8c], brina: ['Brina', 0x86aec4], osso: ['Osso', 0xc9bd9f],
};

// ------------------------------------------------------------------ gli oggetti (aggiunti a ITEMS)
const mat = (name, price, color, desc, glyph) => ({ name, type: 'material', price, stack: true, glyph, color, desc, mestiere: true });
const dono = (name, price, color, desc, glyph, buff) => ({ name, type: 'dono', price, stack: true, glyph, color, desc, mestiere: true, buff });
export const ITEMS_MESTIERI = {
  erba_brace: mat('Erba di Brace', 90, '#d8582a', 'Scalda le dita anche d\'inverno. Serve agli erboristi.', '草'),
  orchidea_nebbia: mat('Orchidea di Nebbia', 260, '#a58ad8', 'Chi la annusa troppo a lungo dimentica che ora è. Serve agli erboristi.', '蘭'),
  radice_luna: mat('Radice di Luna', 620, '#dfe6f4', 'Cresce solo dove di notte non passa nessuno. Serve agli erboristi.', '根'),
  argento_rugiada: mat('Argento di Rugiada', 280, '#b8c8d8', 'Trasuda dalla pietra una goccia per volta. Serve ai battiferro.', '銀'),
  ferro_stella: mat('Ferro di Stella', 660, '#46506a', 'È caduto, e non ha ancora finito di raffreddarsi. Serve ai battiferro.', '星'),
  quarzo_fonte: mat('Quarzo di Fonte', 100, '#d8ecf2', 'Trasparente come l\'acqua che l\'ha fatto. Serve agli intagliatori.', '晶'),
  ametista_velata: mat('Ametista Velata', 270, '#8a5ac8', 'Dentro c\'è qualcosa che si muove, se non la si guarda. Serve agli intagliatori.', '紫'),
  cristallo_vuoto: mat('Cristallo del Vuoto', 640, '#2a2438', 'La luce ci entra e non esce. Serve agli intagliatori.', '虚'),
  cuoio_grezzo: mat('Cuoio Grezzo', 80, '#8a5f38', 'Da raschiare, salare, e poi si vede. Serve ai conciatori.', '革'),
  cuoio_spesso: mat('Cuoio Spesso', 240, '#6a4326', 'Un coltello ci si pianta e basta. Serve ai conciatori.', '厚'),
  cuoio_scaglie: mat('Cuoio di Scaglie', 580, '#7d7048', 'Suona, se lo si batte con le nocche. Serve ai conciatori.', '鱗'),

  decotto_carpa: dono('Decotto della Carpa', 900, '#d87a3a', 'Per 30 minuti: 12% di esperienza in più dai mostri. Un decotto alla volta.', '鯉', 'decotto_carpa'),
  decotto_tartaruga: dono('Decotto della Tartaruga', 1700, '#4f8f6a', 'Per 30 minuti: 10% di vita e 5% di difesa in più. Un decotto alla volta.', '亀', 'decotto_tartaruga'),
  decotto_tigre: dono('Decotto della Tigre', 3400, '#d8a02a', 'Per 30 minuti: 6% di danni in più. Un decotto alla volta.', '虎', 'decotto_tigre'),
  decotto_gru: dono('Decotto della Gru', 3800, '#e6eef4', 'Per 30 minuti: 8% di rapidità e 5% di velocità in più. Un decotto alla volta.', '鶴', 'decotto_gru'),
  calderone: { name: 'Calderone della Festa', type: 'dono', price: 9000, stack: true, glyph: '鍋', color: '#4a4038', desc: 'Si posa a terra e resta tre minuti: chi ne beve ha per un\'ora la forza della Tigre e il guscio della Tartaruga insieme.', mestiere: true, posa: true },
  cote_viaggio: dono('Cote da Viaggio', 800, '#8a94a0', 'Per 30 minuti: 5% di attacco in più. Un filo alla volta.', '砥', 'filo_vivo'),
  lamina_tempra: { name: 'Lamina di Tempra', type: 'seal', price: 1500, stack: true, glyph: '鋼', color: '#c0ccd8', desc: 'Dal Fabbro: 6 punti di probabilità in più su un potenziamento. Se ne usa una per colpo.', mestiere: true },
  fodera_imbottita: dono('Fodera Imbottita', 700, '#a88a5a', 'Per 30 minuti: 5% di danni subiti in meno. Una fodera alla volta.', '綿', 'fodera_imbottita'),
  fodera_scaglie: dono('Fodera di Scaglie', 3600, '#8a8a5a', 'Per un\'ora: 8% di danni subiti in meno e 4% di vita in più. Una fodera alla volta.', '甲', 'fodera_scaglie'),
  talismano_carta: dono('Talismano della Carta Bruciata', 2600, '#e8d8a8', 'Entro un\'ora, la prima volta che la vita scende sotto un quarto brucia lui: uno scudo pari al 30% della vita, per otto secondi.', '符', 'carta_bruciata'),
  talismano_respiro: dono('Talismano del Secondo Respiro', 9000, '#f0e8d8', 'Entro due ore, la prima volta che cadresti resti in piedi col 35% della vita. Non vale nell\'Arena.', '息', 'secondo_respiro'),
  sella_corriere: { name: 'Sella del Corriere', type: 'dono', price: 12000, stack: true, glyph: '鞍', color: '#7a4a2a', desc: 'Usala una volta: il tuo destriero corre per sempre il 10% più veloce.', mestiere: true, sella: 10 },
  ...Object.fromEntries(Object.entries(TINTE).map(([k, [n, c]]) => ['tinta_' + k, { name: `Tinta ${n}`, type: 'dono', price: 700, stack: true, glyph: '染', color: '#' + c.toString(16).padStart(6, '0'), desc: 'Tinge i drappi e il mantello, qualunque armatura tu porti. Il colore resta nel Guardaroba: da lì lo metti dove vuoi.', mestiere: true, tinta: k }])),
  ...Object.fromEntries(Object.entries(TINTE).map(([k, [n, c]]) => ['gualdrappa_' + k, { name: `Gualdrappa ${n}`, type: 'dono', price: 1600, stack: true, glyph: '馬', color: '#' + c.toString(16).padStart(6, '0'), desc: 'Veste il tuo destriero di un altro colore. Resta finché non la cambi.', mestiere: true, gualdrappa: k }])),
};

// ------------------------------------------------------------------ gli effetti (aggiunti a BUFFS). `posto`: uno solo per posto. Durano anche uscendo dal gioco e cadendo.
export const BUFFS_MESTIERI = {
  decotto_carpa: { name: 'Decotto della Carpa', glyph: '鯉', dur: 1800, posto: 'decotto', stats: { expPct: [12, 0] }, desc: '12% di esperienza in più dai mostri.' },
  decotto_tartaruga: { name: 'Decotto della Tartaruga', glyph: '亀', dur: 1800, posto: 'decotto', stats: { hpPct: [10, 0], defPct: [5, 0] }, desc: 'Più vita e più difesa.' },
  decotto_tigre: { name: 'Decotto della Tigre', glyph: '虎', dur: 1800, posto: 'decotto', stats: { dmgPct: [6, 0] }, desc: '6% di danni in più.' },
  decotto_gru: { name: 'Decotto della Gru', glyph: '鶴', dur: 1800, posto: 'decotto', stats: { hastePct: [8, 0], spdPct: [5, 0] }, desc: 'Più rapidità, e un passo più svelto.' },
  festa: { name: 'Il Calderone', glyph: '鍋', dur: 3600, posto: 'decotto', stats: { dmgPct: [6, 0], hpPct: [10, 0], defPct: [5, 0] }, desc: 'La forza della Tigre e il guscio della Tartaruga.' },
  filo_vivo: { name: 'Filo Vivo', glyph: '砥', dur: 1800, posto: 'arma', stats: { atkPct: [5, 0], matkPct: [5, 0] }, desc: '5% di attacco in più.' },
  fodera_imbottita: { name: 'Fodera Imbottita', glyph: '綿', dur: 1800, posto: 'veste', stats: { dmgTaken: [-5, 0] }, desc: '5% di danni subiti in meno.' },
  fodera_scaglie: { name: 'Fodera di Scaglie', glyph: '甲', dur: 3600, posto: 'veste', stats: { dmgTaken: [-8, 0], hpPct: [4, 0] }, desc: 'Meno danni subiti, e un po\' di vita in più.' },
  carta_bruciata: { name: 'Carta Bruciata', glyph: '符', dur: 3600, posto: 'talismano', desc: 'Sotto un quarto della vita brucia lui, e fa da scudo.' },
  secondo_respiro: { name: 'Secondo Respiro', glyph: '息', dur: 7200, posto: 'talismano', desc: 'La prima volta che cadresti, resti in piedi.' },
};
export const TALISMANI = { carta: { sotto: 25, scudo: 30, ms: 8000 }, respiro: { vita: 35 }, calderone: { ms: 180000 } };
export const LAMINA = 6;                     // punti di probabilità in più dal fabbro

// ------------------------------------------------------------------ le ricette
// m mestiere · r rango · ing materiali · da [oggetto, quanti] · tael spesa · scelta: si sceglie (gemma, tinta, gualdrappa, veste) · misura: un pezzo su misura, firmato
export const GEMME_TAGLIO = ['rubino', 'zaffiro', 'giada', 'ambra', 'onice', 'perla'];
export const RICETTE = {
  infuso_ginseng: { m: 'erborista', r: 1, ing: [['erba_brace', 3]], da: ['ginseng_m', 4], tael: 40 },
  infuso_loto: { m: 'erborista', r: 1, ing: [['erba_brace', 3]], da: ['loto_m', 4], tael: 40 },
  decotto_carpa: { m: 'erborista', r: 1, ing: [['erba_brace', 6]], da: ['decotto_carpa', 1], tael: 120 },
  decotto_tartaruga: { m: 'erborista', r: 2, ing: [['orchidea_nebbia', 4], ['erba_brace', 2]], da: ['decotto_tartaruga', 1], tael: 250 },
  decotto_tigre: { m: 'erborista', r: 3, ing: [['radice_luna', 4], ['orchidea_nebbia', 2]], da: ['decotto_tigre', 1], tael: 500 },
  decotto_gru: { m: 'erborista', r: 4, ing: [['radice_luna', 5], ['cappella_fungo', 1]], da: ['decotto_gru', 1], tael: 600 },
  calderone: { m: 'erborista', r: 5, ing: [['radice_luna', 8], ['orchidea_nebbia', 4], ['essenza_celeste', 1]], da: ['calderone', 1], tael: 1500 },

  cote_viaggio: { m: 'battiferro', r: 1, ing: [['minerale_ferro', 3]], da: ['cote_viaggio', 1], tael: 100 },
  lamina_tempra: { m: 'battiferro', r: 2, ing: [['argento_rugiada', 3], ['minerale_ferro', 2]], da: ['lamina_tempra', 1], tael: 300 },
  arma_misura: { m: 'battiferro', r: 2, ing: [['argento_rugiada', 8], ['minerale_ferro', 6]], misura: 'arma', scelta: 'arma', fino: 34, tael: 3000 },
  arma_stella: { m: 'battiferro', r: 3, ing: [['ferro_stella', 16], ['frammento_obelisco', 4], ['essenza_celeste', 1]], misura: 'arma', scelta: 'arma', fino: 60, tael: 12000 },
  sigillo_fabbro: { m: 'battiferro', r: 4, ing: [['ferro_stella', 5], ['frammento_obelisco', 3]], da: ['sigillo_fabbro', 1], tael: 2500 },
  sigillo_ascensione: { m: 'battiferro', r: 5, ing: [['ferro_stella', 10], ['frammento_obelisco', 6], ['essenza_celeste', 2]], da: ['sigillo_ascensione', 1], tael: 9000 },

  gemma_grezza: { m: 'intagliatore', r: 1, ing: [['quarzo_fonte', 4]], scelta: 'gemma', grado: 0, tael: 120 },
  scalpello: { m: 'intagliatore', r: 1, ing: [['quarzo_fonte', 3], ['minerale_ferro', 1]], da: ['scalpello', 2], tael: 150 },
  gemma_lucida: { m: 'intagliatore', r: 2, ing: [['ametista_velata', 6], ['quarzo_fonte', 4]], scelta: 'gemma', grado: 1, tael: 700 },
  talismano_carta: { m: 'intagliatore', r: 3, ing: [['cristallo_vuoto', 3], ['ametista_velata', 2]], da: ['talismano_carta', 1], tael: 500 },
  gemma_perfetta: { m: 'intagliatore', r: 4, ing: [['cristallo_vuoto', 10], ['essenza_celeste', 1]], scelta: 'gemma', grado: 2, tael: 4500 },
  talismano_respiro: { m: 'intagliatore', r: 5, ing: [['cristallo_vuoto', 10], ['essenza_celeste', 1], ['polvere_trono', 2]], da: ['talismano_respiro', 1], tael: 2500 },

  fodera_imbottita: { m: 'conciatore', r: 1, ing: [['cuoio_grezzo', 4]], da: ['fodera_imbottita', 1], tael: 100 },
  tinta: { m: 'conciatore', r: 1, ing: [['cuoio_grezzo', 3], ['erba_brace', 1]], scelta: 'tinta', tael: 150 },
  gualdrappa: { m: 'conciatore', r: 2, ing: [['cuoio_spesso', 5], ['cuoio_grezzo', 4]], scelta: 'gualdrappa', tael: 700 },
  veste_misura: { m: 'conciatore', r: 2, ing: [['cuoio_spesso', 8], ['cuoio_grezzo', 6]], misura: 'veste', scelta: 'veste', fino: 34, tael: 2500 },
  veste_scaglie: { m: 'conciatore', r: 3, ing: [['cuoio_scaglie', 16], ['frammento_obelisco', 4], ['essenza_celeste', 1]], misura: 'veste', scelta: 'veste', fino: 60, tael: 10000 },
  fodera_scaglie: { m: 'conciatore', r: 4, ing: [['cuoio_scaglie', 5], ['cuoio_spesso', 3]], da: ['fodera_scaglie', 1], tael: 600 },
  sella_corriere: { m: 'conciatore', r: 5, ing: [['cuoio_scaglie', 14], ['cuoio_spesso', 8], ['essenza_celeste', 1]], da: ['sella_corriere', 1], tael: 6000 },
};
// Le voci fra cui si sceglie, per ogni tipo di scelta.
export const SCELTE = { gemma: GEMME_TAGLIO, tinta: Object.keys(TINTE), gualdrappa: Object.keys(TINTE), veste: ['body', 'head', 'feet'], arma: ['sword', 'daggers', 'bow', 'scythe', 'staff'] };
// Quello che esce da una ricetta (per le due che danno un pezzo su misura, null).
export function esceDa(id, scelta) {
  const R = RICETTE[id];
  if (R.misura) return null;
  if (R.scelta === 'gemma') return [`gemma_${scelta}_${R.grado}`, 1];
  if (R.scelta) return [`${R.scelta}_${scelta}`, 1];
  return R.da;
}
// Un pezzo su misura: la rarità, da comune a leggendario in %, secondo il rango di chi lo fa. Mai meno di raro.
export const MISURA = [null, null, [0, 0, 82, 17.5, 0.5], [0, 0, 69, 30, 1], [0, 0, 55, 43, 2], [0, 0, 41, 55, 4]];
