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
	ld hl,SHAPES_FROM + 255		; the objects': HL the shape's byte, into DE shapes1, IX
	ld de,shapes1			; shapes2, IY shapes4
	ld ix,shapes2
	ld iy,shapes4
1:	push hl
	ld c,(hl)
	call .one
	ld b,high D3			; double: D3's
	ld a,(bc)
	ld (ix + 0),a
	inc b
	ld a,(bc)
	ld (ix + 1),a
	inc b
	ld a,(bc)
	ld (ix + 2),a
	inc ix
	inc ix
	inc ix
	ld l,c				; quadruple: ov_exp2's two bytes, D3's of each
	ld h,high ov_exp2
	ld c,(hl)
	call .three
	inc h
	ld c,(hl)
	call .three
	pop hl
	dec hl
	ld a,h
	cp high SHAPES_FROM - 1
	jr nz,1B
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
	jp bank_game
; byte C's 12 dots to DE, the odd clock's to DE + SP_ODD (DE on; BC kept)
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
	ld hl,SP_ODD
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
; the widths: a single-size's by its first clock's parity, a double-size's
st_even:	db 2, 1, 2, 1, 2, 1, 2, 1
st_odd:		db 1, 2, 1, 2, 1, 2, 1, 2
st_three:	db 3, 3, 3, 3, 3, 3, 3, 3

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
; Each entry that is on into the screen by OR (SE_W 1: a single one by XOR: white on black),
; the screen's addresses' high bytes + A ($80: B; bank 7 in): its rows' bytes one after
; another (2, 3, 6 a row). IX, IY spent
spr_draw:
	ld (sd_hi),a
	ld hl,spr_tab
	ld b,SPR_N
.entry	push bc
	ld a,(hl)			; SE_ROW ($FF: off)
	cp $FF
	jp z,.next
	push hl
	ld b,a
	call row_addr			; (A, DE)
	pop hl
	inc hl
	ld a,(hl)			; SE_ROWS
	ld iyl,a
	inc hl
	ld a,e				; the screen's byte: + SE_COL - the river's
	sub SCREEN_COL
	add a,(hl)
	ld e,a
	inc hl
	ld a,(hl)			; SE_LO, SE_HI
	ld ixl,a
	inc hl
	ld a,(hl)
	ld ixh,a
	inc hl
	ld a,(hl)			; SE_W
	ld (sd_w),a
	inc hl
	ld c,(hl)			; SE_PTR
	inc hl
	ld b,(hl)
	inc hl
	ld (sd_next),hl
	ld a,(sd_hi)			; HL: its first byte on the screen
	or d
	ld h,a
	ld l,e
	ld a,(sd_w)
	cp 2
	jp z,.r2
	jp c,.x2
	cp 3
	jp z,.r3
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
.r2	ld a,(bc)			; single: 2 bytes a row (none: skipped)
	inc bc
	ld d,a
	ld a,(bc)
	inc bc
	ld e,a
	or d
	jr z,.z2
	ld a,e
	ex af,af'
	ld a,d
	SD_FIRST or
	ex af,af'
	SD_MORE or
	SD_LAST or
	dec l
	dec l
.z2	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.c2
.n2	dec iyl
	jp nz,.r2
	jp .done
.c2	ld a,l
	add a,32
	ld l,a
	jr c,.n2
	ld a,h
	sub 8
	ld h,a
	jr .n2
.x2	ld a,(bc)			; single by XOR (SE_W 1): 2 bytes a row (none: skipped)
	inc bc
	ld d,a
	ld a,(bc)
	inc bc
	ld e,a
	or d
	jr z,.zx
	ld a,e
	ex af,af'
	ld a,d
	SD_FIRST xor
	ex af,af'
	SD_MORE xor
	SD_LAST xor
	dec l
	dec l
.zx	inc h				; a line down (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,.cx
.nx	dec iyl
	jp nz,.x2
	jp .done
.cx	ld a,l
	add a,32
	ld l,a
	jr c,.nx
	ld a,h
	sub 8
	ld h,a
	jr .nx
.done	ld hl,(sd_next)
	jr 1F
.next	ld de,SE_SIZE
	add hl,de
1:	pop bc
	dec b
	jp nz,.entry
	ret

spr_draw_end:
	ent
