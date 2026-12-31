// Le incursioni: gli scontri coi tre Esattori (note/storia.md, note/incursioni.md) e con Tegata, l'ultimo (note/finale.md). Da 1 a 10 giocatori. Solo dati e funzioni pure, nessun import: li legge server/incursioni.js (la lotta),
// shared/data.js (i mostri si aggiungono a MOBS) e tools/godot/esporta.mjs (le arene, i testi e le mosse per il client).
//
// La regola della storia: chi non ha firmato non può toccarli, e loro non possono toccare lui. Per combatterli si firma, e la firma vale un pegno: a ogni Esattore il suo (il volto, il
// nome, la parola). Chi cade non rinasce da solo: l'Esattore si tiene il pegno, e i compagni devono riscattarlo. Quando cadono tutti, il re garante risponde per loro finché può.
//
// Coordinate delle arene: x = larghezza, z = profondità; si entra a sud, il colosso sta a nord (Nanashi nel mezzo). Le misure sono metri.
// I danni sono in parti della vita massima di chi li prende (0,5 = metà), così valgono per ogni livello e ogni armatura; poi contano scudi, riduzioni e difese.

export const LIV_INCURSIONE = 60;
export const MAX_INCURSIONE = 10;
export const RAGGIO_FIRMA = 40;            // chi firma sta entro questi metri dalla Viandante

const DANNI_INCURSIONE = [0, 0.80, 1.02, 1.20, 1.28, 1.34];          // da soli, in due, … da cinque in su
// Quanto pesa lo scontro secondo quanti sono: vita del colosso (per la vita base), danni delle mosse, ogni quanti giocatori una mossa ne prende di mira uno in più.
export function scalaIncursione(n, danni = DANNI_INCURSIONE) {
  const q = Math.max(1, Math.min(MAX_INCURSIONE, n));
  return { vita: q === 1 ? 0.92 : q * 0.98, danni: danni[Math.min(q, danni.length - 1)], mira: 1 + Math.floor((q - 1) / 3) };
}

// ------------------------------------------------------------------ forme a terra
// cerchio { x, z, r } · anello { x, z, da, r } · settore { x, z, r, da?, a (verso, radianti: 0 = +z), ap (mezza apertura) } · striscia { x, z, l (mezza lunghezza), w (mezza larghezza), a }
// mano { x, z, r (metri per unità), a (dove vanno le dita), s (1 destra, -1 sinistra) }: l'impronta di una mano, il palmo e cinque dita. Fra un dito e l'altro si sta in salvo.
// salvo { punti: [[x, z, r]…] }: fa male dappertutto TRANNE lì. `margine`: quanto si allarga (i bot stanno larghi).
export const MANO = { palmo: [0, -0.02, 0.46, 0.50], dita: [[-0.30, 0.30, -0.42, 0.98, 0.115], [-0.09, 0.36, -0.10, 1.12, 0.12], [0.13, 0.34, 0.20, 1.04, 0.115], [0.33, 0.24, 0.47, 0.80, 0.10], [-0.36, -0.10, -0.82, 0.28, 0.13]] };
// quanto manca al bordo della mano, in metri (negativo = dentro)
export function daMano(f, x, z) {
  const s = Math.sin(f.a || 0), c = Math.cos(f.a || 0), dx = x - f.x, dz = z - f.z, u = (dx * c - dz * s) * (f.s || 1) / f.r, v = (dx * s + dz * c) / f.r;
  const [px, pz, ra, rb] = MANO.palmo;
  let d = (Math.hypot((u - px) / ra, (v - pz) / rb) - 1) * ra;
  for (const [ax, az, bx, bz, r] of MANO.dita) {
    const lx = bx - ax, lz = bz - az, k = Math.max(0, Math.min(1, ((u - ax) * lx + (v - az) * lz) / (lx * lx + lz * lz)));
    d = Math.min(d, Math.hypot(u - ax - lx * k, v - az - lz * k) - r);
  }
  return d * f.r;
}
export function dentroForma(f, x, z, margine = 0) {
  if (f.f === 'salvo') return !f.punti.some(([px, pz, r]) => Math.hypot(x - px, z - pz) < r - margine);
  if (f.f === 'mano') return daMano(f, x, z) < margine;
  const dx = x - f.x, dz = z - f.z;
  if (f.f === 'striscia') {
    const s = Math.sin(f.a || 0), c = Math.cos(f.a || 0), lungo = dx * s + dz * c, largo = dx * c - dz * s;
    return Math.abs(lungo) < f.l + margine && Math.abs(largo) < f.w + margine;
  }
  const d = Math.hypot(dx, dz);
  if (d > f.r + margine || d < (f.da || 0) - margine) return false;
  if (f.f !== 'settore') return true;
  let q = Math.atan2(dx, dz) - f.a;
  q = Math.atan2(Math.sin(q), Math.cos(q));
  return Math.abs(q) * Math.max(d, 1) < f.ap * Math.max(d, 1) + margine;
}

