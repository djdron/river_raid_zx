; The 48K's INT (IM 2, INT_AT's JP; m48's): one of the game's frames each, on its own stack,
; 50 a second, the picture (m48's, the interrupts on) where it was. Copied by the start into
; the cartridge's logo lettering, panel symbols, player labels, year digits (read by the
; start's pn_init only: ROM_LOGO_LETTERING to ROM_TANK_START_X)
;
; The INT took the picture's code with SP anywhere: its return address went on the 2 bytes
; under it, put back here by where it came (ih_ret): rv_rows' POPs from a line's slot (the
; register they went into, as saved here; as its first POP comes: the slot's 2 spare ones,
; RV_PAD), its PUSHes into the screen (the next 2 to be written, or under the row's first,
; outside the river: 0), past a row (its bytes 12, 13 written: from its slot again),
; the sprites' code reads its pictures without POP.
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
	ex de,hl
	ld de,rv_rows.lp		; rv_rows': by its place in it
	or a
	sbc hl,de
	jr c,.go
	ld a,h
	or a
	jr nz,.go
	ld a,l
	cp rv_rows.d1 - rv_rows.lp
	jr nc,.go
	cp rv_rows.f2 - rv_rows.lp
	jr c,.row1
	cp rv_rows.g1 - rv_rows.lp
	jr c,.row2
	cp rv_rows.z2 - rv_rows.lp
	jr nc,.r1
	sub rv_rows.g1 - rv_rows.lp	; (from its first POP to its last: ih_tab)
	ld e,a
	ld d,0
	ld hl,ih_tab
	add hl,de
	ld a,(hl)
	or a
	jr z,.go
	cp 1
	jr z,.zero
	ld l,a				; (a register's: its place - 1)
	inc l
	ld h,high IH_FROM
.cp	ld de,(ih_sp)
	ld a,(hl)
	ld (de),a
	inc hl
	inc de
	ld a,(hl)
	ld (de),a
	jr .go
.r1	cp rv_rows.r1 - rv_rows.lp	; (the last row's PUSHes, then past it)
	jr nc,.row1
.zero	ld hl,(ih_sp)
	xor a
	ld (hl),a
	inc hl
	ld (hl),a
	ld a,l				; (the row's first half done: column 0's and the column 31
	and 31				; before it, all their dots on: scr_edges'; row 8's a slot's)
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
	jr .go
.row2	ld a,(rv_rows.lp + 1)		; (the row's line: the one before rv_rows.lp's, once it is
	dec a				; written in the row; before that: the one before)
	jr 1F
.row1	ld a,(rv_rows.lp + 1)
1:	dec a
	ld l,a
	ld h,high ln_lo
	ld e,(hl)
	inc h
	ld d,(hl)
	ld hl,12
	add hl,de
	jr .cp
.go	call ay_send			; the sound from the frame before's sums (ay_one.asm), each INT
	ld hl,ih_pend			; one more game's frame for m48 (lg48: before its next slot)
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
ih_sp:		dw 0			; the SP the INT came at, - 2 (its return address there)
ih_cnt:		db 0			; the INTs
ih_pend:	db 0			; the game's frames due (m48's lg48)
