; The river's colours' code (colour.asm's at_install puts it at AT_CODE, past spr_draw: run
; with any bank at $C000, the lines' ring while a picture is drawn)

; A stub's (A: 8 cy; EX AF,AF' and EXX done: the lines' registers kept): the cells' row cy's
; attributes by its first line's (rd_top + 8 cy) block's code (AT_SLOTS + 64 k; no line:
; at_zcode), the stack at the row's end; then the next block (IY). at_tab's entry 4 cy: the
; row's end, the next block (row 8 cy + 8's; past the last row, pp_end)
at_copy:
	ld c,a
	rrca				; (4 cy)
	add a,low at_tab
	ld l,a
	adc a,high at_tab
	sub l
	ld h,a
	ld e,(hl)			; DE: the row's end
	inc hl
	ld d,(hl)
	inc hl
	ld a,(hl)
	ld iyl,a
	inc hl
	ld a,(hl)
	ld iyh,a
	ld a,(rd_top)
	add a,c
	ld c,a
	ld l,a
	ld h,high ln_hi
	ld a,(hl)
	cp high ln_ring			; (a line's: in the ring)
	ld hl,at_zcode
	jr c,.go
	ld a,c
	and $F8				; HL: AT_SLOTS + 64 k (8 k * 8)
	ld l,a
	rrca
	rrca
	rrca
	rrca
	rrca
	and 7
	add a,high AT_SLOTS
	ld h,a
	ld a,l
	add a,a
	add a,a
	add a,a
	ld l,a
.go	ex de,hl
	ld sp,hl
	ex de,hl
	jp (hl)
at_zcode:
	ld de,0
	rept ROW_BYTES / 2
	push de
	endr
	exx
	ex af,af'
	jp (iy)

; Each picture's start (pic_draw's): the cells' rows' stubs in the blocks (pp_make's: rows 8 cy
; + 7's next) only while the attributes change (the lines' blocks' place, rd_top / 8, moved;
; a block's rows made: at_new); a black picture's all 0 at once
at_pic:
	ld a,(pc_black)
	or a
	jr z,1F
	ld a,(at_black)			; (black: 0s once)
	or a
	ret nz
	inc a
	ld (at_black),a
	ld hl,$5800 + 1
	ld b,RIVER_LINES / 8
2:	push bc
	ld d,h
	ld e,l
	inc de
	ld (hl),0
	ld bc,ROW_BYTES - 1
	ldir
	ld de,32 - ROW_BYTES + 1
	add hl,de
	pop bc
	djnz 2B
	ld a,$FF			; (then all again)
	ld (at_last),a
	xor a
	jr .link
1:	ld (at_black),a
	ld a,(rd_top)
	and $F8
	ld hl,at_last
	cp (hl)
	ld (hl),a
	ld a,(at_new)
	jr z,3F
	ld a,1
3:	push af
	xor a
	ld (at_new),a
	pop af
; the stubs linked (A not 0) or not
.link	ld hl,at_linked
	cp (hl)
	ret z
	ld (hl),a
	or a
	ld hl,pp_rows + 8 * 6 + 5	; (row 7's block's LD IY operand)
	ld b,RIVER_LINES / 8
	ld de,at_stubs
	jr z,5F
4:	ld (hl),e			; the stubs
	inc hl
	ld (hl),d
	ld a,e
	add a,AT_STUB
	ld e,a
	jr nc,6F
	inc d
6:	push bc
	ld bc,8 * 8 - 1
	add hl,bc
	pop bc
	djnz 4B
	ret
5:	push hl				; the next blocks (the last's: pp_end)
	ld de,3
	add hl,de
	ex de,hl
	pop hl
	ld a,b
	dec a
	jr nz,7F
	ld de,pp_end
7:	ld (hl),e
	inc hl
	ld (hl),d
	ld de,8 * 8 - 1
	add hl,de
	djnz 5B
	ret

; Block A's row's code (render_line's, RING_BANK in: AT_SLOTS + 64 k) by it and the block below
; it (k + 1): their gaps' columns with water, all water, the road on any. IX, IY kept
at_build:
	ld c,a
	ld l,a				; HL: block k's, DE: k + 1's
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,AT_BLK
	add hl,de
	push hl
	ld a,c
	inc a
	and 31
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,de
	ex de,hl
	pop hl
	push bc
	ld bc,at_agg
	ld a,2
1:	push af
	ld a,(de)			; wf: the least
	cp (hl)
	jr c,2F
	ld a,(hl)
2:	ld (bc),a
	inc hl
	inc de
	inc c
	ld a,(de)			; wlx: the most
	cp (hl)
	jr nc,2F
	ld a,(hl)
2:	ld (bc),a
	inc hl
	inc de
	inc c
	ld a,(de)			; ff: the most
	cp (hl)
	jr nc,2F
	ld a,(hl)
2:	ld (bc),a
	inc hl
	inc de
	inc c
	ld a,(de)			; flx: the least
	cp (hl)
	jr c,2F
	ld a,(hl)
2:	ld (bc),a
	inc hl
	inc de
	inc c
	pop af
	dec a
	jr nz,1B
	ld a,(de)			; the road
	or (hl)
	ld c,AT_LAND			; C: the bank's, D: both's
	ld d,AT_MIXED
	jr z,3F
	ld c,AT_ROAD
	ld d,AT_WATER
3:	ld hl,at_buf			; the row: the bank's, the gaps' both's, their water's
	ld b,ROW_BYTES
4:	ld (hl),c
	inc l
	djnz 4B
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
	call .fill
	pop bc				; its code from the right: LD DE,nn and PUSH DE (PUSH DE alone:
	ld l,c				; the word in DE), then EXX, EX AF,AF', JP (IY)
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,AT_SLOTS
	add hl,de
	ex de,hl
	ld hl,at_buf + ROW_BYTES - 1
	ld bc,$FFFF
	ld a,ROW_BYTES / 2
5:	push af
	ld a,(hl)			; (its D, then its E)
	dec l
	cp b
	jr nz,6F
	ld a,(hl)
	cp c
	jr z,7F
6:	ld b,(hl)			; (B: E for now)
	inc l
	ld a,(hl)
	dec l
	ld c,b
	ld b,a
	ex de,hl
	ld (hl),$11
	inc hl
	ld (hl),c
	inc hl
	ld (hl),b
	inc hl
	ex de,hl
7:	ex de,hl
	ld (hl),$D5
	inc hl
	ex de,hl
	dec l
	pop af
	dec a
	jr nz,5B
	ex de,hl
	ld (hl),$D9			; EXX
	inc hl
	ld (hl),$08			; EX AF,AF'
	inc hl
	ld (hl),$FD			; JP (IY)
	inc hl
	ld (hl),$E9
	ld a,1				; (the screen's to change: at_pic)
	ld (at_new),a
	ret
; columns (HL) to (HL + 1) A's (at_buf)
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
