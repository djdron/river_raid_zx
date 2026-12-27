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
;   $5B00-$5C5B  free; the INT at $5C5C (the IM 2 table at $9C00); then variables and the stack
;   $6000-$7FFF  the Atari's RAM ($0000-$1FFF of it: ATARI_BASE), our tables in its holes
;   $8000-$8A2F  the program: the frame, the picture (bank 2; the start's code and tables after
;                it, free once it has run, to the cartridge's data)
;   $A000-$BFFF  the cartridge (bank 2; its data the game reads from $B48D)
;   $C000-$FFFF  the game (bank 0, load_rom too); bank 6: the river lines' code (render.asm's
;                ring: while a line's is made, while the picture is drawn); banks 7 and 3: the
;                sprites' pictures made wide and moved (render.asm)
;
; Build: make (src/pentagon/Makefile): build/river_raid.scl, a TR-DOS disk image: RIVERRAI.B
; (RUN "RIVERRAI") loads RIVERRAI.C (unpack.asm: the program and bank 0 packed) and starts it;
; the program finds the cartridge, RIVERRAI.D, on drive A or B (load_rom.asm). With -DTEST the banks for pncheck, which puts the
; cartridge at $A000 and starts the program at $8000.

	device zxspectrum128
	define PNBUILD			; (the code in src/ shared with the Next and TS-Conf)
	include "cfg.inc"		; (the build's modules)
	define ATARI_BASE $6000

	include "vars.inc"

; T: the border's colour for the part of the frame that follows, while tm_show is on (A and
; the flags spent)
TM_IDLE		equ 0			; black: the work done, waiting for the INT
TM_APPLY	equ 6			; yellow: the picture (render.asm)
TM_PREPARE	equ 7			; white: prepare
TM_DISPLAY	equ 2			; red: display (the objects' schedule, the collisions)
TM_SPRITES	equ 5			; cyan: the picture's sprites (as the sound: never at once)
TM_LOGIC	equ 1			; blue: main_loop (the game logic)
TM_RIVER	equ 3			; magenta: push_line (a new river line, inside main_loop)
TM_VBI		equ 7			; white: vbi
TM_SOUND	equ 5			; cyan: the sound
TM_PANEL	equ 4			; green: the panel
; T's colour put out where it is (any bank at $C000: tm_colour is bank 0's); A, the flags spent
	macro TM_HERE c
	ld a,(tm_show)
	or a
	jr z,.tm_off
	ld a,c
	out (low BORDER),a
.tm_off
	endm
; Bank n at $C000: $7FFD put out (the 48K ROM in, screen A shown). A, BC spent (BANK_BC: BC
; kept)
	macro BANK n
	ifdef PN_48K			; (the 48K: no paging, none of these)
	else
	ifdef PN_TWO_SCREENS
	ld a,(pn_7ffd)			; (the screen shown, the 48K ROM)
	or n
	else
	ld a,n | ROM_48
	endif
	ld bc,P7FFD
	out (c),a
	endif
	endm
; A's bank (n | ROM_48) put in (BC spent)
	macro BANK_A
	ifndef PN_48K
	ifdef PN_TWO_SCREENS
	ld b,a
	ld a,(pn_7ffd)
	or b
	endif
	ld bc,P7FFD
	out (c),a
	endif
	endm
	macro B4_CALL l			; (colour.asm's, in bank 4)
	BANK B4_BANK
	call l
	BANK GAME_BANK
	endm
	macro BANK_BC n
	ifndef PN_48K
	ifdef PN_TWO_SCREENS
	ld a,(pn_7ffd)
	or n
	else
	ld a,n | ROM_48
	endif
	push bc
	ld bc,P7FFD
	out (c),a
	pop bc
	endif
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
; The IM 2 table: I $9C, $9C00-$9D00 (257 bytes, whatever the bus has: past the late code, over
; the start's code). Not in $4000-$7FFF: I there makes the 128K's ULA snow (the refresh read
; from the slowed memory). PN_RING_8000 (the turbo machines: no snow): $5B00-$5C00, page $8000
; the ring's
	ifdef PN_RING_8000
INT_TABLE	equ $5B00
	else
	ifndef PN_48K			; (the 48K's: in page $8000 past the code)
INT_TABLE	equ $9C00
	endif
	endif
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
	ld (gf_three),a
	ld a,$7E			; (no bridge yet: road_row past one)
	ld (road_row),a
	call start_attract		; frame 0: the attract mode starts, its first line
	ifdef PN_48K
	jp m48				; (main48.asm: the game's frames in the INTs)
	endif
	ei

; A picture each 2 frames, the interrupts off but at the HALT that waits for the INT the cycle
; starts at (2 frames on; the game slower when its work takes longer): the last picture's frame's
; rest (gf_c), the next frame's (gf_a) collisions alone (collide), then that picture drawn into
; screen A, the one shown, behind the beam (from about PIC_AT ticks after the INT:
; tools/beam.py), the INT in between not taken; the frame's rest, then the next picture's frame
; (its display: the collisions and the sprites' entries; the display's top line rd_top) but its
; rest, the picture ready (pic_start)
; (the picture from PIC_AT: what comes before it about PIC_BASE + PIC_SPRITE ticks a sprite,
; the picture's, the sprites' count in it: a wait for the rest; tools/beam.py)
; PIC_AT by the machine (int_init: its frame's length): the Pentagon's, the 128K's (its beam
; 3600 ticks earlier, 228 a line)
	ifdef PN_48K			; (the 48K's first row RV_TOP: its beam so many lines later)
PIC_TOPW	equ 16 * 224
	else
PIC_TOPW	equ 0
	endif
PIC_AT		equ 24000 + PIC_TOPW
PIC_AT_128	equ 19000 + PIC_TOPW
PIC_BASE	equ 8440
PIC_SPRITE	equ 1100
PIC_BLACK	equ 2500
PIC_BLACK_PAD	equ 44000		; (render.asm: pic_draw)
; Faster than 3.5 MHz (pn_waits; tools/beam.py with PNTURBO=2: the processor's ticks, the
; 128K's beam 7200 of them earlier): a cycle of 1 frame's picture after its frame's work
; (PIC1_AT), a cycle of 2's
; after its first frame (PIC2_AT); GF_TWO cycles of 2 after a cycle of 1 was late
PIC1_AT		equ 77000
PIC1_SPRITE	equ 2250		; (its frame's work longer with more of them,
PIC1_LINE	equ 6000		; and with each new river line: gf_pre)
PIC1_128	equ PIC1_AT - 19200	; a 7 MHz 128K's frame: the Scorpion ZS 256 Turbo+'s (its
PIC1_128_SPRITE	equ 2500		; beam as the 128K's; its turbo waits on the ports, the AY's:
PIC1_128_LINE	equ 7000		; PNMACHINE=SCORPTP)
PIC2_AT		equ 80000
PIC4_AT		equ 190000		; 14 MHz (PNTURBO=4: cycles of 1 only; the 128K's beam 14400 earlier)
PIC4_SPRITE	equ 2750
PIC4_LINE	equ 0
GF_TWO		equ 1
GF_OK		equ 32
GF_BACK		equ 64
GF_STAY		equ 255			; (two screens: past GF_TWOS, cycles of 2 for good)
GF_TWOS		equ 8
	ifndef PN_48K
main_frame:
	TM_COLOUR TM_IDLE		; (T: the wait for the INT black)
	ei
	halt				; (irq: the interrupts off again)
	ifdef PN_TWO_SCREENS
	call pic_flip
	endif
	xor a				; (the INTs counted from the second frame's logic: gf_mode)
	ld (ints),a
.cycle
	ifdef PN_TWO_SCREENS		; two screens: the picture first, the INT just come (a whole
	ld a,(pic_show)			; frame for it, no INT in it), of the cycle before's frame;
	or a				; shown at the next cycle's INT; none after a late cycle (its
	jr nz,2F			; picture not shown yet: at this one's INT)
	ld a,(pic_phase)
	cp PIC_READY
	call z,pic_draw			; (render.asm: into the screen not shown, no wait; the
2:	ei				; interrupts off in it); the INTs from here counted
	endif
mf_c:	ld a,(gf_due)			; (the checks: a cycle's end)			; the last picture's frame's rest
	or a
	call nz,gf_c
mf_pre:	call gf_pre			; (gf_a, collide: the game's part alone; none in a cycle of 1)
mf_post:
	ifndef PN_TWO_SCREENS
	ld a,(pic_phase)
	cp PIC_READY
	jp nz,1F
.wait	TM_COLOUR TM_IDLE		; (T: the wait for the beam black)
	ld c,0				; C: the sprites on
K = 0
	dup SLOTS + 5			; (SPR_N)
	ld a,(spr_tab + K * 8)
	inc a
	jr z,$ + 3
	inc c
K = K + 1
	edup
	assert SLOTS + 5 == SPR_N && SE_SIZE == 8
pic_at	ld hl,(PIC_AT - PIC_BASE) / 26	; (26 ticks a wait: less PIC_SPRITE a sprite; an all black
	ld a,(pc_black)			; picture's rows quicker: PIC_BLACK more)
	or a
	jr z,pic_spr
pic_atb	ld hl,(PIC_AT + PIC_BLACK - PIC_BASE) / 26
pic_spr	ld de,-PIC_SPRITE / 26		; (pn_waits': a cycle of 1's more)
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
3:	ld a,h				; (none left: no wait, not 65536 of them)
	or l
	jr z,4F
6:	dec hl
	ld a,h
	or l
	jr nz,6B
4:	di				; (a cycle of 1's wait: the interrupts on)
pic_now	call pic_draw			; (render.asm)
1:
	endif
	call gf_mid			; (gf_b, gf_c, gf_extra; a cycle of 1: the INTs from here counted)
	call gf_a
	call display			; (the picture's frame: its sprites' entries too)
	call display_done		; (render.asm: what the picture shows)
	ei				; the INTs from its logic counted (irq: the second past the
	call gf_b			; first; gf_mode)
	call pic_start			; (render.asm: PIC_READY)
	call gf_mode			; (the interrupts off)
	ld a,1
	ld (gf_due),a
	jp main_frame
	else
main_frame:				; (the 48K's: m48 instead, main48.asm; the code shared with the
.cycle					; others' cycles not run, these for it)
pic_at:		ds 3
pic_atb:	ds 3
pic_spr:	ds 3
	endif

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
	TM_COLOUR TM_DISPLAY		; (its display next: main_frame's)
	ret
.busy	dec a				; sub $B0F1 is clearing memory: the main loop is stuck,
	ld (busy),a			; only the interrupts run
	cp 1
	jr nz,.b
	ld (SCREEN_ON),a		; colours back on
.b	TM_COLOUR TM_DISPLAY
	ret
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
	ifndef PN_NO_AY
	TM_COLOUR TM_SOUND
	call ay_frame			; the pure tones (sound_ay.asm)
	endif
step_done:				; (the checks compare the game here)
	ret

; The frame INT: HALT's end (main_frame), or one counted (ints: after the picture), the
; interrupts left off
irq:
irq_copy:				; (the checks: an INT's code)
	push af
	ld a,(ints)
	inc a
	ld (ints),a
	pop af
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


	ifdef PN_48K
	include "render48.asm"
	else
	include "render.asm"
	endif
; The start's end: render_late.asm's code (lt_image, in bank 4) over the start's (free once
; it has run), then the game
lt_install:
	ifdef PN_48K
	call int_init
	jp restart
	else
	BANK B4_BANK
	ld hl,LT_FROM
	ld de,LATE_AT
	ld bc,lt_end - lt_image
	ldir
	BANK GAME_BANK
	call int_init			; (bank 0's: page $8000 full)
	jp restart
	endif
	ifdef PN_48K
CO_STK:		ds CO_SN * CO_SS
CO_LST:		ds CO_LN
co_tab:		ds 4 * CO_SN + 1		; (main48.asm's co_mrow: those on by their places: the place, SP, the
					; stack's bit)
co_cnt:		ds 1			; (those in co_tab)
co_ph:		ds 2			; (co_mrow's: the next in co_tab)
co_y1:		ds 1			; (co_run's: its 2 rows' second)
co_sched:	ds 2			; (its SP: int48.asm's co_yield, co_resume)
co_ysp:		ds 2			; (the sprite's SP then, 0 at its end)
co_n:		ds 1			; (CO_LST's)
co_act:		ds 1			; (the sprites on: their bits)
co_qp:		ds 2			; (co_sq's: the next to start,
co_nk:		ds 1			; its key,
co_nkp:		ds 1			; its place)
co_ni:		ds 1			; (its place in CO_LST)
co_end:
	assert high CO_STK == high $
	include "panel_put.asm"
	include "spr_plain.asm"		; (spr_draw7)
resident_end:
	display "page $8000 resident end: ",$
; The 48K's data past the code (no paging: all of it in page $8000): the lines' ring's slots
; in the room before the objects' rows' maps, the IM 2 table, the sprites' pictures
; (spr_plain_init.asm), the ring's slots (the start's code there till it has run)
	align RV_SLOT
rv_slotg:	ds ((($ + 255) & $FF00) - $) / RV_SLOT * RV_SLOT
RV_NG		equ ($ - rv_slotg) / RV_SLOT
	align 256
sm_map1:	ds 256			; the objects' rows' maps (shapes_make's: render.asm's layout)
sm_map2:	ds 256
sm_map4:	ds 256
INT_TABLE:	ds 257			; (int_init's)
u1:		ds 2 * O1_N * 2
u2:		ds O2_N * 3
u4:		ds O4_N * 6
ppl:		ds PL_KEPT * 2 + PL_ODD	; the plane's even rows, the shell's both (pl_make)
pmis:		ds 4
TK_AT:		ds 2 * TK_N * 6
	display "the sprites' pictures end: ",$
	align RV_SLOT
rv_slots:	ds ($B48D - $) / RV_SLOT * RV_SLOT	; (the cartridge's data from $B48D)
RV_N1		equ ($ - rv_slots) / RV_SLOT
	display "free before the cartridge's data: ",$B48D - $
	org rv_slots			; the start's code, the slots' room till it has run
	else
resident_end:
	display "page $8000 resident end: ",$
	assert $ <= SPR_DRAW_AT	; (render.asm: spr_draw from there)
LATE_AT		equ resident_end
	endif

; The start (entry's), its code: where the lines' ring will be
	ifdef PN_48K
start:
	di
	ld hl,$5800			; all black
	ld de,$5801
	ld bc,767
	ld (hl),0
	ldir
	xor a
	out ($FE),a
	ld sp,STACK_TOP
	ld hl,vs_start			; (vars_shared.asm's page: not loaded, so zeros first)
	call clear_page
	ld a,$C3			; JP irq (IM 2's: int_init)
	ld (INT_AT),a
	ld hl,irq
	ld (INT_AT + 1),hl
	im 2
	call init_tables
	call screens_init		; screen A: its bitmap clear (its attributes black)
	call shapes_make		; the cartridge's shapes made wide (spr_plain_init.asm)
	call bd_make			; (render_init.asm: the bridge's dithered)
	call rl_masks
	call pn_init			; the panel's characters (panel_pn.asm)
	call pn_widen			; (render_init.asm)
	call pd_init
	call tk_make			; the tank's frames with a mask
	xor a				; (the lines' colour's patterns: rl_banks)
	call rl_cache
	call rv_init			; (render48.asm: the lines' ring)
	call scr_edges			; (render_init.asm: the screen's tables made over)
	RND_START
	ld a,1				; PAL
	ld (tv_pal),a
	xor a
	ld (tm_show),a
	ld (tm_keys),a
	ld (spd_keys),a
	ld (cm_keys),a
	inc a
	ld (colour_on),a
	ld (shown_scr),a
	ld hl,ak_image			; the colours' code (colour48.asm), the pictures' (main48.asm)
	ld de,AK_CODE			; into the cartridge's data not read
	ld bc,ak_end - ak_image
	ldir
	ld hl,ih_image			; the INT's (int48.asm) into what only pn_init read
	ld de,IH_CODE
	ld bc,ih_end - ih_image
	ldir
	ifndef PN_NO_AY
	ld hl,an_image			; the AY's noise's code (sound_ay_noise.asm) into the Atari's
	ld de,AY_NOISE_AT		; RAM's free part
	ld bc,an_end - an_image
	ldir
	call ay_tables			; the AY's tones (sound_ay.asm), quiet
	call ay_off
	ld bc,$FFFD			; its noise's period 31 (ay_one.asm's: the includer's; the
	ld a,6				; 128K's at_install)
	out (c),a
	ld b,$BF
	ld a,31
	out (c),a
	call ay_resend			; (all, then those changed alone: ay_one.asm)
	endif
	jp lt_install
	include "render_init.asm"
AK_CODE		equ $B500		; (the cartridge's 6502 code past its road's colours ($B4E5-$B4F8,
ak_image:				; road_row up to 19), its objects' colours: not read here)
	disp AK_CODE
	include "colour48.asm"
	include "main48.asm"
	ent
ak_end:
	assert ROM_ROAD_COLOURS + 20 <= AK_CODE && AK_CODE + ak_end - ak_image <= ROM_SHELL_SPEED
	display "the colours' and pictures' code: ",/D,ak_end - ak_image," bytes, free ",/D,ROM_SHELL_SPEED - AK_CODE - (ak_end - ak_image)
IH_CODE		equ ROM_LOGO_LETTERING
M48_STACK	equ STACK_TOP - 26	; (m48's: the INT's from STACK_TOP, its AY's calls too)
CO_SN		equ 3			; (main48.asm's co_run: its sprites' stacks, CO_SS each; its list,
CO_SS		equ 18			; CO_LN; its variables: render48.asm's co_sp on; past the resident
CO_LN		equ 18			; code, all in one page)
ih_image:
	disp IH_CODE
	include "int48.asm"
	ent
ih_end:
	assert IH_CODE + ih_end - ih_image <= ROM_TANK_START_X
	display "the INT's code: ",/D,ih_end - ih_image," bytes, free ",/D,ROM_TANK_START_X - IH_CODE - (ih_end - ih_image)
	ifndef PN_NO_AY
ay_fntsc	equ RV_LOW		; (NTSC's, made by ay_tables but not used: the ring's slots
					; there not yet)
an_image:
	disp AY_NOISE_AT
	include "sound_ay_noise.asm"
	ent
an_end:
	assert an_end - an_image <= AN_ROOM48
	endif
S1_ODD		equ $4800		; (shapes_make's, pn_widen's: the start's only, in the screen,
D3		equ S1_ODD + 2 * 256	; black then; its rows cleared after: img_clear, the panel's
S1_EVEN		equ D3 + 3 * 256	; by pn_frame)
code_end:
	display "the start's code end: ",$
	assert $ <= $B48D
	else
start:
	ifndef TEST
	call load_rom			; (from BASIC: TR-DOS's state as RANDOMIZE USR left it; the
					; 128K's: the tape's)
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
	ld a,$C3			; JP irq (IM 2's: int_init; I as BASIC left it till then, the
					; start's interrupts off: no snow on the 128K)
	ld (INT_AT),a
	ld hl,irq
	ld (INT_AT + 1),hl
	im 2
	call init_tables
	ifdef PN_TWO_SCREENS
	ld a,ROM_48			; (screen A shown; B's a copy of A's, its picture first)
	ld (pn_7ffd),a
	endif
	call screens_init		; screen A: its bitmap clear (its attributes black)
	ifdef PN_TWO_SCREENS
	BANK 7
	ld hl,$4000
	ld de,$C000
	ld bc,6912
	ldir
	BANK GAME_BANK
	endif
	call shapes_make		; the cartridge's shapes made wide (render_init.asm)
	call bd_make			; (render_init.asm: the bridge's dithered)
	B4_CALL pp_make			; pic_draw's blocks (colour.asm)
	ifndef PN_RING_8000
	BANK RING_BANK			; (where they run)
	ld hl,PP_BUILD
	ld de,pp_rows
	ld bc,8 * RIVER_LINES
	ldir
	BANK GAME_BANK
	endif
	call rl_masks
	call pn_init			; the panel's characters (panel_pn.asm)
	call pn_widen			; (render_init.asm)
	call pd_init
	call dk_gen			; the decorations made moved (render_init.asm)
	ifdef PN_RING_8000
	BANK B4_BANK			; (PN_RING_8000: dk_tab bank 4's, made in page $8000)
	ld hl,DK_BUILD
	ld de,dk_tab
	ld bc,256
	ldir
	BANK GAME_BANK
	endif
	B4_CALL cq_roads
	call tk_make			; the tank's frames with a mask (render_init.asm)
	call zz_make			; (render_init.asm: the rows by turns left to right and back)
	xor a				; (the lines' colour's patterns: rl_banks)
	ifndef PN_RING_8000
	call rl_cache
	else
	B4_CALL rl_cache
	endif
	call ay_tables			; the AY's tones (sound_ay.asm), quiet
	call ay_off
	B4_CALL at_install		; (colour.asm: spr_draw, the river's colours)
	call ay_resend			; (all, then those changed alone: ay_one.asm)
	BANK RING_BANK
	call at_init_slots
	BANK GAME_BANK
	ifndef PN_RING_8000
	B4_CALL at_make_rows
	endif
	B4_CALL at_clear
	call scr_edges			; (render_init.asm: the screen's tables made over)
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
	ifdef PN_TWO_SCREENS
	ld (pn_dirty_b),a
	xor a
	ld (pic_show),a
	endif
	jp lt_install
	include "render_init.asm"
	endif
	ifndef PN_48K
code_end:				; (unpack.asm: RIVERRAI.C from there)
	display "page $8000 end: ",$
	assert ($ <= AT_END || AT_END >= $C000) && ($ <= sd_rlo || sd_rlo >= $C000)	; (the cartridge from $A000; spr_draw from SPR_DRAW_AT, put
					; at the start's end; ay_fntsc, dk_tab past it)
	ifndef PN_RING_8000
ay_fntsc	equ AT_END		; (NTSC's, made by ay_tables but not used:
sx_dot		equ ay_fntsc		; over it sp_set's, colour.asm's at_install after ay_tables)
	else
ay_fntsc	equ sx_dot		; (PN_RING_8000: render.asm's room)
	endif
	assert low sx_dot == 0
	endif

; ------------------------------------------------------------------------------------------
; The game (bank 0 at $C000): its tables (page-aligned: first, none of the bank lost to
; aligning them), its code, its variables
	org $C000
	EG_TABLES
eg_tables_end:
	org eg_e1			; the OS font (load_rom's, pn_init's: only at the start, before
	include "font.inc"		; the river's first line fills these) over eg_*
	assert $ <= eg_tables_end
	org eg_tables_end
	BG_TABLES
	EDGE_TABLES
edge_tables_end:
	ifndef TEST
	org edge_lo			; load_rom (from BASIC, the start's first: before these are
	ifdef TAPE			; made) over edge_*; the tape's (-DTAPE) or the disk's
	include "load_tap.asm"
	else
	include "load_rom.asm"
	endif
	assert $ <= edge_tables_end
	org edge_tables_end
	endif
rnd_tab:	ds 256			; random_step: the columns' XORs, 4 bits at a time
pd_black:	ds 256			; a decoration's byte: its black dots, the bank's, the
pd_bank:	ds 256			; edge's (panel_pn.asm)
pd_edge:	ds 256
pn_font		equ pd_black		; the panel's characters (64 x 8: pn_init's, pn_widen's), only
	assert pd_bank == pd_black + 256	; at the start, before pd_init makes these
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
	ifndef PN_NO_AY
	include "sound_ay.asm"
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

; Variables
rnd_col16:	ds 3			; random_step's bit 16's column
scroll:		ds 2			; (push_line's: the lines' ring, unused here)
colour_on:	ds 1			; C: the river in colour (render.asm: pic_start)
cm_keys:	ds 1			; C last frame
DS_EVENTS	equ 32
DS_BANKS	equ 48
pn_rest:	ds 1			; all the panel's characters to draw: the next (60: none)
gf_due:		ds 1			; a picture's frame's rest still to come (main_frame)
gf_three:	ds 1			; cycles of 3 frames still to come (gf_mode; 0: of 2)
gf_fit:		ds 1			; gf_extra's: the INTs by its end
gf_busy:	ds 1			; the frame's reset's (gf_a, gf_b)
gf_fast:	ds 1			; a processor faster than 3.5 MHz (pn_speed)
gf_one:		ds 1			; cycles of 1 frame (faster: gf_mid, gf_mode)
gf_two:		ds 1			; faster: cycles of 2 still to come, then of 1 again (gf_mode)
gf_before:	ds 1			; faster, a cycle of 2: the INTs before its picture (gf_mid)
gf_late:	ds 1			; faster: cycles of 2 late running (gf_mode)
gf_scr:		ds 1			; a cycle of 1: scroll's low byte before its frame (gf_pre)
pn_at:		dw 0			; a cycle of 1's wait before its new lines' (pn_waits; gf_pre)
pn_lw:		dw 0			; and less this a new line, in 26 ticks
gf_cal:		ds 1			; the speed measured in this reset (gf_mode)
pn_128:		ds 1			; a 128K's frame: 4 (int_init; pn_waits' entries)
gf_n1:		ds 1			; faster: cycles of 1 late, cycles of 2 late, the speed
gf_n2:		ds 1			; measured, all along (wrapping: for a look from a debugger)
gf_ns:		ds 1
gf_ok:		ds 1			; cycles of 1 on time since the last cycles of 2 (gf_mid)
gf_back:	ds 1			; the last cycles of 2's count (gf_mid)

	ifndef BUILD_48K		; (the 128K's frames, its INT, the speed: the 48K's main48.asm, int48.asm)
; A cycle's first frame, with no picture (main_frame's). Faster than 3.5 MHz (gf_fast) the
; interrupts on till the picture (an INT before it: late). A cycle of 1 (gf_one): its frame
; whole, its picture started, then main_frame draws it (none of this code with SP's tricks,
; only pic_draw's)
gf_pre:	ld a,(gf_fast)
	or a
	jr z,1F
	ei
1:	ld a,(gf_one)
	or a
	jr nz,.one
	call gf_a
	jp collide
.one	ld a,(scroll)			; (the new river lines: line_done's, one each)
	ld (gf_scr),a
	call gf_a
	call display
	call display_done
	call gf_b
	ld a,(gf_scr)			; the wait less PIC1_LINE (PIC4_LINE) a new line: its work
	ld hl,scroll			; came before the picture (with the sprites' the most of what
	sub (hl)			; varies)
	ld b,a
	ld hl,(pn_at)
	ld de,(pn_lw)
	inc b
1:	dec b
	jr z,2F
	add hl,de
	jr 1B
2:
	ifndef PN_TWO_SCREENS
	ld (pic_at + 1),hl
	endif
	jp pic_start
; After the picture: the first frame's rest, a cycle of 3's middle frame. Faster than 3.5 MHz
; the INTs counted from here (the first of a cycle of 2 may come in the picture: not
; counted). A cycle of 1: its end, counted to the next INT (35 ticks a count): late if an
; INT came before the picture, or the next was the second (the picture past the first: 2200
; or more), then GF_TWO cycles of 2; a reset's: the speed again (gf_calq); the next cycle
gf_mid:	ld a,(gf_one)
	or a
	jp z,.two
	ifdef PN_TWO_SCREENS
	ld a,(ints)			; late: no wait, the next cycle at once (its INT come
	or a				; already), its picture none: this one's shown at its INT
	jr nz,.late			; (main_frame)
	di				; the next INT (EI, HALT: none missed between; one come
	ld a,(ints)			; just now: on time)
	or a
	jr nz,1F
	ei
	halt
1:	call pic_flip			; (the INT just come)
	jr .ontime
	else
	ld a,(ints)
	ld b,a
	ld hl,0
	ei
.count	inc hl
	ld a,(ints)
	cp b
	jr z,.count
	ld a,b
	or a
	jr nz,.late
	ld de,-2200
	ld a,(gf_fast)
	cp 2
	jr nz,1F
	ld de,-4400			; (14 MHz: a frame twice the counts)
1:	add hl,de
	jr nc,.ontime
	ld a,(gf_fast)			; (7 MHz: 4400 or more, longer than its frame: the turbo
	cp 2				; up, the speed again)
	jr z,.late
	ld de,-2200
	add hl,de
	jp c,gf_speed
	jr .late
	endif
.ontime	xor a
	ld (gf_late),a
	ld hl,gf_ok			; (up to 255)
	inc (hl)
	jr nz,.next
	dec (hl)
	jr .next
.late	ld a,(gf_n1)
	inc a
	ld (gf_n1),a
	ifndef PN_TWO_SCREENS		; (two screens: as 14 MHz, its picture shown at the next
	ld a,(gf_fast)			; INT and the next cycle's none drawn: main_frame)
	cp 2				; 14 MHz: no cycles of 2, GF_LATE late running: the speed
	if GF_TWO			; again
	jr nz,1F
	endif
	endif
	ld hl,gf_late
	inc (hl)
	ld a,(hl)
	cp GF_LATE
	jp nc,gf_speed
	jr .next
1:	ld a,(gf_ok)			; a late one alone (GF_OK cycles of 1 on time since the last):
	cp GF_OK			; cycles of 1 on from the INT counted (its picture shown a
	ld a,0				; frame more); else cycles of 2 for a while: GF_TWO, then
	jr nc,3F			; twice as many as last time (heavy work goes on), up to
	ld a,(gf_back)			; GF_BACK
	add a,a
	jr nz,2F
	ld a,GF_TWO
	ifndef PN_TWO_SCREENS
2:	cp GF_BACK + 1
	jr c,3F
	ld a,GF_BACK
	else
2:	cp GF_TWOS + 1			; (two screens: late that often, cycles of 1 don't fit:
	jr c,3F				; cycles of 2 from now on, a steady 25)
	ld a,GF_STAY
	endif
3:	ld (gf_back),a
	ld hl,gf_ok
	ld (hl),0
	or a
	jr z,.next
	ld (gf_two),a
	xor a
	ld (gf_one),a
	call pn_waits
.next	call gf_calq
	jp z,gf_speed
	xor a
	ld (ints),a
	inc a
	ld (gf_due),a
	pop hl				; (main_frame's)
	jp main_frame.cycle
.two	ld a,(gf_fast)
	or a
	jr z,1F
	ifndef PN_TWO_SCREENS
	ld a,(ints)			; (an INT before the picture: late)
	else
	xor a				; (two screens: the picture first, no INT lost in it)
	endif
	ld (gf_before),a
	ei
1:	call gf_b
	call gf_c
	ld a,(gf_three)			; (3 frames: one more without a picture)
	or a
	ret z
	jp gf_extra

; A cycle of 3 frames (gf_three): the frame between the picture's and the one it shows, with
; no picture (main_frame's: after the first's rest); gf_fit: the INTs by its end
gf_extra:
	call gf_a
	call collide
	ei				; (the INTs from here counted: main_frame's)
	call gf_b
	call gf_c
	ld a,(ints)
	ld (gf_fit),a
	ret

; The IM 2 table (lt_install's, the late code in: over the start's code); then the machine by
; its frame (from an INT to the next: 18 ticks a count, bank 0's not slowed): a Pentagon's
; 71680 ticks (3982), a 128K's 70908 (3939): below 3960 PIC_AT_128's (pic_at, pic_atb)
int_init:
	ld hl,INT_TABLE
	ld de,INT_TABLE + 1
	ld bc,256
	ld (hl),high INT_AT
	ldir
	ld a,high INT_TABLE
	ld i,a
	ld hl,.first			; (the INT's JP: here, then .second, then irq again)
	ld (INT_AT + 1),hl
	ei
	halt
.first	pop hl				; (the HALT's return: past it)
	ld hl,.second
	ld (INT_AT + 1),hl
	ld hl,0
	ei
.count	inc hl
	jr .count
.second	pop de				; (.count's)
	ld a,h				; (the first INT still held: faster than 3.5 MHz its pulse
	or a				; outlasts .first; under 256 counts the same INT)
	jr nz,1F
	ei
	jr .count
1:	ld de,irq
	ld (INT_AT + 1),de
	ld de,-5900			; B: 5900 or more 1 (7 MHz: 7964, 7878), 13900 or more 2
	add hl,de			; (14 MHz: 15928, 15756), else 0
	ld b,0
	ld de,5900 - 3960
	jr nc,1F
	ld de,5900 - 13900
	add hl,de
	ld b,1
	ld de,13900 - 7920
	jr nc,1F
	ld b,2
	ld de,13900 - 15840
1:	add hl,de			; (carry: at or above 3960, 7920 or 15840, the Pentagon's)
	ld a,0
	jr c,2F
	ld a,4
2:	ld (pn_128),a
	ld a,b
	jp pn_speed

; The speed (A: 0 at 3.5 MHz, 1 at 7, 2 at 14: gf_fast): faster, cycles of 1 (gf_one) first;
; then the pictures' times
pn_speed:
	ld (gf_fast),a
	ld (gf_one),a
	xor a
	ld (gf_back),a
	ld (gf_three),a
	ld (gf_late),a
	ld (gf_before),a
	dec a				; (the first late one alone)
	ld (gf_ok),a
; The pictures' times by the machine, the speed and the cycle (pn_tab): the wait before a
; picture (pic_at, pic_atb: from the frame's INT, after a cycle of 1's frame or a cycle of 2's
; first frame), an all black picture's padding (pd_pad: none faster than 3.5 MHz)
pn_waits:
	ld a,(gf_fast)
	or a
	jr z,1F
	cp 2
	ld a,24				; (14 MHz: cycles of 1 only)
	jr z,1F
	ld a,(gf_one)
	or a
	ld a,8
	jr nz,1F
	ld a,16
1:	ld hl,pn_128
	add a,(hl)
	ld e,a
	ld d,0
	ld hl,pn_tab
	add hl,de
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	ifndef PN_TWO_SCREENS
	ld (pic_at + 1),de
	endif
	ld (pn_at),de
	ld e,(hl)
	inc hl
	ld d,(hl)
	ifndef PN_TWO_SCREENS
	ld (pic_atb + 1),de
	endif
	ld hl,-PIC_SPRITE / 26
	ld a,(gf_one)
	or a
	jr z,3F
	ld hl,-PIC1_LINE / 26
	ld (pn_lw),hl
	ld hl,-PIC1_SPRITE / 26
	ld a,(gf_fast)
	cp 2
	jr z,4F
	ld a,(pn_128)
	or a
	jr z,3F
	ld hl,-PIC1_128_LINE / 26
	ld (pn_lw),hl
	ld hl,-PIC1_128_SPRITE / 26
	jr 3F
4:
	ld hl,-PIC4_LINE / 26
	ld (pn_lw),hl
	ld hl,-PIC4_SPRITE / 26
3:
	ifndef PN_TWO_SCREENS
	ld (pic_spr + 1),hl
	endif
	ld hl,PIC_BLACK_PAD / 26
	ld a,(gf_fast)
	or a
	jr z,2F
	ld hl,1
2:
	ifndef PN_TWO_SCREENS
	ld (pd_pad + 1),hl
	endif
	ret
pn_tab:	dw (PIC_AT - PIC_BASE) / 26, (PIC_AT + PIC_BLACK - PIC_BASE) / 26
	dw (PIC_AT_128 - PIC_BASE) / 26, (PIC_AT_128 + PIC_BLACK - PIC_BASE) / 26
	dw (PIC1_AT - PIC_BASE) / 26, (PIC1_AT + PIC_BLACK - PIC_BASE) / 26
	dw (PIC1_128 - PIC_BASE) / 26, (PIC1_128 + PIC_BLACK - PIC_BASE) / 26
	dw (PIC2_AT - PIC_BASE) / 26, (PIC2_AT + PIC_BLACK - PIC_BASE) / 26
	dw (PIC2_AT - 7200 - PIC_BASE) / 26, (PIC2_AT - 7200 + PIC_BLACK - PIC_BASE) / 26
	dw (PIC4_AT - PIC_BASE) / 26, (PIC4_AT + PIC_BLACK - PIC_BASE) / 26
	dw (PIC4_AT - 14400 - PIC_BASE) / 26, (PIC4_AT - 14400 + PIC_BLACK - PIC_BASE) / 26

; Z: the speed to be measured again (a reset's frames 3 to 1, once a reset)
gf_calq:
	ld a,(gf_busy)
	or a
	jr nz,1F
	ld (gf_cal),a
	inc a
	ret
1:	cp 4
	jr nc,2F
	ld a,(gf_cal)
	or a
	ret nz
	inc a
	ld (gf_cal),a
	xor a
	ret
2:	or a
	ret

; The processor's speed again (in a reset, once; or faster, cycles of 2 late GF_LATE times
; running: the turbo may have been switched off): from an INT to the next, 35 ticks a count (3.5 MHz: ~2000,
; 7 MHz: ~4000), then the cycle from that INT (main_frame's .cycle: the game a frame later)
GF_LATE		equ 3
gf_speed:
	ld a,(gf_ns)
	inc a
	ld (gf_ns),a
	ei
	halt				; (irq: the interrupts off)
	xor a
	ld (ints),a
	ld hl,0
	ei
.count	inc hl
	ld a,(ints)
	or a
	jr z,.count
	ld a,h				; (under 256 counts: the first INT still held, faster than
	or a				; 3.5 MHz)
	jr nz,2F
	ld (ints),a
	ei
	jr .count
2:	ld de,-3000
	add hl,de
	ld a,0
	jr nc,1F
	inc a
	ld de,-4000
	add hl,de
	jr nc,1F
	inc a
1:	call pn_speed
	xor a
	ld (ints),a
	inc a
	ld (gf_due),a
	pop hl				; (gf_mode's return: main_frame's)
	jp main_frame.cycle


; The next cycle's frames (main_frame's, at its end; the interrupts off): 3 for GF_THREE cycles
; once one of 2 passed the INT it ends at (the game as quick as ever, the pictures fewer), the
; count again while the middle frame of 3 is done only after their second INT; else 2. One of
; 3 done before its second INT waits for it (the game never quicker than the Atari's)
GF_THREE	equ 16
gf_mode:
	di
	call gf_calq
	jp z,gf_speed
	ld a,(gf_fast)			; faster than 3.5 MHz: a cycle of 2 late if an INT came before
	or a				; its picture or it passed its second (GF_LATE running: the
	jr z,.slow			; speed again); GF_TWO of them, then cycles of 1 again
	ld hl,gf_late
	ld a,(gf_before)
	or a
	jr nz,.late
	ld a,(ints)
	cp 2
	jr nc,.late
	ifdef PN_TWO_SCREENS
	or a				; (done before its first INT, as one after a late cycle of 1
	jr nz,4F			; may be: waits for it, the game never quicker than the
	ei				; Atari's)
	halt				; (irq: the interrupts off again)
4:
	endif
	ld (hl),0
	ld hl,gf_two
	ifdef PN_TWO_SCREENS
	ld a,(hl)			; (GF_STAY: for good)
	cp GF_STAY
	ret z
	endif
	dec (hl)
	ret nz
	ld a,1
	ld (gf_one),a
	jp pn_waits
.late	ld a,(gf_n2)
	inc a
	ld (gf_n2),a
	inc (hl)
	ld a,(hl)
	cp GF_LATE
	jp nc,gf_speed
	ifdef PN_TWO_SCREENS
	ld a,(gf_two)
	cp GF_STAY
	ret z
	endif
	ld a,GF_TWO
	ld (gf_two),a
	ret
.slow	ld a,(gf_three)
	or a
	ld a,(ints)			; (2 frames: an INT since the picture, its second: passed)
	jr z,1F
	or a
	jr nz,3F
	ei
	halt				; (irq: the interrupts off again)
3:	ld a,(gf_fit)
1:	or a
	ld a,GF_THREE
	jr nz,2F
	ld a,(gf_three)
	or a
	ret z
	dec a
2:	ld (gf_three),a
	ret

	else
; The INT's table, I, the INT's JP to irq, the interrupts on (the 48K's: no speed measured;
; main48.asm's m48 then irq48)
int_init:
	ld hl,INT_TABLE
	ld de,INT_TABLE + 1
	ld bc,256
	ld (hl),high INT_AT
	ldir
	ld a,high INT_TABLE
	ld i,a
	ld hl,irq
	ld (INT_AT + 1),hl
	ei
	ret
	endif

; The game's part of the display alone (display_simple.asm: display's loop without the
; objects' sprites): the frame with no picture
collide:
	DS_LOOP 0
	include "ds_obj.asm"		; (display's: bank 0 in)
	ifdef PN_TWO_SCREENS
	include "sp_tank.asm"		; (render.asm's: bank 0 in only)
	endif
	ifdef PN_48K
	align RV_SLOT
rv_slots0:	ds ($10000 - $) / RV_SLOT * RV_SLOT	; (render48.asm: the lines' ring's)
RV_N0		equ ($ - rv_slots0) / RV_SLOT
	endif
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
	ifdef PN_TWO_SCREENS
pn_7ffd:	ds 1			; $7FFD's but the bank: ROM_48, the screen shown (8: B)
pic_show:	ds 1			; a picture drawn, to be shown at the next INT (main_frame)
pn_dirty_b:	ds 1			; the panel to be copied to B whole (pic_two.asm)
	endif
pic_phase:	ds 1			; the picture: PIC_NEED, PIC_READY
pn_blink:	ds 1			; the panel's colour blinking off (panel_colours' D: $FF none),
pn_needle:	ds 1			; the needle's clock drawn ($FF: none) (low: pn_reblink's,
					; char_put's, PL_BANK in)
	ifndef PN_NO_AY
ay_regs:	ds AYR			; ay_frame: the AY's tones (ay_out's order; sound_ay.asm)
ay_mask:	ds 1			; (ay_tones.asm's: the channels on the AY)
ay_ftab:	ds 2			; (ay_tones.asm: PAL's or NTSC's)
ay_fpal:	ds 256			; the AY's tones: N's fraction by AUDF (ay_tables)
	endif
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
	ifdef PN_48K			; (the 48K: the stack's room 128 bytes, 64 the most seen)
	ifndef PN_NO_AY
AY_NOISE_AT	equ $			; (the AY's noise's code: its image at the start's)
AN_ROOM48	equ 168
	ds AN_ROOM48
	endif
	assert $ <= STACK_TOP - 128
	else
	assert $ <= STACK_TOP - 256
	endif

; ------------------------------------------------------------------------------------------
; Bank 4's code (colour.asm): assembled past the program's place (unpack.asm: into bank 4;
; PN_RING_8000: right past it, for its other banks' images)
	ifndef PN_48K
	ifdef PN_RING_8000
	org code_end
	else
	org $A000
	endif
b4_image:
	disp B4_AT
	include "colour.asm"
	ent
	ifndef PN_RING_8000
ca_image:
	disp AT_CODE
	include "colour_a.asm"
	ent
ca_end:
	endif
sd_image:
	ifdef PN_SPR_MOVED
	disp SPR_DRAW_AT
	include "spr_draw.asm"
	ent
	endif
AY_NOISE_AT	equ ay_fntsc + 256	; (over the cartridge's 6502 code, not used: dk_tab after it)
AN_ROOM		equ 168
	ifdef PN_RING_8000
	assert an_end - an_image <= AN_ROOM
	endif
an_image:
	disp AY_NOISE_AT
	include "sound_ay_noise.asm"	; (there: bank 0 and page $8000 full)
an_end:
	ent
lt_image:
	disp LATE_AT
	include "render_late.asm"	; (render.asm's, the start not running it)
	ifdef PN_GLYPH_BANK0		; (the 128K's: bank 0 and page $8000's code full)
	include "panel_colours.asm"
	include "panel_reblink.asm"
	endif
lt_late_end:
	ent
lt_end:
b4_end:
	ifdef PN_SPR_PLAIN
sp_image:				; (bank 7's: unpack.asm)
	disp SPR_DRAW_AT
	include "spr_plain.asm"
	ifdef PN_RING_8000
AT_CODE:				; (PN_RING_8000) the colours' code, their blocks past it
	include "colour_a.asm"
at_rows:				; (at_make_rows' made at the start else) the colours' rows 2-19
K = 0					; as the river's (pp_make's): LD SP, the row's end; LD IY, the
	dup (CL_END - CL_TOP) / 8	; next (past the last: pd_rows); JP (HL)
	db $31
	dw $5800 + 32 * CL_TOP / 8 + 31 + 32 * K
	db $FD, $21
	if K == (CL_END - CL_TOP) / 8 - 1
	dw pd_rows
	else
	dw at_rows + 8 * (K + 1)
	endif
	db $E9
K = K + 1
	edup
	ifdef PN_TWO_SCREENS
at_rows_b:				; the same for screen B (bank 7 at $C000: pic_draw7 picks)
K = 0
	dup (CL_END - CL_TOP) / 8
	db $31
	dw $D800 + 32 * CL_TOP / 8 + 31 + 32 * K
	db $FD, $21
	if K == (CL_END - CL_TOP) / 8 - 1
	dw pd_rows
	else
	dw at_rows_b + 8 * (K + 1)
	endif
	db $E9
K = K + 1
	edup
	include "pic_two.asm"
	endif
AT_SLOTS:				; (32 blocks' rows' code: at_init_slots' at the start)
	assert AT_SLOTS + 32 * AT_SLOT <= $10000
	endif
	ent
sp_end:
	assert spr_draw7_end <= $10000 && sp_end <= $C000
	endif
	ifdef PN_RING_8000
lm_image:				; (bank 4's: unpack.asm) the line builder but its code's makers
	disp LM_AT
	include "lm_rl.asm"
	include "lm_drot.asm"
	include "lm_runs.asm"
	include "lm_draw.asm"
	include "late_cq.asm"
	include "late_deco.asm"
	include "lm_emit.asm"
	include "late_emit.asm"
	align 256
	include "lm_tables.asm"
lm_late_end:
	ent
lm_end:
LM_AT		equ $C000
cq_road		equ (lm_late_end + 255) & $FF00	; (PN_RING_8000: bank 4's, past the line builder;
dk_tab		equ cq_road + 12 * 256		; cq_roads', dk_gen's: DK_BUILD's)
DK_BUILD	equ $A700
	assert dk_tab + 256 <= B4_AT && lm_end <= $C000
	display "bank 4's line builder: ",LM_AT,"-",lm_late_end
p3_image:				; (bank 3's: unpack.asm) the panel's code by its glyphs
	disp P3_AT
	include "panel_put.asm"
p3_late_end:
	ent
p3_end:
P3_AT		equ pn_wofont + 64 * 16
	assert p3_late_end <= $10000 && p3_end <= $C000
	endif
LT_FROM		equ B4_AT + lt_image - b4_image
	ifndef PN_RING_8000
	assert lt_late_end <= sd_rlo
	endif
	ifndef PN_RING_8000
	assert lt_late_end <= INT_TABLE && INT_TABLE + 257 <= sd_rlo
	else
	assert INT_TABLE + 257 <= rl_mask2
	endif
	display "late code end: ",lt_late_end
	assert an_end <= dk_tab
AN_FROM		equ B4_AT + an_image - b4_image
	ifdef PN_SPR_MOVED
AT_CODE		equ spr_draw_end	; (colour_a.asm's place, past spr_draw)
	else
	ifndef PN_RING_8000
AT_CODE		equ $A000		; (spr_draw in bank 7: spr_plain.asm)
	endif
	endif
	ifndef PN_RING_8000
AT_CA_FROM	equ B4_AT + ca_image - b4_image
	endif
SD_FROM		equ B4_AT + sd_image - b4_image
	ifdef PN_RING_8000
sd_rlo		equ $FFFF		; (PN_RING_8000: none, spr_draw7 works its rows out)
	else
sd_rlo		equ $9E00		; spr_draw's: a row's first byte's low, high (+ 256; past the
					; program's end, colour.asm's at_install)
	endif
	ifndef PN_RING_8000
at_rows		equ AT_CODE + ca_end - ca_image
	assert at_rows + 8 * (CL_END - CL_TOP) / 8 <= AT_END
	endif
	display "bank 4 code: ",b4_end - b4_image
	assert b4_end - b4_image <= $10000 - B4_AT
	endif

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
	ifdef PN_48K
	savebin "build/pn_page4.bin",$C000,$1000	; (none: bank 4 not seen on the 48K)
	savebin "build/pn_z48a.bin",$A000,$148D	; ($A000-$B48C: the check puts it over the
						; cartridge's 6502 code)
	else
	savebin "build/pn_page4.bin",b4_image,$1000
	endif
	ifdef PN_SPR_PLAIN
	ifndef PN_48K
	savebin "build/pn_page7.bin",sp_image,sp_end - sp_image
	endif
	endif
	ifdef PN_RING_8000
	savebin "build/pn_bank3_C800.bin",p3_image,p3_end - p3_image
	savebin "build/pn_bank4_C000.bin",lm_image,lm_end - lm_image
	endif
	else
	include "unpack.asm"		; (build/pn_packed.bin, tools/mktrd.py's RIVERRAI.C)
	endif
