# Wet Cement prototype

One screen of a possible first game for the Atari ST, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

You've just laid a perfect square of cement in the middle of town. Keep it perfect until it sets. The mayor opens it in 100 seconds, and wants at least 90% of it without a mark.

- **Hold and rub** to smooth out marks.
- **Click on people** to stop them. They go back the way they came, so catch them early.
- **Click on pigeons** to scare them off.
- **Pick up the ball** and drop it somewhere else. The child will follow it.
- **The dog** thinks rubbing is a game. It follows your hand, so lead it out of the square.

## The idea being tested

**You can't guard it and mend it at the same time.** While you smooth one corner, nobody's watching the others.

- Cement gets paler as it dries. Pale cement has set: nothing can mark it, and any mark already in it stays for good.
- Rubbing makes a patch wet again, so it needs another 32 seconds to set.
- When the mayor arrives, a crowd walks across. Anything still wet gets trodden on.

The main question is whether the rubbing is satisfying or a chore. The second is whether people notice what the colours mean.

The ST suits this because marks are drawn once and stay in the picture. It has no hardware sprites, but only the things that move need redrawing.

## Build

`make` needs [Asm198x](https://asm198x.github.io) 0.0.123 and [Build198x](https://build198x.github.io) 0.14.2, or later. It writes two files:

- `build/cement.st`: a disk that starts by itself, for an ST with a colour monitor and at least 512 KB. It's one-sided, so any ST drive can read it.
- `build/cement.rom`: the same game in place of the ST's own ROM, for an emulator without TOS.

The disk is an ordinary one, with a standard ST program in its `AUTO` folder. TOS can load a program anywhere, but the game only runs at one address, so `tos-start.asm` moves it there first. After that, the game uses nothing from TOS.

The converted art in `art/` is committed. To change it, edit `draw-art.py`, then run `make art` with Pillow installed. All the art, words and sounds are original.

## What has been checked

`make check CORE=<folder>` plays whole rounds in Emu198x's browser core, at about a person's speed:

| Player | Perfect at the end, five rounds |
|---|---|
| Does nothing | 21% to 29% |
| Only turns people back | 73% to 80% |
| Only rubs out marks | 35% to 48% |
| Does both | 89% to 95% |
| Does both, but leaves marks made in the last 34 seconds | 88% to 91% |
| Does both, slowly | 83% to 92% |

Five rounds each shows the order, not exact odds.

With `EMUTOS=<image>` it also starts the disk on a 520ST and a 1040ST, in European and American versions, using [EmuTOS](https://emutos.sourceforge.io).

The disk also starts on Atari's own TOS: 1.00 and 1.04 in Emu198x, and 1.00, 1.02 and 1.04 in MAME.

**Not checked:** a real ST.

## Known limits

- The game slows down when the square is crowded and you're rubbing. The worst round missed 176 frames out of about 5,000.
- One square and one timetable. Only the places people come from change.
- It needs a colour monitor, and doesn't check for one.
