; The panel under the river: river_raid/port/src/status_bar.cpp (drawStatusBar, PAL's layout)
; in black and white, its 3 rows of 20 characters (PANEL: the score, the fuel gauge, the lives,
; the bridge) and the fuel's needle, in rows 160-191 of screen A (the C++ port's rows less
; 22: the scrolling line and the logo, below, left out). Not stretched as the river: a dot a
; colour clock, the screen's dot the clock (character c at dot 48 + 8 c: the screen's byte
; 6 + c). Drawn when the game changes them (panel_put's list, pf_dirty): into screen A (the
; game's frame, bank 0 in: char_put in bank 2 puts PL_BANK in, the glyphs made wide there,
; render_init.asm's pn_widen).

PN_ROW0		equ 164			; the panel's rows' first screen rows (C++ 186, 198, 206)
PN_ROW1		equ 176
PN_ROW2		equ 184
PN_NEEDLE	equ 181			; the needle's first of 10 (C++ 203)
PN_DOT0		equ 48			; the first character's dot (its clock: the panel's dot a clock)
PN_STEP		equ 10			; all of them changed: so many a frame

; ------------------------------------------------------------------------------------------
; The game's part (bank 0)

; At the start: the panel's character set as the game builds it at $0800 (A0FB-A143: the OS
; font's $E000 and $E100 from byte 8, the cartridge's symbols and labels over them); all of
; the panel to be drawn
pn_init:
	ld hl,pn_font
	ld de,pn_font + 1
	ld bc,511
	ld (hl),0
	ldir
	ld hl,font_e000 + 8
	ld de,pn_font + 8
	ld bc,248
	ldir
	ld hl,font_e100 + 8
	ld de,pn_font + $108
	ld bc,248
	ldir
	ld hl,ROM_PANEL_SYMBOLS
	ld de,pn_font + $18
	ld bc,$70
	ldir
	ld hl,ROM_PLAYER_LABELS
	ld de,pn_font + $D0
	ld bc,$18
	ldir
	xor a				; all of them (pn_frame)
	ld (pn_rest),a
	ld a,$FF
	ld (pn_needle),a
	ld (pn_blink),a
	ret

; After each of the game's frames: the characters it changed, those of the colour blinking
; (panel_colours: black and white, not seen while off), the needle (fuel / 8 + $5C, B527)
; where it is now
pn_frame:
	call panel_colours		; the colour blinking changed: its characters again
	ld a,d				; (panel_reblink.asm)
	call pn_reblink
	ld a,(pn_rest)			; all of them: PN_STEP a frame (from pn_rest)
	cp 60
	jr nc,.dirty
	ld a,(pn_needle)		; (the needle off first: the bytes kept under it, its
	cp $FF				; characters' then)
	call nz,needle_off
	ld a,$FF
	ld (pn_needle),a
	ld a,(pn_rest)
	ld e,a
	ld b,PN_STEP
1:	push de
	push bc
	ld a,e
	call pn_char
	pop bc
	pop de
	inc e
	ld a,e
	cp 60
	jr z,2F
	djnz 1B
2:	ld (pn_rest),a
	ld a,$FF			; (the needle again: it may be under them)
	ld (pn_needle),a
.dirty	ld a,(pf_dirty_n)
	or a
	jr z,.needle
	cp 60
	jr c,.list
	xor a				; all: from the next frame on
	ld (pn_rest),a
	ld (pf_dirty_n),a
	jr .needle
.list	ld b,a				; (none under the needle: the gauge's, drawn with all of
					; them only, the needle again then)
	ld de,pf_dirty
1:	ld a,(de)
	inc de
	push de
	push bc
	call pn_char
	pop bc
	pop de
	djnz 1B
.drawn	xor a
	ld (pf_dirty_n),a
.needle	ld a,(FUEL)
	rrca
	rrca
	rrca
	and $1F
	add a,$5C
	ld hl,pn_needle
	cp (hl)
	ret z
	ld c,(hl)
	ld (hl),a
	ld a,c				; the old one off: the bytes it was over back
	cp $FF
	call nz,needle_off		; (bank 2)
	ld a,(pn_needle)
	jp needle_put			; (bank 2)

	ifndef PN_GLYPH_BANK0		; (the 128K's in the late code: river_raid.asm's lt_image,
	include "panel_colours.asm"	; panel_reblink.asm with it; the others' in panel_put.asm)
	endif

; Panel position A's character into screen A (char_put: its code L, its colour blinking off
; none)
pn_char:
	ld l,a
	ld h,high PANEL
	ld l,(hl)
	ifdef PN_GLYPH_BANK0		; (the 128K's here: cfg.inc)
	ld c,a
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
	jp char_put			; (bank 2)

; At the start: per byte of a decoration's 4 clocks (2 bits each, the first bits 7-6: 0
; black, 1 the bank, 2 the edge, 3 the water), their 6 dots (2, 1, 2, 1: the line's clocks
; from an even one) from bit 7: the black ones (pd_black), the bank's (pd_bank), the edge's
; (pd_edge); the rest of the 6 the water's (render_line puts the line's patterns there)
pd_init:
	ld hl,pd_black
.byte	ld c,l
	ld de,0				; D: the black, E: the bank, IXL: the edge
	ld ixl,e
	ld b,4
.dot	ld a,c
	rlca
	rlca
	ld c,a
	and 3
	push bc
	ld c,a				; C: its value, B: its dots (2, 1, 2, 1)
	ld a,b
	and 1
	xor 1
	inc a
	ld b,a
.px	sla d
	sla e
	ld a,ixl
	add a,a
	ld ixl,a
	ifdef PN_48K			; (the 48K's: D its value's bit 1 (the edge, the water), E its
	ld a,c				; bit 0 (the bank, the water): pd_put's; no pd_edge)
	rra
	jr nc,1F
	set 0,e
1:	rra
	jr nc,.n
	set 0,d
	else
	ld a,c
	or a
	jr nz,1F
	set 0,d
	jr .n
1:	dec a
	jr nz,1F
	set 0,e
	jr .n
1:	dec a
	jr nz,.n
	inc ixl
	endif
.n	djnz .px
	pop bc
	djnz .dot
	ld a,ixl			; (6 dots: to bits 7-2)
	add a,a
	add a,a
	sla d
	sla d
	sla e
	sla e
	ld (hl),d
	inc h
	ld (hl),e
	ifdef PN_48K
	dec h
	else
	inc h
	ld (hl),a
	dec h
	dec h
	endif
	inc l
	jr nz,.byte
	ret
