; The river part of the display without the DLI's cycles: river_raid/port/src/display.cpp
; (Game::displaySimple, docs/DLI_REMOVAL.md in the C++ port). The DLI's loop (B565-B664) is
; followed by scanlines: X (ds_counter) goes up by one at every STA WSYNC, so the scanline
; drawn while X = c is c - 69 (one more for each scanline the DLI fell behind: ds_slip).
; Which rows each object shows, where each collision read and HITCLR comes, follow from that
; (a schedule, no scanlines gone over): each object's sprite(s) from its rows (ds_obj: its
; slot's own; TS-Conf: its SFILE entry), the collisions from the sprites' rows (display_hits.asm).
; What it leaves: the objects' sprites, the collisions (HIT, the slots' edge flags).


; (display) To `skip` if the object's lines (E to D) and sprite s's (dh_desc) cannot meet
	macro TS_MEET s, skip
	ld a,e
	ld hl,dh_desc + s + 2
	cp (hl)				; the object's first past the sprite's last
	jr nc,skip
	ld a,(dh_desc + s + 6)
	cp d				; the sprite's first past the object's last
	jr nc,skip
	endm

; (collide, display: SHOW 1 the objects' sprites too)
	macro DS_LOOP SHOW
	call dh_lists			; the other sprites' rows, and their collisions
	xor a
	ld (ds_slip),a
	ld (ds_cut),a
	if SHOW
	call obj_off			; (the objects' sprites: ds_obj)
	endif
	call dh_sprites			; HIT: the other sprites' collisions (bank, each other)
	ld a,(dh_desc + DH_BULLET + 6)	; the three's (dh_obj's) least first line: an object above
	ld hl,dh_desc + DH_SHELL + 6	; it meets none of them (TS_MEET's second test for all)
	cp (hl)
	jr c,1F
	ld a,(hl)
1:	ld hl,dh_desc + DH_PLANE + 6
	cp (hl)
	jr c,1F
	ld a,(hl)
1:	ld (.lmin + 1),a
	ld a,(FRAME_COUNT)		; the edge's frames (the slot's parity: .parity, every 16:
	ld b,a				; .woken)
	ld a,(SLOT_PARITY)
	xor b
	ld (.parity + 1),a
	ld a,b
	and $0F
	ld (.woken + 1),a
	ld a,(FIRST_SLOT)
	ld e,a				; IY: the slot's fields where the game keeps them: kind, type
	ld d,0				; (+11), X (+22), size (+33) (no copies); one on per slot; IYL
	ld iy,SLOT_KIND			; the slot's number (SLOT_KIND starting a page)
	add iy,de
	assert low SLOT_KIND == 0

	; Each object at its own slot's y: its rows from X = max(y, $5D) + 3 (the scanline
	; X - 69), row height[type] - (start - y) first (the shapes are kept bottom up), as many
	; as come before X wraps (the river's end). Checked against the DLI's loop it replaces:
	; that never fell behind an object (the C++ port's displayGeometry).
	cp SLOTS
	jp nc,.end
.in
	ifdef PNBUILD
	ld c,(iy + SLOT_Y - SLOT_KIND)	; C: Y (by the kind's: the Pentagon's tables moved)
	ld a,(iy + 0)			; an empty slot (kinds 0, 1: the empty shape): none of it
	cp 2
	jp c,.next
	ld e,a				; E: the kind
	ld a,(iy + SLOT_FLAGS - SLOT_KIND)
	else
	assert low SLOT_Y + SLOTS <= $100 && low SLOT_FLAGS + SLOTS <= $100 && high SLOT_Y == high SLOT_FLAGS
	add a,low SLOT_Y		; Y and the flags (page 0 of the Atari's RAM)
	ld l,a
	ld h,high SLOT_Y
	ld c,(hl)			; C: Y
	add a,SLOT_FLAGS - SLOT_Y
	ld l,a
	ld a,(iy + 0)			; an empty slot (kinds 0, 1: the empty shape): none of it
	cp 2
	jp c,.next
	ld e,a				; E: the kind
	ld a,(hl)
	endif
	ld (ds_flags),a
	ld d,a				; D: the flags
	ld a,c				; the start
	cp $5D
	jr nc,1F
	ld a,$5D
1:	ld b,a				; B: the start
	assert high ROM_OBJECT_HEIGHT == high ROM_SHAPE_OFFSET
	ld h,high ROM_OBJECT_HEIGHT	; (the ROM's tables by type and kind: one page, no carry)
	ld a,(iy + 11)			; the first row (by its type)
	add a,low ROM_OBJECT_HEIGHT
	ld l,a
	ld a,c
	add a,(hl)
	sub b
	cp $80
	jp nc,.next			; (gone above)
	ld c,a				; C: the first row
	ld a,b				; its X: past 255, none from here on
	add a,3
	jp c,.end
	ld (ds_counter),a
	neg				; the rows: before X wraps
	ld b,a
	ld a,c
	inc a
	cp b
	jr c,1F
	jr z,1F
	ld a,b				; (cut there: the last drawn, ds_cut)
	ld (ds_cut),a
1:	ld (ds_rows),a
	ld a,d				; DE: the first row's byte (the shape: mirrored frames + 16)
	and $08
	add a,a
	add a,e				; (the kind)
	add a,low ROM_SHAPE_OFFSET	; (the ROM's table by 8-bit sums: ROM_SHAPES starts a
	ld l,a				; page)
	ld a,c
	add a,(hl)
	ld l,a
	ld a,high ROM_SHAPES
	adc a,0
	ld d,a
	ld e,l
	ld (ds_rowp),de
	assert low ROM_SHAPES == 0
	if SHOW
	call ds_obj			; (its sprite(s))
	endif
	ifndef PNBUILD
	ld a,iyl			; HL: its flags
	add a,low SLOT_FLAGS
	ld l,a
	ld h,high SLOT_FLAGS
	endif
	ld a,(iy + 0)			; P3PF: the edge, only for the kinds that turn at it (8-$0D;
	sub 8				; the others none), into the slot's flags' bit 0; only where
	cp 6				; moveObjects reads it in this frame (its alternate frames:
	jr nc,.off			; slot, frame count and SLOT_PARITY; awake, or every 16 frames
	ld a,(ds_cut)			; woken), and while cut at the river's end (read as its last
	or a				; drawn frame left it); else the bit as it was (the C++
	jr nz,2F			; port's)
	ld a,iyl
.parity	xor 0				; (the frame count's, SLOT_PARITY's)
	rra
	jr c,.flagged
	ld a,(ds_flags)
	and $40
	jr nz,2F
.woken	ld a,0				; (the frame count's low 4 bits)
	or a
	jr nz,.flagged
2:
	ifndef PNBUILD
	push hl
	endif
	call ds_edge_test		; ($02 or 0)
	ifndef PNBUILD
	pop hl
	endif
	or a
	jr z,.off
	ifdef PNBUILD
	set 0,(iy + SLOT_FLAGS - SLOT_KIND)
	else
	set 0,(hl)
	endif
	jr .flagged
.off
	ifdef PNBUILD
	res 0,(iy + SLOT_FLAGS - SLOT_KIND)
	assert SLOT_FLAGS - SLOT_KIND + SLOTS <= 127 && SLOT_Y - SLOT_KIND + SLOTS <= 127
	else
	res 0,(hl)
	endif
.flagged
	ld a,(ds_counter)		; the object's lines, for the three (dh_obj): its first,
	sub $44				; past its last
	ld e,a
	ld a,(ds_rows)			; (X >= $60 and the rows before it wraps: never past
	add a,e				; 256 - $44)
	ld d,a
.lmin	ld a,0				; (above all three: none; the least first line of theirs)
	cp d
	jp nc,.next
	TS_MEET DH_BULLET, 1F		; the bullet, the shell (not a bridge) and the plane against
	ld a,(iy + 0)			; an explosion (kinds 2-6): none (the C++ port's: the game acts on none)
	cp KIND_JET
	jr c,1F
	ld (ds_l1),de			; (dh_obj's: the object's lines)
	assert ds_l2 == ds_l1 + 1
	ld ix,dh_desc + DH_BULLET	; object's first, D: past its last; the sprite's first, +6,
	call dh_obj			; and past its last, +2: dh_obj's own test, without the
	ld de,(ds_l1)			; call)
	jr z,1F
	ld a,iyl
	ld (HIT_BULLET_OBJECT),a
1:	ld a,(ds_flags)
	and $80
	jr nz,1F
	TS_MEET DH_SHELL, 1F
	ld a,(iy + 0)			; (an explosion: none)
	cp KIND_JET
	jr c,1F
	ld (ds_l1),de
	ld ix,dh_desc + DH_SHELL
	call dh_obj
	ld de,(ds_l1)
	jr z,1F
	ld a,iyl
	ld (HIT_SHELL_OBJECT),a
1:	TS_MEET DH_PLANE, .next
	ld a,(iy + 0)			; (an explosion: none)
	cp KIND_JET
	jr c,.next
	ld (ds_l1),de
	ld ix,dh_desc + DH_PLANE
	call dh_obj
	jr z,.next
	ld a,iyl
	ld (HIT_PLANE_OBJECT),a
.next	inc iy
	ld a,iyl
	cp SLOTS
	jp c,.in
.end
	ifdef TEST
	call test_ghost
	endif
	ret
	endm

; display: the game's part (the C++ port's collide) with the objects' sprites made as it goes
; (the C++ port's drawRiver's objects); collide (the Pentagon's, where it has room: its frame
; with no picture) the game's part alone, the same loop (DS_LOOP 0)
display:
	DS_LOOP 1


; The object's rows against the edge (P3PF): A = $02 if a row's span (its first dot to its
; last) meets the edge pixels on its line (ln_edge: the line's numbers), else 0 (the C++ port's
; edgeTouches). Its rows from ds_rowp (going down in memory), the first on the scanline of X =
; ds_counter, ds_rows of them; none past clock 255.
ds_edge_test:
	ld a,iyl			; IX: its slot's es_tab entry (its lines' narrowest water gaps
	add a,low es_idx		; 1 and 2: the object rides with the river, its lines the
	ld l,a				; same; its width; es_idx's)
	ld h,high es_idx
	ld a,(hl)
	ld ixl,a
	ld ixh,high es_tab
	ld a,(iy + 22)			; E: X, D: past its box (never past clock 255: the kinds
	ld e,a				; tested turn at the bank, so they stay on the river)
	add a,(ix + ES_W)
	ld d,a
	ld a,(ds_counter)		; L: the row's line's span record (the objects' rows are all
	sub $44 + RIVER_FIRST		; on the river's lines, the next line's the next), B: the
	ld hl,span_top			; rows left, C: all of them
	add a,(hl)
	ld l,a
	ld a,(ds_rows)
	ld b,a
	ld c,a
	add a,l				; its last line's record: not the entry's, a new one (none of
	dec a				; its lines in it), but for one cut at the river's end (its
	cp (ix + ES_LAST)		; first line the entry's first, its rows no more: its lines
	jr z,1F				; among the entry's, their narrowest gaps no wider)
	ld h,a
	ld a,(ix + ES_LAST)
	sub (ix + ES_N)
	inc a
	cp l
	jr nz,2F
	ld a,c
	cp (ix + ES_N)
	jr z,3F
	jr nc,2F
3:	ld a,(ix + ES_N2)		; gap 2's: its lines from the last up as gap 1's, else (not
	cp (ix + ES_N)			; its lines seen) made again from them when needed
	jr z,1F
	ld (ix + ES_N2),0
	ld (ix + ES_LO2),0
	ld (ix + ES_HI2),$FF
	jr 1F
2:	ld (ix + ES_LAST),h
	ld (ix + ES_N),0
	ld (ix + ES_LO),0
	ld (ix + ES_HI),$FF
	ld (ix + ES_N2),0
	ld (ix + ES_LO2),0
	ld (ix + ES_HI2),$FF
1:	ld a,b				; its lines not in it yet (its first ones: from L on)
	sub (ix + ES_N)
	jr z,.fast
	jr c,.fast
	push hl
	push de
	push bc
	ld (ix + ES_N),c
	ld b,a
	ld e,(ix + ES_LO)
	ld d,(ix + ES_HI)
	ld h,high eg_s2
	call .ext
	ld (ix + ES_LO),e
	ld (ix + ES_HI),d
	pop bc
	pop de
	pop hl
.fast	ld a,e				; the box inside one of them: no edge on any of its lines
	cp (ix + ES_LO)
	jr c,.f2
	ld a,(ix + ES_HI)
	cp d
	jr c,.f2
	xor a
	ret
.f2	ld a,b				; not inside gap 1's: gap 2's (its lines not in it yet: by
	sub (ix + ES_N2)		; gap 1 alone, those of an object off any island never)
	jr z,.f2t
	jr c,.f2t
	push hl
	push de
	push bc
	ld (ix + ES_N2),c
	ld b,a
	ld e,(ix + ES_LO2)
	ld d,(ix + ES_HI2)
	ld h,high eg_s4
	call .ext
	ld (ix + ES_LO2),e
	ld (ix + ES_HI2),d
	pop bc
	pop de
	pop hl
.f2t	ld a,e
	cp (ix + ES_LO2)
	jr c,.row
	ld a,(ix + ES_HI2)
	cp d
	jr c,.row
	xor a
	ret
; B lines from L: gap page H's ends' least into D, the page before's starts' greatest into E
.ext	ld a,(hl)
	cp d
	jr nc,1F
	ld d,a
1:	dec h
	ld a,(hl)
	cp e
	jr c,2F
	ld e,a
2:	inc h
	inc l
	djnz .ext
	ret
.row	ld h,high eg_s2			; first the object's box (X to X + its width) against the
.r1	ld a,(hl)			; line's water gaps (eg_*): inside one, no edge pixel near;
	cp d				; gap 1 first (.row2: gap 2 first): its end past the box,
	jr c,.a2			; its start not after it
	dec h
	ld a,e
	cp (hl)
	inc h
	jr c,.a2
	inc l
	djnz .r1
	xor a
	ret
.a2	ld h,high eg_e3
	ld a,e
	cp (hl)
	jr c,.look
	inc h
	ld a,(hl)
	cp d
	jr nc,.on2			; inside gap 2: the next rows try it first (below)
.look	push de				; else the row's first and last dots against the line's
	push hl				; numbers (ln_edge); DE: the row, ds_rowp less the rows gone
	ld a,c				; (C >= B: no carry)
	sub b
	ld e,a
	ld d,0
	ld hl,(ds_rowp)
	sbc hl,de
	ex de,hl
	pop hl
	ld a,(de)
	or a
	jr z,.next
	push bc
	push hl
	ld a,(iy + 22)			; (X, and the dots' clocks: 1, 2 or 4 a dot, sizes 0 and 2,
	ld (.ex1 + 1),a			; 1, 3: only here)
	ld (.ex2 + 1),a
	ld a,(iy + 33)
	and 3
	ld hl,0				; (NOP NOP)
	rra				; (bit 0: at least double)
	jr nc,2F
	ld l,$87			; (ADD A,A)
	or a				; (and bit 1: quadruple)
	jr z,2F
	ld h,$87
2:	ld (.s1),hl
	ld (.s2),hl
	ld a,(de)			; the row's first and last dots (edge_lo, edge_hi), the
	ld l,a				; clocks from X
	ld h,high edge_lo
	ld a,(hl)
.s1	nop
	nop
.ex1	add a,0
	ld c,a
	inc h
	ld a,(hl)
.s2	nop
	nop
.ex2	add a,0
	ld b,a				; (B: past the last dot)
	pop hl
	call ln_edge			; (the C++ port's edgeTouches: no dot by dot)
	pop bc
	jr z,.next
	pop de
	ld a,$02
	ret
.next	pop de
.row_on	inc l
	djnz .row
.none	xor a
	ret
.row2	ld h,high eg_s4			; gap 2 first (an object stays in its channel: by an island,
.r2	ld a,(hl)			; gap 1 is the other one)
	cp d
	jr c,.b1
	dec h
	ld a,e
	cp (hl)
	inc h
	jr c,.b1
	inc l
	djnz .r2
	xor a
	ret
.b1	ld h,high eg_e1
	ld a,e
	cp (hl)
	jr c,.look
	inc h
	ld a,(hl)
	cp d
	jr nc,.row_on
	jr .look
.on2	inc l
	djnz .row2
	xor a
	ret
	align 4
ds_clocks:	db 8, 16, 8, 32		; (a size's clocks, by its bits 1-0)
	assert low ds_clocks <= $FC

; ds_edge_test's: per slot its object's lines' (from its last up, ES_N of them) narrowest water
; gaps 1 and 2 (the greatest start, the least end); scroll_objects moves them with the slots,
; place_object, restart_checkpoint empty them
ES_LAST		equ 0			; its last line's span record
ES_N		equ 1			; its lines in it
ES_LO		equ 2
ES_HI		equ 3
ES_N2		equ 4			; its lines in gap 2's
ES_LO2		equ 5
ES_HI2		equ 6
ES_W		equ 7			; its width (place_object: by its size, ds_clocks)
ES_SIZE		equ 8
	if high $ != high ($ + ES_SIZE * SLOTS - 1)	; (in one page)
	align 256
	endif
es_tab:		ds ES_SIZE * SLOTS
	assert high es_tab == high (es_tab + ES_SIZE * SLOTS - 1)

