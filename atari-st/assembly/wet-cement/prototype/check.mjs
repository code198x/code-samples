// Play whole rounds with scripted players and compare how they do.
// node check.mjs <browser core folder>
import fs from 'node:fs'; import path from 'node:path'; import {execFile} from 'node:child_process'; import {fileURLToPath, pathToFileURL} from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url)), core = path.resolve(process.argv[2]), only = process.argv[3];
const ROUNDS = [0, 23, 61, 90, 137], [TITLE, PLAYING, OPENING, RESULT] = [0, 1, 2, 3], [READER, CHILD, BALL, DOG, PIGEON] = [1, 2, 3, 4, 5];
const LEFT = 48, TOP = 68, RIGHT = 272, BOTTOM = 180, PATCHES = 196, NEED = 90, V = 0x68000, sym = {};
{ let at = 0;
  for (const line of fs.readFileSync(path.join(here, 'cement.asm'), 'utf8').split('\n')) {
    if (/^ rsreset/.test(line)) at = 0;
    const m = line.match(/^(\w+) rs\.(\w) (\d+)/); if (m) { sym[m[1]] = at; at += m[3] * {b: 1, w: 2, l: 4}[m[2]]; }
  } }
const players = {                                     // `hand` is pixels a frame and `think` is frames: about as quick as a person
  'does nothing': {},
  'only turns people back': {shoo: true, hand: 5, think: 14},
  'only rubs out marks': {rub: true, hand: 5, think: 14},
  'does both': {shoo: true, rub: true, hand: 5, think: 14},
  'does both, but leaves late marks': {shoo: true, rub: true, early: true, hand: 5, think: 14},
  'does both, slowly': {shoo: true, rub: true, hand: 3.2, think: 26},
};

class Game {
  constructor(web, variant, firmware, disk) {
    this.f = new web.Fleet('atari-st', variant); this.f.firmware('atari-st-tos', fs.readFileSync(firmware)); if (disk) this.f.load('floppy-0', fs.readFileSync(disk));
    this.f.boot(); this.pressed = false;
  }
  step(n = 1) { while (n--) this.f.step(); }
  read(at, n) { const o = []; for (let i = 0; i < n; i += 256) o.push(...this.f.readMemory(at + i, Math.min(256, n - i))); return o; }
  words(at, n) { const b = this.read(at, n * 2); return Array.from({length: n}, (_, i) => (b[i * 2] << 8 | b[i * 2 + 1]) << 16 >> 16); }
  state() { const w = this.words(V, 64), s = {}; for (const k in sym) if (sym[k] < 128) s[k] = w[sym[k] >> 1]; return s; }
  everybody() { const w = this.words(V + sym.acts, 14 * 28); return Array.from({length: 14}, (_, i) => ({i, kind: w[i * 28], doing: w[i * 28 + 1], x: w[i * 28 + 5], y: w[i * 28 + 6], left: w[i * 28 + 9] === 1})).filter(a => a.kind); }
  patches() { const b = this.read(V + sym.wet, PATCHES * 2); return {wet: b.slice(0, PATCHES), marked: b.slice(PATCHES)}; }
  towards(x, y, speed) {                              // true once it's there
    const [hx, hy] = this.words(V + sym.rawx, 2), dx = Math.round(x - hx), dy = Math.round(y - hy), far = Math.hypot(dx, dy); if (far < 1) return true;
    const k = Math.min(1, speed / far); this.f.mouse_move(Math.round(dx * k) || 0, Math.round(dy * k) || 0); return false;
  }
  button(on) { if (this.pressed !== on) this.f.mouse_button('left', this.pressed = on); }
  start(wait) {                                       // rub out the footprints on the title screen
    this.step(50 + wait); for (let k = 0; k < 40 && this.state().mode === TITLE; k++) for (const x of [122, 176]) { this.button(true); for (let i = 0; i < 60 && !this.towards(x, 124, 4); i++) this.step(); }
    this.button(false); this.step(3);
  }
}

