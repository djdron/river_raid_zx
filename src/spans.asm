; The playfield of each river line, for the collisions with it, as numbers (display_simple's
; ds_edge_test, display_hits's pf_*, dh_pf): its water's gaps (eg_*: start, end; a second
; with an island) and the gaps between its runs of bank pixels (bg_*: the two widest), at
; the line's index in a ring of 256: river line k (from the top) at span_top + k, a new line
; at span_top - 1. Clocks 32-224 (pixel p is clock 32 + p). The edge pixels are in the bank's
; gaps outside the water's; the bank's outside the bank's gaps; the water and the background
; inside the water's. ($FF as a gap's start: none.) Over 27 000 lines (bots, attract, bridge
; 50 on) these numbers gave every line's runs exactly.

; The new line's numbers, straight from the generator's values: draw_line's edge pieces
; (dl_seg, kind 0) are where water meets land: the left bank's, an island's start and end,
; the right bank's. Each piece's two boundaries (pe_tab, from its pixels at the start): w
; between the water and the rest, k between the bank and the rest; a piece is cut where the
; next one starts. A flashing line's bank (pieces from $10) is in the edge's colour: no bank;
; a small island's (its start piece from $10) too.
span_line:
	nextreg $52,SPAN_PAGE
	ld hl,span_top
	dec (hl)
	ld iy,dl_seg
	exx
	ld hl,sl_p			; HL': the pieces' w, k (sl_p)
	exx
	ld b,0				; B: the pieces
.seg	ld a,(iy+0)
	cp 48
	jr nc,.done
	ld a,(iy+1)
	or a
	jr nz,.next
	ld a,(iy+4)			; an edge piece: up to the next one, at most 8 dots
	cp 48
	jr c,1F
	ld a,48
1:	sub (iy+0)
	cp 2
	ld c,8
	jr nc,2F
	add a,a
	add a,a
	ld c,a				; C: its dots
2:
	ld a,(iy+0)			; D: its first clock
	add a,a
	add a,a
	add a,32
	ld d,a
	ld a,(iy+2)			; its offset (the first's and second's kept: flashing, small)
	ld e,a
	ld a,b
	cp 2
	jr nc,3F
	ld hl,sl_o
	add a,l
	ld l,a
	ld (hl),e
3:	ld a,e
	add a,low pe_tab
	ld l,a
	ld h,high pe_tab
	ld a,(hl)			; w
	cp c
	jr c,4F
	ld a,c
4:	add a,d
	exx
	ld (hl),a
	inc l
	exx
	inc l
	ld a,(hl)			; k
	cp c
	jr c,5F
	ld a,c
5:	add a,d
	exx
	ld (hl),a
	inc l
	exx
	inc b
.next	ld de,4
	add iy,de
	jr .seg
.done	ld a,(span_top)
	ld l,a
	ld a,b
	cp 4
	jr z,.n4
	cp 2
	jr z,.n2
	ld h,high eg_e1			; (never: nothing a gap)
	ld (hl),$FF
	ld h,high eg_e3
	ld (hl),$FF
	ld h,high bg_e1
	ld (hl),$FF
	ld h,high bg_e3
	ld (hl),$FF
	ret
.n2	ld h,high eg_e1			; the water between the banks
	ld a,(sl_p)
	ld (hl),a
	inc h
	ld a,(sl_p + 2)
	ld (hl),a
	ld h,high eg_e3
	ld (hl),$FF
	ld a,(sl_o)
	cp $10
	jr nc,.flash
	ld h,high bg_e1			; the bank's gap: from the left's end to the right's start
	ld a,(sl_p + 1)
	ld (hl),a
	inc h
	ld a,(sl_p + 3)
	ld (hl),a
	jr .bg1
