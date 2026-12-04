# Re-record MSX drawing evidence on the Sony HB-10

Code Samples #423 found that the original bulk glyph upload reads $FF
when its buffer at $8000 is outside the 16 KB HB-10's RAM. The HB-10 is an
NTSC MSX1. Its frame fits the existing pixel model.

1. In `scripts/verify-drawing-foundations.py`, select the Sony HB-10 and
   place the bulk source at $F400. Its last byte is at $FBF7, clear of the
   VRAM readback at $C000–$EFFF, the small source at $F200 and the stack
   starting at $FEF0.
2. Verify the Darwin ARM64 archive and executable for Emu198x 0.48.3.
   Update the MSX pin and run both original callers with the pinned Asm198x.
3. Compare the native artefacts and both fixtures with the previous run.
   Run the six-system retained checks and their failure controls.

The Darwin ARM64 run passed all 16 positive calls. The completed wrong-slot
build failed 15 memory comparisons and five pixel comparisons. Both ROM
hashes, all 44 artefact bytes and the recorded call results matched the
previous run.
