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
; The ring of the lines' code: bank RING_BANK at $C000 (in while cl_line makes a line's, and
; while pic_draw runs them: the screen at $4000)
	ifndef PN_RING_8000
RING_BANK	equ 6			; (the 128K's banks 1, 3, 5, 7 slow while the beam is on the
					; screen: the lines' code run from an even one)
	else
RING_BANK	equ 7			; (PN_RING_8000: the ring in page $8000; bank 7 pic_draw's
	endif				; with the sprites, the colours' code and blocks)
	ifndef PN_RING_8000
ln_ring		equ $C000
ln_ring_end	equ pp_rows		; (pic_draw's blocks past it, colour.asm's blocks' rows' code)
	else
ln_ring		equ lt_late_end		; (PN_RING_8000: in page $8000 past the resident code, the
ln_ring_end	equ AT_V		; late code's; bank RING_BANK pic_draw's blocks, the colours')
	endif
; Rows 0-159's blocks (pic_draw's; made at the start, render_init.asm: pp_make), 8 bytes each:
; LD SP with the row's end (screen A at $4000), LD IY with the next block (the last row's:
; pp_end), JP (HL) (the row's line's code); made in the Atari's RAM's free $0B00-$0FFF, moved
; to the ring's bank at its end (run there: the 128K's $4000-$7FFF slowed by the screen)
PP_BUILD	equ ATARI + $0B00
	assert PP_BUILD + 8 * RIVER_LINES <= ATARI + $1000
	ifndef PN_RING_8000
pp_rows		equ AT_SLOTS - 8 * RIVER_LINES	; (RING_BANK)
	else
pp_rows		equ PP_BUILD		; (PN_RING_8000: where made: the turbo machines' $4000-$7FFF
	endif				; as fast as the rest)
CL_TOP		equ 16			; in colour (colour_on): rows CL_TOP to CL_END - 1 only, their
CL_END		equ RIVER_LINES		; colours' rows 2-19 (the rest black: its attributes 0; the
					; player's plane at the bottom whole)
; (a picture's lines, the 162 newest at most, always in the ring: their code at most LN_MAX
; each, and the ring's end left where the longest would not fit)
	assert ln_ring_end - ln_ring >= 162 * LN_MAX + LN_MAX - 1
ln_lo		equ ATARI + $0100	; each line's code's place (by its number; black_code: none)
ln_hi		equ ATARI + $0200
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
	ifdef PN_RING_8000
	RL_N				; (PN_RING_8000: rl_make in bank 4 with neither eg_* nor
	call bank_colour		; bank_colour: its numbers, its colour first)
	ld (rl_bcol),a
	BANK B4_BANK
	endif
	call rl_make			; (its bank: the game's, or dk_putb's 1)
	ld a,(span_top)			; a block's middle line: its cells' row's colours (colour.asm:
	ld (at_top),a			; bank 4; span_top, road_row in vars_shared.asm: never out)
	and 7
	cp AT_LINE
	jr nz,1F
	ld a,(road_row)
	ld (at_road),a
	BANK B4_BANK
	call at_make
	ifndef PN_RING_8000
	BANK GAME_BANK
	endif
1:	ld a,(span_top)			; (its number)
	ld e,a
	ifndef PN_RING_8000
	BANK RING_BANK
	ld a,e
	call cl_line
	else
	BANK B4_BANK			; (PN_RING_8000: cl_line bank 4's, the ring here; the
	ld a,e				; colours' blocks bank RING_BANK's)
	call cl_line
	BANK RING_BANK
	endif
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

	ifndef PN_RING_8000
	include "lm_rl.asm"
	endif
