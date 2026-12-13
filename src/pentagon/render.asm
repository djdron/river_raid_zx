; The picture, black and white, 1.5 times as wide as the Atari's: each river line's picture
; (30 bytes, 240 dots: the line's 160 colour clocks, clock k from dot k + (k + 1) / 2: 2 dots,
; then 1) made once, when the line is made (render_line, from push_line: its numbers, spans.asm,
; as TS-Conf's render.asm draws them: the bank, the water's gaps over it, the edge's 4 clocks
; either side of each), and made code that pushes it (cl_line): its 15 words from the right,
; LD DE,nn and PUSH DE (a word as the one in DE: PUSH DE alone; $FFFF, black: PUSH BC, BC
; $FFFF while the picture is drawn), then LD HL with the
; place of the line before's (the next row's) and JP (IY); in the ring of the lines' code
; (ln_ring), after the line before's (from the start again where the longest would not fit),
; its place in ln_lo, ln_hi by its number. The colours dithered by the line's place in the ring
; of the lines' numbers (drot: the water mostly white, the edge every other dot, the bank mostly black).
; Each picture (pic_start, pic_draw, behind the beam: main_frame) screen A gets the 160 lines
; from the display's span_top on, each by its code with the stack at the row's end.
; Dots set are black (ink), clear white (paper).

RL_CLOCK0	equ 48			; the line's clock 0 (the Atari's 160 in the middle: clock 128 the
					; screen's dot 128)
ROW_BYTES	equ 30			; a river row's bytes
LN_MAX		equ 15 * 4 + 3 + 2	; a line's code at most
; The ring of the lines' code (ln_ring to ln_ring_end, river_raid.asm: in the page $8000, past
; the resident code); the lines' factory (render_fac.asm, render_late.asm, their tables) in bank
; RING_BANK at $C000, with the cells' rows' code (colour.asm's AT_SLOTS): in while cl_line makes
; a line's and while pic_draw runs them
RING_BANK	equ 3
; Rows 0-159's blocks (pic_draw's; made at the start, render_init.asm: pp_make), 8 bytes each:
; LD SP with the row's end (screen A at $4000), LD IY with the next block (the last row's:
; pp_end), JP (HL) (the row's line's code); in the Atari's RAM's free $0B00-$0FFF
pp_rows		equ ATARI + $0B00
	assert pp_rows + 8 * RIVER_LINES <= ATARI + $1000
CL_TOP		equ 16			; in colour (colour_on): rows CL_TOP to CL_END - 1 only, their
CL_END		equ RIVER_LINES		; colours' rows 2-19 (the rest black: its attributes 0; the
					; player's plane at the bottom whole)
; (a picture's lines, the 162 newest at most, always in the ring: their code at most LN_MAX
; each, and the ring's end left where the longest would not fit)
ln_lo		equ ATARI + $0100	; each line's code's place (by its number; black_code: none)
ln_hi		equ ATARI + $0200
rl_dots		equ ATARI + $0300	; rl_run: clock A's dot (render_init.asm: rl_masks)
PIC_NEED	equ 0			; pic_phase: no picture to draw (restart, pic_draw),
PIC_READY	equ 1			; its frame worked out (pic_start): pic_draw next

; After the display (each game frame's): the picture shows the lines from span_top
display_done:
	ld a,(spr_on)			; (the frame that takes the picture)
	or a
	ret z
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

; Every line black (none made yet): the start, the river cleared (spans_clear): each line's
; code black_code, the ring from its start
img_clear:
	push hl
	push bc
	ld hl,ln_lo
	ld bc,low black_code << 8 | high black_code
1:	ld (hl),b
	inc h
	ld (hl),c
	dec h
	inc l
	jr nz,1B
	ld hl,black_code
	ld (cl_prev),hl
	ld hl,ln_ring
	ld (cl_ptr),hl
	BANK B4_BANK			; (colour.asm: bank 4)
	call at_clear
	BANK GAME_BANK
	pop bc
	pop hl
	ret


; The newest line's picture (push_line's; HL spent): drawn from its numbers (span_top) into
; rl_buf, dithered by its place (its last 2 bits), then made its code in the ring
render_line:
	RL_N				; (rl_make's: its numbers, from bank 0's tables)
	assert bg_s4 == eg_e1 + 7 * 256
	ld a,(road_row)			; rl_banks' green (the road's rows' and the colour's own not:
	cp $7F				; as it takes them): the bank's colour, game.asm's in bank 0
	jr z,1F
	cp $7E
	jr z,2F
	or a
	jp p,1F
