; The sound on the General Sound: POKEY played by the card's own Z80 (12 MHz), all four
; channels as the Next's DAC plays its noises (src/sound.asm, sound_pulses.asm,
; sound_handlers.asm: pokey_frame, here without the AY, the zxnDMA or the time limit). The
; TS-Conf side (sound_gs.asm) puts this program into the card through its firmware (at
; GS_ORG, started there) and sends POKEY's registers once a frame: a command (any but
; GS_RESET), then AUDF1-4 and AUDC1-4 as data. The program makes that frame's samples into
; a ring of 1024 bytes; the card's INT (37 500 a second) takes the next one at the POKEY's
; rate (DDA_STEP / 256 of them: 15 820 a second, POKEY's PAL 15 834) and latches it into all
; four DACs at full volume: mono, 1 and 2 left, 3 and 4 right (each side the sum of its two:
; the levels are 4 a volume's step, 0-240 for all four channels at 15, and the two DACs a
; side make it as loud as the Next's 8 a step on one).
;
; The card's memory: $4000-$40FF the INT's vectors (IM 2, the bus's byte whatever it is),
; INT_AT its handler, $4200 on the variables and tables, the stack below $6000; $6000-$63FF
; a byte's own value (a read at $6000 + 256 (n - 1) + v latches v into channel n); page 2
; (the firmware's page register, #12) at $8000: the ring at $8000, the program at GS_ORG, the
; 17-bit counter's bits at POLY17 (made at the start from its recurrence, as the Next's).
;
; GS_STATE ($F0, the firmware's "get status") answers GS_READY: the TS-Conf side, run again,
; finds the program still there and goes on with it. GS_RESET ($F4, the firmware's own reset
; command) starts the firmware again.

	device NOSLOT64K
	define GSBUILD		; (the code in src/ shared with the Next: the card's parts)

GS_ORG		equ $8400
SND_RING	equ $8000		; 1024 bytes (1K-aligned)
POLY17		equ $C000		; 16K (poly_make)
SND_RP		equ rp			; (pokey_ring.asm: the INT's next sample)
rp		equ gs_int.p + 1	; (its LD's operand)
SND_LEAD	equ 640			; samples ahead of the INT: 2 frames (a frame's samples take up to
					; ~180 of the INT's while they are made: ~140 to spare)
SND_CAP		equ 700			; samples a frame at most
	assert 4 * SND_CAP < 4096	; (pk_channel's division: 12 bits)
LEASE_PAGES	equ (SND_LEAD + 2 * 316 + 255) / 256	; 256 samples the INT plays past the last
					; frame's registers (then nothing: the ZX side has stopped, a RESET)
SND_SKIP	equ 0			; (none skipped: the card has the time to make them all)
SND_FRAME	equ 0
SND_DMA		equ 0			; (no DMA: snd_fill zeroes the ring)
SND_NOTONE	equ 0			; (all of POKEY here)
SND_HOLD	equ 400			; past them, the last level held, when they are less than
SND_HOLD_PAST	equ 600			; this far ahead
DDA_STEP	equ 108
INT_TAB		equ $4000
INT_AT		equ $4141
GS_READY	equ $5A			; what the program says when it runs
GS_RESET	equ $F4
GS_STATE	equ $F0			; the firmware's "get status": this program says GS_READY

P_PAGE		equ $00			; the card's ports
P_CMD		equ $01
P_DATRD		equ $02
P_DATWR		equ $03
P_STAT		equ $04			; bit 7 data (from the ZX: there, to it: not yet read), bit 0
P_CLRC		equ $05			; a command
P_VOL1		equ $06

CH_D		equ 0			; a channel's state: samples to its next pulse,
CH_F		equ 1			; the ticks past them (x 64),
CH_OUT		equ 2			; its output (0, 1),
CH_P31		equ 3			; where the 5-bit counter is, the 4-bit one,
CH_P15		equ 4
CH_Q		equ 5			; and the 17-bit one: its byte (2) and bit (a mask)
CH_QM		equ 7
CH_SIZE		equ 8

; ------------------------------------------------------------------------------------------
	org $4200			; the variables (cleared at the start)
vars:
lease:		ds 1			; the INT's: the 256 samples it may still play (negative:
					; none, quiet)
pokey_audf:	ds 4			; this frame's registers from the ZX: AUDF1-4,
pokey_audc:	ds 4			; AUDC1-4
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
pk_dma:		ds 2			; where the INT was
snd_frames:	ds 2			; the frames played,
snd_passed:	ds 2			; those the INT had passed the samples of
	ifdef G4CHECK
g4c_kh:		ds 1
g4c_b:		ds 1
g4c_p31:	ds 1
g4c_p15:	ds 1
g4c_bad:	ds 2
g4c_n:		ds 2
	endif
vars_end:
	assert vars_end <= $4300
	org $4300
snd_tables:	ds 256			; POKEY's 5-bit counter at the ticks, its 4-bit one at +$40,
					; a bit's mask at +$80, the volume x 0-3 at +$90 (pk_channel)
snd_mod15:	ds 256			; (AUDF + 1) mod 15, mod 31
snd_mod31:	ds 256
G4_TAB		equ $4800 - 465		; pk_g4: per state of the 5-bit and 4-bit counters (m: m mod
	org G4_TAB			; 31, m mod 15), $FF a pulse not let through, else the 4-bit
g4_tab:		ds 2 * 465		; counter's bit; twice (from $4800 on: 465 back)
	assert $ <= $5000		; (the stack above, up to $6000)

; ------------------------------------------------------------------------------------------
	org GS_ORG
gs_start:
	di
	ld sp,$6000
	ld hl,INT_TAB			; IM 2: every vector INT_AT
	ld de,INT_TAB + 1
	ld bc,256
	ld (hl),high INT_AT
	ldir
	ld hl,int_code
	ld de,INT_AT
	ld bc,INT_LEN
	ldir
	ld a,high INT_TAB
	ld i,a
	im 2
	ld hl,vars
	ld de,vars + 1
	ld bc,vars_end - vars - 1
	ld (hl),0
	ldir
	ld hl,$6000			; the DACs' tables: a byte's own value, 4 pages
.id	ld (hl),l
	inc l
	jr nz,.id
	inc h
	bit 2,h
	jr z,.id
	ld a,($6000)			; all four DACs 0, at full volume
	ld a,($6100)
	ld a,($6200)
	ld a,($6300)
	ld a,63
	out (P_VOL1),a
	out (P_VOL1 + 1),a
	out (P_VOL1 + 2),a
	out (P_VOL1 + 3),a
	call poly_make
	call tables_make
	ld hl,SND_RING			; the ring quiet
	ld de,SND_RING + 1
	ld bc,1023
	ld (hl),0
	ldir
	ld hl,SND_RING
	ld (rp),hl
	ld hl,SND_RING + SND_LEAD
	ld (snd_w),hl
	ld ix,snd_ch			; the 17-bit counters at its start
	ld b,4
	ld de,CH_SIZE
.ch	ld (ix+CH_Q + 1),high POLY17
	add ix,de
	djnz .ch
	ld a,GS_READY			; running
	out (P_DATWR),a
	ei

; The ZX's commands: GS_RESET the firmware again, GS_STATE GS_READY back; any other a frame's
; registers (8 bytes of data after it; another command first: that one)
main:	in a,(P_STAT)
	rrca
	jr nc,main
.cmd	in a,(P_CMD)
	out (P_CLRC),a
	cp GS_RESET
	jr z,.reset
	cp GS_STATE
	jr z,.state
	ld hl,pokey_audf
	ld b,8
.d	in a,(P_STAT)
	or a
	jp m,.data
	rrca
	jr nc,.d
	jr .cmd
.data	in a,(P_DATRD)
	ld (hl),a
	inc hl
	djnz .d
	call pokey_frame
	ld a,LEASE_PAGES		; the INT plays on (again, if it had gone quiet)
	ld (lease),a
	ld a,gs_int.s - gs_int.j - 2
	ld (gs_int.j + 1),a
	jr main
.state	ld a,GS_READY			; the state: running (the firmware says its error code)
	out (P_DATWR),a
	jr main
.reset	di
	im 1
	jp 0

; The INT: a sample (DDA_STEP / 256 of the INTs) into the four DACs. The DDA's fraction and
; the ring's place are its LDs' operands (rp); once in 256 samples the place's page steps and
; the lease is counted down (none left: the DACs 0, no samples until the next frame)
int_code:
	phase INT_AT
gs_int:	push af
.f	ld a,0				; the DDA's fraction
	add a,DDA_STEP
	ld (.f + 1),a
.j	jr c,.s				; (quiet: jr c,$ + 2, no sample)
	pop af
	ei
	ret
.s	push hl
.p	ld a,(SND_RING)			; the ring's next sample
	ld l,a
	ld a,(.p + 1)
	inc a
	ld (.p + 1),a
	jr z,.page
.dac	ld h,$60			; channels 1 and 2 (left), 3 and 4 (right)
	ld a,(hl)
	inc h
	ld a,(hl)
	inc h
	ld a,(hl)
	inc h
	ld a,(hl)
	pop hl
	pop af
	ei
	ret
.page	ld a,(.p + 2)			; the next 256, in the ring
	inc a
	and high SND_RING + 3
	ld (.p + 2),a
	ld a,(lease)			; no frame for long (the ZX reset): quiet from now on
	dec a
	ld (lease),a
	jp p,.dac
	xor a
	ld (.j + 1),a
	ld l,a				; (the DACs 0)
	jr .dac
	dephase
INT_LEN		equ $ - int_code
	assert INT_AT + INT_LEN <= vars
	assert SND_RING == $8000		; (.page: AND $83)

	include "pokey_ring.asm"

gs_end:
	display "GS program: ",GS_ORG,"-",gs_end
	assert gs_end <= POLY17
	savebin "build/gs_pokey.bin",GS_ORG,gs_end - GS_ORG
