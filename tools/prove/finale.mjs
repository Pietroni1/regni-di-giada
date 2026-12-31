// Prova del finale della storia (note/finale.md): le sei missioni, il Registro con la quarta pagina, le mosse di Tegata, la domanda (tasto, chat, silenzio), i due finali, la campana.
// Il mondo gira nello stesso processo con un orologio finto: nessuna porta, pochi secondi.
// Uso: node tools/prove/finale.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { ITEMS, TITOLI, MOBS, CATENA, BUFFS } = await prendi('shared/data.js');
const { INCURSIONI, INCURSIONI_IDS, MANO, daMano, dentroForma, FIRMA_RE, IMPRONTE } = await prendi('shared/incursioni.js');
const { FINALE, CAMPANA } = await prendi('shared/finale.js');
const { campanaDi } = await prendi('server/missioni.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-finale-'));
let adesso = Date.now();
Date.now = () => adesso;
const db = new DB(path.join(cartella, 'finto.json'));
const mondo = new World(db, { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
const passa = (s, ogni) => { for (let i = 0; i < Math.round(s * 20); i++) { adesso += 50; mondo.tick(0.05, adesso); ogni?.(); } };
let conta = 9900;
const posta = [];
const guida = [...mondo.ents.values()].find((e) => e.kind === 'npc' && e.role === 'guida');
const dove = (id) => CATENA.findIndex((m) => m.id === id);
const TRE = { omote: { n: 1, tempo: 400, giorno: 1 }, nanashi: { n: 1, tempo: 400, giorno: 1 }, kotoba: { n: 1, tempo: 400, giorno: 1 } };
// `a`: a che missione è; `vinti`: chi ha già battuto; `r`: che cosa ha già risposto
function chi({ a = 'n10', vinti = TRE, r = '', liv = 64, nome = 'Prova' + conta } = {}) {
  const ch = newCharacter(nome, 'lama', 'fenice');
  Object.assign(ch, { id: conta++, lvl: liv, via: 'fulmine', x: guida.x + 1, z: guida.z + 1, incursioni: structuredClone(vinti) });
  const p = mondo.addPlayer({ send(m) { posta.push({ ...m, per: ch.id, quando: adesso }); } }, ch);
  const s = mondo.statoMissioni(p);
  s.cat = dove(a); s.att = { [a]: { p: CATENA[dove(a)].ob.map(() => 0) } };
  if (r) s.risposta = r;
  Object.assign(p, { x: guida.x + 1, z: guida.z + 1, immortale: true });
  passa(0.2);
  return p;
}
const inc = (k, p) => posta.filter((m) => m.t === 'inc' && m.k === k && (!p || m.per === p.ch.id));
const esce = (...l) => { for (const p of l) mondo.removePlayer(p); passa(0.2); posta.length = 0; if (mondo.registri) mondo.registri.clear(); };
const entra = (ps) => { const i = mondo.avviaIncursione('tegata', ps); passa(0.3); return i; };
const fermo = (i, fase = 0) => { i.inc.stato = 'lotta'; i.inc.fase = fase; i.inc.da = adesso; i.inc.prossima = adesso + 1e7; i.inc.colpoAt = adesso + 1e7; i.inc.voceAt = adesso + 1e7; };       // la lotta c'è, ma le mosse le chiama la prova
const metti = (i, p, x, z) => { p.x = i.ox + x; p.z = i.oz + z; };

console.log('I dati');
{
  verifica('sei missioni in fondo alla catena, in ordine', ['n06', 'n07', 'n08', 'n09', 'n10', 'n11'].every((id, k) => dove(id) === CATENA.length - 6 + k), `${CATENA.length} in tutto`);
  verifica('Tegata non è fra i tre del Registro di sempre, e non ha la Firma di Sangue', !INCURSIONI_IDS.includes('tegata') && INCURSIONI_IDS.length === 3 && !INCURSIONI.tegata.sangue);
  const gd = fs.readFileSync(path.join(RADICE, 'godot/script/incursione.gd'), 'utf8'), glsl = fs.readFileSync(path.join(RADICE, 'godot/shader/mano.gdshaderinc'), 'utf8');
  const dita = JSON.parse(/const DITA := (\[\[.*\]\])/.exec(gd)[1]);
  verifica('la mano è la stessa sul server e nel client', JSON.stringify(dita) === JSON.stringify(MANO.dita) && MANO.dita.every((d) => glsl.includes(d.slice(0, 2).map((v) => v.toFixed(2)).join(', '))));
  const f = { f: 'mano', x: 3, z: -2, r: 4.7, a: 0.7, s: -1 };
  verifica('e ha palmo, dita e i vuoti fra un dito e l\'altro', dentroForma(f, 3, -2) && [-1, 1].every((s) => { const g = { ...f, a: 0, s, x: 0, z: 0 }, u = (x, z) => dentroForma(g, x * 4.7 * s, z * 4.7); return u(-0.10, 0.9) && u(0.17, 0.9) && !u(0.04, 1.05) && !u(0.45, 1.05) && !u(0, -0.7); }));
  verifica('chi ha titolo, trofeo e favore delle campane nelle tabelle', ['proprio_pugno', 'ha_detto_no', 'garante'].every((t) => TITOLI[t]) && ITEMS.trofeo_tegata && BUFFS.campane);
  verifica('il coro del «No» sono quattordici voci, come dice Nanashi', FINALE.no.coro.length === 14 && FINALE.no.dopo[0][1].startsWith('Quattordici'));
  const testi = CATENA.slice(-6).flatMap((m) => [m.testo, ...(typeof m.fine === 'string' ? [m.fine] : Object.values(m.fine)), ...m.ob.map((o) => o.testo + (o.dice || ''))]);
  verifica('nelle missioni nuove nessun participio che scelga il genere di chi gioca', !testi.some((t) => /\b(sei|ti sei) (stat|arrivat|venut|andat|rimast|tornat)[oa]\b/i.test(t)));
}

console.log('Il Registro');
{
  const zero = chi({ a: 'n05', vinti: {} }), uno = chi({ a: 'n06', vinti: { omote: TRE.omote } }), tre = chi();
  const apri = (p) => { posta.length = 0; mondo.onIncursione(p, { a: 'firma', npc: guida.id, id: 'omote', s: 0 }); const m = inc('registro', p).at(-1); mondo.onIncursione(p, { a: 'ritira', npc: guida.id }); return m; };
  verifica('la quarta pagina: prima non si vede, dopo il primo si legge, dopo i tre si apre', apri(zero).quarta === 0 && apri(uno).quarta === 1 && apri(tre).quarta === 2);
  posta.length = 0; mondo.onIncursione(uno, { a: 'firma', npc: guida.id, id: 'tegata', s: 0 });
  verifica('chi ne ha battuto uno solo non la apre', posta.some((m) => m.t === 'err' && /tutti e tre/.test(m.m)) && !inc('registro', uno).at(-1)?.mia);
  mondo.onIncursione(tre, { a: 'firma', npc: guida.id, id: 'tegata', s: 0 }); mondo.onIncursione(uno, { a: 'firma', npc: guida.id, id: 'tegata', s: 0 });
  verifica('ma può seguire chi l\'ha aperta', inc('registro', uno).at(-1).mia === 1 && inc('registro', uno).at(-1).firme.length === 2);
  esce(zero, uno, tre);
}

console.log('Le mosse');
{
  const a = chi(), i = entra([a]);
  fermo(i, 1); metti(i, a, 0, 0); posta.length = 0; let dura = mondo.m_impronte(i); passa(dura / 1000 + 0.3);
  const orme = inc('impronta');
  verifica('le mani calano dove si sta e lasciano l\'impronta', orme.length >= 2 && i.inc.impronte.length === orme.length && Math.hypot(orme[0].x, orme[0].z) < 0.5, `${orme.length} impronte`);
  const colpi = posta.filter((m) => m.t === 'fx' || m.t === 'dmg').length; metti(i, a, 0, 0); const prima = a.hp = a.maxHp; posta.length = 0; dura = mondo.m_incasso(i); passa(dura / 1000 + 0.2);
  verifica('l\'incasso colpisce chi è rimasto sopra, e poi si asciugano', a.hp < prima && i.inc.impronte.length === 0 && inc('incasso').length === 1, `${prima} → ${a.hp}`);
  verifica('senza impronte non c\'è incasso', mondo.m_incasso(i) === 0);
  for (let k = 0; k < 7; k++) { mondo.m_impronte(i); passa(4.2); }
  verifica(`sul foglio non ne restano mai più di ${IMPRONTE.max}`, i.inc.impronte.length <= IMPRONTE.max && inc('asciuga').length > 0, String(i.inc.impronte.length));
  // chi si sposta non si fa male: il giro largo prima lontano e poi vicino, i sigilli, la pagina
  const schiva = (mossa, fase) => {
    fermo(i, fase); a.hp = a.maxHp; const zone = []; posta.length = 0; const d = mondo[mossa](i); let j = 0;
    passa(d / 1000 + 0.4, () => {
      for (; j < posta.length; j++) if (posta[j].t === 'inc' && posta[j].k === 'zona') zone.push(posta[j]);
      const vive = zone.filter((z) => z.quando + z.ms > adesso - 60 && z.quando + z.ms < adesso + 1000);          // quello che sta per cadere
      if (!vive.some((z) => dentroForma(z, a.x - i.ox, a.z - i.oz))) return;
      let b = null;
      for (let x = -20; x <= 20; x += 1.5) for (let z = -20; z <= 20; z += 1.5) if (!vive.some((q) => dentroForma(q, x, z))) { const l = Math.hypot(x - a.x + i.ox, z - a.z + i.oz); if (!b || l < b.l) b = { x, z, l }; }
      if (b) metti(i, a, b.x, b.z);
    });
    return a.hp;
  };
  for (const [m, f] of [['m_fendente', 1], ['m_fendente', 4], ['m_falciata', 3], ['m_timbri', 4], ['m_piega', 0], ['m_piega', 3], ['m_suprema', 3], ['m_mille', 3], ['m_mille', 4]]) { metti(i, a, 2, 3); const h = schiva(m, f); verifica(`${m.slice(2)} (fase ${f + 1}): c'è sempre un posto dove stare`, h === a.maxHp, `${h}/${a.maxHp}`); }
  metti(i, a, FIRMA_RE.x, FIRMA_RE.z); a.hp = a.maxHp; fermo(i, 3); passa(mondo.m_suprema(i) / 1000 + 0.2); const salvo = a.hp; metti(i, a, 12, 8); passa(mondo.m_suprema(i) / 1000 + 0.2);
  verifica('la tua Suprema: sulla firma del re non tocca, fuori quasi uccide', salvo === a.maxHp && a.hp < a.maxHp * 0.4, `${salvo} → ${a.hp}`);
  a.hp = a.maxHp; mondo.m_firme(i); passa(0.4);
  const firme = [...i.mobs].map((id) => mondo.ents.get(id)).filter((e) => e && e.type === 'esa_firma');
  verifica('le firme camminano, dagli orli', firme.length === 4 && firme.every((e) => Math.max(Math.abs(e.x - i.ox), Math.abs(e.z - i.oz)) > 12), String(firme.length));
  esce(a);
}

console.log('Gli atti');
{
  verifica('sono cinque, e l\'ultimo comincia quando gli resta poco', MOBS.esa_tegata.mecc.fasi.length === 5 && MOBS.esa_tegata.mecc.fasi[4].sotto < 0.2);
  const a = chi(), b = chi(), i = entra([a, b]);
  // un, due, tre
  fermo(i, 2); metti(i, a, 2, 2); metti(i, b, -8, -8); a.immortale = b.immortale = true; a.hp = a.maxHp; b.hp = b.maxHp; posta.length = 0;
  const mira = mondo.miraInc; mondo.miraInc = () => []; const dura = mondo.m_conta(i), P = inc('conta', a)[0] || null; verifica('una conta alla volta', mondo.m_conta(i) === 0 && inc('conta', a).length === 1); let passo = 0; const t0 = adesso;
  passa(dura / 1000 + 0.3, () => { const p = (P || inc('conta', a)[0]).p, t = adesso - t0; if (p.some(([da, c, g]) => t > da + c + 500 && t < da + c + g)) { b.x += 0.3; passo++; } });
  mondo.miraInc = mira;
  verifica('la conta: chi sta fermo quando si volta non rischia niente, chi si muove sì', a.hp === a.maxHp && b.hp < b.maxHp * 0.7 && inc('visto', a).every((m) => m.s === b.id) && passo > 0, `${a.hp}/${a.maxHp} · ${b.hp}/${b.maxHp}`);
  verifica('conta tre volte, e ogni volta a un passo diverso', inc('conta', a)[0].p.length === 3 && new Set(inc('conta', a)[0].p.map((q) => q[1])).size === 3, inc('conta', a)[0].p.map((q) => q[1]).join(', '));
  // i doppi
  fermo(i, 2); for (const q of [a, b]) q.hp = q.maxHp; posta.length = 0; mondo.m_doppi(i); passa(0.3);
  const D = [...i.mobs].map((id) => mondo.ents.get(id)).filter((e) => e && e.type === 'esa_copia');
  verifica('un doppio a testa, col nome di chi insegue', D.length === 2 && new Set(D.map((e) => e.name)).size === 2 && D.every((e) => [a, b].some((q) => q.name === e.name && e.copia === q)));
  verifica('e chi guarda ne riceve la figura', !!mondo.info(D[0]).cp && mondo.info(D[0]).cp.cls === 'lama');
  verifica('non se ne alza un altro finché il primo è in piedi', mondo.m_doppi(i) === 0);
  passa(4); verifica('prende la mira e arriva lungo una striscia', inc('gesto').some((m) => m.g === 'copia') && inc('zona').some((m) => m.f === 'striscia' && m.w === 1.5));
  for (const e of D) { mondo.applyDamage(e, 1e6, a); } passa(0.3);
  // l'urlo e lo strappo
  fermo(i, 2); metti(i, a, 0, 5); metti(i, b, 9, 5); for (const q of [a, b]) q.hp = q.maxHp; posta.length = 0; mondo.faseTegata(i); passa(2);
  verifica('a ogni passaggio urla, e fa volare indietro', a.z - i.oz < 0 && inc('spinta', a).length === 1 && a.hp < a.maxHp && a.hp > a.maxHp * 0.7, `z ${(a.z - i.oz).toFixed(1)}`);
  for (const q of [a, b]) q.hp = q.maxHp; metti(i, a, 0, 0); metti(i, b, 9, 0); i.inc.prossima = adesso + 1e7; passa(6.5); const nel = a.hp, fuori = b.hp; i.inc.prossima = adesso + 1e7;
  verifica('poi spacca il foglio in due: chi resta nel mezzo brucia, di lato no', i.inc.strappo > 0 && inc('strappo', a).length === 1 && nel < a.maxHp * 0.5 && fuori === b.maxHp, `${nel} · ${fuori}/${b.maxHp}`);
  a.hp = a.maxHp; metti(i, a, -3.4, 0); i.inc.prossima = adesso + 1e7; const pr = a.hp; for (let k = 0; k < 20; k++) { a.x += 0.36; passa(0.05); } const costo = pr - a.hp;
  verifica('attraversarlo di corsa costa, ma si può', costo > 0 && costo < a.maxHp * 0.25, `${costo}/${a.maxHp}`);
  // chi cade
  a.immortale = false; const pugni = []; for (let k = 0; k < 3; k++) { a.incSalvo = 0; mondo.colpoInc(i, a, 60); passa(0.2); const p = mondo.ents.get(i.inc.pegni.get(a.id)); pugni.push(p.maxHp); mondo.applyDamage(p, 1e7, b); passa(0.3); i.inc.prossima = adesso + 1e7; } a.immortale = true;
  verifica('chi cade lo riscatta un compagno, ma il pugno ogni volta stringe di più', !a.dead && pugni[1] > pugni[0] * 1.15 && pugni[2] > pugni[1] * 1.1, pugni.join(' → '));
  // la bocca
  for (const q of [a, b]) q.hp = q.maxHp; metti(i, a, -8, 9); metti(i, b, 9, 9); posta.length = 0; i.inc.fase = 4; mondo.faseTegata(i); i.inc.prossima = adesso + 1e7; const tiri = []; let j = 0;
  passa(24, () => { i.inc.prossima = adesso + 1e7; for (; j < posta.length; j++) { const m = posta[j]; if (m.t === 'inc' && m.k === 'gesto' && m.g === 'risucchio' && m.per === a.ch.id) tiri.push(m.v); if (m.t === 'inc' && m.k === 'spinta' && m.per === a.ch.id) a.via = adesso + 700; } if (a.via && adesso > a.via) { metti(i, a, -8, 4); a.via = 0; } });
  verifica('all\'ultimo atto tira a sé, e ogni respiro è più lungo', tiri.length >= 3 && tiri.every((v, k) => !k || v > tiri[k - 1]), tiri.join(' → '));
  verifica('chi torna indietro prima del morso si salva, chi resta no', a.hp > a.maxHp * 0.8 && b.hp < b.maxHp * 0.4, `${a.hp} · ${b.hp}/${b.maxHp}`);
  esce(a, b);
}

console.log('Chi rialza');
{
  const a = chi(), i = entra([a]); a.immortale = false; const voci = INCURSIONI.tegata.voci.map((v) => v[0]), sentite = [];
  verifica('si comincia con una voce sola', i.inc.garanzie === 1);
  for (let giro = 1; giro <= 3; giro++) {
    let quante = 0;
    for (let k = 0; k < 9; k++) { fermo(i, 2); a.immortale = false; posta.length = 0; a.incSalvo = 0; mondo.colpoInc(i, a, 60); passa(7); const v = posta.find((m) => m.t === 'notice' && voci.some((n) => m.m.startsWith(n))); if (v) { quante++; sentite.push(voci.find((n) => v.m.startsWith(n))); } else break; }
    verifica(`tentativo ${giro}: ${quante} voc${quante > 1 ? 'i' : 'e'}, poi da capo`, quante === giro && i.inc.stato === 'attesa' && i.inc.garanzie === Math.min(6, giro + 1) && !i.inc.strappo && !i.inc.bocca);
  }
  fermo(i, 2); i.inc.garanzie = 1; i.inc.m.hp = i.inc.m.maxHp * 0.5; const segnata = i.inc.m.hp; a.immortale = false; a.incSalvo = 0; mondo.colpoInc(i, a, 60); passa(7);
  verifica('chi viene rialzato riparte da dove era: a lui la vita non torna', !a.dead && i.inc.stato === 'lotta' && i.inc.m.hp === segnata, `${segnata} → ${i.inc.m.hp}`);
  verifica('ognuna dice la sua, in ordine', sentite.slice(0, 6).join() === voci.slice(0, 6).join(), sentite.join(', '));
  esce(a);
  const b = chi(), j = entra([b]); fermo(j, 4); mondo.applyDamage(j.inc.m, 1e9, b); passa(0.3); mondo.onIncursione(b, { a: 'rispondi', v: 'no' }); passa(3);
  const c = chi(), k = entra([c]); k.inc.tentativi = 1; fermo(k, 4); mondo.applyDamage(k.inc.m, 1e9, c); passa(0.3); mondo.onIncursione(c, { a: 'rispondi', v: 'no' }); passa(3);
  verifica('chi lo batte al primo colpo e senza aiuto ha «Mano Ferma», gli altri no', mondo.titoliDi(b.ch).includes('mano_ferma') && !mondo.titoliDi(c.ch).includes('mano_ferma'));
  esce(b, c);
}

console.log('La parola');
{
  const a = chi(), b = chi(), i = entra([a, b]);
  mondo.onChat(a, 'cinque minuti e arrivo'); passa(0.2);
  fermo(i, 2); posta.length = 0; mondo.onChat(a, 'curami'); passa(0.2);
  verifica('fino alla terza fase la chat è di chi scrive', posta.some((m) => m.t === 'chat' && /curami/.test(m.m)) && !inc('voce').length);
  fermo(i, 3); posta.length = 0; mondo.onChat(a, 'spostatevi'); passa(0.2);
  verifica('nella quarta quello che si scrive lo dice lui', !posta.some((m) => m.t === 'chat' && /spostatevi/.test(m.m)) && inc('voce', b).at(-1)?.m === 'spostatevi' && inc('voce', b).at(-1).n === a.name);
  mondo.removePlayer(b); i.inc.voceAt = 0; posta.length = 0; passa(30);
  verifica('e ogni tanto ripete le cose dette prima', inc('voce', a).some((m) => ['cinque minuti e arrivo', 'curami'].includes(m.m)), inc('voce', a).map((m) => m.m).slice(0, 3).join(' · '));
  esce(a);
}

console.log('La domanda');
{
  // tre che rispondono in tre modi, uno che aveva già risposto, uno che non è a quel punto
  const a = chi(), b = chi(), c = chi(), d = chi({ r: 'si' }), e = chi({ a: 'c30', vinti: {} }), ps = [a, b, c, d, e], i = entra(ps), m = i.inc.m;
  fermo(i, 3); posta.length = 0; mondo.applyDamage(m, m.hp + 99999, a); passa(0.3);
  verifica('non cade: a un punto vita si ferma e chiede', m.hp >= 1 && !m.dead && i.inc.stato === 'domanda' && inc('domanda').length === 5);
  verifica('la domanda è per chi è arrivato a quel punto; chi ha già risposto e chi non c\'è ancora lo sanno', [a, b, c].every((p) => inc('domanda', p)[0].puo === 'ora') && inc('domanda', d)[0].puo === 'si' && inc('domanda', e)[0].puo === '');
  mondo.applyDamage(m, 5000, a); passa(0.2);
  verifica('intanto nessuno lo può finire', !m.dead && i.inc.stato === 'domanda');
  mondo.onIncursione(a, { a: 'rispondi', v: 'forse' }); mondo.onIncursione(e, { a: 'rispondi', v: 'no' }); passa(0.1);
  verifica('valgono solo «no» e «sì», e solo per chi può', !inc('risposta').length);
  mondo.onIncursione(a, { a: 'rispondi', v: 'no' }); mondo.onChat(b, 'Sì!'); mondo.onIncursione(d, { a: 'rispondi', v: 'no' }); passa(0.2);
  const di = (p) => inc('risposta', a).find((q) => q.s === p.id);
  verifica('si risponde col tasto o scrivendolo in chat', di(a)?.v === 'no' && di(b)?.v === 'si');
  verifica('chi ha già risposto non cambia più parola', di(d)?.v === 'si' && di(d).gia === 1 && d.ch.mis.risposta === 'si');
  mondo.onIncursione(a, { a: 'rispondi', v: 'si' }); passa(0.2);
  verifica('e nemmeno chi ha appena parlato', a.ch.mis.risposta === 'no' && inc('risposta', a).length === 3);
  passa(20);
  verifica('chi manca ha tempo', i.inc.stato === 'domanda' && !c.ch.mis.risposta);
  passa(18);
  verifica('poi chi tace acconsente', di(c)?.v === 'si' && di(c).tace === 1 && c.ch.mis.risposta === 'si');
  const V = inc('vinta', a)[0];
  verifica('hanno risposto tutti: è finita, e ognuno sa che finale vede', i.inc.stato === 'finita' && V && V.finali[a.id] === 'no' && V.finali[b.id] === 'si' && V.finali[c.id] === 'si' && V.finali[e.id] === undefined, JSON.stringify(V && V.finali));
  verifica('i nomi per l\'ultima carta ci sono', V && Array.isArray(V.chi) && V.chi.length === 5, V && V.chi.join(', '));
  const cat = CATENA[dove('n10')];
  verifica('la missione è pronta da consegnare, con le parole giuste per ciascuno', [a, b].every((p) => p.ch.mis.att.n10?.p[0] === 1) && cat.fine.no !== cat.fine.si);
  verifica('e ognuno ha il suo titolo', mondo.titoliDi(a.ch).includes('ha_detto_no') && mondo.titoliDi(b.ch).includes('garante') && !mondo.titoliDi(a.ch).includes('garante'));
  verifica('tutti hanno quello di chi l\'ha battuto', ps.every((p) => mondo.titoliDi(p.ch).includes('proprio_pugno')));
  esce(...ps);
  // nessuno che possa rispondere: il foglio aspetta
  const f = chi({ a: 'c30', vinti: {} }), j = entra([f]); fermo(j, 3); posta.length = 0; mondo.applyDamage(j.inc.m, 1e9, f); passa(0.3); const aperta = j.inc.stato; passa(10);
  verifica('se nessuno è a quel punto lo dice, e si chiude da sé', aperta === 'domanda' && posta.some((q) => q.t === 'notice' && q.m === FINALE.senzaVoce) && j.inc.stato === 'finita' && !f.ch.mis.risposta);
  esce(f);
  // chi esce nel mezzo della domanda non la perde
  const g = chi(), k = entra([g]); fermo(k, 3); mondo.applyDamage(k.inc.m, 1e9, g); passa(0.5); mondo.leaveTrial ? mondo.leaveTrial(g) : mondo.esciTrial?.(g); passa(0.5);
  verifica('chi esce a metà non ha risposto: può rifarlo', !g.ch.mis.risposta && g.ch.mis.att.n10?.p[0] !== 1);
  esce(g);
  // chi è rimasto zitto per sbaglio (chi tace acconsente) la risposta non può riaverla da sé: gliela ridà chi tiene il server
  const zitto = chi({ r: 'si', nome: 'Zitto' }), capo = chi({ a: 'c30', vinti: {}, nome: 'Custode' }); capo.gm = true; zitto.ch.titoli = ['garante']; zitto.ch.titolo = 'garante'; zitto.ch.mis.id = 'n10'; posta.length = 0;          // (l'id: sennò il posto nella catena torna quello con cui è nato)
  mondo.handle(zitto, { t: 'chat', m: '/risposta annulla' });
  verifica('chi non è Game Master la sua risposta non la toglie', zitto.ch.mis.risposta === 'si');
  mondo.handle(capo, { t: 'chat', m: '/risposta annulla Zitto' });
  verifica('il Game Master la toglie a un altro, col titolo, e glielo dice', !zitto.ch.mis.risposta && !mondo.titoliDi(zitto.ch).includes('garante') && !zitto.ch.titolo && posta.some((m) => m.t === 'sys' && m.per === zitto.ch.id && /ti aspetta di nuovo/.test(m.m)) && mondo.puoRispondere(zitto) === 'ora');
  mondo.handle(capo, { t: 'chat', m: '/risposta annulla Nessuno' });
  verifica('e se il nome non c\'è lo dice', posta.some((m) => m.t === 'sys' && m.per === capo.ch.id && /non trovato/.test(m.m)) && !capo.ch.mis.risposta);
  esce(zitto, capo);
}

console.log('Fuori dalla porta');
{
  const st = (o) => { posta.length = 0; const p = chi(o); mondo.mandaMissioni(p); const m = posta.filter((q) => q.t === 'mis' && q.per === p.ch.id).at(-1); esce(p); return m.fuori; };
  verifica('prima niente, poi i tre che aspettano, poi quello che si è scelto', st({ a: 'n04' }) === '' && st({ a: 'n06' }) === 'tre' && st({ a: 'n11', r: 'no' }) === 'no' && st({ a: 'n11', r: 'si' }) === 'si');
}

console.log('La campana');
{
  const no = chi({ a: 'n10' }), eroe = chi({ a: 'n11', r: 'no', nome: 'Risponde' }), piccolo = chi({ a: 'c02', vinti: {}, liv: 5 }), grande = chi({ a: 'n11', r: 'si' }), c = campanaDi('fenice');
  posta.length = 0; mondo.onCampana(eroe); passa(0.1);
  verifica('da lontano non si tira', posta.some((m) => m.t === 'err' && m.per === eroe.ch.id) && !posta.some((m) => m.t === 'campana'));
  for (const p of [no, eroe, grande]) Object.assign(p, { x: c.x + 2, z: c.z });
  posta.length = 0; mondo.onCampana(no); passa(0.1);
  verifica('chi non ha risposto non la suona', posta.find((m) => m.t === 'campana')?.k === 'muta' && posta.find((m) => m.t === 'campana').m === CAMPANA.nonAncora);
  posta.length = 0; mondo.onCampana(eroe); passa(0.1);
  const suona = posta.filter((m) => m.t === 'campana' && m.k === 'suona');
  verifica('chi ha risposto sì, e la sentono tutti', suona.length === 4 && suona.find((m) => m.per === eroe.ch.id).io === 1 && suona.every((m) => m.n === 'Risponde'));
  const ha = (p) => (p.buffs || []).some((b) => b.id === 'campane' || b.k === 'campane') || !!(p.favori && p.favori.campane) || JSON.stringify(p.buffs || {}).includes('campane');
  verifica('chi sta crescendo impara più in fretta; chi è in cima, e chi suona, no', ha(piccolo) && !ha(grande) && !ha(eroe));
  verifica('la missione «Per chi suonavano» è pronta', eroe.ch.mis.att.n11?.p[0] === 1);
  verifica('e resta scritto chi è stato', db.data.campane.n === 'Risponde' && eroe.ch.onore >= CAMPANA.onore);
  posta.length = 0; mondo.onCampana(eroe); passa(0.1);
  verifica('una volta al giorno', posta.find((m) => m.t === 'campana')?.m === CAMPANA.oggiNo);
  adesso += 86400000; posta.length = 0; mondo.onCampana(eroe); passa(0.1);
  verifica('il giorno dopo di nuovo', posta.some((m) => m.t === 'campana' && m.k === 'suona'));
  const nuovo = chi({ a: 'c01', vinti: {}, liv: 1, nome: 'Foglia' }); mondo.campaneEntra(nuovo);
  verifica('chi nasce quel giorno legge per chi suonavano', posta.some((m) => m.t === 'sys' && m.per === nuovo.ch.id && /Risponde/.test(m.m)) && ha(nuovo));
  esce(no, eroe, piccolo, grande, nuovo);
}

fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);
