// Le incursioni contro i tre Esattori, dal server: la firma dalla Viandante, il raduno, l'arena, le mosse, i pegni, il re garante, la vittoria e i premi.
//   node tools/prove/incursioni.mjs PORTA       (il server deve girare con admin GM e i personaggi veri: DB_ARG=--veri tools/banco/server.sh PORTA. Con quelli semplici Kaede non fa in tempo a finire Omote)
import WebSocket from 'ws';
const PORTA = process.argv[2] || 4100, attese = [];
let ok = 0, ko = 0;
const v = (cosa, si, in_piu = '') => { if (si) ok++; else ko++; console.log(`${si ? '  ok ' : '  NO '} ${cosa}${si ? '' : ' ' + in_piu}`); };
const dormi = (ms) => new Promise((r) => setTimeout(r, ms));
class C {
  constructor(nome) { this.nome = nome; this.m = []; this.ents = new Map(); }
  async entra(utente, pg, crea) {
    this.ws = new WebSocket(`ws://127.0.0.1:${PORTA}/ws`);
    await new Promise((s, n) => { this.ws.once('open', s); this.ws.once('error', n); });
    this.ws.on('message', (r) => { const m = JSON.parse(r); this.m.push(m); if (m.t === 'enter') { this.id = m.id; this.x = m.x; this.z = m.z; } if (m.t === 'pos') { this.x = m.x; this.z = m.z; } if (m.t === 'me') this.me = m; if (m.t === 'inv') this.inv = m.inv;
      if (m.t === 'v') { for (const e of m.a || []) this.ents.set(e.id, e); for (const u of m.u || []) { const e = this.ents.get(u[0]); if (e) { e.x = u[1]; e.z = u[2]; e.hp = u[4]; e.dead = u[7]; } } for (const i of m.r || []) this.ents.delete(i); }
      if (m.t === 'dg_start') { this.dg = m; } if (m.t === 'dg_end') this.dg = null; if (m.t === 'inc' && m.k === 'stato') this.stato = m; if (m.t === 'inc' && m.k === 'registro') this.reg = m; });
    this.manda(crea ? { t: 'register', user: utente, pass: 'prova1' } : { t: 'login', user: utente, pass: 'prova1' });
    const l = await this.aspetta((m) => m.t === 'chars');
    let p = l.list.find((q) => q.name === pg);
    if (!p) { this.manda({ t: 'create', name: pg, cls: 'lama', kd: 'fenice', sex: 'm' }); p = (await this.aspetta((m) => m.t === 'chars' && m.list.some((q) => q.name === pg))).list.find((q) => q.name === pg); }
    this.manda({ t: 'play', id: p.id });
    await this.aspetta((m) => m.t === 'enter'); await dormi(300);
    return this;
  }
  manda(o) { this.ws.send(JSON.stringify(o)); }
  chat(m) { this.manda({ t: 'chat', m }); }
  async aspetta(f, ms = 9000) { const da = Date.now(); let i = 0; while (Date.now() - da < ms) { for (; i < this.m.length; i++) if (f(this.m[i])) return this.m[i]; await dormi(20); } return null; }
  da() { this.m.length = 0; }
  vicino(ruolo) { return [...this.ents.values()].filter((e) => e.k === 'n' && e.role === ruolo).sort((a, b) => Math.hypot(a.x - this.x, a.z - this.z) - Math.hypot(b.x - this.x, b.z - this.z))[0]; }
  mob(ty) { return [...this.ents.values()].filter((e) => e.k === 'm' && e.ty === ty && e.hp > 0); }
}

const a = await new C('Kaede').entra('admin', 'Kaede');
a.chat('/level 64'); a.chat('/heal'); a.chat('/tp fenice'); await dormi(700);
const g = a.vicino('guida');
v('la Viandante c\'è', !!g);
a.chat(`/tp ${g.x + 1} ${g.z + 1}`); await dormi(500);
a.da(); a.manda({ t: 'inc', a: 'apri', npc: g.id });
v('il Registro si apre', !!(await a.aspetta((m) => m.t === 'inc' && m.k === 'registro')));
v('nessuno ha firmato', a.reg && a.reg.firme.length === 0 && a.reg.aperta === '');

