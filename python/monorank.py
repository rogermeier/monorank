#!/usr/bin/env python3
"""MONORANK: chess with one dimension, for the terminal.

Roger Meier, 2026
Written with Claude (Anthropic)

Earlier one-dimensional chess games include those of Martin Gardner (1980)
and Doc Pop (2018). Dropping captured pieces comes from shogi.

    python3 monorank.py            full screen, in color if possible
    python3 monorank.py --mono     full screen for a VT100, without color
    python3 monorank.py --plain    line by line, for any terminal or teletype

It needs Python 3.8 or later and nothing else. The full screen takes 80 x 24.

The file has four parts:
    1. THE ENGINE     the rules and the computer player
    2. THE GAME       moves so far, move list, messages
    3. THE SCREEN     the ASCII design, drawn with VT100 codes
    4. THE PROGRAM    keys, commands and the two ways to play

Parts 1 and 2 print nothing. Part 3 begins with a description of the ASCII
design, meant as the pattern for versions on other systems.
"""

import argparse
import os
import random
import sys
import time

# =====================================================================
# PART 1: THE ENGINE
#
# PIECES are small integers. White is positive and Black is negative:
#     1 pawn   2 knight   3 bishop   4 rook   5 king   0 empty square
#
# SIDES are 1 for White and -1 for Black. White moves up the board and
# Black moves down, so a side is also the direction its pawns move, and
# piece * side is positive when the piece belongs to that side.
#
# SQUARES are 0 to 13 in the code and 1 to 14 on the screen.
#
# MOVES are packed into one integer: source + 16 * target + 256 * drop.
# For a drop from the reserve, source is FROM_RESERVE and drop is the kind
# of piece. For any other move, drop is 0.
# =====================================================================

PAWN, KNIGHT, BISHOP, ROOK, KING = 1, 2, 3, 4, 5
WHITE, BLACK = 1, -1
SETUP = "KRNBP....pbnrk"
SQUARES = len(SETUP)
LAST = SQUARES - 1
FROM_RESERVE = 15
LETTERS = ".PNBRK"
NAMES = ["", "pawn", "knight", "bishop", "rook", "king"]
VALUES = [0, 100, 300, 300, 500, 0]  # what a piece is worth to the computer
MATE = 1000000
INFINITY = 1000000000

# How each kind of piece moves: the distances, and whether it slides on.
# The pawn is missing because its direction depends on its side.
STRIDES = {
    KNIGHT: ((-2, 2, -3, 3), False),
    BISHOP: ((-2, 2), True),  # two at a time keeps it on its own color
    ROOK: ((-1, 1), True),
    KING: ((-1, 1), False),
}


def pack_move(source, target, drop=0):
    return source + 16 * target + 256 * drop


def unpack_move(move):
    """Return (source, target, drop)."""
    return move & 15, (move >> 4) & 15, move >> 8


def side_name(side):
    return "White" if side > 0 else "Black"


class Position:
    """One position, and the rules for changing it."""

    def __init__(self, setup=SETUP):
        # Capitals are White, small letters are Black, dots are empty.
        self.board = [
            LETTERS.index(c.upper()) * (WHITE if c.isupper() else BLACK) for c in setup
        ]
        # Captured pieces waiting to be dropped, as counts for each kind.
        self.reserve = {WHITE: [0] * 5, BLACK: [0] * 5}
        self.side = WHITE  # the side to move

    def copy(self):
        other = Position()
        other.board = self.board[:]
        other.reserve = {side: counts[:] for side, counts in self.reserve.items()}
        other.side = self.side
        return other

    def key(self):
        """A value that is the same whenever the same position comes up."""
        return (tuple(self.board), tuple(self.reserve[1]), tuple(self.reserve[-1]), self.side)

    def generate_moves(self):
        """List every move, without checking for check.

        legal_moves() does that. The search uses this faster list and simply
        notices when a king is taken.
        """
        board, side = self.board, self.side
        moves = []
        for source in range(SQUARES):
            kind = board[source] * side
            if kind <= 0:
                continue
            if kind == PAWN:
                target = source + side
                if 0 <= target <= LAST and board[target] * side <= 0:
                    moves.append(source + 16 * target)
                continue
            strides, slides = STRIDES[kind]
            for stride in strides:
                target = source + stride
                while 0 <= target <= LAST:
                    if board[target] * side <= 0:  # empty, or the opponent's
                        moves.append(source + 16 * target)
                    if board[target] or not slides:
                        break
                    target += stride

        # Drops: any reserve piece on any empty square, except that a pawn
        # can't go on the far end square, where it would have no move left.
        far = LAST if side > 0 else 0
        reserve = self.reserve[side]
        for kind in range(PAWN, KING):
            if reserve[kind]:
                for target in range(SQUARES):
                    if not board[target] and not (kind == PAWN and target == far):
                        moves.append(FROM_RESERVE + 16 * target + 256 * kind)
        return moves

    def make_move(self, move):
        """Play a move. Returns what unmake_move() needs to take it back."""
        board, side = self.board, self.side
        source, target, drop = move & 15, (move >> 4) & 15, move >> 8
        captured = board[target]
        if drop:
            moved = 0
            board[target] = drop * side
            self.reserve[side][drop] -= 1
        else:
            moved = board[source]
            # A captured piece changes sides. Kings are only ever captured
            # inside the search, and never go into the reserve.
            if captured and abs(captured) != KING:
                self.reserve[side][abs(captured)] += 1
            board[source] = 0
            board[target] = moved
            # A pawn reaching the far end becomes a rook.
            if moved * side == PAWN and target == (LAST if side > 0 else 0):
                board[target] = ROOK * side
        self.side = -side
        return moved, captured

    def unmake_move(self, move, undo):
        moved, captured = undo
        source, target, drop = move & 15, (move >> 4) & 15, move >> 8
        side = self.side = -self.side
        if drop:
            self.reserve[side][drop] += 1
        else:
            if captured and abs(captured) != KING:
                self.reserve[side][abs(captured)] -= 1
            self.board[source] = moved
        self.board[target] = captured

    def can_take_king(self, moves):
        king = -KING * self.side
        board = self.board
        for move in moves:
            if board[(move >> 4) & 15] == king:
                return True
        return False

    def in_check(self, side):
        """Is this side's king attacked? Ask if the opponent could take it."""
        saved, self.side = self.side, -side
        attacked = self.can_take_king(self.generate_moves())
        self.side = saved
        return attacked

    def legal_moves(self):
        """The moves a player may make. If there are none, they have lost."""
        side, legal = self.side, []
        for move in self.generate_moves():
            undo = self.make_move(move)
            if not self.in_check(side):
                legal.append(move)
            self.unmake_move(move, undo)
        return legal

    def attacked_squares(self, side):
        """The squares a side attacks with the pieces on the board.

        Unlike generate_moves(), this includes squares with the side's own
        pieces, because those are protected. Drops are not counted.
        """
        attacked = set()
        for source in range(SQUARES):
            kind = self.board[source] * side
            if kind <= 0:
                continue
            strides, slides = STRIDES.get(kind, ((side,), False))
            for stride in strides:
                target = source + stride
                while 0 <= target <= LAST:
                    attacked.add(target)
                    if self.board[target] or not slides:
                        break
                    target += stride
        return attacked


class TimeUp(Exception):
    """Raised inside the search when the time limit is reached."""


class Computer:
    """Chooses moves by looking ahead."""

    CAPTURE_DEPTH = 4  # extra captures to follow once the depth runs out

    def __init__(self, position, seen, max_depth, seconds, noise):
        # max_depth  how many moves to look ahead, counting both sides
        # seconds    the time limit, or 0 for none
        # noise      up to this many random points are added to each move's
        #            score, which varies the games and weakens the easy levels
        self.pos = position.copy()
        self.seen = seen
        self.max_depth = max_depth
        self.deadline = time.monotonic() + seconds if seconds else 0
        self.noise = noise
        self.nodes = 0
        self.score = 0
        self.depth = 0

    def choose(self):
        """Return the best move, or None if there is none."""
        pos = self.pos
        ranked = pos.legal_moves()
        if not ranked:
            return None
        # Search 1 move ahead, then 2, then 3 and so on. Each round starts
        # with the best move of the one before. If time runs out, the answer
        # of the last complete round still stands.
        try:
            for depth in range(1, self.max_depth + 1):
                alpha = -INFINITY
                results = []
                for move in ranked:
                    undo = pos.make_move(move)
                    times = self.seen.get(pos.key(), 0)
                    score = 0  # what a third repetition is worth: a draw
                    if times < 2:
                        # Moves within `noise` of the best need a true score,
                        # because luck might still put them first.
                        score = -self.search(
                            depth - 1, -INFINITY, self.noise - alpha, 1, self.CAPTURE_DEPTH
                        )
                        # Discourage going back to an earlier position.
                        if times and abs(score) < MATE / 2:
                            score -= 60
                    pos.unmake_move(move, undo)
                    results.append((score + random.random() * self.noise, score, move))
                    alpha = max(alpha, score)
                results.sort(key=lambda result: -result[0])
                ranked = [move for _, _, move in results]
                self.score, self.depth = results[0][1], depth
                if abs(self.score) > MATE / 2:
                    break  # a forced win or loss
        except TimeUp:
            pass
        return ranked[0]

    def evaluate(self):
        """Judge the position without looking ahead. Good is positive."""
        pos = self.pos
        side = pos.side
        score = 0  # from White's point of view until the last line
        for i, piece in enumerate(pos.board):
            if piece > 0:
                score += VALUES[piece]
                if piece == PAWN:
                    score += 5 * i  # 5 points for each step forward
            elif piece < 0:
                score -= VALUES[-piece]
                if piece == -PAWN:
                    score -= 5 * (LAST - i)
        # A piece in reserve counts 10% extra, since it can land anywhere.
        white, black = pos.reserve[WHITE], pos.reserve[BLACK]
        for kind in range(PAWN, KING):
            score += (white[kind] - black[kind]) * VALUES[kind] * 1.1
        # Freedom to move: 3 points for each move more than the opponent.
        mine = len(pos.generate_moves())
        pos.side = -side
        theirs = len(pos.generate_moves())
        pos.side = side
        return score * side + 3 * (mine - theirs)

    def search(self, depth, alpha, beta, ply, captures):
        """Return the best score the side to move can force.

        This is a "negamax" search with alpha-beta pruning.
            depth     moves still to look ahead, counting both sides
            alpha     a score the side to move is already sure of elsewhere
            beta      a score the opponent won't allow; stop when reached
            ply       moves made so far, so that quicker wins score higher
            captures  extra captures to follow once depth runs out, so that
                      the search doesn't stop in the middle of a trade
        """
        self.nodes += 1
        if self.deadline and self.nodes % 64 == 0 and time.monotonic() > self.deadline:
            raise TimeUp

        pos = self.pos
        moves = pos.generate_moves()
        # If a king can be taken, the last move was illegal or was mate.
        if pos.can_take_king(moves):
            return MATE - ply
        if not moves:
            return ply - MATE  # no move at all is a loss

        board = pos.board
        best = -INFINITY
        if depth <= 0:
            # Out of depth: take the score as it is, or better it by capturing.
            best = self.evaluate()
            if captures <= 0 or best >= beta:
                return best
            alpha = max(alpha, best)
            moves = [move for move in moves if board[(move >> 4) & 15]]
            captures -= 1
            depth = 1

        # Trying valuable captures first lets the search skip more moves.
        moves.sort(key=lambda move: -VALUES[abs(board[(move >> 4) & 15])])
        for move in moves:
            undo = pos.make_move(move)
            # The opponent's best score, with the sign flipped, is ours.
            score = -self.search(depth - 1, -beta, -alpha, ply + 1, captures)
            pos.unmake_move(move, undo)
            if score > best:
                best = score
                if score > alpha:
                    alpha = score
                    if alpha >= beta:
                        break  # the opponent would never let us get here
        return best


