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
; ak_batch's PUSHes into the attributes (0, as rv_rows'). The sprites' code (POP with its
; bytes shifted in place) never: the interrupts off in it, m48's ih_spr only when the INT is
; far enough
;
; An INT in the game's frame (the interrupts on in it: none lost) counted (ih_nest): one
; more frame after it (up to 2)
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
	jr c,.ak
	ld a,h
	or a
	jr nz,.ak
	ld a,l
	cp rv_rows.d1 - rv_rows.lp
	jr nc,.ak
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
.ak	ld hl,(ih_ret + 1)		; ak_batch's PUSHes
	ld de,ak_batch.p0
	or a
	sbc hl,de
	jr c,.go
	ld de,ak_batch.p1 - ak_batch.p0
	sbc hl,de
	jr c,.zero
.go	ld hl,ih_nest			; the game's frame, the interrupts on
	ld (INT_AT + 1),hl
.frame	ei
	call gf48			; (main48.asm)
	di
	ld hl,ih_pend
	ld a,(hl)
	or a
	jr z,.out
	dec (hl)
	jr .frame
.out	ld hl,irq48
	ld (INT_AT + 1),hl
	ld hl,(ih_lng)			; (m48's: the work since; the river cleared in it, img_clear's:
	ld (ih_wk),hl			; a frame that long, none of the sprites till the next INT)
	ld hl,0
	ld (ih_lng),hl
	ld a,(rv_rows.lp + 1)
	ld (ih_row0),a
	ld hl,ih_cnt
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
; An INT in the game's frame (SP its own)
ih_nest:
	push af
	ld a,(ih_pend)
	cp 2
	jr nc,1F
	inc a
	ld (ih_pend),a
1:	pop af
	ei
	ret

ih_sp:		dw 0			; the SP the INT came at, - 2 (its return address there)
ih_wk:		dw 0			; m48's work since the INT's frame (16 ticks a unit: ih_spr)
ih_lng:		dw 0			; its start if the frame was long (img_clear's)
ih_row0:	db 0			; rv_rows' next line then
ih_cnt:		db 0			; the INTs' frames done
ih_pend:	db 0			; INTs in a frame: frames more to do
