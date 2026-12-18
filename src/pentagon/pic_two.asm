; The picture into the screen not shown (cfg.inc's PN_TWO_SCREENS; bank 7's, by the sprites:
; render.asm's pic_draw puts it in and comes here): screen B (bank 7 at $C000) while A is shown,
; else A; shown from the next INT (main_frame: pic_show). As render.asm's one-screen pic_draw
; (rows 0-159 from the top down, a block each: pp_rows; then the sprites), with the interrupts
; on in its rows (irq_pic: the INT's return the only thing pushed, into the row being pushed
; or its first byte's left, the border's black; the colours' rows' border put back after).
; The blocks' and the colours' rows' stack (LD SP) by the screen: their high bytes' bit 7
; (pt_swap); the sprites' rows by it (spr_draw7.scr); the panel (render.asm's in screen A)
; copied to B when changed (pn_dirty_b)
pic_draw7:
	xor a				; (one drawn but not shown yet: this one over it)
	ld (pic_show),a
	ld a,(pn_7ffd)			; C: the screen's high bit: B $80 (A shown), A 0
	and 8
	xor 8
	rlca
	rlca
	rlca
	rlca
	ld c,a
	ld (pt_hi),a
	ld (spr_draw7.scr + 1),a
	ld a,(pp_hi)
	cp c
	call nz,pt_swap
	ld (pc_sp),sp
	call at_pic			; (the cells' rows' colours: colour_a.asm)
	ld hl,0				; (pd_af, at_af: an INT's return may be there after)
	ld (pd_af),hl
	ld hl,AT_WATER * $101
	ld (at_af),hl
	ld hl,irq_pic
	ld (INT_AT + 1),hl
	ei
pd_go	jp pd_rows			; (at_pic's: in colour the colours' rows first, at_go, then
pd_rows	ld hl,(pc_code)			; pd_rows)
	ld bc,$FFFF			; (the lines' PUSH BC: black; PUSH AF: 0, the water's)
	ld sp,pd_af
	pop af
	ret				; (pd_jpv: pic_start's first row's block)
pp_end	ld sp,(pc_sp)
	di
	ld hl,irq
	ld (INT_AT + 1),hl
	ei				; (the INTs counted: gf_mid)
	ld a,(pt_hi)			; the colours' rows' border black (an INT's return there)
	or $58
	ld h,a
	ld l,32 * CL_TOP / 8
	ld de,31
	ld b,(CL_END - CL_TOP) / 8
	xor a
1:	ld (hl),a
	add hl,de
	ld (hl),a
	inc hl
	djnz 1B
	ld a,(pc_black)			; the sprites over it (none over black)
	or a
	call z,spr_draw7
	ld a,PIC_NEED
	ld (pic_phase),a
	inc a				; (shown from the next INT)
	ld (pic_show),a
	ld a,(shown_scr)		; the first: the panel's attributes (black before), both
	or a				; screens' by the copy
	jr z,2F
	xor a
	ld (shown_scr),a
	ld (at_state),a			; (the river's again at the next pictures: at_pic, at_kind)
	ld (at_state + 1),a
	ld hl,$5800 + 32 * (RIVER_LINES / 8)	; (the panel's rows: the river's by at_kind)
	ld b,24 - RIVER_LINES / 8
	call screen_attrs
	ld a,1
	ld (pn_dirty_b),a
2:	ld a,(pt_hi)			; the panel into B (changed: pn_dirty_b), its attributes too
	or a
	ret z
	ld a,(pn_dirty_b)
	or a
	jp z,pn_copy
	xor a
	ld (pn_dirty_b),a
	ld (pn_dn),a
	ld hl,$4000 + 2 * $0800 + 32 * (RIVER_LINES / 8 - 16)
	ld de,$C000 + 2 * $0800 + 32 * (RIVER_LINES / 8 - 16)
	ld a,8
3:	ld bc,32 * (24 - RIVER_LINES / 8)
	ldir
	ld bc,256 - 32 * (24 - RIVER_LINES / 8)
	add hl,bc
	ex de,hl
	add hl,bc
	ex de,hl
	dec a
	jr nz,3B
	ld hl,$5800 + 32 * (RIVER_LINES / 8)
	ld de,$D800 + 32 * (RIVER_LINES / 8)
	ld bc,32 * (24 - RIVER_LINES / 8)
	ldir
	ret
; The panel's places changed since B's copy (PN_NOTE's, 2 bytes wide each) from A into B (pp_end;
; pic_flip's: those since, before B is shown)
pn_copy:
	ld a,(pn_dn)
	or a
	ret z
	ld b,a
	xor a
	ld (pn_dn),a
	ld ix,pn_dl
.place	ld l,(ix + 0)			; HL: A's byte, DE: B's ($8000 on), C: the rows
	ld a,(ix + 1)
	ld c,8
	or a
	jp p,2F
	ld c,10
	and $7F
2:	ld h,a
	ld e,l
	add a,$80
	ld d,a
.row	ld a,(hl)
	ld (de),a
	inc l
	inc e
	ld a,(hl)
	ld (de),a
	dec l
	dec e
	inc h				; (the next row's: PN_DOWN's)
	inc d
	ld a,h
	and 7
	jr nz,1F
	ld a,l
	add a,32
	ld l,a
	ld e,a
	jr c,1F
	ld a,h
	sub 8
	ld h,a
	ld a,d
	sub 8
	ld d,a
1:	dec c
	jr nz,.row
	inc ix
	inc ix
	djnz .place
	ret
	assert RIVER_LINES == 160	; (the panel: the bottom third's rows 4-7)


; The blocks to the screen shown now (the next picture's once the INT shows this one: gf_mid's
; wait, pic_next)
pt_next:
	ld a,(pn_7ffd)
	and 8
	rlca
	rlca
	rlca
	rlca
	ld c,a
	ld a,(pp_hi)
	cp c
	ret z
; The blocks' (pp_rows', at_rows') stack to the other screen (C: its high bit)
pt_swap:
	ld a,c
	ld (pp_hi),a
	ld c,$80
	ld hl,pp_rows + 2		; (LD SP,nn: its high byte; 8 blocks a time, 32 a page)
	ld b,RIVER_LINES / 8
1:	rept 7
	ld a,(hl)
	xor c
	ld (hl),a
	ld a,l
	add a,8
	ld l,a
	endr
	ld a,(hl)
	xor c
	ld (hl),a
	ld a,l
	add a,8
	ld l,a
	jr nc,2F
	inc h
2:	djnz 1B
	ld hl,at_rows + 2
	ld b,(CL_END - CL_TOP) / 8
	ld de,8
3:	ld a,(hl)
	xor c
	ld (hl),a
	add hl,de
	djnz 3B
	ret
	assert low pp_rows == 0 && RIVER_LINES % 8 == 0

; The INT in the picture's rows (the stack may be in the screen): counted, nothing pushed but
; its return (AF' spent: none of the picture's), the interrupts left off
irq_pic:
	ex af,af'
	ld a,(ints)
	inc a
	ld (ints),a
	ex af,af'
	ret

pp_hi:		db 0			; the blocks' screen: $80 B, 0 A (pp_make's: A)
pt_hi:		db 0			; the picture's
pic_draw7_end:
