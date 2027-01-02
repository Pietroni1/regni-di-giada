// Il Guardaroba: l'aspetto di chi gioca, separato dai numeri di quello che indossa (note/guardaroba.md). Solo dati e regole pure: il server è server/guardaroba.js,
// la figura la veste godot/script/guardaroba.gd.
//
// L'aspetto scelto sta nel personaggio (ch.gua.ap) e viaggia così com'è nelle info (`gr`). Quello che non c'è è come l'equipaggiamento:
//   { z: { e: 'lama3', s: 'ombra4', m: '-' },     i nove pezzi: classe e grado, l'id di un copricapo unico, o «-» se non si vede
//     a: { sword: 'sword2', bow: 'arco_pennello' },   l'aspetto dell'arma, tipo per tipo
//     t: { dr: 'giada', pi: 'fumo' },              le tinte, materia per materia
//     ba: 'sangue', bc: '-',                       il bagliore dell'arma e quello ai piedi (potenziamento): un altro, o niente
//     co: 'ombra',                                 la corona che si accende sul copricapo potenziato: quella di un'altra classe, o niente
//     au: 'corvi', ac: 'viola',                    l'aura: un'altra forma, niente («-»), un altro colore
//     dr: 0 }                                      il drago del 65 che non si vede
//
// Quello che si può scegliere si trova, e vale per tutti i personaggi dell'account. Ogni cosa ha una chiave:
//   c:lama3 corazza (spalle, petto, braccia, fianchi, gambe, stivali, mantello, dorso) · e:lama3 copricapo · s:lama3 stivali · a:sword3 arma · u:volto_omote pezzo unico
//   t:giada tinta · n:corvi forma dell'aura · g:sangue bagliore
import { ITEMS, CLASSES } from './data.js';
import { TINTE } from './mestieri.js';
import { OGGETTI_UNICI } from './unici.js';

export const NIENTE = '-';
// La lettera è quella di godot/dati/zone_armature.json. `mai`: non si può togliere.
export const PEZZI = {
  e: { nome: 'Copricapo', quale: 'il copricapo' }, s: { nome: 'Spalle', quale: 'le spalle' }, p: { nome: 'Petto', quale: 'il petto', mai: true }, d: { nome: 'Dorso', quale: 'quello che sporge dietro le spalle' },
  m: { nome: 'Mantello', quale: 'il mantello' }, b: { nome: 'Braccia', quale: 'i bracciali' }, v: { nome: 'Fianchi', quale: 'cintura e falde' }, g: { nome: 'Gambe', quale: 'gli schinieri' },
  i: { nome: 'Stivali', quale: 'gli stivali', mai: true },
};
export const PEZZI_IDS = Object.keys(PEZZI);
// Le materie che si tingono, e le parti dei modelli a cui va il colore (personaggio.gd; di quanto si scostano: Guardaroba.SCURA).
export const MATERIE = {
  st: { nome: 'Stoffe', parti: ['stoffa', 'stoffa2'] }, dr: { nome: 'Drappi e mantello', parti: ['regno', 'fascia'] }, pi: { nome: 'Piastre', parti: ['piastre', 'lamelle', 'acciaio'] },
  or: { nome: 'Orli e borchie', parti: ['bordo'] }, cu: { nome: 'Cuoio', parti: ['cuoio', 'cuoio2', 'suola'] }, os: { nome: 'Ossa', parti: ['osso'] }, ge: { nome: 'Occhi e pietre', parti: ['gemma'] },
};
export const MATERIE_IDS = Object.keys(MATERIE);

