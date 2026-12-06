; The sprites over the river: the objects (display's ds_obj, by slot) and the players (the
; plane, its bullet, the tank, the helicopter's missile, the shell: display_hits' dh_desc), as
; the display of the picture's frame (the second of its two) saw them. While the game runs
; (bank 0), each is put into a list (spr_buf, in the Atari's RAM's unused $0600-$09FF): the
; rows it shows on the river, its byte and shift, its rows' bytes (as wide as it is: doubled,
; quadrupled by ov_exp2, ov_exp4). The picture (render) puts them into the screen by XOR
; after the river (which the next picture's river covers again): black on the water, white on
; the bank. Each byte shifted by the collisions' tables (display_hits: HT_LO + D the byte
; moved right D dots, HT_HI + D what it leaves for the next byte; D = 0: HT_IDENT, HT_ZERO).

spr_buf		equ ATARI + $0600	; (not cleared by start_game, start_attract)
SPR_END		equ ATARI + $0A00 - 160	; (no sprite added past here: room for its rows)

; ------------------------------------------------------------------------------------------
; The game's part (bank 0)

; At the display's start: the list empty (the picture's frame only)
obj_off:
	ld a,(spr_on)
	or a
	ret z
	ld hl,spr_buf
	ld (spr_ptr),hl
	ret

; The object of slot ds_current (display_simple's: ds_rowp its first row, going down in
; memory, ds_rows of them from the line of ds_counter, X and size at IY + 22, + 33). IY kept
ds_obj:
	ld a,(spr_on)
	or a
	ret z
	ld a,(ds_rows)
	or a
	ret z
	ld b,a
	ld a,(ds_counter)
	sub $44
	ld d,a
	ld hl,(ds_rowp)
	ld e,(iy + 22)
	ld a,1
	ld (sp_dir),a
	ld c,$FF
	ld a,(iy + 33)
	jp sp_add

; After the display: the players (dh_desc: a row of line L at base + L, its dots the mask's),
; then the list's end
spr_players:
	ld a,(spr_on)
	or a
	ret z
	ld ix,dh_desc
	ld b,5
1:	push bc
	ld a,(ix + 7)			; (no rows: none)
	or a
	jr z,2F
	ld b,a
	ld d,(ix + 6)			; the first line's row
	ld a,(ix + 0)
	add a,d
	ld l,a
	ld a,(ix + 9)
	adc a,0
	ld h,a
	ld e,(ix + 3)
	ld c,(ix + 1)
	xor a
	ld (sp_dir),a
	ld a,(ix + 4)
	call sp_add
2:	ld de,DH_SIZE
	add ix,de
	pop bc
	djnz 1B
	ld hl,(spr_ptr)
	ld (hl),$FF
	ret

; A sprite into the list: its rows from HL (the next one down at HL + 1, or HL - 1 with
; sp_dir), B of them from line D (220-255: above the screen), at clock E, size A (1 double,
; 3 quadruple, else single), its dots C's. Rows above or below the river left out
sp_add:
	push af
	ld a,c
	ld (sp_mask),a
	pop af
	and 3
	ld c,2
	cp 1
	jr z,1F
	ld c,4
	cp 3
	jr z,1F
	ld c,1
1:	ld a,c
	ld (sp_w),a
	ld a,d				; the first row on the river: rows left out above it
	cp 220
	jr nc,.above
	sub RIVER_FIRST
	jr nc,.in
	neg
	jr .skip
.above	neg
	add a,RIVER_FIRST
.skip	cp b
	ret nc
	ld c,a
	ld a,b
	sub c
	ld b,a
	push de
	ld e,c
	ld d,0
	ld a,(sp_dir)
	or a
	jr z,1F
	sbc hl,de
	jr 2F
1:	add hl,de
2:	pop de
	xor a
.in	cp RIVER_LINES			; (below the river: none)
	ret nc
	ld c,a				; C: its first row
	add a,b				; none past the river's last
	cp RIVER_LINES + 1
	jr c,1F
	ld a,RIVER_LINES
	sub c
	ld b,a
1:	push hl
	ld hl,(spr_ptr)
	ld a,h				; (no room: none)
	cp high SPR_END
	jr c,1F
	jp nz,.full
	ld a,l
	cp low SPR_END
	jp nc,.full
1:	ld (hl),c			; the row, the rows,
	inc hl
	ld (hl),b
	inc hl
	ld a,e				; the screen's byte (the dot: clock - 4),
	sub 4
	ld e,a
	rrca
	rrca
	rrca
	and 31
	ld (hl),a
	inc hl
	ld a,e				; the shift's pages
	and 7
	jr z,1F
	add a,HT_LO
	ld (hl),a
	inc hl
	add a,HT_HI - HT_LO
	ld (hl),a
	jr 2F
1:	ld (hl),HT_IDENT
	inc hl
	ld (hl),HT_ZERO
2:	inc hl
	ld a,(sp_w)			; the width
	ld (hl),a
	inc hl
	ex de,hl			; DE: the list, HL: the rows
	pop hl
	ld a,(sp_dir)			; the next row: INC HL or DEC HL (patched)
	or a
	ld a,$23
	jr z,1F
	ld a,$2B
1:	ld (.n1),a
	ld (.n2),a
	ld (.n4),a
	ld a,(sp_mask)
	ld c,a
	ld a,(sp_w)
	dec a
	jr z,.one
	dec a
	jr z,.two
.four	ld a,(hl)			; quadrupled
	and c
.n4	inc hl
	push hl
	ld l,a
	ld h,high ov_exp4
	rept 3
	ld a,(hl)
	ld (de),a
	inc de
	inc h
	endr
	ld a,(hl)
	ld (de),a
	inc de
	pop hl
	djnz .four
	ld (spr_ptr),de
	ret
.two	ld a,(hl)			; doubled
	and c
.n2	inc hl
	push hl
	ld l,a
	ld h,high ov_exp2
	ld a,(hl)
	ld (de),a
	inc de
	inc h
	ld a,(hl)
	ld (de),a
	inc de
	pop hl
	djnz .two
	ld (spr_ptr),de
	ret
.one	ld a,(hl)			; single
	and c
	ld (de),a
	inc de
.n1	inc hl
	djnz .one
	ld (spr_ptr),de
	ret
.full	pop hl
	ret

