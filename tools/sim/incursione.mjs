#!/usr/bin/env node
// Misura delle INCURSIONI (i tre Esattori e Tegata) coi bot, senza browser: un gruppo firma, combatte con le rotazioni di farming.mjs e segue le mosse come farebbe chi le conosce (esce dalle forme a
// terra, si gira, ubbidisce alle parole, cammina coi rotoli, riscatta chi cade). `--errore 0.12`: quante volte su cento non si accorge di una mossa (una persona vera sbaglia).
//
// `--tentativi 6`: dopo una sconfitta si riprova, fino a sei volte (con Tegata ogni sconfitta aggiunge una voce che rialza). `--sangue`: la Firma di Sangue. `--unici`: coi pezzi unici indosso, come chi ci arriva dopo qualche vittoria.
//
//   node tools/sim/incursione.mjs [--sangue] [--unici] [--chi omote] [--vie fulmine,arco,ossario] [--livello 64] [--velocita 3] [--errore 0.12] [--ripeti 1] [--limite 700] [--porte 3981-3983] [--racconta]
//
// Obiettivo di taratura: chi sbaglia una mossa su otto vince in 5-8 minuti, con qualche caduta; chi le ignora tutte (`--errore 1`) perde.
import { performance } from 'node:perf_hooks';
import { Bot, avviaServer, usaPorte } from './farming.mjs';
import { MOBS, SKILLS, VIE } from '../../shared/data.js';
import { PIANTE_INCURSIONI, PAROLE, dentroForma } from '../../shared/incursioni.js';

const o = { chi: 'omote', vie: ['fulmine', 'arco', 'ossario'], livello: 64, velocita: 3, errore: 0.12, ripeti: 1, limite: 700, porte: null, racconta: false, sangue: false, unici: false, tentativi: 1 };
for (let i = 2, a = process.argv; i < a.length; i++) {
  const v = () => a[++i];
  if (a[i] === '--tentativi') o.tentativi = +v(); else if (a[i] === '--chi') o.chi = v(); else if (a[i] === '--vie') o.vie = v().split(','); else if (a[i] === '--livello') o.livello = +v(); else if (a[i] === '--velocita') o.velocita = +v();
  else if (a[i] === '--errore') o.errore = +v(); else if (a[i] === '--ripeti') o.ripeti = +v(); else if (a[i] === '--limite') o.limite = +v(); else if (a[i] === '--porte') o.porte = v(); else if (a[i] === '--sangue') o.sangue = true; else if (a[i] === '--unici') o.unici = true; else if (a[i] === '--racconta') o.racconta = true;
  else { console.error('Opzione sconosciuta: ' + a[i]); process.exit(1); }
}
if (o.porte) { const [a, b] = o.porte.split('-').map(Number); usaPorte(a, b); }
const P = PIANTE_INCURSIONI[o.chi], R = P.stanze[0].r, BOSS = 'esa_' + o.chi, RB = MOBS[BOSS].raggio;

