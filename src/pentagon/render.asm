; The picture, black and white, 1.5 times as wide as the Atari's: each river line's picture
; (30 bytes, 240 dots: the line's 160 colour clocks, clock k from dot k + (k + 1) / 2: 2 dots,
; then 1) made once, when the line is made (render_line, from push_line: its numbers, spans.asm,
; as TS-Conf's render.asm draws them: the bank, the water's gaps over it, the edge's 4 clocks
; either side of each), into a ring of 256 (bank 2: ring, under the cartridge's data) at the
; line's place in the ring of the lines' numbers. The colours dithered by the line's place
; (drot: the water mostly white, the edge every other dot, the bank mostly black).
; Each picture (pic_start, pic_piece) the screen not shown gets the 160 lines from the
; display's span_top on, one after another from the ring (past its end: from its start).
; Dots set are black (ink), clear white (paper).

RL_CLOCK0	equ 48			; the line's clock 0 (the Atari's 160 in the middle: clock 128 the
					; screen's dot 128)
ring		equ $B48D - 256 * ROW_BYTES	; (the cartridge's data from $B48D: render_line's
ring_end	equ $B48D		; deco may read and write back its first byte)
ROW_BYTES	equ 30			; a river row's bytes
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
	ld hl,$4000
	call .screen
	call bank_pic
	ld hl,$C000
	call .screen
	jp bank_game
; the screen at HL: bitmap 0, attributes
.screen	ld d,h
	ld e,l
	inc de
	ld bc,6144 - 1
	ld (hl),0
	ldir
	inc hl
	ld b,24				; HL: the attributes
.ar	ld c,32
.ac	ld a,b				; (B: 24 - the row; C: 32 - the column)
	cp 24 - RIVER_LINES / 8 + 1
	ld a,32
	jr c,1F
	sub c				; the river's rows: columns 1-30
	sub SCREEN_COL
	cp ROW_BYTES
	jr nc,2F
	jr 4F
1:	sub c				; the panel's: the same
	sub SCREEN_COL
	cp ROW_BYTES
	jr nc,2F
4:
	ld a,$38			; white paper, black ink
	jr 3F
2:	xor a
3:	ld (hl),a
	inc hl
	dec c
	jr nz,.ac
	djnz .ar
	ret

; Every line black (none made yet): the start, the river cleared (spans_clear). The ring
; filled by the stack from its end down (an INT meanwhile pushes below the stack: what is
; still to be filled)
img_clear:
	push hl
	push de
	push bc
	ld (ic_sp),sp
	ld sp,ring_end
	ld hl,$FFFF
	ld b,0				; (256 x 30 bytes)
1:	rept ROW_BYTES / 2
	push hl
	endr
	djnz 1B
	ld sp,(ic_sp)
	pop bc
	pop de
	pop hl
	ret

; The newest line's picture (push_line's; HL spent): drawn from its numbers (span_top) into
; its place in the ring, dithered by its place (its last 2 bits)
render_line:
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
	pop af				; DE: the line's place in the ring
	call ring_at
	ex de,hl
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

; HL: line A's picture in the ring (ring + 30 A)
ring_at:
	ld l,a
	ld h,0
	add hl,hl
	ld d,h
	ld e,l
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	or a
	sbc hl,de
	ld de,ring
	add hl,de
	ret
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
; frames (pic_piece: PIECE_ROWS rows of river, by LDI: the INTs on), then the sprites over it;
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
2:	ld a,1
3:	ld (pc_black),a
	ld a,RIVER_LINES
	ld (pc_rows),a
	ld a,(rd_top)			; the top line's picture
	ld (pc_line),a
	call ring_at
	ld (pc_src),hl
	ld a,(shown_scr)		; the screen not shown: its first row
	or a
	ld a,$80
	jr z,1F
	xor a
1:	ld (pc_hi),a
	ld b,0
	call row_addr
	ld a,(pc_hi)
	or d
	ld d,a
	ld (pc_dst),de
	ret

; DE a row down on the screen, from its byte ROW_BYTES (A spent)
	macro PC_DOWN
	ld a,e
	sub ROW_BYTES
	ld e,a
	inc d
	ld a,d
	and 7
	jr nz,9F
	ld a,e
	add a,32
	ld e,a
	jr c,9F
	ld a,d
	sub 8
	ld d,a
9:
	endm

