; (render.asm's line builder, its part; PN_RING_8000: bank 4's, river_raid.asm's lm_image)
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
.green
	ifndef PN_RING_8000
	call bank_colour
	else
	ld a,(rl_bcol)
	endif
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
