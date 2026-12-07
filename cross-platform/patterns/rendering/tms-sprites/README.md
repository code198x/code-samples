# Drive the TMS9918A sprite layer

`sprites.inc` maintains sprite attribute-table entries, uploads 8x8 and 16x16
sprite patterns, changes the global size/magnify register and reads the status
flags, through seven small commands over one 24-byte context. It is the sprite
counterpart to the existing Graphics I glyph ports: the caller owns the VDP,
the table layout and a write-only R1 register image, and the routines never
guess at them.

## Include, initialise and call

Reserve 24 private bytes at `S`, define `SAT_BASE` (R5-selected sprite
attribute table) and `SPG_BASE` (R6-selected sprite pattern table), then
include `sprites.inc`. It requires no other code. It destroys AF/BC/DE/HL and
flags, preserves public inputs 0-6 and ports 10-11, returns through RET, and
needs ten stack bytes including nested calls. Add your own callers and
interrupts. It is non-re-entrant and does not execute DI/EI.

The caller configures the VDP itself. The checked fixture writes registers
`00 80 06 80 00 36 07 F1` - names $1800, colours $2000, SAT $1B00, sprite
patterns $3800 - with R1=$80, which blanks the display, and enables the
display (R1=$C0) only after the sprite table is parked and the background is
seeded. Setup frames must not evaluate an unparked sprite table: on a cold
table every entry sits at Y=0, thirty-two sprites gather on line 0, and the
fifth-sprite latch keeps a stale sprite number for the life of the program
because status reads clear the flags but not the number field. This is the
same blank-during-setup convention the tile-region fixtures use.

Supply these fields, then call the entry directly:

| Offset | Field |
| --- | --- |
| 0, 1 | Little-endian word: readable CPU source pointer |
| 2 | Byte: sprite entry 0-31 |
| 3 | Byte: pattern name 0-255 |
| 4 | Byte: vertical position Y (display line = Y+1) |
| 5 | Byte: horizontal position X |
| 6 | Byte: attribute byte 3 - bit 7 early clock, bits 3-0 colour |
| 7 | Output: 1 accepted, 0 rejected |
| 8, 9 | Output word: VDP data bytes written; control-port writes excluded |
| 10 | Caller-supplied data-write port |
| 11 | Caller-supplied control-write port |
| 12 | Output: status register value from `sprite_status` |
| 13 | R1 register image - caller initialises it to the value written to R1; the kernel keeps it current, because registers are write-only |
| 14 | Byte: size selector for `sprite_size`/`sprite_pattern16` |

`sprite_blank` writes a single $D0 terminator to entry 0's Y byte, ending the
sprite list. The VDP stops evaluating at the first $D0, so a later
`sprite_place` on entry N is only reachable while entries 0..N-1 carry
non-$D0 Y bytes: after a blank, either place entries in increasing order or
park every unused entry's Y byte at $D0 individually, as the checked caller
does. Entry 0-31 checks reject before any write; status and count still reset.

`sprite_pattern` copies 8 bytes from the source pointer to
`SPG_BASE + name*8`. `sprite_pattern16` copies 32 bytes to
`SPG_BASE + (name & $FC)*8`: 16x16 sprites read four pattern slots in
column-major order - top-left rows 0-7, bottom-left rows 8-15, top-right
rows 16-23, bottom-right rows 24-31 above the base (TI data manual §2.4.5).
The source is trusted: it must remain readable for 8 or 32 bytes and not wrap
the CPU address space or overlap the context.

`sprite_place` writes Y, X, name and attribute to `SAT_BASE + entry*4`. The
attribute byte's bit 7 shifts the sprite 32 columns left (early clock);
colour 0 renders nothing but the sprite still counts against the four-per-line
budget and still collides. `sprite_hide` writes $D0 to the entry's Y byte.
`sprite_size` writes `R1 = (image & $FC) | selector` through the control port
and records the new image at S+13; selector bits are bit 1 = 16x16 size and
bit 0 = magnify, values 0-3, and selectors above 3 reject. `sprite_status`
reads the status port once into S+12; that read clears the F, 5S and C flags.
A sprite_status call therefore reports what rendering latched since the
previous read, and frames must pass between placing sprites and reading
status for the coincidence or fifth-sprite flags to mean anything.

Write counts returned at S+8/9: blank 1, pattern 8, pattern16 32, place 4,
hide 1, size 0 (its writes are register writes, not data writes), status 0.
Address-latch and register writes never count.

## Ports and ownership

| Tested target | Data write / control / data read |
| --- | --- |
| ColecoVision | $BE / $BF / $BE |

