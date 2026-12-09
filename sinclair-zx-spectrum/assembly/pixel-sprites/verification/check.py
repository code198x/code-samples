"""Run every stage's programs on a Spectrum and apply the stage's check.

Each check reads the outcome, never the code. For every stage the answer and a
second correct program must pass, and the starting program and each wrong answer
must fail with the message written for that mistake.

Usage: check.py <assembler> <emulator> <output folder>
"""
import importlib.util
import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
COURSE = HERE.parent


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


art = load('art', COURSE / 'art.py')
transport = load('transport', COURSE.parents[1] / 'basic/meet-basic/opening/verification/verify.py')


def row_address(y):
    return 0x4000 | (y & 0xC0) << 5 | (y & 7) << 8 | (y & 0x38) << 2


def lit(bitmap):
    """The lit pixels of a 6144-byte screen, as (column, row)."""
    points = set()
    for y in range(192):
        base = row_address(y) - 0x4000
        for column in range(32):
            byte = bitmap[base + column]
            for bit in range(8):
                if byte & (0x80 >> bit):
                    points.add((column * 8 + bit, y))
    return points


def ship_at(x):
    points = set()
    for row, bits in enumerate(art.SHIP):
        for column in range(24):
            if bits >> (23 - column) & 1:
                points.add((x + column, art.SHIP_Y + row))
    return points


STARS = set(art.STARS)


def binary(value):
    return format(value, '08b')


def carry_a_pixel(machine):
    machine.frames(5)
    found = machine.bytes(0x4800, 2)
    wanted = [(art.WING << 8 >> 3) >> 8 & 255, (art.WING << 8 >> 3) & 255]
    if found == wanted:
        return None
    if found[0] == wanted[0] and found[1] == 0:
        return 'the first byte is right, but the second is empty: the pixels that fell off the first byte were lost'
    return (f'the two bytes are {binary(found[0])} {binary(found[1])}; '
            f'three pixels right is {binary(wanted[0])} {binary(wanted[1])}')


def eight_positions(machine):
    machine.frames(5)
    for copy in range(8):
        found = machine.bytes(0x4800 + copy * 256, 2)
        value = art.WING << 8 >> copy
        wanted = [value >> 8 & 255, value & 255]
        if found != wanted:
            return (f'copy {copy} is {binary(found[0])} {binary(found[1])}; '
                    f'the wing moved right {copy} is {binary(wanted[0])} {binary(wanted[1])}')
    return None


def screen_address(machine):
    machine.frames(5)
    points = lit(machine.bytes(0x4000, 6144))
    line = {(row, row) for row in range(192)}
    missing = sorted(row for _, row in line - points)
    if missing:
        return (f'rows {missing[0]} to {missing[-1]} of the line are not where they belong: '
                f'{len(missing)} of its 192 pixels are missing')
    stray = sorted(points - line, key=lambda p: (p[1], p[0]))
    if stray:
        column, row = stray[0]
        return f'a pixel is lit that is not on the line, at column {column}, row {row}'
    return None


def find_a_pixel(machine):
    machine.frames(5)
    points = lit(machine.bytes(0x4000, 6144))
    missing, stray = sorted(STARS - points), sorted(points - STARS)
    if missing:
        column, row = missing[0]
        return f'{len(missing)} of the {len(STARS)} stars are not lit; the first is at column {column}, row {row}'
    if stray:
        column, row = stray[0]
        return f'a pixel is lit that is not a star, at column {column}, row {row}'
    return None


def draw_the_ship(machine):
    machine.frames(5)
    points = lit(machine.bytes(0x4000, 6144))
    ships = set()
    for wanted in art.SHIP_COLUMNS:
        ship = ship_at(wanted)
        ships |= ship
        if ship <= points:
            continue
        for x in range(wanted - 7, wanted + 8):
            if x != wanted and ship_at(x) <= points | STARS:
                return f'the ship meant for column {wanted} is at column {x}'
        return f'the ship meant for column {wanted} is not all there'
    stray = sorted(points - ships - STARS, key=lambda p: (p[1], p[0]))
    if stray:
        column, row = stray[0]
        return f'a pixel is lit that is not a ship or a star, at column {column}, row {row}'
    return None


def find_ship(points):
    """The column of the ship's left edge, if the whole ship can be seen at exactly one column."""
    band = {p for p in points if art.SHIP_Y <= p[1] < art.SHIP_Y + 16}
    for x in range(8, 225):
        ship = ship_at(x)
        # Stars under the ship are flipped off, so allow those pixels to differ.
        if (ship - STARS) <= band:
            return x
    return None


