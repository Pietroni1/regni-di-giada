#!/usr/bin/env node
// Una PROVA DEL SIGILLO giocata per intero da un gruppo di bot, senza browser: serve a tarare mostri, forze e tempo.
// I bot sono quelli di `npm run farming` (tools/sim/farming.mjs): si mettono in gruppo, il capo apre la Prova dal
// Custode, poi camminano per le stanze come il client (stessi muri, stessi varchi), abbattono i branchi dal più vicino
// finché le forze bastano, tirano le leve che trovano, e affrontano il boss. Interrompono i lanci, escono dai cerchi a
// terra, bevono ginseng sotto il 40% di vita; chi cade rinasce dove la Prova lo rimette (ingresso o Braciere del
// Ritorno) e torna dal gruppo.
//
//   node tools/sim/prova.mjs [--prova giardino|cripta|forgia] [--vie fulmine,arco,ossario] [--livello 45]
//                            [--sigillo 2] [--variante 0] [--velocita 3] [--ripeti 1] [--porte 3970-3975] [--verboso]
//                            [--distratti] (non abbattono per primo chi tiene insieme il branco, e non interrompono)
//
// Riporta: esito, tempo contro il limite, forze, morti, ginseng, e il diario (quando è caduto ogni branco, il boss).
// Il bot ha latenza zero e non sbaglia rotazione: i giocatori veri ci metteranno di più (contare un 30-50% in più).
import { performance } from 'node:perf_hooks';
import { Bot, avviaServer, usaPorte } from './farming.mjs';
import { MOBS, SKILLS, VIE, PROVE } from '../../shared/data.js';
import { LEGAMI, PIANTE, componiPianta, grafoStanze, prossimoPasso, calpestabile, vistaLibera } from '../../shared/prove.js';

function opzioni(argv) {
  const o = { prova: 'giardino', vie: ['fulmine', 'arco', 'ossario'], livello: 0, sigillo: 2, variante: 0, velocita: 3, ripeti: 1, porte: null, verboso: false, distratti: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i], v = () => argv[++i];
    switch (a) {
      case '--prova': o.prova = v(); break;
      case '--vie': o.vie = v().split(',').filter(Boolean); break;
      case '--livello': o.livello = parseInt(v(), 10) || 0; break;
      case '--sigillo': o.sigillo = Math.max(2, parseInt(v(), 10) || 2); break;
      case '--variante': o.variante = parseInt(v(), 10) || 0; break;
      case '--velocita': o.velocita = Math.max(1, Math.min(6, parseFloat(v()) || 3)); break;
      case '--ripeti': o.ripeti = Math.max(1, parseInt(v(), 10) || 1); break;
      case '--porte': o.porte = v(); break;
      case '--verboso': o.verboso = true; break;
      case '--distratti': o.distratti = true; break;
      default: console.error(`Opzione sconosciuta: ${a}`); process.exit(1);
    }
  }
  if (!PROVE[o.prova]) { console.error(`Prove: ${Object.keys(PROVE).join(', ')}`); process.exit(1); }
  if (!o.livello) o.livello = PROVE[o.prova].minLevel;
  return o;
}

// Come cammina il client dentro una Prova (cripta.gd: passo): scivola lungo muri e ostacoli.
function passoClient(ax, az, bx, bz, dg) {
  if (calpestabile(bx, bz, 0.5, dg)) return [bx, bz];
  for (const [ox, oz, r] of dg.ostacoli) {
    const lim = r + 0.26, d = Math.hypot(bx - ox, bz - oz);
    if (d < lim && d > 0.001) {
      const q = [ox + (bx - ox) / d * (lim + 0.01), oz + (bz - oz) / d * (lim + 0.01)];
      if (calpestabile(q[0], q[1], 0.5, dg)) return q;
    }
  }
  if (calpestabile(bx, az, 0.5, dg)) return [bx, az];
  if (calpestabile(ax, bz, 0.5, dg)) return [ax, bz];
  return [ax, az];
}

