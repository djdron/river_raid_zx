; The bank's colour of the line just generated (the Next's and TS-Conf's; the C++ port's
; lineBankColour): the bridge's road colour by the row the line shows (road_row: set when
; the bridge is placed or put back, a line on with each line, scroll_objects), else the
; frame's (bank_colour). It changes only by a bridge: past one, the same colour as the line
; before. The port's BANK_FIRST (the first road colour's entry) and bank_sub (rl_sub from
; entry A, B)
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
	ld bc,(bank_n - 1)		; all), its entry: 1, then 4..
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
	add a,BANK_FIRST - 1
	ld b,a
1:	ld a,b
	jp bank_sub

; At the start: the bank's colours (bank_cols, bank_n): the two greens ($D2, $D6), then the
; road's by the bridge (the cartridge's table at $B4E5, its 20 rows), each once; the port's
; bank_new (a new one: A its number, E the colour) and bank_done (then)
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
	jp bank_done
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
	jp bank_new
