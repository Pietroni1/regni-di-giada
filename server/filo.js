// Il filo stretto: tutto quello che il server manda a un giocatore passa in un unico flusso zlib con la memoria di quello che è già passato. Dieci volte al secondo si ridicono quasi le
// stesse cose (chi c'è attorno, dov'è, quanta vita ha), e così se ne mandano solo le differenze: da 26 kB al secondo per giocatore a poco più di uno (note/server.md, «Il filo stretto»).
// Un messaggio per riga; quello che parte nello stesso giro va in un pacco solo. Lo chiede il client (`{t:'eco', z:1}`, godot/script/rete.gd): chi non lo chiede riceve testo, come sempre.
import zlib from 'node:zlib';

const FINO_A_QUI = zlib.constants.Z_SYNC_FLUSH;          // esce tutto quello che è entrato, ma il flusso (e la memoria) continua

export function filoStretto(ws) {
  const macchina = zlib.createDeflate({ level: 6 });
  let righe = [], inPartenza = false, rotto = false;
  macchina.on('data', (pezzo) => { if (ws.readyState === 1) ws.send(pezzo); });
  macchina.on('error', () => { rotto = true; ws.terminate(); });
  const parti = () => {
    inPartenza = false;
    if (rotto || !righe.length) return;
    const testo = righe.join('\n') + '\n';               // JSON.stringify non scrive mai un a capo: la riga è il messaggio
    righe = [];
    macchina.write(testo);
    macchina.flush(FINO_A_QUI);
  };
  return {
    manda(testo) { righe.push(testo); if (!inPartenza) { inPartenza = true; setImmediate(parti); } },
    poi(fai) { parti(); if (rotto) fai(); else macchina.flush(FINO_A_QUI, fai); },          // `fai` quando è uscito tutto (per chi chiude dicendo perché)
    chiudi() { rotto = true; righe = []; macchina.destroy(); },
  };
}
