; The 48K's picture (cfg.inc's PN_48K: banks 5, 2, 0 for good): render.asm's but no paging and
; no lines' code. Each river line's picture made once (render_line: its 30 bytes into rl_buf, as
; render.asm's rl_draw draws them, its decoration over them), kept in the lines' ring: RV_N
; slots of RV_SLOT bytes (32-aligned: bytes 0-13 at +0, 14-29 at +16; rv_regs: where there is
; room), taken in turn, the line's slot in ln_lo,
; ln_hi (0: none, black: img_clear). Each picture (pic_draw, behind the beam: main_frame) all
; of the river's rows from them (rv_draw: by POP, PUSH) in bands from the top down, each
; band's sprites right after it. No colours yet (the river white paper, black ink).

RL_CLOCK0	equ 48			; the line's clock 0 (the Atari's 160 in the middle)
ROW_BYTES	equ 30			; a river row's bytes
CL_TOP		equ 16			; (colour.asm's: the colours' rows 2-19)
RV_TOP		equ 16			; the river's rows from RV_TOP (above it black: its attributes 0,
					; nothing drawn there; the sprites over it drawn as they are)
CL_END		equ RIVER_LINES
RV_SLOT		equ 32			; a slot (32-aligned): 2 spare, the row's 30 bytes (ln_lo, ln_hi:
RV_PAD		equ 2			; its + RV_PAD): the INT's return address on the 2 below SP as
					; rv_rows' POPs start (irq48), none of the row's
RV_LOW		equ $5B00		; the ring's slots: past the screen,
RV_LN		equ 256 / RV_SLOT
PN_GLYPHS	equ 32			; the panel's glyphs (render_init.asm's pn_glist: those a game
pn_wfont	equ ATARI + $0B00	; shows), made wide (pn_widen) into the Atari's RAM's free
pn_wofont	equ pn_wfont + PN_GLYPHS * 16	; $0B00-$0FFF (no pp_rows on the 48K)
pn_gmap		equ pn_wofont + PN_GLYPHS * 16	; (a glyph's slot)
	assert pn_gmap + 64 <= ATARI + $1000 && low pn_gmap == 0
ln_lo		equ ATARI + $0100	; each line's slot (render_line's; black_row: none, img_clear)
ln_hi		equ ATARI + $0200
RV_ATARI	equ pn_gmap + 64	; in the Atari's RAM's free
RV_AN		equ (ATARI + $1000 - RV_ATARI) / RV_SLOT
	assert RV_ATARI % RV_SLOT == 0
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

; Every line black (none made yet): the start, the river cleared (spans_clear): each line's slot
; black_row
img_clear:
	push hl
	ld hl,AK			; (rl_catch from the line due on: nonzero)
	ld (rl_jump),hl
	ld hl,AK			; (colour48.asm: the blocks' colours black, as their lines (black_row),
1:	ld (hl),0			; whatever the screen's dots: ak_pre's a frame before them)
	inc l
	jr nz,1B
	ld hl,$4000			; (rq's entries none: rq_at's)
1:	ld (hl),0
	ld a,l
	add a,8
	ld l,a
	cp RQ_N
	jr c,1B
	ld l,0
	inc h
	ld a,h
	cp $48
	jr c,1B
	ld hl,ln_lo
1:	ld (hl),low cl_black
	inc h
	ld (hl),high cl_black
	dec h
	inc l
	jr nz,1B
	pop hl
	ret

; The lines' code's ring from its first place (the start)
rv_init:
	ld hl,co_tab + 1		; (co_run's: no sprite on; co_tab's $FF)
	ld b,co_end - co_tab - 1
1:	ld (hl),0
	inc hl
	djnz 1B
	ld a,$FF
	ld (co_tab),a
	ld hl,rv_regs
	ld (cl_reg),hl
	call cl_next
	jp img_clear
; The next place (rv_regs': its 32-byte units, its first; the list's end 0: from its first)
cl_next:
	ld hl,(cl_reg)
	ld a,(hl)
	or a
	jr nz,1F
	ld hl,rv_regs
	ld a,(hl)
1:	inc hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ld (cl_reg),hl
	ld (cl_ptr),de
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,de
	ld (cl_end),hl
	ret

; The new line's code (rl_line's, from rl_buf: cl_gen) into the ring at cl_ptr (the next place's
; if it does not fit), its place in ln_lo, ln_hi; the older lines whose code it takes black
; (cl_drop)
cl_make:
	ld hl,(cl_end)			; the place's room for the longest: made there
	ld de,(cl_ptr)
	or a
	sbc hl,de
	ld a,h
	or a
	jr nz,.in
	ld a,l
	cp CL_MAX
	jr c,.tmp
.in	ex de,hl
	call cl_gen
	push hl
	ld de,(cl_ptr)			; (from DE to HL: those there black)
	call cl_drop
	pop hl
	jr .ln
.tmp	ld hl,cl_tmp			; else made in cl_tmp, copied
	call cl_gen
	ld de,cl_tmp
	or a
	sbc hl,de
	ld c,l				; C: its bytes
