// Mappe da esperienza e Arena: zone lontane dal mondo aperto, raggiunte con la Guida dei Sentieri (PNG `guida`).
// Ogni mappa è un'area percorribile attorno al suo centro (cx, cz), molto oltre le istanze della cripta, con un
// terreno proprio calcolato da altezzaMappa: il server la usa direttamente, il client Godot riceve le stesse altezze
// in griglia (tools/godot/esporta.mjs → godot/dati/mappe.bin). Coordinate «locali» = relative al centro della mappa.
// Questo file non importa nulla (data.js e world.js lo importano): niente dipendenze circolari.

export const MAPPE_X = 5000;       // oltre questa x ci sono solo le mappe (le istanze della cripta stanno a 1200 + 400 × posto)
export const MAPPE_REGIONE = 500;  // ogni mappa possiede il quadrato centro ± 500

// ------------------------------------------------------------------ definizioni
// tipo: 'caccia' (mostri e obelischi) o 'arena' (PvP libero).
// raggio: cerchio percorribile; oltre, il terreno sale (montagne o dune) e il movimento si ferma.
// arrivo: punto d'arrivo (zona sicura di raggio `sicuro`); guida: dove sta il PNG per tornare.
// branchi: [tipo, gruppi, [min, max] per gruppo, distanza minima e massima dall'arrivo]
// obelischi: [tipo, x, z] locali. tema: aspetto nel client (colori del terreno, cielo, nebbia, piante).
// L'arrivo scolpito (client: godot/script/arrivi.gd): `dritto` = metri dall'arrivo in cui la strada va dritta, poi comincia a serpeggiare (stradaMappa);
// `spoglio` = raggio senza piante attorno all'arrivo (22 se manca); `radure` = [x, z, raggio] altri posti senza piante; `urti` = gli ostacoli.
// `radura` = il posto del boss, quando se lo fa da sé: il terreno spianato a `su` metri per un giro di `piano`, che torna quello di prima a `sfuma`; dentro niente piante. Chi ci sta attorno: `urtiRadura`.
const cerchi = (x, z, r, raggio, quanti, da, a) => Array.from({ length: quanti }, (_, i) => {          // un giro di cerchi attorno a (x, z): angoli come in world.js, (sin a, cos a)
  const g = da + (a - da) * i / (quanti - 1);
  return { t: 'c', x: Math.round((x + Math.sin(g) * raggio) * 100) / 100, z: Math.round((z + Math.cos(g) * raggio) * 100) / 100, r };
});
export const MAPPE = {
  selva: {
    nome: 'Selva dei Mille Steli', tipo: 'caccia', cx: 6000, cz: 0, raggio: 160, liv: [30, 40], minLvl: 28, prezzo: 2000,
    breve: "Bambù alti come torri: briganti, scimmie urlatrici, funghi che camminano.",
    desc: 'Una foresta di bambù giganti dove il vento canta fra le canne. Briganti, scimmie urlatrici, spiriti cavi e funghi che camminano; nel cuore della selva si aggirano le Tigri di Smeraldo.',
    arrivo: { x: 0, z: -138 }, sicuro: 14, guida: { x: 4, z: -133 },
    terreno: { forma: 'colline', base: 6, ampiezza: 22, frequenza: 0.011, seme: 301, monti: { forma: 'poggi', alto: 15 } },
    branchi: [
      ['lupo_canne', 7, [4, 5], 38, 140],
      ['scimmia_urlatrice', 6, [4, 4], 50, 170],
      ['brigante_selva', 5, [3, 4], 110, 230],
      ['cerbottaniere_selva', 4, [3, 3], 120, 240],
      ['spirito_canna', 4, [3, 3], 180, 290],
      ['orso_ventre_giada', 3, [1, 1], 140, 260],
      ['tigre_smeraldo', 2, [1, 1], 220, 300],
      ['lupo_canne', 2, [10, 10], 60, 110],   // radure affollate: grind ad area
      // il Micelio (in coda: i branchi di prima restano dove sono)
      ['fungo_saltatore', 3, [4, 5], 60, 200],
      ['fungo_sporifero', 2, [3, 3], 120, 260],
      ['patriarca_micelio', 2, [1, 1], 170, 290],
    ],
    obelischi: [['obelisco_canne', -72, -20], ['obelisco_canne', 82, 12], ['obelisco_giada_marcia', 0, 112]],
    // gli steli di pietra che spuntano dal bosco: due fanno da porta sul sentiero
    pietre: [
      ['stelo_ago', -20, -92, 0, 0.6], ['stelo_ago', 18.5, -82.5, 0.79, 0.5], ['stelo_doppio', -38, -44, 0.6, 0.55],
      ['stelo_ago', 40, 14, 2.1, 0.7], ['stelo_ago', -36, 38, 4.2, 0.62], ['stelo_doppio', 44, 58, 1.9, 0.6],
    ],
    dritto: 38, spoglio: 16.5, radure: [[0, -111, 9.5], [0, -124, 6], [-23.5, -35.7, 5], [33.8, -59.4, 5], [13.2, 76.3, 5.5],
      [56, -24, 5.5], [63, 45, 9.8], [-24, 132, 9.3], [-44, 120, 9.3], [-64, 120, 9.3], [-64, 100, 9.3], [-72, 80, 9.3]],          // i tre incontri della Selva (shared/incontri.js)
    // la Radura delle Canne Cantanti, dove si desta la Madre (BOSS_MONDO.madre_canne in altolivello.js): la costruisce godot/script/radura_canne.gd. Metri dal suo centro.
    // `mazzi`: le canne morte tagliate di sbieco, [x, z, quanto è alta la più alta, quante]; `porta`: [x, z, giro], sul sentiero che viene dall'arrivo; dalla parte opposta si esce verso l'obelisco;
    // `lumi`: le canne basse con la candela dentro, ai lati del sentiero; `caduta`: una che è venuta giù, [x, z, giro, lunga]; `doni`: il tempietto e la rastrelliera dei flauti, [x, z, giro].
    radura: {
      x: 0, z: 30, su: 7, piano: 18.5, sfuma: 35, porta: [-3.1, -18.4, -0.23],
      mazzi: [[2, 18.8, 7.2, 2], [9.1, 15.8, 10.4, 3], [15.2, 11.4, 8.6, 3], [17.6, 4.1, 12.2, 4], [18.6, -3.6, 9.2, 3], [15.1, -10.2, 11.2, 3], [10, -16, 8.4, 3], [2.9, -18.1, 10.2, 3],
        [-8.6, -16.2, 9.6, 3], [-14.7, -11.9, 11.8, 4], [-17.5, -4.7, 8.8, 3], [-18.7, 3, 10.8, 3], [-15.3, 9.9, 9.4, 3], [-10.6, 15.7, 6.4, 2]],
      lumi: [[-4.2, -21.4], [0.3, -20.7], [-3.4, -25.2], [1.2, -24.6], [-2.3, -29.4], [2.4, -28.7]],
      caduta: [-9.4, 21.6, 0.62, 7.4],
      doni: [[-12.4, -15.4, 0.68], [6.6, -18.4, -0.35]],
    },
    // altri volti del coro, soli nel bosco: [x, z, giro, misura] (Arrivi.reliquie)
    reliquie: [[-25.3, -35.3, -1.37, 0.34], [35.6, -58.9, 1.28, 0.30], [15, 77.2, 1.11, 0.38]],
    urti: [
      // il Cantore: le due guance di pietra ai lati della bocca, da dove passa la strada (il passaggio è largo cinque metri)
      { t: 'b', x: -4.2, z: -111.5, hw: 1.55, hd: 4.7, rot: 0 }, { t: 'b', x: 4.3, z: -111.3, hw: 1.6, hd: 4.9, rot: 0 },
      // la canna cava dove dorme chi arriva: un giro di parete, con la porta (angolo 0,82) che guarda lo spiazzo
      ...cerchi(-7.5, -145, 0.42, 2.0, 12, 1.52, 6.40),
      // i tre volti piccoli del coro
      { t: 'c', x: -6.9, z: -121.6, r: 0.8 }, { t: 'c', x: 7.4, z: -119.2, r: 0.9 }, { t: 'c', x: 9.6, z: -127.4, r: 0.7 },
    ],
    tema: {
      cielo: '#5d8fb0', orizzonte: '#c8dcc0', nebbia: '#9cc0a2', densita: 0.0042, sole: '#f2f0d0', luce: 0.95,
      suolo: ['#1d3417', '#34502a'], macchie: '#6a6a2c', terra: '#4a3a24', roccia: '#4a4f44', lastrico: '#7a7466',
      piante: { bambu: 0.62, pino: 0.06, cespuglio: 0.05, roccia: 0.02, acero: 0.01 },
      tinte: { bambu: ['#ffffff', '#e0ffd8', '#f4ffe0'], pino: ['#c8f0c0'], cespuglio: ['#d0ffc8', '#ffffff'], acero: ['#ffe0a0'] },
      fitta: 4.0, tetto: '#24402a', accento: '#3a8a5a', quotaRoccia: 24,
    },
  },
  distesa: {
    nome: 'Distesa dei Venti Rossi', tipo: 'caccia', cx: 7000, cz: 0, raggio: 170, liv: [40, 50], minLvl: 38, prezzo: 4000,
    breve: "Dune color ruggine: predoni, serpi nella sabbia, statue che si svegliano.",
    desc: "Dune color ruggine e rocce scolpite dal vento. Predoni del deserto, serpi arrotolate nella sabbia, guerrieri d'arenaria risvegliati e miraggi che non svaniscono quando li tocchi.",
    arrivo: { x: 0, z: -150 }, sicuro: 14, guida: { x: 4, z: -145 },
    terreno: { forma: 'dune', base: 5, ampiezza: 12, frequenza: 0.008, seme: 557, monti: { forma: 'tavolati', alto: 13 } },
    branchi: [
      ['sciacallo_dune', 7, [4, 5], 38, 150],
      ['cinghiale_zanne_ferro', 5, [3, 4], 50, 170],
      ['predone_dune', 5, [4, 4], 110, 240],
      ['arciere_simun', 4, [3, 3], 130, 250],
      ['guerriero_arenaria', 4, [3, 3], 180, 300],
      ['anima_miraggio', 4, [3, 4], 150, 290],
      ['campione_arenaria', 2, [1, 1], 200, 300],
      ['tigre_sole_rovente', 2, [1, 1], 220, 310],
      ['sciacallo_dune', 2, [10, 10], 60, 110],
      // le Serpi delle Dune (in coda: i branchi di prima restano dove sono)
      ['serpe_dune', 3, [4, 5], 50, 190],
      ['serpe_sputabraci', 2, [3, 3], 130, 270],
      ['cobra_eclissi', 2, [1, 1], 190, 300],
    ],
    obelischi: [['obelisco_sabbia', -92, -30], ['obelisco_sabbia', 96, 0], ['obelisco_miraggio', 10, 122]],
    // l'arco sopra la pista che viene dall'arrivo, e i camini sparsi (vedi PIEDI: chi ne aggiunge controlli che i branchi non si spostino)
    pietre: [
      ['arco', -7, -74, 0.2, 1.25], ['camino_alto', 34, -104, 0.4, 1.05], ['camino_gemelli', -40, -52, 1.1, 0.9], ['camino_alto', 44, -46, 2.2, 0.9],
      ['camino_gemelli', -58, 22, 0.3, 1.0], ['camino_alto', 58, 48, 4.0, 1.1], ['camino_gemelli', -20, -116, 2.6, 0.85], ['camino_alto', -34, 84, 5.1, 0.95],
    ],
    dritto: 44, radure: [[9, -121, 15], [-4, -174, 10], [-42, 38.5, 8], [38.3, 98.5, 8]],
    // altri serpenti, più piccoli, finiti nella sabbia: [x, z, giro, misura], il cranio sta lì e il corpo dietro
    reliquie: [[-43.4, 34.5, 0.35, 0.9], [36.4, 97.3, 1.05, 1]],
    // Lo scheletro del cobra su cui si arriva, in metri dall'arrivo: lo mette in piedi godot/script/arrivi.gd, e da qui nascono i suoi ostacoli (urtiScheletro).
    // Le costole stanno a paia: [x, z, giro, misura, forma]; quelle dello spiazzo una ogni 2,70 m, con la guida in mezzo a due. Poi la coda che affonda nella
    // duna, il collo che scende di lato, il cappuccio coricato e il cranio, che si è voltato a guardare chi arriva.
    scheletro: {
      costole: [
        [0, -11.4, 0, 0.93, 'b'], [0, -8.7, 0, 0.97, 'a'], [0, -6, 0, 1, 'c'], [0, -3.3, 0, 1, 'a'], [0, -0.6, 0, 1, 'b'], [0, 2.1, 0, 1, 'a'], [0, 4.8, 0, 1, 'a'], [0, 7.5, 0, 0.98, 'c'], [0, 10.2, 0.04, 0.94, 'a'],
        [-0.15, -14, 0.08, 0.86, 'a'], [-0.55, -16.4, 0.2, 0.75, 'c'], [-1.3, -18.6, 0.36, 0.63, 'a'], [-2.4, -20.5, 0.55, 0.5, 'b'],
        [0.45, 12.8, 0.24, 0.87, 'a'], [1.45, 15.1, 0.5, 0.76, 'b'],
      ],
      // le vertebre senza costole: [x, metri dal suolo, z, giro, pende, misura]
      vertebre: [
        [-3.7, 2.9, -22, 0.75, 0.55, 0.46], [-4.9, 1.7, -23.1, 0.9, 0.6, 0.42], [-6.1, 0.55, -24, 1.0, 0.5, 0.38], [-7.3, 0.12, -24.6, 1.2, 0.1, 0.34], [-8.5, 0.1, -24.9, 1.45, 0, 0.3], [-9.5, 0.08, -24.9, 1.75, 0, 0.26], [-10.4, 0.06, -24.5, 2.1, 0, 0.22], [-11, 0.05, -23.9, 2.5, 0, 0.18],
        [3, 5.6, 16.9, 0.72, 0.45, 0.78], [4.7, 4.5, 18.3, 0.85, 0.6, 0.78], [6.3, 2.9, 19.4, 0.8, 0.7, 0.8], [7.7, 1.3, 20.6, 0.6, 0.5, 0.8],
        [11.2, 0.4, 35.6, -0.5, 0, 0.8], [9.9, 0.45, 37, -1.35, 0, 0.8], [8, 0.8, 36.9, -2.2, 0, 0.82],
      ],
      cappuccio: [10.2, 28, 0.2, 1], cranio: [5.8, 29.6, -0.1, 1.25],
    },
    // e il campo delle carovane
    urti: [
      { t: 'c', x: -2.6, z: -146.2, r: 0.8 }, { t: 'c', x: -9.6, z: -159.6, r: 0.3 }, { t: 'c', x: -9.9, z: -153.8, r: 0.3 }, { t: 'c', x: -7.3, z: -156.8, r: 0.5 },      // il fuoco, i due pali, la tavola
      { t: 'c', x: -9.0, z: -158.9, r: 0.95 }, { t: 'c', x: -5.95, z: -159.35, r: 1.05 }, { t: 'c', x: 6.6, z: -148.1, r: 0.9 }, { t: 'c', x: -3.6, z: -144.4, r: 0.95 },   // giare e bagagli
    ],
    tema: {
      cielo: '#c08850', orizzonte: '#f0c890', nebbia: '#e0a870', densita: 0.0036, sole: '#ffd8a0', luce: 1.25,
      suolo: ['#a0582c', '#d08a4c'], macchie: '#e8b070', terra: '#6a3a20', roccia: '#7a4a32', lastrico: '#9a7a5a',
      piante: { roccia: 0.08, cespuglio: 0.05, acero: 0.012, pino: 0.006 },
      tinte: { cespuglio: ['#c8a060', '#a08048'], acero: ['#ff9050', '#e07038'], pino: ['#a09060'] },
      fitta: 5.5, dune: 1, tetto: '#6a3220', accento: '#c8742c', quotaRoccia: 60,
    },
  },
  // Il regno caduto: una capitale in rovina attorno alla terrazza del tempio, sotto un cielo di cenere.
  vestigia: {
    nome: 'Vestigia del Trono Vuoto', tipo: 'caccia', cx: 9000, cz: 0, raggio: 165, liv: [48, 56], minLvl: 46, prezzo: 6000,
    breve: "La capitale di un regno caduto. I suoi servi continuano a servire.",
    desc: "La capitale di un regno che ha giurato troppo e mantenuto niente. Fra le colonne spezzate i servi senza nome continuano a servire, gli armigeri a fare la guardia, gli officianti a pregare un trono su cui non siede più nessuno.",
    arrivo: { x: 0, z: -146 }, sicuro: 14, guida: { x: 4, z: -141 },
    terreno: { forma: 'rovine', base: 6, ampiezza: 11, frequenza: 0.012, seme: 733, monti: { forma: 'creste', alto: 46 }, tempio: { x: 0, z: 36, r: 40, h: 7 } },
    branchi: [
      ['segugio_cenere', 6, [4, 5], 38, 150],
      ['servo_senza_nome', 6, [5, 6], 45, 180],
      ['pellegrino_cenere', 5, [3, 4], 100, 230],
      ['armigero_trono', 5, [3, 4], 120, 250],
      ['sicario_velato', 4, [3, 3], 130, 260],
      ['officiante_cieco', 4, [3, 3], 160, 290],
      ['cavaliere_giuramento', 2, [1, 1], 190, 300],
      ['guardiano_porte', 2, [1, 1], 150, 280],
      ['servo_senza_nome', 2, [10, 10], 60, 115],   // i cortili dei servi: grind ad area
    ],
    obelischi: [['obelisco_cenere', -88, -30], ['obelisco_cenere', 92, -6], ['obelisco_trono', 0, 122]],
    // La città: quello che resta in piedi. Coordinate locali; da qui nascono gli ostacoli (urtiMappe) e, nel client,
    // le rovine (godot/script/vestigia.gd). Case: [x, z, rotazione, larghezza, profondità] = un muro di fondo e uno di lato.
    citta: {
      // l'acquedotto oltre il confine: `quante` pile ogni `passo` radianti da `da` (da nord, verso est), a `oltre` metri dal confine, l'acqua a `quota`; `rotti`: pile cadute
      acquedotto: { da: -0.759, passo: 0.138, quante: 19, oltre: 5, quota: 38, rotti: [5, 6, 13] },
      tempio: { x: 0, z: 36, r: 40, colonne: 16, anello: 31 },
      porta: { x: 0, z: -112 },
      via: { z0: -104, z1: -8, larga: 10 },
      statue: [[-9, -92], [9, -92], [-9, -70], [9, -70], [-9, -48], [9, -48], [-9, -26], [9, -26]],
      trono: { x: 0, z: 55 },
      bracieri: [[-8, 45], [8, 45]],
      torre: { x: -98, z: 72, r: 4.6 },
      case: [
        [-34, -84, 0.3, 9, 7], [-56, -60, -0.5, 10, 7], [-30, -44, 1.2, 8, 6], [-66, -4, 0.8, 10, 8], [-72, 34, -0.3, 9, 7],
        [-60, 96, 2.0, 10, 7], [-30, 104, 2.8, 8, 6], [34, -82, -0.4, 9, 7], [58, -54, 0.6, 10, 7], [30, -38, -1.3, 8, 6],
        [66, 22, -0.9, 10, 8], [78, 58, 0.4, 9, 7], [54, 92, -2.2, 10, 7], [26, 108, 3.4, 8, 6], [-110, 20, 1.5, 9, 7], [112, 40, -1.6, 9, 7],
      ],
    },
    // quello che è caduto: la mano e la manica di pietra accanto alla Porta, la cima della torre
    urti: [
      { t: 'c', x: 8.9, z: -117.2, r: 0.9 }, { t: 'c', x: 7.6, z: -119.6, r: 1.25 }, { t: 'c', x: 6.5, z: -121.5, r: 0.9 }, { t: 'c', x: 8.4, z: -105.6, r: 1.6 },
      { t: 'b', x: -87.4, z: 67.8, hw: 3.4, hd: 3.2, rot: 0.7 },
      // la soglia dei pellegrini, dove si arriva: le colonne del portale, il braciere della guida, i due muri della cappella (vestigia.gd, `arrivo`)
      { t: 'c', x: -3.03, z: -135.5, r: 0.62 }, { t: 'c', x: 3.03, z: -135.5, r: 0.62 }, { t: 'c', x: 7, z: -142.8, r: 0.75 },
      { t: 'b', x: -9.65, z: -152.67, hw: 2.79, hd: 0.44, rot: -1.42 }, { t: 'b', x: -7.92, z: -155.76, hw: 0.44, hd: 2.17, rot: -1.42 },
    ],
    tema: {
      cielo: '#8d8a9e', orizzonte: '#cdc0b2', nebbia: '#a09aa4', densita: 0.0036, sole: '#f0e4d0', luce: 1.0,
      suolo: ['#3a3836', '#55504a'], macchie: '#6a6458', terra: '#3c342e', roccia: '#55525a', lastrico: '#7c7880',
      piante: { roccia: 0.05, cespuglio: 0.03 },
      tinte: { cespuglio: ['#8a8a78', '#6c6a5c'], pino: ['#56645a', '#4a5650'] },
      fitta: 6.0, tetto: '#2a2630', accento: '#6a2a30', quotaRoccia: 40, grigio: 0.82, tinta: '#b4aeb8',
    },
  },
  // Il santuario: un lago basso come uno specchio in cima ai monti, isole fiorite, passerelle di pietra e portali rossi.
  // Si cammina nell'acqua bassa (il fondo sta 30 cm sotto il pelo); al centro l'isola del santuario.
  lago: {
    nome: 'Lago del Cielo Capovolto', tipo: 'caccia', cx: 10000, cz: 0, raggio: 165, liv: [56, 64], minLvl: 54, prezzo: 8000,
    breve: "Di notte si cammina sulle stelle. I custodi non riconoscono più i vivi.",
    desc: "Un lago così fermo che il cielo ci si specchia intero: di notte si cammina sulle stelle. I custodi del santuario non riconoscono più i vivi, e quello che dorme sotto l'acqua ha il sonno leggero.",
    arrivo: { x: 0, z: -146 }, sicuro: 14, guida: { x: 4, z: -141 },
    terreno: {
      forma: 'lago', base: 8, acqua: 8, fondo: 0.3, frequenza: 0.016, seme: 941, monti: { forma: 'dolci', alto: 40 },
      // dove cadono le cascate: in quelle direzioni (sin a, cos a) i monti si aprono e l'acqua arriva fino ai piedi della parete
      cascate: [0.66, -0.80, 1.98, -2.08],
      // spiazzi asciutti [x, z, raggio, metri sopra l'acqua] e passerelle [x1, z1, x2, z2] (larghe 5 m, 12 cm sopra l'acqua)
      spiazzi: [[0, -146, 18, 0.5], [0, 0, 26, 1.1], [-92, -24, 9, 0.35], [94, 8, 9, 0.35], [0, 118, 10, 0.35], [-70, 78, 12, 0.6], [78, -84, 12, 0.6]],
      passerelle: [[0, -130, 0, -24], [-24, -4, -84, -22], [24, 2, 86, 8], [0, 24, 0, 110], [-18, 18, -62, 70], [16, -20, 70, -76]],
    },
    branchi: [
      ['volpe_lumi', 7, [4, 5], 38, 150],
      ['novizio_sommerso', 6, [4, 5], 45, 180],
      ['guardia_portali', 5, [3, 4], 100, 230],
      ['serpe_lago', 5, [3, 4], 110, 240],
      ['campana_errante', 4, [3, 3], 130, 260],
      ['sacerdote_loto', 4, [3, 3], 160, 290],
      ['leone_giada', 2, [1, 1], 150, 280],
      ['serpente_sacro', 2, [1, 1], 200, 300],
      ['volpe_lumi', 2, [10, 10], 60, 115],
    ],
    obelischi: [['obelisco_ninfee', -92, -24], ['obelisco_ninfee', 94, 8], ['obelisco_specchio', 0, 118]],
    // gli scogli coi pini che escono dall'acqua
    pietre: [
      ['stelo_ago', -26, -84, 0, 0.45], ['stelo_ago', 33, -101, 1.96, 0.36], ['stelo_ago', -34, -118, 3.0, 0.33], ['stelo_ago', 40, 20.5, 0, 0.42],
      ['stelo_ago', -30, 82, 1.96, 0.55], ['stelo_ago', 18, 102.5, 1.57, 0.4], ['stelo_doppio', -112, 42, 0.4, 0.4], ['stelo_doppio', 122, -24, 1.3, 0.42],
      ['stelo_ago', 73.5, -26.5, 1.18, 0.5],
    ],
    // ostacoli (locali): sull'isola del santuario il grande albero, la sala, la campana, i due leoni di pietra
    // portali rossi rimasti soli, piegati dall'acqua: [x, z, giro, misura]
    reliquie: [[-77.1, 91.7, 0.99, 1.05], [109.8, -15, 2.18, 0.95], [97.8, 26, 2.34, 1]],
    urti: [
      { t: 'c', x: 0, z: 9, r: 3.4 }, { t: 'b', x: -15, z: 6, hw: 4.2, hd: 4.2, rot: 0 }, { t: 'c', x: 15, z: 4, r: 2.6 },
      { t: 'c', x: -5.5, z: -22, r: 1.3 }, { t: 'c', x: 5.5, z: -22, r: 1.3 },
      // i polsi delle tre mani di pietra che escono dall'acqua (godot/script/lago.gd, `_mani`)
      { t: 'c', x: -86, z: -64, r: 1.9 }, { t: 'c', x: 62, z: 86, r: 1.9 }, { t: 'c', x: -40, z: 132, r: 1.9 },
      // l'arrivo: i gambi dei due loti che si inchinano sulla strada; i piedi dell'anello di luna, in mezzo all'acqua
      { t: 'c', x: -11.6, z: -136, r: 0.6 }, { t: 'c', x: 11.6, z: -136, r: 0.6 }, { t: 'c', x: -14, z: -63, r: 2.0 }, { t: 'c', x: 14, z: -63, r: 2.0 },
      { t: 'c', x: -8.3, z: -153.5, r: 0.35 }, { t: 'c', x: -8.8, z: -150.5, r: 0.3 }, { t: 'c', x: -5.6, z: -154.2, r: 0.3 }, { t: 'c', x: -6.7, z: -152.2, r: 0.7 },        // i gambi del baldacchino e la tavola
    ],
    tema: {
      cielo: '#3f8ee0', orizzonte: '#ffdcc8', nebbia: '#cfe4f2', densita: 0.0013, sole: '#fff0d8', luce: 1.15,
      suolo: ['#2f6a34', '#5a9a44'], macchie: '#8ab04a', terra: '#6a5a3a', roccia: '#6a6e72', lastrico: '#9a948a',
      piante: { ciliegio: 0.2, acero: 0.12, pino: 0.05, cespuglio: 0.14, roccia: 0.03 },
      tinte: { ciliegio: ['#ffffff', '#ffd0e6', '#ffe6f2'], acero: ['#ffb060', '#ff7848', '#ffd070'], pino: ['#d8ffe0'], cespuglio: ['#ffffff', '#e8ffd0', '#ffe0f0'] },
      fitta: 4.6, tetto: '#2c3a4a', accento: '#c8322a', quotaRoccia: 26,
    },
  },
  arena: {
    nome: 'Arena del Loto Cremisi', tipo: 'arena', cx: 8000, cz: 0, raggio: 58, liv: null, minLvl: 10, prezzo: 0,
    breve: "I tre regni si sfidano senza bandiere. Chi cade non perde niente.",
    desc: 'Un anello di pietra dove i guerrieri dei tre regni si sfidano senza bandiere: dentro tutti possono colpire tutti, tranne i compagni di gruppo. Nessuna perdita alla morte; si rinasce alle porte.',
    porte: 4, distNicchia: 67, nicchia: 6.5, corridoio: 3,
    terreno: { forma: 'arena', base: 2, piano: 78, seme: 911, monti: { forma: 'poggi', alto: 12 } },
    tema: {
      cielo: '#1c5fd2', orizzonte: '#bcdcfa', nebbia: '#b4d2f0', densita: 0.0009, sole: '#ffecc4', luce: 1.35,
      suolo: ['#3a5a26', '#5a7034'], macchie: '#7a7a3a', terra: '#5a4630', roccia: '#5a5650', lastrico: '#8a7e6e', grigio: 0.12, tinta: '#d6d6bc',
      piante: { ciliegio: 0.12, pino: 0.1, cespuglio: 0.09, roccia: 0.07 },
      tinte: { ciliegio: ['#ffb0c8', '#ff8cae', '#ffc8d8'], pino: ['#e0ffe0'], cespuglio: ['#ffffff', '#e8f0c8'] },
      fitta: 6.0, tetto: '#4a1a16', accento: '#b02a22', quotaRoccia: 12,
    },
  },
};
export const MAPPE_IDS = Object.keys(MAPPE);

