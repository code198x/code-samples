"""Compare three collision tests for the ship against each rock size, at every offset.

The tests are a plain box round each picture, the two boxes the game uses for the
ship (a narrow one for its nose and a wide one for its wings), and a pixel test. For each rock size the script counts the offsets where the tests
disagree, and writes a map of them. It reads the same pictures and boxes the
game is built from.

Usage: boxes.py <output folder>
"""
import importlib.util
import struct
import sys
import zlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
SHIP_Y = 160
SHIP_BOTTOM = 172      # the game stops testing once the rock's top passes this line


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def pixels(rows):
    """The set pixels of a 24-wide picture, as (x, y) from its top-left corner."""
    return {(x, y) for y, row in enumerate(rows) for x in range(24) if row >> (23 - x) & 1}


def bounds(points):
    xs, ys = [x for x, _ in points], [y for _, y in points]
    return min(xs), min(ys), max(xs), max(ys)


def png(path, grid, scale=6):
    colours = {'.': (24, 24, 24), 'hit': (205, 205, 205), 'unfair': (205, 0, 0), 'graze': (205, 205, 0),
               'box': (0, 0, 205)}
    rows = []
    for line in grid:
        raw = b''.join(bytes(colours[cell]) * scale for cell in line)
        rows += [b'\x00' + raw] * scale

    def chunk(kind, data):
        body = kind + data
        return struct.pack('>I', len(data)) + body + struct.pack('>I', zlib.crc32(body))
    header = struct.pack('>IIBBBBB', len(grid[0]) * scale, len(grid) * scale, 8, 2, 0, 0, 0)
    Path(path).write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', header)
                           + chunk(b'IDAT', zlib.compress(b''.join(rows), 9)) + chunk(b'IEND', b''))


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    look = load('look', HERE.parent / 'art.py')
    ship = pixels(look.frame(look.SHIP, 4))
    ship_box = bounds(ship)
    print('size         offsets  pixels  plain-box  game-box  unfair  graze')
    things = [(kind, name, rows) for kind, name, rows, _, _, _ in look.SIZES] + [(look.STAR_KIND, 'star', look.STAR)]
    for kind, name, rows in things:
        reach, top, nose, wing = look.BOXES[kind]
        rock = pixels(rows)
        if kind == look.STAR_KIND:
            # A star is a thin cross. Judge its pickup by the square it sits in.
            left, upper, right, lower = bounds(rock)
            rock = {(x, y) for x in range(left, right + 1) for y in range(upper, lower + 1)}
        rock_box = bounds(rock)
        grid, counts = [], dict(pixel=0, plain=0, game=0, unfair=0, graze=0, total=0)
        for dy in range(-20, 17):                 # the rock's top, measured from the ship's top
            line = []
            for dx in range(-26, 27):             # the rock's left edge, measured from the ship's
                touching = any((x + dx, y + dy) in ship for x, y in rock)
                plain = (rock_box[0] + dx <= ship_box[2] and rock_box[2] + dx >= ship_box[0]
                         and rock_box[1] + dy <= ship_box[3] and rock_box[3] + dy >= ship_box[1])
                game = (abs(dx) < reach and top <= SHIP_Y + dy < SHIP_BOTTOM
                        and (abs(dx) < nose or SHIP_Y + dy >= wing))
                counts['total'] += 1
                counts['pixel'] += touching
                counts['plain'] += plain
                counts['game'] += game
                counts['unfair'] += game and not touching
                counts['graze'] += touching and not game
                line.append('unfair' if game and not touching else 'graze' if touching and not game
                            else 'hit' if game else 'box' if plain else '.')
            grid.append(line)
        png(out / f'{name}.png', grid)
        print(f"{name:12} {counts['total']:7} {counts['pixel']:7} {counts['plain']:10} {counts['game']:9}"
              f" {counts['unfair']:7} {counts['graze']:6}")
    print('unfair: the game says hit and no pixel touches. graze: pixels touch and the game says miss.')


if __name__ == '__main__':
    main()
