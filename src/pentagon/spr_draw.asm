; spr_draw (assembled into bank 4's image, river_raid.asm; colour.asm's at_install puts it at
; SPR_DRAW_AT, over the cartridge's 6502 code, not used)
; (spr_draw's) HL a line down on the screen, then the next row (lbl) while there are (IYL)
	macro SD_ROW lbl
	inc h				; (past a character's last: SD_DOWN's rest)
	ld a,h
	and 7
	jr z,1F
2:	dec iyl
	jp nz,lbl
	jp .entry
1:	ld a,l
	add a,32
	ld l,a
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
; at lbl
	macro SD_NX lbl
	ld a,c
	or a
	jp z,.end
	ld a,l				; (SD_ROW's: the next character's)
	add a,32
	ld l,a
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
	cp low (spr_tab + SPR_N * SE_SIZE)
	ret z
	ld l,a
	add a,SE_SIZE
	ld (sd_next),a
	ld h,high spr_tab
	ld a,(hl)
	inc a
	jr z,.entry
.on	ld e,(hl)			; SE_ROW: DE its row's first byte (sd_rlo, sd_rhi) + SE_COL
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
.x3	SD_PUT xor			; single by XOR: 3 bytes a row
	inc l
	SD_PUT xor
	inc l
	SD_PUT xor
	dec l
	dec l
	SD_ROW .x3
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
	SD_CNT				; read, not used)
	ld sp,ix
.a3	pop de
	SD_OR e
	inc l
	SD_OR d
	inc l
	pop de
	SD_OR e
	dec l
	dec l
	inc h
	djnz .b3
	SD_NX .b3
.b3	SD_OR d
	inc l
	pop de
	SD_OR e
	inc l
	SD_OR d
	dec l
	dec l
	inc h
	djnz .a3
	SD_NX .a3
.w4	ld ixl,c			; double: 4, by POP
	ld ixh,b
	SD_CNT
	ld sp,ix
.a4	pop de
	SD_OR e
	inc l
	SD_OR d
	inc l
	pop de
	SD_OR e
	inc l
	SD_OR d
	dec l
	dec l
	dec l
	inc h
	djnz .a4
	SD_NX .a4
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
	SD_ROW .w7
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
	SD_ROW .rb
; (.on's) an object's picture's place: its map's (B: + 4 the odd clock's, C: its row) the row's
; offset (sm_map1, 2, 4 and their high bytes + 3 pages: 3 j, 4 j, 7 j), + sd_base's by the size,
; the parity and the shift (IXL: SE_LO): (B mod 8) 8 + s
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

spr_draw_end:
