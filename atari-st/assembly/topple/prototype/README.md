# Topple prototype

One room of the first game planned for the Atari ST, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it. *Topple* is a working title: other games already use it, so the finished game will have a new name.

Your family is trying for the domino record, in a house with a cat. Stand dominoes in a line from the start to the bell, then push the first one. The record is 60 in one go.

- **Hold and drag** to stand dominoes up. You can carry twelve, then you go back to the box.
- **Click the red domino** to push, once the line reaches the bell.
- **Click the cat** to pick it up. Let go to put it down.

## The idea being tested

**Everything you stand up can fall.** A longer line scores more and has more to lose.

- The cat comes to see whatever you're doing. It walks through your line, or sits beside it and raises a paw.
- A gap stops an accident from spreading. Every gap has to be filled before the push, with the cat awake.
- You can carry the cat away and it'll sulk for a while. Carry it too often and it gets the zoomies.
- The round always ends with the push, even when you run out of time, so you always get to watch something fall.

The screen never mentions gaps until a bad accident. The question was whether people would think of them first. The first person to play it didn't: they left gaps by accident. The full game needs to show what a gap does, such as by pointing one out when it stops a fall.

The ST suits this because the mouse puts each domino exactly where you want it. A domino is drawn once and stays put, so there can be a hundred with no hardware sprites. Each one also plays a note, so a long line plays a tune as it falls.

## Build

`make` needs [Asm198x](https://asm198x.github.io) and Python. It writes two files:

- `build/topple.st`: a bootable disk image for an ST with a colour monitor and at least 512 KB.
- `build/topple.rom`: the same game in place of the ST's own ROM, for an emulator without TOS.

After loading, the game uses nothing from TOS. The converted art in `art/` is committed. To change it, edit `draw-art.py`, then run `make art` with Pillow installed. All the art, words and sounds are original.

## What has been checked

`make check CORE=<folder>` plays whole rounds in Emu198x's browser core, at about a person's speed:

| Player | Beat the record | Dominoes lost to the cat, each round |
|---|---|---|
| Does nothing | 0 of 5 | none |
| Takes the short way | 0 of 5 | 0 to 256 |
| Leaves no gaps | 0 of 5 | 296 to 334 |
| Leaves no gaps, moves the cat | 2 of 5 | 25 to 333 |
| Leaves gaps | 2 of 5 | 47 to 177 |
| Leaves gaps, moves the cat | 3 of 5 | 25 to 226 |

Five rounds each shows the order, not exact odds.

With `EMUTOS=<image>` it also starts the disk on a 520ST and a 1040ST, in European and American versions, using [EmuTOS](https://emutos.sourceforge.io).

**Not checked:** a real ST or Atari's own TOS. Only one person has played it.

## Known limits

- One room, one cat, and only plain dominoes.
- The game slows down while several lines fall at once. A round misses up to 201 frames out of about 5,000.
- It needs a colour monitor, and doesn't check for one.
- The disk starts the game but shows no files in GEM.
