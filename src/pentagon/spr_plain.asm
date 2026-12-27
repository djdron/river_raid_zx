; The sprites over the river with their pictures not moved (cfg.inc's PN_SPR_PLAIN; bank 7 at
; SPR_DRAW_AT, past the pictures: river_raid.asm unpacks it there; render.asm's spr_draw puts
; bank 7 in and comes here): spr_tab's entries that are on, in its order, as spr_draw.asm's,
; each row moved right by the entry's shift as it is put, the interrupts off, SP on the
; picture (POP): a single's and a jet's row (2 bytes) and a double's (3) moved in registers
; (SP_ROW2, SP_ROW3), a quadruple's (6) by display_hits' tables (HT_LO + s: the byte moved,
; HT_HI + s: what it leaves for the next; the spill in IYL: SP_BYTE, SP_QB), the tank's (its
; mask, its picture) in registers by its step chains; by OR (the jets by XOR; the tank: its mask
; by AND NOT, then its picture by OR). Nothing past the screen's edges: an object past the right
; one by .redge, the tank past either by its bytes on the screen only, the bullet's by .rbe.
; IX, IY spent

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
	ifdef PN_48K			; (the 48K's: the next row after co_yield, main48.asm's: the river's
	jp z,.entry			; rows first, 2 at a time: back before an even row; its DE kept:
	bit 0,h				; the bullet's)
	jp nz,lbl
	push de
	call co_yield
	pop de
	jp lbl
	else
	jp nz,lbl
	jp .entry
	endif
	endm
; (singles', doubles': their pictures by POP, SP on them, the interrupts off) back N bytes, a
; line down: the next row at lbl while the character's (B), else .nx (the next character's: C
; rows more)
	macro SP_NEXT n, lbl
	rept n
	dec l
	endr
	inc h
	ifdef PN_48K			; (the 48K's: IYH, IYL for B, C; the next row read by .rd)
	dec iyh
	jp nz,.rd
	else
	djnz lbl
	endif
	jp .nx
	endm
; (the 48K's: no POP, the interrupts on: a row's first 2 bytes into E, D from BC by .rd, then
; its code: IX)
	macro SP_POPDE
	ifndef PN_48K
	pop de
	endif
	endm
	ifdef PN_48K
TK_SPO		equ 2			; (.tksp's: its operand, the tank's picture)
	else
TK_SPO		equ 1
	endif
	macro SP_THIRD
	ifdef PN_48K
	ld a,(bc)
	inc bc
	else
	dec sp
	pop af
	endif
	endm
; a single's row (2 bytes by POP: E the left, D the right) moved right by n (0..7) by op into
; the screen (HL): its 16 dots with a third byte turned (E, D, A), right (n < 5: O0 E, O1 D, O2
; A) or left by 8 - n (A, E, D), the next row at lbl while there are
	macro SP_ROW2 op, n, lbl
	SP_POPDE
	if n
	xor a
	if n < 5
	rept n
	srl e
	rr d
	rra
	endr
	inc l				; (the third first: it is in A)
	inc l
	op (hl)
	ld (hl),a
	dec l
	ld a,d
	op (hl)
	ld (hl),a
	dec l
	ld a,e
	op (hl)
	ld (hl),a
	SP_NEXT 0, lbl
	else
	rept 8 - n
	sla d
	rl e
	rla
	endr
	op (hl)
	ld (hl),a
	inc l
	ld a,e
	op (hl)
	ld (hl),a
	inc l
	ld a,d
	op (hl)
	ld (hl),a
	SP_NEXT 2, lbl
	endif
	else
	ld a,e
	op (hl)
	ld (hl),a
	inc l
	ld a,d
	op (hl)
	ld (hl),a
	SP_NEXT 1, lbl
	endif
	endm

; a double's row (3 bytes: E, D by POP, then A by DEC SP, POP AF) moved right by n (0..7) by OR
; into the screen (HL), 4 bytes: its first 2 as a single's (AF' keeps the third's part), then
; the third, the next row at lbl while there are
	macro SP_ROW3 n, lbl
	SP_POPDE
	if n == 0
	ld a,e
	or (hl)
	ld (hl),a
	inc l
	ld a,d
	or (hl)
	ld (hl),a
	inc l
	SP_THIRD
	or (hl)
	ld (hl),a
	SP_NEXT 2, lbl
	else
	xor a
	if n < 5
	rept n
	srl e
	rr d
	rra
	endr
	ex af,af'			; (O2's left part)
	ld a,e
	or (hl)
	ld (hl),a
	inc l
	ld a,d
	or (hl)
	ld (hl),a
	inc l
	SP_THIRD			; (the third)
	ld e,a
	xor a
	rept n
	srl e
	rra
	endr
	ld d,a				; (O3)
	ex af,af'
	or e
	or (hl)
	ld (hl),a
	inc l
	ld a,d
	else
	rept 8 - n
	sla d
	rl e
	rla
	endr
	or (hl)
	ld (hl),a
	inc l
	ld a,e
	or (hl)
	ld (hl),a
	inc l
	SP_THIRD			; (the third)
	ld e,0
	rept 8 - n
	add a,a
	rl e
	endr
	ex af,af'			; (O3)
	ld a,d
	or e
	or (hl)
	ld (hl),a
	inc l
	ex af,af'
	endif
	or (hl)
	ld (hl),a
	SP_NEXT 3, lbl
	endif
	endm

	ifdef PN_48K
