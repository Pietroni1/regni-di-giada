// Come giocano i bot, Via per Via: una mano sola per tutte le tarature (simula, farming, prova, boss, incursione, veloce).
// gcd(S): la tecnica da usare al prossimo tempo globale. fuori: quelle che non lo aspettano, usate appena pronte se la condizione è vera.
// scatti: quelli che servono a raggiungere il bersaglio. distanza: a quanti metri ci sta. curaDi(S): il compagno da curare (solo il Trapasso).
//
// S, lo stato che vede:
//   ok(id) pronta e pagabile · sa(id) conosciuta · b(id) ms rimasti di un effetto su di sé · sup, risv: gli id della sua Suprema e del suo Risveglio
//   pts, res, rmax, vita (0-1) · multi: tre o più nemici insieme · quanti: i nemici che un colpo attorno a sé prenderebbe
//   sul bersaglio: marchi, maturo, ferito, legato · in giro: carichi (con la Statica), maturi, feriti, fili, frecce (piantate, anche a terra), servi (in piedi)
//   lungo: il bersaglio è uno che dura (boss, élite)
//   giu: la vita del compagno messo peggio (1 = nessuno da curare) · anima: l'id dell'arma leggendaria che ha in mano, se ce l'ha (note/anime.md)
//   seg(id): ha quel Segreto (note/segreti.md); chi gioca dalla rete non ne ha, e non lo dice
const seg = (S, id) => !!(S.seg && S.seg(id));
export const POSTO = (S, id) => S.ok(id) && id;
// Un colpo finale gratis e pieno: l'Occasione, o il lampo della Via (shared/mano.js).
const acceso = (S, lampo) => S.b('occasione') || S.b(lampo);

function fulmine(S) {
  if (S.ok(S.sup)) return S.sup;
  const pieno = S.pts >= 5 || S.b('cielo_carico') || (S.b('occasione') && (S.carichi >= 2 || !S.multi));
  if (pieno && S.ok('lama_tuono')) return 'lama_tuono';
  if (S.pts >= 3 && S.res >= S.rmax - 10 && S.ok('lama_tuono')) return 'lama_tuono';
  if (seg(S, 'affamata') && S.carichi >= 4) return 'folgorata';          // la folgore passa a tutti: rende più del Cerchio
  return S.quanti >= 3 ? 'cerchio_saette' : 'folgorata';
}
function montagna(S) {
  if (S.ok(S.sup) && S.pts <= 2) return S.sup;
  if ((S.pts >= 5 || acceso(S, 'contraccolpo')) && S.ok('frana')) return 'frana';
  if (S.ok(S.sup)) return S.sup;
  return S.quanti >= 3 ? 'scossa_monte' : 'colpo_roccia';
}
function pugnali(S) {
  if (S.ok(S.sup)) return S.sup;
  const ese = S.sa('taglio_finale') ? 'taglio_finale' : 'taglio_netto';
  if (S.b('nell_ombra') && S.ok(ese)) return ese;
  if (S.multi) {
    // gruppo: la danza marchia tutti quattro volte, il Ventaglio aggiunge Marchi, poi il Morso li fa saltare a catena
    if (S.marchi >= 3 && S.ok(ese)) return ese;
    return POSTO(S, 'danza_lame') || POSTO(S, 'ventaglio') || 'colpo_rapido';
  }
  if ((S.marchi >= 5 || (S.b('occasione') && S.marchi >= 3)) && S.ok(ese)) return ese;
  if (S.marchi < 2 && S.ok('danza_lame')) return 'danza_lame';       // da soli la danza serve a marchiare in fretta
  return 'colpo_rapido';
}
function arco(S) {
  if (S.ok(S.sup)) return S.sup;
  if (S.b('fuoco_rapido') && S.ok('pioggia_frecce')) return 'pioggia_frecce';
  if (S.multi) {
    if ((S.marchi >= 3 || S.frecce >= 6) && S.ok('richiamo')) return 'richiamo';          // contano tutte quelle fuori, anche a terra
    return POSTO(S, 'pioggia_frecce') || POSTO(S, 'ventaglio_frecce') || 'freccia_piantata';
  }
  if ((S.marchi >= 5 || (S.b('occasione') && S.marchi >= 3) || (S.marchi === 0 && S.frecce >= 4)) && S.ok('richiamo')) return 'richiamo';
  if (S.marchi < 2 && S.ok('pioggia_frecce')) return 'pioggia_frecce';
  return 'freccia_piantata';
}
function messe(S) {
  if (S.ok(S.sup)) return S.sup;
  if ((S.maturo || S.maturi >= 2 || S.b('filo_nuovo')) && S.ok('decapitazione')) return 'decapitazione';
  if (S.multi) return S.quanti < 2 ? 'primo_taglio' : S.pts >= 5 && S.res >= S.rmax - 6 && S.ok('decapitazione') ? 'decapitazione' : 'andana';
  if ((S.pts >= 4 || S.b('occasione')) && S.ok('decapitazione')) return 'decapitazione';
  return 'primo_taglio';
}
function salasso(S) {
  if (S.ok(S.sup)) return S.sup;
  if ((S.pts >= 4 || acceso(S, 'ultima_goccia')) && (!S.multi || S.feriti >= 3) && S.ok('luna_sangue')) return 'luna_sangue';
  if (S.quanti >= 3 || (S.multi && S.feriti < 3 && S.quanti >= 2)) return 'cerchio_sangue';
  return 'vena_aperta';
}
function ossario(S) {
  if (S.ok(S.sup)) return S.sup;
  // contro chi dura (un boss, un'élite) si tiene l'esercito al completo e lo si fa scoppiare quando ci sono già le Ossa per rialzarlo; contro chi cade in fretta appena sono tre
  const [A, B] = S.lungo ? [5, 4] : [3, 0];
  if (((S.servi >= A && S.pts >= B) || (S.servi >= Math.min(3, A) && acceso(S, 'danza_macabra'))) && S.ok('fauci_tomba')) return 'fauci_tomba';
  return S.multi && S.anima !== 'dado' ? 'eruzione_ossa' : 'punta_osso';          // col Dado Truccato è la Punta che prende tutti
}
function trapasso(S) {
  if (S.ok(S.sup) && (S.giu < 0.75 || !S.gruppo)) return S.sup;
  if (S.ok('trasfusione') && ((S.giu < 0.55 && S.pts >= 2) || (S.giu < 0.8 && S.pts >= 4) || (!S.gruppo && S.pts >= 5) || (S.giu < 0.8 && S.b('altra_riva')))) return 'trasfusione';
  if (S.multi && S.fili < 3) return 'corteo_perduti';
  return S.multi && S.legato ? 'corteo_perduti' : 'filo_anime';
}