; The decoration's row (dk_find's) over the bank (cq_deco's: in its run) into rl_buf's words:
; the bank's pattern each byte AND its mask, OR its picture
dk_putb:
	ld a,1 | ROM_48			; (dk_gen's bank)
	BANK_A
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
.cp	ld ix,(dk_jp)			; (dk_n LDIs; bank 1 left in: render_line's)
	jp (ix)
	ifdef PN_RING_8000
	if high $ != high ($ + 20)	; (.ldi's in a page)
	ds $100 - low $
	endif
	endif
.ldi	rept 10
	ldi
	endr
.ldi_end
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
	ret
	ifndef PN_RING_8000
	include "lm_drot.asm"
	endif
	ifndef PN_RING_8000
	include "lm_emit.asm"
	endif

	ifndef PN_RING_8000
	include "lm_runs.asm"
	endif
	ifndef PN_TWO_SCREENS		; (else in bank 0: river_raid.asm)
	include "sp_tank.asm"
	endif
; sp_set's for the tank (A its H: + 4 the odd clock's, L its first row's t): TK_AT +
; (8 p + s) TK_N 6 + 6 t
sp_tk:	and 4
	ifdef PN_SPR_MOVED
	add a,a
	or (ix + SE_LO)
	endif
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
	ifdef PN_SPR_MOVED
	inc b
	jr 2F
1:	add hl,de
2:	djnz 1B
	else
	inc b				; (PN_SPR_PLAIN: not moved; the odd clock's + TK_N 6)
	dec b
	jr z,1F
	add hl,de
1:
	endif
	ld (ix + SE_PTR),l
	ld (ix + SE_PTR + 1),h
	ret

	ifndef PN_RING_8000
	include "lm_draw.asm"
	endif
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
1:
	ifndef PN_TWO_SCREENS
	ld (pd_jp + 1),de
	else
	ld (pd_jpv),de			; (pic_two.asm's: bank 7's not in now)
	endif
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



	ifndef PN_TWO_SCREENS
; The picture into screen A (main_frame: behind the beam, the interrupts off), RING_BANK in:
; rows 0-159 from the top down, a block each
; (pp_rows): the stack at its end, back there at the next block (IY; past the last, pp_end),
; its line's code (HL: each line's code puts the next's there). Then the sprites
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
	call z,spr_draw
	BANK GAME_BANK
	ld a,(pc_black)			; all black: its rows ~32 000 ticks, made longer than a
	or a				; frame, so it passes the next INT as the others do (the
	jr z,2F				; cycle 2 frames, the game no quicker while it is black)
pd_pad	ld bc,PIC_BLACK_PAD / 26	; (pn_times': none in cycles of 1)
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
	else
; (PN_TWO_SCREENS) the picture into the screen not shown: bank 7's (pic_two.asm)
pic_draw:
	TM_COLOUR TM_APPLY
	BANK RING_BANK
	call pic_draw7
	BANK GAME_BANK
	TM_COLOUR TM_IDLE
	ret
; The next picture's blocks to its screen (gf_mid's, in the wait for the INT: pic_two.asm)
pic_next:
	push bc
	BANK RING_BANK
	call pt_next
	BANK GAME_BANK
	pop bc
	ret
; The picture drawn shown (main_frame's, gf_mid's: the INT just come, the beam above the
; screen): the screens swapped
pic_flip:
	ld a,(pic_show)
	or a
	ret z
	xor a
	ld (pic_show),a
	ld a,(pn_7ffd)			; to B: the panel's changes since its copy too (pn_copy)
	and 8
	jr nz,1F
	ld a,(pn_dn)
	or a
	jr z,1F
	push de
	push hl
	push ix
	BANK RING_BANK
	call pn_copy
	BANK GAME_BANK
	pop ix
	pop hl
	pop de
1:	ld a,(pn_7ffd)
	xor 8
	ld (pn_7ffd),a
	or GAME_BANK
	ld bc,P7FFD
	out (c),a
	ret
	ds 2				; (pd_rows' stack: an INT's return)
pd_af:	dw 0				; pd_rows' AF (pic_two.asm's: put each picture),
pd_jpv:	dw pp_rows			; its first row's block (pic_start's)
	endif

	ifdef PN_SPR_PLAIN
; (PN_SPR_PLAIN) spr_draw in bank 7 with the pictures (spr_plain.asm)
spr_draw:
	BANK SPR_BANK
	jp spr_draw7
	endif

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
TK_N		equ 8 * 13		; (the tank's rows: 8 frames, 11 rows at most + 2)
	ifdef PN_SPR_MOVED
SPR_BANK	equ 7
PL_BANK		equ 3
SPR_DRAW_AT	equ $A000		; spr_draw (render_init.asm: put there at the start's end, over
					; the cartridge's 6502 code, not used)
TK_BANK		equ 4			; the tank's frames with their mask (tk_make)
TK_AT		equ $C000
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
	else
; (PN_SPR_PLAIN: spr_plain_init.asm, spr_plain.asm) the pictures not moved, in bank 7 past
; screen B: the maps as above (2 j, 3 j, 6 j), u1 (2 bytes a row: even, then the odd clock's
; O1_N 2 on), u2 (3), u4 (6); the players' ppl (2, even then odd PL_N 2 on), the missile's
; pmis (3); the tank's (TK_AT: 6 a row, even then odd TK_N 6 on); spr_draw's code past them.
; The panel's characters in PL_BANK as above
SPR_BANK	equ 7
PL_BANK		equ 3
TK_BANK		equ 7
sm_map1		equ $DB00		; (screen B: $C000-$DAFF; plain: a map's v, the row's
sm_map2		equ sm_map1 + 256	; offset 2 v in o1's, v in o2's (3 j), 2 v in o4's (3 j):
sm_map4		equ sm_map2 + 256	; spr_draw7)
u1		equ sm_map4 + 256
u2		equ u1 + 2 * O1_N * 2
u4		equ u2 + O2_N * 3
ppl		equ u4 + O4_N * 6
pmis		equ ppl + 2 * PL_N * 2
TK_AT		equ pmis + 4
SPR_DRAW_AT	equ TK_AT + 2 * TK_N * 6
pn_wfont	equ $C000
pn_wofont	equ pn_wfont + 64 * 16
	endif
S1_ODD		equ $A800		; (the start's only, till pn_widen: over the cartridge's 6502
D3		equ $AA00		; code, not used, where cq_road's go later)
S1_EVEN		equ $AD00
	ifndef PN_RING_8000
dk_tab		equ $A700		; dk_gen: per decoration's width 3-10 and its first dot's place
					; in its word (8: 6 k mod 16), its rows' blocks: their bank
					; ($7FFD's), the first's place, their words (nw); 256 bytes over
					; the cartridge's 6502 code too
	assert dk_tab + 256 <= cq_road && low dk_tab == 0
	endif
	ifdef PN_SPR_MOVED
	assert o4 + 8 * O4_N * 7 <= $10000 && pn_wofont + 64 * 16 <= $10000 && (low pn_wfont & 15) == 0
	endif
	assert S1_EVEN + 512 <= $B48D	; (the cartridge's data from there)
; ------------------------------------------------------------------------------------------
	ifndef PN_RING_8000
	include "panel_put.asm"
	else
; The panel's code in bank 3 with its glyphs (panel_put.asm): its way in from bank 0
char_put:
	ld de,pc_char
	jr 1F
needle_put:
	ld de,pc_needle
	jr 1F
needle_off:
	ld de,pc_noff
1:	push af
	ld a,PL_BANK | ROM_48
	push bc
	BANK_A
	pop bc
	pop af
	call 2F
	BANK GAME_BANK
	ret
2:	push de
	ret
	endif

; ------------------------------------------------------------------------------------------
; The sprites' entries (sprites.asm) into screen A: spr_draw (render_init.asm) at SPR_DRAW_AT
; (bank 2, over the cartridge's 6502 code, before ay_fntsc)
	ifdef PN_SPR_MOVED
	assert spr_draw_end <= ay_fntsc
	endif
	ifdef PN_SPR_PLAIN
; (in ov_exp2's page's padding, seen with bank 7 in: spr_draw7's tables and variables
; (spr_plain.asm), pic_two.asm's pn_copy; in its page)
pad_at:
; an object's picture by its map (B mod 8: 0 single, 4 its odd clock's, 1 double, 2 quadruple)
sp_base:	dw u1, u2, u4, 0, u1 + O1_N * 2, u2, u4, 0
sp_r3:		dw spr_draw7.d0, spr_draw7.d1, spr_draw7.d2, spr_draw7.d3
	dw spr_draw7.d4, spr_draw7.d5, spr_draw7.d6, spr_draw7.d7
sp_r2or:	dw spr_draw7.or0, spr_draw7.or1, spr_draw7.or2, spr_draw7.or3
	dw spr_draw7.or4, spr_draw7.or5, spr_draw7.or6, spr_draw7.or7
sp_r2xor:	dw spr_draw7.xor0, spr_draw7.xor1, spr_draw7.xor2, spr_draw7.xor3
	dw spr_draw7.xor4, spr_draw7.xor5, spr_draw7.xor6, spr_draw7.xor7
	assert high sp_base == high $
	assert high sp_base == high (sp_base + 15)
sp_s:		ds 1			; the entry's shift (the bullet's first byte),
sp_h:		ds 1			; its SE_HI,
sp_w:		ds 1			; its width
sp_n:		ds 1			; an object past the right edge (.redge): its bytes past it;
sp_o:		ds 1			; the tank past an edge (.tke): its bytes in sp_tb from here,
sp_k:		ds 1			; their count,
		db 0			; (sp_k's high byte: LDIR's BC)
sp_tb:		ds 4			; its row made
	assert high sp_tb == high (sp_tb + 3)
	ifdef PN_TWO_SCREENS
; The panel's places changed since B's copy (PN_NOTE's, 2 bytes wide each) from A into B (pp_end;
; pic_flip's: those since, before B is shown)
pn_copy:
	ld a,(pn_dn)
	or a
	ret z
	ld b,a
	xor a
	ld (pn_dn),a
	ld ix,pn_dl
.place	ld l,(ix + 0)			; HL: A's byte, DE: B's ($8000 on), C: the rows
	ld a,(ix + 1)
	ld c,8
	or a
	jp p,2F
	ld c,10
	and $7F
2:	ld h,a
	ld e,l
	add a,$80
	ld d,a
.row	ld a,(hl)
	ld (de),a
	inc l
	inc e
	ld a,(hl)
	ld (de),a
	dec l
	dec e
	inc h				; (the next row's: PN_DOWN's)
	inc d
	ld a,h
	and 7
	jr nz,1F
	ld a,l
	add a,32
	ld l,a
	ld e,a
	jr c,1F
	ld a,h
	sub 8
	ld h,a
	ld a,d
	sub 8
	ld d,a
1:	dec c
	jr nz,.row
	inc ix
	inc ix
	djnz .place
	ret
	endif
	ifdef PN_TWO_SCREENS
; The picture's rows (pic_two.asm's at_pic, at_go: bank 7 in): screen A's through bank 5 at
; $C000 too (the blocks' stack $C000 on: pp_make's), none of the blocks swapped; in them bank
; 7's code not seen: here, and their end (pd_end: bank 7 again, then pp_end)
pd_rows	ld a,(pt_hi)			; (bank 7's: $80 B, 0 A)
	or a
	jr nz,1F
	BANK 5
1:	ld hl,(pc_code)
	ld bc,$FFFF			; (the lines' PUSH BC: black; PUSH AF: 0, the water's)
	ld sp,pd_af
	pop af
	ret				; (pd_jpv: pic_start's first row's block)
pd_end	ld sp,pd_af			; (an INT's return there, not in a screen: pd_af's guard)
	BANK RING_BANK
	jp pp_end
; The INT in the picture's rows (the stack may be in the screen): counted, nothing pushed but
; its return (AF' spent: none of the picture's), the interrupts left off
irq_pic:
	ex af,af'
	ld a,(ints)
	inc a
	ld (ints),a
	ex af,af'
	ret
	endif
	assert high $ == high pad_at	; (ov_exp2 where it was: none past the padding)
	endif

	align 256
ov_exp2:	ds 2 * 256		; dh_obj's and spr_draw's: a byte's dots doubled (2 bytes:
					; pages; ov_exp4: quadrupled, in the Atari's RAM's $0600-)
	ifndef PN_RING_8000
	include "lm_tables.asm"
	endif
	ifndef PN_RING_8000
cq_road		equ $A800		; cq_pieces with the bank rd_pats' brightness 2, 3, 4, 6 (3
					; pages each: rl_banks' rl_road 1-4), over the cartridge's 6502
					; code, not used (cq_roads; after dk_gen's DG_SH)
	endif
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
	ifdef PN_TWO_SCREENS
PN_DMAX		equ 16
pn_dn:		ds 1			; the panel's places changed since B's copy: their count, each
pn_dl:		ds 2 * PN_DMAX		; its first row's byte in A, 2 bytes wide, its rows 8 (10: the
	assert high pn_dl == high (pn_dl + 2 * PN_DMAX - 1)	; high byte's bit 7 on; PN_NOTE)
	endif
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
	ifdef PN_RING_8000
rl_bcol:	ds 1			; the bank's colour (render_line's, for rl_banks)
	align 256
sx_dot:		ds 256			; (PN_RING_8000: sp_set's, colour.asm's at_install's; ay_tables'
ay_noise_room:	ds AN_ROOM		; ay_fntsc first; ay_noise: at_install's)
	endif
st_dot:		ds 1			; the dot
	display "page $8000 data end: ",$
	assert $ <= $A000