class BotInc extends Bot {
  constructor(via, porta, k) {
    super(via, 'selva', { ...o, bonus: 0, minuti: 1 }, porta);
    this.utente = 'inc' + k; this.nome = 'Inc' + 'abcdefghil'[k] + via.slice(0, 5);
    this.zone = new Map(); this.cause = {}; this.compagni = []; this.scontro = null; this.interr = Object.values(SKILLS).find((s) => s.interrupt && s.cls === VIE[via].cls && !s.via) || null;
  }
  distratto() { return Math.random() < o.errore; }
  ricevi(m) {
    super.ricevi(m);
    const ora = this.ora();
    if (m.t === 'dg_start') { this.ox = m.ox; this.oz = m.oz; this.dentro = true; }
    if (m.t === 'v') for (const e of m.a || []) if (e.k === 'm' && this.mob.get(e.id)) Object.assign(this.mob.get(e.id), { n: e.n, pg: e.pg, cp: e.cp });
    if (m.t === 'notice' && o.racconta && this.primoBot) console.log(`   ${((ora - (this.t0 || ora)) / 1000).toFixed(0)}s  ${m.m}`);
    if (m.t === 'fx' && m.k === 'hit' && m.d === this.id && this.inCorso) this.cause[m.sk] = (this.cause[m.sk] || 0) + (m.v || 0) / this.me.mhp;
    if (m.t !== 'inc') return;
    switch (m.k) {
      case 'zona': if (!this.distratto()) this.zone.set(m.id, { ...m, at: ora + m.ms }); break;
      case 'pulisci': this.sguardi = []; this.zone.clear(); this.raggi = null; this.luce = null; this.parola = null; this.giusta = null; this.pozze = []; this.gira = 0; this.faccia = 0; break;
      case 'pozza': (this.pozze = (this.pozze || []).filter((z) => z.fino > ora)).push({ ...m, fino: ora + m.ms }); break;
      case 'raggi': this.raggi = this.distratto() ? null : { ...m, da: ora + m.ms, fino: ora + m.ms + m.dura, inv: m.inverti ? ora + m.ms + m.inverti : 0 }; break;
      case 'luce': this.luce = this.distratto() ? null : { ...m, da: ora + m.ms, fino: ora + m.ms + m.dura }; break;
      case 'sguardo': if (!this.distratto()) this.gira = ora + m.ms; break;
      case 'canovaccio': this.copione = m.v; break;                                   // le maschere mostrate in fila; `recita`: le mosse arrivano in quell'ordine
      case 'recita': { let fra = ora + 900; this.sguardoA = 0; for (const v of this.copione || []) { if (v === 2) this.sguardoA = fra; if (v === 3 && !this.distratto()) this.zone.set('vento', { st: 'aghi', at: fra + 2160 }); fra += { 1: 3100, 0: 3100, 2: 2100, 3: 2900 }[v]; } break; }
      case 'parola': if (m.resta) { this.parola = this.poi; if (this.poi) this.poi = null; break; }
        this.poi = m.p && m.poi && !this.distratto() ? { vera: m.bugia ? PAROLE[m.poi].opposta : m.poi, at: ora + m.ms + 3000, punto: null } : null;
        this.parola = m.p && PAROLE[m.p] && !this.distratto() ? { vera: m.bugia ? PAROLE[m.p].opposta : m.p, at: ora + m.ms, punto: m.punto } : null; break;
      case 'legge': this.giusta = m.n || null; break;
      case 'faccia': if (m.v === 9) this.faccia = m.s; else if (!m.nome) this.faccia = 0; break;
      case 'chiama': if (m.s === this.id) this.chiamato = ora + 4300; break;
      case 'bordo': this.bordo = m; break;
      case 'spinta': this.pos = { x: m.x, z: m.z }; break;
      case 'stato': this.scontro = m; this.compagni = m.chi.filter((q) => q.id !== this.id); break;
      case 'conta': this.sguardi = m.p.filter(() => !this.distratto()).map(([da, conta, guarda]) => [ora + da + conta - 60, ora + da + conta + guarda + 60]); break;          // Tegata: un, due, tre
      case 'gesto': if (m.g === 'risucchio' && !this.distratto()) this.tira = { at: ora + m.ms, v: m.v }; break;          // chi ha già preso un morso scappa prima
      case 'strappo': this.vuoto = m.w; break;                                      // il foglio spaccato in due
      case 'domanda': if (m.puo) setTimeout(() => this.manda({ t: 'inc', a: 'rispondi', v: 'no' }), 300); break;          // Tegata
      case 'vinta': this.vinta = m.sec; break;
    }
  }
  loc() { return [this.pos.x - this.ox, this.pos.z - this.oz]; }
  angoloR(t) { const B = this.raggi; if (t < B.da) return B.a; const s = (t - B.da) / 1000; if (!B.inv || t < B.inv) return B.a + B.w * s; const s1 = (B.inv - B.da) / 1000; return B.a + B.w * s1 - B.w * (s - s1); }
  lume(t) { const L = this.luce, s = Math.max(0, (t - L.da) / 1000); for (let i = 1; i < L.pt.length; i++) if (s <= L.q[i]) { const k = (s - L.q[i - 1]) / (L.q[i] - L.q[i - 1]); return [L.pt[i - 1][0] + (L.pt[i][0] - L.pt[i - 1][0]) * k, L.pt[i - 1][1] + (L.pt[i][1] - L.pt[i - 1][1]) * k]; } return L.pt[L.pt.length - 1]; }
  dentroArena(x, z) { return x > R[0] + 0.8 && x < R[2] - 0.8 && z > R[1] + 0.8 && z < R[3] - 0.8 && (!P.tondo || (Math.hypot(x, z) < P.tondo - 0.8 && Math.hypot(x, z) > 8.3)); }
  /** Quanto è brutto stare lì (0 = niente). `ora` adesso; conta quello che colpisce entro `fra` ms. */
  male(x, z, ora, fra = 2600) {
    let v = 0;
    const presto = Math.min(...[...this.zone.values()].filter((q) => q.at > ora - 100).map((q) => q.at), Infinity);
    for (const q of this.zone.values()) {
      if (q.at < ora - 100 || q.at > ora + fra) continue;
      const peso = q.at < presto + 300 ? 10 : 3;
      if (q.st === 'aghi') { if (z < 3.5) v += peso; continue; }
      if (q.st === 'parola') continue;
      if (q.chi) { if (q.chi !== this.id) { const c = this.compagni.find((p) => p.id === q.chi); if (c && Math.hypot(c.x - x, c.z - z) < q.r + 1) v += peso; } continue; }
      if (dentroForma(q, x, z, 0.7)) v += peso;
    }
    if (this.vuoto && Math.abs(x) < this.vuoto + 0.7) v += 4;
    if (this.tira && ora < this.tira.at && z + this.tira.v > 13.4) v += 5;
    for (const q of this.pozze || []) if (q.fino > ora && Math.hypot(q.x - x, q.z - z) < q.r + 0.5) v += 2;
    if (this.bordo && this.bordo.r && this.scontro && this.scontro.f === 3 && Math.hypot(x, z) > this.bordo.r - 0.6) v += 2;
    if (this.bordo && !this.bordo.r && this.scontro && this.scontro.f >= 2 && (Math.abs(x) > this.bordo.x - 0.5 || z < this.bordo.z + 0.5)) v += 2;
    if (this.raggi && ora < this.raggi.fino) {
      const g = Math.atan2(x, z), p = Math.PI * 2 / this.raggi.n, r = Math.hypot(x, z);
      for (const dt of [150, 700, 1200]) { const d = Math.abs(((((g - this.angoloR(ora + dt)) % p) + p * 1.5) % p) - p / 2); if (ora + dt > this.raggi.da && d * r < 2.4) v += 6; }
    }
    if (this.luce && ora < this.luce.fino) { const [lx, lz] = this.lume(ora + 500); const d = Math.hypot(lx - x, lz - z); if (d > this.luce.r - 1.6) v += 5 + d * 0.1; }
    if (this.chiamato > ora) for (const c of this.compagni) if (!c.dead && Math.hypot(c.x - x, c.z - z) < 6.5) v += 4;
    const W = this.parola;
    if (W && W.at > ora - 1200 && W.at < ora + 3300) {
      if (W.vera === 'avanti' && z < 9) v += 8;
      if (W.vera === 'indietro' && z > -5) v += 8;
      if (W.vera === 'insieme' && W.punto && Math.hypot(x - W.punto[0], z - W.punto[1]) > W.punto[2] - 1) v += 8;
      if (W.vera === 'soli') for (const c of this.compagni) if (!c.dead && Math.hypot(c.x - x, c.z - z) < 6.5) v += 5;
    }
    return v;
  }
  scegliBersaglio() {
    let best = 0, bv = -1e9;
    for (const [id, q] of this.mob) {
      if (!(q.hp > 0)) continue;
      const d = Math.hypot(q.x - this.pos.x, q.z - this.pos.z);
      let v = null;
      if (q.pg) v = 100 - d;
      else if (q.ty === 'esa_tavoletta') { if (q.n === this.giusta) v = 200 - d; else continue; }
      else if (q.ty === 'esa_bocca') v = 80 - d;
      else if (q.ty === 'esa_specchio') v = 90 - d;
      else if (q.ty === 'esa_doppio') v = 70 - d;
      else if (q.ty === 'esa_copia') v = (q.n === this.nome ? 74 : 55) - d;
      else if (q.ty === 'esa_firma') v = d < 9 ? 65 - d : null;
      else if (q.ty === 'esa_anima') v = 60 - Math.hypot(q.x - this.ox, q.z - this.oz);
      else if (q.ty === BOSS) v = this.faccia === this.id ? -100 : 0;
      if (v !== null && v > bv) { bv = v; best = id; }
    }
    return best;
  }
  passo(dtMs) {
    const ora = this.ora(), me = this.me;
    if (!me || !this.dentro) return;
    for (const [id, q] of this.zone) if (q.at < ora - 200) this.zone.delete(id);
    if (me.dead) { this.tMorto += dtMs; return; }
    // il colosso è largo: per i bot sta sul suo orlo
    for (const q of this.mob.values()) if (q.ty === BOSS) {
      const bx = this.ox + P.boss.x, bz = this.oz + P.boss.z, d = Math.hypot(bx - this.pos.x, bz - this.pos.z), k = Math.max(0.3, d - RB) / d;
      q.x = this.pos.x + (bx - this.pos.x) * k; q.z = this.pos.z + (bz - this.pos.z) * k;
    }
    const [x, z] = this.loc(), W = this.parola;
    if (me.hp / me.mhp < 0.55 && ora >= this.pozioneFino) { const i = this.inv.findIndex((s) => s && s.id === this.ginseng); if (i >= 0) { this.manda({ t: 'use', i }); this.pozioni++; this.pozioneFino = ora + 3000; } }
    if (W && W.at < ora && W.at > ora - 1200) {
      if (W.vera === 'fermo') return;
      if (W.vera === 'corri') { const g = Math.atan2(x, z) + 0.5, r = Math.max(9, Math.hypot(x, z)); this.camminaVerso(this.ox + Math.max(R[0] + 1, Math.min(R[2] - 1, Math.sin(g) * r)), this.oz + Math.max(R[1] + 1, Math.min(R[3] - 1, Math.cos(g) * r)), ora); return; }
    }
    if ((this.sguardi || []).some(([a, b]) => ora > a && ora < b)) return;          // non muovere un dito
    if (this.gira && ora > this.gira - 700 && ora < this.gira + 250) {
      const dx = this.pos.x - (this.ox + P.boss.x), dz = this.pos.z - (this.oz + P.boss.z);
      if (ora >= this.passoMove) { this.passoMove = ora + 60; this.manda({ t: 'move', x: +this.pos.x.toFixed(2), z: +this.pos.z.toFixed(2), r: +Math.atan2(dx, dz).toFixed(2) }); }
      return;
    }
    const id = this.scegliBersaglio(ora), q = this.mob.get(id), st = this.rot.distanza;
    // dove si vuole stare: a portata del bersaglio, nel posto meno brutto e più vicino
    const qui = this.male(x, z, ora);
    let meta = null;
    const dBers = q ? Math.hypot(q.x - this.pos.x, q.z - this.pos.z) : 0;
    if (qui > 0 || (q && dBers > st + 0.6)) {
      let bv = 1e9;
      for (let gx = R[0] + 1; gx < R[2]; gx += 2) for (let gz = R[1] + 1; gz < R[3]; gz += 2) {
        if (!this.dentroArena(gx, gz)) continue;
        const da = Math.hypot(gx - x, gz - z);
        let v = this.male(gx, gz, ora) * 12 + da * 0.7;
        if (q) { const bx = q.ty === BOSS ? P.boss.x : q.x - this.ox, bz = q.ty === BOSS ? P.boss.z : q.z - this.oz; v += Math.max(0, Math.hypot(gx - bx, gz - bz) - (q.ty === BOSS ? RB : 0) - st) * 1.1; }
        if (v < bv) { bv = v; meta = [gx, gz]; }
      }
    }
    if (qui > 0 && meta) { this.camminaVerso(this.ox + meta[0], this.oz + meta[1], ora); if (q && ora >= this.prossimoAtk && dBers < st + 1.5) { this.manda({ t: 'atk', id }); this.prossimoAtk = ora + me.aspd; } return; }
    if (q && dBers > st + 0.6 && meta && Math.hypot(meta[0] - x, meta[1] - z) > 1.5) { this.camminaVerso(this.ox + meta[0], this.oz + meta[1], ora); if (dBers > st + 3) return; }
    if (q && dBers > st + 0.6) { const k = (dBers - st) / dBers, mx = x + (q.x - this.pos.x) * k, mz = z + (q.z - this.pos.z) * k; if (this.male(mx, mz, ora) > 0) return; }
    super.passo(dtMs);
  }
}

