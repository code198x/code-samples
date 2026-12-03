# Rebuild the Copper lesson disk

1. Build `commodore-amiga/assembly/meet-the-machine/unit-07/copper.asm` twice with the website's pinned Asm198x and Build198x releases. Compare both outputs and check the executable and disk hashes against the capture manifest.
2. Replace the tracked `copper.adf` with the reproduced disk. Inspect the changed filesystem header bytes and run the capture's public verification.
3. Run the website's artefact builder on the resulting checkout. Verify that it stages the reproduced disk without changing any tracked file in the lesson. Check the rest of the checkout for separate artefact drift.
