; The panel below the river and the scrolling line on TS-Conf: river_raid/port/src/
; status_bar.cpp (drawStatusBar, PAL's layout: the board's frame is 50 Hz), as the Next's
; tilemap shows them (panel_init.asm, sprites.asm: panel_frame). Screen rows 184-239 (the C++
; port's 180-235, 4 rows lower as the river is):
; - the characters (the panel's 3 rows, the scrolling line): tile layer 1, each an 8x8
;   character as two tiles (an Atari pixel is 2 dots), drawn once at the start; the game
;   writes only the map, as the Atari's character mode: a code each, its colour bits (7-6)
;   the tiles' palette (CRAM groups 4-7: PALSEL's T1PAL 1), the panel's dots 1 (its colours
;   PF0-PF3), the scrolling line's 2 (group 4's);
; - its Y offset never changes (T1YOFFS 6: the second and third rows on tiles, at map rows
;   26 and 27); the first row (4 dots lower in its tiles) and the scrolling line (1 lower)
;   have tiles drawn that much lower, two rows of them each (map rows 24-25, 29-30); its X:
;   8 for the panel (river_regs), the scrolling line's from its row (the frame INT, EV_T1X);
; - under them tile layer 0: the panel's grey (CRAM $3F) on rows 185-223, black ($3E) on the
;   others; it hides the river's sprites (S0) there;
; - the fuel gauge's needle and the rainbow logo: sprites between them (S1).
; The scrolling line is a ring of 32 characters across the map's 512 dots, shown from its X:
; a character is written when it comes in.

PANEL_ROW	equ RIVER_TOP + RIVER_LINES	; the panel's first row (184)
SCROLL_ROW	equ 227			; the scrolling line's (C++ 223)
NEEDLE_ROW	equ $CC + 7 - 8 + 4	; the needle's first row (C++ $CB)
LOGO_ROW	equ 227			; the logo's
NEEDLE_PAL	equ 11			; CRAM groups: the needle (1),
LOGO_PAL	equ 12			; the logo's rows (1-7),
CHARS_PAL	equ 4			; the characters' (4-7: T1PAL 1)
T1_Y		equ 6			; T1YOFFS: screen row r is the map's line r + 6
T1_PANEL_X	equ 8			; T1XOFFS for the panel: a row from 8 dots left of the screen
; the map's rows (layer 1) and the tiles there (TGFX_PAGE.., 64 a tile row): each set the
; 64 characters' halves, 2 x code + half
MAP_ROW0	equ 24			; the first row's top tiles (then its bottom ones),
MAP_ROW1	equ 26			; the second row's (the third's a row below),
MAP_SCROLL	equ 29			; the scrolling line's top tiles (then its bottom ones)
	assert PANEL_ROW + 6 + T1_Y == 8 * MAP_ROW0 + 4
	assert PANEL_ROW + 18 + T1_Y == 8 * MAP_ROW1
	assert SCROLL_ROW + T1_Y == 8 * MAP_SCROLL + 1
TILES_ROW1	equ 128			; the panel's on tiles
TILES_ROW0	equ 256			; the panel's 4 dots lower: the top halves (then 384: the
					; bottom ones)
TILES_SCROLL	equ 512			; the scrolling line's 1 dot lower (then 640)

; At the start: the two character sets into the Atari's RAM where the game builds them at
; power-on (A0FB-A143): the scrolling line's at $0600, the panel's at $0800
panel_init:
	ld hl,$0600			; A0FB: RAM $0600-$09FF from the OS font and the cartridge
	ld de,$0601
	ld bc,$03FF
	ld (hl),0
	ldir
	ld hl,font_e000 + 8		; (the copy starts at byte 8: character 0 stays blank)
	ld de,$0808
	ld bc,248
	ldir
	ld hl,font_e100 + 8
	ld de,$0908
	ld bc,248
	ldir
	ld hl,font_e100 + 8
	ld de,$0608
	ld bc,248
	ldir
	ld hl,font_e300 + 8
	ld de,$0708
	ld bc,248
	ldir
	ld hl,ROM_LOGO_LETTERING
	ld de,$06C0
	ld bc,$40
	ldir
	ld hl,ROM_PANEL_SYMBOLS
	ld de,$0818
	ld bc,$70
	ldir
	ld hl,ROM_PLAYER_LABELS
	ld de,$08D0
	ld bc,$18
	ldir
	ld hl,ROM_YEAR_DIGITS
	ld de,$07D0
	ld bc,$30
	ldir
	ld hl,.colours			; the colours: the characters' (groups 4-7 colour 1, the
	ld b,CHARS_PAL			; scrolling line's group 4 colour 2), the needle's, the
