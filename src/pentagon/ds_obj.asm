; The object of slot IYL (display_simple's: ds_rowp its first row, going down in
; memory, ds_rows of them from the line of ds_counter, X and size at IY + 22, + 33): its
; entry, as sprites.asm's sp_set made it (one pass here, its values in registers): SE_ROW,
; SE_ROWS on the river (off: SE_ROW $FF), SE_COL, SE_LO X's dot's byte and shift (sx_dot), SE_W 3 single (1 a jet's, by XOR), 4 double, 7 quadruple, SE_PTR its
; picture's row (the shape's byte at $B900 + i: row 255 - i, L) and map (H: 0 single, 1
; double, 2 quadruple, + 4 the odd clock's: a single one's by X's parity, a fuel depot's
; never, a balloon's always). IY kept
ds_obj:
	ld a,(ds_rows)
	or a
	ret z
	ld b,a				; B: its rows
	ld a,(iy + 33)			; C: SE_W, E: its map
	and 3
	jr z,.single
	cp 3
	ld c,7
	ld e,2
	jr z,.big
	ld c,4
	dec e
.big	ld a,(iy + 0)			; (a balloon: its mixed one)
	cp $0C
	jr nz,.dot
	set 2,e
	jr .dot
.single	ld c,3
	ld e,0
	ld a,(iy + 0)
	cp $0F				; (a fuel depot: its even picture)
	jr z,.dot
	cp $0C				; (a balloon: its mixed one)
	jr z,.odd
	cp 7				; (a jet: by XOR)
	jr nz,1F
	ld c,1
1:	bit 0,(iy + 22)
	jr z,.dot
.odd	ld e,4
.dot
	ifdef PN_48K
	ld h,high rl_dots		; D: X's dot (the 48K: sx_get, render48.asm)
	ld l,(iy + 22)
	call sx_get
	else
	ld h,high sx_dot		; D: X's dot
	ld l,(iy + 22)
	ld a,(hl)
	endif
	cp $FF
	jr z,.off
	ld d,a
	ld a,(ds_rowp)			; IXL: its picture's row
	cpl
	ld ixl,a
	ld a,(ds_counter)		; the first row on the river: rows left out above it
	sub $44
	cp 220
	jr nc,.above
	sub RIVER_FIRST + SP_TOP	; (SP_TOP: the 48K's rows above RV_TOP left out too)
	if SP_TOP
	jr nc,.in0
	else
	jr nc,.in
	endif
	neg
	jr .skip
.above	neg
	add a,RIVER_FIRST + SP_TOP
.skip	cp b
	jr nc,.off
	ld h,a
	ld a,b
	sub h
	ld b,a
	ld a,ixl
	add a,h
	ld ixl,a
	xor a
	if SP_TOP
.in0	add a,SP_TOP
	endif
.in	cp RIVER_LINES			; (below the river: off)
	jr nc,.off
	ld h,a				; none past the river's last
	add a,b
	cp RIVER_LINES + 1
	jr c,1F
	ld a,RIVER_LINES
	sub h
	ld b,a
1:	ld a,iyl			; HL: its entry; SE_ROW, SE_ROWS, SE_COL, SE_LO, SE_W, SE_PTR
	add a,a
	add a,a
	add a,a
	add a,low se_objs
	ld l,a
	ld a,h
	ld h,high se_objs
	ld (hl),a
	inc l
	ld (hl),b
	inc l
	ld a,d
	rrca
	rrca
	rrca
	and 31
	ld (hl),a
	inc l
	ld a,d
	and 7
	ld (hl),a
	inc l
	inc l
	ld (hl),c
	inc l
	ld a,ixl
	ld (hl),a
	inc l
	ld (hl),e
	ret
	assert high se_objs == high (se_objs + SLOTS * SE_SIZE - 1)
.off	ld a,iyl
	add a,a
	add a,a
	add a,a
	add a,low se_objs
	ld l,a
	ld h,high se_objs
	ld (hl),$FF
	ret
