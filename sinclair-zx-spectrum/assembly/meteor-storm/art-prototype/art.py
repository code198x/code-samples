"""Artwork for the Meteor Storm art prototype: sprites, a font, the title's name and a starfield.

The course is the finished game's, unchanged, so play is the same.
"""
import importlib.util
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location('game_assets', ROOT.parent / 'assets.py')
game = importlib.util.module_from_spec(spec)
spec.loader.exec_module(game)

FONT = {
    'A': '01110 10001 10001 11111 10001 10001 10001', 'B': '11110 10001 10001 11110 10001 10001 11110',
    'C': '01110 10001 10000 10000 10000 10001 01110', 'D': '11110 10001 10001 10001 10001 10001 11110',
    'E': '11111 10000 10000 11110 10000 10000 11111', 'F': '11111 10000 10000 11110 10000 10000 10000',
    'G': '01110 10001 10000 10111 10001 10001 01111', 'H': '10001 10001 10001 11111 10001 10001 10001',
    'I': '01110 00100 00100 00100 00100 00100 01110', 'J': '00111 00010 00010 00010 00010 10010 01100',
    'K': '10001 10010 10100 11000 10100 10010 10001', 'L': '10000 10000 10000 10000 10000 10000 11111',
    'M': '10001 11011 10101 10101 10001 10001 10001', 'N': '10001 11001 10101 10011 10001 10001 10001',
    'O': '01110 10001 10001 10001 10001 10001 01110', 'P': '11110 10001 10001 11110 10000 10000 10000',
    'Q': '01110 10001 10001 10001 10101 10010 01101', 'R': '11110 10001 10001 11110 10100 10010 10001',
    'S': '01111 10000 10000 01110 00001 00001 11110', 'T': '11111 00100 00100 00100 00100 00100 00100',
    'U': '10001 10001 10001 10001 10001 10001 01110', 'V': '10001 10001 10001 10001 10001 01010 00100',
    'W': '10001 10001 10001 10101 10101 11011 10001', 'X': '10001 10001 01010 00100 01010 10001 10001',
    'Y': '10001 10001 01010 00100 00100 00100 00100', 'Z': '11111 00001 00010 00100 01000 10000 11111',
    '0': '01110 10001 10011 10101 11001 10001 01110', '1': '00100 01100 00100 00100 00100 00100 01110',
    '2': '01110 10001 00001 00110 01000 10000 11111', '3': '11110 00001 00001 01110 00001 00001 11110',
    '4': '00010 00110 01010 10010 11111 00010 00010', '5': '11111 10000 11110 00001 00001 10001 01110',
    '6': '00110 01000 10000 11110 10001 10001 01110', '7': '11111 00001 00010 00100 01000 01000 01000',
    '8': '01110 10001 10001 01110 10001 10001 01110', '9': '01110 10001 10001 01111 00001 00010 01100',
    '.': '00000 00000 00000 00000 00000 01100 01100', ':': '00000 01100 01100 00000 01100 01100 00000',
    '/': '00001 00001 00010 00100 01000 10000 10000', '-': '00000 00000 00000 11111 00000 00000 00000',
    '=': '00000 00000 11111 00000 11111 00000 00000',
}

SHIP = [
    '.......##.......', '.......##.......', '......####......', '......#..#......',
    '.....##..##.....', '.....######.....', '....########....', '...##########...',
    '..####.##.####..', '.#####.##.#####.', '######.##.######', '###..######..###',
    '##....####....##', '#......##......#',
]


def meteor(width, height, seed, crater=(0.16, 0.26)):
    """A rock: a lumpy outline, craters punched out, and a dithered shadow side."""
    rng = random.Random(seed)
    lumps = [rng.uniform(0.78, 1.0) for _ in range(8)]
    craters = [(rng.uniform(-0.45, 0.35), rng.uniform(-0.4, 0.3), rng.uniform(*crater))
               for _ in range(2 if width < 20 else 3)]
    art = []
    for y in range(height):
        line = ''
        for x in range(width):
            nx, ny = (x + 0.5) / width * 2 - 1, (y + 0.5) / height * 2 - 1
            angle = (math.atan2(ny, nx) / (2 * math.pi)) % 1 * 8
            i = int(angle)
            edge = lumps[i] + (lumps[(i + 1) % 8] - lumps[i]) * (angle - i)
            inside = math.hypot(nx, ny) <= edge
            in_crater = any(math.hypot(nx - cx, ny - cy) < cr for cx, cy, cr in craters)
            shadow = nx + ny > 0.55 and (x + y) % 2 == 0
            line += '#' if inside and not in_crater and not shadow else '.'
        art.append(line)
    return art


def sparkle(size):
    half = size // 2
    return [''.join('#' if abs(x - half) * abs(y - half) <= 1 and abs(x - half) + abs(y - half) <= half else '.'
                    for x in range(size)) for y in range(size)]


def frame(art, left):
    """Sixteen 24-bit rows, as the game's sprite routine expects, with the art `left` pixels in."""
    rows = [sum(1 << (23 - left - x) for x, ch in enumerate(line) if ch == '#') for line in art]
    return rows + [0] * (16 - len(rows))


