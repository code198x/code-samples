# Naptime prototype

One street of the first game planned for the Amstrad CPC, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

You're babysitting. The baby is forty metres tall and you have a tram. Tire the baby out, then get it to the park for a nap before its parents come home at six. Breakages come out of your pay.

- **Left and right:** drive the tram
- **Space or fire:** ring the bell

Cursor keys or a joystick both work.

## The idea being tested

**The arm comes down wherever the tram was.** You never control the baby. You choose where to tempt it, and that decides what gets flattened.

- Stay just out of reach and it shuffles after you. Walking tires it out.
- Let the tram get close and up goes an arm: your warning. Be somewhere else when it lands, with no building underneath.
- If nothing interesting happens, it gets bored and picks a building to play with. Ring the bell to change its mind.
- Dodge too often and it has a tantrum. Letting it catch the tram calms it down, but chewing is a rest, so you lose time.
- When it's tired enough, it falls asleep where it is. Make sure that's the park.
- Until it's sleepy, the flowers are for eating.
- You start with eight coins. A lost roof costs one and a flattened building costs two. No nap in the park means no pay at all.

## What playing it has shown

The first person to play it flattened the whole town, believing that was the point. That was a fair reading: nothing on screen said the buildings mattered, and every smash earned a joke and a giggle. So the pay was added, the jokes now mention the bill, the giggle became a falling tune, and the park has a "zZ" sign. Nobody has yet tried the new version without being told the rules.

The CPC suits this because it draws everything with the processor. The baby is redrawn a third at a time, so it wobbles along, and a toddler should. Two screen modes share the picture: sharp four-colour words above, sixteen colours below.

## Build

`make` needs [Asm198x](https://asm198x.github.io), a [Build198x](https://build198x.github.io) with `tape --machine amstrad-cpc`, and Python. It writes two versions of the same game:

- `build/naptime.cdt`: a tape for a CPC with its normal ROMs. On a 464, type `RUN"`, press RETURN, then any key. On a 6128, type `|TAPE` first. It takes a little over two minutes to load.
- `build/naptime.rom`: a replacement for the CPC's start-up ROM, for emulators without Amstrad's files.

The converted art in `art/` is committed. To change it, edit `draw-art.py`, then run `make art` with Pillow installed. All the art, words and sounds are original.

Once it has loaded, the game uses nothing from Amstrad's ROMs. There is no disc yet.

## What has been checked

`make check CORE=<folder>` plays whole afternoons on a CPC 464 in Emu198x's browser core:

| Babysitter | What happens | Buildings untouched | Pay |
|---|---|---|---|
| Does nothing | Still awake at six | 2 of 4 | 0 |
| Only rings the bell | Still awake at six | 3 of 4 | 0 |
| Races up and down | Asleep on top of the town | 2 of 4 | 0 |
| Smashes everything | Sent home at 4:01 | 0 of 4 | 0 |
| Goes to the park and feeds it trams | Still awake at six | 4 of 4 | 0 |
| Goes to the park and walks it there | Still awake at six | 4 of 4 | 0 |
| Careful | Nap in the park by 4:42 | 4 of 4 | 8 |

Each plays four times from slightly different starts, but the results barely differ, so these are seven tests rather than twenty-eight.

The tape was loaded through Amstrad's own ROMs on a CPC 464 in Emu198x and in MAME, and on a CPC 6128 in Emu198x. The game started and played each time. On the 464 in Emu198x, its memory matched the ROM version's exactly.

**Not checked:** a real CPC, or a 664.

## Known limits

- One street and one toy. An afternoon lasts under two minutes.
- The picture hitches when an arm lands or the baby chews. An afternoon misses up to 44 frames out of about 5,000.
- The careful babysitter wins every time with over an hour to spare, so it may be too easy once you know how.
