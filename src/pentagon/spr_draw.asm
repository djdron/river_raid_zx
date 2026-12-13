; (spr_draw's .on) an object's picture's place: its map's (B: + 4 the odd clock's, C: its row)
; the row's offset (sm_map1, 2, 4 and their high bytes + 3 pages: 3 j, 4 j, 7 j), + sd_base's
; by the size, the parity and the shift (IXL: SE_LO): (B mod 8) 8 + s (at SD_AT: in a page)
sd_base:
.n = 0
	dup 64
	if (.n >> 3) == 0 || (.n >> 3) == 4
	dw o1 + ((.n >> 5) * 8 + (.n & 7)) * O1_N * 3
	elseif (.n >> 3) == 1 || (.n >> 3) == 5
	dw o2 + (.n & 7) * O2_N * 4
	elseif (.n >> 3) == 2 || (.n >> 3) == 6
	dw o4 + (.n & 7) * O4_N * 7
	else
	dw 0
	endif
.n = .n + 1
	edup
	assert low sd_base <= $80

; spr_draw (assembled into bank 4's image, river_raid.asm; sd_install puts it at SD_AT in
; banks TK_BANK, PL_BANK and SPR_BANK: the same code in whichever it switches to)
; (spr_draw's) HL a line down on the screen, then the next row (lbl) while there are (IYL);
; L K past the row's first byte (its rows by turns left to right and back: as from that one,
; 8 bits)
	macro SD_ROW lbl, K
	inc h				; (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,1F
2:	dec iyl
	jp nz,lbl
	jp .entry
1:	ld a,l
	if K
	sub K
	endif
	add a,32
	ld l,a
	rept K
	inc l				; (the carry kept)
	edup
	jr c,2B
	ld a,h
	sub 8
	ld h,a
	jr 2B
	endm
; (spr_draw's) a byte from BC by op into the screen (HL)
	macro SD_PUT op
	ld a,(bc)
	inc bc
	op (hl)
	ld (hl),a
	endm
; (.w3's, .w4's) B: the rows in the first character (to its end: 8 - H mod 8, or all: IYL), C:
; those left
	macro SD_CNT
	ld a,h
	or $F8
	neg
	ld b,a
	ld a,iyl
	sub b
	ld c,a
	jr nc,1F
	add a,b
	ld b,a
	ld c,0
1:
	endm
; (.w3's, .w4's) a character's rows done (B): the next's (C left; none: the next entry), then on
; at lbl (L K past the row's first byte: SD_ROW's)
	macro SD_NX lbl, K
	ld a,c
	or a
	jp z,.end
	ld a,l				; (SD_ROW's: the next character's)
	if K
	sub K
	endif
	add a,32
	ld l,a
	rept K
	inc l
	edup
	jr c,1F
	ld a,h
	sub 8
	ld h,a
1:	ld a,c
	ld b,8
	sub b
	ld c,a
	jp nc,lbl
	add a,b
	ld b,a
	ld c,0
	jp lbl
	endm
	macro SD_OR r
	ld a,r
	or (hl)
	ld (hl),a
	endm
	macro SD_MASK
	pop de
	ld a,(hl)
	and e
	or d
	ld (hl),a
	endm
; Each entry that is on (in spr_tab's order) into the screen by OR (SE_W 1: a single one
; by XOR: white on black), the screen's addresses' high bytes + A ($80: B): its rows' bytes
; one after another (3, 4, 7 a row, made moved), each with its bank in (an object's: SPR_BANK, its place by its map; a player's:
; PL_BANK). IX, IY spent
spr_draw:
	ld (sd_sp),sp			; (.w3, .w4, .m3: their data by POP, the interrupts off)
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
	ld e,(hl)			; SE_ROW: DE its row's first byte (sd_rlo, sd_rhi) + SE_COL
	ld d,high sd_rlo
	inc l
	ld a,(hl)			; SE_ROWS
	ld iyl,a
	inc l
	ld a,(de)
	add a,(hl)			; SE_COL
	ld c,a
	inc d
	ld a,(de)
	ld d,a
	ld e,c
	inc l
	ld a,(hl)			; SE_LO, SE_HI
	ld ixl,a
	inc l
	ld a,(hl)
	ld ixh,a
	inc l
	ld a,(hl)			; SE_W (IYH)
	ld iyh,a
	inc l				; (SE_PTR)
	cp 2				; (the bullet: its row in IX, C)
	jr z,.bl
	cp 5				; (the tank: TK_BANK's)
	ld a,TK_BANK | ROM_48
	jr z,.tk
	inc l				; BC: an object's place by its map (SPR_BANK in); a player's
	ld a,(hl)			; (PL_BANK in)
	cp high $C000
	ld a,PL_BANK | ROM_48
	jr nc,.pl
	ld a,SPR_BANK | ROM_48
	ld bc,P7FFD
	out (c),a
	ld b,(hl)
	dec l
	ld c,(hl)
	ld a,b				; (sd_base's: its word's)
	and 7
	add a,a
	add a,a
	add a,a
	or ixl
	add a,a
	ld ixh,a
	ld a,b				; BC: its row's offset (the map's)
	and 3
	add a,high sm_map1
	ld h,a
	ld l,c
	ld c,(hl)
	ld a,h
	add a,3
	ld h,a
	ld b,(hl)
	ld a,ixh			; + its base
	add a,low sd_base
	ld l,a
	ld h,high sd_base
	ld a,(hl)
	inc l
	ld h,(hl)
	ld l,a
	add hl,bc
	ld b,h
	ld c,l
	jr .go
.bl	ld c,(hl)			; (the bullet's SE_PTR)
	inc l
	ld b,(hl)
	jr .go
.pl	ld bc,P7FFD			; (A: the bank)
	out (c),a
	ld b,(hl)
	dec l
	ld c,(hl)
	jr .go
.tk	ld bc,P7FFD
	out (c),a
	ld c,(hl)
	inc l
	ld b,(hl)
	ld a,d				; (its mask's first row a line up: SE_ROW its picture's)
	dec d
	and 7
	jr nz,.go
	ld a,e
	sub 32
	ld e,a
	jr c,.go
	ld a,d
	add a,8
	ld d,a
.go	ld h,d				; HL: its first byte on the screen
	ld l,e
	ld a,iyh
	cp 3
	jp z,.w3
	cp 5
	jp z,.m3
	cp 4
	jp z,.w4
	cp 7
	jp z,.w7
	cp 2
	jp z,.b1
.x3	bit 0,c				; single by XOR: 3 bytes a row, its rows by turns left to
	jr z,.x3f			; right and back (shapes_make's zz_make: its odd rows the
	inc l				; other way round; the first row's by its place's bit 0)
	inc l
	jr .x3r
.x3f	SD_PUT xor
	inc l
	SD_PUT xor
	inc l
	SD_PUT xor
	SD_ROW .x3r, 2
.x3r	SD_PUT xor
	dec l
	SD_PUT xor
	dec l
	SD_PUT xor
	SD_ROW .x3f, 0
.m3	ld (sd_sp),sp			; the tank: its mask by AND, its picture by OR (tk_make's: 3
	ld ixl,c			; bytes a row, each its mask's then its picture's: POP DE,
	ld ixh,b			; the interrupts off)
	ld sp,ix
.mr	SD_MASK
	inc l
	SD_MASK
	inc l
	SD_MASK
	dec l
	dec l
	inc h				; (SD_ROW's, the stack back at the end)
	ld a,h
	and 7
	jr z,1F
2:	dec iyl
	jp nz,.mr
	ld sp,(sd_sp)
	jp .entry
1:	ld a,l
	add a,32
	ld l,a
	jr c,2B
	ld a,h
	sub 8
	ld h,a
	jr 2B
.w3	ld ixl,c			; single: 3 bytes a row, by POP (2 rows 3 words: .a3 the
	ld ixh,b			; first's, .b3 the second's; the last row's word past them
	SD_CNT				; read, not used), by turns left to right (.a3f, .b3f) and
	ld sp,ix			; back (.a3r, .b3r): its first row's way by its place's bit 0
	ld a,ixl
	rra
	jr nc,.a3f
	inc l
	inc l
	jp .a3r
.a3f	pop de
	SD_OR e
	inc l
	SD_OR d
	inc l
	pop de
	SD_OR e
	inc h
	djnz .b3r
	SD_NX .b3r, 2
.b3r	SD_OR d
	dec l
	pop de
	SD_OR e
	dec l
	SD_OR d
	inc h
	djnz .a3f
	SD_NX .a3f, 0
.a3r	pop de
	SD_OR e
	dec l
	SD_OR d
	dec l
	pop de
	SD_OR e
	inc h
	djnz .b3f
	SD_NX .b3f, 0
.b3f	SD_OR d
	inc l
	pop de
	SD_OR e
	inc l
	SD_OR d
	inc h
	djnz .a3r
	SD_NX .a3r, 2
.w4	ld ixl,c			; double: 4, by POP, by turns too (its place's bit 2)
	ld ixh,b
	SD_CNT
	ld sp,ix
	ld a,ixl
	and 4
	jr z,.a4f
	inc l
	inc l
	inc l
	jr .a4r
.a4f	pop de
	SD_OR e
	inc l
	SD_OR d
	inc l
	pop de
	SD_OR e
	inc l
	SD_OR d
	inc h
	djnz .a4r
	SD_NX .a4r, 3
.a4r	pop de
	SD_OR e
	dec l
	SD_OR d
	dec l
	pop de
	SD_OR e
	dec l
	SD_OR d
	inc h
	djnz .a4f
	SD_NX .a4f, 0
.end	ld sp,(sd_sp)
	jp .entry
.w7	SD_PUT or			; quadruple: 7
	rept 6
	inc l
	SD_PUT or
	endr
	ld a,l
	sub 6
	ld l,a
	SD_ROW .w7, 0
.b1	ld d,ixl			; the bullet (SE_W 2): its row's 3 bytes made (bl_tab's: SE_LO,
	ld e,ixh			; SE_HI, SE_PTR), every row's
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
	SD_ROW .rb, 0
spr_draw_end:
	assert sd_base == SD_AT