.fit	ld hl,(cl_end)			; the place's room
	ld de,(cl_ptr)
	or a
	sbc hl,de
	ld a,h
	or a
	jr nz,.ok
	ld a,l
	cp c
	jr nc,.ok
	ld hl,(cl_end)			; (none: the lines in the rest of it gone too)
	call cl_drop
	call cl_next
	jr .fit
.ok	ld hl,(cl_ptr)			; (DE: it)
	ld b,0
	add hl,bc
	push hl
	call cl_drop			; (C kept)
	ld b,0
	ld hl,cl_tmp
	ld de,(cl_ptr)
	ldir
	pop hl
.ln	ld a,(rl_line)			; its place in ln_lo, ln_hi; the next
	ld e,a
	ld d,high ln_lo
	ld bc,(cl_ptr)
	ex de,hl
	ld (hl),c
	inc h
	ld (hl),b
	ld (cl_ptr),de
	ret
; The oldest lines (from cl_tail) whose code starts from DE to HL black, and those CL_AGE old
cl_drop:
	push bc
	ld (cl_lo),de			; (cl_n: HL - DE, under 64: a line's code, the rest of a place)
	or a
	sbc hl,de
	ld a,l
	ld (cl_n),a
	ld a,(cl_tail)
	ld b,a
.t	ld a,(rl_line)
	sub b				; (B's age: B - rl_line)
	jr z,.ret
	neg
	cp CL_AGE
	jr nc,.drop
	ld l,b
	ld h,high ln_lo
	ld a,(hl)
	inc h
	ld h,(hl)
	ld l,a
	cp low cl_black			; (black: none, the next)
	jr nz,1F
	ld a,h
	cp high cl_black
	jr z,.next
1:	ld de,(cl_lo)
	or a
	sbc hl,de
	ld a,h
	or a
	jr nz,.ret
	ld a,(cl_n)
	cp l
	jr c,.ret
	jr z,.ret
.drop	ld l,b
	ld h,high ln_lo
	ld (hl),low cl_black
	inc h
	ld (hl),high cl_black
.next	dec b
	jr .t
.ret	ld a,b
	ld (cl_tail),a
	pop bc
	ret
CL_AGE		equ 240			; (ln_lo's lines kept apart: none as old as 256)

; rl_buf's 30 bytes as code at HL (HL past it): its 15 words from the right, each a PUSH:
; $0000 PUSH AF, $FFFF PUSH BC (rv_rows' AF, BC), else DE (the first such, loaded once) or HL
; (LD HL, or LD H, LD L when the other byte is as there); JP (IY) after them. A word as the one
; before it: its PUSH again (C), else worked out (IX: the word)
cl_gen:
	ld de,rl_buf + ROW_BYTES - 1
	ld b,ROW_BYTES / 2
	xor a
	ld (cl_df),a
	ld (cl_hf),a
	ld a,(de)
	dec e
	jr .n1
.w	ld a,(de)			; its high byte (the right one)
	dec e
	cp ixh
	jr nz,.n1
	ld a,(de)
	cp ixl
	jr nz,.n2
	dec e
	ld (hl),c			; (as the one before)
	inc hl
	djnz .w
	jp .end
.n1	ld ixh,a
	ld a,(de)
.n2	ld ixl,a
	dec e
	or ixh
	jr z,.af
	ld a,ixl
	and ixh
	inc a
	jr z,.bc
	ld a,(cl_df)
	or a
	jr z,.lde
	ld a,(cl_de + 1)
	cp ixh
	jr nz,.h
	ld a,(cl_de)
	cp ixl
	jr nz,.h
	ld c,$D5			; PUSH DE
	jr .put
.af	ld c,$F5			; PUSH AF
	jr .put
.bc	ld c,$C5			; PUSH BC
	jr .put
.lde	ld (hl),$11			; LD DE,nn
	inc hl
	ld a,ixl
	ld (hl),a
	inc hl
	ld a,ixh
	ld (hl),a
	inc hl
	ld (cl_de),ix
	ld a,1
	ld (cl_df),a
	ld c,$D5
	jr .put
.h	ld c,$E5			; PUSH HL
	ld a,(cl_hf)
	or a
	jr z,.lhl
	ld a,(cl_hl + 1)
	cp ixh
	jr nz,.h2
	ld a,(cl_hl)
	cp ixl
	jr z,.put
	ld (hl),$2E			; LD L,n
	inc hl
	ld a,ixl
	ld (hl),a
	inc hl
	ld (cl_hl),a
	jr .put
.h2	ld a,(cl_hl)
	cp ixl
	jr nz,.lhl
	ld (hl),$26			; LD H,n
	inc hl
	ld a,ixh
	ld (hl),a
	inc hl
	ld (cl_hl + 1),a
	jr .put
.lhl	ld (hl),$21			; LD HL,nn
	inc hl
	ld a,ixl
	ld (hl),a
	inc hl
	ld a,ixh
	ld (hl),a
	inc hl
	ld (cl_hl),ix
	ld a,1
	ld (cl_hf),a
.put	ld (hl),c
	inc hl
	dec b
	jp nz,.w
.end	ld (hl),$FD			; JP (IY)
	inc hl
	ld (hl),$E9
	inc hl
	ret
CL_MAX		equ ROW_BYTES / 2 * 4 + 2	; (a line's code at most)
	assert high rl_buf == high (rl_buf + ROW_BYTES - 1)

; Each line's picture made RQ_LAG lines late or more, as it comes to row RV_TOP (the rows above
; it never drawn): the ring's slots for the lines from RV_TOP down only; by m48 (main48.asm),
; between its pictures (rl_catch: the game's frames in the INTs, none of this in them). The
; newest line's colour and decoration (their state the frame's: gone by then) kept for it in
; rq (RQ_N entries, by the line's last 6 bits: in the screen's rows 0-15, black, no sprite
; there; line l's at $4000 + 256 (l / 8 mod 8) + 8 (l mod 8)): its numbers (span_top's) the
; spans' 256 lines' own
RQ_N		equ 64			; (64 x 8: made, its colour, pd_on, pd_byte, pd_width, pd_bitmap)
RQ_V		equ ATARI + $04C8	; (rq_new 8, rq_col, rl_line)
rq_new		equ RQ_V		; the newest line's entry (rq_make's)
rq_col		equ RQ_V + 8		; the newest line's colour (the line before's for road_row $7F)
rl_line		equ RQ_V + 9		; the line drawn last (rl_catch's; pncheck)
rl_jump		equ RQ_V + 22		; img_clear's (nonzero, 2 bytes): rl_catch from the one due
RQ_LAG		equ RV_TOP
	assert RQ_LAG == 16 && SP_TOP == RV_TOP

; push_line's (the game's frame): the newest line (span_top) into rq
render_line:
	call rq_make
	ld a,(span_top)
	call rq_at
	ex de,hl
	ld hl,rq_new
	ld bc,7
	ldir
	ret

; m48's, between its pictures: the lines from the one after rl_line to the one RQ_LAG older than
; the newest (span_top; a picture's frame ready: its rd_top, the ring's other slots its own), each from its numbers into rl_buf (dithered by its place: its last 2
; bits), copied into the ring's next place; past RQ_N - RQ_LAG of them (the river cleared, a
; new one from then on): the last alone
rl_catch:
	call lg48			; (main48.asm: the game's frames due, between the lines)
	ld a,(pic_phase)		; (a picture's frame ready: none newer than its row RV_TOP's,
	cp PIC_READY			; the ring's slots kept for its rows)
	ld a,(rd_top)
	jr z,1F
	ld a,(span_top)
1:	add a,RQ_LAG
	ld c,a
	ld a,(rl_jump)			; (the river cleared, img_clear's: from the one due on)
	or a
	jr nz,3F
	ld a,(rl_line)
	sub c
	ret z
	cp 128				; (drawn past it: rd_top a line before span_top)
	ret nc
	cp RQ_N - RQ_LAG + 1
	jr c,2F
3:	xor a
	ld (rl_jump),a
	ld a,c
	inc a
	ld (rl_line),a
2:	ld a,(rl_line)
	dec a
	ld (rl_line),a
	call rl_one
	jr rl_catch
rl_one:
	call rq_at
	ld a,(hl)
	or a
	ret z				; (none: the start's, the river cleared)
	push hl
	ld a,(rl_line)			; its numbers (RL_N's)
	ld l,a
	ld h,high eg_e1
	ld de,rl_n
	rept 8
	ld a,(hl)
	ld (de),a
	inc h
	inc e
	endr
	ld a,l				; its patterns: the edge's AA, 55 by its place (rl_banks: the
	and 3				; bank's)
	ld (rl_ph),a
	rra
	ld a,$AA
	jr nc,1F
	ld a,$55
1:	ld (rl_edge),a
	pop hl
	push hl
	ld a,(rl_n + 5)			; (224: rl_banks' edge's pattern)
	cp 224
	jr nz,2F
	call rl_banks
	jr 3F
2:	inc l				; its colour (rq_make's): a new one's patterns (rl_cache)
	ld a,(hl)
	ld hl,rl_col
	cp (hl)
	call nz,rl_cache
	call rl_banks.col
3:	ld de,rl_buf			; into rl_buf, then its code into the ring (cl_make)
	ld (rl_dst),de
	call rl_draw
	pop hl
	ld (hl),0
	inc l
	inc l
	ld a,(hl)			; a decoration's row on it: over it (pd_put)
	ld (rl_pd),a
	or a
	jr z,4F
	inc l
	ld a,(hl)
	ld (rp_byte),a
	inc l
	ld a,(hl)
	ld (rp_width),a
	inc l
	ld e,(hl)
	inc l
	ld d,(hl)
	ld (rp_bitmap),de
	call pd_put
4:	call cl_make
cl_done:				; (the checks: a line made)
	ret

; The newest line's (span_top's) entry into rq_new: made, its colour (rl_banks', its state
; now: road_row's, bank_colour's; none on a line of 224: the edge's), its decoration (pd_on
; taken)
rq_make:
	ld a,(span_top)			; its numbers (RL_N's, into lq_n: rl_n m48's)
	ld l,a
	ld h,high eg_e1
	ld de,lq_n
	rept 8
	ld a,(hl)
	ld (de),a
	inc h
	inc e
	endr
	call ak_make			; (colour48.asm: its block's colours, a middle line's)
	ld a,(lq_n + 5)
	cp 224
	jr z,.keep
	ld a,(road_row)			; the road's by its row; past it the frame's on its first line,
	cp $7F				; then the line before's
	jr z,.prev
	cp $7E
	jr z,.past
	or a
	jp m,.green
	ld e,a
	ld d,0
	ld hl,ROM_ROAD_COLOURS
	add hl,de
	ld a,(hl)
	jr .set
.past	ld a,$7F
	ld (road_row),a
.green	call bank_colour
	jr .set
.prev	ld a,(rq_col)
.set	ld (rq_col),a
.keep	ld hl,rq_new
	ld (hl),1
	inc l
	ld (hl),a
	inc l
	ld a,(pd_on)
	ld (hl),a
	or a
	ret z
	xor a
	ld (pd_on),a
	inc l
	ld a,(pd_byte)
	ld (hl),a
	inc l
	ld a,(pd_width)
	ld (hl),a
	inc l
	ld de,(pd_bitmap)
	ld (hl),e
	inc l
	ld (hl),d
	ret
	assert high rq_new == high (rq_new + 7)

; Line A's entry in rq: HL
rq_at:
	ld l,a
	and $38
	rrca
	rrca
	rrca
	or $40
	ld h,a
	ld a,l
	and 7
	add a,a
	add a,a
	add a,a
	ld l,a
	ret
	assert RQ_N == 64

	define RL_ANY_PAGE		; (lm_draw.asm: rl_draw into a slot, any page)
	include "lm_draw.asm"
; A decoration's row over the line in rl_buf (render_line's): its bytes (pd_width from
; pd_bitmap, its row r of the bitmap from ROM_DECO_BITMAP's first by its width), each its
; 4 clocks' dots (2, 1, 2, 1) from dot 6 c, 2 to the left at an odd first c (c: pd_byte - 5
; on): the black ones set, the edge's $AA or $55 by r, the water's dotted by r (a shade:
; $00, $22, $00, $88), the bank's the line's (pd_black, pd_bank: pd_init's); those
; off the river's 240 dots left out (pncheck's)
pd_put:
	ld a,(rp_width)			; r: (pd_bitmap - the first of its width) / its width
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
	ld hl,(rp_bitmap)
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
	ld a,(rp_byte)			; X: 6 c - 2 (c odd) + 16 (none below 0)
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
6:	ld a,l				; (pd_s: X & 7; pd_b: X / 8 - 2, below 0 off the row)
	and 7
	ld (pd_s),a
	sra h
	rr l
	sra h
	rr l
	sra h
	rr l
	ld a,l
	sub 2
	ld (pd_b),a
	ld a,(pd_wpat)			; the water's pattern rotated left by 0-3 (by a byte's shift: the
	ld hl,pd_wr			; dots shifted right as they are, the patterns as on the screen)
	ld b,4
7:	ld (hl),a
	inc hl
	rlca
	djnz 7B
	ld a,(rp_width)
	ld b,a
	ld hl,(rp_bitmap)
; each byte: its dots set S (black, edge by its pattern, water by its), all but the bank's T,
; both shifted by its X & 7 (s) into 2 bytes: each (the byte and not T) or S, on the row only
.g	push bc
	push hl
	ld e,(hl)			; E: its bitmap byte
	ld a,(pd_s)			; B: s (its byte: pd_b)
	ld b,a
	ld d,high pd_black		; its masks (bits 7-2) from its clocks' bits 1 (H) and 0 (L)
	ld a,(de)			; (pd_init's): the water's both (D), the black none (C), the
	ld h,a				; bank's L's alone, the edge's H's alone
	inc d
	ld a,(de)
	ld l,a
	and h
	ld d,a
	ld a,h
	or l
	cpl
	and $FC
	ld c,a
	ld a,d
	xor l
	ld l,a
	ld a,d
	xor h
	ld h,a
	ld a,l				; T
	cpl
	and $FC
	ld (pd_t),a
	ld a,(pd_epat)			; S: the edge's pattern rotated by s (period 2: cpl at odd s)
	bit 0,b
	jr z,1F
	cpl
1:	and h
	or c
	ld c,a
	ld a,b				; the water's rotated by s (period 4)
	and 3
	add a,low pd_wr
	ld l,a
	adc a,high pd_wr
	sub l
	ld h,a
	ld a,(hl)
	and d
	or c
	ld c,a				; C: S
	ld a,7				; the shift: B RRCAs (.r1, .r2), the high byte's dots ($FF >> s)
	sub b
	ld (.r1 + 1),a
	ld (.r2 + 1),a
	ld a,b
	add a,low pd_fm
	ld l,a
	ld h,high pd_fm
	ld b,(hl)			; B: the high byte's dots
	ld a,c
.r1	jr .q1
.q1	rept 7
	rrca
	endr
	ld c,a				; C: S rotated
	ld a,(pd_t)
.r2	jr .q2
.q2	rept 7
	rrca
	endr
	ld e,a				; E: T rotated
	ld a,(pd_b)			; the high byte
	cp ROW_BYTES
	jr nc,3F
	ld hl,(rl_dst)			; (a slot's: in its 32)
	add a,l
	ld l,a
	ld a,e
	and b
	cpl
	and (hl)
	ld d,a
	ld a,c
	and b
	or d
	ld (hl),a
3:	ld a,(pd_b)			; the low byte
	inc a
	cp ROW_BYTES
	jr nc,.n
	ld hl,(rl_dst)			; (a slot's: in its 32)
	add a,l
	ld l,a
	ld a,b
	cpl
	ld b,a				; B: the low byte's dots
	ld a,e
	and b
	cpl
	and (hl)
	ld d,a
	ld a,c
	and b
	or d
	ld (hl),a
.n	ld hl,pd_s			; the next: 6 dots on
	ld a,(hl)
	add a,6
	cp 8
	jr c,1F
	sub 8
	inc hl
	inc (hl)
	dec hl
1:	ld (hl),a
	pop hl
	pop bc
	inc hl
	dec b
	jp nz,.g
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
	or a				; (in colour: not black)
	ld a,0
	jr nz,4F
	ld a,(colour_on)
4:	ld (pc_colour),a
	ld a,PIC_READY
	ld (pic_phase),a
	ret

; The picture into screen A (main_frame: behind the beam, the interrupts off): the river's rows
; from the lines' slots, the sprites over them (rv_draw)
pic_draw:
	TM_COLOUR TM_APPLY
	ld a,(pc_black)
	or a
	jp nz,pd_blk
	call ak_top			; its first row's line older than the clearing: all black (its
	jp z,pd_blk			; attributes; colour48.asm)
	call rv_draw
pp_end:					; (the checks: the picture drawn)
	ld a,(pc_colour)		; the river's attributes white paper (black while cleared; 2:
	or a				; in colour, ak_pre's before the picture)
	ld a,2
	jr nz,4F
	ld a,(river_on)
	dec a
	jr z,2F
	ld a,$38
	call river_attrs
	ld a,1
4:	ld (river_on),a
	jr 2F
pd_blk	ld a,(river_on)			; all black: its attributes (its rows kept)
	or a
	jr z,3F
	xor a
	ld (river_on),a
	call river_attrs
3:
pd_pad	ld bc,1				; (m48: none, the game's frames in the INTs)
1:	dec bc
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
	ld hl,$5800 + 32 * (RV_TOP / 8) + SCREEN_COL
	ld c,(RIVER_LINES - RV_TOP) / 8
1:	ld b,ROW_BYTES
2:	ld (hl),a
	inc hl
	djnz 2B
	ld de,32 - ROW_BYTES
	add hl,de
	dec c
	jr nz,1B
	ret

; The river's rows (row r the line rd_top + r: its slot, black_row if none: img_clear) from the
; top down, each sprite's rows right after theirs (main48.asm's co_run): the sprites on (spr_tab's,
; the plane's last; none all above RV_TOP) onto its list, CO_LST
rv_draw:
	push ix
	push iy
	ld a,(rd_top)
	add a,RV_TOP
	ld (rv_ln),a
	ld hl,$4000 + 32 * (RV_TOP / 8) + SCREEN_COL + ROW_BYTES
	ld (rv_ix),hl
	ld a,RV_TOP
	ld (rv_r1),a
	xor a
	ld (co_n),a
	ld e,low rv_xo			; the bullet, the missile, the shell, the tank on: by their keys
	ld h,high spr_tab
	ld l,low se_bullet
	call .x
	ld l,low se_missile
	call .x
	ld l,low se_shell
	call .x
	ld l,low se_tank
	call .x
	ld l,e
	ld h,high rv_xo
	ld (hl),$FF
	ld a,low se_objs
	ld (rv_on),a
	ld a,low rv_xo
	ld (rv_xp),a
.loop	ld a,(rv_on)			; the next object on (L, its key C; none: $FF)
	ld l,a
	ld h,high spr_tab
	ld c,$FF
1:	ld a,l
	cp low se_tank
	jr z,3F
	ld a,(hl)
	inc a
	jr nz,2F
	ld a,l
	add a,SE_SIZE
	ld l,a
	jr 1B
2:	inc l
	add a,(hl)
	dec l
	ld c,a
3:	ld a,l
	ld (rv_on),a
	ld a,(rv_xp)			; the next of the others (DE): the bullet, the missile, the
	ld e,a				; shell first if their first row is not below the object's
	ld d,high rv_xo			; last; the tank if its last row is above the object's first
	ld a,(de)
	inc a
	jr z,.obj
	dec a
	cp low se_tank
	set 3,e
	ld a,(de)
	res 3,e
	jr nz,1F
	ld b,a
	inc c
	jr z,.ext
	dec c
	ld a,(hl)
	add a,2
	cp b
	jr z,.obj
	jr c,.obj
	jr .ext
1:	cp c
	jr nc,.obj
.ext	ld a,e
	inc a
	ld (rv_xp),a
	ld a,(de)
	ld l,a
	jr .draw
.obj	ld a,c
	inc a
	jr z,.end
	ld a,l
	add a,SE_SIZE
	ld (rv_on),a
.draw	ld a,(hl)			; onto CO_LST (none all above RV_TOP)
	inc l
	add a,(hl)
	dec l
	cp RV_TOP + 1
	jr c,.loop
	ld a,l
	call .put
	jr .loop
.end	ld hl,se_plane			; the plane last
	ld a,(hl)
	inc a
	ld a,l
	call nz,.put
	call co_sort
	call co_run			; (main48.asm)
	pop iy
	pop ix
	ret
.put	ld c,a
	ld a,(co_n)
	add a,low CO_LST
	ld e,a
	ld d,high CO_LST
	ld a,c
	ld (de),a
	ld a,(co_n)
	inc a
	ld (co_n),a
	ld h,high spr_tab
	ret
; L's entry, if on: by its key (C: the tank's its last row + 2, the others' their first + 1)
; after those not above it in rv_xo (E: its end)
.x	ld a,(hl)
	inc a
	ret z
	ld c,a
	ld a,l
	cp low se_tank
	jr nz,7F
	ld a,c
	inc l
	add a,(hl)
	dec l
	ld c,a
7:	ld a,l
	ld (rv_xt),a
	ld h,high rv_xo
	ld l,e
4:	ld a,l
	cp low rv_xo
	jr z,6F
	dec l
	set 3,l
	ld a,(hl)
	res 3,l
	cp c
	jr z,5F
	jr c,5F
	ld b,(hl)
	inc l
	ld (hl),b
	set 3,l
	ld (hl),a
	res 3,l
	dec l
	jr 4B
5:	inc l
6:	ld a,(rv_xt)
	ld (hl),a
	set 3,l
	ld (hl),c
	inc e
	ld h,high spr_tab
	ret
	assert SPR_N <= CO_LN

; L's sprite (spr_tab's), its first row, on the stack to DE
co_start:
	ld (co_sched),sp
	ex de,hl
	ld sp,hl
	ld hl,co_done
	push hl
	ex de,hl
	ld h,high spr_tab
	jp spr_one
; co_sq: CO_LST's sprites by their first rows' pairs (SE_ROW's | 1; the tank's, a row down: - 1;
; not above RV_TOP), each the key and its place in CO_LST (insertion: those of a pair in CO_LST's
; order), $FF after; co_qp: its first (co_mrow's: the next to start)
co_sort:
	ld hl,co_sq
	ld (co_qp),hl
	ld a,(co_n)
	or a
	jr z,.e
	ld b,a
	ld c,low CO_LST
.lp	push bc
	ld l,c
	ld h,high CO_LST
	ld l,(hl)
	ld h,high spr_tab
	ld a,l
	cp low se_tank
	ld a,(hl)
	jr nz,1F
	dec a
1:	cp RV_TOP
	jr nc,2F
	ld a,RV_TOP
2:	or 1
	ld d,a				; D: its key, E: its place
	ld e,c
	ld hl,(co_qp)
3:	ld a,l				; those after it up
	cp low co_sq
	jr z,4F
	dec l
	dec l
	ld a,(hl)
	cp d
	jr z,5F
	jr c,5F
	ld b,a
	inc l
	ld c,(hl)
	inc l
	ld (hl),b
	inc l
	ld (hl),c
	dec l
	dec l
	dec l
	jr 3B
5:	inc l
	inc l
4:	ld (hl),d
	inc l
	ld (hl),e
	ld hl,(co_qp)
	inc l
	inc l
	ld (co_qp),hl
	pop bc
	inc c
	djnz .lp
.e	ld hl,(co_qp)
	ld (hl),$FF
	ld hl,co_sq
	ld (co_qp),hl
	ld a,(hl)
	ld (co_nk),a
	inc l
	ld a,(hl)
	ld (co_nkp),a
	ret
; The sprites' rows on co_run's 2 rows (co_y1: the second), in CO_LST's order (rv_draw's:
; spr_tab's, as the 128K's and main's: the later on top): those on (co_tab, by their places, $FF
; after: HL walks it), each its rows (co_resume), those starting in them (co_sq's from co_qp,
; waited ones too) among them, their first rows (co_start); C: K, the next to start's place if
; its first row is not below and a stack is free, else $FF
co_mrow:
	ld hl,co_tab
.m	ld a,(co_y1)
	ld b,a
	ld a,(co_nk)			; (the next to start's key)
	ld c,$FF
	cp b
	jr z,1F
	jr nc,.rs
1:	ld a,(co_act)
	cp (1 << CO_SN) - 1
	jr z,.rs
	ld a,(co_nkp)			; (its place)
	ld c,a
.rs	ld a,c				; those on before K, their rows ($FF after: none)
	cp (hl)
	jr c,.st
	jr z,.st
	push bc				; (K, its place kept: co_resume's stack below)
	push hl
	inc l
	ld e,(hl)
	inc l
	ld d,(hl)
	ex de,hl
	call co_resume			; (int48.asm)
	pop hl
	pop bc
	ld de,(co_ysp)			; (its SP then; 0: its end)
	ld a,d
	or e
	jr z,.off
	inc l
	ld (hl),e
	inc l
	ld (hl),d
	inc l
	inc l
	jr .rs
.off	push bc				; its end: its stack free, those after it down ($FF too)
	push hl
	inc l
	inc l
	inc l
	ld a,(hl)
	cpl
	ld b,a
	ld a,(co_act)
	and b
	ld (co_act),a
	ld a,(co_cnt)
	dec a
	ld (co_cnt),a
	add a,a
	add a,a
	add a,low co_tab + 1
	pop de
	sub e
	ld c,a
	ld b,0
	ld h,d
	ld a,e
	add a,4
	ld l,a
	push de
	ldir
	pop hl
	pop bc
	jr .rs
.st	ld a,c				; K's: a stack (C its bit, DE its top)
	inc a
	ret z
	ld a,c
	ld (co_ni),a
	ld (co_ph),hl
	ld a,(co_act)
	ld b,a
	ld c,1
	ld de,CO_STK + CO_SS
1:	ld a,b
	and c
	jr z,2F
	sla c
	ld a,e
	add a,CO_SS
	ld e,a
	jr 1B
2:	push bc
	call co_ent			; (int48.asm)
	call co_start			; (render48.asm) its first rows
	pop bc
	ld hl,(co_ph)
	ld de,(co_ysp)
	ld a,d
	or e
	jr z,.dn
	push de				; on: into co_tab at HL (those from it up, $FF too)
	ld a,(co_cnt)
	add a,a
	add a,a
	add a,low co_tab
	ld e,a
	sub l
	inc a
	push bc
	ld c,a
	ld b,0
	ld a,e
	ld l,a
	add a,4
	ld e,a
	ld d,h
	lddr
	pop bc
	ld hl,co_cnt
	inc (hl)
	ld hl,(co_ph)
	ld a,(co_ni)
	ld (hl),a
	inc l
	pop de
	ld (hl),e
	inc l
	ld (hl),d
	inc l
	ld (hl),c
	inc l
	ld a,(co_act)
	or c
	ld (co_act),a
.dn	ex de,hl			; started: the next
	ld hl,(co_qp)
	inc l
	inc l
	ld (co_qp),hl
	ld a,(hl)
	ld (co_nk),a
	inc l
	ld a,(hl)
	ld (co_nkp),a
	ex de,hl
	jp .m

; The river's rows from rv_r1 to A (none: A not past it), each its line's code (ln_lo, ln_hi:
; PUSHes into the row from its end; AF $0000, BC $FFFF, AF' spare), then JP (IY) back here for
; the next; the loop's own in the other registers (the lines' code not using them): HL' the
; row's end in the screen (rv_ix), DE' its line's in ln_lo (rv_ln), B' the rows left; IX the
; line's code
rv_rows:
	ld c,a
	ld a,(rv_r1)
	cp c
	ret nc
	TM_HERE TM_APPLY
	ld a,(rv_r1)
	ld (rv_r0),a
	ld b,a
	ld a,c
	ld (rv_r1),a
	sub b
.go	ld (rv_sp),sp
	exx
	ld b,a
	ld hl,(rv_ix)
	ld a,(rv_ln)
	ld e,a
	ld d,high ln_lo
	exx
	ld iy,.row
	ld bc,0
	push bc
	pop af
	ex af,af'			; (AF': $0000, swapped in at each line)
	dec bc				; ($FFFF)
	exx
	jr .lp
.two	ld a,(rv_r1)			; (co_run's) its 2 rows from rv_r1: without the checks
	ld (rv_r0),a
	add a,2
	ld (rv_r1),a
	ld a,2
	jr .go
.row	exx				; (the labels: int48.asm's)
	ex af,af'
	inc h				; the next row (the screen's layout: 010y7y6 0y2y1y0, y5y4y3)
	ld a,h
	and 7
	jr z,.cross
.nx	dec b
	jr z,.done
.lp	ld a,(de)			; its line's code
	ld ixl,a
	inc d
	ld a,(de)
	ld ixh,a
	dec d
	inc e
	ld sp,hl
	exx
	ex af,af'
	jp (ix)
.cross	ld a,l
	add a,32
	ld l,a
	jr c,.nx
	ld a,h
	sub 8
	ld h,a
	jr .nx
.done	ld (rv_ix),hl
	ld a,e
	ld (rv_ln),a
	exx
	ld sp,(rv_sp)
rv_band:				; (the checks: the band's rows drawn)
rv_bend:
	ret
	assert SCREEN_COL + ROW_BYTES <= 32 && RIVER_LINES % 8 == 0 && low spr_tab == 0 && low (se_plane + SE_SIZE) != 0

; A black row's code (the lines older than the river's clearing, those the ring's dropped)
cl_black:
	ds ROW_BYTES / 2,$C5		; (PUSH BC: $FFFF)
	jp (iy)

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
pd_s:		ds 1			; the group's first dot + 16: & 7,
pd_b:		ds 1			; / 8 - 2 (pd_s + 1),
pd_fm:		db $FF, $7F, $3F, $1F, $0F, $07, $03, $01	; $FF >> s
	assert high pd_fm == high (pd_fm + 7) && pd_b == pd_s + 1
rl_dst:		ds 2			; the line's slot's first byte (rl_one's: rl_draw's, pd_put's)
pd_t:		ds 1			; a byte's dots but the bank's,
pd_wr:		ds 4			; the water's pattern rotated left by 0-3
rl_pd:		ds 1			; a decoration's row on the line (pncheck)
pm_base:	ds 2			; pl_make (the 48K's): the rows' place,
pm_odd:		ds 2			; the odd ones' past it
river_on:	ds 1			; the river's attributes: 0 black, 1 white, 2 in colour
cl_ptr:		ds 2			; the ring's next byte,
cl_end:		ds 2			; its place's end,
cl_reg:		ds 2			; the next place (rv_regs),
cl_tail:	ds 1			; the oldest line whose code may be there (cl_drop),
cl_lo:		ds 2			; cl_drop: from,
cl_n:		ds 1			; its bytes,
cl_de:		ds 2			; cl_gen: DE's word,
cl_hl:		ds 2			; HL's,
cl_df:		ds 1			; DE loaded,
cl_hf:		ds 1			; HL loaded
rv_sp:		ds 2			; rv_draw: the stack,
rv_r0:		ds 1			; the band's first row, its end (the rows drawn),
rv_r1:		ds 1
rv_on:		ds 1			; the next object's entry (low),
rv_xp:		ds 1			; the next of the others' (rv_xo's low),
rv_xt:		ds 1			; (rv_draw.x's)
sd_lim:		ds 1			; spr_draw7 (the 48K's): from sd_next to sd_end, those whose key is
sd_end:		ds 1			; below sd_lim (the first not: stops)
	align 16
rv_xo:		ds 8			; the bullet, the missile, the shell, the tank on: their entries by
rv_xk:		ds 8			; their keys ($FF: the end), their keys (rv_xo + 8)
rv_ln:		ds 1			; (rv_rows': the next row's line)
rv_ix:		ds 2			; IX, IY past it
; The ring's slots' places: their slots, their first
rv_regs:	db RV_N1
		dw rv_slots
		if RV_NG > 0		; (none: not listed, 0 the list's end)
		db RV_NG
		dw rv_slotg
		endif
		if RV_N0 > 0
		db RV_N0
		dw rv_slots0
		endif
		db RV_LN
		dw RV_LOW
		db RV_AN
		dw RV_ATARI
		db 5			; (the Atari's RAM's free bits, pncheck's PNFREE: past the
		dw ATARI + $1040	; panel's 60 characters, TEXT_LO $70FF; start_attract's
		db 1			; clear_atari_vars their pages' at its spans_clear)
		dw ATARI + $00E0
		db 1
		dw ATARI + $04E0
		db 1
		dw ATARI + $0560
		db 4			; (rq's there before: rq_at's now)
		dw ATARI + $0580
		db 1024 / RV_SLOT	; (ov_exp4's before: display_hits' hit_test4 now)
		dw ATARI + $0600
		db 256 / RV_SLOT	; (pd_edge: none on the 48K, pd_init's)
		dw pd_edge
		db 0
RV_N		equ RV_N1 + RV_NG + RV_N0 + RV_LN + RV_AN + 5 + 3 + 4 + 1024 / RV_SLOT + 256 / RV_SLOT
	display "the lines' ring's slots: ",/D,RV_N
	assert RV_N >= RIVER_LINES - RV_TOP + 2	; (pncheck: a picture's line up to 161 old, the
					; slots' from RQ_LAG old)
	ifndef PN_NO_AY
	align 16
ay_shown:	ds AYR			; ay_one.asm's ay_out: the AY's registers on the chip
	endif
st_w:		ds 2			; shapes_make: the widths,
st_left:	ds 1			; stretch: the dots still to go,
st_dot:		ds 1			; the dot
cl_tmp:		ds CL_MAX		; the new line's code (cl_make's)
	display "page $8000 data end: ",$


