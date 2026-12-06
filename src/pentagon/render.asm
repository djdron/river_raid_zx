; The picture, black and white: each river line's picture (20 bytes, 160 dots) made once, when
; the line is made (render_line, from push_line: its numbers, spans.asm, as TS-Conf's
; render.asm draws them: the bank, the water's gaps over it, the edge's 4 dots either side of
; each), into a ring of 256 (bank 2) at the line's place in the ring of the lines' numbers.
; Each picture (render) the screen not shown gets the 160 lines from the display's span_top
; on, one after another from the ring (past its end: from its start).
; Dots set are black (ink), clear white (paper): the bank $FF, the edge $AA, the water 0.

RL_CLOCK0	equ 32 + 20		; the clock of the line's dot 0 (TS-Conf's window)
EDGE_PAT	equ $AA
; The copy (render): a run of code per river row, made at the start (copy_make), for each
; screen its own: A's in bank 1 at $C000, B's in bank 7 after the screen (bank 7 at $C000
; while the picture is drawn); its line's 20 bytes taken by POP from the ring, put by PUSH into
; its row, the ring's place for the next row kept (rd_sp)
CODE_A_BANK	equ 1
copy_a		equ $C000
copy_b		equ $DB00		; (after screen B)
COPY_ROW	equ 39			; a row's code: 12 POPs, LD (rd_sp),SP, LD SP,row end, 12
CR_NEXT		equ 35			; PUSHes, LD SP,(rd_sp): the next row's at +35
	assert copy_b + RIVER_LINES * COPY_ROW + 3 <= $10000

; Bank 7 at $C000 (bank_7ffd's screen kept; A and BC spent)
bank_pic:
	ld a,SCREEN_B
	jr bank_sel
; Bank 1 (screen A's copy) at $C000
bank_code_a:
	ld a,CODE_A_BANK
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
	ld a,(span_top)
	ld (rd_top),a
	jp spr_players			; (sprites.asm)

; Both screens: the bitmap clear; the river's rows white with black ink, the rest black. The
; copy's code
screens_init:
	ld hl,$4000
	call .screen
	call bank_pic
	ld hl,$C000
	call .screen
	ld hl,copy_b			; the copies: B's (bank 7 in), A's
	ld c,$80
	call copy_make
	call bank_code_a
	ld hl,copy_a
	ld c,0
	call copy_make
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
	sub c				; the river's rows: columns 6-25
	sub SCREEN_COL
	cp 20
	jr nc,2F
	jr 4F
1:	sub c				; the panel's: 5-25
	sub PN_DOT0 / 8
	cp 21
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
	ld b,0				; (256 x 20 bytes)
1:	rept 10
	push hl
	endr
	djnz 1B
	ld sp,(ic_sp)
	pop bc
	pop de
	pop hl
	ret

; The newest line's picture (push_line's; HL spent): drawn from its numbers (span_top) into
; its place in the ring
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
	ld a,l				; DE: the line's place in the ring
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
; The decoration's row into the line's picture at HL: its byte j's 4 dots at dot 4 (byte +
; j) - 20 (clock 32 + 4 (byte + j)), a byte's half; those off the river left out
	ld a,(pd_byte)			; C: the dots' place in half bytes: byte - 5
	sub 5
	ld c,a
	ld de,(pd_bitmap)
	ld a,(pd_width)
	ld b,a
.deco	ld a,c
	cp 40				; (off the river; below 0 too)
	jr nc,.dn
	push hl
	push de
	srl a				; HL: its byte
	add a,l
	ld l,a
	jr nc,1F
	inc h
