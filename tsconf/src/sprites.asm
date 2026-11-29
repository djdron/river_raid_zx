; The players and missiles of the river on TS-Conf: river_raid/port/src/display.cpp
; (Game::drawRiver), as the Next's sprites.asm makes them, with the TS-Conf's sprites. An
; Atari pixel is 2 dots, so a player's byte is 16 dots, 32 at double width, 64 at quadruple:
; the TS-Conf's sprites have no scale, so each picture is kept at the three widths.
; The SFILE always the same entries (spr_list): each sprite its own, a hidden one's ACT off.
; - The objects (player 3): one entry per slot (spr_obj), the whole picture (up to 24 rows)
;   with its rows in their colours: dots of 1-15, the place of the row's colour in one of two
;   palettes (CRAM groups OBJ_PAL_A, OBJ_PAL_B), made once at the start (obj_pics). The
;   display puts them in (display_objs.asm: ds_obj).
; - The others (one colour each): a picture per frame of the plane, the tank and the shell,
;   the bullet and the helicopter's missile (pl_pics), 16 rows at most, an entry each
;   (spr_pl).
; - Under them the decorations on the banks (the playfield's: river_gen's dl_deco), from the
;   first row drawn, each its picture (deco_pics) made once: two entries each (spr_deco: 64
;   dots and the rest), in turn; each frame their Y on by the lines the river moved.
; The sprites' pictures: SGPAGE's 512 x 512 dots (4 bits a dot, a line of 256 bytes), placed
; one after another by gfx_alloc. The river's sprites are the first of the SFILE (S0, under
; tile layer 0: the black above the river and below it hides what is outside it).

SGPAGE		equ 24			; (a multiple of 8) 8 pages
OBJ_ENTRIES	equ 64			; obj_lookup's entries at most
PIC_MAX		equ 96			; pictures (pic_*)
OBJ_PAL_A	equ 14			; CRAM groups: the objects' colours (types 12 and 15),
OBJ_PAL_B	equ 15			; (the others)
SHELL_PAL	equ 8			; the shell and the helicopter's missile (colour 1),
TANK_PAL	equ 9			; the tank,
PLANE_PAL	equ 10			; the plane and its bullet,
DECO_PAL	equ 13			; the decorations (1 black, 2 the edge, 3 the water)
SPR_SIZE	equ 6			; an SFILE entry

; The objects' entries at the display's start: none shown (ds_obj puts in those drawn)
obj_off:
	ld hl,spr_obj + 1
	ld de,SPR_SIZE
	ld b,SLOTS
1:	ld (hl),0
	add hl,de
	djnz 1B
	ret

; The players' entries (the objects' the display put in), in the order drawRiver draws them,
; the last on top. A reset's frames keep them as they were (player-missile memory as the last
; prepare left it)
build_sprites:
	ld a,(busy)
	or a
	ret nz
	call deco_frame
	ld hl,spr_pl + 1		; none shown, then those that are
	ld de,SPR_SIZE
	ld b,5
1:	ld (hl),0
	add hl,de
	djnz 1B
	ld a,(PLANE_FRAME)		; the plane: its frame (0-9) at $AA
	ld hl,pl_plane
	call pl_pattern
	ld b,a
	ld d,$AA
	ld a,(PLANE_X)
	ld e,a
	ld c,PLANE_PAL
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
	ld c,PLANE_PAL
	ld a,(pl_bullet)
	ld hl,spr_pl + SPR_SIZE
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
	ld c,TANK_PAL
	ld a,b
	ld hl,spr_pl + 2 * SPR_SIZE
	call pl_sprite
1:	ld a,(MISSILE_Y)		; the helicopter's missile: its row (from $1C), while it has
	cp $1C				; a position
	jr c,1F
	ld d,a
	ld a,(MISSILE_X)
	or a
	jr z,1F
	ld e,a
	ld c,SHELL_PAL
	ld a,(pl_missile)
	ld hl,spr_pl + 3 * SPR_SIZE
	call pl_sprite
