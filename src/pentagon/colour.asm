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
; bank 0's road_row), at_clear (img_clear's, the start's), at_install (colour_a.asm's code
; into its place, AT_CODE), and the start's code the page $8000 has no room for (B4_CALL)
B4_BANK		equ 4
B4_AT		equ $F000
	ifdef PN_SPR_MOVED
	assert TK_AT + 16 * TK_N * TK_ROW <= B4_AT
	endif
AT_LAND		equ $20
AT_MIXED	equ $28
AT_WATER	equ $28
AT_ROAD		equ $38
AT_END		equ $A500		; (colour_a.asm's code, at_rows before it)
	ifndef PN_RING_8000
AT_SLOT		equ 80			; (15 LD DE,nn and PUSH DE, LD HL,nn, JP (IY) at most)
AT_SLOTS	equ $FF00 - 32 * AT_SLOT	; (bank RING_BANK) 32 blocks' rows' code
	else
AT_SLOT		equ 15 * 4 + 3 + 2	; (PN_RING_8000: bank 7's, river_raid.asm's past spr_draw7)
	endif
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
	ifdef PN_TWO_SCREENS
	ld (at_state + 1),a		; (screen B's)
	endif
	ret

; colour_a.asm's code into AT_CODE, spr_draw (spr_draw.asm) into SPR_DRAW_AT (the start's tables done
at_install:
	ifndef PN_RING_8000
	ld hl,AT_CA_FROM
	ld de,AT_CODE
	ld bc,ca_end - ca_image
	ldir
	endif
	ifdef PN_SPR_MOVED
	ld hl,SD_FROM			; spr_draw (spr_draw.asm)
	ld de,spr_draw
	ld bc,spr_draw_end - spr_draw
	ldir
	endif
	ld hl,AN_FROM			; ay_noise (sound_ay_noise.asm)
	ld de,AY_NOISE_AT
	ld bc,an_end - AY_NOISE_AT
	ldir
	ld bc,$FFFD			; the noise's period: 31 (its slowest) always
	ld a,6
	out (c),a
	ld b,$BF
	ld a,31
	out (c),a
	ifndef PN_RING_8000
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
	endif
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
; pic_draw's blocks (render.asm: pp_rows, made at PP_BUILD), rows 0-159
pp_make:
	ld hl,PP_BUILD
	ld c,0
1:	ld b,c				; (row_addr: DE its first byte in screen A)
	call row_addr
	ld (hl),$31			; LD SP,nn: its end
	inc hl
	ld a,e
	add a,ROW_BYTES
	ld (hl),a
	inc hl
	ifdef PN_TWO_SCREENS
	ld a,d
	or $80				; ($C000 on: both screens', render.asm's pd_rows)
	ld (hl),a
	else
	ld (hl),d
	endif
	inc hl
	ld (hl),$FD			; LD IY,nn: the next block, or pp_end
	inc hl
	ld (hl),$21
	inc hl
	ld a,c
	inc a
	cp RIVER_LINES
	ifdef PN_TWO_SCREENS
	ld de,pd_end			; (bank 7 again: render.asm's)
	else
	ld de,pp_end
	endif
	jr z,2F
	push hl				; (the next block where it runs: pp_rows's)
	ld de,pp_rows - PP_BUILD + 3
	add hl,de
	ex de,hl
	pop hl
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

; ------------------------------------------------------------------------------------------
; cq_pieces with the bank rd_pats' brightness 2, 3, 4, 6 (cq_road, 3 pages each by set: rl_banks'
; rl_road 1-4): each piece's word its dots of the bank that pattern (the bank left of the
; edge: those before its first dot o; right: those from o + 6; o 11 on two words, the first's
; from dot 16, the second's from 0)
cr_pats:	db $DD, $77, $77, $AA, $DD, $77, $AA, $55, $55, $88, $22, $22	; (rd_pats' 2, 3, 4, 6)
cq_roads:
	ld de,cq_road
	ld b,4
1:	push bc
	ld hl,cq_pieces
	ld bc,3 * 256
	ldir
	pop bc
	djnz 1B
	ld ix,cr_pats
	ld hl,cq_road + 1		; HL: a piece's first word's
.page	ld a,(ix + 0)
	ld (cr_pat),a
	inc ix
	ld c,2 * 16			; C: the pieces left
.piece	ld a,l				; B: its o, the side by bit 7 of L (128 a side)
	rrca
	rrca
	rrca
	and $0F
	ld b,a
	bit 7,l
	jr nz,.right
	ld a,b				; the bank left: the first o dots of its word from dot 0 (o 11
	cp 11				; on: its second, the first's from dot 16)
	jr c,2F
	push hl
	inc hl
	inc hl
	inc hl
	inc hl
	call .ones
	call .put
	pop hl
	jr .next
2:	call .ones
	jr .and
.right	ld a,b				; the bank right: dots from o + 6
	cp 11
	jr c,2F
	sub 10				; (o 11 on: the first word dots 16 on, from o - 10; the
	call .ones			; second word all the bank's from o + 6 - 16: none, o < 16)
	call .put
	jr .next
2:	add a,6
	call .ones
.and	call .put
.next	ld a,l
	add a,8
	ld l,a
	jr nc,1F
	inc h
1:	dec c
	jr nz,.piece
	ld a,h
	cp high cq_road + 12
	jr nz,.page
	ret
; DE: the first A dots 0, the rest 1 (big-endian: D the first byte)
.ones	ld de,$FFFF
	or a
	ret z
1:	srl d
	rr e
	dec a
	jr nz,1B
	ret
; the word at HL: the bank's dots (left: not DE's; right: DE's) the road's pattern
.put	bit 7,l
	jr nz,1F
	ld a,d
	cpl
	ld d,a
	ld a,e
	cpl
	ld e,a
1:	ld a,d				; (DE: the bank's)
	call .dot
	inc hl
	ld a,e
	call .dot
	dec hl
	ret
.dot	ld b,a
	cpl
	and (hl)
	ld (hl),a
	ld a,(cr_pat)
	and b
	or (hl)
	ld (hl),a
	ret
cr_pat:		ds 1

; at_rows (after at_install: past AT_CODE's), 8 bytes each, the colours' rows 2-19 (CL_TOP /
; 8 to CL_END / 8 - 1) as the river's rows (pp_make's): LD SP, the row's end; LD IY, the
; next (past the last: pp_end); JP (HL) (each block's code puts the next's in HL)
	ifndef PN_RING_8000
at_make_rows:
	ld hl,at_rows
	ld de,$5800 + 32 * CL_TOP / 8 + 31	; DE: the row's end
	ld b,(CL_END - CL_TOP) / 8
1:	ld (hl),$31			; LD SP,nn
	inc hl
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$FD			; LD IY,nn
	inc hl
	ld (hl),$21
	inc hl
	push de
	ld d,h
	ld e,l
	inc de
	inc de
	inc de
	ld a,b
	dec a
	jr nz,2F
	ld de,pd_rows			; (the last's: then the river's rows)
2:	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$E9			; JP (HL)
	inc hl
	pop de
	ld a,e
	add a,32
	ld e,a
	jr nc,3F
	inc d
3:	djnz 1B
	ret
	endif
