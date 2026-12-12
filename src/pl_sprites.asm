; The players' sprites (build_sprites; the Next's and TS-Conf's): in the order drawRiver
; draws them, the last on top; each by the port's pl_sprite (HL its entry in spr_pl, PL_SIZE
; bytes each: picture A, first row D, position E, palette C)
pl_sprites:
	ld a,(PLANE_FRAME)		; the plane: its frame (pl_pics, 0-9) at $AA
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
	BULLET_DE 1F			; its bullet
	ld c,PLANE_PAL
	ld a,(pl_bullet)
	ld hl,spr_pl + PL_SIZE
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
	ld hl,spr_pl + 2 * PL_SIZE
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
	ld hl,spr_pl + 3 * PL_SIZE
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
	ld hl,spr_pl + 4 * PL_SIZE
	jp pl_sprite

; A = the picture of frame A in the table at HL
pl_pattern:
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld a,(hl)
	ret
