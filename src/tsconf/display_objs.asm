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
	ld b,a				; at the top: k = start - Y rows more (start: ds_counter - 3)
	ld a,(ds_current)
	add a,SLOT_Y
	ld l,a
	ld h,0
	ld a,(ds_counter)
	sub 3
	sub (hl)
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
.in	ld b,a				; B: the line
	ld a,(ds_current)		; HL: its entry
	ld l,a
	add a,a
	add a,l
	add a,a
	add a,low spr_obj
	ld l,a
	ld h,high spr_obj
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
	jr z,.miss
	ld c,a				; C: the picture and its palette (bit 7)
	and $7F
	ld e,a				; E: the picture
	ld a,b				; Y: lines 220-255 and 0-3 above the screen (9 bits round)
	sub RIVER_FIRST - RIVER_TOP
	ld (hl),a
	inc l
	cp 216
	ld b,0
	jr c,1F
	inc b
1:	ld d,high pic_h			; its height (YS), ACT, Y's bit 8
	ld a,(de)
	or $20
	or b
	ld (hl),a
	inc l
	ld a,(iy + 22)			; X = 2 x (position - 32 - 20), 9 bits (the doubling's carry)
	sub 32 + WINDOW_FIRST
	add a,a
	ld (hl),a
	inc l
	sbc a,a
	and 1
	ld b,a				; B: X's bit 8
	ld a,(iy + 33)			; its width (16, 32 or 64 dots): XS, its tiles
	and 3
	cp 1
	jr z,.w32
	cp 3
	ld d,high pic_tn16_lo
	ld a,$02
	jr nz,2F
	ld d,high pic_tn64_lo
	ld a,$0E
	jr 2F
.w32	ld d,high pic_tn32_lo
	ld a,$06
2:	or b
	ld (hl),a
	inc l
	ld a,(de)			; its first tile, the palette
	ld (hl),a
	inc l
	inc d
	ld a,c
	and $80
	rrca
	rrca
	rrca
	or OBJ_PAL_A << 4
	ld b,a
	ld a,(de)
	or b
	ld (hl),a
	pop de
	pop bc
	ret
	assert OBJ_PAL_B == OBJ_PAL_A + 1
.miss
	ifdef TEST
	push hl
	ld hl,ob_miss			; (a kind none was made of: not drawn)
	inc (hl)
	pop hl
	endif
.off	inc l				; not shown
	ld (hl),0
	pop de
	pop bc
	ret
