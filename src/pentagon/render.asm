; The picture, black and white, 1.5 times as wide as the Atari's: each river line's picture
; (30 bytes, 240 dots: the line's 160 colour clocks, clock k from dot k + (k + 1) / 2: 2 dots,
; then 1) made once, when the line is made (render_line, from push_line: its numbers, spans.asm,
; as TS-Conf's render.asm draws them: the bank, the water's gaps over it, the edge's 4 clocks
; either side of each), and made code that pushes it (cl_line): its 15 words from the right,
; LD DE,nn and PUSH DE (a word as the one before it: PUSH DE alone), then LD HL with the
; slot before's place (the line before it, the next row's) and JP (IY); in a slot of LN_SIZE,
; the next of LN_SLOTS one after another (a line's slot: the newest's, cl_idx, as many back as
; the line is older). The colours dithered by the line's place in the ring of the
; lines' numbers (drot: the water mostly white, the edge every other dot, the bank mostly black).
; Each picture (pic_start, pic_piece) the screen not shown gets the 160 lines from the
; display's span_top on, each by its code with the stack at the row's end.
; Dots set are black (ink), clear white (paper).

RL_CLOCK0	equ 48			; the line's clock 0 (the Atari's 160 in the middle: clock 128 the
					; screen's dot 128)
