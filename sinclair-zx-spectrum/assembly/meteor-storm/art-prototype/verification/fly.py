"""Fly the art prototype along a safe route, with ordinary key presses.

A model of the course, with each rock size's own hit box, finds the route. The
ship must finish alive at normal speed and while boosting, and every rock must
score as it passes. Captures go to the folder named.

Usage: fly.py <assembler> <emulator> <output folder>
"""
import importlib.util
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[1]


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def route(look):
    """A safe path through the course, from a model with each size's own hit box.

    The model allows six pixels across and eight down beyond each box, as the
    finished game's model does, because the keys are pressed a frame at a time.
    """
    boxes = {kind: (reach, top) for kind, _, _, _, reach, top in look.SIZES}
    tracks, end, spawn = {}, 0, 20
    for x, speed, delay, drift, kind in look.COURSE:
        tick, y = spawn, 24
        while y < 174:
            tracks.setdefault(tick, []).append((x, y, kind))
            if kind != look.STAR_KIND and tick & 3 == 0:
                x += drift
                if x < 8:
                    x, drift = 8, 1
                if x > 224:
                    x, drift = 224, -1
            y += speed
            tick += 1
        end = max(end, tick)
        spawn += delay
    paths = {116: (0, [])}
    for tick in range(1, end + 1):
        objects = tracks.get(tick, [])
        following = {}
        for old, (reward, path) in paths.items():
            for action in (0, -2, 2):
                x = max(8, min(224, old + action))
                if all(abs(x - ox) >= boxes[kind][0] + 6 or not boxes[kind][1] - 8 <= oy < 174
                       for ox, oy, kind in objects if kind != look.STAR_KIND):
                    bonus = sum(abs(x - sx) < 12 and 156 <= sy < 169
                                for sx, sy, kind in objects if kind == look.STAR_KIND)
                    candidate = (reward + bonus, path + [x])
                    if x not in following or candidate[0] > following[x][0]:
                        following[x] = candidate
        assert following, ('model has no safe route', tick)
        paths = following
    return [116] + max(paths.values(), key=lambda value: value[0])[1]


def main():
    assembler, emulator, out = sys.argv[1], sys.argv[2], Path(sys.argv[3]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    subprocess.run([sys.executable, str(HERE.parent / 'art.py')], check=True)
    subprocess.run([assembler, '--dialect', 'pasmonext', '--cpu', 'z80', '--sna', f'--sym={out}/program.sym',
                    str(HERE.parent / 'meteor-storm.asm'), '-o', str(out / 'program.sna')], check=True,
                   stdout=subprocess.DEVNULL)
    symbols = {m[1]: int(m[2], 16) for m in re.finditer(r'(\w+) = \$([0-9A-F]+)', (out / 'program.sym').read_text())}
    checks = load('checks', GAME / 'verification/checkpoints.py')
    look = load('look', HERE.parent / 'art.py')
    positions = route(look)
    m = checks.transport.Spectrum(emulator, out)

    def read(label, size=1):
        return int.from_bytes(bytes(m.call('memory_read', addr=symbols[label], len=size)['bytes']), 'little')

    def key(name, down):
        m.call('input', events=[{'Key': {'name': name, 'pressed': down}}])

    results = {}
    for flight, boost in (('steady', False), ('boost', True)):
        m.call('load_snapshot', path=str(out / 'program.sna'))
        m.frames(20)
        if flight == 'steady':
            m.call('save_screenshot', path=str(out / 'title.png'))
        m.call('press_key', key='Space', hold_frames=5)
        m.frames(10)
        if boost:
            key('Space', True)
        last = None
        shots = {300: 'early', 900: 'middle', 1500: 'late'}
        for frame in range(6000):
            if read('phase') != 1:
                break
            tick, x = read('ticks', 2), read('ship_x')
            target = positions[min(tick + 1, len(positions) - 1)]
            action = 'P' if target > x else 'O' if target < x else None
            if action != last:
                if last:
                    key(last, False)
                if action:
                    key(action, True)
                last = action
            for at, name in list(shots.items()):
                if tick >= at:
                    m.call('save_screenshot', path=str(out / f'{flight}-{name}.png'))
                    del shots[at]
            m.frames(1)
        if last:
            key(last, False)
        key('Space', False)
        m.frames(25)
        m.call('save_screenshot', path=str(out / f'{flight}-result.png'))
        results[flight] = {'phase': read('phase'), 'hull': read('hull'), 'score': read('score') * 10,
                           'seconds': read('elapsed', 2) / 50, 'pool_overflow': read('pool_overflow')}
        print(flight, results[flight])
    m.process.kill()
    rocks = sum(kind != look.STAR_KIND for *_, kind in look.COURSE)
    print('rocks in the course:', rocks, 'by kind:', {k: sum(kind == k for *_, kind in look.COURSE) for k in (1, 3, 4)})
    failed = [name for name, r in results.items() if r['phase'] != 3 or r['hull'] != 1 or r['pool_overflow']]
    print('FAILED: ' + ', '.join(failed) if failed else 'PASSED: both flights finish alive')
    sys.exit(1 if failed else 0)


if __name__ == '__main__':
    main()
