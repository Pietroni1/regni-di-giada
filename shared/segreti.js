// I SEGRETI DELLA VIA — dal livello 15 in poi non s'imparava più niente di nuovo. Adesso a ogni gradino il Maestro confida qualcosa: tre possibilità, se ne tiene una, e si cambia
// quando si vuole purché non si stia combattendo (progetto e perché: note/segreti.md).
// Al 20 i colpi base, al 30 le cose della classe, al 40 la mossa, al 50 il colpo finale; al 60 se ne riprende uno lasciato indietro (RITROVATO).
//
//   via | cls   di chi è: di una Via, o di tutta la classe (il gradino del 30: scatto, interruzione, tenuta)
//   liv         il gradino (GRADINI)
//   nome, desc  che cosa fa, come lo legge chi gioca · detto: la frase del Maestro (niente parole al maschile o al femminile per chi gioca)
//   per         dove rende: 'branchi' · 'duelli' · 'difesa' · 'mossa' · 'gruppo' · 'cura'
//   tec         la tecnica che cambia, e quindi la sua icona · sempre: vale da sé, quella tecnica gli presta solo l'icona
//
// Che cosa cambia. Il più si dice coi numeri, e il server li fonde una volta sola (`fondi`, qui sotto) in quello che chi gioca ha in mano:
//   motore, maestria, segni   pezzi di VIE[via]          sk   { tecnica: pezzi di SKILLS }          durate   { effetto: secondi }
//   un valore sta al posto di quello di prima; { per: 1.5 } lo moltiplica (anche un elenco), { piu: 2 } ci aggiunge
//   n           i numeri di chi ha una regola sua, scritta in server/segreti.js con lo stesso id
//
// Regole: nessuno aggiunge tasti; ognuno cambia **come** si gioca, non solo quanto si fa; uno per i branchi, uno per i duelli, uno per restare in piedi o muoversi; nel suo campo vale fra il 3 e il 9%
// (`node tools/sim/confronta.mjs segreti`). Questo file non importa niente: lo leggono server, client (Dati.gioco.SEGRETI) e bot.

export const GRADINI = [20, 30, 40, 50];
// Al 60 niente di nuovo da imparare: si riprende uno di quelli lasciati indietro, di qualunque gradino. Due che dicono il contrario (`contro`, calcolato in fondo) insieme non stanno.
export const RITROVATO = 60;

