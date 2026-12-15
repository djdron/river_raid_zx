; The resident code put past render.asm's at the start's end (river_raid.asm's lt_install: from
; bank 4, over the start's code, free once it has run): code the start does not run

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

; A run's A whole words (from IXL down) of the pattern at P: LD DE,nn, PUSH DE each; the bank's
; (OP: rl_bop) PUSH BC each ($FFFF) or PUSH AF (0) if so; the water's (OP 2: rl_water, always 0)
; PUSH AF each
	macro CQ_RUN P, OP
	or a
	jr z,.e
	ld b,a
	if OP == 2
	ld a,$F5
	jr .w
	endif
	if OP == 1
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
; to its words (the bank's: cq_bank; BANK 2: no decoration, the run here), its piece (cq_pieces: 1 word, the edge's first dot o
; 0-10; else 2)
CQ_CB1		equ 16			; (the middle run's call cq_bank's place in cq_body)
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
	if BANK == 2
	CQ_RUN rl_bank, 1
	else
	if BANK
	push de
	if I == 1
	assert $ == cq_body.two + CQ_CB1	; (cq_bodyx's: cq_bankb on a line with 4 shores)
	endif
	call cq_bank
	pop de
	else
	CQ_RUN rl_water, 2
	endif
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
; water) for render_line, which puts it into the line's picture (dk_find: its row from
; its bytes' place). HL, DE, BC kept
pn_deco:
	ld (pd_width),a
	ld a,d
	ld (pd_byte),a
	ld a,1
	ld (pd_on),a
	exx				; (HL kept: the shadow one spent)
	ld hl,(DECO_BITMAP)
	ld (pd_bitmap),hl
	exx
	ret

; A decoration's row on a simple line (cq_make's; dk_find's words) in one of the bank's runs
; (left of the first shore, between the second and the third, right of the last): its words
; over the bank's (dk_putb: in rl_buf; cq_bank: they in the run). Its last word may be the
; next shore's piece's first one, or its first the shore before's last (by the water, its
; others in the run): cq_on 2, the piece's word in cq_pieces' (cq_ovp: the row over it there,
; cq_ovm, while cq_body makes this shore's piece, cq_ovw back after: cq_bodyx, cq_bankb,
; cq_fix), its place (cq_ovk), which (cq_ovt: 1 the shore after it, 2 the one before), when
; (cq_ova: the other shore that side may have the same piece: with 4 shores, the third's and
; the fourth's before the middle run, cq_ova 2: put back there; the first's and the second's
; after it, 1: put there; else 0). Else cq_on 0
	macro CQ_WORD			; A: a dot's word (A / 16)
	rrca
	rrca
	rrca
	rrca
	and $0F
	endm
cq_deco:
	ld de,(cq_w0)			; E, D: its first and last word
	ld a,(cq_x)			; left of the first shore's words
	CQ_WORD
	ld h,a
	ld a,d
	cp h
	ret c
	jr nz,.r
	ld a,e				; its last the first shore's piece's first (its first before)
	cp h
	jr nc,.no
	ld c,0
	jr .ovr
.r	ld a,(cq_k)			; right of the last's
	add a,low cq_x - 1
	ld l,a
	ld h,high cq_x
	ld a,(hl)
	add a,5
	CQ_WORD
	cp e
	ret c
	jr nz,.m
	cp d				; its first the last shore's piece's last (its last after)
	jr nc,.no
	ld a,(cq_k)
	dec a
	ld c,a
	jr .ovl
.m	ld a,(cq_k)			; between the second's and the third's
	cp 4
	jr nz,.no
	ld a,(cq_x + 1)
	add a,5
	CQ_WORD
	ld b,a
	ld a,(cq_x + 2)
	CQ_WORD
	ld h,a
	ld a,b
	cp e
	jr z,.m1
	jr nc,.no
	ld a,d
	cp h
	ret c
	jr nz,.no
	ld a,e				; its last the third shore's piece's first
	cp h
	jr nc,.no
	ld c,2
	jr .ovr
