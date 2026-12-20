; The 48K's picture (cfg.inc's PN_48K: banks 5, 2, 0 for good): render.asm's but no paging and
; no lines' code, no ring of the lines: the screen keeps them. Each river line's picture made
; once (render_line: its 30 bytes into rl_buf, as render.asm's rl_draw draws them), kept in
; the newest lines' ring (rcl: SC_DMAX of them). Each picture (pic_draw, behind the beam:
; main_frame) moves the river's rows down by the lines new since the picture before (sc_top -
; rd_top: SC_DMAX at most) in place (sc_scroll: rows 79 to 0 then 159 to 80, each band from
; its bottom up; the top rows from rcl), the sprites' backgrounds put back first (sb_buf),
; then the sprites over it, their backgrounds kept. After the river is cleared (img_clear:
; the picture black) each new line goes into the screen's rows as a ring (sc_wr, its row in
; ln_lo), turned into place at the next picture that shows the river (sc_turn). Work in
; progress: no decorations, no colours yet (the river white paper, black ink).

RL_CLOCK0	equ 48			; the line's clock 0 (the Atari's 160 in the middle)
ROW_BYTES	equ 30			; a river row's bytes
CL_TOP		equ 16			; (colour.asm's: the colours' rows 2-19)
CL_END		equ RIVER_LINES
SC_DMAX		equ 8			; the lines new between two pictures at most (pncheck: 6)
rcl		equ $5B00		; the newest lines (32 bytes each, by the number's last 3 bits:
					; the 48K's free $5B00-$5BFF, past the screen)
SB_SIZE		equ 1024		; the sprites' backgrounds' room (sb_buf)
PN_GLYPHS	equ 32			; the panel's glyphs (render_init.asm's pn_glist: those a game
pn_wfont	equ ATARI + $0B00	; shows), made wide (pn_widen) into the Atari's RAM's free
pn_wofont	equ pn_wfont + PN_GLYPHS * 16	; $0B00-$0FFF (no pp_rows on the 48K)
pn_gmap		equ pn_wofont + PN_GLYPHS * 16	; (a glyph's slot)
	assert pn_gmap + 64 <= ATARI + $1000 && low pn_gmap == 0
ln_lo		equ ATARI + $0100	; each line's row while the river is turned (sc_wr's: img_clear on)
rl_dots		equ ATARI + $0300	; rl_run: clock A's dot (render_init.asm: rl_masks)
PIC_NEED	equ 0			; pic_phase: no picture to draw (restart, pic_draw),
PIC_READY	equ 1			; its frame worked out (pic_start): pic_draw next

; After the picture's frame's display: the picture shows the lines from span_top
display_done:
	ld a,(span_top)
	ld (rd_top),a
	jp spr_players			; (sprites.asm)

; B rows' attributes from HL: the river's and the panel's columns (1-30) white paper, black
; ink, the rest black
screen_attrs:
.ar	ld c,32
.ac	ld a,32				; (C: 32 - the column)
	sub c
	sub SCREEN_COL
	cp ROW_BYTES
	ld a,$38
	jr c,1F
	xor a
1:	ld (hl),a
	inc hl
	dec c
	jr nz,.ac
	djnz .ar
	ret

; Every line black (none made yet): the start, the river cleared (spans_clear): its rows black
; (seen at the next picture that shows it, sc_turn), the new lines into them as a ring
img_clear:
	push hl
	push de
	push bc
	xor a
	ld (sc_ok),a
	ld (sb_n),a			; (no sprite drawn over them)
	ld hl,ln_lo			; (no line's row yet: $FF)
1:	ld (hl),$FF
	inc l
	jr nz,1B
	ld a,RIVER_LINES - 1
	ld (sc_wr),a
	ld b,0
1:	push bc
	call row_addr
	ld h,d
	ld l,e
	inc de
	ld (hl),$FF
	ld bc,ROW_BYTES - 1
	ldir
	pop bc
	inc b
	ld a,b
	cp RIVER_LINES
	jr c,1B
	pop bc
	pop de
	pop hl
	ret

; The newest line's picture (push_line's; HL spent): drawn from its numbers (span_top) into
; rl_buf, dithered by its place (its last 2 bits), then copied into the ring's next place
render_line:
	RL_N
	ld a,l				; its patterns: the edge's AA, 55 by its place (rl_banks: the
	and 3				; bank's)
	ld (rl_ph),a
	rra
	ld a,$AA
	jr nc,1F
	ld a,$55
