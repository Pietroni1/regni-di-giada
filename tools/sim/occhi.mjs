// Che cosa vede un bot che gioca nello stesso processo del mondo (veloce.mjs, tools/prove/compagnia.mjs): lo stato S che aspettano le rotazioni di rotazioni.mjs.
// Chi gioca dalla rete vera (simula, farming, prova, boss) lo legge dai messaggi: `Occhi`, in rotazioni.mjs.
export const BERSAGLIATE = ['strike', 'aoe_target', 'debuff', 'taunt', 'cavalca'];

export function occhiDi(mondo, SKILLS, anima = () => '') {
  return function vede(p, primo, t) {
    const bl = (id) => { const b = p.buffs.find((q) => q.id === id); return b ? b.until - t : 0; };
    const vivi = [...mondo.ents.values()].filter((e) => e.kind === 'mob' && e.hp > 0), vicino = (e, m) => Math.hypot(e.x - p.x, e.z - p.z) <= m;
    const ferito = (e) => e.dots.some((d) => d.src === p.id && d.sid === 'ferita'), maturo = (e) => mondo.maturo(p, e);
    const segnati = vivi.filter((e) => mondo.marchiDi(e, p));
    return {
      sup: (Object.values(SKILLS).find((s) => s.sup && s.cls === p.cls && (!s.via || s.via === p.ch.via)) || {}).id, risv: (Object.values(SKILLS).find((s) => s.risveglio && s.cls === p.cls && (!s.via || s.via === p.ch.via)) || {}).id,
      pts: p.pts, res: p.res, rmax: p.rmax, vita: p.hp / p.maxHp, multi: vivi.length >= 3, quanti: vivi.filter((e) => vicino(e, 5.9)).length, par: {}, ultimoBase: p.ultimoBase,
      b: bl, sa: (id) => mondo.lvlOf(p, id) > 0, eta: () => Infinity,
      ok: (id) => { const sk = SKILLS[id]; return !!sk && mondo.lvlOf(p, id) > 0 && (p.cds[id] || 0) <= t && !mondo.checkSkill(p, sk, 1, BERSAGLIATE.includes(sk.type) ? primo.id : 0).err; },
      marchi: mondo.marchiDi(primo, p), legato: !!mondo.marchiDi(primo, p), maturo: maturo(primo), ferito: ferito(primo), lungo: !!(primo.d.boss || primo.d.dummy),
      carichi: segnati.filter((e) => vicino(e, 14)).length, fili: segnati.length, maturi: vivi.filter((e) => vicino(e, 6) && maturo(e)).length, feriti: vivi.filter((e) => ferito(e) && vicino(e, 14)).length,
      frecce: mondo.frecceFuori ? mondo.frecceFuori(p) : 0, servi: p.servi ? (p.servi.lista || []).length : 0, giu: p.hp / p.maxHp, gruppo: false, anima: anima(p), seg: (id) => !!mondo.segretiDi && mondo.segretiDi(p).ha.has(id),
    };
  };
}
