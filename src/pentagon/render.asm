; The picture, black and white: each river line's picture (20 bytes, 160 dots) made once, when
; the line is made (render_line, from push_line: its numbers, spans.asm, as TS-Conf's
; render.asm draws them: the bank, the water's gaps over it, the edge's 4 dots either side of
; each), kept in bank 7 with the second screen; a line the same as the one under it shares its
; picture. Then each picture (render) the screen not shown gets the pictures of the 160 lines
; the display saw, a row only where its picture is not the one that screen has there already.
; Dots set are black (ink), clear white (paper): the bank $FF, the edge $AA, the water 0.

RL_CLOCK0	equ 32 + 20		; the clock of the line's dot 0 (TS-Conf's window)
EDGE_PAT	equ $AA
IMG_SLOTS	equ 180			; lines' pictures kept: more than the 160 shown and those
					; made after the display (a slot is used again only past them)
; In bank 7 (at $C000 while the picture is drawn), after screen B:
img_lo		equ $DB00		; per line of the ring (spans.asm's index): its picture
img_hi		equ $DC00
row_lo		equ $DD00		; per river row: its screen address in screen A (+$80
row_hi		equ $DE00		; high: B)
rc_a_lo		equ $DF00		; per river row: the picture screen A has there
rc_a_hi		equ $E000
rc_b_lo		equ $E100		; and screen B
rc_b_hi		equ $E200
img_black	equ $E300		; a black line (the reset's picture, lines not made yet)
img_slots	equ $E400		; IMG_SLOTS x 20 bytes
	assert img_slots + IMG_SLOTS * 20 <= $10000

; Bank 7 at $C000 (bank_7ffd's screen kept; A and BC spent)
bank_pic:
	ld a,(bank_7ffd)
	and $F8
	or SCREEN_B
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
	ret

; Both screens: the bitmap clear; the river's rows white with black ink, the rest black. The
; rows' addresses, the screens' rows unknown (to be drawn), the black line
screens_init:
	ld hl,$4000
	call .screen
	call bank_pic
	ld hl,$C000
	call .screen
	ld hl,row_lo			; the rows' addresses in screen A
	ld b,0				; B: the row
1:	ld a,b				; 010y7y6 0y2y1y0, y5y4y3 + the column
	and 7
	ld c,a
	ld a,b
	and $C0
	rrca
	rrca
	rrca
	or c
	or $40
	inc h
	ld (hl),a
	dec h
	ld a,b
	and $38
	add a,a
	add a,a
	add a,SCREEN_COL
	ld (hl),a
	inc l
	inc b
	ld a,b
	cp RIVER_LINES
	jr nz,1B
	ld hl,rc_a_lo			; the rows: none known (no picture's address is 0)
	ld de,rc_a_lo + 1
	ld bc,4 * 256 - 1
	ld (hl),0
	ldir
	ld hl,img_black
	ld de,img_black + 1
	ld bc,19
	ld (hl),$FF
	ldir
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
.ac	xor a				; black, but the river's
	ld a,b
	cp 24 - RIVER_LINES / 8 + 1
	jr c,2F
	ld a,32
	sub c
	sub SCREEN_COL
	cp 20
	jr nc,2F
	ld a,$38			; white paper, black ink
	jr 3F
2:	xor a
3:	ld (hl),a
	inc hl
	dec c
	jr nz,.ac
	djnz .ar
	ret

; Every line black (no picture made yet): the start, the river cleared (spans_clear)
img_clear:
	push hl
	push de
	push bc
	call bank_pic
	ld hl,img_lo
	ld b,0
1:	ld (hl),low img_black
	inc h
	ld (hl),high img_black
	dec h
	inc l
	djnz 1B
	ld hl,img_slots
	ld (img_next),hl
	call bank_game
	pop bc
	pop de
	pop hl
	ret

; The newest line's picture (push_line's; HL spent): from its numbers (span_top), the same
; picture as the line under it if its numbers are the same
render_line:
	ld a,(span_top)			; (span_top: in the game's bank)
	ld (rl_top),a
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
	inc l				; the line under it: the same numbers?
	ld h,high eg_e1
	ld de,rl_n
	ld b,8
1:	ld a,(de)
	cp (hl)
	jr nz,.new
	inc h
	inc e
	djnz 1B
	call bank_pic			; the same: its picture (if it has one)
	ld a,(rl_top)
	ld l,a
	inc l
	ld h,high img_lo
	ld e,(hl)
	inc h
	ld d,(hl)
	ld a,e
	cp low img_black
	jr nz,2F
	ld a,d
	cp high img_black
	jr z,.made			; (not made: a picture of its own)
2:	dec l
	ld (hl),d
	dec h
	ld (hl),e
	jp bank_game
.made	call bank_game
.new	call rl_draw			; rl_buf
	call bank_pic
	ld hl,(img_next)		; into the next slot
	ex de,hl
	ld a,(rl_top)
	ld l,a
	ld h,high img_lo
	ld (hl),e
	inc h
	ld (hl),d
	ld hl,rl_buf
	ld bc,20
	ldir
	ld hl,img_slots + IMG_SLOTS * 20
	or a
	sbc hl,de
	jr nz,1F
	ld de,img_slots
1:	ld (img_next),de
	jp bank_game

; The line rl_n into rl_buf: the bank (the edge's on a flashing line: its bank gap to the
; end), the water's gaps over it, the edges 4 dots either side of each, a small island's
; inside (two water gaps, one bank gap) the edge's
rl_draw:
	ld a,(rl_n + 5)			; the bank: the edge's on a flashing line
	cp 224
	ld a,EDGE_PAT
	jr z,1F
	ld a,$FF
1:	ld hl,rl_buf
	ld b,20
2:	ld (hl),a
	inc l
	djnz 2B
	ld e,0				; the water's gaps
	ld bc,(rl_n)			; (C its start, B its end)
	call fill
	ld a,(rl_n + 2)
	cp $FF
	jr z,1F
	ld bc,(rl_n + 2)
	call fill
1:	ld e,EDGE_PAT			; the edges
	ld de,(rl_n)
	call .edges
	ld a,(rl_n + 2)
	cp $FF
	ret z
	ld de,(rl_n + 2)
	call .edges
	ld a,(rl_n + 6)			; a small island: its inside the edge's
	cp $FF
	ret nz
	ld a,(rl_n + 1)
	ld c,a
	ld a,(rl_n + 2)
	ld b,a
	ld e,EDGE_PAT
	jp fill
; the edges of the gap E (start) to D (end)
.edges	push de
	ld a,e
	ld b,a
	sub 4
	ld c,a
	ld e,EDGE_PAT
	call fill
	pop de
	ld a,d
	ld c,a
	add a,4
	ld b,a
	ld e,EDGE_PAT
	jp fill

; rl_buf's dots from clock C to clock B (not B) the pattern E (clocks to dots: RL_CLOCK0 dot 0,
; 160 dots)
fill:	ld a,c
	sub RL_CLOCK0
	jr nc,1F
	xor a
1:	cp 161
	jr c,1F
	ld a,160
1:	ld c,a
	ld a,b
	sub RL_CLOCK0
	jr nc,1F
	xor a
1:	cp 161
	jr c,1F
	ld a,160
1:	ld b,a				; C: the first dot, B: past the last
	sub c
	ret c
	ret z
	ld a,c				; HL: the first byte
	rrca
	rrca
	rrca
	and 31
	ld d,a
	add a,low rl_buf
	ld l,a
	ld h,high rl_buf
	dec b				; D: the bytes after the first to the last
	ld a,b
	rrca
	rrca
	rrca
	and 31
	sub d
	ld d,a
	push hl
	ld h,high fill_l		; C: the first byte's mask, B: the last's
	ld a,c
	and 7
	add a,low fill_l
	ld l,a
	ld c,(hl)
	ld a,b
	and 7
	add a,low fill_r
	ld l,a
	ld b,(hl)
	pop hl
	ld a,d
	or a
	jr nz,.more
	ld a,c				; one byte: both masks
	and b
	ld c,a
	jr .last
.more	ld a,(hl)			; the first byte: its dots under the mask E's
	xor e
	and c
	xor (hl)
	ld (hl),a
	inc l
	dec d
	jr z,.lastb
1:	ld (hl),e
	inc l
	dec d
	jr nz,1B
.lastb	ld c,b
.last	ld a,(hl)
	xor e
	and c
	xor (hl)
	ld (hl),a
	ret

; The picture of the lines the display saw into the screen not shown: a row only where its
; picture is not what that screen has there; all black while the reset's picture is cleared
; and while the colours are off
render:
	ld a,(l2_wait)			; (TS-Conf's apply: black)
	or a
	jr nz,1F
	ld a,(l2_clear)
	or a
	jr nz,.black
1:	ld a,(show_bank)
	or a
	jr nz,.lines
.black	ld a,1
	jr 2F
.lines	xor a
2:	ld (rd_black),a
	call bank_pic
	ld a,(shown_scr)		; the screen not shown: its rows (screen A $4000, B $C000)
	or a
	ld a,$80
	ld hl,rc_b_lo
	jr z,1F
	xor a
	ld hl,rc_a_lo
1:	ld (rd_hi),a
	ld (rd_rc),hl
	ld a,(rd_top)
	ld (rd_line),a
	xor a				; A: the row
.row	ld (rd_row),a
	ld l,a				; DE: the line's picture
	ld a,(rd_black)
	or a
	ld de,img_black
	jr nz,1F
	ld a,(rd_line)
	ld e,a
	ld d,high img_lo
	ld a,(de)
	inc d
	ld b,a
	ld a,(de)
	ld d,a
	ld e,b
1:	ld a,(rd_rc + 1)		; the screen's row: the same picture?
	ld h,a
	ld a,(hl)
	cp e
	jr nz,.copy
	inc h
	ld a,(hl)
	cp d
	jr z,.next
	dec h
.copy	ld (hl),e
	inc h
	ld (hl),d
	ld h,high row_lo		; the row's address
	ld c,(hl)
	inc h
	ld a,(rd_hi)
	add a,(hl)
	ld b,a
	ex de,hl
	ld d,b
	ld e,c
	rept 20
	ldi
	endr
.next	ld hl,rd_line
	inc (hl)
	ld a,(rd_row)
	inc a
	cp RIVER_LINES
	jr nz,.row
	jp bank_game

; Masks: the first byte's from dot 0-7 of it on, the last's to dot 0-7 of it
	align 16
fill_l:	db $FF, $7F, $3F, $1F, $0F, $07, $03, $01
fill_r:	db $80, $C0, $E0, $F0, $F8, $FC, $FE, $FF
	assert high fill_l == high (fill_r + 7)

	align 32
rl_buf:		ds 20			; the line being made
rl_n:		ds 8			; its numbers (eg_*, bg_*)
	assert high rl_buf == high (rl_n + 7)
img_next:	ds 2			; the next slot
rd_top:		ds 1			; the display's span_top
rl_top:		ds 1			; render_line's
rd_black:	ds 1
rd_hi:		ds 1			; the screen not shown: its high byte's addition,
rd_rc:		ds 2			; its rows' pictures
rd_line:	ds 1
rd_row:		ds 1
