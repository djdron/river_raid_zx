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
					; pd_rows: render.asm's)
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
; The colours' rows' blocks' (at_rows') stack to the other screen (C: its high bit; pp_rows'
; the same for both: render.asm's pd_rows)
pt_swap:
	ld a,c
	ld (pp_hi),a
	ld c,$80
	ld hl,at_rows + 2
	ld b,(CL_END - CL_TOP) / 8
	ld de,8
3:	ld a,(hl)
	xor c
	ld (hl),a
	add hl,de
	djnz 3B
	ret


pp_hi:		db 0			; the blocks' screen: $80 B, 0 A (pp_make's: A)
pt_hi:		db 0			; the picture's
pic_draw7_end:
