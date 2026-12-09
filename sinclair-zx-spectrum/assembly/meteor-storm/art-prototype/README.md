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

## What changed in play

- **Rocks come in three sizes,** each with its own hit box. Of the course's 100 rocks, 49 are medium, 25 small and 26 large. A rock touches the ship when it is within 9, 12 or 16 pixels across, by size.
- **Every rock that falls past the ship scores 10.** A lost flight now scores for how far it got.

The course's positions, speeds and timing are the finished game's.

`verification/fly.py` finds a safe route from a model that knows each size's hit box, steers along it with ordinary key presses, and requires the ship to finish alive at normal speed and while boosting. It does not prove that each box matches its picture.

`verification/boxes.py` does that comparison. For each rock size it runs three tests at every offset between rock and ship: a plain box round each picture, the game's inset box, and a pixel test. It counts where they disagree and writes a map.

| Rock | Offsets the game calls a hit | Hits where no pixel touches | Pixels touch and the game says miss |
|---|---|---|---|
| Small | 255 | 20 | 97 |
| Medium | 414 | 28 | 134 |
| Large | 682 | 55 | 134 |

About one hit in thirteen is unfair: the game says hit and no pixel touches. They all sit in the same place, beside the ship's nose, because the ship is a triangle and its box is a rectangle. The misses are forgiving and are deliberate.

A second, narrower box for the nose removes almost all the unfair hits: 0 for small rocks, 1 for medium and 7 for large, with a few more grazes let through. The game has not been changed; that is the owner's decision.

## Build and check

```sh
python3 art.py
asm198x --dialect pasmonext --cpu z80 --tapbas meteor-storm.asm -o meteor-storm.tap
python3 verification/fly.py <asm198x> <emu198x-spectrum> <output folder>
```

`art.py` writes `assets.inc`: the sprites, the font, the title's name and the star positions. The course comes from the game's own `assets.py`.

Keys: O and P steer, hold Space to boost, Q quits to the title, R retries.
