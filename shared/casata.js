// La casata: un nome in tanti. Nel mondo degli Esattori un nome si può portare via a chiunque l'abbia firmato da solo; questo no, perché è di più persone insieme.
// Nessun import: lo importa data.js (che aggiunge il PNG alle NPC_ROLES). La logica è in server/casata.js, la finestra in godot/script/finestra_casata.gd, gli stemmi in godot/script/stemma.gd
// (tavola dipinta da tools/godot/stemmi.py), la nota in note/casata.md.

export const NPC_CASATA = { registro: { name: 'Vecchia Ume', title: 'Registro delle Casate' } };

export const CASATA = {
  liv: 15, tael: 15000,                         // per fondarla (dalla Vecchia Ume, davanti alla sala grande)
  max: 30,                                      // quanti si può essere
  nome: [3, 20], bacheca: 160,
  stemma: 5000,                                 // rifare lo stemma
  adunata: { ms: 40000, ogni: 10 * 60000 },     // per quanto resta piantato lo stendardo, e ogni quanto se ne pianta uno
  registro: 60,                                 // righe del registro del forziere
  attivi: 14 * 86400000,                        // chi si è visto in questi giorni conta per la misura degli impegni
};

// Che cosa può fare ognuno. `capo` è uno solo.
export const RUOLI_CASATA = {
  capo: { nome: 'Capo', grado: 2, puo: ['invita', 'manda', 'ruoli', 'bacheca', 'cassa', 'stemma', 'aduna', 'chiavi'] },
  anziano: { nome: 'Anziano', grado: 1, puo: ['invita', 'manda', 'bacheca', 'cassa', 'aduna'] },
  membro: { nome: 'Membro', grado: 0, puo: ['aduna'] },
};

// Lo stemma: [figura, scudo, tinta del campo, tinta della figura]. Sono indici, e stanno nei salvataggi: si aggiunge IN CODA. L'ordine è quello della tavola (tools/godot/stemmi.py).
export const FIGURE_STEMMA = ['Onde', 'Gru', 'Carpa', 'Monte', 'Luna', 'Fiamma', 'Loto', 'Lanterna', 'Corvo', 'Volpe', 'Artigli', 'Serpe', 'Campana', 'Maschera', 'Spade', 'Ventagli',
  'Teschio', 'Bambù', 'Nodo', 'Occhio', 'Tuono', 'Ciliegio', 'Frecce', 'Lupo'];
export const SCUDI_STEMMA = ['Tondo', 'Anello', 'Losanga', 'Guscio', 'Quadro', 'Fiore', 'Scudo', 'Sole'];
export const TINTE_STEMMA = [
  ['Inchiostro', '#17141a'], ['Osso', '#e9dfc6'], ['Lacca', '#a3201c'], ['Vermiglio', '#d9502a'], ['Oro', '#d9a63c'], ['Giada', '#3f9a72'], ['Pino', '#23503d'], ['Notte', '#22305c'],
  ['Brina', '#8fb9cf'], ['Glicine', '#6e4a92'], ['Ciliegio', '#d78aa0'], ['Ferro', '#6d7480'], ['Cuoio', '#6b4327'], ['Neve', '#f6f4ee'],
];
export const stemmaValido = (s) => Array.isArray(s) && s.length === 4 && s.every(Number.isInteger) && s[0] >= 0 && s[0] < FIGURE_STEMMA.length && s[1] >= 0 && s[1] < SCUDI_STEMMA.length
  && s[2] >= 0 && s[2] < TINTE_STEMMA.length && s[3] >= 0 && s[3] < TINTE_STEMMA.length && s[2] !== s[3];

// I gradi: onori che servono in tutto, caselle del forziere, esperienza in più (in %) quando si combatte accanto a un altro della casata, e che cosa si guadagna, in una riga.
export const GRADI_CASATA = [
  { onori: 0, forziere: 16, esp: 0, dice: 'Un nome, uno stemma, un forziere in comune, e lo stendardo che chiama gli altri.' },
  { onori: 120, forziere: 16, esp: 0, dice: 'In sella si porta il vessillo della casata.' },
  { onori: 350, forziere: 24, esp: 0, dice: 'Il forziere si allarga.' },
  { onori: 800, forziere: 24, esp: 4, dice: 'Accanto a uno della casata si impara di più: esperienza +4%.' },
  { onori: 1500, forziere: 32, esp: 4, dice: 'Uno stendardo in più davanti alla sala, e il forziere si allarga.' },
  { onori: 2600, forziere: 32, esp: 7, dice: 'Accanto a uno della casata: esperienza +7%.' },
  { onori: 4200, forziere: 40, esp: 7, dice: 'Al mercato la casata paga metà gabella.' },
  { onori: 6400, forziere: 40, esp: 10, dice: 'Accanto a uno della casata: esperienza +10%.' },
  { onori: 9200, forziere: 48, esp: 10, dice: 'Il forziere arriva a quarantotto caselle.' },
  { onori: 13000, forziere: 48, esp: 12, dice: 'Gli stendardi hanno la frangia d\'oro, e Ume smette di chiedere come si scrive il nome.' },
];
export const gradoCasata = (onori) => { let g = 0; while (g + 1 < GRADI_CASATA.length && onori >= GRADI_CASATA[g + 1].onori) g++; return g + 1; };          // da 1 a 10
export const VESSILLO_SELLA = 2, META_GABELLA = 7, FRANGIA_ORO = 10;          // da che grado

// Gli onori: quanto vale una cosa fatta, e quanto di più se la si fa insieme (uno solo 1, in due 2,5, in cinque 7).
export const ONORI = { prova: (kl) => 6 + kl, boss: 20, esattore: 50, obelisco: 3, impegno: 120, tutti: 150 };
export const insieme = (n) => Math.max(1, 1.5 * n - 0.5);

// Gli impegni della settimana: tre a testa per ogni casata, a misura di quanti si vedono davvero (`g`: da 1 a 8). `liv`: il livello che serve a chi è più avanti; `min`: in quanti bisogna essere.
export const IMPEGNI = {
  prove: { t: 'Finite in tempo {n} Prove del Sigillo', q: (g) => 2 + g, liv: 20 },
  insieme: { t: 'Finite {n} Prove in almeno due della casata', q: (g) => 1 + Math.ceil(g / 2), liv: 20, min: 2 },
  boss: { t: 'Abbattete {n} boss del mondo', q: (g) => 1 + Math.floor(g / 2), liv: 28 },
  esattore: { t: 'Chiudete il conto con un Esattore', q: () => 1, liv: 30 },
  obelischi: { t: 'Spezzate {n} obelischi', q: (g) => 4 + 3 * g, liv: 1 },
  caccia: { t: 'Abbattete {n} nemici', q: (g) => 150 + 100 * g, liv: 1 },
  adunata: { t: 'Rispondete {n} volte allo stendardo', q: (g) => 1 + g, liv: 1, min: 2 },
  sigillo: { t: 'Finite in tempo una Prova a +{n} o più', q: (g) => 4 + g, liv: 25, alto: true },          // conta il più alto, non quanti
  raccolta: { t: 'Raccogliete {n} fra erbe, metalli, cristalli e cuoi', q: (g) => 30 + 30 * g, liv: 5 },          // coi mestieri (server/mestieri.js)
};
// Tre impegni diversi dal numero della settimana e della casata: gli stessi per tutti i suoi, e non cambiano a guardarli.
export function impegniDi(settimana, id, g, liv, scelta = Object.keys(IMPEGNI)) {
  const buoni = scelta.filter((k) => IMPEGNI[k].liv <= liv && (IMPEGNI[k].min || 1) <= g), out = [];
  let s = (settimana * 7919 + id * 104729 + 12345) >>> 0;
  while (out.length < 3 && buoni.length) { s = (Math.imul(s, 1103515245) + 12345) >>> 0; out.push(buoni.splice((s >>> 8) % buoni.length, 1)[0]); }
  return out.map((k) => ({ k, n: IMPEGNI[k].q(g), v: 0 }));
}
// Che cosa mette Ume nel forziere per ogni impegno finito, e quando sono finiti tutti e tre.
export const PREMI_IMPEGNI = {
  uno: { tael: 8000, oggetti: [['minerale_ferro', 6], ['frammento_obelisco', 1]] },
  tutti: { tael: 25000, oggetti: [['essenza_celeste', 4], ['sigillo_fabbro', 2], ['pergamena_mutamento', 2]] },
};