// il secondo è un altro account, sotto livello
const b = await new C('Provina').entra('incprova', 'Provina', true);
b.chat('/tp fenice');
a.chat(`/tp ${g.x + 1} ${g.z + 1}`); await dormi(300);
const vaA = async (c) => { for (let k = 0; k < 160 && Math.hypot(c.x - g.x, c.z - g.z) > 5; k++) { const d = Math.hypot(g.x - c.x, g.z - c.z); c.x += (g.x - c.x) / d * 0.55; c.z += (g.z - c.z) / d * 0.55; c.manda({ t: 'move', x: c.x, z: c.z, r: 0 }); await dormi(70); } };
await vaA(b);
b.da(); b.manda({ t: 'inc', a: 'firma', npc: g.id, id: 'omote' });
v('sotto il livello 60 non si firma', !!(await b.aspetta((m) => m.t === 'err' && /livello 60/.test(m.m), 3000)));
a.da(); a.manda({ t: 'inc', a: 'firma', npc: g.id, id: 'omote' });
await a.aspetta((m) => m.t === 'inc' && m.k === 'registro' && m.mia);
v('chi firma per primo decide', a.reg.capo === 1 && a.reg.aperta === 'omote' && a.reg.firme.length === 1);
a.manda({ t: 'inc', a: 'ritira', npc: g.id }); await dormi(250);
v('ritirando la firma la pagina si chiude', a.reg.firme.length === 0 && a.reg.aperta === '');
a.manda({ t: 'inc', a: 'firma', npc: g.id, id: 'omote' }); await dormi(200);
b.da(); b.manda({ t: 'inc', a: 'via', npc: g.id });
v('non parte chi non ha firmato per primo', !!(await b.aspetta((m) => m.t === 'err', 2500)));
a.da(); a.manda({ t: 'inc', a: 'via', npc: g.id });
v('si entra nell\'arena', !!(await a.aspetta((m) => m.t === 'dg_start' && m.dg === 'omote' && m.inc)));
await dormi(900);
const boss = a.mob('esa_omote')[0];
v('Omote c\'è, e aspetta', boss && a.stato && a.stato.st === 'attesa' && a.stato.gar === 2);
v('la vita segue quanti sono', boss && boss.mhp > 150000 && boss.mhp < 400000, boss && boss.mhp);

