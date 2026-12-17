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
;   PN_FAST         faster than 3.5 MHz on one screen: cycles of 1 (gf_pre, gf_mid), ahead of
;                   the beam on a Pentagon's frame (spr_rows.asm)
; (only the 128K build's are whole yet: the turbo build's come one by one)

	ifdef BUILD_TURBO		; (on its way: each module the 128K's till its own is done)
	define PN_ONE_SCREEN
	define PN_RING_C000
	define PN_SPR_PLAIN
	define PN_DECO_MOVED
	define PN_COLOUR
	define PN_FAST
	else
	define PN_ONE_SCREEN
	define PN_RING_C000
	define PN_SPR_MOVED
	define PN_DECO_MOVED
	define PN_COLOUR
	define PN_FAST
	endif
