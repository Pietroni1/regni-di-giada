// Il cielo: l'ora del giorno e il tempo che fa, zona per zona. Metodi aggiunti a World (installaCielo in fondo a
// server/world.js), come server/mappe.js. Dati in shared/cielo.js. È solo aspetto: nessun numero del gioco cambia.
//
//  · L'ora la tiene il server, così tutti vedono lo stesso cielo: un giorno dura CIELO.giornoMin minuti veri.
//  · Ogni zona del cielo ha il suo tempo (sereno, pioggia, neve…), che cambia ogni 5-11 minuti secondo i suoi pesi.
//  · Al client: messaggio `cielo` { h: ora 0-24, g: secondi veri per giorno (0 = ora ferma), m: { zona: tempo } },
//    all'ingresso, a ogni cambio e ogni 20 s (il client fa avanzare l'ora da sé fra un messaggio e l'altro).
//  · GM: /ora [0-24 | ferma | vai], /meteo [tempo [zona | tutte] | auto].
import { CIELO, fattoreNotte, oraTesto } from '../shared/cielo.js';

const NOW = () => Date.now();
const rand = (a, b) => a + Math.random() * (b - a);
const RIPETI_MS = 20000;

export function installaCielo(World) {
  Object.assign(World.prototype, {
    initCielo() {
      const t = NOW();
      this.cielo = { base: t, h0: CIELO.oraInizio, fermo: null, meteo: {}, forzato: {}, prossimo: t + RIPETI_MS };
      // si comincia col sereno dappertutto: il primo cambio arriva dopo qualche minuto
      for (const z of Object.keys(CIELO.zone)) this.cielo.meteo[z] = { tipo: 'sereno', fino: t + rand(3, 7) * 60000 };
    },

    // L'ora di adesso, 0-24.
    oraCielo() {
      const c = this.cielo;
      if (c.fermo != null) return c.fermo;
      return (((c.h0 + (NOW() - c.base) / (CIELO.giornoMin * 60000) * 24) % 24) + 24) % 24;
    },

    notteCielo() { return fattoreNotte(this.oraCielo()); },

    meteoCielo(zona) {
      const c = this.cielo;
      return c.forzato[zona] || c.forzato['*'] || (c.meteo[zona] ? c.meteo[zona].tipo : 'sereno');
    },

    cieloMsg() {
      const m = {};
      for (const z of Object.keys(CIELO.zone)) m[z] = this.meteoCielo(z);
      return { t: 'cielo', h: Math.round(this.oraCielo() * 1000) / 1000, g: this.cielo.fermo != null ? 0 : CIELO.giornoMin * 60, m };
    },

    cieloEntra(p) { this.send(p, this.cieloMsg()); },

    // Un tempo nuovo per la zona, secondo i pesi (mai lo stesso di prima, se ce n'è un altro).
    scegliMeteo(zona) {
      const pesi = CIELO.zone[zona].meteo;
      const ora = this.cielo.meteo[zona] ? this.cielo.meteo[zona].tipo : '';
      const voci = Object.entries(pesi).filter(([k]) => k !== ora);
      if (!voci.length) return ora || 'sereno';
      let r = Math.random() * voci.reduce((s, [, w]) => s + w, 0);
      for (const [k, w] of voci) { r -= w; if (r <= 0) return k; }
      return voci[0][0];
    },

    tickCielo(t) {
      const c = this.cielo;
      let cambiato = false;
      for (const z of Object.keys(CIELO.zone)) {
        if (t < c.meteo[z].fino) continue;
        c.meteo[z] = { tipo: this.scegliMeteo(z), fino: t + rand(CIELO.durataMeteo[0], CIELO.durataMeteo[1]) * 60000 };
        cambiato = true;
      }
      if (cambiato || t >= c.prossimo) {
        c.prossimo = t + RIPETI_MS;
        if (this.players.size) this.broadcast(this.cieloMsg());
      }
    },

    // true se il comando è stato gestito qui.
    comandoCielo(p, c, a) {
      if (c !== 'ora' && c !== 'meteo') return false;
      const sys = (m) => this.sys(p, m);
      const cielo = this.cielo;
      if (c === 'ora') {
        if (!p.gm || !a.length) { sys(`Sono le ${oraTesto(this.oraCielo())}${cielo.fermo != null ? ' (ora ferma)' : ''}.`); return true; }
        if (a[0] === 'ferma') cielo.fermo = this.oraCielo();
        else if (a[0] === 'vai') { if (cielo.fermo != null) { cielo.h0 = cielo.fermo; cielo.base = NOW(); cielo.fermo = null; } }
        else {
          const h = parseFloat(String(a[0]).replace(',', '.'));
          if (!(h >= 0 && h <= 24)) { sys('Uso: /ora 0-24 | ferma | vai'); return true; }
          if (cielo.fermo != null || a[1] === 'ferma') cielo.fermo = h % 24;
          else { cielo.h0 = h % 24; cielo.base = NOW(); }
        }
        sys(`Ora: ${oraTesto(this.oraCielo())}${cielo.fermo != null ? ' (ferma)' : ''}.`);
        this.broadcast(this.cieloMsg());
        return true;
      }
      // /meteo
      if (!p.gm || !a.length) {
        sys('Tempo: ' + Object.keys(CIELO.zone).map((z) => `${z} ${CIELO.meteo[this.meteoCielo(z)].nome.toLowerCase()}`).join(', ') + '.');
        return true;
      }
      if (a[0] === 'auto') { cielo.forzato = {}; sys('Il tempo torna a cambiare da sé.'); this.broadcast(this.cieloMsg()); return true; }
      if (!CIELO.meteo[a[0]]) { sys('Tempi: ' + Object.keys(CIELO.meteo).join(', ') + ' · /meteo tempo [zona | tutte] · /meteo auto'); return true; }
      const zona = !a[1] || a[1] === 'tutte' ? '*' : a[1];
      if (zona !== '*' && !CIELO.zone[zona]) { sys('Zone: ' + Object.keys(CIELO.zone).join(', ') + ', tutte'); return true; }
      if (zona === '*') cielo.forzato = {};
      cielo.forzato[zona] = a[0];
      sys(`Tempo ${CIELO.meteo[a[0]].nome.toLowerCase()} ${zona === '*' ? 'dappertutto' : 'su ' + zona} (finché non scrivi /meteo auto).`);
      this.broadcast(this.cieloMsg());
      return true;
    },
  });
}