export const SEGRETI = {
  // =================================================================== LAMA
  // ----------------------------------------------------- Fulmine, 20: i colpi base
  affamata: {
    via: 'fulmine', liv: 20, nome: 'Folgore Affamata', per: 'branchi', tec: 'folgorata',
    desc: 'La folgore della Folgorata passa a sei nemici carichi invece di tre, fino a 12 metri, e fa il doppio di prima. Se ne prende almeno tre raccogli due Statiche in più.',
    detto: 'Il fulmine non sceglie. Siamo noi che gli diamo un nome solo.',
    motore: { salto: { m: 12, quanti: 6, pct: { per: 2 } } }, n: { almeno: 3, pts: 2 },
  },
  un_ago: {
    via: 'fulmine', liv: 20, nome: 'Un Ago Solo', per: 'duelli', tec: 'folgorata',
    desc: 'Se attorno non c\'è nessun altro da colpire, la folgore della Folgorata torna sul nemico due volte invece di una.',
    detto: 'Dove è già caduto, cade più volentieri.',
    motore: { salto: { torna: 26 } },
  },
  passo_lungo: {
    via: 'fulmine', liv: 20, nome: 'Passo Lungo', per: 'mossa', tec: 'cerchio_saette',
    desc: 'Folgorata e Cerchio di Saette ti portano dal nemico da 14 metri invece di 9. Ogni volta che arrivi di corsa recuperi il 2% della vita.',
    detto: 'Chi si ferma a prendere fiato lo sta dando a qualcun altro.',
    sk: { folgorata: { porta: 14 }, cerchio_saette: { porta: 14 } }, n: { vita: 2 },
  },
  // ----------------------------------------------------- Fulmine, 40: il Cavalcafulmine
  sette_passaggi: {
    via: 'fulmine', liv: 40, nome: 'Sette Passaggi', per: 'branchi', tec: 'cavalca_fulmine',
    desc: 'Il Cavalcafulmine passa sette volte invece di quattro, e da un nemico all\'altro salta fino a 12 metri.',
    detto: 'Conta fino a quattro. Adesso dimentica di aver contato.',
    sk: { cavalca_fulmine: { salti: 7, passo: 12 } },
  },
  nel_lampo: {
    via: 'fulmine', liv: 40, nome: 'Dentro il Lampo', per: 'duelli', tec: 'cavalca_fulmine',
    desc: 'Dopo un Cavalcafulmine, per 5 secondi la prossima Lama del Tuono fa il 40% in più al nemico su cui la cali.',
    detto: 'La luce arriva prima. Il rumore, dopo, è tutto tuo.',
    n: { buff: 'nel_lampo' },
  },
  pelle_folgore: {
    via: 'fulmine', liv: 40, nome: 'Pelle di Folgore', per: 'difesa', tec: 'cavalca_fulmine',
    desc: 'Mentre cavalchi il fulmine, e per un paio di secondi dopo, subisci il 30% di danni in meno.',
    detto: 'Nessuno ha mai ferito un lampo. Ci hanno provato in tanti.',
    n: { buff: 'pelle_folgore' },
  },
  // ----------------------------------------------------- Fulmine, 50: la Lama del Tuono
  tuono_rotola: {
    via: 'fulmine', liv: 50, nome: 'Il Tuono che Rotola', per: 'branchi', tec: 'lama_tuono',
    desc: 'Se la Lama del Tuono prende almeno quattro nemici, un attimo dopo il tuono ripassa su tutti quelli rimasti in piedi.',
    detto: 'Il lampo è uno. L\'eco, no.',
    n: { almeno: 4, mult: 1, fra: 900 },
  },
  fulmine_resta: {
    via: 'fulmine', liv: 50, nome: 'Il Fulmine che Resta', per: 'duelli', tec: 'lama_tuono',
    desc: 'Con cinque Statiche la Lama del Tuono resta piantata nel nemico: per quattro secondi, ogni secondo, lo scuote un\'altra volta.',
    detto: 'Certi temporali hanno casa.',
    n: { pts: 5, volte: 4, ogni: 1000, mult: 0.7 },
  },
  rombo: {
    via: 'fulmine', liv: 50, nome: 'Dietro al Rombo', per: 'difesa', tec: 'lama_tuono',
    desc: 'Ogni Lama del Tuono ti chiude addosso uno scudo pari al 4% della tua vita, per 3 secondi.',
    detto: 'Dove è appena caduto un fulmine, per un po\' non passa nessuno.',
    n: { scudo: 4, dur: 3 },
  },
  // ----------------------------------------------------- Montagna, 20
  pietre_pesanti: {
    via: 'montagna', liv: 20, nome: 'Pietre Pesanti', per: 'difesa', tec: 'colpo_roccia',
    desc: 'Ogni pietra che ti gira attorno ferma il 7% dei danni invece del 5.',
    detto: 'Una montagna non para i colpi. Li aspetta.',
    motore: { pietra: 7 },
  },
  chi_tocca: {
    via: 'montagna', liv: 20, nome: 'Chi Tocca Paga', per: 'branchi', tec: 'scossa_monte', sempre: true,
    desc: 'Quando un colpo ti alza una pietra attorno, chi te l\'ha dato si prende una scheggia: due terzi del tuo attacco.',
    detto: 'La roccia non cerca vendetta. Rimbalza.',
    n: { mult: 0.66 },
  },
  punto_debole: {
    via: 'montagna', liv: 20, nome: 'Punto Debole', per: 'duelli', tec: 'colpo_roccia',
    desc: 'Il Colpo di Roccia sullo stesso nemico picchia sempre più forte: +5% a ogni colpo di fila, fino al 25%.',
    detto: 'L\'acqua buca la pietra. Tu hai meno pazienza, ma braccia migliori.',
    n: { pct: 5, max: 25 },
  },
  // ----------------------------------------------------- Montagna, 40: le Radici
  radici_lunghe: {
    via: 'montagna', liv: 40, nome: 'Radici Lunghe', per: 'branchi', tec: 'radici_monte',
    desc: 'Le Radici della Montagna arrivano a 12 metri invece di 8, e tirano tutti due passi più vicino.',
    detto: 'Sotto terra ci si conosce tutti.',
    sk: { radici_monte: { radius: 12, stringe: 2 } },
  },
  fino_osso: {
    via: 'montagna', liv: 40, nome: 'Fino all\'Osso', per: 'duelli', tec: 'radici_monte',
    desc: 'Le Radici della Montagna tolgono Postura a élite e boss: quanta un colpo finale, se avevi cinque pietre da sbattere a terra.',
    detto: 'Non serve che cada tutto. Basta che ceda il ginocchio.',
    n: { post: 10, perPietra: 12 },
  },
  non_mi_sposti: {
    via: 'montagna', liv: 40, nome: 'Non mi Sposti', per: 'difesa', tec: 'radici_monte',
    desc: 'La Pelle di Pietra dura 12 secondi invece di 8, e le Radici della Montagna tornano pronte 3 secondi prima.',
    detto: 'Mi hanno chiesto di farmi da parte. Quella volta hanno spostato la strada.',
    sk: { radici_monte: { cd: 13 } }, durate: { pelle_pietra: 12 },
  },
  // ----------------------------------------------------- Montagna, 50: la Frana
  valanga: {
    via: 'montagna', liv: 50, nome: 'Valanga', per: 'branchi', tec: 'frana',
    desc: 'Le pietre che ti tornano addosso dopo una Frana travolgono chi trovano: i nemici fra il bersaglio e te, e quelli che ti stanno attorno.',
    detto: 'Una pietra sola è un sasso. Due in discesa sono un\'opinione.',
    n: { larga: 1.6, attorno: 4, mult: 0.9 },
  },
  sasso_grosso: {
    via: 'montagna', liv: 50, nome: 'Il Sasso più Grosso', per: 'duelli', tec: 'frana',
    desc: 'La Frana non si sparge più attorno: tutte le pietre addosso al bersaglio, che subisce il 30% in più.',
    detto: 'A lanciarne tante si impara a contare. A lanciarne una, a mirare.',
    sk: { frana: { mult: { per: 1.3 }, frana: { raggio: 0.1 } } },
  },
  pietre_casa: {
    via: 'montagna', liv: 50, nome: 'Tornano a Casa', per: 'difesa', tec: 'frana',
    desc: 'Dopo una Frana ti tornano addosso quattro pietre su cinque, non metà, e prima.',
    detto: 'Le pietre hanno buona memoria. È di gambe che sono lente.',
    motore: { tornano: { ms: 1300, parte: 0.8 } },
  },
  // ----------------------------------------------------- Lama, 30: la Carica e la pelle
  crepa: {
    cls: 'lama', liv: 30, nome: 'La Prima Crepa', per: 'duelli', tec: 'carica',
    desc: 'Chi prendi con la Carica Fulminea subisce da te il 12% di danni in più per 6 secondi.',
    detto: 'Il primo colpo apre la porta. Tutti gli altri ci entrano.',
    n: { debole: 'crepa' },
  },
  sempre_corsa: {
    cls: 'lama', liv: 30, nome: 'Sempre di Corsa', per: 'mossa', tec: 'carica',
    desc: 'La Carica Fulminea torna pronta in 7 secondi invece di 12.',
    detto: 'Appena arrivi, già guardi altrove. Bene.',
    sk: { carica: { cd: 7 } },
  },
  seconda_pelle: {
    cls: 'lama', liv: 30, nome: 'Seconda Pelle', per: 'difesa', tec: 'grido_guerra', sempre: true,
    desc: 'Quando scendi sotto il 35% di vita ti si chiude addosso uno scudo pari a un quarto della tua vita. Una volta al minuto.',
    detto: 'Sotto la corazza c\'è la pelle. Sotto la pelle, se serve, ce n\'è un\'altra.',
    n: { sotto: 35, scudo: 25, dura: 10, ogni: 60 },
  },
  // =================================================================== OMBRA
  // ----------------------------------------------------- Pugnali, 20
  veleno_vecchio: {
    via: 'pugnali', liv: 20, nome: 'Veleno Vecchio', per: 'branchi', tec: 'ventaglio',
    desc: 'Il veleno dei tuoi Marchi morde ogni secondo invece di ogni due, fa in tutto metà danno in più, e dura 14 secondi invece di 10.',
    detto: 'Quello buono si tiene al buio.',
    maestria: { veleno: { mult: { per: 0.75 }, every: 1, dur: 14 } },
  },
  lingua_doppia: {
    via: 'pugnali', liv: 20, nome: 'Lingua Doppia', per: 'duelli', tec: 'colpo_rapido',
    desc: 'Alle spalle di un nemico il Colpo Rapido fa il 20% in più, invece del 10, e incide tre Marchi invece di due.',
    detto: 'La vipera parla poco, e si ripete.',
    sk: { colpo_rapido: { behind: { dmg: 20, marchi: 2 } } },
  },
  fumo_addosso: {
    via: 'pugnali', liv: 20, nome: 'Fumo Addosso', per: 'difesa', tec: 'passo_ombra',
    desc: 'Ogni volta che sparisci e riappari accanto a un nemico, per 2 secondi subisci il 25% di danni in meno.',
    detto: 'Colpiscono dov\'eri. È sempre un bel posto, dov\'eri.',
    n: { buff: 'fumo_addosso' },
  },
  // ----------------------------------------------------- Pugnali, 40: la Danza
  danza_larga: {
    via: 'pugnali', liv: 40, nome: 'Danza Larga', per: 'branchi', tec: 'danza_lame',
    desc: 'La Danza delle Lame prende tutti entro 8 metri invece di 5, e fa un fendente in più.',
    detto: 'Più ce n\'è, meglio si balla.',
    sk: { danza_lame: { radius: 8, waves: 5 } },
  },
  quattr_occhi: {
    via: 'pugnali', liv: 40, nome: 'A Quattr\'Occhi', per: 'duelli', tec: 'danza_lame',
    desc: 'Se nella Danza delle Lame c\'è un nemico solo, ogni fendente fa l\'80% in più e incide due Marchi.',
    detto: 'Certe cose si dicono in due.',
    n: { pct: 80, marca: 2 },
  },
  fuori_scena: {
    via: 'pugnali', liv: 40, nome: 'Fuori di Scena', per: 'difesa', tec: 'danza_lame',
    desc: 'Mentre dura la Danza delle Lame, e per un paio di secondi dopo, subisci il 70% di danni in meno.',
    detto: 'Tutti guardavano le lame. Nessuno ha guardato chi le teneva.',
    n: { buff: 'fuori_scena' },
  },
  // ----------------------------------------------------- Pugnali, 50: il Morso della Vipera
  contagio_lungo: {
    via: 'pugnali', liv: 50, nome: 'Contagio', per: 'branchi', tec: 'taglio_finale',
    desc: 'Quando il Morso della Vipera uccide, il veleno passa a cinque nemici entro 12 metri, invece di tre entro 8, e ognuno si ritrova tre Marchi.',
    detto: 'Ne basta uno che torni a casa.',
    motore: { contagio: { m: 12, quanti: 5, marchi: 3 } },
  },
  due_denti: {
    via: 'pugnali', liv: 50, nome: 'Due Denti', per: 'duelli', tec: 'taglio_finale',
    desc: 'Se il bersaglio aveva cinque Marchi, il Morso della Vipera gliene lascia due freschi.',
    detto: 'Il primo morso è per il sangue. Il secondo è per la compagnia.',
    n: { da: 5, marca: 2 },
  },
  sparire_due: {
    via: 'pugnali', liv: 50, nome: 'Neanche l\'Ombra', per: 'difesa', tec: 'taglio_finale',
    desc: 'Per un secondo e mezzo dopo il Morso della Vipera, il primo colpo che ti arriva non trova nessuno.',
    detto: 'Se ti hanno visto, eri già di troppo.',
    n: { ms: 1500 },
  },
  // ----------------------------------------------------- Arco, 20
  punta_lunga: {
    via: 'arco', liv: 20, nome: 'Punta Lunga', per: 'branchi', tec: 'freccia_piantata',
    desc: 'La Freccia Piantata trapassa il bersaglio e va avanti altri 7 metri: chi sta dietro prende metà del colpo e si ritrova una freccia addosso.',
    detto: 'Mira a quello dietro. Quello davanti si offende e si mette in mezzo.',
    n: { oltre: 7, pct: 50, larga: 1.3 },
  },
  occhio_lungo: {
    via: 'arco', liv: 20, nome: 'Occhio Lungo', per: 'duelli', tec: 'freccia_piantata',
    desc: 'Da più di 8 metri, a élite e boss fai il 20% di danni in più, invece del 12.',
    detto: 'Da vicino vedi un nemico. Da lontano vedi dove fa male.',
    maestria: { distanza: { grossi: 20 } },
  },
  vento_ritorno: {
    via: 'arco', liv: 20, nome: 'Vento di Ritorno', per: 'mossa', tec: 'ala_vento',
    desc: 'Ogni freccia che torna col Richiamo avvicina l\'Ala di Vento di 1,6 secondi invece di 0,8.',
    detto: 'Tutto quello che lanci, prima o poi, ti porta via con sé.',
    motore: { richiamo: { vento: 1.6 } },
  },
  // ----------------------------------------------------- Arco, 40: la Pioggia
  temporale: {
    via: 'arco', liv: 40, nome: 'Temporale', per: 'branchi', tec: 'pioggia_frecce',
    desc: 'La Pioggia di Frecce copre 8 metri invece di 6, e fa cinque scrosci invece di quattro, un po\' più leggeri.',
    detto: 'Contro la pioggia ci si ripara. Contro questa no.',
    sk: { pioggia_frecce: { radius: 8, waves: 5, mult: { per: 0.88 } } },
  },
  grandine: {
    via: 'arco', liv: 40, nome: 'Grandine Stretta', per: 'duelli', tec: 'pioggia_frecce',
    desc: 'La Pioggia di Frecce cade tutta in un fazzoletto di 3 metri, e ogni scroscio fa il 25% in più.',
    detto: 'Cento gocce sullo stesso sasso.',
    sk: { pioggia_frecce: { radius: 3, mult: { per: 1.25 } } },
  },
  selva_aste: {
    via: 'arco', liv: 40, nome: 'Selva di Aste', per: 'difesa', tec: 'pioggia_frecce',
    desc: 'Le frecce che la Pioggia lascia per terra sono sei invece di tre, e chi ci passa in mezzo rallenta.',
    detto: 'Ho piantato un bosco, una volta. Ci ho messo un respiro.',
    sk: { pioggia_frecce: { terra: 6 } }, n: { raggio: 1.8, lento: 1.4 },
  },
  // ----------------------------------------------------- Arco, 50: il Richiamo
  strada_larga: {
    via: 'arco', liv: 50, nome: 'Stormo', per: 'branchi', tec: 'richiamo',
    desc: 'Le frecce richiamate tornano su una strada larga il doppio, e a chi trapassano fanno un terzo in più.',
    detto: 'Tornano tutte insieme. Come le rondini, ma con la punta.',
    motore: { richiamo: { larga: 2.6, passa: 43 } },
  },
  una_resta: {
    via: 'arco', liv: 50, nome: 'Una Resta Dentro', per: 'duelli', tec: 'richiamo',
    desc: 'Quando richiami cinque frecce dallo stesso nemico, due gli restano piantate: il prossimo Richiamo è già a metà.',
    detto: 'Toglile tutte, e non avrà più motivo di pensarti.',
    n: { da: 5, marca: 2 },
  },
  mani_piene: {
    via: 'arco', liv: 50, nome: 'A Mani Piene', per: 'difesa', tec: 'richiamo',
    desc: 'Ogni freccia che torna col Richiamo ti ridà l\'1% della vita, fino al 10.',
    detto: 'Quello che torna a casa non ha mai ferito nessuno. Dice.',
    n: { vita: 1, max: 10 },
  },
  // ----------------------------------------------------- Ombra, 30: la gola, i passi, l'assenza
  gola_aperta: {
    cls: 'ombra', liv: 30, nome: 'Gola Aperta', per: 'duelli', tec: 'colpo_gola',
    desc: 'Chi prendi col Colpo alla Gola subisce da te il 12% di danni in più per 6 secondi.',
    detto: 'Chi non può gridare ascolta meglio.',
    n: { debole: 'gola_aperta' },
  },
  due_passi: {
    cls: 'ombra', liv: 30, nome: 'Due Passi', per: 'mossa', tec: 'passo_ombra', tecVia: { arco: 'ala_vento' },
    desc: 'Il Passo d\'Ombra torna pronto in 5 secondi invece di 8, l\'Ala di Vento in 12 invece di 15.',
    detto: 'Il primo passo lo vedono. Il secondo lo raccontano.',
    sk: { passo_ombra: { cd: 5 }, ala_vento: { cd: 12 } },
  },
  non_cero: {
    cls: 'ombra', liv: 30, nome: 'Non C\'ero', per: 'difesa', tec: 'velo_ombra', sempre: true,
    desc: 'Il colpo che ti porterebbe sotto un quarto della vita prende un\'ombra al posto tuo, e per un secondo e mezzo niente ti tocca. Una volta ogni 75 secondi.',
    detto: 'Quel giorno non c\'ero. Chiedi a chiunque.',
    n: { sotto: 25, salvo: 1.5, ogni: 75 },
  },
  // =================================================================== MIETITORE
  // ----------------------------------------------------- Messe, 20
  falce_larga: {
    via: 'messe', liv: 20, nome: 'Falce Larga', per: 'branchi', tec: 'andana',
    desc: 'L\'Andana falcia a 7,5 metri invece di 5,5, fa il 10% in più e a ogni giro stringe i nemici di un passo in più.',
    detto: 'Un campo si comincia dai bordi.',
    sk: { andana: { radius: 7.5, stringe: 2.6, mult: { per: 1.1 } } },
  },
  occhio_boia: {
    via: 'messe', liv: 20, nome: 'Occhio del Boia', per: 'duelli', tec: 'decapitazione',
    desc: 'Élite e boss sono maturi già sotto il 45% di vita, invece che sotto il 30.',
    detto: 'Si capisce dal collo, quando uno è pronto.',
    motore: { maturoGrossi: 45 },
  },
  pane_rosso: {
    via: 'messe', liv: 20, nome: 'Pane Rosso', per: 'difesa', tec: 'decapitazione',
    desc: 'Ogni testa che cade con la Decapitazione ti ridà il 5% della vita.',
    detto: 'Chi semina mangia. Chi miete, di più.',
    n: { vita: 5 },
  },
  // ----------------------------------------------------- Messe, 40: il Covone
  covone_grande: {
    via: 'messe', liv: 40, nome: 'Covone Grande', per: 'branchi', tec: 'sudario',
    desc: 'Il Covone di Catene raccoglie i nemici fino a 16 metri invece di 10, e chi ci finisce dentro è maturo già sotto il 45% di vita, per 8 secondi.',
    detto: 'Una catena è lunga quanto la fame di chi la tiene.',
    sk: { sudario: { raccoglie: 16, radius: 16 } }, n: { maturo: 45, dura: 8 },
  },
  nodo: {
    via: 'messe', liv: 40, nome: 'Nodo Scorsoio', per: 'duelli', tec: 'sudario',
    desc: 'Élite e boss, che il Covone di Catene non riesce a spostare, restano annodati: per 8 secondi subiscono da te il 16% di danni in più.',
    detto: 'Non si tira, quello grosso. Si stringe.',
    n: { debole: 'nodo' },
  },
  catene_strette: {
    via: 'messe', liv: 40, nome: 'Catene Strette', per: 'difesa', tec: 'sudario',
    desc: 'La protezione del Covone di Catene dura 12 secondi invece di 8, e lui torna pronto in 17 invece di 22.',
    detto: 'Erano per gli altri. Poi si scopre che scaldano.',
    sk: { sudario: { cd: 17 } }, durate: { sudario: 12 },
  },
  // ----------------------------------------------------- Messe, 50: la Decapitazione
  altro_giro: {
    via: 'messe', liv: 50, nome: 'Un Altro Giro', per: 'branchi', tec: 'decapitazione',
    desc: 'Se la Decapitazione prende una testa la falce non si ferma: un attimo dopo fa un altro giro, e taglia chi è rimasto in piedi entro 7 metri.',
    detto: 'Chi fa il pane non conta le spighe.',
    n: { teste: 1, m: 7, fra: 900, mult: 1.3 },
  },
  collo_duro: {
    via: 'messe', liv: 50, nome: 'Il Collo Duro', per: 'duelli', tec: 'decapitazione',
    desc: 'A élite e boss maturi la Decapitazione fa il 105% in più, invece del 60.',
    detto: 'Più è grosso, più ci mette a capirlo.',
    motore: { grossi: 105 },
  },
  teste_parlano: {
    via: 'messe', liv: 50, nome: 'Le Teste Parlano', per: 'difesa', tec: 'decapitazione',
    desc: 'Quando la Decapitazione prende una testa, chi resta ci pensa due volte: per 5 secondi subisci il 18% di danni in meno.',
    detto: 'Non dicono niente di nuovo. Ma lo dicono guardandoti.',
    n: { pct: 18, dur: 5 },
  },
  // ----------------------------------------------------- Salasso, 20
  cerchio_largo: {
    via: 'salasso', liv: 20, nome: 'Cerchio Largo', per: 'branchi', tec: 'cerchio_sangue',
    desc: 'Il Cerchio di Sangue arriva a 8 metri invece di 6, fa il 10% in più e ti tira in mezzo a loro da 11 metri.',
    detto: 'Il sangue fa sempre il giro lungo.',
    sk: { cerchio_sangue: { radius: 8, porta: 11, mult: { per: 1.1 } } },
  },
  sangue_caro: {
    via: 'salasso', liv: 20, nome: 'Sangue Caro', per: 'duelli', tec: 'vena_aperta',
    desc: 'Vena Aperta costa il 7% della tua vita invece del 5, e fa il 5% in più. Il resto lo fa la vita che manca.',
    detto: 'Costa? Allora vale.',
    sk: { vena_aperta: { vita: 7, mult: { per: 1.05 } } },
  },
  sangue_tirchio: {
    via: 'salasso', liv: 20, nome: 'Sangue Tirchio', per: 'difesa', tec: 'vena_aperta',
    desc: 'Vena Aperta e Cerchio di Sangue ti costano metà della vita che ti costavano.',
    detto: 'Ne basta una goccia. È il nemico che deve esagerare.',
    sk: { vena_aperta: { vita: 2.5 }, cerchio_sangue: { vita: 3 } },
  },
  // ----------------------------------------------------- Salasso, 40: il Patto
  coppa_comune: {
    via: 'salasso', liv: 40, nome: 'La Coppa Comune', per: 'gruppo', tec: 'patto_sangue',
    desc: 'Quando bevi col Patto di Sangue bevono anche i compagni entro 15 metri: metà di quello che recuperi tu.',
    detto: 'Da soli si beve per dimenticare. In compagnia, per restare in piedi.',
    n: { m: 15, parte: 0.5 },
  },
  coppa_piena: {
    via: 'salasso', liv: 40, nome: 'Coppa Piena', per: 'duelli', tec: 'patto_sangue',
    desc: 'Dopo aver bevuto col Patto di Sangue, per 3 secondi colpisci come se fossi in fin di vita, per quanta vita tu abbia.',
    detto: 'Fino in fondo. Il buono sta sotto.',
    n: { buff: 'coppa_piena' },
  },
  crosta: {
    via: 'salasso', liv: 40, nome: 'Crosta', per: 'difesa', tec: 'patto_sangue',
    desc: 'Col Patto di Sangue non si rapprende solo quello che avanza: metà di quello che bevi ti resta addosso come uno scudo, fino al 35% della vita.',
    detto: 'Una ferita chiusa è la corazza più vecchia del mondo.',
    motore: { bevi: { scudo: 35 } }, n: { parte: 0.5 },
  },
  // ----------------------------------------------------- Salasso, 50: la Luna di Sangue
  luna_piena: {
    via: 'salasso', liv: 50, nome: 'Luna Piena', per: 'branchi', tec: 'luna_sangue',
    desc: 'La Luna di Sangue si divide su otto feriti invece di cinque, fino a 11 metri, e a ognuno fa il 58% del colpo invece del 44.',
    detto: 'Una volta al mese ce n\'è per tutti.',
    motore: { luna: { quanti: 8, m: 11, pct: 58 } },
  },
  mezzaluna: {
    via: 'salasso', liv: 50, nome: 'Mezzaluna', per: 'duelli', tec: 'luna_sangue',
    desc: 'Se attorno al bersaglio non c\'è nessun altro ferito, la Luna di Sangue torna indietro e lo taglia una seconda volta.',
    detto: 'Va e viene. È il suo mestiere.',
    n: { mult: 1.6, fra: 900 },
  },
  alta_marea: {
    via: 'salasso', liv: 50, nome: 'Alta Marea', per: 'difesa', tec: 'luna_sangue',
    desc: 'La Luna di Sangue ti rende il 10% della vita invece del 6, e il 2,2% per ogni ferito che prende invece dell\'1,2.',
    detto: 'Si ritira solo per prendere la rincorsa.',
    motore: { luna: { cura: 10, perFerito: 2.2 } },
  },
  // ----------------------------------------------------- Mietitore, 30: l'Uncino, le ali, la pelle
  tre_punte: {
    cls: 'mietitore', liv: 30, nome: 'Uncino a Tre Punte', per: 'branchi', tec: 'uncino',
    desc: 'L\'Uncino prende anche altri due nemici entro 8 metri dal bersaglio, e te li tira tutti. Chi ha preso subisce da te il 12% di danni in più per 6 secondi.',
    detto: 'Uno lo chiami per nome. Gli altri vengono da soli.',
    n: { m: 8, quanti: 2, debole: 'uncinati' },
  },
  ali_larghe: {
    cls: 'mietitore', liv: 30, nome: 'Ali Larghe', per: 'mossa', tec: 'balzo_corvo',
    desc: 'Il Balzo del Corvo arriva a 18 metri invece di 12, e torna pronto in 7 secondi invece di 10.',
    detto: 'I corvi non hanno fretta. Arrivano prima lo stesso.',
    sk: { balzo_corvo: { range: 18, cd: 7 } },
  },
  pelle_dura: {
    cls: 'mietitore', liv: 30, nome: 'La Pelle Dura', per: 'difesa', tec: 'ali_corvo', sempre: true,
    desc: 'Sotto il 40% di vita subisci il 25% di danni in meno.',
    detto: 'Morire è un\'abitudine. Come tutte, si perde.',
    n: { sotto: 40, pct: 25 },
  },
  // =================================================================== NEGROMANTE
  // ----------------------------------------------------- Ossario, 20
  terra_grassa: {
    via: 'ossario', liv: 20, nome: 'Terra Grassa', per: 'branchi', tec: 'eruzione_ossa',
    desc: 'L\'Eruzione d\'Ossa copre 6,5 metri invece di 4,5 e, se prende tre nemici, rende tre Ossa invece di due.',
    detto: 'Qui sotto c\'è più gente che qui sopra.',
    sk: { eruzione_ossa: { radius: 6.5, colpitiPts: [1, 1, 3, 3] } },
  },
  dito_puntato: {
    via: 'ossario', liv: 20, nome: 'Dito Puntato', per: 'duelli', tec: 'punta_osso',
    desc: 'Chi indichi con la Punta d\'Osso subisce dagli scheletri il 90% di danni in più, invece del 25.',
    detto: 'Non servono ordini. Basta un dito.',
    motore: { servi: { ordine: 90 } },
  },
  guardia_ossa: {
    via: 'ossario', liv: 20, nome: 'Guardia d\'Ossa', per: 'difesa', tec: 'evoca_servi',
    desc: 'Ogni scheletro in piedi ferma il 9% dei danni che ti arrivano, invece del 4.',
    detto: 'Da vivi scappavano. Adesso no.',
    motore: { servi: { para: 9 } },
  },
  // ----------------------------------------------------- Ossario, 40: l'esercito
  non_restano: {
    via: 'ossario', liv: 40, nome: 'Non Restano Giù', per: 'branchi', tec: 'fauci_tomba',
    desc: 'Se le Fauci della Tomba uccidono qualcuno, uno degli scheletri si rialza subito, senza spendere Ossa.',
    detto: 'Li ho sepolti tre volte. Che caratterino.',
    n: { quanti: 1, fra: 800 },
  },
  fretta_morti: {
    via: 'ossario', liv: 40, nome: 'Fretta dei Morti', per: 'duelli', tec: 'evoca_servi',
    desc: 'Gli scheletri colpiscono ogni 1,2 secondi invece di 1,6.',
    detto: 'Hanno avuto tanto tempo per pensarci.',
    motore: { servi: { ogni: 1.2 } },
  },
  posto_tuo: {
    via: 'ossario', liv: 40, nome: 'Al Posto Tuo', per: 'difesa', tec: 'evoca_servi',
    desc: 'Il colpo che ti porterebbe sotto il 30% di vita se lo prende uno scheletro, e si sbriciola. Una volta ogni 10 secondi.',
    detto: 'Era il suo mestiere anche prima.',
    n: { sotto: 30, ogni: 10 },
  },
  // ----------------------------------------------------- Ossario, 50: le Fauci della Tomba
  fossa_comune: {
    via: 'ossario', liv: 50, nome: 'Fossa Comune', per: 'branchi', tec: 'fauci_tomba',
    desc: 'Quando le Fauci della Tomba si chiudono, gli scheletri scoppiano fino a 7 metri invece di 4,5, e a chi sta attorno fanno l\'80% del colpo invece del 66.',
    detto: 'C\'è posto. C\'è sempre posto.',
    motore: { scoppio: { raggio: 7, altri: 80 } },
  },
  morsi_contati: {
    via: 'ossario', liv: 50, nome: 'Morsi Contati', per: 'duelli', tec: 'fauci_tomba',
    desc: 'Se nelle Fauci della Tomba si gettano almeno quattro scheletri, per 6 secondi il bersaglio subisce da te il 12% di danni in più.',
    detto: 'Da vivi non andavano d\'accordo su niente. Su questo sì.',
    n: { almeno: 4, debole: 'morsi' },
  },
  lapidi: {
    via: 'ossario', liv: 50, nome: 'Lapidi', per: 'difesa', tec: 'fauci_tomba',
    desc: 'Ogni scheletro che si getta nelle Fauci ti alza davanti una lapide: uno scudo pari all\'1,5% della tua vita, per 6 secondi.',
    detto: 'Ci scriveremo qualcosa dopo. Intanto para.',
    n: { per: 1.5, dur: 6 },
  },
  // ----------------------------------------------------- Trapasso, 20
  quarto_filo: {
    via: 'trapasso', liv: 20, nome: 'Il Quarto Filo', per: 'gruppo', tec: 'corteo_perduti',
    desc: 'Puoi tenere legati quattro nemici insieme, invece di tre.',
    detto: 'Con tre si tesse. Con quattro si tiene su un tetto.',
    motore: { fili: 4 },
  },
  filo_teso: {
    via: 'trapasso', liv: 20, nome: 'Filo Teso', per: 'cura', tec: 'filo_anime',
    desc: 'Quello che fai a un nemico legato cura il compagno più ferito del 52%, invece del 40.',
    detto: 'Un filo lento non porta niente.',
    motore: { mio: 52 },
  },
  filo_lungo: {
    via: 'trapasso', liv: 20, nome: 'Filo Lungo', per: 'mossa', tec: 'filo_anime',
    desc: 'I fili durano 20 secondi invece di 12, e curano i compagni fino a 34 metri invece di 26.',
    detto: 'Si può voler bene a qualcuno anche da lontano.',
    motore: { m: 34 }, segni: { dur: 20 },
  },
  // ----------------------------------------------------- Trapasso, 40: la Gabbia
  due_gabbie: {
    via: 'trapasso', liv: 40, nome: 'Due Gabbie', per: 'gruppo', tec: 'gabbia_ossa',
    desc: 'La Gabbia d\'Ossa si chiude anche attorno a un altro compagno, il più ferito lì vicino (o attorno a te): forte la metà.',
    detto: 'Di costole ne abbiamo due file apposta.',
    n: { m: 25, parte: 0.5 },
  },
  gabbia_spine: {
    via: 'trapasso', liv: 40, nome: 'Gabbia di Spine', per: 'branchi', tec: 'gabbia_ossa',
    desc: 'Chi colpisce una tua Gabbia d\'Ossa si punge: ogni volta subisce un quarto del tuo attacco magico.',
    detto: 'Le ossa rotte tagliano. Chiedi a chi le ha rotte.',
    n: { mult: 0.25, ogni: 350 },
  },
  gabbia_stretta: {
    via: 'trapasso', liv: 40, nome: 'Gabbia Stretta', per: 'difesa', tec: 'gabbia_ossa',
    desc: 'La Gabbia d\'Ossa ferma il 30% di danni in più, e torna pronta in 8 secondi invece di 10.',
    detto: 'Stretta? È così che tiene.',
    sk: { gabbia_ossa: { shield: { per: 1.3 }, cd: 8 } },
  },
  // ----------------------------------------------------- Trapasso, 50: la Trasfusione
  vasi: {
    via: 'trapasso', liv: 50, nome: 'Vasi Comunicanti', per: 'gruppo', tec: 'trasfusione',
    desc: 'Per ogni filo che tieni teso, agli altri compagni arriva il 32% della Trasfusione invece del 20, fino a 20 metri.',
    detto: 'Se ne versi a uno, salgono tutti.',
    motore: { versa: { m: 20, perFilo: 32 } },
  },
  ultima_anima: {
    via: 'trapasso', liv: 50, nome: 'L\'Ultima Anima', per: 'cura', tec: 'trasfusione',
    desc: 'Se chi riceve la Trasfusione è sotto il 35% della vita, lo cura del 35% in più.',
    detto: 'Le prime servono a stare meglio. L\'ultima serve a stare.',
    n: { sotto: 35, pct: 35 },
  },
  avanza: {
    via: 'trapasso', liv: 50, nome: 'Quello che Avanza', per: 'difesa', tec: 'trasfusione',
    desc: 'La cura della Trasfusione che non serve non si perde: resta addosso a chi l\'ha ricevuta come uno scudo, fino al 15% della vita, per 8 secondi.',
    detto: 'Qui non si butta via niente. Meno che mai le anime.',
    n: { max: 15, dur: 8 },
  },
  // ----------------------------------------------------- Negromante, 30: la mano, la nebbia, il tributo
  mani_sepolte: {
    cls: 'negromante', liv: 30, nome: 'Mani Sepolte', per: 'branchi', tec: 'mano_sepolta',
    desc: 'La Mano Sepolta non esce da sola: altre due spuntano sotto i nemici vicini, li feriscono e li tengono fermi un secondo.',
    detto: 'Salutano. È che non sanno come si fa.',
    n: { m: 8, quanti: 2, stun: 1 },
  },
  nebbia_densa: {
    cls: 'negromante', liv: 30, nome: 'Nebbia Densa', per: 'difesa', tec: 'passo_nebbia',
    desc: 'Dopo il Passo di Nebbia, per 3 secondi subisci il 40% di danni in meno; e torna pronto in 7 secondi invece di 10.',
    detto: 'Nella nebbia i colpi si perdono. Come le persone.',
    sk: { passo_nebbia: { cd: 7 } }, n: { buff: 'nebbia_densa' },
  },
  tributo: {
    cls: 'negromante', liv: 30, nome: 'Il Tributo', per: 'mossa', tec: 'aura_anime', sempre: true,
    desc: 'Ogni nemico che cade entro 20 metri da te ti ridà il 3% della vita e del Mana.',
    detto: 'Passando, lasciano tutti qualcosa.',
    n: { m: 20, pct: 3 },
  },
};
for (const [id, s] of Object.entries(SEGRETI)) s.id = id;
// Due Segreti si contraddicono se cambiano lo stesso numero della stessa cosa (la Pioggia larga e la Pioggia stretta): uno dei due non varrebbe niente. Conta solo per il Segreto ritrovato.
const foglie = (o, qui = '') => Object.entries(o || {}).filter(([, v]) => v !== undefined).flatMap(([k, v]) => (v && typeof v === 'object' && !Array.isArray(v) && !('per' in v) && !('piu' in v) ? foglie(v, `${qui}${k}.`) : [`${qui}${k}`]));
const tocca = (s) => foglie({ motore: s.motore, maestria: s.maestria, segni: s.segni, sk: s.sk, durate: s.durate });
for (const a of Object.values(SEGRETI)) {
  const suoi = new Set(tocca(a)), contro = Object.values(SEGRETI).filter((b) => b !== a && (!a.via || !b.via || a.via === b.via) && tocca(b).some((k) => suoi.has(k))).map((b) => b.id);
  if (contro.length) a.contro = contro;
}

