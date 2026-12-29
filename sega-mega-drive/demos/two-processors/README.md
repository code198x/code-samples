# Mega Drive two processors

A Mega Drive has two processors. The 68000 runs the game, and a Z80 with its own
8 KB of memory usually plays the sound. This cartridge runs a program on each:

1. The 68000 turns the screen red, copies the Z80's program into its memory and
   starts it.
2. The 68000 leaves a question in the Z80's memory.
3. The Z80 writes back an answer and plays a steady note.
4. The 68000 sees the right answer and turns the screen green.

If the screen stays red, the Z80 didn't answer.

## Build it

You need Asm198x 0.0.124 or later, and a Build198x whose `crt` command lists
`sega-mega-drive`. Run `make`, then load `two-processors.bin` as a cartridge.

## How the two programs share names

The Z80 sees its memory from `$0000`. The 68000 sees the same memory from
`$A00000`. `asm198x share` reads the labels in `sound.asm` and writes them to
`sound.inc` at the 68000's addresses, with `z80_` in front. So `question` in one
program is `z80_question` in the other. Change `sound.asm`, run `make`, and both
programs still agree.

## Checked

- **Emu198x 0.75.1:** green on the Japanese, American and European consoles, with
  the note playing on the American and European ones.
- **MAME:** the same on all three, and on an American console with Sega's own
  start-up ROM (picture only).
- **When it should fail:** changing the answer, or stopping the Z80's program,
  leaves the screen red in both emulators.

It hasn't been tried on a real console yet. The source is covered by the
repository's MIT licence, and holds no Sega code.
