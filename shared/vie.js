// Le otto Vie: due per classe, ognuna con tecniche, meccanica e modo di giocare suoi (richiesta dell'autore del 26 dicembre: «ogni classe deve
// avere due specializzazioni diverse e con abilità e gameplay diverso»). Fino al livello 5 si gioca col corredo di base della classe
// (shared/data.js, `finoVia`); scelta la Via, colpi base, colpo finale, mossa, Risveglio e Suprema sono i suoi. Di comune restano interruzione,
// scatto e aura. Le regole che non bastano i campi delle tecniche a dire stanno in server/vie.js; qui i numeri (`motore`).
//
//   posto     il tasto a cui appartiene una tecnica (colpo, area, finale, mossa, scatto, risveglio, suprema). Il livello è del posto, non della
//             tecnica: cambiando Via non si perde niente (radiceDi in data.js).
//   perPunto  +% del colpo finale per punto speso (sennò COMBAT.concPct) · tienePunti: il finale non spende i punti
//   vita      costo in % della propria vita massima · marca: segni messi su chi è colpito (VIE[via].segni)
//   perMaturo +% sui nemici «maturi» · mozza: chi è maturo e non è élite o boss muore sul colpo
//   colpitiPts: [quanti, punti]   punti in più se ne prende almeno `quanti`
// Questo file non importa niente: lo legge data.js.

