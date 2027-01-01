// Gli incontri: quattordici missioni fra il 12 e il 61 in cui non si contano i mostri (note/incontri.md). Ognuno sta in un posto suo e lo vede solo chi ha la missione aperta, coi compagni che ha vicino.
// Dove: `mappa` e x, z dal centro di quella mappa; oppure, nel mondo aperto, `posto` [x, z, verso] o `posti` (uno per regno): x, z si contano da lì, con z che va verso `verso`. I dati di chi gioca li dà `datiDi(id, regno)`.
// Le regole sono in server/incontri.js, le figure in godot/script/incontri.gd e incontri_selva.gd. Coordinate in metri dal centro della mappa.
//   portata: da quanto lontano si tocca, se la cosa è grande · duri: [vita, attacco] dei suoi mostri rispetto a quelli della zona (tarati coi bot: tools/sim/incontri.mjs) · mis: la missione · nome: che cosa c'è scritto quando ci si arriva · tocca: che cosa si fa col tasto (se manca, parte da solo passandoci)
import { MAPPE } from './mappe.js';
import { SMOSSA } from './luoghi.js';

export const INCONTRI = {
  // ------------------------------------------------------------ prima del 30: tre nel mondo aperto
  // Arcieri su un rialzo, in fondo a un campo. Tirano tutti insieme, sempre alla faccia più vicina; gli spaventapasseri ne hanno una anche loro, dipinta: girata verso gli arcieri, tirano a quella.
  //   pali: dove sono gli spaventapasseri · fondo: a che punto stanno gli arcieri · sotto: da dove in poi posano gli archi · tende: quanto tengono la corda tirata · ogni: da un tiro all'altro · pct: quanta vita si porta via una raffica in faccia
  facce: {
    mis: 'i12', tipo: 'bersagli', x: 0, z: 0, nome: 'Il campo degli spaventapasseri', posti: { fenice: SMOSSA.miglio_fenice.qui, tigre: SMOSSA.miglio_tigre.qui, drago: SMOSSA.miglio_drago.qui },
    pali: [[2.4, 9], [-3.0, 18], [3.2, 27], [-2.6, 36], [2.0, 44]], fondo: 54, sotto: 47.5, largo: 11, quanti: 5, chi: 'arciere_bandito', duri: [2.3, 1.1], gira: 3.4, primo: 1700, tende: 1350, ogni: 3000, vola: 420, pct: 20, lento: 1.6,
    aPiedi: 'A cavallo saresti la faccia più alta del campo.',
  },
  // Dodici soldati d'argilla fermi, con un buco al posto della faccia. Il coccio che si ha in mano batte, sempre più in fretta quanto più si è vicini al suo. Rimesso a posto, quello si alza e combatte dalla parte di chi gioca.
  volti: {
    mis: 'i19', tipo: 'calore', x: 0, z: -7.5, nome: 'La fossa dei soldati', tocca: 'Raccogli il coccio', posto: SMOSSA.fossa.qui, file: [4, 3], passo: 3.6, quanti: 3, mette: 2.7, respiro: 1900, sveglia: 'soldato_senza_viso', duri: [1.3, 1.9],
    chi: 'capofila', arriva: 3600, seguito: [['soldato_senza_viso', 4]], rinforzi: [['soldato_senza_viso', 3]], da: [13, 16], aiuto: 1700, mano: 0.11, finale: 6500,
    dice: ['Mi chiamavo… No. Però la faccia è questa.', 'Ridevo, quando me l\'hanno presa. Si vede?', 'Grazie. Faceva freddo, lì davanti.'], ultima: 'Ah. Ecco com\'era, il cielo.', comincia: 'Chi vi ha detto di voltarvi?',
  },
  // La tigre che non lascia impronte: cammina in quelle di chi gioca. Il laccio si posa dove si è, e lei ci finisce dentro un attimo dopo; chi si ferma, o non se ne accorge, se la trova sulle spalle. Tre volte.
  //   dietro: a quanti metri comincia, giro per giro · piu: di quanti metri al secondo è più svelta di chi segue, qualunque passo abbia (con gli stivali buoni, a velocità fissa, ci metteva ventitré secondi a raggiungerlo) · aspetta: quanto fra un giro e l'altro · presa: quanto resta ferma nel laccio · libera: quanto ci mette a strapparsi · resta: quanto combatte dopo un balzo riuscito
  lacci: {
    mis: 'i22', tipo: 'caccia', x: 0, z: 0, nome: 'I lacci delle guardie', tocca: 'Prendi i lacci', posto: SMOSSA.pianoro.qui, campo: 30, chi: 'tigre_cenere', duri: [1.6, 2.0], volte: 3, orma: 0.9, memoria: 70,
    dietro: [13, 11.5, 10], piu: [1.8, 2.3, 2.9], aspetta: [2200, 3800], tregua: 2500, scatta: 0.7, prende: 1.5, presa: 4600, libera: 7000, piega: 45, pct: 22, resta: 3600, finale: 7000,
    aPiedi: 'A cavallo non lasci le tue impronte: lasci le sue.',
  },
  // ------------------------------------------------------------ la Selva (31-34): tre incontri fatti di voci
  // Gente che si è persa nella nebbia, e chi finge. Le scimmie ripetono quello che hanno sentito: chi chiama per nome, o dice una cosa già detta da un altro, non è una persona. Sotto il mantello sono in tre.
  // {io} è chi ascolta; {amico} uno del suo gruppo, o dei suoi amici, o qualcuno del villaggio. `finti`: che cosa dicono, giro per giro (`eco` e `grazie`: le parole di quello del giro prima).
  richiami: {
    mis: 'i31', tipo: 'richiami', mappa: 'selva', x: 56, z: -24, nome: 'La lanterna del sentiero', tocca: 'Alza la lanterna', duri: [2.2, 3.0],
    da: [14, 22], arriva: 3.2, lontano: 8, ogni: 5600, respiro: 2800, finale: 6400, sotto: ['scimmia_urlatrice', 3],
    veri: [
      { chi: 'perso_1', dice: "C'è qualcuno? Ho perso la strada.", grazie: 'Una luce! Allora ci sei davvero.' },
      { chi: 'perso_2', dice: 'Il mio mulo. Qualcuno ha visto il mio mulo?', grazie: 'Grazie. Il mulo la strada la sa meglio di me.' },
      { chi: 'perso_3', dice: 'Cantavo per farmi compagnia. Poi mi hanno risposto.', grazie: 'Non canto più. Lo prometto. Anzi no: qui non si promette niente.' },
      { chi: 'perso_4', dice: 'Se sei una scimmia anche tu, resta dove sei!', grazie: 'Fammi toccare la faccia. Sì. Sei una persona.' },
    ],
    finti: [['nome'], ['amico', 'eco'], ['eco', 'nome'], ['grazie', 'eco', 'amico']],
    nomi: ['{io}! Di qua!', '{io}! Aiutami!', '{io}? Sei tu?', '{io}! Vieni a vedere!'], amici: ['{io}, sono {amico}! Vieni!', "{io}! C'è {amico} per terra! Corri!", 'Sono {amico}! {io}, dove vai?'],
  },
  // Un'imboscata: quattro cappelli fra le canne, e tre voci che contano. Quello che non risponde è il Quattro, ed è da lì che salta: chi gli va incontro prima che salti lo trova con un piede in aria. Chi resta fermo se
  // lo prende alle spalle, e chi va da una canna che ha appena parlato la prende in faccia. Se ne va a ogni quarto di vita. I primi tre li hanno venduti: conta da solo.
  quattro: {
    mis: 'i32', tipo: 'conta', mappa: 'selva', x: 63, z: 45, giro: 1.4, nome: 'Quattro cappelli fra le canne', raggio: 7.4, campo: 24, chi: 'il_quattro',
    conta: 720, attesa: [2500, 1300], prende: 3.2, giu: 5200, piega: 45, fuori: 7200, respiro: 1600, spalle: 2.6, frusta: 1, voci: ['Uno.', 'Due.', 'Tre.'],
  },
  // Canne cave che cantano. Una parla e le altre ripetono: chi parla per primo è vivo. Cinque giri di canne lungo il sentiero, sempre più svelte; dalla quarta ripetono tutta la frase. Chi sbaglia spacca la canna, e da
  // dentro escono gli spiriti. In fondo non c'è nessuno, e per terra ci sono impronte di tigre: chi parlava ha ancora il suo nome, e lo porta al collo (la missione c31).
  voce: {
    mis: 'i34', tipo: 'eco', mappa: 'selva', x: -24, z: 132, nome: 'Una voce fra le canne', duri: [1.9, 2.4], sente: 20, canne: 5, giro: 0.8, raggio: 8, prende: 2.3, sfiora: 1.4, sosta: 400, ogni: 5600, respiro: 1500, finale: 8200,
    strada: [[-24, 132], [-44, 120], [-64, 120], [-64, 100], [-72, 80]], ritardi: [1000, 850, 700, 560, 440], intere: 3, sotto: ['spirito_canna', 2], agguati: { 1: [['spirito_canna', 2]], 3: [['spirito_canna', 2], ['lupo_canne', 2]] },
    dice: ['Di qua.', 'Piano. Le canne ripetono tutto.', 'Avevo una casa, qui. La terza.', "E un nome. Ce l'ho ancora: lo porto al collo.", 'Non spaventarti, quando mi vedi.'],
  },
  // Un fuoco acceso dentro il cranio di un cobra. Ondate: metà viene addosso a chi gioca, metà va dritta a soffiare sul fuoco e non guarda nessuno finché non la si colpisce.
  fuoco: {
    mis: 'i43', tipo: 'veglia', mappa: 'distesa', x: -43.4, z: 34.5, nome: 'Il fuoco nel cranio', tocca: 'Ravviva il fuoco', raggio: 17, duri: [1.9, 2.4],
    soffia: 3.5,          // quanto toglie al fuoco (su cento) ogni secondo uno che ci soffia sopra
    soffioM: 3.6, ridà: 7, // da quanto vicino; e quanto gli rende uno che cade
    respiro: 2600, da: [13, 16],
    ondate: [
      [['sciacallo_dune', 3, 'soffia'], ['sciacallo_dune', 2]],
      [['anima_miraggio', 2, 'soffia'], ['predone_dune', 2]],
      [['anima_miraggio', 4, 'soffia']],
      [['sciacallo_dune', 4, 'soffia'], ['sciacallo_dune', 4]],
      [['anima_miraggio', 3, 'soffia'], ['guerriero_arenaria', 3]],
    ],
  },
  // Sette soldati d'arenaria in fila, e uno non è di sabbia: quando non lo si guarda si volta, ed esce dalla fila verso chi gioca: più a lungo gli si danno le spalle più è vicino (`esce`: fin dove arriva; lo muove il client). Chi sbaglia sveglia quello e i due accanto, poi la fila si rimescola.
  fila: { mis: 'i44', tipo: 'fila', mappa: 'distesa', x: -60, z: 122, giro: 0.35, nome: 'La fila sulla duna', tocca: 'Tocca il soldato', quanti: 7, passo: 2.7, esce: 4.5, sveglia: 'guerriero_arenaria', duri: [2.2, 2.4] },
  // Quello della fila torna al suo posto. Marcia se c'è qualcuno vicino, si ferma se c'è da combattere; ogni tanto dice una cosa. A chi gli passa davanti corre dietro per superarlo: così il passo lo
  // decide chi gioca, e non si aspetta mai un soldato lento.
  ritardatario: {
    mis: 'i46', tipo: 'cammino', mappa: 'distesa', x: -52, z: 118, nome: 'Il Ritardatario', tocca: 'Andiamo', duri: [2.2, 2.6], passo: 3.5, corre: 5.9, davanti: 'Davanti ci sto io.', vicino: 11, aspetta: 60000,
    strada: [[-52, 118], [-28, 106], [4, 98], [40, 108], [72, 126], [104, 118], [121, 92]],
    soste: [
      { a: 34, mob: [['serpe_dune', 4]] },
      { a: 92, mob: [['predone_dune', 3], ['arciere_simun', 2]] },
      { a: 150, mob: [['guerriero_arenaria', 5]] },
    ],
    dice: [
      [2, 'Est è di là. Di questo sono sicuro. Del resto meno.'],
      [44, 'Tu ce l\'hai un nome? No, non dirmelo. È che mi fa piacere saperlo.'],
      [70, 'Eravamo in dodicimila. Il sergente ci contava due volte: la seconda per gentilezza.'],
      [104, 'Quando mi hanno chiamato stavo guardando un uccello. Tutto qui. Mille anni, per un uccello.'],
      [142, 'Quelli li conosco. Loro non conoscono più me.'],
      [176, 'Ecco. Il mio posto è quello vuoto.'],
    ],
    fine: 'Presente.',
  },
  // I cinque bracieri della Via Regia: ognuno resta acceso `dura`, e vanno visti accesi tutti insieme. Le guardie corrono dietro a chi passa; quando la strada è accesa tutta si inginocchiano.
  bracieri: {
    mis: 'i50', tipo: 'corsa', mappa: 'vestigia', x: 0, z: -57, nome: 'I bracieri della Via Regia', duri: [1.5, 1.8], dura: 21000, tocco: 2.7,
    punti: [[-6, -101], [6, -79], [-6, -57], [6, -35], [-6, -13]],
    guardie: ['armigero_trono', 2], ginocchio: 8000, piega: 40,
  },
  // Orme nella cenere, coi talloni dalla parte sbagliata: chi le ha fatte camminava all'indietro. In fondo alla strada è già alle spalle.
  orme: {
    mis: 'i52', tipo: 'orme', mappa: 'vestigia', x: -16, z: 108, nome: 'Orme nella cenere', arriva: 4.5, dietro: 4.5, preda: 'passo_indietro',
    strada: [[-16, 108], [-34, 118], [-52, 116], [-68, 110], [-82, 118], [-90, 104], [-76, 92]],
    sussurri: ['', 'I talloni affondano dalla parte sbagliata.', 'Qualcuno, dietro, si è fermato quando ti sei fermato tu.', '', 'Le orme davanti sono fresche. Quelle dietro di te, di più.', ''],
  },
  // Uno contro uno, davanti al trono. Lì però ogni ora si alza Colui che Sedeva: finché c'è lui il Secondo gli cede il posto, e aspetta ai piedi della scala (`altrove`). Prima si inchina: chi lo colpisce mentre si inchina se ne pente, chi aspetta combatte meglio.
  secondo: {
    mis: 'i54', tipo: 'duello', mappa: 'vestigia', x: 0, z: 30, nome: 'Il Secondo', tocca: 'Accetta il duello', chi: 'secondo_trono', campo: 24, dove: [0, 41], altrove: { se: 'colui_che_sedeva', x: 0, z: -17, campo: 20, dove: [0, -8] },
    inchino: 2800, onore: { pct: 12, dur: 60 }, offesa: 1.3,
  },
  // Una fiamma da portare a piedi dalla riva al grande albero. Ogni colpo preso la abbassa, ogni nemico che cade la rialza.
  fiamma: {
    mis: 'i58', tipo: 'fiamma', mappa: 'lago', x: 0, z: -127, nome: 'La fiamma dei pellegrini', tocca: 'Prendi la fiamma', duri: [1.8, 2.2], fine: [0, 5.6], arriva: 7.5, altare: [0, 2.6], tronco: [0, 9], sale: 4300, ginocchio: 9000, colpo: 7, ogni: 700, ridà: 14,          // un colpo ogni sette decimi al massimo: in mezzo a cinque nemici si spegneva in tre secondi
   
    soste: [{ z: -96, mob: [['volpe_lumi', 4]] }, { z: -62, mob: [['novizio_sommerso', 3], ['volpe_lumi', 2]] }, { z: -30, mob: [['novizio_sommerso', 2], ['guardia_portali', 2]] }],
  },
  // Un filo rosso legato a ogni dito della mano di pietra, e qualcuno che tira. Chi tira non si difende, ma ha compagnia; se ce la fa, un dito cede.
  // `raggi`: da che parte sta chi tira ogni dito (dal pollice al mignolo): davanti al suo, sennò il filo passerebbe attraverso la mano.
  fili: {
    mis: 'i61', tipo: 'fili', mappa: 'lago', x: -40, z: 132, nome: 'La mano di pietra', tocca: 'Guarda che cosa tiene', portata: 8, dita: 5, raggi: [4.96, 3.3, 2.54, 1.99, 1.35], tira: 'novizio_sommerso', tiraVita: 1.15, duri: [1.9, 2.4], da: 12, tempo: 18000, respiro: 2200, cede: 3, raggio: 22,
    giri: [
      { tira: 1, mob: [['guardia_portali', 2]] },
      { tira: 2, mob: [['guardia_portali', 2]] },
      { tira: 2, mob: [['volpe_lumi', 4]] },
      { tira: 3, mob: [['serpe_lago', 2]] },
      { tira: 3, mob: [['campana_errante', 2], ['guardia_portali', 1]] },
    ],
  },
};