export const ROTAZIONI = {
  fulmine: { distanza: 1.6, arma: 'sword', gcd: fulmine, fuori: { grido_guerra: () => true, carica: (S) => S.res <= S.rmax - 25, cavalca_fulmine: () => true }, scatti: ['carica'] },
  montagna: { distanza: 1.6, arma: 'sword', vitalita: 2 / 3, gcd: montagna, fuori: { grido_guerra: () => true, carica: (S) => S.res <= S.rmax - 25, radici_monte: (S) => (S.anima === 'monte' && S.pts <= 2) || S.quanti >= 3 && (S.pts >= 3 && S.vita < 0.65 || S.pts === 0) }, scatti: ['carica'] },
  pugnali: { distanza: 1.6, arma: 'daggers', gcd: pugnali, fuori: { velo_ombra: () => true, passo_ombra: () => true, colpo_gola: () => true }, scatti: ['passo_ombra'] },
  arco: { distanza: 10, arma: 'bow', gcd: arco, fuori: { velo_ombra: () => true, ala_vento: () => true, colpo_gola: () => true }, scatti: ['ala_vento'] },
  messe: { distanza: 1.6, arma: 'scythe', gcd: messe, fuori: { ali_corvo: () => true, sudario: (S) => S.multi || S.vita < 0.5 || (S.lungo && seg(S, 'nodo')), balzo_corvo: (S) => S.pts < 5, uncino: () => true }, scatti: ['balzo_corvo'] },
  salasso: { distanza: 1.8, arma: 'scythe', gcd: salasso, fuori: { ali_corvo: () => true, patto_sangue: (S) => (S.anima === 'gelo' && S.quanti >= 2) || (seg(S, 'coppa_piena') && S.feriti >= 1 && S.vita < 0.9) || (S.vita < 0.62 && S.feriti >= Math.min(3, S.quanti || 1)) || S.vita < 0.3, balzo_corvo: (S) => S.pts < 5, uncino: () => true }, scatti: ['balzo_corvo'] },
  ossario: { distanza: 12, arma: 'staff', gcd: ossario, fuori: { aura_anime: () => true, evoca_servi: (S) => S.servi < 5 && S.pts >= Math.min(2, 5 - S.servi), mano_sepolta: () => true }, scatti: ['passo_nebbia'] },
  trapasso: { distanza: 12, arma: 'staff', gcd: trapasso, fuori: { aura_anime: () => true, gabbia_ossa: (S) => S.giu < 0.85 || !S.gruppo, mano_sepolta: () => true }, scatti: ['passo_nebbia'] },
};