// ------------------------------------------------------------------ i mostri
const nessuno = [];
const base = { respawn: 0, dungeon: true, drops: nessuno, incursione: true };
export const MOBS_INCURSIONI = {
  esa_omote: { ...base, name: "Omote, l'Esattore dei Volti", lvl: 64, hp: 300000, atk: 760, def: 80, exp: 90000, speed: 0, aggro: 60, range: 60, aspd: 2600, model: 'terracotta', color: 0xb03020, scale: 2, raggio: 9, boss: true, tael: [16000, 24000],
    mecc: { fasi: [{ sotto: 1, nome: 'Le maschere' }, { sotto: 0.70, nome: 'I fili' }, { sotto: 0.35, nome: 'La tua faccia' }] } },
  esa_nanashi: { ...base, name: "Nanashi, l'Esattrice dei Nomi", lvl: 65, hp: 290000, atk: 780, def: 82, exp: 100000, speed: 0, aggro: 60, range: 60, aspd: 2600, model: 'terracotta', color: 0x40a060, scale: 2, raggio: 8, boss: true, tael: [18000, 26000],
    mecc: { fasi: [{ sotto: 1, nome: "L'appello" }, { sotto: 0.66, nome: 'Il registro' }, { sotto: 0.32, nome: "L'inchino" }] } },
  esa_kotoba: { ...base, name: "Kotoba, l'Esattore delle Parole", lvl: 66, hp: 318000, atk: 800, def: 84, exp: 120000, speed: 0, aggro: 60, range: 60, aspd: 2600, model: 'terracotta', color: 0xd08030, scale: 2, raggio: 13, boss: true, tael: [22000, 32000],
    mecc: { fasi: [{ sotto: 1, nome: 'Il rintocco' }, { sotto: 0.70, nome: 'Le dodici bocche' }, { sotto: 0.35, nome: 'La bugia' }] } },
  // l'ultimo: il debito fatto persona. Ognuno ci vede sé stesso (godot/script/tegata.gd)
  esa_tegata: { ...base, name: 'Tegata, la Firma', lvl: 67, hp: 470000, atk: 600, def: 84, exp: 160000, speed: 0, aggro: 60, range: 60, aspd: 2600, model: 'terracotta', color: 0xc02018, scale: 2, raggio: 12, boss: true, tael: [30000, 42000],
    mecc: { fasi: [{ sotto: 1, nome: 'La mano' }, { sotto: 0.82, nome: 'Il volto' }, { sotto: 0.60, nome: 'Il nome' }, { sotto: 0.36, nome: 'La parola' }, { sotto: 0.11, nome: 'L\'ultima riga' }] } },
  // il doppio di carta: la figura, l'arma e il nome di chi insegue (server/finale.js, m_doppi)
  esa_copia: { ...base, name: 'Copia', lvl: 67, hp: 15000, atk: 360, def: 40, exp: 200, speed: 5.6, aggro: 60, range: 2.6, aspd: 1500, model: 'bandit', color: 0xe0d0a0, scale: 1.1, tael: [0, 0] },
  esa_firma: { ...base, name: 'Firma', lvl: 66, hp: 5200, atk: 250, def: 26, exp: 120, speed: 4.4, aggro: 40, range: 1.9, aspd: 1900, model: 'bandit', color: 0x101010, scale: 1, tael: [0, 0] },
  esa_pugno: { ...base, name: 'Pugno', lvl: 66, hp: 11000, atk: 0, def: 25, exp: 50, speed: 0, aggro: 0, range: 1, aspd: 99999, model: 'obelisk', color: 0xe0d0a0, scale: 1.1, tael: [0, 0] },
  // quello che mettono in campo: `pegno` = di chi è caduto (chi lo abbatte lo riscatta), gli altri servono alle mosse
  esa_doppio: { ...base, name: 'Doppio', lvl: 64, hp: 16000, atk: 330, def: 40, exp: 200, speed: 5.2, aggro: 30, range: 2.6, aspd: 1700, model: 'bandit', color: 0xb03020, scale: 1.05, tael: [0, 0] },
  esa_specchio: { ...base, name: 'Specchio di Omote', lvl: 64, hp: 15000, atk: 0, def: 30, exp: 100, speed: 0, aggro: 0, range: 1, aspd: 99999, model: 'obelisk', color: 0xb0c0d0, scale: 1.1, tael: [0, 0] },
  esa_tavoletta: { ...base, name: 'Tavoletta', lvl: 65, hp: 9000, atk: 0, def: 30, exp: 100, speed: 0, aggro: 0, range: 1, aspd: 99999, model: 'obelisk', color: 0x60a070, scale: 1.1, tael: [0, 0] },
  esa_anima: { ...base, name: 'Anima senza nome', lvl: 65, hp: 4200, atk: 0, def: 20, exp: 60, speed: 2.5, aggro: 0, range: 1, aspd: 99999, model: 'lantern', color: 0x50e080, scale: 0.9, tael: [0, 0] },
  esa_bocca: { ...base, name: 'Bocca', lvl: 66, hp: 12500, atk: 0, def: 34, exp: 120, speed: 0, aggro: 0, range: 1, aspd: 99999, model: 'obelisk', color: 0xd08030, scale: 1.3, tael: [0, 0] },
  esa_pegno: { ...base, name: 'Pegno', lvl: 64, hp: 11000, atk: 0, def: 25, exp: 50, speed: 0, aggro: 0, range: 1, aspd: 99999, model: 'obelisk', color: 0xe0c060, scale: 0.9, tael: [0, 0] },
};

