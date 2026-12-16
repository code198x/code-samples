// Play whole performances with scripted players and compare how the house does.
// node check.mjs <browser core folder> <full-house.sms> <full-house.sym>
import fs from 'node:fs'; import path from 'node:path'; import {pathToFileURL} from 'node:url';

const [core, romPath, symPath] = process.argv.slice(2).map(p => path.resolve(p));
const web = await import(pathToFileURL(path.join(core, 'emu198x_fleet_web.js')));
await web.default({module_or_path: fs.readFileSync(path.join(core, 'emu198x_fleet_web_bg.wasm'))});
const sym = Object.fromEntries([...fs.readFileSync(symPath, 'utf8').matchAll(/^(\w+) = \$([0-9A-F]+)/gm)].map(m => [m[1], parseInt(m[2], 16)]));

class Game {
  constructor(model) { this.f = new web.Fleet('sega-master-system', model); this.f.load('cartridge-1', fs.readFileSync(romPath)); this.f.boot(); this.held = new Set(); }
  step(n = 1) { while (n--) this.f.step(); }
  hold(...want) {
    for (const b of [...this.held]) if (!want.includes(b)) { this.f.button(b, false); this.held.delete(b); }
    for (const b of want) if (!this.held.has(b)) { this.f.button(b, true); this.held.add(b); }
  }
  tap(b) { this.f.button(b, true); this.step(3); this.f.button(b, false); this.step(3); }
  read(name, offset = 0, n = 1) { return this.f.readMemory(sym[name] + offset, n); }
  state() {
    const b = (n, o = 0) => this.read(n, o)[0];
    return {x: b('gx', 1), y: b('gy', 1), wall: b('fstate'), moon: b('fstate', 1), sword: b('fstate', 2), seats: this.read('seats', 0, 16).reduce((a, c) => a + c),
      light: b('lightc'), playing: b('playing'), hand: b('swst'), moonAt: b('mstate'), moonY: b('my'), fallen: b('walldn'), guy: b('actor', 4), saves: b('saves'), frame: b('frame')};
  }
  // steer towards a place; true when there
  go(x, y, ...extra) {
    const s = this.state(), d = [...extra];
    if (s.x < x - 3) d.push('right'); else if (s.x > x + 3) d.push('left');
    if (s.y < y - 3) d.push('down'); else if (s.y > y + 3) d.push('up');
    this.hold(...d); return Math.abs(s.x - x) < 6 && Math.abs(s.y - y) < 6;
  }
}
const cover = [[30, 90], [72, 28], [112, 113], [152, 28], [206, 92]];
const lit = (s, x, y) => Math.abs(Math.floor((x + 8) / 8) - s.light) <= [2, 3, 4, 5][Math.min(3, Math.floor(Math.max(0, y - 16) / 32))] + 2;
const players = {
  still: g => g.hold(),
  lurker: g => g.go(206, 92),
  rusher(g, s) { // fixes everything and never looks at the light
    if (s.hand === 1) { if (g.go(s.guy, 112, 'button1')) g.hold(); return; }
    if (s.wall === 1) return s.x < 46 && s.y >= 52 ? g.hold('button1') : g.go(28, 90);
    if (s.moon === 1 && s.moonAt === 2) return Math.abs(s.x - 112) < 14 && Math.abs(s.y - s.moonY - 8) < 16 ? g.hold('button1') : g.go(112, s.moonY + 8);
    if (s.sword === 1 && s.hand === 0) { if (g.go(222, 114)) g.hold('button1'); return; }
    g.hold();
  },
  sneak(g, s) { // goes from cover to cover while the light is elsewhere
    const hide = () => g.go(...cover.filter(c => !(c[0] === 30 && s.fallen)).sort((a, b) => Math.hypot(a[0] - s.x, a[1] - s.y) - Math.hypot(b[0] - s.x, b[1] - s.y))[0]);
    const go = (x, y) => lit(s, s.x + Math.sign(x - s.x) * 16, s.y) && !lit(s, s.x, s.y) && Math.abs(x - s.x) > 8 ? hide() : g.go(x, y);
    if (s.hand === 1) { if (lit(s, s.guy, 112)) return g.go(206, 92, 'button1'); if (g.go(s.guy, 112, 'button1')) g.hold(); return; }
    if (s.sword === 1 && s.hand === 0) { if (go(222, 114)) g.hold('button1'); return; }
    if (s.wall === 1) return s.x < 40 && s.y >= 56 ? g.hold('button1') : go(28, 90);
    if (s.moon === 1 && s.moonAt === 2) { if (lit(s, 112, s.moonY)) return hide(); return Math.abs(s.x - 112) < 14 && Math.abs(s.y - s.moonY - 8) < 18 ? g.hold('button1') : go(112, s.moonY + 8); }
    hide();
  },
};
let failed = false; const want = (ok, text) => { if (!ok) { failed = true; console.log('  FAILED:', text); } };
for (const model of ['sms1-ntsc', 'sms1-pal', 'sms2-ntsc', 'sms2-pal']) {
  const stayed = {};
  for (const [name, play] of Object.entries(players)) {
    const g = new Game(model); g.step(270); g.tap('button1'); g.step(270); g.tap('button1');
    let began = false, late = 0, last = g.state().frame, s;
    for (let i = 0; i < 9000; i++) {
      s = g.state(); if (s.playing) { began = true; play(g, s); } else if (began) break;
      g.step(); const f = g.state().frame; if (f === last) late++; last = f;
    }
    g.hold(); g.step(400); s = g.state(); stayed[name] = s.seats;
    console.log(model.padEnd(10), name.padEnd(7), 'stayed', String(s.seats).padStart(2), 'saves', s.saves, 'late frames', late);
    want(late === 0, 'the game missed a frame'); want(began, 'the curtain never rose');
  }
  want(stayed.still === 0, 'standing in the open should empty the house');
  want(stayed.sneak > stayed.lurker && stayed.lurker > stayed.rusher, 'sneaking should beat lurking, and lurking should beat rushing');
}
process.exitCode = failed ? 1 : 0;
