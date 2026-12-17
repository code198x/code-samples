# Oh, Do Have It prototype

One table of the first game planned for the VIC-20, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

Gran, your aunt and the vicar have come to tea. One biscuit is left. Take it without being seen.

- **Up:** reach for the biscuit. Let go to freeze
- **Down:** pull back
- **Left, fire, right:** ask Gran, your aunt or the vicar something

It needs a joystick and an unexpanded VIC-20, European or American. The cartridge calls nothing in Commodore's ROMs.

## The idea being tested

**Eyes go to whoever is talking.** Asking a question is your only way to move them, and everyone looks at you while you ask.

- A raised eyebrow means someone is about to look round. A moving hand is caught quickly, and a still one only looks odd after a while.
- When the talk stops, heads turn to the biscuit.
- Gran tells long stories but runs short. Your aunt is brief, until it's gossip. The vicar wants the biscuit too, and reaches for it whenever nobody is looking. Ask him something and he sits back.
- Ask the same person twice running and the whole table stares at you.
- Being seen costs an excuse. After three, they say "Oh, do have it", and you have to say no.

## Build

`make` needs [Asm198x](https://asm198x.github.io) and writes `build/oh-do-have-it.rom`, a plain 8 KB cartridge image for `$A000`. About 1,400 bytes are free. The converted art in `art/` is committed. To change it, edit `draw-art.py`, then run `make art` with Pillow installed. All the art, words and sounds are original.

## What has been checked

`make check CORE=<folder>` plays 36 games in Emu198x's browser core. It uses `start.a`, a few instructions that stand in for Commodore's start-up ROM. Each game stops after six biscuits or about three minutes.

| Player | Biscuits, on average |
|---|---|
| Does nothing | 0 |
| Grabs | 0 |
| Only asks Gran | 0 |
| Changes the subject at every eyebrow | 0 |
| Careful, with slow reactions | 2.7 |
| Careful, with quick reactions | 4.7 |

The averages are the same on European and American models. The game never ran late for a frame once tea began. It also starts with Commodore's own ROMs.

One person has played it, under its first name, *The Last Biscuit*. That changed because [a 2025 game](https://hytreofeth.itch.io/the-last-biscuit) already has it.

**Not checked:** a real VIC-20, or whether the faces read clearly to a new player.

## Known limits

- One table, and the habits don't change from tea to tea. Later teas only give you less warning.
- Someone who pulls right back at every eyebrow makes no progress, and nothing hurries them.
- The American version runs about a fifth faster.