// ------------------------------------------------------------------ le tre arene
// stanza: il rettangolo che il motore delle Prove conosce; `tondo`: il pavimento finisce a quel raggio (Nanashi). `boss`: dove sta (il centro da cui si misura la distanza); `fronte`: la z del suo
// orlo, da cui partono ventagli e strisce. `vuoti`: ci passano vista e colpi.
const pianta = (id, nome, r, spawn, boss, extra = {}) => ({
  stanze: [{ id: 'arena', nome, tipo: 'boss', r }], ali: {}, porte: {}, leve: [], vuoti: [[r[0] - 40, r[3], r[2] + 40, r[3] + 60]], ostacoli: [], branchi: [], pericoli: [], ritorni: [], tesoro: null,
  varianti: [{ id: 'unica', nome: '', nota: '' }], spawn, boss: { type: 'esa_' + id, x: boss[0], z: boss[1] }, forze: {}, dannoPericoli: 0, ...extra,
});
export const PIANTE_INCURSIONI = {
  omote: pianta('omote', 'Il Palco dei Volti', [-20, -19, 20, 19], [0, -14], [0, 23]),
  nanashi: pianta('nanashi', "L'Isola dei Nomi", [-27, -27, 27, 27], [0, -22], [0, 0], { tondo: 27, vuoti: [], ostacoli: [[0, 0, 7.5, 'gonna']] }),
  kotoba: pianta('kotoba', 'La Riva della Parola', [-24, -20, 24, 18], [0, -15], [0, 27]),
  tegata: pianta('tegata', 'Il Foglio', [-21, -21, 21, 21], [0, -17], [0, 26]),
};
// Il Foglio è il contratto: dove il re ha messo la sua firma c'è l'unico posto che la Suprema di Tegata non tocca. Sta sempre lì, e si vede (tools/antico/foglio.py la dipinge nello stesso punto).
export const FIRMA_RE = { x: -9, z: -5, r: 5.2 };
export const IMPRONTE = { max: 9, r: 4.7 };          // quante impronte restano sul foglio prima che la più vecchia si asciughi, e quanto sono grandi