export const VIE = {
  // ----------------------------------------------------------------- Lama
  fulmine: {
    cls: 'lama', name: 'Via del Fulmine', role: 'Danni',
    desc: 'Non ti fermi mai. Ogni colpo ti porta addosso al nemico, fino a 9 metri, e se arrivi di corsa taglia anche chi trovi per strada. Lasci Statica su tutti, la Lama del Tuono la fa scoppiare e ti riporta pronto il Cavalcafulmine; chi uccidi ti ridà la Carica.',
    gioca: 'Passa da un nemico all\'altro: più ti muovi più fai male. Tuono, Cavalcafulmine, e da capo.',
    passive: {}, maestria: {},
    pts: { name: 'Statica', glyph: '雷', forma: 'fulmine', spiega: 'Una carica per ogni nemico che colpisci. La Lama del Tuono le spende tutte: più ne hai, più forte cade, su ogni nemico carico.' },
    segni: { tipo: 'statica', name: 'Statica', max: 1, dur: 10 },
    // salto: la folgore che a ogni Folgorata passa dal bersaglio agli altri carichi (metri, quanti al più, % del colpo); solo = se non ce n'è altri torna su di lui
    // tuono: metri entro cui la Lama del Tuono colpisce gli altri carichi, e con che parte del colpo
    // scarica: secondi tolti al Cavalcafulmine per ogni Statica spesa con la Lama del Tuono · caduto: e per ogni nemico ucciso
    motore: { salto: { m: 9, quanti: 3, pct: 34, solo: 44 }, tuono: { m: 12, pct: 40 }, ira: 15, scarica: 1.4, caduto: 1 },
  },
  montagna: {
    cls: 'lama', name: 'Via della Montagna', role: 'Difensore',
    desc: 'I colpi che prendi, e quelli che dai, ti alzano pietre attorno, fino a cinque: ognuna ferma una parte dei danni. Le tieni per reggere, le scagli con la Frana per far male, le sbatti a terra con le Radici per stordire e attirare tutti. Dopo una Frana metà delle pietre ti torna addosso rotolando, e ogni colpo ti porta dal nemico. Vita +15%, minaccia ×4.',
    gioca: 'Scaglia le pietre, buttati in mezzo, e te le ritrovi attorno.',
    passive: { hpPct: 15, threat: 4 }, maestria: {},
    pts: { name: 'Pietre', glyph: '岩', forma: 'pietra', spiega: 'Ti girano attorno: ognuna ferma il 5% dei danni che prendi. Le guadagni subendo e colpendo; la Frana le scaglia, le Radici le sbattono a terra.' },
    // tornano: dopo una Frana, ms prima che le pietre rotolino indietro e che parte ne torna · radici: secondi tolti alle Radici per ogni pietra scagliata
    motore: { pietra: 5, ogni: 1400, tornano: { ms: 1700, parte: 0.5 }, radici: 1 },          // pietra: % di danni in meno per ogni pietra · ogni: ms fra una pietra guadagnata subendo e la prossima
  },
  // ----------------------------------------------------------------- Ombra
  pugnali: {
    cls: 'ombra', name: 'Via dei Pugnali', role: 'Danni',
    desc: 'Assassino di veleni e lame corte. Ogni Marchio avvelena, dalle spalle ne incidi due, e il Morso della Vipera li fa scoppiare. Se il Morso uccide, il veleno passa ai nemici vicini. Richiede pugnali.',
    gioca: 'Arriva alle spalle, marchia, uccidi: il contagio prepara il prossimo.',
    passive: {}, maestria: { veleno: { mult: [0.5, 0.025], dur: 10, every: 2 } },
    motore: { contagio: { m: 8, quanti: 3, marchi: 2 } },
  },
  arco: {
    cls: 'ombra', name: "Via dell'Arco", role: 'Danni a distanza',
    desc: "Le tue frecce restano piantate: nei nemici, e per terra. Il Richiamo le strappa via tutte insieme e le fa tornare da te, trapassando chiunque trovino sulla strada. Da lontano (più di 8 metri) fai il 12% in più. Richiede un arco.",
    gioca: 'Pianta frecce, mettiti dalla parte giusta, richiamale.',
    passive: {}, maestria: { distanza: { m: 8, pct: 12 } },
    pts: { name: 'Frecce nel bersaglio', glyph: '矢', forma: 'freccia', spiega: 'Restano piantate, fino a cinque per nemico. Il Richiamo le strappa via tutte insieme, dai nemici e da terra: +60% per freccia a chi le ha addosso.' },
    segni: { tipo: 'frecce', name: 'Frecce', max: 5, dur: 20 },
    // richiamo: fin dove arriva, quanto vale ogni freccia piantata, con che parte del colpo trapassa chi sta in mezzo, larghezza della strada
    motore: { richiamo: { m: 30, pct: 60, altri: 52, passa: 30, larga: 1.3, terra: 0.34 }, terraDur: 14, laccio: { dur: 9, raggio: 1.8, stun: 2, lento: 3 }, trapassa: { oltre: 9, pct: 55 } },
  },
  // ----------------------------------------------------------------- Mietitore
  messe: {
    cls: 'mietitore', name: 'Via della Messe', role: 'Danni',
    desc: 'Il boia. Sotto il 30% di vita un nemico è maturo (lo vedi: una falce rossa gli pende sulla testa): la Decapitazione lo uccide sul colpo, e con lui tutti i maturi che la falce trova nel giro. Ogni testa ti rende il Sangue e i Teschi spesi.',
    gioca: 'Indebolisci il branco intero, poi un giro solo.',
    passive: {}, maestria: {},
    pts: { name: 'Teschi', glyph: '●', forma: 'mietitore', spiega: 'Li raccolgono i colpi base; la Decapitazione li spende. Se prende una testa te ne ridà tre, con tutto il Sangue: puoi rifarla subito.' },
    motore: { maturo: 30, giro: 6, quanti: 6, tornaPts: 3, grossi: 60 },          // grossi: +% della Decapitazione su élite e boss maturi, che non muoiono sul colpo
  },
  salasso: {
    cls: 'mietitore', name: 'Via del Salasso', role: 'Danni e tenuta',
    desc: 'Paghi i colpi con la tua vita. Meno ne hai, più fai male; te la riprendi dal sangue dei nemici che hai ferito, a dieci passi di distanza. Il debito non ti uccide mai da solo, ma chi ti sta davanti sì.',
    gioca: 'Resta vicino al bordo, e bevi prima di caderci.',
    passive: {}, maestria: {},
    pts: { name: 'Gocce', glyph: '血', forma: 'goccia', spiega: 'Le versi coi colpi base, che costano un po\' della tua vita. La Luna di Sangue le spende, e ti ridà vita per ogni nemico ferito che prende.' },
    // furia: +% di danni a vita zero (in proporzione alla vita che manca) · sotto: % di vita sotto cui i colpi non costano più
    motore: { furia: 60, sotto: 12, luna: { cura: 6, perFerito: 1.2, quanti: 5, m: 8, pct: 44 }, bevi: { m: 15, resa: 85, cura: 8, perFerito: 3, quanti: 5, scudo: 15 } },
  },
  // ----------------------------------------------------------------- Negromante
  ossario: {
    cls: 'negromante', name: "Via dell'Ossario", role: 'Danni a distanza',
    desc: "Comandi un esercito. I tuoi colpi e chi ti muore vicino lasciano Ossa: ogni osso rialza uno scheletro, fino a cinque, che combatte per venti secondi e si getta su chi indichi con la Punta d'Osso. Le Fauci della Tomba li fanno scoppiare tutti addosso al bersaglio.",
    gioca: 'Raccogli ossa, rialza, manda avanti, fai scoppiare, ricomincia.',
    passive: {}, maestria: { critPts: 1 },
    pts: { name: 'Ossa', glyph: '骨', forma: 'osso', spiega: 'Le rendono i colpi base, i critici e chi ti muore vicino. Ogni Osso rialza uno scheletro, fino a cinque in piedi. Le Fauci non le spendono: fanno scoppiare gli scheletri.' },
    motore: { servi: { max: 5, dur: 22, ogni: 1.6, mult: [0.36, 0.018], raggio: 28, attorno: 3.2, aCanto: 0.6, ordine: 25, para: 4 }, scoppio: { mult: [0.56, 0.028], raggio: 4.5, altri: 66 }, osso: { m: 20 } },
  },
  trapasso: {
    cls: 'negromante', name: 'Via del Trapasso', role: 'Guaritore',
    desc: 'Leghi i nemici con un filo d\'anime, fino a tre. Quello che fai a un nemico legato cura il compagno più ferito; quello che gli fanno i compagni cura loro. Le Anime raccolte le versi in chi ne ha bisogno, e più fili tieni più sono quelli che guariscono insieme. Cure +15%.',
    gioca: 'Tieni i fili tesi, versa quando serve.',
    passive: { healPct: 15 }, maestria: {},
    pts: { name: 'Anime', glyph: '魂', forma: 'anima', spiega: 'Le rendono i colpi base e i nemici legati quando cadono. La Trasfusione le versa in chi scegli, e più fili tieni tesi più ne arriva anche agli altri.' },
    segni: { tipo: 'filo', name: "Filo d'anime", max: 1, dur: 12 },
    motore: { fili: 3, mio: 40, altri: 4, versa: { m: 14, perFilo: 20 }, m: 26 },          // mio, altri: % dei danni a un nemico legato che diventano cura
  },
};

