// I pezzi unici dei tre Esattori: quello che ognuno di loro prende, chi lo batte se lo riporta a casa. Omote prende i volti, Nanashi i nomi, Kotoba le parole.
// Otto in tutto: un copricapo per Esattore (lo può portare chiunque) e un'arma per ogni tipo. Ognuno ha una figura sua (godot/script/unici.gd) e un `potere`, le
// cui regole stanno in server/unici.js. Qui i numeri, e i testi che legge chi gioca. Questo file non importa niente: lo legge data.js.
//
// Quanto vale un potere: per le armi fra il 4 e l'8% dei danni di chi le porta (tools/sim/veloce.mjs --unici), per i copricapi un aiuto a restare in piedi o ad
// andare più in fretta. Un'arma leggendaria qualunque, ben potenziata, resta buona: l'unica è più bella, non obbligatoria.
export const POTERI = {
  prestito: { nome: 'Facce in Prestito', pct: 3, max: 4, dur: 14, grossi: 9, maxGrossi: 2,       // +pct% ai danni per faccia; da élite e boss una ogni `grossi` secondi di lotta
    spiega: 'Chi uccidi ti lascia la sua faccia per 14 secondi: ti gira dietro la testa e fai il 3% di danni in più. Fino a quattro. Élite e boss te ne lasciano una ogni 9 secondi di lotta, non più di due.' },
  due_facce: { nome: 'Riso e Pianto', ogni: 1.2, riso: 2, pianto: { mult: [0.34, 0], dur: 4, every: 1 },
    spiega: 'I colpi critici si danno il cambio. Uno ride: ti ridà il 2% della vita. Il successivo piange: il nemico sanguina per 4 secondi.' },
  sipario: { nome: 'Cala il Sipario', colpi: 8, caduto: 3, ogni: 3, m: 5, quanti: 8, mult: 1.15, altri: 0.5,       // chi cade vale `caduto` colpi; altri: che parte ne prende chi non è il bersaglio
    spiega: 'Ogni otto colpi a segno (chi cade ne vale tre) il sipario crolla sul bersaglio e su chi gli sta attorno.' },
  mai_scritto: { nome: 'Mai Scritto', attesa: 180, torna: 30, scordano: 4, salvo: 1.2,
    spiega: 'Il colpo che ti ucciderebbe non ti trova: il tuo nome non è scritto da nessuna parte. Torni al 30% della vita e per 4 secondi i mostri si scordano di te. Una volta ogni tre minuti; nell\'Arena no.' },
  pennello: { nome: 'Scrivere un Nome', colpi: 5, pct: 9, dur: 9, m: 5, quanti: 6, mult: 0.55,
    spiega: 'La quinta freccia a segno scrive il nome del nemico: per 9 secondi gli fai il 9% di danni in più. Se cade mentre è scritto, l\'inchiostro schizza su chi gli sta vicino.' },
  registro: { nome: 'A Conti Fatti', basi: 7,
    spiega: 'Ogni sette colpi base il registro si chiude: il prossimo colpo finale non costa niente e vale come se avessi tutti i punti.' },
  campana_muta: { nome: 'Con Comodo', colpi: 8, attesa: 7, m: 6, stun: 1.5, scudo: 8, dur: 6,
    spiega: 'Ogni otto colpi che prendi la campana suona, al più una volta ogni 7 secondi: stordisce chi hai attorno e ti copre con uno scudo dell\'8% della vita.' },
  rintocco: { nome: 'Il Rintocco', colpi: 9, ogni: 3, m: 6, quanti: 8, mult: 1.15, altri: 0.5, minaccia: 3,
    spiega: 'Ogni nove colpi a segno la spada suona: l\'onda colpisce tutti i nemici attorno a te, e chi la sente si volta dalla tua parte.' },
};
// gli effetti che si vedono fra quelli attivi (si aggiungono a BUFFS)
export const BUFFS_UNICI = {
  volto_prestito: { name: 'Facce in Prestito', glyph: '面', dur: POTERI.prestito.dur, stats: { dmgPct: [POTERI.prestito.pct, POTERI.prestito.pct] }, desc: 'Porti le facce di chi hai ucciso: danni aumentati per ognuna.' },
  pianto: { name: 'Pianto', glyph: '泣', dur: 4, debuff: true, tipo: 'sangue', desc: 'La faccia che piange: sanguina.' },
};