; HL's entry (on) alone, the interrupts on (render48.asm's rv_draw; its pictures read without POP)
spr_one:
	ld (sd_sp),sp
	ld a,l
	add a,SE_SIZE
	ld (sd_next),a
	ld (sd_end),a
	jp spr_draw7.drawn
	endif
spr_draw7:
	ld a,i				; (the interrupts off: the pictures by POP; on again at the
	ld a,$FB			; end if they were: EI, else NOP)
	jp pe,1F
	xor a
1:	ld (.ei),a
	di
	ld (sd_sp),sp
	ifdef PN_48K			; (the 48K's: from sd_next to sd_end, those on whose keys (last
.entry	ld a,(sd_end)			; row + 2) are below sd_lim; the first not: stops, sd_next
	ld b,a				; there; render48.asm's rv_draw)
	ld a,(sd_next)
	ld h,high spr_tab
1:	cp b
	jp z,.ei
	ld l,a
	ld a,(hl)
	inc a
	jr z,2F
	inc l
	add a,(hl)
	dec l
	ld c,a
	ld a,(sd_lim)
	cp c
	jp c,.ei
	jp z,.ei
	ld a,l
	add a,SE_SIZE
	ld (sd_next),a
	jr 3F
2:	ld a,l
	add a,SE_SIZE
	ld (sd_next),a
	jr 1B
3:
	else
	xor a
	ld (sd_next),a
.entry	ld a,(sd_next)			; the next (spr_tab's order), those on
	ld l,a
	ld h,high spr_tab
1:	cp low (spr_tab + SPR_N * SE_SIZE)
	jp z,.ei
	ld c,(hl)			; (off: SE_ROW $FF)
	inc c
	jr nz,.on
	add a,SE_SIZE
	ld l,a
	jr 1B
.on	add a,SE_SIZE
	ld (sd_next),a
	endif
.drawn
	ifdef PN_RING_C000		; (none such: the rows by table)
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
	ifdef PN_48K			; the odd clock's; C its row; sp_set's: below $80); the 48K's
	cp $80				; players' in page $8000
	else
	cp $C0
	endif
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
	ifndef PN_48K
	ld (.nxj + 1),ix		; (.nx: on there)
	endif
	ld a,h				; B: its rows in the first character (to its end: 8 - H
	or $F8				; mod 8, or all), C: those after; SP: its picture (BC)
	neg
	ld d,a
	ld a,iyh
	sub d
	jr nc,3F
	ld d,iyh
	xor a
3:
	ifdef PN_48K
	ld iyh,d			; (BC: its picture)
	ld iyl,a
	jp .rd1
	else
	ld e,a
	ld iyl,c
	ld iyh,b
	ld sp,iy
	ld b,d
	ld c,e
	jp (ix)
	endif
