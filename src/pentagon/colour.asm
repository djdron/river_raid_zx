; The river's colours (attributes, 8 by 8 dots, ink black as in black and white: the paper
; the colour, none BRIGHT): a cell all bank green (AT_LAND; the bridge's road's AT_ROAD,
; white), with water cyan (AT_WATER, AT_MIXED). By blocks of 8 lines (their numbers 8 k to
; 8 k + 7): its middle line's (8 k + AT_LINE) cells' row by that line (at_make), its code as a river
; line's (colour_a.asm's at_build: into AT_SLOTS + AT_SLOT k, bank RING_BANK; the next block's
; code in HL); each picture in colour, past the river's rows, the colours' rows 2-19 as the
; river's (at_rows: blocks rd_top / 8 + cy, from colour_a.asm's at_go), every picture.
;
; Here (bank 4, B4_AT on, past the tank's; its own stream in RIVERRAI.C, unpack.asm;
; pn_page4.bin for the checks): at_make (render_line's: at_top, at_road the line's number and
; bank 0's road_row), at_clear (img_clear's, the start's), at_install (the start's end), and
; the start's code the page $8000 has no room for (B4_CALL)
B4_BANK		equ 4
B4_AT		equ $E700
B4_SIZE		equ $1500		; (its image at most: river_raid.asm, pncheck)
	assert TK_AT + 16 * TK_N * 6 <= B4_AT
AT_LAND		equ $20
AT_MIXED	equ $28
AT_WATER	equ $28
AT_ROAD		equ $38
AT_SLOT		equ 80			; (15 LD DE,nn and PUSH DE, LD HL,nn, JP (IY) at most)
AT_SLOTS	equ $FF00 - 32 * AT_SLOT	; (bank RING_BANK) 32 blocks' rows' code
AT_V		equ $B400		; (over the cartridge's 6502 code, before its data)
at_buf		equ AT_V + 32		; at_make's: the row (ROW_BYTES)
at_top		equ AT_V + 64		; the line's number,
at_road		equ AT_V + 65		; the road's row (render_line's)
AT_LINE		equ 4			; the line of a block its colours are by (8 k + 4: its middle)
at_done		equ AT_V + 67		; a block just made: its rows' code to make (render_line's
					; at_build; $FF: none)
at_state	equ AT_V + 69		; the attributes put for (at_pic): 1 black, 2 black and white,
					; 3 colour (0: none yet)