def glyph(pattern):
    rows = []
    for line in pattern.split():
        bridge = '1' if line[2] == '1' and line[3] == '1' else '0'
        wide = line[:3] + bridge + line[3:]
        rows.append(sum(1 << (6 - x) for x, bit in enumerate(wide) if bit == '1'))
    return rows + [0]


def name_rows(word):
    """The title's name: each font pixel becomes a block 7 wide and 4 tall."""
    width = len(word) * 5
    lines = [[0] * (width * 8) for _ in range(32)]
    for i, ch in enumerate(word):
        for dy, line in enumerate(FONT[ch].split()):
            for dx, bit in enumerate(line):
                if bit == '1':
                    for py in range(4):
                        for px in range(7):
                            lines[2 + dy * 4 + py][i * 40 + dx * 7 + px] = 1
    return width, [[int(''.join(map(str, line[c * 8:c * 8 + 8])), 2) for c in range(width)] for line in lines]


# Rocks come in three sizes. Each has its own picture and its own hit box:
# kind, name, picture, rows drawn, reach (how far apart ship and rock may be
# across and still touch), and the lowest y at which the rock can touch the ship.
SIZES = [
    (1, 'rock_medium', frame(meteor(16, 11, 2), 4), 12, 12, 154),
    (3, 'rock_small', frame(meteor(10, 8, 3), 7), 12, 9, 157),
    (4, 'rock_large', frame(meteor(24, 16, 1), 0), 16, 16, 150),
]
STAR_KIND = 2
# The ship is a triangle, so it has two boxes. The nose box is narrower by
# NOSE_INSET on each side. The wing box is full width and starts WING_DROP lower.
NOSE_INSET = 5
WING_DROP = 6
# For each kind: reach, top, the nose box's reach, and where the wing box starts.
BOXES = {kind: (reach, top, reach - NOSE_INSET, top + WING_DROP) for kind, _, _, _, reach, top in SIZES}
# A star is collected when its square reaches the ship, and no sooner.
BOXES[STAR_KIND] = (12, 152, 6, 162)
STAR = frame(sparkle(9), 7)


def course():
    """The finished game's course, with a size dealt to each rock."""
    rng = random.Random(1986)
    events = []
    for x, speed, delay, drift, kind in game.EVENTS:
        if kind == 1:
            kind = rng.choice([1, 1, 3, 4])
        events.append((x, speed, delay, drift, kind))
    return events


COURSE = course()


def build():
    out = ['; Generated by art.py. Sprites: eight shifts, sixteen rows, four bytes a row.']
    flame = SHIP + ['......####......', '.......##.......']
    sprites = [('ship', frame(SHIP, 4)), ('boost', frame(flame, 4)), ('star', STAR)]
    sprites += [(name, rows) for _, name, rows, _, _, _ in SIZES]
    for name, rows in sprites:
        out.append(name + '_sprites:')
        for shift in range(8):
            for row in rows:
                v = (row << 8) >> shift
                out.append(' defb ' + ','.join('$%02X' % ((v >> b) & 255) for b in (24, 16, 8, 0)))
    out.append('meteor_events:')
    for x, speed, delay, drift, kind in COURSE:
        out.append(' defb ' + ','.join(map(str, [x, speed, delay, drift & 255, kind])))
    boxes = BOXES
    pictures = {kind: (name + '_sprites', rows) for kind, name, _, rows, _, _ in SIZES}
    pictures[STAR_KIND] = ('star_sprites', 12)
    out.append('; For each kind, 1 to 4: reach across, the lowest y that can touch the ship,')
    out.append('; the reach of the narrower nose box, and the y where the full-width wing box starts.')
    out.append('kind_boxes:')
    for kind in range(1, 5):
        out.append(' defb %d,%d,%d,%d' % boxes[kind])
    out.append('; For each kind: its picture, the rows to draw, and a spare byte.')
    out.append('kind_pictures:')
    for kind in range(1, 5):
        out.append(' defw %s\n defb %d,0' % pictures[kind])
    out.append('; Our own font: characters 32 to 90, eight bytes each.')
    out.append('font:')
    for code in range(32, 91):
        rows = glyph(FONT[chr(code)]) if chr(code) in FONT else [0] * 8
        out.append(' defb ' + ','.join('$%02X' % r for r in rows))
    for label, word in (('name_meteor', 'METEOR'), ('name_storm', 'STORM')):
        width, lines = name_rows(word)
        out.append('%s: ; %d bytes a line, 32 lines' % (label, width))
        for line in lines:
            out.append(' defb ' + ','.join('$%02X' % b for b in line))
    rng = random.Random(7)
    stars = [(rng.randrange(256), rng.randrange(24, 192)) for _ in range(56)]
    out.append('STARS equ %d' % len(stars))
    out.append('stars: ; x, y')
    for x, y in stars:
        out.append(' defb %d,%d' % (x, y))
    (ROOT / 'assets.inc').write_text('\n'.join(out) + '\n')


if __name__ == '__main__':
    build()
