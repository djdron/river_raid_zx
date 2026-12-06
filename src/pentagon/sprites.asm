; The sprites over the river, in fixed entries as the Next's and TS-Conf's sprites: one per
; object slot (display's ds_obj puts it in), one per player (the plane, its bullet, the tank,
; the helicopter's missile, the shell: display_hits' dh_desc), the display of the picture's
; frame (the second of its two) setting them; one not shown is off. An entry (SE_*): its first
; row on the river ($FF: off), its rows, its byte on the screen, the shift's pages (display_hits'
; collision tables: HT_LO + D the byte moved right D dots, HT_HI + D what it leaves for the
; next; D = 0: HT_IDENT, HT_ZERO), its size (1 single, 2 double, 4 quadruple), its first
; row's byte (the cartridge's shapes; a wide one's made wide: render.asm's shapes2, shapes4),
; the rows' way in memory, its dots (a mask), a single one's dots' page (S1_EVEN, S1_ODD). As
; the river, 1.5 times as wide: clock X at the screen's dot 8 + k + (k + 1) / 2, k = X - 52.
; The picture (pic_piece) puts them into the screen by XOR after the river (which the next
; picture's river covers): black on the water, white on the bank.

SE_ROW		equ 0
SE_ROWS		equ 1
SE_COL		equ 2
SE_LO		equ 3
SE_HI		equ 4
SE_W		equ 5
SE_PTR		equ 6			; (2)
SE_DOWN		equ 8			; 1: the next row at the byte before
SE_MASK		equ 9
SE_S1		equ 10
SE_SIZE		equ 11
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
; memory, ds_rows of them from the line of ds_counter, X and size at IY + 22, + 33). IY kept
ds_obj:
	ld a,(spr_on)
	or a
	ret z
	ld a,(ds_current)		; IX: its entry (11 bytes)
	ld l,a
	add a,a
	add a,a
	add a,l
	add a,a
	add a,l
	ld e,a
	ld d,0
	ld ix,spr_tab
	add ix,de
	ld a,(ds_rows)
	or a
	ret z
	ld b,a
	ld a,(ds_counter)
	sub $44
	ld d,a
	ld hl,(ds_rowp)
	ld e,(iy + 22)
	ld (ix + SE_DOWN),1
	ld c,$FF
	ld a,(iy + 33)
	jp sp_set

; After the display: the players' entries (dh_desc: a row of line L at base + L, its dots the
; mask's; the missiles' rows all set: pl_ones)
spr_players:
	ld a,(spr_on)
	or a
	ret z
	push iy
	ld iy,dh_desc
	ld ix,spr_tab + SLOTS * SE_SIZE
	ld b,5
1:	push bc
	ld (ix + SE_ROW),$FF
	ld a,(iy + 7)			; (no rows: off)
	or a
	jr z,2F
	ld b,a
	ld d,(iy + 6)			; the first line's row
	ld a,(iy + 0)
	add a,d
	ld l,a
	ld a,(iy + 9)
	adc a,0
	ld h,a
	cp high dh_ones			; (the missiles': the ones here, bank 0 is out while the
	jr nz,3F			; picture is drawn)
	ld a,l
	sub low dh_ones
	cp 8
	jr nc,3F
	ld hl,pl_ones
3:	ld e,(iy + 3)
	ld c,(iy + 1)
	ld (ix + SE_DOWN),0
	ld a,(iy + 4)
	call sp_set
2:	ld de,DH_SIZE
	add iy,de
	ld de,SE_SIZE
	add ix,de
	pop bc
	djnz 1B
	pop iy
	ret

; Entry IX: rows from HL (SE_DOWN set), B of them from line D (220-255: above the screen), at
; clock E, size A (1 double, 3 quadruple, else single), its dots C's; off if none on the river
sp_set:
	ld (ix + SE_MASK),c
	and 3
	ld c,2
	cp 1
	jr z,1F
	ld c,4
	cp 3
	jr z,1F
	ld c,1
1:	ld (ix + SE_W),c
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
	jp nc,.off
	ld c,a
	ld a,b
	sub c
	ld b,a
	push de
	ld e,c
	ld d,0
	ld a,(ix + SE_DOWN)
	or a
	jr z,1F
	sbc hl,de
	jr 2F
1:	add hl,de
2:	pop de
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
	ld a,(ix + SE_W)		; a wide one: its rows from the shapes made wide (an object),
	dec a				; its row's dots doubled or quadrupled (a player: the
	call nz,sp_wide			; missile's)
	ld (ix + SE_PTR),l
	ld (ix + SE_PTR + 1),h
	ld a,e				; the screen's dot: k = X - 52, 8 + k + (k + 1) / 2 (off
	cp 52 - 5			; the screen's left, right: off)
	jr c,.off
	sub 52
	ld c,a
	jr c,.left
	inc a
	srl a
	add a,c
	jr c,.off
	add a,8
	jr c,.off
	cp 248
	jr nc,.off
	jr .dot
.left	inc a				; (-5 to -1)
	sra a
	add a,c
	add a,8
.dot	ld e,a
	ld a,c				; a single one's dots by the parity
	and 1
	ld a,high S1_EVEN
	jr z,1F
	ld a,high S1_ODD
1:	ld (ix + SE_S1),a
	ld a,e				; its byte, the shift's pages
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
	ret
1:	ld (ix + SE_LO),HT_IDENT
	ld (ix + SE_HI),HT_ZERO
	ret
.off	ld (ix + SE_ROW),$FF
	ret

; HL for wide entry IX (A: its width - 1): an object's first row in the shapes made wide
; (render.asm: shapes2, shapes4), a player's row (its dots, the mask's: the missile's one row)
; made wide in pl_wide. DE, B kept
sp_wide:
	push de
	ld e,a
	ld a,(ix + SE_DOWN)
	or a
	jr z,.player
	ld a,l				; 511 - (HL - $B900): the row's place
	cpl
	ld l,a
	ld a,h
	cpl
	add a,high SHAPES_FROM
	and 1
	ld h,a
	ld d,h				; x 3, x 6
	ld a,l
	add hl,hl
	add a,l
	ld l,a
	ld a,d
	adc a,h
	ld h,a
	ld a,e
	ld de,shapes2
	dec a
	jr z,1F
	add hl,hl
	ld de,shapes4
1:	add hl,de
	pop de
	ret
.player	push bc				; the row's dots, 3 a clock (stretch: by st_three)
	ld a,(hl)
	and (ix + SE_MASK)
	ld c,a
	ld a,e
	dec a
	jr nz,1F
	ld hl,st_three
	call stretch
	ld a,b
	ld (pl_wide),a
	ld a,d
	ld (pl_wide + 1),a
	ld a,e
	ld (pl_wide + 2),a
	jr 2F
1:	ld l,c				; quadruple: ov_exp2's two bytes so
	ld h,high ov_exp2
	push hl
	ld c,(hl)
	ld hl,st_three
	call stretch
	ld a,b
	ld (pl_wide),a
	ld a,d
	ld (pl_wide + 1),a
	ld a,e
	ld (pl_wide + 2),a
	pop hl
	inc h
	ld c,(hl)
	ld hl,st_three
	call stretch
	ld a,b
	ld (pl_wide + 3),a
	ld a,d
	ld (pl_wide + 4),a
	ld a,e
	ld (pl_wide + 5),a
2:	ld hl,pl_wide
	pop bc
	pop de
	ret
