# The Fifth Guest prototype

The first party of the first game planned for the MSX, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

You've sneaked into a grand hotel, where a very rich dog is having a birthday party. Take the cake from the top floor and get out of the front door. Then go back for the dog's present.

- **Left and right:** walk
- **Up:** take the stairs, ring a bell or pick up the cake
- **Space or button 1:** jump

Cursor keys or a joystick in port 1 both work. Pressing up on the title starts at the second trip, to try it on its own. The cartridge runs on the free [C-BIOS](https://cbios.sourceforge.net/) start-up ROM.

## The idea being tested

**Four guests on a floor make a crowd, and nobody notices a fifth.** An MSX draws at most four sprites on a line. The player is always the last in the list, so when four other people share the floor, the display leaves the player out. The host can't see you, and neither can you.

- While you're hidden, a white arrow above the crowd shows where you are. The title and the first time you vanish both say what's happening, because a first player read vanishing as being stuck behind the scenery.
- Bells bring the nearest three guests, and the host too. He counts towards the four.
- A jump shows your head over the crowd, so you can find yourself. The host can see it as well.
- Once the cake is gone, the host guards the front door and the dog follows you. The dog counts too.
- People on the stairs stand in the doorway, first on the floor they're leaving, then on the one they're reaching. They're drawn after you, so they never take your place on a line, and they don't count towards the four.

## The second trip

You can carry only one thing, so the present means going in and out again, past a host who now suspects something. The trip has to play differently, or carrying one thing at a time is only repetition.

- He's waiting by the front door, looking into the hotel. You arrive behind him, and when a guest comes down the stairs you vanish into the crowd and can slip past.
- He glances round twice as often.
- He has heard about the bells. A bell still brings the nearest three guests, but it brings him at once, running, and he looks about. Then he sends the gathering on its way: "MOVE ALONG, PLEASE." A crowd at a bell no longer hides you for long.

So a bell stops being a place to hide and becomes a way to send him somewhere else.

The program hides the player by counting people, because the display chip reports only the first crowded line in each frame. The check confirms that the two always agree.

## Build

`make` needs [Asm198x](https://asm198x.github.io) and writes `build/the-fifth-guest.rom`, a 32 KB cartridge. The converted art in `art/` is committed. To change it, edit `draw-art.py`, then run `make art` with Pillow installed. All the art, words and sounds are original.

## What has been checked

`make check CORE=<folder> BIOS=<file>` plays 64 visits in Emu198x's browser core, on C-BIOS 0.29 and a 50 Hz Toshiba HX-10. It takes about half an hour.

**First trip:**

| Player | Out with the cake |
|---|---|
| Stands still | 0 of 8 |
| Rushes | 1 of 8 |
| Rings each bell and waits for a crowd | 4 of 8 |
| Watches the host and uses the crowd | 7 of 8 |

**Second trip**, starting from the title with up:

| Player | Out with the present |
|---|---|
| Rushes | 0 of 8 |
| Plays as on the first trip | 0 of 8 |
| Never rings a bell | 7 of 8, in 28 to 138 seconds |
| Rings a bell, then slips away | 8 of 8, in about 22 seconds |

What worked on the first trip fails on the second. The player who plays as before keeps ringing the ground-floor bell to bring a crowd to the door, but the host sends it away each time. The second trip is also more predictable: the player who slips away wins in much the same way every time. These players read the game's memory, so they say nothing about whether a person can follow it.

The player was hidden for 55,223 frames over both trips, and in every one there were four others on the line. The check looks only at frames the game has finished drawing, because the emulator's frame can end partway through the game's. The game was late for at most two frames in a visit.

**Not checked:** a real MSX, a person playing it since the arrow and the messages were added, and the balance at 60 Hz, where everything moves a fifth faster.

## Known limits

- One party, two of its three trips, and one host. A good run of each trip takes about 22 seconds.
- Nothing yet carries over between trips but your tries and the clock.
- An emulator set to show every sprite gives the game away.
- The scenery has a few strips where a third colour was dropped.
