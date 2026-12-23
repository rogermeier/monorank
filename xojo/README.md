# Monorank for Xojo

One-dimensional chess as a native desktop app for macOS, Windows and Linux. See the [main README](../README.md) for the rules.

![The board of the Xojo version](../docs/images/xojo.png)

*The board as drawn by this project's code. The menus and buttons above it are not shown.*

## Running it

Open `Monorank.xojo_project` in [Xojo](https://www.xojo.com) and run it. The project is in Xojo's text format and uses API 2.0. It needs Xojo 2021r3 or later.

Before you build it for others, set your own bundle identifier in the macOS build settings (it is `com.example.monorank`) and add an app icon.

## Playing

- Click a piece to see where it can go, then click a square. Click a piece in your reserve to drop it.
- If a piece can't move, the message above the board says why.
- The menus choose who plays and the level.
- **Mark squares the opponent attacks** shows a red edge where the opponent could capture next move with a piece on the board. Drops aren't marked.

| Command | Shortcut |
| --- | --- |
| New Game | Command-N or Control-N |
| Undo Move | Command-Z or Control-Z |
| Hint | Command-I or Control-I |

The rules and strategy tips are in the Help menu.

## The project

| Item | What it does |
| --- | --- |
| `Engine` | Piece numbers, and moves packed into a single integer |
| `GamePosition` | The rules |
| `ComputerPlayer` | The search. It runs in a `Thread`, so the window stays responsive. |
| `ChessGame` | Selection, undo, move list and messages, with no drawing |
| `GameCanvas`, `HelpCanvas` | All the drawing |
| `Theme` | Colors and piece shapes |
| `MainWindow`, `HelpWindow` | Controls and menus |

The levels are in `MainWindow.UpdateDisplay`. Hard thinks for 1.2 seconds, so it plays better in a built app than in a debug run.

## Credits

Roger Meier, 2026. Written with Claude (Anthropic).