export const BUFFS_VIE = {
  // Risvegli: uno per Via
  risveglio_drago: { name: 'Drago del Tuono', glyph: '龍', dur: 12, stats: { dmgPct: [12, 0.4] }, risveglio: { genPct: 50, ptsExtra: 1, salto: { quanti: 6, pct: 58, solo: 48 } }, desc: 'La folgore salta su tutti i nemici carichi, più forte; la Statica si accumula il doppio in fretta e l\'Ira cresce di più.' },
  cuore_monte: { name: 'Cuore di Pietra', glyph: '巌', dur: 12, stats: { dmgPct: [12, 0.4], dmgTaken: [-10, -0.3] }, risveglio: { eco: 50, pietre: 1000 }, desc: 'Ogni secondo ti si alza una pietra attorno; i colpi base colpiscono due volte e subisci meno danni.' },
  luna_cacciatore: { name: 'Luna del Cacciatore', glyph: '狩', dur: 12, stats: { dmgPct: [10, 0.3] }, risveglio: { gratis: true, marchiExtra: 1, trapassa: true }, desc: 'I tiri non costano Energia, piantano due frecce e trapassano il bersaglio fino a chi gli sta dietro.' },
  luna_rossa: { name: 'Luna Rossa', glyph: '月', dur: 12, stats: { dmgPct: [10, 0.3] }, risveglio: { maturo: 50, ptsExtra: 1, eco: 40 }, desc: 'I nemici sono maturi già sotto metà della vita; i colpi base colpiscono due volte e danno un Teschio in più.' },
  sete_rossa: { name: 'Sete Rossa', glyph: '渇', dur: 12, stats: { dmgPct: [6, 0.2], lifesteal: [5, 0.15] }, risveglio: { furia: true, eco: 35 }, desc: 'Colpisci come se fossi in fin di vita, qualunque vita tu abbia; i colpi base colpiscono due volte e bevono.' },
  ora_morti: { name: 'Ora dei Morti', glyph: '鐘', dur: 12, stats: { dmgPct: [6, 0.2] }, risveglio: { istantanei: true, eco: 30, ptsExtra: 1 }, desc: "I colpi base sono istantanei, se ne portano dietro un secondo e lasciano due Ossa invece di una." },
  ponte_vivi: { name: 'Ponte dei Vivi', glyph: '橋', dur: 12, stats: { dmgPct: [6, 0.2] }, risveglio: { istantanei: true, tutti: true, fili: 6, ptsExtra: 1 }, desc: 'I colpi base sono istantanei, puoi tenere sei fili, e quello che curano va a tutti i compagni vicini insieme.' },
};

const C = { ombra: 0xb08ae0, vento: 0xffc070 };

