; River Raid for the Pentagon 128. The attract mode, then the game with START, as the Next's
; and TS-Conf's games run them (game.asm, play.asm, display.asm, river_gen.asm: the same
; code): a game's frame for each frame INT (the Atari's 50 a second); between them the picture
; of the frame that took it, a piece at a time, into the screen not shown, which is shown from
; the INT after it is drawn (two screens: banks 5 and 7, port $7FFD bit 3; about 17 pictures
; a second). Black and white, dithered; 240 dots wide (the Atari's 160 colour clocks 1.5 times
; as wide), in the middle of the screen; 160 rows of river, the panel's 32 under it. No
; contention on the Pentagon: any bank as fast as any other.
;
; Memory:
;   $0000-$3FFF  the Spectrum's ROM (unused once the program runs)
;   $4000-$5AFF  screen A (bank 5)
;   $5B00-$5C00  the IM 2 table (257 bytes of $5C), the INT at $5C5C; then variables and the stack
;   $6000-$7FFF  the Atari's RAM ($0000-$1FFF of it: ATARI_BASE), our tables in its holes
;   $8000-$8C3F  the program: the frame, the picture (bank 2; the start's code after it)
;   $8xxx-$B48C  the river lines' code (render.asm's ring, over the cartridge's unused part)
;   $A000-$BFFF  the cartridge (bank 2; its data the game reads from $B48D)
;   $C000-$FFFF  the game (bank 0, load_rom too); while the picture is drawn, bank 7: screen B at $C000, the
;                sprites' dots made wide from $DC00 (render.asm)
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
SCREEN_B	equ 7			; the second screen's bank (and the lines' pictures)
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
	dw shown			; and where a picture has just been shown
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
	ld a,$7E			; (no bridge yet: road_row past one)
	ld (road_row),a
	call start_attract		; frame 0: the attract mode starts, its first line
	ei

; Two of the game's frames (each when its INT has come: ints), then the picture of the second
; (spr_on: it takes the sprites' entries, the display's top line; render.asm: pic_start,
; pic_draw) into the screen not shown, which is shown at the INT before the next picture's
; frame (in the border at the top: no tear), 2 INTs at least after the last: a picture each 2
; frames, the game slower when they take longer (ints: 2 at most)
main_frame:
	call frame_int
	xor a
	ld (spr_on),a
	call game_frame
	ld a,(pic_phase)		; the picture drawn: shown first, at an INT 2 at least after
	cp PIC_READY			; the last swap
	jr nz,1F
2:	halt
	ld a,(swap_ints)
	cp 2
	jr c,2B
	call pic_swap
1:	call frame_int
	ld a,1
	ld (spr_on),a
	call game_frame
	call pic_start
	call pic_draw			; (render.asm: PIC_READY)
	jp main_frame

; The next frame's INT: come (one less waiting), or waited for
frame_int:
	ld a,(ints)
	or a
	jr nz,1F
	halt
	jr frame_int
