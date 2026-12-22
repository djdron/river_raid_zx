; The pure tones on one AY (the Pentagon's sound; TS-Conf's at 3.5 MHz on the Covox, its first
; chip, in module pn: tsconf/river_raid.asm), after ay_tones.asm (its macros, ay_vol): POKEY's
; channel 1 (the start beep, the events, the low-fuel beep, the engine) on A, 3 (firing, a bonus
; life) on C, 2 (the helicopter's missile; its explosions are noise) and 4 (the tank's shell)
; on B, 2 before 4 (AY_FRAME's KEEP: 2 not a tone leaves 4 there); then POKEY's noises
; (sound_ay_noise.asm's ay_noise), then out (ay_out: those registers not as on the chip
; already). The includer's: ay_regs (AYR), ay_shown (AYR, in a page), ay_mask, ay_ftab, ay_fpal,
; ay_fntsc; the chip selected, its noise's period 31.

; ay_regs, in ay_out's order: 0-10 (6 not put out: 31 always)
AYR		equ 11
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
AY_B1		equ 0
AY_B2		equ 1
AY_B3		equ 2
AY_B4		equ 1

	AY_FRAME 1

ay_done:	jp ay_noise		; (sound_ay_noise.asm: where the port has room)

; ay_out's register r from (HL) if not (DE) (BC $FFFD on entry and after)
	macro AY_PUT r
	ld a,(de)
	cp (hl)
	ld a,r
	call nz,ay_put
	inc hl
	inc e
	endm
; ay_regs to the chip: those not as there already (ay_shown). The 48K's: ay_out (the game's
; frame's, after its sums) none, its INT's ay_send them (the frame before's, each INT)
	ifdef PN_48K
ay_out:	ret
	endif
ay_send:
	ifndef PN_48K
ay_out:
	endif
	ld bc,$FFFD
	ld hl,ay_regs
	ld de,ay_shown
	AY_PUT 0
	AY_PUT 1
	AY_PUT 2
	AY_PUT 3
	AY_PUT 4
	AY_PUT 5
	inc hl				; (6, the noise's period: 31 always)
	inc e
	AY_PUT 7
	AY_PUT 8
	AY_PUT 9
	AY_PUT 10
	ret
	assert high ay_shown == high (ay_shown + AYR - 1)
ay_put:	out (c),a
	ld b,$BF
	ld a,(hl)
	ld (de),a
	out (c),a
	ld b,$FF
	ret

; All of ay_regs to the chip (none as shown: then ay_out puts each out)
ay_resend:
	ld hl,ay_regs
	ld de,ay_shown
	ld b,AYR
1:	ld a,(hl)
	cpl
	ld (de),a
	inc hl
	inc de
	djnz 1B
	jp ay_send