const mossa = async (nome, k, cond, ms = 4000) => { a.da(); a.chat('/incursione mossa ' + nome); const r = await a.aspetta((m) => m.t === 'inc' && m.k === k && (!cond || cond(m)), ms); v(`mossa «${nome}» → ${k}`, !!r); return r; };
a.chat('/immortale'); await dormi(100);
await mossa('hannya', 'faccia', (m) => m.v === 1);
await mossa('artigli', 'zona', (m) => m.f === 'striscia');
await mossa('ventaglio', 'zona', (m) => m.f === 'settore');
await mossa('vento', 'spinta', null, 5500);
await mossa('sguardo', 'sguardo');
await mossa('fili', 'filo', (m) => m.d > 0);
await dormi(300);
v('il doppio porta l\'aspetto di chi copia', a.mob('esa_doppio').some((e) => e.cp && e.cp.cls === 'lama'));
await mossa('faccia', 'faccia', (m) => m.v === 9);
await dormi(300);
v('lo specchio è sul palco', a.mob('esa_specchio').length === 1);
a.da(); a.chat(`/tp ${boss.x} ${boss.z - 12}`); await dormi(500);
const prima = a.mob('esa_omote')[0].hp;
a.manda({ t: 'atk', id: boss.id }); await dormi(500);
v('chi ha perso la faccia non lo ferisce', a.mob('esa_omote')[0].hp === prima, `${prima} → ${a.mob('esa_omote')[0].hp}`);
a.chat('/incursione fase 3'); await dormi(900);
v('la fase tre arriva', a.stato.f === 1 || a.stato.f === 2);
// cadere: da soli risponde il re garante
a.chat('/immortale'); await dormi(100);
a.da(); a.chat('/vita 0');
v('il re garante risponde', !!(await a.aspetta((m) => m.t === 'notice' && /Rispondo io/.test(m.m))));
v('ci si rialza', !!(await a.aspetta((m) => m.t === 'pos' && m.alive, 7000)));
await dormi(700);
v('le sue parole calano', a.stato.gar === 1, a.stato.gar);
a.da(); a.manda({ t: 'respawn', mode: 'here' }); a.chat('/vita 0'); await dormi(5200); a.chat('/vita 0');
v('finite le parole, si ricomincia da capo', !!(await a.aspetta((m) => m.t === 'notice' && /resta aperto/.test(m.m), 7000)));
await dormi(7000);
v('il colosso torna intero', a.stato.st === 'attesa' && a.stato.ten === 1 && a.mob('esa_omote')[0].hp === a.mob('esa_omote')[0].mhp, JSON.stringify([a.stato.st, a.stato.ten]));
// la vittoria
const tael = a.me.tael;
a.da(); a.chat('/immortale'); a.chat('/incursione vita 1'); await dormi(300);
a.chat(`/tp ${boss.x} ${boss.z - 12}`); await dormi(400);
for (let k = 0; k < 40 && !a.m.some((m) => m.t === 'inc' && m.k === 'vinta'); k++) { a.manda({ t: 'atk', id: boss.id }); for (const s of ['fendente', 'cerchio_saette', 'scossa_monte']) a.manda({ t: 'skill', s, id: boss.id, r: 0 }); for (const s of a.mob('esa_specchio')) a.manda({ t: 'atk', id: s.id }); await dormi(450); }
v('Omote cade', a.m.some((m) => m.t === 'inc' && m.k === 'vinta'));
const premio = await a.aspetta((m) => m.t === 'dg_reward', 3000);
v('i premi arrivano', premio && premio.got.some((x) => /Scheggia di Maschera/.test(x)) && premio.got.some((x) => /tael/.test(x)), JSON.stringify(premio && premio.got));
await dormi(300);
v('i tael sono in borsa', a.me.tael > tael);
a.da(); a.manda({ t: 'tleave' });
v('si torna al villaggio', !!(await a.aspetta((m) => m.t === 'dg_end', 3000)));
await dormi(300);
a.chat(`/tp ${g.x + 1} ${g.z + 1}`); await dormi(400);
a.manda({ t: 'inc', a: 'apri', npc: g.id }); await dormi(400);
v('il Registro ricorda la vittoria', a.reg.fatte.omote.n === 1 && a.reg.fatte.omote.oggi === 1);

for (const [id, mosse] of [['nanashi', [['appello', 'zona', (m) => m.chi > 0], ['rotoli', 'raggi'], ['pennellata', 'zona', (m) => m.f === 'settore'], ['registro', 'legge', (m) => m.n === 'Kaede'], ['anime', null], ['inchino', 'gesto', (m) => m.g === 'inchino']]],
  ['kotoba', [['rintocco', 'zona', (m) => m.f === 'salvo'], ['parola', 'parola', (m) => m.ordine], ['mano', 'gesto', (m) => m.g === 'mano'], ['bocche', null], ['eclissi', 'luce'], ['macerie', 'zona', (m) => m.f === 'cerchio'], ['scadenza', 'fiato']]]]) {
  a.da(); a.chat('/incursione ' + id);
  v(`si entra da ${id}`, !!(await a.aspetta((m) => m.t === 'dg_start' && m.dg === id)));
  a.chat('/immortale'); a.chat('/immortale'); await dormi(600);
  for (const [n, k, c] of mosse) if (k) await mossa(n, k, c); else { a.chat('/incursione mossa ' + n); await dormi(700); v(`mossa «${n}» → servitori`, a.mob(n === 'anime' ? 'esa_anima' : 'esa_bocca').length > 0); }
  if (id === 'nanashi') {
    const giusta = a.mob('esa_tavoletta').filter((e) => e.n === 'Kaede');
    v('una tavoletta sola ha il nome giusto', giusta.length === 1 && a.mob('esa_tavoletta').length >= 4);
  }
  a.manda({ t: 'tleave' }); await dormi(500);
}
console.log(`\n${ok} su ${ok + ko}`);
process.exit(ko ? 1 : 0);
