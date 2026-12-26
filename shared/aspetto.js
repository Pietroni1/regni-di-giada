// Aspetto del personaggio scelto da chi gioca: capigliatura e sua tinta, carnagione, occhi, barba, segni del volto,
// trucco e lineamenti. Le stesse tabelle servono al server (che controlla quello che arriva) e al client Godot (che ne
// fa i pulsanti della creazione e colora la figura): si esportano con `npm run godot:dati`.
// Nessun import: lo leggono data.js, il server e tools/godot/esporta.mjs.
//
// Nel database e nei messaggi l'aspetto è un oggetto piccolo, `asp`:
//   { cap: 'coda', tin: 0, pel: 3, occ: 1, bar: 0, seg: 0, sti: 0, tru: 0, vis: [12 numeri da -10 a 10] }
// I colori sono la posizione nella tabella: quelli nuovi si aggiungono IN CODA, mai in mezzo.
// Chi non ce l'ha (personaggi creati prima) resta con la capigliatura e i colori della sua classe.

// capigliature: `sessi` = su quali corpi stanno; `testa` = nome che usa Personaggio.metti_testa nel client
export const CAPELLI = [
  { id: 'caschetto', nome: 'Caschetto', sessi: 'f', testa: 'long' },
  { id: 'corti', nome: 'Ciuffo corto', sessi: 'mf', testa: 'short' },
  { id: 'chioma', nome: 'Chioma sciolta', sessi: 'mf', testa: 'chioma' },
  { id: 'coda', nome: 'Coda alta', sessi: 'mf', testa: 'coda' },
  { id: 'nodo', nome: 'Nodo del viandante', sessi: 'mf', testa: 'nodo' },
  { id: 'treccia', nome: 'Treccia', sessi: 'mf', testa: 'treccia' },
  { id: 'crocchia', nome: 'Crocchie', sessi: 'f', testa: 'topknot' },
  { id: 'rasati', nome: 'Rasati', sessi: 'mf', testa: 'hood' },
  { id: 'calvo', nome: 'Testa nuda', sessi: 'm', testa: 'bald' },
];

export const TINTE_CAPELLI = [
  { nome: 'Nero corvino', c: 0x17130f }, { nome: 'Castano scuro', c: 0x33211a }, { nome: 'Castano', c: 0x5c3822 },
  { nome: 'Rame', c: 0x8f3f1c }, { nome: 'Rosso fuoco', c: 0xa82a16 }, { nome: 'Biondo scuro', c: 0x94703a },
  { nome: 'Biondo chiaro', c: 0xd1ad68 }, { nome: 'Cenere', c: 0x7c7a7d }, { nome: 'Neve', c: 0xe2ded6 },
  { nome: 'Notte', c: 0x1d2b58 }, { nome: 'Glicine', c: 0x5a3080 }, { nome: 'Giada', c: 0x1e6d58 },
  { nome: 'Pesco', c: 0xc4668a },
];

// carnagioni (il client ricolora la pelle dipinta tenendone le sfumature: incarnato.gdshader)
export const PELLI = [
  { nome: 'Porcellana', c: 0xf0d2bf }, { nome: 'Avorio', c: 0xe5bd9c }, { nome: 'Pesca', c: 0xd8a17a },
  { nome: 'Dorata', c: 0xc88f60 }, { nome: 'Ambra', c: 0xaa7044 }, { nome: 'Bronzo', c: 0x855230 },
  { nome: 'Terra bruna', c: 0x633b26 }, { nome: 'Ebano', c: 0x3f271c },
];

export const OCCHI = [
  { nome: 'Castani', c: 0x5a3417 }, { nome: 'Nocciola', c: 0x94692b }, { nome: 'Verdi', c: 0x4c8a3c },
  { nome: 'Giada', c: 0x23a886 }, { nome: 'Azzurri', c: 0x4a9ad8 }, { nome: 'Grigi', c: 0x8b98a6 },
  { nome: 'Ambra', c: 0xe0962a }, { nome: 'Viola', c: 0x8a55d0 }, { nome: 'Cremisi', c: 0xc22a26 },
];

