; The river's colours' code (colour.asm's at_install puts it at AT_CODE, past spr_draw: run
; with any bank at $C000, the lines' ring while a picture is drawn)

; Each picture's start (pic_draw's, the interrupts off): in colour (pc_colour) the colours'
; rows' first code (at_first: block rd_top / 8 + CL_TOP / 8's, those all made: their lines
; older than rd_top); when the picture's kind changes (at_state) at_kind
at_pic:
	ld a,(pc_black)
	or a
	ld a,1
	jr nz,1F
	ld a,(pc_colour)
	add a,2
1:	ld hl,at_state
	ifndef PN_TWO_SCREENS
	cp (hl)
	call nz,at_kind
	ld a,(at_state)
	cp 3
	ret nz
	else
	ld c,a				; (PN_TWO_SCREENS: the screen's own, at_state + 1 B's)
	ld a,(pt_hi)
	rlca
	add a,l
	ld l,a
	ld a,c
	cp (hl)
	push af
	call nz,at_kind
	pop af
	cp 3				; in colour the colours' rows first (at_go), else the rows
	ld hl,pd_rows			; (each picture: the screens' kinds may differ)
	jr nz,2F
	ld hl,at_go
2:	ld (pd_go + 1),hl
	ret nz
	endif
	ld a,(rd_top)
	rrca
	rrca
	rrca
	add a,CL_TOP / 8
	call at_build.slot
	ld (at_first),hl
	ret

; In colour, before the river's rows (pic_draw's; at_rows' last: then pic_draw's pd_rows): the
; colours' rows as the river's (at_rows; PN_TWO_SCREENS: at_rows_b for screen B, pic_draw7's), BC
; AT_LAND's, AF AT_WATER's
at_go:
	ld hl,(at_first)
	ld bc,AT_LAND * $101
	ld sp,at_af
	pop af
.to	jp at_rows

; The river's attributes once: all 0 (a black picture's, colour's), white paper (black and
; white's) (A: at_state's new)
at_kind:
	ld (hl),a
	ld c,0
	cp 2
	jr nz,3F
	ld c,$38			; (screen_attrs')
3:	push af
	ifndef PN_TWO_SCREENS
	ld hl,$5800 + 1
	else
	ld a,(pt_hi)			; (the picture's screen)
	or $58
	ld h,a
	ld l,1
	endif
	ld b,RIVER_LINES / 8
2:	push bc
	ld d,h
	ld e,l
	inc de
	ld (hl),c
	ld bc,ROW_BYTES - 1
	ldir
	ld de,32 - ROW_BYTES + 1
	add hl,de
	pop bc
	djnz 2B
	pop af
	cp 3				; (pic_draw's first: in colour the colours' rows, then its
	ld hl,at_go			; rows; else its rows)
	jr z,4F
	ld hl,pd_rows
4:	ld (pd_go + 1),hl
	ret
	assert CL_END == RIVER_LINES	; (the river's last row's block's next: pp_end)

; Block A's cells' rows' code (render_line's, RING_BANK in: AT_SLOTS + 64 k) from at_buf (at_make's)
; from the right as a river line's: PUSH BC (AT_LAND's), PUSH AF (AT_WATER's), LD DE,nn and
; PUSH DE (PUSH DE alone: the word in DE), then LD HL with block A + 1's, JP (IY)
at_build:
	push af
	inc a
	call .slot
	ld (.next + 1),hl
	pop af
	call .slot
	ex de,hl
	ld hl,at_buf + ROW_BYTES - 1
	ld ix,$FFFF			; (IX: the word in DE)
	ld b,ROW_BYTES / 2
1:	ld a,(hl)			; its D
	dec l
	cp (hl)
	jr z,6F
4:	cp ixh
	jr nz,2F
	ld a,(hl)
	cp ixl
	jr z,3F
	ld a,ixh
2:	ld ixh,a			; LD DE,nn
	ld c,(hl)
	ld ixl,c
	ld a,$11
	ld (de),a
	inc de
	ld a,c
	ld (de),a
	inc de
	ld a,ixh
	ld (de),a
	inc de
3:	ld a,$D5			; PUSH DE
5:	ld (de),a
	inc de
	dec l
	djnz 1B
	ex de,hl
	ld (hl),$21			; LD HL,nn: the next block's
	inc hl
.next	ld de,0
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$FD			; JP (IY)
	inc hl
	ld (hl),$E9
	ret
6:	cp AT_LAND			; (a register's: BC, AF)
	ld a,$C5			; PUSH BC
	jr z,5B
	ld a,(hl)
	cp AT_WATER
	ld a,$F5			; PUSH AF
	jr z,5B
	ld a,(hl)			; (its D: its E)
	jr 4B
; HL: block A's (mod 32) code's place
.slot	and 31
	add a,a
	add a,low at_slot
	ld l,a
	adc a,high at_slot
	sub l
	ld h,a
	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	ret

; All the blocks' rows' code black (at the start, RING_BANK in: none made yet)
at_init_slots:
	ld hl,at_buf
	ld b,ROW_BYTES
1:	ld (hl),0
	inc l
	djnz 1B
	xor a
2:	push af
	call at_build
	pop af
	inc a
	cp 32
	jr c,2B
	ret

; Block k's code's place (k 0-31)
at_slot:
K = 0
	dup 32
	dw AT_SLOTS + AT_SLOT * K
K = K + 1
	edup
	ifdef PN_TWO_SCREENS
	ds 2				; (at_go's stack: an INT's return)
	endif
at_af:	dw AT_WATER * $101		; (at_go's AF)
