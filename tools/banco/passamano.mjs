// Una rete vera fra il gioco e il server: chi si collega qui viene passato di là, ma tutto arriva in ritardo, a scatti e in ordine, come fa Internet (TCP non perde
// niente: quando un pezzo va perso tutto il resto lo aspetta, e poi arriva insieme).
//   node tools/banco/passamano.mjs PORTA PORTA_SERVER [andata e ritorno ms] [tremolio ms] [ogni quanti s un singhiozzo] [quanto dura ms]
//   node tools/banco/passamano.mjs 5601 5600 100 30 6 350        buona linea di casa con un amico che scarica qualcosa
import net from 'node:net';

const [porta, server, giro = 100, tremolio = 20, ogni = 0, dura = 300] = process.argv.slice(2).map(Number);
if (!porta || !server) { console.error('passamano.mjs PORTA PORTA_SERVER [giro ms] [tremolio ms] [singhiozzo ogni s] [dura ms]'); process.exit(1); }

function versante(da, a, fermi) {
  const fila = [];
  let ultimo = 0, sveglia = null;
  const manda = () => {
    sveglia = null;
    const t = Date.now();
    while (fila.length && fila[0].quando <= t) a.write(fila.shift().pezzo);
    if (fila.length) sveglia = setTimeout(manda, Math.max(1, fila[0].quando - t));
  };
  da.on('data', (pezzo) => {
    const t = Date.now();
    ultimo = Math.max(ultimo, t + giro / 2 + Math.random() * tremolio, fermi.fino);
    fila.push({ pezzo, quando: ultimo });
    if (!sveglia) sveglia = setTimeout(manda, Math.max(0, fila[0].quando - t));
  });
  da.on('close', () => setTimeout(() => a.destroy(), giro / 2 + tremolio));
  da.on('error', () => {});
}

net.createServer((qui) => {
  const la = net.connect(server, '127.0.0.1');
  qui.setNoDelay(true); la.setNoDelay(true);
  const fermi = { fino: 0 };                               // un singhiozzo ferma le due direzioni
  const poi = () => { if (qui.destroyed) return; const q = Date.now() + dura * (0.5 + Math.random()); fermi.fino = q; setTimeout(poi, ogni * 1000 * (0.5 + Math.random())); };
  if (ogni) setTimeout(poi, ogni * 1000 * Math.random());
  versante(qui, la, fermi); versante(la, qui, fermi);
}).listen(porta, () => console.log(`passamano ${porta} → ${server}: ${giro} ms andata e ritorno, tremolio ${tremolio}${ogni ? `, un singhiozzo di ${dura} ms ogni ${ogni} s` : ''}`));