ay_shown	equ AT_V + 96		; ay_one.asm's ay_out: the AY's registers on the chip (AYR)
at_first	equ AT_V + 72		; the colours' first row's code (at_pic's: at_go)
at_stack	equ AT_V + $80
	assert at_stack <= $B48D && high at_buf == high (at_buf + ROW_BYTES - 1)

; A block's middle line's (render_line's: rl_n, at_top 8 k + AT_LINE, at_road) cells' rows'
; attributes (at_buf: the bank's, its gaps' columns with water AT_MIXED, all water AT_WATER;
; the road's AT_ROAD, AT_WATER), at_done k (render_line's at_build: their code)
at_make:
	ld a,(rl_n + 5)			; C: the bank's, D: both's (the road: not on a flashing line)
	cp 224
	ld c,AT_LAND
	ld d,AT_MIXED
	jr z,1F
	ld a,(at_road)
	cp 20
	jr nc,1F
	ld c,AT_ROAD
	ld d,AT_WATER
1:	ld hl,at_buf
	rept ROW_BYTES
	ld (hl),c
	inc l
	endr
	ld h,high rl_dots		; the first gap: from rl_n's clock to rl_n + 1's (an island's
	ld a,(rl_n)			; left edge first, rl_n + 2 - 4)
	ld l,a
	ld b,(hl)
	ld a,(rl_n + 2)
	cp $FF
	ld a,(rl_n + 1)
	jr z,3F
	ld a,(rl_n + 2)
	sub 4
	ld c,a
	ld a,(rl_n + 1)
	cp c
	jr c,3F
	ld a,c
3:	ld l,a
	ld c,(hl)
	call .gap
	ld a,(rl_n + 2)			; the second: rl_n + 2's to rl_n + 3's
	cp $FF
	jr z,4F
	ld h,high rl_dots
	ld l,a
	ld b,(hl)
	ld a,(rl_n + 3)
	ld l,a
	ld c,(hl)
	call .gap
4:	ld a,(at_top)			; (at_done: k; made)
	rrca
	rrca
	rrca
	and $1F
	ld (at_done),a
	ret
; a gap from dot B to dot C: its columns with water (B / 8 to (C + 7) / 8) both's (D), those
; all water ((B + 7) / 8 to C / 8) AT_WATER. D kept
.gap	ld a,b
	rrca
	rrca
	rrca
	and $1F
	ld e,a
	ld a,c
	add a,7
	rrca
	rrca
	rrca
	and $1F
	push bc
	ld c,d
	call .fill
	pop bc
	ld a,b
	add a,7
	rrca
	rrca
	rrca
	and $1F
	ld e,a
	ld a,c
	rrca
	rrca
	rrca
	and $1F
	ld c,AT_WATER
; columns E to A (past it) C's
.fill	sub e
	ret c
	ret z
	ld b,a
	ld a,e
	add a,low at_buf
	ld l,a
	ld h,high at_buf
1:	ld (hl),c
	inc l
	djnz 1B
	ret

; No block's rows made (img_clear's, the start's): the colours made again at the next picture
at_clear:
	ld a,$FF
	ld (at_done),a
	xor a
	ld (at_state),a
	ret

; The start's end: the AY's noise, spr_draw's rows, sp_set's dots (the start's tables done
at_install:
	ld bc,$FFFD			; the noise's period: 31 (its slowest) always
	ld a,6
	out (c),a
	ld b,$BF
	ld a,31
	out (c),a
	ld hl,sd_rlo			; its rows' first bytes: (y5y4y3 000, 010y7y6 0y2y1y0)
1:	ld a,l
	and $38
	add a,a
	add a,a
	ld (hl),a
	inc h
	ld a,l
	and $C0
	rrca
	rrca
	rrca
	ld b,a
	ld a,l
	and 7
	or b
	or $40
	ld (hl),a
	dec h
	inc l
	jr nz,1B
	ld hl,sx_dot			; sp_set's: clock X's dot on the screen, k = X - RL_CLOCK0:
2:	ld a,l				; 8 + k + (k + 1) / 2 ($FF: off the screen's left, right)
	cp RL_CLOCK0 - 5
	jr c,.off
	sub RL_CLOCK0
	ld c,a
	jr c,.left
	inc a
	srl a
	add a,c
	jr c,.off
	add a,8
	jr c,.off
	cp 248
	jr c,.put
.off	ld a,$FF
	jr .put
.left	inc a				; (-5 to -1)
	sra a
	add a,c
	add a,8
.put	ld (hl),a
	inc l
	jr nz,2B
	ret

; ------------------------------------------------------------------------------------------
; The start's, run here (render_init.asm's place full: river_raid.asm, B4_CALL)
; pic_draw's blocks (render.asm: pp_rows), rows 0-159
pp_make:
	ld hl,pp_rows
	ld c,0
1:	ld b,c				; (row_addr: DE its first byte in screen A)
	call row_addr
	ld (hl),$31			; LD SP,nn: its end
	inc hl
	ld a,e
	add a,ROW_BYTES
	ld (hl),a
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$FD			; LD IY,nn: the next block, or pp_end
	inc hl
	ld (hl),$21
	inc hl
	ld a,c
	inc a
	cp RIVER_LINES
	ld de,pp_end
	jr z,2F
	ld d,h
	ld e,l
	inc de
	inc de
	inc de
2:	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$E9			; JP (HL)
	inc hl
	inc c
	ld a,c
	cp RIVER_LINES
	jr c,1B
	ret

; (the start's: no room in page $8000) rl_run's masks (river_raid.asm: rl_mask, rl_mask2) and dots (render.asm: rl_dots: clock k
; RL_CLOCK0 + k's k + (k + 1) / 2, k 0-160)
rl_masks:
	ld hl,rl_dots
1:	ld a,l
	sub RL_CLOCK0
	jr nc,2F
	xor a
2:	cp 161
	jr c,2F
	ld a,160
2:	ld c,a
	inc a
	srl a
	add a,c
	ld (hl),a
	inc l
	jr nz,1B
	ld hl,rl_mask
	ld a,$FF
1:	ld (hl),a
	inc l
	srl a
	jr nz,1B
	ld de,rl_mask2
	ld hl,rl_mask
	ld b,8
1:	ld c,(hl)
	push hl
	ld hl,rl_mask
	push bc
	ld b,8
2:	ld a,(hl)
	xor c
	ld (de),a
	inc e
	inc l
	djnz 2B
	pop bc
	pop hl
	inc l
	djnz 1B
	ret