// Quanto è bravo il bot (`--mano`, note/mano.md). buona: prepara il finale e prende i lampi, come sopra · media: scarica appena ha tre punti (Marchi, scheletri…), e un lampo su due
// non lo vede · scarsa: preme il finale appena può pagarlo, senza guardare niente. Quella di chi impara: di solito sta fra media e buona.
const FINALI = { fulmine: 'lama_tuono', montagna: 'frana', pugnali: 'taglio_finale', arco: 'richiamo', messe: 'decapitazione', salasso: 'luna_sangue', ossario: 'fauci_tomba' };
export function conMano(via, mano = 'buona') {
  const gcd = ROTAZIONI[via].gcd, F = FINALI[via];
  if (mano === 'buona' || !F) return gcd;
  return (S) => {
    if (mano === 'scarsa') return S.ok(S.sup) ? S.sup : S.ok(F) && Math.random() < 0.6 ? F : gcd({ ...S, b: (id) => (id === 'occasione' ? 0 : S.b(id)), ok: (id) => id !== F && S.ok(id) });
    const carica = via === 'pugnali' ? S.marchi : via === 'arco' ? S.frecce : via === 'ossario' ? S.servi : S.pts;
    return carica >= 3 && S.ok(F) ? F : gcd({ ...S, b: (id) => (Math.floor(S.b(id) / 1000) % 2 ? S.b(id) : 0) });
  };
}

// Quello che le Vie nuove devono sapere, letto dai messaggi del server: lo tengono i bot che giocano in rete (simula.mjs, farming.mjs).
export class Occhi {
  constructor() { this.segni = new Map(); this.feriti = new Map(); this.servi = new Map(); this.terra = new Map(); }
  vedi(m, io, ora) {
    if (m.t === 'dot') { if (m.s === 'ferita') this.feriti.set(m.d, ora + m.ms); return; }
    if (m.t !== 'fx') return;
    if (m.k === 'marchi' && m.s === io) { if (m.n > 0) this.segni.set(m.d, { n: m.n, fino: ora + m.ms }); else this.segni.delete(m.d); }
    else if (m.k === 'servi' && m.s === io) {
      if (m.n === 0) this.servi.clear();
      for (const i of m.su || []) this.servi.set(i, ora + m.ms);
      for (const i of m.giu || []) this.servi.delete(i);
    } else if (m.k === 'terra' && m.s === io) { if (!m.q.length) this.terra.clear(); for (const [id, , , n] of m.q) this.terra.set(id, { n, da: ora + (m.fra || 0), fino: ora + (m.fra || 0) + m.ms }); }
    else if (m.k === 'sk' && m.s === io && m.sk === 'richiamo') { for (const v of m.q || []) if (v[0] < 0) this.terra.delete(-v[0]); }
    else if (m.k === 'sk' && m.s === io && m.sk === 'patto_sangue') this.feriti.clear();
    else if (m.k === 'die') { this.segni.delete(m.d); this.feriti.delete(m.d); }
  }
  // mob: Map id → { x, z, hp, mhp }; pos: dove sta il bot; bers: id del bersaglio
  stato(ora, mob, pos, bers, soglia = 30) {
    const vivi = [...mob].filter(([, q]) => q.hp === undefined || q.hp > 0), vicino = (q, m) => Math.hypot(q.x - pos.x, q.z - pos.z) <= m;
    const ha = (mappa, id) => { const v = mappa.get(id); return v && (v.fino ?? v) > ora ? (v.n ?? 1) : 0; };
    const maturo = (q) => q && q.mhp && q.hp / q.mhp * 100 <= soglia;
    return {
      quanti: vivi.filter(([, q]) => vicino(q, 5.9)).length,
      marchi: ha(this.segni, bers), legato: !!ha(this.segni, bers), maturo: maturo(mob.get(bers)), ferito: !!ha(this.feriti, bers),
      carichi: vivi.filter(([id, q]) => ha(this.segni, id) && vicino(q, 14)).length, fili: vivi.filter(([id]) => ha(this.segni, id)).length,
      maturi: vivi.filter(([, q]) => vicino(q, 6) && maturo(q)).length, feriti: vivi.filter(([id, q]) => ha(this.feriti, id) && vicino(q, 14)).length,
      frecce: vivi.reduce((a, [id, q]) => a + (vicino(q, 28) ? ha(this.segni, id) : 0), 0) + [...this.terra.values()].reduce((a, v) => a + (v.da <= ora && v.fino > ora ? v.n : 0), 0),
      servi: [...this.servi.values()].filter((f) => f > ora).length,
    };
  }
}
