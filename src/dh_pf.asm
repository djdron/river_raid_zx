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

; NZ: sprite IX's rows meet the playfield on a river line. A: what is looked for, 1 the edge
; (the tank), 2 the bank (the plane), 3 either (the missile, the bullet); the gaps a line's
; box is looked up in first (bit 0 the edge's, eg_*; bit 1 the bank's, bg_*): inside them
; on every line, nothing to look at. Else line by line: each row's first dot and past its
; last (edge_lo, edge_hi: ready for each byte; edge2_*: a size 1 sprite's, doubled), at X,
; against the line's numbers (as ln_edge, ln_bank, ln_under). Sizes 0 and 1 only (dh_template).
dh_pf:
	ld (.q + 1),a
	ld hl,.tedge			; (the line's test)
	dec a
	jr z,1F
	ld hl,.tbank
	dec a
	jr z,1F
	ld hl,.tunder
1:	ld (.test + 1),hl
	ld a,(ix + 4)			; (the dots' table by the size)
	rra
	ld a,high edge_lo
	jr nc,1F
	ld a,high edge2_lo
1:	ld (.tab + 1),a
	ld a,(ix + 7)
	or a
	ret z
	ld c,a
	ld a,(ix + 3)			; the box: X to X + its clocks
	ld (.bx0 + 1),a
	ld (.xs + 1),a
	ld (.xe + 1),a
	add a,(ix + 8)
	jr nc,1F
	xor a				; (past clock 255: no box, each line looked at)
	ld (.q + 1),a
1:	ld (.bx1 + 1),a
	ld b,(ix + 6)			; B: the line, DE: its row's byte (as dh_bits), C: the rows
	ld a,b				; left, cut to the river's lines
	add a,(ix + 0)
	ld e,a
	ld a,(ix + 9)
	adc a,0
	ld d,a
	ld a,(ix + 1)
	ld (.mask + 1),a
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
	or a				; inside on every one, nothing to look at on any (the dots
	jp z,.lines			; need not be looked for); else line by line, as before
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
	jr z,.qe
	dec c
	jr z,.qb
.qeb	DH_GAP eg_e1, eg_e3, .qf
	DH_GAP bg_e1, bg_e3, .qf
	inc l
	djnz .qeb
	jr .qn
.qe	DH_GAP eg_e1, eg_e3, .qf
	inc l
	djnz .qe
	jr .qn
.qb	DH_GAP bg_e1, bg_e3, .qf
	inc l
	djnz .qb
.qn	pop de
	pop bc
	xor a
	ret
.qf	pop de
	pop bc
.lines	ld a,(.tab + 1)
	ld (.tabf + 1),a
	ld hl,.clip			; (the rows' ends cut to the playfield, unless the box is
	ld a,(ix + 3)			; inside it: X at 32 on, X + its clocks at 224 at most)
	ld (.xsf + 1),a
	ld (.xef + 1),a
	cp 32
	jr c,1F
	add a,(ix + 8)
	jr c,1F
	cp 225
	jr nc,1F
	ld hl,.fit
1:	ld (.ends + 1),hl
	ld a,b				; K: the line's span record (its gaps' index) less its row's
	sub RIVER_FIRST			; low byte (both one on a line)
	ld hl,span_top
	add a,(hl)
	sub e
	ld (.k + 1),a
.l	ld a,(de)
.mask	and 0				; (no dots: nothing)
	jr nz,.dots
.n	inc de
	dec c
	jp nz,.l
.no	xor a
	ret
.dots	push bc
	push de
	ld b,a				; B: the dots
	ld a,e
.k	add a,0
	ld c,a				; C: the line's span record
	ld l,b
.ends	jp 0				; D: the first dot's clock, E: past the last's
.fit
.tabf	ld h,high edge_lo		; (inside the playfield: as they are)
	ld a,(hl)
.xsf	add a,0
	ld d,a
	inc h
	ld a,(hl)
.xef	add a,0
	ld e,a
.lc	ld l,c
.test	jp 0
.clip
.tab	ld h,high edge_lo		; (cut to the playfield's clocks, as ln_clip)
	ld a,(hl)
.xs	add a,0
	jr c,.none			; (past clock 255: none)
	cp 32
	jr nc,1F
	ld a,32
1:	ld d,a
	inc h
	ld a,(hl)
.xe	add a,0
	jr nc,1F
	ld a,255
1:	cp 225
	jr c,1F
	ld a,224
1:	ld e,a
	cp d
	jr c,.none
	jr nz,.lc
	jr .none
.tedge	DH_GAP eg_e1, eg_e3, .tedge2	; the edge: not inside the water,
	jr .none
.tedge2	ld h,high bg_s2			; and on a bank's gap: its start before E, its end after D
	ld a,d
	cp (hl)
	jr nc,1F
	dec h
	ld a,(hl)
	cp e
	jr c,.yes
1:	ld h,high bg_s4
	ld a,d
	cp (hl)
	jr nc,.none
	dec h
	ld a,(hl)
	cp e
	jr c,.yes
.none	pop de
	pop bc
	jp .n
.tbank	DH_GAP bg_e1, bg_e3, .yes	; the bank: not inside its gaps
	jr .none
.tunder	DH_GAP eg_e1, eg_e3, .yes	; either: not inside the water
	jr .none
.yes	pop de
	pop bc
	ld a,1
	or a
	ret
