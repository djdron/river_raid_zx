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
	cp (hl)
	call nz,at_kind
	ld a,(at_state)
	cp 3
	ret nz
	ld a,(rd_top)
	rrca
	rrca
	rrca
	add a,CL_TOP / 8
	call at_build.slot
	ld (at_first),hl
	ret

; Past the river's last row in colour (its block's next, at_kind's): the colours' rows as the
; river's (at_rows), BC AT_LAND's, AF AT_WATER's
at_go:
	ld hl,(at_first)
	ld bc,AT_LAND * $101
	ld sp,at_af
	pop af
	jp at_rows

; The river's attributes once: all 0 (a black picture's, colour's), white paper (black and
; white's); the river's last row's block's next the colours' rows (colour) or not (A: at_state's
; new)
at_kind:
	ld (hl),a
	ld c,0
	cp 2
	jr nz,3F
	ld c,$38			; (screen_attrs')
3:	push af
	ld hl,$5800 + 1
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
	if CL_END < RIVER_LINES
	ld hl,pp_rows + 8 * CL_END	; (row CL_END's block)
	else
	ld hl,pp_end
	endif
	cp 3
	jr nz,4F
	ld hl,at_go
4:	ld (pp_rows + 8 * (CL_END - 1) + 5),hl
	ret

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
	ld bc,$FFFF			; (BC: the word in DE)
	ld a,ROW_BYTES / 2
1:	ex af,af'
	ld a,(hl)			; its D
	dec l
	cp (hl)
	jr nz,4F
	cp AT_LAND			; (a register's: BC, AF)
	ld a,$C5			; PUSH BC
	jr z,5F
	ld a,(hl)
	cp AT_WATER
	ld a,$F5			; PUSH AF
	jr z,5F
	inc l
	ld a,(hl)
	dec l
4:	cp b
	jr nz,2F
	ld a,(hl)
	cp c
	jr z,3F
2:	ld b,(hl)
	inc l
	ld a,(hl)
	dec l
	ld c,b
	ld b,a
	ex de,hl
	ld (hl),$11
	inc hl
	ld (hl),c
	inc hl
	ld (hl),b
	inc hl
	ex de,hl
3:	ld a,$D5			; PUSH DE
5:	ld (de),a
	inc de
	dec l
	ex af,af'
	dec a
	jr nz,1B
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
at_af:	dw AT_WATER * $101		; (at_go's AF)
; (sprites.asm's sp_set) a player's frames' block 8 p + s (render.asm: pl)
pl_base:
.n = 0
	dup 16
	dw pl + .n * PL_N * 3
.n = .n + 1
	edup