def flip_to_move(machine):
    machine.frames(10)
    machine.key('P', True)
    machine.frames(40)
    machine.key('P', False)
    machine.frames(3)
    right = find_ship(lit(machine.bytes(0x4000, 6144)))
    machine.key('O', True)
    machine.frames(15)
    machine.key('O', False)
    machine.frames(3)
    points = lit(machine.bytes(0x4000, 6144))
    left = find_ship(points)
    if right is None or left is None:
        band = [p for p in points - STARS if art.SHIP_Y <= p[1] < art.SHIP_Y + 16]
        if len(band) > len(ship_at(0)):
            return ('the ship left a trail: its rows hold more lit pixels than one ship has, '
                    'so the ship cannot be picked out')
        return 'the ship cannot be found whole on its row after moving'
    if not (right > art.SHIP_START and left < right):
        return f'the ship did not follow the keys: after P it was at column {right}, after O at {left}'
    ship = ship_at(left)
    wanted = (STARS | ship) - (STARS & ship)      # a star under the ship is flipped off
    lost = sorted(wanted - points - ship)
    if lost:
        column, row = lost[0]
        some = '1 of the stars is gone; it' if len(lost) == 1 else f'{len(lost)} of the stars are gone; the first'
        return f'{some} was at column {column}, row {row}'
    stray = sorted(points - wanted, key=lambda p: (p[1], p[0]))
    if stray:
        column, row = stray[0]
        return f'the ship left a trail: {len(stray)} pixels are lit that should not be, the first at column {column}, row {row}'
    return None


# For each stage: its check, and for each program a word that its message must contain (None means it must pass).
STAGES = {
    'carry-a-pixel': (carry_a_pixel, {'start': 'three pixels right', 'answer': None, 'other': None,
                                      'wrong-lost-pixels': 'were lost', 'wrong-left': 'three pixels right'}),
    'eight-positions': (eight_positions, {'start': 'copy 4', 'answer': None, 'other': None,
                                          'wrong-repeated': 'copy 5', 'wrong-one-too-many': 'copy 0'}),
    'screen-address': (screen_address, {'start': 'rows 64 to 191', 'answer': None, 'other': None,
                                        'wrong-four-places': 'rows 64 to 191', 'wrong-back-left': 'rows 64 to 191'}),
    'find-a-pixel': (find_a_pixel, {'start': 'stars are not lit', 'answer': None, 'other': None,
                                    'wrong-swapped': 'stars are not lit', 'wrong-first-star': 'stars are not lit'}),
    'draw-the-ship': (draw_the_ship, {'start': 'column 77 is at column 72', 'answer': None, 'other': None,
                                      'wrong-no-mask': 'not all there',
                                      'wrong-and-three': 'column 77 is at column 73'}),
    'flip-to-move': (flip_to_move, {'start': 'trail', 'answer': None, 'other': None,
                                    'wrong-after-move': 'did not follow', 'wrong-fixed-place': 'trail'}),
}


class Machine:
    def __init__(self, emulator, out):
        self.spectrum = transport.Spectrum(emulator, out)

    def start(self, snapshot):
        self.spectrum.call('load_snapshot', path=str(snapshot))

    def frames(self, count):
        self.spectrum.frames(count)

    def bytes(self, address, length):
        data = []
        while len(data) < length:           # the emulator answers a few hundred bytes at a time
            part = self.spectrum.call('memory_read', addr=address + len(data), len=min(256, length - len(data)))['bytes']
            data += list(part)
        return data

    def key(self, name, down):
        self.spectrum.call('input', events=[{'Key': {'name': name, 'pressed': down}}])


def main():
    assembler, emulator, out = sys.argv[1], sys.argv[2], Path(sys.argv[3]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    subprocess.run([sys.executable, str(COURSE / 'art.py')], check=True)
    machine = Machine(emulator, out)
    results, failed = {}, []
    for stage, (check, programs) in STAGES.items():
        for program, expected in programs.items():
            source = COURSE / 'stages' / stage / f'{program}.asm'
            snapshot = out / f'{stage}-{program}.sna'
            subprocess.run([assembler, '--dialect', 'pasmonext', '--cpu', 'z80', '--sna', str(source),
                            '-o', str(snapshot)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            machine.start(snapshot)
            message = check(machine)
            good = message is None if expected is None else message is not None and expected in message
            results[f'{stage}/{program}'] = {'passes': message is None, 'message': message, 'as_intended': good}
            if not good:
                failed.append(f'{stage}/{program}')
            print(f"{'ok ' if good else 'BAD'} {stage}/{program}: {message or 'passes'}")
    machine.spectrum.process.kill()
    (out / 'results.json').write_text(json.dumps(results, indent=1) + '\n')
    print('FAILED: ' + ', '.join(failed) if failed else f'PASSED: all {len(results)} programs behave as intended')
    sys.exit(1 if failed else 0)


if __name__ == '__main__':
    main()
