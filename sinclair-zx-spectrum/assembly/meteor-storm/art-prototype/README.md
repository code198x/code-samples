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

- **Rocks come in three sizes,** each with its own hit box. Of the course's 100 rocks, 49 are medium, 25 small and 26 large. A rock touches the ship's wings when it is within 9, 12 or 16 pixels across, by size, and its nose when five pixels nearer.
- **Every rock that falls past the ship scores 10.** A lost flight now scores for how far it got.

The course's positions, speeds and timing are the finished game's.

`verification/fly.py` finds a safe route from a model that knows each size's hit box, steers along it with ordinary key presses, and requires the ship to finish alive at normal speed and while boosting. It does not prove that each box matches its picture.

`verification/boxes.py` does that comparison. For each rock size it runs three tests at every offset between rock and ship: a plain box round each picture, the game's own test, and a pixel test. It counts where they disagree and writes a map.

The ship is a triangle, so one rectangle fits it badly. With a single box, about one hit in thirteen landed where no pixel touched, always beside the nose. The owner chose on 9 December 2026 to give the ship two boxes: a narrow one for the nose and a full-width one, starting six pixels lower, for the wings.

| Rock | Hits where no pixel touches, one box | With two boxes | Pixels touch and the game says miss |
|---|---|---|---|
| Small | 20 of 255 | 0 of 195 | 137 |
| Medium | 28 of 414 | 1 of 354 | 167 |
| Large | 55 of 682 | 7 of 622 | 146 |

The misses are forgiving and deliberate.

Stars had the opposite fault. One wide box collected a star before the ship reached it: 190 of its 558 pickup offsets had the star's square clear of the ship. The owner noticed this in play on 9 December 2026. A star now uses the same two-box shape, sized so that only 2 of 340 pickup offsets are clear of the ship.

The comparison is made from the same pictures and box numbers the program is built from. It does not run the program, so it does not prove the assembly applies them correctly; the flight check shows only that a safe route still exists.

## Build and check

```sh
python3 art.py
asm198x --dialect pasmonext --cpu z80 --tapbas meteor-storm.asm -o meteor-storm.tap
python3 verification/fly.py <asm198x> <emu198x-spectrum> <output folder>
```

`art.py` writes `assets.inc`: the sprites, the font, the title's name and the star positions. The course comes from the game's own `assets.py`.

Keys: O and P steer, hold Space to boost, Q quits to the title, R retries.
