# Run a cassette program on the Amstrad CPC464

Load the tape and press A. The program first displays **PRESS A** and
then adds **YOU PRESSED A**. The
[prompt](evidence/prompt.png) and [response](evidence/result.png) show both
steps.

## Run the capture

From the code-samples root, use a CPC464 OS/BASIC 1.0 ROM named
`cpc464.rom` under Emu198x's firmware directory
(`~/.emu198x/roms/amstrad-cpc/` by default). Use the Amstrad CPC Emu198x
binary and run:

```sh
python3 _capture/capture.py amstrad-cpc/verification/cassette/capture/captures.json \
  --emu /path/to/emu198x-amstrad-cpc
```

The runner cold-boots the PAL CPC464 (64 KiB) with the bundled CDT in
the cassette slot. It types `RUN"PRESSA"` and presses Return again at the
firmware's tape prompt. The capture waits for the cassette load, takes the
first screenshot, then types A and takes the second. Images go to
`website/public/images/verification/amstrad-cpc/cassette/` in the sibling
website checkout.

## Rebuild the tape

`press-a.asm` uses `TXT OUTPUT` at `&BB5A` to print characters and
`KM WAIT CHAR` at `&BB06` to wait for a key. See the firmware jump block in Bruckmann, Englisch, Gerits and Steigers,
*The Anatomy of the CPC's* (First Publishing, 1986; a Data Becker book), and in Bruckmann,
Englisch and Gerits, *CPC 464 Intern* (Data Becker, 1985).

From this directory, build with Asm198x and master with Kevin Thacker's
[2CDT](https://github.com/reidrac/cpc-mastering/tree/7664847d3fc335afef1d3deceecdf39c6cc57e14/2CDT).
The capture itself uses the bundled tape.

```sh
asm198x --dialect pasmonext --cpu z80 press-a.asm -o press-a.bin
2cdt -s 0 -n -F 2 -L 0x4000 -X 0x4000 -r PRESSA press-a.bin press-a.cdt
```

## Verification

The retained frames were captured with `emu198x-amstrad-cpc` 0.48.8 from
Emu198x revision `1ca7ef5a41e2a5793945b291f03c76537aea503b` using the
32 KiB CPC464 OS/BASIC 1.0 image with SHA-256
`00960d9bf75b2b90856c970f1aa078e1e2aa028b2c104f1dded0262f5d37b15e`.
A second run reproduced both PNGs byte for byte. Substituting B for A left
the screen at the prompt. The program executes from cassette on this
specific configuration. [Readiness tracker](https://github.com/code198x/docs/issues/3)
