; The river part of the display (display_simple.asm): river_raid/port/src/display.cpp,
; Game::displaySimple. (The cycle model of the original's display list interrupt, the
; C++ port's Beam, is gone: the C++ port is the reference the checks compare with.)

RIVER_FIRST	equ 28		; the river's first scanline

	include "display_simple.asm"