export const INCONTRI_IDS = Object.keys(INCONTRI);
export const diMissione = Object.fromEntries(Object.entries(INCONTRI).map(([id, D]) => [D.mis, id]));

// I dati di un incontro per chi è di quel regno: nel mondo aperto aggiunge `qui`, il suo posto [x, z, verso].
const fatti = {};
export function datiDi(id, regno) { const D = INCONTRI[id]; return D.posti || D.posto ? (fatti[id + '|' + (D.posti ? regno : '')] ||= { ...D, qui: D.posto || D.posti[regno] || Object.values(D.posti)[0] }) : D; }
// Dov'è nel mondo un punto di un incontro (in metri dal centro della sua mappa, o dal suo posto nel mondo aperto); senza punto, dove comincia.
export function postoIncontro(D, x = D.x, z = D.z) {
  if (D.qui) { const [cx, cz, v] = D.qui, s = Math.sin(v), c = Math.cos(v); return { x: cx + x * c + z * s, z: cz + z * c - x * s }; }
  const m = MAPPE[D.mappa]; return { x: m.cx + x, z: m.cz + z };
}
// Il contrario: dov'è `p`, contando dal posto dell'incontro (z: quanto avanti, x: quanto di lato).
export function contando(D, p) { const [cx, cz, v] = D.qui, s = Math.sin(v), c = Math.cos(v), dx = p.x - cx, dz = p.z - cz; return { x: dx * c - dz * s, z: dx * s + dz * c }; }
// Il soldato `i` della fossa: tre righe da quattro, voltate verso chi arriva.
export function postoSoldato(D, i) { const [per, righe] = D.file, r = Math.floor(i / per); return postoIncontro(D, ((i % per) - (per - 1) / 2) * D.passo + (r % 2 ? 0.9 : 0), (r - (righe - 1) / 2) * D.passo + 2); }
// Dove si tocca per cominciare: accanto a chi aspetta (`dove`), se c'è qualcuno che aspetta.
export const doveSiTocca = (D) => postoIncontro(D, ...(D.dove || [D.x, D.z]));
// Le statue della fila: [x, z] nel mondo, da sinistra a destra guardandole in faccia.
export function postoFila(D, i) {
  const l = (i - (D.quanti - 1) / 2) * D.passo, c = postoIncontro(D);
  return { x: c.x + Math.cos(D.giro) * l, z: c.z - Math.sin(D.giro) * l };
}
// Il cespo di canne `i` dell'imboscata, e la canna `i` del giro `k` (nel client: Incontri.Conta e Incontri.Eco fanno gli stessi conti).
export function postoCespo(D, i) { const a = D.giro + i * Math.PI / 2, c = postoIncontro(D); return { x: c.x + Math.sin(a) * D.raggio, z: c.z + Math.cos(a) * D.raggio }; }
export function postoCanna(D, k, i) { const a = D.giro + k * 0.9 + i / D.canne * Math.PI * 2, c = postoIncontro(D, ...D.strada[k]); return { x: c.x + Math.sin(a) * D.raggio, z: c.z + Math.cos(a) * D.raggio }; }
// Quello che resta di una frase dopo `n` canne: le ultime parole.
export function eco(frase, n) { const p = frase.split(' '), q = Math.max(1, Math.ceil(p.length * (1 - 0.28 * n))); const r = p.slice(-q).join(' '); return n ? '…' + r[0].toLowerCase() + r.slice(1) : frase; }
// Una strada a tratti: quanto è lunga, e dove si è dopo `s` metri (con la direzione).
export function lungaStrada(S) { let l = 0; for (let i = 1; i < S.length; i++) l += Math.hypot(S[i][0] - S[i - 1][0], S[i][1] - S[i - 1][1]); return l; }
export function puntoStrada(S, s) {
  for (let i = 1; i < S.length; i++) {
    const [ax, az] = S[i - 1], [bx, bz] = S[i], l = Math.hypot(bx - ax, bz - az);
    if (s <= l || i === S.length - 1) { const k = Math.min(1, Math.max(0, s / l)); return { x: ax + (bx - ax) * k, z: az + (bz - az) * k, r: Math.atan2(bx - ax, bz - az) }; }
    s -= l;
  }
  return { x: S[0][0], z: S[0][1], r: 0 };
}

