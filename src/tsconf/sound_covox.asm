; The Covox build (-DCOVOX: build/river_raid_covox.spg): POKEY's noises, explosions and the
; helicopter's missile as samples on the Covox (port $FB), the pure tones on the AYs
; (sound_ay.asm), as the Next plays them with its DAC. At 14 MHz only: at 7 and 3.5 MHz the
; AYs alone (the samples' INT is ~20% of a 14 MHz frame).
;
; The line INT (every line: 320 a frame, 16 000 a second) puts the ring's next sample out
; (line_int); a DDA steps the ring 253 times in 256 (15 812 a second: POKEY's PAL rate is
; 15 834). snd_frame makes each frame's samples from POKEY's registers (pokey_ring.asm, as
; the General Sound's program does), SND_LEAD ahead of where the INT is, with the 17-bit
; counter's page at $0000 meanwhile. The ring is in page 6 ($F800, under the stack), the
; INT's code here: neither is ever mapped out.

SND_RING	equ $F800		; 1024 bytes (2K-aligned: line_int wraps it with RES 2,H)
POLY_PAGE	equ 4			; POKEY's 17-bit counter (poly_make), at $0000 in
POLY17		equ $0000		; pokey_frame (the unpacker's page before)
SND_RP		equ line_int.p + 1	; where the INT is (its LD HL's operand)
SND_LEAD	equ 760			; samples ahead of the INT: 2.4 frames (as the Next)
SND_CAP		equ 700			; samples a frame at most
	assert 4 * SND_CAP < 4096	; (pk_channel's division: 12 bits)
SND_HOLD	equ 400			; past them, the last level held, when they are less than
SND_HOLD_PAST	equ 600			; this far ahead
DDA_STEP	equ 253			; the ring's steps in 256 INTs
CVX_PORT	equ $FB			; the Covox

CH_D		equ 0			; a channel's state: samples to its next pulse,
CH_F		equ 1			; the ticks past them (x 64),
CH_OUT		equ 2			; its output (0, 1),
CH_P31		equ 3			; where the 5-bit counter is, the 4-bit one,
CH_P15		equ 4
CH_Q		equ 5			; and the 17-bit one: its byte (2) and bit (a mask)
CH_QM		equ 7
CH_SIZE		equ 8

; The line INT: the next sample to the Covox (~170 ticks)
line_int:
	push af
	push hl
.p	ld hl,SND_RING
	ld a,(hl)
	out (CVX_PORT),a
.f	ld a,0				; the DDA's fraction
	add a,DDA_STEP
	ld (.f + 1),a
	jr nc,.k			; (no carry: this sample again)
	inc hl
	res 2,h
	ld (.p + 1),hl
.k	pop hl
	pop af
	ei
	ret

; the frame's sound (main_frame): the AY's tones worked out; at 14 MHz the samples too
snd_frame:
	call ay_frame
	ld a,(cpu_spd)
	cp 2
	ret nz
	ld bc,PAGE0
	ld a,POLY_PAGE
	out (c),a
	call pokey_frame
	ld bc,PAGE0
	ld a,ATARI_PAGE
	out (c),a
	ret

; and put out (apply): the AY's
snd_out	equ ay_out

; The line INT on at 14 MHz, off else (restart; CAPS + 3)
covox_mask:
	ld a,(cpu_spd)
	cp 2
	ld a,1				; the frame INT
	jr nz,1F
	ld a,3				; and the line INT
1:	ld bc,INTMASK
	out (c),a
	ret

; At the start: the 17-bit counter (page 4 at $0000 meanwhile), the tables, the ring and the
; channels quiet
covox_init:
	ld bc,PAGE0
	ld a,POLY_PAGE
	out (c),a
	call poly_make
	call tables_make
	ld hl,SND_RING
	ld de,SND_RING + 1
	ld bc,1023
	ld (hl),0
	ldir
	ld hl,cv_vars
	ld de,cv_vars + 1
	ld bc,CV_VARS - 1
	ld (hl),0
	ldir
	ld hl,SND_RING
	ld (snd_w),hl
	ld (SND_RP),hl
	ret

	include "pokey_ring.asm"
