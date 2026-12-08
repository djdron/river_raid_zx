; The start's code (river_raid.asm's code_end before it: free once it has run): the screen,
; the sprites' pictures made wide and moved (render.asm), spr_draw put in place

; Screen A: the bitmap clear (its attributes black until the first picture: pic_draw)
screens_init:
	ld hl,$4000			; (its attributes black until the first picture)
.bitmap	ld d,h
	ld e,l
	inc de
	ld bc,6144 - 1
	ld (hl),0
	ldir
	ret
shapes_make:
	BANK SPR_BANK
	ld hl,S1_EVEN			; the tables: a byte's dots by the widths' list
	ld de,st_even
	call .table2
	ld hl,S1_ODD
	ld de,st_odd
	call .table2
	ld l,0
1:	ld h,high D3
	push hl
	ld c,l
	ld hl,st_three
	call stretch
	pop hl
	ld (hl),b
	inc h
	ld (hl),d
	inc h
	ld (hl),e
	inc l
	jr nz,1B
	ld hl,sm_map1			; the objects': their rows' maps unused, then marked, then
	ld (hl),$FF			; their places
	ld de,sm_map1 + 1
	ld bc,3 * 256 - 1
	ldir
	ld hl,sm_types
1:	ld a,(hl)			; each type: its kinds (2 by the animation for 8-11), the
	cp $FF				; explosions', its rows (by the type, + 1)
	jr z,.marked
	ld c,a
	inc hl
	ld b,(hl)
	inc hl
	push hl
	ld e,1
	ld a,c
	add a,low ROM_OBJECT_HEIGHT
	ld l,a
	ld h,high ROM_OBJECT_HEIGHT
	ld d,(hl)
	inc d				; (display_simple's: its first row's from 0 to the height)
	ld a,c
	call .kind
	ld a,c
	sub 8
	cp 4
	jr nc,2F
	ld a,c
	xor 1
	call .kind
2:	ld a,2
3:	push af
	call .kind
	pop af
	inc a
	cp 7
	jr c,3B
	pop hl
	jr 1B
	assert high ROM_OBJECT_HEIGHT == high ROM_SHAPE_OFFSET
.marked	ld hl,sm_map1			; their places: the marked ones one after another by r
	ld bc,.s1
	call .map
	ld hl,sm_map2
	ld bc,.s2
	call .map
	ld hl,sm_map4
	ld bc,.s4
	call .map
	BANK PL_BANK			; the players'
	call pl_make
	ld bc,$C0 | high D3 << 8	; the missile: missile 0's 2 bits, double
	ld hl,sm_buf
	call .d3
	ld hl,pl_missile
	ld de,4
	ld a,4
	call .moved
	ld a,(S1_EVEN + $80)		; the bullet's row (missile 2's bit 5) moved right 0-7 dots
	ld (sm_buf + 4),a		; (bl_tab), even then odd
	ld a,(S1_EVEN + $180)
	ld (sm_buf + 5),a
	ld a,(S1_ODD + $80)
	ld (sm_buf + 6),a
	ld a,(S1_ODD + $180)
	ld (sm_buf + 7),a
	ld de,bl_tab
	ld hl,sm_buf + 4
	call .bl8
	ld hl,sm_buf + 6
	call .bl8
	BANK GAME_BANK
	ret
; the row at HL (2 bytes) moved right 0-7 dots (3 bytes each) into DE on
.bl8	xor a
1:	push af
	push hl
	ld b,(hl)
	inc hl
	ld c,(hl)
	ld l,0
	or a
	jr z,3F
2:	srl b
	rr c
	rr l
	dec a
	jr nz,2B
3:	ld a,b
	ld (de),a
	inc de
	ld a,c
	ld (de),a
	inc de
	ld a,l
	ld (de),a
	inc de
	pop hl
	pop af
	inc a
	cp 8
	jr nz,1B
	ret
; kind A's rows (both ways: its shape's offset, + 16) of map B marked E, D of them
.kind	push bc
	push af
	call .mark
	pop af
	add a,16
	call .mark
	pop bc
	ret
.mark	add a,low ROM_SHAPE_OFFSET
	ld l,a
	ld h,high ROM_SHAPE_OFFSET
	ld a,(hl)			; (its first row: i, r = 255 - i)
	ld c,d
1:	push af
	cpl
	ld l,a
	ld h,b
	ld (hl),e
	pop af
	inc a
	dec c
	jr nz,1B
	ret
; map HL's marked rows: the j-th (sm_j from 0) each, made by BC (row r: L, its byte C, j A)
.map	ld (.mk + 1),bc
	xor a
	ld (sm_j),a
1:	ld a,(hl)
	cp $FF
	jr z,2F
	ld a,(sm_j)
	ld (hl),a
	inc a
	ld (sm_j),a
	dec a
	push hl
	ld e,a
	ld a,l				; C: row r's byte (255 - r)
	cpl
	ld l,a
	ld h,high SHAPES_FROM
	ld c,(hl)
	ld a,e
.mk	call 0
	pop hl
2:	inc l
	jr nz,1B
	ret
	assert low SHAPES_FROM == 0
; single j: o1 + 3 j, both parities
.s1	cp O1_N
	ret nc
	ld l,a
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	ld de,o1
	add hl,de
	ld de,O1_N * 3
; byte C's 12 dots moved right 0-7 dots into HL (block 0), each DE on; then the odd clock's
; (block 8)
.single	ld b,high S1_EVEN
	call .buf2
	ld a,3
	call .moved
	ld b,high S1_ODD
	call .buf2
	ld a,3
	jp .moved
; double j: o2 + 4 j
.s2	cp O2_N
	ret nc
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	ld de,o2
	add hl,de
	push hl
	ld hl,sm_buf
	ld b,high D3
	call .d3
	pop hl
	ld de,O2_N * 4
	ld a,4
	jp .moved
; quadruple j: o4 + 7 j (ov_exp2's two bytes, D3's of each)
.s4	cp O4_N
	ret nc
	ld l,a
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	add hl,hl
	add hl,de
	ld de,o4
	add hl,de
	push hl
	ld l,c
	ld h,high ov_exp2
	ld c,(hl)
	inc h
	ld e,(hl)
	push de
	ld hl,sm_buf
	ld b,high D3
	call .d3
	pop de
	ld c,e
	call .d3
	pop hl
	ld de,O4_N * 7
	ld a,7
	jp .moved
; byte C's 3 bytes (D3's: B its first page) into HL on, then 0 (HL at it)
.d3	ld a,(bc)
	ld (hl),a
	inc hl
	inc b
	ld a,(bc)
	ld (hl),a
	inc hl
	inc b
	ld a,(bc)
	ld (hl),a
	inc hl
	ld (hl),0
	ld b,high D3
	ret
; sm_buf: byte C's 12 dots (page B's, the next's), 0 (HL, C kept)
.buf2	push hl
	ld l,c
	ld h,b
	ld a,(hl)
	ld (sm_buf),a
	inc h
	ld a,(hl)
	ld (sm_buf + 1),a
	xor a
	ld (sm_buf + 2),a
	pop hl
	ret
; sm_buf's A bytes into HL, then 7 times a dot more moved right, each DE on (HL past them;
; C, DE kept)
.moved	ld (sm_k),a
	ld b,8
1:	push bc
	push hl
	push de
	ex de,hl
	ld hl,sm_buf
	ld a,(sm_k)
	ld c,a
	ld b,0
	ldir
	ld hl,sm_buf
	ld a,(sm_k)
	ld b,a
	or a
2:	rr (hl)
	inc hl
	djnz 2B
	pop de
	pop hl
	add hl,de
	pop bc
	djnz 1B
	ret
; the 2 pages from HL: each byte's dots by the widths from DE
.table2	ld (st_w),de
1:	push hl
	ld c,l
	ld hl,(st_w)
	call stretch
	pop hl
	ld (hl),b
	inc h
	ld (hl),d
	dec h
	inc l
	jr nz,1B
	ret

