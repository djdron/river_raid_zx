; The pure tones on the AYs (TurboSound: two chips) when the Covox plays the rest (cv_on,
; sound_covox.asm), as the Next plays them beside its DAC (ay_tones.asm, shared): POKEY's
; channel 1 the second chip's A, 2 its B, 3 the first chip's B, 4 its C. The balance between
; them and the Covox is the board's (or the emulator's: Xpeccy+'s Covox a quarter as loud as
; it should be, its issue 24). ay_frame works the registers out and puts them out (ay_out):
; cvx_frame, right after apply, as the frame now shown starts its samples on the Covox. Only
; the registers of the four channels (their periods and volumes, the mixers: 14 of the 22);
; the others stay as ay_off left them.

AY_LAST		equ $FE			; the chips: $FF, $FE

; ay_regs, in ay_out's order: the second chip's ($FE) 0-3, 7-9, then the first's ($FF) 2-5,
; 7, 9, 10
AYR		equ 14
AY_P1		equ ay_regs + 0		; 1: the second chip's A
AY_P2		equ ay_regs + 2		; 2: its B
AY_X1		equ ay_regs + 4
AY_X2		equ ay_regs + 4
AY_V1		equ ay_regs + 5
AY_V2		equ ay_regs + 6
AY_P3		equ ay_regs + 7		; 3: the first chip's B
AY_P4		equ ay_regs + 9		; 4: its C
AY_X3		equ ay_regs + 11
AY_X4		equ ay_regs + 11
AY_V3		equ ay_regs + 12
AY_V4		equ ay_regs + 13
AY_B1		equ 0
AY_B2		equ 1
AY_B3		equ 1
AY_B4		equ 2

	macro AY_MIXERS
	ld a,$3F
	ld (ay_regs + 4),a
	ld (ay_regs + 11),a
	endm

	include "ay_tones.asm"

ay_done	equ ay_out			; (out at once: right after apply, as the Covox's samples start)

; ay_regs to the two chips (the first left selected)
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

