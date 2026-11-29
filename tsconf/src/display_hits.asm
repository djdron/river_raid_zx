; The collisions the DLI reads, without the scanlines' registers (river_raid/port/src/display.cpp,
; Game::displaySimple; docs/DLI_REMOVAL.md in the C++ port). Each sprite's rows are where the
; game put them (dh_desc): the scanlines where its collisions happen are worked out once a
; frame (dh_lists); an object's at its reads, against its rows in ds_objs (dh_obj). A read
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
	ld hl,HIT			; B510: none
	ld b,9
	ld a,$FF
1:	ld (hl),a
	inc hl
	djnz 1B
	ld ix,dh_desc + DH_TANK
	ld de,sp_edge
	ld hl,HIT_TANK_AT_EDGE
	ld a,1				; (the edge's gaps)
	call .pf
	ld ix,dh_desc + DH_PLANE
	ld de,sp_bank
	ld hl,HIT_PLANE_BANK
	ld a,2				; (the bank's)
	call .pf
	ld ix,dh_desc + DH_MISSILE
	ld de,sp_under
	ld hl,HIT_MISSILE_BANK
	ld a,3				; (both)
	call .pf
	ld ix,dh_desc + DH_BULLET
	ld de,sp_under
	ld hl,HIT_BULLET_BANK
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

; NZ: sprites IX and IY touch on a scanline both have (IX: A, any size: the missile's; IY:
; B, single)
dh_pair:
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
	ld e,(iy + 2)
	cp e
	jr nc,.l
	ld e,a
.l	ld a,d
	cp e
	jr nc,.no
	call dh_bits			; the first's dots
	jr z,.n
	ld c,a
	push ix
	push iy
	pop ix				; (IX: the second)
	ld a,d
	call dh_bits
	pop ix
	jr z,.n
	ld l,c
	ld c,a
	call hit_test
	ret nz
.n	inc d
	jr .l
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
; else ov_exp2's, ov_exp4's pages; past its bytes HT_ZERO). The playfield's clocks (32-223)
; only where the boxes reach past them: masks of A's two bytes (hit_test's .m0, .m1).
HT_ZERO		equ $0A			; a page of zeros
HT_LO		equ $10			; + D (1-7): a byte shifted right D
HT_IDENT	equ $18			; a byte as it is (D = 0)
HT_HI		equ $18			; + D (1-7): what a byte shifted right D leaves for the next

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
; B's (from D, E wide) don't meet on the playfield; else hit_test set up for them
hit_setup:
	ld (hit_size),a
	ld a,d				; the boxes first: B's start before A's end, A's before B's
	sub b
	jr c,1F
	cp c
	jr nc,.none
	jr 2F
1:	neg
	cp e
	jr nc,.none
2:	ld a,b				; H: the window's end (the earliest)
	add a,c
	jr nc,1F
	ld a,255
1:	ld h,a
	ld a,d
	add a,e
	jr nc,1F
	ld a,255
1:	cp h
	jr c,1F
	ld a,h
1:	ld h,a
	ld a,b				; L: its start (the latest)
	cp d
	jr nc,1F
	ld a,d
1:	ld l,a
	ld a,$FF			; A's masks: none, unless the window reaches past the playfield
	ld (hit_test.m0 + 1),a
	ld (hit_test.m1 + 1),a
	ld a,h
	cp 225
	jr nc,.clip
	ld a,l
	cp 32
	jr c,.clip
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
; The window L-H past the playfield's clocks: cut to them (none left: Z), A's bytes' masks
.clip	ld a,h
	cp 224
	jr c,1F
	ld h,224
1:	ld a,l
	cp 32
	jr nc,1F
	ld l,32