// ------------------------------------------------------------------ che cosa c'è scritto sul Registro
export const INCURSIONI = {
  omote: {
    id: 'omote', nome: 'Il Palco dei Volti', boss: 'esa_omote', chi: 'Omote', soprannome: "l'Esattore dei Volti", pegno: 'il volto', liv: 60, furiaS: 540, titolo: 'senza_volto', trofeo: 'trofeo_omote',
    desc: "Un palcoscenico in fondo al buio, e in platea nessuno che respiri. Recita lui, ma la parte la scegli tu firmando.",
    caduto: 'Omote si è tenuto il tuo volto. Un compagno deve abbattere chi lo indossa.',
    mosse: [
      ['La maschera', 'Cambia faccia: ogni maschera porta le sue mosse. Impara a riconoscerle.'],
      ['Artigli (Hannya)', 'Le mani cadono sulle corsie accese: spostati in quelle spente.'],
      ['Ventaglio (Okina)', 'Spicchi alterni, poi gli altri: entra dove ha appena colpito.'],
      ['Il gran vento (Tengu)', 'Ti spinge verso gli aghi in fondo al palco: corri sotto di lui prima che soffi.'],
      ['Lo sguardo (Fanciulla)', 'Quando apre gli occhi, girati.'],
      ['I fili', 'Il filo rosso fa un doppio di uno di voi: abbattetelo.'],
      ['La tua faccia', "Si mette il volto di uno di voi, e quello non gli fa più niente. Rompete lo specchio."],
    ],
  },
  nanashi: {
    id: 'nanashi', nome: "L'Isola dei Nomi", boss: 'esa_nanashi', chi: 'Nanashi', soprannome: "l'Esattrice dei Nomi", pegno: 'il nome', liv: 60, furiaS: 580, titolo: 'senza_nome', trofeo: 'trofeo_nanashi',
    desc: "Acqua nera, tavolette a perdita d'occhio, e lei nel mezzo che scrive. Il posto per la tua è già pronto.",
    caduto: 'Il tuo nome è su una tavoletta. Un compagno deve spezzarla.',
    mosse: [
      ["L'appello", 'Chi è chiamato si allontana dagli altri: dove finisce il cerchio resta una pozza di inchiostro.'],
      ['I rotoli', 'I registri girano come lancette: cammina con loro.'],
      ['La pennellata', 'Mezzo giro, e subito dopo l\'altra metà.'],
      ['Il registro', 'Legge un nome. Fra le tavolette spezza solo quella giusta, prima che finisca.'],
      ['Le anime', 'Vanno verso di lei: se arrivano, guarisce.'],
      ["L'inchino", 'I capelli spazzano tutto tranne un quarto: il quarto buono gira a ogni colpo.'],
    ],
  },
  kotoba: {
    id: 'kotoba', nome: 'La Riva della Parola', boss: 'esa_kotoba', chi: 'Kotoba', soprannome: "l'Esattore delle Parole", pegno: 'la parola', liv: 60, furiaS: 620, titolo: 'ultima_parola', trofeo: 'trofeo_kotoba',
    desc: 'Un portale spezzato, un sole nero, e una campana al posto della testa. Quando parla, dice cose che ti hanno già detto. Stavolta sono ordini.',
    caduto: 'Kotoba tiene la tua parola in una campana. Un compagno deve romperla.',
    mosse: [
      ['Il rintocco', 'Il suono ferisce ovunque, tranne nei cerchi di corda: ci sono, poi cambiano posto.'],
      ['La parola', 'Fermo, corri, avanti, indietro, insieme, soli: fai quello che dice.'],
      ['La mano', "Chiede il conto dove stai. Dopo il colpo l'onda va lontano: resta vicino all'impronta, o molto lontano."],
      ['Le bocche', 'Pregano: se finiscono, la litania vi piega. Fatele tacere.'],
      ["L'eclissi", 'Resta solo una candela, e cammina: stalle accanto.'],
      ['La bugia', 'Quando la parola è rossa, fai il contrario.'],
      ['Con comodo', "Alla fine la campana prende fiato: abbattetelo prima dell'ultimo rintocco."],
    ],
  },
};
export const INCURSIONI_IDS = Object.keys(INCURSIONI);          // i tre Esattori (Tegata si aggiunge dopo: non ha una Firma di Sangue)