# =====================================================================
# PART 2: THE GAME
# =====================================================================

# The levels: name, and the last three arguments of Computer().
LEVELS = [("Easy", 1, 0, 90), ("Medium", 3, 0, 20), ("Hard", 20, 3.0, 3)]
HINT = (20, 2.0, 1)


class Game:
    """A game in progress. It prints nothing."""

    def __init__(self):
        self.player = WHITE  # the person's side, or 0 for two players
        self.level = 1
        self.replay([])

    def replay(self, moves):
        """Start over and play these moves: none for a new game."""
        self.pos = Position()
        self.seen = {self.pos.key(): 1}
        self.history = []  # every move, which is all that undo needs
        self.notation = []  # the same moves as text
        self.result = ""  # the message once the game is over
        for move in moves:
            self.play(move)

    def undo(self):
        """Take back a move. Against the computer, its answer goes too."""
        moves = self.history[:-1]
        while self.player and moves and (BLACK if len(moves) % 2 else WHITE) != self.player:
            moves.pop()
        self.replay(moves)

    def play(self, move):
        """Play a move, note it and see whether the game is over."""
        pos = self.pos
        source, target, drop = unpack_move(move)
        kind = drop or abs(pos.board[source])
        capture = pos.board[target] != 0
        pos.make_move(move)
        self.history.append(move)
        key = pos.key()
        self.seen[key] = self.seen.get(key, 0) + 1

        check = pos.in_check(pos.side)
        stuck = not pos.legal_moves()
        if stuck:
            reason = "Checkmate" if check else "No legal moves left"
            self.result = f"{reason}. {side_name(-pos.side)} wins."
        elif self.seen[key] >= 3:
            self.result = "Same position three times. Draw."

        # Examples: N3-6 moves, B4x10 captures, P@7 is a drop, P13-14=R
        # becomes a rook. + means check and # means checkmate.
        text = LETTERS[kind]
        text += "@" if drop else str(source + 1) + ("x" if capture else "-")
        text += str(target + 1)
        if kind == PAWN and abs(pos.board[target]) == ROOK:
            text += "=R"
        if check:
            text += "#" if stuck else "+"
        self.notation.append(text)

    def persons_turn(self):
        return not self.result and self.player in (0, self.pos.side)

    def computers_turn(self):
        return not self.result and not self.persons_turn()

    def think(self, hint=False):
        """Let the computer choose a move for the side to move."""
        settings = HINT if hint else LEVELS[self.level][1:]
        return Computer(self.pos, self.seen, *settings).choose()

    def moves_from(self, square, drop=0):
        """The legal moves of the piece on a square, or of a drop."""
        source = FROM_RESERVE if drop else square
        return [m for m in self.pos.legal_moves() if m & 15 == source and m >> 8 == drop]

    def why_stuck(self, square):
        """Explain why the piece on a square can't move."""
        pos = self.pos
        kind = abs(pos.board[square])
        name = NAMES[kind]
        if not any(move & 15 == square for move in pos.generate_moves()):
            return f"That {name} is blocked by your own pieces."
        if kind == KING:
            return "Your king has no safe square to move to."
        if pos.in_check(pos.side):
            return f"Moving that {name} wouldn't get your king out of check."
        return f"That {name} is pinned: moving it would leave your king in check."

    def status(self):
        if self.result:
            return self.result
        side = side_name(self.pos.side)
        check = self.pos.in_check(self.pos.side)
        if not self.persons_turn():
            return f"{side} is thinking..."
        return f"{side} to move" + (": you are in check!" if check else ".")

    def attacked(self):
        """The squares the player's opponent attacks."""
        return self.pos.attacked_squares(-(self.player or self.pos.side))

    def read_move(self, text):
        """Turn typed text into a move, or raise ValueError with a reason.

        It takes the notation of the move list, with or without the piece's
        letter: B4-6, 4-6, 4x10, 4 10, P@7.
        """
        text = text.upper().rstrip("+#").replace("=R", "")
        drop = 0
        if "@" in text:
            letter, _, target = text.partition("@")
            if len(letter) != 1 or letter not in "PNBR" or not target.isdigit():
                raise ValueError("To drop a piece, type for example P@7.")
            drop, source, target = LETTERS.index(letter), None, int(target) - 1
            if not self.pos.reserve[self.pos.side][drop]:
                raise ValueError(f"You have no {NAMES[drop]} in reserve.")
        else:
            letter = text[0] if text[:1] in "PNBRK" and text else ""
            parts = text[len(letter):].replace("X", " ").replace("-", " ").split()
            if len(parts) != 2 or not all(part.isdigit() for part in parts):
                raise ValueError("Type a move such as 4-6 or P@7, or HELP.")
            source, target = int(parts[0]) - 1, int(parts[1]) - 1
            if not 0 <= source <= LAST or self.pos.board[source] * self.pos.side <= 0:
                raise ValueError(f"You have no piece on {parts[0]}.")
            if letter and LETTERS[abs(self.pos.board[source])] != letter:
                raise ValueError(f"That is a {NAMES[abs(self.pos.board[source])]} on {parts[0]}.")
        moves = self.moves_from(source, drop)
        for move in moves:
            if (move >> 4) & 15 == target:
                return move
        if not moves and not drop:
            raise ValueError(self.why_stuck(source))
        targets = " ".join(str(square + 1) for square in sorted((move >> 4) & 15 for move in moves))
        raise ValueError(f"It can go to: {targets}." if moves else "You can't drop that now.")


