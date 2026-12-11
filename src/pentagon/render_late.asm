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
; others in the run): cq_on 2, the piece's word in cq_pieces' (cq_ovp: dk_putbx puts the row
; over it there for this line, cq_fix puts it back: cq_ovw), its place (cq_ovk), which (cq_ovt:
; 1 the shore after it, 2 the one before; the other shore that side not the same piece). Else
; cq_on 0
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
.pc	ld a,(cq_k)			; the other shore that side (C xor 2) its piece the same: no
	cp 4				; (Z, cq_on 0)
	jr nz,1F
	ld a,c
	xor 2
	add a,low cq_x
	ld l,a
	ld h,high cq_x
	ld a,(hl)
	ld b,a
	ld a,c
	add a,low cq_x
	ld l,a
	ld a,(hl)
	xor b
	and $0F
	jr z,.no
1:	ld a,c				; HL: the shore C's piece's code (cq_pieces' 8 o), B: o (NZ)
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

; A piece's word under a decoration's row (cq_deco's cq_on 2): cq_body as cq_on 1, its end
; at cq_fix (its last jump changed for this line)
cq_bodyx:
	ld de,cq_fix
	ld (cq_body.end + 1),de
	jp cq_body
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
