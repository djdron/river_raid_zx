; (render_late.asm's line builder, its part; PN_RING_8000: bank 4's, river_raid.asm's lm_image)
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

