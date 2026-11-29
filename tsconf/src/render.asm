; A generated line as the picture shows it, in the 16-colour mode: the 2-bit colour indices of
; the playfield (0 the background, 1 the bank, 2 the bank edge, 3 the water), two dots per
; colour clock (a byte: both nibbles the index), colour clocks WINDOW_FIRST..WINDOW_FIRST +
; 159 of the 192: 160 bytes at the start of the line's 256. One palette (PAL_RIVER): 2 the
; edge, 3 the water (apply), the bank in its colour's entry (1 or 9.., bank_init), set by
; line_bank only when the line's colour changes (by a bridge): nothing switched per line.

WINDOW_FIRST	equ 20		; the first colour clock shown (the water never comes nearer)
RL_CLOCK0	equ 32 + WINDOW_FIRST	; the clock of the line's byte 0

; By the line's numbers (spans.asm, at span_top: draw_line's; copied to rl_n): the whole line the bank's
; value (its colour's entry, line_bank; the edge's on a flashing line: a bank gap to its end),
; the water's gaps over it, both by the DMA's fill (in words: a byte more either side goes
; under an edge); then by the CPU the edges (4 dots either side of each water gap), a small
; island's inside (water gaps two, bank gaps one: the edge's), and a decoration's row
; (dl_deco_*) through the line's set of tables. A dot a byte (both nibbles). Into the
; picture's line HL (0-511, more wraps), through window 1 (put back to WORK_PAGE at the end);
; the bytes off the screen (160-255) are the line's own, so a clock left of the window wraps
; into them.
render_line:
	push hl
	call line_bank
	ld a,(span_top)			; the line's numbers into rl_n (their pages in window 1,
	ld l,a				; where the picture goes): eg_e1-eg_s4, bg_e1-bg_s4
	ld h,high eg_e1
	ld de,rl_n
	rept 8
	ld a,(hl)
	ld (de),a
	inc h
	inc e
	endr
	assert bg_e1 == eg_s4 + 256 && high rl_n == high (rl_n + 7)
	pop hl
	ld a,h				; the page: VID_PAGE + line / 64
	and 1
	ld h,a
	ld a,l
	add hl,hl
	add hl,hl
	ld e,h
	and 63				; the line's place in it: (line & 63) x 256
	ld (rl_hi),a
	add a,$40
	ld h,a
	ld a,e
	add a,VID_PAGE
	ld (rl_page),a
	ld bc,PAGE1
	out (c),a
	ld bc,DMACTRL			; (the DMA free: a reset's clearing, the SFILE)
1:	in a,(c)
	rla
	jr c,1B
	ld a,(rl_n + 5)			; the bank's value: the edge's on a flashing line (its
	cp 224				; bank gap to the line's end)
	ld a,$22
	jr z,2F
	ld a,(rl_sub)
2:	ld (rl_word),a
	ld (rl_word + 1),a
	ld bc,DMASADDRX			; the source: rl_word
	ld a,HIGH_PAGE
	out (c),a
	dec b
	ld a,high (rl_word - $C000)
	out (c),a
	dec b
	ld a,low rl_word
	out (c),a
	ld bc,DMADADDRX			; the line: 80 words from its byte 0
	ld a,(rl_page)
	out (c),a
	dec b
	ld a,(rl_hi)
	out (c),a
	dec b
	xor a
	out (c),a
	ld bc,DMANUM
	out (c),a
	ld bc,DMALEN
	ld a,79
	out (c),a
	ld bc,DMACTRL
	ld a,$04
	out (c),a
	ld a,$33			; the water's value (the fill has read the bank's)
	ld (rl_word),a
	ld (rl_word + 1),a
	ld de,rl_n			; the water's gaps
	call .water
	ld e,low (rl_n + 2)
	ld a,(de)
	inc a
	call nz,.water
	ld bc,DMACTRL			; (the fills done: the edges over their ends)
1:	in a,(c)
	rla
	jr c,1B
	ld c,$22
	ld de,rl_n			; the edges: 4 dots either side of each gap
	call .edges
	ld e,low (rl_n + 2)
	ld a,(de)
	inc a
	jr z,.deco
	call .edges
	ld a,(rl_n + 6)			; a small island (one bank gap): the edge's inside
	inc a
	jr nz,.deco
	ld a,(rl_n + 1)
	sub RL_CLOCK0
	ld l,a
	ld a,(rl_n + 2)
	sub RL_CLOCK0
	sub l
	jr z,.deco
	jr c,.deco
	ld b,a
2:	ld (hl),c
	inc l
	djnz 2B
.deco	ld a,(dl_deco_w)		; a decoration's row: its bytes through the line's tables
	or a
	jr z,.end
	ld ixl,a
	ld a,(dl_deco_pos)		; (4 dots a byte: byte p at 4 p - WINDOW_FIRST)
	add a,a
	add a,a
	sub WINDOW_FIRST
	ld l,a
	ld de,(dl_deco_ptr)
	ld a,(rl_set)
	ld ixh,a
.byte	ld a,(de)
	ld c,a
	inc de
	ld b,ixh
	rept 3
	ld a,(bc)
	ld (hl),a
	inc l
	inc b
	endr
	ld a,(bc)
	ld (hl),a
	inc l
	dec ixl
	jr nz,.byte
.end	ld bc,PAGE1
	ld a,WORK_PAGE
	out (c),a
	ret
; the gap at DE (its start; its end the next byte): 4 edge dots (C) before its start and
; from its end (DE kept)
.edges	ld a,(de)
	sub RL_CLOCK0 + 4
	ld l,a
	rept 4
	ld (hl),c
	inc l
	endr
	inc e
	ld a,(de)
	dec e
	sub RL_CLOCK0
	ld l,a
	rept 3
	ld (hl),c
	inc l
	endr
	ld (hl),c
	ret
; the water's gap at DE (its start; its end the next byte): by the DMA (the one before it
; done), its words from the even byte at or before its start to the even one at or after its
; end (DE kept)
.water	inc e
	ld a,(de)			; (its end: up to the next even byte)
	dec e
	sub RL_CLOCK0 - 1
	and $FE
	ld c,a
	ld a,(de)
	sub RL_CLOCK0
	jr nc,1F
	xor a				; (none left of the window)
