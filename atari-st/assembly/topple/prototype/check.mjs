// Play whole rounds with scripted players and compare how they do.
// node check.mjs <browser core folder>
import fs from 'node:fs'; import path from 'node:path'; import os from 'node:os'; import {execFile} from 'node:child_process'; import {fileURLToPath, pathToFileURL} from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url)), core = path.resolve(process.argv[2]), only = process.argv[3];
const ROUNDS = [0, 23, 61, 90, 137], TITLE = 0, BUILDING = 1, RESULT = 3, WARNING = 3, HELD = 5, STANDING = 1;
const HAND = 5, LAYING = 1.7, THINKING = 14;        // pixels a frame, pixels a frame, frames: about as quick as a person
const V = 0x68000, sym = {};
{ let at = 0;
  for (const line of fs.readFileSync(path.join(here, 'topple.asm'), 'utf8').split('\n')) {
    if (/^ rsreset/.test(line)) at = 0;
    const m = line.match(/^(\w+) rs\.(\w) (\d+)/); if (m) { sym[m[1]] = at; at += m[3] * {b: 1, w: 2, l: 4}[m[2]]; }
  } }

// Where each player means to put their dominoes: one every eight steps along a rounded path.
function route(...p) {
  for (let i = 0; i < 3; i++) p = [p[0], ...p.slice(1).flatMap((b, k) => [.25, .75].map(t => p[k].map((v, j) => v + (b[j] - v) * t))), p.at(-1)];
  const out = [p[0]];
  for (let k = 1; k < p.length; k++) for (let t = 0; t <= 1; t += .004) {
    const q = p[k - 1].map((v, j) => v + (p[k][j] - v) * t), l = out.at(-1); if (Math.hypot(q[0] - l[0], (q[1] - l[1]) / .75) >= 8) out.push(q);
  }
  return out.map(q => q.map(Math.round));
}
const SHORT = route([24, 66], [60, 70], [281, 182]), LONG = route([24, 66], [228, 66], [228, 108], [104, 108], [104, 146], [160, 152], [281, 182]);
const players = {
  'does nothing': null,
  'takes the short way': {route: SHORT},
  'leaves no gaps': {route: LONG},
  'leaves no gaps, moves the cat': {route: LONG, cat: true},
  'leaves gaps': {route: LONG, gaps: true},
  'leaves gaps, moves the cat': {route: LONG, gaps: true, cat: true},
};

class Game {
  constructor(web, variant, firmware, disk) {
    this.f = new web.Fleet('atari-st', variant); this.f.firmware('atari-st-tos', fs.readFileSync(firmware)); if (disk) this.f.load('floppy-0', fs.readFileSync(disk));
    this.f.boot(); this.pressed = false;
  }
  step(n = 1) { while (n--) this.f.step(); }
  read(at, n) { const o = []; for (let i = 0; i < n; i += 256) o.push(...this.f.readMemory(V + at + i, Math.min(256, n - i))); return o; }
  state() { const b = this.read(0, 256), s = {}; for (const k in sym) if (sym[k] < 254) s[k] = (b[sym[k]] << 8 | b[sym[k] + 1]) << 16 >> 16; return s; }
  dominoes() { const b = this.read(sym.doms, 2020), w = i => b[i] << 8 | b[i + 1]; return Array.from({length: 101}, (_, i) => ({x: w(i * 20), y: w(i * 20 + 2), up: b[i * 20 + 13] === STANDING})); }
  towards(s, [x, y], speed) {                         // true once it's there
    const dx = Math.round(x - s.rawx), dy = Math.round(y - s.rawy), far = Math.hypot(dx, dy); if (far < 1) return true;
    const k = Math.min(1, speed / far); this.f.mouse_move(Math.round(dx * k) || 0, Math.round(dy * k) || 0); return false;
  }
  button(on) { if (this.pressed !== on) this.f.mouse_button('left', this.pressed = on); }
  start(wait) {                                       // watch the title run, then begin
    this.step(60 + wait); for (let i = 0; i < 200 && !this.towards(this.state(), [24, 60], 12); i++) this.step();
    this.step(2); this.button(true); this.step(4); this.button(false); for (let i = 0; i < 900 && this.state().mode !== BUILDING; i++) this.step();
  }
}