1:	ld a,(de)			; DE: its mask, dots
	ld e,a
	ld d,high pd_mask
	ld a,(de)
	inc d
	bit 0,c				; (an odd half: the byte's right one)
	jr z,1F
	rrca
	rrca
	rrca
	rrca
	push af
	ld a,(de)
	rrca
	rrca
	rrca
	rrca
	jr 2F
1:	push af
	ld a,(de)
2:	ld e,a				; (the line's dots: its dots where its mask's are)
	pop af
	ld d,a
	ld a,(hl)
	xor e
	and d
	xor (hl)
	ld (hl),a
	pop de
	pop hl
.dn	inc de
	inc c
	djnz .deco
	ret

; HL: line A's picture in the ring (ring + 20 A)
ring_at:
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	ld d,h
	ld e,l
	add hl,hl
	add hl,hl
	add hl,de
	ld de,ring
	add hl,de
	ret

; The line rl_n into DE (20 bytes) in one pass from the left: its runs of bank, edge, water
; in order, each to its end: the bank (the edge's on a flashing line: its bank gap to the
; end), the 4 dots of edge either side of each water's gap, a small island's inside (two water
; gaps, one bank gap) the edge's; where they meet the later from the earlier's end, the water
; up to the next gap's edge (TS-Conf's render.asm: the water's gaps over the bank, the edges
; over them)
rl_draw:
	ld a,(rl_n + 5)			; the bank's pattern: the edge's on a flashing line
	cp 224
	ld a,EDGE_PAT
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
2:	ld a,$FF
	jr 1F
3:	xor a
1:	ld (rl_bank),a
	ld bc,0				; C: the dot reached, B: its byte's dots so far
	ld a,(rl_n)			; the first gap: its left edge, water, right edge
	sub 4
	ld hl,(rl_bank - 1)		; (H: the bank's pattern)
	call rl_run
	ld a,(rl_n)
	ld h,EDGE_PAT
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
1:	ld h,0
	call rl_run
	ld a,(rl_n + 1)
	add a,4
	ld h,EDGE_PAT
	call rl_run
	ld a,(rl_n + 2)			; the second gap
	cp $FF
	jr z,.end
	ld a,(rl_n + 6)			; between them: the bank, a small island's inside the edge
	cp $FF
	ld a,EDGE_PAT
	jr z,1F
	ld a,(rl_bank)
1:	ld h,a
	ld a,(rl_n + 2)
	sub 4
	call rl_run
	ld a,(rl_n + 2)
	ld h,EDGE_PAT
	call rl_run
	ld a,(rl_n + 3)
	ld h,0
	call rl_run
	ld a,(rl_n + 3)
	add a,4
	ld h,EDGE_PAT
	call rl_run
.end	ld a,(rl_bank)			; the bank to the end
	ld h,a
	ld a,255
; DE's dots from dot C to clock A's (RL_CLOCK0 dot 0, 160 dots; none if not past C) the
; pattern H; B the byte's dots so far (C not on a byte's start), DE that byte
rl_run:	sub RL_CLOCK0			; A: the clock's dot (0-160)
	jr nc,1F
	xor a
1:	cp 161
	jr c,1F
	ld a,160
1:	cp c				; (not past C: none)
	ret c
	ret z
	ld l,a
	xor c
	and $F8
	jr nz,.cross
	push hl				; in C's byte: B + the pattern's dots C to A
	ld h,high fill_l
	ld a,c
	and 7
	add a,low fill_l
	ld l,a
	ld a,(hl)			; (from C on)
	pop hl
	push hl
	push af
	ld a,l
	and 7
	add a,low fill_l
	ld l,a
	ld h,high fill_l
	ld a,(hl)			; (before A)
	cpl
	pop hl				; (H: from C on)
	and h
	pop hl
	and h
	or b
	ld b,a
	ld c,l
	ret
.cross	push hl				; C's byte: B + the pattern's dots from C, out
	ld a,c
	and 7
	add a,low fill_l
	ld l,a
	ld h,high fill_l
	ld a,(hl)
	pop hl
	and h
	or b
	ld (de),a
	inc de
	ld a,l				; the bytes between: the pattern's
	rrca
	rrca
	rrca
	and 31
	ld b,a
	ld a,c
	rrca
	rrca
	rrca
	and 31
	cpl
	add a,b				; (A's byte - C's byte - 1)
	jr z,2F
	ld b,a
	ld a,h
1:	ld (de),a
	inc de
	djnz 1B
2:	ld c,l				; A's byte: the pattern's dots before A
	ld a,l
	and 7
	add a,low fill_l
	push hl
	ld l,a
	ld h,high fill_l
	ld a,(hl)
	cpl
	pop hl
	and h
	ld b,a
	ret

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