.pc	push bc				; logo's rows (from $B48D, the bottom one first), the tiles'
	ld e,(hl)			; black and grey
	inc hl
	ld a,b
	ld b,1
	call cram_set
	pop bc
	inc b
	ld a,b
	cp CHARS_PAL + 4
	jr c,.pc
	ld a,CHARS_PAL
	ld b,2
	ld e,(hl)
	call cram_set
	ld a,NEEDLE_PAL
	ld b,1
	ld e,$1E
	call cram_set
	ld hl,ROM_LOGO_COLOURS + 6
	ld b,1
.lc	ld e,(hl)
	dec hl
	ld a,LOGO_PAL
	call cram_set
	inc b
	ld a,b
	cp 8
	jr c,.lc
	ld a,3				; (palette 3's colours 14 and 15: the river's palettes use
	ld b,14				; 0-3)
	ld e,$00
	call cram_set
	ld a,3
	ld b,15
	ld e,$06
	call cram_set
	; the tiles (TILES_*): the panel's (dots 1) on tiles, 4 dots lower (the top tiles: the
	; glyph's rows 0-3 in their lines 4-7; the bottom ones: 4-7 in 0-3); the scrolling line's
	; (dots 2) 1 dot lower (rows 0-6 in lines 1-7; row 7 in line 0)
	ld de,$0800 | (TILES_ROW1 / 64) % 8
	ld bc,$1100
	ld a,TGFX_PAGE + TILES_ROW1 / 512
	call pt_set
	ld de,$0800 | (TILES_ROW0 / 64) % 8
	ld bc,$1100 | low -4
	ld a,TGFX_PAGE + TILES_ROW0 / 512
	call pt_set
	ld de,$0800 | (TILES_ROW0 / 64 + 2) % 8
	ld bc,$1104
	ld a,TGFX_PAGE + (TILES_ROW0 + 128) / 512
	call pt_set
	ld de,$0600 | (TILES_SCROLL / 64) % 8
	ld bc,$2200 | low -1
	ld a,TGFX_PAGE + TILES_SCROLL / 512
	call pt_set
	ld de,$0600 | (TILES_SCROLL / 64 + 2) % 8
	ld bc,$2207
	ld a,TGFX_PAGE + (TILES_SCROLL + 128) / 512
	call pt_set
	ld bc,PAGE1
	ld a,WORK_PAGE
	out (c),a
	ld a,$FF			; the scrolling line: all of it written at the first frame
	ld (pf_ring),a
	ld a,60				; and the panel
	ld (pf_dirty_n),a
	ret
.colours	db $1E,$8E,$1E,$00,$0C

; 128 tiles (the 64 characters of the set at D x 256, each its left and right halves: tile
; 2 x code + half) into TGFX page A (at $4000) from its tile row E (even): line l of a tile
; the glyph's row l + C (none outside 0-7), its set dots of value B (a byte of two)
pt_set:
	push bc
	ld bc,PAGE1
	out (c),a
	pop bc
	ld a,b
	ld (pt_dot),a
	ld a,c
	ld (pt_k),a
	ld a,e				; E: the tile row's first line's high byte
	add a,a
	add a,a
	add a,a
	add a,$40
	ld e,a
	ld c,0				; C: the tile n
