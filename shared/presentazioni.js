// I testi di accesso, creazione del personaggio e caricamento (client Godot: Dati.gioco.PRESENTAZIONI).
// Nessun import: lo legge tools/godot/esporta.mjs. Dopo averlo toccato: npm run godot:dati.
//
// Misure (il riquadro è stretto): motto di classe 55 caratteri, testo di classe 260, ogni frase di `come` 60, Via 80,
// testo di regno 280, consiglio 150. Il nome della classe non compare nei suoi testi, così si può cambiare senza riscriverli.
// Tasti: si possono cambiare, quindi mai la lettera ma il segnaposto {azione} di godot/script/tasti.gd ({mappa},
// {inventario}…). Chi mostra un consiglio lo passa prima da Tasti.sostituisci (o Tasti.registra).
export const PRESENTAZIONI = {
  // una riga sotto il titolo del gioco
  motto: 'Tre regni, un giuramento, nessuna risposta.',

  // id di CLASSES → motto (una riga), ruolo (due o tre parole), passo (1 facile … 3 tecnica), testo (2-3 frasi),
  // come (3 frasi brevissime: che cosa si fa coi tasti)
  classi: {
    lama: {
      motto: 'La strada più corta fra te e il nemico.',
      ruolo: 'Assalto o difesa',
      passo: 1,
      testo: 'Hai una spada e poca voglia di girarci intorno. I colpi che dai e quelli che prendi diventano Ira: quando basta, la scarichi in un affondo. Reggi più di tutti, e se sbagli fai in tempo ad accorgertene.',
      come: [
        'Carica: sei addosso al nemico, e il suo lancio si spezza.',
        "Squarcio su uno, Fendente su tanti: l'Ira sale.",
        'Il colpo finale fa esplodere i segni che hai lasciato.',
      ],
    },
    ombra: {
      motto: 'Cinque segni, poi un colpo solo.',
      ruolo: 'Agguati e danno',
      passo: 2,
      testo: "Pugnali o arco, la regola è una: ogni colpo lascia un Marchio. Il nemico se li porta addosso finché l'Esecuzione non li fa scoppiare tutti insieme. Se lui cade, tu sei già alle spalle del prossimo.",
      come: [
        "Passo d'Ombra: riappari alle spalle del bersaglio.",
        'Colpo Rapido: un Marchio, due se colpisci alle spalle.',
        'Esecuzione: a cinque Marchi il tasto lampeggia. Premilo.',
      ],
    },
    monaco: {
      motto: 'Due mani vuote e nessuna fretta di riempirle.',
      ruolo: 'Danno in mischia',
      passo: 3,
      testo: 'Le mani bastano. Un balzo ti porta addosso al nemico, ogni pugno gli lascia addosso una brace e il colpo finale le fa divampare tutte. Nessuno colpisce più in fretta: chi alterna pugni e calci arriva a cinque prima di chiunque.',
      come: [
        'Calcio Volante: chi sta lontano ci resta per poco.',
        'Pugno di Ferro su uno, Calcio della Gru sui gruppi: ogni colpo, un segno.',
        'Cinque segni, poi il colpo finale. Non prima.',
      ],
    },
    mistico: {
      motto: 'Il cielo è lontano. Per fortuna, anche i nemici.',
      ruolo: 'Magia o cure',
      passo: 2,
      testo: 'Stelle in mano, nemici a venti passi. Dardi e sfere partono anche camminando e restano appesi al nemico: quando sono cinque, il colpo finale glieli fa cadere addosso. Hai meno vita di tutti: il Passo di Luce serve a non farti trovare dove ti cercano.',
      come: [
        'Dardo di Luce: una stella a colpo, anche camminando.',
        'Sfera Celeste: una stella a testa, un lancio solo.',
        'Passo di Luce: dieci metri più in là, in un lampo.',
      ],
    },
  },

  // id di VIE → una riga (che cosa diventi al livello 5)
  vie: {
    fulmine: 'Un temporale con la spada: le scintille saltano da un nemico all\'altro, poi cade il fulmine.',
    montagna: 'I nemici guardano te e gli altri respirano. Ogni crepa che apri ti fa da scudo.',
    pugnali: 'Lame corte e veleno: ogni Marchio continua a mordere da solo.',
    arco: 'Colpisci da lontano, e oltre gli otto metri le frecce fanno più male.',
    ferro: 'Cento pugni e un ritmo: se alterni i colpi, le braci crescono il doppio.',
    loto: 'Semini fiori sui nemici. Quando sbocciano, a loro fanno male e a te richiudono le ferite.',
    tempesta: 'Appendi stelle sopra ai nemici, e poi le fai cadere tutte insieme.',
    benedizione: 'Tieni in piedi il gruppo: i petali che lasci sui nemici volano da chi curi.',
  },

  // id di KINGDOMS → motto (una riga), testo (2-3 frasi). Il dettaglio del borgo è al centro della piazza (Edifici.centro_piazza)
  regni: {
    fenice: {
      motto: 'La parola data si tiene accesa.',
      testo: 'Gente che parla forte e non ritira quello che ha detto. In mezzo al Borgo delle Braci un braciere di bronzo arde dal giorno in cui un re diede la sua parola. Il re ha smesso di rispondere; il braciere lo tengono acceso lo stesso, notte e giorno.',
    },
    tigre: {
      motto: 'Aspettare è già metà della caccia.',
      testo: "Cacciatori: parlano poco e si ricordano tutto. Sulla stele in mezzo alla Rocca dei Bambù ci sono tre solchi, uno per regno. Ce n'era un quarto, quello di un re che aveva giurato: l'hanno levigato via un poco al giorno, senza alzare la voce.",
    },
    drago: {
      motto: 'Tutto scorre, ma qualcuno prende nota.',
      testo: "All'Approdo delle Nebbie si scrive tutto, dalle piene ai debiti. Nella fontana della piazza un drago di giada sale verso la sua perla e non ci arriva mai. L'ultima lettera mandata al re che non risponde più è tornata indietro: ancora chiusa, e bagnata.",
    },
  },

  // aiuti della creazione: regno, classe, volto, capelli, pelle, segni, nome → una riga
  schede: {
    regno: 'Decide dove nasci e con chi fai gruppo, non quanto sei forte. Fra amici, sceglietene uno per tutti.',
    classe: 'Cambia tutto: arma, tasti, posto nel gruppo. Al livello 5 sceglierai una delle sue due Vie.',
    volto: 'Parti da un volto pronto e ritoccalo. Potrai cambiarlo anche dopo, dalla scelta del personaggio.',
    capelli: 'Giocando ti vedrai quasi sempre di spalle: scegli un taglio che stia bene da dietro.',
    pelle: 'La luna cambia i colori: gira la figura e guardali alla luce dei bracieri.',
    segni: 'Cicatrici, pitture, trucco. Se non racconti tu la storia, la inventeranno gli altri.',
    nome: 'Da 3 a 16 caratteri, senza spazi. Poi non si cambia: provalo prima ad alta voce.',
  },

  // sotto il velo del caricamento: una o due righe l'uno. Due utili e uno di sapore, a giro: vanno bene in ordine e a caso.
  // Gli utili dicono regole vere del gioco: se cambia la regola (shared/data.js, server/) si cambia anche il consiglio.
  consigli: [
    'Chi ha un «!» sopra la testa ha un lavoro per te. Chi ha un «?» ha già pronto il compenso.',
    "Se sopra un nemico si riempie una barra arancione, usa l'Interruzione prima che arrivi in fondo. Ci guadagni un'Occasione.",
    'Vecchio Han: «Mia nonna diceva di non fidarsi dei re che promettono. Poi ne sposò uno. No, aspetta: era un sarto.»',

    'Fermati accanto a un fuoco da campo. La vita torna in fretta, e per venti minuti fai più esperienza.',
    "Quando il tasto del colpo finale lampeggia, premilo: con un'Occasione non costa nulla e vale al massimo.",
    'Al tramonto le lanterne dei borghi si accendono senza che nessuno le tocchi. I vecchi ringraziano lo stesso.',

    "La mappa grande ({mappa}) segna borghi, luoghi e boss. Il rombo d'oro è dove ti aspetta la missione.",
    "Se fra un'uccisione e l'altra passano meno di sette secondi, la Serie continua. Corri di più, e lo scatto torna prima.",
    "Scrivana Mei: «Avevo chiesto quindici lupi, ne risultano diciassette. Annoto l'entusiasmo.»",

    'Ogni tasto si può cambiare. Apri le Impostazioni ({impostazioni}) e cerca «Personalizza i tasti».',
    "Il colpo finale fa esplodere i segni del bersaglio, e l'esplosione salta su tutti i vicini che ne hanno. Segnali tutti, poi basta un colpo.",
    "Del giuramento del re restano tre copie, una per regno. Nessuno le ha mai lette una accanto all'altra.",

    'Al livello 5 scegli una Via, e non si torna indietro. Leggile tutte e due nelle Abilità ({abilita}) prima di decidere.',
    "Passa il puntatore su un oggetto. In verde c'è quello che guadagni rispetto a ciò che indossi, in rosso quello che perdi.",
    'Eremita Shou: «Le Vie sono due perché la terza è restare a casa. Quella non la insegno.»',

    "Al Santuario delle Cento Campanelle, sul colle a est, un'offerta porta mezz'ora di fortuna: più tael e più bottino.",
    'Dal livello 8 un tasto accende la tua aura, che resta accesa. Se cadi si spegne, e tocca a te riaccenderla.',
    "La campana del borgo suona all'alba e al tramonto. Il campanaro giura che al tramonto non è lui.",

    'Dal livello 10 Mastro Bo ha un puledro per te. Lo vende, o te lo regala se gli liberi i granai dalle scimmie.',
    'Fino a +3 il fabbro non rompe niente. Oltre, porta un Sigillo del Fabbro, o preparati a salutare il pezzo.',
    "Fabbro Gao: «Il ferro ricorda chi l'ha battuto male. Anch'io.»",

    "In uno scambio, ogni modifica azzera tutte e due le conferme: nessuno può cambiarti l'offerta sotto il naso.",
    'Clicca un fuoco da campo per sceglierlo. Se cadi nel mondo aperto, potrai rialzarti lì con la vita intera.',
    "Nel Lago del Cielo Capovolto l'acqua arriva alle caviglie. Quanto sia profondo il cielo, nessuno l'ha ancora misurato.",

    'La Scrivana Mei ha tre incarichi al giorno per te, quattro dal livello 20. Se li dimentichi, lei no.',
    'Per salire in sella ({cavalcatura}) resta immobile un istante. Se combatti da lassù, il destriero cresce con te.',
    'Viandante Lu: «Ho visto il trono. Chi dice che è vuoto non è mai rimasto fino a sera.»',

    "La Cassiera Zhou tiene 48 caselle per tutti i tuoi personaggi: quello che lasci con uno, lo riprendi con l'altro.",
    'La barra gialla di élite e boss è la Postura. Svuotala coi colpi finali, e per qualche secondo il nemico resta indifeso.',
    'I segugi delle Vestigia fanno ancora la ronda, e ogni sera tornano alla porta ad aspettare un fischio.',

    'Dal livello 20 il Custode Yun dà un Sigillo della Prova a chi lo chiede. Si entra in gruppo o in solitaria.',
    'In un gruppo si sta al massimo in cinque, tutti dello stesso regno. Se cade la linea, il posto resta tuo per cinque minuti.',
    'Custode Yun: «Ho contato le lanterne della cripta una volta sola. A metà hanno cominciato loro a contare me.»',

    'Ogni lunedì le strade delle Prove del Sigillo cambiano. Prima di scendere, fatti dire dal Custode quali sono aperte.',
    'Nel Tempio dei Giuramenti Infranti, a ovest, una statua ha perso la testa. Accendi i tre bracieri e verrà a cercarla. Da te.',
    'Dal Lago del Cielo Capovolto escono tre mani di pietra. Di solito si preferisce non fare il conto.',

    'I boss del mondo hanno un orario: è in Imprese ({imprese}). I premi sono personali, per chiunque abbia combattuto.',
    'La Tecnica Suprema ({suprema}) si impara al livello 15 e torna ogni trenta secondi. Ogni colpo finale la avvicina di due.',
    "Litania degli officianti ciechi: «Lo abbiamo dato al lago, perché almeno l'acqua non mente.»",

    'Una Prova finita in fretta alza il Sigillo anche di tre gradi. Ogni caduta costa cinque secondi, scuse escluse.',
    "Cinque segni, poi il colpo finale: è sempre critico. Con uno solo l'arma rimbalza, e un po' di Slancio se ne va.",
    'Chi muore segnato scoppia addosso a chi gli sta vicino. In un branco stretto, il primo che cade non è mai il solo.',

    "Vecchio Han: «Battere i tasti a caso? L'ho fatto anch'io, da giovane. Ho rotto tre tamburi e nemmeno un lupo.»",
    'Quando due ali di luce ti si aprono ai lati, guarda la barra: un tasto sta bruciando, e per dieci secondi è gratis.',
    'Tieni premuto un tasto e la tecnica si ripete da sola. Le dita ringraziano, i nemici meno.',

    "Un colpo grosso preso in pieno fa perdere tutto lo Slancio. Chi ha uno scudo che regge, o la pelle di pietra, resta in piedi.",
    'Le braci rosse che escono da chi cade sono vita, le altre risorsa. Passaci accanto: ti seguono da sole.',
    "Eremita Shou: «Chi colpisce subito colpisce poco. Chi aspetta il quinto segno colpisce una volta sola.»",
  ],
};
