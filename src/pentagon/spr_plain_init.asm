; The sprites' pictures made 1.5 times as wide at the start, not moved (cfg.inc's
; PN_SPR_PLAIN: render.asm's layout, bank 7 past screen B; spr_plain.asm moves them as it draws
; them): shapes_make, pl_make as render_init.asm's but for the moves; tk_make's mask as there,
; its rows a dot right (room for the dot left of it); zz_make none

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
	cp 12				; (a balloon's rows marked 2: its odd clocks' picture mixed,
	jr nz,4F			; ds_obj's)
	inc e
4:	call .kind
	ld e,1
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
	ld hl,sm_map2			; then each j its v (o1's j; o2's, o4's 3 j: spr_draw7's)
	ld c,3
	call .words
	ld hl,sm_map4
	ld c,3
	call .words
	call pl_make			; the players'
	ld bc,$C0 | high D3 << 8	; the missile: missile 0's 2 bits, double
	ld hl,pmis
	call .d3
	ld a,(S1_EVEN + $80)		; the bullet's row (missile 2's bit 5) moved right 0-7 dots
	ld (sm_buf + 4),a		; (bl_tab), even then odd
	ld a,(S1_EVEN + $180)
	ld (sm_buf + 5),a
	ld a,(S1_ODD + $80)
	ld (sm_buf + 6),a
	ld a,(S1_ODD + $180)
	ld (sm_buf + 7),a
	ld hl,(sm_buf + 6)		; (odd: its 1 dot and the next, 2 as an even one's)
	ld a,l
	ld b,h
	srl a
	rr b
	or l
	ld (sm_buf + 6),a
	ld a,b
	or h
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
	sub 2				; (a balloon's: 0)
	ld (sm_mix),a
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
; map HL's j (not $FF) C j: its low byte there, its high 3 pages on
.words	ld a,(hl)
	cp $FF
	jr z,2F
	push hl
	ld e,a
	ld d,0
	ld h,d
	ld l,d
	ld b,c
1:	add hl,de
	djnz 1B
	ex de,hl
	pop hl
	ld (hl),e
2:	inc l
	jr nz,.words
	ret
	assert 3 * (O4_N - 1) < 256 && 3 * (O2_N - 1) < 256 && O1_N <= 255
; single j: u1 + 2 j, even, then the odd clock's O1_N 2 on
.s1	cp O1_N
	ret nc
	ld l,a
	ld h,0
	add hl,hl
	ld de,u1
	add hl,de
	ld de,O1_N * 2
; byte C's 12 dots (2 bytes) into HL, the odd clock's DE on (a balloon's mixed: .mix)
.single	ld b,high S1_EVEN
	call .put2
	add hl,de
	ld a,(sm_mix)
	or a
	jr z,.mix
	ld b,high S1_ODD
; byte C's 2 bytes by page B and the next into HL (HL, C, DE kept)
.put2	push hl
	push de
	ex de,hl
	ld l,c
	ld h,b
	ld a,(hl)
	ld (de),a
	inc de
	inc h
	ld a,(hl)
	ld (de),a
	pop de
	pop hl
	ret
.mix	push hl				; a balloon's: its left half's dots 1, 2, 1, 2 (the odd
	ld l,c				; clock's), its right half's 2, 1, 2, 1 (the even's): its
	ld h,high S1_ODD		; ropes thin on both sides
	ld a,(hl)
	and $FC
	ld b,a
	ld h,high S1_EVEN
	ld a,(hl)
	and $03
	or b
	ld b,a
	inc h
	ld a,(hl)
	and $F0
	pop hl
	ld (hl),b
	inc hl
	ld (hl),a
	dec hl
	ret
; double j: u2 + 3 j
.s2	cp O2_N
	ret nc
	ld l,a
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	ld de,u2
	add hl,de
	ld b,high D3
	jp .d3
; quadruple j: u4 + 6 j (ov_exp2's two bytes, D3's of each)
.s4	cp O4_N
	ret nc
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
	ld l,c
	ld h,high ov_exp2
	ld c,(hl)
	inc h
	ld e,(hl)
	pop hl
	push de
	ld b,high D3
	call .d3
	pop de
	ld c,e
	jp .d3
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


; The players' frames (plane 0-9, tank 10-17, shell 18-24; the cartridge's by their shape
; pointers): their rows from the first not empty to the last made wide into ppl (SPR_BANK in), even then odd,
; one after another from k = 0 (shapes_make's .single); in pl_trim (river_raid.asm) the first's
; k, the empty rows above it, the rows (none: 0)
pl_make:
	ld ix,pl_trim
	xor a
	ld (sm_j),a
	ifdef PN_48K			; (the 48K: the plane's, the shell's in ppl (the odd ones PL_ODD
	ld hl,PL_ODD			; on: the plane's spent, the even ones after over them), the
	ld (pm_odd),hl			; tank's past them in the screen at PL_TMP, for tk_make)
	ld hl,ppl
	ld (pm_base),hl
	ld hl,ROM_PLANE_SHAPE
	ld bc,10 << 8 | 14
	call .frames
	ld ix,pl_trim + 18 * 4
	ld hl,ROM_SHELL_SHAPE
	ld bc,7 << 8 | 16
	call .frames
	ld a,(sm_j)
	cp PL_KEPT
	jr nz,$				; (never: PL_KEPT the cartridge's)
	ld hl,PL_N * 2
	ld (pm_odd),hl
	ld hl,PL_TMP
	ld (pm_base),hl
	ld ix,pl_trim + 10 * 4
	ld hl,ROM_TANK_SHAPE
	ld bc,8 << 8 | 11
	else
	ld hl,ROM_PLANE_SHAPE
	ld bc,10 << 8 | 14
	call .frames
	ld hl,ROM_TANK_SHAPE
	ld bc,8 << 8 | 11
	call .frames
	ld hl,ROM_SHELL_SHAPE
	ld bc,7 << 8 | 16
	endif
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
	add hl,hl
	ifdef PN_48K
	ld de,(pm_base)
	add hl,de
	ld de,(pm_odd)
	else
	ld de,ppl
	add hl,de
	ld de,PL_N * 2
	endif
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

; rl_run's masks (river_raid.asm: rl_mask, rl_mask2) and dots (render.asm: rl_dots: clock k
; RL_CLOCK0 + k's k + (k + 1) / 2, k 0-160)

; The tank's frames (pl_trim's 10-17, their rows in ppl: after pl_make) with a mask, by AND then
; OR (spr_draw's SE_W 5: seen on any pattern): in TK_AT by parity p (+ p TK_N 6), a frame's
; rows from t (tk_t0) with a row more above it and below, each row its mask's 3 bytes (its dots
; on: the picture's and the dots next to them: left, right, above, below; spr_plain.asm puts
; it by AND NOT), then its picture's 3, both a dot right (the dot left of it on)
tk_make:
	BANK SPR_BANK
	ld ix,pl_trim + 10 * 4
	ld hl,tk_t0
	xor a
	ld (tk_t),a
.frame	ld a,(tk_t)			; its first row (t)
	ld (hl),a
	inc hl
	push hl
	ld a,(ix + 3)			; its rows (n)
	ld (tk_n),a
	xor a
	ld (tk_b),a
.par	ld hl,tk_buf			; its rows from tk_buf + 6 a dot right: 2 rows 0 before, 2
	ld b,17 * 3			; after
1:	ld (hl),0
	inc hl
	djnz 1B
	ld l,(ix + 0)			; its rows in ppl: + 2 k (+ PL_N 2 odd)
	ld h,0
	add hl,hl
	ifdef PN_48K
	ld de,PL_TMP			; (the 48K: pl_make's)
	else
	ld de,ppl
	endif
	add hl,de
	ld a,(tk_b)
	or a
	jr z,2F
	ld de,PL_N * 2
	add hl,de
2:	ld de,tk_buf + 6
	ld a,(tk_n)
	or a
	jr z,4F
	ld b,a
3:	ld c,(hl)
	inc hl
	ld a,(hl)
	inc hl
	push hl
	ld h,c
	ld l,a
	xor a
	srl h
	rr l
	rra
	ex de,hl
	ld (hl),d
	inc hl
	ld (hl),e
	inc hl
	ld (hl),a
	inc hl
	ex de,hl
	pop hl
	djnz 3B
4:	ld a,(tk_t)			; DE: its place: TK_AT + 6 t (+ TK_N 6 odd)
	ld l,a
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	add hl,hl
	ld de,TK_AT
	add hl,de
	ld a,(tk_b)
	or a
	jr z,5F
	ld de,TK_N * 6
	add hl,de
5:	ex de,hl
	push ix
	ld ix,tk_buf + 3		; its n + 2 rows: the one above it from tk_buf + 3
	ld a,(tk_n)
	add a,2
.row	push af
	ld a,(ix - 3)			; V: the 3 rows' dots
	or (ix + 0)
	or (ix + 3)
	ld (tk_d),a
	ld a,(ix - 2)
	or (ix + 1)
	or (ix + 4)
	ld (tk_d + 1),a
	ld a,(ix - 1)
	or (ix + 2)
	or (ix + 5)
	ld (tk_d + 2),a
	ld hl,tk_d			; the mask: V, V a dot right (tk_e), V a dot left
	ld a,(hl)
	srl a
	ld (tk_e),a
	inc hl
	ld a,(hl)
	rra
	ld (tk_e + 1),a
	inc hl
	ld a,(hl)
	rra
	ld (tk_e + 2),a
	ld a,(tk_d + 2)
	add a,a
	ld c,a
	ld a,(tk_d + 1)
	rla
	ld b,a
	ld a,(tk_d)
	rla
	ld hl,tk_d
	or (hl)
	ld hl,tk_e
	or (hl)
	ld (de),a
	inc de
	ld a,b
	ld hl,tk_d + 1
	or (hl)
	ld hl,tk_e + 1
	or (hl)
	ld (de),a
	inc de
	ld a,c
	ld hl,tk_d + 2
	or (hl)
	ld hl,tk_e + 2
	or (hl)
	ld (de),a
	inc de
	ex de,hl
	ld a,(ix + 0)			; its picture
	ld (hl),a
	inc hl
	ld a,(ix + 1)
	ld (hl),a
	inc hl
	ld a,(ix + 2)
	ld (hl),a
	inc hl
	ex de,hl
	inc ix
	inc ix
	inc ix
	pop af
	dec a
	jp nz,.row
	pop ix
	ld a,(tk_b)
	inc a
	ld (tk_b),a
	cp 2
	jp nz,.par
	ld a,(tk_n)			; t past its rows
	add a,2
	ld b,a
	ld a,(tk_t)
	add a,b
	ld (tk_t),a
	pop hl
	ld de,4
	add ix,de
	ld a,l
	cp low (tk_t0 + 8)
	jp nz,.frame
	BANK GAME_BANK
	ret
tk_t:		ds 1
tk_n:		ds 1
tk_b:		ds 1
tk_d:		ds 3
tk_e:		ds 3
tk_buf:		ds 17 * 3

; (the moved pictures' rows by turns: none here)
zz_make:	ret

