// Il cielo dei regni: l'ora del giorno (uguale per tutti) e il tempo che fa, zona per zona.
// Nessun import: lo leggono shared/data.js (che lo riesporta), server/cielo.js e l'esportazione per Godot.
// È solo aspetto: l'ora e il meteo non cambiano i numeri del combattimento.

export const CIELO = {
  giornoMin: 48,            // minuti veri per un giorno di gioco
  oraInizio: 9,             // che ora è quando il server parte
  // le ore del giorno: prima dell'alba e dopo `notte` è notte piena, fra `giorno` e `tramonto` è giorno pieno
  alba: 5.0, giorno: 7.0, tramonto: 18.0, notte: 20.0,
  durataMeteo: [5, 11],     // minuti veri che dura un tempo prima di cambiare
  // zone del cielo: pesi dei tempi possibili. Il client sceglie la zona da dove si è (godot/script/cielo.gd).
  zone: {
    piana: { nome: 'Terre dei Regni', meteo: { sereno: 46, nuvoloso: 18, pioggia: 16, temporale: 8, nebbia: 12 } },
    altopiano: { nome: 'Altopiano delle Spade Spezzate', meteo: { sereno: 30, nuvoloso: 18, neve: 28, bufera: 12, nebbia: 12 } },
    borgo: { nome: "Borgo dell'Aurora", meteo: { sereno: 42, neve: 44, bufera: 14 } },
    selva: { nome: 'Selva dei Mille Steli', meteo: { sereno: 26, nebbia: 34, pioggia: 28, temporale: 12 } },
    distesa: { nome: 'Distesa dei Venti Rossi', meteo: { sereno: 44, vento: 34, tempesta: 22 } },
    arena: { nome: 'Arena del Loto Cremisi', meteo: { sereno: 52, petali: 32, nuvoloso: 16 } },
    lago: { nome: 'Lago del Cielo Capovolto', meteo: { sereno: 56, petali: 20, nuvoloso: 10, nebbia: 8, pioggia: 6 } },
    vestigia: { nome: 'Vestigia del Trono Vuoto', meteo: { sereno: 12, nuvoloso: 30, cenere: 30, nebbia: 18, temporale: 10 } },
  },
  meteo: {
    sereno: { nome: 'Sereno' },
    nuvoloso: { nome: 'Nuvoloso' },
    pioggia: { nome: 'Pioggia' },
    temporale: { nome: 'Temporale' },
    nebbia: { nome: 'Nebbia' },
    neve: { nome: 'Neve' },
    bufera: { nome: 'Bufera di neve' },
    vento: { nome: 'Vento di sabbia' },
    tempesta: { nome: 'Tempesta rossa' },
    petali: { nome: 'Pioggia di petali' },
    cenere: { nome: 'Pioggia di cenere' },
  },
};

// Quanto è notte a una certa ora: 0 giorno pieno … 1 notte piena (alba e tramonto sono le due rampe).
export function fattoreNotte(h) {
  const C = CIELO;
  const liscio = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
  h = ((h % 24) + 24) % 24;
  if (h < C.alba || h >= C.notte) return 1;
  if (h < C.giorno) return 1 - liscio(C.alba, C.giorno, h);
  if (h < C.tramonto) return 0;
  return liscio(C.tramonto, C.notte, h);
}

// «14:05» da 14.09
export function oraTesto(h) {
  h = ((h % 24) + 24) % 24;
  const m = Math.floor((h % 1) * 60);
  return `${String(Math.floor(h)).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
}
