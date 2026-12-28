// LA CADENZA — il tempo dei colpi (progetto e perché: note/cadenza.md).
//
// Una regola sola, uguale per tutte le classi: **la prossima tecnica si preme quando il colpo arriva**.
//   a tempo   la tecnica dopo parte appena il corpo è libero, senza il ritorno in guardia: si va svelti e legati
//   presto    (chi pesta i tasti) il colpo dopo inciampa: parte tardi, è sporco, la Cadenza si spezza e lo Slancio se ne va
//   tardi     come sempre: il tempo globale intero, niente di guadagnato e niente di perso
// Non ci sono sequenze da imparare: qualunque tecnica può seguire qualunque altra, conta il momento.
// Il ritmo dice *quando*; *quale* lo dicono i **varchi** (qui sotto): ogni tecnica premia una situazione più delle altre.
//
// Qui ci sono numeri e regole pure, usati da server (server/cadenza.js), client (godot/script/cadenza.gd, coi numeri di
// gioco.json) e bot (tools/sim/mano.mjs). Questo file non importa niente.

export const CADENZA = {
  // --- la finestra, in millisecondi attorno all'istante in cui il colpo arriva (con l'arco: quando la freccia parte; col
  //     bastone: quando la luce lascia le mani)
  prima: 130, dopo: 210,              // dentro: «a tempo»
  primaPct: 0.36,                     // … ma prima mai più di questa parte del tempo che il colpo ci mette ad arrivare (il Colpo Rapido è a 0,28 s)
  precisoPrima: 60, precisoDopo: 75,  // dentro: «preciso»
  quasi: 90, quasiPct: 0.2,           // appena prima della finestra: né bene né male, se si era a tempo; due volte di fila è presto
  quasiLancio: 0.4,                   // … mentre si lancia un incantesimo vale l'ultima parte del lancio
  ripete: 2,                          // lo stesso tasto premuto ancora tante volte prima che la tecnica parta: è pestare i tasti, e si inciampa lo stesso
  // --- il passo: ogni quanto parte la tecnica dopo
  svelto: 0.88, sveltoSlancio: 0.018, // a tempo: il tempo globale per 0,88, e 0,018 in meno per ogni tacca di Slancio…
  minimo: 700,                        // … ma mai sotto questi millisecondi (a mezzo secondo era «troppo spammoso»)
  inciampo: 320,                      // presto: questi millisecondi in più del tempo globale
  luce: 160,                          // un lancio a tempo dura il passo svelto meno questi: la luce deve fare in tempo a partire
  segnoLancio: 100,                   // il colpo di un lancio «arriva» questi millisecondi dopo la fine della barra
  fretta: 1.35,                       // un gesto non si affretta mai più di così (Gesti.FRETTA nel client)
  onde: 150,                          // le tecniche a ondate: vale l'ultima ondata che cade almeno questi ms prima del tempo globale
  // --- che cosa si guadagna e che cosa si perde
  tacche: { p: 2, t: 1, x: -3 },      // tacche di Slancio: preciso, a tempo, presto (tardi: nessuna)
  critico: 12,                        // un colpo preciso: +12 punti di probabilità di critico
  sporco: 0.85,                       // il colpo di chi inciampa vale l'85%
  occasione: { p: 1.6, t: 1.2, l: 0.5, q: 0.5, x: 0 },   // per quanto si moltiplica la probabilità d'Occasione
  chiusa: 5, chiusaMax: 5, chiusaPrecisa: 5,           // il finale a tempo: +5% per ogni nota della frase (fino a 5), +5% se è preciso
  tiene: 3800,                        // quanto resta viva la Cadenza senza colpi a tempo (in Serie, quanto dura la Serie)
  // --- il colpo grosso preso in pieno (le zone che si aprono a terra) e il contrattempo
  barcolla: 650,                      // ms senza poter lanciare tecniche
  contrattempo: 450,                  // l'interruzione data negli ultimi 450 ms prima del colpo…
  contraccolpo: 2.6,                  // … glielo rivolta contro: danno in attacchi, critico sicuro
  contraPostura: 0.45,                // … e toglie questa parte della Postura a élite e boss
  contraStun: 1.2,                    // … e allunga lo stordimento di tanti secondi
  // --- i varchi: che cosa vale in più una tecnica presa a tempo nella situazione che premia
  varcoPunti: 1, varcoFrase: 1,       // un colpo base: un punto (o un Marchio) in più, e la catena cresce di due invece che di uno
  varcoFinale: 25, varcoResto: 2,     // un colpo finale: +25% (danni o cura) e lascia due punti (all'Ombra, che non ne ha, `varcoEnergia`)
  varcoEnergia: 15,
  varcoRicarica: 0.6,                 // una mossa di Via: la sua ricarica dura sei decimi
  arrivo: 1500,                       // ms dopo uno scatto in cui vale «arrivo»
  rivalsa: 3000, rivalsaPct: 8,       // ms dopo un colpo preso in cui vale «rivalsa»; colpo grosso = almeno questa % della vita, scudo compreso, o una zona a terra
  ferito: 0.35, feritoAmico: 0.5,     // sotto questa parte di vita un nemico, o un compagno da curare, è «ferito»
  mucchio: 3, mucchioRaggio: 5,       // tanti nemici entro tanti metri
  // --- la rete: di quanto può essere in ritardo una premuta rispetto a quello che il client dice di aver visto
  rete: 450, reteAnticipo: 60,
};

