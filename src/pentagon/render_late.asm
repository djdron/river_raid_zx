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
	ifndef PN_RING_8000
	include "late_emit.asm"
	endif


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
