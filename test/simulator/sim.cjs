// Fensterloser Ethos-Simulator mit Ablaufliste (Testtreiber der Ethos-Luas).
// Aufruf: node test/simulator/sim.cjs <ablauf.json>
// Simulator: ETHOS_SIM_JS = Pfad zur Datei <RADIO>_EU.js aus dem Ethos-Release-Asset «<RADIO>-WebSimulator.zip»
//   (FrSkyRC/ETHOS-Feedback-Community, Releases ab 26.2). Ohne ETHOS_SIM_JS sucht der Treiber X18RS_EU.js im Cache
//   des Plugins FrSkyRC/ethos-tools (macOS ~/Library/Caches/ethos-tools, sonst ~/.cache/ethos-tools), neueste Version.
// ETHOS_SIM_ABBILD = optional ein Ordner mit dem Inhalt einer Funke (radio.bin, models/, scripts/ ...), der zuerst eingespielt wird.
// Ohne Abbild startet die Funke leer (Erststart-Fragen erscheinen und müssen per Schritt «tipp» bestätigt werden).
// ablauf.json: {
//   "skripte": [["<Ordner auf dem Mac>", "<Name unter scripts/>"]],   Skripte, die ins Simulator-Dateisystem kommen
//   "abbild": "<Ordner>",       optional, statt ETHOS_SIM_ABBILD
//   "modell": "<Datei>",        optional: gespeichertes /persist/X18RS (JSON aus "sichern") wieder einspielen
//   "ersetze": [["scripts/x/a.lua", "alt", "neu"]],   Textersatz in kopierten Dateien (Testhaken)
//   "dateien": [["scripts/x/daten/a.txt", "Inhalt"]],  Textdateien, die zusätzlich ins Simulator-Dateisystem kommen
//   "schritte": [ {"t":1800,"tipp":[705,390]}, {"t":3000,"wisch":[700,250,100,250]}, {"t":3500,"halte":[x,y,ms]},
//                 {"t":4000,"bild":"/pfad/a.png"}, {"t":4500,"taste":[3,1]}, {"t":5000,"sichern":"/pfad/fs.json"},
//                 {"t":4000,"bild":"/pfad/b.png","schnitt":[480,320]},   nur die linke obere Ecke speichern (kleines Display)
//                 {"t":5500,"makro":"<Pfad im Simulator-Dateisystem>"},   Simulator-Makro (Lua) starten
//                 {"t":6000,"ende":true} ]
// }
// Lua-print landet auf der Konsole.
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const os = require('os');
function findeSim() {
  if (process.env.ETHOS_SIM_JS) return process.env.ETHOS_SIM_JS;
  const cache = process.env.ETHOS_CACHE_DIR || (process.platform === 'darwin'
    ? path.join(os.homedir(), 'Library/Caches/ethos-tools') : path.join(process.env.XDG_CACHE_HOME || path.join(os.homedir(), '.cache'), 'ethos-tools'));
  const basis = path.join(cache, 'simulators');
  const versionen = fs.existsSync(basis) ? fs.readdirSync(basis).sort((a, b) => a.localeCompare(b, undefined, { numeric: true })).reverse() : [];
  for (const v of versionen) { const f = path.join(basis, v, 'X18RS-EU', 'X18RS_EU.js'); if (fs.existsSync(f)) return f; }
  console.error('Kein Simulator gefunden: ETHOS_SIM_JS setzen (siehe test/simulator/LIESMICH.md).'); process.exit(2);
}
const SIMJS = findeSim();
const RADIO = path.basename(SIMJS).replace(/_[A-Z]+\.js$/, '');
const make = require(path.resolve(SIMJS));
const plan = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const B = 800, H = 480;
let M, bild;

