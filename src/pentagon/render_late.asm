; The resident code put past render.asm's at the start's end (river_raid.asm's lt_install: from
; bank 4, over the start's code, free once it has run): code the start does not run

	ifndef PN_RING_8000
	include "late_cq.asm"
	endif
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

	ifndef PN_RING_8000
	include "late_deco.asm"
	endif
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

	ifdef PN_SPR_MOVED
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

	endif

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