.m1	ld a,d				; its first the second shore's piece's last
	cp h
	jr nc,.no
	cp e
	jr z,.no
	ld c,1
	jr .ovl
.no	xor a
	ld (cq_on),a
	ret
.ovr	ld a,d				; the shore C's piece's first word (its code's last: LD DE at
	ld (cq_ovk),a			; 4 if 2 words, else 0)
	call .pc
	ret z
	ld a,b
	cp 11
	ld a,1
	jr c,1F
	ld a,5
1:	add a,l
	ld l,a
	ld a,1
	jr .ov
.ovl	ld a,e				; the shore C's piece's last word (its code's first)
	ld (cq_ovk),a
	call .pc
	ret z
	set 7,l
	inc l
	ld a,2
.ov	ld (cq_ovt),a
	ld (cq_ovp),hl
	ld a,(hl)
	ld (cq_ovw),a
	inc l
	ld a,(hl)
	ld (cq_ovw + 1),a
	ld a,2
	ld (cq_on),a
	ret
.pc
	ld a,(cq_k)			; when (cq_ova)
	cp 4
	ld a,0
	jr nz,1F
	ld a,c
	and 2
	ld a,1
	jr z,1F
	inc a
1:	ld (cq_ova),a
	ld a,c				; HL: the shore C's piece's code (cq_pieces' 8 o), B: o (NZ)
	assert high cq_x == high (cq_x + 3)
	add a,low cq_x
	ld l,a
	ld h,high cq_x
	ld a,(hl)
	and $0F
	ld b,a
	add a,a
	add a,a
	add a,a
	ld l,a
	ld a,(cq_hi)
	ld h,a
	or a				; (NZ: cq_hi's never 0)
	ret

; A narrow island's line (cq_make's cq_on 3): the second shore's piece's last word the third's
; first, both pieces in it (cq_join: the second's dots before the third's edge's, the
; third's from it), no run between them
cq_bodyj:
	ld ixl,ROW_BYTES / 2
	CQ_SHORE 3, 1, 128
	call cq_join
	CQ_SHORE 2, 0, 0
	ld de,(cq_jp)			; (the third's piece's word back)
	ld a,(cq_jw)
	ld (de),a
	inc e
	ld a,(cq_jw + 1)
	ld (de),a
	ld a,(cq_x + 1)			; the second's: its word before the joined one, if 2
	ld e,a
	rrca
	rrca
	rrca
	rrca
	and $0F
	ld ixl,a
	ld a,e
	and $0F
	cp 11
	jr c,1F
	add a,a
	add a,a
	add a,a
	add a,128 + 4
	ld e,a
	ld a,(cq_hi)
	ld d,a
	ex de,hl
	ldi
	ldi
	ldi
	ldi
	ex de,hl
1:	CQ_SHORE 0, 0, 0
	ld a,ixl
	call cq_bank
	jp cl_line.end
; The joined word in the third's piece's first word's place (cq_jp; cq_jw: its own; HL kept)
cq_join:
	push hl
	ld a,(cq_x + 1)			; DE: the second's piece's last word (its code's first)
	and $0F
	add a,a
	add a,a
	add a,a
	add a,128 + 1
	ld l,a
	ld a,(cq_hi)
	ld h,a
	ld e,(hl)
	inc l
	ld d,(hl)
	ld a,(cq_x + 2)			; HL: the third's piece's first word (its code's last), C: o
	and $0F
	ld c,a
	add a,a
	add a,a
	add a,a
	ld b,a
	ld a,c
	cp 11
	ld a,1
	jr c,1F
	ld a,5
1:	add a,b
	ld l,a
	ld (cq_jp),hl
	push hl
	ld a,c				; B, C: the dots before o (cr_masks)
	add a,low cr_masks
	ld l,a
	ld h,high cr_masks
	ld b,(hl)
	add a,32
	ld l,a
	ld c,(hl)
	pop hl
	ld a,(hl)			; the second's before them, the third's from them
	ld (cq_jw),a
	xor e
	and b
	xor (hl)
	ld (hl),a
	inc l
	ld a,(hl)
	ld (cq_jw + 1),a
	xor d
	and c
	xor (hl)
	ld (hl),a
	pop hl
	ret

; A piece's word under a decoration's row (cq_deco's cq_on 2): cq_body as cq_on 1, the
; row over it in cq_pieces' (now, or at the middle run: cq_bankb), its last jump to cq_fix
; (back after)
cq_bodyx:
	ld de,cq_fix
	ld (cq_body.end + 1),de
	ld a,(cq_ova)
	or a
	jr z,1F
	ld de,cq_bankb
	ld (cq_body.two + CQ_CB1 + 1),de
	dec a
	jp z,cq_body
1:	ld de,(cq_ovp)
	ld a,(cq_ovm)
	ld (de),a
	inc e
	ld a,(cq_ovm + 1)
	ld (de),a
	jp cq_body
cq_bankb:				; the middle run's (cq_ova 1: the row over the word now,
	push hl				; 2: the word back), then cq_bank
	ld hl,cq_bank
	ld (cq_body.two + CQ_CB1 + 1),hl
	ld hl,cq_ovm
	ld e,a
	ld a,(cq_ova)
	dec a
	jr z,1F
	ld hl,cq_ovw
1:	ld a,e
	push de
	ld de,(cq_ovp)
	ldi
	ldi
	pop de
	pop hl
	jp cq_bank
cq_fix:
	ld de,cl_line.end
	ld (cq_body.end + 1),de
	ld de,(cq_ovp)			; the piece's word back
	ld a,(cq_ovw)
	ld (de),a
	inc e
	ld a,(cq_ovw + 1)
	ld (de),a
	jp cl_line.end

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
	ld a,(cq_w1)			; the run right of them (C kept)
	cpl
	add a,ixl
	CQ_RUN rl_bank, 1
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
					; the run left of them
	ld a,(cq_w0)
	sub c
	jr .run
1:	ld a,ixl
	sub c
	jr .run
.plain	ld a,c
.run	CQ_RUN rl_bank, 1
	ret

; The object of slot ds_current (display_simple's: ds_rowp its first row, going down in
; memory, ds_rows of them from the line of ds_counter, X and size at IY + 22, + 33): its
; entry, as sprites.asm's sp_set made it (one pass here, its values in registers; bank 0
; full): SE_ROW, SE_ROWS on the river (off: SE_ROW $FF), SE_COL, SE_LO X's dot's byte and
; shift (sx_dot), SE_W 3 single (1 a jet's, by XOR), 4 double, 7 quadruple, SE_PTR its
; picture's row (the shape's byte at $B900 + i: row 255 - i, L) and map (H: 0 single, 1
; double, 2 quadruple, + 4 the odd clock's: a single one's by X's parity, a fuel depot's
; never, a balloon's always). IY kept
ds_obj:
	ld a,(spr_on)
	or a
	ret z
	ld a,(ds_rows)
	or a
	ret z
	ld b,a				; B: its rows
	ld a,(iy + 33)			; C: SE_W, E: its map
	and 3
	jr z,.single
	cp 3
	ld c,7
	ld e,2
	jr z,.big
	ld c,4
	dec e
.big	ld a,(iy + 0)			; (a balloon: its mixed one)
	cp $0C
	jr nz,.dot
	set 2,e
	jr .dot
.single	ld c,3
	ld e,0
	ld a,(iy + 0)
	cp $0F				; (a fuel depot: its even picture)
	jr z,.dot
	cp $0C				; (a balloon: its mixed one)
	jr z,.odd
	cp 7				; (a jet: by XOR)
	jr nz,1F
	ld c,1
1:	bit 0,(iy + 22)
	jr z,.dot
.odd	ld e,4
.dot	ld h,high sx_dot		; D: X's dot
	ld l,(iy + 22)
	ld a,(hl)
	cp $FF
	jr z,.off
	ld d,a
	ld a,(ds_rowp)			; IXL: its picture's row
	cpl
	ld ixl,a
	ld a,(ds_counter)		; the first row on the river: rows left out above it
	sub $44
	cp 220
	jr nc,.above
	sub RIVER_FIRST
	jr nc,.in
	neg
	jr .skip
.above	neg
	add a,RIVER_FIRST
.skip	cp b
	jr nc,.off
	ld h,a
	ld a,b
	sub h
	ld b,a
	ld a,ixl
	add a,h
	ld ixl,a
	xor a
.in	cp RIVER_LINES			; (below the river: off)
	jr nc,.off
	ld h,a				; none past the river's last
	add a,b
	cp RIVER_LINES + 1
	jr c,1F
	ld a,RIVER_LINES
	sub h
	ld b,a
1:	ld a,(ds_current)		; HL: its entry; SE_ROW, SE_ROWS, SE_COL, SE_LO, SE_W, SE_PTR
	add a,a
	add a,a
	add a,a
	add a,low se_objs
	ld l,a
	ld a,h
	ld h,high se_objs
	ld (hl),a
	inc l
	ld (hl),b
	inc l
	ld a,d
	rrca
	rrca
	rrca
	and 31
	ld (hl),a
	inc l
	ld a,d
	and 7
	ld (hl),a
	inc l
	inc l
	ld (hl),c
	inc l
	ld a,ixl
	ld (hl),a
	inc l
	ld (hl),e
	ret
	assert high se_objs == high (se_objs + SLOTS * SE_SIZE - 1)
.off	ld a,(ds_current)
	add a,a
	add a,a
	add a,a
	add a,low se_objs
	ld l,a
	ld h,high se_objs
	ld (hl),$FF
	ret

; The simple line's code (cq_make's; cl_line's HL): from the right its shores' runs and pieces,
; then the bank to the line's start (cq_bodyp: no decoration's row on it, the bank's runs here)
cq_bodyp:
	ld a,(cq_w1)
	inc a
	jp nz,cq_body
	ld ixl,ROW_BYTES / 2
	ld a,(cq_k)
	cp 4
	jp nz,.two
	CQ_SHORE 3, 2, 128
	CQ_SHORE 2, 0, 0
.two	CQ_SHORE 1, 2, 128
	CQ_SHORE 0, 0, 0
	ld a,ixl
	CQ_RUN rl_bank, 1
	jp cl_line.end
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
.end	jp cl_line.end			; (cq_bodyx's: cq_fix)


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

; (render.asm's dk_putb's others: page $8000 full)
; ... and a shore's piece's word under it too (cq_deco's cq_on 2): the row over that word
; (cq_ovm: cq_bodyx puts it in cq_pieces'), its words in the bank's run without it
dk_putbx:
	call dk_putb
	ld a,(dk_bank)
	ld bc,P7FFD
	out (c),a
	ld a,(cq_w0)
	ld b,a
	ld a,(cq_ovk)
	sub b
	add a,a
	ld e,a
	ld d,0
	ld hl,(dk_m)
	add hl,de
	push hl
	pop ix
	ld a,(dk_ps)
	ld e,a
	add hl,de
	ld de,(cq_ovw)			; (it OR the picture) AND $FF's
	ld a,e
	or (hl)
	and (ix + 0)
	ld e,a
	inc hl
	ld a,d
	or (hl)
	and (ix + 1)
	ld d,a
	ld (cq_ovm),de
	ld hl,cq_w1
	ld a,(cq_ovt)
	dec a
	jr z,1F
	dec hl
	inc (hl)
	jr 2F
1:	dec (hl)
2:	BANK GAME_BANK
	ret

; The decoration's row (dk_find's) on rl_buf's words (rl_draw's line): each (OR its picture)
; AND its $FF's (its mask OR its picture)
dk_put:
	ld a,(dk_bank)
	ld bc,P7FFD
	out (c),a
	ld a,(cq_w0)
	add a,a
	add a,low rl_buf
	ld e,a
	ld d,high rl_buf
	ld hl,(dk_m)
	push hl
	pop ix
	ld a,(dk_ps)
	ld c,a
	ld b,0
	add hl,bc
	ld a,(dk_n)
	ld b,a
1:	ld a,(de)
	or (hl)
	and (ix + 0)
	ld (de),a
	inc hl
	inc ix
	inc e
	djnz 1B
	BANK GAME_BANK
	ret
