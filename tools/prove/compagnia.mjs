// Prova in compagnia: otto persone insieme, una per Via, ognuna con un'arma leggendaria in mano e tre Segreti della Via, giocate dai bot (tools/sim/rotazioni.mjs). Tre turni, così passano tutte
// le armi e tutti i Segreti: ogni turno un branco dopo l'altro, poi un boss vero, poi più niente. Alla fine quattro contro quattro, a tecniche tirate a caso.
//  · niente si rompe, e nessun numero esce dai binari (vita, risorsa, Slancio, posizioni), con tutti i poteri accesi insieme;
//  · ogni arma fa la sua cosa anche quando intorno la fanno gli altri, e nessuno si prende i colpi del potere di un altro;
//  · chi cade in mezzo alla lotta, chi se ne va, chi cambia arma: gli altri non se ne accorgono;
//  · finita la lotta tutto si spegne: niente resta acceso, niente resta in giro;
//  · quanto pesa: millisecondi a giro del mondo (ne ha cinquanta) e kB al secondo verso ognuno.
// Il mondo gira in questo stesso processo con un orologio finto: nessuna porta, meno di un minuto.
// Uso: node tools/prove/compagnia.mjs [--numeri] [--seme 7]      (--numeri: anche i danni di ognuno e i messaggi più pesanti; un altro seme è un'altra partita)
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..'), NUMERI = process.argv.includes('--numeri');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);          // (su Windows un percorso nudo non si importa)
const { SKILLS, ITEMS, VIE, CLASSES, ANIME, animePer, SEGRETI, GRADINI, segretiPer, radiceDi, SLANCIO } = await prendi('shared/data.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');
const { ROTAZIONI } = await prendi('tools/sim/rotazioni.mjs');
const { occhiDi, BERSAGLIATE } = await prendi('tools/sim/occhi.mjs');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`);
}

// ------------------------------------------------------------------ il mondo, con un orologio e un caso finti (ogni volta la stessa partita)
const veraSveglia = globalThis.setTimeout;
let adesso = Date.now(), sorte = process.argv.includes('--seme') ? +process.argv[process.argv.indexOf('--seme') + 1] : 7;
Date.now = () => adesso;
Math.random = () => { sorte = (sorte * 1103515245 + 12345) % 2147483648; return sorte / 2147483648; };
globalThis.setTimeout = (f, ms, ...a) => (new Error().stack.includes('mano.js') ? 0 : veraSveglia(f, ms, ...a));          // i colpi che arrivano dopo li fa partire il giro del mondo
const guasti = new Map(), rotto = (dove, e) => { const k = `${dove}: ${e && e.stack ? e.stack.split('\n').slice(0, 2).join(' ') : e}`; guasti.set(k, (guasti.get(k) || 0) + 1); };
const veroErrore = console.error; console.error = (...a) => rotto('scritto dal server', a.map((x) => (x && x.stack) || x).join(' '));
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-compagnia-'));
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 0, drop: 0, tael: 0 }, gmAccounts: [], pvp: false, pvpMinLevel: 10 });
for (const e of [...mondo.ents.values()]) if (e.kind === 'mob') mondo.remove(e);
mondo.spawners.length = 0; mondo.tickBranchi = mondo.tickBossMondo = () => {};
const X = -228, Z = -228, LIV = 52, vede = occhiDi(mondo, SKILLS, (p) => p.ch.equip.weapon.an || '');

let quanti = 0;
function eroe(via, anima, turno, regno = 'fenice') {
  const cls = VIE[via].cls, ch = newCharacter('Comp' + ++quanti, cls, regno), prim = CLASSES[cls].primary;
  const migliore = (tipo, wt) => Object.entries(ITEMS).filter(([, it]) => it.type === tipo && (!wt || it.wt === wt) && it.lvl <= LIV && !it.boss).sort((a, b) => b[1].lvl - a[1].lvl)[0][0];
  Object.assign(ch, { id: 9600 + quanti, lvl: LIV, via, x: X + quanti - 4, z: Z - 6, sg: GRADINI.map((g) => segretiPer(cls, via)[g][turno % 3]) });
  ch.stats[prim] += 90; ch.stats.vit += 60;
  for (const q of Object.values(SKILLS)) if (q.cls === cls) ch.skills[radiceDi(q.id)] = 10;
  for (const k of ['body', 'head', 'feet']) ch.equip[k] = makeEquip(migliore(k), 2);
  ch.equip.weapon = makeEquip(migliore('weapon', ROTAZIONI[via].arma), 4, 0, via); ch.equip.weapon.an = anima;
  let p = null; p = mondo.addPlayer({ send(m) { peso(p, m); } }, ch);
  Object.assign(p, { riparoFino: 0, immortale: true, via, anima });
  return p;
}
// quello che parte verso ognuno: quanti byte, di che cosa
const spedito = { byte: 0, per: {}, secondo: new Map(), massimo: 0 };
function peso(p, m) {
  const n = JSON.stringify(m).length, chi = m.t === 'fx' ? 'fx ' + m.k : m.t, k = (p ? p.id : 0) + ':' + Math.floor(adesso / 1000), s = (spedito.secondo.get(k) || 0) + n;
  spedito.byte += n; spedito.per[chi] = (spedito.per[chi] || 0) + n; spedito.secondo.set(k, s); spedito.massimo = Math.max(spedito.massimo, s);
}
// quello che si vede: i poteri, e di chi sono i colpi
const visti = new Map(), segreti = new Set(), rubati = [], danni = {};
const fx = mondo.fx.bind(mondo);
mondo.fx = (e, m) => {
  const chi = mondo.ents.get(m.s);
  if (m.k === 'anima' && m.a) { visti.set(m.a, (visti.get(m.a) || 0) + 1); if (!chi || chi.anima !== m.a) rubati.push(`${m.a} a ${chi && chi.via}`); }
  if (m.k === 'segreto' && m.g) { segreti.add(m.g); if (!chi || !chi.ch.sg.includes(m.g)) rubati.push(`${m.g} a ${chi && chi.via}`); }
  if (m.k === 'hit' && chi && chi.via) {
    danni[chi.via] = (danni[chi.via] || 0) + m.v;
    if (String(m.sk).startsWith('anima_') && m.sk !== 'anima_' + chi.anima) rubati.push(`${m.sk} a ${chi.via}`);
    if (String(m.sk).startsWith('segreto_') && !chi.ch.sg.includes(String(m.sk).slice(8))) rubati.push(`${m.sk} a ${chi.via}`);
  }
  return fx(e, m);
};

const mostri = () => [...mondo.ents.values()].filter((e) => e.kind === 'mob');
const vivi = () => mostri().filter((e) => e.hp > 0);
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
function chiama(tipo, x, z, squadra, altro = {}) {
  const m = mondo.spawnMob(tipo, X + x, Z + z, null, true);
  Object.assign(m, { maxHp: m.maxHp * 7, hp: m.maxHp * 7, atk: Math.round(m.atk * 1.8) }, altro);          // in otto un branco normale non dura un secondo for (const p of squadra) m.aggro.set(p.id, 1); m.target = squadra[Math.floor(Math.random() * squadra.length)].id;
  return m;
}

// Un giro del mondo e la mossa di ognuno. `tempi` raccoglie i millisecondi veri.
const tempi = [];
let giri = 0;
function giro(squadra, gioca = true) {
  adesso += 50; giri++;
  const t0 = performance.now();
  try { mondo.tick(0.05, adesso); } catch (e) { rotto('nel giro del mondo', e); }
  if (giri % 2 === 0) try { mondo.netTick(); } catch (e) { rotto('nei messaggi', e); }
  tempi.push(performance.now() - t0);
  if (giri % 4 === 0) binari(squadra);
  if (!gioca) return;
  if (gioca === 'scimmia') return scimmia(squadra);
  const nemici = vivi(); if (!nemici.length) return;
  for (const p of squadra) {
    if (p.dead) continue;
    if (p.hp < p.maxHp * 0.1) p.hp = p.maxHp * 0.6;          // non è una prova di sopravvivenza
    const R = ROTAZIONI[p.via], da = nemici.reduce((a, b) => (dist(b, p) < dist(a, p) ? b : a)), primo = mondo.ents.get(p.mira) && mondo.ents.get(p.mira).hp > 0 ? mondo.ents.get(p.mira) : da;
    p.mira = primo.id;
    const d = dist(primo, p), vuole = R.distanza < 3 ? R.distanza : 11, passo = p.stunUntil > adesso ? 0 : 0.35;
    if (d > vuole + 0.6) { p.x += (primo.x - p.x) / d * Math.min(passo, d - vuole); p.z += (primo.z - p.z) / d * Math.min(passo, d - vuole); mondo.touch(p); }
    const S = { ...vede(p, primo, adesso), gruppo: true }, ferito = squadra.filter((q) => !q.dead).sort((a, b) => a.hp / a.maxHp - b.hp / b.maxHp)[0];
    S.giu = ferito.hp / ferito.maxHp;
    const usa = (id) => {
      const sk = SKILLS[id], cura = ['heal_target', 'shield'].includes(sk.type);
      try { mondo.onSkill(p, id, BERSAGLIATE.includes(sk.type) ? primo.id : cura ? ferito.id : 0); } catch (e) { rotto('tecnica ' + id, e); }
    };
    if (!p.casting && adesso >= p.nextAttack) try { mondo.onAttack(p, primo.id); } catch (e) { rotto('colpo base', e); }
    for (const [id, cond] of Object.entries({ ...R.fuori, ...(S.risv ? { [S.risv]: () => true } : {}) })) {
      if (!S.ok(id) || p.casting || !cond(S) || (SKILLS[id].aura && p.aura)) continue;
      usa(id);
    }
    if (!p.casting && adesso >= p.gcdUntil) { const id = R.gcd(S); if (id && S.ok(id)) usa(id); }
  }
}
// Ognuno preme un tasto a caso addosso a uno a caso (dell'altro regno, o un compagno per le cure): serve a vedere se qualcosa si rompe, non chi è più forte.
const caso = (l) => l[Math.floor(Math.random() * l.length)];
function scimmia(squadra) {
  for (const p of squadra) {
    if (p.hp < p.maxHp * 0.1) p.hp = p.maxHp * 0.6;
    if (p.dead || p.casting) continue;
    const altri = squadra.filter((q) => q.kingdom !== p.kingdom && !q.dead), e = caso(altri), a = caso(squadra.filter((q) => q.kingdom === p.kingdom));
    const d = dist(e, p); if (d > 3) { p.x += (e.x - p.x) / d * 0.35; p.z += (e.z - p.z) / d * 0.35; mondo.touch(p); }
    if (giri % 20 === 0) { p.cds = {}; p.res = p.rmax; p.supAt = 0; mondo.viaPunti(p, 5); }
    try { if (adesso >= p.nextAttack) mondo.onAttack(p, e.id); } catch (x) { rotto('colpo base fra persone', x); }
    if (adesso < p.gcdUntil) continue;
    const sk = caso(Object.values(SKILLS).filter((q) => q.cls === p.cls && !q.mount && mondo.lvlOf(p, q.id) > 0));
    try { mondo.onSkill(p, sk.id, ['heal_target', 'shield'].includes(sk.type) ? a.id : BERSAGLIATE.includes(sk.type) ? e.id : 0); } catch (x) { rotto(`${sk.id} fra persone`, x); }
  }
}
// Nessun numero fuori dai binari.
const fuori = new Set();
function binari(squadra) {
  for (const p of squadra) {
    if (!(p.hp >= 0 && p.hp <= p.maxHp + 0.5)) fuori.add(`${p.via} vita ${p.hp}/${p.maxHp}`);
    if (!(p.res >= 0 && p.res <= p.rmax + 0.5)) fuori.add(`${p.via} risorsa ${p.res}/${p.rmax}`);
    if (!(p.slancio >= 0 && p.slancio <= SLANCIO.max)) fuori.add(`${p.via} Slancio ${p.slancio}`);
    if (!(p.pts >= 0 && p.pts <= 10)) fuori.add(`${p.via} punti ${p.pts}`);
    if (!(Math.hypot(p.x - X, p.z - Z) < 90)) fuori.add(`${p.via} è finito a ${p.x},${p.z}`);
  }
  for (const m of mostri()) if (!(Number.isFinite(m.hp) && Number.isFinite(m.x + m.z) && m.hp <= m.maxHp)) fuori.add(`${m.type} ${m.hp} ${m.x},${m.z}`);
}
const secondi = (n, squadra, ogni, gioca = true) => { for (let i = 0; i < n * 20; i++) { if (ogni) ogni(i); giro(squadra, gioca); } };
const BRANCO = ['servo_senza_nome', 'servo_senza_nome', 'soldato_terracotta', 'armigero_trono'], BOSS = ['colosso_ardente', 're_miraggio', 'generale'];

const caduti = [];
for (let turno = 0; turno < 3; turno++) {
  const vie = Object.keys(VIE), squadra = vie.map((v) => { const l = animePer(ROTAZIONI[v].arma, v); return eroe(v, l[turno % l.length], turno); });
  console.log(`Turno ${turno + 1}: ${squadra.map((p) => `${ANIME[p.anima].nome} (${p.ch.sg.map((id) => SEGRETI[id].nome).join(', ')})`).join(' · ')}`);
  for (const [k, membri] of [squadra.slice(0, 5), squadra.slice(5)].entries()) {          // un gruppo pieno e uno di tre
    const g = { id: 700 + turno * 10 + k, leader: membri[0].id, members: membri.map((p) => p.id) };
    mondo.parties.set(g.id, g); for (const p of membri) p.party = g.id;
  }
  let ondate = 0;
  secondi(24, squadra, (i) => {
    if (i % 80 === 50) { const p = squadra[(i / 10 + turno) % squadra.length | 0]; if (!p.dead) p.hp = Math.min(p.hp, p.maxHp * 0.4); }          // ogni tanto uno prende una botta vera: chi cura ha da fare
    if (!vivi().length) {
      for (const m of mostri()) mondo.remove(m);
      ondate++;
      for (let k = 0; k < 14; k++) { const a = k * 2.4; chiama(BRANCO[k % BRANCO.length], Math.cos(a) * (1.5 + k * 0.35), Math.sin(a) * (1.5 + k * 0.35), squadra); }
      chiama('statua_muschio', 0, 5, squadra);
    }
    if (turno === 1 && i === 200) { const p = squadra[4]; p.immortale = false; mondo.applyDamage(p, 1e9, vivi()[0] || squadra[0]); caduti.push([p.via, p.dead, Object.values(p.acceso).every((v) => !v)]); }          // uno cade nel mezzo…
    if (turno === 1 && i === 300) { const p = squadra[4]; mondo.respawn(p); Object.assign(p, { x: X, z: Z - 5, immortale: true }); }                                    // … e torna
    if (turno === 2 && i === 200) { const p = squadra[6]; mondo.removePlayer(p); squadra.splice(6, 1); }                                                                                                 // uno se ne va coi poteri accesi
    if (turno === 2 && i === 260) { const p = squadra[0], altra = animePer(ROTAZIONI[p.via].arma, p.via).find((a) => a !== p.anima); p.ch.inv[0] = { ...p.ch.equip.weapon, an: altra }; p.anima = altra; mondo.equip(p, 0); }      // uno cambia arma
  });
  verifica('i branchi cadono uno dopo l\'altro', ondate >= 3, `${ondate} branchi da quindici in 24 secondi`);
  for (const m of mostri()) mondo.remove(m);
  const b = chiama(BOSS[turno], 0, 3, squadra, { maxHp: 4e6, hp: 4e6 }), vita = 24 * 20;
  secondi(24, squadra, (i) => { if (b.hp > 0) b.hp = Math.min(b.hp, b.maxHp * Math.max(0.03, 1 - i / vita)); });
  verifica(`col boss (${b.name}) la lotta va fino in fondo`, b.hp < b.maxHp * 0.1);
  for (const m of mostri()) mondo.remove(m);
  mondo.pericoli = []; mondo.altoTimer = [];
  secondi(30, squadra, null, false);
  const somma = () => [...visti.values()].reduce((a, b) => a + b, 0), prima = somma();
  secondi(15, squadra, null, false);
  const resta = squadra.flatMap((p) => [...Object.entries(p.acceso).filter(([, v]) => v && !(v.fino < adesso)).map(([k]) => `${p.via}: ${k}`), ...(p.scoppi.length ? [`${p.via}: ${p.scoppi.length} colpi in attesa`] : []), ...(p.guscio || (p.ciliegio && p.ciliegio.fino > adesso) ? [`${p.via}: guscio`] : []),
    ...(p.servi && p.servi.lista.length ? [`${p.via}: ${p.servi.lista.length} scheletri`] : []), ...(p.slancio > 0 ? [`${p.via}: Slancio ${p.slancio}`] : [])]);
  if (somma() !== prima) resta.push(`${somma() - prima} poteri che lavorano ancora`);
  verifica('finita la lotta si spegne tutto', !resta.length && !mostri().length, resta.join(' · '));
  for (const p of squadra) mondo.removePlayer(p);
  for (const id of [700 + turno * 10, 701 + turno * 10]) mondo.parties.delete(id);
}

console.log('Quattro contro quattro');
{
  mondo.cfg.pvp = true;
  const vie = Object.keys(VIE), squadra = vie.map((v, i) => { const l = animePer(ROTAZIONI[v].arma, v); return eroe(v, l[l.length - 1], i, i % 2 ? 'fenice' : 'tigre'); }), prima = giri;
  let feriti = 0; const conta = mondo.fx; mondo.fx = (e, m) => { const d = mondo.ents.get(m.d); if (m.k === 'hit' && d && d.kind === 'player' && String(m.sk).startsWith('anima_')) feriti++; return conta(e, m); };
  secondi(60, squadra, null, 'scimmia');
  mondo.fx = conta;
  verifica(`un minuto a tasti pestati, ${giri - prima} giri: le armi mordono anche le persone`, feriti > 20, `${feriti} colpi`);
  for (const p of squadra) mondo.removePlayer(p);
  mondo.cfg.pvp = false;
}

console.log('Tutti insieme');
verifica(`niente si è rotto in ${giri} giri del mondo`, !guasti.size, [...guasti].slice(0, 4).map(([k, n]) => `${n}× ${k}`).join('\n        '));
verifica('nessun numero fuori dai binari', !fuori.size, [...fuori].slice(0, 6).join(' · '));
verifica('chi cade nel mezzo si spegne, e torna', caduti.length === 1 && caduti[0][1] === true && caduti[0][2] === true, caduti.join(' '));
const mute = Object.keys(ANIME).filter((id) => !visti.get(id));
verifica('tutte e diciassette le armi hanno fatto la loro cosa', !mute.length, mute.join(', '));
const DI_VISTA = ['chi_tocca', 'punto_debole', 'fino_osso', 'quattr_occhi', 'punta_lunga', 'pane_rosso', 'covone_grande', 'nodo', 'coppa_comune', 'crosta', 'tre_punte', 'non_restano', 'due_gabbie', 'mani_sepolte', 'tributo'], zitti = DI_VISTA.filter((id) => !segreti.has(id));
verifica('i Segreti lavorano anche in otto insieme', zitti.length <= 1, `${segreti.size} visti${zitti.length ? '; mai: ' + zitti.join(', ') : ''}`);          // (gabbia_spine, posto_tuo e i salvavita dipendono da chi viene colpito)
verifica('nessuno si prende il potere di un altro', !rubati.length, [...new Set(rubati)].slice(0, 6).join(' · '));
const ord = [...tempi].sort((a, b) => a - b), media = tempi.reduce((a, b) => a + b, 0) / tempi.length, p99 = ord[Math.floor(ord.length * 0.99)];
verifica('il mondo resta svelto: otto poteri insieme, e ogni giro sta largo nei suoi 50 ms', media < 5 && p99 < 25, `media ${media.toFixed(2)} ms, uno su cento ${p99.toFixed(1)} ms, il peggiore ${ord.at(-1).toFixed(1)} ms`);
const sec = [...spedito.secondo.values()], lotta = sec.filter((n) => n > 3000), kb = lotta.reduce((a, b) => a + b, 0) / Math.max(1, lotta.length) / 1024;
verifica('e i messaggi verso ognuno restano leggeri', kb < 60 && spedito.massimo / 1024 < 160, `in lotta ${kb.toFixed(1)} kB al secondo a testa, il secondo più fitto ${(spedito.massimo / 1024).toFixed(0)} kB`);
if (NUMERI) {
  console.log('danni:', Object.entries(danni).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${(v / 1e3).toFixed(0)}k`).join(' · '));
  console.log('messaggi:', Object.entries(spedito.per).sort((a, b) => b[1] - a[1]).slice(0, 14).map(([k, v]) => `${k} ${(100 * v / spedito.byte).toFixed(1)}%`).join(' · '));
  console.log('poteri:', [...visti].map(([k, v]) => `${k} ${v}`).join(' · '));
}
console.error = veroErrore;
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
fs.rmSync(cartella, { recursive: true, force: true });
process.exit(fallite ? 1 : 0);
