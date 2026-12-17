; A cycle of 1's picture (faster than 3.5 MHz: at its INT, ahead of the beam, the rows from
; the top down) with each sprite drawn right after its last row, so that none is left for
; the beam to pass first (lt_install puts this at SB_AT, past the IM 2 table, over the start's
; code; run with RING_BANK in: not at $C000)

; (gf_pre's) ahead of the beam: the frame, then the INT, its picture there (main_frame's: no
; wait; the rows from the top down faster than the beam, the sprites by their rows: sb_patch);
; an INT in the work: late (gf_mid), the picture at the next
sb_frame:
	call gf_a
	call display
	call display_done
	call gf_b
	call pic_start
	di
	ld a,(ints)
	ld (gf_lt),a
	ei
	halt				; (irq: the interrupts off)
	pop hl				; (gf_pre's: main_frame's) the picture now
	jp pic_now

; (pic_draw's) rows SB_ROWS jump to sd_stub (their blocks' LD IY): the sprites that end by
; each drawn there, the rest at pp_end (tools/beam.py's measures: every sprite before the beam
; on the Pentagon 1024 and the Scorpion ZS 256 Turbo+ at 7 MHz). None over a black picture
sb_patch:
	ld a,(pc_black)
	or a
	ret nz
	ld de,sb_rows
1:	ld a,(de)
	or a
	ret z
	inc de
	ld l,a				; its block's LD IY: sd_stub
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	ld bc,pp_rows + 5
	add hl,bc
	ld (hl),low sd_stub
	inc hl
	ld (hl),high sd_stub
	jr 1B
sb_rows:	db 31, 63, 95, 119, 143, 0	; (from CL_TOP on: drawn in colour too)
	assert CL_TOP <= 31

; A patched row's JP (IY), its line's code done: SP its first byte, HL the next line's code
; (BC $FFFF, AF the water's: pic_draw's). Its block back as it was, its sprites drawn
; (spr_draw: those whose last row is from spr_draw.lo's on to this one), on at the next row's block
sd_stub:
	ld (sb_hl),hl
	ld (sb_sp),sp
	ld sp,(pc_sp)
	push af
	ld hl,(sb_sp)			; its row by its first byte: H 010TTSSS, L LLLCCCCC
	ld a,l
	rlca
	rlca
	rlca
	and 7
	ld c,a
	ld a,h
	and $18
	or c
	rlca
	rlca
	rlca
	ld c,a
	ld a,h
	and 7
	or c
	ld b,a				; B: the row (TTLLLSSS)
	ld l,a				; its block's LD IY: the next block's again
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,pp_rows + 8
	add hl,de
	push hl				; (the next block)
	ex de,hl
	ld hl,-3
	add hl,de
	ld (hl),e
	inc hl
	ld (hl),d
	ld a,(spr_draw.lo + 1)		; the rows from spr_draw.lo's to this one's
	sub 2
	ld c,a
	ld a,b
	sub c
	inc a
	ld (spr_draw.span + 1),a
	push bc
	call spr_draw
sb_back:				; (the checks: its sprites drawn)
	pop bc
	ld a,b				; the next from the row after
	add a,3
	ld (spr_draw.lo + 1),a
	ld a,255			; (pp_end's: all those left)
	ld (spr_draw.span + 1),a
	BANK RING_BANK
	pop iy
	pop af
	ld bc,$FFFF
	ld hl,(sb_hl)
	jp (iy)

sb_hl:	dw 0
sb_sp:	dw 0
