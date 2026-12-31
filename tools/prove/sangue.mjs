// Prova della Firma di Sangue (shared/incursioni.js SANGUE, server/incursioni.js GIRI_SANGUE): chi può firmare, che cosa cambia, le mosse nuove, le quattro fasi, i premi.
// Il mondo gira nello stesso processo con un orologio finto: nessuna porta, pochi secondi. La versione di sempre la prova incursioni.mjs.
// Uso: node tools/prove/sangue.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { ITEMS, TITOLI, MOBS } = await prendi('shared/data.js');
const { INCURSIONI, INCURSIONI_IDS, SANGUE, PAROLE, dentroForma } = await prendi('shared/incursioni.js');          // INCURSIONI_IDS: i tre. L'ultimo (Tegata) non ha la Firma di Sangue: lo prova finale.mjs

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-sangue-'));
let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
const passa = (s, ogni) => { for (let i = 0; i < Math.round(s * 20); i++) { adesso += 50; mondo.tick(0.05, adesso); ogni?.(); } };
let conta = 9900;
const posta = [];
const guida = [...mondo.ents.values()].find((e) => e.kind === 'npc' && e.role === 'guida');
function chi(fatte_ = {}) {
  const ch = newCharacter('Sangue' + conta, 'lama', 'fenice');
  Object.assign(ch, { id: conta++, lvl: 64, via: 'fulmine', x: guida.x + 1, z: guida.z + 1, incursioni: fatte_ });
  const p = mondo.addPlayer({ send(m) { posta.push({ ...m, per: ch.id, quando: adesso }); } }, ch);
  Object.assign(p, { x: guida.x + 1, z: guida.z + 1, immortale: true });
  passa(0.2);
  return p;
}
const inc = (k, p) => posta.filter((m) => m.t === 'inc' && m.k === k && (!p || m.per === p.ch.id));
const firma = (p, id, s) => mondo.onIncursione(p, { a: 'firma', npc: guida.id, id, s });
const esce = (...l) => { for (const p of l) mondo.removePlayer(p); passa(0.2); posta.length = 0; if (mondo.registri) mondo.registri.clear(); };
const vinto = (id) => ({ [id]: { n: 1, tempo: 400, giorno: 1 } });
const entra = (id, ps, s = true) => { const i = mondo.avviaIncursione(id, ps, s); passa(0.3); return i; };
const fermo = (i) => { i.inc.stato = 'lotta'; i.inc.da = adesso; i.inc.prossima = adesso + 1e7; i.inc.colpoAt = adesso + 1e7; };       // la lotta c'è, ma le mosse le chiama la prova

console.log('La firma');
{
  const a = chi(), b = chi(vinto('omote')), c = chi();
  firma(a, 'omote', 1);
  verifica('chi non l\'ha mai battuto non firma col sangue', !inc('registro', a).at(-1)?.mia && posta.some((m) => m.t === 'err' && /Col sangue/.test(m.m)));
  firma(b, 'omote', 1);
  verifica('chi l\'ha battuto sì', inc('registro', b).at(-1).sangue === 1 && inc('registro', b).at(-1).mia === 1);
  firma(c, 'omote', 0);
  verifica('chi si aggiunge firma come il primo, anche se è la sua prima volta', inc('registro', c).at(-1).sangue === 1 && inc('registro', c).at(-1).firme.length === 2);
  firma(b, 'omote', 0);
  verifica('e col compagno già a bordo non si cambia più', inc('registro', b).at(-1).sangue === 1);
  mondo.onIncursione(b, { a: 'via', npc: guida.id });
  const i = [...mondo.instances.values()].find((q) => q.inc);
  verifica('si entra in due, col sangue', !!i && i.inc.sangue && i.inc.n === 2 && posta.some((m) => m.t === 'dg_start' && m.sa === 1));
  esce(a, b, c);
  const d = chi(vinto('kotoba')); firma(d, 'kotoba', 1); firma(d, 'kotoba', 0);
  verifica('da soli si può ancora cambiare idea', inc('registro', d).at(-1).sangue === 0 && inc('registro', d).at(-1).mia === 1);
  esce(d);
}