# =====================================================================
# PART 3: THE SCREEN
#
# THE ASCII DESIGN
#
# The board is one row of 14 squares, 5 characters wide and 3 high. That is
# 70 columns, which leaves a margin of 5 on an 80-column screen:
#
#      !!!       !!!                      attacked by the opponent
#     ======================
#        +  |.|.|  _  ..^..               the squares
#       (K) .|R|. /N| .(B).
#       /_\ ./_\. /_\ ./_\.
#     ======================
#       [1]   2    3    4                 numbers, [ ] is the cursor
#       ---  ***  ===                     last move, can go here, selected
#
# These rules make it work on any system:
#
#   - Only printable ASCII is used. No line drawing characters.
#   - Every meaning has a character of its own, so nothing depends on color,
#     bold or reverse. Those only make it easier to read.
#   - Dark squares are filled with dots. Light squares are blank.
#   - Each piece has its letter in the middle: a capital for White and a
#     small letter for Black. The outlines are the same for both sides, and
#     nothing else is inside them, so that the letter is easy to read.
#   - A terminal without cursor control gets one line for each position
#     instead: the letters of SETUP, with : for an empty dark square.
#   - The program sends only the characters that changed since the last
#     time. A move takes a few hundred bytes instead of 2000, which matters
#     on a serial line.
#
# The control codes are the ones a VT100 has:
#     ESC [ row ; column H   move the cursor
#     ESC [ 2 J              clear the screen
#     ESC [ ... m            0 normal, 1 bold, 7 reverse
# In color, m also takes 30 to 37 for the text and 40 for black behind it.
# ESC [ ? 25 l and h hide and show the cursor. A plain VT100 ignores them.
# =====================================================================

WIDTH, HEIGHT = 80, 24
BOARD_LEFT, CELL = 5, 5

# The rows of the screen, from 0.
ROW_TITLE, ROW_STATUS, ROW_ATTACKS, ROW_BOARD = 0, 2, 4, 5
ROW_NUMBERS, ROW_MARKS, ROW_RESERVE = 10, 11, 13
ROW_MOVES, MOVE_ROWS, ROW_KEYS = 16, 4, 21

# The pieces, 5 characters wide. A space shows the square behind it, and
# the capital letter becomes a small one for Black.
PIECE_ART = {
    PAWN: ("     ", " (P) ", " /_\\ "),
    KNIGHT: ("  _  ", " /N| ", " /_\\ "),
    BISHOP: ("  ^  ", " (B) ", " /_\\ "),
    ROOK: ("|_|_|", " |R| ", " /_\\ "),
    KING: ("  +  ", " (K) ", " /_\\ "),
}

# Styles, as (code without color, code with color). Every style begins with
# 0, so that it doesn't matter which one came before.
STYLES = {
    "normal": ("0", "0;37;40"),
    "title": ("0;1", "0;1;33;40"),
    "status": ("0;1", "0;1;37;40"),
    "dim": ("0", "0;36;40"),
    "edge": ("0", "0;33;40"),
    "dots": ("0", "0;34;40"),
    "white": ("0;1", "0;1;37;40"),
    "black": ("0", "0;1;35;40"),
    "attack": ("0;1", "0;1;31;40"),
    "check": ("0;7", "0;1;37;41"),
    "target": ("0;1", "0;1;32;40"),
    "selected": ("0;1", "0;1;33;40"),
    "last": ("0", "0;36;40"),
    "cursor": ("0;7", "0;7;37;40"),
}


