// Archivio su file JSON: account (password con scrypt) e personaggi.
// Per un gruppo di amici è più che sufficiente e non richiede installare un database.
import fs from 'fs';
import path from 'path';
import crypto from 'crypto';

const RIPROVA_MS = 2000;            // un salvataggio non riuscito si ritenta dopo questo tempo
const RISERVA_MS = 10 * 60000;      // ogni quanto si rinnova la copia di riserva (db.json.riserva)
const GIORNI_TENUTI = 7;            // quante copie dei giorni restano (db.json.giorno-2026-12-31)

// Un archivio leggibile e fatto come si deve, altrimenti null.
function leggi(file) {
  try {
    const d = JSON.parse(fs.readFileSync(file, 'utf8'));
    return d && typeof d.accounts === 'object' && typeof d.chars === 'object' ? d : null;
  } catch { return null; }
}

export class DB {
  constructor(file) {
    this.file = file;
    this.riserva = file + '.riserva';
    this.riservaAt = 0;
    this.data = { accounts: {}, chars: {}, nextChar: 1 };
    fs.mkdirSync(path.dirname(file), { recursive: true });
    let ripreso = false;
    if (fs.existsSync(file) || fs.existsSync(this.riserva)) {
      let d = leggi(file);
      if (d) this.faiRiserva();
      else {
        // file rovinato (corrente saltata, disco pieno): si riparte dalla copia di riserva, e quello rovinato si mette da
        // parte. Senza una riserva buona ci si ferma: ripartire da zero cancellerebbe i personaggi di tutti
        d = leggi(this.riserva);
        if (!d) throw new Error(`I salvataggi in ${file} non si leggono e non c'è una copia di riserva: spostali altrove per ricominciare da zero.`);
        if (fs.existsSync(file)) fs.renameSync(file, `${file}.rovinato-${Date.now()}`);
        console.error(`I salvataggi in ${file} non si leggevano: si riparte dalla copia di riserva.`);
        ripreso = true;
      }
      this.data = d;
    }
    // senza prototipo: account e personaggi si cercano per nome, e un account «constructor» troverebbe ciò che ogni oggetto
    // eredita (bastava a far cadere il server)
    this.data.accounts = Object.assign(Object.create(null), this.data.accounts);
    this.data.chars = Object.assign(Object.create(null), this.data.chars);
    if (ripreso) this.save();           // subito: se il computer cade di nuovo prima del prossimo salvataggio, il file buono c'è già
  }

  faiRiserva() {
    try { fs.copyFileSync(this.file, this.riserva); this.riservaAt = performance.now(); } catch (e) { console.error('Copia di riserva non riuscita:', e.message); }
  }

  // Una copia al giorno, tenute sette, accanto ai salvataggi. La riserva è una sola e ha dieci minuti: se un difetto rovina i personaggi piano piano, per una sera intera,
  // serve poter tornare a ieri. Si fa la prima volta che la riserva si rinnova (dieci minuti dopo l'avvio), così le prove, che durano meno, non lasciano file in giro.
  copiaDelGiorno(oggi = new Date()) {
    try {
      const giorno = `${oggi.getFullYear()}-${String(oggi.getMonth() + 1).padStart(2, '0')}-${String(oggi.getDate()).padStart(2, '0')}`, dove = `${this.file}.giorno-${giorno}`;
      if (fs.existsSync(dove) || !fs.existsSync(this.riserva)) return false;
      fs.copyFileSync(this.riserva, dove);
      const cartella = path.dirname(this.file), inizio = path.basename(this.file) + '.giorno-';
      const tutte = fs.readdirSync(cartella).filter(f => f.startsWith(inizio)).sort();
      for (const f of tutte.slice(0, -GIORNI_TENUTI)) fs.rmSync(path.join(cartella, f), { force: true });
      return true;
    } catch (e) { console.error('Copia del giorno non riuscita:', e.message); return false; }
  }

  // Scrive tutto su un file provvisorio e poi lo mette al posto di quello buono. Non lancia mai: su Windows capita che un altro
  // programma (antivirus, copia di sicurezza, cartella sincronizzata) tenga il file per un attimo; si riprova poco dopo.
  // Restituisce se è riuscito.
  save() {
    const tmp = this.file + '.tmp';
    try {
      if (performance.now() - this.riservaAt > RISERVA_MS && leggi(this.file)) { this.faiRiserva(); this.copiaDelGiorno(); }
      const f = fs.openSync(tmp, 'w');
      try { fs.writeFileSync(f, JSON.stringify(this.data)); fs.fsyncSync(f); } finally { fs.closeSync(f); }
      fs.renameSync(tmp, this.file);
      if (this.guasto) { console.log('Salvataggio di nuovo riuscito.'); this.guasto = null; }
      return true;
    } catch (e) {
      if (this.guasto !== e.code) console.error(`Salvataggio non riuscito (${e.message}): riprovo fra poco.`);
      this.guasto = e.code || 'errore';
      if (!this.riprova) this.riprova = setTimeout(() => { this.riprova = null; this.save(); }, RIPROVA_MS);
      return false;
    }
  }

  // Alla chiusura non c'è un «fra poco»: si insiste per un paio di secondi.
  salvaInsistendo() {
    for (let i = 0; i < 12; i++) {
      if (this.save()) return true;
      Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 200);
    }
    return false;
  }

  static hash(pass, salt) {
    return crypto.scryptSync(pass, salt, 64).toString('hex');
  }

  account(user) {
    return this.data.accounts[String(user).toLowerCase()] || null;
  }

  createAccount(user, pass) {
    const key = user.toLowerCase();
    if (this.data.accounts[key]) return false;
    const salt = crypto.randomBytes(16).toString('hex');
    this.data.accounts[key] = { user, salt, hash: DB.hash(pass, salt), chars: [], created: Date.now() };
    this.save();
    return true;
  }

  verify(user, pass) {
    const acc = this.account(user);
    if (!acc) return false;
    const a = Buffer.from(DB.hash(pass, acc.salt), 'hex');
    const b = Buffer.from(acc.hash, 'hex');
    return a.length === b.length && crypto.timingSafeEqual(a, b);
  }

  charsOf(user) {
    const acc = this.account(user);
    return acc ? acc.chars.map(id => this.data.chars[id]).filter(Boolean) : [];
  }

  nameTaken(name) {
    const n = name.toLowerCase();
    return Object.values(this.data.chars).some(c => c.name.toLowerCase() === n);
  }

  createChar(user, ch) {
    const acc = this.account(user);
    ch.id = this.data.nextChar++;
    ch.owner = acc.user.toLowerCase();
    this.data.chars[ch.id] = ch;
    acc.chars.push(ch.id);
    this.save();
    return ch;
  }

  deleteChar(user, id) {
    const acc = this.account(user);
    if (!acc || !acc.chars.includes(id)) return false;
    acc.chars = acc.chars.filter(c => c !== id);
    delete this.data.chars[id];
    this.save();
    return true;
  }
}
