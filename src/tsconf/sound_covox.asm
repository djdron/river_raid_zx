; The sound with no General Sound (covox_init at the start, cv_on): POKEY's noises, explosions
; and the helicopter's missile as samples on the Covox (port $FB), its pure tones on the AYs
; (sound_ay.asm), as the Next plays them with its DAC. At 14 MHz always (no CAPS + 3: the
; samples' INT is ~17% of a 14 MHz frame).
;
; The line INT (every line: 320 a frame, 16 000 a second) puts the ring's next sample out
; (line_int); a DDA steps the ring 253 times in 256 (15 812 a second: POKEY's PAL rate is
; 15 834). snd_frame makes each frame's samples from POKEY's registers (pokey_ring.asm, as
; the General Sound's program does), SND_LEAD ahead of where the INT is, with the 17-bit
; counter's page at $0000 meanwhile. The ring is in page 6 ($F800, under the stack), the
; INT's code here: neither is ever mapped out.

SND_RING	equ $F800		; 1024 bytes (line_int wraps it with AND $FB)
POLY_PAGE	equ 4			; POKEY's 17-bit counter (poly_make), at $0000 in
POLY17		equ $0000		; pokey_frame (the unpacker's page before)
SND_RP		equ line_int.p + 1	; where the INT is (its LD A's operand)
SND_LEAD	equ 640			; samples ahead of the INT: 2 frames (as the General Sound's:
					; made at the same moment, apply's end)
SND_CAP		equ 700			; samples a frame at most
	assert 4 * SND_CAP < 4096	; (pk_channel's division: 12 bits)
SND_SKIP	equ 480			; more than this a frame (a frame late): SND_FRAME made, the
SND_FRAME	equ 320			; last level before them (pokey_frame)
SND_DMA		equ 1			; the ring filled by the DMA (snd_dma_fill)
SND_NOTONE	equ 1			; the pure tones left out (the AYs')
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

; The line INT: the next sample to the Covox (~140 ticks). The sample's address is the LD's
; operand: its low byte steps, the high one a time in 256 (wrapped to the ring by AND)
	assert SND_RING == $F800
line_int:
	push af
.p	ld a,(SND_RING)
	out (CVX_PORT),a
.f	ld a,0				; the DDA's fraction
	add a,DDA_STEP
	ld (.f + 1),a
	jr nc,.k			; (no carry: this sample again)
	ld a,(.p + 1)
	inc a
	ld (.p + 1),a
	jr z,.hi
.k	pop af
	ei
	ret
.hi	ld a,(.p + 2)			; the next page: $F8-$FB
	inc a
	and $FB
	ld (.p + 2),a
	pop af
	ei
	ret

; the frame's samples (snd_frame, on the Covox)
cvx_frame:
	call ay_frame			; the AYs' tones (out at once)
	ld bc,PAGE0
	ld a,POLY_PAGE
	out (c),a
	call pokey_frame
	ld bc,PAGE0
	ld a,ATARI_PAGE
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
	call ay_tables			; (the AYs' tones)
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
	ld a,1
	ld (cv_on),a
	ret

; DE bytes of A from HL (even) on in the ring, by the DMA's fill (pokey_ring.asm's fill_ring):
; their words (DE odd: a byte more, ahead, made again before it is played), up to the
; ring's end and on from its start, 256 at most a time; done when it returns, HL past them
snd_dma_fill:
	ld (cv_word),a
	ld (cv_word + 1),a
	inc de				; the words
	srl d
	rr e
.part	call dma_wait
	ld a,l				; BC: the words to the ring's end (1-512)
	cpl
	ld c,a
	ld a,high (SND_RING + $400) - 1
	sub h
	ld b,a
	srl b
	rr c
	inc bc
	ld a,e				; no more than are left
	sub c
	ld a,d
	sbc a,b
	jr nc,1F
	ld b,d
	ld c,e
1:	ld a,b				; nor than a burst's 256
	or a
	jr z,2F
	ld bc,256
2:	ex de,hl			; those left after these
	or a
	sbc hl,bc
	ex de,hl
	push de
	push hl
	dec c
	ld a,c
	ld (.len + 1),a
	ld bc,DMASADDRX			; from cv_word
	ld a,HIGH_PAGE
	out (c),a
	dec b
	ld a,high (cv_word - $C000)
	out (c),a
	dec b
	ld a,low cv_word
	out (c),a
	ld bc,DMADADDRX			; to HL (page 6 at $C000)
	ld a,HIGH_PAGE
	out (c),a
	dec b
	ld a,h
	sub $C0
	out (c),a
	dec b
	out (c),l
	ld bc,DMANUM			; one burst
	xor a
	out (c),a
	ld bc,DMALEN
.len	ld a,0
	out (c),a
	ld bc,DMACTRL			; the fill
	ld a,$04
	out (c),a
	pop hl				; HL on past them, in the ring
	ld a,(.len + 1)
	ld e,a
	ld d,0
	inc de
	add hl,de
	add hl,de
	ld a,h
	and $FB
	ld h,a
	pop de
	ld a,d
	or e
	jr nz,.part
	jp dma_wait

	align 2
cv_word:	dw 0			; the fill's word (its value twice)
	assert cv_word >= $C000 && SND_RING >= $C000

	include "pokey_ring.asm"
