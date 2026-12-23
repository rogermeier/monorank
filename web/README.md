# Monorank for the web

One-dimensional chess in a single HTML file. See the [main README](../README.md) for the rules.

![Monorank in a web browser](../docs/images/web.png)

## Running it

Download `index.html` and open it in a browser, or upload it to a website as it is. Nothing needs to be installed, and nothing runs on a server.

The only thing it loads from outside is a font from Google Fonts. Without it, for example offline, the page uses Helvetica or Arial and everything still works.

## Playing

- Click a piece to see where it can go, then click a square. Click a piece in your reserve to drop it.
- If a piece can't move, the message above the board says why.
- The menus choose who plays (White, Black or two players) and the level (Easy, Medium, Hard).
- **Undo** takes back your last move and the computer's answer. **Hint** suggests a move.
- **Mark squares the opponent attacks** shows a red edge where the opponent could capture next move with a piece on the board. Drops aren't marked.
- On a phone, the board stands upright.

The strategy tips have their own address: add `#strategy-tips` to the page's address to link to them.

## The code

It is plain JavaScript without libraries or a build step, in two parts:

1. **The engine:** the rules and the computer player. It doesn't touch the page, so it can be ported or run on its own, for example in Node.js. The other versions started from here.
2. **The page:** drawing, clicks and running the game.

| Level | How far the computer looks |
| --- | --- |
| Easy | 1 move, with a lot of randomness |
| Medium | 3 moves, counting both sides |
| Hard | As far as it gets in 1.2 seconds |

The levels are in the `LEVELS` table near the top of the second part.

## Credits

Roger Meier, 2026. Written with Claude (Anthropic).