; C's 8 dots (bit 7 first), dot i as wide as byte i from HL says (24 in all at most), into B,
; D, E (bit 7 of B the first; the rest clear). A, C, HL spent
stretch:
	xor a
	ld b,a
	ld d,a
	ld e,a
	ld a,24
	ld (st_left),a
	scf				; (C's bit 0: past the last dot, C 0)
	rl c
.dot	sbc a,a				; (the dot in the carry)
	ld (st_dot),a
	ld a,(st_left)
	sub (hl)
	ld (st_left),a
	ld a,(hl)
	inc hl
.px	push af
	ld a,(st_dot)
	rla
	rl e
	rl d
	rl b
	pop af
	dec a
	jr nz,.px
	sla c
	jr nz,.dot
	ld a,(st_left)			; to the first's bit 7
	or a
	ret z
1:	sla e
	rl d
	rl b
	dec a
	jr nz,1B
	ret
; the objects' types: its map
sm_types:	db 7, high sm_map1	; jets (by XOR)
		db 8, high sm_map1	; helicopters
		db 10, high sm_map1	; (those that fire)
		db 12, high sm_map1	; balloons
		db 15, high sm_map1	; fuel
		db 13, high sm_map2	; ships
		db 14, high sm_map4	; bridges
		db $FF
sm_j:		ds 1
sm_k:		ds 1
sm_buf:		ds 8
; the widths: a single-size's by its first clock's parity, a double-size's
st_even:	db 2, 1, 2, 1, 2, 1, 2, 1
st_odd:		db 1, 2, 1, 2, 1, 2, 1, 2
st_three:	db 3, 3, 3, 3, 3, 3, 3, 3

; The players' frames (plane 0-9, tank 10-17, shell 18-24; the cartridge's by their shape
; pointers): their rows from the first not empty to the last made moved into pl (PL_BANK in),
; one after another from k = 0 (shapes_make's .single); in pl_trim (river_raid.asm) the first's
; k, the empty rows above it, the rows (none: 0)
pl_make:
	ld ix,pl_trim
	xor a
	ld (sm_j),a
	ld hl,ROM_PLANE_SHAPE
	ld bc,10 << 8 | 14
	call .frames
	ld hl,ROM_TANK_SHAPE
	ld bc,8 << 8 | 11
	call .frames
	ld hl,ROM_SHELL_SHAPE
	ld bc,7 << 8 | 16
; B frames of C rows, their shapes' pointers at HL
.frames	push bc
	push hl
	ld a,(hl)			; HL: its rows
	inc hl
	ld h,(hl)
	ld l,a
	ld b,0				; B: the empty ones above
1:	ld a,b
	cp c
	jr z,2F
	call .at
	jr nz,2F
	inc b
	jr 1B
2:	ld d,c				; D: past the last not empty
3:	ld a,d
	cp b
	jr z,4F
	dec a
	call .at
	jr nz,4F
	dec d
	jr 3B
4:	ld a,(sm_j)
	ld (ix + 0),a
	ld (ix + 2),b
	ld a,d
	sub b
	ld (ix + 3),a
	inc ix
	inc ix
	inc ix
	inc ix
	jr z,6F
	ld e,a				; its rows: E of them from B
	ld a,b
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
5:	push hl
	push de
	ld c,(hl)
	ld a,(sm_j)			; pl + 3 k, k on
	inc a
	ld (sm_j),a
	dec a
	ld l,a
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	ld de,pl
	add hl,de
	ld de,PL_N * 3
	call shapes_make.single
	pop de
	pop hl
	inc hl
	dec e
	jr nz,5B
6:	pop hl
	inc hl
	inc hl
	pop bc
	djnz .frames
	ret
; NZ: row A from HL not empty (HL kept)
.at	push hl
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld a,(hl)
	pop hl
	or a
	ret

; pic_draw's blocks (render.asm: pp_rows), rows 1-159
pp_make:
	ld hl,pp_rows
	ld c,1
1:	ld b,c				; (row_addr: DE its first byte in screen A)
	call row_addr
	ld (hl),$31			; LD SP,nn: its end
	inc hl
	ld a,e
	add a,ROW_BYTES
	ld (hl),a
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$FD			; LD IY,nn: the next block, or pp_end
	inc hl
	ld (hl),$21
	inc hl
	ld a,c
	inc a
	cp RIVER_LINES
	ld de,pp_end
	jr z,2F
	ld d,h
	ld e,l
	inc de
	inc de
	inc de
2:	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$E9			; JP (HL)
	inc hl
	inc c
	ld a,c
	cp RIVER_LINES
	jr c,1B
	ret

; rl_run's masks (river_raid.asm: rl_mask, rl_mask2) and dots (render.asm: rl_dots: clock k
; RL_CLOCK0 + k's k + (k + 1) / 2, k 0-160)
rl_masks:
	ld hl,rl_dots
1:	ld a,l
	sub RL_CLOCK0
	jr nc,2F
	xor a
2:	cp 161
	jr c,2F
	ld a,160
2:	ld c,a
	inc a
	srl a
	add a,c
	ld (hl),a
	inc l
	jr nz,1B
	ld hl,rl_mask
	ld a,$FF
1:	ld (hl),a
	inc l
	srl a
	jr nz,1B
	ld de,rl_mask2
	ld hl,rl_mask
	ld b,8
1:	ld c,(hl)
	push hl
	ld hl,rl_mask
	push bc
	ld b,8
2:	ld a,(hl)
	xor c
	ld (de),a
	inc e
	inc l
	djnz 2B
	pop bc
	pop hl
	inc l
	djnz 1B
	ret

; The panel's characters (pn_init's pn_font, bank 0) made wide into pn_wfont (PL_BANK): each
; row's 8 dots 12 (S1_EVEN's), through D3's place (render.asm: the start's, done with)
pn_widen:
	ld hl,pn_font
	ld de,D3
	ld bc,64 * 8
	ldir
	BANK PL_BANK
	ld hl,D3
	ld bc,pn_wfont
1:	ld e,(hl)
	ld d,high S1_EVEN
	ld a,(de)
	ld (bc),a
	inc bc
	inc d
	ld a,(de)
	ld (bc),a
	inc bc
	inc hl
	ld a,l
	or a
	jr nz,1B
	ld a,h
	cp high (D3 + 64 * 8)
	jr nz,1B
	BANK GAME_BANK
	ret
	assert low D3 == 0 && (64 * 8) % 256 == 0