async function prova() {
  const srv = await avviaServer(o.velocita, { GM_EXTRA: o.vie.map((_, k) => 'inc' + k).join(',') });
  const bots = o.vie.map((via, k) => new BotInc(via, srv.porta, k));
  bots[0].primoBot = true;
  try {
    await Promise.all(bots.map((b) => b.prepara()));
    for (const b of bots) b.chat('/tp fenice');
    await bots[0].dormi(1500);
    for (const b of bots.slice(1)) { bots[0].manda({ t: 'pinv', n: b.nome }); await bots[0].dormi(500); b.manda({ t: 'preply', ok: true }); await bots[0].dormi(400); }
    for (const b of bots) b.chat('/heal');
    await bots[0].dormi(600);
    if (o.unici) { for (const b of bots) for (const e of ['omote', 'nanashi', 'kotoba']) { b.chat('/unico ' + e); await bots[0].dormi(150); } for (const b of bots) b.chat('/heal'); await bots[0].dormi(400); }
    bots[0].chat(`/incursione ${o.chi}${o.sangue ? ' sangue' : ''}`);
    await bots[0].attendi('ingresso nell\'arena', () => bots.every((b) => b.dentro && b.scontro), 15000);
    const t0 = bots[0].ora();
    for (const b of bots) { b.inCorso = true; b.t0 = t0; }
    let ultimo = t0, esito = null, giro = { n: 0, da: t0, vita: 100, morti: 0 };          // `giro`: il tentativo in corso
    const giri = [], capo = () => [...bots[0].mob.values()].find((v) => v.ty === BOSS), quanti = () => bots.reduce((s, b) => s + b.morti, 0);
    while (!esito) {
      const ora = bots[0].ora();
      for (const b of bots) { b.passo(ora - ultimo); if (b.chiuso) throw new Error(b.chiuso); }
      ultimo = ora;
      const c = capo();
      if (c && c.mhp && bots[0].scontro.st === 'lotta') giro.vita = Math.min(giro.vita, Math.round(c.hp / c.mhp * 100));
      if (bots[0].scontro.ten > giro.n) { giri.push(`${giro.vita}% in ${((ora - giro.da) / 1000).toFixed(0)} s, ${quanti() - giro.morti} cadute`); giro = { n: bots[0].scontro.ten, da: ora, vita: 100, morti: quanti() }; for (const b of bots) b.chat(`/item ${b.ginseng} 60`); }          // chi riprova si rifornisce
      if (bots[0].vinta) esito = 'vinta';
      else if (bots[0].scontro && bots[0].scontro.ten >= o.tentativi) esito = 'persa';
      else if ((ora - t0) / 1000 > o.limite) esito = 'tempo';
      await bots[0].dormi(15);
    }
    const q = [...bots[0].mob.values()].find((v) => v.ty === BOSS), cause = {};
    for (const b of bots) for (const [k, v] of Object.entries(b.cause)) cause[k] = (cause[k] || 0) + v / bots.length;
    return { esito, giri, s: (bots[0].ora() - t0) / 1000, vita: q ? Math.round(q.hp / q.mhp * 100) : 0, fase: bots[0].scontro.f, ten: bots[0].scontro.ten, morti: bots.reduce((s, b) => s + b.morti, 0), gin: bots.reduce((s, b) => s + b.pozioni, 0), gar: bots[0].scontro.gar,
      cause: Object.entries(cause).sort((a, b) => b[1] - a[1]).slice(0, 7).map(([k, v]) => `${k} ${v.toFixed(1)}`).join(', ') };
  } finally {
    for (const b of bots) try { b.ws && b.ws.close(); } catch { /* niente */ }
    await new Promise((r) => setTimeout(r, 50));
    srv.chiudi();
  }
}

const t = performance.now();
for (let k = 0; k < o.ripeti; k++) {
  const r = await prova();
  console.log(`${o.chi}${o.sangue ? ' col sangue' : ''}${o.unici ? ' (unici)' : ''} · ${o.vie.length} (${o.vie.join('+')}) · errore ${o.errore}: ${r.esito} in ${r.s.toFixed(0)} s${r.esito !== 'vinta' ? ` (al ${r.vita}%, fase ${r.fase + 1})` : ''}${o.tentativi > 1 ? ` al tentativo ${Math.min(o.tentativi, r.ten + 1)}` : ''} · cadute ${r.morti} · garanzie rimaste ${r.gar} · ginseng ${r.gin}\n     vite perse a testa: ${r.cause}`);
  if (r.giri.length) console.log('     tentativi persi (vita che gli restava, durata): ' + r.giri.join(' · '));
}
console.error(`(${((performance.now() - t) / 1000).toFixed(0)} s reali)`);
process.exit(0);
