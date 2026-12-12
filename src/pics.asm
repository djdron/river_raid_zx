; The objects' and the other players' pictures from the ROM's shapes, made once at the start:
; what the Next (next/obj_pics.asm: 4-bit patterns) and TS-Conf (tsconf/sprite_pics.asm: tiles
; in SGPAGE) make the same way. The port's: op_start (op_p, the first picture's number), op_draw
; (a new picture's rows), op_pal (a new colour's palette entry), pl_write (a player's picture)
;
; The objects' pictures: for each type 7-15 (the objects placed: river_gen's .kind) the kinds
; it can have: its own, those ROM_NEXT_KIND animates it into (kinds below $0C), and an
; explosion's (kinds 2 and 3 and on, with the type's colours), each also mirrored (shape
; offset + 16); height[type] + 1 rows from the shape's address + height[type] down, as the
; DLI draws them (display). Each picture once (by its addresses: obj_lookup).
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
	call op_start			; (the port's: op_p, its pictures' first)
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

; picture A (its palette or bank in bit 7) in obj_pic at the kind op_km, type op_t: page + mirrored,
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
	ld a,(op_t)			; its palette (bank)
	cp 12
	jr z,.ba
	cp 15
	jr z,.ba
	ld a,1
	jr .bs
.ba	xor a
.bs	ld (op_bank),a
	ld a,(obj_count)		; a new entry: its colour byte, picture (+ palette in bit
	cp OBJ_ENTRIES			; 7), the next with the same shape byte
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
	ld a,(op_s)			; its rows from the top (op_row)
	ld l,a
	ld h,high ROM_SHAPES
	ld (op_sp),hl
	ld a,(op_c)
	ld l,a
	ld h,high ROM_COLOURS
	ld (op_cp),hl
	jp op_draw			; (the port's: its op_left rows from op_s, op_c down)

; A new picture's next row (op_draw's; op_left: the port counts them): E its colour, A its
; shape (Z: none, a blank row)
op_row:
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
	ret

; Colour E in palette (bank) op_bank: its place (1-15) in A, the port's entry set when new
; (op_pal: C the place, E the colour; A C back)
op_index:	ld a,(op_bank)
	ld c,a
	add a,a
	add a,a
	add a,a
	add a,a
	add a,low op_bankc
	ld l,a
	ld a,high op_bankc
	adc a,0
	ld h,a				; HL: the palette's colours (from place 1)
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
.add	ld a,c				; (more than 15: the last; never)
	cp 16
	jr c,4F
	pop hl
	ld a,15
	ret
4:	ld (hl),e
	pop hl
	inc (hl)
	jp op_pal
.found	pop hl
	ld a,c
	ret

; The other players' and missiles' pictures, made at the start: the plane's, the tank's and
; the shell's frames (their shape pointers' tables, as prepare copies them into player-
; missile memory: row i of the frame at its line + i), the bullet (missile 2's 8 rows: a
; dot) and the helicopter's missile (missile 0's row: 4 dots); 16 dots across, a dot 2 of
; colour 1. pl_plane, pl_tank, pl_shell: each frame's picture, $FF for an empty one (pl_write:
; the port's, C rows from HL into picture op_p, op_p on).
pl_frames:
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
	call pl_write
	ld a,$F0			; the helicopter's missile: a row of 4 dots (missile 0's
	ld (op_buf),a			; 2 bits, 2 clocks each)
	ld a,(op_p)
	ld (pl_missile),a
	ld hl,op_buf
	ld c,1
	jp pl_write

; B frames, their shapes' pointers at HL, C rows each, the pictures into DE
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
	ld b,a				; the same as an earlier frame's: its picture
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
	call pl_write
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

; The picture whose top row's shape byte is at $B900 + E, its colour at $B700 + D: A the
; picture + its palette or bank in bit 7, 0 none (obj_pics: each picture once)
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

; deco_pics' widths (3, 4, 5, 6, 8, 10 bytes): for each its width (dp_w), rows (dp_rows,
; ROM_DECO_ROWS + width) and bitmap (dp_bitmap, ROM_DECO_BITMAP's pointer), then the port's
; dp_one
dp_widths:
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
	jp dp_one
