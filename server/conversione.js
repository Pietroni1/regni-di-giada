// Le classi del 26 dicembre: Monaco e Mistico non ci sono più, al loro posto il Mietitore (falce) e il Negromante (ossa e
// cure). Chi aveva un personaggio delle due classi vecchie lo ritrova convertito, senza perdere niente: livello, esperienza,
// tael, missioni, destriero, aspetto, livelli delle tecniche (ognuna passa a quella che ha preso il suo posto), barra rapida,
// punti e oggetti, con rarità, potenziamento, bonus e gemme. Le armi da pugno diventano falci dello stesso livello; i bastoni
// restano bastoni.
//
// Si fa una volta sola, all'avvio del server, su tutto l'archivio (server/index.js), prima che qualcuno entri: la lista dei
// personaggi si legge dall'archivio, non dal mondo. Prima di toccare qualcosa se ne tiene una copia intera accanto.
import fs from 'fs';
import { CLASSES, ITEMS, SKILLS, VIE } from '../shared/data.js';

const CLASSI = { monaco: 'mietitore', mistico: 'negromante' };
const VIE_NUOVE = { ferro: 'messe', loto: 'salasso', tempesta: 'ossario', benedizione: 'trapasso' };
const TECNICHE = {
  pugno_ferro: 'falciata', calcio_gru: 'mulinello', onda_chi: 'mietitura', calcio_volante: 'balzo_corvo', palmo_chi: 'uncino',
  raffica: 'decapitazione', pelle_bronzo: 'sudario', vortice_interiore: 'luna_sangue', meditazione: 'patto_sangue',
  respiro_drago: 'ali_corvo', cuore_sole: 'luna_rossa', drago_celeste: 'grande_messe',
  dardo_luce: 'dardo_osso', sfera_celeste: 'teschio_urlante', lancia_luce: 'lancia_osso', passo_luce: 'passo_nebbia',
  sigillo_silenzio: 'mano_sepolta', giudizio_cielo: 'fauci_tomba', occhio_ciclone: 'evoca_servi', tocco_curativo: 'trasfusione',
  scudo_giada: 'gabbia_ossa', benedizione_astri: 'aura_anime', congiunzione: 'ora_morti', collera_cielo: 'signore_ossa',
};
const OGGETTI = { bende_seta: 'falce_fienaia', artigli_ferro: 'falce_becchino', artigli_tigre: 'falce_corvo', guanti_sole: 'falce_eclissi' };
const PARTENZA_VECCHIA = { monaco: { vit: 4, str: 5, dex: 4, int: 3 }, mistico: { vit: 3, str: 2, dex: 3, int: 8 } };

const oggettoNuovo = (id) => OGGETTI[id] || (/^pugni_\d+$/.test(id) ? id.replace('pugni_', 'falce_') : id);

// Rinomina sul posto le armi da pugno di una lista di caselle; torna quante ne ha cambiate.
function convertiCaselle(lista) {
  let n = 0;
  for (const s of lista || []) {
    if (!s || !s.id) continue;
    const id = oggettoNuovo(s.id);
    if (id !== s.id && ITEMS[id]) { s.id = id; n++; }
  }
  return n;
}

// Converte un personaggio sul posto; torna true se c'era qualcosa da cambiare.
export function convertiPersonaggio(ch) {
  let mosso = convertiCaselle(ch.inv) + convertiCaselle(Object.values(ch.equip || {})) > 0;
  const era = ch.cls;
  if (!CLASSI[era]) return mosso;
  ch.cls = CLASSI[era];
  if (ch.via) ch.via = VIE_NUOVE[ch.via] && VIE[VIE_NUOVE[ch.via]] ? VIE_NUOVE[ch.via] : null;
  const skills = {};
  for (const [id, lvl] of Object.entries(ch.skills || {})) {
    const nuovo = TECNICHE[id];
    if (nuovo && SKILLS[nuovo]) skills[nuovo] = Math.max(skills[nuovo] || 0, lvl);
    else skills[id] = lvl;                     // quelle che non esistono più le toglie `pulisciTecniche`, coi punti resi
  }
  ch.skills = skills;
  if (Array.isArray(ch.qb)) ch.qb = ch.qb.map((q) => (q && q.k === 's' && TECNICHE[q.id] ? { ...q, id: TECNICHE[q.id] } : q && q.k === 'i' ? { ...q, id: oggettoNuovo(q.id) } : q));
  // punti: si tiene quello che ha speso chi gioca, sulla partenza della classe nuova. Al Mietitore l'intelletto non serve
  // più (il Monaco ci faceva una parte dei danni): i punti messi lì passano alla forza
  const da = PARTENZA_VECCHIA[era], a = CLASSES[ch.cls].start, st = {};
  for (const k of Object.keys(a)) st[k] = a[k] + Math.max(0, ((ch.stats || {})[k] || 0) - da[k]);
  if (ch.cls === 'mietitore') { st.str += st.int - a.int; st.int = a.int; }
  ch.stats = st;
  ch.hp = -1; ch.mp = -1;                      // si rientra a vita e risorsa piene
  return true;
}

// Tutto l'archivio. Torna quanti personaggi sono stati convertiti.
export function convertiArchivio(db) {
  const vecchi = Object.values(db.data.chars).some((c) => CLASSI[c.cls])
    || JSON.stringify([db.data.chars, db.data.accounts]).match(/"id":"(bende_seta|artigli_ferro|artigli_tigre|guanti_sole|pugni_\d+)"/);
  if (!vecchi) return 0;
  const copia = db.file + '.prima-del-mietitore';
  if (!fs.existsSync(copia) && fs.existsSync(db.file)) fs.copyFileSync(db.file, copia);
  let n = 0;
  for (const c of Object.values(db.data.chars)) if (convertiPersonaggio(c)) n++;
  for (const a of Object.values(db.data.accounts)) convertiCaselle(a.deposito);
  db.save();
  return n;
}
