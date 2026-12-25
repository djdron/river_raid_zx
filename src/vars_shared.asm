; The variables of the shared code (src/*.asm) the three ports declare the same way: each
; port puts them where no bank or page switching hides them (the Pentagon: the Atari's RAM's
; page 4, which the game never uses; vs_start to vs_end, cleared at the start)
vs_start:
po_slot:	ds 1
po_type:	ds 1
po_x:		ds 1
po_facing:	ds 1
po_place:	ds 1
pt_width:	ds 1
road_row:	ds 1			; the bridge's road row on the newest line (river_gen's)
rnd_state:	ds 3
colour_bank:	ds 1			; the playfield's colours for the next frame (the VBI)
colour_edge:	ds 1
colour_water:	ds 1
show_bank:	ds 1			; as this frame shows it (0: the colours off)
pf_dirty_n:	ds 1			; the panel's positions changed (panel_put; 60: all)
pf_dirty:	ds 60			; which
logo_shown:	ds 1			; the logo's position this frame (before the VBI moves it)
game_over_text:	ds 1			; A3B4: "Game over" scrolls past
busy:		ds 1			; frames of sub $B0F1 still to come
resume:		ds 1			; what the main loop does after them
l2_clear:	ds 1			; frames of the reset's black picture still to come
l2_wait:	ds 1			; the reset's first frame: the black waits a frame
rs_full:	ds 1
tv_pal:		ds 1			; 1 PAL
rnd_cols:	ds 2			; random_step's map for the standard
vbi_before:	ds 1			; PAL: the VBI sees the state before sub $B21A (vbi)
vbi_saved:	ds 3
logo_y:		ds 1
pb_leading:	ds 1
pb_cache:	ds 16			; print_bcd: per place, the digits' base and BCD bytes printed
sl_last:	ds 1			; show_lives: the symbols printed
fp_exploding:	ds 1
shell_colour:	ds 1
ms_right:	ds 1
tm_show:	ds 1			; T: the frame's work shown on the border
tm_keys:	ds 1			; T last frame
spd_keys:	ds 1			; CAPS + 3 last frame (no use here)
span_top:	ds 1			; the river's top line in the ring of the lines' numbers (spans.asm)
ds_counter:	ds 1
ds_slip:	ds 1
ds_cut:		ds 1			; display: the object cut at the river's end (its rows seen past X's wrap; 0 none)
ds_rows:	ds 1
deco_new:	ds 1			; a decoration begun (river_gen's; none drawn here)
ds_flags:	ds 1
ds_l1:		ds 1
ds_l2:		ds 1			; display: past the object's last line (dh_obj; 255 past the end)
ds_rowp:	ds 2
hit_size:	ds 1			; hit_setup (display_hits.asm): A's size; the window
pm_empty:	ds 1			; a reset cleared player-missile memory, no prepare since
dh_desc:	ds 5 * DH_SIZE		; the sprites
dh_pfr:		ds 1			; dh_lists: the plane's frame its rows are from,
dh_pok:		ds 1			; they are (none: since a reset cleared them, the start)
tk_cache:	ds 6			; dh_pf's: the tank's lines' banks' gaps (TKC_*)
tk_result:	ds 12			; dh_sprites': the tank's touch of the edge kept (TKR_*)
vs_end:
	assert ds_l2 == ds_l1 + 1 && high tk_result == high (tk_result + 8)
