; The panel under the river: river_raid/port/src/status_bar.cpp (drawStatusBar, PAL's layout)
; in black and white, its 3 rows of 20 characters (PANEL: the score, the fuel gauge, the lives,
; the bridge) and the fuel's needle, in rows 160-191 of both screens (the C++ port's rows less
; 22: the scrolling line and the logo, below, left out). Not stretched as the river: a dot a
; colour clock, the screen's dot the clock (character c at dot 48 + 8 c: the screen's byte
; 6 + c). Drawn when the game changes them (panel_put's list, pf_dirty): into both screens at
; once (the game's frame, bank 0 in: the glyph from pn_font, char_put in bank 2 pages bank 7
; in for screen B).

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
	ret

; After each of the game's frames: the characters it changed, the needle (fuel / 8 + $5C,
; B527) where it is now
pn_frame:
	ld a,(pn_rest)			; all of them: PN_STEP a frame (from pn_rest)
	cp 60
	jr nc,.dirty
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
.list	ld b,a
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
	ld a,$FF			; (the needle again: it may be under them)
	ld (pn_needle),a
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
	ld a,c				; the old one off: its characters again
	cp $FF
	call nz,.under
	ld a,(pn_needle)
	jp needle_put			; (bank 2)
; the characters of rows 1 and 2 under the needle at clock A (its 2 dots)
.under	sub PN_DOT0
	push af
	call .two
	pop af
	ld c,a				; (its second dot in the next character)
	and 7
	cp 7
	ret nz
	ld a,c
	inc a
.two	rrca
	rrca
	rrca
	and 31
	push af
	add a,20
	call pn_char
	pop af
	add a,40
	; (falls through)
; Panel position A's character into both screens (its glyph into pn_glyph)
pn_char:
	push af
	ld l,a
	ld h,high PANEL
	ld a,(hl)
	and $3F
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,pn_font
	add hl,de
	ld de,pn_glyph
	ld bc,8
	ldir
	pop af
	jp char_put			; (bank 2)

; ------------------------------------------------------------------------------------------
; A decoration on the bank (river_gen's dl_deco: its row on the line being made, D its byte,
; DECO_WIDTH bytes from DECO_BITMAP, 2 bits a dot: 0 black, 1 the bank, 2 the edge, 3 the
; water) for render_line, which puts it into the line's picture. HL, D kept
pn_deco:
	ld (pd_width),a
	ld a,d
	ld (pd_byte),a
	push hl
	ld hl,(DECO_BITMAP)
	ld (pd_bitmap),hl
	pop hl
	ld a,1
	ld (pd_on),a
	ret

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
	inc h
	ld (hl),a
	dec h
	dec h
	inc l
	jr nz,.byte
	ret
