; The objects' patterns, made once at the start (page 7, called by panel_init): every
; picture an object can have, whole, as 4-bit patterns from OBP_FIRST on, its colours in
; one of two sprite palette banks (OBJ_BANK_A: types 12 and 15, OBJ_BANK_B: the others;
; 15 and 14 colours, see NOTES.md); obj_pic by the kind, the type and the mirroring (the
; display's sprites: ds_obj). obj_lookup (pics.asm) keeps each picture once, by the
; addresses of its top row's shape byte and colour ($B9xx, $B7xx); a pattern per 16 rows,
; 58 pictures.

	include "pics.asm"		; (obj_pics, op_index, pl_frames, obj_lookup)

; (pics.asm's) the objects' first pattern: OBP_FIRST
op_start:
	ld a,OBP_FIRST
	ld (op_p),a
	ret

; (pics.asm's) a new object's patterns from op_p: its op_left rows from op_s, op_c down, a
; row's dots each 2 pixels
op_draw:
	ld a,(op_s)
	ld l,a
	ld h,high ROM_SHAPES
	ld (op_sp),hl
	ld a,(op_c)
	ld l,a
	ld h,high ROM_COLOURS
	ld (op_cp),hl
.chunk	ld a,(op_p)			; pattern / 2, the half (bit 7)
	ld c,a
	srl a
	bit 0,c
	jr z,1F
	or $80
1:	ld bc,$303B
	out (c),a
	ld a,16
	ld (op_rows),a
.row	ld a,(op_left)
	or a
	jr z,.blank
	dec a
	ld (op_left),a
	ld hl,(op_cp)
	ld a,(hl)
	dec hl
	ld (op_cp),hl
	and $FE				; (GTIA has no bit 0)
	ld e,a
	ld hl,(op_sp)
	ld a,(hl)
	dec hl
	ld (op_sp),hl
	or a
	jr z,.blank
	ld d,a
	call op_index			; A: the colour's place in the bank
	ld c,a
	rlca
	rlca
	rlca
	rlca
	or c
	ld c,a
	ld b,8
.dot	xor a
	rl d
	jr nc,2F
	ld a,c
2:	out ($5B),a
	djnz .dot
	jr .rowe
.blank	xor a
	ld b,8
3:	out ($5B),a
	djnz 3B
.rowe	ld hl,op_rows
	dec (hl)
	jr nz,.row
	ld hl,op_p
	inc (hl)
	ld a,(op_left)
	or a
	jr nz,.chunk
	ret

; (pics.asm's op_index) colour E's place C in bank op_bank, new: its palette entry; A: C
op_pal:
	ld a,(op_bank)
	add a,OBJ_BANK_A
	add a,a
	add a,a
	add a,a
	add a,a
	add a,c
	nextreg $43,%00100000		; the sprites' palette
	nextreg $40,a
	ld l,e
	ld h,high palette
	ld a,(hl)
	nextreg $41,a
	ld a,c
	ret

; The other players' and missiles' patterns (pics.asm's pl_frames), from pattern 0
pl_pics:
	xor a
	ld (op_p),a
	jp pl_frames

; (pics.asm's pl_write) pattern op_p (and on): C rows from HL, the rest empty, a set bit 2
; pixels of value 1
pl_write:
	ld a,(op_p)
	ld b,a
	srl a
	bit 0,b
	jr z,2F
	or $80
2:	push bc
	ld bc,$303B
	out (c),a
	pop bc
	ld b,16
.wr	ld a,c
	or a
	ld d,0
	jr z,3F
	ld d,(hl)
	inc hl
	dec c
3:	push bc
	ld b,8
.wd	xor a
	rl d
	jr nc,4F
	ld a,$11
4:	out ($5B),a
	djnz .wd
	pop bc
	djnz .wr
	ld hl,op_p
	inc (hl)
	ret

; The decorations' patterns, made once at the start after the objects' (op_p on): for each
; width (3, 4, 5, 6, 8, 10 bytes) its bitmap as up to 3 x 2 sprites (16 dots: 4 bytes, the
; sprite at double width; 16 rows), deco_pic + 6 x width + 3 x row + column the pattern ($FF
; none); a dot 1 pixel: the bank's dot 0 (transparent: Layer 2's bank under it), black 1,
; the edge 2, the water 3 (DECO_BANK; its 1 black here, 2 and 3 by apply). The bitmap's first
; row the lowest (the first drawn)
deco_pics:
	nextreg $43,%00100000		; DECO_BANK's 1: black
	nextreg $40,DECO_BANK * 16 + 1
	nextreg $41,0
	ld hl,deco_pic
	ld b,6 * 11
1:	ld (hl),$FF
	inc hl
	djnz 1B
	ld hl,.widths
.w	ld a,(hl)
	or a
	ret z
	inc hl
	push hl
	call .one
	pop hl
	jr .w
.widths	db 3, 4, 5, 6, 8, 10, 0
.one	ld (dp_w),a
	ld e,a
	ld d,0
	ld hl,ROM_DECO_ROWS
	add hl,de
	ld a,(hl)
	ld (dp_rows),a
	ld hl,ROM_DECO_BITMAP
	add hl,de
	add hl,de
	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	ld (dp_bitmap),hl
	xor a				; the sprites: 16 rows down, 4 bytes across
	ld (dp_row),a
.rb	xor a
	ld (dp_col),a
.col	ld a,(dp_w)			; deco_pic + 6 x width + 3 x row + column
	ld b,a
	add a,a
	add a,b
	add a,a
	ld b,a
	ld a,(dp_row)			; (rows: 0, 16)
	rrca
	rrca
	rrca
	rrca
	ld c,a
	add a,a
	add a,c
	add a,b
	ld hl,dp_col
	add a,(hl)
	ld l,a
	ld h,0
	ld de,deco_pic
	add hl,de
	ld a,(op_p)
	ld (hl),a
	call .pattern
	ld hl,op_p
	inc (hl)
	ld hl,dp_col			; the next 4 bytes
	inc (hl)
	ld a,(hl)
	add a,a
	add a,a
	ld hl,dp_w
	cp (hl)
	jr c,.col
	ld a,(dp_row)			; the next 16 rows
	add a,16
	ld (dp_row),a
	ld hl,dp_rows
	cp (hl)
	jr c,.rb
	ret
; pattern op_p: rows dp_row on, bytes 4 x dp_col on
.pattern
	ld a,(op_p)			; pattern / 2, the half (bit 7)
	ld c,a
	srl a
	bit 0,c
	jr z,1F
	or $80
1:	ld bc,$303B
	out (c),a
	ld a,(dp_row)
	ld c,a				; C: the row
	ld b,16
.row	push bc
	ld a,(dp_rows)			; none past the last row
	sub c
	jr z,.blank
	jr c,.blank
	dec a				; the bitmap's row rows - 1 - row: its bytes from
	ld l,a				; bitmap + width x it + 4 x column
	ld h,0
	ld a,(dp_w)
	ld e,a
	ld d,h
	ld b,8
	ld a,l
	ld l,h
2:	add hl,hl
	rla
	jr nc,3F
	add hl,de
3:	djnz 2B
	ld de,(dp_bitmap)
	add hl,de
	ld a,(dp_col)
	add a,a
	add a,a
	ld e,a
	ld d,0
	add hl,de
	ld b,4
	ld a,(dp_w)			; C: its bytes left in the row
	sub e
	ld c,a
.byte	ld a,c
	or a
	jr z,4F
	dec c
	ld a,(hl)
	inc hl
	ld d,a
	call .dots
	call .dots
	djnz .byte
	jr .rowe
4:	xor a
	out ($5B),a
	out ($5B),a
	djnz 4B
	jr .rowe
.blank	xor a
	ld b,8
5:	out ($5B),a
	djnz 5B
.rowe	pop bc
	inc c
	djnz .row
	ret
; two dots of D (from the top bits) as a byte of two pixels (D on by 4 bits)
.dots	call .dot
	add a,a
	add a,a
	add a,a
	add a,a
	ld e,a
	call .dot
	or e
	out ($5B),a
	ret
.dot	xor a				; 0 and 1 swapped: the bank's transparent, black 1
	rl d
	rla
	rl d
	rla
	cp 2
	ret nc
	xor 1
	ret
