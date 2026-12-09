"""Fly the art prototype along the finished game's safe route, with ordinary key presses.

The route comes from the same course model the finished game is checked with. If the
new look had changed play, the ship would not finish alive. Captures go to the folder named.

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


def main():
    assembler, emulator, out = sys.argv[1], sys.argv[2], Path(sys.argv[3]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    subprocess.run([sys.executable, str(HERE.parent / 'art.py')], check=True)
    subprocess.run([assembler, '--dialect', 'pasmonext', '--cpu', 'z80', '--sna', f'--sym={out}/program.sym',
                    str(HERE.parent / 'meteor-storm.asm'), '-o', str(out / 'program.sna')], check=True,
                   stdout=subprocess.DEVNULL)
    symbols = {m[1]: int(m[2], 16) for m in re.finditer(r'(\w+) = \$([0-9A-F]+)', (out / 'program.sym').read_text())}
    checks = load('checks', GAME / 'verification/checkpoints.py')
    positions = checks.route(checks.art.EVENTS)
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
    failed = [name for name, r in results.items() if r['phase'] != 3 or r['hull'] != 1 or r['pool_overflow']]
    print('FAILED: ' + ', '.join(failed) if failed else 'PASSED: both flights finish alive')
    sys.exit(1 if failed else 0)


if __name__ == '__main__':
    main()
