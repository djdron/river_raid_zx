; The river's colours (attributes, 8 by 8 dots): a cell all bank (AT_LAND: its dots green on
; black; the bridge's road's AT_ROAD, black on white), all water (AT_WATER: paper blue, ink
; black for the sprites), or both (AT_MIXED: paper blue, the bank's dots green; with the road
; AT_WATER). By blocks of 8 lines (their numbers 8 k to 8 k + 7): each line's gaps (at_make,
; when it is made) into its block's (AT_BLK + 16 k: per gap the columns with water, wf to
; wlx, the least and the most, those all water, ff to flx, the most and the least; the road);
; at a block's first line (8 k + 7) the cells' rows' code for a row from a line of the block
; below it, just made (k + 1, with k + 2: the row in them, wherever it starts), then for one
; from this block by its first line so far (k, with k + 1) (colour_a.asm's at_build: LD DE,nn
; and PUSH DE, into AT_SLOTS + 64 k, bank RING_BANK); each picture past a cells' row's last row
; its stub (at_stubs: pp_make's blocks' next) runs its first line's block's (colour_a.asm's
; at_copy; a black picture, or no line: 0s).
;
; Here (bank 4, B4_AT on, past the tank's; its own stream in RIVERRAI.C, unpack.asm;
; pn_page4.bin for the checks): at_make (render_line's: at_top, at_road the line's number and
; bank 0's road_row), at_clear (img_clear's, the start's), at_install (colour_a.asm's code
; into its place, AT_CODE), and the start's code the page $8000 has no room for (B4_CALL)
B4_BANK		equ 4
B4_AT		equ $F000
	assert TK_AT + 16 * TK_N * 6 <= B4_AT
AT_LAND		equ $04
AT_MIXED	equ $4C
AT_WATER	equ $48
AT_ROAD		equ $38
AT_BLK		equ $A500		; 32 blocks' (16 bytes each: wf, wlx, ff, flx, a gap's; the road)
AT_SLOTS	equ $F700		; (bank RING_BANK) 32 blocks' rows' code (64 bytes each)
AT_V		equ $B400		; (over the cartridge's 6502 code, before its data)
at_line		equ AT_V		; at_make's: the line's gaps, the road (9 bytes)
at_agg		equ AT_V + 16		; at_build's: the 2 blocks' (9)
at_buf		equ AT_V + 32		; the row (ROW_BYTES)
at_top		equ AT_V + 64		; the line's number,
at_road		equ AT_V + 65		; the road's row (render_line's)
at_new		equ AT_V + 66		; a block's rows made since the last picture (at_pic)
at_done		equ AT_V + 67		; a block's first line made: the block ($FF: none; render_line's
					; at_build: k + 1's, then k's)
at_last		equ AT_V + 68		; the last picture's rd_top / 8 * 8 (at_pic)
at_black	equ AT_V + 69		; its 0s put (a black picture)
at_linked	equ AT_V + 70		; the stubs in the blocks
at_stack	equ AT_V + $80
	assert at_stack <= $B48D && high at_buf == high (at_buf + ROW_BYTES - 1) && AT_BLK + 32 * 16 <= dk_tab

; The line being made's (rl_n, at_top, at_road) gaps into its block's
at_make:
	ld ix,at_line
	ld h,high rl_dots		; the first gap: from rl_n's clock to rl_n + 1's (an island's
	ld a,(rl_n)			; left edge first, rl_n + 2 - 4)
	ld l,a
	ld b,(hl)
	ld a,(rl_n + 2)
	cp $FF
	ld a,(rl_n + 1)
	jr z,1F
	ld a,(rl_n + 2)
	sub 4
	ld c,a
	ld a,(rl_n + 1)
	cp c
	jr c,1F
	ld a,c
