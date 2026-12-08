; The river's colours (attributes, 8 by 8 dots, all BRIGHT, ink black as in black and white:
; the paper the colour): a cell all bank green (AT_LAND; the bridge's road's AT_ROAD, white),
; with water blue (AT_WATER, AT_MIXED). By blocks of 8 lines (their numbers 8 k to 8 k + 7): at a block's first line
; (8 k + 7) its cells' row by that line (at_make), its code (colour_a.asm's at_build: LD DE,nn
; and PUSH DE, into AT_SLOTS + 64 k, bank RING_BANK); each picture past a cells' row's last row
; its stub (at_stubs: pp_make's blocks' next) runs its first line's block's (colour_a.asm's
; at_copy; a black picture, or no line: 0s), only while the colours change (at_pic).
;
; Here (bank 4, B4_AT on, past the tank's; its own stream in RIVERRAI.C, unpack.asm;
; pn_page4.bin for the checks): at_make (render_line's: at_top, at_road the line's number and
; bank 0's road_row), at_clear (img_clear's, the start's), at_install (colour_a.asm's code
; into its place, AT_CODE), and the start's code the page $8000 has no room for (B4_CALL)
B4_BANK		equ 4
B4_AT		equ $F000
	assert TK_AT + 16 * TK_N * 6 <= B4_AT
AT_LAND		equ $60
AT_MIXED	equ $48
AT_WATER	equ $48
AT_ROAD		equ $78
AT_END		equ $A500		; (colour_a.asm's code, the stubs, at_tab before it)
AT_SLOTS	equ $F700		; (bank RING_BANK) 32 blocks' rows' code (64 bytes each)
AT_V		equ $B400		; (over the cartridge's 6502 code, before its data)
at_buf		equ AT_V + 32		; at_make's: the row (ROW_BYTES)
at_top		equ AT_V + 64		; the line's number,
at_road		equ AT_V + 65		; the road's row (render_line's)
at_new		equ AT_V + 66		; a block's rows made since the last picture (at_pic)
AT_LINE		equ 4			; the line of a block its colours are by (8 k + 4: its middle)
at_pend		equ AT_V + 71		; the block whose colours are not made yet (at_copy: the one below
					; it's; $FF: none)
at_done		equ AT_V + 67		; a block just made: its rows' code to make (render_line's
					; at_build; $FF: none)
at_last		equ AT_V + 68		; the last picture's rd_top / 8 * 8 (at_pic)
at_black	equ AT_V + 69		; its 0s put (a black picture)
at_linked	equ AT_V + 70		; the stubs in the blocks
at_stack	equ AT_V + $80
	assert at_stack <= $B48D && high at_buf == high (at_buf + ROW_BYTES - 1)

; A block's middle line (rl_n, at_top 8 k + AT_LINE, at_road; any other: nothing) its cells' rows'
; attributes (at_buf: the bank's, its gaps' columns with water AT_MIXED, all water AT_WATER;
; the road's AT_ROAD, AT_WATER), at_done k (render_line's at_build: their code)
at_make:
	ld a,$FF
	ld (at_done),a
	ld a,(at_top)			; (a block's first line, 8 k + 7: it not made yet, at_pend)
	ld c,a
	and 7
	cp 7
	jr nz,1F
	ld a,c
	rrca
	rrca
	rrca
	and $1F
	ld (at_pend),a
	ret
1:	cp AT_LINE
	ret nz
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
	ld b,ROW_BYTES
2:	ld (hl),c
	inc l
	djnz 2B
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
	ld a,$FF
	ld (at_pend),a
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
	ld (at_last),a
	ld (at_pend),a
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
cr_pats:	db $DD, $77, $77, $00, $80, $08, $AA, $55, $55, $88, $22, $22	; (rd_pats' 2, 3, 4, 6)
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
