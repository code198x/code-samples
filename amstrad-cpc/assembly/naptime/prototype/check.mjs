// Mind the baby with scripted babysitters and compare how they do.
// node check.mjs <browser core folder> <naptime.rom> <naptime.sym>
import fs from 'node:fs'; import path from 'node:path'; import {pathToFileURL} from 'node:url';

const [core, romPath, symPath] = process.argv.slice(2, 5).map(p => path.resolve(p));
const web = await import(pathToFileURL(path.join(core, 'emu198x_fleet_web.js')));
await web.default({module_or_path: fs.readFileSync(path.join(core, 'emu198x_fleet_web_bg.wasm'))});
const sym = Object.fromEntries([...fs.readFileSync(symPath, 'utf8').matchAll(/^(\w+) = \$([0-9A-F]+)/gm)].map(m => [m[1], parseInt(m[2], 16)]));
const OVER = 2, WATCHING = 0, ARM_UP = 1, CRYING = 4, SLEEPY = 158, PARK = 120;
const NAMES = ['mode', 'tx', 'tgone', 'bx', 'state', 'att', 'tired', 'rest', 'minutes', 'endok', 'late', 'pay'];

class Game {
  constructor(wait) {
    this.f = new web.Fleet('amstrad-cpc', 'amstrad-cpc464'); this.f.firmware('amstrad-cpc464-firmware', fs.readFileSync(romPath)); this.f.boot();
    this.held = new Set(); this.n = 0; this.memo = {}; this.step(60 + wait); this.hold('space'); this.step(3); this.hold(); this.step(2);
  }
  step(n = 1) { while (n--) this.f.step(); }
  hold(...want) {
    for (const k of [...this.held]) if (!want.includes(k)) { this.f.key(k, false); this.held.delete(k); }
    for (const k of want) if (k && !this.held.has(k)) { this.f.key(k, true); this.held.add(k); }
  }
  state() {
    const b = this.f.readMemory(sym.vars, 64), s = Object.fromEntries(NAMES.map(n => [n, b[sym[n] - sym.vars]]));
    s.buildings = [0, 1, 2, 3].map(i => b[sym.bst - sym.vars + i]); return s;
  }
  ring(s) { return s.att < 100 && this.n % 12 < 3 ? 'space' : ''; }
}
const towards = (s, x) => Math.abs(s.tx - x) < 2 ? '' : s.tx < x ? 'right' : 'left', way = d => d > 0 ? 'right' : 'left';
const empty = x => x < 3 || x > 21 && x < 29 || x > 47 && x < 55 || x > 73 && x < 81 || x > 99;     // no building here
// Stays ahead of the baby, rings before it's bored, and swaps sides only when the arm will land somewhere empty.
function mind(g, s, sleepy) {
  const m = g.memo, ring = g.ring(s), home = s.tired >= sleepy;
  if (home) m.dir = 1; else { m.dir ??= 1; if (s.bx >= 116) m.dir = -1; if (s.bx <= 44) m.dir = 1; }
  const dir = m.dir, d = s.tx - s.bx;
  if (s.tgone) return g.hold();
  if (home && s.bx >= PARK) {                  // up and down the flower bed until it drops
    m.side ??= 1; if (s.bx >= 132) m.side = -1; if (s.bx <= 122) m.side = 1;
    if (s.state === ARM_UP || m.over > 0) { m.over = s.state === ARM_UP ? 20 : m.over - 1; return g.hold(way(m.side), ring); }
    return g.hold(towards(s, m.side > 0 ? 146 : s.bx - 19), ring);
  }
  if (m.cross) { if (d * dir > 24 || g.n - m.cross > 90) m.cross = 0; else return g.hold(way(dir), ring); }
  if (d * dir < 0) {
    if (s.state === WATCHING && (s.rest > 25 || empty(s.bx - dir * 16) && Math.abs(d) < 22)) { m.cross = g.n; return g.hold(way(dir)); }
    return g.hold(Math.abs(d) < 19 ? way(-dir) : towards(s, s.bx - dir * 20), ring);
  }
  g.hold(towards(s, Math.max(13, Math.min(146, s.bx + dir * 30))), ring);
}
const sitters = {
  'does nothing': g => g.hold(),
  'only rings the bell': g => g.hold(g.n % 50 < 3 ? 'space' : ''),
  'races up and down'(g, s) { const m = g.memo; m.d ??= 1; if (s.tx >= 144) m.d = -1; if (s.tx <= 16) m.d = 1; g.hold(way(m.d), g.n % 90 < 3 ? 'space' : ''); },
  'smashes everything'(g, s) {                // parks in front of each building until it's rubble
    const n = s.buildings.findIndex(b => b < 2);
    g.hold(towards(s, [12, 38, 64, 90][n] ?? 90), g.n % 40 < 3 ? 'space' : '');
  },
  'feeds it trams in the park'(g, s) {
    if (s.tgone) return g.hold();
    if (s.bx < PARK) return g.hold(s.state ? 'right' : towards(s, Math.min(146, s.bx + 30)), g.ring(s));
    g.hold(s.rest || s.state ? '' : towards(s, s.bx + (g.n % 60 < 30 ? 10 : -10)), g.ring(s));
  },
  'walks it only in the park': (g, s) => mind(g, s, 0),
  'careful': (g, s) => mind(g, s, SLEEPY),
};
const results = {};
for (const [name, sitter] of Object.entries(sitters)) {
  results[name] = [0, 17, 40, 71].map(wait => {
    const g = new Game(wait); let s = g.state(), cries = 0;
    for (; g.n < 6200 && s.mode !== OVER; g.n++) { sitter(g, s); const was = s; g.step(); s = g.state(); if (s.state === CRYING && was.state !== CRYING) cries++; }
    return {nap: s.endok === 1, awake: s.tired < 200, whole: s.buildings.filter(b => b === 0).length, cries, late: s.late, pay: s.pay, fair: s.pay === (s.endok ? 8 - s.buildings.reduce((a, b) => a + b) : 0), time: `${3 + Math.floor(s.minutes / 60)}:${String(s.minutes % 60).padStart(2, '0')}`};
  });
  console.log(name.padEnd(27), results[name].map(r => `${r.nap ? 'nap in the park' : r.awake ? 'still awake' : 'asleep in town'} ${r.time}, ${r.whole}/4 whole, pay ${r.pay}`).join(' | '));
}
const naps = n => results[n].filter(r => r.nap).length;
const tests = {
  'nobody careless gets a nap in the park': Object.keys(sitters).filter(n => n !== 'careful').every(n => naps(n) === 0),
  'a careful sitter always does': naps('careful') === 4,
  'a careful sitter can save every building': results.careful.some(r => r.whole === 4),
  'no nap in the park, no pay': Object.values(results).flat().every(r => r.fair),
  'smashing everything ends it early with no pay': results['smashes everything'].every(r => r.pay === 0 && r.time < '6:00'),
};
for (const [what, ok] of Object.entries(tests)) console.log(ok ? 'ok  ' : 'FAIL', what);
console.log('frames missed in an afternoon, at most:', Math.max(...Object.values(results).flat().map(r => r.late)));
process.exit(Object.values(tests).every(Boolean) ? 0 : 1);
