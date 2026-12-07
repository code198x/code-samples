# Drive the TMS9918A sprite layer on ColecoVision

Place, pattern, hide, resize and read the status of TMS9918A sprites from an
original ROM. Start with `start` and the mailbox in `demo.asm`, then use the
shared [calling contract and routines](../../../../../cross-platform/patterns/rendering/tms-sprites/README.md)
in your own program. The example's reset-ROM setup takes over the display; it
is separate from the reusable routine.

## This caller

- Selected mode: Graphics I; patterns $0000, colours $2000, names $1800
  (32x24), sprite attributes $1B00 (R5=$36), sprite patterns $3800 (R6=$07).
- VDP data/control writes: $BE/$BF; diagnostic data reads: $BE.
- Register table `00 $80 06 $80 00 $36 07 $F1`: the display stays blanked
  (R1=$80) while the SAT is parked and the background is seeded, then the
  caller writes R1=$C0 to enable it. Enabling over an unparked table lets the
  first frames evaluate thirty-two Y=0 sprites and leaves a stale
  fifth-sprite number latched for the life of the program.
- Sprite context S: $6200 (24 bytes); command mailbox: $6228; snapshot
  address: $622C; diagnostic buffer: $6000-$60FF; initial stack: $63F0,
  growing down. These do not overlap.
- The caller parks all 32 SAT entries at Y=$D0 (one byte each) before the
  background seed, so any entry can be placed in any order later.
- Background seed: four glyph slots at $0000-$001F (slots 0-3: blank,
  checker, cross, arrow), colour groups $31/$31/$81/$B1 at $2000, and six
  name-table cells (202, 203, 204, 326, 344, 280) pointing at slots 1-3.
  Group 0 carries a visible foreground: Graphics I colour 0 renders as the
  backdrop, so a zero foreground nibble would hide every seeded cell.
- Map, glyph and seed data are original ROM data. The caller disables
  interrupts and owns the VDP exclusively; choose and reserve memory/VRAM for
  your project. These addresses do not claim firmware or interrupt
  compatibility.

## Use it

Set the source pointer, entry, name, Y, X and attribute bytes at S+0..6,
write a command number to $6228 and wait for it to clear: 1 blank, 2 pattern,
3 pattern16, 4 place, 5 hide, 6 size (selector at S+14), 7 status, 8 snapshot
256 VRAM bytes to $6000. Check S+7 for acceptance and S+8/9 for the data
write count. The mailbox is diagnostic transport; a game calls the routines
directly.

AF/BC/DE/HL are clobbered. Ten bytes of stack are needed at the deepest point
including the direct call. The caller owns exclusive VDP access for the whole
call. The 256-byte snapshot buffer and mailbox exist only for the diagnostic;
the reusable component needs neither.

## Build and inspect

Run `make ASM198X=/path/to/asm198x` for the original diagnostic image. The
shared build script documents its loader flags and packaging.
`verification/positive-*.png` are actual raw captures; `results.json` retains
source/tool hashes, per-variant memory and pixel fault counts and capture
lists. The deliberately wrong-colour and wrong-quadrant diagnostics also
complete, and the independent observer rejects their VRAM and frames
(21 and 22 memory faults, 5 pixel faults each).

The retained run used the released Emu198x 0.51.1 ColecoVision build and
Asm198x 0.0.92. `scripts/check-tms-sprites.py` rechecks the retained record
without an emulator: it rebuilds each variant from the pinned assembler
release and re-judges every retained frame against the model replay. See the
shared contract for source manuals, tool identities, timing limits,
alternative implementations and repeat commands. Evidence applies to this
selected emulator/mode; no original-hardware, stock-OS-loader,
concurrent-interrupt or frame-budget claim is made.
