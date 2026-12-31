// Orologi finti per il server di prova (caricato con `node --import`). Il motore usa solo Date.now(), setInterval e setTimeout, quindi ricariche, GCD,
// rigenerazioni e danni nel tempo restano coerenti.
//
//   SIM_VELOCITA=4      il tempo corre quattro volte più in fretta (simula.mjs, farming.mjs), o più piano (0.055: le foto in combattimento)
//   SIM_PASSO=1         il tempo lo manda avanti il client che disegna (godot/script/al_passo.gd): a ogni fotogramma chiede tot millisecondi di mondo, su UDP,
//                       stessa porta del gioco, e aspetta che siano passati. Server e immagini restano insieme al millesimo anche se un fotogramma costa
//                       tre secondi e il computer è pieno. Finché nessuno guida (accesso, altri client) corre come l'orologio vero.
import { performance } from 'node:perf_hooks';

const k = Number(process.env.SIM_VELOCITA) || 1;
if (process.env.SIM_PASSO) {
  const { createSocket } = await import('node:dgram');
  const vero = performance.now.bind(performance), ogniVero = globalThis.setInterval;
  const toglieT = globalThis.clearTimeout, toglieI = globalThis.clearInterval;
  const attese = new Set();
  let ora = Date.now(), prima = vero(), guida = 0, conta = 0;
  class Attesa {
    constructor(f, ms, a, ogni) {
      const m = Math.max(1, Number(ms) || 0);
      this.f = f; this.a = a; this.ms = m; this.ogni = ogni; this.quando = ora + m; this.n = conta++;
      attese.add(this);
    }
    ref() { return this; }
    unref() { return this; }
    hasRef() { return true; }
    refresh() { this.quando = ora + this.ms; attese.add(this); return this; }
    close() { attese.delete(this); return this; }
    [Symbol.toPrimitive]() { return this.n; }
  }
  Date.now = () => Math.floor(ora);
  globalThis.setInterval = (f, ms, ...a) => new Attesa(f, ms, a, true);
  globalThis.setTimeout = (f, ms, ...a) => new Attesa(f, ms, a, false);
  globalThis.clearTimeout = (t) => (t instanceof Attesa ? attese.delete(t) : toglieT(t));
  globalThis.clearInterval = (t) => (t instanceof Attesa ? attese.delete(t) : toglieI(t));

  // manda avanti il mondo: chi scade in mezzo si fa al suo momento, in ordine
  const avanza = (ms) => {
    const fine = ora + ms;
    for (;;) {
      let primo = null;
      for (const t of attese) {
        if (t.quando <= fine && (primo === null || t.quando < primo.quando || (t.quando === primo.quando && t.n < primo.n))) primo = t;
      }
      if (primo === null) break;
      ora = Math.max(ora, primo.quando);
      if (primo.ogni) primo.quando += primo.ms; else attese.delete(primo);
      try { primo.f(...primo.a); } catch (e) { setImmediate(() => { throw e; }); }
    }
    ora = fine;
  };
  const filo = createSocket('udp4');
  filo.on('message', (m, da) => {
    const [che, quanto] = String(m).split(' ');
    if (che === 'basta') { guida = 0; prima = vero(); return; }
    guida = vero();
    avanza(Math.min(1000, Math.max(0, Number(quanto) || 0)));
    filo.send('fatto', da.port, da.address);
  });
  filo.on('error', (e) => { console.error('Orologio a passo:', e.message); process.exit(3); });
  filo.bind(Number(process.env.PORT) || 3000, '127.0.0.1');
  ogniVero(() => {
    const p = vero(), d = p - prima;
    prima = p;
    if (guida && p - guida < 900000) return;            // un quarto d'ora: caricare una mappa disegnando via software dura minuti
    guida = 0;
    avanza(Math.min(1000, d));
  }, 15);
} else if (k !== 1) {
  const t0 = Date.now(), p0 = performance.now();
  Date.now = () => Math.floor(t0 + (performance.now() - p0) * k);
  const si = globalThis.setInterval, st = globalThis.setTimeout;
  globalThis.setInterval = (f, ms, ...a) => si(f, Math.max(1, (ms || 0) / k), ...a);
  globalThis.setTimeout = (f, ms, ...a) => st(f, Math.max(0, (ms || 0) / k), ...a);
}
