// Giocatori veri in fila su un server di prova, ognuno con l'aspetto che gli si dà: per fotografare come si vedono gli altri (Guardaroba, auree, bagliori).
//   GM_EXTRA=fila1,fila2,fila3,fila4,fila5 tools/banco/server.sh 4180
//   node tools/banco/sfilata.mjs 4180 -200 -174 [secondi] [file.json]        poi `gioco.sh 4180 Kaede …` da davanti; finiti i secondi se ne vanno
// file.json: [{ cls, sx, lv, vesti: "z.s=ombra4 au=corvi", aura: true }, …]; senza, i cinque qui sotto.
import fs from 'node:fs';
import WebSocket from 'ws';

const [porta, x, z, sec = '600', file] = process.argv.slice(2);
const FILA = file ? JSON.parse(fs.readFileSync(file)) : [
  { cls: 'lama', sx: 'm', lv: 60, vesti: 'z.s=mietitore4 z.d=mietitore4 z.m=negromante3 z.e=lama3 t.dr=notte t.pi=fumo t.or=oro au=corvi ac=viola', aura: true },
  { cls: 'negromante', sx: 'f', lv: 60, vesti: 'z.p=ombra4 z.s=lama4 z.v=lama3 z.g=ombra3 z.i=ombra3 z.e=volto_omote z.m=- t.pi=lacca t.st=fumo au=anime ac=luna', aura: true },
  { cls: 'ombra', sx: 'f', lv: 60, vesti: 'z.p=mietitore3 z.s=- z.m=ombra1 z.e=- z.v=mietitore4 t.dr=zafferano co=ombra au=ombra ac=sangue bc=-', aura: true },
  { cls: 'mietitore', sx: 'm', lv: 60, vesti: 'z.p=lama2 z.s=ombra4 z.e=negromante3 z.g=lama4 z.i=lama4 z.b=lama4 t.dr=giada t.pi=bronzo t.cu=fumo co=- au=guerra ac=gelo', aura: true },
  { cls: 'lama', sx: 'f', lv: 60, vesti: 'z.p=negromante4 z.s=negromante4 z.v=ombra4 z.m=lama0 z.e=campana_kotoba t.st=porpora t.dr=porpora t.os=fumo au=-', aura: true },
];
const AURA = { lama: 'grido_guerra', ombra: 'velo_ombra', mietitore: 'ali_corvo', negromante: 'aura_anime' };
const attesa = (ms) => new Promise((r) => setTimeout(r, ms));

async function uno(f, i) {
  const ws = new WebSocket(`ws://127.0.0.1:${porta}/ws`), attese = [], manda = (m) => ws.send(JSON.stringify(m));
  ws.on('message', (raw) => { const m = JSON.parse(raw); if (m.t === 'err' || m.t === 'auth_err') console.log(f.cls, m.m); for (const w of [...attese]) if (w.f(m)) { attese.splice(attese.indexOf(w), 1); w.ok(m); } });
  const aspetta = (q) => new Promise((ok) => attese.push({ f: q, ok }));
  await new Promise((ok) => ws.on('open', ok));
  manda({ t: 'register', user: 'fila' + (i + 1), pass: 'prova1' });
  let l = await aspetta((m) => m.t === 'chars' || m.t === 'auth_err');
  if (l.t !== 'chars') { manda({ t: 'login', user: 'fila' + (i + 1), pass: 'prova1' }); l = await aspetta((m) => m.t === 'chars'); }
  if (!l.list.length) { manda({ t: 'create', name: 'Fila' + 'abcdefgh'[i], cls: f.cls, kd: ['fenice', 'tigre', 'drago'][i % 3], sex: f.sx }); l = await aspetta((m) => m.t === 'chars' && m.list.length); }
  manda({ t: 'play', id: l.list[0].id });
  await aspetta((m) => m.t === 'enter');
  const dici = async (m) => { manda({ t: 'chat', m }); await attesa(250); };
  for (const c of ['/pronto ' + f.lv, '/immortale', `/tp ${+x + (i - (FILA.length - 1) / 2) * 3.2} ${+z}`, '/guardaroba ' + f.vesti]) await dici(c);
  if (f.aura) { manda({ t: 'skill', s: AURA[f.cls] }); await attesa(300); }
  console.log(`${i + 1} ${f.cls} al suo posto`);
}
await Promise.all(FILA.map(uno));
console.log('pronti');
await attesa(+sec * 1000);
process.exit(0);
