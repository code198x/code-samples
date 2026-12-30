# Water Car prototype

A two-day trial of a game for the MSX, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

You run a cliff railway powered by water. Two cars share a cable. Water in the top car makes it heavy enough to come down, and that pulls the other one up.

- **Space or button 1:** send the cars
- **Left and right:** choose a line, on day two

Cursor keys or a joystick in port 1 both work. Pressing up on the title goes straight to day two. The cartridge runs on the free [C-BIOS](https://cbios.sourceforge.net/) start-up ROM.

## The idea being tested

**The skill is choosing when to go.** The top car takes just the water it needs, and both cars stop by themselves.

- Every trip costs 6 units of water, plus 2 for each person going up, less 2 for each person coming down. Three people coming down and nobody going up is free.
- The cistern shows the cost before you send. White is what the trip will use, and red is what you're short of.
- Trains bring a crowd to the town every two hours, from 8 until 4. The next one's time is always on screen, so you can save water for it.
- People show how long they've waited. Blue is content, magenta with hands on hips is losing patience, and red and waving will walk off within about six seconds.
- After day one you choose a second spring, for more water all day, or bigger cisterns, to save more for the trains.
- Day two opens a second line above the first. The water its cars use runs down into the lower line's cistern.

An earlier version had you fill the car and brake it by hand. It was too hard, and making the brake easier didn't help, so it went.

Trains came later, for a different reason. When people only trickled in, pressing the button without looking did as well as thinking.

## Build

`make` needs [Asm198x](https://asm198x.github.io) and writes `build/water-car.rom`, a 32 KB cartridge. The converted art in `art/` is committed. To change it, edit `draw-art.py`, then run `make art` with Pillow installed. All the art, words and sounds are original.

## What has been checked

`make check CORE=<folder> BIOS=<file>` plays 38 days in Emu198x's browser core, on C-BIOS and a 50 Hz Toshiba HX-10. It takes a few minutes, and plays several days at once.

| Player | Day one, 72 fares needed | Day two, 76 needed |
|---|---|---|
| Thinks, and takes up to two seconds to decide | 74 to 83 | 80 to 103 |
| Sends as soon as anyone's aboard | 55 to 71 | 71 to 75 |
| Presses without looking | 52 | 68 to 69 |
| Only sends full cars | 48 | 0 |
| Works only one line | – | 6 to 43 |

These players read the game's memory, so they say whether it's balanced, not whether a person can follow it. At most 14 frames ran late in a day.

One person has played it. They found the version before this one challenging and thought it worked well. This one has quicker trips and fewer people walking off, and nobody has reported on it yet.

**Not checked:** a real MSX, and the balance at 60 Hz, where everything runs a fifth faster.

## Known limits

- Two days, and two improvements. The second spring earns slightly more than the bigger cisterns.
- On day two, someone who only ever sends full cars gets stuck. Each line waits for passengers the other one should be bringing, so nothing moves.
- The code for passengers' hats, which show where they get off, is still there but switched off.
