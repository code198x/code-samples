# The Fifth Guest prototype

One scene of the first game planned for the MSX, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

You've sneaked into a grand hotel, where a very rich dog is having a birthday party. Take the cake from the top floor and get out of the front door.

- **Left and right:** walk
- **Up:** take the stairs, ring a bell or pick up the cake
- **Space or button 1:** jump

Cursor keys or a joystick in port 1 both work. The cartridge runs on the free [C-BIOS](https://cbios.sourceforge.net/) start-up ROM.

## The idea being tested

**Four guests on a floor make a crowd, and nobody notices a fifth.** An MSX draws at most four sprites on a line. The player is always the last in the list, so when four other people share the floor, the display leaves the player out. The host can't see you, and neither can you.

- Bells bring the nearest three guests, and the host too. He counts towards the four.
- A jump shows your head over the crowd, so you can find yourself. The host can see it as well.
- Once the cake is gone, the host guards the front door and the dog follows you. The dog counts too.

The program hides the player by counting people, because the display chip reports only the first crowded line in each frame. The check confirms that the two always agree.

## Build

`make` needs [Asm198x](https://asm198x.github.io) and writes `build/the-fifth-guest.rom`, a 32 KB cartridge. The converted art in `art/` is committed. To change it, edit `draw-art.py`, then run `make art` with Pillow installed. All the art, words and sounds are original.

## What has been checked

`make check CORE=<folder> BIOS=<file>` plays 32 visits in Emu198x's browser core, on C-BIOS 0.29 and a 50 Hz Toshiba HX-10:

| Player | Out with the cake |
|---|---|
| Stands still | 0 of 8 |
| Rushes | 1 of 8 |
| Rings each bell and waits for a crowd | 5 of 8 |
| Watches the host and uses the crowd | 7 of 8 |

The player was hidden for 22,861 frames, and in every one there were four others on the line. The game was late for at most one frame in a visit.

**Not checked:** a real MSX, a person playing it, and the balance at 60 Hz, where everything moves a fifth faster.

## Known limits

- One scene and one host. A perfect run takes about 22 seconds.
- An emulator set to show every sprite gives the game away.
- The scenery has a few strips where a third colour was dropped.
