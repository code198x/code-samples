"""Write the pictures the course's stages share: the ship's eight shifted copies and the stars.

The ship and the stars are Meteor Storm's, so the course ends with what the game starts from.
"""
import importlib.util
from pathlib import Path

ROOT = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location('look', ROOT.parent / 'meteor-storm/art-prototype/art.py')
look = importlib.util.module_from_spec(spec)
spec.loader.exec_module(look)

SHIP = look.frame(look.SHIP, 4)          # sixteen rows, each 24 pixels wide
SHIP_Y = 160
SHIP_START = 116
# Stage 4 draws three ships. Their columns' last three bits differ, and no star sits in their bytes.
SHIP_COLUMNS = (77, 116, 187)
WING = 0b11111101                        # the left half of the ship's widest row


def stars():
    import random
    rng = random.Random(7)
    return [(rng.randrange(256), rng.randrange(24, 192)) for _ in range(56)]


STARS = stars()


def shifted(row, shift):
    """A 24-pixel row moved right by `shift` pixels, as four bytes."""
    value = (row << 8) >> shift
    return [(value >> bits) & 255 for bits in (24, 16, 8, 0)]


def build():
    lines = ['; Written by art.py. The ship: eight shifted copies, each sixteen rows of four bytes.',
             'ship_sprites:']
    for shift in range(8):
        lines.append('; moved right %d' % shift)
        for row in SHIP:
            lines.append(' defb ' + ','.join('$%02X' % b for b in shifted(row, shift)))
    (ROOT / 'ship.inc').write_text('\n'.join(lines) + '\n')
    lines = ['; Written by art.py. Each star is a column and a row.', 'STARS equ %d' % len(STARS), 'stars:']
    lines += [' defb %d,%d' % star for star in STARS]
    (ROOT / 'stars.inc').write_text('\n'.join(lines) + '\n')


if __name__ == '__main__':
    build()
