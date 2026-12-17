; A generated line as Layer 2 shows it: the 2-bit colour indices of the playfield (0 the
; background, 1 the bank, 2 the bank edge, 3 the water), two dots per colour clock, colour
; clocks WINDOW_FIRST..WINDOW_FIRST + 159 of the 192. The colours are Layer 2's palette's: 2 the
; edge, 3 the water (apply), the bank in its colour's entry (1 or 4.., bank_init), set by
; line_bank only when the line's colour changes (by a bridge): nothing switched per line.

WINDOW_FIRST	equ 20		; the first colour clock shown (the water never comes nearer)

RL_CLOCK0	equ 32 + WINDOW_FIRST	; the clock of Layer 2's column 0

; By the line's numbers (spans.asm, at span_top: draw_line's), in one pass down the whole row
; (rl_row), each clock written once: the colour changes where a run starts, by its clock's slot
; (a nop) made ld a,r for the run (B the bank's colour, C the edge's, D the water's, E the bank's
; after the first gap, a small island's the edge's: water gaps two, bank gaps one), then made a
; nop again. The runs: the bank to 4 clocks before the first water gap, the edge 4 clocks, the
; water, the edge 4 clocks; with a second gap the same again, the island between them; the bank
; to the row's end. A run's clock before the row is its first clock, past it the row's end (the
; slots' table, rl_slots). The decorations are sprites (sprites.asm: deco_add).
	macro RL_RUN op			; from clock A on, ld a,op's register's colour
	ld l,a
	ld h,high rl_slo
	ld e,(hl)
	inc h
	ld d,(hl)
	ld a,op
	ld (de),a
	push de				; (made a nop again after the row)
	endm
RL_B	equ $78				; ld a,b ... ld a,e
RL_C	equ $79
RL_D	equ $7A
RL_E	equ $7B

render_line:				; into Layer 2's row A (stored by columns: byte x * 256 + y,
					; 32 columns per 8K page)
	push af
	call line_bank
	pop af
	ld (.row + 1),a
	ld a,(span_top)			; C: the line's numbers
	ld c,a
	ld b,high eg_e1			; the first gap: its edge, water, edge
	ld a,(bc)
	sub 4
	RL_RUN RL_C
	ld a,(bc)
	RL_RUN RL_D
	inc b				; (eg_s2)
	ld a,(bc)
	RL_RUN RL_C
	ld a,(bc)
	add a,4
	RL_RUN RL_E
	ld b,high eg_e3			; a second: its edge, water, edge, then the bank
	ld a,(bc)
	inc a
	jr z,.one
	dec a
	sub 4
	RL_RUN RL_C
	ld a,(bc)
	RL_RUN RL_D
	inc b				; (eg_s4)
	ld a,(bc)
	RL_RUN RL_C
	ld a,(bc)
	add a,4
	RL_RUN RL_B
	call .bank
	ld b,a
	ld e,a				; E: the island's (the edge's: a small one, bank gaps one)
	ld h,high bg_e3
	ld a,(hl)
	inc a
	jr nz,1F
	ld e,2
1:	call .draw
	xor a
	dup 4
	pop de
	ld (de),a
	edup
	jr .four
.one	call .bank
	ld b,a
	ld e,a
	call .draw
	xor a
.four	dup 4				; the slots nops again
	pop de
	ld (de),a
	edup
	ret
.bank	ld l,c				; A: the bank's colour (its entry, line_bank), the edge's on a
	ld h,high bg_s2			; flashing line; L the line's numbers
	ld a,(hl)
	cp 224
	ld a,2
	ret z
	ld a,(rl_sub)
	ret
.draw	ld c,2				; C: the edge, D: the water
	ld d,3
.row	ld l,0
	ld a,b
	jp rl_row

; The row: per 8K page of Layer 2 (32 columns, mapped into slot 2) 16 clocks, each a slot (a nop,
; or ld a,r where a run starts) and its 2 columns.
rl_row:
RL_P	defl 0
	dup 10
	nextreg $52,L2_FIRST_PAGE + RL_P
	ld h,$40
	dup 16
	nop
	ld (hl),a
	inc h
	ld (hl),a
	inc h
	edup
RL_P	defl RL_P + 1
	edup
rl_row_end:
	assert rl_row_end == rl_row + 86 * 10
	nop				; (the row's end: a run's slot past it)
	ret

; The slots' addresses by clock (rl_slo, rl_slo + 256): a clock before the row its first, past it
; the row's end.
	macro RL_SLOT			; RL_A: clock RL_Y's slot
	if RL_Y < RL_CLOCK0
RL_A	defl rl_row + 6
	elseif RL_Y >= RL_CLOCK0 + 160
RL_A	defl rl_row_end
	else
RL_A	defl rl_row + 86 * ((RL_Y - RL_CLOCK0) / 16) + 6 + 5 * ((RL_Y - RL_CLOCK0) % 16)
	endif
	endm

	macro RL_SLOTS
	assert low $ == 0
rl_slo:
RL_Y	defl 0
	dup 256
	RL_SLOT
	db low RL_A
RL_Y	defl RL_Y + 1
	edup
RL_Y	defl 0
	dup 256
	RL_SLOT
	db high RL_A
RL_Y	defl RL_Y + 1
	edup
	endm