ROW_BYTES	equ 30			; a river row's bytes
LN_SIZE		equ 66			; a line's code (15 x 4 + 3 + 2 at most)
; The slots, runs of them: idx 0- in bank 2 after the program (where the cartridge's unused part
; is), then the Atari's RAM's free $0100-$04FF, then bank 7's free pages (at $C000 while the
; picture's drawn, and while a line's made)
SL_A		equ $9140		; (river_raid.asm: code_end at most)
SL_A_END	equ $B48D		; (the cartridge's data from there)
SL_B		equ ATARI + $0100
SL_B_END	equ ATARI + $0500
SL_C		equ $DB00
SL_C_END	equ $DC00
SL_D		equ $F700		; (to $FFFF)
SL_NA		equ (SL_A_END - SL_A) / LN_SIZE
SL_NB		equ (SL_B_END - SL_B) / LN_SIZE
SL_NC		equ (SL_C_END - SL_C) / LN_SIZE
SL_ND		equ ($10000 - SL_D) / LN_SIZE
LN_SLOTS	equ SL_NA + SL_NB + SL_NC + SL_ND
	assert LN_SLOTS >= 180 && LN_SLOTS < 256
PIECE_ROWS	equ 16			; pic_piece's rows
PIC_NEED	equ 0			; pic_phase: the next frame to take the picture,
PIC_DRAW	equ 1			; being drawn,
PIC_READY	equ 2			; drawn: shown at the next INT

; Bank 7 at $C000 (bank_7ffd's screen kept; A and BC spent)
bank_pic:
	ld a,SCREEN_B
	jr bank_sel
; Bank A at $C000
bank_sel:
	ld c,a
	ld a,(bank_7ffd)
	and $F8
	or c
	jr 1F
; The game's bank at $C000 again
bank_game:
	ld a,(bank_7ffd)
	and $F8
	or GAME_BANK
1:	ld (bank_7ffd),a
	ld bc,P7FFD
	out (c),a
	ret

; After the display (each game frame's): the picture shows the lines from span_top
display_done:
	ld a,(spr_on)			; (the frame that takes the picture)
	or a
	ret z
	ld a,(span_top)
	ld (rd_top),a
	jp spr_players			; (sprites.asm)

; Both screens: the bitmap clear; the river's rows white with black ink, the rest black
screens_init:
	ld hl,$4000			; (screen B's attributes black from the start, until it is
	call .bitmap			; hidden: screen_attrs at the first swap)
	ld hl,$5800
	call screen_attrs
	call bank_pic
	ld hl,$C000
	call .bitmap
	jp bank_game
.bitmap	ld d,h
	ld e,l
	inc de
	ld bc,6144 - 1
	ld (hl),0
	ldir
	ret
; The attributes from HL: the river's and the panel's columns (1-30) white paper, black ink,
; the rest black
screen_attrs:
	ld b,24
.ar	ld c,32
.ac	ld a,32				; (C: 32 - the column)
	sub c
	sub SCREEN_COL
	cp ROW_BYTES
	ld a,$38
	jr c,1F
	xor a
1:	ld (hl),a
	inc hl
	dec c
	jr nz,.ac
	djnz .ar
	ret

; Every line black (none made yet): the start, the river cleared (spans_clear): each slot
; LD HL with the slot before's place, JP black_code
img_clear:
	push hl
	push de
	push bc
	call bank_pic
	xor a
	ld (cl_idx),a
	ld a,LN_SLOTS - 1		; DE: the slot before's
	call slot_at
	ex de,hl
	xor a
1:	push af
	call slot_at
	push hl
	ld (hl),$21			; LD HL,nn
	inc hl
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$C3			; JP black_code
	inc hl
	ld (hl),low black_code
	inc hl
	ld (hl),high black_code
	pop de
	pop af
	inc a
	cp LN_SLOTS
	jr c,1B
	call bank_game
	pop bc
	pop de
	pop hl
	ret

; HL: slot A's place (A, BC spent)
slot_at:
	ld hl,SL_A
	cp SL_NA
	jr c,.at
	sub SL_NA
	ld hl,SL_B
	cp SL_NB
	jr c,.at
	sub SL_NB
	ld hl,SL_C
	cp SL_NC
	jr c,.at
	sub SL_NC
	ld hl,SL_D
.at	push de				; + LN_SIZE A
	ld e,a
	ld d,0
	ex de,hl
	add hl,hl
	push hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	pop bc
	add hl,bc
	add hl,de
	pop de
	ret
	assert LN_SIZE == 66

; The newest line's picture (push_line's; HL spent): drawn from its numbers (span_top) into
; rl_buf, dithered by its place (its last 2 bits), then made its code in the next slot
render_line:
	push ix
	call rl_make
	call cl_line
	pop ix
cl_done:				; (the checks: a line's code made)
	ret

rl_make:
	ld a,(span_top)
	ld l,a
	ld h,high eg_e1
	ld de,rl_n
	rept 8
	ld a,(hl)
	ld (de),a
	inc h
	inc e
	endr
	assert bg_e1 == eg_s4 + 256 && bg_s4 == eg_e1 + 7 * 256 && high rl_n == high (rl_n + 7)
	ld a,l
	push af
	and 3				; its patterns: the bank, the edge, the water (drot)
	ld e,a
	add a,a
	add a,e
	add a,a
	add a,a
	add a,low drot
	ld (rl_pat),a
	ld l,a
	ld h,high drot
	ld a,(hl)
	ld (rl_bank),a
	ld de,4
	add hl,de
	ld a,(hl)
	ld (rl_edge),a
	add hl,de
	ld a,(hl)
	ld (rl_water),a
	pop af
	ld de,rl_buf
	push de
	call rl_draw
	pop hl
	ld a,(pd_on)			; a decoration's row on it (panel_pn.asm: pn_deco)
	or a
	ret z
	xor a
	ld (pd_on),a
; The decoration's row into the line's picture at HL: its byte j's 4 clocks (byte + j) - 5
; of the line's 40 (each 6 dots: dot 6 (byte + j - 5) on, pd_init's: black, or the line's
; patterns), moved to their place by display_hits' tables (HT_LO, HT_HI); those off the river
; left out
	ld a,(pd_byte)			; C: the 4 clocks' place: byte - 5
	sub 5
	ld c,a
	ld de,(pd_bitmap)
	ld a,(pd_width)
	ld b,a
.deco	ld a,c
	cp 40				; (off the river; below 0 too)
	jr nc,.dn
	push bc
	push de
	push hl
	ld a,c				; its first dot: 6 c
	add a,a
	add a,c
	add a,a
	ld (pd_x),a
	ld a,(de)			; HL: the byte's black dots, the bank's, the edge's
	ld l,a
	ld h,high pd_black
	ld a,c				; DE: the line's patterns for that place (c's last 2 bits:
	and 3				; drot's)
	ld b,a
	ld a,(rl_pat)
	add a,b
	ld e,a
	ld d,high drot
	ld c,(hl)			; (C: its dots' black so far)
	inc h
	ld a,(de)			; the bank's
	and (hl)
	or c
	ld c,a
	inc h
	ld a,e				; the edge's
	add a,4
	ld e,a
	ld a,(de)
	and (hl)
	or c
	ld c,a
	ld a,(hl)			; the water's: the rest of the 6
	dec h
	or (hl)
	dec h
	or (hl)
	cpl
	and $FC
	ld b,a
	ld a,e
	add a,4
	ld e,a
	ld a,(de)
	and b
	or c
	ld c,a				; B, C: the dots in the byte, the next (HT_LO, HT_HI); D,
	ld a,(pd_x)			; E: their mask
	and 7
	jr z,1F
	add a,HT_LO
	ld h,a
	ld l,c
	ld b,(hl)
	ld l,$FC
	ld d,(hl)
	add a,HT_HI - HT_LO
	ld h,a
	ld e,(hl)
	ld l,c
	ld c,(hl)
	jr 2F
1:	ld b,c
	ld c,a
	ld de,$FC00
2:	ld a,(pd_x)			; HL: its byte in the line
	rrca
	rrca
	rrca
	and 31
	pop hl
	push hl
	add a,l
	ld l,a
	jr nc,1F
	inc h
1:	ld a,(hl)			; (the line's dots: its where its mask's are)
	xor b
	and d
	xor (hl)
	ld (hl),a
	inc hl
	ld a,(hl)
	xor c
	and e
	xor (hl)
	ld (hl),a
	pop hl
	pop de
	pop bc
.dn	inc de
	inc c
	dec b
	jp nz,.deco
	ret

; The patterns by a line's place (its last 2 bits: 12 bytes each): the bank, the edge, the
; water, each turned left as a decoration's 6 dots from dot 6 c go right (c's last 2 bits: 0,
; 6, 4, 2 dots): rl_bank, rl_edge, rl_water the first of each
	align 64
drot:	db $FF, $FF, $FF, $FF, $AA, $AA, $AA, $AA, $00, $00, $00, $00
	db $DD, $77, $DD, $77, $55, $55, $55, $55, $22, $88, $22, $88
	db $FF, $FF, $FF, $FF, $AA, $AA, $AA, $AA, $00, $00, $00, $00
	db $77, $DD, $77, $DD, $55, $55, $55, $55, $88, $22, $88, $22

; The newest line's code (cl_idx's next slot): rl_buf's 15 words from the right, LD DE,nn
; (a word unlike the one before it) and PUSH DE each, then LD HL with the slot before's place,
; JP (IY) (bank 7 in meanwhile; IX spent)
cl_line:
	ld a,(cl_idx)
	push af
	call slot_at			; (the slot before's)
	ld (cl_prev),hl
	pop af
	inc a
	cp LN_SLOTS
	jr c,1F
	xor a
1:	ld (cl_idx),a
	call slot_at
	call bank_pic
	ex de,hl
	ld hl,rl_buf + ROW_BYTES - 1
	ld b,ROW_BYTES / 2
	ld a,(hl)			; (the first unlike any before it)
	cpl
	ld ixh,a
.w	ld a,(hl)			; D
	dec hl
	cp ixh
	jr nz,.new
	ld a,(hl)			; E
	cp ixl
	jr z,.push
.new	ld a,$11			; LD DE,nn
	ld (de),a
	inc de
	ld a,(hl)
	ld (de),a
	ld ixl,a
	inc de
	inc hl
	ld a,(hl)
	ld (de),a
	ld ixh,a
	inc de
	dec hl
.push	ld a,$D5			; PUSH DE
	ld (de),a
	inc de
	dec hl
	djnz .w
	ld a,$21			; LD HL,nn
	ld (de),a
	inc de
	ld hl,(cl_prev)
	ex de,hl
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ex de,hl
	ld a,$FD			; JP (IY)
	ld (de),a
	inc de
	ld a,$E9
	ld (de),a
	jp bank_game
	assert ROW_BYTES == 30

; The line rl_n into DE (30 bytes) in one pass from the left: its runs of bank, edge, water
; in order, each to its end: the bank (the edge's on a flashing line: its bank gap to the
; end), the 4 dots of edge either side of each water's gap, a small island's inside (two water
; gaps, one bank gap) the edge's; where they meet the later from the earlier's end, the water
; up to the next gap's edge (TS-Conf's render.asm: the water's gaps over the bank, the edges
; over them)
rl_draw:
	ld a,(rl_n + 5)			; the bank's pattern: the edge's on a flashing line
	cp 224
	ld a,(rl_edge)
	jr z,1F
	ld a,(road_row)			; the bridge's road: white on its first and last rows and
	cp 20				; its stripe's (10, 11: ROM_ROAD_COLOURS' yellow), else black
	jr nc,2F
	or a
	jr z,3F
	cp 19
	jr z,3F
	cp 10
	jr z,3F
	cp 11
	jr z,3F
