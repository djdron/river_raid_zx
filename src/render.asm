; A generated line as Layer 2 shows it: the 2-bit colour indices of the playfield (0 the
; background, 1 the bank, 2 the bank edge, 3 the water), two dots per colour clock, colour
; clocks WINDOW_FIRST..WINDOW_FIRST + 159 of the 192. The colours are Layer 2's palette's: 2 the
; edge, 3 the water (apply), the bank in its colour's entry (1 or 4.., bank_init), set by
; line_bank only when the line's colour changes (by a bridge): nothing switched per line.

WINDOW_FIRST	equ 20		; the first colour clock shown (the water never comes nearer)

RL_CLOCK0	equ 32 + WINDOW_FIRST	; the clock of Layer 2's column 0

; By the line's numbers (spans.asm, at span_top: draw_line's): the whole row the bank's
; colour (its entry, line_bank; the edge's on a flashing line: a bank gap to its end), the
; water's gaps over it, the edges (4 clocks either side of each water gap), a small island's
; inside (water gaps two, bank gaps one: the edge's), and a decoration's row (dl_deco_*)
; through the line's set of tables.
render_line:				; into Layer 2's row A (stored by columns: byte x * 256 + y,
	push ix				; 32 columns per 8K page)
	push af
	call line_bank
	pop af
	ld l,a				; L: the row
	ld a,(span_top)			; E: the line's numbers
	ld e,a
	ld d,high bg_s2			; the bank's colour: the edge's on a flashing line
	ld a,(de)
	cp 224
	ld a,2
	jr z,1F
	ld a,(rl_sub)
1:	ld b,RL_CLOCK0
	ld c,RL_CLOCK0 + 160
	call rl_cols
	ld d,high eg_e1			; the water's gaps
	ld a,3
	call .gap
	ld d,high eg_e3
	ld a,(de)
	inc a
	ld a,3
	call nz,.gap
	ld d,high eg_e1			; the edges
	call .edges
	ld d,high eg_e3
	ld a,(de)
	inc a
	jr z,.deco
	call .edges
	ld d,high bg_e3			; a small island (one bank gap): the edge's inside
	ld a,(de)
	inc a
	jr nz,.deco
	ld d,high eg_s2
	ld a,(de)
	ld b,a
	ld d,high eg_e3
	ld a,(de)
	ld c,a
	ld a,2
	call rl_cols
.deco	ld a,(dl_deco_w)		; a decoration's row: its bytes through the line's tables
	or a
	jr z,.end
	ld c,a				; C: its bytes
	ld de,(dl_deco_ptr)
	ld a,(dl_deco_pos)		; (byte p at clock 4 p: the window's from byte 5)
	sub WINDOW_FIRST / 4
	jr nc,2F
	neg				; (bytes left of the window: past them)
	cp c
	jr nc,.end
	ld b,a
	ld a,c
	sub b
	ld c,a
	ld a,b
	add a,e
	ld e,a
	jr nc,3F
	inc d
3:	xor a
2:	ld b,a				; (to the window's end, byte 40)
	add a,c
	sub 40
	jr c,4F
	jr z,4F
	neg
	add a,c
	ld c,a
	jr z,.end
4:	ld a,b				; its first column: 8 x its byte, 32 a page
	rrca
	rrca
	and $3F
	add a,L2_FIRST_PAGE
	ld (rl_page),a
	nextreg $52,a
	ld a,b
	and 3
	add a,a
	add a,a
	add a,a
	add a,$40
	ld h,a
	ld ixl,c
	ld a,(rl_set)
	ld ixh,a
.byte	ld a,(de)
	ld c,a
	inc de
	ld b,ixh
	rept 3
	ld a,(bc)
	ld (hl),a
	inc h
	ld (hl),a
	inc h
	inc b
	endr
	ld a,(bc)
	ld (hl),a
	inc h
	ld (hl),a
	inc h
	bit 5,h
	call nz,rl_next
	dec ixl
	jr nz,.byte
.end	pop ix
	ret
; the gap at page D, E (its start; its end a page on) in colour A (D, E kept)
.gap	push af
	ld a,(de)
	ld b,a
	inc d
	ld a,(de)
	dec d
	ld c,a
	pop af
	jp rl_cols
; 4 edge clocks before the gap at page D, E and from its end (D, E kept)
.edges	ld a,(de)
	ld c,a
	sub 4
	ld b,a
	ld a,2
	call rl_cols
	inc d
	ld a,(de)
	dec d
	ld b,a
	add a,4
	ld c,a
	ld a,2
	jp rl_cols

; Clocks B to C (past it) of row L in colour A, cut to the window (clocks 52-211): 2 columns
; a clock (D, E, L kept)
rl_cols:
	push de
	ld e,a				; E: the colour
	ld a,b
	cp RL_CLOCK0
	jr nc,1F
	ld a,RL_CLOCK0
1:	ld b,a
	ld a,c
	cp RL_CLOCK0 + 160
	jr c,2F
	ld a,RL_CLOCK0 + 160
2:	sub b
	jr c,.done
	jr z,.done
	ld c,a				; C: the clocks
	ld a,b				; its first column: 2 x (clock - 52), 32 a page
	sub RL_CLOCK0
	ld d,a
	rrca
	rrca
	rrca
	rrca
	and $0F
	add a,L2_FIRST_PAGE
	ld (rl_page),a
	nextreg $52,a
	ld a,d
	and 15
	ld d,a
	add a,a
	add a,$40
	ld h,a
	ld a,16				; D: the clocks to the page's end
	sub d
	ld d,a
.chunk	ld a,c				; B: this page's
	cp d
	jr c,3F
	ld a,d
3:	ld b,a
	ld a,c
	sub b
	ld c,a
	ld a,e
4:	ld (hl),a
	inc h
	ld (hl),a
	inc h
	djnz 4B
	ld a,c
	or a
	jr z,.done
	call rl_next
	ld d,16
	jr .chunk
.done	pop de
	ret
