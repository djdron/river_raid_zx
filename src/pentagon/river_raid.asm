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

	include "macros.inc"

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
	include "checks.asm"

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
	RESTART_CLEAR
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
	L2_WAIT
	ld a,(l2_clear)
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
	include "sound_ay_noise.asm"	; (ay_noise)
resident_end:
	display "page $8000 resident end: ",$
; The ring of the lines' code (render.asm): from here (the start's code first, until the game)
; to sx_dot; then sd_rlo, the colours' variables (colour.asm's AT_V)
ln_ring		equ resident_end
ln_ring_end	equ sx_dot
sx_dot		equ AT_V - 3 * 256	; sp_set's, colour.asm's at_install (ay_tables' ay_fntsc
ay_fntsc	equ sx_dot		; first: NTSC's, not used)
sd_rlo		equ AT_V - 2 * 256	; spr_draw's: a row's first byte's low, high (+ 256; colour.asm's
					; at_install)
	assert low AT_V == 0
	assert ln_ring_end - ln_ring >= 162 * LN_MAX + LN_MAX - 1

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
	ld hl,vs_start			; (vars_shared.asm's page: not loaded, so zeros first)
	call clear_page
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
	B4_CALL rl_masks
	call pn_init			; the panel's characters (panel_pn.asm)
	call pn_widen			; (render_init.asm)
	call pd_init
	call dk_gen			; the decorations made moved (render_init.asm)
	call dk_cgen			; (width 10's as code too)
	BANK GAME_BANK
	call tk_make			; the tank's frames with a mask (render_init.asm)
	call zz_make			; (render_init.asm: the rows by turns left to right and back)
	xor a				; (the lines' colour's patterns: rl_banks)
	call rl_cache
	call ay_tables			; the AY's tones (sound_ay.asm), quiet
	call ay_off
	call sd_install			; spr_draw into banks 4, 6, 7 (render_init.asm)
	B4_CALL at_install		; (colour.asm: the river's colours)
	call ay_resend			; (all, then those changed alone: ay_one.asm)
	BANK RING_BANK
	call at_init_slots
	BANK GAME_BANK
	B4_CALL at_clear
	RND_START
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
	BANK RING_BANK			; dk_gen's dk_tab into the factory's
	ld hl,DK_TAB_AT
	ld de,dk_tab
	ld bc,256
	ldir
	BANK GAME_BANK
	jp restart
	include "render_init.asm"
code_end:				; (unpack.asm: RIVERRAI.C from there)
	display "page $8000 end: ",$
	assert $ <= SD_BOUNCE		; (the cartridge from $A000, after load_rom)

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
	call dh_init			; (display_hits.asm), then dh_tables
	include "dh_tables.asm"


	display "bank 0 code end: ",$

; Tables (page-aligned) and variables
	align 256
	EG_TABLES
eg_tables_end:
	org eg_e1			; the OS font (load_rom's, pn_init's: only at the start, before
	include "font.inc"		; the river's first line fills these) over eg_*
	assert $ <= eg_tables_end
	org eg_tables_end
	BG_TABLES
	EDGE_TABLES
rnd_tab:	ds 256			; random_step: the columns' XORs, 4 bits at a time
pd_black:	ds 256			; a decoration's byte: its black dots, the bank's, the
pd_bank:	ds 256			; edge's (panel_pn.asm)
pd_edge:	ds 256
rnd_col16:	ds 3			; random_step's bit 16's column
scroll:		ds 2			; (push_line's: the lines' ring, unused here)
colour_on:	ds 1			; C: the river in colour (render.asm: pic_start)
cm_keys:	ds 1			; C last frame
DS_EVENTS	equ 32
DS_BANKS	equ 48
pn_needle:	ds 1			; the needle's clock drawn ($FF: none)
pn_rest:	ds 1			; all the panel's characters to draw: the next (60: none)
gf_due:		ds 1			; a picture's frame's rest still to come (main_frame)
gf_busy:	ds 1			; the frame's reset's (gf_a, gf_b)
spr_on:		ds 1			; the sprites' entries set (the picture's frame: sprites.asm)
	align 256
ov_exp2:	ds 2 * 256		; dh_obj's: a byte's dots doubled (2 bytes: pages; ov_exp4:
					; quadrupled, in the Atari's RAM's $0600-)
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
sd_image:
	disp SD_AT
	include "spr_draw.asm"
	ent
p6_image:
	disp P6_AT
	include "panel6.asm"		; (sd_install puts it in PL_BANK)
p6_code_end:
	ent
p6_end:
b4_end:
SD_BOUNCE	equ $A000		; (sd_install's: through there, at the start, the ring's then)
SD_FROM		equ B4_AT + sd_image - b4_image
P6_FROM		equ B4_AT + p6_image - b4_image
	assert pn_wofont + 64 * 16 <= P6_AT && p6_code_end <= SD_AT && p6_end - p6_image <= DK_TAB_AT - SD_BOUNCE
	assert spr_draw_end - SD_AT <= DK_TAB_AT - SD_BOUNCE
	display "bank 4 code: ",b4_end - b4_image
	assert b4_end - b4_image <= B4_SIZE

; ------------------------------------------------------------------------------------------
; The lines' factory (render_fac.asm, render_late.asm: the lines' code made) in RING_BANK at
; $C000 (unpack.asm: into it), the cells' rows' code (colour.asm's AT_SLOTS) past it
	mmu 3,RING_BANK
	org $C000
fac_start:
	include "render_fac.asm"
	include "render_late.asm"
	include "colour_a.asm"		; (the river's colours' code: RING_BANK in)
; The colours' rows 2-19 (CL_TOP / 8 to CL_END / 8 - 1, 8 bytes each) as the river's rows
; (pp_make's): LD SP, the row's end; LD IY, the next (past the last: pp_end's pd_rows); JP (HL)
; (each block's code puts the next's in HL)
at_rows:
.k = 0
	dup (CL_END - CL_TOP) / 8
	db $31
	dw $5800 + 32 * (CL_TOP / 8 + .k) + 31
	db $FD, $21
	if .k == (CL_END - CL_TOP) / 8 - 1
	dw pd_rows
	else
	dw at_rows + 8 * (.k + 1)
	endif
	db $E9
.k = .k + 1
	edup
	align 256
dk_tab:		ds 256			; dk_gen's (DK_TAB_AT, at the start): per decoration's width
					; 3-10 and its first dot's place in its word (8: 6 k mod 16),
					; its rows' blocks: their bank ($7FFD's), the first's place,
					; their words (nw)
; dk_tab's entries as code (dk_cgen's): their bank ($7FFD's; 0: none), their first row's
; place; width 10's alone so far
dk_ctab:	ds (10 - 3) * 32
	db RING_BANK | ROM_48
	dw CG_K0
	ds 5
	db RING_BANK | ROM_48
	dw CG_K2
	ds 5
	db RING_BANK | ROM_48
	dw CG_K4
	ds 5
	db PL_BANK | ROM_48
	dw CG_K6
	ds 5
fac_end:
	display "the factory's end: ",$
; width 10's rows as code: 30 rows (ROM_DECO_ROWS's), 3 patterns of nw (4: k 0, 6; 5: k 2, 4)
; words, 4 bytes each
CG_ROWS		equ 30
CG_K0		equ fac_end
CG_K2		equ CG_K0 + CG_ROWS * 3 * 4 * 4
CG_K4		equ CG_K2 + CG_ROWS * 3 * 4 * 5
	assert CG_K4 + CG_ROWS * 3 * 4 * 5 <= AT_SLOTS
CG_K6		equ p6_code_end
	assert CG_K6 + CG_ROWS * 3 * 4 * 4 <= SD_AT
	mmu 3,GAME_BANK

; The shared code's variables: in the Atari's RAM's page 4 (never used by the game: a scan
; of $6000-$7FFF in the checks' runs), outside the window the banks are switched in
	org ATARI + $0400
	include "vars_shared.asm"
pokey_audf:	ds 4			; what the sound driver wrote: AUDF1-4,
pokey_audc:	ds 4			; AUDC1-4 (the Next's, TS-Conf's: before snd_ch, sound.asm)
	assert $ <= ATARI + $0500 && low vs_start == 0

	ifdef TEST
	savebin "build/pn_page2.bin",$8000,$2000
	savebin "build/pn_page0.bin",$C000,$4000
	savebin "build/pn_page4.bin",b4_image,B4_SIZE
	mmu 3,RING_BANK
	savebin "build/pn_page3.bin",$C000,fac_end - $C000
	mmu 3,GAME_BANK
	else
	include "unpack.asm"		; (build/pn_packed.bin, tools/mktrd.py's RIVERRAI.C)
	endif
