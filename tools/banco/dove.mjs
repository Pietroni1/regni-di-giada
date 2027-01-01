// Viste di `prova_mappa` davanti alle cose sparse nei tre regni: dove.mjs tombe,statua,carro [quanti] [metri] [pendenza]. Le più vicine al centro per prime. La usa mondo.sh.
import { scenografia } from '../../shared/world.js';
const [tipi, quanti = '1', metri = '3.5', pendenza = '.16'] = process.argv.slice(2), cose = scenografia();
if (!tipi) { console.error('tipi: ' + [...new Set(cose.map((o) => o.t))].sort().join(' ')); process.exit(1); }
console.log(tipi.split(',').flatMap((t) => cose.filter((o) => o.t === t).sort((a, b) => Math.hypot(a.x, a.z) - Math.hypot(b.x, b.z)).slice(0, +quanti).map((o, i) => {
  const g = (o.rot || 0) + 0.5;          // un po' di lato, non di faccia
  return `${t}${i + 1}:gioca:${(o.x + metri * Math.sin(g)).toFixed(1)}:${(o.z + metri * Math.cos(g)).toFixed(1)}:${(g * 180 / Math.PI).toFixed(0)}:${pendenza}`;
})).join(','));
