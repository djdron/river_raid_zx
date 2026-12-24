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
; rv_draw's: the river's rows, the sprites in CO_LST (co_n of them, by their first rows: co_scan)
; each 2 rows (from an even one) after the river's (co_yield's: their own stacks, CO_SN at once; one more waits for
; a stack), the game's frames due (lg48) only between the rows: none between a row and its
; sprites'
co_run:
	call co_scan			; (render48.asm)
	ld a,RV_TOP
	ld (.y + 1),a
.lp	ld a,(co_act)			; (the sprites on: their bits)
	or a
	jr nz,.row
	ld a,(co_nx)
	inc a
	jp z,.fin
	dec a
	and $FE				; (rows 2 at a time from an even one)
	ld b,a
	call .y
	cp b
	jr nc,.row
	ld a,b
	ld (.y + 1),a
	push af
	call lg48
	pop af
	call rv_rows			; the rows to the next sprite's first
.row	call .y				; (the game's frames due each 4 rows)
	and 3
	call z,lg48
.r1	call rv_row2			; (render48.asm) its 2 rows
	call co_res			; (render48.asm) each sprite on, its 2 rows
.st	ld a,(co_nx)			; those starting in them, their first rows
	ld b,a
	call .y
	inc a
	cp b
	jr c,.nx
	ld a,(co_act)			; a stack free (C its bit, HL its SP's place, DE its top)
	ld b,a
	ld c,1
	ld hl,co_sp
	ld de,CO_STK + CO_SS
1:	ld a,b
	and c
	jr z,2F
	sla c
	inc hl
	inc hl
	ld a,e
	add a,CO_SS
	ld e,a
	bit CO_SN,c
	jr z,1B
	jr .nx				; (none free: later)
2:	push bc
	push hl
	call co_ent			; (int48.asm)
	call co_start
	pop hl
	pop bc
	ld de,(co_ysp)
	ld a,d
	or e
	jr z,.dn
	ld (hl),e
	inc hl
	ld (hl),d
	ld a,(co_act)
	or c
	ld (co_act),a
.dn	ld a,(co_ni)			; started: off the list
	ld l,a
	ld h,high CO_LST
	ld (hl),$FF
	call co_scan
	jr .st
.nx	call .y
	add a,2
	ld (.y + 1),a
	cp RIVER_LINES
	jp c,.lp
.fin	call lg48
	ld a,RIVER_LINES
	call rv_rows
1:	ld a,(co_act)			; (none past the river's last)
	or a
	ret z
	call co_res
	jr 1B
.y	ld a,0				; (the row)
	ret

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