// ------------------------------------------------------------------ i colori
// `da`: come si trova. Niente: ce l'ha chiunque. I colori nuovi in coda.
const libero = (nome, c) => ({ nome, c }), raro = (nome, c, da) => ({ nome, c, da });
export const COLORI = {
  fumo: libero('Fumo', 0x1e1c1c), cenere: libero('Cenere', 0x5c5853), terra: libero('Terra', 0x4a3220), sabbia: libero('Sabbia', 0x947a50),
  ruggine: libero('Ruggine', 0x7c3c1e), muschio: libero('Muschio', 0x4a5228), ferro: libero('Ferro', 0x565c64), bronzo: libero('Bronzo', 0x80602e),
  ...Object.fromEntries(Object.entries(TINTE).map(([k, [nome, c]]) => [k, { nome, c, da: { tinta: k } }])),
  magma: raro('Magma', 0xb8481a, { pezzo: 'corazza_colosso' }), canna: raro('Canna Viva', 0x6c8636, { pezzo: 'veste_canne' }), miraggio: raro('Miraggio', 0xb8806a, { pezzo: 'manto_miraggio' }),
  porpora: raro('Porpora dei Re', 0x561a46, { pezzo: 'corazza_giuramento' }), specchio: raro('Specchio', 0x9cb2c2, { pezzo: 'veste_specchio' }),
  sangue: raro('Sangue', 0x5e0a0c, { titoli: ['capocomico', 'fuori_margine', 'silenzio'], come: 'Vinci uno scontro coi tre Esattori in Firma di Sangue' }),
  inchiostro: raro('Inchiostro', 0x0c1018, { titoli: ['proprio_pugno', 'mano_ferma', 'ha_detto_no', 'garante'], come: 'Arriva in fondo alla storia, e rispondi a Tegata' }),
  oro: raro('Oro Vecchio', 0xc09a3c, { liv: 65, come: 'Porta un personaggio al livello 65' }),
};
// I colori del fuoco delle auree: accesi, perciò una tabella loro. Ce li hanno tutti.
export const FUOCHI = {
  brace: { nome: 'Brace', c: 0xff7019 }, sangue: { nome: 'Sangue', c: 0xff1a0d }, oro: { nome: 'Oro', c: 0xffb838 }, ossa: { nome: 'Ossa', c: 0x4da838 },
  giada: { nome: 'Giada', c: 0x29b880 }, viola: { nome: 'Viola', c: 0x8538a8 }, gelo: { nome: 'Gelo', c: 0x599ef2 }, luna: { nome: 'Luna', c: 0xccdbff },
};

// ------------------------------------------------------------------ auree e bagliori
export const AUREE = {
  guerra: { nome: 'Le spade dei caduti', cls: 'lama' }, ombra: { nome: 'Le lame basse', cls: 'ombra' }, corvi: { nome: 'I corvi', cls: 'mietitore' }, anime: { nome: 'I teschi', cls: 'negromante' },
  maschere: { nome: 'Le maschere', da: { titoli: ['senza_volto'], come: 'Batti Omote sul Palco dei Volti' } },
  fogli: { nome: 'Le pagine', da: { titoli: ['senza_nome'], come: "Batti Nanashi sull'Isola dei Nomi" } },
  campane: { nome: 'Le campane', da: { titoli: ['ultima_parola'], come: 'Batti Kotoba sulla Riva della Parola' } },
  catene: { nome: 'La catena', da: { titoli: ['capocomico', 'fuori_margine', 'silenzio'], come: 'Vinci uno scontro coi tre Esattori in Firma di Sangue' } },
  lanterne: { nome: 'Le lanterne spente', da: { titoli: ['custode_sigillo', 'signore_prove'], come: 'Finisci in tempo una Prova +8' } },
  loto: { nome: 'Il loto nero', da: { titoli: ['lama_arena', 'loto_cremisi'], come: "Abbatti 25 avversari nell'Arena" } },
};
// I nomi sono quelli di Equip.TEMI nel client.
export const BAGLIORI = {
  fulmine: { nome: 'Fulmine', cls: 'lama' }, ombra: { nome: 'Veleno', cls: 'ombra' }, sangue: { nome: 'Sangue', cls: 'mietitore' }, ossa: { nome: 'Fuochi fatui', cls: 'negromante' },
  fiamma: { nome: 'Fiamma' }, astrale: { nome: 'Stelle' }, brace: { nome: 'Brace', da: { unico: true, come: 'Trova un pezzo unico dei tre Esattori' } },
};

// Quello che si accende sul copricapo dal +7 (elmi.gd), una per classe. Ce l'ha chi ha un copricapo di quella classe.
export const CORONE = { lama: 'I tamburi del tuono', ombra: "L'eclissi", mietitore: 'Le falci', negromante: 'Le anime' };

// ------------------------------------------------------------------ quando si hanno
export const LIV_GRADO = [1, 1, 10, 20, 30];                         // a che livello si comincia a portare ogni grado
export const LIV_AURA = 8;
export const ARMI_DI = Object.fromEntries(Object.keys(CLASSES).map((c) => [c, CLASSES[c].weapons]));
// Chi non ha un personaggio di quella classe può farsi cucire i suoi pezzi: tael per grado. Auree e bagliori di un'altra classe, a parte.
export const PREZZI = { grado: [0, 3000, 12000, 40000, 100000], aura: 60000, bagliore: 30000 };
export const POSTI_COMPLETI = 6;
export const NOME_MAX = 18;