function play(g, how) {
  const at = how?.route, gap = i => how.gaps && i > 6 && i < at.length - 2 && i % 10 < 2;
  let plan = '', next = -1, closing = false, stuck = 0, thought = 0, noticed = 0, lost = 0, was = g.state(), floor = g.dominoes();
  for (let n = 0; n < 5600; n++) {
    const s = g.state(); if (s.mode !== BUILDING) break; if (s.down > was.down) lost += s.down - was.down; was = s;
    if (!how) { g.step(); continue; }
    const let_go = () => { g.button(false); plan = ''; next = -1; };
    if (how.cat) {                                    // a raised paw means trouble: pick it up and carry it off
      if (plan === 'carry') { if (s.cst !== HELD || g.towards(s, [290, 120], HAND) || s.ct < 15) let_go(); g.step(); continue; }
      const trouble = s.cst === WARNING; if (trouble && plan !== 'grab' && noticed++ > THINKING) { let_go(); plan = 'grab'; noticed = 0; } else if (!trouble) noticed = 0;
      if (plan === 'grab' && !trouble && s.cst !== 1) plan = '';
      if (plan === 'grab') { if (g.towards(s, [s.cx, s.cy - 14], HAND)) { g.button(true); g.step(2); if (g.state().cst === HELD) plan = 'carry'; else let_go(); } g.step(); continue; }
    }
    if (n % 3 === 0) floor = g.dominoes();
    const up = at.map(p => floor.some(d => d.up && Math.abs(d.x - p[0]) < 6 && Math.abs(d.y - p[1]) < 5)), holes = up.flatMap((u, i) => u || !i ? [] : [i]);
    if (holes.length > 24) closing = false;
    const under = p => s.cst !== HELD && Math.abs(p[0] - s.cx) < 20 && p[1] > s.cy - 37 && p[1] < s.cy + 7, free = i => !under(at[i]) && !under(at[i - 1]);
    if (holes.length && !holes.some(i => !gap(i))) closing = true;
    let hole = next >= 0 ? holes.find(i => closing || !gap(i)) : holes.find(i => (closing || !gap(i)) && free(i));
    if (hole === undefined && holes.length) {         // the cat's sitting on the only places left
      g.button(false); next = -1; if (how.cat && s.cst === 1) plan = 'grab'; g.step(); continue;
    }
    if (hole === undefined) {                         // all there: push the first one
      if (plan !== 'push') { let_go(); plan = 'push'; }
      if (g.towards(s, [24, 60], HAND) && !s.falling && !s.down) { g.button(true); g.step(3); let_go(); g.step(3); } g.step(); continue;
    }
    if (plan === 'push') plan = '';
    if (s.carried === 0 || plan === 'fetch') { g.button(false); next = -1; plan = 'fetch'; g.towards(s, [30, 180], HAND); g.step(); if (s.carried >= 12 || s.carried && s.standing + s.carried >= 100) plan = ''; continue; }
    if (next < 0) {                                   // start from the one before the hole
      const p = up[hole - 1] ? at[hole - 1] : at[hole]; g.button(false);
      if (g.towards(s, p, HAND) && thought++ >= THINKING) { g.button(true); next = hole; thought = 0; } g.step(); stuck = 0; continue;
    }
    if (s.drawing !== 1 && s.drawing !== 3 && stuck++ > 6) { let_go(); g.step(); continue; }
    if (up[next]) { next++; stuck = 0; if (next >= at.length || gap(next) && !closing || up[next]) { let_go(); g.step(2); continue; } }
    const a = at[next - 1], p = at[next]; g.towards(s, [2 * p[0] - a[0], 2 * p[1] - a[1]], LAYING); g.step(); if (stuck++ > 50) { let_go(); g.step(2); }
  }
  for (let i = 0; i < 1200 && g.state().mode !== RESULT; i++) g.step();
  const s = g.state(); return {fell: s.count, rang: s.rang === 1, won: s.rang === 1 && s.count > 60, lost, late: s.late};
}

const web = await import(pathToFileURL(path.join(core, 'emu198x_fleet_web.js'))); await web.default({module_or_path: fs.readFileSync(path.join(core, 'emu198x_fleet_web_bg.wasm'))});
if (only) {
  console.log(JSON.stringify(ROUNDS.map(wait => { const g = new Game(web, '520st-pal', path.join(here, 'build/topple.rom')); g.start(wait); return play(g, players[only]); }))); process.exit(0);
}
const results = Object.fromEntries(await Promise.all(Object.keys(players).map(name => new Promise((ok, no) => execFile(process.execPath, [fileURLToPath(import.meta.url), core, name], (e, out) => e ? no(e) : ok([name, JSON.parse(out)]))))));
const total = (name, what) => results[name].reduce((t, r) => t + +r[what], 0);
for (const [name, r] of Object.entries(results)) console.log(name.padEnd(30), `beat the record ${total(name, 'won')} of ${r.length}`, '| dominoes lost', r.map(x => x.lost).join(' '), '| final run', r.map(x => x.fell + (x.rang ? '' : '*')).join(' '));
console.log('* never reached the bell');
const tests = {
  'doing nothing or taking the short way never beats the record': total('does nothing', 'won') + total('takes the short way', 'won') === 0,
  'the record can be beaten': total('leaves gaps', 'won') + total('leaves gaps, moves the cat', 'won') > 0,
  'leaving gaps wins more often': total('leaves gaps', 'won') + total('leaves gaps, moves the cat', 'won') > total('leaves no gaps', 'won') + total('leaves no gaps, moves the cat', 'won'),
  'gaps save dominoes': total('leaves gaps', 'lost') + total('leaves gaps, moves the cat', 'lost') < total('leaves no gaps', 'lost') + total('leaves no gaps, moves the cat', 'lost'),
};
const etos = process.env.EMUTOS;                      // the real disk needs a system ROM: EmuTOS is free
if (etos) for (const model of ['520st-pal', '520st-ntsc', '1040st-pal', '1040st-ntsc']) {
  const g = new Game(web, model, etos, path.join(here, 'build/topple.st')); g.step(900); const s = g.state(); g.start(0); const t = g.state();
  tests[`the disk starts on a ${model}, and the title run rings the bell`] = s.mode === TITLE && s.standing === 88 && t.mode === BUILDING;
} else console.log('set EMUTOS to an EmuTOS image to test the disk as well');
for (const [what, ok] of Object.entries(tests)) console.log(ok ? 'ok  ' : 'FAIL', what);
console.log('frames missed in a round, at most:', Math.max(...Object.values(results).flat().map(r => r.late)));
process.exit(Object.values(tests).every(Boolean) ? 0 : 1);
