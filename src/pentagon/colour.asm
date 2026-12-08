; The river's colours' code run in bank 4 (B4_AT on, past the tank's: its own stream in
; RIVERRAI.C, unpack.asm; pn_page4.bin for the checks): at_make (render_line's, a line made:
; at_top, at_road: bank 0's span_top, road_row; bank 0 out), at_clear (img_clear's,
; spr_install's). render_init.asm: the rest (at_copy, the stubs, AT_*)
B4_BANK		equ 4
B4_AT		equ $F000
	assert TK_AT + 16 * TK_N * 6 <= B4_AT

; The line being made's (rl_n, span_top) into at_gv, the 8 lines' into at_buf
at_make:
	ld a,(at_top)			; IX: its at_gv entry (16 bytes: wf, wlx, ff, flx a gap, 2
	and 7				; gaps (one: twice), the road)
	rlca
	rlca
	rlca
	rlca
	ld ixl,a
	ld ixh,high at_gv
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
	ld hl,at_gv			; the 8 lines': the gaps' wf least, wlx most, ff most, flx least
	ld de,at_agg
	call .agg
	ld hl,at_gv + 4
	ld de,at_agg + 4
	call .agg
	ld hl,at_gv + 8			; the road on any
	xor a
	ld b,8
4:	or (hl)
	ld de,16
	add hl,de
	djnz 4B
	ld c,AT_LAND			; C: the bank's, D: both's
	ld d,AT_MIXED
	or a
	jr z,5F
	ld c,AT_ROAD
	ld d,AT_WATER
5:	ld hl,at_buf			; the row: the bank's, the gaps' both's, their water's
	ld b,ROW_BYTES
6:	ld (hl),c
	inc l
	djnz 6B
	ld a,d
	ld hl,at_agg
	call .fill
	ld a,d
	ld hl,at_agg + 4
	call .fill
	ld a,AT_WATER
	ld hl,at_agg + 2
	call .fill
	ld a,AT_WATER
	ld hl,at_agg + 6
; columns (HL) to (HL + 1) A's
.fill	ld e,a
	ld a,(hl)
	inc hl
	ld b,(hl)
	cp b
	ret nc
	ld c,a
	ld a,b
	sub c
	ld b,a
	ld a,c
	add a,low at_buf
	ld l,a
	ld h,high at_buf
	ld a,e
1:	ld (hl),a
	inc l
	djnz 1B
	ret
; a gap from dot B to dot C into IX on (IX + 4 after)
.gap	ld a,b
	rrca
	rrca
	rrca
	and $1F
	ld (ix + 0),a			; wf
	ld a,c
	add a,7
	rrca
	rrca
	rrca
	and $1F
	ld (ix + 1),a			; wlx
	ld a,b
	add a,7
	rrca
	rrca
	rrca
	and $1F
	ld (ix + 2),a			; ff
	ld a,c
	rrca
	rrca
	rrca
	and $1F
	ld (ix + 3),a			; flx
	inc ix
	inc ix
	inc ix
	inc ix
	ret
; the 8 lines' gap at HL (16 apart) into DE: the least, the most, the most, the least
.agg	ld bc,$FF00
	push de
	ld de,$00FF
	push bc
	pop ix				; (IXH: wf, IXL: wlx; D: ff, E: flx)
	ld b,8
1:	ld a,(hl)
	cp ixh
	jr nc,2F
	ld ixh,a
2:	inc l
	ld a,(hl)
	cp ixl
	jr c,2F
	ld ixl,a
2:	inc l
	ld a,(hl)
	cp d
	jr c,2F
	ld d,a
2:	inc l
	ld a,(hl)
	cp e
	jr nc,2F
	ld e,a
2:	ld a,l
	add a,13
	ld l,a
	djnz 1B
	ld a,d
	ld c,e
	pop hl
	ld b,a
	ld a,ixh
	ld (hl),a
	inc l
	ld a,ixl
	ld (hl),a
	inc l
	ld (hl),b
	inc l
	ld (hl),c
	ret

; The 8 lines' gaps before the first (at_make's at_gv): all the bank's (no water)
at_clear:
	ld hl,at_gv
	ld b,8
1:	ld (hl),31
	inc l
	ld (hl),0
	inc l
	ld (hl),31
	inc l
	ld (hl),0
	inc l
	ld (hl),31
	inc l
	ld (hl),0
	inc l
	ld (hl),31
	inc l
	ld (hl),0
	inc l
	ld (hl),0
	ld a,l
	add a,8
	ld l,a
	djnz 1B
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
	ld a,c				; (DE: at_stubs + AT_STUB cy)
	rrca
	rrca
	rrca
	and $1F
	ld de,at_stubs
	jr z,2F
	push hl
	ld b,a
	ld hl,AT_STUB
	ex de,hl
4:	add hl,de
	djnz 4B
	ex de,hl
	pop hl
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

; ------------------------------------------------------------------------------------------
; at_stubs (after spr_install: in its place)
at_make_stubs:
	ld hl,at_stubs
	ld de,$5800 + 1			; DE: the row's place, C: 8 cy, IX: the next block
	ld c,0
	ld ix,pp_rows + 8 * 7
1:	ld (hl),$08			; EX AF,AF'
	inc hl
	ld (hl),$D9			; EXX
	inc hl
	ld (hl),$11			; LD DE,nn
	inc hl
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$3E			; LD A,n
	inc hl
	ld (hl),c
	inc hl
	ld (hl),$FD			; LD IY,nn
	inc hl
	ld (hl),$21
	inc hl
	ld a,c
	cp RIVER_LINES - 8
	jr nz,2F
	ld ix,pp_end
2:	ld a,ixl
	ld (hl),a
	inc hl
	ld a,ixh
	ld (hl),a
	inc hl
	ld (hl),$C3			; JP at_copy
	inc hl
	ld (hl),low at_copy
	inc hl
	ld (hl),high at_copy
	inc hl
	push de
	ld de,8 * 8
	add ix,de
	pop de
	ld a,e
	add a,32
	ld e,a
	jr nc,3F
	inc d
3:	ld a,c
	add a,8
	ld c,a
	cp RIVER_LINES
	jr c,1B
	ret