console.log('Che cosa cambia');
{
  const a = chi(), n = entra('omote', [a], false), vita = n.inc.m.maxHp, danni = n.inc.sc.danni;
  verifica('la versione di sempre è rimasta com\'era: tre fasi, il re risponde due volte', n.inc.fasi.length === 3 && n.inc.garanzie === 2);
  mondo.closeTrial(n); passa(0.3);
  const s = entra('omote', [a]);
  verifica(`vita ×${SANGUE.vita}, danni ×${SANGUE.danni}`, Math.abs(s.inc.m.maxHp / vita - SANGUE.vita) < 0.001 && Math.abs(s.inc.sc.danni / danni - SANGUE.danni) < 0.001);
  verifica('quattro fasi, e nessuno che risponda', s.inc.fasi.length === 4 && s.inc.garanzie === 0);
  fermo(s); a.immortale = false; mondo.colpoInc(s, a, 50); passa(7);
  verifica('caduti tutti, si ricomincia subito da capo', s.inc.stato === 'attesa' && s.inc.tentativi === 1 && s.inc.m.hp === s.inc.m.maxHp && !a.dead);
  esce(a);
}

console.log('Il canovaccio (Omote)');
{
  const a = chi(), i = entra('omote', [a]); fermo(i); posta.length = 0;
  const da = adesso, dura = mondo.m_canovaccio(i); passa(dura / 1000 + 0.2);
  const c = inc('canovaccio')[0], F = inc('faccia').filter((m) => m.muta);
  verifica('mostra tre maschere diverse, in fila', c.v.length === 3 && new Set(c.v).size === 3 && F.map((m) => m.v).join() === c.v.join());
  const fine = inc('recita')[0].quando, atti = { 0: 'ventaglio', 1: 'mani', 2: 'sguardo', 3: 'vento' };
  const quando = (v) => (v === 2 ? inc('sguardo')[0]?.quando : inc('gesto').find((m) => m.g === atti[v])?.quando);
  verifica('poi le recita nello stesso ordine', c.v.every((v, k) => quando(v) > fine && (!k || quando(v) > quando(c.v[k - 1]))), c.nomi.join(' → '));
  const z = inc('zona').filter((m) => m.st === 'omote');
  verifica('con avvisi corti', z.every((m) => m.ms <= 2400 * SANGUE.memoria + 1), z.map((m) => m.ms).slice(0, 4).join(', '));
  const ultimo = Math.max(...posta.filter((m) => m.t === 'inc' && m.ms && ['zona', 'sguardo'].includes(m.k)).map((m) => m.quando + m.ms));
  verifica('e quando ha finito ha finito: niente resta in volo', ultimo - da <= dura + 60 && !i.inc.memoria, `${ultimo - da} ms su ${dura}`);
  posta.length = 0; mondo.m_artigli(i); passa(0.1);
  verifica('dopo, gli avvisi tornano lunghi', inc('zona')[0].ms === 2400);
  passa(7); posta.length = 0; const d2 = mondo.m_duetto(i); passa(d2 / 1000);
  verifica('il duetto: ventaglio e sguardo insieme', inc('zona').some((m) => m.f === 'settore') && inc('sguardo').length === 1);
  esce(a);
}

