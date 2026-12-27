; The 48K's INT (IM 2, INT_AT's JP; m48's): one of the game's frames each, on its own stack,
; 50 a second, the picture (m48's, the interrupts on) where it was. Copied by the start into
; the cartridge's logo lettering, panel symbols, player labels, year digits (read by the
; start's pn_init only: ROM_LOGO_LETTERING to ROM_TANK_START_X)
;
; The INT took the picture's code with SP anywhere: its return address went on the 2 bytes
; under it, put back here when they were the screen's (rv_rows' lines' PUSHes: the row's next to
; be written, or past its first: the edges); the sprites' code reads its pictures without POP.
; The game's frame not here (only the sound, from the frame before's sums): m48 does it
; (lg48) before its next river's slot, so none comes between a slot's rows and its sprite
IH_FROM		equ STACK_TOP - 20		; (the registers saved: AF, BC, DE, HL, then the others')
irq48:
	ld (ih_sp),sp
	ld sp,STACK_TOP
	push af
	push bc
	push de
	push hl
	ex af,af'
	push af
	exx
	push bc
	push de
	push hl
	push ix
	push iy
	ld hl,(ih_sp)			; the return address (its PC), the bytes it went on (DE)
	ld e,(hl)
	inc hl
	ld d,(hl)
	ld (ih_ret + 1),de
	ld hl,(ih_sp)			; SP in the screen: rv_rows' (a line's PUSHes, its JP (IY) back)
	ld a,h
	cp $40
	jr c,.go
	cp $58
	jr nc,.go
.zero	xor a				; (the 2 bytes under it the row's next to be written, else
	ld (hl),a			; under its first: column 0's and the column 31 before it, all
	inc hl				; their dots on: scr_edges')
	ld (hl),a
	ld a,l
	and 31
	jr nz,.go
	dec (hl)
	dec hl
	ld a,l
	cp $3F
	jr nz,1F
	ld a,h
	cp $40
	jr z,.go
1:	dec (hl)
.go	call ay_send			; the sound from the frame before's sums (ay_one.asm), each INT
	ld hl,ih_ahead			; (its frame done ahead, m48's: none more)
	ld a,(hl)
	or a
	jr z,2F
	dec (hl)
	jr 1F
2:	ld hl,ih_pend			; one more game's frame for m48 (lg48: before its next slot)
	ld a,(hl)
	cp IH_PEND_MAX
	jr nc,1F
	inc (hl)
1:	ld hl,ih_cnt
	inc (hl)
	pop iy
	pop ix
	pop hl
	pop de
	pop bc
	exx
	pop af
	ex af,af'
	pop hl
	pop de
	pop bc
	pop af
	ld sp,(ih_sp)
	inc sp
	inc sp
	ei
ih_ret	jp 0
; The sprites' rows each after the river's (main48.asm's co_run): a sprite on its own stack
; (CO_STK's), back to co_run after each row (co_yield: its registers kept there), on again from
; there (co_resume, HL its SP); co_ysp: its SP then, 0 at its end
co_yield:
	push bc				; (DE not kept: the bullet's own, SP_DOWN)
	push hl
	push ix
	push iy
	ld (co_ysp),sp
	ld sp,(co_sched)
	ret
co_resume:
	ld (co_sched),sp
	ld sp,hl
	pop iy
	pop ix
	pop hl
	pop bc
	ret
co_done:				; (render48.asm's co_start: its sprite's end)
	ld hl,0
	ld (co_ysp),hl
	ld sp,(co_sched)
	ret
; L: the next to start's entry (co_ni's; main48.asm's co_run)
co_ent:	ld a,(co_ni)
	ld l,a
	ld h,high CO_LST
	ld l,(hl)
	ld h,high spr_tab
	ret
co_sq:		ds 2 * CO_LN + 1		; (render48.asm's co_sort: the sprites by their first rows)
	assert high co_sq == high $
ih_sp:		dw 0			; the SP the INT came at, - 2 (its return address there)
ih_cnt:		db 0			; the INTs
ih_pend:	db 0			; the game's frames due (m48's lg48)
ih_ahead:	db 0			; the next INT's frame done before it (m48's)