// ------------------------------------------------------------------ la Firma di Sangue
// Lo stesso scontro per chi l'ha già vinto: chi firma per primo deve averlo battuto una volta, gli altri no. Il re garante non può rispondere per chi firma col proprio sangue;
// l'Esattore respira meno, ha una mossa che prima non faceva e una fase in più, l'ultima (server/incursioni.js, GIRI_SANGUE).
export const SANGUE = {
  // La vita è tarata su chi ci arriva: una squadra coi pezzi migliori fa il triplo dei danni di una coi pezzi comuni (tools/sim/incursione.mjs --sangue --unici).
  vita: 2.6, danni: 1.35, respiro: 0.75, furia: 60,           // moltiplicatori su vita, danni e pause; secondi in più prima della scadenza
  finale: 0.05,                                               // sotto quanta vita Kotoba prende fiato per l'ultimo rintocco (di solito 0,08: qui la vita è di più, i secondi gli stessi)
  memoria: 0.6,                                               // quanto durano gli avvisi delle mosse recitate a memoria (il canovaccio)
  desc: 'Col sangue si firma una volta sola: il re garante non può rispondere per te. Se cadete tutti, si ricomincia. Venite ben armati.',
};
const DI_SANGUE = {
  omote: { titolo: 'capocomico', fase: { sotto: 0.20, nome: 'Senza maschera' }, mosse: [
    ['Il canovaccio', 'Mostra tre maschere in fila, poi recita le loro mosse una dopo l\'altra senza dire quale. Ricordate l\'ordine.'],
    ['Il duetto', 'Il ventaglio e lo sguardo insieme: stai nello spicchio giusto, ma voltato.']] },
  nanashi: { titolo: 'fuori_margine', fase: { sotto: 0.20, nome: 'Il margine' }, mosse: [
    ['Le righe', 'Riga l\'isola come un foglio, tre volte, e ogni volta gira il foglio: stai fra una riga e l\'altra.'],
    ['Il margine', 'L\'inchiostro sale dall\'orlo: fuori dal margine si brucia.']] },
  kotoba: { titolo: 'silenzio', fase: { sotto: 0.22, nome: 'Il silenzio' }, mosse: [
    ['Due ordini', 'Ne dice due insieme: prima uno, poi l\'altro, e il secondo non lo ripete.'],
    ['Le campane', 'Il rintocco e la mano: corri al cerchio di corda, e non restare dove eri.']] },
};
for (const id of INCURSIONI_IDS) INCURSIONI[id].sangue = DI_SANGUE[id];

