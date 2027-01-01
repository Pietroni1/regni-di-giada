// Gli incontri (shared/incontri.js, server/incontri.js), senza rete e con un orologio finto: ognuno giocato bene e giocato male, da soli e in gruppo.   node tools/prove/incontri.mjs   (pochi secondi)
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const RADICE = path.join(path.dirname(fileURLToPath(import.meta.url)), '../..'), cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'incontri-'));
const prendi = (f) => import(path.join(RADICE, f));
const { World, newCharacter, makeEquip } = await prendi('server/world.js');
const { DB } = await prendi('server/db.js');
const { INCONTRI, datiDi, contando, postoSoldato, postoIncontro, doveSiTocca, postoFila, puntoStrada, lungaStrada, postoCespo, postoCanna, eco, MOBS_INCONTRI } = await prendi('shared/incontri.js');
const { MOBS, ITEMS, CATENA, MISSIONI, BUFFS, BOSS_MONDO } = await prendi('shared/data.js');
const { MAPPE, occupatoMappa, mappaAt } = await prendi('shared/mappe.js');
const { KINGDOMS, CENTER, LUOGHI, heightAt, roadDistance, buildColliders, resolveCollisions } = await prendi('shared/world.js');
let bene = 0, tutte = 0;
const vicino = (a, b, tol) => Math.abs(a - b) <= tol;
const verifica = (che, ok, di_piu = '') => { tutte++; if (ok) bene++; console.log(`  ${ok ? 'si ' : 'NO '} ${che}${di_piu ? `  — ${di_piu}` : ''}`); };

console.log('I dati');
{
  const guai = [];
  for (const [id, D] of Object.entries(INCONTRI)) {
    const m = CATENA.find((q) => q.id === D.mis), o = m && m.ob.find((q) => q.tipo === 'incontro' && q.chi === id);
    if (!m || !o || !m.testo || !m.fine) { guai.push(`${id}: niente missione`); continue; }
    const mostri = [...(D.ondate || []).flat(), ...(D.soste || []).flatMap((s) => s.mob), ...(D.giri || []).flatMap((s) => s.mob), ...[D.sveglia, D.preda, D.chi, D.tira, D.guardie && D.guardie[0]].filter((q) => typeof q === 'string').map((q) => [q, 1])];
    for (const [ty] of mostri) if (!MOBS[ty]) guai.push(`${id}: ${ty} non esiste`); else if (Math.abs(MOBS[ty].lvl - m.liv) > 9) guai.push(`${id}: ${ty} è di livello ${MOBS[ty].lvl}`);
    if (D.posto || D.posti) {          // nel mondo aperto: ogni regno il suo posto, asciutto, sgombro, lontano da villaggi e luoghi
      const urti = buildColliders();
      for (const k of D.posti ? Object.keys(KINGDOMS) : ['fenice']) {
        const Q = datiDi(id, k), P = [postoIncontro(Q), ...(D.pali || []).map((q) => postoIncontro(Q, ...q)), ...(D.fondo ? [-4, 0, 4].map((x) => postoIncontro(Q, x, D.fondo)) : []), ...(D.file ? Array.from({ length: D.file[0] * D.file[1] }, (_, i) => postoSoldato(Q, i)) : [])];
        for (const q of P) { const [x, z] = [resolveCollisions(q.x, q.z, 0.7, urti)].flat().map((v) => v.x ?? v); const via = Array.isArray(resolveCollisions(q.x, q.z, 0.7, urti)) ? Math.hypot(x - q.x, z - q.z) : 0;
          if (via > 0.05 || heightAt(q.x, q.z) < 0.8 || Math.max(Math.abs(q.x), Math.abs(q.z)) > 268) guai.push(`${id} ${k}: (${q.x.toFixed(0)}, ${q.z.toFixed(0)}) non è sgombro`);
          for (const v of Object.values(KINGDOMS)) if (Math.hypot(q.x - v.village.x, q.z - v.village.z) < 62) guai.push(`${id} ${k}: addosso a un villaggio`);
          for (const l of LUOGHI) if (Math.hypot(q.x - l.x, q.z - l.z) < (l.libero || 30)) guai.push(`${id} ${k}: dentro ${l.id}`); }
        if (D.posti && Object.entries(KINGDOMS).some(([j, v]) => j !== k && Math.hypot(P[0].x - v.village.x, P[0].z - v.village.z) < Math.hypot(P[0].x - KINGDOMS[k].village.x, P[0].z - KINGDOMS[k].village.z))) guai.push(`${id} ${k}: è più vicino a un altro regno`);
      }
      if ((o.n || 1) !== (D.tipo === 'calore' ? D.quanti : 1)) guai.push(`${id}: ${o.n} nella missione`);
      continue;
    }
    const punti = [...(D.tipo === 'conta' ? [0, 1, 2, 3].map((i) => postoCespo(D, i)) : []), ...(D.tipo === 'eco' ? D.strada.flatMap((_, k) => Array.from({ length: D.canne }, (_, i) => postoCanna(D, k, i))) : []), postoIncontro(D), ...(D.dove ? [postoIncontro(D, ...D.dove)] : []), ...(D.altrove ? [postoIncontro(D, D.altrove.x, D.altrove.z), postoIncontro(D, ...D.altrove.dove)] : []), ...(D.strada || []).map((q) => postoIncontro(D, ...q)), ...(D.punti || []).map((q) => postoIncontro(D, ...q)), ...(D.quanti ? Array.from({ length: D.quanti }, (_, i) => postoFila(D, i)) : [])], M = MAPPE[D.mappa];
    for (const q of punti) if (mappaAt(q.x, q.z) !== D.mappa || Math.hypot(q.x - M.cx, q.z - M.cz) > M.raggio - 4) guai.push(`${id}: (${q.x - M.cx}, ${q.z - M.cz}) fuori mappa`);
    if (!['fuoco', 'fili'].includes(id)) for (const q of punti) if (occupatoMappa(D.mappa, q.x - M.cx, q.z - M.cz, 0.4)) guai.push(`${id}: (${q.x - M.cx}, ${q.z - M.cz}) dentro un ostacolo`);
    if (D.strada) for (let s = 0; s < lungaStrada(D.strada); s += 1.5) { const q = puntoStrada(D.strada, s); if (occupatoMappa(D.mappa, q.x, q.z, 0.4)) guai.push(`${id}: la strada passa in un ostacolo a ${s} m`); }
    const quante = (D.ondate || D.giri || D.veri || (D.tipo === 'eco' ? D.strada : [1])).length;
    if ((o.n || 1) !== quante) guai.push(`${id}: ${o.n} nella missione, ${quante} qui`);

  }
  for (const [k, q] of Object.entries(MOBS_INCONTRI)) for (const [it] of q.drops) if (!ITEMS[it]) guai.push(`${k}: ${it}`);
  // i boss del mondo si alzano ogni ora: un incontro lì vicino finirebbe in mezzo a loro
  for (const [id, D] of Object.entries(INCONTRI)) for (const [b, B] of Object.entries(BOSS_MONDO)) if (D.mappa && B.luogo === D.mappa && !(D.altrove && D.altrove.se === b && Math.hypot(B.x - D.altrove.x, B.z - D.altrove.z) > 40) && Math.hypot(B.x - D.x, B.z - D.z) < 40) guai.push(`${id}: a ${Math.hypot(B.x - D.x, B.z - D.z).toFixed(0)} m da ${b}`);
  verifica('ognuno ha la sua missione, un posto libero e mostri del suo livello', !guai.length, guai.slice(0, 6).join(' · '));
  const liv = CATENA.map((m) => m.liv), ordine = liv.every((l, i) => !i || l >= liv[i - 1]);
  const buchi = Array.from({ length: 65 - 40 }, (_, i) => 40 + i).filter((l) => !liv.includes(l));
  verifica('la catena resta in ordine di livello', ordine, `senza una missione nuova: ${buchi.join(', ')}`);
}

// ------------------------------------------------------------------ il mondo, con un orologio finto
const veraOra = Date.now;
let adesso = veraOra();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
for (const e of [...mondo.ents.values()]) if (e.kind === 'mob') mondo.remove(e);          // i branchi della zona qui non servono: si guarda l'incontro
mondo.spawners = [];
let quanti = 0;
function eroe(mis, { liv = 62, party = null } = {}) {
  const ch = newCharacter('Inc' + ++quanti, 'lama', 'fenice');
  Object.assign(ch, { id: 8800 + quanti, lvl: liv, via: 'fulmine' });
  ch.equip.weapon = makeEquip(Object.keys(ITEMS).filter((k) => ITEMS[k].wt === 'sword' && ITEMS[k].lvl <= liv).sort((a, b) => ITEMS[b].lvl - ITEMS[a].lvl)[0], 9);
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); } }, ch);
  p.msg = msg; p.gm = true; p.riparoFino = 0; if (party) p.party = party;
  Object.defineProperty(p, 'evade', { get: () => 0, set() {} });          // qui non si schiva per caso: una volta su venticinque il colpo mancava, e la prova con lui
  if (mis) mondo.command(p, `/missione ${mis}`);
  p.dice = (k) => msg.filter((m) => m.t === 'incontro' && (!k || m.k === k));
  p.ap = (id) => mondo.incontroAperto(p, id);
  return p;
}
const mette = (p, q) => { p.x = q.x; p.z = q.z; };
const tocca = (p, id, i) => mondo.handle(p, { t: 'incontro', id, a: 'tocca', i });
function passa(ms, ogni) { const fine = adesso + ms; while (adesso < fine) { adesso += 50; mondo.tick(0.05, adesso); if (ogni) ogni(); } }
const vivi = (I) => mondo.vivi(I);
const muore = (m, p) => { m.hp = 0; mondo.mobDie(m, p); };
const dist2 = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const sano = (p) => { p.hp = p.maxHp; };
const incontro = (p, id) => mondo.incontroDi(p, id);
const via = (...pp) => { for (const p of pp) mondo.removePlayer(p); for (const e of [...mondo.ents.values()]) if (e.kind !== 'npc') mondo.remove(e); };

