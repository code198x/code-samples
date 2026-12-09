# A sprite at any pixel

The programs for the five stages of the course [A sprite at any pixel](https://github.com/code198x/docs/blob/main/platforms/sinclair-zx-spectrum/courses/pixel-sprites/brief.md), the first piece of the layered Meteor Storm. The ship and the stars are the game's.

Each stage has five complete programs:

| File | What it is |
|---|---|
| `start.asm` | What the learner is given. It runs, and its challenge is not yet done. |
| `answer.asm` | The answer "Show me" reveals. |
| `other.asm` | A different correct answer, to prove the check does not look for one piece of code. |
| `wrong-*.asm` | A mistake a learner might plausibly make. |

| Stage | The learner changes |
|---|---|
| `carry-a-pixel` | A one-pixel shift into a three-pixel shift |
| `eight-positions` | Half a table of shifted copies into all eight |
| `screen-address` | A sloping line broken into three, into one unbroken line, by adding the missing part of the address |
| `find-a-pixel` | Every star drawn on one pixel, into each at its own place, by loading its column and row |
| `draw-the-ship` | Three ships that snap to the nearest byte, to each drawn with the copy that fits its column |
| `flip-to-move` | A ship that smears as it moves, into one that moves cleanly, by flipping it off before each move |

## Companion files

A stage's program holds only the part the stage is about. Finished routines are in `lib/`, and each program includes the ones it uses: `helpers.inc` (clear the screen, show two bytes large), `address.inc` (`pixel_address` and `next_row`), `plot.inc`, `starfield.inc` (`draw_stars`) and `flip.inc` (the `draw_ship` that flips pixels). `ship.inc` and `stars.inc` hold the data.

## Check

```sh
python3 art.py
python3 verification/check.py <asm198x> <emu198x-spectrum> <output folder>
```

`art.py` writes `ship.inc` and `stars.inc`. `check.py` assembles all 30 programs, runs each on a 48K Spectrum and applies its stage's check. A check reads the screen and memory, never the code. Every answer and second answer must pass. Every starting program and wrong answer must fail, with the message written for that mistake. Stage 5's check presses P and then O, and finds the ship by looking for its picture, so it does not depend on exact frame counts.

These checks run on the native emulator. The course's pages will run the same checks in the browser; that is not built yet.
