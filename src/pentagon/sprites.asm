; The sprites over the river, in fixed entries as the Next's and TS-Conf's sprites: one per
; object slot (display's ds_obj puts it in), one per player (the plane, its bullet, the tank,
; the helicopter's missile, the shell: spr_players, as TS-Conf's build_sprites), the display of
; the frame that takes the picture setting them; one not shown is off. An entry (SE_*): its
; first row on the river ($FF: off), its rows, its byte on the screen, its shift (the dots
; it is moved right, 0-7), (the bullet's), its row's bytes (3 single, 4 double, 7 quadruple; 1:
; single by XOR, the jets: seen on the bank, the bridge; 5: the tank by its mask (AND, then
; OR: seen on any pattern); 2: the bullet, its row's
; 3 in SE_LO, SE_HI, SE_PTR), its first row's picture (render.asm: made wide and moved at the
; start; an object's: its row and size, spr_draw finds it; a player's: in PL_BANK, $C000 on). As the river, 1.5 times as wide: clock X at the screen's dot
; 8 + k + (k + 1) / 2, k = X - RL_CLOCK0. The picture (pic_draw) puts them into the screen by
; OR after the river (which the next picture's river covers): black; the jets by XOR; the
; tank by its mask.

SE_ROW		equ 0
SE_ROWS		equ 1
SE_COL		equ 2
SE_LO		equ 3
SE_HI		equ 4
SE_W		equ 5
SE_PTR		equ 6			; (2)
SE_SIZE		equ 8
SPR_N		equ SLOTS + 5

; ------------------------------------------------------------------------------------------
; The game's part (bank 0)

; At the display's start: the objects' entries off (ds_obj puts in those shown)
obj_off:
	ld a,(spr_on)
	or a
	ret z
	ld a,$FF
.k = 0
	dup SLOTS
	ld (se_objs + .k * SE_SIZE),a
.k = .k + 1
	edup
	ret

; The object of slot ds_current (display_simple's: ds_rowp its first row, going down in
; memory, ds_rows of them from the line of ds_counter, X and size at IY + 22, + 33): its
; picture's row (the shape's byte at $B900 + i: row 255 - i of render.asm's maps, its size's:
; spr_draw finds its place). IY kept
ds_obj:
	ld a,(spr_on)
	or a
	ret z
	ld a,(ds_current)		; IX: its entry
	add a,a
	add a,a
	add a,a
	add a,low se_objs
	ld ixl,a
	ld ixh,high se_objs
	ld a,(ds_rows)
	or a
	ret z
	ld a,(ds_rowp)			; L: 255 - (its row - $B900), H: its map (SE_PTR's an
	cpl				; object's: below $C000)
	ld l,a
	ld a,(iy + 33)			; its size: 1 double, 3 quadruple, else single
	and 3
	ld h,0
	ld c,3
	jr z,.set
	ld h,2
	ld c,7
	cp 3
	jr z,.set
	ld h,1
	ld c,4
.set
	ld a,(ds_rows)
	ld b,a
	ld a,(ds_counter)
	sub $44
	ld d,a
	ld e,(iy + 22)
	ld a,(iy + 0)			; (a fuel depot: always its thicker picture; a balloon its
	cp $0F				; mixed one)
	jp z,sp_seta
	cp $0C
	jp z,sp_setb
	call sp_set
	ld a,(ds_current)		; a jet's by XOR (seen on the bank)
	add a,low SLOT_KIND
	ld l,a
	ld h,high SLOT_KIND
	ld a,(hl)
	cp 7				; (kJet)
	ret nz
; Entry IX a single one by XOR (SE_W 1), if it is single
sp_xor:	ld a,(ix + SE_W)
	cp 3
	ret nz
	ld (ix + SE_W),1
	ret

; After the display: the players' entries (TS-Conf's build_sprites: as the game's state has
; them; kept while sub $B0F1 runs)
spr_players:
	ld a,(spr_on)
	or a
	ret z
	ld a,(busy)
	or a
	ret nz
	ld a,$FF			; none shown, then those that are
	ld (se_plane),a
	ld (se_bullet),a
	ld (se_tank),a
	ld (se_missile),a
	ld (se_shell),a
	ld ix,se_plane
	ld a,(PLANE_FRAME)		; the plane: its frame (0-9) at $AA
	call .frame
	jr z,1F
	add a,$AA
	ld d,a
	ld a,(PLANE_X)
	ld e,a
	call sp_seta			; (always its thicker picture)