class Screen:
    """An 80 x 24 screen that sends only what has changed."""

    def __init__(self, color, write):
        self.color = color
        self.write = write
        self.blank()
        self.shown = None  # what is on the terminal now, or None if unknown

    def blank(self):
        self.cells = [[(" ", "normal")] * WIDTH for _ in range(HEIGHT)]

    def put(self, row, column, text, style="normal"):
        """Put text into the picture. Nothing is sent until show()."""
        for i, char in enumerate(text):
            if 0 <= column + i < WIDTH:
                self.cells[row][column + i] = (char, style)

    def show(self):
        """Send the difference between the picture and the terminal."""
        out = []
        code = lambda style: "\x1b[" + STYLES[style][self.color] + "m"
        if self.shown is None:
            out.append(code("normal") + "\x1b[2J")
            self.shown = [[(" ", "normal")] * WIDTH for _ in range(HEIGHT)]
        at, style = None, None
        for row in range(HEIGHT):
            for column in range(WIDTH):
                cell = self.cells[row][column]
                # The last corner is left alone, because writing there
                # scrolls the screen on some terminals.
                if cell == self.shown[row][column] or (row, column) == (HEIGHT - 1, WIDTH - 1):
                    continue
                gap = column - at[1] if at and at[0] == row else 99
                if 0 < gap <= 4 and all(c[1] == style for c in self.cells[row][at[1]:column]):
                    # Repeating a few characters is shorter than moving.
                    out.append("".join(c[0] for c in self.cells[row][at[1]:column]))
                elif gap:
                    out.append(f"\x1b[{row + 1};{column + 1}H")
                if cell[1] != style:
                    style = cell[1]
                    out.append(code(style))
                out.append(cell[0])
                at = (row, column + 1)
        if out:
            out.append(code("normal") + f"\x1b[{HEIGHT};1H")
            self.write("".join(out))
        self.shown = [row[:] for row in self.cells]


def draw_square(screen, pos, square, in_check):
    """Draw one square of the board with its piece."""
    piece = pos.board[square]
    fill = "." if square % 2 else " "
    art = PIECE_ART.get(abs(piece), (" " * CELL,) * 3)
    if piece < 0:
        art = [line.lower() for line in art]
    style = "white" if piece > 0 else "black"
    if in_check and piece == KING * pos.side:
        style = "check"
    for line in range(3):
        for i, char in enumerate(art[line]):
            row, column = ROW_BOARD + 1 + line, BOARD_LEFT + CELL * square + i
            if char == " ":
                screen.put(row, column, fill, "dots")
            else:
                screen.put(row, column, char, style)


def reserve_text(pos, side):
    """A reserve as text, such as P N N."""
    letters = "".join(LETTERS[kind] * pos.reserve[side][kind] for kind in range(PAWN, KING))
    if side < 0:
        letters = letters.lower()
    return " ".join(letters) or "empty"


def numbered_moves(game):
    """The move list in pairs, such as 1. P5-6 B11-9."""
    pairs = []
    for i in range(0, len(game.notation), 2):
        pairs.append(f"{i // 2 + 1}. " + " ".join(game.notation[i:i + 2]))
    return pairs


def draw_game(screen, game, view):
    """Draw the whole screen from the game and what the player has selected."""
    pos = game.pos
    screen.blank()

    players = "Two players"
    if game.player:
        level = LEVELS[game.level][0]
        players = f"You: {side_name(game.player)}   Computer: {level}"
    screen.put(ROW_TITLE, 5, "MONORANK", "title")
    screen.put(ROW_TITLE, 16, "chess with one dimension", "dim")
    screen.put(ROW_TITLE, 75 - len(players), players, "dim")
    screen.put(ROW_STATUS, 5, view.message or game.status(), "status")

    # The board.
    for row in (ROW_BOARD, ROW_BOARD + 4):
        screen.put(row, BOARD_LEFT, "=" * (CELL * SQUARES), "edge")
    in_check = pos.in_check(pos.side)
    for square in range(SQUARES):
        draw_square(screen, pos, square, in_check)

    # The marks above and below it.
    def mark(row, square, text, style):
        screen.put(row, BOARD_LEFT + CELL * square, text.center(CELL), style)

    if view.attacks:
        for square in game.attacked():
            mark(ROW_ATTACKS, square, "!!!", "attack")
    for square in range(SQUARES):
        mark(ROW_NUMBERS, square, str(square + 1), "normal")
    if game.persons_turn():
        number = f"[{view.cursor + 1}]"
        left = BOARD_LEFT + CELL * view.cursor + 1 - len(number) // 4
        screen.put(ROW_NUMBERS, BOARD_LEFT + CELL * view.cursor, " " * CELL)
        screen.put(ROW_NUMBERS, left, number, "cursor")
    if game.history:
        source, target, _ = unpack_move(game.history[-1])
        for square in (source, target):
            if square != FROM_RESERVE:
                mark(ROW_MARKS, square, "---", "last")
    if view.square is not None:
        mark(ROW_MARKS, view.square, "===", "selected")
    for move in view.moves:
        mark(ROW_MARKS, (move >> 4) & 15, "***", "target")

    # The reserves.
    for side, column in ((WHITE, 5), (BLACK, 42)):
        title = f"{side_name(side)}'s reserve: "
        screen.put(ROW_RESERVE, column, title)
        style = "white" if side > 0 else "black"
        screen.put(ROW_RESERVE, column + len(title), reserve_text(pos, side), style)
    if view.drop and not view.message:
        screen.put(ROW_RESERVE + 1, 5, f"Dropping a {NAMES[view.drop]}: choose a square.", "selected")

    # The end of the move list, as much as fits.
    pairs, lines = numbered_moves(game), [""]
    for pair in pairs:
        if len(lines[-1]) + len(pair) + 2 > 70:
            lines.append("")
        lines[-1] += ("  " if lines[-1] else "") + pair
    for i, line in enumerate(lines[-MOVE_ROWS:]):
        screen.put(ROW_MOVES + i, 5, line)

    # The keys.
    keys = (
        "Left/Right move   Space choose   P N B R drop from reserve",
        "U undo   H hint   A attack marks   G new game   S sides   L level",
        "? rules   T strategy tips   Q quit          or type a move: 4-6, P@7",
    )
    for i, line in enumerate(keys):
        screen.put(ROW_KEYS + i, 5, line, "dim")


