; The panel (panel_pn.asm): a character, the needle into screen A (render.asm's; PN_RING_8000:
; bank 3's, PL_BANK's, with its glyphs at $C800: river_raid.asm's p3_image, render.asm's
; char_put, needle_put, needle_off its way in)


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
; The panel's rows in the screen (its first row's byte: SCREEN_COL's on; row y's: 010y7y6
; 0y2y1y0, y5y4y3 + the column), each row of a character's 8 (the needle's 10) the next by
; INC D, the character row's end in a known place (PN_CROSS): row 0's after its 4th (its
; first row a character row's 4th), rows 1, 2 none, the needle's after its 3rd
PN_AT0		equ ($4000 | ((PN_ROW0 & $C0) << 5) | ((PN_ROW0 & 7) << 8) | ((PN_ROW0 & $38) << 2)) + SCREEN_COL
PN_AT1		equ ($4000 | ((PN_ROW1 & $C0) << 5) | ((PN_ROW1 & 7) << 8) | ((PN_ROW1 & $38) << 2)) + SCREEN_COL
PN_AT2		equ ($4000 | ((PN_ROW2 & $C0) << 5) | ((PN_ROW2 & 7) << 8) | ((PN_ROW2 & $38) << 2)) + SCREEN_COL
PN_ATN		equ ($4000 | ((PN_NEEDLE & $C0) << 5) | ((PN_NEEDLE & 7) << 8) | ((PN_NEEDLE & $38) << 2))
	assert (PN_ROW0 & 7) == 4 && (PN_ROW1 & 7) == 0 && (PN_ROW2 & 7) == 0 && (PN_NEEDLE & 7) == 5
	assert PN_ROW0 / 64 == 2 && PN_NEEDLE / 64 == 2	; (no third's end in them)
	macro PN_CROSS			; DE (after INC D past the character row's last): its next
	ld a,e
	add a,32
	ld e,a
	ld a,d
	sub 8
	ld d,a
	endm
; (PN_TWO_SCREENS) position A's character changed: its bit in pn_bits for B's copy (pic_two.asm's
; pp_end, render.asm's pic_flip: pn_copy); B, C lost
	macro PN_MARK
	ifdef PN_TWO_SCREENS
	push hl
	push af
	ld c,a
	and 7
	add a,low pn_masks
	ld l,a
	ld h,high pn_masks
	ld b,(hl)
	ld a,c
	rrca
	rrca
	rrca
	and 7
	add a,low pn_bits
	ld l,a
	ld h,high pn_bits
	ld a,(hl)
	or b
	ld (hl),a
	ld hl,pn_any			; (bit 0: a character's)
	set 0,(hl)
	pop af
	pop hl
	endif
	endm
	macro PN_ANY			; (PN_TWO_SCREENS) the needle moved: B's copy to look (pn_copy;
	ifdef PN_TWO_SCREENS		; bit 1: the needle's; its dots may be new in the same bytes)
	ld a,(pn_any)
	or 2
	ld (pn_any),a
	endif
	endm
	ifdef PN_RING_8000
pc_char:
	else
char_put:
	endif
	PN_MARK
	ifndef PN_GLYPH_BANK0
	ld c,a				; (L: its code; its colour blinking off: none, glyph 0)
	ld a,l
	rlca
	rlca
	and 3
	ld h,a
	ld a,(pn_blink)
	cp h
	ld a,l
	jr nz,1F
	xor a
1:	and $3F
	ld l,a
	ld a,c
	endif
	ifdef PN_48K
	ld h,high pn_gmap		; (the 48K: the glyphs the panel shows only, pn_widen's)
	ld l,(hl)
	endif
	ld h,0				; HL: its rows (2 bytes each), from the glyph's
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,PN_AT0			; DE: its row's first byte, B: 1 a character row's end in
	ld b,1				; it (row 0's), 2 none
	cp 20
	jr c,1F
	sub 20
	ld de,PN_AT1
	inc b
	cp 20
	jr c,1F
	sub 20
	ld de,PN_AT2
1:	ld c,a				; its byte (from the river's): c + c / 2; odd: the half
	srl a
	push af
	add a,c
	add a,e
	ld e,a
	ifndef PN_RING_8000
	BANK PL_BANK			; (the characters; B, C lost: B again)
	ld b,1
	ld a,d
	cp high PN_AT0
	jr z,2F
	inc b
2:
	endif
	pop af
	jp c,.odd
	push bc
	ld bc,pn_wfont
	add hl,bc
	pop bc
	dup 4
	CP_EVEN
	inc d
	edup
	djnz 3F				; (rows 1, 2: none)
	PN_CROSS
3:	dup 3
	CP_EVEN
	inc d
	edup
	CP_EVEN
	ifndef PN_RING_8000
	BANK GAME_BANK
	endif
	ret
.odd	push bc
	ld bc,pn_wofont
	add hl,bc
	pop bc
	dup 4
	CP_ODD
	inc d
	edup
	djnz 3F
	PN_CROSS
3:	dup 3
	CP_ODD
	inc d
	edup
	CP_ODD
	ifndef PN_RING_8000
	BANK GAME_BANK
	endif
	ret
	assert (low pn_wfont & 15) == 0 && (low pn_wofont & 15) == 0
	ifdef PN_TWO_SCREENS
pn_masks:	db 1, 2, 4, 8, 16, 32, 64, 128	; (PN_MARK's: bit n's)
	assert high pn_masks == high (pn_masks + 7)
	endif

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
2:	ld a,c				; DE: its first row's byte
	rrca
	rrca
	rrca
	and 31
	add a,low PN_ATN
	ld e,a
	ld d,high PN_ATN
	ld (pn_uaddr),de
	PN_ANY
	ld b,h				; B, C: its dots
	ld c,l
	ld hl,pn_under
	ld ixl,3			; (its rows: 3, the character row's end, 7)
.row	NP_ROW
	inc d
	dec ixl
	jr nz,.row
	PN_CROSS
	ld ixl,7
.row2	NP_ROW
	inc d
	dec ixl
	jr nz,.row2
	ret
	assert high pn_under == high (pn_under + 19)
; The needle off: the bytes it was over back
	ifdef PN_RING_8000
pc_noff:
	else
needle_off:
	endif
	ld de,(pn_uaddr)
	PN_ANY
	ld hl,pn_under
	ld b,3				; (its rows: 3, the character row's end, 7)
.row	NO_ROW
	inc d
	djnz .row
	PN_CROSS
	ld b,7
.row2	NO_ROW
	inc d
	djnz .row2
	ret

	ifdef PN_RING_8000		; (the 128K's in the late code: river_raid.asm's lt_image)
	include "panel_reblink.asm"
	endif
	ifdef PN_48K
	include "panel_reblink.asm"
	endif