1:
	ld ix,se_bullet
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
	ld hl,$8000			; (as a player's: its place unused)
	ld bc,8 << 8 | 3
	call sp_set
	ld a,(ix + SE_ROW)		; (drawn as its row made: bl_tab's, SE_W 7)
	inc a
	jr z,1F
	ld a,(PLANE_X)			; its row: + 3 (its shift + 8 its parity)
	add a,4 - RL_CLOCK0
	and 1
	rlca
	rlca
	rlca
	ld b,a
	ld a,(ix + SE_LO)
	or b
	ld b,a
	add a,a
	add a,b
	add a,low bl_tab
	ld l,a
	ld h,high bl_tab
	ld a,(hl)			; into SE_LO, SE_HI, SE_PTR (its high byte $FF: no
	ld (ix + SE_LO),a		; object's)
	inc l
	ld a,(hl)
	ld (ix + SE_HI),a
	inc l
	ld a,(hl)
	ld (ix + SE_PTR),a
	ld (ix + SE_W),2
1:	ld ix,se_tank
	ld a,(TANK_KIND)		; the tank: its kind's frame (0-7; bit 7 destroyed) at tankY
	and $7F
	cp 8
	jr nc,1F
	call sp_tank			; (render.asm: by its mask, seen on any pattern)
1:	ld ix,se_missile
	ld a,(MISSILE_Y)		; the helicopter's missile: its row (from $1C), while it has
	cp $1C				; a position
	jr c,1F
	ld d,a
	ld a,(MISSILE_X)
	or a
	jr z,1F
	ld e,a
	ld hl,$8100
	ld bc,1 << 8 | 4
	call sp_set
1:	ld ix,se_shell
	ld a,(SHELL_FRAME)		; the shell: its frame (0-6) at shellY
	cp 7
	ret nc
	add a,18
	call .frame
	ret z
	ld d,a
	ld a,(SHELL_Y)
	add a,d
	ld d,a
	ld a,(SHELL_X)
	ld e,a
	jp sp_set
; Frame A (pl_trim's: render_init.asm's pl_make): HL $80 and its first row's k (not empty),
; B its rows, C 3 (bytes a row), A the empty rows above it; Z: none
.frame	add a,a
	add a,a
	add a,low pl_trim
	ld l,a
	ld h,high pl_trim
	ld e,(hl)
	inc l
	inc l
	ld a,(hl)
	inc l
	ld b,(hl)
	ld l,e
	ld h,$80
	ld c,3
	inc b
	dec b
	ret

; Entry IX: B rows of C bytes each (3 single, 4 double, 7 quadruple) from HL (an object's: H
; its map, 0 single, 1 double, 2 quadruple, + 4 the odd clock's, L its row; a player's: H $80,
; L its first row's k in pl, + 4 the odd clock's; the missile's: H $81), the first on line D
; (220-255: above the screen), at clock E; off if none on the river
; sp_set's, a single one's dots 2, 1, 2, 1 wherever it is (its even clocks' picture: the fuel
; depot's, the player's plane's: their thicker one)
sp_seta:
	ld (ix + SE_W),c
	push hl
	ld h,high sx_dot
	ld l,e
	ld a,(hl)
	pop hl
	cp $FF
	jp z,sp_set.off
	ld e,a
	jr sp_set.even
; sp_set's, a single one's odd clocks' picture wherever it is (a balloon's: shapes_make's
; mixed, its ropes thin)
sp_setb:
	ld (ix + SE_W),c
	push hl
	ld h,high sx_dot
	ld l,e
	ld a,(hl)
	pop hl
	cp $FF
	jp z,sp_set.off
	ld e,a
	set 2,h
	jr sp_set.even
sp_set:
	ld (ix + SE_W),c
	push hl				; the screen's dot (sx_dot: colour.asm's at_install; $FF: off)
	ld h,high sx_dot
	ld l,e
	ld a,(hl)
	pop hl
	cp $FF
	jp z,.off
	bit 0,e				; a single one: by the parity (X's, k's: X - RL_CLOCK0)
	ld e,a				; its byte, its shift
	jr z,.even
	ld a,c
	cp 3
	jr nz,.even
	set 2,h
.even	ld a,e
	rrca
	rrca
	rrca
	and 31
	ld (ix + SE_COL),a
	ld a,e
	and 7
	ld (ix + SE_LO),a
	ld a,d				; the first row on the river: rows left out above it
	cp 220
	jr nc,.above
	sub RIVER_FIRST
	jr nc,.in
	neg
	jr .skip
.above	neg
	add a,RIVER_FIRST
.skip	cp b
	jr nc,.off
	ld c,a				; (so many rows: the rows' on)
	ld a,b
	sub c
	ld b,a
	ld a,l
	add a,c
	ld l,a
	xor a
.in	cp RIVER_LINES			; (below the river: off)
	jr nc,.off
	ld (ix + SE_ROW),a
	ld c,a
	add a,b				; none past the river's last
	cp RIVER_LINES + 1
	jr c,1F
	ld a,RIVER_LINES
	sub c
	ld b,a
1:	ld (ix + SE_ROWS),b
	ld a,h
	cp $80
	jr nc,.pl
	ld (ix + SE_PTR),l
	ld (ix + SE_PTR + 1),h
	ret
.off	ld (ix + SE_ROW),$FF
	ret
.pl	cp $81				; a player's: pl + (8 p + s) PL_N 3 + 3 k
	jr z,.mis
	bit 1,a				; (the tank's: render.asm)
	jp nz,sp_tk
	and 4
	add a,a
	or (ix + SE_LO)
	add a,a				; (pl_base's: 8 p + s's word)
	add a,low pl_base
	ld c,a
	adc a,high pl_base
	sub c
	ld b,a
	ld e,l
	ld d,0
	ld h,d
	add hl,hl
	add hl,de
	ld a,(bc)
	ld e,a
	inc bc
	ld a,(bc)
	ld d,a
	add hl,de
	ld (ix + SE_PTR),l
	ld (ix + SE_PTR + 1),h
	ret
.mis	ld a,(ix + SE_LO)		; the missile's: pl_missile + 4 s
	add a,a
	add a,a
	add a,low pl_missile
	ld (ix + SE_PTR),a
	ld a,high pl_missile
	adc a,0
	ld (ix + SE_PTR + 1),a
	ret