// ------------------------------------------------------------------ mostri delle mappe (aggiunti a MOBS in data.js)
// Stessi campi di MOBS. Le élite (vita ≥ 1000) hanno la Postura; `cast` = lancio interrompibile.
const GEAR4 = ['spada_gru', 'pugnali_eclissi', 'arco_autunno', 'falce_eclissi', 'bastone_nubi', 'armatura_nubi', 'elmo_drago', 'stivali_nube'];
const comuni = (p) => [['ginseng_g', 0.06 * p], ['loto_g', 0.05 * p], ['minerale_ferro', 0.08 * p], ['frammento_obelisco', 0.012 * p]];
const elite = (p) => [['ginseng_g', 0.4, 1, 2], ['frammento_obelisco', 0.15 * p], ['essenza_celeste', 0.05 * p], ['tomo_tecnica', 0.04 * p], ['sigillo_fabbro', 0.02 * p], ...GEAR4.map(id => [id, 0.006 * p])];

export const MOBS_MAPPE = {
  // --- Selva dei Mille Steli (30-40)
  lupo_canne: { name: 'Lupo delle Canne', lvl: 30, hp: 880, atk: 92, def: 30, exp: 430, speed: 6, aggro: 9, range: 2.1, aspd: 1500, model: 'wolf', color: 0x5d6b52, scale: 1.05, respawn: 18, tael: [60, 120], drops: comuni(1) },
  scimmia_urlatrice: { name: 'Scimmia Urlatrice', lvl: 32, hp: 920, atk: 98, def: 32, exp: 480, speed: 6.5, aggro: 0, range: 2.0, aspd: 1200, model: 'monkey', color: 0x8a6a3a, scale: 1.1, respawn: 18, tael: [70, 130], drops: comuni(1) },
  brigante_selva: { name: 'Brigante della Selva', lvl: 34, hp: 980, atk: 106, def: 36, exp: 540, speed: 5.2, aggro: 11, range: 2.4, aspd: 1500, model: 'bandit', color: 0x2f4a32, scale: 1, respawn: 22, tael: [80, 150], drops: comuni(1.2) },
  cerbottaniere_selva: { name: 'Cerbottaniere Nascosto', cast: { name: 'Dardo Soporifero', ms: 1800, mult: 2.6, cd: 9000 }, lvl: 35, hp: 860, atk: 110, def: 30, exp: 580, speed: 5, aggro: 14, range: 13, ranged: true, aspd: 1900, model: 'bandit_archer', color: 0x3a5a3a, scale: 1, respawn: 24, tael: [80, 160], drops: comuni(1.2) },
  spirito_canna: { name: 'Spirito della Canna Cava', cast: { name: 'Lamento del Vento', ms: 2200, mult: 2.7, cd: 8500 }, lvl: 37, hp: 900, atk: 118, def: 28, exp: 640, speed: 4, aggro: 13, range: 12, ranged: true, magic: true, aspd: 2000, model: 'lantern', color: 0x9adf8a, scale: 1.05, respawn: 24, tael: [90, 170], drops: comuni(1.4) },
  orso_ventre_giada: { name: 'Orso dal Ventre di Giada', cast: { name: 'Zampata Sismica', ms: 2400, mult: 2.2, cd: 12000, raggio: 7 }, lvl: 36, hp: 4600, atk: 140, def: 46, exp: 2300, speed: 4.6, aggro: 0, range: 2.9, aspd: 2000, model: 'bear', color: 0x1f3a26, scale: 1.45, respawn: 90, tael: [300, 600], drops: elite(1) },
  tigre_smeraldo: { name: 'Tigre di Smeraldo', lvl: 39, hp: 5400, atk: 155, def: 48, exp: 2700, speed: 6.6, aggro: 13, range: 2.7, aspd: 1450, model: 'tiger', color: 0x3f8a5a, scale: 1.4, respawn: 120, tael: [350, 700], drops: elite(1.2) },
  obelisco_canne: { name: 'Obelisco delle Canne Spezzate', lvl: 34, hp: 22000, atk: 0, def: 40, exp: 9000, stone: true, waves: ['brigante_selva', 'scimmia_urlatrice', 'lupo_canne'], wave: 3, model: 'obelisk', color: 0x3ac07a, scale: 1.35, respawn: 360, tael: [800, 1500],
    drops: [['tomo_tecnica', 0.3], ['frammento_obelisco', 0.6, 1, 3], ['minerale_ferro', 0.8, 2, 4], ['sigillo_fabbro', 0.06], ['ginseng_g', 0.6, 2, 3], ['essenza_celeste', 0.15]] },
  obelisco_giada_marcia: { name: 'Obelisco della Giada Marcia', lvl: 39, hp: 30000, atk: 0, def: 44, exp: 13000, stone: true, waves: ['cerbottaniere_selva', 'spirito_canna', 'brigante_selva'], wave: 3, model: 'obelisk', color: 0x7ad04a, scale: 1.5, respawn: 480, tael: [1200, 2200],
    drops: [['tomo_tecnica', 0.4], ['frammento_obelisco', 0.8, 2, 3], ['essenza_celeste', 0.3, 1, 2], ['sigillo_fabbro', 0.1], ['ginseng_g', 0.6, 2, 4]] },
  // --- il Micelio (Selva, 31-38): funghi che camminano. Fermi sembrano funghi come gli altri (di notte la cappella fa
  // luce); si muovono a saltelli. Figure da codice (godot/script/famiglie.gd).
  fungo_saltatore: { name: 'Saltafungo', lvl: 31, hp: 900, atk: 95, def: 32, exp: 455, speed: 5.6, aggro: 8, range: 2.0, aspd: 1500, model: 'fungo', color: 0xc8483a, scale: 1, respawn: 18, tael: [65, 125], drops: [...comuni(1), ['cappella_fungo', 0.3]] },
  fungo_sporifero: { name: 'Soffiaspore', cast: { name: 'Nube di Spore', ms: 2000, mult: 2.6, cd: 9000 }, lvl: 34, hp: 840, atk: 106, def: 28, exp: 545, speed: 4.4, aggro: 13, range: 12, ranged: true, magic: true, aspd: 2000, model: 'fungo', color: 0x4ac0b0, scale: 1, respawn: 22, tael: [80, 150], drops: [...comuni(1.2), ['cappella_fungo', 0.3]] },
  patriarca_micelio: { name: 'Patriarca del Micelio', cast: { name: 'Pioggia di Spore', ms: 2500, mult: 2.2, cd: 12000, raggio: 7 }, lvl: 38, hp: 5000, atk: 150, def: 46, exp: 2550, speed: 4.2, aggro: 11, range: 2.9, aspd: 2000, model: 'fungo', color: 0x8a4ab0, scale: 1.6, respawn: 110, tael: [330, 650], drops: [...elite(1.1), ['cappella_fungo', 0.9, 2, 4]] },
  // --- Distesa dei Venti Rossi (40-50)
  sciacallo_dune: { name: 'Sciacallo delle Dune', lvl: 40, hp: 950, atk: 128, def: 42, exp: 760, speed: 6.4, aggro: 10, range: 2.0, aspd: 1400, model: 'wolf', color: 0xb08850, scale: 0.95, respawn: 18, tael: [110, 200], drops: comuni(1.4) },
  cinghiale_zanne_ferro: { name: 'Cinghiale dalle Zanne di Ferro', lvl: 42, hp: 990, atk: 134, def: 46, exp: 820, speed: 5.4, aggro: 0, range: 2.3, aspd: 1600, model: 'boar', color: 0x6a4a3a, scale: 1.3, respawn: 20, tael: [120, 220], drops: comuni(1.4) },
  predone_dune: { name: 'Predone delle Dune', lvl: 44, hp: 990, atk: 142, def: 46, exp: 880, speed: 5.2, aggro: 11, range: 2.4, aspd: 1500, model: 'bandit', color: 0x8a4a2a, scale: 1, respawn: 22, tael: [130, 240], drops: comuni(1.6) },
  arciere_simun: { name: 'Arciere del Simun', cast: { name: 'Freccia del Vento Rosso', ms: 1800, mult: 2.6, cd: 9000 }, lvl: 45, hp: 900, atk: 146, def: 40, exp: 920, speed: 5, aggro: 14, range: 13, ranged: true, aspd: 1900, model: 'bandit_archer', color: 0x7a3a22, scale: 1, respawn: 24, tael: [130, 250], drops: comuni(1.6) },
  anima_miraggio: { name: 'Anima del Miraggio', lvl: 46, hp: 940, atk: 150, def: 36, exp: 950, speed: 6.8, aggro: 13, range: 2.3, aspd: 1300, model: 'shade', color: 0xe0a060, scale: 1.05, respawn: 22, tael: [140, 260], drops: comuni(1.8) },
  guerriero_arenaria: { name: "Guerriero d'Arenaria", lvl: 47, hp: 990, atk: 152, def: 56, exp: 980, speed: 4.2, aggro: 10, range: 2.6, aspd: 1800, model: 'terracotta', color: 0xc89a62, scale: 1.1, respawn: 24, tael: [150, 280], drops: comuni(1.8) },
  campione_arenaria: { name: "Campione d'Arenaria", cast: { name: 'Fendente delle Dune', ms: 2600, mult: 2.4, cd: 13000, raggio: 8 }, lvl: 48, hp: 6500, atk: 190, def: 60, exp: 3600, speed: 4.4, aggro: 12, range: 3.0, aspd: 2000, model: 'terracotta', color: 0xb07040, scale: 1.5, respawn: 120, tael: [500, 900], drops: elite(1.5) },
  tigre_sole_rovente: { name: 'Tigre del Sole Rovente', lvl: 49, hp: 6000, atk: 200, def: 56, exp: 3800, speed: 6.8, aggro: 13, range: 2.7, aspd: 1450, model: 'tiger', color: 0xe08a30, scale: 1.4, respawn: 140, tael: [550, 950], drops: elite(1.6) },
  // --- le Serpi delle Dune (Distesa, 41-48): ferme stanno arrotolate nella sabbia, in caccia si alzano come cobra.
  serpe_dune: { name: 'Serpe delle Dune', lvl: 41, hp: 960, atk: 131, def: 40, exp: 790, speed: 6.2, aggro: 10, range: 2.4, aspd: 1400, model: 'serpe', color: 0xc89a5a, scale: 1, respawn: 18, tael: [115, 210], drops: [...comuni(1.4), ['pelle_serpe', 0.3]] },
  serpe_sputabraci: { name: 'Sputabraci', cast: { name: 'Sputo Rovente', ms: 1700, mult: 2.6, cd: 9000 }, lvl: 44, hp: 900, atk: 142, def: 38, exp: 885, speed: 5, aggro: 14, range: 12, ranged: true, magic: true, aspd: 1900, model: 'serpe', color: 0x8a3a22, scale: 1, respawn: 22, tael: [130, 240], drops: [...comuni(1.6), ['pelle_serpe', 0.3]] },
  cobra_eclissi: { name: "Cobra dell'Eclissi", cast: { name: "Sguardo dell'Eclissi", ms: 2400, mult: 2.4, cd: 12000, raggio: 8 }, lvl: 48, hp: 6300, atk: 190, def: 54, exp: 3550, speed: 5.2, aggro: 12, range: 3.0, aspd: 1800, model: 'serpe', color: 0x3a2a4a, scale: 1.5, respawn: 120, tael: [500, 900], drops: [...elite(1.5), ['pelle_serpe', 0.9, 2, 4]] },
  obelisco_sabbia: { name: 'Obelisco della Sabbia Cantante', lvl: 44, hp: 38000, atk: 0, def: 50, exp: 15000, stone: true, waves: ['predone_dune', 'sciacallo_dune', 'cinghiale_zanne_ferro'], wave: 3, model: 'obelisk', color: 0xe07a30, scale: 1.4, respawn: 420, tael: [1500, 2600],
    drops: [['tomo_tecnica', 0.4], ['frammento_obelisco', 0.8, 2, 4], ['essenza_celeste', 0.35, 1, 2], ['sigillo_fabbro', 0.1], ['ginseng_g', 0.6, 2, 4]] },
  obelisco_miraggio: { name: 'Obelisco del Miraggio', lvl: 49, hp: 50000, atk: 0, def: 56, exp: 21000, stone: true, waves: ['guerriero_arenaria', 'anima_miraggio', 'arciere_simun'], wave: 3, model: 'obelisk', color: 0xf0d060, scale: 1.6, respawn: 540, tael: [2200, 3600],
    drops: [['tomo_tecnica', 0.5, 1, 2], ['frammento_obelisco', 0.9, 2, 4], ['essenza_celeste', 0.5, 1, 3], ['sigillo_fabbro', 0.15], ['sigillo_ascensione', 0.06]] },
  // --- Lago del Cielo Capovolto (56-64): i custodi del santuario e quello che vive nell'acqua bassa.
  // I mostri normali restano sotto i 1000 di vita (da 1000 in su sono élite).
  volpe_lumi: { name: 'Volpe dei Lumi', lvl: 56, hp: 965, atk: 204, def: 72, exp: 1420, speed: 7.0, aggro: 12, range: 2.1, aspd: 1300, model: 'wolf', color: 0xe6c48a, scale: 1.0, respawn: 18, tael: [190, 330], drops: [...comuni(2.2), ['squama_specchio', 0.18]] },
  novizio_sommerso: { name: 'Novizio Sommerso', lvl: 57, hp: 990, atk: 210, def: 74, exp: 1480, speed: 5.4, aggro: 10, range: 2.2, aspd: 1350, model: 'bandit', color: 0x3a7a8a, scale: 1, respawn: 18, tael: [190, 340], drops: [...comuni(2.2), ['squama_specchio', 0.2]] },
  guardia_portali: { name: 'Guardia dei Portali', lvl: 58, hp: 995, atk: 218, def: 94, exp: 1540, speed: 4.8, aggro: 11, range: 2.5, aspd: 1700, model: 'bandit', color: 0xc8322a, scale: 1.05, respawn: 22, tael: [200, 350], drops: [...comuni(2.3), ['squama_specchio', 0.22]] },
  serpe_lago: { name: 'Serpe del Lago', lvl: 59, hp: 975, atk: 222, def: 70, exp: 1600, speed: 6.4, aggro: 11, range: 2.4, aspd: 1400, model: 'serpe', color: 0x6ac8d8, scale: 1, respawn: 20, tael: [200, 360], drops: [...comuni(2.3), ['squama_specchio', 0.3]] },
  campana_errante: { name: 'Lanterna dei Voti Dimenticati', cast: { name: 'Voto Spezzato', ms: 2000, mult: 2.7, cd: 8500 }, lvl: 60, hp: 940, atk: 232, def: 62, exp: 1670, speed: 4.0, aggro: 13, range: 12, ranged: true, magic: true, aspd: 2000, model: 'lantern', color: 0xff9ac0, scale: 1.15, respawn: 24, tael: [210, 370], drops: [...comuni(2.4), ['squama_specchio', 0.22]] },
  sacerdote_loto: { name: 'Sacerdote del Loto Chiuso', cast: { name: 'Preghiera Capovolta', ms: 2200, mult: 2.8, cd: 8500 }, lvl: 61, hp: 960, atk: 240, def: 60, exp: 1740, speed: 4.4, aggro: 14, range: 12, ranged: true, magic: true, aspd: 2000, model: 'bandit', color: 0xe8e0f0, scale: 1.05, respawn: 24, tael: [220, 380], drops: [...comuni(2.4), ['squama_specchio', 0.25]] },
  leone_giada: { name: 'Leone di Giada', cast: { name: 'Ruggito di Pietra', ms: 2500, mult: 2.3, cd: 12000, raggio: 8 }, lvl: 62, hp: 9800, atk: 292, def: 84, exp: 6200, speed: 6.2, aggro: 12, range: 2.9, aspd: 1700, model: 'tiger', color: 0x4ab08a, scale: 1.5, respawn: 120, tael: [1000, 1600], drops: [...elite(1.9), ['squama_specchio', 0.9, 2, 4]] },
  serpente_sacro: { name: 'Serpente del Sonno Leggero', cast: { name: 'Onda Capovolta', ms: 2700, mult: 2.4, cd: 12000, raggio: 9 }, lvl: 64, hp: 11000, atk: 305, def: 78, exp: 6900, speed: 5.4, aggro: 12, range: 3.2, aspd: 1900, model: 'serpe', color: 0xd8f0ff, scale: 1.7, respawn: 130, tael: [1100, 1800], drops: [...elite(2.0), ['squama_specchio', 0.9, 2, 4]] },
  obelisco_ninfee: { name: 'Obelisco delle Ninfee', lvl: 59, hp: 82000, atk: 0, def: 66, exp: 33000, stone: true, waves: ['guardia_portali', 'novizio_sommerso', 'volpe_lumi'], wave: 3, model: 'obelisk', color: 0xff9ac8, scale: 1.4, respawn: 480, tael: [3400, 5200],
    drops: [['tomo_tecnica', 0.6, 1, 2], ['frammento_obelisco', 1, 2, 5], ['essenza_celeste', 0.6, 2, 3], ['sigillo_fabbro', 0.2], ['ginseng_g', 0.6, 2, 4]] },
  obelisco_specchio: { name: 'Obelisco dello Specchio', lvl: 64, hp: 104000, atk: 0, def: 72, exp: 42000, stone: true, waves: ['sacerdote_loto', 'campana_errante', 'serpe_lago'], wave: 3, model: 'obelisk', color: 0xa8e8ff, scale: 1.65, respawn: 600, tael: [4400, 6400],
    drops: [['tomo_tecnica', 0.7, 1, 2], ['frammento_obelisco', 1, 3, 5], ['essenza_celeste', 0.7, 2, 4], ['sigillo_fabbro', 0.25], ['sigillo_ascensione', 0.12]] },
  // --- Vestigia del Trono Vuoto (48-56): la corte di un regno caduto. Servi (lo zombie importato), segugi, pellegrini,
  // armigeri, sicari e officianti coi completi scuri (`<classe>_t`), il Guardiano delle Porte (il golem in pietra nera).
  // ATTENZIONE: i mostri normali restano sotto i 1000 di vita (da 1000 in su il gioco li tratta da élite: Postura e bottino).
  segugio_cenere: { name: 'Segugio di Cenere', lvl: 48, hp: 960, atk: 158, def: 48, exp: 1010, speed: 6.6, aggro: 11, range: 2.1, aspd: 1400, model: 'wolf', color: 0x3a3634, scale: 1.1, respawn: 18, tael: [140, 250], drops: [...comuni(1.8), ['polvere_trono', 0.18]] },
  servo_senza_nome: { name: 'Servo Senza Nome', lvl: 49, hp: 990, atk: 160, def: 44, exp: 1040, speed: 4.4, aggro: 9, range: 2.2, aspd: 1700, model: 'bandit', color: 0x5a6a52, scale: 1, respawn: 18, tael: [140, 250], drops: [...comuni(1.8), ['polvere_trono', 0.2]] },
  pellegrino_cenere: { name: 'Pellegrino di Cenere', lvl: 50, hp: 970, atk: 170, def: 52, exp: 1090, speed: 5.6, aggro: 11, range: 2.2, aspd: 1300, model: 'bandit', color: 0x6a6258, scale: 1, respawn: 20, tael: [150, 270], drops: [...comuni(1.9), ['polvere_trono', 0.22]] },
  armigero_trono: { name: 'Armigero del Trono Vuoto', lvl: 51, hp: 995, atk: 176, def: 68, exp: 1140, speed: 4.8, aggro: 11, range: 2.6, aspd: 1700, model: 'terracotta', color: 0x2a2830, scale: 1.05, respawn: 22, tael: [160, 280], drops: [...comuni(2), ['polvere_trono', 0.25]] },
  sicario_velato: { name: 'Sicario Velato', cast: { name: 'Dardo Senza Voce', ms: 1700, mult: 2.6, cd: 9000 }, lvl: 52, hp: 930, atk: 182, def: 46, exp: 1190, speed: 5.2, aggro: 14, range: 13, ranged: true, aspd: 1900, model: 'bandit_archer', color: 0x2a2226, scale: 1, respawn: 24, tael: [160, 290], drops: [...comuni(2), ['polvere_trono', 0.25]] },
  officiante_cieco: { name: 'Officiante Cieco', cast: { name: 'Litania del Trono', ms: 2200, mult: 2.8, cd: 8500 }, lvl: 53, hp: 950, atk: 190, def: 40, exp: 1250, speed: 4.2, aggro: 13, range: 12, ranged: true, magic: true, aspd: 2000, model: 'shade', color: 0x7a5ac8, scale: 1.05, respawn: 24, tael: [170, 300], drops: [...comuni(2.1), ['polvere_trono', 0.25]] },
  cavaliere_giuramento: { name: "Cavaliere dell'Ultimo Giuramento", cast: { name: "Fendente dell'Ultimo Giuramento", ms: 2600, mult: 2.4, cd: 13000, raggio: 8 }, lvl: 54, hp: 7600, atk: 232, def: 66, exp: 4500, speed: 4.6, aggro: 12, range: 3.0, aspd: 1900, model: 'bandit', color: 0x1e1c24, scale: 1.25, respawn: 110, tael: [700, 1200], drops: [...elite(1.6), ['polvere_trono', 0.9, 2, 4]] },
  guardiano_porte: { name: 'Guardiano delle Porte', cast: { name: 'Schianto delle Porte', ms: 2800, mult: 2.3, cd: 12000, raggio: 8 }, lvl: 55, hp: 8600, atk: 240, def: 72, exp: 4900, speed: 3.8, aggro: 10, range: 3.2, aspd: 2200, model: 'terracotta', color: 0x3a3840, scale: 1.6, respawn: 120, tael: [800, 1300], drops: [...elite(1.7), ['polvere_trono', 0.9, 2, 4]] },
  obelisco_cenere: { name: 'Obelisco dei Giuramenti Infranti', lvl: 51, hp: 56000, atk: 0, def: 58, exp: 23000, stone: true, waves: ['armigero_trono', 'servo_senza_nome', 'segugio_cenere'], wave: 3, model: 'obelisk', color: 0x9a8ad0, scale: 1.4, respawn: 480, tael: [2400, 3800],
    drops: [['tomo_tecnica', 0.5, 1, 2], ['frammento_obelisco', 0.9, 2, 4], ['essenza_celeste', 0.5, 1, 3], ['sigillo_fabbro', 0.15], ['ginseng_g', 0.6, 2, 4]] },
  obelisco_trono: { name: 'Obelisco del Trono Vuoto', lvl: 56, hp: 72000, atk: 0, def: 64, exp: 30000, stone: true, waves: ['cavaliere_giuramento', 'officiante_cieco', 'sicario_velato'], wave: 3, model: 'obelisk', color: 0xc8b0ff, scale: 1.65, respawn: 600, tael: [3200, 4800],
    drops: [['tomo_tecnica', 0.6, 1, 2], ['frammento_obelisco', 1, 2, 5], ['essenza_celeste', 0.6, 2, 3], ['sigillo_fabbro', 0.2], ['sigillo_ascensione', 0.09]] },
};

