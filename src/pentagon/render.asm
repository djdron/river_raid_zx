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
RING_BANK	equ 6			; (the 128K's banks 1, 3, 5, 7 slow while the beam is on the
					; screen: the lines' code run from an even one)
ln_ring		equ $C000
ln_ring_end	equ pp_rows		; (pic_draw's blocks past it, colour.asm's blocks' rows' code)
; Rows 0-159's blocks (pic_draw's; made at the start, render_init.asm: pp_make), 8 bytes each:
; LD SP with the row's end (screen A at $4000), LD IY with the next block (the last row's:
; pp_end), JP (HL) (the row's line's code); made in the Atari's RAM's free $0B00-$0FFF, moved
; to the ring's bank at its end (run there: the 128K's $4000-$7FFF slowed by the screen)
PP_BUILD	equ ATARI + $0B00
	assert PP_BUILD + 8 * RIVER_LINES <= ATARI + $1000
pp_rows		equ AT_SLOTS - 8 * RIVER_LINES	; (RING_BANK)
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
	BANK GAME_BANK
1:	ld a,(span_top)			; (its number)
	ld e,a
	BANK RING_BANK
	ld a,e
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

rl_make:
	RL_N
	assert bg_s4 == eg_e1 + 7 * 256
	ld a,l				; its patterns (drot's): the edge's AA, 55 by its place, the
	and 3				; water's none (rl_cache's; the bank's: rl_banks)
	ld (rl_ph),a
	rra
	ld a,$AA
	jr nc,1F
	ld a,$55
1:	ld (rl_edge),a
	call rl_banks
	ld a,255			; (no decoration's words: cq_bank)
	ld (cq_w1),a
	xor a
	ld (rl_deco),a
	ld a,(pd_on)			; (pncheck: a decoration's row on it)
	ld (rl_pd),a
	or a
	jp z,rl_lines
	xor a
	ld (pd_on),a
	call dk_find			; a decoration's row on it: none on the river, by its shores or
	jp z,rl_lines			; its runs
	call cq_make			; a simple line, the row in a bank's run: by its shores, the row
	ld a,(cq_on)			; over the bank's words (not a narrow island's: cq_on 3)
	dec a
	jr nz,1F
	call cq_deco
	ld a,(cq_on)
	dec a
	jp z,dk_putb
	jp p,dk_putbx			; (2: a shore's piece's word under it too)
1:	xor a				; else its picture in rl_buf, the row over it
	ld (cq_on),a
	inc a
	ld (rl_deco),a
	ld de,rl_buf
	call rl_draw
	jp dk_put

; A decoration's row on the line being made (pn_deco's: its 4-clock groups c from pd_byte - 5,
; 6 dots each from dot 6 c), by its block (dk_gen's: made moved; its row's, its first group's
; last 3 bits'): its words on the river (cq_w0 to cq_w1), their baked row's place (dk_m: $FF's;
; the others dk_ps on), bytes (dk_n), bank (dk_bank). Z: none on the river
dk_find:
	ld hl,(pd_bitmap)		; the row after the last one's, the same byte and width (most
	ex de,hl			; lines: dkc_*): its block a row on, the words the same
	ld hl,(dkc_next)
	or a
	sbc hl,de
	jr nz,.new0
	ld hl,(pd_byte)			; (its byte and width)
	ld bc,(dkc_byte)
	sbc hl,bc
	jr nz,.new0
	assert pd_width == pd_byte + 1 && dkc_width == dkc_byte + 1
	ld l,b				; (the next: a row on)
	ld h,0
	add hl,de
	ld (dkc_next),hl
	ld hl,(dkc_w0)
	ld (cq_w0),hl
	ld a,l
	inc a
	ret z				; (none: Z)
	ld hl,(dk_m)
	ld de,(dkc_step)
	add hl,de
	ld (dk_m),hl
	ret				; (NZ)
.new0	ld a,(pd_width)
	ld c,a
.new	ld l,c				; (the next row's)
	ld h,0
	add hl,de
	ld (dkc_next),hl
	ld a,(pd_byte)
	ld (dkc_byte),a
	ld a,c
	ld (dkc_width),a
	ld l,a				; its row: its bytes' place from its first's, by W (DE - first)
	ld h,0				; / W: its first rows the most
	add hl,hl
	ld a,low ROM_DECO_BITMAP
	add a,l
	ld l,a
	adc a,high ROM_DECO_BITMAP
	sub l
	ld h,a
	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	ex de,hl
	or a
	sbc hl,de
	ld b,0
	ld e,c
	ld d,b
	jr 2F
1:	inc b
2:	sbc hl,de			; (no carry before: the first's)
	jr nc,1B
	ld a,b
	ld (dk_row),a
	ld hl,$FFFF			; (none yet)
	ld (dkc_w0),hl
	ld a,(pd_byte)			; C: its first group + 8
	add a,8 - 5
	ld c,a
	ld a,(pd_width)			; its dk_tab's entry: (W - 3) * 8 + k (c's last 3 bits)
	ld b,a
	add a,a
	add a,a
	add a,a
	ld l,a
	ld a,c
	and 7
	bit 0,a				; (odd k: k + 5's, its first dot 2 to the left, the same word:
	jr z,1F				; dk_gen's 4 shifts)
	add a,5
	and 7
1:	or l
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	ld de,dk_tab - 3 * 32
	add hl,de
	ld a,(hl)
	ld (dk_bank),a
	inc hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ld b,(hl)			; its words (nw)
	ld a,b				; (its patterns' rows: 2 nw bytes apart)
	add a,a
	ld (dk_ps),a
	ld a,(dk_row)			; DE: its row's block: its first + row * nw * 10
	ld l,a
	ld h,0
	push de
	ld d,h
	ld e,l
	ld a,b
	jr 2F
1:	add hl,de
2:	dec a
	jr nz,1B
	add hl,hl
	ld d,h
	ld e,l
	add hl,hl
	add hl,hl
	add hl,de
	pop de
	add hl,de
	ex de,hl
	ld c,b				; (C: nw)
	ld a,(pd_byte)			; L: its first word + 3 (3 c / 8, c + 8), H: its last + 3
	add a,8 - 5
	ld l,a
	add a,a
	add a,l
	rrca
	rrca
	rrca
	and $1F
	ld l,a
	add a,c
	dec a
	ld h,a
	ld a,l				; those on the river (3 to 17): the first's place in the block
	sub 3
	jr nc,3F
	neg
	add a,a				; (2 bytes a word)
	add a,e
	ld e,a
	adc a,d
	sub e
	ld d,a
	ld l,3
3:	ld a,h
	cp 17
	jr c,4F
	ld h,17
4:	ld a,h
	sub l
	jr nc,5F
	xor a				; (none: Z)
	ret
5:	inc a
	add a,a
	ld (dk_n),a
	ld (dk_m),de
	add a,a				; (dk_putb's copy: its last bytes' LDIs)
	neg
	add a,low dk_putb.ldi_end
	ld ixl,a
	ld ixh,high dk_putb.ldi_end
	ld (dk_jp),ix
	ld a,l
	sub 3
	ld (cq_w0),a
	add a,a				; (dk_putb's: its first word's place)
	add a,low rl_buf
	ld ixl,a
	ld ixh,high rl_buf
	ld (dk_de),ix
	ld a,h
	sub 3
	ld (cq_w1),a
	ld hl,(cq_w0)
	ld (dkc_w0),hl
	ld a,c				; its rows' blocks: 10 nw bytes apart
	add a,a
	add a,a
	add a,c
	add a,a
	ld (dkc_step),a
	or 1				; (NZ)
	ret

; The decoration's row (dk_find's) over the bank (cq_deco's: in its run) into rl_buf's words:
; the bank's pattern each byte AND its mask, OR its picture
dk_putb:
	ld a,1 | ROM_48			; (dk_gen's bank)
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
.cp	ld ix,(dk_jp)			; (dk_n LDIs; bank 1 left in: render_line's)
	jp (ix)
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
; The patterns by a line's place (its last 2 bits: 12 bytes each): the bank, the edge, the
; water (no dots: the fuel depots' letters clear over it), each turned left as a decoration's
; 6 dots from dot 6 c go right (c's last 2 bits: 0, 6, 4, 2 dots): rl_bank, rl_edge, rl_water
; the first of each
	align 64
drot:	db $FF, $FF, $FF, $FF, $AA, $AA, $AA, $AA, $00, $00, $00, $00
	db $DD, $77, $DD, $77, $55, $55, $55, $55, $00, $00, $00, $00
	db $FF, $FF, $FF, $FF, $AA, $AA, $AA, $AA, $00, $00, $00, $00
	db $77, $DD, $77, $DD, $55, $55, $55, $55, $00, $00, $00, $00

; The newest line's code (in the ring after the line before's): rl_buf's 15 words from the
; right, LD DE,nn (a word unlike the one before it) and PUSH DE each, then LD HL with the line
; before's place, JP (IY) (IX spent)
cl_line:
	ld c,a				; (A: its number)
	ld hl,(cl_ptr)			; HL: its place (where the longest fits)
	ld de,-(ln_ring_end - LN_MAX + 1)
	add hl,de
	ld hl,(cl_ptr)
	jr nc,1F
	ld hl,ln_ring
1:	ld e,c
	ld d,high ln_lo
	ex de,hl
	ld (hl),e
	inc h
	ld (hl),d
	ex de,hl
	push hl
	ld a,(cq_on)			; by its shores (rl_make), else from its runs, or rl_buf's
	dec a
	jp z,cq_bodyp			; (cq_body if a decoration's row on it)
	dec a
	jp z,cq_bodyx			; (2: a piece's word under a decoration's row)
	jp p,cq_bodyj			; (3: a narrow island's)
	ld bc,$FFFF			; BC: the word in DE ($FFFF: none yet, DE never loaded so)
	ld a,(rl_deco)
	or a
	jp z,cr_body
	ld de,rl_buf + ROW_BYTES - 1	; DE: the word's D (its E before it)
	ld ixl,ROW_BYTES / 2
.w	ld a,(de)
	or a				; ($0000: PUSH AF, pic_draw's AF)
	jr z,.aa
.w1	dec e
	cp b
	jr nz,.d
	ld a,(de)
	cp c
	jr nz,.e
	inc a				; ($FFFF as in BC: DE not loaded yet, PUSH BC)
	jr z,.ff
.push	ld (hl),$D5			; PUSH DE: the word in DE
.next	inc hl
	dec e
	dec ixl
	jp nz,.w
.end	ld (hl),$21			; LD HL,nn
	inc hl
	ld de,(cl_prev)
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld (hl),$FD			; JP (IY)
	inc hl
	ld (hl),$E9
	inc hl
	ld (cl_ptr),hl
	pop hl				; (the next line's line before)
	ld (cl_prev),hl
	ret
.d	inc a				; D unlike: $FFFF (PUSH BC: pic_draw's BC $FFFF), or
	jr nz,1F			; LD DE,nn and PUSH DE
	ld a,(de)
	inc a
	jr nz,2F
.bc	ld (hl),$C5
	jr .next
1:	dec a
	ld b,a
	ld a,(de)
	jr .ld
2:	ld b,$FF
	dec a
	jr .ld
.e	inc a				; E unlike (D as in DE): the same
	jr nz,1F
	ld a,b
	inc a
	jr z,.bc
	ld a,$FF
	jr .ld
1:	dec a
.ld	ld c,a
	ld (hl),$11
	inc hl
	ld (hl),c
	inc hl
	ld (hl),b
	inc hl
	jr .push
.ff	ld a,b
	inc a
	jr z,.bc
	jr .push
.aa	dec e
	ld a,(de)
	inc e
	or a
	ld a,0
	jr nz,.w1
	dec e
	ld (hl),$F5
	jr .next
	assert ROW_BYTES == 30

; The line rl_n into DE (30 bytes) in one pass from the left: its runs of bank, edge, water
; in order, each to its end: the bank (the edge's on a flashing line: its bank gap to the
; end), the 4 dots of edge either side of each water's gap, a small island's inside (two water
; gaps, one bank gap) the edge's; where they meet the later from the earlier's end, the water
; up to the next gap's edge (TS-Conf's render.asm: the water's gaps over the bank, the edges
; over them)
; The line's code from its runs (rr_make; as the original's line, $AA8C, from runs of whole
; bytes and the edge's pieces where they meet): from the right, the whole words up to the
; next run's end one LD DE,nn (unless DE has it) and a PUSH DE each (PUSH BC: $FFFF); a word
; with runs' ends in it its right run's pattern, at each end x the left one's put in from x
; on the left (XOR the two's difference under cr_masks' dots before x). In the second
; registers HL the run's end (rr_end; rr_end - 1: 0, the line's start), C the pattern on its
; right, B the dot reached (from 240 down), E the word's first dot; IX the word being made
cr_body:
	exx
	ld a,(rr_last)
	ld l,a
	ld h,high rr_pat
	ld c,(hl)			; the last run's pattern
	add a,RR_END - 1		; the end before it
	ld l,a
	ld b,ROW_BYTES * 8
.w	ld a,b
	or a
	jr z,.done
	sub 16
	ld e,a
	ld a,(hl)
	sub e
	jr z,.whole
	jr nc,.part
.whole	ld a,(hl)			; to the run's end: the whole words
	add a,15
	and $F0
	ld d,a
	ld a,b
	sub d
	ld b,d
	rrca
	rrca
	rrca
	rrca
	ex af,af'
	ld a,c
	exx
	ld d,a
	ld e,a
	call cw_emit
	ex af,af'
	dec a
	jr z,2F
	dec hl				; the rest: as the first's PUSH
	ld d,(hl)
	inc hl
1:	ld (hl),d
	inc hl
	dec a
	jr nz,1B
2:	exx
	jr .w
.part	ld d,c				; (A: the end in the word)
	ld ixl,d
	ld ixh,d
.end	ld d,a				; the left run's pattern from the end x on the left
	res 4,l
	ld a,(hl)
	set 4,l
	xor c
	push hl
	ld h,high cr_masks
	ld l,d
	ld d,a
	ld a,(hl)
	and d
	xor ixl
	ld ixl,a
	set 5,l
	ld a,(hl)
	and d
	xor ixh
	ld ixh,a
	pop hl
	ld a,d
	xor c
	ld c,a
	dec l				; the end before it: in the word too?
	ld a,(hl)
	sub e
	jr z,1F
	jr nc,.end
1:	ld b,e
	push ix
	exx
	pop de
	call cw_emit
	exx
	jr .w
.done	exx
	jp cl_line.end

; The word DE's code at HL: PUSH BC ($FFFF), PUSH AF (0), else PUSH DE, after LD DE,nn unless DE has it
; already (BC: the word in DE)
cw_emit:
	ld a,d
	and e
	inc a
	jr z,.bc
	ld a,d
	or e
	jr z,.af
	ld a,e
	cp c
	jr nz,.ld
	ld a,d
	cp b
	jr z,.push
.ld	ld (hl),$11
	inc hl
	ld (hl),e
	inc hl
	ld (hl),d
	inc hl
	ld b,d
	ld c,e
.push	ld (hl),$D5
	inc hl
	ret
.bc	ld (hl),$C5
	inc hl
	ret
.af	ld (hl),$F5
	inc hl
	ret

; The line's runs from its numbers (rl_n) and patterns, in order, as rl_draw draws them:
; rr_pat each one's pattern, rr_end the dot it ends at (the next begins there); rr_last
; the last's place
rr_make:
	ld ix,rr_pat
	ld c,0				; C: the dot reached
	ld a,(rl_bank)			; the first gap: its left edge, water, right edge
	ld h,a
	ld a,(rl_n)
	sub 4
	call rr_add
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n)
	call rr_add
	ld a,(rl_n + 2)			; (the water up to the second gap's edge)
	cp $FF
	ld a,(rl_n + 1)
	jr z,1F
	ld a,(rl_n + 2)
	sub 4
	ld hl,rl_n + 1
	cp (hl)
	jr c,1F
	ld a,(hl)
1:	ld b,a
	ld a,(rl_water)
	ld h,a
	ld a,b
	call rr_add
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 1)
	add a,4
	call rr_add
	ld a,(rl_n + 2)			; the second gap
	cp $FF
	jr z,.end
	ld a,(rl_n + 6)			; between them: the bank, a small island's inside the edge
	cp $FF
	ld a,(rl_edge)
	jr z,1F
	ld a,(rl_bank)
1:	ld h,a
	ld a,(rl_n + 2)
	sub 4
	call rr_add
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 2)
	call rr_add
	ld a,(rl_water)
	ld h,a
	ld a,(rl_n + 3)
	call rr_add
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 3)
	add a,4
	call rr_add
.end	ld a,(rl_bank)			; the bank to the end
	ld h,a
	ld a,255
	call rr_add
	ld a,ixl
	dec a
	ld (rr_last),a
	ret
; A run to clock A's dot (rl_dots) of the pattern H, if past dot C (then C that dot)
rr_add:	ld e,a
	ld d,high rl_dots
	ld a,(de)
	cp c
	ret c
	ret z
	ld c,a
	ld (ix + RR_END),a
	ld (ix + 0),h
	inc ix
	ret

; (cq_make, cq_bank, cq_body, pn_deco, cq_deco: render_late.asm, copied past the program's
; resident code at the start's end)

; A line with no decoration: by its shores (cq_make) if it is simple, else from its runs
rl_lines:
	call cq_make
	ld a,(cq_on)
	or a
	ret nz
	jp rr_make

; The bank's pattern (rl_bank): the edge's on a flashing line, else by the line's colour's
; brightness (the Atari's: the bank's greens, the bridge's road's, as TS-Conf's line_bank),
; rd_pats' (the darker, the more dots), and its pieces' (rl_road: cq_pieces' 0, cq_road's
; 1-4, else 255: none, by its runs)
rl_banks:
	ld a,(rl_n + 5)
	cp 224
	jr nz,1F
	ld a,(rl_edge)			; (its PUSH: none, the edge's AA, 55 not BC's, AF's)
	ld (rl_bank),a
	xor a
	ld (rl_bop),a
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
.col	ld a,(rl_ph)			; its place's: the bank's pattern, its PUSH
	add a,low rl_c4
	ld l,a
	ld h,high rl_c4
	ld a,(hl)
	ld (rl_bank),a
	set 2,l
	ld a,(hl)
	ld (rl_bop),a
	ret
; Colour A the lines' (rl_col): its brightness b (2 b), its patterns by the line's place
; (rd_pats' 4 b on: rl_c4), their PUSH (rl_o4: PUSH BC $FF, PUSH AF $AA, else 0), their
; pieces (rd_slot's: rl_road)
rl_cache:
	ld (rl_col),a
	ld hl,rl_water			; (the water's no dots)
	ld (hl),0
	and $0E
	ld c,a
	rrca
	ld e,a
	ld d,0
	ld hl,rd_slot
	add hl,de
	ld a,(hl)
	ld (rl_road),a
	ld a,c
	add a,a
	ld e,a
	ld hl,rd_pats
	add hl,de
	ld de,rl_c4
	ld b,4
1:	ld a,(hl)
	ld (de),a
	push de
	inc de
	inc de
	inc de
	inc de
	ld c,$C5
	cp $FF
	jr z,2F
	ld c,$F5
	or a				; (never: the banks' patterns all dotted)
	jr z,2F
	ld c,0
2:	ld a,c
	ld (de),a
	pop de
	inc hl
	inc de
	djnz 1B
	ld a,(rl_road)			; its pieces by the line's place (cq_make's): cq_pieces', cq_road's
	ld c,high cq_pieces		; 1-4 (3 pages each), none (0); drot's 0 and 2 the same, 1 the
	or a				; next page, 3 the one after
	jr z,1F
	inc a
	ld c,0
	jr z,1F
	sub 2
	ld c,a
	add a,a
	add a,c
	add a,high cq_road
	ld c,a
1:	ld hl,cq_hi4
	assert high cq_hi4 == high (cq_hi4 + 3)
	ld (hl),c
	inc l
	ld a,c
	or a
	jr z,2F
	inc a
2:	ld (hl),a
	inc l
	ld (hl),c
	inc l
	or a
	jr z,3F
	inc a
3:	ld (hl),a
	ret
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

; the patterns by brightness 0-7 (the Atari's colour's 2 b; b 1: drot's), by the line's place
; (its last 2 bits), the dots 1 - b / 8 of them; their pieces (rl_road)
rd_pats:	db $FF, $FF, $FF, $FF, $FF, $DD, $FF, $77, $DD, $77, $DD, $77, $AA, $DD, $AA, $77
		db $AA, $55, $AA, $55, $88, $55, $88, $55, $88, $22, $88, $22, $00, $22, $00, $88
rd_slot:	db 255, 0, 1, 2, 3, 255, 4, 255

rl_draw:
	ld bc,0				; C: the dot reached, B: its byte's dots so far
	ld a,(rl_n)			; the first gap: its left edge, water, right edge
	sub 4
	ld hl,(rl_bank - 1)		; (H: the bank's pattern)
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n)
	call rl_run
	ld a,(rl_n + 2)			; (the water up to the second gap's edge)
	cp $FF
	ld a,(rl_n + 1)
	jr z,1F
	ld a,(rl_n + 2)
	sub 4
	ld hl,rl_n + 1
	cp (hl)
	jr c,1F
	ld a,(hl)
1:	ld hl,(rl_water - 1)
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 1)
	add a,4
	call rl_run
	ld a,(rl_n + 2)			; the second gap
	cp $FF
	jr z,.end
	ld a,(rl_n + 6)			; between them: the bank, a small island's inside the edge
	cp $FF
	ld a,(rl_edge)
	jr z,1F
	ld a,(rl_bank)
1:	ld h,a
	ld a,(rl_n + 2)
	sub 4
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 2)
	call rl_run
	ld hl,(rl_water - 1)
	ld a,(rl_n + 3)
	call rl_run
	ld a,(rl_edge)
	ld h,a
	ld a,(rl_n + 3)
	add a,4
	call rl_run
.end	ld a,(rl_bank)			; the bank to the end
	ld h,a
	ld a,255
; DE's dots from dot C to clock A's (RL_CLOCK0 the line's clock 0, 160 of them; clock k
; dot k + (k + 1) / 2; none if not past C) the pattern H; B the byte's dots so far (C not on
; a byte's start), DE that byte (in rl_buf: its page's rl_mask, rl_mask2; INC E). HL, IXL
; spent
rl_run:	push hl				; A: its dot (rl_dots)
	ld l,a
	ld h,high rl_dots
	ld a,(hl)
	pop hl
	cp c				; (not past C: none)
	ret c
	ret z
	ld l,a				; L: the dot it ends at
	xor c
	and $F8
	jr nz,.cross
	ld a,c				; in C's byte: B + the pattern's dots C to L
	and 7
	add a,a
	add a,a
	add a,a
	ld c,a
	ld a,l
	and 7
	or c
	add a,low rl_mask2
	ld c,e
	ld e,a
	ld a,(de)
	ld e,c
	and h
	or b
	ld b,a
	ld c,l
	ret
.cross	ld a,c				; IXL: the bytes between (into .fill: 2 bytes of code
	and $F8				; each from its end)
	neg
	add a,l
	and $F8
	rrca
	rrca
	sub 2
	ld ixl,a
	ld a,c				; C's byte: B + the pattern's dots from C, out
	and 7
	or low rl_mask
	ld c,e
	ld e,a
	ld a,(de)
	ld e,c
	and h
	or b
	ld (de),a
	inc e
	ld b,h				; (B, C: the pattern, the dot it ends at)
	ld c,l
	ld hl,.end
	ld a,l
	sub ixl
	ld l,a
	jr nc,1F
	dec h
1:	ld a,b
	jp (hl)
.fill	rept ROW_BYTES - 1
	ld (de),a
	inc e
	endr
.end	ld a,c				; L's byte: the pattern's dots before L
	and 7
	or low rl_mask
	ld l,e
	ld e,a
	ld a,(de)
	ld e,l
	cpl
	and b
	ld b,a
	ret
	assert (low rl_mask & 7) == 0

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
pic_draw:
	TM_COLOUR TM_APPLY
	ld a,2				; (spr_draw's: all the sprites, at pp_end)
	ld (SD_LO),a
	ld a,(gf_ahd)			; (bank 0's) ahead of the beam (gf_pre): each sprite
	push af				; after its last row (spr_rows.asm)
	BANK RING_BANK			; (the lines' code at $C000)
	pop af
	ld (pc_sp),sp
	or a
	call nz,sb_patch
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

	ifdef PN_SPR_MOVED
SD_LO		equ spr_draw.lo + 1	; (spr_draw's window: spr_rows.asm)
SD_SPAN		equ spr_draw.span + 1
	else
SD_LO		equ sd_wlo
SD_SPAN		equ sd_wspan
sd_wlo:		db 2			; spr_draw7's window: 2 + its first row, its rows (255: all)
sd_wspan:	db 255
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
sm_map1		equ $DB00		; (screen B: $C000-$DAFF)
sm_map2		equ sm_map1 + 256
sm_map4		equ sm_map2 + 256
sm_maph		equ sm_map4 + 256
u1		equ sm_maph + 3 * 256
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
dk_tab		equ $A700		; dk_gen: per decoration's width 3-10 and its first dot's place
					; in its word (8: 6 k mod 16), its rows' blocks: their bank
					; ($7FFD's), the first's place, their words (nw); 256 bytes over
					; the cartridge's 6502 code too
	assert dk_tab + 256 <= cq_road && low dk_tab == 0
	ifdef PN_SPR_MOVED
	assert o4 + 8 * O4_N * 7 <= $10000 && pn_wofont + 64 * 16 <= $10000 && (low pn_wfont & 15) == 0
	endif
	assert S1_EVEN + 512 <= $B48D	; (the cartridge's data from there)
; ------------------------------------------------------------------------------------------
; The panel (panel_pn.asm): a character, the needle into screen A

; The next row's place after DE's (in the screen: the character's rows, the third's)
	macro PN_DOWN
	inc d
	ld a,d
	and 7
	jr nz,.d@@
	ld a,e
	add a,32
	ld e,a
	jr c,.d@@
	ld a,d
	sub 8
	ld d,a
.d@@
	endm

; Panel position A's character, glyph L, 1.5 times as wide as the river: its 8 clocks (from an
; even one) 12 dots, character c from the river's dot 12 c: an even one from a byte's start
; (pn_wfont's: the byte, the next's left half), an odd one from the middle of one (pn_wofont's,
; the same dots 4 on: the byte's right half, the next); into screen A (PL_BANK)
	macro CP_EVEN			; a row: the byte, the next's left half (its right one kept)
	ld a,(hl)
	inc l
	ld (de),a
	inc e
	ld a,(de)
	and $0F
	or (hl)
	inc l
	ld (de),a
	dec e
	endm
	macro CP_ODD			; a row: the byte's right half (its left one kept), the next
	ld a,(de)
	and $F0
	or (hl)
	inc l
	ld (de),a
	inc e
	ld a,(hl)
	inc l
	ld (de),a
	dec e
	endm
char_put:
	ld h,0				; HL: its rows (2 bytes each), from the glyph's
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld b,PN_ROW0			; B: its first row, A: its place in the row
	cp 20
	jr c,1F
	sub 20
	ld b,PN_ROW1
	cp 20
	jr c,1F
	sub 20
	ld b,PN_ROW2
1:	ld c,a				; C: its byte (from the river's): c + c / 2; odd: the half
	srl a
	push af
	add a,c
	ld c,a
	push hl
	call row_addr			; DE: its first row's byte
	pop hl
	ld a,e
	add a,c
	ld e,a
	BANK PL_BANK			; (the characters)
	pop af
	jp c,.odd
	ld bc,pn_wfont
	add hl,bc
	dup 7
	CP_EVEN
	PN_DOWN
	edup
	CP_EVEN
	BANK GAME_BANK
	ret
.odd	ld bc,pn_wofont
	add hl,bc
	dup 7
	CP_ODD
	PN_DOWN
	edup
	CP_ODD
	BANK GAME_BANK
	ret
	assert (low pn_wfont & 15) == 0 && (low pn_wofont & 15) == 0

	macro NP_ROW			; needle_put's row: the bytes kept, the needle's dots over them
	ld a,(de)
	ld (hl),a
	inc l
	or b
	ld (de),a
	inc e
	ld a,(de)
	ld (hl),a
	inc l
	or c
	ld (de),a
	dec e
	endm
	macro NO_ROW			; needle_off's: the bytes back
	ld a,(hl)
	ld (de),a
	inc l
	inc e
	ld a,(hl)
	ld (de),a
	inc l
	dec e
	endm
; The needle (2 clocks: 3 dots, 10 rows) at clock A over the panel, screen A: its dot as
; the river's (sprites.asm: 8 + k + (k + 1) / 2, k = A - RL_CLOCK0); the bytes under it kept
; (pn_under, from pn_uaddr) for needle_off
needle_put:
	sub RL_CLOCK0
	ld c,a
	inc a
	srl a
	add a,c
	add a,8
	ld c,a				; its byte (from the river's) and the dots
	and 7
	ld b,a
	ld hl,$E000
	jr z,2F
1:	srl h
	rr l
	djnz 1B
2:	push hl
	ld a,c
	rrca
	rrca
	rrca
	and 31
	sub SCREEN_COL
	ld c,a
	ld b,PN_NEEDLE			; DE: its first row's byte
	call row_addr
	ld a,c
	add a,e
	ld e,a
	ld (pn_uaddr),de
	pop bc				; B, C: its dots
	ld hl,pn_under
	ld ixl,10
.row	NP_ROW
	PN_DOWN
	dec ixl
	jr nz,.row
	ret
	assert high pn_under == high (pn_under + 19)
; The needle off: the bytes it was over back
needle_off:
	ld de,(pn_uaddr)
	ld hl,pn_under
	ld b,10
.row	NO_ROW
	PN_DOWN
	djnz .row
	ret

; ------------------------------------------------------------------------------------------
; The sprites' entries (sprites.asm) into screen A: spr_draw (render_init.asm) at SPR_DRAW_AT
; (bank 2, over the cartridge's 6502 code, before ay_fntsc)
	ifdef PN_SPR_MOVED
	assert spr_draw_end <= ay_fntsc
	endif

	align 256
ov_exp2:	ds 2 * 256		; dh_obj's and spr_draw's: a byte's dots doubled (2 bytes:
					; pages; ov_exp4: quadrupled, in the Atari's RAM's $0600-)
	align 64
cr_masks:				; cr_body's: a word's dots before b (E; D at + 32)
	assert low cr_masks == 0		; (cr_body's: L the dot itself, + 32 by SET 5: from a
					; page's start, not just in one)
	db $00, $80, $C0, $E0, $F0, $F8, $FC, $FE, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF
	ds 15
	db $00, $00, $00, $00, $00, $00, $00, $00, $00, $80, $C0, $E0, $F0, $F8, $FC, $FE, $FF
; The shores' pieces (cq_body): for the patterns (drot's 0 and 2, 1, 3), the bank on
; the left then on the right, the edge's first dot o in its word: its word's code (o 0-10;
; LD DE,nn and PUSH DE), or its next word's then its word's (o 11-15)
	align 256
cq_pieces:
	lua allpass ; luamc-ok
	local sets = {{0xFF, 0xAA, 0x00}, {0xDD, 0x55, 0x00}, {0x77, 0x55, 0x00}}
	local function word(a, e, b, o, base)
		local lo, hi = 0, 0
		for k = 0, 15 do
			local f = base + k
			local p = (f < o) and a or ((f < o + 6) and e or b)
			local bit = (p >> (7 - k % 8)) & 1
			if k < 8 then lo = lo | (bit << (7 - k)) else hi = hi | (bit << (15 - k)) end
		end
		return lo, hi
	end
	for s = 1, 3 do
		local bank, edge, water = sets[s][1], sets[s][2], sets[s][3]
		for side = 0, 1 do
			local a, b = bank, water
			if side == 1 then a, b = water, bank end
			for o = 0, 15 do
				local code
				if o <= 10 then
					local lo, hi = word(a, edge, b, o, 0)
					code = {0x11, lo, hi, 0xD5, 0, 0, 0, 0}
				else
					local lo1, hi1 = word(a, edge, b, o, 16)
					local lo, hi = word(a, edge, b, o, 0)
					code = {0x11, lo1, hi1, 0xD5, 0x11, lo, hi, 0xD5}
				end
				for _, v in ipairs(code) do sj.add_byte(v) end
			end
		end
	end
	endlua
cq_road		equ $A800		; cq_pieces with the bank rd_pats' brightness 2, 3, 4, 6 (3
					; pages each: rl_banks' rl_road 1-4), over the cartridge's 6502
					; code, not used (cq_roads; after dk_gen's DG_SH)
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
