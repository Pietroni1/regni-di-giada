// ruba.mjs porta: si collega con lo stesso account del client in prova, resta tre secondi e se ne va (lo chiama cadute.sh)
import WebSocket from 'ws';

const ws = new WebSocket(`ws://localhost:${process.argv[2]}/ws`);
ws.on('open', () => ws.send(JSON.stringify({ t: 'login', user: 'admin', pass: 'prova1' })));
ws.on('message', (d) => { if (JSON.parse(d).t === 'auth_ok') console.log('un altro è entrato con lo stesso account'); });
ws.on('error', (e) => { console.log('non si collega:', e.message); process.exit(1); });
setTimeout(() => { ws.close(); process.exit(0); }, 3000);
