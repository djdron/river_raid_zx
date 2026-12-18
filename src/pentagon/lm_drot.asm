; (render.asm's line builder, its part; PN_RING_8000: bank 4's, river_raid.asm's lm_image)
; The patterns by a line's place (its last 2 bits: 12 bytes each): the bank, the edge, the
; water (no dots: the fuel depots' letters clear over it), each turned left as a decoration's
; 6 dots from dot 6 c go right (c's last 2 bits: 0, 6, 4, 2 dots): rl_bank, rl_edge, rl_water
; the first of each
	align 64
drot:	db $FF, $FF, $FF, $FF, $AA, $AA, $AA, $AA, $00, $00, $00, $00
	db $DD, $77, $DD, $77, $55, $55, $55, $55, $00, $00, $00, $00
	db $FF, $FF, $FF, $FF, $AA, $AA, $AA, $AA, $00, $00, $00, $00
	db $77, $DD, $77, $DD, $55, $55, $55, $55, $00, $00, $00, $00