// I VARCHI — il campo `premia` di una tecnica (SKILLS) dice quale di queste situazioni la premia. Non è un ordine di tasti: sono cose che succedono
// (al nemico, a chi gioca, tutt'attorno) e che si vedono. `nome` sta nel libro delle tecniche («Varco: …»), `dice` nella loro descrizione.
export const VARCHI = {
  carica: { nome: 'chi carica un colpo', dice: 'sul nemico che sta caricando un colpo' },
  scoperto: { nome: 'chi è stordito', dice: 'sul nemico stordito o squilibrato' },
  spalle: { nome: 'alle spalle', dice: 'alle spalle del nemico' },
  arrivo: { nome: 'arrivando di scatto', dice: 'appena arrivi con lo scatto' },
  rivalsa: { nome: 'dopo una botta presa', dice: 'subito dopo aver preso un colpo grosso' },
  ferito: { nome: 'chi è quasi finito', dice: 'sul nemico a cui resta un terzo di vita' },
  soccorso: { nome: 'chi sta per cadere', dice: 'su chi è sotto metà vita' },
  istante: { nome: "l'ultimo istante", dice: "nell'ultimo mezzo secondo prima che il nemico colpisca" },          // delle interruzioni: è il contrattempo, qui sopra
  mucchio: { nome: 'il branco stretto', dice: 'dove tre nemici o più stanno stretti' },
};

// Quando arriva a segno il gesto di ogni tecnica del tempo globale, e da quando il corpo è libero (secondi, a velocità
// naturale). Sono le misure di godot/dati/gesti.json (`segni`, `libero`): se un gesto cambia si ricopiano qui
// (`node tools/prove/cadenza.mjs` controlla che siano uguali).
export const TEMPI = {
  squarcio: [0.37, 0.73], fendente: [0.5, 0.9], affondo_ira: [0.49, 0.89], lama_tuono: [0.53, 0.93], martello_monte: [0.52, 0.94],
  colpo_rapido: [0.28, 0.6], ventaglio: [0.34, 0.68], taglio_netto: [0.44, 0.86], taglio_finale: [0.46, 0.9], freccia_perforante: [0.5, 0.92],
  pugno_ferro: [0.32, 0.72], calcio_gru: [0.4, 0.84], onda_chi: [0.5, 1.0], raffica: [0.66, 1.02], vortice_interiore: [0.48, 0.98],
  dardo_luce: [0.16, 0.5], sfera_celeste: [0.43, 0.72], lancia_luce: [0.46, 0.86], giudizio_cielo: [0.52, 0.92], tocco_curativo: [0.38, 0.86],
  // a ondate: conta il primo segno, le altre cadono ogni `waveGap`
  danza_lame: [0.24, 1.28], pioggia_frecce: [0.88, 0.98],
  giudizio_tuoni: [0.45, 1.84], mille_ombre: [0.34, 1.42], drago_celeste: [0.45, 1.78], collera_cielo: [0.5, 2.62],
};
// gli scatti che portano addosso al nemico: da fermi sono loro la prima battuta, e la tecnica dopo si preme quando il piede tocca terra
export const TEMPI_SCATTO = { carica: 0.24, passo_ombra: 0.24, ala_vento: 0.3, calcio_volante: 0.28 };
// … con l'arco in mano, dove il gesto è un altro
export const TEMPI_ARCO = { colpo_rapido: [0.34, 0.64], ventaglio: [0.38, 0.72], taglio_netto: [0.5, 0.92] };
// un incantesimo reso istantaneo (Congiunzione) ha il gesto brevissimo: si aspetta che la luce voli
const ISTANTANEO = 0.36;

export function tempiDi(id, arma) {
  return (arma === 'bow' && TEMPI_ARCO[id]) || TEMPI[id] || [0.4, 0.8];
}

