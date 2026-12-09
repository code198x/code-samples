# Meteor Storm art prototype

The finished layer-4 game (`checkpoints/finished`) with the look from the [art board](https://github.com/code198x/docs/blob/main/platforms/sinclair-zx-spectrum/games/meteor-storm/art-board/README.md), so the look can be judged moving. It is a prototype for the owner to play, not a teaching checkpoint.

## What changed

- A starfield behind the storm, on the title and on the result.
- New pictures for the ship, the meteor and the star, and a flame under the ship while boosting.
- A blue status panel: time, score and speed on one line, and a track below that fills as the course's events begin.
- Our own font in place of the ROM's.
- Colour bands down the play area.
- A title with the name in large letters.
- No key strip along the bottom.

## What did not change

Play. The course, the speeds, the hit boxes and the scoring are the finished game's. `verification/fly.py` proves it: it steers along the safe route the finished game is checked with, using ordinary key presses, and the ship finishes alive at normal speed and while boosting.

Meteors are still one size. Three sizes, each with its own hit box, change the course and come next.

## Build and check

```sh
python3 art.py
asm198x --dialect pasmonext --cpu z80 --tapbas meteor-storm.asm -o meteor-storm.tap
python3 verification/fly.py <asm198x> <emu198x-spectrum> <output folder>
```

`art.py` writes `assets.inc`: the sprites, the font, the title's name and the star positions. The course comes from the game's own `assets.py`.

Keys: O and P steer, hold Space to boost, Q quits to the title, R retries.
