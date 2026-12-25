; The collisions the DLI reads, without the scanlines' registers (river_raid/port/src/display.cpp,
; Game::displaySimple; docs/DLI_REMOVAL.md in the C++ port). Each sprite's rows are where the
; game put them (dh_desc): the scanlines where its collisions happen are worked out once a
; frame (dh_lists); an object's at its reads, against its rows (dh_obj). A read
; counts a collision if its scanline is between the last HITCLR's (ds_cleared) and its own.

; (ln_*) To `ins` if clocks C to B are inside one of line L's two gaps (g1: its start,
; then its end a page on; g2 the same)
	macro LN_INSIDE g1, g2, ins
	ld h,high g1
	ld a,c
	cp (hl)
	jr c,1F
	inc h
	ld a,(hl)
	cp b
	jr nc,ins
1:	ld h,high g2
	ld a,c
	cp (hl)
	jr c,2F
	inc h
	ld a,(hl)
	cp b
	jr nc,ins
2:
	endm

; The sprites (9 bytes each): their rows' base (a row of line L at base + L: the ROM's shape
; from the first line; the missiles' rows their dots, dh_mrow, dh_brow), its high byte, the
; end of its rows (dh_lists: the line after the last, past 255 255), X, size, sprite
; (collide's), first line, rows, clocks wide
DH_SIZE		equ 9
KIND_JET	equ 7			; the first live kind (display: explosions 2-6, no collisions)
DH_SHELL	equ 0
DH_TANK		equ DH_SIZE
TKC_LAST	equ tk_cache		; dh_pf's, the tank on the bank road (it rides with the river,
TKC_N		equ tk_cache + 1	; its lines the same): its last line's record, its lines in
TKC_H2		equ tk_cache + 2	; it (from its last up; place_tank: none), the bank gaps'
TKC_L2		equ tk_cache + 3	; extents there (gap 2's greatest end, least start; gap 4's)
TKC_H4		equ tk_cache + 4
TKC_L4		equ tk_cache + 5
TKR_KEY		equ tk_result		; dh_sprites', the tank on the bank road's touch of the
TKR_RES		equ tk_result + 1	; edge by its X (while it is all on the river: its lines the
					; same, it rides with it; $FF: none, place_tank's) and kind
					; (its first row that touches + 1, $FE none, $FF not known)
DH_PLANE	equ 2 * DH_SIZE
DH_MISSILE	equ 3 * DH_SIZE
DH_BULLET	equ 4 * DH_SIZE
dh_template:
	db 0, 0, 0, 0, 0, 0, 0, 16, 8	; the shell 16 rows from shellY,
	db 0, 0, 0, 0, 0, 1, 0, 11, 8	; the tank 11 from tankY,
	db 0, 0, 0, 0, 0, 2, $AA, 14, 8	; the plane 14 from $AA,
	db 0, 0, 0, 0, 1, 4, 0, 1, 4	; the missile (double: 2 dots, at the top) its row,
	db 0, 0, 0, 0, 0, 6, 0, 8, 2	; the bullet (1 dot, at the top) 8 below bulletY
dh_template_end:
dh_mrow:	db $C0				; the missile's row: its dots
dh_brow:	db $80, $80, $80, $80, $80, $80, $80, $80	; the bullet's

; At the frame's start: the other sprites' descriptors (their rows, boxes, positions)
dh_lists:
	ld a,(dh_template + DH_SHELL + 7)	; the rows: the template's (cleared below if
	ld (dh_desc + DH_SHELL + 7),a	; none; the fields that stay: dh_init)
	ld a,(dh_template + DH_TANK + 7)
	ld (dh_desc + DH_TANK + 7),a
	ld a,(dh_template + DH_MISSILE + 7)
	ld (dh_desc + DH_MISSILE + 7),a
	ld a,(dh_template + DH_BULLET + 7)
	ld (dh_desc + DH_BULLET + 7),a
	ld a,(SHELL_X)
	ld (dh_desc + DH_SHELL + 3),a
	ld a,(SHELL_Y)
	ld (dh_desc + DH_SHELL + 6),a
	ld a,(TANK_X)
	ld (dh_desc + DH_TANK + 3),a
	ld a,(TANK_Y)
	ld (dh_desc + DH_TANK + 6),a
	ld a,(PLANE_X)
	ld (dh_desc + DH_PLANE + 3),a
	add a,4
	ld (dh_desc + DH_BULLET + 3),a
	ld a,(MISSILE_X)
	ld (dh_desc + DH_MISSILE + 3),a
	ld a,(MISSILE_Y)
	ld (dh_desc + DH_MISSILE + 6),a
	cp $1C
	jr nc,1F
	xor a
	ld (dh_desc + DH_MISSILE + 7),a