2:	ld a,(rl_bank)
	jr 1F
3:	xor a
1:	ld (rl_bank),a
	ld bc,0				; C: the dot reached, B: its byte's dots so far
	ld a,(rl_n)			; the first gap: its left edge, water, right edge
	sub 4
	ld hl,(rl_bank - 1)		; (H: the bank's pattern)
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n)
	call rl_run
	ld a,(rl_n + 2)			; (the water up to the second gap's edge)
	cp $FF
	ld a,(rl_n + 1)
	jr z,1F
	ld a,(rl_n + 2)
	sub 4
	ld hl,rl_n + 1
	cp (hl)
	jr c,1F
	ld a,(hl)
1:	ld hl,(rl_water - 1)
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 1)
	add a,4
	call rl_run
	ld a,(rl_n + 2)			; the second gap
	cp $FF
	jr z,.end
	ld a,(rl_n + 6)			; between them: the bank, a small island's inside the edge
	cp $FF
	ld a,(rl_edge)
	jr z,1F
	ld a,(rl_bank)
1:	ld h,a
	ld a,(rl_n + 2)
	sub 4
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 2)
	call rl_run
	ld hl,(rl_water - 1)
	ld a,(rl_n + 3)
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 3)
	add a,4
	call rl_run
.end	ld a,(rl_bank)			; the bank to the end
	ld h,a
	ld a,255
; DE's dots from dot C to clock A's (RL_CLOCK0 the line's clock 0, 160 of them; clock k
; dot k + (k + 1) / 2; none if not past C) the pattern H; B the byte's dots so far (C not on
; a byte's start), DE that byte. L spent
rl_run:	sub RL_CLOCK0			; A: the line's clock (0-160), its dot (0-240)
	jr nc,1F
	xor a
1:	cp 161
	jr c,1F
	ld a,160
1:	ld l,a
	inc a
	srl a
	add a,l
	cp c				; (not past C: none)
	ret c
	ret z
	ld l,a				; L: the dot it ends at
	xor c
	and $F8
	jr nz,.cross
	push de				; in C's byte: B + the pattern's dots C to L (fill_l's
	ld d,high fill_l		; from C on, less those from L on)
	ld a,c
	and 7
	or low fill_l
	ld e,a
	ld a,(de)
	ld c,a
	ld a,l
	and 7
	or low fill_l
	ld e,a
	ld a,(de)
	xor c
	pop de
	and h
	or b
	ld b,a
	ld c,l
	ret