export const BARBE = ['Nessuna', 'Ombra di barba', 'Baffi', 'Pizzetto', 'Piena', 'Da eremita'];

// segni del volto: `tinta: false` = non prende il colore scelto (le cicatrici sono di pelle)
export const SEGNI = [
  { nome: 'Nessuno' }, { nome: "Cicatrice sull'occhio", tinta: false }, { nome: 'Cicatrice sulla guancia', tinta: false },
  { nome: 'Strisce di guerra', tinta: true }, { nome: 'Fascia dipinta', tinta: true }, { nome: 'Lacrime', tinta: true },
  { nome: 'Falce di luna', tinta: true }, { nome: 'Fiamma', tinta: true }, { nome: 'Mezza maschera', tinta: true },
];
export const TINTE_SEGNI = [
  { nome: 'Cinabro', c: 0xb3231b }, { nome: 'Inchiostro', c: 0x15131a }, { nome: 'Gesso', c: 0xe9e4da },
  { nome: 'Oro', c: 0xd9a23a }, { nome: 'Giada', c: 0x2aa67f }, { nome: 'Lapislazzuli', c: 0x2f5fc0 },
  { nome: 'Glicine', c: 0x7d46b8 },
];

// trucco: colore di labbra e palpebre e quanto si vede (0-1)
export const TRUCCHI = [
  { nome: 'Nessuno' },
  { nome: 'Acqua di rose', labbra: 0xb8505a, occhi: 0x7a4038, l: 0.5, o: 0.35 },
  { nome: 'Cinabro', labbra: 0xb01c20, occhi: 0xb02a1c, l: 0.85, o: 0.7 },
  { nome: 'Notte', labbra: 0x4a1830, occhi: 0x15101c, l: 0.8, o: 0.9 },
  { nome: 'Giada', labbra: 0x9a4a50, occhi: 0x1f8a6a, l: 0.5, o: 0.75 },
  { nome: 'Oro', labbra: 0xa04a30, occhi: 0xd09a30, l: 0.55, o: 0.75 },
];

// lineamenti: ognuno è una chiave di forma del corpo (tools/blender/volti.py), da -10 a +10
export const LINEAMENTI = [
  { id: 'mascella', nome: 'Mascella', meno: 'stretta', piu: 'larga' },
  { id: 'mento', nome: 'Mento', meno: 'corto', piu: 'pronunciato' },
  { id: 'zigomi', nome: 'Zigomi', meno: 'morbidi', piu: 'alti' },
  { id: 'guance', nome: 'Guance', meno: 'scavate', piu: 'piene' },
  { id: 'naso', nome: 'Naso', meno: 'sottile', piu: 'largo' },
  { id: 'punta', nome: 'Punta del naso', meno: "all'insù", piu: 'lunga' },
  { id: 'gobba', nome: 'Dorso del naso', meno: 'incavato', piu: 'aquilino' },
  { id: 'labbra', nome: 'Labbra', meno: 'sottili', piu: 'carnose' },
  { id: 'bocca', nome: 'Bocca', meno: 'piccola', piu: 'larga' },
  { id: 'occhi', nome: 'Occhi', meno: 'socchiusi', piu: 'grandi' },
  { id: 'taglio', nome: 'Taglio degli occhi', meno: "all'ingiù", piu: "all'insù" },
  { id: 'arcata', nome: 'Sopracciglia', meno: 'basse', piu: 'alte' },
];