const arma = (wt, glyph, v) => ({ type: 'weapon', wt, glyph, lvl: 60, tier: 4, price: 320000, ...v });
const capo = (v) => ({ type: 'head', glyph: '兜', aspetto: 'elmo_drago', lvl: 60, tier: 4, def: 41, price: 260000, ...v });
export const OGGETTI_UNICI = {
  // ---- Omote, l'Esattore dei Volti
  volto_omote: capo({ name: 'Il Volto in Prestito', boss: 'esa_omote', unico: true, potere: 'prestito', fissi: [['atkPct', 7], ['matkPct', 7]], desc: 'La più vecchia delle sue maschere. Dietro, legate con un filo rosso, ci sono quelle che non ha fatto in tempo a restituire.' }),
  pugnali_riso: arma('daggers', '刃', { name: 'Riso e Pianto', atk: 143, boss: 'esa_omote', unico: true, potere: 'due_facce', fissi: [['critDmg', 16], ['crit', 4]], desc: 'Due lame, due facce, lo stesso attore. Non si è mai capito quale delle due fosse la vera.' }),
  falce_sipario: arma('scythe', '鎌', { name: 'Il Sipario', atk: 171, boss: 'esa_omote', unico: true, potere: 'sipario', fissi: [['aoeDmg', 14], ['monDmg', 10]], desc: 'Il ferro è quello che reggeva la tenda del palco. La tenda è rimasta attaccata.' }),
  // ---- Nanashi, l'Esattrice dei Nomi
  velo_nanashi: capo({ name: 'Il Velo di Chi Non è Scritto', boss: 'esa_nanashi', unico: true, potere: 'mai_scritto', fissi: [['hp', 420], ['dmgRed', 6]], desc: 'Una falda larga di lacca nera, e tutto attorno tavolette senza nome. Una è la tua: per questo è vuota.' }),
  arco_pennello: arma('bow', '弓', { name: 'Il Pennello', atk: 139, range: 18, boss: 'esa_nanashi', unico: true, potere: 'pennello', fissi: [['bossDmg', 12], ['haste', 4]], desc: 'Con questo scriveva i nomi. Teso, scrive ancora: solo più in fretta, e da più lontano.' }),
  bastone_registro: arma('staff', '杖', { name: 'Il Registro', atk: 43, matk: 169, range: 18, boss: 'esa_nanashi', unico: true, potere: 'registro', fissi: [['matkPct', 7], ['haste', 4]], desc: 'Il rotolo è lungo quanto il mondo, ma le ultime righe sono in bianco. Decidi tu chi ci va.' }),
  // ---- Kotoba, l'Esattore delle Parole
  campana_kotoba: capo({ name: 'La Campana Muta', def: 46, boss: 'esa_kotoba', unico: true, potere: 'campana_muta', fissi: [['hp', 520], ['def', 26]], desc: 'Dentro è buio, e si sente solo il proprio respiro. Fuori, ogni colpo che prendi è una parola che non hai detto.' }),
  spada_rintocco: arma('sword', '剣', { name: "L'Ultimo Rintocco", atk: 171, boss: 'esa_kotoba', unico: true, potere: 'rintocco', fissi: [['monDmg', 10], ['atkPct', 6]], desc: 'Era il battaglio della sua campana. Lui diceva sempre «con comodo»: lei no.' }),
};
// quello che si legge nella scheda dell'oggetto, col nome del potere
for (const it of Object.values(OGGETTI_UNICI)) it.dono = [POTERI[it.potere].nome, POTERI[it.potere].spiega];
// chi lascia che cosa (i copricapi li può portare chiunque, le armi solo chi ha quel tipo in mano)
export const UNICI_DI = Object.entries(OGGETTI_UNICI).reduce((a, [id, it]) => { (a[it.boss] = a[it.boss] || []).push(id); return a; }, {});
export const PREMI_UNICI = { pct: 0.3, pieta: 4, arma: 0.6, sangue: { pct: 0.6, pieta: 2, leggendario: 0.5 } };      // probabilità alla prima vittoria del giorno; garantito alla quarta senza; se c'è la tua arma, quante volte è lei
