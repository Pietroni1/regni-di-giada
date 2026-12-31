// I Segreti della Via nel server: quali si hanno, come cambiano i numeri, e che cosa fanno quelli che hanno una regola loro. Metodi aggiunti a World (installaSegreti in fondo a
// server/world.js). Nomi, testi e numeri in shared/segreti.js, il progetto in note/segreti.md.
//
// Due strade:
//   · i numeri: `segretiDi(p)` tiene pronti motore, maestria, segni, tecniche e durate già fusi con i Segreti scelti. Chi li legge passa di qui: `motore(p)` e `segniDella(p)`
//     (server/vie.js), `maestria(p)`, `tecnicaDi(p, sid)` (con dentro anche quello che cambia l'arma leggendaria), `durataDi(p, effetto)`. Mai VIE[...] o SKILLS[...] a mano, per chi gioca;
//   · le regole: REGOLE, una voce per ogni Segreto che ne ha una, e reagisce a quello che succede:
//       dopo     una tecnica è appena andata (c: quello di resolveSkill, server/world.js)            pct      +% di un colpo su quel bersaglio
//       marca    segni in più che lascia una tecnica                                                 riduce   % di danni in meno per chi lo porta
//       salva    un colpo sta per arrivare: true = non arriva                                        pietra   un colpo preso ha alzato una pietra (Via della Montagna)
//       gabbia   qualcuno ha colpito una sua Gabbia d'Ossa                                           muore    è caduto un nemico
//       giro     a ogni giro del mondo
// I colpi dei Segreti sono `servo`: non svegliano altri branchi, come quelli delle armi leggendarie.
import { SEGRETI, GRADINI, RITROVATO, segretiPer, segretoVale, fondi, VIE, CLASSES, SKILLS, BUFFS, ITEMS, skillVal } from '../shared/data.js';
import { grosso } from './vie.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10;
const lontani = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const VUOTO = Object.freeze({});
const presi = (w, c) => [...c.colpiti].map((id) => w.ents.get(id)).filter(Boolean);

// ------------------------------------------------------------ i numeri fusi
// Una voce per ogni Via con quei Segreti: ce ne sono poche decine, e chi gioca non ne cambia una al minuto.
const FUSI = new Map();
function fusiPer(via, cls, ids) {
  const k = `${via || cls}:${ids.join(',')}`;
  let f = FUSI.get(k);
  if (f) return f;
  const V = VIE[via] || VUOTO;
  f = { k, via: via || '', ids, ha: new Set(ids), motore: V.motore || VUOTO, maestria: V.maestria || VUOTO, segni: V.segni || CLASSES[cls].marchi || null, sk: {}, durate: {} };
  for (const id of ids) {
    const s = SEGRETI[id];
    for (const q of ['motore', 'maestria', 'segni']) if (s[q]) f[q] = fondi(f[q], s[q]);
    for (const [sid, pezzi] of Object.entries(s.sk || {})) f.sk[sid] = f.sk[sid] ? { ...f.sk[sid], ...pezzi } : pezzi;
    Object.assign(f.durate, s.durate);
  }
  f.regole = ids.filter((id) => REGOLE[id]).map((id) => [REGOLE[id], SEGRETI[id]]);
  FUSI.set(k, f);
  return f;
}
// Le tecniche cambiate: dall'arma leggendaria, dai Segreti, o da tutti e due (prima l'arma).
const TECNICHE = new Map();

// ------------------------------------------------------------ le regole
const effettoDopo = (tecnica) => ({ dopo(w, p, s, c) { if (c.sid === tecnica) w.addBuff(p, s.n.buff, 1); } });
const debolezzaDopo = (tecnica) => ({ dopo(w, p, s, c) { if (c.sid === tecnica && c.target && c.colpiti.has(c.target.id)) w.indebolisci(p, c.target, s.n.debole); } });

