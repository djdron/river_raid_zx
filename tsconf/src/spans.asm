; The playfield of each river line, for the collisions with it, as numbers (display_simple's
; ds_edge_test, display_hits's ln_*, dh_pf): its water's gaps (eg_*: start, end; a second
; with an island) and the gaps between its runs of bank pixels (bg_*: the two widest), at
; the line's index in a ring of 256: river line k (from the top) at span_top + k, a new line
; at span_top - 1. Clocks 32-224 (pixel p is clock 32 + p). The edge pixels are in the bank's
; gaps outside the water's; the bank's outside the bank's gaps; the water and the background
; inside the water's. ($FF as a gap's start: none.) Over 27 000 lines (bots, attract, bridge
; 50 on) these numbers gave every line's runs exactly.

; The new line's numbers, straight from the generator: draw_line's edge pieces are where
; water meets land (the left bank's, an island's start and end, the right bank's), each with
; its edge 4 dots from its x (sl_p: a left piece's water start and bank end, a right one's
; water end and bank start). A flashing line's bank (sl_o from $10) is in the edge's colour:
; no bank; a small island's (sl_o + 1 from $10) too. (Over 17 000 lines no piece was ever
; closer than its 2 bytes to the next.)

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




