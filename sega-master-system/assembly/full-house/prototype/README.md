# Full House prototype

One scene of [Full House](https://github.com/code198x/docs/blob/main/platforms/sega-master-system/games/full-house/brief.md), built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

You are a real ghost, and you've been given the part of the ghost. Don't tell anybody.

- **Pad:** float
- **Button 1:** hold it to drop to the floor and put on a pair of boots
- **Button 2:** boo

A lamp hangs from the curtain above your next spot. While it's red, stay out of sight. When it turns green, be seen.

On cue, flying brings people in off the street, and flying higher brings them in faster. It also makes the house wonder how you do it. Four question marks is a warning, and after that somebody runs. Standing in boots calms everyone down. The seats along the bottom are the score.

## The idea being tested

The spotlight is where everyone's looking. The display already stores both halves of that rule for every tile on the screen: which of two palettes it uses, and whether it stands in front of the sprites. The light is the tiles using the bright palette. Cover is the tiles that stand in front. The program decides whether the house can see the ghost by reading those two bits from its own copy of the picture.

## Why it changed

The first version had you secretly fix a terrible play while hiding from the audience. That was too close to [*The Show Must Go On!*](https://www.digipen.edu.sg/showcase/student-games/the-show-must-go-on), a DigiPen student game from 2017. This version keeps the theatre and the light, and replaces the story, the aim and the main decision.

## Build

`make` needs [Asm198x](https://asm198x.github.io) and [Build198x](https://build198x.github.io) 0.14.1 or later, and writes `build/full-house.sms`, a 32 KB cartridge.

The drawings are the PNGs in `art/`. Build198x turns them into the console's tiles, screen maps and palettes. Three of them are black-and-white masks rather than drawings:

- `stage-front.png` and `curtain-front.png` mark the tiles that stand in front of the sprites, which is where the ghost can hide.
- `dark.png` marks the tiles that are drawn bright but shown dark until the light reaches them.

To change the art, edit `draw-art.py` and run `make art` with Pillow installed. That redraws every PNG, so don't edit those by hand if you want to keep the changes. All the art, words and sounds are original.

## What has been checked

`make check CORE=<folder>` plays the scene with scripted players in Emu198x's browser core. The house starts with 8 of its 16 seats filled.

| Player | Seats filled at the end |
|---|---|
| Never turns up | 0 |
| Hides behind the tree throughout | 0 |
| Flies without a break | 4 |
| Wears boots for every cue | 8 |
| Beginner: notices late, hides late, often forgets the boots | 13 |
| Knows the rules but reacts slowly | 14 |
| Plays well | 16 |

The first, fourth, fifth and last were run on the first and second Master System models at 60 Hz and 50 Hz. The others ran on the first model at 60 Hz. The game never missed a frame.

One person has played it. They found it worked but was hard, so this version is easier than the one they played.

The check needs a browser core with [this display fix](https://github.com/emu198x/sega-315-5124/pull/10) for the sky to look right. The fix doesn't affect the rules.

**Not checked:** a real console, and whether the easier version suits a new player.

## Known limits

- One scene, one script and two actors.
- The light moves eight pixels at a time, with stepped edges.
- Everyone who comes in or leaves looks the same from behind.