const REGOLE = {
  // ---------------------------------------------------------- Lama
  affamata: { dopo(w, p, s, c) { if (c.sid === s.tec && (c.fxd.a || []).length >= s.n.almeno) w.viaPunti(p, p.pts + s.n.pts); } },
  passo_lungo: { dopo(w, p, s, c) { if (c.fxd.co) w.heal(p, p.maxHp * s.n.vita / 100, true); } },
  nel_lampo: effettoDopo('cavalca_fulmine'),
  pelle_folgore: effettoDopo('cavalca_fulmine'),
  tuono_rotola: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || c.colpiti.size < s.n.almeno) return;
      const chi = presi(w, c);
      w.scoppia(p, s.n.fra, () => {
        const su = chi.filter((e) => e.hp > 0 && !e.dead && w.canAttack(p, e));
        if (!su.length) return;
        w.vediSegreto(p, s, { su: su.map((e) => e.id) });
        for (const e of su) w.colpoSegreto(p, e, s, s.n.mult, { aoe: true });
      });
    },
  },
  fulmine_resta: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target || c.n < s.n.pts || !c.colpiti.has(c.target.id)) return;
      const e = c.target;
      w.vediSegreto(p, s, { d: e.id, ms: s.n.volte * s.n.ogni });
      for (let k = 1; k <= s.n.volte; k++) w.scoppia(p, k * s.n.ogni, () => { if (e.hp > 0 && !e.dead) { w.vediSegreto(p, s, { d: e.id, k }); w.colpoSegreto(p, e, s, s.n.mult); } });
    },
  },
  rombo: { dopo(w, p, s, c) { if (c.sid === s.tec && c.colpiti.size) w.scudoSegreto(p, p, s, s.n.scudo, s.n.dur); } },
  // Le pietre che tornano (viaTick) fanno la strada travolgendo: chi è fra il bersaglio e chi gioca, e chi gli sta attorno quando arrivano.
  valanga: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target || !c.n) return;
      const da = { x: c.target.x, z: c.target.z };
      w.scoppia(p, w.motore(p).tornano.ms, () => {
        const su = [...new Set([...w.hostilesLinea(p, da.x, da.z, p.x, p.z, s.n.larga), ...w.hostilesAround(p, p.x, p.z, s.n.attorno)])].filter((e) => e.kind !== 'mob' || e.d.dummy || e.aggro.has(p.id));
        w.vediSegreto(p, s, { x: r1(da.x), z: r1(da.z), su: su.map((e) => e.id) });
        for (const e of su) w.colpoSegreto(p, e, s, s.n.mult, { aoe: true });
      });
    },
  },
  chi_tocca: {
    pietra(w, p, s, src) {
      if (!w.canAttack(p, src)) return;
      w.vediSegreto(p, s, { d: src.id, ms: 160 });
      w.scoppia(p, 160, () => w.colpoSegreto(p, src, s, s.n.mult, { threat: 3 }));
    },
  },
  punto_debole: {
    pct: (w, p, s, sk, e) => (sk.id === s.tec && p.ricorda.punto && p.ricorda.punto.su === e.id && p.ricorda.punto.fino > NOW() ? Math.min(s.n.max, p.ricorda.punto.n * s.n.pct) : 0),
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target || !c.colpiti.size) return;
      const era = p.ricorda.punto, uguale = era && era.su === c.target.id && era.fino > c.t;
      p.ricorda.punto = { su: c.target.id, n: uguale ? era.n + 1 : 1, fino: c.t + 12000 };
      if (uguale) w.vediSegreto(p, s, { d: c.target.id, n: Math.min(p.ricorda.punto.n, Math.ceil(s.n.max / s.n.pct)) });
    },
  },
  fino_osso: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec) return;
      const duri = presi(w, c).filter((e) => e.kind === 'mob' && e.postMax && e.hp > 0);
      for (const e of duri) w.colpisciPostura(e, s.n.post + s.n.perPietra * c.pietre);
      if (duri.length) w.vediSegreto(p, s, { su: duri.map((e) => e.id), n: c.pietre });
    },
  },
  crepa: debolezzaDopo('carica'),
  seconda_pelle: {
    giro(w, p, s, t) {
      if (p.hp / p.maxHp * 100 >= s.n.sotto || t < (p.ricorda.pelle || 0)) return;
      p.ricorda.pelle = t + s.n.ogni * 1000;
      p.shield = Math.max(p.shieldUntil > t ? p.shield : 0, p.maxHp * s.n.scudo / 100);
      p.shieldUntil = Math.max(p.shieldUntil > t ? p.shieldUntil : 0, t + s.n.dura * 1000);
      p.selfDirty = true;
      w.vediSegreto(p, s, { ms: s.n.dura * 1000 });
    },
  },
  // ---------------------------------------------------------- Ombra
  fumo_addosso: { dopo(w, p, s, c) { if (c.fxd.tp || c.fxd.pa) w.addBuff(p, s.n.buff, 1); } },
  quattr_occhi: {
    pct: (w, p, s, sk, e) => (sk.id === s.tec && w.daSolo(p, sk, e) ? s.n.pct : 0),
    marca: (w, p, s, sk, e) => (sk.id === s.tec && w.daSolo(p, sk, e) ? s.n.marca - sk.marca : 0),
    dopo(w, p, s, c) { if (c.sid === s.tec && c.target && w.daSolo(p, c.sk, c.target)) w.vediSegreto(p, s, { d: c.target.id }); },
  },
  fuori_scena: effettoDopo('danza_lame'),
  punta_lunga: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target || !c.colpiti.has(c.target.id)) return;
      const e = c.target, l = lontani(p, e) || 1, ax = e.x + (e.x - p.x) / l * s.n.oltre, az = e.z + (e.z - p.z) / l * s.n.oltre;
      const dietro = w.hostilesLinea(p, e.x, e.z, ax, az, s.n.larga).filter((q) => q !== e && (q.kind !== 'mob' || q.d.dummy || q.aggro.has(p.id)));
      if (!dietro.length) return;
      w.vediSegreto(p, s, { x: r1(e.x), z: r1(e.z), x2: r1(ax), z2: r1(az), su: dietro.map((q) => q.id) });
      c.scala(s.n.pct / 100);
      for (const q of dietro) { if (!c.colpiti.has(q.id)) c.strikeOne(q, 1); w.mettiMarchi(p, q, 1, c.lvl); }
      c.scala(1);
    },
  },
  due_denti: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target || !((c.fxd.mk || 0) >= s.n.da) || c.target.hp <= 0 || c.target.dead) return;
      w.mettiMarchi(p, c.target, s.n.marca, c.lvl);
      w.vediSegreto(p, s, { d: c.target.id });
    },
  },
  sparire_due: {
    dopo(w, p, s, c) { if (c.sid === s.tec && c.colpiti.size) { p.ricorda.sparire = c.t + s.n.ms; w.vediSegreto(p, s, { ms: s.n.ms }); } },
    salva(w, p, s, src, dmg, t) {
      if (t >= (p.ricorda.sparire || 0)) return false;
      p.ricorda.sparire = 0;
      w.vediSegreto(p, s, { x: r1(p.x), z: r1(p.z), v: 1 });
      return true;
    },
  },
  una_resta: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec) return;
      const su = (c.fxd.q || []).filter((v) => v[0] > 0 && v[3] >= s.n.da).map((v) => w.ents.get(v[0])).filter((e) => e && e.hp > 0 && !e.dead);
      for (const e of su) w.mettiMarchi(p, e, s.n.marca, c.lvl);
      if (su.length) w.vediSegreto(p, s, { su: su.map((e) => e.id) });
    },
  },
  mani_piene: {
    dopo(w, p, s, c) {
      const quante = c.sid === s.tec ? c.fxd.n || 0 : 0;
      if (!quante) return;
      w.heal(p, p.maxHp * Math.min(s.n.max, quante * s.n.vita) / 100, true);
      w.vediSegreto(p, s, { n: quante });
    },
  },
  selva_aste: {
    giro(w, p, s, t) {
      if (!p.terra || !p.terra.length || t < (p.ricorda.aste || 0)) return;
      p.ricorda.aste = t + 400;
      const lenti = new Set();
      for (const q of p.terra) if (q.da <= t && q.fino > t) for (const e of w.inLotta(p, q.x, q.z, s.n.raggio, 6)) lenti.add(e);
      for (const e of lenti) if ((e.slowUntil || 0) < t + 500) w.slow(e, s.n.lento);
    },
  },
  gola_aperta: debolezzaDopo('colpo_gola'),
  non_cero: {
    salva(w, p, s, src, dmg, t) {
      if ((p.hp - dmg) / p.maxHp * 100 >= s.n.sotto || t < (p.ricorda.ombra || 0)) return false;
      p.ricorda.ombra = t + s.n.ogni * 1000;
      p.salvoFino = Math.max(p.salvoFino || 0, t + s.n.salvo * 1000);
      p.immagine = t + s.n.salvo * 1000;                    // intanto i mostri colpiscono l'ombra (mobAttack)
      w.vediSegreto(p, s, { x: r1(p.x), z: r1(p.z), ms: s.n.salvo * 1000 });
      return true;
    },
  },
  // ---------------------------------------------------------- Mietitore
  pane_rosso: {
    dopo(w, p, s, c) {
      const teste = c.sid === s.tec ? (c.fxd.a || []).length : 0;
      if (teste) { w.heal(p, p.maxHp * s.n.vita / 100 * teste, true); w.vediSegreto(p, s, { su: c.fxd.a }); }
    },
  },
  altro_giro: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || (c.fxd.a || []).length < s.n.teste) return;
      w.vediSegreto(p, s, { ms: s.n.fra });
      w.scoppia(p, s.n.fra, () => { for (const e of w.inLotta(p, p.x, p.z, s.n.m, 12)) w.colpoSegreto(p, e, s, s.n.mult, { aoe: true }); });
    },
  },
  teste_parlano: {
    dopo(w, p, s, c) { if (c.sid === s.tec && (c.fxd.a || []).length) { p.ricorda.teste = c.t + s.n.dur * 1000; w.vediSegreto(p, s, { su: c.fxd.a, ms: s.n.dur * 1000 }); } },
    riduce: (w, p, s) => (NOW() < (p.ricorda.teste || 0) ? s.n.pct : 0),
  },
  mezzaluna: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target || (c.fxd.a || []).length || !c.colpiti.has(c.target.id)) return;
      const e = c.target;
      w.vediSegreto(p, s, { d: e.id, ms: s.n.fra });
      w.scoppia(p, s.n.fra, () => { if (e.hp > 0 && !e.dead) w.colpoSegreto(p, e, s, s.n.mult * (1 + w.viaPct(p, c.sk, e) / 100)); });
    },
  },
  covone_grande: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec) return;
      const chi = presi(w, c).filter((e) => !grosso(e) && e.hp > 0);
      for (const e of chi) e.covone = { di: p.id, fino: c.t + s.n.dura * 1000, soglia: s.n.maturo };
      if (chi.length) w.vediSegreto(p, s, { su: chi.map((e) => e.id), ms: s.n.dura * 1000 });
    },
  },
  nodo: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec) return;
      const duri = presi(w, c).filter((e) => e.kind === 'mob' && grosso(e) && !e.d.stone && e.hp > 0);
      for (const e of duri) w.indebolisci(p, e, s.n.debole);
      if (duri.length) w.vediSegreto(p, s, { su: duri.map((e) => e.id), ms: w.durataDi(p, s.n.debole) * 1000 });
    },
  },
  coppa_comune: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !(c.cura > 0)) return;
      const chi = [...w.players].filter((q) => q !== p && !q.dead && w.alleato(p, q) && lontani(p, q) <= s.n.m);
      for (const q of chi) w.heal(q, c.cura * s.n.parte);
      if (chi.length) w.vediSegreto(p, s, { su: chi.map((q) => q.id) });
    },
  },
  coppa_piena: effettoDopo('patto_sangue'),
  crosta: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !(c.cura > 0)) return;
      p.shield = Math.min(p.maxHp * w.motore(p).bevi.scudo / 100, (p.shieldUntil > c.t ? p.shield : 0) + c.cura * s.n.parte);
      p.shieldUntil = c.t + 10000;
      p.selfDirty = true;
      w.vediSegreto(p, s, {});
    },
  },
  tre_punte: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target) return;
      if (c.colpiti.has(c.target.id)) w.indebolisci(p, c.target, s.n.debole);
      const altri = w.inLotta(p, c.da.x, c.da.z, s.n.m, 12).filter((e) => e !== c.target && !(e.kind === 'mob' && e.d.stone)).slice(0, s.n.quanti);
      if (!altri.length) return;
      w.vediSegreto(p, s, { su: altri.map((e) => [e.id, r1(e.x), r1(e.z)]) });
      for (const e of altri) { c.strikeOne(e, 1); if (!grosso(e)) { w.trascina(p, e, c.sk.tira, {}); w.stun(e, 0.6); } w.indebolisci(p, e, s.n.debole); }
    },
  },
  pelle_dura: { riduce: (w, p, s) => (p.hp / p.maxHp * 100 < s.n.sotto ? s.n.pct : 0) },
  // ---------------------------------------------------------- Negromante
  non_restano: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !presi(w, c).some((e) => e.kind === 'mob' && e.hp <= 0)) return;
      w.scoppia(p, s.n.fra, () => { if (w.rialzaGratis(p, s.n.quanti)) w.vediSegreto(p, s, {}); });
    },
  },
  morsi_contati: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target || !((c.fxd.n || 0) >= s.n.almeno) || c.target.hp <= 0) return;
      w.indebolisci(p, c.target, s.n.debole);
      w.vediSegreto(p, s, { d: c.target.id, n: c.fxd.n });
    },
  },
  lapidi: { dopo(w, p, s, c) { if (c.sid === s.tec && c.fxd.n) w.scudoSegreto(p, p, s, s.n.per * c.fxd.n, s.n.dur, { n: c.fxd.n }); } },
  ultima_anima: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target || !(c.cura > 0) || c.prima / c.target.maxHp * 100 >= s.n.sotto) return;
      w.heal(c.target, c.cura * s.n.pct / 100);
      w.vediSegreto(p, s, { d: c.target.id });
    },
  },
  avanza: {
    dopo(w, p, s, c) {
      const di_piu = c.sid === s.tec && c.target ? c.cura - (c.target.maxHp - c.prima) : 0;
      if (di_piu > 0) w.scudoSegreto(p, c.target, s, Math.min(s.n.max, di_piu / c.target.maxHp * 100), s.n.dur);
    },
  },
  posto_tuo: {
    salva(w, p, s, src, dmg, t) {
      if (!p.servi || !p.servi.lista.length || (p.hp - dmg) / p.maxHp * 100 >= s.n.sotto || t < (p.ricorda.posto || 0)) return false;
      p.ricorda.posto = t + s.n.ogni * 1000;
      const q = p.servi.lista.pop();
      w.fx(p, { k: 'servi', s: p.id, giu: [q.i] });
      w.vediSegreto(p, s, { i: q.i, d: src ? src.id : 0 });
      return true;
    },
  },
  due_gabbie: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target) return;
      const altri = [...w.players].filter((q) => q !== c.target && !q.dead && (q === p || w.alleato(p, q)) && lontani(p, q) <= s.n.m).sort((a, b) => a.hp / a.maxHp - b.hp / b.maxHp);
      const q = altri[0];
      if (!q) return;
      q.shield = Math.max(q.shieldUntil > c.t ? q.shield : 0, Math.round(c.target.shield * s.n.parte));
      q.shieldUntil = Math.max(q.shieldUntil > c.t ? q.shieldUntil : 0, c.t + 15000);
      q.gabbia = { di: p.id, fino: c.t + 15000 };
      q.selfDirty = true;
      w.vediSegreto(p, s, { d: q.id, l: c.lvl });
    },
  },
  gabbia_spine: {
    gabbia(w, p, s, src, q, t) {
      const chi = p.ricorda.spine || (p.ricorda.spine = new Map());
      if (t < (chi.get(src.id) || 0) || !w.canAttack(p, src)) return;
      if (chi.size > 60) chi.clear();
      chi.set(src.id, t + s.n.ogni);
      w.vediSegreto(p, s, { d: src.id, da: q.id });
      w.colpoSegreto(p, src, s, s.n.mult);
    },
  },
  mani_sepolte: {
    dopo(w, p, s, c) {
      if (c.sid !== s.tec || !c.target) return;
      const altri = w.inLotta(p, c.target.x, c.target.z, s.n.m, 12).filter((e) => e !== c.target && !(e.kind === 'mob' && e.d.stone)).slice(0, s.n.quanti);
      if (!altri.length) return;
      w.vediSegreto(p, s, { su: altri.map((e) => e.id), l: c.lvl });
      for (const e of altri) { c.strikeOne(e, 1); if (e.hp > 0) w.stun(e, s.n.stun); }
    },
  },
  nebbia_densa: effettoDopo('passo_nebbia'),
  tributo: {
    muore(w, p, s, m) {
      if (lontani(p, m) > s.n.m) return;
      w.heal(p, p.maxHp * s.n.pct / 100, true);
      if (p.rtype === 'mana') { p.res = Math.min(p.rmax, p.res + p.rmax * s.n.pct / 100); p.resDirty = true; }
      w.vediSegreto(p, s, { d: m.id, x: r1(m.x), z: r1(m.z) });
    },
  },
};

