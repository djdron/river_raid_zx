; The sprites over the river with their pictures not moved (cfg.inc's PN_SPR_PLAIN; bank 7 at
; SPR_DRAW_AT, past the pictures: river_raid.asm unpacks it there; render.asm's spr_draw puts
; bank 7 in and comes here): spr_tab's entries that are on, in its order, as spr_draw.asm's,
; each row's bytes moved right by the entry's shift as they are put: a byte's dots by
; display_hits' tables (HT_LO + s: the byte moved, HT_HI + s: what it leaves for the next; s 0:
; HT_IDENT, HT_ZERO), the spill in IYL, by OR (the jets by XOR; the tank: its mask by AND NOT,
; then its picture by OR). Nothing past the screen's edges: an object past the right one by
; .redge, the tank past either by .tke, the bullet's by .rbe. IX, IY spent

; a byte from BC moved (IXH's page) with the spill before it by op into the screen (HL), then
; its own spill (IXL's page) into IYL
	macro SP_BYTE op
	ld a,(bc)
	inc bc
	ld e,a
	ld d,ixh
	ld a,(de)
	or iyl
	op (hl)
	ld (hl),a
	inc l
	ld d,ixl
	ld a,(de)
	ld iyl,a
	endm
	macro SP_LAST op
	ld a,iyl
	op (hl)
	ld (hl),a
	endm
; (the tank's mask: its dots off)
	macro SP_MBYTE
	ld a,(bc)
	inc bc
	ld e,a
	ld d,ixh
	ld a,(de)
	or iyl
	cpl
	and (hl)
	ld (hl),a
	inc l
	ld d,ixl
	ld a,(de)
	ld iyl,a
	endm
	macro SP_MLAST
	ld a,iyl
	cpl
	and (hl)
	ld (hl),a
	endm
; back N bytes, a line down (the screen's), the next row at lbl while there are (IYH)
	macro SP_DOWN n, lbl
	if n
	ld a,l
	sub n
	ld l,a
	endif
	inc h
	ld a,h
	and 7
	jr nz,1F
	ld a,l
	add a,32
	ld l,a
	jr c,1F
	ld a,h
	sub 8
	ld h,a
1:	dec iyh
	jp nz,lbl
	jp .entry
	endm
; a single's row (2 bytes from BC) moved right by n (0..7) by op into the screen (HL): its 16
; dots with a third byte turned (DE, A), right (n < 5: O0 D, O1 E, O2 A) or left by 8 - n (A,
; D, E), the next row at lbl while there are (IYH)
	macro SP_ROW2 op, n, lbl
	ld a,(bc)
	if n
	ld d,a
	inc bc
	ld a,(bc)
	ld e,a
	inc bc
	xor a
	if n < 5
	rept n
	srl d
	rr e
	rra
	endr
	inc l				; (the third first: it is in A)
	inc l
	op (hl)
	ld (hl),a
	dec l
	ld a,e
	op (hl)
	ld (hl),a
	dec l
	ld a,d
	op (hl)
	ld (hl),a
	SP_DOWN 0, lbl
	else
	rept 8 - n
	sla e
	rl d
	rla
	endr
	op (hl)
	ld (hl),a
	inc l
	ld a,d
	op (hl)
	ld (hl),a
	inc l
	ld a,e
	op (hl)
	ld (hl),a
	SP_DOWN 2, lbl
	endif
	else
	inc bc
	op (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	op (hl)
	ld (hl),a
	SP_DOWN 1, lbl
	endif
	endm

; a double's row (3 bytes from BC) moved right by n (0..7) by OR into the screen (HL), 4
; bytes: its first 2 as a single's (D, E, A: AF' keeps the third's part), then the third
; (E, A right; A, D left by 8 - n), the next row at lbl while there are (IYH)
	macro SP_ROW3 n, lbl
	ld a,(bc)
	inc bc
	if n == 0
	or (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	or (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	or (hl)
	ld (hl),a
	SP_DOWN 2, lbl
	else
	ld d,a
	ld a,(bc)
	inc bc
	ld e,a
	xor a
	if n < 5
	rept n
	srl d
	rr e
	rra
	endr
	ex af,af'
	ld a,d
	or (hl)
	ld (hl),a
	inc l
	ld a,e
	or (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	ld e,a
	xor a
	rept n
	srl e
	rra
	endr
	ld d,a
	ex af,af'
	or e
	else
	rept 8 - n
	sla e
	rl d
	rla
	endr
	or (hl)
	ld (hl),a
	inc l
	ld a,d
	or (hl)
	ld (hl),a
	inc l
	ld a,(bc)
	inc bc
	ld d,0
	rept 8 - n
	add a,a
	rl d
	endr
	ex af,af'
	ld a,e
	or d
	ld d,a
	ex af,af'
	ld e,a
	ld a,d
	endif
	or (hl)
	ld (hl),a
	inc l
	ld a,e
	if n < 5
	ld a,d
	endif
	or (hl)
	ld (hl),a
	SP_DOWN 3, lbl
	endif
	endm

spr_draw7:
	xor a
	ld (sd_next),a
.entry	ld a,(sd_next)			; the next (spr_tab's order), those on
	ld l,a
	ld h,high spr_tab
1:	cp low (spr_tab + SPR_N * SE_SIZE)
	ret z
	ld c,(hl)			; (off: SE_ROW $FF)
	inc c
	jr nz,.on
	add a,SE_SIZE
	ld l,a
	jr 1B
.on	add a,SE_SIZE
	ld (sd_next),a
.drawn
	ifndef PN_RING_8000
	ld e,(hl)			; SE_ROW: DE its row's first byte (sd_rlo, sd_rhi) + SE_COL
	ld d,high sd_rlo
	inc l
	ld a,(hl)			; SE_ROWS
	ld iyh,a
	inc l
	ld a,(de)
	add a,(hl)			; SE_COL
	ld c,a
	inc d
	ld a,(de)
	ld d,a
	ld e,c
	else
	ld a,(hl)			; SE_ROW y: DE its row's first byte, (y5y4y3 000 + SE_COL,
	ld c,a				; 010y7y6 0y2y1y0)
	and $38
	add a,a
	add a,a
	ld e,a
	ld a,c
	and 7
	ld d,a
	ld a,c
	and $C0
	rrca
	rrca
	rrca
	or d
	or $40
	ifdef PN_TWO_SCREENS
.scr	or 0				; (pic_two.asm's: B $80)
	endif
	ld d,a
	inc l
	ld a,(hl)			; SE_ROWS
	ld iyh,a
	inc l
	ld a,e
	add a,(hl)			; SE_COL
	ld e,a
	endif
	inc l
	ld a,(hl)			; SE_LO: the shift (the bullet's: its first byte)
	ld (sp_s),a
	inc l
	ld a,(hl)			; SE_HI (the bullet's second)
	ld (sp_h),a
	inc l
	ld a,(hl)			; SE_W
	ld (sp_w),a
	inc l
	ld c,(hl)			; SE_PTR
	inc l
	ld b,(hl)
	ex de,hl			; HL: the screen
	cp 2
	jp z,.bl
	cp 5
	jp z,.tk
	ld a,b				; a player's (its picture: BC), an object's (B its map, + 4
	cp $C0				; the odd clock's; C its row)
	jr nc,.pic
	and 7
	add a,a
	add a,low sp_base
	ld e,a
	ld d,high sp_base
	ld a,b
	and 3
	add a,high sm_map1
	ld b,a
	ld a,(bc)			; its row's offset: the map's v, 2 v in o1's and o4's
	ld ixl,a
	ld ixh,0
	ld a,b
	cp high sm_map2
	jr z,1F
	add ix,ix
1:
	ld a,(de)			; + the base by the map
	add a,ixl
	ld c,a
	inc e
	ld a,(de)
	adc a,ixh
	ld b,a
.pic	ld a,l				; past the screen's right edge (from column 26 on; its bytes
	and 31				; a row: 2 a single's, 3 a double's, else 6, one more moved):
	cp 26				; .redge
	jr c,.fits
	ld a,(sp_w)
	ld d,2
	cp 4
	jr nz,1F
	ld d,3
1:	cp 7
	jr nz,1F
	ld d,6
1:	ld a,(sp_s)
	cp 1
	ccf
	ld a,d
	adc a,0
	ld e,a
	ld a,l
	and 31
	add a,e
	cp 33
	jr c,.fits
	ld a,l				; (.redge: its bytes past the edge, by OR, a jet's by XOR)
	or $E0
	add a,d
	ld (sp_n),a
	ld a,(sp_w)
	cp 1
	ld a,$B6			; (OR (HL))
	jr nz,1F
	ld a,$AE			; (XOR (HL))
1:	ld (.rop),a
	ld a,(sp_s)
	call .pages
	jp .redge
.fits	ld a,(sp_w)			; a single's (2 bytes a row), a double's (3): its shift's own
	ld de,sp_r2or			; code (by OR; the jets by XOR: seen on the bank, the bridge)
	cp 3
	jr z,1F
	ld de,sp_r3
	cp 4
	jr z,1F
	cp 1
	jr nz,2F
	ld de,sp_r2xor
1:	ld a,(sp_s)
	add a,a
	add a,e
	ld e,a
	ld a,(de)
	ld ixl,a
	inc e
	ld a,(de)
	ld ixh,a
	jp (ix)
2:	ld a,(sp_s)			; the others by the shift's pages
	call .pages
	jp .w6
.or0	SP_ROW2 or, 0, .or0
.or1	SP_ROW2 or, 1, .or1
.or2	SP_ROW2 or, 2, .or2
.or3	SP_ROW2 or, 3, .or3
.or4	SP_ROW2 or, 4, .or4
.or5	SP_ROW2 or, 5, .or5
.or6	SP_ROW2 or, 6, .or6
.or7	SP_ROW2 or, 7, .or7
.xor0	SP_ROW2 xor, 0, .xor0
.xor1	SP_ROW2 xor, 1, .xor1
.xor2	SP_ROW2 xor, 2, .xor2
.xor3	SP_ROW2 xor, 3, .xor3
.xor4	SP_ROW2 xor, 4, .xor4
.xor5	SP_ROW2 xor, 5, .xor5
.xor6	SP_ROW2 xor, 6, .xor6
.xor7	SP_ROW2 xor, 7, .xor7
.d0	SP_ROW3 0, .d0
.d1	SP_ROW3 1, .d1
.d2	SP_ROW3 2, .d2
.d3	SP_ROW3 3, .d3
.d4	SP_ROW3 4, .d4
.d5	SP_ROW3 5, .d5
.d6	SP_ROW3 6, .d6
.d7	SP_ROW3 7, .d7
.w6	ld iyl,0			; quadruple: 6
	rept 6
	SP_BYTE or
	endr
	SP_LAST or
	SP_DOWN 6, .w6
.bl	ld a,(sp_s)			; the bullet (SE_W 2): its row's 3 bytes made (SE_LO, SE_HI,
	ld d,a				; SE_PTR), every row's
	ld a,(sp_h)
	ld e,a
	ld a,l				; past the screen's right edge (its column 30, 31): those on it
	and 31				; only (B: 0 its first byte only)
	cp 30
	jr nc,.rbe
.rb	ld a,d
	or (hl)
	ld (hl),a
	inc l
	ld a,e
	or (hl)
	ld (hl),a
	inc l
	ld a,c
	or (hl)
	ld (hl),a
	dec l
	dec l
	SP_DOWN 0, .rb
.rbe	sub 31
	ld b,a
.rbr	ld a,d
	or (hl)
	ld (hl),a
	ld a,b
	or a
	jr z,1F
	inc l
	ld a,e
	or (hl)
	ld (hl),a
	dec l
1:	SP_DOWN 0, .rbr
.tk	ld a,h				; the tank (tk_make's: a row above its picture's, SE_ROW
	dec h				; its picture's; its rows a dot right: the shift less 1, 7 a
	and 7				; byte left)
	jr nz,1F
	ld a,l
	sub 32
	ld l,a
	jr c,1F
	ld a,h
	add a,8
	ld h,a
1:	ld a,l				; E: its first byte's column (255: left of the screen)
	and 31
	ld e,a
	ld a,(sp_s)
	dec a
	jp p,2F
	dec e
	ld a,7
	dec l
2:	call .pages
	ld a,e				; past the screen's edges (its 4 bytes a row: columns -1 to
	cp 29				; 31 on it): those on it only (.tke)
	jr c,.mk
	inc a				; (left: HL back at column 0, sp_tb's last 3)
	ld de,3 * 256 + low sp_tb + 1
	jr nz,4F
	inc l
	jr 5F
4:	cpl				; (right: its first 32 - its column)
	add a,33
	ld d,a
	ld e,low sp_tb
5:	ld (sp_o),de			; (sp_o, sp_k)
	jp .tke
.mk	call .tkrow
	SP_DOWN 0, .mk
; The tank's row (HL's): its mask's 3 bytes (AND NOT), then its picture's (OR); HL kept
.tkrow	ld iyl,0
	SP_MBYTE
	SP_MBYTE
	SP_MBYTE
	SP_MLAST
	ld a,l
	sub 3
	ld l,a
	ld iyl,0
	SP_BYTE or
	SP_BYTE or
	SP_BYTE or
	SP_LAST or
	ld a,l
	sub 3
	ld l,a
	ret
; The tank past an edge: each row made in sp_tb (.tkrow), sp_k bytes of it (from sp_o) from the
; screen and back
.tke	push hl
	push bc
	ld a,(sp_o)
	ld e,a
	ld d,high sp_tb
	ld bc,(sp_k)			; (sp_k, 0)
	ldir
	pop bc
	ld hl,sp_tb
	call .tkrow
	pop hl
	push hl
	push bc
	ex de,hl
	ld a,(sp_o)
	ld l,a
	ld h,high sp_tb
	ld bc,(sp_k)
	ldir
	pop bc
	pop hl
	SP_DOWN 0, .tke
; An object past the screen's right edge: each row's bytes (SP_BYTE's by the op) up to its last
; column, sp_n bytes not
.redge	push hl
	ld iyl,0
.rx	ld a,(bc)
	inc bc
	ld e,a
	ld d,ixh
	ld a,(de)
	or iyl
.rop	or (hl)
	ld (hl),a
	inc l
	ld d,ixl
	ld a,(de)
	ld iyl,a
	ld a,l
	and 31
	jr nz,.rx
	pop hl
	ld a,(sp_n)
	add a,c
	ld c,a
	jr nc,1F
	inc b
1:	SP_DOWN 0, .redge
; IXH, IXL: shift A's pages (0: the byte as it is, nothing left)
.pages	or a
	jr nz,1F
	ld ixh,HT_IDENT
	ld ixl,HT_ZERO
	ret
1:	add a,HT_LO
	ld ixh,a
	add a,HT_HI - HT_LO
	ld ixl,a
	ret

spr_draw7_end:

; spr_draw7's tables and variables (river_raid.asm: past pic_two.asm, in a page)
	macro SPR_PLAIN_TABLES
	if low $ > $100 - 96
	ds $100 - low $
	endif
; an object's picture by its map (B mod 8: 0 single, 4 its odd clock's, 1 double, 2 quadruple)
sp_base:	dw u1, u2, u4, 0, u1 + O1_N * 2, u2, u4, 0
sp_r3:		dw spr_draw7.d0, spr_draw7.d1, spr_draw7.d2, spr_draw7.d3
	dw spr_draw7.d4, spr_draw7.d5, spr_draw7.d6, spr_draw7.d7
sp_r2or:	dw spr_draw7.or0, spr_draw7.or1, spr_draw7.or2, spr_draw7.or3
	dw spr_draw7.or4, spr_draw7.or5, spr_draw7.or6, spr_draw7.or7
sp_r2xor:	dw spr_draw7.xor0, spr_draw7.xor1, spr_draw7.xor2, spr_draw7.xor3
	dw spr_draw7.xor4, spr_draw7.xor5, spr_draw7.xor6, spr_draw7.xor7
	assert high sp_base == high $
	assert high sp_base == high (sp_base + 15)
sp_s:		ds 1			; the entry's shift (the bullet's first byte),
sp_h:		ds 1			; its SE_HI,
sp_w:		ds 1			; its width
sp_n:		ds 1			; an object past the right edge (.redge): its bytes past it;
sp_o:		ds 1			; the tank past an edge (.tke): its bytes in sp_tb from here,
sp_k:		ds 1			; their count,
		db 0			; (sp_k's high byte: LDIR's BC)
sp_tb:		ds 4			; its row made
	assert high sp_tb == high (sp_tb + 3)
	endm
