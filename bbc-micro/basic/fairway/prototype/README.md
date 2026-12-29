# Fairway prototype

One route of the first full game planned for the BBC Micro, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

You and the Micro share one ball, or two people can play. Each bids how few strokes they need to reach the mill, and the lowest bidder has to do it. After every three strokes, the other one hits the ball once, any way they like.

- **Bidding:** type a number and press RETURN. RETURN on its own lets the other one have it.
- **1 to 8:** hit the ball at 10 to 80 degrees
- **Space:** turn round
- **Any key:** stop the strength bar

Go over the woods and under the bridge. Close to a wood, only a steep shot clears it. Ice carries the ball on. A pit stops it, and only 50 degrees or steeper gets out. The wind changes every time.

## What changed in version 2

The first version was judged only fair by one person taking both sides. Its ground was so gentle that 40 degrees was always a good enough shot, and there was nobody to outwit. This version adds the Micro as a rival, and ground that needs different shots.

## The ideas being tested

- **Is the bid a gamble?** It should be tempting to bid lower than you'd like.
- **Is it fun to spoil someone else's shot,** and to have yours spoiled?
- **The picture is the map.** The program finds out what the ball has hit by asking the screen for the colour there, with `POINT`.

The game comes from crosse, played in the fields of northern France and Belgium. The [brief](https://github.com/code198x/docs/blob/main/platforms/bbc-micro/games/fairway/brief.md) has the sources.

## Build

`make` needs [Build198x](https://github.com/build198x/build198x) and writes `build/fairway.uef`, a tape for a Model B. Load it with `CHAIN ""`.

## What has been checked

The Micro played both sides on a Model B with MOS 1.20 and BASIC II in Emu198x's browser core. It finished four routes, in 6, 8, 9 and 9 strokes, so it bids from 7 to 11. That is a small sample.

Nobody has judged version 2 yet, and the tape hasn't been loaded on a real machine. In `MODE 1` it leaves only about 500 bytes, so the full game won't fit this way: it needs a smaller screen mode, or its routes kept apart from the program.