; The picture's next piece: PIECE_ROWS rows (fewer: to the ring's end, the river's); the last
; one's sprites
pic_piece:
	TM_COLOUR TM_APPLY
	call bank_pic
	ld a,(pc_line)			; B: the rows (up to the ring's end)
	neg
	jr z,1F
	cp PIECE_ROWS
	jr c,2F
1:	ld a,PIECE_ROWS
2:	ld hl,pc_rows
	cp (hl)
	jr c,1F
	ld a,(hl)
1:	ld b,a
	ld a,(hl)
	sub b
	ld (hl),a
	ld a,(pc_line)
	add a,b
	ld (pc_line),a
	ld hl,0				; BC: their bytes
	ld de,ROW_BYTES
1:	add hl,de
	djnz 1B
	ld (pc_n),hl
	ld a,(pc_dst + 1)		; IX: the code for the row's place in its character
	and 7
	add a,a
	add a,low .rows
	ld l,a
	adc a,high .rows
	sub l
	ld h,a
	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	push hl
	pop ix
	ld bc,(pc_n)
	ld hl,(pc_src)
	ld de,(pc_dst)
	ld a,(pc_black)
	or a
	jp nz,.black
	jp (ix)
.rows	dw .r0, .r1, .r2, .r3, .r4, .r5, .r6, .r7
; a row a character's line, the next its next (INC D: the bytes' first in A); past the
; character's last: the next character's first
.r0	ld a,e				; (A: the row's first byte)
	rept ROW_BYTES
	ldi
	endr
	jp po,.end
	ld e,a
	inc d
.r1	ld a,e
	rept ROW_BYTES
	ldi
	endr
	jp po,.end
	ld e,a
	inc d
.r2	ld a,e
	rept ROW_BYTES
	ldi
	endr
	jp po,.end
	ld e,a
	inc d
.r3	ld a,e
	rept ROW_BYTES
	ldi
	endr
	jp po,.end
	ld e,a
	inc d
.r4	ld a,e
	rept ROW_BYTES
	ldi
	endr
	jp po,.end
	ld e,a
	inc d
.r5	ld a,e
	rept ROW_BYTES
	ldi
	endr
	jp po,.end
	ld e,a
	inc d
.r6	ld a,e
	rept ROW_BYTES
	ldi
	endr
	jp po,.end
	ld e,a
	inc d
.r7	ld a,e
	rept ROW_BYTES
	ldi
	endr
	jp po,.end
	ld e,a
	inc d
	ld a,e				; past a character's last row: the next character's
	add a,32
	ld e,a
	jp c,.r0
	ld a,d
	sub 8
	ld d,a
	jp .r0
.black	push hl				; every row from black_line
	ld hl,black_line
	rept ROW_BYTES
	ldi
	endr
	pop hl
	jp po,.end
	PC_DOWN
	jp .black
.end	PC_DOWN
	ld (pc_dst),de
	ld a,(pc_line)			; past the ring's end: from its start
	or a
	jr nz,1F
	ld hl,ring
1:	ld (pc_src),hl
	ld a,(pc_rows)
	or a
	jp nz,bank_game
	ld a,(pc_hi)			; the last: the sprites over it, ready
	call spr_draw
	ld a,PIC_READY
	ld (pic_phase),a
	jp bank_game

; ------------------------------------------------------------------------------------------
; The sprites' pictures made 1.5 times as wide once, at the start (bank 7, at $C000 while the
; picture is drawn), as the Next's and TS-Conf's are made at theirs: a clock's dots 2 or 1 by
; its parity (the line's), so a single-size sprite's 8 by its first clock's parity (its row 2
; bytes: 12 dots from bit 7 of the first; the odd clock's picture 4 pages on: SP_ODD), a
; double-size's always 3 a clock (3 bytes), a quadruple's 6 (6 bytes). The cartridge's shapes
; ($B900-$BAFF; the objects', their rows going down in the cartridge) the other way round:
; the byte at $B900 + i at shapes1 + 2 (511 - i), shapes2 + 3 (511 - i), shapes4 + 6
; (511 - i), so that an object's rows follow one another; the players' (TS-Conf's pl_pics):
; the plane's, the tank's and the shell's frames (their shape pointers' tables, as prepare
; copies them into player-missile memory), the bullet (8 rows of a dot), the helicopter's
; missile (a row of 2 dots, double). The tables they are made by (S1_EVEN, S1_ODD: a byte's 12
; dots, 2 pages each; D3: 3 a dot, 3 pages) at the start; S1_EVEN's kept (char_put's), the
; others where the ring will be.
SHAPES_FROM	equ $B900
S1_EVEN		equ $DC00
shapes2		equ $DE00
shapes4		equ shapes2 + 3 * 512
shapes1		equ $F000		; (+ SP_ODD)
pl_plane	equ $F800		; (+ SP_ODD) 10 frames of 14 rows,
pl_tank		equ pl_plane + 10 * 14 * 2	; 8 of 11,
pl_shell	equ pl_tank + 8 * 11 * 2	; 7 of 16,
pl_bullet	equ pl_shell + 7 * 16 * 2	; 8 rows,
pl_missile	equ pl_bullet + 8 * 2		; (3 bytes; double: no odd one)
SP_ODD		equ $0400
S1_ODD		equ $9700		; (the start's only: in the ring)
D3		equ $9900
	assert shapes2 == S1_EVEN + 512 && shapes4 + 6 * 512 <= shapes1 && shapes1 + 1024 <= pl_plane
	assert pl_missile + 3 <= pl_plane + SP_ODD && D3 + 3 * 256 <= ring_end && S1_ODD >= ring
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
	ld hl,SHAPES_FROM + 511		; the objects': HL the shape's byte, into DE shapes1, IX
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
ic_sp:		ds 2			; img_clear's stack
pc_rows:	ds 1			; pic_piece: the rows still to draw,
pc_line:	ds 1			; the next one's line in the ring,
pc_src:		ds 2			; its picture,
pc_dst:		ds 2			; its row on the screen,
pc_hi:		ds 1			; the screen's high bytes' addition ($80: B),
pc_black:	ds 1			; all black
pc_n:		ds 2			; the piece's bytes
st_w:		ds 2			; shapes_make: the widths,
st_left:	ds 1			; stretch: the dots still to go,
st_dot:		ds 1			; the dot
black_line:	ds ROW_BYTES, $FF
	display "page $8000 data end: ",$
	assert $ <= ring