// b, h: nur die linke obere Ecke b x h speichern (kleinere Displayklasse, die das Widget dort hinein zeichnet)
function png(datei, b, h) {
  b = Math.min(b || B, B); h = Math.min(h || H, H);
  const roh = Buffer.from(M.HEAPU8.slice(bild[2], bild[2] + B * H * 2));
  const zeilen = Buffer.alloc(h * (b * 3 + 1));
  for (let y = 0; y < h; y++) {
    const q = (H - 1 - y) * B * 2, z = y * (b * 3 + 1);
    zeilen[z] = 0;
    for (let x = 0; x < b; x++) {
      const v = roh.readUInt16LE(q + x * 2);
      zeilen[z + 1 + x * 3] = ((v >> 11) & 31) * 255 / 31 | 0;
      zeilen[z + 2 + x * 3] = ((v >> 5) & 63) * 255 / 63 | 0;
      zeilen[z + 3 + x * 3] = (v & 31) * 255 / 31 | 0;
    }
  }
  const stueck = (k, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const kd = Buffer.concat([Buffer.from(k), d]);
    const c = Buffer.alloc(4); c.writeUInt32BE(zlib.crc32(kd) >>> 0); return Buffer.concat([l, kd, c]); };
  const kopf = Buffer.alloc(13); kopf.writeUInt32BE(b, 0); kopf.writeUInt32BE(h, 4); kopf[8] = 8; kopf[9] = 2;
  fs.mkdirSync(path.dirname(datei), { recursive: true });
  fs.writeFileSync(datei, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), stueck('IHDR', kopf),
    stueck('IDAT', zlib.deflateSync(zeilen)), stueck('IEND', Buffer.alloc(0))]));
}
function kopiere(von, nach) {
  M.FS.mkdirTree(nach);
  for (const f of fs.readdirSync(von, { withFileTypes: true })) {
    if (f.name.startsWith('.')) continue;
    if (f.isDirectory()) kopiere(path.join(von, f.name), nach + '/' + f.name);
    else M.FS.writeFile(nach + '/' + f.name, fs.readFileSync(path.join(von, f.name)));
  }
}
function sichere(dir, aus) {
  for (const n of M.FS.readdir(dir)) {
    if (n === '.' || n === '..') continue;
    const p = dir + '/' + n, st = M.FS.stat(p);
    if (M.FS.isDir(st.mode)) sichere(p, aus); else aus[p] = Buffer.from(M.FS.readFile(p)).toString('base64');
  }
  return aus;
}
(async () => {
  M = await make({ noInitialRun: true, print: (...v) => console.log(...v), printErr: (...v) => console.error(...v),
    updateCanvas: (...a) => { bild = a; }, onDebugEvent: () => setTimeout(() => M._resumeMacro(), 100) });
  const P = '/persist/' + RADIO;
  for (const d of ['scripts', 'models', 'screenshots', 'logs']) M.FS.mkdirTree(P + '/' + d);
  const abbild = plan.abbild || process.env.ETHOS_SIM_ABBILD;
  if (abbild) kopiere(abbild, P);
  if (plan.modell) { const alt = JSON.parse(fs.readFileSync(plan.modell, 'utf8'));
    for (const p in alt) if (/\/(models\/|radio\.bin|scripts\/[^/]+\/daten\/)/.test(p)) { M.FS.mkdirTree(path.dirname(p)); M.FS.writeFile(p, Buffer.from(alt[p], 'base64')); } }
  for (const [von, name] of plan.skripte || []) kopiere(von, P + '/scripts/' + name);
  for (const [datei, alt, neu] of plan.ersetze || []) {
    const p = P + '/' + datei, t = M.FS.readFile(p, { encoding: 'utf8' });
    if (!t.includes(alt)) { console.error('ERSETZE: Text nicht gefunden in', datei); process.exit(3); }
    M.FS.writeFile(p, t.replace(alt, () => neu));
  }
  for (const [datei, inhalt] of plan.dateien || []) { M.FS.mkdirTree(path.dirname(P + '/' + datei)); M.FS.writeFile(P + '/' + datei, inhalt); }
  try { M._main(0, 0); } catch (e) { if (e !== 'unwind') throw e; }
  M._start();
  for (const s of plan.schritte) setTimeout(() => {
    try {
      if (s.tipp) { M._onMouseDown(s.tipp[0], s.tipp[1]); setTimeout(() => M._onMouseUp(s.tipp[0], s.tipp[1]), 90); }
      if (s.halte) { M._onMouseDown(s.halte[0], s.halte[1]); setTimeout(() => M._onMouseUp(s.halte[0], s.halte[1]), s.halte[2]); }
      if (s.wisch) { const [x1, y1, x2, y2] = s.wisch; M._onMouseDown(x1, y1);
        for (let i = 1; i <= 10; i++) setTimeout(() => M._onMouseMove(x1 + (x2 - x1) * i / 10, y1 + (y2 - y1) * i / 10), 30 * i);
        setTimeout(() => M._onMouseUp(x2, y2), 350); }
      if (s.taste) M._onKeyEvent(...s.taste);
      if (s.makro) M.ccall('startMacro', null, ['string'], [s.makro]);
      if (s.bild && bild) { png(s.bild, ...(s.schnitt || [])); console.log('BILD', s.bild); }
      if (s.sichern) { fs.writeFileSync(s.sichern, JSON.stringify(sichere(P, {}))); console.log('GESICHERT', s.sichern); }
      if (s.ende) process.exit(0);
    } catch (e) { console.error('FEHLER', e); }
  }, s.t);
})().catch(e => { console.error(e); process.exit(1); });