export const SKILLS_VIE = {
  // ======================= VIA DEL FULMINE
  folgorata: { name: 'Folgorata', cls: 'lama', via: 'fulmine', posto: 'colpo', lvl: 5, ruolo: 'accumulo', type: 'strike', range: 'weapon', porta: 9, dmg: 'phys', mult: [1.7, 0.085], gen: 14, pts: 1, marca: 1, salta: true, glyph: '閃', color: 0x9fd4ff, fx: 'slash', desc: 'Colpo base: un taglio che ti porta addosso al nemico, fino a 9 metri, e lo lascia carico di Statica. La folgore passa subito agli altri carichi vicini. Se arrivi di corsa fa più male e taglia chi trovi per strada.' },
  cerchio_saette: { name: 'Cerchio di Saette', cls: 'lama', via: 'fulmine', posto: 'area', lvl: 5, ruolo: 'accumulo', type: 'aoe_self', porta: 9, dmg: 'phys', mult: [0.64, 0.032], radius: 5.5, gen: 10, marca: 1, colpitiPts: [1, 1, 3, 3], glyph: '環', color: 0x9fd4ff, fx: 'spin', desc: 'Colpo base ad area: entri in mezzo a loro, la spada gira e le saette le corrono dietro. Carica di Statica tutti quelli che prende.' },
  lama_tuono: { name: 'Lama del Tuono', cls: 'lama', via: 'fulmine', posto: 'finale', lvl: 5, ruolo: 'potente', finale: true, tuono: true, type: 'strike', range: 'weapon', porta: 9, dmg: 'phys', mult: [2.75, 0.138], perPunto: 13, cost: 40, glyph: '雷', color: 0x9fd4ff, fx: 'lightning', desc: 'Colpo finale: il fulmine cala con la lama sul bersaglio e, nello stesso istante, su ogni nemico carico entro 12 metri. Più Statica hai raccolto, più forte cade, e prima torna pronto il Cavalcafulmine.' },
  cavalca_fulmine: { name: 'Cavalcafulmine', cls: 'lama', via: 'fulmine', posto: 'mossa', lvl: 7, type: 'cavalca', offgcd: true, scatto: true, range: 14, salti: 4, passo: 9, dmg: 'phys', mult: [0.56, 0.028], marca: 1, cd: 14, glyph: '駆', color: 0x9fd4ff, fx: 'dash', desc: 'Mossa: diventi folgore e attraversi il bersaglio, poi il nemico più vicino a lui, poi il prossimo: quattro passaggi, e tutti restano carichi. Ti fermi accanto all\'ultimo.' },
  risveglio_drago: { name: 'Drago del Tuono', cls: 'lama', via: 'fulmine', posto: 'risveglio', lvl: 12, type: 'buff', offgcd: true, risveglio: true, buff: 'risveglio_drago', cd: 60, glyph: '龍', color: 0x6fb8ff, fx: 'risveglio', desc: 'RISVEGLIO (12 s): il drago ti si avvolge attorno. La folgore salta su tutti i nemici carichi, più forte, e la Statica cresce il doppio in fretta.' },
  // ======================= VIA DELLA MONTAGNA
  colpo_roccia: { name: 'Colpo di Roccia', cls: 'lama', via: 'montagna', posto: 'colpo', lvl: 5, ruolo: 'accumulo', type: 'strike', range: 'weapon', porta: 7, dmg: 'phys', mult: [1.72, 0.086], gen: 14, pts: 1, glyph: '石', color: 0xc0a070, fx: 'quake', desc: 'Colpo base: piombi sul nemico, da 7 metri, e gli spacchi la terra sotto i piedi. Una pietra si stacca e ti si alza attorno.' },
  scossa_monte: { name: 'Scossa', cls: 'lama', via: 'montagna', posto: 'area', lvl: 5, ruolo: 'accumulo', type: 'aoe_self', porta: 7, dmg: 'phys', mult: [0.98, 0.049], radius: 5.5, gen: 11, threat: 1.5, slow: { dur: 1.5 }, colpitiPts: [1, 1, 3, 2], glyph: '震', color: 0xc0a070, fx: 'quake', desc: 'Colpo base ad area: la terra sussulta attorno a te, rallenta tutti e ti lascia una pietra (due, se ne prendi tre o più).' },
  frana: { name: 'Frana', cls: 'lama', via: 'montagna', posto: 'finale', lvl: 5, ruolo: 'potente', finale: true, frana: { raggio: 4.5, pct: 64, stun: 0.3 }, type: 'strike', range: 13, dmg: 'phys', mult: [1.65, 0.083], perPunto: 28, cost: 35, threat: 2, glyph: '崩', color: 0xc0a070, fx: 'quake', desc: 'Colpo finale: scagli contro il bersaglio, fino a 13 metri, tutte le pietre che hai attorno. Ognuna pesa: più sono, più male fa e più a lungo stordisce chi gli sta vicino. Un momento dopo metà ti torna addosso rotolando.' },
  radici_monte: { name: 'Radici della Montagna', cls: 'lama', via: 'montagna', posto: 'mossa', lvl: 7, type: 'aoe_self', offgcd: true, provoca: true, sbatte: { pct: 45, stun: 0.35 }, radius: 8, dmg: 'phys', mult: [0.5, 0.025], gen: 15, stun: [0.6, 0], buff: 'pelle_pietra', cd: 16, glyph: '根', color: 0xc0a070, fx: 'quake', desc: 'Mossa: sbatti a terra le pietre che hai attorno. Tutti i nemici entro 8 metri ti prendono di mira e restano storditi, più a lungo per ogni pietra; per 8 secondi hai la Pelle di Pietra.' },
  cuore_monte: { name: 'Cuore di Pietra', cls: 'lama', via: 'montagna', posto: 'risveglio', lvl: 12, type: 'buff', offgcd: true, risveglio: true, buff: 'cuore_monte', cd: 60, glyph: '巌', color: 0xd0a060, fx: 'risveglio', desc: 'RISVEGLIO (12 s): ti si alza attorno una pietra ogni secondo, i colpi base colpiscono due volte, subisci meno danni.' },
  // ======================= VIA DEI PUGNALI (Colpo Rapido, Ventaglio e Passo d'Ombra restano quelli della classe)
  taglio_finale: { name: 'Morso della Vipera', cls: 'ombra', via: 'pugnali', posto: 'finale', req: 'daggers', lvl: 5, ruolo: 'potente', finale: true, type: 'strike', range: 'weapon', dmg: 'phys', mult: [1.3, 0.065], cost: 25, esplode: { pct: 60, raggio: 6, catena: 46, energia: 25 }, behind: { dmg: 30, pts: 0 }, glyph: '牙', color: 0x7ad84a, fx: 'pesante', desc: 'Colpo finale: affondi entrambe le lame e fai esplodere i Marchi del bersaglio, +60% per ogni Marchio; i nemici marchiati vicini saltano a catena. Se il bersaglio cade recuperi Energia, il Passo d\'Ombra torna pronto e il veleno passa a tre nemici vicini, con due Marchi ciascuno.' },
  danza_lame: { name: 'Danza delle Lame', cls: 'ombra', via: 'pugnali', posto: 'mossa', req: 'daggers', lvl: 10, ruolo: 'medio', type: 'aoe_target', range: 'weapon', radius: 5, dmg: 'phys', mult: [0.62, 0.031], waves: 4, waveGap: 0.3, cost: 30, cd: 16, marca: 1, glyph: '舞', color: C.ombra, fx: 'danza', desc: 'Mossa: quattro fendenti in un secondo su tutti i nemici attorno al bersaglio: ognuno incide un Marchio. Poi il Morso li fa saltare tutti.' },
  eclissi: { name: 'Eclissi', cls: 'ombra', via: 'pugnali', posto: 'risveglio', lvl: 12, type: 'buff', offgcd: true, risveglio: true, buff: 'eclissi', cd: 60, glyph: '蝕', color: 0xe8e8ff, fx: 'risveglio', desc: 'RISVEGLIO (12 s): il Colpo Rapido non costa Energia, incide due Marchi e lascia un taglio bianco d\'eclissi in più; tutti i danni aumentano.' },
  // ======================= VIA DELL'ARCO
  freccia_piantata: { name: 'Freccia Piantata', cls: 'ombra', via: 'arco', posto: 'colpo', req: 'bow', lvl: 5, ruolo: 'accumulo', type: 'strike', range: 'weapon', dmg: 'phys', mult: [1.2, 0.06], cost: 12, marca: 1, glyph: '矢', color: C.vento, fx: 'slash', desc: 'Colpo base: una freccia che resta piantata nel nemico, fino a cinque, per 20 secondi. Se il nemico cade, le frecce restano per terra dov\'era.' },
  ventaglio_frecce: { name: 'Ventaglio di Frecce', cls: 'ombra', via: 'arco', posto: 'area', req: 'bow', lvl: 5, ruolo: 'accumulo', type: 'aoe_target', range: 'weapon', radius: 5, dmg: 'phys', mult: [0.92, 0.046], cost: 30, marca: 1, glyph: '扇', color: C.vento, fx: 'ventaglio', desc: 'Colpo base ad area: una freccia a testa per il bersaglio e per chi gli sta attorno. Restano tutte piantate.' },
  richiamo: { name: 'Richiamo', cls: 'ombra', via: 'arco', posto: 'finale', req: 'bow', lvl: 5, ruolo: 'potente', finale: true, type: 'richiamo', dmg: 'phys', mult: [1.16, 0.058], cost: 25, ignoreDef: 30, energia: 25, glyph: '還', color: C.vento, fx: 'pesante', desc: 'Colpo finale: strappi via tutte le tue frecce, dai nemici e da terra, e le fai tornare da te. Ognuna fa male a chi lascia (+60% per freccia) e trapassa chi sta sulla strada. Se qualcuno cade recuperi Energia e l\'Ala di Vento torna pronta.' },
  pioggia_frecce: { name: 'Pioggia di Frecce', cls: 'ombra', via: 'arco', posto: 'mossa', req: 'bow', lvl: 10, ruolo: 'medio', type: 'aoe_target', range: 'weapon', radius: 6, dmg: 'phys', mult: [0.6, 0.03], waves: 4, waveGap: 0.3, cost: 30, cd: 16, marca: 1, terra: 3, slow: { dur: 2 }, glyph: '雨', color: 0xb0e8ff, fx: 'danza', desc: 'Mossa: quattro scrosci di frecce sulla zona del bersaglio: ognuno ne lascia una in chi prende, e altre tre restano piantate per terra ad aspettare il Richiamo.' },
  ala_vento: { name: 'Ala di Vento', cls: 'ombra', via: 'arco', posto: 'scatto', req: 'bow', lvl: 5, type: 'strike', dash: true, dashDist: 10, scatto: true, laccio: true, offgcd: true, range: 20, dmg: 'phys', mult: [0.6, 0.03], slow: { dur: 2 }, marca: 1, buff: 'occhio_falco', cd: 15, glyph: '翼', color: 0xb0e8ff, fx: 'dash', desc: "Scatto: una folata ti porta a 10 metri dal bersaglio e gli lascia una freccia addosso. Dove stavi resta un laccio: il primo nemico che ci passa resta inchiodato. Per 6 secondi hai l'Occhio del Falco (rapidità ed Energia)." },
  luna_cacciatore: { name: 'Luna del Cacciatore', cls: 'ombra', via: 'arco', posto: 'risveglio', lvl: 12, type: 'buff', offgcd: true, risveglio: true, buff: 'luna_cacciatore', cd: 60, glyph: '狩', color: 0xffe0a0, fx: 'risveglio', desc: 'RISVEGLIO (12 s): i tiri non costano Energia, piantano due frecce e trapassano il bersaglio fino a chi gli sta dietro.' },
  // ======================= VIA DELLA MESSE
  primo_taglio: { name: 'Primo Taglio', cls: 'mietitore', via: 'messe', posto: 'colpo', lvl: 5, ruolo: 'accumulo', type: 'strike', range: 'weapon', dmg: 'phys', mult: [1.7, 0.085], gen: 9, pts: 1, perMaturo: 35, glyph: '鎌', color: 0xd8c8a0, fx: 'slash', desc: 'Colpo base: la falce passa bassa e raccoglie un Teschio. Sui nemici maturi fa il 35% in più.' },
  andana: { name: 'Andana', cls: 'mietitore', via: 'messe', posto: 'area', lvl: 5, ruolo: 'accumulo', type: 'aoe_self', dmg: 'phys', mult: [0.82, 0.041], radius: 5.5, gen: 7, colpitiPts: [1, 1, 3, 2], glyph: '刈', color: 0xc8b088, fx: 'spin', desc: 'Colpo base ad area: un giro largo, come si falcia un campo. Raccoglie un Teschio, due se prende tre nemici o più, e li porta tutti insieme verso il 30%.' },
  decapitazione: { name: 'Decapitazione', cls: 'mietitore', via: 'messe', posto: 'finale', lvl: 5, ruolo: 'potente', finale: true, mozza: true, type: 'strike', range: 'weapon', dmg: 'phys', mult: [2.75, 0.138], cost: 40, glyph: '首', color: 0xd02828, fx: 'slash', desc: 'Colpo finale: un giro solo, all\'altezza del collo. Chi è maturo muore sul colpo, e con lui i maturi attorno; élite e boss maturi subiscono il 60% in più. Ogni testa ti rende il Sangue speso e tre Teschi: puoi rifarlo subito.' },
  sudario: { name: 'Covone di Catene', cls: 'mietitore', via: 'messe', posto: 'mossa', lvl: 7, type: 'covone', offgcd: true, buff: 'sudario', raccoglie: 10, radius: 10, dmg: 'phys', mult: [0.4, 0.02], cd: 22, glyph: '束', color: 0x8a8a92, fx: 'aura', desc: 'Mossa: le catene si aprono, prendono tutti i nemici entro 10 metri e te li legano ai piedi in un covone. Per 8 secondi subisci meno danni e rigeneri vita. I più grossi restano dove sono.' },
  luna_rossa: { name: 'Luna Rossa', cls: 'mietitore', via: 'messe', posto: 'risveglio', lvl: 12, type: 'buff', offgcd: true, risveglio: true, buff: 'luna_rossa', cd: 60, glyph: '月', color: 0xff3a3a, fx: 'risveglio', desc: 'RISVEGLIO (12 s): sotto la luna rossa i nemici sono maturi già a metà della vita; i colpi base colpiscono due volte e danno un Teschio in più.' },
  // ======================= VIA DEL SALASSO
  vena_aperta: { name: 'Vena Aperta', cls: 'mietitore', via: 'salasso', posto: 'colpo', lvl: 5, ruolo: 'accumulo', type: 'strike', range: 7, dmg: 'phys', mult: [1.55, 0.078], vita: 5, gen: 10, pts: 1, dot: { mult: [0.11, 0.0055], dur: 8, every: 2, tipo: 'sangue' }, glyph: '脈', color: 0xc02030, fx: 'slash', desc: 'Colpo base, fino a 7 metri: ti apri il palmo sul filo della falce e il sangue parte con lei. Costa il 5% della tua vita; il nemico resta ferito e sanguina.' },
  cerchio_sangue: { name: 'Cerchio di Sangue', cls: 'mietitore', via: 'salasso', posto: 'area', lvl: 5, ruolo: 'accumulo', type: 'aoe_self', dmg: 'phys', mult: [0.74, 0.037], radius: 6, vita: 6, gen: 8, colpitiPts: [1, 1, 3, 2], dot: { mult: [0.11, 0.0055], dur: 8, every: 2, tipo: 'sangue' }, glyph: '輪', color: 0xc02030, fx: 'spin', desc: 'Colpo base ad area: il tuo sangue fa il giro con la lama. Costa il 6% della tua vita e lascia feriti tutti quelli che prende.' },
  luna_sangue: { name: 'Luna di Sangue', cls: 'mietitore', via: 'salasso', posto: 'finale', lvl: 5, ruolo: 'potente', finale: true, luna: true, type: 'strike', range: 12, dmg: 'phys', mult: [2.95, 0.148], cost: 40, glyph: '月', color: 0xe02838, fx: 'bolt', desc: 'Colpo finale, fino a 12 metri: dalla lama si stacca una falce di sangue che si divide su tutti i feriti attorno al bersaglio. Ti rende il 6% della vita, e un po\' per ogni ferito che prende.' },
  patto_sangue: { name: 'Patto di Sangue', cls: 'mietitore', via: 'salasso', posto: 'mossa', lvl: 7, type: 'bevi', offgcd: true, cd: 16, glyph: '盃', color: 0xc02030, fx: 'heal', desc: 'Mossa: bevi. Tutto il sangue che i nemici feriti entro 15 metri devono ancora perdere esce in un colpo solo e torna da te. Quello che avanza ti si rapprende addosso come uno scudo.' },
  sete_rossa: { name: 'Sete Rossa', cls: 'mietitore', via: 'salasso', posto: 'risveglio', lvl: 12, type: 'buff', offgcd: true, risveglio: true, buff: 'sete_rossa', cd: 60, glyph: '渇', color: 0xff2038, fx: 'risveglio', desc: 'RISVEGLIO (12 s): colpisci come se fossi in fin di vita, qualunque vita tu abbia; i colpi base colpiscono due volte e ti curano.' },
  // ======================= VIA DELL'OSSARIO
  punta_osso: { name: "Punta d'Osso", cls: 'negromante', via: 'ossario', posto: 'colpo', lvl: 5, ruolo: 'accumulo', ordina: true, type: 'strike', range: 20, dmg: 'magic', mult: [1.9, 0.095], gen: 3, pts: 1, cast: 1.0, mobile: true, glyph: '指', color: 0xe8dcb8, fx: 'bolt', desc: 'Colpo base (1 s, anche camminando): una punta d\'osso che indica la preda. Rende un Osso, e i tuoi scheletri si gettano tutti su chi hai colpito.' },
  eruzione_ossa: { name: "Eruzione d'Ossa", cls: 'negromante', via: 'ossario', posto: 'area', lvl: 5, ruolo: 'accumulo', type: 'aoe_target', range: 20, radius: 4.5, dmg: 'magic', mult: [0.95, 0.048], gen: 3, colpitiPts: [1, 1, 3, 2], cast: 1.2, mobile: true, glyph: '噴', color: 0xe8dcb8, fx: 'quake', desc: 'Colpo base ad area (1,2 s, anche camminando): la terra butta fuori ossa sotto il bersaglio e chi gli sta attorno. Rende un Osso, due se prende tre nemici o più.' },
  fauci_tomba: { name: 'Fauci della Tomba', cls: 'negromante', via: 'ossario', posto: 'finale', lvl: 5, ruolo: 'potente', finale: true, tienePunti: true, fauci: true, type: 'strike', range: 20, dmg: 'magic', mult: [2.0, 0.1], cost: 9, glyph: '墓', color: 0xb8e08a, fx: 'lightning', desc: 'Colpo finale istantaneo: la terra si chiude sul bersaglio, e ogni scheletro che hai si getta lì dentro e scoppia, su di lui e su chi gli sta attorno. Più ne avevi, più male fa. Le Ossa raccolte ti restano: rialzane altri.' },
  evoca_servi: { name: 'Rialzatevi', cls: 'negromante', via: 'ossario', posto: 'mossa', lvl: 5, type: 'rialza', offgcd: true, cd: 1.5, glyph: '骸', color: 0xd8d0a8, fx: 'servi', desc: 'Mossa: ogni Osso che hai rialza uno scheletro, fino a cinque in piedi. Combattono da soli per 22 secondi e si mettono fra te e i nemici.' },
  ora_morti: { name: 'Ora dei Morti', cls: 'negromante', via: 'ossario', posto: 'risveglio', lvl: 12, type: 'buff', offgcd: true, risveglio: true, buff: 'ora_morti', cd: 60, glyph: '鐘', color: 0xa8ff7a, fx: 'risveglio', desc: "RISVEGLIO (12 s): i colpi base diventano istantanei, se ne portano dietro un secondo e lasciano due Ossa invece di una; tutti i danni aumentano." },
  // ======================= VIA DEL TRAPASSO
  filo_anime: { name: "Filo d'Anime", cls: 'negromante', via: 'trapasso', posto: 'colpo', lvl: 5, ruolo: 'accumulo', type: 'strike', range: 20, dmg: 'magic', mult: [2.45, 0.123], gen: 3, pts: 1, marca: 1, cast: 1.0, mobile: true, glyph: '糸', color: 0x8fe0a8, fx: 'bolt', desc: "Colpo base (1 s, anche camminando): un'anima aggancia il nemico e tira il filo. Finché è legato (12 s, fino a tre insieme) quello che gli fai cura il compagno più ferito, e quello che gli fanno i compagni cura loro. Rende un'Anima." },
  corteo_perduti: { name: 'Corteo dei Perduti', cls: 'negromante', via: 'trapasso', posto: 'area', lvl: 5, ruolo: 'accumulo', type: 'aoe_target', range: 20, radius: 5, dmg: 'magic', mult: [1.3, 0.065], gen: 3, marca: 1, colpitiPts: [1, 1, 3, 2], cast: 1.2, mobile: true, glyph: '列', color: 0x8fe0a8, fx: 'bolt', desc: "Colpo base ad area (1,2 s, anche camminando): dalla terra esce un corteo di morti incappucciati, attraversa il bersaglio e chi gli sta attorno, e ne lega fino a tre al filo che si tira dietro. Rende un'Anima, due se ne prende tre o più." },
  trasfusione: { name: 'Trasfusione', cls: 'negromante', via: 'trapasso', posto: 'finale', lvl: 5, ruolo: 'potente', finale: true, versa: true, type: 'heal_target', range: 25, heal: [3.2, 0.16], cost: 9, glyph: '癒', color: 0xd85060, fx: 'heal', desc: "Colpo finale istantaneo: versi le Anime raccolte nel compagno scelto (o nel più ferito, se guardi un nemico). Per ogni filo che tieni teso, il 20% della cura arriva anche a tutti gli altri vicini." },
  gabbia_ossa: { name: "Gabbia d'Ossa", cls: 'negromante', via: 'trapasso', posto: 'mossa', lvl: 7, type: 'shield', offgcd: true, lega: true, range: 25, shield: [3.0, 0.15], cost: 4, cd: 10, glyph: '籠', color: 0xe0d4b0, fx: 'shield', desc: "Mossa: costole d'osso si chiudono attorno al compagno scelto (o a te) e fermano i danni per 15 secondi. Chi colpisce la gabbia resta legato a un filo." },
  ponte_vivi: { name: 'Ponte dei Vivi', cls: 'negromante', via: 'trapasso', posto: 'risveglio', lvl: 12, type: 'buff', offgcd: true, risveglio: true, buff: 'ponte_vivi', cd: 60, glyph: '橋', color: 0x9affc0, fx: 'risveglio', desc: 'RISVEGLIO (12 s): i colpi base sono istantanei, puoi tenere sei fili, e quello che curano va a tutti i compagni vicini insieme.' },

  // ======================= LE OTTO SUPREME (livello 15). waves/waveGap: il colpo si ripete a ondate sulla stessa zona
  giudizio_tuoni: { name: 'Giudizio dei Cento Tuoni', cls: 'lama', via: 'fulmine', posto: 'suprema', lvl: 15, sup: true, type: 'strike', dash: true, range: 16, dmg: 'phys', mult: [2.2, 0.11], splash: 7, radius: 7, waves: 4, waveGap: 0.28, stun: [1.5, 0.03], pts: 5, marca: 1, glyph: '轟', color: 0x9fd4ff, fx: 'dash', desc: 'TECNICA SUPREMA. Scatti sul bersaglio e il cielo si spezza: quattro ondate di fulmini colpiscono tutti i nemici intorno, li stordiscono e li lasciano carichi di Statica.' },
  monte_cade: { name: 'La Montagna Cade', cls: 'lama', via: 'montagna', posto: 'suprema', lvl: 15, sup: true, type: 'aoe_target', range: 14, radius: 8, dmg: 'phys', mult: [2.0, 0.1], waves: 3, waveGap: 0.42, stun: [2, 0.04], threat: 4, pts: 5, provoca: true, scudo: 18, glyph: '嶽', color: 0xd0a060, fx: 'quake', desc: 'TECNICA SUPREMA. Alzi la spada e il cielo si copre: una montagna intera cade sui nemici, li schiaccia tre volte rotolando e li stordisce. Ti restano addosso cinque pietre e una corazza di roccia (18% della vita).' },
  mille_ombre: { name: 'Danza delle Mille Ombre', cls: 'ombra', via: 'pugnali', posto: 'suprema', lvl: 15, sup: true, type: 'strike', dash: true, behindDash: true, range: 20, dmg: 'phys', mult: [0.94, 0.047], hits: 3, splash: 5, waves: 3, waveGap: 0.22, marca: 2, glyph: '幻', color: C.ombra, fx: 'dash', desc: 'TECNICA SUPREMA. Ti dissolvi in copie d\'ombra che colpiscono il bersaglio da ogni lato e falciano i nemici attorno: nove colpi, e tutti restano marchiati.' },
  cielo_frecce: { name: 'Il Cielo Cade', cls: 'ombra', via: 'arco', posto: 'suprema', req: 'bow', lvl: 15, sup: true, type: 'aoe_target', range: 22, radius: 8, dmg: 'phys', mult: [1.12, 0.056], waves: 4, waveGap: 0.4, marca: 1, terra: 5, richiama: true, glyph: '天', color: C.vento, fx: 'rain', desc: 'TECNICA SUPREMA. Una freccia sola sale fra le nuvole e ne tornano mille: quattro scrosci oscurano la zona e lasciano una selva di aste piantate. Poi, tutte insieme, tornano da te.' },
  grande_messe: { name: 'La Grande Messe', cls: 'mietitore', via: 'messe', posto: 'suprema', lvl: 15, sup: true, type: 'aoe_self', radius: 9, dmg: 'phys', mult: [2.6, 0.13], waves: 3, waveGap: 0.55, stun: [2, 0.03], pts: 5, mozza: true, glyph: '収', color: 0xe02838, fx: 'quake', desc: 'TECNICA SUPREMA. Oltre i nemici si alza una figura incappucciata, alta come una torre: la sua falce e la tua passano tre volte su tutti quelli che hai intorno, stordendoli. All\'ultimo passaggio cade la testa di chi è maturo.' },
  marea_rossa: { name: 'Marea Rossa', cls: 'mietitore', via: 'salasso', posto: 'suprema', lvl: 15, sup: true, type: 'aoe_target', range: 14, radius: 8, dmg: 'phys', mult: [1.62, 0.081], waves: 4, waveGap: 0.42, vita: 15, pts: 5, dot: { mult: [0.11, 0.0055], dur: 8, every: 2, tipo: 'sangue' }, beve: 3, glyph: '潮', color: 0xe02030, fx: 'rain', desc: 'TECNICA SUPREMA. Versi il 15% della tua vita e la terra lo rende moltiplicato: un\'onda di sangue si alza più alta delle case e si richiude quattro volte sui nemici. Tutti restano feriti, e ognuno ti ridà un po\' di vita.' },
  signore_ossa: { name: 'Il Signore delle Ossa', cls: 'negromante', via: 'ossario', posto: 'suprema', lvl: 15, sup: true, type: 'aoe_target', range: 22, radius: 8, dmg: 'magic', mult: [1.5, 0.075], waves: 5, waveGap: 0.45, pts: 5, glyph: '巨', color: 0xb0e88a, fx: 'lightning', desc: 'TECNICA SUPREMA. Dalla terra esce fino alla cintola uno scheletro gigantesco e cala i pugni cinque volte su tutta la zona. Ti lascia cinque Ossa. Istantanea.' },
  traghettatore: { name: 'Il Traghettatore', cls: 'negromante', via: 'trapasso', posto: 'suprema', lvl: 15, sup: true, type: 'aoe_self', radius: 11, dmg: 'magic', mult: [0.85, 0.043], waves: 5, waveGap: 0.6, pts: 5, traghetta: { m: 16, cura: [5, 0.12], rialza: 40 }, glyph: '渡', color: 0x9affc0, fx: 'rain', desc: 'TECNICA SUPREMA. Una barca lunga come una strada passa sul campo, con la lanterna accesa: per cinque remate porta via vita ai nemici e la lascia ai compagni. Se uno di loro è caduto lì vicino, lo riporta indietro in piedi.' },
};

// Tecniche che non ci sono più: chi le aveva ritrova livello e posto nella barra in quella che ha preso il loro posto.
export const RITIRATE = { martello_monte: 'frana', freccia_perforante: 'richiamo', rete_anime: 'corteo_perduti' };
