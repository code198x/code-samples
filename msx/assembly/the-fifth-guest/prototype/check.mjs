// Play whole visits with scripted players and compare how they do, on both trips.
// node check.mjs <browser core folder> <MSX1 BIOS> <the-fifth-guest.rom> <the-fifth-guest.sym> [model]
import fs from 'node:fs'; import path from 'node:path'; import {pathToFileURL} from 'node:url';

const [core, bios, romPath, symPath] = process.argv.slice(2, 6).map(p => path.resolve(p)), model = process.argv[6] ?? 'toshiba-hx-10';
const web = await import(pathToFileURL(path.join(core, 'emu198x_fleet_web.js')));
await web.default({module_or_path: fs.readFileSync(path.join(core, 'emu198x_fleet_web_bg.wasm'))});
const sym = Object.fromEntries([...fs.readFileSync(symPath, 'utf8').matchAll(/^(\w+) = \$([0-9A-F]+)/gm)].map(m => [m[1], parseInt(m[2], 16)]));
const PLAY = 1, WON = 3, OUT = 4, BELLS = [88, 128, 168];

class Game {
  // up on the title starts at the second trip
  constructor(wait, start = 'space') {
    this.f = new web.Fleet('msx', model); this.f.firmware('msx1-bios', fs.readFileSync(bios)); this.f.load('cartridge-1', fs.readFileSync(romPath));
    this.f.boot(); this.held = new Set(); this.memo = {}; this.presses = 0;
    this.step(wait); this.f.key(start, true); this.step(3); this.f.key(start, false);
  }
  step(n = 1) { while (n--) this.f.step(); }
  hold(...want) {
    for (const k of [...this.held]) if (!want.includes(k)) { this.f.key(k, false); this.held.delete(k); }
    for (const k of want) if (!this.held.has(k)) { this.f.key(k, true); this.held.add(k); }
  }
  byte(name, offset = 0) { return this.f.readMemory(sym[name] + offset, 1)[0]; }
  person(n) { const b = this.f.readMemory(sym.ents + n * 16, 16); return {floor: b[0], x: b[2], left: b[3] === 1, stairs: b[4] === 1, jump: b[11]}; }
  state() {
    return {mode: this.byte('mode'), trip: this.byte('trip'), cake: this.byte('cake'), hidden: this.byte('hidden'), chase: this.byte('hmood') === 1, tries: this.byte('tries'),
      time: this.byte('mins') * 60 + this.byte('secs'), late: this.byte('late'), ringing: this.byte('bellt'), you: this.person(7), host: this.person(0)};
  }
  // Is everyone else the display is asked to draw on your line really there?
  othersOnYourLine() { const o = this.f.readMemory(sym.oam, 128); return [0, 1, 2, 3, 4, 5, 6].filter(n => o[n * 8] === o[7 * 8]).length; }
  walk(s, x) { if (s.you.x < x - 2) this.hold('right'); else if (s.you.x > x + 2) this.hold('left'); else { this.hold(); return true; } return false; }
  use() { this.hold(...(++this.presses % 6 < 3 ? ['up'] : [])); }
  onward(s) { const [x, use] = next(s); if (this.walk(s, x) && use) this.use(); }
}
// the next place on the way to the cake or the present, or out with it
const next = s => s.cake ? [[12, true], [228, true], [6, false]][s.you.floor] : [[200, true], [12, true], [228, true]][s.you.floor];
const players = {
  'stands still': g => g.hold(),
  'rushes': (g, s) => g.onward(s),
  // rings every bell, waits for a crowd, then goes
  'rings and waits'(g, s) {
    const m = g.memo, here = s.you.floor + ':' + s.cake;
    if (m.here !== here) Object.assign(m, {here, rung: false, waited: 0});
    if (s.hidden || m.rung && ++m.waited > 500) return g.onward(s);
    if (m.rung) return g.hold();
    if (g.walk(s, BELLS[s.you.floor])) { g.use(); m.rung = s.ringing > 90; }
  },
  // watches the host: goes when hidden, or when he's elsewhere or facing away; rings to draw him off the door
  'watches the host'(g, s) {
    const {you, host} = s, [x, use] = next(s), same = host.floor === you.floor && !host.stairs;
    const beyond = you.floor === 1 ? (x === 12 ? 0 : 2) : 1;
    const near = host.stairs || host.floor === beyond && Math.abs(host.x - x) < 110;
    if (use && x !== 200 && near && Math.abs(you.x - x) < 12 && (s.hidden || host.floor !== you.floor)) return g.hold();
    if (s.cake && you.floor === 2 && !s.hidden) { // he's on the door: ring, step back upstairs, come down to a crowd
      if (!s.ringing && (!same || Math.abs(you.x - host.x) > 122)) return g.walk(s, 168) && g.use();
      return g.walk(s, 228) && g.use();
    }
    if (s.hidden || !same || (host.x < you.x) === host.left && !s.chase) return g.onward(s);
    if (Math.abs(you.x - BELLS[you.floor]) < 14 && !s.ringing) return g.use();
    const exits = [[12], [12, 228], [228]][you.floor].sort((a, b) => Math.abs(a - you.x) - Math.abs(b - you.x));
    return g.walk(s, exits[0]) && g.use();
  },
};
// as above, without the bells
const careful = (g, s) => {
  const {you, host} = s, [x, use] = next(s), same = host.floor === you.floor && !host.stairs;
  const beyond = you.floor === 1 ? (x === 12 ? 0 : 2) : 1;
  const near = host.stairs || host.floor === beyond && Math.abs(host.x - x) < 110;
  if (use && x !== 200 && near && Math.abs(you.x - x) < 12 && (s.hidden || host.floor !== you.floor)) return g.hold();
  if (s.hidden || !same || (host.x < you.x) === host.left && !s.chase) return g.onward(s);
  const exits = [[12], [12, 228], [228]][you.floor].sort((a, b) => Math.abs(a - you.x) - Math.abs(b - you.x));
  return g.walk(s, exits[0]) && g.use();
};
// the second trip: what worked before, and what the changed host asks for
const second = {
  'rushes': players.rushes,
  'plays as on the first trip': players['watches the host'],
  'never rings': careful,
  // with the present: ring the top bell, wait at the far end, then slip down while he's busy up there
  'rings and slips away'(g, s) {
    const {you, host} = s, m = g.memo;
    if (!s.cake) { m.rang = false; return careful(g, s); }
    if (you.floor === 0 && !you.stairs) {
      if (!m.rang) { if (g.walk(s, BELLS[0])) { g.use(); if (s.ringing > 90) m.rang = true; } return; }
      if (host.floor === 0 && !host.stairs && s.hidden) return g.onward(s);
      return g.walk(s, 228);
    }
    return careful(g, s);
  },
};
let wrong = 0, hidden = 0, late = 0; const wins = {};
for (const [trip, list, start, prize] of [[0, players, 'space', 'cake'], [1, second, 'up', 'present']]) {
 console.log(trip ? '\nSecond trip, for the present:' : 'First trip, for the cake:');
 for (const [name, play] of Object.entries(list)) {
  const results = [], key = trip + ':' + name; wins[key] = 0;
  for (let visit = 0; visit < 8; visit++) {
    const g = new Game(150 + visit * 37, start); let s = g.state();
    if (s.trip !== trip) throw new Error(`expected trip ${trip + 1}`);
    for (let i = 0; i < 9000; i++) {
      s = g.state(); if (s.mode === WON || s.mode === OUT) break;
      if (s.mode === PLAY) play(g, s); else g.hold();
      g.step();
      // only once this frame's sprites are drawn: a step can end partway through the game's frame
      const now = g.state(); if (now.mode === PLAY && now.hidden && g.byte('drawn') === g.byte('tick')) { hidden++; if (g.othersOnYourLine() < 4) wrong++; }
    }
    late = Math.max(late, s.late); if (s.mode === WON) wins[key]++;
    results.push(s.mode === WON ? `out with the ${prize} in ${s.time}s` : s.mode === OUT ? `thrown out in ${s.time}s` : 'still there');
  }
  console.log(`${name}: ${wins[key]} of 8\n  ${results.join(', ')}`);
 }
}
console.log(`${model}: hidden for ${hidden} frames, ${wrong} of them without four others on the line; at most ${late} late frame(s) in a visit`);
if (wrong || wins['0:stands still'] || wins['0:rushes'] > 3 || wins['0:watches the host'] < 6 ||
    wins['1:rushes'] > 1 || wins['1:plays as on the first trip'] > 3 || wins['1:rings and slips away'] < 6) { console.error('The balance or the hiding rule has changed.'); process.exit(1); }
