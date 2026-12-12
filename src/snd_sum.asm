; (pokey_ring.asm's and the Next's sound_frame.asm's)
; The running sum over DE samples (1-1023) from HL, from C: each page's stretch 8 a round,
; the first round the rest
snd_sum:
	ld a,l				; B: to the page's end, or the rest (0: 256)
	neg
	ld b,a
	ld a,d
	or a
	jr nz,.b
	ld a,b
	or a
	jr z,.rest
	ld a,e
	cp b
	jr nc,.b
.rest	ld b,e
.b	ld a,b				; DE -= B
	or a
	jr nz,.sub
	dec d
	jr .seg
.sub	ld a,e
	sub b
	ld e,a
	jr nc,.seg
	dec d
.seg	ld a,b				; into the 8 (3 bytes each)
	and 7
	neg
	and 7
	push bc
	ld b,a
	add a,a
	add a,b
	pop bc
	add a,low .add
	ld (.jp + 1),a
	ld a,high .add
	adc a,0
	ld (.jp + 2),a
	ld a,b				; (B + 7) / 8 rounds
	add a,7
	rra
	rrca
	rrca
	and $3F
	jr nz,.rounds
	ld a,32
.rounds	ld b,a
	ld a,c
.jp	jp .add
.add	rept 8
	add a,(hl)
	ld (hl),a
	inc l
	endr
	djnz .add
	ld c,a
	ld a,l				; past the page: the next one in the ring
	or a
	jr nz,.left
	inc h
	ld a,h
	and 3
	or high SND_RING
	ld h,a
.left	ld a,d
	or e
	jr nz,snd_sum
	ret