// Se un Segreto ha una regola sua, qui sopra (lo chiedono le prove).
export const conRegola = (id) => !!REGOLE[id];

const metodi = {
  // ------------------------------------------------------------ quelli che si hanno
  // I Segreti che valgono adesso (la Via e il livello di oggi): gli altri scelti restano da parte, e si ritrovano tornando a quella Via.
  // In fondo, dal 60, quello ritrovato (`ch.rit`, uno per Via).
  segretiAttivi(p) {
    const miei = this.segretiScelti(p), r = this.segretoRitrovato(p);
    return r ? [...miei, r] : miei;
  },
  segretiScelti(p) { return (p.ch.sg || []).filter((id) => segretoVale(id, p.cls, p.ch.via, p.lvl)); },
  segretoRitrovato(p) {
    const r = p.ch.via && p.lvl >= RITROVATO ? (p.ch.rit || {})[p.ch.via] : null;
    return r && segretoVale(r, p.cls, p.ch.via, p.lvl) && !this.segretiScelti(p).includes(r) ? r : null;
  },
  segretiDi(p) {
    const v = p.ch.via || '';
    return p.fusi && p.fusi.via === v ? p.fusi : this.rifaiSegreti(p);
  },
  // Da `recalc`: Via, livello o scelte possono essere cambiati.
  rifaiSegreti(p) {
    if (!p.ricorda) p.ricorda = {};          // quello che i Segreti si ricordano finché si gioca: quando torneranno pronti, su chi si batteva
    return p.fusi = fusiPer(p.ch.via, p.cls, this.segretiAttivi(p));
  },
  maestria(p) { return this.segretiDi(p).maestria; },
  durataDi(p, id) { return (p.fusi && p.fusi.durate[id]) || BUFFS[id].dur; },
  // Una tecnica com'è nelle mani di p: con quello che cambiano l'arma leggendaria (`cambia`, shared/anime.js) e i Segreti.
  tecnicaDi(p, sid) {
    const a = this.anima(p), arma = a && a.tec === sid && a.cambia ? a : null, f = this.segretiDi(p), pezzi = f.sk[sid];
    if (!arma && !pezzi) return SKILLS[sid];
    const k = `${sid}|${arma ? arma.id : ''}|${pezzi ? f.k : ''}`;
    let t = TECNICHE.get(k);
    if (!t) { t = SKILLS[sid]; if (arma) t = { ...t, ...arma.cambia }; if (pezzi) t = fondi(t, pezzi); TECNICHE.set(k, t); }
    return t;
  },

  // ------------------------------------------------------------ gli agganci (chiamati da server/world.js e server/vie.js)
  segretoPct(p, sk, e) { let q = 0; for (const [R, s] of this.segretiDi(p).regole) if (R.pct) q += R.pct(this, p, s, sk, e); return q; },
  segretoMarca(p, sk, e) { let q = 0; for (const [R, s] of this.segretiDi(p).regole) if (R.marca) q += R.marca(this, p, s, sk, e); return q; },
  segretoRiduce(p) { let q = 0; for (const [R, s] of this.segretiDi(p).regole) if (R.riduce) q += R.riduce(this, p, s); return q; },
  // Quale Segreto si è messo in mezzo (il suo id), o null: il colpo arriva.
  segretoSalva(p, src, dmg) {
    if (dmg <= 0) return null;
    const t = NOW(), chi = this.segretiDi(p).regole.find(([R, s]) => R.salva && R.salva(this, p, s, src, dmg, t));
    return chi ? chi[1].id : null;
  },
  segretiDopo(p, c) { for (const [R, s] of this.segretiDi(p).regole) if (R.dopo && !p.dead) R.dopo(this, p, s, c); },
  segretiPietra(p, src) { for (const [R, s] of this.segretiDi(p).regole) if (R.pietra) R.pietra(this, p, s, src); },
  segretiGabbia(chi, src, q) { for (const [R, s] of this.segretiDi(chi).regole) if (R.gabbia) R.gabbia(this, chi, s, src, q, NOW()); },
  segretiGiro(p, t) { for (const [R, s] of this.segretiDi(p).regole) if (R.giro) R.giro(this, p, s, t); },
  segretiMorte(m) {
    if (!m.aggro || m.d.dummy) return;
    for (const pid of m.aggro.keys()) {
      const p = this.ents.get(pid);
      if (p && p.kind === 'player' && !p.dead) for (const [R, s] of this.segretiDi(p).regole) if (R.muore) R.muore(this, p, s, m);
    }
  },

  // ------------------------------------------------------------ attrezzi
  vediSegreto(p, s, di_piu) { this.fx(p, { k: 'segreto', s: p.id, g: s.id, ...di_piu }); },
  colpoSegreto(p, e, s, mult, o = {}) {
    if (!this.canAttack(p, e)) return null;
    p.lastCombat = NOW();
    return this.hit(p, e, Math.max(p.atk, p.matk) * mult * (1 + (p.dmgPct + this.vulnFrom(e, p)) / 100), { sk: 'segreto_' + s.id, aoe: !!o.aoe, threat: o.threat, servo: true });
  },
  // Uno scudo pari a `pct`% della vita di q, che dura `dur` secondi: si tiene il più grosso fra questo e quello che aveva già.
  scudoSegreto(p, q, s, pct, dur, di_piu = {}) {
    const t = NOW(), vale = q.shieldUntil > t;
    q.shield = Math.max(vale ? q.shield : 0, q.maxHp * pct / 100);
    q.shieldUntil = Math.max(vale ? q.shieldUntil : 0, t + dur * 1000);
    q.selfDirty = true;
    this.vediSegreto(p, s, { d: q.id, ms: dur * 1000, ...di_piu });
  },
  // Un segno sul nemico: da p subisce di più (come il Marchio della Morte). Lo vedono tutti, vale solo per lui.
  indebolisci(p, e, id) {
    if (!this.canAttack(p, e)) return;
    const d = BUFFS[id], ms = this.durataDi(p, id) * 1000;
    e.debuffs = (e.debuffs || []).filter((x) => !(x.id === id && x.src === p.id));
    e.debuffs.push({ id, src: p.id, until: NOW() + ms, vuln: skillVal(d.vuln, 1) });
    this.send(p, { t: 'dot', d: e.id, s: id, ms });
    this.fx(e, { k: 'aff', d: e.id, a: id, ms });
  },
  // Nella zona di una tecnica ad area c'è un nemico solo (A Quattr'Occhi).
  daSolo(p, sk, e) { return this.hostilesAround(p, e.x, e.z, sk.radius).length <= 1; },

  // ------------------------------------------------------------ la scelta
  // Quanti gradini aspettano ancora una scelta (il Maestro e il segno sul tasto lo ricordano).
  segretiLiberi(p) {
    if (!p.ch.via) return [];
    const tutti = segretiPer(p.cls, p.ch.via), miei = this.segretiScelti(p), liberi = GRADINI.filter((g) => p.lvl >= g && !tutti[g].some((id) => miei.includes(id)));
    return p.lvl >= RITROVATO && !this.segretoRitrovato(p) ? [...liberi, RITROVATO] : liberi;
  },
  // `ritrovato`: non al posto dell'altro del suo gradino, ma in più: ce n'è uno solo, dal 60, fra quelli lasciati indietro.
  onSegreto(p, id, ritrovato = false) {
    const s = SEGRETI[id];
    if (!s || p.dead) return;
    if (!p.ch.via) return this.err(p, 'I Segreti si aprono a chi ha scelto una Via');
    if (!segretoVale(id, p.cls, p.ch.via, 999)) return this.err(p, 'Questo Segreto è di un\'altra Via');
    if (p.lvl < s.liv) return this.err(p, `Questo Segreto si apre al livello ${s.liv}`);
    if (ritrovato) {
      if (p.lvl < RITROVATO) return this.err(p, `Un Segreto lasciato indietro si riprende dal livello ${RITROVATO}`);
      const miei = this.segretiScelti(p), no = miei.find((q) => (s.contro || []).includes(q));
      if (miei.includes(id) || this.segretoRitrovato(p) === id) return;
      if (no) return this.err(p, `Dice il contrario di «${SEGRETI[no].nome}»: insieme non stanno`);
    } else if (this.segretiScelti(p).includes(id)) return;
    if (NOW() - p.lastCombat < 6000) return this.err(p, 'Prima finisci di combattere');
    if (ritrovato) this.ritrovaSegreto(p, id); else this.tieniSegreto(p, id);
    this.send(p, { t: 'segreto', id });                    // il client lo annuncia, col detto del Maestro
    this.vediSegreto(p, s, { f: 'impara' });
  },
  // Uno per gradino: quello nuovo prende il posto dell'altro. Quelli dell'altra Via restano dove sono.
  tieniSegreto(p, id) {
    const s = SEGRETI[id];
    p.ch.sg = (p.ch.sg || []).filter((q) => SEGRETI[q] && !(SEGRETI[q].liv === s.liv && SEGRETI[q].via === s.via && SEGRETI[q].cls === s.cls));
    p.ch.sg.push(id);
    const v = p.ch.via, r = v && (p.ch.rit || {})[v];
    if (r && (r === id || (s.contro || []).includes(r))) delete p.ch.rit[v];          // era quello ritrovato, o dice il contrario: il posto del 60 torna libero
    this.segretiPulisci(p);
    this.recalc(p);
    p.selfDirty = true;
  },
  ritrovaSegreto(p, id) {
    p.ch.rit = { ...(p.ch.rit || {}), [p.ch.via]: id };
    this.segretiPulisci(p);
    this.recalc(p);
    p.selfDirty = true;
  },
  // Cambiata la scelta o la Via, o caduti: gli effetti messi addosso dai Segreti si spengono. Le attese (una volta al minuto) restano.
  segretiPulisci(p) {
    p.buffs = p.buffs.filter((b) => !BUFFS[b.id].segreto);
    if (p.ricorda) p.ricorda.punto = null;
  },

  // Comando GM: /segreto [id o nome | nessuno | tutti b|d|m]. Porta al livello e alla Via che servono. «tutti branchi»: per ogni gradino quello per i branchi.
  comandoSegreto(p, testo) {
    const q = testo.trim().toLowerCase(), via = p.ch.via, tutti = via ? segretiPer(p.cls, via) : null;
    if (!q) {
      const suoi = Object.values(SEGRETI).filter((s) => (s.via ? VIE[s.via].cls : s.cls) === p.cls);
      return this.sys(p, `Segreti della tua classe: ${suoi.map((s) => `${s.id} («${s.nome}», ${s.liv})`).join(', ')}. Uso: /segreto id · /segreto nessuno · /segreto tutti duelli`);
    }
    if (q === 'nessuno') { p.ch.sg = []; p.ch.rit = {}; this.segretiPulisci(p); this.recalc(p); return this.sys(p, 'Nessun Segreto.'); }
    if (q.startsWith('tutti')) {
      if (!tutti) return this.sys(p, 'Prima serve una Via: /via id');
      const per = q.split(' ')[1] || 'branchi';
      if (p.lvl < GRADINI.at(-1)) this.command(p, `/level ${GRADINI.at(-1)}`);
      for (const g of GRADINI) if (p.lvl >= g) this.tieniSegreto(p, tutti[g].find((id) => SEGRETI[id].per === per) || tutti[g][0]);
      this.azzeraAttese(p);
      return this.sys(p, `Segreti: ${this.segretiAttivi(p).map((id) => SEGRETI[id].nome).join(' · ')}.`);
    }
    if (q.startsWith('ritrova')) {                                                    // /segreto ritrova id
      const r = SEGRETI[q.split(' ')[1]];
      if (!r || !via || !segretoVale(r.id, p.cls, via, 999)) return this.sys(p, 'Uso: /segreto ritrova id, fra quelli della tua Via');
      if (p.lvl < RITROVATO) this.command(p, `/level ${RITROVATO}`);
      p.lastCombat = 0; this.onSegreto(p, r.id, true); this.azzeraAttese(p);
      return this.sys(p, `Ritrovato: ${this.segretoRitrovato(p) ? SEGRETI[this.segretoRitrovato(p)].nome : 'nessuno'}.`);
    }
    const s = SEGRETI[q] || Object.values(SEGRETI).find((x) => x.nome.toLowerCase().includes(q));
    if (!s || (s.via ? VIE[s.via].cls : s.cls) !== p.cls) return this.sys(p, 'Questo Segreto non è della tua classe. Scrivi /segreto per l\'elenco.');
    const serve = s.via || via || CLASSES[p.cls].vie[0];
    if (via !== serve) this.command(p, `/via ${serve}`);
    if (p.lvl < s.liv) this.command(p, `/level ${s.liv}`);
    const w = p.ch.equip.weapon, vuole = serve === 'arco' ? 'bow' : CLASSES[p.cls].weapons[0];
    if (!w || (ITEMS[w.id].wt === 'bow') !== (vuole === 'bow')) {          // la Via dell'Arco vuole un arco, le altre no: in mano ci va subito, sennò non si prova niente
      p.ch.equip.weapon = this.pezzoNuovo(this.armaMigliore(p.lvl, vuole), w ? w.r || 0 : 3, w ? w.up : 0, serve);
      this.spegniAnime(p); this.rivesti(p);
    }
    this.tieniSegreto(p, s.id);
    this.azzeraAttese(p);
    this.sys(p, `${s.nome} — ${s.desc}`);
  },
  azzeraAttese(p) { p.ricorda = {}; },
};

export function installaSegreti(World) { Object.assign(World.prototype, metodi); }