RULES = """\
THE BOARD   One row of 14 squares. White moves up, Black moves down.

K King      One square either way, never into check.
R Rook      Slides any distance until something blocks it.
N Knight    Leaps exactly two or three squares, over anything in between.
B Bishop    Slides any distance along its own color, passing over anything
            on the other color. Only a piece on its own color blocks it,
            and that includes your own pieces.
P Pawn      One square forward, and captures the same way. Becomes a rook
            on the far end square.

CAPTURES    A piece you take goes into your reserve in your color. Instead
AND DROPS   of moving, you may drop a reserve piece on any empty square,
            even to give check or checkmate. A pawn can't be dropped on the
            far end square.

WINNING     Checkmate wins. There is no stalemate: if you have no legal
            move, you lose. The same position three times is a draw.

MARKS       !!! above a square: the opponent could capture there next move
            with a piece already on the board. Drops aren't marked."""

TIPS = """\
1. FEAR THE KNIGHT MOST. You can block a rook's check by dropping a piece
   in between, but nothing blocks a knight. Before each move, look at the
   squares 2 and 3 away from your king. Could a knight land there?

2. GIVE YOUR KING SOME AIR. It starts in the corner with your own rook on
   its only exit. A knight check you can't capture is then checkmate.

3. WATCH YOUR KING'S COLOR. Each bishop starts on the enemy king's color,
   and only pieces on that color block it. White's shields are on 3 and 5,
   Black's on 12 and 10. One step sideways escapes a bishop's check.

4. COUNT WHAT A TRADE GIVES AWAY. Every piece you lose comes back as a
   drop. Before trading, ask who can use their new piece first.

5. SAVE YOUR DROPS FOR CHECKS. A piece in reserve threatens every empty
   square. It's often strongest when it lands with check.

FIRST MOVES. As White, avoid N3-6 and B4x10. Those two lost nearly every
   test game. B4-6, B4-8 and P5-6 held up about evenly."""


# =====================================================================
# PART 4: THE PROGRAM
# =====================================================================


class Keyboard:
    """Reads single keys. Use it in a `with` block, which restores the
    terminal at the end."""

    # What terminals send for the cursor keys, after ESC.
    SEQUENCES = {"[C": "right", "OC": "right", "[D": "left", "OD": "left"}

    def __enter__(self):
        if os.name == "nt":
            os.system("")  # makes the Windows console obey control codes
        else:
            import termios
            import tty

            self.fd = sys.stdin.fileno()
            self.saved = termios.tcgetattr(self.fd)
            tty.setcbreak(self.fd)
        return self

    def __exit__(self, *_):
        if os.name != "nt":
            import termios

            termios.tcsetattr(self.fd, termios.TCSADRAIN, self.saved)

    def read(self):
        """Wait for a key: a character, "left", "right" or "escape"."""
        if os.name == "nt":
            import msvcrt

            char = msvcrt.getwch()
            if char == "\x03":
                raise KeyboardInterrupt
            if char in "\x00\xe0":
                return {"K": "left", "M": "right"}.get(msvcrt.getwch(), "")
            return "escape" if char == "\x1b" else char

        char = self.byte(None)
        # A VT220 or later may send one 8-bit code in place of ESC [ or ESC O.
        eight_bit = {"\x9b": "[", "\x8f": "O"}.get(char)
        if char != "\x1b" and not eight_bit:
            return char
        # The rest of a cursor key follows at once. If nothing comes, it was
        # the Escape key itself. Allow time for a slow serial line.
        sequence = eight_bit or self.byte(0.25)
        if not sequence:
            return "escape"
        if sequence not in "[O":
            return ""
        while True:
            char = self.byte(0.25)
            sequence += char
            if not char or "@" <= char <= "~":
                return self.SEQUENCES.get(sequence[0] + sequence[-1], "")

    def byte(self, timeout):
        """One byte as a character, or "" if none comes in time."""
        import select

        if timeout is not None and not select.select([self.fd], [], [], timeout)[0]:
            return ""
        data = os.read(self.fd, 1)
        if not data:
            raise EOFError
        return data.decode("latin-1")

    def discard(self):
        """Forget keys typed while the computer was thinking."""
        if os.name == "nt":
            import msvcrt

            while msvcrt.kbhit():
                msvcrt.getwch()
        else:
            import termios

            termios.tcflush(self.fd, termios.TCIFLUSH)