; The copy's code for each row from HL, the rows' addresses' high bytes + C ($80: screen B)
copy_make:
	ld b,0				; B: the row
.row	push bc
	ex de,hl
	ld hl,.pops
	ld bc,14
	ldir
	ld hl,.save
	ld bc,4
	ldir
	ex de,hl
	pop bc
	push bc
	call row_addr
	ld a,e				; LD SP,the row's end
	add a,20
	ld (hl),$31
	inc hl
	ld (hl),a
	inc hl
	ld a,d
	or c
	ld (hl),a
	inc hl
	ex de,hl
	ld hl,.pushes
	ld bc,18
	ldir
	ex de,hl
	pop bc
	inc b
	ld a,b
	cp RIVER_LINES
	jr nz,.row
	ld (hl),$C3			; (JP copy_done)
	inc hl
	ld (hl),low copy_done
	inc hl
	ld (hl),high copy_done
	ret
.pops	pop af				; bytes 0-7 in the main registers, 8-15 the others,
	pop bc				; 16-19 IX and IY
	pop de
	pop hl
	exx
	ex af,af'
	pop af
	pop bc
	pop de
	pop hl
	pop ix
	pop iy
.save	ld (rd_sp),sp
.pushes	push iy				; from the row's end down
	push ix
	push hl
	push de
	push bc
	push af
	exx
	ex af,af'
	push hl
	push de
	push bc
	push af
	ld sp,(rd_sp)
	assert .pushes - .pops == 18 && $ - .pushes == 18 && CR_NEXT == 18 + 3 + 14

; HL: row A's code in the copy from DE (A spent)
copy_row:
	push de
	ld l,a				; 39 A
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	ld d,h
	ld e,l
	add hl,hl
	add hl,hl
	add hl,de
	ld e,a
	ld d,0
	or a
	sbc hl,de
	pop de
	add hl,de
	ret

