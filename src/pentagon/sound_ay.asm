; The pure tones on the Spectrum's AY (one chip: three channels; ay_tones.asm, shared with the
; Next and TS-Conf): POKEY's channel 1 (the start beep, the events, the low-fuel beep, the
; engine) on A, 3 (firing, a bonus life) on C, 2 (the helicopter's missile; its explosions are
; noise) and 4 (the tank's shell) on B, 2 before 4 (AY_KEEP: 2 not a tone leaves 4 there).
; ay_frame after each of the game's frames (its VBI's sound driver), out at once (ay_out).
; Noise and the other sounds left out.

AY_LAST		equ $FF			; the chip: $FF (ay_off)
AY_KEEP		equ 2			; (ay_tones.asm: POKEY's channel 2 (1) not a tone: B kept)

; ay_regs, in ay_out's order: 0-12 (the envelope's shape apart: ay_shape)
AYR		equ 13
AY_P1		equ ay_regs + 0		; 1: A
AY_P2		equ ay_regs + 2		; 2: B
AY_P3		equ ay_regs + 4		; 3: C
AY_P4		equ ay_regs + 2		; 4: B
AY_N		equ ay_regs + 6		; the noise's period
AY_X1		equ ay_regs + 7
AY_X2		equ ay_regs + 7
AY_X3		equ ay_regs + 7
AY_X4		equ ay_regs + 7
AY_V1		equ ay_regs + 8
AY_V2		equ ay_regs + 9
AY_V3		equ ay_regs + 10
AY_V4		equ ay_regs + 9
AY_E		equ ay_regs + 11	; the envelope's period (2)
AY_B1		equ 0
AY_B2		equ 1
AY_B3		equ 2
AY_B4		equ 1

	macro AY_MIXERS
	ld a,$3F
	ld (AY_X1),a
	endm

	if high $ != high ($ + 15)		; (ay_tones.asm's ay_vol first: in one page)
	align 16
	endif
	include "ay_tones.asm"

ay_done:	jp ay_noise		; (sound_ay_noise.asm: with spr_draw, bank 0 full)

; ay_out's register r from (HL) if not (DE) (BC $FFFD on entry and after)
	macro AY_PUT r
	ld a,(de)
	cp (hl)
	ld a,r
	call nz,ay_put
	inc hl
	inc e
	endm
; ay_regs to the chip: those not as there already (ay_shown)
ay_out:	ld bc,$FFFD
	ld hl,ay_regs
	ld de,ay_shown
	AY_PUT 0
	AY_PUT 1
	AY_PUT 2
	AY_PUT 3
	AY_PUT 4
	AY_PUT 5
	inc hl				; (6, the noise's period: 31 always, at_install's)
	inc e
	AY_PUT 7
	AY_PUT 8
	AY_PUT 9
	AY_PUT 10
	ld a,(ay_shape)			; the envelope started again ($FF: not): its period, its shape
	inc a
	ret z
	ld hl,AY_E
	ld a,11
	call ay_put
	inc hl
	ld a,12
	call ay_put
	ld hl,ay_shape
	ld a,13
	call ay_put
	ld (hl),b			; ($FF)
	ret
	assert high ay_shown == high (ay_shown + AYR - 1)
ay_put:	out (c),a
	ld b,$BF
	ld a,(hl)
	ld (de),a
	out (c),a
	ld b,$FF
	ret