// ------------------------------------------------------------------ l'ultima pagina del Registro: Tegata
// `chiede`: la pagina la apre solo chi ha battuto quei tre (gli altri firmano con lui). `voci`: chi rialza la squadra quando cadono tutti, uno per volta: il re qui non può garantire, il debitore è lui.
INCURSIONI.tegata = {
  id: 'tegata', nome: 'Il Foglio', boss: 'esa_tegata', chi: 'Tegata', soprannome: 'la Firma', pegno: 'la mano', liv: 60, furiaS: 900, titolo: 'proprio_pugno', trofeo: 'trofeo_tegata', chiede: INCURSIONI_IDS,
  desc: "Un foglio grande come una piazza, e in fondo uno spazio bianco. Chi ti aspetta lassù ha la tua faccia, il tuo nome e la tua parola. Gli manca solo la mano. Nessuno l'ha mai battuto al primo colpo.",
  danni: [0, 1, 1.12, 1.24, 1.32, 1.38],          // qui chi è da solo non ha sconti: è lo scontro più duro del gioco
  caduto: 'Tegata ti tiene in pugno. Un compagno deve aprirgli la mano: ogni volta stringe di più.',
  // chi rialza la squadra quando sono caduti tutti. Si comincia con uno; a ogni sconfitta se ne aggiunge un altro (server/incursioni.js, azzeraIncursione): è duro, ma prima o poi ci arrivano tutti
  voci: [['Shen', 'Non dormo da mille anni. Tu puoi rialzarti una volta.'], ['Yan', 'Ho bruciato di peggio. Su.'], ['Lian', 'Sotto i fiori c\'è ancora posto per il tuo nome. Non oggi.'],
    ['Mastro Bo', 'Il puledro ti aspetta. Non farmi dare spiegazioni a un cavallo.'], ['Dama Lin', 'Ti ho già preparato il conto delle pozioni. In piedi.'], ['Fabbro Gao', 'Il ferro si raddrizza battendolo. Anche tu.'],
    ['Il vecchio Fu', 'Quest\'anno il riso è venuto bene. Alzati, che lo devi assaggiare.'], ['La Scrivana Mei', 'Metto agli atti che non è finita.'],
    ['L\'Eremita Shou', 'Cado da cinquant\'anni. L\'unica cosa che s\'impara è rialzarsi.'], ['La guardia della porta', 'Da qui non esce nessuno prima di sera. Torna là dentro.']],
  mosse: [
    ['Le impronte, e l\'incasso', 'La mano cala dove stai e il segno resta. Poi si riaccendono tutte insieme: lasciale dove non ti serve stare.'],
    ['Un, due, tre', 'Spegne la luce e conta con la tua voce. Quando si volta, chi si muove è suo.'],
    ['Il fendente e la falciata', 'Una corsia e poi le due accanto; prima lontano e poi vicino. Esci, e rientra dove ha appena colpito.'],
    ['I timbri e la pagina', 'Sigilli grandi come case, a scacchiera. Mezzo foglio che si chiude, e poi l\'altro mezzo.'],
    ['Lo strappo', 'A metà scontro spacca il foglio in due. Attraversare costa: uno scatto costa meno.'],
    ['Le firme e i doppi', 'Mani che camminano, e qualcuno di carta con la tua faccia e la tua arma. Insegue te.'],
    ['Mille mani', 'Calano a ondate, dove sei e dove stai andando. Non fermarti.'],
    ['La tua Suprema', 'Uccide dappertutto, tranne sulla firma del re. È sempre nello stesso posto.'],
    ['La bocca', 'Alla fine non colpisce più: ti mangia. Ogni respiro è più lungo di quello di prima.'],
  ],
};

