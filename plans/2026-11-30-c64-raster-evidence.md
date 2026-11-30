# Resolve the C64 raster evidence discrepancies

1. Trace the transition case at IRQ entry, the final sprite register store
   and the later raster read in both engines.
2. Review the raster-split screenshots at their native capture boundaries.
3. Correct the sample descriptions, keep the genuine observations and run
   the dual-emulator fixtures and their mutation controls.

## Sprite transition

The identical transition PRG runs an empty-band interval from guest count
60 to 119. The PAL traces for guest counts 63 through 69 give the following
instruction-entry positions in the first band. Each position is raster
line and CPU cycle as reported by that engine.

| Instruction boundary | Emu198x 0.48.5 | VICE 3.10 |
| --- | --- | --- |
| Handler first PHA | 32:14 | 32:11 |
| Final STA $D015 | 33:53 | 33:50 |
| LDX after STA | 33:57 | 33:54 |
| LDA $D012 | 33:61 | 33:58 |
| STA to sample buffer | 34:02 | 33:62 |

Each engine takes 102 cycles from handler entry to the final register
store. The three-cycle entry difference already exists before the handler
executes. The second-band positions agree. The guest stores 34 and 33
because the first-band raster read straddles the line boundary. The final
sprite-register write is on line 33 in both engines.

Reproduce with the verifier's transition binary. Break at `mux_irq` and
the four consecutive instructions starting at the last `STA $D015`.
In Emu198x, read `machine.raster_line`, `machine.cycle_in_line` and the
`mux_frames` byte before each step. In VICE, use monitor `trace exec`
checkpoints at those instruction addresses, conditional on the matching
guest-count range. The monitor prints line, cycle and register state.

## Mid-line split

For split 131, the host previously read the foreground count, rendered
two more native frames and saved the resulting frame. VICE saved its draw
buffer at raster line 256 at independent counts 20, 23 and 26. The
Emu198x parent and child of b17918fe2 agree on the position of all 49
overlapping guest colour writes. The change altered which fields the
capture observer reached.

The verifier now measures the counter at the Emu198x screenshot. At the
matched VICE draw-buffer phase one guest count earlier, every per-column
blue transition agrees for all three captures on each standard. The old
unaligned captures fail the same comparison on both PAL and NTSC. The
fresh run checked 12 baseline and 48 maintained captures, and rejected
12 missing-colour controls. All seven guest program hashes match their
previous values. The sprite verifier checked 44 captures and rejected
the missing-X-high-bit control, with all ten original program hashes.
