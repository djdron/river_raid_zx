; The objects' patterns, made once at the start (page 7, called by panel_init): every
; picture an object can have, whole, as 4-bit patterns from OBP_FIRST on, its colours in
; one of two sprite palette banks (OBJ_BANK_A: types 12 and 15, OBJ_BANK_B: the others;
; 15 and 14 colours, see NOTES.md); obj_pic by the kind, the type and the mirroring (the
; display's sprites: ds_obj). obj_lookup (here only) keeps each picture once, by the
; addresses of its top row's shape byte and colour ($B9xx, $B7xx).
;
; The pictures: for each type 7-15 (the objects placed: river_gen's .kind) the kinds it can
; have: its own, those ROM_NEXT_KIND animates it into (kinds below $0C), and an explosion's
; (kinds 2 and 3 and on, with the type's colours), each also mirrored (shape offset + 16);
; height[type] + 1 rows from the shape's address + height[type] down, as the DLI draws them
; (display); a pattern per 16 rows. 58 pictures, the same addresses once.

obj_pics:
	ld hl,obj_head			; no picture yet
	ld de,obj_head + 1
	ld bc,255
	ld (hl),0
	ldir
	xor a
	ld (obj_count),a
	ld (op_bankn),a
	ld (op_bankn + 1),a
	ld a,OBP_FIRST
	ld (op_p),a
	ld a,7
.type	ld (op_t),a
	ld hl,op_reach			; the kinds it can have
	ld b,16
.cr	ld (hl),0
	inc hl
	djnz .cr
	ld a,(op_t)
	call .mark
	ld a,2
	call .mark
	ld a,3
	call .mark
	ld c,16
.it	ld b,12				; (kinds $0C on are not animated)
	ld hl,op_reach
	ld de,ROM_NEXT_KIND
.ik	ld a,(hl)
	or a
	jr z,.in
	ld a,(de)
	push hl
	push de
	call .mark
	pop de
	pop hl
.in	inc hl
	inc de
	djnz .ik
	dec c
	jr nz,.it
	xor a
.kind	ld (op_k),a
	ld l,a
	ld h,0
	ld de,op_reach
	add hl,de
	ld a,(hl)
	or a
	jr z,.nk
	xor a				; as it is
	call .pic
	ld a,16				; mirrored
	call .pic
.nk	ld a,(op_k)
	inc a
	cp 16
	jr c,.kind
	ld a,(op_t)
	inc a
	cp 16
	jr c,.type
	ret

.mark	ld l,a				; kind A can be had
	ld h,0
	ld de,op_reach
	add hl,de
	ld (hl),1
	ret

; the picture of kind op_k + A (A: 0, or 16 mirrored), type op_t; into obj_pic (by the kind,
; the type and the mirroring: the display's sprites)
.pic	ld hl,op_k
	add a,(hl)
	ld (op_km),a
	ld l,a
	ld h,0
	ld de,ROM_SHAPE_OFFSET
	add hl,de
	ld c,(hl)			; C: the shape's offset
	ld a,(op_t)
	ld l,a
	ld h,0
	ld de,ROM_OBJECT_HEIGHT
	add hl,de
	ld b,(hl)			; B: the height
	ld a,c
	add a,b
	ld (op_s),a			; the top row's shape byte: $B900 + offset + height
	ld e,a
	ld a,(op_t)
	ld l,a
	ld h,0
	ld de,ROM_COLOURS_OFFSET
	add hl,de
	ld a,(hl)
	add a,b
	ld (op_c),a			; and its colour: $B700 + offset + height
	ld d,a
	ld a,b
	inc a
	ld (op_left),a			; height + 1 rows
	ld a,(op_s)
	ld e,a
	call obj_lookup			; (made already)
	or a
	jp nz,.table
	ld a,(op_t)			; its bank
	cp 12
	jr z,.ba
	cp 15
	jr z,.ba
	ld a,1
	jr .bs
.ba	xor a
.bs	ld (op_bank),a
	ld a,(obj_count)		; a new entry: its colour byte, pattern (+ bank in bit 7),
	cp OBJ_ENTRIES			; the next with the same shape byte
	ret nc
	ld c,a
	inc a
	ld (obj_count),a
	ld h,high obj_e
	ld l,c
	ld a,(op_c)
	ld (hl),a
	ld a,l
	add a,OBJ_ENTRIES
	ld l,a
	ld a,(op_bank)
	rrca
	ld b,a
	ld a,(op_p)
	or b
	ld (hl),a
	call .table
	ld a,l
	add a,OBJ_ENTRIES
	ld l,a
	ld a,(op_s)
	ld e,a
	ld d,high obj_head
	ld a,(de)
	ld (hl),a
	ld a,c
	inc a
	ld (de),a
	ld a,(op_s)			; its patterns, a row's dots each 2 pixels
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
	call .index			; A: the colour's place in the bank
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

; pattern A (its bank in bit 7) in obj_pic at the kind op_km, type op_t: page + mirrored,
; kind x 16 + type (AF, BC, HL kept)
.table	push af
	push bc
	push hl
	ld b,a
	ld a,(op_km)
	ld c,a
	and 15
	add a,a
	add a,a
	add a,a
	add a,a
	ld hl,op_t
	or (hl)
	ld l,a
	ld a,c
	and 16
	rrca
	rrca
	rrca
	rrca
	add a,high obj_pic
	ld h,a
	ld (hl),b
	pop hl
	pop bc
	pop af
	ret

; colour E in bank op_bank: its place (1-15), the palette entry set when new
.index	ld a,(op_bank)
	ld c,a
	add a,a
	add a,a
	add a,a
	add a,a
	add a,low op_bankc
	ld l,a
	ld a,high op_bankc
	adc a,0
	ld h,a				; HL: the bank's colours (from place 1)
	push hl
	ld a,c
	add a,low op_bankn
	ld l,a
	ld a,high op_bankn
	adc a,0
	ld h,a
	ld b,(hl)			; B: how many
	ex (sp),hl
	ld c,1
	ld a,b
	or a
	jr z,.new
.find	inc hl
	ld a,(hl)
	cp e
	jr z,.found
	inc c
	djnz .find
	inc hl
	jr .add
.new	inc hl
.add	ld a,c				; (more than 15: the last; NOTES.md, never)
	cp 16
	jr c,4F
	pop hl
	ld a,15
	ret
4:	ld (hl),e
	pop hl
	inc (hl)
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
.found	pop hl
	ld a,c
	ret

; The other players' and missiles' patterns, made at the start: the plane's, the tank's and
; the shell's frames (their shape pointers' tables, as prepare copies them into player-
; missile memory: row i of the frame at its line + i), the bullet (missile 2's 8 rows: a
; dot) and the helicopter's missile (missile 0's row: 4 dots); 4-bit patterns from 0, a dot
; 2 pixels of value 1 (their bank: SHELL_, TANK_, PLANE_OFFSET). pl_plane, pl_tank,
; pl_shell: each frame's pattern, $FF for an empty one.
pl_pics:
	xor a
	ld (op_p),a
	ld hl,ROM_PLANE_SHAPE
	ld de,pl_plane
	ld bc,10 << 8 | 14
	call .table
	ld hl,ROM_TANK_SHAPE
	ld de,pl_tank
	ld bc,8 << 8 | 11
	call .table
	ld hl,ROM_SHELL_SHAPE
	ld de,pl_shell
	ld bc,7 << 8 | 16
	call .table
	ld hl,op_buf			; the bullet: 8 rows of a dot (missile 2's bit 5)
	ld b,8
1:	ld (hl),$80
	inc hl
	djnz 1B
	ld a,(op_p)
	ld (pl_bullet),a
	ld hl,op_buf
	ld c,8
	call .write
	ld a,$F0			; the helicopter's missile: a row of 4 dots (missile 0's
	ld (op_buf),a			; 2 bits, 2 clocks each)
	ld a,(op_p)
	ld (pl_missile),a
	ld hl,op_buf
	ld c,1
	jp .write

; B frames, their shapes' pointers at HL, C rows each, the patterns into DE
.table	ld (op_tab),hl
	ld (op_out),de
	ld a,c
	ld (op_rows),a
	xor a
.frame	ld (op_k),a
	push bc
	ld l,a				; this frame's pointer
	ld h,0
	add hl,hl
	ld de,(op_tab)
	add hl,de
	ld e,(hl)
	inc hl
	ld d,(hl)
	ld b,a				; the same as an earlier frame's: its pattern
	ld hl,(op_tab)
	or a
	jr z,.blank_q
.same	ld a,(hl)
	inc hl
	cp e
	jr nz,.diff
	ld a,(hl)
	cp d
	jr nz,.diff
	ld a,(op_k)			; (frame j = op_k - B)
	sub b
	ld l,a
	ld h,0
	push de
	ld de,(op_out)
	add hl,de
	pop de
	ld a,(hl)
	jr .put
.diff	inc hl
	djnz .same
.blank_q
	ld a,(op_rows)			; empty: none
	ld b,a
	push de
.bq	ld a,(de)
	inc de
	or a
	jr nz,.full
	djnz .bq
	pop de
	ld a,$FF
	jr .put
.full	pop hl				; (the rows)
	ld a,(op_rows)
	ld c,a
	ld a,(op_p)
	push af
	call .write
	pop af
.put	ld hl,(op_out)
	ld e,a
	ld a,(op_k)
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld (hl),e
	pop bc
	ld a,(op_k)
	inc a
	djnz .frame
	ret

; pattern op_p (and on): C rows from HL, the rest empty, a set bit 2 pixels of value 1
.write	ld a,(op_p)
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

; The picture whose top row's shape byte is at $B900 + E, its colour at $B700 + D: A the
; pattern (4-bit) + its bank in bit 7, 0 none (obj_pics: each picture once)
obj_lookup:
	ld h,high obj_head
	ld l,e
	ld a,(hl)
.l	or a
	ret z
	dec a
	ld l,a
	ld h,high obj_e
	ld a,(hl)
	cp d
	jr z,.f
	ld a,l
	add a,2 * OBJ_ENTRIES
	ld l,a
	ld a,(hl)
	jr .l
.f	ld a,l
	add a,OBJ_ENTRIES
	ld l,a
	ld a,(hl)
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