1:	and $FE
	ld b,a
	ld a,c
	sub b
	ret c
	ret z
	rrca				; its words - 1
	dec a
	push af
	push bc
	ld bc,DMACTRL
2:	in a,(c)
	rla
	jr c,2B
	pop af				; (its first byte)
	ld bc,DMADADDRL
	out (c),a
	pop af
	ld bc,DMALEN
	out (c),a
	ld bc,DMASADDRL
	ld a,low rl_word
	out (c),a
	ld bc,DMADADDRH
	ld a,(rl_hi)
	out (c),a
	ld bc,DMACTRL
	ld a,$04
	out (c),a
	ret

; The bank's colour of the line just generated (the C++ port's lineBankColour): the bridge's
; road colour by the row the line shows (road_row: set when the bridge is placed or put back,
; a line on with each line, scroll_objects), else the frame's (bank_colour); rl_set its set
; of tables (pix_sets). It changes only by a bridge: past one, the same set as the line before
line_bank:
	ld a,(road_row)
	cp $7F
	ret z
	cp $7E				; the first line past the road: the new green, then no more
	jr z,.past
	or a
	jp m,.green
	add a,low ROM_ROAD_COLOURS
	ld l,a
	ld a,high ROM_ROAD_COLOURS
	adc a,0
	ld h,a
	ld a,(hl)
	jr .entry
.green	call bank_colour
	jr .entry
.past	ld a,$7F
	ld (road_row),a
	call bank_colour
.entry	ld hl,rl_colour			; the same colour as the line before: nothing to change
	cp (hl)
	ret z
	ld (hl),a
	ld hl,bank_cols			; its place in bank_cols (none: the first; bank_init has them
	ld bc,(bank_n - 1)		; all), its entry: 1, then 9..
	ld c,0
.find	cp (hl)
	jr z,.found
	inc hl
	inc c
	djnz .find
	ld c,0
.found	ld a,c
	or a
	ld b,1
	jr z,1F
	add a,8
	ld b,a
1:	ld a,b				; both nibbles
	add a,a
	add a,a
	add a,a
	add a,a
	or b
	ld (rl_sub),a
	ld a,c				; a decoration's bytes: the greens' own sets (none on a road
	ld b,high pix_set0		; line: the first's)
	or a
	jr z,3F
	dec a
	jr nz,3F
	ld b,high pix_set1
3:	ld a,b
	ld (rl_set),a
	ret

; The bank's colours into the river's palette (CRAM group 0): the two greens ($D2, $D6), then
; the road's by the bridge (the cartridge's table at $B4E5, its 20 rows), each once: entries 1,
; then 9.. (2 and 3 are the edge's and the water's, 4-8 the panel's)
bank_init:
	ld a,$FF			; (line_bank: no colour yet)
	ld (rl_colour),a
	ld a,$7E			; (no bridge yet: the green on the first line)
	ld (road_row),a
	xor a
	ld (bank_n),a
	ld a,$D2
	call .add
	ld a,$D6
	call .add
	ld hl,ROM_ROAD_COLOURS
	ld b,20
1:	ld a,(hl)
	push hl
	push bc
	call .add
	pop bc
	pop hl
	inc hl
	djnz 1B
	jr pix_sets
.add	ld e,a				; already there: nothing
	ld hl,bank_cols
	ld a,(bank_n)
	or a
	jr z,.new
	ld b,a
	ld a,e
2:	cp (hl)
	ret z
	inc hl
	djnz 2B
.new	ld a,(bank_n)
	cp BANK_COLS
	ret nc
	ld (hl),e
	inc a
	ld (bank_n),a
	cp 2				; its entry: 1, then 9..
	jr c,3F
	add a,7
3:	ld b,a
	xor a				; (group 0)
	jp cram_set

; The dots' tables of the two greens (bank_cols' first two), always there: pix_set0 and
; pix_set1, 4 pages each: page k's byte b is b's dot k as the picture has it (both nibbles): 0,
; 2, 3 themselves, 1 the green's entry (1, 9) (a decoration's row: render_line). At the start
; (bank_init)
pix_sets:
	ld e,1
	ld h,high pix_set0
	call .one
	ld e,9
	ld h,high pix_set1
	call .one
	ret
.one	ld c,0				; C: the dot
.page	ld l,0
.byte	ld a,l
	ld b,c
	inc b
2:	rlca
	rlca
	djnz 2B
	and 3
	cp 1
	jr nz,3F
	ld a,e
3:	ld d,a
	add a,a
	add a,a
	add a,a
	add a,a
	or d
	ld (hl),a
	inc l
	jr nz,.byte
	inc h
	inc c
	ld a,c
	cp 4
	jr c,.page
	ret
