; (render.asm's line builder, its part; PN_RING_8000: bank 4's, river_raid.asm's lm_image)
; the patterns by brightness 0-7 (the Atari's colour's 2 b; b 1: drot's), by the line's place
; (its last 2 bits), the dots 1 - b / 8 of them; their pieces (rl_road)
rd_pats:	db $FF, $FF, $FF, $FF, $FF, $DD, $FF, $77, $DD, $77, $DD, $77, $AA, $DD, $AA, $77
		db $AA, $55, $AA, $55, $88, $55, $88, $55, $88, $22, $88, $22, $00, $22, $00, $88
rd_slot:	db 255, 0, 1, 2, 3, 255, 4, 255

	ifdef RL_ANY_PAGE		; (the 48K's: DE any page's, its ring's slot; the masks by HL)
rl_draw:
	ld bc,0				; C: the dot reached, B: its byte's dots so far
	ld a,(rl_bank)			; the first gap: its left edge, water, right edge (IXH: the
	ld ixh,a			; bank's pattern)
	ld a,(rl_n)
	sub 4
	call rl_run
	ld a,(rl_edge)
	ld ixh,a
	ld a,(rl_n)
	call rl_run
	ld a,(rl_n + 2)			; (the water up to the second gap's edge)
	cp $FF
	ld a,(rl_n + 1)
	jr z,1F
	ld a,(rl_n + 2)
	sub 4
	ld hl,rl_n + 1
	cp (hl)
	jr c,1F
	ld a,(hl)
1:	ld l,a
	ld a,(rl_water)
	ld ixh,a
	ld a,l
	call rl_run
	ld a,(rl_edge)
	ld ixh,a
	ld a,(rl_n + 1)
	add a,4
	call rl_run
	ld a,(rl_n + 2)			; the second gap
	cp $FF
	jr z,.end
	ld a,(rl_n + 6)			; between them: the bank, a small island's inside the edge
	cp $FF
	ld a,(rl_edge)
	jr z,1F
	ld a,(rl_bank)
1:	ld ixh,a
	ld a,(rl_n + 2)
	sub 4
	call rl_run
	ld a,(rl_edge)
	ld ixh,a
	ld a,(rl_n + 2)
	call rl_run
	ld a,(rl_water)
	ld ixh,a
	ld a,(rl_n + 3)
	call rl_run
	ld a,(rl_edge)
	ld ixh,a
	ld a,(rl_n + 3)
	add a,4
	call rl_run
.end	ld a,(rl_bank)			; the bank to the end
	ld ixh,a
	ld a,255
; DE's dots from dot C to clock A's (RL_CLOCK0 the line's clock 0, 160 of them; clock k
; dot k + (k + 1) / 2; none if not past C) the pattern IXH; B the byte's dots so far (C not
; on a byte's start), DE that byte (any page: the masks rl_mask, rl_mask2 by HL; INC E). HL,
; IXL spent
rl_run:	ld l,a				; A: its dot (rl_dots)
	ld h,high rl_dots
	ld a,(hl)
	cp c				; (not past C: none)
	ret c
	ret z
	ld l,a				; L: the dot it ends at
	xor c
	and $F8
	jr nz,.cross
	ld a,c				; in C's byte: B + the pattern's dots C to L
	and 7
	add a,a
	add a,a
	add a,a
	ld c,a
	ld a,l
	and 7
	or c
	ld c,l
	add a,low rl_mask2
	ld l,a
	ld h,high rl_mask2
	ld a,(hl)
	and ixh
	or b
	ld b,a
	ret
.cross	ld a,c				; IXL: the bytes between (into .fill: 2 bytes of code
	and $F8				; each from its end)
	neg
	add a,l
	and $F8
	rrca
	rrca
	sub 2
	ld ixl,a
	ld a,c				; C's byte: B + the pattern's dots from C, out
	and 7
	or low rl_mask
	ld c,l				; (C: the dot it ends at)
	ld l,a
	ld h,high rl_mask
	ld a,(hl)
	and ixh
	or b
	ld (de),a
	inc e
	ld b,ixh			; (B: the pattern)
	ld hl,.end
	ld a,l
	sub ixl
	ld l,a
	jr nc,1F
	dec h
1:	ld a,b
	jp (hl)
.fill	rept ROW_BYTES - 1
	ld (de),a
	inc e
	endr
.end	ld a,c				; L's byte: the pattern's dots before L
	and 7
	or low rl_mask
	ld l,a
	ld h,high rl_mask
	ld a,(hl)
	cpl
	and b
	ld b,a
	ret
	assert (low rl_mask & 7) == 0
	else
rl_draw:
	ld bc,0				; C: the dot reached, B: its byte's dots so far
	ld a,(rl_n)			; the first gap: its left edge, water, right edge
	sub 4
	ld hl,(rl_bank - 1)		; (H: the bank's pattern)
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n)
	call rl_run
	ld a,(rl_n + 2)			; (the water up to the second gap's edge)
	cp $FF
	ld a,(rl_n + 1)
	jr z,1F
	ld a,(rl_n + 2)
	sub 4
	ld hl,rl_n + 1
	cp (hl)
	jr c,1F
	ld a,(hl)
1:	ld hl,(rl_water - 1)
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 1)
	add a,4
	call rl_run
	ld a,(rl_n + 2)			; the second gap
	cp $FF
	jr z,.end
	ld a,(rl_n + 6)			; between them: the bank, a small island's inside the edge
	cp $FF
	ld a,(rl_edge)
	jr z,1F
	ld a,(rl_bank)
1:	ld h,a
	ld a,(rl_n + 2)
	sub 4
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 2)
	call rl_run
	ld hl,(rl_water - 1)
	ld a,(rl_n + 3)
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 3)
	add a,4
	call rl_run
.end	ld a,(rl_bank)			; the bank to the end
	ld h,a
	ld a,255
; DE's dots from dot C to clock A's (RL_CLOCK0 the line's clock 0, 160 of them; clock k
; dot k + (k + 1) / 2; none if not past C) the pattern H; B the byte's dots so far (C not on
; a byte's start), DE that byte (in rl_buf: its page's rl_mask, rl_mask2; INC E). HL, IXL
; spent
rl_run:	push hl				; A: its dot (rl_dots)
	ld l,a
	ld h,high rl_dots
	ld a,(hl)
	pop hl
	cp c				; (not past C: none)
	ret c
	ret z
	ld l,a				; L: the dot it ends at
	xor c
	and $F8
	jr nz,.cross
	ld a,c				; in C's byte: B + the pattern's dots C to L
	and 7
	add a,a
	add a,a
	add a,a
	ld c,a
	ld a,l
	and 7
	or c
	add a,low rl_mask2
	ld c,e
	ld e,a
	ld a,(de)
	ld e,c
	and h
	or b
	ld b,a
	ld c,l
	ret
.cross	ld a,c				; IXL: the bytes between (into .fill: 2 bytes of code
	and $F8				; each from its end)
	neg
	add a,l
	and $F8
	rrca
	rrca
	sub 2
	ld ixl,a
	ld a,c				; C's byte: B + the pattern's dots from C, out
	and 7
	or low rl_mask
	ld c,e
	ld e,a
	ld a,(de)
	ld e,c
	and h
	or b
	ld (de),a
	inc e
	ld b,h				; (B, C: the pattern, the dot it ends at)
	ld c,l
	ld hl,.end
	ld a,l
	sub ixl
	ld l,a
	jr nc,1F
	dec h
1:	ld a,b
	jp (hl)
.fill	rept ROW_BYTES - 1
	ld (de),a
	inc e
	endr
.end	ld a,c				; L's byte: the pattern's dots before L
	and 7
	or low rl_mask
	ld l,e
	ld e,a
	ld a,(de)
	ld e,l
	cpl
	and b
	ld b,a
	ret
	assert (low rl_mask & 7) == 0
	endif