// Lo stato della Prova visto dal gruppo: la pianta con le porte di adesso, il grafo delle stanze, l'obiettivo.
class Giro {
  constructor(id, variante) { this.id = id; this.v = variante; this.ox = 0; this.oz = 0; this.po = ''; this.meta = null; this.bossAperto = false; this.aggiorna({}); }
  aggiorna(po) {
    const firma = JSON.stringify(po);
    if (firma === this.po) return;
    this.po = firma;
    const aperte = {};
    for (const [k, s] of Object.entries(po)) if (s === 1) aperte[k] = true;
    this.dg = { ...PROVE[this.id], ...componiPianta(this.id, this.v, aperte) };
    this.grafo = grafoStanze(this.dg, 0.35);
  }
  // quante stanze separano due punti locali (Infinity = non collegati)
  salti(ax, az, bx, bz) {
    const R = this.dg.rooms, in_ = (r, x, z) => x >= r[0] && x <= r[2] && z >= r[1] && z <= r[3];
    const da = [], a = new Set();
    for (let i = 0; i < R.length; i++) { if (in_(R[i], ax, az)) da.push(i); if (in_(R[i], bx, bz)) a.add(i); }
    if (!da.length || !a.size) return Infinity;
    const dist = new Array(R.length).fill(-1), coda = [...da];
    for (const i of da) dist[i] = 0;
    while (coda.length) {
      const i = coda.shift();
      if (a.has(i)) return dist[i];
      for (const [j] of this.grafo[i]) if (dist[j] < 0) { dist[j] = dist[i] + 1; coda.push(j); }
    }
    return Infinity;
  }
}

