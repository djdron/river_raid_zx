; The Pentagon's sound: the pure tones and POKEY's noises on its one AY (ay_one.asm, shared
; with TS-Conf's at 3.5 MHz; its ay_noise, sound_ay_noise.asm: with spr_draw, bank 0 full).
; ay_frame after each of the game's frames (its VBI's sound driver), out at once (ay_out).

AY_LAST		equ $FF			; the chip: $FF (ay_off)

	if high $ != high ($ + 15)		; (ay_tones.asm's ay_vol first: in one page)
	align 16
	endif
	include "ay_tones.asm"
	include "ay_one.asm"