.tile	ld a,c				; its first line: 8 x (n / 64) lines on, 4 bytes x (n mod 64)
	and $3F
	add a,a
	add a,a
	ld l,a
	ld a,c
	and $40
	rrca
	rrca
	rrca
	add a,e
	ld h,a
	ld b,0				; B: its line l
.line	ld a,(pt_k)			; the glyph's row: l + k
	add a,b
	cp 8
	jr nc,.empty
	push hl
	push de
	ld e,a
	ld a,c				; at D x 256 + 8 x (n / 2) + the row
	and $FE
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	ld a,l
	or e
	ld l,a
	ld a,h
	add a,d
	ld h,a
	ld a,(hl)
	pop de
	pop hl
	bit 0,c				; the left half: bits 7-4
	jr nz,.dots
	rrca
	rrca
	rrca
	rrca
	jr .dots
.empty	xor a
.dots	push hl				; bits 3-0: a byte of two dots each, of (pt_dot) or 0
	push bc
	ld c,a
	ld b,4
.dot	xor a
	bit 3,c
	jr z,1F
	ld a,(pt_dot)
1:	ld (hl),a
	inc l
	sla c
	djnz .dot
	pop bc
	pop hl
	inc h				; the next line: 256 bytes on
	inc b
	ld a,b
	cp 8
	jr nz,.line
	inc c
	bit 7,c
	jr z,.tile
	ret

; ------------------------------------------------------------------------------------------
; The panel and the scrolling line of the frame (drawStatusBar), as the frame leaves them.
; panel_frame (apply, before the INT's events are set): the scrolling line's X (pf_gx, for
; the frame INT), the needle's and the logo's sprites (spr_s1); panel_draw (after apply): the
; map's characters panel_put listed, those of the scrolling line that came in.
panel_draw:
	ld bc,PAGE1			; the map
	ld a,TMAP_PAGE
	out (c),a
	ld a,(pf_dirty_n)		; the panel: 3 rows of 20 characters
	or a
	jr z,.scroll
	cp 60
	jr c,.list
	ld b,60				; all
	ld e,0
.all	push de
	push bc
	ld a,e
	call panel_frame.char
	pop bc
	pop de
	inc e
	djnz .all
	jr .panel_end
.list	ld b,a
	ld de,pf_dirty
.l	ld a,(de)
	inc de
	push de
	push bc
	call panel_frame.char
	pop bc
	pop de
	djnz .l
.panel_end
	xor a
	ld (pf_dirty_n),a
.scroll	; the scrolling line: character t (from $B800 + t) at the ring's column t mod 32; the 25
	; shown from TEXT_LO on there (one more when TEXT_LO went on by one; all of them when it
	; jumped); X: 16 TEXT_LO + 38 - 2 FINE_SCROLL
	ld a,(TEXT_LO)
	ld hl,pf_ring
	ld c,a
	sub (hl)
	jr z,.x
	ld (hl),c
	dec a
	jr nz,.ring
	ld a,c				; one: TEXT_LO + 24
	add a,24
	ld l,a
	ld a,0
	adc a,0
	ld h,a
	call panel_frame.text
	jr .x
.ring	ld l,c				; all 25
	ld h,0
	ld b,25
.rr	push bc
	push hl
	call panel_frame.text
	pop hl
	pop bc
	inc hl
	djnz .rr
.x	ld bc,PAGE1
	ld a,WORK_PAGE
	out (c),a
	ret

panel_frame:
	ld a,(TEXT_LO)
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld a,(FINE_SCROLL)
	add a,a
	neg
	add a,38
	ld e,a
	ld d,0
	add hl,de
	ld a,h
	and 1
	ld h,a
	ld (pf_gx),hl
	; the needle: missile 1 at fuel / 8 + $5C (B527)
	ld ix,spr_s1
	ld a,(FUEL)
	rrca
	rrca
	rrca
	and $1F
	add a,$5C
	ld e,a
	ld d,NEEDLE_ROW
	ld a,NEEDLE_PAL << 4
	ld (pf_pal),a
	ld a,(pp_needle)
	ld bc,high pic_tn16_lo << 8 | $02	; (16 dots)
	call .spr
	ld a,LOGO_PAL << 4
	ld (pf_pal),a
	; the logo: player 3 at quadruple width (data $FC) at LOGO_X, player 2 (data $FF) from
	; $15 clocks right of it, a clock further left each row (B72A)
	ld a,(logo_shown)
	ld e,a
	ld d,LOGO_ROW
	ld a,(pp_logo3)
	ld bc,high pic_tn64_lo << 8 | $0E	; (its 64-dot picture)
	call .spr
	ld a,(logo_shown)
	add a,$15 - 6
	ld e,a
	ld d,LOGO_ROW
	ld a,(pp_logo2)
	ld bc,high pic_tn16_lo << 8 | $06	; (32 dots from its first)
	call .spr
	ret

; S1's sprite at IX: picture A (its first tile from the tables at B x 256: pic_tn16_lo or
; pic_tn64_lo), screen row D, position E (X = 2 x (E - 52), 9 bits), XS C (bits 3-1: 16 dots
; 2, 32: 6, 64: 14), palette pf_pal
.spr	push af
	ld (ix + 0),d			; Y
	ld l,a				; ACT, its rows (YS)
	ld h,high pic_h
	ld a,(hl)
	or $20
	ld (ix + 1),a
	ld a,e
	sub 32 + WINDOW_FIRST
	ld l,a
	sbc a,a
	ld h,a
	add hl,hl
	ld (ix + 2),l
	ld a,h
	and 1
	or c
	ld (ix + 3),a
	pop af
	ld c,a
	ld a,(bc)
	ld (ix + 4),a
	inc b
	ld a,(bc)
	ld e,a
	ld a,(pf_pal)
	or e
	ld (ix + 5),a
	ld de,SPR_SIZE
	add ix,de
	ret