1:	ld a,l
	cp h
	jr nc,.none
	ld (hit_win),hl
	ld a,d				; K (signed), A's byte K's first clock: B + 8K
	sub b
	sra a
	sra a
	sra a
	ld l,a
	add a,a
	sbc a,a
	ld h,a
	add hl,hl
	add hl,hl
	add hl,hl
	ld a,b
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	call .mask
	ld (hit_test.m0 + 1),a
	ld a,l				; (HL + 8: K + 1's)
	add a,8
	ld l,a
	jr nc,1F
	inc h
1:	call .mask
	ld (hit_test.m1 + 1),a
	jr .go
; A: the bits of the 8 clocks from HL inside the window (hit_win: L, H)
.mask	push hl
	push de
	push bc
	ld bc,(hit_win)
	ld e,8
1:	ld a,h				; outside 0-255: not inside
	or a
	scf
	jr nz,2F
	ld a,l
	cp c
	jr c,2F
	cp b
	ccf
2:	rl d
	inc hl
	dec e
	jr nz,1B
	ld a,d
	cpl
	pop bc
	pop de
	pop hl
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
.m1	and $FF
	ld l,c
.hi	ld h,0
	and (hl)			; with what B's leaves for K + 1
	ld c,a
.lo	ld h,0
	ld a,(hl)			; B's in K
	and b
.m0	and $FF
	or c
	ret

; ------------------------------------------------------------------------------------------
; A sprite's row against the playfield of line bm_line, as the C++ port's spanTouches: the
; row's first and last dots (bits D, position E, size A) against the line's edge pixels
; (sp_edge: brown), bank pixels (sp_bank: green) or either (sp_under); between them is a
; touch, no dot by dot. A line is its numbers (spans.asm): its water's gaps (eg_*) and the
; gaps between its bank's runs (bg_*); the edge is in the latter, outside the former.
; A = 1 (NZ): touched, else 0.
sp_edge:
	call sp_ends
	ret z
	call sp_line
	jp ln_edge
sp_bank:
	call sp_ends
	ret z
	call sp_line
	jp ln_bank
sp_under:
	call sp_ends
	ret z
	call sp_line
	jp ln_under

; C: the row's first dot's clock, B: past its last (bits D, position E, size A: a dot 1, 2
; or 4 clocks for GTIA's 0 or 2, 1, 3; edge_lo, edge_hi); Z (A = 0): no dots, or past clock 255
sp_ends:
	ld b,a
	ld a,d
	or a
	ret z
	ld l,a
	ld h,high edge_lo
	ld c,(hl)
	inc h
	ld a,(hl)
	bit 0,b
	jr z,1F
	add a,a
	sla c
	bit 1,b
	jr z,1F
	add a,a
	sla c
1:	add a,e				; (its end past 255: 255)
	jr nc,2F
	ld a,255
2:	ld b,a
	ld a,c
	add a,e
	jr c,3F
	ld c,a
	or 1
	ret
3:	xor a
	ret

; L: line bm_line's index in the lines' numbers (a river line)
sp_line:
	ld a,(bm_line)
	sub RIVER_FIRST
	ld hl,span_top
	add a,(hl)
	ld l,a
	ret

; Clocks C to B (B past the last) against line L's numbers: A = 1 (NZ) touched, else 0. Keep
; L, DE. ln_edge: the edge pixels (not inside the water, and on a gap of the bank's); ln_bank:
; the bank's (not inside a gap of its); ln_under: either (not inside the water). Only the
; playfield's clocks (32-223) count.
ln_edge:
	call ln_clip
	ret z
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
ln_bank:
	call ln_clip
	ret z
	LN_INSIDE bg_e1, bg_e3, ln_no
ln_yes:	ld a,1
	or a
	ret
ln_under:
	call ln_clip
	ret z
	LN_INSIDE eg_e1, eg_e3, ln_no
	jr ln_yes
; C, B cut to the playfield's clocks; Z: none left
ln_clip:
	ld a,c
	cp 32
	jr nc,1F
	ld c,32
1:	ld a,b
	cp 225
	jr c,1F
	ld b,224
1:	ld a,c
	cp b
	ccf
	sbc a,a
	inc a				; (A = 1: some left, else 0)
	ret
