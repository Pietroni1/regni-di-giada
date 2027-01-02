class_name PannelloProva
extends Finestra
## «Prova tutto» (G, solo per i Game Master): il gioco intero a portata di clic. Capitoli a sinistra; a destra, per ogni cosa, che
## cos'è, che cosa guardare e i pulsanti che ci portano o la fanno succedere.
## I pulsanti scrivono in chat gli stessi comandi che si possono scrivere a mano (COMANDI_GM.txt; quelli nuovi in
## server/provatutto.js), più comandi di fila separati da «;». Una voce nuova è una riga in PAGINE.
##   ["Nome", "che cos'è e che cosa guardare", [["pulsante", "/comando;/altro comando"], …]]
## «@via» diventa i due pulsanti con le Vie della classe di chi gioca; una pagina fatta di «@anime» diventa l'elenco delle armi leggendarie della sua classe.

const PAGINE := [
	["Il personaggio", "volto", [
		["Pronti a tutto", "Livello, arma e armatura migliori, tecniche, destriero, pozioni e Sigillo, in un clic. Vale anche per un personaggio appena creato; quello che avevi addosso finisce nella borsa.",
			[["Livello 20", "/pronto 20"], ["Livello 40", "/pronto 40"], ["Livello 60", "/pronto 60"]]],
		["La tua Via", "Le due Vie della tua classe: cambiano il colpo finale e una tecnica della barra.", "@via"],
		["Il grado dell'armatura", "Cinque completi per classe, da quello del viandante a quello più ricco. Guardati di spalle, camminando e a cavallo.",
			[["1", "/grado 1"], ["2", "/grado 2"], ["3", "/grado 3"], ["4", "/grado 4"], ["5", "/grado 5"]]],
		["Il potenziamento", "Ogni soglia accende qualcosa: l'arma, l'armatura, il copricapo (tamburi del tuono, eclissi, falci o anime attorno alla testa), e dal +12 gli oggetti che girano alle caviglie.",
			[["+0", "/potenzia 0"], ["+7", "/potenzia 7"], ["+9", "/potenzia 9"], ["+12", "/potenzia 12"], ["+15", "/potenzia 15"]]],
		["Il Guardaroba", "L'aspetto di ogni pezzo scelto da solo, le tinte, l'aura: che forma, di che colore, o niente. I numeri non cambiano. Si apre anche dalla scheda del personaggio.",
			[["Aprilo con tutto dentro", "/guardaroba tutto"], ["Vestimi a caso", "/guardaroba caso"], ["Come sono davvero", "/guardaroba spoglia"], ["Svuotalo", "/guardaroba niente"]]],
		["Salire di livello", "La carpa risale la cascata, passa la porta e diventa drago.", [["Sali di un livello", "/sali"]]],
		["La Tecnica Suprema", "Pronta subito, coi punti della classe al massimo. Usala con {suprema} su un nemico.", [["Pronta adesso", "/suprema;/punti;/risorsa"]]],
		["Il destriero", "Monta con {cavalcatura}. Cambia bardatura crescendo; al livello 20 ha la sua versione della notte. In sella la barra ha quattro tecniche sue.",
			[["Livello 1", "/destriero 1"], ["Livello 10", "/destriero 10"], ["Livello 20", "/destriero 20"]]],
		["Guardare con calma", "Per studiare un boss o un posto senza cadere e senza essere rincorsi. Ogni clic accende o spegne.",
			[["Non posso cadere", "/immortale"], ["I mostri non mi vedono", "/invisibile"], ["Vita piena", "/heal"]]],
		["Cadere e rialzarsi", "La schermata di chi cade, e le tre strade per tornare.", [["Cadi", "/vita 0"]]],
	]],
	["La mano", "colpo", [
		["Il finale, preparato o a vuoto", "Le cinque tacche sul tasto del colpo finale dicono quanto è pronto. Premilo subito, senza prepararlo: va a vuoto e la lama rimbalza. Poi riempilo e ripremilo: guarda le tacche dello Slancio attorno al ritratto.",
			[["Un fantoccio qui", "/sgombra;/spawn fantoccio 1 1"], ["Tre insieme", "/sgombra;/spawn fantoccio 3 3"], ["Tacche piene", "/pieno;/risorsa"], ["Slancio pieno", "/slancio 5"], ["Slancio a zero", "/slancio 0"]]],
		["Il lampo della tua Via", "Due ali ai lati, un tasto che prende fuoco: quella tecnica è gratis e vale molto di più. Premendolo le ali partono col colpo. Ogni Via ha il suo: cambiala e riprova.",
			[["Accendilo", "/lampo"], ["Un fantoccio qui", "/sgombra;/spawn fantoccio 1 1"]]],
		["Le Vie", "Quella da provare.", "@via"],
		["Un branco che cade a catena", "Fulmine, Pugnali e Salasso: chi cade carico scoppia sui vicini e li carica. «Caricali» lo fa subito; poi basta abbatterne uno.",
			[["Otto lupi", "/spawn lupo_branco 8 3"], ["Otto di terracotta", "/spawn soldato_terracotta 8 3"], ["Otto servi", "/spawn servo_senza_nome 8 3"], ["Caricali", "/pieno"], ["Via tutti", "/sgombra"]]],
		["Barcollare", "Quello che succede restando dentro a un segno a terra di un boss.", [["Barcolla", "/slancio 5;/barcolla"], ["Un boss che colpisce la terra", "/immortale;/vicino generale"]]],
	]],
	["Armi leggendarie", "lama", "@anime"],
	["Segreti della Via", "sigillo", "@segreti"],
	["Villaggi e luoghi", "villaggio", [
		["Il Borgo delle Braci", "Il villaggio della Fenice, appena scolpito: l'albero dei desideri, il braciere, le lanterne sui fili. Guardalo di giorno e di notte.", [["Portami lì", "/tp fenice"]]],
		["L'Approdo delle Nebbie", "Il villaggio del Drago: le mura sono un drago che dorme. Passagli davanti al muso, e aspetta: apre un occhio. La sera guarda il faro, i pesci di carta e la nebbia che entra dalla porta.",
			[["Davanti al muso", "/tp 137.8 83.2"], ["In piazza", "/tp drago"]]],
		["La Rocca dei Bambù", "Il villaggio della Tigre Bianca, scolpito: la porta fra le fauci, le lanterne che si voltano a guardarti, le orecchie di rame della pagoda che seguono i tuoi passi. Di notte restano soltanto gli occhi.", [["Portami lì", "/tp tigre"], ["Di notte", "/tp tigre;/ora 22"], ["Di giorno", "/tp tigre;/ora 13"]]],
		["Il Campo dei Senza Nome", "Le pietre lisce e i fuochi fatui, che si scostano quando passi.", [["Portami lì", "/tp cimitero"]]],
		["Le Nove Lame", "Le spade di pietra sull'altopiano, al centro della valle, dove aspetta il Generale Senza Volto.", [["Portami lì", "/invisibile;/tp 0 -34"]]],
		["Il Tempio dei Giuramenti Infranti", "Accendi i tre bracieri prima che si spengano: si desta il Giurato Senza Riposo.", [["Portami lì", "/rito pronto;/tp tempio"]]],
		["Il Santuario delle Cento Campanelle", "Un'offerta all'altare porta più tael e più bottino per mezz'ora.", [["Portami lì", "/tp santuario"]]],
		["Il Borgo dell'Aurora", "Il villaggio sulla neve, coi Vegliardi attorno.", [["Portami lì", "/tp borgo"]]],
		["Gli altri luoghi", "La passerella delle lucciole (di notte), il giardino della fonte, la torre, il bivacco.",
			[["Passerella", "/tp ponte"], ["Giardino", "/tp giardino"], ["Torre", "/tp torre"], ["Bivacco", "/tp bivacco"]]],
	]],
	["Terre lontane", "bussola", [
		["Selva dei Mille Steli", "Livelli 30-40. Le canne giganti e il Cantore all'arrivo.", [["Portami lì", "/tp selva"]]],
		["Distesa dei Venti Rossi", "Livelli 40-50. Il deserto rosso, le costole del cobra, i teli al vento.", [["Portami lì", "/tp distesa"]]],
		["Vestigia del Trono Vuoto", "Livelli 48-56. La città caduta: la porta, il tempio, il trono.", [["Portami lì", "/tp vestigia"]]],
		["Lago del Cielo Capovolto", "Livelli 56-64. L'acqua che fa da specchio e l'anello di luna.", [["Portami lì", "/tp lago"]]],
		["Arena del Loto Cremisi", "Ventiquattro petali di pietra attorno agli spalti. Per duellare serve un altro giocatore: vedi «In compagnia».", [["Portami lì", "/tp arena"]]],
	]],
	["I nemici", "obelisco", [
		["Fantocci", "Non cadono e non rispondono: per provare le tecniche. {contatore} mostra quanto fai male.", [["Tre fantocci qui", "/spawn fantoccio 3 3"], ["Via tutti", "/sgombra"]]],
		["Un branco attorno a te", "Stretto: per i colpi ad area e la Risonanza.",
			[["Lupi", "/spawn lupo_branco 8 4"], ["Banditi", "/spawn bandito 6 4"], ["Terracotta", "/spawn soldato_terracotta 6 4"], ["Sciacalli", "/spawn sciacallo_dune 6 4"], ["Servi senza nome", "/spawn servo_senza_nome 6 4"]]],
		["Gli obelischi della valle", "Ogni pietra tiene prigioniera una voce. Colpendola si rompe a pezzi e chiama i suoi; se la lasci stare si ricompone.",
			[["Il lupo", "/vicino obelisco_minore"], ["L'abisso", "/vicino obelisco_abisso"]]],
		["Gli obelischi lontani", "Due per ogni terra lontana, uno diverso dall'altro.",
			[["Selva", "/vicino obelisco_canne"], ["Selva 2", "/vicino obelisco_giada"], ["Distesa", "/vicino obelisco_sabbia"], ["Distesa 2", "/vicino obelisco_miraggio"], ["Vestigia", "/vicino obelisco_cenere"], ["Vestigia 2", "/vicino obelisco_trono"],
			["Lago", "/vicino obelisco_ninfee"], ["Lago 2", "/vicino obelisco_specchio"]]],
		["Le élite", "Hanno la seconda barra, dorata: la Postura. Quando finisce restano storditi.",
			[["Orso nero", "/vicino orso_nero"], ["Tigre spettrale", "/vicino tigre_spettrale"], ["Vegliardo", "/vicino vegliardo"], ["Patriarca", "/vicino patriarca"], ["Cobra", "/vicino cobra_eclissi"], ["Leone di giada", "/vicino leone_giada"]]],
		["Le armi lunghe", "I colpi nuovi di lance, falcioni e magli: si caricano, si leggono, pesano.",
			[["Lancieri", "/spawn lanciere_bronzo 3 4"], ["Lance del Caduto", "/spawn lancia_errante 3 4"], ["Guardie del Lago", "/spawn guardia_portali 3 4"], ["Un martellatore", "/spawn martellatore_bronzo 1"]]],
		["Il nemico più vicino", "Lo abbatte subito, col suo bottino.", [["Abbattilo", "/uccidi"]]],
	]],
	["I boss", "tiranno", [
		["Generale Senza Volto", "Livello 25, sempre sull'altopiano. A metà vita chiama i soldati di terracotta.", [["Affrontalo", "/vicino generale"]]],
		["Colosso Ardente", "Livello 32, nella Valle delle Braci.", [["Affrontalo", "/sfida colosso_ardente"]]],
		["Madre delle Canne Cantanti", "Livello 40, nella Selva.", [["Affrontala", "/sfida madre_canne"]]],
		["Re del Miraggio Rosso", "Livello 50, nella Distesa.", [["Affrontalo", "/sfida re_miraggio"]]],
		["Colui che Sedeva", "Livello 56, nelle Vestigia.", [["Affrontalo", "/sfida colui_che_sedeva"]]],
		["Il Dormiente del Lago", "Livello 64.", [["Affrontalo", "/sfida dormiente_lago"]]],
		["Le fasi", "Sono scontri per un gruppo: da soli conviene «Non posso cadere». Qui salti da una fase all'altra del boss più vicino.",
			[["Non posso cadere", "/immortale"], ["Metà vita", "/boss vita 0.5"], ["Un quarto", "/boss vita 0.25"], ["Agli sgoccioli", "/boss vita 0.03"], ["La furia", "/boss furia"]]],
	]],
	["I tre Esattori", "tiranno", [
		["Come funzionano", "I tre boss della storia. Durante le missioni compaiono e basta: ogni clic mostra una scena diversa, Esc la salta. Per combatterli si firma dalla Viandante Lu, o da qui; da soli o fino a dieci.",
			[["Notte", "/ora 23 ferma"], ["Prato aperto", "/tp -200 -168"]]],
		["Omote, l'Esattore dei Volti", "Livelli 8-27. Il signore della guerra burattinaio: ventitré metri, l'elmo con le corna, la tua faccia. Ai suoi fili rossi pende una figura uguale a te.", [["Combatti", "/incursione omote"], ["Fallo comparire", "/appare omote"]]],
		["Nanashi, l'Esattrice dei Nomi", "Livelli 33-47. Trenta metri di dama di corte: capelli neri fino a terra, la gonna di tavolette da tomba. In una delle scene ti porta via il tuo, da sopra la testa.", [["Combatti", "/incursione nanashi"], ["Falla comparire", "/appare nanashi"]]],
		["Kotoba, l'Esattore delle Parole", "Livelli 48-53. Una montagna con una campana di tempio al posto della testa, davanti a un portale spezzato e all'eclissi.", [["Combatti", "/incursione kotoba"], ["Fallo comparire", "/appare kotoba"]]],
		["Dentro lo scontro", "Per guardarne un pezzo solo: salta a una fase, o resta senza farti male.", [["Fase 2", "/incursione fase 2"], ["Fase 3", "/incursione fase 3"], ["Quasi finito", "/incursione vita 4"], ["Immortale", "/immortale"]]],
		["La Firma di Sangue", "La versione difficile, per chi li ha già battuti: nessuno risponde per te, una mossa nuova a testa e un ultimo atto sotto un quinto della vita. Piove sangue.",
			[["Omote", "/incursione omote sangue"], ["Nanashi", "/incursione nanashi sangue"], ["Kotoba", "/incursione kotoba sangue"], ["Ultimo atto", "/incursione fase 4"]]],
		["I loro pezzi unici", "Otto in tutto, ognuno con la sua figura e il suo potere: un copricapo a testa, e un'arma per ogni tipo. Te li metto addosso, se la tua classe li può portare; il potere si legge nella scheda dell'oggetto.",
			[["Omote", "/unico omote"], ["Nanashi", "/unico nanashi"], ["Kotoba", "/unico kotoba"]]],
		["Tutti e tre", "La scena del livello 63, quando il lago risponde. Pesa: sono tre colossi insieme.", [["Falli comparire", "/appare tutti"]]],
	]],
	["Gli incontri", "sigillo", [
		["La faccia più vicina", "Livello 12. Cinque arcieri in fondo a un campo tirano tutti insieme, sempre alla faccia più vicina. Volta verso di loro uno spaventapasseri, aspetta la raffica, corri al prossimo. Poi prova senza.", [["Portami lì", "/incontro facce"], ["Il prossimo spaventapasseri", "/incontro giusto"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Il viso al suo posto", "Livello 19. Dodici soldati senza faccia, e un coccio che ce l'ha. Più sei vicino al suo, più batte in fretta: rimettiglielo. Poi provane uno sbagliato.", [["Portami lì", "/incontro volti"], ["Quello giusto", "/incontro giusto"], ["Uno sbagliato", "/incontro sbagliato"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Nelle tue orme", "Livello 23. Cammina in tondo. Quando qualcosa ti cammina nelle impronte, lascia il laccio dove sei e non fermarti. Poi prova a non lasciarlo.", [["Portami lì", "/incontro lacci"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Chi ti chiama per nome", "Livello 31. Alza la lanterna, e va' da chi si è perso. Chi sa il tuo nome, o ripete una cosa già sentita, è una scimmia: sotto il mantello sono in tre.", [["Portami lì", "/incontro richiami"], ["Quello giusto", "/incontro giusto"], ["Uno sbagliato", "/incontro sbagliato"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Il Quattro", "Livello 32. Va' in mezzo ai quattro cappelli. Tre contano: corri dal quarto, quello che tace. Poi prova a restare fermo.", [["Portami lì", "/incontro quattro"], ["Quello giusto", "/incontro giusto"], ["Uno sbagliato", "/incontro sbagliato"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["La prima voce", "Livello 34. Cinque canne: una parla, le altre ripetono. Tocca quella che ha parlato per prima, e seguila fino in fondo.", [["Portami lì", "/incontro voce"], ["Quello giusto", "/incontro giusto"], ["Uno sbagliato", "/incontro sbagliato"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Il fuoco nel cranio", "Livello 43. Ravvivalo, poi difendilo: metà di quelli che arrivano va dritta a soffiarci sopra, e non ti guarda finché non la colpisci.", [["Portami lì", "/incontro fuoco"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Uno di troppo", "Livello 44. Sette soldati in fila: uno si muove quando non lo guardi. Girati un paio di secondi, torna a guardare, e tocca quello che si è avvicinato.", [["Portami lì", "/incontro fila"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Fino al suo posto", "Livello 46. Il soldato della fila torna di guardia: cammina se gli stai vicino. Tre agguati, e qualcosa da dire.", [["Portami lì", "/incontro ritardatario"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["I cinque bracieri", "Livello 50. Si accendono passandoci accanto, e vanno visti accesi tutti insieme. Corri, e non fermarti a combattere: alla fine le guardie si inginocchiano.", [["Portami lì", "/incontro bracieri"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Le orme all'indietro", "Livello 52. Seguile fino in fondo, e guardati le spalle.", [["Portami lì", "/incontro orme"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Il Secondo", "Livello 54. Uno contro uno davanti al trono. Prima si inchina: prova ad aspettare, e poi prova a colpirlo mentre lo fa.", [["Portami lì", "/incontro secondo"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["La fiamma che non si posa", "Livello 58. Dalla riva al grande albero, a piedi. Ogni colpo la abbassa, ogni nemico che cade la rialza.", [["Portami lì", "/incontro fiamma"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
		["Un filo per dito", "Livello 61. Prima chi tira i fili rossi, poi gli altri.", [["Portami lì", "/incontro fili"], ["Quasi in fondo", "/incontro quasi"], ["Abbattili", "/incontro abbatti"], ["Vinto", "/incontro vinci"]]],
	]],
	["Il finale", "sigillo", [
		["Tegata, la Firma", "L'ultimo boss, sul contratto: il più duro del gioco, in cinque atti. Ha la tua figura, la tua armatura e la tua arma: cambia classe e cambia lui. Entra e aspetta un momento prima di colpirlo. Poi guarda la faccia, la schiena, e i tuoi riquadri: a ogni atto si prende qualcosa.",
			[["Combatti", "/immortale;/missione n10;/incursione tegata"], ["2 Il volto", "/incursione fase 2"], ["3 Il nome", "/incursione fase 3"], ["4 La parola", "/incursione fase 4"], ["5 L'ultima riga", "/incursione fase 5"]]],
		["Un, due, tre", "Da dentro lo scontro. Spegne la luce e conta con la tua voce: mentre conta muoviti, quando si volta non muovere un dito.", [["Conta", "/incursione mossa conta"]]],
		["Mille mani, e i doppi", "Le mani calano a ondate dove sei e tutt'attorno. I doppi sono di carta e hanno la tua faccia: ogni pochi secondi prendono la mira e ti arrivano addosso.",
			[["Mille mani", "/incursione mossa mille"], ["I doppi", "/incursione mossa doppi"], ["Le firme", "/incursione mossa firme"], ["La tua Suprema", "/incursione mossa suprema"]]],
		["Le altre mosse", "Una alla volta. Le impronte restano sul foglio finché non le riscuote: occhio a dove le lasci.",
			[["Le mani", "/incursione mossa impronte"], ["I sigilli", "/incursione mossa timbri"], ["La pagina", "/incursione mossa piega"], ["Il fendente", "/incursione mossa fendente"], ["La falciata", "/incursione mossa falciata"]]],
		["La domanda", "Quando non ha più vita si ferma e chiede. Tieni premuta la parola, o scrivila in chat; chi tace acconsente. Si risponde una volta sola per personaggio: qui puoi annullare e rifare.",
			[["Arriva alla domanda", "/incursione domanda"], ["Dimentica la risposta", "/risposta annulla"]]],
		["Dopo il «No»", "Fuori dalla porta grande del villaggio restano le loro cose nell'erba: l'elmo, la tavoletta bianca, la campana crepata. Avvicinati.", [["Ho detto no", "/risposta no"], ["Davanti alla porta", "/vicino relitti"]]],
		["Dopo il «Sì»", "Al tramonto, fuori dalla porta grande, adesso sono in quattro.", [["Ho detto sì", "/risposta si;/ora 18.4 ferma"], ["Davanti alla porta", "/vicino relitti"]]],
		["L'ultimo livello", "Al 64 la barra si riempie e si ferma: il 65 lo dà la campana. Portati lì, premi {interagisci} e aspetta i rintocchi: la carpa passa la porta un'ultima volta, e il drago resta. Da allora scende anche lui con la Suprema.",
			[["Sono al 64, ho risposto", "/level 64;/risposta no;/vicino campana"], ["Dammi il 65 e la Suprema", "/level 65;/suprema"], ["Tre fantocci qui", "/spawn fantoccio 3 3"]]],
		["La campana del villaggio", "Chi ha risposto la suona, una volta al giorno: vai alla corda e premi {interagisci}. La sentono tutti, partono le lanterne, e chi è sotto il livello 63 impara più in fretta.",
			[["Portami alla campana", "/vicino campana"], ["Suonala adesso", "/campana"]]],
		["Le ultime missioni", "Dalla sessantaquattro: i tre raid entrano nella storia, poi il Foglio, poi la campana.",
			[["Il primo", "/missione n06"], ["Dopo i tre", "/missione n09"], ["Il Foglio", "/missione n10"], ["La campana", "/risposta no;/missione n11"]]],
	]],
	["Prove del Sigillo", "sigillo", [
		["Cripta delle Mille Lanterne", "Dal livello 20. Le sale sono nuove: qui dormono tutti. In fondo c'è Shen, il Custode Insonne.", [["Sigillo +2", "/prova cripta 2"], ["+8", "/prova cripta 8"], ["+15", "/prova cripta 15"]]],
		["Forgia del Drago Addormentato", "Dal livello 35. Si entra dalla bocca di un drago che dorme. In fondo c'è Yan, il Cuore della Fornace.", [["Sigillo +2", "/prova forgia 2"], ["+8", "/prova forgia 8"], ["+15", "/prova forgia 15"]]],
		["Giardino della Luna Sommersa", "Dal livello 45. Le sale sono nuove: la luna è caduta nello stagno, e ogni lume è un suo pezzo. In fondo c'è Lian, la Dama della Luna Sommersa.", [["Sigillo +2", "/prova giardino 2"], ["+8", "/prova giardino 8"], ["+15", "/prova giardino 15"]]],
		["Dentro una Prova", "Il tempo corre. Puoi saltare davanti al boss, oppure uscire: il Sigillo scende di uno.", [["Dal boss", "/prova boss"], ["Esci", "/prova esci"]]],
		["I tre cofani di Yun", "Ogni Prova finita in tempo ci incolla un sigillo: con uno, tre e sei si aprono ferro, lacca e giada. Il lunedì se ne sceglie uno solo. Qui non serve aspettare lunedì: falli trovare pronti e vai da lui.",
			[["Tutti e tre, a +8", "/cofani pronti 6 8"], ["A +14", "/cofani pronti 6 14"], ["Solo il ferro", "/cofani pronti 1 4"], ["Portami da Yun", "/presso custode"]]],
		["Un sigillo alla volta", "Come se avessi appena finito una Prova a +6. Il foglio si incolla sui cofani accanto a Yun.", [["Un sigillo", "/cofani sigillo 6"], ["È lunedì", "/cofani lunedi"]]],
		["L'albo della settimana", "La Prova più alta di tutti, nella finestra di Yun. Il lunedì chi è in testa porta un titolo per sette giorni.", [["Una riga", "/cofani albo forgia 9 391 Shiro,Yumi"], ["Mettimi in testa", "/cofani albo cripta 20 420"], ["Chiudi l'albo", "/cofani albo chiudi"]]],
		["Le piante", "Le strade cambiano ogni settimana. Scegline una e poi apri la Prova.", [["Pianta 1", "/pianta 0"], ["Pianta 2", "/pianta 1"], ["Pianta 3", "/pianta 2"], ["Della settimana", "/pianta"]]],
	]],
	["Casata", "regno", [
		["Una casata tua", "Come se l'avessi fondata dalla Vecchia Ume: nome, stemma, forziere, e il tuo nome che lo porta. La finestra è {casata}.", [["Fondala", "/casata fonda Tre Lanterne 7 5 7 4"], ["Un'altra", "/casata fonda Lame Storte 14 6 2 4"], ["Sciogli", "/casata sciogli"]]],
		["Il registro", "Davanti alla sala grande del villaggio. Qui si sceglie lo stemma, si apre il forziere, e sulle pietre stanno gli stendardi.", [["Portami da Ume", "/presso registro"]]],
		["I gradi", "Dal secondo in sella si porta il vessillo; al decimo gli stendardi hanno la frangia d'oro.", [["Grado 2", "/casata grado 2"], ["Grado 5", "/casata grado 5"], ["Grado 10", "/casata grado 10"]]],
		["Gli impegni", "Tre a settimana. Ogni clic ne mantiene uno: guarda il forziere.", [["Uno", "/casata impegno"], ["Cento onori", "/casata onori 100"]]],
		["Lo stendardo che chiama", "Piantato, gli altri della casata possono arrivare lì. Da soli si può solo guardarlo.", [["Piantalo", "/casata stendardo"]]],
	]],
	["Mercato", "moneta", [
		["Il Mercato delle Lanterne", "Sei banchi lungo la strada della porta grande, uguali nei tre regni. Tre sono dei forestieri di oggi, tre di chi mette in vendita qualcosa.", [["Portami lì", "/presso banditore"]]],
		["Gente che vende", "Tre banchi pieni di roba di chi non è in linea: si compra davvero.", [["Riempi", "/mercato prova"], ["Svuota", "/mercato svuota"]]],
		["Altri forestieri", "Ogni giorno ne arrivano tre su sei, con cose diverse da vendere e da cercare. Tre Monete ha i sacchetti chiusi.", [["Domani", "/mercato giorno"]]],
		["Hai venduto", "Come se qualcuno avesse comprato una cosa tua mentre non c'eri: i tael aspettano nella cassa.", [["Vendi", "/mercato venduto"]]],
	]],
	["Mestieri", "incudine", [
		["Impararli", "Come se ci fossi andato dal maestro. Due a testa: il terzo prende il posto del primo. La finestra è {mestieri}.", [["Erborista", "/mestiere impara erborista"], ["Battiferro", "/mestiere impara battiferro"], ["Intagliatore", "/mestiere impara intagliatore"], ["Conciatore", "/mestiere impara conciatore"]]],
		["Un nodo da raccogliere", "Il più vicino di quelli che sai prendere. Raccoglilo ({interagisci}) e segui la lucciola.", [["Portami lì", "/mestiere nodo"], ["Erbe", "/mestiere nodo erbe"], ["Vene", "/mestiere nodo vene"], ["Cristalli", "/mestiere nodo cristalli"]]],
		["Salire di rango", "Cento punti per volta. A ogni rango cose nuove da fare.", [["Erborista", "/mestiere punti erborista 100"], ["Battiferro", "/mestiere punti battiferro 100"], ["Intagliatore", "/mestiere punti intagliatore 100"], ["Conciatore", "/mestiere punti conciatore 100"]]],
		["I materiali", "Venti di tutto quello che serve ai tuoi mestieri. Per lavorare ci vuole il maestro vicino.", [["Dammeli", "/mestiere roba 20"], ["Da Gao", "/presso fabbro"], ["Da Lin", "/presso erbe"], ["Da Mei", "/presso scrivano"], ["Da Bo", "/presso stalliere"]]],
		["Le cose fatte a mano", "Usale dalla borsa col clic destro.", [["Tigre", "/mestiere dono decotto_tigre"], ["Carta Bruciata", "/mestiere dono talismano_carta"], ["Secondo Respiro", "/mestiere dono talismano_respiro"], ["Tinta", "/mestiere dono tinta_giada"], ["Gualdrappa", "/mestiere dono gualdrappa_notte"], ["Calderone", "/mestiere calderone"]]],
	]],
	["Ora e tempo", "eco", [
		["L'ora", "Ferma dove la metti. Un giorno intero dura 48 minuti: «Scorre» la fa ripartire.",
			[["Alba", "/ora 6 ferma"], ["Mattino", "/ora 9 ferma"], ["Mezzogiorno", "/ora 13 ferma"], ["Tramonto", "/ora 19 ferma"], ["Notte", "/ora 23 ferma"], ["Scorre", "/ora vai"]]],
		["Il tempo", "Dappertutto, finché non lo rilasci. Ogni zona ha anche i suoi.",
			[["Sereno", "/meteo sereno tutte"], ["Nuvoloso", "/meteo nuvoloso tutte"], ["Pioggia", "/meteo pioggia tutte"], ["Temporale", "/meteo temporale tutte"], ["Nebbia", "/meteo nebbia tutte"], ["Neve", "/meteo neve tutte"], ["Bufera", "/meteo bufera tutte"],
			["Vento", "/meteo vento tutte"], ["Tempesta rossa", "/meteo tempesta tutte"], ["Petali", "/meteo petali tutte"], ["Cenere", "/meteo cenere tutte"], ["Da sé", "/meteo auto"]]],
		["Giorno e notte", "Nelle impostazioni ({impostazioni}) puoi tenere sempre giorno o sempre notte, solo per te.", []],
	]],
	["Oggetti e mestieri", "incudine", [
		["Il bottino", "Cade la cosa vera, legata a una lanterna di carta: più è ricca e sta in alto, più è raro. {interagisci} raccoglie.",
			[["Di ogni rarità", "/pioggia"], ["Comune", "/pioggia 0"], ["Raro", "/pioggia 2"], ["Leggendario", "/pioggia 4"]]],
		["Il fabbro", "Potenzia, smonta, mette le gemme. In borsa hai pietre, sigilli e gemme se hai usato «Pronti a tutto».", [["Portami lì", "/presso fabbro"], ["Un milione di tael", "/tael 1000000"]]],
		["I mercanti", "Armi e armature da Mastro Weng, pozioni da Dama Lin.", [["Armaiolo", "/presso armi"], ["Erborista", "/presso erbe"]]],
		["Lo stalliere", "Vende il puledro e ne parla.", [["Portami lì", "/presso stalliere"]]],
		["Il deposito", "Quarantotto caselle, le stesse per tutti i tuoi personaggi.", [["Portami lì", "/presso magazziniere"]]],
		["Gli altri del villaggio", "Il maestro delle Vie, il Custode delle Prove, la guida che porta lontano, l'araldo dell'Arena.",
			[["Maestro", "/presso maestro"], ["Custode", "/presso custode"], ["Guida", "/presso guida"], ["Araldo", "/presso araldo"]]],
	]],
	["Missioni e onori", "diario", [
		["La catena di missioni", "Cinquantasette missioni, dal primo giorno al livello 64: la storia dei tre Esattori, fino in fondo. Qui salti a quella che vuoi: chi la affida ha il «!».",
			[["La prima", "/missione c01"], ["Decima", "/missione c10"], ["Ventesima", "/missione c20"], ["Trentesima", "/missione c30"], ["Quarantesima", "/missione c37"], ["L'ultima", "/missione n11"]]],
		["Finire una missione", "Completa gli obiettivi di quelle aperte: poi torna da chi l'ha affidata, che ha il «?».", [["Completa gli obiettivi", "/missione fatta"]]],
		["Gli incarichi del giorno", "Dalla Scrivana Mei. Se li hai finiti, eccone di nuovi.", [["Portami dalla Scrivana", "/presso scrivano"], ["Incarichi nuovi", "/missione giorno"]]],
		["Imprese e titoli", "{imprese} apre l'elenco. Un titolo si porta sopra il nome.", [["Sblocca un'impresa", "/impresa spezzacolossi"], ["Un'altra", "/impresa veglia_lago"], ["Indossa un titolo", "/titolo spezzacolossi"]]],
		["Il negozio dell'onore", "L'Araldo lo apre a chi ha punti onore da spendere.", [["5000 di onore", "/onore 5000"], ["Portami dall'Araldo", "/presso araldo"]]],
	]],
	["In compagnia", "amici", [
		["Un secondo giocatore, da soli", "Apri il gioco una seconda volta, senza chiudere questa finestra, e premi «Gioca»: entri come un altro giocatore, coi suoi personaggi già pronti. Conviene tenere le due finestre affiancate ({schermo_intero} esce dallo schermo intero).", []],
		["Trovarsi", "Porta qui accanto l'altro: scrivi in chat /tp e il suo nome.", []],
		["Gruppo", "Un clic sull'altro (dello stesso regno) e «Invita», oppure /invita nome. Esperienza e tael si dividono; nelle Prove si entra insieme.", []],
		["Scambio", "Un clic sull'altro e «Scambia»: si chiude solo quando confermate tutti e due.", []],
		["Duelli", "All'Arena ci si affronta senza perdere niente; fuori dai villaggi anche chi è di regni diversi può attaccarsi.", [["Portami all'Arena", "/tp arena"]]],
		["Amici e sussurri", "{amici} mostra chi è in linea. /amico nome lo aggiunge, /s nome testo gli sussurra, #testo parla al gruppo, !testo grida al regno.", []],
	]],
	["Provare con gli amici", "diario", [
		["Quando qualcosa non va", "Chi gioca scrive in chat /segnala e che cosa è successo. Resta scritto accanto ai salvataggi (segnalazioni.log) con dove era, che cosa stava facendo e che scheda video ha; chi è Game Master lo legge subito.", [["Una di prova", "/segnala prova dal pannello"], ["Rileggile", "/segnalazioni"]]],
		["Chi può entrare", "Quando tutti hanno il loro account, chiudi le registrazioni: chi passa di lì non se ne fa uno. Resta scritto anche dopo aver spento il server.", [["Apri", "/registrazioni apri"]]],
		["La copia del gioco", "Se aggiorni il server e un amico ha ancora la copia vecchia, il gioco glielo dice alla scelta del personaggio e in chat. Gli errori del server stanno in server.log, accanto ai salvataggi.", []],
	]],
]
const PORTANO := ["/tp", "/presso", "/vicino", "/sfida", "/prova", "/vita"]      # dopo questi si vuole vedere il mondo: la finestra si chiude

var gioco
var _voci: VBoxContainer
var _pagina: Stile.Scorri
var _quale := 0


func _init() -> void:
	super("provatutto", "Prova tutto", "bussola", 900, "prova_tutto")
	posto = Vector2(0.5, 0.35)


func costruisci() -> void:
	var h := Stile.riga(18)
	corpo.add_child(h)
	_voci = Stile.colonna(5)
	_voci.custom_minimum_size.x = 204
	h.add_child(_voci)
	var g := ButtonGroup.new()
	for i in range(PAGINE.size()):
		var b := Stile.pulsante("", "Voce", func() -> void: _mostra(i))
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = i == 0
		b.custom_minimum_size.y = 40
		_voci.add_child(b)
		var r := Stile.riga(11)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.offset_left = 12
		b.add_child(r)
		var e := Emblemi.Vista.new(String(PAGINE[i][1]), 23)
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(e)
		var l := Stile.scritta(String(PAGINE[i][0]), 18, Stile.TESTO)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(l)
	_pagina = Stile.Scorri.new(7)
	_pagina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_pagina)
	aperta.connect(func() -> void:
		_mostra(_quale)
		_alta())
	get_viewport().size_changed.connect(_alta)


## La pagina è sempre alta uguale: cambiando capitolo la finestra non balla.
func _alta() -> void:
	if visible:
		_pagina.custom_minimum_size.y = minf(560.0, _area().size.y - 96.0)
		_pagina.alta = _pagina.custom_minimum_size.y


func _mostra(i: int) -> void:
	_quale = i
	Finestre.svuota(_pagina.dentro)
	_pagina.scroll_vertical = 0
	for p in ({"@anime": _anime, "@segreti": _segreti}[PAGINE[i][2]].call() if PAGINE[i][2] is String else PAGINE[i][2]):
		_pagina.dentro.add_child(Pezzi.capitolo(String(p[0])))
		_pagina.dentro.add_child(PannelloAiuto._ricco(String(p[1])))
		var voci: Array = _vie() if p[2] is String else p[2]
		if voci.is_empty():
			continue
		var fila := HFlowContainer.new()
		fila.add_theme_constant_override("h_separation", 8)
		fila.add_theme_constant_override("v_separation", 6)
		for v in voci:
			var b := Stile.pulsante(String(v[0]), "", _fai.bind(String(v[1])))
			b.custom_minimum_size = Vector2(54, 34)
			b.tooltip_text = String(v[1]).replace(";", "   ")
			fila.add_child(b)
		_pagina.dentro.add_child(fila)
		_pagina.dentro.add_child(Stile.spazio(4))
	_alta.call_deferred()


## Ogni arma leggendaria della classe: chi è, che cosa cambia, e un clic per averla in mano con qualcuno da colpire.
func _anime() -> Array:
	var voci := [["Un'arma, un'anima", "Ogni arma leggendaria ha un nome suo e cambia una tecnica: il suo tasto ha l'orlo arancio. Qui si impugna quella che si vuole provare (se serve cambia anche la Via). Dal fabbro un'anima si travasa in un'altra arma.",
			[["Tre fantocci qui", "/spawn fantoccio 3 3"], ["Un branco", "/spawn soldato_terracotta 8 3"], ["Non posso cadere", "/immortale"], ["Tacche piene", "/pieno;/risorsa"], ["Tecniche pronte", "/ricarica"], ["Via tutti", "/sgombra"], ["Senza anima", "/anima nessuna"], ["Travaso dal fabbro", "/anima borsa;/presso fabbro"]]]]
	for id: String in Dati.gioco.ANIME:
		var a: Dictionary = Dati.gioco.ANIME[id]
		if String(a.cls) == gioco.classe:
			voci.append([String(a.nome), "%s%s" % ["" if not a.has("via") else "%s. " % Dati.VIE[a.via].name, a.desc], [["Impugnala", "/anima " + id]]])
	return voci


## I Segreti della Via: ognuno con un clic, ai quattro gradini; se serve cambia Via e livello.
func _segreti() -> Array:
	var voci := [["Uno per gradino", "Dal livello 20 si sceglie come cambiano le proprie tecniche: finestra Abilità ({abilita}), pagina Segreti. Qui si provano subito, senza badare al livello; dopo averne preso uno, chiama qualcuno da colpire.",
			[["Tre fantocci qui", "/spawn fantoccio 3 3"], ["Un branco", "/spawn soldato_terracotta 8 3"], ["Non posso cadere", "/immortale"], ["Tacche piene", "/pieno;/risorsa"], ["Tecniche pronte", "/ricarica"], ["Via tutti", "/sgombra"],
			["Tutti per i branchi", "/segreto tutti branchi"], ["Tutti per i duelli", "/segreto tutti duelli"], ["Tutti per la difesa", "/segreto tutti difesa"], ["Nessuno", "/segreto nessuno"]]],
			["Quello ritrovato", "Al 60 se ne riprende uno fra quelli lasciati indietro, di qualunque gradino: nella pagina Segreti le carte non scelte hanno un tasto «riprendi».", [["Livello 60", "/level 60"], ["Uno per gradino", "/segreto tutti branchi;/level 60"]]]]
	var vie: Array = Dati.CLASSES.get(gioco.classe, {}).get("vie", [])
	for via: String in vie:
		for liv: int in Segreti.gradini():
			for s: Dictionary in Segreti.del_gradino(liv, gioco.classe, via):
				if s.has("via") or via == String(vie[0]):          # quelli della classe una volta sola
					voci.append([String(s.nome), "%s, livello %d. %s" % [Dati.VIE[via].name if s.has("via") else "Tutta la classe", liv, s.desc], [["Tienilo", "/segreto " + String(s.id)]]])
	return voci


func _vie() -> Array:
	var voci := []
	for v in Dati.CLASSES.get(gioco.classe, {}).get("vie", []):
		voci.append([String(Dati.VIE[v].name), "/via " + String(v)])
	return voci


func _fai(comandi: String) -> void:
	for c in comandi.split(";", false):
		Rete.manda({"t": "chat", "m": c})
	for q in PORTANO:
		if comandi.contains(q + " "):
			chiudi()
			return