.cross	push de				; C's byte: B + the pattern's dots from C, out
	ld d,high fill_l
	ld a,c
	and 7
	or low fill_l
	ld e,a
	ld a,(de)
	pop de
	and h
	or b
	ld (de),a
	inc de
	ld a,c				; the bytes between: the pattern (into .fill: 2 bytes of
	and $F8				; code each)
	ld c,a
	ld a,l
	and $F8
	sub c
	rrca
	rrca
	sub 2
	ld b,h
	push hl
	ld c,a
	ld hl,.end
	ld a,l
	sub c
	ld l,a
	jr nc,1F
	dec h
1:	ld a,b
	jp (hl)
.fill	rept ROW_BYTES - 1
	ld (de),a
	inc de
	endr
.end	pop hl				; L's byte: the pattern's dots before L
	push de
	ld d,high fill_l
	ld a,l
	and 7
	or low fill_l
	ld e,a
	ld a,(de)
	pop de
	cpl
	and h
	ld b,a
	ld c,l
	ret
	assert (low fill_l & 7) == 0

; DE: river row B's first byte in screen A (A spent)
row_addr:
	ld a,b				; 010y7y6 0y2y1y0, y5y4y3 + the column
	and $38
	add a,a
	add a,a
	add a,SCREEN_COL
	ld e,a
	ld a,b
	and 7
	ld d,a
	ld a,b
	and $C0
	rrca
	rrca
	rrca
	or d
	or $40
	ld d,a
	ret

