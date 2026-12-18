; (render.asm's line builder: its code's makers; PN_RING_8000: bank 4's, river_raid.asm's lm_image)
; The newest line's code (in the ring after the line before's): rl_buf's 15 words from the
; right, LD DE,nn (a word unlike the one before it) and PUSH DE each, then LD HL with the line
; before's place, JP (IY) (IX spent)
cl_line:
	ld c,a				; (A: its number)
	ld hl,(cl_ptr)			; HL: its place (where the longest fits)
	ld de,-(ln_ring_end - LN_MAX + 1)
	add hl,de
	ld hl,(cl_ptr)
	jr nc,1F
	ld hl,ln_ring
1:	ld e,c
	ld d,high ln_lo
	ex de,hl
	ld (hl),e
	inc h
	ld (hl),d
	ex de,hl
	push hl
	ld a,(cq_on)			; by its shores (rl_make), else from its runs, or rl_buf's
	dec a
	jp z,cq_bodyp			; (cq_body if a decoration's row on it)
	dec a
	jp z,cq_bodyx			; (2: a piece's word under a decoration's row)
	jp p,cq_bodyj			; (3: a narrow island's)
	ld bc,$FFFF			; BC: the word in DE ($FFFF: none yet, DE never loaded so)
	ld a,(rl_deco)
	or a
	jp z,cr_body
	ld de,rl_buf + ROW_BYTES - 1	; DE: the word's D (its E before it)
	ld ixl,ROW_BYTES / 2
.w	ld a,(de)
	or a				; ($0000: PUSH AF, pic_draw's AF)
	jr z,.aa
.w1	dec e
	cp b
	jr nz,.d
	ld a,(de)
	cp c
	jr nz,.e
	inc a				; ($FFFF as in BC: DE not loaded yet, PUSH BC)
	jr z,.ff
.push	ld (hl),$D5			; PUSH DE: the word in DE
.next	inc hl
	dec e
	dec ixl
	jp nz,.w
.end	ld (hl),$21			; LD HL,nn
	inc hl
	ld de,(cl_prev)
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$FD			; JP (IY)
	inc hl
	ld (hl),$E9
	inc hl
	ld (cl_ptr),hl
	pop hl				; (the next line's line before)
	ld (cl_prev),hl
	ret
.d	inc a				; D unlike: $FFFF (PUSH BC: pic_draw's BC $FFFF), or
	jr nz,1F			; LD DE,nn and PUSH DE
	ld a,(de)
	inc a
	jr nz,2F
.bc	ld (hl),$C5
	jr .next
1:	dec a
	ld b,a
	ld a,(de)
	jr .ld
2:	ld b,$FF
	dec a
	jr .ld
.e	inc a				; E unlike (D as in DE): the same
	jr nz,1F
	ld a,b
	inc a
	jr z,.bc
	ld a,$FF
	jr .ld
1:	dec a
.ld	ld c,a
	ld (hl),$11
	inc hl
	ld (hl),c
	inc hl
	ld (hl),b
	inc hl
	jr .push
.ff	ld a,b
	inc a
	jr z,.bc
	jr .push
.aa	dec e
	ld a,(de)
	inc e
	or a
	ld a,0
	jr nz,.w1
	dec e
	ld (hl),$F5
	jr .next
	assert ROW_BYTES == 30

; The line rl_n into DE (30 bytes) in one pass from the left: its runs of bank, edge, water
; in order, each to its end: the bank (the edge's on a flashing line: its bank gap to the
; end), the 4 dots of edge either side of each water's gap, a small island's inside (two water
; gaps, one bank gap) the edge's; where they meet the later from the earlier's end, the water
; up to the next gap's edge (TS-Conf's render.asm: the water's gaps over the bank, the edges
; over them)
; The line's code from its runs (rr_make; as the original's line, $AA8C, from runs of whole
; bytes and the edge's pieces where they meet): from the right, the whole words up to the
; next run's end one LD DE,nn (unless DE has it) and a PUSH DE each (PUSH BC: $FFFF); a word
; with runs' ends in it its right run's pattern, at each end x the left one's put in from x
; on the left (XOR the two's difference under cr_masks' dots before x). In the second
; registers HL the run's end (rr_end; rr_end - 1: 0, the line's start), C the pattern on its
; right, B the dot reached (from 240 down), E the word's first dot; IX the word being made
cr_body:
	exx
	ld a,(rr_last)
	ld l,a
	ld h,high rr_pat
	ld c,(hl)			; the last run's pattern
	add a,RR_END - 1		; the end before it
	ld l,a
	ld b,ROW_BYTES * 8
.w	ld a,b
	or a
	jr z,.done
	sub 16
	ld e,a
	ld a,(hl)
	sub e
	jr z,.whole
	jr nc,.part
.whole	ld a,(hl)			; to the run's end: the whole words
	add a,15
	and $F0
	ld d,a
	ld a,b
	sub d
	ld b,d
	rrca
	rrca
	rrca
	rrca
	ex af,af'
	ld a,c
	exx
	ld d,a
	ld e,a
	call cw_emit
	ex af,af'
	dec a
	jr z,2F
	dec hl				; the rest: as the first's PUSH
	ld d,(hl)
	inc hl
1:	ld (hl),d
	inc hl
	dec a
	jr nz,1B
2:	exx
	jr .w
.part	ld d,c				; (A: the end in the word)
	ld ixl,d
	ld ixh,d
.end	ld d,a				; the left run's pattern from the end x on the left
	res 4,l
	ld a,(hl)
	set 4,l
	xor c
	push hl
	ld h,high cr_masks
	ld l,d
	ld d,a
	ld a,(hl)
	and d
	xor ixl
	ld ixl,a
	set 5,l
	ld a,(hl)
	and d
	xor ixh
	ld ixh,a
	pop hl
	ld a,d
	xor c
	ld c,a
	dec l				; the end before it: in the word too?
	ld a,(hl)
	sub e
	jr z,1F
	jr nc,.end
1:	ld b,e
	push ix
	exx
	pop de
	call cw_emit
	exx
	jr .w
.done	exx
	jp cl_line.end

; The word DE's code at HL: PUSH BC ($FFFF), PUSH AF (0), else PUSH DE, after LD DE,nn unless DE has it
; already (BC: the word in DE)
cw_emit:
	ld a,d
	and e
	inc a
	jr z,.bc
	ld a,d
	or e
	jr z,.af
	ld a,e
	cp c
	jr nz,.ld
	ld a,d
	cp b
	jr z,.push
.ld	ld (hl),$11
	inc hl
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld b,d
	ld c,e
.push	ld (hl),$D5
	inc hl
	ret
.bc	ld (hl),$C5
	inc hl
	ret
.af	ld (hl),$F5
	inc hl
	ret

