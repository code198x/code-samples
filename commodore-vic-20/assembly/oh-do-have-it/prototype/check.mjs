// Play whole teas with scripted players and compare how they do.
// node check.mjs <browser core folder> <start.prg> <table.rom> <table.sym> [model]
// The symbol file says which table it is.
import fs from 'node:fs'; import path from 'node:path'; import {pathToFileURL} from 'node:url';

const [core, start, gamePath, symPath] = process.argv.slice(2, 6).map(p => path.resolve(p)), model = process.argv[6] ?? 'commodore-vic-20-pal';
const web = await import(pathToFileURL(path.join(core, 'emu198x_fleet_web.js')));
await web.default({module_or_path: fs.readFileSync(path.join(core, 'emu198x_fleet_web_bg.wasm'))});
const sym = Object.fromEntries([...fs.readFileSync(symPath, 'utf8').matchAll(/^(\w+) = \$([0-9A-F]+)/gm)].map(m => [m[1], parseInt(m[2], 16)]));
const body = p => { const b = fs.readFileSync(p); return b.subarray(b.length % 256); };   // drop a load address
const NEXTDOOR = sym.TABLE === 2, HIM = 0, LODGER = 1, HER = 2;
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
      answering: this.byte('phase') > 0, look: this.three('look'), brow: this.three('brow'), fresh: this.three('fresh'), asked: this.three('asked'), last: this.byte('last'),
      ...(NEXTDOOR && {phase: this.byte('phase'), heat: this.byte('heat'), since: 2 * this.byte('since'), shaken: this.byte('bored') >= 6, moved: this.byte('moved'), seen: this.byte('seen'), out: this.byte('hand') >= 6})};
  }
}
// Eyes on you, or a raised brow, as the player knew it `lag` frames ago.
const danger = (g, s, lag) => { g.memo.push(s.look.includes(YOU) || s.brow.includes(1)); return g.memo.at(-1 - lag) ?? g.memo[0]; };
const careful = lag => (g, s) => {
  const look = danger(g, s, lag);
  if (s.speaker === NOONE) g.ask(next(s));
  else if (s.vicar >= 6 && s.speaker !== 2 && s.answering) g.ask(2);
  else g.hold(...(look ? [] : ['up']));
};
// Who a sensible person asks next: never the same guest twice running.
const next = s => s.last !== 2 && s.vicar >= 4 ? 2 : s.last !== 1 && s.asked[1] % 4 === 2 ? 1 : s.last === 0 ? 2 : s.last === 2 ? 0 : s.fresh[0] >= s.fresh[2] ? 0 : 2;
// Next door: set the two of them against each other, once a line has landed and nobody's looking.
const other = guest => guest === HIM ? HER : HIM;
const talking = s => s.phase === 1 && (s.speaker === HIM || s.speaker === HER);
const stirrer = (lag, kind = true) => (g, s) => {
  const look = danger(g, s, lag);
  g.silent = s.speaker === NOONE ? (g.silent ?? 0) + 1 : 0;
  if (kind && s.shaken && s.phase > 0 && s.speaker !== LODGER) return s.moved ? g.hold() : g.ask(LODGER);
  if (g.silent > lag / 2) return g.ask(HIM);
  if (talking(s) && s.heat < 3 && s.since > 28 + lag / 2 && s.seen === 0 && (!look || !s.out)) {
    g.target ??= other(s.speaker);
    return s.moved ? g.hold() : g.ask(g.target);
  }
  g.target = null; g.hold(...(look ? [] : ['up']));
};
const atGrans = (g, s) => {       // wait for silence, then ask somebody else
  const look = danger(g, s, 12);
  if (s.speaker === NOONE) g.ask(g.target ??= (s.last + 1) % 3); else { g.target = null; g.hold(...(look ? [] : ['up'])); }
};
const nextDoor = {
  'does nothing': g => g.hold(),
  'grabs': g => g.hold('up'),
  "plays as at Gran's": atGrans,
  'never stops asking'(g, s) { const look = danger(g, s, 12); if (s.speaker === NOONE) g.ask(HIM); else if (talking(s)) g.ask(other(s.speaker)); else g.hold(...(look ? [] : ['up'])); },
  'ignores lodger': stirrer(12, false),
  'stirs, quick': stirrer(12),
  'stirs, slow': stirrer(25),
  'stirs, too slow': stirrer(40),
};
const players = NEXTDOOR ? nextDoor : {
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

console.log(`${model}. B = you got the biscuit, x = seen, V = ${NEXTDOOR ? 'the pot ran out' : 'the vicar got it'}. Play stops after ${TEAS}.`);
const mean = {}; let late = 0;
for (const [name, player] of Object.entries(players)) {
  const runs = [0, 23, 46, 69, 92, 115].map(wait => play(player, wait));
  mean[name] = runs.reduce((n, r) => n + r.biscuits, 0) / runs.length; late = Math.max(late, ...runs.map(r => r.late));
  console.log(`${name.padEnd(18)} ${mean[name].toFixed(1)} biscuits  ${runs.map(r => r.log || '-').join(' ')}`);
}
const tests = NEXTDOOR ? {
  'doing nothing gets no biscuit': mean['does nothing'] === 0,
  'grabbing gets no biscuit': mean.grabs === 0,
  "what works at Gran's doesn't work here": mean["plays as at Gran's"] < 1,
  'asking without a pause gets nowhere': mean['never stops asking'] < 1,
  'the lodger needs a kind word': mean['ignores lodger'] < 1,
  'care works, even with slow reactions': mean['stirs, slow'] > 4,
  'but not with very slow ones': mean['stirs, too slow'] < mean['stirs, slow'],
  'never late for a frame once tea begins': late === 0,
} : {
  'doing nothing gets no biscuit': mean['does nothing'] === 0,
  'grabbing gets no biscuit': mean.grabs === 0,
  'even slow care beats asking one person': mean['careful, slow'] > mean['only asks Gran'],
  'care beats changing the subject': mean['careful, quick'] > mean['changes subject'],
  'quick beats slow': mean['careful, quick'] > mean['careful, slow'],
  'never late for a frame once tea begins': late === 0,
};
for (const [what, ok] of Object.entries(tests)) console.log(ok ? 'ok  ' : 'FAIL', what);
process.exit(Object.values(tests).every(Boolean) ? 0 : 1);