export const BUFFS_INCONTRI = {
  onore_duello: { name: 'Onore', glyph: '礼', dur: 60, stats: { dmgPct: [12, 0] }, desc: 'Hai aspettato il suo inchino: fai il 12% di danni in più.' },
  nel_laccio: { name: 'Nel Laccio', glyph: '鈴', dur: 5, debuff: true, vuln: [45, 0], desc: 'I campanelli la tengono: subisce il 45% di danni in più.' },
  scoperto: { name: 'Scoperto', glyph: '見', dur: 5, debuff: true, vuln: [45, 0], desc: 'Lo hai trovato prima che saltasse: subisce il 45% di danni in più.' },
  ginocchio: { name: 'In Ginocchio', glyph: '跪', dur: 8, debuff: true, vuln: [40, 0], desc: 'Aspetta che passi il re: subisce il 40% di danni in più.' },
};

const elite = (n) => [['ginseng_g', 0.8, 2, 4], ['essenza_celeste', 0.35 * n], ['frammento_obelisco', 0.5 * n, 1, 2]];
// Due che si incontrano solo qui. Le loro mosse sono quelle dei boss (server/altolivello.js: `mecc`), in piccolo.
export const MOBS_INCONTRI = {
  // i soldati della fossa: come gli altri d'argilla, ma dalla fronte al mento non c'è più niente
  soldato_senza_viso: {
    name: 'Soldato Senza Viso', lvl: 20, hp: 520, atk: 58, def: 22, exp: 175, speed: 4.2, aggro: 9, range: 2.5, aspd: 1700, model: 'terracotta', color: 0xb07a52, scale: 0.95, bott: 0.85, tael: [24, 48],
    drops: [['coccio_terracotta', 0.25], ['ginseng_g', 0.02], ['minerale_ferro', 0.04]],
  },
  capofila: {
    name: 'Il Capofila', lvl: 20, hp: 5200, atk: 82, def: 30, exp: 900, speed: 4.4, aggro: 0, range: 2.8, aspd: 1900, model: 'terracotta', color: 0x8a4a30, scale: 1.32, respawn: 0, tael: [200, 380],
    cast: { name: 'In Riga!', ms: 2000, mult: 2.2, cd: 11000, raggio: 5 },
    drops: [['ginseng_g', 0.6, 1, 2], ['coccio_terracotta', 1, 2, 4], ['minerale_ferro', 0.5], ['essenza_celeste', 0.08]] },
  tigre_cenere: {
    name: 'La Tigre Senza Impronte', lvl: 22, hp: 7200, atk: 96, def: 32, exp: 1300, speed: 6.8, aggro: 0, range: 2.7, aspd: 1450, model: 'tiger', color: 0xd4d6dc, scale: 1.3, respawn: 0, tael: [260, 460],
    drops: [['ginseng_g', 0.7, 1, 3], ['minerale_ferro', 0.5], ['frammento_obelisco', 0.12], ['essenza_celeste', 0.1]] },
  il_quattro: {
    name: 'Il Quattro', lvl: 32, hp: 26000, atk: 235, def: 36, exp: 3200, speed: 6.4, aggro: 0, range: 2.3, aspd: 1250, model: 'bandit', color: 0x2f4a32, scale: 1.12, respawn: 0, tael: [500, 900],
    drops: [['ginseng_g', 0.8, 2, 3], ['frammento_obelisco', 0.4], ['essenza_celeste', 0.2], ['tomo_tecnica', 0.15]] },
  passo_indietro: {
    name: "Colui che Cammina all'Indietro", lvl: 52, hp: 46000, atk: 640, def: 54, exp: 9000, speed: 5.6, aggro: 14, range: 2.6, aspd: 1500, model: 'bandit', color: 0x2c2430, scale: 1.2, respawn: 0, tael: [1500, 2400], drops: elite(1),
    mecc: {
      fasi: [{ sotto: 1, nome: 'Alle spalle' }, { sotto: 0.45, nome: 'Tre paia di orme', dice: 'Le orme si dividono in tre.' }],
      lanci: [{ name: 'Alle Tue Spalle', ms: 1900, mult: 2.6, cd: 12000, post: 0.25 }],
      salto: { name: 'Voltati', come: 'miraggio', ogni: 9000, ms: 1300, raggio: 3.4, mult: 2.2, lungo: 9, finti: 2 },
      furiaS: 300,
    } },
  secondo_trono: {
    name: 'Il Secondo', lvl: 54, hp: 90000, atk: 600, def: 62, exp: 15000, speed: 5.0, aggro: 0, range: 3.0, aspd: 1600, model: 'bandit', color: 0x1e1c24, scale: 1.28, respawn: 0, tael: [3000, 4600], drops: elite(1.6),
    mecc: {
      fasi: [{ sotto: 1, nome: "L'inchino" }, { sotto: 0.55, nome: 'Un passo indietro', dice: 'Il Secondo rinfodera la spada: guardagli le mani, non la faccia.' }, { sotto: 0.2, nome: 'Il resto', dice: 'Il Secondo vuole risparmiarti il resto.', furia: { atk: 1.2, aspd: 0.8 } }],
      lanci: [{ name: 'Il Colpo di Grazia', ms: 2100, mult: 3.4, cd: 15000, post: 0.3 }],
      salto: { name: 'Il Passo del Secondo', come: 'carica', ogni: 8500, ms: 1150, raggio: 2.6, mult: 2.5, lungo: 14 },
      furiaS: 240,
    } },
};
