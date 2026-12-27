; The build's modules (Makefile: BUILD=128, the default, or BUILD=turbo: -DBUILD_TURBO). Each
; port of the Spectrum's own screen takes the pieces that fit its machines:
;   PN_ONE_SCREEN   one screen (A), the picture drawn behind the beam (3.5 MHz: the 128K's,
;                   the Pentagon 128's, later the 48K's)
;   PN_TWO_SCREENS  two screens (A, B: bank 7), the picture into the one not shown, shown from
;                   the next INT (7/14 MHz: any turbo machine with 128K or more)
;   PN_RING_C000    the river lines' code in a ring in bank 6 at $C000 (render.asm)
;   PN_RING_8000    the ring in bank 2 at $8000, seen while screen B is at $C000
;   PN_SPR_MOVED    the sprites' pictures made moved at the start (banks 7, 3, 4: spr_draw.asm)
;   PN_SPR_PLAIN    the sprites' pictures as they are, moved while drawn (bank 7, by screen B)
;   PN_DECO_MOVED   the decorations made moved, their patterns baked (bank 1: render_init.asm)
;   PN_DECO_PLAIN   the decorations as they are
;   PN_COLOUR       the river's colours by the attributes (colour.asm, colour_a.asm)
;   PN_NO_AY        no sound (no AY code)

	ifdef BUILD_48K			; (the 48K: banks 5, 2, 0 for good, no paging: PN_48K)
	define PN_48K
;	define PN_NO_AY			; (no sound for now: its room the lines' ring's)
	define PN_ONE_SCREEN
	define PN_SPR_PLAIN
	define PN_DECO_PLAIN
	define PN_COLOUR
	else
	ifdef BUILD_TURBO
	define PN_TWO_SCREENS
	define PN_RING_8000
	define PN_SPR_PLAIN
	define PN_DECO_MOVED
	define PN_COLOUR
	else
	define PN_ONE_SCREEN
	define PN_RING_C000
	define PN_SPR_MOVED
	define PN_DECO_MOVED
	define PN_COLOUR
	endif
	endif
	ifndef PN_48K			; (the 128K: a character's glyph by its colour blinking in
	ifndef PN_RING_8000		; pn_char, bank 0's; pn_reblink in the late code: page
	define PN_GLYPH_BANK0		; $8000 full; the others' in char_put, panel_put.asm)
	endif
	endif