class View:
    """What the player has selected on the full screen."""

    def __init__(self):
        self.cursor = 4
        self.attacks = False
        self.typed = ""  # a move being typed
        self.clear()

    def clear(self):
        self.square = None  # the selected square
        self.drop = 0  # the reserve piece selected
        self.moves = []  # where the selection can go
        self.message = ""  # shown instead of the status


def send(text):
    sys.stdout.write(text)
    sys.stdout.flush()


def play_on_screen(color):
    """The full screen game."""
    game, view, screen = Game(), View(), Screen(color, send)

    def redraw():
        draw_game(screen, game, view)
        screen.show()

    def play(move):
        view.cursor = (move >> 4) & 15
        view.clear()
        game.play(move)

    def show_text(title, text):
        screen.blank()
        screen.put(0, 5, title, "title")
        for i, line in enumerate(text.split("\n")):
            screen.put(i + 2 if text.count("\n") < 20 else i + 1, 5, line)
        screen.put(HEIGHT - 1, 5, "Press any key to go back.", "dim")
        screen.show()
        keyboard.read()

    def select(square=None, drop=0):
        """Select a piece to move or drop, or explain why it can't."""
        view.clear()
        moves = game.moves_from(square, drop)
        if moves:
            view.square, view.drop, view.moves = square, drop, moves
        elif drop:
            view.message = "You can't drop that now."
        else:
            view.message = game.why_stuck(square)

    def choose():
        """Space or Return: finish a move, or select what is at the cursor."""
        for move in view.moves:
            if (move >> 4) & 15 == view.cursor:
                return play(move)
        if game.pos.board[view.cursor] * game.pos.side > 0 and view.cursor != view.square:
            select(square=view.cursor)
        else:
            view.clear()

    def new_game():
        view.clear()
        game.replay([])

    send("\x1b[?25l")
    try:
        with Keyboard() as keyboard:
            while True:
                redraw()
                if game.computers_turn():
                    started = time.monotonic()
                    move = game.think()
                    # A short pause lets the player see their own move.
                    time.sleep(max(0, 0.4 - (time.monotonic() - started)))
                    play(move)
                    keyboard.discard()
                    continue

                key = keyboard.read()
                if len(key) == 1:
                    key = key.upper()

                # A digit, or a letter and @, begins a typed move.
                if view.typed:
                    if key in ("\r", "\n"):
                        text, view.typed = view.typed, ""
                        view.clear()
                        try:
                            play(game.read_move(text))
                        except ValueError as problem:
                            view.message = str(problem)
                        continue
                    if key in ("\x7f", "\b"):
                        view.typed = view.typed[:-1]
                    elif key == "escape":
                        view.typed = ""
                    elif len(key) == 1 and key in "0123456789-X@":
                        view.typed = (view.typed + key)[:8]
                    view.message = f"Move: {view.typed}_" if view.typed else ""
                    continue

                if key == "Q":
                    return
                elif key == "?":
                    show_text("THE RULES", RULES)
                elif key == "T":
                    show_text("STRATEGY TIPS", TIPS)
                elif key == "A":
                    view.attacks = not view.attacks
                elif key == "G":
                    new_game()
                elif key == "S":
                    game.player = {WHITE: BLACK, BLACK: 0, 0: WHITE}[game.player]
                    new_game()
                elif key == "L":
                    game.level = (game.level + 1) % len(LEVELS)
                elif key == "U" and game.history:
                    view.clear()
                    game.undo()
                elif key == "\x0c":  # Control-L sends the whole screen again
                    screen.shown = None
                elif not game.persons_turn():
                    continue
                elif key == "left":
                    view.cursor = (view.cursor - 1) % SQUARES
                elif key == "right":
                    view.cursor = (view.cursor + 1) % SQUARES
                elif key in (" ", "\r", "\n"):
                    choose()
                elif key == "escape":
                    view.clear()
                elif key == "@" and view.drop:
                    view.typed = LETTERS[view.drop] + "@"
                    view.message = f"Move: {view.typed}_"
                elif len(key) == 1 and key in "PNBR":
                    kind = LETTERS.index(key)
                    if not game.pos.reserve[game.pos.side][kind]:
                        view.clear()
                        view.message = f"You have no {NAMES[kind]} in reserve."
                    elif view.drop == kind:
                        view.clear()
                    else:
                        select(drop=kind)
                elif key == "H":
                    view.clear()
                    view.message = "Looking for a good move..."
                    redraw()
                    move = game.think(hint=True)
                    keyboard.discard()
                    source, view.cursor, view.drop = unpack_move(move)
                    view.square = None if view.drop else source
                    view.moves = [move]
                    view.message = f"Hint: {describe(game, move)}. Press Space to play it."
                elif len(key) == 1 and key.isdigit():
                    view.clear()
                    view.typed = key
                    view.message = f"Move: {key}_"
    finally:
        send("\x1b[0m\x1b[?25h\x1b[2J\x1b[1;1H")


