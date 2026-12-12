; The macros all three ports share
	macro TM_COLOUR c
	ld a,(tm_show)			; (off: no call, the frame's time as without it)
	or a
	jr z,.tm_off
	ld a,c
	call tm_colour			; (game.asm)
.tm_off
	endm

; The line's 8 numbers (spans.asm, at span_top: eg_e1-eg_s4, bg_e1-bg_s4) into rl_n (the
; Pentagon's and TS-Conf's render_line); HL left at the first's
	macro RL_N
	ld a,(span_top)
	ld l,a
	ld h,high eg_e1
	ld de,rl_n
	rept 8
	ld a,(hl)
	ld (de),a
	inc h
	inc e
	endr
	assert bg_e1 == eg_s4 + 256 && high rl_n == high (rl_n + 7)
	endm

; The start: the random numbers as the last run's (rnd_init)
	macro RND_START
	ld hl,(rnd_init)
	ld (rnd_state),hl
	ld a,(rnd_init + 2)
	ld (rnd_state + 2),a
	endm

; The restart: no game running, waiting or over (A 0)
	macro RESTART_CLEAR
	ld (busy),a
	ld (resume),a
	ld (game_over_text),a
	ld (vbi_before),a
	endm

; clear_layer2_page's start: none in the reset's first frame (l2_wait: its picture is still
; being shown); on at 1
	macro L2_WAIT
	ld hl,l2_wait
	ld a,(hl)
	or a
	jr z,1F
	ld (hl),0
	ret
1:
	endm

; A frame's start (the Next's and TS-Conf's main_frame, after show_scroll): the colours as
; this frame's display sees them, the keys
	macro SHOW_FRAME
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
	endm

; The panel's characters panel_put listed (pf_dirty, pf_dirty_n of them; 60 or more: all), each
; by the port's routine ch (A its place); none: to skip (the Next's and TS-Conf's)
	macro PF_DIRTY ch, skip
	ld a,(pf_dirty_n)
	or a
	jr z,skip
	cp 60
	jr c,.list
	ld b,60				; all
	ld e,0
.all	ld a,e
	push de
	push bc
	call ch
	pop bc
	pop de
	inc e
	djnz .all
	jr .panel_end
.list	ld b,a
	ld de,pf_dirty
.l	ld a,(de)
	inc de
	push de
	push bc
	call ch
	pop bc
	pop de
	djnz .l
.panel_end
	xor a
	ld (pf_dirty_n),a
	endm

; HL = X0, the scrolling line's first dot: 16 TEXT_LO + 38 - 2 FINE_SCROLL (the first character
; 38 - 2 x fine dots left of the screen)
	macro TEXT_X0
	ld a,(TEXT_LO)
	ld l,a
	ld h,0
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld a,(FINE_SCROLL)
	add a,a
	neg
	add a,38
	ld e,a
	ld d,0
	add hl,de
	endm

; Into 3.5 MHz (the Next's pn_frame, TS-Conf's Covox's): the AYs quiet, the noise's period 31,
; every register put out, then the Pentagon's sound on the first AY (module pn: ay_one.asm)
	macro PN_ENTER
	call ay_off			; (the first left selected)
	ld bc,$FFFD
	ld a,6
	out (c),a
	ld b,$BF
	ld a,31
	out (c),a
	call pn.ay_resend
	jp pn.ay_frame
	endm

; ay_out's first chip ($FF): registers 2-5, 7, 9, 10 from (HL) on
	macro AY_FIRST
	ld a,$FF			; the first chip
	out (c),a
	AY_OUT 2
	AY_OUT 3
	AY_OUT 4
	AY_OUT 5
	AY_OUT 7
	AY_OUT 9
	AY_OUT 10
	endm

; The samples' makers' parts (the Next's pokey_frame, pokey_ring.asm's): HL = how far ahead of
; DE (where the samples are sent from) snd_w is in the ring; to .ahead if not past SND_LEAD
	macro SND_AHEAD
	ld hl,(snd_w)
	or a
	sbc hl,de
	ld a,h
	and 3
	ld h,a
	push hl				; more than the lead ever is: the samples' sender has passed them
	ld bc,SND_LEAD + 1
	sbc hl,bc
	pop hl
	jr c,.ahead
	endm

; HL samples this frame (SND_CAP at most): snd_n, and their ticks (snd_ticks)
	macro SND_N
	ld de,SND_CAP + 1
	push hl
	sbc hl,de
	pop hl
	jr c,.n
	ld hl,SND_CAP
.n	ld (snd_n),hl
	add hl,hl
	add hl,hl
	ld (snd_ticks),hl
	endm

; The frame's levels (snd_level: the changes' start) summed over its samples
	macro SND_SUM
	ld a,(snd_level)
	ld c,a
	ld hl,(snd_w)
	ld de,(snd_n)
	call snd_sum
	endm

; The next frame's from past them
	macro SND_W_NEXT
	ld hl,(snd_w)
	ld de,(snd_n)
	add hl,de
	ld a,h
	and 3
	or high SND_RING
	ld h,a
	ld (snd_w),hl
	endm

; The plane's bullet: D its first row (8 rows from bulletY; not above $1C), E its position;
; none (bulletY 1): to skip
	macro BULLET_DE skip
	ld a,(BULLET_Y)
	dec a
	jr z,skip
	cp $1B
	jr nc,2F
	ld a,$1B
2:	inc a
	ld d,a
	ld a,(PLANE_X)
	add a,4
	ld e,a
	endm
	include "tables.inc"		; (the page-sized tables' groups)

; The samples' makers' channels (the Next's pokey_frame, pokey_ring.asm's): each one's changes
; into the ring (pk_channel), or its level (C: the volume's; 5 ticks or less, too high to
; sample: half of it) into snd_level. The Next's: those on the AY (ay_skip) not here, the
; level the volume x the frame's gain (snd_gain); else the pure tones (the AYs') not here, the
; level the volume x 2 (half pk_channel's x 4), x 2 again when volume only
	macro SND_CHANNELS
	ld ix,snd_ch
	ld iy,pokey_audf
	ld b,4
.ch	push bc
	ifdef NEXTBUILD
	ld a,(ay_skip)
	rrca
	ld (ay_skip),a
	jr c,.next
	else
	ld a,(iy+4)
	and $F0
	cp $A0
	jr z,.next
	cp $E0
	jr z,.next
	endif
	ld a,(iy+4)			; AUDC
	and $0F
	jr z,.next			; volume 0: nothing to hear
	ifdef NEXTBUILD
	ld d,a
	ld a,(snd_gain)
	ld e,a
	mul d,e
	ld c,e
	else
	add a,a
	ld c,a
	endif
	bit 4,(iy+4)
	jr nz,.full			; volume only: the volume all the time
	ld a,(iy+0)
	cp 5
	jr nc,.pulses
	ld a,c
	ifdef NEXTBUILD
	srl a
	endif
	jr .level
.full	ld a,c
	ifndef NEXTBUILD
	add a,a
	endif
.level	ld hl,snd_level
	add a,(hl)
	ld (hl),a
	jr .next
.pulses	push iy
	call pk_channel
	pop iy
.next	ld de,CH_SIZE
	add ix,de
	inc iy
	pop bc
	djnz .ch
	endm