2:	ld a,(sp_s)			; the others by the shift's pages, their rows by POP
	call .pages
	ifndef PN_48K
	ld (.w6sp + 1),bc
.w6sp	ld sp,0
	endif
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
	macro SP_QB r			; (.w6's) SP_BYTE's from R
	ld e,r
	ld d,ixh
	ld a,(de)
	or iyl
	or (hl)
	ld (hl),a
	inc l
	ld d,ixl
	ld a,(de)
	ld iyl,a
	endm
.w6	ld iyl,0			; quadruple: 6 (by POP BC; the 48K's from BC)
	ifdef PN_48K
	rept 6
	SP_BYTE or
	endr
	else
	rept 3
	pop bc
	SP_QB c
	SP_QB b
	endr
	endif
	SP_LAST or
	ld a,l
	sub 6
	ld l,a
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
	ifdef PN_48K
	jp z,.entry
	bit 0,h
	jp nz,.w6
	call co_yield
	jp .w6
	else
	jp nz,.w6
	ld sp,(sd_sp)
	jp .entry
	endif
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
2:	ld (sp_s),a
	ld a,e				; past the screen's edges (its 4 bytes a row: columns -1 to
	cp 29				; 31 on it): its bytes on it only (D: its row in .tktab, 0 all
	ld d,0				; on it, 8 left of it: HL at column 0, its bytes 1-3; 16, 24,
	jr c,3F				; 32 right: 1, 2, 3 on it, L at column 31)
	inc a
	jr nz,4F
	inc l
	ld d,8
	jr 3F
4:	cpl				; (34 - (column + 1)) 8
	add a,35
	add a,a
	add a,a
	add a,a
	ld d,a
	ld a,l
	or 31
	ld l,a
3:	ld (.tksp + TK_SPO),bc		; its rows by POP (mask m0 m1 m2, picture p0 p1 p2 a row),
	ld a,d				; moved right by n < 5 (.tkr: the shift's steps from .tsrm,
	add a,low .tktab		; .tsrp: 7 bytes each, 4 - n of them skipped), else left by
	ld e,a				; 8 - n (.tkl: .tslm, .tslp, n - 5 skipped); the steps' ends
	ld d,high .tktab		; to the stores by D (.tktab's)
	ld a,(sp_s)
	cp 5
	jr nc,2F
	cpl
	add a,5
	ld c,a
	add a,a
	add a,a
	add a,a
	sub c
	ld c,a
	add a,low .tsrm
	ld (.tkrc + 1),a
	ld a,c
	add a,low .tsrp
	ld (.tkrp + 1),a
	push hl
	ex de,hl
	ld e,(hl)
	inc l
	ld d,(hl)
	inc l
	ld (.tsrmj + 1),de
	ld e,(hl)
	inc l
	ld d,(hl)
	ld (.tsrpj + 1),de
	pop hl
	ld ix,.tkr
	jr 3F
2:	sub 5
	ld c,a
	add a,a
	add a,a
	add a,a
	sub c
	ld c,a
	add a,low .tslm
	ld (.tklc + 1),a
	ld a,c
	add a,low .tslp
	ld (.tklp + 1),a
	push hl
	ex de,hl
	ld a,l
	add a,4
	ld l,a
	ld e,(hl)
	inc l
	ld d,(hl)
	inc l
	ld (.tslmj + 1),de
	ld e,(hl)
	inc l
	ld d,(hl)
	ld (.tslpj + 1),de
	pop hl
	ld ix,.tkl
3:	ld (.tkj + 1),ix
	ifdef PN_48K			; (the 48K's: from IX, (IX + 0..5) a row)
	ld (.tkgo + 1),ix
.tksp	ld ix,0
.tkgo	jp 0
	else
.tksp	ld sp,0
	jp (ix)
	endif

	macro TK_MASK r			; (the tank's mask: its dots off)
	ld a,r
	cpl
	and (hl)
	ld (hl),a
	endm
	macro TK_POP4
	ifdef PN_48K
	ld e,(ix + 0)
	ld d,(ix + 1)
	ld c,(ix + 2)
	ld b,(ix + 3)
	else
	pop de
	pop bc
	endif
	endm
	macro TK_POP2
	ifdef PN_48K
	ld e,(ix + 4)
	ld d,(ix + 5)
	else
	pop de
	endif
	endm
	macro TK_PIC r
	ld a,r
	or (hl)
	ld (hl),a
	endm
.tkr	TK_POP4				; E, D: m0, m1; C: m2; B: p0
	xor a
.tkrc	jp .tsrm
.tkrm	inc l				; (A, C, D, E: its bytes 3-0)
	inc l
	inc l
	cpl
	and (hl)
	ld (hl),a
	dec l
	TK_MASK c
	dec l
	TK_MASK d
	dec l
	TK_MASK e
.tkrt	ld a,b				; E, D, C: p0, p1, p2
	TK_POP2
	ld c,d
	ld d,e
	ld e,a
	xor a
.tkrp	jp .tsrp
.tkrq	inc l
	inc l
	inc l
	or (hl)
	ld (hl),a
	dec l
	TK_PIC c
	dec l
	TK_PIC d
	dec l
	TK_PIC e
	jp .tkd
.tkl	TK_POP4
	xor a
.tklc	jp .tslm
.tklm	cpl				; (A, E, D, C: its bytes 0-3)
	and (hl)
	ld (hl),a
	inc l
	TK_MASK e
	inc l
	TK_MASK d
	inc l
	TK_MASK c
.tklt	ld a,b
	TK_POP2
	ld c,d
	ld d,e
	ld e,a
	xor a
.tklp	jp .tslp
.tklq	ld b,a				; (from byte 3 back)
	TK_PIC c
	dec l
	TK_PIC d
	dec l
	TK_PIC e
	dec l
	TK_PIC b
.tkd
	ifdef PN_48K
	ld de,6
	add ix,de
	endif
	inc h				; the next row while there are (IYH)
	ld a,h
	and 7
	jr z,1F
2:	dec iyh
	ifdef PN_48K
	jp z,.entry
	bit 0,h
	jr nz,.tkj
	call co_yield
.tkj	jp 0
	else
.tkj	jp nz,0
	ld sp,(sd_sp)
	jp .entry
	endif
1:	ld a,l
	add a,32
	ld l,a
	jr c,2B
	ld a,h
	sub 8
	ld h,a
	jr 2B
	if low $ > 256 - 110		; (the step chains in a page: their entries by the low byte)
	ds 256 - low $
	endif
.tsrm	rept 4
	srl e
	rr d
	rr c
	rra
	endr
.tsrmj	jp .tkrm
.tsrp	rept 4
	srl e
	rr d
	rr c
	rra
	endr
.tsrpj	jp .tkrq
.tslm	rept 3
	sla c
	rl d
	rl e
	rla
	endr
.tslmj	jp .tklm
.tslp	rept 3
	sla c
	rl d
	rl e
	rla
	endr
.tslpj	jp .tklq
	assert high .tsrm == high (.tsrm + 28) && high .tsrp == high (.tsrp + 28)
	assert high .tslm == high (.tslm + 21) && high .tslp == high (.tslp + 21)
; The tank past an edge: its rows' bytes on the screen only. Right of it (L at column 31):
; from the last one on it back; left (HL at column 0): bytes 1-3
.rrm3	TK_MASK c			; (moved right: A, C, D, E its bytes 3-0)
	dec l
.rrm2	TK_MASK d
	dec l
.rrm1	TK_MASK e
	ld a,l
	or 31
	ld l,a
	jp .tkrt
.rrp3	TK_PIC c
	dec l
.rrp2	TK_PIC d
	dec l
.rrp1	TK_PIC e
	ld a,l
	or 31
	ld l,a
	jp .tkd
.rlm	inc l
	inc l
	cpl
	and (hl)
	ld (hl),a
	dec l
	TK_MASK c
	dec l
	TK_MASK d
	jp .tkrt
.rlp	inc l
	inc l
	or (hl)
	ld (hl),a
	dec l
	TK_PIC c
	dec l
	TK_PIC d
	jp .tkd
.lrm3	ld iyl,a			; (moved left: A, E, D, C its bytes 0-3)
	TK_MASK d
	dec l
	jr 1F
.lrm2	ld iyl,a
1:	TK_MASK e
	dec l
	ld a,iyl
.lrm1	cpl
	and (hl)
	ld (hl),a
	ld a,l
	or 31
	ld l,a
	jp .tklt
.lrp3	ld b,a
	TK_PIC d
	dec l
	jr 1F
.lrp2	ld b,a
1:	TK_PIC e
	dec l
	ld a,b
.lrp1	or (hl)
	ld (hl),a
	ld a,l
	or 31
	ld l,a
	jp .tkd
.llm	TK_MASK e
	inc l
	TK_MASK d
	inc l
	TK_MASK c
	dec l
	dec l
	jp .tklt
.llp	TK_PIC e
	inc l
	TK_PIC d
	inc l
	TK_PIC c
	dec l
	dec l
	jp .tkd
	if high $ != high ($ + 39)	; (.tktab in a page)
	ds 256 - low $
	endif
.tktab					; the steps' ends by the tank's place (.tk's D): moved right
	dw .tkrm, .tkrq, .tklm, .tklq	; (mask, picture), moved left; all on the screen,
	dw .rlm, .rlp, .llm, .llp	; left of it, right of it: 1, 2, 3 bytes on it
	dw .rrm1, .rrp1, .lrm1, .lrp1
	dw .rrm2, .rrp2, .lrm2, .lrp2
	dw .rrm3, .rrp3, .lrm3, .lrp3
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
1:
	ifdef PN_48K			; (its SP_n, .rop kept over co_yield: another's own there)
	inc h
	ld a,h
	and 7
	jr nz,2F
	ld a,l
	add a,32
	ld l,a
	jr c,2F
	ld a,h
	sub 8
	ld h,a
2:	dec iyh
	jp z,.entry
	bit 0,h
	jp nz,.redge
	ld a,(sp_n)
	ld e,a
	ld a,(.rop)
	ld d,a
	push de
	call co_yield
	pop de
	ld a,e
	ld (sp_n),a
	ld a,d
	ld (.rop),a
	jp .redge
	else
	SP_DOWN 0, .redge
	endif
; (SP_NEXT's) the next character's rows: up to 8 of IYL's (none: the next entry), on at the
; entry's code (.nxj: the dispatch's)
	ifdef PN_48K
.rd	bit 0,h				; (the next row on an even one: after the river's 2, main48.asm's
	jr nz,.rd1			; co_run)
	call co_yield
.rd1	ld a,(bc)
	inc bc
	ld e,a
	ld a,(bc)
	inc bc
	ld d,a
	jp (ix)
.nx	ld a,iyl
	or a
	jr z,.nxe
	ld a,l
	add a,32
	ld l,a
	jr c,1F
	ld a,h
	sub 8
	ld h,a
1:	ld a,iyl
	sub 8
	jr c,2F
	ld iyl,a
	ld iyh,8
	jp .rd
2:	add a,8
	ld iyh,a
	ld iyl,0
	jp .rd
	else
.nx	ld a,c
	or a
	jr z,.nxe
	ld a,l
	add a,32
	ld l,a
	jr c,1F
	ld a,h
	sub 8
	ld h,a
1:	ld a,c
	sub 8
	jr c,2F
	ld c,a
	ld b,8
.nxj	jp 0
2:	add a,8
	ld b,a
	ld c,0
	jr .nxj
	endif
.nxe
	ifndef PN_48K
	ld sp,(sd_sp)			; (its last row: the stack back)
	endif
	jp .entry
	ifdef PN_48K
.ei	nop				; (spr_draw7's: EI or NOP; spr_one's: NOP)
	else
.ei	ei				; (spr_draw7's: EI or NOP)
	endif
	ret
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