console.log('Le righe e il margine (Nanashi)');
{
  const a = chi(), i = entra('nanashi', [a]); fermo(i); posta.length = 0;
  const dura = mondo.m_righe(i); passa(dura / 1000 + 0.2);
  const z = inc('zona'), fasci = [...new Set(z.map((m) => m.quando))].map((q) => z.filter((m) => m.quando === q));
  verifica('tre fasci di righe, ognuno girato di sessanta gradi', fasci.length === 3 && fasci.every((f) => new Set(f.map((m) => m.a)).size === 1) && Math.abs(fasci[1][0].a - fasci[0][0].a - Math.PI / 3) < 0.02);
  const punti = []; for (let x = -26; x <= 26; x++) for (let y = -26; y <= 26; y++) { const r = Math.hypot(x, y); if (r > 8.5 && r < 26) punti.push([x, y]); }
  const libero = fasci.map((f) => punti.filter(([x, y]) => !f.some((m) => dentroForma(m, x, y))));
  verifica('resta sempre almeno un terzo dell\'isola', libero.every((l) => l.length / punti.length > 0.33), libero.map((l) => Math.round(l.length / punti.length * 100) + '%').join(', '));
  const passo = libero[0].map(([x, y]) => Math.min(...libero[1].map(([u, v]) => Math.hypot(u - x, v - y))));
  verifica('e da un posto buono al prossimo ci si arriva a piedi', Math.max(...passo) < 1.9 * 7, `al più ${Math.max(...passo).toFixed(1)} m`);
  i.inc.fase = 2; i.inc.m.hp = i.inc.m.maxHp * 0.19; posta.length = 0; passa(0.2);
  verifica('sotto un quinto sale il margine', i.inc.fase === 3 && i.inc.margine === 17 && inc('bordo')[0]?.r === 17 && inc('fase')[0]?.nome === 'Il margine');
  a.x = i.ox + 22; a.z = i.oz; a.hp = a.maxHp; let prima = a.hp; passa(2.2); const fuori = prima - a.hp;
  a.x = i.ox + 12; a.hp = a.maxHp; prima = a.hp; passa(2.2);
  verifica('fuori si brucia, dentro no', fuori > a.maxHp * 0.05 && prima - a.hp <= 0, `${Math.round(fuori / a.maxHp * 100)}% in due secondi`);
  posta.length = 0; mondo.m_registro(i);
  verifica('le tavolette nascono dentro il margine', i.inc.registro.tav.every((id) => { const t = mondo.ents.get(id); return Math.hypot(t.x - i.ox, t.z - i.oz) < 17; }));
  esce(a);
}

console.log('Due ordini e le campane (Kotoba)');
{
  const a = chi(), i = entra('kotoba', [a]); fermo(i);
  const ubbidisce = (quale, da) => {                        // chi esegue: si mette al posto giusto, o cammina, o sta fermo
    if (quale === 'avanti') { a.x = i.ox; a.z = i.oz + 12; } else if (quale === 'indietro') { a.x = i.ox; a.z = i.oz - 9; } else if (quale === 'corri') a.x = i.ox + 6 * Math.sin((adesso - da) / 400);
  };
  let puliti = 0, sbagli = 0, giri = 14, diverse = true;
  for (let g = 0; g < giri; g++) {
    posta.length = 0; a.hp = a.maxHp; a.x = i.ox; a.z = i.oz + 1; const da = adesso, dura = mondo.m_ordini(i), m = inc('parola')[0];
    diverse &&= m.p !== m.poi && m.ordine.includes('POI');
    const [p1, p2] = [m.p, m.poi].map((k) => (m.bugia ? PAROLE[k].opposta : k));
    const tardi = g % 2 === 1;                               // una volta sì e una no sbaglia il secondo: fa proprio il contrario (restando dov'era, una volta su tre ubbidiva lo stesso, e la verifica andava a sorte)
    passa(dura / 1000, () => { const t = adesso - da; if (t < 5200) ubbidisce(p1, da); else ubbidisce(tardi ? PAROLE[p2].opposta : p2, da); });
    const colpi = posta.filter((q) => q.t === 'fx' && q.k === 'hit' && q.sk === 'parola').length;
    if (!tardi && !colpi) puliti++;
    if (tardi && colpi) sbagli++;
  }
  verifica('due parole diverse, dette insieme', diverse);
  verifica('chi le esegue tutte e due non si fa niente', puliti === giri / 2, `${puliti} su ${giri / 2}`);
  verifica('chi sbaglia la seconda la paga, sempre', sbagli === giri / 2, `${sbagli} su ${giri / 2}`);
  posta.length = 0; const dura = mondo.m_campane(i); passa(dura / 1000 + 0.3);
  verifica('le campane: i cerchi di corda e la mano', inc('zona').some((m) => m.f === 'salvo') && inc('zona').some((m) => m.f === 'cerchio') && inc('gesto').some((m) => m.g === 'mano'));
  i.inc.fase = 3; i.inc.m.hp = i.inc.m.maxHp * 0.07; i.inc.prossima = adesso + 1e7; posta.length = 0; passa(1);
  const presto = i.inc.finale; i.inc.m.hp = i.inc.m.maxHp * 0.045; passa(2);
  verifica('l\'ultimo rintocco arriva più tardi, sotto il 5%', !presto && i.inc.finale && inc('fiato').length === 1);
  esce(a);
}

console.log('Tutto il giro, fase per fase');
for (const id of INCURSIONI_IDS) {
  const a = chi(), i = entra(id, [a]); fermo(i); let errore = '', fatte_ = new Set();
  try {
    for (let f = 0; f < 4; f++) { i.inc.fase = f; for (const m of i.inc.giri[f]) { fatte_.add(m); a.hp = a.maxHp; a.x = i.ox; a.z = i.oz + (id === 'nanashi' ? 12 : 4); const d = mondo['m_' + m](i, adesso) || 0; passa(Math.min(18, d / 1000 + 0.3)); mondo.pulisciIncursione(i); } }
  } catch (e) { errore = e.stack.split('\n').slice(0, 2).join(' '); }
  verifica(`${id}: le ${fatte_.size} mosse vanno tutte fino in fondo`, !errore, errore);
  esce(a);
}

console.log('I premi');
{
  const a = chi(vinto('omote')), vero = Math.random;
  const vince = (s) => { const i = entra('omote', [a], s); fermo(i); i.inc.da = adesso - 321000; posta.length = 0; a.ch.inv.fill(null); mondo.applyDamage(i.inc.m, i.inc.m.hp + 1, a); passa(0.2); const got = posta.find((m) => m.t === 'dg_reward')?.got || []; mondo.closeTrial(i); passa(0.3); return got; };
  a.ch.incursioni.omote.giorno = Math.floor(adesso / 86400000);
  Math.random = () => 0.995; const primo = vince(true);
  verifica('il premio pieno del sangue è un altro: vale anche se oggi si è già vinto con l\'inchiostro', primo.some((t) => /Affinamento x5/.test(t)) && primo.some((t) => /Essenza Celeste x9/.test(t)), primo.join(' · '));
  verifica('i pezzi sono almeno Epici, il primo Leggendario', primo.filter((t) => /\((Epico|Leggendario)\)/.test(t)).length >= 2 && primo.some((t) => /Leggendario/.test(t)));
  verifica('il titolo, e il conto a parte', a.ch.titoli.includes('capocomico') && TITOLI.capocomico.nome && a.ch.incursioni.omote.sn === 1 && a.ch.incursioni.omote.n === 1 && a.ch.incursioni.omote.stempo === 321 && a.ch.incursioni.omote.tempo === 400);
  adesso += 86400000; const secondo = vince(true);
  verifica('il pezzo unico è garantito alla seconda', secondo.some((t) => ['volto_omote', 'pugnali_riso', 'falce_sipario'].some((id) => t.startsWith(ITEMS[id].name))), secondo[0]);
  Math.random = vero;
  const terzo = vince(true);
  verifica('la terza, lo stesso giorno, vale un terzo', !terzo.some((t) => /Affinamento/.test(t)) && a.ch.incursioni.omote.sn === 3);
  esce(a);
}
verifica('i dati per il client: mosse, fase e titolo di ognuno', INCURSIONI_IDS.map((k) => INCURSIONI[k]).every((I) => I.sangue.mosse.length === 2 && I.sangue.fase.sotto < MOBS[I.boss].mecc.fasi[2].sotto && TITOLI[I.sangue.titolo]));
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);