// Gli effetti che i Segreti mettono addosso: a chi gioca, o (`debuff`) a un nemico, che da lui subisce di più (`vuln`).
export const BUFFS_SEGRETI = {
  nel_lampo: { name: 'Dentro il Lampo', glyph: '瞬', dur: 5, segreto: true, proc: true, primoDmg: { lama_tuono: 40 }, consume: ['lama_tuono'], desc: 'La prossima Lama del Tuono fa il 40% in più al nemico su cui la cali.' },
  pelle_folgore: { name: 'Pelle di Folgore', glyph: '膚', dur: 2.2, segreto: true, stats: { dmgTaken: [-30, 0] }, desc: 'Subisci il 30% di danni in meno.' },
  fumo_addosso: { name: 'Fumo Addosso', glyph: '煙', dur: 2, segreto: true, stats: { dmgTaken: [-25, 0] }, desc: 'Subisci il 25% di danni in meno.' },
  fuori_scena: { name: 'Fuori di Scena', glyph: '消', dur: 3, segreto: true, stats: { dmgTaken: [-70, 0] }, desc: 'Subisci il 70% di danni in meno.' },
  nebbia_densa: { name: 'Nebbia Densa', glyph: '霧', dur: 3, segreto: true, stats: { dmgTaken: [-40, 0] }, desc: 'Subisci il 40% di danni in meno.' },
  crepa: { name: 'La Prima Crepa', glyph: '罅', dur: 6, segreto: true, debuff: true, tipo: 'sangue', vuln: [12, 0], desc: "Subisce più danni da chi l'ha aperta." },
  gola_aperta: { name: 'Gola Aperta', glyph: '喉', dur: 6, segreto: true, debuff: true, tipo: 'sangue', vuln: [12, 0], desc: "Subisce più danni da chi l'ha colpito." },
  uncinati: { name: 'Uncino a Tre Punte', glyph: '叉', dur: 6, segreto: true, debuff: true, tipo: 'sangue', vuln: [12, 0], desc: "Subisce più danni da chi l'ha preso all'uncino." },
  coppa_piena: { name: 'Coppa Piena', glyph: '満', dur: 3, segreto: true, desc: 'Colpisci come se fossi in fin di vita, per quanta vita tu abbia.' },
  morsi: { name: 'Morsi Contati', glyph: '噛', dur: 6, segreto: true, debuff: true, vuln: [12, 0], desc: "Subisce più danni da chi gli ha gettato addosso i suoi scheletri." },
  nodo: { name: 'Nodo Scorsoio', glyph: '結', dur: 8, segreto: true, debuff: true, vuln: [16, 0], desc: "Subisce più danni da chi l'ha annodato." },
};