class BotProva extends Bot {
  constructor(via, opt, porta, k, giro) {
    super(via, 'selva', { ...opt, bonus: 0, minuti: 1 }, porta);
    this.utente = 'prova' + k; this.nome = 'Pr' + k + via.slice(0, 7);
    this.giro = giro; this.k = k; this.distratti = opt.distratti;
    this.png = new Map(); this.dg = null; this.dgStart = null; this.party = null; this.invito = false; this.fuori = false;
    this.schiva = null; this.lanci = new Map(); this.notizie = [];
    this.interr = Object.values(SKILLS).find((s) => s.interrupt && s.cls === VIE[via].cls && !s.via) || null;
    this.bossTipo = PROVE[giro.id].boss.type;
  }
  locale() { return [this.pos.x - this.giro.ox, this.pos.z - this.giro.oz]; }
  ricevi(m) {
    if (m.t === 'dg_start') { this.mob.clear(); this.ostili.clear(); this.dgStart = m; }
    super.ricevi(m);
    const ora = this.ora();
    switch (m.t) {
      case 'v': for (const e of m.a || []) if (e.k === 'n') this.png.set(e.id, e); break;
      case 'dg': this.dg = m; break;
      case 'dg_end': this.fuori = true; break;
      case 'party': this.party = m.none ? null : m; break;
      case 'pinv': this.invito = true; break;
      case 'notice': case 'sys': this.notizie.push(m.m); break;
      case 'fx':
        if (!this.dgStart) break;
        if (m.k === 'mcast' && this.mob.get(m.s)) this.lanci.set(m.s, ora + (m.ms || 2500));
        if (m.k === 'mcastend') this.lanci.delete(m.s);
        if (m.k === 'warn' && this.me && !this.me.dead) {
          const dx = this.pos.x - m.x, dz = this.pos.z - m.z, d = Math.hypot(dx, dz);
          let meta = null;
          if (m.in) { if (d > m.r - 1) meta = [m.x + dx / (d || 1) * (m.r - 2.5), m.z + dz / (d || 1) * (m.r - 2.5)]; }
          else if (d < m.r + 0.8) { const k = (m.r + 2) / (d || 1); meta = [m.x + (d ? dx : 1) * k, m.z + (d ? dz : 0) * k]; }
          // si scansa solo se il punto d'arrivo è calpestabile (sennò resta e incassa, come chi è con le spalle al muro)
          if (meta && calpestabile(meta[0] - this.giro.ox, meta[1] - this.giro.oz, 0.5, this.giro.dg)) this.schiva = { x: meta[0], z: meta[1], fino: ora + (m.ms || 1500) + 300 };
        }
        break;
    }
  }
  eligibile(q) {
    if (!q.hp || q.hp <= 0) return false;
    if (q.ty === this.bossTipo && !this.giro.bossAperto) return false;
    const [ax, az] = this.locale(), bx = q.x - this.giro.ox, bz = q.z - this.giro.oz;
    if (Math.hypot(ax - bx, az - bz) > 24) return false;
    return vistaLibera(ax, az, bx, bz, this.giro.dg);
  }
  scegliBersaglio(ora) {
    // con la corazza del boss alzata, prima i suoi servitori
    const sc = (MOBS[this.bossTipo].mecc || {}).scudo;
    if (sc) {
      let best = 0, bd = Infinity;
      for (const [id, q] of this.mob) if (q.ty === sc.add && q.hp > 0) { const d = Math.hypot(q.x - this.pos.x, q.z - this.pos.z); if (d < bd) { bd = d; best = id; } }
      if (best) return best;
    }
    // poi chi tiene insieme il branco (LEGAMI): un gruppo che ha letto l'avviso lo abbatte per primo; --distratti: chi capita
    if (!this.distratti) {
      let best = 0, bd = 20;
      for (const [id, q] of this.mob) if (LEGAMI[q.ty] && this.eligibile(q)) { const d = Math.hypot(q.x - this.pos.x, q.z - this.pos.z); if (d < bd) { bd = d; best = id; } }
      if (best) return best;
    }
    return super.scegliBersaglio(ora);
  }
  camminaVerso(x, z, ora) {
    if (!this.dgStart || this.fuori) return super.camminaVerso(x, z, ora);
    if (ora < this.passoMove) return;
    const dt = Math.min(0.2, (ora - (this.ultimoPasso || ora - 50)) / 1000);
    this.ultimoPasso = ora; this.passoMove = ora + 50;
    const G = this.giro, [ax, az] = this.locale();
    const t = prossimoPasso(ax, az, x - G.ox, z - G.oz, G.dg, G.grafo) || [x - G.ox, z - G.oz];
    const dx = t[0] - ax, dz = t[1] - az, d = Math.hypot(dx, dz);
    if (d < 0.05) return;
    const st = Math.min(d, (this.me.spd || 8) * Math.max(dt, 0.05));
    let [nx, nz] = passoClient(ax, az, ax + dx / d * st, az + dz / d * st, G.dg);
    if (Math.hypot(nx - ax, nz - az) < 0.02) {
      // fermo contro un ostacolo: un passo di lato (da una parte, poi dall'altra)
      this.lato = -(this.lato || 1);
      [nx, nz] = passoClient(ax, az, ax + dz / d * st * this.lato, az - dx / d * st * this.lato, G.dg);
    }
    this.pos = { x: nx + G.ox, z: nz + G.oz };
    this.manda({ t: 'move', x: +this.pos.x.toFixed(2), z: +this.pos.z.toFixed(2), r: +Math.atan2(dx, dz).toFixed(2) });
  }
  passo(dtMs) {
    const ora = this.ora(), me = this.me;
    if (!me) return;
    if (me.dead) {
      this.tMorto += dtMs;
      if (ora >= this.rinasciFino) { this.manda({ t: 'respawn', mode: 'village' }); this.rinasciFino = ora + 1000; }
      return;
    }
    if (this.schiva) {
      if (ora > this.schiva.fino) this.schiva = null;
      else { this.camminaVerso(this.schiva.x, this.schiva.z, ora); return; }
    }
    // interrompe il primo lancio a portata
    if (this.interr && !this.distratti && (this.cds[this.interr.id] || 0) <= ora && (this.blocco[this.interr.id] || 0) <= ora) {
      for (const [id, fino] of this.lanci) {
        const q = this.mob.get(id);
        if (!q || q.hp <= 0 || fino < ora) { this.lanci.delete(id); continue; }
        if (Math.hypot(q.x - this.pos.x, q.z - this.pos.z) <= (this.interr.range === 'weapon' ? 3 : this.interr.range) + 1 && this.eligibile(q)) {
          this.lancia(this.interr.id, ora, id); this.lanci.delete(id); break;
        }
      }
    }
    const id = this.scegliBersaglio(ora);
    if (!id || !this.mob.get(id)) {
      // niente da combattere: verso l'obiettivo del gruppo
      this.tCammino += dtMs;
      const m = this.giro.meta;
      if (m && Math.hypot(m.x + this.giro.ox - this.pos.x, m.z + this.giro.oz - this.pos.z) > 1.5 + this.k * 0.9) this.camminaVerso(m.x + this.giro.ox, m.z + this.giro.oz, ora);
      return;
    }
    super.passo(dtMs);
  }
}

