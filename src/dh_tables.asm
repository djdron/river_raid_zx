; The tables dh_obj and dh_pf look up (each port's init_tables, after dh_init): ov_exp2,
; ov_exp4 (a byte's dots twice and 4 times as wide), edge_lo, edge_hi (each byte's first and
; last dots) and edge2_lo, edge2_hi (the same doubled)
dh_tables:
	ld hl,ov_exp2			; dh_obj's: a byte's dots twice and 4 times as wide
.ov	ld a,l
	rrca
	rrca
	rrca
	rrca
	call .g16
	ld (hl),a			; (bits 7-4)
	inc h
	ld a,l
	call .g16
	ld (hl),a			; (bits 3-0)
	ifndef PN_48K			; (the 48K's: none, display_hits' hit_test4)
	ld h,high ov_exp4
	ld b,4				; 4 times: a pair of bits a byte, from bits 7-6
	ld c,l
.ov4	ld a,c
	rlca
	rlca
	ld c,a
	and 3
	push hl
	ld e,a
	ld d,0
	ld hl,.f4
	add hl,de
	ld a,(hl)
	pop hl
	ld (hl),a
	inc h
	djnz .ov4
	endif
	ld h,high ov_exp2
	inc l
	jr nz,.ov
	ld l,0				; each byte's first and last dots (edge_lo, edge_hi; display)
.eb	ld b,l
	ld c,0				; C the dot (bit 7 first), D the first ($FF none yet), E the
	ld de,$FF00			; last + 1
.ebb	sla b
	jr nc,.ebn
	ld e,c
	inc e
	inc d
	jr z,.ebf
	dec d
	jr .ebn
.ebf	ld d,c
.ebn	inc c
	bit 3,c
	jr z,.ebb
	ld h,high edge_lo
	ld (hl),d
	inc h
	ld (hl),e
	inc l
	jr nz,.eb
	ld hl,edge_lo			; edge2_lo, edge2_hi: the same doubled (a size 1 sprite's
	ld de,edge2_lo			; dots, 2 clocks each: dh_pf)
	ld bc,2 * 256
.e2	ld a,(hl)
	add a,a
	ld (de),a
	inc hl
	inc de
	dec bc
	ld a,b
	or c
	jr nz,.e2
	ret
; A's bits 3-0 each twice (bit 3 first)
.g16	and $0F
	push hl
	ld e,a
	ld d,0
	ld hl,.t16
	add hl,de
	ld a,(hl)
	pop hl
	ret
.t16	db $00,$03,$0C,$0F,$30,$33,$3C,$3F,$C0,$C3,$CC,$CF,$F0,$F3,$FC,$FF
.f4	db $00,$0F,$F0,$FF
