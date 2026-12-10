; The resident code put past render.asm's at the start's end (river_raid.asm's lt_install: from
; bank 4, over the start's code, free once it has run): code the start does not run

; A simple line (cl_line: cq_body; as the original's line, $AA8C: runs of whole bytes, the
; edges' pieces from a table by their place in the byte): its shores, each its edge's 6 dots
; (4 clocks) with the bank on one side, the water on the other, in words of their own: their
; first dots (cq_x), 2 or 4 (cq_k), the patterns' pieces (cq_hi). cq_on: 0 if not simple
; (flashing, a small island, an edge at the river's end, two shores in a
; word: rr_make)
cq_make:
	xor a
	ld (cq_on),a
	ld a,(rl_n + 5)
	cp 224
	ret z
	ld a,(rl_pat)
	ld l,a
	ld h,high drot
	ld a,(rl_road)			; the bank's pattern's pieces (rl_banks): cq_pieces, cq_road's
	ld c,high cq_pieces		; 1-4 (3 pages each), none
	or a
	jr z,1F
	inc a
	ret z
	sub 2
	ld c,a
	add a,a
	add a,c
	add a,high cq_road
	ld c,a
1:	ld a,l				; the patterns' pieces: drot's 0 and 2 the same
	sub low drot
	ld b,c
	cp 12
	jr nz,1F
	inc b
1:	cp 36
	jr nz,1F
	inc b
	inc b
1:	ld a,b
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
	ret nc
	ld a,d
	and $F0
	ld h,a
	ld a,e
	add a,5
	and $F0
	cp h
	ret nc
	ld (cq_x),bc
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
	ld a,1
	ld (cq_on),a
	ret

; A run's A whole words (from IXL down) of the pattern at P: LD DE,nn, PUSH DE each; the bank's
; (OP: rl_bop) PUSH BC each ($FFFF) or PUSH AF ($AAAA) if so (the water's never: 00, 22, 88)
	macro CQ_RUN P, OP
	or a
	jr z,.e
	ld b,a
	if OP
	ld a,(rl_bop)
	or a
	jr nz,.w
	endif
	ld (hl),$11
	inc hl
	ld a,(P)
	ld (hl),a
	inc hl
	ld (hl),a
	inc hl
	ld a,$D5
.w	ld (hl),a
	inc hl
	djnz .w
.e
	endm
; Shore I (BANK: the bank on its right, SIDE 128, else the water): the run's whole words up
; to its words (the bank's: cq_bank), its piece (cq_pieces: 1 word, the edge's first dot o
; 0-10; else 2)
	macro CQ_SHORE I, BANK, SIDE
	ld a,(cq_x + I)
	ld e,a
	add a,5
	rrca
	rrca
	rrca
	rrca
	and $0F
	cpl
	add a,ixl
	if BANK
	push de
	call cq_bank
	pop de
	else
	CQ_RUN rl_water, 0
	endif
	ld a,e
	rrca
	rrca
	rrca
	rrca
	and $0F
	ld ixl,a
	ld a,e
	and $0F
	ld b,a
	add a,a
	add a,a
	add a,a
	or SIDE
	ld e,a
	ld a,(cq_hi)
	ld d,a
	ld a,b
	cp 11
	ex de,hl
	ldi
	ldi
	ldi
	ldi
	jr c,.one
	ldi
	ldi
	ldi
	ldi
.one	ex de,hl
	endm

; ------------------------------------------------------------------------------------------
; A decoration on the bank (river_gen's dl_deco: its row on the line being made, D its byte,
; DECO_WIDTH bytes from DECO_BITMAP, 2 bits a dot: 0 black, 1 the bank, 2 the edge, 3 the
; water) for render_line, which puts it into the line's picture (page $8000: bank 0's full). HL, DE,
; BC kept
pn_deco:
	ld (pd_width),a
	ld a,d
	ld (pd_byte),a
	exx				; (HL, DE, BC kept: the shadow ones spent)
	ld a,(pd_width)			; its row (pd_row): 0 at its first bytes, the last one's next
	add a,a				; after the last one's, else not known (255)
	ld l,a
	ld h,0
	ld bc,ROM_DECO_BITMAP
	add hl,bc
	ld c,(hl)
	inc hl
	ld b,(hl)
	ld de,(DECO_BITMAP)
	ld h,d
	ld l,e
	or a
	sbc hl,bc
	ld a,0
	jr z,2F
	ld hl,(pd_bitmap)
	ld a,(pd_width)
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	or a
	sbc hl,de
	ld a,255
	jr nz,2F
	ld a,(pd_row)
	cp 255
	jr z,2F
	inc a
2:	ld (pd_row),a
	ld (pd_bitmap),de
	exx
	ld a,1
	ld (pd_on),a
	ret

; A decoration's row on a simple line (cq_make's; dk_find's words) in one of the bank's runs
; (left of the first shore, between the second and the third, right of the last): rl_buf's
; words there the bank (dk_put: the row over them; cq_bank: they in the run). Else cq_on 0
cq_deco:
	ld de,(cq_w0)			; E, D: its first and last word
	ld a,(cq_x)			; left of the first shore's words
	rrca
	rrca
	rrca
	rrca
	and $0F
	ld h,a
	ld a,d
	cp h
	jr c,.in
	ld a,(cq_k)			; right of the last's
	add a,low cq_x - 1
	ld l,a
	ld h,high cq_x
	ld a,(hl)
	add a,5
	rrca
	rrca
	rrca
	rrca
	and $0F
	cp e
	jr c,.in
	ld a,(cq_k)			; between the second's and the third's
	cp 4
	jr nz,.no
	ld a,(cq_x + 1)
	add a,5
	rrca
	rrca
	rrca
	rrca
	and $0F
	cp e
	jr nc,.no
	ld a,(cq_x + 2)
	rrca
	rrca
	rrca
	rrca
	and $0F
	ld h,a
	ld a,d
	cp h
	jr c,.in
.no	xor a
	ld (cq_on),a
	ret
.in	ld a,e
	add a,a
	add a,low rl_buf
	ld l,a
	ld h,high rl_buf
	ld a,d
	sub e
	inc a
	add a,a
	ld b,a
	ld a,(rl_bank)
1:	ld (hl),a
	inc l
	djnz 1B
	ret

; A bank's run's A whole words (from IXL down; cl_line's HL): a decoration's words in it
; (cq_w0 to cq_w1) from rl_buf (LD DE,nn and PUSH DE each), the run's on each side of them
cq_bank:
	ld c,a
	ld a,(cq_w1)
	cp ixl
	jr nc,.plain
	ld a,ixl
	sub c
	ld c,a				; C: the run's first word
	ld a,(cq_w0)
	cp c
	jr c,1F
	push bc
	ld a,(cq_w1)			; the run right of them
	cpl
	add a,ixl
	call .run
	ld a,(cq_w0)			; theirs, from the right
	ld b,a
	ld a,(cq_w1)
	sub b
	inc a
	ld b,a
	ld a,(cq_w1)
	add a,a
	add a,low rl_buf
	ld e,a
	ld d,high rl_buf
2:	ld (hl),$11
	inc hl
	ld a,(de)
	ld (hl),a
	inc hl
	inc e
	ld a,(de)
	ld (hl),a
	inc hl
	ld (hl),$D5
	inc hl
	dec e
	dec e
	dec e
	djnz 2B
	pop bc				; the run left of them
	ld a,(cq_w0)
	sub c
	jr .run
1:	ld a,ixl
	sub c
	jr .run
.plain	ld a,c
.run	CQ_RUN rl_bank, 1
	ret

; The simple line's code (cq_make's; cl_line's HL): from the right its shores' runs and pieces,
; then the bank to the line's start
cq_body:
	ld ixl,ROW_BYTES / 2		; IXL: the words left
	ld a,(cq_k)
	cp 4
	jp nz,.two
	CQ_SHORE 3, 1, 128
	CQ_SHORE 2, 0, 0
.two	CQ_SHORE 1, 1, 128
	CQ_SHORE 0, 0, 0
	ld a,ixl
	call cq_bank
	jp cl_line.end


; (spr_draw's .on) an object's picture's place: its map's (B: + 4 the odd clock's, C: its row)
; the row's offset (sm_map1, 2, 4 and their high bytes + 3 pages: 3 j, 4 j, 7 j), + sd_base's
; by the size, the parity and the shift (IXL: SE_LO): (B mod 8) 8 + s (here: no room by
; spr_draw; in a page)
	if low $ > $80
	ds $100 - low $
	endif
sd_base:
.n = 0
	dup 64
	if (.n >> 3) == 0 || (.n >> 3) == 4
	dw o1 + ((.n >> 5) * 8 + (.n & 7)) * O1_N * 3
	elseif (.n >> 3) == 1 || (.n >> 3) == 5
	dw o2 + (.n & 7) * O2_N * 4
	elseif (.n >> 3) == 2 || (.n >> 3) == 6
	dw o4 + (.n & 7) * O4_N * 7
	else
	dw 0
	endif
.n = .n + 1
	edup
	assert low sd_base <= $80

; (sprites.asm's sp_set) a player's frames' block 8 p + s (render.asm: pl; here: no room by
; spr_draw)
pl_base:
.n = 0
	dup 16
	dw pl + .n * PL_N * 3
.n = .n + 1
	edup
