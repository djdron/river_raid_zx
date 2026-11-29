; The playfield of each river line, for the collisions with it, as numbers (display_simple's
; ds_edge_test, display_hits's pf_*, dh_pf): its water's gaps (eg_*: start, end; a second
; with an island) and the gaps between its runs of bank pixels (bg_*: the two widest), at
; the line's index in a ring of 256: river line k (from the top) at span_top + k, a new line
; at span_top - 1. Clocks 32-224 (pixel p is clock 32 + p). The edge pixels are in the bank's
; gaps outside the water's; the bank's outside the bank's gaps; the water and the background
; inside the water's. ($FF as a gap's start: none.) Over 27 000 lines (bots, attract, bridge
; 50 on) these numbers gave every line's runs exactly.

; The new line: its runs of bank and edge pixels, from draw_line's pieces (dl_seg), not from
; the line's bytes: bytes of one value are one colour, a decoration's row is the bank's (as
; the C++ port's bankRuns has it, the line without decoration); an edge's runs come ready
; from its piece (edge_runs, made at the start): no pixel is looked at. Then its numbers.
span_line:
	nextreg $52,SPAN_PAGE
	ld hl,span_top
	dec (hl)
	ld de,span_bank
	ld hl,span_tmp
	exx				; DE': where the bank's runs go (span_bank), HL': the edge's (span_tmp)
	ld iy,dl_seg
	ld d,high span_class
	ld c,0				; C: the colour of the run going on (0 none)
	jr .seg
.next	ld de,4
	add iy,de
	ld d,high span_class
.seg	ld a,(iy+0)
	cp 48
	jp nc,.end
	ld a,(iy+1)
	or a
	jr z,.edge
	dec a
	ld e,(iy+2)			; bytes of one value
	jr z,.one
	ld a,(dl_bank_fill)		; a row of decoration: the bank
	ld e,a
.one	ld a,(de)
	cp c
	jr z,.next
	ld e,a
	ld a,(iy+0)			; a run starts at its first clock
	add a,a
	add a,a
	add a,32
	ld b,a
	ld a,e
	call .change
	jr .next
.edge	ld a,(iy+4)			; an edge's runs, made at the start from its piece in the
	cp 48				; table at $B800 (edge_runs), up to the next piece
	jr c,.e48
	ld a,48
.e48	sub (iy+0)
	add a,a
	add a,a
	ld (.lim + 1),a
	ld a,(iy+0)			; E: its first clock
	add a,a
	add a,a
	add a,32
	ld e,a
	ld a,(iy+2)
	add a,a
	add a,a
	add a,a
	ld l,a
	ld h,high edge_runs
