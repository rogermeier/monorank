# Monorank

**Chess with one dimension: 14 squares in a row, and no way around.**

![Monorank in a web browser](docs/images/web.png)

People like to say that someone is "playing 3D chess", or even 4D chess, but nobody ever explains what that would look like. That made me ask a different question: **what would *1D* chess look like?** And could it be both challenging and fun to play?

Monorank is my answer. It started as a conversation with Claude (Anthropic), and grew from a web page into five versions, the last of them in 8080 assembly for an Altair 8800 from the 1970s.

## Play it

Download [`web/index.html`](web/index.html) and open it in a browser. There is nothing to install.

## The problem with one dimension

On a single row, nothing can go around anything else. Pieces jam, the queen and the rook become the same piece, and trades quickly empty the board. Monorank deals with this in two ways:

1. **The pieces differ in how they handle being blocked.** The rook stops at the first piece in its way. The bishop glides over everything on the other color. The knight leaps.
2. **Captured pieces change sides.** You can drop them back on any empty square, as in shogi. You can't go around a wall, but you can land behind it, and every trade also arms your opponent.

## Rules

The starting position. White moves to the right and Black to the left:

| 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 |
|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| ♔ | ♖ | ♘ | ♗ | ♙ |   |   |   |   | ♟ | ♝ | ♞ | ♜ | ♚ |

| Piece | How it moves |
| --- | --- |
| King | One square either way, never into check |
| Rook | Any distance until something blocks it |
| Knight | Leaps exactly two or three squares, over anything in between |
| Bishop | Any distance along its own color, passing over anything on the other color. Only a piece on its own color blocks it, and that includes your own pieces. |
| Pawn | One square forward, and captures the same way. Becomes a rook on the far end square. |

- **Captures and drops:** a piece you take goes into your reserve in your color. Instead of moving, you may drop a reserve piece on any empty square, even to give check or checkmate. A pawn can't be dropped on the far end square.
- **Winning:** checkmate wins. There is no stalemate: if you have no legal move, you lose.
- **Draw:** the same position three times is a draw.

Moves are written with square numbers: `N3-6` moves the knight, `B4x10` captures, and `P@7` drops a pawn on square 7. `+` is check and `#` is checkmate.

### Strategy tips

1. **Fear the knight most.** A rook's check can be blocked by a drop, but nothing blocks a knight.
2. **Give your king some air.** It starts in the corner with your own rook on its only exit.
3. **Watch your king's color.** Each bishop starts on the enemy king's color, and only pieces on that color block it.
4. **Count what a trade gives away.** Every piece you lose comes back as a drop.
5. **Save your drops for checks.** A piece in reserve threatens every empty square at once.

As White, avoid opening with `N3-6` or `B4x10`. Those two lost nearly every computer test game.

## Is it any good?

The first layout we tried was broken: White won every test game with the same opening. So we had the computer scan 432 starting layouts and play the most promising ones against itself.

- **It has real openings.** In the chosen layout, three of White's five first moves held up about evenly in the test games. The other two are traps.
- **Skill matters.** Looking 5 moves ahead scored 91% against looking 2 ahead.
- **The balance isn't settled.** White may have a small advantage. We haven't played enough strong games to tell.

## The versions

| Folder | Version | Runs on |
| --- | --- | --- |
| [`web`](web) | JavaScript, in a single HTML file | Any modern web browser |
| [`xojo`](xojo) | Native desktop app in Xojo | macOS, Windows, Linux |
| [`python`](python) | Python, in a text terminal | Anything with Python 3.8 or later |
| [`mbasic`](mbasic) | Microsoft BASIC-80 (MBASIC 5.21) | CP/M, such as an Altair 8800 |
| [`altair`](altair) | 8080 assembly, without an operating system | Altair 8800 |

Every version plays by the same rules, and has a computer opponent at three levels, hints, undo and marks for attacked squares.

### Web

One file with no libraries, to play locally or put on a website. The picture at the top shows it. [More about the web version](web)

### Xojo

A native desktop app, with a drawn board, resizable windows and dark mode. [More about the Xojo version](xojo)

![The board of the Xojo version](docs/images/xojo.png)

*The board as drawn by the Xojo version's code. The menus and buttons above it are not shown.*

### Python

This version introduced the ASCII design that the Altair versions share. It uses only plain characters and VT100 codes. Color is optional, and it can also run line by line on any terminal. [More about the Python version](python)

![The Python version in color](docs/images/python-color.png)

### MBASIC

The same screen in BASIC. On a 2 MHz 8080, a move at the Medium level takes about a minute, so bring some patience. [More about the MBASIC version](mbasic)

![The MBASIC version in color](docs/images/mbasic-color.png)

### Altair 8800

The full game in 8.6 KB of 8080 assembly, on the bare machine. It works with the 88-SIO and 88-2SIO serial cards, and Medium replies in about 5 seconds. [More about the Altair version](altair)

![The Altair version on a monochrome terminal](docs/images/altair-mono.png)

## Others who asked the same question

Monorank isn't the first one-dimensional chess, and the earlier ones are worth a look:

- **Martin Gardner** described one in his column in the July 1980 issue of *Scientific American*, with a king, knight and rook for each side on 8 squares. It is small enough to solve by computer: White forces mate on move 6. The [Chess Variant Pages](https://chessvariants.org/shape.dir/onedim.html) describe it.
- **Parton's Linear Chess** is played on a row of 21 squares. It is described on the same page.
- **[Mono-dimensional Chess](https://chessvariants.com/shape.dir/monodimchess.html)** by Luiz Campos has pieces of its own.
- **[Doc Pop's One-Dimensional Chess](https://docpop.itch.io/1d-chess)** (2018) is played on 16 squares. It is the closest relative of Monorank I know of: its bishops also travel along every other square.

What sets Monorank apart is the drops, which come from shogi.

## Credits and license

Roger Meier, 2026. Written with Claude (Anthropic).

Released under the [MIT License](LICENSE).