1:	ld l,a
	ld c,(hl)
	call .gap
	ld a,(rl_n + 2)			; the second: rl_n + 2's to rl_n + 3's (none: the first's)
	cp $FF
	jr z,2F
	ld l,a
	ld b,(hl)
	ld a,(rl_n + 3)
	ld l,a
	ld c,(hl)
2:	call .gap
	xor a				; the road (not on a flashing line)
	ld b,a
	ld a,(rl_n + 5)
	cp 224
	jr z,3F
	ld a,(at_road)
	cp 20
	jr nc,3F
	inc b
3:	ld (ix + 0),b
	ld a,(at_top)			; HL: its block's (AT_BLK + 16 k)
	ld c,a
	and $F8
	ld l,a
	ld h,0
	add hl,hl
	ld de,AT_BLK
	add hl,de
	ld de,at_line
	ld a,c				; its first line (8 k + 7): the line's
	and 7
	cp 7
	jr nz,4F
	ex de,hl
	ld bc,9
	ldir
	jr .made
4:	ld b,2				; else the least, the most, the most, the least
5:	ld a,(de)
	cp (hl)
	jr nc,6F
	ld (hl),a
6:	inc l
	inc e
	ld a,(de)
	cp (hl)
	jr c,6F
	ld (hl),a
6:	inc l
	inc e
	ld a,(de)
	cp (hl)
	jr c,6F
	ld (hl),a
6:	inc l
	inc e
	ld a,(de)
	cp (hl)
	jr nc,6F
	ld (hl),a
6:	inc l
	inc e
	djnz 5B
	ld a,(de)
	or (hl)
	ld (hl),a
.made	ld a,(at_top)			; a block's first line (8 k + 7): render_line's at_build (block
	ld c,a				; k + 1 made, k by its first line so far)
	rrca
	rrca
	rrca
	and $1F
	ld b,a
	ld a,c
	and 7
	cp 7
	ld a,b
	jr z,7F
	ld a,$FF
7:	ld (at_done),a
	ret
; a gap from dot B to dot C into IX on (IX + 4 after): wf, wlx, ff, flx
.gap	ld a,b
	rrca
	rrca
	rrca
	and $1F
	ld (ix + 0),a
	ld a,c
	add a,7
	rrca
	rrca
	rrca
	and $1F
	ld (ix + 1),a
	ld a,b
	add a,7
	rrca
	rrca
	rrca
	and $1F
	ld (ix + 2),a
	ld a,c
	rrca
	rrca
	rrca
	and $1F
	ld (ix + 3),a
	inc ix
	inc ix
	inc ix
	inc ix
	ret

; No block made: all the bank's (no water)
at_clear:
	ld hl,AT_BLK
	ld b,32
1:	ld c,2
2:	ld (hl),31
	inc hl
	ld (hl),0
	inc hl
	ld (hl),31
	inc hl
	ld (hl),0
	inc hl
	dec c
	jr nz,2B
	ld (hl),0
	ld de,8
	add hl,de
	djnz 1B
	ld a,$FF
	ld (at_done),a
	ld (at_last),a
	xor a
	ld (at_black),a
	ret

; colour_a.asm's code into AT_CODE (after spr_install)
at_install:
	ld hl,AT_CA_FROM
	ld de,AT_CODE
	ld bc,ca_end - ca_image
	ldir
	ret

; ------------------------------------------------------------------------------------------
; The start's, run here (render_init.asm's place full: river_raid.asm, B4_CALL)
; pic_draw's blocks (render.asm: pp_rows), rows 1-159
pp_make:
	ld hl,pp_rows
	ld c,1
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
	ld (hl),$FD			; LD IY,nn: the next block, or pp_end; past a cells' row's
	inc hl				; last row its stub (at_stubs: its colours, then the next)
	ld (hl),$21
	inc hl
	ld a,c
	and 7
	cp 7
	jr nz,3F
	ld a,c				; (DE: at_stubs + AT_STUB cy: 7 cy)
	rrca
	rrca
	rrca
	and $1F
	ld e,a
	add a,a
	add a,a
	add a,a
	sub e
	add a,low at_stubs
	ld e,a
	ld a,high at_stubs
	adc a,0
	ld d,a
	jr 2F
3:	ld a,c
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

; at_stubs (after at_install: past AT_CODE's), AT_STUB bytes each, the cells' row cy's: EX AF,
; AF', EXX, LD A,8 cy, JP at_copy; at_tab (4 bytes each): the row's end, the next block
at_make_stubs:
	ld hl,at_stubs
	ld ix,at_tab
	ld de,$5800 + 31		; DE: the row's end, C: 8 cy
	ld c,0
1:	ld (hl),$08			; EX AF,AF'
	inc hl
	ld (hl),$D9			; EXX
	inc hl
	ld (hl),$3E			; LD A,n
	inc hl
	ld (hl),c
	inc hl
	ld (hl),$C3			; JP at_copy
	inc hl
	ld (hl),low at_copy
	inc hl
	ld (hl),high at_copy
	inc hl
	ld (ix + 0),e
	ld (ix + 1),d
	push hl
	ld a,c				; the next block: pp_rows + 8 (8 cy + 7)
	add a,7
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	push de
	ld de,pp_rows
	add hl,de
	pop de
	ld a,c
	cp RIVER_LINES - 8
	jr nz,2F
	ld hl,pp_end
2:	ld (ix + 2),l
	ld (ix + 3),h
	pop hl
	ld a,e
	add a,32
	ld e,a
	jr nc,3F
	inc d
3:	inc ix
	inc ix
	inc ix
	inc ix
	ld a,c
	add a,8
	ld c,a
	cp RIVER_LINES
	jr c,1B
	ld a,1				; (pp_make's blocks: the stubs in them)
	ld (at_linked),a
	ret
