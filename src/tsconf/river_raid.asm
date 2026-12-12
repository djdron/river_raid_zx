; River Raid for TS-Conf. The attract mode, then the game with START, as the Next's game runs
; them (game.asm, play.asm, display.asm, river_gen.asm: the same code), shown the TS-Conf's
; way: the river in the 16-colour mode (320x240), a line of 256 bytes a row, scrolled by the
; hardware (GYOFFS); one palette: each line's bank drawn in its own colour's entry (render.asm:
; the two greens, the bridge's road colours, as the C++ port's lineBank); the objects and players
; as sprites (sprites.asm); the panel's characters on tile layer 1 (panel_ts.asm); tile
; layer 0 black above the river and the panel's grey under it. The sound on a General
; Sound (sound_gs.asm, gs/), else on the Covox (sound_covox.asm) with its pure tones on the
; AYs (sound_ay.asm); the AYs quiet at the start (ay_off).
;
; Memory (16K windows, the board's pages):
;   $0000-$3FFF  the Atari's RAM (ATARI_PAGE)
;   $4000-$7FFF  the runs of the river's lines at $4000 (SPANS) and buffers at $6000
;                (WORK_PAGE); render_line puts a page of the picture here while it draws
;   $8000-$BFFF  the program at $8000, the cartridge at $A000 (CODE_PAGE)
;   $C000-$FFFF  the program at $C000, buffers and the stack at $E000 (HIGH_PAGE)
; The picture: pages VID_PAGE.. (512 lines of 512 bytes, 320 of each shown); the tile map
; (TMAP_PAGE) and the tile's dots (TGFX_PAGE).
;
; Build: make (src/tsconf/Makefile): build/river_raid.spg (-DSPG), for Wild Commander: the program
; finds River_Raid.rom on the SD card itself (load_rom.asm); make sna: build/river_raid.sna, a
; 128K snapshot with the cartridge in (your ROM, ../rom/River_Raid.rom: -DROM_FILE); with
; -DTEST the pages for tscheck (build/ts_page2.bin, ts_page6.bin), which puts the cartridge
; at $A000 and starts the program at $8000.

	device zxspectrum128
	define TSBUILD		; (the code in src/ shared with the Next: its TS-Conf parts)

	include "vars.inc"


; T: the border's colour for the part of the frame that follows, while tm_show is on (A and the
; flags spent): a CRAM entry (BORDER), the needle's group's free ones from 2 (tm_cram; the
; Next's colours)
TM_IDLE		equ 0			; black: the work done, waiting for the next frame
TM_APPLY	equ 11 * 16 + 2		; orange: apply (the frame goes live)
TM_PREPARE	equ 11 * 16 + 3		; grey: prepare (and clear_layer2_page during a reset)
TM_DISPLAY	equ 11 * 16 + 4		; red: display (the objects' schedule, the collisions)
TM_SPRITES	equ 11 * 16 + 5		; yellow: build_sprites (the sprites)
TM_LOGIC	equ 11 * 16 + 6		; blue: main_loop (the game logic)
TM_RIVER	equ 11 * 16 + 7		; magenta: push_line (a new river line, inside main_loop)
TM_VBI		equ 11 * 16 + 8		; white: vbi
TM_SOUND	equ 11 * 16 + 9		; cyan: snd_frame (the sound)
TM_PANEL	equ 11 * 16 + 10	; green: panel_draw (the panel's characters, after apply)
	macro TM_COLOUR c
	ld a,(tm_show)			; (off: no call, the frame's time as without it)
	or a
	jr z,.tm_off
	ld a,c
	call tm_colour			; (game.asm)
.tm_off
	endm

; The board's ports
VCONFIG		equ $00AF
VPAGE		equ $01AF
GYOFFSL		equ $04AF
GYOFFSH		equ $05AF
TSCONFIG	equ $06AF
PALSEL		equ $07AF
PAGE0		equ $10AF
PAGE1		equ $11AF
PAGE2		equ $12AF
PAGE3		equ $13AF
FMADDR		equ $15AF
BORDER		equ $0FAF
TMPAGE		equ $16AF
T0GPAGE		equ $17AF
DMASADDRL	equ $1AAF
DMASADDRH	equ $1BAF
DMASADDRX	equ $1CAF
DMADADDRL	equ $1DAF
DMADADDRH	equ $1EAF
DMADADDRX	equ $1FAF
SYSCONFIG	equ $20AF
MEMCONFIG	equ $21AF
HSINT		equ $22AF
VSINTL		equ $23AF
GXOFFSL		equ $02AF
GXOFFSH		equ $03AF
VSINTH		equ $24AF
DMALEN		equ $26AF
DMACTRL		equ $27AF
DMANUM		equ $28AF
INTMASK		equ $2AAF
T0XOFFSL	equ $40AF
T0XOFFSH	equ $41AF
T0YOFFSL	equ $42AF
T0YOFFSH	equ $43AF
T1XOFFSL	equ $44AF
T1XOFFSH	equ $45AF
T1YOFFSL	equ $46AF
T1YOFFSH	equ $47AF
T1GPAGE		equ $18AF

ATARI_PAGE	equ 1			; (the program's pages: those a 128K snapshot maps at
WORK_PAGE	equ 5			; the start, WORK_PAGE, CODE_PAGE and HIGH_PAGE)
CODE_PAGE	equ 2
HIGH_PAGE	equ 6
TMAP_PAGE	equ 7
TGFX_PAGE_	equ 8
INIT_PAGE	equ 3			; the start's work (sprite_pics.asm), at $0000 while it runs
TGFX_PAGE	equ TGFX_PAGE_		; (T0GPAGE, T1GPAGE: a multiple of 8)
VID_PAGE	equ 32			; (VPAGE: a multiple of 16) 16 pages, 512 lines
L2_PAGES	equ 2			; the picture cleared in two halves (DMA, clear_layer2_page)
RIVER_LINES	equ 160
RIVER_TOP	equ 24			; the screen's row of the river's top line (of 240)
	assert RIVER_TOP % 8 == 0 && (RIVER_TOP + RIVER_LINES) % 8 == 0
; The frame INT's lines (VSINT): line 0 is the one after the last of the 288 the border
; frame has; the 240 rows start 56 lines on (32 to the border's top, 24 more to the rows).
; Each INT comes at the right border of the line before the one it is for (HSINT), so its
; colour is there before that line's dots.
INT_X		equ 208			; HSINT: 416 dots from the line's blanking (x 384 + 32)
ROW_LINE	equ 56 - 1		; VSINT for screen row r: ROW_LINE + r
FRAME_LINE	equ ROW_LINE + 241		; the frame's work starts: below the panel (9 bits)
EV_T1X		equ 1			; the INT's events: T1XOFFS (the scrolling line's X),
EV_END		equ $FF			; the frame's INT after them
BANK_COLS	equ 8			; the bank's colours at most: entries 1, 9-15
PAL_RIVER	equ $40			; PALSEL: the river's palette (CRAM group 0: 1 and 9-15 the
PAL_BLACK	equ $41			; bank's colours, 2 the edge, 3 the water), or one black
					; (group 1: the picture being cleared, the colours off);
					; tile layer 1's groups 4-7 (the panel's characters)
DECO_MAX	equ 6			; decorations at once (sprites.asm: spr_deco, 2 entries each)
DECO_SIZE	equ 2 * 6
SGPAGE_REG	equ $19AF
CRAM_SHADOW	equ $E000		; the FM window's 512 bytes of CRAM, then the SFILE's 512
SFILE_SHADOW	equ CRAM_SHADOW + $200	; (the writes go on to
					; the memory under it too: a page of its own)
SPANS		equ $4000		; (WORK_PAGE) free: load_rom's buffer at the start


	mmu 2,CODE_PAGE
	org $8000
entry:	jp start
	dw line_done			; for the checks: where a river line is ready,
	dw frame_done			; where a frame has been worked out,
	dw apply_done			; and where it has gone live
rnd_init:
	db $01,$00,$00			; POKEY's counter at the first read (the checks set it)
in_stick:	db $0F,$0F		; the controls of the frame (the checks set them)
in_trig:	db 0
in_console:	db 0
in_key:		db 0
tv_init:	db 1			; 1 PAL (50 Hz): TS-Conf's frame
rnd_feed_on:	db 0			; test builds: RANDOM as the checks give it (random_read)
rnd_feed:	db 0
rnd_feed_reads:	db 0
	ifdef TEST
start_bridges_hi: db 0			; the starting bridge's hundreds and thousands, BCD
test_ghost_on:	db 0
ob_miss:	dw 0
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
	ld a,(PLANE_X)			; and over the playfield (X 33-215: the display sees its box
	cp 33				; inside clocks 32-223; the C++ port's ghost)
	jr nc,1F
	ld a,33
1:	cp 216
	jr c,1F
	ld a,215
1:	ld (PLANE_X),a
	ret
	endif

start:
	di
	ld sp,STACK_TOP
	ld bc,SYSCONFIG			; 14 MHz, the cache on
	ld a,$06
	out (c),a
	ld bc,MEMCONFIG			; window 0: RAM, the page PAGE0 names, written
	ld a,$0E
	out (c),a
	ld bc,PAGE0			; the start's work at $0000 (the Atari's RAM after it)
	ld a,INIT_PAGE
	out (c),a
	inc b
	ld a,WORK_PAGE
	out (c),a
	inc b
	ld a,CODE_PAGE
	out (c),a
	inc b
	ld a,HIGH_PAGE
	out (c),a
	call screen_black		; nothing shown while the start works
	ifdef SPG
	call load_rom			; the cartridge from the SD card
	endif
	call init_tables
	call init_video
	call obj_pics			; the sprites' pictures
	call pl_pics
	call panel_pics
	call deco_pics
	xor a
	ld (cv_on),a
	call gs_load			; the General Sound's program, if there is one
	ld a,(gs_on)
	or a
	call z,covox_init		; else the Covox's samples: the 17-bit counter, the tables
	call ay_tables			; the AYs' tones (either way)
	ld bc,PAGE0
	ld a,ATARI_PAGE
	out (c),a
	call panel_init			; the panel: its character sets, colours
	call ay_off
	ld hl,(rnd_init)
	ld (rnd_state),hl
	ld a,(rnd_init + 2)
	ld (rnd_state + 2),a
	ld a,(tv_init)
	ld (tv_pal),a
	xor a
	ld (tm_show),a
	ld (tm_keys),a
	ld (spd_keys),a
	ld a,2				; 14 MHz (as the SYSCONFIG above)
	ld (cpu_spd),a
	call tm_cram
	ld a,high int_vectors		; IM 2: the frame INT's vector at int_vectors + $FF
	ld i,a
	im 2
; The machine switched on: everything from the start
restart:
	ld sp,STACK_TOP
	di
	call tv_setup
	ld a,L2_PAGES			; the picture black
	ld (l2_clear),a
	xor a
	ld (l2_wait),a
.cl2	call clear_layer2_page
	ld a,(l2_clear)
	or a
	jr nz,.cl2
	call dma_wait
	ld hl,0
	ld (scroll),hl
	xor a
	ld (busy),a
	ld (resume),a
	ld (game_over_text),a
	ld (vbi_before),a
	ld (frame_flag),a
	ld hl,ev_none
	ld (ev_ptr),hl
	ld (ap_list),hl
	ld a,PAL_RIVER			; (the frame INT puts it in till apply's)
	ld (ap_pal),a
	call deco_clear			; no decoration
	ld hl,FRAME_LINE
	call vsint_set
	ld a,1				; the frame INT
	ld bc,INTMASK
	out (c),a
	ei
	ld a,(cv_on)			; on the Covox the samples' line INT, from a frame's INT on
	or a				; however long the start took
	call nz,wait_frame
	ld a,(cv_on)
	or a
	call nz,cvx_start
	call start_attract		; frame 0: the attract mode starts, its first line
	call panel_frame		; its panel, all of it drawn before the first frame
	call panel_draw
main_frame:
	ld hl,(scroll)			; the screen as this frame's display sees it
	ld (show_scroll),hl
	ld a,(colour_edge)
	ld (show_edge),a
	ld a,(colour_water)
	ld (show_water),a
	ld a,(colour_bank)
	ld (show_bank),a
	ld a,(PLAYER)
	ld (show_player),a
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
	TM_COLOUR TM_SPRITES
	call build_sprites
	TM_COLOUR TM_LOGIC
	call main_loop
	TM_COLOUR TM_VBI
	call vbi
	jr .done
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
.done	TM_COLOUR TM_IDLE		; T: the work done (the border shows the parts in their
frame_done:				; colours: TM_*)
	call wait_frame
	TM_COLOUR TM_APPLY
	call apply
apply_done:
	TM_COLOUR TM_PANEL		; the panel's characters (after the INT's events are set),
	call panel_draw			; before the beam is there (its map is the one shown: at
panel_done:				; 3.5 MHz the Covox's sound would take it past)
	TM_COLOUR TM_SOUND		; the sound of the frame now shown, as the General Sound
	call snd_frame			; makes it when apply sends it the registers (sound_gs.asm,
	jp main_frame			; sound_covox.asm)

; The next frame INT below the river (frame_flag, irq): one that came during the work (a late
; frame) is too late for apply (the picture's top already shown), so the one after it, as the
; Next's wait for its line. HALT: other INTs (the events) wake it too; the frame's coming after
; the test but before the HALT would leave it waiting past it, so then the frame's INT sends it
; back to the test (irq.frame: its return address)
	if low ($ + 4) > $FA		; (wf_test to its JR in one page: padded past it if not)
	ds 256 - low $
	endif
wait_frame:
	xor a
	ld (frame_flag),a
wf_test	ld a,(frame_flag)
	or a
	ret nz
	halt
	jr wf_test
	assert high wf_test == high (wf_test + 5)

; The frame INT and the events of the frame (ev_ptr): each event its kind, the VSINT line of
; the next one (2 bytes), its data (2): EV_T1X T1XOFFS (the scrolling line's X); EV_END: the
; frame's INT (FRAME_LINE). The INT is a pulse of 32 ticks, lost under DI. The ports first
; (latched for the line after the next: at 3.5 MHz just in time), then the next one's VSINT
; (far).
irq:
	push af
	push hl
	push bc
	ld hl,(ev_ptr)
	ld a,(hl)
	inc hl
	dec a
	jr nz,.frame
	push hl				; EV_T1X
	inc hl
	inc hl
	ld a,(hl)
	ld bc,T1XOFFSL
	out (c),a
	inc hl
	inc b
	ld a,(hl)
	out (c),a
	pop hl
	ld bc,VSINTL			; the next one's line
	ld a,(hl)
	out (c),a
	inc hl
	inc b
	ld a,(hl)
	out (c),a
	inc hl
	inc hl
	inc hl
	ld (ev_ptr),hl
	ei
	pop bc
	pop hl
	pop af
	ret
.frame	ld a,1				; EV_END: the frame (wait_frame); the picture's registers and
	ld (frame_flag),a		; the events as apply left them, again from the top: a frame
	ld hl,6				; late (its apply not yet done) shows the last one again, as
	add hl,sp			; the Next's copper (else the panel's picture from the top,
	ld a,(hl)			; the bank's colours not changed); wait_frame sent back to
	sub low (wf_test + 3)		; its test if it is past it (OR A, RET NZ or the HALT next)
	cp 3
	jr nc,1F
	inc hl
	ld a,(hl)
	cp high wf_test
	dec hl
	jr nz,1F
	ld (hl),low wf_test
1:	push de
	ld hl,(ap_scroll)
	call river_regs
	ld bc,PALSEL
	ld a,(ap_pal)
	out (c),a
	ld hl,(ap_list)
	call ev_go
	pop de
	pop bc
	pop hl
	pop af
	ei
	ret

; The river's picture from the top (apply; again at a late frame's INT): GYOFFS HL; tile
; layer 1's X the panel's
river_regs:
	ld bc,GYOFFSL
	out (c),l
	inc b
	out (c),h
	ld bc,T1XOFFSL
	ld a,T1_PANEL_X
	out (c),a
	inc b
	xor a
	out (c),a
	ret

; The events from list HL (its first 5 bytes: 1, the first event's line, 2): ev_ptr, the INT
; at that line
ev_go:
	inc hl
	ld e,(hl)
	inc hl
	ld d,(hl)
	inc hl
	inc hl
	inc hl
	ld (ev_ptr),hl
	ex de,hl

; The frame INT at line HL (9 bits): VSINT
vsint_set:
	ld bc,VSINTL
	out (c),l
	inc b
	ld a,h
	and 1
	out (c),a
	ret

; At the frame's start (below the river): the scroll, the playfield's colours (the edge and the
; water; all black while the picture is being cleared, from the reset's second frame, and while
; the colours are off), the panel's events
apply:
	ld hl,(show_scroll)		; the river's picture again from the top, the panel's (its
	ld (ap_scroll),hl		; INT's) after it
	call river_regs
	call snd_out			; the frame's sound: the General Sound's registers
	call panel_frame
	ld hl,(pf_gx)			; the panel's event: the scrolling line's X (read by its
	ld (ev_panel + 8),hl		; INT, after this frame's apply)
	ld a,(shell_colour)		; the shell's colour (and the helicopter missile's); CRAM
					; and the SFILE: the FM window, always on
	ld l,a
	ld h,high palette_lo
	ld a,(hl)
	ld (CRAM_SHADOW + 2 * (SHELL_PAL * 16 + 1)),a
	inc h
	ld a,(hl)
	ld (CRAM_SHADOW + 2 * (SHELL_PAL * 16 + 1) + 1),a
	ld a,(show_player)		; the plane's: COLPM2 (B542)
	or a
	ld l,$1E
	jr z,1F
	ld l,$8E
1:	dec h
	ld a,(hl)
	ld (CRAM_SHADOW + 2 * (PLANE_PAL * 16 + 1)),a
	inc h
	ld a,(hl)
	ld (CRAM_SHADOW + 2 * (PLANE_PAL * 16 + 1) + 1),a
	call sfile_put			; the sprites
	ld a,(show_edge)		; the edge and the water this frame
	ld e,a
	ld a,(show_water)
	ld d,a
	ld c,PAL_RIVER
	ld a,(l2_wait)
	or a
	jr nz,1F
	ld a,(l2_clear)
	or a
	jr z,1F
	ld c,PAL_BLACK			; the picture being cleared: black
1:	ld a,(show_bank)		; the colours off (B101): black
	or a
	jr nz,2F
	ld c,PAL_BLACK
2:	ld a,c
	ld bc,PALSEL
	out (c),a
	ld (ap_pal),a
	ld hl,CRAM_SHADOW + 4		; the river's palette: 2 the edge (E), 3 the water (D)
	ld b,high palette_lo
	ld c,e
	ld a,(bc)
	ld (hl),a
	inc l
	inc b
	ld a,(bc)
	ld (hl),a
	inc l
	dec b
	ld c,d
	ld a,(bc)
	ld (hl),a
	inc l
	inc b
	ld a,(bc)
	ld (hl),a
	ld hl,(CRAM_SHADOW + 4)		; the decorations' edge and water (DECO_PAL 2, 3): the
	ld de,(CRAM_SHADOW + 6)		; river's, black with its black palette
	ld a,(ap_pal)
	cp PAL_BLACK
	jr nz,1F
	ld hl,0
	ld d,h
	ld e,l
1:	ld (CRAM_SHADOW + 2 * (DECO_PAL * 16 + 2)),hl
	ld (CRAM_SHADOW + 2 * (DECO_PAL * 16 + 3)),de
	ld hl,ev_panel
	di
	ld (ap_list),hl
	call ev_go
	ei
	ret

; The SFILE: spr_list, always the same entries (sprites.asm), copied by the DMA (by the CPU
; through the FM window while the DMA is busy: a reset's clearing)
SFILE_BYTES	equ spr_end - spr_list
sfile_put:
	ld bc,DMACTRL
	in a,(c)
	rla
	jr c,.cpu
	ld bc,DMASADDRX			; from spr_list
	ld a,HIGH_PAGE
	out (c),a
	dec b
	ld a,high (spr_list - $C000)
	out (c),a
	dec b
	ld a,low spr_list
	out (c),a
	ld bc,DMADADDRX			; to the SFILE's start
	xor a
	out (c),a
	dec b
	out (c),a
	dec b
	out (c),a
	ld bc,DMANUM
	out (c),a
	ld bc,DMALEN			; its words, one burst
	ld a,SFILE_BYTES / 2 - 1
	out (c),a
	ld bc,DMACTRL			; RAM to the SFILE
	ld a,$85
	out (c),a
	ret
.cpu	ld hl,spr_list
	ld de,SFILE_SHADOW
	ld bc,SFILE_BYTES
	ldir
	ret
	assert SFILE_BYTES / 2 <= 256 && (spr_list & 1) == 0

; The DMA's work done
dma_wait:
	ld bc,DMACTRL
.w	in a,(c)
	rla
	jr c,.w
	ret

; Half of the picture cleared (256 lines of 160 bytes), while there are any left and the DMA is free
; (frames of the reset)
clear_layer2_page:
	ld hl,l2_wait			; (none in the reset's first frame: its picture is still
	ld a,(hl)			; being shown)
	or a
	jr z,1F
	ld (hl),0
	ret
1:	ld a,(l2_clear)
	or a
	ret z
	ld bc,DMACTRL
	in a,(c)
	rla
	ret c
	ld a,(l2_clear)
	dec a
	ld (l2_clear),a
	add a,a				; 4 pages a half
	add a,a
	add a,VID_PAGE
	ld bc,DMADADDRX
	out (c),a
	xor a
	dec b				; DMADADDRH
	out (c),a
	dec b				; DMADADDRL
	out (c),a
	ld bc,DMASADDRX			; the word filled with: dma_zero
	ld a,HIGH_PAGE
	out (c),a
	dec b
	ld a,high (dma_zero - $C000)
	out (c),a
	dec b
	ld a,low dma_zero
	out (c),a
	ld bc,DMALEN			; 80 words a line,
	ld a,79
	out (c),a
	ld bc,DMANUM			; 256 lines,
	ld a,255
	out (c),a
	ld bc,DMACTRL			; each from a 256-byte line's start: fill
	ld a,$14
	out (c),a
	ret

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
	inc h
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

; The standard's settings: PAL only (TS-Conf's frame is 50 Hz)
tv_setup:
	call hit_init			; (display_hits.asm)
	ld hl,random_columns_pal
	ld (rnd_cols),hl
	jp rnd_tables			; random_step's tables for the standard

; The screen black at once, whatever mode it was left in (Wild Commander's, the ZX screen in
; page 5, which the start writes its buffers into): CRAM all black (every mode's colours,
; the border's too) through the FM window, no sprites or tiles
screen_black:
	ld bc,TSCONFIG
	xor a
	out (c),a
	ld bc,BORDER
	out (c),a
	ld bc,FMADDR
	ld a,$10 | high CRAM_SHADOW >> 4
	out (c),a
	ld hl,CRAM_SHADOW
	ld de,CRAM_SHADOW + 1
	ld bc,$3FF
	ld (hl),0
	ldir
	ret

; The picture: 256 colours, 320x240, from VID_PAGE; tile layer 0 the black above the river
; and the panel's grey and black below it, tile layer 1 the panel's characters
; (panel_ts.asm); the frame INT; the colours
init_video:
	ld bc,VPAGE
	ld a,VID_PAGE
	out (c),a
	ld bc,VCONFIG			; 16 colours, 320x240
	ld a,$81
	out (c),a
	ld bc,GXOFFSL
	xor a
	out (c),a
	inc b
	out (c),a
	ld bc,PALSEL
	ld a,PAL_RIVER
	out (c),a
	ld bc,PAGE1			; the tile map (window 1 for now)
	ld a,TMAP_PAGE
	out (c),a
	ld hl,$4000
	ld de,$4001
	ld bc,$3FFF
	ld (hl),0
	ldir
	ld hl,$4000			; the map's rows (256 bytes: layer 0's 64 entries first):
	ld de,.map			; their tiles (tile 1 black, 2 the panel's grey, 3 a black
	ld b,30				; line then grey; colours $3E, $3F), 0 none
.row	ld a,(de)
	inc de
	or a
	jr z,.next
	push bc
	push hl
	ld b,40
.tile	ld (hl),a
	inc l
	ld (hl),$30
	inc l
	djnz .tile
	pop hl
	pop bc
.next	inc h
	djnz .row
	ld bc,PAGE1			; the tiles' dots (4 bytes a line, 256 bytes a line of the
	ld a,TGFX_PAGE			; page): tile N at 4 N
	out (c),a
	ld hl,$4000 + 4
	ld b,8
.gfx	ld a,$EE			; tile 1: colour 14
	call .four
	ld a,$FF			; tile 2: colour 15
	call .four
	ld a,b				; tile 3: line 0 colour 14, the others 15
	cp 8
	ld a,$EE
	jr z,1F
	ld a,$FF
1:	call .four
	ld l,4
	inc h
	djnz .gfx
	ld bc,PAGE1
	ld a,WORK_PAGE
	out (c),a
	ld bc,TMPAGE
	ld a,TMAP_PAGE
	out (c),a
	ld bc,T0GPAGE
	ld a,TGFX_PAGE
	out (c),a
	ld bc,T1GPAGE			; (layer 1's tiles: panel_init)
	out (c),a
	xor a
	ld bc,T0XOFFSL
	out (c),a
	inc b
	out (c),a
	inc b
	out (c),a
	inc b
	out (c),a
	inc b				; T1XOFFS: the panel's
	ld a,T1_PANEL_X
	out (c),a
	inc b
	xor a
	out (c),a
	inc b				; T1YOFFS
	ld a,T1_Y
	out (c),a
	inc b
	xor a
	out (c),a
	ld bc,SGPAGE_REG		; the sprites' pictures: SGPAGE's 128K cleared (DMA fill)
	ld a,SGPAGE
	out (c),a
	ld bc,DMADADDRX
	out (c),a
	xor a
	dec b
	out (c),a
	dec b
	out (c),a
	ld bc,DMASADDRX
	ld a,HIGH_PAGE
	out (c),a
	dec b
	ld a,high (dma_zero - $C000)
	out (c),a
	dec b
	ld a,low dma_zero
	out (c),a
	ld bc,DMALEN			; 256 words a burst, 256 of them
	ld a,255
	out (c),a
	ld bc,DMANUM
	out (c),a
	ld bc,DMACTRL
	ld a,$04
	out (c),a
	call dma_wait
	ld bc,TSCONFIG			; tile layers 0 and 1 and the sprites on
	ld a,$E0
	out (c),a
	ld bc,FMADDR			; the FM window at CRAM_SHADOW, on for good (nothing writes
	ld a,$10 | high CRAM_SHADOW >> 4	; to $E400-$E4FF, its registers: palette_lo there)
	out (c),a
	ld hl,CRAM_SHADOW		; CRAM black, and the SFILE: no sprite
	ld de,CRAM_SHADOW + 1
	ld bc,$3FF
	ld (hl),0
	ldir
	call bank_init			; the bank's colours in the river's palette (render.asm)
	ld a,TANK_PAL			; the tank's colour: black
	ld b,1
	ld e,0
	call cram_set
	ld bc,HSINT
	ld a,INT_X
	out (c),a
	ld bc,VSINTH
	xor a
	out (c),a
	ld bc,INTMASK			; the frame INT only
	ld a,1
	out (c),a
	ret
.four	ld (hl),a			; a tile's line: 4 bytes of A
	inc l
	ld (hl),a
	inc l
	ld (hl),a
	inc l
	ld (hl),a
	inc l
	ret
.map	db 1, 1, 1			; rows 0-23: black above the river
	ds 20				; the river
	db 3, 2, 2, 2, 2		; 184 black, 185-223 grey
	db 1, 1				; 224-239 black

	include "river_gen.asm"
	include "play.asm"
	include "sound.asm"
	include "sound_gs.asm"
	include "sound_ay.asm"
	module pn			; (at 3.5 MHz on the Covox: the Pentagon's sound on the first
	include "ay_one.asm"		; AY, sound_covox.asm's ay_frame35)
	endmodule
	include "panel.asm"
random_columns:
	display "page $8000 end: ",$
	assert $ <= $A000		; the cartridge from there

	mmu 3,HIGH_PAGE
	org $C000
	include "game.asm"
	include "display.asm"
	include "display_hits.asm"
	include "sprites.asm"
	include "panel_ts.asm"
	include "render.asm"		; (render.asm, display_objs.asm: from page $8000, room there)
	include "display_objs.asm"
	include "sound_covox.asm"

	display "page $C000 end: ",$
	assert $ <= CRAM_SHADOW

; ------------------------------------------------------------------------------------------
; Buffers and variables ($E000)
	org CRAM_SHADOW
	ds 1024
	align 256
palette_lo:				; Atari colour -> CRAM word: low bytes, then high
	include "palette_ts.inc"
	align 256
lfn_space:	ds 256			; load_rom's long names (at the start)
rnd_col16:	ds 3			; random_step's bit 16's column
; The INT's lists: 1 byte, the first event's line, 2 bytes; then the events (irq: the kind,
; the next one's line, the data)
ev_none:	db 0
		dw FRAME_LINE
		db 0, 0
		db EV_END
		dw FRAME_LINE
		db 0, 0
ev_panel:	db 0				; the panel's event: the scrolling line's X from its
		dw ROW_LINE + SCROLL_ROW - 2	; row (latched a line before, the tiles drawn a line
						; ahead: two)
		db 0, 0
		db EV_T1X
		dw FRAME_LINE
		dw 0
		db EV_END
		dw FRAME_LINE
		db 0, 0
bank_cols:	ds BANK_COLS		; bank_init: the bank's Atari colours, in their entries' order
bank_n:		ds 1			; how many
rl_colour:	ds 1			; line_bank: the line's bank colour
rl_sub:		ds 1			; line_bank: the bank's entry (both nibbles)
road_row:	ds 1			; the bridge's road row on the newest line (bit 7: none yet; $7E, $7F: past)
pf_gx:		ds 2			; panel_frame: the scrolling line's X (T1XOFFS)
pf_ring:	ds 1			; its text's first character in the ring
pf_pal:		ds 1			; .spr's palette (x 16)
pt_dot:		ds 1			; pt_set: a byte of two set dots,
pt_k:		ds 1			; the glyph's row in a tile's line 0
pp_needle:	ds 1			; the needle's picture, the logo's
pp_logo3:	ds 1
pp_logo2:	ds 1
ev_ptr:		ds 2			; the INT's next event
ap_list:	ds 2			; apply's: the events, the palette and scroll (the frame INT
ap_pal:		ds 1			; puts them again: a late frame)
ap_scroll:	ds 2
frame_flag:	ds 1			; the frame INT came
rl_page:	ds 1			; the picture's page of its line
rl_hi:		ds 1			; its line's place in the page (x 256)
rl_n:		ds 8			; the line's numbers (eg_*, bg_*)
	align 2
rl_word:	ds 2			; a run's value (twice) for the DMA's fill
dma_zero:	dw 0			; clear_layer2_page's fill
po_slot:	ds 1
po_type:	ds 1
po_x:		ds 1
po_facing:	ds 1
po_place:	ds 1
pt_width:	ds 1
scroll:		ds 2			; the picture's line at the screen's top (9 bits)
show_scroll:	ds 2
rnd_state:	ds 3
colour_bank:	ds 1			; the playfield's colours for the next frame (the VBI)
colour_edge:	ds 1
colour_water:	ds 1
show_edge:	ds 1			; and as this frame shows them
show_water:	ds 1
show_bank:	ds 1			; (0: the colours off)
show_player:	ds 1
pf_dirty_n:	ds 1			; the panel's positions changed (panel_put; 60: all)
pf_dirty:	ds 60			; which
logo_shown:	ds 1			; the logo's position this frame (before the VBI moves it)
game_over_text:	ds 1			; A3B4: "Game over" scrolls past
busy:		ds 1			; frames of sub $B0F1 still to come
resume:		ds 1			; what the main loop does after them
l2_clear:	ds 1			; halves of the picture still to clear
l2_wait:	ds 1			; the reset's first frame: the clearing waits a frame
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
cpu_spd:	ds 1			; CAPS + 3: the CPU, 2 14 MHz, 1 7, 0 3.5 (SYSCONFIG's bits 0-1)
spd_keys:	ds 1			; CAPS + 3 last frame
span_top:	ds 1			; the river's top line in the ring of the lines' numbers (spans.asm)
; the display without the DLI's cycles (display_simple.asm)
DS_EVENTS	equ 32
ds_counter:	ds 1
ds_current:	ds 1
ds_slip:	ds 1
ds_cut:		ds 1			; display: the object cut at the river's end (its rows seen past X's wrap; 0 none)
ds_rows:	ds 1
deco_new:	ds 1			; a decoration begun, its first row not yet drawn (deco_add),
deco_n:		ds 1			; the decorations shown,
deco_old:	ds 1			; the oldest's entries (sprites.asm)
deco_scroll:	ds 2			; the scroll the last frame showed (deco_frame)
dp_w:		ds 1			; deco_pics (at the start): the width,
dp_rows:	ds 1			; the rows,
dp_bitmap:	ds 2			; the bitmap,
dp_first:	ds 1			; a picture's first byte,
dp_n:		ds 1			; its bytes,
dp_row:		ds 1			; the row
	align 32
deco_pic:	ds 32			; the decorations' pictures by width (+ 16: the second)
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
; the sprites (sprites.asm)
	align 256
obj_pic:	ds 2 * 256		; the objects' pictures (+ palette in bit 7; 0 none): page +
					; mirrored, kind x 16 + type (obj_pics; ds_obj)
obj_head:	ds 256			; obj_lookup: by the shape byte's address, its first entry + 1
obj_e:		ds 3 * OBJ_ENTRIES	; the entries: colour byte's address, picture (+ palette),
					; the next with the same shape byte + 1
	align 256
pic_h:		ds PIC_MAX		; per picture: its YS (bits 3-1),
	align 256
pic_tn16_lo:	ds PIC_MAX		; its first tile at 16 dots across,
	align 256
pic_tn16_hi:	ds PIC_MAX
	align 256
pic_tn32_lo:	ds PIC_MAX		; 32,
	align 256
pic_tn32_hi:	ds PIC_MAX
	align 256
pic_tn64_lo:	ds PIC_MAX		; 64
	align 256
pic_tn64_hi:	ds PIC_MAX
	align 256			; (each part in one page: written through HL's low byte)
spr_list:				; the SFILE as apply puts it (sfile_put), its entries fixed:
spr_deco:	ds DECO_MAX * DECO_SIZE	; the decorations (sprites.asm: deco_add),
spr_obj:	ds SLOTS * SPR_SIZE	; the objects, by slot (ds_obj),
spr_pl:		ds 5 * SPR_SIZE		; the plane, its bullet, the tank, the missile, the shell,
	assert high spr_obj == high (spr_obj + (SLOTS + 5) * SPR_SIZE - 1)
		db 0, $40, 0, 0, 0, 0	; S0's end (LEAP),
spr_s1:		ds 3 * SPR_SIZE		; the needle and the logo (S1: panel_frame),
		db 0, $40, 0, 0, 0, 0	; its end
spr_end:
op_t:		ds 1			; obj_pics (at the start): the type,
op_k:		ds 1			; the kind,
op_s:		ds 1			; the top row's shape byte (low; $B9xx),
op_c:		ds 1			; its colour (low; $B7xx),
op_left:	ds 1			; the rows left,
op_rows:	ds 1
op_sp:		ds 2			; the next row's shape byte,
op_cp:		ds 2			; and colour,
op_p:		ds 1			; the next picture,
op_bank:	ds 1			; the palette (0 A, 1 B),
op_km:		ds 1			; the kind (+ 16 mirrored),
op_reach:	ds 16			; the kinds the type can have,
op_bankn:	ds 2			; the colours in each palette,
op_bankc:	ds 32			; and which (place 1-15 in each 16)
obj_count:	ds 1			; obj_lookup's entries
op_tab:		ds 2			; pl_pics: the shapes' pointers,
op_out:		ds 2			; the pictures' table,
op_buf:		ds 8			; rows of a missile
gfx_cx:		ds 2			; gfx_alloc: where the next picture goes,
gfx_cy:		ds 2
gfx_rh:		ds 1			; the lines' height so far,
gfx_x:		ds 2			; the picture's place
gfx_y:		ds 2
gfx_once:	ds 1			; gfx_row: one width only
pl_plane:	ds 10			; the plane's frames' pictures ($FF none)
pl_tank:	ds 8			; the tank's
pl_shell:	ds 7			; the shell's
pl_bullet:	ds 1			; the bullet's
pl_missile:	ds 1			; the helicopter missile's
pokey_audf:	ds 4			; what the sound driver wrote: AUDF1-4,
pokey_audc:	ds 4			; AUDC1-4
gs_on:		ds 1			; the General Sound plays it all (gs_load)
cv_on:		ds 1			; else the Covox does (covox_init)
cv_live:	ds 1			; the Covox's line INT on (cvx_start; off at 3.5 MHz)
ay_regs:	ds AYR			; ay_frame: the AYs' tones for apply (ay_out's order)
ay_ftab:	ds 2			; (ay_tones.asm: PAL's or NTSC's)
ay_mask:	ds 1			; (its tones: bit n - 1, channel n)
	module pn			; (ay_one.asm's: at 3.5 MHz the Pentagon's sound)
ay_regs:	ds AYR
ay_shown:	ds AYR
	endmodule
pn_live:	ds 1			; (sound_covox.asm's ay_frame35: on at 3.5 MHz)
cv_vars:				; the Covox's samples (pokey_ring.asm, as the General Sound's)
snd_ch:		ds 4 * CH_SIZE		; the channels' state
snd_w:		ds 2			; the ring: where this frame's samples go,
snd_n:		ds 2			; how many
snd_s31:	ds 1			; a pulse's steps of the 5-bit and 4-bit counters
snd_s15:	ds 1
snd_ticks:	ds 2			; the frame's ticks (4 a sample)
snd_level:	ds 1			; the level at its start
pk_d:		ds 1
pk_k:		ds 1
pk_kh:		ds 1
snd_frames:	ds 2			; the frames played,
snd_passed:	ds 2			; those the INT had passed the samples of
CV_VARS		equ $ - cv_vars
	ifdef SPG			; load_rom: the card, the volume, the walk
lr_lfn_buf	equ lfn_space		; (a long name: filled at the start)
lr_sp:		ds 2			; the stack at load_rom (lr_fail: from anywhere)
lr_part:	ds 4			; the volume's first sector,
lr_fat:		ds 4			; its FAT's,
lr_data:	ds 4			; its clusters' (cluster 2),
lr_root:	ds 4			; the root's cluster (FAT16: 0),
lr_rootlba:	ds 4			; FAT16: the root's area, its sectors
lr_rootsec:	ds 2
lr_spc:		ds 1			; sectors a cluster
lr_fat32:	ds 1
lr_hc:		ds 1			; the card takes block addresses
lr_dst:		ds 2
lr_fclus:	ds 4			; the file found: its first cluster, its size
lr_fsize:	ds 4
lr_depth:	ds 1
lr_lfn_ok:	ds 1			; a long name in lr_lfn_buf for the next entry
lr_loaded:	ds 1			; the walk's sector in the buffer
lr_state:				; the walk: the folder's first cluster,
lr_first:	ds 4
lr_cur:		ds 4			; the cluster, the sector, the sectors left in it,
lr_sec:		ds 4
lr_left:	ds 2
lr_off:		ds 2			; the entry's place in the sector,
lr_mode:	ds 1			; the files (0) or the folders (1),
lr_end:		ds 1			; the folder's end
LR_STATE	equ $ - lr_state
lr_saved:	ds LR_STATE * LR_DEPTH	; the walks put aside, by depth
	endif
	display "buffers end: ",$
	include "spans.asm"		; (from page $C000's code: room here)
	include "random.inc"		; (from page $8000: room here)
	module pn			; (ay_one.asm's ay_noise: no room in pages $8000, $C000)
	include "sound_ay_noise.asm"
	endmodule
	display "spans end: ",$
	assert $ <= SND_RING
	org SND_RING			; the Covox's ring (sound_covox.asm), the stack above it
	ds 1024
	assert int_vectors - $ >= 400
	assert $ <= int_vectors - 64	; (the stack below the vectors)
STACK_TOP	equ int_vectors - 2
	org $FE00
int_vectors:	ds $FD
		dw line_int		; the line INT's ($FD: the Covox's)
		dw irq			; the frame INT's ($FF)

; ------------------------------------------------------------------------------------------
; The start's work (INIT_PAGE at $0000 while it runs)
	mmu 0,INIT_PAGE
	org $0000
	include "sprite_pics.asm"
	include "gs_load.asm"
	ifdef SPG
	include "load_rom.asm"
	endif
	display "init page end: ",$
	assert $ <= $4000
init_end:

; ------------------------------------------------------------------------------------------
; The work page ($6000): buffers
	mmu 1,WORK_PAGE
	org $6000
G4_TAB		equ $6200 - 465		; pk_g4 (pokey_ring.asm): per state of the 5-bit and 4-bit
	org G4_TAB			; counters, twice (from $6200 on: 465 back)
g4_tab:		ds 2 * 465
	align 256
ov_exp2:	ds 2 * 256		; dh_obj: a byte's dots doubled (2 bytes: pages), and
ov_exp4:	ds 4 * 256		; quadrupled (4)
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
snd_tables:	ds 256			; the Covox's samples: POKEY's 5-bit counter at the ticks,
					; its 4-bit one at +$40, a bit's mask at +$80, the volume x
					; 0-3 at +$90 (pk_channel)
snd_mod15:	ds 256			; (AUDF + 1) mod 15, mod 31
snd_mod31:	ds 256
ay_fpal:	ds 256			; the AYs' tones: N's fraction by AUDF (ay_tables)
ay_fntsc:	ds 256
	display "work page end: ",$
	assert $ <= $7D00
	org $7D00			; the OS font, for panel_init (at the start)
	include "font.inc"
	assert $ <= $8000

	mmu 2,CODE_PAGE
	ifdef TEST
	savebin "build/ts_page2.bin",$8000,$4000
	mmu 3,HIGH_PAGE
	savebin "build/ts_page6.bin",$C000,$4000
	mmu 1,WORK_PAGE
	savebin "build/ts_page5.bin",$7C00,$400
	mmu 0,INIT_PAGE
	savebin "build/ts_page3.bin",$0000,$4000
	else
	ifdef SPG			; the blocks for tools/mkspg.py: the start's work (page 3),
	mmu 0,INIT_PAGE			; then page 4: the unpacker and pages 5, 2, 6 packed
	savebin "build/spg_page3.bin",$0000,(init_end + 511) & $FE00
	include "unpack.asm"
	else
	org $A000			; the cartridge
	incbin ROM_FILE,0,$2000
	mmu 1,WORK_PAGE
	mmu 3,HIGH_PAGE			; (the snapshot's $C000: 7FFD)
	savesna "build/river_raid.sna",start
	endif
	endif
