; The tank's entry (sprites.asm's spr_players, bank 0; A its kind's frame 0-7): its frame
; with its mask (tk_make's in TK_BANK: a row more above and below), drawn by it (SE_W 5)
sp_tank:
	ld e,a				; E: its frame's first row in TK_BANK (t)
	ld d,0
	ld hl,tk_t0
	add hl,de
	ld e,(hl)
	push de
	add a,10
	call spr_players.frame
	pop hl				; (L: t; the flags kept)
	ret z
	ld d,a
	ld a,(TANK_Y)
	add a,d
	dec a
	ld d,a
	inc b
	inc b
	ld h,$82			; (sp_set: sp_tk's)
	ld c,3
	ld a,(TANK_X)
	ld e,a
	call sp_set
	ld a,(ix + SE_ROW)		; (off: $FF)
	inc a
	ret z
	ld (ix + SE_ROW),a		; (its row its picture's, a row below its mask's; spr_draw a row
	ld (ix + SE_W),5		; up)
	ret
