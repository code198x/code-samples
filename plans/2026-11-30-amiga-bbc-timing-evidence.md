# Re-record Amiga and Acorn timing evidence

1. Compare game-loop and collection replays across the exact emulator
   revisions that changed the results, with byte-identical guest programs.
2. Re-run both sample families with 0.48.5. Check update budgets, rejection of
   the negative controls and the new capture hashes.
3. Refresh the affected verification records and the capability manifest and
   run their evidence checkers before publishing.

## Exact revision replays

| Revision | Game loop, over-budget updates in 30 fields | Game loop, unpaced updates in 10 fields | Collection PCM frames |
| --- | ---: | ---: | ---: |
| Amiga before the 68000 clock correction | 5 | 3421 | 90095 |
| Amiga bbb1919b3, 68000 instruction costs | 6 | 3294 | 91054 |
| Amiga af0703c27, bus access placement | 6 | 3294 | 91054 |
| Amiga 41a1211d9, interrupt sequence | 6 | 3294 | 91054 |
| Amiga efe3396e2, CIA E-clock waits | 6 | 3219 | 91054 |
| Amiga 60cb5ca9a, CIA decode and wait phase | 6 | 3219 | 86261 |
| BBC before b17918fe2, nominal native frame budget | 10 | 191 | 87221 |
| BBC before 227acecc2, raw CRTC frame event | 10 | 220 | 91054 |
| BBC 227acecc2, monitor retrace | 10 | 205 | 87220 |

All rows use unchanged guest programs and firmware. The Amiga loop's
unpaced sample is sensitive to corrected 68000 and CIA access clocks.
The Amiga audio endpoint moves again when CIA accesses end at the corrected
E-clock phase. BBC startup and input are driven by native frame requests.
The move from every CRTC event to simulated monitor retrace changes when
the same boot and input sequence is sampled.

The current 0.48.5 release reproduces each last row, including the full
Amiga and BBC WAV bytes from the corresponding historical replay. The
collection screenshots remain byte-identical. The held-input and
disabled-collection controls pass. Both loops produce 30 normal and
recovered updates and reject the unpaced control. Retain the new capture
as a measurement of each current emulator configuration.

## Electron collection audio

The parent of 31e7e1dc2 reproduces the old full WAV digest. The child,
which corrects the stock Electron's ROM paging while introducing the Plus 3,
reproduces the v0.45.0 WAV digest. On the same built sample, the first
nonzero PCM sample moves from 44911 to 44910, and 49 of the original
3984 nonzero samples change value. The runtime introduction of Plus 3
and the later CPU crate switch preserve that waveform byte for byte.

The exact native-frame change b17918fe2 accounts for the later shift.
The 0.48.5 waveform is the entire v0.45.0 PCM shifted six samples later,
with zero substituted at the edges. Guest programs, firmware and
screen captures match across the replays. The current run
still rejects the disabled-collection control. Re-record the current
audio and move the excerpt start with the six-sample capture shift.