1:	ld a,(MISSILE_X)		; (no position: its bits clear)
	or a
	jr nz,1F
	ld (dh_desc + DH_MISSILE + 7),a
1:	ld a,(BULLET_Y)
	cp 2
	jr nc,2F
	xor a
	ld (dh_desc + DH_BULLET + 7),a
	jr 3F
2:	dec a
	cp $1B
	jr nc,1F
	ld a,$1B
1:	inc a
	ld (dh_desc + DH_BULLET + 6),a
3:	ld ix,dh_desc + DH_SHELL	; the rows: the shapes of the frames prepare drew
	ld a,(SHELL_FRAME)
	ld hl,ROM_SHELL_SHAPE
	call dh_shape
	ld ix,dh_desc + DH_TANK
	ld a,(TANK_KIND)
	ld hl,ROM_TANK_SHAPE
	call dh_shape
	ld a,(dh_pok)			; the plane's (its line the template's): kept while its frame
	or a				; is (dh_pfr; none since a reset cleared its rows: dh_pok)
	ld a,(PLANE_FRAME)
	ld hl,dh_pfr
	jr z,1F
	cp (hl)
	jr z,2F
1:	ld (hl),a
	ld ix,dh_desc + DH_PLANE
	ld a,(dh_template + DH_PLANE + 7)
	ld (ix + 7),a
	ld a,1
	ld (dh_pok),a
	ld a,(hl)
	ld hl,ROM_PLANE_SHAPE
	call dh_shape
2:
	dup 2, k			; (dh_base's, here: by their addresses)
	ld a,(dh_desc + DH_MISSILE + k * DH_SIZE + 6)
	ld e,a
	ld d,0
	if k
	ld hl,dh_brow
	else
	ld hl,dh_mrow
	endif
	or a
	sbc hl,de
	ld (dh_desc + DH_MISSILE + k * DH_SIZE),hl
	edup
	assert DH_BULLET == DH_MISSILE + DH_SIZE
	ld a,(pm_empty)			; a reset cleared them, no prepare since: none
	or a
	jr z,1F
	xor a
	ld (dh_pok),a
	ld (dh_desc + DH_SHELL + 7),a
	ld (dh_desc + DH_TANK + 7),a
	ld (dh_desc + DH_PLANE + 7),a
	ld (dh_desc + DH_MISSILE + 7),a
	ld (dh_desc + DH_BULLET + 7),a
1:
	dup 5, k			; each one's end (dh_end's, here)
	ld hl,dh_desc + k * DH_SIZE + 7
	ld a,(dh_desc + k * DH_SIZE + 6)
	add a,(hl)
	jr nc,1F
	ld a,255
1:	ld (dh_desc + k * DH_SIZE + 2),a
	edup
	ret

; At the start: the sprites' fields that stay (dh_lists sets the others every frame)
dh_init:
	ld hl,dh_template
	ld de,dh_desc
	ld bc,dh_template_end - dh_template
	ldir
	xor a
	ld (dh_pok),a
	ret

