# Oh, Do Have It prototype

Two tables of the first game planned for the VIC-20, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

One biscuit is left. Take it without being seen.

| Table | Cartridge | Left, fire, right |
|---|---|---|
| 1. Gran's | `oh-do-have-it.rom` | Gran, your aunt, the vicar |
| 2. Next door | `next-door.rom` | Him, the lodger, her |

- **Up:** reach for the biscuit. Let go to freeze
- **Down:** pull back
- **Left, fire, right:** ask that person something

It needs a joystick and an unexpanded VIC-20, European or American. The cartridges call nothing in Commodore's ROMs.

## The idea being tested

**Eyes go to whoever is talking.** Asking a question is your only way to move them, and everyone looks at you while you ask.

- A raised eyebrow means someone is about to look round. A moving hand is caught quickly, and a still one only looks odd after a while.
- When the talk stops, heads turn to the biscuit.
- Being seen costs an excuse. After three, they say "Oh, do have it", and you have to say no.

### At Gran's

- Gran tells long stories but runs short. Your aunt is brief, until it's gossip. The vicar wants the biscuit too, and reaches for it whenever nobody is looking. Ask him something and he sits back.
- Ask the same person twice running and the whole table stares at you.

### Next door

Table 2 asks whether a second table can feel different, and not only look different. At Gran's, you can always freeze and wait. Next door that gets you caught.

- The couple finish each other's sentences. **Each interruption sends every eye across the biscuit.** A still hand survives one, but not two in quick succession.
- **Ask the other one "Is that right?"** Cross people go on for longer, so you get longer to reach. Do it three times and they have a row, and see nothing else at all.
- Let each line land first. Butt in too soon and you're told off.
- A row upsets their lodger, who then can't stop looking at the biscuit. Say something kind.
- The pot of tea is a clock. When it's empty, you go home without a biscuit.

## Build

`make` needs [Asm198x](https://asm198x.github.io) and writes both cartridges into `build/`, as plain 8 KB images for `$A000`. Both come from `oh-do-have-it.a`. `next-door.a` only switches table. Gran's has about 1,400 bytes free and next door about 140. The converted art in `art/` is committed. To change it, edit `draw-art.py`, then run `make art` with Pillow installed. All the art, words and sounds are original.

## What has been checked

`make check CORE=<folder>` plays 84 games in Emu198x's browser core, six for each kind of player. It uses `start.a`, a few instructions that stand in for Commodore's start-up ROM. Each game stops after six biscuits or about three minutes.

| At Gran's | Biscuits, on average |
|---|---|
| Does nothing | 0 |
| Grabs | 0 |
| Only asks Gran | 0 |
| Changes the subject at every eyebrow | 0 |
| Careful, with slow reactions | 2.7 |
| Careful, with quick reactions | 4.7 |

| Next door | Biscuits, on average |
|---|---|
| Does nothing | 0 |
| Grabs | 0 |
| Plays as at Gran's | 0 |
| Never stops asking | 0 |
| Stirs up rows, but ignores the lodger | 0 |
| Stirs with care, reacting in half a second | 6 |
| The same, reacting in 0.8 seconds | 0 |

Next door, all six games of each kind come out much the same, because the couple behave very regularly. Treat each row as about one result, not six.

The averages are the same on European and American models. Neither table ran late for a frame once tea began. Gran's also starts with Commodore's own ROMs.

One person has played Gran's, under its first name, *The Last Biscuit*. That changed because [a 2025 game](https://hytreofeth.itch.io/the-last-biscuit) already has it.

**Not checked:** a real VIC-20, whether the faces read clearly to a new player, or whether a person enjoys table 2.

## Known limits

- The habits don't change from tea to tea. Later teas only give you less warning.
- At Gran's, someone who pulls right back at every eyebrow makes no progress, and nothing hurries them. Next door, the pot does.
- Next door has three stories, then they come round again.
- Once you know how to start a row, every tea next door goes much the same way.
- The American versions run about a fifth faster.
