// Il finale della storia (note/finale.md): la risposta, il coro di chi ha detto di no, la campana del villaggio. Solo dati e testi, nessun import: li leggono server/finale.js, data.js e
// tools/godot/esporta.mjs (il client: godot/script/finale.gd). Lo scontro con Tegata sta in shared/incursioni.js.
// Nei testi i tasti sono segnaposto {azione}; il genere di chi gioca si evita.

export const FINALE = {
  // La domanda: quanto si ha per rispondere, e quanto si tiene premuta la parola perché valga. Chi tace acconsente.
  domanda: { ms: 34000, tieni: 900, dice: 'Chi risponde?', sotto: 'Chi tace acconsente.' },
  senzaVoce: 'Nessuno di voi è arrivato a quella riga. Il Foglio aspetta.',

  // «No»: prima lo spiega Lu, poi lo ripetono tutti, uno dopo l'altro, sempre più in fretta. [chi, che cosa]
  no: {
    prima: [['La Viandante Lu', 'C\'era scritto che rispondesse. Non c\'era scritto che cosa.', 5.2]],
    coro: [
      ['Shen, che non dorme', 'No.'], ['Yan, che brucia i contratti', 'No.'], ['Lian, che nasconde i nomi', 'No.'], ['Mastro Bo', 'No.'], ['Dama Lin', 'No.'],
      ['Fabbro Gao', 'No!'], ['Il vecchio Fu', 'No, grazie. Quest\'anno il raccolto lo faccio io.'], ['La Scrivana Mei', 'No. E lo metto agli atti.'], ['La guardia della porta', 'No.'],
      ['Il Generale, con la sua faccia', 'No.'], ['Asagiri, tutta la città', 'No.'], ['L\'Eremita Shou', 'No. Sono cinquant\'anni che ci provo.'], ['La Viandante Lu', 'No.'], ['Il re', '…No.'],
    ],
    dopo: [['nanashi', 'Quattordici no. Non ho abbastanza righe.', 4.2], ['omote', 'Peccato. Quella faccia mi stava d\'incanto.', 4.2], ['kotoba', '', 3.4]],
    carta: ['Tre regni, un giuramento, una risposta.', 'Le facce, i nomi e le parole sono tornati a casa. Anche i tuoi.'],
  },
  // «Sì»: si prende il posto del re.
  si: {
    prima: [['kotoba', 'Grazie.', 3.6]],
    coro: [],
    dopo: [['nanashi', 'Con calma: qui, qui, e una sigla in fondo.', 4.4], ['omote', 'Adesso siamo in quattro. La faccia tienila: ti servirà, quando suoneranno le campane.', 5.6], ['Il re', 'Buonanotte.', 3.8]],
    carta: ['Tre regni, un giuramento, una risposta.', 'Le facce, i nomi e le parole sono tornati a casa. Tutti tranne i tuoi.'],
  },
  // chi ha già risposto, e rifà lo scontro
  gia: { dice: 'Ho già risposto.', carta: ['Le parole non tornano indietro.', 'La tua è ancora quella.'] },
  motto: 'Tre regni, un giuramento, una risposta.',

  // Le cose che dice Tegata con la voce di chi gioca, quando in chat non ha ancora detto niente (sennò gli ripete quelle vere).
  sue: ['Ancora uno e poi vado a dormire.', 'Cinque minuti, giuro.', 'Era lag.', 'Questo lo facevo da solo.', 'Tranquilli, so la strada.', 'Un attimo che poso la spesa.', 'Non ho toccato niente.', 'L\'ultima e basta.'],
};

// La campana del villaggio. Dopo aver risposto la si suona una volta al giorno: la sentono tutti, chi sta crescendo impara più in fretta, chi arriva quel giorno legge chi l'ha suonata.
export const CAMPANA = {
  raggio: 5.5,                         // metri dalla campana per tirare la corda (VILLAGE_LAYOUT.elementi, tipo «campana»)
  buff: 'campane', finoA: 63,          // l'effetto va a chi è in linea e non ha ancora passato questo livello
  ricorda: 86400000,                   // per quanto un personaggio appena creato trova scritto il nome di chi l'ha suonata
  onore: 30,
  nonAncora: 'La corda è lisa da una mano sola. Non è ancora la tua.',
  oggiNo: 'L\'hai già suonata, oggi. Chi doveva sentirla si è messo in cammino.',
};
export const BUFFS_FINALE = {
  campane: { name: 'Qualcuno risponde per te', glyph: '鐘', dur: 1800, luogo: true, stats: { expPct: [20, 0] }, desc: 'Le campane hanno suonato per te: 20% di esperienza in più dai mostri per mezz\'ora.' },
};
export const TITOLI_FINALE = {
  proprio_pugno: { nome: 'Di Proprio Pugno', colore: '#ff5a48' },
  mano_ferma: { nome: 'Mano Ferma', colore: '#fff2d8' },          // battuto al primo colpo, senza che nessuno abbia dovuto dire di no al posto loro
  ha_detto_no: { nome: 'Chi ha detto No', colore: '#ffe9c0' },
  garante: { nome: 'Il Garante', colore: '#ff3a2e' },
};
