; The lines' factory (in RING_BANK at $C000, river_raid.asm; render.asm's render_line puts it in,
; its fixed part outside the window): a line's numbers into its picture (rl_make) and its code
; in the ring (cl_line), the tables they go by

rl_make:
	ld a,(span_top)			; (render_line's RL_N: the numbers in rl_n)
	ld l,a
	ld a,l				; its patterns (drot's): the edge's AA, 55 by its place, the
	and 3				; water's none (rl_cache's; the bank's: rl_banks)
	ld (rl_ph),a
	rra
	ld a,$AA
	jr nc,1F
	ld a,$55
1:	ld (rl_edge),a
	call rl_banks
	ld a,255			; (no decoration's words: cq_bank)
	ld (cq_w1),a
	xor a
	ld (rl_deco),a
	ld a,(pd_on)			; (pncheck: a decoration's row on it)
	ld (rl_pd),a
	or a
	jp z,rl_lines
	xor a
	ld (pd_on),a
	call dk_find			; a decoration's row on it: none on the river, by its shores or
	jp z,rl_lines			; its runs
	call cq_make			; a simple line, the row in a bank's run: by its shores, the row
	ld a,(cq_on)			; over the bank's words (not a narrow island's: cq_on 3)
	dec a
	jr nz,1F
	call cq_deco
	ld a,(cq_on)
	dec a
	jp z,dk_putb
	jp p,dk_putbx			; (2: a shore's piece's word under it too)
1:	xor a				; else its picture in rl_buf, the row over it
	ld (cq_on),a
	inc a
	ld (rl_deco),a
	ld de,rl_buf
	call rl_draw
	jp dk_put

; A decoration's row on the line being made (pn_deco's: its 4-clock groups c from pd_byte - 5,
; 6 dots each from dot 6 c), by its block (dk_gen's: made moved; its row's, its first group's
; last 3 bits'): its words on the river (cq_w0 to cq_w1), their baked row's place (dk_m: $FF's;
; the others dk_ps on), bytes (dk_n), bank (dk_bank). Z: none on the river
dk_find:
	ld hl,(pd_bitmap)		; the row after the last one's, the same byte and width (most
	ex de,hl			; lines: dkc_*): its block a row on, the words the same
	ld hl,(dkc_next)
	or a
	sbc hl,de
	jr nz,.new0
	ld hl,(pd_byte)			; (its byte and width)
	ld bc,(dkc_byte)
	sbc hl,bc
	jr nz,.new0
	assert pd_width == pd_byte + 1 && dkc_width == dkc_byte + 1
	ld l,b				; (the next: a row on)
	ld h,0
	add hl,de
	ld (dkc_next),hl
	ld hl,(dkc_w0)
	ld (cq_w0),hl
	ld a,l
	inc a
	ret z				; (none: Z)
	ld hl,(dk_m)
	ld de,(dkc_step)
	add hl,de
	ld (dk_m),hl
	ld hl,(dk_cz)			; (its code's too: dk_cgen's)
	ld de,(dk_cstep)
	add hl,de
	ld (dk_cz),hl
	ret				; (NZ)
.new0	ld a,(pd_width)
	ld c,a
.new	ld l,c				; (the next row's)
	ld h,0
	add hl,de
	ld (dkc_next),hl
	ld a,(pd_byte)
	ld (dkc_byte),a
	ld a,c
	ld (dkc_width),a
	ld l,a				; its row: its bytes' place from its first's, by W (DE - first)
	ld h,0				; / W: its first rows the most
	add hl,hl
	ld a,low ROM_DECO_BITMAP
	add a,l
	ld l,a
	adc a,high ROM_DECO_BITMAP
	sub l
	ld h,a
	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	ex de,hl
	or a
	sbc hl,de
	ld b,0
	ld e,c
	ld d,b
	jr 2F
1:	inc b
2:	sbc hl,de			; (no carry before: the first's)
	jr nc,1B
	ld a,b
	ld (dk_row),a
	ld hl,$FFFF			; (none yet)
	ld (dkc_w0),hl
	ld a,(pd_byte)			; C: its first group + 8
	add a,8 - 5
	ld c,a
	ld a,(pd_width)			; its dk_tab's entry: (W - 3) * 8 + k (c's last 3 bits)
	ld b,a
	add a,a
	add a,a
	add a,a
	ld l,a
	ld a,c
	and 7
	bit 0,a				; (odd k: k + 5's, its first dot 2 to the left, the same word:
	jr z,1F				; dk_gen's 4 shifts)
	add a,5
	and 7
1:	or l
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	ld (dk_ci),hl
	ld de,dk_tab - 3 * 32
	add hl,de
	ld a,(hl)
	ld (dk_bank),a
	inc hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ld b,(hl)			; its words (nw)
	ld a,b				; (its patterns' rows: 2 nw bytes apart)
	add a,a
	ld (dk_ps),a
	ld a,(dk_row)			; DE: its row's block: its first + row * nw * 10
	ld l,a
	ld h,0
	push de
	ld d,h
	ld e,l
	ld a,b
	jr 2F
1:	add hl,de
2:	dec a
	jr nz,1B
	ld (dk_rn),hl
	add hl,hl
	ld d,h
	ld e,l
	add hl,hl
	add hl,hl
	add hl,de
	pop de
	add hl,de
	ex de,hl
	ld c,b				; (C: nw)
	ld a,(pd_byte)			; L: its first word + 3 (3 c / 8, c + 8), H: its last + 3
	add a,8 - 5
	ld l,a
	add a,a
	add a,l
	rrca
	rrca
	rrca
	and $1F
	ld l,a
	add a,c
	dec a
	ld h,a
	xor a
	ld (dk_j0),a
	ld a,l				; those on the river (3 to 17): the first's place in the block
	sub 3
	jr nc,3F
	neg
	ld (dk_j0),a
	add a,a				; (2 bytes a word)
	add a,e
	ld e,a
	adc a,d
	sub e
	ld d,a
	ld l,3
3:	ld a,h
	cp 17
	jr c,4F
	ld h,17
4:	ld a,h
	sub l
	jr nc,5F
	xor a				; (none: Z)
	ret
5:	inc a
	add a,a
	ld (dk_n),a
	ld (dk_m),de
	add a,a
	neg
	add a,low dk_putb.ldi_end
	ld ixl,a
	ld ixh,high dk_putb.ldi_end
	ld (dk_jp),ix
	ld a,l
	sub 3
	ld (cq_w0),a
	add a,a				; (dk_putb's: its first word's place)
	add a,low rl_buf
	ld ixl,a
	ld ixh,high rl_buf
	ld (dk_de),ix
	ld a,h
	sub 3
	ld (cq_w1),a
	ld hl,(cq_w0)
	ld (dkc_w0),hl
	ld a,c				; its rows' blocks: 10 nw bytes apart
	add a,a
	add a,a
	add a,c
	add a,a
	ld (dkc_step),a
	ld hl,(dk_ci)			; its rows as code (dk_cgen's dk_ctab: none, bank 0): their
	ld de,dk_ctab - 3 * 32		; bank, the first's place; 3 patterns of 4 nw bytes a row
	add hl,de
	ld a,(hl)
	ld (dk_cbank),a
	inc hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	ld a,c
	add a,a
	add a,a
	ld (dk_cps),a
	ld l,a
	add a,a
	add a,l
	ld (dk_cstep),a
	ld hl,(dk_rn)			; its row's: the first's + row nw 12
	add hl,hl
	add hl,hl
	push de
	ld d,h
	ld e,l
	add hl,hl
	add hl,de
	pop de
	add hl,de
	ld a,(dk_j0)			; dk_cz: + 4 (nw - 1 - j0 + cq_w0), its words from the right
	cpl
	add a,c
	ld e,a
	ld a,(cq_w0)
	add a,e
	add a,a
	add a,a
	ld e,a
	ld d,0
	add hl,de
	ld (dk_cz),hl
	or 1				; (NZ)
	ret


; The patterns by a line's place (its last 2 bits: 12 bytes each): the bank, the edge, the
; water (no dots: the fuel depots' letters clear over it), each turned left as a decoration's
; 6 dots from dot 6 c go right (c's last 2 bits: 0, 6, 4, 2 dots): rl_bank, rl_edge, rl_water
; the first of each
	align 64
drot:	db $FF, $FF, $FF, $FF, $AA, $AA, $AA, $AA, $00, $00, $00, $00
	db $DD, $77, $DD, $77, $55, $55, $55, $55, $00, $00, $00, $00
	db $FF, $FF, $FF, $FF, $AA, $AA, $AA, $AA, $00, $00, $00, $00
	db $77, $DD, $77, $DD, $55, $55, $55, $55, $00, $00, $00, $00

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

; The line's runs from its numbers (rl_n) and patterns, in order, as rl_draw draws them:
; rr_pat each one's pattern, rr_end the dot it ends at (the next begins there); rr_last
; the last's place
rr_make:
	ld ix,rr_pat
	ld c,0				; C: the dot reached
	ld a,(rl_bank)			; the first gap: its left edge, water, right edge
	ld h,a
	ld a,(rl_n)
	sub 4
	call rr_add
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n)
	call rr_add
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
1:	ld b,a
	ld a,(rl_water)
	ld h,a
	ld a,b
	call rr_add
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 1)
	add a,4
	call rr_add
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
	call rr_add
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 2)
	call rr_add
	ld a,(rl_water)
	ld h,a
	ld a,(rl_n + 3)
	call rr_add
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 3)
	add a,4
	call rr_add
.end	ld a,(rl_bank)			; the bank to the end
	ld h,a
	ld a,255
	call rr_add
	ld a,ixl
	dec a
	ld (rr_last),a
	ret
; A run to clock A's dot (rl_dots) of the pattern H, if past dot C (then C that dot)
rr_add:	ld e,a
	ld d,high rl_dots
	ld a,(de)
	cp c
	ret c
	ret z
	ld c,a
	ld (ix + RR_END),a
	ld (ix + 0),h
	inc ix
	ret

; (cq_make, cq_bank, cq_body, pn_deco, cq_deco: render_late.asm, copied past the program's
; resident code at the start's end)

; A line with no decoration: by its shores (cq_make) if it is simple, else from its runs
rl_lines:
	call cq_make
	ld a,(cq_on)
	or a
	ret nz
	jp rr_make

; The bank's pattern (rl_bank): the edge's on a flashing line, else by the line's colour's
; brightness (the Atari's: the bank's greens, the bridge's road's, as TS-Conf's line_bank),
; rd_pats' (the darker, the more dots), and its pieces' (rl_road: cq_pieces' 0, cq_road's
; 1-4, else 255: none, by its runs)
rl_banks:
	ld a,(rl_n + 5)
	cp 224
	jr nz,1F
	ld a,(rl_edge)			; (its PUSH: none, the edge's AA, 55 not BC's, AF's)
	ld (rl_bank),a
	xor a
	ld (rl_bop),a
	ret
1:	ld a,(road_row)			; the colour: the road's by its row; past it the frame's on its
	cp $7F				; first line, then the line before's
	jr z,.col
	cp $7E
	jr z,.past
	or a
	jp m,.green
	ld e,a
	ld d,0
	ld hl,ROM_ROAD_COLOURS
	add hl,de
	ld a,(hl)
	jr 2F
.past	ld a,$7F
	ld (road_row),a
.green	ld a,(rl_green)			; (render_line's bank_colour)
2:	ld hl,rl_col			; a new one: its patterns (rl_cache)
	cp (hl)
	call nz,rl_cache
.col	ld a,(rl_ph)			; its place's: the bank's pattern, its PUSH
	add a,low rl_c4
	ld l,a
	ld h,high rl_c4
	ld a,(hl)
	ld (rl_bank),a
	set 2,l
	ld a,(hl)
	ld (rl_bop),a
	ret
; Colour A the lines' (rl_col): its brightness b (2 b), its patterns by the line's place
; (rd_pats' 4 b on: rl_c4), their PUSH (rl_o4: PUSH BC $FF, PUSH AF $AA, else 0), their
; pieces (rd_slot's: rl_road)
rl_cache:
	ld (rl_col),a
	ld hl,rl_water			; (the water's no dots)
	ld (hl),0
	and $0E
	ld c,a
	rrca
	ld e,a
	ld d,0
	ld hl,rd_slot
	add hl,de
	ld a,(hl)
	ld (rl_road),a
	ld a,c
	add a,a
	ld e,a
	ld hl,rd_pats
	add hl,de
	ld de,rl_c4
	ld b,4
1:	ld a,(hl)
	ld (de),a
	push de
	inc de
	inc de
	inc de
	inc de
	ld c,$C5
	cp $FF
	jr z,2F
	ld c,$F5
	or a				; (never: the banks' patterns all dotted)
	jr z,2F
	ld c,0
2:	ld a,c
	ld (de),a
	pop de
	inc hl
	inc de
	djnz 1B
	ld a,(rl_road)			; its pieces by the line's place (cq_make's): cq_pieces', cq_road's
	ld c,high cq_pieces		; 1-4 (3 pages each), none (0); drot's 0 and 2 the same, 1 the
	or a				; next page, 3 the one after
	jr z,1F
	inc a
	ld c,0
	jr z,1F
	sub 2
	ld c,a
	add a,a
	add a,c
	add a,high cq_road
	ld c,a
1:	ld hl,cq_hi4
	assert high cq_hi4 == high (cq_hi4 + 3)
	ld (hl),c
	inc l
	ld a,c
	or a
	jr z,2F
	inc a
2:	ld (hl),a
	inc l
	ld (hl),c
	inc l
	or a
	jr z,3F
	inc a
3:	ld (hl),a
	ret

; the patterns by brightness 0-7 (the Atari's colour's 2 b; b 1: drot's), by the line's place
; (its last 2 bits), the dots 1 - b / 8 of them; their pieces (rl_road)
rd_pats:	db $FF, $FF, $FF, $FF, $FF, $DD, $FF, $77, $DD, $77, $DD, $77, $AA, $DD, $AA, $77
		db $AA, $55, $AA, $55, $88, $55, $88, $55, $88, $22, $88, $22, $00, $22, $00, $88
rd_slot:	db 255, 0, 1, 2, 3, 255, 4, 255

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


; The shores' pieces (cq_body): for the patterns (drot's 0 and 2, 1, 3), the bank on
; the left then on the right, the edge's first dot o in its word: its word's code (o 0-10;
; LD DE,nn and PUSH DE), or its next word's then its word's (o 11-15)
	align 256
cq_pieces:
	lua allpass ; luamc-ok
	local sets = {{0xFF, 0xAA, 0x00}, {0xDD, 0x55, 0x00}, {0x77, 0x55, 0x00}}
	local function word(a, e, b, o, base)
		local lo, hi = 0, 0
		for k = 0, 15 do
			local f = base + k
			local p = (f < o) and a or ((f < o + 6) and e or b)
			local bit = (p >> (7 - k % 8)) & 1
			if k < 8 then lo = lo | (bit << (7 - k)) else hi = hi | (bit << (15 - k)) end
		end
		return lo, hi
	end
	for s = 1, 3 do
		local bank, edge, water = sets[s][1], sets[s][2], sets[s][3]
		for side = 0, 1 do
			local a, b = bank, water
			if side == 1 then a, b = water, bank end
			for o = 0, 15 do
				local code
				if o <= 10 then
					local lo, hi = word(a, edge, b, o, 0)
					code = {0x11, lo, hi, 0xD5, 0, 0, 0, 0}
				else
					local lo1, hi1 = word(a, edge, b, o, 16)
					local lo, hi = word(a, edge, b, o, 0)
					code = {0x11, lo1, hi1, 0xD5, 0x11, lo, hi, 0xD5}
				end
				for _, v in ipairs(code) do sj.add_byte(v) end
			end
		end
	end
	endlua
; cq_pieces with the bank rd_pats' brightness 2, 3, 4, 6 (3 pages each by set: rl_banks'
; rl_road 1-4): the same, the bank's dots of that pattern (cr_pats)
cq_road:
	lua allpass ; luamc-ok
	local pats = {0xDD, 0x77, 0x77, 0xAA, 0xDD, 0x77, 0xAA, 0x55, 0x55, 0x88, 0x22, 0x22}
	local edges = {0xAA, 0x55, 0x55}
	local function word(a, e, b, o, base)
		local lo, hi = 0, 0
		for k = 0, 15 do
			local f = base + k
			local p = (f < o) and a or ((f < o + 6) and e or b)
			local bit = (p >> (7 - k % 8)) & 1
			if k < 8 then lo = lo | (bit << (7 - k)) else hi = hi | (bit << (15 - k)) end
		end
		return lo, hi
	end
	for r = 0, 3 do
		for s = 1, 3 do
			local bank, edge, water = pats[3 * r + s], edges[s], 0x00
			for side = 0, 1 do
				local a, b = bank, water
				if side == 1 then a, b = water, bank end
				for o = 0, 15 do
					local code
					if o <= 10 then
						local lo, hi = word(a, edge, b, o, 0)
						code = {0x11, lo, hi, 0xD5, 0, 0, 0, 0}
					else
						local lo1, hi1 = word(a, edge, b, o, 16)
						local lo, hi = word(a, edge, b, o, 0)
						code = {0x11, lo1, hi1, 0xD5, 0x11, lo, hi, 0xD5}
					end
					for _, v in ipairs(code) do sj.add_byte(v) end
				end
			end
		end
	end
	endlua
	assert $ == cq_road + 12 * 256
cr_masks:				; cr_body's: a word's dots before b (E; D at + 32)
	assert low cr_masks == 0		; (cr_body's: L the dot itself, + 32 by SET 5)
	db $00, $80, $C0, $E0, $F0, $F8, $FC, $FE, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF
	ds 15
	db $00, $00, $00, $00, $00, $00, $00, $00, $00, $80, $C0, $E0, $F0, $F8, $FC, $FE, $FF
