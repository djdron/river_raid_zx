; The pure tones on the AY (TurboSound: two chips) when the Covox plays the rest (cv_on,
; sound_covox.asm), as the Next's sound_ay_run.asm plays them beside its DAC: POKEY's
; channels when they play a pure tone (AUDC bits 7-5 101 or 111, not volume only) go to an AY
; channel each: 1 the second chip's A, 2 its B, 3 the first chip's B, 4 its C. The same square
; wave: a tone of AUDF + 1 ticks a half period (POKEY's 64 kHz clock: the Atari's / 28) is an
; AY period of 1.75 MHz / 16 = 109 375 Hz: N = (AUDF + 1) x 3.454 (PAL). The volume: POKEY's
; is linear, the AY's logarithmic: ay_vol takes the AY's nearest to it. The balance between
; them and the Covox is the board's (or the emulator's: Xpeccy+'s Covox a quarter as loud as
; it should be, its issue 24). ay_frame works the registers out (cvx_frame, after the VBI's
; sound driver), apply puts them out (ay_out): at the frame's start, as the Next's AY. Only
; the registers of the four channels used (their periods and volumes, the mixers: 14 of the
; 22); the others stay as ay_off left them.

; the registers ay_out writes, in its order: the second chip's (selected by $FE) 0-3, 7-9,
; then the first's ($FF) 2-5, 7, 9, 10
AYR		equ 14

ay_vol:	db 0, 8, 10, 12, 13, 13, 14, 14, 15, 15, 15, 15, 15, 15, 15, 15
	assert high ay_vol == high (ay_vol + 15)

; a tone's N by AUDF: 3 a + round(a x 116 / 256), a = AUDF + 1 (884 for 256)
ay_n:
.a = 1
	dup 256
	dw 3 * .a + ((.a * 116 + 128) >> 8)
.a = .a + 1
	edup

; One POKEY channel (p_ch: 0-3) to its AY channel: the period at p_reg (2 bytes), the volume
; at p_vol, the mixer's tone bit p_bit at p_mix (a pure tone: AUDC bits 7-4 1010 or 1110, volume not 0;
; else volume 0)
	macro AY_CH p_ch, p_reg, p_vol, p_mix, p_bit
	ld a,(pokey_audc + p_ch)
	ld c,a
	and $B0				; (1010 or 1110)
	cp $A0
	jr nz,.q
	ld a,c
	and $0F
	jr z,.q
	ld hl,ay_vol
	add a,l
	ld l,a
	ld a,(hl)
	ld (p_vol),a
	ld a,(pokey_audf + p_ch)
	ld l,a
	ld h,0
	add hl,hl
	ld de,ay_n
	add hl,de
	ld a,(hl)
	inc hl
	ld h,(hl)
	ld l,a
	ld (p_reg),hl
	ld hl,p_mix
	res p_bit,(hl)
	jr .n
.q	xor a
	ld (p_vol),a
.n
	endm

ay_frame:
	ld a,$3F			; the mixers: no tone, no noise (bits cleared below)
	ld (ay_regs + 4),a
	ld (ay_regs + 11),a
ay_c1:
	AY_CH 0, ay_regs + 0, ay_regs + 5, ay_regs + 4, 0	; 1: the second chip's A
ay_c2:
	AY_CH 1, ay_regs + 2, ay_regs + 6, ay_regs + 4, 1	; 2: its B
ay_c3:
	AY_CH 2, ay_regs + 7, ay_regs + 12, ay_regs + 11, 1	; 3: the first chip's B
ay_c4:
	AY_CH 3, ay_regs + 9, ay_regs + 13, ay_regs + 11, 2	; 4: its C
	ret

; ay_regs to the two chips (the first left selected)
	macro AY_OUT r
	ld a,r
	out (c),a
	ld b,$BF
	ld a,(hl)
	out (c),a
	inc hl
	ld b,$FF
	endm
ay_out:	ld bc,$FFFD
	ld hl,ay_regs
	ld a,$FE			; the second chip
	out (c),a
	AY_OUT 0
	AY_OUT 1
	AY_OUT 2
	AY_OUT 3
	AY_OUT 7
	AY_OUT 8
	AY_OUT 9
	ld a,$FF			; the first
	out (c),a
	AY_OUT 2
	AY_OUT 3
	AY_OUT 4
	AY_OUT 5
	AY_OUT 7
	AY_OUT 9
	AY_OUT 10
	ret
