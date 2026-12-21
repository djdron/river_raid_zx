; The 48K's colours (in colour: colour_on, the C key): the river's rows' attributes, ink black,
; the paper by the cells (as colour.asm's: the bank's AK_LAND, the road's AK_ROAD, a cell with
; water AK_WATER). By blocks of 8 lines (their numbers 8 k to 8 k + 7): each its middle line's
; (8 k + AK_LINE) cells as that line is made (ak_make, rq_make's: its numbers rl_n, the frame's
; road_row), kept as an entry of AK; a picture's character row cy (2-19) block rd_top / 8 + cy's
; (as the 128K's). Their attributes are put all at once at the picture's row 64 (ak_batch: in
; every row's window of the beam, as their dots are), in a picture whose blocks moved: when
; rd_top / 8 is one less, a row's block was the one before's in it, so only the cells that
; differ (the entry's runs, worked out by ak_make: ~2 cells a row, in ~12 rows of the 18); else
; (the colours just on) all of them; none in the others (the attributes still right).
;
; Here: copied by start from its image (ak_image) to AK_CODE, over what the game never reads of
; the cartridge ($B500-$B7F3: the 6502 code past the road's colours, the objects' colours); AK at
; $B800 (its scrolling line's text); ak_new, ak_old at $BF00 (its panel's symbols)
AK_LAND		equ $20
AK_WATER	equ $28
AK_ROAD		equ $38
AK_LINE		equ 4
AK		equ $B800		; 32 entries of 8: the bank's colour, gap 1's first column and
					; past its last, gap 2's (none: 0, 0); then the cells that differ
					; from block k + 1's: 0 none, $FF too many, else up to 3 runs of
					; 1-2 cells (AK_RUN), 0 past the last
AK_RUN		equ $80			; a run: + $40 water (else the bank's), + $20 two cells, + its
					; column

; The newest line (span_top; rl_n its numbers): its block's entry, if its middle line
ak_make:
	ld a,(span_top)
	ld b,a
	and 7
	cp AK_LINE
	ret nz
	ld a,b
	and $F8
	ld e,a
	ld d,high AK			; DE: the entry
	ld a,(rl_n + 5)			; the bank's: the road's by road_row (not on a flashing line)
	cp 224
	ld c,AK_LAND
	jr z,1F
	ld a,(road_row)
	cp 20
	jr nc,1F
	ld c,AK_ROAD
1:	ld a,c
	ld (de),a
	inc e
	ld h,high rl_dots		; gap 1: from rl_n's clock to rl_n + 1's (an island's left
	ld a,(rl_n)			; edge first, rl_n + 2 - 4)
	ld l,a
	ld b,(hl)
	ld a,(rl_n + 2)
	cp $FF
	ld a,(rl_n + 1)
	jr z,2F
	ld a,(rl_n + 2)
	sub 4
	ld c,a
	ld a,(rl_n + 1)
	cp c
	jr c,2F
	ld a,c
2:	ld l,a
	ld c,(hl)
	call .gap
	ld a,(rl_n + 2)			; gap 2: rl_n + 2's to rl_n + 3's (none: 0, 0)
	cp $FF
	jr z,3F
	ld l,a
	ld b,(hl)
	ld a,(rl_n + 3)
	ld l,a
	ld c,(hl)
	call .gap
	jr 4F
3:	xor a
	ld (de),a
	inc e
	ld (de),a
	inc e
4:	ld a,e				; its cells, block k + 1's
	sub 5
	ld l,a
	ld h,d
	push hl
	ld de,ak_new
	call ak_cells
	ld a,l
	add a,8
	ld l,a
	ld de,ak_old
	call ak_cells
	pop hl
	ld a,l				; the runs of those that differ: DE
	add a,5
	ld e,a
	ld d,h
	ld hl,ak_new
	ld c,3				; (runs left)
.d	ld a,l
	cp low ak_new + ROW_BYTES
	jr nc,.end
	ld a,(hl)
	set 5,l				; (ak_old: + 32)
	cp (hl)
	res 5,l
	jr nz,5F
	inc l
	jr .d
5:	dec c
	jp m,.many
	ld b,a				; (its colour)
	cp AK_WATER
	ld a,l
	jr nz,6F
	sub low ak_new
	or AK_RUN + $40
	jr 7F
6:	sub low ak_new
	or AK_RUN
7:	ld (de),a
	inc l				; (the next: as this one now, and changed: two)
	ld a,l
	cp low ak_new + ROW_BYTES
	jr nc,8F
	ld a,(hl)
	cp b
	jr nz,8F
	set 5,l
	cp (hl)
	res 5,l
	jr z,8F
	ld a,(de)
	or $20
	ld (de),a
	inc l
8:	inc e
	jr .d
.end	ld a,e				; (past the last: 0)
	and 7
	ret z
	xor a
	ld (de),a
	ret
.many	ld a,e				; (E past its runs, maybe the next entry's)
	dec a
	and $F8
	or 5
	ld e,a
	ld a,$FF
	ld (de),a
	ret
; the gap from dot B to dot C: its columns (B / 8, (C + 7) / 8) to DE's
.gap	ld a,b
	rrca
	rrca
	rrca
	and $1F
	ld (de),a
	inc e
	ld a,c
	add a,7
	rrca
	rrca
	rrca
	and $1F
	ld (de),a
	inc e
	ret

; Entry HL's cells (its row) into DE (ROW_BYTES, in a page); HL kept
ak_cells:
	push hl
	push de
	ld a,(hl)			; the bank's colour all over
	rept ROW_BYTES
	ld (de),a
	inc e
	endr
	pop de
	ld b,2				; the gaps' water
2:	inc l
	ld a,(hl)
	inc l
	ld c,(hl)
	push de
	push bc
	ld b,a
	ld a,c
	sub b
	jr z,4F
	jr c,4F
	ld c,a
	ld a,e
	add a,b
	ld e,a
	ld a,AK_WATER
3:	ld (de),a
	inc e
	dec c
	jr nz,3B
4:	pop bc
	pop de
	djnz 2B
	pop hl
	ret

; Before a picture (rv_draw's): in colour (pc_colour) ak_go by the blocks moved since the last
; picture in colour (ak_k: $FF none yet, the attributes not the colours' (river_on)); ak_e the
; entry before row 2's; rv_rows' jump at row 64 to ak_batch or not (none to put)
ak_pic:
	ld a,(pc_colour)		; (not in colour: none; after, all)
	or a
	jr z,.off
	ld a,(river_on)
	cp 2
	jr z,.on
.off	ld a,$FF
	ld (ak_k),a
	ld a,(pc_colour)
	or a
	jr nz,.on
	ld (ak_go),a
	ld hl,rv_rows.lp
	jr 2F
.on	ld a,(rd_top)
	rrca
	rrca
	rrca
	and $1F
	ld c,a				; C: rd_top / 8
	ld a,(ak_k)
	ld b,2				; (all)
	cp $FF
	jr z,1F
	ld b,0				; (none)
	cp c
	jr z,1F
	dec a
	and $1F
	cp c
	ld b,1				; (by the runs)
	jr z,1F
	ld b,2
1:	ld a,c
	ld (ak_k),a
	ld a,b
	ld (ak_go),a
	ld a,c				; (block rd_top / 8 + 1's: ak_batch's next one row 2's)
	inc a
	add a,a
	add a,a
	add a,a
	ld (ak_e),a
	ld hl,rv_rows.lp		; rv_rows' row 64: to ak_batch if any to put
	ld a,b
	or a
	jr z,2F
	ld hl,ak_batch
2:	ld (rv_rows.cj1 + 1),hl
	ret

; rv_rows' at row 64 (the screen's second third: cj1; SP not the stack): every row's colours
; (rows 2-19, ak_go 1: by their blocks' runs, none if the same; 2: all of each), cj1 back
; to rv_rows.lp. All at once there: the beam past row 159 in the frame shown (~50 000 ticks
; after its INT) and not yet at row 16 in the next (~87 800), the picture's row 64 ~46 000-
; 82 000 (a few cells of rows 17-19 a frame early in the quickest)
ak_batch:
	ld (ak_sp),sp
	ld sp,ak_stack
	ld (ak_ix),ix
	ld hl,rv_rows.lp
	ld (rv_rows.cj1 + 1),hl
	ld a,(ak_e)
	add a,8 + 5
	ld e,a
	ld d,high AK			; DE: the row's block's entry + 5 (its runs)
	ld hl,$5800 + 32 * (RV_TOP / 8) + SCREEN_COL	; HL: the row's column 0's attribute
	ld b,0 + (RIVER_LINES - RV_TOP) / 8
	ld a,(ak_go)
	dec a
	push hl
	ld hl,.row			; (each row's: .row, or all of it, .all)
	jr z,1F
	ld hl,.all
1:	ld (.next + 1),hl
	pop hl
	inc b
	jr 2F
.row	ld a,(de)			; (none: the same)
	or a
	jr nz,.do
.skip	ld a,e
	add a,8
	ld e,a
	ld a,l
	add a,32
	ld l,a
	jr nc,2F
	inc h
2:	dec b
.next	jp nz,.row
	ld ix,(ak_ix)
	ld sp,(ak_sp)
	jp rv_rows.lp
.do	push hl
	ld a,l				; IXH: column 0's
	ld ixh,a
	ld a,e
	sub 5
	ld e,a
	ld a,(de)
	ld c,a				; C: the bank's colour
	ld a,e
	add a,5
	ld e,a
	ld a,(de)
	inc a
	jr z,.full			; ($FF: all of it)
.run	ld a,(de)
	or a
	jr z,.done
	inc e
	ld ixl,a
	and $1F
	add a,ixh
	ld l,a
	ld a,ixl
	and $20				; (two cells)
	ld a,ixl
	jr z,3F
	and $40
	jr z,2F
	ld (hl),AK_WATER
	inc l
	ld (hl),AK_WATER
	jr 5F
2:	ld (hl),c
	inc l
	ld (hl),c
	jr 5F
3:	and $40
	jr z,4F
	ld (hl),AK_WATER
	jr 5F
4:	ld (hl),c
5:	ld a,e
	and 7
	jr nz,.run
.done	ld a,e				; (+ 5 again)
	dec a
	and $F8
	or 5
	ld e,a
	pop hl
	jr .skip
.full	call ak_full
	jr .done
.all	push hl				; (every row all of it)
	ld a,l
	ld ixh,a
	ld a,e
	sub 5
	ld e,a
	ld a,(de)
	ld c,a
	call ak_full
	jr .done
; A row's attributes all of it (DE its entry, + 5 past; C its bank's colour, IXH column 0's, H
; the row's page): the bank's colour, the gaps' water; DE + 4 past (B kept)
ak_full:
	push bc
	ld a,e
	and $F8
	ld e,a
	ld a,ixh
	ld l,a
	ld b,ROW_BYTES
1:	ld (hl),c
	inc l
	djnz 1B
	ld c,2
2:	inc e
	ld a,(de)
	inc e
	add a,ixh
	ld l,a
	ld a,(de)
	add a,ixh
	sub l
	jr z,4F
	jr c,4F
3:	ld (hl),AK_WATER
	inc l
	dec a
	jr nz,3B
4:	dec c
	jr nz,2B
	pop bc
	ret

ak_k:		db $FF			; the block rd_top / 8 the attributes are for ($FF: none)
ak_go:		db 0			; the picture's: 0 none, 1 by the runs, 2 all
ak_e:		db 0			; the entry being put (its low byte)
ak_sp:		dw 0
ak_ix:		dw 0
		ds 8
ak_stack:
ak_new		equ $BF00		; ak_make's: its block's cells, block k + 1's (the cartridge's
ak_old		equ ak_new + 32		; panel's symbols there, pn_init's at the start only)
	assert ak_old == ak_new + 32 && high ak_new == high (ak_old + ROW_BYTES)
