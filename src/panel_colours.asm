; (panel.asm's: included where each port's panel code is, the Pentagon's panel_pn.asm)
; The panel's colours this frame (DLI B67F-B6AA; the C++ port's panelColours): E the player's
; colour (0: PF0; 1: PF1, player 2 once a plane of the game has been lost, B68E-B696: PF2 $8E
; then); D the colour blinking: E while the plane waits or the river refills ($76 $01-$7F,
; not in the attract mode) in the frames whose bits 5-4 of $18 are 0 (the panel's grey $06:
; its characters not seen), else $FF; A, C lost
panel_colours:
	ld a,(RESPAWNED)
	or a
	jr z,1F
	ld a,(PLAYER)			; (0, 1)
1:	ld e,a
	ld d,$FF
	ld a,(PLANE_STATE)
	or a
	ret z
	ld c,a
	ld a,(ATTRACT_FLAGS)
	or c
	rla
	ret c
	ld a,(FRAME_COUNT)
	and $30
	ret nz
	ld d,e
	ret
