; The players and missiles of the river on the Next: river_raid/port/src/display.cpp
; (Game::drawRiver). On the Atari each player is one byte per scanline at one position; the
; Next's sprites are 16x16 (an Atari pixel is 2 sprite pixels, so a byte is 16; double and
; quadruple width are the sprite's scale).
; sprite_list always the same sprites, each its own (a hidden one: not visible, its 5 bytes
; kept), uploaded whole by apply:
; - The decorations on the banks (the playfield's: river_gen's dl_deco), under the rest: 6
;   each (spr_deco: an anchor and 5 relative to it), their patterns made once (deco_pics);
;   each frame the anchor's Y (deco_frame).
; - The objects (player 3): two per slot (spr_obj), the picture by kind, type and mirroring
;   (obj_pic: obj_pics made them all, 4-bit, its rows in their colours), put in by the
;   display (display_objs.asm: ds_obj).
; - The others (one colour each): a pattern per frame of the plane, the tank and the shell,
;   the bullet and the helicopter's missile (pl_pics), a sprite each (spr_pl).
; The bank's colour goes with the line (render.asm: line_bank), in Layer 2's palette.
;
; Palette entries (4-bit patterns: offset * 16 + 1): the shell and the helicopter missile 17,
; the tank 33, the plane and its bullet 49; Layer 2: 0 black, 1 and 4-10 the bank's colours
; (bank_init), 2 the bank edge, 3 the water.
; Patterns (4-bit): the players' below 24, the objects' from 24 (obj_pics), the decorations'
; after them (deco_pics), 124-127 the needle and the logo.

OBP_FIRST	equ 24			; the objects' patterns (4-bit, obj_pics); the players' below
OBJ_BANK_A	equ 14			; the objects' sprite palette banks (obj_pics)
OBJ_BANK_B	equ 15
DECO_BANK	equ 7			; the decorations' (deco_pics: 1 black, 2 the edge, 3 the water)
OBJ_ENTRIES	equ 64			; obj_lookup's entries at most
COPPER_WAIT_H	equ 40			; where in the line before a river line the Copper changes colours
CP_COLOURS	equ 11			; Layer 2's entries the panel's rows make black, grey, and back
SHELL_OFFSET	equ 1
TANK_OFFSET	equ 2
PLANE_OFFSET	equ 3

; deco_frame's decoration K (C: the frame's scroll)
	macro DECO_Y k
	ld a,(spr_deco + 30 * k + 3)	; shown
	rla
	jr nc,.n
	ld a,(deco_row + k)
	sub c
	cp RIVER_TOP + RIVER_LINES
	jr nc,.g
	ld (spr_deco + 30 * k + 1),a
	add a,16
	cp RIVER_TOP + RIVER_LINES
	jr c,.n
	ld a,$40			; (sprites 3-5: not visible)
	ld (spr_deco + 30 * k + 18),a
	ld (spr_deco + 30 * k + 23),a
	ld (spr_deco + 30 * k + 28),a
	jr .n
.g	ld a,$40			; (the anchor not visible: none of them)
	ld (spr_deco + 30 * k + 3),a
.n
	endm

build_sprites:
	ld a,(busy)			; a reset's frames: player-missile memory as the last
	or a				; prepare left it (none runs meanwhile): the same sprites
	jp nz,build_copper
	call deco_frame
	ld hl,spr_pl + 3		; the players: none shown, then those that are
	ld de,5
	ld b,5
