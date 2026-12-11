; At 3.5 MHz on the Covox (its line INT off: no samples) the Pentagon's sound on the first AY
; (pentagon/sound_ay.asm's channels, pentagon/sound_ay_noise.asm's noises: POKEY's noise
; through a low tone, the missile's buzz) instead of the pure tones alone on the two AYs
; (sound_ay.asm): cvx_frame's ay_frame35. Its labels in module pn (the shared ones, ay_vol,
; ay_ftab, ay_mask, the tables: the TS-Conf's own); the second AY quiet (ay_off, on the way
; in and out)

; cvx_frame's at 3.5 MHz: the first frame so the AYs quiet, the noise's period 31, every
; register put out
ay_frame35:
	ld a,(pn_live)
	or a
	jp nz,pn.ay_frame
	inc a
	ld (pn_live),a
	ld (pn_all),a
	call ay_off			; (the first left selected)
	ld bc,$FFFD			; the noise's period: 31 (its slowest) always
	ld a,6
	out (c),a
	ld b,$BF
	ld a,31
	out (c),a
	jp pn.ay_frame
; cvx_frame's back from 3.5 MHz: the AYs quiet again for sound_ay.asm's
ay_leave35:
	ld a,(pn_live)
	or a
	ret z
	xor a
	ld (pn_live),a
	jp ay_off

	module pn
AYR		equ 11			; (pentagon/sound_ay.asm's)
AY_P1		equ ay_regs + 0		; 1: A
AY_P2		equ ay_regs + 2		; 2: B
AY_P3		equ ay_regs + 4		; 3: C
AY_P4		equ ay_regs + 2		; 4: B
AY_X1		equ ay_regs + 7
AY_X2		equ ay_regs + 7
AY_X3		equ ay_regs + 7
AY_X4		equ ay_regs + 7
AY_V1		equ ay_regs + 8
AY_V2		equ ay_regs + 9
AY_V3		equ ay_regs + 10
AY_V4		equ ay_regs + 9
AY_B1		equ 0
AY_B2		equ 1
AY_B3		equ 2
AY_B4		equ 1

; ay_tones.asm's ay_frame with one chip's channels (its AY_KEEP: POKEY's 2 and 4 on B, 2
; first), then the noises (ay_noise), then out
ay_frame:
	ld hl,ay_fpal
	ld a,(tv_pal)
	or a
	jr nz,.tv
	ld hl,ay_fntsc
.tv	ld (ay_ftab),hl
	xor a
	ld (ay_mask),a
	ld a,$3F			; (no tone, no noise: bits cleared below)
	ld (AY_X1),a
c1:
	AY_CH 0, AY_P1, AY_V1, AY_X1, AY_B1, 0
c4:
	AY_CH 3, AY_P4, AY_V4, AY_X4, AY_B4, 0
c3:
	AY_CH 2, AY_P3, AY_V3, AY_X3, AY_B3, 0
c2:
	AY_CH 1, AY_P2, AY_V2, AY_X2, AY_B2, 1
	jp ay_noise

; (ay_noise, ay_out: sound_ay_pn_out.asm, in page $C000: no room here)

	endmodule
