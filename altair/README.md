# Monorank — One-Dimensional Chess for the Altair 8800

Chess on a single row of 14 squares, in 8080 assembly for the MITS Altair 8800, played on a VT100-style serial terminal in **color or monochrome**. You can play against the computer at three levels, or against another person. The whole program is 8,615 bytes.

Nothing can go around anything else on one row, so the pieces differ in how they deal with being blocked. Captured pieces change sides, and can be dropped back on any empty square. The [main README](../README.md) tells the story behind the game.

![Monorank on a color terminal](../docs/images/altair-color.png)

On a monochrome terminal it looks like this:

![Monorank on a monochrome terminal](../docs/images/altair-mono.png)

White has capital letters and Black has small ones. Dark squares are filled with dots.

## What you need

| Item | Requirement |
| --- | --- |
| Machine | An Altair 8800 (or a clone such as the Altair 8800 Mini), or the SIMH `altairz80` simulator |
| Serial card | MITS **88-SIO** (ports `00h`/`01h`) or **88-2SIO** (ports `10h`/`11h`), chosen with the sense switches (see below) |
| Terminal | VT100-compatible, 80 x 24. Color is optional. |
| Memory | 32 KB of RAM starting at address `0000h`. The program changes itself at start-up to suit the serial card, so it must run from RAM, not ROM. |

## Choosing the serial card

The program reads the front-panel **sense switches** once, when it starts. Set them **before** you run it:

| Sense switch A8 (bit 0) | Serial card | Ports (status / data) |
| --- | --- | --- |
| 0 (down) | 88-SIO | `00h` / `01h` |
| 1 (up) | 88-2SIO | `10h` / `11h` |

The other sense switches are ignored. If nothing appears on the terminal, check the switch setting first. The program doesn't initialize the 88-2SIO, so the card must already be set up.

## Running it

### On real hardware

So far this version has been tested in simulators only. Reports from real machines are welcome.

Load `monorank.hex` (Intel HEX) or `monorank.bin` at address `0000h`, then run from address `0000h`. Set sense switch A8 for your serial card (see above), and connect your terminal to that card.

### In the simulator

With [SIMH `altairz80`](https://github.com/simh/simh) installed:

```sh
./run.sh            # 88-2SIO (uses run.ini)
./run.sh --88sio    # 88-SIO  (uses run_88sio.ini)
```

If `altairz80` is not on your `PATH`, point the script at it:

```sh
ALTAIRZ80=~/local/bin/altairz80 ./run.sh
```

`run.ini` and `run_88sio.ini` configure an 8080 CPU, a 2 MHz clock to match a real Altair, the sense switches (`d SR`) and the ports of the chosen card.

### Starting a game

Press `1` for a color terminal or `2` for a monochrome one, such as a VT100 or VT320. You start as White against the Medium level.

## Controls

| Key | Action |
| --- | --- |
| Left / Right arrow | Move the cursor |
| `Space` or `Return` | Choose a piece, then the square it goes to |
| `P` `N` `B` `R` | Choose a piece from your reserve to drop |
| `4-6`, `P@7` | Type a move instead, ending with `Return` |
| `Esc` | Cancel the selection |
| `U` | Undo your last move and the computer's answer |
| `H` | Hint |
| `A` | Show or hide attack marks |
| `G` | New game |
| `S` | Change sides: White, Black, two players. Starts a new game. |
| `L` | Change the level: Easy, Medium, Hard |
| `?` / `T` | Rules / strategy tips |
| `Control-L` | Draw the screen again |
| `Q` | Quit |

These marks appear above and below the board:

| Mark | Meaning |
| --- | --- |
| `!!!` | The opponent could capture here next move with a piece on the board (drops aren't marked) |
| `===` | The selected piece |
| `***` | The selected piece can go here |
| `---` | The last move |
| `[ ]` | The cursor |

## Rules

| Piece | How it moves |
| --- | --- |
| K King | One square either way, never into check |
| R Rook | Any distance until something blocks it |
| N Knight | Leaps exactly two or three squares, over anything in between |
| B Bishop | Any distance along its own color, passing over anything on the other color. Only a piece on its own color blocks it, and that includes your own pieces. |
| P Pawn | One square forward, and captures the same way. Becomes a rook on the far end square. |

- **Setup:** `K R N B P . . . . P B N R K`. White moves toward 14 and Black toward 1.
- **Captures:** a piece you take goes into your reserve in your color.
- **Drops:** instead of moving, you may drop a reserve piece on any empty square, even to give check or checkmate. A pawn can't be dropped on the far end square.
- **Winning:** checkmate wins. There is no stalemate: if you have no legal move, you lose.
- **Draws:** the same position three times is a draw. So is a game that reaches 160 moves, counting both sides.

## The computer player

The computer looks ahead with an alpha-beta search and follows captures beyond that, so that it doesn't stop in the middle of a trade.

| Level | How far it looks | Typical reply at 2 MHz |
| --- | --- | --- |
| Easy | 1 move, with a lot of randomness | 1 second |
| Medium | 3 moves, counting both sides | 5 seconds |
| Hard | As far as it gets in 6,000 positions | 35 seconds |

To make Hard think longer or shorter, change the `6000` in the `levels` table near the end of `monorank.asm` and assemble it again.

## Building from source

The source is `monorank.asm`. Assemble it with [asm8080](https://github.com/begoon/asm8080), which writes both `monorank.hex` and `monorank.bin`:

```sh
./build.sh
```

If `asm8080` is not on your `PATH`:

```sh
ASM=~/local/bin/asm8080 ./build.sh
```

The `.hex` and `.bin` files here were built from this source with asm8080.

## Memory map

| Address | Contents |
| --- | --- |
| `0000h` | The program |
| `3000h` | The board and all variables |
| `3100h` | The search, one page for each move looked ahead |
| `4500h` | The list of legal moves |
| `4B00h` | The stack, growing down from `5000h` |
| `5000h` | The screen, as it should be and as it is on the terminal |
| `7000h` | The history of the game |
| `7FFFh` | End |

The program keeps two copies of the screen and sends only the characters that differ. A move usually takes well under 1 KB, which keeps it usable on a slow serial line.

## Credits

- Roger Meier, 2026. Written with Claude (Anthropic).
- Earlier one-dimensional chess games include those of Martin Gardner (1980) and [Doc Pop](https://docpop.itch.io/1d-chess) (2018).
- Dropping captured pieces comes from shogi.
