;;
;; MONORANK for ALTAIR 8800 - chess with one dimension
;; ---------------------------------------------------
;;
;; Roger Meier, 2026
;; Written with Claude (Anthropic)
;;
;; Earlier one-dimensional chess games include those of Martin Gardner
;; (1980) and Doc Pop (2018). Dropping captured pieces comes from shogi.
;;
;; Runs on the bare machine from address 0000h and needs 32K of RAM.
;; Assemble with asm8080 (https://github.com/begoon/asm8080):
;;   asm8080 monorank.asm
;;
;; Terminal: VT100 or compatible, 80 x 24, with or without ANSI color.
;; You choose color or monochrome when the program starts.
;;
;; Controls:
;;   Left/Right arrow - Move the cursor
;;   SPACE or RETURN  - Choose a piece, then the square it goes to
;;   P N B R          - Choose a piece from your reserve to drop
;;   4-6, P@7         - A move can also be typed, ending with RETURN
;;   U H A G S L ? T Q - See the bottom of the screen
;;   Control-L        - Draw the screen again
;;
;; Serial port: MITS 88-SIO or 88-2SIO, chosen by the sense switches
;;   Read once at start-up from port FFh, bit 0 of the sense switches:
;;     0 = 88-SIO   status port 00h (active LOW: bit 7 = 0 ready to send,
;;                  bit 0 = 0 character waiting), data port 01h
;;     1 = 88-2SIO  status port 10h (active HIGH: bit 1 = TDRE,
;;                  bit 0 = RDRF), data port 11h
;;   Set the switches BEFORE starting the program.
;;
;; How the program is organized:
;;   1. Start-up and serial input/output
;;   2. The rules: listing, making and taking back moves
;;   3. The computer player
;;   4. The game: history, move list, whose turn it is
;;   5. The screen
;;   6. The keyboard and the main loop
;;   7. Texts
;;

; -------------------------------------------------------
; Serial ports
; -------------------------------------------------------
SENSE		EQU	0FFh		; sense-switch input port, bit 0 = card
SIO2STAT	EQU	10h		; 88-2SIO (MC6850), active-high status
SIO2DATA	EQU	11h
SIO2READY	EQU	02h		; bit 1 = 1: ready to transmit
SIO2AVAIL	EQU	01h		; bit 0 = 1: character waiting
SIO1STAT	EQU	00h		; 88-SIO, active-low status
SIO1DATA	EQU	01h
SIO1BUSY	EQU	80h		; bit 7 = 1: transmitter busy
SIO1NODATA	EQU	01h		; bit 0 = 1: no character waiting

ESC		EQU	1Bh
CR		EQU	0Dh
LF		EQU	0Ah

; -------------------------------------------------------
; Memory map
;   0000h  this program
;   3000h  the board and all variables (one page)
;   3100h  the search: one page (256 bytes) for each move looked ahead
;   4500h  the list of legal moves
;   4B00h  the stack, growing down from 5000h
;   5000h  the screen, as it should be and as it is
;   7000h  the history of the game
;   8000h  end
; -------------------------------------------------------
BRD		EQU	3000h		; the board. See below
BRDP		EQU	30h		; its page
STACK		EQU	5000h
FRAME0		EQU	31h		; page of the first search frame
RMV		EQU	4500h		; legal moves, 6 bytes each
SCR		EQU	5000h		; screen: characters
SCRSTY		EQU	08h		; + this many pages: styles
SCROLD		EQU	10h		; + this many pages: what is on the terminal
HKEY		EQU	7000h		; positions, 10 bytes each
HNOT		EQU	7650h		; moves as text, 10 bytes each
HUND		EQU	7CA0h		; moves with undo data, 4 bytes each
MAXPLY		EQU	160		; longest game, counting both sides

; -------------------------------------------------------
; Pieces and squares
;
; A piece is a kind (1-5) plus 8 if it is black. 0 is an empty square.
; The side to move is 0 for white and 8 for black, so piece XOR side is
; below 8 for the side's own pieces.
;
; The 14 squares are bytes 3 to 16 of the board page. Bytes 0-2 and 17-19
; hold OFF, which stops every piece at the edge without counting squares.
;
; A move is two bytes: the source (3-16) and the target (3-16). A drop
; from the reserve has the source DROP + kind.
; -------------------------------------------------------
PAWN		EQU	1
KNIGHT		EQU	2
BISHOP		EQU	3
ROOK		EQU	4
KING		EQU	5
BLACK		EQU	8
OFF		EQU	0FFh
FIRST		EQU	3		; first square
LAST		EQU	16		; last square
DROP		EQU	20
RES		EQU	20h		; reserve counts: byte RES + side + kind

; -------------------------------------------------------
; Variables, in the board page
; -------------------------------------------------------
SIDE		EQU	3030h		; side to move: 0 or 8
KHIT		EQU	3031h		; set by gen if a king can be taken
CAPP		EQU	3032h		; gen: next free byte for a capture
FPAGE		EQU	3033h		; page of the current search frame
NODES		EQU	3034h		; positions the search may still visit (2)
NRM		EQU	3036h		; number of legal moves in RMV
SAVESP		EQU	3037h		; stack pointer to return to on abort (2)
RALPHA		EQU	3039h		; choose: best score so far (2)
RDEPTH		EQU	303Bh		; choose: depth of this round
RMAX		EQU	303Ch		; choose: greatest depth
RNOISE		EQU	303Dh		; choose: random points
RCNT		EQU	303Eh		; choose: moves still to do
RPTR		EQU	303Fh		; choose: current entry in RMV (2)
RND		EQU	3041h		; random number state (2)
BSTSRC		EQU	3043h		; choose: the best move
BSTTGT		EQU	3044h
BSTSCR		EQU	3045h		; choose: its score (2)
TSRC		EQU	3047h		; temporaries
TTGT		EQU	3048h
TMP		EQU	3049h
TMP2		EQU	304Ah
PLIES		EQU	304Bh		; moves played
RESULT		EQU	304Ch		; 0 playing, 1 mate, 2 stuck, 3 repeated, 4 long
CHK		EQU	304Dh		; 1 if the side to move is in check
PLAYER		EQU	304Eh		; 0 white, 8 black, 0FFh two players
LEVEL		EQU	304Fh		; 0-2
CURSOR		EQU	3050h		; square of the cursor
SELSQ		EQU	3051h		; selected source (a square or DROP+kind), 0 none
HINTT		EQU	3052h		; target of a hint, 0 none
MARKS		EQU	3053h		; 1: show attack marks
MSG		EQU	3054h		; message to show in place of the status (2)
MONO		EQU	3056h		; 1: no color
PSTY		EQU	3057h		; screen: style for the next characters
PPTR		EQU	3058h		; screen: where they go (2)
TROW		EQU	305Ah		; terminal: cursor row, 0FFh if unknown
TCOL		EQU	305Bh		; terminal: cursor column
TSTY		EQU	305Ch		; terminal: current style
TLEN		EQU	305Dh		; length of typed text
TYPING		EQU	305Eh		; 1: a move is being typed
KNAME		EQU	305Fh		; kind of piece named in the message
KBUF		EQU	3064h		; a position as 10 bytes
TBUF		EQU	3070h		; typed text (8)
DIRTY		EQU	3080h		; 24 flags: rows to compare with the terminal
ATT		EQU	30A0h		; attacked squares, 20 bytes
SBUF		EQU	30C0h		; text being put together (64)

; -------------------------------------------------------
; A search frame is one page. These are its low addresses.
; -------------------------------------------------------
OALPHA		EQU	00h		; best score the side to move is sure of
OBETA		EQU	02h		; score at which the opponent avoids this
OBEST		EQU	04h		; best score found here
ODEPTH		EQU	06h		; moves still to look ahead
OCAPS		EQU	07h		; extra captures to follow after that
OPTR		EQU	08h		; next move to try
OCEND		EQU	09h		; end of the captures
OQEND		EQU	0Ah		; end of the other moves
OMOVED		EQU	0Bh		; undo data: piece moved, piece captured,
OCAPT		EQU	0Ch
OSRC		EQU	0Dh		; source and target
OTGT		EQU	0Eh
OCLIST		EQU	10h		; captures, 2 bytes each
OQLIST		EQU	38h		; other moves, 2 bytes each

MATE		EQU	30000		; score for winning
MATELIM		EQU	15000		; anything above this is a forced win
INFIN		EQU	32000
MINUSINF	EQU	-32000

; =======================================================
; 1. START-UP AND SERIAL INPUT/OUTPUT
; =======================================================
		ORG	0000h

start:		DI
		LXI	SP, STACK

		; Pick the serial card from sense-switch bit 0. Both cases
		; set the vectors, so that a restart can change the card.
		IN	SENSE
		ANI	01h
		JNZ	start2
		LXI	H, sio1tx	; 0: 88-SIO
		SHLD	siotx+1
		LXI	H, sio1avail
		SHLD	sioavail+1
		LXI	H, sio1rx
		SHLD	siorx+1
		JMP	start3

		; What each piece is worth, by piece code. This table is at
		; 0040h so that it can be reached by changing L alone.
		ORG	0040h
PVAL		EQU	40h
		DW	0, 100, 300, 300, 500, 0, 0, 0
		DW	0, -100, -300, -300, -500, 0, 0, 0
		; The same for the reserve: 10% more, as it can land anywhere.
RVAL		EQU	60h
		DW	0, 110, 330, 330, 550, 0, 0, 0
		DW	0, -110, -330, -330, -550, 0, 0, 0

start2:		LXI	H, sio2tx	; 1: 88-2SIO
		SHLD	siotx+1
		LXI	H, sio2avail
		SHLD	sioavail+1
		LXI	H, sio2rx
		SHLD	siorx+1

start3:		LXI	H, BRD		; clear the variables
start4:		MVI	M, 0
		INR	L
		JNZ	start4
		JMP	main

; -------------------------------------------------------
; Serial entry points. They keep every register except A and flags.
;   siotx    - wait until the transmitter is ready, then send A
;   sioavail - Z=1 if no character is waiting
;   siorx    - read the waiting character into A
; -------------------------------------------------------
siotx:		JMP	sio2tx
sioavail:	JMP	sio2avail
siorx:		JMP	sio2rx

sio2tx:		PUSH	PSW
sio2txw:	IN	SIO2STAT
		ANI	SIO2READY
		JZ	sio2txw
		POP	PSW
		OUT	SIO2DATA
		RET
sio2avail:	IN	SIO2STAT
		ANI	SIO2AVAIL
		RET
sio2rx:		IN	SIO2DATA
		RET

sio1tx:		PUSH	PSW
sio1txw:	IN	SIO1STAT
		ANI	SIO1BUSY
		JNZ	sio1txw
		POP	PSW
		OUT	SIO1DATA
		RET
sio1avail:	IN	SIO1STAT
		ANI	SIO1NODATA
		XRI	SIO1NODATA	; invert: Z=1 if nothing is waiting
		RET
sio1rx:		IN	SIO1DATA
		RET

; -------------------------------------------------------
; outs - send the text at HL, up to a zero byte
; -------------------------------------------------------
outs:		MOV	A, M
		ORA	A
		RZ
		CALL	siotx
		INX	H
		JMP	outs

; -------------------------------------------------------
; outdec - send A (0-99) in decimal. Changes A and C.
; -------------------------------------------------------
outdec:		MVI	C, '0'-1
outd1:		INR	C
		SUI	10
		JNC	outd1
		ADI	10+'0'
		PUSH	PSW
		MOV	A, C
		CPI	'0'
		CNZ	siotx
		POP	PSW
		JMP	siotx

; =======================================================
; 2. THE RULES
; =======================================================

; -------------------------------------------------------
; gen - list every move of the side to move, without looking whether
;       it leaves the player's own king in check
; In:   D = page of the frame to fill
; Out:  captures at OCLIST up to CAPP, other moves at OQLIST up to E,
;       KHIT = 1 if a king can be taken. D is kept.
; Uses: B = side, C = source, HL = square on the board
; -------------------------------------------------------
gen:		XRA	A
		STA	KHIT
		MVI	A, OCLIST
		STA	CAPP
		MVI	E, OQLIST
		LDA	SIDE
		MOV	B, A
		LXI	H, BRD+FIRST
gen1:		MOV	A, M
		ORA	A
		JZ	gen9		; empty
		XRA	B
		CPI	8
		JNC	gen9		; the opponent's
		MOV	C, L
		DCR	A
		JZ	genp
		DCR	A
		JZ	genn
		DCR	A
		JZ	genb
		DCR	A
		JZ	genr

		DCR	L		; king: one step either way
		CALL	genadd
		MOV	L, C
		INR	L
		CALL	genadd
		JMP	gen8

genp:		MOV	A, B		; pawn: one step forward
		ORA	A
		JNZ	genp1
		INR	L
		CALL	genadd
		JMP	gen8
genp1:		DCR	L
		CALL	genadd
		JMP	gen8

genn:		DCR	L		; knight: exactly 2 or 3 squares
		DCR	L
		CALL	genadd
		MOV	A, C
		SUI	3
		MOV	L, A
		CALL	genadd
		MOV	L, C
		INR	L
		INR	L
		CALL	genadd
		MOV	A, C
		ADI	3
		MOV	L, A
		CALL	genadd
		JMP	gen8

		; Bishop: two squares at a time, which keeps it on its color
		; and lets it pass over whatever is on the other one.
genb:		INR	L
		INR	L
		MOV	A, M
		ORA	A
		JNZ	genb1
		CALL	genput
		JMP	genb
genb1:		CALL	genhit
		MOV	L, C
genb2:		DCR	L
		DCR	L
		MOV	A, M
		ORA	A
		JNZ	genb3
		CALL	genput
		JMP	genb2
genb3:		CALL	genhit
		JMP	gen8

genr:		INR	L		; rook
		MOV	A, M
		ORA	A
		JNZ	genr1
		CALL	genput
		JMP	genr
genr1:		CALL	genhit
		MOV	L, C
genr2:		DCR	L
		MOV	A, M
		ORA	A
		JNZ	genr3
		CALL	genput
		JMP	genr2
genr3:		CALL	genhit

gen8:		MOV	L, C
gen9:		INR	L
		MOV	A, L
		CPI	LAST+1
		JNZ	gen1

		; Drops: any reserve piece on any empty square, except that a
		; pawn can't go on the far end square.
		MVI	A, RES+1
		ADD	B
		MOV	L, A
		MOV	A, M
		ORA	A
		JZ	gend3
		MVI	C, DROP+PAWN
		PUSH	H
		LXI	H, BRD+FIRST
		MOV	A, B
		ORA	A
		MVI	A, LAST		; white: stop before the last square
		JZ	gend1
		INR	L		; black: start after the first
		INR	A
gend1:		CALL	gendrop
		POP	H
gend3:		INR	L
		MVI	C, DROP+KNIGHT
		CALL	gend4
		MVI	C, DROP+BISHOP
		CALL	gend4
		MVI	C, DROP+ROOK

gend4:		MOV	A, M		; is this kind in reserve?
		INR	L
		ORA	A
		RZ
		PUSH	H
		MVI	L, FIRST
		MVI	A, LAST+1
		CALL	gendrop
		POP	H
		RET

gendrop:	STA	TMP		; drop on the empty squares from L to A
gendr1:		MOV	A, M
		ORA	A
		CZ	genput
		INR	L
		LDA	TMP
		CMP	L
		JNZ	gendr1
		RET

		; Add the move from C to L if that square allows it.
genadd:		MOV	A, M
		ORA	A
		JNZ	genhit
genput:		MOV	A, C		; a move without a capture
		STAX	D
		INR	E
		MOV	A, L
		STAX	D
		INR	E
		RET
genhit:		XRA	B		; the square is not empty
		CPI	8
		RC			; our own piece
		CPI	0F0h
		RNC			; the edge of the board
		ANI	07h
		CPI	KING
		JNZ	genh1
		STA	KHIT
genh1:		PUSH	D
		LDA	CAPP
		MOV	E, A
		MOV	A, C
		STAX	D
		INR	E
		MOV	A, L
		STAX	D
		INR	E
		MOV	A, E
		STA	CAPP
		POP	D
		RET

; -------------------------------------------------------
; make - play the move from C to B, keeping undo data in the frame
; Out:  the other side is to move
; -------------------------------------------------------
make:		LDA	FPAGE
		MOV	D, A
		MVI	E, OSRC
		MOV	A, C
		STAX	D
		INR	E
		MOV	A, B
		STAX	D
		MVI	H, BRDP
		MOV	L, B
		MOV	A, M
		MVI	E, OCAPT
		STAX	D
		DCR	E		; E = OMOVED
		MOV	A, C
		CPI	DROP
		JNC	make5

		MOV	L, C
		MOV	A, M		; the piece that moves
		MVI	M, 0
		STAX	D
		MOV	L, B
		MOV	C, M		; what it captures
		MOV	M, A
		ANI	07h
		CPI	PAWN
		JNZ	make1
		MOV	A, B		; a pawn on an end square becomes a rook
		CPI	FIRST
		JZ	make0
		CPI	LAST
		JNZ	make1
make0:		MOV	A, M
		ADI	ROOK-PAWN
		MOV	M, A
make1:		MOV	A, C		; a captured piece changes sides
		ANI	07h
		JZ	make9
		CPI	KING
		JZ	make9		; (kings only fall inside the search)
		MOV	C, A
		LDA	SIDE
		ADD	C
		ADI	RES
		MOV	L, A
		INR	M
		JMP	make9

make5:		SUI	DROP		; a drop: take the piece from the reserve
		MOV	C, A
		XRA	A
		STAX	D
		LDA	SIDE
		ADD	C
		MOV	M, A		; on the board
		ADI	RES
		MOV	L, A
		DCR	M

make9:		LXI	H, SIDE
		MOV	A, M
		XRI	BLACK
		MOV	M, A
		RET

; -------------------------------------------------------
; unmake - take back the move whose undo data is in the frame
; -------------------------------------------------------
unmake:		LXI	H, SIDE
		MOV	A, M
		XRI	BLACK
		MOV	M, A
		LDA	FPAGE
		MOV	D, A
		MVI	E, OTGT
		LDAX	D
		MOV	L, A		; HL = target
		MVI	E, OCAPT
		LDAX	D
		MOV	M, A		; put back what was there
		MOV	B, A
		INR	E		; E = OSRC
		LDAX	D
		CPI	DROP
		JNC	unmk5
		MOV	L, A
		MVI	E, OMOVED
		LDAX	D
		MOV	M, A
		MOV	A, B
		ANI	07h
		RZ
		CPI	KING
		RZ
		MOV	C, A
		LDA	SIDE
		ADD	C
		ADI	RES
		MOV	L, A
		DCR	M
		RET
unmk5:		SUI	DROP
		MOV	C, A
		LDA	SIDE
		ADD	C
		ADI	RES
		MOV	L, A
		INR	M
		RET

; -------------------------------------------------------
; flip - let the other side move. Keeps all registers but A and flags.
; -------------------------------------------------------
flip:		LDA	SIDE
		XRI	BLACK
		STA	SIDE
		RET

; -------------------------------------------------------
; legals - put every legal move of the side to move into RMV
; Out:  NRM = how many, CHK = 1 if that side is in check
; -------------------------------------------------------
legals:		CALL	flip		; in check, if the opponent could
		MVI	D, FRAME0+1	; take the king now
		CALL	gen
		CALL	flip
		LDA	KHIT
		ORA	A
		JZ	leg0
		MVI	A, 1
leg0:		STA	CHK

		XRA	A
		STA	NRM
		LXI	H, RMV
		SHLD	RPTR
		MVI	D, FRAME0
		MOV	A, D
		STA	FPAGE
		CALL	gen
		MOV	H, D
		MVI	L, OQEND
		MOV	M, E
		MVI	L, OCLIST
leg1:		LDA	CAPP
		CMP	L
		CNZ	legtry
		JNZ	leg1
		MVI	L, OQLIST
leg2:		LDA	FRAME0*256+OQEND
		CMP	L
		CNZ	legtry
		JNZ	leg2
		RET

legtry:		LDA	CAPP		; try the move at HL
		PUSH	PSW
		MOV	C, M
		INR	L
		MOV	B, M
		INR	L
		PUSH	H
		PUSH	B
		CALL	make
		MVI	D, FRAME0+1
		CALL	gen
		CALL	unmake
		POP	B
		LDA	KHIT
		ORA	A
		JNZ	legt1		; it leaves the king in check
		LHLD	RPTR
		MOV	M, C
		INX	H
		MOV	M, B
		LXI	D, 5
		DAD	D
		SHLD	RPTR
		LXI	H, NRM
		INR	M
legt1:		POP	H
		POP	PSW
		STA	CAPP
		MVI	A, 1
		ORA	A		; Z=0 for the loops above
		RET

; -------------------------------------------------------
; attacks - mark in ATT each square that side A attacks with the pieces
;           on the board, including squares with its own pieces
; -------------------------------------------------------
attacks:	MOV	B, A
		LXI	H, ATT
		MVI	C, 20
att0:		MVI	M, 0
		INX	H
		DCR	C
		JNZ	att0
		LXI	H, BRD+FIRST
att1:		MOV	A, M
		ORA	A
		JZ	att9
		XRA	B
		CPI	8
		JNC	att9
		MOV	C, L
		DCR	A
		JZ	attp
		DCR	A
		JZ	attn
		DCR	A
		JZ	attb
		DCR	A
		JZ	attr
		INR	L		; king
		CALL	attput
		DCR	L
		DCR	L
		CALL	attput
		JMP	att8
attp:		INR	L		; pawn
		MOV	A, B
		ORA	A
		JZ	attp1
		DCR	L
		DCR	L
attp1:		CALL	attput
		JMP	att8
attn:		INR	L		; knight
		INR	L
		CALL	attput
		INR	L
		CALL	attput
		MOV	L, C
		DCR	L
		DCR	L
		CALL	attput
		DCR	L
		CALL	attput
		JMP	att8
attb:		INR	L		; bishop
		INR	L
		CALL	attput
		JZ	attb
		MOV	L, C
attb1:		DCR	L
		DCR	L
		CALL	attput
		JZ	attb1
		JMP	att8
attr:		INR	L		; rook
		CALL	attput
		JZ	attr
		MOV	L, C
attr1:		DCR	L
		CALL	attput
		JZ	attr1
att8:		MOV	L, C
att9:		INR	L
		MOV	A, L
		CPI	LAST+1
		JNZ	att1
		RET
attput:		MOV	E, L		; mark square L. Z=1 if it is empty
		MVI	A, ATT-BRD
		ADD	L
		MOV	L, A
		MVI	M, 1
		MOV	L, E
		MOV	A, M
		ORA	A
		RET

; =======================================================
; 3. THE COMPUTER PLAYER
; =======================================================

; -------------------------------------------------------
; lt - compare signed numbers: C=1 if HL < DE. Keeps HL, DE, BC.
; -------------------------------------------------------
lt:		MOV	A, H
		XRA	D
		JM	lt1
		MOV	A, L
		SUB	E
		MOV	A, H
		SBB	D
		RET
lt1:		MOV	A, H		; different signs: HL < DE if HL < 0
		RAL
		RET

; -------------------------------------------------------
; neg - HL = -HL. Keeps the other registers but A.
; -------------------------------------------------------
neg:		MOV	A, L
		CMA
		MOV	L, A
		MOV	A, H
		CMA
		MOV	H, A
		INX	H
		RET

; -------------------------------------------------------
; eval - judge the position without looking ahead
; In:   the current frame holds the moves of the side to move
; Out:  HL = score, positive if it is good for the side to move
; -------------------------------------------------------
eval:		LXI	D, 0		; DE = score for white
		LXI	B, BRD+FIRST
eval1:		LDAX	B
		ORA	A
		JZ	eval4
		MOV	H, A
		ADD	A		; add its value from the table
		ADI	PVAL
		MOV	L, A
		MOV	A, H
		MVI	H, 0
		CPI	PAWN
		JZ	evalw
		CPI	PAWN+BLACK
		JZ	evalb
eval3:		MOV	A, M
		INX	H
		MOV	H, M
		MOV	L, A
		DAD	D
		XCHG
eval4:		INR	C
		MOV	A, C
		CPI	LAST+1
		JNZ	eval1

		; The reserves
		MVI	C, RES+1
eval5:		LDAX	B
		ORA	A
		JZ	eval7
		PUSH	B
		MOV	B, A		; B = how many
		MOV	A, C
		SUI	RES
		ADD	A
		ADI	RVAL
		MOV	L, A
		MVI	H, 0
		MOV	A, M
		INX	H
		MOV	H, M
		MOV	L, A
		XCHG
eval6:		DAD	D
		DCR	B
		JNZ	eval6
		XCHG
		POP	B
eval7:		INR	C
		MOV	A, C
		CPI	RES+BLACK+ROOK+1
		JNZ	eval5

		XCHG
		LDA	SIDE
		ORA	A
		CNZ	neg
		PUSH	H		; the score for the side to move

		; Freedom to move: 3 points for each move more than the
		; opponent has.
		LDA	FPAGE
		MOV	D, A
		MOV	H, A
		MVI	L, OCEND
		MOV	A, M
		INR	L
		ADD	M
		PUSH	PSW		; twice our moves, plus a constant
		INR	D		; list the opponent's in the next frame
		CALL	flip
		CALL	gen
		CALL	flip
		LDA	CAPP
		ADD	E
		MOV	C, A
		POP	PSW
		SUB	C		; twice the difference, even
		MOV	L, A
		MVI	H, 0
		JNC	eval8
		DCR	H
eval8:		MOV	D, H		; half of it is the difference
		MOV	E, L
		MOV	A, D
		RAR
		MOV	A, E
		RAR
		MOV	E, A
		DAD	D		; 2x + x
		POP	D
		DAD	D
		RET

evalw:		MOV	A, C		; white pawn: 5 for each step so far
		SUI	FIRST
		CALL	times5
		ADD	E
		MOV	E, A
		JNC	eval3
		INR	D
		JMP	eval3
evalb:		MVI	A, LAST		; black pawn
		SUB	C
		CALL	times5
		MOV	B, A
		MOV	A, E
		SUB	B
		MOV	E, A
		MVI	B, BRDP
		JNC	eval3
		DCR	D
		JMP	eval3
times5:		PUSH	B
		MOV	B, A
		ADD	A
		ADD	A
		ADD	B
		POP	B
		RET

; -------------------------------------------------------
; search - find the best score the side to move can force. This is a
;          "negamax" search with alpha-beta pruning.
; In:   the frame at FPAGE with OALPHA, OBETA, ODEPTH and OCAPS set
; Out:  HL = the score
; -------------------------------------------------------
search:		LHLD	NODES		; time is up?
		DCX	H
		SHLD	NODES
		MOV	A, H
		ORA	L
		JZ	abort

		LDA	FPAGE
		MOV	D, A
		CALL	gen
		LDA	KHIT		; if a king can be taken, the last move
		ORA	A		; was illegal or was mate
		JNZ	srwin
		LDA	CAPP
		MOV	B, A
		CPI	OCLIST
		JNZ	sr1
		MOV	A, E
		CPI	OQLIST
		JZ	srlose		; no move at all is a loss
sr1:		MOV	H, D
		MVI	L, OPTR
		MVI	M, OCLIST
		INR	L		; OCEND
		MOV	M, B
		INR	L		; OQEND
		MOV	M, E
		MVI	L, ODEPTH
		MOV	A, M
		ORA	A
		JNZ	srfull

		; Out of depth: take the score as it stands, or improve it
		; by capturing.
		CALL	eval
		XCHG
		LDA	FPAGE
		MOV	H, A
		MVI	L, OBEST
		MOV	M, E
		INR	L
		MOV	M, D
		MVI	L, OCAPS
		MOV	A, M
		ORA	A
		XCHG			; HL = score, D = page
		RZ			; no more captures allowed
		PUSH	H
		XCHG
		MVI	L, OQEND	; captures only
		MVI	M, OQLIST
		MVI	L, OBETA
		MOV	E, M
		INR	L
		MOV	D, M
		POP	H
		CALL	lt
		RNC			; score >= beta
		XCHG			; DE = score
		LDA	FPAGE
		MOV	H, A
		MVI	L, OALPHA
		CALL	raise
		JMP	srloop

srfull:		MVI	L, OBEST
		LXI	D, MINUSINF
		MOV	M, E
		INR	L
		MOV	M, D

		; The next move: first the captures, then the others
srloop:		LDA	FPAGE
		MOV	H, A
		MVI	L, OPTR
		MOV	A, M
		CPI	OQLIST
		JNC	srl1
		MVI	L, OCEND
		CMP	M
		JC	srl2
		MVI	A, OQLIST
srl1:		MVI	L, OQEND
		CMP	M
		JNC	srdone
srl2:		MOV	L, A
		MOV	C, M
		INR	L
		MOV	B, M
		INR	L
		MOV	A, L
		MVI	L, OPTR
		MOV	M, A
		CALL	make

		; Set up the next frame. Its limits are ours, seen from the
		; other side.
		LDA	FPAGE
		MOV	H, A
		MVI	L, OALPHA
		CALL	passneg		; our alpha is its beta
		MVI	L, OBETA
		CALL	passneg		; our beta is its alpha
		MVI	L, ODEPTH
		MOV	A, M
		INR	L
		MOV	B, M		; B = captures left
		ORA	A
		JZ	srl3
		DCR	A
		INR	B
srl3:		DCR	B
		INR	H
		MOV	M, B
		DCR	L
		MOV	M, A
		MOV	A, H
		STA	FPAGE

		CALL	search
		CALL	neg
		PUSH	H
		LXI	H, FPAGE
		DCR	M
		CALL	unmake
		POP	D		; DE = score of this move

		LDA	FPAGE
		MOV	H, A
		MVI	L, OBEST
		CALL	raise
		JNC	srloop		; not better than the best so far
		MVI	L, OALPHA
		CALL	raise
		JNC	srloop
		MVI	L, OBETA	; alpha = score: compare it with beta
		MOV	C, M
		INR	L
		MOV	B, M
		XCHG
		MOV	D, B
		MOV	E, C
		CALL	lt
		JC	srloop
		; The opponent would never let us get here

srdone:		LDA	FPAGE
		MOV	H, A
		MVI	L, OBEST
		MOV	A, M
		INR	L
		MOV	H, M
		MOV	L, A
		RET

srwin:		LXI	H, MATE		; MATE less the moves it takes
srw1:		LDA	FPAGE
		SUI	FRAME0
		MOV	E, A
		MOV	A, L
		SUB	E
		MOV	L, A
		RNC
		DCR	H
		RET
srlose:		CALL	srwin
		JMP	neg

; -------------------------------------------------------
; raise - if DE is greater than the number at HL, store it there
; Out:  C=1 if it was stored. Keeps DE and H.
; -------------------------------------------------------
raise:		PUSH	H
		MOV	A, M
		INR	L
		MOV	H, M
		MOV	L, A
		CALL	lt
		POP	H
		RNC
		MOV	M, E
		INR	L
		MOV	M, D
		RET

; -------------------------------------------------------
; passneg - store minus the number at HL in the next frame, alpha going
;           to beta and beta to alpha. Keeps H.
; -------------------------------------------------------
passneg:	MOV	E, M
		INR	L
		MOV	D, M
		DCR	L
		XCHG
		CALL	neg
		XCHG
		MOV	A, L
		XRI	OBETA
		MOV	L, A
		INR	H
		MOV	M, E
		INR	L
		MOV	M, D
		DCR	H
		RET

; -------------------------------------------------------
; choose - let the computer choose a move for the side to move
; In:   HL = settings: greatest depth, random points, positions (2)
;       RMV and NRM from legals, with at least one move
; Out:  BSTSRC, BSTTGT, BSTSCR
;
; It searches 1 move ahead, then 2, then 3 and so on. Each round starts
; with the best move of the one before. If the positions run out, the
; answer of the last complete round still stands.
; -------------------------------------------------------
choose:		MOV	A, M
		STA	RMAX
		INX	H
		MOV	A, M
		STA	RNOISE
		INX	H
		MOV	E, M
		INX	H
		MOV	D, M
		XCHG
		SHLD	NODES
		LHLD	RMV
		SHLD	BSTSRC
		XRA	A
		STA	RDEPTH
		LXI	H, 0
		SHLD	BSTSCR
		DAD	SP		; where to go on if time runs out
		SHLD	SAVESP
		CALL	savepos		; the position to return to

chround:	LXI	H, RDEPTH
		INR	M
		LDA	RMAX
		CMP	M
		RC
		CALL	progress	; show that it is working
		LXI	H, MINUSINF
		SHLD	RALPHA
		LXI	H, RMV
		SHLD	RPTR
		LDA	NRM
		STA	RCNT

chmove:		MVI	A, FRAME0
		STA	FPAGE
		LHLD	RPTR
		MOV	C, M
		INX	H
		MOV	B, M
		CALL	make
		CALL	getkey
		CALL	seen		; A = how often it has occurred
		LXI	H, 0		; a third time is a draw: 0 points
		CPI	2
		JNC	chm3
		PUSH	PSW

		MVI	H, FRAME0+1	; set up the search
		MVI	L, OALPHA
		LXI	D, MINUSINF
		MOV	M, E
		INR	L
		MOV	M, D
		; Moves within RNOISE of the best need a true score, because
		; luck may still put them first.
		PUSH	H
		LHLD	RALPHA
		CALL	neg
		LDA	RNOISE
		MOV	E, A
		MVI	D, 0
		DAD	D
		XCHG
		POP	H
		INR	L		; OBETA
		MOV	M, E
		INR	L
		MOV	M, D
		MVI	L, ODEPTH
		LDA	RDEPTH
		DCR	A
		MOV	M, A
		INR	L
		MVI	M, 4
		MOV	A, H
		STA	FPAGE
		CALL	search
		CALL	neg
		POP	PSW
		ORA	A
		JZ	chm3
		CALL	ismate		; been here before: take off 60 points
		JC	chm3
		LXI	D, -60
		DAD	D

chm3:		PUSH	H		; the score
		MVI	A, FRAME0
		STA	FPAGE
		CALL	unmake
		POP	D
		LHLD	RPTR
		INX	H
		INX	H
		MOV	M, E		; keep it with the move
		INX	H
		MOV	M, D
		INX	H
		PUSH	H
		LXI	H, RALPHA
		CALL	raise
		PUSH	D
		CALL	luck		; add the random points
		POP	H
		MOV	E, A
		MVI	D, 0
		DAD	D
		XCHG
		POP	H
		MOV	M, E
		INX	H
		MOV	M, D
		INX	H
		SHLD	RPTR
		LXI	H, RCNT
		DCR	M
		JNZ	chmove

		CALL	sort
		LHLD	RMV		; the best is now first
		SHLD	BSTSRC
		LHLD	RMV+2
		SHLD	BSTSCR
		CALL	ismate		; stop at a forced win or loss
		JNC	chround
		RET

		; Out of time: drop everything on the stack and restore the
		; position. The last complete round has set the best move.
abort:		LHLD	SAVESP
		SPHL
		JMP	loadpos

; -------------------------------------------------------
; ismate - C=1 if the score HL is a forced win or loss. Keeps HL.
; -------------------------------------------------------
ismate:		PUSH	H
		MOV	A, H
		ORA	A
		CM	neg
		XCHG
		LXI	H, MATELIM
		CALL	lt
		POP	H
		RET

; -------------------------------------------------------
; luck - A = a random number from 0 to RNOISE-1, or 0
; -------------------------------------------------------
luck:		CALL	random
		MOV	E, A
		MVI	D, 0
		LXI	H, 0
		LDA	RNOISE
		MVI	B, 8
luck1:		DAD	H		; HL = A * E
		RAL
		JNC	luck2
		DAD	D
luck2:		DCR	B
		JNZ	luck1
		MOV	A, H
		RET

; -------------------------------------------------------
; random - A = a random byte
; -------------------------------------------------------
random:		LHLD	RND		; RND = RND * 5 + 13849
		MOV	D, H
		MOV	E, L
		DAD	H
		DAD	H
		DAD	D
		LXI	D, 13849
		DAD	D
		SHLD	RND
		MOV	A, H
		RET

; -------------------------------------------------------
; sort - put the moves in RMV in order of their points, best first
; -------------------------------------------------------
sort:		LDA	NRM
		DCR	A
		RZ
		MOV	B, A		; passes left
		LXI	H, RMV+6
sort1:		PUSH	B
		PUSH	H
sort2:		MOV	A, L		; at the start of the list?
		CPI	RMV-RMV/256*256
		JNZ	sort3
		MOV	A, H
		CPI	RMV/256
		JZ	sort5
sort3:		PUSH	H		; compare with the one before
		LXI	D, 5
		DAD	D
		MOV	B, M
		DCX	H
		MOV	C, M		; BC = points of this one
		LXI	D, -5
		DAD	D
		MOV	D, M
		DCX	H
		MOV	E, M		; DE = points of the one before
		XCHG
		MOV	D, B
		MOV	E, C
		CALL	lt
		POP	H
		JNC	sort5		; in order
		XCHG			; exchange them
		LXI	H, -6
		DAD	D
		PUSH	H
		MVI	B, 6
sort4:		MOV	C, M
		LDAX	D
		MOV	M, A
		MOV	A, C
		STAX	D
		INX	H
		INX	D
		DCR	B
		JNZ	sort4
		POP	H
		JMP	sort2
sort5:		POP	H
		LXI	D, 6
		DAD	D
		POP	B
		DCR	B
		JNZ	sort1
		RET

; -------------------------------------------------------
; savepos, loadpos - keep a copy of the board, reserves and side
; -------------------------------------------------------
savepos:	LXI	H, BRD
		LXI	D, RMV+500
		JMP	copypos
loadpos:	LXI	D, BRD
		LXI	H, RMV+500
copypos:	MVI	B, SIDE-BRD+1
; copy B bytes from HL to DE
copy:		MOV	A, M
		STAX	D
		INX	H
		INX	D
		DCR	B
		JNZ	copy
		RET

; =======================================================
; 4. THE GAME
; =======================================================

; -------------------------------------------------------
; newgame - set up the pieces and forget the old game
; -------------------------------------------------------
newgame:	LXI	H, setup
		LXI	D, BRD
		MVI	B, 20
		CALL	copy
		LXI	H, BRD+20	; empty reserves, white to move
newg1:		MVI	M, 0
		INR	L
		MOV	A, L
		CPI	SIDE-BRD+1
		JNZ	newg1
		XRA	A
		STA	PLIES
		STA	RESULT
		CALL	unselect
		CALL	getkey
		CALL	storekey
		JMP	legals

setup:		DB	OFF, OFF, OFF
		DB	KING, ROOK, KNIGHT, BISHOP, PAWN, 0, 0
		DB	0, 0, 9, 11, 10, 12, 13
		DB	OFF, OFF, OFF

; -------------------------------------------------------
; getkey - pack the position into the 10 bytes at KBUF: two squares to a
;          byte, both reserves with 2 bits for each kind, and the side
; -------------------------------------------------------
getkey:		LXI	H, BRD+FIRST
		LXI	D, KBUF
		MVI	C, 7
getk1:		MOV	A, M
		INR	L
		ADD	A
		ADD	A
		ADD	A
		ADD	A
		ORA	M
		INR	L
		STAX	D
		INR	E
		DCR	C
		JNZ	getk1
		MVI	L, RES+PAWN
		CALL	getk2
		MVI	L, RES+BLACK+PAWN
		CALL	getk2
		LDA	SIDE
		STAX	D
		RET
getk2:		MVI	C, 4
		XRA	A
getk3:		ADD	A
		ADD	A
		ORA	M
		INR	L
		DCR	C
		JNZ	getk3
		STAX	D
		INR	E
		RET

; -------------------------------------------------------
; times10 - HL = A * 10 + DE
; -------------------------------------------------------
times10:	MOV	L, A
		MVI	H, 0
		DAD	H
		PUSH	D
		MOV	D, H
		MOV	E, L
		DAD	H
		DAD	H
		DAD	D
		POP	D
		DAD	D
		RET

; -------------------------------------------------------
; storekey - keep KBUF as the position after PLIES moves
; -------------------------------------------------------
storekey:	LDA	PLIES
		LXI	D, HKEY
		CALL	times10
		XCHG
		LXI	H, KBUF
		MVI	B, 10
		JMP	copy

; -------------------------------------------------------
; seen - A = how often the position in KBUF has occurred in the game
; -------------------------------------------------------
seen:		LDA	PLIES
		INR	A
		MOV	C, A		; positions to compare
		MVI	B, 0		; found
		LXI	H, HKEY
seen1:		PUSH	H
		LXI	D, KBUF
seen2:		LDAX	D
		CMP	M
		JNZ	seen3
		INX	H
		INR	E
		MOV	A, E
		CPI	KBUF-BRD+10
		JNZ	seen2
		INR	B
seen3:		POP	H
		LXI	D, 10
		DAD	D
		DCR	C
		JNZ	seen1
		MOV	A, B
		RET

; -------------------------------------------------------
; play - play the move from TSRC to TTGT for good: note it, and see
;        whether the game is over
; -------------------------------------------------------
play:		LDA	PLIES		; write the move as text
		LXI	D, HNOT
		CALL	times10
		LDA	TSRC
		MOV	C, A
		CPI	DROP
		JC	play1
		SUI	DROP
		CALL	letter		; a drop: P@7
		MOV	M, A
		INX	H
		MVI	M, '@'
		INX	H
		JMP	play3
play1:		MVI	B, BRDP
		LDAX	B
		ANI	07h
		CALL	letter		; N3-6 or B4x10
		MOV	M, A
		INX	H
		MOV	A, C
		CALL	putnum
		LDA	TTGT
		MOV	C, A
		MVI	B, BRDP
		LDAX	B
		ORA	A
		MVI	A, '-'
		JZ	play2
		MVI	A, 'x'
play2:		MOV	M, A
		INX	H
play3:		LDA	TTGT
		CALL	putnum
		PUSH	H		; the text goes on at HL

		MVI	A, FRAME0	; make the move and keep the undo data
		STA	FPAGE
		LDA	TSRC
		MOV	C, A
		LDA	TTGT
		MOV	B, A
		CALL	make
		CALL	undoptr
		XCHG
		LXI	H, FRAME0*256+OMOVED
		MVI	B, 4
		CALL	copy
		POP	H

		LDA	FRAME0*256+OMOVED
		ANI	07h
		CPI	PAWN
		JNZ	play4
		LDA	TTGT		; did a pawn become a rook?
		CPI	FIRST
		JZ	play5
		CPI	LAST
		JNZ	play4
play5:		MVI	M, '='
		INX	H
		MVI	M, 'R'
		INX	H

play4:		PUSH	H
		CALL	getkey
		CALL	seen		; before this move is in the list
		STA	TMP2
		LXI	H, PLIES
		INR	M
		CALL	storekey
		CALL	unselect
		CALL	legals
		POP	H

		LDA	NRM
		ORA	A
		JZ	play6
		LDA	CHK
		ORA	A
		JZ	play7
		MVI	M, '+'
		INX	H
play7:		MVI	B, 3
		LDA	TMP2
		CPI	2
		JNC	play8		; the same position three times
		INR	B
		LDA	PLIES
		CPI	MAXPLY
		JNC	play8		; the game is too long
		MVI	B, 0
		JMP	play8
play6:		MVI	B, 2		; no legal move: stuck
		LDA	CHK
		ORA	A
		JZ	play8
		DCR	B		; or checkmate
		MVI	M, '#'
		INX	H
play8:		MVI	M, 0
		MOV	A, B
		STA	RESULT
		RET

; undoptr - HL = place for the undo data of move number PLIES
undoptr:	LHLD	PLIES
		MVI	H, 0
		DAD	H
		DAD	H
		LXI	D, HUND
		DAD	D
		RET

; letter - A = the letter for kind A. Keeps HL and BC.
letter:		PUSH	H
		LXI	H, letters
		ADD	L
		MOV	L, A
		JNC	lett1
		INR	H
lett1:		MOV	A, M
		POP	H
		RET
letters:	DB	" PNBRK"

; putnum - write the number of square A at HL and advance HL
putnum:		SUI	FIRST-1
putnum0:	CPI	10		; write A (0-99)
		JC	putn2
		MVI	M, '0'
putn1:		INR	M
		SUI	10
		CPI	10
		JNC	putn1
		INX	H
putn2:		ADI	'0'
		MOV	M, A
		INX	H
		RET

; -------------------------------------------------------
; takeback - take back one move
; -------------------------------------------------------
takeback:	LXI	H, PLIES
		DCR	M
		CALL	undoptr
		LXI	D, FRAME0*256+OMOVED
		MVI	B, 4
		CALL	copy
		MVI	A, FRAME0
		STA	FPAGE
		JMP	unmake

; -------------------------------------------------------
; undo - take back a move, and the computer's before it
; -------------------------------------------------------
undo:		LDA	PLIES
		ORA	A
		RZ
		CALL	takeback
undo1:		LDA	PLIES
		ORA	A
		JZ	undo2
		LDA	PLAYER
		CPI	0FFh
		JZ	undo2
		LXI	H, SIDE
		CMP	M
		JZ	undo2
		CALL	takeback
		JMP	undo1
undo2:		XRA	A
		STA	RESULT
		CALL	unselect
		JMP	legals

; -------------------------------------------------------
; human - Z=1 if a person is to move, and the game is not over
; -------------------------------------------------------
human:		LDA	RESULT
		ORA	A
		RNZ
		LDA	PLAYER
		CPI	0FFh
		RZ
		LXI	H, SIDE
		CMP	M
		RET

; -------------------------------------------------------
; unselect - forget the selected piece, the hint and the message
; -------------------------------------------------------
unselect:	LXI	H, 0
		SHLD	MSG
		XRA	A
		STA	SELSQ
		STA	HINTT
		STA	TYPING
		RET

; -------------------------------------------------------
; findmv - look for the move from SELSQ to A in RMV. Z=1 if it is legal.
; -------------------------------------------------------
findmv:		MOV	B, A
		LDA	SELSQ
		MOV	C, A
		ORA	A
		JZ	findno
		LDA	NRM
		MOV	E, A
		ORA	A
		JZ	findno
		LXI	H, RMV
find1:		MOV	A, M
		CMP	C
		INX	H
		JNZ	find2
		MOV	A, M
		CMP	B
		RZ
find2:		PUSH	D
		LXI	D, 5
		DAD	D
		POP	D
		DCR	E
		JNZ	find1
findno:		MVI	A, 1
		ORA	A
		RET

; -------------------------------------------------------
; select - select the source A. If it has no legal move, say why.
; -------------------------------------------------------
select:		PUSH	PSW
		CALL	unselect
		POP	PSW
		STA	SELSQ
		LXI	H, RMV		; any legal move from there?
		LXI	D, 6
		MOV	C, A
		LDA	NRM
		ORA	A
		JZ	sel2
		MOV	B, A
sel1:		MOV	A, M
		CMP	C
		RZ			; yes
		DAD	D
		DCR	B
		JNZ	sel1

sel2:		XRA	A
		STA	SELSQ
		LXI	H, mnodrop
		MOV	A, C
		CPI	DROP
		JNC	say
		MVI	B, BRDP
		LDAX	B
		ANI	07h
		STA	KNAME
		PUSH	B
		MVI	D, FRAME0	; any move at all?
		CALL	gen
		POP	B
		LXI	H, FRAME0*256+OCLIST
sel3:		LDA	CAPP
		CMP	L
		JZ	sel4
		MOV	A, M
		CMP	C
		JZ	sel6
		INR	L
		INR	L
		JMP	sel3
sel4:		MVI	L, OQLIST
sel5:		MOV	A, L
		CMP	E
		JZ	sel7
		MOV	A, M
		CMP	C
		JZ	sel6
		INR	L
		INR	L
		JMP	sel5
sel7:		LXI	H, mblocked
		JMP	say
sel6:		LXI	H, mnosafe
		LDA	KNAME
		CPI	KING
		JZ	say
		LXI	H, mstill
		LDA	CHK
		ORA	A
		JNZ	say
		LXI	H, mpinned
; say - show the message at HL
say:		SHLD	MSG
		RET

; =======================================================
; 5. THE SCREEN
;
; The whole screen is kept in memory twice: as it should be, and as it is
; on the terminal. Drawing only changes the first copy. show then sends
; the characters that differ, which keeps a slow serial line usable.
; =======================================================

; styles
SNORMAL		EQU	0
SDIM		EQU	1
STITLE		EQU	2
SBRIGHT		EQU	3
SDOTS		EQU	4
SBLACK		EQU	5
SRED		EQU	6
SCHECK		EQU	7
SGREEN		EQU	8
SCURSOR		EQU	9
SEDGE		EQU	10

; the rows of the screen, from 0
RTITLE		EQU	0
RSTATUS		EQU	2
RATTACK		EQU	4
RBOARD		EQU	5
RNUMBER		EQU	10
RMARK		EQU	11
RRESERVE	EQU	13
RDROP		EQU	14
RMOVES		EQU	16
RKEYS		EQU	21

; -------------------------------------------------------
; clrscr - clear the terminal, and make both copies blank
; -------------------------------------------------------
clrscr:		XRA	A
		STA	TSTY
		CALL	outsty
		LXI	H, tclear
		CALL	outs
		MVI	A, 0FFh
		STA	TROW
		LXI	H, SCR
		LXI	D, 2000h
clrs1:		MOV	A, H		; characters are blank, styles are 0
		ANI	SCRSTY
		MVI	M, ' '
		JZ	clrs2
		MVI	M, SNORMAL
clrs2:		INX	H
		DCX	D
		MOV	A, D
		ORA	E
		JNZ	clrs1
		RET

; -------------------------------------------------------
; clrrow - blank row A, and set it to be compared by show
; -------------------------------------------------------
clrrow:		PUSH	PSW
		LXI	H, DIRTY
		ADD	L
		MOV	L, A
		MVI	M, 1
		POP	PSW
		MOV	B, A
		MVI	C, 0
		CALL	at
		MVI	A, SNORMAL
		STA	PSTY
		MVI	C, 80
clrr1:		MVI	A, ' '
		CALL	putc
		DCR	C
		JNZ	clrr1
		RET

; -------------------------------------------------------
; at - the next characters go to row B, column C. Keeps BC and DE.
; -------------------------------------------------------
at:		PUSH	D
		MOV	L, B		; row * 80
		MVI	H, 0
		DAD	H
		DAD	H
		DAD	H
		DAD	H
		MOV	D, H
		MOV	E, L
		DAD	H
		DAD	H
		DAD	D
		MVI	D, SCR/256
		MOV	E, C
		DAD	D
		SHLD	PPTR
		POP	D
		RET

; -------------------------------------------------------
; putc - put the character A on the screen in the style PSTY.
;        Keeps all registers but A.
; -------------------------------------------------------
putc:		PUSH	H
		LHLD	PPTR
		MOV	M, A
		MOV	A, H
		ADI	SCRSTY
		MOV	H, A
		LDA	PSTY
		MOV	M, A
		MOV	A, H
		SUI	SCRSTY
		MOV	H, A
		INX	H
		SHLD	PPTR
		POP	H
		RET

; -------------------------------------------------------
; puts - put the text at HL on the screen. Keeps BC and DE.
; -------------------------------------------------------
puts:		MOV	A, M
		ORA	A
		RZ
		CALL	putc
		INX	H
		JMP	puts

; putat - put the text at HL at row B, column C in style A
putat:		STA	PSTY
		PUSH	H
		CALL	at
		POP	H
		JMP	puts

; -------------------------------------------------------
; show - bring the terminal up to date
; -------------------------------------------------------
show:		MVI	B, 0		; B = row, C = column
show1:		LXI	H, DIRTY
		MOV	A, L
		ADD	B
		MOV	L, A
		MOV	A, M
		ORA	A
		JZ	show9
		MVI	M, 0
		MVI	C, 0
		CALL	at
		LHLD	PPTR
show2:		MOV	E, M		; compare the character
		MOV	A, H
		ADI	SCROLD
		MOV	H, A
		MOV	D, M
		SUI	SCRSTY		; and the style
		MOV	H, A
		MOV	A, D
		CMP	E
		MOV	D, M
		MOV	A, H
		JNZ	show3
		ADI	SCROLD
		MOV	H, A
		MOV	A, M
		CMP	D
		MOV	A, H
		JNZ	show4
show5:		SUI	SCRSTY+SCROLD
		MOV	H, A
		INX	H
		INR	C
		MOV	A, C
		CPI	80
		JNZ	show2
show9:		INR	B
		MOV	A, B
		CPI	24
		JNZ	show1

		XRA	A		; leave the terminal in normal style
		STA	TSTY
		JMP	outsty

		; This one is different: E = character, D = style
show3:		ADI	SCROLD
		MOV	H, A
show4:		MOV	M, D		; remember it
		MOV	A, H
		SUI	SCRSTY
		MOV	H, A
		MOV	M, E
		LDA	TROW		; is the terminal's cursor there?
		CMP	B
		JNZ	show6
		LDA	TCOL
		CMP	C
		JZ	show7
show6:		CALL	outpos
show7:		LDA	TSTY
		CMP	D
		JZ	show8
		MOV	A, D
		STA	TSTY
		CALL	outsty
show8:		MOV	A, E
		CALL	siotx
		LDA	TCOL
		INR	A
		STA	TCOL
		MOV	A, H
		ADI	SCRSTY
		MOV	H, A
		JMP	show5

; -------------------------------------------------------
; outpos - move the terminal's cursor to row B, column C.
;          Keeps all registers but A.
; -------------------------------------------------------
outpos:		PUSH	B
		MOV	A, B
		STA	TROW
		MOV	A, C
		STA	TCOL
		MVI	A, ESC
		CALL	siotx
		MVI	A, '['
		CALL	siotx
		PUSH	B
		MOV	A, B
		INR	A
		CALL	outdec
		MVI	A, 3Bh		; semicolon
		CALL	siotx
		POP	B
		MOV	A, C
		INR	A
		CALL	outdec
		MVI	A, 'H'
		CALL	siotx
		POP	B
		RET

; -------------------------------------------------------
; outsty - send the control code for style A. Keeps all registers but A.
; -------------------------------------------------------
outsty:		PUSH	H
		PUSH	D
		MOV	E, A
		LXI	H, stmono
		LDA	MONO
		ORA	A
		JNZ	outs1
		LXI	H, stcolor
outs1:		MOV	A, E
		ORA	A
		JZ	outs3
outs2:		MOV	A, M		; skip E texts
		INX	H
		ORA	A
		JNZ	outs2
		DCR	E
		JNZ	outs2
outs3:		MVI	A, ESC
		CALL	siotx
		MVI	A, '['
		CALL	siotx
		CALL	outs
		MVI	A, 'm'
		CALL	siotx
		POP	D
		POP	H
		RET

; -------------------------------------------------------
; drawall - draw every row. drawgame - every row that a move changes
; -------------------------------------------------------
drawall:	MVI	A, 23
drwa1:		PUSH	PSW
		CALL	clrrow
		POP	PSW
		DCR	A
		JP	drwa1
		LXI	B, RTITLE*256+5
		LXI	H, ttitle
		MVI	A, STITLE
		CALL	putat
		LXI	B, RTITLE*256+16
		LXI	H, tsubt
		MVI	A, SDIM
		CALL	putat
		CALL	drawwho

		LXI	B, RBOARD*256+5	; the edges of the board
		CALL	drwedge
		LXI	B, RBOARD*256+405h
		CALL	drwedge

		LXI	B, RKEYS*256+5
		LXI	H, tkeys1
		MVI	A, SDIM
		CALL	putat
		INX	H
		INR	B
		CALL	at2puts
		INX	H
		INR	B
		CALL	at2puts

drawgame:	CALL	drwstat
		CALL	drawatt
		CALL	drawbrd
		CALL	drawnum
		CALL	drawmark
		CALL	drawres
		JMP	drawmvs

at2puts:	PUSH	H
		CALL	at
		POP	H
		JMP	puts

drwedge:	MVI	A, SEDGE
		STA	PSTY
		CALL	at
		MVI	C, 70
drwe1:		MVI	A, '='
		CALL	putc
		DCR	C
		JNZ	drwe1
		RET

; -------------------------------------------------------
; drawwho - who plays, at the right end of the title row
; -------------------------------------------------------
drawwho:	LXI	B, RTITLE*256+64
		LXI	H, ttwo
		LDA	PLAYER
		CPI	0FFh
		MVI	A, SDIM
		JZ	putat
		MVI	C, 44
		LXI	H, tyou
		CALL	putat
		LDA	PLAYER
		CALL	sidenm
		CALL	puts
		LXI	H, tcomp
		CALL	puts
		LXI	H, teasy
		LDA	LEVEL
		ORA	A
		JZ	puts
		LXI	H, tmedium
		DCR	A
		JZ	puts
		LXI	H, thard
		JMP	puts

; sidenm - HL = the name of side A
sidenm:		LXI	H, twhite
		ORA	A
		RZ
		LXI	H, tblack
		RET

; -------------------------------------------------------
; drwstat - the message, or whose turn it is
; -------------------------------------------------------
drwstat:	MVI	A, RSTATUS
		CALL	clrrow
		LXI	B, RSTATUS*256+5
		CALL	at
		MVI	A, SBRIGHT
		STA	PSTY
		LDA	TYPING
		ORA	A
		JNZ	drwtype
		LHLD	MSG
		MOV	A, H
		ORA	L
		JNZ	putmsg
		LDA	RESULT
		ORA	A
		JNZ	drwres
		LDA	SIDE
		CALL	sidenm
		CALL	puts
		CALL	human
		LXI	H, tthink
		JNZ	puts
		LXI	H, ttomove
		CALL	puts
		LDA	CHK
		ORA	A
		LXI	H, tdot
		JZ	puts
		LXI	H, tincheck
		JMP	puts

drwres:		LXI	H, tdraw3	; the game is over
		CPI	3
		JZ	puts
		LXI	H, tlong
		JNC	puts
		LXI	H, tmate
		CPI	1
		JZ	drwr1
		LXI	H, tstuck
drwr1:		CALL	puts
		LDA	SIDE		; the other side wins
		XRI	BLACK
		CALL	sidenm
		CALL	puts
		LXI	H, twins
		JMP	puts

; putmsg - a message. In it, % stands for the piece KNAME.
putmsg:		MOV	A, M
		ORA	A
		RZ
		INX	H
		CPI	'%'
		JZ	putm1
		CALL	putc
		JMP	putmsg
putm1:		PUSH	H
		LXI	H, tkinds
		LDA	KNAME
		MOV	E, A
putm2:		DCR	E
		JZ	putm4
putm3:		MOV	A, M
		INX	H
		ORA	A
		JNZ	putm3
		JMP	putm2
putm4:		CALL	puts
		POP	H
		JMP	putmsg

drwtype:	LXI	H, tmove	; a move being typed
		CALL	puts
		LDA	SELSQ
		SUI	DROP
		JC	drwt1
		CALL	letter
		CALL	putc
		MVI	A, '@'
		CALL	putc
drwt1:		LXI	H, TBUF
		CALL	puts
		MVI	A, '_'
		JMP	putc

; -------------------------------------------------------
; drawatt - marks above the squares the opponent attacks
; -------------------------------------------------------
drawatt:	MVI	A, RATTACK
		CALL	clrrow
		LDA	MARKS
		ORA	A
		RZ
		LDA	PLAYER		; attacks by the player's opponent, or
		CPI	0FFh		; of whoever is to move
		JNZ	drwt5
		LDA	SIDE
drwt5:		XRI	BLACK
		CALL	attacks
		MVI	A, SRED
		STA	PSTY
		MVI	D, FIRST
drwt6:		LXI	H, ATT
		MOV	A, L
		ADD	D
		MOV	L, A
		MOV	A, M
		ORA	A
		MVI	B, RATTACK
		LXI	H, tattack
		CNZ	putmark
		INR	D
		MOV	A, D
		CPI	LAST+1
		JNZ	drwt6
		RET

; putmark - put the text at HL in row B at the middle of square D
putmark:	CALL	colof
		INR	C
		JMP	at2puts

; colof - C = the first column of square D
colof:		MOV	A, D		; 5 * D - 10
		ADD	A
		ADD	A
		ADD	D
		SUI	10
		MOV	C, A
		RET

; -------------------------------------------------------
; drawbrd - the 14 squares with their pieces
; -------------------------------------------------------
drawbrd:	MVI	A, RBOARD+1
		CALL	clrrow
		MVI	A, RBOARD+2
		CALL	clrrow
		MVI	A, RBOARD+3
		CALL	clrrow
		MVI	D, FIRST
drwb1:		CALL	drawsq
		INR	D
		MOV	A, D
		CPI	LAST+1
		JNZ	drwb1
		RET

drawsq:		MVI	H, BRDP		; draw square D
		MOV	L, D
		MOV	A, M
		STA	TMP
		ANI	07h		; HL = its picture, 15 characters
		MOV	L, A
		MVI	H, 0
		MOV	A, L
		ADD	A
		ADD	A
		ADD	A
		ADD	A
		SUB	L
		LXI	H, tpieces
		MOV	C, A
		MVI	B, 0
		DAD	B
		CALL	colof
		MVI	B, RBOARD+1
		MVI	E, 15
drwq1:		PUSH	H
		CALL	at
		POP	H
drwq2:		MOV	A, M
		CPI	' '
		JNZ	drwq3
		MVI	A, SDOTS	; the square behind the piece
		STA	PSTY
		MOV	A, D
		ANI	01h
		MVI	A, ' '
		JNZ	drwq6
		MVI	A, '.'		; dark squares have dots
		JMP	drwq6
drwq3:		PUSH	PSW
		LDA	TMP
		CPI	BLACK
		MVI	A, SBRIGHT
		JC	drwq4
		MVI	A, SBLACK
drwq4:		STA	PSTY
		LDA	CHK		; a king in check stands out
		ORA	A
		JZ	drwq5
		LDA	SIDE
		ADI	KING
		PUSH	H
		LXI	H, TMP
		CMP	M
		POP	H
		JNZ	drwq5
		MVI	A, SCHECK
		STA	PSTY
drwq5:		POP	PSW
		CPI	'B'		; a letter? black has small ones
		JC	drwq6
		CPI	'S'
		JNC	drwq6
		PUSH	B
		MOV	B, A
		LDA	TMP
		ANI	BLACK
		ADD	A
		ADD	A
		ORA	B
		POP	B
drwq6:		CALL	putc
		INX	H
		DCR	E
		RZ
		MOV	A, E
		CPI	10
		JZ	drwq7
		CPI	5
		JNZ	drwq2
drwq7:		INR	B
		JMP	drwq1

; -------------------------------------------------------
; drawnum - the numbers of the squares, and the cursor
; -------------------------------------------------------
drawnum:	MVI	A, RNUMBER
		CALL	clrrow
		MVI	D, FIRST
drwn1:		CALL	colof
		MVI	B, RNUMBER
		INR	C
		CALL	at
		MVI	A, SNORMAL
		STA	PSTY
		CALL	human
		JNZ	drwn2
		LDA	CURSOR
		CMP	D
		JNZ	drwn2
		MVI	A, SCURSOR
		STA	PSTY
		MOV	A, D		; [10] needs four columns
		CPI	FIRST+9
		JC	drwn4
		DCR	C
		CALL	at
drwn4:		LXI	H, SBUF
		MVI	M, '['
		INX	H
		MOV	A, D
		CALL	putnum
		MVI	M, ']'
		INX	H
		MVI	M, 0
		LXI	H, SBUF
		CALL	puts
		JMP	drwn3
drwn2:		INR	C
		CALL	at
		LXI	H, SBUF
		MOV	A, D
		CALL	putnum
		MVI	M, 0
		LXI	H, SBUF
		CALL	puts
drwn3:		INR	D
		MOV	A, D
		CPI	LAST+1
		JNZ	drwn1
		RET

; -------------------------------------------------------
; drawmark - marks below the squares: the last move, the selected piece
;            and where it can go
; -------------------------------------------------------
drawmark:	MVI	A, RMARK
		CALL	clrrow
		LDA	PLIES
		ORA	A
		JZ	drwm1
		MVI	A, SDIM
		STA	PSTY
		LXI	H, PLIES
		DCR	M
		CALL	undoptr
		LXI	D, PLIES
		LDAX	D
		INR	A
		STAX	D
		INX	H
		INX	H
		MOV	D, M		; source and target of the last move
		INX	H
		PUSH	H
		MOV	A, D
		CPI	DROP
		LXI	H, tlast
		MVI	B, RMARK
		CC	putmark
		POP	H
		MOV	D, M
		LXI	H, tlast
		CALL	putmark

drwm1:		LDA	SELSQ
		ORA	A
		RZ
		MOV	D, A
		MVI	A, STITLE
		STA	PSTY
		MOV	A, D
		CPI	DROP
		LXI	H, tsel
		MVI	B, RMARK
		CC	putmark
		MVI	A, SGREEN
		STA	PSTY
		MVI	D, FIRST
drwm2:		LDA	HINTT		; a hint shows only its own target
		ORA	A
		JZ	drwm3
		CMP	D
		JNZ	drwm4
drwm3:		PUSH	D
		MOV	A, D
		CALL	findmv
		POP	D
		LXI	H, ttarget
		MVI	B, RMARK
		CZ	putmark
drwm4:		INR	D
		MOV	A, D
		CPI	LAST+1
		JNZ	drwm2
		RET

; -------------------------------------------------------
; drawres - both reserves
; -------------------------------------------------------
drawres:	MVI	A, RRESERVE
		CALL	clrrow
		MVI	A, RDROP
		CALL	clrrow
		LXI	B, RRESERVE*256+5
		LXI	H, twres
		MVI	A, SNORMAL
		CALL	putat
		MVI	A, SBRIGHT
		MVI	E, RES+PAWN
		CALL	putres
		LXI	B, RRESERVE*256+42
		LXI	H, tbres
		MVI	A, SNORMAL
		CALL	putat
		MVI	A, SBLACK
		MVI	E, RES+BLACK+PAWN
		CALL	putres

		LDA	SELSQ		; dropping one?
		SUI	DROP
		RC
		STA	KNAME
		LDA	HINTT
		ORA	A
		RNZ
		LXI	B, RDROP*256+5
		CALL	at
		MVI	A, STITLE
		STA	PSTY
		LXI	H, tdrop
		JMP	putmsg

putres:		STA	PSTY		; list the reserve at E
		MVI	D, BRDP
		LXI	B, 1		; C = kind, B = pieces so far
putr1:		LDAX	D
		INR	E
		ORA	A
		JZ	putr3
		MOV	H, A		; H = how many
putr2:		MOV	A, C
		PUSH	H
		CALL	letter
		POP	H
		MOV	L, A
		MOV	A, E		; small letters for black
		ANI	BLACK
		ADD	A
		ADD	A
		ORA	L
		CALL	putc
		MVI	A, ' '
		CALL	putc
		INR	B
		DCR	H
		JNZ	putr2
putr3:		INR	C
		MOV	A, C
		CPI	KING
		JNZ	putr1
		MOV	A, B
		ORA	A
		RNZ
		LXI	H, tempty
		JMP	puts

; -------------------------------------------------------
; drawmvs - the end of the move list, as four rows of three pairs
; -------------------------------------------------------
drawmvs:	MVI	A, RMOVES+3
drwv1:		PUSH	PSW
		CALL	clrrow
		POP	PSW
		DCR	A
		CPI	RMOVES-1
		JNZ	drwv1
		LDA	PLIES
		ORA	A
		RZ

		; Start with a full row such that the last move fits
		MVI	D, 0		; D = first move to show
drwv2:		LDA	PLIES
		SUB	D
		CPI	25
		JC	drwv3
		MVI	A, 6
		ADD	D
		MOV	D, A
		JMP	drwv2

drwv3:		LXI	B, RMOVES*256+5
drwv4:		CALL	at
		MOV	A, D		; white's move: with its number
		RRC
		JC	drwv5
		INR	A
		LXI	H, SBUF
		CALL	putnum0
		MVI	M, '.'
		INX	H
		MVI	M, 0
		LXI	H, SBUF
		CALL	puts
		MOV	A, C
		ADI	4
		MOV	C, A
		CALL	at
drwv5:		PUSH	D
		MOV	A, D
		LXI	D, HNOT
		CALL	times10
		CALL	puts
		POP	D
		MOV	A, C		; the next column
		ADI	10
		MOV	C, A
		CPI	5+72
		JC	drwv6
		MVI	C, 5
		INR	B
drwv6:		INR	D
		LDA	PLIES
		CMP	D
		JNZ	drwv4
		RET

; -------------------------------------------------------
; progress - one more dot behind "is thinking"
; -------------------------------------------------------
progress:	LDA	RDEPTH
		CPI	2
		RC
		LXI	B, RSTATUS*256+70
prog1:		DCR	C		; find the end of the text
		CALL	at
		LHLD	PPTR
		MOV	A, M
		CPI	' '
		JZ	prog1
		INR	C
		CALL	at
		MVI	A, SBRIGHT
		STA	PSTY
		MVI	A, '.'
		CALL	putc
		MVI	A, 1
		STA	DIRTY+RSTATUS
		JMP	show

; -------------------------------------------------------
; page - show the page of text at HL and wait for a key
; -------------------------------------------------------
page:		PUSH	H
		MVI	A, 23
page1:		PUSH	PSW
		CALL	clrrow
		POP	PSW
		DCR	A
		JP	page1
		POP	H
		LXI	B, 5
		MVI	A, STITLE
		CALL	putat
		INX	H
		INR	B
		MVI	A, SNORMAL
		STA	PSTY
page2:		MOV	A, M		; rows of text, until a 1
		CPI	1
		JZ	page3
		CALL	at2puts
		INX	H
		INR	B
		JMP	page2
page3:		LXI	B, 23*256+5
		LXI	H, tanykey
		MVI	A, SDIM
		CALL	putat
		CALL	show
		JMP	getch

; =======================================================
; 6. THE KEYBOARD AND THE MAIN LOOP
; =======================================================

; -------------------------------------------------------
; getch - wait for a key. Small letters become capitals.
; Out:  A = the character, or KLEFT, KRIGHT, ESC
; The time it takes also stirs the random numbers.
; -------------------------------------------------------
KLEFT		EQU	1
KRIGHT		EQU	2

getch:		LHLD	RND
getc1:		INX	H
		CALL	sioavail
		JZ	getc1
		SHLD	RND
		CALL	siorx
		ANI	7Fh
		CPI	1Bh		; ESC [ from an 8-bit terminal is 9Bh
		JZ	getc2
		CPI	'a'
		RC
		CPI	'z'+1
		RNC
		SUI	20h
		RET

getc2:		CALL	getwait		; what follows ESC?
		MVI	A, ESC
		RZ
		CALL	siorx
		ANI	7Fh
		CPI	'['
		JZ	getc3
		CPI	'O'
		JZ	getc3
		JMP	getc4
getc3:		CALL	getwait		; the last character is @ to ~
		MVI	A, 0
		RZ
		CALL	siorx
		ANI	7Fh
		CPI	'@'
		JC	getc3
getc4:		CPI	'C'
		JZ	getc5
		CPI	'D'
		MVI	A, KLEFT
		RZ
		XRA	A
		RET
getc5:		MVI	A, KRIGHT
		RET

; getwait - wait a moment for a character. Z=1 if none came.
getwait:	LXI	B, 6000		; about a quarter of a second
getw1:		CALL	sioavail
		RNZ
		DCX	B
		MOV	A, B
		ORA	C
		JNZ	getw1
		RET

; flush - forget keys that were pressed in the meantime
flush:		CALL	sioavail
		RZ
		CALL	siorx
		JMP	flush

; -------------------------------------------------------
; main - the program starts here
; -------------------------------------------------------
main:		CALL	flush
		LXI	H, tstart	; color or not?
		CALL	outs
main1:		CALL	getch
		SUI	'1'
		CPI	2
		JNC	main1
		STA	MONO
		MVI	A, 1
		STA	LEVEL
		MVI	A, FIRST+4
		STA	CURSOR
		LXI	H, thide
		CALL	outs
		CALL	newgame
redraw:		CALL	clrscr
again:		CALL	drawall
		JMP	loop1

		; A move or anything else has changed the board
loop:		CALL	drawgame
loop1:		CALL	show
		CALL	human
		JZ	keys
		LDA	RESULT
		ORA	A
		JNZ	keys

		; The computer's turn
		LDA	LEVEL
		ADD	A
		ADD	A
		MOV	E, A
		MVI	D, 0
		LXI	H, levels
		DAD	D
		CALL	choose
		LHLD	BSTSRC
		SHLD	TSRC
		CALL	play
		CALL	flush
		JMP	loop

		; Only the cursor or the message has changed
loopcur:	CALL	drawnum
loopmsg:	CALL	drwstat
		CALL	show

keys:		CALL	getch
		MOV	C, A
		LDA	TYPING
		ORA	A
		JNZ	typing
		MOV	A, C

		CPI	'Q'
		JZ	quit
		CPI	0Ch		; control-L
		JZ	redraw
		LXI	H, prules
		CPI	'?'
		JZ	help
		LXI	H, ptips
		CPI	'T'
		JZ	help
		CPI	'G'
		JZ	kgame
		CPI	'S'
		JZ	ksides
		CPI	'L'
		JZ	klevel
		CPI	'A'
		JZ	kmarks
		CPI	'U'
		JZ	kundo

		CALL	human		; the rest is only for a player
		JNZ	keys
		MOV	A, C
		CPI	KLEFT
		JZ	kleft
		CPI	KRIGHT
		JZ	kright
		CPI	' '
		JZ	kchoose
		CPI	CR
		JZ	kchoose
		CPI	ESC
		JZ	kesc
		CPI	'H'
		JZ	khint
		CPI	'P'
		MVI	B, PAWN
		JZ	kdrop
		CPI	'N'
		MVI	B, KNIGHT
		JZ	kdrop
		CPI	'B'
		MVI	B, BISHOP
		JZ	kdrop
		CPI	'R'
		MVI	B, ROOK
		JZ	kdrop
		CPI	'@'
		JZ	kat
		CPI	'0'
		JC	keys
		CPI	'9'+1
		JNC	keys

		LDA	SELSQ		; a digit starts a typed move
		CPI	DROP
		CC	unselect
		CALL	typenew
		JMP	typing

help:		CALL	page
		JMP	again

kgame:		CALL	newgame
		JMP	loop

ksides:		LXI	H, PLAYER	; white, black, two players
		MOV	A, M
		ORA	A
		MVI	M, BLACK
		JZ	ksid1
		CPI	BLACK
		MVI	M, 0FFh
		JZ	ksid1
		MVI	M, 0
ksid1:		CALL	newgame
		JMP	again

klevel:		LXI	H, LEVEL
		INR	M
		MOV	A, M
		CPI	3
		JNZ	again
		MVI	M, 0
		JMP	again

kmarks:		LDA	MARKS
		XRI	1
		STA	MARKS
		CALL	drawatt
		CALL	show
		JMP	keys

kundo:		CALL	undo
		JMP	loop

kesc:		CALL	unselect
		JMP	loop

kleft:		LXI	H, CURSOR
		DCR	M
		MOV	A, M
		CPI	FIRST-1
		JNZ	loopcur
		MVI	M, LAST
		JMP	loopcur

kright:		LXI	H, CURSOR
		INR	M
		MOV	A, M
		CPI	LAST+1
		JNZ	loopcur
		MVI	M, FIRST
		JMP	loopcur

		; SPACE or RETURN: finish a move, or select a piece
kchoose:	LDA	CURSOR
target:		STA	TTGT
		CALL	findmv
		JNZ	kch1
		LDA	SELSQ
		STA	TSRC
		LDA	TTGT
		STA	CURSOR
		CALL	play
		JMP	loop
kch1:		LDA	TTGT		; our own piece here?
		MOV	C, A
		LDA	SELSQ
		CMP	C
		JZ	kesc		; chosen twice: forget it
		CALL	isown
		JNZ	kesc
		MOV	A, C
		CALL	select
		JMP	loop

; isown - Z=1 if square C holds a piece of the side to move. Keeps C.
isown:		MVI	B, BRDP
		LDAX	B
		ORA	A
		JZ	isno
		LXI	H, SIDE
		XRA	M
		ANI	BLACK
		RET
isno:		INR	A
		RET

		; P N B R: select a piece from the reserve
kdrop:		MOV	A, B
		STA	KNAME
		ADI	DROP
		MOV	C, A
		LDA	SELSQ
		CMP	C
		JZ	kesc
		LDA	SIDE
		ADD	B
		ADI	RES
		MOV	L, A
		MVI	H, BRDP
		MOV	A, M
		ORA	A
		JNZ	kdrp1
		PUSH	B
		CALL	unselect
		POP	B
		LXI	H, mnone
		CALL	say
		JMP	loop
kdrp1:		MOV	A, C
		CALL	select
		JMP	loop

kat:		LDA	SELSQ		; P@: go on by typing the square
		CPI	DROP
		JC	keys
		CALL	typenew
		JMP	loopmsg

		; H: what would the computer play?
khint:		CALL	unselect
		LXI	H, tlook
		CALL	say
		CALL	drawmark
		CALL	drwstat
		CALL	show
		LXI	H, hintset
		CALL	choose
		CALL	unselect
		CALL	flush
		LDA	BSTSRC
		STA	SELSQ
		LDA	BSTTGT
		STA	HINTT
		STA	CURSOR
		LXI	H, mhint
		CALL	say
		JMP	loop

; -------------------------------------------------------
; typing - a key C while a move is being typed
; -------------------------------------------------------
typenew:	MVI	A, 1
		STA	TYPING
		XRA	A
		STA	TLEN
		STA	TBUF
		RET

typing:		MOV	A, C
		CPI	CR
		JZ	typed
		CPI	ESC
		JZ	kesc
		CPI	08h		; backspace and delete
		JZ	typeb
		CPI	7Fh
		JZ	typeb
		CPI	'0'
		JC	type1
		CPI	'9'+1
		JC	type2
type1:		MVI	B, '-'
		CPI	'-'
		JZ	type3
		CPI	' '
		JZ	type3
		MVI	B, 'x'
		CPI	'X'
		JZ	type3
		JMP	keys
type2:		MOV	B, A
type3:		LDA	TLEN
		CPI	6
		JNC	keys
		INR	A
		STA	TLEN
		ADI	TBUF-BRD-1
		MOV	L, A
		MVI	H, BRDP
		MOV	M, B
		INR	L
		MVI	M, 0
		JMP	loopmsg
typeb:		LDA	TLEN
		ORA	A
		JZ	kesc
		DCR	A
		STA	TLEN
		ADI	TBUF-BRD
		MOV	L, A
		MVI	H, BRDP
		MVI	M, 0
		JMP	loopmsg

		; RETURN: play what has been typed
typed:		XRA	A
		STA	TYPING
		LXI	H, TBUF
		CALL	number
		JNC	typebad
		MOV	C, A
		LDA	SELSQ
		CPI	DROP
		MOV	A, C
		JNC	typed2		; the target of a drop
		CALL	isown
		JNZ	typenot
		MOV	A, C
		STA	CURSOR
		CALL	select
		LXI	H, TBUF
		CALL	number
		MOV	A, M
		ORA	A
		JZ	loop		; only one number: select that piece
		INX	H
		CALL	number
		JNC	typebad
		MOV	C, A
		LDA	SELSQ
		ORA	A
		JZ	loop		; it can't move: the message says why
		MOV	A, C
typed2:		STA	TTGT
		CALL	findmv
		LDA	TTGT
		JZ	target
		CALL	unselect
		LXI	H, mcant
		CALL	say
		JMP	loop
typenot:	CALL	unselect
		LXI	H, mnotyou
		CALL	say
		JMP	loop
typebad:	CALL	unselect
		LXI	H, mbad
		CALL	say
		JMP	loop

; number - read a square number at HL and advance HL
; Out:  C=1 and A = the square if it is 1-14
number:		MVI	B, 0
numb1:		MOV	A, M
		SUI	'0'
		JC	numb2
		CPI	10
		JNC	numb2
		MOV	C, A
		MOV	A, B
		ADD	A
		ADD	A
		ADD	B
		ADD	A
		ADD	C
		MOV	B, A
		INX	H
		CPI	20
		JC	numb1
numb2:		MOV	A, B
		ORA	A
		RZ			; C=0
		ADI	FIRST-1
		CPI	LAST+1
		RET

quit:		XRA	A
		CALL	outsty
		LXI	H, tquit
		CALL	outs
		HLT
		JMP	start

; =======================================================
; 7. TEXTS
; =======================================================

; The levels and the hint: greatest depth, random points, and how many
; positions the search may visit
levels:		DB	1, 90
		DW	0FFFFh
		DB	3, 20
		DW	0FFFFh
		DB	12, 3
		DW	6000
hintset:	DB	12, 1
		DW	1000

; What the styles send between ESC [ and m
stmono:		DB	"0", 0		; normal
		DB	"0", 0		; dim
		DB	"0", 3Bh, "1", 0	; title
		DB	"0", 3Bh, "1", 0	; bright
		DB	"0", 0		; dots
		DB	"0", 0		; black's pieces
		DB	"0", 3Bh, "1", 0	; red
		DB	"0", 3Bh, "7", 0	; king in check
		DB	"0", 3Bh, "1", 0	; green
		DB	"0", 3Bh, "7", 0	; cursor
		DB	"0", 0		; edge
stcolor:	DB	"0", 3Bh, "37", 3Bh, "40", 0
		DB	"0", 3Bh, "36", 3Bh, "40", 0
		DB	"0", 3Bh, "1", 3Bh, "33", 3Bh, "40", 0
		DB	"0", 3Bh, "1", 3Bh, "37", 3Bh, "40", 0
		DB	"0", 3Bh, "34", 3Bh, "40", 0
		DB	"0", 3Bh, "1", 3Bh, "35", 3Bh, "40", 0
		DB	"0", 3Bh, "1", 3Bh, "31", 3Bh, "40", 0
		DB	"0", 3Bh, "1", 3Bh, "37", 3Bh, "41", 0
		DB	"0", 3Bh, "1", 3Bh, "32", 3Bh, "40", 0
		DB	"0", 3Bh, "7", 3Bh, "37", 3Bh, "40", 0
		DB	"0", 3Bh, "33", 3Bh, "40", 0

; The pieces, three rows of 5 characters. A space shows the square.
tpieces:	DB	"     ", "     ", "     "
		DB	"     ", " (P) ", " /_\ "
		DB	"  _  ", " /N| ", " /_\ "
		DB	"  ^  ", " (B) ", " /_\ "
		DB	"|_|_|", " |R| ", " /_\ "
		DB	"  +  ", " (K) ", " /_\ "

tstart:		DB	ESC, "[0m", ESC, "[2J", ESC, "[1", 3Bh, "1H"
		DB	"MONORANK - chess with one dimension"
		DB	CR, LF, LF
		DB	"1 = VT100 with color"
		DB	CR, LF
		DB	"2 = VT100 without color"
		DB	CR, LF, LF
		DB	"Display (1-2)? "
		DB	0
tclear:		DB	ESC, "[2J", 0
thide:		DB	ESC, "[?25l", 0
tquit:		DB	ESC, "[?25h", ESC, "[2J", ESC, "[1", 3Bh, "1H"
		DB	"Goodbye!"
		DB	CR, LF, 0
ttitle:		DB	"MONORANK", 0
tsubt:		DB	"chess with one dimension", 0
ttwo:		DB	"Two players", 0
tyou:		DB	"You: ", 0
tcomp:		DB	"   Computer: ", 0
teasy:		DB	"Easy", 0
tmedium:	DB	"Medium", 0
thard:		DB	"Hard", 0
twhite:		DB	"White", 0
tblack:		DB	"Black", 0
tthink:		DB	" is thinking...", 0
ttomove:	DB	" to move", 0
tdot:		DB	".", 0
tincheck:	DB	": you are in check!", 0
tmate:		DB	"Checkmate. ", 0
tstuck:		DB	"No legal moves left. ", 0
twins:		DB	" wins.", 0
tdraw3:		DB	"Same position three times. Draw.", 0
tlong:		DB	"The game is too long. Draw.", 0
tlook:		DB	"Looking for a good move...", 0
tmove:		DB	"Move: ", 0
tattack:	DB	"!!!", 0
tlast:		DB	"---", 0
tsel:		DB	"===", 0
ttarget:	DB	"***", 0
twres:		DB	"White", 27h, "s reserve: ", 0
tbres:		DB	"Black", 27h, "s reserve: ", 0
tempty:		DB	"empty", 0
tdrop:		DB	"Dropping a %: choose a square.", 0
tkinds:		DB	"pawn", 0
		DB	"knight", 0
		DB	"bishop", 0
		DB	"rook", 0
		DB	"king", 0
tanykey:	DB	"Press any key to go back.", 0

; Messages. % is the name of the piece.
mblocked:	DB	"That % is blocked by your own pieces.", 0
mnosafe:	DB	"Your king has no safe square to move to.", 0
mstill:		DB	"Moving that % wouldn", 27h, "t get your king out of check.", 0
mpinned:	DB	"That % is pinned: moving it would leave your king in check.", 0
mnodrop:	DB	"You can", 27h, "t drop that now.", 0
mnone:		DB	"You have no % in reserve.", 0
mhint:		DB	"This is my hint. Press SPACE to play it.", 0
mcant:		DB	"It can", 27h, "t go there.", 0
mnotyou:	DB	"You have no piece on that square.", 0
mbad:		DB	"Type a move such as 4-6, or P@7 to drop a piece.", 0

tkeys1:		DB	"Left/Right move   Space choose   P N B R drop from reserve", 0
		DB	"U undo   H hint   A attack marks   G new game   S sides   L level", 0
		DB	"? rules   T strategy tips   Q quit          or type a move: 4-6, P@7", 0

prules:		DB	"THE RULES", 0
		DB	"THE BOARD   One row of 14 squares. White moves up, Black moves down.", 0
		DB	0
		DB	"K King      One square either way, never into check.", 0
		DB	"R Rook      Slides any distance until something blocks it.", 0
		DB	"N Knight    Leaps exactly two or three squares, over anything in between.", 0
		DB	"B Bishop    Slides any distance along its own color, passing over anything", 0
		DB	"            on the other color. Only a piece on its own color blocks it,", 0
		DB	"            and that includes your own pieces.", 0
		DB	"P Pawn      One square forward, and captures the same way. Becomes a rook", 0
		DB	"            on the far end square.", 0
		DB	0
		DB	"CAPTURES    A piece you take goes into your reserve in your color. Instead", 0
		DB	"AND DROPS   of moving, you may drop a reserve piece on any empty square,", 0
		DB	"            even to give check or checkmate. A pawn can", 27h, "t be dropped on the", 0
		DB	"            far end square.", 0
		DB	0
		DB	"WINNING     Checkmate wins. There is no stalemate: if you have no legal", 0
		DB	"            move, you lose. The same position three times is a draw.", 0
		DB	0
		DB	"MARKS       !!! above a square: the opponent could capture there next move", 0
		DB	"            with a piece already on the board. Drops aren", 27h, "t marked.", 0
		DB	1
ptips:		DB	"STRATEGY TIPS", 0
		DB	"1. FEAR THE KNIGHT MOST. You can block a rook", 27h, "s check by dropping a piece", 0
		DB	"   in between, but nothing blocks a knight. Before each move, look at the", 0
		DB	"   squares 2 and 3 away from your king. Could a knight land there?", 0
		DB	0
		DB	"2. GIVE YOUR KING SOME AIR. It starts in the corner with your own rook on", 0
		DB	"   its only exit. A knight check you can", 27h, "t capture is then checkmate.", 0
		DB	0
		DB	"3. WATCH YOUR KING", 27h, "S COLOR. Each bishop starts on the enemy king", 27h, "s color,", 0
		DB	"   and only pieces on that color block it. White", 27h, "s shields are on 3 and 5,", 0
		DB	"   Black", 27h, "s on 12 and 10. One step sideways escapes a bishop", 27h, "s check.", 0
		DB	0
		DB	"4. COUNT WHAT A TRADE GIVES AWAY. Every piece you lose comes back as a", 0
		DB	"   drop. Before trading, ask who can use their new piece first.", 0
		DB	0
		DB	"5. SAVE YOUR DROPS FOR CHECKS. A piece in reserve threatens every empty", 0
		DB	"   square. It", 27h, "s often strongest when it lands with check.", 0
		DB	0
		DB	"FIRST MOVES. As White, avoid N3-6 and B4x10. Those two lost nearly every", 0
		DB	"   test game. B4-6, B4-8 and P5-6 held up about evenly.", 0
		DB	1

; The program must end before the variables at 3000h.
		END
