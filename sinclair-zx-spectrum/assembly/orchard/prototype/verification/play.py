"""Scripted play of the Orchard round 2 prototype.

Keyboard input and whole emulator frames only: the harness reads the game's
state and never writes it. Each player below is a fixed rule a person could
follow, played without reaction time, so its score is an upper bound.
"""
import argparse
import importlib.util
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DONOR = ROOT.parents[2] / 'basic/meet-basic/opening/verification/verify.py'
spec = importlib.util.spec_from_file_location('spectrum_transport', DONOR)
transport = importlib.util.module_from_spec(spec)
spec.loader.exec_module(transport)

FALL_FRAMES = 53      # from the drop to the first frame a catch can happen
SHADOW_WIDTH = 16


def build(assembler, out):
    for flag, ext in [('--sna', 'sna'), ('--tapbas', 'tap')]:
        subprocess.run([assembler, '--dialect', 'pasmonext', '--cpu', 'z80', flag,
                        '--sym=orchard.sym', str(ROOT / 'orchard.asm'), '-o', 'orchard.' + ext],
                       check=True, cwd=out, capture_output=True)
    return {m[1]: int(m[2], 16) for line in (out / 'orchard.sym').read_text().splitlines()
            if (m := re.match(r'(\w+) = \$(\w+)', line))}


class Game:
    def __init__(self, emulator, out, symbols):
        self.m = transport.Spectrum(emulator, out)
        self.out, self.sym = out, symbols
        self.base = symbols['state_start']
        self.size = symbols['state_end'] - self.base
        self.held = None

    def state(self):
        data = self.m.call('memory_read', addr=self.base, len=self.size)['bytes']
        v = {name: data[addr - self.base] for name, addr in self.sym.items()
             if self.base <= addr < self.base + self.size}
        v['fruit'] = [data[self.sym[n] - self.base:][:4] for n in ('fruit0', 'fruit1')]
        return v

    def hold(self, key):
        if key == self.held:
            return
        if self.held:
            self.m.call('input', events=[{'Key': {'name': self.held, 'pressed': False}}])
        if key:
            self.m.call('input', events=[{'Key': {'name': key, 'pressed': True}}])
        self.held = key

    def start(self):
        self.hold(None)
        self.m.call('load_snapshot', path=str(self.out / 'orchard.sna'))
        self.m.frames(30)
        self.m.call('press_key', key='space', hold_frames=4)
        self.m.frames(6)

    def shot(self, name):
        self.m.call('save_screenshot', path=str(self.out / name))


def next_fruit(s):
    """The fruit that will land first: (frames until it can be caught, column)."""
    best = None
    for state, col, y, timer in s['fruit']:
        if state == 1:
            due = timer + FALL_FRAMES
        elif state == 2:
            due = max(0, (154 - y) // 2)
        else:
            continue
        if best is None or due < best[0]:
            best = (due, col)
    return best


def clear_of_shadow(x, s):
    left = 8 * s['scol']
    return x + 15 < left or x >= left + SHADOW_WIDTH


def choose(s, bank_at, magpie):
    """Where the basket should be heading. magpie: 'sidestep', 'dodge', 'ignore' or 'sit'."""
    if magpie == 'sit' and s['count'] >= 4:
        return s['bx']
    if s['count'] >= bank_at or s['count'] == 6:
        return 32
    fruit = next_fruit(s)
    shadow = s['mstate'] == 2 and magpie not in ('ignore', 'sit')
    if fruit is None:
        target = s['bx']
        spots = [target]
    else:
        col = fruit[1]
        spots = list(range(8 * col - 14, 8 * col + 7, 2))
        # A heavy basket waits at the left lip, so one step right clears a shadow.
        target = spots[0] if magpie == 'sidestep' and s['count'] >= 3 else 8 * col - 4
    if not shadow:
        return target
    safe = [x for x in spots if clear_of_shadow(x, s)] if magpie == 'sidestep' else []
    if not safe:
        left = 8 * s['scol']
        safe = [x for x in (left - 16, left + SHADOW_WIDTH) if 34 <= x <= 240]
    # Leave only as late as the distance allows.
    nearest = min(safe, key=lambda x: abs(x - s['bx']))
    if clear_of_shadow(s['bx'], s):
        return s['bx'] if fruit is None or fruit[0] > s['mtimer'] else nearest
    return nearest if abs(nearest - s['bx']) // 2 + 2 >= s['mtimer'] else target


def play(game, name, bank_at, magpie, shots=()):
    game.start()
    frame = 0
    while frame < 4000:
        s = game.state()
        if s['phase'] == 2:
            break
        target = choose(s, bank_at, magpie)
        target = max(32, min(240, target))
        game.hold('p' if target > s['bx'] else 'o' if target < s['bx'] else None)
        game.m.frames(1)
        frame += 1
        if frame in shots:
            game.shot(f'{name}-{frame}.png')
    game.hold(None)
    game.m.frames(10)
    game.shot(f'{name}-result.png')
    keep = ('banked', 'caught', 'missed', 'bounces', 'stolen', 'dives', 'trips', 'bonuses', 'baskets')
    return {'player': name, 'frames': frame, **{k: s[k] for k in keep}}


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--emulator', required=True)
    p.add_argument('--assembler', default='asm198x')
    p.add_argument('--output', type=Path, required=True)
    a = p.parse_args()
    out = a.output.resolve()
    out.mkdir(parents=True, exist_ok=True)
    game = Game(a.emulator, out, build(a.assembler, out))

    game.m.call('load_snapshot', path=str(out / 'orchard.sna'))
    game.m.frames(30)
    game.shot('title.png')

    players = [
        ('idle', None, None),
        ('hold-six-sidestep', 6, 'sidestep'),
        ('hold-six-dodge', 6, 'dodge'),
        ('hold-six-ignore-magpie', 6, 'ignore'),
        ('bank-at-five', 5, 'sidestep'),
        ('bank-at-four', 4, 'sidestep'),
        ('bank-at-three', 3, 'sidestep'),
        ('plays-to-four-then-sits', 6, 'sit'),
    ]
    results = []
    for name, bank_at, magpie in players:
        if bank_at is None:
            game.start()
            frame = 0
            while frame < 4000 and (s := game.state())['phase'] != 2:
                game.m.frames(5)
                frame += 5
            game.shot('idle-result.png')
            keep = ('banked', 'caught', 'missed', 'bounces', 'stolen', 'dives', 'trips', 'bonuses', 'baskets')
            results.append({'player': name, 'frames': frame, **{k: s[k] for k in keep}})
        else:
            shots = (420, 520, 700) if name == 'hold-six-sidestep' else ()
            results.append(play(game, name, bank_at, magpie, shots))
        print(json.dumps(results[-1]), flush=True)
    (out / 'results.json').write_text(json.dumps(results, indent=2) + '\n')


if __name__ == '__main__':
    sys.exit(main())
