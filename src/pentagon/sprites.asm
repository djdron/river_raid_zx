; The sprites over the river, in fixed entries as the Next's and TS-Conf's sprites: one per
; object slot (display's ds_obj puts it in), one per player (the plane, its bullet, the tank,
; the helicopter's missile, the shell: spr_players, as TS-Conf's build_sprites), the display of
; the frame that takes the picture setting them; one not shown is off. An entry (SE_*): its
; first row on the river ($FF: off), its rows, its byte on the screen, the shift's pages
; (display_hits' collision tables: HT_LO + D the byte moved right D dots, HT_HI + D what it
; leaves for the next; D = 0: HT_IDENT, HT_ZERO), its row's bytes (2 single, 3 double, 6
; quadruple; 1: single by XOR, the jets and the tank: seen on the bank, the bridge), its first
; row's (the pictures made wide at the start, render.asm's shapes_make: the rows one after
; another). As the river, 1.5 times as wide: clock X at the screen's dot
; 8 + k + (k + 1) / 2, k = X - RL_CLOCK0. The picture (pic_draw) puts them into the screen by
; OR after the river (which the next picture's river covers): black; the jets and the tank by
; XOR.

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
	ld hl,spr_tab
	ld de,SE_SIZE
	ld b,SLOTS
1:	ld (hl),$FF
	add hl,de
	djnz 1B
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
	ld e,a
	ld d,0
	ld ix,spr_tab
	add ix,de
	ld a,(ds_rows)
	or a
	ret z
	ld a,(ds_rowp)			; L: 255 - (its row - $B900), H: its map (SE_PTR's an
	cpl				; object's: below $C000)
	ld l,a
	ld a,(iy + 33)			; its size: 1 double, 3 quadruple, else single
	and 3
	ld h,0
	ld c,2
	jr z,.set
	ld h,2
	ld c,6
	cp 3
	jr z,.set
	ld h,1
	ld c,3
.set
	ld a,(ds_rows)
	ld b,a
	ld a,(ds_counter)
	sub $44
	ld d,a
	ld e,(iy + 22)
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
	cp 2
	ret nz
	dec (ix + SE_W)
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
	ld hl,spr_tab + SLOTS * SE_SIZE	; none shown, then those that are
	ld de,SE_SIZE
	ld b,5
1:	ld (hl),$FF
	add hl,de
	djnz 1B
	ld ix,spr_tab + SLOTS * SE_SIZE
	ld a,(PLANE_FRAME)		; the plane: its frame (0-9) at $AA
	call .frame
	jr z,1F
	add a,$AA
	ld d,a
	ld a,(PLANE_X)
	ld e,a
	call sp_set
1:
	ld ix,spr_tab + (SLOTS + 1) * SE_SIZE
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
	ld hl,pl_bullet
	ld bc,8 << 8 | 2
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
	sub HT_LO
	and 7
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
	ld (ix + SE_PTR + 1),$FF
	ld (ix + SE_W),7
1:	ld ix,spr_tab + (SLOTS + 2) * SE_SIZE
	ld a,(TANK_KIND)		; the tank: its kind's frame (0-7; bit 7 destroyed) at tankY
	and $7F
	cp 8
	jr nc,1F
	add a,10
	call .frame
	jr z,1F
	ld d,a
	ld a,(TANK_Y)
	add a,d
	ld d,a
	ld a,(TANK_X)
	ld e,a
	call sp_set
	call sp_xor			; (by XOR: seen on the bridge)
1:	ld ix,spr_tab + (SLOTS + 3) * SE_SIZE
	ld a,(MISSILE_Y)		; the helicopter's missile: its row (from $1C), while it has
	cp $1C				; a position
	jr c,1F
	ld d,a
	ld a,(MISSILE_X)
	or a
	jr z,1F
	ld e,a
	ld hl,pl_missile
	ld bc,1 << 8 | 3
	call sp_set
1:	ld ix,spr_tab + (SLOTS + 4) * SE_SIZE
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
; Frame A (pl_trim's: render_init.asm): HL its first row's picture (not empty), B its rows,
; C 2 (bytes a row), A the empty rows above it; Z: none
.frame	add a,a
	add a,a
	add a,low pl_trim
	ld l,a
	ld h,high pl_trim
	ld e,(hl)
	inc l
	ld d,(hl)
	inc l
	ld a,(hl)
	inc l
	ld b,(hl)
	ex de,hl
	ld c,2
	inc b
	dec b
	ret

; Entry IX: B rows of C bytes each from HL (an object's: H its map, 0 single, 1 double, 2
; quadruple, + 4 the odd clock's, L its row; a single one's: its odd clock's picture SP_ODD on),
; the first on line D (220-255: above the screen), at clock E; off if none on the river
sp_set:
	ld (ix + SE_W),c
	ld a,e				; the screen's dot: k = X - RL_CLOCK0, 8 + k + (k + 1) / 2
	cp RL_CLOCK0 - 5		; (off the screen's left, right: off)
	jp c,.off
	sub RL_CLOCK0
	ld c,a
	jr c,.left
	inc a
	srl a
	add a,c
	jp c,.off
	add a,8
	jp c,.off
	cp 248
	jp nc,.off
	jr .dot
.left	inc a				; (-5 to -1)
	sra a
	add a,c
	add a,8
.dot	ld e,a
	bit 0,c				; a single one by the parity
	jr z,1F
	ld a,(ix + SE_W)
	cp 2
	jr nz,1F
	ld a,h
	cp high $C000
	jr nc,2F
	or 4				; (an object's: its odd clock's)
	ld h,a
	jr 1F
2:	add a,high SP_ODD
	ld h,a
1:	ld a,e				; its byte, the shift's pages
	rrca
	rrca
	rrca
	and 31
	ld (ix + SE_COL),a
	ld a,e
	and 7
	jr z,1F
	add a,HT_LO
	ld (ix + SE_LO),a
	add a,HT_HI - HT_LO
	ld (ix + SE_HI),a
	jr 2F
1:	ld (ix + SE_LO),HT_IDENT
	ld (ix + SE_HI),HT_ZERO
2:	ld a,d				; the first row on the river: rows left out above it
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
	ld c,a				; (so many rows: their bytes past; an object's rows)
	ld a,b
	sub c
	ld b,a
	ld a,h
	cp high $C000
	jr nc,2F
	ld a,l
	add a,c
	ld l,a
	jr 3F
2:	ld e,(ix + SE_W)
	ld d,0
1:	add hl,de
	dec c
	jr nz,1B
3:	xor a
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
	ld (ix + SE_PTR),l
	ld (ix + SE_PTR + 1),h
	ret
.off	ld (ix + SE_ROW),$FF
	ret
