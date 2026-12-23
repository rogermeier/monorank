# Monorank for Python

One-dimensional chess in a text terminal. See the [main README](../README.md) for the rules.

![The Python version in color](../docs/images/python-color.png)

## Running it

It needs Python 3.8 or later and nothing else.

| Command | What you get |
| --- | --- |
| `python3 monorank.py` | Full screen, in color if possible |
| `python3 monorank.py --mono` | Full screen for a VT100, without color |
| `python3 monorank.py --color` | Full screen in color, whatever the terminal says it is |
| `python3 monorank.py --plain` | Line by line, for any terminal or teletype |

The full screen takes 80 x 24 characters. Color is off by default if `TERM` starts with `vt`, as for a VT100 or VT320, or if `NO_COLOR` is set. The Windows version of the keyboard code hasn't been tested yet.

## Playing on the full screen

| Key | Action |
| --- | --- |
| Left / Right arrow | Move the cursor |
| `Space` or `Return` | Choose a piece, then the square it goes to |
| `P` `N` `B` `R` | Choose a piece from your reserve to drop |
| `4-6` | Type a move instead, ending with `Return` |
| `Esc` | Cancel the selection |
| `U` / `H` | Undo / hint |
| `A` | Show or hide attack marks |
| `G` | New game |
| `S` | Change sides: White, Black, two players. Starts a new game. |
| `L` | Change the level: Easy, Medium, Hard |
| `?` / `T` | Rules / strategy tips |
| `Q` | Quit |

With `--plain`, type moves such as `4-6` or `P@7`, or `HELP` for the commands.

## The ASCII design

```
      !!!       !!!                      attacked by the opponent
     ======================
        +  |_|_|  _  ..^..               the squares
       (K) .|R|. /N| .(B).
       /_\ ./_\. /_\ ./_\.
     ======================
       [1]   2    3    4                 numbers, [ ] is the cursor
       ---  ***  ===                     last move, can go here, selected
```

It is meant to work on any system, and the Altair versions use it too:

- Only printable ASCII is used, with the control codes of a VT100.
- Every meaning has a character of its own, so nothing depends on color, bold or reverse.
- White has capital letters and Black has small ones. Dark squares are filled with dots.
- Only the characters that change are sent, which keeps it usable on a slow serial line.

Part 3 of `monorank.py` begins with the full description.

## Credits

Roger Meier, 2026. Written with Claude (Anthropic).
