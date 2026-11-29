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
PLANE_PAL	equ 10			; the plane and its bullet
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

; The objects' cache: nothing kept (at the start)
obj_cache_clear:
	ld hl,sc_list + 2
	ld de,SPR_SIZE
	ld b,SLOTS
1:	ld (hl),$FF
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
	ld ix,spr_pl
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
	ld ix,spr_pl + SPR_SIZE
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
	ld ix,spr_pl + 2 * SPR_SIZE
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
	ld ix,spr_pl + 3 * SPR_SIZE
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
	ld ix,spr_pl + 4 * SPR_SIZE
	jr pl_sprite

; A = the picture of frame A in the table at HL
pl_pattern:
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld a,(hl)
	ret

; A player's or a missile's entry at IX: picture A ($FF none), its first row on line D (not
; below the river), position E, palette C, 16 dots wide. Y = RIVER_TOP + the line's place in
; the river (lines 220-255 and 0-3 above the screen: 9 bits round), X = 2 x (position - 32 -
; 20) (9 bits)
pl_sprite:
	cp $FF
	ret z
	ld b,a
	ld a,d
	cp RIVER_FIRST + RIVER_LINES
	ret nc
	sub RIVER_FIRST - RIVER_TOP	; Y
	ld (ix + 0),a
	cp 216
	ld a,0
	adc a,0
	xor 1
	ld d,a
	ld l,b				; its height (YS), ACT
	ld h,high pic_h
	ld a,(hl)
	or $20
	or d
	ld (ix + 1),a
	ld a,e				; X, XS 1 (16 dots)
	sub 32 + WINDOW_FIRST
	ld l,a
	sbc a,a
	ld h,a
	add hl,hl
	ld (ix + 2),l
	ld a,h
	and 1
	or $02
	ld (ix + 3),a
	ld l,b				; its first tile, the palette
	ld h,high pic_tn16_lo
	ld a,(hl)
	ld (ix + 4),a
	inc h
	ld a,c
	add a,a
	add a,a
	add a,a
	add a,a
	or (hl)
	ld (ix + 5),a
	ret

; The picture whose top row's shape byte is at $B900 + E, its colour at $B700 + D: A the
; picture + its palette in bit 7 (OBJ_PAL_B), 0 none
obj_lookup:
	ld h,high obj_head
	ld l,e
	ld a,(hl)
.l	or a
	ret z
	dec a
	ld l,a
	ld h,high obj_e
	ld a,(hl)
	cp d
	jr z,.f
	ld a,l
	add a,2 * OBJ_ENTRIES
	ld l,a
	ld a,(hl)
	jr .l
.f	ld a,l
	add a,OBJ_ENTRIES
	ld l,a
	ld a,(hl)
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