const GRADI_NOME = ['senza corazza', 'di primo grado', 'di secondo grado', 'di terzo grado', 'di quarto grado'];
const classeGrado = (v) => { const m = /^([a-z]+)([0-4])$/.exec(v); return m && Object.hasOwn(CLASSES, m[1]) ? [m[1], +m[2]] : null; };
const TIPI_ARMA = new Set(Object.values(ARMI_DI).flat());
const armaGrado = (v) => { const m = /^([a-z]+)([1-4])$/.exec(v); return m && TIPI_ARMA.has(m[1]) ? [m[1], +m[2]] : null; };
const diArma = (wt) => Object.values(ITEMS).find((i) => i.type === 'weapon' && i.wt === wt);

// Che chiavi dà a un account un personaggio di quella classe, a quel livello.
export function dalLivello(cls, lvl) {
  const out = [];
  for (let g = 1; g <= 4; g++) if (lvl >= LIV_GRADO[g]) out.push(`c:${cls}${g}`, `e:${cls}${g}`, ...ARMI_DI[cls].map((w) => `a:${w}${g}`));
  if (lvl >= LIV_AURA) for (const [k, A] of Object.entries(AUREE)) if (A.cls === cls) out.push('n:' + k);
  for (const [k, B] of Object.entries(BAGLIORI)) if (B.cls === cls) out.push('g:' + k);
  for (const [k, C] of Object.entries(COLORI)) if (C.da && C.da.liv && lvl >= C.da.liv) out.push('t:' + k);
  return out;
}
// Che chiavi dà avere un oggetto (in borsa, addosso, in deposito).
const DA_PEZZO = Object.fromEntries(Object.entries(COLORI).filter(([, C]) => C.da && C.da.pezzo).map(([k, C]) => [C.da.pezzo, 't:' + k]));
export function daOggetto(id, cls) {
  const it = ITEMS[id];
  if (!it) return [];
  if (it.unico) return ['u:' + id, 'g:brace'];
  const g = Math.max(1, Math.min(4, it.tier || 1));
  if (it.type === 'body') return [`c:${cls}${g}`, ...(DA_PEZZO[id] ? [DA_PEZZO[id]] : [])];
  if (it.type === 'head') return [`e:${cls}${g}`];
  if (it.type === 'feet') return [`s:${cls}${g}`];
  if (it.type === 'weapon') return [`a:${it.wt}${g}`];
  return [];
}
const daTitoli = (T) => Object.entries(T).filter(([, v]) => v.da && v.da.titoli);
export function dalTitolo(titolo) {
  return [...daTitoli(COLORI).filter(([, v]) => v.da.titoli.includes(titolo)).map(([k]) => 't:' + k), ...daTitoli(AUREE).filter(([, v]) => v.da.titoli.includes(titolo)).map(([k]) => 'n:' + k)];
}

// Una voce: che cos'è, se è di tutti, quanto costa farsela fare (0: non si compra) e come si trova. Nulla se la chiave non esiste.
export function voce(k) {
  const [t, v] = [String(k).slice(0, 2), String(k).slice(2)];
  if (t === 'c:' || t === 'e:' || t === 's:') {
    const q = classeGrado(v);
    if (!q || (t !== 'c:' && !q[1])) return null;
    const di = CLASSES[q[0]].name, che = { 'c:': 'Armatura', 'e:': 'Copricapo', 's:': 'Stivali' }[t];
    return { nome: `${che} ${GRADI_NOME[q[1]]} (${di})`, libera: q[1] === 0, prezzo: PREZZI.grado[q[1]], come: `Con un personaggio ${di} di livello ${LIV_GRADO[q[1]]}` };
  }
  if (t === 'a:') { const q = armaGrado(v); return q && diArma(q[0]) ? { nome: `Arma ${GRADI_NOME[q[1]]}`, prezzo: 0, come: `Al livello ${LIV_GRADO[q[1]]}` } : null; }
  if (t === 'u:') return Object.hasOwn(OGGETTI_UNICI, v) ? { nome: ITEMS[v].name, prezzo: 0, come: `Trova ${ITEMS[v].name}` } : null;
  const T = { 't:': COLORI, 'n:': AUREE, 'g:': BAGLIORI }[t];
  if (!T || !Object.hasOwn(T, v)) return null;
  const V = T[v], da = V.da || {};
  const come = V.cls ? `Con un personaggio ${CLASSES[V.cls].name}${t === 'n:' ? ` di livello ${LIV_AURA}` : ''}` : da.tinta ? `Usa una Tinta ${V.nome} (la fanno i Conciatori, e si vende al mercato)` : da.pezzo ? `Trova ${ITEMS[da.pezzo].name}` : da.come || '';
  return { nome: { 't:': `Tinta ${V.nome}`, 'n:': `Aura: ${V.nome}`, 'g:': `Bagliore: ${V.nome}` }[t], libera: !V.cls && !V.da, prezzo: V.cls ? (t === 'n:' ? PREZZI.aura : PREZZI.bagliore) : 0, come };
}
// Tutte le voci che si possono avere, come le legge il client: { chiave: { nome, libera, prezzo, come } }.
export function voci() {
  const k = [...Object.keys(CLASSES).flatMap((c) => [0, 1, 2, 3, 4].flatMap((g) => (g ? [`c:${c}${g}`, `e:${c}${g}`, `s:${c}${g}`] : [`c:${c}0`]))), ...[...TIPI_ARMA].flatMap((w) => [1, 2, 3, 4].map((g) => `a:${w}${g}`)),
    ...Object.keys(OGGETTI_UNICI).map((i) => 'u:' + i), ...Object.keys(COLORI).map((i) => 't:' + i), ...Object.keys(AUREE).map((i) => 'n:' + i), ...Object.keys(BAGLIORI).map((i) => 'g:' + i)];
  return Object.fromEntries(k.map((i) => [i, voce(i)]));
}
export const ha = (ho, k) => ho.has(k) || (voce(k) || {}).libera === true;