.tr	ld a,(hl)			; the clock in the piece (past it, $FF: the end)
.lim	cp 0
	jp nc,.next
	add a,e
	ld b,a
	inc l
	ld a,(hl)			; and its colour
	inc l
	cp c
	call nz,.change
	ld a,l				; (8 pairs: the piece's end)
	and 15
	jr nz,.tr
	jp .next
.end	ld b,224			; the last run ends at 224
	xor a
	call .change
	exx
	ld a,$FF			; both lists' ends
	ld (hl),a
	ld (de),a
	call .bgaps
; The line's water gaps: between its runs of edge pixels, with 2 the one between them, with
; 3 (an island's tip, edge only) the 1st-2nd and 2nd-3rd, with 4 the 1st-2nd and 3rd-4th (the
; island between); with none the bank's gaps (bg_*); else none
.gaps	ld a,(span_top)
	ld l,a
	ld de,span_tmp
	ld a,(de)
	cp $FF
	jr z,.g0
	inc e
	ld a,(de)			; the 1st's end
	ld h,high eg_e1
	ld (hl),a
	inc e
	ld a,(de)			; the 2nd's start
	cp $FF
	jr z,.gx
	inc h
	ld (hl),a
	inc e
	ld a,(de)			; its end
	ld c,a
	inc e
	ld a,(de)			; a 3rd's start
	cp $FF
	jr z,.g1
	ld b,a
	inc e
	inc e
	ld a,(de)			; a 4th's start
	cp $FF
	jr z,.g3
	ld h,high eg_s4
	ld (hl),a
	dec e
	ld a,(de)			; (the 3rd's end)
	dec h
	ld (hl),a
	inc e
	inc e
	inc e
	ld a,(de)			; no 5th
	cp $FF
	ret z
.gx	ld h,high eg_e1			; another number of runs: none
	ld (hl),$FF
.g1	ld h,high eg_e3
	ld (hl),$FF
	ret
.g3	ld h,high eg_e3			; 3: the 2nd's end to the 3rd's start
	ld (hl),c
	inc h
	ld (hl),b
	ret
.g0	ld h,high bg_e1			; none: the bank's gaps
	ld a,(hl)
	ld h,high eg_e1
	ld (hl),a
	ld h,high bg_s2
	ld a,(hl)
	ld h,high eg_s2
	ld (hl),a
	ld h,high bg_e3
	ld a,(hl)
	ld h,high eg_e3
	ld (hl),a
	ld h,high bg_s4
	ld a,(hl)
	ld h,high eg_s4
	ld (hl),a
	ret

; the run of colour C ends at clock B, one of colour A starts there
.change	ex af,af'			; (A': the new one; the INT keeps AF')
	ld a,b
	dec c
	jr z,.cb
	dec c
	jr nz,.open
	exx				; the edge's ends
	ld (hl),a
	inc hl
	exx
	jr .open
.cb	exx				; the bank's
	ld (de),a
	inc de
	exx
.open	ex af,af'
	ld c,a
	dec a
	jr z,.ob
	dec a
	ret nz
	ld a,b				; an edge's starts
	exx
	ld (hl),a
	inc hl
	exx
	ret
.ob	ld a,b				; a bank's
	exx
	ld (de),a
	inc de
	exx
	ret

; The line's two widest gaps between its runs of bank pixels (from the playfield's first clock,
; 32, before the first, to its end, 224, after the last), for dh_pf: bg_e1-bg_s2,
; bg_e3-bg_s4 ($FF: none)
.bgaps	ld a,(span_top)
	ld (.bi + 1),a
	ld hl,span_bank			; (the bank's runs)
	ld bc,$FF00			; B: the widest's start, C: its width;
	ld de,$FF00			; D, E: the next's
	ld a,32				; (the gap's start: the playfield's first clock)
.bg	ld (.bs + 1),a
	ld a,(hl)			; the next run's start: a gap to it
	cp $FF
	jr z,.blast
	call .gap
	inc l
	ld a,(hl)			; and on from its end
	inc l
	jr .bg
.blast	ld a,224			; (to the playfield's end)
	call .gap
	push hl
.bi	ld l,0
	ld h,high bg_e1
	ld (hl),b
	inc h
	ld a,b
	add a,c
	ld (hl),a
	inc h
	ld (hl),d
	inc h
	ld a,d
	add a,e
	ld (hl),a
	pop hl
	ret
.gap	push hl				; the gap from .bs to A (width A - start): one of the two
.bs	ld l,0				; widest?
	sub l
	jr c,.gx2
	cp c
	jr c,.g2nd
	ld d,b
	ld e,c
	ld b,l
	ld c,a
	pop hl
	ret
.g2nd	cp e
	jr c,.gx2
	ld d,l
	ld e,a
.gx2	pop hl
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



; At the start: each edge piece's runs (edge_runs, for span_line): pixels 0-7 of the
; piece's two bytes in the table at $B800 (offsets 0-30), a pair (the pixel, its colour, 3
; the water as 0: span_class) at the first and at each change of colour, $FF after
edge_runs_init:
	ld ix,edge_runs
	ld hl,ROM_EDGE_PIECES		; piece's two bytes, a pair at the first and at each change of
.ep	ld b,(hl)			; colour (3, the water, as 0: span_class)
	inc l
	ld c,(hl)
	inc l
	push hl
	push ix
	ld de,$FF			; E: the colour before, D: the pixel
.px	ld a,b
	rlca
	rlca
	and 3
	cp 3
	jr nz,1F
	xor a
1:	cp e
	jr z,2F
	ld e,a
	ld (ix + 0),d
	ld (ix + 1),a
	inc ix
	inc ix
2:	sla c
	rl b
	sla c
	rl b
	inc d
	ld a,d
	cp 8
	jr c,.px
	ld a,ixl			; (8 pairs: no room for the end, nor need)
	and 15
	jr z,3F
	ld (ix + 0),$FF
3:	pop ix
	ld de,16
	add ix,de
	pop hl
	ld a,l
	cp 32
	jr c,.ep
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
