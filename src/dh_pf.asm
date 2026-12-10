; dh_pf: on TS-Conf in display_hits.asm; on the Next apart (DH_PF_APART), in page 12 at
; P12_CODE, where the start copies it from page 7 (river_raid.asm, p12_code): page 6 has no
; room for it.

; (dh_pf) To `fail` unless the box (D to E) is inside one of line L's two gaps (g1: its
; end, then the next's start, a page on; g2 the same)
	macro DH_GAP g1, g2, fail
	ld h,high g1
	ld a,d
	cp (hl)
	jr c,1F
	inc h
	ld a,(hl)
	cp e
	jr nc,2F
1:	ld h,high g2
	ld a,d
	cp (hl)
	jp c,fail
	inc h
	ld a,(hl)
	cp e
	jp c,fail
2:
	endm

; (dh_pf) Row A's first dot and past its last at X (C): D, E (as the C++ port's rowTouches: 8
; bits, not cut to the playfield); L: the line's gaps (B)
	macro DH_DOTS
	ld l,a
	ld h,high edge_lo
	ld a,(hl)
	add a,c
	ld d,a
	inc h
	ld a,(hl)
	add a,c
	ld e,a
	ld l,b
	endm

; DH_GAP's, B lines from L on, then to `done` (the box inside gap 1 by a loop of its own: its
; end's page kept in H, its end then its start)
	macro DH_GAP1 g1, g2, fail, done
	ld h,high g1 + 1
.l1	ld a,(hl)
	cp e
	jr c,.g2
	dec h
	ld a,d
	cp (hl)
	inc h
	jr c,.g2
.nx	inc l
	djnz .l1
	jr done
.g2	ld h,high g2
	ld a,d
	cp (hl)
	jp c,fail
	inc h
	ld a,(hl)
	cp e
	jp c,fail
	ld h,high g1 + 1
	jr .nx
	endm

