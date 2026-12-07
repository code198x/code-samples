"""Independent sprite oracle: SAT/pattern bookkeeping plus a TMS9918A compositor.

The memory half tracks what the kernel writes where. The pixel half implements
the sprite rules from the TI TMS9918A data manual (November 1982) sections
2.4.5 and 2.3 - first four sprites per line, $D0 terminator, early clock,
global size/magnification bits, column-major 16x16 quadrants, lowest sprite
number frontmost, colour 0 transparent - without reading the emulator's
implementation. It exists to disagree with a wrong kernel or a wrong emulator.
"""

from __future__ import annotations

from typing import Any

# Pattern-upload sources, written to caller RAM by the verifier.
SOURCE8 = bytes(((i * 37 + 11) ^ (i // 8) * 19) & 255 for i in range(8))
# Quadrant-distinctive 16x16 block: TL left-half fill, BL right-half fill,
# TR vertical stripes, BR edge pixels - visible quadrant order in one frame.
SOURCE32 = bytes([0xF0] * 8 + [0x0F] * 8 + [0xAA] * 8 + [0x81] * 8)

# ROM background seed mirrored from the caller: slots 0, 8, 16, 24.
BG_GLYPHS = (
    bytes(8)
    + bytes([0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55])
    + bytes([0x81, 0x42, 0x24, 0x18, 0x18, 0x24, 0x42, 0x81])
    + bytes([0x08, 0x0C, 0xFE, 0xFF, 0xFE, 0x0C, 0x08, 0x00])
)
BG_COLOURS = bytes([0x31, 0x31, 0x81, 0xB1])
NAME_SEED = {202: 1, 203: 2, 204: 3, 326: 3, 344: 1, 280: 3}

# The release's documented TI palette conversion (0xAARRGGBB).
PALETTE = [
    (0x00, 0x00, 0x00), (0x00, 0x00, 0x00), (0x21, 0xC8, 0x42), (0x5E, 0xDC, 0x78),
    (0x54, 0x55, 0xED), (0x7D, 0x76, 0xFC), (0xD4, 0x52, 0x4D), (0x42, 0xEB, 0xF5),
    (0xFC, 0x55, 0x54), (0xFF, 0x79, 0x78), (0xD4, 0xC1, 0x54), (0xE6, 0xCE, 0x80),
    (0x21, 0xB0, 0x3B), (0xC9, 0x5B, 0xBA), (0xCC, 0xCC, 0xCC), (0xFF, 0xFF, 0xFF),
]

VARIANTS = ("positive", "wrong-colour", "wrong-quadrant")


def initial() -> bytearray:
    data = bytearray(16384)
    data[0x800:0x810] = bytes([0xA5]) * 16
    data[0x0000:0x0020] = BG_GLYPHS
    data[0x2000:0x2004] = BG_COLOURS
    for cell, name in NAME_SEED.items():
        data[0x1800 + cell] = name
    for entry in range(32):
        data[0x1B00 + entry * 4] = 0xD0
    return data


def cases() -> list[dict[str, Any]]:
    def place(entry: int, name: int, y: int, x: int, attr: int) -> dict[str, Any]:
        return {
            "kind": "place",
            "entry": entry,
            "name": name,
            "y": y,
            "x": x,
            "attr": attr,
            "selector": 0,
        }

    def rest(kind: str, **extra: int) -> dict[str, Any]:
        case: dict[str, Any] = {
            "kind": kind,
            "entry": 0,
            "name": 0,
            "y": 0,
            "x": 0,
            "attr": 0,
            "selector": 0,
        }
        case.update(extra)
        return case

    return [
        rest("blank"),
        rest("pattern", name=1),
        rest("pattern16", name=4),
        # Entries 0/1 overlap from case 3 on, so the coincidence flag has a
        # stable cause; entry 1 sits four columns right and three lines down.
        place(0, 1, 47, 80, 0x07),
        place(1, 1, 50, 84, 0x08),
        rest("status"),
        # Sprawling placements: left-edge sprite, early-clock sprite, a Y=255
        # wrap onto the top line, a right-edge sprite, and a transparent
        # (colour 0) sprite that must still count and collide.
        place(2, 1, 100, 0, 0x09),
        place(3, 1, 110, 40, 0x8A),
        place(4, 1, 255, 120, 0x0B),
        place(5, 1, 20, 250, 0x0C),
        place(6, 1, 60, 200, 0x00),
        # Five sprites on one line: the fifth (entry 11) must report itself.
        place(7, 1, 140, 32, 0x05),
        place(8, 1, 140, 60, 0x05),
        place(9, 1, 140, 88, 0x05),
        place(10, 1, 140, 116, 0x05),
        place(11, 1, 140, 144, 0x05),
        rest("status"),
        rest("status"),
        # Size selectors drive R1 bits 1-0: magnified 8x8, then magnified
        # 16x16 over the quadrant block uploaded at name 4, then back.
        rest("size", selector=1),
        place(12, 4, 30, 150, 0x05),
        rest("size", selector=3),
        place(13, 4, 160, 160, 0x06),
        rest("size", selector=0),
        rest("hide"),
    ]


def args_bytes(call: dict[str, Any], source: int) -> bytes:
    """The seven public input bytes at S+0..6; the selector rides at S+14."""
    return source.to_bytes(2, "little") + bytes(
        [call["entry"], call["name"], call["y"], call["x"], call["attr"]]
    )


def apply(memory: bytearray, call: dict[str, Any]) -> tuple[bool, int]:
    kind = call["kind"]
    sat = 0x1B00
    spg = 0x3800
    if kind == "blank":
        memory[sat] = 0xD0
        return True, 1
    if kind == "pattern":
        memory[spg + call["name"] * 8 : spg + call["name"] * 8 + 8] = SOURCE8
        return True, 8
    if kind == "pattern16":
        start = spg + (call["name"] & 0xFC) * 8
        memory[start : start + 32] = SOURCE32
        return True, 32
    if kind == "place":
        if call["entry"] >= 32:
            return False, 0
        base = sat + call["entry"] * 4
        memory[base : base + 4] = bytes(
            [call["y"], call["x"], call["name"], call["attr"]]
        )
        return True, 4
    if kind == "hide":
        if call["entry"] >= 32:
            return False, 0
        memory[sat + call["entry"] * 4] = 0xD0
        return True, 1
    if kind == "size":
        if call["selector"] >= 4:
            return False, 0
        return True, 0  # register write only: no data-port bytes
    if kind == "status":
        return True, 0
    raise ValueError(kind)


def r1_image(call: dict[str, Any], current: int) -> int:
    """Caller-RAM register image; tracked outside VRAM by the verifier."""
    if call["kind"] == "size" and call["selector"] < 4:
        return (current & 0xFC) | (call["selector"] & 0x03)
    return current


def _sprite_pixels(
    line: int, memory: bytes | bytearray, r1: int
) -> list[tuple[int, int]]:
    """Sprite colour indices for one active line, manual rules, sprite order."""
    sat = 0x1B00
    spg = 0x3800
    size_16 = r1 & 0x02 != 0
    magnify = r1 & 0x01 != 0
    height = (16 if size_16 else 8) * (2 if magnify else 1)
    placed: list[tuple[int, int, int]] = []
    count = 0
    for sprite in range(32):
        base = sat + sprite * 4
        y_raw = memory[base]
        if y_raw == 0xD0:
            break
        top = y_raw - 255 if y_raw > 0xD0 else y_raw + 1
        row = line - top
        if row < 0 or row >= height:
            continue
        count += 1
        if count > 4:
            break
        x = memory[base + 1] - (32 if memory[base + 3] & 0x80 else 0)
        placed.append((sprite, x, row))
    return placed


def pixels(
    cfg: dict[str, Any], memory: bytes | bytearray, r1: int
) -> tuple[tuple[int, int], bytes]:
    """Full native frame: Graphics I background under the sprite layer."""
    w, h, ox, oy = 280, 240, 12, 25
    image = bytearray(bytes([0, 0, 0, 255]) * (w * h))
    size_16 = r1 & 0x02 != 0
    magnify = r1 & 0x01 != 0
    for line in range(192):
        # Background: Graphics I name/pattern/colour tables.
        for x in range(256):
            cell = (line // 8) * 32 + x // 8
            name = memory[0x1800 + cell]
            pattern_byte = memory[name * 8 + (line & 7)]
            colour_byte = memory[0x2000 + name // 8]
            fg, bg = colour_byte >> 4, colour_byte & 0x0F
            if pattern_byte & (0x80 >> (x & 7)):
                index = fg if fg else 1
            else:
                index = bg if bg else 1
            at = ((oy + line) * w + ox + x) * 4
            image[at : at + 4] = bytes([*PALETTE[index], 255])
        # Sprites: first four count; lowest number frontmost, so paint in
        # reverse and let the frontmost overwrite; colour 0 and off-screen
        # columns contribute nothing.
        for sprite, x, row in reversed(_sprite_pixels(line, memory, r1)):
            base = 0x1B00 + sprite * 4
            name = memory[base + 2]
            colour = memory[base + 3] & 0x0F
            pattern_line = row // 2 if magnify else row
            if size_16:
                quarter = name & 0xFC
                left_name = quarter if pattern_line < 8 else quarter + 1
                right_name = quarter + 2 if pattern_line < 8 else quarter + 3
                rows = [
                    (memory[0x3800 + left_name * 8 + (pattern_line & 7)], x),
                    (memory[0x3800 + right_name * 8 + (pattern_line & 7)], x + (16 if magnify else 8)),
                ]
            else:
                rows = [(memory[0x3800 + name * 8 + pattern_line], x)]
            step = 2 if magnify else 1
            for pattern_byte, start_x in rows:
                for bit in range(8):
                    if not pattern_byte & (0x80 >> bit):
                        continue
                    for sub in range(step):
                        px = start_x + bit * step + sub
                        if 0 <= px < 256 and colour:
                            at = ((oy + line) * w + ox + px) * 4
                            image[at : at + 4] = bytes([*PALETTE[colour], 255])
    return (w, h), bytes(image)
