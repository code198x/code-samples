# SID hard restart

The maintained source for the SID Hard Restart pattern. Target: PAL C64,
loaded at $0801 and started with `RUN`. `make` builds `demo.prg`, which
plays 16 notes on voice 3, four of each pitch, with a hard restart two
frames before every note. It also builds the two deliberately broken
programs in `mistakes/`.

The contract is in `hard-restart.inc`. The caller sets `SID_VOICE` to the
voice's first register ($D400, $D407 or $D40E) before including it. The
routines write that voice's frequency, control and envelope registers
(+0, +1, +4, +5, +6) and three bytes of their own state. They never read
the SID. Pulse width, master volume, filter routing and the other voices
belong to the caller. Each routine changes A and the flags and keeps X and
Y. Nothing arbitrates with an interrupt handler that writes the same voice.

- `hr_instrument` stores the waveform (A), attack/decay (X) and
  sustain/release (Y) for the next note.
- `hr_gate_off` is the hard restart: attack, decay, sustain and release
  to 0, then the gate cleared. Call it a couple of frames before the note.
- `hr_note_on` writes the frequency, then the waveform with the gate set,
  then attack/decay, then sustain/release.

This is the older method Lasse Öörni (Cadaver) describes in "Building a
musicroutine", section 2.6.1 (https://cadaver.github.io/rants/music.html).
He says it works on PAL and NTSC machines. His "testbit" method (2.6.2),
which he says is reliable only on PAL, is not implemented or tested here.

The two mistakes are not for reuse:

- `mistakes/regate-in-place.asm` clears the gate and sets it again a few
  cycles apart, with no lead and no change to the envelope settings;
- `mistakes/gate-off-only.asm` clears the gate two frames early but keeps
  the instrument's envelope settings.

Run the executable check with:

```sh
python3 verification/verify.py --emulator /path/to/emu198x-c64 --output /tmp/sid-hard-restart
```

The emulator needs the C64 ROMs configured. The check boots each program
through the ROM with a typed `RUN` and:

- aims the routines at a RAM copy of a voice and checks which bytes change
  and that X and Y survive;
- samples ENV3 ($D41C) every 15 cycles around a note start, with the
  screen blanked, for a two-frame and a one-frame hard restart, the
  gate-off-only mistake, and sustain 14 re-gated in place;
- re-gates a sustain-15 note in place in nine programs, each clearing the
  gate one cycle later than the last, and checks which notes go silent;
- runs the demo, both mistakes and two edits of the demo (a plucked
  instrument, and the same with a one-frame lead), reads the ENV3 level
  each one logs per frame, and captures and measures their audio;
- checks the listing's byte and cycle counts for the three routines.

The retained [results](verification/evidence/results.json) give source,
program, audio and tool hashes and the measured values. They came from
the Asm198x 0.0.94 and Emu198x 0.57.0 releases (aarch64-apple-darwin),
model `pal`: a breadbin C64 with the 6581 SID. CI rebuilds the sixteen
programs with the pinned assembler and compares their bytes. All three
maintained programs also assemble byte for byte the same with ACME 0.97.

Measured on that configuration:

- With the hard restart, ENV3 read 0 on the last two frames of every note.
  The next attack started at once and reached peak within 2,190 cycles.
  The audio has a silent gap before each of the 15 later notes.
- Re-gated in place, seven of the 16 notes went silent: ENV3 read 0 from the
  second frame of notes 2, 4, 6, 8, 11, 13 and 15. The other nine held $FF.
- Of the nine neighbouring cycles, seven silenced the note: ENV3 held $FF
  for 33.1 ms after the gate was set, then fell to 0 and stayed there. On the
  other two, ENV3 read $FE just after the gate was set, and the note
  survived. With sustain 14 it never read below $EE.
- With the gate cleared early but the envelope kept, ENV3 had fallen only
  to $9B before each note. In the probe the attack began 33.0 ms after the
  gate was set; in the tune, all 15 later notes were still at $9B a
  frame after it. The emulator's rate counter had to wrap before the
  attack rate took effect.
- With decay 9 and sustain 4, the two-frame lead still reached 0 before
  every note, but on all 16 notes ENV3 had not started to fall one frame
  after `hr_gate_off`. With a one-frame lead, ENV3 read $75-$81 on the
  frame before each note.

The silent notes match a fault reported in 1988. Martin Walker's *Citadel*
diary (*Zzap!64* issue 41, September 1988) says an effect retriggered in
quick succession with sustain 15 could occasionally go completely silent,
and that sustain 14 or lower avoided it. reSID's envelope model describes
the envelope counter flipping from $FF to $00 and freezing there after a
release-then-attack at $FF.

The flip depends on the cycle the gate clears. At decay rate 0 the rate
counter matches every nine cycles. If a match is on its way when the gate
clears, the release steps the level to $FE first, and the attack then climbs
back to $FF instead of past it. Emu198x models that from 0.57.0. 0.55.0 and
0.56.0 silenced a note at any timing, and 0.54.0 silenced none.

The notes that fail also depend on where the counter was when the program
started. VICE 3.10 (x64sc, reSID 6581) gave notes 2, 4, 6, 9, 11, 13 and 15
in one run and other patterns in others. Its ENV3 logs for `demo.prg` and
`gate-off-only.prg` matched Emu198x's. Those runs aren't part of `verify.py`.

The three programs turn interrupts off. With the KERNAL's timer interrupt
left on, `wait_frame` sometimes missed raster line 255 and a note lasted
nine frames. `env_log` can't show that, so the recorder checks the length of
the demo's audio.

Nobody has listened to the recordings as part of this check, and none of
this has been measured on original hardware.

Hardware sources: MOS Technology, *6581 Sound Interface Device (SID)* data
sheet (register descriptions, ENV3, gate behaviour, Table 2 envelope
rates); Commodore, *Commodore 64 Programmer's Reference Guide* (1983),
PAL system frequency 0.98525 MHz.
