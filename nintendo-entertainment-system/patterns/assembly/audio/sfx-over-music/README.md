# NES sound effects over music

The maintained source for the Sound Effects Over Music pattern. Target: NTSC
NES, NROM (mapper 0), rendering off. A three-voice song plays from NMI. A new
press of A on controller 1 fires a 20-frame falling "zap" on pulse 2. The
harmony under the effect keeps its place, and pulse 2 plays it again from the
first frame after the effect ends.

`make` builds four programs into `build/`:

| Program | What it is |
|---|---|
| `demo.nes` | The working driver |
| `custom.nes` | The same driver with the effect on pulse 1 (one header byte) |
| `wrong-paused.nes` | Deliberate mistake: the music on the effect's channel pauses |
| `wrong-order.nes` | Deliberate mistake: the effect is written before the music |

## The files

- `sfx-driver.inc`: the streams, the RAM shadow of the APU and `apu_flush`.
- `sound-frame.inc`: `sound_frame`, the per-frame priority policy. Every
  active stream advances every frame, in stream order, and the effect stream
  is last, so its values win on a shared channel.
- `song.inc`: the song, the effect and their headers.
- `caller.inc`: reset, NMI and controller code for the demo.
- `mistakes/`: the two deliberately wrong `sound_frame` routines. Do not copy
  them into a game.

The driver owns pulse 1, pulse 2 and the triangle (`$4000`-`$400B`).
`sound_init` writes `$07` to `$4015`, which also switches noise and DMC off,
and `$08` to both sweep registers. After that the driver leaves noise, DMC
and the frame counter to the caller. Call `sound_init` and `music_start`
once, then `sound_frame` once a frame. Call `sfx_play` (A = effect number)
between frames, never while `sound_frame` runs. All four change A, X, Y and
the flags. State takes 3
zero-page bytes and 56 bytes of BSS.

## Run the executable check

```sh
make verify ASM198X=/path/to/asm198x EMU=/path/to/emu198x-nes
```

or

```sh
python3 verification/verify.py --emulator /path/to/emu198x-nes --output /tmp/sfx-over-music
```

The check builds the four programs and runs each from reset in
`emu198x-nes --mcp`. It steps the CPU to every store `apu_flush` makes to an
APU register and reads the stored value from the accumulator. After each
`sound_frame` it reads the streams' positions. A goes down after frames 60 and
200 and comes up four frames later. A reference run of `demo.nes` with no
press gives the music on its own, and every claim compares a run with it,
frame by frame:

| Program | Measured |
|---|---|
| demo | Identical to the reference until the press. In frames 61-80 and 201-220, pulse 2 holds the 20 effect values, which the check works out from note names. Pulse 1 and the triangle match the reference throughout. The harmony stream's position matches the reference in every frame. From frames 81 and 221, pulse 2 matches the reference again. |
| custom | The same with pulse 1 carrying the effect; pulse 2 matches the reference in every frame. |
| wrong-paused | The effect is written, but the harmony stream stops for 21 frames per effect: the 20 effect frames and the frame in which the effect reads its end. It trails the reference by 21 frames after the first effect and 42 after the second. In frame 81, pulse 2 is silent. |
| wrong-order | The effect stream runs in RAM for 20 frames per press, but pulse 2 matches the reference in every frame. The effect never reaches the APU. |

The demo's checks are also run against both mistakes and must reject them.

`sound_frame` took 425-1004 CPU cycles per frame in the demo run, counted
from its first instruction to the return, without the 6-cycle `JSR`. That is
at most 3.4% of an NTSC frame. This is one song and one effect measured in
Emu198x, not a worst case.

Separate whole-frame runs of `demo.nes` and `wrong-paused.nes`, with the same
presses, save `demo.wav` and `wrong-paused.wav` for listening. Each WAV's
playback length matches the CPU time it covers to within 2 ms. Nobody has
checked by ear that the recordings sound as described; that is a separate
human check.

The retained [results](verification/evidence/results.json) give source,
program and tool identities and every observation. The
[trace](verification/evidence/trace.csv) lists every run's APU writes,
frame by frame. `--compare verification/evidence/results.json` requires a
fresh run to reproduce them. The record was made with the Asm198x 0.0.94 and
Emu198x 0.54.0 (`emu198x-nes`) releases on macOS (aarch64). CI rebuilds the
four programs and compares their bytes, and a separate job runs the check
with the same releases on Ubuntu.

## Limits

Emulator observations on one configuration: NTSC, NROM, rendering off. Not
original hardware, PAL or Dendy timing, other mappers, or listening. The
effect uses software volume and pitch steps; the driver does not support an
effect that uses a sweep unit, the noise channel or DMC.

## Sources

The technique follows two published descriptions; the code here is original.

- MetalSlime (credited in the compiled Nerdy Nights collection), "Nerdy
  Nights Sound, Part 5: Sound Data, Pointer Tables, Headers", from a series
  first posted on the NintendoAge forums in 2009; <https://nerdy-nights.nes.science/>. Music
  and effects are streams with per-stream state indexed by stream number,
  and the effect streams are processed last. Part 6 buffers APU writes in RAM
  and skips unchanged `$4003`/`$4007` writes.
- Lasse Öörni (Cadaver), "Building a musicroutine", section 2.9 (sound
  effects); <https://cadaver.github.io/rants/music.html>. Written for the
  C64: while an effect holds a voice, keep the music's timing and sequence
  position running.

Hardware: NESdev Wiki, [APU Pulse](https://www.nesdev.org/wiki/APU_Pulse)
(writing `$4003`/`$4007` restarts the sequencer),
[APU Sweep](https://www.nesdev.org/wiki/APU_Sweep) (muting with negate clear)
and [APU Triangle](https://www.nesdev.org/wiki/APU_Triangle) (the linear
counter). These are community hardware research.
