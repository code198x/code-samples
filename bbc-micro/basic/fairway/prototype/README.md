# Fairway prototype

One route of the first full game planned for the BBC Micro, built to find out whether the idea is fun. It isn't course material: nothing here is taught yet, and the final game may replace all of it.

Two players share one ball. Each bids how few strokes they need to reach the mill, and the lowest bidder has to do it. After every three strokes, the other player hits the ball once, any way they like.

- **Bidding:** type a number and press RETURN. RETURN on its own lets the other player have it.
- **1 to 8:** hit the ball at 10 to 80 degrees
- **Space:** turn round
- **Any key:** stop the strength bar

Ice carries the ball on. A pit stops it, and halves the next stroke. The wind changes every time.

## The ideas being tested

- **Is the bid a gamble?** It should be tempting to bid lower than you'd like.
- **Is it fun to spoil someone else's shot,** and to have yours spoiled?
- **The picture is the map.** The program finds out what the ball has hit by asking the screen for the colour there, with `POINT`.

The game comes from crosse, played in the fields of northern France and Belgium. The [brief](https://github.com/code198x/docs/blob/main/platforms/bbc-micro/games/fairway/brief.md) has the sources.

## Build

`make` needs [Build198x](https://github.com/build198x/build198x) and writes `build/fairway.uef`, a tape for a Model B. Load it with `CHAIN ""`.

## What has been checked

Scripted players finished 19 routes on a Model B with MOS 1.20 and BASIC II in Emu198x's browser core. They bid 12, always hit at 40 degrees and pressed the bar a little early or late.

| The other player | Strokes needed, one entry a route |
|---|---|
| Barely touches the ball | 5, 6, 6, 6, 6, 7, 7, 8 |
| Aims for the pits | 5, 6, 6, 6, 6, 8, 8, 8, 8, 8, 8 |

Nobody has judged whether it's fun yet, and the tape hasn't been loaded on a real machine. In `MODE 1` the program leaves about 3K, so five routes and a computer player will need care.