; NZ: sprite IX's rows meet the playfield on a river line. A: what is looked for, and the
; gaps a line's box is looked up in first: 1, the tank's: the edge (the water's gaps, eg_*, or
; off the bank's, bg_*); 2, the plane's: the bank (the bank's); 3, the missile's, the bullet's:
; either (the water's; B: their dots' table, edge_lo, or edge2_lo for size 1). Inside them on
; every line, nothing to look at. Else line by line: each row's first dot and past its last
; (edge_lo, edge_hi: ready for each byte), at X, against the line's numbers (as ln_edge; the
; C++ port's rowTouches). Sizes 0 and 1 only (dh_template; dh_sprites).
dh_pf:
	ld c,(ix + 7)			; (an empty sprite: none)
	inc c
	dec c
	ret z
	ld (.q + 1),a
	ld a,b
	ld (.tb3 + 1),a
	ld a,(ix + 3)			; the box: X to X + its clocks
	ld (.bx0 + 1),a
	add a,(ix + 8)			; (never past clock 255: the sprites stay on the playfield,
	ld (.bx1 + 1),a			; the ghost's plane too)
	ld b,(ix + 6)			; B: the line, DE: its row's byte (as dh_bits), C: the rows
	ld a,b				; left, cut to the river's lines
	add a,(ix + 0)
	ld e,a
	ld a,(ix + 1)
	adc a,0
	ld d,a
	ld a,b
	sub RIVER_FIRST
	jr nc,.in
	neg				; (k lines above the river: skipped)
	cp c
	jp nc,.no
	ld l,a
	ld a,c
	sub l
	ld c,a
	ld a,b
	add a,l
	ld b,a
	ld a,e
	add a,l
	ld e,a
	jr nc,1F
	inc d
1:	xor a
.in	cp RIVER_LINES
	jp nc,.no
	sub RIVER_LINES
	neg
	cp c
	jr nc,.q
	ld c,a
.q	ld a,0				; first the box against the gaps on all its lines at once:
	cp 3				; inside on every one, nothing to look at on any (the dots
	jr z,.q3			; need not be looked for); else line by line, as before
	push bc
	push de
	ld a,b
	sub RIVER_FIRST
	ld hl,span_top
	add a,(hl)
	ld l,a				; L: the first line's gaps
	ld b,c				; B: the lines
	ld a,(.q + 1)
	ld c,a
.bx0	ld d,0				; D, E: the box
.bx1	ld e,0
	dec c
	jp z,.qtk
	jr .qb
.q3	ld a,(de)			; (the missile's, the bullet's: their rows all the same, so the
	ld e,a				; box their row's dots, D to E, and inside the water on
.tb3	ld a,0				; every line, or not: no line by line)
	ld d,a
	ld h,(ix + 3)
	ld a,(de)
	add a,h
	ld l,a
	inc d
	ld a,(de)
	add a,h
	ld e,a
	ld d,l
	ld a,b
	sub RIVER_FIRST
	ld hl,span_top
	add a,(hl)
	ld l,a
	ld b,c
	DH_GAP1 eg_e1, eg_e3, .yes3, .no3
.no3
.no	xor a
	ret
.yes3	ld a,1
	or a
	ret
.qe	ld h,high bg_s2			; (the tank's) off the banks' gaps (on the bank: .tedge none
	ld a,d				; on any of its rows; first, the tank mostly there), or inside
	cp (hl)				; the water
	jr nc,1F
	dec h
	ld a,(hl)
	cp e
	jr c,.qew
1:	ld h,high bg_s4
	ld a,d
	cp (hl)
	jr nc,.qen
	dec h
	ld a,(hl)
	cp e
	jr nc,.qen
.qew	DH_GAP eg_e1, eg_e3, .qf
.qen	inc l
	djnz .qe
	jr .qn
.qb	DH_GAP1 bg_e1, bg_e3, .qf, .qn
.qn	pop de
	pop bc
	xor a
	ret
.qtk	ld a,l				; (the tank's) its last line's record: not the cache's, a new
	add a,b				; one
	dec a
	push hl
	ld hl,TKC_LAST
	cp (hl)
	ld (hl),a
	jr z,1F
	inc hl
	ld (hl),0			; TKC_N
	inc hl
	ld (hl),0			; TKC_H2
	inc hl
	ld (hl),$FF			; TKC_L2
	inc hl
	ld (hl),0			; TKC_H4
	inc hl
	ld (hl),$FF			; TKC_L4
1:	pop hl
	ld a,(TKC_N)			; its lines not in it yet (its first ones: from L on)
	ld c,a
	ld a,b
	sub c
	jr z,.tkt
	jr c,.tkt
	push hl
	push de
	push bc
	ld c,b
	ld b,a
	ld a,c
	ld (TKC_N),a
	push hl
	push bc
	ld h,high bg_s2
	ld a,(TKC_H2)
	ld c,a
	ld a,(TKC_L2)
	ld d,a
	call .tkg
	ld a,c
	ld (TKC_H2),a
	ld a,d
	ld (TKC_L2),a
	pop bc
	pop hl
	ld h,high bg_s4
	ld a,(TKC_H4)
	ld c,a
	ld a,(TKC_L4)
	ld d,a
	call .tkg
	ld a,c
	ld (TKC_H4),a
	ld a,d
	ld (TKC_L4),a
	pop bc
	pop de
	pop hl
.tkt	ld a,(TKC_H2)			; the box off both gaps' extents: off them on every line, no
	ld c,a				; row touches the edge (on the bank)
	ld a,d
	cp c
	jr nc,2F
	ld a,(TKC_L2)
	cp e
	jp c,.qe
2:	ld a,(TKC_H4)
	ld c,a
	ld a,d
	cp c
	jp nc,.qn
	ld a,(TKC_L4)
	cp e
	jp c,.qe
	jp .qn
; B lines from L: page H's greatest into C, the page before's least into D
.tkg	ld a,(hl)
	cp c
	jr c,1F
	ld c,a
1:	dec h
	ld a,(hl)
	cp d
	jr nc,2F
	ld d,a
2:	inc h
	inc l
	djnz .tkg
	ret
.qf	ld a,b				; the box not inside on this line: the lines before it are
	pop de				; (their dots too), so line by line from this one: B the
	pop bc				; lines left with it
	ld h,a
	ld a,c
	sub h
	ld l,a				; L: the lines passed
	ld c,h
	ld a,b
	add a,l
	ld b,a
	ld a,e
	add a,l
	ld e,a
	jr nc,.lines
	inc d
.lines	ld a,b				; B: the line's span record (its gaps' index), C: X; the rows
	sub RIVER_FIRST			; (B') from HL' on: each one's first dot and past its last, at
	ld hl,span_top			; X (D, E), against the line's gaps
	add a,(hl)
	ld b,a
	ld a,c
	push de
	ld c,(ix + 3)
	exx
	pop hl
	ld b,a
	ld a,(.q + 1)
	dec a
	jr z,.lt
.lp	ld a,(hl)			; (the plane's) the bank: not inside its gaps
	inc hl
	exx
	or a				; (no dots: nothing)
	jr z,.pn
	DH_DOTS
	DH_GAP bg_e1, bg_e3, .yes3
.pn	inc b
	exx
	djnz .lp
	jp .no3
.lt	ld a,(hl)			; (the tank's) the edge: on a bank's gap (its start before E,
	inc hl				; its end after D; first: the tank mostly on the bank, off
	exx				; them), and not inside the water
	or a
	jr z,.tn
	DH_DOTS
	ld h,high bg_s2
	ld a,d
	cp (hl)
	jr nc,1F
	dec h
	ld a,(hl)
	cp e
	jr c,.tw
1:	ld h,high bg_s4
	ld a,d
	cp (hl)
	jr nc,.tn
	dec h
	ld a,(hl)
	cp e
	jr nc,.tn
.tw	DH_GAP eg_e1, eg_e3, .yes3
.tn	inc b
	exx
	djnz .lt
	jp .no3