// PNG delle mappe (aggiunti a NPC_ROLES in data.js)
export const NPC_MAPPE = {
  guida: { name: 'Viandante Lu', title: 'Guida dei Sentieri Lontani' },
  araldo: { name: 'Araldo Mo', title: "Araldo dell'Arena" },
};

// ------------------------------------------------------------------ rumore (copia di quello di world.js)
function hash2(ix, iz, seed) {
  let h = (Math.imul(ix, 374761393) + Math.imul(iz, 668265263) + Math.imul(seed, 982451653)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h >>> 0) / 4294967296;
}
function noise2(x, z, seed) {
  const ix = Math.floor(x), iz = Math.floor(z);
  const fx = x - ix, fz = z - iz;
  const a = hash2(ix, iz, seed), b = hash2(ix + 1, iz, seed);
  const c = hash2(ix, iz + 1, seed), d = hash2(ix + 1, iz + 1, seed);
  const u = fx * fx * (3 - 2 * fx), v = fz * fz * (3 - 2 * fz);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
export function fbmMappa(x, z, oct, seed) {
  let s = 0, amp = 1, f = 1, norm = 0;
  for (let i = 0; i < oct; i++) {
    s += noise2(x * f, z * f, seed + i * 17) * amp;
    norm += amp; amp *= 0.5; f *= 2;
  }
  return s / norm;
}
// Le rupi scolpite che stanno DENTRO le mappe (`pietre`: [forma, x, z, giro, misura], coordinate locali; le forme sono quelle di tools/effetti/rocce.py):
// dove toccano terra, in cerchi [x, z, raggio] a misura 1. Da qui nascono gli ostacoli (urtiMappe) e gli spiazzi senza piante (tools/godot/esporta.mjs).
export const PIEDI = {
  arco: [[-13.9, 0, 5.6], [13.7, 0, 4.7]],
  camino_alto: [[0.6, 0.4, 5.6]],
  camino_gemelli: [[0.4, -0.8, 5.8]],
  stelo_ago: [[0, 0, 6.4], [-4.8, 2.0, 4.4], [2.6, -5.2, 4.6]],
  stelo_doppio: [[-3.9, 0, 7.2], [5.0, 1.6, 6.3]],
  stelo_largo: [[0, 0, 12.0], [-9.8, -3.0, 6.0]],
};
export const piediPietra = ([forma, x, z, giro, misura]) => PIEDI[forma].map(([px, pz, r]) => [
  x + (px * Math.cos(giro) + pz * Math.sin(giro)) * misura, z + (pz * Math.cos(giro) - px * Math.sin(giro)) * misura, r * misura]);

const lisc = (e0, e1, x) => { const t = Math.min(1, Math.max(0, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t); };

// ------------------------------------------------------------------ geografia
// Quale mappa contiene il punto (id o null).
export function mappaAt(x, z) {
  if (!(x > MAPPE_X)) return null;
  for (const id of MAPPE_IDS) {
    const m = MAPPE[id];
    if (Math.abs(x - m.cx) < MAPPE_REGIONE && Math.abs(z - m.cz) < MAPPE_REGIONE) return id;
  }
  return null;
}

// I monti che chiudono la mappa, a `fuori` metri dal cerchio dove si cammina: salgono in fretta fino alla prima cresta e poi restano a quell'altezza
// (il cielo sta sopra: luna, aurora e nuvole si devono vedere da dentro). Ognuna ha i suoi: `T.monti` = { forma, alto in metri }.
function monti(T, lx, lz, fuori) {
  const { forma, alto } = T.monti, seme = T.seme + 5;
  const piede = lisc(0, 34, fuori), largo = fbmMappa(lx * 0.013 + 7, lz * 0.013, 2, seme), n = fbmMappa(lx * 0.035, lz * 0.035, 3, seme + 3);
  if (forma === 'poggi') {
    // colline basse e tonde: a chiudere la vista ci pensano le rupi scolpite che ci stanno sopra (rupiMappa in tools/godot/esporta.mjs)
    return piede * (5 + 6 * largo) + lisc(4, 44, fuori) * alto * lisc(0.30, 0.72, 0.62 * largo + 0.38 * n);
  }
  if (forma === 'tavolati') {
    // dune alte che si appoggiano ai tavolati: le pareti sono scolpite e ci stanno sopra (rupiMappa, `bastione`)
    return piede * (4 + 5 * n) + lisc(6, 44, fuori) * alto * lisc(0.30, 0.70, largo * 0.62 + n * 0.38);
  }
  // creste: dorsali affilate (`creste`) o monti larghi (`dolci`)
  const aspro = forma === 'creste', f = aspro ? 0.021 : 0.014;
  let c = 0, amp = 0.62;
  for (let o = 0; o < 3; o++) { const k = 1 - Math.abs(2 * noise2(lx * f * (1 << o), lz * f * (1 << o), seme + 11 + o) - 1); c += amp * (aspro ? k * k : k); amp *= 0.42; }
  return piede * (aspro ? 9 : 10) + lisc(2, 46, fuori) * alto * Math.min(1.15, c * (0.55 + 0.9 * largo));
}

// Altezza «grezza» in coordinate locali (senza lo spiazzo dell'arrivo).
function grezza(m, lx, lz) {
  const T = m.terreno, d = Math.hypot(lx, lz);
  if (T.forma === 'arena') {
    // anello piano (pavimento, porte e nicchie), poi colline tutto intorno
    if (d <= T.piano) return T.base;
    return T.base + monti(T, lx, lz, d - T.piano);
  }
  let h;
  if (T.forma === 'lago') {
    // fondo basso e quasi piano; isole dove il rumore sale; spiazzi e passerelle asciutti
    const n = fbmMappa(lx * T.frequenza, lz * T.frequenza, 4, T.seme);
    h = T.acqua - T.fondo + (fbmMappa(lx * 0.09, lz * 0.09, 2, T.seme + 4) - 0.5) * 0.12;
    const isola = lisc(0.56, 0.66, n);
    h += isola * (T.fondo + 0.5 + (n - 0.56) * 9 + fbmMappa(lx * 0.06, lz * 0.06, 2, T.seme + 7) * 1.2);
    for (const [x1, z1, x2, z2] of T.passerelle) {
      const dx = x2 - x1, dz = z2 - z1, t = Math.min(1, Math.max(0, ((lx - x1) * dx + (lz - z1) * dz) / (dx * dx + dz * dz)));
      const dp = Math.hypot(lx - x1 - dx * t, lz - z1 - dz * t);
      if (dp < 4.2) { const k = lisc(4.2, 2.5, dp), su = T.acqua + 0.12; h = h > su ? h + (su - h) * k * 0.85 : h + (su - h) * k; }
    }
    for (const [sx, sz, r, su] of T.spiazzi) {
      const ds = Math.hypot(lx - sx, lz - sz);
      if (ds < r + 5) h += (T.acqua + su - h) * lisc(r + 5, r, ds);
    }
  } else if (T.forma === 'dune') {
    // dune lunghe e ondulate, increspate dal vento
    const larga = (fbmMappa(lx * T.frequenza, lz * T.frequenza, 3, T.seme) - 0.45) * T.ampiezza;
    const fase = (lx * 0.75 + lz * 0.35) * 0.045 + fbmMappa(lx * 0.01, lz * 0.01, 2, T.seme + 3) * 6;
    const cresta = Math.pow((Math.sin(fase) + 1) / 2, 2.2) * 6.5;
    h = T.base + larga + cresta;
  } else {
    // colline e vallette
    h = T.base + (fbmMappa(lx * T.frequenza, lz * T.frequenza, 4, T.seme) - 0.45) * T.ampiezza;
    h += (fbmMappa(lx * 0.05 + 30, lz * 0.05, 2, T.seme + 9) - 0.5) * 2.5;    if (T.tempio) {
      // la terrazza del tempio: un rialzo piatto, con una rampa dolce tutto attorno
      const dt = Math.hypot(lx - T.tempio.x, lz - T.tempio.z);
      const piano = T.base + T.tempio.h;
      h += (piano - h) * lisc(T.tempio.r + 18, T.tempio.r, dt);
    }
  }
  // oltre il cerchio percorribile il terreno sale: montagne o dune alte fanno da confine
  const fuori = d - (m.raggio - 8);
  if (fuori > 0) h += monti(T, lx, lz, fuori);
  if (fuori > -12) for (const a of T.cascate || []) {
    if (lx * Math.sin(a) + lz * Math.cos(a) < 0) continue;
    const k = lisc(21, 12, Math.abs(lx * Math.cos(a) - lz * Math.sin(a))) * lisc(-12, -3, fuori) * lisc(46, 32, fuori);
    h += (T.acqua - T.fondo - 0.6 * lisc(8, 14, fuori) - h) * k;
  }
  return Math.max(1.2, h);
}

// Altezza del terreno di una mappa nel punto del mondo (0 se non è in una mappa).
export function altezzaMappa(x, z) {
  const id = mappaAt(x, z);
  if (!id) return 0;
  const m = MAPPE[id];
  const lx = x - m.cx, lz = z - m.cz;
  let h = grezza(m, lx, lz);
  if (m.arrivo) {
    // spiazzo pianeggiante all'arrivo
    if (m._hArrivo === undefined) Object.defineProperty(m, '_hArrivo', { value: grezza(m, m.arrivo.x, m.arrivo.z), enumerable: false });
    const da = Math.hypot(lx - m.arrivo.x, lz - m.arrivo.z);
    if (da < 32) h = m._hArrivo + (h - m._hArrivo) * lisc(16, 32, da);
  }
  if (m.radura) {
    const R = m.radura, dr = Math.hypot(lx - R.x, lz - R.z);
    if (dr < R.sfuma) h = R.su + (h - R.su) * lisc(R.piano, R.sfuma, dr);
  }
  return h;
}

// Gli ostacoli di uno scheletro (Distesa): i piedi delle costole, quello che sta coricato per terra, il cranio. In metri dal centro della mappa.
export function urtiScheletro({ costole, vertebre, cappuccio, cranio }, a) {
  const out = [], punto = ([x, z, giro, s], lx, lz, r) => out.push({ t: 'c', x: a.x + x + (lx * Math.cos(giro) + lz * Math.sin(giro)) * s, z: a.z + z + (lz * Math.cos(giro) - lx * Math.sin(giro)) * s, r: r * s });
  for (const c of costole) for (const sx of [-1, 1]) punto(c, sx * 4.4, -1.15, 0.42);
  for (const [x, su, z, , , s] of vertebre) if (su < 1.4) out.push({ t: 'c', x: a.x + x, z: a.z + z, r: 1.15 * s });
  for (let k = -3; k <= 3; k++) punto(cappuccio, 0, k * 2.05, 1.3);
  punto(cranio, 0, -2.1, 1.7); punto(cranio, 0, 0.9, 2.5); punto(cranio, 0, 2.6, 2.3);
  return out;
}
// Gli ostacoli delle reliquie sparse per le mappe (`reliquie`: [x, z, giro, misura]): un volto nella Selva, un cranio con le sue costole nella Distesa, le due
// colonne di un portale nel Lago. In metri dal centro della mappa.
export function urtiReliquie(id, lista) {
  const out = [];
  for (const [x, z, giro, s] of lista) {
    const c = Math.cos(giro), n = Math.sin(giro), punto = (lx, lz, r) => out.push({ t: 'c', x: x + (lx * c + lz * n) * s, z: z + (lz * c - lx * n) * s, r: r * s });
    if (id === 'selva') punto(0, 0, 5.3);
    else if (id === 'lago') { punto(-2.4, 0, 0.42); punto(2.4, 0, 0.42); }
    else { punto(0, -0.6, 2.0); punto(0, 1.6, 2.1); for (const lz of [4.6, 6.3, 8.0]) { punto(-2.4, lz - 0.6, 0.3); punto(2.4, lz - 0.6, 0.3); } }
  }
  return out;
}
// Gli ostacoli di una `radura`: ogni mazzo di canne coi suoi lumi e i suoi sassi, i due pali della porta, le canne basse del sentiero, quella caduta. In metri dal centro della mappa.
export function urtiRadura(R) {
  const out = [], c = (x, z, r) => out.push({ t: 'c', x: R.x + x, z: R.z + z, r }), [px, pz, giro] = R.porta;
  for (const [x, z, , quante] of R.mazzi) c(x, z, quante > 3 ? 1.65 : 1.5);
  for (const lato of [-3.1, 3.1]) c(px + Math.cos(giro) * lato, pz - Math.sin(giro) * lato, 0.62);
  for (const [x, z] of R.lumi) c(x, z, 0.36);
  out.push({ t: 'b', x: R.x + R.caduta[0], z: R.z + R.caduta[1], hw: 0.5, hd: R.caduta[3] / 2, rot: R.caduta[2] });
  R.doni.forEach(([x, z, rot], i) => out.push({ t: 'b', x: R.x + x, z: R.z + z, hw: i ? 1.25 : 0.8, hd: i ? 0.45 : 0.7, rot }));
  return out;
}
// Gli ostacoli delle mappe che hanno una città (coordinate del mondo, stesso formato di buildColliders in world.js).
// Li usa il client per fermare chi cammina; il server li evita quando fa nascere i branchi.
export function urtiMappe() {
  const list = [];
  for (const id of MAPPE_IDS) {
    const m = MAPPE[id], C = m.citta;
    for (const p of m.pietre || []) for (const [x, z, r] of piediPietra(p)) list.push({ t: 'circle', x: m.cx + x, z: m.cz + z, r });
    for (const u of [...(m.urti || []), ...(m.scheletro ? urtiScheletro(m.scheletro, m.arrivo) : []), ...urtiReliquie(id, m.reliquie || []), ...(m.radura ? urtiRadura(m.radura) : [])]) {
      if (u.t === 'b') list.push({ t: 'box', x: m.cx + u.x, z: m.cz + u.z, hw: u.hw, hd: u.hd, cos: Math.cos(u.rot || 0), sin: Math.sin(u.rot || 0) });
      else list.push({ t: 'circle', x: m.cx + u.x, z: m.cz + u.z, r: u.r });
    }
    if (!C) continue;
    const cerchio = (x, z, r) => list.push({ t: 'circle', x: m.cx + x, z: m.cz + z, r });
    const scatola = (x, z, hw, hd, rot = 0) => list.push({ t: 'box', x: m.cx + x, z: m.cz + z, hw, hd, cos: Math.cos(rot), sin: Math.sin(rot) });
    for (const sx of [-1, 1]) scatola(C.porta.x + sx * 7.5, C.porta.z, 2.4, 2.4);
    for (const [x, z] of C.statue) cerchio(x, z, 1.7);
    for (const [x, z] of colonneTempio(C.tempio)) cerchio(x, z, 1.05);
    scatola(C.trono.x, C.trono.z, 5.5, 3.2);
    for (const [x, z] of C.bracieri) cerchio(x, z, 0.9);
    cerchio(C.torre.x, C.torre.z, C.torre.r);
    for (const [i, [x, z, rot, w, d]] of C.case.entries()) {
      const c = Math.cos(rot), sn = Math.sin(rot);
      const loc = (lx, lz) => [x + lx * c + lz * sn, z - lx * sn + lz * c];
      const [fx, fz] = loc(0, d / 2), [lx, lz] = loc(-w / 2, 0);
      scatola(fx, fz, w / 2, 0.55, rot);       // muro di fondo
      scatola(lx, lz, 0.55, d / 2, rot);       // muro di lato
      if (i % 3 === 2) cerchio(...loc(-w / 2, d / 2), 1.55 * Math.max(w / 9, d / 7));       // la torretta d'angolo (vestigia.gd, CASE)
    }
  }
  return list;
}
// Le colonne attorno alla terrazza del tempio (locali): un anello, con il varco a sud fra due di loro.
export function colonneTempio(T) {
  const out = [];
  for (let k = 0; k < T.colonne; k++) {
    const a = Math.PI * 2 * (k + 0.5) / T.colonne;
    out.push([T.x + Math.sin(a) * T.anello, T.z + Math.cos(a) * T.anello]);
  }
  return out;
}
// Dove passa la strada dall'arrivo al centro: la x locale per ogni z. La stessa formula sta in terra_lontana.gd (`_pesi`), che la dipinge sul terreno;
// tools/godot/esporta.mjs ci tiene lontane le piante e la dà a chi dipinge le mappe.
export function stradaMappa(m, lz) {
  const onde = m.dritto ? lisc(m.dritto - 6, m.dritto + 30, Math.abs(lz - m.arrivo.z)) : 1;
  return -Math.sin(lz * 0.045) * 6 * onde;
}
// Il punto (locale) tocca un ostacolo della città? (margine in metri: per i branchi)
export function occupatoMappa(id, lx, lz, margine = 0) {
  const m = MAPPE[id];
  if (!m.citta && !m.urti && !m.pietre && !m.scheletro && !m.reliquie) return false;
  if (!m._urti) Object.defineProperty(m, '_urti', { value: urtiMappe().filter(u => mappaAt(u.x, u.z) === id), enumerable: false });
  for (const u of m._urti) {
    const r = (u.t === 'circle' ? u.r : Math.hypot(u.hw, u.hd)) + margine;
    if (Math.hypot(m.cx + lx - u.x, m.cz + lz - u.z) < r) return true;
  }
  return false;
}

// Angoli (radianti, come in world.js: direzione (sin a, cos a)) delle porte dell'arena.
export function portaArena(i) {
  const m = MAPPE.arena;
  return Math.PI * 2 * i / m.porte;
}

// Il punto (locale) è dentro una nicchia o un corridoio d'ingresso dell'arena? Restituisce l'indice della porta o -1.
function portaDi(m, lx, lz) {
  for (let i = 0; i < m.porte; i++) {
    const a = portaArena(i), sx = Math.sin(a), sz = Math.cos(a);
    const lungo = lx * sx + lz * sz, lato = lx * sz - lz * sx;
    if (Math.hypot(lx - sx * m.distNicchia, lz - sz * m.distNicchia) <= m.nicchia) return i;
    if (lungo >= m.raggio - 3 && lungo <= m.distNicchia && Math.abs(lato) <= m.corridoio) return i;
  }
  return -1;
}

// Zona sicura in una mappa: lo spiazzo d'arrivo; nell'arena le porte e le nicchie (fuori dal pavimento).
export function zonaSicuraMappa(x, z) {
  const id = mappaAt(x, z);
  if (!id) return null;
  const m = MAPPE[id], lx = x - m.cx, lz = z - m.cz;
  if (m.tipo === 'arena') return Math.hypot(lx, lz) > m.raggio ? 'mappa' : null;
  return Math.hypot(lx - m.arrivo.x, lz - m.arrivo.z) < m.sicuro ? 'mappa' : null;
}

// Nome della zona (come zoneAt in world.js).
export function zonaMappa(x, z) {
  const id = mappaAt(x, z);
  if (!id) return { name: 'Terre Lontane' };
  const safe = zonaSicuraMappa(x, z);
  return safe ? { name: MAPPE[id].nome, mappa: id, safe: 'mappa' } : { name: MAPPE[id].nome, mappa: id };
}

// Riporta un punto dentro l'area percorribile della mappa.
export function limitaMappa(id, x, z) {
  const m = MAPPE[id];
  let lx = x - m.cx, lz = z - m.cz;
  const d = Math.hypot(lx, lz);
  if (m.tipo !== 'arena') {
    const R = m.raggio;
    if (d > R) { lx *= R / d; lz *= R / d; }
    return [m.cx + lx, m.cz + lz];
  }
  if (d <= m.raggio || portaDi(m, lx, lz) >= 0) return [x, z];
  // il punto percorribile più vicino fra pavimento, corridoi e nicchie
  let best = [lx * m.raggio / d, lz * m.raggio / d], bd = d - m.raggio;
  for (let i = 0; i < m.porte; i++) {
    const a = portaArena(i), sx = Math.sin(a), sz = Math.cos(a);
    const nx = sx * m.distNicchia, nz = sz * m.distNicchia, dn = Math.hypot(lx - nx, lz - nz);
    if (dn - m.nicchia < bd) { bd = dn - m.nicchia; best = [nx + (lx - nx) / dn * m.nicchia * 0.99, nz + (lz - nz) / dn * m.nicchia * 0.99]; }
    const lungo = Math.max(m.raggio - 3, Math.min(m.distNicchia, lx * sx + lz * sz));
    const lato = Math.max(-m.corridoio, Math.min(m.corridoio, lx * sz - lz * sx));
    const cx = sx * lungo + sz * lato, cz = sz * lungo - sx * lato, dc = Math.hypot(lx - cx, lz - cz);
    if (dc < bd) { bd = dc; best = [cx, cz]; }
  }
  return [m.cx + best[0], m.cz + best[1]];
}

// Punto d'arrivo nel mondo (con un po' di dispersione). Nell'arena: una nicchia a caso (o la `porta` data).
export function arrivoMappa(id, jitter = 3, porta = -1) {
  const m = MAPPE[id];
  const j = () => (Math.random() - 0.5) * jitter;
  if (m.tipo === 'arena') {
    const i = porta >= 0 ? porta : Math.floor(Math.random() * m.porte);
    const a = portaArena(i), r = m.distNicchia + 1.5;
    return { x: m.cx + Math.sin(a) * r + j(), z: m.cz + Math.cos(a) * r + j() };
  }
  return { x: m.cx + m.arrivo.x + j(), z: m.cz + m.arrivo.z + j() };
}