.n4	ld h,high eg_e1			; the water on both sides of the island
	ld a,(sl_p)
	ld (hl),a
	inc h
	ld a,(sl_p + 2)
	ld (hl),a
	inc h
	ld a,(sl_p + 4)
	ld (hl),a
	inc h
	ld a,(sl_p + 6)
	ld (hl),a
	ld a,(sl_o)
	cp $10
	jr nc,.flash
	ld h,high bg_e1
	ld a,(sl_p + 1)
	ld (hl),a
	inc h
	ld a,(sl_o + 1)
	cp $10
	jr nc,.small
	ld a,(sl_p + 3)			; the island's bank between the gaps
	ld (hl),a
	inc h
	ld a,(sl_p + 5)
	ld (hl),a
	inc h
	ld a,(sl_p + 7)
	ld (hl),a
	ret
.small	ld a,(sl_p + 7)			; a small island: no bank on it
	ld (hl),a
	jr .bg1
.flash	ld h,high bg_e1			; no bank: all of it a gap
	ld (hl),32
	inc h
	ld (hl),224
.bg1	ld h,high bg_e3
	ld (hl),$FF
	inc h
	ld (hl),$FF
	ret

; Screen memory cleared: nothing on any line: all its clocks a gap of both kinds
spans_clear:
	nextreg $52,SPAN_PAGE		; (slot 2 left with it, as before)
	ld hl,eg_e1 & $FF00
	ld b,0
1:	ld h,high eg_e1
	ld (hl),0
	inc h
	ld (hl),$FF
	inc h
	ld (hl),$FF
	ld h,high bg_e1
	ld (hl),0
	inc h
	ld (hl),$FF
	inc h
	ld (hl),$FF
	inc l
	djnz 1B
	ret

; The masks (at the start): bits i..j of a byte, bit 7 the first: ($FF >> i) & ($FF << (7 - j))
span_init:
	ld hl,span_masks
	ld c,$FF
	ld b,8
.i	push bc
	ld a,$80
	ld b,8
.j	ld d,a
	and c
	ld (hl),a
	inc l
	ld a,d
	sra a
	djnz .j
	pop bc
	srl c
	djnz .i
	ret



; At the start: each edge piece's boundaries (pe_tab, for span_line; the pieces at $B800,
; offsets 0-30, 2 bytes of 4 dots each): w, k. A left piece (offset 0, 4, ...: land, edge,
; water): k its first dot not of the bank, w its first of the water; a right one (2, 6, ...:
; water, edge, land): w its first not of the water, k its first of the bank (8: none).
edge_runs_init:
	ld hl,ROM_EDGE_PIECES
	ld de,pe_tab
.ep	ld b,(hl)
	inc l
	ld c,(hl)
	inc l
	push hl
	ld hl,$0808			; H: w, L: k (8: none yet)
	xor a
	ld (.px + 1),a
1:	ld a,b				; the dot's colour
	rlca
	rlca
	and 3
	bit 1,e				; (a right piece)
	jr nz,.right
	cp 1				; left: k at the first not of the bank
	jr z,2F
	call .k
2:	cp 3				; w at the first of the water
	call z,.w
	jr 3F
.right	cp 3				; right: w at the first not of the water
	jr z,2F
	call .w
2:	cp 1				; k at the first of the bank
	call z,.k
3:	sla c
	rl b
	sla c
	rl b
	ld a,(.px + 1)
	inc a
	ld (.px + 1),a
	cp 8
	jr c,1B
	ld a,h
	ld (de),a
	inc e
	ld a,l
	ld (de),a
	inc e
	pop hl
	ld a,l
	cp 32
	jr c,.ep
	ret
.w	push af
	ld a,h
	cp 8
	jr c,9F
.px	ld h,0
9:	pop af
	ret
.k	push af
	ld a,l
	cp 8
	jr c,9F
	ld a,(.px + 1)
	ld l,a
9:	pop af
	ret

; render_line's (here: page 4 is full)
; B bytes' columns (8 each) of colour A
rl_fill:
	rept 8
	ld (hl),a
	inc h
	endr
	djnz rl_fill
	ret

; the next page's first column (A spent)
rl_next:
	ld h,$40
	ld a,(rl_page)
	inc a
	ld (rl_page),a
	nextreg $52,a
	ret