// Le parole di Kotoba: frasi che gli altri personaggi hanno già detto (note/storia.md); sotto, l'ordine. `solo`: valgono anche per chi è da solo. `opposta`: quando mente.
export const PAROLE = {
  fermo: { dice: 'Resta dove sei. Da queste parti è meglio.', ordine: 'FERMO', opposta: 'corri', solo: true },
  corri: { dice: 'Le strade le conosco tutte: va\', non fermarti.', ordine: 'CORRI', opposta: 'fermo', solo: true },
  avanti: { dice: 'Vieni avanti, il regno ha bisogno di mani salde.', ordine: 'AVANTI', opposta: 'indietro', solo: true },
  indietro: { dice: 'Tieni la spada nel fodero, e fa\' un passo indietro.', ordine: 'INDIETRO', opposta: 'avanti', solo: true },
  insieme: { dice: 'Da soli non si arriva lontano.', ordine: 'INSIEME', opposta: 'soli' },
  soli: { dice: 'Ognuno risponde per sé.', ordine: 'SOLI', opposta: 'insieme' },
};
// Nomi per le tavolette sbagliate: gente dei villaggi che ha firmato.
export const NOMI_PRESI = ['Fu', 'Dama Lin', 'Mastro Bo', 'Gao', 'Ruo', 'Il Quattro', 'Han', 'Weng', 'Sora', 'Mastro Tei', 'La vedova Sen', 'Okiku', 'Jubei', 'Il barcaiolo', 'Hana', 'Toku'];

// ------------------------------------------------------------------ premi
export const PREMI_INCURSIONE = {
  pezzi: 2, livPezzi: 64, rarita: 2,              // pezzi della propria classe, almeno di questa rarità (0 comune … 4)
  essenze: 6, pietre: 3, gemma: 2, trofeo: 1, esp: 0.10,
  sangue: { rarita: 3, essenze: 9, pietre: 5, esp: 0.14 },      // la Firma di Sangue: quello che cambia (i pezzi unici: PREMI_UNICI.sangue in shared/unici.js)
  ripetuta: 0.35,                                // dalla seconda vittoria dello stesso giorno: tael, essenze ed esperienza ridotti, un pezzo solo
};
PREMI_INCURSIONE.tegata = { pezzi: 3, rarita: 3, essenze: 10, pietre: 5, esp: 0.16 };          // l'ultimo: quello che cambia
export const TITOLI_INCURSIONE = {
  senza_volto: { nome: 'Faccia Propria', colore: '#e8604a' },
  senza_nome: { nome: 'Mai Scritto', colore: '#78d890' },
  ultima_parola: { nome: "L'Ultima Parola", colore: '#f0b060' },
  // la Firma di Sangue
  capocomico: { nome: 'Capocomico', colore: '#ff3a2a' },
  fuori_margine: { nome: 'Fuori dal Margine', colore: '#ff4a3a' },
  silenzio: { nome: 'Il Silenzio', colore: '#ff5a30' },
};
export const OGGETTI_INCURSIONE = {
  trofeo_omote: { name: 'Scheggia di Maschera', type: 'material', price: 42000, stack: true, glyph: '面', color: '#e8604a', desc: 'Un pezzo della ruota di Omote. Se la guardi abbastanza a lungo, ti assomiglia.' },
  trofeo_nanashi: { name: 'Tavoletta col Tuo Nome', type: 'material', price: 46000, stack: true, glyph: '名', color: '#78d890', desc: "Era già scritta, con una data. Adesso la data non si legge più." },
  trofeo_tegata: { name: 'Impronta Rossa', type: 'material', price: 70000, stack: true, glyph: '手', color: '#ff5a48', desc: 'Combacia con la tua mano. Combacia con la mano di chiunque: è questo il trucco.' },
  trofeo_kotoba: { name: 'La Parola Resa', type: 'material', price: 54000, stack: true, glyph: '言', color: '#f0b060', desc: 'Sta in un pugno e pesa come una campana. Conviene darla solo quando si è sicuri.' },
};