1:	ld a,(SHELL_FRAME)		; the shell: its frame (0-6) at shellY
	cp 7
	ret nc
	ld hl,pl_shell
	call pl_pattern
	ld b,a
	ld a,(SHELL_Y)
	ld d,a
	ld a,(SHELL_X)
	ld e,a
	ld c,SHELL_PAL
	ld a,b
	ld hl,spr_pl + 4 * SPR_SIZE
	jp pl_sprite

; ------------------------------------------------------------------------------------------
; The decorations: their entries (spr_deco, two each: the second only for a width past 8
; bytes), Y relative to the scroll the last frame showed (deco_scroll)

; A decoration's first row on this line at byte D (dl_deco; push_line moves the scroll after
; it: the line's is scroll - 1): the next entries (the oldest's) its sprites (HL kept)
deco_add:
	push hl
	push bc
	push ix
	xor a
	ld (deco_new),a
	ld b,d				; B: its byte
	ld hl,deco_n			; IX: its entries, after the newest's (all taken: the
	ld a,(deco_old)			; oldest's, the next one the oldest)
	ld e,a
	ld a,(hl)
	cp DECO_MAX
	jr c,1F
	ld a,e
	call deco_next
	ld (deco_old),a
	ld a,DECO_MAX - 1
	jr 2F
1:	inc (hl)
2:	add a,e
	cp DECO_MAX
	jr c,3F
	sub DECO_MAX
