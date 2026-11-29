; (page 4: display_simple.asm's page is full)

; The object's sprite: its slot's own SFILE entry (spr_obj + 6 x slot), from the line of its
; first row, the low bytes of the first row's shape and colour addresses (E, C), its position
; and size. An object whose first line is at or above line 28 (the river's top) is moved up by
; k = start - y rows, its addresses on by k, so that its sprite is its whole shape and the
; clip window cuts it. Its picture (obj_lookup), size and palette are put in only when the
; slot's shape, colour or size changed (the slot's cache: SC bytes before its entry); each
; frame its Y and X. None
; for an object whose first row is below the river. DE, BC, IY kept.
ds_obj:
	push bc
	push de
	ld a,(ds_counter)
	sub $44
	cp RIVER_FIRST + 1
	jr nc,.in
	ld b,a				; at the top: k rows more
	ld a,(ds_y)
	ld d,a
	ld a,(ds_start)
	sub d
	ld d,a				; D: k
	ld a,b
	sub d
	ld b,a
	ld a,e
	add a,d
	ld e,a
	ld a,c
	add a,d
	ld c,a
	ld a,b
.in	ld b,a				; B: the line, E: the shape's, C: the colour's
	ld a,(ds_current)		; IX: its entry (its cache SC bytes before it)
	ld l,a
	add a,a
	add a,l
	add a,a
	add a,low spr_obj
	ld ixl,a
	ld a,0
	adc a,high spr_obj
	ld ixh,a
	ld a,(iy + 33)			; D: the size
	and 3
	ld d,a
	ld a,(ix + SC)			; the same shape, colour and size as kept?
	cp e
	jr nz,.new
	ld a,(ix + SC + 1)
	cp c
	jr nz,.new
	ld a,(ix + SC + 2)
	cp d
	jr z,.put
.new	ld (ix + SC),e			; its picture into the entry and the cache
	ld (ix + SC + 1),c
	ld (ix + SC + 2),d
	push bc
	push de
	ld d,c
	call obj_lookup			; (E the shape, D the colour)
	pop de
	pop bc
	or a
	jr nz,.found
	ld (ix + SC + 2),$FF		; (none: not drawn, looked up again)
	ifdef TEST
	ld hl,ob_miss			; (not the top row: a DLI slip cut it)
	inc (hl)
	endif
	jr .off
.found	ld c,a				; C: the picture and its palette (bit 7)
	ld l,a
	res 7,l
	ld h,high pic_h			; its height (YS), ACT
	ld a,(hl)
	or $20
	ld (ix + SC + 3),a
	ld h,high pic_tn16_lo		; its width (16, 32 or 64 dots): XS, its tiles
	ld a,$02
	dec d
	jr nz,1F
	ld h,high pic_tn32_lo
	ld a,$06
	jr 2F
1:	dec d
	dec d
	jr nz,2F
	ld h,high pic_tn64_lo
	ld a,$0E
2:	ld (ix + SC + 4),a
	ld a,(hl)			; its first tile, the palette
	ld (ix + 4),a
	inc h
	ld e,(hl)
	ld a,OBJ_PAL_A << 4
	bit 7,c
	jr z,3F
	ld a,OBJ_PAL_B << 4
3:	or e
	ld (ix + 5),a
.put	ld a,b				; none whose first row is below the river (no part of it
	sub RIVER_FIRST + RIVER_LINES	; shows on the Atari; lines past 220: an object coming in
	cp 32				; at the top, above 0)
	jr c,.off
	ld a,b				; Y: lines 220-255 and 0-3 above the screen (9 bits round)
	sub RIVER_FIRST - RIVER_TOP
	ld (ix + 0),a
	cp 216
	ld a,(ix + SC + 3)
	jr c,4F
	inc a
4:	ld (ix + 1),a
	ld a,(iy + 22)			; X = 2 x (position - 32 - 20), 9 bits
	sub 32 + WINDOW_FIRST
	ld l,a
	sbc a,a
	ld h,a
	add hl,hl
	ld (ix + 2),l
	ld a,h
	and 1
	or (ix + SC + 4)
	ld (ix + 3),a
	pop de
	pop bc
	ret
.off	ld (ix + 1),0			; not shown
	pop de
	pop bc
	ret
