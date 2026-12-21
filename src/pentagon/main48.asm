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
	ld a,$FB			; (EI)
	ld (spr_draw7.ei),a
	ei
.loop	call .catch			; the lines due, between the pictures
	ld a,(pic_phase)
	cp PIC_READY
	jr nz,.loop
.go	call .catch
	ld a,(rd_top)			; (ih_spr's: the rows from here; rv_rows' first, as rv_draw's,
	add a,RV_TOP			; for an INT's frame before it)
	ld (rv_rows.lp + 1),a
	ld (ih_row0),a
	call ak_pre			; (colour48.asm)
	call pic_draw
	jr .loop
; (render48.asm's rl_catch: its lines' time in ih_wk, IH_LINE a line)
.catch	ld a,(rl_line)
	ld (.c1 + 1),a
	call rl_catch
	ld a,(rl_line)
	ld b,a
.c1	ld a,0
	sub b
	ret z
	ld b,a
	ld hl,(ih_wk)
	ld de,IH_LINE
1:	add hl,de
	djnz 1B
	ld (ih_wk),hl
	ret

; rv_draw's, before a sprite (HL its entry, kept; its rows drawn): the interrupts off in it
; (spr_one), so only if its work and m48's since the INT's frame are far enough from the next
; INT (IH_LIMIT: 16 ticks a unit; a row IH_ROW, a sprite IH_SPR + IH_SROW a row of it); else
; the rows below it drawn till the INT has come (or none left: a wait for it)
IH_LIMIT	equ (69888 - 40000 - 2000) / 16	; (the INT's frames up to 40000 but those clearing the river: img_clear)
IH_ROW		equ 720 / 16		; (pncheck's PNIHCAL: up to ~700 on the 48K)
IH_SPR		equ 2000 / 16		; (pncheck's PNIHSPR: up to ~1500 + 80 (W + 1) a row)
IH_LINE		equ 7000 / 16
IH_SROW		equ 80 / 16
ih_spr:
	push hl
	inc l				; (SE_ROWS, SE_W: IH_SPR + its rows' IH_SROW (W + 1) each)
	ld b,(hl)
	inc l
	inc l
	inc l
	inc l
	ld a,(hl)
	inc a
	ld e,a
	add a,a
	add a,a
	add a,e
	ld e,a
	ld d,0
	ld hl,IH_SPR
1:	add hl,de
	djnz 1B
	ld (.c + 1),hl
.try	ld a,(ih_cnt)			; (as the INT's frame left them: again if one came)
	ld (.n + 1),a
	ld a,(rv_rows.lp + 1)		; the rows since
	ld hl,ih_row0
	sub (hl)
	ld l,a
	ld h,0
	ld d,h
	ld e,l
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,de
	ld d,h
	ld e,l
	add hl,hl
	add hl,hl
	add hl,de			; (IH_ROW 45)
	ld de,(ih_wk)
	add hl,de
.c	ld de,0
	add hl,de
	ld a,(ih_cnt)
.n	cp 0
	jr nz,.try
	ld de,IH_LIMIT + 1
	or a
	sbc hl,de
	jr nc,.ahead
	ld hl,(ih_wk)			; it now, the interrupts off (spr_one: on at its end, its .ei
	ld de,(.c + 1)			; EI: m48's)
	add hl,de
	ld (ih_wk),hl
	pop hl
	di
	ret
.ahead	ld a,(rv_r1)			; the rows below it, 8 at a time (none left: a wait)
	cp RIVER_LINES
	jr nc,2F
	add a,8
	cp RIVER_LINES
	jr c,1F
	ld a,RIVER_LINES
1:	call rv_rows
2:	ld a,(ih_cnt)
	ld hl,.n + 1
	cp (hl)
	jr nz,.try
	jr .ahead
	assert IH_ROW == 45 && IH_SROW == 5 && SE_ROWS == 1 && SE_W == 5

; rv_rows' from its first POP (rv_rows.g1) to its PUSHes into the row's end (rv_rows.z2): 0
; nothing (its 2 spare bytes), 1: 0 (its PUSHes), else the register the last POP went into (its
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

