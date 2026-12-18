; The panel (panel_pn.asm): a character, the needle into screen A (render.asm's; PN_RING_8000:
; bank 3's, PL_BANK's, with its glyphs at $C800: river_raid.asm's p3_image, render.asm's
; char_put, needle_put, needle_off its way in)

; The next row's place after DE's (in the screen: the character's rows, the third's)
	macro PN_DOWN
	inc d
	ld a,d
	and 7
	jr nz,.d@@
	ld a,e
	add a,32
	ld e,a
	jr c,.d@@
	ld a,d
	sub 8
	ld d,a
.d@@
	endm

; Panel position A's character, glyph L, 1.5 times as wide as the river: its 8 clocks (from an
; even one) 12 dots, character c from the river's dot 12 c: an even one from a byte's start
; (pn_wfont's: the byte, the next's left half), an odd one from the middle of one (pn_wofont's,
; the same dots 4 on: the byte's right half, the next); into screen A (PL_BANK)
	macro CP_EVEN			; a row: the byte, the next's left half (its right one kept)
	ld a,(hl)
	inc l
	ld (de),a
	inc e
	ld a,(de)
	and $0F
	or (hl)
	inc l
	ld (de),a
	dec e
	endm
	macro CP_ODD			; a row: the byte's right half (its left one kept), the next
	ld a,(de)
	and $F0
	or (hl)
	inc l
	ld (de),a
	inc e
	ld a,(hl)
	inc l
	ld (de),a
	dec e
	endm
; (PN_TWO_SCREENS) the place DE changed, its rows 8 (or 10: N $80), noted for B's copy
; (pic_two.asm's pp_end); past PN_DMAX the panel whole; A, F lost
	macro PN_NOTE n
	ifdef PN_TWO_SCREENS
	push hl
	ld a,(pn_dn)
	cp PN_DMAX
	jr nc,.full@@
	inc a
	ld (pn_dn),a
	add a,a
	add a,low pn_dl - 2
	ld l,a
	ld h,high pn_dl
	ld (hl),e
	inc l
	ld a,d
	or n
	ld (hl),a
	jr .done@@
.full@@	ld a,1
	ld (pn_dirty_b),a
.done@@	pop hl
	endif
	endm
	ifdef PN_RING_8000
pc_char:
	else
char_put:
	endif
	ld h,0				; HL: its rows (2 bytes each), from the glyph's
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld b,PN_ROW0			; B: its first row, A: its place in the row
	cp 20
	jr c,1F
	sub 20
	ld b,PN_ROW1
	cp 20
	jr c,1F
	sub 20
	ld b,PN_ROW2
1:	ld c,a				; C: its byte (from the river's): c + c / 2; odd: the half
	srl a
	push af
	add a,c
	ld c,a
	push hl
	call row_addr			; DE: its first row's byte
	pop hl
	ld a,e
	add a,c
	ld e,a
	PN_NOTE 0
	ifndef PN_RING_8000
	BANK PL_BANK			; (the characters)
	endif
	pop af
	jp c,.odd
	ld bc,pn_wfont
	add hl,bc
	dup 7
	CP_EVEN
	PN_DOWN
	edup
	CP_EVEN
	ifndef PN_RING_8000
	BANK GAME_BANK
	endif
	ret
.odd	ld bc,pn_wofont
	add hl,bc
	dup 7
	CP_ODD
	PN_DOWN
	edup
	CP_ODD
	ifndef PN_RING_8000
	BANK GAME_BANK
	endif
	ret
	assert (low pn_wfont & 15) == 0 && (low pn_wofont & 15) == 0

	macro NP_ROW			; needle_put's row: the bytes kept, the needle's dots over them
	ld a,(de)
	ld (hl),a
	inc l
	or b
	ld (de),a
	inc e
	ld a,(de)
	ld (hl),a
	inc l
	or c
	ld (de),a
	dec e
	endm
	macro NO_ROW			; needle_off's: the bytes back
	ld a,(hl)
	ld (de),a
	inc l
	inc e
	ld a,(hl)
	ld (de),a
	inc l
	dec e
	endm
; The needle (2 clocks: 3 dots, 10 rows) at clock A over the panel, screen A: its dot as
; the river's (sprites.asm: 8 + k + (k + 1) / 2, k = A - RL_CLOCK0); the bytes under it kept
; (pn_under, from pn_uaddr) for needle_off
	ifdef PN_RING_8000
pc_needle:
	else
needle_put:
	endif
	sub RL_CLOCK0
	ld c,a
	inc a
	srl a
	add a,c
	add a,8
	ld c,a				; its byte (from the river's) and the dots
	and 7
	ld b,a
	ld hl,$E000
	jr z,2F
1:	srl h
	rr l
	djnz 1B
2:	push hl
	ld a,c
	rrca
	rrca
	rrca
	and 31
	sub SCREEN_COL
	ld c,a
	ld b,PN_NEEDLE			; DE: its first row's byte
	call row_addr
	ld a,c
	add a,e
	ld e,a
	ld (pn_uaddr),de
	PN_NOTE $80
	pop bc				; B, C: its dots
	ld hl,pn_under
	ld ixl,10
.row	NP_ROW
	PN_DOWN
	dec ixl
	jr nz,.row
	ret
	assert high pn_under == high (pn_under + 19)
; The needle off: the bytes it was over back
	ifdef PN_RING_8000
pc_noff:
	else
needle_off:
	endif
	ld de,(pn_uaddr)
	PN_NOTE $80
	ld hl,pn_under
	ld b,10
.row	NO_ROW
	PN_DOWN
	djnz .row
	ret

