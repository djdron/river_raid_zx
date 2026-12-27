; C, V (read_input's pal_toggle): the other palette, as the C++ port's: pal_sel's from the four
; (pal_tables, the start's page INIT_PAGE) into palette_lo by the DMA, then the CRAM entries set from it at the start set again:
; the panel's black characters (group 7), the scrolling line's (4: 2), the needle, the logo's
; rows, palette 3's 14 and 15, the tank, the objects' (op_bankc), the bank's (bank_cols); the
; rest each frame's (apply, pf_colours). In the work page past its buffers (at $6000-$7FFF
; always; page $C000 full)
pal_switch:
	ld hl,pal_toggle
	ld a,(pal_sel)
	xor (hl)
	and 3
	ld (pal_sel),a
	ld (hl),0
	add a,a				; (512 bytes each)
	add a,high pal_tables
	ld e,a
	call dma_wait			; (a reset's clearing)
	ld bc,DMASADDRX			; from INIT_PAGE's
	ld a,INIT_PAGE
	out (c),a
	dec b
	ld a,e
	out (c),a
	dec b
	xor a
	out (c),a
	ld bc,DMADADDRX			; to palette_lo
	ld a,HIGH_PAGE
	out (c),a
	dec b
	ld a,high (palette_lo - $C000)
	out (c),a
	dec b
	xor a
	out (c),a
	ld bc,DMANUM			; one burst of 256 words
	out (c),a
	ld bc,DMALEN
	dec a
	out (c),a
	ld bc,DMACTRL			; RAM to RAM (DDEV 1, W/R 0)
	ld a,$01
	out (c),a
	call dma_wait
1:	ld hl,.list			; the panel's, the tank's: group, entry, colour
2:	ld a,(hl)
	inc a
	jr z,3F
	dec a
	inc hl
	ld b,(hl)
	inc hl
	ld e,(hl)
	inc hl
	call cram_set
	jr 2B
3:	ld hl,ROM_LOGO_COLOURS + 6	; the logo's rows (panel_init's)
	ld b,1
4:	ld e,(hl)
	dec hl
	ld a,LOGO_PAL
	call cram_set
	inc b
	ld a,b
	cp 8
	jr c,4B
	ld c,0				; the objects' (sprite_pics' op_pal)
5:	ld hl,op_bankn
	ld a,l
	add a,c
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld a,(hl)
	or a
	jr z,7F
	ld d,a
	ld a,c
	add a,a
	add a,a
	add a,a
	add a,a
	ld hl,op_bankc
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld b,0
6:	inc hl
	inc b
	ld e,(hl)
	ld a,c
	add a,OBJ_PAL_A
	call cram_set
	dec d
	jr nz,6B
7:	inc c
	ld a,c
	cp 2
	jr c,5B
	ld a,(bank_n)			; the bank's (bank_new's: entries 1, then 9..)
	or a
	ret z
	ld d,a
	ld hl,bank_cols
	ld b,1
8:	ld e,(hl)
	inc hl
	xor a
	call cram_set
	ld a,b
	cp 2
	jr nc,9F
	ld b,9 - 1
9:	inc b
	dec d
	jr nz,8B
	ret
.list	db CHARS_PAL + 3,1,$00, CHARS_PAL,2,$0C, NEEDLE_PAL,1,$1E, 3,14,$00, 3,15,$06, TANK_PAL,1,$00
	db $FF
