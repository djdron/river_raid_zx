; The start's work that is needed only then, in a page of its own (INIT_PAGE) at $0000 while
; it runs (river_raid.asm: start): the sprites' pictures, the cartridge from the SD card
; (load_rom.asm, SPG builds), the General Sound's program.

; ------------------------------------------------------------------------------------------
; The sprites' pictures, made at the start: the objects' (obj_pics) and the players' (pl_pics),
; into SGPAGE's dots through window 1 (WORK_PAGE back after)

; A place for a picture of BC dots across, A rows (a multiple of 8): its first dot's x
; (gfx_x) and line (gfx_y, 9 bits); the next on the same lines while they hold it
gfx_alloc:
	push af
	ld hl,(gfx_cx)			; past the line's end: on the next lines
	add hl,bc
	ld de,513
	or a
	sbc hl,de
	jr c,1F
	ld hl,(gfx_cy)
	ld a,(gfx_rh)
	ld e,a
	ld d,0
	add hl,de
	ld (gfx_cy),hl
	xor a
	ld (gfx_rh),a
	ld hl,0
	ld (gfx_cx),hl
1:	ld hl,(gfx_cx)
	ld (gfx_x),hl
	add hl,bc
	ld (gfx_cx),hl
	ld hl,(gfx_cy)
	ld (gfx_y),hl
	pop af
	ld hl,gfx_rh
	cp (hl)
	ret c
	ld (hl),a
	ret

; The tile number of dot gfx_x + HL, line gfx_y: (line / 8) x 64 + x / 8 into DE
gfx_tile:
	ld de,(gfx_x)
	add hl,de
	srl h				; x / 8: 0-63
	rr l
	srl l
	srl l
	push hl
	ld hl,(gfx_y)			; line / 8 x 64 = (line & $1F8) x 8
	ld a,l
	and $F8
	ld l,a
	add hl,hl
	add hl,hl
	add hl,hl
	pop de
	ld a,l
	or e
	ld e,a
	ld d,h
	ret

; Row C (from gfx_y) of a picture: byte D's dots (bit 7 first), colour E (0-15), at the three
; widths from gfx_x (16, then 32, then 64 dots: 2, 4, 8 dots a bit), or only the first (B 1)
gfx_row:
	ld a,b
	ld (gfx_once),a
	ld hl,(gfx_y)			; the line: page SGPAGE + line / 64, $4000 + (line & 63) x 256
	ld b,0
	add hl,bc
	ld a,l
	and 63
	add a,$40
	ld c,a
	add hl,hl
	add hl,hl
	ld a,h
	add a,SGPAGE
	push bc
	ld bc,PAGE1
	out (c),a
	pop bc
	ld h,c
	ld a,(gfx_x)			; + x / 2
	ld l,a
	ld a,(gfx_x + 1)
	rra
	rr l
	ld a,e				; the colour in both dots of a byte
	add a,a
	add a,a
	add a,a
	add a,a
	or e
	ld e,a
	ld c,1				; 1, 2, 4 bytes a bit
.width	push de
	ld b,8
.bit	xor a
	rl d
	jr nc,1F
	ld a,e
1:	push bc
	ld b,c
2:	ld (hl),a
	inc l
	djnz 2B
	pop bc
	djnz .bit
	pop de
	ld a,(gfx_once)			; (1: once)
	dec a
	ret z
	ld a,c
	add a,a
	ld c,a
	cp 8
	jr c,.width
	ret

	include "pics.asm"		; (obj_pics, op_index, pl_frames, obj_lookup)

