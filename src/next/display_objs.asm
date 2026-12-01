; (page 4: display_simple.asm's page is full)

; The object's sprites: its slot's own two in sprite_list (spr_obj + 10 x slot: a pattern per
; 16 rows, the second only for a picture past 16 rows), written whole every frame: its
; picture from obj_pic (by kind, type and mirroring), the line of its first row, its position
; and size. An object whose first line is at or above line 28 (the river's top) is moved up
; by k = start - y rows, so that its sprites are its whole shape and the clip window cuts it.
; A sprite whose first row is below the river not shown (visible off, 5 bytes kept). DE, BC,
; IY kept.
ds_obj:
	push bc
	push de
	ld a,(ds_counter)
	sub $44
	cp RIVER_FIRST + 1
	jr nc,.in
	ld b,a				; at the top: k = start - Y rows more (start: ds_counter - 3)
	ld a,(ds_current)
	add a,SLOT_Y
	ld l,a
	ld h,0
	ld a,(ds_counter)
	sub 3
	sub (hl)
	ld d,a
	ld a,b
	sub d
.in	ld b,a				; B: the line
	ld a,(ds_current)		; HL: its sprites
	add a,a
	ld l,a
	add a,a
	add a,a
	add a,l
	add a,low spr_obj
	ld l,a
	ld h,high spr_obj
	ld a,(iy + 0)			; its picture (obj_pic: obj_pics made them all): page +
	add a,a				; mirrored, kind x 16 + type
	add a,a
	add a,a
	add a,a
	or (iy + 11)
	ld e,a
	ld a,(ds_flags)
	and $08
	rrca
	rrca
	rrca
	add a,high obj_pic
	ld d,a
	ld a,(de)
	or a
	jr nz,.found
	ifdef TEST
	push hl
	ld hl,ob_miss			; (a kind none was made of: not drawn)
	inc (hl)
	pop hl
	endif
	call .hide
	call .hide
	pop de
	pop bc
	ret
.found	ld c,a				; C: the pattern, its bank in bit 7
	ld a,(iy + 33)			; D: the scale (double 2x, quadruple 4x), 4 bits
	and 3
	ld d,$80
	cp 1
	jr nz,1F
	ld d,$80 | %00001000
1:	cp 3
	jr nz,2F
	ld d,$80 | %00010000
2:	ld a,(iy + 22)			; E: X = 2 x (position - 32 - 20), its bit 8 the carry
	sub 32 + WINDOW_FIRST
	add a,a
	ld e,a
	sbc a,a
	and 1
	bit 7,c				; and the bank: its byte 2
	jr z,3F
	or OBJ_BANK_B << 4
	jr 4F
3:	or OBJ_BANK_A << 4
4:	ld (ob_b2),a
	call .sprite			; its first 16 rows
	ld a,(iy + 11)			; its next 16 (a picture past 16 rows)
	push hl
	ld hl,ROM_OBJECT_HEIGHT
	add a,l
	ld l,a
	jr nc,5F
	inc h
5:	ld a,(hl)
	pop hl
	cp 16
	jr c,6F
	ld a,b
	add a,16
	ld b,a
	inc c
	call .sprite
	pop de
	pop bc
	ret
6:	call .hide
	pop de
	pop bc
	ret
; the sprite at HL (HL past it): pattern C (bank: bit 7), its first row on line B, X E, byte
; 2 ob_b2, byte 4 D but for N6; none whose first row is below the river (no part of it shows
; on the Atari; lines past 220: an object coming in at the top, above 0)
.sprite	ld a,b
	sub RIVER_FIRST + RIVER_LINES
	cp 32
	jr c,.hide
	ld (hl),e			; X
	inc l
	ld a,b				; Y = RIVER_TOP + the line's place in the river
	add a,RIVER_TOP - RIVER_FIRST
	ld (hl),a
	inc l
	ld a,(ob_b2)			; the bank, X's bit 8
	ld (hl),a
	inc l
	ld a,c				; visible, 5 bytes, pattern / 2
	and $7F
	srl a
	or $C0
	ld (hl),a
	inc l
	ld a,c				; 4 bits, the half (N6), the scale
	rrca
	rrca
	and $40
	or d
	ld (hl),a
	inc l
	ret
; a sprite not shown at HL (HL past it)
.hide	inc l
	inc l
	inc l
	ld (hl),$40			; (not visible, its 5th byte kept)
	inc l
	inc l
	ret
