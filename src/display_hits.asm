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

; The sprites (10 bytes each): their rows' base (low byte; a row of line L at base + L: the
; ROM's shape, as prepare puts it into player-missile memory, from the first line), mask
; (turned to the dots' places at the top already: the missiles' rows are all set), the
; end of its rows (dh_lists: the line after the last, past 255 255), X, size, sprite (collide's), first line, rows, clocks wide, the base's high byte
DH_SIZE		equ 10
DH_SHELL	equ 0
DH_TANK		equ DH_SIZE
TKC_LAST	equ tk_cache		; dh_pf's, the tank on the bank road (it rides with the river,
TKC_N		equ tk_cache + 1	; its lines the same): its last line's record, its lines in
TKC_H2		equ tk_cache + 2	; it (from its last up; place_tank: none), the bank gaps'
TKC_L2		equ tk_cache + 3	; extents there (gap 2's greatest end, least start; gap 4's)
TKC_H4		equ tk_cache + 4
TKC_L4		equ tk_cache + 5
TKR_KEY		equ tk_result		; dh_sprites', the tank on the bank road's touch of the
TKR_RES		equ tk_result + 4	; edge by its key (cut, its first line, its rows, X; place_tank
					; $FF: none) and kind (0 it, 1 none, $FF not known)
DH_PLANE	equ 2 * DH_SIZE
DH_MISSILE	equ 3 * DH_SIZE
DH_BULLET	equ 4 * DH_SIZE
dh_template:
	db 0, $FF, 0, 0, 0, 0, 0, 16, 8, 0	; the shell 16 rows from shellY,
	db 0, $FF, 0, 0, 0, 1, 0, 11, 8, 0	; the tank 11 from tankY,
	db 0, $FF, 0, 0, 0, 2, $AA, 14, 8, 0	; the plane 14 from $AA,
	db 0, $C0, 0, 0, 1, 4, 0, 1, 4, 0	; the missile (M0, double: $03 turned 6) its row,
	db 0, $80, 0, 0, 0, 6, 0, 8, 2, 0	; the bullet (M2's bit 5 turned 2) 8 below bulletY
dh_template_end:
dh_ones:	db $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF	; the missiles' rows: all set

; At the frame's start: the other sprites' descriptors (their rows, boxes, positions)
dh_lists:
	ld a,(dh_template + DH_SHELL + 7)	; the rows: the template's (cleared below if
	ld (dh_desc + DH_SHELL + 7),a	; none; the fields that stay: dh_init)
	ld a,(dh_template + DH_TANK + 7)
	ld (dh_desc + DH_TANK + 7),a
	ld a,(dh_template + DH_PLANE + 7)
	ld (dh_desc + DH_PLANE + 7),a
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
	ld ix,dh_desc + DH_PLANE
	ld a,(PLANE_FRAME)
	ld hl,ROM_PLANE_SHAPE
	call dh_shape
	ld ix,dh_desc + DH_MISSILE
	ld de,dh_ones
	call dh_base
	ld ix,dh_desc + DH_BULLET
	ld de,dh_ones
	call dh_base
	ld a,(pm_empty)			; a reset cleared them, no prepare since: none
	or a
	jr z,1F
	xor a
	ld (dh_desc + DH_SHELL + 7),a
	ld (dh_desc + DH_TANK + 7),a
	ld (dh_desc + DH_PLANE + 7),a
	ld (dh_desc + DH_MISSILE + 7),a
	ld (dh_desc + DH_BULLET + 7),a
1:	ld ix,dh_desc			; each one's end (dh_end)
	ld b,5
	ld de,DH_SIZE
2:	call dh_end
	ld (ix + 2),a
	add ix,de
	djnz 2B
	ret