; The 160 lines the display saw into the screen not shown, from the ring (right after the INT
; that showed the other: the copy, with the stack in the ring and the screen, under DI, is
; over before the next); all black while the reset's picture is cleared and while the colours
; are off
render:
	ld a,(l2_wait)			; (TS-Conf's apply: black)
	or a
	jr nz,1F
	ld a,(l2_clear)
	or a
	jp nz,render_black
1:	ld a,(show_bank)
	or a
	jp z,render_black
	ld a,(shown_scr)		; the copy for the screen not shown: B's (bank 7), A's
	or a
	ld de,copy_b
	jr z,1F
	ld de,copy_a
	call bank_code_a
	jr 2F
1:	call bank_pic
2:	ld (rd_copy),de
	ld a,(rd_top)			; past the ring's end: the row there goes on from its start
	neg
	jr z,1F				; (none: 256 lines on)
	cp RIVER_LINES
	jr nc,1F
	dec a
	call copy_row
	ld de,CR_NEXT
	add hl,de
	ld (rd_wrap),hl
	ld (hl),$31			; LD SP,ring: NOP
	inc hl
	ld (hl),low ring
	inc hl
	ld (hl),high ring
	inc hl
	ld (hl),0
1:	ld a,(rd_top)			; the top line's picture
	call ring_at
	di
	ld (rd_ssp),sp
	ld sp,hl
	ld hl,(rd_copy)
	jp (hl)
copy_done:
	ld sp,(rd_ssp)
	ei
	ld a,(shown_scr)		; the sprites over it
	or a
	ld a,$80
	jr z,1F
	xor a
1:	call spr_draw
	ld hl,(rd_wrap)			; the row past the ring's end as it was
	ld a,h
	or a
	jr z,1F
	ld (hl),$ED			; LD SP,(rd_sp)
	inc hl
	ld (hl),$7B
	inc hl
	ld (hl),low rd_sp
	inc hl
	ld (hl),high rd_sp
	ld hl,0
	ld (rd_wrap),hl
1:	jp bank_game
; every row black
render_black:
	call bank_pic
	ld a,(shown_scr)
	or a
	ld c,$80
	jr z,1F
	ld c,0
1:	ld b,0
.br	call row_addr
	ld a,d
	or c
	ld h,a
	ld l,e
	ld a,$FF
	rept 20
	ld (hl),a
	inc l
	endr
	inc b
	ld a,b
	cp RIVER_LINES
	jr nz,.br
	jp bank_game

; ------------------------------------------------------------------------------------------
; The cartridge's shapes ($B900-$BAFF) doubled and quadrupled (ov_exp2, ov_exp4), the same in
; bank 1 and bank 7 (at $C000 while either screen's picture is drawn), their rows the other way
; round: the byte at $B900 + i at shapes2 + 2 (511 - i), shapes4 + 4 (511 - i), so that an
; object's rows (going down in the cartridge) follow one another
SHAPES_FROM	equ $B900
shapes2		equ $F400
shapes4		equ $F800
	assert shapes2 >= copy_b + RIVER_LINES * COPY_ROW + 3 && shapes4 + 512 * 4 == $10000
	assert copy_a + RIVER_LINES * COPY_ROW + 3 <= shapes2
shapes_make:
	call bank_pic
	call .make
	call bank_code_a
	call .make
	jp bank_game
.make	ld hl,SHAPES_FROM + 511		; HL: the shape's byte, DE: shapes2, IX: shapes4
	ld de,shapes2
	ld ix,shapes4
1:	push hl
	ld l,(hl)
	ld h,high ov_exp2
	ld a,(hl)
	ld (de),a
	inc de
	inc h
	ld a,(hl)
	ld (de),a
	inc de
	ld h,high ov_exp4
	ld a,(hl)
	ld (ix + 0),a
	inc h
	ld a,(hl)
	ld (ix + 1),a
	inc h
	ld a,(hl)
	ld (ix + 2),a
	inc h
	ld a,(hl)
	ld (ix + 3),a
	ld bc,4
	add ix,bc
	pop hl
	dec hl
	ld a,h
	cp high SHAPES_FROM - 1
	jr nz,1B
	ret

; ------------------------------------------------------------------------------------------
; The panel (panel_pn.asm): a character, the needle into both screens (bank 7 in for B)

; Panel position A's character (its glyph: pn_glyph)
char_put:
	ld c,PN_ROW0			; C: its first row, A: its byte (from the row's river byte)
	cp 20
	jr c,1F
	sub 20
	ld c,PN_ROW1
	cp 20
	jr c,1F
	sub 20
	ld c,PN_ROW2
1:	add a,PN_DOT0 / 8 - SCREEN_COL
	ld (cp_col),a
	ld a,c
	ld (cp_row),a
	xor a
	call .screen
	call bank_pic
	ld a,$80
	call .screen
	jp bank_game
.screen	ld (cp_hi),a			; the glyph's 8 rows: its left 4 dots the byte's right
	ld hl,pn_glyph			; half, the others the next's left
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
	ld a,(hl)
	inc hl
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
	ld a,(de)
	xor c
	and $0F
	xor c
	ld (de),a
	pop bc
	inc b
	ld a,l
	cp low (pn_glyph + 8)
	jr nz,.row
	ret

; The needle (2 dots, 10 rows) at clock A over the panel, both screens
needle_put:
	sub 4				; its dot: the byte (from the river's) and the dots
	ld c,a
	rrca
	rrca
	rrca
	and 31
	sub SCREEN_COL
	ld (cp_col),a
	ld a,c
	and 7
	ld b,a
	ld hl,$C000
	jr z,2F
1:	srl h
	rr l
	djnz 1B
2:	ld (cp_mask),hl
	xor a
	call .screen
	call bank_pic
	ld a,$80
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

; (spr_draw's) byte A moved right: its left part into the screen (HL), the rest kept (IYH)
	macro SD_FIRST
	ld e,a
	ld d,ixl
	ld a,(de)
	xor (hl)
	ld (hl),a
	inc l
	ld d,ixh
	ld a,(de)
	ld iyh,a
	endm
; the next byte A: its left part with the last one's rest
	macro SD_MORE
	ld e,a
	ld d,ixl
	ld a,(de)
	or iyh
	xor (hl)
	ld (hl),a
	inc l
	ld d,ixh
	ld a,(de)
	ld iyh,a
	endm
; the last one's rest
	macro SD_LAST
	ld a,iyh
	xor (hl)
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
; Each entry that is on into the screen by XOR, the screen's addresses' high bytes + A ($80:
; B). IX, IY spent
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
	ld a,(hl)			; SE_DOWN: DEC BC, else INC BC
	or a
	ld a,$03
	jr z,1F
	ld a,$0B
1:	ld (.dir1),a
	inc hl
	ld a,(hl)			; SE_MASK
	ld (.mask1 + 1),a
	inc hl
	ld (sd_next),hl
	ld a,(sd_hi)			; HL: its first byte on the screen
	or d
	ld h,a
	ld l,e
	ld a,(sd_w)
	dec a
	jp z,.r1
	dec a
	jp z,.r2
.r4	ld a,(bc)			; quadrupled: 4 bytes a row (the shapes made wide: their
	inc bc				; rows one after another)
	SD_FIRST
	ld a,(bc)
	inc bc
	SD_MORE
	ld a,(bc)
	inc bc
	SD_MORE
	ld a,(bc)
	inc bc
	SD_MORE
	SD_LAST
	ld a,l
	sub 4
	ld l,a
	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c4
.n4	dec iyl
	jp nz,.r4
	jp .done
.c4	ld a,l
	add a,32
	ld l,a
	jr c,.n4
	ld a,h
	sub 8
	ld h,a
	jr .n4
.r2	ld a,(bc)			; doubled: 2 bytes a row
	inc bc
	SD_FIRST
	ld a,(bc)
	inc bc
	SD_MORE
	SD_LAST
	dec l
	dec l
	inc h				; a line down (past a character's last: SD_DOWN's rest)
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
.r1	ld a,(bc)
.dir1	inc bc				; (INC BC or DEC BC, AND the mask: patched)
.mask1	and $FF
	jp z,.z1			; single: a byte a row
	ld e,a
	ld d,ixl
	ld a,(de)
	xor (hl)
	ld (hl),a
	inc l
	ld d,ixh
	ld a,(de)
	xor (hl)
	ld (hl),a
	dec l
.z1	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c1
.n1	dec iyl
	jp nz,.r1
	jp .done
.c1	ld a,l
	add a,32
	ld l,a
	jr c,.n1
	ld a,h
	sub 8
	ld h,a
	jr .n1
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
rl_bank:	ds 1			; its bank's pattern
rd_top:		ds 1			; the display's span_top
pn_glyph:	ds 8			; the panel's character being drawn (panel_pn.asm)
cp_row:		ds 1			; char_put, needle_put: the first row,
cp_col:		ds 1			; the byte (from the river's),
cp_hi:		ds 1			; the screen's high bytes' addition,
cp_mask:	ds 2			; the needle's dots (big-endian: the first byte's high)
pd_on:		ds 1			; a decoration's row on the line being made (pn_deco),
pd_byte:	ds 1			; its byte,
pd_width:	ds 1			; its width,
pd_bitmap:	ds 2			; its bytes
sd_hi:		ds 1			; spr_draw: the screen's high bytes' addition,
sd_w:		ds 1			; the entry's width,
sd_next:	ds 2			; the next entry
spr_tab:	ds SPR_N * SE_SIZE	; the sprites' entries (sprites.asm)
pl_ones:	ds 8, $FF		; the missiles' rows (dh_ones' copy)
pl_wide:	ds 4			; a wide player's row (the helicopter's missile: its dots doubled)
	align 256
ov_exp2:	ds 2 * 256		; dh_obj's and spr_draw's: a byte's dots doubled (2 bytes:
					; pages; ov_exp4: quadrupled, in the Atari's RAM's $0600-)
ic_sp:		ds 2			; img_clear's stack
rd_sp:		ds 2			; the copy: the ring's place for the next row,
rd_ssp:		ds 2			; the stack,
rd_copy:	ds 2			; the copy's code
rd_wrap:	ds 2			; the row patched past the ring's end (0: none)
ring:		ds 256 * 20		; the lines' pictures, 20 bytes each
ring_end:
