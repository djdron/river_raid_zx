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
; Each entry that is on (by their rows: sd_order) into the screen by OR (SE_W 1: a single one
; by XOR: white on black), the screen's addresses' high bytes + A ($80: B): its rows' bytes
; one after another (3, 4, 7 a row, made moved), each with its bank in (an object's: SPR_BANK, its place by its map; a player's:
; PL_BANK). IX, IY spent
spr_draw:
	ld (sd_sp),sp			; (.w3, .w4, .m3: their data by POP, the interrupts off)
	ld hl,sd_order
	ld (sd_next),hl
.entry	ld hl,(sd_next)			; the next by its rows (sd_order: render.asm's pic_sort)
	ld a,(hl)
	inc l
	ld (sd_next),hl
	cp $FF
	ret z
	ld l,a
	ld h,high spr_tab
.on	ld a,(hl)			; SE_ROW
	ld b,a				; E: its byte, its row's (010y7y6 0y2y1y0, y5y4y3 + the
	and $38				; column) low byte
	add a,a
	add a,a
	inc l
	ld c,(hl)			; SE_ROWS
	ld iyl,c
	inc l
	add a,(hl)			; SE_COL
	ld e,a
	ld a,b				; D: its high byte (screen A's $40 in)
	and $C0
	rrca
	rrca
	rrca
	ld d,a
	ld a,b
	and 7
	or d
	or $40
	ld d,a
	inc l
	ld a,(hl)			; SE_LO, SE_HI
	ld ixl,a
	inc l
	ld a,(hl)
	ld ixh,a
	inc l
	ld a,(hl)			; SE_W
	ld (sd_w),a
	inc l
	ld c,(hl)			; SE_PTR
	inc l
	ld b,(hl)
	cp 2				; (the bullet: its row in IX, C)
	jr z,.go
	cp 5				; (the tank: TK_BANK's)
	jr z,.tk
	ld a,b				; BC: an object's place by its map (SPR_BANK in); a player's
	cp high $C000			; (PL_BANK in)
	jr nc,.pl
	BANK_BC SPR_BANK
	call .place
	jr .go
.pl	BANK_BC PL_BANK
	jr .go
.tk	BANK_BC TK_BANK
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
	ld a,(sd_w)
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
; An object's picture (C: its row, B: its map, + 4 the odd clock's) into BC: o1 + 3 j by its
; parity and shift (IXL: SE_LO), o2 + 4 j, o4 + 7 j by its shift. DE kept
.place	push de
	ld a,b
	and 3
	add a,high sm_map1
	ld h,a
	ld l,c
	ld e,(hl)			; (the map's: j)
	ld d,0
	ld h,d
	ld l,e
	sub high sm_map1		; (A: the size)
	jr z,.p1
	dec a
	jr z,.p2
	add hl,hl			; quadruple: 7 j, by s
	add hl,de
	add hl,hl
	add hl,de
	ld de,.t4
	jr .adds
.p2	add hl,hl			; double: 4 j, by s
	add hl,hl
	ld de,.t2
.adds	ld a,ixl
	jr .add
.p1	add hl,hl			; single: 3 j, by 8 p + s
	add hl,de
	ld a,ixl
	bit 2,b
	jr z,1F
	or 8
1:	ld de,.t1
.add	ex de,hl			; + the A-th word at DE
	add a,a
	add a,l
	ld l,a
	jr nc,1F
	inc h
1:	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	add hl,de
	ld b,h
	ld c,l
	pop de
	ret
.t1
.n = 0
	dup 16
	dw o1 + .n * O1_N * 3
.n = .n + 1
	edup
.t2
.n = 0
	dup 8
	dw o2 + .n * O2_N * 4
.n = .n + 1
	edup
.t4
.n = 0
	dup 8
	dw o4 + .n * O4_N * 7
.n = .n + 1
	edup

spr_draw_end:
