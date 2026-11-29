; (page 4: display_simple.asm's page is full)

; The object's sprite: its slot's own SFILE entry (spr_obj + 6 x slot), from the line of its
; first row, the low bytes of the first row's shape and colour addresses (E, C), its position
; and size. An object whose first line is at or above line 28 (the river's top) is moved up by
; k = start - y rows, its addresses on by k, so that its sprite is its whole shape and the
; clip window cuts it. Its picture from obj_pic (by kind, type and mirroring) and the entry
; written whole every frame;
; a hidden one only its ACT off. None for an object whose first row is below the river. DE,
; BC, IY kept.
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
	ld a,(ds_current)		; IX: its entry
	ld l,a
	add a,a
	add a,l
	add a,a
	add a,low spr_obj
	ld ixl,a
	ld a,0
	adc a,high spr_obj
	ld ixh,a
	ld a,b				; none whose first row is below the river (no part of it
	sub RIVER_FIRST + RIVER_LINES	; shows on the Atari; lines past 220: an object coming in
	cp 32				; at the top, above 0)
	jr c,.off
	ld a,(iy + 0)			; its picture (obj_pic: obj_pics made them all): page +
	add a,a				; mirrored, kind x 16 + type
	add a,a
	add a,a
	add a,a
	or (iy + 11)
	ld l,a
	ld a,(ds_flags)
	and $08
	rrca
	rrca
	rrca
	add a,high obj_pic
	ld h,a
	ld a,(hl)
	or a
	jr nz,.found
	ifdef TEST
	ld hl,ob_miss			; (a kind none was made of: not drawn)
	inc (hl)
	endif
.off	ld (ix + 1),0			; not shown
	pop de
	pop bc
	ret
.found	ld c,a				; C: the picture and its palette (bit 7)
	res 7,a
	ld e,a				; E: the picture
	ld a,b				; Y: lines 220-255 and 0-3 above the screen (9 bits round)
	sub RIVER_FIRST - RIVER_TOP
	ld (ix + 0),a
	ld d,high pic_h			; its height (YS), ACT, Y's bit 8
	ld a,(de)
	or $20
	ld l,a
	ld a,(ix + 0)
	cp 216
	ld a,l
	jr c,1F
	inc a
1:	ld (ix + 1),a
	ld a,(iy + 22)			; X = 2 x (position - 32 - 20), 9 bits
	sub 32 + WINDOW_FIRST
	ld l,a
	sbc a,a
	ld h,a
	add hl,hl
	ld (ix + 2),l
	ld a,h
	and 1
	ld h,a				; H: X's bit 8
	ld a,(iy + 33)			; its width (16, 32 or 64 dots): XS, its tiles
	and 3
	ld d,high pic_tn16_lo
	ld l,$02
	dec a
	jr nz,2F
	ld d,high pic_tn32_lo
	ld l,$06
	jr 3F
2:	sub 2
	jr nz,3F
	ld d,high pic_tn64_lo
	ld l,$0E
3:	ld a,l
	or h
	ld (ix + 3),a
	ld a,(de)			; its first tile, the palette
	ld (ix + 4),a
	inc d
	ld a,(de)
	ld e,a
	ld a,OBJ_PAL_A << 4
	bit 7,c
	jr z,4F
	ld a,OBJ_PAL_B << 4
4:	or e
	ld (ix + 5),a
	pop de
	pop bc
	ret
