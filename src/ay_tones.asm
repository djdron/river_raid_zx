; POKEY's pure tones on the AYs, shared by the ports: a channel playing one (AUDC bits 7-4
; 1010 or 1110: a square wave, not volume only) goes to an AY channel of its own (the
; Pentagon's one chip: 2 and 4 share one, AY_KEEP). The port says which
; (next/sound_ay_run.asm, tsconf/sound_ay.asm, ay_one.asm: the Pentagon's): for POKEY channel n
; (1-4) the addresses of its AY channel's period (AY_Pn, 2 bytes), volume (AY_Vn) and mixer
; (AY_Xn, its tone bit AY_Bn) among its ay_regs (AYR bytes: only the registers the four
; channels use, in ay_out's order), then its ay_frame (AY_FRAME), and what follows
; (ay_done: both put them out at once, right after apply); ay_mask (bit
; n - 1: channel n is the AY's, the DAC leaves it out) and ay_ftab are its variables.
;
; The same square wave: a tone of AUDF + 1 ticks a half period (POKEY's 64 kHz clock: the
; Atari's / 28) is an AY period of 1.75 MHz / 16 = 109 375 Hz: N = (AUDF + 1) x 3.454 (PAL)
; or 3.422 (NTSC). The volume: POKEY's is linear, the AY's logarithmic (the Next's YM table):
; ay_vol takes the AY's nearest to it (a POKEY volume v is 32 v at the Next's DAC's scale, an
; AY volume V the table's 2V + 1; from v = 8, the game's usual, the AY's top).

	if high $ != high ($ + 15)	; (in one page)
	ds 256 - low $
	endif
ay_vol:	db 0, 8, 10, 12, 13, 13, 14, 14, 15, 15, 15, 15, 15, 15, 15, 15
	assert high ay_vol == high (ay_vol + 15)

; N's fraction by AUDF (the port's ay_fpal, ay_fntsc: 256 bytes each, made at the start by
; ay_tables): round(a x f / 256), a = AUDF + 1, f 116 (PAL) or 108 (NTSC); N = 3 a + it (884
; PAL, 876 NTSC for 256)
ay_tables:
	ld hl,ay_fpal
	ld c,116
	call .one
	ld hl,ay_fntsc
	ld c,108
.one	ld de,128			; DE: 128 + a x f
	ld b,0
.t	ld a,e				; (B: 256 of them)
	add a,c
	ld e,a
	adc a,d
	sub e
	ld d,a
	ld (hl),d
	inc hl
	djnz .t
	ret

; One POKEY channel (p_ch: 0-3) to its AY channel: a pure tone with a volume its period at
; p_reg, its volume at p_vol, the mixer's tone bit p_bit at p_mix cleared; else volume 0 (p_keep
; 1: else as it was, another channel's)
	macro AY_CH p_ch, p_reg, p_vol, p_mix, p_bit, p_keep
	ld a,(pokey_audc + p_ch)
	ld c,a
	and $B0				; (1010 or 1110)
	cp $A0
	jr nz,.q
	ld hl,ay_mask			; the AY's, not the DAC's
	set p_ch,(hl)
	ld a,c
	and $0F
	jr z,.q
	ld hl,ay_vol
	add a,l
	ld l,a
	ld a,(hl)
	ld (p_vol),a
	ld hl,(ay_ftab)			; DE: N's fraction
	ld a,(pokey_audf + p_ch)
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld e,(hl)
	ld d,0
	ld a,(pokey_audf + p_ch)	; N = 3 (AUDF + 1) + it
	ld l,a
	ld h,d
	inc hl
	ld b,h
	ld c,l
	add hl,hl
	add hl,bc
	add hl,de
	ld (p_reg),hl
	ld hl,p_mix
	res p_bit,(hl)
	jr .n
.q
	if p_keep == 0
	xor a
	ld (p_vol),a
	endif
.n
	endm

; ay_frame (each port's AY_FRAME, after its AY_* equs): this frame's registers (after the VBI's
; sound driver), then the port's ay_done. KEEP 1: one chip, POKEY's 2 and 4 on one AY channel,
; 2 first (4's kept when 2 is not a tone); the mixers $3F (no tone, no noise: bits cleared
; below), each of AY_X1-4 once
	macro AY_FRAME KEEP
ay_frame:
	ld hl,ay_fpal
	ld a,(tv_pal)
	or a
	jr nz,.tv
	ld hl,ay_fntsc
.tv	ld (ay_ftab),hl
	xor a
	ld (ay_mask),a
	ld a,$3F
	ld (AY_X1),a
	if AY_X2 != AY_X1
	ld (AY_X2),a
	endif
	if AY_X3 != AY_X1 && AY_X3 != AY_X2
	ld (AY_X3),a
	endif
	if AY_X4 != AY_X1 && AY_X4 != AY_X2 && AY_X4 != AY_X3
	ld (AY_X4),a
	endif
ay_c1:
	AY_CH 0, AY_P1, AY_V1, AY_X1, AY_B1, 0
	if KEEP
ay_c4:
	AY_CH 3, AY_P4, AY_V4, AY_X4, AY_B4, 0
ay_c3:
	AY_CH 2, AY_P3, AY_V3, AY_X3, AY_B3, 0
ay_c2:
	AY_CH 1, AY_P2, AY_V2, AY_X2, AY_B2, 1
	else
ay_c2:
	AY_CH 1, AY_P2, AY_V2, AY_X2, AY_B2, 0
ay_c3:
	AY_CH 2, AY_P3, AY_V3, AY_X3, AY_B3, 0
ay_c4:
	AY_CH 3, AY_P4, AY_V4, AY_X4, AY_B4, 0
	endif
	jp ay_done
	endm

; ay_out's register r from (HL) to the chip selected (BC $FFFD on entry and after)
	macro AY_OUT r
	ld a,r
	out (c),a
	ld b,$BF
	ld a,(hl)
	out (c),a
	inc hl
	ld b,$FF
	endm

; All the AYs (TurboSound: $FF, $FE and on to AY_LAST select them) quiet: the mixers neither
; tone nor noise, the volumes 0; the first left selected
ay_off:
	ld e,$FF
.chip	ld bc,$FFFD
	out (c),e
	ld hl,.regs
.r	ld a,(hl)
	inc a
	jr z,.n				; ($FF: the end)
	dec a
	ld b,$FF
	out (c),a			; the register
	inc hl
	ld a,(hl)
	inc hl
	ld b,$BF
	out (c),a			; its value
	jr .r
.n	dec e
	ld a,e
	cp AY_LAST - 1
	jr nz,.chip
	ld b,$FF
	ld a,b
	out (c),a
	ret
.regs	db 7, $3F, 8, 0, 9, 0, 10, 0, $FF
