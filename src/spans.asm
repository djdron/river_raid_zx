; The playfield of each river line, for the collisions with it, as numbers (display_simple's
; ds_edge_test, display_hits's pf_*, dh_pf): its water's gaps (eg_*: start, end; a second
; with an island) and the gaps between its runs of bank pixels (bg_*: the two widest), at
; the line's index in a ring of 256: river line k (from the top) at span_top + k, a new line
; at span_top - 1. Clocks 32-224 (pixel p is clock 32 + p). The edge pixels are in the bank's
; gaps outside the water's; the bank's outside the bank's gaps; the water and the background
; inside the water's. ($FF as a gap's start: none.) Over 27 000 lines (bots, attract, bridge
; 50 on) these numbers gave every line's runs exactly.

; The new line's numbers, straight from the generator: draw_line's edge pieces are where
; water meets land (the left bank's, an island's start and end, the right bank's), each at
; the generator's x (its dot within its byte: the piece's offset / 4 & 3); its edge 4 dots
; from there (sl_piece). A left piece: the bank to x, the water from x + 4; a right one: the
; water to x, the bank from x + 4. A flashing line's bank (pieces from $10) is in the edge's
; colour: no bank; a small island's (its start piece from $10) too. (Over 17 000 lines no
; piece was ever closer than its 2 bytes to the next.)

; draw_line, edge piece E at byte A: its x (clocks: 32 + dot) into sl_p (w, k). Keeps all.
sl_piece:
	push af
	push bc
	push hl
	add a,a
	add a,a
	add a,32
	ld b,a
	ld a,e
	rrca
	rrca
	and 3
	add a,b
	ld b,a				; B: x
	ld hl,(sl_pp)
	bit 1,e
	jr nz,.r
	add a,4				; left: the water from x + 4, the bank to x
	ld (hl),a
	inc l
	ld (hl),b
	jr .o
.r	ld (hl),b			; right: the water to x, the bank from x + 4
	inc l
	add a,4
	ld (hl),a
.o	inc l
	ld (sl_pp),hl
	ld hl,sl_n			; (the first two's offsets: flashing, small)
	ld a,(hl)
	inc (hl)
	cp 2
	jr nc,1F
	ld hl,sl_o
	add a,l
	ld l,a
	ld (hl),e
1:	pop hl
	pop bc
	pop af
	ret

; draw_line, at its start
sl_start:
	ld hl,sl_p
	ld (sl_pp),hl
	xor a
	ld (sl_n),a
	ret

; draw_line, at its end: the line's numbers at its index (a new line: span_top - 1)
span_numbers:
	ld hl,span_top
	dec (hl)
	ld a,(sl_n)
	ld b,a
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

; Screen memory cleared: nothing on any line: all its clocks the first gap of both kinds
; (the second never looked at then)
spans_clear:
	nextreg $52,SPAN_PAGE		; (slot 2 left with it, as before)
	ld h,high eg_e1
	xor a
	call .fill
	ld h,high bg_e1
	call .fill
	ld h,high eg_s2
	dec a
	call .fill
	ld h,high bg_s2
.fill	ld l,0				; page H all A
	ld b,32
1:	rept 8
	ld (hl),a
	inc l
	endr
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
