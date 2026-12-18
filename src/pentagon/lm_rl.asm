; (render.asm's line builder, its part; PN_RING_8000: bank 4's, river_raid.asm's lm_image)
rl_make:
	ifndef PN_RING_8000
	RL_N
	assert bg_s4 == eg_e1 + 7 * 256
	else
	ld a,(span_top)			; (render_line's RL_N: L)
	ld l,a
	endif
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