; At the frame's start the other sprites' collisions with the bank and each other, as plain
; geometry (anywhere on their rows): HIT 0 where they touch. P1PF the tank and the edge, P2PF
; the plane and the bank, M0PF and M2PF the missile and the bullet and either, P2PL the plane
; and the shell, M0PL the missile and the plane.
dh_sprites:
	ld hl,$FFFF			; B510: none
	ld (HIT),hl
	ld (HIT + 2),hl
	ld (HIT + 4),hl
	ld (HIT + 6),hl
	ld (HIT + 7),hl
	ld a,(TANK_FIRES)		; the tank on the bank road only (fires: drives to the edge,
	rla				; stops there); the one on a bridge never reads it (C++ too)
	call c,tk_edge
	ld ix,dh_desc + DH_PLANE
	ld hl,HIT_PLANE_BANK
	ld a,2
	call .pf
	ld ix,dh_desc + DH_MISSILE	; (size 1: the dots doubled)
	ld hl,HIT_MISSILE_BANK
	ld b,high edge2_lo
	ld a,3
	call .pf
	ld ix,dh_desc + DH_BULLET
	ld hl,HIT_BULLET_BANK
	ld b,high edge_lo
	ld a,3
	call .pf
	ld ix,dh_desc + DH_PLANE
	ld iy,dh_desc + DH_SHELL
	call dh_pair
	jr z,1F
	xor a
	ld (HIT_PLANE_SHELL),a
1:	ld ix,dh_desc + DH_MISSILE
	ld iy,dh_desc + DH_PLANE
	call dh_pair
	ret z
	xor a
	ld (HIT_MISSILE_PLANE),a
	ret
.pf	push hl
	call dh_pf
	pop hl
	ret z
	ld (hl),0
	ret