// volti già pronti (stesso ordine di LINEAMENTI): si sceglie uno e poi si ritocca
//            masc ment zigo guan naso punt gobb labb bocc occh tagl arca
export const VOLTI = {
  m: [
    { nome: 'Leale', vis: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
    { nome: 'Fiero', vis: [8, 7, 5, -6, 2, 2, 5, -3, 2, -4, 2, -8] },
    { nome: 'Affilato', vis: [-9, 5, 9, -9, -7, 2, 2, -4, -4, -1, 9, 1] },
    { nome: 'Gioviale', vis: [5, -6, -4, 9, 7, -5, -4, 4, 8, 8, -5, 6] },
    { nome: 'Regale', vis: [-2, 4, 8, -3, -4, 3, 6, 2, -1, 2, 5, 7] },
    { nome: 'Selvaggio', vis: [10, 6, 3, 2, 9, -1, -6, 6, 8, -8, 4, -9] },
  ],
  f: [
    { nome: 'Serena', vis: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
    { nome: 'Fiera', vis: [5, 4, 8, -7, 0, 1, 2, 2, 3, -3, 8, -5] },
    { nome: 'Delicata', vis: [-9, -6, -2, 3, -7, -4, -3, 3, -6, 9, 0, 7] },
    { nome: 'Volpe', vis: [-8, 3, 9, -5, -6, 0, -2, 4, -2, 0, 10, 2] },
    { nome: 'Regina', vis: [-2, 2, 8, -4, -4, 1, 1, 7, 2, 4, 5, 8] },
    { nome: 'Ribelle', vis: [7, -4, 2, 5, 4, -7, -6, 9, 8, 5, -5, -4] },
  ],
};

// l'aspetto da cui si parte nella creazione, per classe e sesso
export const ASPETTO_CLASSE = {
  lama: { m: { cap: 'nodo', tin: 1, pel: 3, occ: 0, bar: 1, vis: 1 }, f: { cap: 'coda', tin: 3, pel: 2, occ: 2, tru: 1, vis: 1 } },
  ombra: { m: { cap: 'corti', tin: 0, pel: 2, occ: 5, vis: 2 }, f: { cap: 'caschetto', tin: 0, pel: 1, occ: 7, tru: 3, vis: 3 } },
  mietitore: { m: { cap: 'nodo', tin: 0, pel: 1, occ: 5, bar: 2, vis: 1 }, f: { cap: 'coda', tin: 0, pel: 0, occ: 5, tru: 3, vis: 3 } },
  negromante: { m: { cap: 'chioma', tin: 8, pel: 0, occ: 3, bar: 0, vis: 4 }, f: { cap: 'chioma', tin: 8, pel: 0, occ: 3, tru: 4, vis: 4 } },
};

const intero = (v, max) => { const n = Math.round(Number(v)); return Number.isFinite(n) && n >= 0 && n <= max ? n : 0; };

export const capelliPer = (sesso) => CAPELLI.filter(c => c.sessi.includes(sesso === 'f' ? 'f' : 'm'));

// L'aspetto di partenza di una classe, completo di tutte le voci.
export function aspettoDi(cls, sesso) {
  const s = sesso === 'f' ? 'f' : 'm', a = (ASPETTO_CLASSE[cls] || ASPETTO_CLASSE.lama)[s];
  return pulisciAspetto({ ...a, vis: VOLTI[s][a.vis || 0].vis }, s);
}

// Quello che arriva dal client non è fidato: resta solo ciò che è nelle tabelle (il resto torna al primo valore).
// Senza un oggetto risponde null: il personaggio tiene l'aspetto della sua classe.
export function pulisciAspetto(a, sesso) {
  if (!a || typeof a !== 'object' || Array.isArray(a)) return null;
  const ammessi = capelliPer(sesso);
  const vis = Array.isArray(a.vis) ? a.vis : [];
  return {
    cap: ammessi.some(c => c.id === a.cap) ? a.cap : ammessi[0].id,
    tin: intero(a.tin, TINTE_CAPELLI.length - 1),
    pel: intero(a.pel ?? 2, PELLI.length - 1),
    occ: intero(a.occ, OCCHI.length - 1),
    bar: sesso === 'f' ? 0 : intero(a.bar, BARBE.length - 1),
    seg: intero(a.seg, SEGNI.length - 1),
    sti: intero(a.sti, TINTE_SEGNI.length - 1),
    tru: intero(a.tru, TRUCCHI.length - 1),
    vis: LINEAMENTI.map((_, i) => { const n = Math.round(Number(vis[i])); return Number.isFinite(n) ? Math.max(-10, Math.min(10, n)) : 0; }),
  };
}
