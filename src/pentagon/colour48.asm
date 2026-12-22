; The 48K's colours (in colour: colour_on, the C key): the river's rows' attributes, ink black,
; the paper by the cells (as colour.asm's: the bank's AK_LAND, the road's AK_ROAD, a cell with
; water AK_WATER). By blocks of 8 lines (their numbers 8 k to 8 k + 7): each its middle line's
; (8 k + AK_LINE) cells as that line is made (ak_make, rq_make's: its numbers lq_n, the frame's
; road_row), kept as an entry of AK; a picture's character row cy (2-19) block rd_top / 8 + cy's
; (as the 128K's). Their attributes are put all at once before the picture, in the wait for
; the beam (ak_pre: so a frame before its dots), whole rows, in a picture whose blocks moved:
; when rd_top / 8 is one less, a row's block was the one before's in it, so not those the same
; as it (~6 of the 18); else (the colours just on) all of them; none in the others.
;
; Here: copied by start from its image (ak_image) to AK_CODE, over what the game never reads of
; the cartridge ($B500-$B7F3: the 6502 code past the road's colours, the objects' colours); AK at
; $B800 (its scrolling line's text)
AK_LAND		equ $20
AK_WATER	equ $28
AK_ROAD		equ $38
AK_LINE		equ 4
AK		equ $B800		; 32 entries of 8: the bank's colour, gap 1's first column and
					; past its last, gap 2's (none: 0, 0), 1 if the same as block
					; k + 1's

; The newest line (span_top; lq_n its numbers): its block's entry, if its middle line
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
	ld a,(lq_n + 5)			; the bank's: the road's by road_row (not on a flashing line)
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
	ld h,high rl_dots		; gap 1: from lq_n's clock to lq_n + 1's (an island's left
	ld a,(lq_n)			; edge first, lq_n + 2 - 4)
	ld l,a
	ld b,(hl)
	ld a,(lq_n + 2)
	cp $FF
	ld a,(lq_n + 1)
	jr z,2F
	ld a,(lq_n + 2)
	sub 4
	ld c,a
	ld a,(lq_n + 1)
	cp c
	jr c,2F
	ld a,c
2:	ld l,a
	ld c,(hl)
	call .gap
	ld a,(lq_n + 2)			; gap 2: lq_n + 2's to lq_n + 3's (none: 0, 0)
	cp $FF
	jr z,3F
	ld l,a
	ld b,(hl)
	ld a,(lq_n + 3)
	ld l,a
	ld c,(hl)
	call .gap
	jr 4F
3:	xor a
	ld (de),a
	inc e
	ld (de),a
	inc e
4:	ld a,e				; the same as block k + 1's (5 bytes)? (+ 5: 1)
	sub 5
	ld e,a
	add a,8
	ld l,a
	ld h,d
	ld bc,$0501
5:	ld a,(de)
	cp (hl)
	jr z,6F
	ld c,0
6:	inc e
	inc l
	djnz 5B
	ld a,c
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

; Z: the picture's first row's line (rd_top + RV_TOP: the rows above it not drawn, their lines
; rendered RQ_LAG later) older than the clearing (black_row: img_clear's), the picture all black
ak_top:
	ld a,(rd_top)
	add a,RV_TOP
	ld l,a
	ld h,high ln_hi
	ld a,(hl)
	cp high (black_row + RV_PAD)
	ret nz
	dec h
	ld a,(hl)
	cp low (black_row + RV_PAD)
	ret

; Before a picture (ak_pre's): in colour (pc_colour) ak_go by the blocks moved since the last
; picture in colour (ak_k: $FF none yet, the attributes not the colours' (river_on)); ak_e the
; entry before row 2's
ak_pic:
	ld a,(pc_colour)		; (not in colour: none; after, all)
	or a
	jr z,.off
	call ak_top			; (pic_draw's all black: none either)
	jr nz,2F
	xor a
	ld (ak_go),a
	dec a
	ld (ak_k),a
	ret
2:	ld a,(river_on)
	cp 2
	jr z,.on
.off	ld a,$FF
	ld (ak_k),a
	ld a,(pc_colour)
	or a
	jr nz,.on
	ld (ak_go),a
	ret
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
	ret

; m48's, before a picture: its colours (ak_pic, ak_batch), their time in ih_wk (int48.asm: 16
; ticks a unit)
ak_pre:
	call ak_pic
	ld a,(ak_go)
	or a
	ret z
	call ak_batch
	ld l,a				; (50 a row, 70 more: pncheck's PNIHCAL, up to ~1200 a row
	ld h,0				; with few of them)
	add hl,hl
	ld d,h
	ld e,l
	add hl,hl
	add hl,hl
	add hl,de
	ld d,h
	ld e,l
	add hl,hl
	add hl,hl
	add hl,de
	ld de,70
	add hl,de
	ld de,(ih_wk)
	add hl,de
	ld (ih_wk),hl
	ret

; Every row's colours (rows 2-19, ak_go 1: not those the same as the one before; 2: all of
; them): A the rows put. Before the picture, so a frame before its dots (in the cells that
; differ): the colours by blocks of 8 lines anyway, the river moved by lines
ak_batch:
	xor a
	ld (ak_cnt),a
	ld a,(ak_e)
	ld e,a
	ld d,high AK			; DE: the row's block's entry (before row 2's)
	ld hl,$5800 + 32 * (RV_TOP / 8) + SCREEN_COL	; HL: the row's attributes
	ld b,0 + (RIVER_LINES - RV_TOP) / 8
.row	ld a,e
	add a,8
	ld e,a
	ld a,(ak_go)			; (ak_go 1: none if the same as the one before's)
	dec a
	jr nz,1F
	set 2,e
	inc e
	ld a,(de)
	dec e
	res 2,e
	or a
	jr nz,.skip
1:	push bc
	push de
	push hl
	ld a,(ak_cnt)
	inc a
	ld (ak_cnt),a
	ld a,(de)			; each cell once, left to right, as it will stay (the beam
	ld (.bk + 1),a			; on the row as it is put: never the bank's colour on the
	ld c,0				; water, a frame's stripe): the bank to gap 1, its water, the
	call .bk			; bank to gap 2, its water, the bank to the row's end
	call .wt
	call .bk
	call .wt
	ld a,ROW_BYTES
	call .bk2
	pop hl
	pop de
	pop bc
.skip	ld a,l
	add a,32
	ld l,a
	jr nc,3F
	inc h
3:	djnz .row
	ld a,(ak_cnt)
	ret
.p0					; (int48.asm's irq48: none of SP's here now)
.p1
; C the column so far, DE the entry's byte before the next gap's column: from C to it the bank
; (.bk), the water (.wt); .bk2: to A
.wt	ld a,AK_WATER
	jr 1F
.bk	ld a,0
1:	ld (.wa + 1),a
	inc e
	ld a,(de)
	jr 2F
.bk2	ld b,a
	ld a,(.bk + 1)
	ld (.wa + 1),a
	ld a,b
2:	ld b,a
	sub c
	ret z
	ret c
	ld c,b
	add a,a				; (its cells' code: 2 bytes each, from the end)
	neg
	add a,low (ak_wfill + 2 * ROW_BYTES)
	ld (.wc + 1),a
	ld a,high (ak_wfill + 2 * ROW_BYTES)
	adc a,0
	dec a				; (borrow by the neg: NEG's carry set)
	ld (.wc + 2),a
.wa	ld a,0
.wc	jp 0
; ROW_BYTES cells of A from HL (ak_batch's way in: 2 bytes a cell, back to its caller)
ak_wfill:
	rept ROW_BYTES
	ld (hl),a
	inc l
	endr
	ret

ak_k:		db $FF			; the block rd_top / 8 the attributes are for ($FF: none)
ak_go:		db 0			; the picture's: 0 none, 1 by the runs, 2 all
ak_e:		db 0			; the entry being put (its low byte)
ak_cnt:		db 0			; the rows put
lq_n		equ RQ_V + 10		; rq_make's: the newest line's numbers (rl_n m48's, render_line's;
	assert high lq_n == high (lq_n + 7)	; the Atari's RAM's free bytes past rq_new, rq_col, rl_line)
rp_byte		equ lq_n + 8		; m48's (rl_one's): its line's decoration for pd_put (pd_byte,
rp_width	equ lq_n + 9		; pd_width, pd_bitmap the game's frame's: rq_make's)
rp_bitmap	equ lq_n + 10
	assert rp_bitmap + 2 <= ATARI + $04E0	; (the ring's slot there)
