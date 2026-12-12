; The page-sized tables all the ports have, each group declared where the port's memory has
; room for it (each starts on a page: align 256 before it)

; dh_obj's: a byte's dots doubled (2 pages), and quadrupled (4) (the Next's and TS-Conf's; the
; Pentagon's ov_exp4 in the Atari's RAM)
	macro OV_TABLES
ov_exp2:	ds 2 * 256
ov_exp4:	ds 4 * 256
	endm

; Per span record (line), the water's gaps between its runs of edge pixels: from the 1st's end
; to the 2nd's start, from the 3rd's end to the 4th's ($FF: none, see spans.asm)
	macro EG_TABLES
eg_e1:		ds 256
eg_s2:		ds 256
eg_e3:		ds 256
eg_s4:		ds 256
	endm

; Per span record (line), its two widest gaps between runs of bank pixels (dh_pf; spans.asm)
	macro BG_TABLES
bg_e1:		ds 256
bg_s2:		ds 256
bg_e3:		ds 256
bg_s4:		ds 256
	endm

; A player's byte: its first dot (bit 7 dot 0; panel_init), its last dot + 1; the same doubled
; (a size 1 sprite's: dh_pf)
	macro EDGE_TABLES
edge_lo:	ds 256
edge_hi:	ds 256
edge2_lo:	ds 256
edge2_hi:	ds 256
	endm

; The samples' makers' (the Next's, TS-Conf's Covox: pokey_make.asm's tables_make): POKEY's
; 5-bit counter at the ticks, its 4-bit one at +$40, a bit's mask at +$80, the volume x 0-3 at
; +$90 (pk_channel); (AUDF + 1) mod 15, mod 31
	macro SND_TABLES
snd_tables:	ds 256
snd_mod15:	ds 256
snd_mod31:	ds 256
	endm
