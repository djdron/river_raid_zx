; The checks' interface the three ports share: what pncheck, nxcheck and tscheck set before
; the start and read (by these names), and the ghost
rnd_init:
	db $01,$00,$00			; POKEY's counter at the first read (the checks set it)
in_stick:	db $0F,$0F		; the controls of the frame (the checks set them)
in_trig:	db 0
in_console:	db 0
in_key:		db 0
tv_init:	db 1			; 1 PAL (50 Hz), 0 NTSC (the Next's: CAPS + 1 changes it)
rnd_feed_on:	db 0			; test builds: RANDOM as the checks give it (random_read)
rnd_feed:	db 0
rnd_feed_reads:	db 0
	ifdef TEST
start_bridges_hi: db 0			; the starting bridge's hundreds and thousands, BCD (the
					; checks patch the ROM's starts and this)
test_ghost_on:	db 0
test_ghost:				; (the checks' ghost: after the display, the plane cannot
					; crash and never runs out of fuel, as the C++ port's)
	ld a,(test_ghost_on)
	or a
	ret z
	ld a,$FF
	ld (HIT_PLANE_BANK),a
	ld (HIT_PLANE_OBJECT),a
	ld (HIT_PLANE_SHELL),a
	ld (HIT_MISSILE_PLANE),a
	ld (FUEL),a
	ld a,(PLANE_X)			; and over the playfield (X 33-215: the display sees its box
					; inside clocks 32-223; the C++ port's ghost)
	cp 33
	jr nc,1F
	ld a,33
1:	cp 216
	jr c,1F
	ld a,215
1:	ld (PLANE_X),a
	ret
	endif