1:	ld (rl_edge),a
	call rl_banks
	ld de,rl_buf
	call rl_draw
	ld a,(pd_on)			; a decoration's row on it: over it (pd_put)
	ld (rl_pd),a
	or a
	call nz,pd_put
	ld a,(span_top)			; into the newest lines' ring
	and SC_DMAX - 1
	rrca
	rrca
	rrca
	ld e,a
	ld d,high rcl
	ld hl,rl_buf
	ld bc,ROW_BYTES
	ldir
	ld a,(sc_ok)			; the river turned (cleared since the last picture of it): into
	or a				; the screen's rows too, as a ring
	jr nz,cl_done
	ld a,(span_top)
	ld l,a
	ld h,high ln_lo
	ld a,(sc_wr)
	ld (hl),a
	ld b,a
	or a
	jr nz,1F
	ld a,RIVER_LINES
1:	dec a
	ld (sc_wr),a
	call row_addr
	ld hl,rl_buf
	ld bc,ROW_BYTES
	ldir
cl_done:				; (the checks: a line made)
	ret
	assert SC_DMAX == 8		; (rcl: 32 bytes a line, a page)

	include "lm_draw.asm"
; A decoration's row over the line in rl_buf (render_line's): its bytes (pd_width from
; pd_bitmap, its row r of the bitmap from ROM_DECO_BITMAP's first by its width), each its
; 4 clocks' dots (2, 1, 2, 1) from dot 6 c, 2 to the left at an odd first c (c: pd_byte - 5
; on): the black ones set, the edge's $AA or $55 by r, the water's dotted by r (a shade:
; $00, $22, $00, $88), the bank's the line's (pd_black, pd_bank, pd_edge: pd_init's); those
; off the river's 240 dots left out (pncheck's)
pd_put:
	xor a
	ld (pd_on),a
	ld a,(pd_width)			; r: (pd_bitmap - the first of its width) / its width
	ld c,a
	add a,a
	add a,low ROM_DECO_BITMAP
	ld l,a
	adc a,high ROM_DECO_BITMAP
	sub l
	ld h,a
	ld e,(hl)
	inc hl
	ld d,(hl)
	ld hl,(pd_bitmap)
	or a
	sbc hl,de
	ld b,0
	ld e,c
	ld d,b
	jr 2F
1:	inc b
2:	sbc hl,de
	jr nc,1B
	ld a,b				; the patterns by r
	rra
	ld a,$AA
	jr nc,3F
	ld a,$55
3:	ld (pd_epat),a
	ld a,b
	and 3
	ld e,0
	cp 1
	jr nz,4F
	ld e,$22
4:	cp 3
	jr nz,5F
	ld e,$88
5:	ld a,e
	ld (pd_wpat),a
	ld a,(pd_byte)			; X: 6 c - 2 (c odd) + 16 (none below 0)
	sub 5
	ld c,a
	ld l,a
	add a,a
	sbc a,a
	ld h,a
	add hl,hl
	push hl
	add hl,hl
	pop de
	add hl,de
	ld de,16
	add hl,de
	bit 0,c
	jr z,6F
	dec hl
	dec hl
6:	ld (pd_x),hl
	ld a,(pd_width)
	ld b,a
	ld hl,(pd_bitmap)