3:	ld e,a
	call deco_ptr
	push hl
	pop ix
	ld a,(DECO_WIDTH)		; C: its width (bytes)
	ld c,a
	ld hl,ROM_DECO_ROWS		; its top row: the line's + RIVER_TOP - (rows - 1), less the
	ld e,a				; scroll the last frame showed (9 bits)
	ld d,0
	add hl,de
	ld a,RIVER_TOP
	sub (hl)
	ld l,a
	sbc a,a
	ld h,a
	ld de,(scroll)
	add hl,de
	ld de,(deco_scroll)
	or a
	sbc hl,de
	ld a,h
	and 1
	ld (ix + 1),a			; (Y's bit 8; the height and ACT: .entry)
	ld (ix + SPR_SIZE + 1),a
	ld (ix + 0),l
	ld (ix + SPR_SIZE),l
	ld l,b				; X = 8 x its byte - 2 x WINDOW_FIRST (9 bits)
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,-2 * WINDOW_FIRST
	add hl,de
	ld a,c				; its first: 64 dots at most (XS: 8 dots a byte)
	cp 8
	ld b,$0E
	jr nc,2F
	add a,a
	sub 2
	ld b,a
2:	ld a,c
	add a,low deco_pic
	ld e,a
	ld d,high deco_pic
	ld a,(de)
	call .entry
	res 5,(ix + SPR_SIZE + 1)	; (no second, its Y kept with the first's)
	ld a,c				; its second: 64 dots on, 8 a byte past the eighth
	sub 8
	jr c,3F
	jr z,3F
	add a,a
	sub 2
	ld b,a
	ld de,64
	add hl,de
	ld a,c
	add a,low deco_pic + 16
	ld e,a
	ld d,high deco_pic
	ld a,(de)
	ld de,SPR_SIZE
	add ix,de
	call .entry
3:	pop ix
	pop bc
	pop hl
	ret
; the entry at IX: picture A, XS B, X HL; its height and ACT into byte 1 (with Y's bit 8)
.entry	ld e,a
	ld d,high pic_tn16_lo		; its first tile, the palette
	ld a,(de)
	ld (ix + 4),a
	inc d
	ld a,(de)
	or DECO_PAL << 4
	ld (ix + 5),a
	ld (ix + 2),l			; X, XS
	ld a,h
	and 1
	or b
	ld (ix + 3),a
	ld d,high pic_h			; its height (YS), ACT
	ld a,(de)
	or $20
	or (ix + 1)
	ld (ix + 1),a
	ret

; The frame's decorations (deco_n from deco_old, in turn): Y on by the lines the river moved
; since the last frame (9 bits: above the river, under tile layer 0), both entries (the second
; shown or not); the oldest gone when wholly below the river (Y 184 on)
deco_frame:
	ld hl,(deco_scroll)
	ld de,(show_scroll)
	ld (deco_scroll),de
	or a
	sbc hl,de
	ld c,l				; C: the lines it moved (0-2)
	ld a,c
	or a
	ret z
	ld a,(deco_n)
	or a
	ret z
	ld b,a
	ld a,(deco_old)
	ld e,a
	call deco_ptr
.d	call .y
	call .y
	ld a,e
	call deco_next
	ld e,a
	or a
	jr nz,1F
	ld hl,spr_deco
1:	djnz .d
	ld a,(deco_old)			; the oldest below the river: gone
	ld e,a
	call deco_ptr
	inc l
	bit 0,(hl)
	ret nz
	dec l
	ld a,(hl)
	cp RIVER_TOP + RIVER_LINES
	ret c
	inc l
	res 5,(hl)
	ld a,l
	add a,SPR_SIZE
	ld l,a
	res 5,(hl)
	ld a,e
	call deco_next
	ld (deco_old),a
	ld hl,deco_n
	dec (hl)
	ret
; entry HL's Y on by C (bit 8 changes past 255); HL to the next entry
.y	ld a,(hl)
	add a,c
	ld (hl),a
	inc l
	jr nc,1F
	ld a,(hl)
	xor 1
	ld (hl),a
1:	ld a,l
	add a,SPR_SIZE - 1
	ld l,a
	ret

; HL: the entries of decoration E (spr_deco + 12 E)
deco_ptr:
	ld a,e
	add a,a
	add a,e
	add a,a
	add a,a
	add a,low spr_deco
	ld l,a
	ld h,high spr_deco
	ret
	assert high spr_deco == high (spr_deco + DECO_MAX * DECO_SIZE - 1)

; A: the decoration after A (in turn)
deco_next:
	inc a
	cp DECO_MAX
	ret c
	xor a
	ret

; No decoration (the start, a reset's end: gone with the picture)
deco_clear:
	xor a
	ld (deco_new),a
	ld (deco_n),a
	ld (deco_old),a
	ld hl,(show_scroll)
	ld (deco_scroll),hl
	ld hl,spr_deco + 1
	ld de,SPR_SIZE
	ld b,2 * DECO_MAX
1:	res 5,(hl)
	add hl,de
	djnz 1B
	ret

; A = the picture of frame A in the table at HL
pl_pattern:
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld a,(hl)
	ret

; A player's or a missile's entry at HL: picture A ($FF none), its first row on line D (not
; below the river), position E, palette C, 16 dots wide. Y = RIVER_TOP + the line's place in
; the river (lines 220-255 and 0-3 above the screen: 9 bits round), X = 2 x (position - 32 -
; 20) (9 bits: the doubling's carry)
pl_sprite:
	cp $FF
	ret z
	ld b,a
	ld a,d
	cp RIVER_FIRST + RIVER_LINES
	ret nc
	sub RIVER_FIRST - RIVER_TOP	; Y
	ld (hl),a
	inc l
	cp 216
	ld d,0
	jr c,1F
	inc d
1:	ld a,e				; E: X's low byte, its bit 8 in XS (16 dots)
	sub 32 + WINDOW_FIRST
	add a,a
	ld e,a
	sbc a,a
	and 1
	or $02
	push af
	push hl
	ld h,high pic_h			; its height (YS), ACT, Y's bit 8
	ld l,b
	ld a,(hl)
	or $20
	or d
	ld d,a
	ld h,high pic_tn16_lo		; its first tile
	ld a,(hl)
	ld b,a
	inc h
	ld a,c				; the palette
	add a,a
	add a,a
	add a,a
	add a,a
	or (hl)
	ld c,a
	pop hl
	ld (hl),d
	inc l
	ld (hl),e
	inc l
	pop af
	ld (hl),a
	inc l
	ld (hl),b
	inc l
	ld (hl),c
	ret

; CRAM entry A x 16 + B: Atari colour E (B, C, E kept)
cram_set:
	push bc
	push hl
	add a,a
	add a,a
	add a,a
	add a,a
	add a,b
	ld l,a
	ld h,0
	add hl,hl
	ld bc,CRAM_SHADOW
	add hl,bc			; (the FM window is always on)
	ld b,high palette_lo
	ld c,e
	ld a,(bc)
	ld (hl),a
	inc hl
	inc b
	ld a,(bc)
	ld (hl),a
	pop hl
	pop bc
	ret