1:	ld (hl),$40			; (not visible, the 5th byte kept)
	add hl,de
	djnz 1B
	; in the order drawRiver draws them, the last on top (the objects' first: ds_obj)
	ld a,(PLANE_FRAME)		; the plane: its frame (pl_pics, 0-9) at $AA
	ld hl,pl_plane
	call pl_pattern
	ld b,a
	ld d,$AA
	ld a,(PLANE_X)
	ld e,a
	ld c,PLANE_OFFSET
	ld a,b
	ld hl,spr_pl
	call pl_sprite
	ld a,(BULLET_Y)			; its bullet: 8 rows from bulletY (none at 1; not above $1C)
	dec a
	jr z,1F
	cp $1B
	jr nc,2F
	ld a,$1B
2:	inc a
	ld d,a
	ld a,(PLANE_X)
	add a,4
	ld e,a
	ld c,PLANE_OFFSET
	ld a,(pl_bullet)
	ld hl,spr_pl + 5
	call pl_sprite
1:	ld a,(TANK_KIND)		; the tank: its kind's frame (0-7; bit 7 destroyed) at tankY
	and $7F
	cp 8
	jr nc,1F
	ld hl,pl_tank
	call pl_pattern
	ld b,a
	ld a,(TANK_Y)
	ld d,a
	ld a,(TANK_X)
	ld e,a
	ld c,TANK_OFFSET
	ld a,b
	ld hl,spr_pl + 10
	call pl_sprite
1:	ld a,(MISSILE_Y)		; the helicopter's missile: its row (from $1C), while it has
	cp $1C				; a position
	jr c,1F
	ld d,a
	ld a,(MISSILE_X)
	or a
	jr z,1F
	ld e,a
	ld c,SHELL_OFFSET
	ld a,(pl_missile)
	ld hl,spr_pl + 15
	call pl_sprite
1:	ld a,(SHELL_FRAME)		; the shell: its frame (0-6) at shellY
	cp 7
	jr nc,1F
	ld hl,pl_shell
	call pl_pattern
	ld b,a
	ld a,(SHELL_Y)
	ld d,a
	ld a,(SHELL_X)
	ld e,a
	ld c,SHELL_OFFSET
	ld a,b
	ld hl,spr_pl + 20
	call pl_sprite
1:	jp build_copper

; ------------------------------------------------------------------------------------------
; The decorations: DECO_MAX at once, each its own 6 sprites (spr_deco), taken in turn: an
; anchor (its top left: X, Y, shown or not) and 5 relative to it (32 dots across, 16 rows
; down; those of its patterns deco_pic has not: hidden); deco_row its top row in Layer 2, the
; anchor's Y each frame that less the frame's scroll

; A decoration's first row on this line at byte D (dl_deco; push_line moves the scroll after
; it: the line's row is scroll - 1 + RIVER_TOP): the next one's sprites (HL, BC kept)
deco_add:
	push hl
	push bc
	xor a
	ld (deco_new),a
	ld a,(deco_next)		; E: which
	ld e,a
	inc a
	cp DECO_MAX
	jr c,1F
	xor a
1:	ld (deco_next),a
	ld a,(DECO_WIDTH)		; BC: its patterns (deco_pic + 6 x width)
	ld c,a
	add a,a
	add a,c
	add a,a
	add a,low deco_pic
	ld c,a
	ld a,high deco_pic
	adc a,0
	ld b,a
	ld hl,ROM_DECO_ROWS		; its top row: the line's - (rows - 1)
	ld a,(DECO_WIDTH)
	add a,l
	ld l,a
	jr nc,2F
	inc h
2:	ld a,(scroll)
	add a,RIVER_TOP
	sub (hl)
	ld hl,deco_row
	push af
	ld a,l
	add a,e
	ld l,a
	pop af
	ld (hl),a
	ld a,e				; HL: its sprites (spr_deco + 30 E: 32 E - 2 E)
	add a,a
	ld l,a
	add a,a
	add a,a
	add a,a
	add a,a
	sub l
	add a,low spr_deco
	ld l,a
	ld h,high spr_deco
	push hl
	ld l,d				; DE: X = 8 x its byte - 2 x WINDOW_FIRST (9 bits)
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,-2 * WINDOW_FIRST
	add hl,de
	ex de,hl
	pop hl
	ld (hl),e			; the anchor: X
	inc l
	inc l				; (Y: deco_frame)
	ld a,d				; the bank, X's bit 8
	and 1
	or DECO_BANK << 4
	ld (hl),a
	inc l
	ld a,(bc)			; visible, 5 bytes, pattern / 2
	ld d,a
	srl a
	or $C0
	ld (hl),a
	inc l
	ld a,d				; 4 bits, the half (N6), a composite's anchor, double width
	rrca
	rrca
	and $40
	or $80 | %00001000
	ld (hl),a
	inc l
	ld de,32			; the others: D the row's Y, E X (relative)
.r	inc c
	ld a,e
	ld (hl),a			; X, Y
	inc l
	ld (hl),d
	inc l
	ld (hl),DECO_BANK << 4		; (the palette, no mirroring)
	inc l
	ld a,(bc)			; visible, 5 bytes, pattern / 2 (none: hidden)
	cp $FF
	jr z,3F
	push af
	srl a
	or $C0
	ld (hl),a
	inc l
	pop af				; relative, the half (N6), double width
	rrca
	rrca
	rrca
	and $20
	or $40 | %00001000
	jr 4F
3:	ld (hl),$40
	inc l
	ld a,$40
4:	ld (hl),a
	inc l
	ld a,e				; the next: 32 dots on, or the row below
	add a,32
	ld e,a
	cp 96
	jr c,.r
	ld e,0
	ld a,d
	add a,16
	ld d,a
	cp 32
	jr c,.r
	call deco_frame			; (its Y)
	pop bc
	pop hl
	ret

; The decorations' Y: the anchor's, its top row less the frame's scroll; one below the river
; gone, its second row below the river hidden (no sprite's lines reach past OBJ_LAST)
deco_frame:
	ld a,(show_scroll)
	ld c,a
	DECO_Y 0
	DECO_Y 1
	DECO_Y 2
	DECO_Y 3
	DECO_Y 4
	DECO_Y 5
	assert DECO_MAX == 6
	ret

; No decoration (the start, a reset's end: gone with the picture)
deco_clear:
	xor a
	ld (deco_new),a
	ld (deco_next),a
	ld hl,spr_deco + 3
	ld de,5
	ld b,6 * DECO_MAX
1:	ld (hl),$40
	add hl,de
	djnz 1B
	ret

; The objects' sprites at the display's start: none shown (ds_obj puts in those drawn)
obj_off:
	ld hl,spr_obj + 3
	ld de,5
	ld b,2 * SLOTS
1:	ld (hl),$40			; (not visible, the 5th byte kept)
	add hl,de
	djnz 1B
	ret

; A = the pattern of frame A in the table at HL
pl_pattern:
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld a,(hl)
	ret

; A player's or a missile's sprite at HL: pattern A (made at the start: pl_pics; $FF none),
; its first row on line D (not below the river), position E, palette offset C, normal width.
; Its attributes: X = 2 * (position - 32 - 20) (9 bits, round the screen: the doubling's
; carry), Y = RIVER_TOP + the line's place in the river
pl_sprite:
	cp $FF
	ret z
	ld b,a
	ld a,d
	cp RIVER_FIRST + RIVER_LINES
	ret nc
	ld a,e				; X
	sub 32 + WINDOW_FIRST
	add a,a
	ld (hl),a
	inc l
	sbc a,a
	and 1
	ld e,a
	ld a,d				; Y
	sub RIVER_FIRST - RIVER_TOP
	ld (hl),a
	inc l
	ld a,c				; palette offset, X bit 8
	add a,a
	add a,a
	add a,a
	add a,a
	or e
	ld (hl),a
	inc l
	ld a,b				; visible, 5 bytes, pattern
	srl a
	or $C0
	ld (hl),a
	inc l
	ld a,b
	and 1
	rrca
	rrca				; N6 at bit 6
	or $80				; 4-bit pattern
	ld (hl),a
	ret

; The tilemap's rows (NTSC): the panel's at 202, 211 and 219 (map rows 20, 22, 23; buffer rows
; 182, 191, 199 of the C++ port, 20 lines higher), the scrolling line's at 231 (map row 26):
; the Copper sets the tilemap's Y scroll for each, and its X scroll for the scrolling line.
; The panel's grey is Layer 2's, lines 201-229: its clip window goes down to there, and the
; Copper makes its 4 colours black on line 200 and the grey on 201 (apply sets them again
; below the scrolling line). Under the sprites, so the needle goes over it and the characters
; over the needle, as PRIOR 4 has it; and only the 320 dots wide, as the Atari's (the
; fallback colour, which it used to be, filled the border too).
copper_panel:				; (one of the two below: tv_setup)
	ds copper_panel_ntsc_end - copper_panel_ntsc
copper_panel_end:
copper_start:				; Layer 2's palette, index 1
	db $43,$90,$40,1
	db 0,0				; (a NOP: the fallback colour is T's, see main_frame)
					; the tilemap: no scroll (its lines the screen's: above
	db $31,0			; the panel and below the scrolling line, rows nothing is in,
					; whenever the Copper starts the frame; copper_panel moves it
					; to the panel's first row from line 200)
	db $2F,0
	db $30,0
copper_start_end:

; At the frame's start (below the river): what build_sprites made goes live.
apply:
	ld a,(show_scroll)
	nextreg $17,a
	ld a,(l2_wait)			; Layer 2 being cleared (from the reset's second frame): its
	or a				; river rows hidden, its clip window from the panel's row
	ld a,0
	jr nz,1F
	ld a,(l2_clear)
	or a
	jr z,1F
	ld a,1
1:	ld hl,l2_hidden
	cp (hl)
	jr z,2F
	ld (hl),a
	or a
	ld a,RIVER_TOP
	jr z,3F
	ld a,RIVER_TOP + RIVER_LINES
3:	nextreg $1C,%00000001
	nextreg $18,0
	nextreg $18,159
	nextreg $18,a
	ld a,(l2_clip_y2)
	nextreg $18,a
2:
	ld bc,$303B			; the sprites' attributes from sprite 0: always the same
	xor a				; ones (sprite_list)
	out (c),a
	ld hl,sprite_list
	ld c,$57
	ld b,0				; (256 bytes, then the rest)
	otir
	ld b,SPRITE_BYTES - 256
	otir
	nextreg $43,$A0			; the colours of the shell, the tank and the plane
	nextreg $40,SHELL_OFFSET * 16 + 1
	ld a,(shell_colour)
	call .colour
	nextreg $41,a
	nextreg $40,TANK_OFFSET * 16 + 1
	ld a,$00			; COLPM1
	call .colour
	nextreg $41,a
	nextreg $40,PLANE_OFFSET * 16 + 1
	ld a,(show_player)		; COLPM2 (B542)
	or a
	ld a,$1E
	jr z,.p
	ld a,$8E
.p	call .colour
	nextreg $41,a
	ld a,(show_bank)		; the bank's entries black while the colours are off (B101)
	or a
	jr z,1F
	ld a,1
1:	ld hl,ap_bank_on
	cp (hl)
	jr z,2F
	ld (hl),a
	ld e,a
	call bank_set
2:	nextreg $43,%10010000		; Layer 2: black (the Copper made it the panel's grey), the
	nextreg $40,0			; edge and the water (red while a bridge flashes; black while
	nextreg $41,0			; the screen is cleared)
	nextreg $40,2
	ld a,(show_edge)
	call .colour
	nextreg $41,a
	ld hl,(copper_bytes)		; and into the Copper's list, where the panel's part
	ld de,copper_list - CP_EDGE_BACK	; restores them
	add hl,de
	ld (hl),a
	push hl
	nextreg $40,3
	ld a,(show_water)
	call .colour
	nextreg $41,a
	pop hl
	inc hl
	inc hl
	ld (hl),a
	nextreg $43,%10100000		; the decorations' edge and water (black while the river's
	ld de,0				; rows are hidden)
	ld a,(l2_hidden)
	or a
	jr nz,5F
	ld a,(show_edge)
	call .colour
	ld d,a
	ld a,(show_water)
	call .colour
	ld e,a
5:	nextreg $40,DECO_BANK * 16 + 2
	ld a,d
	nextreg $41,a
	nextreg $40,DECO_BANK * 16 + 3
	ld a,e
	nextreg $41,a
	nextreg $43,%10010000		; (Layer 2's again)
	call panel_frame
	nextreg $62,0			; the Copper: stopped, the list (when it changed, or only the
	nextreg $61,0			; X scroll: its last MOVE's value), started for each frame
	ld a,(cp_full)
	or a
	jr z,.xs
	xor a
	ld (cp_full),a
	ld bc,$243B
	ld a,$60
	out (c),a
	inc b
	ld hl,copper_list
	ld de,(copper_bytes)
.cop	ld a,(hl)
	out (c),a
	inc hl
	dec de
	ld a,d
	or e
	jr nz,.cop
	jr .cs
.xs	ld de,-CP_EDGE_BACK		; the restored edge and water colours to the X scroll
	ld b,CP_EDGE_BACK - CP_XSCROLL_BACK + 1
	call .cp_send
.cs	nextreg $61,0
	nextreg $62,%11000000
	ld a,(IDLE_TIME)		; A1F5: the screen off after a long time without input
	rla
	ret nc
	nextreg $62,0			; (no Copper: the fallback colour stays black)
	nextreg $4A,0
	nextreg $15,%00010000
	nextreg $6B,%00000010
	ld bc,$123B
	xor a
	out (c),a
	ret
; B bytes of the Copper's list from DE (negative) before its end into its memory
.cp_send
	ld hl,(copper_bytes)
	add hl,de
	ld a,l
	nextreg $61,a
	ld a,h
	and 7
	nextreg $62,a
	ld de,copper_list
	add hl,de
.cps	ld a,(hl)
	nextreg $60,a
	inc hl
	djnz .cps
	ret
.colour
	ld l,a
	ld h,high palette
	ld a,(hl)
	ret

; ------------------------------------------------------------------------------------------
; The panel and the scrolling line of the frame (status_bar.cpp, drawStatusBar), as the
; frame leaves them: the tilemap's rows, tile 256, the needle's and the logo's sprites.
; Called by apply (below the scrolling line).
panel_frame:
	nextreg $52,11
	; the panel: 3 rows of 20 characters, each two tiles (2 x code + half, the colour bits as
	; the palette offset); a row starts 8 dots left of the screen (its first tile is the first
	; character's right half) and ends 8 dots short. Only the positions panel_put listed.
	ld a,(pf_dirty_n)
	or a
	jr z,.panel_done
	cp 60
	jr c,.list
	ld b,60				; all
	ld e,0
.all	ld a,e
	push de
	push bc
	call .char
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
	call .char
	pop bc
	pop de
	djnz .l
.panel_end
	xor a
	ld (pf_dirty_n),a
.panel_done

	; the scrolling line: half character h (the character at $B800 + h / 2, its right half if h
	; is odd) at 8 h - X0, X0 = 16 TEXT_LO + 38 - 2 FINE_SCROLL (the first character 38 - 2 x
	; fine dots left of the screen). The tilemap's row is a ring: half h in column h mod 40, X
	; scroll X0 mod 320; only the halves new since the last frame are written. Column h0 mod 40
	; (h0 = X0 / 8, the left edge's) wraps round to the right edge: its last S = X0 & 7 dots
	; there are cut off by the tilemap's clip window, and a sprite shows half h0 + 40 there.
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
	add hl,de			; X0
	ld a,l
	and 7
	ld (pf_s),a
	push hl
	ld de,320			; X0 mod 320: the X scroll into the Copper's list
.mod	or a
	sbc hl,de
	jr nc,.mod
	add hl,de
	ld b,h
	ld c,l
	ld hl,(copper_bytes)
	ld de,copper_list - CP_XSCROLL_BACK
	add hl,de
	ld (hl),c
	dec hl
	dec hl
	ld (hl),b
	pop hl
	srl h				; h0
	rr l
	srl h
	rr l
	srl h
	rr l
	ld (pf_h0),hl
	ld de,(pf_ring_lo)		; the ring has halves pf_ring_lo to + 39: those from there + 40
	or a				; to h0 + 39 written (all 40 if that is not 1-39 of them)
	sbc hl,de
	jr z,.ring_ok
	ld a,h
	or a
	jr nz,.full
	ld a,l
	cp 40
	jr nc,.full
	ld b,a
	ld hl,40
	add hl,de
	jr .write
.full	ld hl,(pf_h0)
	ld b,40
.write	call .ring_write
	ld hl,(pf_h0)
	ld (pf_ring_lo),hl
.ring_ok
	ld hl,(pf_h0)			; the sprite's half: h0 + 40, its pattern written when it changes
	ld de,40
	add hl,de
	ld de,(pf_spr_h)
	or a
	sbc hl,de
	add hl,de
	call nz,.spr_pattern
	ld a,(pf_s)			; the clip window: S dots off the right
	rrca
	neg
	add a,159
	nextreg $1C,%00001000
	nextreg $1B,0
	nextreg $1B,a
	nextreg $1B,PANEL_FIRST_LINE
	ld a,(pf_clip_y2)
	nextreg $1B,a

	; the needle: missile 1 at fuel / 8 + $5C (B527), rows $CC-$D5
	ld bc,$303B
	ld a,64
	out (c),a
	ld c,$57
	ld a,(FUEL)
	rrca
	rrca
	and $3E
	add a,2 * ($5C - 32 - WINDOW_FIRST)
	out (c),a			; X
	ld a,(tv_pal)			; (rows $D3-$DC on PAL)
	or a
	ld a,$CC - RIVER_FIRST + RIVER_TOP
	jr z,.ny
	ld a,$D3 - RIVER_FIRST + RIVER_TOP
.ny	out (c),a			; Y
	ld a,NEEDLE_OFFSET << 4
	out (c),a
	ld a,$C0 | 62			; visible, pattern 124
	out (c),a
	ld a,$80
	out (c),a
	ld a,(tv_pal)			; the logo: rows $DB-$E1 ($E7-$ED on PAL)
	or a
	ld a,$DB - RIVER_FIRST + RIVER_TOP
	jr z,.ly
	ld a,$E7 - RIVER_FIRST + RIVER_TOP
.ly	ld (logo_y),a
	; the logo: player 3 at quadruple width (data $FC: 6 x 4 colour clocks) at LOGO_X, player
	; 2 (data $FF) from $15 clocks right of it, a clock further left each row (B72A)
	ld a,(logo_shown)
	ld l,a
	ld h,0
	add hl,hl
	ld de,-2 * (32 + WINDOW_FIRST)
	add hl,de			; X, 9 bits
	ld de,16
	ld a,$C0 | 62			; pattern 125
	ld b,$C0
	call .logo
	ld a,$C0 | 62
	call .logo
	ld a,$C0 | 62
	call .logo
	ld de,-18
	add hl,de			; X + 30
	ld de,16
	ld a,$C0 | 63			; patterns 126, 127
	ld b,$80
	call .logo
	ld a,$C0 | 63
	ld b,$C0
	ld de,0
	call .logo
	ld a,(pf_s)			; the scrolling line's sprite at 320 - S (X bit 8 set)
	neg
	add a,64
	out (c),a
	ld a,(tv_pal)
	or a
	ld a,231
	jr z,.sy
	ld a,243
.sy	out (c),a
	ld a,PF_OFFSET << 4 | 1
	out (c),a
	ld a,$C0 | PF_PATTERN >> 1
	out (c),a
	ld a,$80
	out (c),a
	ret

; a logo sprite at HL (then HL + DE), pattern A / B (4-bit, N6)
.logo	push af
	ld a,l
	out (c),a
	ld a,(logo_y)
	out (c),a
	ld a,h
	and 1
	or LOGO_OFFSET << 4
	out (c),a
	pop af
	out (c),a
	ld a,b
	out (c),a
	add hl,de
	ret

; B halves of the scrolling line from half HL into their columns of the ring
.ring_write
	push bc
	push hl
	ld bc,40			; the first's column: HL mod 40
.rm	or a
	sbc hl,bc
	jr nc,.rm
	add hl,bc
	ld a,l
	add a,a
	ld e,a
	ld d,0
	ld ix,TILE_MAP + 26 * 80
	add ix,de
	pop hl
	pop bc
	ld c,a				; (its byte in the row, to wrap at 80)
.rw	push hl
	ld a,l
	and 1
	ld e,a
	srl h
	rr l
	ld a,h
	add a,high ROM_SCROLL_TEXT
	ld h,a
	ld a,(hl)			; tile: 128 + (2 x character + half) & $7F
	add a,a
	or e
	and $7F
	or 128
	ld (ix + 0),a
	ld (ix + 1),$40			; palette offset 4
	pop hl
	inc hl
	inc ix
	inc ix
	ld a,c
	add a,2
	cp 80
	jr c,1F
	ld ix,TILE_MAP + 26 * 80
	xor a
1:	ld c,a
	djnz .rw
	ret

; The sprite's pattern: half HL's 8 rows (a dot 2 pixels of value 1), the rows below empty
; (as panel_init left them)
.spr_pattern
	ld (pf_spr_h),hl
	ld a,l
	and 1
	ld b,a
	srl h
	rr l
	ld a,h
	add a,high ROM_SCROLL_TEXT
	ld h,a
	ld a,(hl)
	and $3F
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,$0600			; the glyph's rows
	add hl,de
	ld e,b				; E: the half
	ld bc,$303B
	ld a,PF_PATTERN >> 1
	out (c),a
	ld c,$5B
	ld d,8
.sr	ld a,(hl)
	inc hl
	bit 0,e				; the half's 4 bits at the top
	jr z,1F
	rrca
	rrca
	rrca
	rrca
1:	ld b,4
.sd	add a,a
	push af
	ld a,0
	jr nc,2F
	ld a,$11
2:	out (c),a
	pop af
	djnz .sd
	xor a
	out (c),a
	out (c),a
	out (c),a
	out (c),a
	dec d
	jr nz,.sr
	ret

; the left half's cell of each panel position (the row's first: its right half's, bit 15)
.cells
	dw TILE_MAP + 20 * 80 | $8000, TILE_MAP + 20 * 80 + 2, TILE_MAP + 20 * 80 + 6, TILE_MAP + 20 * 80 + 10
	dw TILE_MAP + 20 * 80 + 14, TILE_MAP + 20 * 80 + 18, TILE_MAP + 20 * 80 + 22, TILE_MAP + 20 * 80 + 26
	dw TILE_MAP + 20 * 80 + 30, TILE_MAP + 20 * 80 + 34, TILE_MAP + 20 * 80 + 38, TILE_MAP + 20 * 80 + 42
	dw TILE_MAP + 20 * 80 + 46, TILE_MAP + 20 * 80 + 50, TILE_MAP + 20 * 80 + 54, TILE_MAP + 20 * 80 + 58
	dw TILE_MAP + 20 * 80 + 62, TILE_MAP + 20 * 80 + 66, TILE_MAP + 20 * 80 + 70, TILE_MAP + 20 * 80 + 74
	dw TILE_MAP + 22 * 80 | $8000, TILE_MAP + 22 * 80 + 2, TILE_MAP + 22 * 80 + 6, TILE_MAP + 22 * 80 + 10
	dw TILE_MAP + 22 * 80 + 14, TILE_MAP + 22 * 80 + 18, TILE_MAP + 22 * 80 + 22, TILE_MAP + 22 * 80 + 26
	dw TILE_MAP + 22 * 80 + 30, TILE_MAP + 22 * 80 + 34, TILE_MAP + 22 * 80 + 38, TILE_MAP + 22 * 80 + 42
	dw TILE_MAP + 22 * 80 + 46, TILE_MAP + 22 * 80 + 50, TILE_MAP + 22 * 80 + 54, TILE_MAP + 22 * 80 + 58
	dw TILE_MAP + 22 * 80 + 62, TILE_MAP + 22 * 80 + 66, TILE_MAP + 22 * 80 + 70, TILE_MAP + 22 * 80 + 74
	dw TILE_MAP + 23 * 80 | $8000, TILE_MAP + 23 * 80 + 2, TILE_MAP + 23 * 80 + 6, TILE_MAP + 23 * 80 + 10
	dw TILE_MAP + 23 * 80 + 14, TILE_MAP + 23 * 80 + 18, TILE_MAP + 23 * 80 + 22, TILE_MAP + 23 * 80 + 26
	dw TILE_MAP + 23 * 80 + 30, TILE_MAP + 23 * 80 + 34, TILE_MAP + 23 * 80 + 38, TILE_MAP + 23 * 80 + 42
	dw TILE_MAP + 23 * 80 + 46, TILE_MAP + 23 * 80 + 50, TILE_MAP + 23 * 80 + 54, TILE_MAP + 23 * 80 + 58
	dw TILE_MAP + 23 * 80 + 62, TILE_MAP + 23 * 80 + 66, TILE_MAP + 23 * 80 + 70, TILE_MAP + 23 * 80 + 74

; Panel position A into the tilemap: the left half's cell from pf_cells (bit 7 of its high
; byte: the row's first character, its right half only)
.char	ld l,a
	ld h,high PANEL
	ld c,(hl)			; the character
	add a,a
	ld l,a
	ld h,0
	ld de,.cells
	add hl,de
	ld e,(hl)
	inc hl
	ld d,(hl)
	ld a,c
	and $C0
	rrca
	rrca
	ld b,a				; B: the attribute
	ld a,c
	and $3F
	add a,a
	ld c,a				; C: the left half's tile
	bit 7,d
	jr nz,.first
	ld (de),a
	inc de
	ld a,b
	ld (de),a
	inc de
	inc c
.right	ld a,c
	ld (de),a
	inc de
	ld a,b
	ld (de),a
	ret
.first	res 7,d
	inc c
	jr .right
