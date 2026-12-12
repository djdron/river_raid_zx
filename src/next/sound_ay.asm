; The sound's pure tones on the AYs: the setting up here (page 7, after panel_init); what runs
; every frame in sound_ay_run.asm (page 13) and ay_tones.asm (shared with TS-Conf), which say
; how.

; the AY's ports: TurboSound on (NR $08 bit 1), the chips mono (NR $09 bits 7-5); the tones'
; table, all quiet
ay_init:
	ld bc,$243B
	ld a,$08
	out (c),a
	inc b
	in a,(c)
	or $02
	out (c),a
	dec b
	ld a,$09
	out (c),a
	inc b
	in a,(c)
	or $E0				; (all three)
	out (c),a
	xor a
	ld (ay_mask),a
	ld (snd_idle),a
	call ay_tables
	jp ay_quiet

POLY17		equ 0			; (pages 14, 15 at $0000)
	include "pokey_make.asm"	; (poly_make, tables_make, snd_tables_init)

; sound_init's part in this page (nothing at $6000-$7FFF touched): the AY, POKEY's tables
; into page 1, the steps' tables, the DMA set up (sound_init starts it)
sound_init7:
	call ay_init
	call tables_make
	ld hl,dma_program
	ld bc,(dma_program_end - dma_program) << 8 | $6B
	otir
	ret


dma_program:
	db $83, $C3			; disable, reset
	db $7D				; WR0: A -> B; A's address and the length follow
	dw SND_RING, 1024
	db $54, $02			; WR1: A memory, incrementing, 2 cycles
	db $68, $22, SND_PRESCALER	; WR2: B i/o, fixed, 2 cycles, the prescaler
	db $CD				; WR4: burst; B's address follows
	dw DAC_PORT
	db $A2				; WR5: again from the start at the end
	db $CF				; load
	db $BB, $18			; read mask: A's address
dma_program_end:			; (enabled by sound_init, the ring mapped again)
