// L'ULTIMO LIVELLO — il gioco si ferma al 65 (decisione dell'autore, 31 dicembre 2026). Fino al 64 si sale come sempre. Il sessantacinquesimo non si fa coi mostri: a barra piena si aspetta, e lo si
// prende alla campana del villaggio, dopo aver risposto a Tegata. La carpa passa la porta un'ultima volta, e il drago che ne esce non se ne va più: gira sopra la testa di chi ce l'ha fatta, e quando
// parte la Suprema scende con lui. Regole in server/ultimo.js, il drago in godot/script/drago_fedele.gd, il perché in note/crescita.md.
export const ULTIMO = {
  lvl: 65,
  fra: 6200,                                              // ms dal primo rintocco: le lanterne stanno già salendo
  drago: { mult: 2.6, raggio: 5.5, quanti: 6, ms: 950 },  // scende con la Suprema: quante volte l'attacco, entro quanti metri dal bersaglio, quanti nemici, dopo quanto arriva
  tael: 0.025,                                            // in cima l'esperienza dei premi non serve più: ogni punto vale tanti tael
  piena: 'La barra è piena, ma il sessantacinquesimo livello non si fa coi mostri. Si prende alla campana del villaggio, dopo aver dato a Tegata la tua risposta.',
  passa: 'La carpa ha passato la porta per l\'ultima volta. Il drago resta con te.',
  tutti: '{n} ha passato la porta: livello 65. Il drago non se ne va più.',
};
