// I tre cofani del Custode Yun: quello che resta da rincorrere, settimana per settimana, a chi le Prove le sa già finire.
// Le regole stanno in server/cofani.js, la finestra in godot/script/custode.gd, i cofani veri accanto a Yun in godot/script/cofani.gd, la nota in note/prove.md.
//
//   · ogni Prova finita in tempo mette un sigillo: con uno, con tre e con sei si aprono ferro, lacca e giada
//   · il lunedì se ne sceglie UNO, e gli altri due si richiudono
//   · quanto vale un cofano lo dice il sigillo più basso fra quelli che servono ad aprirlo: sei Prove facili non fanno una giada bella
//
// `n` quanti sigilli · `che` che cosa c'è dentro, in una riga · `detto` la voce di Yun quando lo si apre
export const COFANI = {
  ferro: {
    id: 'ferro', n: 1, nome: 'Cofano di Ferro', colore: '#a9b4c4',
    che: 'Quello che al fabbro serve e non si trova mai: essenze, sigilli, tael.',
    detto: '«Ferro. Non luccica, ma chi lo sceglie di solito sa che cosa sta facendo.»',
  },
  lacca: {
    id: 'lacca', n: 3, nome: 'Cofano di Lacca', colore: '#e0503c',
    che: "Un pezzo d'armatura della tua classe, già battuto: quello che hai più indietro.",
    detto: '«Lacca. Era di qualcuno che è sceso e non ha più avuto freddo. Adesso tieni caldo tu.»',
  },
  giada: {
    id: 'giada', n: 6, nome: 'Cofano di Giada', colore: '#7fe0a8',
    che: "Un'arma leggendaria che parla alla tua Via, con un nome che non hai ancora.",
    detto: '«Giada. Questa un nome ce l\'ha già. Vedi di non farle cambiare idea.»',
  },
};
export const ORDINE_COFANI = ['ferro', 'lacca', 'giada'];
export const SIGILLI_MAX = 6;                    // oltre non serve contarli: resta il più alto

// Quanto vale un cofano con questi sigilli (`k`: i livelli delle Prove finite in tempo, dal più alto): 0 = non si apre.
export const valeCofano = (k, id) => (k || [])[COFANI[id].n - 1] || 0;

// Il ferro: [oggetto, quanti] e i tael.
export const dentroFerro = (kl) => ({
  oggetti: [['essenza_celeste', 4 + kl], ['frammento_obelisco', 3 + Math.floor(kl / 2)], ['sigillo_fabbro', 1 + Math.floor(kl / 4)], ['sigillo_ascensione', 1 + Math.floor(kl / 8)]],
  tael: 10000 * kl,
});
// Di quanto è già potenziato il pezzo che sta negli altri due, e quanto è raro.
export const PIU_COFANO = { lacca: (kl) => Math.min(9, 2 + Math.floor(kl / 2)), giada: (kl) => Math.min(7, Math.floor(kl / 2)) };
export const RARITA_LACCA = (kl) => (kl >= 10 ? 4 : 3);      // epica; dal +10 leggendaria

// I pezzi più alti che esistono: chi premia non si ferma prima (le Prove e i boss si fermavano al 45, e in cima erano roba vecchia).
export const LIV_PEZZI_MAX = 60;
// Il livello dei pezzi di una Prova: qualche livello sopra chi gioca, e un sigillo alto lo alza ancora; ma mai più di cinque sopra da quando si arriva al 40.
export const livPremioProva = (lvl, kl, base = 30) => Math.min(LIV_PEZZI_MAX, Math.max(45, lvl + 5), Math.max(base, lvl + 2) + Math.floor(kl / 4) * 5);
