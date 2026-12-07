; The start's code (river_raid.asm's code_end before it: overwritten by the lines' ring once
; the river is cleared): the screens, the sprites' pictures made wide (render.asm), spr_draw
; put in bank 7

; Both screens: the bitmap clear; the river's rows white with black ink, the rest black
screens_init:
	ld hl,$4000			; (screen B's attributes black from the start, until it is
	call .bitmap			; hidden: screen_attrs at the first swap)
	ld hl,$5800
	call screen_attrs
	call bank_pic
	ld hl,$C000
	call .bitmap
	jp bank_game
.bitmap	ld d,h
	ld e,l
	inc de
	ld bc,6144 - 1
	ld (hl),0
	ldir
	ret
shapes_make:
	call bank_pic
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
	ld hl,sm_map1			; the objects': their rows' maps unused, then marked (1: by
	ld (hl),$FF			; spr_draw's shift, 2: made moved; render.asm), then their
	ld de,sm_map1 + 1		; places
	ld bc,3 * 256 - 1
	ldir
	ld hl,sm_types
1:	ld a,(hl)			; each type: its kinds (2 by the animation for 8-11), the
	cp $FF				; explosions' (marked 1), its rows (by the type, + 1)
	jr z,.marked
	ld c,a
	inc hl
	ld b,(hl)
	inc hl
	ld e,(hl)
	inc hl
	push hl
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
2:	ld e,1
	ld a,2
3:	push af
	call .kind
	pop af
	inc a
	cp 7
	jr c,3B
	pop hl
	jr 1B
	assert high ROM_OBJECT_HEIGHT == high ROM_SHAPE_OFFSET
.marked	xor a				; their places: the marked ones one after another by r
	ld (sm_u),a
	ld (sm_j),a
	ld hl,sm_map1
1:	ld a,(hl)
	cp 1
	call z,.s_u
	cp 2
	call z,.s_p
	inc l
	jr nz,1B
	xor a
	ld (sm_u),a
	ld (sm_j),a
	ld hl,sm_map2
1:	ld a,(hl)
	cp 1
	call z,.d_u
	cp 2
	call z,.d_p
	inc l
	jr nz,1B
	xor a
	ld (sm_u),a
	ld hl,sm_map4
1:	ld a,(hl)
	cp 1
	call z,.q_u
	inc l
	jr nz,1B
	ld hl,SP_ODD
	ld (sm_odd),hl
	ld hl,ROM_PLANE_SHAPE		; the players': their frames
	ld de,pl_plane
	ld bc,10 << 8 | 14
	call .frames
	ld hl,ROM_TANK_SHAPE
	ld bc,8 << 8 | 11
	call .frames
	ld hl,ROM_SHELL_SHAPE
	ld bc,7 << 8 | 16
	call .frames
	ld b,8				; the bullet: 8 rows of a dot (missile 2's bit 5)
1:	ld c,$80
	call .one
	djnz 1B
	ld bc,$C0 | high D3 << 8	; the missile: missile 0's 2 bits, double
	ld a,(bc)
	ld (de),a
	inc de
	inc b
	ld a,(bc)
	ld (de),a
	inc de
	inc b
	ld a,(bc)
	ld (de),a
	ld de,bl_tab			; the bullet's row moved right 0-7 dots, even then odd
	ld hl,pl_bullet
	call .bl8
	ld hl,pl_bullet + SP_ODD
	call .bl8
	jp bank_game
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
; Row r (L) of map H: the u-th (sm_u) by spr_draw's shift (single: 2 bytes, the odd clock's
; U1_N 2 on; double: 3; quadruple: 6), or the j-th (sm_j) made moved right 0-7 dots (single:
; 3 bytes, both clocks' (8 blocks on), ps1; double: 4, ps2); past their room: unused. HL
; kept, A not 1, 2
.s_u	ld a,(sm_u)
	cp U1_N
	jr nc,.unused
	call .next_u
	push hl
	ld l,a
	ld h,0
	add hl,hl
	ld de,u1
	add hl,de
	ex de,hl
	ld hl,U1_N * 2
	ld (sm_odd),hl
	call .one
	pop hl
	xor a
	ret
.d_u	ld a,(sm_u)
	cp U2_N
	jr nc,.unused
	call .next_u
	push hl
	ld l,a
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	ld de,u2
	add hl,de
	ex de,hl
	ld l,c
	ld h,high D3
	ld b,3
1:	ld a,(hl)
	ld (de),a
	inc de
	inc h
	djnz 1B
	pop hl
	xor a
	ret
.q_u	ld a,(sm_u)
	cp U4_N
	jr nc,.unused
	call .next_u
	push hl
	ld l,a
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	add hl,hl
	ld de,u4
	add hl,de
	push hl
	pop iy
	ld l,c				; ov_exp2's two bytes, D3's of each
	ld h,high ov_exp2
	ld c,(hl)
	call .three
	inc h
	ld c,(hl)
	call .three
	pop hl
	xor a
	ret
.unused	ld (hl),$FF
	xor a
	ret
; the map's the u-th (A: sm_u, on), C: row r's byte (HL, A kept)
.next_u	ld (hl),a
	inc a
	ld (sm_u),a
	dec a
; C: row r's byte, 255 - r (HL, A, B kept)
.byte	push hl
	push af
	ld a,l
	cpl
	ld l,a
	ld h,high SHAPES_FROM
	ld c,(hl)
	pop af
	pop hl
	ret
	assert low SHAPES_FROM == 0
.s_p	ld a,(sm_j)
	cp PS1_N
	jr nc,.unused
	call .next_j
	push hl
	ld l,a				; HL: ps1 + 3 j
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	ld de,ps1
	add hl,de
	push hl
	ld b,high S1_EVEN
	call .buf2
	ld de,PS1_N * 3
	ld a,3
	call .moved
	pop hl
	ld de,8 * PS1_N * 3
	add hl,de
	ld b,high S1_ODD
	call .buf2
	ld de,PS1_N * 3
	ld a,3
	call .moved
	pop hl
	xor a
	ret
.d_p	ld a,(sm_j)
	cp PS2_N
	jr nc,.unused
	call .next_j
	push hl
	ld l,a				; HL: ps2 + 4 j
	ld h,0
	add hl,hl
	add hl,hl
	ld de,ps2
	add hl,de
	push hl
	ld l,c				; its 3 bytes (D3's), 0
	ld h,high D3
	ld de,sm_buf
	ld b,3
1:	ld a,(hl)
	ld (de),a
	inc de
	inc h
	djnz 1B
	xor a
	ld (de),a
	pop hl
	ld de,PS2_N * 4
	ld a,4
	call .moved
	pop hl
	xor a
	ret
; the map's $80 + the j-th (A: sm_j, on), C: row r's byte (HL, A kept)
.next_j	push af
	or $80
	ld (hl),a
	pop af
	inc a
	ld (sm_j),a
	dec a
	jp .byte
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
; sm_buf's A bytes into HL, then 7 times a dot more moved right, each DE on (C kept)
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
; byte C's 12 dots to DE, the odd clock's to DE + sm_odd (DE on; BC kept)
.one	push bc
	push hl
	ld l,c
	ld h,high S1_EVEN
	ld a,(hl)
	ld (de),a
	inc h
	ld a,(hl)
	inc de
	ld (de),a
	dec de
	ld h,high S1_ODD
	ld b,(hl)
	inc h
	ld c,(hl)
	ld hl,(sm_odd)
	add hl,de
	ld (hl),b
	inc hl
	ld (hl),c
	inc de
	inc de
	pop hl
	pop bc
	ret
; B frames, their shapes' pointers at HL, C rows each, made into DE on
.frames	push bc
	push hl
	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	ld b,c
1:	ld c,(hl)
	call .one
	inc hl
	djnz 1B
	pop hl
	inc hl
	inc hl
	pop bc
	djnz .frames
	ret
; byte C's D3 dots to IY (on)
.three	ld b,high D3
	ld a,(bc)
	ld (iy + 0),a
	inc b
	ld a,(bc)
	ld (iy + 1),a
	inc b
	ld a,(bc)
	ld (iy + 2),a
	inc iy
	inc iy
	inc iy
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
; the objects' types: its map, its kinds' mark (1: by spr_draw's shift, 2: made moved)
sm_types:	db 7, high sm_map1, 1	; jets (by XOR)
		db 8, high sm_map1, 2	; helicopters
		db 10, high sm_map1, 2	; (those that fire)
		db 12, high sm_map1, 2	; balloons
		db 15, high sm_map1, 2	; fuel
		db 13, high sm_map2, 2	; ships
		db 14, high sm_map4, 1	; bridges
		db $FF
sm_u:		ds 1
sm_j:		ds 1
sm_k:		ds 1
sm_odd:		ds 2
sm_buf:		ds 4
; the widths: a single-size's by its first clock's parity, a double-size's
st_even:	db 2, 1, 2, 1, 2, 1, 2, 1
st_odd:		db 1, 2, 1, 2, 1, 2, 1, 2
st_three:	db 3, 3, 3, 3, 3, 3, 3, 3

; The players' frames (plane 0-9, tank 10-17, shell 18-24) in pl_trim (river_raid.asm): the
; picture's first row that is not empty, the empty rows above it, the rows from it to the last
; one not empty (none: 0; the cartridge's frames by their shape pointers)
pl_trims:
	ld ix,pl_trim
	ld hl,ROM_PLANE_SHAPE
	ld de,pl_plane
	ld bc,10 << 8 | 14
	call .trims
	ld hl,ROM_TANK_SHAPE
	ld de,pl_tank
	ld bc,8 << 8 | 11
	call .trims
	ld hl,ROM_SHELL_SHAPE
	ld de,pl_shell
	ld bc,7 << 8 | 16
; B frames of C rows (2 bytes each from DE), their shapes' pointers at HL
.trims	push bc
	push hl
	push de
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
4:	pop hl				; its first's picture: + 2 B
	push hl
	ld a,b
	add a,a
	add a,l
	ld (ix + 0),a
	ld a,h
	adc a,0
	ld (ix + 1),a
	ld (ix + 2),b
	ld a,d
	sub b
	ld (ix + 3),a
	inc ix
	inc ix
	inc ix
	inc ix
	pop hl				; the next frame's picture: + 2 C
	ld a,c
	add a,a
	ld e,a
	ld d,0
	add hl,de
	ex de,hl
	pop hl
	inc hl
	inc hl
	pop bc
	djnz .trims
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
	ld (hl),$31			; LD SP,nn: its end at $C000
	inc hl
	ld a,e
	add a,ROW_BYTES
	ld (hl),a
	inc hl
	ld a,d
	or $80
	ld (hl),a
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

; The panel's characters (pn_init's pn_font, bank 0) made wide into pn_wfont (bank 7): each
; row's 8 dots 12 (S1_EVEN's), through D3's place (render.asm: the start's, done with)
pn_widen:
	ld hl,pn_font
	ld de,D3
	ld bc,64 * 8
	ldir
	call bank_pic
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
	jp bank_game
	assert low D3 == 0 && (64 * 8) % 256 == 0

; spr_draw into bank 7 (SPR_DRAW_AT)
spr_install:
	call bank_pic
	ld hl,spr_image
	ld de,spr_draw
	ld bc,spr_draw_end - spr_draw
	ldir
	jp bank_game

spr_image:
	disp SPR_DRAW_AT
; (spr_draw's) byte A moved right: its left part into the screen (HL) by op (OR, XOR), the
; rest kept (IYH)
	macro SD_FIRST op
	ld e,a
	ld d,ixl
	ld a,(de)
	op (hl)
	ld (hl),a
	inc l
	ld d,ixh
	ld a,(de)
	ld iyh,a
	endm
; the next byte A: its left part with the last one's rest
	macro SD_MORE op
	ld e,a
	ld d,ixl
	ld a,(de)
	or iyh
	op (hl)
	ld (hl),a
	inc l
	ld d,ixh
	ld a,(de)
	ld iyh,a
	endm
; the last one's rest
	macro SD_LAST op
	ld a,iyh
	op (hl)
	ld (hl),a
	endm
; HL a line down on the screen
	macro SD_DOWN
	inc h
	ld a,h
	and 7
	jr nz,9F
	ld a,l
	add a,32
	ld l,a
	jr c,9F
	ld a,h
	sub 8
	ld h,a
9:
	endm
; Each entry that is on (by their rows: sd_order) into the screen by OR (SE_W 1: a single one by XOR: white on black),
; the screen's addresses' high bytes + A ($80: B; bank 7 in): its rows' bytes one after
; another (2, 3, 6 a row). IX, IY spent
spr_draw:
	or $40				; (the screen's: $40 A, $C0 B)
	ld (sd_hi),a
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
	ld a,b				; D: its high byte (sd_hi's added)
	and $C0
	rrca
	rrca
	rrca
	ld d,a
	ld a,b
	and 7
	or d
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
	ld a,b				; BC: an object's place by its map (render.asm)
	cp high $C000
	call c,.place
	ld a,(sd_hi)			; HL: its first byte on the screen
	or d
	ld h,a
	ld l,e
	ld a,(sd_w)
	cp 2
	jp z,.o2
	jp c,.x2
	cp 3
	jp z,.r3
	cp 4
	jp z,.p3
	cp 5
	jp z,.p4
	cp 7
	jp z,.b1
.r6	ld a,(bc)			; quadrupled: 6 bytes a row
	inc bc
	SD_FIRST or
	rept 5
	ld a,(bc)
	inc bc
	SD_MORE or
	endr
	SD_LAST or
	ld a,l
	sub 6
	ld l,a
	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c6
.n6	dec iyl
	jp nz,.r6
	jp .done
.c6	ld a,l
	add a,32
	ld l,a
	jr c,.n6
	ld a,h
	sub 8
	ld h,a
	jr .n6
.r3	ld a,(bc)			; doubled: 3 bytes a row
	inc bc
	SD_FIRST or
	ld a,(bc)
	inc bc
	SD_MORE or
	ld a,(bc)
	inc bc
	SD_MORE or
	SD_LAST or
	ld a,l
	sub 3
	ld l,a
	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c3
.n3	dec iyl
	jp nz,.r3
	jp .done
.c3	ld a,l
	add a,32
	ld l,a
	jr c,.n3
	ld a,h
	sub 8
	ld h,a
	jr .n3
; single (SE_W 2 by OR, 1 by XOR: the op put into the code): 2 bytes a row, moved by
; registers: right (shift 1-4) or left (5-7: 8 - it) as 24 bits, then 3 bytes into the screen
.x2	ld a,$AE			; XOR (HL)
	jr 1F
.o2	ld a,$B6			; OR (HL)
1:	ld (.op1),a
	ld (.op2),a
	ld (.op3),a
	ld (.op4),a
	ld (.op5),a
	ld (.op6),a
	ld a,ixl			; its shift (SE_LO: HT_LO + it, HT_IDENT 0): IX its code
	sub HT_LO
	and 7
	add a,a
	ld e,a
	ld d,0
	push hl
	ld hl,.shifts
	add hl,de
	ld e,(hl)
	inc hl
	ld d,(hl)
	pop hl
	push de
	pop ix
.w2	ld a,(bc)			; D, E: the row's 2 bytes (none: skipped)
	ld d,a
	inc bc
	ld a,(bc)
	ld e,a
	inc bc
	or d
	jr z,.z2
	xor a
	jp (ix)
.mr4	srl d				; moved right: D, E, A
	rr e
	rra
.mr3	srl d
	rr e
	rra
.mr2	srl d
	rr e
	rra
.mr1	srl d
	rr e
	rra
.mr0	inc l				; (from the last)
	inc l
.op1	or (hl)
	ld (hl),a
	dec l
	ld a,e
.op2	or (hl)
	ld (hl),a
	dec l
	ld a,d
.op3	or (hl)
	ld (hl),a
	jr .z2
.ml3	sla e				; moved left 8 - shift: A, D, E
	rl d
	rla
.ml2	sla e
	rl d
	rla
.ml1	sla e
	rl d
	rla
.op4	or (hl)
	ld (hl),a
	inc l
	ld a,d
.op5	or (hl)
	ld (hl),a
	inc l
	ld a,e
.op6	or (hl)
	ld (hl),a
	dec l
	dec l
.z2	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c2
.n2	dec iyl
	jp nz,.w2
	jp .done
.c2	ld a,l
	add a,32
	ld l,a
	jr c,.n2
	ld a,h
	sub 8
	ld h,a
	jr .n2
.shifts	dw .mr0, .mr1, .mr2, .mr3, .mr4, .ml3, .ml2, .ml1
.p3	ld a,(bc)			; single, made moved: 3 bytes a row
	inc bc
	or (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	or (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	or (hl)
	ld (hl),a
	dec l
	dec l
	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c4
.n4	dec iyl
	jp nz,.p3
	jp .done
.c4	ld a,l
	add a,32
	ld l,a
	jr c,.n4
	ld a,h
	sub 8
	ld h,a
	jr .n4
.p4	ld a,(bc)			; double, made moved: 4 bytes a row
	inc bc
	or (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	or (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	or (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	or (hl)
	ld (hl),a
	dec l
	dec l
	dec l
	inc h
	ld a,h
	and 7
	jr z,.c5
.n5	dec iyl
	jp nz,.p4
	jp .done
.c5	ld a,l
	add a,32
	ld l,a
	jr c,.n5
	ld a,h
	sub 8
	ld h,a
	jr .n5
.cb	ld a,l
	add a,32
	ld l,a
	jr c,.nb
	ld a,h
	sub 8
	ld h,a
	jr .nb
.b1	ld d,ixl			; the bullet (SE_W 7): its row's 3 bytes made (bl_tab's: SE_LO,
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
	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.cb
.nb	dec iyl
	jr nz,.rb
.done	jp .entry
; An object's picture (C: its row, B: its map, + 4 the odd clock's) into BC: by spr_draw's
; shift, u1, u2, u4's; made moved, ps1, ps2's (sd_w 4, 5) by its shift (IXL: SE_LO). DE kept
.place	push de
	ld a,b
	and 3
	add a,high sm_map1
	ld h,a
	ld l,c
	ld e,(hl)			; (the map's: u, or $80 + j)
	sub high sm_map1		; (A: the size)
	ld d,0
	bit 7,e
	jr nz,.made
	or a
	jr nz,1F
	ex de,hl			; single: u1 + 2 u (the odd clock's U1_N 2 on)
	add hl,hl
	ld de,u1
	add hl,de
	bit 2,b
	jr z,.got
	ld de,U1_N * 2
	add hl,de
	jr .got
1:	ld h,d				; double: u2 + 3 u, quadruple: u4 + 6 u
	ld l,e
	add hl,hl
	add hl,de
	ld de,u2
	dec a
	jr z,2F
	add hl,hl
	ld de,u4
2:	add hl,de
	jr .got
.made	res 7,e
	ld h,d
	ld l,e
	or a
	jr nz,1F
	add hl,hl			; single: ps1 + 3 j + (8 parity + shift) PS1_N 3
	add hl,de
	ld a,ixl
	sub HT_LO
	and 7
	bit 2,b
	jr z,2F
	or 8
2:	add a,a
	ld e,a
	push hl
	ld hl,.ps1
	add hl,de
	ld e,(hl)
	inc hl
	ld d,(hl)
	pop hl
	add hl,de
	ld a,4
	jr .w
1:	add hl,hl			; double: ps2 + 4 j + shift PS2_N 4
	add hl,hl
	ld a,ixl
	sub HT_LO
	and 7
	add a,a
	ld e,a
	push hl
	ld hl,.ps2
	add hl,de
	ld e,(hl)
	inc hl
	ld d,(hl)
	pop hl
	add hl,de
	ld a,5
.w	ld (sd_w),a
.got	ld b,h
	ld c,l
	pop de
	ret
	assert HT_IDENT == HT_LO + 8
.ps1
.n = 0
	dup 16
	dw ps1 + .n * PS1_N * 3
.n = .n + 1
	edup
.ps2
.n = 0
	dup 8
	dw ps2 + .n * PS2_N * 4
.n = .n + 1
	edup

spr_draw_end:
	ent