1:	ld hl,ints			; (DEC (HL): the INT can't come in between)
	dec (hl)
	ret

; The screens swapped (the INT's just come): the picture drawn shown
pic_swap:
	xor a
	ld (swap_ints),a
	ld a,PIC_NEED
	ld (pic_phase),a
	ld a,(shown_scr)
	xor 1
	ld (shown_scr),a
	add a,a
	add a,a
	add a,a
	ld b,a
	ld a,(bank_7ffd)
	and $F7
	or b
	ld (bank_7ffd),a
	ld bc,P7FFD
	out (c),a
shown:					; (the checks: a picture shown)
	ld a,(attrs_b)			; the first: screen B (hidden now) its attributes
	or a
	ret nz
	inc a
	ld (attrs_b),a
	call bank_pic
	ld hl,$D800
	call screen_attrs
	jp bank_game

; One of the game's frames (the Next's and TS-Conf's main_frame but their pictures)
game_frame:
	ld a,(colour_bank)		; the colours as this frame's picture shows them
	ld (show_bank),a
	ifndef TEST
	call read_input
	endif
	ld a,(busy)
	or a
	jr nz,.busy
	TM_COLOUR TM_PREPARE
	call prepare
	TM_COLOUR TM_DISPLAY
	call display
	call display_done		; (render.asm: what the picture shows)
	TM_COLOUR TM_LOGIC
	call main_loop
	TM_COLOUR TM_VBI
	call vbi
	jr .panel
.busy	dec a				; sub $B0F1 is clearing memory: the main loop is stuck,
	ld (busy),a			; only the interrupts run
	cp 1
	jr nz,.b
	ld (SCREEN_ON),a		; colours back on
.b	TM_COLOUR TM_DISPLAY
	call display
	call display_done
	TM_COLOUR TM_PREPARE
	call clear_layer2_page
	TM_COLOUR TM_LOGIC
	ld a,(busy)
	or a
	call z,finish_reset
	TM_COLOUR TM_VBI
	call vbi
.panel	TM_COLOUR TM_PANEL
	call pn_frame			; (panel_pn.asm)
	TM_COLOUR TM_SOUND
	call ay_frame			; the pure tones (sound_ay.asm)
step_done:				; (the checks compare the game here)
	ret

; The frame INT: counted (the game's frames to work out: 2 at most, past them the game slower)
irq:	push af
	ld a,(ints)
	cp 2
	adc a,0
	ld (ints),a
	ld a,(swap_ints)
	inc a
	ld (swap_ints),a
	pop af
	ei
	ret
; The INT while pic_draw pushes a row (the stack in the screen): the same, nothing but its
; return pushed (AF' the only register: no one else's meanwhile)
irq_copy:
	ex af,af'
	ld a,(ints)
	cp 2
	adc a,0
	ld (ints),a
	ld a,(swap_ints)
	inc a
	ld (swap_ints),a
	ex af,af'
	ei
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
resident_end:
	display "page $8000 resident end: ",$
	assert $ <= ln_ring		; (render.asm: the lines' code from there)

; The start (entry's), its code: where the lines' ring will be
start:
	ifndef TEST
	call load_rom			; (from BASIC: TR-DOS's state as RANDOMIZE USR left it)
	endif
	di
	ld bc,P7FFD			; all black at once: screen B's attributes black (bank 7
	ld a,SCREEN_B | ROM_48		; in, screen A still shown), then right after an INT
	out (c),a			; screen B shown and the border black (the beam above the
	ld hl,$D800			; paper)
	ld de,$D801
	ld bc,767
	ld (hl),0
	ldir
	ld a,GAME_BANK | ROM_48 | 8	; (screen B shown, the game's bank at $C000)
	ld (bank_7ffd),a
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
	call screens_init		; both screens: the river's rows white, the rest black
	call shapes_make		; the cartridge's shapes made wide (render_init.asm)
	call spr_install
	call pp_make			; pic_draw's blocks (render_init.asm)
	call pl_trims
	call rl_masks
	call pn_init			; the panel's characters (panel_pn.asm)
	call pn_widen			; (render_init.asm)
	call pd_init
	call ay_tables			; the AY's tones (sound_ay.asm), quiet
	call ay_off
	ld hl,(rnd_init)
	ld (rnd_state),hl
	ld a,(rnd_init + 2)
	ld (rnd_state + 2),a
	ld a,1				; PAL: the Pentagon's frame is 50 Hz
	ld (tv_pal),a
	xor a
	ld (attrs_b),a
	ld (swap_ints),a
	ld (tm_show),a
	ld (tm_keys),a
	ld (spd_keys),a
	inc a				; (screen B shown: the first picture into A)
	ld (shown_scr),a
	jp restart
	include "render_init.asm"
code_end:				; (unpack.asm: RIVERRAI.C from there)
	display "page $8000 end: ",$
	assert $ <= S1_ODD		; (render.asm: the start's tables there)
ay_fntsc	equ S1_ODD		; (NTSC's, made by ay_tables but not used: after shapes_make)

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
	include "font.inc"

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
bh_obj_x:	ds 1			; (river_gen's)
bh_obj_size:	ds 1
bh_island:	ds 1
bh_gap:		ds 1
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
span_top:	ds 1			; the river's top line in the ring of the lines' numbers (spans.asm)
DS_EVENTS	equ 32
ds_counter:	ds 1
ds_current:	ds 1
ds_slip:	ds 1
ds_rows:	ds 1
deco_new:	ds 1			; a decoration begun (river_gen's; none drawn here)
DS_BANKS	equ 48
ds_flags:	ds 1
ds_l1:		ds 1
ds_l2:		ds 1			; display: past the object's last line (dh_obj; 255 past the end)
ds_rowp:	ds 2
hit_size:	ds 1			; hit_setup (display_hits.asm): A's size; the window
pm_empty:	ds 1			; a reset cleared player-missile memory, no prepare since
dh_desc:	ds 5 * DH_SIZE		; the sprites
pn_needle:	ds 1			; the needle's clock drawn ($FF: none)
pn_rest:	ds 1			; all the panel's characters to draw: the next (60: none)
pn_font:	ds 512			; the panel's characters (64 x 8)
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
bank_7ffd:	ds 1			; $7FFD as last put out
shown_scr:	ds 1			; the screen shown: 0 A, 1 B
pic_phase:	ds 1			; the picture: PIC_NEED, PIC_DRAW, PIC_READY
attrs_b:	ds 1			; screen B's attributes set (black before)
swap_ints:	ds 1			; frame INTs since the screens last swapped
ay_regs:	ds AYR			; ay_frame: the AY's tones (ay_out's order; sound_ay.asm)
ay_mask:	ds 1			; (ay_tones.asm's: the channels on the AY)
ay_ftab:	ds 2			; (ay_tones.asm: PAL's or NTSC's)
ay_fpal:	ds 256			; the AY's tones: N's fraction by AUDF (ay_tables)
pl_trim:	ds 25 * 4		; the players' frames: their first row's picture, the rows
	assert high pl_trim == high (pl_trim + 25 * 4 - 1)	; above it, the rows (render_init.asm)
	align 256
spr_tab:	ds SPR_N * SE_SIZE	; the sprites' entries (sprites.asm; render.asm's spr_draw: in
	assert low spr_tab == 0 && SPR_N * SE_SIZE < 256	; a page)
bl_tab:		ds 16 * 3		; the bullet's row moved right 0-7 dots, even, odd (render_init.asm)
	assert high bl_tab == high (bl_tab + 16 * 3 - 1)
	display "low variables end: ",$
	assert $ <= STACK_TOP - 256

	ifdef TEST
	savebin "build/pn_page2.bin",$8000,$2000
	savebin "build/pn_page0.bin",$C000,$4000
	else
	include "unpack.asm"		; (build/pn_packed.bin, tools/mktrd.py's RIVERRAI.C)
	endif