async function prova(opt) {
  const giro = new Giro(opt.prova, opt.variante);
  const srv = await avviaServer(opt.velocita, { GM_EXTRA: opt.vie.map((_, k) => 'prova' + k).join(',') });
  const bots = opt.vie.map((via, k) => new BotProva(via, opt, srv.porta, k, giro));
  const capo = bots[0], diario = [];
  const nota = (t) => { diario.push(t); if (opt.verboso) console.log('   ' + t); };
  try {
    for (const b of bots) await b.prepara();
    // dal Custode, in gruppo
    capo.chat('/tp fenice');
    const cu = await capo.attendi('il Custode', () => [...capo.png.values()].find((e) => e.role === 'custode'), 15000);
    for (const b of bots) b.chat(`/tp ${cu.x.toFixed(1)} ${(cu.z + 2 + b.k * 0.8).toFixed(1)}`);
    await capo.dormi(1200);
    for (const b of bots.slice(1)) {
      capo.manda({ t: 'pinv', id: b.id });
      await b.attendi('invito al gruppo', () => b.invito);
      b.manda({ t: 'preply', ok: 1 });
      await b.attendi('gruppo', () => b.party && b.party.members.some((m) => m.id === b.id));
    }
    capo.chat(`/pianta ${opt.variante}`);
    capo.chat(`/sigillo ${opt.sigillo}`);
    for (const b of bots) b.chat('/heal');
    await capo.dormi(800);
    capo.manda({ t: 'trial', npc: cu.id, a: 'open', p: opt.prova });
    for (const b of bots) await b.attendi('ingresso nella Prova', () => b.dgStart && b.dg, 15000);
    giro.ox = capo.dgStart.ox; giro.oz = capo.dgStart.oz;
    const dgDef = PROVE[opt.prova];
    const t0 = capo.ora();
    for (const b of bots) { b.inCorso = true; b.livelloIniziale = b.me.lvl; }
    const tempo = () => ((capo.ora() - t0) / 1000);
    const mmss = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;
    // obiettivi: i branchi (dal più vicino per stanze), le leve, poi il boss
    const fatti = new Set(), levate = new Set();
    let ultimo = t0, esito = null, forzePrima = 0, bossDa = 0, fermoDa = t0, ultimaMeta = '';
    const limite = dgDef.timeLimit * 2.2;
    while (!esito) {
      const ora = capo.ora();
      for (const b of bots) if (b.chiuso) throw new Error(b.chiuso);
      const st = capo.dg;
      giro.aggiorna(st.po || {});
      if (st.forces !== forzePrima) { nota(`${mmss(tempo())}  forze ${st.forces}%`); forzePrima = st.forces; }
      giro.bossAperto = st.forces >= st.need;
      // dove sta il gruppo: il primo vivo
      const guida = bots.find((b) => b.me && !b.me.dead) || capo;
      const [gx, gz] = guida.locale();
      const liberi = !bots.some((b) => b.me && !b.me.dead && b.scegliBersaglio(ora));
      if (giro.bossAperto) {
        if (!bossDa) { bossDa = ora; nota(`${mmss(tempo())}  forze raggiunte: verso ${dgDef.boss.type}`); }
        giro.meta = { x: giro.dg.boss.x, z: giro.dg.boss.z - 6, n: 'boss' };
      } else {
        // un branco è «fatto» quando il gruppo ci è arrivato e non ha più niente da combattere
        const m = giro.meta;
        if (m && m.n !== 'boss' && liberi && Math.hypot(m.x - gx, m.z - gz) < 4.5) { (m.leva ? levate : fatti).add(m.n); giro.meta = null; }
        if (!giro.meta || giro.salti(gx, gz, giro.meta.x, giro.meta.z) === Infinity) {
          let best = null, bd = Infinity;
          for (const p of giro.dg.packs) {
            if (fatti.has(p.id)) continue;
            const s = giro.salti(gx, gz, p.x, p.z);
            if (s === Infinity) continue;
            const d = s * 30 + Math.hypot(p.x - gx, p.z - gz);
            if (d < bd) { bd = d; best = { x: p.x, z: p.z, n: p.id }; }
          }
          for (const l of giro.dg.leve || []) {
            const lid = l.id || l.porta;
            if (levate.has(lid) || (st.po && st.po[l.porta] === 1)) continue;
            const s = giro.salti(gx, gz, l.x, l.z);
            if (s === Infinity) continue;
            const d = s * 30 + Math.hypot(l.x - gx, l.z - gz) + 15;
            if (d < bd) { bd = d; best = { x: l.x, z: l.z, n: lid, leva: true }; }
          }
          giro.meta = best;
          if (!best) { esito = 'forze non raggiungibili'; break; }
        }
      }
      if (giro.meta && giro.meta.n !== ultimaMeta) { ultimaMeta = giro.meta.n; fermoDa = ora; if (opt.verboso) console.log(`   ${mmss(tempo())}  → ${giro.meta.n}`); }
      // un obiettivo che non si riesce a chiudere in 4 minuti si lascia (un mostro incastrato, un branco già vuoto)
      if (giro.meta && giro.meta.n !== 'boss' && ora - fermoDa > 240000) { nota(`${mmss(tempo())}  lascio ${giro.meta.n}`); (giro.meta.leva ? levate : fatti).add(giro.meta.n); giro.meta = null; }
      for (const b of bots) b.passo(ora - ultimo);
      ultimo = ora;
      if (st.done) esito = st.result ? (st.result.inTime ? `completata in tempo (sigillo +${st.result.oldKl} → +${st.result.newKl})` : `completata fuori tempo (sigillo +${st.result.oldKl} → +${st.result.newKl})`) : 'finita';
      else if (bots.some((b) => b.fuori)) esito = 'fuori';
      else if (tempo() > limite) esito = 'resa';
      await capo.dormi(15);
    }
    const st = capo.dg;
    return {
      esito, secondi: st.elapsed / 1000, limite: st.limit / 1000, penalita: st.penalty / 1000, forze: st.forces, morti: st.deaths,
      boss: st.bossDead ? 0 : st.boss, tBoss: bossDa ? (bossDa - t0) / 1000 : 0,
      ginseng: bots.reduce((s, b) => s + b.pozioni, 0), subiti: bots.map((b) => Math.round(b.subiti)), minVita: bots.map((b) => Math.round(b.minVita * 100)),
      notizie: capo.notizie.filter((n) => /complet|fallit|tempo|sigillo/i.test(n)).slice(-3), diario,
    };
  } finally {
    for (const b of bots) try { b.ws && b.ws.close(); } catch { /* niente */ }
    await new Promise((r) => setTimeout(r, 50));
    srv.chiudi();
  }
}

const opt = opzioni(process.argv.slice(2));
if (opt.porte) { const [a, b] = opt.porte.split('-').map((x) => parseInt(x, 10)); usaPorte(a, b); }
const t = performance.now();
const mm = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;
for (let k = 0; k < opt.ripeti; k++) {
  const r = await prova(opt);
  console.log(`${PROVE[opt.prova].name} +${opt.sigillo} · variante ${opt.variante} · ${opt.vie.join('+')} · livello ${opt.livello}: ${r.esito}` +
    ` · tempo ${mm(r.secondi)} su ${mm(r.limite)} (+${mm(r.penalita)} di penalità) · forze ${r.forze}% · al boss dopo ${mm(r.tBoss)}` +
    `${r.boss ? ` · boss al ${r.boss}%` : ''} · morti ${r.morti} · ginseng ${r.ginseng} · vita minima ${r.minVita.join('/')}% · danni subiti ${r.subiti.join('/')}`);
  if (r.notizie.length) console.log('   ' + r.notizie.join(' | '));
}
console.error(`(${((performance.now() - t) / 1000).toFixed(0)} s reali)`);
process.exit(0);
