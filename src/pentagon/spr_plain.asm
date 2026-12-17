; The sprites over the river with their pictures not moved (cfg.inc's PN_SPR_PLAIN; bank 7 at
; SPR_DRAW_AT, past the pictures: river_raid.asm unpacks it there; render.asm's spr_draw puts
; bank 7 in and comes here): spr_tab's entries that are on, in its order, as spr_draw.asm's,
; each row's bytes moved right by the entry's shift as they are put: a byte's dots by
; display_hits' tables (HT_LO + s: the byte moved, HT_HI + s: what it leaves for the next; s 0:
; HT_IDENT, HT_ZERO), the spill in IYL, by OR (the jets by XOR; the tank: its mask by AND NOT,
; then its picture by OR). IX, IY spent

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
	inc l				; only those whose last row is in the rows drawn now (spr_rows.asm's
	ld a,(hl)			; window, as spr_draw.asm's)
	dec l
	add a,c
	ld c,a
	ld a,(sd_wlo)			; (its window in bank 2: pic_draw and sd_stub set it with bank 7
	ld b,a				; not in)
	ld a,c
	sub b
	jr c,.entry
	ld c,a
	ld a,(sd_wspan)
	ld b,a
	ld a,c
	cp b
	jr nc,.entry
.drawn	ld e,(hl)			; SE_ROW: DE its row's first byte (sd_rlo, sd_rhi) + SE_COL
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
	ld a,(bc)			; its row's offset: the map's, its high byte 3 pages on
	ld ixl,a
	ld a,b
	add a,3
	ld b,a
	ld a,(bc)
	ld ixh,a
	ld a,(de)			; + the base by the map
	add a,ixl
	ld c,a
	inc e
	ld a,(de)
	adc a,ixh
	ld b,a
.pic	ld a,(sp_s)			; the shift's pages
	call .pages
	ld a,(sp_w)
	cp 3
	jp z,.w2
	cp 4
	jp z,.w3
	cp 7
	jp z,.w6
.x2	ld iyl,0			; single by XOR (the jets: seen on the bank, the bridge)
	SP_BYTE xor
	SP_BYTE xor
	SP_LAST xor
	SP_DOWN 2, .x2
.w2	ld iyl,0			; single: 2 bytes a row
	SP_BYTE or
	SP_BYTE or
	SP_LAST or
	SP_DOWN 2, .w2
.w3	ld iyl,0			; double: 3
	SP_BYTE or
	SP_BYTE or
	SP_BYTE or
	SP_LAST or
	SP_DOWN 3, .w3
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
1:	ld a,(sp_s)
	dec a
	jp p,2F
	ld a,7
	dec l
2:	call .pages
.mk	ld iyl,0			; its mask's 3 bytes (AND NOT), then its picture's (OR)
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
	SP_DOWN 3, .mk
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

	if low $ > $F0
	ds $100 - low $
	endif
; an object's picture by its map (B mod 8: 0 single, 4 its odd clock's, 1 double, 2 quadruple)
sp_base:	dw u1, u2, u4, 0, u1 + O1_N * 2, 0, 0, 0
	assert high sp_base == high (sp_base + 15)
sp_s:		ds 1			; the entry's shift (the bullet's first byte),
sp_h:		ds 1			; its SE_HI,
sp_w:		ds 1			; its width
spr_draw7_end:
