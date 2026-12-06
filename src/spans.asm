; The playfield of each river line, for the collisions with it, as numbers (display_simple's
; ds_edge_test, display_hits's ln_*, dh_pf): its water's gaps (eg_*: start, end; a second
; with an island) and the gaps between its runs of bank pixels (bg_*: the two widest), at
; the line's index in a ring of 256: river line k (from the top) at span_top + k, a new line
; at span_top - 1. Clocks 32-224 (pixel p is clock 32 + p). The edge pixels are in the bank's
; gaps outside the water's; the bank's outside the bank's gaps; the water and the background
; inside the water's. ($FF as a gap's start: none.) Over 27 000 lines (bots, attract, bridge
; 50 on) these numbers gave every line's runs exactly.

; draw_line puts a new line's numbers in, straight from the generator.

; The river cleared (a reset): nothing on any line: all its clocks the first gap of both kinds
; (the second never looked at then)
spans_clear:
	ifdef PNBUILD
	call img_clear			; (the Pentagon: no line's picture made)
	endif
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

	ifdef NEXTBUILD
; render_line's (here: page 4 is full): the next page's first column (A spent)
rl_next:
	ld h,$40
	ld a,(rl_page)
	inc a
	ld (rl_page),a
	nextreg $52,a
	ret
	endif