function play(g, how) {
  let job = null, thought = 0, carrying = false, floor = g.patches();
  for (let n = 0; n < 6000; n++) {
    const s = g.state(); if (s.mode !== PLAYING) break; if (!how.hand) { g.step(); continue; }
    const all = g.everybody(), child = all.find(a => a.kind === CHILD), onCement = a => a.x >= LEFT && a.x < RIGHT && a.y >= TOP && a.y < BOTTOM; if (n % 5 === 0) floor = g.patches();
    if (carrying) { if (g.towards(child && child.x >= 160 ? 298 : 22, s.hy, how.hand)) { g.button(false); carrying = false; } g.step(); continue; }   // the ball, to the child's side
    let want = null, urgency = 1e9; const ask = (u, what, a) => { if (u < urgency) { urgency = u; want = {what, a}; } };
    if (how.shoo) for (const a of all) {
      const before = a.left ? a.x - RIGHT : LEFT - a.x, across = a.left ? a.x - LEFT : RIGHT - a.x;
      if (a.kind === READER && a.doing === 0) { if (before > 0 && before < 60) ask(before, 'click', a); else if (before <= 0 && across > 130) ask(20, 'click', a); }
      if (a.kind === PIGEON && a.doing === 1 && onCement(a)) ask(60, 'click', a);
      if (a.kind === BALL && a.doing === 1 && onCement(a) && (!child || Math.abs(child.x - a.x) > 16)) ask(10, 'carry', a);
      if (a.kind === DOG && a.doing === 3) ask(5, 'lead', a);
      if (a.kind === DOG && a.doing === 2) ask(30, 'wait', a);
    }
    if (!want && how.rub && !(how.early && s.secs < 34)) {                        // the nearest mark that hasn't set, with nobody in front of it
      let near = 1e9; for (let i = 0; i < PATCHES; i++) if (floor.marked[i] && floor.wet[i]) {
        const x = LEFT + i % 14 * 16 + 8, y = TOP + (i / 14 | 0) * 8 + 4, far = Math.hypot(x - s.hx, y - s.hy);
        if (far < near && !all.some(a => Math.abs(a.x - x) < 20 && y < a.y && y > a.y - 48)) { near = far; want = {what: 'rub', x, y}; }
      }
    }
    const now = want && want.what + (want.a?.i ?? ''); if (now !== job) { job = now; thought = 0; g.button(false); }
    if (want && thought++ >= (want.what === 'rub' ? 4 : how.think)) {
      const {what, a} = want;
      if (what === 'click' && g.towards(Math.max(2, Math.min(317, a.x + (a.kind === READER ? a.left ? -3 : 3 : 0))), a.y - (a.kind === PIGEON ? 6 : 22), how.hand)) { g.button(true); g.step(3); g.button(false); g.step(2); job = null; continue; }
      if (what === 'carry' && g.towards(a.x, a.y - 6, how.hand)) { g.button(true); g.step(2); carrying = g.state().doing === 2; if (!carrying) g.button(false); continue; }
      if (what === 'lead') g.towards(a.x < 160 ? 8 : 312, 120, how.hand);
      if (what === 'rub') { const there = g.towards(want.x, want.y + 2, g.pressed ? 3 : how.hand), far = Math.hypot(want.x - s.hx, want.y - s.hy); if (there || far < 6) g.button(true); else if (far > 24) g.button(false); }
    }
    g.step();
  }
  g.button(false); for (let i = 0; i < 900 && g.state().mode !== RESULT; i++) g.step(); g.step(5);
  const s = g.state(); let stray = null;                // anything on the screen that isn't in the finished picture, and stays there
  for (let k = 0; k < 6; k++) {
    g.step(); const drawn = g.read(0x58000 + 2560, 29440), shown = g.read(0x60000 + 2560, 29440);
    const odd = new Set(drawn.flatMap((v, i) => { const x = (i % 160 >> 3) * 16, y = 16 + (i / 160 | 0); return v !== shown[i] && (x + 16 < s.hx - 11 || x > s.hx + 21 || y < s.hy - 17 || y > s.hy + 15) ? [i] : []; }));
    stray = stray ? new Set([...stray].filter(i => odd.has(i))) : odd;
  }
  return {perfect: s.perfect, stray: stray.size, late: s.late};
}

const web = await import(pathToFileURL(path.join(core, 'emu198x_fleet_web.js'))); await web.default({module_or_path: fs.readFileSync(path.join(core, 'emu198x_fleet_web_bg.wasm'))});
if (only) {
  console.log(JSON.stringify(ROUNDS.map(wait => { const g = new Game(web, '520st-pal', path.join(here, 'build/cement.rom')); g.start(wait); return play(g, players[only]); }))); process.exit(0);
}
const results = Object.fromEntries(await Promise.all(Object.keys(players).map(name => new Promise((ok, no) => execFile(process.execPath, [fileURLToPath(import.meta.url), core, name], (e, out) => e ? no(e) : ok([name, JSON.parse(out)]))))));
for (const [name, r] of Object.entries(results)) console.log(name.padEnd(33), 'perfect at the end:', r.map(x => `${x.perfect}%`).join(' '));
const best = name => Math.max(...results[name].map(r => r.perfect)), every = Object.values(results).flat();
const tests = {
  [`doing nothing, or only one of the two jobs, never reaches ${NEED}%`]: ['does nothing', 'only turns people back', 'only rubs out marks'].every(n => best(n) < NEED),
  [`doing both can reach ${NEED}%`]: best('does both') >= NEED,
  'being slow still gives you a chance': best('does both, slowly') >= NEED,
  'nothing is left on the screen that shouldn\'t be': every.every(r => r.stray === 0),
};
const etos = process.env.EMUTOS;                      // the real disk needs a system ROM: EmuTOS is free
if (etos) for (const model of ['520st-pal', '520st-ntsc', '1040st-pal', '1040st-ntsc']) {
  const g = new Game(web, model, etos, path.join(here, 'build/cement.st')); g.step(900); const s = g.state(); g.start(0);
  tests[`the disk starts on a ${model}, and rubbing out the footprints begins the game`] = s.mode === TITLE && s.spoilt > 0 && g.state().mode === PLAYING;
} else console.log('set EMUTOS to an EmuTOS image to test the disk as well');
for (const [what, ok] of Object.entries(tests)) console.log(ok ? 'ok  ' : 'FAIL', what);
console.log('frames missed in a round, at most:', Math.max(...every.map(r => r.late)));
process.exit(Object.values(tests).every(Boolean) ? 0 : 1);
