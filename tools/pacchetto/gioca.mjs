#!/usr/bin/env node
// Si gioca direttamente dal progetto, senza fabbricare né scaricare eseguibili:   npm.cmd run gioca   (Windows)   ·   npm run gioca
// 1. se manca, prende Godot 4.4.1 dalla pagina ufficiale delle versioni (una volta sola) e ne controlla l'impronta;
// 2. fa importare modelli, texture e suoni: la prima volta ci vuole qualche minuto, poi solo quello che è cambiato;
// 3. apre il gioco in solitaria, col suo mondo interno, i personaggi già pronti e il pannello «Prova tutto» (tasto G).
// I personaggi sono gli stessi del pacchetto «gioca da solo» (stessa cartella dei salvataggi). Per avere l'ultima versione: git pull.
// Opzioni: --senza-importare (si apre subito)   --secondo (un'altra finestra: entra come un altro giocatore)   -- argomenti per il gioco
// Un Godot già scaricato si può indicare con la variabile d'ambiente GODOT.
import { spawn, spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PROGETTO = path.join(RADICE, 'godot');
const CACHE = path.join(RADICE, 'esporta', 'cache');
const VERSIONE = '4.4.1-stable';
const PAGINA = `https://github.com/godotengine/godot/releases/download/${VERSIONE}`;
const WINDOWS = process.platform === 'win32';
const NOME = WINDOWS ? `Godot_v${VERSIONE}_win64.exe` : `Godot_v${VERSIONE}_linux.x86_64`;
const taglio = process.argv.indexOf('--');
const mie = taglio < 0 ? process.argv.slice(2) : process.argv.slice(2, taglio);
const sue = taglio < 0 ? [] : process.argv.slice(taglio + 1);
const basta = (perche) => { console.error('\n' + perche); process.exit(1); };

async function scarica(url) {
  const r = await fetch(url);
  if (!r.ok) throw new Error(`${r.status} da ${url}`);
  return Buffer.from(await r.arrayBuffer());
}

async function prendiGodot() {
  if (process.env.GODOT) return process.env.GODOT;
  const suo = path.join(CACHE, NOME);
  if (fs.existsSync(suo)) return suo;
  fs.mkdirSync(CACHE, { recursive: true });
  console.log(`Scarico Godot ${VERSIONE} dalla pagina ufficiale (una volta sola)…`);
  const zip = path.join(CACHE, NOME + '.zip');
  try {
    const [dati, impronte] = await Promise.all([scarica(`${PAGINA}/${NOME}.zip`), scarica(`${PAGINA}/SHA512-SUMS.txt`)]);
    const attesa = impronte.toString('utf8').split('\n').map((r) => r.trim().split(/\s+/)).find((r) => r[1] === `${NOME}.zip`)?.[0];
    if (!attesa || createHash('sha512').update(dati).digest('hex') !== attesa) basta('Il file scaricato non corrisponde all\'impronta ufficiale: non lo uso. Riprova più tardi.');
    fs.writeFileSync(zip, dati);
  } catch (e) {
    basta(`Non riesco a scaricare Godot (${e.message}).\nPuoi prenderlo a mano da https://godotengine.org/download/archive/${VERSIONE}/ e mettere ${NOME} in ${CACHE}`);
  }
  // il tar di Windows apre anche gli zip; se non c'è, ci pensa PowerShell
  const tar = WINDOWS ? path.join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'tar.exe') : null;
  const fatto = WINDOWS
    ? (fs.existsSync(tar) && spawnSync(tar, ['-xf', zip, '-C', CACHE], { stdio: 'inherit' }).status === 0)
      || spawnSync('powershell.exe', ['-NoProfile', '-Command', 'Expand-Archive', '-Force', '-LiteralPath', `'${zip}'`, '-DestinationPath', `'${CACHE}'`], { stdio: 'inherit' }).status === 0
    : spawnSync('unzip', ['-qo', zip, '-d', CACHE], { stdio: 'inherit' }).status === 0;
  if (!fatto || !fs.existsSync(suo)) basta(`Non riesco ad aprire ${zip}: estrailo a mano nella stessa cartella e rilancia.`);
  if (!WINDOWS) fs.chmodSync(suo, 0o755);
  fs.rmSync(zip, { force: true });
  return suo;
}

if (!fs.existsSync(path.join(RADICE, 'node_modules', 'ws'))) basta(`Prima serve:  ${WINDOWS ? 'npm.cmd' : 'npm'} install`);
const godot = await prendiGodot();
if (!mie.includes('--senza-importare') && !mie.includes('--secondo')) {
  const prima = !fs.existsSync(path.join(PROGETTO, '.godot', 'imported'));
  console.log(prima ? 'Preparo modelli, texture e suoni: la prima volta ci vuole qualche minuto, lascia fare…' : 'Controllo se c\'è qualcosa di nuovo da importare…');
  // la prima volta due giri: al primo gli script non trovano ancora tutte le loro cose e si lamentano
  for (let i = 0; i < (prima ? 2 : 1); i++) spawnSync(godot, ['--headless', '--path', PROGETTO, '--import'], { stdio: 'ignore' });
  if (!fs.existsSync(path.join(PROGETTO, '.godot', 'imported'))) basta('L\'importazione non è riuscita. Apri godot/project.godot con Godot 4.4.1 per vedere che cosa dice.');
}
console.log('Apro il gioco: premi «Gioca». In gioco, G apre «Prova tutto». La prima volta che si vede una cosa può esserci uno scatto.');
const gioco = spawn(godot, ['--path', PROGETTO, ...sue], {
  detached: true, stdio: process.env.GIOCA_PARLA ? 'inherit' : 'ignore',
  env: { ...process.env, REGNI_SERVER: RADICE, REGNI_NODE: process.execPath, GM_ACCOUNTS: 'giocatore,giocatore2,giocatore3', PERSONAGGI_PRONTI: '1' },
});
gioco.on('error', (e) => basta(`Godot non parte: ${e.message}`));
if (process.env.GIOCA_PARLA) gioco.on('exit', (c) => process.exit(c ?? 1)); else setTimeout(() => { gioco.unref(); process.exit(0); }, 1500);
