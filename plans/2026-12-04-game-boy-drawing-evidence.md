# Re-record Game Boy drawing evidence on Emu198x 0.48.3

Code Samples #423 found that the Game Boy caller turns the LCD off as it
clears VRAM. The readiness check now treats `NoFrame` as an early return
and waits for the caller's mailbox with a bounded retry.

1. Verify the released Darwin ARM64 Game Boy executable against the
   archive checksum and producer source lock. Keep Asm198x at its existing
   pinned version.
2. Update the Game Boy entry in the drawing foundations toolchain and
   run the native verifier against the positive and wrong-slot builds.
3. Compare the new memory, pixel and fixture hashes against the retained
   Game Boy results. Run the six-system retained evidence check.

The Darwin ARM64 run passed all 17 positive calls. The completed wrong-slot
build failed 15 memory comparisons and five pixel comparisons. Both ROM
hashes, all native artefact bytes and the recorded call results matched
the previous run. MSX remains on its existing pin pending board qualification.