This table identifies the tested configuration, not every TMS-equipped
machine. The devices are port-accessed, not CPU-addressable VRAM. The caller
owns the VDP address latch, register configuration, table placement and the
R1 image for the whole call; an interrupt or another renderer that issues
control-port writes between the two bytes of a register write, address latch
or status read changes what the pair selects. Disable or coordinate every VDP
user; DI alone does not mask a console NMI.

Every OUT passes through a shared helper with four NOPs of fixed spacing.
Successive `spr_out` calls separate data writes by at least 65 Z80 T-states -
over 18 microseconds at 3.58 MHz - exceeding the TI manual's worst-case
8-microsecond VRAM-access interval. This is instruction-spacing reasoning for
the tested clocks, not a hardware timing measurement or an assertion that a
sprite update fits VBlank. Do not turn the display off and on per sprite; the
original caller blanks once during setup and enables the display for
observation.

## Cost and alternatives

The positive component assembles to 365 code bytes with the pinned assembler;
private context is 24 RAM bytes. A parked 32-entry SAT costs 32 bytes of VRAM
and one-time writes; the component allocates no tables itself.

The single-terminator blank is the cheapest reset but couples the list to
entry order; per-entry parking costs 32 writes once and makes any entry
placeable in any order. Sprites cannot be clipped, scaled per-sprite,
priority-reordered against tiles, or rotated here: the four-per-line limit,
global size/magnify and the fixed frontmost-wins order are TMS hardware
rules, and a program that needs per-sprite prioritisation or 16-wide
magnified coverage of the same scanline needs a different design, not a
variant of this layer. For tile-driven pictures, the existing glyph and
region components do not touch the sprite tables at all.

## Verification and retained evidence

Build with `make` in a machine's folder, or run:

```sh
python3 scripts/verify-tms-sprites.py --native /path/to/tools --assembler /path/to/asm198x --system coleco-colecovision
```

`toolchain.json` pins the released Emu198x 0.51.1 and Asm198x 0.0.92
ColecoVision/assembler binaries by hash with producer-source locks. The fixture
is MIT licensed, with original glyphs and no manufacturer firmware.

The retained record is checked independently by
`scripts/check-tms-sprites.py`: it rebuilds each variant's fixture from the
pinned assembler release, replays the model's case list to each capture point
and re-judges every retained frame, so a stale or forged record fails without
an emulator.

The original caller executes 24 calls: blank, both pattern uploads, fourteen
placements (including overlapping entries, a left-edge sprite, an early-clock
sprite, a Y=255 wrap onto the top line, a right-edge sprite, a transparent
colour-0 sprite, five sprites on one line and two 16x16 quadrant
placements), three size changes, three status reads and a hide. After **each**
call, compare all 16 KiB VRAM, public inputs/ports, accepted/rejected status,
write count, the R1 image, CPU guards and the unchanged 40-byte source block.
Five selected full native frames per build are compared with an independent
logical compositor - first four per line, $D0 terminator, Y+1 top, early
clock, column-major quadrants, frontmost-wins, colour-0 transparent - borders
included.

Three status reads carry pinned expectations: $A0 (frame plus coincidence)
after the overlapping pair, $A0 again after the five-on-a-line placements -
the fifth-sprite report cannot record while the frame flag is set - and $EB
on the following read, when the flag pair is clear and entry 11 finally
reports itself (TI data manual §§2.3.2-2.3.3).

Each build also executes two completed accepted faulty variants: one makes
place read the pattern name as the attribute byte, the other shifts the
16x16 quadrant mask from $FC to $F8. Both must fail the memory and native
picture comparisons; a crash or timeout does not count as this evidence.
The quadrant control also demonstrates that a wrong pattern base can erase
sprite coincidence, which is why status expectations are pinned only for the
correct build. See the machine's `verification/results.json`.

The diagnostic reads 256 VRAM bytes at a time into private CPU RAM, so a
full snapshot fits the 1 KiB RAM map. Execution qualifies this
code/model/reset configuration only, not a whole emulator, original
hardware, OS coexistence or another display mode.

## Primary references

- Texas Instruments, *TMS9918A/TMS9928A/TMS9929A Video Display Processors
  Data Manual*, November 1982, §§2.1.3-2.1.5 (CPU interface, address latch,
  auto-increment), §2.3 (status flags, fifth-sprite report), §2.4 (sprite
  tables, sizes, early clock, 16x16 quadrants): [manufacturer scan](http://www.bitsavers.org/components/ti/TMS9900/TMS9918A_TMS9928A_TMS9929A_Video_Display_Processors_Data_Manual_Nov82.pdf).
- Coleco, *ColecoVision Technical Manual*, CPU/VDP interface: [manufacturer scan](https://consolemods.org/wiki/images/b/b4/ColecoVision_Technical_Manual.pdf).
- Table addresses, port wiring and the blank-during-setup convention reuse
  the named primary sources in the existing [tile-region contract](../tile-region/README.md#sources).
