# Spectrum beeper pulse width

The maintained source for the Beeper Duty Cycle pattern. Target: stock 48K
PAL, code at $8000, stack at $FF00, no peripherals. `make` builds four tapes;
load one with `LOAD ""` and start tape playback.

- `demo.tap` plays one pitch (about 427 Hz) at widths of 50%, 25%, 12.5%,
  6.25%, 3.125% and 1.5625%, then 25% against 75%, a sweep from 50% down to
  9.4%, and a fade that never goes wider than 6.25%.
- `custom.tap` is the same demo at twice the pitch. Only `PITCH` changes.
- `wrong-contended.tap` and `wrong-tick.tap` are deliberately wrong. The first
  puts the program in contended memory at $6000. The second uses
  `wrong-tick.inc`, whose tick step is 15 T-states short and skips a phase
  step. Use `duty-tone.inc` in your own programs.

## The routine

`duty-tone.inc` holds `duty_tone`. Call it with the border/MIC bits in A, a
pitch step in DE and a width table in IX, with interrupts disabled. Each pass
of its loop takes 64 T-states and makes one write to port $FE. It adds DE to a
16-bit phase in HL and keeps the speaker high while the phase's high byte is
below the width, so a width of W gives a pulse W/256 of each cycle long.
Pitch is `DE × 3,500,000 / (64 × 65,536)` Hz, about `DE × 0.8345`.

Every 256 passes the routine takes the next width from the table. That tick
step lasts exactly two passes (128 T-states) and advances the phase twice, so
pitch does not drift. It writes nothing in the second pass, so if an edge was
due there it arrives one pass (64 T-states) late. A table byte of 0 ends the
note; IX is left just past it. The routine clobbers AF, BC, HL and IX,
preserves DE, IY and the alternate registers, and writes the border/MIC bits
into its own `OR` instruction, so it must run from RAM.

`widths.inc` holds the demo's tables. A tick is 16,448 T-states, about 4.7 ms,
so a table of 48 bytes plays for about 0.23 s.

## Verification

```sh
python3 verification/verify.py --emulator /path/to/emu198x-spectrum \
  --pasmo /path/to/pasmonext --rom /path/to/48.rom --output /tmp/beeper-duty
```

The recorder needs an emulator with a configured 48K ROM; `--rom` only hashes
the file. It reads static T-state counts from Asm198x's cycle listing of each
routine file: 64 for a pass, 128 from one OUT to the next across a tick step,
and 113 for the wrong step. It loads each program's snapshot, stops at every
speaker OUT and reads the machine clock and the value written. It compares
those writes with a model of the routine built from the assembled note list
and tables. Then it runs each program at normal speed, saves the audio, undoes
Emu198x's documented DC-blocking filter and measures every cycle's high time
divided by its period. Last, it loads `demo.tap` through the ROM and checks the
demo plays to the end.

The [retained results](verification/evidence/results.json) name the source,
program, emulator, assembler and ROM hashes and every measurement. They come
from Asm198x 0.0.94 and Emu198x 0.54.0 on the `spectrum_issue3_48k` profile,
with PasmoNext 0.1.3 assembling byte-identical programs. CI rebuilds the five
programs from the recorded assembler and compares their bytes; it does not run
the emulator.

What the record shows, as emulator observations:

- Every fixed width in the demo measures W/256 over the note, at the port and
  in the audio. In at most one cycle per note, the tick step lands on a falling
  edge and that pulse is one pass wider.
- Passes measure 64 T-states and tick steps 128. In each note one OUT is
  delayed by 1 T-state when it first meets I/O contention; the loop then stays
  on an uncontended slot, because 64 and 128 are multiples of 8.
- The fade follows its table tick by tick. At twice the pitch, widths that are
  not multiples of 4 round up to the next 1/64 of a cycle.
- In contended memory the writes spread from 64 to 197 T-states apart and the
  pitch falls from 427.2 Hz to about 345 Hz.
- The unbalanced step puts 113 T-states between two OUTs and lowers the
  pitch to about 425.9 Hz. Because 113 is not a multiple of 8, each step
  moves the writes to a new place in the ULA's 8 T-state pattern; 23 writes
  in each full note meet an I/O contention delay of 5 or 6 T-states, against
  at most one in the balanced version.

Emu198x writes 881 audio samples for each 69,888 T-state frame into a WAV
labelled 44,100 Hz, so frequencies read from the WAV are 0.047% lower than the
port figures. Duty cycle is a ratio and is unaffected. Nothing here has been
run on original hardware, on other Spectrum models, or listened to by the
recorder.

## Sources

Blake Troise, "The 1-Bit Instrument: The Fundamentals of 1-Bit Synthesis,
Their Implementational Implications, and Instrumental Possibilities",
*Journal of Sound and Music in Games* 1(1): 44–74 (2020),
<https://doi.org/10.1525/jsmg.2020.1.1.44>: duty cycle, phase inversion,
volume envelopes and variable pulse width (pp. 51, 57–61).

utz, "How to write a 1-bit music routine", 1-bit forum tutorial,
<http://randomflux.info/1bit/viewtopic.php?id=21>: equal timing, the parasite
tone and I/O contention (sections 5.3 and 5.4).

Michael Martin, "ZX Spectrum: Experimenting With 1-Bit Sound", Bumbershoot
Software, 5 September 2026,
<https://bumbershootsoft.wordpress.com/2026/09/05/zx-spectrum-experimenting-with-1-bit-sound/>:
keeping timed code out of contended memory.

Zilog, *Z80 CPU User Manual*, UM008011-0816,
<https://www.zilog.com/docs/z80/um0080.pdf>: instruction timings.
The code here is original; none of it is taken from those sources.
