# Orchard prototype: round 2

A native Z80 trial of one round of Orchard, the proposed first Spectrum assembly
game. It exists to answer one question from the
[brief](https://github.com/code198x/docs/blob/main/platforms/sinclair-zx-spectrum/games/orchard/brief.md)'s
stress passes: does the magpie make "when to bank" a real choice? It is not an
agreed game and not a lesson sequence.

Sixteen apples drop from a fixed table at 2 pixels a frame. O and P move the
basket, which holds six. Reaching the cart with fruit banks it, and a full
basket banks one extra. Five bruises cost one of three baskets. When the basket
holds four or more, the magpie wakes, hops to the basket's column, darkens two
cells of earth and lands 40 frames later. A basket under the shadow on that
frame loses one apple.

## Build and run

Run from this directory, with Asm198x on PATH:

```sh
asm198x --dialect pasmonext --cpu z80 --tapbas orchard.asm -o orchard.tap
emu198x-spectrum --machine spectrum_48k --tape orchard.tap --autoload-tape --scale 3
```

The target is stock PAL 48K hardware. Code starts at 32768.

## What it leaves out, and where it differs from the brief

- Only round 2: no pears, rotten apples, faster fruit or other rounds.
- No art board yet, so every picture is a placeholder. The basket never looks
  heaped; a red border says it is full.
- The brief borrows the ROM's frame clock and prints with a ROM routine. This
  uses its own IM 2 interrupt and copies letters from the ROM's font, so that a
  snapshot runs without the ROM's system variables.
- Catches are settled as each fruit moves, before the magpie, where the brief
  puts the magpie first.
- The result screen shows the fruit banked and stolen as numbers. The game
  itself would not.
- Fruit turn black in the ground row, and nothing is measured for flicker.

## Scripted play

```sh
python3 verification/play.py --emulator /path/to/emu198x-spectrum --output build
```

Each player is a fixed rule played without reaction time (a trip includes the bank at the round's end), through the keyboard
and whole frames, reading the game's state and never writing it. A real player
will do worse than each of these.

Run on 9 December 2026 with Emu198x-Spectrum and Asm198x release builds of
7 December 2026:

| Player | Banked | Caught | Bruised | Stolen | Dives | Trips |
|---|---|---|---|---|---|---|
| Stays put | 0 | 1 | 14 | 0 | 0 | 0 |
| Holds for six, ignores the magpie | 18 | 16 | 0 | 0 | 4 | 3 |
| Holds for six, side-steps shadows | 18 | 16 | 0 | 0 | 4 | 3 |
| Holds for six, runs from shadows | 15 | 13 | 3 | 0 | 5 | 3 |
| Banks at five | 14 | 14 | 2 | 0 | 2 | 3 |
| Banks at four | 13 | 13 | 3 | 0 | 2 | 4 |
| Banks at three | 12 | 12 | 4 | 0 | 0 | 4 |
| Plays to four, then sits still | 1 | 10 | 5 | 5 | 5 | 1 |

What the runs show:

- **The magpie never hits a player who is simply playing.** The shadow marks
  where the basket was. Forty frames later the basket has left for the next
  apple. A player who ignores the magpie banks the most the round allows.
- **Reacting to the magpie costs fruit.** Running from each shadow loses three
  apples that ignoring it would have caught.
- **Holding for six beats every earlier bank.** The table's quiet moments come
  after the sixth and twelfth apples, so only that player gets a free trip.
- **The dive itself works.** A basket that sits still under the shadow loses an
  apple each time.

These are the stress pass's finding B1, measured. They rest on one table and on
players with no reaction time. Whether a person feels hunted is for native play.
