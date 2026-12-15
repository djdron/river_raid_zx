; ds_obj's parts the Next's and TS-Conf's share (display_objs.asm)
; B: the object's first line (ds_counter - $44; at the top the rows above the river past it)
	macro DS_LINE
	ld a,(ds_counter)
	sub $44
	cp RIVER_FIRST + 1
	jr nc,.in
	ld b,a				; at the top: k = start - Y rows more (start: ds_counter - 3)
	ld a,iyl			; (the slot)
	add a,low SLOT_Y
	ld l,a
	ld h,high SLOT_Y
	ld a,(ds_counter)
	sub 3
	sub (hl)
	ld d,a				; D: k
	ld a,b
	sub d
.in	ld b,a				; B: the line
	endm
; A: its picture (obj_pic by the kind, the type and the mirroring; 0 none)
	macro DS_PIC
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
	endm