// ------------------------------------------------------------------ quello che arriva da fuori
// Ripulisce un aspetto: resta solo quello che esiste. Torna { ap, serve }: serve = le chiavi che bisogna avere, ognuna con le sue alternative.
export function pulisci(x) {
  const ap = {}, serve = [], o = (v) => (v && typeof v === 'object' && !Array.isArray(v) ? v : {});
  const z = {}, a = {}, t = {};
  for (const [k, v] of Object.entries(o(x).z || {})) {
    if (!Object.hasOwn(PEZZI, k) || typeof v !== 'string') continue;
    if (v === NIENTE) { if (!PEZZI[k].mai) z[k] = v; continue; }
    if (k === 'e' && Object.hasOwn(OGGETTI_UNICI, v) && OGGETTI_UNICI[v].type === 'head') { z[k] = v; serve.push(['u:' + v]); continue; }
    const q = classeGrado(v);
    if (!q || (k === 'e' && !q[1])) continue;
    z[k] = v; serve.push(k === 'e' ? ['e:' + v] : k === 'i' ? ['c:' + v, 's:' + v] : ['c:' + v]);
  }
  for (const [k, v] of Object.entries(o(x).a || {})) {
    if (!TIPI_ARMA.has(k) || typeof v !== 'string') continue;
    if (Object.hasOwn(OGGETTI_UNICI, v) && OGGETTI_UNICI[v].wt === k) { a[k] = v; serve.push(['u:' + v]); } else if (armaGrado(v) && armaGrado(v)[0] === k) { a[k] = v; serve.push(['a:' + v]); }
  }
  for (const [k, v] of Object.entries(o(x).t || {})) if (Object.hasOwn(MATERIE, k) && typeof v === 'string' && Object.hasOwn(COLORI, v)) { t[k] = v; serve.push(['t:' + v]); }
  if (Object.keys(z).length) ap.z = z;
  if (Object.keys(a).length) ap.a = a;
  if (Object.keys(t).length) ap.t = t;
  for (const k of ['ba', 'bc']) { const v = o(x)[k]; if (v === NIENTE) ap[k] = v; else if (typeof v === 'string' && Object.hasOwn(BAGLIORI, v)) { ap[k] = v; serve.push(['g:' + v]); } }
  const co = o(x).co;
  if (co === NIENTE) ap.co = co; else if (typeof co === 'string' && Object.hasOwn(CORONE, co)) { ap.co = co; serve.push([1, 2, 3, 4].map((g) => `e:${co}${g}`)); }
  const au = o(x).au;
  if (au === NIENTE) ap.au = au; else if (typeof au === 'string' && Object.hasOwn(AUREE, au)) { ap.au = au; serve.push(['n:' + au]); }
  if (typeof o(x).ac === 'string' && Object.hasOwn(FUOCHI, x.ac)) ap.ac = x.ac;
  if (o(x).dr === 0) ap.dr = 0;
  return { ap, serve };
}
