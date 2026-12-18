; (render_late.asm's line builder, its part; PN_RING_8000: bank 4's, river_raid.asm's lm_image)
; A simple line (cl_line: cq_body; as the original's line, $AA8C: runs of whole bytes, the
; edges' pieces from a table by their place in the byte): its shores, each its edge's 6 dots
; (4 clocks) with the bank on one side, the water on the other, in words of their own: their
; first dots (cq_x), 2 or 4 (cq_k), the patterns' pieces (cq_hi). cq_on: 0 if not simple
; (flashing, a small island, an edge at the river's end, two shores in a
; word: rr_make; but the second's and the third's: cq_on 3)
cq_make:
	xor a
	ld (cq_on),a
	ld a,(rl_n + 5)
	cp 224
	ret z
	ld a,(rl_ph)			; the patterns' pieces by its place (rl_cache's cq_hi4; 0: none)
	add a,low cq_hi4
	ld l,a
	ld h,high cq_hi4
	ld a,(hl)
	or a
	ret z
	ld (cq_hi),a
	ld h,high rl_dots		; C, B, E, D: the edges' first dots
	ld a,(rl_n)
	sub 4
	cp RL_CLOCK0
	ret c
	ld l,a
	ld c,(hl)
	ld a,(rl_n + 2)
	cp $FF
	jr z,.two
	ld a,(rl_n + 6)
	cp $FF
	ret z
	ld a,(rl_n + 3)
	cp RL_CLOCK0 + 160 - 4 + 1
	ret nc
	ld l,a
	ld d,(hl)
	ld a,(rl_n + 2)
	sub 4
	ld l,a
	ld e,(hl)
	ld a,(rl_n + 1)
	ld l,a
	ld b,(hl)
	ld a,b				; each in words after the one before's
	and $F0
	ld h,a
	ld a,c
	add a,5
	and $F0
	cp h
	ret nc
	ld a,e
	and $F0
	ld h,a
	ld a,b
	add a,5
	and $F0
	cp h
	jr c,3F
	ret nz
	ld a,b				; the second's piece's last word the third's first (a narrow
	add a,5				; island; the bank between them: cq_on 3, cq_bodyj)
	cp e
	ret nc
	ld a,d
	and $F0
	ld h,a
	ld a,e
	add a,5
	and $F0
	cp h
	ret nc
	ld a,2
	ld (cq_on),a
	jr 4F
3:	ld a,d
	and $F0
	ld h,a
	ld a,e
	add a,5
	and $F0
	cp h
	ret nc
4:	ld (cq_x),bc
	ld (cq_x + 2),de
	ld a,4
	jr 2F
.two	ld a,(rl_n + 1)
	cp RL_CLOCK0 + 160 - 4 + 1
	ret nc
	ld l,a
	ld b,(hl)
	ld a,b
	and $F0
	ld h,a
	ld a,c
	add a,5
	and $F0
	cp h
	ret nc
	ld (cq_x),bc
	ld a,2
2:	ld (cq_k),a
	ld hl,cq_on			; (1, or 3: cq_bodyj's)
	inc (hl)
	ret

