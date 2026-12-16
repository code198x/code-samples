// Play whole teas with scripted players and compare how they do.
// node check.mjs <browser core folder> <start.prg> <the-last-biscuit.prg> <the-last-biscuit.sym> [model]
import fs from 'node:fs'; import path from 'node:path'; import {pathToFileURL} from 'node:url';

const [core, start, gamePath, symPath] = process.argv.slice(2, 6).map(p => path.resolve(p)), model = process.argv[6] ?? 'commodore-vic-20-pal';
const web = await import(pathToFileURL(path.join(core, 'emu198x_fleet_web.js')));
await web.default({module_or_path: fs.readFileSync(path.join(core, 'emu198x_fleet_web_bg.wasm'))});
const sym = Object.fromEntries([...fs.readFileSync(symPath, 'utf8').matchAll(/^(\w+) = \$([0-9A-F]+)/gm)].map(m => [m[1], parseInt(m[2], 16)]));
const body = p => { const b = fs.readFileSync(p); return b.subarray(b.length % 256); };   // drop a load address
const TEA = 1, PAUSE = 2, OVER = 3, NOONE = 255, YOU = 2, TEAS = 6, GUESTS = ['left', 'fire', 'right'];

class Game {
  constructor(wait) {
    const V = 'commodore-vic-20'; this.f = new web.Fleet(V, model);
    this.f.firmware(`${V}-kernal`, body(start)); this.f.firmware(`${V}-basic`, new Uint8Array(8192)); this.f.firmware(`${V}-char`, new Uint8Array(4096));
    this.f.load('cartridge-1', body(gamePath)); this.f.boot();
    this.held = new Set(); this.memo = []; this.presses = 0;
    this.step(60 + wait); this.hold('fire'); this.step(3); this.hold(); this.step(2);
    this.lateAtStart = this.byte('late');
  }
  step(n = 1) { while (n--) this.f.step(); }
  hold(...want) {
    for (const b of [...this.held]) if (!want.includes(b)) { this.f.button(b, false); this.held.delete(b); }
    for (const b of want) if (!this.held.has(b)) { this.f.button(b, true); this.held.add(b); }
  }
  ask(guest) { this.hold(...(++this.presses % 6 < 3 ? [GUESTS[guest]] : [])); }
  byte(name) { return this.f.readMemory(sym[name], 1)[0]; }
  three(name) { return [...this.f.readMemory(sym[name], 3)]; }
  state() {
    return {mode: this.byte('mode'), after: this.byte('after'), tea: this.byte('tea'), excuses: this.byte('excuses'), vicar: this.byte('vhand'), speaker: this.byte('speaker'),
      answering: this.byte('phase') > 0, look: this.three('look'), brow: this.three('brow'), fresh: this.three('fresh'), asked: this.three('asked'), last: this.byte('last')};
  }
}
// Eyes on you, or a raised brow, as the player knew it `lag` frames ago.
const danger = (g, s, lag) => { g.memo.push(s.look.includes(YOU) || s.brow.some(Boolean)); return g.memo.at(-1 - lag) ?? g.memo[0]; };
const careful = lag => (g, s) => {
  const look = danger(g, s, lag);
  if (s.speaker === NOONE) g.ask(next(s));
  else if (s.vicar >= 6 && s.speaker !== 2 && s.answering) g.ask(2);
  else g.hold(...(look ? [] : ['up']));
};
// Who a sensible person asks next: never the same guest twice running.
const next = s => s.last !== 2 && s.vicar >= 4 ? 2 : s.last !== 1 && s.asked[1] % 4 === 2 ? 1 : s.last === 0 ? 2 : s.last === 2 ? 0 : s.fresh[0] >= s.fresh[2] ? 0 : 2;
const players = {
  'does nothing': g => g.hold(),
  'grabs': g => g.hold('up'),
  'only asks Gran'(g, s) { const look = danger(g, s, 12); if (s.speaker === NOONE) g.ask(0); else g.hold(...(look ? [] : ['up'])); },
  'changes subject'(g, s) { const look = danger(g, s, 12); if (s.speaker === NOONE || look && s.answering) g.ask(next(s)); else g.hold(...(look ? [] : ['up'])); },
  'careful, quick': careful(12),
  'careful, slow': careful(20),
};
function play(player, wait) {
  const g = new Game(wait); let log = '', s = g.state();
  for (let n = 0; n < 9000 && s.mode !== OVER && s.tea <= TEAS; n++) {
    if (s.mode === TEA) player(g, s); else { g.hold(); g.memo = []; }
    const was = s; g.step(); s = g.state();
    if (was.mode === TEA && s.mode === PAUSE) log += s.after === 2 ? 'B' : s.excuses === was.excuses ? 'V' : 'x';
  }
  return {biscuits: s.tea - 1, log, late: g.byte('late') - g.lateAtStart};
}

console.log(`${model}. B = you got the biscuit, x = seen, V = the vicar got it. Play stops after ${TEAS}.`);
const mean = {}; let late = 0;
for (const [name, player] of Object.entries(players)) {
  const runs = [0, 23, 46, 69, 92, 115].map(wait => play(player, wait));
  mean[name] = runs.reduce((n, r) => n + r.biscuits, 0) / runs.length; late = Math.max(late, ...runs.map(r => r.late));
  console.log(`${name.padEnd(15)} ${mean[name].toFixed(1)} biscuits  ${runs.map(r => r.log || '-').join(' ')}`);
}
const tests = {
  'doing nothing gets no biscuit': mean['does nothing'] === 0,
  'grabbing gets no biscuit': mean.grabs === 0,
  'even slow care beats asking one person': mean['careful, slow'] > mean['only asks Gran'],
  'care beats changing the subject': mean['careful, quick'] > mean['changes subject'],
  'quick beats slow': mean['careful, quick'] > mean['careful, slow'],
  'never late for a frame once tea begins': late === 0,
};
for (const [what, ok] of Object.entries(tests)) console.log(ok ? 'ok  ' : 'FAIL', what);
process.exit(Object.values(tests).every(Boolean) ? 0 : 1);