; panel position A: its character's two tiles in the map's row (two rows of them for the
; first row), 2 entries a character from the map's layer 1 (byte 128); the colour bits as
; the palette (the entries' bits 13-12)
.char	ld l,a
	ld h,high PANEL
	ld c,(hl)			; the character
	ld b,$40 + MAP_ROW0		; its row
	cp 20
	jr c,2F
	ld b,$40 + MAP_ROW1
	sub 20
	cp 20
	jr c,2F
	inc b
	sub 20
2:	add a,a
	add a,a
	add a,128
	ld l,a
	ld h,b
	ld a,c
	rrca
	rrca
	and $30
	ld e,a				; the entries' high byte
	ld a,c
	add a,a
	and $7E
	ld d,a				; 2 x code (bits 5-0)
	ld a,h
	cp $40 + MAP_ROW0
	jr z,.two
	ld a,d				; tiles TILES_ROW1 + 2 x code, + 1
	or low TILES_ROW1
	assert TILES_ROW1 == 128
	jr .pair
.two	inc e				; tiles 256 + 2 x code, + 1, and 128 more a row below
	assert TILES_ROW0 == 256 && TILES_SCROLL == 512
.rows	ld a,d
	push hl
	call .pair
	pop hl
	inc h
	ld a,d
	or $80
; two entries at HL: tile A then A + 1, their high byte E
.pair	ld (hl),a
	inc l
	ld (hl),e
	inc l
	inc a
	ld (hl),a
	inc l
	ld (hl),e
	ret

; character t = HL of the scrolling line ($B800 + t) at the ring's column t mod 32: its tiles
; TILES_SCROLL + 2 x code, + 1, and 128 more a row below
.text	ld de,ROM_SCROLL_TEXT
	add hl,de
	ld a,(hl)
	or a
	sbc hl,de
	add a,a
	and $7E
	ld d,a
	ld a,l
	and 31
	add a,a
	add a,a
	add a,128
	ld l,a
	ld h,$40 + MAP_SCROLL
	ld e,TILES_SCROLL >> 8
	jr .rows