def describe(game, move):
    """A move in the notation of the move list."""
    trial = Game()
    trial.replay(game.history + [move])
    return trial.notation[-1]


PLAIN_HELP = """\
Type a move:  4-6     from square 4 to square 6 (B4-6 and B4X10 work too)
              P@7     drop a pawn from your reserve on square 7
Or a command: HINT  UNDO  NEW  MOVES  ATTACKS  RULES  TIPS  QUIT
              EASY  MEDIUM  HARD  WHITE  BLACK  TWO"""


def plain_board(game, attacks):
    """The position in a few short lines."""
    pos = game.pos
    squares = []
    for i, piece in enumerate(pos.board):
        letter = LETTERS[abs(piece)] if piece else (":" if i % 2 else ".")
        squares.append(letter.lower() if piece < 0 else letter)
    lines = ["", "".join(f"{i + 1:3}" for i in range(SQUARES))]
    lines.append("".join(f"{square:>3}" for square in squares))
    if attacks:
        marked = game.attacked()
        lines.append("".join("  !" if i in marked else "   " for i in range(SQUARES)).rstrip())
    for side in (WHITE, BLACK):
        if any(pos.reserve[side]):
            lines.append(f"  {side_name(side)}'s reserve: {reserve_text(pos, side)}")
    return "\n".join(lines)


def play_line_by_line():
    """The game for terminals without cursor control."""
    game, attacks = Game(), False
    print("MONORANK - chess with one dimension\n")
    print("White has capitals, Black has small letters. Type HELP for help.")
    show = True
    while True:
        if game.computers_turn():
            move = game.think()
            print(f"\n{side_name(game.pos.side)} plays {describe(game, move)}")
            game.play(move)
            show = True
            continue
        if show:
            print(plain_board(game, attacks))
            print(game.status())
            show = False
        try:
            text = input("> ").strip().upper()
        except EOFError:
            return
        if text in ("QUIT", "Q", "EXIT", "BYE"):
            return
        elif not text:
            show = True
        elif text in ("HELP", "?"):
            print(PLAIN_HELP)
        elif text == "RULES":
            print("\n" + RULES + "\n")
        elif text == "TIPS":
            print("\n" + TIPS + "\n")
        elif text == "MOVES":
            print("\n".join(numbered_moves(game)) or "No moves yet.")
        elif text == "ATTACKS":
            attacks = not attacks
            print("A ! marks each square the opponent attacks." if attacks else "Marks are off.")
            show = True
        elif text in ("NEW", "WHITE", "BLACK", "TWO"):
            game.player = {"WHITE": WHITE, "BLACK": BLACK, "TWO": 0}.get(text, game.player)
            game.replay([])
            show = True
        elif text in ("EASY", "MEDIUM", "HARD"):
            game.level = [level[0].upper() for level in LEVELS].index(text)
            print(f"The computer now plays at the {text.lower()} level.")
        elif text == "UNDO":
            if game.history:
                game.undo()
            show = True
        elif game.result:
            print("The game is over. Type NEW for another, or UNDO.")
        elif text == "HINT":
            print("Hint: " + describe(game, game.think(hint=True)))
        else:
            try:
                game.play(game.read_move(text))
                show = True
            except ValueError as problem:
                print(problem)


def main():
    parser = argparse.ArgumentParser(description="Monorank: chess with one dimension.")
    look = parser.add_mutually_exclusive_group()
    look.add_argument("--color", action="store_true", help="full screen with ANSI colors")
    look.add_argument("--mono", action="store_true", help="full screen for a VT100, no colors")
    look.add_argument("--plain", action="store_true", help="line by line, for any terminal")
    options = parser.parse_args()

    terminal = os.environ.get("TERM", "")
    plain = options.plain
    if not (options.color or options.mono or plain):
        plain = not (sys.stdin.isatty() and sys.stdout.isatty()) or terminal == "dumb"
    # DEC's own terminals, such as the VT100 to VT420, have no color.
    no_color = "NO_COLOR" in os.environ or terminal.startswith("vt")
    color = options.color or not (options.mono or no_color)

    try:
        if not plain:
            # A serial line may report a size of 0, which means unknown.
            size = os.get_terminal_size()
            if 0 < size.columns < WIDTH or 0 < size.lines < HEIGHT:
                print(f"The full screen needs {WIDTH} x {HEIGHT} characters, and this window has")
                print(f"{size.columns} x {size.lines}. Make it larger, or add --plain to play line by line.")
                return
        if plain:
            play_line_by_line()
        else:
            play_on_screen(color)
    except (KeyboardInterrupt, EOFError):
        print()


if __name__ == "__main__":
    main()
