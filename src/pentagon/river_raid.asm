; River Raid for the Pentagon 128. The attract mode, then the game with START, as the Next's
; and TS-Conf's games run them (game.asm, play.asm, display.asm, river_gen.asm: the same
; code): a game's frame for each frame INT (the Atari's 50 a second), two to a picture, which
; is drawn into the one screen shown (A) behind the beam (main_frame). Black and white, dithered; 240 dots wide (the Atari's 160 colour clocks 1.5 times
; as wide), in the middle of the screen; 160 rows of river, the panel's 32 under it. No
; contention on the Pentagon: any bank as fast as any other.
;
; Memory:
;   $0000-$3FFF  the Spectrum's ROM (unused once the program runs)
;   $4000-$5AFF  screen A (bank 5)
;   $5B00-$5C00  the IM 2 table (257 bytes of $5C), the INT at $5C5C; then variables and the stack
;   $6000-$7FFF  the Atari's RAM ($0000-$1FFF of it: ATARI_BASE), our tables in its holes
;   $8000-$8A2F  the program: the frame, the picture (bank 2; the start's code and tables after
;                it, free once it has run, to the cartridge's data)
;   $A000-$BFFF  the cartridge (bank 2; its data the game reads from $B48D)
;   $C000-$FFFF  the game (bank 0, load_rom too); bank 3: the river lines' code (render.asm's
;                ring: while a line's is made, while the picture is drawn); banks 7 and 6: the
;                sprites' pictures made wide and moved (render.asm)
;
; Build: make (src/pentagon/Makefile): build/river_raid.scl, a TR-DOS disk image: RIVERRAI.B
; (RUN "RIVERRAI") loads RIVERRAI.C (unpack.asm: the program and bank 0 packed) and starts it;
; the program finds the cartridge, RIVERRAI.D, on drive A or B (load_rom.asm). With -DTEST the banks for pncheck, which puts the
; cartridge at $A000 and starts the program at $8000.

	device zxspectrum128
	define PNBUILD			; (the code in src/ shared with the Next and TS-Conf)
	define ATARI_BASE $6000

	include "vars.inc"

; T: the border's colour for the part of the frame that follows, while tm_show is on (A and
; the flags spent)
TM_IDLE		equ 0			; black: the work done, waiting for the INT
TM_APPLY	equ 6			; yellow: the picture (render.asm)
TM_PREPARE	equ 7			; white: prepare
TM_DISPLAY	equ 2			; red: display (the objects' schedule, the collisions)
TM_SPRITES	equ 6
TM_LOGIC	equ 1			; blue: main_loop (the game logic)
TM_RIVER	equ 3			; magenta: push_line (a new river line, inside main_loop)
TM_VBI		equ 7			; white: vbi
TM_SOUND	equ 5			; cyan: the sound
TM_PANEL	equ 4			; green: the panel
; Bank n at $C000: $7FFD put out (the 48K ROM in, screen A shown). A, BC spent (BANK_BC: BC
; kept)
	macro BANK n
	ld a,n | ROM_48
	ld bc,P7FFD
	out (c),a
	endm
	macro B4_CALL l			; (colour.asm's, in bank 4)
	BANK B4_BANK
	call l
	BANK GAME_BANK
	endm
	macro BANK_BC n
	ld a,n | ROM_48
	push bc
	ld bc,P7FFD
	out (c),a
	pop bc
	endm

	macro TM_COLOUR c
	ld a,(tm_show)			; (off: no call, the frame's time as without it)
	or a
	jr z,.tm_off
	ld a,c
	call tm_colour			; (game.asm)
.tm_off
	endm

BORDER		equ $00FE		; (tm_colour: OUT (C) with B 0)
P7FFD		equ $7FFD
GAME_BANK	equ 0			; at $C000 while the game runs
ROM_48		equ $10			; $7FFD: the 48K ROM (TR-DOS's way in)
RIVER_LINES	equ 160
RIVER_TOP	equ 0			; the screen's row of the river's top line
L2_PAGES	equ 2			; the picture "cleared" in two frames, as TS-Conf's (black)
SCREEN_COL	equ 1			; the river's first byte in a row (240 dots: 30 bytes)
INT_TABLE	equ $5B00
INT_AT		equ $5C5C
STACK_TOP	equ $6000
ov_exp4		equ ATARI + $0600	; dh_obj's and spr_draw's: a byte's dots quadrupled (4 pages;
					; start_game, start_attract leave them; ov_exp2: render.asm)

	org $8000
entry:	jp start
	dw line_done			; for the checks: where a river line is ready,
	dw step_done			; where one of the game's frames has been worked out,
	dw pic_draw			; and where a picture is drawn
rnd_init:
	db $01,$00,$00			; POKEY's counter at the first read (the checks set it)
in_stick:	db $0F,$0F		; the controls of the frame (the checks set them)
in_trig:	db 0
in_console:	db 0
in_key:		db 0
tv_init:	db 1			; 1 PAL (50 Hz): the Pentagon's frame
rnd_feed_on:	db 0			; test builds: RANDOM as the checks give it (random_read)
rnd_feed:	db 0
rnd_feed_reads:	db 0
	ifdef TEST
start_bridges_hi: db 0			; the starting bridge's hundreds and thousands, BCD
test_ghost_on:	db 0
test_ghost:
	ld a,(test_ghost_on)
	or a
	ret z
	ld a,$FF
	ld (HIT_PLANE_BANK),a
	ld (HIT_PLANE_OBJECT),a
	ld (HIT_PLANE_SHELL),a
	ld (HIT_MISSILE_PLANE),a
	ld (FUEL),a
	ld a,(PLANE_X)			; and over the playfield (as TS-Conf's)
	cp 33
	jr nc,1F
	ld a,33
1:	cp 216
	jr c,1F
	ld a,215
1:	ld (PLANE_X),a
	ret
	endif

restart:
	ld sp,STACK_TOP
	di
	call tv_setup
	call img_clear			; every line black (no line pictured yet)
	ld hl,spr_tab			; no sprite shown (spr_players leaves the players' while
	ld de,SE_SIZE			; busy: a START in the first frame, its picture's frame busy)
	ld b,SPR_N
1:	ld (hl),$FF
	add hl,de
	djnz 1B
	ld hl,0
	ld (scroll),hl
	xor a
	ld (busy),a
	ld (resume),a
	ld (game_over_text),a
	ld (vbi_before),a
	ld (l2_clear),a
	ld (l2_wait),a
	ld (ints),a
	ld a,PIC_NEED
	ld (pic_phase),a
	xor a
	ld (gf_due),a
	ld a,$7E			; (no bridge yet: road_row past one)
	ld (road_row),a
	call start_attract		; frame 0: the attract mode starts, its first line
	ei

; A picture each 2 frames, the interrupts off but at the HALT that waits for the INT the cycle
; starts at (2 frames on; the game slower when its work takes longer): the last picture's frame's
; rest (gf_c), the next frame's display (gf_a), then that picture drawn into screen A, the one
; shown, behind the beam (from about PIC_AT ticks after the INT: tools/beam.py), the INT in
; between not taken; the frame's rest, then the next picture's frame (its sprites' entries, the
; display's top line rd_top) but its rest, the picture ready (pic_start)
; (the picture from PIC_AT: what comes before it about PIC_BASE + PIC_SPRITE ticks a sprite,
; the picture's, the sprites' count in it: a wait for the rest; tools/beam.py)
PIC_AT		equ 24000
PIC_BASE	equ 9500
PIC_SPRITE	equ 1750
PIC_BLACK	equ 2500
PIC_BLACK_PAD	equ 44000		; (render.asm: pic_draw)
main_frame:
	ei
	halt				; (irq: the interrupts off again)
.cycle	ld a,(gf_due)			; (the checks: a cycle's end)			; the last picture's frame's rest
	or a
	call nz,gf_c
	xor a
	ld (spr_on),a
	call gf_a
	ld a,(pic_phase)
	cp PIC_READY
	jp nz,1F
.wait	ld c,0				; C: the sprites on
K = 0
	dup SLOTS + 5			; (SPR_N)
	ld a,(spr_tab + K * 8)
	inc a
	jr z,$ + 3
	inc c
K = K + 1
	edup
	assert SLOTS + 5 == SPR_N && SE_SIZE == 8
	ld hl,(PIC_AT - PIC_BASE) / 26	; (26 ticks a wait: less PIC_SPRITE a sprite; an all black
	ld a,(pc_black)			; picture's rows quicker: PIC_BLACK more)
	or a
	jr z,5F
	ld hl,(PIC_AT + PIC_BLACK - PIC_BASE) / 26
5:	ld de,-PIC_SPRITE / 26
	ld a,(gf_busy)			; (a reset's frame: its display none of the sprites' work,
	or a				; the players' entries left as they were)
	jr nz,3F
	ld a,c				; (the sprites)
	or a
	jr z,3F
	ld b,a
2:	add hl,de
	jr nc,4F
	djnz 2B
3:	dec hl
	ld a,h
	or l
	jr nz,3B
4:	call pic_draw			; (render.asm)
1:	call gf_b
	call gf_c
	ld a,1
	ld (spr_on),a
	call gf_a
	call gf_b
	call pic_start			; (render.asm: PIC_READY)
	ld a,1
	ld (gf_due),a
	jp main_frame

; One of the game's frames (the Next's and TS-Conf's main_frame but their pictures)
gf_a:
	ld a,(colour_bank)		; the colours as this frame's picture shows them
	ld (show_bank),a
	ifndef TEST
	call read_input
	endif
	ld a,(busy)
	ld (gf_busy),a
	or a
	jr nz,.busy
	TM_COLOUR TM_PREPARE
	call prepare
	TM_COLOUR TM_DISPLAY
	call display
	jp display_done			; (render.asm: what the picture shows)
.busy	dec a				; sub $B0F1 is clearing memory: the main loop is stuck,
	ld (busy),a			; only the interrupts run
	cp 1
	jr nz,.b
	ld (SCREEN_ON),a		; colours back on
.b	TM_COLOUR TM_DISPLAY
	call display
	jp display_done
; (a frame's main loop, or the reset's)
gf_b:	ld a,(gf_busy)
	or a
	jr nz,.busy
	TM_COLOUR TM_LOGIC
	jp main_loop
.busy	TM_COLOUR TM_PREPARE
	call clear_layer2_page
	TM_COLOUR TM_LOGIC
	ld a,(busy)
	or a
	ret nz
	jp finish_reset
; (a frame's rest)
gf_c:	TM_COLOUR TM_VBI
	call vbi
	TM_COLOUR TM_PANEL
	call pn_frame			; (panel_pn.asm)
	TM_COLOUR TM_SOUND
	call ay_frame			; the pure tones (sound_ay.asm)
step_done:				; (the checks compare the game here)
	ret

; The frame INT: only HALT's end (main_frame), the interrupts left off
irq:
irq_copy:				; (the checks: an INT's code)
	ret
; The reset's black picture: the TS-Conf's two frames of clearing, counted down (none in the
; reset's first frame: its picture is still being shown)
clear_layer2_page:
	ld hl,l2_wait
	ld a,(hl)
	or a
	jr z,1F
	ld (hl),0
	ret
1:	ld a,(l2_clear)
	or a
	ret z
	dec a
	ld (l2_clear),a
	ret

; No decorations (yet): nothing to keep
deco_add:
deco_clear:
	ret


	include "render.asm"
; The start's end: render_late.asm's code (lt_image, in bank 4) over the start's (free once
; it has run), then the game
lt_install:
	BANK B4_BANK
	ld hl,LT_FROM
	ld de,LATE_AT
	ld bc,lt_end - lt_image
	ldir
	BANK GAME_BANK
	jp restart
resident_end:
	display "page $8000 resident end: ",$
	assert $ <= SPR_DRAW_AT	; (render.asm: spr_draw from there)
LATE_AT		equ resident_end

; The start (entry's), its code: where the lines' ring will be
start:
	ifndef TEST
	call load_rom			; (from BASIC: TR-DOS's state as RANDOMIZE USR left it)
	endif
	di
	ld hl,$5800			; all black at once: screen A's attributes black (until the
	ld de,$5801			; first picture: render.asm's pic_draw), then right after an
	ld bc,767			; INT the border black (the beam above the paper)
	ld (hl),0
	ldir
	ld a,GAME_BANK | ROM_48		; (screen A shown, the game's bank at $C000)
	ld bc,P7FFD
	ifndef TEST
	ei
	halt
	di
	endif
	out (c),a
	xor a
	out ($FE),a
	ld sp,STACK_TOP
	ld hl,INT_TABLE			; IM 2: whatever the bus has, the INT at INT_AT
	ld de,INT_TABLE + 1
	ld bc,256
	ld (hl),high INT_AT
	ldir
	ld a,$C3			; JP irq
	ld (INT_AT),a
	ld hl,irq
	ld (INT_AT + 1),hl
	ld a,high INT_TABLE
	ld i,a
	im 2
	call init_tables
	call screens_init		; screen A: its bitmap clear (its attributes black)
	call shapes_make		; the cartridge's shapes made wide (render_init.asm)
	call bd_make			; (render_init.asm: the bridge's dithered)
	B4_CALL pp_make			; pic_draw's blocks (colour.asm)
	call rl_masks
	call pn_init			; the panel's characters (panel_pn.asm)
	call pn_widen			; (render_init.asm)
	call pd_init
	call dk_gen			; the decorations made moved (render_init.asm)
	B4_CALL cq_roads
	call tk_make			; the tank's frames with a mask (render_init.asm)
	call zz_make			; (render_init.asm: the rows by turns left to right and back)
	xor a				; (the lines' colour's patterns: rl_banks)
	call rl_cache
	call ay_tables			; the AY's tones (sound_ay.asm), quiet
	call ay_off
	B4_CALL at_install		; (colour.asm: spr_draw, the river's colours)
	call ay_resend			; (all, then those changed alone: ay_one.asm)
	BANK RING_BANK
	call at_init_slots
	BANK GAME_BANK
	B4_CALL at_make_rows
	B4_CALL at_clear
	ld hl,(rnd_init)
	ld (rnd_state),hl
	ld a,(rnd_init + 2)
	ld (rnd_state + 2),a
	ld a,1				; PAL: the Pentagon's frame is 50 Hz
	ld (tv_pal),a
	xor a
	ld (tm_show),a
	ld (tm_keys),a
	ld (spd_keys),a
	ld (cm_keys),a
	inc a				; (in colour; screen A's attributes black until the first
	ld (colour_on),a		; picture)
	ld (shown_scr),a
	jp lt_install
	include "render_init.asm"
code_end:				; (unpack.asm: RIVERRAI.C from there)
	display "page $8000 end: ",$
	assert $ <= AT_END && $ <= sd_rlo	; (the cartridge from $A000; spr_draw from SPR_DRAW_AT, put
					; at the start's end; ay_fntsc, dk_tab past it)
ay_fntsc	equ AT_END		; (NTSC's, made by ay_tables but not used:
sx_dot		equ ay_fntsc		; over it sp_set's, colour.asm's at_install after ay_tables)
	assert low sx_dot == 0

; ------------------------------------------------------------------------------------------
; The game (bank 0 at $C000)
	org $C000
	include "river_gen.asm"
	include "play.asm"
	include "sound.asm"
	include "panel.asm"
random_columns:
	include "random.inc"
	include "game.asm"
	include "display.asm"
	include "spans.asm"
	include "display_hits.asm"
	include "sprites.asm"
	include "panel_pn.asm"
	include "sound_ay.asm"
	ifndef TEST
	include "load_rom.asm"		; (from BASIC: bank 0 at $C000 already)
	endif

; The standard's settings: PAL only
tv_setup:
	call hit_init			; (display_hits.asm)
	ld hl,random_columns_pal
	ld (rnd_cols),hl
	jp rnd_tables			; random_step's tables for the standard

; The tables the game's code uses (TS-Conf's init_tables)
init_tables:
	call dh_init			; (display_hits.asm)
	ld hl,ov_exp2			; dh_obj's: a byte's dots twice and 4 times as wide
.ov	ld a,l
	rrca
	rrca
	rrca
	rrca
	call .g16
	ld (hl),a			; (bits 7-4)
	inc h
	ld a,l
	call .g16
	ld (hl),a			; (bits 3-0)
	ld h,high ov_exp4
	ld b,4				; 4 times: a pair of bits a byte, from bits 7-6
	ld c,l
.ov4	ld a,c
	rlca
	rlca
	ld c,a
	and 3
	push hl
	ld e,a
	ld d,0
	ld hl,.f4
	add hl,de
	ld a,(hl)
	pop hl
	ld (hl),a
	inc h
	djnz .ov4
	ld h,high ov_exp2
	inc l
	jr nz,.ov
	ld l,0				; each byte's first and last dots (edge_lo, edge_hi; display)
.eb	ld b,l
	ld c,0				; C the dot (bit 7 first), D the first ($FF none yet), E the
	ld de,$FF00			; last + 1
.ebb	sla b
	jr nc,.ebn
	ld e,c
	inc e
	inc d
	jr z,.ebf
	dec d
	jr .ebn
.ebf	ld d,c
.ebn	inc c
	bit 3,c
	jr z,.ebb
	ld h,high edge_lo
	ld (hl),d
	inc h
	ld (hl),e
	inc l
	jr nz,.eb
	ld hl,edge_lo			; edge2_lo, edge2_hi: the same doubled (a size 1 sprite's
	ld de,edge2_lo			; dots, 2 clocks each: dh_pf)
	ld bc,2 * 256
.e2	ld a,(hl)
	add a,a
	ld (de),a
	inc hl
	inc de
	dec bc
	ld a,b
	or c
	jr nz,.e2
	ret
; A's bits 3-0 each twice (bit 3 first)
.g16	and $0F
	push hl
	ld e,a
	ld d,0
	ld hl,.t16
	add hl,de
	ld a,(hl)
	pop hl
	ret
.t16	db $00,$03,$0C,$0F,$30,$33,$3C,$3F,$C0,$C3,$CC,$CF,$F0,$F3,$FC,$FF
.f4	db $00,$0F,$F0,$FF


	display "bank 0 code end: ",$

; Tables (page-aligned) and variables
	align 256
eg_e1:		ds 256			; per span record (line), the water's gaps between its
eg_s2:		ds 256			; runs of edge pixels
eg_e3:		ds 256
eg_s4:		ds 256
eg_tables_end:
	org eg_e1			; the OS font (load_rom's, pn_init's: only at the start, before
	include "font.inc"		; the river's first line fills these) over eg_*
	assert $ <= eg_tables_end
	org eg_tables_end
bg_e1:		ds 256			; per span record (line), its two widest gaps between runs
bg_s2:		ds 256			; of bank pixels (dh_pf; spans.asm)
bg_e3:		ds 256
bg_s4:		ds 256
edge_lo:	ds 256			; a player's byte: its first dot (bit 7 dot 0),
edge_hi:	ds 256			; its last dot + 1
edge2_lo:	ds 256			; the same doubled (a size 1 sprite's: dh_pf)
edge2_hi:	ds 256
rnd_tab:	ds 256			; random_step: the columns' XORs, 4 bits at a time
pd_black:	ds 256			; a decoration's byte: its black dots, the bank's, the
pd_bank:	ds 256			; edge's (panel_pn.asm)
pd_edge:	ds 256
rnd_col16:	ds 3			; random_step's bit 16's column
po_slot:	ds 1
po_type:	ds 1
po_x:		ds 1
po_facing:	ds 1
po_place:	ds 1
pt_width:	ds 1
road_row:	ds 1			; the bridge's road row on the newest line (river_gen's)
scroll:		ds 2			; (push_line's: the lines' ring, unused here)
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
colour_on:	ds 1			; C: the river in colour (render.asm: pic_start)
cm_keys:	ds 1			; C last frame
span_top:	ds 1			; the river's top line in the ring of the lines' numbers (spans.asm)
DS_EVENTS	equ 32
ds_counter:	ds 1
ds_current:	ds 1
ds_slip:	ds 1
ds_cut:		ds 1			; display: the object cut at the river's end (its rows seen past X's wrap; 0 none)
ds_rows:	ds 1
deco_new:	ds 1			; a decoration begun (river_gen's; none drawn here)
DS_BANKS	equ 48
ds_flags:	ds 1
ds_l1:		ds 1
ds_l2:		ds 1			; display: past the object's last line (dh_obj; 255 past the end)
ds_lmin:	ds 1			; display: dh_obj's sprites' least first line
ds_rowp:	ds 2
hit_size:	ds 1			; hit_setup (display_hits.asm): A's size; the window
pm_empty:	ds 1			; a reset cleared player-missile memory, no prepare since
dh_desc:	ds 5 * DH_SIZE		; the sprites
tk_cache:	ds 6			; dh_pf's: the tank's lines' banks' gaps (TKC_*)
tk_result:	ds 12			; dh_sprites': the tank's touch of the edge kept (TKR_*)
pn_needle:	ds 1			; the needle's clock drawn ($FF: none)
pn_rest:	ds 1			; all the panel's characters to draw: the next (60: none)
pn_font:	ds 512			; the panel's characters (64 x 8)
gf_due:		ds 1			; a picture's frame's rest still to come (main_frame)
gf_busy:	ds 1			; the frame's reset's (gf_a, gf_b)
spr_on:		ds 1			; the sprites' entries set (the picture's frame: sprites.asm)
pokey_audf:	ds 4			; what the sound driver wrote: AUDF1-4,
pokey_audc:	ds 4			; AUDC1-4
	display "bank 0 end: ",$
	assert $ <= $10000

; ------------------------------------------------------------------------------------------
; rl_run's masks (render.asm; made by render_init.asm's rl_masks) after the INT's table, in
; rl_buf's page
	org $5C01
rl_mask2:	ds 64			; the dots c to l of a byte (8 c + l)
	org $5C48
rl_mask:	ds 8			; a byte's dots from dot n on
	assert $ <= INT_AT && high rl_mask2 == high rl_buf && high rl_mask == high rl_buf

; Variables beside the stack ($5C5F-)
	org INT_AT + 3
rl_buf:		ds ROW_BYTES + 1	; the line being made (render.asm; its decoration may go a byte
	assert high rl_buf == high (rl_buf + ROW_BYTES)	; past; in a page: cl_line's DEC E)
ints:		ds 1			; frame INTs not yet worked out (main_frame)
shown_scr:	ds 1			; screen A's attributes still black (pic_draw)
pic_phase:	ds 1			; the picture: PIC_NEED, PIC_READY
ay_regs:	ds AYR			; ay_frame: the AY's tones (ay_out's order; sound_ay.asm)
ay_mask:	ds 1			; (ay_tones.asm's: the channels on the AY)
ay_ftab:	ds 2			; (ay_tones.asm: PAL's or NTSC's)
ay_fpal:	ds 256			; the AY's tones: N's fraction by AUDF (ay_tables)
pl_trim:	ds 25 * 4		; the players' frames: their first row's picture, the rows
	assert high pl_trim == high (pl_trim + 25 * 4 - 1)	; above it, the rows (render_init.asm)
	align 256
spr_tab:	ds SPR_N * SE_SIZE	; the sprites' entries (sprites.asm; spr_draw: in a page, in the
	assert low spr_tab == 0 && SPR_N * SE_SIZE < 256	; order they are drawn in)
se_bullet	equ spr_tab		; the bullet's, the missile's, the shell's first, then the
se_missile	equ se_bullet + SE_SIZE	; objects' slots (the display's bands: from the top down),
se_shell	equ se_missile + SE_SIZE	; the tank's (over the bridge it is on), the plane's last
se_objs		equ se_shell + SE_SIZE	; (always at the bottom)
se_tank		equ se_objs + SLOTS * SE_SIZE
se_plane	equ se_tank + SE_SIZE
	assert se_plane + SE_SIZE == spr_tab + SPR_N * SE_SIZE
bl_tab:		ds 16 * 3		; the bullet's row moved right 0-7 dots, even, odd (render_init.asm)
	assert high bl_tab == high (bl_tab + 16 * 3 - 1)
	align 64
	display "low variables end: ",$
	assert $ <= STACK_TOP - 256

; ------------------------------------------------------------------------------------------
; Bank 4's code (colour.asm): assembled past the program's place (unpack.asm: into bank 4)
	org $A000
b4_image:
	disp B4_AT
	include "colour.asm"
	ent
ca_image:
	disp AT_CODE
	include "colour_a.asm"
	ent
ca_end:
sd_image:
	disp SPR_DRAW_AT
	include "spr_draw.asm"
	ent
AY_NOISE_AT	equ ay_fntsc + 256	; (over the cartridge's 6502 code, not used: dk_tab after it)
an_image:
	disp AY_NOISE_AT
	include "sound_ay_noise.asm"	; (there: bank 0 and page $8000 full)
an_end:
	ent
lt_image:
	disp LATE_AT
	include "render_late.asm"	; (render.asm's, the start not running it)
lt_late_end:
	ent
lt_end:
b4_end:
LT_FROM		equ B4_AT + lt_image - b4_image
	assert lt_late_end <= sd_rlo
	display "late code end: ",lt_late_end
	assert an_end <= dk_tab
AN_FROM		equ B4_AT + an_image - b4_image
AT_CODE		equ spr_draw_end	; (colour_a.asm's place, past spr_draw)
AT_CA_FROM	equ B4_AT + ca_image - b4_image
SD_FROM		equ B4_AT + sd_image - b4_image
sd_rlo		equ $9E00		; spr_draw's: a row's first byte's low, high (+ 256; past the
					; program's end, colour.asm's at_install)
at_rows		equ AT_CODE + ca_end - ca_image
	assert at_rows + 8 * (CL_END - CL_TOP) / 8 <= AT_END
	display "bank 4 code: ",b4_end - b4_image
	assert b4_end - b4_image <= $1000

	ifdef TEST
	savebin "build/pn_page2.bin",$8000,$2000
	savebin "build/pn_page0.bin",$C000,$4000
	savebin "build/pn_page4.bin",b4_image,$1000
	else
	include "unpack.asm"		; (build/pn_packed.bin, tools/mktrd.py's RIVERRAI.C)
	endif
