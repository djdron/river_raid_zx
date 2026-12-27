; The bank's colour by line on the Next (page 6): each line's bank drawn in its colour's
; entry of Layer 2's palette (render.asm), as the C++ port's Game::lineBank; the Copper's
; list, which no longer changes it by line.

	include "line_bank.asm"

; (line_bank.asm's) the bank's entry A (B): rl_sub
BANK_FIRST	equ 4			; (the first road colour's entry: 1 the green's)
bank_sub:
	ld (rl_sub),a
	ret

; Layer 2's bank entries: their colours (E = 1), or black (E = 0)
bank_set:
	nextreg $43,%00010000		; (Layer 2's first palette, the index going up)
	nextreg $40,1
	ld hl,bank_cols
	ld a,(hl)
	call .col
	nextreg $41,a
	nextreg $40,4
	ld a,(bank_n)
	dec a
	ret z
	ld b,a
1:	inc hl
	ld a,(hl)
	call .col
	nextreg $41,a
	djnz 1B
	ret
.col	push hl
	ld l,a
	ld h,high palette
	ld a,(hl)
	pop hl
	inc e
	dec e
	ret nz
	xor a
	ret

; The Copper's list: copper_start, then copper_panel, made again when the standard changed
; (tv_setup) or the colours went off or on (the bank's entries black while they are off, B101:
; the restored ones after the panel's grey too)
build_copper:
	ld a,(colour_bank)		; (0: the colours off)
	or a
	jr z,1F
	ld a,1
1:	ld hl,cp_bank_on
	cp (hl)
	jr nz,2F
	ld a,(cp_built)
	or a
	ret nz
	ld a,(hl)
2:	ld (hl),a
	ld e,a
	ld a,1
	ld (cp_built),a
	ld (cp_full),a
	ld ix,copper_panel + CP_RESTORE	; the bank's entries restored after the grey
	ld hl,bank_cols
	ld a,(hl)
	call bank_set.col
	ld (ix + 5),a			; (entry 1; 0, 2 and 3 apply's)
	ld a,(bank_n)
	dec a
	jr z,4F
	ld b,a
3:	inc hl
	ld a,(hl)
	call bank_set.col
	ld (ix + 11),a			; (4..)
	inc ix
	inc ix
	djnz 3B
4:	ld de,copper_list
	ld hl,copper_start
	ld bc,copper_start_end - copper_start
	ldir
	ld hl,copper_panel		; the panel and the scrolling line
	ld bc,copper_panel_end - copper_panel
	ldir
	ex de,hl
	ld (hl),$FF			; the end: a WAIT that never comes
	inc hl
	ld (hl),$FF
	inc hl
	ld de,copper_list
	or a
	sbc hl,de
	ld (copper_bytes),hl
	ret

; C, V (read_input's pal_toggle): the other palette, as the C++ port's: pal_sel's from the four
; (pal_tables, page PAL_PAGE at $4000 meanwhile) into palette, then the
; colours set from it at the start set again: the sprites' Atari colours (128-255), the
; objects' (op_bankc), the panel's tiles' black and the scrolling line's, the scrolling
; line's sprite, the needle, the logo's rows, the Copper's grey and the bank's entries (the
; rest, each frame's: apply, pf_colours)
pal_switch:
	ld hl,pal_toggle
	ld a,(pal_sel)
	xor (hl)
	and 3
	ld (pal_sel),a
	ld (hl),0
	nextreg $52,PAL_PAGE
	add a,high pal_tables
	ld h,a
	ld l,0
	ld de,palette
	ld bc,256
	ldir
	nextreg $52,SOUND_PAGE		; (as pokey_frame left it)
	nextreg $43,%00100000		; the sprites' palette 128-255 (init_video's)
	nextreg $40,128
	ld hl,palette
	ld b,128
1:	ld a,(hl)
	nextreg $41,a
	inc l
	inc l
	djnz 1B
	ld c,0				; the objects' banks (obj_pics' op_pal)
2:	ld hl,op_bankn
	ld a,l
	add a,c
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld b,(hl)
	inc b
	dec b
	jr z,4F
	ld a,c
	add a,a
	add a,a
	add a,a
	add a,a
	ld hl,op_bankc
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a				; HL: the bank's colours from place 1 (+ 1)
	ld a,c
	add a,OBJ_BANK_A
	add a,a
	add a,a
	add a,a
	add a,a
	ld e,a				; E: the entry before place 1
3:	inc hl
	inc e
	ld a,e
	nextreg $40,a
	push hl
	ld l,(hl)
	ld h,high palette
	ld a,(hl)
	pop hl
	nextreg $41,a
	djnz 3B
4:	inc c
	ld a,c
	cp 2
	jr c,2B
	nextreg $40,PF_OFFSET * 16 + 1	; the scrolling line's sprite, the needle, the logo's rows
	ld a,(palette + $0C)		; (panel_init's)
	nextreg $41,a
	nextreg $40,NEEDLE_OFFSET * 16 + 1
	ld a,(palette + $1E)
	nextreg $41,a
	nextreg $40,LOGO_OFFSET * 16 + 1
	ld b,7
	ld de,ROM_LOGO_COLOURS + 6
5:	ld a,(de)
	ld l,a
	ld h,high palette
	ld a,(hl)
	nextreg $41,a
	dec de
	djnz 5B
	nextreg $43,%00110000		; the tiles': PF3 (offset 3), the scrolling line's (4)
	nextreg $40,3 * 16 + 1
	ld a,(palette + $00)
	nextreg $41,a
	nextreg $40,4 * 16 + 1
	ld a,(palette + $0C)
	nextreg $41,a
	ld a,(palette + $06)		; the Copper's grey (tv_setup's), the list made again
	ld hl,copper_panel + COPPER_GREY	; (build_copper: the bank's restored entries too)
	ld b,CP_COLOURS
6:	ld (hl),a
	inc hl
	inc hl
	djnz 6B
	xor a
	ld (cp_built),a
	ld a,(ap_bank_on)		; Layer 2's bank entries
	ld e,a
	call bank_set
	nextreg $43,%10010000		; (Layer 2's, as apply leaves it)
	ret