; The picture of the frame that took it (pic_start, right after it: the display's top line
; rd_top, the sprites' entries) into the screen not shown, a piece at a time between the game's
; frames (pic_piece: PIECE_ROWS rows of river, from the top down), then the sprites over it;
; all black while the reset's picture is cleared and while the colours are off
pic_start:
	ld a,PIC_DRAW
	ld (pic_phase),a
	ld a,(l2_wait)			; (TS-Conf's apply: black)
	or a
	jr nz,1F
	ld a,(l2_clear)
	or a
	jr nz,2F
1:	ld a,(show_bank)
	or a
	jr z,2F
	xor a
	jr 3F
2:	ld a,1				; (all from black_code)
3:	ld (pc_black),a
	ld a,RIVER_LINES
	ld (pc_rows),a
	xor a
	ld (pic_ahead),a
	ld a,(span_top)			; the second line's slot (the top row black): as many
	ld b,a				; back from the newest's (cl_idx) as the line is older
	ld a,(rd_top)
	inc a
	sub b
	ld b,a
	ld a,(cl_idx)
	sub b
	jr nc,1F
	add a,LN_SLOTS
1:	cp LN_SLOTS			; (older than the slots: never)
	jr c,1F
	sub LN_SLOTS
	jr 1B
1:	call slot_at
	ld a,(pc_black)
	or a
	jr z,1F
	ld hl,black_code
1:	ld (pc_slot),hl
	ld a,(shown_scr)		; the screen not shown
	or a
	ld a,$80
	jr z,1F
	xor a
1:	ld (pc_hi),a
	ret

; The picture's next piece: PIECE_ROWS rows (2 characters' rows), from the top down: per row
; the stack at its end (IX), its line's code (HL: each line's code puts the next's there),
; back at pp_next (IY). Meanwhile the INT's irq_copy (river_raid.asm), which only
; pushes its return under the stack: into what is still to be pushed, or the byte before the
; row (column 0, or the row 8 above's column 31: black on black). The last piece: the sprites
pic_piece:
	TM_COLOUR TM_APPLY
	call bank_pic
	ld a,(pc_rows)			; C: the top row of the character's rows
	neg
	add a,RIVER_LINES
	ld c,a
	ld a,(pc_rows)
	sub PIECE_ROWS
	ld (pc_rows),a
	ld a,PIECE_ROWS / 8
	ld (pc_chars),a
	ld hl,irq_copy
	ld (INT_AT + 1),hl
	ld hl,(pc_slot)
	ld iy,pp_next
	ld (pc_sp),sp
	ld a,c
	or a
	jr nz,pp_char
	ld a,(pc_hi)			; the top row black, its line not drawn (after that row the
	or $40				; INT's push would go below screen A: into the ROM)
	ld d,a
	ld ixh,a
	ld e,SCREEN_COL
	ld a,$FF
	ld b,ROW_BYTES
1:	ld (de),a
	inc e
	djnz 1B
	ld ixl,SCREEN_COL + ROW_BYTES	; (pp_next: the row below)
	ld b,8
pp_next	dec b
	jr z,pp_down
	inc ixh				; the row below in the character
	ld sp,ix
	jp (hl)
pp_down	ld a,(pc_chars)			; the character's rows done: the one below, if any
	dec a
	jr z,pp_end
	ld (pc_chars),a
	ld a,ixl			; IX: the character below's first row's end: 32 on in the
	add a,32			; third (its last row's high byte - 7), or the next third's
	ld ixl,a			; (+ 1)
	ld a,ixh
	jr c,1F
	sub 8
1:	inc a
	ld ixh,a
	ld b,8
	ld sp,ix
	jp (hl)
pp_char	ld a,c				; IX: row C's end (row_addr's)
	and $38
	add a,a
	add a,a
	add a,SCREEN_COL + ROW_BYTES
	ld ixl,a
	ld a,c
	and $C0
	rrca
	rrca
	rrca
	or $40
	ld ixh,a
	ld a,(pc_hi)
	or ixh
	ld ixh,a
	ld b,8
	ld sp,ix
	jp (hl)
pp_end	ld sp,(pc_sp)
	ld (pc_slot),hl
	ld hl,irq
	ld (INT_AT + 1),hl
	ld a,(pc_rows)
	or a
	jp nz,bank_game
	ld a,(pc_hi)			; the last: the sprites over it, ready
	call spr_draw
	ld a,PIC_READY
	ld (pic_phase),a
	jp bank_game
	assert RIVER_LINES % PIECE_ROWS == 0 && PIECE_ROWS % 8 == 0 && RIVER_TOP == 0

; A black row's code (every row's while the picture is black; the slots' at first: JP here)
black_code:
	ld de,$FFFF
	rept ROW_BYTES / 2
	push de
	endr
	jp (iy)

; ------------------------------------------------------------------------------------------
; The sprites' pictures made 1.5 times as wide once, at the start (bank 7, at $C000 while the
; picture is drawn), as the Next's and TS-Conf's are made at theirs: a clock's dots 2 or 1 by
; its parity (the line's), so a single-size sprite's 8 by its first clock's parity (its row 2
; bytes: 12 dots from bit 7 of the first; the odd clock's picture SP_ODD on), a double-size's
; always 3 a clock (3 bytes), a quadruple's 6 (6 bytes). The objects' shapes ($B900-$B9FF: the
; cartridge's shape table at $BB40 a byte, their rows going down in the cartridge) the other
; way round: the byte at $B900 + i at shapes1 + 2 (255 - i), shapes2 + 3 (255 - i), shapes4 +
; 6 (255 - i), so that an object's rows follow one another; the players' (TS-Conf's pl_pics):
; the plane's, the tank's and the shell's frames (their shape pointers' tables, as prepare
; copies them into player-missile memory), the bullet (8 rows of a dot), the helicopter's
; missile (a row of 2 dots, double). The tables they are made by (S1_EVEN, S1_ODD: a byte's 12
; dots, 2 pages each; D3: 3 a dot, 3 pages) at the start; S1_EVEN's kept (char_put's), the
; others where the slots will be.
SHAPES_FROM	equ $B900
S1_EVEN		equ $DC00
shapes1		equ $DE00		; (+ SP_ODD)
pl_plane	equ shapes1 + 2 * 256	; (+ SP_ODD) 10 frames of 14 rows,
pl_tank		equ pl_plane + 10 * 14 * 2	; 8 of 11,
pl_shell	equ pl_tank + 8 * 11 * 2	; 7 of 16,
pl_bullet	equ pl_shell + 7 * 16 * 2	; 8 rows,
pl_missile	equ pl_bullet + 8 * 2		; (3 bytes; double: no odd one)
SP_ODD		equ $0800
shapes2		equ shapes1 + SP_ODD + SP_ODD
shapes4		equ shapes2 + 3 * 256
S1_ODD		equ $9700		; (the start's only: in the slots)
D3		equ $9900
	assert shapes1 == S1_EVEN + 512 && pl_missile + 3 <= shapes1 + SP_ODD && shapes4 + 6 * 256 <= $10000
	assert D3 + 3 * 256 <= SL_A_END && S1_ODD >= SL_A
shapes_make:
	call bank_pic
	ld hl,S1_EVEN			; the tables: a byte's dots by the widths' list
	ld de,st_even
	call .table2
	ld hl,S1_ODD
	ld de,st_odd
	call .table2
	ld l,0
1:	ld h,high D3
	push hl
	ld c,l
	ld hl,st_three
	call stretch
	pop hl
	ld (hl),b
	inc h
	ld (hl),d
	inc h
	ld (hl),e
	inc l
	jr nz,1B
	ld hl,SHAPES_FROM + 255		; the objects': HL the shape's byte, into DE shapes1, IX
	ld de,shapes1			; shapes2, IY shapes4
	ld ix,shapes2
	ld iy,shapes4
1:	push hl
	ld c,(hl)
	call .one
	ld b,high D3			; double: D3's
	ld a,(bc)
	ld (ix + 0),a
	inc b
	ld a,(bc)
	ld (ix + 1),a
	inc b
	ld a,(bc)
	ld (ix + 2),a
	inc ix
	inc ix
	inc ix
	ld l,c				; quadruple: ov_exp2's two bytes, D3's of each
	ld h,high ov_exp2
	ld c,(hl)
	call .three
	inc h
	ld c,(hl)
	call .three
	pop hl
	dec hl
	ld a,h
	cp high SHAPES_FROM - 1
	jr nz,1B
	ld hl,ROM_PLANE_SHAPE		; the players': their frames
	ld de,pl_plane
	ld bc,10 << 8 | 14
	call .frames
	ld hl,ROM_TANK_SHAPE
	ld bc,8 << 8 | 11
	call .frames
	ld hl,ROM_SHELL_SHAPE
	ld bc,7 << 8 | 16
	call .frames
	ld b,8				; the bullet: 8 rows of a dot (missile 2's bit 5)
1:	ld c,$80
	call .one
	djnz 1B
	ld bc,$C0 | high D3 << 8	; the missile: missile 0's 2 bits, double
	ld a,(bc)
	ld (de),a
	inc de
	inc b
	ld a,(bc)
	ld (de),a
	inc de
	inc b
	ld a,(bc)
	ld (de),a
	jp bank_game
; byte C's 12 dots to DE, the odd clock's to DE + SP_ODD (DE on; BC kept)
.one	push bc
	push hl
	ld l,c
	ld h,high S1_EVEN
	ld a,(hl)
	ld (de),a
	inc h
	ld a,(hl)
	inc de
	ld (de),a
	dec de
	ld h,high S1_ODD
	ld b,(hl)
	inc h
	ld c,(hl)
	ld hl,SP_ODD
	add hl,de
	ld (hl),b
	inc hl
	ld (hl),c
	inc de
	inc de
	pop hl
	pop bc
	ret
; B frames, their shapes' pointers at HL, C rows each, made into DE on
.frames	push bc
	push hl
	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	ld b,c
1:	ld c,(hl)
	call .one
	inc hl
	djnz 1B
	pop hl
	inc hl
	inc hl
	pop bc
	djnz .frames
	ret
; byte C's D3 dots to IY (on)
.three	ld b,high D3
	ld a,(bc)
	ld (iy + 0),a
	inc b
	ld a,(bc)
	ld (iy + 1),a
	inc b
	ld a,(bc)
	ld (iy + 2),a
	inc iy
	inc iy
	inc iy
	ret
; the 2 pages from HL: each byte's dots by the widths from DE
.table2	ld (st_w),de
1:	push hl
	ld c,l
	ld hl,(st_w)
	call stretch
	pop hl
	ld (hl),b
	inc h
	ld (hl),d
	dec h
	inc l
	jr nz,1B
	ret

; C's 8 dots (bit 7 first), dot i as wide as byte i from HL says (24 in all at most), into B,
; D, E (bit 7 of B the first; the rest clear). A, C, HL spent
stretch:
	xor a
	ld b,a
	ld d,a
	ld e,a
	ld a,24
	ld (st_left),a
	scf				; (C's bit 0: past the last dot, C 0)
	rl c
.dot	sbc a,a				; (the dot in the carry)
	ld (st_dot),a
	ld a,(st_left)
	sub (hl)
	ld (st_left),a
	ld a,(hl)
	inc hl
.px	push af
	ld a,(st_dot)
	rla
	rl e
	rl d
	rl b
	pop af
	dec a
	jr nz,.px
	sla c
	jr nz,.dot
	ld a,(st_left)			; to the first's bit 7
	or a
	ret z
1:	sla e
	rl d
	rl b
	dec a
	jr nz,1B
	ret
; the widths: a single-size's by its first clock's parity, a double-size's
st_even:	db 2, 1, 2, 1, 2, 1, 2, 1
st_odd:		db 1, 2, 1, 2, 1, 2, 1, 2
st_three:	db 3, 3, 3, 3, 3, 3, 3, 3

; ------------------------------------------------------------------------------------------
; The panel (panel_pn.asm): a character, the needle into both screens (bank 7 in for B)

; Panel position A's character (its glyph: pn_glyph), 1.5 times as wide as the river: its 8
; clocks (from an even one) 12 dots (S1_EVEN's), character c from the river's dot 12 c: an
; even one from a byte's start, an odd one from the middle of one
char_put:
	ld c,PN_ROW0			; C: its first row, A: its place in the row
	cp 20
	jr c,1F
	sub 20
	ld c,PN_ROW1
	cp 20
	jr c,1F
	sub 20
	ld c,PN_ROW2
1:	ld b,a				; its byte (from the river's): c + c / 2; odd: the half
	and 1
	ld (cp_odd),a
	ld a,b
	srl a
	add a,b
	ld (cp_col),a
	ld a,c
	ld (cp_row),a
	call bank_pic			; its rows' 12 dots (2 bytes each: pn_wide)
	ld hl,pn_glyph
	ld bc,pn_wide
1:	ld e,(hl)
	ld d,high S1_EVEN
	ld a,(de)
	ld (bc),a
	inc bc
	inc d
	ld a,(de)
	ld (bc),a
	inc bc
	inc hl
	ld a,l
	cp low (pn_glyph + 8)
	jr nz,1B
	ld a,$80			; screen B (bank 7 in), screen A
	call .screen
	xor a
	call .screen
	jp bank_game
.screen	ld (cp_hi),a
	ld hl,pn_wide
	ld a,(cp_row)
	ld b,a
.row	push bc
	call row_addr
	ld a,(cp_col)
	add a,e
	ld e,a
	ld a,(cp_hi)
	or d
	ld d,a
	ld c,(hl)			; C, B: the 12 dots
	inc hl
	ld b,(hl)
	inc hl
	ld a,(cp_odd)
	or a
	jr nz,.odd
	ld a,c				; even: the byte, the next's left half
	ld (de),a
	inc e
	ld a,(de)
	xor b
	and $0F
	xor b
	ld (de),a
	jr .next
.odd	ld a,c				; odd: the byte's right half, the next
	rrca
	rrca
	rrca
	rrca
	ld c,a
	ld a,(de)
	xor c
	and $F0
	xor c
	ld (de),a
	inc e
	ld a,c
	and $F0
	ld c,a
	ld a,b
	rrca
	rrca
	rrca
	rrca
	and $0F
	or c
	ld (de),a
.next	pop bc
	inc b
	ld a,l
	cp low (pn_wide + 16)
	jr nz,.row
	ret

; The needle (2 clocks: 3 dots, 10 rows) at clock A over the panel, both screens: its dot as
; the river's (sprites.asm: 8 + k + (k + 1) / 2, k = A - RL_CLOCK0)
needle_put:
	sub RL_CLOCK0
	ld c,a
	inc a
	srl a
	add a,c
	add a,8
	ld c,a				; its byte (from the river's) and the dots
	rrca
	rrca
	rrca
	and 31
	sub SCREEN_COL
	ld (cp_col),a
	ld a,c
	and 7
	ld b,a
	ld hl,$E000
	jr z,2F
1:	srl h
	rr l
	djnz 1B
2:	ld (cp_mask),hl
	call bank_pic
	ld a,$80
	call .screen
	xor a
	call .screen
	jp bank_game
.screen	ld (cp_hi),a
	ld b,PN_NEEDLE
.row	push bc
	call row_addr
	ld a,(cp_col)
	add a,e
	ld l,a
	ld a,(cp_hi)
	or d
	ld h,a
	ld de,(cp_mask)
	ld a,(hl)
	or d
	ld (hl),a
	inc l
	ld a,(hl)
	or e
	ld (hl),a
	pop bc
	inc b
	ld a,b
	cp PN_NEEDLE + 10
	jr nz,.row
	ret

; ------------------------------------------------------------------------------------------
; The sprites' entries (sprites.asm) into the screen not shown (bank 7 in for B)

; (spr_draw's) byte A moved right: its left part into the screen (HL) by op (OR, XOR), the
; rest kept (IYH)
	macro SD_FIRST op
	ld e,a
	ld d,ixl
	ld a,(de)
	op (hl)
	ld (hl),a
	inc l
	ld d,ixh
	ld a,(de)
	ld iyh,a
	endm
; the next byte A: its left part with the last one's rest
	macro SD_MORE op
	ld e,a
	ld d,ixl
	ld a,(de)
	or iyh
	op (hl)
	ld (hl),a
	inc l
	ld d,ixh
	ld a,(de)
	ld iyh,a
	endm
; the last one's rest
	macro SD_LAST op
	ld a,iyh
	op (hl)
	ld (hl),a
	endm
; HL a line down on the screen
	macro SD_DOWN
	inc h
	ld a,h
	and 7
	jr nz,9F
	ld a,l
	add a,32
	ld l,a
	jr c,9F
	ld a,h
	sub 8
	ld h,a
9:
	endm
; Each entry that is on into the screen by OR (SE_W 1: a single one by XOR: white on black),
; the screen's addresses' high bytes + A ($80: B; bank 7 in): its rows' bytes one after
; another (2, 3, 6 a row). IX, IY spent
spr_draw:
	ld (sd_hi),a
	ld hl,spr_tab
	ld b,SPR_N
.entry	push bc
	ld a,(hl)			; SE_ROW ($FF: off)
	cp $FF
	jp z,.next
	push hl
	ld b,a
	call row_addr			; (A, DE)
	pop hl
	inc hl
	ld a,(hl)			; SE_ROWS
	ld iyl,a
	inc hl
	ld a,e				; the screen's byte: + SE_COL - the river's
	sub SCREEN_COL
	add a,(hl)
	ld e,a
	inc hl
	ld a,(hl)			; SE_LO, SE_HI
	ld ixl,a
	inc hl
	ld a,(hl)
	ld ixh,a
	inc hl
	ld a,(hl)			; SE_W
	ld (sd_w),a
	inc hl
	ld c,(hl)			; SE_PTR
	inc hl
	ld b,(hl)
	inc hl
	ld (sd_next),hl
	ld a,(sd_hi)			; HL: its first byte on the screen
	or d
	ld h,a
	ld l,e
	ld a,(sd_w)
	cp 2
	jp z,.r2
	jp c,.x2
	cp 3
	jp z,.r3
.r6	ld a,(bc)			; quadrupled: 6 bytes a row
	inc bc
	SD_FIRST or
	rept 5
	ld a,(bc)
	inc bc
	SD_MORE or
	endr
	SD_LAST or
	ld a,l
	sub 6
	ld l,a
	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c6
.n6	dec iyl
	jp nz,.r6
	jp .done
.c6	ld a,l
	add a,32
	ld l,a
	jr c,.n6
	ld a,h
	sub 8
	ld h,a
	jr .n6
.r3	ld a,(bc)			; doubled: 3 bytes a row
	inc bc
	SD_FIRST or
	ld a,(bc)
	inc bc
	SD_MORE or
	ld a,(bc)
	inc bc
	SD_MORE or
	SD_LAST or
	ld a,l
	sub 3
	ld l,a
	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c3
.n3	dec iyl
	jp nz,.r3
	jp .done
.c3	ld a,l
	add a,32
	ld l,a
	jr c,.n3
	ld a,h
	sub 8
	ld h,a
	jr .n3
.r2	ld a,(bc)			; single: 2 bytes a row (none: skipped)
	inc bc
	ld d,a
	ld a,(bc)
	inc bc
	ld e,a
	or d
	jr z,.z2
	ld a,e
	ex af,af'
	ld a,d
	SD_FIRST or
	ex af,af'
	SD_MORE or
	SD_LAST or
	dec l
	dec l
.z2	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c2
.n2	dec iyl
	jp nz,.r2
	jp .done
.c2	ld a,l
	add a,32
	ld l,a
	jr c,.n2
	ld a,h
	sub 8
	ld h,a
	jr .n2
.x2	ld a,(bc)			; single by XOR (SE_W 1): 2 bytes a row (none: skipped)
	inc bc
	ld d,a
	ld a,(bc)
	inc bc
	ld e,a
	or d
	jr z,.zx
	ld a,e
	ex af,af'
	ld a,d
	SD_FIRST xor
	ex af,af'
	SD_MORE xor
	SD_LAST xor
	dec l
	dec l
.zx	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.cx
.nx	dec iyl
	jp nz,.x2
	jp .done
.cx	ld a,l
	add a,32
	ld l,a
	jr c,.nx
	ld a,h
	sub 8
	ld h,a
	jr .nx
.done	ld hl,(sd_next)
	jr 1F
.next	ld de,SE_SIZE
	add hl,de
1:	pop bc
	dec b
	jp nz,.entry
	ret

; Masks: the first byte's from dot 0-7 of it on, the last's to dot 0-7 of it
	align 16
fill_l:	db $FF, $7F, $3F, $1F, $0F, $07, $03, $01
fill_r:	db $80, $C0, $E0, $F0, $F8, $FC, $FE, $FF
	assert high fill_l == high (fill_r + 7)

	align 32
rl_n:		ds 8			; the line being made: its numbers (eg_*, bg_*)
		ds 1			; (rl_bank - 1: LD HL,(rl_bank - 1) takes rl_bank into H)
rl_bank:	ds 1			; its patterns: the bank's,
rl_water:	ds 1			; the water's (LD HL,(rl_water - 1) the same),
rl_edge:	ds 1			; the edge's
rl_pat:		ds 1			; drot's for the line (its low byte)
pd_x:		ds 1			; render_line's decoration: a byte's first dot
rd_top:		ds 1			; the display's span_top
pn_glyph:	ds 8			; the panel's character being drawn (panel_pn.asm)
cp_row:		ds 1			; char_put, needle_put: the first row,
cp_col:		ds 1			; the byte (from the river's),
cp_hi:		ds 1			; the screen's high bytes' addition,
cp_mask:	ds 2			; the needle's dots (big-endian: the first byte's high)
cp_odd:		ds 1			; char_put: an odd character (from a byte's middle),
pn_wide:	ds 16			; its rows made wide
pd_on:		ds 1			; a decoration's row on the line being made (pn_deco),
pd_byte:	ds 1			; its byte,
pd_width:	ds 1			; its width,
pd_bitmap:	ds 2			; its bytes
sd_hi:		ds 1			; spr_draw: the screen's high bytes' addition,
sd_w:		ds 1			; the entry's width,
sd_next:	ds 2			; the next entry
spr_tab:	ds SPR_N * SE_SIZE	; the sprites' entries (sprites.asm)
	align 256
ov_exp2:	ds 2 * 256		; dh_obj's and spr_draw's: a byte's dots doubled (2 bytes:
					; pages; ov_exp4: quadrupled, in the Atari's RAM's $0600-)
pc_rows:	ds 1			; pic_piece: the rows still to draw (from the top),
pc_slot:	ds 2			; the next one's code,
pc_hi:		ds 1			; the screen's high bytes' addition ($80: B),
pc_black:	ds 1			; all black,
pc_chars:	ds 1			; the piece's characters' rows still to draw,
pc_sp:		ds 2			; the stack
pic_ahead:	ds 1			; the game's frames since the picture was taken (to PIC_AHEAD)
cl_idx:		ds 1			; the newest line's slot
cl_prev:	ds 2			; cl_line: the slot before's place
rl_buf:		ds ROW_BYTES + 1	; the line being made (its decoration may go a byte past)
st_w:		ds 2			; shapes_make: the widths,
st_left:	ds 1			; stretch: the dots still to go,
st_dot:		ds 1			; the dot
	display "page $8000 data end: ",$
	assert $ <= SL_A