; spr_draw into SPR_DRAW_AT (past the start's tables: after shapes_make)
spr_install:
	ld hl,spr_image
	ld de,spr_draw
	ld bc,spr_draw_end - spr_draw
	ldir
	ret

spr_image:
	disp SPR_DRAW_AT
; (spr_draw's) HL a line down on the screen, then the next row (lbl) while there are (IYL)
	macro SD_ROW lbl
	inc h				; (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,1F
2:	dec iyl
	jp nz,lbl
	jp .entry
1:	ld a,l
	add a,32
	ld l,a
	jr c,2B
	ld a,h
	sub 8
	ld h,a
	jr 2B
	endm
; (spr_draw's) a byte from BC by op into the screen (HL)
	macro SD_PUT op
	ld a,(bc)
	inc bc
	op (hl)
	ld (hl),a
	endm
	macro SD_MASK
	pop de
	ld a,(hl)
	and e
	or d
	ld (hl),a
	endm
; Each entry that is on (by their rows: sd_order) into the screen by OR (SE_W 1: a single one
; by XOR: white on black), the screen's addresses' high bytes + A ($80: B): its rows' bytes
; one after another (3, 4, 7 a row, made moved), each with its bank in (an object's: SPR_BANK, its place by its map; a player's:
; PL_BANK). IX, IY spent
spr_draw:
	ld hl,sd_order
	ld (sd_next),hl
.entry	ld hl,(sd_next)			; the next by its rows (sd_order: render.asm's pic_sort)
	ld a,(hl)
	inc l
	ld (sd_next),hl
	cp $FF
	ret z
	ld l,a
	ld h,high spr_tab
.on	ld a,(hl)			; SE_ROW
	ld b,a				; E: its byte, its row's (010y7y6 0y2y1y0, y5y4y3 + the
	and $38				; column) low byte
	add a,a
	add a,a
	inc l
	ld c,(hl)			; SE_ROWS
	ld iyl,c
	inc l
	add a,(hl)			; SE_COL
	ld e,a
	ld a,b				; D: its high byte (screen A's $40 in)
	and $C0
	rrca
	rrca
	rrca
	ld d,a
	ld a,b
	and 7
	or d
	or $40
	ld d,a
	inc l
	ld a,(hl)			; SE_LO, SE_HI
	ld ixl,a
	inc l
	ld a,(hl)
	ld ixh,a
	inc l
	ld a,(hl)			; SE_W
	ld (sd_w),a
	inc l
	ld c,(hl)			; SE_PTR
	inc l
	ld b,(hl)
	cp 2				; (the bullet: its row in IX, C)
	jr z,.go
	cp 5				; (the tank: TK_BANK's)
	jr z,.tk
	ld a,b				; BC: an object's place by its map (SPR_BANK in); a player's
	cp high $C000			; (PL_BANK in)
	jr nc,.pl
	BANK_BC SPR_BANK
	call .place
	jr .go
.pl	BANK_BC PL_BANK
	jr .go
.tk	BANK_BC TK_BANK
	ld a,d				; (its mask's first row a line up: SE_ROW its picture's)
	dec d
	and 7
	jr nz,.go
	ld a,e
	sub 32
	ld e,a
	jr c,.go
	ld a,d
	add a,8
	ld d,a
.go	ld h,d				; HL: its first byte on the screen
	ld l,e
	ld a,(sd_w)
	cp 3
	jp z,.w3
	cp 5
	jp z,.m3
	cp 4
	jp z,.w4
	cp 7
	jp z,.w7
	cp 2
	jp z,.b1
.x3	SD_PUT xor			; single by XOR: 3 bytes a row
	inc l
	SD_PUT xor
	inc l
	SD_PUT xor
	dec l
	dec l
	SD_ROW .x3
.m3	ld (sd_sp),sp			; the tank: its mask by AND, its picture by OR (tk_make's: 3
	ld ixl,c			; bytes a row, each its mask's then its picture's: POP DE,
	ld ixh,b			; the interrupts off)
	ld sp,ix
.mr	SD_MASK
	inc l
	SD_MASK
	inc l
	SD_MASK
	dec l
	dec l
	inc h				; (SD_ROW's, the stack back at the end)
	ld a,h
	and 7
	jr z,1F
2:	dec iyl
	jp nz,.mr
	ld sp,(sd_sp)
	jp .entry
1:	ld a,l
	add a,32
	ld l,a
	jr c,2B
	ld a,h
	sub 8
	ld h,a
	jr 2B
.w3	SD_PUT or			; single: 3 bytes a row
	inc l
	SD_PUT or
	inc l
	SD_PUT or
	dec l
	dec l
	SD_ROW .w3
.w4	SD_PUT or			; double: 4
	inc l
	SD_PUT or
	inc l
	SD_PUT or
	inc l
	SD_PUT or
	dec l
	dec l
	dec l
	SD_ROW .w4
.w7	SD_PUT or			; quadruple: 7
	rept 6
	inc l
	SD_PUT or
	endr
	ld a,l
	sub 6
	ld l,a
	SD_ROW .w7
.b1	ld d,ixl			; the bullet (SE_W 2): its row's 3 bytes made (bl_tab's: SE_LO,
	ld e,ixh			; SE_HI, SE_PTR), every row's
.rb	ld a,d
	or (hl)
	ld (hl),a
	inc l
	ld a,e
	or (hl)
	ld (hl),a
	inc l
	ld a,c
	or (hl)
	ld (hl),a
	dec l
	dec l
	SD_ROW .rb
; An object's picture (C: its row, B: its map, + 4 the odd clock's) into BC: o1 + 3 j by its
; parity and shift (IXL: SE_LO), o2 + 4 j, o4 + 7 j by its shift. DE kept
.place	push de
	ld a,b
	and 3
	add a,high sm_map1
	ld h,a
	ld l,c
	ld e,(hl)			; (the map's: j)
	ld d,0
	ld h,d
	ld l,e
	sub high sm_map1		; (A: the size)
	jr z,.p1
	dec a
	jr z,.p2
	add hl,hl			; quadruple: 7 j, by s
	add hl,de
	add hl,hl
	add hl,de
	ld de,.t4
	jr .adds
.p2	add hl,hl			; double: 4 j, by s
	add hl,hl
	ld de,.t2
.adds	ld a,ixl
	jr .add
.p1	add hl,hl			; single: 3 j, by 8 p + s
	add hl,de
	ld a,ixl
	bit 2,b
	jr z,1F
	or 8
1:	ld de,.t1
.add	ex de,hl			; + the A-th word at DE
	add a,a
	add a,l
	ld l,a
	jr nc,1F
	inc h
1:	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	add hl,de
	ld b,h
	ld c,l
	pop de
	ret
.t1
.n = 0
	dup 16
	dw o1 + .n * O1_N * 3
.n = .n + 1
	edup
.t2
.n = 0
	dup 8
	dw o2 + .n * O2_N * 4
.n = .n + 1
	edup
.t4
.n = 0
	dup 8
	dw o4 + .n * O4_N * 7
.n = .n + 1
	edup
spr_draw_end:
	ent

; ------------------------------------------------------------------------------------------
; The decorations made moved (after pd_init; cq_deco puts them on a line): per width W
; (dk_list: in bank 1) and shift k (its first group c's last 3 bits: its first dot s = 6 k
; mod 16 in its first word; its words nw = (s + 6 W + 15) / 16), per row a block of 4 nw
; bytes: its words' mask (2 nw: 0 at its dots but the bank's, which are the line's), then its
; picture (2 nw: its black dots, the edge's and the water's (dotted: 00, 22, 00, 88 by its
; row; the line's water no dots) the edge's AA, 55 by its row; the same each byte from dot 0); dk_tab. The
; row's dots by kind made moved once for s and s + 8 (dk_pairs: the latter's a byte on)
dk_list:
	db 10, 1, 6, 1, 4, 1, 3, 1, 8, 1, 5, 1, 0
dk_pairs:
	db 0, 4, 1, 5, 6, 2, 3, 7

dk_gen:
	ld hl,DG_SH			; the moving's tables: a dot's 6 (bits 7-2) moved right 0-7 dots,
	ld c,0				; its first byte at DG_SH + sh / 4 pages + (its byte | sh & 3), its
.sh	ld b,64				; second 2 pages on
	ld a,c
	and 3
	ld l,a
	ld a,c
	rrca
	rrca
	and 1
	add a,high DG_SH
	ld h,a
1:	ld a,l
	and $FC
	ld d,a
	ld e,0
	ld a,c
	or a
	jr z,3F
2:	srl d
	rr e
	dec a
	jr nz,2B
3:	ld (hl),d
	inc h
	inc h
	ld (hl),e
	dec h
	dec h
	ld a,l
	add a,4
	ld l,a
	djnz 1B
	inc c
	ld a,c
	cp 8
	jr nz,.sh
	ld hl,dk_list
	ld (dg_list),hl
	xor a
	ld (dg_bank),a
.w	ld hl,(dg_list)			; a width: its bank (from $C000 at a new one), rows, bytes
	ld a,(hl)
	or a
	ret z
	ld (dg_w),a
	inc hl
	ld b,(hl)
	inc hl
	ld (dg_list),hl
	ld a,(dg_bank)
	cp b
	jr z,1F
	ld a,b
	ld (dg_bank),a
	ld hl,$C000
	ld (dg_addr),hl
1:	ld a,(dg_w)
	ld l,a
	ld h,0
	ld de,ROM_DECO_ROWS
	add hl,de
	ld a,(hl)
	ld (dg_rows),a
	ld a,(dg_w)
	add a,a
	ld l,a
	ld h,0
	ld de,ROM_DECO_BITMAP
	add hl,de
	ld e,(hl)
	inc hl
	ld d,(hl)
	ld (dg_bm),de
	ld hl,dk_pairs
	ld (dg_q),hl
.pair	ld hl,(dg_q)			; a pair of shifts: s (0, 6, 4, 2), s + 8
	ld a,(hl)
	ld b,a
	add a,a
	add a,b
	add a,a
	and 15
	ld (dg_s),a
	ld a,b
	ld c,0
	ld de,dg_nwa
	call dg_entry
	ld hl,(dg_q)
	inc hl
	ld a,(hl)
	inc hl
	ld (dg_q),hl
	ld c,8
	ld de,dg_nwb
	call dg_entry
	ld hl,(dg_bm)
	ld (dg_p),hl
	ld a,(dg_rows)
	ld (dg_r),a
.row	ld hl,dg_pl			; a row: its dots black, the edge's, the water's
	ld b,3 * DG_PL + 1		; (dg_pl, a byte 0 before each)
1:	ld (hl),0
	inc hl
	djnz 1B
	ld a,(dg_s)
	ld (dg_d),a
	ld a,(dg_w)
	ld (dg_j),a
.grp	ld hl,(dg_p)			; its groups
	ld a,(hl)
	inc hl
	ld (dg_p),hl
	call dg_group
	ld a,(dg_d)
	add a,6
	ld (dg_d),a
	ld hl,dg_j
	dec (hl)
	jr nz,.grp
	ld ix,dg_pl + 1			; s's block, s + 8's
	ld hl,dg_nwa
	call dg_block
	ld ix,dg_pl
	ld hl,dg_nwb
	call dg_block
	ld hl,dg_r
	dec (hl)
	jr nz,.row
	ld hl,(dg_q)
	ld a,l
	cp low (dk_pairs + 8)
	jp nz,.pair
	jp .w

; Shift A's dk_tab entry (its first dot s + C: its words, at DE, and its blocks' place, at
; DE + 1), its blocks' room taken (dg_addr)
dg_entry:
	push de
	push af
	ld a,(dg_s)			; nw
	add a,c
	ld c,a
	ld a,(dg_w)
	ld b,a
	add a,a
	add a,b
	add a,a
	add a,c
	add a,15
	rrca
	rrca
	rrca
	rrca
	and $0F
	ld (de),a
	ld c,a
	pop af
	ld b,a				; its entry: (W - 3) * 8 + k
	ld a,(dg_w)
	sub 3
	add a,a
	add a,a
	add a,a
	add a,b
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	ld de,dk_tab
	add hl,de
	ld a,(dg_bank)
	or ROM_48
	ld (hl),a
	inc hl
	ld de,(dg_addr)
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),c
	pop hl				; its place
	inc hl
	ld (hl),e
	inc hl
	ld (hl),d
	ld b,0				; its room: rows * 4 nw
	sla c
	sla c
	ex de,hl
	ld a,(dg_rows)
1:	add hl,bc
	dec a
	jr nz,1B
	ld (dg_addr),hl
	ret

; A row's block (HL: its words, then its place, moved on) from its dots by kind (IX), into its
; bank
dg_block:
	ld a,(hl)
	add a,a
	ld (dg_c),a
	push hl
	ld e,a
	ld d,0
	ld a,(dg_r)			; its patterns, the edge's and the water's: by its row (its water
	ld b,a				; dotted as the line's was, a shade of its own)
	ld a,(dg_rows)
	sub b
	and 3
	ld bc,$AA00
	cp 1
	jr nz,1F
	ld bc,$5522
1:	cp 3
	jr nz,2F
	ld bc,$5588
2:	ld a,b
	ld (.edge + 1),a
	ld a,c
	ld (.water + 1),a
	ld hl,dg_buf
.byte	ld b,(ix + 0)			; the mask: none of them
	ld c,(ix + DG_PL)
	ld a,b
	or c
	or (ix + 2 * DG_PL)
	cpl
	ld (hl),a
	push hl
	add hl,de			; the picture
	ld a,c
.edge	and 0
	or b
	ld b,a
	ld a,(ix + 2 * DG_PL)
.water	and 0
	or b
	ld (hl),a
	pop hl
	inc hl
	inc ix
	ld a,(dg_c)
	dec a
	ld (dg_c),a
	jr nz,.byte
	pop hl
	ld a,(dg_bank)			; into its bank
	or ROM_48
	ld bc,P7FFD
	out (c),a
	ld a,(hl)
	add a,a
	add a,a
	ld c,a
	ld b,0
	inc hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	push hl
	ld hl,dg_buf
	ldir
	pop hl
	ld (hl),d
	dec hl
	ld (hl),e
	BANK GAME_BANK
	ret

; A group (A: its byte, dg_d: its dot) into the row's dots (dg_pl): its 6 (pd_init's tables)
; moved by DG_SH's
	macro DG_PUT r, o
	ld a,r
	or d
	ld l,a
	ld a,(hl)
	or (ix + o)
	ld (ix + o),a
	inc h
	inc h
	ld a,(hl)
	or (ix + o + 1)
	ld (ix + o + 1),a
	dec h
	dec h
	endm
dg_group:
	ld l,a
	ld h,high pd_black
	ld b,(hl)			; B: the black, C: the bank's, E: the edge's
	inc h
	ld c,(hl)
	inc h
	ld e,(hl)
	ld a,(dg_d)			; IX: its first byte in the black's; D, H: the moving's
	push af
	rrca
	rrca
	rrca
	and $1F
	add a,low (dg_pl + 1)
	ld ixl,a
	ld a,0
	adc a,high (dg_pl + 1)
	ld ixh,a
	pop af
	and 7
	ld d,a
	rrca
	rrca
	and 1
	add a,high DG_SH
	ld h,a
	ld a,d
	and 3
	ld d,a
	DG_PUT b, 0
	DG_PUT e, DG_PL
	ld a,b				; the water's: the rest
	or c
	or e
	cpl
	and $FC
	ld b,a
	DG_PUT b, 2 * DG_PL
	ret

dg_list:	ds 2
dg_bank:	ds 1
dg_addr:	ds 2
dg_w:		ds 1
dg_rows:	ds 1
dg_bm:		ds 2
dg_q:		ds 2
dg_s:		ds 1
dg_nwa:		ds 3			; s's words, its blocks' place
dg_nwb:		ds 3			; s + 8's
dg_p:		ds 2
dg_r:		ds 1
dg_d:		ds 1
dg_j:		ds 1
dg_c:		ds 1
dg_buf:		ds 4 * 5
DG_PL		equ 12
dg_pl:		ds 3 * DG_PL + 1
DG_SH		equ $A800		; (4 pages over the cartridge's 6502 code, not used: S1_EVEN's after)

; ------------------------------------------------------------------------------------------
; cq_pieces with the bank rd_pats' brightness 2, 3, 4, 6 (cq_road, 3 pages each by set: rl_banks'
; rl_road 1-4): each piece's word its dots of the bank that pattern (the bank left of the
; edge: those before its first dot o; right: those from o + 6; o 11 on two words, the first's
; from dot 16, the second's from 0)
cr_pats:	db $DD, $77, $77, $AA, $DD, $77, $AA, $55, $55, $88, $22, $22	; (rd_pats' 2, 3, 4, 6)
cq_roads:
	ld de,cq_road
	ld b,4
1:	push bc
	ld hl,cq_pieces
	ld bc,3 * 256
	ldir
	pop bc
	djnz 1B
	ld ix,cr_pats
	ld hl,cq_road + 1		; HL: a piece's first word's
.page	ld a,(ix + 0)
	ld (cr_pat),a
	inc ix
	ld c,2 * 16			; C: the pieces left
.piece	ld a,l				; B: its o, the side by bit 7 of L (128 a side)
	rrca
	rrca
	rrca
	and $0F
	ld b,a
	bit 7,l
	jr nz,.right
	ld a,b				; the bank left: the first o dots of its word from dot 0 (o 11
	cp 11				; on: its second, the first's from dot 16)
	jr c,2F
	push hl
	inc hl
	inc hl
	inc hl
	inc hl
	call .ones
	call .put
	pop hl
	jr .next
2:	call .ones
	jr .and
.right	ld a,b				; the bank right: dots from o + 6
	cp 11
	jr c,2F
	sub 10				; (o 11 on: the first word dots 16 on, from o - 10; the
	call .ones			; second word all the bank's from o + 6 - 16: none, o < 16)
	call .put
	jr .next
2:	add a,6
	call .ones
.and	call .put
.next	ld a,l
	add a,8
	ld l,a
	jr nc,1F
	inc h
1:	dec c
	jr nz,.piece
	ld a,h
	cp high cq_road + 12
	jr nz,.page
	ret
; DE: the first A dots 0, the rest 1 (big-endian: D the first byte)
.ones	ld de,$FFFF
	or a
	ret z
1:	srl d
	rr e
	dec a
	jr nz,1B
	ret
; the word at HL: the bank's dots (left: not DE's; right: DE's) the road's pattern
.put	bit 7,l
	jr nz,1F
	ld a,d
	cpl
	ld d,a
	ld a,e
	cpl
	ld e,a
1:	ld a,d				; (DE: the bank's)
	call .dot
	inc hl
	ld a,e
	call .dot
	dec hl
	ret
.dot	ld b,a
	cpl
	and (hl)
	ld (hl),a
	ld a,(cr_pat)
	and b
	or (hl)
	ld (hl),a
	ret
cr_pat:		ds 1

; ------------------------------------------------------------------------------------------
; The tank's frames (pl_trim's 10-17, pl's rows: after pl_make) with a mask, by AND then OR
; (spr_draw's SE_W 5: seen on any pattern): in TK_BANK by block b (8 p + s, as pl's: TK_N 6
; bytes each), a frame's rows from t (tk_t0) with a row more above it and below, each row its
; 3 bytes' mask and picture one after another; the mask the picture's dots and the dots next
; to them (left, right, above, below, and between) 0
tk_make:
	ld ix,pl_trim + 10 * 4
	ld hl,tk_t0
	xor a
	ld (tk_t),a
.frame	ld a,(tk_t)			; its first row (t)
	ld (hl),a
	inc hl
	push hl
	ld a,(ix + 3)			; its rows (n): n + 2 of them
	ld (tk_n),a
	add a,2
	ld b,a
	ld a,(tk_t)
	add a,b
	ld (tk_t),a
	xor a
	ld (tk_b),a
.block	ld hl,tk_buf			; the frame's rows in block b: from tk_buf + 6 (2 rows 0
	ld b,13 * 3 + 6			; before, 2 after)
1:	ld (hl),0
	inc hl
	djnz 1B
	BANK PL_BANK
	ld a,(ix + 0)			; its rows in pl: pl + b PL_N 3 + 3 k
	ld l,a
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	ld de,pl
	add hl,de
	ld de,PL_N * 3
	ld a,(tk_b)
	or a
	jr z,2F
	ld b,a
1:	add hl,de
	djnz 1B
2:	ld a,(tk_n)
	or a
	jr z,3F
	ld b,a
	add a,a
	add a,b
	ld c,a
	ld b,0
	ld de,tk_buf + 6
	ldir
3:	BANK TK_BANK
	ld a,(tk_b)			; DE: its place: TK_AT + b TK_N 6 + 6 t
	ld b,a
	ld hl,TK_AT
	ld de,TK_N * 6
	or a
	jr z,2F
1:	add hl,de
	djnz 1B
2:	pop de
	push de
	dec de
	ld a,(de)
	ld e,a
	ld d,0
	push hl
	ld h,d
	ld l,e
	add hl,hl
	add hl,de
	add hl,hl
	pop de
	add hl,de
	ex de,hl
	push ix
	ld ix,tk_buf			; its n + 2 rows: the one above it from tk_buf + 3
	ld a,(tk_n)
	add a,2
.row	push af
	ld a,(ix + 0)			; B, C, (tk_u2): the 3 rows' dots
	or (ix + 3)
	or (ix + 6)
	ld b,a
	ld a,(ix + 1)
	or (ix + 4)
	or (ix + 7)
	ld c,a
	ld a,(ix + 2)
	or (ix + 5)
	or (ix + 8)
	push de
	ld e,a
	ld h,b				; with them moved right a dot,
	ld l,c
	srl h
	rr l
	rra
	or e
	ld (tk_d + 2),a
	ld a,l
	or c
	ld (tk_d + 1),a
	ld a,h
	or b
	ld (tk_d),a
	ld h,b				; and left
	ld l,c
	ld a,e
	sla a
	rl l
	rl h
	ld d,a
	ld a,(tk_d + 2)
	or d
	cpl
	ld (tk_d + 2),a
	ld a,(tk_d + 1)
	or l
	cpl
	ld (tk_d + 1),a
	ld a,(tk_d)
	or h
	cpl
	pop de
	ld (de),a			; its mask and picture by byte
	inc de
	ld a,(ix + 3)
	ld (de),a
	inc de
	ld a,(tk_d + 1)
	ld (de),a
	inc de
	ld a,(ix + 4)
	ld (de),a
	inc de
	ld a,(tk_d + 2)
	ld (de),a
	inc de
	ld a,(ix + 5)
	ld (de),a
	inc de
	inc ix
	inc ix
	inc ix
	pop af
	dec a
	jr nz,.row
	pop ix
	BANK GAME_BANK
	ld a,(tk_b)
	inc a
	ld (tk_b),a
	cp 16
	jp nz,.block
	pop hl
	ld de,4
	add ix,de
	ld a,l
	cp low (tk_t0 + 8)
	jp nz,.frame
	ret
tk_t:		ds 1
tk_n:		ds 1
tk_b:		ds 1
tk_d:		ds 3
tk_buf:		ds 13 * 3 + 6

