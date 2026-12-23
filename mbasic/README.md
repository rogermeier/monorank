# Monorank for MBASIC

One-dimensional chess in Microsoft BASIC-80 (MBASIC 5.21) for CP/M, written with the Altair 8800 in mind. See the [main README](../README.md) for the rules.

![The MBASIC version in color](../docs/images/mbasic-color.png)

## Which file?

Both files are the same game. MBASIC shows the free memory when it starts.

| File | What it is | Free memory needed |
| --- | --- | --- |
| `MONORANK.BAS` | With comments, for reading and editing | about 20 KB |
| `MONORNKC.BAS` | Compact: no comments or extra spaces | about 15 KB |

Both are plain text with CR+LF line endings. Load one with `LOAD "MONORANK"` and type `RUN`.

## Displays

The program asks for the display when it starts:

| Display | For |
| --- | --- |
| 1 | A VT100-compatible terminal with color, 80 x 24 |
| 2 | The same without color, such as a VT100 or VT320 |
| 3 | Any terminal or teletype, line by line |

![The plain text display](../docs/images/mbasic-plain.png)

It also asks for a random seed. Any number will do; a different one gives a different game.

## Commands

| Type | To |
| --- | --- |
| `4-6` | Move from square 4 to square 6 (`B4-6` and `B4X10` work too) |
| `P@7` | Drop a pawn from your reserve on square 7 |
| `H` / `U` | Get a hint / undo |
| `A` | Show or hide attack marks |
| `N` | Start a new game, and choose sides and level again |
| `S` | Draw the screen again |
| `?` / `Q` | Show the rules / quit |

## Thinking time

Measured by counting clock cycles of an 8080 at 2 MHz. The computer prints a dot for each move it considers.

| Level | Typical | Longest seen |
| --- | --- | --- |
| Easy | 20 seconds | about 1 minute |
| Medium | 75 seconds | about 10 minutes |
| Hard | 4 minutes | about 22 minutes |

A hint takes about as long as a Medium move. For a much faster opponent on the same machine, see the [assembly version](../altair).

## Where it runs

- **MBASIC 5.21 under CP/M:** tested with the original interpreter in an emulator.
- **[MBASIC-2025](https://github.com/avwohl/mbasic):** a modern interpreter in Python. Tested with releases 1.0.998 to 1.0.1071. Some lines are written the way they are to avoid bugs in the older ones.

A game ends in a draw after 120 moves, counting both sides, to save memory. You can raise `MX` near the top of the program if you have room.

## Credits

Roger Meier, 2026. Written with Claude (Anthropic).
