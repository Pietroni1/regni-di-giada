// L'ultimo livello (shared/ultimo.js): la barra che aspetta al 64, la campana che fa salire, il drago che scende con la Suprema. Metodi aggiunti a World (installaUltimo in fondo a server/world.js).
import { ULTIMO, MAX_LEVEL, expToNext } from '../shared/data.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10;

const metodi = {
  // Chi può passare: ha risposto a Tegata e ha suonato la campana almeno una volta.
  puoUltimo(p) { return !!(p.ch.mis && p.ch.mis.risposta && p.ch.campana); },
  // Al 64 con la barra piena si aspetta. In cima non serve più a niente. In tutti e due i casi l'esperienza dei premi diventa tael.
  barraFerma(p) { return p.lvl >= MAX_LEVEL || (p.lvl === MAX_LEVEL - 1 && !this.puoUltimo(p) && p.ch.exp >= expToNext(p.lvl)); },
  // La barra si è appena riempita: si dice una volta sola che cosa manca.
  avvisaBarra(p) {
    if (p.ch.ferma) return;
    p.ch.ferma = 1;
    this.send(p, { t: 'notice', m: 'Barra piena: l\'ultimo livello è in fondo alla storia.' });
    this.sys(p, ULTIMO.piena);
  },
  // La prima volta che si suona: il livello arriva mentre le lanterne salgono, a barra piena o no.
  ultimoAllaCampana(p) { if (p.lvl === MAX_LEVEL - 1) p.salgoAt = NOW() + ULTIMO.fra; },
  // Da addPlayer. Chi era già oltre il 65 (prima si saliva fino al 99) torna al 65, coi punti di un 65: quelli già spesi restano dove sono, si tolgono solo i non spesi.
  ultimoEntra(p) {
    const ch = p.ch, troppi = ch.lvl - MAX_LEVEL;
    if (troppi > 0) {
      ch.lvl = p.lvl = MAX_LEVEL; ch.exp = 0;
      ch.statPts = Math.max(0, (ch.statPts || 0) - troppi * 3); ch.skillPts = Math.max(0, (ch.skillPts || 0) - troppi);
      this.recalc(p); p.selfDirty = true;
    }
    if (p.lvl === MAX_LEVEL - 1 && this.puoUltimo(p) && ch.exp >= expToNext(p.lvl)) p.salgoAt = NOW() + 5000;          // era uscito a metà dei rintocchi
  },
  tickUltimo(t) {
    for (const p of this.players) {
      if (!p.salgoAt || t < p.salgoAt || p.dead) continue;
      p.salgoAt = 0;
      if (p.lvl !== MAX_LEVEL - 1 || !this.puoUltimo(p)) continue;
      p.ch.exp = expToNext(p.lvl);
      this.gainExp(p, 0);
      this.sys(p, ULTIMO.passa);
      this.broadcast({ t: 'sys', m: ULTIMO.tutti.replace('{n}', p.name) });
    }
  },
  // Dopo una tecnica (resolveSkill): se era la Suprema di chi è in cima, il drago cala sul bersaglio, o sul nemico più vicino fra quelli con cui si sta battendo.
  dragoDopo(p, c) {
    if (p.lvl < MAX_LEVEL || !c.sk.sup || p.dead) return;
    const D = ULTIMO.drago, e = c.target && this.canAttack(p, c.target) ? c.target : this.inLotta(p, p.x, p.z, 16, 1)[0], qui = e || p;
    this.fx(p, { k: 'drago', s: p.id, d: e ? e.id : 0, x: r1(qui.x), z: r1(qui.z), ms: D.ms });
    if (!e) return;
    this.scoppia(p, D.ms, () => {
      const x = e.hp > 0 ? e.x : qui.x, z = e.hp > 0 ? e.z : qui.z;
      for (const q of this.inLotta(p, x, z, D.raggio, D.quanti)) if (this.canAttack(p, q)) this.hit(p, q, Math.max(p.atk, p.matk) * D.mult * (1 + (p.dmgPct + this.vulnFrom(q, p)) / 100), { sk: 'drago', aoe: true, servo: true });
    });
  },
};

export function installaUltimo(World) { Object.assign(World.prototype, metodi); }
