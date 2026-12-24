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
; each row's after the river's (co_yield's: their own stacks, CO_SN at once; one more waits for
; a stack), the game's frames due (lg48) only between the rows: none between a row and its
; sprites'
co_run:
	call co_scan			; (render48.asm)
	ld a,RV_TOP
	ld (.y + 1),a
.lp	ld a,(co_cnt)			; (the sprites on)
	or a
	jr nz,.row
	ld a,(co_nx)
	inc a
	jp z,.fin
	dec a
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
	jr .r1
.row	call .y				; (the game's frames due each 4 rows)
	and 3
	call z,lg48
.r1	call rv_row1			; (render48.asm) its row
	call co_mrow			; the sprites' rows on it
	call .y
	inc a
	ld (.y + 1),a
	cp RIVER_LINES
	jp c,.lp
.fin	call lg48
	ld a,RIVER_LINES
	call rv_rows
	ld a,$FE			; (the rest: none past the river's last)
	ld (.y + 1),a
1:	call co_mrow
	ld a,(co_cnt)
	or a
	jr nz,1B
	ld a,(co_nx)
	inc a
	jr nz,1B
	ret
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


