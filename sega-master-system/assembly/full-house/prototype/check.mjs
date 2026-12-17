// Play whole performances with scripted players and compare how full the house ends up.
// node check.mjs <browser core folder> <full-house.sms> <full-house.sym>
import fs from 'node:fs'; import path from 'node:path'; import {pathToFileURL} from 'node:url';

const [core, romPath, symPath] = process.argv.slice(2).map(p => path.resolve(p));
const web = await import(pathToFileURL(path.join(core, 'emu198x_fleet_web.js')));
await web.default({module_or_path: fs.readFileSync(path.join(core, 'emu198x_fleet_web_bg.wasm'))});
const sym = Object.fromEntries([...fs.readFileSync(symPath, 'utf8').matchAll(/^(\w+) = \$([0-9A-F]+)/gm)].map(m => [m[1], parseInt(m[2], 16)]));

class Game {
  constructor(model) { this.f = new web.Fleet('sega-master-system', model); this.f.load('cartridge-1', fs.readFileSync(romPath)); this.f.boot(); this.held = new Set(); this.ticks = 0; }
  step(n = 1) { while (n--) this.f.step(); }
  hold(...want) {
    for (const b of [...this.held]) if (!want.includes(b)) { this.f.button(b, false); this.held.delete(b); }
    for (const b of want) if (!this.held.has(b)) { this.f.button(b, true); this.held.add(b); }
  }
  tap(b) { this.f.button(b, true); this.step(3); this.f.button(b, false); this.step(3); }
  state() {
    const b = (n, o = 0) => this.f.readMemory(sym[n] + o, 1)[0];
    return {x: b('gx', 1), y: b('gy', 1), cue: b('cueon'), spot: b('cuecol') * 8 - 4, doubt: b('doubt'), seen: b('vis'), playing: b('playing'), frame: b('frame'),
      booing: b('boot'), boos: b('boon'), seats: this.f.readMemory(sym.seats, 16).filter(s => s === 1).length};
  }
  go(x, y, ...extra) { // steer towards a place
    const s = this.state(), d = [...extra];
    if (s.x < x - 3) d.push('right'); else if (s.x > x + 3) d.push('left');
    if (s.y < y - 3) d.push('down'); else if (s.y > y + 3) d.push('up');
    this.hold(...d);
  }
  hide(s) { // behind whatever is nearest the next cue
    const x = s.spot > 0 ? s.spot : s.x;
    this.go(...[[72, 28], [152, 28], [206, 92], [24, 96]].sort((a, b) => Math.hypot(a[0] - x, a[1] - s.y) - Math.hypot(b[0] - x, b[1] - s.y))[0]);
  }
  think(s, every) { if (this.ticks++ % every === 0 || !this.mind) { this.mind = {...s}; return true; } return false; }
}
const FLOOR = 124;
const players = {
  still: g => g.hold(),
  hidden: g => g.go(206, 92),
  boots: (g, s) => s.cue ? g.go(s.spot, FLOOR, 'button1') : g.hide(s),
  showoff: (g, s) => s.cue ? g.go(s.spot, 44) : g.hide(s),
  beginner(g, s) { // notices late, hides late, and forgets the boots half the time
    if (g.think(s, 50)) {
      if (s.doubt >= 110) { if (!g.down) g.remembered = !g.remembered; g.down = g.remembered; } else if (s.doubt < 50) g.down = false;
    }
    const m = g.mind; if (!m.cue) return g.hide({...s, spot: m.spot});
    const x = m.spot + (g.ticks % 200 < 100 ? 10 : -10); g.down ? g.go(x, FLOOR, 'button1') : g.go(x, 40);
  },
  slow(g, s) { // knows the rules, but changes its mind twice a second
    g.think(s, 30); const m = g.mind; if (!m.cue) return g.hide({...s, spot: m.spot});
    if (m.doubt >= 90) g.down = true; if (m.doubt < 40) g.down = false;
    g.down ? g.go(m.spot, FLOOR, 'button1') : g.go(m.spot, 70);
  },
  good(g, s) { // one boo, then up and down with the house's nerves
    if (!s.cue) { g.down = false; return g.hide(s); }
    if (s.doubt >= 112) g.down = true; if (s.doubt < 30) g.down = false;
    if (g.down) return g.go(s.spot, FLOOR, 'button1');
    const boo = !s.boos && s.seen && s.y > 52 && !s.booing && s.frame % 8 < 4;
    g.go(s.spot, s.boos ? 44 : 64, ...(boo ? ['button2'] : []));
  },
};
let failed = false; const want = (ok, text) => { if (!ok) { failed = true; console.log('  FAILED:', text); } };
for (const model of ['sms1-ntsc', 'sms1-pal', 'sms2-ntsc', 'sms2-pal']) {
  const seats = {};
  for (const [name, play] of Object.entries(players)) {
    if (model !== 'sms1-ntsc' && !['still', 'boots', 'beginner', 'good'].includes(name)) continue;
    const g = new Game(model); g.step(270); for (let i = 0; i < 3; i++) { g.tap('button1'); g.step(240); }
    let began = false, late = 0, last = g.state().frame, s;
    for (let i = 0; i < 9000; i++) {
      s = g.state(); if (s.playing) { began = true; play(g, s); } else if (began) break;
      g.step(); const f = g.state().frame; if (f === last) late++; last = f;
    }
    g.hold(); g.step(700); seats[name] = g.state().seats;
    console.log(model.padEnd(10), name.padEnd(9), 'seats filled', String(seats[name]).padStart(2), 'late frames', late);
    want(late === 0, 'the game missed a frame'); want(began, 'the curtain never rose');
  }
  want(seats.still === 0, 'never turning up should empty the house');
  want(seats.boots === 8, 'staying in boots should keep the house exactly as it was');
  want(seats.good === 16, 'playing well should fill the house');
  want(seats.beginner > seats.boots && seats.beginner < seats.good, 'a beginner should do better than playing safe, with room to improve');
  if (model === 'sms1-ntsc') {
    want(seats.hidden === 0, 'hiding throughout should empty the house');
    want(seats.showoff < seats.boots, 'flying without a break should lose people');
    want(seats.slow > seats.boots && seats.slow < seats.good, 'slow play should land between safe and good');
  }
}
process.exitCode = failed ? 1 : 0;
