# Full House prototype

One scene of [Full House](https://github.com/code198x/docs/blob/main/platforms/sega-master-system/games/full-house/brief.md), built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

You are a ghost, and the theatre is your home. Tonight's play is terrible. Keep it going without anybody seeing you.

- **Pad:** float
- **Button 1:** hold. It steadies a wobbling wall, pushes a stuck moon and carries a forgotten sword.
- **Button 2:** boo. It startles whoever's nearest, and the spotlight swings to them.

## The idea being tested

The spotlight is where everyone's looking. The display already stores both halves of that rule for every tile on the screen: which of two palettes it uses, and whether it stands in front of the sprites. The light is the tiles using the bright palette. Cover is the tiles that stand in front. The program decides whether the ghost was seen by reading those two bits from its own copy of the picture.

## Build

`make` needs [Asm198x](https://asm198x.github.io) and writes `build/full-house.sms`, a 32 KB cartridge. The converted art in `art/` is committed. To change it, edit `draw-art.py`, then run `make art` with Pillow installed. All the art, words and sounds are original.

## What has been checked

`make check CORE=<folder>` plays the scene with four scripted players in Emu198x's browser core, on the first and second Master System models at 60 Hz and 50 Hz:

| Player | Still there at the end, of 16 |
|---|---|
| Stands still in the open | 0 |
| Fixes everything, ignores the light | 0 |
| Hides behind the tree throughout | 7 |
| Moves from cover to cover and fixes everything | 14 at 60 Hz, 9 at 50 Hz |

The game never missed a frame in any run. The results differ at 50 Hz because the wandering light meets the ghost at different moments.

The check needs a browser core with [this display fix](https://github.com/emu198x/sega-315-5124/pull/10) for the sky to look right. The fix doesn't affect the rules.

**Not checked:** a real console, a person playing it, and two players.

## Known limits

- One scene, one script and two actors.
- The light moves eight pixels at a time, with stepped edges.
- Everyone who leaves looks the same from behind.
