# NES tempo ticker

The maintained source for the Tempo Ticker pattern. Target: NTSC NES,
NROM (mapper 0), rendering off. `make` builds four programs. Each plays a
16-row tune on pulse 1 and, from frame 240, an 8-step effect on pulse 2.
The screen stays black.

| Program | Tune tempo | Rows last |
|---|---|---|
| `demo.nes` | `$39` | 5, 4, 5, 4… frames, with two 4s together once: 57 rows every 256 frames |
| `whole-frame.nes` | `$40` | 4 frames, every row |
| `custom.nes` | `$33` | 5 frames, with one 6: 51 rows every 256 frames |
| `wrong.nes` | `$39` | as `demo.nes`, but the effect is deliberately wrong |

## The routine

`tempo-ticker.inc` holds `ticker_step`. Call it with the stream number in
X. It adds that stream's tempo to its running total and returns the carry:
set on a tick, clear otherwise. It changes A and the flags and keeps X and
Y. The caller reserves `ticker_total` and `ticker_tempo`, one byte per
stream each, and calls `ticker_step` once per frame for each playing stream.

A tempo is ticks per 256 frames. A row lasts `$100 / tempo` frames on
average, rounded to whole frames row by row. `$40` divides `$100`, so every
row is 4 frames. `$39` does not, so rows mix 4 and 5 frames. Tempo 0 never
ticks.

## The caller

`player.inc` is a complete program. The NMI counts frames and calls
`sound_frame`, which asks the tune's ticker (stream 0) and, while an effect
plays, the effect's ticker (stream 1). Each stream starts by sounding its
first row and clearing its total, so its first tick comes `$100 / tempo`
frames later. The effect's tempo is `$80`: one step every 2 frames, whatever
the tune's tempo.

`mistakes/one-ticker.inc` replaces `sound_frame` in `wrong.asm` only. It
steps the effect on the tune's ticks, so the effect plays at the tune's
tempo and its length depends on the song.

## Check it

```sh
python3 verification/verify.py --emulator /path/to/emu198x-nes --output /tmp/tempo-ticker
```

or `make verify EMU=/path/to/emu198x-nes`. The check builds the four
programs and runs each in `emu198x-nes --mcp`, one frame at a time, 364
times. Reset stops a few dots short of a frame boundary, so the first step
is almost empty; the captures are timed by the dots actually run. After
every frame it reads the program's NMI counter, both running
totals, both tempos, the tune's row and the effect's step. A model in the
verifier, written from the arithmetic alone, predicts that state for every
NMI, and every frame must match it. Every sampled frame must hold exactly
one NMI. In each working program the tune's total is back to 0 after 256
frames, having ticked exactly `tempo` times; from there the pattern of row
lengths repeats.

It then checks the captured audio without using memory. It finds rows where
pulse 1's pitch changes, before the effect starts. The gaps between those
rows, in frames, must repeat the row lengths read from memory, in order, and
each row's pitch must be within 1% of the tune's next note. The WAV's
duration must match emulated time within 2 ms, and a copy with a wrong
sample-rate header must fail that check. As a control, each capture's rows
must not also fit another tempo's record. Two runs gave byte-identical
results and captures.

The retained [results](verification/evidence/results.json) give source,
program, capture and tool identities, every row's tick frame and the costs
from the assembler listing. The four captures are beside them. The run used
the Asm198x 0.0.94 and Emu198x 0.54.0 releases on macOS (aarch64), on
Emu198x's default NTSC model.

| Program | Row lengths measured | Effect steps | Effect lasts |
|---|---|---|---|
| `demo.nes` | 40 of 4 frames, 40 of 5 | every 2 frames | 16 frames |
| `whole-frame.nes` | 90 of 4 frames | every 2 frames | 16 frames |
| `custom.nes` | 69 of 5 frames, 2 of 6 | every 2 frames | 16 frames |
| `wrong.nes` | 40 of 4 frames, 40 of 5 | 3, then 4 or 5 frames | 34 frames |

`ticker_step` is 8 bytes and 20 cycles through its RTS, 26 with the JSR,
by the assembler's listing.

In this demonstration the carry happens to be clear whenever `ticker_step`
is called: with the `CLC` deleted, `demo.nes` matched the model on all 360
frames. The `CLC` stays so the routine does not depend on its caller's
flags.

As a separate cross-check, cc65's ca65 and ld65 V2.19, linking with the NROM
`nes.cfg` the Dash units use, built all four programs byte for byte the same
as Asm198x did. That comparison was run by hand once; CI does not repeat it.

## Limits

These are emulator observations on one NTSC configuration. A PAL NES runs
50 frames a second, not 60, so the same tempo plays about 17% slower there,
and its slower CPU clock lowers every note; that was not run. Nothing here was measured on original hardware, and
nobody has listened to the captures as part of this check.

## Source

The technique follows MetalSlime's "Nerdy Nights Sound, Part 6: Tempo,
Note Lengths, Buffering and Rests", posted on the NintendoAge forums in
2009 and collected at <https://nerdy-nights.nes.science/>. This code
is written for Code198x and does not copy that tutorial's code.

Hardware sources: NESdev Wiki, [APU Pulse](https://www.nesdev.org/wiki/APU_Pulse),
[APU Envelope](https://www.nesdev.org/wiki/APU_Envelope),
[APU Length Counter](https://www.nesdev.org/wiki/APU_Length_Counter) and
[APU Sweep](https://www.nesdev.org/wiki/APU_Sweep). These are community
hardware research.
