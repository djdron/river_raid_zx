; A game frame's work (the Next's and TS-Conf's main_frame, then its frame_done): prepare,
; the display, the sprites, the main loop and the VBI; while sub $B0F1 clears memory (busy)
; the display and the interrupts only (the port's TM_COLOUR, TM_*: the border by the part)
game_frame:
	ld a,(busy)
	or a
	jr nz,.busy
	TM_COLOUR TM_PREPARE
	call prepare
	TM_COLOUR TM_DISPLAY
	call display
	TM_COLOUR TM_SPRITES
	call build_sprites
	TM_COLOUR TM_LOGIC
	call main_loop
	TM_COLOUR TM_VBI
	call vbi
	ret
.busy	dec a				; sub $B0F1 is clearing memory: the main loop is stuck,
	ld (busy),a			; only the interrupts run
	cp 1
	jr nz,.b
	ld (SCREEN_ON),a		; colours back on
.b	TM_COLOUR TM_DISPLAY
	call display
	TM_COLOUR TM_SPRITES
	call build_sprites
	TM_COLOUR TM_PREPARE
	call clear_layer2_page
	TM_COLOUR TM_LOGIC
	ld a,(busy)
	or a
	call z,finish_reset
	TM_COLOUR TM_VBI
	call vbi
	ret