; (pics.asm's) the objects' first picture: 1 (0 none, obj_lookup), the place's cursor at 0
op_start:
	xor a
	ld (gfx_rh),a
	inc a
	ld (op_p),a
	ld hl,0
	ld (gfx_cx),hl
	ld (gfx_cy),hl
	ret

; (pics.asm's) a new object's picture op_p: its place, 112 dots across (16 + 32 + 64), its
; op_left rows from op_s, op_c down
op_draw:
	ld a,(op_left)			; its place: 112 dots across (16 + 32 + 64), its rows
	add a,7				; rounded up to 8
	and $F8
	push af
	ld bc,112
	call gfx_alloc
	pop af
	call pic_set			; (its tiles at the three widths)
	ld a,(op_s)			; its rows, the top first
	ld l,a
	ld h,high ROM_SHAPES
	ld (op_sp),hl
	ld a,(op_c)
	ld l,a
	ld h,high ROM_COLOURS
	ld (op_cp),hl
	ld c,0
.row	ld a,(op_left)
	or a
	ret z
	dec a
	ld (op_left),a
	push bc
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
	jr z,.rowe
	ld d,a
	push de
	call op_index			; A: the colour's place in the palette
	pop de
	ld e,a
	pop bc
	push bc
	ld b,0
	call gfx_row
.rowe	pop bc
	inc c
	jr .row

; (pics.asm's op_index) colour E's place C in palette op_bank, new: its CRAM word (group
; OBJ_PAL_A or B, entry C); A: C
op_pal:
	ld a,(op_bank)
	add a,OBJ_PAL_A
	ld b,c
	call cram_set
	ld a,b
	ret

; Picture op_p: at gfx_x, gfx_y, A rows (a multiple of 8): its tiles at 16, 32 and 64 dots
; across (at gfx_x, + 16, + 48) and its YS; op_p on
pic_set:
	rrca				; YS: rows / 8 - 1 at bits 3-1
	rrca
	sub 2
	and $0E
	ld b,high pic_h
	ld hl,op_p
	ld c,(hl)
	inc (hl)
	ld (bc),a
	push bc
	ld hl,0
	call gfx_tile
	pop bc
	ld b,high pic_tn16_lo
	call .put
	push bc
	ld hl,16
	call gfx_tile
	pop bc
	ld b,high pic_tn32_lo
	call .put
	push bc
	ld hl,48
	call gfx_tile
	pop bc
	ld b,high pic_tn64_lo
.put	ld a,e
	ld (bc),a
	inc b
	ld a,d
	ld (bc),a
	ret

; The other players' and missiles' pictures (pics.asm's pl_frames), WORK_PAGE back after
pl_pics:
	call pl_frames			; (pics.asm)
	ld bc,PAGE1
	ld a,WORK_PAGE
	out (c),a
	ret

; (pics.asm's pl_write) picture op_p (and on): C rows from HL, 16 dots across, its rows
; rounded up to 8
pl_write:
	push bc
	push hl
	ld a,c
	add a,7
	and $F8
	push af
	ld bc,16
	call gfx_alloc
	pop af
	call pic_set
	pop hl
	pop bc
	ld b,c
	ld c,0
.wr	push bc
	push hl
	ld d,(hl)
	ld e,1
	ld b,1
	call gfx_row
	pop hl
	pop bc
	inc hl
	inc c
	djnz .wr
	ret

; The decorations' pictures (sprites.asm: deco_add): for each width drawn (3, 4, 5, 6, 8,
; 10 bytes; 8 dots a byte) its rows (ROM_DECO_ROWS + width of them, from the bitmap at
; ROM_DECO_BITMAP's pointer for it, the first the lowest on the screen) from the top, 64 dots a
; picture at most (10: 64 and 16); a dot of the bank none (the bank under it), of the
; background colour 1 (black), the edge's 2, the water's 3 (DECO_PAL); deco_pic: by the width
; its picture, + 16 its second (0 none)
deco_pics:
	ld hl,.widths
.w	ld a,(hl)
	or a
	jr z,.done
	inc hl
	push hl
	call .one
	pop hl
	jr .w
.done	ld bc,PAGE1
	ld a,WORK_PAGE
	out (c),a
	ret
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
	xor a				; the first: up to 8 bytes
	ld (dp_first),a
	ld a,(dp_w)
	cp 9
	jr c,1F
	ld a,8
1:	ld (dp_n),a
	call .piece
	ld b,0
	call .store
	ld a,(dp_w)			; the rest
	sub 8
	ret c
	ret z
	ld (dp_n),a
	ld a,8
	ld (dp_first),a
	call .piece
	ld b,16
.store	ld a,(dp_w)			; deco_pic + width + B: the picture just made
	add a,b
	add a,low deco_pic
	ld l,a
	ld h,high deco_pic
	ld a,(op_p)
	dec a
	ld (hl),a
	ret
; a picture of dp_n bytes from byte dp_first of each row
.piece	ld a,(dp_n)
	add a,a
	add a,a
	add a,a
	ld c,a
	ld b,0
	ld a,(dp_rows)			; (its lines: a multiple of 8)
	add a,7
	and $F8
	push af
	call gfx_alloc
	pop af
	call pic_set
	xor a
	ld (dp_row),a
.row	ld a,(dp_rows)			; picture row r: the bitmap's row rows - 1 - r
	ld hl,dp_row
	sub (hl)
	dec a
	ld b,a
	ld hl,(dp_bitmap)
	ld a,(dp_first)
	ld e,a
	ld d,0
	add hl,de
	ld a,(dp_w)
	ld e,a
	inc b
	jr 2F
1:	add hl,de
2:	djnz 1B
	push hl
	ld a,(dp_row)			; its line: page SGPAGE + line / 64, $4000 + (line & 63)
	ld e,a				; x 256 + x / 2
	ld d,0
	ld hl,(gfx_y)
	add hl,de
	ld a,l
	and 63
	add a,$40
	ld d,a
	add hl,hl
	add hl,hl
	ld a,h
	add a,SGPAGE
	ld bc,PAGE1
	out (c),a
	ld a,(gfx_x + 1)
	rra
	ld a,(gfx_x)
	rra
	ld e,a
	pop hl
	ld a,(dp_n)
	ld b,a
.byte	ld c,(hl)			; 4 dots of 2 bits: each a byte (both nibbles)
	inc hl
	push hl
	push bc
	ld b,4
.dot	ld a,c
	rlca
	rlca
	ld c,a
	and 3
	add a,low .map
	ld l,a
	ld h,high .map
	ld a,(hl)
	ld (de),a
	inc e
	djnz .dot
	pop bc
	pop hl
	djnz .byte
	ld hl,dp_row
	inc (hl)
	ld a,(dp_rows)
	cp (hl)
	jr nz,.row
	ret
.map	db $11, $00, $22, $33		; background, bank, edge, water
	assert high .map == high (.map + 3)

; The panel's sprites' pictures: the needle (missile 1: 2 colour clocks, 10 rows), the logo's
; player 3 (quadruple width, data $FC: 48 dots) and player 2 (data $FF, a clock further left
; each row: 7 rows of 16 dots in 28)
panel_pics:
	ld a,16
	ld bc,16
	call gfx_alloc
	ld a,16
	call pic_set
	ld a,(op_p)
	dec a
	ld (pp_needle),a
	ld c,0
.nr	push bc
	ld de,$C001
	ld b,1
	call gfx_row
	pop bc
	inc c
	ld a,c
	cp 10
	jr c,.nr
	ld a,8				; player 3: its 64-dot picture
	ld bc,112
	call gfx_alloc
	ld a,8
	call pic_set
	ld a,(op_p)
	dec a
	ld (pp_logo3),a
	ld c,0
.l3	push bc
	ld a,c
	inc a
	ld e,a
	ld d,$FC
	ld b,0
	call gfx_row
	pop bc
	inc c
	ld a,c
	cp 7
	jr c,.l3
	ld a,8				; player 2: 32 dots, two 16-dot halves
	ld bc,32
	call gfx_alloc
	ld a,8
	call pic_set
	ld a,(op_p)
	dec a
	ld (pp_logo2),a
	ld c,0
.l2	push bc
	ld a,6				; row k: $FF00 >> (6 - k)
	sub c
	ld b,a
	ld hl,$FF00
	inc b
	jr 2F
1:	srl h
	rr l
2:	djnz 1B
	ld a,c
	inc a
	ld e,a
	push hl
	push de
	ld d,h
	ld b,1
	call gfx_row
	pop de
	pop hl
	pop bc
	push bc
	ld d,l
	ld hl,(gfx_x)
	push hl
	ld bc,16
	add hl,bc
	ld (gfx_x),hl
	pop hl
	pop bc
	push bc
	push hl
	ld b,1
	call gfx_row
	pop hl
	ld (gfx_x),hl
	pop bc
	inc c
	ld a,c
	cp 7
	jr c,.l2
	ld bc,PAGE1
	ld a,WORK_PAGE
	out (c),a
	ret
