; sound_ay_pn.asm's rest (in page $C000, module pn: river_raid.asm): the noises
; (pentagon/sound_ay_noise.asm's ay_noise), then out to the first AY (ay_out)

; ay_out's register r from (HL) if not (DE) (BC $FFFD on entry and after)
	macro AY_PUT r
	ld a,(de)
	cp (hl)
	ld a,r
	call nz,ay_put
	inc hl
	inc e
	endm

	include "pentagon/sound_ay_noise.asm"

; ay_regs to the first chip: those not as there already (ay_shown; all of them after
; ay_frame35's first)
ay_out:	ld bc,$FFFD
	ld a,$FF			; (the first chip)
	out (c),a
	ld hl,ay_regs
	ld de,ay_shown
	ld a,(pn_all)
	or a
	jr z,1F
	xor a
	ld (pn_all),a
	push de
	ld b,AYR
2:	ld a,(hl)
	cpl
	ld (de),a
	inc hl
	inc e
	djnz 2B
	pop de
	ld hl,ay_regs
	ld b,$FF
1:	AY_PUT 0
	AY_PUT 1
	AY_PUT 2
	AY_PUT 3
	AY_PUT 4
	AY_PUT 5
	inc hl				; (6, the noise's period: 31 always, ay_frame35's)
	inc e
	AY_PUT 7
	AY_PUT 8
	AY_PUT 9
	AY_PUT 10
	ret
ay_put:	out (c),a
	ld b,$BF
	ld a,(hl)
	ld (de),a
	out (c),a
	ld b,$FF
	ret