.g	push bc
	push hl
	ld e,(hl)			; its masks (bits 7-2): black, bank, edge; the water the rest
	ld d,high pd_black
	ld a,(de)
	ld (pd_m),a
	inc d
	ld a,(de)
	ld c,a
	cpl
	and $FC
	ld (pd_m + 3),a			; (the dots set anew: all but the bank's)
	inc d
	ld a,(de)
	ld (pd_m + 1),a
	or c
	ld c,a
	ld a,(pd_m)
	or c
	cpl
	and $FC
	ld (pd_m + 2),a			; (the water's)
	ld hl,(pd_x)			; its byte: X / 8 - 2, its shift X & 7
	bit 7,h
	jr nz,.n
	ld a,l
	and 7
	ld b,a
	srl h
	rr l
	srl h
	rr l
	srl h
	rr l
	ld a,h
	or a
	jr nz,.n
	ld a,l
	sub 2
	ld (pd_b),a
	ld hl,pd_m			; the 4 masks into 2 bytes each, shifted (pd_s: high, low)
	ld de,pd_s
	ld c,4
7:	ld a,(hl)
	inc hl
	push bc
	push hl
	ld h,a
	ld l,0
	inc b
	jr 9F
8:	srl h
	rr l
9:	djnz 8B
	ex de,hl
	ld (hl),d
	inc hl
	ld (hl),e
	inc hl
	ex de,hl
	pop hl
	pop bc
	dec c
	jr nz,7B
	ld a,(pd_b)			; the two bytes, each on the row only
	ld c,0
	call .put
	ld a,(pd_b)
	inc a
	ld c,1
	call .put
.n	ld hl,(pd_x)
	ld de,6
	add hl,de
	ld (pd_x),hl
	pop hl
	pop bc
	inc hl
	dec b
	jp nz,.g
	ret
; Byte A of rl_buf (C: the masks' high 0, low 1): (byte and not set) or black or edge and its
; pattern or water and its
.put	cp ROW_BYTES
	ret nc
	add a,low rl_buf
	ld e,a
	adc a,high rl_buf
	sub e
	ld d,a
	ld hl,pd_s
	ld b,0
	add hl,bc
	ld a,(hl)			; black
	inc hl
	inc hl
	ld c,a
	ld a,(pd_epat)
	and (hl)			; edge
	or c
	ld c,a
	inc hl
	inc hl
	ld a,(pd_wpat)
	and (hl)			; water
	or c
	ld c,a
	inc hl
	inc hl
	ld a,(hl)			; set anew
	cpl
	ex de,hl
	and (hl)
	or c
	ld (hl),a
	ret

; A decoration on the bank (river_gen's dl_deco: its row on the line being made, D its byte,
; DECO_WIDTH bytes from DECO_BITMAP): for render_line (pd_put). HL, DE, BC kept
pn_deco:
	ld (pd_width),a
	ld a,d
	ld (pd_byte),a
	ld a,1
	ld (pd_on),a
	exx
	ld hl,(DECO_BITMAP)
	ld (pd_bitmap),hl
	exx
	ret
; The bank's pattern (rl_bank): the edge's on a flashing line, else by the line's colour's
; brightness (lm_runs.asm's rl_banks but the pieces)
rl_banks:
	ld a,(rl_n + 5)
	cp 224
	jr nz,1F
	ld a,(rl_edge)
	ld (rl_bank),a
	ret
1:	ld a,(road_row)			; the colour: the road's by its row; past it the frame's on its
	cp $7F				; first line, then the line before's
	jr z,.col
	cp $7E
	jr z,.past
	or a
	jp m,.green
	ld e,a
	ld d,0
	ld hl,ROM_ROAD_COLOURS
	add hl,de
	ld a,(hl)
	jr 2F
.past	ld a,$7F
	ld (road_row),a
.green	call bank_colour
2:	ld hl,rl_col			; a new one: its patterns (rl_cache)
	cp (hl)
	call nz,rl_cache
.col	ld a,(rl_ph)			; its place's: the bank's pattern
	add a,low rl_c4
	ld l,a
	ld h,high rl_c4
	ld a,(hl)
	ld (rl_bank),a
	ret
; Colour A the lines' (rl_col): its brightness b (2 b), its patterns by the line's place
; (rd_pats' 4 b on: rl_c4)
rl_cache:
	ld (rl_col),a
	ld hl,rl_water			; (the water's no dots)
	ld (hl),0
	and $0E
	add a,a
	ld e,a
	ld d,0
	ld hl,rd_pats
	add hl,de
	ld de,rl_c4
	ld bc,4
	ldir
	ret

	include "sp_tank.asm"
; sp_set's for the tank (A its H: + 4 the odd clock's, L its first row's t): TK_AT +
; (8 p + s) TK_N 6 + 6 t (not moved: the odd clock's + TK_N 6)
sp_tk:	and 4
	ld b,a
	ld e,l
	ld d,0
	ld h,d
	add hl,hl
	add hl,de
	add hl,hl
	ld de,TK_AT
	add hl,de
	ld de,TK_N * 6
	inc b
	dec b
	jr z,1F
	add hl,de
1:	ld (ix + SE_PTR),l
	ld (ix + SE_PTR + 1),h
	ret

; DE: river row B's first byte in screen A (A spent)
row_addr:
	ld a,b				; 010y7y6 0y2y1y0, y5y4y3 + the column
	and $38
	add a,a
	add a,a
	add a,SCREEN_COL
	ld e,a
	ld a,b
	and 7
	ld d,a
	ld a,b
	and $C0
	rrca
	rrca
	rrca
	or d
	or $40
	ld d,a
	ret

; The picture of the frame that took it (pic_start, right after it: the display's top line
; rd_top, the sprites' entries) into screen A (pic_draw); all black while the reset's picture
; is cleared and while the colours are off
pic_start:
	ld a,(l2_wait)			; (TS-Conf's apply: black)
	or a
	jr nz,1F
	ld a,(l2_clear)
	or a
	jr nz,2F
1:	ld a,(show_bank)
	or a
	jr z,2F
	xor a
	jr 3F
2:	ld a,1
3:	ld (pc_black),a
	xor a
	ld (pc_colour),a
	ld a,PIC_READY
	ld (pic_phase),a
	ret

; The picture into screen A (main_frame: behind the beam, the interrupts off): the river's rows
; moved down by the lines new since the picture before, the sprites over them
pic_draw:
	TM_COLOUR TM_APPLY
	ld a,(pc_black)
	or a
	jp nz,pd_blk
	ld a,(sc_ok)
	or a
	jr nz,.move
	ld a,(rd_top)			; the river cleared since: its rows into place (sc_turn); none
	ld l,a				; if its top line is older than the clearing (all black then:
	ld h,high ln_lo			; its attributes)
	ld a,(hl)
	inc a
	jp z,pd_blk
	call sc_turn
	jr pp_end
.move	call sb_back			; the sprites' backgrounds back
	ld a,(rd_top)			; D: the lines new
	ld c,a
	ld a,(sc_top)
	sub c
	cp SC_DMAX + 1
	jr c,1F
	ld a,SC_DMAX			; (never: the rows past it old)
1:	or a
	call nz,sc_scroll
pp_end:					; (the checks: the river's rows drawn)
	ld a,(rd_top)
	ld (sc_top),a
	call sb_draw			; the sprites over it, their backgrounds kept
	ld a,(river_on)			; the river's attributes white paper (black while cleared)
	or a
	jr nz,2F
	inc a
	ld (river_on),a
	ld a,$38
	call river_attrs
	jr 2F
pd_blk	ld a,(river_on)			; all black: its attributes (its rows kept)
	or a
	jr z,3F
	xor a
	ld (river_on),a
	call river_attrs
3:
pd_pad	ld bc,PIC_BLACK_PAD / 26	; (made longer than a frame, so it passes the next INT as
1:	dec bc				; the others do)
	ld a,b
	or c
	jr nz,1B
2:	ld a,PIC_NEED
	ld (pic_phase),a
	ld a,(shown_scr)		; the first: the panel's attributes (black before)
	or a
	ret z
	xor a
	ld (shown_scr),a
	ld hl,$5800 + 32 * (RIVER_LINES / 8)
	ld b,24 - RIVER_LINES / 8
	jp screen_attrs
	assert RIVER_TOP == 0

; The river's rows' attributes A (its columns 1-30; the rest black)
river_attrs:
	ld hl,$5800 + SCREEN_COL
	ld c,RIVER_LINES / 8
1:	ld b,ROW_BYTES
2:	ld (hl),a
	inc hl
	djnz 2B
	ld de,32 - ROW_BYTES
	add hl,de
	dec c
	jr nz,1B
	ret

; DE one screen row up (the screen's layout: 010y7y6 0y2y1y0, y5y4y3 + the column)
	macro ROW_UP
	ld a,d
	dec d
	and 7
	jr nz,9F
	ld a,e
	sub 32
	ld e,a
	jr c,9F
	ld a,d
	add a,8
	ld d,a
9:
	endm
; DE one screen row down
	macro ROW_DOWN
	inc d
	ld a,d
	and 7
	jr nz,9F
	ld a,e
	add a,32
	ld e,a
	jr c,9F
	ld a,d
	sub 8
	ld d,a
9:
	endm
; A row's 30 bytes from HL to DE (both back to the row's first after)
	macro ROW_COPY
	rept ROW_BYTES
	ldi
	endr
	ld a,l
	sub ROW_BYTES
	ld l,a
	jr nc,8F
	dec h
8:	ld a,e
	sub ROW_BYTES
	ld e,a
	endm

; The river's rows moved down A (1-SC_DMAX) rows in place, behind the beam: rows 80 - A to 79
; kept (sc_tmp: band B's first sources), rows 79 to A from A rows up, rows A - 1 to 0 the newest
; lines (rcl), rows 159 to 80 from A rows up (the first A from sc_tmp)
sc_scroll:
	ld (sc_d),a
	ld c,a				; rows 80 - A to 79 into sc_tmp
	ld a,80
	sub c
	ld b,a
	ld de,sc_tmp
1:	push bc
	push de
	call row_addr
	ex de,hl
	pop de
	ld bc,ROW_BYTES
	ldir
	pop bc
	inc b
	ld a,b
	cp 80
	jr c,1B
	ld b,79				; band A: row 79 from row 79 - A, up to row A
	call row_addr
	push de
	ld a,(sc_d)
	ld c,a
	ld a,79
	sub c
	ld b,a
	call row_addr
	ex de,hl			; HL: the source
	pop de				; DE: the row
	ld a,80
	sub c
	ld b,a				; B: the rows
.a	push bc
	ROW_COPY
	ROW_UP
	ex de,hl
	ROW_UP
	ex de,hl
	pop bc
	djnz .a
	ld a,(sc_d)			; rows A - 1 to 0: the newest lines (rd_top + r)
	ld b,a
.t	dec b
	push bc
	call row_addr
	ld a,(rd_top)
	add a,b
	and SC_DMAX - 1
	rrca
	rrca
	rrca
	ld l,a
	ld h,high rcl
	ld bc,ROW_BYTES
	ldir
	pop bc
	ld a,b
	or a
	jr nz,.t
	ld b,RIVER_LINES - 1		; band B: row 159 from row 159 - A, up to row 80
	call row_addr
	push de
	ld a,(sc_d)
	ld c,a
	ld a,RIVER_LINES - 1
	sub c
	ld b,a
	call row_addr
	ex de,hl
	pop de
	ld b,RIVER_LINES - 80
	ld a,(sc_d)
	ld c,a
	ld a,b				; (its last A rows from sc_tmp)
	sub c
	ld b,a
.b	push bc
	ROW_COPY
	ROW_UP
	ex de,hl
	ROW_UP
	ex de,hl
	pop bc
	djnz .b
	ld a,(sc_d)			; rows 80 + A - 1 to 80: sc_tmp's, from its last
	ld b,a
.c	dec b
	push bc
	ld a,b
	add a,80
	ld b,a
	call row_addr
	pop bc
	push bc
	ld a,b				; HL: sc_tmp + 30 b (32 b - 2 b)
	add a,a
	ld c,a
	add a,a
	add a,a
	add a,a
	add a,a
	sub c
	ld l,a
	ld h,0
	ld bc,sc_tmp
	add hl,bc
	ld bc,ROW_BYTES
	ldir
	pop bc
	ld a,b
	or a
	jr nz,.c
	ret
; Row B's 30 bytes to row C (B, C kept)
row_cp:	push bc
	call row_addr
	ex de,hl
	ld b,c
	call row_addr
	ld bc,ROW_BYTES
	ldir
	pop bc
	ret

; The river cleared since the last picture of it: its rows (a ring from sc_wr, each line's in
; ln_lo) turned into place, row r the line rd_top + r: from row ln_lo(rd_top) + r (mod 160),
; each row moved once (by cycles: sc_tmp one row); the rows of the lines newer than rd_top's
; (at the bottom then) black
sc_turn:
	ld a,(rd_top)
	ld l,a
	ld h,high ln_lo
	ld a,(hl)
	or a
	jr z,.newer
	ld (st_q),a
	xor a
	ld (st_s),a
	ld (st_m),a
.cyc	ld a,(st_s)			; a cycle from row s: it into sc_tmp
	ld b,a
	ld (st_i),a
	call row_addr
	ex de,hl
	ld de,sc_tmp
	ld bc,ROW_BYTES
	ldir
.step	ld a,(st_q)			; j = i + q (mod 160): row j to row i, unless back at s
	ld c,a
	ld a,(st_i)
	add a,c
	jr c,1F				; (past 255: + 256 - 160)
	cp RIVER_LINES
	jr c,2F
	sub RIVER_LINES
	jr 2F
1:	add a,256 - RIVER_LINES
2:	ld b,a
	ld a,(st_s)
	cp b
	jr z,.last
	ld a,(st_i)
	ld c,a
	call row_cp
	ld a,b
	ld (st_i),a
	ld hl,st_m
	inc (hl)
	jr .step
.last	ld a,(st_i)			; sc_tmp to row i
	ld b,a
	call row_addr
	ld hl,sc_tmp
	ld bc,ROW_BYTES
	ldir
	ld hl,st_m
	inc (hl)
	ld hl,st_s
	inc (hl)
	ld a,(st_m)
	cp RIVER_LINES
	jr c,.cyc
.newer	ld a,(span_top)			; the lines newer than rd_top's: their rows black
	ld c,a
	ld a,(rd_top)
	sub c
	jr z,.done
	cp SC_DMAX + 1
	jr c,1F
	ld a,SC_DMAX
1:	ld c,a
	ld a,RIVER_LINES
	sub c
	ld b,a
2:	push bc
	call row_addr
	ld h,d
	ld l,e
	inc de
	ld (hl),$FF
	ld bc,ROW_BYTES - 1
	ldir
	pop bc
	inc b
	ld a,b
	cp RIVER_LINES
	jr c,2B
.done	ld a,1
	ld (sc_ok),a
	ret

; The sprites' backgrounds back (sb_buf: sb_n of them, each its first row's byte, its rows, its
; bytes, then the bytes row by row)
sb_back:
	ld a,(sb_n)
	or a
	ret z
	ld b,a
	ld hl,sb_buf
1:	push bc
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ld b,(hl)			; B: the rows
	inc hl
	ld c,(hl)			; C: the bytes
	inc hl
2:	push bc
	push de
	ld b,0
	ldir
	pop de
	ROW_DOWN
	pop bc
	djnz 2B
	pop bc
	djnz 1B
	ret

; The sprites over the river (spr_draw7), each one's background kept first (sb_buf); one that
; would not fit off (never: SB_SIZE)
sb_draw:
	xor a
	ld (sb_n),a
	ld hl,sb_buf
	ld (sb_end),hl
	ld ix,spr_tab
	ld b,SPR_N
.e	push bc
	ld a,(ix + SE_ROW)
	cp $FF
	jp z,.next
	ld b,a				; B: its row, C: its rows (up to the river's last)
	ld c,(ix + SE_ROWS)
	ld a,(ix + SE_W)		; (the tank's from a row above, a byte left: spr_plain.asm's
	cp 5				; .tk)
	jr nz,7F
	ld a,b
	or a
	jr z,8F
	dec b
	jr 7F
8:	dec c
7:	ld a,b
	add a,c
	sub RIVER_LINES
	jr c,1F
	ld d,a
	ld a,c
	sub d
	ld c,a
1:	ld a,c
	or a
	jp z,.next
	ld a,(ix + SE_W)		; E: its bytes, D: its first byte (on the screen's 32)
	ld e,a
	ld d,0
	ld hl,sb_bytes
	add hl,de
	ld e,(hl)
	ld a,(ix + SE_W)
	sub 5
	sub 1				; (carry: the tank's, its column less 1)
	ld a,(ix + SE_COL)
	sbc a,0
	cp 32
	jr c,2F
	add a,e				; (past the left edge: those on it, from 0)
	jp nc,.next
	jp z,.next
	ld e,a
	xor a
2:	ld d,a
	add a,e
	sub 32
	jr c,3F
	ld h,a				; (past the right edge: those on it)
	ld a,e
	sub h
	jp z,.next
	ld e,a
3:	push bc				; its room: 4 + rows x bytes
	push de
	ld h,0
	ld l,h
	ld d,h
	ld b,c
4:	add hl,de
	djnz 4B
	ld de,4
	add hl,de
	ld de,(sb_end)
	add hl,de
	ld de,sb_buf + SB_SIZE + 1
	or a
	sbc hl,de
	pop de
	pop bc
	jr c,5F
	ld (ix + SE_ROW),$FF		; (no room: not drawn)
	jp .next
5:	push de
	call row_addr			; DE: its first row's byte (row_addr's column 1: less 1)
	pop hl
	ld a,e
	dec a
	add a,h
	ld e,a
	ld h,l				; H: its bytes
	push hl
	ld hl,(sb_end)
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),c
	inc hl
	pop af				; (A: its bytes)
	ld (hl),a
	inc hl
	ex de,hl			; HL: the row, DE: the room
	ld b,c
	ld c,a
6:	push bc
	push hl
	ld b,0
	ldir
	pop hl
	ex de,hl
	ROW_DOWN
	ex de,hl
	pop bc
	djnz 6B
	ld (sb_end),de
	ld hl,sb_n
	inc (hl)
.next	ld de,SE_SIZE
	add ix,de
	pop bc
	dec b
	jp nz,.e
	jp spr_draw7
sb_bytes:	db 0, 3, 3, 3, 4, 5, 0, 7	; (by SE_W: its row's bytes with the shift's)

spr_draw	equ spr_draw7

; A: clock L's dot on the screen, 8 + k + (k + 1) / 2 (k = L - RL_CLOCK0; $FF: off its left, right),
; from rl_dots (H: high rl_dots; colour.asm's sx_dot on the 128K). HL kept
sx_get:	ld a,(hl)
	cp 240				; (k 160 on: off)
	jr nc,.off
	or a
	jr z,.low			; (k 0 or less)
	add a,8
	ret
.low	ld a,l
	sub RL_CLOCK0
	jr z,.k0
	cp -5				; (-5 to -1: partly on)
	jr c,.off
	push bc
	ld c,a
	inc a
	sra a
	add a,c
	add a,8
	pop bc
	ret
.k0	ld a,8
	ret
.off	ld a,$FF
	ret

; ------------------------------------------------------------------------------------------
; The sprites' pictures made 1.5 times as wide once, at the start, not moved (spr_plain_init.asm;
; spr_plain.asm moves them as it draws them): render.asm's PN_SPR_PLAIN layout, in page $8000
SHAPES_FROM	equ $B900
O1_N		equ 168			; the objects' rows: singles,
O2_N		equ 40			; doubles,
O4_N		equ 80			; quadruples
PL_N		equ 207			; the players' rows
TK_N		equ 77			; the tank's rows: its 8 frames' (pl_trim's 0, 8, 9, 8, 9, 9, 9, 9)
					; + 2 each (tk_make's tk_t0: 0, 2, 12, 23, 33, 44, 55, 66)
PL_KEPT		equ 146			; the players' rows kept: the plane's (0-104), the shell's
PL_ODD		equ 2 * PL_KEPT - 2 * 105	; (105-145); the odd ones: the shell's only, past them
PL_TMP		equ $4000 - 2 * PL_KEPT	; (pl_make: the tank's rows 146-206 in the screen, for tk_make)
SPR_BANK	equ 0			; (no paging)
PL_BANK		equ 0
TK_BANK		equ 0

; an object's picture by its map (B mod 8: 0 single, 4 its odd clock's, 1 double, 2 quadruple)
	if high $ != high ($ + 63)	; (the tables below in one page)
	ds 256 - low $
	endif
sp_base:	dw u1, u2, u4, 0, u1 + O1_N * 2, u2, u4, 0
sp_r3:		dw spr_draw7.d0, spr_draw7.d1, spr_draw7.d2, spr_draw7.d3
	dw spr_draw7.d4, spr_draw7.d5, spr_draw7.d6, spr_draw7.d7
sp_r2or:	dw spr_draw7.or0, spr_draw7.or1, spr_draw7.or2, spr_draw7.or3
	dw spr_draw7.or4, spr_draw7.or5, spr_draw7.or6, spr_draw7.or7
sp_r2xor:	dw spr_draw7.xor0, spr_draw7.xor1, spr_draw7.xor2, spr_draw7.xor3
	dw spr_draw7.xor4, spr_draw7.xor5, spr_draw7.xor6, spr_draw7.xor7
	assert high sp_base == high $
sp_s:		ds 1			; the entry's shift (the bullet's first byte),
sp_h:		ds 1			; its SE_HI,
sp_w:		ds 1			; its width
sp_n:		ds 1			; an object past the right edge (.redge): its bytes past it

	align 256
ov_exp2:	ds 2 * 256		; dh_obj's and spr_draw's: a byte's dots doubled

rl_col:		ds 1			; the line's colour (rl_banks: the Atari's)
rl_ph:		ds 1			; its place's last 2 bits (its patterns: rl_banks)
tk_t0:		ds 8			; the tank's frames' first rows (tk_make)
	align 8
rl_c4:		ds 4			; the lines' colour's patterns by their place (rl_cache)
	align 32
rl_n:		ds 8			; the line being made: its numbers (eg_*, bg_*)
		ds 1			; (rl_bank - 1: LD HL,(rl_bank - 1) takes rl_bank into H)
rl_bank:	ds 1			; its patterns: the bank's,
rl_water:	ds 1			; the water's (LD HL,(rl_water - 1) the same),
rl_edge:	ds 1			; the edge's
rd_top:		ds 1			; the display's span_top
pn_uaddr:	ds 2			; needle_put: its first row's byte,
pn_under:	ds 20			; the bytes under it (2 a row)
pd_on:		ds 1			; a decoration's row on the line being made (pn_deco),
pd_byte:	ds 1			; its byte,
pd_width:	ds 1			; its width,
pd_bitmap:	ds 2			; its bytes
sd_next:	ds 1			; the next entry
sd_sp:		ds 2			; the stack (the tank's rows by POP)
pc_black:	ds 1			; pic_draw: all black,
pc_colour:	ds 1			; in colour (colour_on, not black)
pd_epat:	ds 1			; pd_put: the edge's pattern,
pd_wpat:	ds 1			; the water's,
pd_x:		ds 2			; the group's first dot + 16,
pd_b:		ds 1			; its first byte,
pd_m:		ds 4			; its masks: black, edge, water, set anew,
pd_s:		ds 8			; shifted (2 bytes each)
rl_pd:		ds 1			; a decoration's row on the line (pncheck)
pm_base:	ds 2			; pl_make (the 48K's): the rows' place,
pm_odd:		ds 2			; the odd ones' past it
sc_ok:		ds 1			; the river's rows in place (0: cleared since, a ring: sc_turn)
sc_top:		ds 1			; the line the river's first row shows
sc_wr:		ds 1			; (a ring) the next new line's row
sc_d:		ds 1			; sc_scroll: the rows moved
river_on:	ds 1			; the river's attributes white (0: black)
st_q:		ds 1			; sc_turn: the rows turned,
st_s:		ds 1			; the cycle's first,
st_i:		ds 1			; its row now,
st_m:		ds 1			; the rows moved
sb_n:		ds 1			; the sprites' backgrounds kept (sb_buf)
sb_end:		ds 2			; (sb_draw) the room's end
sc_tmp:		ds SC_DMAX * ROW_BYTES	; sc_scroll's band B's first rows, sc_turn's row
	align 16
ay_shown:	ds AYR			; ay_one.asm's ay_out: the AY's registers on the chip
st_w:		ds 2			; shapes_make: the widths,
st_left:	ds 1			; stretch: the dots still to go,
st_dot:		ds 1			; the dot
	display "page $8000 data end: ",$