; At the start: the sprites' fields that stay (dh_lists sets the others every frame)
dh_init:
	ld hl,dh_template
	ld de,dh_desc
	ld bc,dh_template_end - dh_template
	ldir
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
	ld de,dh_pf.tbank
	ld b,high edge_lo
	ld a,2
	call .pf
	ld ix,dh_desc + DH_MISSILE	; (size 1: the dots doubled)
	ld hl,HIT_MISSILE_BANK
	ld de,dh_pf.tunder
	ld b,high edge2_lo
	ld a,3
	call .pf
	ld ix,dh_desc + DH_BULLET
	ld hl,HIT_BULLET_BANK
	ld de,dh_pf.tunder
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
; the river (it rides with it), the same picture, the same
tk_edge:
	ld ix,dh_desc + DH_TANK
	ld a,(ix + 7)			; (an empty sprite: none, as dh_pf's)
	or a
	ret z
	ld c,a				; C: its rows, B: its first line
	ld b,(ix + 6)
	ld a,b				; cut at the river's ends: its line in the key (D 1), else its
	cp RIVER_FIRST			; first line's record (D 0: the same while it rides)
	jr c,1F
	add a,c
	cp RIVER_FIRST + RIVER_LINES + 1
	jr nc,1F
	ld a,(span_top)
	add a,b
	ld e,a
	ld d,0
	jr 2F
1:	ld e,b
	ld d,1
2:	ld hl,TKR_KEY
	ld a,d
	cp (hl)
	jr nz,.new
	inc hl
	ld a,e
	cp (hl)
	jr nz,.new
	inc hl
	ld a,c
	cp (hl)
	jr nz,.new
	inc hl
	ld a,(ix + 3)
	cp (hl)
	jr nz,.new
	call .res
	ld a,(hl)
	inc a
	jr z,.test			; (not known)
	dec a
	ret nz				; (none)
	ld (HIT_TANK_AT_EDGE),a
	ret
.new	ld hl,TKR_KEY			; another key: no kind's known
	ld (hl),d
	inc hl
	ld (hl),e
	inc hl
	ld (hl),c
	inc hl
	ld a,(ix + 3)
	ld (hl),a
	ld b,8
	ld a,$FF
3:	inc hl
	ld (hl),a
	djnz 3B
.test	ld de,dh_pf.tedge		; (dh_pf: the test, the dots' table by the size, the gaps for
	ld b,high edge_lo		; the box)
	ld a,1
	call dh_pf
	ld a,1
	jr z,4F
	xor a
	ld (HIT_TANK_AT_EDGE),a
4:	ld c,a
	call .res
	ld (hl),c
	ret
.res	ld a,(TANK_KIND)		; HL: its kind's
	and 7
	add a,low TKR_RES
	ld l,a
	ld h,high TKR_RES
	ret
	assert high tk_result == high (tk_result + 11)

; NZ: sprites IX and IY touch on a scanline both have (IX: A, any size: the missile's; IY:
; B, single). IX and IY spent: each row's pointer there, the masks patched in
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
	ld a,(ix + 1)			; the masks
	ld (.m1 + 1),a
	ld a,(iy + 1)
	ld (.m2 + 1),a
	ld a,d				; IY: the second's row on line D, IX: the first's
	add a,(iy + 0)
	ld l,a
	ld a,(iy + 9)
	adc a,0
	ld h,a
	push hl
	ld a,d
	add a,(ix + 0)
	ld l,a
	ld a,(ix + 9)
	adc a,0
	ld h,a
	push hl
	pop ix
	pop iy
.l	ld a,(ix + 0)			; the first's dots
.m1	and 0
	jr z,.n
	ld l,a
	ld a,(iy + 0)			; the second's
.m2	and 0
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
	ld (ix + 9),h
	ret

; The end of sprite IX's rows (the line after the last; past 255: 255)
dh_end:
	ld a,(ix + 6)
	add a,(ix + 7)
	ret nc
	ld a,255
	ret

; Sprite IX's bits on line A, at the top (Z: none). D kept.
dh_bits:
	add a,(ix + 0)
	ld l,a
	ld a,(ix + 9)
	adc a,0
	ld h,a
	ld a,(hl)
	and (ix + 1)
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
	ld a,c
	sra a
	sra a
	sra a
	ld c,a				; A's bytes K and K + 1: their pages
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

; NZ: A's byte L and B's byte C meet (hit_setup's pages and masks). Keeps DE, IX, IY.
hit_test:
.pk	ld h,0
	ld b,(hl)			; A's byte K
.pk1	ld h,0
	ld a,(hl)			; and K + 1
	ld l,c
.hi	ld h,0
	and (hl)			; with what B's leaves for K + 1
	ld c,a
.lo	ld h,0
	ld a,(hl)			; B's in K
	and b
	or c
	ret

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