export const PER_SEGRETO = { branchi: 'Branchi', duelli: 'Duelli', difesa: 'Difesa', mossa: 'Movimento', gruppo: 'Gruppo', cura: 'Cura' };

// I Segreti fra cui sceglie chi segue `via`, gradino per gradino: { 20: [id, id, id], … }
export function segretiPer(cls, via) {
  const out = {};
  for (const g of GRADINI) out[g] = [];
  for (const s of Object.values(SEGRETI)) if (s.via ? s.via === via : s.cls === cls) out[s.liv].push(s.id);
  return out;
}
export const segretoVale = (id, cls, via, lvl) => { const s = SEGRETI[id]; return !!s && lvl >= s.liv && !!via && (s.via ? s.via === via : s.cls === cls); };

// Un valore cambiato: sta al posto di quello di prima, o lo moltiplica, o ci si aggiunge. Gli oggetti si fondono pezzo per pezzo; quello di partenza non si tocca.
const conto = (base, v) => {
  if (v && typeof v === 'object' && !Array.isArray(v)) {
    if ('per' in v) return Array.isArray(base) ? base.map((q) => Math.round(q * v.per * 1e4) / 1e4) : Math.round(base * v.per * 1e4) / 1e4;
    if ('piu' in v) return (base || 0) + v.piu;
    return fondi(base, v);
  }
  return v;
};
export function fondi(base, pezzi) {
  const out = { ...(base || {}) };
  for (const k in pezzi) out[k] = conto(out[k], pezzi[k]);
  return out;
}
