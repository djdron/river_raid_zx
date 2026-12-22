; The 48K's frames (int48.asm's irq48: one each INT) and pictures (m48: in what is left)

; One of the game's frames: when m48 wants a picture (PIC_NEED) its display (its sprites'
; entries, rd_top) and the picture ready (pic_start), else the collisions alone
gf48:
	call gf_a
	ld a,(pic_phase)
	cp PIC_NEED
	jr nz,1F
	call display
	call display_done
	call gf_b
	call pic_start
	jp gf_c
1:	call collide
	call gf_b
	jp gf_c

; The pictures, one after another, the interrupts on (restart's end): the river's lines made
; since (rl_catch), each picture from the frame ready (pic_start's PIC_READY: the INT's frame
; just done), its colours (ak_pre), then it (pic_draw: PIC_NEED again at its end)
m48:
	di
	ld sp,M48_STACK
	ld hl,irq48
	ld (INT_AT + 1),hl
	ei
.loop	call rl_catch			; the lines due (the game's frames due between them: lg48)
	ld a,(pic_phase)
	cp PIC_READY
	jr nz,.loop
	call rl_catch
	ld a,(rd_top)			; (rv_rows' first, as rv_draw's: the INT's repairs)
	add a,RV_TOP
	ld (rv_rows.lp + 1),a
	call lg48
	call ak_pre			; (colour48.asm)
	call pic_draw
	jr .loop

; The game's frames due (the INTs' since: ih_pend), m48's, between its river's slots and its
; lines (a frame's sums not split from its picture's rows by one); every register spent
IH_PEND_MAX	equ 3
lg48:
	ld hl,ih_pend
	ld a,(hl)
	or a
	ret z
	dec (hl)
	call gf48
	jr lg48

; place in IH_FROM's page, - 1; int48.asm's irq48; an EXX, EX AF after it: the others')
IH_AF		equ low (STACK_TOP - 2) - 1
IH_BC		equ low (STACK_TOP - 4) - 1
IH_DE		equ low (STACK_TOP - 6) - 1
IH_HL		equ low (STACK_TOP - 8) - 1
IH_DE2		equ low (STACK_TOP - 14) - 1
IH_HL2		equ low (STACK_TOP - 16) - 1
ih_tab:
	ds rv_rows.a1 - rv_rows.g1, 0
	ds rv_rows.a2 - rv_rows.a1, IH_AF
	ds rv_rows.a3 - rv_rows.a2, IH_BC
	ds rv_rows.a4 - rv_rows.a3, IH_DE
	ds rv_rows.a6 - rv_rows.a4, IH_DE2
	ds rv_rows.a7 - rv_rows.a6, IH_AF
	ds rv_rows.a8 - rv_rows.a7, IH_BC
	ds rv_rows.a9 - rv_rows.a8, IH_DE
	ds rv_rows.z1 - rv_rows.a9, IH_HL
	ds rv_rows.b0 - rv_rows.z1, 1
	ds rv_rows.b1 - rv_rows.b0, IH_HL2
	ds rv_rows.b2 - rv_rows.b1, IH_AF
	ds rv_rows.b3 - rv_rows.b2, IH_BC
	ds rv_rows.b4 - rv_rows.b3, IH_DE
	ds rv_rows.b5 - rv_rows.b4, IH_HL
	ds rv_rows.b7 - rv_rows.b5, IH_HL2
	ds rv_rows.b8 - rv_rows.b7, IH_AF
	ds rv_rows.b9 - rv_rows.b8, IH_BC
	ds rv_rows.b10 - rv_rows.b9, IH_DE
	ds rv_rows.z2 - rv_rows.b10, IH_HL
	assert high IH_FROM == high (STACK_TOP - 1) && IH_HL2 > 1

