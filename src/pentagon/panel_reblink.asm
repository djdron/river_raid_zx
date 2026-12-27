; (panel_put.asm's) The panel's colour blinking (pn_frame's, each frame; A: panel_colours' D,
; $FF none) changed: its characters again (off: none, char_put; on: back), the needle off
; first (again after them: pn_frame)
	ifdef PN_RING_8000
pc_reblink:
	else
pn_reblink:
	endif
	ld hl,pn_blink
	cp (hl)
	ret z
	ld e,(hl)			; E: the colour (off: the new one; on: the old one)
	ld (hl),a
	inc a
	jr z,1F
	dec a
	ld e,a
1:	ld a,(pn_needle)
	inc a
	jr z,2F
	dec a
	ld (pn_needle),a
	push de
	ifdef PN_RING_8000
	call pc_noff
	else
	call needle_off
	endif
	pop de
	ld a,$FF
	ld (pn_needle),a
2:	ld b,60
3:	ld a,b
	dec a
	ld l,a
	ld h,high PANEL
	ld c,(hl)
	ld a,c
	rlca
	rlca
	and 3
	cp e
	jr nz,4F
	push de
	push bc
	ld a,l
	ifdef PN_GLYPH_BANK0
	call pn_char			; (A: the position)
	else
	ld l,c
	ifdef PN_RING_8000
	call pc_char
	else
	call char_put
	endif
	endif
	pop bc
	pop de
4:	djnz 3B
	ret