console.log('Il fuoco nel cranio');
{
  const p = eroe('i43'), D = INCONTRI.fuoco, q = postoIncontro(D); mette(p, { x: q.x + 20, z: q.z });
  tocca(p, 'fuoco'); const no = !incontro(p, 'fuoco'); mette(p, { x: q.x + 2, z: q.z }); tocca(p, 'fuoco'); const I = incontro(p, 'fuoco');
  verifica('si accende solo da vicino', no && !!I && p.dice('acceso').length === 1);
  passa(2000, () => sano(p)); const primi = vivi(I), soffiano = primi.filter((m) => m.inc.fa === 'soffia');
  verifica('arriva la prima ondata: tre soffiano sul fuoco, due vengono addosso', primi.length === 5 && soffiano.length === 3 && soffiano.every((m) => !m.aggro.size) && primi.filter((m) => m.aggro.has(p.id)).length === 2);
  passa(6500, () => sano(p));
  verifica('chi soffia arriva al fuoco senza guardare nessuno, e il fuoco cala', soffiano.every((m) => Math.hypot(m.x - q.x, m.z - q.z) <= D.soffioM && !m.aggro.size) && I.vita < 90, `${Math.round(I.vita)} su cento`);
  const v = I.vita; mondo.hit(p, soffiano[0], 10, {}); passa(1500, () => sano(p));
  verifica('uno colpito smette di soffiare e si volta', soffiano[0].aggro.has(p.id) && soffiano[0].target === p.id);
  for (const m of vivi(I)) muore(m, p); passa(300);
  verifica('caduta l\'ondata il fuoco si riprende e la missione avanza', I.vita > v && p.ap('fuoco').fatto === 1 && p.dice('fuoco').some((m) => m.passata), `da ${Math.round(v)} a ${Math.round(I.vita)}`);
  passa(3000); mette(p, { x: q.x + 45, z: q.z }); passa(26000, () => sano(p));
  verifica('se si va via si spegne, e chi era arrivato sparisce', !incontro(p, 'fuoco') && ![...I.mobs].some((m) => mondo.ents.has(m.id)) && p.dice('fine').at(-1).ok === 0, p.dice('fine').at(-1).m);
  mette(p, { x: q.x + 2, z: q.z }); tocca(p, 'fuoco'); const J = incontro(p, 'fuoco');
  verifica('riacceso, si riparte dall\'ondata dopo', J.onda === 1);
  let colpi = 0; for (let i = 0; i < 40 && incontro(p, 'fuoco'); i++) { passa(1000, () => sano(p)); for (const m of vivi(J)) { muore(m, p); colpi++; } }
  verifica('passate tutte e cinque la missione è fatta', !p.ap('fuoco') && p.dice('fine').at(-1).ok === 1 && mondo.missioneCompleta(MISSIONI.i43, p.ch.mis.att.i43), `${colpi} nemici nelle ultime quattro`);
  via(p);
}
console.log('Uno di troppo');
{
  const p = eroe('i44'), D = INCONTRI.fila; mette(p, postoIncontro(D));
  mondo.handle(p, { t: 'incontro', id: 'fila', a: 'vedo' }); const I = incontro(p, 'fila'), vero = p.dice('fila')[0].vero;
  verifica('chi la guarda riceve quale si muove', I && vero >= 0 && vero < 7);
  const sbagliato = vero === 3 ? 4 : 3; mette(p, { x: postoFila(D, sbagliato).x + 30, z: postoFila(D, sbagliato).z }); tocca(p, 'fila', vero); const lontano = !I.trovato;
  mette(p, postoFila(D, sbagliato)); tocca(p, 'fila', sbagliato); const su = p.dice('sbagliato')[0];
  verifica('toccarne uno sbagliato sveglia lui e i vicini, mai quello vero', lontano && su && su.su.includes(sbagliato) && !su.su.includes(vero) && vivi(I).length === su.su.length && su.su.length >= 2, `${su.su} con ${vero} vero`);
  tocca(p, 'fila', vero); const fermo = !I.trovato; for (const m of vivi(I)) muore(m, p); passa(300); const nuovo = p.dice('fila').at(-1);
  verifica('finché sono in piedi non si tocca altro; poi la fila si rimescola', fermo && nuovo.nuova === 1 && nuovo.vero !== vero && I.vero === nuovo.vero);
  const altro = (I.vero + 2) % D.quanti, da = (i, m) => { const q = postoFila(D, i); return { x: q.x - Math.sin(D.giro) * m, z: q.z - Math.cos(D.giro) * m }; };          // di fronte alla statua, a tanti metri
  mette(p, da(altro, 5.7)); tocca(p, 'fila', altro); const calmo = !I.sveglie;
  mette(p, da(I.vero, 5.7)); tocca(p, 'fila', I.vero);
  verifica('quello vero esce dalla fila di un passo, e si tocca da dove è arrivato; gli altri no', calmo && !!I.trovato);
  passa(6000);
  verifica('trovato quello vero la missione è fatta', !p.ap('fila') && p.dice('trovato').length === 1 && p.dice('fine').at(-1).ok === 1);
  via(p);
}
console.log('Fino al suo posto');
{
  const p = eroe('i46'), D = INCONTRI.ritardatario; mette(p, postoIncontro(D)); tocca(p, 'ritardatario'); const I = incontro(p, 'ritardatario');
  const segue = () => { sano(p); const q = mondo.postoDi(I); mette(p, { x: q.x - 3, z: q.z }); };
  passa(3000, segue); const s = I.s; passa(3000, () => sano(p)); passa(4000, () => sano(p)); const fermo = I.s;
  verifica('cammina se gli si sta vicino, si ferma se si resta indietro', s > 8 && fermo > s && fermo - s < 14 && I.v === 0, `${s.toFixed(0)} m, poi ${fermo.toFixed(0)}`);
  { const da = I.s; passa(2000, segue); const passo = I.s - da, q0 = I.s; passa(1200, () => { sano(p); const q = puntoStrada(D.strada, I.s); mette(p, postoIncontro(D, q.x + Math.sin(q.r) * 4, q.z + Math.cos(q.r) * 4)); });
    verifica('a chi gli passa davanti corre dietro, e lo dice una volta sola', vicino(passo, D.passo * 2, 1.2) && vicino(I.s - q0, D.corre * 1.2, 1.2) && p.dice('dice').filter((m) => m.m === D.davanti).length === 1, `${passo.toFixed(1)} e ${(I.s - q0).toFixed(1)} m, in due secondi e in uno e due decimi`); }
  verifica('la missione dice dov\'è adesso', Math.hypot(mondo.doveMissione(p, MISSIONI.i46, p.ch.mis.att.i46).x - mondo.postoDi(I).x, 0) < 1);
  let soste = 0, dette = 0; for (let i = 0; i < 90 && incontro(p, 'ritardatario') && !I.arrivato; i++) { passa(1000, segue); if (vivi(I).length) { soste++; const f = I.s; passa(500, segue); if (I.s === f) dette++; for (const m of vivi(I)) muore(m, p); } }
  verifica('tre agguati per strada, e durante la lotta aspetta', soste === 3 && dette === 3);
  verifica('dice le sue sei frasi, e arrivato risponde all\'appello', p.dice('dice').filter((m) => m.m !== D.davanti).length === D.dice.length && p.dice('arrivato')[0].m === 'Presente.');
  passa(6000, segue); verifica('… e la missione è fatta', !p.ap('ritardatario') && p.dice('fine').at(-1).ok === 1);
  via(p);
}
console.log('I cinque bracieri');
{
  const p = eroe('i50'), D = INCONTRI.bracieri, qui = (i) => postoIncontro(D, ...D.punti[i]); mette(p, qui(0)); passa(200, () => sano(p)); const I = incontro(p, 'bracieri');
  verifica('il primo si accende passandoci accanto, e due guardie si voltano', I && p.dice('accende').length === 1 && vivi(I).length === 2 && vivi(I).every((m) => m.aggro.has(p.id)));
  mette(p, qui(1)); passa(200, () => sano(p)); mette(p, postoIncontro(D, 0, -68)); passa(D.dura, () => sano(p));
  verifica('chi ci mette troppo li vede spegnersi', p.dice('spegne').length === 2 && !incontro(p, 'bracieri') && p.dice('fine').at(-1).ok === 0);
  const prima = p.msg.length; for (let i = 0; i < 5; i++) { mette(p, qui(i)); passa(3600, () => sano(p)); }
  const f = p.dice('strada')[0], m = f && mondo.ents.get(f.su[0]);
  verifica('tutti e cinque insieme: le guardie si inginocchiano e subiscono di più', f && f.su.length >= 6 && m.stunUntil > adesso && mondo.vulnFrom(m, p) === D.piega && !p.ap('bracieri'), f && `${f.su.length} in ginocchio`);
  verifica('e restano lì, da colpire', f && f.su.every((id) => mondo.ents.has(id)) && p.msg.length > prima);
  via(p);
}
console.log('Le orme all\'indietro');
{
  const p = eroe('i52'), D = INCONTRI.orme, qui = (k) => postoIncontro(D, ...D.strada[k]); mette(p, qui(0)); passa(200); const I = incontro(p, 'orme');
  mette(p, qui(3)); passa(300); const salta = I.k === 1;
  for (let k = 1; k < D.strada.length; k++) { p.r = 0.7; mette(p, qui(k)); passa(200, () => sano(p)); }
  const d = p.dice('dietro')[0], m = I.preda, a = Math.atan2(m.x - p.x, m.z - p.z), dietro = Math.abs(Math.atan2(Math.sin(a - p.r), Math.cos(a - p.r)));
  verifica('si seguono una alla volta, e in fondo lui è alle spalle', salta && d && p.dice('orma').length === D.strada.length - 1 && dietro > 2.6 && m.type === 'passo_indietro', `a ${(dietro * 57.3).toFixed(0)} gradi da dove si guarda`);
  passa(3000, () => sano(p)); verifica('… e attacca', m.target === p.id && m.stunUntil < adesso);
  muore(m, p); passa(300); verifica('caduto lui la missione è fatta', !p.ap('orme') && p.dice('fine').at(-1).ok === 1);
  via(p);
}
console.log('Il Secondo');
{
  const D = INCONTRI.secondo, p = eroe('i54'), o = eroe(null), lui = doveSiTocca(D); lui.z -= 3; mette(p, postoIncontro(D)); tocca(p, 'secondo'); const lontano = !incontro(p, 'secondo'); mette(p, lui); mette(o, lui); tocca(p, 'secondo'); let I = incontro(p, 'secondo'), m = I.m;
  passa(1000, () => sano(p)); const fermo = m.stunUntil > adesso; mondo.hit(p, m, 50, {}); passa(200, () => sano(p));
  verifica('gli si va davanti; colpito mentre si inchina se la lega al dito', lontano && fermo && p.dice('offeso').length === 1 && m.atk === Math.round(MOBS.secondo_trono.atk * D.offesa) && m.stunUntil <= adesso && !p.buffs.some((b) => b.id === 'onore_duello'));
  verifica('gli altri non lo possono toccare', mondo.canAttack(p, m) && !mondo.canAttack(o, m));
  mette(p, postoIncontro(D, 30, 40)); passa(300, () => sano(p)); verifica('chi esce dal campo lo perde', !incontro(p, 'secondo') && !mondo.ents.has(m.id) && p.dice('fine').at(-1).ok === 0);
  mette(p, lui); tocca(p, 'secondo'); I = incontro(p, 'secondo'); m = I.m; passa(D.inchino + 200, () => sano(p));
  verifica('chi aspetta l\'inchino combatte meglio', p.dice('comincia').length === 1 && p.buffs.some((b) => b.id === 'onore_duello' && b.stats.dmgPct === 12) && m.atk === MOBS.secondo_trono.atk && BUFFS.onore_duello.desc.includes('12%'));
  p.dead = true; passa(300); const perso = !incontro(p, 'secondo'); p.dead = false; sano(p); tocca(p, 'secondo'); I = incontro(p, 'secondo'); passa(3200, () => sano(p)); muore(I.m, p); passa(300);
  verifica('cadere lo chiude; batterlo chiude la missione', perso && !p.ap('secondo') && p.dice('fine').at(-1).ok === 1);
  const g = eroe('i54'), re = mondo.spawnMob('colui_che_sedeva', postoIncontro(D).x, postoIncontro(D).z, null, true); re.stunUntil = adesso + 1e9; g.msg.length = 0; passa(1200, () => sano(g));
  const voce = g.msg.filter((q) => q.t === 'mis').at(-1), quella = voce && voce.a.find((q) => q.id === 'i54'); mette(g, lui); tocca(g, 'secondo'); const no = !incontro(g, 'secondo');
  mette(g, postoIncontro(D, D.altrove.dove[0], D.altrove.dove[1] - 3)); tocca(g, 'secondo'); const J = incontro(g, 'secondo');
  verifica('quando sulla terrazza si alza il re, aspetta ai piedi della scala', quella && quella.alt === 1 && Math.abs(quella.dove.z - postoIncontro(D, 0, D.altrove.z).z) < 1 && no && J && Math.abs(J.m.z - postoIncontro(D, ...D.altrove.dove).z) < 1);
  mondo.remove(re); passa(1200, () => sano(g)); verifica('… e quando il re se ne va torna su', !g.msg.filter((q) => q.t === 'mis').at(-1).a.find((q) => q.id === 'i54').alt);
  via(p, o, g);
}
console.log('La fiamma che non si posa');
{
  const D = INCONTRI.fiamma, p = eroe('i58'); mette(p, postoIncontro(D)); p.ch.horse = { lvl: 5, exp: 0 }; tocca(p, 'fiamma'); let I = incontro(p, 'fiamma');
  p.msg.length = 0; mondo.onMount(p); verifica('a cavallo no', p.fiamma === I && !p.mountUntil && p.msg.some((m) => m.t === 'err'));
  const m = mondo.spawnMob('novizio_sommerso', p.x + 1, p.z, null, true); m.aggro.set(p.id, 1); mondo.hit(m, p, 100, {}); const giu = I.vita;
  verifica('ogni colpo preso la abbassa', giu === 100 - D.colpo && p.dice('fiamma').at(-1).giu === 1);
  mondo.hit(m, p, 100, {}); const fitti = I.vita === giu; for (let i = 0; i < 16; i++) { passa(D.ogni + 50, () => sano(p)); if (p.fiamma) mondo.hit(m, p, 100, {}); } passa(200, () => sano(p));
  verifica('… ma non più di una volta ogni sette decimi', fitti);
  verifica('finita la fiamma si torna a riva', !incontro(p, 'fiamma') && !p.fiamma && p.dice('fine').at(-1).ok === 0, p.dice('fine').at(-1).m);
  mondo.remove(m); mette(p, postoIncontro(D)); tocca(p, 'fiamma'); I = incontro(p, 'fiamma'); I.vita = 40; const z0 = MAPPE.lago.cz; let agguati = 0;
  let guardia; for (let z = -127; z < 6 && incontro(p, 'fiamma') && !I.arrivata; z += 3) {
    if (z > -6 && !guardia) { guardia = mondo.spawnMob('guardia_portali', p.x + 2, p.z, null, true); guardia.target = p.id; guardia.spawn = { x: p.x + 25, z: p.z }; }          // insegue, e nessuno l'ha mai colpita; casa sua è più in là
    mette(p, { x: MAPPE.lago.cx, z: z0 + z }); passa(150, () => sano(p)); const l = vivi(I); if (l.length) { agguati++; for (const q of l) muore(q, p); }
  }
  verifica('tre agguati sulla passerella, e chi cade la rialza', agguati === 3 && I.vita > 80, `${Math.round(I.vita)} su cento`);
  const su = p.dice('albero')[0]; verifica('arrivata, chi inseguiva si inginocchia e smette', !!I.arrivata && !p.fiamma && su.su.includes(guardia.id) && guardia.stunUntil > adesso + 7000 && !guardia.aggro.size && !!p.ap('fiamma')); const era = dist2(guardia, p);
  passa(D.sale + 200, () => sano(p)); const fermo = dist2(guardia, p) === era; passa(D.ginocchio - D.sale + 1500, () => sano(p));
  verifica('… e quando si rialza se ne va, senza più guardare nessuno', fermo && !guardia.target && dist2(guardia, p) > era + 3, `${era.toFixed(1)} → ${dist2(guardia, p).toFixed(1)} m`);
  verifica('salita la fiamma fin nella chioma, la missione è fatta', !p.ap('fiamma') && p.dice('albero').length === 1 && p.dice('fine').at(-1).ok === 1 && !p.fiamma);
  via(p);
}
console.log('Un filo per dito');
{
  const D = INCONTRI.fili, q = postoIncontro(D), p = eroe('i61'); mette(p, { x: q.x + 3, z: q.z }); tocca(p, 'fili'); let I = incontro(p, 'fili'); passa(2000, () => sano(p));
  const f = p.dice('fili')[0], tirano = vivi(I).filter((m) => m.inc.fa === 'tira');
  verifica('un filo teso, e chi tira non fa altro', f.su.length === 1 && tirano.length === 1 && !tirano[0].aggro.size && Math.abs(Math.hypot(tirano[0].x - q.x, tirano[0].z - q.z) - D.da) < 0.3 && vivi(I).length === 3);
  mondo.hit(p, tirano[0], 10, {}); const x = tirano[0].x; passa(2000, () => sano(p)); verifica('… neanche se lo si colpisce', tirano[0].x === x);
  muore(tirano[0], p); passa(300, () => sano(p)); verifica('spezzato il filo il dito resta, e la missione avanza', p.dice('spezza').length === 1 && I.persi === 0 && p.ap('fili').fatto === 1);
  for (let i = 0; i < 60 && incontro(p, 'fili'); i++) passa(1000, () => sano(p));
  verifica('chi non fa in tempo perde un dito per filo: a tre la mano si apre', !incontro(p, 'fili') && p.dice('cede').length >= 2 && p.dice('cede').at(-1).persi >= D.cede && p.dice('fine').at(-1).ok === 0, p.dice('cede').map((m) => m.persi).join(', '));
  tocca(p, 'fili'); I = incontro(p, 'fili'); for (let i = 0; i < 60 && incontro(p, 'fili'); i++) { passa(500, () => sano(p)); for (const m of vivi(I)) muore(m, p); }
  verifica('cinque volte e la mano ha retto', !p.ap('fili') && p.dice('fine').at(-1).ok === 1);
  via(p);
}
console.log('Chi ti chiama per nome');
{
  const D = INCONTRI.richiami, q = postoIncontro(D), p = eroe('i31', { liv: 34 }); mette(p, { x: q.x + 1, z: q.z }); tocca(p, 'richiami'); const I = incontro(p, 'richiami'); passa(2200, () => sano(p));
  const giro = () => p.dice('chiamano').at(-1), falso = (m, i = 0) => m.su.filter((c) => c.f)[i], vero = (m) => m.su.find((c) => !c.f), da = giro();
  verifica('alzata la lanterna chiamano in due: uno si è perso davvero', !!I && da.su.length === 2 && da.su.filter((c) => c.f).length === 1 && da.su.every((c) => Math.hypot(c.x - q.x, c.z - q.z) > 13 && Math.hypot(c.x - q.x, c.z - q.z) < 23));
  verifica('chi finge sa il nome di chi ascolta, chi si è perso no', falso(da).m.includes(p.name) && !vero(da).m.includes(p.name) && !da.su.some((c) => /[{}]/.test(c.m)), da.su.map((c) => c.m).join(' / '));
  mette(p, falso(da)); passa(150, () => sano(p)); const su = vivi(I);
  verifica('sotto il mantello sono in tre, e saltano addosso; l\'altro aspetta ancora', p.dice('finto').length === 1 && su.length === 3 && su.every((m) => m.type === 'scimmia_urlatrice' && m.target === p.id) && !!I.chiamano && p.ap('richiami').fatto === 0);
  for (const m of su) muore(m, p); mette(p, vero(da)); passa(150, () => sano(p));
  verifica('trovato quello vero, la missione avanza e chiamano altri', p.dice('vero').length === 1 && p.ap('richiami').fatto === 1 && !I.chiamano);
  mette(p, q); passa(D.respiro + 300, () => sano(p)); const due = giro();
  verifica('le scimmie ripetono: una dice quello che ha detto lui, una fa il nome di qualcuno che si conosce', due.su.length === 3 && due.su.filter((c) => c.f && c.m === D.veri[0].dice).length === 1 && due.su.some((c) => c.f && /Dama Lin|Yun|Mastro Bo/.test(c.m)), due.su.map((c) => c.m).join(' / '));
  for (let i = 0; i < 3; i++) { mette(p, vero(giro())); passa(150, () => sano(p)); if (i === 1) { mette(p, q); passa(D.respiro + 300, () => sano(p)); verifica('all\'ultimo giro ripetono anche i ringraziamenti', giro().su.some((c) => c.f && c.m === D.veri[1].grazie)); } else { mette(p, q); passa(D.respiro + 300, () => sano(p)); } }
  const ancora = !!incontro(p, 'richiami'); passa(D.finale, () => sano(p));
  verifica('riportati tutti e quattro la missione è fatta, dopo un momento', ancora && !p.ap('richiami') && p.dice('fine').at(-1).ok === 1);
  via(p);
}
{
  const D = INCONTRI.richiami, q = postoIncontro(D), p = eroe('i31', { liv: 34 }); let presso = 99, accanto = 99;
  for (let i = 0; i < 40; i++) {          // chi è andato lontano dalla lanterna, quando ne compaiono quattro
    mette(p, { x: q.x + 1, z: q.z }); tocca(p, 'richiami'); const I = incontro(p, 'richiami'); I.g = 3; const a = i * 0.7; mette(p, { x: q.x + Math.sin(a) * 18, z: q.z + Math.cos(a) * 18 }); p.msg.length = 0; passa(D.respiro + 300, () => sano(p));
    const su = p.dice('chiamano').at(-1).su; for (const c of su) { presso = Math.min(presso, Math.hypot(c.x - p.x, c.z - p.z)); for (const o of su) if (o !== c) accanto = Math.min(accanto, Math.hypot(c.x - o.x, c.z - o.z)); }
    mondo.chiudiIncontro(I, false, '');
  }
  verifica('nessuno compare addosso a chi gioca, né accanto a un altro', presso >= D.lontano - 0.1 && accanto >= D.lontano - 0.1, `il più vicino a ${presso.toFixed(1)} m, fra loro ${accanto.toFixed(1)}`);
  via(p);
}
console.log('Il Quattro');
{
  const D = INCONTRI.quattro, q = postoIncontro(D), p = eroe('i32', { liv: 34 }); mette(p, { x: q.x + 9, z: q.z }); passa(300); const no = !incontro(p, 'quattro'); mette(p, q); passa(200, () => sano(p)); const I = incontro(p, 'quattro');
  const conta = () => { let i = 0; while (!(I.posti && I.detti === 3) && i++ < 200) passa(50, () => sano(p)); return I.posti; };
  verifica('l\'imboscata scatta in mezzo alla radura, e lui non si vede', no && !!I && !vivi(I).length && ![...mondo.ents.values()].some((e) => e.type === 'il_quattro'));
  let posti = conta(); const v = p.dice('voce').slice(-3);
  verifica('tre voci da tre canne diverse; la quarta tace', v.map((m) => m.n).join('') === '123' && new Set(v.map((m) => m.i)).size === 3 && !v.some((m) => m.i === posti[3]) && !I.m);
  mette(p, postoCespo(D, posti[3])); passa(100, () => sano(p)); let m = I.m;
  verifica('chi gli va incontro lo trova: in ginocchio, e scoperto', p.dice('preso').length === 1 && !!m && m.stunUntil > adesso + D.giu - 400 && mondo.vulnFrom(m, p) === D.piega && Math.hypot(m.x - postoCespo(D, posti[3]).x, m.z - postoCespo(D, posti[3]).z) < 2);
  m.hp = Math.round(m.maxHp * 0.1); mette(p, q); passa(150, () => sano(p));
  verifica('perso un quarto della vita se ne va, e un colpo grosso non gliene toglie due', !I.m && p.dice('sparisce').length === 1 && I.vita === 0.75 && !mondo.ents.has(m.id));
  conta(); const prima = p.hp = p.maxHp; passa(D.conta + D.attesa[0] + 200); m = I.m;
  verifica('chi resta fermo se lo trova alle spalle', p.dice('spalle').length === 1 && !!m && p.hp < prima * 0.95 && Math.hypot(m.x - p.x, m.z - p.z) < 3 && m.stunUntil < adesso, `${Math.round(100 - p.hp / prima * 100)}% della vita`);
  sano(p); passa(D.fuori + 200, () => sano(p)); verifica('… e dopo un po\' sparisce da sé, con le ferite che ha', !I.m && I.vita <= 0.75 && I.vita > 0.5);
  let frustate = 0; for (let i = 0; i < 4 && !frustate; i++) { mette(p, postoCespo(D, 0)); sano(p); for (let k = 0; k < 160 && !p.dice('frusta').length && !(I.posti && I.detti === 3); k++) passa(50, () => sano(p)); frustate = p.dice('frusta').length; mette(p, q); passa(9000, () => sano(p)); }
  verifica('la canna che ha appena parlato frusta chi le sta sotto', frustate === 1);
  I.vita = 0.25; if (I.m) { mondo.remove(I.m); I.mobs.delete(I.m); I.m = null; } I.posti = null; I.pausa = adesso; posti = conta(); mette(p, postoCespo(D, posti[3])); passa(100, () => sano(p)); muore(I.m, p); passa(200, () => sano(p));
  verifica('caduto all\'ultimo quarto, la missione è fatta', !p.ap('quattro') && p.dice('fine').at(-1).ok === 1);
  via(p); const z = eroe('i32', { liv: 34 }); mette(z, q); passa(300, () => sano(z)); const c = !!incontro(z, 'quattro'); mette(z, { x: q.x + 40, z: q.z }); passa(300, () => sano(z)); verifica('chi esce dalla radura lo perde', c && !incontro(z, 'quattro') && z.dice('fine').at(-1).ok === 0 && !!z.ap('quattro')); via(z);
}
console.log('La prima voce');
{
  const D = INCONTRI.voce, q = postoIncontro(D), p = eroe('i34', { liv: 36 }); mette(p, { x: q.x + 26, z: q.z }); passa(300); const no = !incontro(p, 'voce'); mette(p, { x: q.x + 17, z: q.z }); passa(200, () => sano(p)); let I = incontro(p, 'voce');
  const ciclo = () => { p.msg.length = 0; for (let i = 0; i < 260 && p.dice('voce').length < D.canne - I.rotte.size; i++) passa(50, () => sano(p)); return p.dice('voce'); };
  let v = ciclo();
  verifica('si sente da lontano: parla una, e le altre quattro le vanno dietro', no && !!I && v.length === 5 && v[0].e === 0 && v[0].i === I.vero && v[0].m === D.dice[0] && new Set(v.map((m) => m.i)).size === 5 && v.slice(1).every((m) => m.m === eco(D.dice[0], m.e) && m.m !== D.dice[0]), v.map((m) => m.m).join(' '));
  const accanto = postoCanna(D, 0, (I.vero + 1) % 5); mette(p, { x: accanto.x + 1.9, z: accanto.z }); passa(200, () => sano(p));
  mette(p, { x: accanto.x + 0.5, z: accanto.z }); passa(200, () => sano(p)); mette(p, { x: accanto.x + 5, z: accanto.z }); passa(200, () => sano(p)); mette(p, { x: accanto.x + 0.5, z: accanto.z }); passa(300, () => sano(p)); mette(p, q); passa(100, () => sano(p));
  verifica('passarle accanto, o addosso di corsa, non la spacca: bisogna fermarsi lì', !p.dice('spacca').length && !I.rotte.size && !p.dice('giusta').length);
  const storto = (I.vero + 2) % 5; mette(p, postoCanna(D, 0, storto)); passa(D.sosta + 100, () => sano(p));
  verifica('chi va da una che ripete la spacca, e da dentro escono in due', p.dice('spacca').length === 1 && vivi(I).length === 2 && vivi(I).every((m) => m.type === 'spirito_canna' && m.target === p.id) && I.rotte.has(storto) && I.vero !== storto && p.ap('voce').fatto === 0);
  for (const m of vivi(I)) muore(m, p); mette(p, q); v = ciclo(); verifica('quella spaccata tace', v.length === 4 && !v.some((m) => m.i === storto));
  const viva = postoCanna(D, 0, I.vero); mette(p, { x: viva.x + 2.1, z: viva.z }); passa(100, () => sano(p)); const dove = mondo.doveMissione(p, MISSIONI.i34, p.ch.mis.att.i34), due = postoIncontro(D, ...D.strada[1]);
  verifica('quella giusta si prende da lontano, porta al giro dopo, e la freccia con lei', p.dice('giusta').length === 1 && p.ap('voce').fatto === 1 && I.k === 1 && Math.hypot(dove.x - due.x, dove.z - due.z) < 1);
  mette(p, due); passa(300, () => sano(p)); verifica('al secondo giro qualcuno aspetta', vivi(I).length === 2);
  mette(p, { x: q.x + 150, z: q.z }); passa(9000, () => sano(p)); const perso = !incontro(p, 'voce'); mette(p, { x: due.x + 15, z: due.z }); passa(300, () => sano(p)); I = incontro(p, 'voce');
  verifica('chi se ne va e torna riprende dal giro a cui era', perso && !!I && I.k === 1);
  for (let k = 1; k < 5; k++) { v = ciclo(); if (k === 3) verifica('dal quarto giro le altre ripetono tutto: conta solo chi parla per primo', v.every((m) => m.m === D.dice[3]) && v[0].i === I.vero); for (const m of vivi(I)) muore(m, p); mette(p, postoCanna(D, k, I.vero)); passa(100, () => sano(p)); if (k < 4) mette(p, postoIncontro(D, ...D.strada[k + 1])); }
  const resta = !!incontro(p, 'voce'); passa(D.finale + 300, () => sano(p)); verifica('in fondo la missione è fatta, dopo aver guardato per terra', resta && !p.ap('voce') && p.dice('fine').at(-1).ok === 1);
  via(p);
}
console.log('La faccia più vicina');
{
  const D = datiDi('facce', 'fenice'), p = eroe('i12', { liv: 13 }), L = (x, z) => postoIncontro(D, x, z), finche = (k, ms = 5000, ogni) => { const n = p.dice(k).length; for (let i = 0; i < ms / 50 && p.dice(k).length === n; i++) passa(50, ogni); return p.dice(k).length > n ? p.dice(k).at(-1) : null; };
  p.quietoFino = 0; mette(p, L(0, -60)); const segue = mondo.spawnMob('bandito', L(1, -56).x, L(1, -56).z, null, true); for (let i = 0; i < 40 && !segue.target; i++) passa(50); const inseguiva = segue.target === p.id;
  mette(p, L(0, -20)); segue.x = L(1, -18).x; segue.z = L(1, -18).z; passa(300); const prima = mondo.hostilesAround(p, segue.x, segue.z, 3).includes(segue); verifica('chi inseguiva da prima lascia perdere appena si arriva lì', inseguiva && !segue.target && !segue.aggro.size); mondo.remove(segue);
  verifica('ma finché l\'incontro non comincia i colpi li prendono tutti', prima);
  const no = !incontro(p, 'facce'); p.mounted = true; mette(p, L(0, -2)); passa(200); const I = incontro(p, 'facce');
  verifica('comincia entrando nel campo, e a piedi: cinque arcieri fermi in fondo', no && !!I && !p.mounted && vivi(I).length === 5 && vivi(I).every((m) => m.inc.fa === 'tende' && !m.aggro.size && contando(D, m).z > 50));
  mondo.onMount(p); verifica('lì in sella non ci si torna', !p.mountUntil);
  const estraneo = mondo.spawnMob('bandito', L(4, 2).x, L(4, 2).z, null, true); passa(1500); const quieto = !estraneo.target, largo = mondo.hostilesAround(p, estraneo.x, estraneo.z, 3).includes(estraneo); mondo.applyDamage(estraneo, 1, p, 1); const poi = mondo.hostilesAround(p, estraneo.x, estraneo.z, 3).includes(estraneo); mondo.remove(estraneo);
  verifica('e i colpi che si allargano non vanno a svegliarli; chi si colpisce apposta invece si difende', !largo && poi);
  verifica('chi non c\'entra lascia stare chi sta giocando un incontro', quieto);
  passa(4000); verifica('se in campo non c\'è nessuna faccia non tirano a nessuno', p.dice('tendono').length >= 1 && !p.dice('tirano').length);
  mette(p, L(0, 14)); sano(p); const t1 = finche('tirano'), intera = p.hp === p.maxHp; passa(600); const persa = 1 - p.hp / p.maxHp;
  verifica('chi corre allo scoperto la prende in faccia: un quarto della vita', t1 && t1.chi === p.id && intera && vicino(persa, D.pct / 100, 0.05), `${Math.round(persa * 100)}%`);
  tocca(p, 'facce', 3); const lontano = I.pali[3] === 0; mette(p, L(D.pali[0][0], D.pali[0][1] - 1)); tocca(p, 'facce', 0); sano(p); const t2 = finche('tirano'); passa(600);
  verifica('girato lo spaventapasseri, tirano a lui; e vale una volta sola', lontano && I.pali[0] === 2 && t2 && t2.i === 0 && p.hp === p.maxHp && p.dice('girato').length === 1);
  mette(p, L(D.pali[1][0], D.pali[1][1] - 1)); tocca(p, 'facce', 1); mette(p, L(0, D.pali[1][1] + 6)); sano(p); const t3 = finche('tirano'); verifica('ma conta la più vicina: chi lo supera torna a essere il bersaglio', t3 && t3.chi === p.id && I.pali[1] === 1);
  passa(700, () => sano(p)); for (const i of [2, 3, 4]) { mette(p, L(D.pali[i][0], D.pali[i][1] - 1)); tocca(p, 'facce', i); }
  mette(p, L(0, D.sotto + 1)); passa(300, () => sano(p));
  verifica('sotto di loro posano gli archi lunghi e si combatte', I.mischia && p.dice('mischia').length === 1 && vivi(I).every((m) => !m.inc.fa && m.aggro.has(p.id)));
  for (const m of vivi(I)) muore(m, p); passa(300); verifica('battuti loro la missione è fatta', !p.ap('facce') && p.dice('fine').at(-1).ok === 1); via(p);
  // ogni regno ha il suo campo
  const q = eroe('i12', { liv: 13 }); q.kingdom = q.ch.kingdom = 'drago'; const T = datiDi('facce', 'drago'); mette(q, postoIncontro(T, 0, -2)); passa(200); const J = incontro(q, 'facce'), dove = mondo.doveComincia(q, 'facce');
  verifica('ogni regno ha il suo campo, e la freccia lo sa', J && J.D.qui === T.qui && dist2(dove, { x: T.qui[0], z: T.qui[1] }) < 1); via(q);
  // da lontano: chi li colpisce li fa scendere
  const r = eroe('i12', { liv: 13 }); mette(r, L(0, -2)); passa(200); const K = incontro(r, 'facce'); mondo.applyDamage(vivi(K)[0], 5, r, 1); passa(200); verifica('chi li colpisce da lontano li fa scendere dal rialzo', K.mischia); via(r);
}
console.log('Il viso al suo posto');
{
  const D = datiDi('volti', 'fenice'), p = eroe('i19', { liv: 20 }); mette(p, postoIncontro(D)); tocca(p, 'volti'); const I = incontro(p, 'volti'); passa(900, () => sano(p));
  const c = p.dice('coccio').at(-1); verifica('preso il coccio, comincia a battere per uno dei dodici', !!I && c && c.vero >= 0 && c.vero < 12 && c.g === 0);
  const storto = (c.vero + 5) % 12; tocca(p, 'volti', storto); const no = !p.dice('sveglia').length; mette(p, postoSoldato(D, storto)); tocca(p, 'volti', storto); const su = vivi(I);
  verifica('se non è il suo si sveglia lo stesso, e quello accanto con lui', no && su.length === 2 && su.every((m) => m.type === D.sveglia && m.target === p.id) && I.fuori.size === 2 && !I.fuori.has(c.vero) && p.ap('volti').fatto === 0);
  for (const m of su) muore(m, p); mette(p, postoSoldato(D, c.vero)); tocca(p, 'volti', c.vero);
  verifica('rimesso a quello giusto, si alza e parla', p.dice('torna').length === 1 && p.dice('torna')[0].m === D.dice[0] && p.ap('volti').fatto === 1 && I.messi[0] === c.vero);
  for (let k = 0; k < 2; k++) { passa(D.respiro + 200, () => sano(p)); const v = p.dice('coccio').at(-1).vero; mette(p, postoSoldato(D, v)); tocca(p, 'volti', v); }
  const ancora = p.ap('volti'); verifica('al terzo la missione non è ancora finita: qualcuno viene a vedere', I.messi.length === 3 && ancora && ancora.fatto === 2 && new Set(I.messi).size === 3);
  passa(D.arriva + 300, () => sano(p)); verifica('arriva il Capofila coi suoi', I.capo && vivi(I).length === 5 && p.dice('arrivano').length === 1);
  const vita = vivi(I).reduce((n, m) => n + m.hp, 0); passa(6000, () => sano(p)); const dopo = vivi(I).reduce((n, m) => n + m.hp, 0), colpi = p.dice('colpo');
  verifica('i tre combattono con chi gioca', colpi.length >= 8 && new Set(colpi.map((m) => m.i)).size === 3 && dopo < vita - 300, `${colpi.length} colpi, ${vita - dopo} danni in sei secondi`);
  I.capo.hp = Math.round(I.capo.maxHp * 0.4); passa(200, () => sano(p)); const altri = p.dice('rinforzi').length === 1; muore(I.capo, p); passa(200, () => sano(p));
  verifica('caduto lui, gli altri tornano terra; e dopo un momento la missione è fatta', altri && !vivi(I).length && p.dice('vinto').length === 1 && !!p.ap('volti')); passa(D.finale + 300, () => sano(p)); verifica('i tre guardano il cielo, poi basta', !p.ap('volti') && p.dice('fine').at(-1).ok === 1); via(p);
  // chi cade ricomincia coi visi già rimessi
  const q = eroe('i19', { liv: 20 }); mette(q, postoIncontro(D)); tocca(q, 'volti'); passa(900, () => sano(q)); let J = incontro(q, 'volti'); mette(q, postoSoldato(D, J.vero)); tocca(q, 'volti', J.vero); q.dead = true; passa(300); q.dead = false; sano(q); mette(q, postoIncontro(D)); tocca(q, 'volti'); J = incontro(q, 'volti');
  verifica('chi cade non perde i visi già rimessi', J && J.g === 1 && J.messi.length === 1); via(q);
}
console.log('Nelle tue orme');
{
  const D = datiDi('lacci', 'fenice'), c = postoIncontro(D), p = eroe('i22', { liv: 23 }); let a = 0; mette(p, c); tocca(p, 'lacci'); const I = incontro(p, 'lacci');
  const cammina = (ms, fin = () => false) => { for (let i = 0; i < ms / 50 && !fin(); i++) { a += 8 * 0.05 / 14; mette(p, { x: c.x + Math.sin(a) * 14, z: c.z + Math.cos(a) * 14 }); passa(50); } }, n = (k) => p.dice(k).length;
  passa(9000); verifica('a chi sta fermo non viene', !!I && n('fermo') >= 1 && !n('segue'));
  mette(p, { x: c.x, z: c.z + 14 }); passa(50); cammina(12000, () => n('segue') > 0); const S = I.scie.get(p.id), dietro = S.s - I.s;
  verifica('a chi cammina sì: comincia qualche metro indietro, sulla sua pista', n('segue') === 1 && vicino(dietro, D.dietro[0], 1.6), `${dietro.toFixed(1)} m`);
  cammina(700); const orme = p.dice('orma'), sopra = orme.every((o) => S.punti.some((q) => dist2(o, q) < 0.8)); tocca(p, 'lacci'); cammina(3000, () => n('scatta') > 0); let m = I.m;
  verifica('calpesta le stesse orme, una per una', orme.length >= 4 && sopra, `${orme.length} orme`);
  verifica('il laccio posato dove si è la prende un attimo dopo: ferma, e scoperta', n('laccio') === 1 && n('scatta') === 1 && m && m.stunUntil > adesso + 3500 && mondo.vulnFrom(m, p) === D.piega && dist2(m, p.dice('laccio')[0]) < 0.2 && p.hp === p.maxHp);
  m.hp = Math.round(m.maxHp * 0.6); passa(200); verifica('perso un terzo della vita si strappa e sparisce', n('sparisce') === 1 && p.dice('sparisce')[0].n === 1 && !I.m && vicino(I.vita, 0.6, 0.02));
  sano(p); cammina(25000, () => n('balzo') > 0); const persa = 1 - p.hp / p.maxHp; verifica('chi non posa niente se la trova sulle spalle: un quinto della vita', n('balzo') === 1 && vicino(persa, D.pct / 100, 0.05) && I.m && I.m.target === p.id, `${Math.round(persa * 100)}%`);
  passa(D.resta + 300, () => sano(p)); verifica('poi se ne va da sé', n('sparisce') === 2 && !I.m);
  for (let g = 0; g < 4 && I.vita > 0.34; g++) { const k = n('segue'), z = n('scatta'); cammina(20000, () => n('segue') > k); cammina(300); passa(Math.max(0, I.posato - adesso)); tocca(p, 'lacci'); cammina(3000, () => n('scatta') > z); if (I.m) { I.m.hp = Math.round(I.m.maxHp * 0.3); passa(200, () => sano(p)); } }
  { const k = n('segue'), z = n('scatta'); cammina(20000, () => n('segue') > k); cammina(200); tocca(p, 'lacci'); cammina(3000, () => n('scatta') > z); } m = I.m; const ultimo = !!m; if (m) { m.hp = Math.round(m.maxHp * 0.1); passa(D.libera + 1500, () => sano(p)); }
  verifica('all\'ultimo terzo non scappa più', ultimo && I.m === m && m.hp > 0, `vita ${I.vita.toFixed(2)}`); if (m) muore(m, p); passa(300, () => sano(p)); const resta = !!p.ap('lacci'); passa(D.finale + 300, () => sano(p));
  verifica('presa, e la missione è fatta', n('presa') === 1 && resta && !p.ap('lacci') && p.dice('fine').at(-1).ok === 1); via(p);
}
{
  const D = datiDi('lacci', 'fenice'), c = postoIncontro(D), tempi = [6.5, 8, 11].map((passo) => {
    const p = eroe('i22', { liv: 23 }); let a = 0, t0 = 0; mette(p, c); tocca(p, 'lacci');
    for (let i = 0; i < 900 && !p.dice('balzo').length; i++) { a += passo * 0.05 / 14; mette(p, { x: c.x + Math.sin(a) * 14, z: c.z + Math.cos(a) * 14 }); passa(50); if (!t0 && p.dice('segue').length) t0 = adesso; }
    const s = (adesso - t0) / 1000; via(p); return s;
  });
  verifica('a chi va piano e a chi corre la tigre arriva nello stesso tempo', tempi.every((t) => vicino(t, (D.dietro[0] - D.prende) / D.piu[0], 1.4)), tempi.map((t) => t.toFixed(1)).join(', ') + ' s');
}
console.log('In compagnia');
{
  const D = INCONTRI.fuoco, q = postoIncontro(D), p = eroe('i43', { party: 5 }), a = eroe('i43', { party: 5 }), b = eroe(null, { party: 5 }), c = eroe('i43', { party: 5 }), z = eroe('i43');
  mondo.parties.set(5, { id: 5, leader: p.id, members: [p.id, a.id, b.id, c.id] }); for (const e of [p, a, b, z]) mette(e, { x: q.x + 2, z: q.z }); mette(c, { x: q.x + 120, z: q.z });
  tocca(p, 'fuoco'); tocca(a, 'fuoco'); const I = incontro(p, 'fuoco');
  verifica('un incontro solo per tutto il gruppo; chi non è del gruppo ha il suo', mondo.incontri.size === 1 && incontro(a, 'fuoco') === I && !incontro(z, 'fuoco') && b.dice().length > 0 && !z.dice().length);
  for (let i = 0; i < 40 && incontro(p, 'fuoco'); i++) { passa(500, () => { for (const e of [p, a, b, z]) sano(e); }); for (const m of vivi(I)) muore(m, a); }
  verifica('vale per i compagni che hanno la missione e sono lì', !p.ap('fuoco') && !a.ap('fuoco') && !!c.ap('fuoco') && !!z.ap('fuoco'));
  tocca(z, 'fuoco'); const J = incontro(z, 'fuoco'); passa(2500, () => sano(z)); mondo.removePlayer(z); verifica('chi esce dal mondo lo chiude', J && !mondo.incontri.size && ![...mondo.ents.values()].some((e) => e.inc && e.inc.I === J));
  mondo.players.delete(z); via(p, a, b, c);
  const g = eroe(null, { liv: 40 }); mondo.comandoIncontro(g, ['fiamma']); verifica('/incontro id: livello, missione e posto', g.lvl === 58 && !!g.ap('fiamma') && Math.hypot(g.x - postoIncontro(INCONTRI.fiamma).x, g.z - postoIncontro(INCONTRI.fiamma).z) < 12);
  via(g);
}
console.log('Quasi in fondo');
{
  // `/incontro quasi`: ognuno al suo ultimo passo, e da lì si finisce giocandolo
  const finiti = [], male = []; let giroP = 0;
  for (const id of Object.keys(INCONTRI)) {
    const D = datiDi(id, 'fenice'), p = eroe(D.mis);
    if (D.tipo === 'corsa') mette(p, postoIncontro(D, ...D.punti[0])); else if (D.tipo === 'orme') mette(p, postoIncontro(D)); else mette(p, doveSiTocca(D));
    if (D.tipo === 'fila') mondo.handle(p, { t: 'incontro', id, a: 'vedo' }); else tocca(p, id);
    passa(300, () => sano(p)); const I = incontro(p, id); if (!I) { male.push(id); continue; }
    mondo.command(p, '/incontro quasi');
    if (D.tipo === 'fila') { if (Math.hypot(p.x - postoFila(D, I.vero).x, p.z - postoFila(D, I.vero).z) < 4) tocca(p, id, I.vero); }
    else if (D.tipo === 'corsa') mette(p, postoIncontro(D, ...D.punti.at(-1)));
    else if (D.tipo === 'orme') mette(p, postoIncontro(D, ...D.strada.at(-1)));
    else if (D.tipo === 'fiamma') mette(p, postoIncontro(D, ...D.fine));
    for (let i = 0; i < 60 && incontro(p, id); i++) {
      if (D.tipo === 'cammino') mette(p, mondo.postoDi(I));
      if (D.tipo === 'richiami' && I.chiamano) mette(p, I.chiamano.find((c) => c.vero));
      if (D.tipo === 'conta' && I.posti && I.detti === 3) mette(p, postoCespo(D, I.posti[3]));
      if (D.tipo === 'eco' && I.parlato) mette(p, postoCanna(D, I.k, I.vero));
      if (D.tipo === 'bersagli') mette(p, postoIncontro(D, 0, D.sotto + 1));
      if (D.tipo === 'calore' && I.vero >= 0) { mette(p, postoSoldato(D, I.vero)); tocca(p, id, I.vero); }
      if (D.tipo === 'caccia' && !I.m) { for (let j = 0; j < 90 && !I.m; j++) { const a = (giroP += 0.03); mette(p, postoIncontro(D, Math.sin(a) * 14, Math.cos(a) * 14)); passa(50, () => sano(p)); if (I.stato === 'segue') tocca(p, id); } }
      passa(500, () => sano(p)); mondo.command(p, '/incontro abbatti'); passa(60); }
    (p.ap(id) ? male : finiti).push(id); via(p);
  }
  verifica('/incontro quasi e /incontro abbatti: tutti a un passo dalla fine, e il finale è quello vero', finiti.length === Object.keys(INCONTRI).length && !male.length, male.join(', '));
}
verifica('nessun passo del giro è inciampato', !mondo.guasti || !mondo.guasti.size, mondo.guasti && [...mondo.guasti.keys()].join(' · '));
console.log(`${bene}/${tutte} verifiche riuscite`);
fs.rmSync(cartella, { recursive: true, force: true });
process.exit(bene === tutte ? 0 : 1);
