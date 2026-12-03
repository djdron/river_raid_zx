; The pure tones on the AYs, every frame (sound_ay.asm sets them up; ay_tones.asm, shared with
; TS-Conf, works them out). In this page, not page 7 with the rest: calling them there would
; map page 7 at $6000-$7FFF, where the DAC's ring is (page 12), and the DMA, which reads
; through the same mapping, would send page 7's bytes meanwhile: a sample or two a frame at
; 0, heard as crackle.
; POKEY's channel 1 the second AY's A, 2 the third's A, 3 the first's B, 4 the first's C. The
; AYs play what the registers were 2 frames ago (ay_q): the DAC's samples are about that far
; ahead. Only the registers of the four channels (their periods and volumes, the mixers: 15 of
; the 33); the others stay as ay_off left them.

AY_LAST		equ $FD			; the chips: $FF, $FE, $FD

; ay_regs, in ay_out's order: the first chip's ($FF) 2-5, 7, 9, 10, the second's ($FE) 0, 1,
; 7, 8, the third's ($FD) 0, 1, 7, 8
AYR		equ 15
AY_P3		equ ay_regs + 0		; 3: the first chip's B
AY_P4		equ ay_regs + 2		; 4: its C
AY_X3		equ ay_regs + 4
AY_X4		equ ay_regs + 4
AY_V3		equ ay_regs + 5
AY_V4		equ ay_regs + 6
AY_P1		equ ay_regs + 7		; 1: the second chip's A
AY_X1		equ ay_regs + 9
AY_V1		equ ay_regs + 10
AY_P2		equ ay_regs + 11	; 2: the third chip's A
AY_X2		equ ay_regs + 13
AY_V2		equ ay_regs + 14
AY_B1		equ 0
AY_B2		equ 0
AY_B3		equ 1
AY_B4		equ 2

	macro AY_MIXERS
	ld a,$3F
	ld (ay_regs + 4),a
	ld (ay_regs + 9),a
	ld (ay_regs + 13),a
	endm

	include "ay_tones.asm"

; this frame's into ay_q, then out those of 2 frames ago
ay_done:
	ld a,(ay_qi)
	call ay_rec
	ex de,hl
	ld hl,ay_regs
	ld bc,AYR
	ldir
	ld a,(ay_qi)			; out: 2 frames ago, written over next frame
	inc a
	cp 3
	jr c,.qi
	xor a
.qi	ld (ay_qi),a
	call ay_rec
	jp ay_out

; HL = ay_q's frame A
ay_rec:	ld e,a
	ld d,AYR
	mul d,e
	ld hl,ay_q
	add hl,de
	ret

; the AYs' registers from HL (the first left selected)
ay_out:	ld bc,$FFFD
	ld a,$FF			; the first chip
	out (c),a
	AY_OUT 2
	AY_OUT 3
	AY_OUT 4
	AY_OUT 5
	AY_OUT 7
	AY_OUT 9
	AY_OUT 10
	ld a,$FE			; the second
	out (c),a
	AY_OUT 0
	AY_OUT 1
	AY_OUT 7
	AY_OUT 8
	ld a,$FD			; the third
	out (c),a
	AY_OUT 0
	AY_OUT 1
	AY_OUT 7
	AY_OUT 8
	ld a,$FF
	out (c),a
	ret

; quiet now (the sound off), and the 2 frames to come
ay_quiet:
	ld hl,ay_regs
	ld de,ay_regs + 1
	ld bc,AYR - 1
	ld (hl),0
	ldir
	AY_MIXERS
	ld hl,ay_regs
	ld de,ay_q
	ld bc,AYR
	ldir
	ld hl,ay_q
	ld de,ay_q + AYR
	ld bc,2 * AYR
	ldir
	jp ay_off

ay_fpal:	ds 256			; N's fraction by AUDF (ay_tables)
ay_fntsc:	ds 256