/** Il passo svelto: ogni quanto parte la tecnica dopo, per chi va a tempo. `pieno` = tempo globale di adesso, in ms. */
export function passoSvelto(pieno, slancio) {
  const C = CADENZA;
  return Math.round(Math.max(C.minimo, pieno * (C.svelto - C.sveltoSlancio * Math.max(0, slancio || 0))));
}

/** Quanto dura il lancio di un incantesimo partito a tempo. `lancio` = quanto durerebbe (ms, già con la Rapidità). */
export function lancioSvelto(lancio, pieno, slancio) {
  return Math.round(Math.max(300, passoSvelto(pieno, slancio) * Math.max(1, lancio / pieno) - CADENZA.luce));
}

/**
 * La battuta di una tecnica appena partita: quando arriva il suo colpo e quando può partire la prossima, in ms da adesso.
 *   sk      voce di SKILLS            arma   tipo dell'arma in mano ('bow' cambia i gesti)
 *   pieno   tempo globale (ms)        slancio   tacche accese
 *   lancio  ms del tempo di lancio (0 = istantanea)      legata   è partita a tempo: il gesto si affretta quanto serve
 * → { segno, svelto, pieno, quasi, onde, prima, vel }   (prima, quasi = larghezza della finestra e del margine; onde = 1 a ondate, 2 un lancio;
 *    vel = a quanto va il gesto)
 */
export function battuta({ sk, arma, pieno, slancio = 0, lancio = 0, legata = false }) {
  const C = CADENZA, [arriva, libero] = tempiDi(sk.id, arma);
  if (lancio > 0) return { segno: lancio + C.segnoLancio, svelto: lancio + C.luce, pieno: Math.max(lancio, pieno), quasi: Math.round(lancio * C.quasiLancio), onde: 2, prima: C.prima, vel: 1 };
  const svelto = passoSvelto(pieno, slancio);
  if ((sk.waves || 1) > 1) {
    let segno = arriva * 1000;
    for (let i = 1; i < sk.waves; i++) if ((arriva + i * sk.waveGap) * 1000 <= pieno - C.onde) segno = (arriva + i * sk.waveGap) * 1000;
    segno = Math.min(segno, pieno - C.onde);
    return { segno: Math.round(segno), svelto: Math.round(Math.max(svelto, segno + 90)), pieno, quasi: 0, onde: 1, prima: Math.round(Math.min(C.prima, segno * C.primaPct)), vel: 1 };
  }
  const vel = legata ? Math.max(1, Math.min(C.fretta, libero * 1000 / svelto)) : 1;
  const segno = (sk.cast ? Math.max(arriva, ISTANTANEO) : arriva) * 1000 / vel;
  return { segno: Math.round(segno), svelto, pieno, quasi: Math.round(Math.min(C.quasi, segno * C.quasiPct)), onde: 0, prima: Math.round(Math.min(C.prima, segno * C.primaPct)), vel: Math.round(vel * 100) / 100 };
}

/** La battuta di uno scatto partito da fermi: niente tempo globale, si preme quando si arriva. Chi preme prima parte all'arrivo, e non inciampa. */
export function battutaScatto(id) {
  const ms = Math.round((TEMPI_SCATTO[id] || 0) * 1000);
  return ms ? { segno: ms, svelto: ms, pieno: ms, quasi: ms, onde: 1, prima: Math.round(Math.min(CADENZA.prima, ms * CADENZA.primaPct)), vel: 1 } : null;
}

/**
 * Com'è una premuta arrivata `ms` millisecondi dopo l'inizio della tecnica in corso (di cui `b` è la battuta):
 *   'p' preciso · 't' a tempo · 'q' quasi (un soffio prima: non conta) · 'x' presto, si inciampa · 'l' tardi
 * Durante una tecnica a ondate non si inciampa mai. `era`: il giudizio di prima (il «quasi» si perdona a chi era a tempo, non a chi pesta i tasti).
 */
export function giudica(b, ms, era = '') {
  const C = CADENZA, d = ms - b.segno;
  if (d < -b.prima) return b.onde === 1 || (d >= -b.prima - b.quasi && (b.onde === 2 || (era !== 'q' && era !== 'x'))) ? 'q' : 'x';
  if (d > C.dopo) return 'l';
  return d >= -C.precisoPrima && d <= C.precisoDopo ? 'p' : 't';
}

/** Fra quanti ms dall'inizio della tecnica in corso può partire quella premuta con quel giudizio. */
export function attesa(b, come) {
  if (come === 'p' || come === 't') return b.svelto;
  return come === 'x' ? b.pieno + CADENZA.inciampo : b.pieno;
}