; The tank's touch of the edge (dh_pf), kept by its key and kind: standing, on the same lines of
; the river (it rides with it), the same picture, the same rows; kept as its first row that
; touches (from its top, + 1; none: $FE), so that cut at the river's end (its top rows seen, the
; rest on no line: none there, as the C++ port's) it touches if that row is seen. Cut at the
; river's start (its bottom rows seen) not kept
tk_edge:
	ld ix,dh_desc + DH_TANK
	ld a,(ix + 7)			; (an empty sprite: none, as dh_pf's)
	or a
	ret z
	ld c,a				; C: its rows seen, E: 1 cut at the river's end
	ld e,0
	ld a,(ix + 6)
	cp RIVER_FIRST
	jr c,.top
	cp RIVER_FIRST + RIVER_LINES
	ret nc				; (none seen)
	ld b,a
	add a,c
	cp RIVER_FIRST + RIVER_LINES + 1
	jr c,1F
	ld a,RIVER_FIRST + RIVER_LINES
	sub b
	ld c,a
	inc e
1:	ld a,(TANK_X)			; another X: no kind's known
	ld hl,TKR_KEY
	cp (hl)
	jr nz,.new
	call .res
	ld a,(hl)
	inc a
	jr z,.test			; (not known)
	dec a				; its row seen: it touches
	cp c
	jr z,2F
	ret nc
2:	xor a
	ld (HIT_TANK_AT_EDGE),a
	ret
.top	inc e
	ld a,$FF
	ld (TKR_KEY),a
	jr .test
.new	ld (hl),a
	ld b,8
	ld a,$FF
3:	inc hl
	ld (hl),a
	djnz 3B
.test	push de
	ld a,1				; (dh_pf: the tank's test)
	call dh_pf
	pop de
	ld a,$FE
	jr z,4F
	xor a
	ld (HIT_TANK_AT_EDGE),a
	exx				; (dh_pf's B': the rows left at the one that touches, its own
	ld a,b				; with them)
	exx
	neg
	add a,(ix + 7)
	inc a
4:	dec e				; (cut: not kept)
	ret z
	ld c,a
	call .res
	ld (hl),c
	ret
.res	ld a,(TANK_KIND)		; HL: its kind's
	and 7
	add a,low TKR_RES
	ld l,a
	ld h,high TKR_RES
	ret
	assert high tk_result == high (tk_result + 8)

; NZ: sprites IX and IY touch on a scanline both have (IX: A, any size: the missile's; IY:
; B, single). IX and IY spent: each row's pointer there
dh_pair:
	ld a,(ix + 7)			; (an empty sprite: none)
	or a
	ret z
	ld a,(iy + 7)
	or a
	ret z
	ld b,(ix + 3)			; their boxes' clocks
	ld c,(ix + 8)
	ld d,(iy + 3)
	ld e,(iy + 8)
	ld a,(ix + 4)
	call hit_setup
	ret z
	ld a,(ix + 6)			; their lines: from the later first
	cp (iy + 6)
	jr nc,1F
	ld a,(iy + 6)
1:	ld d,a
	ld a,(ix + 2)			; to the earlier end
	cp (iy + 2)
	jr c,2F
	ld a,(iy + 2)
2:	sub d
	jr c,.no
	jr z,.no
	ld e,a				; E: the lines both have
	ld a,d				; IY: the second's row on line D, IX: the first's
	add a,(iy + 0)
	ld l,a
	ld a,(iy + 1)
	adc a,0
	ld h,a
	push hl
	ld a,d
	add a,(ix + 0)
	ld l,a
	ld a,(ix + 1)
	adc a,0
	ld h,a
	push hl
	pop ix
	pop iy
.l	ld a,(ix + 0)			; the first's dots
	or a
	jr z,.n
	ld l,a
	ld a,(iy + 0)			; the second's
	or a
	jr z,.n
	ld c,a
	call hit_test
	ret nz
.n	inc ix
	inc iy
	dec e
	jr nz,.l
.no	xor a
	ret

; Sprite IX's rows: frame A's shape from pointer table HL (as prepare: 2 * A & $FF)
dh_shape:
	add a,a
	add a,l
	ld l,a
	jr nc,1F
	inc h
1:	ld e,(hl)
	inc hl
	ld d,(hl)
	ld a,d				; the empty shape (ROM_SHAPES: no dots): no rows, so that
	cp high ROM_SHAPES		; every collision of the sprite's is none at once
	jr nz,dh_base
	ld a,e
	or a
	jr nz,dh_base
	ld (ix + 7),a
	ret
	assert low ROM_SHAPES == 0
; Sprite IX's rows from DE on its first line: base = DE - the first line
dh_base:
	ld l,(ix + 6)
	ld h,0
	ex de,hl
	or a
	sbc hl,de
	ld (ix + 0),l
	ld (ix + 1),h
	ret

; Sprite IX's bits on line A, at the top (Z: none). D kept.
dh_bits:
	add a,(ix + 0)
	ld l,a
	ld a,(ix + 1)
	adc a,0
	ld h,a
	ld a,(hl)
	or a
	ret

	ifndef DH_PF_APART		; dh_pf (dh_pf.asm): here, or apart (the Next: page 12,
	include "dh_pf.asm"		; river_raid.asm)
	endif

; NZ: sprite IX touches the current object's rows (display: ds_rowp, the first on the
; scanline of X = ds_counter, ds_rows of them going down in memory, at the slot's X and size: IY + 22, + 33), bit
; by bit on the scanlines both have, after their clocks
dh_obj:
	ld a,(ix + 7)			; (no rows)
	or a
	ret z
	ld e,(ix + 2)			; the lines first (most objects are on none of the sprite's):
	ld a,(ds_l2)			; to min(the sprite's end, the object's: ds_l2, display)
	cp e
	jr nc,1F
	ld e,a
1:	ld a,(ds_l1)			; from max(the object's first, the sprite's)
	ld d,(ix + 6)
	cp d
	jr c,1F
	ld d,a
1:	ld a,d
	cp e
	jr nc,.no
	push de
	ld a,(iy + 33)			; then their boxes' clocks (IY: the slot's fields, display): the object's 8, 16 or 32 from its X,
	and 3				; the sprite's from its
	ld c,8
	rra
	jr nc,1F
	ld c,16
	or a
	jr z,1F
	ld c,32
1:	ld b,(iy + 22)
	ld d,(ix + 3)
	ld e,(ix + 8)
	ld a,(iy + 33)
	call hit_setup
	pop de
	ret z
	ld a,d
.l	cp e
	jr nc,.no
	ld hl,ds_l1			; the object's row there: (the first) - (line - first)
	sub (hl)
	ld c,a
	ld b,0
	ld hl,(ds_rowp)
	or a
	sbc hl,bc
	ld a,(hl)
	or a
	jr z,.n
	ld c,a
	ld a,d				; the sprite's
	call dh_bits
	jr z,.n
	ld l,c
	ld c,a
	call hit_test
	ret nz
.n	inc d
	ld a,d
	jr .l
.no	xor a
	ret

; ------------------------------------------------------------------------------------------
; The collisions' test, for any two (an object and a sprite, two sprites): A's dots (any
; size) where they are, B's (a single sprite's byte, in every test) moved by the clocks between
; them: D = (B's X - A's X) & 7 bits within A's byte K = (B's X - A's X) >> 3. Nothing is
; worked out a line: the bytes come ready from tables (hit_init) in the Atari's RAM nothing
; else uses ($0A00, $1100-$1FFF): B's byte shifted right D (page HT_LO + D) and its spill
; into the next byte (HT_HI + D); A's bytes K and K + 1 (a single's: the byte itself, HT_IDENT,
; else ov_exp2's, ov_exp4's pages; past its bytes HT_ZERO). Anywhere, not cut to the playfield
; (the C++ port's spritesTouch).
HT_ZERO		equ high ATARI + $0A	; a page of zeros
HT_LO		equ high ATARI + $10	; + D (1-7): a byte shifted right D
HT_IDENT	equ high ATARI + $18	; a byte as it is (D = 0)
HT_HI		equ high ATARI + $18	; + D (1-7): what a byte shifted right D leaves for the next

; At the start (the Atari's RAM in; start_attract leaves these pages)
hit_init:
	ld hl,HT_ZERO << 8
1:	ld (hl),0
	inc l
	jr nz,1B
	ld h,HT_IDENT
1:	ld (hl),l
	inc l
	jr nz,1B
	ifdef PN_48K			; (the 48K's: no HT_LO, HT_HI pages: hit_test shifts B's byte)
	ret
	endif
	ld c,1				; D
.d	ld a,HT_LO
	add a,c
	ld d,a
	ld a,HT_HI
	add a,c
	ld e,a
.x	ld h,l				; byte L: H shifted right D, A what falls out
	xor a
	ld b,c
1:	srl h
	rra
	djnz 1B
	ld b,h
	ld h,e
	ld (hl),a
	ld h,d
	ld (hl),b
	inc l
	jr nz,.x
	inc c
	ld a,c
	cp 8
	jr c,.d
	ret

; Z: A's clocks (from B, C wide, size A: as GTIA's, 0 or 2 single, 1 double, 3 quadruple) and
; B's (from D, E wide) don't meet; else hit_test set up for them
hit_setup:
	ld (hit_size),a
	ld a,d				; the boxes first: B's start before A's end, A's before B's
	sub b
	jr c,1F
	cp c
	jr nc,.none
	jr .go
1:	neg
	cp e
	jr nc,.none
.go	ld a,d				; D, K
	sub b
	ld c,a
	and 7
	ifdef PN_48K			; (the 48K's: hit_test's shifts, 7 - D of them skipped)
	ld e,a
	ld a,7
	sub e
	add a,a
	add a,a
	ld (hit_test.sh + 1),a
	else
	jr z,1F
	ld e,a
	add a,HT_LO
	ld (hit_test.lo + 1),a
	ld a,e
	add a,HT_HI
	jr 2F
1:	ld a,HT_IDENT
	ld (hit_test.lo + 1),a
	ld a,HT_ZERO
2:	ld (hit_test.hi + 1),a
	endif
	ld a,c
	sra a
	sra a
	sra a
	ld c,a				; A's bytes K and K + 1: their pages
	ifdef PN_48K			; (the 48K's: no ov_exp4, a quadruple's byte ov_exp2's twice:
	ld a,(hit_size)			; hit_test4)
	cp 3
	jr nz,.n4
	call .p4
	ld (hit_test4.q0 + 1),a
	ld a,e
	ld (hit_test4.q1 + 1),a
	inc c
	call .p4
	ld (hit_test4.q2 + 1),a
	ld a,e
	ld (hit_test4.q3 + 1),a
	ld a,hit_test4 - (hit_test.sw + 2)
	ld (hit_test.sw + 1),a
	or 1
	ret
.n4	xor a
	ld (hit_test.sw + 1),a
	endif
	call .page
	ld (hit_test.pk + 1),a
	inc c
	call .page
	ld (hit_test.pk1 + 1),a
	or 1
	ret
.none	xor a
	ret
; A: A's byte C's page (C signed)
.page	ld a,(hit_size)
	rra
	jr c,1F
	ld a,c				; single: byte 0 itself
	or a
	ld a,HT_IDENT
	ret z
	ld a,HT_ZERO
	ret
1:	rra
	ld a,c
	jr c,1F
	cp 2				; double: 2 bytes from ov_exp2
	ld a,HT_ZERO
	ret nc
	ld a,c
	add a,high ov_exp2
	ret
1:	cp 4				; quadruple: 4 from ov_exp4
	ld a,HT_ZERO
	ret nc
	ld a,c
	add a,high ov_exp4
	ret

	ifdef PN_48K
; A: a quadruple's byte C (signed) by ov_exp2 twice: the page of its half (A), then of its
; quarter in that (E); past its 4: HT_ZERO (ov_exp2's of 0: 0)
hit_setup.p4:
	ld a,c
	cp 4
	jr nc,1F
	ld e,a
	and 1
	add a,high ov_exp2
	push af
	ld a,e
	srl a
	add a,high ov_exp2
	pop de
	ld e,d
	ret
1:	ld a,HT_ZERO
	ld e,high ov_exp2
	ret
; hit_test's for a quadruple A: its bytes K, K + 1 each by ov_exp2's page of its half (.q0,
; .q2), then of its quarter (.q1, .q3)
hit_test4:
	ld b,l
.q0	ld h,0
	ld l,(hl)
.q1	ld h,0
	ld a,(hl)
	ld l,b
	ld b,a				; A's byte K
.q2	ld h,0
	ld l,(hl)
.q3	ld h,0
	ld a,(hl)			; and K + 1
	jr hit_test.ab
	endif
; NZ: A's byte L and B's byte C meet (hit_setup's pages and masks). Keeps DE, IX, IY.
hit_test:
	ifdef PN_48K
.sw	jr .pk				; (hit_setup's: to hit_test4 for a quadruple)
	endif
.pk	ld h,0
	ld b,(hl)			; A's byte K
.pk1	ld h,0
	ld a,(hl)			; and K + 1
	ifdef PN_48K			; (the 48K's: B's byte shifted right D here, what falls out L)
.ab	ld h,a
	ld a,c
	ld l,0
.sh	jr .s0
.s0	rept 7
	srl a
	rr l
	endr
	and b				; B's in K
	ld c,a
	ld a,l
	and h				; what it leaves for K + 1
	or c
	ret
	else
.ab	ld l,c
.hi	ld h,0
	and (hl)			; with what B's leaves for K + 1
	ld c,a
.lo	ld h,0
	ld a,(hl)			; B's in K
	and b
	or c
	ret
	endif

; ------------------------------------------------------------------------------------------
; A line is its numbers (spans.asm): its water's gaps (eg_*) and the gaps between its bank's
; runs (bg_*); the edge is in the latter, outside the former. Clocks C to B (B past the last)
; against line L's: A = 1 (NZ) on the edge pixels (not inside the water, and on a gap of the
; bank's), else 0 (ds_edge_test; dh_pf: the same for a sprite's rows; the C++ port's
; rowTouches). Keep L, DE. Not cut to the playfield (the objects stay on it).
ln_edge:
	LN_INSIDE eg_e1, eg_e3, ln_no
	ld h,high bg_s2			; on a bank's gap: its start before B, its end after C
	ld a,c
	cp (hl)
	jr nc,1F
	dec h
	ld a,(hl)
	cp b
	jr c,ln_yes
1:	ld h,high bg_s4
	ld a,c
	cp (hl)
	jr nc,ln_no
	dec h
	ld a,(hl)
	cp b
	jr c,ln_yes
ln_no:	xor a
	ret
ln_yes:	ld a,1
	or a
	ret
