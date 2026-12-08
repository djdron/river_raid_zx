; The river's colours' code (colour.asm's at_install puts it at AT_CODE, past spr_draw: run
; with any bank at $C000, the lines' ring while a picture is drawn)

; Each picture's start (pic_draw's, the interrupts off): in colour (pc_colour) the cells' rows'
; stubs (at_stubs: LD SP, LD IY, JP; pp_make's blocks' rows 8 cy + 7's next) their blocks' code,
; rows 1-18 (CL_TOP-CL_END): blocks rd_top / 8 + cy (at_slot, every picture the same time; those
; all made, their lines older than rd_top); when the picture's kind changes (at_state) at_kind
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
	ld a,(rd_top)			; HL: at_slot + 2 (rd_top / 8 + CL_TOP / 8)
	and $F8
	rrca
	rrca
	add a,low (at_slot + CL_TOP / 4)
	ld l,a
	adc a,high (at_slot + CL_TOP / 4)
	sub l
	ld h,a
	ld (at_sp),sp
	ld sp,hl
CY = CL_TOP / 8
	dup (CL_END - CL_TOP) / 8
	pop de
	ld (at_stubs + AT_STUB * CY + 8),de
CY = CY + 1
	edup
	ld sp,(at_sp)
	ret

; The river's attributes once: all 0 (a black picture's, colour's), white paper (black and
; white's); the stubs in or out (A: at_state's new)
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
	cp 3
	ld a,0
	jr nz,.link
	inc a
; the stubs linked (A not 0) or not
.link	ld hl,at_linked
	cp (hl)
	ret z
	ld (hl),a
	or a
	ld hl,pp_rows + 8 * 7 + 5	; (row 7's block's LD IY operand)
	ld b,RIVER_LINES / 8
	ld de,at_stubs
	jr z,5F
4:	ld (hl),e			; the stubs
	inc hl
	ld (hl),d
	ld a,e
	add a,AT_STUB
	ld e,a
	jr nc,6F
	inc d
6:	push bc
	ld bc,8 * 8 - 1
	add hl,bc
	pop bc
	djnz 4B
	ret
5:	push hl				; the next blocks (the last's: pp_end)
	ld de,3
	add hl,de
	ex de,hl
	pop hl
	ld a,b
	dec a
	jr nz,7F
	ld de,pp_end
7:	ld (hl),e
	inc hl
	ld (hl),d
	ld de,8 * 8 - 1
	add hl,de
	djnz 5B
	ret

; Block A's cells' rows' code (render_line's, RING_BANK in: AT_SLOTS + 64 k) from at_buf (at_make's)
; from the right: LD DE,nn and PUSH DE (PUSH DE alone: the word in DE), then JP (IY) (the
; lines' registers but DE untouched)
at_build:
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,AT_SLOTS
	add hl,de
	ex de,hl
	ld hl,at_buf + ROW_BYTES - 1
	ld bc,$FFFF			; (BC: the word in DE)
	ld a,ROW_BYTES / 2
1:	ex af,af'
	ld a,(hl)			; its D
	dec l
	cp b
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
3:	ld a,$D5
	ld (de),a
	inc de
	dec l
	ex af,af'
	dec a
	jr nz,1B
	ex de,hl
	ld (hl),$FD			; JP (IY)
	inc hl
	ld (hl),$E9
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

; Block k's code's place (k 0-63: AT_SLOTS + 64 (k mod 32))
at_slot:
K = 0
	dup 64
	dw AT_SLOTS + 64 * (K & 31)
K = K + 1
	edup