2:	call bank_colour
	ld (rl_green),a
1:	BANK RING_BANK			; (render_fac.asm's: the lines' factory)
	call rl_make			; (RING_BANK in after it: dk_putb's, dk_put's too)
	ld a,(span_top)			; a block's middle line: its cells' row's colours (colour.asm:
	ld (at_top),a			; bank 4; span_top, road_row in vars_shared.asm: never out)
	and 7
	cp AT_LINE
	jr nz,1F
	ld a,(road_row)
	ld (at_road),a
	BANK B4_BANK
	call at_make
	BANK RING_BANK
1:	ld a,(span_top)			; (its number)
	call cl_line
	ld a,(at_done)			; (at_make's) its cells' rows' code (colour_a.asm)
	cp $FF
	jr z,1F
	call at_build
	ld a,$FF
	ld (at_done),a
1:
	BANK GAME_BANK
cl_done:				; (the checks: a line's code made)
	ret

; The decoration's row (dk_find's) over the bank (cq_deco's: in its run) into rl_buf's words:
; the bank's pattern each byte AND its mask, OR its picture
dk_putb:
	xor a
	ld (dk_direct),a
	ld a,(dk_cbank)			; its rows as code (dk_cgen's), the bank's pattern $AA, $DD
	or a				; or $77: none copied (cq_bank's dk_codew)
	jr z,.data
	ld a,(dk_cps)
	ld c,a
	ld b,0
	ld hl,(dk_cz)
	ld a,(rl_bank)
	cp $AA
	jr z,.code
	add hl,bc
	cp $DD
	jr z,.code
	add hl,bc
	cp $77
	jr nz,.data
.code	ld (dk_cv),hl
	ld a,1
	ld (dk_direct),a
	ret
.data	ld a,1 | ROM_48			; (dk_gen's bank)
	ld bc,P7FFD
	out (c),a
	ld de,(dk_de)
	ld hl,(dk_m)			; its baked row by the bank's pattern (dk_gen's: $FF, 0, $DD,
	ld bc,(dk_ps)			; $77, $AA): a copy
	ld a,(rl_bank)
	cp $FF
	jr z,.cp
	add hl,bc
	add hl,bc
	cp $DD
	jr z,.cp
	add hl,bc
	cp $77
	jr z,.cp
	add hl,bc
	cp $AA
	jr nz,.any
.cp	ld ix,(dk_jp)			; (dk_n LDIs; RING_BANK back: render_line's)
	jp (ix)
.ldi	rept 10
	ldi
	endr
.ldi_end
	BANK RING_BANK
	ret
	assert high dk_putb.ldi == high dk_putb.ldi_end
.any	ld hl,(dk_m)			; (another (a flashing line's $55): (it OR the picture) AND
	push hl				; $FF's)
	pop ix
	add hl,bc
	ld c,a
	ld a,(dk_n)
	ld b,a
1:	ld a,c
	or (hl)
	and (ix + 0)
	ld (de),a
	inc hl
	inc ix
	inc e
	djnz 1B
	jr .ldi_end

; (cq_bank's) B words from cq_w1 down: dk_putb's row as code (dk_cv - 4 cq_w1 on, in bank
; dk_cbank) into the code at HL, by LDIs; RING_BANK back (C kept)
dk_codew:
	push bc
	ld a,b
	add a,a
	add a,a
	add a,a
	neg
	add a,low .end
	ld (.jp + 1),a
	ld a,(cq_w1)
	add a,a
	add a,a
	ld e,a
	ld d,0
	push hl
	ld hl,(dk_cv)
	or a
	sbc hl,de
	pop de
	ld a,(dk_cbank)
	ld bc,P7FFD
	out (c),a
.jp	jp .end
.chain	rept 20
	ldi
	endr
.end	ex de,hl
	BANK RING_BANK
	pop bc
	ret
	assert high dk_codew.chain == high dk_codew.end

; The tank's entry (sprites.asm's spr_players, bank 0; A its kind's frame 0-7): its frame
; with its mask (tk_make's in TK_BANK: a row more above and below), drawn by it (SE_W 5)
sp_tank:
	ld e,a				; E: its frame's first row in TK_BANK (t)
	ld d,0
	ld hl,tk_t0
	add hl,de
	ld e,(hl)
	push de
	add a,10
	call spr_players.frame
	pop hl				; (L: t; the flags kept)
	ret z
	ld d,a
	ld a,(TANK_Y)
	add a,d
	dec a
	ld d,a
	inc b
	inc b
	ld h,$82			; (sp_set: sp_tk's)
	ld c,3
	ld a,(TANK_X)
	ld e,a
	call sp_set
	ld a,(ix + SE_ROW)		; (off: $FF)
	inc a
	ret z
	ld (ix + SE_ROW),a		; (its row its picture's, a row below its mask's; spr_draw a row
	ld (ix + SE_W),5		; up)
	ret
; sp_set's for the tank (A its H: + 4 the odd clock's, L its first row's t): TK_AT +
; (8 p + s) TK_N 6 + 6 t
sp_tk:	and 4
	add a,a
	or (ix + SE_LO)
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
	jr 2F
1:	add hl,de
2:	djnz 1B
	ld (ix + SE_PTR),l
	ld (ix + SE_PTR + 1),h
	ret

; A decoration on the bank (river_gen's dl_deco: its row on the line being made, D its byte,
; DECO_WIDTH bytes from DECO_BITMAP, 2 bits a dot: 0 black, 1 the bank, 2 the edge, 3 the
; water) for render_line, which puts it into the line's picture (dk_find: its row from
; its bytes' place). HL, DE, BC kept
pn_deco:
	ld (pd_width),a
	ld a,d
	ld (pd_byte),a
	ld a,1
	ld (pd_on),a
	exx				; (HL kept: the shadow one spent)
	ld hl,(DECO_BITMAP)
	ld (pd_bitmap),hl
	exx
	ret

; (sprites.asm's sp_set) a player's frames' block 8 p + s (render.asm: pl)
pl_base:
.n = 0
	dup 16
	dw pl + .n * PL_N * 3
.n = .n + 1
	edup

; (dk_putb's others: bank 1's, so here, outside the window)
; ... and a shore's piece's word under it too (cq_deco's cq_on 2): the row over that word
; (cq_ovm: cq_bodyx puts it in cq_pieces'), its words in the bank's run without it
dk_putbx:
	call dk_putb
	ld a,(dk_bank)
	ld bc,P7FFD
	out (c),a
	ld a,(cq_w0)
	ld b,a
	ld a,(cq_ovk)
	sub b
	add a,a
	ld e,a
	ld d,0
	ld hl,(dk_m)
	add hl,de
	push hl
	pop ix
	ld a,(dk_ps)
	ld e,a
	add hl,de
	ld de,(cq_ovw)			; (it OR the picture) AND $FF's
	ld a,e
	or (hl)
	and (ix + 0)
	ld e,a
	inc hl
	ld a,d
	or (hl)
	and (ix + 1)
	ld d,a
	ld (cq_ovm),de
	ld hl,cq_w1
	ld a,(cq_ovt)
	dec a
	jr z,1F
	dec hl
	inc (hl)
	jr 2F
1:	dec (hl)
2:	BANK RING_BANK
	ret

; The decoration's row (dk_find's) on rl_buf's words (rl_draw's line): each (OR its picture)
; AND its $FF's (its mask OR its picture)
dk_put:
	ld a,(dk_bank)
	ld bc,P7FFD
	out (c),a
	ld a,(cq_w0)
	add a,a
	add a,low rl_buf
	ld e,a
	ld d,high rl_buf
	ld hl,(dk_m)
	push hl
	pop ix
	ld a,(dk_ps)
	ld c,a
	ld b,0
	add hl,bc
	ld a,(dk_n)
	ld b,a
1:	ld a,(de)
	or (hl)
	and (ix + 0)
	ld (de),a
	inc hl
	inc ix
	inc e
	djnz 1B
	BANK RING_BANK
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
; rd_top, the sprites' entries) into screen A (pic_draw: the river from the top
; down, then the sprites over it); all black while the reset's picture is cleared and while the
; colours are off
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
2:	ld a,1				; (all from black_code)
3:	ld (pc_black),a
	ld a,(pc_black)			; in colour (and not black) rows CL_TOP to CL_END only
	or a
	ld a,(colour_on)
	jr z,1F
	xor a
1:	ld (pc_colour),a
	or a
	ld de,pp_rows
	ld a,(rd_top)			; the top row's line's code
	jr z,1F
	ld de,pp_rows + 8 * CL_TOP
	add a,CL_TOP
1:	ld (pd_jp + 1),de
	ld l,a
	ld h,high ln_lo
	ld a,(hl)
	inc h
	ld h,(hl)
	ld l,a
	ld a,(pc_black)
	or a
	jr z,1F
	ld hl,black_code
1:	ld (pc_code),hl
	ld a,PIC_READY
	ld (pic_phase),a
	ret



; The picture into screen A (main_frame: behind the beam, the interrupts off), RING_BANK in:
; rows 0-159 from the top down, a block each
; (pp_rows): the stack at its end, back there at the next block (IY; past the last, pp_end),
; its line's code (HL: each line's code puts the next's there). Then the sprites
sd_go:	BANK SPR_BANK			; (spr_draw: in banks 4, 6, 7 at SD_AT)
	jp spr_draw
pic_draw:
	TM_COLOUR TM_APPLY
	BANK RING_BANK			; (the lines' code at $C000)
	ld (pc_sp),sp
	call at_pic			; (the cells' rows' colours: their stubs in, or out; colour_a.asm)
pd_go	jp pd_rows			; (at_kind's: in colour the colours' rows first, at_go, then
					; pd_rows: the rows and the sprites over them put sooner,
					; further from the beam)
pd_rows	ld hl,(pc_code)
	ld bc,$FFFF			; (the lines' PUSH BC: black; PUSH AF: 0, the water's)
	ld sp,pd_af
	pop af
pd_jp	jp pp_rows			; (pic_start's: the first row's block)
pp_end	ld sp,(pc_sp)
	ld a,(pc_black)			; the sprites over it (none over black)
	or a
	call z,sd_go
	BANK GAME_BANK
	ld a,(pc_black)			; all black: its rows ~32 000 ticks, made longer than a
	or a				; frame, so it passes the next INT as the others do (the
	jr z,2F				; cycle 2 frames, the game no quicker while it is black)
	ld bc,PIC_BLACK_PAD / 26
1:	dec bc
	ld a,b
	or c
	jr nz,1B
2:	ld a,PIC_NEED
	ld (pic_phase),a
	ld a,(shown_scr)		; the first: screen A's attributes (black before)
	or a
	ret z
	xor a
	ld (shown_scr),a
	ld (at_state),a			; (the river's again at the next picture: at_pic, at_kind)
	ld hl,$5800 + 32 * (RIVER_LINES / 8)	; (the panel's rows: the river's by at_kind)
	ld b,24 - RIVER_LINES / 8
	jp screen_attrs
	assert RIVER_TOP == 0

pd_af:	dw 0				; (pd_rows' AF)

; A black row's code (every row's while the picture is black; every line's at first)
black_code:
	rept ROW_BYTES / 2
	push bc				; (pic_draw's BC: $FFFF)
	endr
	jp (iy)

; ------------------------------------------------------------------------------------------
; The sprites' pictures made 1.5 times as wide once, at the start (render_init.asm's
; shapes_make), as the Next's and TS-Conf's are made at theirs: a clock's dots 2 or 1 by its
; parity (the line's), so a single-size sprite's 8 by its first clock's parity (12 dots), a
; double-size's always 3 a clock (24), a quadruple's 6 (48); each made moved right 0-7 dots
; (shift s), a byte more a row: 3, 4, 7 bytes (spr_draw puts the rows by OR, the jets and the
; tank by XOR). The objects' (rows of the cartridge's shapes, $B900 + i) by size, row
; r = 255 - i (an object's rows one after another): sm_map1, sm_map2, sm_map4 say which (j:
; the j-th in o1, o2, o4; unused: $FF; then 3 j, 4 j, 7 j, a word: spr_draw): o1 in blocks by the parity p and s (8 p + s), O1_N rows
; each; o2, o4 by s (bank SPR_BANK). The players' (bank PL_BANK): the plane's, the tank's and
; the shell's frames' rows but their empty ones above and below (sprites.asm: pl_trim), pl in
; blocks 8 p + s; the helicopter's missile (2 dots, double) in pl_missile by s; the panel's
; characters made wide in PL_BANK's. The tables they are made by (S1_EVEN, S1_ODD: a byte's 12
; dots, 2 pages each; D3: 3 a dot, 3 pages) at the start, over the cartridge's 6502 code
; (not used: its data from $B48D).
SHAPES_FROM	equ $B900
O1_N		equ 168			; the objects' rows: singles,
O2_N		equ 40			; doubles,
O4_N		equ 80			; quadruples
PL_N		equ 207			; the players' rows
SPR_BANK	equ 7
PL_BANK		equ 6
P6_AT		equ $EF00		; the panel's code (panel6.asm) in PL_BANK
SD_AT		equ $FC00		; spr_draw (spr_draw.asm, sd_base first): the same code there in
					; TK_BANK, PL_BANK and SPR_BANK (it switches between them; sd_install)
TK_BANK		equ 4			; the tank's frames with their mask (tk_make)
TK_AT		equ $C000
TK_N		equ 8 * 13		; (its rows: 8 frames, 11 rows at most + 2)
sm_map1		equ $C000
sm_map2		equ sm_map1 + 256
sm_map4		equ sm_map2 + 256
sm_maph		equ sm_map4 + 256	; (their offsets' high bytes: sm_map1 + 3 pages etc.; the low
o1		equ sm_maph + 3 * 256	; bytes in sm_map1 etc.; spr_draw) (block b: + b O1_N 3)
o2		equ o1 + 16 * O1_N * 3	; (s: + s O2_N 4)
o4		equ o2 + 8 * O2_N * 4	; (s: + s O4_N 7)
pn_wfont	equ $C000		; (bank PL_BANK) the panel's characters made wide (pn_widen)
pl		equ pn_wfont + 64 * 16	; (block b: + b PL_N 3)
pl_missile	equ pl + 16 * PL_N * 3	; (s: + 4 s)
pn_wofont	equ pl_missile + 8 * 4	; (bank PL_BANK) pn_wfont's, the dots 4 on (pn_widen)
S1_ODD		equ $A800		; (the start's only, till pn_widen: over the cartridge's 6502
D3		equ $AA00		; code, not used, the ring's later)
S1_EVEN		equ $AD00
OV2_COPY	equ $A000		; (the start's: shapes_make's ov_exp2, from bank 0)
PN_FONT_AT	equ $A400		; (the start's: pn_init's characters for pn_widen)
pn_font		equ PN_FONT_AT
DK_TAB_AT	equ $A700		; dk_gen's dk_tab (the start's only: the factory's then, its end)
	assert low DK_TAB_AT == 0
	assert o4 + 8 * O4_N * 7 <= $10000 && pn_wofont + 64 * 16 <= $10000 && (low pn_wfont & 15) == 0
	assert S1_EVEN + 512 <= $B48D	; (the cartridge's data from there)
; ------------------------------------------------------------------------------------------
; The panel's character, needle (panel6.asm: in PL_BANK, sd_install puts it there), PL_BANK
; put in and the game's back (A, L, HL in)
char_put:
	push af
	BANK PL_BANK
	pop af
	call p6_char
	BANK GAME_BANK
	ret
needle_put:
	push af
	BANK PL_BANK
	pop af
	call p6_needle
	BANK GAME_BANK
	ret
needle_off:
	BANK PL_BANK
	call p6_off
	BANK GAME_BANK
	ret

; ------------------------------------------------------------------------------------------
; The sprites' entries (sprites.asm) into screen A: spr_draw (spr_draw.asm) at SD_AT in banks
; TK_BANK, PL_BANK and SPR_BANK (sd_install)
	assert o4 + 8 * O4_N * 7 <= SD_AT && pn_wofont + 64 * 16 <= SD_AT && spr_draw_end <= $10000

	align 4
cq_x:		ds 4			; cq_make: the shores' edges' first dots,
cq_k:		ds 1			; how many (2, 4),
cq_hi:		ds 1			; the patterns' pieces,
cq_hi4:		ds 4			; theirs by the line's place (rl_cache)
cq_on:		ds 1			; the line by them (cl_line: cq_body)
cq_w0:		ds 1			; a decoration's words on it (dk_find): its first, its last
cq_w1:		ds 1			; (255: none)
cq_ovk:		ds 1			; cq_deco's: a shore's piece's word under its row: its place,
cq_ovt:		ds 1			; which (1 the shore after the run, 2 before),
cq_ovw:		ds 2			; the word (cq_fix: back),
cq_ovp:		ds 2			; its place in cq_pieces',
cq_ovm:		ds 2			; the row over it (dk_putbx),
cq_ova:		ds 1			; when it goes there (cq_deco)
cq_jp:		dw 0			; cq_join's: the third shore's piece's first word's place,
cq_jw:		dw 0			; its own
dk_m:		ds 2			; dk_find: its baked $FF row's place (dk_gen's), the others dk_ps on,
dk_n:		ds 1			; its bytes,
dk_ps:		dw 0			; its baked rows' distance (2 nw; its high byte 0),
dk_de:		ds 2			; its first word's place in rl_buf (cq_w0's),
dk_jp:		ds 2			; dk_putb's copy: its .ldi_end - 2 dk_n,
dk_ci:		ds 2			; dk_find's: its dk_tab's entry (4 i),
dk_rn:		ds 2			; its row nw,
dk_j0:		ds 1			; its first word on the river's in it,
dk_cbank:	ds 1			; its rows as code (dk_cgen's): their bank (0: none),
dk_cps:		ds 1			; a pattern's (4 nw),
dk_cstep:	dw 0			; a row's (12 nw),
dk_cz:		ds 2			; its row's: + 4 w its word w's end (LD DE,nn, PUSH DE),
dk_cv:		ds 2			; dk_putb's: dk_cz in the bank's pattern's,
dk_direct:	ds 1			; and on (dk_codew's; else rl_buf's: cq_bank)
dk_bank:	ds 1			; their bank ($7FFD's)
dkc_next:	dw 0			; dk_find's last: its next row's bytes,
dkc_byte:	db 0			; byte,
dkc_width:	db 0			; width,
dkc_w0:		dw $FFFF		; words (cq_w0, cq_w1; $FF: none),
dkc_step:	dw 0			; its blocks' distance (10 nw)
dk_row:		ds 1			; dk_find's: a new one's row
rl_pd:		ds 1			; a decoration's row on the line (pncheck)
rl_col:		ds 1			; the line's colour (rl_banks: the Atari's)
rl_ph:		ds 1			; its place's last 2 bits (its patterns: rl_banks)
tk_t0:		ds 8			; the tank's frames' first rows in TK_BANK (tk_make)
rl_green:	ds 1			; render_line's bank_colour for rl_banks (its green)
rl_bop:		ds 1			; the bank's words: PUSH BC, PUSH AF (pic_draw's), else 0 (CQ_RUN)
	align 8				; (rl_banks: + its place, then set 2: rl_o4's)
rl_c4:		ds 4			; the lines' colour's patterns by their place (rl_cache),
rl_o4:		ds 4			; their PUSH
rl_road:	ds 1			; the bank's pattern's pieces (rl_banks)
	align 32
		ds 1
rr_pat:		ds RR_END - 1		; the line's runs (rr_make): their patterns,
		ds 1			; (rr_end - 1: 0, the line's start: cr_body)
rr_end:		ds 15			; the dot each ends at
RR_END		equ 16
rr_last:	ds 1			; the last's place (its low byte)
rl_deco:	ds 1			; a decoration's row on the line: it from rl_buf (else its runs)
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
pc_code:	ds 2			; pic_draw: the first row's code,
pc_black:	ds 1			; all black,
pc_colour:	ds 1			; in colour (colour_on, not black),
pc_sp:		ds 2			; the stack
cl_ptr:		ds 2			; cl_line: the ring's next free place,
cl_prev:	ds 2			; the newest line's code's place
st_w:		ds 2			; shapes_make: the widths,
st_left:	ds 1			; stretch: the dots still to go,
st_dot:		ds 1			; the dot
	display "page $8000 data end: ",$
	assert $ <= $A000
