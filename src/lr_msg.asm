; The lines at HL (each its row, then its text, 0; $FF the end) in the middle of screen A, as
; the Atari's text screen shows it: its OS font (font.inc), cyan on blue, the border blue too.
; Then until a key is pressed (all of them up first; LR_NO_KEYS: not, the Pentagon's tape
; loads on under it). The port's lr_msg: HL pushed, the ULA's screen shown, its border blue,
; then on here (lr_lines)
lr_lines:
	ld hl,$4000			; the screen: paper, its attributes cyan on blue
	ld de,$4001
	ld bc,$1800
	ld (hl),l
	ldir
	ld bc,$02FF
	ld (hl),$0D
	ldir
	pop hl
.line	ld a,(hl)			; its row (0-23), then its text, centred
	cp $FF
	jr z,lr_keys
	inc hl
	ld b,a
	push hl
	ld c,-1
.len	inc c
	ld a,(hl)
	inc hl
	or a
	jr nz,.len
	ld a,32
	sub c
	srl a
	ld c,a				; C: its column
	ld a,b				; DE: the row's first byte: $4000 + (row & $18) << 8 +
	and $18				; (row & 7) << 5 + the column
	or $40
	ld d,a
	ld a,b
	and 7
	rrca
	rrca
	rrca
	or c
	ld e,a
	pop hl
.char	ld a,(hl)
	inc hl
	or a
	jr z,.line
	push hl
	ld l,a				; the character's 8 bytes (ATASCII 32-127: font_e000,
	ld h,0				; font_e100, font_e300, 32 a page)
	add hl,hl
	add hl,hl
	add hl,hl
	ld bc,font_e000 - 32 * 8
	cp 64
	jr c,1F
	ld bc,font_e100 - 64 * 8
	cp 96
	jr c,1F
	ld bc,font_e300 - 96 * 8
1:	add hl,bc
	push de
	ld b,8
2:	ld a,(hl)
	ld (de),a
	inc hl
	inc d
	djnz 2B
	pop de
	inc e
	pop hl
	jr .char
lr_keys:
	ifdef LR_NO_KEYS
	ret
	endif
.up	xor a				; all up, then one down
	in a,($FE)
	cpl
	and $1F
	jr nz,.up
1:	xor a
	in a,($FE)
	cpl
	and $1F
	jr z,1B
	ret
